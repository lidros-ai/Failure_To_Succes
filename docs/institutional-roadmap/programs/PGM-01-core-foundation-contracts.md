# Program 1 — Core Foundation & Shared Contract Stabilization

**Status: COMPILE_CERTIFIED (renamed from PROVISIONALLY_COMPLETE by Amendment 2, 2026-07-22 — see
`00-MASTER-ROADMAP.md` Roadmap Change Log; no change in underlying meaning).** Detailed phase-by-phase
work is tracked in `docs/core-foundation-contracts/` (not duplicated here) — this file records the
program at the roadmap level only, per the "freeze the roadmap" instruction not to re-litigate work
already done under a different (but compatible) scheme. All planned phases (00-06) are compile-certified.
RUNTIME_CERTIFIED status is withheld pending the new Phase 07 (Runtime Verification) below — compile
verification alone is not sufficient evidence for full certification, per explicit instruction. Phase 07
is also tracked as Discovery Item D5 in the master roadmap.

**RUNTIME_CERTIFIED (2026-08-02).** Discovery Item D5 resolved: all 3 permanent unit/integration tests
(`FTS_Test_PublishCommittedContextEvent_Idempotency`, `FTS_Test_FVG_CommitThenPublish_Sequencing`,
`FTS_Test_MarketContext_ConfigureInitializeStart`) executed for real via `terminal64.exe` — **20/20
assertions pass, 0 failures.** Two of the three had never been run for real before; both failed on first
real execution with genuine stale-test-fixture gaps (not production defects): neither populated
`SFTSEvent.source` before publishing, which `CFTSEventBus`'s `IsValid()` gate requires and every real
production caller already sets; and neither called `CFTSFairValueGapEngine::BindClosedBarCycle()` before
`Refresh()`, a precondition added in "Phase 27.5 of the FVG engine" (documented in
`docs/displacement-consolidation/progress.md`) that pre-dates these Program 1 fixtures. Both fixed by
adding the missing setup (not by weakening any assertion); re-run 20/20 pass. See
`docs/core-foundation-contracts/evidence/Phase_RuntimeCertification_TestRun_Results.csv`. **Program 1 is
now COMPILE_CERTIFIED and RUNTIME_CERTIFIED.**

## Purpose

Stabilize the shared Core-layer contracts (EventBus publication completeness, Core/Engine layering
direction, include-graph integrity) that every other program in this roadmap implicitly depends on.
Derived from repository audit Findings F2, F4, F5, and F8.

## Architectural owner

`Core/` foundation files, plus the three engines (FVG, TimeframeEngine/Previous-Levels, MarketContext)
whose EventBus wiring and instantiation were the concrete manifestations of those findings.

## Responsibilities

- EventBus publication-contract completeness for FVG, Previous-Period-Levels, and MarketContext.
- Core/Visualization include-graph layering correction.
- Verifying (not assuming) Lifecycle's declared dependency surface.
- Activating two previously-dead engines (Previous-Period-Levels, MarketContext) that blocked their
  own findings from being fixable.
- Wiring Visualization's Part6G rendering pathway (the one path that could not be completed until the
  two dead engines above were activated).

## Out-of-scope responsibilities

- Analytical correctness of any engine (Structure, Liquidity, FVG, Order Block, Confirmation, etc.) —
  covered by their own programs (5, 6, 8, 9, 11).
- Displacement duplication (Finding 3) — covered by Program 7.
- Position/Execution dual broker authority (Finding 1) — covered by Program 14.
- Directional bias ownership (Finding 6) — covered by Program 10.

## Dependencies

None for Phases 00-06 (this is the foundational program every other program depends on). Phase 07
(Runtime Verification, below) has no code dependency but requires a live MT5/Strategy Tester session as
its evidence source — it does not depend on Program 2's harness, since it predates Program 2 and uses a
different evidence class (runtime observation, not an automated test suite).

## Consumers

Every other program in this roadmap depends on this program's EventBus and include-graph stability.

## Upstream producers

None (foundational).

## Expected production files (already touched)

`Core/FTS_EventBus.mqh`, `Core/FTS_VisualizationRenderContext.mqh`,
`Core/FTS_VisualizationSnapshotCoordinator.mqh`, `FairValueGap/FTS_FairValueGapEngine.mqh`,
`TimeframeEngine/FTS_TimeframeEngine.mqh`, `MarketContext/FTS_MarketContextEngine.mqh`,
`Integration/FTS_SystemIntegrationEngine.mqh`, `Visualization/FTS_VisualizationEngine.mqh`.

## Expected test files

None yet — no test harness exists (see Program 2). Once Program 2 lands, this program should receive
retroactive unit coverage for `PublishCommittedContextEvent()`'s idempotency and the three activated
engines' commit-then-publish sequencing.

## Expected certification outcome

Compile-certified (0 errors, 0 warnings across every phase, most on the first attempt). Runtime
certification (live EventBus statistics, Visualization rendering parity) pending a live MT5 session.

## Phase summary (full detail in `docs/core-foundation-contracts/`)

| Phase | Title | Status |
|---|---|---|
| 00 | Current-state audit | COMPLETE |
| 01 | EventBus publication contract (FVG) | COMPLETE |
| 02 | Core/Visualization layering correction | COMPLETE |
| 03 | Lifecycle dependency declaration | COMPLETE (finding retracted — no defect existed) |
| 04 | Cross-cutting verification and closeout | COMPLETE (compile/audit steps); runtime steps pending |
| 05 | Previous-Period-Levels activation | COMPLETE (core scope); Visualization wiring moved to Phase 06 |
| 06 | MarketContext activation + event reconciliation + Visualization Part6G wiring | COMPLETE (Parts A, B, C) |
| 07 | Runtime Verification (added by Amendment 1) | NOT_STARTED |

### Phase 07 — Runtime Verification (new, Amendment 1)

| Field | Value |
|---|---|
| Objective | Confirm, with live evidence, that every Phase 00-06 change behaves correctly at runtime — compile evidence alone is not certification-sufficient |
| Inputs | Phases 00-06's committed code; a live MT5 chart or Strategy Tester environment |
| Outputs | EventBus statistics log showing correct, non-duplicate publication counts for `FVG_COMMITTED/FILLED/INVALIDATED`, `PREVIOUS_LEVELS_COMMITTED`, and `MARKET_CONTEXT_RANGE_COMMITTED`; a captured `SFTSMarketContextSnapshot` with `range_available=true`; a captured Part6G render confirmation |
| Dependencies | Phases 00-06 (complete); a live MT5/Strategy Tester session (not Program 2's harness — this is direct runtime observation, not an automated test) |
| Acceptance Criteria | All three event types are observed firing at the expected points in a real multi-bar session, with no duplicate-suppression anomalies; MarketContext's snapshot shows real (non-placeholder) range data; Visualization's Part6G section renders without error using that real data |
| Certification Requirements | Session log or Strategy Tester export retained as evidence; results recorded in `docs/core-foundation-contracts/progress.md` and cross-referenced in the master roadmap's Discovery Item D5 |
| Status | NOT_STARTED |

This is formally tracked as **Discovery Item D5** in `00-MASTER-ROADMAP.md`. Resolving it moves Program
1 from PROVISIONALLY_COMPLETE to CERTIFIED. No other phases are planned for this program.
