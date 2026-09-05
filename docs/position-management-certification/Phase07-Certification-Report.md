# Program 15, Phase 07 — Certification

**Status: COMPLETE (2026-08-01). Program 15 (Position Management State Machine Certification) is
COMPILE_CERTIFIED and RUNTIME_CERTIFIED. 0 errors, 0 warnings on the root EA; full 4-file permanent
suite (132 assertions) passes 132/132 on fresh real `terminal64.exe` execution with zero drift. No
confirmed defect remains open in Program 15's own scope.**

## Objective

Per `PGM-15-position-management.md` Phase 07: final compile + full test-suite run; sign off this
program complete. Acceptance: "0 errors, 0 warnings; all tests pass." Certification requirements:
"MetaEditor CLI compile log + test run output."

## 1. Compile verification

`Failure_To_Success.mq5` (root EA, transitively includes `Position/FTS_PositionManagementEngine.mqh`)
compiled via `Tests\Framework\Invoke-FTSCompileTest.ps1`: **0 errors, 0 warnings.**

## 2. Final consolidated test-suite run

All four permanent Program 15 test files re-staged to `MQL5/Scripts/Failure_To_Success/` and manually
attached to a chart together for the certification record (the automated `terminal64.exe /config`
launch again failed to trigger, consistent with every attempt this session). Polled from
`MQL5/Files/FTS_TestResults.csv` against a recorded baseline: exactly 136 new lines (132 assertions +
4 summaries).

| File | Result |
|---|---|
| `Tests/Unit/Position/FTS_Test_Position_BreakEvenTrigger_Phase02.mq5` | **44/44 PASS** |
| `Tests/Unit/Position/FTS_Test_Position_TrailingStopCalculation_Phase03.mq5` | **34/34 PASS** |
| `Tests/Unit/Position/FTS_Test_Position_PartialExitLadder_Phase04.mq5` | **42/42 PASS** |
| `Tests/Scenario/ManagementDuringLockout/FTS_Scenario_ManagementDuringLockout.mq5` | **12/12 PASS** |
| **Combined** | **132/132 PASS, 0 failures** |

Zero drift from Phase 06's own consolidated run. Evidence archived at
`docs/position-management-certification/evidence/Phase07_Certification_ConsolidatedRun_Results.csv`.

## 3. Broker-call authority re-verification (regression check against Program 14)

Program 15 audited decision logic only and never touched broker-call code, but as a sanity check that
nothing regressed Program 14's own certified invariant: `grep -rn "OrderSend(\|OrderCheck(" --include="*.mqh" .`
still returns exactly 4 real call sites, all inside `Execution/FTS_TradeExecutionEngine.mqh`
(lines 7196, 9240, 12448, 12615), zero in `Position/`. Unchanged from Program 14's own Phase 09
certification record.

## 4. Acceptance criteria disposition

| Criterion | Status |
|---|---|
| 0 errors, 0 warnings | Met |
| All tests pass | Met — 132/132, zero drift |

## 5. Summary of findings across all six phases

No confirmed code defect was found anywhere in Program 15's scope. Three discovery items were
resolved, all as documented findings rather than fixes:

1. **Break-even's single-RR-threshold trigger** (Phase 02): a real improvement over a raw points
   threshold (normalized by risk distance), but the project's own default `break_even_offset_points=0`
   provides zero price-based cost cushion — a configuration recommendation, not a code defect.
2. **A defensive, likely-unreachable `PARTIAL_EXIT_ALREADY_APPLIED` check** (Phase 04) in
   `CFTSPartialExitEngine::Evaluate()`, given `ResolveEligibleIndex()`'s own upstream filtering — dead
   code, not a functional defect.
3. **Management-during-lockout** (Phase 05, resolving Phase 01's Discovery Item 2): confirmed correct
   by exhaustive static trace of `Integration/FTS_SystemIntegrationEngine.mqh` — position management is
   structurally and configurationally decoupled from entry-lockout state, matching the project's own
   Capital Preservation Philosophy.

All three break-even/trailing/partial-exit decision engines were proven pure, side-effect-free, and
numerically exact against hand-calculated values across 120 unit assertions (Phases 02-04); the
lockout question was resolved with both a code citation and a real-execution scenario test (Phase 05,
12 assertions).

## 6. Conclusion

Position Management's remaining decision logic — break-even, trailing-stop, partial-close/TP-ladder,
and continued management under lockout — is certified correct. Program 15 (Position Management State
Machine Certification) is hereby certified **COMPILE_CERTIFIED and RUNTIME_CERTIFIED**, its full
7-phase scope complete, with no confirmed defect open in its own scope.

## Next step

None within Program 15 — program complete. Program 16 (Trade Lifecycle) is the next program in
sequence, per `00-MASTER-ROADMAP.md`'s own dependency ordering (needs Position's registered
transactions).
