# Program 22, Phase 05 — Test Coverage

**Status: COMPLETE (2026-08-02). Full suite compiles clean and passes 100% on real execution.**

## Objective

Per `PGM-22-analytics-diagnostics.md` Phase 05 / "Expected test files": write the full test suite for
this program, batch-compile, and record pass/fail. Acceptance criterion: all listed tests exist and
pass. Certification requirement: recorded pass/fail output.

## 1. Suite inventory

Program 22's full permanent test suite, built across Phases 02–04 (one test per phase, each targeting
that phase's specific certification requirement):

| File | Phase | Purpose | Assertions |
|---|---|---|---|
| `Tests/Unit/Analytics/FTS_Test_Analytics_ReasonCodeCompleteness_Phase02.mq5` | 02 | Proves all 9 non-`NONE` `ENUM_FTS_ANALYTICS_REGISTRY_RESULT` codes fire correctly (including the REM-P22-001 fix) across all 5 sample registries | 27 |
| `Tests/Unit/Analytics/FTS_Test_Analytics_DiagnosticCategoryDistinction_Phase03.mq5` | 03 | Proves all 5 diagnostic categories (no-op, pending sync, safety veto, reconciliation-pending, actual failure) are distinctly produced by `CFTSAnalyticsOperationalCalculator::Calculate()` | 33 |
| `Tests/Scenario/TradeReconstruction/FTS_Scenario_TradeReconstruction_Phase04.mq5` | 04 | Proves a trade's post-order-submission lifecycle (rejected / opened / closed / recovered) is reconstructable from diagnostics alone via `CopyTradeSamples()`/`CopyExecutionSamples()` | 27 |

No test file targets Phase 01 (a pure structural-inventory audit phase; no code was exercised, so no
permanent test was expected or built) or the still-pending Phase 06 (certification, which reuses this
suite rather than adding a new one).

## 2. Batch compile

All 3 files recompiled individually via `Tests\Framework\Invoke-FTSCompileTest.ps1` in this phase, back
to back: **0 errors, 0 warnings** on every file.

## 3. Consolidated real-execution evidence

Each file's individual real-execution run (captured during its own phase, immediately after that phase's
production-code work, per this engagement's evidentiary standard) is consolidated here into one merged
record:
`docs/analytics-diagnostics-certification/evidence/Phase05_ConsolidatedSuite_TestRun_Results.csv`
(concatenation of the three phase-level evidence CSVs).

**Consolidated result: 87/87 assertions pass, 0 failures, across all 3 files** (27 + 33 + 27).

## Certification requirement status

"All listed tests exist and pass" — met. "Recorded pass/fail output" — met (per-phase CSVs plus this
phase's consolidated merge).

## Next step

Phase 06: certification — final compile verification across all relevant targets (including the root EA,
to catch any cross-file interference from the Analytics engine edits), final consolidated test-suite run,
and the program's certification record.
