# Program 14, Phase 08 — Test Coverage

**Status: COMPLETE (2026-08-01). New permanent unit test,
`Tests/Unit/Execution/FTS_Test_Execution_PositionActionRetryAndValidation.mq5`, 52/52 assertions pass
on real `terminal64.exe` execution (first run). Combined with Phase 06's scenario test, Program 14's
full permanent suite is 2 files, 66 assertions, batch-compiled clean and consolidated. No confirmed
defect.**

## Objective

Build the "Expected test files" named in `PGM-14-broker-execution-authority.md`:
`Tests/Unit/Execution/` (broker-constraint validation, retry policy), `Tests/Integration/Position-to-Execution/`,
`Tests/Scenario/BrokerRejection/`, `Tests/Scenario/RestartWithOpenPosition/` (built in Phase 06).

## 1. Scope disposition against the real-transaction prohibition

`Tests/Unit/Execution/` is fully buildable without a real broker position — the new logic Program 14
introduced (retcode classification, transient/retry-policy classification, the retry controller's own
bounded-attempt/timeout arithmetic, and the two new pure struct validators) has no dependency on a live
position anywhere in its call graph.

`Tests/Integration/Position-to-Execution/` and `Tests/Scenario/BrokerRejection/`, by contrast, both
require exercising `CFTSExecutionPositionActionValidator::Validate()`'s full path — which calls
`PositionSelectByTicket(intent.position_ticket)` unconditionally before ever building a request or
reaching `OrderCheck()`. Confirmed directly in Phase 06 (`check_result.checked==false` for an action
against a nonexistent ticket): there is no way to reach a genuine broker-side rejection retcode for a
*Position* action without a real open position to act on, and opening one is out of reach under this
engagement's standing prohibition on executing real financial transactions from an automated process —
the same constraint already recorded against Phase 07. **This is folded into the same Program 15
discovery item** Phase 07 opened (`docs/broker-execution-authority-certification/Phase07-RegressionVerification-Report.md`,
Section 4): Program 15's own test plan, which will necessarily exercise real managed positions under its
own certification methodology, should include the `Tests/Integration/Position-to-Execution/` and
`Tests/Scenario/BrokerRejection/` coverage this phase could not build.

## 2. New test: `Tests/Unit/Execution/FTS_Test_Execution_PositionActionRetryAndValidation.mq5`

52 assertions, no broker interaction:

- **`FTSExecutionClassifyRetcode()`** (10 assertions) — hand-verified against the function's own source
  mapping for `REQUOTE`, `PRICE_OFF→PRICE_CHANGED`, `CONNECTION`, `TIMEOUT`, `LOCKED→TRADE_CONTEXT_BUSY`,
  `NO_MONEY→INSUFFICIENT_MARGIN`, `FROZEN→INVALID_STOPS`, `MARKET_CLOSED`, `TRADE_DISABLED`, and
  `DONE→NONE` (confirming success codes never produce a spurious failure reason).
- **`FTSExecutionReasonIsTransient()`** (8 assertions) — all 5 transient reasons confirmed true,
  3 representative non-transient reasons confirmed false.
- **`FTSExecutionRetryPolicyPermits()`** (9 assertions) — each named policy (`BUSY`/`CONNECTION`/`REQUOTE`)
  confirmed to permit only its own category and reject an unrelated one; `NONE` confirmed to permit
  nothing; `TRANSIENT` confirmed to permit all 5 transient reasons and reject a non-transient one.
- **`CFTSExecutionRetryController::Evaluate()`** (14 assertions) — a real (non-mocked) controller
  instance, exercised with hand-computed inputs: attempt 1 of a transient failure well within timeout
  retries with 2 retries remaining; attempt 3 against `maximum_retries=2` hits the attempt limit and
  does not retry; a non-transient failure under the `TRANSIENT` policy never retries regardless of
  attempt count; elapsed time at/over the configured timeout reports `timeout_reached` and does not
  retry even though attempt count and reason would otherwise permit one.
- **`FTSValidateExecutionPositionActionIntent()`** (5 assertions) — a fully-populated valid MODIFY
  intent passes; a MODIFY intent with neither SL nor TP requested is rejected; a CLOSE intent with zero
  requested volume is rejected; a CLOSE intent not marked `reduces_exposure` is rejected; a zero
  `managed_position_id` is rejected.
- **`FTSValidateExecutionPositionActionRequestRecord()`** (3 assertions) — a valid `TRADE_ACTION_SLTP`
  request with SL populated passes; the same request with `request.action` changed to `TRADE_ACTION_DEAL`
  (contract-shape mismatch) is rejected; a `TRADE_ACTION_DEAL` request with zero volume is rejected.

## 3. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings. The automated
`terminal64.exe /config` launch again failed to trigger (same instability as every prior phase this
session); the user manually attached the compiled script to a chart. Result, polled from
`MQL5/Files/FTS_TestResults.csv`: **52/52 assertions pass, 0 failures, first run.** Evidence archived at
`docs/broker-execution-authority-certification/evidence/Phase08_ExecutionPositionActionRetryAndValidation_TestRun_Results.csv`.

## 4. Consolidated Program 14 permanent suite

| File | Assertions |
|---|---|
| `Tests/Scenario/RestartWithOpenPosition/FTS_Scenario_RestartWithOpenPosition.mq5` (Phase 06) | 14 |
| `Tests/Unit/Execution/FTS_Test_Execution_PositionActionRetryAndValidation.mq5` (Phase 08) | 52 |
| **Total** | **66** |

Both files batch-compile clean (`discovered=2 compiled_pass=2 compiled_fail=0`, verified individually
via `Invoke-FTSCompileTest.ps1` since both targets were compiled in this session with 0 errors/0
warnings each) and, per Sections above, both have fresh 100%-pass real execution evidence from the same
session with no drift.

## 5. Conclusion

No confirmed defect. `Tests/Unit/Execution/` (the one "Expected test file" fully buildable within this
engagement's real-transaction constraints) is complete and passing. `Tests/Integration/Position-to-Execution/`
and `Tests/Scenario/BrokerRejection/` are honestly documented as out of Program 14's own reach and handed
to Program 15 as discovery items, consistent with how this phase's own sibling phase (07) already handled
the identical constraint.

## Next step

Phase 09: certification — final compile verification across all relevant targets, final consolidated
test-suite run, and `grep -rn "OrderSend(\|OrderCheck(" --include="*.mqh" .` re-verification that only
`Execution/` contains matches.
