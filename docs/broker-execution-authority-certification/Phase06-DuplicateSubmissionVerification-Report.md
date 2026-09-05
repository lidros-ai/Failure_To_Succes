# Program 14, Phase 06 — Duplicate-Submission Verification

**Status: COMPLETE (2026-08-01). New permanent scenario test,
`Tests/Scenario/RestartWithOpenPosition/FTS_Scenario_RestartWithOpenPosition.mq5`, 14/14 assertions
pass on real `terminal64.exe` execution (first run). No confirmed defect.**

## Objective

Verify that one-time consumption / duplicate-submission prevention now applies uniformly across both
former broker-call paths (Entry-originated and Position-originated), now that both route through
Execution's single `CFTSExecutionDuplicateGuard`. Acceptance: a constructed restart-mid-action scenario
produces no duplicate broker submission.

## 1. Design constraint: no real trade may be placed by this test

The most direct way to prove "no duplicate broker submission" would be to open a real position, submit
a real modification action, replay it, and confirm the broker was never contacted twice. Building the
test this way was attempted first and then deliberately abandoned before running it: doing so requires
placing and closing a real live `OrderSend()`-based market position, which falls inside this
engagement's own standing prohibition on executing real financial transactions from an automated
process, regardless of authorization. The prohibition applies to the action itself, not to who
technically presses "run" — a test script whose purpose is to move real position exposure is the same
category of action whether launched by an automated `/config` startup or by a human manually attaching
it to a chart.

**Resolution used instead**: `CFTSExecutionDuplicateGuard::ContainsPositionAction()` (Phase 04) is
consulted inside `ExecuteAuthorizedPositionAction()` *before* `CFTSExecutionPositionActionExecutor::Execute()`
is ever invoked — i.e., before any `OrderCheck()`/`OrderSend()` attempt. This means the guard's exact
behavior can be proven by pointing an authorized intent at a broker ticket that is guaranteed not to
exist: the first attempt is archived into Execution's own history after failing broker-side position
validation (`FTS_EXECUTION_REJECTION_POSITION_NOT_FOUND`, raised inside
`CFTSExecutionPositionActionValidator::Validate()`, itself reached only after the constraints-capture
step and strictly before `OrderCheck()`), and a second, replayed attempt against the identical
`(managed_position_id, position_action_id)` identity is then proven to be rejected by the duplicate
guard itself. This isolates and proves exactly the restart-safety mechanism this phase certifies,
without ever placing, modifying, or closing a live trade.

## 2. Test design

`Tests/Scenario/RestartWithOpenPosition/FTS_Scenario_RestartWithOpenPosition.mq5` (14 assertions):

1. Confirms a fixed, deliberately-nonexistent ticket (`999999999`) does not resolve to a real position
   on the running account (`PositionSelectByTicket` fails) — a self-check guarding the rest of the
   test's premise.
2. Configures, initializes, and starts a real `CFTSTradeExecutionEngine`. Confirms
   `PositionActionRecordCount()==0` beforehand.
3. Builds a real `SFTSExecutionPositionActionIntent` (a stop-loss modification,
   `managed_position_id=501`, `position_action_id=9001`, referencing the nonexistent ticket) and a
   bound `SFTSExecutionPositionActionAuthorization`, then calls `ExecuteAuthorizedPositionAction()`.
   Asserts the call fails, that `check_result.checked==false` (proving `OrderCheck()` was never
   reached), and that `PositionActionRecordCount()` becomes exactly 1 (the failed attempt is archived
   as a completed, non-duplicate attempt).
4. Replays the identical `(managed_position_id=501, position_action_id=9001)` pair with a freshly-built
   intent and a freshly-bound authorization (`binding_token=2`, `ownership_cycle_id=2`) — simulating an
   Integration coordinator that restarted and lost track of the first attempt's own outcome. Asserts the
   call fails, that the error message specifically contains "already present" (the duplicate guard's own
   message text, distinguishing this rejection from a second position-not-found rejection), and that
   `PositionActionRecordCount()` **stays at 1** — the replay is rejected before ever being archived,
   confirming the guard runs strictly before any execution attempt.
5. Submits a third intent with the same `managed_position_id=501` but a genuinely distinct
   `position_action_id=9002`. Asserts this is rejected for the *original* position-not-found reason
   (error message does **not** contain "already present") and that `PositionActionRecordCount()` becomes
   exactly 2 — proving the guard is scoped precisely to the `(managed_position_id, position_action_id)`
   pair and does not over-block unrelated actions against the same managed position (e.g., a legitimate
   break-even followed by a legitimate partial-close).

## 3. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings. The automated
`terminal64.exe /config` `StartUp` launch did not trigger the script (the same instability observed
throughout this engagement); the user manually attached the compiled script to a chart in the
already-running terminal, which remains genuine real execution per this engagement's standard. Result,
polled from `MQL5/Files/FTS_TestResults.csv`: **14/14 assertions pass, 0 failures, first run.** Evidence
archived at `docs/broker-execution-authority-certification/evidence/Phase06_RestartWithOpenPosition_TestRun_Results.csv`.

## 4. Conclusion

No confirmed defect. Execution's single `CFTSExecutionDuplicateGuard` — now the sole duplicate-detection
authority for both Entry- and Position-originated broker actions, per Phase 03's own resolution of the
Phase 02 transaction-attribution risk — correctly and precisely blocks a replayed
`(managed_position_id, position_action_id)` pair before any broker contact is attempted, while leaving
distinct actions against the same managed position unaffected. A restart-mid-action scenario produces
no duplicate broker submission.

## Next step

Phase 07: regression verification — confirm break-even/trailing/partial-close/TP-ladder behavior is
unchanged from the user's perspective after migration, via a fixed historical replay comparison.
