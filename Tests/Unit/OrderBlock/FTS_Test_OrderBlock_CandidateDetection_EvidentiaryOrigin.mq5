#property strict
#property script_show_confirm false

// Program 9, Phase 02 — permanent regression test proving Order Block's candidate detection
// selects its origin bar via genuine multi-factor evidence scoring, NOT a generic "last opposing
// candle" heuristic. This is the repository's own explicit warning (PGM-09's Purpose section) that
// this phase must formally verify.
//
// Method: if origin selection were a trivial "nearest opposing candle immediately before the break
// bar" rule, EVERY candidate's displacement leg would span exactly 1 bar (origin_bar_index ==
// break_bar_index+1, i.e. bar_count==1). The real detector searches up to origin_search_bars (12)
// bars back and scores each opposing candidate via EvaluateOriginImpulseCandidate()'s formula
// (ATR ratio*35 + body_ratio*25 + directional_ratio*25 + body_dominance*20 + compactness*40
// - adverse_ratio*35 - max(0,impulse_bars-6)*2), selecting the highest-scoring one -- which will
// USUALLY, not always, be farther back than the nearest candle.
//
// Fixed dataset (same as Program 7 Phase 09's displacement test, for direct cross-reference):
// EURUSD H4, 2023.06.01-2023.09.01. Reference candidate bar_counts gathered once, real, archived at
// docs/displacement-consolidation/evidence/Phase09_OB_FixedDate_GatheredValues.csv:
//   index: 0  1  2  3  4  5   6  7  8  9  10 11 12  13
//   bar_count: 4  6  6  1  5  11  2  8  2  7  9  4  11  7
// -> 12 of 14 candidates (86%) have bar_count > 1, i.e. the algorithm searched past the nearest
//    opposing candle to find a higher-scoring origin. 2 of 14 (candidates 3 and 6) have bar_count==1,
//    proving the nearest candle CAN win when it genuinely scores highest -- the algorithm is not
//    contrarian for its own sake, it is score-driven in both directions.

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
   CFTSTestAssert assert("FTS_Test_OrderBlock_CandidateDetection_EvidentiaryOrigin");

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

   int candidate_count=ArraySize(result.candidates);

   // --- Core Phase 02 claim: origin selection is NOT a fixed "nearest candle" rule. ---
   int multi_bar_count=0;
   int single_bar_count=0;
   for(int i=0;i<candidate_count;i++)
     {
      SFTSOrderBlock c=result.candidates[i];
      if(c.displacement.bar_count>1)
         multi_bar_count++;
      else if(c.displacement.bar_count==1)
         single_bar_count++;
     }

   assert.IsTrue("majority_candidates_searched_past_nearest_candle",multi_bar_count>=10,
                StringFormat("multi_bar_count=%d of %d",multi_bar_count,candidate_count));
   assert.IsTrue("at_least_one_candidate_nearest_candle_won_on_merit",single_bar_count>=1,
                StringFormat("single_bar_count=%d",single_bar_count));

   // --- Exact reference bar_count per candidate (real, fixed-date, archived values). ---
   int expected_bar_counts[14]={4,6,6,1,5,11,2,8,2,7,9,4,11,7};
   bool all_bar_counts_match=true;
   for(int i=0;i<candidate_count && i<14;i++)
     {
      if(result.candidates[i].displacement.bar_count!=expected_bar_counts[i])
         all_bar_counts_match=false;
     }
   assert.IsTrue("bar_counts_match_archived_reference",all_bar_counts_match);

   // --- Every candidate must carry a real, validated structural association (not synthesized/bypassed). ---
   bool every_candidate_has_valid_structure_reference=true;
   bool every_candidate_direction_matches_break_direction=true;
   for(int i=0;i<candidate_count;i++)
     {
      SFTSOrderBlock c=result.candidates[i];
      if(!c.structure_reference.valid || !c.structure_reference.confirmed)
         every_candidate_has_valid_structure_reference=false;

      const bool bullish_match=(c.direction==FTS_ORDER_BLOCK_BULLISH &&
                                c.structure_reference.break_direction==FTS_BREAK_DIRECTION_BULLISH);
      const bool bearish_match=(c.direction==FTS_ORDER_BLOCK_BEARISH &&
                                c.structure_reference.break_direction==FTS_BREAK_DIRECTION_BEARISH);
      if(!bullish_match && !bearish_match)
         every_candidate_direction_matches_break_direction=false;
     }
   assert.IsTrue("every_candidate_has_valid_structure_reference",
                every_candidate_has_valid_structure_reference);
   assert.IsTrue("every_candidate_direction_matches_break_direction",
                every_candidate_direction_matches_break_direction);

   // --- Every candidate's displacement must be genuinely qualified (not a placeholder). ---
   bool every_candidate_displacement_impulsive=true;
   for(int i=0;i<candidate_count;i++)
     {
      if(!result.candidates[i].displacement.valid || !result.candidates[i].displacement.impulsive)
         every_candidate_displacement_impulsive=false;
     }
   assert.IsTrue("every_candidate_displacement_impulsive",every_candidate_displacement_impulsive);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
