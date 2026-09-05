#property strict
#property script_show_confirm false

// PGM-26 F-010 -- TradePlanPersistence atomic write discipline (unit slice).
//
// Pins the NEW save-path contract headlessly:
//   - Save succeeds through temp+FileMove promotion (LOCAL namespace) and
//     consumes the temporary file (no .tmp residue).
//   - Overwrite refusal leaves the previously persisted record in place
//     (existence-level proof; content roundtrip is covered by the long-
//     standing Scripts/Failure_To_Success/FTS_TradePlanPersistence_Test.mq5
//     chart fixture, which also exercises fingerprint mutation detection).
//   - A corrupted on-disk record is rejected by validate-on-load, and a
//     subsequent overwrite-enabled save replaces it (FileMove-over-existing).
//
// Documented boundary: byte-exact CSV roundtrip parsing inside the MQL_TESTER
// agent sandbox is out of scope here (see boundary above); the COMMON-folder
// direct-write fallback follows the CFTSCapitalStatePersistence precedent and
// is exercised by production configuration review rather than this suite.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_TradePlanPersistence.mqh>

const string PERSIST_DIR   = "Failure_To_Success\\Tests\\AtomicWrite";
const string PERSIST_PREFIX= "FTS_AtomicWrite_";
ulong        g_plan_id       = 0;

void BuildTarget(
   const int    target_number,
   const double price,
   const double allocation,
   const double entry_price,
   const double risk_distance,
   const bool   final_target,
   SFTSApprovedTradeTarget &target)
  {
   target.Reset();

   target.target_number=target_number;
   target.price=price;
   target.allocation_percent=allocation;
   target.reward_distance=MathAbs(price-entry_price);
   target.risk_reward_ratio=target.reward_distance/risk_distance;
   target.enabled=true;
   target.final_target=final_target;
   target.valid=true;
   target.label=StringFormat("TP%d",target_number);
  }

bool BuildPlan(
   SFTSApprovedTradePlan &plan,
   string                &error_message)
  {
   SFTSApprovedTradePlanInput plan_input;
   plan_input.Reset();

   plan_input.analysis_cycle_id=88011;
   plan_input.confirmation_id=88012;
   plan_input.candidate_id=88013;
   plan_input.risk_decision_id=88014;

   plan_input.symbol=_Symbol;
   plan_input.timeframe=PERIOD_M15;
   plan_input.direction=FTS_APPROVED_DIRECTION_BUY;
   plan_input.order_style=FTS_APPROVED_ORDER_STYLE_MARKET;

   plan_input.entry_price=1.10000;
   plan_input.stop_loss_price=1.09500;

   const double risk_distance=plan_input.entry_price-plan_input.stop_loss_price;

   BuildTarget(1,1.10500,40.0,plan_input.entry_price,risk_distance,false,plan_input.targets[0]);
   BuildTarget(2,1.11000,30.0,plan_input.entry_price,risk_distance,false,plan_input.targets[1]);
   BuildTarget(3,1.11500,20.0,plan_input.entry_price,risk_distance,true, plan_input.targets[2]);

   plan_input.approved_volume=0.10;
   plan_input.approved_monetary_risk=50.0;
   plan_input.approved_risk_percent=0.50;

   plan_input.risk_distance=risk_distance;
   plan_input.minimum_required_rr=1.0;
   plan_input.approved_primary_rr=1.0;

   plan_input.candidate_created_time=D'2026.08.25 10:00:00';
   plan_input.risk_evaluation_time=D'2026.08.25 10:00:05';
   plan_input.candidate_expiration_time=D'2026.08.25 11:00:00';

   plan_input.configuration_fingerprint="ATOMIC_WRITE_CONFIG_1";

   plan_input.candidate_valid=true;
   plan_input.candidate_risk_eligible=true;
   plan_input.risk_decision_valid=true;
   plan_input.risk_approved=true;
   plan_input.risk_vetoed=false;
   plan_input.risk_rejected=false;
   plan_input.risk_consumed=false;
   plan_input.valid=true;
   plan_input.approval_message="F-010 atomic write fixture.";

   CFTSApprovedTradePlanBuilder builder;

   return(
      builder.Build(
         plan_input,
         D'2026.08.25 10:00:06',
         plan,
         error_message));
  }

bool ConfigureRepository(
   CFTSTradePlanPersistenceRepository &repository,
   const bool                          allow_overwrite,
   string                             &error_message)
  {
   SFTSTradePlanPersistenceConfig config;
   config.SetDefaults();

   config.directory_name=PERSIST_DIR;
   config.file_prefix=PERSIST_PREFIX;
   config.use_common_files=false;
   config.flush_after_write=true;
   config.allow_overwrite=allow_overwrite;
   config.delete_closed_records=false;

   return(repository.Configure(config,error_message));
  }

string RecordFileName()
  {
   return(PERSIST_DIR+"\\"+PERSIST_PREFIX+
          (string)g_plan_id+".csv");
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_TradePlanPersistence_AtomicWrite");
   string err="";

   SFTSApprovedTradePlan plan;
   assert.IsTrue("fixture_plan_builds",BuildPlan(plan,err),err);

   g_plan_id=plan.approved_plan_id;
   assert.IsTrue("fixture_plan_has_id",g_plan_id>0,
                 StringFormat("approved_plan_id=%I64u",g_plan_id));

   CFTSTradePlanPersistenceBuilder record_builder;

   SFTSPersistedTradePlanRecord record;
   record.Reset();

   assert.IsTrue("persisted_record_builds",
                 record_builder.BuildFromApprovedPlan(
                    plan,D'2026.08.25 10:00:07',record,err),err);

   string record_validation_error="";
   assert.IsTrue("persisted_record_validates",
                 record.Validate(record_validation_error),
                 record_validation_error);

   CFTSTradePlanPersistenceRepository repository;
   assert.IsTrue("repo_configures",
                 ConfigureRepository(repository,true,err),err);

   repository.Delete(g_plan_id,err);

   //===================================================================
   // 1+2: save through temp+promotion; no .tmp residue survives.
   //===================================================================
   assert.IsTrue("atomic_save_succeeds",repository.Save(record,err),err);

   const int local_flag=0;

   assert.IsFalse("no_temp_residue_after_save",
                  FileIsExist(RecordFileName()+".tmp",local_flag),
                  "successful promotion must consume the temporary file");

   assert.IsTrue("final_file_exists_after_save",
                 FileIsExist(RecordFileName(),local_flag),"");

   //===================================================================
   // 3: overwrite refusal preserves the previously persisted file.
   //===================================================================
   CFTSTradePlanPersistenceRepository refusal_repo;
   assert.IsTrue("refusal_repo_configures",
                 ConfigureRepository(refusal_repo,false,err),err);

   SFTSPersistedTradePlanRecord mutated=record;
   mutated.position_ticket=99001;

   assert.IsFalse("overwrite_refused",
                  refusal_repo.Save(mutated,err),
                  "allow_overwrite=false must refuse a second save");

   assert.IsTrue("refusal_preserved_original_file",
                 refusal_repo.Exists(g_plan_id),
                 "refused save must not disturb the existing record");
   assert.IsFalse("refusal_left_no_temp_residue",
                  FileIsExist(RecordFileName()+".tmp",local_flag),"");

   //===================================================================
   // 4: corrupted on-disk record is rejected by validate-on-load, then
   //    atomically replaced by an overwrite-enabled save.
   //===================================================================
   int corrupt_handle=
      FileOpen(RecordFileName(),FILE_WRITE|FILE_TXT);

   assert.IsTrue("corruption_write_opens",corrupt_handle!=INVALID_HANDLE,"");
   if(corrupt_handle!=INVALID_HANDLE)
     {
      FileWriteString(corrupt_handle,"CORRUPTED-PAYLOAD");
      FileClose(corrupt_handle);
     }

   SFTSPersistedTradePlanRecord rejected;
   rejected.Reset();
   assert.IsFalse("corrupt_record_rejected_on_load",
                  repository.Load(g_plan_id,rejected,err),
                  "expected validate-on-load rejection of a corrupted record");

   assert.IsTrue("atomic_replace_over_corrupt_succeeds",
                 repository.Save(record,err),err);

   assert.IsFalse("replace_consumed_temp_residue",
                  FileIsExist(RecordFileName()+".tmp",local_flag),"");

   assert.IsTrue("recovered_record_exists",
                 repository.Exists(g_plan_id),"");

   repository.Delete(g_plan_id,err);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }




