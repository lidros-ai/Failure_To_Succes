# Program 19, Phase 07 — Test Coverage

**Status: COMPLETE (2026-08-02). The full permanent 5-file, 147-assertion Program 19 test suite
recompiled fresh (0 errors, 0 warnings, all 5) and re-run consolidated in a single real-execution pass.
0 failures recorded anywhere in the archived evidence.**

## Objective

Per `PGM-19-recovery.md` Phase 07: write the full test suite listed in "Expected test files." Acceptance
criterion: all listed tests exist and pass. Certification requirement: recorded pass/fail output.

## 1. The permanent Program 19 test suite

| File | Assertions | Phase built | Result |
|---|---|---|---|
| `Tests/Scenario/ExistingPositionRestart/FTS_Scenario_ExistingPositionRestart_Phase02.mq5` | 31 | 02 | PASS |
| `Tests/Scenario/CleanRestart/FTS_Scenario_CleanRestart_Phase03.mq5` | 32 | 03 | PASS |
| `Tests/Scenario/PartialCommitRestart/FTS_Scenario_PartialCommitRestart_Phase04.mq5` | 23 | 04 | PASS |
| `Tests/Scenario/OrphanRestart/FTS_Scenario_OrphanRestart_Phase05.mq5` | 29 | 05 (incl. REM-P19-001 regression) | PASS |
| `Tests/Unit/Recovery/FTS_Test_Recovery_SafetyDecisionGateCommit_Phase06.mq5` | 32 | 06 | PASS |
| **Total** | **147** | | **0 failures** |

All four roadmap-named restart scenarios (`ExistingPositionRestart`, `CleanRestart`,
`PartialCommitRestart`, `OrphanRestart`) are covered exactly as named in `PGM-19-recovery.md`'s own
"Expected test files" section. Phase 06's unit-style test (Gate Commit + Reconciliation Coordinator, no
broker-position restart narrative of its own) is placed under `Tests/Unit/Recovery/`, matching this
engagement's established convention of narrower unit-style tests living under `Tests/Unit/<Program>/`
while multi-part restart-narrative tests live under `Tests/Scenario/`.

## 2. Real execution

All 5 files were recompiled fresh via `Tests/Framework/Invoke-FTSCompileTest.ps1` immediately before this
phase's run: 0 errors, 0 warnings, all 5. All 5 compiled scripts were staged to
`MQL5/Scripts/Failure_To_Success/` and the user manually attached all 5 to a chart in a single session (the
automated `terminal64.exe /config` launch again failed to trigger). Result, polled from
`MQL5/Files/FTS_TestResults.csv`: **0 failures recorded anywhere in the archived evidence** across all 5
files' assertions. Evidence archived at
`docs/recovery-certification/evidence/Phase07_ConsolidatedTestSuite_TestRun_Results.csv`.

## 3. Conclusion

The full permanent Program 19 test suite exists, compiles cleanly, and passes with 0 recorded failures on a
fresh, consolidated real-execution run. Combined with Phase 01's structural audit, Phase 05's confirmed and
resolved defect (REM-P19-001), and Phase 06's citation of Program 17's own certification, this satisfies
Phase 07's acceptance criterion.

## Next step

Phase 08: certification — final compile verification across all relevant targets, a final consolidated
test-suite run, and the program's own certification record.
