# Program 19, Phase 01 — Full Engine Read and Structural Inventory

**Status: COMPLETE (2026-08-02). Genuine full line-by-line read of all 7 files in Program 19's scope
(31,684 lines total, matching the roadmap's own ~31,688-line estimate). No confirmed code defect. Three
discovery items recorded (two minor, one significant architectural clarification carried into Phase 06).**

## Objective

Per `PGM-19-recovery.md` Phase 01: read all lines across `Recovery/FTS_RecoveryEngine.mqh` and its six
supporting Core coordinators; inventory every class, struct, enum, and safety-decision path. Acceptance
criterion: inventory covers all architectural components. Certification requirement: N/A (audit).

## 1. Files read in full

| File | Lines | Read method |
|---|---|---|
| `Recovery/FTS_RecoveryEngine.mqh` | 24,038 | Genuine sequential read, every class body in full |
| `Core/FTS_RecoveryGateCommitCoordinator.mqh` | 1,529 | Genuine full read |
| `Core/FTS_RecoveryHandoffRegistrationAdapter.mqh` | 871 | Genuine full read |
| `Core/FTS_RecoveryReconciliationCoordinator.mqh` | 2,158 | Genuine full read |
| `Core/FTS_RestartRecoveryReconciliation.mqh` | 1,630 | Genuine full read |
| `Core/FTS_PersistentLifecycleRecoveryHandoffCoordinator.mqh` | 1,058 | Genuine full read |
| `Core/FTS_PostExecutionRecoveryContract.mqh` | 400 | Already fully read during Program 17 (re-confirmed unchanged) |
| **Total** | **31,684** | |

## 2. Structural inventory — `Recovery/FTS_RecoveryEngine.mqh`

Config/enum/validator library (lines 1-2432): `SFTSRecoveryConfig`, `SFTSRecoveryBrokerPosition`,
`SFTSRecoveryExpectedPosition`, `SFTSRecoveryItem`, `SFTSRecoveryDecisionRecord`,
`SFTSRecoveryStatistics`, `SFTSRecoveryHealth`, `SFTSRecoverySnapshot`, and the complete
`FTSValidateRecovery*` validation library.

Ten classes in a strict layered composition, each independently `Initialize()`d and orchestrated by the
top-level facade:

| Class | Lines | Role |
|---|---|---|
| `CFTSRecoveryRegistry` | 3465-4982 | Canonical store of broker positions and expected (internal) positions; formal state machine |
| `CFTSRecoveryBrokerDiscovery` | 4982-6266 | `DiscoverFromBroker()` (real `PositionsTotal()`/`PositionGetTicket()`/`PositionGet*()` query) and `DiscoverInjected()` (deterministic test path); classifies ownership (FTS-owned vs. foreign/manual) |
| `CFTSRecoveryPositionMapper` | 6266-8132 | `BuildMappings()` — matches broker positions against expected positions, producing one `SFTSRecoveryItem` per broker/expected pair or orphan |
| `CFTSRecoveryDecisionEngine` | 9551-11072 | `BuildDecision()` — fail-safe, priority-ordered decision tree converting one item into one decision (ACCEPT_EXISTING_STATE / RECONSTRUCT_POSITION / UPDATE_INTERNAL_STATE / MARK_RECONCILIATION / IGNORE_FOREIGN_POSITION / REJECT_DUPLICATE / FAIL_CLOSED / ABORT_RECOVERY) |
| `CFTSRecoveryStateReconstructor` | 11072-12764 | Translates each decision into a concrete `SFTSRecoveryReconstructionPlan` (internal-state-only; never a broker mutation) |
| `CFTSRecoveryExecutionCoordinator` | 13873-15835 | Executes plans deterministically into `SFTSRecoveryExecutionRecord`s; idempotent on duplicate plan IDs |
| `CFTSRecoveryDuplicateDetector` | 17273-18386 | Exhaustive cross-record identity-integrity scan (broker ticket, discovery ID, expected/managed/lifecycle/portfolio/execution-source ID, recovery-item ID, decision ID, plan ID, execution-record ID, plan-execution pairing) |
| `CFTSRecoveryMissingPositionCoordinator` | 18386-19576 | Referential-completeness scan: missing broker positions for active expected records, unknown FTS-owned broker positions, unresolved items, and orphaned decision→item / plan→decision / plan→broker / plan→expected / execution→plan references |
| `CFTSRecoverySafetyCoordinator` | 19576-20442 | Aggregates Duplicate + Missing findings into one `SFTSRecoveryHealth`/`capital_safety_veto` verdict |
| `CFTSRecoveryEngine` | 21225-24038 | Top-level facade: `RecoverFromBroker()` (live), `RecoverInjected()` (deterministic), `AnalyzeCurrentState()`; strictly-ordered pipeline Mapping → Decision → Reconstruction Planning → Execution → Safety |

## 3. Structural inventory — the 6 Core coordinators

These implement a **second, independent restart-reconciliation subsystem** specific to the durable
trade-plan persistence → Recovery Gate handoff pipeline (distinct from, and complementary to, the main
engine's generic expected-vs-broker matching):

- **`FTS_PersistentLifecycleRecoveryHandoffCoordinator.mqh`** (`CFTSPersistentLifecycleRecoveryHandoff`) —
  Lifecycle-side: `BeginCycle()` → `StageSave()` → `ConfirmSave()` (requires exact save-identity match and
  a durable/successful receipt) → `BuildRecoveryHandoff()`, producing an `SFTSRecoveryHandoff` record whose
  `Validate()` **hard-requires** `recovery_gate_must_remain_closed=true` and
  `broker_operation_performed=false` — a handoff can never itself assert trading authority.
- **`FTS_RecoveryHandoffRegistrationAdapter.mqh`** (`CFTSRecoveryHandoffRegistrationAdapter`) —
  Recovery-side consumer: `RegisterHandoff()` (validates fingerprint + full identity link to the persisted
  record, rejects duplicate handoff/position/lifecycle/storage-key) → `MatchAndReconcile()` →
  `FinalizeAndCommitGate()`.
- **`FTS_RecoveryReconciliationCoordinator.mqh`** (`CFTSRecoveryReconciliationCoordinator`) —
  `BuildMatches()` (ticket → opening-deal → opening-order fallback matching) → `ReconcileMatches()`
  (delegates per-item safety comparison to the item reconciler) → `FinalizeCycle()` (produces
  `SFTSRecoveryCoordinatorResult.gate_decision`: `ELIGIBLE_TO_OPEN` only when inventory/matching/
  reconciliation are complete, zero unmatched/duplicate/manual-review/invalid items, and zero pending or
  failed persistence saves; otherwise `KEEP_CLOSED`).
- **`FTS_RestartRecoveryReconciliation.mqh`** (`CFTSRestartRecoveryReconciler`) — the actual per-record
  safety-comparison engine. Confirmed fail-closed invariants: broker volume above the Risk-approved
  original volume is **always rejected**; a weaker (loosened) Stop-Loss is **always rejected**; a missing
  Stop-Loss is rejected by default (`reject_missing_stop_loss=true`); a safer Stop-Loss is accepted and
  flagged for a persistence save; an unexpected broker Take-Profit not matching the approved TP ladder is
  rejected only if `reject_unexpected_broker_take_profit` is enabled (default `false`).
- **`FTS_RecoveryGateCommitCoordinator.mqh`** (`CFTSRecoveryGateCommitCoordinator`) — the final authority
  gate. `CommitRecoveryCompletion()` only succeeds when the supplied `SFTSRecoveryCoordinatorResult`
  reports a completed, fully-reconciled, zero-pending/failed-save state (`ValidateRecoveryResultForCommit()`
  checks all of: exact cycle-ID match, completed state, `CanOpenRecoveryGate()`, inventory/matching/
  reconciliation/persistence-commit completeness, zero pending/failed saves, zero unmatched/duplicate/
  manual-review/invalid items, and result freshness within `maximum_result_age_seconds`).
- **`FTS_PostExecutionRecoveryContract.mqh`** — already fully audited in Program 17 (`CFTSDurablePartialCommitStore`,
  append-only completion archive, fresh record ID per save). No change since that read.

## 4. Significant architectural finding: how "close new-trading, preserve existing-position management" is actually implemented

The roadmap describes Recovery's safety responsibility as making "decisions... per the Capital Preservation
Philosophy" including implicitly the pattern (seen in prior programs) of closing new-trading authority while
preserving management of already-open positions. Reading `CFTSRecoveryGateCommitCoordinator` in full shows
this is **not** implemented as a two-tier authority inside Recovery itself. Its `SFTSRecoveryGateSnapshot`
carries seven per-domain gate flags (`portfolio_gate_open`, `lifecycle_gate_open`, `health_gate_open`,
`trading_gate_open`, `entry_gate_open`, `risk_gate_open`, `execution_gate_open`), but every code path in
this file — including a successful `CommitRecoveryCompletion()` — leaves all seven `false` and hardcodes
`trading_authority_enabled=false` unconditionally. `Validate()` actively **rejects** any snapshot where
`TradingAuthorityDisabled()` is not true.

A repository-wide grep for these seven field names confirms they are not dead: they are read/written by a
**separate family of already-existing, per-domain gate-commit coordinators**
(`Core/FTS_TradingAuthorityGateCommitCoordinator.mqh`, `Core/FTS_RuntimeHealthGateCommitCoordinator.mqh`,
`Core/FTS_PortfolioGateCommitCoordinator.mqh`, `Core/FTS_LifecycleGateCommitCoordinator.mqh`), consumed by
`Integration/FTS_SystemIntegrationEngine.mqh`. Recovery's own coordinator emits only two coarse aggregate
signals — `recovery_gate_open` and `downstream_evaluation_eligible` — meaning "it is now safe for every
other engine to run its own gate evaluation." The actual fine-grained decision of which domains open (e.g.
Lifecycle/Execution staying open to manage existing positions, while Entry/Risk stay closed to new trading)
is made independently by each of those sibling coordinators, not by Recovery. This is architecturally
consistent with strict separation of authority (Recovery cannot unilaterally grant trading authority in any
domain it doesn't own) and is not a defect, but it means **Phase 06's safety-decision audit must test the
downstream gate coordinators' consumption of Recovery's signal, not expect Recovery itself to open/close
per-domain gates.** Recorded as Discovery Item R1.

## 5. Confirmed safety invariant: Recovery never mutates the broker or increases exposure

`CFTSRecoveryExecutionCoordinator::BuildExecutionRecord()` hard-blocks (`FTS_RECOVERY_EXECUTION_BLOCKED`,
`capital_safety_veto=true`) any plan carrying `exposure_increasing=true` or `broker_mutation_required=true`,
regardless of what upstream classified. Reading every plan-classification path in
`CFTSRecoveryStateReconstructor::ApplyDecisionClassification()` confirms neither flag is ever set true for
any decision type — Recovery's reconstruction actions (`CREATE_INTERNAL_STATE`, `UPDATE_INTERNAL_STATE`)
only ever populate internal bookkeeping structs to mirror a position that already, independently exists on
the broker. No code path anywhere across the 24,038-line engine calls `OrderSend`, `PositionModify`, or any
other broker-mutating API. This structurally guarantees Recovery itself can never place, close, or modify a
trade — it can only accept, ignore, or flag for reconciliation.

## 6. Discovery items

- **Discovery Item R1 (architectural clarification, not a defect)**: see Section 4 above — Recovery's own
  Gate Commit Coordinator never opens any per-domain trading gate; that authority lives in sibling
  coordinators. Carried into Phase 06.
- **Discovery Item R2 (minor, dead code)**: `CFTSRecoveryMissingPositionCoordinator::Evaluate()` contains
  two empty no-op `for` loops with no body (lines ~18993-18997 iterating `item_count`, and ~19066-19070
  iterating `decision_count`), immediately followed by the real loop that does the equivalent work. Zero
  functional impact — confirmed by reading both loop bodies, which contain nothing. Likely a refactoring
  artifact. Not remediated (cosmetic only, no safety implication).
- **Discovery Item R3 (scope note)**: the Core coordinator family (`AddBrokerPosition()` on
  `CFTSRecoveryReconciliationCoordinator`) accepts caller-supplied `SFTSRestartBrokerPositionSnapshot`
  records — it does not itself call `PositionsTotal()`/`PositionGetTicket()`. The real broker query for this
  second reconciliation path therefore lives in whichever caller assembles those snapshots (expected to be
  `Integration/FTS_SystemIntegrationEngine.mqh`, outside Program 19's own file list). Phase 02's broker-
  discovery audit will test the main engine's own `CFTSRecoveryBrokerDiscovery` (which does call the real
  broker APIs directly) as the primary target.

No confirmed code defect in any implemented mechanism.

## 7. Next step

Phase 02: broker-state discovery audit — build `Tests/Scenario/ExistingPositionRestart/` exercising
`CFTSRecoveryBrokerDiscovery::DiscoverFromBroker()` (real, connected-terminal query, read-only) and
`DiscoverInjected()` (deterministic) to confirm ownership classification (FTS-owned vs. foreign/manual) is
correct.
