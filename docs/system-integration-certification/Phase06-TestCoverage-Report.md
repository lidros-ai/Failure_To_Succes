# Program 20, Phase 06 — Test Coverage

**Status: COMPLETE (2026-08-02). All 4 expected test files exist and pass, consolidated real execution.
260/260 assertions pass, 0 failures.**

## Objective

Per `PGM-20-system-integration.md` Phase 06: write the full test suite listed in "Expected test files."
Acceptance criterion: all listed tests exist and pass. Certification requirement: recorded pass/fail
output.

## 1. Expected test files — all present

| Expected file | Actual file | Assertions | Phase |
|---|---|---|---|
| `Tests/Integration/FullStartupSequence/` | `FTS_Integration_FullStartupSequence_Phase03.mq5` | 193 | 03 |
| `Tests/Integration/FullShutdownSequence/` | `FTS_Integration_FullShutdownSequence_Phase04.mq5` | 30 | 04 |
| `Tests/Scenario/TimeframeChange/` | `FTS_Scenario_TimeframeChange_Phase05.mq5` | 18 | 05 |
| `Tests/Scenario/SymbolChange/` | `FTS_Scenario_SymbolChange_Phase05.mq5` | 19 | 05 |

All four directories named in the program's own "Expected test files" list are populated with a passing
permanent test.

## 2. Consolidated real-execution run

All 4 compiled `.ex5` scripts were attached to a live chart in a single session, one after another,
against the same live connected terminal, and their results captured together in the shared
`FTS_TestResults.csv` evidence file:

| File | Pass | Fail | Total |
|---|---|---|---|
| `FTS_Integration_FullStartupSequence_Phase03` | 193 | 0 | 193 |
| `FTS_Integration_FullShutdownSequence_Phase04` | 30 | 0 | 30 |
| `FTS_Scenario_SymbolChange_Phase05` | 19 | 0 | 19 |
| `FTS_Scenario_TimeframeChange_Phase05` | 18 | 0 | 18 |
| **Total** | **260** | **0** | **260** |

**0 failures anywhere.** This consolidated run additionally confirms no ordering or interaction issues
between the four permanent test files when run back-to-back in one session (e.g., no leaked terminal-level
state such as leftover Market Watch symbol selections or indicator handles from one test's engine
instances affecting the next test's).

## 3. Conclusion

Program 20's full permanent test suite exists, matches every entry in the roadmap's "Expected test files"
list, and passes 260/260 real-execution assertions consolidated in a single session. No confirmed defect
anywhere in the suite.

## Next step

Phase 07: certification — final compile verification (root EA + all 4 test files fresh), final
consolidated test-suite run bundled with this phase's own evidence, and the certification record closing
Program 20.
