#property strict
#property script_show_confirm false

// Program 7, Phase 09 — permanent regression test proving Order Block's migrated
// BuildDisplacement() (re-sourced from Domain/FTS_DisplacementMeasurement.mqh in Phase 07) still
// produces specific, real, hand-verified values on a FIXED historical date range.
//
// Unlike the Phase 07 parity harness (which correctly used "shift 1, count N" -- valid for a
// same-session before/after comparison, but not reproducible across different real-world run
// times), this test fetches an explicit, fixed date range (matching the pattern already
// established in Phase 05's own FTS_Test_DisplacementMeasurement_StudyRegression.mq5), so it
// remains exactly reproducible whenever it is re-run in the future.
//
// Exercises the real, public CFTSOrderBlockCandidateDetector::Detect() entry point -- the same
// code path BuildDisplacement() is called from for both candidate scoring and final candidate
// commit (confirmed via the Phase 07 audit) -- not a reimplementation.
//
// Reference values gathered once, real, from EURUSD H4 2023.06.01-2023.09.01 (archived at
// docs/displacement-consolidation/evidence/Phase09_OB_FixedDate_GatheredValues.csv):
//   candidate 0 (bullish): start=2023.06.05 12:00 shift=382, end=2023.06.06 04:00 shift=378,
//     bar_count=4, points=459.00, atr_ratio=2.07089913, body_ratio=0.58344284
//   candidate 4 (bearish): start=2023.06.28 20:00 shift=278, end=2023.06.29 16:00 shift=273,
//     bar_count=5, points=526.00, atr_ratio=1.71335505, body_ratio=0.51468315

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh>

bool BuildFixedBreak(const string symbol,const ENUM_TIMEFRAMES timeframe,const MqlRates &rates[],
                     const int break_index,SFTSStructureBreakEvent &out_event)
  {
   out_event.Reset();

   const int swing_index=break_index+3;
   const int momentum_index=break_index+8;
   if(swing_index>=ArraySize(rates) || momentum_index>=ArraySize(rates))
      return(false);

   const bool bullish=(rates[break_index].close>rates[momentum_index].close);
   const ENUM_FTS_BREAK_DIRECTION direction=(bullish?FTS_BREAK_DIRECTION_BULLISH:FTS_BREAK_DIRECTION_BEARISH);
   const double broken_level=(bullish?rates[swing_index].high:rates[swing_index].low);
   const double offset=SymbolInfoDouble(symbol,SYMBOL_POINT)*20.0;
   const double confirmation_price=(bullish?broken_level+offset:broken_level-offset);

   SFTSSwingPoint swing;
   swing.Reset();
   swing.time=rates[swing_index].time;
   swing.confirmation_time=rates[break_index].time;
   swing.timeframe=timeframe;
   swing.shift=swing_index+1;
   swing.confirmation_shift=break_index+1;
   swing.price=broken_level;
   swing.type=(bullish?FTS_SWING_HIGH:FTS_SWING_LOW);
   swing.ownership=FTS_PIVOT_OWNER_SWING;
   swing.classification=(bullish?FTS_STRUCTURE_HH:FTS_STRUCTURE_LL);
   swing.confirmed=true;
   swing.valid=true;

   SFTSStructureVisualizationGeometry geometry;
   geometry.Reset();
   geometry.geometry_type=FTS_STRUCTURE_GEOMETRY_BOS_LINE;
   geometry.direction=direction;
   geometry.ownership=FTS_PIVOT_OWNER_SWING;
   geometry.anchor_time_1=rates[swing_index].time;
   geometry.anchor_time_2=rates[break_index].time;
   geometry.anchor_price_1=broken_level;
   geometry.anchor_price_2=broken_level;
   geometry.label_price=broken_level;
   geometry.label_text=StringFormat("FixedBOS_%d",break_index);
   geometry.object_key=StringFormat("FixedBOS_%s_%d_%d",symbol,(int)timeframe,break_index);
   geometry.horizontal=true;
   geometry.extend_right=false;
   geometry.immutable=true;
   geometry.valid=true;

   out_event.symbol=symbol;
   out_event.timeframe=timeframe;
   out_event.break_type=FTS_BREAK_BOS;
   out_event.direction=direction;
   out_event.ownership=FTS_PIVOT_OWNER_SWING;
   out_event.previous_trend=(bullish?FTS_TREND_BULLISH:FTS_TREND_BEARISH);
   out_event.resulting_trend=(bullish?FTS_TREND_BULLISH:FTS_TREND_BEARISH);
   out_event.broken_swing=swing;
   out_event.break_time=rates[break_index].time;
   out_event.break_bar_shift=break_index+1;
   out_event.broken_level=broken_level;
   out_event.confirmation_price=confirmation_price;
   out_event.penetration_distance=MathAbs(confirmation_price-broken_level);
   out_event.geometry=geometry;
   out_event.close_confirmed=true;
   out_event.wick_confirmed=true;
   out_event.confirmed=true;
   out_event.valid=true;
   return(true);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_OrderBlock_DisplacementMigration_FixedDate");

   string symbol="EURUSD";
   ENUM_TIMEFRAMES tf=PERIOD_H4;
   datetime date_from=D'2023.06.01 00:00';
   datetime date_to  =D'2023.09.01 00:00';

   SymbolSelect(symbol,true);

   MqlRates rates[];
   ArraySetAsSeries(rates,true);
   int copied=CopyRates(symbol,tf,date_from,date_to,rates);
   assert.IsTrue("history_copied",copied>100,StringFormat("copied=%d",copied));

   if(copied<=100)
     {
      CFTSTestResultReporter reporter0;
      string report_error0="";
      reporter0.Report(assert,report_error0);
      return;
     }

   int atr_handle=iATR(symbol,tf,14);
   int wait=0;
   while(BarsCalculated(atr_handle)<=14 && wait<30) { Sleep(500); wait++; }

   double atr_values[];
   ArrayResize(atr_values,copied);
   bool atr_ok=true;
   for(int i=0;i<copied;i++)
     {
      double v[];
      if(CopyBuffer(atr_handle,0,rates[i].time,1,v)!=1) { atr_ok=false; break; }
      atr_values[i]=v[0];
     }
   IndicatorRelease(atr_handle);
   assert.IsTrue("atr_values_ready",atr_ok);

   SFTSTimeframeBar bars[];
   ArrayResize(bars,copied);
   for(int i=0;i<copied;i++)
     {
      bars[i].symbol=symbol;
      bars[i].timeframe=tf;
      bars[i].shift=i+1;
      bars[i].open_time=rates[i].time;
      bars[i].close_time=(i>0?rates[i-1].time:rates[i].time+PeriodSeconds(tf));
      bars[i].open=rates[i].open;
      bars[i].high=rates[i].high;
      bars[i].low=rates[i].low;
      bars[i].close=rates[i].close;
      bars[i].tick_volume=rates[i].tick_volume;
      bars[i].real_volume=rates[i].real_volume;
      bars[i].spread=rates[i].spread;
      bars[i].forming=false;
      bars[i].valid=true;
     }

   SFTSStructureBreakEvent breaks[];
   int break_count=0;
   ArrayResize(breaks,copied);
   for(int idx=copied-20;idx>=20;idx-=15)
     {
      SFTSStructureBreakEvent ev;
      if(BuildFixedBreak(symbol,tf,rates,idx,ev))
        {
         breaks[break_count]=ev;
         break_count++;
        }
     }
   ArrayResize(breaks,break_count);
   assert.IsTrue("breaks_built",break_count>=10,StringFormat("break_count=%d",break_count));

   CFTSOrderBlockCandidateDetector detector;
   SFTSOrderBlockEngineConfig config;
   config.SetDefaults();

   string init_error="";
   bool initialized=detector.Initialize(symbol,config,init_error);
   assert.IsTrue("detector_initialized",initialized,init_error);

   SFTSOrderBlockStatistics statistics;
   statistics.Reset();
   SFTSOrderBlockCandidateDetectionResult result;
   result.Reset();
   string detect_error="";
   bool detected=detector.Detect(bars,copied,breaks,break_count,atr_values,copied,
                                  statistics,result,detect_error);
   detector.Shutdown();
   assert.IsTrue("detect_succeeds",detected,detect_error);

   assert.IsTrue("candidate_count_matches_reference",result.detected_candidate_count==14,
                StringFormat("detected=%d expected=14",result.detected_candidate_count));

   if(ArraySize(result.candidates)>=1)
     {
      SFTSOrderBlock c0=result.candidates[0];
      assert.IsTrue("candidate0_direction_bullish",c0.displacement.direction==FTS_ORDER_BLOCK_BULLISH);
      assert.IsTrue("candidate0_start_shift",c0.displacement.start_shift==382,
                   StringFormat("actual=%d",c0.displacement.start_shift));
      assert.IsTrue("candidate0_end_shift",c0.displacement.end_shift==378,
                   StringFormat("actual=%d",c0.displacement.end_shift));
      assert.IsTrue("candidate0_bar_count",c0.displacement.bar_count==4,
                   StringFormat("actual=%d",c0.displacement.bar_count));
      assert.AreEqualDouble("candidate0_points",459.00,c0.displacement.displacement_points,0.01);
      assert.AreEqualDouble("candidate0_atr_ratio",2.07089913,c0.displacement.atr_ratio,0.0001);
      assert.AreEqualDouble("candidate0_body_ratio",0.58344284,c0.displacement.aggregate_body_ratio,0.0001);
      assert.IsTrue("candidate0_impulsive",c0.displacement.impulsive);
     }

   if(ArraySize(result.candidates)>=5)
     {
      SFTSOrderBlock c4=result.candidates[4];
      assert.IsTrue("candidate4_direction_bearish",c4.displacement.direction==FTS_ORDER_BLOCK_BEARISH);
      assert.IsTrue("candidate4_start_shift",c4.displacement.start_shift==278,
                   StringFormat("actual=%d",c4.displacement.start_shift));
      assert.IsTrue("candidate4_end_shift",c4.displacement.end_shift==273,
                   StringFormat("actual=%d",c4.displacement.end_shift));
      assert.IsTrue("candidate4_bar_count",c4.displacement.bar_count==5,
                   StringFormat("actual=%d",c4.displacement.bar_count));
      assert.AreEqualDouble("candidate4_points",526.00,c4.displacement.displacement_points,0.01);
      assert.AreEqualDouble("candidate4_atr_ratio",1.71335505,c4.displacement.atr_ratio,0.0001);
      assert.AreEqualDouble("candidate4_body_ratio",0.51468315,c4.displacement.aggregate_body_ratio,0.0001);
      assert.IsTrue("candidate4_impulsive",c4.displacement.impulsive);
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
