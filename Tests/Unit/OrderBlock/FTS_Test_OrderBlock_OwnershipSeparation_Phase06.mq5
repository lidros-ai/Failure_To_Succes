#property strict
#property script_show_confirm false

// Program 9, Phase 06 — Internal/Swing (External) Ownership Separation Audit: permanent runtime
// evidence.
//
// Terminology note: PGM-09's roadmap calls this "internal and swing" ownership, matching common
// SMC/ICT convention where "swing" (major) structure and "internal" (minor) structure are the two
// tiers. The production code's own enum is ENUM_FTS_ORDER_BLOCK_SCOPE {INTERNAL, EXTERNAL} --
// "EXTERNAL" in code is "swing" in the roadmap's terminology. This file uses the code's own names.
//
// REM-002 REMEDIATION UPDATE (2026-07-24): this file originally proved a scope-blind duplicate
// conflation defect in ContainsDuplicateCandidate() (Scenario 9 below). That defect (REM-002) has
// since been fixed: ContainsDuplicateCandidate(), FindPersistentBlockIndex(),
// BuildLifecycleInput()'s inline merge-dedup, and FTSValidateOrderBlockHistory() (a fourth site
// discovered during remediation) all now require matching `scope` before treating two candidates as
// duplicates. Scenario 9 is updated per the remediation register's required regression case #1 to
// assert the corrected behavior: both differently-scoped candidates now survive as distinct,
// correctly-scoped Order Blocks. See docs/order-block-certification/REM-002-Remediation-Report.md.
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - ResolveScope()'s classification->scope mapping for all 6 non-UNKNOWN
//     ENUM_FTS_STRUCTURE_CLASSIFICATION values, plus UNKNOWN itself (HH/LL/EQUAL_HIGH/EQUAL_LOW ->
//     EXTERNAL i.e. "swing"; HL/LH/UNKNOWN -> INTERNAL)
//   - internal_candidate_count/external_candidate_count tally correctly and sum to
//     detected_candidate_count on a real mixed-scope dataset
//   - THE REM-002 FIX: two candidates from genuinely different structural break events (different
//     structure_reference.break_time, different scope) that share the same origin bar and
//     near-identical zone geometry NOW both survive as distinct candidates, each with its own
//     correct scope, instead of being silently collapsed into one via the duplicate-rejection path
//
// STATIC CODE-TRACE CONCLUSIONS (not independently re-verified by this file; see
// Phase06-OwnershipSeparation-Report.md and REM-002-Remediation-Report.md for the full trace):
//   - scope has no behavioral effect anywhere in the engine except statistics tallying, the
//     IsScopeEnabled() detect_internal_blocks/detect_external_blocks gate (both default true), and
//     now the REM-002 dedup-key fix itself
//   - there is no dedicated query-facade method that filters by scope (no "GetInternalBlocks()" /
//     "GetExternalBlocks()" API), so no separate leak surface exists there
//   - FindPersistentBlockIndex() and BuildLifecycleInput() (both coordinator-level) now carry the
//     identical scope-aware fix as ContainsDuplicateCandidate(), by the same static reading, though
//     not independently re-tested here since they require the full 6-engine coordinator (confirmed
//     infeasible to wire live, same constraint as prior phases)
//
// UNTESTED ASSUMPTIONS (explicitly flagged, no evidence either way in this program):
//   - Whether this scope conflation would have occurred often enough in real, unconstructed market
//     data to matter in practice (this file proves the code's reaction to an engineered coincidence,
//     not its real-world frequency) -- now moot for correctness purposes, since the fix removes the
//     conflation regardless of frequency
//   - FindPersistentBlockIndex()'s and BuildLifecycleInput()'s own fixed behavior under this exact
//     scenario (not directly exercised; inferred from static trace only, since it requires the full
//     coordinator)

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh>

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

   // Classification determines which "side" of structure this swing point is: HH/LH/EQUAL_HIGH are
   // high-side points (require a SWING_HIGH broken_swing and, per FTSValidateStructureBreakEvent(),
   // a BULLISH break); HL/LL/EQUAL_LOW are low-side points (require SWING_LOW and a BEARISH break).
   // UNKNOWN is treated as high-side/BULLISH here, arbitrarily but validly.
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
   geometry.label_text=StringFormat("OwnBreak_%d_%d",break_index,(int)classification);
   geometry.object_key=StringFormat("OwnBreak_%s_%d_%d_%d",symbol,(int)timeframe,break_index,(int)classification);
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

bool RunSingleBreakDetect(
   const string symbol,SFTSTimeframeBar &bars[],const int bar_count,
   double &atr_values[],const int atr_count,
   const SFTSStructureBreakEvent &br,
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

   SFTSStructureBreakEvent breaks[1];
   breaks[0]=br;

   SFTSOrderBlockStatistics statistics;
   statistics.Reset();
   result.Reset();
   bool ok=detector.Detect(bars,bar_count,breaks,1,atr_values,atr_count,statistics,result,error_message);
   detector.Shutdown();
   return(ok);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_OrderBlock_OwnershipSeparation_Phase06");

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

   // --- Scenarios 1-7: classification -> scope mapping, one per non-UNKNOWN classification plus
   //     UNKNOWN itself, each at a well-separated break index. ---
   {
      struct SMapCase
        {
         ENUM_FTS_STRUCTURE_CLASSIFICATION classification;
         ENUM_FTS_ORDER_BLOCK_SCOPE        expected_scope;
         string                            name;
        };

      SMapCase cases[7];
      cases[0].classification=FTS_STRUCTURE_HH;        cases[0].expected_scope=FTS_ORDER_BLOCK_EXTERNAL; cases[0].name="hh";
      cases[1].classification=FTS_STRUCTURE_LL;        cases[1].expected_scope=FTS_ORDER_BLOCK_EXTERNAL; cases[1].name="ll";
      cases[2].classification=FTS_STRUCTURE_EQUAL_HIGH;cases[2].expected_scope=FTS_ORDER_BLOCK_EXTERNAL; cases[2].name="equal_high";
      cases[3].classification=FTS_STRUCTURE_EQUAL_LOW; cases[3].expected_scope=FTS_ORDER_BLOCK_EXTERNAL; cases[3].name="equal_low";
      cases[4].classification=FTS_STRUCTURE_HL;        cases[4].expected_scope=FTS_ORDER_BLOCK_INTERNAL; cases[4].name="hl";
      cases[5].classification=FTS_STRUCTURE_LH;        cases[5].expected_scope=FTS_ORDER_BLOCK_INTERNAL; cases[5].name="lh";
      cases[6].classification=FTS_STRUCTURE_UNKNOWN;   cases[6].expected_scope=FTS_ORDER_BLOCK_INTERNAL; cases[6].name="unknown";

      // copied-30 is reused for every case (each run through an independent single-break Detect()
      // call, so there is no cross-contamination) since Phase 03 already established it reliably
      // produces a qualifying candidate under both BULLISH and BEARISH declared directions.
      int base_indexes[7]={30,30,30,30,30,30,30};

      for(int c=0;c<7;c++)
        {
         SFTSStructureBreakEvent br;
         bool built=BuildControlledBreak(symbol,tf,rates,copied-base_indexes[c],3,
                                         cases[c].classification,0,br);
         assert.IsTrue(cases[c].name+"_built",built);
         if(!built) continue;

         SFTSOrderBlockCandidateDetectionResult result;
         string detect_error="";
         bool ok=RunSingleBreakDetect(symbol,bars,copied,atr_values,copied,br,result,detect_error);

         assert.IsTrue(cases[c].name+"_detect_succeeds",ok,detect_error);
         if(ok && result.detected_candidate_count==1)
           {
            assert.IsTrue(cases[c].name+"_scope_matches_expected",
                         result.candidates[0].scope==cases[c].expected_scope,
                         StringFormat("scope=%d expected=%d",
                                      (int)result.candidates[0].scope,(int)cases[c].expected_scope));
           }
         else
           {
            assert.Fail(cases[c].name+"_scope_matches_expected",
                       StringFormat("candidate not produced, count=%d",
                                    result.detected_candidate_count));
           }
        }
   }

   // --- Scenario 8: mixed internal+external dataset -- statistics tally correctly. ---
   {
      SFTSStructureBreakEvent br_external;
      bool built_e=BuildControlledBreak(symbol,tf,rates,copied-30,3,FTS_STRUCTURE_HH,0,br_external);
      assert.IsTrue("mixed_external_built",built_e);

      // Whether a given break_index's real OHLC data yields a qualifying origin/displacement is
      // data-dependent (see Phase 03's identical reasoning for its own multi-candidate scenario), so
      // the internal (LH) break's index is probed rather than guessed, using the same BULLISH
      // direction/high-side classification as the external candidate.
      int candidate_offsets[6]={90,150,210,270,330,390};
      int internal_offset=-1;
      SFTSStructureBreakEvent br_internal;

      for(int oi=0;oi<6 && internal_offset<0;oi++)
        {
         SFTSStructureBreakEvent probe;
         if(!BuildControlledBreak(symbol,tf,rates,copied-candidate_offsets[oi],3,
                                  FTS_STRUCTURE_LH,0,probe))
            continue;

         SFTSOrderBlockCandidateDetectionResult probe_result;
         string probe_error="";
         bool probe_ok=RunSingleBreakDetect(symbol,bars,copied,atr_values,copied,probe,
                                            probe_result,probe_error);

         if(probe_ok && probe_result.detected_candidate_count==1)
           {
            br_internal=probe;
            internal_offset=candidate_offsets[oi];
           }
        }

      assert.IsTrue("mixed_internal_found",internal_offset>0,
                    "no probed offset independently yielded a qualifying LH candidate");
      if(internal_offset<=0)
        {
         CFTSTestResultReporter reporter_early;
         string report_error_early="";
         reporter_early.Report(assert,report_error_early);
         return;
        }

      CFTSOrderBlockCandidateDetector detector;
      SFTSOrderBlockEngineConfig config;
      config.SetDefaults();
      string init_error="";
      assert.IsTrue("mixed_detector_initialized",detector.Initialize(symbol,config,init_error),init_error);

      // copied-30 is a HIGHER raw index than copied-<internal_offset>, so bars[copied-30]
      // (br_external) is OLDER (smaller break_time). Ordered ascending.
      SFTSStructureBreakEvent breaks[2];
      breaks[0]=br_external; // older (smaller break_time) first, ascending order
      breaks[1]=br_internal;

      SFTSOrderBlockStatistics statistics;
      statistics.Reset();
      SFTSOrderBlockCandidateDetectionResult result;
      result.Reset();
      string detect_error="";
      bool ok=detector.Detect(bars,copied,breaks,2,atr_values,copied,statistics,result,detect_error);
      detector.Shutdown();

      assert.IsTrue("mixed_detect_succeeds",ok,detect_error);
      if(ok)
        {
         assert.IsTrue("mixed_two_candidates",result.detected_candidate_count==2,
                      StringFormat("count=%d",result.detected_candidate_count));
         assert.IsTrue("mixed_counts_sum_to_total",
                      result.internal_candidate_count+result.external_candidate_count==
                         result.detected_candidate_count);
         assert.IsTrue("mixed_exactly_one_internal_one_external",
                      result.internal_candidate_count==1 && result.external_candidate_count==1,
                      StringFormat("internal=%d external=%d",
                                   result.internal_candidate_count,result.external_candidate_count));
        }
   }

   // --- Scenario 9: THE KEY TEST -- REM-002 fix, scope-aware conflation resolution. ---
   // Two breaks anchored to the IDENTICAL break bar (same break_bar_shift, so FindBreakBarIndex()
   // resolves both to the same break_bar_index) with the SAME required direction (both high-side
   // classifications -> BULLISH -> identical IsOpposingOriginBar() criteria, guaranteeing
   // FindOriginBarIndex() selects the identical origin bar and identical zone geometry for both) but
   // different classification (HH->EXTERNAL vs LH->INTERNAL) and a 1-second break_time offset (so
   // they are NOT byte-identical events, and the array remains in valid ascending chronological
   // order). Before the REM-002 fix, only one of these survived (this exact construction was the
   // original proof of the defect). After the fix, both must survive as distinct candidates.
   {
      SFTSStructureBreakEvent br_first;  // EXTERNAL (HH)
      bool built_first=BuildControlledBreak(symbol,tf,rates,copied-40,3,FTS_STRUCTURE_HH,0,br_first);
      SFTSStructureBreakEvent br_second; // INTERNAL (LH), same break bar via break_bar_shift, +1s
      bool built_second=BuildControlledBreak(symbol,tf,rates,copied-40,3,FTS_STRUCTURE_LH,1,br_second);
      assert.IsTrue("conflation_setup_built",built_first && built_second);

      // Confirm the two constructed breaks genuinely differ (different classification, different
      // break_time) before checking how detection handles them.
      assert.IsTrue("conflation_breaks_genuinely_differ",
                   br_first.broken_swing.classification!=br_second.broken_swing.classification &&
                   br_first.break_time!=br_second.break_time);

      CFTSOrderBlockCandidateDetector detector;
      SFTSOrderBlockEngineConfig config;
      config.SetDefaults();
      string init_error="";
      assert.IsTrue("conflation_detector_initialized",detector.Initialize(symbol,config,init_error),
                   init_error);

      SFTSStructureBreakEvent breaks[2];
      breaks[0]=br_first;  // earlier break_time
      breaks[1]=br_second; // +1 second, still ascending

      SFTSOrderBlockStatistics statistics;
      statistics.Reset();
      SFTSOrderBlockCandidateDetectionResult result;
      result.Reset();
      string detect_error="";
      bool ok=detector.Detect(bars,copied,breaks,2,atr_values,copied,statistics,result,detect_error);
      detector.Shutdown();

      assert.IsTrue("conflation_detect_succeeds",ok,detect_error);
      if(ok)
        {
         PrintFormat("[Phase06] conflation scenario: detected=%d duplicate_rejections=%d",
                     result.detected_candidate_count,result.duplicate_rejection_count);

         // REM-002 fix verification: both genuinely-different, differently-scoped candidates must
         // now survive as distinct Order Blocks -- neither is discarded as a "duplicate" merely for
         // sharing an origin bar and near-identical zone geometry with a differently-scoped
         // candidate.
         assert.IsTrue("rem002_fix_both_candidates_survive",result.detected_candidate_count==2,
                      StringFormat("detected=%d (expected 2 -- REM-002 fix must preserve both "+
                                   "differently-scoped candidates)",result.detected_candidate_count));
         assert.IsTrue("rem002_fix_zero_duplicate_rejections",
                      result.duplicate_rejection_count==0,
                      StringFormat("duplicate_rejection_count=%d (expected 0)",
                                   result.duplicate_rejection_count));

         if(result.detected_candidate_count==2)
           {
            // Each surviving candidate must carry its OWN correct scope -- the fix must not merely
            // preserve both candidates, but keep their distinct scope classifications intact.
            bool found_external=false, found_internal=false;
            for(int i=0;i<2;i++)
              {
               if(result.candidates[i].scope==FTS_ORDER_BLOCK_EXTERNAL)
                  found_external=true;
               if(result.candidates[i].scope==FTS_ORDER_BLOCK_INTERNAL)
                  found_internal=true;
              }
            assert.IsTrue("rem002_fix_one_external_one_internal_survivor",
                         found_external && found_internal,
                         StringFormat("found_external=%s found_internal=%s",
                                      found_external?"true":"false",found_internal?"true":"false"));

            // The two survivors must also reference their own distinct structural break events --
            // the fix must not merge their identities, only stop discarding one of them.
            assert.IsTrue("rem002_fix_survivors_reference_distinct_breaks",
                         result.candidates[0].structure_reference.break_time!=
                            result.candidates[1].structure_reference.break_time);
           }
        }
   }

   // === Scenario 10: REM-002 fix, fourth site -- FTSValidateOrderBlockHistory() directly. ===
   // Unlike ContainsDuplicateCandidate()/FindPersistentBlockIndex()/BuildLifecycleInput() (all
   // private/coordinator-only), FTSValidateOrderBlockHistory() is a PUBLIC free function, directly
   // constructible and callable without the infeasible-to-wire full coordinator. It was discovered
   // during REM-002 remediation to share the identical scope-blind pattern: it would previously have
   // rejected two differently-scoped, same-origin blocks coexisting in persistent history as a
   // "duplicate structural origin" -- exactly the state the rest of the REM-002 fix now correctly
   // permits. This directly, executably proves the fourth site's fix.
     {
      // Not every break index's real OHLC data yields a qualifying origin/displacement (the same
      // data-dependence noted for "mixed_internal_found" above), so the offset is probed rather
      // than guessed.
      int history_offsets[6]={90,150,210,270,330,390};
      int history_offset=-1;
      SFTSOrderBlockCandidateDetectionResult base_result;
      string base_error="";
      bool base_ok=false;

      for(int oi=0;oi<6 && history_offset<0;oi++)
        {
         SFTSStructureBreakEvent probe;
         if(!BuildControlledBreak(symbol,tf,rates,copied-history_offsets[oi],3,
                                  FTS_STRUCTURE_HH,0,probe))
            continue;

         SFTSOrderBlockCandidateDetectionResult probe_result;
         string probe_error="";
         bool probe_ok=RunSingleBreakDetect(symbol,bars,copied,atr_values,copied,probe,
                                            probe_result,probe_error);

         if(probe_ok && probe_result.detected_candidate_count==1)
           {
            history_offset=history_offsets[oi];
            base_result=probe_result;
            base_error=probe_error;
            base_ok=probe_ok;
           }
        }

      assert.IsTrue("history_scenario_setup_built",history_offset>0,
                    "no probed offset independently yielded a qualifying HH candidate");
      assert.IsTrue("history_scenario_detect_succeeds",base_ok,base_error);
      assert.IsTrue("history_scenario_candidate_produced",
                   base_ok && base_result.detected_candidate_count==1,
                   StringFormat("count=%d",base_ok?base_result.detected_candidate_count:-1));

         if(base_ok && base_result.detected_candidate_count==1)
           {
            SFTSOrderBlock external_block=base_result.candidates[0];
            external_block.order_block_id=1;
            external_block.scope=FTS_ORDER_BLOCK_EXTERNAL;
            external_block.confirmation_time=external_block.candidate_time;

            SFTSOrderBlock internal_block=base_result.candidates[0];
            internal_block.order_block_id=2;
            internal_block.scope=FTS_ORDER_BLOCK_INTERNAL;
            internal_block.confirmation_time=external_block.confirmation_time;

            // Case 1 (the fix): same symbol/timeframe/direction/origin/break_time, DIFFERENT scope
            // -- must now VALIDATE successfully (previously would have been rejected as
            // "duplicate structural origin").
            SFTSOrderBlock mixed_scope_history[2];
            mixed_scope_history[0]=external_block;
            mixed_scope_history[1]=internal_block;

            string history_error_1="";
            bool history_valid_1=FTSValidateOrderBlockHistory(mixed_scope_history,2,history_error_1);
            assert.IsTrue("rem002_fix_history_with_differing_scope_is_valid",
                         history_valid_1,history_error_1);

            // Case 2 (regression guard): same symbol/timeframe/direction/origin/break_time, SAME
            // scope -- must still correctly FAIL (a genuine duplicate structural origin, unaffected
            // by the fix).
            SFTSOrderBlock external_block_duplicate=base_result.candidates[0];
            external_block_duplicate.order_block_id=3;
            external_block_duplicate.scope=FTS_ORDER_BLOCK_EXTERNAL;
            external_block_duplicate.confirmation_time=external_block.confirmation_time;

            SFTSOrderBlock same_scope_history[2];
            same_scope_history[0]=external_block;
            same_scope_history[1]=external_block_duplicate;

            string history_error_2="";
            bool history_valid_2=FTSValidateOrderBlockHistory(same_scope_history,2,history_error_2);
            assert.IsTrue("rem002_regression_guard_history_with_same_scope_duplicate_still_invalid",
                         !history_valid_2);
           }
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
