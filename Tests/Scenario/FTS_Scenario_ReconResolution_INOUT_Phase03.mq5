#property strict
#property script_show_confirm false

// PGM-26 Phase 03 -- INOUT-halt / controlled-resolution scenario (F-003+F-004
// acceptance leg of programs/PGM-26-capital-safety-durability-hardening.md).
//
// Exercises, through real public APIs only:
//   Leg H  : a reconciliation-required managed position (the shape an archived
//            DEAL_ENTRY_INOUT event produces upstream) halts trading authority --
//            engine-wide IsOperational() closes, health raises both warnings.
//   Leg R  : a non-INOUT archived fingerprint RESOLVES through the sidecar
//            journal (operator token + evidence) and becomes suppressed.
//   Leg X  : an INOUT-prefixed key is STRUCTURALLY unresolvable even with the
//            correct operator token and ample evidence (fail-closed ratchet).
//
// Boundary (documented, same precedent as the Phase04 lifecycle suite): the
// archive-suppression branch inside CurrentReconciliationRequired() fires only
// for archived transaction records, and archiving requires a real broker deal;
// this engagement never fabricates one. Suppression mechanics themselves are
// covered by FTS_Test_ReconResolution_Phase03 (12/12) against the exact class
// instance the engine owns.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh>
#include <Failure_To_Success/Core/FTS_ReconciliationResolutionJournal.mqh>

#define SCENARIO_DIR  "Failure_To_Success\\TestReconJournal"
#define SCENARIO_FILE "FTS_Scenario_ReconResolutions.csv"

void BuildPosition(
   const ulong          managed_position_id,
   const ulong          position_ticket,
   const bool           reconciliation_required,
   SFTSManagedPosition &position)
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
   position.summary="phase03_recon_resolution_scenario";
   position.valid=true;
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Scenario_ReconResolution_INOUT_Phase03");

   if(FileIsExist(SCENARIO_DIR+"\\"+SCENARIO_FILE,0))
      FileDelete(SCENARIO_DIR+"\\"+SCENARIO_FILE,0);

   string err="";

   //=====================================================================
   // Leg R/X -- sidecar journal behavior on a clean file.
   //=====================================================================
   CFTSReconciliationResolutionJournal journal;
   assert.IsTrue("scenario_journal_configures",
                 journal.Configure(SCENARIO_DIR,SCENARIO_FILE,111,err),err);
   assert.IsTrue("scenario_journal_loads_fresh",journal.Load(err),err);

   // Leg X: INOUT-prefixed key refuses resolution even with correct token
   // and ample evidence -- the ratchet has no exit for unsupported-mode events.
   assert.IsFalse("inout_key_refuses_resolution",
                  journal.Resolve(FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,
                                  "INOUT:ARCHIVE:DEAL:424242",
                                  "FTS_OPERATOR_RESOLVE",
                                  "operator reviewed netting reversal evidence",
                                  err));
   assert.IsFalse("inout_key_never_suppresses",
                  journal.IsResolved(FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,
                                     "INOUT:ARCHIVE:DEAL:424242"));

   // Leg R: non-INOUT archived fingerprint resolves with token+evidence
   // and is then suppressed by IsResolved -- the controlled exit exists.
   assert.IsTrue("noninout_key_resolves_with_evidence",
                 journal.Resolve(FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,
                                 "ARCHIVE:DEAL:424243",
                                 "FTS_OPERATOR_RESOLVE",
                                 "operator reviewed broker history match",
                                 err),err);
   assert.IsTrue("resolved_noninout_key_suppressed",
                 journal.IsResolved(FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,
                                    "ARCHIVE:DEAL:424243"));

   if(FileIsExist(SCENARIO_DIR+"\\"+SCENARIO_FILE,0))
      FileDelete(SCENARIO_DIR+"\\"+SCENARIO_FILE,0);

   //=====================================================================
   // Leg H -- the halt itself, through the engine's real public API.
   //=====================================================================
   SFTSTradeLifecycleEngineConfig engine_config;
   engine_config.SetDefaults();

   CFTSTradeLifecycleEngine engine;
   assert.IsTrue("scenario_engine_initializes",
                 engine.Initialize(_Symbol,PERIOD_H1,engine_config,err),err);
   assert.IsTrue("scenario_engine_starts",engine.Start(err),err);

   SFTSManagedPosition healthy_position;
   BuildPosition(301,999800001,false,healthy_position);

   SFTSTradeLifecycle healthy_lifecycle;
   SFTSTradeLifecycleRegistrationResult healthy_registration;

   assert.IsTrue("healthy_position_registers_operational",
                 engine.RegisterManagedPosition(healthy_position,healthy_lifecycle,
                                                healthy_registration,err),err);
   assert.IsTrue("engine_operational_before_flag",engine.IsOperational(),"");

   SFTSManagedPosition inout_shaped_position;
   BuildPosition(302,999800002,true,inout_shaped_position);

   SFTSTradeLifecycle inout_lifecycle;
   SFTSTradeLifecycleRegistrationResult inout_registration;

   assert.IsTrue("reconciliation_position_registers",
                 engine.RegisterManagedPosition(inout_shaped_position,inout_lifecycle,
                                                inout_registration,err),err);
   assert.IsTrue("flagged_lifecycle_state_is_reconciliation_required",
                 inout_lifecycle.state==FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED,
                 FTSTradeLifecycleStateToString(inout_lifecycle.state));

   assert.IsFalse("engine_halted_by_reconciliation_flag",engine.IsOperational(),
                  "Reconciliation-required registration must close IsOperational().");

   SFTSTradeLifecycleHealth health;
   assert.IsTrue("health_query_succeeds",engine.GetHealth(health,err),err);
   assert.IsTrue("health_raises_reconciliation_warning",health.reconciliation_required,"");
   assert.IsTrue("health_raises_capital_safety_warning",health.capital_safety_warning,"");

   engine.Stop(err);
   engine.Reset(err);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
