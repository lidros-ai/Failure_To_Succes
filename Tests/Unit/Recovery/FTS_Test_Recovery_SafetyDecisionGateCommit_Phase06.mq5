#property strict
#property script_show_confirm false

// Program 19, Phase 06 -- safety-decision audit for CFTSRecoveryGateCommitCoordinator and
// CFTSRecoveryReconciliationCoordinator (Core/FTS_RecoveryGateCommitCoordinator.mqh,
// Core/FTS_RecoveryReconciliationCoordinator.mqh). Acceptance criterion (PGM-19-recovery.md): "Constructed
// unresolvable-mismatch scenario closes new-entry authority but continues managing the open position."
//
// Per the user's explicit decision on this phase's scope question: Phase 01 (Discovery Item R1) found that
// Recovery's own gate authority (this file's target) never itself opens/closes any per-domain trading gate
// -- it emits only two coarse aggregate signals (recovery_gate_open, downstream_evaluation_eligible).
// Program 17's own Phase 02 already certified the sibling per-domain gate-commit coordinators
// (Portfolio/Lifecycle/RuntimeHealth/TradingAuthority) that consume those signals to realize the
// fine-grained new-trading-vs-position-management split -- and that report itself confirms
// CFTSRecoveryGateCommitCoordinator sits at the ROOT of that certified chain (Portfolio's own gate cannot
// even begin a cycle without a committed, open Recovery snapshot first). This phase therefore verifies
// Recovery's OWN half of the safety-decision contract directly and by real execution: the Reconciliation
// Coordinator and the Gate Commit Coordinator -- both fully within Program 19's own file scope, and never
// yet directly, independently exercised by real execution in this program (Phases 02-05 exercised the main
// CFTSRecoveryEngine facade only) -- correctly and reliably block the aggregate gate for an unresolvable
// mismatch, and correctly open it for a clean cycle. Per Program 17's own certification of the downstream
// consumer chain, this is sufficient to certify Recovery's own contribution to the documented
// capital-preservation contract.
//
// Pure/computational: zero broker calls, deterministic injected data only.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_RecoveryGateCommitCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_RecoveryReconciliationCoordinator.mqh>

void BuildBrokerSnapshot(SFTSRestartBrokerPositionSnapshot &broker)
  {
   broker.Reset();
   broker.position_ticket=800001;
   broker.identifier=800001;
   broker.opening_order_ticket=800001;
   broker.opening_deal_ticket=800001;
   broker.symbol="EURUSD";
   broker.direction=FTS_APPROVED_DIRECTION_BUY;
   broker.volume=0.10;
   broker.entry_price=1.10000;
   broker.stop_loss=1.09500;
   broker.take_profit=1.11000;
   broker.magic_number=21000001;
   broker.open_time=TimeCurrent()-3600;
   broker.snapshot_time=TimeCurrent();
   broker.position_exists=true;
   broker.strategy_ownership_confirmed=true;
   broker.symbol_trade_state_current=true;
   broker.synchronized=true;
   broker.valid=true;
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Recovery_SafetyDecisionGateCommit_Phase06");
   string err="";

   //=====================================================================
   // Part A -- clean cycle (zero persisted records, zero broker
   // positions): the Reconciliation Coordinator must classify it
   // ELIGIBLE_TO_OPEN, and the Gate Commit Coordinator must open the
   // Recovery Gate from that evidence.
   //=====================================================================
   SFTSRecoveryCoordinatorPolicy recon_policy_a;
   recon_policy_a.Reset();
   recon_policy_a.item_reconciliation_policy.price_tolerance=0.00001;
   recon_policy_a.item_reconciliation_policy.volume_tolerance=0.00000001;
   recon_policy_a.item_reconciliation_policy.valid=true;
   recon_policy_a.valid=true;

   CFTSRecoveryReconciliationCoordinator coordinator_a;
   assert.IsTrue("clean_recon_configures",coordinator_a.Configure(recon_policy_a,err),
                "Reconciliation Coordinator must accept a valid policy. err="+err);

   const ulong cycle_id_a=1001;
   const datetime cycle_start_a=TimeCurrent()-60;

   assert.IsTrue("clean_recon_begins_cycle",coordinator_a.BeginCycle(cycle_id_a,cycle_start_a,err),
                "BeginCycle must succeed. err="+err);
   assert.IsTrue("clean_recon_builds_matches",coordinator_a.BuildMatches(err),
                "BuildMatches must succeed with zero records/brokers. err="+err);

   const datetime eval_time_a=TimeCurrent();
   assert.IsTrue("clean_recon_reconciles",coordinator_a.ReconcileMatches(eval_time_a,err),
                "ReconcileMatches must succeed. err="+err);

   SFTSRecoveryCoordinatorResult result_a;
   result_a.Reset();
   const datetime completion_time_a=TimeCurrent();
   assert.IsTrue("clean_recon_finalizes",coordinator_a.FinalizeCycle(completion_time_a,result_a,err),
                "FinalizeCycle must succeed for a clean, empty cycle. err="+err);

   assert.IsTrue("clean_recon_state_completed",
                result_a.state==FTS_RECOVERY_COORDINATOR_STATE_COMPLETED,"");
   assert.IsTrue("clean_recon_gate_decision_eligible",
                result_a.gate_decision==FTS_RECOVERY_GATE_DECISION_ELIGIBLE_TO_OPEN,"");
   assert.IsTrue("clean_recon_can_open_gate",result_a.CanOpenRecoveryGate(),
                "A clean, empty reconciliation cycle must be eligible to open the Recovery Gate.");

   SFTSRecoveryGateCommitPolicy gate_policy_a;
   gate_policy_a.SetDefaults();

   CFTSRecoveryGateCommitCoordinator gate_a;
   assert.IsTrue("clean_gate_configures",gate_a.Configure(gate_policy_a,err),
                "Gate Commit Coordinator must accept a valid policy. err="+err);

   SFTSRecoveryGateCommitResult begin_result_a;
   assert.IsTrue("clean_gate_begins_cycle",
                gate_a.BeginRecoveryCycle(cycle_id_a,cycle_start_a,begin_result_a,err),
                "BeginRecoveryCycle must succeed. err="+err);
   assert.IsFalse("clean_gate_closed_before_commit",gate_a.RecoveryGateOpen(),
                 "The gate must remain closed between cycle-start and commit.");

   SFTSRecoveryGateCommitResult commit_result_a;
   assert.IsTrue("clean_gate_commits",
                gate_a.CommitRecoveryCompletion(result_a,completion_time_a,commit_result_a,err),
                "CommitRecoveryCompletion must succeed for eligible evidence. err="+err);

   assert.IsTrue("clean_gate_open_after_commit",gate_a.RecoveryGateOpen(),
                "THE CORE ACCEPTANCE CRITERION (clean side): a clean cycle must open the Recovery Gate.");
   assert.IsTrue("clean_gate_downstream_eligible",gate_a.DownstreamEvaluationEligible(),
                "A committed clean cycle must make downstream evaluation eligible.");
   assert.IsTrue("clean_gate_is_committed",gate_a.IsCommitted(),"");

   SFTSRecoveryGateSnapshot snapshot_a;
   assert.IsTrue("clean_gate_snapshot_available",
                gate_a.Snapshot(completion_time_a,snapshot_a,err),
                "A snapshot must be available after commit. err="+err);
   assert.IsTrue("clean_gate_snapshot_trading_authority_disabled",
                snapshot_a.TradingAuthorityDisabled(),
                "Even after a clean commit, Recovery's own gate must never itself assert any per-domain "+
                "trading-authority flag -- that authority is realized exclusively by the sibling "+
                "per-domain gate-commit coordinators certified under Program 17.");

   //=====================================================================
   // Part B -- unresolvable mismatch: one broker position exists with NO
   // matching persisted record at all (BROKER_WITHOUT_PERSISTENCE, flagged
   // for manual review). The Reconciliation Coordinator must classify this
   // as ineligible, and the Gate Commit Coordinator must refuse to open
   // the Recovery Gate from that evidence.
   //=====================================================================
   SFTSRecoveryCoordinatorPolicy recon_policy_b;
   recon_policy_b.Reset();
   recon_policy_b.item_reconciliation_policy.price_tolerance=0.00001;
   recon_policy_b.item_reconciliation_policy.volume_tolerance=0.00000001;
   recon_policy_b.item_reconciliation_policy.valid=true;
   recon_policy_b.valid=true;

   CFTSRecoveryReconciliationCoordinator coordinator_b;
   coordinator_b.Configure(recon_policy_b,err);

   const ulong cycle_id_b=1002;
   const datetime cycle_start_b=TimeCurrent()-60;

   assert.IsTrue("mismatch_recon_begins_cycle",coordinator_b.BeginCycle(cycle_id_b,cycle_start_b,err),
                "BeginCycle must succeed. err="+err);

   SFTSRestartBrokerPositionSnapshot orphan_broker;
   BuildBrokerSnapshot(orphan_broker);

   assert.IsTrue("mismatch_recon_adds_broker",coordinator_b.AddBrokerPosition(orphan_broker,err),
                "AddBrokerPosition must succeed for a valid snapshot. err="+err);
   assert.IsTrue("mismatch_recon_builds_matches",coordinator_b.BuildMatches(err),
                "BuildMatches must succeed (an unmatched broker position is a classified, not a failed, "+
                "outcome). err="+err);

   const datetime eval_time_b=TimeCurrent();
   assert.IsTrue("mismatch_recon_reconciles",coordinator_b.ReconcileMatches(eval_time_b,err),
                "ReconcileMatches must succeed. err="+err);

   SFTSRecoveryCoordinatorResult result_b;
   result_b.Reset();
   const datetime completion_time_b=TimeCurrent();
   coordinator_b.FinalizeCycle(completion_time_b,result_b,err);

   assert.AreEqualInt("mismatch_recon_unmatched_broker_count",1,result_b.unmatched_broker_count,
                      "The broker position with no persisted record must count as unmatched.");
   assert.AreEqualInt("mismatch_recon_manual_review_count",1,result_b.manual_review_count,
                      "An unmatched broker position must be flagged for manual review.");
   assert.IsTrue("mismatch_recon_state_failed",
                result_b.state==FTS_RECOVERY_COORDINATOR_STATE_FAILED,"");
   assert.IsTrue("mismatch_recon_gate_decision_keep_closed",
                result_b.gate_decision==FTS_RECOVERY_GATE_DECISION_KEEP_CLOSED,"");
   assert.IsFalse("mismatch_recon_cannot_open_gate",result_b.CanOpenRecoveryGate(),
                 "An unresolvable mismatch must NOT be eligible to open the Recovery Gate.");

   SFTSRecoveryGateCommitPolicy gate_policy_b;
   gate_policy_b.SetDefaults();

   CFTSRecoveryGateCommitCoordinator gate_b;
   gate_b.Configure(gate_policy_b,err);

   SFTSRecoveryGateCommitResult begin_result_b;
   gate_b.BeginRecoveryCycle(cycle_id_b,cycle_start_b,begin_result_b,err);

   // Per Program 17's own established finding on this exact coordinator family: the raw bool return
   // signals only "the coordinator processed the request and populated the result struct without an
   // internal error," not "the request was accepted" -- the actual accept/reject verdict lives in
   // result.accepted / result.committed.
   SFTSRecoveryGateCommitResult commit_result_b;
   gate_b.CommitRecoveryCompletion(result_b,completion_time_b,commit_result_b,err);

   assert.IsFalse("mismatch_gate_commit_not_accepted",commit_result_b.accepted,
                 "THE CORE ACCEPTANCE CRITERION (mismatch side): the commit result must not be accepted "+
                 "for ineligible evidence.");
   assert.IsFalse("mismatch_gate_commit_not_committed",commit_result_b.committed,
                 "The commit result must not be committed for ineligible evidence.");
   // ValidateRecoveryResultForCommit() checks require_completed_state (state==COMPLETED) before
   // require_gate_eligibility (CanOpenRecoveryGate()) -- result_b.state is FAILED (not COMPLETED, since
   // the reconciliation itself found an unmatched broker position), so the earlier check fires first.
   assert.IsTrue("mismatch_gate_commit_issue_recovery_not_completed",
                commit_result_b.issue==FTS_RECOVERY_GATE_COMMIT_ISSUE_RECOVERY_NOT_COMPLETED,
                "The refusal's own issue classification must be RECOVERY_NOT_COMPLETED (checked before "+
                "gate eligibility, since the reconciliation cycle itself did not reach COMPLETED state).");
   assert.IsFalse("mismatch_gate_stays_closed",gate_b.RecoveryGateOpen(),
                 "The Recovery Gate must remain closed after a refused commit.");
   assert.IsFalse("mismatch_gate_downstream_not_eligible",gate_b.DownstreamEvaluationEligible(),
                 "Downstream evaluation must not become eligible from refused evidence.");
   assert.IsFalse("mismatch_gate_not_committed",gate_b.IsCommitted(),"");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
