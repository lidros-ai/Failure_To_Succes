# Program 14, Phase 05 — Migrate Position to the New Contract

**Status: COMPLETE (2026-08-01). Position/FTS_PositionManagementEngine.mqh no longer calls
OrderCheck()/OrderSend() directly. Root EA compiles 0 errors/0 warnings. Acceptance criterion
(`grep -rn "OrderSend(\|OrderCheck(" --include="*.mqh" .` matches only inside `Execution/`) verified.**

## Objective

Migrate `Position/FTS_PositionManagementEngine.mqh` to route break-even/trailing/modify-SL/
modify-TP/modify-SL-TP/partial-close/full-close actions through
`CFTSTradeExecutionEngine::ExecuteAuthorizedPositionAction()` (built in Phase 04), removing
Position's own direct `OrderCheck()`/`OrderSend()` calls entirely.

## 1. Architectural finding that reshaped this phase's scope

Phase 03/04 assumed Position would call `ExecuteAuthorizedPositionAction()` directly, the same way
`ExecuteAuthorizedIntent()` was assumed reachable from wherever held an authorization. Before touching
Position, this phase re-examined how Entry's own executions actually reach Execution today, since that
is the only working precedent for this exact kind of cross-engine call. Reading
`Integration/FTS_SystemIntegrationEngine.mqh`'s `CFTSExecutionRuntimeCoordinator` (~line 2925 onward)
confirmed that **no engine calls `CFTSTradeExecutionEngine` directly** — Entry and Risk never hold an
Execution pointer at all. Every execution is mediated by an Integration-level coordinator that holds
pointers to both sides, builds the intent, captures broker constraints, binds the authorization, and
calls `ExecuteAuthorizedIntent()`. Position calling Execution directly would have been the *first*
instance of one production engine holding a live pointer into another in this entire codebase,
breaking a consistently-applied architectural boundary.

**Decision: follow the established pattern.** Position's own `ManagePosition()` is split into two
public methods that never touch the broker, and a new Integration-level coordinator method drives the
three-step cycle (select → execute via Execution → commit), exactly mirroring
`CFTSExecutionRuntimeCoordinator::ProcessApprovedPlan()`'s own shape. This is a scope correction
applied before writing any Position code, not a mid-implementation reversal.

## 2. Position/FTS_PositionManagementEngine.mqh changes

- **Deleted Parts 5 and 6 in full** (originally lines 8203-12886, 4,684 lines): `SFTSPositionBrokerConstraints`
  capture (`CFTSPositionBrokerConstraintsProvider`), `CFTSPositionDuplicateActionGuard`,
  `CFTSPositionModificationValidator`, `CFTSPositionRequestBuilder`,
  `CFTSPositionActionPreparationCoordinator`, `CFTSPositionActionOrderChecker`,
  `CFTSPositionActionRetryController`, `CFTSPositionActionResultInterpreter`,
  `CFTSPositionActionExecutor`, `CFTSPositionActionExecutionCoordinator` — Position's entire former
  parallel broker-execution pipeline (Phase 02 finding 1), including its two direct
  `OrderCheck()`/`OrderSend()` call sites.
- **`ManagePosition()` split into `SelectPendingAction()` and `CommitActionOutcome()`.**
  `SelectPendingAction(ticket, cycle_result, error_message)` keeps everything the old method did up
  through action selection (broker refresh, closed/inactive/reconciliation-required short-circuits,
  the unchanged partial-exit → break-even → trailing precedence in
  `CFTSPositionRuleEvaluationCoordinator`) but stops before executing — it stashes the selected intent,
  the pre-action position snapshot, and cycle timing in new private members
  (`m_pending_action_ticket`, `m_pending_action_intent`, `m_pending_position_before`,
  `m_pending_action_start_time`, `m_pending_action_start_microseconds`) and leaves `m_managing=true`,
  locking the engine to further selection until the cycle resolves.
  `CommitActionOutcome(execution_record, cycle_result, error_message)` takes the
  `SFTSExecutionPositionActionRecord` returned by Execution, translates its fields into Position's own
  `SFTSPositionActionRequest`/`SFTSPositionActionResult` archival shapes, then performs exactly what
  the old method's success/failure tail did: broker refresh, `ApplySuccessfulActionMetadata()`,
  `m_archive.ArchiveAction()`, snapshot update, `m_managing=false`.
- **`ManageAllPositions()` removed** — iterating active positions and driving each one's
  select/execute/commit cycle is now Integration's job (Section 3), since it is the one holding the
  Execution pointer.
- **`CFTSPositionActionExecutionCoordinator m_execution` member removed**; every `IsExecuting()` guard
  that referenced it (`Stop()`, `Reconcile()`, `ClearDiagnosticHistory()`, `Shutdown()`) now checks
  `m_managing` alone, which already covers the same "an action is in flight" condition end-to-end
  across the new two-call sequence.
- **`SFTSPositionManagementCycleResult`'s `check_result`/`retry_decision` fields removed** — these were
  typed `SFTSPositionActionCheckResult`/`SFTSPositionActionRetryDecision`, both defined inside the
  deleted Part 6. Position no longer runs its own OrderCheck/retry loop, so this diagnostic detail is
  no longer Position's to report; Execution's own `SFTSExecutionPositionActionCheckResult` and retry
  telemetry are available to the coordinator directly if needed.
- **`FTSValidatePositionActionRequest()` re-added** as a standalone function (previously only existed
  inside the deleted Part 6) — still required because `FTSValidatePositionActionRecord()` (used to
  validate every archived `SFTSPositionActionRecord`) calls it, and Position's own
  `SFTSPositionActionRequest` struct (now populated by translation inside `CommitActionOutcome()`
  rather than by a live broker-facing builder) still needs to satisfy the same shape invariants for its
  own archival history to remain trustworthy.
- **Rejection-reason granularity reduced, by design.** `CommitActionOutcome()` can only classify a
  failure as `FTS_POSITION_REJECTION_ORDER_CHECK_FAILED` vs. `FTS_POSITION_REJECTION_ORDER_SEND_FAILED`
  (using `execution_record.check_result.checked` as the discriminator), rather than the full
  `ENUM_FTS_POSITION_REJECTION_REASON` classification the old in-process retry loop could assign
  directly. The full human-readable reason still reaches `cycle_result.error_message` and
  `translated_result.error_message` unchanged (sourced from Execution's own `action_record.error_message`),
  so no diagnostic information is lost — only the enum-level bucketing is coarser. This mirrors Phase
  04's `final_constraints` diagnostic-fidelity note: fine-grained broker-rejection classification is now
  Execution's exclusive concern, consistent with this program's own goal.

## 3. Integration/FTS_SystemIntegrationEngine.mqh changes

- **`CFTSRuntimeEventCoordinator`** (the Phase 26 Part 4C tick-driving coordinator that already held
  pointers to Position, Lifecycle, Portfolio, Recovery, Analytics) gained a new
  `CFTSTradeExecutionEngine *m_execution_engine` pointer member, wired through its `Initialize()`
  signature and `ValidateDependencies()`, and a new `ulong m_next_position_action_binding_token`
  counter (mirroring `CFTSExecutionOwnershipConsumptionCoordinator`'s own token issuance for
  Entry-originated executions).
- **New private method `ManageAllPositionsViaExecution()`** replaces the old direct call to
  `m_position_engine.ManageAllPositions(...)` inside `ProcessTick()`. For each ticket returned by
  `CopyActivePositions()`: calls `SelectPendingAction()`; if an action was selected, builds an
  `SFTSExecutionPositionActionIntent` from the returned `SFTSPositionActionIntent` (collapsing the 7
  Position action types into `MODIFY`/`CLOSE` per Phase 03's design), binds a fresh
  `SFTSExecutionPositionActionAuthorization` (new binding token, `ownership_cycle_id` = the cycle's own
  `cycle_id`, `bound=true`), calls `m_execution_engine.ExecuteAuthorizedPositionAction()`, then calls
  `m_position_engine.CommitActionOutcome()` with the returned record — mirroring
  `CFTSExecutionRuntimeCoordinator::ProcessApprovedPlan()`'s own build-intent → bind-authorization →
  execute → commit shape. Safety-veto/reconciliation-required checks after each ticket are preserved
  exactly as the old loop had them.
- **The top-level `CFTSSystemIntegrationEngine.InitializeRuntimeEventCoordinator()`-equivalent call
  site** now passes `GetPointer(m_execution_engine)` (the facade's own existing
  `CFTSTradeExecutionEngine` member) as the new `Initialize()` argument.

## 4. Compile verification

`Failure_To_Success.mq5` (root EA; transitively includes Execution, Position, and Integration)
compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`:

- First attempt after deleting Parts 5-6: **2 errors** — `FTSValidatePositionActionRequest` undeclared
  (used by `FTSValidatePositionActionRecord()`, function body deleted along with Part 6 but its one
  external caller was outside the deleted range) and `ManageAllPositions` undeclared in Integration
  (expected, not yet migrated at that point).
- After re-adding `FTSValidatePositionActionRequest()` and wiring the new Integration coordinator:
  **0 errors, 0 warnings**, ~76 seconds elapsed.

## 5. Acceptance criterion verification

```
grep -rn "OrderSend(\|OrderCheck(" --include="*.mqh" .
```

Returns exactly 4 real call sites, all inside `Execution/FTS_TradeExecutionEngine.mqh` (2 from the
original Entry-execution pipeline, `CFTSExecutionOrderChecker::Check()` and `CFTSTradeExecutor::Execute()`;
2 new from Phase 04's `CFTSExecutionPositionActionExecutor::Execute()`). All other matches are comments
or mock-adapter method names (`Tests/Framework/FTS_MockBrokerAdapter.mqh`'s `MockOrderSend()`/
`MockOrderCheck()`, which never call the real broker functions). **No match exists anywhere in
`Position/FTS_PositionManagementEngine.mqh`.** Program 14's Finding 1 — Position bypassing Execution's
sole broker-call authority — no longer exists in the current code.

## 6. What remains untouched (confirmed out of scope, per Phase 02 finding 8 and this program's own
   "out of scope" section)

Position's registration/broker-sync layer (Parts 1-2), rule-evaluation engines (break-even/trailing/
partial-exit decision logic, Parts 3-4), transaction-sync and reconciliation engines (Part 7A/7B), and
statistics/history/archive layer (Part 7C) are all unchanged — confirmed by this phase's own diff scope
(only the Part 5-6 deletion, the `ManagePosition()` split, and member/guard cleanup). Position's own
`CFTSPositionTradeTransactionSynchronizer`/`CFTSPositionReconciliationEngine` continue to reconcile
managed-position state truthfulness independently of Execution's own Part 7 submission-idempotency
infrastructure, per Phase 03 Section 5's resolution.

## Next step

Phase 06: duplicate-submission verification — construct a restart-mid-action scenario
(`Tests/Scenario/RestartWithOpenPosition/`) proving no duplicate broker submission occurs, exercising
Execution's own `CFTSExecutionDuplicateGuard::ContainsPositionAction()` (Phase 04) and Part 7 recovery
infrastructure (`CFTSExecutionLifecycleCoordinator`/`CFTSExecutionRecoveryScanner`), per Phase 01
discovery item 4 and Phase 02 finding 6's resolution.
