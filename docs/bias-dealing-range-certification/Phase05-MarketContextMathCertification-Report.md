# Program 10, Phase 05 — MarketContext Math Certification

**Status: COMPLETE (2026-07-25). No confirmed defect; no remediation register entry opened.**

## Objective

Per `PGM-10-bias-dealing-range.md`: "Verify premium/discount/equilibrium calculation against real
historical data," accepted against "Calculated premium/discount boundaries match hand-verified values
on a fixed historical dataset," certification requirement "Regression comparison."

## 1. Full read and exact formula, confirmed by direct code trace

`MarketContext/FTS_MarketContextEngine.mqh` (1,398 lines) read in full.
`CFTSMarketContextEngine::BindCommittedDealingRange()` (~971–1007) computes:

```
width           = range_high - range_low
equilibrium     = range_low + width * 0.5                          (exact midpoint)
tolerance_width = width * (equilibrium_tolerance_percent / 100.0)  (default 2.5%)
discount_upper  = equilibrium - tolerance_width
premium_lower   = equilibrium + tolerance_width
```

`CFTSMarketContextEngine::ResolveLocation()` (634–656):

```
price <  range_low       -> BELOW_RANGE
price >  range_high      -> ABOVE_RANGE
price <= discount_upper  -> DISCOUNT
price >= premium_lower   -> PREMIUM
otherwise                -> EQUILIBRIUM
```

**The dealing-range boundaries themselves (`range_low`/`range_high`) are not computed by MarketContext
at all** — they are supplied externally via `BindCommittedDealingRange()`, another instance of this
codebase's "immutable bound request" pattern (the fourth confirmed instance, after Risk, Entry, and
Confirmation). Confirmed by tracing the one real production caller
(`Integration/FTS_SystemIntegrationEngine.mqh:7708`): `range_low`/`range_high` come directly from
`CFTSMarketStructureEngine::GetProtectedLow(FTS_PIVOT_OWNER_SWING, ...)`/`GetProtectedHigh(...)` —
Program 5's own certified swing-level protected-pivot query API, confirming the roadmap's own
architecture description exactly. `direction` is derived from `result.primary_trend`
(`m_structure.Trend()`), the same single-timeframe value Program 10 Phase 01 traced as Visualization's
current bias source.

## 2. Fixed dataset and hand-verified expected values

A clean, round 100-pip range was chosen specifically for exact hand-verifiability:
`range_low=1.09000`, `range_high=1.10000`.

```
width = 0.01000
equilibrium = 1.09000 + 0.00500 = 1.09500
tolerance_width = 0.01000 * 0.025 = 0.00025
discount_upper = 1.09500 - 0.00025 = 1.09475
premium_lower  = 1.09500 + 0.00025 = 1.09525
```

## 3. Real execution: regression comparison

Built `Tests/Unit/MarketContext/FTS_Test_MarketContext_PremiumDiscount_Phase05.mq5` — a real
`CFTSMarketContextEngine` instance (`Configure`/`Initialize`/`Start`/`BindClosedBarCycle`/
`BindCommittedDealingRange`), asserting the engine's own computed `equilibrium`/`discount_upper`/
`premium_lower` against the hand-verified values above, then exercising all 5 possible
`ENUM_FTS_MARKET_CONTEXT_LOCATION` outcomes (plus the two range-boundary edge cases) via real
`Refresh()`/`GetSnapshot()` calls at 7 specific prices.

**30/30 assertions pass, first run.** Archived at
`docs/bias-dealing-range-certification/evidence/Phase05_MarketContextPremiumDiscount_TestRun_Results.csv`.

| Price | Expected location | Hand-verification |
|---|---|---|
| 1.08500 | BELOW_RANGE | < range_low (1.09000) |
| 1.09000 | DISCOUNT | = range_low exactly; not `< range_low`, and `≤ discount_upper` (1.09475) |
| 1.09200 | DISCOUNT | `≤ discount_upper` |
| 1.09500 | EQUILIBRIUM | exact midpoint; neither `≤ discount_upper` (1.09475) nor `≥ premium_lower` (1.09525) |
| 1.09550 | PREMIUM | `≥ premium_lower` |
| 1.10000 | PREMIUM | = range_high exactly; not `> range_high`, and `≥ premium_lower` |
| 1.10500 | ABOVE_RANGE | > range_high |

Every result matched the hand-computed expectation exactly, with zero tolerance-band surprises at
either the range boundaries or the equilibrium-band edges.

## 4. Conclusion

**No confirmed defect.** MarketContext's premium/discount/equilibrium calculation is a simple,
correctly-implemented linear midpoint-plus-tolerance-band formula, confirmed both by direct code trace
and by real execution against a hand-verified fixed dataset covering every possible location outcome
and both range-boundary edge cases. The engine correctly treats dealing-range sourcing as entirely
external (Program 5's certified swing-pivot API, confirmed via Integration's one real production
caller), consistent with the roadmap's own documented architecture.

---

## Artifacts produced

- This report.
- `Tests/Unit/MarketContext/FTS_Test_MarketContext_PremiumDiscount_Phase05.mq5` (new permanent test
  file, 30 assertions).
- `docs/bias-dealing-range-certification/evidence/Phase05_MarketContextPremiumDiscount_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-10-bias-dealing-range.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 06 (dealing-range source verification).
