# Program 23, Phase 03 — Deterministic-Evaluation Audit

**Status: COMPLETE (2026-08-02). No confirmed defect. Determinism proven by real execution.**

## Objective

Per `PGM-23-offline-optimization.md` Phase 03: verify offline candidate evaluation produces reproducible
results for the same inputs. Acceptance criterion: running the same evaluation twice produces
byte-identical results. Certification requirement: regression comparison.

## 1. Mechanism confirmed by Phase 01's direct read

- Candidate generation's PRNG (`m_random_state`) is seeded purely from `configuration.random_seed` when
  `deterministic_mode==true` (the default) — no clock/tick entropy in that mode. The generator itself is
  a deterministic PCG linear-congruential step.
- Candidate fingerprinting canonically sorts parameter values before a deterministic FNV-1a hash.
- Candidate comparison/ranking uses a fully deterministic tie-break chain (score → drawdown → expectancy →
  sample-sufficiency → candidate_id) — no randomness.
- Fitness scoring is pure arithmetic over the caller-supplied evaluation package.

## 2. Real-execution proof

New permanent test:
`Tests/Unit/Optimization/FTS_Test_Optimization_DeterministicEvaluation_Phase03.mq5`. Pure/computational —
constructs two fully independent `CFTSOptimizationEngine` instances and drives each through the entire
public pipeline with identical configuration and identical hand-built inputs: `Configure` → `Initialize`
→ `Start` → `RegisterParameters` (3 parameters: 2 double, 1 boolean) → `GenerateRandomCandidates` (5
candidates, `deterministic_mode=true`, fixed `random_seed=20260802`) → `ValidateAllCandidates` →
`EvaluateCandidate` (once per candidate, against an identical fixed
`SFTSOptimizationEvaluationPackage`) → `RankCandidates` → `CopyRankedCandidates` → `BuildRecommendation`.
Zero broker calls, zero trades.

Both runs' results — captured only from `CopyRankedCandidates()`/`GenerateRandomCandidates()`/
`BuildRecommendation()` output, never shared state — are compared directly:

- **Candidate IDs**: identical across both runs (same generation sequence, same seed → same ID
  assignment).
- **Candidate fingerprints**: identical (deterministic PRNG + canonical hash).
- **Fitness scores**: identical to exact double equality (tolerance `0.0`) — pure arithmetic over
  identical inputs.
- **Ranking order**: identical (deterministic tie-break chain).
- **Final recommendation**: identical candidate ID, score, and fingerprint — and confirmed non-trivial
  (a real recommendation-eligible candidate was found in both runs, not a vacuous pass).

**Result: 60/60 assertions pass on real execution**
(`docs/offline-optimization-certification/evidence/Phase03_DeterministicEvaluation_TestRun_Results.csv`).
No confirmed defect.

## 3. Scope nuance (documented, not tested as a failure)

`deterministic_mode` is an explicit config opt-in/opt-out. When a caller sets it to `false`, the PRNG
seed intentionally mixes in `GetTickCount64()`/current time, making Random/Hybrid generation genuinely
non-deterministic by the caller's own explicit choice. This is not tested here as a negative case:
non-determinism under an explicit opt-out is expected behavior, not a defect, and is not meaningfully
demonstrable as a "regression" within a single script execution. The certified, default mode
(`deterministic_mode=true`) is what this phase's acceptance criterion concerns, and it is what was
proven above.

## Certification requirement status

"Regression comparison" — met: a real, permanent, dual-run regression-comparison test proves
byte-identical output end-to-end.

## Next step

Phase 04: test coverage — consolidate the Program 23 test suite (this Phase 03 test is also the entirety
of `Tests/Unit/Optimization/` per the roadmap's "Expected test files") and batch-verify.
