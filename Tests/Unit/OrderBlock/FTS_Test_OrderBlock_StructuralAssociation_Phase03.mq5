#property strict
#property script_show_confirm false

// Program 9, Phase 03 — Structural Association Audit: permanent runtime evidence.
//
// Exercises the real, public CFTSOrderBlockCandidateDetector::Detect() and
// CFTSOrderBlockConfirmationEngine::Confirm() entry points -- not reimplementations -- against
// controlled SFTSStructureBreakEvent inputs built on real EURUSD H4 price data
// (2023.06.01-2023.09.01, same fixed dataset used throughout Program 9).
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - bullish BOS, bearish BOS, bullish CHOCH, bearish CHOCH candidate production and class mapping
//   - direction-mismatch defensive rejection (via CFTSOrderBlockConfirmationEngine::Confirm())
//   - stale/out-of-window structure reference rejection (individual, not batch-wide)
//   - invalid chronological sequence (whole-batch rejection)
//   - missing committed provenance (unconfirmed break rejection)
//   - duplicate break reference collapsing (ContainsDuplicateCandidate)
//   - multiple distinct candidates legitimately coexisting from distinct breaks
//   - determinism/parity across two independent Detect() calls on identical input (the closest
//     available proxy for "warm-up vs. live parity", since OrderBlock/FTS_OrderBlockEngine.mqh has
//     no separate warm-up/reconstruction code path at all -- confirmed by static trace: no match
//     for "WarmUp"/"Bootstrap"/"Backfill"/"Rebuild" anywhere in the file, and the one schema field
//     that could carry such a distinction, SFTSCommittedOrderBlockEvent.historical_reconstruction,
//     is hard-assigned "false" unconditionally at its only write site (line 16456) -- i.e. dead for
//     this purpose. There is exactly one code path, so this test proves parity of that one path
//     with itself rather than parity between two genuinely different implementations.
//
// STATIC CODE-TRACE CONCLUSIONS (not independently re-verified by this file; see
// Phase01-Final-Deliverable.md and Phase03-StructuralAssociation-Report.md for the full trace):
//   - eligibility is limited to FTS_BREAK_BOS/FTS_BREAK_CHOCH (FTSValidateOrderBlockStructureReference,
//     FTS_OrderBlockEngine.mqh line 2490; FTSValidateStructureBreakEvent,
//     FTS_MarketStructureEngine.mqh line 3597)
//   - Order Block only ever receives already-committed Market Structure breaks in production, because
//     CFTSMarketStructureEngine::CopyBreaks() (FTS_MarketStructureEngine.mqh line 9923) returns
//     m_persistent_breaks, Market Structure's own committed store -- not exercised end-to-end here
//     because that requires the full 6-engine coordinator, confirmed infeasible to wire live in this
//     project (same constraint relied on throughout Program 9)
//   - all 4 public Detect() overloads delegate to the same canonical implementation; none bypasses
//     committed-provenance validation
//
// UNTESTED ASSUMPTIONS (explicitly flagged, not verified by any evidence in this program):
//   - that CFTSMarketStructureEngine's own internal commit logic never places a malformed or
//     out-of-sequence break into m_persistent_breaks (Order Block trusts this entirely; Market
//     Structure's own certification is out of this program's scope)
//   - real-world frequency of the "stale reference" and "invalid sequence" conditions in live
//     operation (this test proves the code's reaction to them, not how often they occur)

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh>

// Builds one fully-schema-valid SFTSStructureBreakEvent anchored at rates[break_index], with the
// direction/break_type explicitly controlled by the caller (not derived from natural price action),
// so all four BOS/CHOCH x bullish/bearish combinations can be constructed deterministically from a
// fixed dataset that may not naturally contain all four. All other fields are populated to pass
// FTSValidateStructureBreakEvent() cleanly, matching the real validation contract exactly.
bool BuildControlledBreak(
   const string symbol,const ENUM_TIMEFRAMES timeframe,const MqlRates &rates[],
   const int break_index,const int swing_offset,
   const ENUM_FTS_BREAK_TYPE break_type,const ENUM_FTS_BREAK_DIRECTION direction,
   const bool confirmed,const bool force_pre_swing_break_time,
   SFTSStructureBreakEvent &out_event)
  {
   out_event.Reset();

   const int swing_index=break_index+swing_offset;
   if(swing_index>=ArraySize(rates) || break_index<0 || break_index>=ArraySize(rates))
      return(false);

   const bool bullish=(direction==FTS_BREAK_DIRECTION_BULLISH);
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
   geometry.label_text=StringFormat("CtrlBreak_%d_%d",break_index,(int)break_type);
   geometry.object_key=StringFormat("CtrlBreak_%s_%d_%d_%d",symbol,(int)timeframe,break_index,(int)break_type);
   geometry.horizontal=true;
   geometry.extend_right=false;
   geometry.immutable=true;
   geometry.valid=true;

   out_event.symbol=symbol;
   out_event.timeframe=timeframe;
   out_event.break_type=break_type;
   out_event.direction=direction;
   out_event.ownership=FTS_PIVOT_OWNER_SWING;
   out_event.previous_trend=(bullish?FTS_TREND_BEARISH:FTS_TREND_BULLISH);
   out_event.resulting_trend=(bullish?FTS_TREND_BULLISH:FTS_TREND_BEARISH);
   out_event.broken_swing=swing;
   out_event.break_time=(force_pre_swing_break_time?swing.time-60:rates[break_index].time);
   out_event.break_bar_shift=break_index+1;
   out_event.broken_level=broken_level;
   out_event.confirmation_price=confirmation_price;
   out_event.penetration_distance=MathAbs(confirmation_price-broken_level);
   out_event.geometry=geometry;
   out_event.close_confirmed=true;
   out_event.wick_confirmed=true;
   out_event.confirmed=confirmed;
   out_event.valid=true;
   return(true);
  }

struct SFTSTestBreakCase
  {
   ENUM_FTS_BREAK_TYPE      break_type;
   ENUM_FTS_BREAK_DIRECTION direction;
   string                   name;
  };

CFTSOrderBlockCandidateDetector g_detector;

bool RunDetect(
   SFTSTimeframeBar &bars[],const int bar_count,
   SFTSStructureBreakEvent &breaks[],const int break_count,
   double &atr_values[],const int atr_count,
   SFTSOrderBlockCandidateDetectionResult &result,string &error_message)
  {
   SFTSOrderBlockStatistics statistics;
   statistics.Reset();
   result.Reset();
   return(g_detector.Detect(bars,bar_count,breaks,break_count,atr_values,atr_count,
                            statistics,result,error_message));
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_OrderBlock_StructuralAssociation_Phase03");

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

   SFTSOrderBlockEngineConfig config;
   config.SetDefaults();

   string init_error="";
   assert.IsTrue("detector_initialized",g_detector.Initialize(symbol,config,init_error),init_error);

   // --- Scenarios 1-4: bullish/bearish BOS/CHOCH candidate production and class mapping. ---
   {
      SFTSTestBreakCase cases[4];
      cases[0].break_type=FTS_BREAK_BOS;   cases[0].direction=FTS_BREAK_DIRECTION_BULLISH; cases[0].name="bullish_bos";
      cases[1].break_type=FTS_BREAK_BOS;   cases[1].direction=FTS_BREAK_DIRECTION_BEARISH; cases[1].name="bearish_bos";
      cases[2].break_type=FTS_BREAK_CHOCH; cases[2].direction=FTS_BREAK_DIRECTION_BULLISH; cases[2].name="bullish_choch";
      cases[3].break_type=FTS_BREAK_CHOCH; cases[3].direction=FTS_BREAK_DIRECTION_BEARISH; cases[3].name="bearish_choch";

      for(int c=0;c<4;c++)
        {
         SFTSStructureBreakEvent one_break;
         bool built=BuildControlledBreak(symbol,tf,rates,copied-30,3,
                                         cases[c].break_type,cases[c].direction,
                                         true,false,one_break);
         assert.IsTrue(cases[c].name+"_built",built);
         if(!built) continue;

         SFTSStructureBreakEvent breaks[1];
         breaks[0]=one_break;

         SFTSOrderBlockCandidateDetectionResult result;
         string detect_error="";
         bool ok=RunDetect(bars,copied,breaks,1,atr_values,copied,result,detect_error);

         assert.IsTrue(cases[c].name+"_detect_succeeds",ok,detect_error);
         if(!ok) continue;

         assert.IsTrue(cases[c].name+"_one_candidate_produced",result.detected_candidate_count==1,
                       StringFormat("count=%d",result.detected_candidate_count));

         if(result.detected_candidate_count==1)
           {
            SFTSOrderBlock cand=result.candidates[0];

            const ENUM_FTS_ORDER_BLOCK_DIRECTION expected_direction=
               (cases[c].direction==FTS_BREAK_DIRECTION_BULLISH?FTS_ORDER_BLOCK_BULLISH:FTS_ORDER_BLOCK_BEARISH);

            assert.IsTrue(cases[c].name+"_direction_correct",cand.direction==expected_direction);

            assert.IsTrue(cases[c].name+"_structure_reference_break_type_correct",
                         cand.structure_reference.break_type==cases[c].break_type);

            const ENUM_FTS_ORDER_BLOCK_CLASS expected_class=
               (cases[c].break_type==FTS_BREAK_CHOCH?FTS_ORDER_BLOCK_REVERSAL:FTS_ORDER_BLOCK_CONTINUATION);

            assert.IsTrue(cases[c].name+"_block_class_matches_break_type",
                         cand.block_class==expected_class,
                         StringFormat("block_class=%d expected=%d",(int)cand.block_class,(int)expected_class));

            assert.IsTrue(cases[c].name+"_structure_reference_valid_and_confirmed",
                         cand.structure_reference.valid && cand.structure_reference.confirmed);
           }
        }
   }

   // --- Scenario 5: direction mismatch -- defensive rejection at the confirmation stage. ---
   // Not reachable via the normal candidate-detection pipeline (ResolveDirection() always derives
   // candidate.direction consistently from the break), so this directly mutates a real, validly
   // detected candidate's own direction field post-hoc to simulate corrupted/inconsistent state,
   // then verifies the defensive check (HasValidStructureConfirmation()) genuinely rejects it via
   // the real, public Confirm() entry point.
   {
      SFTSStructureBreakEvent one_break;
      bool built=BuildControlledBreak(symbol,tf,rates,copied-30,3,
                                      FTS_BREAK_BOS,FTS_BREAK_DIRECTION_BULLISH,true,false,one_break);
      assert.IsTrue("mismatch_setup_built",built);

      SFTSStructureBreakEvent breaks[1];
      breaks[0]=one_break;

      SFTSOrderBlockCandidateDetectionResult result;
      string detect_error="";
      bool ok=RunDetect(bars,copied,breaks,1,atr_values,copied,result,detect_error);
      assert.IsTrue("mismatch_setup_detect_succeeds",ok,detect_error);

      if(ok && result.detected_candidate_count==1)
        {
         SFTSOrderBlock mismatched=result.candidates[0];
         mismatched.direction=FTS_ORDER_BLOCK_BEARISH;
         mismatched.origin.block_direction=FTS_ORDER_BLOCK_BEARISH;
         mismatched.origin.bearish_candle=false;
         mismatched.origin.bullish_candle=true;
         mismatched.displacement.direction=FTS_ORDER_BLOCK_BEARISH;
         // proximal/distal are direction-relative labels over the same fixed zone_low/zone_high;
         // swapping them keeps the ordering rule FTSValidateOrderBlock() enforces
         // (bearish requires distal>=proximal, the mirror of the bullish rule) satisfied without
         // recomputing zone geometry.
         const double swap_temp=mismatched.proximal_level;
         mismatched.proximal_level=mismatched.distal_level;
         mismatched.distal_level=swap_temp;
         // structure_reference.break_direction is deliberately left at its original BULLISH value,
         // so direction/origin/displacement/zone-geometry (including every self-consistency
         // invariant FTSValidateOrderBlock() enforces among them) agree with each other but disagree
         // with the structure reference -- isolating exactly the mismatch
         // HasValidStructureConfirmation() is designed to catch.

         SFTSOrderBlock candidates_array[1];
         candidates_array[0]=mismatched;

         SFTSOrderBlockEngineConfig mismatch_config;
         mismatch_config.SetDefaults();
         mismatch_config.confirmation_mode=FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY;

         CFTSOrderBlockConfirmationEngine confirm_engine;
         string confirm_init_error="";
         assert.IsTrue("mismatch_confirm_engine_initialized",
                      confirm_engine.Initialize(symbol,mismatch_config,confirm_init_error),
                      confirm_init_error);

         SFTSLiquiditySweep empty_liq[];
         SFTSCommittedLiquidityEvent empty_committed[];
         SFTSOrderBlockStatistics stats;
         stats.Reset();
         SFTSOrderBlockConfirmationResult confirm_result;
         confirm_result.Reset();
         string confirm_error="";

         bool confirm_ok=confirm_engine.Confirm(candidates_array,1,empty_liq,0,empty_committed,0,
                                                stats,confirm_result,confirm_error);
         confirm_engine.Shutdown();

         assert.IsTrue("mismatch_confirm_call_succeeded",confirm_ok,confirm_error);
         if(confirm_ok)
           {
            assert.IsTrue("mismatch_candidate_rejected",confirm_result.accepted_candidate_count==0,
                         StringFormat("accepted=%d",confirm_result.accepted_candidate_count));
            assert.IsTrue("mismatch_rejected_for_no_structure",
                         confirm_result.no_structure_rejection_count==1,
                         StringFormat("no_structure_rejection_count=%d",
                                      confirm_result.no_structure_rejection_count));
           }
        }
     }

   // --- Scenario 6: stale/out-of-window reference -- individually rejected, not batch-poisoning. ---
   {
      SFTSStructureBreakEvent valid_break;
      bool built_valid=BuildControlledBreak(symbol,tf,rates,copied-40,3,
                                            FTS_BREAK_BOS,FTS_BREAK_DIRECTION_BULLISH,true,false,valid_break);
      assert.IsTrue("stale_valid_break_built",built_valid);

      SFTSStructureBreakEvent stale_break=valid_break;
      // Both break_time and broken_swing.time are moved together, preserving their required
      // internal ordering (break_time later than swing time), so this fails ONLY at the
      // window-membership check (FindBreakBarIndex), not at FTSValidateStructureBreakEvent's
      // internal-consistency gate (which would poison the whole batch -- see scenario 7/8).
      stale_break.broken_swing.time=D'1998.01.01 00:00';
      stale_break.break_time=D'1999.01.01 00:00'; // outside the supplied bars[] window entirely
      stale_break.break_bar_shift=999999;          // cannot coincidentally match any real bar's shift

      SFTSStructureBreakEvent breaks[2];
      // Chronological order required by ValidateInputs(): stale (oldest) first, valid break second.
      breaks[0]=stale_break;
      breaks[1]=valid_break;

      SFTSOrderBlockCandidateDetectionResult result;
      string detect_error="";
      bool ok=RunDetect(bars,copied,breaks,2,atr_values,copied,result,detect_error);

      assert.IsTrue("stale_detect_succeeds",ok,detect_error);
      if(ok)
        {
         assert.IsTrue("stale_entry_individually_rejected_not_batch_wide",
                      result.detected_candidate_count==1 && result.rejected_origin_count>=1,
                      StringFormat("count=%d rejected_origin=%d",
                                   result.detected_candidate_count,result.rejected_origin_count));
        }
   }

   // --- Scenario 7: invalid chronological sequence -- whole-batch rejection. ---
   {
      // rates[] uses ArraySetAsSeries(true): index 0 = newest. copied-30 is a HIGHER raw index than
      // copied-60, so bars[copied-30] is OLDER (smaller break_time) than bars[copied-60] (NEWER,
      // larger break_time). Placing the newer one first forces a descending, non-chronological
      // sequence.
      SFTSStructureBreakEvent older_break;
      bool built1=BuildControlledBreak(symbol,tf,rates,copied-30,3,
                                       FTS_BREAK_BOS,FTS_BREAK_DIRECTION_BULLISH,true,false,older_break);
      SFTSStructureBreakEvent newer_break;
      bool built2=BuildControlledBreak(symbol,tf,rates,copied-60,3,
                                       FTS_BREAK_BOS,FTS_BREAK_DIRECTION_BULLISH,true,false,newer_break);
      assert.IsTrue("sequence_setup_built",built1 && built2);

      SFTSStructureBreakEvent breaks[2];
      breaks[0]=newer_break;  // larger break_time supplied first
      breaks[1]=older_break;  // smaller break_time supplied second -- violates non-decreasing order

      SFTSOrderBlockCandidateDetectionResult result;
      string detect_error="";
      bool ok=RunDetect(bars,copied,breaks,2,atr_values,copied,result,detect_error);

      assert.IsTrue("sequence_whole_batch_rejected",!ok);
      assert.IsTrue("sequence_error_message_identifies_chronology",
                   StringFind(detect_error,"chronological")>=0,detect_error);
   }

   // --- Scenario 8: missing committed provenance -- unconfirmed break rejected. ---
   {
      SFTSStructureBreakEvent unconfirmed_break;
      bool built=BuildControlledBreak(symbol,tf,rates,copied-30,3,
                                      FTS_BREAK_BOS,FTS_BREAK_DIRECTION_BULLISH,false,false,unconfirmed_break);
      assert.IsTrue("unconfirmed_setup_built",built);

      SFTSStructureBreakEvent breaks[1];
      breaks[0]=unconfirmed_break;

      SFTSOrderBlockCandidateDetectionResult result;
      string detect_error="";
      bool ok=RunDetect(bars,copied,breaks,1,atr_values,copied,result,detect_error);

      assert.IsTrue("unconfirmed_whole_batch_rejected",!ok);
      assert.IsTrue("unconfirmed_error_message_identifies_confirmation",
                   StringFind(detect_error,"not confirmed")>=0,detect_error);
   }

   // --- Scenario 9: duplicate break reference -- second occurrence collapses to a duplicate. ---
   {
      SFTSStructureBreakEvent one_break;
      bool built=BuildControlledBreak(symbol,tf,rates,copied-30,3,
                                      FTS_BREAK_BOS,FTS_BREAK_DIRECTION_BULLISH,true,false,one_break);
      assert.IsTrue("duplicate_setup_built",built);

      SFTSStructureBreakEvent breaks[2];
      breaks[0]=one_break;
      breaks[1]=one_break; // identical break supplied twice

      SFTSOrderBlockCandidateDetectionResult result;
      string detect_error="";
      bool ok=RunDetect(bars,copied,breaks,2,atr_values,copied,result,detect_error);

      assert.IsTrue("duplicate_detect_succeeds",ok,detect_error);
      if(ok)
        {
         assert.IsTrue("duplicate_collapses_to_one_candidate",
                      result.detected_candidate_count==1 && result.duplicate_rejection_count>=1,
                      StringFormat("count=%d duplicate_rejections=%d",
                                   result.detected_candidate_count,result.duplicate_rejection_count));
        }
   }

   // --- Scenario 10: multiple distinct candidates legitimately coexist from distinct breaks. ---
   {
      // Both use the same BOS+BULLISH combination already proven reliable in scenarios 1-4 and 9
      // (direction/type declared explicitly, independent of natural price action). Whether a given
      // break_index's REAL OHLC data around it happens to yield a qualifying origin/displacement
      // (ATR ratio, body ratio thresholds) is data-dependent and not directly controlled by the
      // declared direction/type, so candidate second-break indices are probed individually first
      // (each confirmed to independently yield exactly 1 candidate alone) rather than guessed, to
      // keep this test robust to the specific fixed dataset's real price action.
      SFTSStructureBreakEvent break_a;
      bool built_a=BuildControlledBreak(symbol,tf,rates,copied-30,3,
                                        FTS_BREAK_BOS,FTS_BREAK_DIRECTION_BULLISH,true,false,break_a);
      assert.IsTrue("multi_break_a_built",built_a);

      int candidate_offsets[6]={150,180,210,240,270,300};
      int break_b_index=-1;
      SFTSStructureBreakEvent break_b;

      for(int oi=0;oi<6 && break_b_index<0;oi++)
        {
         SFTSStructureBreakEvent probe;
         if(!BuildControlledBreak(symbol,tf,rates,copied-candidate_offsets[oi],3,
                                  FTS_BREAK_BOS,FTS_BREAK_DIRECTION_BULLISH,true,false,probe))
            continue;

         SFTSStructureBreakEvent probe_breaks[1];
         probe_breaks[0]=probe;

         SFTSOrderBlockCandidateDetectionResult probe_result;
         string probe_error="";
         bool probe_ok=RunDetect(bars,copied,probe_breaks,1,atr_values,copied,probe_result,probe_error);

         if(probe_ok && probe_result.detected_candidate_count==1)
           {
            break_b=probe;
            break_b_index=candidate_offsets[oi];
           }
        }

      assert.IsTrue("multi_break_b_found",break_b_index>0,
                    "no probed offset independently yielded a qualifying candidate");
      if(break_b_index<=0) { g_detector.Shutdown(); CFTSTestResultReporter r; string re=""; r.Report(assert,re); return; }

      // copied-30 is a HIGHER raw index than copied-<offset>, so bars[copied-30] is OLDER (smaller
      // break_time); ordered ascending to satisfy the non-decreasing sequence rule.
      SFTSStructureBreakEvent breaks[2];
      breaks[0]=break_a; // older (smaller break_time) first
      breaks[1]=break_b; // newer (larger break_time) second

      SFTSOrderBlockCandidateDetectionResult result;
      string detect_error="";
      bool ok=RunDetect(bars,copied,breaks,2,atr_values,copied,result,detect_error);

      assert.IsTrue("multi_detect_succeeds",ok,detect_error);
      if(ok)
        {
         assert.IsTrue("multi_two_distinct_candidates_produced",result.detected_candidate_count==2,
                      StringFormat("count=%d",result.detected_candidate_count));

         if(result.detected_candidate_count==2)
           {
            assert.IsTrue("multi_candidates_reference_distinct_breaks",
                         result.candidates[0].structure_reference.break_time!=
                            result.candidates[1].structure_reference.break_time);
           }
        }
   }

   // --- Scenario 11: determinism/parity across two independent Detect() calls (same input). ---
   // The closest available proxy for "warm-up vs. live parity": OrderBlock has exactly one
   // detection code path (see header comment), so this proves that path's own self-consistency
   // rather than parity between two genuinely different implementations.
   {
      SFTSStructureBreakEvent break_a;
      bool built_a=BuildControlledBreak(symbol,tf,rates,copied-30,3,
                                        FTS_BREAK_BOS,FTS_BREAK_DIRECTION_BULLISH,true,false,break_a);
      SFTSStructureBreakEvent break_b;
      bool built_b=BuildControlledBreak(symbol,tf,rates,copied-90,3,
                                        FTS_BREAK_CHOCH,FTS_BREAK_DIRECTION_BEARISH,true,false,break_b);
      assert.IsTrue("parity_setup_built",built_a && built_b);

      SFTSStructureBreakEvent breaks[2];
      breaks[0]=break_a; // older (smaller break_time) first
      breaks[1]=break_b; // newer (larger break_time) second

      SFTSOrderBlockCandidateDetectionResult result_first;
      string error_first="";
      bool ok_first=RunDetect(bars,copied,breaks,2,atr_values,copied,result_first,error_first);

      SFTSOrderBlockCandidateDetectionResult result_second;
      string error_second="";
      bool ok_second=RunDetect(bars,copied,breaks,2,atr_values,copied,result_second,error_second);

      assert.IsTrue("parity_both_calls_succeed",ok_first && ok_second,error_first+" | "+error_second);

      if(ok_first && ok_second)
        {
         assert.IsTrue("parity_identical_candidate_count",
                      result_first.detected_candidate_count==result_second.detected_candidate_count);

         bool all_match=(result_first.detected_candidate_count==result_second.detected_candidate_count);
         for(int i=0;i<result_first.detected_candidate_count && all_match;i++)
           {
            if(result_first.candidates[i].structure_reference.break_time!=
                  result_second.candidates[i].structure_reference.break_time ||
               result_first.candidates[i].structure_reference.break_type!=
                  result_second.candidates[i].structure_reference.break_type ||
               result_first.candidates[i].structure_reference.break_direction!=
                  result_second.candidates[i].structure_reference.break_direction ||
               result_first.candidates[i].structure_reference.broken_level!=
                  result_second.candidates[i].structure_reference.broken_level)
               all_match=false;
           }
         assert.IsTrue("parity_identical_structure_reference_fields",all_match);
        }
   }

   g_detector.Shutdown();

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
