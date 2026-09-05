# Program 14, Phase 09 — Certification

**Status: COMPLETE (2026-08-01). Program 14 (Broker Execution Authority Consolidation) is
COMPILE_CERTIFIED and RUNTIME_CERTIFIED. 0 errors, 0 warnings across all relevant compile targets;
combined permanent suite 66/66 assertions pass on fresh real `terminal64.exe` execution with zero
drift; grep confirms exactly one broker-call authority (`Execution/FTS_TradeExecutionEngine.mqh`),
zero in `Position/`. No confirmed defect remains open in Program 14's own scope.**

## Objective

Per `PGM-14-broker-execution-authority.md` row 09: "Final compile + full test-suite run; sign off
this program complete." Acceptance: "0 errors, 0 warnings; all tests pass; grep confirms single
broker-call authority." Certification requirements: "MetaEditor CLI compile log + test run output +
grep verification."

## 1. Compile verification

Three targets compiled via `Tests\Framework\Invoke-FTSCompileTest.ps1`, each a fresh invocation in
this session:

| Target | Result |
|---|---|
| `Failure_To_Success.mq5` (root EA — transitively includes `Execution/`, `Position/`, `Integration/`) | PASS — 0 errors, 0 warnings |
| `Tests/Scenario/RestartWithOpenPosition/FTS_Scenario_RestartWithOpenPosition.mq5` | PASS — 0 errors, 0 warnings |
| `Tests/Unit/Execution/FTS_Test_Execution_PositionActionRetryAndValidation.mq5` | PASS — 0 errors, 0 warnings |

## 2. Consolidated real-execution test-suite run

Both freshly-compiled `.ex5` targets were re-staged to `MQL5/Scripts/Failure_To_Success/` (confirmed
the copies were newer than any prior-phase build) and, since the automated `terminal64.exe /config`
launch again failed to trigger — the same instability observed on every attempt this session — the
user manually attached both to a chart in the already-open terminal, in a single consolidated run.
Polled `MQL5/Files/FTS_TestResults.csv` against a recorded baseline (2435 lines before, 2503 after —
exactly 68 new lines, matching 14+52 assertion lines plus 2 summary lines):

| File | Assertions | Result |
|---|---|---|
| `FTS_Scenario_RestartWithOpenPosition` | 14 | **14/14 PASS, 0 fail** |
| `FTS_Test_Execution_PositionActionRetryAndValidation` | 52 | **52/52 PASS, 0 fail** |
| **Combined** | **66** | **66/66 PASS, 0 fail** |

Zero drift from each test's own individually-verified Phase 06 (14/14) and Phase 08 (52/52) results.
Evidence archived at
`docs/broker-execution-authority-certification/evidence/Phase09_Certification_ConsolidatedRun_Results.csv`.

## 3. Grep verification — single broker-call authority

`grep -rn "OrderSend(\|OrderCheck(" --include="*.mqh" .` (repo root) returns exactly 4 genuine call
sites, all inside `Execution/FTS_TradeExecutionEngine.mqh`:

| Line | Call | Site |
|---|---|---|
| 7196 | `OrderCheck(` | `CFTSExecutionOrderChecker` (original Entry-originated path) |
| 9240 | `OrderSend(` | `CFTSTradeExecutor` (original Entry-originated path) |
| 12448 | `OrderCheck(` | `CFTSExecutionPositionActionExecutor` (new, Phase 04) |
| 12615 | `OrderSend(` | `CFTSExecutionPositionActionExecutor` (new, Phase 04) |

All other matches are either comments (`Integration/FTS_SystemIntegrationEngine.mqh:2679`,
`Execution/FTS_TradeExecutionEngine.mqh:1155/1596/12196/14127`) or
`Tests/Framework/FTS_MockBrokerAdapter.mqh`'s `MockOrderSend()`/`MockOrderCheck()` test-double methods,
which never call the real broker API. **Zero real call sites remain in `Position/`.** This is the same
grep result already confirmed in Phase 05 (post-migration) and reconfirmed here, unchanged, as the
certification record.

## 4. Acceptance criteria disposition

| Criterion | Status |
|---|---|
| 0 errors, 0 warnings | Met — 3/3 targets clean |
| All tests pass | Met — 66/66, zero drift |
| Grep confirms single broker-call authority | Met — 4/4 sites inside `Execution/`, 0 in `Position/` |

## 5. Scope note carried into Program 15

Two discovery items remain explicitly out of Program 14's own reach, both because closing them would
require opening a real broker position — prohibited for an automated process under this engagement's
standing constraint on executing real financial transactions:

1. A real-position end-to-end `SelectPendingAction→ExecuteAuthorizedPositionAction→CommitActionOutcome`
   regression case (Phase 07).
2. `Tests/Integration/Position-to-Execution/` and `Tests/Scenario/BrokerRejection/` coverage, which
   require exercising `CFTSExecutionPositionActionValidator::Validate()`'s `PositionSelectByTicket`
   gate against a real ticket (Phase 08).

Both are documented, evidence-backed scope limitations, not defects — Program 14's own acceptance
criteria are fully satisfied without them, and both belong to Program 15 (Position Management State
Machine Certification, `NOT_STARTED`), which will necessarily exercise real managed positions under
its own certification methodology.

## 6. Conclusion

Finding 1 (the single highest-severity finding in the repository audit) is resolved: Execution is now
the sole broker-call authority in the entire codebase, Position routes every action through the new
`ExecuteAuthorizedPositionAction()` contract via Integration-level mediation, and duplicate-submission
safety is proven uniform across both former paths. Program 14 (Broker Execution Authority
Consolidation) is hereby certified **COMPILE_CERTIFIED and RUNTIME_CERTIFIED**, its full 9-phase scope
complete, with no confirmed defect open in its own scope.

## Next step

None within Program 14 — program complete. Program 15 (Position Management State Machine
Certification) is the next unblocked program in sequence and inherits the two discovery items noted in
Section 5 above.
