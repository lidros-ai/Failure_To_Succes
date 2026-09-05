# Program 14, Phase 03 — Contract Design: Position Actions Routed Through Execution

**Status: COMPLETE (2026-07-31). Design document only — no production code changed this phase
(per the phase's own "Documented contract design" output type).**

## Objective

Design the request/result contract Position Management will use to route break-even, trailing-stop,
partial-close, full-close, and take-profit-modification actions through
`Execution/FTS_TradeExecutionEngine.mqh`, addressing every discovery item recorded in Phase 01 (4
items) and Phase 02 (5 items), and following the `SFTSExecutionAuthorization`-style "immutable bound
request" shape already used by six prior engines in this codebase.

## 1. Action types this contract must cover

Directly from `ENUM_FTS_POSITION_ACTION_TYPE` (Position/FTS_PositionManagementEngine.mqh:79-93),
excluding the non-broker-facing types (`REGISTER`/`REFRESH`/`RECOVER`/`RECONCILE`, which never touch
the broker):

| Action type | Broker request shape |
|---|---|
| `MOVE_BREAK_EVEN` | `TRADE_ACTION_SLTP`, new `sl` only |
| `TRAIL_STOP` | `TRADE_ACTION_SLTP`, new `sl` only |
| `MODIFY_STOP_LOSS` | `TRADE_ACTION_SLTP`, new `sl` only |
| `MODIFY_TAKE_PROFIT` | `TRADE_ACTION_SLTP`, new `tp` only |
| `MODIFY_SL_TP` | `TRADE_ACTION_SLTP`, both `sl`/`tp` |
| `PARTIAL_CLOSE` | `TRADE_ACTION_DEAL`, opposite-direction order at reduced volume, `position` ticket set |
| `FULL_CLOSE` | `TRADE_ACTION_DEAL`, opposite-direction order at full remaining volume, `position` ticket set |

This is exactly two underlying broker-request shapes (`TRADE_ACTION_SLTP` and `TRADE_ACTION_DEAL`
close-by-ticket) regardless of which of the 5 modify-type or 2 close-type action types triggered it —
confirmed by direct reading of Position's own `CFTSPositionRequestBuilder::Build()`
(Position/FTS_PositionManagementEngine.mqh:9951-10214), which already collapses all 5 modify actions
into one `TRADE_ACTION_SLTP` branch and both close actions into one `TRADE_ACTION_DEAL` branch. The
new Execution contract should mirror this collapse, not define 7 separate request builders.

## 2. New immutable-bound-request contract

Following the established pattern (`SFTSExecutionIntent` + `SFTSExecutionAuthorization` +
`ExecuteAuthorizedIntent()`), two new structs and one new public method are added to
`Execution/FTS_TradeExecutionEngine.mqh`:

### `SFTSPositionActionIntent` (new, Execution-owned)

Built by Position, consumed by Execution. Mirrors `SFTSExecutionIntent`'s shape but keyed by managed
position identity instead of candidate/risk identity — Position actions have no `candidate_id`/
`risk_decision_id` to carry (Phase 02 finding 4):

```
ulong    intent_id;               // Execution-side identity, assigned by the new intent adapter
ulong    managed_position_id;     // Position's own identity — replaces candidate_id/risk_decision_id
ulong    position_action_id;      // Position's own SFTSPositionActionIntent.action_id, carried through unchanged
ulong    position_ticket;
string   symbol;
ENUM_FTS_POSITION_ACTION_TYPE action_type;   // reuse Position's own enum, do not redefine
double   requested_close_volume;  // 0 for modify actions
double   requested_stop_loss;     // 0 if not being changed
double   requested_take_profit;   // 0 if not being changed
datetime creation_time;
datetime expiration_time;
bool     reduces_exposure;        // true for PARTIAL_CLOSE/FULL_CLOSE
bool     improves_protection;     // true for stop/TP modifications (mirrors Position's own field)
bool     valid;
```

`ENUM_FTS_POSITION_ACTION_TYPE` is reused directly from `Position/FTS_PositionManagementEngine.mqh`
rather than redefined in Execution, to avoid the exact kind of enum/type duplication that caused
REM-P13-001 (Program 13's `ENUM_FTS_RISK_DECISION` shadowing incident). Since Execution already
`#include`s nothing from Position today and Position already `#include`s Execution, the enum must be
relocated to a neutral shared header (`Domain/FTS_Domain.mqh`, the established home for cross-engine
shared types per Program 11/12's own precedent) rather than duplicated or creating a circular include.

### `SFTSPositionActionAuthorization` (new, Execution-owned)

Mirrors `SFTSExecutionAuthorization` exactly in shape and semantics, substituting Position identity
for Entry/Risk identity:

```
ulong    binding_token;
ulong    ownership_cycle_id;      // Position's own m_management_cycle value at authorization time
ulong    managed_position_id;
ulong    position_action_id;      // Position's own action_id — replaces approved_plan_id/candidate_id/risk_decision_id
datetime binding_time;
bool     bound;
bool     consumed;
bool     rolled_back;
bool     valid;

bool ValidateForIntent(SFTSPositionActionIntent &intent, string &error_message) const;
```

`ValidateForIntent()` cross-checks `managed_position_id`/`position_action_id` identity match and
`bound && !consumed && !rolled_back`, exactly matching `SFTSExecutionAuthorization::ValidateForIntent()`'s
existing logic shape (Execution/FTS_TradeExecutionEngine.mqh:748-777). This is the contract's answer
to Phase 02 finding 4 (Position needs its own identity/duplicate-detection key shape) — the
authorization itself, not a separate guard, carries the one-time-consumption guarantee, exactly as it
already does for Entry-originated executions.

### New public entry point

```
bool ExecuteAuthorizedPositionAction(
   SFTSPositionActionIntent        &intent,
   SFTSPositionActionAuthorization &authorization,
   SFTSPositionActionExecutionRecord &execution_record,   // new record type, mirrors SFTSExecutionRecord
   string                           &error_message);
```

on `CFTSTradeExecutionEngine`, directly alongside `ExecuteAuthorizedIntent()`. Internally this method:
1. Validates `authorization.ValidateForIntent(intent, ...)`.
2. Checks `authorization.consumed`/duplicate history via a **new duplicate-check method on the
   existing `CFTSExecutionDuplicateGuard`** — `ContainsPositionAction(records[], count, managed_position_id, position_action_id)`
   — added as a sibling to the existing `ContainsRiskDecision()`/candidate-success check
   (Execution/FTS_TradeExecutionEngine.mqh:9248-9306+), not a separate guard class. This keeps
   duplicate-prevention as a single authority inside Execution, per this program's own central goal.
3. Builds the `MqlTradeRequest` via a **new `CFTSPositionActionRequestBuilder`** (mirrors
   `CFTSTradeRequestBuilder` but produces `TRADE_ACTION_SLTP`/`TRADE_ACTION_DEAL`-by-ticket requests
   instead of `TRADE_ACTION_PENDING`/`TRADE_ACTION_DEAL`-to-open requests) — logic transplanted
   directly from Position's own `CFTSPositionRequestBuilder::Build()`, since that logic is already
   correct and battle-tested (Phase 02 finding 1).
4. Validates broker constraints via a **new validation path added to the existing
   `CFTSBrokerExecutionValidator`** that checks `freeze_level_points` for modification actions (the
   exact gap Phase 01 discovery item 1 identified — Execution already captures this field in
   `SFTSBrokerExecutionConstraints.freeze_level_points`, per the Phase 03 grep-check in section 4
   below, it is simply never consulted today because Entry never modifies an existing order). The new
   check is transplanted directly from Position's own `CFTSPositionModificationValidator::Validate()`
   freeze-level branch (Position/FTS_PositionManagementEngine.mqh:9700-9713).
5. Calls the **existing, unmodified** `CFTSExecutionOrderChecker::Check()` and `CFTSTradeExecutor::Execute()`
   — both already operate on a generic `MqlTradeRequest`/`MqlTradeResult` and have no dependency on
   entry-vs-position-action semantics, so they are reused as-is. This is the single most important
   design decision in this contract: **the actual `OrderCheck()`/`OrderSend()` call sites do not
   change at all** — only the code that builds the request and validates it beforehand is extended.
6. Interprets the result via a **new `CFTSPositionActionResultInterpreter`**, transplanted from
   Position's own (Position/FTS_PositionManagementEngine.mqh:11602-12050), since its
   success/exposure-reduced/protection-improved semantics are specific to modify/close actions and do
   not fit `CFTSExecutionResultInterpreter`'s entry-opening semantics.

## 3. Retry-policy reconciliation (Phase 02 finding 3)

Execution's `ENUM_FTS_EXECUTION_RETRY_POLICY` is `NONE/BUSY/CONNECTION/REQUOTE/TRANSIENT`
(Execution/FTS_TradeExecutionEngine.mqh:134-141). Position's is `NONE/BUSY/CONNECTION/PRICE_CHANGE/
TRANSIENT`. Reading both classification functions confirms `PRICE_CHANGE` and `REQUOTE` map to the
same underlying MT5 retcodes (`TRADE_RETCODE_REQUOTE`/`TRADE_RETCODE_PRICE_CHANGED`/
`TRADE_RETCODE_PRICE_OFF`/`TRADE_RETCODE_INVALID_PRICE` — Position's
`FTSPositionClassifyRetcode()`, Position/FTS_PositionManagementEngine.mqh:10931-11001, vs Execution's
equivalent) — they are the same policy category under two different names. **Decision: no new enum
value needed.** Position-originated position actions reuse Execution's existing
`ENUM_FTS_EXECUTION_RETRY_POLICY` and existing `CFTSExecutionRetryController` unchanged; `PRICE_CHANGE`
is retired as a distinct name once Position migrates (Phase 05), since it was never semantically
distinct from `REQUOTE` to begin with — this is a naming cleanup that falls out of the migration, not
a functional change.

## 4. Freeze-level and spread-limit gaps (Phase 01 items 1 and 2)

Confirmed via direct read of `Execution/FTS_TradeExecutionEngine.mqh` line 491
(`int freeze_level_points;` inside `SFTSBrokerExecutionConstraints`) and lines 2962/3013/3018
(the field is populated from `SYMBOL_TRADE_FREEZE_LEVEL` exactly like Position's own provider) — the
data is already captured, confirming Phase 01's framing precisely ("captured but never validated
against"). Section 2 step 4 above closes this gap for modification actions specifically; Entry's own
opening-order path remains unchanged (freeze level has never been relevant to opening a new position
at market/limit price, only to modifying one that already exists near current price).

Spread-limit validation (Phase 01 item 2): **decision — remains out of scope for this contract.**
Neither Position's nor Execution's current code implements a spread check anywhere, and no action
type in section 1 requires one that isn't already covered by existing price/stop-level/freeze-level
validation. This is recorded as a standing, intentionally-unaddressed gap, not silently dropped —
consistent with the "roadmap names N, code implements M" precedent from Programs 9/11/12, and it does
not block this program's own certification since it was never a Position-side requirement either.

## 5. Transaction-attribution ownership (Phase 02 finding 6 — the highest-priority item)

**Decision: scope by concern, not by elimination.** Position's own
`CFTSPositionTradeTransactionSynchronizer`/`CFTSPositionReconciliationEngine` and Execution's own
`CFTSExecutionTransactionSynchronizer`/`CFTSExecutionRecoveryScanner`/
`CFTSExecutionLifecycleCoordinator` continue to both exist post-migration, because they answer two
different questions over the same MT5 transaction stream:

- **Execution's Part 7 answers**: "was this specific broker action (identified by
  `managed_position_id`+`position_action_id` after this migration, or `candidate_id`+`risk_decision_id`
  for Entry) submitted and applied exactly once, and does a restart need to recover an in-flight
  submission?" This is a duplicate-submission/idempotency concern, and per this program's central
  premise, it must have exactly one owner: Execution.
- **Position's own synchronizer/reconciler answers**: "does my managed-position record (volume/SL/TP/
  active/closed state) still match the live broker position?" This is a state-truthfulness concern
  about Position's own bookkeeping, entirely orthogonal to whether a specific action was duplicated.

**The fix that removes the double-reconciliation risk Phase 02 identified**: Position's own
`CFTSPositionDuplicateActionGuard` (Position/FTS_PositionManagementEngine.mqh:8892-9066) is **deleted
in Phase 05**, not migrated — duplicate-action prevention becomes Execution's sole responsibility
(section 2 step 2 above), exactly mirroring how Entry's own duplicate-guard concerns already flow
through Execution today. Position's transaction synchronizer and reconciliation engine are **kept
as-is**, since they never actually performed duplicate-submission detection themselves — rereading
`CFTSPositionTradeTransactionSynchronizer::Process()` and `CFTSPositionReconciliationEngine::Reconcile()`
(Position/FTS_PositionManagementEngine.mqh:14010-14777, 16170-17817) confirms both only ever compare
*state* (volume/SL/TP/ticket/identifier) against the live broker position — neither one currently
attempts to detect or prevent a duplicate *action*. The Phase 02 risk was therefore about a
duplicate-guard mechanism that does not yet exist twice, but *would* if Position's own guard were
migrated in parallel with reuse of Execution's Part 7 as Phase 01's discovery item 4 loosely proposed.
Deleting Position's guard outright (rather than migrating it) removes the risk at its root: exactly
one duplicate-detection authority (Execution's, extended per section 2 step 2), and exactly two
state-reconciliation authorities that were never in conflict to begin with (Position's own state
truthfulness vs Execution's own submission idempotency).

## 6. Summary of Phase 04's implementation scope

1. Relocate `ENUM_FTS_POSITION_ACTION_TYPE` to `Domain/FTS_Domain.mqh` (shared header, no circular include).
2. Add `SFTSPositionActionIntent`, `SFTSPositionActionAuthorization`, `SFTSPositionActionExecutionRecord`
   structs to `Execution/FTS_TradeExecutionEngine.mqh`.
3. Add `CFTSPositionActionRequestBuilder` and `CFTSPositionActionResultInterpreter` classes,
   transplanting Position's own already-correct logic (Section 2, steps 3 and 6).
4. Extend `CFTSBrokerExecutionValidator` with a freeze-level check for modification actions (Section 2
   step 4 / Section 4).
5. Extend `CFTSExecutionDuplicateGuard` with `ContainsPositionAction()` (Section 2 step 2).
6. Add `ExecuteAuthorizedPositionAction()` to `CFTSTradeExecutionEngine`, wiring 2-5 together and
   reusing the existing, unmodified `CFTSExecutionOrderChecker`/`CFTSTradeExecutor`/
   `CFTSExecutionRetryController` for the actual broker calls and retry policy (Section 2 step 5,
   Section 3).
7. No changes to Execution's Part 7 reconciliation/recovery infrastructure — it already generalizes
   correctly across action origin, per Phase 01's own finding (Section 5).

Phase 05 then migrates Position to call `ExecuteAuthorizedPositionAction()` and deletes Position's own
Parts 5-6 (`CFTSPositionBrokerConstraintsProvider` through `CFTSPositionActionExecutionCoordinator`,
Position/FTS_PositionManagementEngine.mqh:8203-12885) and its `CFTSPositionDuplicateActionGuard`,
leaving Position's registration, rule-evaluation (break-even/trailing/partial-exit decision logic),
transaction-sync, reconciliation, and statistics/history layers untouched.

## Conclusion

Design covers every action type Position currently performs directly (Section 1), addresses all 4
Phase 01 discovery items (Sections 2 step 4, 4) and all 5 Phase 02 discovery items (Sections 2 step 2
and 3, 3, 5), and follows the established "immutable bound request" contract shape. No production code
changed this phase.

## Next step

Phase 04: implement the new request/result contract in `Execution/FTS_TradeExecutionEngine.mqh` per
Section 6 above — compile-clean, independently unit-testable.
