#property strict
#property script_show_confirm false

// Program 5, Phase 10 — unit tests for Market Structure's independently-callable validation logic.
//
// Honest scope limit, recorded not glossed over: CFTSMarketStructureEngine::Configure() requires
// non-NULL CFTSRuntimeContext, CFTSMarketDataEngine, CFTSIndicatorEngine, AND CFTSTimeframeEngine
// pointers -- a materially heavier dependency graph than FVG/MarketContext (Program 1/2), and
// CFTSTimeframeEngine's own CFTSModule-based lifecycle was already documented (Program 2 Phase 12) as
// not fully mapped. A true engine-isolated or integration test for the full engine is deferred for the
// same reason. What IS directly testable without that dependency graph -- the standalone validation
// free functions and config struct -- is exercised here for real.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/MarketStructure/FTS_MarketStructureEngine.mqh>

SFTSSwingPoint BuildValidSwingPoint()
  {
   SFTSSwingPoint point;
   point.Reset();
   point.time=D'2020.01.01 00:00';
   point.confirmation_time=D'2020.01.01 03:00';
   point.timeframe=PERIOD_H1;
   point.shift=5;
   point.confirmation_shift=2;
   point.price=1.1000;
   point.type=FTS_SWING_HIGH;
   point.ownership=FTS_PIVOT_OWNER_SWING;
   point.classification=FTS_STRUCTURE_HH;
   point.confirmed=true;
   point.valid=true;
   return(point);
  }

SFTSStructureBreakEvent BuildValidBreakEvent()
  {
   SFTSStructureBreakEvent event;
   event.Reset();
   event.symbol=_Symbol;
   event.timeframe=PERIOD_H1;
   event.break_type=FTS_BREAK_BOS;
   event.direction=FTS_BREAK_DIRECTION_BULLISH;
   event.ownership=FTS_PIVOT_OWNER_SWING;
   event.previous_trend=FTS_TREND_BULLISH;
   event.resulting_trend=FTS_TREND_BULLISH;
   event.broken_swing=BuildValidSwingPoint();
   event.break_time=D'2020.01.01 05:00';
   event.break_bar_shift=1;
   event.broken_level=1.1000;
   event.confirmation_price=1.1050;
   event.penetration_distance=0.0050;
   event.close_confirmed=true;
   event.wick_confirmed=true;
   event.confirmed=true;
   event.valid=true;

   event.geometry.Reset();
   event.geometry.geometry_type=FTS_STRUCTURE_GEOMETRY_BOS_LINE;
   event.geometry.direction=FTS_BREAK_DIRECTION_BULLISH;
   event.geometry.ownership=FTS_PIVOT_OWNER_SWING;
   event.geometry.anchor_time_1=D'2020.01.01 04:00';
   event.geometry.anchor_time_2=D'2020.01.01 05:00';
   event.geometry.anchor_price_1=1.1000;
   event.geometry.anchor_price_2=1.1000;
   event.geometry.label_price=1.1000;
   event.geometry.label_text="BOS";
   event.geometry.object_key="FTS_TEST_FIXTURE_BREAK_GEOMETRY";
   event.geometry.horizontal=true;
   event.geometry.immutable=true;
   event.geometry.valid=true;

   return(event);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_MarketStructure_Validation");
   string error_message="";

   // SFTSMarketStructureConfig -- defaults must validate clean.
   SFTSMarketStructureConfig config;
   config.SetDefaults();
   assert.IsTrue("default_config_validates_clean",config.Validate(error_message),error_message);

   // Phase 02's own finding, re-verified directly: use_close_confirmation defaults true.
   assert.IsTrue("use_close_confirmation_defaults_true",config.use_close_confirmation);

   // FTSValidateSwingPoint -- a well-formed swing point validates.
   SFTSSwingPoint valid_swing=BuildValidSwingPoint();
   assert.IsTrue("valid_swing_point_passes",FTSValidateSwingPoint(valid_swing,error_message),error_message);

   // A swing point confirmed before its own pivot time must be rejected.
   SFTSSwingPoint backwards_swing=BuildValidSwingPoint();
   backwards_swing.confirmation_time=backwards_swing.time-3600;
   assert.IsFalse("swing_point_confirmed_before_pivot_time_rejected",
                 FTSValidateSwingPoint(backwards_swing,error_message));

   // FTSValidateStructureBreakEvent -- a well-formed break event validates.
   SFTSStructureBreakEvent valid_event=BuildValidBreakEvent();
   assert.IsTrue("valid_break_event_passes",
                FTSValidateStructureBreakEvent(valid_event,error_message),error_message);

   // Phase 03's classification-mutual-exclusivity contract, re-verified directly: a bullish break
   // recorded against a swing LOW (not a HIGH) must be rejected -- bullish breaks only make sense
   // against a broken swing high.
   SFTSStructureBreakEvent wrong_swing_type_event=BuildValidBreakEvent();
   wrong_swing_type_event.broken_swing.type=FTS_SWING_LOW;
   assert.IsFalse("bullish_break_against_swing_low_rejected",
                 FTSValidateStructureBreakEvent(wrong_swing_type_event,error_message));

   // Phase 02's own finding, re-verified directly: an event with neither confirmation flag set must
   // be rejected -- there is no such thing as an unconfirmed break.
   SFTSStructureBreakEvent no_confirmation_event=BuildValidBreakEvent();
   no_confirmation_event.close_confirmed=false;
   no_confirmation_event.wick_confirmed=false;
   assert.IsFalse("break_event_with_no_confirmation_mode_rejected",
                 FTSValidateStructureBreakEvent(no_confirmation_event,error_message));

   // Mismatched ownership between the break event and its own broken swing must be rejected.
   SFTSStructureBreakEvent mismatched_ownership_event=BuildValidBreakEvent();
   mismatched_ownership_event.broken_swing.ownership=FTS_PIVOT_OWNER_INTERNAL;
   assert.IsFalse("mismatched_ownership_rejected",
                 FTSValidateStructureBreakEvent(mismatched_ownership_event,error_message));

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
