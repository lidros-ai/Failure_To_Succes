# Program 13, Phase 03 — Exposure/Loss-Limit Audit Report

**Status: COMPLETE (2026-07-24). Certification result: PASSED with one open carried-forward defect
(REM-P13-002, remediation explicitly deferred by user decision) — all limit-enforcement logic itself
is confirmed correct.**

## Scope

Per PGM-13's phase table: "Verify all documented exposure and loss limits are enforced." Acceptance
criterion: "Each limit is independently tested and confirmed to veto correctly," evidenced by one unit
test per limit. Scope was interpreted (by elimination against the other six phases' own titles) to
cover all three "hard veto" validator classes sitting between Position Sizing (Phase 02) and
Prohibited-Pattern/Duplicate-Approval (Phases 04-05): `CFTSRiskLossLimitValidator`,
`CFTSRiskExposureValidator`, and `CFTSRiskMarginValidator`. This phase also formally resolves Phase
01's two carried-forward architecture concerns (Discovery Items #1 and #2).

## 1. Discovery Item #2 resolved: persistence-restoration wiring confirmed absent

Repository-wide grep for `SetDailyAccountBaselines`, `SetAccountPeakState`, `SetDailyBaselines`,
`SetPeakState` across every `.mqh` and `.mq5` file in the project: **zero callers found anywhere
outside `Risk/FTS_RiskManagementEngine.mqh` itself** (which only declares them and wires the
coordinator's own pass-through wrappers). Confirmed: no Program, adapter, or coordinator in the
current codebase restores persisted peak/daily-baseline state. **Disposition: confirmed absent, no
defect classification change needed — this compounds REM-P13-002 (see below) rather than being a
separate open item.**

## 2. Discovery Item #1 reclassified to CONFIRMED DEFECT — REM-P13-002

Full re-read of `CFTSRiskAccountStateProvider` confirms: `Initialize()` and every trading-day
rollover inside `Capture()` unconditionally reset `m_peak_balance`/`m_peak_equity` to the account's
*current* values, discarding any prior peak. `drawdown_percent` is therefore always measured against
a **daily-reset** peak, never the account's true all-time high — meaning `maximum_drawdown_percent`
(default 10.00%) can never fire in response to a sustained, gradual multi-day decline, only a single
day's own peak-to-trough movement. This does not match the conventional institutional meaning implied
by the field's name and default value. See `remediation-register.md` (REM-P13-002) for the complete
evidentiary trace. **Per explicit user decision, remediation is deferred** — this is documented and
carried forward, not fixed in this session.

## 3. Limit-by-limit audit and test results

All ten limits below were tested in isolation (hand-fed `SFTSRiskAccountState`/
`SFTSRiskExposureState`/`SFTSRiskPositionSize` fixtures, matching the "engine-isolated fixture"
pattern established in Phase 02), one pass scenario and one fail scenario each, with the fail
scenario also asserting the correct `ENUM_FTS_RISK_REJECTION_REASON` and hard-veto flag where
applicable:

| # | Limit | Validator | Config field (default) | Result |
|---|---|---|---|---|
| 1 | Daily loss | `CFTSRiskLossLimitValidator` | `maximum_daily_loss_percent` (3.00%) | Correct — vetoes at/above threshold, `FTS_RISK_REJECTION_DAILY_LOSS_LIMIT`, hard veto |
| 2 | Drawdown (as currently computed) | `CFTSRiskLossLimitValidator` | `maximum_drawdown_percent` (10.00%) | Correct — vetoes at/above threshold, `FTS_RISK_REJECTION_DRAWDOWN_LIMIT`, hard veto (see §2 for the upstream peak-computation defect) |
| 3 | Max open positions | `CFTSRiskExposureValidator` | `maximum_open_positions` (5) | Correct — `FTS_RISK_REJECTION_MAX_POSITIONS` |
| 4 | Max symbol positions | `CFTSRiskExposureValidator` | `maximum_symbol_positions` (1) | Correct — `FTS_RISK_REJECTION_MAX_SYMBOL_POSITIONS` |
| 5 | Max correlated positions | `CFTSRiskExposureValidator` | `maximum_correlated_positions` (2) | Correct — `FTS_RISK_REJECTION_MAX_CORRELATED_POSITIONS` |
| 6 | Portfolio risk % | `CFTSRiskExposureValidator` | `maximum_portfolio_risk_percent` (5.00%) | Correct — `FTS_RISK_REJECTION_PORTFOLIO_RISK_LIMIT` |
| 7 | Symbol risk % | `CFTSRiskExposureValidator` | `maximum_symbol_risk_percent` (2.00%) | Correct — `FTS_RISK_REJECTION_SYMBOL_RISK_LIMIT` |
| 8 | Insufficient margin | `CFTSRiskMarginValidator` | (unconditional, not config-gated) | Correct — `FTS_RISK_REJECTION_INSUFFICIENT_MARGIN`, hard veto |
| 9 | Free margin level | `CFTSRiskMarginValidator` | `minimum_free_margin_percent` (150.00%) | Correct — `FTS_RISK_REJECTION_FREE_MARGIN_LOW` |
| 10 | Margin usage | `CFTSRiskMarginValidator` | `maximum_margin_usage_percent` (35.00%) | Correct — `FTS_RISK_REJECTION_MARGIN_USAGE_HIGH` |

Margin scenarios (#8-10) use a real live candidate on EURUSD and real `OrderCalcMargin()` calls
(never mocked), following Phase 02's methodology — the real broker-calculated required margin is
obtained first, then account-state fixtures are constructed relative to that real value to engineer
each pass/fail condition precisely (e.g., "free margin exactly half of the real required margin" for
the insufficient-margin fail case).

**Result: 31/31 assertions pass on real execution.** Archived at
`docs/risk-management-certification/evidence/Phase03_ExposureLossLimit_TestRun_Results.csv`.

## 4. Two harness issues found and fixed during test construction (not production defects)

1. **Test-fixture construction bug** (mine, not FTS code): the first attempt at the "portfolio risk
   passes below its own limit" scenario used a single proposed risk amount that satisfied the 5%
   portfolio limit but not the stricter 2% symbol limit (both checks read the *same* proposed
   `position_size.monetary_risk`). Fixed by giving the fixture existing portfolio-only exposure (not
   shared with the symbol-specific exposure) so the portfolio check's own pass path could be isolated
   from the symbol check.
2. **Startup-script/server-connection race** (test-harness timing, not FTS code): direct
   `OrderCalcMargin()` calls consistently failed with error 4758 (`ERR_TRADE_CALC_FAILED`) because the
   terminal's startup script fires before the trade-server connection finishes establishing —
   confirmed via a dedicated diagnostic (`Tests/Unit/Risk/FTS_Diag_MarginCalc.mq5`, retained as
   evidence), which showed `TERMINAL_CONNECTED=false` at the moment of the failing call, while
   `OrderCalcProfit()`/tick reads succeeded because they use locally cached data. Fixed by adding a
   bounded wait for `TERMINAL_CONNECTED` at the start of the test (matching the project's established
   "harness timing issues get diagnosed and fixed, not silently retried" precedent from Phase 16).

## 5. Findings summary

| # | Classification | Finding |
|---|---|---|
| 1 | **Confirmed defect, OPEN (REM-P13-002)** | `maximum_drawdown_percent` only measures the current trading day's own peak-to-trough movement, never true all-time drawdown, because `CFTSRiskAccountStateProvider` resets its tracked peak on every day-rollover and on every `Initialize()`. Remediation explicitly deferred by user decision. |
| 2 | **Resolved, confirmed absent** | Discovery Item #2 — no caller anywhere restores persisted peak/daily-baseline state; compounds REM-P13-002 (a restart during a real drawdown also erases it). |
| 3 | **Correct by Direct Evidence** | All 10 exposure/loss-limit/margin veto checks fire at the documented threshold with the documented rejection reason — 31/31 real assertions. |

## 6. What remains untested (honest limitation)

- REM-P13-002's exact behavior (peak resetting across a real multi-day decline) is confirmed by
  direct code trace, not independent runtime reproduction across multiple real days — infeasible
  within a single script execution against a live account, honestly recorded as such.
- `CFTSRiskExposureProvider`'s own live `PositionsTotal()` scan (the upstream source of the exposure
  state this phase fed by hand) was not re-exercised here; it was already read in Phase 01 and is not
  this phase's scope (this phase isolates and tests the *validator's* threshold logic, not the
  *provider's* live-position aggregation).
- Margin scenarios were tested on EURUSD only; other symbols' margin calculation modes (e.g.,
  CFD/futures-style contracts, if the account ever trades them) were not separately verified.

---

## Artifacts produced

- This report.
- `remediation-register.md` updated (REM-P13-002 opened, OPEN status; Discovery Item #2 resolved).
- `evidence/Phase03_ExposureLossLimit_TestRun_Results.csv`.
- `Tests/Unit/Risk/FTS_Test_Risk_ExposureLossLimit_Phase03.mq5` (new permanent regression test, 31/31 passing).
- `Tests/Unit/Risk/FTS_Diag_MarginCalc.mq5` (retained diagnostic evidence for the connection-timing finding).
- No production code modified this phase (REM-P13-002's fix was explicitly deferred).

## Next step

Per the standing methodology, Phase 04 (prohibited-pattern audit — anti-martingale/grid/escalation)
awaits explicit approval before starting. REM-P13-002 remains open and must be carried forward into
every subsequent phase/report until formally resolved.
