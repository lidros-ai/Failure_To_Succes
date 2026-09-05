#property strict
#property script_show_confirm false

// Program 18, Phase 02 -- margin/equity tracking audit for
// Portfolio/FTS_PortfolioEngine.mqh (CFTSPortfolioAccountEngine). Acceptance criterion
// (PGM-18-portfolio.md): "Calculated values match broker-reported values on a live/demo account
// snapshot." Certification requirement: "Unit test with real account data."
//
// Part A proves the engine's own RefreshFromBroker() capture matches values fetched independently, in
// this test, directly from the same MT5 account APIs (AccountInfoDouble/AccountInfoInteger) -- a genuine
// "does the engine's number match the broker's own number" proof, not a self-consistency check against
// the engine's own cached copy. Part B proves margin-usage/free-margin-percent formulas exactly against
// hand-computed expected values using deterministic RefreshInjected() input (real account data alone
// cannot exercise every formula precisely, since a demo account's live margin may be zero). Part C proves
// the peak-balance/peak-equity high-water-mark and drawdown-percentage formulas across a rising-then-
// falling equity sequence. Part D proves margin-limit and free-margin-level breach detection at the
// configured thresholds.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Portfolio/FTS_PortfolioEngine.mqh>

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_Portfolio_AccountEngine_Phase02");
   string err="";

   //=====================================================================
   // Part A -- real broker capture matches independently-fetched broker
   // values (not the engine's own cached copy).
   //=====================================================================
   CFTSPortfolioAccountEngine engine_a;
   SFTSPortfolioConfig config_a;
   config_a.SetDefaults();

   bool configured_a=engine_a.Initialize(config_a,err);
   assert.IsTrue("engine_a_initializes",configured_a,err);

   SFTSPortfolioAccountRefreshResult refresh_result;
   bool refresh_ok=engine_a.RefreshFromBroker(refresh_result,err);
   assert.IsTrue("refresh_from_broker_succeeds",refresh_ok,err);

   const double independent_balance=AccountInfoDouble(ACCOUNT_BALANCE);
   const double independent_equity=AccountInfoDouble(ACCOUNT_EQUITY);
   const double independent_margin=AccountInfoDouble(ACCOUNT_MARGIN);
   const double independent_free_margin=AccountInfoDouble(ACCOUNT_MARGIN_FREE);

   SFTSPortfolioAccountState account_state;
   bool got_account=engine_a.GetAccountState(account_state,err);
   assert.IsTrue("get_account_state_succeeds",got_account,err);

   assert.AreEqualDouble("engine_balance_matches_broker_balance",
                         independent_balance,account_state.balance,0.01,
                         "Engine-captured balance must match an independent AccountInfoDouble(ACCOUNT_BALANCE) read.");
   assert.AreEqualDouble("engine_equity_matches_broker_equity",
                         independent_equity,account_state.equity,0.01,
                         "Engine-captured equity must match an independent AccountInfoDouble(ACCOUNT_EQUITY) read.");
   assert.AreEqualDouble("engine_margin_matches_broker_margin",
                         independent_margin,account_state.margin,0.01,
                         "Engine-captured margin must match an independent AccountInfoDouble(ACCOUNT_MARGIN) read.");
   assert.AreEqualDouble("engine_free_margin_matches_broker_free_margin",
                         independent_free_margin,account_state.free_margin,0.01,
                         "Engine-captured free margin must match an independent AccountInfoDouble(ACCOUNT_MARGIN_FREE) read.");

   SFTSPortfolioMarginState margin_state;
   bool got_margin=engine_a.GetMarginState(margin_state,err);
   assert.IsTrue("get_margin_state_succeeds",got_margin,err);

   const double expected_margin_usage_from_broker=
      (MathAbs(independent_equity)>0.00000001) ? (independent_margin/independent_equity*100.0) : 0.0;

   assert.AreEqualDouble("margin_usage_percent_matches_independent_formula",
                         expected_margin_usage_from_broker,margin_state.margin_usage_percent,0.001,
                         "margin_usage_percent must equal margin/equity*100 computed independently from broker values.");

   // First refresh after Initialize(): peak balance/equity must equal current balance/equity exactly,
   // and drawdown must be exactly zero -- there is no prior history to draw down from.
   assert.AreEqualDouble("peak_balance_equals_current_on_first_refresh",
                         account_state.balance,account_state.peak_balance,0.01,
                         "Peak balance on the first refresh must equal the current balance.");
   assert.AreEqualDouble("peak_equity_equals_current_on_first_refresh",
                         account_state.equity,account_state.peak_equity,0.01,
                         "Peak equity on the first refresh must equal the current equity.");
   assert.AreEqualDouble("balance_drawdown_zero_on_first_refresh",
                         0.0,account_state.balance_drawdown_percent,0.0001,
                         "Balance drawdown percent must be exactly zero on the first refresh.");
   assert.AreEqualDouble("equity_drawdown_zero_on_first_refresh",
                         0.0,account_state.equity_drawdown_percent,0.0001,
                         "Equity drawdown percent must be exactly zero on the first refresh.");

   //=====================================================================
   // Part B -- deterministic injected values prove the exact margin-usage
   // and free-margin-percent formulas.
   //=====================================================================
   CFTSPortfolioAccountEngine engine_b;
   SFTSPortfolioConfig config_b;
   config_b.SetDefaults();
   engine_b.Initialize(config_b,err);

   SFTSPortfolioAccountInput input_b;
   input_b.Reset();
   input_b.login=12345678;
   input_b.currency="USD";
   input_b.server="TestServer";
   input_b.balance=10000.0;
   input_b.equity=9500.0;
   input_b.credit=0.0;
   input_b.profit=-500.0;
   input_b.margin=1000.0;
   input_b.free_margin=8500.0;
   input_b.margin_level_percent=950.0;
   input_b.capture_time=TimeCurrent();
   input_b.connected=true;
   input_b.trade_allowed=true;
   input_b.valid=true;

   SFTSPortfolioAccountRefreshResult result_b;
   bool injected_ok=engine_b.RefreshInjected(input_b,result_b,err);
   assert.IsTrue("injected_refresh_b_succeeds",injected_ok,err);

   // margin_usage_percent = margin / equity * 100 = 1000 / 9500 * 100 = 10.526315789...
   const double expected_margin_usage_b=1000.0/9500.0*100.0;
   assert.AreEqualDouble("margin_usage_percent_exact_formula",
                         expected_margin_usage_b,result_b.margin_usage_percent,0.0001,
                         "margin_usage_percent must equal exactly margin/equity*100 for deterministic input.");

   SFTSPortfolioMarginState margin_state_b;
   engine_b.GetMarginState(margin_state_b,err);

   // free_margin_percent = free_margin / equity * 100 = 8500 / 9500 * 100 = 89.473684...
   const double expected_free_margin_percent_b=8500.0/9500.0*100.0;
   assert.AreEqualDouble("free_margin_percent_exact_formula",
                         expected_free_margin_percent_b,margin_state_b.free_margin_percent,0.0001,
                         "free_margin_percent must equal exactly free_margin/equity*100 for deterministic input.");

   //=====================================================================
   // Part C -- peak tracking and drawdown across a rising-then-falling
   // equity sequence, using deterministic injected input.
   //=====================================================================
   CFTSPortfolioAccountEngine engine_c;
   SFTSPortfolioConfig config_c;
   config_c.SetDefaults();
   engine_c.Initialize(config_c,err);

   SFTSPortfolioAccountInput input_c1;
   input_c1.Reset();
   input_c1.login=12345678;
   input_c1.currency="USD";
   input_c1.server="TestServer";
   input_c1.balance=10000.0;
   input_c1.equity=10000.0;
   input_c1.margin=0.0;
   input_c1.free_margin=10000.0;
   input_c1.margin_level_percent=0.0;
   input_c1.capture_time=TimeCurrent();
   input_c1.connected=true;
   input_c1.trade_allowed=true;
   input_c1.valid=true;

   SFTSPortfolioAccountRefreshResult result_c1;
   engine_c.RefreshInjected(input_c1,result_c1,err);

   SFTSPortfolioAccountState state_c1;
   engine_c.GetAccountState(state_c1,err);

   assert.AreEqualDouble("peak_equity_c1_equals_initial",
                         10000.0,state_c1.peak_equity,0.01,
                         "Initial injected equity must become the peak.");

   // Equity rises to 10500 -- peak must rise with it, drawdown stays zero.
   SFTSPortfolioAccountInput input_c2=input_c1;
   input_c2.balance=10500.0;
   input_c2.equity=10500.0;
   input_c2.free_margin=10500.0;
   input_c2.capture_time=TimeCurrent();

   SFTSPortfolioAccountRefreshResult result_c2;
   engine_c.RefreshInjected(input_c2,result_c2,err);

   SFTSPortfolioAccountState state_c2;
   engine_c.GetAccountState(state_c2,err);

   assert.AreEqualDouble("peak_equity_rises_with_new_high",
                         10500.0,state_c2.peak_equity,0.01,
                         "Peak equity must rise to a new equity high.");
   assert.AreEqualDouble("drawdown_zero_at_new_high",
                         0.0,state_c2.equity_drawdown_percent,0.0001,
                         "Drawdown must be zero when equity is at a new peak.");

   // Equity falls to 9450 (10% below the 10500 peak) -- peak must NOT fall, drawdown must reflect the
   // drop from the historical peak, not from the immediately-prior reading.
   SFTSPortfolioAccountInput input_c3=input_c1;
   input_c3.balance=9450.0;
   input_c3.equity=9450.0;
   input_c3.free_margin=9450.0;
   input_c3.capture_time=TimeCurrent();

   SFTSPortfolioAccountRefreshResult result_c3;
   engine_c.RefreshInjected(input_c3,result_c3,err);

   SFTSPortfolioAccountState state_c3;
   engine_c.GetAccountState(state_c3,err);

   assert.AreEqualDouble("peak_equity_does_not_fall",
                         10500.0,state_c3.peak_equity,0.01,
                         "Peak equity must remain at its historical high after equity falls.");

   // equity_drawdown_percent = (peak - current) / peak * 100 = (10500 - 9450) / 10500 * 100 = 10.0
   const double expected_drawdown_c3=(10500.0-9450.0)/10500.0*100.0;
   assert.AreEqualDouble("equity_drawdown_percent_exact_from_historical_peak",
                         expected_drawdown_c3,state_c3.equity_drawdown_percent,0.0001,
                         "equity_drawdown_percent must be computed from the historical peak, not the prior reading.");

   //=====================================================================
   // Part D -- margin-limit and free-margin-level breach detection at
   // the configured thresholds (default: 35% max margin usage, 150%
   // minimum free-margin level).
   //=====================================================================
   CFTSPortfolioAccountEngine engine_d;
   SFTSPortfolioConfig config_d;
   config_d.SetDefaults();
   engine_d.Initialize(config_d,err);

   // Margin usage exactly at the boundary: equity=10000, margin=3500 -> 35.0% usage, not yet breached
   // (breach requires observed > limit + epsilon).
   SFTSPortfolioAccountInput input_d1;
   input_d1.Reset();
   input_d1.login=12345678;
   input_d1.currency="USD";
   input_d1.server="TestServer";
   input_d1.balance=10000.0;
   input_d1.equity=10000.0;
   input_d1.margin=3500.0;
   input_d1.free_margin=6500.0;
   input_d1.margin_level_percent=285.71;
   input_d1.capture_time=TimeCurrent();
   input_d1.connected=true;
   input_d1.trade_allowed=true;
   input_d1.valid=true;

   SFTSPortfolioAccountRefreshResult result_d1;
   engine_d.RefreshInjected(input_d1,result_d1,err);

   assert.IsFalse("margin_usage_at_exact_boundary_not_breached",
                 result_d1.margin_limit_breached,
                 "Margin usage exactly at the configured limit must not be classified as breached.");

   // Margin usage clearly over the limit: margin=4000 on equity=10000 -> 40% usage > 35% limit.
   SFTSPortfolioAccountInput input_d2=input_d1;
   input_d2.margin=4000.0;
   input_d2.free_margin=6000.0;
   input_d2.margin_level_percent=250.0;
   input_d2.capture_time=TimeCurrent();

   SFTSPortfolioAccountRefreshResult result_d2;
   engine_d.RefreshInjected(input_d2,result_d2,err);

   assert.IsTrue("margin_usage_over_limit_breached",
                result_d2.margin_limit_breached,
                "Margin usage above the configured limit must be classified as breached.");
   assert.IsTrue("margin_breach_triggers_capital_safety_veto",
                result_d2.capital_safety_veto,
                "A margin-usage breach must trigger the capital-safety veto.");

   // Free-margin level below the configured minimum (150%): margin_level_percent=120, margin>0.
   SFTSPortfolioAccountInput input_d3=input_d1;
   input_d3.margin=1000.0;
   input_d3.free_margin=9000.0;
   input_d3.margin_level_percent=120.0;
   input_d3.capture_time=TimeCurrent();

   SFTSPortfolioAccountRefreshResult result_d3;
   engine_d.RefreshInjected(input_d3,result_d3,err);

   assert.IsTrue("free_margin_level_below_minimum_breached",
                result_d3.free_margin_limit_breached,
                "Free-margin level below the configured minimum must be classified as breached.");

   // Free-margin level check must not fire when there is no margin in use at all (margin=0), even if
   // margin_level_percent itself is reported as zero by the broker (undefined/no-position convention).
   SFTSPortfolioAccountInput input_d4=input_d1;
   input_d4.margin=0.0;
   input_d4.free_margin=10000.0;
   input_d4.margin_level_percent=0.0;
   input_d4.capture_time=TimeCurrent();

   SFTSPortfolioAccountRefreshResult result_d4;
   engine_d.RefreshInjected(input_d4,result_d4,err);

   assert.IsFalse("free_margin_level_not_evaluated_without_margin_in_use",
                 result_d4.free_margin_limit_breached,
                 "Free-margin-level breach must not fire when there is no margin in use (margin=0).");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
