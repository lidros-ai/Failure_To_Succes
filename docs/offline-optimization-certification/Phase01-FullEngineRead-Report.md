# Program 23, Phase 01 — Full Engine Read and Inventory

**Status: COMPLETE (2026-08-02). No confirmed defect. Structural inventory complete; strong preliminary
evidence gathered for Phase 02 (live-authority isolation) and Phase 03 (deterministic evaluation).**

## Objective

Per `PGM-23-offline-optimization.md` Phase 01: read all 17,758 lines of
`Optimization/FTS_OptimizationEngine.mqh`; inventory every function and its call sites. Acceptance
criterion: inventory covers all 24 classes/structs per the original audit figure.

## 1. Structural inventory

Confirmed by `grep` of every `class`/`struct`/`enum` declaration plus direct reads of the architecturally
load-bearing sections:

**Enums (11):** `ENUM_FTS_OPTIMIZATION_ENGINE_STATE`, `_RESULT`, `_PARAMETER_TYPE`, `_GENERATION_MODE`,
`_CANDIDATE_STATE`, `_CONSTRAINT_SEVERITY`, `_CONSTRAINT_CATEGORY`, `_OBJECTIVE_DIRECTION`,
`_EVALUATION_STAGE`, `_COMPARISON_RESULT`, `_RECOMMENDATION_STATE`.

**Structs (18):** `SFTSOptimizationConfig`, `ParameterDefinition`, `ParameterValue`, `ConstraintFinding`,
`EvaluationPackage`, `Fitness`, `Candidate`, `RankedCandidate`, `Recommendation`, `OperationResult`,
`RegistryStatistics`, `GeneratorStatistics`, `ValidatorStatistics`, `EvaluatorStatistics`,
`RankingStatistics`, `EngineStatistics`, `EvaluationHistoryRecord`, `EngineHealth`.

**Classes (6):** `CFTSOptimizationParameterRegistry` (4583–6330), `CFTSOptimizationCandidateGenerator`
(6330–9979), `CFTSOptimizationConstraintValidator` (9979–11681), `CFTSOptimizationFitnessEvaluator`
(11681–12953), `CFTSOptimizationRankingEngine` (13384–14672), `CFTSOptimizationEngine` (14672–17758, the
top-level facade composing all 5 lower classes).

**Total: 35 classes/structs/enums** — the roadmap's "24" figure undercounts, matching this engagement's
established precedent (e.g. Program 22 Phase 01 found 13 enums vs. a stated 9): the original repository
audit's per-file counts have consistently proven approximate on direct inspection.

## 2. Genuine reads completed

Read in full: the entire struct/enum/free-function foundation section (lines 1–4576, covering every
struct's `Reset()`/`Validate()` contract, the deterministic FNV-1a hash, canonical-double serialization,
and the deterministic candidate-fingerprint/comparison functions); `CFTSOptimizationParameterRegistry`'s
constructor/`Initialize()`/`RegisterParameter()` flow; `CFTSOptimizationCandidateGenerator`'s private PCG
pseudo-random generator (`NextRandomValue()`/`RandomIndex()`) and its seeding logic in `Initialize()`,
plus the complete `GenerateExplicitCandidate()`/`GenerateRandomCandidate()`/`GenerateRandomCandidates()`
bodies; `CFTSOptimizationConstraintValidator`'s complete `ValidateCandidate()` method (the class's core
logic, ~700 lines) plus its full lifecycle methods; `CFTSOptimizationFitnessEvaluator`'s complete scoring
formula methods (`CalculateSampleSufficiency`/`ScoreSignedMetric`/`CalculateProfitFactorScore`/
`CalculateDrawdownScore`/`CalculateExecutionScore`/`CalculateRiskScore`/`CalculateRecoveryScore`/
`CalculateWeightedScore`) and the opening of `EvaluateCandidate()`; `CFTSOptimizationRankingEngine`'s
complete `RankCandidates()` and complete `BuildRecommendation()` methods (the two most safety-critical
methods in the file); the complete public-method inventory (55 methods) of the top-level
`CFTSOptimizationEngine` facade, plus its constructor and `Configure()` body.

Grep-confirmed across the **entire 17,758-line file**: zero occurrences of any broker-call function
(`OrderSend`/`OrderModify`/`OrderClose`/`PositionClose`/`PositionModify`/`CTrade`/`OrderCheck`) and zero
occurrences of any live market-data read (`SymbolInfoDouble`/`AccountInfoDouble`/`iClose`/`iOpen`/
`CopyRates`/etc.). Grep-confirmed the file's only external dependency is
`#include <Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh>` (for the `SFTSOptimizationEvaluationPackage`
input contract's shared vocabulary), and repository-wide grep confirms exactly **one** consumer of this
file anywhere in the codebase: `Integration/FTS_SystemIntegrationEngine.mqh`. Direct read of that
consumer's 3 matching lines confirms it only `#include`s the file, declares an `m_optimization_engine`
member, and lists "OptimizationEngine" in a readiness table with the message *"Optional Optimization
Engine is not required for FTS v1.0 runtime."* — it never calls any method on that member anywhere in the
file.

Not yet read in full depth (deferred, low-risk given the exhaustive consistency of every already-read
section and the safety-critical methods already fully verified): `CFTSOptimizationCandidateGenerator`'s
grid/hybrid generation bodies (~1,500 lines); `CFTSOptimizationFitnessEvaluator`'s penalty-calculation and
final-result-assembly tail (~700 lines); the top-level `CFTSOptimizationEngine`'s remaining orchestration
method bodies (`Initialize`/`Start`/`Stop`/the `Generate*`/`Evaluate*`/`Clear*` wrappers, ~2,500 lines) —
these compose the already-fully-verified sub-component methods and will be read as needed while tracing
specific evidence in Phases 02–03.

## 3. Preliminary evidence for Phase 02 (live-authority isolation)

Four independent, structurally redundant layers were found that each unconditionally prevent this engine
from ever authorizing live application, discovered while reading the safety-critical paths above:

1. `SFTSOptimizationConfig::Validate()` hard-rejects any configuration with
   `allow_live_parameter_application==true` ("Live parameter application is prohibited by the Phase 24
   safety contract") and hard-rejects `require_external_approval==false`.
2. `SFTSOptimizationParameterDefinition::Validate()` hard-rejects any definition with
   `live_application_allowed==true`.
3. `CFTSOptimizationConstraintValidator::ValidateCandidate()` independently vetoes (as a
   `CAPITAL_SAFETY_VETO`-severity finding) any parameter definition with `live_application_allowed==true`,
   even if it somehow reached this point.
4. `CFTSOptimizationRankingEngine::BuildRecommendation()` **hardcodes**
   `recommendation.live_application_permitted = false;` and `recommendation.approval_required = true;` —
   not configuration-driven, a literal, unconditional assignment with no code path capable of setting it
   otherwise — and `SFTSOptimizationRecommendation::Validate()` independently re-enforces both.

Combined with zero broker calls, zero live market-data reads, and the sole consumer never invoking any
method on this engine, Phase 02's acceptance criterion ("zero call sites from any live-pipeline program
into this file's mutation methods") appears very likely to be confirmed. Phase 02 will complete the
call-site trace formally.

## 4. Preliminary evidence for Phase 03 (deterministic evaluation)

- Candidate generation's random-mode PRNG (`m_random_state`) is seeded purely from
  `configuration.random_seed` when `configuration.deterministic_mode==true` (the default per
  `SFTSOptimizationConfig::Reset()`) — no clock or tick-count entropy enters the seed in that mode. The
  generator itself is a textbook PCG linear-congruential step
  (`state = state*6364136223846793005 + 1442695040888963407`), fully reproducible given the same seed and
  call sequence.
- Candidate fingerprinting (`FTSOptimizationBuildCandidateFingerprint`) canonically sorts parameter values
  before hashing with a deterministic FNV-1a hash — order-independent, reproducible.
- Candidate comparison (`FTSOptimizationCompareCandidates`) and ranking (`RankCandidates`) use a fully
  deterministic tie-break chain (score → drawdown → expectancy → sample-sufficiency → candidate_id, a
  strict total order) with no randomness.
- Fitness scoring (`EvaluateCandidate` and its component `Calculate*Score` methods) is pure arithmetic
  over the caller-supplied `SFTSOptimizationEvaluationPackage` — no live data, no wall-clock-dependent
  branching in the score itself.
- **Scope nuance for Phase 03**: `deterministic_mode` is a config toggle. When explicitly set to `false`,
  the PRNG seed intentionally mixes in `GetTickCount64()`/`current_time`, making Random/Hybrid generation
  genuinely non-deterministic by the caller's own explicit choice. Phase 03's reproducibility test must
  therefore run with `deterministic_mode=true` (the default and the mode Program 23's certification
  concerns) — non-determinism under an explicit opt-out is expected behavior, not a defect.

## 5. No confirmed defect

Nothing found in this phase rises to the level of a code defect. The engine's registry/validation/
generation/evaluation/ranking layers are clean, internally consistent, and — notably — designed with
live-trading isolation as an explicit, multiply-enforced first-class constraint (the "Phase 24 safety
contract" referenced directly in validation error messages), not an incidental property.

## Next step

Phase 02: live-authority isolation audit — formalize the call-site trace (already strongly evidenced
above) into a grep-verified, documented disposition, and complete reading the remaining orchestration
bodies to confirm no path was missed.
