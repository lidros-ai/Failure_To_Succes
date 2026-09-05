#property strict
#property script_show_confirm false

// Program 9, REM-001 remediation — regression evidence for the FIXED confirmation/queue
// liquidity-gating behavior. This file previously proved the defect existed (Phase 01
// defect-validation pass); it has been updated, per the remediation register's required
// regression case #5, to assert the corrected behavior instead.
//
// REM-001 defect (as originally confirmed): QueuePendingOrderBlockEvent()
// (OrderBlock/FTS_OrderBlockEngine.mqh) unconditionally required block.liquidity_confirmed==true
// for ANY lifecycle event to be queued, regardless of confirmation_mode.
// CommitPendingOrderBlockEvents() Stage 3 independently re-asserted the same requirement. But
// CFTSOrderBlockConfirmationEngine::EvaluateConfirmationPolicy() explicitly allows STRUCTURE_ONLY
// and STRUCTURE_OR_LIQUIDITY to accept a candidate on structure evidence alone, producing a
// confirmed/active block with liquidity_confirmed==false -- a state the queue/commit gates then
// unconditionally rejected.
//
// REM-001 fix (implemented): both gates now check confirmation_mode (in
// QueuePendingOrderBlockEvent()) or the event's own captured liquidity_confirmed flag (in
// CommitPendingOrderBlockEvents() Stage 3) before requiring Liquidity provenance, allowing a
// legitimately structure-only-accepted block through without it.
//
// THIRD SITE DISCOVERED DURING REMEDIATION (not in the original two-location register entry):
// SFTSCommittedOrderBlockEvent::Validate() itself independently re-asserted the same unconditional
// Liquidity-provenance requirement whenever commit_state is COMMITTED/PUBLISHED -- this would have
// silently re-blocked the fix even with the other two sites corrected, since
// CommitPendingOrderBlockEvents() calls committed.Validate() immediately after upgrading
// commit_state to COMMITTED. Fixed by adding a new `liquidity_confirmed` field to the struct
// (captured once, at queue time, from the originating block), and conditioning Validate()'s gate on
// it. See docs/order-block-certification/REM-001-Remediation-Report.md for the full analysis.
//
// TESTING CONSTRAINT (unchanged from the original defect-validation file): QueuePendingOrderBlockEvent()
// and CommitPendingOrderBlockEvents() remain PRIVATE members of CFTSOrderBlockEngine, reachable only
// through the full 6-engine coordinator's Refresh() -- confirmed infeasible to wire live in this
// project's test environment (the same constraint documented throughout this program). Their fixed
// logic is verified here by direct code inspection (quoted in this file's remediation report) rather
// than direct invocation. HOWEVER, the third site -- SFTSCommittedOrderBlockEvent::Validate() -- is a
// PUBLIC struct method, fully constructible and callable directly from a test script without the
// coordinator. This file exercises it directly, which is the closest executable proof available of
// the fix actually taking effect at a real gate, in both directions (the newly-permitted case, and a
// regression guard proving the previously-correct case is untouched).
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - the confirmation-side precondition (STRUCTURE_ONLY/STRUCTURE_OR_LIQUIDITY genuinely produce
//     real, real-market-data-backed confirmed blocks with liquidity_confirmed==false; the shipped
//     STRUCTURE_AND_LIQUIDITY default rejects the same candidates outright) -- unchanged from the
//     original defect-validation file, still real evidence, still valid
//   - the REM-001 fix's actual effect at the one publicly-testable gate,
//     SFTSCommittedOrderBlockEvent::Validate(): a committed event with liquidity_confirmed==false
//     and no Liquidity provenance now VALIDATES (previously would not have); a committed event with
//     liquidity_confirmed==true and no provenance still correctly FAILS (regression guard); a
//     committed event with liquidity_confirmed==true and complete provenance still correctly PASSES
//     (unaffected-case regression guard)
//
// STATIC CODE-TRACE CONCLUSIONS (not independently re-verified by direct invocation in this file,
// due to the coordinator-access constraint above):
//   - QueuePendingOrderBlockEvent()'s new conditional gate (`liquidity_legitimately_absent`) and
//     CommitPendingOrderBlockEvents() Stage 3's new conditional gate (`committed.liquidity_confirmed`)
//     were both read directly and confirmed to correctly gate on confirmation_mode / the captured
//     flag respectively -- consistent with, and exercising the identical logic as, the
//     directly-tested struct-level gate above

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

bool RunConfirmationModeCase(
   const string case_name,
   const ENUM_FTS_ORDER_BLOCK_CONFIRMATION_MODE mode,
   SFTSOrderBlock &candidates[],
   const int candidate_count,
   CFTSTestAssert &assert)
  {
   SFTSOrderBlockEngineConfig config;
   config.SetDefaults();
   config.confirmation_mode=mode;

   string config_error="";
   if(!config.Validate(config_error))
     {
      assert.Fail(case_name+"_config_valid",config_error);
      return(false);
     }
   assert.IsTrue(case_name+"_config_valid",true);

   CFTSOrderBlockConfirmationEngine engine;
   string init_error="";
   if(!engine.Initialize("EURUSD",config,init_error))
     {
      assert.Fail(case_name+"_engine_initialized",init_error);
      return(false);
     }
   assert.IsTrue(case_name+"_engine_initialized",true);

   SFTSLiquiditySweep empty_liquidity_events[];
   SFTSCommittedLiquidityEvent empty_committed_events[];
   SFTSOrderBlockStatistics statistics;
   statistics.Reset();
   SFTSOrderBlockConfirmationResult result;
   result.Reset();
   string confirm_error="";

   const bool confirm_call_succeeded=
      engine.Confirm(candidates,candidate_count,
                     empty_liquidity_events,0,
                     empty_committed_events,0,
                     statistics,result,confirm_error);

   engine.Shutdown();

   assert.IsTrue(case_name+"_confirm_call_succeeded",confirm_call_succeeded,confirm_error);
   if(!confirm_call_succeeded)
      return(false);

   assert.IsTrue(case_name+"_result_succeeded_flag",result.succeeded);

   PrintFormat("%s: evaluated=%d accepted=%d rejected=%d liquidity_confirmed_count=%d",
               case_name,result.evaluated_candidate_count,result.accepted_candidate_count,
               result.rejected_candidate_count,result.liquidity_confirmed_count);

   if(mode==FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY)
     {
      // Control case: shipped default. With no liquidity evidence supplied, every real
      // structure-only candidate must be REJECTED outright -- it must never reach a
      // confirmed/liquidity_confirmed==false state at all. Unaffected by the REM-001 fix (this
      // mode never legitimately produces liquidity_confirmed==false in the first place).
      assert.IsTrue(case_name+"_all_candidates_rejected_without_liquidity",
                   result.accepted_candidate_count==0,
                   StringFormat("accepted=%d expected=0",result.accepted_candidate_count));
      assert.IsTrue(case_name+"_rejected_count_matches_input",
                   result.rejected_candidate_count==candidate_count);
     }
   else
     {
      // STRUCTURE_ONLY / STRUCTURE_OR_LIQUIDITY: structure evidence alone must be sufficient to
      // accept every real candidate, while liquidity_confirmed must be false on every one of them,
      // since no liquidity evidence was supplied. This is precisely the block state that
      // QueuePendingOrderBlockEvent() and CommitPendingOrderBlockEvents() previously rejected
      // unconditionally (REM-001) and now correctly accept, per the fix verified directly below.
      assert.IsTrue(case_name+"_all_candidates_accepted_on_structure_alone",
                   result.accepted_candidate_count==candidate_count,
                   StringFormat("accepted=%d expected=%d",result.accepted_candidate_count,candidate_count));

      assert.IsTrue(case_name+"_zero_liquidity_confirmed_among_accepted",
                   result.liquidity_confirmed_count==0,
                   StringFormat("liquidity_confirmed_count=%d expected=0",result.liquidity_confirmed_count));

      bool every_confirmed_block_structure_true_liquidity_false=true;
      for(int i=0;i<ArraySize(result.confirmed_blocks);i++)
        {
         if(!result.confirmed_blocks[i].structure_confirmed ||
            result.confirmed_blocks[i].liquidity_confirmed)
            every_confirmed_block_structure_true_liquidity_false=false;
        }
      assert.IsTrue(case_name+"_every_confirmed_block_is_structure_true_liquidity_false",
                   every_confirmed_block_structure_true_liquidity_false);
     }

   return(true);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_OrderBlock_ConfirmationLiquidityGating_DefectValidation");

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
   SFTSOrderBlockEngineConfig detector_config;
   detector_config.SetDefaults();

   string detector_init_error="";
   bool detector_initialized=detector.Initialize(symbol,detector_config,detector_init_error);
   assert.IsTrue("detector_initialized",detector_initialized,detector_init_error);

   SFTSOrderBlockStatistics detect_statistics;
   detect_statistics.Reset();
   SFTSOrderBlockCandidateDetectionResult detect_result;
   detect_result.Reset();
   string detect_error="";
   bool detected=detector.Detect(bars,copied,breaks,break_count,atr_values,copied,
                                  detect_statistics,detect_result,detect_error);
   detector.Shutdown();
   assert.IsTrue("detect_succeeds",detected,detect_error);
   assert.IsTrue("candidate_count_matches_reference",detect_result.detected_candidate_count==14,
                StringFormat("detected=%d expected=14",detect_result.detected_candidate_count));

   int candidate_count=ArraySize(detect_result.candidates);

   RunConfirmationModeCase("structure_only",FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY,
                           detect_result.candidates,candidate_count,assert);

   RunConfirmationModeCase("structure_or_liquidity",FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY,
                           detect_result.candidates,candidate_count,assert);

   RunConfirmationModeCase("structure_and_liquidity_control",FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY,
                           detect_result.candidates,candidate_count,assert);

   // === REM-001 fix: direct, executable proof at the one publicly-testable gate. ===
   // SFTSCommittedOrderBlockEvent::Validate() is a public struct method, directly constructible
   // and callable without the infeasible-to-wire full coordinator. It carries the identical
   // liquidity-gating logic (now conditioned on the new liquidity_confirmed field) as the two
   // private queue/commit gates, which were read directly and confirmed to apply the same
   // condition consistently.
     {
      SFTSCommittedOrderBlockEvent base_event;
      base_event.Reset();
      base_event.valid=true;
      base_event.lifecycle_event_id=1;
      base_event.order_block_id=1;
      base_event.analysis_cycle_id=1;
      base_event.snapshot_generation=1;
      base_event.symbol=symbol;
      base_event.timeframe=tf;
      base_event.direction=FTS_ORDER_BLOCK_BULLISH;
      base_event.event_type=FTS_ORDER_BLOCK_EVENT_ACTIVATED;
      base_event.origin_bar_time=rates[50].time;
      base_event.event_time=rates[49].time;
      base_event.zone_low=rates[50].low;
      base_event.zone_high=rates[50].high;
      base_event.event_price=rates[49].close;
      base_event.mitigation_percent=0.0;
      base_event.source_structure_event_id=1;
      base_event.source_structure_fingerprint="fp_structure";
      base_event.commit_state=FTS_ORDER_BLOCK_COMMIT_COMMITTED;
      base_event.commit_time=rates[49].time;
      base_event.immutable=true;

      // Case 1 (the fix): legitimately structure-only (liquidity_confirmed=false), no Liquidity
      // provenance at all, commit_state=COMMITTED -- must now PASS.
      SFTSCommittedOrderBlockEvent event_structure_only_no_liquidity=base_event;
      event_structure_only_no_liquidity.source_liquidity_event_id=0;
      event_structure_only_no_liquidity.source_liquidity_event_fingerprint="";
      event_structure_only_no_liquidity.liquidity_confirmed=false;
      event_structure_only_no_liquidity.fingerprint="fp_structure_only_no_liquidity";

      string validation_error_1="";
      bool valid_1=event_structure_only_no_liquidity.Validate(validation_error_1);
      assert.IsTrue("rem001_fix_structure_only_committed_event_without_liquidity_is_valid",
                   valid_1,validation_error_1);

      // Case 2 (regression guard): claims liquidity_confirmed=true but provenance is missing --
      // must still FAIL. The fix must not weaken this case (the default/LIQUIDITY_ONLY behavior).
      SFTSCommittedOrderBlockEvent event_should_have_liquidity_but_missing=base_event;
      event_should_have_liquidity_but_missing.source_liquidity_event_id=0;
      event_should_have_liquidity_but_missing.source_liquidity_event_fingerprint="";
      event_should_have_liquidity_but_missing.liquidity_confirmed=true;
      event_should_have_liquidity_but_missing.fingerprint="fp_should_have_liquidity_but_missing";

      string validation_error_2="";
      bool valid_2=event_should_have_liquidity_but_missing.Validate(validation_error_2);
      assert.IsTrue("rem001_regression_guard_liquidity_confirmed_true_without_provenance_still_fails",
                   !valid_2);

      // Case 3 (unaffected-case regression guard): liquidity_confirmed=true WITH complete
      // provenance -- must still PASS, exactly as before the fix.
      SFTSCommittedOrderBlockEvent event_with_complete_liquidity=base_event;
      event_with_complete_liquidity.source_liquidity_event_id=42;
      event_with_complete_liquidity.source_liquidity_event_fingerprint="fp_liquidity";
      event_with_complete_liquidity.liquidity_confirmed=true;
      event_with_complete_liquidity.fingerprint="fp_with_complete_liquidity";

      string validation_error_3="";
      bool valid_3=event_with_complete_liquidity.Validate(validation_error_3);
      assert.IsTrue("rem001_unaffected_case_liquidity_confirmed_true_with_provenance_still_passes",
                   valid_3,validation_error_3);

      // Case 4 (pending-state regression guard): liquidity_confirmed=false, no provenance, but
      // commit_state=PENDING (not yet committed) -- must PASS regardless, exactly as before the
      // fix (pending events are assembled before final provenance binding).
      SFTSCommittedOrderBlockEvent event_pending_no_liquidity=base_event;
      event_pending_no_liquidity.source_liquidity_event_id=0;
      event_pending_no_liquidity.source_liquidity_event_fingerprint="";
      event_pending_no_liquidity.liquidity_confirmed=false;
      event_pending_no_liquidity.commit_state=FTS_ORDER_BLOCK_COMMIT_PENDING;
      event_pending_no_liquidity.commit_time=0;
      event_pending_no_liquidity.fingerprint="fp_pending_no_liquidity";

      string validation_error_4="";
      bool valid_4=event_pending_no_liquidity.Validate(validation_error_4);
      assert.IsTrue("rem001_pending_state_without_liquidity_still_passes",
                   valid_4,validation_error_4);
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
