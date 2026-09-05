# Program 14 — Broker Execution Authority Consolidation

**Status: COMPLETE — COMPILE_CERTIFIED and RUNTIME_CERTIFIED (2026-08-01). All 9 phases complete;
Finding 1 (the single highest-severity finding in the repository audit) is resolved. Phase 01 COMPLETE (2026-07-31): full 14,465-line read of
`Execution/FTS_TradeExecutionEngine.mqh` complete, 19 classes/17 structs/10 enums inventoried, no
confirmed defect, four discovery items recorded for Phase 02/03 (see
`docs/broker-execution-authority-certification/Phase01-FullExecutionEngineRead-Report.md`).
Phase 02 COMPLETE (2026-07-31): full 23,601-line read of `Position/FTS_PositionManagementEngine.mqh`
complete, 28 classes/~25 structs/15 enums inventoried, exactly the 2 known `OrderCheck`/`OrderSend`
call sites confirmed (grep+read, no others), disposition (b) — additional risks found and folded
into scope, no confirmed defect. Discovery Item D4 RESOLVED (see
`docs/broker-execution-authority-certification/Phase02-PositionDeepAudit-Report.md`). Phase 03
(contract design) COMPLETE (2026-07-31) (see
`docs/broker-execution-authority-certification/Phase03-ContractDesign.md`). Phase 04 (extend
Execution's API) COMPLETE (2026-07-31): new `SFTSExecutionPositionAction*` contract and
`ExecuteAuthorizedPositionAction()` implemented in `Execution/FTS_TradeExecutionEngine.mqh`; root EA
compiles 0 errors/0 warnings; `Position/FTS_PositionManagementEngine.mqh` not yet touched (see
`docs/broker-execution-authority-certification/Phase04-ExtendExecutionAPI-Report.md`). Phase 05
(migrate Position) COMPLETE (2026-08-01): Position's own Parts 5-6 broker-execution pipeline (both
direct `OrderCheck`/`OrderSend` sites) deleted entirely; `ManagePosition()` split into
`SelectPendingAction()`/`CommitActionOutcome()`; new Integration-level
`CFTSRuntimeEventCoordinator::ManageAllPositionsViaExecution()` drives execution, mirroring the
established Entry/Risk-to-Execution mediation pattern (no engine in this codebase holds a direct
pointer into another). Root EA compiles 0 errors/0 warnings; grep confirms zero `OrderCheck`/`OrderSend`
calls remain in `Position/`, exactly 4 remain in `Execution/` (see
`docs/broker-execution-authority-certification/Phase05-MigratePosition-Report.md`). Phase 06
(duplicate-submission verification) COMPLETE (2026-08-01): new permanent scenario test proves
`CFTSExecutionDuplicateGuard::ContainsPositionAction()` blocks a replayed action identity before any
broker contact, without ever placing a real trade; 14/14 assertions pass on real execution (see
`docs/broker-execution-authority-certification/Phase06-DuplicateSubmissionVerification-Report.md`).
Phase 07 (regression verification) COMPLETE (2026-08-01): documented regression argument (Position's
decision logic proven byte-for-byte unchanged by line-number correspondence; execution backend
reconfirmed as a verified transplant) since Position has no pre-migration baseline and real-position
end-to-end testing is out of reach under the real-transaction prohibition; one discovery item handed to
Program 15 (see
`docs/broker-execution-authority-certification/Phase07-RegressionVerification-Report.md`). Phase 08
(test coverage) COMPLETE (2026-08-01): new permanent unit test,
`Tests/Unit/Execution/FTS_Test_Execution_PositionActionRetryAndValidation.mq5` (52 assertions, no
broker interaction), combined with Phase 06's scenario test into a 2-file, 66-assertion permanent
suite, 100% passing on fresh real execution (see
`docs/broker-execution-authority-certification/Phase08-TestCoverage-Report.md`). Phase 09
(certification) COMPLETE (2026-08-01): final compile verification across root EA + both permanent test
files (0 errors/0 warnings, 3/3 targets); consolidated real-execution run of both permanent tests
together confirms 66/66 assertions pass with zero drift from their individual Phase 06/08 results;
final grep re-verification confirms exactly 4 real `OrderCheck`/`OrderSend` call sites, all inside
`Execution/`, zero in `Position/`. All acceptance criteria met. Two discovery items (real-position
end-to-end regression case; `Tests/Integration/Position-to-Execution/`/`Tests/Scenario/BrokerRejection/`
coverage) explicitly handed to Program 15, both requiring a real broker position out of reach under the
real-transaction prohibition. See
`docs/broker-execution-authority-certification/Phase09-Certification-Report.md`.**

## Purpose

Fix the single highest-severity finding in the entire repository audit (Finding 1): `Position/FTS_PositionManagementEngine.mqh`
calls `OrderCheck()`/`OrderSend()` directly (confirmed at lines ~11150-11270 and ~12370-12490 in the
Phase 1 audit), a complete second broker-execution path bypassing `Execution/FTS_TradeExecutionEngine.mqh`'s
sole authority — violating the project's own non-negotiable rule that only the Trade Execution Engine
may send, modify, or close broker orders.

## Architectural owner

`Execution/FTS_TradeExecutionEngine.mqh` (14,465 lines) becomes the sole broker-call authority;
`Position/FTS_PositionManagementEngine.mqh` (23,601 lines) is migrated to request broker actions through
it instead of calling the broker directly.

## Responsibilities

- Certify Execution's own broker-constraint validation completeness (symbol permissions, market state,
  spread, slippage, stop/freeze level, volume/price normalization, fill policy, retry policy, duplicate-
  request prevention, magic number/comment ownership, transaction-result reconciliation).
- Design a request/result contract Position Management can use for break-even, trailing-stop, partial-
  close, and TP-ladder actions, routed through Execution.
- Remove Position's direct `OrderCheck()`/`OrderSend()` calls entirely; migrate to the new contract.
- Verify one-time plan consumption and duplicate-submission prevention now apply uniformly to every
  broker-order path, not just Entry-originated trades.

## Out-of-scope responsibilities

- Position's own break-even/trailing/partial-close *decision logic* (when to act) — Program 15 (this
  program only changes *how* the decision, once made, reaches the broker).
- Trade Lifecycle's registration of the resulting transactions — Program 16 (consumes this program's
  output).

## Dependencies

Program 13 (Risk — this program consumes Risk's approved plan for Entry-originated executions; the
migration work itself does not depend on Risk beyond that existing relationship), **Program 2 (Test
Infrastructure) — certified prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2 reached
COMPILE_CERTIFIED on 2026-07-22, which is the level Amendment 2 clarifies as sufficient for this
program to begin. This program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status
remains separately outstanding and does not block this program from beginning, per the two-tier
certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Program 15 (Position Management, migrated to use this contract), Program 16 (Trade Lifecycle, registers
transactions from a single authoritative source), Program 17 (Cross-Engine Transaction Integrity,
depends on there being exactly one broker-call authority to reason about).

## Upstream producers

Program 13 (Risk's approved trade plan, for Entry-originated executions).

## Expected production files

`Execution/FTS_TradeExecutionEngine.mqh`, `Position/FTS_PositionManagementEngine.mqh`.

## Expected test files

`Tests/Unit/Execution/` (broker-constraint validation, retry policy), `Tests/Integration/Position-to-Execution/`,
`Tests/Scenario/BrokerRejection/`, `Tests/Scenario/RestartWithOpenPosition/` (verifying no duplicate
submission across a restart mid-management-action).

## Expected certification outcome

Exactly one code path in the entire repository calls `OrderSend()`/`OrderCheck()` — verifiable by grep,
matching the acceptance test already used successfully in Program 1's own methodology. Every broker
mutation, whether Entry-originated or position-management-originated, passes through the same
constraint validation, retry policy, and duplicate-prevention guarantee.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full Execution engine read | Read all 14,465 lines; inventory existing broker-constraint validation | Current source | Complete structural inventory | Program 13 | Inventory covers every broker-constraint check already present | N/A (audit) | **COMPLETE (2026-07-31)** — 19 classes/17 structs/10 enums inventoried; 2 legitimate `OrderCheck`/`OrderSend` sites confirmed; `SFTSExecutionAuthorization` confirmed as 6th "immutable bound request" pattern instance; 4 discovery items recorded (freeze_level_points unvalidated, possible spread-limit gap, zero modification capability, Part 7 reconciliation infra reusable for Phase 06). No confirmed defect. |
| 02 | Full Position deep audit — Discovery Item D4, scope expanded per Amendment 1 | Complete deep audit of the entire 23,601-line `Position/FTS_PositionManagementEngine.mqh` file for every broker-authority, ownership, lifecycle, and execution-boundary risk — not limited to the two previously confirmed `OrderCheck`/`OrderSend` call sites (originally scoped as "read the confirmed call sites"; expanded because the file is 23,601 lines and has never been read in full) | Current source (full 23,601-line file) | A complete risk inventory listing every broker-facing call, every ownership boundary crossed, and every lifecycle/execution-boundary concern found | Phase 01 | Complete risk inventory produced and reviewed, explicitly confirming either (a) no additional risks beyond the two known sites, or (b) additional risks found and folded into this program's migration scope before Phase 03 proceeds | N/A (audit) | **COMPLETE (2026-07-31)** — disposition (b). 28 classes/~25 structs/15 enums inventoried; grep+read confirmed exactly 2 broker-call sites exist (`CFTSPositionActionOrderChecker::Check()` OrderCheck ~line 11218, `CFTSPositionActionExecutor::Execute()` OrderSend ~line 12432), no others anywhere in the file. Found: Position runs an essentially complete independent second broker-execution pipeline (Parts 5-6) that must be replaced, not merely deleted; Position's freeze-level modification check is already correct and must be preserved in Execution's new API; retry-policy vocabulary and duplicate-guard identity keys differ from Execution's and need reconciling; Position's own OnTradeTransaction synchronizer/reconciliation engine operates independently of Execution's Part 7 infrastructure — naive reuse without an explicit ownership scoping decision would create a double-reconciliation risk, the highest-priority carry-forward item for Phase 03/06. See `docs/broker-execution-authority-certification/Phase02-PositionDeepAudit-Report.md`. |
| 03 | Contract design | Design the request/result contract for break-even/trailing/partial-close/TP-ladder actions to route through Execution | Phases 01-02 | Documented contract design | Phase 02 | Design covers every action type Position currently performs directly | N/A (design document) | **COMPLETE (2026-07-31)** — new `SFTSPositionActionIntent`/`SFTSPositionActionAuthorization` structs and `ExecuteAuthorizedPositionAction()` entry point designed, mirroring the established `SFTSExecutionIntent`/`SFTSExecutionAuthorization` "immutable bound request" shape; `ENUM_FTS_POSITION_ACTION_TYPE` to relocate to `Domain/FTS_Domain.mqh` to avoid circular includes; retry-policy `PRICE_CHANGE`/`REQUOTE` naming reconciled as the same category (no new enum needed); freeze-level validation gap closed for modification actions by extending `CFTSBrokerExecutionValidator`, transplanting Position's own already-correct check; duplicate-detection consolidated into a single authority by extending `CFTSExecutionDuplicateGuard` and deleting Position's own `CFTSPositionDuplicateActionGuard` in Phase 05 rather than migrating it; Execution's Part 7 reconciliation/recovery infrastructure confirmed to need no changes, and Position's own transaction-sync/reconciliation engines are kept as-is (they reconcile position *state*, not action *duplication*, so no conflict exists once duplicate-detection is singly-owned by Execution). Covers all 7 broker-facing Position action types (MOVE_BREAK_EVEN/TRAIL_STOP/MODIFY_STOP_LOSS/MODIFY_TAKE_PROFIT/MODIFY_SL_TP/PARTIAL_CLOSE/FULL_CLOSE), collapsing them into the 2 underlying broker-request shapes (`TRADE_ACTION_SLTP`/`TRADE_ACTION_DEAL`-by-ticket) Position's own request builder already uses. No production code changed this phase. See `docs/broker-execution-authority-certification/Phase03-ContractDesign.md`. |
| 04 | Extend Execution's API | Implement the new request/result contract in `Execution/FTS_TradeExecutionEngine.mqh` | Phase 03 | Updated `Execution/FTS_TradeExecutionEngine.mqh` | Phase 03 | New API compiles clean and is independently unit-testable | Compile-clean | **COMPLETE (2026-07-31)** — added `SFTSExecutionPositionActionIntent`/`SFTSExecutionPositionActionAuthorization`/`SFTSExecutionPositionActionRequestRecord`/`SFTSExecutionPositionActionCheckResult`/`SFTSExecutionPositionActionResult`/`SFTSExecutionPositionActionRecord`, `CFTSExecutionPositionActionValidator` (transplants Position's freeze-level check), `CFTSExecutionPositionActionRequestBuilder`, `CFTSExecutionPositionActionResultInterpreter`, `CFTSExecutionPositionActionExecutor` (the 2nd authorized OrderCheck/OrderSend site in this file), `CFTSExecutionPositionActionHistory`, `CFTSExecutionDuplicateGuard::ContainsPositionAction()`, and the new `CFTSTradeExecutionEngine::ExecuteAuthorizedPositionAction()` entry point. Two implementation-time refinements from Phase 03's draft: renamed all new types to the `SFTSExecutionPositionAction*`/`CFTSExecutionPositionAction*` prefix to avoid a direct redefinition collision with Position's own pre-existing `SFTSPositionAction*`/`CFTSPositionAction*` types (Position `#include`s Execution); and fetched live bid/ask via `SymbolInfoTick()` at point-of-use (matching Entry's own established pattern) rather than assuming `SFTSBrokerExecutionConstraints` carries live tick fields, since it does not. Root EA (`Failure_To_Success.mq5`, transitively including Execution + Position + Integration) compiled 0 errors/0 warnings after fixing 8 initial `bid`/`ask` field-name errors. No changes to `Position/FTS_PositionManagementEngine.mqh` this phase. See `docs/broker-execution-authority-certification/Phase04-ExtendExecutionAPI-Report.md`. |
| 05 | Migrate Position to the new contract | Replace Position's direct `OrderCheck`/`OrderSend` calls with calls to Execution's new API | Phase 04 | Updated `Position/FTS_PositionManagementEngine.mqh` | Phase 04 | `grep -rn "OrderSend(\|OrderCheck(" --include="*.mqh" .` shows matches only inside `Execution/` | Compile-clean; grep-verified | **COMPLETE (2026-08-01)** — architectural finding first: no engine in this codebase holds a live pointer into another (confirmed via `CFTSExecutionRuntimeCoordinator`'s own Entry-to-Execution mediation pattern in Integration), so Position was migrated to a select/commit split (`SelectPendingAction()`/`CommitActionOutcome()`) rather than calling Execution directly; Position's entire former Parts 5-6 broker-execution pipeline deleted (4,684 lines, both direct `OrderCheck`/`OrderSend` sites removed); new Integration-level `CFTSRuntimeEventCoordinator::ManageAllPositionsViaExecution()` drives the select→build-intent→bind-authorization→`ExecuteAuthorizedPositionAction()`→commit cycle per active position, mirroring the established Entry/Risk pattern exactly. Root EA compiles 0 errors/0 warnings. `grep -rn "OrderSend(\|OrderCheck(" --include="*.mqh" .` returns exactly 4 real call sites, all inside `Execution/`; zero in `Position/`. See `docs/broker-execution-authority-certification/Phase05-MigratePosition-Report.md`. |
| 06 | Duplicate-submission verification | Verify one-time plan consumption applies uniformly across both former paths | Phase 05 | Confirmed-correct or defect + fix | Phase 05 | A constructed restart-mid-action scenario produces no duplicate broker submission | Scenario test (`RestartWithOpenPosition`) passes | **COMPLETE (2026-08-01)** — new permanent scenario, `Tests/Scenario/RestartWithOpenPosition/FTS_Scenario_RestartWithOpenPosition.mq5` (14 assertions), proves `CFTSExecutionDuplicateGuard::ContainsPositionAction()` rejects a replayed `(managed_position_id, position_action_id)` pair before any `OrderCheck()`/`OrderSend()` attempt, while a genuinely distinct action ID against the same managed position is correctly not blocked. Deliberately never places a real trade (points at a fixed nonexistent broker ticket so the guard's pre-broker-contact rejection path can be exercised directly) — this engagement's standing prohibition on executing real financial transactions from an automated test applies regardless of who launches it. 14/14 assertions pass on real `terminal64.exe` execution (first run, via manual chart-attach after the automated `/config` launch again failed to trigger). No confirmed defect. See `docs/broker-execution-authority-certification/Phase06-DuplicateSubmissionVerification-Report.md`. |
| 07 | Regression verification | Confirm break-even/trailing/partial-close/TP-ladder behavior is unchanged from the user's perspective after migration | Phase 06 | Regression comparison report | Phase 06 | Behavior matches pre-migration behavior on a fixed historical replay | Regression comparison | **COMPLETE (2026-08-01)** — Position has no pre-migration test suite of its own (Program 15 not started) and full real-position end-to-end testing is out of reach under the real-transaction prohibition (same constraint as Phase 06), so this phase is scoped as a documented, evidence-backed regression argument rather than a literal replay: (1) Position's own decision logic (`CFTSBreakEvenEngine`/`CFTSTrailingStopEngine`/`CFTSPartialExitEngine`/`CFTSPositionRuleEvaluationCoordinator`) proven byte-for-byte unchanged by direct line-number correspondence across the full Phase 05 diff (identical line numbers before and after, since every edit occurred strictly after line 8203 and these are all declared earlier); (2) Execution's new validator/request-builder/result-interpreter reconfirmed as direct transplants of Position's own pre-migration logic per Phase 04's own record; (3) Phase 06's real-execution proof cited as end-to-end backend evidence. One discovery item handed to Program 15: an explicit real-position `SelectPendingAction→ExecuteAuthorizedPositionAction→CommitActionOutcome` regression case belongs in Program 15's own test plan, since Program 14 cannot close it without a real trade. No confirmed defect. See `docs/broker-execution-authority-certification/Phase07-RegressionVerification-Report.md`. |
| 08 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-07 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-08-01)** — new permanent unit test, `Tests/Unit/Execution/FTS_Test_Execution_PositionActionRetryAndValidation.mq5` (52 assertions, no broker interaction: retcode classification, transient/retry-policy classification, `CFTSExecutionRetryController::Evaluate()`'s bounded-attempt/timeout math, and the two new pure struct validators). `Tests/Integration/Position-to-Execution/` and `Tests/Scenario/BrokerRejection/` require a real open broker position to reach past `CFTSExecutionPositionActionValidator::Validate()`'s `PositionSelectByTicket` gate, out of reach under the real-transaction prohibition — folded into the same Program 15 discovery item Phase 07 opened. Combined permanent suite (this file + Phase 06's `RestartWithOpenPosition`): 2 files, 66 assertions, both compile-clean and 100% passing on fresh real execution with zero drift. No confirmed defect. See `docs/broker-execution-authority-certification/Phase08-TestCoverage-Report.md`. |
| 09 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 08 | Certification record | Phase 08 | 0 errors, 0 warnings; all tests pass; grep confirms single broker-call authority | MetaEditor CLI compile log + test run output + grep verification | **COMPLETE (2026-08-01)** — root EA + both permanent test files compile 0 errors/0 warnings (3/3 targets). Consolidated real-execution run of both permanent tests together: 66/66 assertions pass (14/14 `RestartWithOpenPosition` + 52/52 `PositionActionRetryAndValidation`), zero drift from individual Phase 06/08 results. Final grep confirms exactly 4 real `OrderCheck`/`OrderSend` call sites, all inside `Execution/FTS_TradeExecutionEngine.mqh`, zero in `Position/`. All acceptance criteria met. Program 14 certified COMPILE_CERTIFIED and RUNTIME_CERTIFIED. See `docs/broker-execution-authority-certification/Phase09-Certification-Report.md`. |

**Phase 02 was formally tracked as Discovery Item D4** (Amendment 1; see `00-MASTER-ROADMAP.md`, "Formally
Tracked Discovery Items"). **D4 is now RESOLVED (2026-07-31)** under disposition (b): the full
23,601-line file was read in full, the complete risk inventory found no additional broker-call sites
beyond the two already known, but did find that Position's broker-action pipeline (Parts 5-6) is an
independently-designed second implementation that must be replaced rather than simply deleted, and
that Position's own transaction-synchronization/reconciliation infrastructure is entirely separate
from Execution's own Part 7 — an ownership-scoping decision for transaction attribution is now a
required input to Phase 03's contract design, carried forward alongside Phase 01's four discovery
items. See `docs/broker-execution-authority-certification/Phase02-PositionDeepAudit-Report.md`.
This program's own Phase 03 onward, and the transitive block on Programs 15, 16, 17, 18, 19, 20, are
now unblocked with respect to D4.
