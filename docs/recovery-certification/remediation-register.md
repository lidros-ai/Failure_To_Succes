# Program 19 (Recovery) — Remediation Register

## REM-P19-001 — `fail_on_unknown_fts_position=false` / `fail_on_missing_fts_position=false` opt-outs broke `FTSValidateRecoveryHealth()`'s own consistency invariant, forcing a hard engine FAILED state instead of the intended non-blocking WARNING outcome

**Status: RESOLVED (2026-08-02).**

### Discovery

Found by real execution during Phase 05 (orphan-restart audit), not by static code read alone. The
Phase 05 test's Part A2 (default `recovery_mode=RECONCILE_AND_RECONSTRUCT` plus
`fail_on_unknown_fts_position=false`, intended to prove the "fully safe, non-vetoed" absorption path is
reachable) failed with `RecoverInjected()` itself returning `false` and the error message "Recovery
discrepancy lacks reconciliation requirement."

### Root cause

`CFTSRecoveryMissingPositionCoordinator::Evaluate()` correctly implements the opt-out: with
`fail_on_unknown_fts_position=false`, an unknown FTS-owned broker position is still counted
(`unknown_fts_position_count++`) but does **not** increment `reconciliation_count`, so
`result.reconciliation_required = (reconciliation_count > 0)` is correctly `false` and
`result.result = FTS_RECOVERY_MISSING_RESULT_WARNING` (not `RECONCILIATION_REQUIRED`) — the coordinator's
own intent is honored.

However, `CFTSRecoverySafetyCoordinator::BuildHealth()` sets
`health.unknown_fts_position_detected = missing_result.unknown_fts_position_count > 0` **unconditionally**
— it does not distinguish "detected and blocking" from "detected but explicitly downgraded to warning by
config." `FTSValidateRecoveryHealth()` then enforced a blanket forward invariant: *any* detected
discrepancy (`unknown_fts_position_detected || missing_fts_position_detected || duplicate_detected ||
mismatch_detected`) **must** correlate with `health.reconciliation_required == true`, or the health record
itself is rejected as invalid. That invariant is only true under the shipped defaults
(`fail_on_unknown_fts_position=true`, `fail_on_missing_fts_position=true`); it is false whenever an
operator has deliberately opted a discrepancy class out of blocking.

The practical consequence: `FTSValidateRecoveryHealth()` failing causes `CFTSRecoverySafetyCoordinator::Evaluate()`
to fail, which causes `CFTSRecoveryEngine::AnalyzePipeline()` to call `FailRun()` — putting the **entire**
Recovery engine into a hard `FTS_RECOVERY_ENGINE_FAILED` state with `capital_safety_veto=true` and
`reconciliation_required=true`. This is the *opposite* of what setting the opt-out flag to `false` is
supposed to achieve (a non-blocking `WARNING`, still operational) — and worse than simply staying
non-operational, since it manifests as an internal validation failure rather than a clean, classified
outcome. The same pattern applies symmetrically to `fail_on_missing_fts_position=false` via
`health.missing_fts_position_detected`, since `missing_result.missing_broker_position_count` is likewise
incremented unconditionally in `CFTSRecoveryMissingPositionCoordinator::Evaluate()`.

### Fix

`FTSValidateRecoveryHealth()` (`Recovery/FTS_RecoveryEngine.mqh`, ~line 2249): replaced the blanket
forward-implication check (`discrepancy_detected → reconciliation_required must be true`) with the weaker,
still-meaningful invariant that is actually true by design regardless of the opt-out flags: a detected
discrepancy can never be silently reported as fully `FTS_RECOVERY_HEALTH_HEALTHY`. `BuildHealth()`'s own
existing classification chain already guarantees this (a discrepancy always drives at least `WARNING` via
`missing_result.missing_state_detected`), so the fix requires no other code change — only the over-strict
validator assumption was wrong.

```
if(discrepancy_detected &&
   health.health == FTS_RECOVERY_HEALTH_HEALTHY)
  {
   error_message = "Recovery discrepancy is not reflected in health classification.";
   return(false);
  }
```

### Verification

- Root EA (`Failure_To_Success.mq5`) recompiled fresh: 0 errors, 0 warnings.
- Phase 05's own test (`FTS_Scenario_OrphanRestart_Phase05.mq5`) extended with a dedicated Part A2 proving
  the previously-broken opt-out path now correctly yields `reconciliation_required=false`,
  `capital_safety_veto=false`, `operational=true`, `result=COMPLETED_WITH_WARNING`. Real execution: 29/29
  assertions pass (up from the 19/24-pass, 5-fail first attempt that discovered this defect).
- No regression: Phases 02, 03, and 04's own permanent test files re-run in the same consolidated session
  — 31/31, 32/32, and 23/23 respectively, all unchanged.
- Evidence archived at
  `docs/recovery-certification/evidence/Phase05_OrphanRestart_And_Regression_TestRun_Results.csv`.

### Scope note

Only `FTSValidateRecoveryHealth()`'s single caller (`CFTSRecoverySafetyCoordinator::Evaluate()`) was
affected; no other validator or consumer relies on the removed forward implication.
