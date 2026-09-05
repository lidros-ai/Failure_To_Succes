#property strict
#property script_show_confirm false

// Program 6, Phase 10 — unit tests for Liquidity's independently-callable validation logic.
//
// Honest scope limit, matching Program 5's own recorded constraint: CFTSLiquidityEngine's Configure()
// requires a heavier mandatory dependency graph (MarketData/Indicator/Timeframe/MarketStructure
// engines) than FVG/MarketContext, and CFTSTimeframeEngine's own lifecycle remains not fully mapped
// (Program 2 Phase 12). A true engine-isolated test for the full engine is deferred for the same
// reason. What IS directly testable -- the standalone validation free functions and config struct --
// is exercised here for real.

#include <Failure_To_Success/Tests/Framework/FTS_TestResultReporter.mqh>
#include <Failure_To_Success/Liquidity/FTS_LiquidityEngine.mqh>

SFTSLiquidityPool BuildValidPool()
  {
   SFTSLiquidityPool pool;
   pool.Reset();
   pool.pool_id=1;
   pool.symbol=_Symbol;
   pool.timeframe=PERIOD_H1;
   pool.side=FTS_LIQUIDITY_BUY_SIDE;
   pool.source_type=FTS_LIQUIDITY_SOURCE_EQUAL_HIGH;
   pool.scope=FTS_LIQUIDITY_EXTERNAL;
   pool.state=FTS_LIQUIDITY_POOL_ACTIVE;
   pool.strength=FTS_LIQUIDITY_STRENGTH_MODERATE;
   pool.level=1.1000;
   pool.zone_low=1.0995;
   pool.zone_high=1.1005;
   pool.score=50.0;
   pool.creation_time=D'2020.01.01 00:00';
   pool.creation_shift=5;
   pool.age_bars=5;
   pool.touch_count=0;
   pool.source_count=1;
   pool.untouched=true;
   pool.active=true;
   pool.valid=true;

   pool.primary_source.Reset();
   pool.primary_source.source_time=D'2020.01.01 00:00';
   pool.primary_source.timeframe=PERIOD_H1;
   pool.primary_source.source_shift=5;
   pool.primary_source.source_price=1.1000;
   pool.primary_source.source_type=FTS_LIQUIDITY_SOURCE_EQUAL_HIGH;
   pool.primary_source.confirmed=true;
   pool.primary_source.valid=true;

   return(pool);
  }

SFTSLiquiditySweep BuildValidSweep(const ulong pool_id)
  {
   SFTSLiquiditySweep sweep;
   sweep.Reset();
   sweep.event_id=1;
   sweep.pool_id=pool_id;
   sweep.symbol=_Symbol;
   sweep.timeframe=PERIOD_H1;
   sweep.swept_side=FTS_LIQUIDITY_BUY_SIDE;
   sweep.event_type=FTS_LIQUIDITY_EVENT_SWEEP;
   sweep.confirmation_mode=FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE;
   sweep.event_time=D'2020.01.01 05:00';
   sweep.event_bar_shift=1;
   sweep.pool_level=1.1000;
   sweep.penetration_price=1.1010;
   sweep.rejection_close=1.0998;
   sweep.penetration_distance=0.0010;
   sweep.rejection_distance=0.0002;
   sweep.wick_crossed=true;
   sweep.close_crossed=false;
   sweep.closed_back_inside=true;
   sweep.structure_confirmed=true;
   sweep.confirmed=true;
   sweep.valid=true;
   return(sweep);
  }

void OnStart()
  {
   CFTSTestAssert assert("FTS_Test_Liquidity_Validation");
   string error_message="";

   // SFTSLiquidityEngineConfig -- defaults must validate clean, and the safest confirmation policy
   // must be the shipped default (re-verifying Phase 04's own finding directly).
   SFTSLiquidityEngineConfig config;
   config.SetDefaults();
   assert.IsTrue("default_config_validates_clean",config.Validate(error_message),error_message);
   assert.IsTrue("confirmation_mode_defaults_to_close_and_structure",
                config.confirmation_mode==FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE);
   assert.IsFalse("wick_only_sweeps_disallowed_by_default",config.allow_wick_only_sweeps);

   // FTSValidateLiquidityPool -- a well-formed pool validates.
   SFTSLiquidityPool valid_pool=BuildValidPool();
   assert.IsTrue("valid_pool_passes",FTSValidateLiquidityPool(valid_pool,error_message),error_message);

   // A pool whose level lies outside its own zone must be rejected.
   SFTSLiquidityPool out_of_zone_pool=BuildValidPool();
   out_of_zone_pool.level=1.2000;
   assert.IsFalse("pool_level_outside_zone_rejected",
                 FTSValidateLiquidityPool(out_of_zone_pool,error_message));

   // A pool with an inverted zone (low > high) must be rejected.
   SFTSLiquidityPool inverted_zone_pool=BuildValidPool();
   inverted_zone_pool.zone_low=1.1010;
   inverted_zone_pool.zone_high=1.0990;
   assert.IsFalse("inverted_zone_rejected",
                 FTSValidateLiquidityPool(inverted_zone_pool,error_message));

   // FTSValidateLiquiditySweep -- a well-formed sweep validates.
   SFTSLiquiditySweep valid_sweep=BuildValidSweep(valid_pool.pool_id);
   assert.IsTrue("valid_sweep_passes",FTSValidateLiquiditySweep(valid_sweep,error_message),error_message);

   CFTSTestResultReporter reporter;
   string report_error="";
   reporter.Report(assert,report_error);
  }
