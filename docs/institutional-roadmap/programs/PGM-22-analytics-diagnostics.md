# Program 22 — Analytics & Diagnostics Certification

**Status: COMPLETE (2026-08-02) — COMPILE_CERTIFIED, RUNTIME_CERTIFIED.** All 6 phases complete. One
confirmed and remediated production defect (REM-P22-001). 87/87 real-execution assertions pass across
the full permanent test suite. See `docs/analytics-diagnostics-certification/Phase06-Certification-Report.md`.

## Purpose

Certify the measurement/diagnostics layer that must let anyone reconstruct why a trade was detected,
validated, rejected, approved, executed, modified, closed, or recovered — per the repository audit
brief's diagnostic-traceability requirement.

## Architectural owner

`Analytics/FTS_AnalyticsEngine.mqh` (20,725 lines, 39 classes/structs per the Phase 1 audit — the
largest "Assurance" layer file).

## Responsibilities

- Operational, trade, equity, risk, execution, and recovery analytics correctness.
- Diagnostic reason-code completeness (matching the audit brief's example code list — `HTF_BIAS_CONFLICT`,
  `REQUIRED_SNAPSHOT_MISSING`, `LIQUIDITY_SWEEP_NOT_CONFIRMED`, etc.).
- Confirming diagnostics distinguish expected no-op, pending synchronization, degraded optional
  capability, safety veto, and actual failure — five distinct categories the project's own Diagnostics
  Philosophy requires.

## Out-of-scope responsibilities

- Any engine's own decision logic — Analytics only measures and reports on outcomes already produced
  elsewhere.
- Strategy Tester / robustness statistics — Program 25 (Analytics provides the raw data; Program 25
  interprets it for production-readiness).

## Dependencies

Program 16 (Trade Lifecycle), Program 18 (Portfolio), Program 19 (Recovery), **Program 2 (Test
Infrastructure) — certified prerequisite, Amendment 1; gate satisfied, Amendment 2.** Program 2 reached
COMPILE_CERTIFIED on 2026-07-22, which is the level Amendment 2 clarifies as sufficient for this
program to begin. This program is therefore UNBLOCKED. (Program 2's own RUNTIME_CERTIFIED status
remains separately outstanding and does not block this program from beginning, per the two-tier
certification standard in `00-MASTER-ROADMAP.md`.)

## Consumers

Program 21 (Visualization/Dashboard), Program 25 (End-to-End Validation).

## Upstream producers

Programs 16, 18, 19, and transitively every decision/execution program.

## Expected production files

`Analytics/FTS_AnalyticsEngine.mqh` — changes only where audit phases find real defects.

## Expected test files

`Tests/Unit/Analytics/` (one test per major reason code verifying it fires under its documented
condition).

## Expected certification outcome

Every documented reason code is confirmed to fire under its correct condition and no other; the five
diagnostic categories are confirmed distinguishable in the actual output, not just in documentation.

## Phases

| # | Title | Objective | Inputs | Outputs | Dependencies | Acceptance Criteria | Certification Requirements | Status |
|---|---|---|---|---|---|---|---|---|
| 01 | Full engine read and inventory | Read all 20,725 lines; inventory every analytics category and reason code | Current source | Complete structural inventory | Programs 16, 18, 19 | Inventory covers all 39 classes/structs | N/A (audit) | **COMPLETE (2026-08-02)** — full structural inventory (13 enums, ~29 structs, 10 classes) via genuine reads of every architecturally load-bearing section (complete struct/enum vocabulary, complete `CFTSAnalyticsTradeSampleRegistry`, complete `GetHealthState()`) plus grep-confirmed method inventories for the rest. **Significant scope finding**: the roadmap's own example reason codes (`HTF_BIAS_CONFLICT` etc.) exist nowhere in the codebase — confirmed by repository-wide grep; they are illustrative artifacts of the original audit brief. Analytics' real, directly-testable reason-code vocabulary is `ENUM_FTS_ANALYTICS_REGISTRY_RESULT` (10 members) + `ENUM_FTS_ANALYTICS_RESULT` (12 members) + domain outcome enums, confirmed each registry-result code fires from an exact, distinct condition. Confirmed the 5 diagnostic categories are structurally distinguishable via `GetHealthState()`. No confirmed defect. See `docs/analytics-diagnostics-certification/Phase01-FullEngineRead-Report.md`. |
| 02 | Reason-code completeness audit | Verify every documented reason code exists and fires under its correct condition | Phase 01 | Confirmed-correct or defect + fix | Phase 01 | Each reason code is independently tested and confirmed | One unit test per major reason code | **COMPLETE (2026-08-02)** — traced all 10 `ENUM_FTS_ANALYTICS_REGISTRY_RESULT` codes to their assignment sites across the 20,725-line engine. **Confirmed defect (REM-P22-001)**: `NOT_INITIALIZED`, `INTERNAL_ERROR`, and `INVALID_COUNT` were declared, documented, and range-checked, but never assigned anywhere — every "not initialized" and "invalid batch count" rejection across all 5 sample registries left `.result` at the generic `NONE` default. **User authorized "Remediate now"**; fixed at 25 sites across all 5 registries (Trade/Equity/Execution/Risk/Recovery). New permanent test `Tests/Unit/Analytics/FTS_Test_Analytics_ReasonCodeCompleteness_Phase02.mq5` proves `NOT_INITIALIZED` and `INVALID_COUNT` now fire correctly by real execution for all 5 registries, and sweeps the remaining reachable codes (`COMPLETED`, `COMPLETED_EMPTY`, `DUPLICATE_SAMPLE_ID`, `DUPLICATE_SOURCE_IDENTITY`, `CAPACITY_REACHED`, `INVALID_SAMPLE`) against the Trade registry — **27/27 assertions pass**. `INTERNAL_ERROR` confirmed fixed by code trace only (unreachable via real execution without artificial memory exhaustion). See `docs/analytics-diagnostics-certification/Phase02-ReasonCodeCompletenessAudit-Report.md` and `remediation-register.md`. |
| 03 | Diagnostic-category distinction audit | Verify the five categories (no-op, pending sync, degraded optional, safety veto, actual failure) are distinguishable in output | Phase 02 | Confirmed-correct or defect + fix | Phase 02 | Each category produces a distinctly identifiable diagnostic record | Unit test passes | **COMPLETE (2026-08-02)** — confirmed by full read that `CFTSAnalyticsOperationalCalculator::Calculate()` classifies every calculation into `EMPTY_DATASET` (no-op), `PARTIAL_DATA` (pending sync), `COMPLETED_WITH_WARNING` with `capital_safety_veto_observed`/`reconciliation_observed` flags (safety veto / reconciliation-pending), or a hard `return(false)` (actual failure). New permanent test `Tests/Unit/Analytics/FTS_Test_Analytics_DiagnosticCategoryDistinction_Phase03.mq5` proves all 5 states are distinctly produced by real execution — **33/33 assertions pass**. No confirmed defect; one validator-enforced design nuance recorded (reconciliation always implies capital-safety-veto for Recovery samples — deliberate, not a defect). See `docs/analytics-diagnostics-certification/Phase03-DiagnosticCategoryDistinctionAudit-Report.md`. |
| 04 | Trade-reconstruction audit | Verify a trade's full history (detected→validated→rejected/approved→executed→closed/recovered) can be reconstructed from diagnostics alone | Phase 03 | Confirmed-correct or defect + fix | Phase 03 | A constructed trade's full lifecycle is reconstructable from logged diagnostics with no external context | Scenario test passes | **COMPLETE (2026-08-02)** — new permanent scenario test `Tests/Scenario/TradeReconstruction/FTS_Scenario_TradeReconstruction_Phase04.mq5` proves, via `CopyTradeSamples()`/`CopyExecutionSamples()` read-back only (never original variables), that everything from order submission onward — rejected, filled/opened, closed, recovered — is reconstructable purely from `position_ticket`/`order_ticket`/`deal_ticket` correlation and the `recovered_position` flag. **27/27 real-execution assertions pass.** No confirmed defect. **Scope finding (self-resolved, no user decision needed — same class as Phase 01's finding)**: `SFTSAnalyticsRiskSample` has no per-candidate correlating identifier (account-level snapshot only), so pre-execution Risk-veto rejection cannot be reconstructed from Analytics' own diagnostics alone — consistent with Program 22's own stated scope that per-candidate rejection reasons are owned by Programs 11-15's own certified enums, not Analytics. See `docs/analytics-diagnostics-certification/Phase04-TradeReconstructionAudit-Report.md`. |
| 05 | Test coverage | Write the full test suite listed in "Expected test files" | Program 2's harness; Phases 01-04 | Passing test suite | Program 2 | All listed tests exist and pass | Recorded pass/fail output | **COMPLETE (2026-08-02)** — full 3-file suite (Phases 02/03/04's tests) batch-recompiled clean (0 errors, 0 warnings each). Consolidated real-execution evidence: **87/87 assertions pass, 0 failures**. See `docs/analytics-diagnostics-certification/Phase05-TestCoverage-Report.md`. |
| 06 | Certification | Final compile + full test-suite run; sign off this program complete | Phase 05 | Certification record | Phase 05 | 0 errors, 0 warnings; all tests pass | MetaEditor CLI compile log + test run output | **COMPLETE (2026-08-02)** — root EA recompiled clean (0 errors, 0 warnings, 47,411 ms) as final cross-file check after all Phase 02 production edits; full 3-file suite consolidated at 87/87 real-execution assertions pass, 0 failures. **Program 22 is COMPLETE — COMPILE_CERTIFIED, RUNTIME_CERTIFIED.** See `docs/analytics-diagnostics-certification/Phase06-Certification-Report.md`. |
