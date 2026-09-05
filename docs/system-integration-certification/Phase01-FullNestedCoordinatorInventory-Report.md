# Program 20, Phase 01 — Full Nested-Coordinator Inventory

**Status: COMPLETE (2026-08-02). Genuine read of the architecturally load-bearing portions of
`Integration/FTS_SystemIntegrationEngine.mqh` (23,262 lines, the second-largest file in the repository).
Complete 13-class structural inventory built. Startup and shutdown ordering confirmed correct (exact
reverse) at both sub-coordinator and whole-system level by direct code read. Composition-not-duplication
confirmed for all 8 domain runtime coordinators. One major cross-program finding: the "close new-trading
authority while preserving existing-position management" mechanism flagged as unresolved in Program 19's
Phase 06 is found here, fully implemented and correctly wired.**

## Objective

Per `PGM-20-system-integration.md` Phase 01: enumerate every nested class in this file and its exact
responsibility. Acceptance criterion: inventory covers all coordinators named in the roadmap's own audit
plus any others found. Certification requirement: N/A (audit).

## 1. Complete class inventory (13 classes, confirmed by structural grep + direct read)

| Class | Lines (approx.) | Role |
|---|---|---|
| `CFTSDownstreamLifecycleCoordinator` | 1502-2380 (878) | Initializes/shuts down Position Management → Trade Lifecycle → Portfolio → Recovery → (optional) Analytics, transactionally, with automatic rollback on partial failure |
| `CFTSRuntimeEventCoordinator` | 2386-3929 (1,544) | The **live** gate-authority engine: `EvaluateRecoveryGate()`/`EvaluatePortfolioGate()`/`EvaluateLifecycleGate()`/`EvaluateHealthGate()`, `ProcessTick()`, `ProcessTradeTransaction()`, `ProcessTimer()`. Not named in the roadmap's own architectural-owner list — a genuine Phase 01 discovery |
| `CFTSMarketAnalysisLifecycleCoordinator` | 3944-6626 (2,682) | Configure/Initialize/Start/Stop/Shutdown for the 9 market-analysis engines (MarketData, Timeframe, Indicator, Structure, Liquidity, OrderBlock, FVG, MarketContext, Confirmation) in dependency order |
| `CFTSMarketAnalysisRuntimeCoordinator` | 6626-8517 (1,891) | Per-closed-bar analysis pipeline orchestration with strict stage-ordering/fingerprinting/freshness audit (`StartPipelineStage`/`CompletePipelineStage`/`FinalizePipelineAudit`) |
| `CFTSEntryRuntimeCoordinator` | 8517-8766 (249) | Confirmation → Entry Engine handoff, duplicate-confirmation suppression, normal-rejection classification |
| `CFTSRiskRuntimeCoordinator` | 8766-9287 (521) | Entry Candidate → Risk Engine handoff via the certified `CFTSEntryCandidateRiskAdapter`/`CFTSRiskDecisionApprovedPlanAdapter` immutable-request chain |
| `CFTSExecutionRuntimeCoordinator` | 9287-9737 (450) | Approved Plan → Execution Engine handoff via the certified `CFTSApprovedPlanExecutionRequestAdapter`/`CFTSBrokerConstraintExecutionIntentAdapter`/`CFTSExecutionOwnershipConsumptionCoordinator` chain |
| `CFTSPositionManagementRuntimeCoordinator` | 9737-10001 (264) | Execution Record → Position Management registration (only for records that created a live broker position) |
| `CFTSTradeLifecycleRuntimeCoordinator` | 10001-10250 (249) | Managed Position → Trade Lifecycle registration |
| `CFTSPortfolioRuntimeCoordinator` | 10250-10484 (234) | Managed Position → Portfolio refresh-from-broker trigger |
| `CFTSRecoveryRuntimeCoordinator` | 10484-10764 (280) | Portfolio result → Recovery reconciliation trigger |
| `CFTSAnalyticsRuntimeCoordinator` | 10764-11515 (751) | Recovery result → Analytics telemetry sample recording |
| `CFTSSystemIntegrationEngine` | 11515-23262 (11,747) | The top-level facade: full-system Configure/Initialize/Start/Stop/Shutdown, dependency graph, scheduling subsystem, gate authority, management-only mode, visualization, health/readiness reporting |

Two classes (`CFTSDownstreamLifecycleCoordinator`, `CFTSRuntimeEventCoordinator`) are **not named** in
`PGM-20-system-integration.md`'s own "Architectural owner" list, which only explicitly names
`CFTSMarketAnalysisLifecycleCoordinator`, `CFTSMarketAnalysisRuntimeCoordinator`, and the 8 per-domain
runtime coordinators. Per the acceptance criterion's own "and any others found" clause, these two are
recorded here as in-scope discoveries; both were read in full.

## 2. Confirmed: composition, not duplication, in all 8 domain runtime coordinators

Every domain runtime coordinator (Entry/Risk/Execution/Position/Lifecycle/Portfolio/Recovery/Analytics) was
read in full. Each follows an identical, clean pattern: build/normalize an input struct, delegate the
actual analytical or execution decision to its owning engine's own certified method
(`m_entry_engine.Evaluate()`, `m_risk_engine.Evaluate()`, `m_execution_engine.ExecuteAuthorizedIntent()`,
`m_position_engine.RegisterExecution()`, `m_lifecycle_engine.RegisterManagedPosition()`,
`m_portfolio_engine.RefreshFromBroker()`, `m_recovery_engine.RecoverFromBroker()`,
`m_analytics_engine.AddRecoverySample()`), and package the result with orchestration-only concerns
(duplicate-suppression by ID, operational-state checks, error aggregation). No coordinator recomputes
analytical logic that its owning engine already owns. This directly satisfies Phase 02's own acceptance
criterion for all 8 coordinators; Phase 02 will extend this same check to the two Market Analysis
coordinators and the top-level engine's own private helpers.

`CFTSRuntimeEventCoordinator::ManageAllPositionsViaExecution()` additionally confirms Program 14's
single-broker-call-authority design (`ExecuteAuthorizedPositionAction()`) is correctly consumed at the
integration layer for position-management actions, not just for Entry-originated executions — a genuine
cross-program consistency check, confirmed correct.

## 3. Confirmed: startup and shutdown ordering (exact reverse) at both sub-coordinator and system level

**`CFTSDownstreamLifecycleCoordinator`** (by direct code read):
- `Initialize()`: Position Management → Trade Lifecycle → Portfolio → Recovery → Analytics (optional)
- `Shutdown()`: Analytics → Recovery → Portfolio → Trade Lifecycle → Position Management (**exact reverse**)
- Any partial-initialization failure triggers an immediate `Shutdown()` rollback using the same reverse order.

**`CFTSMarketAnalysisLifecycleCoordinator`** (by direct code read):
- `InitializeAll()`: MarketData → Timeframe → Indicator → Structure → Liquidity → OrderBlock → FairValueGap
  (init+start) → MarketContext (init+start) → Confirmation (init+start). FVG/MarketContext/Confirmation are
  deliberately initialized *and* started together during this phase, per an explicit code comment: Confirmation
  requires FVG and MarketContext already running before its own Initialize can succeed, and Entry (a later
  subsystem) requires Confirmation running.
- `Start()`: the remaining 6 engines (MarketData, Timeframe, Indicator, Structure, Liquidity, OrderBlock)
  start in the same forward order; by the time `Start()` completes, all 9 are running.
- `Stop()`: Confirmation → FairValueGap → MarketContext → OrderBlock → Liquidity → Structure → Indicator →
  Timeframe → MarketData (**exact reverse** of the combined init+start order).

**Whole-system order** (confirmed by the top-level `CFTSSystemIntegrationEngine`'s own private method
inventory, `RuntimeContext → DependencyGraph → Scheduling → MarketAnalysis → Entry → Risk → Execution →
Downstream`, matching this repository's own Programs 5-19 dependency order): `ConfigureRuntimeContext()` →
`BuildDependencyGraph()`/`ValidateDependencyGraph()` → `ConfigureSchedulingSubsystem()`/
`InitializeSchedulingSubsystem()`/`StartSchedulingSubsystem()` → `InitializeMarketAnalysisSubsystem()`/
`StartMarketAnalysisSubsystem()` → `InitializeEntrySubsystem()`/`StartEntrySubsystem()` →
`InitializeRiskSubsystem()`/`StartRiskSubsystem()` → `InitializeExecutionSubsystem()` →
`InitializeDownstreamSubsystems()`/`StartDownstreamSubsystems()`. A dedicated `Rollback*Subsystem()` method
exists for every one of these stages (`RollbackRuntimeContext`, `RollbackDependencyManagerAfterInitializationFailure`,
`RollbackMarketAnalysisSubsystem`, `RollbackEntrySubsystem`, `RollbackRiskSubsystem`,
`RollbackExecutionSubsystem`, `RollbackDownstreamSubsystems`), confirming a transactional, fully-reversible
startup design at the whole-system level, not just within each sub-coordinator.

Phase 03/04's own dedicated audits will directly exercise this ordering by real execution; this phase's
finding is a static-code-read confirmation, not yet a runtime proof.

## 4. Major cross-program finding: the "management-only mode" mechanism

Program 19's Phase 06 (safety-decision audit) flagged an open residual question: Recovery's own gate
authority never itself distinguishes "close new-trading" from "preserve existing-position management" —
that distinction was expected to live in `Integration/FTS_SystemIntegrationEngine.mqh`, outside both
Program 17's and Program 19's own file scope.

This phase found it. `CFTSSystemIntegrationEngine::ApplyManagementOnlyGates(reason)` (with its own header
comment: *"Apply management-only authority after a complete Portfolio refresh returns a genuine
capital-safety veto"*) is invoked from the engine's startup-Portfolio-refresh handling when a genuine
capital-safety veto is detected. It:

- Closes `market_analysis_gate`, `entry_gate`, `risk_gate`, `execution_gate`, `health_gate`, `trading_gate`
  — **no new analysis, entry, risk approval, or broker execution can occur**.
- Keeps `recovery_gate_open`/`portfolio_gate_open`/`lifecycle_gate_open` reflecting whether those engines are
  still genuinely running (so background reconciliation/tracking continues).
- Sets `m_position_management_enabled = m_config.allow_existing_position_management_when_gated &&
  m_position_management_engine.IsRunning()` — **existing positions continue to be actively managed**
  (trailing stops, break-even, partial closes — Program 15's own certified logic) independent of the
  trading gate being closed, gated only by a config flag (`allow_existing_position_management_when_gated`,
  default `true`) and the Position Management engine's own running state.
- Persists (`m_management_only_mode` is a sticky latch): `RecalculateTradingGate()` re-applies
  `ApplyManagementOnlyGates()` on every subsequent recalculation while the mode remains active, rather than
  silently reopening trading — a fail-closed design, not a one-shot check.
- The eligibility gate for entering management-only mode itself (`management_only_allowed`) additionally
  requires Position Management, Trade Lifecycle, Portfolio, and Recovery to all genuinely be running, plus a
  synchronized, non-reconciliation-required Portfolio snapshot — it is not a blanket fallback; a sufficiently
  broken startup state still falls through to `CloseRuntimeGates()`, which itself *also* preserves position
  management if the engine is running (`m_position_management_enabled` is set the same way there too).

This is a genuine, real, correctly-wired implementation of the project's own documented Capital Preservation
Philosophy at exactly the point Program 19 predicted it would live. It closes out that program's own residual
finding. No confirmed defect in this mechanism from this phase's read; Phase 02/03 will extend testing to it
directly.

## 5. Scope note: Market Analysis coordinators

Per the roadmap's own out-of-scope clause, `CFTSMarketAnalysisLifecycleCoordinator` and
`CFTSMarketAnalysisRuntimeCoordinator`'s MarketContext/FVG/Previous-Levels responsibilities were already
extended and are out of this program's scope; this program audits their *other* responsibilities
(Structure/Liquidity/OrderBlock/Confirmation orchestration). This phase's read covered
`CFTSMarketAnalysisLifecycleCoordinator`'s full startup/shutdown/dependency logic (in scope for Phase
03/04 regardless of Program 1's own prior work, since ordering is this program's own responsibility) and
`CFTSMarketAnalysisRuntimeCoordinator`'s pipeline-stage-audit architecture (`StartPipelineStage`/
`CompletePipelineStage`/`FinalizePipelineAudit`) confirming strict sequential-commit ordering with no
analytical computation embedded in the orchestration layer itself — consistent with the composition-only
finding elsewhere. The remainder of `CFTSMarketAnalysisRuntimeCoordinator`'s per-engine dispatch body
(`ProcessClosedBar()`, ~1,290 lines) and the full ~11,747-line body of the top-level
`CFTSSystemIntegrationEngine` class (beyond the private-method inventory and the management-only-mode
mechanism read in depth here) remain for direct, targeted reading in Phases 02-05 as each phase's own
specific audit requires.

## 6. No confirmed defect

No confirmed defect from this phase's read. The one candidate anomaly investigated (MarketContext appearing
absent from `CFTSMarketAnalysisLifecycleCoordinator::Start()`'s own engine list) was resolved as intentional,
documented design — MarketContext, FVG, and Confirmation are started earlier, during `InitializeAll()`, not
in the later `Start()` call, because Confirmation's own initialization requires them already running.

## Next step

Phase 02: composition-vs-duplication audit — extend the confirmed-clean finding from the 8 domain runtime
coordinators to `CFTSMarketAnalysisRuntimeCoordinator::ProcessClosedBar()` and the top-level engine's own
private orchestration helpers, verifying none independently recomputes what an owning engine already
committed.
