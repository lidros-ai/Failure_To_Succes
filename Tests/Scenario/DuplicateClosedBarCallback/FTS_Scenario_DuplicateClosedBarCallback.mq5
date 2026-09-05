#property strict
#property script_show_confirm false

// Program 16, Phase 03 -- monotonicity/idempotency audit for
// Lifecycle/FTS_TradeLifecycleEngine.mqh. Acceptance criterion (PGM-16-trade-lifecycle.md): "A
// duplicated closed-bar callback does not double-apply a transition."
//
// CFTSTradeLifecycleTransitionCoordinator (Part 3) operates entirely on hand-constructed
// SFTSManagedPosition/SFTSTradeLifecycleTransitionRequest structs -- no broker calls, no real
// symbol/position/tick required -- so this scenario is built as a pure, no-mock proof against the real
// production coordinator class, exercising both of its public transition entry points:
//
//   RegisterManagedPosition()/SynchronizeManagedPosition() -- the position-state-driven path an
//   Integration-level closed-bar callback would actually use (re-derive the lifecycle state from the
//   latest managed-position snapshot every bar).
//
//   TransitionExplicitly() -- the broker-transaction-driven path used by
//   CFTSTradeLifecycleTransactionSynchronizer for authoritative closes (Phase 02's territory), which
//   this phase probes independently since it is the second of Phase 01's five documented monotonicity
//   layers.
//
// A "duplicated closed-bar callback" is modeled two ways, matching each entry point's own realistic
// failure mode: (a) SynchronizeManagedPosition() called twice with an unchanged managed-position
// snapshot (the callback fires twice for the same bar close, observing identical broker state both
// times); (b) TransitionExplicitly() called twice with the identical pre-transition request (the
// callback captured lifecycle state once, then replayed the same request a second time without having
// observed its own first call's effect on the canonical registry).

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh>

#define TEST_SYMBOL "TESTSYM"

//+------------------------------------------------------------------+
//| Build a minimally-valid, self-consistent SFTSManagedPosition.    |
//+------------------------------------------------------------------+
void BuildPosition(
   const double          current_stop_loss,
   const double          current_volume,
   SFTSManagedPosition  &position)
  {
   position.Reset();

   const datetime now=TimeCurrent();

   position.managed_position_id=101;
   position.execution_record_id=201;
   position.execution_id=301;
   position.candidate_id=401;
   position.risk_decision_id=501;

   position.position_ticket=999999999;
   position.opening_order_ticket=888888888;
   position.opening_deal_ticket=777777777;

   position.symbol=TEST_SYMBOL;
   position.timeframe=PERIOD_H1;
   position.direction=FTS_POSITION_DIRECTION_BUY;
   position.state=FTS_MANAGED_POSITION_ACTIVE;

   position.initial_volume=1.0;
   position.current_volume=current_volume;
   position.realized_closed_volume=1.0-current_volume;

   position.initial_entry_price=1.10000;
   position.current_price=1.10500;
   position.initial_stop_loss=1.09000;
   position.current_stop_loss=current_stop_loss;
   position.current_take_profit=0.0;
   position.initial_risk_distance_price=0.01000;

   position.current_profit_price=0.00500;
   position.current_risk_reward=0.50;

   position.break_even_state=FTS_BREAK_EVEN_WAITING;
   position.trailing_state=FTS_TRAILING_WAITING;

   position.registration_time=now-1000;
   position.broker_open_time=now-1000;
   position.last_refresh_time=now-10;
   position.last_action_time=0;
   position.close_time=0;

   position.execution_provenance_valid=true;
   position.broker_position_present=true;
   position.recovered=false;
   position.reconciliation_required=false;
   position.active=true;
   position.closed=false;

   position.comment="";
   position.summary="phase03_test_position";
   position.valid=true;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Scenario_DuplicateClosedBarCallback");
   string err="";

   SFTSTradeLifecycleConfig config;
   config.SetDefaults();

   CFTSTradeLifecycleTransitionCoordinator coordinator;
   bool init_ok=coordinator.Initialize(TEST_SYMBOL,PERIOD_H1,config,err);
   assert.IsTrue("coordinator_initializes",init_ok,err);

   //=====================================================================
   // Setup -- register an OPEN position (current_stop_loss=0 resolves to
   // FTS_TRADE_LIFECYCLE_OPEN, per CFTSTradeLifecycleStateMachine's own
   // resolution order).
   //=====================================================================
   SFTSManagedPosition open_position;
   BuildPosition(0.0,1.0,open_position);

   SFTSTradeLifecycle lifecycle;
   SFTSTradeLifecycleRegistrationResult registration_result;
   string register_err="";

   bool registered=coordinator.RegisterManagedPosition(
      open_position,lifecycle,registration_result,register_err);

   assert.IsTrue("position_registers",registered,register_err);
   assert.IsTrue("registered_state_is_open",
                lifecycle.state==FTS_TRADE_LIFECYCLE_OPEN,
                FTSTradeLifecycleStateToString(lifecycle.state));

   //=====================================================================
   // Part A -- SynchronizeManagedPosition() duplicate-callback proof.
   // First call: broker attaches a protective stop -> OPEN -> PROTECTED.
   // Second call: the SAME unchanged managed-position snapshot replayed,
   // simulating a duplicated closed-bar callback for the same bar.
   //=====================================================================
   SFTSManagedPosition protected_position;
   BuildPosition(1.09500,1.0,protected_position);

   SFTSTradeLifecycle after_first_sync;
   SFTSTradeLifecycleTransitionResult first_sync_result;
   string first_sync_err="";

   bool first_sync_ok=coordinator.SynchronizeManagedPosition(
      protected_position,after_first_sync,first_sync_result,first_sync_err);

   assert.IsTrue("first_sync_to_protected_applied",first_sync_ok,first_sync_err);
   assert.IsTrue("first_sync_state_changed",first_sync_result.state_changed,"");
   assert.IsTrue("first_sync_reaches_protected",
                after_first_sync.state==FTS_TRADE_LIFECYCLE_PROTECTED,
                FTSTradeLifecycleStateToString(after_first_sync.state));

   SFTSTradeLifecycle after_duplicate_sync;
   SFTSTradeLifecycleTransitionResult duplicate_sync_result;
   string duplicate_sync_err="";

   bool duplicate_sync_ok=coordinator.SynchronizeManagedPosition(
      protected_position,after_duplicate_sync,duplicate_sync_result,duplicate_sync_err);

   assert.IsTrue("duplicate_sync_does_not_error",duplicate_sync_ok,duplicate_sync_err);
   assert.IsFalse("duplicate_sync_does_not_change_state",
                 duplicate_sync_result.state_changed,
                 "A duplicated, unchanged closed-bar callback must not report a state change.");
   assert.IsTrue("duplicate_sync_classified_no_change",
                duplicate_sync_result.result==FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_NO_CHANGE,
                FTSTradeLifecycleTransitionResultToString(duplicate_sync_result.result));
   assert.IsTrue("duplicate_sync_lifecycle_still_protected",
                after_duplicate_sync.state==FTS_TRADE_LIFECYCLE_PROTECTED,
                FTSTradeLifecycleStateToString(after_duplicate_sync.state));

   SFTSTradeLifecycleTransitionStatistics stats_after_sync;
   string stats_err="";
   coordinator.GetTransitionStatistics(stats_after_sync,stats_err);

   assert.AreEqualInt("exactly_one_applied_transition_after_duplicate_sync",
                      1,(int)stats_after_sync.applied_transitions,"");
   assert.AreEqualInt("exactly_one_no_change_synchronization_recorded",
                      1,(int)stats_after_sync.no_change_synchronizations,"");
   assert.AreEqualInt("exactly_one_protection_transition_recorded",
                      1,(int)stats_after_sync.protection_transitions,
                      "A duplicated sync must not double-count the PROTECTED transition.");

   //=====================================================================
   // Part B -- TransitionExplicitly() duplicate-callback proof. First
   // call closes the lifecycle (PROTECTED -> CLOSED, TAKE_PROFIT). Second
   // call replays the IDENTICAL pre-transition request (current_state
   // still PROTECTED), simulating a callback that captured lifecycle
   // state once and fired its close request twice without observing the
   // first call's own effect.
   //=====================================================================
   SFTSTradeLifecycleTransitionRequest close_request;
   close_request.Reset();
   close_request.lifecycle_id=lifecycle.lifecycle_id;
   close_request.managed_position_id=lifecycle.managed_position_id;
   close_request.position_ticket=lifecycle.position_ticket;
   close_request.current_state=FTS_TRADE_LIFECYCLE_PROTECTED;
   close_request.requested_state=FTS_TRADE_LIFECYCLE_CLOSED;
   close_request.reason=FTS_TRADE_LIFECYCLE_REASON_TAKE_PROFIT;
   close_request.event_type=FTS_TRADE_LIFECYCLE_EVENT_TAKE_PROFIT_CLOSED;
   close_request.close_class=FTS_TRADE_LIFECYCLE_CLOSE_TAKE_PROFIT;
   close_request.requested_current_volume=0.0;
   close_request.requested_closed_volume=1.0;
   close_request.requested_stop_loss=1.09500;
   close_request.requested_take_profit=0.0;
   close_request.requested_close_price=1.11000;
   close_request.closing_order_ticket=888888889;
   close_request.closing_deal_ticket=777777778;
   close_request.request_time=FTSTradeLifecycleSafeCurrentTime();
   close_request.broker_sync_time=FTSTradeLifecycleSafeCurrentTime();
   close_request.broker_position_present=false;
   close_request.broker_state_confirmed=true;
   close_request.recovered=false;
   close_request.reconciliation_required=false;
   close_request.explicit_request=true;
   close_request.description="phase03_test_close";
   close_request.valid=true;

   SFTSTradeLifecycle after_first_close;
   SFTSTradeLifecycleTransitionResult first_close_result;
   string first_close_err="";

   bool first_close_ok=coordinator.TransitionExplicitly(
      close_request,after_first_close,first_close_result,first_close_err);

   assert.IsTrue("first_explicit_close_applied",first_close_ok,first_close_err);
   assert.IsTrue("first_explicit_close_reaches_closed",
                after_first_close.state==FTS_TRADE_LIFECYCLE_CLOSED,
                FTSTradeLifecycleStateToString(after_first_close.state));

   // Replay the identical request object -- current_state still says
   // PROTECTED, but the canonical registry now shows CLOSED.
   SFTSTradeLifecycle after_replayed_close;
   SFTSTradeLifecycleTransitionResult replayed_close_result;
   string replayed_close_err="";

   bool replayed_close_ok=coordinator.TransitionExplicitly(
      close_request,after_replayed_close,replayed_close_result,replayed_close_err);

   assert.IsFalse("replayed_explicit_close_is_rejected",replayed_close_ok,
                 StringFormat("expected rejection for a stale replayed close, got success (err=%s)",
                              replayed_close_err));
   assert.IsTrue("replayed_explicit_close_rejected_as_stale",
                StringFind(replayed_close_err,"stale")>=0,
                replayed_close_err);

   SFTSTradeLifecycle canonical_after_replay;
   string lookup_err="";
   bool found=coordinator.GetByLifecycleId(lifecycle.lifecycle_id,canonical_after_replay,lookup_err);

   assert.IsTrue("canonical_lifecycle_still_found_after_replay",found,lookup_err);
   assert.IsTrue("canonical_lifecycle_still_closed_not_double_transitioned",
                canonical_after_replay.state==FTS_TRADE_LIFECYCLE_CLOSED,
                FTSTradeLifecycleStateToString(canonical_after_replay.state));
   // transition_count starts at 1 at registration (FTSBuildTradeLifecycleFromManagedPosition's own
   // initial-state resolution), then increments once per real state change: OPEN->PROTECTED (2),
   // PROTECTED->CLOSED (3). A double-applied replay of the close would make it 4.
   assert.AreEqualInt("transition_count_not_double_incremented_by_replay",
                      3,(int)canonical_after_replay.transition_count,
                      "registration(1)+OPEN->PROTECTED(2)+PROTECTED->CLOSED(3); a double-applied replay would make it 4.");

   //=====================================================================
   // Part C -- formal state-transition graph guard: CLOSED is terminal
   // except to ARCHIVED. Attempting CLOSED -> OPEN must be rejected by
   // the graph itself, independent of the staleness guard (current_state
   // is supplied correctly this time).
   //=====================================================================
   SFTSTradeLifecycleTransitionRequest illegal_reopen_request=close_request;
   illegal_reopen_request.current_state=FTS_TRADE_LIFECYCLE_CLOSED;
   illegal_reopen_request.requested_state=FTS_TRADE_LIFECYCLE_OPEN;
   illegal_reopen_request.reason=FTS_TRADE_LIFECYCLE_REASON_BROKER_OPEN_CONFIRMED;
   illegal_reopen_request.event_type=FTS_TRADE_LIFECYCLE_EVENT_OPEN_CONFIRMED;
   illegal_reopen_request.close_class=FTS_TRADE_LIFECYCLE_CLOSE_NONE;
   illegal_reopen_request.requested_current_volume=1.0;
   illegal_reopen_request.requested_closed_volume=0.0;

   SFTSTradeLifecycle after_illegal_reopen;
   SFTSTradeLifecycleTransitionResult illegal_reopen_result;
   string illegal_reopen_err="";

   bool illegal_reopen_ok=coordinator.TransitionExplicitly(
      illegal_reopen_request,after_illegal_reopen,illegal_reopen_result,illegal_reopen_err);

   assert.IsFalse("closed_to_open_rejected_by_state_graph",illegal_reopen_ok,
                 StringFormat("expected the formal transition graph to reject CLOSED->OPEN, got success (err=%s)",
                              illegal_reopen_err));

   //=====================================================================
   // Part D -- volume-invariant guard on the position-driven path: a
   // managed position reporting INCREASED current_volume relative to the
   // canonical lifecycle must be rejected as an exposure increase, never
   // silently accepted.
   //=====================================================================
   SFTSManagedPosition second_position;
   BuildPosition(0.0,1.0,second_position);
   second_position.managed_position_id=102;
   second_position.execution_record_id=202;
   second_position.execution_id=302;
   second_position.candidate_id=402;
   second_position.risk_decision_id=502;
   second_position.position_ticket=999999998;

   SFTSTradeLifecycle second_lifecycle;
   SFTSTradeLifecycleRegistrationResult second_registration;
   string second_register_err="";

   bool second_registered=coordinator.RegisterManagedPosition(
      second_position,second_lifecycle,second_registration,second_register_err);

   assert.IsTrue("second_position_registers",second_registered,second_register_err);

   SFTSManagedPosition inflated_position;
   BuildPosition(0.0,1.5,inflated_position);
   inflated_position.managed_position_id=102;
   inflated_position.execution_record_id=202;
   inflated_position.execution_id=302;
   inflated_position.candidate_id=402;
   inflated_position.risk_decision_id=502;
   inflated_position.position_ticket=999999998;
   inflated_position.initial_volume=1.5;
   inflated_position.realized_closed_volume=0.0;

   SFTSTradeLifecycle after_inflated_sync;
   SFTSTradeLifecycleTransitionResult inflated_sync_result;
   string inflated_sync_err="";

   bool inflated_sync_ok=coordinator.SynchronizeManagedPosition(
      inflated_position,after_inflated_sync,inflated_sync_result,inflated_sync_err);

   assert.IsFalse("exposure_increase_rejected",inflated_sync_ok,
                 StringFormat("expected exposure-increase rejection, got success (err=%s)",inflated_sync_err));
   assert.IsTrue("exposure_increase_rejection_message_specific",
                StringFind(inflated_sync_err,"exposure")>=0,
                inflated_sync_err);

   coordinator.Shutdown();

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
