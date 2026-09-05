# Program 14, Phase 02 — Full Position Engine Deep Audit (Discovery Item D4)

**Status: COMPLETE (2026-07-31). Disposition: (b) additional risks found and folded into
this program's migration scope before Phase 03 proceeds — no new confirmed defect, but the
migration scope is materially larger than "delete two call sites."**

## Objective

Per `PGM-14-broker-execution-authority.md` Phase 02 / Discovery Item D4: read the entire
23,601-line `Position/FTS_PositionManagementEngine.mqh` in full and produce a complete risk
inventory of every broker-facing call, ownership boundary crossed, and lifecycle/execution-boundary
concern found — not limited to the two previously known `OrderCheck`/`OrderSend` call sites.

## 1. Full read confirmation

All 23,601 lines read in full across 12 sequential `Read` calls (offsets 1, 2001, 4001, 6001,
8001, 10001, 12001, 14001, 16001, 18001, 20001, 22001), zero gaps, ending at line 23602 (`};`
then `#endif`, matching the file's own reported 23,601-line `wc -l` count with the same
no-trailing-newline discrepancy pattern seen elsewhere in this engagement).

`grep -n "OrderSend(\|OrderCheck(\|OrderModify(\|OrderClose(\|OrderDelete("` against the file
returns **exactly two matches** — no additional or undocumented broker-mutation call exists
anywhere in the file:
- Line 11218: `OrderCheck(action_request.request, broker_check)` inside `CFTSPositionActionOrderChecker::Check()`.
- Line 12432: `OrderSend(action_request.request, broker_result)` inside `CFTSPositionActionExecutor::Execute()`,
  within a bounded `while(true)` retry loop with explicit timeout and attempt-limit exits.

## 2. Structural inventory

**28 classes**, ~25 structs, 15 enums. Key classes in call order:

| Part | Classes |
|---|---|
| Registration/Sync (Parts 1-4) | `CFTSBrokerPositionSnapshotProvider`, `CFTSPositionRegistrationAdapter`, `CFTSManagedPositionRegistry`, `CFTSPositionBrokerSynchronizer`, `CFTSPositionRegistryCoordinator`, `CFTSPositionStateMachine`, `CFTSBreakEvenEngine`, `CFTSTrailingStopEngine`, `CFTSPartialExitEngine`, `CFTSPositionRuleEvaluationCoordinator` |
| Broker validation/request prep (Part 5) | `CFTSPositionBrokerConstraintsProvider`, `CFTSPositionDuplicateActionGuard`, `CFTSPositionModificationValidator`, `CFTSPositionRequestBuilder`, `CFTSPositionActionPreparationCoordinator` |
| **OrderCheck/Retry/Execute (Part 6 — the broker-call surface)** | `CFTSPositionActionOrderChecker` (OrderCheck site), `CFTSPositionActionRetryController`, `CFTSPositionActionResultInterpreter`, `CFTSPositionActionExecutor` (OrderSend site), `CFTSPositionActionExecutionCoordinator` |
| Transaction sync/reconciliation (Part 7) | `CFTSPositionTradeTransactionSynchronizer`, `CFTSPositionIdentifierMap`, `CFTSPositionReconciliationEngine` |
| History/statistics/facade | `CFTSPositionActionRecordBuilder`, `CFTSPositionActionHistory`, `CFTSPositionStatisticsAggregator`, `CFTSPositionActionArchiveCoordinator`, `CFTSPositionManagementEngine` (top-level facade) |

## 3. Risk inventory — findings beyond the two known call sites

1. **Position implements an essentially complete, independently-designed second broker-execution
   pipeline** (Parts 5-6, lines ~8203-12885), structurally paralleling Execution's own
   constraints-capture → duplicate-guard → validator → request-builder → OrderCheck →
   retry-controller → OrderSend → result-interpreter pipeline, but as fully separate code with its
   own config, its own struct shapes, and its own retry loop (`CFTSPositionActionExecutor::Execute()`
   mirrors `CFTSTradeExecutor::Execute()`'s bounded `while(true)` shape closely). This is not a thin
   wrapper to delete — Phase 04/05 must design a real replacement API surface in Execution capable
   of everything this pipeline currently does for close/modify actions.

2. **Position's `freeze_level_points` validation is real and already correct**
   (`CFTSPositionModificationValidator::Validate()`, ~line 9700-9713: rejects a stop-loss modification
   when `distance_points < freeze_level_points` under `enforce_broker_freeze_level`). This directly
   contradicts nothing in Execution (Execution never modifies existing orders, so it never needed this
   check) but confirms Phase 01's discovery item 1 precisely: freeze-level enforcement for
   *modification* actions already has a working reference implementation here, and it must be carried
   into Execution's new modification API in Phase 03/04, not redesigned from scratch or dropped.

3. **Position's retry-policy taxonomy differs from Execution's**: `ENUM_FTS_POSITION_RETRY_POLICY`
   is `NONE/BUSY/CONNECTION/PRICE_CHANGE/TRANSIENT`, vs Execution's `NONE/BUSY/CONNECTION/REQUOTE/
   TRANSIENT` (per Phase 01's inventory). `PRICE_CHANGE` vs `REQUOTE` is a naming/semantic difference
   Phase 03 must reconcile explicitly in the shared contract, not silently collapse.

4. **Position's duplicate-action guard uses a materially different identity key than Execution's**:
   `CFTSPositionDuplicateActionGuard` keys off `position_ticket` + `action_type` + in-flight state +
   volume/stop/take-profit/partial-index tolerance-matching — there is no `risk_decision_id` or
   `candidate_id` for a modification/close action (those belong to Entry-originated executions only).
   Phase 03's new "immutable bound request" contract for Position actions must define its own identity
   fields (e.g. `managed_position_id` + `action_id`), not attempt to reuse Execution's
   `SFTSExecutionAuthorization` fields verbatim.

5. **Position's request-comment convention differs from Execution's**: `"FTS-P19-%I64u-%s"`
   (action_id + action-type text, truncated to 31 chars) vs Execution's candidate/risk-ID-embedding
   `FTSExecutionBuildComment()`. Phase 03 must define the new convention for actions routed through
   Execution.

6. **Position runs its own independent OnTradeTransaction synchronizer and reconciliation engine**
   (`CFTSPositionTradeTransactionSynchronizer`/`CFTSPositionReconciliationEngine`), separate from and
   unaware of Execution's own Part 7 (`CFTSExecutionTransactionSynchronizer`/
   `CFTSExecutionRecoveryScanner`/`CFTSExecutionLifecycleCoordinator`) — both key by symbol+magic
   number today, but neither communicates with the other. **This is the most significant new risk
   found in this phase**: once Position's actions route through Execution's shared broker-call path,
   a single broker transaction (e.g., a partial-close deal) could be picked up and processed by BOTH
   Position's own synchronizer/reconciler AND Execution's Part 7 infrastructure independently, unless
   Phase 03 explicitly scopes which engine owns transaction attribution for which action type. Phase
   01's discovery item 4 ("Position's migration should reuse this same infrastructure") is correct in
   spirit but must be refined: naive reuse without a scoping decision would create a double
   reconciliation/duplicate-detection path, not eliminate one. Phase 03 must resolve this before Phase
   06's duplicate-submission verification can be trusted.

7. **No additional broker-facing calls exist beyond the two known sites** — grep-confirmed and
   directly read; every other `PositionSelectByTicket`/`PositionGetDouble`/`PositionGetInteger`/
   `HistoryDealGetX` call in the file is read-only state inspection (snapshot capture, reconciliation
   comparison, transaction metadata lookup), never a mutation.

8. **Position's own break-even/trailing/partial-exit decision logic (Parts 3-4,
   `CFTSPositionRuleEvaluationCoordinator` and its three sub-engines) contains zero broker-call
   content** — confirmed by direct read; these only build `SFTSPositionActionIntent` values. This
   confirms the roadmap's own "out of scope" boundary is accurate: the migration touches only Parts
   5-7 (broker validation, OrderCheck/OrderSend/retry, and the transaction-sync/reconciliation
   overlap identified in item 6), not the decision-logic engines, which stay untouched per Program 15's
   own separate scope.

## 4. Disposition

**(b) Additional risks found and folded into this program's migration scope.** No confirmed defect
in Position's current code — everything audited works correctly in isolation. The risks found are
scope-expansion items for Phase 03's contract design, not remediation items:
- Reconcile the retry-policy vocabulary difference (item 3).
- Design Position's own identity/duplicate-detection key shape for the new contract (item 4).
- Define the new comment convention (item 5).
- **Resolve transaction-attribution ownership between Position's and Execution's respective Part 7
  infrastructure before Phase 06** (item 6) — this is the single highest-priority carry-forward item,
  since getting it wrong would produce exactly the kind of duplicate-submission/double-reconciliation
  bug Phase 06 exists to catch.
- Preserve Position's already-correct freeze-level modification check when designing Execution's new
  modification API (item 2).

Discovery Item D4 is resolved under disposition (b): Phase 03 may now proceed, carrying forward
these five items alongside Phase 01's four.

## Next step

Phase 03: design the request/result contract for break-even/trailing/partial-close/TP-ladder actions
routed through Execution, addressing all four Phase 01 items and all five Phase 02 items above, and
following the `SFTSExecutionAuthorization`-style "immutable bound request" shape established by six
prior engines in this codebase.
