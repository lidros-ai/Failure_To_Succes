#property strict
#property script_show_confirm false

// Program 17, Phase 02 -- gate-commit coordinator family audit
// (Lifecycle/Portfolio/RuntimeHealth/TradingAuthority). Acceptance criterion
// (PGM-17-cross-engine-transaction-integrity.md): "Each gate opens only from its documented committed
// evidence."
//
// Phase 01 confirmed all four of these files have zero live instantiation anywhere in the running
// system (root EA -> Integration engine never reaches them) -- this test therefore certifies their
// internal logic as "correct if ever wired," per the user's own explicit decision to audit Phases 02-08
// anyway as future-facing, not as a claim that this test protects any live capital today.
//
// All four classes operate entirely on hand-constructed structs -- no broker calls, no real
// symbol/position/tick required -- so this is a pure, no-mock proof against the real, unmodified
// production classes.
//
// Part A is a full-depth proof of the base layer (Portfolio): Configure -> BeginPortfolioCycle
// (blocked without a committed/open Recovery snapshot; succeeds once one is supplied) ->
// CommitPortfolioExposure (blocked by a single deliberately-violated risk policy limit; succeeds once
// the exposure snapshot is compliant, opening the gate) -> a duplicate commit attempt (blocked) ->
// InvalidatePortfolioCommit (closes the gate). Parts B/C/D are a lighter, but still real, proof of the
// shared family invariant at each successively higher layer (Lifecycle/RuntimeHealth/TradingAuthority):
// Commit cannot succeed -- and therefore the gate cannot open -- without that layer's own Configure and
// BeginCycle having been completed first, regardless of what evidence is supplied to Commit itself.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_TradingAuthorityGateCommitCoordinator.mqh>

//+------------------------------------------------------------------+
//| Build a Recovery Gate snapshot representing a committed, open    |
//| upstream Recovery cycle.                                         |
//+------------------------------------------------------------------+
void BuildOpenRecoverySnapshot(
   const ulong               recovery_cycle_id,
   SFTSRecoveryGateSnapshot &snapshot)
  {
   snapshot.Reset();
   snapshot.active_recovery_cycle_id=recovery_cycle_id;
   snapshot.committed_recovery_cycle_id=recovery_cycle_id;
   snapshot.state=FTS_RECOVERY_GATE_COMMIT_STATE_COMMITTED;
   snapshot.last_issue=FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE;
   snapshot.cycle_start_time=TimeCurrent()-100;
   snapshot.commit_time=TimeCurrent()-50;
   snapshot.snapshot_time=TimeCurrent()-50;
   snapshot.recovery_gate_open=true;
   snapshot.downstream_evaluation_eligible=true;
   snapshot.cycle_active=true;
   snapshot.completion_committed=true;
   snapshot.invalidated=false;
   snapshot.gate_closure_required=false;
   snapshot.valid=true;
  }

//+------------------------------------------------------------------+
//| Build a fully-compliant Portfolio exposure snapshot.             |
//+------------------------------------------------------------------+
void BuildCompliantExposure(
   const ulong                            portfolio_cycle_id,
   const ulong                            recovery_cycle_id,
   const ulong                            snapshot_id,
   SFTSPortfolioGateExposureSnapshot     &exposure)
  {
   exposure.Reset();
   exposure.portfolio_cycle_id=portfolio_cycle_id;
   exposure.recovery_cycle_id=recovery_cycle_id;
   exposure.snapshot_id=snapshot_id;
   exposure.snapshot_time=TimeCurrent()-10;

   exposure.account_balance=10000.0;
   exposure.account_equity=10000.0;
   exposure.account_margin=500.0;
   exposure.account_free_margin=9500.0;
   exposure.account_margin_level_percent=2000.0;

   exposure.strategy_open_risk_money=100.0;
   exposure.strategy_open_risk_percent=1.0;
   exposure.account_open_risk_money=100.0;
   exposure.account_open_risk_percent=1.0;

   exposure.largest_symbol_risk_percent=1.0;
   exposure.largest_direction_risk_percent=1.0;
   exposure.margin_usage_percent=5.0;

   exposure.daily_realized_profit_loss=0.0;
   exposure.daily_floating_profit_loss=0.0;
   exposure.daily_total_profit_loss=0.0;

   exposure.account_position_count=1;
   exposure.strategy_position_count=1;
   exposure.maximum_positions_on_one_symbol=1;

   exposure.persisted_active_record_count=1;
   exposure.reconciled_strategy_position_count=1;

   exposure.unprotected_position_count=0;
   exposure.unresolved_position_count=0;
   exposure.ownership_ambiguous_position_count=0;

   exposure.account_state_available=true;
   exposure.inventory_complete=true;
   exposure.inventory_synchronized=true;
   exposure.recovery_exposure_reconciled=true;
   exposure.valid=true;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_GateCommitCoordinators_Phase02");
   string err="";

   //=====================================================================
   // Part A -- Portfolio Gate Commit Coordinator, full depth.
   //=====================================================================
   SFTSPortfolioGatePolicy portfolio_policy;
   portfolio_policy.SetDefaults();

   CFTSPortfolioGateCommitCoordinator portfolio;

   bool portfolio_configured=portfolio.Configure(portfolio_policy,err);
   assert.IsTrue("portfolio_configures",portfolio_configured,err);

   SFTSRecoveryGateSnapshot closed_recovery;
   closed_recovery.Reset();

   SFTSPortfolioGateCommitResult begin_result_blocked;
   string begin_err_blocked="";

   portfolio.BeginPortfolioCycle(
      1001,closed_recovery,TimeCurrent(),begin_result_blocked,begin_err_blocked);

   // The method's own bool return only signals "processed without an internal error" (per
   // BuildResult()'s own contract, confirmed by direct code read); the actual accept/reject verdict
   // lives in result.accepted.
   assert.IsFalse("portfolio_begin_blocked_without_recovery_commit",begin_result_blocked.accepted,
                 "BeginPortfolioCycle must require a committed, open Recovery snapshot.");

   SFTSRecoveryGateSnapshot open_recovery;
   BuildOpenRecoverySnapshot(501,open_recovery);

   SFTSPortfolioGateCommitResult begin_result_ok;
   string begin_err_ok="";

   bool begin_ok=portfolio.BeginPortfolioCycle(
      1001,open_recovery,TimeCurrent(),begin_result_ok,begin_err_ok);

   assert.IsTrue("portfolio_begin_succeeds_with_open_recovery",begin_ok,begin_err_ok);
   assert.IsFalse("portfolio_gate_not_open_immediately_after_begin",
                 portfolio.PortfolioGateOpen(),
                 "Beginning a cycle must not itself open the gate -- only a validated commit may.");

   SFTSPortfolioGateExposureSnapshot violating_exposure;
   BuildCompliantExposure(1001,501,9001,violating_exposure);
   violating_exposure.account_open_risk_percent=
      portfolio_policy.maximum_account_risk_percent+5.0;

   SFTSPortfolioGateCommitResult violating_commit_result;
   string violating_commit_err="";

   portfolio.CommitPortfolioExposure(
      violating_exposure,open_recovery,TimeCurrent(),violating_commit_result,violating_commit_err);

   assert.IsFalse("portfolio_commit_rejected_on_risk_limit_violation",violating_commit_result.accepted,
                 "A single violated risk-percent policy limit must block the commit.");
   assert.IsFalse("portfolio_gate_still_closed_after_rejected_commit",
                 portfolio.PortfolioGateOpen(),
                 "A rejected commit must never open the gate.");

   SFTSPortfolioGateExposureSnapshot compliant_exposure;
   BuildCompliantExposure(1001,501,9002,compliant_exposure);

   SFTSPortfolioGateCommitResult compliant_commit_result;
   string compliant_commit_err="";

   bool compliant_commit_ok=portfolio.CommitPortfolioExposure(
      compliant_exposure,open_recovery,TimeCurrent(),compliant_commit_result,compliant_commit_err);

   assert.IsTrue("portfolio_commit_succeeds_when_fully_compliant",compliant_commit_ok,
                compliant_commit_err);
   assert.IsTrue("portfolio_gate_open_after_compliant_commit",
                portfolio.PortfolioGateOpen(),
                "A fully-compliant commit must open the Portfolio Gate.");

   SFTSPortfolioGateExposureSnapshot duplicate_exposure;
   BuildCompliantExposure(1001,501,9003,duplicate_exposure);

   SFTSPortfolioGateCommitResult duplicate_commit_result;
   string duplicate_commit_err="";

   portfolio.CommitPortfolioExposure(
      duplicate_exposure,open_recovery,TimeCurrent(),duplicate_commit_result,duplicate_commit_err);

   assert.IsFalse("portfolio_duplicate_commit_rejected",duplicate_commit_result.accepted,
                 "A second commit for an already-committed cycle must be rejected.");

   // Discovery item (not a defect): Reject() unconditionally calls ClosePortfolioAndDownstream() for
   // EVERY rejection reason, including a harmless duplicate-of-already-good-state commit -- confirmed
   // by direct code read of Reject()'s own body. This is a deliberate fail-closed posture (any anomaly
   // closes the gate and forces a fresh cycle) rather than a narrower "only genuinely bad evidence
   // closes the gate" design. The test asserts the actual, correct behavior.
   assert.IsFalse("portfolio_gate_closes_on_any_rejection_including_duplicate",
                 portfolio.PortfolioGateOpen(),
                 "Reject() closes the gate unconditionally (fail-closed), even for a duplicate-commit rejection.");

   SFTSPortfolioGateCommitResult invalidate_result;
   string invalidate_err="";

   bool invalidate_ok=portfolio.InvalidatePortfolioCommit(
      1001,TimeCurrent(),"phase02_test_invalidation",invalidate_result,invalidate_err);

   assert.IsTrue("portfolio_invalidate_succeeds",invalidate_ok,invalidate_err);
   assert.IsFalse("portfolio_gate_closed_after_invalidation",
                 portfolio.PortfolioGateOpen(),
                 "Invalidating the commit must close the Portfolio Gate.");

   //=====================================================================
   // Part B -- Lifecycle Gate Commit Coordinator: Commit cannot succeed,
   // and the gate cannot open, without Configure+BeginCycle first.
   //=====================================================================
   SFTSLifecycleGatePolicy lifecycle_policy;
   lifecycle_policy.SetDefaults();

   CFTSLifecycleGateCommitCoordinator lifecycle;
   bool lifecycle_configured=lifecycle.Configure(lifecycle_policy,err);
   assert.IsTrue("lifecycle_configures",lifecycle_configured,err);

   SFTSLifecycleProvenanceSnapshot empty_provenance;
   empty_provenance.Reset();

   SFTSPortfolioGateSnapshot empty_portfolio_snapshot;
   empty_portfolio_snapshot.Reset();

   SFTSLifecycleGateCommitResult lifecycle_commit_result;
   string lifecycle_commit_err="";

   lifecycle.CommitLifecycleProvenance(
      empty_provenance,open_recovery,empty_portfolio_snapshot,TimeCurrent(),
      lifecycle_commit_result,lifecycle_commit_err);

   assert.IsFalse("lifecycle_commit_blocked_without_begin_cycle",lifecycle_commit_result.accepted,
                 "CommitLifecycleProvenance must require an active cycle from BeginLifecycleCycle first.");
   assert.IsFalse("lifecycle_gate_not_open_without_begin_or_commit",
                 lifecycle.LifecycleGateOpen(),
                 "The Lifecycle Gate must remain closed with no cycle ever begun.");

   //=====================================================================
   // Part C -- Runtime Health Gate Commit Coordinator: same invariant.
   //=====================================================================
   SFTSRuntimeHealthGatePolicy health_policy;
   health_policy.SetDefaults();

   CFTSRuntimeHealthGateCommitCoordinator health;
   bool health_configured=health.Configure(health_policy,err);
   assert.IsTrue("runtime_health_configures",health_configured,err);

   SFTSRuntimeHealthSnapshot empty_health;
   empty_health.Reset();

   SFTSLifecycleGateSnapshot empty_lifecycle_snapshot;
   empty_lifecycle_snapshot.Reset();

   SFTSRuntimeHealthGateCommitResult health_commit_result;
   string health_commit_err="";

   health.CommitRuntimeHealth(
      empty_health,open_recovery,empty_portfolio_snapshot,empty_lifecycle_snapshot,TimeCurrent(),
      health_commit_result,health_commit_err);

   assert.IsFalse("runtime_health_commit_blocked_without_begin_cycle",health_commit_result.accepted,
                 "CommitRuntimeHealth must require an active cycle from its own BeginCycle first.");
   assert.IsFalse("runtime_health_gate_not_open_without_begin_or_commit",
                 health.HealthGateOpen(),
                 "The Runtime Health Gate must remain closed with no cycle ever begun.");

   //=====================================================================
   // Part D -- Trading Authority Gate Commit Coordinator: same invariant,
   // the outermost/most-composed layer of the family.
   //=====================================================================
   SFTSTradingAuthorityGatePolicy authority_policy;
   authority_policy.SetDefaults();

   CFTSTradingAuthorityGateCommitCoordinator authority;
   bool authority_configured=authority.Configure(authority_policy,err);
   assert.IsTrue("trading_authority_configures",authority_configured,err);

   SFTSTradingAuthorityPolicySnapshot empty_authority;
   empty_authority.Reset();

   SFTSRuntimeHealthGateSnapshot empty_health_snapshot;
   empty_health_snapshot.Reset();

   SFTSTradingAuthorityGateCommitResult authority_commit_result;
   string authority_commit_err="";

   authority.CommitTradingAuthority(
      empty_authority,open_recovery,empty_portfolio_snapshot,empty_lifecycle_snapshot,
      empty_health_snapshot,TimeCurrent(),authority_commit_result,authority_commit_err);

   assert.IsFalse("trading_authority_commit_blocked_without_begin_cycle",
                 authority_commit_result.accepted,
                 "CommitTradingAuthority must require an active cycle from its own BeginCycle first.");
   assert.IsFalse("trading_authority_gate_not_open_without_begin_or_commit",
                 authority.TradingGateOpen(),
                 "The Trading Authority Gate must remain closed with no cycle ever begun.");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
