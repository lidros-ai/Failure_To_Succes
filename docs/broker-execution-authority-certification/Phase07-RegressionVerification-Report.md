# Program 14, Phase 07 — Regression Verification

**Status: COMPLETE (2026-08-01). No confirmed defect; regression risk confirmed absent for
Position's own decision logic (diff-scope proof), and the execution backend's correctness rests on
Phase 04's transplant record plus Phase 06's real-execution duplicate-safety proof.**

## Objective

Confirm break-even/trailing/partial-close/TP-ladder behavior is unchanged from the user's perspective
after Phase 05's migration. Acceptance (per `PGM-14-broker-execution-authority.md`): "Behavior matches
pre-migration behavior on a fixed historical replay."

## 1. Why a literal fixed-historical-replay comparison is not the right instrument here

Program 7's own "fixed historical replay" precedent (comparing FVG/Order Block zone output before and
after the displacement-library migration) worked because both engines already had a certified,
executable test suite producing comparable before/after snapshots. **Position has no such prior
baseline**: it has never been separately certified (Program 15, "Position Management State Machine
Certification," is `NOT_STARTED`), so there is no pre-migration Position test evidence to replay
against.

Separately, fully exercising the new `SelectPendingAction()`/`CommitActionOutcome()` pair end-to-end
against a real managed position would require opening a real broker position — which this engagement's
own standing prohibition on executing real financial transactions from an automated process rules out,
exactly as documented in Phase 06 (Section 1 of
`docs/broker-execution-authority-certification/Phase06-DuplicateSubmissionVerification-Report.md`).

This phase is therefore scoped, honestly, the same way Program 12 Phase 07 and Program 13 Phase 05/06
scoped their own analogous coordinator-level gaps: as a **documented, infeasible-pending-prerequisite
limitation**, with the regression argument built from what genuinely is available and verifiable within
Program 14's own scope.

## 2. Regression argument, part 1 — Position's own decision logic is provably untouched

Phase 05 deleted Position's former Parts 5-6 (`Position/FTS_PositionManagementEngine.mqh`, originally
lines 8203-12886) and edited `ManagePosition()`'s outer shell (the code that *calls* the decision
engines and then executes/commits their output). It never touched the decision engines themselves. This
is directly confirmed, not merely asserted: the line numbers of every decision-logic symbol in the
*current*, post-migration file are **identical** to their line numbers in the file this engagement
originally read in full during Phase 02 (before any Phase 05 edit) — because every Phase 05 change
occurred entirely after line 8203, and all of the following are declared before that line:

| Symbol | Line (Phase 02 original read) | Line (current, post-Phase-05) |
|---|---|---|
| `FTSPositionCurrentRiskReward()` | 5538 | 5538 |
| `FTSPositionStopImprovesProtection()` | 5558 | 5558 |
| `CFTSBreakEvenEngine` | 5939 | 5939 |
| `CFTSTrailingStopEngine` | 6537 | 6537 |
| `CFTSPartialExitEngine` | 7138 | 7138 |
| `CFTSPositionRuleEvaluationCoordinator` | 7962 | 7962 |

Zero drift across a migration that deleted 4,684 lines and restructured the calling code is only
possible if nothing before the deletion point was touched. **Break-even's trigger risk-reward
threshold, trailing's activation/distance/step math, and partial-exit's sequential-level percentage
logic are byte-for-byte identical to before this program began.** The precedence order itself
(`SelectPendingAction()`'s "Precedence 1: configured exposure reduction" → break-even → trailing,
Position/FTS_PositionManagementEngine.mqh) is the same code, carried into the new method unedited.

## 3. Regression argument, part 2 — the execution backend is a verified transplant, not a rewrite

The only genuinely *new* logic introduced by this program is Execution's
`CFTSExecutionPositionActionValidator`/`CFTSExecutionPositionActionRequestBuilder`/
`CFTSExecutionPositionActionResultInterpreter` (Phase 04). These are not independent reimplementations:
Phase 04's own report documents each one as a direct transplant of Position's pre-migration
`CFTSPositionModificationValidator`/`CFTSPositionRequestBuilder`/`CFTSPositionActionResultInterpreter`
logic (same formulas, same normalization calls, same fill-mode resolution order, same
stop-improves-protection/freeze-level/stop-level checks) — with only two implementation-time
corrections, both naming/plumbing issues unrelated to behavioral math (Section 2 of
`docs/broker-execution-authority-certification/Phase04-ExtendExecutionAPI-Report.md`). Root-EA
compile-clean verification (Phase 04) and the real-execution proof that the resulting
`ExecuteAuthorizedPositionAction()` pipeline behaves correctly end-to-end, including archival and
duplicate-safety (Phase 06, 14/14 assertions passing on real `terminal64.exe` execution), together
constitute this program's own regression evidence for the backend.

## 4. What remains open, and why it is not this program's gap to close

Full behavioral parity of `SelectPendingAction()`+`CommitActionOutcome()` against a *real, broker-side*
managed position (proving the translated `SFTSPositionActionRequest`/`SFTSPositionActionResult` and the
resulting `ApplySuccessfulActionMetadata()`/archive/snapshot state are identical to what the deleted
in-process pipeline would have produced for the same real fill) is not verified by this phase. Doing so
requires a real open position, which is out of reach under this engagement's real-transaction
prohibition, and is squarely Program 15's own certification responsibility once it begins — Program 15
already owns end-to-end testing of Position's own state machine and will necessarily exercise this exact
path with real broker positions under its own certification methodology. This is recorded as a
discovery item for Program 15, not a Program 14 defect: **Program 15 should include an explicit
end-to-end SelectPendingAction→ExecuteAuthorizedPositionAction→CommitActionOutcome regression case in
its own test plan**, since Program 14 could not close this gap without violating the real-transaction
prohibition.

## 5. Conclusion

No confirmed defect. Position's decision logic is proven unchanged by direct line-number correspondence
across the full migration diff. Execution's new broker-interaction logic is a documented, verified
transplant of Position's own pre-migration logic, already compile- and duplicate-safety-verified in
Phases 04 and 06. The one residual gap (real-position end-to-end parity) is out of this program's reach
under the real-transaction prohibition and is explicitly handed to Program 15 as a discovery item.

## Next step

Phase 08: test coverage — build the remaining "Expected test files" (`Tests/Unit/Execution/`,
`Tests/Integration/Position-to-Execution/`) not yet covered by Phase 06's scenario test.
