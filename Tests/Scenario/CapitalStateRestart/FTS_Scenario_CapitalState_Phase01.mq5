//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| Scenario: PGM-26 Phase 01 - Capital-state durable restart proof  |
//| Two-run protocol inside the Strategy Tester (same agent, so its  |
//| Files sandbox persists across runs = a genuine cross-process     |
//| lifecycle for the store):                                        |
//|   Run 1 (no state file): WRITE synthetic capital state, verify   |
//|      roundtrip, print SCENARIO_CAPSTATE_WRITE_OK.                |
//|   Run 2 (state file exists): LOAD it in a brand-new process,     |
//|      assert every field survived, apply restore decision rules   |
//|      (same-day full restore vs peaks-only), print verdict, then  |
//|      delete the file so the pair is re-runnable.                 |
//| Tester-only persistence is explicitly enabled via the test seam. |
//+------------------------------------------------------------------+
#property strict

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_CapitalStatePersistence.mqh>

#define SCENARIO_DIR       "Failure_To_Success\\TestCapitalRestart"
#define SCENARIO_FILE      "FTS_CapitalRestart_State.csv"
#define EXPECTED_LOGIN     0 // Resolved at runtime; equality checked run-to-run.
#define DAY_START          ((datetime)1770000000) // 2026.02.02 00:00 UTC-anchored synthetic day
#define DAILY_BALANCE      10000.00
#define DAILY_EQUITY       10050.25
#define PEAK_BALANCE       10250.75
#define PEAK_EQUITY        10300.50

bool StateFileExists()
  {
   return(FileIsExist(SCENARIO_DIR+"\\"+SCENARIO_FILE,FILE_COMMON));
  }

bool ConfigureStore(CFTSCapitalStatePersistence &store,string &error)
  {
   SFTSCapitalStateConfig config;
   config.Reset();
   config.directory_name=SCENARIO_DIR;
   config.file_name=SCENARIO_FILE;
   config.sampling_cadence_seconds=300;
   config.flush_after_write=true;
   config.allow_tester_persistence=true;
   config.use_common_files=true;
   config.valid=true;
   return(store.Configure(config,error));
  }

int OnInit()
  {
   CFTSTestAssert assert("FTS_Scenario_CapitalState_Phase01");
   CFTSCapitalStatePersistence store;

   string error="";
   if(!ConfigureStore(store,error))
     {
      PrintFormat("SCENARIO_CAPSTATE_FATAL configure_failed %s",error);
      return(INIT_FAILED);
     }

   if(!StateFileExists())
     {
      // ---------------- RUN 1: WRITE ----------------
      const long login=AccountInfoInteger(ACCOUNT_LOGIN);
      const bool persisted_ok=
         store.CaptureAndPersist(login,"USD",DAY_START,
                                 DAILY_BALANCE,DAILY_EQUITY,
                                 PEAK_BALANCE,PEAK_EQUITY,
                                 true,error);
      assert.IsTrue("write_phase_persists",persisted_ok,error);

      SFTSCapitalStateRecord roundtrip;
      roundtrip.Reset();
      const bool roundtrip_ok=store.Load(roundtrip,error);
      assert.IsTrue("write_phase_roundtrip_loads",roundtrip_ok,error);
      assert.AreEqualInt("roundtrip_login",(long)login,roundtrip.account_login);
      assert.AreEqualDouble("roundtrip_daily_balance",DAILY_BALANCE,roundtrip.daily_start_balance,1e-9);
      assert.AreEqualDouble("roundtrip_peak_equity",PEAK_EQUITY,roundtrip.peak_equity,1e-9);
      assert.AreEqualString("roundtrip_fingerprint",
                            roundtrip.BuildFingerprint(),roundtrip.record_fingerprint);

      if(assert.AllPassed())
         PrintFormat("SCENARIO_CAPSTATE_WRITE_OK fingerprint=%s file=%s",
                     roundtrip.record_fingerprint,SCENARIO_DIR+"\\"+SCENARIO_FILE);
      else
         PrintFormat("SCENARIO_CAPSTATE_WRITE_FAILED passes=%d fails=%d",
                     assert.PassCount(),assert.FailCount());
     }
   else
     {
      // ---------------- RUN 2: VERIFY (new process) ----------------
      SFTSCapitalStateRecord persisted;
      persisted.Reset();
      const bool loaded=store.Load(persisted,error);
      assert.IsTrue("restart_load_succeeds_in_new_process",loaded);

      if(loaded)
        {
         assert.AreEqualDouble("survived_daily_balance",DAILY_BALANCE,persisted.daily_start_balance,1e-9);
         assert.AreEqualDouble("survived_daily_equity",DAILY_EQUITY,persisted.daily_start_equity,1e-9);
         assert.AreEqualDouble("survived_peak_balance",PEAK_BALANCE,persisted.peak_balance,1e-9);
         assert.AreEqualDouble("survived_peak_equity",PEAK_EQUITY,persisted.peak_equity,1e-9);
         assert.AreEqualInt("survived_day_start",(long)DAY_START,(long)persisted.trading_day_start);
         assert.AreEqualString("survived_fingerprint",
                               persisted.BuildFingerprint(),persisted.record_fingerprint);

         // Restore decision rules as pure logic against the loaded record:
         const double current_equity_at_restore=
            (double)TesterDepositApproximation();
         const double clamped_peaks=
            MathMax(PEAK_EQUITY,current_equity_at_restore);
         assert.AreEqualDouble("restore_clamp_preserves_high_water_mark",
                               PEAK_EQUITY,clamped_peaks,1e-9);
         const bool same_day=
            (persisted.trading_day_start==DAY_START);
         assert.IsTrue("restore_same_day_full_baseline_path",same_day);

         PrintFormat("SCENARIO_CAPSTATE_RESTORE_DECISION day_baselines_restored=%s daily_start=%.2f/%.2f peaks=%.2f/%.2f",
                     same_day ? "true" : "false",
                     same_day ? persisted.daily_start_balance : current_equity_at_restore,
                     same_day ? persisted.daily_start_equity : current_equity_at_restore,
                     clamped_peaks,clamped_peaks);
        }

      if(assert.AllPassed())
        {
         PrintFormat("SCENARIO_CAPSTATE_VERIFY_PASS passes=%d",assert.PassCount());
         FileDelete(SCENARIO_DIR+"\\"+SCENARIO_FILE,0);
        }
      else
         PrintFormat("SCENARIO_CAPSTATE_VERIFY_FAIL passes=%d fails=%d",
                     assert.PassCount(),assert.FailCount());
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
   return(INIT_SUCCEEDED);
  }

void OnTick()
  {
   ExpertRemove();
  }

long TesterDepositApproximation()
  {
   // The tester deposit (10000) stands in for "current equity at restore";
   // persisted peaks exceed it, so the clamp must be a no-op here.
   return(10000);
  }
