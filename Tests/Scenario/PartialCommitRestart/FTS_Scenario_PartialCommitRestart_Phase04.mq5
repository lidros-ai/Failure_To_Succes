#property strict
#property script_show_confirm false

// Program 19, Phase 04 -- partial-commit restart audit for Recovery/FTS_RecoveryEngine.mqh.
// Acceptance criterion (PGM-19-recovery.md): "Constructed partial-commit restart is correctly flagged."
//
// Simulates a restart after a mid-transaction failure: the internal repository holds one expected,
// active FTS position (as if Lifecycle had already registered it before a crash/restart), but the broker
// itself has no matching position at all -- the trade never actually completed, or its confirmation was
// lost. Proves the full CFTSRecoveryEngine pipeline correctly classifies this as
// FTS_RECOVERY_ITEM_MISSING_BROKER_POSITION, decides MARK_RECONCILIATION, and surfaces it all the way up
// to a top-level reconciliation-required, capital-safety-veto run result -- never silently accepted or
// dropped. Pure/computational: zero broker calls, deterministic injected data only.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Recovery/FTS_RecoveryEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Scenario_PartialCommitRestart_Phase04");
   string err="";

   SFTSRecoveryConfig config;
   config.SetDefaults();
   // fail_on_missing_fts_position defaults to true -- kept at the shipped default deliberately.

   CFTSRecoveryEngine engine;
   engine.Configure(config,err);
   engine.Initialize(err);
   engine.Start(err);

   SFTSRecoveryBrokerPosition empty_brokers[];
   ArrayResize(empty_brokers,0);

   SFTSRecoveryExpectedPosition expected[1];
   expected[0].Reset();
   expected[0].expected_id=1;
   expected[0].managed_position_id=9001;
   expected[0].lifecycle_id=9001;
   expected[0].symbol="EURUSD";
   expected[0].direction=FTS_POSITION_DIRECTION_BUY;
   expected[0].source=FTS_RECOVERY_DATA_MANUAL_INJECTION;
   expected[0].initial_volume=0.10;
   expected[0].expected_volume=0.10;
   expected[0].entry_price=1.10000;
   expected[0].stop_loss=1.09500;
   expected[0].take_profit=1.11000;
   expected[0].open_time=TimeCurrent()-3600;
   expected[0].latest_update_time=TimeCurrent()-3600;
   expected[0].capture_time=TimeCurrent()-3600;
   expected[0].expected_active=true;
   expected[0].broker_confirmation_expected=true;
   expected[0].reconciliation_required=false;
   expected[0].valid=true;

   SFTSRecoveryRunResult run_result;
   const bool recover_ok=
      engine.RecoverInjected(empty_brokers,0,expected,1,run_result,err);

   assert.IsTrue("partial_commit_run_completes",recover_ok,
                "The pipeline itself must complete (a mismatch is a classified outcome, not a pipeline "+
                "failure). err="+err);
   assert.IsTrue("partial_commit_run_marked_completed",run_result.completed,
                "The run must be marked completed even though reconciliation is required.");

   assert.AreEqualInt("partial_commit_one_expected_position",1,run_result.expected_position_count,"");
   assert.AreEqualInt("partial_commit_zero_broker_positions",0,run_result.broker_position_count,"");
   assert.AreEqualInt("partial_commit_one_recovery_item",1,run_result.recovery_item_count,
                      "The unmatched expected position must produce exactly one recovery item.");
   assert.AreEqualInt("partial_commit_one_decision",1,run_result.decision_count,"");

   assert.IsTrue("partial_commit_mapping_flags_reconciliation",
                run_result.mapping_result.reconciliation_required,
                "CFTSRecoveryPositionMapper must itself flag reconciliation_required for the missing item.");
   assert.AreEqualInt("partial_commit_mapping_missing_position_count",
                      1,run_result.mapping_result.missing_position_count,
                      "The mapping result must count exactly one missing-broker-position item.");

   assert.AreEqualInt("partial_commit_decision_reconciliation_count",
                      1,run_result.decision_result.reconciliation_count,
                      "Exactly one decision must classify as requiring reconciliation.");
   assert.IsTrue("partial_commit_decision_engine_veto",
                run_result.decision_result.capital_safety_veto,
                "The Decision Engine's own evaluation must assert the capital-safety veto.");

   assert.AreEqualInt("partial_commit_safety_missing_broker_position_count",
                      1,run_result.safety_result.missing_result.missing_broker_position_count,
                      "The Safety Coordinator's missing-position finding count must be exactly one.");
   assert.IsTrue("partial_commit_safety_missing_state_detected",
                run_result.safety_result.missing_result.missing_state_detected,"");

   //=====================================================================
   // The core acceptance criterion: the mismatch must be correctly
   // flagged all the way up to the top-level run result, not silently
   // dropped or accepted as clean.
   //=====================================================================
   assert.IsTrue("partial_commit_run_reconciliation_required",
                run_result.reconciliation_required,
                "THE CORE ACCEPTANCE CRITERION: a partial-commit mismatch must be correctly flagged as "+
                "requiring reconciliation.");
   assert.IsTrue("partial_commit_run_capital_safety_veto",run_result.capital_safety_veto,
                "A partial-commit mismatch must assert the capital-safety veto.");
   assert.IsFalse("partial_commit_run_not_operational",run_result.operational,
                 "The engine must not report itself operational while a mismatch is unresolved.");
   assert.IsTrue("partial_commit_result_classification",
                run_result.result==FTS_RECOVERY_RUN_RESULT_RECONCILIATION_REQUIRED,
                "The run's own result classification must be RECONCILIATION_REQUIRED, not COMPLETED or "+
                "COMPLETED_WITH_WARNING.");
   assert.IsFalse("partial_commit_not_falsely_synchronized",run_result.synchronized,
                 "A mismatched restart must not be reported as synchronized.");

   assert.IsTrue("engine_capital_safety_veto_true_after_mismatch",engine.CapitalSafetyVeto(),
                "CFTSRecoveryEngine::CapitalSafetyVeto() must be true after an unresolved mismatch.");
   assert.IsTrue("engine_reconciliation_required_after_mismatch",engine.ReconciliationRequired(),
                "CFTSRecoveryEngine::ReconciliationRequired() must be true after an unresolved mismatch.");
   assert.IsFalse("engine_not_operational_after_mismatch",engine.IsOperational(),
                 "CFTSRecoveryEngine::IsOperational() must be false after an unresolved mismatch.");

   //=====================================================================
   // Confirm no broker mutation was attempted -- Recovery must only ever
   // flag the mismatch, never place, close, or modify anything.
   //=====================================================================
   SFTSRecoveryExecutionRecord execution_records[];
   int execution_record_copy_count=0;
   engine.CopyExecutionRecords(execution_records,execution_record_copy_count,err);

   assert.AreEqualInt("partial_commit_one_execution_record",1,execution_record_copy_count,
                      "Exactly one execution record must exist (for the single mismatched item).");
   if(execution_record_copy_count==1)
     {
      assert.IsFalse("partial_commit_no_broker_mutation_attempted",
                    execution_records[0].broker_mutation_attempted,
                    "Recovery must never attempt a broker mutation, even for an unresolved mismatch.");
      assert.IsTrue("partial_commit_execution_result_blocked",
                   execution_records[0].result==FTS_RECOVERY_EXECUTION_RECONCILIATION_MARKED,
                   "The execution record's result must be RECONCILIATION_MARKED.");
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
