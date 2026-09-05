# Program 17, Phase 09 — Test Coverage

**Status: COMPLETE (2026-08-01). The full permanent Program 17 test suite (5 files, 113 assertions) was
recompiled fresh (0 errors, 0 warnings, all 5) and re-run consolidated in a single real-execution pass.
113/113 assertions pass, 0 failures. One documented deviation from the roadmap's original "Expected test
files" guess, explained below.**

## Objective

Per `PGM-17-cross-engine-transaction-integrity.md` Phase 09: write the full test suite listed in
"Expected test files." Acceptance criterion: all listed tests exist and pass. Certification requirement:
recorded pass/fail output.

## 1. The permanent Program 17 test suite

| File | Assertions | Phase built | Result |
|---|---|---|---|
| `Tests/Unit/GateCommitCoordinators/FTS_Test_GateCommitCoordinators_Phase02.mq5` | 21 | 02 | 21/21 PASS |
| `Tests/Unit/BindingCoordinators/FTS_Test_BindingCoordinators_Phase03.mq5` | 18 | 03 | 18/18 PASS |
| `Tests/Unit/IntegrationAdapters/FTS_Test_IntegrationAdapters_Phase04.mq5` | 9 | 04 | 9/9 PASS |
| `Tests/Scenario/OrphanTransactionHandling/FTS_Scenario_OrphanTransactionHandling.mq5` | 41 | 06 | 41/41 PASS |
| `Tests/Unit/ClosedBarCoordinator/FTS_Test_ClosedBarCoordinator_Phase08.mq5` | 24 | 08 | 24/24 PASS |
| **Total** | **113** | | **113/113 PASS** |

Phase 05 and Phase 07 are code-path audits with no dedicated permanent test file of their own (matching
their own "N/A (audit)"/cited-evidence certification requirements, documented in each phase's own report);
their acceptance criteria are satisfied by direct code read plus the real-execution evidence the other five
files already provide.

## 2. Deviation from the roadmap's original "Expected test files" list

`PGM-17-cross-engine-transaction-integrity.md`'s "Expected test files" section (written before Phase 01's
own reachability trace existed) named three additional directories:
`Tests/Integration/Risk-to-ApprovedPlan/`, `Tests/Integration/ApprovedPlan-to-Execution/`,
`Tests/Integration/Execution-to-Lifecycle/`. These were not built as separate files. Phase 01's own
reachability trace (resolving Discovery Item D3) found the cross-engine handoffs these three directories
were meant to name are exercised by a *smaller* set of confirmed-live adapter classes than the original
day-one guess anticipated (`EntryCandidateRiskAdapter`, `RiskDecisionApprovedPlanAdapter`,
`ApprovedPlanExecutionRequestAdapter`, `ExecutionOwnershipConsumptionCoordinator`), and Phase 04's own test
— `Tests/Unit/IntegrationAdapters/FTS_Test_IntegrationAdapters_Phase04.mq5` — was built to cover exactly
those confirmed-live boundary contracts directly, including the proven Risk→Execution ownership handoff
(`EntryCandidateRiskAdapter::BeginCycle()`'s confirmed dependency on Phase 02's Trading Authority Gate
snapshot). This is a naming/organization difference, not a coverage gap: every cross-engine handoff Phase
01 confirmed live is exercised by a real-execution test; the three unbuilt directories would have
duplicated coverage the actual test suite already provides under different names, and their absence is
recorded here for traceability rather than silently dropped.

## 3. Real execution

All 5 files were recompiled fresh via `Tests/Framework/Invoke-FTSCompileTest.ps1` immediately before this
phase's run: 0 errors, 0 warnings, all 5, confirming no regression from any change made since each file was
originally authored. All 5 compiled scripts were staged to `MQL5/Scripts/Failure_To_Success/` and the user
manually attached all 5 to a chart in a single session (the automated `terminal64.exe /config` launch again
failed to trigger). Result, polled from `MQL5/Files/FTS_TestResults.csv`: **113/113 assertions pass across
all 5 files, 0 failures.** Evidence archived at
`docs/cross-engine-integrity-certification/evidence/Phase09_ConsolidatedTestSuite_TestRun_Results.csv`.

## 4. Conclusion

The full permanent Program 17 test suite exists, compiles cleanly, and passes 113/113 assertions on a
fresh, consolidated real-execution run. Combined with the code-path-audit evidence from Phases 01, 05, and
07 (each independently documented and cited), this satisfies Phase 09's acceptance criterion.

## Next step

Phase 10: certification — final compile verification across all relevant targets, a final consolidated
test-suite run, and the program's own certification record.
