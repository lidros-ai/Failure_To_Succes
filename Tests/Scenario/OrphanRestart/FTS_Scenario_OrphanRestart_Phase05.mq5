#property strict
#property script_show_confirm false

// Program 19, Phase 05 -- orphan-restart audit for Recovery/FTS_RecoveryEngine.mqh.
// Acceptance criterion (PGM-19-recovery.md): "Constructed orphan-at-restart scenario is correctly
// resolved."
//
// An "orphan" restart position is a broker position carrying the FTS magic number (so it is NOT a
// foreign/manual position) but with no matching expected/internal record at all -- e.g. the repository's
// own bookkeeping was lost or never written, while the broker-side trade genuinely exists. Recovery
// classifies this as FTS_RECOVERY_ITEM_UNKNOWN_BROKER_POSITION.
//
// Part A proves the default configuration's ACTUAL behavior, which is layered and independently
// fail-closed at two separate points: the Decision Engine (governed by recovery_mode) approves the orphan
// for internal reconstruction with no veto of its own, and that reconstruction genuinely executes
// (internal bookkeeping is repaired) -- but the separate Missing-Position Coordinator inside the Safety
// Coordinator independently re-flags the SAME unknown position under its own config gate
// (fail_on_unknown_fts_position, default true), which OR's into the top-level reconciliation-required/
// capital-safety-veto verdict regardless of the Decision Engine's own approval. The net shipped default is
// therefore: internal state IS auto-repaired, but the top-level run still correctly stays non-operational
// and requires an operator to acknowledge the orphan before trading authority is restored -- a more
// conservative, "trust but verify" outcome than a naive read of the Decision Engine alone would suggest.
//
// Part A2 proves the fully-safe, non-vetoed path is genuinely reachable (not dead code) by additionally
// opting out via fail_on_unknown_fts_position=false, isolating that config flag as the actual source of
// Part A's veto.
//
// Part B proves that in FAIL_CLOSED mode, the identical orphan is correctly refused reconstruction
// entirely (not merely flagged after the fact) and instead vetoed and marked for reconciliation --
// confirming the Decision Engine's own outcome genuinely depends on the configured recovery_mode.
//
// Pure/computational: zero broker calls, deterministic injected data only.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Recovery/FTS_RecoveryEngine.mqh>

void BuildOrphanBrokerPosition(SFTSRecoveryBrokerPosition &position)
  {
   position.Reset();
   position.position_ticket=700001;
   position.identifier=700001;
   position.symbol="EURUSD";
   position.broker_position_type=POSITION_TYPE_BUY;
   position.direction=FTS_POSITION_DIRECTION_BUY;
   position.magic_number=21000001; // matches config default -- FTS-owned, not foreign/manual
   position.volume=0.10;
   position.price_open=1.10000;
   position.price_current=1.10500;
   position.stop_loss=1.09500;
   position.take_profit=1.11000;
   position.profit=50.0;
   position.swap=0.0;
   position.open_time=TimeCurrent()-3600;
   position.update_time=TimeCurrent()-3600;
   position.selected_from_broker=true;
   position.valid=true;
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Scenario_OrphanRestart_Phase05");
   string err="";

   //=====================================================================
   // Part A -- default configuration (RECONCILE_AND_RECONSTRUCT mode,
   // fail_on_unknown_fts_position=true): the orphan's internal state IS
   // reconstructed, but the run still correctly stays non-operational.
   //=====================================================================
   SFTSRecoveryConfig config_default;
   config_default.SetDefaults();
   // recovery_mode defaults to FTS_RECOVERY_MODE_RECONCILE_AND_RECONSTRUCT -- kept deliberately.

   CFTSRecoveryEngine engine_default;
   engine_default.Configure(config_default,err);
   engine_default.Initialize(err);
   engine_default.Start(err);

   SFTSRecoveryBrokerPosition orphan_broker[1];
   BuildOrphanBrokerPosition(orphan_broker[0]);

   SFTSRecoveryExpectedPosition empty_expected[];
   ArrayResize(empty_expected,0);

   SFTSRecoveryRunResult run_default;
   const bool recover_default_ok=
      engine_default.RecoverInjected(orphan_broker,1,empty_expected,0,run_default,err);

   assert.IsTrue("default_mode_run_completes",recover_default_ok,
                "The pipeline must complete for an orphan position. err="+err);
   assert.AreEqualInt("default_mode_one_recovery_item",1,run_default.recovery_item_count,"");
   assert.AreEqualInt("default_mode_mapping_unknown_position_count",
                      1,run_default.mapping_result.unknown_position_count,
                      "The mapping result must classify exactly one unknown FTS-owned broker position.");
   assert.AreEqualInt("default_mode_decision_reconstruction_count",
                      1,run_default.decision_result.reconstruction_count,
                      "The Decision Engine must approve exactly one item for reconstruction.");
   assert.IsFalse("default_mode_decision_no_veto",
                 run_default.decision_result.capital_safety_veto,
                 "Default-mode orphan absorption must not veto at the decision-evaluation level.");
   assert.AreEqualInt("default_mode_one_reconstruction_plan",1,run_default.reconstruction_plan_count,"");
   assert.AreEqualInt("default_mode_one_execution_record",1,run_default.execution_record_count,"");

   // THE CORE FINDING: even though the Decision Engine itself approved reconstruction with no veto
   // (asserted above), the Missing-Position Coordinator's own default (fail_on_unknown_fts_position=true)
   // independently re-flags the same unknown position, so the TOP-LEVEL run correctly stays cautious.
   assert.IsTrue("default_mode_missing_coordinator_flags_unknown_position",
                run_default.safety_result.missing_result.unknown_fts_position_count==1,
                "The Missing-Position Coordinator must independently classify the same unknown position.");
   assert.IsTrue("default_mode_run_reconciliation_required_by_missing_position_gate",
                run_default.reconciliation_required,
                "Layered fail-closed design: fail_on_unknown_fts_position=true (default) must keep the "+
                "top-level run non-clean even though the Decision Engine itself approved reconstruction.");
   assert.IsTrue("default_mode_run_capital_safety_veto_by_missing_position_gate",
                run_default.capital_safety_veto,
                "The capital-safety veto must be asserted by the independent Missing-Position gate.");
   assert.IsFalse("default_mode_run_not_operational",run_default.operational,
                 "The engine must not report itself operational while the unknown-position gate is open.");
   assert.IsTrue("default_mode_result_reconciliation_required",
                run_default.result==FTS_RECOVERY_RUN_RESULT_RECONCILIATION_REQUIRED,
                "The default-config run classification must be RECONCILIATION_REQUIRED.");

   SFTSRecoveryExecutionRecord execution_records_default[];
   int execution_copy_count_default=0;
   engine_default.CopyExecutionRecords(execution_records_default,execution_copy_count_default,err);
   if(execution_copy_count_default==1)
     {
      assert.IsTrue("default_mode_execution_result_reconstructed",
                   execution_records_default[0].result==FTS_RECOVERY_EXECUTION_RECONSTRUCTED,
                   "The orphan's execution record must still show RECONSTRUCTED -- internal bookkeeping "+
                   "IS repaired even while the top-level run stays non-operational.");
      assert.IsTrue("default_mode_execution_successful",
                   execution_records_default[0].successful,
                   "The reconstruction execution record must be marked successful.");
      assert.IsFalse("default_mode_no_broker_mutation_attempted",
                    execution_records_default[0].broker_mutation_attempted,
                    "Even a successful reconstruction must never attempt a broker mutation -- Recovery "+
                    "only ever updates internal bookkeeping to mirror what already exists on the broker.");
     }

   //=====================================================================
   // Part A2 -- default recovery_mode PLUS fail_on_unknown_fts_position=false:
   // proves the fully-safe, operational-and-non-vetoed path is genuinely
   // reachable, isolating that config flag as Part A's actual veto source.
   //=====================================================================
   SFTSRecoveryConfig config_opt_out;
   config_opt_out.SetDefaults();
   config_opt_out.fail_on_unknown_fts_position=false;

   CFTSRecoveryEngine engine_opt_out;
   engine_opt_out.Configure(config_opt_out,err);
   engine_opt_out.Initialize(err);
   engine_opt_out.Start(err);

   SFTSRecoveryBrokerPosition orphan_broker_opt_out[1];
   BuildOrphanBrokerPosition(orphan_broker_opt_out[0]);

   SFTSRecoveryRunResult run_opt_out;
   const bool recover_opt_out_ok=
      engine_opt_out.RecoverInjected(orphan_broker_opt_out,1,empty_expected,0,run_opt_out,err);

   assert.IsTrue("opt_out_run_completes",recover_opt_out_ok,
                "The pipeline must complete. err="+err);
   assert.IsFalse("opt_out_run_no_reconciliation_required",
                 run_opt_out.reconciliation_required,
                 "With fail_on_unknown_fts_position=false, the orphan must NOT raise reconciliation_required.");
   assert.IsFalse("opt_out_run_no_capital_safety_veto",run_opt_out.capital_safety_veto,
                 "With fail_on_unknown_fts_position=false, the orphan must NOT veto.");
   assert.IsTrue("opt_out_run_operational",run_opt_out.operational,
                "With both gates opened, the engine must be fully operational after absorbing the orphan.");
   assert.IsTrue("opt_out_result_completed_with_warning",
                run_opt_out.result==FTS_RECOVERY_RUN_RESULT_COMPLETED_WITH_WARNING,
                "The opt-out run must classify as COMPLETED_WITH_WARNING (a planned action occurred, but "+
                "nothing is blocked).");

   //=====================================================================
   // Part B -- FAIL_CLOSED mode: the identical orphan must be refused
   // reconstruction entirely and instead vetoed.
   //=====================================================================
   SFTSRecoveryConfig config_fail_closed;
   config_fail_closed.SetDefaults();
   config_fail_closed.recovery_mode=FTS_RECOVERY_MODE_FAIL_CLOSED;

   CFTSRecoveryEngine engine_fail_closed;
   engine_fail_closed.Configure(config_fail_closed,err);
   engine_fail_closed.Initialize(err);
   engine_fail_closed.Start(err);

   SFTSRecoveryBrokerPosition orphan_broker_fc[1];
   BuildOrphanBrokerPosition(orphan_broker_fc[0]);

   SFTSRecoveryRunResult run_fail_closed;
   const bool recover_fc_ok=
      engine_fail_closed.RecoverInjected(orphan_broker_fc,1,empty_expected,0,run_fail_closed,err);

   assert.IsTrue("fail_closed_mode_run_completes",recover_fc_ok,
                "The pipeline itself must still complete (a veto is a classified outcome). err="+err);
   assert.AreEqualInt("fail_closed_mode_decision_reconstruction_count_zero",
                      0,run_fail_closed.decision_result.reconstruction_count,
                      "In FAIL_CLOSED mode, the orphan must NOT be approved for reconstruction.");
   assert.IsTrue("fail_closed_mode_decision_veto",
                run_fail_closed.decision_result.capital_safety_veto,
                "In FAIL_CLOSED mode, the Decision Engine must assert the capital-safety veto.");

   assert.IsTrue("fail_closed_mode_run_reconciliation_required",
                run_fail_closed.reconciliation_required,
                "THE CORE ACCEPTANCE CRITERION (FAIL_CLOSED path): the identical orphan must now be "+
                "correctly resolved as requiring reconciliation, not silently reconstructed.");
   assert.IsTrue("fail_closed_mode_run_capital_safety_veto",run_fail_closed.capital_safety_veto,
                "In FAIL_CLOSED mode, the orphan must trigger the capital-safety veto.");
   assert.IsFalse("fail_closed_mode_run_not_operational",run_fail_closed.operational,
                 "In FAIL_CLOSED mode, the engine must not report itself operational with an unresolved "+
                 "orphan.");
   assert.IsTrue("fail_closed_mode_result_reconciliation_required",
                run_fail_closed.result==FTS_RECOVERY_RUN_RESULT_RECONCILIATION_REQUIRED,
                "In FAIL_CLOSED mode, the run's own classification must be RECONCILIATION_REQUIRED.");

   SFTSRecoveryExecutionRecord execution_records_fc[];
   int execution_copy_count_fc=0;
   engine_fail_closed.CopyExecutionRecords(execution_records_fc,execution_copy_count_fc,err);
   if(execution_copy_count_fc==1)
     {
      assert.IsFalse("fail_closed_mode_no_broker_mutation_attempted",
                    execution_records_fc[0].broker_mutation_attempted,
                    "A vetoed orphan must also never attempt a broker mutation.");
      assert.IsTrue("fail_closed_mode_execution_not_successful",
                   !execution_records_fc[0].successful,
                   "The FAIL_CLOSED execution record must not be marked successful.");
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
