#ifndef FTS_DISPLACEMENT_MEASUREMENT_MQH
#define FTS_DISPLACEMENT_MEASUREMENT_MQH

#include <Failure_To_Success/Domain/FTS_Domain.mqh>

//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_DisplacementMeasurement.mqh                         |
//| Program: 7 - Displacement Model Consolidation                    |
//| Purpose: Shared, deterministic displacement MEASUREMENT only.    |
//|          This file never decides whether displacement qualifies  |
//|          -- that remains each consuming engine's own authority.  |
//|          See docs/displacement-consolidation/architecture-design.md. |
//+------------------------------------------------------------------+

#define FTS_DISPLACEMENT_EPSILON 0.00000001

//+------------------------------------------------------------------+
//| Single-candle deterministic displacement measurements.           |
//+------------------------------------------------------------------+
struct SFTSDisplacementCandleMetrics
  {
   double body;
   double range;
   double body_ratio;              // body/range, clamped [0,1]
   double percent_of_open;         // body/open*100
   double directional_efficiency;  // 1-(opposite-side wick/range), clamped [0,1]
   double atr_ratio;               // body/atr_value; 0 if atr_value<=0
   bool   valid;

   void Reset()
     {
      body=0.0;
      range=0.0;
      body_ratio=0.0;
      percent_of_open=0.0;
      directional_efficiency=0.0;
      atr_ratio=0.0;
      valid=false;
     }
  };

//+------------------------------------------------------------------+
//| Multi-bar leg deterministic displacement measurements.           |
//+------------------------------------------------------------------+
struct SFTSDisplacementLegMetrics
  {
   int    bar_count;
   double distance;              // directional excursion from the leg origin's close
   double points;                // distance/point_size
   double atr_ratio;             // distance/atr_value; 0 if atr_value<=0
   double aggregate_body;
   double aggregate_range;
   double aggregate_body_ratio;  // aggregate_body/aggregate_range
   long   aggregate_tick_volume;
   double highest_price;
   double lowest_price;
   bool   valid;

   void Reset()
     {
      bar_count=0;
      distance=0.0;
      points=0.0;
      atr_ratio=0.0;
      aggregate_body=0.0;
      aggregate_range=0.0;
      aggregate_body_ratio=0.0;
      aggregate_tick_volume=0;
      highest_price=0.0;
      lowest_price=0.0;
      valid=false;
     }
  };

//+------------------------------------------------------------------+
//| Measure one candle's displacement metrics.                       |
//| Formula verified field-by-field against                          |
//| FairValueGap/FTS_FairValueGapEngine.mqh::CalculateDisplacementMetrics(). |
//+------------------------------------------------------------------+
bool FTSMeasureCandleDisplacement(
   const MqlRates &candle,
   const double    atr_value,
   SFTSDisplacementCandleMetrics &metrics,
   string &error_message)
  {
   metrics.Reset();
   error_message="";

   const double range=candle.high-candle.low;
   const double body=MathAbs(candle.close-candle.open);

   if(!MathIsValidNumber(range) ||
      !MathIsValidNumber(body) ||
      range<=FTS_DISPLACEMENT_EPSILON ||
      candle.open<=0.0)
     {
      error_message="Candle has no measurable displacement range.";
      return(false);
     }

   metrics.body=body;
   metrics.range=range;
   metrics.percent_of_open=body/candle.open*100.0;

   double ratio=body/range;
   if(ratio<0.0) ratio=0.0;
   if(ratio>1.0) ratio=1.0;
   metrics.body_ratio=ratio;

   const double upper_rejection=candle.high-MathMax(candle.open,candle.close);
   const double lower_rejection=MathMin(candle.open,candle.close)-candle.low;
   const double adverse_rejection=(candle.close>=candle.open ? upper_rejection : lower_rejection);

   double efficiency=1.0-(adverse_rejection/range);
   if(efficiency<0.0) efficiency=0.0;
   if(efficiency>1.0) efficiency=1.0;
   metrics.directional_efficiency=efficiency;

   metrics.atr_ratio=(atr_value>0.0 ? body/atr_value : 0.0);

   if(!MathIsValidNumber(metrics.percent_of_open) ||
      !MathIsValidNumber(metrics.body_ratio) ||
      !MathIsValidNumber(metrics.directional_efficiency) ||
      !MathIsValidNumber(metrics.atr_ratio))
     {
      error_message="Candle displacement metrics are non-finite.";
      metrics.Reset();
      return(false);
     }

   metrics.valid=true;
   return(true);
  }

//+------------------------------------------------------------------+
//| Measure one multi-bar leg's displacement metrics, from the newer |
//| break bar back to the older origin bar (origin_index>break_index,|
//| matching this project's series-ordered, index-0-is-newest        |
//| convention). Formula verified field-by-field against             |
//| OrderBlock/FTS_OrderBlockEngine.mqh::BuildDisplacement().        |
//+------------------------------------------------------------------+
bool FTSMeasureLegDisplacement(
   const MqlRates          &bars[],
   const int                bar_count,
   const int                origin_index,
   const int                break_index,
   const ENUM_FTS_DIRECTION direction,
   const double             point_size,
   const double             atr_value,
   SFTSDisplacementLegMetrics &metrics,
   string &error_message)
  {
   metrics.Reset();
   error_message="";

   if(break_index<0 ||
      origin_index<=break_index ||
      origin_index>=bar_count)
     {
      error_message="Displacement leg indexes are invalid.";
      return(false);
     }

   if(direction!=FTS_DIRECTION_BUY &&
      direction!=FTS_DIRECTION_SELL)
     {
      error_message="Displacement leg direction is invalid.";
      return(false);
     }

   double highest=bars[origin_index].high;
   double lowest=bars[origin_index].low;
   double aggregate_body=0.0;
   double aggregate_range=0.0;
   long   aggregate_tick_volume=0;
   int    counted_bars=0;

   for(int i=origin_index-1;i>=break_index;i--)
     {
      highest=MathMax(highest,bars[i].high);
      lowest=MathMin(lowest,bars[i].low);
      aggregate_body+=MathAbs(bars[i].close-bars[i].open);
      aggregate_range+=MathMax(0.0,bars[i].high-bars[i].low);
      aggregate_tick_volume+=bars[i].tick_volume;
      counted_bars++;
     }

   const double origin_close=bars[origin_index].close;

   double distance=0.0;
   if(direction==FTS_DIRECTION_BUY)
      distance=highest-origin_close;
   else
      distance=origin_close-lowest;

   if(!MathIsValidNumber(distance) || distance<0.0)
      distance=0.0;

   metrics.bar_count=counted_bars;
   metrics.highest_price=highest;
   metrics.lowest_price=lowest;
   metrics.distance=distance;
   metrics.points=(point_size>0.0 ? distance/point_size : 0.0);
   metrics.atr_ratio=(atr_value>0.0 ? distance/atr_value : 0.0);
   metrics.aggregate_body=aggregate_body;
   metrics.aggregate_range=aggregate_range;
   metrics.aggregate_body_ratio=(aggregate_range>0.0 ? aggregate_body/aggregate_range : 0.0);
   metrics.aggregate_tick_volume=aggregate_tick_volume;

   if(!MathIsValidNumber(metrics.points) ||
      !MathIsValidNumber(metrics.atr_ratio) ||
      !MathIsValidNumber(metrics.aggregate_body_ratio))
     {
      error_message="Leg displacement metrics are non-finite.";
      metrics.Reset();
      return(false);
     }

   metrics.valid=true;
   return(true);
  }

//+------------------------------------------------------------------+
//| Wilder ATR, computed independently of any live indicator handle  |
//| for full determinism (see Program 4's indicator-lifecycle audit  |
//| for the freshness/timing concern this avoids). rates[] must be   |
//| series-ordered (index 0 = newest). atr_out[] is returned in the  |
//| same order; entries beyond the seed window are 0.0 (undefined).  |
//+------------------------------------------------------------------+
bool FTSComputeWilderAtr(
   const MqlRates &rates[],
   const int       count,
   const int       period,
   double         &atr_out[])
  {
   ArrayResize(atr_out,MathMax(count,0));
   for(int i=0;i<count;i++)
      atr_out[i]=0.0;

   if(period<=0 || count<=period)
      return(false);

   double tr[];
   ArrayResize(tr,count);

   for(int i=0;i<count;i++)
     {
      if(i==count-1)
        {
         tr[i]=rates[i].high-rates[i].low;
         continue;
        }

      const double hl=rates[i].high-rates[i].low;
      const double hc=MathAbs(rates[i].high-rates[i+1].close);
      const double lc=MathAbs(rates[i].low-rates[i+1].close);
      tr[i]=MathMax(hl,MathMax(hc,lc));
     }

   const int seed_index=count-period;
   double seed_sum=0.0;
   for(int i=seed_index;i<count;i++)
      seed_sum+=tr[i];

   atr_out[seed_index]=seed_sum/period;

   for(int i=seed_index-1;i>=0;i--)
      atr_out[i]=((atr_out[i+1]*(period-1))+tr[i])/period;

   return(true);
  }

//+------------------------------------------------------------------+
//| Rolling average percent-of-open over [start_index, start_index+  |
//| lookback_bars), a generalized, reusable version of               |
//| FairValueGap/FTS_FairValueGapEngine.mqh::CalculateAutomaticThreshold()'s |
//| own averaging window -- the statistic only, not FVG's gate       |
//| policy around it (whether/how to use this value stays FVG's own  |
//| qualification concern).                                          |
//+------------------------------------------------------------------+
double FTSComputeRollingAveragePercentOfOpen(
   const MqlRates &rates[],
   const int       count,
   const int       start_index,
   const int       lookback_bars)
  {
   int start=start_index;
   if(start<0)
      start=0;

   int finish=start+lookback_bars;
   if(finish>count)
      finish=count;

   double sum=0.0;
   int found=0;

   for(int i=start;i<finish;i++)
     {
      if(rates[i].open<=0.0)
         continue;

      const double percent=MathAbs(rates[i].close-rates[i].open)/rates[i].open*100.0;

      if(MathIsValidNumber(percent))
        {
         sum+=percent;
         found++;
        }
     }

   return(found>0 ? sum/found : 0.0);
  }

#endif
