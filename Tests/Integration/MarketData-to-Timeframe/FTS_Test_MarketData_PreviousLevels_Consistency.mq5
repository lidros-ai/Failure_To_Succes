#property strict
#property script_show_confirm false

// Program 4, Phase 08 — integration test wiring CFTSMarketDataEngine and CFTSPreviousPeriodLevels
// together (no Integration/FTS_SystemIntegrationEngine.mqh coordinator involved), verifying their
// independently-refreshed states describe a mutually consistent view of "now": MarketData's current
// (forming) bar must not open before the previous daily period it claims already closed.
//
// CFTSTimeframeEngine itself (the ~9,980-line multi-timeframe cache engine) is deliberately not
// instantiated here -- Program 2 Phase 12 already documented that its CFTSModule-based multi-layer
// lifecycle was not fully mapped, and that constraint still holds. CFTSPreviousPeriodLevels is a
// directly-instantiable TimeframeEngine subcomponent (see its own file's ownership note) and is used
// here as the real, standalone integration partner instead.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh>
#include <Failure_To_Success/TimeframeEngine/FTS_PreviousPeriodLevels.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_MarketData_PreviousLevels_Consistency");

   CFTSMarketDataEngine market_data;
   SFTSMarketDataConfig market_data_config;
   market_data_config.SetDefaults();

   string error_message="";
   bool md_configured=market_data.Configure(market_data_config,NULL,NULL,NULL,NULL,NULL,error_message);
   assert.IsTrue("market_data_configures",md_configured,error_message);

   bool md_initialized=market_data.Initialize(error_message);
   assert.IsTrue("market_data_initializes",md_initialized,error_message);

   bool md_started=market_data.Start(error_message);
   assert.IsTrue("market_data_starts",md_started,error_message);

   bool md_refreshed=market_data.Refresh(error_message);
   assert.IsTrue("market_data_refreshes",md_refreshed,error_message);

   CFTSPreviousPeriodLevels previous_levels;
   bool pl_initialized=previous_levels.Initialize(_Symbol,false,error_message);
   assert.IsTrue("previous_levels_initializes",pl_initialized,error_message);

   previous_levels.Refresh(error_message);

   SFTSMarketDataSnapshot market_snapshot=market_data.Snapshot();
   assert.IsTrue("market_data_snapshot_valid",market_snapshot.valid);

   SFTSPreviousPeriodLevel daily_level;
   bool got_daily=previous_levels.GetPreviousDailyLevels(daily_level,error_message);

   if(got_daily)
     {
      // The previous completed daily period must genuinely be in the past relative to MarketData's own
      // current (still-forming) bar -- if PreviousPeriodLevels claims a "previous" daily period that
      // opens after MarketData's live current bar, the two engines disagree about what "now" is.
      // This is only meaningful when MarketData's own timeframe is Daily or finer: on a Weekly/Monthly
      // chart the current (still-forming) bar legitimately opens before daily sub-periods within it
      // close, so the comparison would always spuriously fail there.
      bool current_bar_consistent_with_daily_close =
         (_Period>PERIOD_D1) ||
         (daily_level.period_close_time<=market_snapshot.current_bar_time);
      assert.IsTrue("previous_daily_period_closed_before_current_bar",
                   current_bar_consistent_with_daily_close,
                   StringFormat("daily_close=%s current_bar=%s period=%d",
                                TimeToString(daily_level.period_close_time,TIME_DATE|TIME_SECONDS),
                                TimeToString(market_snapshot.current_bar_time,TIME_DATE|TIME_SECONDS),
                                (int)_Period));
     }
   else
     {
      assert.IsTrue("daily_unavailability_reports_a_reason",StringLen(error_message)>0,error_message);
     }

   string md_stop_error="";
   market_data.Stop(md_stop_error);
   string md_shutdown_error="";
   market_data.Shutdown(md_shutdown_error);
   previous_levels.Shutdown();

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
