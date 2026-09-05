# Program 19, Phase 05 — Orphan-Restart Audit

**Status: COMPLETE (2026-08-02), CONFIRMED DEFECT FOUND AND RESOLVED (REM-P19-001). New permanent
scenario test (29 assertions) proves an orphan (unknown FTS-owned broker position with no expected
internal record) is correctly resolved across three configuration branches: default (auto-repaired
internally, stays cautious), opt-out (fully absorbed, operational), and FAIL_CLOSED (refused and vetoed).
29/29 pass on real execution after remediation. One confirmed defect found by real execution, root-caused,
fixed, and verified with no regression across Phases 02-04.**

## Objective

Per `PGM-19-recovery.md` Phase 05: verify restart-specific orphan transactions are correctly resolved.
Acceptance criterion: "Constructed orphan-at-restart scenario is correctly resolved." Certification
requirement: scenario test (`OrphanRestart`) passes.

## 1. Scenario construction

An orphan restart position: a broker position carrying the FTS magic number (so `ClassifyOwnership()`
marks it `fts_owned`, not foreign/manual) with zero matching expected/internal records — the repository's
own bookkeeping was lost or never written, while the broker-side trade genuinely exists. Recovery
classifies this via `BuildUnmatchedBrokerItem()` as `FTS_RECOVERY_ITEM_UNKNOWN_BROKER_POSITION`.

## 2. First real-execution run: confirmed defect discovered

The test's first attempt predicted the default `RECONCILE_AND_RECONSTRUCT` mode would fully absorb the
orphan with no veto (since `CFTSRecoveryDecisionEngine::BuildDecision()` approves `RECONSTRUCT_POSITION`
with `capital_safety_veto=false` for this item type when reconstruction mode is enabled). Real execution
showed this was only half correct: the Decision Engine's own approval matched prediction, but the
**top-level** run result showed `reconciliation_required=true`, `capital_safety_veto=true`,
`operational=false` — the opposite of what a naive read of the Decision Engine alone would suggest.

Investigating this by real execution (not assumption) led to REM-P19-001 (see
`docs/recovery-certification/remediation-register.md` for the full root-cause trace): a second, independent
gate (`CFTSRecoveryMissingPositionCoordinator`, driven by `fail_on_unknown_fts_position`, default `true`)
re-flags the same unknown position regardless of the Decision Engine's own outcome, and — this is the
confirmed defect — attempting to opt out of that second gate (`fail_on_unknown_fts_position=false`) didn't
produce the intended non-blocking outcome at all; it caused `FTSValidateRecoveryHealth()` to reject the
health record outright, forcing the entire engine into a hard `FAILED` state via `FailRun()`.

**User selected "Remediate now."** Fixed by relaxing `FTSValidateRecoveryHealth()`'s over-strict invariant
(full detail in the remediation register). Root EA recompiled clean; Phase 05's own test extended with a
dedicated sub-scenario proving the opt-out now works as intended; Phases 02-04's own permanent tests
re-run unchanged in the same consolidated session (31/31, 32/32, 23/23) to confirm no regression.

## 3. Final test design (post-remediation)

`Tests/Scenario/OrphanRestart/FTS_Scenario_OrphanRestart_Phase05.mq5`, 29 assertions, pure/computational:

- **Part A (default config)**: proves the orphan's internal state genuinely gets reconstructed
  (`FTS_RECOVERY_EXECUTION_RECONSTRUCTED`, `successful=true`, `broker_mutation_attempted=false`) while the
  top-level run correctly stays non-operational (`reconciliation_required=true`, `capital_safety_veto=true`,
  `result=RECONCILIATION_REQUIRED`) — documenting the genuine, intentional layered-fail-closed design: two
  independent config gates (`recovery_mode` via the Decision Engine, `fail_on_unknown_fts_position` via the
  Missing-Position Coordinator) both apply to the same discrepancy, and either one alone is sufficient to
  keep the run non-operational.
- **Part A2 (default `recovery_mode` + `fail_on_unknown_fts_position=false`)**: proves — post-fix — the
  fully-safe, operational, non-vetoed outcome is genuinely reachable, isolating that config flag as the
  actual (now-working) opt-out mechanism.
- **Part B (`FTS_RECOVERY_MODE_FAIL_CLOSED`)**: proves the identical orphan is refused reconstruction
  entirely at the Decision Engine level (`reconstruction_count=0`) and vetoed
  (`result=RECONCILIATION_REQUIRED`), confirming the Decision Engine's own outcome genuinely depends on
  `recovery_mode`.

All three parts also confirm `broker_mutation_attempted=false` on every resulting execution record —
Recovery never attempts a broker mutation for an orphan, whether absorbing or refusing it.

## 4. Real execution

Final run (post-remediation, consolidated with Phases 02-04's re-runs): **29/29 assertions pass.** Evidence
archived at `docs/recovery-certification/evidence/Phase05_OrphanRestart_And_Regression_TestRun_Results.csv`.

## 5. Disposition

**REM-P19-001 (confirmed defect, RESOLVED)**: see remediation register. No other confirmed defect from this
phase.

## 6. Next step

Phase 06: safety-decision audit — read and test `CFTSRecoverySafetyCoordinator` and the
`CFTSRecoveryGateCommitCoordinator` family specifically, verifying (per Discovery Item R1 from Phase 01)
that the "close new-trading authority while preserving existing-position management" responsibility is
correctly realized through Recovery's coarse two-signal authority model plus the sibling per-domain gate
coordinators, not by Recovery itself opening/closing individual domains.
