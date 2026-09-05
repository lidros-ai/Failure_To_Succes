#property strict
#property script_show_confirm false

// Program 14, Phase 06 -- Tests/Scenario/RestartWithOpenPosition/ (roadmap-named expected test file).
//
// Proves that Position-management broker actions (break-even/trailing/modify-SL/modify-TP/
// modify-SL-TP/partial-close/full-close), now routed exclusively through
// CFTSTradeExecutionEngine::ExecuteAuthorizedPositionAction() per Program 14's migration, cannot be
// submitted to the broker twice for the same (managed_position_id, position_action_id) identity --
// the exact scenario a process restart would otherwise risk if Position (or an Integration-level
// coordinator driving it) replayed an already-authorized action after not having observed its own
// prior success.
//
// Deliberate design choice: this test never opens, modifies, or closes a real broker position, and
// never reaches a real OrderCheck()/OrderSend() call. CFTSExecutionDuplicateGuard::
// ContainsPositionAction() is consulted inside ExecuteAuthorizedPositionAction() BEFORE
// CFTSExecutionPositionActionExecutor::Execute() is ever invoked, so the guard's behavior can be
// proven directly by pointing an authorized intent at a broker ticket that does not exist: the first
// attempt is archived into Execution's own history after failing broker-side position validation
// (FTS_EXECUTION_REJECTION_POSITION_NOT_FOUND, raised before any OrderCheck/OrderSend attempt), and a
// second, replayed attempt against the identical (managed_position_id, position_action_id) identity is
// then proven to be rejected by the duplicate guard itself rather than by re-running position
// validation. This isolates and proves exactly the mechanism this phase certifies -- restart-safe,
// one-time consumption of a Position action -- without ever placing, modifying, or closing a live
// trade, matching this engagement's standing prohibition on executing real financial transactions from
// an automated test.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Scenario_RestartWithOpenPosition");
   string err="";

   const ulong magic_number=19040001;

   // Deliberately non-existent broker ticket -- no real position is ever opened,
   // modified, or closed by this test. See file header for rationale.
   const ulong nonexistent_ticket=999999999;

   ResetLastError();
   bool ticket_really_does_not_exist=!PositionSelectByTicket(nonexistent_ticket);
   assert.IsTrue("fixture_ticket_does_not_exist_on_this_account",
                ticket_really_does_not_exist,
                "The fixed test ticket unexpectedly resolved to a real position on this account.");

   //--- Configure, initialize, and start a real Execution engine. No broker order
   //    is placed by doing so.
   SFTSTradeExecutionConfig config;
   config.SetDefaults();
   config.magic_number=magic_number;

   CFTSTradeExecutionEngine engine;
   bool configured=engine.Configure(_Symbol,_Period,config,err);
   assert.IsTrue("engine_configures",configured,err);

   bool initialized=engine.Initialize(err);
   assert.IsTrue("engine_initializes",initialized,err);

   bool started=engine.Start(err);
   assert.IsTrue("engine_starts",started,err);

   const int record_count_before=
      engine.PositionActionRecordCount();

   assert.IsTrue("history_empty_before_first_attempt",
                record_count_before==0,
                StringFormat("record_count=%d",record_count_before));

   //--- Build one authorized stop-loss modification action (managed_position_id/
   //    position_action_id fixed at 501/9001, simulating identifiers Position's own
   //    engine would have assigned before an interrupting restart). The referenced
   //    ticket does not exist, so this attempt is expected to fail broker-side
   //    position validation -- never reaching OrderCheck()/OrderSend() -- but is
   //    still archived into Execution's own history as a completed attempt.
   const double point=SymbolInfoDouble(_Symbol,SYMBOL_POINT);

   SFTSExecutionPositionActionIntent first_intent;
   first_intent.Reset();
   first_intent.intent_id=1;
   first_intent.managed_position_id=501;
   first_intent.position_action_id=9001;
   first_intent.position_ticket=nonexistent_ticket;
   first_intent.symbol=_Symbol;
   first_intent.action_kind=FTS_EXECUTION_POSITION_ACTION_MODIFY;
   first_intent.requested_stop_loss=100*point;
   first_intent.requested_take_profit=0.0;
   first_intent.creation_time=TimeCurrent();
   first_intent.expiration_time=0;
   first_intent.reduces_exposure=false;
   first_intent.improves_protection=true;
   first_intent.executable=true;
   first_intent.valid=true;

   SFTSExecutionPositionActionAuthorization first_auth;
   first_auth.Reset();
   first_auth.binding_token=1;
   first_auth.ownership_cycle_id=1;
   first_auth.managed_position_id=501;
   first_auth.position_action_id=9001;
   first_auth.binding_time=TimeCurrent();
   first_auth.bound=true;
   first_auth.consumed=false;
   first_auth.rolled_back=false;
   first_auth.valid=true;

   SFTSExecutionPositionActionRecord first_record;
   first_record.Reset();
   string first_error="";

   bool first_executed=engine.ExecuteAuthorizedPositionAction(
      first_intent,first_auth,first_record,first_error);

   assert.IsFalse("first_attempt_fails_position_not_found",first_executed,
                 StringFormat("expected rejection for a nonexistent ticket, got success (err=%s)",
                              first_error));

   assert.IsFalse("first_attempt_never_reached_order_check",
                 first_record.check_result.checked,
                 "OrderCheck() was invoked for a nonexistent broker position -- validation ordering regression.");

   const int record_count_after_first=
      engine.PositionActionRecordCount();

   assert.IsTrue("history_has_exactly_one_record_after_first_attempt",
                record_count_after_first==1,
                StringFormat("record_count=%d",record_count_after_first));

   //--- Simulate a restart: replay the SAME managed_position_id/position_action_id
   //    with a freshly-built intent and a freshly-bound authorization, exactly as an
   //    Integration coordinator that lost track of the first attempt's own outcome
   //    would do.
   SFTSExecutionPositionActionIntent replay_intent=first_intent;
   replay_intent.intent_id=2;
   replay_intent.creation_time=TimeCurrent();

   SFTSExecutionPositionActionAuthorization replay_auth;
   replay_auth.Reset();
   replay_auth.binding_token=2;
   replay_auth.ownership_cycle_id=2;
   replay_auth.managed_position_id=501;
   replay_auth.position_action_id=9001;
   replay_auth.binding_time=TimeCurrent();
   replay_auth.bound=true;
   replay_auth.consumed=false;
   replay_auth.rolled_back=false;
   replay_auth.valid=true;

   SFTSExecutionPositionActionRecord replay_record;
   replay_record.Reset();
   string replay_error="";

   bool replay_executed=engine.ExecuteAuthorizedPositionAction(
      replay_intent,replay_auth,replay_record,replay_error);

   assert.IsFalse("replayed_action_is_rejected",replay_executed,
                 StringFormat("expected rejection, got success (err=%s)",replay_error));

   assert.IsTrue("replayed_action_rejected_by_duplicate_guard_specifically",
                StringFind(replay_error,"already present")>=0,
                StringFormat("expected a duplicate-guard message, got: %s",replay_error));

   const int record_count_after_replay=
      engine.PositionActionRecordCount();

   assert.IsTrue("history_still_has_exactly_one_record_after_replay",
                record_count_after_replay==1,
                StringFormat("record_count=%d (duplicate was archived a second time)",record_count_after_replay));

   //--- A different position_action_id for the same managed position is NOT a
   //    duplicate and must still be independently evaluated (still rejected here,
   //    since the ticket remains nonexistent, but rejected for the ORIGINAL
   //    position-not-found reason, proving the guard is scoped to the exact
   //    (managed_position_id, position_action_id) pair and does not over-block).
   SFTSExecutionPositionActionIntent distinct_intent=first_intent;
   distinct_intent.intent_id=3;
   distinct_intent.position_action_id=9002;
   distinct_intent.creation_time=TimeCurrent();

   SFTSExecutionPositionActionAuthorization distinct_auth;
   distinct_auth.Reset();
   distinct_auth.binding_token=3;
   distinct_auth.ownership_cycle_id=3;
   distinct_auth.managed_position_id=501;
   distinct_auth.position_action_id=9002;
   distinct_auth.binding_time=TimeCurrent();
   distinct_auth.bound=true;
   distinct_auth.consumed=false;
   distinct_auth.rolled_back=false;
   distinct_auth.valid=true;

   SFTSExecutionPositionActionRecord distinct_record;
   distinct_record.Reset();
   string distinct_error="";

   bool distinct_executed=engine.ExecuteAuthorizedPositionAction(
      distinct_intent,distinct_auth,distinct_record,distinct_error);

   assert.IsFalse("distinct_action_id_not_blocked_by_duplicate_guard",distinct_executed,
                 StringFormat("err=%s",distinct_error));

   assert.IsTrue("distinct_action_id_rejected_for_position_not_found_not_duplicate",
                StringFind(distinct_error,"already present")<0,
                StringFormat("expected a position-not-found rejection, got a duplicate-guard rejection: %s",
                             distinct_error));

   const int record_count_after_distinct=
      engine.PositionActionRecordCount();

   assert.IsTrue("history_has_exactly_two_records_after_distinct_action_id",
                record_count_after_distinct==2,
                StringFormat("record_count=%d",record_count_after_distinct));

   engine.Stop(err);
   engine.Shutdown(err);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
