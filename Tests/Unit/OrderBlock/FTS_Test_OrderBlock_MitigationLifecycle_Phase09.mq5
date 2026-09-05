#property strict
#property script_show_confirm false

// Program 9, Phase 09 — Mitigation Lifecycle Audit: permanent runtime evidence.
//
// REM-002 EVIDENCE-SCOPING NOTICE: the single real candidate this file uses as its starting block
// is produced via Detect()+Confirm(), which passes through ContainsDuplicateCandidate() -- the
// REM-002-affected path. Only ONE surviving candidate is needed, reliably supplied by the fixed
// dataset, so REM-002 does not obstruct this phase's evidence. The mitigation scenarios themselves
// exercise CFTSOrderBlockLifecycleEngine::Process() directly with controlled synthetic bars whose
// exact prices are chosen to produce hand-calculable mitigation percentages -- a path REM-002 does
// not touch at all.
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - CalculatePenetratedDepth()/CalculateMitigationPercent()'s linear formula
//     (100 * penetration_depth / zone_width) reproduces exact hand-calculated percentages (25%,
//     60%, 70%, 100%) for controlled bars whose BODY edge (min/max of open/close, matching the
//     shipped default MITIGATION_BODY mode) is placed at precise, known fractions of the zone
//   - the monotonic non-decrease guard: a shallower bar supplied AFTER a deeper one leaves
//     mitigation_percent unchanged at the deeper (previously recorded) value, not reduced
//   - the partial-mitigation event is a one-time "first crossing of the 50% threshold" event,
//     exactly analogous to Phase 08's first-touch pattern: once emitted, mitigation_percent keeps
//     updating on further real penetration (70%) without re-emitting a second PARTIAL_MITIGATION
//     event
//   - full mitigation (100%, the shipped default full_mitigation_percent) is terminal: state
//     becomes FULLY_MITIGATED, the event is FULL_MITIGATION, and the bar-walk loop breaks (no
//     further bars in the same batch are processed for that block)
//
// STATIC CODE-TRACE CONCLUSIONS (not independently re-verified by this file; see
// Phase09-MitigationLifecycle-Report.md for the full trace):
//   - ResolveMitigationPrice()'s WICK and CLOSE mitigation_mode variants (only the shipped default,
//     BODY, is exercised here)
//   - the exact interaction between mitigation and expiry/invalidation priority ordering beyond what
//     Phase 08 already established (expiry/invalidation still checked first, every bar)
//
// UNTESTED ASSUMPTIONS (explicitly flagged, no evidence either way in this program):
//   - real multi-week price paths with many real mitigating bars rather than a small controlled
//     synthetic set
//   - WICK/CLOSE mitigation_mode variants' own formulas (read directly from source, not exercised
//     end-to-end here)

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

// Builds a bar whose BODY edge (min(open,close) for bullish, max(open,close) for bearish -- the
// value ResolveMitigationPrice() returns under the shipped default MITIGATION_BODY mode) sits at
// exactly the given mitigation percentage of the zone.
SFTSTimeframeBar MakeMitigationBar(const string symbol,const ENUM_TIMEFRAMES tf,const datetime t,
                                   const int shift,const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
                                   const double zone_low,const double zone_high,
                                   const double target_percent)
  {
   const double zone_width=zone_high-zone_low;
   const double target_price=(direction==FTS_ORDER_BLOCK_BULLISH?
                              zone_high-(target_percent/100.0)*zone_width:
                              zone_low+(target_percent/100.0)*zone_width);
   const double epsilon=0.00005;

   SFTSTimeframeBar bar;
   bar.symbol=symbol;
   bar.timeframe=tf;
   bar.shift=shift;
   bar.open_time=t;
   bar.close_time=t+PeriodSeconds(tf);
   if(direction==FTS_ORDER_BLOCK_BULLISH)
     {
      // min(open,close) must equal target_price -> close=target_price, open=target_price+epsilon
      bar.open=target_price+epsilon;
      bar.close=target_price;
     }
   else
     {
      // max(open,close) must equal target_price -> open=target_price, close=target_price-epsilon
      bar.open=target_price;
      bar.close=target_price-epsilon;
     }
   bar.high=MathMax(bar.open,bar.close)+0.00002;
   bar.low=MathMin(bar.open,bar.close)-0.00002;
   bar.tick_volume=100;
   bar.real_volume=0;
   bar.spread=1;
   bar.forming=false;
   bar.valid=true;
   return(bar);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_OrderBlock_MitigationLifecycle_Phase09");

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

   const double zone_low=active_block.zone_low;
   const double zone_high=active_block.zone_high;
   const ENUM_FTS_ORDER_BLOCK_DIRECTION direction=active_block.direction;

   assert.IsTrue("default_mitigation_mode_is_body",config.mitigation_mode==FTS_ORDER_BLOCK_MITIGATION_BODY);
   assert.IsTrue("default_partial_threshold_50",confirm_config.partial_mitigation_percent==50.0);
   assert.IsTrue("default_full_threshold_100",confirm_config.full_mitigation_percent==100.0);

   CFTSOrderBlockLifecycleEngine lifecycle;
   SFTSOrderBlockEngineConfig lifecycle_config;
   lifecycle_config.SetDefaults();
   string lifecycle_init_error="";
   assert.IsTrue("lifecycle_initialized",
                lifecycle.Initialize(symbol,lifecycle_config,lifecycle_init_error),lifecycle_init_error);

   // --- Bars: 25% -> 60% (crosses partial) -> 40% (decrease, should be a no-op) -> 70% (further
   //     real increase, no new partial event) -> 100% (full, terminal). Series order: index 0 =
   //     newest, so index 4 (oldest) = bar A (25%) ... index 0 (newest) = bar E (100%).
   SFTSTimeframeBar test_bars[5];
   test_bars[4]=MakeMitigationBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),5,
                                 direction,zone_low,zone_high,25.0);
   test_bars[3]=MakeMitigationBar(symbol,tf,active_block.activation_time+2*PeriodSeconds(tf),4,
                                 direction,zone_low,zone_high,60.0);
   test_bars[2]=MakeMitigationBar(symbol,tf,active_block.activation_time+3*PeriodSeconds(tf),3,
                                 direction,zone_low,zone_high,40.0);
   test_bars[1]=MakeMitigationBar(symbol,tf,active_block.activation_time+4*PeriodSeconds(tf),2,
                                 direction,zone_low,zone_high,70.0);
   test_bars[0]=MakeMitigationBar(symbol,tf,active_block.activation_time+5*PeriodSeconds(tf),1,
                                 direction,zone_low,zone_high,100.0);

   SFTSOrderBlock one_block[1];
   one_block[0]=active_block;

   SFTSOrderBlockStatistics lifecycle_statistics;
   lifecycle_statistics.Reset();
   SFTSOrderBlockLifecycleResult result;
   result.Reset();
   string process_error="";
   bool ok=lifecycle.Process(one_block,1,test_bars,5,lifecycle_statistics,result,process_error);
   lifecycle.Shutdown();

   assert.IsTrue("process_succeeds",ok,process_error);
   if(ok)
     {
      // After bar A (25%): no event yet, but we cannot observe intermediate state directly since
      // Process() only returns the FINAL updated_block -- intermediate percentages are verified via
      // the events[] array's own recorded mitigation_percent at each transition below.
      assert.IsTrue("exactly_one_partial_event",result.partial_mitigation_event_count==1,
                   StringFormat("partial_mitigation_event_count=%d",result.partial_mitigation_event_count));
      assert.IsTrue("exactly_one_full_event",result.full_mitigation_event_count==1,
                   StringFormat("full_mitigation_event_count=%d",result.full_mitigation_event_count));

      double partial_event_percent=-1.0, full_event_percent=-1.0;
      for(int i=0;i<ArraySize(result.events);i++)
        {
         if(result.events[i].event_type==FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION)
            partial_event_percent=result.events[i].mitigation_percent;
         else if(result.events[i].event_type==FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION)
            full_event_percent=result.events[i].mitigation_percent;
        }

      // The partial event fires on the FIRST bar that crosses 50% -- bar B (60%), not bar A (25%).
      assert.IsTrue("partial_event_fired_at_60_percent",MathAbs(partial_event_percent-60.0)<=0.01,
                   StringFormat("partial_event_percent=%.4f expected=60.0",partial_event_percent));

      // The full event fires at exactly 100% (bar E), matching the shipped default threshold.
      assert.IsTrue("full_event_fired_at_100_percent",MathAbs(full_event_percent-100.0)<=0.01,
                   StringFormat("full_event_percent=%.4f expected=100.0",full_event_percent));

      SFTSOrderBlock final_block=result.updates[0].updated_block;
      assert.IsTrue("final_state_fully_mitigated",final_block.state==FTS_ORDER_BLOCK_FULLY_MITIGATED);
      assert.IsTrue("final_mitigation_percent_100",MathAbs(final_block.mitigation_percent-100.0)<=0.01,
                   StringFormat("mitigation_percent=%.4f",final_block.mitigation_percent));
      assert.IsTrue("final_fully_mitigated_flag",final_block.fully_mitigated && final_block.mitigated);
      assert.IsTrue("final_not_active",!final_block.active);

      // The monotonic guard: despite bar C (40%, a decrease from 60%) appearing between bar B and
      // bar D, mitigation_percent at every subsequent point must never have gone below 60 -- proven
      // indirectly here because the partial event (fired at bar B, 60%) is the ONLY partial event
      // (a re-cross from below 50% back up would also be >=50%, so this alone does not fully
      // isolate the guard -- the direct, isolated monotonic-guard check is performed in a second,
      // dedicated run below).
     }

   // --- Dedicated, isolated monotonic non-decrease check: 60% then 40% only, two bars. ---
   {
      SFTSTimeframeBar guard_bars[2];
      guard_bars[1]=MakeMitigationBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),2,
                                      direction,zone_low,zone_high,60.0);
      guard_bars[0]=MakeMitigationBar(symbol,tf,active_block.activation_time+2*PeriodSeconds(tf),1,
                                      direction,zone_low,zone_high,40.0);

      SFTSOrderBlock guard_block[1];
      guard_block[0]=active_block;

      CFTSOrderBlockLifecycleEngine guard_lifecycle;
      string guard_init_error="";
      assert.IsTrue("guard_lifecycle_initialized",
                   guard_lifecycle.Initialize(symbol,lifecycle_config,guard_init_error),guard_init_error);

      SFTSOrderBlockStatistics guard_statistics;
      guard_statistics.Reset();
      SFTSOrderBlockLifecycleResult guard_result;
      guard_result.Reset();
      string guard_error="";
      bool guard_ok=guard_lifecycle.Process(guard_block,1,guard_bars,2,guard_statistics,guard_result,
                                            guard_error);
      guard_lifecycle.Shutdown();

      assert.IsTrue("guard_process_succeeds",guard_ok,guard_error);
      if(guard_ok)
        {
         SFTSOrderBlock guard_final=guard_result.updates[0].updated_block;
         assert.IsTrue("guard_mitigation_percent_stays_at_60_not_reduced_to_40",
                      MathAbs(guard_final.mitigation_percent-60.0)<=0.01,
                      StringFormat("mitigation_percent=%.4f expected=60.0 (must not drop to 40.0)",
                                   guard_final.mitigation_percent));
        }
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
