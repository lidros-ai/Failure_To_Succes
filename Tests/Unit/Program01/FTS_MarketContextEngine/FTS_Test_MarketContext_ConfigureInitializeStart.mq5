#property strict
#property script_show_confirm false

// Program 2, Phase 12 — first real (non-demonstration) test against Program 1's committed code.
// Proves CFTSMarketContextEngine (activated by Program 1 Phase 06 -- previously never instantiated)
// can be configured, initialized, and started against a real Event Bus, matching the same
// Configure->Initialize->Start lifecycle contract as every other engine in this codebase.
//
// Honest scope limit: this test does NOT drive BindCommittedDealingRange() (the method whose call
// actually publishes FTS_EVENT_MARKET_CONTEXT_RANGE_COMMITTED). That method requires a prior closed-bar
// provenance binding step (`m_bound_analysis_cycle_id`/`m_bound_snapshot_generation`/
// `m_bound_closed_bar_time` must already be set -- see MarketContext/FTS_MarketContextEngine.mqh
// ~line 930) whose own binding method has not yet been mapped as part of this program's work. A test
// exercising the full bind-and-publish path is real future work, not something this test claims to
// cover -- see docs/test-infrastructure/progress.md, Phase 12, for this exact limitation recorded
// rather than glossed over.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/MarketContext/FTS_MarketContextEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_MarketContext_ConfigureInitializeStart");

   CFTSEventBus bus;
   SFTSEventBusConfig bus_config;
   bus_config.SetDefaults();

   string error_message="";
   bool bus_initialized=bus.Initialize(bus_config,NULL,NULL,NULL,error_message);
   assert.IsTrue("event_bus_initializes",bus_initialized,error_message);

   CFTSMarketContextEngine engine;
   SFTSMarketContextConfig config;
   config.SetDefaults();

   bool configured=engine.Configure(config,GetPointer(bus),error_message);
   assert.IsTrue("market_context_configures_with_real_event_bus",configured,error_message);

   bool initialized=engine.Initialize(error_message);
   assert.IsTrue("market_context_initializes",initialized,error_message);

   bool started=engine.Start(error_message);
   assert.IsTrue("market_context_starts",started,error_message);

   // Before any BindCommittedDealingRange() call, no snapshot should be reported available -- this is
   // the honestly-testable boundary: proving the engine starts in a correct, not-yet-bound state,
   // rather than claiming to prove the bind-and-publish path this test does not exercise.
   SFTSMarketContextSnapshot snapshot;
   bool got_snapshot=engine.GetSnapshot(snapshot,error_message);
   assert.IsFalse("no_snapshot_available_before_any_bind_call",got_snapshot);

   engine.Shutdown();

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
