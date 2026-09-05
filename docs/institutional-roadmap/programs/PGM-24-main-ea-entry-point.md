# Program 24 — Main Expert Advisor Entry Point Certification

**Status: COMPLETE (2026-08-02) — COMPILE_CERTIFIED, RUNTIME_CERTIFIED.** All 6 phases complete. Zero
confirmed production defects. 58/58 real-execution assertions pass across the full permanent test suite.
See `docs/main-ea-entry-point-certification/Phase06-Certification-Report.md`.

## Purpose

Certify the literal MT5 entry point is a thin, correct event facade over Integration — not a place
where logic has quietly accumulated outside the audited pipeline.

## Architectural owner

`Failure_To_Success.mq5` (2,523 lines — small relative to every other file in the repository, which is
itself a fact this program must verify remains true, not assume).

## Responsibilities

- `OnInit`/`OnDeinit` fail-closed startup/shutdown gate wiring.
- `OnTick`/`OnTimer`/`OnChartEvent` correctly route to Integration without embedding independent logic.
- Confirm the file is genuinely a thin facade — no analytical, risk, or execution logic exists here that
  bypasses the audited engine pipeline.

## Out-of-scope responsibilities

- Integration's own orchestration correctness — Program 20 (this program only certifies the MT5-event
  boundary, not what happens once control passes to Integration).

## Dependencies

Program 20 (System Integration Orchestration), Program 21 (Visualization), **Program 2 (Test
Infrastructure) — certified prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2 reached
COMPILE_CERTIFIED on 2026-07-22, which is the level Amendment 2 clarifies as sufficient for this
program to begin. This program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status
remains separately outstanding and does not block this program from beginning, per the two-tier
certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

None (this is the terminal entry point).

## Upstream producers

Program 20.

## Expected production files

`Failure_To_Success.mq5` — changes only where audit phases find real defects.

## Expected test files

`Tests/Integration/OnInitFailClosed/`, `Tests/Integration/OnDeinitOrdering/`.

## Expected certification outcome

Confirmed thin facade with zero embedded trading logic; fail-closed startup verified (no path exists
where a configuration or dependency failure still allows trading to begin).

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full file read | Read all 2,523 lines in full | Current source | Complete structural inventory | Program 20 | Inventory covers every MT5 event handler | N/A (audit) | **COMPLETE (2026-08-02)** — full genuine read of all 2,523 lines, plus both auxiliary modules the file wires into its event handlers (`FTS_InstitutionalValidationHarness.mqh`, `FTS_StrategyTesterQualification.mqh`, 579 lines combined). All 9 MT5 event handlers inventoried. Zero broker-call functions anywhere in the root file (grep-confirmed). No confirmed defect. See `docs/main-ea-entry-point-certification/Phase01-FullFileRead-Report.md`. |
| 02 | Thin-facade verification | Confirm no analytical/risk/execution logic exists outside calls into Integration | Phase 01 | Confirmed-correct or defect + fix | Phase 01 | Every handler's body is a direct call into Integration, with no independent trading logic | Code-path audit | **COMPLETE (2026-08-02)** — all 9 event handlers confirmed thin delegations to `g_integration_engine`/the Strategy-Tester scorer; zero broker calls or live market/account reads across the root file and both directly-wired auxiliary modules. The one active non-delegation logic found (`ShouldInjectFailure` fault-injection scaffold) is default-disabled, purely a routing-suppression test aid, and computes no trading decision. No confirmed defect. See `docs/main-ea-entry-point-certification/Phase02-ThinFacadeVerification-Report.md`. |
| 03 | Fail-closed startup audit | Verify every `OnInit` failure path correctly prevents trading | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | A constructed configuration-failure scenario at startup never permits a trade | Integration test passes | **COMPLETE (2026-08-02)** — new permanent test `Tests/Integration/OnInitFailClosed/FTS_Test_MainEA_OnInitFailClosed_Phase03.mq5` drives a real `CFTSSystemIntegrationEngine` through 6 structurally-invalid configurations (each rejected, zero trading authority afterward) plus a partial-lifecycle (Configure-only, Initialize/Start never called) scenario (also zero trading authority). **40/40 real-execution assertions pass.** No confirmed defect. See `docs/main-ea-entry-point-certification/Phase03-FailClosedStartupAudit-Report.md`. |
| 04 | Shutdown ordering audit | Verify `OnDeinit` triggers Integration's reverse-order shutdown correctly | Phase 03 | Confirmed-correct or defect + fix | Phase 03; Program 20 | Shutdown completes without leaking timers, objects, or subscriptions | Integration test passes | **COMPLETE (2026-08-02)** — new permanent test `Tests/Integration/OnDeinitOrdering/FTS_Test_MainEA_OnDeinitOrdering_Phase04.mq5` drives a real `CFTSSystemIntegrationEngine` through a full Configure→Initialize→Start→Stop→Shutdown cycle, proving `SharedInfrastructureReleased()==true` after Shutdown() (Runtime Context + Event Bus genuinely released) and that Shutdown() is safely idempotent; plus a prefix-scoped chart-object cleanup test proving no leak and no over-deletion. **18/18 real-execution assertions pass** (after fixing one test-authoring bug — a hardcoded timeframe mismatched the real chart period). No confirmed production defect. See `docs/main-ea-entry-point-certification/Phase04-ShutdownOrderingAudit-Report.md`. |
| 05 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-04 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-08-02)** — both named test directories populated and batch-recompiled clean (0 errors, 0 warnings each). Consolidated real-execution evidence: **58/58 assertions pass, 0 failures**. See `docs/main-ea-entry-point-certification/Phase05-TestCoverage-Report.md`. |
| 06 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 05 | Certification record | Phase 05 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE (2026-08-02)** — root EA recompiled clean (0 errors, 0 warnings, 49,403 ms); full 2-file suite consolidated at 58/58 real-execution assertions pass. **Program 24 is COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED.** See `docs/main-ea-entry-point-certification/Phase06-Certification-Report.md`. |
