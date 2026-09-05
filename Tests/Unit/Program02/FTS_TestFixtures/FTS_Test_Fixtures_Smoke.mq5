#property strict
#property script_show_confirm false

// Program 2, Phase 07 — deterministic fixtures smoke test.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Tests/Framework/FTS_TestFixtures.mqh>

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Fixtures_Smoke");

   SFTSTestFixtureWindow window=FTS_Fixture_ReferenceWindow_2020_01();
   assert.IsTrue("reference_window_start_before_end",window.start_time<window.end_time);
   assert.AreEqualString("reference_window_symbol_matches_chart",_Symbol,window.symbol);

   SFTSFairValueGapConfig config=FTS_Fixture_FVGConfig(_Symbol,(ENUM_TIMEFRAMES)_Period);
   string error_message="";
   bool valid=config.Validate(error_message);
   assert.IsTrue("fixture_fvg_config_is_valid",valid,error_message);

   SFTSFairValueGapConfig config_again=FTS_Fixture_FVGConfig(_Symbol,(ENUM_TIMEFRAMES)_Period);
   assert.AreEqualInt("fixture_fvg_config_reproducible_history_bars",
                      config.history_bars,config_again.history_bars);
   assert.AreEqualDouble("fixture_fvg_config_reproducible_min_quality_score",
                         config.minimum_quality_score,config_again.minimum_quality_score);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
