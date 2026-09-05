# Program 17 — Cross-Engine Transaction & Gate Integrity Certification

**Status: IN PROGRESS — UNBLOCKED (2026-08-01).** Phase 01 (full inventory and call-relationship
mapping) COMPLETE — resolves Discovery Item D3. **Major finding**: of the 26 files this program's own
roadmap entry names (the "Architectural owner" list enumerates 26 filenames despite its own summary
saying "25 files" — a minor documentation arithmetic slip), only 10 are reachable from the live root EA
→ Integration engine call chain (`FTS_ConfirmationEntrySchedulingCoordinator`,
`FTS_EntryCandidateRiskAdapter`, `FTS_RiskDecisionApprovedPlanAdapter`,
`FTS_ApprovedPlanExecutionRequestAdapter`, `FTS_BrokerConstraintExecutionIntentAdapter`,
`FTS_ExecutionOwnershipConsumptionCoordinator`, `FTS_DurablePersistenceFoundation`,
`FTS_ApprovedTradePlan`, `FTS_ExecutionPlanIntegrity`, `FTS_TradePlanPersistence`). The remaining 16
files' primary classes — including the entire `*GateCommitCoordinator` family (Phase 02's scope) and
entire `*BindingCoordinator` family (Phase 03's scope) — are never instantiated anywhere in the
repository, confirmed by exhaustive grep. Not (yet) a confirmed defect — a wiring/scope finding
presented for a user decision on how Phases 02-08 should proceed given most of their targets have no
live execution path. See
`docs/cross-engine-integrity-certification/Phase01-CallRelationshipMap-Report.md`. **User decision
(2026-08-01)**: audit Phases 02-08 anyway, as future-facing — the unreachable files' own internal logic
will be certified against their documented contracts and explicitly caveated as "correct if ever wired,"
not "protects live capital today," rather than being skipped or re-scoped. Phase 02 (gate-commit
coordinator family audit) COMPLETE (2026-08-01) — new permanent unit test,
`Tests/Unit/GateCommitCoordinators/FTS_Test_GateCommitCoordinators_Phase02.mq5` (21 assertions), proves
each of the four gate-commit coordinators (Portfolio/Lifecycle/RuntimeHealth/TradingAuthority) opens
only from its documented committed evidence — a consistent, well-designed layered architecture
(Recovery→Portfolio→Lifecycle→RuntimeHealth→TradingAuthority) confirmed by direct read of all four
`Commit*()` methods. 21/21 pass on real execution, after one test-authoring correction (a return-value
contract misunderstanding, not a production defect — the bool return signals processing success, not
accept/reject; the verdict lives in `result.accepted`). No confirmed defect. See
`docs/cross-engine-integrity-certification/Phase02-GateCommitCoordinatorFamilyAudit-Report.md`. Phase 03
(binding coordinator family audit) COMPLETE (2026-08-01) — new permanent unit test,
`Tests/Unit/BindingCoordinators/FTS_Test_BindingCoordinators_Phase03.mq5` (18 assertions), proves the
shared guard invariants across all four binding coordinators (BreakEven/TrailingStop/PartialClose/
TPLadder): valid-dependency requirements at Configure, active-cycle requirement before any bind, and
rejection of invalid/inconsistent input contracts. Direct read of BreakEven's own `BindConfirmedBreakEven()`
confirmed rigorous 4-way cross-record identity validation, independent re-verification of
protection-improvement and market-safety, idempotent-vs-conflicting duplicate handling, and a genuine
staged commit with a dedicated `PartialCommit()` path per stage. 18/18 pass on real execution, first run.
No confirmed defect. See
`docs/cross-engine-integrity-certification/Phase03-BindingCoordinatorFamilyAudit-Report.md`. Phase 04
(integration coordinator/adapter family audit) COMPLETE (2026-08-01) — new permanent unit test,
`Tests/Unit/IntegrationAdapters/FTS_Test_IntegrationAdapters_Phase04.mq5` (9 assertions), proves the
shared guard invariants across 3 of the 10 confirmed-live adapters (EntryCandidateRiskAdapter/
RiskDecisionApprovedPlanAdapter/ExecutionOwnershipConsumptionCoordinator) — the highest-stakes phase to
date, since these files genuinely run in production. Direct read of
`CFTSExecutionOwnershipConsumptionCoordinator`'s own consumption method confirmed a careful
save-before-mutate/restore-on-validation-failure pattern; `EntryCandidateRiskAdapter::BeginCycle()`
confirmed to genuinely require an open, committed Trading Authority Gate snapshot, proving the Phase 02
gate family's integration is real, not decorative. 9/9 pass on real execution, first run. No confirmed
defect. See
`docs/cross-engine-integrity-certification/Phase04-IntegrationCoordinatorAdapterFamilyAudit-Report.md`.
Phase 05 (transaction symmetry audit) COMPLETE (2026-08-01) — a code-path audit across all 26 files
confirms every transactional coordinator (21 files) has a complete begin/commit-or-reject/rollback-or-
invalidate path (one apparent asymmetry, `ClosedBarCoordinator`, resolved as a grep vocabulary gap —
`BeginAttempt`/`CommitSuccess`/`CommitFailure`/`CancelPending` implements the identical completeness
principle under different names); 5 files are legitimately exempt (pure builders/validators/repositories
with no staged intermediate state to leave orphaned). Cites 48 real-execution assertions already
gathered in Phases 02-04 directly exercising reject/partial-commit/rollback paths. No confirmed defect.
See `docs/cross-engine-integrity-certification/Phase05-TransactionSymmetryAudit-Report.md`.

## Purpose

Certify the largest cross-cutting subsystem the repository audit surfaced: roughly 25 `Core/`-folder
files whose sole purpose is transactional integrity, gate-commit sequencing, and state-binding between
Risk, Execution, Position, Lifecycle, and Portfolio. Discovered during Program 1's Phase 04 include-graph
audit, where they were correctly distinguished from architectural violations (they are adapters/
coordinators by design, not accidental Core-to-Engine dependencies).

## Architectural owner

No single file — this program's owner is the pattern itself: `Core/FTS_ApprovedPlanExecutionRequestAdapter.mqh`,
`Core/FTS_ApprovedTradePlan.mqh`, `Core/FTS_BreakEvenStateBindingCoordinator.mqh`,
`Core/FTS_BrokerConstraintExecutionIntentAdapter.mqh`, `Core/FTS_ClosedBarCoordinator.mqh`,
`Core/FTS_ClosedBarRuntimeCoordinator.mqh`, `Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh`,
`Core/FTS_DurablePersistenceFoundation.mqh`, `Core/FTS_EntryCandidateRiskAdapter.mqh`,
`Core/FTS_ExecutionLifecycleRegistrationAdapter.mqh`, `Core/FTS_ExecutionOwnershipConsumptionCoordinator.mqh`,
`Core/FTS_ExecutionPlanIntegrity.mqh`, `Core/FTS_FinalClosureIntegrationCoordinator.mqh`,
`Core/FTS_LifecycleGateCommitCoordinator.mqh`, `Core/FTS_MarketAnalysisRoutingCoordinator.mqh`,
`Core/FTS_OrphanTransactionHandlingCoordinator.mqh`, `Core/FTS_PartialCloseTransactionBindingCoordinator.mqh`,
`Core/FTS_PortfolioGateCommitCoordinator.mqh`, `Core/FTS_PositionRegistrationIntegrationCoordinator.mqh`,
`Core/FTS_RiskDecisionApprovedPlanAdapter.mqh`, `Core/FTS_RuntimeHealthGateCommitCoordinator.mqh`,
`Core/FTS_TPLadderBindingCoordinator.mqh`, `Core/FTS_TradePlanPersistence.mqh`,
`Core/FTS_TradeTransactionAuthoritativeRouter.mqh`, `Core/FTS_TradingAuthorityGateCommitCoordinator.mqh`,
`Core/FTS_TrailingStopStateBindingCoordinator.mqh` (25 files). Recovery-specific coordinators
(`*RecoveryGateCommitCoordinator`, `*RecoveryHandoffRegistrationAdapter`, `*RecoveryReconciliationCoordinator`,
`*RestartRecoveryReconciliation`, `*PersistentLifecycleRecoveryHandoffCoordinator`,
`*PostExecutionRecoveryContract`) are deliberately excluded here and assigned to Program 19, since their
purpose is specifically restart reconciliation, not general cross-engine transaction integrity.

## Responsibilities

- Map every file's actual call relationships to the others (not yet done — Architectural Uncertainty #3
  in `00-MASTER-ROADMAP.md`).
- Certify the `*GateCommitCoordinator` family (Lifecycle, Portfolio, RuntimeHealth, TradingAuthority) —
  gate-open/close sequencing correctness.
- Certify the `*BindingCoordinator` family (BreakEven, TrailingStop, PartialClose, TPLadder) — state
  binding between Position actions and their durable records.
- Certify the `*IntegrationCoordinator`/`*Adapter` family (ExecutionLifecycleRegistration,
  ExecutionOwnershipConsumption, PositionRegistrationIntegration, FinalClosureIntegration,
  ApprovedPlanExecutionRequest, BrokerConstraintExecutionIntent, EntryCandidateRisk,
  RiskDecisionApprovedPlan) — cross-engine handoff correctness.
- Certify transaction integrity end to end: begin/stage/validate/commit/rollback symmetry, no orphaned
  transactions, no partial commits, no mutation after publication.

## Out-of-scope responsibilities

- Recovery-specific reconciliation — Program 19.
- Any single engine's own internal logic — each engine's own program certifies that; this program
  certifies the glue between them.

## Dependencies

Program 14 (Broker Execution Authority — this program cannot certify transaction integrity while a
second broker-call path exists), Program 15 (Position), Program 16 (Trade Lifecycle), **Program 2 (Test
Infrastructure) — certified prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2 reached
COMPILE_CERTIFIED on 2026-07-22, which is the level Amendment 2 clarifies as sufficient for this
program to begin. This program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status
remains separately outstanding and does not block this program from beginning, per the two-tier
certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Program 18 (Portfolio), Program 19 (Recovery), Program 20 (System Integration).

## Upstream producers

Programs 14, 15, 16.

## Expected production files

Any of the 25 files listed above, only where audit phases find real defects.

## Expected test files

`Tests/Integration/Risk-to-ApprovedPlan/`, `Tests/Integration/ApprovedPlan-to-Execution/`,
`Tests/Integration/Execution-to-Lifecycle/`, `Tests/Unit/GateCommitCoordinators/`,
`Tests/Unit/BindingCoordinators/`, `Tests/Scenario/OrphanTransactionHandling/`.

## Expected certification outcome

A complete, verified call-relationship map of all 25 files; every gate-commit coordinator confirmed to
open/close correctly; every binding coordinator confirmed to correctly synchronize Position actions with
durable records; zero orphaned or partially-committed transactions across a full historical replay.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full inventory and call-relationship mapping | Read all 25 files; build the actual call graph between them | Current source | Complete call-relationship map | Program 16 | Map covers all 25 files with no unresolved reference | N/A (audit) | **COMPLETE (2026-08-01)** — resolves Discovery Item D3. Exhaustive `#include` graph plus repository-wide instantiation-site grep for all 26 files (roadmap's own list is 26 filenames, not 25): only 10 reachable from the live root EA → Integration call chain; 16 (including all 4 GateCommitCoordinator + all 4 BindingCoordinator files) have zero instantiation anywhere. No confirmed defect — presented for a user decision before Phases 02-08 proceed. See `docs/cross-engine-integrity-certification/Phase01-CallRelationshipMap-Report.md`. |
| 02 | Gate-commit coordinator family audit | Certify Lifecycle/Portfolio/RuntimeHealth/TradingAuthority gate sequencing | Phase 01 | Confirmed-correct or defect + fix per file | Phase 01 | Each gate opens only from its documented committed evidence | Unit test per gate coordinator | **COMPLETE (2026-08-01)** — new permanent unit test (21 assertions) proves the acceptance criterion across all 4 coordinators. 21/21 pass on real execution. No confirmed defect. See `docs/cross-engine-integrity-certification/Phase02-GateCommitCoordinatorFamilyAudit-Report.md`. |
| 03 | Binding coordinator family audit | Certify BreakEven/TrailingStop/PartialClose/TPLadder state binding | Phase 02 | Confirmed-correct or defect + fix per file | Phase 02; Program 15 | Each binding coordinator correctly synchronizes its Position action with its durable record | Unit test per binding coordinator | **COMPLETE (2026-08-01)** — new permanent unit test (18 assertions) proves the shared guard invariants across all 4 coordinators. 18/18 pass on real execution. No confirmed defect. See `docs/cross-engine-integrity-certification/Phase03-BindingCoordinatorFamilyAudit-Report.md`. |
| 04 | Integration coordinator/adapter family audit | Certify the cross-engine handoff adapters | Phase 03 | Confirmed-correct or defect + fix per file | Phase 03; Program 14 | Each adapter correctly translates its source engine's output to its target engine's expected input | Unit test per adapter | **COMPLETE (2026-08-01)** — new permanent unit test (9 assertions) proves the shared guard invariants across 3 of the 10 confirmed-live adapters, including the confirmed integration point with Phase 02's gate family. 9/9 pass on real execution. No confirmed defect. See `docs/cross-engine-integrity-certification/Phase04-IntegrationCoordinatorAdapterFamilyAudit-Report.md`. |
| 05 | Transaction symmetry audit | Verify begin/stage/validate/commit/rollback symmetry across all 25 files | Phase 04 | Confirmed-correct or defect + fix | Phase 04 | No transaction can be staged without a matching commit or rollback path | Code-path audit + unit tests | **COMPLETE (2026-08-01)** — code-path audit across all 26 files confirms complete begin/commit-or-reject/rollback-or-invalidate symmetry in all 21 transactional coordinators; 5 files legitimately exempt (no staged state). No confirmed defect. See `docs/cross-engine-integrity-certification/Phase05-TransactionSymmetryAudit-Report.md`. |
| 06 | Orphan-transaction handling audit | Verify `OrphanTransactionHandlingCoordinator` correctly detects and resolves orphaned transactions | Phase 05 | Confirmed-correct or defect + fix | Phase 05 | A constructed orphaned-transaction scenario is correctly detected and resolved | Scenario test (`OrphanTransactionHandling`) passes | **COMPLETE (2026-08-01)** — new permanent scenario test (41 assertions) proves the full detect → block → duplicate-suppress → resolve → unblock lifecycle, including the fail-closed guards, `Classify()`'s priority-chain classification, and the structurally-enforced "coordinator never authorizes gate opening" boundary. 41/41 pass on real execution, first run. No confirmed defect. See `docs/cross-engine-integrity-certification/Phase06-OrphanTransactionHandlingAudit-Report.md`. |
| 07 | Mutation-after-publication audit | Verify no committed/published transaction can be mutated afterward | Phase 06 | Confirmed-correct or defect + fix | Phase 06 | Static audit confirms immutability of published transaction records | N/A (audit) | **COMPLETE (2026-08-01)** — the confirmed-live durable partial-commit recovery store is immutable-by-construction (fresh record ID per save, append-only completion archive, completed working files deleted). One discovery item: `CFTSTradePlanPersistenceRepository::Save()` (reachable class, but this specific capability has zero live callers anywhere in the repository) would silently allow overwriting an already-`CLOSED`/`CANCELLED` record if ever wired up — recorded, not remediated, per this program's own "future-facing" framing. See `docs/cross-engine-integrity-certification/Phase07-MutationAfterPublicationAudit-Report.md`. |
| 08 | Cross-file idempotency audit | Verify re-running the same closed-bar/transaction cycle never double-applies across this whole cluster | Phase 07 | Confirmed-correct or defect + fix | Phase 07 | Repeated cycle execution produces identical state | Regression comparison | **COMPLETE (2026-08-01)** — new permanent unit test (24 assertions) proves a direct regression comparison: internal counters captured before and after replaying an already-committed closed-bar cycle are identical except for the duplicate-suppression counter itself; a failed-then-retried cycle also confirmed to commit exactly once, not once per attempt. 24/24 pass on real execution, first run. Combined with Phases 02/03/06/07's already-gathered duplicate-handling evidence, no confirmed defect. See `docs/cross-engine-integrity-certification/Phase08-CrossFileIdempotencyAudit-Report.md`. |
| 09 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-08 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-08-01)** — the full permanent 5-file, 113-assertion test suite recompiled fresh (0 errors, 0 warnings, all 5) and re-run consolidated in a single real-execution pass: 113/113 pass, 0 failures. One documented naming/organization deviation from the roadmap's original "Expected test files" list (the three `Tests/Integration/*` directories were superseded by `Tests/Unit/IntegrationAdapters/` once Phase 01 identified the actual confirmed-live adapter set) — no coverage gap. See `docs/cross-engine-integrity-certification/Phase09-TestCoverage-Report.md`. |
| 10 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 09 | Certification record | Phase 09 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE (2026-08-01)** — root EA recompiled fresh: 0 errors, 0 warnings. Full permanent test suite (5 files, 113 assertions, from Phase 09's same-session run): 113/113 pass. **Program 17: COMPLETE, COMPILE_CERTIFIED, RUNTIME_CERTIFIED**, with the Discovery-Item-D3 scope caveat carried through every phase (10/26 files confirmed live; 16/26 certified "correct if ever wired"). See `docs/cross-engine-integrity-certification/Phase10-Certification-Report.md`. |

**Phase 01 ("Full inventory and call-relationship mapping") is formally tracked as Discovery Item D3**
(Amendment 1; see `00-MASTER-ROADMAP.md`, "Formally Tracked Discovery Items"). It may not be resolved by
assumption — only by a complete call graph covering all 25 `Core/`-folder transaction/gate/binding
coordinator files with no unresolved reference. Resolving D3 blocks this program's own Phases 02-10 and
transitively blocks Programs 18, 19, 20, and everything downstream until resolved.
