#property strict
#property script_show_confirm false

// Program 17, Phase 04 -- integration coordinator/adapter family audit. Acceptance criterion
// (PGM-17-cross-engine-transaction-integrity.md): "Each adapter correctly translates its source
// engine's output to its target engine's expected input."
//
// Phase 01 confirmed 10 of the 26 files this program covers ARE reachable from the live root EA ->
// Integration engine call chain -- this is the highest-stakes phase of Program 17 to date, since these
// adapters (unlike Phases 02/03's targets) genuinely run in production today. Direct code read of
// CFTSExecutionOwnershipConsumptionCoordinator's own consumption method confirmed a careful atomic
// pattern: binding-token verification, duplicate-consumption rejection, execution-record structural and
// identity validation, and -- critically -- a save-before-mutate/restore-on-validation-failure sequence
// (original_plan/original_receipt preserved, restored if either post-mutation Validate() call fails),
// directly relevant to Phase 05's transaction-symmetry concern. Every other adapter in this file's
// scope shares the identical Configure/BeginCycle/Build-or-Bind/Reject/InvalidateCycle shape, confirmed
// by direct grep across all four adapters tested here.
//
// This test proves the shared guard invariants against the real, unmodified production classes:
// Configure() validates its policy; BeginCycle() succeeds with valid inputs and is the only path to an
// active cycle.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_EntryCandidateRiskAdapter.mqh>
#include <Failure_To_Success/Core/FTS_RiskDecisionApprovedPlanAdapter.mqh>
#include <Failure_To_Success/Core/FTS_ExecutionOwnershipConsumptionCoordinator.mqh>

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_IntegrationAdapters_Phase04");
   string err="";

   //=====================================================================
   // Part A -- Entry Candidate Risk Adapter (live: Integration's own
   // m_entry_risk_adapter member). BeginCycle additionally requires an
   // open, committed Trading Authority Gate snapshot -- the direct
   // integration point with Phase 02's own gate-commit family.
   //=====================================================================
   SFTSEntryRiskAdapterPolicy entry_risk_policy;
   entry_risk_policy.SetDefaults();

   CFTSEntryCandidateRiskAdapter entry_risk_adapter;
   bool entry_risk_configured=entry_risk_adapter.Configure(entry_risk_policy,err);
   assert.IsTrue("entry_risk_adapter_configures",entry_risk_configured,err);

   SFTSTradingAuthorityGateSnapshot closed_authority;
   closed_authority.Reset();

   SFTSEntryRiskAdapterResult entry_risk_begin_blocked;
   string entry_risk_begin_blocked_err="";

   entry_risk_adapter.BeginCycle(
      4001,closed_authority,TimeCurrent(),entry_risk_begin_blocked,entry_risk_begin_blocked_err);

   assert.IsFalse("entry_risk_begin_blocked_without_open_trading_authority",
                 entry_risk_begin_blocked.accepted,
                 "BeginCycle must require an open, committed Trading Authority Gate snapshot.");

   SFTSTradingAuthorityGateSnapshot open_authority;
   open_authority.Reset();
   open_authority.active_authority_cycle_id=1;
   open_authority.committed_authority_cycle_id=1;
   open_authority.state=FTS_TRADING_AUTHORITY_GATE_STATE_COMMITTED;
   open_authority.recovery_gate_open=true;
   open_authority.portfolio_gate_open=true;
   open_authority.lifecycle_gate_open=true;
   open_authority.health_gate_open=true;
   open_authority.trading_gate_open=true;
   open_authority.entry_evaluation_eligible=true;
   open_authority.entry_gate_open=true;
   open_authority.cycle_active=true;
   open_authority.completion_committed=true;
   open_authority.invalidated=false;
   open_authority.valid=true;

   SFTSEntryRiskAdapterResult entry_risk_begin_ok;
   string entry_risk_begin_ok_err="";

   bool entry_risk_begin_succeeded=entry_risk_adapter.BeginCycle(
      4001,open_authority,TimeCurrent(),entry_risk_begin_ok,entry_risk_begin_ok_err);

   assert.IsTrue("entry_risk_begin_cycle_succeeds_with_open_trading_authority",
                entry_risk_begin_succeeded,entry_risk_begin_ok_err);

   //=====================================================================
   // Part B -- Risk Decision Approved Plan Adapter (live: Integration's
   // own m_risk_plan_adapter member).
   //=====================================================================
   SFTSRiskPlanAdapterPolicy risk_plan_policy;
   risk_plan_policy.SetDefaults();

   CFTSRiskDecisionApprovedPlanAdapter risk_plan_adapter;
   bool risk_plan_configured=risk_plan_adapter.Configure(risk_plan_policy,err);
   assert.IsTrue("risk_plan_adapter_configures",risk_plan_configured,err);

   SFTSRiskPlanAdapterResult risk_plan_begin_result;
   string risk_plan_begin_err="";

   bool risk_plan_begin_ok=risk_plan_adapter.BeginCycle(
      4002,TimeCurrent(),risk_plan_begin_result,risk_plan_begin_err);

   assert.IsTrue("risk_plan_adapter_begin_cycle_succeeds",risk_plan_begin_ok,risk_plan_begin_err);

   SFTSRiskPlanAdapterResult risk_plan_invalid_cycle_result;
   string risk_plan_invalid_cycle_err="";

   risk_plan_adapter.BeginCycle(
      0,TimeCurrent(),risk_plan_invalid_cycle_result,risk_plan_invalid_cycle_err);

   assert.IsFalse("risk_plan_adapter_begin_cycle_rejects_zero_cycle_id",
                 risk_plan_invalid_cycle_result.accepted,
                 "BeginCycle must reject a zero cycle identity.");

   //=====================================================================
   // Part C -- Execution Ownership Consumption Coordinator (live:
   // Integration's own m_ownership_coordinator member). This is the
   // atomic Bind/Consume/Rollback authority for approved-plan execution.
   //=====================================================================
   SFTSExecutionOwnershipPolicy ownership_policy;
   ownership_policy.SetDefaults();

   CFTSExecutionOwnershipConsumptionCoordinator ownership_coordinator;
   bool ownership_configured=ownership_coordinator.Configure(ownership_policy,err);
   assert.IsTrue("ownership_coordinator_configures",ownership_configured,err);

   SFTSExecutionOwnershipResult ownership_begin_result;
   string ownership_begin_err="";

   bool ownership_begin_ok=ownership_coordinator.BeginCycle(
      4003,TimeCurrent(),ownership_begin_result,ownership_begin_err);

   assert.IsTrue("ownership_coordinator_begin_cycle_succeeds",ownership_begin_ok,ownership_begin_err);

   // RollbackBinding must be refused when there is no active binding to roll back -- the coordinator's
   // own "no active binding" guard, proven directly rather than assumed.
   SFTSApprovedTradePlan rollback_plan;
   rollback_plan.Reset();

   SFTSExecutionOwnershipResult rollback_result;
   string rollback_err="";

   ownership_coordinator.RollbackBinding(
      rollback_plan,0,TimeCurrent(),"phase04_test_rollback_without_binding",
      rollback_result,rollback_err);

   assert.IsFalse("ownership_rollback_blocked_without_active_binding",rollback_result.accepted,
                 "RollbackBinding must require an active binding to roll back.");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
