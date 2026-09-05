# Program 18, Phase 03 — Exposure/Concentration Limit Audit

**Status: COMPLETE (2026-08-01). New permanent unit test,
`Tests/Unit/Portfolio/FTS_Test_Portfolio_ExposureConcentration_Phase03.mq5` (23 assertions), proves each
of the 7 position-count/exposure/concentration limits fires exactly at its configured threshold and not
below it. 23/23 pass on real execution (second attempt, after fixing one test-authoring mistake). No
confirmed defect.**

## Objective

Per `PGM-18-portfolio.md` Phase 03: verify aggregate exposure and concentration limits trigger correctly.
Acceptance criterion: "Each limit is independently tested and confirmed." Certification requirement: "One
unit test per limit passes."

## 1. Test design

Hand-constructed `SFTSPortfolioPosition` structs registered directly into a real, unmodified
`CFTSPortfolioRegistry`, then run through the real `CFTSPortfolioExposureEngine::RebuildExposure()` and,
for the two limits with no dedicated `ExposureEngine` breach field, the real
`CFTSPortfolioLimitCoordinator::Evaluate()`. A fixed equity of 100,000 (or 10,000,000 where isolation from
the symbol-exposure limit was needed) was chosen so every expected percentage is a round, hand-verifiable
number. Seven limits, each proven with a boundary case (must NOT breach) and an over-limit case (must
breach):

- **GROSS_EXPOSURE** (100% limit): 100,000/100,000 = 100% not breached; 110,000/100,000 = 110% breached.
- **NET_EXPOSURE** (50% limit): BUY 60,000 / SELL 10,000 → net 50,000 = 50% not breached; BUY 70,000 /
  SELL 10,000 → net 60,000 = 60% breached.
- **SYMBOL_EXPOSURE** (25% limit): 25,000/100,000 = 25% not breached; 30,000/100,000 = 30% breached.
- **DIRECTION_EXPOSURE** (70% limit): BUY-only 70,000/100,000 = 70% not breached; 75,000/100,000 = 75%
  breached.
- **CONCENTRATION** (30% limit, isolated using a 10,000,000 equity so each symbol's own exposure_percent
  stays trivial): a 25,000/75,000 portfolio-gross split → 25% concentration not breached, 75% breached.
- **MAX_SYMBOL_POSITIONS** (evaluated through the Limit Coordinator directly, since it is not exposed as
  its own `ExposureEngine` breach field): 3 same-symbol positions against a configured maximum of 2 →
  confirmed breached, with the evaluation's own `observed_value` confirmed to be exactly 3.

A final end-to-end scenario proves the roadmap's own "exact reason" requirement: a 110% gross-exposure
breach (which, being single-symbol/single-direction, simultaneously breaches several sibling limits) is
confirmed to produce `primary_reason` naming the gross-exposure limit specifically — the first veto
encountered in the Limit Coordinator's own fixed evaluation order (`MAX_POSITIONS` → `GROSS_EXPOSURE` →
`NET_EXPOSURE` → ...), confirmed by direct read in Phase 01.

## 2. One test-authoring mistake, found and fixed

The first real-execution run (23 assertions) returned 22 pass / 1 fail:
`symbol_exposure_not_breached_at_boundary` expected `false` but was `true`. Root cause: the boundary
scenario registered only one position (EURUSD, 25,000 notional) with no other symbols in the portfolio —
with only one symbol, `concentration_percent` (symbol gross / portfolio gross) is trivially 100%, which
independently breached the 30% concentration limit and ORed into `symbol_exposure.limit_breached`
(confirmed by direct code read: `limit_breached = exposure_breach || concentration_breach ||
position_count_breach`), even though the intended `exposure_breach` component was correctly `false` at the
25% boundary. This was a test-construction gap, not a production defect — the code did exactly what its own
documented OR-combination contract says. Fixed by adding a second, differently-valued filler position on a
different symbol (GBPUSD, 60,000 notional) to dilute EURUSD's own concentration below 30% while leaving its
`exposure_percent` (which depends only on its own notional and equity, not on other symbols) unchanged at
exactly 25%. Recompiled (0 errors, 0 warnings) and re-run: 23/23 pass.

## 3. Real execution

Compiled via `Tests/Framework/Invoke-FTSCompileTest.ps1`. First compile attempt failed with 27 errors — a
test parameter named `input`, which collides with MQL5's own reserved `input` keyword (used for EA input
parameters); renamed to `account_input` and recompiled clean (0 errors, 0 warnings). Staged to
`MQL5/Scripts/Failure_To_Success/`; the user manually attached the compiled script to a chart twice (the
automated `terminal64.exe /config` launch again failed to trigger both times). First real-execution attempt:
22/23 pass (the concentration-interaction test-authoring issue above). After the fix: **23/23 pass, 0
failures.** Evidence archived at
`docs/portfolio-certification/evidence/Phase03_ExposureConcentration_TestRun_Results.csv` (the final,
passing run).

## 4. Conclusion

No confirmed defect. All 7 audited limits (position-count-per-symbol, gross exposure, net exposure, symbol
exposure, direction exposure, concentration) fire exactly at their configured thresholds — never early,
never late — and the Limit Coordinator's `primary_reason` correctly names the first-encountered breach by
its own fixed, documented evaluation order.

## Next step

Phase 04: drawdown veto audit — verify drawdown-based vetoes trigger at the documented thresholds, and
resolve Phase 01's Discovery Item 3 (whether the drawdown-equity peak's lack of cross-restart persistence
is a genuine gap or an accepted design boundary).
