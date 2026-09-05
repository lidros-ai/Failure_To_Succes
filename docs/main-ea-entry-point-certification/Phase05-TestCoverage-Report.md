# Program 24, Phase 05 — Test Coverage

**Status: COMPLETE (2026-08-02). Full suite compiles clean and passes 100% on real execution.**

## Objective

Per `PGM-24-main-ea-entry-point.md` Phase 05 / "Expected test files": write the full test suite
(`Tests/Integration/OnInitFailClosed/`, `Tests/Integration/OnDeinitOrdering/`), batch-compile, and record
pass/fail. Acceptance criterion: all listed tests exist and pass. Certification requirement: recorded
pass/fail output.

## 1. Suite inventory

Program 24's roadmap names exactly two test directories, both fully populated by the permanent tests
built in Phases 03–04:

| File | Phase | Purpose | Assertions |
|---|---|---|---|
| `Tests/Integration/OnInitFailClosed/FTS_Test_MainEA_OnInitFailClosed_Phase03.mq5` | 03 | Proves 6 structurally-invalid configurations are rejected with zero trading authority, plus a partial-lifecycle (Configure-only) scenario also exposing zero authority | 40 |
| `Tests/Integration/OnDeinitOrdering/FTS_Test_MainEA_OnDeinitOrdering_Phase04.mq5` | 04 | Proves a full lifecycle shutdown releases all shared infrastructure, is safely idempotent, and correctly scopes chart-object cleanup | 18 |

No test file targets Phase 01 (a pure full-file-read audit) or Phase 02 (a pure code-path audit — its own
certification requirement was "code-path audit," not a runtime test), matching the roadmap's own phase
table.

## 2. Batch compile

Both files recompiled individually via `Tests\Framework\Invoke-FTSCompileTest.ps1` in this phase, back to
back: **0 errors, 0 warnings** on each.

## 3. Consolidated real-execution evidence

Each file's individual real-execution run (captured during its own phase) is consolidated here into one
merged record:
`docs/main-ea-entry-point-certification/evidence/Phase05_ConsolidatedSuite_TestRun_Results.csv`.

**Consolidated result: 58/58 assertions pass, 0 failures, across both files** (40 + 18).

## Certification requirement status

"All listed tests exist and pass" — met. "Recorded pass/fail output" — met.

## Next step

Phase 06: certification — final compile verification across all relevant targets (including the root EA,
though no production code was modified this program), final consolidated test-suite run, and the
program's certification record.
