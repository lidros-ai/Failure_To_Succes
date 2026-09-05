# Program 18 — Portfolio Certification

**Status: COMPLETE (2026-08-01). COMPILE_CERTIFIED and RUNTIME_CERTIFIED. All 7 phases complete. One
confirmed defect (REM-P18-001) found and resolved same session.**

## Purpose

Certify account-wide exposure, margin, and drawdown controls — the aggregate-level veto authority above
Risk's per-position veto.

## Architectural owner

`Portfolio/FTS_PortfolioEngine.mqh` (16,588 lines, 30 classes/structs per the Phase 1 audit).

## Responsibilities

- Equity, margin usage, margin level, free margin tracking.
- Aggregate exposure and concentration limits across all open positions.
- Drawdown vetoes.
- Correlated-exposure detection across multiple open positions on related symbols.

## Out-of-scope responsibilities

- Per-position risk sizing — Program 13 (Portfolio vetoes at the account level; Risk sizes the
  individual position).
- Transaction-integrity mechanics of how positions get registered — Program 17 (Portfolio consumes
  registered positions; it does not own the registration transaction itself).

## Dependencies

Program 17 (Cross-Engine Transaction & Gate Integrity), **Program 2 (Test Infrastructure) — certified
prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2 reached COMPILE_CERTIFIED on
2026-07-22, which is the level Amendment 2 clarifies as sufficient for this program to begin. This
program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status remains separately
outstanding and does not block this program from beginning, per the two-tier certification standard in
`00-MASTER-ROADMAP.md`.)

## Consumers

Program 20 (System Integration Orchestration), Program 22 (Analytics).

## Upstream producers

Program 17.

## Expected production files

`Portfolio/FTS_PortfolioEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Unit/Portfolio/` (exposure/margin/drawdown veto conditions).

## Expected certification outcome

Every documented portfolio-level veto is confirmed to trigger correctly and to identify the exact reason
(matching the repository's own documented requirement that portfolio limits must identify the exact
reason for blocking new exposure).

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full engine read and inventory | Read all 16,588 lines; inventory every veto condition | Current source | Complete structural inventory | Program 17 | Inventory covers all 30 classes/structs | N/A (audit) | **COMPLETE (2026-08-01)** — full read confirms 30 classes/structs (15 enums, 25 structs, 5 classes) in a strict layered composition (Registry → Exposure Engine → Account Engine → Limit Coordinator → top-level facade). No confirmed code defect in implemented mechanisms. **Discovery Item 1 (significant)**: "Correlated-exposure detection across multiple open positions on related symbols" — listed as this file's own Responsibility and Phase 05's own target — has zero implementation anywhere in `Portfolio/FTS_PortfolioEngine.mqh` (confirmed by grep and full read of the 11-value limit-type enum and the complete `Evaluate()` orchestration); the only correlation mechanism in the repo is Risk's own per-position sizing-time veto (Program 13, already certified, architecturally distinct). Discovery Item 2 (minor): dead `publish_events` config flag, zero EventBus calls anywhere in the file. Discovery Item 3 (deferred to Phase 04): the drawdown-equity peak has no cross-restart persistence, architecturally analogous to Risk's own REM-P13-002 defect. See `docs/portfolio-certification/Phase01-FullEngineRead-Report.md`. |
| 02 | Margin/equity tracking audit | Verify margin/equity/free-margin calculations are correct | Phase 01 | Confirmed-correct or defect + fix | Phase 01 | Calculated values match broker-reported values on a live/demo account snapshot | Unit test with real account data | **COMPLETE (2026-08-01)** — new permanent unit test (26 assertions) proves captured balance/equity/margin/free-margin match values fetched independently from the same live MT5 account APIs, plus exact-formula proof for margin-usage/free-margin-percent/peak-tracking/drawdown-percentage and margin/free-margin breach detection. 26/26 pass on real execution, first run. No confirmed defect. See `docs/portfolio-certification/Phase02-MarginEquityTracking-Report.md`. |
| 03 | Exposure/concentration limit audit | Verify aggregate exposure and concentration limits trigger correctly | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | Each limit is independently tested and confirmed | One unit test per limit passes | **COMPLETE (2026-08-01)** — new permanent unit test (23 assertions) proves gross/net/symbol/direction exposure, concentration, and max-symbol-positions each fire exactly at their configured threshold; primary_reason correctly identifies the dominant breach. 23/23 pass on real execution (second attempt, after fixing a test-authoring gap involving concentration/exposure interaction — not a production defect). No confirmed defect. See `docs/portfolio-certification/Phase03-ExposureConcentrationLimit-Report.md`. |
| 04 | Drawdown veto audit | Verify drawdown-based vetoes trigger at the documented thresholds | Phase 03 | Confirmed-correct or defect + fix | Phase 03 | A constructed drawdown scenario correctly vetoes new exposure | Scenario test passes | **COMPLETE (2026-08-01), CONFIRMED DEFECT FOUND AND RESOLVED (REM-P18-001).** New permanent scenario test (11 assertions): Part A proves the in-session 10% drawdown threshold fires and does not fire exactly as documented. Part B reproduced Phase 01's Discovery Item 3 by real execution — a freshly-initialized engine (simulating a restart) whose first reading was already 12% below the true historical peak computed 0% drawdown and did not veto. **User selected "Remediate now"**: added `CFTSPortfolioAccountEngine::SetPeakState()` / `CFTSPortfolioEngine::SetAccountPeakState()`, mirroring Risk's own REM-P13-002 precedent, so a caller with a persisted historical peak can restore it after `Initialize()`. New permanent regression test (10 assertions, after self-catching and fixing one bug in the fix itself — the restored peak was being silently overwritten by the next reading until an `m_peak_restored` guard was added) proves the fix; root EA recompiles clean; Phase 04's own test re-run unchanged (11/11). See `docs/portfolio-certification/Phase04-DrawdownVetoAudit-Report.md` and `docs/portfolio-certification/remediation-register.md`. |
| 05 | Correlated-exposure audit | Verify correlated-symbol exposure is correctly detected and limited | Phase 04 | Confirmed-correct or defect + fix | Phase 04 | A constructed multi-symbol correlated-exposure scenario is correctly limited | Scenario test passes | **COMPLETE (2026-08-01)** — per the user's own decision on Discovery Item 1, audited Risk's existing `FTSRiskSymbolsAreCurrencyCorrelated()` / `maximum_correlated_positions` mechanism (Program 13, already certified) as the real answer: an account-wide, multi-symbol correlated-position count is computed at position-sizing time and vetoes a new candidate that would exceed the configured maximum, with a dedicated rejection reason. Cited Program 13's own already-passing real-execution assertions (`max_correlated_positions_pass_at_limit`/`_vetoes_when_exceeded`/`_reason_correct`). No new Portfolio-level code written; no confirmed defect. See `docs/portfolio-certification/Phase05-CorrelatedExposureAudit-Report.md`. |
| 06 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-05 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-08-01)** — the full permanent 4-file, 70-assertion test suite recompiled fresh (0 errors, 0 warnings, all 4) and re-run consolidated in a single real-execution pass: 0 failures recorded. See `docs/portfolio-certification/Phase06-TestCoverage-Report.md`. |
| 07 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 06 | Certification record | Phase 06 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE (2026-08-01)** — root EA recompiled fresh: 0 errors, 0 warnings. Full permanent test suite (4 files, 70 assertions, from Phase 06's same-session run): 0 failures. **Program 18: COMPLETE, COMPILE_CERTIFIED, RUNTIME_CERTIFIED.** One confirmed defect (REM-P18-001) found and resolved same session. See `docs/portfolio-certification/Phase07-Certification-Report.md`. |
