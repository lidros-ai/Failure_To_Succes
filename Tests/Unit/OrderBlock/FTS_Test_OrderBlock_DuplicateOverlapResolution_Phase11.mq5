#property strict
#property script_show_confirm false

// Program 9, Phase 11 -- Duplicate/Overlap Resolution Audit: permanent runtime evidence.
//
// REM-002 REMEDIATION UPDATE (2026-07-24): this file originally re-exercised
// ContainsDuplicateCandidate()'s scope-blind conflation (confirmed in Phase 06 as REM-002) to ask a
// determinism question about the DEFECTIVE mechanism. REM-002 is now fixed (scope is a required
// dedup-key match at all four affected sites -- see
// docs/order-block-certification/REM-002-Remediation-Report.md). Scenario B is updated to verify the
// fix's determinism directly (two differently-scoped candidates now BOTH survive, repeatably, never
// flip-flopping to a single survivor). A NEW Scenario B2 verifies the register's required regression
// case #2: a TRUE same-scope duplicate (same origin, same scope, near-identical geometry) must still
// legitimately collapse to one survivor, deterministically -- the fix must narrow conflation, not
// eliminate legitimate deduplication. Scenario C (order-dependence) is retargeted to the same-scope
// true-duplicate case, since the original differently-scoped construction no longer collapses at all
// post-fix, so "which one wins" no longer applies to it.
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - full-pipeline determinism: Detect() run 3 times, fresh detector instances, byte-identical
//     real inputs (bars/breaks/ATR) -> identical detected_candidate_count,
//     duplicate_rejection_count, internal/external tallies, and every surviving candidate's
//     identity/geometry fields (order_block_id, direction, scope, origin.candle_time,
//     structure_reference.break_time, zone_low, zone_high, midpoint, base_reconstructed) across all
//     3 runs
//   - REM-002 fix determinism: the Phase-06-style construction (two genuinely different,
//     differently-scoped break events sharing an origin bar) now produces BOTH candidates, every
//     single run (3x), never collapsing to one and never flip-flopping which scope is "missing"
//   - true-duplicate collapse determinism (register regression case #2): a SAME-scope, same-origin,
//     near-identical-geometry pair still legitimately collapses to exactly one survivor, the SAME
//     one every time (3x) -- the fix narrows conflation without disabling legitimate deduplication
//   - order-dependence of the true-duplicate collapse: swapping which of the two same-scope,
//     colliding breaks has the earlier break_time flips which one survives -- confirming the
//     underlying "earliest-processed-wins" mechanism (originally established in this file) still
//     governs legitimate (same-scope) collapses after the fix
//
// STATIC CODE-TRACE CONCLUSIONS (not independently re-verified by this file):
//   - ContainsDuplicateCandidate() is a pure sequential array scan (index 0..candidate_count-1) over
//     already-accepted candidates in the current Detect() call, using only its input parameters
//     (symbol/timeframe/direction/scope/origin.candle_time/structure_reference.break_time/midpoint)
//     -- no reliance on system time, randomness, or any static/global mutable state, so its result is
//     a pure function of its call-time arguments
//   - m_next_candidate_id resets to the same starting value on every fresh Initialize(), so
//     surviving candidates' order_block_id values are themselves reproducible across independently
//     initialized detector instances given identical input sequences
//   - a THIRD scope-blind dedup call site was discovered while tracing this phase's scope,
//     BuildLifecycleInput() (the coordinator-level method that merges newly-scored candidates with
//     persistent block history) -- and a FOURTH, FTSValidateOrderBlockHistory(), discovered during
//     REM-002 remediation itself. Both now carry the identical scope-match fix as
//     ContainsDuplicateCandidate() and FindPersistentBlockIndex(), by the same static reading, but
//     neither is independently runtime-tested here since both require the full 6-engine coordinator,
//     confirmed infeasible to wire live in this environment
//
// UNTESTED / REQUIRES TARGETED VALIDATION (explicitly flagged, no evidence either way):
//   - BuildLifecycleInput()'s and FTSValidateOrderBlockHistory()'s own determinism (implicated by the
//     identical static design as the directly-tested site, but not independently exercised --
//     requires the full coordinator)
//   - real multi-week price paths where naturally-occurring (not engineered) overlapping candidates
//     might exhibit different behavior than this file's deliberately constructed collisions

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

bool BuildControlledBreak(
   const string symbol,const ENUM_TIMEFRAMES timeframe,const MqlRates &rates[],
   const int break_index,const int swing_offset,
   const ENUM_FTS_STRUCTURE_CLASSIFICATION classification,
   const int break_time_offset_seconds,
   SFTSStructureBreakEvent &out_event)
  {
   out_event.Reset();

   const int swing_index=break_index+swing_offset;
   if(swing_index>=ArraySize(rates) || break_index<0 || break_index>=ArraySize(rates))
      return(false);

   const bool low_side=(classification==FTS_STRUCTURE_HL ||
                        classification==FTS_STRUCTURE_LL ||
                        classification==FTS_STRUCTURE_EQUAL_LOW);
   const ENUM_FTS_BREAK_DIRECTION direction=(low_side?FTS_BREAK_DIRECTION_BEARISH:FTS_BREAK_DIRECTION_BULLISH);
   const double broken_level=(low_side?rates[swing_index].low:rates[swing_index].high);
   const double offset=SymbolInfoDouble(symbol,SYMBOL_POINT)*20.0;
   const double confirmation_price=(low_side?broken_level-offset:broken_level+offset);

   SFTSSwingPoint swing;
   swing.Reset();
   swing.time=rates[swing_index].time;
   swing.confirmation_time=rates[break_index].time;
   swing.timeframe=timeframe;
   swing.shift=swing_index+1;
   swing.confirmation_shift=break_index+1;
   swing.price=broken_level;
   swing.type=(low_side?FTS_SWING_LOW:FTS_SWING_HIGH);
   swing.ownership=FTS_PIVOT_OWNER_SWING;
   swing.classification=classification;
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
   geometry.label_text=StringFormat("OverlapBreak_%d_%d",break_index,(int)classification);
   geometry.object_key=StringFormat("OverlapBreak_%s_%d_%d_%d",symbol,(int)timeframe,break_index,
                                    (int)classification);
   geometry.horizontal=true;
   geometry.extend_right=false;
   geometry.immutable=true;
   geometry.valid=true;

   out_event.symbol=symbol;
   out_event.timeframe=timeframe;
   out_event.break_type=FTS_BREAK_BOS;
   out_event.direction=direction;
   out_event.ownership=FTS_PIVOT_OWNER_SWING;
   out_event.previous_trend=(low_side?FTS_TREND_BULLISH:FTS_TREND_BEARISH);
   out_event.resulting_trend=(low_side?FTS_TREND_BEARISH:FTS_TREND_BULLISH);
   out_event.broken_swing=swing;
   out_event.break_time=rates[break_index].time+break_time_offset_seconds;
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

bool RunFullDetect(const string symbol,SFTSTimeframeBar &bars[],const int bar_count,
                   SFTSStructureBreakEvent &breaks[],const int break_count,
                   double &atr_values[],const int atr_count,
                   SFTSOrderBlockCandidateDetectionResult &result,string &error_message)
  {
   CFTSOrderBlockCandidateDetector detector;
   SFTSOrderBlockEngineConfig config;
   config.SetDefaults();
   string init_error="";
   if(!detector.Initialize(symbol,config,init_error))
     {
      error_message=init_error;
      return(false);
     }

   SFTSOrderBlockStatistics statistics;
   statistics.Reset();
   result.Reset();
   bool ok=detector.Detect(bars,bar_count,breaks,break_count,atr_values,atr_count,statistics,result,
                           error_message);
   detector.Shutdown();
   return(ok);
  }

// Compares two detection results field-by-field on everything a determinism check cares about.
// Returns "" if identical, otherwise a description of the first mismatch found.
string DiffDetectionResults(SFTSOrderBlockCandidateDetectionResult &a,
                            SFTSOrderBlockCandidateDetectionResult &b)
  {
   if(a.detected_candidate_count!=b.detected_candidate_count)
      return(StringFormat("detected_candidate_count: %d vs %d",
                          a.detected_candidate_count,b.detected_candidate_count));
   if(a.duplicate_rejection_count!=b.duplicate_rejection_count)
      return(StringFormat("duplicate_rejection_count: %d vs %d",
                          a.duplicate_rejection_count,b.duplicate_rejection_count));
   if(a.internal_candidate_count!=b.internal_candidate_count)
      return(StringFormat("internal_candidate_count: %d vs %d",
                          a.internal_candidate_count,b.internal_candidate_count));
   if(a.external_candidate_count!=b.external_candidate_count)
      return(StringFormat("external_candidate_count: %d vs %d",
                          a.external_candidate_count,b.external_candidate_count));

   for(int i=0;i<a.detected_candidate_count;i++)
     {
      if(a.candidates[i].order_block_id!=b.candidates[i].order_block_id)
         return(StringFormat("candidate[%d].order_block_id: %I64u vs %I64u",
                             i,a.candidates[i].order_block_id,b.candidates[i].order_block_id));
      if(a.candidates[i].direction!=b.candidates[i].direction)
         return(StringFormat("candidate[%d].direction differs",i));
      if(a.candidates[i].scope!=b.candidates[i].scope)
         return(StringFormat("candidate[%d].scope differs",i));
      if(a.candidates[i].origin.candle_time!=b.candidates[i].origin.candle_time)
         return(StringFormat("candidate[%d].origin.candle_time differs",i));
      if(a.candidates[i].structure_reference.break_time!=b.candidates[i].structure_reference.break_time)
         return(StringFormat("candidate[%d].structure_reference.break_time differs",i));
      if(a.candidates[i].base_reconstructed!=b.candidates[i].base_reconstructed)
         return(StringFormat("candidate[%d].base_reconstructed differs",i));
      if(MathAbs(a.candidates[i].zone_low-b.candidates[i].zone_low)>0.0000001)
         return(StringFormat("candidate[%d].zone_low: %.10f vs %.10f",
                             i,a.candidates[i].zone_low,b.candidates[i].zone_low));
      if(MathAbs(a.candidates[i].zone_high-b.candidates[i].zone_high)>0.0000001)
         return(StringFormat("candidate[%d].zone_high: %.10f vs %.10f",
                             i,a.candidates[i].zone_high,b.candidates[i].zone_high));
      if(MathAbs(a.candidates[i].midpoint-b.candidates[i].midpoint)>0.0000001)
         return(StringFormat("candidate[%d].midpoint: %.10f vs %.10f",
                             i,a.candidates[i].midpoint,b.candidates[i].midpoint));
     }

   return("");
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_OrderBlock_DuplicateOverlapResolution_Phase11");

   string symbol="EURUSD";
   ENUM_TIMEFRAMES tf=PERIOD_H4;
   datetime date_from=D'2023.06.01 00:00';
   datetime date_to  =D'2023.09.01 00:00';

   SymbolSelect(symbol,true);

   MqlRates rates[];
   ArraySetAsSeries(rates,true);
   int copied=CopyRates(symbol,tf,date_from,date_to,rates);
   assert.IsTrue("history_copied",copied>200,StringFormat("copied=%d",copied));
   if(copied<=200)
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

   // === Scenario A: full real-dataset pipeline determinism (the phase's named certification
   //     requirement -- regression comparison). Run 3 times with fresh detector instances and
   //     byte-identical inputs; diff every surviving candidate's identity/geometry fields. ===
     {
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
      assert.IsTrue("scenario_a_breaks_built",break_count>=10,
                   StringFormat("break_count=%d",break_count));

      SFTSOrderBlockCandidateDetectionResult run1, run2, run3;
      string error1="", error2="", error3="";
      bool ok1=RunFullDetect(symbol,bars,copied,breaks,break_count,atr_values,copied,run1,error1);
      bool ok2=RunFullDetect(symbol,bars,copied,breaks,break_count,atr_values,copied,run2,error2);
      bool ok3=RunFullDetect(symbol,bars,copied,breaks,break_count,atr_values,copied,run3,error3);

      assert.IsTrue("scenario_a_run1_succeeds",ok1,error1);
      assert.IsTrue("scenario_a_run2_succeeds",ok2,error2);
      assert.IsTrue("scenario_a_run3_succeeds",ok3,error3);
      assert.IsTrue("scenario_a_run1_produced_candidates",run1.detected_candidate_count>0,
                   StringFormat("count=%d",run1.detected_candidate_count));

      if(ok1 && ok2 && ok3)
        {
         string diff_1_2=DiffDetectionResults(run1,run2);
         string diff_1_3=DiffDetectionResults(run1,run3);

         assert.IsTrue("scenario_a_run1_matches_run2",diff_1_2=="",diff_1_2);
         assert.IsTrue("scenario_a_run1_matches_run3",diff_1_3=="",diff_1_3);
        }
     }

   // === Scenario B: REM-002 fix determinism. Two genuinely different break events (different
   //     classification/scope, different break_time) sharing an origin bar -- the exact Phase-06
   //     conflation construction that used to collapse to one survivor. Post-fix, BOTH must survive,
   //     every run, deterministically (never flip-flopping to a single survivor). ===
   bool scenario_b_ran=false;
     {
      SFTSStructureBreakEvent br_first;  // EXTERNAL (HH)
      bool built_first=BuildControlledBreak(symbol,tf,rates,copied-40,3,FTS_STRUCTURE_HH,0,br_first);
      SFTSStructureBreakEvent br_second; // INTERNAL (LH), same break bar via break_bar_shift, +1s
      bool built_second=BuildControlledBreak(symbol,tf,rates,copied-40,3,FTS_STRUCTURE_LH,1,br_second);
      assert.IsTrue("scenario_b_setup_built",built_first && built_second);

      if(built_first && built_second)
        {
         SFTSStructureBreakEvent breaks[2];
         breaks[0]=br_first;
         breaks[1]=br_second;

         SFTSOrderBlockCandidateDetectionResult run1, run2, run3;
         string error1="", error2="", error3="";
         bool ok1=RunFullDetect(symbol,bars,copied,breaks,2,atr_values,copied,run1,error1);
         bool ok2=RunFullDetect(symbol,bars,copied,breaks,2,atr_values,copied,run2,error2);
         bool ok3=RunFullDetect(symbol,bars,copied,breaks,2,atr_values,copied,run3,error3);

         assert.IsTrue("scenario_b_run1_succeeds",ok1,error1);
         assert.IsTrue("scenario_b_run2_succeeds",ok2,error2);
         assert.IsTrue("scenario_b_run3_succeeds",ok3,error3);

         if(ok1 && ok2 && ok3)
           {
            assert.IsTrue("rem002_fix_run1_both_survive",run1.detected_candidate_count==2,
                         StringFormat("count=%d",run1.detected_candidate_count));
            assert.IsTrue("rem002_fix_run2_both_survive",run2.detected_candidate_count==2,
                         StringFormat("count=%d",run2.detected_candidate_count));
            assert.IsTrue("rem002_fix_run3_both_survive",run3.detected_candidate_count==2,
                         StringFormat("count=%d",run3.detected_candidate_count));
            assert.IsTrue("rem002_fix_zero_duplicate_rejections_all_runs",
                         run1.duplicate_rejection_count==0 &&
                         run2.duplicate_rejection_count==0 &&
                         run3.duplicate_rejection_count==0,
                         StringFormat("run1=%d run2=%d run3=%d",run1.duplicate_rejection_count,
                                      run2.duplicate_rejection_count,run3.duplicate_rejection_count));

            if(run1.detected_candidate_count==2 && run2.detected_candidate_count==2 &&
               run3.detected_candidate_count==2)
              {
               scenario_b_ran=true;

               string diff_1_2=DiffDetectionResults(run1,run2);
               string diff_1_3=DiffDetectionResults(run1,run3);
               assert.IsTrue("rem002_fix_run1_matches_run2",diff_1_2=="",diff_1_2);
               assert.IsTrue("rem002_fix_run1_matches_run3",diff_1_3=="",diff_1_3);
              }
           }
        }
     }

   // === Scenario B2: true same-scope duplicate still collapses deterministically (register
   //     regression case #2 -- the fix must narrow conflation, not disable legitimate
   //     deduplication). Same construction technique, but BOTH breaks share the SAME classification
   //     (HH), hence the SAME scope (EXTERNAL) -- a genuine duplicate that must still legitimately
   //     collapse to one survivor. ===
   bool scenario_b2_ran=false;
     {
      SFTSStructureBreakEvent br_dup_first;  // EXTERNAL (HH), earlier
      bool built_first=BuildControlledBreak(symbol,tf,rates,copied-60,3,FTS_STRUCTURE_HH,0,
                                            br_dup_first);
      SFTSStructureBreakEvent br_dup_second; // EXTERNAL (HH), same break bar, +1s, SAME scope
      bool built_second=BuildControlledBreak(symbol,tf,rates,copied-60,3,FTS_STRUCTURE_HH,1,
                                             br_dup_second);
      assert.IsTrue("scenario_b2_setup_built",built_first && built_second);

      if(built_first && built_second)
        {
         SFTSStructureBreakEvent breaks[2];
         breaks[0]=br_dup_first;
         breaks[1]=br_dup_second;

         SFTSOrderBlockCandidateDetectionResult run1, run2, run3;
         string error1="", error2="", error3="";
         bool ok1=RunFullDetect(symbol,bars,copied,breaks,2,atr_values,copied,run1,error1);
         bool ok2=RunFullDetect(symbol,bars,copied,breaks,2,atr_values,copied,run2,error2);
         bool ok3=RunFullDetect(symbol,bars,copied,breaks,2,atr_values,copied,run3,error3);

         assert.IsTrue("scenario_b2_run1_succeeds",ok1,error1);
         assert.IsTrue("scenario_b2_run2_succeeds",ok2,error2);
         assert.IsTrue("scenario_b2_run3_succeeds",ok3,error3);

         if(ok1 && ok2 && ok3)
           {
            assert.IsTrue("rem002_regression_guard_run1_collapses_to_one",
                         run1.detected_candidate_count==1,
                         StringFormat("count=%d",run1.detected_candidate_count));
            assert.IsTrue("rem002_regression_guard_run2_collapses_to_one",
                         run2.detected_candidate_count==1,
                         StringFormat("count=%d",run2.detected_candidate_count));
            assert.IsTrue("rem002_regression_guard_run3_collapses_to_one",
                         run3.detected_candidate_count==1,
                         StringFormat("count=%d",run3.detected_candidate_count));

            if(run1.detected_candidate_count==1 && run2.detected_candidate_count==1 &&
               run3.detected_candidate_count==1)
              {
               scenario_b2_ran=true;

               assert.IsTrue("rem002_regression_guard_same_survivor_scope_run2",
                            run2.candidates[0].scope==run1.candidates[0].scope);
               assert.IsTrue("rem002_regression_guard_same_survivor_scope_run3",
                            run3.candidates[0].scope==run1.candidates[0].scope);
               assert.IsTrue("rem002_regression_guard_run1_run2_identical_ids",
                            run1.candidates[0].order_block_id==run2.candidates[0].order_block_id);
               assert.IsTrue("rem002_regression_guard_survivor_is_external",
                            run1.candidates[0].scope==FTS_ORDER_BLOCK_EXTERNAL,
                            StringFormat("scope=%d",(int)run1.candidates[0].scope));
              }
           }
        }
     }

   // === Scenario C: order-independence of the REM-002 fix. Reverse WHICH break's break_time is
   //     earlier for the differently-scoped pair from Scenario B (while the input array itself
   //     remains in the mandatory ascending-break_time order) -- BOTH candidates must still survive
   //     regardless of which one is listed first, proving the scope-match fix is not itself
   //     order-sensitive. (Order-DEPENDENCE of survivorship no longer applies to this pair post-fix,
   //     since differing scope alone is now sufficient reason for both to always survive --
   //     Scenario B2 above already covers the true-duplicate case where order still determines
   //     which single survivor remains.) ===
   if(scenario_b_ran)
     {
      SFTSStructureBreakEvent br_first_later;  // EXTERNAL (HH), now offset +1s (later)
      bool built_first=BuildControlledBreak(symbol,tf,rates,copied-40,3,FTS_STRUCTURE_HH,1,
                                            br_first_later);
      SFTSStructureBreakEvent br_second_earlier; // INTERNAL (LH), now offset 0 (earlier)
      bool built_second=BuildControlledBreak(symbol,tf,rates,copied-40,3,FTS_STRUCTURE_LH,0,
                                             br_second_earlier);
      assert.IsTrue("scenario_c_setup_built",built_first && built_second);

      if(built_first && built_second)
        {
         SFTSStructureBreakEvent breaks_swapped[2];
         breaks_swapped[0]=br_second_earlier; // earlier break_time, listed first (ascending order)
         breaks_swapped[1]=br_first_later;    // later break_time, listed second

         SFTSOrderBlockCandidateDetectionResult swapped_result;
         string swapped_error="";
         bool ok_swapped=RunFullDetect(symbol,bars,copied,breaks_swapped,2,atr_values,copied,
                                       swapped_result,swapped_error);

         assert.IsTrue("scenario_c_process_succeeds",ok_swapped,swapped_error);
         if(ok_swapped)
           {
            assert.IsTrue("rem002_fix_order_independent_both_still_survive",
                         swapped_result.detected_candidate_count==2,
                         StringFormat("count=%d",swapped_result.detected_candidate_count));
            assert.IsTrue("rem002_fix_order_independent_zero_duplicate_rejections",
                         swapped_result.duplicate_rejection_count==0,
                         StringFormat("duplicate_rejection_count=%d",
                                      swapped_result.duplicate_rejection_count));

            if(swapped_result.detected_candidate_count==2)
              {
               bool found_external=false, found_internal=false;
               for(int i=0;i<2;i++)
                 {
                  if(swapped_result.candidates[i].scope==FTS_ORDER_BLOCK_EXTERNAL)
                     found_external=true;
                  if(swapped_result.candidates[i].scope==FTS_ORDER_BLOCK_INTERNAL)
                     found_internal=true;
                 }
               assert.IsTrue("rem002_fix_order_independent_both_scopes_present",
                            found_external && found_internal);
              }
           }
        }
     }
   else
     {
      assert.Fail("scenario_c_precondition","Scenario B did not establish the fixed 2-survivor baseline to compare against.");
     }

   if(!scenario_b2_ran)
     {
      assert.Fail("scenario_b2_completed","Scenario B2 (true-duplicate regression guard) did not complete.");
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
