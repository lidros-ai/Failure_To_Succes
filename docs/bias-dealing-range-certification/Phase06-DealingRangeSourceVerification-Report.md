# Program 10, Phase 06 — Dealing-Range Source Verification

**Status: COMPLETE (2026-07-25). No confirmed defect; no remediation register entry opened.**

## Objective

Per `PGM-10-bias-dealing-range.md`: "Verify Program 1's swing-protected-high/low sourcing and
live-bid reference-price decisions hold up across trending, ranging, and post-sweep conditions,"
accepted against "Dealing range remains structurally sound across all three tested market conditions,"
certification requirement "Scenario tests across three market-condition datasets."

Market Structure's own pivot-detection correctness remains explicitly out of this program's scope
(`PGM-10-bias-dealing-range.md`'s own "Out-of-scope responsibilities" — Program 5's domain). This
phase verifies MarketContext's own structural handling of three market-condition shapes and confirms
the "live-bid reference price" characterization precisely — it is not a re-audit of Market Structure's
pivot detection.

## 1. Reference-price source, confirmed by direct code trace

The roadmap's "live-bid reference price" is confirmed precisely:
`Integration/FTS_SystemIntegrationEngine.mqh:7727-7728`:

```
const double context_reference_price = SymbolInfoDouble(m_symbol, SYMBOL_BID);
```

This is the raw, real-time bid at the moment `Refresh()` is called — not a bar-close price, not a mid
or ask price. It is refreshed independently of the dealing range's own closed-bar anchor, meaning the
reference price can move continuously while the committed range itself stays fixed until explicitly
replaced.

## 2. Range-replacement behavior, confirmed by direct code trace

`BindCommittedDealingRange()` (MarketContext/FTS_MarketContextEngine.mqh ~1038-1041) unconditionally
overwrites `m_active_range` on every call — `replacing = m_active_range.valid` only controls which
event type is logged (`RANGE_UPDATED` vs. `RANGE_BOUND`), never whether the bind is permitted. A prior
range does not need to be explicitly invalidated before a new one replaces it, though
`InvalidateActiveRange()` exists for recording *why* a range stopped being trusted before a
replacement arrives (e.g., a sweep).

## 3. Real execution: three market-condition scenarios

Built `Tests/Unit/MarketContext/FTS_Test_MarketContext_DealingRangeSourceVerification_Phase06.mq5`.
**41/41 assertions pass, first run.** Archived at
`docs/bias-dealing-range-certification/evidence/Phase06_DealingRangeSourceVerification_TestRun_Results.csv`.

**Scenario 1 — Trending**: a committed range (1.08000–1.08500) with a price sequence simulating a
sustained impulsive move through and beyond the range (discount → equilibrium → premium → range-high
boundary → above-range → further above-range). All 6 locations classified correctly; the range itself
remained unchanged throughout (same `range_id`); `Statistics().location_changes` incremented by exactly
the hand-predicted 4 (not 6 — the two premium calls and the two above-range calls each count as one
transition, not two). Confirms the dealing range does not become "stuck" or invalid as price trends
decisively past the prior swing high.

**Scenario 2 — Ranging**: the same committed range, with a choppy price sequence oscillating
discount→premium→discount→premium→discount without ever leaving the range. All 5 locations classified
correctly; the range remained unchanged (same `range_id`); location-change count incremented by exactly
5 (every consecutive pair differs). Confirms repeated back-and-forth reclassification is handled
soundly with no duplicate/missed events and no drift in the underlying range.

**Scenario 3 — Post-sweep**: price first sweeps below the committed range (1.07900, correctly
classified `BELOW_RANGE`); the range is explicitly invalidated
(`InvalidateActiveRange("Swept below prior swing low.")`); a fresh range anchored to the sweep point
(new low 1.07900, same high 1.08500) is bound, confirmed structurally sound
(`equilibrium=1.08200`, `discount_upper=1.08185`, `premium_lower=1.08215`, matching hand computation
exactly); the new range's `range_id` differs from the pre-sweep range's; a subsequent refresh at 1.08000
correctly classifies as `DISCOUNT` under the *new* range. Confirms the engine correctly transitions
between two independently-valid committed ranges with no cross-contamination.

## 4. Conclusion

**No confirmed defect.** The "live-bid reference price" characterization is confirmed precise
(`SYMBOL_BID`, real-time, decoupled from the range's own closed-bar anchor). The dealing-range
replacement mechanism (unconditional overwrite, event-type-only distinction between bind and update)
is confirmed structurally sound across all three named market conditions: it does not become invalid
or "stuck" as a trend extends past the range, correctly handles repeated oscillation within a ranging
market, and correctly transitions between two independently-committed ranges around a sweep event,
with the new range's math independently correct in every case.

---

## Artifacts produced

- This report.
- `Tests/Unit/MarketContext/FTS_Test_MarketContext_DealingRangeSourceVerification_Phase06.mq5` (new
  permanent test file, 41 assertions).
- `docs/bias-dealing-range-certification/evidence/Phase06_DealingRangeSourceVerification_TestRun_Results.csv`.
- `docs/institutional-roadmap/programs/PGM-10-bias-dealing-range.md` and
  `docs/institutional-roadmap/00-MASTER-ROADMAP.md` updated.

## Next step

Phase 07 (conflicting-bias scenario audit — `ConflictingH4H1Bias`).
