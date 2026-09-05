# Program 19, Phase 03 — Clean-Restart Reconciliation Audit

**Status: COMPLETE (2026-08-02). New permanent scenario test (32 assertions) proves the full top-level
`CFTSRecoveryEngine` pipeline treats a zero-broker/zero-expected-position restart as a healthy, fully
operational completion with no false reconciliation-required flag. 32/32 pass on real execution, first
run. No confirmed defect.**

## Objective

Per `PGM-19-recovery.md` Phase 03: verify a restart with no open positions reconciles correctly.
Acceptance criterion: "Clean restart produces no false reconciliation-required flag." Certification
requirement: scenario test (`CleanRestart`) passes.

## 1. Target mechanism

The full `CFTSRecoveryEngine::RecoverInjected()` orchestration (`Configure()` → `Initialize()` → `Start()`
→ `RecoverInjected()` with empty broker/expected arrays), exercising every pipeline stage in sequence:
Discovery → `CFTSRecoveryPositionMapper::BuildMappings()` → `CFTSRecoveryDecisionEngine::Evaluate()` →
`CFTSRecoveryStateReconstructor::BuildPlans()` → `CFTSRecoveryExecutionCoordinator::ExecutePlansDeterministic()`
→ `CFTSRecoverySafetyCoordinator::Evaluate()`.

Phase 01's full read had already located the specific guard against a false-positive on this exact case, in
`CFTSRecoverySafetyCoordinator::BuildHealth()`:

```
// A clean account with no Recovery work is a completed state.
// Zero plans and zero execution records mean that reconstruction
// was not required; they must not be interpreted as unavailable.
const bool reconstruction_not_required =
   reconstructor.PlanCount() == 0 && !decision_engine.ReconciliationRequired() &&
   !reconstructor.ReconciliationRequired() && !execution_coordinator.ReconciliationRequired();
```

This phase's job was to prove that comment's claim by real execution rather than accept it on the strength
of the code read alone.

## 2. Test design

`Tests/Scenario/CleanRestart/FTS_Scenario_CleanRestart_Phase03.mq5`, 32 assertions, pure/computational (zero
broker calls — deterministic injected empty arrays only):

- Every pipeline stage (`discovery_completed`, `mapping_completed`, `decisions_completed`,
  `reconstruction_planning_completed`, `execution_completed`, `safety_completed`) reports `true` even
  with zero items to process at each stage — confirming "available" flags are decoupled from item counts
  throughout the codebase (`m_mapping_available`, `m_decisions_available`, `m_plans_available`,
  `m_records_available` are all set unconditionally on successful — even empty — completion).
- The core acceptance criterion: `reconciliation_required == false` and `capital_safety_veto == false`.
- `operational == true`, `synchronized == true`, `result == FTS_RECOVERY_RUN_RESULT_COMPLETED` (not
  `RECONCILIATION_REQUIRED` or `VETOED`).
- All seven aggregate counts (`broker_position_count` through `safety_finding_count`) are exactly zero.
- The top-level engine's own query methods (`IsOperational()`, `CapitalSafetyVeto()`,
  `ReconciliationRequired()`) agree with the run result.
- The published `GetSnapshot()` output independently confirms `operational=true`,
  `reconciliation_required=false`, `capital_safety_veto=false`, `health=FTS_RECOVERY_HEALTH_HEALTHY`.

## 3. Real execution

Compiled clean (0 errors, 0 warnings). Staged to `MQL5/Scripts/Failure_To_Success/` and manually attached
to a chart by the user. Result, polled from `MQL5/Files/FTS_TestResults.csv`: **32/32 assertions pass,
first run.** Evidence archived at
`docs/recovery-certification/evidence/Phase03_CleanRestart_TestRun_Results.csv`.

## 4. No confirmed defect

The full pipeline correctly distinguishes "nothing to reconcile" from "reconciliation state unavailable" at
every stage, matching the source comment's own documented intent by real, not merely static, verification.
No confirmed defect.

## 5. Next step

Phase 04: partial-commit restart audit — build `Tests/Scenario/PartialCommitRestart/` using a constructed
mid-transaction mismatch (an expected/active internal position with no matching broker position — the
`MISSING_BROKER_POSITION` finding path confirmed in Phase 01's read of
`CFTSRecoveryMissingPositionCoordinator`) proving correct detection and flagging.
