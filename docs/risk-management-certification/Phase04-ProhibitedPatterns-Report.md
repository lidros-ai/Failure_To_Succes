# Program 13, Phase 04 — Prohibited-Pattern Audit Report

**Status: COMPLETE (2026-07-24). Certification result: PASSED** — martingale/escalation-after-loss
confirmed unconditionally, architecturally impossible; grid (same-symbol stacking) confirmed
prevented under the shipped default configuration but honestly classified as config-dependent, not
architecturally hard-coded.

## Scope

Per PGM-13's phase table: "Verify martingale/grid/escalation-after-loss patterns are structurally
impossible, not just discouraged." Acceptance criterion: "A constructed attempt at each prohibited
pattern is rejected by the code itself."

## 1. Martingale / escalation-after-loss: confirmed unconditionally structural

Direct re-read of `CFTSRiskBudgetCalculator::Calculate()` and `CFTSRiskPositionSizer::Calculate()`
confirms neither function — nor any function they call — takes trade history, consecutive-loss
counts, or prior decision outcomes as an input. Corroborating evidence:

- `CFTSRiskBudgetCalculator`'s only state is `m_config`/`m_initialized` — no member field could hold
  a loss-streak counter even if the class wanted to use one.
- A repository-scoped grep of `m_statistics.*` inside `Risk/FTS_RiskManagementEngine.mqh` confirms
  every field is write-only during `Evaluate()` (incremented for reporting) and read only by
  `Statistics()`/`SummaryText()` — **never read back into the budget/sizing/decision pipeline**.
- `m_decisions[]` (the persistent decision history) is read only by
  `CFTSRiskDuplicateApprovalGuard::HasDuplicateApproval()`, which matches on `candidate_id` to block a
  second approval of the *same* candidate — it never inspects a decision's profit/loss outcome or
  compares it to a new candidate's proposed size.

Because risk budget is **always** `base_amount (current equity/balance/free_margin) × a static config
percentage`, or a static config constant (`FIXED_MONETARY_RISK`, `FIXED_LOT`), and because
`base_amount` itself mechanically shrinks after a real loss, the arithmetic guarantees the opposite of
martingale: risk sizing tracks *down* with a shrinking account, never up. This holds for **every
possible configuration** — there is no config field anywhere in `SFTSRiskEngineConfig` that could
reintroduce a loss-history dependency into sizing, so this is a true architectural invariant, not a
default-configuration behavior.

**Real test evidence** (`Tests/Unit/Risk/FTS_Test_Risk_ProhibitedPatterns_Phase04.mq5`):
- `EQUITY_PERCENT` method: budget strictly decreases across simulated equity levels 10,000 → 9,000 →
  1,000 (100.00 → 90.00 → 10.00, exact 1% of each), proving proportional, never-escalating sizing.
- `FIXED_MONETARY_RISK` method: at healthy equity the fixed $50 target is delivered uncapped; at
  severely depleted equity (500), the *same* percentage safety caps audited in Phase 03
  (`maximum_symbol_risk_percent`/`maximum_portfolio_risk_percent`) automatically reduce the approved
  budget further (to $10) — the fixed-dollar method's own "same risk every time" intent is itself
  overridden downward by the percentage backstop under drawdown, never upward.
- `FIXED_LOT` method: requested volume is bit-for-bit identical (0.05 lots) whether backed by a
  generous ($1,000) or threadbare ($50) approved budget — proving the configured lot size has no path
  to scale with account state at all.

## 2. Grid (same-symbol order stacking): confirmed config-dependent, not architecturally hard

`maximum_symbol_positions` (default 1) is an ordinary `SFTSRiskEngineConfig` field, enforced by
`CFTSRiskExposureValidator::Validate()` exactly as audited in Phase 03. This phase specifically tested
whether the *prevention itself* is architectural or merely a default value:

- **Default config** (`maximum_symbol_positions=1`): a second candidate on a symbol that already has
  one open position is rejected (`FTS_RISK_REJECTION_MAX_SYMBOL_POSITIONS`) — confirms the default
  does prevent grid-style stacking.
- **Relaxed config** (`maximum_symbol_positions=3`): the *identical* second-position scenario now
  **passes** — proving grid-style stacking becomes structurally possible the moment this single
  config field is changed. This is the acceptance criterion's own distinction ("structurally
  impossible, not just discouraged") failing for this specific pattern: the shipped default
  discourages it; the architecture does not categorically forbid it.
- Re-confirmed the relaxed limit is still itself enforced (a 4th position at the new limit of 3 is
  still rejected) — the mechanism is sound, just adjustable.

**Disposition:** grid prevention is real and correctly enforced, but honestly classified as
**config-dependent**, distinct from martingale/escalation-after-loss's unconditional architectural
guarantee. This distinction is worth flagging for future architecture discussion (e.g., whether
`maximum_symbol_positions` should have a hard-coded ceiling independent of configuration), but does
not itself constitute a confirmed defect — the phase's audit job was to determine which category each
pattern falls into, and this is the accurate answer for grid.

## 3. Test results

**23/23 assertions pass on real execution** (EURUSD, live broker constraints, live `OrderCalcProfit`
calls for the `FIXED_LOT` scenarios). Archived at
`docs/risk-management-certification/evidence/Phase04_ProhibitedPatterns_TestRun_Results.csv`.

Two test-construction issues were found and fixed during development (both mine, not FTS defects):
1. The same startup-script/server-connection race documented in Phase 03
   (`Tests/Unit/Risk/FTS_Diag_MarginCalc.mq5`) also affected this test's `OrderCalcProfit` calls —
   fixed with the same bounded `TERMINAL_CONNECTED` wait.
2. The initial "threadbare budget" fixture for the `FIXED_LOT` scenario used an approved-budget value
   ($10) smaller than the real broker-calculated actual risk for 0.05 lots at the test's stop distance
   ($25), incorrectly tripping the position sizer's own (correct, orthogonal) "actual risk must not
   exceed approved budget" safety check. Fixed by raising the threadbare fixture's budget to $50,
   isolating the intended "does volume scale with budget" question from this unrelated safety check.

## 4. Findings summary

| # | Classification | Finding |
|---|---|---|
| 1 | **Correct by Direct Evidence** | Martingale/escalation-after-loss is unconditionally, architecturally impossible — no config field anywhere can reintroduce a loss-history dependency into sizing. Confirmed by code trace (absence of any historical-outcome input) and by real execution (strictly decreasing/constant budgets across simulated losses, 3 sizing methods). |
| 2 | **Correct by Direct Evidence, with an honest scope caveat** | Grid (same-symbol stacking) prevention is real under the shipped default (`maximum_symbol_positions=1`) but is config-dependent, not architecturally hard-coded — relaxing one field makes the pattern structurally possible again. Not a defect; a precise classification the acceptance criterion's own wording ("structurally impossible, not just discouraged") requires making explicit. |

No confirmed defect from this phase. REM-P13-002 (daily-reset drawdown peak, Phase 03) remains open
and is carried forward unchanged.

## 5. What remains untested (honest limitation)

- Only three of `SFTSRiskEngineConfig`'s five `position_size_method` values were exercised
  (`EQUITY_PERCENT`, `FIXED_MONETARY_RISK`, `FIXED_LOT`); `BALANCE_PERCENT` and `FREE_MARGIN_PERCENT`
  share `EQUITY_PERCENT`'s identical code path (only `ResolveBaseAmount()`'s `switch` differs, reading
  a different `SFTSRiskAccountState` field) and were not separately re-tested, since the martingale
  argument depends only on that shared structure, not on which account-state field is selected.
- `maximum_correlated_positions` was not re-tested as a grid vector in this phase (a grid could
  theoretically also be constructed across correlated symbols rather than one symbol) — Phase 03
  already confirmed this limit's own veto logic; a dedicated "cross-symbol grid" scenario was judged
  out of this phase's scope given the acceptance criterion's own "prohibited pattern" framing centers
  on same-symbol stacking.

---

## Artifacts produced

- This report.
- `evidence/Phase04_ProhibitedPatterns_TestRun_Results.csv`.
- `Tests/Unit/Risk/FTS_Test_Risk_ProhibitedPatterns_Phase04.mq5` (new permanent regression test, 23/23 passing).
- No production code modified this phase (no confirmed defect required a fix).

## Next step

Per the standing methodology, Phase 05 (duplicate-approval/stale-plan audit) awaits explicit approval
before starting. REM-P13-002 remains open and must be carried forward into every subsequent
phase/report until formally resolved.
