#property strict
#property script_show_confirm false

// Program 21, Phase 04 -- symbol/timeframe-change cleanup audit for
// Visualization/FTS_VisualizationEngine.mqh.
// Acceptance criterion (PGM-21-visualization-dashboard.md): "Constructed symbol/timeframe-change
// scenarios leave no orphaned objects."
//
// Program 20 Phase 05 established, by direct code read and real execution, that this whole
// architecture (Integration and everything it owns, including Visualization) has no in-process
// symbol/timeframe re-synchronization mechanism -- a symbol or timeframe change is handled exclusively
// via MT5's own full EA unload/reload (OnDeinit then a fresh OnInit). A script cannot change the live
// chart's own symbol or period out from under itself mid-run, so the achievable, honest real-execution
// proof for this criterion -- exactly as Program 20 Phase 05 established for Integration -- is: prove
// that Shutdown() genuinely leaves zero orphaned chart objects at the TERMINAL level (not just the
// engine's own internal registry), so that whatever MT5 reconstructs after a reload starts from a
// verifiably clean chart, and that the freshly-reconstructed instance itself starts with an empty
// registry and renders correctly with no cross-instance contamination.
//
// Direct code read (Phase 01) already confirmed Shutdown()'s cleanup chain: Stop() (if running) ->
// ClearAll() (deletes every registered object, then calls CleanupOrphanedOwnedObjects() -- a full
// chart-level ObjectsTotal() scan for anything with the engine's own prefix not in the registry) ->
// PurgeForbiddenLegacyRendererObjects() (another full chart-level scan). This test proves that chain
// empirically: it counts real chart objects with a dedicated test-only prefix directly via ObjectsTotal(),
// independent of the engine's own bookkeeping, both after Shutdown() and after a second, brand-new
// instance boots.
//
// This is a real-terminal test: it constructs and drives two independent, real CFTSVisualizationEngine
// instances against the live chart, creating and then verifying deletion of real chart objects. It
// performs no trading of any kind.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Visualization/FTS_VisualizationEngine.mqh>

#define P21P04_PREFIX "FTS_P21S4"

//+------------------------------------------------------------------+
//| Count real chart objects on the active chart with our prefix.    |
//+------------------------------------------------------------------+
int CountPrefixedChartObjects()
  {
   const long chart_id=ChartID();
   const int total=ObjectsTotal(chart_id,0,-1);
   int count=0;

   for(int index=0;index<total;index++)
     {
      const string object_name=ObjectName(chart_id,index,0,-1);

      if(StringFind(object_name,P21P04_PREFIX)==0)
         count++;
     }

   return(count);
  }

//+------------------------------------------------------------------+
//| Build one valid, minimal Market Analysis snapshot with a single  |
//| active, displayable Swing-High structure marker.                 |
//+------------------------------------------------------------------+
void BuildMarketAnalysis(
   const ulong analysis_id,
   const double marker_price,
   SFTSVisualizationMarketAnalysis &analysis)
  {
   analysis.Reset();

   analysis.analysis_id=analysis_id;
   analysis.symbol=_Symbol;
   analysis.timeframe=_Period;
   analysis.closed_bar_time=iTime(_Symbol,_Period,1);

   if(analysis.closed_bar_time<=0)
      analysis.closed_bar_time=TimeCurrent()-PeriodSeconds(_Period);

   analysis.bias=FTS_VISUALIZATION_ANALYSIS_NEUTRAL;
   analysis.analysis_complete=true;
   analysis.valid=true;

   analysis.structure_marker_count=1;
   analysis.structure_markers[0].Reset();
   analysis.structure_markers[0].marker_id=888001;
   analysis.structure_markers[0].structure_type=FTS_VISUALIZATION_STRUCTURE_SWING_HIGH;
   analysis.structure_markers[0].direction=FTS_VISUALIZATION_ANALYSIS_BEARISH;
   analysis.structure_markers[0].event_time=analysis.closed_bar_time;
   analysis.structure_markers[0].price=marker_price;
   analysis.structure_markers[0].active=true;
   analysis.structure_markers[0].valid=true;
   analysis.structure_markers[0].label="HH";
  }

void BuildRequest(
   const ulong context_id,
   SFTSVisualizationMarketAnalysis &analysis,
   SFTSVisualizationRendererRequest &request)
  {
   request.Reset();

   request.context_id=context_id;
   request.analysis_cycle_id=analysis.analysis_id;
   request.snapshot_generation=analysis.analysis_id;
   request.symbol=analysis.symbol;
   request.timeframe=analysis.timeframe;
   request.closed_bar_time=analysis.closed_bar_time;
   request.publication_time=analysis.closed_bar_time+1;
   request.context_fingerprint=
      StringFormat("P21P04_%I64u",context_id);

   request.snapshot_committed=true;
   request.market_analysis_available=true;
   request.valid=true;

   request.market_analysis=analysis;
  }

bool BootAndRender(
   CFTSTestAssert &assert,
   const string label_prefix,
   const ulong analysis_id,
   const double marker_price,
   CFTSVisualizationEngine &engine)
  {
   string err="";

   SFTSVisualizationConfig configuration;
   configuration.SetDefaults();
   configuration.object_prefix=P21P04_PREFIX;

   const bool configure_ok=engine.Configure(configuration,err);
   assert.IsTrue(label_prefix+"_configure_succeeds",configure_ok,
                "Configure must succeed. err="+err);

   const bool initialize_ok=engine.Initialize(err);
   assert.IsTrue(label_prefix+"_initialize_succeeds",initialize_ok,
                "Initialize must succeed after a valid Configure. err="+err);

   assert.AreEqualInt(label_prefix+"_registry_empty_after_initialize",
                      0,engine.ObjectCount(),
                      "A freshly-initialized instance must start with an empty object "+
                      "registry -- proving no cross-instance contamination.");

   const bool start_ok=engine.Start(err);
   assert.IsTrue(label_prefix+"_start_succeeds",start_ok,
                "Start must succeed after a fully initialized engine. err="+err);

   if(!configure_ok || !initialize_ok || !start_ok)
      return(false);

   SFTSVisualizationMarketAnalysis analysis;
   BuildMarketAnalysis(analysis_id,marker_price,analysis);

   SFTSVisualizationRendererRequest request;
   BuildRequest(analysis_id,analysis,request);

   SFTSVisualizationRenderResult result;
   const bool render_ok=engine.Render(request,result,err);

   assert.IsTrue(label_prefix+"_render_succeeds",render_ok,
                "Rendering one displayable structure marker must succeed. err="+err);

   return(render_ok);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Scenario_SymbolChangeRedraw_Phase04");
   string err="";

   const int prefixed_objects_before_test=CountPrefixedChartObjects();

   assert.AreEqualInt("no_leftover_test_objects_before_start",
                      0,prefixed_objects_before_test,
                      "No chart objects with this test's dedicated prefix should exist "+
                      "before this test begins.");

//+------------------------------------------------------------------+
//| Instance A -- boot, render, then Shutdown (simulates the "old"   |
//| pre-reload instance MT5 tears down on any restart).              |
//+------------------------------------------------------------------+
     {
      CFTSVisualizationEngine engine_a;

      double base_price=SymbolInfoDouble(_Symbol,SYMBOL_BID);
      if(!MathIsValidNumber(base_price) || base_price<=0.0)
         base_price=1.0;

      const bool rendered_a=
         BootAndRender(assert,"instance_a",7001,base_price+0.0010,engine_a);

      if(rendered_a)
        {
         const int chart_objects_while_running=
            CountPrefixedChartObjects();

         assert.IsTrue("instance_a_created_real_chart_objects",
                      chart_objects_while_running>0,
                      "At least one real chart object with the test prefix must exist on "+
                      "the terminal while Instance A is running.");
        }

      string shutdown_error="";
      const bool shutdown_ok=engine_a.Shutdown(shutdown_error);

      assert.IsTrue("instance_a_shutdown_succeeds",shutdown_ok,
                   "Instance A must shut down cleanly. err="+shutdown_error);

      const int chart_objects_after_shutdown=
         CountPrefixedChartObjects();

      assert.AreEqualInt(
         "THE_CORE_PROOF_zero_orphaned_objects_after_shutdown",
         0,
         chart_objects_after_shutdown,
         "After Shutdown(), ZERO real chart objects with this engine's prefix may remain on "+
         "the terminal -- verified directly via ObjectsTotal(), independent of the engine's "+
         "own internal bookkeeping. This is the state MT5's own reload must find the chart "+
         "in after a symbol/timeframe-driven restart.");
     }

//+------------------------------------------------------------------+
//| Instance B -- a brand-new object, simulating what MT5 reconstructs|
//| after a symbol/timeframe-driven restart.                        |
//+------------------------------------------------------------------+
     {
      CFTSVisualizationEngine engine_b;

      double base_price=SymbolInfoDouble(_Symbol,SYMBOL_BID);
      if(!MathIsValidNumber(base_price) || base_price<=0.0)
         base_price=1.0;

      const bool rendered_b=
         BootAndRender(assert,"instance_b",7002,base_price+0.0025,engine_b);

      assert.IsTrue("instance_b_boots_and_renders_clean_after_instance_a",
                   rendered_b,
                   "THE CORE PROOF: a brand-new engine instance, simulating the fresh object "+
                   "MT5 reconstructs on every restart (including a symbol/timeframe-driven "+
                   "one), must Configure/Initialize/Start/Render cleanly -- with no "+
                   "cross-instance contamination from Instance A, which already ran and shut "+
                   "down cleanly above.");

      string shutdown_error_b="";
      const bool shutdown_ok_b=engine_b.Shutdown(shutdown_error_b);

      assert.IsTrue("instance_b_shutdown_succeeds",shutdown_ok_b,
                   "Instance B must also shut down cleanly. err="+shutdown_error_b);

      const int chart_objects_after_instance_b=
         CountPrefixedChartObjects();

      assert.AreEqualInt("zero_orphaned_objects_after_instance_b_shutdown",
                         0,
                         chart_objects_after_instance_b,
                         "After Instance B's own Shutdown(), the chart must again be "+
                         "completely clean of this test's prefixed objects.");
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
