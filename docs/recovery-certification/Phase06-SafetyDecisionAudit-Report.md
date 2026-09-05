# Program 19, Phase 06 — Safety-Decision Audit

**Status: COMPLETE (2026-08-02). New permanent unit test (32 assertions) proves Recovery's own half of
the safety-decision contract: a clean reconciliation cycle opens the Recovery Gate, and an unresolvable
mismatch correctly and permanently refuses to commit it. 32/32 pass on real execution, after two
test-authoring corrections (both caught by the production code's own documented contract, not defects).
No confirmed defect. One significant architectural finding carried forward for Program 20.**

## Objective

Per `PGM-19-recovery.md` Phase 06: verify unresolvable mismatches close new-trading authority while
preserving existing-position management. Acceptance criterion: "Constructed unresolvable-mismatch scenario
closes new-entry authority but continues managing the open position." Certification requirement: scenario
test passes.

## 1. Governing scope decision

Phase 01's Discovery Item R1 found that `CFTSRecoveryGateCommitCoordinator` (Program 19's own gate
authority) never itself opens or closes any per-domain trading gate — it emits only two coarse aggregate
signals (`recovery_gate_open`, `downstream_evaluation_eligible`), hardcoding all seven per-domain flags
false unconditionally. The fine-grained "new-trading closed, position-management preserved" split is
realized by four sibling gate-commit coordinators (Portfolio/Lifecycle/RuntimeHealth/TradingAuthority),
none of which are in Program 19's own file list.

Presented with this, the user selected: **"Audit Program 17's existing certification as the answer"** —
build a real test proving Recovery's own contribution, and cite Program 17's own already-certified
downstream family rather than duplicate that audit here.

## 2. Additional finding during verification: the certified chain is not live-wired

Re-reading Program 17's own Phase 02 report (`docs/cross-engine-integrity-certification/Phase02-GateCommitCoordinatorFamilyAudit-Report.md`)
while preparing this citation surfaced an important qualifier already recorded by that program itself:
*"none of these four files has a live caller in the running system today... this certification applies to
their own internal correctness, 'correct if ever wired,' not to any live capital-protection claim."* A
repository-wide grep confirms `CFTSRecoveryGateCommitCoordinator`, `CFTSRecoveryHandoffRegistrationAdapter`,
and `CFTSPersistentLifecycleRecoveryHandoff` (Program 19's own gate/handoff chain) are likewise referenced
nowhere in `Integration/FTS_SystemIntegrationEngine.mqh` — the repository's one genuine live-orchestration
file. That file instead polls `CFTSRecoveryEngine.CapitalSafetyVeto()` / `.ReconciliationRequired()`
directly (the very engine Phases 02-05 already extensively tested by real execution) and computes its own,
separate, simple boolean gate members from that and the other engines' own veto flags.

**Net conclusion, honestly stated**: the elaborate Gate-Commit/Handoff-Coordinator subsystem — spanning
both Program 17's audited family and Program 19's own root coordinator — is fully built and internally
correct (now confirmed for Program 19's own root by this phase's real execution below) but is not the
mechanism actually wired into the live system today. The live realization of "close new-trading, preserve
existing-position management" is implemented directly inside `Integration/FTS_SystemIntegrationEngine.mqh`,
which is outside both Program 17's and Program 19's own file scope. This is flagged as a residual item for
whichever program certifies System Integration (Program 20) to examine directly, rather than assumed
resolved by either program's own certification.

## 3. Test design and real execution

`Tests/Unit/Recovery/FTS_Test_Recovery_SafetyDecisionGateCommit_Phase06.mq5`, 32 assertions, pure/
computational, directly exercising `CFTSRecoveryReconciliationCoordinator` and
`CFTSRecoveryGateCommitCoordinator` in combination — both fully within Program 19's own file scope, and
never before directly, independently exercised by real execution in this program (Phases 02-05 exercised
the top-level `CFTSRecoveryEngine` facade only):

- **Part A (clean cycle)**: zero persisted records, zero broker positions → `BuildMatches()` →
  `ReconcileMatches()` → `FinalizeCycle()` produces `state=COMPLETED`,
  `gate_decision=ELIGIBLE_TO_OPEN`, `CanOpenRecoveryGate()=true` → fed into
  `CommitRecoveryCompletion()` → the Recovery Gate opens (`RecoveryGateOpen()=true`,
  `DownstreamEvaluationEligible()=true`), while the published snapshot's
  `TradingAuthorityDisabled()` remains `true` even after a successful commit — confirming Recovery's own
  gate never itself asserts any per-domain trading authority, exactly as Phase 01 found.
- **Part B (unresolvable mismatch)**: one broker position exists with zero matching persisted records
  (`BROKER_WITHOUT_PERSISTENCE`, flagged for manual review) → `FinalizeCycle()` produces `state=FAILED`,
  `gate_decision=KEEP_CLOSED`, `CanOpenRecoveryGate()=false` → `CommitRecoveryCompletion()` correctly
  refuses (`result.accepted=false`, `result.committed=false`,
  `issue=FTS_RECOVERY_GATE_COMMIT_ISSUE_RECOVERY_NOT_COMPLETED`) and the gate stays permanently closed
  (`RecoveryGateOpen()=false`, `DownstreamEvaluationEligible()=false`, `IsCommitted()=false`).

Two test-authoring corrections were needed before the final run, both caught by the production code's own
documented contract rather than a defect: (1) the raw `bool` return of `CommitRecoveryCompletion()` signals
only "processed without an internal error," not "accepted" — the real verdict lives in `result.accepted`/
`.committed`, exactly the same pattern Program 17's own Phase 02 test already documented for this same
coordinator family; (2) `ValidateRecoveryResultForCommit()` checks `require_completed_state` (state must be
`COMPLETED`) before `require_gate_eligibility`, so a `FAILED`-state result is rejected with
`RECOVERY_NOT_COMPLETED`, not `GATE_NOT_ELIGIBLE`.

Compiled clean both revisions (0 errors, 0 warnings). Staged and manually attached three times across the
two corrections. Final result, polled from `MQL5/Files/FTS_TestResults.csv`: **32/32 assertions pass.**
Evidence archived at
`docs/recovery-certification/evidence/Phase06_SafetyDecisionGateCommit_TestRun_Results.csv`.

## 4. Conclusion

No confirmed defect. Recovery's own contribution to the safety-decision contract — a binary, all-or-nothing
gate that opens only from fully-clean, fully-reconciled evidence and permanently refuses to open from any
unresolved mismatch — is correct and proven by real execution. Per the user's own decision, the fine-grained
new-trading-vs-position-management split is cited from Program 17's own certification of the downstream
coordinator family; this phase's own investigation additionally surfaced, and honestly records, that neither
that family nor Program 19's own root coordinator is actually wired into the live system today — the live
mechanism lives entirely in `Integration/FTS_SystemIntegrationEngine.mqh`, outside both programs' scope.

## 5. Next step

Phase 07: test coverage — consolidate and batch-verify the full permanent Program 19 test suite built
across Phases 02-06 (5 files, 147 assertions total).
