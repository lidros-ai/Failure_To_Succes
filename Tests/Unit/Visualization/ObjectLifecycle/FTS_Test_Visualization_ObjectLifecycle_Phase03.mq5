#property strict
#property script_show_confirm false

// Program 21, Phase 03 -- object lifecycle audit for Visualization/FTS_VisualizationEngine.mqh.
// Acceptance criterion (PGM-21-visualization-dashboard.md): "A repeated render cycle never accumulates
// duplicate objects." Certification requirement: unit test passes.
//
// Phase 01 established the object-lifecycle mechanism by direct code read: RegisterObject() (called by
// every Upsert* primitive) looks up an object by its deterministic name (prefix + role + sanitized
// logical key) first; if found, it verifies ownership and refreshes the existing registry record; only a
// genuinely new name allocates a new one. ValidateObjectRegistry() additionally hard-rejects duplicate
// names and duplicate (role, logical_key) pairs on every render's FinalizeObjectRegistry() pass.
//
// This test proves that mechanism by real execution: render the same committed Market Analysis context
// through the real, live CFTSVisualizationEngine three times in a row (once as a fresh render, once as an
// unchanged idempotent replay, once as an in-place update of the same marker's price) and prove the
// object count never grows past its first-render value and the registry never contains a duplicate name
// or a duplicate (role, logical_key) pair at any point.
//
// This is a real-terminal test: it constructs and drives the actual CFTSVisualizationEngine against the
// live chart, creating and then cleaning up real chart objects. It performs no trading of any kind.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Visualization/FTS_VisualizationEngine.mqh>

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
   analysis.structure_markers[0].marker_id=777001;
   analysis.structure_markers[0].structure_type=FTS_VISUALIZATION_STRUCTURE_SWING_HIGH;
   analysis.structure_markers[0].direction=FTS_VISUALIZATION_ANALYSIS_BEARISH;
   analysis.structure_markers[0].event_time=analysis.closed_bar_time;
   analysis.structure_markers[0].price=marker_price;
   analysis.structure_markers[0].active=true;
   analysis.structure_markers[0].valid=true;

   // A marker with no label falls through StructureMarkerText() to the raw "SH"/"SL" text,
   // which ShouldRenderStructureMarker() filters out by default (show_raw_swing_labels=false).
   // Label it as a significant swing (Higher High) so it is always displayable regardless of
   // that config default -- this is also more realistic test data.
   analysis.structure_markers[0].label="HH";
  }

//+------------------------------------------------------------------+
//| Build the full renderer request wrapping one Market Analysis     |
//| snapshot.                                                        |
//+------------------------------------------------------------------+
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
      StringFormat("LIFECYCLE_TEST_%I64u",context_id);

   request.snapshot_committed=true;
   request.market_analysis_available=true;
   request.valid=true;

   request.market_analysis=analysis;
  }

//+------------------------------------------------------------------+
//| Count duplicate names / duplicate (role,key) pairs in a copy of  |
//| the live object registry.                                       |
//+------------------------------------------------------------------+
void CountDuplicates(
   SFTSVisualizationObjectRecord &records[],
   const int record_count,
   int &duplicate_name_count,
   int &duplicate_ownership_count)
  {
   duplicate_name_count=0;
   duplicate_ownership_count=0;

   for(int i=0;i<record_count;i++)
     {
      for(int j=i+1;j<record_count;j++)
        {
         if(records[i].object_name==records[j].object_name)
            duplicate_name_count++;

         if(records[i].role==records[j].role &&
            records[i].logical_key==records[j].logical_key)
            duplicate_ownership_count++;
        }
     }
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Visualization_ObjectLifecycle_Phase03");
   string err="";

   CFTSVisualizationEngine engine;

   SFTSVisualizationConfig configuration;
   configuration.SetDefaults();
   configuration.object_prefix="FTS_P21LC";

   const bool configure_ok=engine.Configure(configuration,err);
   assert.IsTrue("configure_succeeds",configure_ok,
                "Configure must succeed with a default-valid configuration. err="+err);

   const bool initialize_ok=engine.Initialize(err);
   assert.IsTrue("initialize_succeeds",initialize_ok,
                "Initialize must succeed after a valid Configure. err="+err);

   const bool start_ok=engine.Start(err);
   assert.IsTrue("start_succeeds",start_ok,
                "Start must succeed after a fully initialized engine. err="+err);

   if(configure_ok && initialize_ok && start_ok)
     {
      double base_price=SymbolInfoDouble(_Symbol,SYMBOL_BID);
      if(!MathIsValidNumber(base_price) || base_price<=0.0)
         base_price=1.0;

      // --- Render #1: fresh render of a brand-new committed context. ---
      SFTSVisualizationMarketAnalysis analysis_1;
      BuildMarketAnalysis(9001,base_price+0.0010,analysis_1);

      SFTSVisualizationRendererRequest request_1;
      BuildRequest(1,analysis_1,request_1);

      SFTSVisualizationRenderResult result_1;
      const bool render_1_ok=engine.Render(request_1,result_1,err);

      assert.IsTrue("render_1_succeeds",render_1_ok,
                   "The first render of a valid committed context must succeed. err="+err);
      assert.IsTrue("render_1_result_successful",result_1.successful,"");
      assert.IsTrue("render_1_market_analysis_processed",
                   result_1.market_analysis_processed,"");

      const int count_after_render_1=engine.ObjectCount();

      assert.IsTrue("count_after_render_1_positive",count_after_render_1>0,
                   "At least one chart object must exist after rendering one displayable "+
                   "structure marker.");

      SFTSVisualizationObjectRecord records_1[];
      int record_count_1=0;
      engine.CopyObjectRegistry(records_1,record_count_1,err);

      int dup_names_1=0,dup_ownership_1=0;
      CountDuplicates(records_1,record_count_1,dup_names_1,dup_ownership_1);

      assert.AreEqualInt("render_1_zero_duplicate_names",0,dup_names_1,"");
      assert.AreEqualInt("render_1_zero_duplicate_ownership",0,dup_ownership_1,"");
      assert.AreEqualInt("render_1_registry_matches_object_count",
                         count_after_render_1,record_count_1,"");

      // --- Render #2: an IDENTICAL re-render (idempotent replay). ---
      SFTSVisualizationMarketAnalysis analysis_2;
      BuildMarketAnalysis(9001,base_price+0.0010,analysis_2);

      SFTSVisualizationRendererRequest request_2;
      BuildRequest(2,analysis_2,request_2);

      SFTSVisualizationRenderResult result_2;
      const bool render_2_ok=engine.Render(request_2,result_2,err);

      assert.IsTrue("render_2_succeeds",render_2_ok,
                   "An identical idempotent re-render must succeed. err="+err);

      const int count_after_render_2=engine.ObjectCount();

      assert.AreEqualInt("THE_CORE_PROOF_no_growth_on_identical_rerender",
                         count_after_render_1,
                         count_after_render_2,
                         "A repeated render of an IDENTICAL committed context must NEVER "+
                         "accumulate duplicate objects -- the object count must stay exactly "+
                         "the same.");

      SFTSVisualizationObjectRecord records_2[];
      int record_count_2=0;
      engine.CopyObjectRegistry(records_2,record_count_2,err);

      int dup_names_2=0,dup_ownership_2=0;
      CountDuplicates(records_2,record_count_2,dup_names_2,dup_ownership_2);

      assert.AreEqualInt("render_2_zero_duplicate_names",0,dup_names_2,"");
      assert.AreEqualInt("render_2_zero_duplicate_ownership",0,dup_ownership_2,"");

      // --- Render #3: an in-place UPDATE (same marker_id, new price). ---
      SFTSVisualizationMarketAnalysis analysis_3;
      BuildMarketAnalysis(9002,base_price+0.0025,analysis_3);

      SFTSVisualizationRendererRequest request_3;
      BuildRequest(3,analysis_3,request_3);

      SFTSVisualizationRenderResult result_3;
      const bool render_3_ok=engine.Render(request_3,result_3,err);

      assert.IsTrue("render_3_succeeds",render_3_ok,
                   "An updated re-render (same marker identity, new price) must succeed. "+
                   "err="+err);

      const int count_after_render_3=engine.ObjectCount();

      assert.AreEqualInt("no_growth_on_in_place_update",
                         count_after_render_1,
                         count_after_render_3,
                         "Updating the SAME marker's price must update its existing chart "+
                         "object in place, not create an additional one -- the object count "+
                         "must still stay exactly the same.");

      SFTSVisualizationObjectRecord records_3[];
      int record_count_3=0;
      engine.CopyObjectRegistry(records_3,record_count_3,err);

      int dup_names_3=0,dup_ownership_3=0;
      CountDuplicates(records_3,record_count_3,dup_names_3,dup_ownership_3);

      assert.AreEqualInt("render_3_zero_duplicate_names",0,dup_names_3,"");
      assert.AreEqualInt("render_3_zero_duplicate_ownership",0,dup_ownership_3,"");

      // Deterministic naming: the marker's object name must be identical across all three
      // renders (same role + same logical key derived from the same marker_id).
      if(record_count_1>0 && record_count_3>0)
        {
         bool found_matching_name=false;

         for(int i=0;i<record_count_1;i++)
           {
            for(int j=0;j<record_count_3;j++)
              {
               if(records_1[i].role==FTS_VISUALIZATION_OBJECT_STRUCTURE_MARKER &&
                  records_3[j].role==FTS_VISUALIZATION_OBJECT_STRUCTURE_MARKER &&
                  records_1[i].object_name==records_3[j].object_name)
                 {
                  found_matching_name=true;
                  break;
                 }
              }
           }

         assert.IsTrue("deterministic_naming_stable_across_renders",
                      found_matching_name,
                      "The same logical marker must resolve to the exact same deterministic "+
                      "object name across independent render calls.");
        }

      // Cleanup: shut down with delete_objects_on_shutdown (default true) so this test leaves
      // no chart objects behind.
      string shutdown_error="";
      const bool shutdown_ok=engine.Shutdown(shutdown_error);

      assert.IsTrue("shutdown_succeeds",shutdown_ok,
                   "Shutdown must succeed and remove all owned chart objects. err="+shutdown_error);
     }

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
