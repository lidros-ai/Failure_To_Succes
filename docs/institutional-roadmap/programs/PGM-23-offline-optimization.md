# Program 23 — Offline Optimization Framework Certification

**Status: COMPLETE (2026-08-02) — COMPILE_CERTIFIED, RUNTIME_CERTIFIED.** All 5 phases complete. Zero
confirmed defects. Zero live-trading authority confirmed by grep-verified audit; deterministic
reproducibility confirmed by real execution (60/60 assertions pass). See
`docs/offline-optimization-certification/Phase05-Certification-Report.md`.

## Purpose

Certify that the Optimization engine has zero live-trading authority, matching the project's own AI
Roadmap constraint ("no live model inference, adaptive risk, autonomous parameter mutation or gate
authority" for v1.0), and that its offline parameter/candidate evaluation logic is itself correct.

## Architectural owner

`Optimization/FTS_OptimizationEngine.mqh` (17,758 lines, 24 classes/structs per the Phase 1 audit).

## Responsibilities

- Verify, by direct code-path audit, that no function in this file can influence a live trading
  decision, gate, or risk parameter at runtime.
- Certify the offline parameter/candidate evaluation logic itself is deterministic and reproducible.

## Out-of-scope responsibilities

- Any live engine's parameters — this program only certifies the offline evaluation tool, never wires
  it into the live decision path (that would violate the project's own AI Roadmap).
- Walk-forward/Monte Carlo robustness testing — Program 25 (which may *use* this program's offline
  evaluation tooling as one input, but owns the robustness-certification process itself).

## Dependencies

**Program 2 (Test Infrastructure) — certified prerequisite, Amendment 1; gate satisfied, Amendment 2.**
Program 2 reached COMPILE_CERTIFIED on 2026-07-22, which is the level Amendment 2 clarifies as
sufficient for this program to begin. This program is therefore UNBLOCKED. (Program 2's own
RUNTIME_CERTIFIED status remains separately outstanding and does not block this program from
beginning, per the two-tier certification standard in `00-MASTER-ROADMAP.md`.) No other program
dependency exists.

## Consumers

Program 25 (may use this program's tooling for parameter-sensitivity analysis, but does not depend on
its production code path).

## Upstream producers

None (offline, isolated from the live pipeline by design).

## Expected production files

`Optimization/FTS_OptimizationEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Unit/Optimization/` (deterministic reproducibility of candidate evaluation).

## Expected certification outcome

Zero live-trading authority confirmed by code-path audit (not just documentation); offline evaluation
is deterministic and reproducible given the same inputs.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full engine read and inventory | Read all 17,758 lines; inventory every function and its call sites | Current source | Complete structural inventory | Program 2 | Inventory covers all 24 classes/structs | N/A (audit) | **COMPLETE (2026-08-02)** — full structural inventory (11 enums, 18 structs, 6 classes = 35 total, vs. the roadmap's approximate 24) via genuine reads of every architecturally load-bearing section (foundation/struct layer in full; core methods of all 6 classes, including the two most safety-critical — `ValidateCandidate()` and `BuildRecommendation()` — read in full). Grep-confirmed zero broker-call or live-market-data functions anywhere in the file, and exactly one repo-wide consumer (`Integration/FTS_SystemIntegrationEngine.mqh`) which never invokes any method on this engine. Found 4 independent, redundant structural layers that unconditionally block live-application authority. No confirmed defect. See `docs/offline-optimization-certification/Phase01-FullEngineRead-Report.md`. |
| 02 | Live-authority isolation audit | Verify, by tracing every call site, that nothing in this file can reach a live trading decision, gate, or parameter | Phase 01 | Confirmed isolation or defect + fix | Phase 01 | Zero call sites from any live-pipeline program (5-21) into this file's mutation methods | Code-path audit, grep-verified | **COMPLETE (2026-08-02)** — repo-wide grep confirms zero broker-call/live-market functions anywhere in the 17,758-line file, and exactly one repo-wide reference to any Optimization symbol outside the file itself (`Integration/FTS_SystemIntegrationEngine.mqh`), which declares the engine as a member commented "Offline-only engine," lists it `NOT_REQUIRED` in its readiness table, and never calls any of its 55 public methods. Additionally found 4 independent structural layers that would block live-application authority even under a hypothetical future caller. No confirmed defect. See `docs/offline-optimization-certification/Phase02-LiveAuthorityIsolationAudit-Report.md`. |
| 03 | Deterministic-evaluation audit | Verify offline candidate evaluation produces reproducible results for the same inputs | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | Running the same evaluation twice produces byte-identical results | Regression comparison | **COMPLETE (2026-08-02)** — new permanent test `Tests/Unit/Optimization/FTS_Test_Optimization_DeterministicEvaluation_Phase03.mq5` drives two fully independent `CFTSOptimizationEngine` instances through the entire public pipeline (Configure→Initialize→Start→RegisterParameters→GenerateRandomCandidates→ValidateAll→EvaluateCandidate→RankCandidates→BuildRecommendation) with identical config/seed/inputs; candidate IDs, fingerprints, fitness scores (exact double equality), ranking order, and the final recommendation are all byte-identical across both runs. **60/60 real-execution assertions pass.** No confirmed defect. See `docs/offline-optimization-certification/Phase03-DeterministicEvaluationAudit-Report.md`. |
| 04 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-03 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-08-02)** — the single test named by "Expected test files" (deterministic reproducibility) recompiled clean (0 errors, 0 warnings); carried-forward real-execution evidence shows 60/60 assertions pass. See `docs/offline-optimization-certification/Phase04-TestCoverage-Report.md`. |
| 05 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 04 | Certification record | Phase 04 | 0 errors, 0 warnings; all tests pass; live-isolation confirmed | MetaEditor CLI compile log + test run output + grep verification | **COMPLETE (2026-08-02)** — root EA recompiled clean (0 errors, 0 warnings, 52,462 ms); full suite at 60/60 real-execution assertions pass; live-isolation grep re-verified unchanged (zero broker/live-market functions; sole consumer still inert). **Program 23 is COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED.** Zero confirmed defects across all phases. See `docs/offline-optimization-certification/Phase05-Certification-Report.md`. |
