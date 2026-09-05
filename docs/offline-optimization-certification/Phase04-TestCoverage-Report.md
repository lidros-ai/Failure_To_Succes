# Program 23, Phase 04 — Test Coverage

**Status: COMPLETE (2026-08-02). Full suite compiles clean and passes 100% on real execution.**

## Objective

Per `PGM-23-offline-optimization.md` Phase 04 / "Expected test files": write the full test suite for
this program (`Tests/Unit/Optimization/` — deterministic reproducibility of candidate evaluation),
batch-compile, and record pass/fail. Acceptance criterion: all listed tests exist and pass. Certification
requirement: recorded pass/fail output.

## 1. Suite inventory

Program 23's roadmap names exactly one test concern for its "Expected test files": deterministic
reproducibility of candidate evaluation. That concern is fully covered by the single permanent test built
in Phase 03:

| File | Phase | Purpose | Assertions |
|---|---|---|---|
| `Tests/Unit/Optimization/FTS_Test_Optimization_DeterministicEvaluation_Phase03.mq5` | 03 | Proves the entire candidate-generation-through-recommendation pipeline produces byte-identical output across two independent engine instances given identical config/seed/inputs | 60 |

No test file targets Phase 01 (a pure structural-inventory audit) or Phase 02 (a pure grep-verified
static code-path audit — its own certification requirement was "code-path audit, grep-verified," not a
runtime test). This matches the roadmap's own phase table, which requires a runtime test only for Phase
03.

## 2. Batch compile

The file recompiled cleanly via `Tests\Framework\Invoke-FTSCompileTest.ps1` in this phase: **0 errors, 0
warnings.**

## 3. Real-execution evidence

Carried forward from Phase 03 (same session, same file, unmodified since its passing run):
`docs/offline-optimization-certification/evidence/Phase03_DeterministicEvaluation_TestRun_Results.csv` —
**60/60 assertions pass, 0 failures.**

## Certification requirement status

"All listed tests exist and pass" — met. "Recorded pass/fail output" — met.

## Next step

Phase 05: certification — final compile verification (including the root EA, to catch any cross-file
interference — though no production code in `Optimization/FTS_OptimizationEngine.mqh` was modified this
program, so none is expected), final consolidated test-suite run, live-isolation grep re-verification,
and the program's certification record.
