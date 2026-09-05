#property strict
#property script_show_confirm false

// Program 16, Phase 04 -- partial-commit/restart-mismatch audit for
// Lifecycle/FTS_TradeLifecycleEngine.mqh. Acceptance criterion (PGM-16-trade-lifecycle.md): "A
// constructed partial-commit scenario is correctly flagged" -- detection correctly sets
// reconciliation-required and closes trading authority.
//
// This test proves the REAL, top-level, fully-wired half of the mechanism: registering a managed
// position that already carries reconciliation_required=true (the exact shape Position's own startup
// recovery scan produces for a state-uncertain restart/partial-commit case, per Program 14/15's
// established SFTSManagedPosition contract) drives the resulting lifecycle directly into
// FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED at registration, and CFTSTradeLifecycleEngine's own
// CurrentReconciliationRequired()/EvaluateHealth()/IsOperational() chain correctly and immediately
// closes trading authority as a result -- all through CFTSTradeLifecycleEngine's real public API
// (Initialize/Start/RegisterManagedPosition/IsOperational/GetHealth), no broker interaction required
// since RegisterManagedPosition() takes a hand-constructed SFTSManagedPosition directly.
//
// A separate, complementary code-trace finding -- that ProcessTradeTransaction()'s own three
// reconciliation-required detection branches (unknown lifecycle / netting INOUT / missing position
// ticket) never archive a transaction record and never touch any SFTSTradeLifecycle's own state,
// meaning the signal these three branches raise cannot reach IsOperational() through the only path
// this codebase actually wires from Integration (OnTradeTransaction) -- is documented in this phase's
// own report rather than asserted here, since exercising it end-to-end requires a real broker deal in
// history (the same constraint Phase 02 already documented) and this engagement never fabricates a
// broker deal to force a code path.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh>

//+------------------------------------------------------------------+
//| Build a minimally-valid, self-consistent SFTSManagedPosition.    |
//+------------------------------------------------------------------+
void BuildPosition(
   const ulong           managed_position_id,
   const ulong           position_ticket,
   const bool            reconciliation_required,
   SFTSManagedPosition  &position)
  {
   position.Reset();

   const datetime now=TimeCurrent();

   position.managed_position_id=managed_position_id;
   position.execution_record_id=managed_position_id+1000;
   position.execution_id=managed_position_id+2000;
   position.candidate_id=managed_position_id+3000;
   position.risk_decision_id=managed_position_id+4000;

   position.position_ticket=position_ticket;
   position.opening_order_ticket=position_ticket+1;
   position.opening_deal_ticket=position_ticket+2;

   position.symbol=_Symbol;
   position.timeframe=PERIOD_H1;
   position.direction=FTS_POSITION_DIRECTION_BUY;
   position.state=reconciliation_required ?
                  FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED :
                  FTS_MANAGED_POSITION_ACTIVE;

   position.initial_volume=1.0;
   position.current_volume=1.0;
   position.realized_closed_volume=0.0;

   position.initial_entry_price=1.10000;
   position.current_price=1.10500;
   position.initial_stop_loss=1.09000;
   position.current_stop_loss=0.0;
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
   position.recovered=reconciliation_required;
   position.reconciliation_required=reconciliation_required;
   position.active=true;
   position.closed=false;

   position.comment="";
   position.summary="phase04_test_position";
   position.valid=true;
  }

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_TradeLifecycle_PartialCommitRestartMismatch_Phase04");
   string err="";

   SFTSTradeLifecycleEngineConfig engine_config;
   engine_config.SetDefaults();

   CFTSTradeLifecycleEngine engine;
   bool init_ok=engine.Initialize(_Symbol,PERIOD_H1,engine_config,err);
   assert.IsTrue("engine_initializes",init_ok,err);

   string start_err="";
   bool started=engine.Start(start_err);
   assert.IsTrue("engine_starts",started,start_err);

   //=====================================================================
   // Baseline -- a normal, healthy managed position registers cleanly and
   // the engine remains fully operational.
   //=====================================================================
   SFTSManagedPosition healthy_position;
   BuildPosition(201,999900001,false,healthy_position);

   SFTSTradeLifecycle healthy_lifecycle;
   SFTSTradeLifecycleRegistrationResult healthy_registration;
   string healthy_err="";

   bool healthy_registered=engine.RegisterManagedPosition(
      healthy_position,healthy_lifecycle,healthy_registration,healthy_err);

   assert.IsTrue("healthy_position_registers",healthy_registered,healthy_err);
   assert.IsTrue("healthy_lifecycle_state_is_open",
                healthy_lifecycle.state==FTS_TRADE_LIFECYCLE_OPEN,
                FTSTradeLifecycleStateToString(healthy_lifecycle.state));
   assert.IsTrue("engine_operational_before_mismatch",engine.IsOperational(),"");

   SFTSTradeLifecycleHealth health_before;
   string health_before_err="";
   bool health_before_ok=engine.GetHealth(health_before,health_before_err);

   assert.IsTrue("health_query_succeeds_before_mismatch",health_before_ok,health_before_err);
   assert.IsFalse("no_reconciliation_warning_before_mismatch",
                  health_before.reconciliation_required,"");
   assert.IsFalse("no_capital_safety_warning_before_mismatch",
                  health_before.capital_safety_warning,"");

   //=====================================================================
   // Part A -- register a SECOND managed position that already carries
   // reconciliation_required=true, the exact shape Position's own startup
   // recovery scan produces for a state-uncertain restart/partial-commit
   // case. This is a fully real call through CFTSTradeLifecycleEngine's
   // own public RegisterManagedPosition() API -- no broker interaction.
   //=====================================================================
   SFTSManagedPosition mismatched_position;
   BuildPosition(202,999900002,true,mismatched_position);

   SFTSTradeLifecycle mismatched_lifecycle;
   SFTSTradeLifecycleRegistrationResult mismatched_registration;
   string mismatched_err="";

   bool mismatched_registered=engine.RegisterManagedPosition(
      mismatched_position,mismatched_lifecycle,mismatched_registration,mismatched_err);

   assert.IsTrue("partial_commit_position_registers",mismatched_registered,mismatched_err);
   assert.IsTrue("mismatched_lifecycle_born_into_reconciliation_required",
                mismatched_lifecycle.state==FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED,
                FTSTradeLifecycleStateToString(mismatched_lifecycle.state));
   assert.IsTrue("mismatched_lifecycle_reconciliation_flag_set",
                mismatched_lifecycle.reconciliation_required,"");

   //=====================================================================
   // Part B -- the engine must now correctly detect and close trading
   // authority, purely as a consequence of the registration above.
   //=====================================================================
   assert.IsFalse("engine_no_longer_operational_after_mismatch",engine.IsOperational(),
                 "A registered reconciliation-required lifecycle must close IsOperational().");

   SFTSTradeLifecycleHealth health_after;
   string health_after_err="";
   bool health_after_ok=engine.GetHealth(health_after,health_after_err);

   assert.IsTrue("health_query_succeeds_after_mismatch",health_after_ok,health_after_err);
   assert.IsTrue("reconciliation_warning_raised_after_mismatch",
                health_after.reconciliation_required,"");
   assert.IsTrue("capital_safety_warning_raised_after_mismatch",
                health_after.capital_safety_warning,"");
   assert.IsFalse("engine_not_operational_per_health_snapshot",
                 health_after.operational,"");
   assert.IsTrue("health_classified_as_reconciliation_required",
                health_after.health==FTS_TRADE_LIFECYCLE_HEALTH_RECONCILIATION_REQUIRED,
                FTSTradeLifecycleHealthToString(health_after.health));

   //=====================================================================
   // Part C -- the FIRST, healthy lifecycle is untouched by the second
   // registration's reconciliation state -- it remains individually OPEN,
   // proving the closure is an engine-wide gate, not a corruption of
   // unrelated lifecycle records.
   //=====================================================================
   SFTSTradeLifecycle refetched_healthy;
   string refetch_err="";
   bool refetch_ok=engine.GetLifecycle(healthy_lifecycle.lifecycle_id,refetched_healthy,refetch_err);

   assert.IsTrue("healthy_lifecycle_still_queryable",refetch_ok,refetch_err);
   assert.IsTrue("healthy_lifecycle_state_unaffected",
                refetched_healthy.state==FTS_TRADE_LIFECYCLE_OPEN,
                FTSTradeLifecycleStateToString(refetched_healthy.state));

   engine.Stop(err);
   engine.Reset(err);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
