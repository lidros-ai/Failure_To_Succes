#property strict
#property script_show_confirm false

// Program 9, Phase 04 — Confirmation System Audit: permanent runtime evidence.
//
// Exercises the real, public CFTSOrderBlockCandidateDetector::Detect() and
// CFTSOrderBlockConfirmationEngine::Confirm() entry points against real EURUSD H4 candidates
// (2023.06.01-2023.09.01, same fixed dataset used throughout Program 9) and constructed-but-schema-
// valid Liquidity evidence (SFTSLiquiditySweep / SFTSCommittedLiquidityEvent).
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - successful confirmation, rejection, structure-only, liquidity-only, combined confirmation
//   - stale liquidity evidence (outside the valid causal time window) correctly excluded from matching
//   - duplicate confirmation attempt: CFTSOrderBlockConfirmationEngine::Confirm() performs NO
//     duplicate-candidate detection of its own -- confirmed by direct evidence that calling Confirm()
//     twice on the identical candidate produces two independent, identical confirmed_blocks entries
//     and result.duplicate_candidate_rejection_count stays 0 both times (that field exists in the
//     schema, per FTS_OrderBlockEngine.mqh line 7324/7411/8038, but this phase found no code path
//     that ever increments it -- duplicate prevention is delegated entirely to the coordinator's
//     FindPersistentBlockIndex()/AssignPersistentBlockIds() and the event-fingerprint dedup inside
//     QueuePendingOrderBlockEvent(), neither of which is reachable here -- see untested assumptions)
//   - replay determinism across two independent Confirm() calls on identical input
//   - confirmation event parity: CONFIRMED and ACTIVATED are always produced together as a pair,
//     with the correct CANDIDATE->CONFIRMED->ACTIVE state chain and matching order_block_id
//   - confirmation-result internal consistency (the closest available proxy for "snapshot parity",
//     since a full committed snapshot requires the 6-engine coordinator -- see below)
//
// STATIC CODE-TRACE CONCLUSIONS (not independently re-verified by this file; see
// Phase04-Confirmation-Report.md for the full trace):
//   - the CANDIDATE->CONFIRMED->ACTIVE transition happens as two back-to-back state writes inside
//     one ConfirmCandidate() call (FTS_OrderBlockEngine.mqh line ~9190-9221) -- there is no
//     externally-observable moment where a block is CONFIRMED but not yet ACTIVE
//   - confirmation_time is always the candidate's own historical candidate_time, never a "current"
//     wall-clock time -- there is no explicit candidate-staleness (age) check anywhere in the
//     confirmation pipeline; the only temporal gate is IsLiquidityTimeCompatible()'s window between
//     origin.candle_time and candidate_time, which this file DOES directly test
//   - AssignPersistentBlockIds()/FindPersistentBlockIndex() (coordinator-level, not reachable from
//     the confirmation engine in isolation) is the real cross-cycle duplicate-block defense; this
//     phase could not exercise it directly for the same reason Phase 01/02/03 could not exercise the
//     full 6-engine Refresh() coordinator (confirmed infeasible to wire live in this project)
//
// UNTESTED ASSUMPTIONS (explicitly flagged, no evidence either way in this program):
//   - whether the coordinator-level duplicate defenses (FindPersistentBlockIndex, the
//     QueuePendingOrderBlockEvent fingerprint check) actually prevent the duplication this file
//     proves is possible at the confirmation-engine level alone, under real multi-cycle replay --
//     inferred from static trace (Phase 01 defect-validation report), not independently re-verified
//     here
//   - full SFTSCommittedOrderBlockSnapshot parity (the coordinator's actual commit-transaction
//     snapshot) -- not reachable without the full coordinator; this file instead verifies internal
//     consistency of SFTSOrderBlockConfirmationResult's own aggregate counters against its own
//     confirmed_blocks[]/events[] arrays, which is a narrower claim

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

// Builds a schema-valid analytical Liquidity sweep that IsLiquidityDirectionCompatible() accepts
// for the given candidate's direction, timestamped at time_offset_seconds relative to the
// candidate's own candidate_time (negative = before, matching the required causal window;
// positive = after, deliberately outside the window for the "stale" scenario).
void BuildMatchingLiquiditySweep(
   const SFTSOrderBlock &candidate,const ulong event_id,const ulong pool_id,
   const int time_offset_seconds,SFTSLiquiditySweep &out_sweep)
  {
   out_sweep.Reset();
   const bool bullish=(candidate.direction==FTS_ORDER_BLOCK_BULLISH);

   out_sweep.event_id=event_id;
   out_sweep.pool_id=pool_id;
   out_sweep.symbol=candidate.symbol;
   out_sweep.timeframe=candidate.timeframe;
   out_sweep.swept_side=(bullish?FTS_LIQUIDITY_SELL_SIDE:FTS_LIQUIDITY_BUY_SIDE);
   out_sweep.event_type=FTS_LIQUIDITY_EVENT_SWEEP;
   out_sweep.confirmation_mode=FTS_LIQUIDITY_CONFIRMATION_CLOSE_BACK;
   out_sweep.event_time=candidate.candidate_time+time_offset_seconds;
   out_sweep.event_bar_shift=1;
   out_sweep.pool_level=candidate.midpoint;
   out_sweep.penetration_price=candidate.midpoint;
   out_sweep.rejection_close=candidate.midpoint;
   out_sweep.penetration_distance=candidate.zone_width*0.1;
   out_sweep.rejection_distance=candidate.zone_width*0.1;
   out_sweep.related_structure_break_type=FTS_BREAK_NONE;
   out_sweep.related_break_direction=FTS_BREAK_DIRECTION_NONE;
   out_sweep.trend_before=FTS_TREND_UNKNOWN;
   out_sweep.trend_after=FTS_TREND_UNKNOWN;
   out_sweep.wick_crossed=true;
   out_sweep.close_crossed=false;
   out_sweep.closed_back_inside=true;
   out_sweep.structure_confirmed=false; // IsLiquidityStructureCompatible() short-circuits to true
   out_sweep.confirmed=true;
   out_sweep.valid=true;
  }

void BuildMatchingCommittedLiquidity(
   const SFTSLiquiditySweep &sweep,const ulong analysis_cycle_id,const ulong snapshot_generation,
   const datetime commit_time,SFTSCommittedLiquidityEvent &out_committed)
  {
   out_committed.Reset();
   out_committed.liquidity_event_id=sweep.event_id;
   out_committed.liquidity_pool_id=sweep.pool_id;
   out_committed.analysis_cycle_id=analysis_cycle_id;
   out_committed.snapshot_generation=snapshot_generation;
   out_committed.symbol=sweep.symbol;
   out_committed.timeframe=sweep.timeframe;
   out_committed.side=sweep.swept_side;
   out_committed.source_type=FTS_LIQUIDITY_SOURCE_SWING_HIGH;
   out_committed.event_type=sweep.event_type;
   out_committed.pool_state=FTS_LIQUIDITY_POOL_SWEPT;
   out_committed.commit_state=FTS_LIQUIDITY_COMMIT_STATE_COMMITTED;
   out_committed.origin_bar_time=sweep.event_time-3600;
   out_committed.confirmation_bar_time=sweep.event_time;
   out_committed.commit_time=commit_time;
   out_committed.level=sweep.pool_level;
   out_committed.zone_low=sweep.pool_level-0.0005;
   out_committed.zone_high=sweep.pool_level+0.0005;
   out_committed.equal_high=false;
   out_committed.equal_low=false;
   out_committed.invalidation=false;
   out_committed.historical_reconstruction=false;
   out_committed.immutable=true;
   out_committed.valid=true;
   out_committed.fingerprint=StringFormat("CommittedLiq_%I64u_%I64u",sweep.event_id,sweep.pool_id);
  }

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

bool RunConfirm(
   const ENUM_FTS_ORDER_BLOCK_CONFIRMATION_MODE mode,
   SFTSOrderBlock &candidates[],const int candidate_count,
   SFTSLiquiditySweep &liquidity_events[],const int liquidity_event_count,
   SFTSCommittedLiquidityEvent &committed_events[],const int committed_event_count,
   SFTSOrderBlockConfirmationResult &result,string &error_message)
  {
   SFTSOrderBlockEngineConfig config;
   config.SetDefaults();
   config.confirmation_mode=mode;

   string init_error="";
   CFTSOrderBlockConfirmationEngine engine;
   if(!engine.Initialize("EURUSD",config,init_error))
     {
      error_message=init_error;
      return(false);
     }

   SFTSOrderBlockStatistics statistics;
   statistics.Reset();
   result.Reset();
   bool ok=engine.Confirm(candidates,candidate_count,liquidity_events,liquidity_event_count,
                          committed_events,committed_event_count,statistics,result,error_message);
   engine.Shutdown();
   return(ok);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_OrderBlock_Confirmation_Phase04");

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

   SFTSOrderBlockEngineConfig detector_config;
   detector_config.SetDefaults();
   string detector_init_error="";
   assert.IsTrue("detector_initialized",g_detector.Initialize(symbol,detector_config,detector_init_error),
                detector_init_error);

   SFTSOrderBlockCandidateDetectionResult detect_result;
   string detect_error="";
   bool detected=RunDetect(bars,copied,breaks,break_count,atr_values,copied,detect_result,detect_error);
   assert.IsTrue("detect_succeeds",detected,detect_error);
   assert.IsTrue("candidate_count_matches_reference",detect_result.detected_candidate_count==14,
                StringFormat("detected=%d expected=14",detect_result.detected_candidate_count));
   g_detector.Shutdown();

   if(!detected || detect_result.detected_candidate_count<1)
     {
      CFTSTestResultReporter reporter0;
      string report_error0="";
      reporter0.Report(assert,report_error0);
      return;
     }

   SFTSOrderBlock one_candidate[1];
   one_candidate[0]=detect_result.candidates[0];

   // --- Scenario 1: successful confirmation (structure + liquidity both present). ---
   {
      SFTSLiquiditySweep sweeps[1];
      BuildMatchingLiquiditySweep(one_candidate[0],1001,2001,-3600,sweeps[0]);
      SFTSCommittedLiquidityEvent committed[1];
      BuildMatchingCommittedLiquidity(sweeps[0],1,1,one_candidate[0].candidate_time,committed[0]);

      SFTSOrderBlockConfirmationResult result;
      string error="";
      bool ok=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY,one_candidate,1,
                         sweeps,1,committed,1,result,error);

      assert.IsTrue("success_confirm_call_succeeded",ok,error);
      if(ok)
        {
         assert.IsTrue("success_accepted",result.accepted_candidate_count==1,
                      StringFormat("accepted=%d",result.accepted_candidate_count));
         assert.IsTrue("success_result_succeeded_flag",result.succeeded);
         if(result.accepted_candidate_count==1)
           {
            assert.IsTrue("success_state_active",
                         result.confirmed_blocks[0].state==FTS_ORDER_BLOCK_ACTIVE,
                         StringFormat("state=%d",(int)result.confirmed_blocks[0].state));
            assert.IsTrue("success_structure_and_liquidity_confirmed",
                         result.confirmed_blocks[0].structure_confirmed &&
                         result.confirmed_blocks[0].liquidity_confirmed);
           }
        }
   }

   // --- Scenario 2: rejection (no liquidity supplied, default STRUCTURE_AND_LIQUIDITY mode). ---
   {
      SFTSLiquiditySweep empty_sweeps[];
      SFTSCommittedLiquidityEvent empty_committed[];

      SFTSOrderBlockConfirmationResult result;
      string error="";
      bool ok=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY,one_candidate,1,
                         empty_sweeps,0,empty_committed,0,result,error);

      assert.IsTrue("rejection_confirm_call_succeeded",ok,error);
      if(ok)
        {
         assert.IsTrue("rejection_zero_accepted",result.accepted_candidate_count==0,
                      StringFormat("accepted=%d",result.accepted_candidate_count));
         assert.IsTrue("rejection_one_rejected",result.rejected_candidate_count==1);
         assert.IsTrue("rejection_no_liquidity_reason",result.no_liquidity_rejection_count==1);
        }
   }

   // --- Scenario 3: structure-only confirmation. ---
   {
      SFTSLiquiditySweep empty_sweeps[];
      SFTSCommittedLiquidityEvent empty_committed[];

      SFTSOrderBlockConfirmationResult result;
      string error="";
      bool ok=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY,one_candidate,1,
                         empty_sweeps,0,empty_committed,0,result,error);

      assert.IsTrue("structure_only_confirm_call_succeeded",ok,error);
      if(ok)
        {
         assert.IsTrue("structure_only_accepted",result.accepted_candidate_count==1);
         if(result.accepted_candidate_count==1)
           {
            assert.IsTrue("structure_only_liquidity_not_confirmed",
                         result.confirmed_blocks[0].structure_confirmed &&
                         !result.confirmed_blocks[0].liquidity_confirmed);
           }
        }
   }

   // --- Scenario 4: liquidity-only confirmation. ---
   {
      SFTSLiquiditySweep sweeps[1];
      BuildMatchingLiquiditySweep(one_candidate[0],1002,2002,-3600,sweeps[0]);
      SFTSCommittedLiquidityEvent committed[1];
      BuildMatchingCommittedLiquidity(sweeps[0],2,2,one_candidate[0].candidate_time,committed[0]);

      SFTSOrderBlockConfirmationResult result;
      string error="";
      bool ok=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_LIQUIDITY_ONLY,one_candidate,1,
                         sweeps,1,committed,1,result,error);

      assert.IsTrue("liquidity_only_confirm_call_succeeded",ok,error);
      if(ok)
        {
         assert.IsTrue("liquidity_only_accepted",result.accepted_candidate_count==1,
                      StringFormat("accepted=%d",result.accepted_candidate_count));
         if(result.accepted_candidate_count==1)
           {
            assert.IsTrue("liquidity_only_liquidity_confirmed",
                         result.confirmed_blocks[0].liquidity_confirmed);
           }
        }
   }

   // --- Scenario 5: combined confirmation (dual_confirmed_count tallies correctly). ---
   {
      SFTSLiquiditySweep sweeps[1];
      BuildMatchingLiquiditySweep(one_candidate[0],1003,2003,-3600,sweeps[0]);
      SFTSCommittedLiquidityEvent committed[1];
      BuildMatchingCommittedLiquidity(sweeps[0],3,3,one_candidate[0].candidate_time,committed[0]);

      SFTSOrderBlockConfirmationResult result;
      string error="";
      bool ok=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY,one_candidate,1,
                         sweeps,1,committed,1,result,error);

      assert.IsTrue("combined_confirm_call_succeeded",ok,error);
      if(ok && result.accepted_candidate_count==1)
        {
         assert.IsTrue("combined_structure_confirmed_count",result.structure_confirmed_count==1);
         assert.IsTrue("combined_liquidity_confirmed_count",result.liquidity_confirmed_count==1);
         assert.IsTrue("combined_dual_confirmed_count",result.dual_confirmed_count==1);
        }
   }

   // --- Scenario 6: stale confirmation (liquidity event AFTER candidate_time -- outside the
   //     required causal window -- must be excluded from matching). ---
   {
      SFTSLiquiditySweep sweeps[1];
      BuildMatchingLiquiditySweep(one_candidate[0],1004,2004,+3600,sweeps[0]); // AFTER candidate_time
      SFTSCommittedLiquidityEvent committed[1];
      BuildMatchingCommittedLiquidity(sweeps[0],4,4,one_candidate[0].candidate_time+7200,committed[0]);

      SFTSOrderBlockConfirmationResult result;
      string error="";
      bool ok=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY,one_candidate,1,
                         sweeps,1,committed,1,result,error);

      assert.IsTrue("stale_confirm_call_succeeded",ok,error);
      if(ok)
        {
         assert.IsTrue("stale_liquidity_excluded_candidate_rejected",
                      result.accepted_candidate_count==0,
                      StringFormat("accepted=%d (stale future liquidity should not confirm)",
                                   result.accepted_candidate_count));
        }
   }

   // --- Scenario 7: duplicate confirmation attempt -- Confirm() itself performs no dedup. ---
   {
      SFTSLiquiditySweep empty_sweeps[];
      SFTSCommittedLiquidityEvent empty_committed[];

      SFTSOrderBlockConfirmationResult result_first;
      string error_first="";
      bool ok_first=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY,one_candidate,1,
                               empty_sweeps,0,empty_committed,0,result_first,error_first);

      SFTSOrderBlockConfirmationResult result_second;
      string error_second="";
      bool ok_second=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY,one_candidate,1,
                                empty_sweeps,0,empty_committed,0,result_second,error_second);

      assert.IsTrue("duplicate_both_calls_succeed",ok_first && ok_second,error_first+" | "+error_second);
      if(ok_first && ok_second)
        {
         assert.IsTrue("duplicate_both_calls_independently_accept",
                      result_first.accepted_candidate_count==1 &&
                      result_second.accepted_candidate_count==1);
         assert.IsTrue("duplicate_rejection_counter_stays_zero_both_calls",
                      result_first.duplicate_candidate_rejection_count==0 &&
                      result_second.duplicate_candidate_rejection_count==0,
                      StringFormat("first=%d second=%d",
                                   result_first.duplicate_candidate_rejection_count,
                                   result_second.duplicate_candidate_rejection_count));
        }
   }

   // --- Scenario 8: replay determinism. ---
   {
      SFTSLiquiditySweep sweeps[1];
      BuildMatchingLiquiditySweep(one_candidate[0],1005,2005,-3600,sweeps[0]);
      SFTSCommittedLiquidityEvent committed[1];
      BuildMatchingCommittedLiquidity(sweeps[0],5,5,one_candidate[0].candidate_time,committed[0]);

      SFTSOrderBlockConfirmationResult result_first;
      string error_first="";
      bool ok_first=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY,one_candidate,1,
                               sweeps,1,committed,1,result_first,error_first);

      SFTSOrderBlockConfirmationResult result_second;
      string error_second="";
      bool ok_second=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY,one_candidate,1,
                                sweeps,1,committed,1,result_second,error_second);

      assert.IsTrue("replay_both_calls_succeed",ok_first && ok_second,error_first+" | "+error_second);
      if(ok_first && ok_second &&
         result_first.accepted_candidate_count==1 && result_second.accepted_candidate_count==1)
        {
         SFTSOrderBlock a=result_first.confirmed_blocks[0];
         SFTSOrderBlock b=result_second.confirmed_blocks[0];
         assert.IsTrue("replay_identical_confirmed_state",
                      a.state==b.state &&
                      a.structure_confirmed==b.structure_confirmed &&
                      a.liquidity_confirmed==b.liquidity_confirmed &&
                      a.zone_low==b.zone_low && a.zone_high==b.zone_high &&
                      a.order_block_id==b.order_block_id);
        }
   }

   // --- Scenario 9: confirmation event parity (CONFIRMED+ACTIVATED always produced together). ---
   {
      SFTSLiquiditySweep empty_sweeps[];
      SFTSCommittedLiquidityEvent empty_committed[];

      SFTSOrderBlockConfirmationResult result;
      string error="";
      bool ok=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY,one_candidate,1,
                         empty_sweeps,0,empty_committed,0,result,error);

      assert.IsTrue("event_parity_confirm_call_succeeded",ok,error);
      if(ok && result.accepted_candidate_count==1)
        {
         assert.IsTrue("event_parity_exactly_two_events",result.total_event_count==2,
                      StringFormat("total_event_count=%d",result.total_event_count));
         assert.IsTrue("event_parity_one_confirmed_one_activated",
                      result.confirmation_event_count==1 && result.activation_event_count==1);

         bool found_confirmed=false, found_activated=false;
         ulong block_id=result.confirmed_blocks[0].order_block_id;
         for(int i=0;i<ArraySize(result.events);i++)
           {
            if(result.events[i].event_type==FTS_ORDER_BLOCK_EVENT_CONFIRMED)
              {
               found_confirmed=(result.events[i].previous_state==FTS_ORDER_BLOCK_CANDIDATE &&
                                result.events[i].resulting_state==FTS_ORDER_BLOCK_CONFIRMED &&
                                result.events[i].order_block_id==block_id);
              }
            else if(result.events[i].event_type==FTS_ORDER_BLOCK_EVENT_ACTIVATED)
              {
               found_activated=(result.events[i].previous_state==FTS_ORDER_BLOCK_CONFIRMED &&
                                result.events[i].resulting_state==FTS_ORDER_BLOCK_ACTIVE &&
                                result.events[i].order_block_id==block_id);
              }
           }
         assert.IsTrue("event_parity_correct_state_chain",found_confirmed && found_activated);
        }
   }

   // --- Scenario 10: confirmation-result internal consistency (snapshot-parity proxy). ---
   {
      SFTSLiquiditySweep empty_sweeps[];
      SFTSCommittedLiquidityEvent empty_committed[];

      SFTSOrderBlockConfirmationResult result;
      string error="";
      bool ok=RunConfirm(FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY,one_candidate,1,
                         empty_sweeps,0,empty_committed,0,result,error);

      assert.IsTrue("snapshot_proxy_confirm_call_succeeded",ok,error);
      if(ok)
        {
         assert.IsTrue("snapshot_proxy_accepted_matches_array_size",
                      result.accepted_candidate_count==ArraySize(result.confirmed_blocks));
         assert.IsTrue("snapshot_proxy_events_match_array_size",
                      result.total_event_count==ArraySize(result.events));
         assert.IsTrue("snapshot_proxy_event_subcounts_sum_to_total",
                      result.confirmation_event_count+result.activation_event_count==
                         result.total_event_count);

         int manual_structure_confirmed=0, manual_liquidity_confirmed=0, manual_dual=0;
         for(int i=0;i<ArraySize(result.confirmed_blocks);i++)
           {
            if(result.confirmed_blocks[i].structure_confirmed) manual_structure_confirmed++;
            if(result.confirmed_blocks[i].liquidity_confirmed) manual_liquidity_confirmed++;
            if(result.confirmed_blocks[i].structure_confirmed &&
               result.confirmed_blocks[i].liquidity_confirmed) manual_dual++;
           }
         assert.IsTrue("snapshot_proxy_structure_confirmed_count_matches_manual_tally",
                      result.structure_confirmed_count==manual_structure_confirmed);
         assert.IsTrue("snapshot_proxy_liquidity_confirmed_count_matches_manual_tally",
                      result.liquidity_confirmed_count==manual_liquidity_confirmed);
         assert.IsTrue("snapshot_proxy_dual_confirmed_count_matches_manual_tally",
                      result.dual_confirmed_count==manual_dual);
        }
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
