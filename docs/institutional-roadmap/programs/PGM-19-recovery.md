# Program 19 — Recovery & Restart Reconciliation Certification

**Status: COMPLETE (2026-08-02). COMPILE_CERTIFIED and RUNTIME_CERTIFIED. All 8 phases complete. One
confirmed defect (REM-P19-001) found and resolved same session.**

## Purpose

Certify the largest single file in the repository and its six supporting Core coordinators: restart
integrity, broker-state discovery, and reconciliation — the last line of defense against silent state
corruption after a restart or partial failure.

## Architectural owner

`Recovery/FTS_RecoveryEngine.mqh` (24,038 lines — the largest file in the repository), plus
`Core/FTS_RecoveryGateCommitCoordinator.mqh`, `Core/FTS_RecoveryHandoffRegistrationAdapter.mqh`,
`Core/FTS_RecoveryReconciliationCoordinator.mqh`, `Core/FTS_RestartRecoveryReconciliation.mqh`,
`Core/FTS_PersistentLifecycleRecoveryHandoffCoordinator.mqh`, `Core/FTS_PostExecutionRecoveryContract.mqh`
(deliberately separated from Program 17's general transaction-coordinator cluster, since these six exist
specifically for restart reconciliation).

## Responsibilities

- Broker-state discovery on restart (existing positions, pending orders).
- Reconciliation between durable repository state and actual broker state.
- Reconstruction of managed-position state after a clean or partial-failure restart.
- Safety decisions: when a mismatch is detected, closing new-trading authority while preserving
  existing-position management, per the project's Capital Preservation Philosophy.
- Orphan-transaction resolution as it specifically relates to restart (general orphan handling is
  Program 17's scope; restart-specific orphan resolution is this program's).

## Out-of-scope responsibilities

- General (non-restart) transaction/gate integrity — Program 17.
- Trade Lifecycle's own partial-commit detection — Program 16 (Recovery acts on what Lifecycle
  detects; it does not duplicate the detection logic itself).

## Dependencies

Program 16 (Trade Lifecycle), Program 17 (Cross-Engine Transaction & Gate Integrity), **Program 2 (Test
Infrastructure) — certified prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2 reached
COMPILE_CERTIFIED on 2026-07-22, which is the level Amendment 2 clarifies as sufficient for this
program to begin. This program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status
remains separately outstanding and does not block this program from beginning, per the two-tier
certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Program 20 (System Integration Orchestration), Program 22 (Analytics).

## Upstream producers

Programs 16, 17.

## Expected production files

`Recovery/FTS_RecoveryEngine.mqh` and the six Core recovery coordinators listed above — changes only
where audit phases find real defects.

## Expected test files

`Tests/Scenario/CleanRestart/`, `Tests/Scenario/ExistingPositionRestart/`,
`Tests/Scenario/PartialCommitRestart/`, `Tests/Scenario/OrphanRestart/` (all named per the repository
audit brief's required restart scenarios).

## Expected certification outcome

All four documented restart scenarios (clean, existing-position, partial-commit, orphan) are verified to
reconcile correctly; any unresolvable mismatch is confirmed to close new-trading authority while
preserving existing-position management.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full read of Recovery engine and its six coordinators | Read all 24,038 lines plus the six Core files in full | Current source | Complete structural inventory | Program 17 | Inventory covers every reconciliation path | N/A (audit) | **COMPLETE (2026-08-02)** — genuine full read of all 7 files (31,684 lines total). Confirms 10 classes in the main engine in a strict layered pipeline (Registry → BrokerDiscovery → PositionMapper → DecisionEngine → StateReconstructor → ExecutionCoordinator → DuplicateDetector/MissingPositionCoordinator → SafetyCoordinator → top-level facade), plus a second, independent trade-plan-persistence reconciliation subsystem across the 6 Core coordinators. Confirmed structural safety invariant: Recovery can never mutate the broker or increase exposure (`ExecutionCoordinator` hard-blocks any exposure-increasing/broker-mutating plan; no `OrderSend`/`PositionModify` call exists anywhere in the file). **Discovery Item R1 (architectural clarification)**: "close new-trading authority while preserving existing-position management" is implemented by *sibling* per-domain gate coordinators (Trading Authority/Health/Portfolio/Lifecycle), not by Recovery's own Gate Commit Coordinator, which only ever emits two coarse aggregate signals and hardcodes all seven per-domain gate flags false — carried into Phase 06. Discovery Items R2 (two harmless empty no-op loops) and R3 (Core coordinator family's broker query is caller-supplied, not self-queried) also recorded. No confirmed code defect. See `docs/recovery-certification/Phase01-FullEngineRead-Report.md`. |
| 02 | Broker-state discovery audit | Verify existing positions/pending orders are correctly discovered on restart | Phase 01 | Confirmed-correct or defect + fix | Phase 01 | Discovery matches actual broker state in a constructed restart test | Scenario test (`ExistingPositionRestart`) passes | **COMPLETE (2026-08-02)** — new permanent scenario test (31 assertions) proves `CFTSRecoveryBrokerDiscovery`'s magic-number-driven ownership classification (FTS-owned/manual/foreign-EA), default-exclusion and opt-in inclusion of manual/foreign positions, and fail-closed duplicate-ticket rejection, via both deterministic injection and a real, read-only query (`DiscoverFromBroker()`) against the live connected terminal. 31/31 pass on real execution, first run. No confirmed defect. See `docs/recovery-certification/Phase02-BrokerStateDiscoveryAudit-Report.md`. |
| 03 | Clean-restart reconciliation audit | Verify a restart with no open positions reconciles correctly | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | Clean restart produces no false reconciliation-required flag | Scenario test (`CleanRestart`) passes | **COMPLETE (2026-08-02)** — new permanent scenario test (32 assertions) proves the full `CFTSRecoveryEngine::RecoverInjected()` pipeline treats a zero-broker/zero-expected restart as fully operational with no false reconciliation-required flag or capital-safety veto, at every stage and in the published snapshot. 32/32 pass on real execution, first run. No confirmed defect. See `docs/recovery-certification/Phase03-CleanRestartReconciliationAudit-Report.md`. |
| 04 | Partial-commit restart audit | Verify a restart mid-transaction correctly detects and flags the mismatch | Phase 03 | Confirmed-correct or defect + fix | Phase 03; Program 16 | Constructed partial-commit restart is correctly flagged | Scenario test (`PartialCommitRestart`) passes | **COMPLETE (2026-08-02)** — new permanent scenario test (23 assertions) proves an expected-active/no-broker-match mismatch is correctly classified `FTS_RECOVERY_ITEM_MISSING_BROKER_POSITION` → `MARK_RECONCILIATION` → top-level `RECONCILIATION_REQUIRED` at every pipeline layer, with zero broker mutation attempted. 23/23 pass on real execution, first run. No confirmed defect. See `docs/recovery-certification/Phase04-PartialCommitRestartAudit-Report.md`. |
| 05 | Orphan-restart audit | Verify restart-specific orphan transactions are correctly resolved | Phase 04 | Confirmed-correct or defect + fix | Phase 04; Program 17 | Constructed orphan-at-restart scenario is correctly resolved | Scenario test (`OrphanRestart`) passes | **COMPLETE (2026-08-02), CONFIRMED DEFECT FOUND AND RESOLVED (REM-P19-001).** New permanent scenario test (29 assertions) proves an orphan (unknown FTS-owned broker position, no expected record) is correctly resolved across default/opt-out/FAIL_CLOSED configuration branches. **User selected "Remediate now"**: `FTSValidateRecoveryHealth()`'s over-strict invariant (any detected discrepancy must imply `reconciliation_required=true`) broke the `fail_on_unknown_fts_position=false`/`fail_on_missing_fts_position=false` opt-outs, forcing a hard engine FAILED state instead of the intended non-blocking WARNING outcome. Relaxed to the weaker, still-meaningful invariant that already holds by design (a discrepancy can never be silently reported HEALTHY). Root EA recompiles clean; 29/29 pass post-fix; Phases 02-04's own tests re-run unchanged (31/31, 32/32, 23/23) confirming no regression. See `docs/recovery-certification/Phase05-OrphanRestartAudit-Report.md` and `docs/recovery-certification/remediation-register.md`. |
| 06 | Safety-decision audit | Verify unresolvable mismatches close new-trading authority while preserving existing-position management | Phase 05 | Confirmed-correct or defect + fix | Phase 05 | Constructed unresolvable-mismatch scenario closes new-entry authority but continues managing the open position | Scenario test passes | **COMPLETE (2026-08-02)** — per the user's decision, cited Program 17's own certification of the sibling per-domain gate-commit coordinators (Portfolio/Lifecycle/RuntimeHealth/TradingAuthority) as the answer to the fine-grained new-trading-vs-position-management split; built and ran a new permanent unit test (32 assertions) proving Recovery's own contribution — `CFTSRecoveryReconciliationCoordinator` + `CFTSRecoveryGateCommitCoordinator` open the gate only from fully-clean evidence and permanently refuse an unresolvable mismatch. 32/32 pass on real execution (after two test-authoring corrections matching Program 17's own documented contract, not defects). **Additional finding**: re-confirmed Program 17's own disclosure that the entire gate-commit/handoff chain — including Program 19's own root coordinator — has no live caller in `Integration/FTS_SystemIntegrationEngine.mqh` today; the live mechanism there polls `CFTSRecoveryEngine.CapitalSafetyVeto()`/`.ReconciliationRequired()` directly. Flagged as a residual item for Program 20. No confirmed defect. See `docs/recovery-certification/Phase06-SafetyDecisionAudit-Report.md`. |
| 07 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-06 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-08-02)** — the full permanent 5-file, 147-assertion test suite recompiled fresh (0 errors, 0 warnings, all 5) and re-run consolidated in a single real-execution pass: 0 failures. See `docs/recovery-certification/Phase07-TestCoverage-Report.md`. |
| 08 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 07 | Certification record | Phase 07 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE (2026-08-02)** — root EA recompiled fresh: 0 errors, 0 warnings. Full permanent test suite (5 files, 147 assertions, from Phase 07's same-session run): 0 failures. **Program 19: COMPLETE, COMPILE_CERTIFIED, RUNTIME_CERTIFIED.** One confirmed defect (REM-P19-001) found and resolved same session. See `docs/recovery-certification/Phase08-Certification-Report.md`. |
