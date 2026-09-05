#property strict
#property script_show_confirm false

// Program 20, Phase 05 -- symbol/timeframe-change audit for Integration/FTS_SystemIntegrationEngine.mqh.
// Acceptance criterion (PGM-20-system-integration.md): "Constructed symbol/timeframe-change scenarios
// re-synchronize correctly with no stale state."
//
// This is the timeframe-dimension twin of Tests/Scenario/SymbolChange/FTS_Scenario_SymbolChange_Phase05.mq5
// -- see that file's header comment for the full scope-finding narrative confirmed by the user
// (2026-08-02, "Refine to test full restart cleanliness" -- Recommended option). Summary: this
// architecture has no "live re-sync while running" mechanism for either symbol or timeframe changes --
// both are handled exclusively via MT5's own platform-level full EA unload/reload (OnDeinit then a fresh
// OnInit), confirmed by (a) zero symbol/timeframe-change handling code anywhere in the 23,262-line
// Integration engine, (b) the root EA's OnDeinit(reason) never special-casing REASON_CHARTCHANGE, and (c)
// zero `static` class members in the engine (ruling out any C++-object-level state leaking across
// independently-reconstructed instances).
//
// Directly relevant to THIS file: Phase 03 already confirmed, and this phase's own first real-execution
// attempt (see SymbolChange's header) re-confirmed for symbol as well, that Market Data's startup binding
// is coupled to the chart's own live Period()/ChartSymbol() -- an engine configured with an explicit
// timeframe other than the chart's own live period fails closed ("Runtime Context timeframe ... does not
// match Market Data timeframe ..."). A script cannot change the live chart's own period out from under
// itself mid-run, so a literal "construct two engines with two different timeframes against one fixed
// chart" scenario is not realizable -- the real engine correctly rejects it, which is itself confirmatory
// evidence that timeframe identity is derived from the live chart, not an arbitrary config value.
//
// The achievable, honest real-execution proof under this constraint: two INDEPENDENT engine instances,
// each using the chart's own live _Symbol/_Period (the only timeframe realizable in a single script run),
// constructed and torn down sequentially, prove a fresh instance boots cleanly with zero cross-
// contamination from a prior instance that already ran and shut down on the identical timeframe -- exactly
// the pattern MT5 itself performs on every restart, including a timeframe-driven one.
//
// This is a real-terminal test: it constructs and drives two independent, real CFTSSystemIntegrationEngine
// instances against the live connected terminal. It never places, modifies, or closes any broker position.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Integration/FTS_SystemIntegrationEngine.mqh>

//+------------------------------------------------------------------+
//| Boot a fresh engine to RUNNING for real on the chart's own       |
//| symbol/timeframe.                                                 |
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
   CFTSTestAssert assert("FTS_Scenario_TimeframeChange_Phase05");
   string err="";

//+------------------------------------------------------------------+
//| Instance A -- boot, run, then shut down (simulates the "old"     |
//| pre-restart engine that MT5 tears down).                         |
//+------------------------------------------------------------------+
     {
      CFTSSystemIntegrationEngine engine_a;

      const bool booted_a=BootEngine(assert,"instance_a_boot",engine_a);

      if(booted_a)
        {
         SFTSSystemIntegrationHealth health_a;
         const bool health_a_ok=engine_a.GetHealth(health_a,err);

         assert.IsTrue("instance_a_health_readable",health_a_ok,
                      "GetHealth must succeed for Instance A. err="+err);

         if(health_a_ok)
           {
            assert.AreEqualInt("instance_a_state_running",
                               (int)FTS_INTEGRATION_STATE_RUNNING,
                               (int)health_a.state,"");
           }

         SFTSSystemIntegrationOperationResult shutdown_result_a;
         const bool shutdown_a_ok=
            engine_a.Shutdown(shutdown_result_a,err);

         assert.IsTrue("instance_a_shutdown_succeeds",shutdown_a_ok,
                      "Instance A (the 'pre-restart' instance, simulating what MT5 tears down "+
                      "before any restart, timeframe-driven or otherwise) must shut down cleanly. "+
                      "err="+err);
         assert.AreEqualString("instance_a_shutdown_no_error","",
                               shutdown_result_a.error_message,"");
        }
     }

//+------------------------------------------------------------------+
//| Instance B -- a brand-new object, booted independently after A.  |
//+------------------------------------------------------------------+
     {
      CFTSSystemIntegrationEngine engine_b;

      const bool booted_b=BootEngine(assert,"instance_b_boot",engine_b);

      assert.IsTrue("instance_b_boots_clean_after_instance_a",booted_b,
                   "THE CORE PROOF: a brand-new engine instance, simulating the fresh object MT5 "+
                   "reconstructs on every restart (including a timeframe-driven one), must "+
                   "Configure/Initialize/Start cleanly -- with no cross-instance contamination from "+
                   "Instance A, which has already been independently constructed, run, and shut "+
                   "down above.");

      if(booted_b)
        {
         SFTSSystemIntegrationHealth health_b;
         const bool health_b_ok=engine_b.GetHealth(health_b,err);

         assert.IsTrue("instance_b_health_readable",health_b_ok,
                      "GetHealth must succeed for Instance B. err="+err);

         if(health_b_ok)
           {
            assert.AreEqualInt("instance_b_state_running",
                               (int)FTS_INTEGRATION_STATE_RUNNING,
                               (int)health_b.state,
                               "Instance B must reach RUNNING, proving no stale state from "+
                               "Instance A blocked its independent startup.");
           }

         SFTSIntegrationDependencyAudit audit_b;
         const bool audit_b_ok=engine_b.GetDependencyAudit(audit_b,err);

         assert.IsTrue("instance_b_dependency_audit_readable",audit_b_ok,
                      "GetDependencyAudit must succeed for Instance B. err="+err);

         if(audit_b_ok)
           {
            assert.AreEqualInt("instance_b_all_required_initialized_count",9,
                               audit_b.initialized_nodes,
                               "Instance B's own dependency graph must show all 9 nodes freshly "+
                               "initialized -- a completely independent, uncontaminated startup "+
                               "chain from Instance A's.");
            assert.IsTrue("instance_b_all_required_initialized_flag",
                         audit_b.all_required_initialized,"");
            assert.AreEqualInt("instance_b_zero_failed_nodes",0,
                               audit_b.failed_nodes,"");
           }

         SFTSIntegrationEngineReadiness readiness_b[];
         int readiness_count_b=0;
         engine_b.CopyReadiness(readiness_b,readiness_count_b,err);

         assert.AreEqualInt("instance_b_readiness_slot_count",17,readiness_count_b,"");

         SFTSSystemIntegrationOperationResult shutdown_result_b;
         string shutdown_err_b="";
         engine_b.Shutdown(shutdown_result_b,shutdown_err_b);
        }
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
