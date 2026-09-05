#property strict
#property script_show_confirm false

// Program 2, Phase 04 — engine-isolated test harness pattern demonstration.
// Instantiates CFTSFairValueGapEngine directly, with no Integration coordinator involved, to prove
// the pattern documented in Tests/README.md works end to end. This is a framework-pattern proof only
// -- it makes no claim about FVG's own analytical correctness (Program 8's certification responsibility).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_EngineIsolated_Pattern");

   CFTSFairValueGapEngine engine;
   SFTSFairValueGapConfig config;
   config.SetDefaults();

   string error_message="";
   bool configured=engine.Configure(config,error_message);
   assert.IsTrue("configure_succeeds",configured,error_message);

   bool initialized=engine.Initialize(error_message);
   assert.IsTrue("initialize_succeeds",initialized,error_message);

   bool started=engine.Start(error_message);
   assert.IsTrue("start_succeeds",started,error_message);

   assert.IsTrue("engine_reports_running",engine.IsRunning());

   const datetime closed_bar_time=iTime(_Symbol,_Period,1);
   bool bind_ok=engine.BindClosedBarCycle(1,1,closed_bar_time,1,"structure_fp_test",1,"liquidity_fp_test",error_message);
   assert.IsTrue("cycle_provenance_binds",bind_ok,error_message);

   bool refreshed=engine.Refresh(error_message);
   assert.IsTrue("refresh_succeeds_against_real_terminal_history",refreshed,error_message);

   assert.IsTrue("zone_count_is_non_negative",engine.ZoneCount()>=0,
                 StringFormat("ZoneCount()=%d",engine.ZoneCount()));

   engine.Shutdown();

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
