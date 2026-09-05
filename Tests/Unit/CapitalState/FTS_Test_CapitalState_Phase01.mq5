#property strict
#property script_show_confirm false

// PGM-26 Capital-Safety & Durability Hardening, Phase 01 (finding F-001).
// Unit tests for Core/FTS_CapitalStatePersistence.mqh: config validation,
// durable roundtrip, fingerprint tamper detection, validation rules,
// capture/persist dedup + revisioning, cadence gating, corruption rejection.
// Runtime restore wiring is covered separately by the restart-mid-drawdown
// scenario (operator-run; see program phase table).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_CapitalStatePersistence.mqh>

#define TEST_CAPITAL_DIR   "Failure_To_Success\\TestCapitalState"
#define TEST_CAPITAL_FILE  "FTS_TestCapitalState.csv"

bool DeleteTestFile()
  {
   const string path=TEST_CAPITAL_DIR+"\\"+TEST_CAPITAL_FILE;
   if(FileIsExist(path,0))
      return(FileDelete(path,0));
   return(true);
  }

CFTSCapitalStatePersistence *CreateConfiguredStore()
  {
   SFTSCapitalStateConfig config;
   config.Reset();
   config.directory_name=TEST_CAPITAL_DIR;
   config.file_name=TEST_CAPITAL_FILE;
   config.sampling_cadence_seconds=300;
   config.flush_after_write=true;
   config.valid=true;

   CFTSCapitalStatePersistence *store=new CFTSCapitalStatePersistence();
   string error="";
   if(!store.Configure(config,error))
     {
      delete store;
      PrintFormat("Test setup failure: %s",error);
      return(NULL);
     }
   return(store);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_CapitalState_Phase01");

   // --- Config validation -------------------------------------------------
   {
      SFTSCapitalStateConfig config;
      config.SetDefaults();
      string error="";
      assert.IsTrue("defaults_are_valid",config.Validate(error));

      config.sampling_cadence_seconds=10;
      assert.IsFalse("cadence_below_30s_rejected",config.Validate(error));

      config.SetDefaults();
      config.flush_after_write=false;
      assert.IsFalse("flush_disabled_rejected",config.Validate(error));
   }

   // --- Roundtrip: save -> load identical ---------------------------------
   {
      DeleteTestFile();
      CFTSCapitalStatePersistence *store=CreateConfiguredStore();
      if(store!=NULL)
        {
         string error="";
         const bool saved=store.CaptureAndPersist(
            1234567890,"USD",
            (datetime)(long)1770000000,
            10000.00,10050.25,
            10250.75,10300.50,
            true,error);
         assert.IsTrue("roundtrip_save_succeeds",saved);

         SFTSCapitalStateRecord loaded;
         loaded.Reset();
         const bool load_ok=store.Load(loaded,error);
         assert.IsTrue("roundtrip_load_succeeds",load_ok);
         if(load_ok)
           {
            assert.AreEqualInt("roundtrip_login",1234567890,loaded.account_login);
            assert.AreEqualString("roundtrip_currency","USD",loaded.account_currency);
            assert.AreEqualDouble("roundtrip_daily_balance",10000.00,loaded.daily_start_balance,1e-9);
            assert.AreEqualDouble("roundtrip_daily_equity",10050.25,loaded.daily_start_equity,1e-9);
            assert.AreEqualDouble("roundtrip_peak_balance",10250.75,loaded.peak_balance,1e-9);
            assert.AreEqualDouble("roundtrip_peak_equity",10300.50,loaded.peak_equity,1e-9);
            assert.AreEqualString("roundtrip_fingerprint_matches_rebuild",
                                  loaded.BuildFingerprint(),loaded.record_fingerprint);
           }
         delete store;
        }
   }

   // --- Fingerprint tamper detection --------------------------------------
   {
      SFTSCapitalStateRecord record;
      record.Reset();
      record.account_login=1;
      record.account_currency="EUR";
      record.trading_day_start=(datetime)(long)1770000000;
      record.daily_start_balance=5000.0;
      record.daily_start_equity=5100.0;
      record.peak_balance=5200.0;
      record.peak_equity=5300.0;
      record.updated_time=(datetime)(long)1770000100;
      record.writer_revision=7;
      record.record_fingerprint=record.BuildFingerprint();
      record.valid=true;

      string error="";
      assert.IsTrue("valid_record_passes_validation",record.Validate(error));

      const double original_peak=record.peak_equity;
      record.peak_equity=original_peak+250.0;
      assert.IsFalse("tampered_peak_fails_fingerprint",record.Validate(error));
      record.peak_equity=original_peak;
   }

   // --- Peaks below daily baselines are structurally invalid --------------
   {
      SFTSCapitalStateRecord record;
      record.Reset();
      record.account_login=1;
      record.account_currency="EUR";
      record.trading_day_start=(datetime)(long)1770000000;
      record.daily_start_balance=5000.0;
      record.daily_start_equity=5100.0;
      record.peak_balance=4000.0;   // Below daily start balance.
      record.peak_equity=5300.0;
      record.updated_time=(datetime)(long)1770000100;
      record.writer_revision=1;
      record.record_fingerprint=record.BuildFingerprint();
      record.valid=true;

      string error="";
      assert.IsFalse("peaks_below_daily_rejected",record.Validate(error));
   }

   // --- Capture dedup + forced revision bump ------------------------------
   {
      DeleteTestFile();
      CFTSCapitalStatePersistence *store=CreateConfiguredStore();
      if(store!=NULL)
        {
         string error="";
         assert.IsTrue("first_capture_persists",
                       store.CaptureAndPersist(42,"USD",(datetime)(long)1770000000,
                                               100.0,100.0,100.0,100.0,true,error));

         SFTSCapitalStateRecord after_first;
         after_first.Reset();
         store.Load(after_first,error);
         const ulong revision_first=after_first.writer_revision;

         // Identical values, not forced: skipped, no revision bump.
         assert.IsTrue("identical_capture_skips_write",
                       store.CaptureAndPersist(42,"USD",(datetime)(long)1770000000,
                                               100.0,100.0,100.0,100.0,false,error));
         SFTSCapitalStateRecord after_skip;
         after_skip.Reset();
         store.Load(after_skip,error);
         assert.AreEqualInt("skip_does_not_bump_revision",
                            (long)revision_first,(long)after_skip.writer_revision);

         // Forced capture always persists and advances the revision.
         assert.IsTrue("forced_capture_persists",
                       store.CaptureAndPersist(42,"USD",(datetime)(long)1770000000,
                                               100.0,100.0,110.0,110.0,true,error));
         SFTSCapitalStateRecord after_force;
         after_force.Reset();
         store.Load(after_force,error);
         assert.IsTrue("force_bumps_revision",
                       revision_first!=after_force.writer_revision);
         assert.AreEqualDouble("forced_values_persisted",110.0,after_force.peak_balance,1e-9);

         // Cadence gate: immediately after a persist, SampleDue is false;
         // beyond the cadence it turns true again.
         assert.IsFalse("sample_due_false_within_cadence",
                        store.SampleDue((datetime)(long)1770000100));
         assert.IsTrue("sample_due_true_after_cadence",
                       store.SampleDue((datetime)(long)1770000100+300));

         delete store;
        }
   }

   // --- Corruption rejection ----------------------------------------------
   {
      DeleteTestFile();
      CFTSCapitalStatePersistence *store=CreateConfiguredStore();
      if(store!=NULL)
        {
         string error="";
         store.CaptureAndPersist(7,"GBP",(datetime)(long)1770000000,
                                 200.0,200.0,220.0,220.0,true,error);

         // Overwrite with garbage directly.
         FolderCreate(TEST_CAPITAL_DIR,0);
         const int handle=FileOpen(TEST_CAPITAL_DIR+"\\"+TEST_CAPITAL_FILE,
                                   FILE_CSV|FILE_ANSI|FILE_WRITE|FILE_SHARE_READ,';');
         if(handle!=INVALID_HANDLE)
           {
            FileWrite(handle,"999","not","a","valid","record");
            FileClose(handle);
           }

         SFTSCapitalStateRecord poisoned;
         poisoned.Reset();
         assert.IsFalse("corrupt_file_rejected",store.Load(poisoned,error));

         delete store;
        }

      // Missing file after cleanup: graceful failure, no crash.
      DeleteTestFile();
      CFTSCapitalStatePersistence *missing=CreateConfiguredStore();
      if(missing!=NULL)
        {
         SFTSCapitalStateRecord none;
         none.Reset();
         string missing_error="";
         assert.IsFalse("missing_file_load_fails_gracefully",
                        missing.Load(none,missing_error));
         assert.IsTrue("missing_file_reports_reason",StringLen(missing_error)>0);
         delete missing;
        }
   }

   DeleteTestFile();

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
