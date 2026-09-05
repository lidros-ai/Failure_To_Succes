#property strict
#property script_show_confirm false

// Program 18, Phase 04 -- drawdown veto audit for Portfolio/FTS_PortfolioEngine.mqh. Acceptance criterion
// (PGM-18-portfolio.md): "A constructed drawdown scenario correctly vetoes new exposure."
//
// Part A proves the documented, in-session behavior: a rising-then-falling equity sequence correctly
// vetoes new exposure once the drawdown from the session's own historical peak exceeds the configured
// 10% maximum, and does not veto below that threshold.
//
// Part B directly reproduces Phase 01's Discovery Item 3 by real execution rather than code-read alone:
// a freshly-initialized engine whose very first observed equity reading is already 12% below what would
// have been its true historical peak (simulating an EA/terminal restart mid-drawdown) computes ZERO
// drawdown and does NOT veto -- because the peak is seeded from the first reading it ever sees, with no
// persisted historical peak available anywhere in the public API. This is a real-execution reproduction
// of the confirmed gap, not merely a static-code-read inference.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Portfolio/FTS_PortfolioEngine.mqh>

void BuildAccountInput(const double equity, SFTSPortfolioAccountInput &account_input)
  {
   account_input.Reset();
   account_input.login=12345678;
   account_input.currency="USD";
   account_input.server="TestServer";
   account_input.balance=equity;
   account_input.equity=equity;
   account_input.margin=0.0;
   account_input.free_margin=equity;
   account_input.margin_level_percent=0.0;
   account_input.capture_time=TimeCurrent();
   account_input.connected=true;
   account_input.trade_allowed=true;
   account_input.valid=true;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Scenario_PortfolioDrawdownVeto_Phase04");
   string err="";

   SFTSPortfolioConfig config;
   config.SetDefaults();
   // maximum_drawdown_percent defaults to 10.0 -- kept at the documented default deliberately, so this
   // scenario tests the actual shipped threshold, not a convenience value.

   //=====================================================================
   // Part A -- in-session drawdown veto: correctly vetoes above the
   // configured threshold, correctly does not veto below it.
   //=====================================================================
   CFTSPortfolioAccountEngine account_engine;
   account_engine.Initialize(config,err);

   // Establish a peak at equity=100,000.
   SFTSPortfolioAccountInput input_peak;
   BuildAccountInput(100000.0,input_peak);
   SFTSPortfolioAccountRefreshResult result_peak;
   account_engine.RefreshInjected(input_peak,result_peak,err);

   assert.AreEqualDouble("session_peak_established_at_100000",
                         100000.0,account_engine.PeakEquity(),0.01,
                         "The first reading must become the session's peak equity.");

   // Equity falls to 91,000 -- a 9% drawdown, below the 10% limit -- must NOT veto.
   SFTSPortfolioAccountInput input_below_threshold;
   BuildAccountInput(91000.0,input_below_threshold);
   SFTSPortfolioAccountRefreshResult result_below_threshold;
   account_engine.RefreshInjected(input_below_threshold,result_below_threshold,err);

   assert.IsFalse("nine_percent_drawdown_not_vetoed",
                 result_below_threshold.drawdown_limit_breached,
                 "A 9% drawdown must not breach the 10% configured maximum.");
   assert.IsFalse("nine_percent_drawdown_no_capital_safety_veto",
                 result_below_threshold.capital_safety_veto,
                 "A 9% drawdown alone must not trigger the capital-safety veto.");

   // Equity falls further to 88,000 -- a 12% drawdown, above the 10% limit -- must veto.
   SFTSPortfolioAccountInput input_above_threshold;
   BuildAccountInput(88000.0,input_above_threshold);
   SFTSPortfolioAccountRefreshResult result_above_threshold;
   account_engine.RefreshInjected(input_above_threshold,result_above_threshold,err);

   const double expected_drawdown_percent=(100000.0-88000.0)/100000.0*100.0;
   assert.AreEqualDouble("twelve_percent_drawdown_exact_value",
                         expected_drawdown_percent,result_above_threshold.equity_drawdown_percent,0.0001,
                         "Equity drawdown percent must equal exactly (peak-current)/peak*100.");
   assert.IsTrue("twelve_percent_drawdown_vetoed",
                result_above_threshold.drawdown_limit_breached,
                "A 12% drawdown must breach the 10% configured maximum.");
   assert.IsTrue("twelve_percent_drawdown_triggers_capital_safety_veto",
                result_above_threshold.capital_safety_veto,
                "A drawdown breach must trigger the capital-safety veto, blocking new exposure.");

   // Prove the veto is also visible end-to-end through the Limit Coordinator's own decision, with the
   // exact-reason requirement satisfied.
   CFTSPortfolioExposureEngine exposure_engine;
   exposure_engine.Initialize(config,err);
   SFTSPortfolioExposureBuildResult exposure_build_result;
   CFTSPortfolioRegistry empty_registry;
   empty_registry.Initialize(config,err);
   exposure_engine.RebuildExposure(empty_registry,88000.0,exposure_build_result,err);

   CFTSPortfolioLimitCoordinator coordinator;
   coordinator.Initialize(config,err);
   SFTSPortfolioSafetyDecision decision;
   coordinator.Evaluate(account_engine,exposure_engine,decision,err);

   assert.IsTrue("coordinator_decision_is_veto_on_drawdown",
                decision.capital_safety_veto,
                "The Limit Coordinator's own decision must reflect the drawdown veto.");

   const bool mentions_drawdown=
      (StringFind(decision.primary_reason,"drawdown")>=0);
   assert.IsTrue("coordinator_primary_reason_names_drawdown",mentions_drawdown,
                "primary_reason=\""+decision.primary_reason+"\" must name the drawdown limit.");

   //=====================================================================
   // Part B -- reproduction of Discovery Item 3: a freshly-initialized
   // engine (simulating a restart) whose first-ever reading is already
   // 12% below what would have been the true historical peak computes
   // ZERO drawdown and does NOT veto, because no persisted peak exists
   // anywhere in the public API to seed it with.
   //=====================================================================
   CFTSPortfolioAccountEngine restarted_engine;
   restarted_engine.Initialize(config,err);

   // The account is, in true historical terms, already 12% drawn down from its real peak of 100,000 --
   // but this freshly-initialized engine instance has never observed that peak.
   SFTSPortfolioAccountInput input_post_restart;
   BuildAccountInput(88000.0,input_post_restart);
   SFTSPortfolioAccountRefreshResult result_post_restart;
   restarted_engine.RefreshInjected(input_post_restart,result_post_restart,err);

   assert.AreEqualDouble("post_restart_peak_equals_first_reading_not_true_historical_peak",
                         88000.0,restarted_engine.PeakEquity(),0.01,
                         "REPRODUCTION OF DISCOVERY ITEM 3: a freshly-initialized engine's peak equals its first observed reading (88,000), not the true historical peak (100,000) -- there is no persistence mechanism to recover it.");
   assert.AreEqualDouble("post_restart_drawdown_is_zero_despite_true_12_percent_drawdown",
                         0.0,result_post_restart.equity_drawdown_percent,0.0001,
                         "REPRODUCTION OF DISCOVERY ITEM 3: the computed drawdown is 0%, even though the account is genuinely 12% below its true historical peak.");
   assert.IsFalse("post_restart_drawdown_veto_does_not_fire",
                 result_post_restart.drawdown_limit_breached,
                 "REPRODUCTION OF DISCOVERY ITEM 3: the drawdown veto does not fire after a simulated restart mid-drawdown, since the peak was never persisted across the restart.");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
