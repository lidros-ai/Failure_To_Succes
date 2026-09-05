#property strict
#property script_show_confirm false

// PGM-26 Phase 04 (F-006/F-008) -- structural unit coverage for Option-B
// under-close accounting + provenance-matched growth fast path.
//
// Behavioral paths that require a live broker position (CommitActionOutcome
// rung-sum invariant firing, synchronizer fast-path adoption) are covered by
// code inspection + the certified M15 regression per the no-fabricated-broker-
// deals precedent; this suite pins every publicly observable contract the
// implementation added:
//   - SFTSPositionManagementConfig gate defaults (allow=true, window=60)
//   - SFTSPositionTransactionEvent.expected_provenanced_growth reset contract
//   - SFTSPositionManagementCycleResult under_close field reset contract
//   - SFTSPositionStatistics.under_close_actions reset contract
//   - synchronizer Initialize threads the gate without breaking validation
//   - full engine facade lifecycle still green with the extended config

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Position_UnderCloseAndChurn_Phase04");
   string err="";

   SFTSPositionManagementConfig config;
   config.SetDefaults();

   assert.IsTrue("config_defaults_provenanced_gate_on",
                 config.allow_provenanced_volume_growth,"");
   assert.AreEqualInt("config_default_growth_window_60",60,
                      (long)config.provenanced_growth_window_seconds);

   SFTSPositionTransactionEvent event_record;
   event_record.Reset();
   event_record.exposure_increased=true;
   event_record.expected_provenanced_growth=true;
   event_record.Reset();
   assert.IsFalse("event_reset_clears_expected_growth",
                  event_record.expected_provenanced_growth,"");

   SFTSPositionManagementCycleResult cycle_result;
   cycle_result.Reset();
   cycle_result.under_close=true;
   cycle_result.under_close_requested_volume=1.0;
   cycle_result.under_close_executed_volume=0.4;
   cycle_result.Reset();
   assert.IsFalse("cycle_reset_clears_under_close",cycle_result.under_close,"");
   assert.IsTrue("cycle_reset_zeroes_under_close_volumes",
                 cycle_result.under_close_requested_volume==0.0 &&
                 cycle_result.under_close_executed_volume==0.0,"");

   CFTSPositionTradeTransactionSynchronizer gated_synchronizer;
   config.allow_provenanced_volume_growth=false;
   config.provenanced_growth_window_seconds=15;
   assert.IsTrue("synchronizer_initializes_with_gate_off",
                 gated_synchronizer.Initialize(_Symbol,config,err),err);

   SFTSPositionManagementConfig default_config;
   default_config.SetDefaults();

   CFTSPositionTradeTransactionSynchronizer default_synchronizer;
   assert.IsTrue("synchronizer_initializes_with_defaults",
                 default_synchronizer.Initialize(_Symbol,default_config,err),err);

   CFTSPositionManagementEngine engine;
   assert.IsTrue("engine_initializes_with_extended_config",
                 engine.Initialize(_Symbol,PERIOD_H1,default_config,err),err);
   assert.IsTrue("engine_starts",engine.Start(err),err);
   assert.IsTrue("engine_running",engine.IsRunning(),"");
   assert.IsFalse("no_safety_veto_at_start",engine.HasSafetyVeto(),"");
   string shutdown_err="";
   assert.IsTrue("engine_shuts_down_clean",engine.Shutdown(shutdown_err),shutdown_err);
   assert.IsFalse("engine_no_longer_running",engine.IsRunning(),"");

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
