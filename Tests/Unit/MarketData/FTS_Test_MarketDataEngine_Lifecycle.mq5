#property strict
#property script_show_confirm false

// Program 4, Phase 08 — engine-isolated lifecycle test for CFTSMarketDataEngine.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_MarketDataEngine_Lifecycle");

   CFTSMarketDataEngine engine;
   SFTSMarketDataConfig config;
   config.SetDefaults();

   string error_message="";
   bool configured=engine.Configure(config,NULL,NULL,NULL,NULL,NULL,error_message);
   assert.IsTrue("configure_succeeds",configured,error_message);

   bool initialized=engine.Initialize(error_message);
   assert.IsTrue("initialize_loads_full_history",initialized,error_message);
   assert.IsTrue("engine_reports_valid_after_initialize",engine.IsValid());
   assert.IsTrue("bar_count_meets_minimum",
                engine.BarCount()>=config.minimum_required_bars,
                StringFormat("BarCount()=%d minimum=%d",engine.BarCount(),config.minimum_required_bars));

   bool started=engine.Start(error_message);
   assert.IsTrue("start_succeeds",started,error_message);
   assert.IsTrue("engine_reports_running",engine.IsRunning());

   bool refreshed=engine.Refresh(error_message);
   assert.IsTrue("refresh_succeeds",refreshed,error_message);

   SFTSBar current_bar;
   bool got_bar=engine.GetBar(0,current_bar);
   assert.IsTrue("get_bar_zero_succeeds",got_bar);
   assert.IsTrue("bar_zero_is_flagged_current",current_bar.current_bar);

   SFTSMarketDataSnapshot snapshot=engine.Snapshot();
   assert.IsTrue("snapshot_is_valid",snapshot.valid);
   assert.AreEqualInt("snapshot_symbol_matches_chart",0,
                      StringCompare(snapshot.symbol,_Symbol));

   // Direct cross-check against the terminal's own view of the last closed bar -- the same invariant
   // Program 4 Phase 07 now enforces inside Integration's ProcessClosedBar().
   const datetime terminal_last_closed_bar=iTime(_Symbol,(ENUM_TIMEFRAMES)_Period,1);
   assert.AreEqualInt("last_closed_bar_time_matches_terminal_iTime",
                      (long)terminal_last_closed_bar,
                      (long)snapshot.last_closed_bar_time);

   string stop_error="";
   engine.Stop(stop_error);
   string shutdown_error="";
   engine.Shutdown(shutdown_error);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
