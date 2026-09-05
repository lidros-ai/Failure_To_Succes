#property strict
#property script_show_confirm false

// REM-P13-002 remediation regression test — proves CFTSRiskAccountStateProvider's tracked peak
// (peak_balance/peak_equity) survives a genuine trading-day rollover, rather than being reset to
// the current account values (the confirmed defect from Phase 03).
//
// The real day-rollover branch inside Capture() is forced without needing to fake the system clock:
// SetDailyBaselines() is used to directly set m_trading_day_start to a manufactured PAST day. The
// next Capture() call then genuinely observes current_day_start != m_trading_day_start and takes the
// exact rollover code path that used to call ResetTradingDay() (which reset peak too). Before this
// remediation, this test would have failed: the injected high peak would have been silently reset
// back down to the live account's current equity/balance by that same Capture() call.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh>

void OnStart()
  {
   // Startup scripts can fire before the terminal finishes connecting to the trade server --
   // AccountInfoDouble(ACCOUNT_BALANCE)/(ACCOUNT_EQUITY) can read 0 until that completes, which
   // fails CFTSRiskAccountStateProvider::Initialize()'s own validity check. Bounded wait, matching
   // the fix confirmed necessary in Tests/Unit/Risk/FTS_Test_Risk_ExposureLossLimit_Phase03.mq5.
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_Risk_REM_P13_002_DrawdownPeak");
   string err="";

   //=====================================================================
   // Scenario A: fresh Initialize() + same-day Capture() -- no rollover,
   // peak stays at its one-time bootstrap value (unaffected baseline case).
   //=====================================================================
   {
      CFTSRiskAccountStateProvider provider;
      bool init_ok = provider.Initialize(err);
      assert.IsTrue("scenario_a_initialize_succeeds",init_ok,err);

      SFTSRiskAccountState state;
      bool capture_ok = provider.Capture(state,err);
      assert.IsTrue("scenario_a_capture_succeeds",capture_ok,err);

      assert.AreEqualDouble("scenario_a_peak_equity_equals_current_equity_on_bootstrap",
                            state.equity,state.peak_equity,1e-6);
      assert.AreEqualDouble("scenario_a_drawdown_zero_at_bootstrap",
                            0.0,state.drawdown_percent,1e-6);
   }

   //=====================================================================
   // Scenario B (the REM-P13-002 fix itself): a real day-rollover must
   // preserve a previously-recorded high peak, not reset it.
   //=====================================================================
   {
      CFTSRiskAccountStateProvider provider;
      bool init_ok = provider.Initialize(err);
      assert.IsTrue("scenario_b_initialize_succeeds",init_ok,err);

      SFTSRiskAccountState baseline_state;
      bool baseline_ok = provider.Capture(baseline_state,err);
      assert.IsTrue("scenario_b_baseline_capture_succeeds",baseline_ok,err);

      const double live_equity  = baseline_state.equity;
      const double live_balance = baseline_state.balance;
      const double injected_peak_equity  = live_equity*2.0;
      const double injected_peak_balance = live_balance*2.0;

      // Simulate "yesterday's real peak was double today's equity."
      bool peak_ok = provider.SetPeakState(injected_peak_balance,injected_peak_equity,err);
      assert.IsTrue("scenario_b_set_peak_state_succeeds",peak_ok,err);

      // Force m_trading_day_start to a manufactured PAST day (two days ago), so the NEXT Capture()
      // genuinely detects a day-rollover and takes the real rollover code path.
      const datetime past_day_start = FTSRiskTradingDayStart(TimeCurrent()-2*86400);
      bool baseline_set_ok = provider.SetDailyBaselines(past_day_start,live_balance,live_equity,err);
      assert.IsTrue("scenario_b_set_daily_baselines_succeeds",baseline_set_ok,err);

      SFTSRiskAccountState rollover_state;
      bool rollover_ok = provider.Capture(rollover_state,err);
      assert.IsTrue("scenario_b_rollover_capture_succeeds",rollover_ok,err);

      // The genuine day-rollover branch just executed (current day != past_day_start). Confirm the
      // daily baseline correctly rolled forward, away from the artificial past day. (Comparing
      // against a second, independently-fetched TimeCurrent() "now" here would be fragile around a
      // real midnight boundary crossing mid-test; comparing against the known past_day_start value
      // already captured is not.)
      assert.IsTrue("scenario_b_trading_day_rolled_over_away_from_past_day",
                    rollover_state.trading_day_start>past_day_start,
                    StringFormat("past_day_start=%d trading_day_start=%d",
                                 (int)past_day_start,(int)rollover_state.trading_day_start));

      // ...while the injected high peak survived the SAME Capture() call that just rolled the day
      // over -- this is the exact invariant REM-P13-002 fixes. Before the fix, ResetTradingDay()
      // would have reset peak_equity/peak_balance back down to the live current equity/balance here.
      assert.AreEqualDouble("scenario_b_peak_equity_survives_day_rollover",
                            injected_peak_equity,rollover_state.peak_equity,1e-6);
      assert.AreEqualDouble("scenario_b_peak_balance_survives_day_rollover",
                            injected_peak_balance,rollover_state.peak_balance,1e-6);

      // And drawdown_percent is correctly computed against the SURVIVING peak (~50%), not against
      // a freshly-reset peak (which would read 0%).
      const double expected_drawdown_percent =
         (injected_peak_equity-rollover_state.equity)/injected_peak_equity*100.0;
      assert.AreEqualDouble("scenario_b_drawdown_percent_reflects_surviving_peak",
                            expected_drawdown_percent,rollover_state.drawdown_percent,0.5,
                            StringFormat("peak=%.2f equity=%.2f",injected_peak_equity,rollover_state.equity));
      assert.IsTrue("scenario_b_drawdown_is_meaningfully_nonzero",
                    rollover_state.drawdown_percent>25.0,
                    StringFormat("drawdown=%.2f%% (expected roughly 50%%, would read ~0%% if the old bug were still present)",
                                 rollover_state.drawdown_percent));
   }

   //=====================================================================
   // Scenario C: SetDailyBaselines()'s own ratchet-up behavior is unaffected
   // by this remediation -- restoring a daily baseline HIGHER than the
   // current peak still correctly raises the peak (pre-existing behavior,
   // re-confirmed here as a regression guard).
   //=====================================================================
   {
      CFTSRiskAccountStateProvider provider;
      provider.Initialize(err);

      SFTSRiskAccountState baseline_state;
      provider.Capture(baseline_state,err);

      const double higher_daily_start = baseline_state.equity*3.0;
      const datetime some_past_day = FTSRiskTradingDayStart(TimeCurrent()-86400);

      bool ratchet_ok = provider.SetDailyBaselines(some_past_day,higher_daily_start,higher_daily_start,err);
      assert.IsTrue("scenario_c_set_daily_baselines_ratchet_succeeds",ratchet_ok,err);

      SFTSRiskAccountState state;
      provider.Capture(state,err);

      assert.IsTrue("scenario_c_peak_ratcheted_up_by_daily_baseline_restore",
                    state.peak_equity>=higher_daily_start-1e-6,
                    StringFormat("peak_equity=%.2f expected>=%.2f",state.peak_equity,higher_daily_start));
   }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
