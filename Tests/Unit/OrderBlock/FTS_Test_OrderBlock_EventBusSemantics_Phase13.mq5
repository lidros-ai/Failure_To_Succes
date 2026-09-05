#property strict
#property script_show_confirm false

// Program 9, Phase 13 -- EventBus Semantic-Correctness Verification: permanent runtime evidence.
//
// REM-002 EVIDENCE-SCOPING NOTICE: this phase's setup uses one real candidate (via
// Detect()+Confirm(), which passes through the REM-002-affected ContainsDuplicateCandidate()) --
// only ONE surviving candidate is needed, reliably supplied by the fixed dataset, so REM-002 does
// not obstruct this phase's evidence. The lifecycle scenarios and EventBus mapping this file
// exercises are entirely outside REM-002's code path.
//
// SCOPE NOTE: the full commit/publish PIPELINE (QueuePendingOrderBlockEvent() ->
// CommitPendingOrderBlockEvents() -> Stage 5 publish loop) lives inside the top-level
// CFTSOrderBlockEngine coordinator, which this program has repeatedly confirmed is infeasible to
// wire live in this environment (Phase 06's FindPersistentBlockIndex(), Phase 10's "consumed"
// flag/staging pipeline, Phase 11's BuildLifecycleInput() all share this same constraint). However,
// the actual SEMANTIC MAPPING this phase must verify --
// CFTSEventBus::PublishCommittedOrderBlockEvent(), in Core/FTS_EventBus.mqh -- is a public method of
// the EventBus class itself, decoupled from the OrderBlock coordinator, and IS directly
// instantiable and testable in isolation. This file bridges the gap: real market data drives real
// internal lifecycle events (event_type) via CFTSOrderBlockLifecycleEngine (already proven
// real-executable in Phases 08-10), and each resulting internal event_type is then fed directly
// into a freshly-instantiated CFTSEventBus to verify the semantic mapping AND actual subscriber
// delivery, without needing the infeasible-to-wire coordinator's own staging plumbing.
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - PublishCommittedOrderBlockEvent()'s semantic mapping for all six lifecycle event types this
//     program has directly produced via real/controlled data in Phases 08-10: TOUCHED ->
//     ORDER_BLOCK_COMMITTED (catch-all default); PARTIAL_MITIGATION -> ORDER_BLOCK_MITIGATED;
//     FULL_MITIGATION -> ORDER_BLOCK_MITIGATED; INVALIDATED -> ORDER_BLOCK_INVALIDATED; EXPIRED ->
//     ORDER_BLOCK_INVALIDATED (the SAME bus event type as INVALIDATED -- a semantic conflation, not
//     a defect against any documented contract, but a genuine finding); ARCHIVED ->
//     ORDER_BLOCK_CONSUMED
//   - each mapped event is ACTUALLY DELIVERED to a real registered/subscribed
//     CFTSEventSubscriber with the correct .type, not merely computed as a local variable
//   - fingerprint-based duplicate suppression: re-publishing the identical fingerprint returns
//     duplicate_suppressed=true and does not re-deliver to the subscriber
//
// STATIC CODE-TRACE CONCLUSIONS (not independently re-verified by this file):
//   - the full coordinator-level staging pipeline (QueuePendingOrderBlockEvent() ->
//     CommitPendingOrderBlockEvents()) that actually calls PublishCommittedOrderBlockEvent() in
//     production, with real fingerprints derived from committed block/event state -- this file
//     calls the mapping function directly with synthetic fingerprints, proving the MAPPING is
//     correct but not re-proving the staging pipeline that surrounds it in production (same
//     limitation already recorded for the "consumed" flag in Phase 10)
//
// UNTESTED / REQUIRES TARGETED VALIDATION (explicitly flagged, no evidence either way):
//   - CANDIDATE_CREATED/CONFIRMED/ACTIVATED event types' own mapping (all three fall into the same
//     COMMITTED catch-all as TOUCHED by the same code path, so this is a low-risk extrapolation, but
//     not independently exercised in this file)
//   - the full coordinator's own fingerprint construction and staging correctness (Phase 10/11's
//     already-recorded coordinator-level gap)

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh>

// Minimal test subscriber: records every delivered event's type and fingerprint (text_value_1).
class CTestOrderBlockSubscriber : public CFTSEventSubscriber
  {
public:
   int    delivered_count;
   ENUM_FTS_EVENT_TYPE last_type;
   string last_fingerprint;

   CTestOrderBlockSubscriber() { delivered_count=0; last_type=FTS_EVENT_NONE; last_fingerprint=""; }

   virtual string SubscriberName() override { return("Phase13TestSubscriber"); }

   virtual bool OnEvent(SFTSEvent &event,string &error_message) override
     {
      error_message="";
      delivered_count++;
      last_type=event.type;
      last_fingerprint=event.text_value_1;
      return(true);
     }
  };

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

// Feeds one internal lifecycle event_type into a fresh EventBus, asserts the resulting bus event
// type matches expectation, AND that a registered subscriber actually received it.
void CheckMapping(CFTSTestAssert &assert,const string case_name,
                  const ENUM_FTS_ORDER_BLOCK_EVENT_TYPE internal_event_type,
                  const ENUM_FTS_EVENT_TYPE expected_bus_type,const string symbol,
                  const ENUM_TIMEFRAMES tf)
  {
   CFTSEventBus bus;
   SFTSEventBusConfig bus_config;
   bus_config.SetDefaults();
   string bus_init_error="";
   bool bus_ok=bus.Initialize(bus_config,NULL,NULL,NULL,bus_init_error);
   assert.IsTrue(case_name+"_bus_initialized",bus_ok,bus_init_error);
   if(!bus_ok) return;

   CTestOrderBlockSubscriber subscriber;
   string reg_error="";
   assert.IsTrue(case_name+"_subscriber_registered",bus.RegisterSubscriber(GetPointer(subscriber),reg_error),
                reg_error);

   string sub_error="";
   assert.IsTrue(case_name+"_subscribed_committed",
                bus.Subscribe("Phase13TestSubscriber",FTS_EVENT_ORDER_BLOCK_COMMITTED,100,sub_error),
                sub_error);
   assert.IsTrue(case_name+"_subscribed_mitigated",
                bus.Subscribe("Phase13TestSubscriber",FTS_EVENT_ORDER_BLOCK_MITIGATED,100,sub_error),
                sub_error);
   assert.IsTrue(case_name+"_subscribed_invalidated",
                bus.Subscribe("Phase13TestSubscriber",FTS_EVENT_ORDER_BLOCK_INVALIDATED,100,sub_error),
                sub_error);
   assert.IsTrue(case_name+"_subscribed_consumed",
                bus.Subscribe("Phase13TestSubscriber",FTS_EVENT_ORDER_BLOCK_CONSUMED,100,sub_error),
                sub_error);

   const string fingerprint=StringFormat("Phase13_%s_%d",case_name,(int)TimeLocal());

   SFTSEvent event;
   event.Reset();
   event.source="Phase13Test";
   event.symbol=symbol;
   event.timeframe=tf;
   event.priority=FTS_EVENT_PRIORITY_NORMAL;
   event.dispatch_mode=FTS_EVENT_DISPATCH_SYNCHRONOUS;

   bool duplicate_suppressed=false;
   string publish_error="";
   bool published=bus.PublishCommittedOrderBlockEvent(fingerprint,(int)internal_event_type,event,
                                                       duplicate_suppressed,publish_error);

   assert.IsTrue(case_name+"_publish_succeeds",published,publish_error);
   assert.IsTrue(case_name+"_not_duplicate_first_time",!duplicate_suppressed);
   assert.IsTrue(case_name+"_bus_type_matches_expected",event.type==expected_bus_type,
                StringFormat("got=%d expected=%d",(int)event.type,(int)expected_bus_type));
   assert.IsTrue(case_name+"_subscriber_received_one",subscriber.delivered_count==1,
                StringFormat("delivered_count=%d",subscriber.delivered_count));
   assert.IsTrue(case_name+"_subscriber_received_correct_type",subscriber.last_type==expected_bus_type,
                StringFormat("got=%d expected=%d",(int)subscriber.last_type,(int)expected_bus_type));
   assert.IsTrue(case_name+"_subscriber_received_correct_fingerprint",
                subscriber.last_fingerprint==fingerprint);

   // Re-publish the identical fingerprint: must be suppressed as a duplicate and must NOT re-deliver.
   SFTSEvent event2;
   event2.Reset();
   event2.source="Phase13Test";
   event2.symbol=symbol;
   event2.timeframe=tf;
   event2.priority=FTS_EVENT_PRIORITY_NORMAL;
   event2.dispatch_mode=FTS_EVENT_DISPATCH_SYNCHRONOUS;

   bool duplicate_suppressed2=false;
   string publish_error2="";
   bool published2=bus.PublishCommittedOrderBlockEvent(fingerprint,(int)internal_event_type,event2,
                                                        duplicate_suppressed2,publish_error2);

   assert.IsTrue(case_name+"_republish_returns_true",published2,publish_error2);
   assert.IsTrue(case_name+"_republish_flagged_duplicate",duplicate_suppressed2);
   assert.IsTrue(case_name+"_republish_not_redelivered",subscriber.delivered_count==1,
                StringFormat("delivered_count=%d (expected still 1)",subscriber.delivered_count));
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_OrderBlock_EventBusSemantics_Phase13");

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
   const double zone_low=active_block.zone_low;
   const double zone_high=active_block.zone_high;
   const double invalidation_level=active_block.invalidation_level;
   const ENUM_FTS_ORDER_BLOCK_DIRECTION direction=active_block.direction;

   // === Produce a real TOUCHED event. ===
     {
      CFTSOrderBlockLifecycleEngine lifecycle;
      SFTSOrderBlockEngineConfig lcfg;
      lcfg.SetDefaults();
      string init_error="";
      assert.IsTrue("touched_lifecycle_initialized",lifecycle.Initialize(symbol,lcfg,init_error),
                   init_error);

      SFTSTimeframeBar touch_bars[1];
      touch_bars[0]=MakeMitigationBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),1,
                                     direction,zone_low,zone_high,10.0);

      SFTSOrderBlock block[1];
      block[0]=active_block;

      SFTSOrderBlockStatistics stats;
      stats.Reset();
      SFTSOrderBlockLifecycleResult result;
      result.Reset();
      string process_error="";
      bool ok=lifecycle.Process(block,1,touch_bars,1,stats,result,process_error);
      lifecycle.Shutdown();

      assert.IsTrue("touched_process_succeeds",ok,process_error);
      if(ok)
        {
         bool found=false;
         for(int i=0;i<ArraySize(result.events);i++)
            if(result.events[i].event_type==FTS_ORDER_BLOCK_EVENT_TOUCHED) { found=true; break; }
         assert.IsTrue("touched_event_present",found);
         if(found)
            CheckMapping(assert,"touched",FTS_ORDER_BLOCK_EVENT_TOUCHED,
                        FTS_EVENT_ORDER_BLOCK_COMMITTED,symbol,tf);
        }
     }

   // === Produce a real PARTIAL_MITIGATION and FULL_MITIGATION event. ===
     {
      CFTSOrderBlockLifecycleEngine lifecycle;
      SFTSOrderBlockEngineConfig lcfg;
      lcfg.SetDefaults();
      string init_error="";
      assert.IsTrue("mitigation_lifecycle_initialized",lifecycle.Initialize(symbol,lcfg,init_error),
                   init_error);

      SFTSTimeframeBar mit_bars[2];
      mit_bars[1]=MakeMitigationBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),2,
                                    direction,zone_low,zone_high,60.0);
      mit_bars[0]=MakeMitigationBar(symbol,tf,active_block.activation_time+2*PeriodSeconds(tf),1,
                                    direction,zone_low,zone_high,100.0);

      SFTSOrderBlock block[1];
      block[0]=active_block;

      SFTSOrderBlockStatistics stats;
      stats.Reset();
      SFTSOrderBlockLifecycleResult result;
      result.Reset();
      string process_error="";
      bool ok=lifecycle.Process(block,1,mit_bars,2,stats,result,process_error);
      lifecycle.Shutdown();

      assert.IsTrue("mitigation_process_succeeds",ok,process_error);
      if(ok)
        {
         bool found_partial=false, found_full=false;
         for(int i=0;i<ArraySize(result.events);i++)
           {
            if(result.events[i].event_type==FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION)
               found_partial=true;
            if(result.events[i].event_type==FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION)
               found_full=true;
           }
         assert.IsTrue("partial_mitigation_event_present",found_partial);
         assert.IsTrue("full_mitigation_event_present",found_full);
         if(found_partial)
            CheckMapping(assert,"partial_mitigation",FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION,
                        FTS_EVENT_ORDER_BLOCK_MITIGATED,symbol,tf);
         if(found_full)
            CheckMapping(assert,"full_mitigation",FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION,
                        FTS_EVENT_ORDER_BLOCK_MITIGATED,symbol,tf);
        }
     }

   // === Produce a real INVALIDATED event (archival disabled to isolate the single event type). ===
     {
      CFTSOrderBlockLifecycleEngine lifecycle;
      SFTSOrderBlockEngineConfig lcfg;
      lcfg.SetDefaults();
      lcfg.archive_invalidated_blocks=false;
      string init_error="";
      assert.IsTrue("invalidated_lifecycle_initialized",lifecycle.Initialize(symbol,lcfg,init_error),
                   init_error);

      SFTSTimeframeBar inv_bars[1];
      inv_bars[0]=MakeCloseBreachBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),1,
                                    direction,invalidation_level,20.0);

      SFTSOrderBlock block[1];
      block[0]=active_block;

      SFTSOrderBlockStatistics stats;
      stats.Reset();
      SFTSOrderBlockLifecycleResult result;
      result.Reset();
      string process_error="";
      bool ok=lifecycle.Process(block,1,inv_bars,1,stats,result,process_error);
      lifecycle.Shutdown();

      assert.IsTrue("invalidated_process_succeeds",ok,process_error);
      if(ok)
        {
         assert.IsTrue("invalidated_exactly_one_event",ArraySize(result.events)==1,
                      StringFormat("event_count=%d",ArraySize(result.events)));
         if(ArraySize(result.events)==1 &&
            result.events[0].event_type==FTS_ORDER_BLOCK_EVENT_INVALIDATED)
            CheckMapping(assert,"invalidated",FTS_ORDER_BLOCK_EVENT_INVALIDATED,
                        FTS_EVENT_ORDER_BLOCK_INVALIDATED,symbol,tf);
         else
            assert.Fail("invalidated_event_present",
                       StringFormat("expected sole event INVALIDATED, event_count=%d",
                                    ArraySize(result.events)));
        }
     }

   // === Produce a real EXPIRED event -- proves EXPIRED maps to the SAME bus type as INVALIDATED. ===
     {
      CFTSOrderBlockLifecycleEngine lifecycle;
      SFTSOrderBlockEngineConfig lcfg;
      lcfg.SetDefaults();
      lcfg.order_block_expiry_bars=2;
      string init_error="";
      assert.IsTrue("expired_lifecycle_initialized",lifecycle.Initialize(symbol,lcfg,init_error),
                   init_error);

      SFTSTimeframeBar exp_bars[3];
      exp_bars[2]=MakeFarAwayBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),3,
                                direction,zone_low,zone_high,300.0);
      exp_bars[1]=MakeFarAwayBar(symbol,tf,active_block.activation_time+2*PeriodSeconds(tf),2,
                                direction,zone_low,zone_high,300.0);
      exp_bars[0]=MakeFarAwayBar(symbol,tf,active_block.activation_time+3*PeriodSeconds(tf),1,
                                direction,zone_low,zone_high,300.0);

      SFTSOrderBlock block[1];
      block[0]=active_block;

      SFTSOrderBlockStatistics stats;
      stats.Reset();
      SFTSOrderBlockLifecycleResult result;
      result.Reset();
      string process_error="";
      bool ok=lifecycle.Process(block,1,exp_bars,3,stats,result,process_error);
      lifecycle.Shutdown();

      assert.IsTrue("expired_process_succeeds",ok,process_error);
      if(ok)
        {
         assert.IsTrue("expired_exactly_one_event",ArraySize(result.events)==1,
                      StringFormat("event_count=%d",ArraySize(result.events)));
         if(ArraySize(result.events)==1 &&
            result.events[0].event_type==FTS_ORDER_BLOCK_EVENT_EXPIRED)
            CheckMapping(assert,"expired",FTS_ORDER_BLOCK_EVENT_EXPIRED,
                        FTS_EVENT_ORDER_BLOCK_INVALIDATED,symbol,tf);
         else
            assert.Fail("expired_event_present",
                       StringFormat("expected sole event EXPIRED, event_count=%d",
                                    ArraySize(result.events)));
        }
     }

   // === Produce a real ARCHIVED event (full mitigation, preserve_mitigated_blocks=false). ===
     {
      CFTSOrderBlockLifecycleEngine lifecycle;
      SFTSOrderBlockEngineConfig lcfg;
      lcfg.SetDefaults();
      lcfg.preserve_mitigated_blocks=false;
      string init_error="";
      assert.IsTrue("archived_lifecycle_initialized",lifecycle.Initialize(symbol,lcfg,init_error),
                   init_error);

      SFTSTimeframeBar arc_bars[1];
      arc_bars[0]=MakeMitigationBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),1,
                                   direction,zone_low,zone_high,100.0);

      SFTSOrderBlock block[1];
      block[0]=active_block;

      SFTSOrderBlockStatistics stats;
      stats.Reset();
      SFTSOrderBlockLifecycleResult result;
      result.Reset();
      string process_error="";
      bool ok=lifecycle.Process(block,1,arc_bars,1,stats,result,process_error);
      lifecycle.Shutdown();

      assert.IsTrue("archived_process_succeeds",ok,process_error);
      if(ok)
        {
         bool found=false;
         for(int i=0;i<ArraySize(result.events);i++)
            if(result.events[i].event_type==FTS_ORDER_BLOCK_EVENT_ARCHIVED) { found=true; break; }
         assert.IsTrue("archived_event_present",found);
         if(found)
            CheckMapping(assert,"archived",FTS_ORDER_BLOCK_EVENT_ARCHIVED,
                        FTS_EVENT_ORDER_BLOCK_CONSUMED,symbol,tf);
        }
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
