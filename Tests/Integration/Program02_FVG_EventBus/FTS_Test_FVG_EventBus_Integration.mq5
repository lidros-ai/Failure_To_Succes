#property strict
#property script_show_confirm false

// Program 2, Phase 05 — integration-test harness pattern demonstration.
// Wires two real production classes together offline (CFTSFairValueGapEngine -> a real
// CFTSEventBus instance -> a stub subscriber standing in for a future Confirmation-side consumer),
// with no live broker connection and no Integration/FTS_SystemIntegrationEngine.mqh coordinator
// involved. Framework-pattern proof only -- makes no claim about FVG's own analytical correctness
// (Program 8's scope) or about what a real Confirmation consumer should do with these events
// (Program 11's scope).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

class CFTSStubConfirmationConsumer : public CFTSEventSubscriber
  {
private:
   int m_received;

public:
                     CFTSStubConfirmationConsumer() { m_received=0; }

   string SubscriberName() { return("StubConfirmationConsumer"); }

   bool OnEvent(SFTSEvent &event,string &error_message)
     {
      error_message="";
      m_received++;
      return(true);
     }

   int ReceivedCount() const { return(m_received); }
  };

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_FVG_EventBus_Integration");

   CFTSEventBus bus;
   SFTSEventBusConfig bus_config;
   bus_config.SetDefaults();

   string error_message="";
   bool bus_initialized=bus.Initialize(bus_config,NULL,NULL,NULL,error_message);
   assert.IsTrue("event_bus_initializes",bus_initialized,error_message);

   CFTSStubConfirmationConsumer consumer;
   bool registered=bus.RegisterSubscriber(GetPointer(consumer),error_message);
   assert.IsTrue("subscriber_registers",registered,error_message);

   bool subscribed_committed=bus.Subscribe("StubConfirmationConsumer",FTS_EVENT_FVG_COMMITTED,100,error_message);
   assert.IsTrue("subscriber_subscribes_to_fvg_committed",subscribed_committed,error_message);

   bool subscribed_filled=bus.Subscribe("StubConfirmationConsumer",FTS_EVENT_FVG_FILLED,100,error_message);
   assert.IsTrue("subscriber_subscribes_to_fvg_filled",subscribed_filled,error_message);

   bool subscribed_invalidated=bus.Subscribe("StubConfirmationConsumer",FTS_EVENT_FVG_INVALIDATED,100,error_message);
   assert.IsTrue("subscriber_subscribes_to_fvg_invalidated",subscribed_invalidated,error_message);

   CFTSFairValueGapEngine engine;
   SFTSFairValueGapConfig fvg_config;
   fvg_config.SetDefaults();

   bool configured=engine.Configure(fvg_config,GetPointer(bus),error_message);
   assert.IsTrue("fvg_engine_configures_with_real_event_bus",configured,error_message);

   bool initialized=engine.Initialize(error_message);
   assert.IsTrue("fvg_engine_initializes",initialized,error_message);

   bool started=engine.Start(error_message);
   assert.IsTrue("fvg_engine_starts",started,error_message);

   const datetime closed_bar_time=iTime(_Symbol,_Period,1);
   bool bind_ok=engine.BindClosedBarCycle(1,1,closed_bar_time,1,"structure_fp_test",1,"liquidity_fp_test",error_message);
   assert.IsTrue("cycle_provenance_binds",bind_ok,error_message);

   bool refreshed=engine.Refresh(error_message);
   assert.IsTrue("fvg_engine_refreshes_against_real_terminal_history",refreshed,error_message);

   SFTSSubscriberStatistics stats;
   bool got_stats=bus.GetSubscriberStatistics("StubConfirmationConsumer",stats);
   assert.IsTrue("subscriber_statistics_are_readable",got_stats,error_message);

   // If the FVG engine committed zero zones against whatever real historical window this terminal
   // currently has synchronized for _Symbol/_Period, the subscriber legitimately receives zero
   // events -- that is not a harness failure. The harness's own job is proven by the wiring above
   // (configure/initialize/refresh all succeeding with a real, non-NULL CFTSEventBus pointer) plus
   // this consistency check: whatever the subscriber's own received-event counter says must agree
   // with what the Event Bus's own subscriber-statistics accessor reports for the same subscriber.
   assert.AreEqualInt("subscriber_received_count_matches_bus_statistics",
                      (long)stats.received_events,(long)consumer.ReceivedCount());

   engine.Shutdown();

   PrintFormat("FTS_TEST_CONTEXT subject=%s zones=%d received=%d",
               assert.Subject(),engine.ZoneCount(),consumer.ReceivedCount());

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
