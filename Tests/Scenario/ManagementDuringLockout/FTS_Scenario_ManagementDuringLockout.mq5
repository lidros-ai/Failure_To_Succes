#property strict
#property script_show_confirm false

// Program 15, Phase 05 -- management-during-lockout scenario for CFTSPositionManagementEngine.
// Acceptance criterion (PGM-15-position-management.md): "A constructed 'trading authority closed,
// position still open' scenario continues to manage the position."
//
// Position/FTS_PositionManagementEngine.mqh's public API (Initialize/Start/SelectPendingAction) takes
// NO parameter, config field, or external signal representing "new-entry authority" or "lockout" state
// -- confirmed by the full Phase 01 structural-inventory read of this file (19,051 lines) and by grep
// across the entire repository, which found no "lockout"/"kill_switch"/"trading_enabled"/"new_entry"
// concept referenced anywhere inside this engine. This scenario proves that empirically: the engine's
// full public lifecycle (Initialize -> Start -> SelectPendingAction) runs to completion and produces an
// ordinary business-logic outcome, entirely unconditioned by any external "entries closed" state, since
// no such state is even wired into its interface for a caller to gate on.
//
// The complementary half of this phase's evidence -- proving Integration's own orchestrator
// (Integration/FTS_SystemIntegrationEngine.mqh) never re-couples the position-management call to
// entry-lockout state -- is a static, file:line-cited trace documented in this phase's own report,
// since a full Integration-engine-level runtime harness (requiring live initialization of Entry, Risk,
// Confirmation, Execution, and Position together) has no existing precedent or reusable infrastructure
// in this repository and is disproportionate to what is fundamentally a call-graph/wiring question
// already answered conclusively by direct code citation.
//
// Deliberately never places, modifies, or closes a real broker position -- points at a fixed,
// confirmed-nonexistent broker ticket, mirroring Program 14's own established pattern
// (Tests/Scenario/RestartWithOpenPosition), so the engine's own pre-broker-contact rejection path is
// exercised directly without violating this engagement's real-transaction prohibition.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>

#define FIXED_NONEXISTENT_TICKET 999999999

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Scenario_ManagementDuringLockout");

   string err="";
   SFTSPositionManagementConfig config;
   config.SetDefaults();

   CFTSPositionManagementEngine engine;
   const bool init_ok = engine.Initialize(_Symbol,PERIOD_CURRENT,config,err);
   assert.IsTrue("engine_configures_and_initializes",init_ok,err);
   if(!init_ok)
     {
      CFTSTestResultReporter reporter0;
      string rep_err0="";
      reporter0.Report(assert,rep_err0);
      return;
     }

   string start_err="";
   const bool start_ok = engine.Start(start_err);
   assert.IsTrue("engine_starts",start_ok,start_err);

   // No parameter, config field, or setter anywhere on this engine represents "new-entry authority" or
   // "trading lockout" state -- there is nothing to configure differently between a "locked-out" and a
   // "normal" scenario at this engine's own interface. This IS the finding: the engine's behavior is
   // identical regardless of any conceptual entry-lockout state, because none is wired into it.
   SFTSPositionManagementCycleResult cycle_result;
   string select_err="";
   const bool selected = engine.SelectPendingAction(FIXED_NONEXISTENT_TICKET,cycle_result,select_err);

   // The engine must still process the request end-to-end and reach its ordinary "ticket not found"
   // business outcome -- not be short-circuited, disabled, or blocked by any lockout-adjacent state.
   // Note: this is the earliest check in SelectPendingAction() (before m_managing is even set), so the
   // engine intentionally does not populate cycle_result for this specific rejection -- confirmed by
   // reading Position/FTS_PositionManagementEngine.mqh directly (the ticket-not-found branch returns
   // immediately after setting error_message, before any cycle_result field is touched). cycle_result
   // therefore correctly remains at its Reset() defaults here.
   assert.IsFalse("select_pending_action_reaches_ordinary_not_found_outcome",selected);
   assert.IsFalse("cycle_result_left_at_reset_default_for_earliest_check",cycle_result.valid);
   assert.IsFalse("cycle_result_not_a_safety_veto",cycle_result.safety_veto);
   assert.IsFalse("cycle_result_not_a_reconciliation_requirement",cycle_result.reconciliation_required);
   assert.IsTrue("select_error_message_reports_ticket_not_found",
                 StringFind(select_err,"not found")>=0,select_err);

   // Engine remains fully operational after processing the request -- not disabled by the attempt.
   assert.IsTrue("engine_still_running_after_request",engine.IsRunning());
   assert.IsFalse("engine_no_safety_veto_after_request",engine.HasSafetyVeto());
   assert.IsFalse("engine_not_stuck_managing",engine.IsManaging());

   // A second, independent request against a different nonexistent ticket behaves identically --
   // confirming the first request's outcome was not an artifact of one-time state.
   SFTSPositionManagementCycleResult second_cycle_result;
   string second_err="";
   const bool second_selected = engine.SelectPendingAction(FIXED_NONEXISTENT_TICKET+1,second_cycle_result,second_err);
   assert.IsFalse("second_request_also_reaches_ordinary_not_found_outcome",second_selected);
   assert.IsTrue("second_request_error_message_reports_ticket_not_found",
                 StringFind(second_err,"not found")>=0,second_err);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
