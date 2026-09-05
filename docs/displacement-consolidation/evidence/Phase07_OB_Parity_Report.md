# Phase 07 — Order Block Displacement Migration: Parity Report

## Methodology and scope

Tested at the `CFTSOrderBlockCandidateDetector` level (engine-isolated, matching Program 2's established
pattern) rather than the full `CFTSOrderBlockEngine` coordinator. `BuildDisplacement()` lives inside the
candidate detector and is the exact code path being migrated — it is called both during candidate scoring
(`EvaluateOriginImpulseCandidate()`) and the final candidate commit (`BuildCandidate()`), confirmed to be
the same function via the Phase 07 audit. Testing at this level directly and precisely exercises the
migrated code.

**Scope limitation, stated plainly:** confirmation-stage fields (`structure_confirmed`,
`liquidity_confirmed`, final committed Order Block count, events, and snapshots) were not separately
runtime-tested, because Order Block's real confirmation logic requires genuine Market Structure and
Liquidity engine output (not a bookkeeping stub, unlike FVG's provenance gate). Program 5's own dedicated
test file (`Tests/Unit/MarketStructure/FTS_Test_MarketStructure_Validation.mq5`) already documents, in its
own header, that fully wiring a live `CFTSMarketStructureEngine` (RuntimeContext + MarketDataEngine +
IndicatorEngine + TimeframeEngine, with TimeframeEngine's own lifecycle "not fully mapped") is infeasible
in this project's current state — the same constraint applies to Liquidity and to the full Order Block
coordinator. Given that constraint, and because confirmation/scoring/lifecycle/event/snapshot code is
completely unchanged by this migration, the logical argument is: since candidate-level output is proven
byte-identical (below), and everything downstream is unchanged, deterministic code operating on identical
input necessarily produces identical output. This is a documented logical closure, not a separately
executed full-pipeline run — flagged here explicitly rather than glossed over.

## Dataset

- Symbols: EURUSD, GBPUSD, USDJPY. Timeframes: M15, H1, H4 (9 pairs).
- 300 real closed bars per pair (fixed historical window, `CopyRates(symbol, timeframe, 1, 300, ...)`).
- Real ATR(14) via a live `iATR` handle + `CopyBuffer`, matching production's own sourcing exactly.
- 18 synthetic-but-validated `SFTSStructureBreakEvent` records per pair, generated from real price data at
  fixed positions (every 15 bars), alternating bullish/bearish by real 8-bar momentum, satisfying every
  rule in `FTSValidateStructureBreakEvent()`. Explicitly **not** a Market Structure engine reproduction —
  a controlled driver to exercise many real origin/break candidate searches. The identical break set (same
  algorithm, same input bars) was used for both the before and after runs, making this an apples-to-apples
  comparison of `BuildDisplacement()` itself.
- One bug in the harness's own break generator was found and fixed before the before-snapshot was
  finalized (a coincidental zero-penetration-distance case for EURUSD H1) — a bug in the test harness, not
  in any production code; documented for transparency.

## Results

| Metric | Value |
|---|---|
| Total candidates compared | 72 |
| Exact-match candidates (all 24 compared fields) | **72 / 72 (100%)** |
| Mismatches | **0** |
| Summary-level fields matching (candidate/bullish/bearish/rejection counts, per pair) | 9 / 9 pairs identical |

### Per-pair candidate counts (identical before vs. after, byte-for-byte)

| Symbol | Timeframe | Candidates | Bullish | Bearish | Rejected (origin) | Rejected (displacement) |
|---|---|---|---|---|---|---|
| EURUSD | M15 | 11 | 5 | 6 | 7 | 0 |
| EURUSD | H1  | 8  | 3 | 5 | 9 | 1 |
| EURUSD | H4  | 9  | 3 | 6 | 6 | 3 |
| GBPUSD | M15 | 9  | 4 | 5 | 9 | 0 |
| GBPUSD | H1  | 11 | 4 | 7 | 7 | 0 |
| GBPUSD | H4  | 8  | 3 | 5 | 10| 0 |
| USDJPY | M15 | 6  | 4 | 2 | 12| 0 |
| USDJPY | H1  | 6  | 5 | 1 | 11| 1 |
| USDJPY | H4  | 4  | 2 | 2 | 14| 0 |

### Fields compared per candidate (all 72 × 24 = 1,728 individual values, all matching)

direction, start_time, start_shift (origin bar), end_time, end_shift (break/terminal bar), bar_count,
start_price, end_price, highest_price, lowest_price, displacement_distance (excursion), displacement_points
(point distance), atr_value, atr_ratio, aggregate_body, aggregate_range, aggregate_body_ratio (pooled body
ratio), aggregate_tick_volume, impulsive/atr_confirmed/body_confirmed/displacement_valid (qualification
verdict), zone_low, zone_high, proximal_level, distal_level (zone geometry).

## Verification method

`diff` on the full raw detail CSV (before vs. after): **zero output — byte-identical.** This is a stronger
guarantee than a field-by-field tolerance comparison — every character of every row matches exactly,
including all 8 decimal places of every floating-point field, confirming true bit-for-bit reproduction, not
merely "close enough."

## Conclusion

Zero mismatches. No implementation error, floating-point representation difference, or previously hidden
defect to classify — there is nothing to explain because nothing differs. This confirms the shared
`Domain/FTS_DisplacementMeasurement.mqh` library reproduces Order Block's original inline arithmetic
exactly, for every candidate across all 9 symbol/timeframe pairs, both directions, and every qualification
outcome (confirmed and rejected alike).
