# Program 24, Phase 04 — Shutdown Ordering Audit

**Status: COMPLETE (2026-08-02). No confirmed production defect. One test-authoring bug found and
fixed during this phase. Real execution confirms shutdown releases all shared infrastructure and
correctly scopes chart-object cleanup.**

## Objective

Per `PGM-24-main-ea-entry-point.md` Phase 04: verify `OnDeinit` triggers Integration's reverse-order
shutdown correctly. Acceptance criterion: shutdown completes without leaking timers, objects, or
subscriptions. Certification requirement: Integration test passes.

## 1. Testing approach

`OnDeinit()` cannot itself be invoked from a separate script. Phase 01 read `FTSRootShutdownIntegration()`
(the function `OnDeinit()` unconditionally calls) in full: its 8 stages are (1) stop the MT5 timer, (2)
close root event-dispatch authority, (3) write a shutdown checkpoint, (4) call
`g_integration_engine.Stop()`, (5) always call `g_integration_engine.Shutdown()` (documented in-code as
idempotent, owning reverse-order cleanup for both complete and partial lifecycles), (6) verify
`SharedInfrastructureReleased()==true`, (7) clean only chart objects owned by this EA via a
prefix-scoped `ObjectsDeleteAll()`, (8) reset every root lifecycle flag. Stages 4–6 delegate entirely to
`CFTSSystemIntegrationEngine` and stage 7 is pure MT5 chart-object API usage the root file performs
itself — both independently testable by real execution without the root file's own `OnDeinit()` running.

The MT5 timer cleanup (stage 1, `EventKillTimer()`) is root-file-only — a separate script has no
meaningful way to register/observe another EA's chart timer — and is confirmed by code trace only
(Phase 01/02): it is called unconditionally, before any other teardown stage, whenever `g_timer_active`
is true. This limitation is honestly recorded, matching this engagement's established evidentiary
standard for real-but-infeasible-to-directly-execute paths.

## 2. Real-execution proof

New permanent test:
`Tests/Integration/OnDeinitOrdering/FTS_Test_MainEA_OnDeinitOrdering_Phase04.mq5`.

**Scenario A** drives a real `CFTSSystemIntegrationEngine` through a full
`Configure → Initialize → Start → Stop → Shutdown` cycle:
- After `Start()`: `IsRunning()==true`, `SharedInfrastructureReleased()==false` (Runtime Context and
  Event Bus are actively initialized while running).
- After `Stop()`: `IsRunning()==false`.
- After `Shutdown()`: `IsInitialized()==false` and — the core proof — `SharedInfrastructureReleased()==
  true`, meaning both Runtime Context and Event Bus (the shared infrastructure that owns every
  subscription in this codebase) are genuinely released, not just flagged. This is the exact
  postcondition `OnInit()`'s own stale-lifecycle guard depends on.
- A second `Shutdown()` call was then made to confirm idempotency (the root's own comment documents this
  as a deliberate contract): it returns `true` and `SharedInfrastructureReleased()` remains `true`.

**Scenario B** creates three chart objects — two matching the root's own cleanup prefixes (`"FTS_"` and
`"Failure_To_Success"`) and one deliberately not matching either — then runs the exact same
`ObjectsDeleteAll()` calls `FTSRootCleanupChartObjects()` uses. Confirmed: both prefixed objects are
removed (no leak) and the unrelated object survives (no over-deletion).

**Result: 18/18 assertions pass on real execution**
(`docs/main-ea-entry-point-certification/evidence/Phase04_OnDeinitOrdering_TestRun_Results.csv`).
No confirmed production defect.

## 3. Test-authoring bug found and fixed during this phase

The test's first real-execution run failed 4/18 assertions with
`"Runtime Context timeframe 'PERIOD_H1' does not match Market Data timeframe 'PERIOD_H4'."` — the test
had hardcoded `PERIOD_H1` in its config builder, but the chart it ran on was H4. This is not a production
defect: `SFTSSystemIntegrationConfig.chart_timeframe` is correctly required to match the actual chart
period (the same constraint `FTSRootResolveTimeframe()` enforces in the root file via its own fallback to
`(ENUM_TIMEFRAMES)_Period`). Fixed by using `(ENUM_TIMEFRAMES)_Period` in the test's config builder
instead of a hardcoded timeframe, mirroring the root's own resolution logic. Recompiled and rerun:
18/18 pass.

## Certification requirement status

"Integration test passes" — met: 18/18 real-execution assertions pass, directly proving Integration
releases all shared infrastructure on shutdown and the root's chart-object cleanup is correctly scoped.

## Next step

Phase 05: test coverage — consolidate the two permanent tests built in Phases 03–04
(`Tests/Integration/OnInitFailClosed/`, `Tests/Integration/OnDeinitOrdering/`) per the roadmap's
"Expected test files," batch-compile, and record pass/fail.
