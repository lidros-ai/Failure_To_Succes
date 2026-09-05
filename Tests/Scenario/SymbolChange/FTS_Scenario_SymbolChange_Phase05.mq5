#property strict
#property script_show_confirm false

// Program 20, Phase 05 -- symbol/timeframe-change audit for Integration/FTS_SystemIntegrationEngine.mqh.
// Acceptance criterion (PGM-20-system-integration.md): "Constructed symbol/timeframe-change scenarios
// re-synchronize correctly with no stale state."
//
// Significant scope finding, confirmed by the user (2026-08-02, "Refine to test full restart cleanliness"
// -- Recommended option): a grep across the entire 23,262-line Integration engine found ZERO
// symbol/timeframe-change handling code (no OnSymbolChange, no ChangeTimeframe, nothing), and the root
// EA's OnDeinit(reason) treats every deinit reason identically -- it never special-cases
// REASON_CHARTCHANGE. This matches standard MT5 platform behavior: changing a chart's symbol or
// timeframe while an EA is attached causes MetaTrader to fully unload and reconstruct the EA's program
// (OnDeinit then a fresh OnInit with the new symbol/timeframe) -- there is no "live re-sync while
// running" mechanism in this architecture, and none is needed, because MQL5 reconstructs every global
// object (including the engine itself) from scratch on program reload. There is therefore no way for a
// C++-object-level field to carry stale state across a symbol/timeframe-driven restart -- confirmed by a
// direct grep finding ZERO `static` class members anywhere in FTS_SystemIntegrationEngine.mqh (the only
// mechanism that could leak state across otherwise-independent object instances).
//
// SECOND finding, discovered empirically during this phase's first two real-execution attempts: Market
// Data's startup binding is coupled not only to the chart's live Period() (confirmed in Phase 03 -- an
// engine configured with an explicit timeframe other than the chart's own fails closed with "Runtime
// Context timeframe ... does not match Market Data timeframe ...") but ALSO to the chart's live
// ChartSymbol()/_Symbol. A real attempt to construct a second engine instance configured with a different,
// fully-synchronized, real broker symbol failed the exact same way: "Runtime Context symbol 'X' does not
// match Market Data symbol 'Y'." This means BOTH dimensions of "symbol/timeframe change" are, for this
// architecture, achievable only via an actual MT5-driven chart symbol/period change and full program
// reload -- never by constructing a differently-configured engine instance against a fixed chart. A script
// cannot change the live chart's own symbol or period out from under itself mid-run.
//
// Given that constraint, the achievable, honest real-execution proof of "no stale state across a
// symbol/timeframe-driven restart" is: two INDEPENDENT engine instances, each using the chart's own live
// _Symbol/_Period (the only combination realizable in a single script run), constructed and torn down
// sequentially, prove that a fresh instance boots cleanly with zero cross-contamination from a prior
// instance that already ran and shut down on the identical symbol/timeframe -- exactly the pattern MT5
// itself performs on every restart, including a symbol/timeframe-driven one. This is the full achievable
// real-execution proof for this criterion under this architecture; the limitation is recorded honestly
// rather than worked around with an artificial construction that the real engine legitimately rejects.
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
   CFTSTestAssert assert("FTS_Scenario_SymbolChange_Phase05");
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
                      "before any restart, symbol/timeframe-driven or otherwise) must shut down "+
                      "cleanly. err="+err);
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
                   "reconstructs on every restart (including a symbol/timeframe-driven one), must "+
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
            assert.IsTrue("instance_b_symbol_synchronized",
                         health_b.symbol_synchronized,
                         "Instance B must report its own symbol as synchronized.");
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
