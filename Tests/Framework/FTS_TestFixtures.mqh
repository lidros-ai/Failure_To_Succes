#ifndef __FTS_TEST_FIXTURES_MQH__
#define __FTS_TEST_FIXTURES_MQH__

#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>

// Program 2, Phase 07 — deterministic fixtures and test data.
//
// This codebase's engines pull bar data directly from the terminal's history cache (see
// Tests/README.md's "Engine-isolated test pattern" section) rather than accepting injected OHLC
// arrays. Genuine determinism therefore comes from pinning a fixed, strictly-historical time window
// on a real symbol/timeframe -- once a bar has closed, its OHLC values are immutable in the terminal's
// cache, so repeated CopyRates() calls against the same fixed window return byte-identical data. This
// is a deliberate, evidence-based adaptation of "deterministic fixture" to what MQL5 actually allows,
// not synthetic canned OHLC arrays passed into an engine (which no engine here accepts).

struct SFTSTestFixtureWindow
  {
   string          symbol;
   ENUM_TIMEFRAMES timeframe;
   datetime        start_time;
   datetime        end_time;
  };

// A fixed, strictly-historical reference window: 2020-01-01 through 2020-02-01 on the current chart's
// symbol/period. Chosen because it is guaranteed closed for any account regardless of when a test
// runs, and one calendar month is enough bars for FVG-style detection on H1 and above without being
// so large a first-time history download becomes impractical.
SFTSTestFixtureWindow FTS_Fixture_ReferenceWindow_2020_01()
  {
   SFTSTestFixtureWindow window;
   window.symbol     = _Symbol;
   window.timeframe  = (ENUM_TIMEFRAMES)_Period;
   window.start_time = D'2020.01.01 00:00';
   window.end_time   = D'2020.02.01 00:00';
   return(window);
  }

// A fixed seed value every fixture/regression test in this project reuses, so that any test needing
// a reproducible pseudo-random or synthetic identifier does not each invent its own magic number.
#define FTS_TEST_FIXTURE_SEED 42

// A fixed prefix every test-generated fingerprint/identifier must use, so fixture-originated data can
// never collide with (or be mistaken for) a real production fingerprint during a shared test run.
#define FTS_TEST_FIXTURE_FINGERPRINT_PREFIX "FTS_TEST_FIXTURE_"

// A canned, deterministic Fair Value Gap engine configuration: every field explicitly set (not left to
// symbol-dependent SetDefaults() values), so the same fixture produces the same configuration on every
// run regardless of which symbol/period a test happens to attach to.
SFTSFairValueGapConfig FTS_Fixture_FVGConfig(const string symbol,const ENUM_TIMEFRAMES timeframe)
  {
   SFTSFairValueGapConfig config;
   config.SetDefaults();

   config.enabled                                 = true;
   config.symbol                                  = symbol;
   config.timeframe                               = timeframe;
   config.history_bars                            = 500;
   config.threshold_lookback_bars                 = 50;
   config.maximum_age_bars                        = 200;
   config.minimum_gap_points                      = 0;
   config.detect_bullish                          = true;
   config.detect_bearish                          = true;
   config.use_automatic_threshold                 = true;
   config.require_middle_candle_displacement      = true;
   config.invalidate_on_full_fill                 = true;
   config.expire_old_zones                        = true;
   config.preserve_terminal_zones                 = true;
   config.publish_events                          = true;
   config.fill_mode                               = FTS_FVG_FILL_BY_WICK;
   config.geometry_mode                           = FTS_FVG_GEOMETRY_WICK_TO_WICK;
   config.overlap_policy                          = FTS_FVG_OVERLAP_ALLOW;
   config.minimum_middle_body_ratio               = 0.0;
   config.minimum_displacement_percent            = 0.0;
   config.minimum_quality_score                   = 0.0;
   config.require_directional_close               = true;
   config.allow_nested_zones                      = true;
   config.normalize_geometry_to_symbol_precision  = true;

   return(config);
  }

#endif
