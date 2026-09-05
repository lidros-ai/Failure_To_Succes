#property strict
#property script_show_confirm false

// Program 9, Phase 08 — Freshness/First-Touch Audit: permanent runtime evidence.
//
// REM-002 EVIDENCE-SCOPING NOTICE: the single real candidate this file uses as its starting block
// is produced via Detect()+Confirm(), which passes through ContainsDuplicateCandidate() -- the
// REM-002-affected path. This file only needs ONE surviving candidate to exercise the lifecycle
// engine, and the fixed dataset reliably supplies at least one, so REM-002 does not obstruct this
// phase's evidence. The lifecycle scenarios themselves (touch/re-touch/invalidation-preemption) use
// controlled, synthetic subsequent bars fed directly into CFTSOrderBlockLifecycleEngine::Process(),
// a path REM-002 does not touch at all (that defect is specific to candidate/persistent-block
// deduplication, not lifecycle bar-walking).
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - a zone's FTS_ORDER_BLOCK_EVENT_TOUCHED event is emitted exactly once across three
//     post-activation bars where the second and third both overlap the zone -- proving first-touch
//     is reported exactly once for the same "becomes touched" transition, not once per touching bar
//   - touch_count increments on every touching bar (2, matching the two touching bars), independent
//     of the single TOUCHED event count (1) -- these are two different, correctly-distinguished
//     concepts
//   - cross-cycle persistence: re-running Process() with the block state carried forward from the
//     first call (first_touch_time already set) against the SAME bars produces ZERO additional
//     TOUCHED events -- proving the gate persists correctly across what would be separate Refresh()
//     cycles in production, not just within one Process() call
//   - invalidation preempts first-touch recording: when the very first post-activation bar both
//     overlaps the zone AND breaches the invalidation level, only the INVALIDATED event is emitted;
//     first_touch_time remains unset (0) and no TOUCHED event is ever recorded for that block
//
// STATIC CODE-TRACE CONCLUSIONS (not independently re-verified by this file; see
// Phase08-FreshnessFirstTouch-Report.md for the full trace):
//   - the single source of truth for "is this the first touch" is
//     `update.updated_block.first_touch_time <= 0`, checked once per bar inside Process()'s main
//     loop (line ~12607), before calling the private ApplyTouch() helper
//   - ContainsDuplicateEvent()'s fingerprint check (order_block_id+event_time+event_type) is a
//     secondary, within-batch safety net; the primary correctness mechanism is the first_touch_time
//     gate itself, which this file exercises directly
//   - Expiry is checked before Invalidation, which is checked before touch detection, every bar,
//     each with its own `break` on trigger -- so a bar can, at most, trigger exactly one of
//     expiry/invalidation/touch-detection, never combine two in the same bar
//
// UNTESTED ASSUMPTIONS (explicitly flagged, no evidence either way in this program):
//   - whether the same persistence behavior holds when a block transitions through
//     PARTIALLY_MITIGATED before being touched again in a later cycle (not exercised here; Phase 09
//     covers mitigation lifecycle specifically)
//   - real multi-week price paths where touch/re-touch happens across many real bars rather than a
//     small controlled synthetic set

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

SFTSTimeframeBar MakeBar(const string symbol,const ENUM_TIMEFRAMES tf,const datetime t,
                        const double o,const double h,const double l,const double c)
  {
   SFTSTimeframeBar bar;
   bar.symbol=symbol;
   bar.timeframe=tf;
   bar.shift=1;
   bar.open_time=t;
   bar.close_time=t+PeriodSeconds(tf);
   bar.open=o;
   bar.high=h;
   bar.low=l;
   bar.close=c;
   bar.tick_volume=100;
   bar.real_volume=0;
   bar.spread=1;
   bar.forming=false;
   bar.valid=true;
   return(bar);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_OrderBlock_FreshnessFirstTouch_Phase08");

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

   // --- Setup: real detection + structure-only confirmation to obtain one real ACTIVE block. ---
   CFTSOrderBlockCandidateDetector detector;
   SFTSOrderBlockEngineConfig config;
   config.SetDefaults();
   string detector_init_error="";
   assert.IsTrue("detector_initialized",detector.Initialize(symbol,config,detector_init_error),
                detector_init_error);

   SFTSOrderBlockStatistics detect_statistics;
   detect_statistics.Reset();
   SFTSOrderBlockCandidateDetectionResult detect_result;
   detect_result.Reset();
   string detect_error="";
   bool detected=detector.Detect(bars,copied,breaks,break_count,atr_values,copied,
                                 detect_statistics,detect_result,detect_error);
   detector.Shutdown();
   assert.IsTrue("detect_succeeds",detected,detect_error);
   assert.IsTrue("candidate_produced",detect_result.detected_candidate_count>0,
                StringFormat("count=%d",detect_result.detected_candidate_count));
   if(!detected || detect_result.detected_candidate_count<=0)
     {
      CFTSTestResultReporter reporter0;
      string report_error0="";
      reporter0.Report(assert,report_error0);
      return;
     }

   SFTSOrderBlock one_candidate[1];
   one_candidate[0]=detect_result.candidates[0];

   SFTSOrderBlockEngineConfig confirm_config;
   confirm_config.SetDefaults();
   confirm_config.confirmation_mode=FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY;

   CFTSOrderBlockConfirmationEngine confirm_engine;
   string confirm_init_error="";
   assert.IsTrue("confirm_engine_initialized",
                confirm_engine.Initialize(symbol,confirm_config,confirm_init_error),confirm_init_error);

   SFTSLiquiditySweep empty_sweeps[];
   SFTSCommittedLiquidityEvent empty_committed[];
   SFTSOrderBlockStatistics confirm_statistics;
   confirm_statistics.Reset();
   SFTSOrderBlockConfirmationResult confirm_result;
   confirm_result.Reset();
   string confirm_error="";
   bool confirmed=confirm_engine.Confirm(one_candidate,1,empty_sweeps,0,empty_committed,0,
                                        confirm_statistics,confirm_result,confirm_error);
   confirm_engine.Shutdown();
   assert.IsTrue("confirm_succeeds",confirmed,confirm_error);
   assert.IsTrue("confirm_accepted",confirm_result.accepted_candidate_count==1,
                StringFormat("accepted=%d",confirm_result.accepted_candidate_count));
   if(!confirmed || confirm_result.accepted_candidate_count!=1)
     {
      CFTSTestResultReporter reporter0;
      string report_error0="";
      reporter0.Report(assert,report_error0);
      return;
     }

   SFTSOrderBlock active_block=confirm_result.confirmed_blocks[0];
   assert.IsTrue("active_block_state_is_active",active_block.state==FTS_ORDER_BLOCK_ACTIVE);
   assert.IsTrue("active_block_untouched",active_block.untouched && active_block.first_touch_time<=0);

   const double mid=active_block.midpoint;
   const double zone_low=active_block.zone_low;
   const double zone_high=active_block.zone_high;
   const double far_offset=(zone_high-zone_low)*10.0+SymbolInfoDouble(symbol,SYMBOL_POINT)*100.0;
   const double far_price=(active_block.direction==FTS_ORDER_BLOCK_BULLISH?
                           zone_high+far_offset:zone_low-far_offset);

   CFTSOrderBlockLifecycleEngine lifecycle;
   SFTSOrderBlockEngineConfig lifecycle_config;
   lifecycle_config.SetDefaults();
   string lifecycle_init_error="";
   assert.IsTrue("lifecycle_initialized",
                lifecycle.Initialize(symbol,lifecycle_config,lifecycle_init_error),lifecycle_init_error);

   // --- Scenario 1: TOUCHED reported exactly once across 3 bars (no-touch, touch, touch-again). ---
   {
      SFTSTimeframeBar test_bars[3];
      // series order: index 0 = newest. Oldest first chronologically at index 2. shift must
      // increase with age (index 0 = shift 1, newest; index 2 = shift 3, oldest).
      test_bars[2]=MakeBar(symbol,tf,active_block.activation_time+PeriodSeconds(tf),
                           far_price,far_price+0.0002,far_price-0.0002,far_price); // no touch
      test_bars[2].shift=3;
      test_bars[1]=MakeBar(symbol,tf,active_block.activation_time+2*PeriodSeconds(tf),
                           mid,mid+0.0010,mid-0.0010,mid); // touches (first touch)
      test_bars[1].shift=2;
      test_bars[0]=MakeBar(symbol,tf,active_block.activation_time+3*PeriodSeconds(tf),
                           mid,mid+0.0010,mid-0.0010,mid); // touches again
      test_bars[0].shift=1;

      SFTSOrderBlock one_block[1];
      one_block[0]=active_block;

      SFTSOrderBlockStatistics lifecycle_statistics;
      lifecycle_statistics.Reset();
      SFTSOrderBlockLifecycleResult result;
      result.Reset();
      string process_error="";
      bool ok=lifecycle.Process(one_block,1,test_bars,3,lifecycle_statistics,result,process_error);

      assert.IsTrue("scenario1_process_succeeds",ok,process_error);
      if(ok)
        {
         assert.IsTrue("scenario1_exactly_one_touch_event",result.touch_event_count==1,
                      StringFormat("touch_event_count=%d",result.touch_event_count));
         assert.IsTrue("scenario1_touch_count_is_two",
                      result.updates[0].updated_block.touch_count==2,
                      StringFormat("touch_count=%d",result.updates[0].updated_block.touch_count));
         assert.IsTrue("scenario1_first_touch_time_set_to_first_touching_bar",
                      result.updates[0].updated_block.first_touch_time==test_bars[1].open_time,
                      StringFormat("first_touch_time=%d expected=%d",
                                   (int)result.updates[0].updated_block.first_touch_time,
                                   (int)test_bars[1].open_time));

         int touched_events=0;
         for(int i=0;i<ArraySize(result.events);i++)
            if(result.events[i].event_type==FTS_ORDER_BLOCK_EVENT_TOUCHED)
               touched_events++;
         assert.IsTrue("scenario1_events_array_has_exactly_one_touched",touched_events==1,
                      StringFormat("touched_events=%d",touched_events));

         // --- Scenario 2: cross-cycle persistence -- re-run with carried-forward block state. ---
         SFTSOrderBlock carried_block[1];
         carried_block[0]=result.updates[0].updated_block;
         assert.IsTrue("scenario2_carried_block_already_touched",
                      carried_block[0].first_touch_time>0 && !carried_block[0].untouched);

         SFTSOrderBlockStatistics statistics2;
         statistics2.Reset();
         SFTSOrderBlockLifecycleResult result2;
         result2.Reset();
         string process_error2="";
         bool ok2=lifecycle.Process(carried_block,1,test_bars,3,statistics2,result2,process_error2);

         assert.IsTrue("scenario2_process_succeeds",ok2,process_error2);
         if(ok2)
           {
            assert.IsTrue("scenario2_zero_additional_touch_events",result2.touch_event_count==0,
                         StringFormat("touch_event_count=%d",result2.touch_event_count));
           }
        }
   }

   // --- Scenario 3: invalidation on the very first post-activation bar preempts first-touch. ---
   {
      const double breach_offset=SymbolInfoDouble(symbol,SYMBOL_POINT)*
                                 (double)(confirm_config.invalidation_buffer_points+50);
      double breach_price=(active_block.direction==FTS_ORDER_BLOCK_BULLISH?
                           active_block.invalidation_level-breach_offset:
                           active_block.invalidation_level+breach_offset);

      SFTSTimeframeBar test_bars3[1];
      // A single bar whose wick spans from inside the zone down through (or up through, for
      // bearish) the invalidation level -- both touches the zone AND invalidates it.
      if(active_block.direction==FTS_ORDER_BLOCK_BULLISH)
         test_bars3[0]=MakeBar(symbol,tf,active_block.activation_time+PeriodSeconds(tf),
                              mid,mid+0.0005,breach_price,breach_price+0.0002);
      else
         test_bars3[0]=MakeBar(symbol,tf,active_block.activation_time+PeriodSeconds(tf),
                              mid,breach_price,mid-0.0005,breach_price-0.0002);

      SFTSOrderBlock one_block3[1];
      one_block3[0]=active_block;

      SFTSOrderBlockStatistics statistics3;
      statistics3.Reset();
      SFTSOrderBlockLifecycleResult result3;
      result3.Reset();
      string process_error3="";
      bool ok3=lifecycle.Process(one_block3,1,test_bars3,1,statistics3,result3,process_error3);

      assert.IsTrue("scenario3_process_succeeds",ok3,process_error3);
      if(ok3)
        {
         assert.IsTrue("scenario3_zero_touch_events",result3.touch_event_count==0,
                      StringFormat("touch_event_count=%d",result3.touch_event_count));
         assert.IsTrue("scenario3_first_touch_time_never_set",
                      result3.updates[0].updated_block.first_touch_time<=0,
                      StringFormat("first_touch_time=%d",
                                   (int)result3.updates[0].updated_block.first_touch_time));
         assert.IsTrue("scenario3_invalidation_event_present",result3.invalidation_event_count==1,
                      StringFormat("invalidation_event_count=%d",result3.invalidation_event_count));
        }
   }

   lifecycle.Shutdown();

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
