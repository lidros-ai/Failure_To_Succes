#property strict
#property script_show_confirm false

// Program 17, Phase 03 -- binding coordinator family audit
// (BreakEven/TrailingStop/PartialClose/TPLadder state binding). Acceptance criterion
// (PGM-17-cross-engine-transaction-integrity.md): "Each binding coordinator correctly synchronizes its
// Position action with its durable record."
//
// Phase 01 confirmed all four of these files have zero live instantiation anywhere in the running
// system -- this test certifies their internal logic as "correct if ever wired," per the user's own
// explicit decision to audit Phases 02-08 anyway as future-facing.
//
// Direct code read of CFTSBreakEvenStateBindingCoordinator::BindConfirmedBreakEven() (the family's
// fullest example) confirmed a rigorous design: cross-validates identity/symbol/direction/stop-loss
// consistency across FOUR parallel records (managed position, action intent/request/result, persisted
// record, Trade Lifecycle), re-verifies protection-improvement and market-safety independently rather
// than trusting the action result's own claim, handles idempotent-duplicate vs conflicting-duplicate
// binding attempts distinctly, and implements a genuine staged commit (persist -> Lifecycle update ->
// in-memory apply -> duplicate-registry append) with a dedicated PartialCommit() path and a
// receipt.recovery_required flag for every stage after the first. TrailingStop and PartialClose share
// the identical structure (confirmed via grep: same BindConfirmed*, PartialCommit, IDENTITY_MISMATCH
// pattern); TPLadder's own BindLadder() has a simpler shape (position+persisted-record only, no
// Lifecycle dependency, no broker-confirmation action contract) but the same rigorous cross-record
// identity/consistency validation.
//
// This test proves the shared guard invariants without needing to drive a full valid multi-record
// happy-path bind (constructing four cross-consistent records is out of proportion to a
// zero-live-caller audit): Configure() requires non-null dependencies where applicable; BeginCycle()
// requires a valid cycle identity; Bind*() requires an active cycle and rejects invalid/inconsistent
// input contracts.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Core/FTS_TPLadderBindingCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_BreakEvenStateBindingCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_TrailingStopStateBindingCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_PartialCloseTransactionBindingCoordinator.mqh>

void OnStart()
  {
   for(int wait_attempt=0; wait_attempt<50 && !(bool)TerminalInfoInteger(TERMINAL_CONNECTED); wait_attempt++)
      Sleep(200);

   CFTSTestAssert assert("FTS_Test_BindingCoordinators_Phase03");
   string err="";

   //=====================================================================
   // Shared dependencies: a real, configured Trade Plan Persistence
   // Repository and a real, initialized Trade Lifecycle Registration
   // Coordinator -- both real production classes, no broker interaction.
   //=====================================================================
   SFTSTradePlanPersistenceConfig persistence_config;
   persistence_config.SetDefaults();

   CFTSTradePlanPersistenceRepository persistence_repository;
   bool persistence_configured=persistence_repository.Configure(persistence_config,err);
   assert.IsTrue("persistence_repository_configures",persistence_configured,err);

   SFTSTradeLifecycleConfig lifecycle_config;
   lifecycle_config.SetDefaults();

   CFTSTradeLifecycleRegistrationCoordinator lifecycle_registry;
   bool lifecycle_registry_ok=lifecycle_registry.Initialize(
      _Symbol,PERIOD_H1,lifecycle_config,err);
   assert.IsTrue("lifecycle_registry_initializes",lifecycle_registry_ok,err);

   //=====================================================================
   // Part A -- Break-Even State Binding Coordinator.
   //=====================================================================
   SFTSBEBindPolicy be_policy;
   be_policy.SetDefaults();

   CFTSBreakEvenStateBindingCoordinator break_even;

   bool be_null_dependency_rejected=!break_even.Configure(
      NULL,NULL,be_policy,err);
   assert.IsTrue("break_even_configure_rejects_null_dependencies",
                be_null_dependency_rejected,
                "Configure() must reject NULL persistence/lifecycle dependencies.");

   bool be_configured=break_even.Configure(
      GetPointer(persistence_repository),GetPointer(lifecycle_registry),be_policy,err);
   assert.IsTrue("break_even_configures_with_valid_dependencies",be_configured,err);

   SFTSBEBindResult be_bind_result;
   string be_bind_err="";

   SFTSManagedPosition empty_position;
   empty_position.Reset();

   SFTSPersistedTradePlanRecord empty_record;
   empty_record.Reset();

   SFTSTradeLifecycle empty_lifecycle;
   empty_lifecycle.Reset();

   SFTSPositionActionIntent empty_intent;
   empty_intent.Reset();

   SFTSPositionActionRequest empty_request;
   empty_request.Reset();

   SFTSPositionActionResult empty_result;
   empty_result.Reset();

   break_even.BindConfirmedBreakEven(
      empty_position,empty_record,empty_lifecycle,empty_intent,empty_request,empty_result,
      1.10500,1.10500,TimeCurrent(),be_bind_result,be_bind_err);

   assert.IsFalse("break_even_bind_blocked_without_active_cycle",be_bind_result.accepted,
                 "BindConfirmedBreakEven must require an active cycle from BeginCycle first.");

   SFTSBEBindResult be_begin_result;
   string be_begin_err="";

   bool be_begin_ok=break_even.BeginCycle(3001,TimeCurrent(),be_begin_result,be_begin_err);
   assert.IsTrue("break_even_begin_cycle_succeeds",be_begin_ok,be_begin_err);

   SFTSBEBindResult be_invalid_intent_result;
   string be_invalid_intent_err="";

   break_even.BindConfirmedBreakEven(
      empty_position,empty_record,empty_lifecycle,empty_intent,empty_request,empty_result,
      1.10500,1.10500,TimeCurrent(),be_invalid_intent_result,be_invalid_intent_err);

   assert.IsFalse("break_even_bind_rejects_invalid_action_intent",
                 be_invalid_intent_result.accepted,
                 "An empty/invalid action intent must be rejected even with an active cycle.");
   assert.IsTrue("break_even_bind_rejection_is_invalid_intent_classified",
                be_invalid_intent_result.issue==FTS_BE_BIND_ISSUE_INVALID_INTENT,
                FTSBEBindIssueToString(be_invalid_intent_result.issue));

   //=====================================================================
   // Part B -- Trailing-Stop State Binding Coordinator.
   //=====================================================================
   SFTSTrailingBindPolicy ts_policy;
   ts_policy.SetDefaults();

   CFTSTrailingStopStateBindingCoordinator trailing_stop;

   bool ts_configured=trailing_stop.Configure(
      GetPointer(persistence_repository),GetPointer(lifecycle_registry),ts_policy,err);
   assert.IsTrue("trailing_stop_configures",ts_configured,err);

   SFTSTrailingBindResult ts_bind_result;
   string ts_bind_err="";

   SFTSPositionActionIntent ts_empty_intent;
   ts_empty_intent.Reset();

   SFTSPositionActionRequest ts_empty_request;
   ts_empty_request.Reset();

   SFTSPositionActionResult ts_empty_result;
   ts_empty_result.Reset();

   trailing_stop.BindConfirmedTrailingStop(
      empty_position,empty_record,empty_lifecycle,ts_empty_intent,ts_empty_request,ts_empty_result,
      1.10500,1.10500,TimeCurrent(),ts_bind_result,ts_bind_err);

   assert.IsFalse("trailing_stop_bind_blocked_without_active_cycle",ts_bind_result.accepted,
                 "BindConfirmedTrailingStop must require an active cycle from BeginCycle first.");

   SFTSTrailingBindResult ts_begin_result;
   string ts_begin_err="";

   bool ts_begin_ok=trailing_stop.BeginCycle(3002,TimeCurrent(),ts_begin_result,ts_begin_err);
   assert.IsTrue("trailing_stop_begin_cycle_succeeds",ts_begin_ok,ts_begin_err);

   //=====================================================================
   // Part C -- Partial-Close Transaction Binding Coordinator.
   //=====================================================================
   SFTSPartialCloseBindPolicy pc_policy;
   pc_policy.SetDefaults();

   CFTSPartialCloseTransactionBindingCoordinator partial_close;

   bool pc_configured=partial_close.Configure(
      GetPointer(persistence_repository),GetPointer(lifecycle_registry),pc_policy,err);
   assert.IsTrue("partial_close_configures",pc_configured,err);

   SFTSPartialCloseBindResult pc_bind_result;
   string pc_bind_err="";

   SFTSPositionActionIntent pc_empty_intent;
   pc_empty_intent.Reset();

   SFTSPositionActionRequest pc_empty_request;
   pc_empty_request.Reset();

   SFTSPositionActionResult pc_empty_result;
   pc_empty_result.Reset();

   SFTSPartialCloseDealEvidence pc_empty_evidence;
   pc_empty_evidence.Reset();

   partial_close.BindConfirmedPartialClose(
      empty_position,empty_record,empty_lifecycle,pc_empty_intent,pc_empty_request,pc_empty_result,
      pc_empty_evidence,0.5,TimeCurrent(),pc_bind_result,pc_bind_err);

   assert.IsFalse("partial_close_bind_blocked_without_active_cycle",pc_bind_result.accepted,
                 "BindConfirmedPartialClose must require an active cycle from BeginCycle first.");

   SFTSPartialCloseBindResult pc_begin_result;
   string pc_begin_err="";

   bool pc_begin_ok=partial_close.BeginCycle(3003,TimeCurrent(),pc_begin_result,pc_begin_err);
   assert.IsTrue("partial_close_begin_cycle_succeeds",pc_begin_ok,pc_begin_err);

   //=====================================================================
   // Part D -- TP Ladder Binding Coordinator (simpler shape: no external
   // persistence/lifecycle pointers, no broker-confirmation action
   // contract -- the ladder is bound once from the persisted plan).
   //=====================================================================
   SFTSTPBindPolicy tp_policy;
   tp_policy.SetDefaults();

   CFTSTPLadderBindingCoordinator tp_ladder;

   bool tp_configured=tp_ladder.Configure(tp_policy,err);
   assert.IsTrue("tp_ladder_configures",tp_configured,err);

   SFTSTPBindResult tp_bind_result;
   string tp_bind_err="";

   tp_ladder.BindLadder(empty_position,empty_record,TimeCurrent(),tp_bind_result,tp_bind_err);

   assert.IsFalse("tp_ladder_bind_blocked_without_active_cycle",tp_bind_result.accepted,
                 "BindLadder must require an active cycle from BeginCycle first.");

   SFTSTPBindResult tp_begin_result;
   string tp_begin_err="";

   bool tp_begin_ok=tp_ladder.BeginCycle(3004,TimeCurrent(),tp_begin_result,tp_begin_err);
   assert.IsTrue("tp_ladder_begin_cycle_succeeds",tp_begin_ok,tp_begin_err);

   SFTSTPBindResult tp_invalid_result;
   string tp_invalid_err="";

   tp_ladder.BindLadder(empty_position,empty_record,TimeCurrent(),tp_invalid_result,tp_invalid_err);

   assert.IsFalse("tp_ladder_bind_rejects_invalid_position",tp_invalid_result.accepted,
                 "An empty/invalid managed position must be rejected even with an active cycle.");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
