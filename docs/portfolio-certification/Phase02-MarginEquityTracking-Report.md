# Program 18, Phase 02 — Margin/Equity Tracking Audit

**Status: COMPLETE (2026-08-01). New permanent unit test,
`Tests/Unit/Portfolio/FTS_Test_Portfolio_AccountEngine_Phase02.mq5` (26 assertions), proves
`CFTSPortfolioAccountEngine`'s captured balance/equity/margin/free-margin values match values fetched
independently, in the test itself, from the same live MT5 account APIs — not merely self-consistency
against the engine's own cache. 26/26 pass on real execution, first run. No confirmed defect.**

## Objective

Per `PGM-18-portfolio.md` Phase 02: verify margin/equity/free-margin calculations are correct. Acceptance
criterion: "Calculated values match broker-reported values on a live/demo account snapshot." Certification
requirement: "Unit test with real account data."

## 1. Test design

Four parts, against the real, unmodified `CFTSPortfolioAccountEngine` class:

- **Part A (real broker data)** — `RefreshFromBroker()` is called against the actual connected terminal
  account; immediately afterward, the test independently calls `AccountInfoDouble(ACCOUNT_BALANCE)`,
  `ACCOUNT_EQUITY`, `ACCOUNT_MARGIN`, and `ACCOUNT_MARGIN_FREE` itself (not reading them back through the
  engine) and asserts the engine's captured `SFTSPortfolioAccountState` fields match these independently-
  fetched values. `margin_usage_percent` is independently recomputed as `margin/equity*100` from the same
  independently-fetched broker values and compared against the engine's own `SFTSPortfolioMarginState`.
  This is the genuine "matches broker-reported values" proof the acceptance criterion requires. The first
  refresh after `Initialize()` is also confirmed to set `peak_balance`/`peak_equity` equal to the current
  reading and both drawdown percentages to exactly zero (no prior history exists to draw down from).
- **Part B (deterministic formulas)** — since a demo account may have zero live margin, exact formula
  verification uses `RefreshInjected()` with hand-picked values (`equity=9500`, `margin=1000`,
  `free_margin=8500`): `margin_usage_percent` proven equal to `1000/9500*100 = 10.526315...%` and
  `free_margin_percent` equal to `8500/9500*100 = 89.473684...%`, both to 4-decimal tolerance.
- **Part C (peak tracking and drawdown across a rising-then-falling sequence)** — three sequential
  injected refreshes (equity 10000 → 10500 → 9450) prove: the peak rises to a new high, drawdown is zero
  at a new high, the peak does **not** fall when equity later drops, and `equity_drawdown_percent` is
  computed from the **historical peak** (10500) rather than the immediately-prior reading —
  `(10500-9450)/10500*100 = 10.0%` exactly, not `(10000-9450)/10000*100`.
- **Part D (margin/free-margin breach detection)** — margin usage exactly at the 35% default boundary is
  confirmed NOT breached (breach requires strictly exceeding the limit plus epsilon); margin usage at 40%
  is confirmed breached and confirmed to trigger `capital_safety_veto`; a free-margin level of 120% (below
  the 150% default minimum) with margin in use is confirmed breached; and critically, a free-margin level
  of 0% with **zero margin in use** is confirmed **not** breached — proving the engine correctly guards
  against evaluating a meaningless margin-level reading when no margin is actually outstanding
  (`account_input.margin > FTS_PORTFOLIO_NUMERIC_EPSILON` gate confirmed by direct read in Phase 01).

## 2. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`: 0 errors, 0 warnings, first attempt — no
corrections needed. Staged to `MQL5/Scripts/Failure_To_Success/`; the user manually attached the compiled
script to a chart (the automated `terminal64.exe /config` launch again failed to trigger). Result, polled
from `MQL5/Files/FTS_TestResults.csv`: **26/26 assertions pass, 0 failures, first run.** Evidence archived
at `docs/portfolio-certification/evidence/Phase02_AccountEngine_TestRun_Results.csv`.

## 3. Relationship to Discovery Item 3 (Phase 01)

This phase confirms the peak-tracking and drawdown-percentage *formulas* are exactly correct within a
single running session (Part C). It does not resolve whether the complete absence of cross-restart
persistence for that peak (Phase 01, Discovery Item 3) is an acceptable design choice or a gap — that
determination is deferred to Phase 04 (drawdown veto audit), which is the phase this program's own roadmap
assigns to drawdown-threshold behavior specifically.

## 4. Conclusion

No confirmed defect. `CFTSPortfolioAccountEngine`'s margin-usage, free-margin-percent, peak-tracking, and
drawdown-percentage calculations all match hand-verified formulas exactly, and its broker-value capture
matches independently-fetched live account data exactly.

## Next step

Phase 03: exposure/concentration limit audit — verify aggregate exposure and concentration limits trigger
correctly, with one unit test per limit, against `CFTSPortfolioExposureEngine` and
`CFTSPortfolioLimitCoordinator`.
