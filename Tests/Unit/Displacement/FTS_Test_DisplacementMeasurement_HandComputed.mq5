#property strict
#property script_show_confirm false

// Program 7, Phase 05 — hand-computed unit tests for Domain/FTS_DisplacementMeasurement.mqh.
// Every expected value below is derived by hand from the exact formulas documented in
// docs/displacement-consolidation/architecture-design.md, not from running the code first and
// copying its output.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Domain/FTS_DisplacementMeasurement.mqh>

MqlRates MakeBar(const double o,const double h,const double l,const double c,const long tick_vol)
  {
   MqlRates r;
   ZeroMemory(r);
   r.open=o; r.high=h; r.low=l; r.close=c; r.tick_volume=tick_vol;
   return(r);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_DisplacementMeasurement_HandComputed");
   string error_message="";

   // --- FTSMeasureCandleDisplacement ---
   // Bullish candle: open=1.1000 high=1.1050 low=1.0980 close=1.1040
   // body=0.0040 range=0.0070 -> percent_of_open=0.363636% body_ratio=0.571429
   // upper_rejection=high-max(open,close)=1.1050-1.1040=0.0010 -> efficiency=1-0.0010/0.0070=0.857143
   MqlRates candle=MakeBar(1.1000,1.1050,1.0980,1.1040,100);
   SFTSDisplacementCandleMetrics candle_metrics;
   bool candle_ok=FTSMeasureCandleDisplacement(candle,0.0050,candle_metrics,error_message);
   assert.IsTrue("candle_measurement_succeeds",candle_ok,error_message);
   assert.AreEqualDouble("candle_body",0.0040,candle_metrics.body,1e-9);
   assert.AreEqualDouble("candle_range",0.0070,candle_metrics.range,1e-9);
   assert.AreEqualDouble("candle_percent_of_open",0.363636,candle_metrics.percent_of_open,1e-4);
   assert.AreEqualDouble("candle_body_ratio",0.571429,candle_metrics.body_ratio,1e-4);
   assert.AreEqualDouble("candle_directional_efficiency",0.857143,candle_metrics.directional_efficiency,1e-4);
   assert.AreEqualDouble("candle_atr_ratio",0.8,candle_metrics.atr_ratio,1e-6); // body/atr = 0.0040/0.0050

   // Degenerate candle (zero range) must be rejected, not silently zeroed.
   MqlRates flat=MakeBar(1.1000,1.1000,1.1000,1.1000,0);
   SFTSDisplacementCandleMetrics flat_metrics;
   bool flat_ok=FTSMeasureCandleDisplacement(flat,0.0050,flat_metrics,error_message);
   assert.IsFalse("zero_range_candle_rejected",flat_ok);

   // --- FTSMeasureLegDisplacement ---
   // 3 bars, index0=break(newest), index2=origin(oldest), direction=BUY.
   // origin: o=1.1000 h=1.1020 l=1.0990 c=1.1010
   // middle: o=1.1010 h=1.1060 l=1.1005 c=1.1055
   // break:  o=1.1055 h=1.1080 l=1.1040 c=1.1075
   // highest=max(1.1020,1.1060,1.1080)=1.1080  lowest=min(1.0990,1.1005,1.1040)=1.0990
   // distance(BUY)=highest-origin.close=1.1080-1.1010=0.0070 -> points(point_size=0.0001)=70.0
   // aggregate_body=|1.1055-1.1010|+|1.1075-1.1055|=0.0045+0.0020=0.0065
   // aggregate_range=(1.1060-1.1005)+(1.1080-1.1040)=0.0055+0.0040=0.0095
   // aggregate_body_ratio=0.0065/0.0095=0.684211
   MqlRates leg[3];
   leg[2]=MakeBar(1.1000,1.1020,1.0990,1.1010,50);
   leg[1]=MakeBar(1.1010,1.1060,1.1005,1.1055,60);
   leg[0]=MakeBar(1.1055,1.1080,1.1040,1.1075,70);

   SFTSDisplacementLegMetrics leg_metrics;
   bool leg_ok=FTSMeasureLegDisplacement(leg,3,2,0,FTS_DIRECTION_BUY,0.0001,0.0050,leg_metrics,error_message);
   assert.IsTrue("leg_measurement_succeeds",leg_ok,error_message);
   assert.AreEqualInt("leg_bar_count",2,leg_metrics.bar_count);
   assert.AreEqualDouble("leg_highest_price",1.1080,leg_metrics.highest_price,1e-9);
   assert.AreEqualDouble("leg_lowest_price",1.0990,leg_metrics.lowest_price,1e-9);
   assert.AreEqualDouble("leg_distance",0.0070,leg_metrics.distance,1e-9);
   assert.AreEqualDouble("leg_points",70.0,leg_metrics.points,1e-4);
   assert.AreEqualDouble("leg_atr_ratio",1.4,leg_metrics.atr_ratio,1e-6); // 0.0070/0.0050
   assert.AreEqualDouble("leg_aggregate_body_ratio",0.684211,leg_metrics.aggregate_body_ratio,1e-4);
   assert.AreEqualInt("leg_aggregate_tick_volume",130,(int)leg_metrics.aggregate_tick_volume); // 60+70

   // Invalid indexes (origin not older than break) must be rejected.
   SFTSDisplacementLegMetrics bad_leg_metrics;
   bool bad_leg_ok=FTSMeasureLegDisplacement(leg,3,0,2,FTS_DIRECTION_BUY,0.0001,0.0050,bad_leg_metrics,error_message);
   assert.IsFalse("leg_with_inverted_indexes_rejected",bad_leg_ok);

   // --- FTSComputeWilderAtr ---
   // 20 identical bars (high-low=0.0010, no directional close) -> true range is exactly 0.0010 for
   // every bar, so Wilder ATR(14) must converge to exactly 0.0010 everywhere it is defined.
   MqlRates flat_series[20];
   for(int i=0;i<20;i++)
      flat_series[i]=MakeBar(1.1005,1.1010,1.1000,1.1005,10);

   double atr[];
   bool atr_ok=FTSComputeWilderAtr(flat_series,20,14,atr);
   assert.IsTrue("atr_computation_succeeds",atr_ok);
   bool atr_constant=true;
   for(int i=0;i<=6;i++) // seed_index = 20-14 = 6
     {
      if(MathAbs(atr[i]-0.0010)>1e-9)
         atr_constant=false;
     }
   assert.IsTrue("atr_constant_true_range_converges_exactly",atr_constant);

   // --- FTSComputeRollingAveragePercentOfOpen ---
   // 3 bars each with body/open*100 = 0.5% exactly -> average over lookback=3 must be exactly 0.5%.
   MqlRates uniform[3];
   for(int i=0;i<3;i++)
      uniform[i]=MakeBar(1.1000,1.1060,1.0990,1.1055,10); // body=0.0055, 0.0055/1.1000*100=0.5%

   double avg=FTSComputeRollingAveragePercentOfOpen(uniform,3,0,3);
   assert.AreEqualDouble("rolling_average_percent_of_open",0.5,avg,1e-4);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
