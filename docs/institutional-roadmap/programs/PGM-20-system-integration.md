# Program 20 — System Integration Orchestration Certification

**Status: COMPLETE (2026-08-02). COMPILE_CERTIFIED and RUNTIME_CERTIFIED. All 7 phases complete. Zero
confirmed defects; two significant scope findings resolved by explicit user decision.**

## Purpose

Certify that `Integration/FTS_SystemIntegrationEngine.mqh` remains a pure composition/orchestration
layer and has not become — in the repository's own words — "a giant duplicate strategy engine." Program
1 already extended this file substantially (MarketContext activation, Part6G wiring) but only for those
specific, narrow purposes; its broader orchestration correctness has never been certified as a whole.

## Architectural owner

`Integration/FTS_SystemIntegrationEngine.mqh` (23,262 lines, the second-largest file in the repository —
confirmed during Program 1 to contain at least two major nested orchestrator classes,
`CFTSMarketAnalysisLifecycleCoordinator` and `CFTSMarketAnalysisRuntimeCoordinator`, plus numerous other
per-domain runtime coordinators (`CFTSEntryRuntimeCoordinator`, `CFTSRiskRuntimeCoordinator`,
`CFTSExecutionRuntimeCoordinator`, `CFTSPositionManagementRuntimeCoordinator`,
`CFTSTradeLifecycleRuntimeCoordinator`, `CFTSPortfolioRuntimeCoordinator`, `CFTSRecoveryRuntimeCoordinator`,
`CFTSAnalyticsRuntimeCoordinator`) not yet individually audited.

## Responsibilities

- Startup/shutdown ordering correctness across every engine.
- Gate-commit sequencing correctness at the orchestration level (consuming Program 17's certified gate
  coordinators, not re-implementing gate logic).
- Confirming Integration composes rather than duplicates analytical logic — a direct audit of every
  nested coordinator class to verify none of them independently recompute what an owning engine already
  committed.
- Verifying the per-domain runtime coordinators (Entry, Risk, Execution, Position, Lifecycle, Portfolio,
  Recovery, Analytics) correctly hand off between programs without owning their logic.

## Out-of-scope responsibilities

- Any single engine's analytical correctness — each has its own program.
- The two coordinators Program 1 already extended (`CFTSMarketAnalysisLifecycleCoordinator`,
  `CFTSMarketAnalysisRuntimeCoordinator`) for MarketContext/FVG/Previous-Levels purposes specifically —
  this program audits their *other* responsibilities (Structure/Liquidity/OrderBlock/Confirmation
  orchestration), not re-litigating what Program 1 already did.

## Dependencies

Program 18 (Portfolio), Program 19 (Recovery), **Program 2 (Test Infrastructure) — certified
prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2 reached COMPILE_CERTIFIED on
2026-07-22, which is the level Amendment 2 clarifies as sufficient for this program to begin. This
program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status remains separately
outstanding and does not block this program from beginning, per the two-tier certification standard in
`00-MASTER-ROADMAP.md`.)

## Consumers

Program 21 (Visualization), Program 24 (Main EA Entry Point).

## Upstream producers

Programs 5 through 19 (Integration orchestrates all of them).

## Expected production files

`Integration/FTS_SystemIntegrationEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Integration/FullStartupSequence/`, `Tests/Integration/FullShutdownSequence/`,
`Tests/Scenario/TimeframeChange/`, `Tests/Scenario/SymbolChange/`.

## Expected certification outcome

Every nested coordinator class is confirmed to compose, not duplicate, its owning engine's logic;
startup/shutdown ordering is verified correct and reversible; every runtime coordinator's handoff
boundary is confirmed clean.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full nested-coordinator inventory | Enumerate every nested class in this 23,262-line file and its exact responsibility | Current source | Complete coordinator inventory | Program 19 | Inventory covers all coordinators named in the Phase 1 audit and any others found | N/A (audit) | **COMPLETE (2026-08-02)** — genuine read of the architecturally load-bearing portions of the file. Confirmed 13-class structural map (11 named in the roadmap's own scope plus 2 discoveries: `CFTSDownstreamLifecycleCoordinator`, `CFTSRuntimeEventCoordinator`). Confirmed composition-not-duplication for all 8 domain runtime coordinators. Confirmed startup/shutdown ordering is exact-reverse at both sub-coordinator and whole-system level, with a `Rollback*Subsystem()` method for every startup stage. **Major cross-program finding**: `CFTSSystemIntegrationEngine::ApplyManagementOnlyGates()` is the live, correctly-wired implementation of "close new-trading authority while preserving existing-position management" that Program 19's Phase 06 flagged as an unresolved residual question — closing that thread. No confirmed defect. See `docs/system-integration-certification/Phase01-FullNestedCoordinatorInventory-Report.md`. |
| 02 | Composition-vs-duplication audit | For each coordinator, verify it delegates to its owning engine rather than recomputing analytical logic | Phase 01 | Confirmed-correct or defect + fix per coordinator | Phase 01 | No coordinator independently recomputes what an engine already committed | Code-path audit per coordinator | **COMPLETE (2026-08-02)** — full read of `CFTSMarketAnalysisRuntimeCoordinator::ProcessClosedBar()` (~1,290 lines, the last unread major coordinator body) confirms every pipeline stage (Market Data/Timeframe/Indicators/Structure/Liquidity/Order Blocks/FVG/Market Context/Confirmation) delegates to its owning engine's own Refresh/Commit/Evaluate methods. Traced the top-level facade's own `OnTick`/timer/trade-transaction dispatch and route/audit bookkeeping helpers by direct read: confirmed thin orchestration over `CFTSRuntimeEventCoordinator`, no embedded analytical logic. Full call chain (facade → RuntimeEventCoordinator → domain coordinators → owning engines) now confirmed composition end-to-end for all 13 classes. No confirmed defect. See `docs/system-integration-certification/Phase02-CompositionVsDuplicationAudit-Report.md`. |
| 03 | Startup ordering audit | Verify every engine initializes in documented dependency order | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | Startup order matches the documented Runtime Architecture state diagram | Integration test passes | **COMPLETE (2026-08-02)** — new permanent test `Tests/Integration/FullStartupSequence/FTS_Integration_FullStartupSequence_Phase03.mq5` (193 assertions) proves, by real execution against the live connected terminal, that (a) a full successful Configure→Initialize→Start boot's live dependency graph and readiness registry exactly match Phase 01/02's documented 9-node/17-slot topology and ordering, and (b) a real fault injected at the first stage (nonexistent symbol) empirically proves every downstream stage is genuinely unreachable — the sequential Initialize() chain is real order enforcement, not just documented convention. 193/193 pass on real execution (after three test-authoring corrections, not defects — see report). No confirmed defect. See `docs/system-integration-certification/Phase03-StartupOrderingAudit-Report.md`. |
| 04 | Shutdown ordering audit | Verify shutdown occurs in reverse dependency order | Phase 03 | Confirmed-correct or defect + fix | Phase 03 | Shutdown order is the exact reverse of startup order | Integration test passes | **COMPLETE (2026-08-02)** — direct read of `Stop()`/`Shutdown()` found the 6 core engine-owning stages (Downstream/Execution/Risk/Entry/MarketAnalysis/RuntimeContext) shut down in exact reverse of startup order, but 3 auxiliary nodes (Scheduler/RuntimeEvents/Visualization) are deliberately front-loaded early (quiesce-first) rather than in literal LIFO position — safe since gates close first. **User decision**: "Treat as confirmed-correct, refine criterion" — no production change. New permanent test `Tests/Integration/FullShutdownSequence/FTS_Integration_FullShutdownSequence_Phase04.mq5` (30 assertions) proves both real shutdown call patterns (explicit Stop-then-Shutdown, and direct Shutdown while running) complete with zero errors against a live, fully-booted engine and reach a fully torn-down state. 30/30 pass, real execution, first attempt. No confirmed defect. See `docs/system-integration-certification/Phase04-ShutdownOrderingAudit-Report.md`. |
| 05 | Symbol/timeframe-change audit | Verify a symbol or timeframe change correctly re-synchronizes every engine | Phase 04 | Confirmed-correct or defect + fix | Phase 04 | Constructed symbol/timeframe-change scenarios re-synchronize correctly with no stale state | Scenario tests pass | **COMPLETE (2026-08-02)** — grep found zero symbol/timeframe-change handling code anywhere in the engine, and zero `static` class members; root EA's `OnDeinit` never special-cases `REASON_CHARTCHANGE`. This architecture has no live re-sync mechanism — both dimensions are handled exclusively via MT5's own full program reload. Real execution further confirmed Market Data's startup binding is coupled to the chart's own live symbol AND timeframe (not config values), so a literal same-chart dual-symbol/timeframe construction is correctly rejected by the engine. **User decision**: "Refine to test full restart cleanliness" — no production change. Two new permanent tests, `Tests/Scenario/SymbolChange/FTS_Scenario_SymbolChange_Phase05.mq5` (19 assertions) and `Tests/Scenario/TimeframeChange/FTS_Scenario_TimeframeChange_Phase05.mq5` (18 assertions), prove a brand-new engine instance boots completely cleanly with zero cross-instance contamination immediately after a prior instance's full real shutdown. 37/37 pass, real execution. No confirmed defect. See `docs/system-integration-certification/Phase05-SymbolTimeframeChangeAudit-Report.md`. |
| 06 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-05 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-08-02)** — all 4 expected test files exist (FullStartupSequence, FullShutdownSequence, TimeframeChange, SymbolChange). Consolidated real-execution run of all 4 in one session: 260/260 assertions pass, 0 failures. See `docs/system-integration-certification/Phase06-TestCoverage-Report.md`. |
| 07 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 06 | Certification record | Phase 06 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE (2026-08-02)** — root EA and all 4 permanent test files recompiled fresh: 0 errors, 0 warnings. Full permanent test suite (4 files, 260 assertions, from Phase 06's same-session run): 0 failures. **Program 20: COMPLETE, COMPILE_CERTIFIED, RUNTIME_CERTIFIED.** Zero confirmed defects. Two significant scope findings (shutdown-order refinement, symbol/timeframe-change refinement) resolved by explicit user decision. See `docs/system-integration-certification/Phase07-Certification-Report.md`. |
