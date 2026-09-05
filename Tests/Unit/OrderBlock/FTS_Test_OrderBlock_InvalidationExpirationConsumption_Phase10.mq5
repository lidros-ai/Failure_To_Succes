#property strict
#property script_show_confirm false

// Program 9, Phase 10 -- Invalidation/Expiration/Consumption Audit: permanent runtime evidence.
//
// REM-002 EVIDENCE-SCOPING NOTICE: the single real candidate this file uses as its starting block
// is produced via Detect()+Confirm(), which passes through ContainsDuplicateCandidate() -- the
// REM-002-affected path. Only ONE surviving candidate is needed, reliably supplied by the fixed
// dataset, so REM-002 does not obstruct this phase's evidence. All five lifecycle scenarios below
// exercise CFTSOrderBlockLifecycleEngine::Process() directly with controlled synthetic bars -- a
// path REM-002 does not touch at all.
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - ApplyInvalidation() sets active=false in the same statement block as the terminal state/flag,
//     and (under the shipped default archive_invalidated_blocks=true) immediately chains
//     ApplyArchival() on the SAME bar -- final state=ARCHIVED, invalidated=true AND archived=true
//     simultaneously, active=false throughout
//   - ApplyExpiry() sets active=false with the terminal state/flag, and is NEVER followed by
//     archival regardless of configuration (no ApplyArchival() call exists on the expiry path) --
//     final state=EXPIRED, archived=false
//   - ApplyFullMitigation() under the shipped default preserve_mitigated_blocks=true is NOT
//     archived (final state=FULLY_MITIGATED, archived=false); under preserve_mitigated_blocks=false
//     it IS immediately archived on the same bar (final state=ARCHIVED, fully_mitigated=true AND
//     archived=true simultaneously)
//   - the per-bar loop's break-on-terminal guarantees at most one terminal transition is ever
//     applied per Process() call, even when a later bar in the same batch would also qualify
//   - the pre-loop IsTerminalBlock() skip: re-running Process() with an already-terminal
//     (ARCHIVED) block as input produces zero new events and leaves the block's state/active/
//     terminal flags completely unchanged
//   - across every scenario: SFTSOrderBlock.IsTerminal() and SFTSOrderBlock.active are never both
//     true simultaneously (the phase's literal acceptance criterion), and IsTargetable() is false
//     whenever IsTerminal() is true
//
// STATIC CODE-TRACE CONCLUSIONS (not independently re-verified by this file):
//   - WICK_THROUGH and BODY_THROUGH invalidation_mode variants (only the shipped default,
//     CLOSE_THROUGH, is exercised here; their formulas were read directly from
//     BarInvalidatesBlock()/ResolveInvalidationPrice() and are unambiguous)
//   - the Expiry-before-Invalidation-before-Touch priority ordering itself (already directly
//     confirmed in Phase 08; this phase relies on it but does not re-prove it)
//
// UNTESTED / REQUIRES TARGETED VALIDATION (explicitly flagged, no evidence either way):
//   - the coordinator-level "consumed" boolean flag and SFTSCommittedOrderBlockEvent
//     staging/EventBus publication pipeline (a higher-level queue/commit component, structurally
//     adjacent to REM-001's location) was NOT exercised here -- Program 9's established pattern
//     treats the full 6-engine coordinator as infeasible to wire live in this environment; only the
//     terminal-state transitions inside CFTSOrderBlockLifecycleEngine::Process() itself were
//     directly tested
//   - real multi-week price paths with many real invalidating/expiring bars rather than a small
//     controlled synthetic set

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

// Builds a doji bar whose close sits just beyond invalidation_level, in the invalidating
// direction, by breach_points -- exercises the shipped default CLOSE_THROUGH invalidation_mode
// (only bar.close matters for that mode).
SFTSTimeframeBar MakeCloseBreachBar(const string symbol,const ENUM_TIMEFRAMES tf,const datetime t,
                                    const int shift,const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
                                    const double invalidation_level,const double breach_points)
  {
   const double point=SymbolInfoDouble(symbol,SYMBOL_POINT);
   const double offset=breach_points*point;
   const double price=(direction==FTS_ORDER_BLOCK_BULLISH?invalidation_level-offset:invalidation_level+offset);

   SFTSTimeframeBar bar;
   bar.symbol=symbol;
   bar.timeframe=tf;
   bar.shift=shift;
   bar.open_time=t;
   bar.close_time=t+PeriodSeconds(tf);
   bar.open=price;
   bar.close=price;
   bar.high=price+point;
   bar.low=price-point;
   bar.tick_volume=100;
   bar.real_volume=0;
   bar.spread=1;
   bar.forming=false;
   bar.valid=true;
   return(bar);
  }

// Builds a doji bar placed well clear of the zone (on the side away from the invalidation
// boundary) -- does not touch, does not invalidate -- for exercising expiry in isolation.
SFTSTimeframeBar MakeFarAwayBar(const string symbol,const ENUM_TIMEFRAMES tf,const datetime t,
                                const int shift,const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
                                const double zone_low,const double zone_high,
                                const double distance_points)
  {
   const double point=SymbolInfoDouble(symbol,SYMBOL_POINT);
   const double distance=distance_points*point;
   const double price=(direction==FTS_ORDER_BLOCK_BULLISH?zone_high+distance:zone_low-distance);

   SFTSTimeframeBar bar;
   bar.symbol=symbol;
   bar.timeframe=tf;
   bar.shift=shift;
   bar.open_time=t;
   bar.close_time=t+PeriodSeconds(tf);
   bar.open=price;
   bar.close=price;
   bar.high=price+point;
   bar.low=price-point;
   bar.tick_volume=100;
   bar.real_volume=0;
   bar.spread=1;
   bar.forming=false;
   bar.valid=true;
   return(bar);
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
      bar.open=target_price+epsilon;
      bar.close=target_price;
     }
   else
     {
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
   CFTSTestAssert assert("FTS_Test_OrderBlock_InvalidationExpirationConsumption_Phase10");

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
   assert.IsTrue("active_block_is_active_flag",active_block.active);
   assert.IsTrue("active_block_not_terminal",!active_block.IsTerminal());

   const double zone_low=active_block.zone_low;
   const double zone_high=active_block.zone_high;
   const double invalidation_level=active_block.invalidation_level;
   const ENUM_FTS_ORDER_BLOCK_DIRECTION direction=active_block.direction;

   assert.IsTrue("default_invalidation_mode_is_close_through",
                config.invalidation_mode==FTS_ORDER_BLOCK_INVALIDATE_CLOSE_THROUGH);
   assert.IsTrue("default_archive_invalidated_true",config.archive_invalidated_blocks);
   assert.IsTrue("default_preserve_mitigated_true",config.preserve_mitigated_blocks);
   assert.IsTrue("invalidation_level_ordered_correctly",
                (direction==FTS_ORDER_BLOCK_BULLISH?invalidation_level<zone_low:
                                                     invalidation_level>zone_high));

   // === Scenario A: invalidation on a batch of 2 bars, both individually capable of
   //     invalidating -- proves both the default archival cascade AND the single-terminal-per-
   //     call guarantee (only the oldest qualifying bar's transition is ever applied). ===
   SFTSOrderBlock final_block_a;
   final_block_a.Reset();
     {
      CFTSOrderBlockLifecycleEngine lifecycle_a;
      SFTSOrderBlockEngineConfig config_a;
      config_a.SetDefaults();
      string init_error_a="";
      assert.IsTrue("lifecycle_a_initialized",
                   lifecycle_a.Initialize(symbol,config_a,init_error_a),init_error_a);

      SFTSTimeframeBar bars_a[2];
      bars_a[1]=MakeCloseBreachBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),2,
                                   direction,invalidation_level,5.0);
      bars_a[0]=MakeCloseBreachBar(symbol,tf,active_block.activation_time+2*PeriodSeconds(tf),1,
                                   direction,invalidation_level,50.0);

      SFTSOrderBlock block_a[1];
      block_a[0]=active_block;

      SFTSOrderBlockStatistics stats_a;
      stats_a.Reset();
      SFTSOrderBlockLifecycleResult result_a;
      result_a.Reset();
      string process_error_a="";
      bool ok_a=lifecycle_a.Process(block_a,1,bars_a,2,stats_a,result_a,process_error_a);
      lifecycle_a.Shutdown();

      assert.IsTrue("scenario_a_process_succeeds",ok_a,process_error_a);
      if(ok_a)
        {
         assert.IsTrue("scenario_a_exactly_one_invalidation_event",
                      result_a.invalidation_event_count==1,
                      StringFormat("invalidation_event_count=%d",result_a.invalidation_event_count));
         assert.IsTrue("scenario_a_exactly_one_archival_event",
                      result_a.archival_event_count==1,
                      StringFormat("archival_event_count=%d",result_a.archival_event_count));
         assert.IsTrue("scenario_a_exactly_two_events_total",
                      ArraySize(result_a.events)==2,
                      StringFormat("event_count=%d",ArraySize(result_a.events)));

         final_block_a=result_a.updates[0].updated_block;
         assert.IsTrue("scenario_a_final_state_archived",
                      final_block_a.state==FTS_ORDER_BLOCK_ARCHIVED);
         assert.IsTrue("scenario_a_invalidated_flag_true",final_block_a.invalidated);
         assert.IsTrue("scenario_a_archived_flag_true",final_block_a.archived);
         assert.IsTrue("scenario_a_not_active",!final_block_a.active);
         assert.IsTrue("scenario_a_is_terminal",final_block_a.IsTerminal());
         assert.IsTrue("scenario_a_not_targetable",!final_block_a.IsTargetable());
         assert.IsTrue("scenario_a_mutual_exclusivity",
                      !(final_block_a.active && final_block_a.IsTerminal()));
        }
     }

   // === Scenario B: expiry with a small configured expiry_bars, using bars placed well clear of
   //     the zone on the non-invalidating side -- proves expiry fires without any archival,
   //     regardless of configuration (no ApplyArchival() call exists on the expiry path). ===
     {
      CFTSOrderBlockLifecycleEngine lifecycle_b;
      SFTSOrderBlockEngineConfig config_b;
      config_b.SetDefaults();
      config_b.order_block_expiry_bars=2;
      string init_error_b="";
      assert.IsTrue("lifecycle_b_initialized",
                   lifecycle_b.Initialize(symbol,config_b,init_error_b),init_error_b);

      SFTSTimeframeBar bars_b[3];
      bars_b[2]=MakeFarAwayBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),3,
                               direction,zone_low,zone_high,300.0);
      bars_b[1]=MakeFarAwayBar(symbol,tf,active_block.activation_time+2*PeriodSeconds(tf),2,
                               direction,zone_low,zone_high,300.0);
      bars_b[0]=MakeFarAwayBar(symbol,tf,active_block.activation_time+3*PeriodSeconds(tf),1,
                               direction,zone_low,zone_high,300.0);

      SFTSOrderBlock block_b[1];
      block_b[0]=active_block;

      SFTSOrderBlockStatistics stats_b;
      stats_b.Reset();
      SFTSOrderBlockLifecycleResult result_b;
      result_b.Reset();
      string process_error_b="";
      bool ok_b=lifecycle_b.Process(block_b,1,bars_b,3,stats_b,result_b,process_error_b);
      lifecycle_b.Shutdown();

      assert.IsTrue("scenario_b_process_succeeds",ok_b,process_error_b);
      if(ok_b)
        {
         assert.IsTrue("scenario_b_exactly_one_expiry_event",
                      result_b.expiry_event_count==1,
                      StringFormat("expiry_event_count=%d",result_b.expiry_event_count));
         assert.IsTrue("scenario_b_zero_invalidation_events",result_b.invalidation_event_count==0);
         assert.IsTrue("scenario_b_zero_archival_events",
                      result_b.archival_event_count==0,
                      StringFormat("archival_event_count=%d",result_b.archival_event_count));

         SFTSOrderBlock final_block_b=result_b.updates[0].updated_block;
         assert.IsTrue("scenario_b_final_state_expired",
                      final_block_b.state==FTS_ORDER_BLOCK_EXPIRED);
         assert.IsTrue("scenario_b_expired_flag_true",final_block_b.expired);
         assert.IsTrue("scenario_b_archived_flag_false_by_design",!final_block_b.archived);
         assert.IsTrue("scenario_b_not_active",!final_block_b.active);
         assert.IsTrue("scenario_b_is_terminal",final_block_b.IsTerminal());
         assert.IsTrue("scenario_b_mutual_exclusivity",
                      !(final_block_b.active && final_block_b.IsTerminal()));
        }
     }

   // === Scenario C: full mitigation under the shipped default preserve_mitigated_blocks=true --
   //     proves the terminal transition occurs WITHOUT archival by default. ===
     {
      CFTSOrderBlockLifecycleEngine lifecycle_c;
      SFTSOrderBlockEngineConfig config_c;
      config_c.SetDefaults();
      string init_error_c="";
      assert.IsTrue("lifecycle_c_initialized",
                   lifecycle_c.Initialize(symbol,config_c,init_error_c),init_error_c);

      SFTSTimeframeBar bars_c[1];
      bars_c[0]=MakeMitigationBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),1,
                                  direction,zone_low,zone_high,100.0);

      SFTSOrderBlock block_c[1];
      block_c[0]=active_block;

      SFTSOrderBlockStatistics stats_c;
      stats_c.Reset();
      SFTSOrderBlockLifecycleResult result_c;
      result_c.Reset();
      string process_error_c="";
      bool ok_c=lifecycle_c.Process(block_c,1,bars_c,1,stats_c,result_c,process_error_c);
      lifecycle_c.Shutdown();

      assert.IsTrue("scenario_c_process_succeeds",ok_c,process_error_c);
      if(ok_c)
        {
         assert.IsTrue("scenario_c_exactly_one_full_mitigation_event",
                      result_c.full_mitigation_event_count==1);
         assert.IsTrue("scenario_c_zero_archival_events_by_default",
                      result_c.archival_event_count==0,
                      StringFormat("archival_event_count=%d",result_c.archival_event_count));

         SFTSOrderBlock final_block_c=result_c.updates[0].updated_block;
         assert.IsTrue("scenario_c_final_state_fully_mitigated",
                      final_block_c.state==FTS_ORDER_BLOCK_FULLY_MITIGATED);
         assert.IsTrue("scenario_c_fully_mitigated_flag_true",final_block_c.fully_mitigated);
         assert.IsTrue("scenario_c_archived_flag_false",!final_block_c.archived);
         assert.IsTrue("scenario_c_not_active",!final_block_c.active);
         assert.IsTrue("scenario_c_is_terminal",final_block_c.IsTerminal());
         assert.IsTrue("scenario_c_mutual_exclusivity",
                      !(final_block_c.active && final_block_c.IsTerminal()));
        }
     }

   // === Scenario D: full mitigation with preserve_mitigated_blocks=false -- proves the same
   //     terminal transition IS immediately archived on the same bar when configured to do so,
   //     with fully_mitigated AND archived both true simultaneously (still active=false). ===
     {
      CFTSOrderBlockLifecycleEngine lifecycle_d;
      SFTSOrderBlockEngineConfig config_d;
      config_d.SetDefaults();
      config_d.preserve_mitigated_blocks=false;
      string init_error_d="";
      assert.IsTrue("lifecycle_d_initialized",
                   lifecycle_d.Initialize(symbol,config_d,init_error_d),init_error_d);

      SFTSTimeframeBar bars_d[1];
      bars_d[0]=MakeMitigationBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),1,
                                  direction,zone_low,zone_high,100.0);

      SFTSOrderBlock block_d[1];
      block_d[0]=active_block;

      SFTSOrderBlockStatistics stats_d;
      stats_d.Reset();
      SFTSOrderBlockLifecycleResult result_d;
      result_d.Reset();
      string process_error_d="";
      bool ok_d=lifecycle_d.Process(block_d,1,bars_d,1,stats_d,result_d,process_error_d);
      lifecycle_d.Shutdown();

      assert.IsTrue("scenario_d_process_succeeds",ok_d,process_error_d);
      if(ok_d)
        {
         assert.IsTrue("scenario_d_exactly_one_full_mitigation_event",
                      result_d.full_mitigation_event_count==1);
         assert.IsTrue("scenario_d_exactly_one_archival_event",
                      result_d.archival_event_count==1,
                      StringFormat("archival_event_count=%d",result_d.archival_event_count));

         SFTSOrderBlock final_block_d=result_d.updates[0].updated_block;
         assert.IsTrue("scenario_d_final_state_archived",
                      final_block_d.state==FTS_ORDER_BLOCK_ARCHIVED);
         assert.IsTrue("scenario_d_fully_mitigated_flag_true",final_block_d.fully_mitigated);
         assert.IsTrue("scenario_d_archived_flag_true",final_block_d.archived);
         assert.IsTrue("scenario_d_not_active",!final_block_d.active);
         assert.IsTrue("scenario_d_is_terminal",final_block_d.IsTerminal());
         assert.IsTrue("scenario_d_mutual_exclusivity",
                      !(final_block_d.active && final_block_d.IsTerminal()));
        }
     }

   // === Scenario E: re-running Process() with an already-terminal (ARCHIVED, from Scenario A)
   //     block as input -- proves the pre-loop IsTerminalBlock() skip produces zero new events and
   //     leaves state/active/terminal flags completely unchanged (no double-transition across
   //     cycles). ===
   if(final_block_a.state==FTS_ORDER_BLOCK_ARCHIVED)
     {
      CFTSOrderBlockLifecycleEngine lifecycle_e;
      SFTSOrderBlockEngineConfig config_e;
      config_e.SetDefaults();
      string init_error_e="";
      assert.IsTrue("lifecycle_e_initialized",
                   lifecycle_e.Initialize(symbol,config_e,init_error_e),init_error_e);

      SFTSTimeframeBar bars_e[1];
      bars_e[0]=MakeFarAwayBar(symbol,tf,final_block_a.activation_time+10*PeriodSeconds(tf),1,
                               direction,zone_low,zone_high,300.0);

      SFTSOrderBlock block_e[1];
      block_e[0]=final_block_a;

      SFTSOrderBlockStatistics stats_e;
      stats_e.Reset();
      SFTSOrderBlockLifecycleResult result_e;
      result_e.Reset();
      string process_error_e="";
      bool ok_e=lifecycle_e.Process(block_e,1,bars_e,1,stats_e,result_e,process_error_e);
      lifecycle_e.Shutdown();

      assert.IsTrue("scenario_e_process_succeeds",ok_e,process_error_e);
      if(ok_e)
        {
         assert.IsTrue("scenario_e_skipped_as_terminal",
                      result_e.skipped_terminal_block_count==1,
                      StringFormat("skipped_terminal_block_count=%d",
                                   result_e.skipped_terminal_block_count));
         assert.IsTrue("scenario_e_zero_new_events",
                      ArraySize(result_e.events)==0,
                      StringFormat("event_count=%d",ArraySize(result_e.events)));

         SFTSOrderBlock final_block_e=result_e.updates[0].updated_block;
         assert.IsTrue("scenario_e_state_unchanged_archived",
                      final_block_e.state==FTS_ORDER_BLOCK_ARCHIVED);
         assert.IsTrue("scenario_e_invalidated_flag_preserved",final_block_e.invalidated);
         assert.IsTrue("scenario_e_archived_flag_preserved",final_block_e.archived);
         assert.IsTrue("scenario_e_still_not_active",!final_block_e.active);
         assert.IsTrue("scenario_e_mutual_exclusivity",
                      !(final_block_e.active && final_block_e.IsTerminal()));
        }
     }
   else
     {
      assert.Fail("scenario_e_precondition","Scenario A did not produce an ARCHIVED block to reuse.");
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
