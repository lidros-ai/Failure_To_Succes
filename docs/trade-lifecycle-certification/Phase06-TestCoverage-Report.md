# Program 16, Phase 06 — Test Coverage

**Status: COMPLETE (2026-08-01). The full Program 16 permanent test suite (3 files, 76 assertions)
batch-compiles clean and passes 100% in a single consolidated real-execution run, with zero drift from
each file's own individually-verified pass count. No confirmed defect.**

## Objective

Per `PGM-16-trade-lifecycle.md` Phase 06: write the full test suite listed in "Expected test files"
(`Tests/Unit/TradeLifecycle/`, `Tests/Scenario/PartialExecutionCommit/`,
`Tests/Scenario/DuplicateClosedBarCallback/`). Acceptance criterion: "All listed tests exist and pass."
Certification requirement: "Recorded pass/fail output."

## 1. Consolidated permanent suite

| File | Phase | Assertions |
|---|---|---|
| `Tests/Scenario/PartialExecutionCommit/FTS_Scenario_PartialExecutionCommit.mq5` | 02 | 33 |
| `Tests/Scenario/DuplicateClosedBarCallback/FTS_Scenario_DuplicateClosedBarCallback.mq5` | 03 | 24 |
| `Tests/Unit/TradeLifecycle/FTS_Test_TradeLifecycle_PartialCommitRestartMismatch_Phase04.mq5` | 04 | 19 |
| **Total** | | **76** |

`Tests/Unit/TradeLifecycle/` — the "Expected test files" location this program's own scope names for
"order/deal/position mapping, state transitions" — is satisfied by the Phase 04 unit test (the mapping
and state-transition proofs themselves were built as scenario tests, per Phase 02/03's own naming
convention matching the roadmap's explicitly-named `PartialExecutionCommit`/`DuplicateClosedBarCallback`
directories, mirroring how prior programs placed roadmap-named scenario proofs under `Tests/Scenario/`
while reserving `Tests/Unit/` for supplementary coverage). Phase 05 (checkpointing) contributes no test
file, since no checkpoint-write/read pair exists anywhere in the audited file to exercise (documented in
`docs/trade-lifecycle-certification/Phase05-CheckpointingAudit-Report.md`).

## 2. Batch compile verification

All three files recompiled individually via `Tests/Framework/Invoke-FTSCompileTest.ps1` in this phase
(re-verifying each against the current, post-REM-P16-001 state of `Lifecycle/FTS_TradeLifecycleEngine.mqh`):
0 errors, 0 warnings each.

## 3. Consolidated real execution

All three compiled `.ex5` targets staged to `MQL5/Scripts/Failure_To_Success/`; the automated
`terminal64.exe /config` launch again failed to trigger; the user manually attached all three to a chart
in a single consolidated run. Polled from `MQL5/Files/FTS_TestResults.csv` against a recorded baseline:
exactly 79 new lines (76 assertion rows + 3 summary rows), matching expectations precisely.

| File | Result |
|---|---|
| `FTS_Scenario_PartialExecutionCommit` | **33/33 PASS** |
| `FTS_Scenario_DuplicateClosedBarCallback` | **24/24 PASS** |
| `FTS_Test_TradeLifecycle_PartialCommitRestartMismatch_Phase04` | **19/19 PASS** |
| **Combined** | **76/76 PASS, 0 failures** |

Zero drift from each test's own individually-verified Phase 02/03/04 results. Evidence archived at
`docs/trade-lifecycle-certification/evidence/Phase06_ConsolidatedSuite_TestRun_Results.csv`.

## 4. Conclusion

No confirmed defect. All listed test files exist, batch-compile clean, and pass 100% consolidated with
zero drift from individual verification — including a clean re-run against the engine's current,
post-REM-P16-001 state, confirming the remediation did not disturb any previously-certified behavior.

## Next step

Phase 07: certification — final compile verification across all relevant targets, final consolidated
test-suite run, and certification sign-off, consistent with every prior program's own two-tier
certification standard.
