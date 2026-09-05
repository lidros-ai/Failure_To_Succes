# Program 13 — Risk Management Certification

**Status: All 7 phases COMPLETE. Program 13 is COMPILE_CERTIFIED and RUNTIME_CERTIFIED.** REM-P13-002
(the sole remaining open defect) was resolved 2026-07-25 in a dedicated semantic-remediation phase —
see `docs/risk-management-certification/REM-P13-002-Remediation-Report.md`. No open confirmed defect
remains anywhere in Program 13's remediation register (see
`docs/risk-management-certification/Phase07-Certification-Report.md` for the Phase 07 certification
verdict that preceded this final resolution). Phase 01: full 14,133-line engine read and
structural inventory (`docs/risk-management-certification/Phase01-Final-Deliverable.md`), seven
discovery items identified and classified. Phase 02 (position-sizing audit): confirmed
`CFTSRiskPositionSizer`'s sizing math against hand-derived tick economics for EURUSD and USDJPY, both
directions — 56/56 real assertions pass (`docs/risk-management-certification/Phase02-PositionSizing-Report.md`).
Phase 02 also discovered and resolved **REM-P13-001**, a confirmed, compile-blocking
`ENUM_FTS_RISK_DECISION`/`SFTSRiskDecision` type collision with `Domain/FTS_Domain.mqh` — this
reclassifies and resolves Phase 01's Discovery Item #4 (previously thought non-compile-blocking) and
also directly resolves Program 9 Phase 16's previously-unattributed "102-error root-EA cross-check
finding." Discovery Item #6 (`cap_volume_to_broker_maximum` default) confirmed intentional, no defect.
Phase 03 (exposure/loss-limit audit) COMPLETE (2026-07-24) — all 10 documented exposure/loss-limit/
margin checks (daily loss, drawdown, max open/symbol/correlated positions, portfolio/symbol risk %,
insufficient margin, free margin level, margin usage) independently tested with pass+fail scenarios
each, 31/31 real assertions pass (see `docs/risk-management-certification/Phase03-ExposureLossLimit-Report.md`).
Phase 03 also reclassified Phase 01's daily-reset-drawdown-peak concern to **REM-P13-002, a confirmed
open defect**: `maximum_drawdown_percent` only ever reflects the current trading day's own
peak-to-trough movement (the tracked peak resets on every day-rollover and on every engine restart),
never true all-time account drawdown — remediation explicitly deferred by user decision, carried
forward open (see `docs/risk-management-certification/remediation-register.md`). Discovery Item #2
(persistence-restoration wiring) resolved: confirmed zero callers anywhere restore persisted
peak/baseline state, compounding REM-P13-002. No other open confirmed defect remains. Phase 04
(prohibited-pattern audit) COMPLETE (2026-07-24) — martingale/escalation-after-loss confirmed
unconditionally architecturally impossible (no config field anywhere could reintroduce a
loss-history dependency into sizing; budget strictly decreases across simulated losses for
EQUITY_PERCENT, stays exactly constant for FIXED_LOT, gets further capped by the percentage safety
backstop for FIXED_MONETARY_RISK under severe drawdown). Grid (same-symbol stacking) confirmed
prevented under the shipped default (`maximum_symbol_positions=1`) but honestly classified as
config-dependent, not architecturally hard-coded — relaxing that one field makes stacking
structurally possible again. 23/23 real assertions pass (see
`docs/risk-management-certification/Phase04-ProhibitedPatterns-Report.md`). No new confirmed defect;
REM-P13-002 remains open, carried forward. Phase 05 (duplicate-approval/stale-plan audit) COMPLETE
(2026-07-24) — `CFTSRiskDuplicateApprovalGuard` and `FTSIsUsableRiskApproval()` both confirmed correct
across 12 real scenarios (active/consumed/rejected/vetoed/mismatched-ID/multi-entry-newest-first
duplicate detection; never-expires/expired/future-expiry/not-approved/invalid-reference-time
staleness handling); `ValidateAuthoritativeRiskRequest()`'s own re-submission/expiry checks confirmed
present and correctly ordered by direct code trace (private coordinator method, full-coordinator
wiring confirmed infeasible for isolated testing, matching Program 9's established constraint). 17/17
real assertions pass (see `docs/risk-management-certification/Phase05-DuplicateApprovalStalePlan-Report.md`).
No new confirmed defect; REM-P13-002 remains open, carried forward per explicit user direction to a
dedicated semantic-remediation phase. Phase 06 (test coverage) COMPLETE (2026-07-24) — the full
permanent `Tests/Unit/Risk/` suite (4 files spanning Phases 02-05, 127 assertions total) batch-compiled
clean (discovered=4 compiled_pass=4 compiled_fail=0) and ran together in one consolidated real
`terminal64.exe` pass: **127/127 assertions pass, 0 failures**, exactly matching each file's own
individually-verified count (see `docs/risk-management-certification/Phase06-TestCoverage-Report.md`).
No end-to-end coordinator-level scenario test exists — honestly documented as infeasible pending
Program 12 (Entry), not a coverage gap this phase could close. No new confirmed defect; REM-P13-002
remains open, carried forward. Phase 07 (certification) COMPLETE (2026-07-25) — final compile
verification across all 8 relevant targets (engine, all 4 permanent tests, and the 3 files touched by
REM-P13-001) clean, 0 errors/0 warnings each. During this phase's own final consolidated run,
`FTS_Test_Risk_PositionSizing_Phase02.mq5` (written before the connection-timing race was first
diagnosed in Phase 03) was found to still lack that fix and failed 0/8; backfilled the same
`TERMINAL_CONNECTED` wait used in Phases 03/04, then passed 56/56 on rerun — a harness-timing issue,
not a production defect. Final consolidated suite: **127/127 real assertions pass, 0 failures** (see
`docs/risk-management-certification/Phase07-Certification-Report.md`). **Program 13 is
COMPILE_CERTIFIED; overall/RUNTIME_CERTIFIED status remains BLOCKED pending REM-P13-002**, which stays
open and explicitly deferred to a dedicated future semantic-remediation phase.

## Purpose

Certify Risk's absolute-veto authority: position sizing, exposure limits, and structural veto, with an
explicit prohibition on martingale, grid recovery, or risk-escalation-after-losses.

## Architectural owner

`Risk/FTS_RiskManagementEngine.mqh` (14,133 lines, 31 classes/structs per the Phase 1 audit).

## Responsibilities

- Position sizing from valid Entry/SL geometry and broker tick economics (tick size, tick value,
  contract size, digits, volume step, min/max volume).
- Margin availability, existing exposure, correlated exposure, portfolio risk, daily/weekly loss,
  drawdown, consecutive-loss, max-open-trades, max-symbol-exposure, max-directional-exposure checks.
- Minimum reward-to-risk enforcement.
- Verifying the explicit prohibitions: no martingale, no grid recovery, no risk increase after losses,
  no averaging into invalidated trades, no unlimited pyramiding, no stop-loss removal, no hidden
  emergency risk escalation.
- Duplicate-approval and stale-plan-identity prevention.

## Out-of-scope responsibilities

- Portfolio-level aggregate exposure across all open positions — Program 18 (Risk checks the position
  being proposed; Portfolio checks the account as a whole).
- Broker constraint validation (filling, stops, freeze level) — Program 14 (Execution's domain; Risk
  only needs correct SL/TP geometry inputs to size the position).

## Known finding for this program to address (surfaced by Program 3, not yet fixed)

Program 3's Phase 02 canonical-type-shadowing audit (2026-07-22) confirmed, by direct read and grep, that
`Risk/FTS_RiskManagementEngine.mqh` independently defines its own `enum ENUM_FTS_RISK_DECISION`
(`FTS_RISK_DECISION_NONE/APPROVED/REJECTED/VETOED`) and its own `struct SFTSRiskDecision`, both sharing
identical names with — but structurally different from — the canonical versions in
`Domain/FTS_Domain.mqh` (`FTS_RISK_NOT_EVALUATED/APPROVED/REJECTED`, no `VETOED` state). This file does
not `#include` `Domain/FTS_Domain.mqh`, so this is not a live compile conflict, only a conceptual
duplication of the same identity type — the kind of violation the project's own documented acceptance
criterion ("No engine may introduce a competing direction/state/identity type when a canonical type
exists") exists to prevent. Not fixed as part of Program 3 (out of that program's scope — a single-file
change belonging here). See `docs/configuration-domain-contracts/progress.md`, Phase 01/02, for the full
evidence trail.

## Dependencies

Program 12 (Entry), **Program 2 (Test Infrastructure) — certified prerequisite, Amendment 1; gate
satisfied, Amendment 2.** Program 2 reached COMPILE_CERTIFIED on 2026-07-22, which is the level
Amendment 2 clarifies as sufficient for this program to begin. This program is therefore UNBLOCKED.
(Program 2's own RUNTIME_CERTIFIED status remains separately outstanding and does not block this
program from beginning, per the two-tier certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Program 14 (Broker Execution Authority — consumes Risk's approved plan).

## Upstream producers

Program 12.

## Expected production files

`Risk/FTS_RiskManagementEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Unit/Risk/` (position sizing, exposure limits, prohibited-pattern detection).

## Expected certification outcome

Position sizing is verified numerically correct against broker tick economics; every documented
prohibition (martingale, grid, escalation) is confirmed structurally impossible, not just
policy-discouraged.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full engine read and inventory | Read all 14,133 lines; inventory every check and calculation | Current source | Complete structural inventory | Program 12 | Inventory covers all 31 classes/structs | `docs/risk-management-certification/Phase01-Final-Deliverable.md` | **COMPLETE** |
| 02 | Position-sizing audit | Verify sizing calculation against broker tick economics | Phase 01 | Confirmed-correct or defect + fix | Phase 01 | Sizing matches hand-calculated values for at least two symbols with different tick values | `docs/risk-management-certification/Phase02-PositionSizing-Report.md`, 56/56 real assertions (EURUSD/USDJPY, both directions) | **COMPLETE** |
| 03 | Exposure/loss-limit audit | Verify all documented exposure and loss limits are enforced | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | Each limit is independently tested and confirmed to veto correctly | `docs/risk-management-certification/Phase03-ExposureLossLimit-Report.md`, 31/31 real assertions (10 limits) | **COMPLETE** |
| 04 | Prohibited-pattern audit | Verify martingale/grid/escalation-after-loss patterns are structurally impossible, not just discouraged | Phase 03 | Confirmed-correct or defect + fix | Phase 03 | A constructed attempt at each prohibited pattern is rejected by the code itself | `docs/risk-management-certification/Phase04-ProhibitedPatterns-Report.md`, 23/23 real assertions | **COMPLETE** |
| 05 | Duplicate-approval/stale-plan audit | Verify the same plan cannot be approved twice and stale plan identities are rejected | Phase 04 | Confirmed-correct or defect + fix | Phase 04 | Re-submission of an already-approved plan is rejected | `docs/risk-management-certification/Phase05-DuplicateApprovalStalePlan-Report.md`, 17/17 real assertions | **COMPLETE** |
| 06 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-05 | Passing test suite | Program 2 | All listed tests exist and pass | `docs/risk-management-certification/Phase06-TestCoverage-Report.md`, 127/127 real assertions | **COMPLETE** |
| 07 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 06 | Certification record | Phase 06 | 0 errors, 0 warnings; all tests pass | `docs/risk-management-certification/Phase07-Certification-Report.md`, 8/8 compile targets clean, 127/127 real assertions | **COMPLETE — COMPILE_CERTIFIED at the time; REM-P13-002 (then open) subsequently resolved 2026-07-25, see `docs/risk-management-certification/REM-P13-002-Remediation-Report.md` — Program 13 is now fully RUNTIME_CERTIFIED** |
