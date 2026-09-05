# Program 15, Phase 06 — Test Coverage

**Status: COMPLETE (2026-08-01). The full Program 15 permanent test suite (4 files, 132 assertions)
batch-compiles clean and passes 100% in a single consolidated real-execution run, with zero drift from
each file's own individually-verified pass count. No confirmed defect.**

## Objective

Per `PGM-15-position-management.md` Phase 06: write the full test suite listed in "Expected test
files" (`Tests/Unit/Position/` — break-even trigger conditions, trailing calculation, partial-close
math). Acceptance criterion: "All listed tests exist and pass." Certification requirement: "Recorded
pass/fail output."

## 1. Consolidated permanent suite

| File | Phase | Assertions |
|---|---|---|
| `Tests/Unit/Position/FTS_Test_Position_BreakEvenTrigger_Phase02.mq5` | 02 | 44 |
| `Tests/Unit/Position/FTS_Test_Position_TrailingStopCalculation_Phase03.mq5` | 03 | 34 |
| `Tests/Unit/Position/FTS_Test_Position_PartialExitLadder_Phase04.mq5` | 04 | 42 |
| `Tests/Scenario/ManagementDuringLockout/FTS_Scenario_ManagementDuringLockout.mq5` | 05 | 12 |
| **Total** | | **132** |

`Tests/Unit/Position/` — the "Expected test files" location named by this program's own scope — covers
break-even trigger conditions, trailing calculation, and partial-close math exactly as specified. The
Phase 05 scenario test lives under `Tests/Scenario/` per this engagement's own established convention
(scenario-style, end-to-end proofs go in `Tests/Scenario/`; pure hand-computed unit proofs go in
`Tests/Unit/`), matching how Program 14 combined its own Phase 06 scenario test with its Phase 08 unit
test into one certified permanent suite.

## 2. Batch compile verification

All four files compiled individually via `Tests/Framework/Invoke-FTSCompileTest.ps1` in this phase: 0
errors, 0 warnings each.

## 3. Consolidated real execution

All four compiled `.ex5` targets staged to `MQL5/Scripts/Failure_To_Success/`; the automated
`terminal64.exe /config` launch again failed to trigger; the user manually attached all four to a chart
in a single consolidated run. Polled from `MQL5/Files/FTS_TestResults.csv` against a recorded baseline:
exactly 136 new lines (132 assertion rows + 4 summary rows), matching expectations precisely.

| File | Result |
|---|---|
| `FTS_Test_Position_BreakEvenTrigger_Phase02` | **44/44 PASS** |
| `FTS_Test_Position_TrailingStopCalculation_Phase03` | **34/34 PASS** |
| `FTS_Test_Position_PartialExitLadder_Phase04` | **42/42 PASS** |
| `FTS_Scenario_ManagementDuringLockout` | **12/12 PASS** |
| **Combined** | **132/132 PASS, 0 failures** |

Zero drift from each test's own individually-verified Phase 02/03/04/05 results. Evidence archived at
`docs/position-management-certification/evidence/Phase06_ConsolidatedSuite_TestRun_Results.csv`.

## 4. Conclusion

No confirmed defect. All listed test files exist, batch-compile clean, and pass 100% consolidated with
zero drift from individual verification.

## Next step

Phase 07: certification — final compile verification across all relevant targets, final consolidated
test-suite run, and certification sign-off, consistent with every prior program's own two-tier
certification standard.
