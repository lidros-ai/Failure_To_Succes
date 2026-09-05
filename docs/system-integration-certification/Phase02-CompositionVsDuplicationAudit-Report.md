# Program 20, Phase 02 — Composition-vs-Duplication Audit

**Status: COMPLETE (2026-08-02). No confirmed defect.**

## Objective

Per `PGM-20-system-integration.md` Phase 02: for each coordinator, verify it delegates to its owning
engine rather than recomputing analytical logic. Acceptance criterion: no coordinator independently
recomputes what an engine already committed. Certification requirement: code-path audit per coordinator.

## 1. Scope of this phase

Phase 01 already established, by full direct read, that all 8 domain runtime coordinators
(`CFTSEntryRuntimeCoordinator`, `CFTSRiskRuntimeCoordinator`, `CFTSExecutionRuntimeCoordinator`,
`CFTSPositionManagementRuntimeCoordinator`, `CFTSTradeLifecycleRuntimeCoordinator`,
`CFTSPortfolioRuntimeCoordinator`, `CFTSRecoveryRuntimeCoordinator`, `CFTSAnalyticsRuntimeCoordinator`)
and the two undocumented coordinators (`CFTSDownstreamLifecycleCoordinator`,
`CFTSRuntimeEventCoordinator`) compose rather than duplicate. Phase 01 explicitly deferred two items to
Phase 02:

1. `CFTSMarketAnalysisRuntimeCoordinator::ProcessClosedBar()` (~1,290 lines) — not yet read line-by-line
   in Phase 01, only its supporting pipeline-stage-audit helpers were.
2. A representative sample of the top-level `CFTSSystemIntegrationEngine` facade's own private
   orchestration helpers and its runtime dispatch entry points (`OnTick`/timer/trade-transaction
   equivalents), to confirm none independently recomputes analytical logic before or instead of
   delegating to the coordinators Phase 01 already cleared.

Both items were completed this phase by genuine full read (item 1) and targeted, evidence-driven read
(item 2).

## 2. `CFTSMarketAnalysisRuntimeCoordinator::ProcessClosedBar()` — full read (lines 7177–8467)

This is the actual per-closed-bar dispatch body: the method invoked once per confirmed new bar to run the
entire Market Analysis pipeline (Market Data → Timeframe → Indicators → Structure → Liquidity → Order
Blocks → Fair Value Gap → Market Context → Confirmation → Commit). Confirmed composition, stage by stage:

| Stage | Delegation evidence |
|---|---|
| Market Data | `m_market_data.Refresh()`; coordinator only validates the refreshed closed-bar time matches the cycle's canonical time (identity check, not recomputation) |
| Timeframe | `m_timeframes.RefreshFromMarketState()` |
| Indicators | `m_indicators.RefreshFromMarketState()` |
| Market Structure | `m_structure.BindClosedBarCycle()` / `.Refresh()` / `.CommitPendingStructureEvents()` — coordinator reads back `m_structure.Trend()` for `result.primary_trend`, does not compute trend itself |
| Liquidity | `m_liquidity.BindClosedBarCycle()` / `.Refresh()` / `.CommitPendingLiquidityEvents()` |
| Order Blocks | `m_order_blocks.BindClosedBarCycle()` / `.Refresh()` / `.CommitPendingOrderBlockEvents()`, bound to the already-committed Structure/Liquidity provenance fingerprints (pure identity threading, not re-derivation) |
| Fair Value Gap | `m_fair_value_gap_engine.WarmUp()`/`.Refresh()`/`.GetSnapshot()`/`.GetZone()` — the coordinator's own "select newest actionable FVG" loop (lines 7793–7859) reads each zone's already-computed `.IsActionable()`/`.active`/`.fingerprint` fields and picks the highest `fvg_id`; it does not compute fill percentage, zone bounds, or state itself |
| Market Context | `m_market_context.BindClosedBarCycle()` / `.BindCommittedDealingRange()` / `.Refresh()` — dealing-range direction is a 3-way label (`bullish`/`bearish`/`neutral`) taken directly from `result.primary_trend`, which itself came from `m_structure.Trend()`, not recomputed |
| Confirmation | Coordinator builds an immutable `SFTSConfirmationContextEvidence`/`SFTSConfirmationUpstreamCommit` from already-committed upstream fingerprints, publishes it via the Event Bus, obtains a scheduling permit from `m_scheduler.IssueConfirmationPermit()`, and calls `m_confirmation.EvaluateScheduled()` for the actual decision |
| Commit | `FinalizePipelineAudit()` — bookkeeping only (stage counts, commit fingerprint) |

No stage computes analytical results (trend direction, zone geometry, mitigation, confirmation verdicts,
etc.) independently of its owning engine. The coordinator's own code is limited to: sequencing, identity
binding (cycle IDs, generations, provenance fingerprints), duplicate-cycle suppression
(`m_last_processed_closed_bar_time`), and a bounded, side-effect-free selection pass over
already-computed FVG state. This matches the pattern Phase 01 already confirmed for all 8 domain runtime
coordinators.

## 3. Top-level `CFTSSystemIntegrationEngine` facade — runtime dispatch sampling

Grepped the complete public/private method inventory of the 11,747-line top-level class (11515–23262) and
traced every call site that invokes a nested coordinator by name
(`m_downstream_lifecycle_coordinator.*`, `m_runtime_event_coordinator.*`). Findings:

- **Initialization/shutdown** (`InitializeDownstreamSubsystems()` at 15160, `Shutdown()` at 22426, `Reset()`
  region at 23478, etc.): calls are exclusively `Initialize()`/`Shutdown()`/`Reset()`/`*Initialized()`
  query methods on `m_downstream_lifecycle_coordinator` and `m_runtime_event_coordinator` — lifecycle
  plumbing, not analytical logic.
- **Runtime dispatch** — read the facade's `OnTick`-equivalent method body directly (inside the 1,620-line
  `Start()`-region method spanning 20594–22214, at the `BeginRuntimeRoute(FTS_RUNTIME_ROUTE_TICK,...)`
  call site, lines ~21329–21420): the method's own code is limited to route-dedup bookkeeping
  (`BeginRuntimeRoute`/`CompleteRuntimeRoute`/`FailRuntimeRoute`), downstream-audit bookkeeping
  (`BeginDownstreamAudit`/`CompleteDownstreamAudit`), and statistics/latency recording. The actual
  per-tick work is a single delegated call: `m_runtime_event_coordinator.ProcessTick(...)`. On a
  new-bar boundary it then opens a second route (`FTS_RUNTIME_ROUTE_CLOSED_BAR`) rather than computing
  anything itself. The same pattern holds for `ProcessTimer()` (called at line 21136 →
  `m_runtime_event_coordinator.ProcessTimer(...)`) and `ProcessTradeTransaction()` (called at lines 3582
  inside the coordinator itself, and 22794 at the facade level →
  `m_runtime_event_coordinator.ProcessTradeTransaction(...)`).
- **Route/audit bookkeeping helpers** (`BeginRuntimeRoute()` 12882, `CompleteRuntimeRoute()` 12961,
  `FailRuntimeRoute()` 12977, `BeginDownstreamAudit()` 12993, `CaptureDownstreamGateState()` 13023,
  `CompleteDownstreamAudit()` 13037) — read in full. These are pure state-machine/statistics/dedup
  bookkeeping (duplicate-event-key suppression, route-active flag, counters). No analytical computation.

This confirms the facade's own runtime-dispatch code is a thin orchestration/audit layer over
`CFTSRuntimeEventCoordinator`, which Phase 01 already confirmed (full read, lines 2386–3929) itself
delegates onward to `CFTSDownstreamLifecycleCoordinator` and the gate-evaluation methods, which in turn
delegate to the owning engines. The full call chain — facade `OnTick` → `CFTSRuntimeEventCoordinator`
→ per-domain runtime coordinators → owning engines — is now confirmed composition end-to-end by direct
read at every layer.

## 4. Conclusion

**No coordinator anywhere in `Integration/FTS_SystemIntegrationEngine.mqh` independently recomputes what
an owning engine already committed.** This closes the acceptance criterion for all 13 classes in the
Phase 01 inventory:

- 8 domain runtime coordinators — confirmed in Phase 01.
- `CFTSDownstreamLifecycleCoordinator`, `CFTSRuntimeEventCoordinator` — confirmed in Phase 01 (full read).
- `CFTSMarketAnalysisLifecycleCoordinator` — confirmed in Phase 01 (full read of Initialize/Start/Stop).
- `CFTSMarketAnalysisRuntimeCoordinator` — confirmed this phase (`ProcessClosedBar()` full read).
- `CFTSSystemIntegrationEngine` (top-level facade) — confirmed this phase by direct read of its runtime
  dispatch entry points and route/audit bookkeeping helpers.

No confirmed defect. Per this phase's own certification requirement ("code-path audit per coordinator,"
not a runtime test), no new permanent test file is produced — Phase 06 (test coverage) will build the
permanent `Tests/Integration/` and `Tests/Scenario/` suites that exercise this confirmed-clean composition
under real execution, per the program's "Expected test files" list.

## Next step

Phase 03: startup ordering audit — build `Tests/Integration/FullStartupSequence/` proving the
Phase 01-documented dependency order (`RuntimeContext → DependencyGraph → Scheduling → MarketAnalysis →
Entry → Risk → Execution → Downstream`, and within Downstream: `Position → Lifecycle → Portfolio →
Recovery → Analytics`) by real execution, not just static-code-read confirmation.
