#property strict
#property script_show_confirm false

// REM-P18-001 regression test. Confirmed defect (Program 18, Phase 04): CFTSPortfolioAccountEngine's
// drawdown-equity peak had no cross-restart persistence anywhere in the engine or its Integration wiring
// -- a freshly-initialized engine (simulating a restart) whose first observed equity reading was already
// below the true historical peak computed zero drawdown and never vetoed, silently losing the drawdown
// veto's protective memory exactly when it matters most (a restart mid-drawdown).
//
// Fix: added CFTSPortfolioAccountEngine::SetPeakState() and the top-level
// CFTSPortfolioEngine::SetAccountPeakState() passthrough, mirroring the existing, already-certified
// Risk-engine precedent (CFTSRiskAccountStateProvider::SetPeakState() /
// CFTSRiskManagementEngine::SetAccountPeakState(), from REM-P13-002) exactly -- a caller that has read a
// historical peak from a persisted source can now restore it after Initialize(), so the drawdown veto's
// protective memory can survive a restart. This test proves the override method itself works correctly:
// it updates the in-memory peak, rejects invalid values, and the restored peak correctly drives the
// drawdown-percentage and veto calculations exactly as if the engine had observed that peak live.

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

   CFTSTestAssert assert("FTS_Test_Portfolio_REM_P18_001_PeakPersistence");
   string err="";

   SFTSPortfolioConfig config;
   config.SetDefaults();

   //=====================================================================
   // Part A -- SetPeakState() is rejected before Initialize() and
   // rejects invalid (non-positive / non-finite) values.
   //=====================================================================
   CFTSPortfolioAccountEngine uninitialized_engine;
   bool rejected_before_init=uninitialized_engine.SetPeakState(100000.0,100000.0,err);
   assert.IsFalse("set_peak_state_rejected_before_initialize",rejected_before_init,
                 "SetPeakState must be rejected before Initialize().");

   CFTSPortfolioAccountEngine engine_a;
   engine_a.Initialize(config,err);

   bool rejected_zero=engine_a.SetPeakState(0.0,100000.0,err);
   assert.IsFalse("set_peak_state_rejects_zero_peak_balance",rejected_zero,
                 "SetPeakState must reject a zero peak balance.");

   bool rejected_negative=engine_a.SetPeakState(100000.0,-1.0,err);
   assert.IsFalse("set_peak_state_rejects_negative_peak_equity",rejected_negative,
                 "SetPeakState must reject a negative peak equity.");

   //=====================================================================
   // Part B -- THE FIX ITSELF. This is the exact scenario Phase 04's
   // Part B reproduced as a confirmed defect: a freshly-initialized
   // engine (simulating a restart) whose first observed equity is
   // already 12% below the true historical peak. Previously this
   // computed zero drawdown and never vetoed. Now, a caller that has
   // read the persisted historical peak calls SetAccountPeakState()
   // immediately after Initialize(), and the drawdown veto correctly
   // reflects the true, restored historical peak.
   //=====================================================================
   CFTSPortfolioEngine restarted_engine;
   restarted_engine.Initialize(config,err);

   // Simulate a caller (e.g. startup reconciliation) restoring a persisted historical peak of 100,000,
   // read from wherever it was durably stored before the restart.
   bool restore_ok=restarted_engine.SetAccountPeakState(100000.0,100000.0,err);
   assert.IsTrue("set_account_peak_state_restores_persisted_peak",restore_ok,err);

   restarted_engine.Start(err);

   SFTSPortfolioAccountInput input_post_restart;
   BuildAccountInput(88000.0,input_post_restart);
   SFTSPortfolioRefreshResult refresh_result;
   bool refreshed=restarted_engine.RefreshInjected(input_post_restart,refresh_result,err);
   assert.IsTrue("refresh_after_peak_restoration_succeeds",refreshed,err);

   SFTSPortfolioAccountState account_state;
   restarted_engine.GetAccountState(account_state,err);

   assert.AreEqualDouble("restored_peak_equity_is_true_historical_high",
                         100000.0,account_state.peak_equity,0.01,
                         "FIX VERIFIED: after SetAccountPeakState() restores the true historical peak, the account state reflects 100,000 -- not the first post-restart reading of 88,000.");

   const double expected_drawdown_percent=(100000.0-88000.0)/100000.0*100.0;
   assert.AreEqualDouble("restored_peak_produces_correct_12_percent_drawdown",
                         expected_drawdown_percent,account_state.equity_drawdown_percent,0.0001,
                         "FIX VERIFIED: with the true historical peak restored, the computed drawdown is the correct 12% -- not 0%, as it was before the fix (see Phase04 report Part B).");

   assert.IsTrue("restored_peak_drawdown_veto_fires_correctly",
                refresh_result.account_result.drawdown_limit_breached,
                "FIX VERIFIED: the drawdown veto now correctly fires against the restored historical peak, closing the gap Phase 04 confirmed by real execution.");
   assert.IsTrue("restored_peak_capital_safety_veto_fires",
                refresh_result.capital_safety_veto,
                "FIX VERIFIED: the capital-safety veto now correctly fires post-restart, blocking new exposure exactly as it would have if the engine had never restarted.");

   //=====================================================================
   // Part C -- without calling SetAccountPeakState() (a caller that has
   // no persisted peak to restore, e.g. a genuinely fresh account),
   // behavior is unchanged from before the fix: the peak seeds from the
   // first reading, by design, and is not itself a defect (Discovery
   // Item 3 was about the ABSENCE of a restoration mechanism, not about
   // this fallback behavior).
   //=====================================================================
   CFTSPortfolioEngine fresh_engine;
   fresh_engine.Initialize(config,err);
   fresh_engine.Start(err);

   SFTSPortfolioAccountInput input_fresh;
   BuildAccountInput(88000.0,input_fresh);
   SFTSPortfolioRefreshResult fresh_refresh_result;
   fresh_engine.RefreshInjected(input_fresh,fresh_refresh_result,err);

   SFTSPortfolioAccountState fresh_state;
   fresh_engine.GetAccountState(fresh_state,err);

   assert.AreEqualDouble("no_restoration_call_still_seeds_from_first_reading",
                         88000.0,fresh_state.peak_equity,0.01,
                         "Without a SetAccountPeakState() call, the peak correctly seeds from the first reading -- this remains the correct fallback for a genuinely fresh account with no persisted history.");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
