# Phase 07 draft patch — NOT APPLIED, preserved as design/patch evidence only

**Status:** This patch was written against `OrderBlock/FTS_OrderBlockEngine.mqh` during Program 7 Phase 07,
then **fully reverted** to the exact pre-Phase-07 authoritative state (confirmed by line-count match at
23,060 lines and a zero-match grep for every migration-specific identifier) once Discovery Item D8 blocked
the migration. It is preserved here as documented evidence only. The production file currently contains
**none** of this patch. Do not reapply until Phase 07 is explicitly resumed and D8 is resolved.

## Change 1 — include addition

Location: top of file, after the `Liquidity/FTS_LiquidityEngine.mqh` include.

```mql5
#include <Failure_To_Success/MarketStructure/FTS_MarketStructureEngine.mqh>
#include <Failure_To_Success/Liquidity/FTS_LiquidityEngine.mqh>
#include <Failure_To_Success/Domain/FTS_DisplacementMeasurement.mqh>
```

This is the one line whose transitive inclusion of `Domain/FTS_Domain.mqh` exposed Discovery Item D8.

## Change 2 — `BuildDisplacement()` measurement delegation

Replaces the function's raw arithmetic (highest/lowest price, aggregate body/range/tick-volume, distance,
points, atr_ratio, aggregate_body_ratio) with a call to the shared `Domain/FTS_DisplacementMeasurement.mqh`
library. Every qualification threshold, ATR-sourcing call site, and error message is preserved verbatim;
only the raw arithmetic's source changes. Public signature of `BuildDisplacement()` is unchanged.

```mql5
      // Deterministic leg measurement (highest/lowest price, aggregate
      // body/range, distance, points, atr_ratio, aggregate_body_ratio) is
      // delegated to the shared Displacement Measurement Framework
      // (Program 7 / Discovery Item D7). Origin/break selection, ATR
      // sourcing/indexing, and every qualification threshold below remain
      // entirely this engine's own authority -- unchanged. See
      // docs/displacement-consolidation/architecture-design.md.
      //
      // SFTSTimeframeBar is adapted to MqlRates for this one call; only
      // OHLC + tick_volume are read by FTSMeasureLegDisplacement(), and
      // indexes stay aligned 1:1 with break_bar_index/origin_bar_index.
      MqlRates measurement_bars[];
      ArrayResize(measurement_bars,bar_count);

      for(int fill_index=break_bar_index;fill_index<=origin_bar_index;fill_index++)
        {
         measurement_bars[fill_index].time=bars[fill_index].open_time;
         measurement_bars[fill_index].open=bars[fill_index].open;
         measurement_bars[fill_index].high=bars[fill_index].high;
         measurement_bars[fill_index].low=bars[fill_index].low;
         measurement_bars[fill_index].close=bars[fill_index].close;
         measurement_bars[fill_index].tick_volume=bars[fill_index].tick_volume;
         measurement_bars[fill_index].spread=bars[fill_index].spread;
         measurement_bars[fill_index].real_volume=bars[fill_index].real_volume;
        }

      const ENUM_FTS_DIRECTION measurement_direction=
         (direction==FTS_ORDER_BLOCK_BULLISH ? FTS_DIRECTION_BUY :
          (direction==FTS_ORDER_BLOCK_BEARISH ? FTS_DIRECTION_SELL :
           FTS_DIRECTION_NONE));

      double atr_value =
         0.0;

      if(atr_count > 0)
        {
         atr_value =
            atr_values[
               break_bar_index];
        }

      SFTSDisplacementLegMetrics leg_metrics;
      string measurement_error =
         "";

      if(!FTSMeasureLegDisplacement(
            measurement_bars,bar_count,origin_bar_index,break_bar_index,
            measurement_direction,m_point_size,atr_value,leg_metrics,
            measurement_error))
        {
         error_message =
            "Order Block displacement distance is not positive.";

         return(false);
        }

      const double highest_price =
         leg_metrics.highest_price;

      const double lowest_price =
         leg_metrics.lowest_price;

      const double aggregate_body =
         leg_metrics.aggregate_body;

      const double aggregate_range =
         leg_metrics.aggregate_range;

      const long aggregate_tick_volume =
         leg_metrics.aggregate_tick_volume;

      const int displacement_bar_count =
         leg_metrics.bar_count;

      const double start_price =
         bars[origin_bar_index].close;

      const double end_price =
         bars[break_bar_index].close;

      const double displacement_distance =
         leg_metrics.distance;

      if(!MathIsValidNumber(
            displacement_distance) ||
         displacement_distance <= 0.0)
        {
         error_message =
            "Order Block displacement distance is not positive.";

         return(false);
        }

      const double displacement_points =
         leg_metrics.points;

      const double aggregate_body_ratio =
         leg_metrics.aggregate_body_ratio;

      const double atr_ratio =
         leg_metrics.atr_ratio;

      bool atr_confirmed =
         false;

      if(atr_count > 0)
        {
         if(MathIsValidNumber(
               atr_value) &&
            atr_value > 0.0)
           {
            atr_confirmed =
               atr_ratio >=
               m_config.minimum_displacement_atr_ratio;
           }
        }

      const bool body_confirmed =
         // ... (unchanged: original body_confirmed/points_confirmed/impulsive
         // computation and every struct-field assignment/qualification check
         // below this point, verbatim from the authoritative file)
```

## Audit findings that remain valid and reusable when Phase 07 resumes

All findings from the full-file audit (call graph of `BuildDisplacement()`, its two call sites in
`EvaluateOriginImpulseCandidate()` and `BuildCandidate()`, the live-`iATR`-handle ATR sourcing in
`InitializeATR()`/`BuildATRValues()`, the downstream read-only consumer `ScoreDisplacement()`) remain
accurate and do not need to be re-derived — see `docs/displacement-consolidation/progress.md`'s Phase 07
section for the full narrative.

## Reversion evidence

- Line count before Phase 07 edits: 23,060. Line count after full revert: 23,060 (exact match).
- Post-revert grep for `FTSMeasureLegDisplacement|DisplacementMeasurement|measurement_bars|leg_metrics`
  across the file: zero matches.
- Post-revert content of both edited regions (include block, `BuildDisplacement()` body) verified
  character-for-character against the original `Read` capture taken before any edit was made.
