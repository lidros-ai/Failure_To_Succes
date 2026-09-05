# Program 18, Phase 06 — Test Coverage

**Status: COMPLETE (2026-08-01). The full permanent 4-file, 70-assertion Program 18 test suite recompiled
fresh (0 errors, 0 warnings, all 4) and re-run consolidated in a single real-execution pass. 0 failures
recorded anywhere in the archived evidence.**

## Objective

Per `PGM-18-portfolio.md` Phase 06: write the full test suite listed in "Expected test files." Acceptance
criterion: all listed tests exist and pass. Certification requirement: recorded pass/fail output.

## 1. The permanent Program 18 test suite

| File | Assertions | Phase built | Result |
|---|---|---|---|
| `Tests/Unit/Portfolio/FTS_Test_Portfolio_AccountEngine_Phase02.mq5` | 26 | 02 | PASS |
| `Tests/Unit/Portfolio/FTS_Test_Portfolio_ExposureConcentration_Phase03.mq5` | 23 | 03 | PASS |
| `Tests/Scenario/PortfolioDrawdownVeto/FTS_Scenario_PortfolioDrawdownVeto_Phase04.mq5` | 11 | 04 | PASS |
| `Tests/Unit/Portfolio/FTS_Test_Portfolio_REM_P18_001_PeakPersistence.mq5` | 10 | 04 (remediation) | PASS |
| **Total** | **70** | | **0 failures** |

Phase 05 cites Program 13's own already-certified real-execution evidence (per the user's own decision) and
has no dedicated Program 18 test file of its own — its acceptance criterion is satisfied by
`Tests/Unit/Risk/FTS_Test_Risk_ExposureLossLimit_Phase03.mq5`'s existing, already-passing
`max_correlated_positions_*` assertions, documented in `Phase05-CorrelatedExposureAudit-Report.md`.

## 2. Naming note

The roadmap's own "Expected test files" section names only `Tests/Unit/Portfolio/` — three of the four
files above live there; the Phase 04 scenario test lives under `Tests/Scenario/PortfolioDrawdownVeto/`,
matching that phase's own certification requirement wording ("Scenario test passes") and this engagement's
established convention of placing scenario-style, multi-part narrative tests under `Tests/Scenario/` while
placing narrower unit-style tests under `Tests/Unit/<Program>/`. This is a naming/organization choice, not
a coverage gap — every phase's acceptance criterion is covered by a real, passing test.

## 3. Real execution

All 4 files were recompiled fresh via `Tests/Framework/Invoke-FTSCompileTest.ps1` immediately before this
phase's run: 0 errors, 0 warnings, all 4. All 4 compiled scripts were staged to
`MQL5/Scripts/Failure_To_Success/` and the user manually attached all 4 to a chart in a single session (the
automated `terminal64.exe /config` launch again failed to trigger). Result, polled from
`MQL5/Files/FTS_TestResults.csv`: **0 failures recorded anywhere in the archived evidence** across all 4
files' assertions. Evidence archived at
`docs/portfolio-certification/evidence/Phase06_ConsolidatedTestSuite_TestRun_Results.csv`.

## 4. Conclusion

The full permanent Program 18 test suite exists, compiles cleanly, and passes with 0 recorded failures on a
fresh, consolidated real-execution run. Combined with Phase 01's structural audit and Phase 05's citation of
Program 13's own evidence, this satisfies Phase 06's acceptance criterion.

## Next step

Phase 07: certification — final compile verification across all relevant targets, a final consolidated
test-suite run, and the program's own certification record.
