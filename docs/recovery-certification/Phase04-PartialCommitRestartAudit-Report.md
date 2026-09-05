# Program 19, Phase 04 — Partial-Commit Restart Audit

**Status: COMPLETE (2026-08-02). New permanent scenario test (23 assertions) proves a mid-transaction
mismatch — an internally expected, active position with no matching broker position — is correctly
detected, classified, and surfaced all the way to a top-level reconciliation-required, capital-safety-veto
run result, with zero broker mutation attempted. 23/23 pass on real execution, first run. No confirmed
defect.**

## Objective

Per `PGM-19-recovery.md` Phase 04: verify a restart mid-transaction correctly detects and flags the
mismatch. Acceptance criterion: "Constructed partial-commit restart is correctly flagged." Certification
requirement: scenario test (`PartialCommitRestart`) passes.

## 1. Scenario construction

Per the roadmap's own scope note, Program 16 (Trade Lifecycle) owns general partial-commit *detection*;
Program 19 (Recovery) *acts* on what a restart reveals. The constructed mismatch: one expected, active
internal position (`expected_active=true`, `broker_confirmation_expected=true`, as if Lifecycle had already
registered it before a crash) with **zero** matching broker positions — modeling a transaction that
committed internally but whose broker-side confirmation was lost or never completed.

## 2. Traced call path (confirmed by Phase 01's full read, re-verified here by execution)

`CFTSRecoveryPositionMapper::BuildMappings()` → unmatched active-and-confirmation-expected item →
`BuildMissingExpectedItem()` → `item_type = FTS_RECOVERY_ITEM_MISSING_BROKER_POSITION`,
`reconciliation_required = m_config.fail_on_missing_fts_position` (default `true`). →
`CFTSRecoveryDecisionEngine::BuildDecision()` → `decision = FTS_RECOVERY_DECISION_MARK_RECONCILIATION`,
`reconciliation_required=true`, `capital_safety_veto=true`. →
`CFTSRecoveryStateReconstructor::ApplyDecisionClassification()` → `action =
FTS_RECOVERY_RECONSTRUCTION_MARK_RECONCILIATION`. → `CFTSRecoveryExecutionCoordinator::BuildExecutionRecord()`
→ `result = FTS_RECOVERY_EXECUTION_RECONCILIATION_MARKED`, `broker_mutation_attempted=false`. →
`CFTSRecoverySafetyCoordinator` aggregates into `capital_safety_veto=true`,
`health=FTS_RECOVERY_HEALTH_RECONCILIATION_REQUIRED`. → top-level `CFTSRecoveryEngine.AnalyzePipeline()` →
`run_result.result = FTS_RECOVERY_RUN_RESULT_RECONCILIATION_REQUIRED`, `operational=false`.

## 3. Test design

`Tests/Scenario/PartialCommitRestart/FTS_Scenario_PartialCommitRestart_Phase04.mq5`, 23 assertions, pure/
computational (zero broker calls). Verifies the mismatch is caught and correctly classified at every layer
of the traced call path above — mapping result, decision result, safety result, and the top-level run
result and engine query methods (`CapitalSafetyVeto()`, `ReconciliationRequired()`, `IsOperational()`) all
agree. Also confirms the single resulting execution record has `broker_mutation_attempted=false` — proving
Recovery only ever flags the mismatch and never attempts to place, close, or modify anything on the broker,
even for an unresolved, veto-worthy mismatch.

## 4. Real execution

Compiled clean (0 errors, 0 warnings). Staged to `MQL5/Scripts/Failure_To_Success/` and manually attached
to a chart by the user. Result, polled from `MQL5/Files/FTS_TestResults.csv`: **23/23 assertions pass,
first run.** Evidence archived at
`docs/recovery-certification/evidence/Phase04_PartialCommitRestart_TestRun_Results.csv`.

## 5. No confirmed defect

The mismatch is neither silently dropped nor accepted as clean at any layer; it is correctly and
consistently flagged from the lowest-level mapping item all the way to the top-level run result, and
Recovery's structural inability to mutate the broker (confirmed by static read in Phase 01, now confirmed
by real execution here) holds even in this veto-triggering case. No confirmed defect.

## 6. Next step

Phase 05: orphan-restart audit — build `Tests/Scenario/OrphanRestart/` using the "unknown FTS-owned broker
position" classification path (a broker position with the FTS magic number but no matching expected
internal record), reading `CFTSRecoveryDuplicateDetector`/`CFTSRecoveryMissingPositionCoordinator`'s
unknown-position handling and the Decision Engine's `RECONSTRUCT_POSITION`/`FAIL_CLOSED` branch for
unknown-but-potentially-reconstructable positions.
