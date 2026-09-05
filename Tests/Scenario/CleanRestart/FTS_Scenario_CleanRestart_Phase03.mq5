#property strict
#property script_show_confirm false

// Program 19, Phase 03 -- clean-restart reconciliation audit for Recovery/FTS_RecoveryEngine.mqh.
// Acceptance criterion (PGM-19-recovery.md): "Clean restart produces no false reconciliation-required
// flag."
//
// A "clean restart" is the case where the account holds zero broker positions and the repository has
// zero expected (internal) positions to reconcile against -- e.g. a fresh EA start with no prior trading
// history. This scenario proves the full top-level CFTSRecoveryEngine pipeline (Discovery -> Mapping ->
// Decision -> Reconstruction Planning -> Execution -> Safety) correctly treats an empty inventory as a
// healthy, operational, non-vetoed completion rather than a false-positive reconciliation requirement.
// This is a pure/computational test: zero broker calls, deterministic injected empty arrays only.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Recovery/FTS_RecoveryEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Scenario_CleanRestart_Phase03");
   string err="";

   SFTSRecoveryConfig config;
   config.SetDefaults();

   CFTSRecoveryEngine engine;

   assert.IsTrue("engine_configures",engine.Configure(config,err),
                "A default-valid configuration must be accepted. err="+err);
   assert.IsTrue("engine_initializes",engine.Initialize(err),
                "Initialize must succeed after Configure. err="+err);
   assert.IsTrue("engine_starts",engine.Start(err),
                "Start must succeed after Initialize. err="+err);

   SFTSRecoveryBrokerPosition empty_brokers[];
   SFTSRecoveryExpectedPosition empty_expected[];
   ArrayResize(empty_brokers,0);
   ArrayResize(empty_expected,0);

   SFTSRecoveryRunResult run_result;
   const bool recover_ok=
      engine.RecoverInjected(empty_brokers,0,empty_expected,0,run_result,err);

   assert.IsTrue("clean_restart_run_succeeds",recover_ok,
                "A zero-broker/zero-expected Recovery run must succeed, not fail. err="+err);
   assert.IsTrue("clean_restart_discovery_completed",run_result.discovery_completed,
                "The discovery stage must complete even with zero positions.");
   assert.IsTrue("clean_restart_mapping_completed",run_result.mapping_completed,
                "The mapping stage must complete (an empty mapping is a valid, available mapping).");
   assert.IsTrue("clean_restart_decisions_completed",run_result.decisions_completed,
                "The decision stage must complete with zero recovery items to evaluate.");
   assert.IsTrue("clean_restart_reconstruction_planning_completed",
                run_result.reconstruction_planning_completed,
                "The reconstruction-planning stage must complete with zero decisions to plan.");
   assert.IsTrue("clean_restart_execution_completed",run_result.execution_completed,
                "The execution stage must complete with zero plans to execute.");
   assert.IsTrue("clean_restart_safety_completed",run_result.safety_completed,
                "The safety-evaluation stage must complete.");
   assert.IsTrue("clean_restart_run_completed",run_result.completed,
                "The overall run must be marked completed.");
   assert.IsTrue("clean_restart_run_successful",run_result.successful,
                "The overall run must be marked successful.");
   assert.IsTrue("clean_restart_synchronized",run_result.synchronized,
                "A clean, empty inventory must be reported as synchronized.");

   assert.IsFalse("clean_restart_no_false_reconciliation_required",
                 run_result.reconciliation_required,
                 "THE CORE ACCEPTANCE CRITERION: an empty inventory must NOT raise a false "+
                 "reconciliation-required flag.");
   assert.IsFalse("clean_restart_no_capital_safety_veto",run_result.capital_safety_veto,
                 "An empty, clean inventory must not trigger the capital-safety veto.");
   assert.IsTrue("clean_restart_operational",run_result.operational,
                "A clean restart with nothing to reconcile must leave the engine fully operational.");
   assert.IsTrue("clean_restart_result_is_completed_not_reconciliation_or_vetoed",
                run_result.result==FTS_RECOVERY_RUN_RESULT_COMPLETED,
                "The run classification must be plain COMPLETED, not RECONCILIATION_REQUIRED or VETOED.");

   assert.AreEqualInt("clean_restart_zero_broker_positions",0,run_result.broker_position_count,"");
   assert.AreEqualInt("clean_restart_zero_expected_positions",0,run_result.expected_position_count,"");
   assert.AreEqualInt("clean_restart_zero_recovery_items",0,run_result.recovery_item_count,"");
   assert.AreEqualInt("clean_restart_zero_decisions",0,run_result.decision_count,"");
   assert.AreEqualInt("clean_restart_zero_reconstruction_plans",0,run_result.reconstruction_plan_count,"");
   assert.AreEqualInt("clean_restart_zero_execution_records",0,run_result.execution_record_count,"");
   assert.AreEqualInt("clean_restart_zero_safety_findings",0,run_result.safety_finding_count,"");

   assert.IsTrue("engine_is_operational_after_clean_restart",engine.IsOperational(),
                "CFTSRecoveryEngine::IsOperational() must be true after a clean, empty restart.");
   assert.IsFalse("engine_capital_safety_veto_false_after_clean_restart",
                 engine.CapitalSafetyVeto(),
                "CFTSRecoveryEngine::CapitalSafetyVeto() must be false after a clean, empty restart.");
   assert.IsFalse("engine_reconciliation_not_required_after_clean_restart",
                 engine.ReconciliationRequired(),
                "CFTSRecoveryEngine::ReconciliationRequired() must be false after a clean, empty restart.");

   SFTSRecoverySnapshot snapshot;
   const bool snapshot_ok=engine.GetSnapshot(snapshot,err);
   assert.IsTrue("clean_restart_snapshot_available",snapshot_ok,
                "A published snapshot must be available after a completed clean-restart run. err="+err);
   if(snapshot_ok)
     {
      assert.IsTrue("clean_restart_snapshot_operational",snapshot.operational,
                   "The published snapshot must report operational=true.");
      assert.IsFalse("clean_restart_snapshot_no_reconciliation_required",
                    snapshot.reconciliation_required,
                    "The published snapshot must not report a false reconciliation requirement.");
      assert.IsFalse("clean_restart_snapshot_no_capital_safety_veto",
                    snapshot.capital_safety_veto,
                    "The published snapshot must not report a capital-safety veto.");
      assert.IsTrue("clean_restart_snapshot_health_healthy",
                   snapshot.health==FTS_RECOVERY_HEALTH_HEALTHY,
                   "The published snapshot's health classification must be HEALTHY.");
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
