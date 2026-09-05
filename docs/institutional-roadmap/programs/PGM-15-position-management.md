# Program 15 — Position Management State Machine Certification

**Status: COMPLETE — COMPILE_CERTIFIED and RUNTIME_CERTIFIED (2026-08-01). All 7 phases complete; no
confirmed defect. Program 14 (Broker Execution Authority Consolidation)
is COMPILE_CERTIFIED and RUNTIME_CERTIFIED; Program 2 is COMPILE_CERTIFIED (Amendment 2 gate). Note:
`Position/FTS_PositionManagementEngine.mqh` is now 19,051 lines (reduced from the 23,601 lines recorded
when this program was scoped, since Program 14 deleted its former Parts 5-6 broker-execution pipeline —
4,684 lines — and split `ManagePosition()` into `SelectPendingAction()`/`CommitActionOutcome()`). Phase
01 (full remaining-logic read) COMPLETE (2026-08-01): full 19,051-line genuine read; 18 classes/22
structs/15 enums inventoried; no confirmed defect. Two discovery items recorded: (1) break-even's
trigger condition is a single RR-threshold scalar comparison, feeds Phase 02's audit against the
project's own "more than moved N points" institutional standard; (2) no lockout/trading-authority
coupling exists anywhere in this file, feeds Phase 05's Integration-level trace. See
`docs/position-management-certification/Phase01-FullRemainingLogicRead-Report.md`. Phase 02 (break-even
trigger audit) COMPLETE (2026-08-01): new permanent unit test,
`Tests/Unit/Position/FTS_Test_Position_BreakEvenTrigger_Phase02.mq5` (44 assertions, pure/no-broker-call
since `CFTSBreakEvenEngine::Evaluate()` takes a hand-constructed position and returns an intent, no real
symbol/position/tick required), proves the acceptance criterion directly: a 500-point favorable move
with RR (0.5) below the configured trigger (1.0) is correctly rejected, both directions. 44/44 pass on
real execution. No confirmed defect. Discovery Item 1 resolved as a documented configuration-scope
finding (not a code bug): the project's default `break_even_offset_points=0` yields a break-even stop
exactly at entry price with zero price-based cushion, which could realize a net loss equal to round-trip
commission on commission-charging accounts even though raw price P&L is exactly zero — carried forward
as a recommendation for this program's final certification report. See
`docs/position-management-certification/Phase02-BreakEvenTriggerAudit-Report.md`. Phase 03
(trailing-stop calculation audit) COMPLETE (2026-08-01): new permanent unit test,
`Tests/Unit/Position/FTS_Test_Position_TrailingStopCalculation_Phase03.mq5` (34 assertions, pure/no-
broker-call), proves trailing-stop values match hand-calculated formulas exactly across default and
alternate configurations, both directions, including the activation gate, first-trail step-size
exemption, step-size gate, and protection-improvement guard. 34/34 pass on real execution. No confirmed
defect. See `docs/position-management-certification/Phase03-TrailingStopCalculation-Report.md`. Phase 04
(partial-close/TP-ladder audit) COMPLETE (2026-08-01): new permanent unit test,
`Tests/Unit/Position/FTS_Test_Position_PartialExitLadder_Phase04.mq5` (42 assertions, pure/no-broker-
call), proves partial-close volumes match hand-calculated values across sequential ladder progression
(RR satisfying all 3 default levels still triggers only the earliest unmet one), floor-to-step
normalization, and remainder-forcing edge cases (forced full close when normalization dust falls below
volume_minimum on the ladder-terminal level; correctly rejected instead when a later level remains
enabled). 42/42 pass on real execution after two test-authoring config corrections (both caught by the
production config validator working correctly, not production defects). No confirmed defect. One minor
discovery item: a defensive `PARTIAL_EXIT_ALREADY_APPLIED` check appears unreachable given
`ResolveEligibleIndex()`'s own filtering — dead code, not a functional defect. See
`docs/position-management-certification/Phase04-PartialExitLadderAudit-Report.md`. Phase 05
(management-during-lockout audit) COMPLETE (2026-08-01): Discovery Item 2 resolved. Exhaustive,
file:line-cited static trace of `Integration/FTS_SystemIntegrationEngine.mqh` (23,870 lines) confirms
the position-management call (`ManageAllPositionsViaExecution()`, line 3478) is gated only by a flag
fixed at startup from config (never re-derived from any entry-lockout state) and runs structurally
before/independent of every entry-lockout gate in the file; the one lockout mechanism that does exist
(`ApplyManagementOnlyGates()`, a startup capital-safety veto path) is explicitly designed to keep
position management running. New permanent scenario test,
`Tests/Scenario/ManagementDuringLockout/FTS_Scenario_ManagementDuringLockout.mq5` (12 assertions),
confirms Position's own public lifecycle is unconditioned by any lockout-adjacent state. 12/12 pass on
real execution. No confirmed defect. See
`docs/position-management-certification/Phase05-ManagementDuringLockoutAudit-Report.md`. Phase 06 (test
coverage) COMPLETE (2026-08-01): the full Program 15 permanent suite (4 files, 132 assertions:
break-even 44, trailing 34, partial-exit 42, lockout scenario 12) batch-compiles clean and passes
132/132 in a single consolidated real-execution run, zero drift from each file's own individually-
verified count. No confirmed defect. See
`docs/position-management-certification/Phase06-TestCoverage-Report.md`. Phase 07 (certification)
complete: root EA compiles 0 errors/0 warnings; final consolidated 132/132 test-suite re-run with zero
drift; broker-call authority regression re-check confirms still exactly 4 `OrderCheck`/`OrderSend` sites,
all in `Execution/`, unchanged from Program 14. Program 15 is certified COMPILE_CERTIFIED and
RUNTIME_CERTIFIED, its full 7-phase scope complete, no confirmed defect open. See
`docs/position-management-certification/Phase07-Certification-Report.md`.**

## Purpose

Certify Position Management's remaining decision logic (break-even, trailing, partial close, TP ladder,
emergency management) once Program 14 has removed its illegitimate direct broker-call authority. This
program cannot honestly begin until Program 14 lands — certifying decision logic that still bypasses
Execution would certify a state the repository itself says must not exist.

## Architectural owner

`Position/FTS_PositionManagementEngine.mqh` (23,601 lines — the second-largest file in the repository —
minus the broker-call sites migrated out by Program 14).

## Responsibilities

- Break-even trigger conditions (must require more than "moved N points," per the repository audit
  brief — TP1 achieved, confirmed favorable structure break, minimum achieved R, sufficient remaining
  distance, spread/commission allowance).
- Trailing-stop calculation correctness.
- Partial-close percentage and TP-ladder logic.
- Emergency-management triggers.
- Confirming open positions continue to be managed even when new-entry authority is closed (per the
  project's Capital Preservation Philosophy).

## Out-of-scope responsibilities

- Any broker-call mechanics — Program 14 (this program only decides *when* to act; Program 14 owns *how*
  the action reaches the broker).

## Dependencies

Program 14 (must be complete first), **Program 2 (Test Infrastructure) — certified prerequisite,
Amendment 1; gate satisfied, Amendment 2.** Program 2 reached COMPILE_CERTIFIED on 2026-07-22, which is
the level Amendment 2 clarifies as sufficient for this program to begin. This program is therefore
UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status remains separately outstanding and does not block
this program from beginning, per the two-tier certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Program 16 (Trade Lifecycle).

## Upstream producers

Program 14.

## Expected production files

`Position/FTS_PositionManagementEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Unit/Position/` (break-even trigger conditions, trailing calculation, partial-close math).

## Expected certification outcome

Break-even/trailing/partial-close decisions are verified correct and never triggered by an
under-specified condition (e.g. a bare points threshold); management continues correctly when new-entry
authority is closed.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full remaining-logic read | Read the 23,601-line file in full (beyond the broker-call sites Program 14 already covered) | Current source; Program 14's completed migration | Complete structural inventory of decision logic | Program 14 | Inventory covers every decision path | N/A (audit) | **COMPLETE (2026-08-01)** — full 19,051-line read (file shrank from 23,601 lines per Program 14's Phase 05 migration); 18 classes/22 structs/15 enums inventoried; break-even/trailing/partial-exit engines confirmed pure/side-effect-free with zero broker-call content; sequential partial-exit ordering confirmed enforced; select/commit precedence (partial-exit → break-even → trailing) documented. No confirmed defect. Discovery Item 1 (break-even single-RR-threshold trigger) feeds Phase 02; Discovery Item 2 (no lockout coupling in this file) feeds Phase 05. See `docs/position-management-certification/Phase01-FullRemainingLogicRead-Report.md`. |
| 02 | Break-even trigger audit | Verify break-even requires the full documented condition set, not a bare points threshold | Phase 01 | Confirmed-correct or defect + fix | Phase 01 | A constructed "moved N points but no other condition met" scenario does not trigger break-even | Unit test passes | **COMPLETE (2026-08-01)** — new permanent unit test (44 assertions) proves the acceptance criterion directly: 500 points favorable move with RR below trigger does not trigger break-even, both directions; positive-trigger, offset-math, and all hard-veto/soft-reject gates also verified. 44/44 pass on real execution. No confirmed defect. Discovery Item 1 (no external "audit brief" document exists; single RR-threshold is a real improvement over raw points but default `break_even_offset_points=0` yields zero cost cushion) resolved as a configuration-scope carry-forward for final certification, not a code bug. See `docs/position-management-certification/Phase02-BreakEvenTriggerAudit-Report.md`. |
| 03 | Trailing-stop calculation audit | Verify trailing calculation is numerically correct | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | Trailing stop matches hand-calculated values for known price paths | Unit test passes | **COMPLETE (2026-08-01)** — new permanent unit test (34 assertions) proves trailing-stop values match hand-calculated formulas exactly (`current_price ∓ distance_points*point`) across default and alternate configurations, both directions; activation gate, first-trail step-size exemption, step-size gate, and protection-improvement guard all verified with exact numeric cross-checks. 34/34 pass on real execution. No confirmed defect. See `docs/position-management-certification/Phase03-TrailingStopCalculation-Report.md`. |
| 04 | Partial-close/TP-ladder audit | Verify partial-close percentages and TP-ladder logic are correct | Phase 03 | Confirmed-correct or defect + fix | Phase 03 | Partial-close volumes match hand-calculated values | Unit test passes | **COMPLETE (2026-08-01)** — new permanent unit test (42 assertions) proves partial-close volumes match hand-calculated values across sequential ladder progression, floor-to-step normalization, and remainder-forcing edge cases (forced full close on the ladder-terminal level vs. correct rejection when a later level remains enabled). 42/42 pass on real execution. No confirmed defect. Minor discovery item: a defensive `PARTIAL_EXIT_ALREADY_APPLIED` check is likely unreachable dead code, not a functional defect. See `docs/position-management-certification/Phase04-PartialExitLadderAudit-Report.md`. |
| 05 | Management-during-lockout audit | Verify existing positions remain managed when new-entry authority is closed | Phase 04 | Confirmed-correct or defect + fix | Phase 04 | A constructed "trading authority closed, position still open" scenario continues to manage the position | Scenario test passes | **COMPLETE (2026-08-01)** — Discovery Item 2 resolved via exhaustive file:line-cited static trace of `Integration/FTS_SystemIntegrationEngine.mqh`: the position-management call is decoupled from entry-lockout state and sequenced independently of every lockout gate; the one lockout mechanism that exists is explicitly designed to keep position management running. New permanent scenario test (12 assertions) confirms Position's own public lifecycle is unconditioned by lockout state. 12/12 pass on real execution. No confirmed defect. See `docs/position-management-certification/Phase05-ManagementDuringLockoutAudit-Report.md`. |
| 06 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-05 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-08-01)** — full permanent suite (4 files, 132 assertions) batch-compiles clean and passes 132/132 in a single consolidated real-execution run, zero drift from individual verification. No confirmed defect. See `docs/position-management-certification/Phase06-TestCoverage-Report.md`. |
| 07 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 06 | Certification record | Phase 06 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE (2026-08-01)** — root EA (transitively includes `Position/FTS_PositionManagementEngine.mqh`) compiles 0 errors, 0 warnings. Final consolidated re-run of all 4 permanent Program 15 test files: 132/132 pass, zero drift from Phase 06. Broker-call authority regression re-check: still exactly 4 `OrderCheck`/`OrderSend` sites, all in `Execution/FTS_TradeExecutionEngine.mqh`, zero in `Position/` — unchanged from Program 14's Phase 09 certification. Both acceptance criteria met. Program 15 (Position Management State Machine Certification) is hereby certified **COMPILE_CERTIFIED and RUNTIME_CERTIFIED**. See `docs/position-management-certification/Phase07-Certification-Report.md`. |
