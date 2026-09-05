#property strict
#property script_show_confirm false

// Program 9, Phase 15 -- Test Coverage: Tests/Scenario/MitigatedOrderBlock/, named per the
// repository audit brief's "Expected test files" list for Program 9.
//
// This is a SCENARIO test, distinct from the 12 Unit tests already produced across Phases 02-14:
// rather than isolating one lifecycle dimension, it walks a single real Order Block through its
// entire narrative arc -- detection, confirmation, activation, first touch, partial mitigation,
// full mitigation -- on real market data, then confirms the resulting internal events map
// correctly onto real EventBus publication. It composes evidence already independently proven in
// Phases 07 (zone construction), 08 (first-touch), 09 (mitigation percentages), 10 (terminal-state
// mutual exclusivity), and 13 (EventBus semantics) into one coherent end-to-end story, rather than
// re-proving any of those findings from scratch.
//
// REM-002 EVIDENCE-SCOPING NOTICE: this scenario's starting candidate is obtained via
// Detect()+Confirm(), which passes through the REM-002-affected ContainsDuplicateCandidate() --
// only ONE surviving candidate is needed, reliably supplied by the fixed dataset, so REM-002 does
// not obstruct this scenario. The mitigation lifecycle and EventBus steps are entirely outside
// REM-002's code path.
//
// DIRECTLY TESTED (this file, real executable evidence):
//   - the full narrative: real Detect() -> real structure-only Confirm() -> ACTIVE state -> first
//     TOUCHED event (gated exactly once) -> PARTIAL_MITIGATION at the 50% threshold -> subsequent
//     FULL_MITIGATION at 100%, terminal, active=false
//   - the resulting PARTIAL_MITIGATION and FULL_MITIGATION internal events both map to the correct
//     ORDER_BLOCK_MITIGATED EventBus type via a real, freshly-instantiated CFTSEventBus, with
//     confirmed subscriber delivery for each
//   - across the whole narrative: SFTSOrderBlock.active and .IsTerminal() are never both true at
//     the same time (Phase 10's acceptance criterion, re-confirmed in this end-to-end context)
//
// STATIC CODE-TRACE / NOT RE-TESTED HERE (already independently proven in cited phases; see those
// reports for full evidence):
//   - zone construction formulas (Phase 07); the first-touch gate's cross-cycle persistence and its
//     interaction with invalidation priority (Phase 08); the monotonic mitigation-percent guard
//     (Phase 09); the coordinator-level staging/publish pipeline surrounding the EventBus mapping
//     (Phase 13's own recorded gap, unchanged here)
//
// UNTESTED ASSUMPTIONS: the full 6-engine coordinator's own end-to-end wiring (confirmed
// infeasible to wire live throughout this program); a genuinely organic (not constructed)
// mitigation path across real, unmodified multi-week price action.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh>

class CScenarioSubscriber : public CFTSEventSubscriber
  {
public:
   int delivered_count;
   ENUM_FTS_EVENT_TYPE last_type;

   CScenarioSubscriber() { delivered_count=0; last_type=FTS_EVENT_NONE; }
   virtual string SubscriberName() override { return("MitigatedOrderBlockScenarioSubscriber"); }
   virtual bool OnEvent(SFTSEvent &event,string &error_message) override
     {
      error_message="";
      delivered_count++;
      last_type=event.type;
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
   geometry.label_text=StringFormat("ScenarioBOS_%d",break_index);
   geometry.object_key=StringFormat("ScenarioBOS_%s_%d_%d",symbol,(int)timeframe,break_index);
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
   CFTSTestAssert assert("FTS_Scenario_MitigatedOrderBlock");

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

   // --- Step 1: real detection. ---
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

   // --- Step 2: real structure-only confirmation -> ACTIVE state. ---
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
   assert.IsTrue("block_activated",active_block.state==FTS_ORDER_BLOCK_ACTIVE && active_block.active);
   assert.IsTrue("block_not_terminal_at_activation",!active_block.IsTerminal());
   assert.IsTrue("mutual_exclusivity_at_activation",
                !(active_block.active && active_block.IsTerminal()));

   const double zone_low=active_block.zone_low;
   const double zone_high=active_block.zone_high;
   const ENUM_FTS_ORDER_BLOCK_DIRECTION direction=active_block.direction;

   // --- Step 3: real lifecycle walk -- touch, partial mitigation, full mitigation. ---
   CFTSOrderBlockLifecycleEngine lifecycle;
   SFTSOrderBlockEngineConfig lcfg;
   lcfg.SetDefaults();
   string lifecycle_init_error="";
   assert.IsTrue("lifecycle_initialized",
                lifecycle.Initialize(symbol,lcfg,lifecycle_init_error),lifecycle_init_error);

   SFTSTimeframeBar narrative_bars[3];
   narrative_bars[2]=MakeMitigationBar(symbol,tf,active_block.activation_time+1*PeriodSeconds(tf),3,
                                      direction,zone_low,zone_high,10.0);  // first touch, shallow
   narrative_bars[1]=MakeMitigationBar(symbol,tf,active_block.activation_time+2*PeriodSeconds(tf),2,
                                      direction,zone_low,zone_high,60.0);  // crosses partial threshold
   narrative_bars[0]=MakeMitigationBar(symbol,tf,active_block.activation_time+3*PeriodSeconds(tf),1,
                                      direction,zone_low,zone_high,100.0); // full mitigation, terminal

   SFTSOrderBlock block[1];
   block[0]=active_block;

   SFTSOrderBlockStatistics lifecycle_statistics;
   lifecycle_statistics.Reset();
   SFTSOrderBlockLifecycleResult result;
   result.Reset();
   string process_error="";
   bool ok=lifecycle.Process(block,1,narrative_bars,3,lifecycle_statistics,result,process_error);
   lifecycle.Shutdown();

   assert.IsTrue("narrative_process_succeeds",ok,process_error);
   if(!ok)
     {
      CFTSTestResultReporter reporter0;
      string report_error0="";
      reporter0.Report(assert,report_error0);
      return;
     }

   assert.IsTrue("narrative_touch_event_fired",result.touch_event_count==1,
                StringFormat("touch_event_count=%d",result.touch_event_count));
   assert.IsTrue("narrative_partial_event_fired",result.partial_mitigation_event_count==1,
                StringFormat("partial_mitigation_event_count=%d",result.partial_mitigation_event_count));
   assert.IsTrue("narrative_full_event_fired",result.full_mitigation_event_count==1,
                StringFormat("full_mitigation_event_count=%d",result.full_mitigation_event_count));

   SFTSOrderBlock final_block=result.updates[0].updated_block;
   assert.IsTrue("narrative_final_state_fully_mitigated",
                final_block.state==FTS_ORDER_BLOCK_FULLY_MITIGATED);
   assert.IsTrue("narrative_final_mitigation_percent_100",
                MathAbs(final_block.mitigation_percent-100.0)<=0.01,
                StringFormat("mitigation_percent=%.4f",final_block.mitigation_percent));
   assert.IsTrue("narrative_final_not_active",!final_block.active);
   assert.IsTrue("narrative_final_is_terminal",final_block.IsTerminal());
   assert.IsTrue("narrative_mutual_exclusivity_at_end",
                !(final_block.active && final_block.IsTerminal()));

   SFTSOrderBlockEvent partial_event, full_event;
   bool found_partial=false, found_full=false;
   for(int i=0;i<ArraySize(result.events);i++)
     {
      if(result.events[i].event_type==FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION)
        {
         partial_event=result.events[i];
         found_partial=true;
        }
      if(result.events[i].event_type==FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION)
        {
         full_event=result.events[i];
         found_full=true;
        }
     }
   assert.IsTrue("narrative_partial_event_captured",found_partial);
   assert.IsTrue("narrative_full_event_captured",found_full);

   // --- Step 4: real EventBus publication for both mitigation events. ---
   if(found_partial && found_full)
     {
      CFTSEventBus bus;
      SFTSEventBusConfig bus_config;
      bus_config.SetDefaults();
      string bus_init_error="";
      assert.IsTrue("bus_initialized",bus.Initialize(bus_config,NULL,NULL,NULL,bus_init_error),
                   bus_init_error);

      CScenarioSubscriber subscriber;
      string reg_error="";
      assert.IsTrue("subscriber_registered",bus.RegisterSubscriber(GetPointer(subscriber),reg_error),
                   reg_error);

      string sub_error="";
      assert.IsTrue("subscribed_mitigated",
                   bus.Subscribe("MitigatedOrderBlockScenarioSubscriber",
                                FTS_EVENT_ORDER_BLOCK_MITIGATED,100,sub_error),sub_error);

      SFTSEvent partial_bus_event;
      partial_bus_event.Reset();
      partial_bus_event.source="MitigatedOrderBlockScenario";
      partial_bus_event.symbol=symbol;
      partial_bus_event.timeframe=tf;
      partial_bus_event.priority=FTS_EVENT_PRIORITY_NORMAL;
      partial_bus_event.dispatch_mode=FTS_EVENT_DISPATCH_SYNCHRONOUS;

      bool dup1=false;
      string pub_error1="";
      bool published1=bus.PublishCommittedOrderBlockEvent("ScenarioPartial_"+
                                                          IntegerToString((int)partial_event.event_time),
                                                          (int)partial_event.event_type,
                                                          partial_bus_event,dup1,pub_error1);
      assert.IsTrue("partial_publish_succeeds",published1,pub_error1);
      assert.IsTrue("partial_bus_type_is_mitigated",
                   partial_bus_event.type==FTS_EVENT_ORDER_BLOCK_MITIGATED);

      SFTSEvent full_bus_event;
      full_bus_event.Reset();
      full_bus_event.source="MitigatedOrderBlockScenario";
      full_bus_event.symbol=symbol;
      full_bus_event.timeframe=tf;
      full_bus_event.priority=FTS_EVENT_PRIORITY_NORMAL;
      full_bus_event.dispatch_mode=FTS_EVENT_DISPATCH_SYNCHRONOUS;

      bool dup2=false;
      string pub_error2="";
      bool published2=bus.PublishCommittedOrderBlockEvent("ScenarioFull_"+
                                                          IntegerToString((int)full_event.event_time),
                                                          (int)full_event.event_type,
                                                          full_bus_event,dup2,pub_error2);
      assert.IsTrue("full_publish_succeeds",published2,pub_error2);
      assert.IsTrue("full_bus_type_is_mitigated",
                   full_bus_event.type==FTS_EVENT_ORDER_BLOCK_MITIGATED);

      assert.IsTrue("subscriber_received_both",subscriber.delivered_count==2,
                   StringFormat("delivered_count=%d",subscriber.delivered_count));
      assert.IsTrue("subscriber_last_type_mitigated",
                   subscriber.last_type==FTS_EVENT_ORDER_BLOCK_MITIGATED);
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
