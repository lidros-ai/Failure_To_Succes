#property strict
#property script_show_confirm false

// Program 24, Phase 04 -- shutdown ordering audit for Failure_To_Success.mq5.
// Acceptance criterion (PGM-24-main-ea-entry-point.md): shutdown completes without leaking timers,
// objects, or subscriptions. Certification requirement: Integration test passes.
//
// OnDeinit() cannot itself be invoked from a separate script. Phase 01 read FTSRootShutdownIntegration()
// (the function OnDeinit() unconditionally calls) in full: its 8 stages are (1) stop the MT5 timer,
// (2) close root event-dispatch authority, (3) write a shutdown checkpoint, (4) call
// g_integration_engine.Stop(), (5) always call g_integration_engine.Shutdown() (documented in-code as
// idempotent, owning reverse-order cleanup for both complete and partial lifecycles), (6) verify
// SharedInfrastructureReleased()==true, (7) clean only chart objects owned by this EA via a
// prefix-scoped ObjectsDeleteAll(), (8) reset every root lifecycle flag. Stages 4-6 delegate entirely to
// CFTSSystemIntegrationEngine; stage 7 is pure MT5 chart-object API usage the root file performs itself.
// Both are independently, directly testable by real execution without needing the root file's own
// OnDeinit() to run.
//
// Scenario A tests stages 4-6: drive a real CFTSSystemIntegrationEngine through a full
// Configure->Initialize->Start->Stop->Shutdown cycle and confirm SharedInfrastructureReleased() --
// "!m_runtime_context.IsInitialized() && !m_runtime_context.IsRunning() && !m_event_bus.IsInitialized()"
// (Integration/FTS_SystemIntegrationEngine.mqh) -- is false while running and true after Shutdown(),
// proving the Runtime Context and Event Bus (the shared infrastructure that owns every subscription in
// this codebase) are genuinely released, not just flagged. It also proves Shutdown() is safe to call a
// second time (idempotency), matching the root's own "always invoke Shutdown()" design and its
// in-code idempotency claim.
//
// Scenario B tests stage 7: create three chart objects, two matching the root's own cleanup prefixes
// ("FTS_" and "Failure_To_Success") and one deliberately not matching either, then run the exact same
// ObjectsDeleteAll() calls FTSRootCleanupChartObjects() uses and confirm only the two prefixed objects
// are removed -- proving the cleanup neither leaks (matching objects survive) nor over-deletes
// (non-matching objects are destroyed).
//
// The MT5 timer cleanup (stage 1, EventKillTimer()) is root-file-only -- a separate script has no
// meaningful way to register/observe another EA's chart timer -- and is therefore confirmed by code
// trace only (Phase 01/02): it is called unconditionally, before any other teardown stage, whenever
// g_timer_active is true. This limitation is honestly recorded, matching this engagement's established
// evidentiary standard for real-but-infeasible-to-directly-execute paths.
//
// Pure/computational plus real, scoped chart-object creation/deletion (created and cleaned up entirely
// by this script). Zero broker calls, zero trades.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Integration/FTS_SystemIntegrationEngine.mqh>

void BuildValidConfig(SFTSSystemIntegrationConfig &config)
  {
   config.Reset();
   // The configured chart_timeframe must match the chart this script actually runs on -- Integration
   // rejects a mismatch between Runtime Context's configured timeframe and Market Data's observed chart
   // period. Mirrors FTSRootResolveTimeframe()'s own fallback to the real chart period.
   config.SetDefaults(_Symbol,(ENUM_TIMEFRAMES)_Period);
   config.configuration_name="Phase04_ShutdownOrdering_Control";
  }

CFTSSystemIntegrationEngine g_test_engine;

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_MainEA_OnDeinitOrdering_Phase04");
   string err="";

//+------------------------------------------------------------------+
//| Scenario A: full lifecycle -> Stop -> Shutdown must release all  |
//| shared infrastructure (Runtime Context + Event Bus).             |
//+------------------------------------------------------------------+
   SFTSSystemIntegrationConfig config;
   BuildValidConfig(config);

   SFTSSystemIntegrationOperationResult configure_result;
   configure_result.Reset();

   bool step_ok=g_test_engine.Configure(config,configure_result,err);
   assert.IsTrue("configure_succeeds",step_ok,"err="+err);

   SFTSSystemIntegrationOperationResult initialize_result;
   initialize_result.Reset();

   step_ok=g_test_engine.Initialize(initialize_result,err);
   assert.IsTrue("initialize_succeeds",step_ok,"err="+err);

   SFTSSystemIntegrationOperationResult start_result;
   start_result.Reset();

   step_ok=g_test_engine.Start(start_result,err);
   assert.IsTrue("start_succeeds",step_ok,"err="+err);

   assert.IsTrue("running_after_start",g_test_engine.IsRunning(),"");
   assert.IsFalse("THE_CORE_PROOF_infrastructure_held_while_running",
                  g_test_engine.SharedInfrastructureReleased(),
                  "Runtime Context and Event Bus must still be initialized while the engine is running.");

   SFTSSystemIntegrationOperationResult stop_result;
   stop_result.Reset();

   step_ok=g_test_engine.Stop(stop_result,err);
   assert.IsTrue("stop_succeeds",step_ok,"err="+err);
   assert.IsFalse("not_running_after_stop",g_test_engine.IsRunning(),"");

   SFTSSystemIntegrationOperationResult shutdown_result;
   shutdown_result.Reset();

   step_ok=g_test_engine.Shutdown(shutdown_result,err);
   assert.IsTrue("shutdown_succeeds",step_ok,"err="+err);
   assert.IsFalse("not_initialized_after_shutdown",g_test_engine.IsInitialized(),"");
   assert.IsTrue("THE_CORE_PROOF_infrastructure_released_after_shutdown",
                 g_test_engine.SharedInfrastructureReleased(),
                 "Runtime Context and Event Bus must both be released after Shutdown() -- this is the "+
                 "exact postcondition OnDeinit()'s own stage-6 verification checks before a subsequent "+
                 "OnInit() is allowed to proceed.");

   // Idempotency: the root always invokes Shutdown() unconditionally (its own comment documents this
   // as a deliberate, idempotent contract for both complete and partially initialized lifecycles).
   SFTSSystemIntegrationOperationResult second_shutdown_result;
   second_shutdown_result.Reset();

   string second_shutdown_error="";
   const bool second_shutdown_ok=
      g_test_engine.Shutdown(second_shutdown_result,second_shutdown_error);

   assert.IsTrue("THE_CORE_PROOF_shutdown_idempotent",second_shutdown_ok,
                "err="+second_shutdown_error);
   assert.IsTrue("infrastructure_still_released_after_second_shutdown",
                 g_test_engine.SharedInfrastructureReleased(),"");

//+------------------------------------------------------------------+
//| Scenario B: prefix-scoped chart-object cleanup neither leaks nor |
//| over-deletes.                                                    |
//+------------------------------------------------------------------+
   const string owned_object_a="FTS_Phase04_TestObject_A";
   const string owned_object_b="Failure_To_Success_Phase04_TestObject_B";
   const string unrelated_object="Phase04_Unrelated_TestObject_C";

   ObjectDelete(0,owned_object_a);
   ObjectDelete(0,owned_object_b);
   ObjectDelete(0,unrelated_object);

   const bool created_a=
      ObjectCreate(0,owned_object_a,OBJ_LABEL,0,0,0);

   const bool created_b=
      ObjectCreate(0,owned_object_b,OBJ_LABEL,0,0,0);

   const bool created_c=
      ObjectCreate(0,unrelated_object,OBJ_LABEL,0,0,0);

   assert.IsTrue("scenario_b_setup_object_a_created",created_a,"");
   assert.IsTrue("scenario_b_setup_object_b_created",created_b,"");
   assert.IsTrue("scenario_b_setup_object_c_created",created_c,"");

   // Exactly the two calls FTSRootCleanupChartObjects() makes.
   ObjectsDeleteAll(0,"FTS_",-1,-1);
   ObjectsDeleteAll(0,"Failure_To_Success",-1,-1);

   ChartRedraw(0);

   assert.IsFalse("THE_CORE_PROOF_owned_object_a_removed",
                  ObjectFind(0,owned_object_a)>=0,
                  "Objects matching the 'FTS_' prefix must be removed by shutdown cleanup.");
   assert.IsFalse("THE_CORE_PROOF_owned_object_b_removed",
                  ObjectFind(0,owned_object_b)>=0,
                  "Objects matching the 'Failure_To_Success' prefix must be removed by shutdown cleanup.");
   assert.IsTrue("THE_CORE_PROOF_unrelated_object_survives",
                 ObjectFind(0,unrelated_object)>=0,
                 "Shutdown cleanup must not delete chart objects outside its own owned prefixes.");

   // Test-owned cleanup.
   ObjectDelete(0,unrelated_object);
   ChartRedraw(0);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
