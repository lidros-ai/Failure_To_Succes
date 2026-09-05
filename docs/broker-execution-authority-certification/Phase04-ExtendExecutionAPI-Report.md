# Program 14, Phase 04 — Extend Execution's API

**Status: COMPLETE (2026-07-31). Production code added to `Execution/FTS_TradeExecutionEngine.mqh`
only. `Position/FTS_PositionManagementEngine.mqh` was not touched this phase (that is Phase 05).
Compile-clean: 0 errors, 0 warnings across the full root EA (`Failure_To_Success.mq5`), which
transitively includes Execution, Position, and Integration.**

## Objective

Implement Phase 03's design: extend `Execution/FTS_TradeExecutionEngine.mqh` with the new request/
result contract for Position's break-even/trailing/modify-SL/modify-TP/modify-SL-TP/partial-close/
full-close actions. Acceptance: new API compiles clean and is independently unit-testable.

## 1. Implementation summary

Added to `Execution/FTS_TradeExecutionEngine.mqh`:

- `ENUM_FTS_EXECUTION_POSITION_ACTION_KIND` (`MODIFY`/`CLOSE`) — the 2 broker-request shapes all 7
  Position action types collapse into.
- `SFTSExecutionPositionActionIntent` + `FTSValidateExecutionPositionActionIntent()` — the immutable
  intent, keyed by `managed_position_id`/`position_action_id` instead of `candidate_id`/
  `risk_decision_id`.
- `SFTSExecutionPositionActionAuthorization` with `ValidateForIntent()` — the ownership binding,
  mirroring `SFTSExecutionAuthorization`'s exact shape and semantics.
- `SFTSExecutionPositionActionRequestRecord` + `FTSValidateExecutionPositionActionRequestRecord()`,
  `SFTSExecutionPositionActionCheckResult`, `SFTSExecutionPositionActionResult`,
  `SFTSExecutionPositionActionRecord` + `FTSValidateExecutionPositionActionRecord()` — the
  request/check/result/archive records, mirroring `SFTSExecutionRequestRecord`/
  `SFTSExecutionCheckResult`/`SFTSExecutionResult`/`SFTSExecutionRecord`.
- `CFTSExecutionPositionActionValidator` — transplants Position's own
  `CFTSPositionModificationValidator` logic (symbol/magic/direction match, live-position existence,
  exposure-reduction check for close actions, stop-improves-protection + stop-level + **freeze-level**
  checks for modification actions — closing half of Phase 01 discovery item 1).
- `CFTSExecutionPositionActionRequestBuilder` — transplants Position's own
  `CFTSPositionRequestBuilder::Build()` logic (fill-mode resolution, `TRADE_ACTION_DEAL`
  close-by-ticket vs `TRADE_ACTION_SLTP` modify, price/volume normalization via the existing
  `FTSExecutionNormalizePrice()`/`FTSExecutionNormalizeVolumeDown()` helpers).
- `CFTSExecutionPositionActionResultInterpreter` — transplants Position's own
  `CFTSPositionActionResultInterpreter` logic (broker-confirmed volume/SL/TP before-vs-after
  comparison, `exposure_reduced`/`protection_improved`/`successful` derivation).
- `CFTSExecutionPositionActionExecutor` — the bounded retry orchestrator containing the actual
  `OrderCheck()`/`OrderSend()` calls (**the second, and still-authorized, broker-call site inside this
  file** — Position's own two call sites are removed in Phase 05, so every broker mutation in the
  repository remains routed through `Execution/FTS_TradeExecutionEngine.mqh` after migration, matching
  Phase 01's confirmation that this file's own two existing call sites are its "legitimate authority").
  Reuses the existing, unmodified `CFTSExecutionRetryController::Evaluate()` for retry timing/policy —
  confirming Phase 03's finding that Position's `PRICE_CHANGE` and Execution's `REQUOTE` retry
  categories are the same underlying concept and need no reconciliation code.
- `CFTSExecutionPositionActionHistory` — a bounded, capacity-2000, append-only in-memory history,
  mirroring `CFTSExecutionHistory`'s shape (`Append`/`Copy`/`CopyForGuard`/`GetLatest`).
- `CFTSExecutionDuplicateGuard::ContainsPositionAction()` — a new sibling method alongside the
  existing `ContainsRiskDecision()`/`ContainsSuccessfulCandidate()`, keyed by
  `managed_position_id`+`position_action_id` (Phase 02/03's resolution for Position's own identity
  shape) — duplicate-action detection for Position-originated requests now lives in the same class,
  and therefore the same single authority, as Entry-originated duplicate detection.
- `CFTSTradeExecutionEngine::ExecuteAuthorizedPositionAction()` — the new public entry point, mirroring
  `ExecuteAuthorizedIntent()`'s structure exactly (authorization validation → intent validation →
  symbol/expiration checks → duplicate-guard check against `m_position_action_history` → delegate to
  `CFTSExecutionPositionActionExecutor::Execute()` → archive the result). Plus 3 new read-only query
  methods (`GetLatestPositionAction()`, `CopyPositionActionHistory()`, `PositionActionRecordCount()`)
  mirroring the existing `GetLatestExecution()`/`CopyExecutionHistory()`/`ExecutionRecordCount()`.
- Two new `ENUM_FTS_EXECUTION_REJECTION_REASON` members: `FTS_EXECUTION_REJECTION_POSITION_NOT_FOUND`
  and `FTS_EXECUTION_REJECTION_MAGIC_MISMATCH` (with `FTSExecutionRejectionReasonToString()` cases
  added) — the only two position-specific rejection concepts (missing broker position, magic mismatch)
  that had no existing equivalent; every other position-specific rejection reuses an existing reason
  (`FTS_EXECUTION_REJECTION_INVALID_VOLUME`/`INVALID_STOP_LOSS`/`INVALID_TAKE_PROFIT`/
  `STOP_TOO_CLOSE`/etc.) differentiated by message text, to avoid enum bloat.

All new types use the `SFTSExecution*`/`CFTSExecution*`/`ENUM_FTS_EXECUTION_*` naming prefix (not
`SFTSPositionAction*`/`CFTSPositionAction*`), a deliberate correction from Phase 03's draft naming —
see Section 2.

## 2. Implementation-time refinements to the Phase 03 design

Two refinements were made during implementation, both caught before compiling and both consistent
with this engagement's established practice of correcting a design against the code's actual shape:

1. **Naming collision avoidance.** Phase 03's draft used names like `SFTSPositionActionIntent`/
   `CFTSPositionActionRequestBuilder`. Since `Position/FTS_PositionManagementEngine.mqh` already
   defines its own `SFTSPositionActionIntent`, `SFTSPositionActionRejection`,
   `SFTSPositionActionRequest`, `SFTSPositionActionResult`, `SFTSPositionActionRecord`,
   `SFTSPositionActionCheckResult`, `SFTSPositionActionRetryDecision`, and classes named
   `CFTSPositionActionOrderChecker`/`CFTSPositionActionRetryController`/
   `CFTSPositionActionResultInterpreter`/`CFTSPositionActionExecutor`/
   `CFTSPositionActionExecutionCoordinator`/`CFTSPositionActionRecordBuilder`/
   `CFTSPositionActionHistory`/`CFTSPositionActionArchiveCoordinator` — and Position
   `#include`s Execution — reusing any of those names in Execution would have been a direct
   redefinition conflict in Position's own translation unit. All new Execution-side types were
   renamed to the `SFTSExecutionPositionAction*`/`CFTSExecutionPositionAction*` prefix, consistent
   with Execution's own existing naming convention and colliding with nothing. This is the same class
   of defect as REM-P13-001 (the `ENUM_FTS_RISK_DECISION` shadowing incident), caught here before it
   ever reached a compile attempt rather than after.
2. **`SFTSBrokerExecutionConstraints` has no live `bid`/`ask` fields.** Phase 03 assumed parity with
   Position's own equivalent struct (which does capture `bid`/`ask`), but Execution's own constraints
   struct (`Execution/FTS_TradeExecutionEngine.mqh:495-529`) only captures symbol-level static state
   (point, tick size, volume limits, digits, stop/freeze levels, trade/order/filling mode, permission
   flags) — Entry's own existing code fetches live price separately via `SymbolInfoTick()` at the
   point of use (see `FTSExecutionResolveReferencePrice()`). This surfaced as 8 "undeclared identifier
   'bid'"/"'ask'" compile errors on the first real compile attempt, all inside the newly-added
   `CFTSExecutionPositionActionValidator::Validate()` and `CFTSExecutionPositionActionRequestBuilder::Build()`.
   Fixed by fetching a local `MqlTick` via `SymbolInfoTick(m_symbol, tick)` at the point of use in both
   methods, exactly matching Entry's own established pattern, rather than storing tick data on the
   constraints struct.

## 3. Compile verification

`Failure_To_Success.mq5` (the root EA, which `#include`s `Integration/FTS_SystemIntegrationEngine.mqh`
→ transitively `Position/FTS_PositionManagementEngine.mqh` → transitively
`Execution/FTS_TradeExecutionEngine.mqh`) compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`:

- First attempt: **8 errors** (the `bid`/`ask` field-name mismatch described above), 0 unrelated
  errors — confirming the new code's only defects were the two items in Section 2.
- After the fix: **0 errors, 0 warnings**, ~48 seconds elapsed.

This single root-EA compile constitutes "engine + transitive consumers" compile-clean verification
per this engagement's established methodology (Program 1's own root-EA cross-check precedent), since
the root EA is the ultimate transitive consumer of every production file in the repository, including
both Execution and Position.

## 4. Independent unit-testability

The new API's shape (`ExecuteAuthorizedPositionAction(SFTSExecutionPositionActionIntent&,
SFTSExecutionPositionActionAuthorization&, SFTSExecutionPositionActionRecord&, string&)` on the
already-certifiable `CFTSTradeExecutionEngine` facade) is directly callable from a standalone test
script without requiring Position's own engine to be wired up — a test can construct a real broker
position (via a real `OrderSend()` in the test itself, following this engagement's established
"real execution, never mocked" standard), build an `SFTSExecutionPositionActionIntent` by hand, bind an
`SFTSExecutionPositionActionAuthorization`, and call `ExecuteAuthorizedPositionAction()` directly —
satisfying the phase's own acceptance criterion. No production code changed beyond what is described
in Section 1.

## Next step

Phase 05: migrate `Position/FTS_PositionManagementEngine.mqh` to call `ExecuteAuthorizedPositionAction()`
instead of its own direct `OrderCheck()`/`OrderSend()` calls, deleting Position's own Parts 5-6
(`CFTSPositionBrokerConstraintsProvider` through `CFTSPositionActionExecutionCoordinator`,
Position/FTS_PositionManagementEngine.mqh:8203-12885) and its `CFTSPositionDuplicateActionGuard`, per
Phase 03's Section 5 decision. Acceptance criterion: `grep -rn "OrderSend(\|OrderCheck(" --include="*.mqh" .`
shows matches only inside `Execution/`.
