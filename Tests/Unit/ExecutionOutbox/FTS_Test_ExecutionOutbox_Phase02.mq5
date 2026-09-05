#property strict
#property script_show_confirm false

// PGM-26 Phase 02 (findings F-002/F-005): unit tests for the durable
// execution send-outbox contract - intent persistence, discovery of the
// crash-window set, resolution archiving, fingerprint integrity, identity
// monotonicity. Runtime wiring into the three OrderSend sites is covered by
// the program phase table's integration steps.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_ExecutionOutboxContract.mqh>

#define TEST_OUTBOX_DIR   "Failure_To_Success\\TestOutbox"
#define TEST_OUTBOX_PREFIX "FTS_TestOutbox_"

void CleanOutboxFiles()
  {
   string names[]={"FTS_TestOutbox_Index.csv","FTS_TestOutbox_Resolved.csv"};
   for(int f=0;f<ArraySize(names);f++)
     {
      const string p=TEST_OUTBOX_DIR+"\\"+names[f];
      if(FileIsExist(p,0))
         FileDelete(p,0);
     }
   for(int id=1;id<=16;id++)
     {
      const string p=TEST_OUTBOX_DIR+"\\"+TEST_OUTBOX_PREFIX+(string)id+".csv";
      if(FileIsExist(p,0))
         FileDelete(p,0);
     }
  }

bool MakeStore(CFTSExecutionOutboxStore &store)
  {
   SFTSExecutionOutboxConfig config;
   config.Reset();
   config.directory_name=TEST_OUTBOX_DIR;
   config.file_prefix=TEST_OUTBOX_PREFIX;
   config.flush_after_write=true;
   config.allow_tester_persistence=true;
   config.valid=true;
   string error="";
   return(store.Configure(config,error));
  }

void FillEntryIntent(SFTSExecutionOutboxRecord &record)
  {
   record.Reset();
   record.kind=FTS_OUTBOX_KIND_ENTRY;
   record.approved_plan_id=777;
   record.execution_record_id=42;
   record.symbol="EURUSD";
   record.magic_number=987654;
   record.trade_action=5;               // TRADE_ACTION_PENDING
   record.order_type=3;                 // ORDER_TYPE_SELL_LIMIT
   record.requested_volume=1.51;
   record.price=1.19106;
   record.stop_loss=1.19172;
   record.take_profit=1.19007;
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_ExecutionOutbox_Phase02");

   // Config validation.
   {
      SFTSExecutionOutboxConfig config;
      config.SetDefaults();
      string error="";
      assert.IsTrue("defaults_valid",config.Validate(error));
      config.flush_after_write=false;
      assert.IsFalse("flush_disabled_rejected",config.Validate(error));
   }

   CleanOutboxFiles();

   // Intent persistence + discovery + resolution lifecycle.
   {
      CFTSExecutionOutboxStore store;
      assert.IsTrue("configure_ok",MakeStore(store));

      SFTSExecutionOutboxRecord intent;
      FillEntryIntent(intent);
      string error="";
      assert.IsTrue("save_intent_persists",store.SaveIntent(intent,error),error);

      SFTSExecutionOutboxRecord loaded;
      loaded.Reset();
      const bool load_ok=store.Load(intent.record_id,loaded,error);
      assert.IsTrue("intent_loads_back",load_ok,error);
      assert.AreEqualDouble("roundtrip_price",1.19106,loaded.price,1e-9);
      assert.AreEqualString("roundtrip_fingerprint_rebuild",
                            loaded.BuildFingerprint(),loaded.request_fingerprint);
      assert.IsTrue("fresh_intent_is_unresolved",loaded.Unresolved());

      SFTSExecutionOutboxRecord pending[];
      assert.IsTrue("discover_finds_crash_window",
                    store.DiscoverUnresolved(pending,error) && ArraySize(pending)==1);

      // Tamper detection (F-047 repaired: the prior assertion compared the
      // rebuilt fingerprint against stored+"(mismatch)", an equality that can
      // never hold). The production contract is: mutating any fingerprint-
      // covered field changes BuildFingerprint() and makes Validate() fail
      // closed with a stale-fingerprint rejection; the stored value itself is
      // never mutated by the store.
      const string stored_fingerprint=loaded.request_fingerprint;

      loaded.price+=0.00010;

      assert.IsTrue("tampered_field_changes_rebuilt_fingerprint",
                    loaded.BuildFingerprint()!=stored_fingerprint,
                    "mutating price must alter the rebuilt fingerprint");
      string tamper_error="";
      assert.IsFalse("tampered_record_fails_validate",
                     loaded.Validate(tamper_error),
                     "expected stale-fingerprint rejection after tampering");
      assert.IsTrue("tamper_rejection_names_stale_fingerprint",
                    StringFind(tamper_error,"fingerprint")>=0,tamper_error);

      // Resolution archives and clears the crash window.
      assert.IsTrue("resolve_succeeds",
                    store.Resolve(intent.record_id,FTS_OUTBOX_BROKER_ACCEPTED,
                                  10009,123456789,error));
      SFTSExecutionOutboxRecord after[];
      assert.IsTrue("crash_window_cleared_after_resolve",
                    store.DiscoverUnresolved(after,error) && ArraySize(after)==0);

      // Identity monotonicity: next intent gets a fresh id.
      SFTSExecutionOutboxRecord second;
      FillEntryIntent(second);
      second.kind=FTS_OUTBOX_KIND_CANCEL;
      second.approved_plan_id=778;
      assert.IsTrue("second_save_persists",store.SaveIntent(second,error),error);
      assert.IsTrue("record_ids_monotonic",second.record_id>intent.record_id);
     }

   // Invalid candidate rejection.
   {
      CFTSExecutionOutboxStore store;
      MakeStore(store);
      SFTSExecutionOutboxRecord bad;
      FillEntryIntent(bad);
      bad.symbol="";
      string error="";
      assert.IsFalse("empty_symbol_rejected",store.SaveIntent(bad,error));
      assert.IsTrue("rejection_carries_reason",StringLen(error)>0);
     }

   // Missing file graceful failure.
   {
      CleanOutboxFiles();
      CFTSExecutionOutboxStore store;
      MakeStore(store);
      SFTSExecutionOutboxRecord none;
      none.Reset();
      string error="";
      assert.IsFalse("missing_record_fails_gracefully",
                     store.Load(999,none,error));
      assert.IsTrue("missing_record_reports_reason",StringLen(error)>0);
     }

   CleanOutboxFiles();

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
