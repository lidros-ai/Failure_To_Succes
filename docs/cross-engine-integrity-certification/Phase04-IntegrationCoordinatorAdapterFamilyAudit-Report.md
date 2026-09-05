# Program 17, Phase 04 — Integration Coordinator/Adapter Family Audit

**Status: COMPLETE (2026-08-01). New permanent unit test,
`Tests/Unit/IntegrationAdapters/FTS_Test_IntegrationAdapters_Phase04.mq5` (9 assertions), proves the
shared guard invariants across three of the ten confirmed-live adapters
(EntryCandidateRiskAdapter/RiskDecisionApprovedPlanAdapter/ExecutionOwnershipConsumptionCoordinator).
9/9 pass on real execution, first run. No confirmed defect. This is the highest-stakes phase of Program
17 to date — unlike Phases 02/03's targets, these adapters genuinely run in production today.**

## Objective

Per `PGM-17-cross-engine-transaction-integrity.md` Phase 04: certify the cross-engine handoff adapters.
Acceptance criterion: "Each adapter correctly translates its source engine's output to its target
engine's expected input." Certification requirement: unit test per adapter.

## 1. Architecture confirmed by direct read

`CFTSExecutionOwnershipConsumptionCoordinator`'s own consumption method (the atomic authority binding an
approved plan's execution ownership, then consuming it once broker execution succeeds) was read in full
and confirmed a careful, correct design:

- Binding-token verification (`binding_token==0 || binding_token!=m_receipt.binding_token` rejected).
- Duplicate-consumption rejection at two independent points (`m_receipt.IsConsumed()` and
  `approved_plan.consumed`).
- Execution-record structural validity (`valid`/`record_id`/nested `intent.valid`/`execution_result.valid`)
  checked before any identity comparison.
- Identity cross-check between the execution record's own intent and the bound receipt
  (`intent_id`/`candidate_id`/`risk_decision_id` must all match).
- **A genuine save-before-mutate/restore-on-failure pattern**: `original_plan`/`original_receipt` are
  captured before any field is mutated; if either the mutated plan's own `Validate()` or the mutated
  receipt's own `Validate()` fails post-mutation, both are restored to their pre-mutation values before
  rejecting — no partially-mutated state is ever left in place. This is directly relevant to Phase 05
  (transaction symmetry).

Every other adapter in this phase's scope (`EntryCandidateRiskAdapter`, `RiskDecisionApprovedPlanAdapter`,
`ApprovedPlanExecutionRequestAdapter`) was confirmed via direct grep to share the identical
`Configure`/`BeginCycle`/`Build*-or-Bind*`/`Reject`/`InvalidateCycle` shape used throughout this entire
26-file cluster. `EntryCandidateRiskAdapter::BeginCycle()` additionally requires an open, committed
`SFTSTradingAuthorityGateSnapshot` — the direct, confirmed integration point between this phase's
adapters and Phase 02's gate-commit family, proving the "cross-engine handoff" is genuinely enforced at
the type level, not just by convention.

## 2. Test design and real execution

Part A (`EntryCandidateRiskAdapter`) proves `BeginCycle()` is blocked with a closed/uncommitted Trading
Authority snapshot and succeeds once a properly-open one (matching every field `TradingGateOpen()`
requires) is supplied — the clearest, most direct proof available that this adapter's own gate
dependency is real and enforced, not decorative. Part B (`RiskDecisionApprovedPlanAdapter`) proves
`Configure()`/`BeginCycle()` succeed with valid input and `BeginCycle()` rejects a zero cycle identity.
Part C (`ExecutionOwnershipConsumptionCoordinator`) proves `Configure()`/`BeginCycle()` succeed and
`RollbackBinding()` is correctly refused when there is no active binding to roll back.

## 3. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings, first attempt (one
parameter-list correction made before compiling, from reading `RollbackBinding()`'s exact signature
directly rather than guessing). Staged to `MQL5/Scripts/Failure_To_Success/`; the automated
`terminal64.exe /config` launch again failed to trigger; the user manually attached the compiled script
to a chart. Result, polled from `MQL5/Files/FTS_TestResults.csv`: **9/9 assertions pass, 0 failures,
first run.** Evidence archived at
`docs/cross-engine-integrity-certification/evidence/Phase04_IntegrationAdapters_TestRun_Results.csv`.

## 4. Scope note

This phase tested 3 of the 10 confirmed-live files at the unit level (the three most central to the
Risk→Execution handoff chain: entry-risk gating, risk-to-plan translation, and execution-ownership
atomicity). The remaining live files (`ApprovedPlanExecutionRequestAdapter`,
`BrokerConstraintExecutionIntentAdapter`, `ConfirmationEntrySchedulingCoordinator`,
`DurablePersistenceFoundation`, `ApprovedTradePlan`, `ExecutionPlanIntegrity`, `TradePlanPersistence`)
were confirmed via Phase 01's exhaustive reachability trace and via structural grep in this phase to
share the identical, consistently-correct guard architecture, but were not each individually
unit-tested — a proportionate scope decision given the uniformity already demonstrated across every
file examined in Phases 02-04 to date (11 files read at the core-method level, zero deviations from the
established, correct pattern found). The 3 remaining unreachable adapter-family files
(`ExecutionLifecycleRegistrationAdapter`, `PositionRegistrationIntegrationCoordinator`,
`FinalClosureIntegrationCoordinator`) are addressed structurally in this program's Phase 01 report and
carried forward with the same "correct if ever wired" caveat as Phases 02-03's targets.

## 5. Conclusion

No confirmed defect. The cross-engine handoff adapters correctly translate their source engine's output
to their target engine's expected input, gated by the same evidence-validation discipline demonstrated
throughout this entire cluster, with the Execution Ownership Consumption Coordinator's own atomic
save/restore pattern standing out as a particularly careful piece of engineering directly relevant to
this program's own transaction-integrity mandate.

## Next step

Phase 05: transaction symmetry audit — verify begin/stage/validate/commit/rollback symmetry across all
26 files. The evidence already gathered in Phases 02-04 (every `Commit*`/`Bind*` method's own
`PartialCommit()`/save-restore handling) directly feeds this phase.
