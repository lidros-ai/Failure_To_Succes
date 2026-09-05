#property strict
#property script_show_confirm false

// Program 9, Phase 05 — Displacement Association Audit: permanent runtime evidence.
//
// Verifies Order Block's BuildDisplacement() correctly consumes Program 7's consolidated
// Domain/FTS_DisplacementMeasurement.mqh::FTSMeasureLegDisplacement() and applies its own
// qualification thresholds (minimum_displacement_points/atr_ratio/body_ratio,
// require_atr_confirmation/require_body_confirmation) consistently.
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - all 14 real candidates on the fixed EURUSD H4 dataset (2023.06.01-2023.09.01, same dataset
//     used throughout Program 9) reproduce, exactly, the archived reference displacement values
//     (points, atr_ratio, aggregate_body_ratio) gathered by Program 7 Phase 09
//     (docs/displacement-consolidation/evidence/Phase09_OB_FixedDate_GatheredValues.csv) --
//     extending Program 7's own permanent test (which spot-checks only 2 of the 14 candidates in
//     detail) to full coverage of all 14, independently, from Program 9's own certification
//     perspective
//   - displacement.impulsive is true for every surviving candidate (no candidate is ever appended
//     with impulsive==false)
//   - the explicit hard-fail guard: when require_atr_confirmation is true (the shipped default)
//     and no ATR input is supplied at all (the "without ATR" Detect() overload), EVERY candidate is
//     rejected via the displacement stage -- zero candidates survive
//   - require_atr_confirmation=false genuinely relaxes that same gate -- candidates ARE produced
//     from the same no-ATR input once the flag is turned off
//   - an artificially raised minimum_displacement_points threshold rejects real candidates that
//     would otherwise qualify, via the displacement stage specifically (not some other rejection
//     reason)
//
// STATIC CODE-TRACE CONCLUSIONS (not independently re-verified by this file; see
// Phase05-DisplacementAssociation-Report.md for the full trace):
//   - BuildDisplacement()'s call to FTSMeasureLegDisplacement() passes parameters in the exact
//     order and index alignment the shared function's signature requires (bars[], bar_count,
//     origin_index, break_index, direction, point_size, atr_value, metrics, error_message);
//     measurement_bars[] is only partially filled ([break_bar_index..origin_bar_index]), which is
//     correct because the shared function never reads outside that range
//   - direction mapping (FTS_ORDER_BLOCK_BULLISH->FTS_DIRECTION_BUY,
//     FTS_ORDER_BLOCK_BEARISH->FTS_DIRECTION_SELL) is correct and total for the only two directions
//     BuildCandidate() ever supplies
//   - ATR sourcing (atr_values[break_bar_index], the break bar specifically) and every
//     qualification threshold are documented, intentional per-engine authority (per Program 7's own
//     architecture design and the code's own comments), not part of the shared measurement contract
//     itself -- this phase does not second-guess that choice, only verifies it is applied
//     consistently
//   - impulsive's boolean formula and the three hard-fail gates (points/ATR/body) are built from
//     identical underlying conditions, so a candidate can never survive with impulsive==false, nor
//     be rejected while impulsive==true -- confirmed by reading the exact conditions, and
//     consistent with 100% of real candidates observed in this and prior phases having
//     impulsive==true
//
// UNTESTED ASSUMPTIONS (explicitly flagged, no evidence either way in this program):
//   - FTSMeasureCandleDisplacement() (the single-candle sibling function, used by FVG not Order
//     Block) was not exercised here -- out of this program's scope
//   - Whether FTSMeasureLegDisplacement()'s own internal correctness (the shared library itself)
//     remains certified is Program 7's own responsibility, not re-audited here; this phase only
//     verifies Order Block's consumption of it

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
   CFTSTestAssert assert("FTS_Test_OrderBlock_DisplacementAssociation_Phase05");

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

   // --- Scenario 1: all 14 real candidates match Program 7's archived reference values exactly. ---
   {
      CFTSOrderBlockCandidateDetector detector;
      SFTSOrderBlockEngineConfig config;
      config.SetDefaults();
      string init_error="";
      assert.IsTrue("main_detector_initialized",detector.Initialize(symbol,config,init_error),init_error);

      SFTSOrderBlockStatistics statistics;
      statistics.Reset();
      SFTSOrderBlockCandidateDetectionResult result;
      result.Reset();
      string detect_error="";
      bool ok=detector.Detect(bars,copied,breaks,break_count,atr_values,copied,
                              statistics,result,detect_error);
      detector.Shutdown();

      assert.IsTrue("main_detect_succeeds",ok,detect_error);
      assert.IsTrue("main_candidate_count_matches_reference",result.detected_candidate_count==14,
                   StringFormat("detected=%d expected=14",result.detected_candidate_count));

      if(ok && result.detected_candidate_count==14)
        {
         double expected_points[14]={459.0,938.0,492.0,305.0,526.0,1424.0,248.0,1140.0,1554.0,
                                     419.0,685.0,943.0,1247.0,724.0};
         double expected_atr_ratio[14]={2.07089913,3.60373216,2.38752166,1.20112518,1.71335505,
                                        5.22980063,1.10082435,3.55773518,4.14321082,1.42551640,
                                        2.58769563,3.34736308,4.82531786,2.43361345};
         double expected_body_ratio[14]={0.58344284,0.59096774,0.64777070,0.59935897,0.51468315,
                                         0.67697063,0.55813953,0.59934971,0.81219379,0.57242694,
                                         0.53356713,0.61753731,0.53899590,0.55122180};

         bool points_match=true, atr_ratio_match=true, body_ratio_match=true, all_impulsive=true;
         for(int i=0;i<14;i++)
           {
            SFTSOrderBlockDisplacement d=result.candidates[i].displacement;
            if(MathAbs(d.displacement_points-expected_points[i])>0.01) points_match=false;
            if(MathAbs(d.atr_ratio-expected_atr_ratio[i])>0.0001) atr_ratio_match=false;
            if(MathAbs(d.aggregate_body_ratio-expected_body_ratio[i])>0.0001) body_ratio_match=false;
            if(!d.impulsive) all_impulsive=false;
           }

         assert.IsTrue("main_all_14_points_match_archived_reference",points_match);
         assert.IsTrue("main_all_14_atr_ratio_match_archived_reference",atr_ratio_match);
         assert.IsTrue("main_all_14_body_ratio_match_archived_reference",body_ratio_match);
         assert.IsTrue("main_all_14_displacement_impulsive",all_impulsive);
        }
   }

   // --- Scenario 2: require_atr_confirmation=true (default) + no ATR input -> zero candidates. ---
   {
      CFTSOrderBlockCandidateDetector detector;
      SFTSOrderBlockEngineConfig config;
      config.SetDefaults();
      assert.IsTrue("no_atr_default_require_atr_confirmation_true",config.require_atr_confirmation);

      string init_error="";
      assert.IsTrue("no_atr_default_detector_initialized",detector.Initialize(symbol,config,init_error),
                   init_error);

      SFTSOrderBlockStatistics statistics;
      statistics.Reset();
      SFTSOrderBlockCandidateDetectionResult result;
      result.Reset();
      string detect_error="";
      bool ok=detector.Detect(bars,copied,breaks,break_count,statistics,result,detect_error);
      detector.Shutdown();

      assert.IsTrue("no_atr_default_detect_succeeds",ok,detect_error);
      if(ok)
        {
         assert.IsTrue("no_atr_default_zero_candidates",result.detected_candidate_count==0,
                      StringFormat("detected=%d expected=0",result.detected_candidate_count));
         // BuildDisplacement()'s hard-fail gate is called from inside origin-search
         // (EvaluateOriginImpulseCandidate(), which calls BuildDisplacement() per origin
         // candidate before FindOriginBarIndex() ever returns) -- so when displacement
         // disqualifies every origin candidate for a break, FindOriginBarIndex() finds none and
         // returns -1, which the outer detection loop classifies as an origin-search rejection,
         // not the later, normally-unreached BuildCandidate()-level displacement rejection.
         assert.IsTrue("no_atr_default_all_rejected_via_origin_search",
                      result.rejected_origin_count>=break_count,
                      StringFormat("rejected_origin_count=%d break_count=%d",
                                   result.rejected_origin_count,break_count));
        }
   }

   // --- Scenario 3: require_atr_confirmation=false + no ATR input -> candidates ARE produced. ---
   {
      CFTSOrderBlockCandidateDetector detector;
      SFTSOrderBlockEngineConfig config;
      config.SetDefaults();
      config.require_atr_confirmation=false;

      string init_error="";
      assert.IsTrue("no_atr_relaxed_detector_initialized",detector.Initialize(symbol,config,init_error),
                   init_error);

      SFTSOrderBlockStatistics statistics;
      statistics.Reset();
      SFTSOrderBlockCandidateDetectionResult result;
      result.Reset();
      string detect_error="";
      bool ok=detector.Detect(bars,copied,breaks,break_count,statistics,result,detect_error);
      detector.Shutdown();

      assert.IsTrue("no_atr_relaxed_detect_succeeds",ok,detect_error);
      if(ok)
        {
         assert.IsTrue("no_atr_relaxed_candidates_produced",result.detected_candidate_count>0,
                      StringFormat("detected=%d expected>0",result.detected_candidate_count));
        }
   }

   // --- Scenario 4: artificially high minimum_displacement_points rejects real candidates. ---
   {
      CFTSOrderBlockCandidateDetector detector;
      SFTSOrderBlockEngineConfig config;
      config.SetDefaults();
      config.minimum_displacement_points=100000;

      string init_error="";
      assert.IsTrue("high_threshold_detector_initialized",detector.Initialize(symbol,config,init_error),
                   init_error);

      SFTSOrderBlockStatistics statistics;
      statistics.Reset();
      SFTSOrderBlockCandidateDetectionResult result;
      result.Reset();
      string detect_error="";
      bool ok=detector.Detect(bars,copied,breaks,break_count,atr_values,copied,
                              statistics,result,detect_error);
      detector.Shutdown();

      assert.IsTrue("high_threshold_detect_succeeds",ok,detect_error);
      if(ok)
        {
         assert.IsTrue("high_threshold_zero_candidates",result.detected_candidate_count==0,
                      StringFormat("detected=%d expected=0",result.detected_candidate_count));
         // Same reasoning as the no-ATR scenario above: the points threshold disqualifies every
         // origin candidate inside origin-search itself, before BuildCandidate() is ever reached.
         assert.IsTrue("high_threshold_rejected_via_origin_search",
                      result.rejected_origin_count>=break_count,
                      StringFormat("rejected_origin_count=%d break_count=%d",
                                   result.rejected_origin_count,break_count));
        }
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
