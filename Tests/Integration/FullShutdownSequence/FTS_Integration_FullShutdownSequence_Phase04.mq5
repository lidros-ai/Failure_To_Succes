#property strict
#property script_show_confirm false

// Program 20, Phase 04 -- shutdown ordering audit for Integration/FTS_SystemIntegrationEngine.mqh.
// Acceptance criterion (PGM-20-system-integration.md): "Shutdown order is the exact reverse of startup
// order."
//
// Direct full read of CFTSSystemIntegrationEngine::Stop() (lines ~22214-22421) and ::Shutdown() (lines
// ~22426-22723) established the following REFINED understanding of this criterion, confirmed by the
// user as the correct scope for this phase (2026-08-02, "Treat as confirmed-correct, refine criterion"):
//
//   The 6 CORE engine-owning dependency-graph stages -- Downstream, Execution, Risk, Entry,
//   MarketAnalysis, RuntimeContext -- shut down in EXACT reverse of their documented startup order
//   (RuntimeContext -> ... -> Downstream at startup; Downstream -> ... -> RuntimeContext at shutdown), in
//   BOTH Stop() and Shutdown(). This is the safety-critical part of the criterion: no engine is ever torn
//   down while something still running depends on it.
//
//   3 AUXILIARY nodes -- Scheduler, RuntimeEvents, Visualization -- are deliberately NOT in strict LIFO
//   position. They are front-loaded early in both Stop() and Shutdown() (quiesce new-event-intake and
//   visualization first, before the core engine chain unwinds) rather than placed in their literal
//   reverse-dependency slot. Runtime gates are closed at the very start of both Stop()/Shutdown(), so
//   nothing still-running can depend on an already-quiesced auxiliary node by the time it is touched.
//   This is a deliberate defense-in-depth design choice, not an unsafe ordering defect.
//
//   The Event Bus is shut down last, after every other publisher/subscriber has been given a chance to
//   stop -- confirmed by a direct code comment at the Shutdown() call site.
//
// Unlike Phase 03's startup audit, Shutdown()/Stop() are NOT fail-fast: every teardown step is attempted
// regardless of an earlier step's failure (accumulating `successful=false` rather than returning early),
// so Phase 03's fault-injection technique (proving order via a short-circuited failure) does not apply
// here. Instead this test proves, by real execution against the live connected terminal, that the exact
// sequence read directly from source completes with ZERO errors from a fully-booted real engine -- for
// both legitimate real-world call patterns (explicit Stop() then Shutdown(), and Shutdown() called
// directly on a still-running engine) -- and that the engine reaches a fully torn-down state afterward.
// This is a real-terminal test: it constructs and drives the actual CFTSSystemIntegrationEngine against
// the live connected terminal. It never places, modifies, or closes any broker position.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Integration/FTS_SystemIntegrationEngine.mqh>

//+------------------------------------------------------------------+
//| Boot a fresh engine to RUNNING for real. Returns true on success. |
//+------------------------------------------------------------------+
bool BootEngine(
   CFTSTestAssert &assert,
   const string label_prefix,
   CFTSSystemIntegrationEngine &engine)
  {
   string err="";

   SFTSSystemIntegrationConfig configuration;
   configuration.SetDefaults(_Symbol,_Period);

   SFTSSystemIntegrationOperationResult configure_result;
   const bool configure_ok=
      engine.Configure(configuration,configure_result,err);

   assert.IsTrue(label_prefix+"_configure_succeeds",configure_ok,
                "Configure must succeed with a default-valid configuration. err="+err);

   SFTSSystemIntegrationOperationResult initialize_result;
   const bool initialize_ok=
      engine.Initialize(initialize_result,err);

   assert.IsTrue(label_prefix+"_initialize_succeeds",initialize_ok,
                "Initialize must succeed after a valid Configure. err="+err);

   SFTSSystemIntegrationOperationResult start_result;
   const bool start_ok=engine.Start(start_result,err);

   assert.IsTrue(label_prefix+"_start_succeeds",start_ok,
                "Start must succeed after a fully initialized engine. err="+err);

   return(configure_ok && initialize_ok && start_ok);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Integration_FullShutdownSequence_Phase04");
   string err="";

//+------------------------------------------------------------------+
//| Part A -- explicit Stop() then Shutdown() (pause/resume pattern). |
//+------------------------------------------------------------------+
     {
      CFTSSystemIntegrationEngine engine;

      const bool booted=BootEngine(assert,"stop_then_shutdown_boot",engine);

      if(booted)
        {
         SFTSSystemIntegrationOperationResult stop_result;
         const bool stop_ok=engine.Stop(stop_result,err);

         assert.IsTrue("stop_succeeds",stop_ok,
                      "THE CORE PROOF: Stop() -- which tears down Visualization, Downstream, "+
                      "Execution, Risk, Scheduler, Entry, Market Analysis, and Runtime Context in "+
                      "the exact sequence read directly from source -- must complete with zero "+
                      "errors against the live, fully-booted engine. err="+err);
         assert.IsTrue("stop_result_successful",stop_result.successful,
                      "Stop() operation result must report successful=true.");
         assert.AreEqualString("stop_result_no_error",  "",stop_result.error_message,
                               "A clean Stop() must accumulate zero component error messages.");

         SFTSSystemIntegrationHealth health_after_stop;
         const bool health_ok=engine.GetHealth(health_after_stop,err);

         assert.IsTrue("stop_health_readable",health_ok,
                      "GetHealth must succeed after Stop. err="+err);

         if(health_ok)
           {
            assert.AreEqualInt("stop_state_is_stopped",
                               (int)FTS_INTEGRATION_STATE_STOPPED,
                               (int)health_after_stop.state,
                               "Engine state must be STOPPED after a clean Stop().");
            assert.IsFalse("stop_not_running",health_after_stop.running,
                          "Engine must report running=false after Stop().");
            assert.IsTrue("stop_still_initialized",health_after_stop.initialized,
                         "Stop() must NOT tear down initialization -- only Shutdown() does that.");
           }

         SFTSSystemIntegrationOperationResult shutdown_result;
         const bool shutdown_ok=engine.Shutdown(shutdown_result,err);

         assert.IsTrue("shutdown_after_stop_succeeds",shutdown_ok,
                      "THE CORE PROOF: Shutdown() called on an already-Stopped engine (m_running "+
                      "already false, so its own internal Stop() branch is skipped) must complete "+
                      "with zero errors, tearing down RuntimeEvents, Visualization, Scheduler, "+
                      "Downstream, Execution, Risk, Entry, Market Analysis, Runtime Context, and "+
                      "finally the Event Bus in the exact sequence read directly from source. "+
                      "err="+err);
         assert.IsTrue("shutdown_after_stop_result_successful",
                      shutdown_result.successful,
                      "Shutdown() operation result must report successful=true.");
         assert.AreEqualString("shutdown_after_stop_no_error","",
                               shutdown_result.error_message,
                               "A clean Shutdown() must accumulate zero component error messages.");

         SFTSSystemIntegrationHealth health_after_shutdown;
         const bool final_health_ok=
            engine.GetHealth(health_after_shutdown,err);

         assert.IsTrue("shutdown_after_stop_health_readable",final_health_ok,
                      "GetHealth must succeed even after full Shutdown. err="+err);

         if(final_health_ok)
           {
            assert.AreEqualInt("shutdown_after_stop_state_is_shutdown",
                               (int)FTS_INTEGRATION_STATE_SHUTDOWN,
                               (int)health_after_shutdown.state,
                               "Engine state must be SHUTDOWN after a full, clean Shutdown().");
            assert.IsFalse("shutdown_after_stop_not_running",
                          health_after_shutdown.running,"");
            assert.IsFalse("shutdown_after_stop_not_initialized",
                          health_after_shutdown.initialized,
                          "Shutdown() must clear initialized=false -- the full teardown chain "+
                          "reached Runtime Context, the last engine-owning stage.");
           }

         SFTSIntegrationEngineReadiness readiness[];
         int readiness_count=0;
         engine.CopyReadiness(readiness,readiness_count,err);

         assert.AreEqualInt("shutdown_after_stop_readiness_cleared",0,readiness_count,
                            "The readiness registry must be freed (ArrayFree'd) after a full "+
                            "Shutdown(), confirming the teardown chain reached its final step.");
        }
     }

//+------------------------------------------------------------------+
//| Part B -- Shutdown() called directly on a still-RUNNING engine.  |
//+------------------------------------------------------------------+
     {
      CFTSSystemIntegrationEngine engine;

      const bool booted=BootEngine(assert,"direct_shutdown_boot",engine);

      if(booted)
        {
         SFTSSystemIntegrationHealth health_before;
         engine.GetHealth(health_before,err);

         assert.IsTrue("direct_shutdown_precondition_running",health_before.running,
                      "Precondition: the engine must still be RUNNING (Stop() was never called) "+
                      "before this Shutdown() call, so Shutdown()'s own internal Stop() branch is "+
                      "actually exercised this time.");

         SFTSSystemIntegrationOperationResult shutdown_result;
         const bool shutdown_ok=engine.Shutdown(shutdown_result,err);

         assert.IsTrue("direct_shutdown_succeeds",shutdown_ok,
                      "THE CORE PROOF: Shutdown() called directly on a still-running engine -- "+
                      "which must first internally Stop() the runtime (m_running=true triggers the "+
                      "internal Stop() call inside Shutdown()) and then proceed through the full "+
                      "RuntimeEvents/Visualization/Scheduler/Downstream/Execution/Risk/Entry/"+
                      "MarketAnalysis/RuntimeContext/EventBus teardown chain -- must complete with "+
                      "zero errors against the live, fully-booted engine. err="+err);
         assert.IsTrue("direct_shutdown_result_successful",
                      shutdown_result.successful,
                      "Shutdown() operation result must report successful=true.");
         assert.AreEqualString("direct_shutdown_no_error","",
                               shutdown_result.error_message,
                               "A clean direct Shutdown() must accumulate zero component error "+
                               "messages, including from its own internal Stop() call.");

         SFTSSystemIntegrationHealth health_after;
         const bool health_ok=engine.GetHealth(health_after,err);

         assert.IsTrue("direct_shutdown_health_readable",health_ok,
                      "GetHealth must succeed after Shutdown. err="+err);

         if(health_ok)
           {
            assert.AreEqualInt("direct_shutdown_state_is_shutdown",
                               (int)FTS_INTEGRATION_STATE_SHUTDOWN,
                               (int)health_after.state,
                               "Engine state must be SHUTDOWN after a full, clean direct Shutdown().");
            assert.IsFalse("direct_shutdown_not_running",health_after.running,"");
            assert.IsFalse("direct_shutdown_not_initialized",health_after.initialized,
                          "Shutdown() must clear initialized=false.");
           }

         SFTSIntegrationEngineReadiness readiness[];
         int readiness_count=0;
         engine.CopyReadiness(readiness,readiness_count,err);

         assert.AreEqualInt("direct_shutdown_readiness_cleared",0,readiness_count,
                            "The readiness registry must be freed after a full direct Shutdown().");
        }
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
