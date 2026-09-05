//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_LiquidityEngine.mqh                                 |
//| Phase:   13 - Liquidity Engine                                   |
//| Part:    3 - Sweep and Rejection Logic                           |
//+------------------------------------------------------------------+
//| Revision: Part 3 - Sweep and Rejection Logic                     |
#ifndef FTS_LIQUIDITY_ENGINE_MQH
#define FTS_LIQUIDITY_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>

#include <Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh>
#include <Failure_To_Success/IndicatorEngine/FTS_IndicatorEngine.mqh>
#include <Failure_To_Success/TimeframeEngine/FTS_TimeframeEngine.mqh>
#include <Failure_To_Success/MarketStructure/FTS_MarketStructureEngine.mqh>

//+------------------------------------------------------------------+
//| Liquidity Engine constants.                                      |
//+------------------------------------------------------------------+
#define FTS_MAX_LIQUIDITY_POOLS                    5000
#define FTS_MAX_LIQUIDITY_SWEEPS                   5000
#define FTS_DEFAULT_LIQUIDITY_HISTORY_BARS         1500
#define FTS_MIN_LIQUIDITY_HISTORY_BARS               50
#define FTS_MAX_LIQUIDITY_HISTORY_BARS             5000
#define FTS_DEFAULT_EQUAL_LEVEL_TOLERANCE_POINTS       3
#define FTS_DEFAULT_SWEEP_TOLERANCE_POINTS             2
#define FTS_DEFAULT_CLOSE_REJECTION_POINTS             1
#define FTS_DEFAULT_POOL_ZONE_HALF_WIDTH_POINTS         2
#define FTS_DEFAULT_POOL_EXPIRY_BARS                  500
#define FTS_DEFAULT_MIN_EQUAL_LEVEL_TOUCHES              2
#define FTS_MAX_EQUAL_LEVEL_TOUCHES                     50
#define FTS_LIQUIDITY_SCORE_MIN                        0.0
#define FTS_LIQUIDITY_SCORE_MAX                      100.0

//+------------------------------------------------------------------+
//| Liquidity side.                                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIQUIDITY_SIDE
  {
   FTS_LIQUIDITY_SIDE_NONE = 0,
   FTS_LIQUIDITY_BUY_SIDE,
   FTS_LIQUIDITY_SELL_SIDE
  };

//+------------------------------------------------------------------+
//| Liquidity source type.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIQUIDITY_SOURCE_TYPE
  {
   FTS_LIQUIDITY_SOURCE_NONE = 0,
   FTS_LIQUIDITY_SOURCE_SWING_HIGH,
   FTS_LIQUIDITY_SOURCE_SWING_LOW,
   FTS_LIQUIDITY_SOURCE_EQUAL_HIGH,
   FTS_LIQUIDITY_SOURCE_EQUAL_LOW,
   FTS_LIQUIDITY_SOURCE_PREVIOUS_DAY_HIGH,
   FTS_LIQUIDITY_SOURCE_PREVIOUS_DAY_LOW,
   FTS_LIQUIDITY_SOURCE_PREVIOUS_WEEK_HIGH,
   FTS_LIQUIDITY_SOURCE_PREVIOUS_WEEK_LOW,
   FTS_LIQUIDITY_SOURCE_PREVIOUS_MONTH_HIGH,
   FTS_LIQUIDITY_SOURCE_PREVIOUS_MONTH_LOW
  };

//+------------------------------------------------------------------+
//| Liquidity structural importance.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIQUIDITY_SCOPE
  {
   FTS_LIQUIDITY_SCOPE_UNKNOWN = 0,
   FTS_LIQUIDITY_INTERNAL,
   FTS_LIQUIDITY_EXTERNAL
  };

//+------------------------------------------------------------------+
//| Liquidity pool lifecycle state.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIQUIDITY_POOL_STATE
  {
   FTS_LIQUIDITY_POOL_UNINITIALIZED = 0,
   FTS_LIQUIDITY_POOL_ACTIVE,
   FTS_LIQUIDITY_POOL_TOUCHED,
   FTS_LIQUIDITY_POOL_SWEPT,
   FTS_LIQUIDITY_POOL_CONSUMED,
   FTS_LIQUIDITY_POOL_INVALIDATED,
   FTS_LIQUIDITY_POOL_EXPIRED
  };

//+------------------------------------------------------------------+
//| Liquidity event type.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIQUIDITY_EVENT_TYPE
  {
   FTS_LIQUIDITY_EVENT_NONE = 0,
   FTS_LIQUIDITY_EVENT_TOUCH,
   FTS_LIQUIDITY_EVENT_SWEEP,
   FTS_LIQUIDITY_EVENT_GRAB,
   FTS_LIQUIDITY_EVENT_BREAKOUT,
   FTS_LIQUIDITY_EVENT_CONSUMPTION,
   FTS_LIQUIDITY_EVENT_INVALIDATION
  };

//+------------------------------------------------------------------+
//| Sweep confirmation policy.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIQUIDITY_CONFIRMATION_MODE
  {
   FTS_LIQUIDITY_CONFIRMATION_CLOSE_BACK = 0,
   FTS_LIQUIDITY_CONFIRMATION_WICK_ONLY,
   FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE
  };

//+------------------------------------------------------------------+
//| Pool strength classification.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIQUIDITY_STRENGTH
  {
   FTS_LIQUIDITY_STRENGTH_UNKNOWN = 0,
   FTS_LIQUIDITY_STRENGTH_WEAK,
   FTS_LIQUIDITY_STRENGTH_MODERATE,
   FTS_LIQUIDITY_STRENGTH_STRONG,
   FTS_LIQUIDITY_STRENGTH_INSTITUTIONAL
  };

//+------------------------------------------------------------------+
//| Liquidity Engine lifecycle state.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIQUIDITY_ENGINE_STATE
  {
   FTS_LIQUIDITY_ENGINE_UNCONFIGURED = 0,
   FTS_LIQUIDITY_ENGINE_CONFIGURED,
   FTS_LIQUIDITY_ENGINE_INITIALIZING,
   FTS_LIQUIDITY_ENGINE_INITIALIZED,
   FTS_LIQUIDITY_ENGINE_RUNNING,
   FTS_LIQUIDITY_ENGINE_STOPPED,
   FTS_LIQUIDITY_ENGINE_FAILED,
   FTS_LIQUIDITY_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| One confirmed source reference for a liquidity pool.             |
//+------------------------------------------------------------------+
struct SFTSLiquiditySourceReference
  {
   datetime                         source_time;
   ENUM_TIMEFRAMES                  timeframe;
   int                              source_shift;

   double                           source_price;

   ENUM_FTS_LIQUIDITY_SOURCE_TYPE   source_type;
   ENUM_FTS_STRUCTURE_POINT_TYPE    structure_point_type;
   ENUM_FTS_STRUCTURE_CLASSIFICATION structure_classification;

   bool                             confirmed;
   bool                             valid;

   //+------------------------------------------------------------------+
   //| Reset source reference.                                         |
   //+------------------------------------------------------------------+
   void Reset()
     {
      source_time =
         0;

      timeframe =
         PERIOD_CURRENT;

      source_shift =
         -1;

      source_price =
         0.0;

      source_type =
         FTS_LIQUIDITY_SOURCE_NONE;

      structure_point_type =
         FTS_STRUCTURE_NONE;

      structure_classification =
         FTS_STRUCTURE_UNKNOWN;

      confirmed =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Complete liquidity-pool contract.                                |
//+------------------------------------------------------------------+
struct SFTSLiquidityPool
  {
   ulong                            pool_id;

   string                           symbol;
   ENUM_TIMEFRAMES                  timeframe;

   ENUM_FTS_LIQUIDITY_SIDE          side;
   ENUM_FTS_LIQUIDITY_SOURCE_TYPE   source_type;
   ENUM_FTS_LIQUIDITY_SCOPE         scope;
   ENUM_FTS_LIQUIDITY_POOL_STATE    state;
   ENUM_FTS_LIQUIDITY_STRENGTH      strength;

   SFTSLiquiditySourceReference     primary_source;
   SFTSLiquiditySourceReference     secondary_source;

   datetime                         creation_time;
   datetime                         first_touch_time;
   datetime                         sweep_time;
   datetime                         consumption_time;
   datetime                         invalidation_time;
   datetime                         expiry_time;
   datetime                         last_update_time;

   int                              creation_shift;
   int                              age_bars;
   int                              touch_count;
   int                              source_count;

   double                           level;
   double                           zone_low;
   double                           zone_high;

   double                           distance_from_market;
   double                           score;
   double                           raw_score;

   bool                             equal_level_pool;
   bool                             untouched;
   bool                             swept;
   bool                             consumed;
   bool                             invalidated;
   bool                             expired;
   bool                             active;
   bool                             valid;

   string                           invalidation_reason;
   string                           error_message;

   //+------------------------------------------------------------------+
   //| Reset pool.                                                     |
   //+------------------------------------------------------------------+
   void Reset()
     {
      pool_id =
         0;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      side =
         FTS_LIQUIDITY_SIDE_NONE;

      source_type =
         FTS_LIQUIDITY_SOURCE_NONE;

      scope =
         FTS_LIQUIDITY_SCOPE_UNKNOWN;

      state =
         FTS_LIQUIDITY_POOL_UNINITIALIZED;

      strength =
         FTS_LIQUIDITY_STRENGTH_UNKNOWN;

      primary_source.Reset();
      secondary_source.Reset();

      creation_time =
         0;

      first_touch_time =
         0;

      sweep_time =
         0;

      consumption_time =
         0;

      invalidation_time =
         0;

      expiry_time =
         0;

      last_update_time =
         0;

      creation_shift =
         -1;

      age_bars =
         0;

      touch_count =
         0;

      source_count =
         0;

      level =
         0.0;

      zone_low =
         0.0;

      zone_high =
         0.0;

      distance_from_market =
         0.0;

      score =
         0.0;

      raw_score =
         0.0;

      equal_level_pool =
         false;

      untouched =
         true;

      swept =
         false;

      consumed =
         false;

      invalidated =
         false;

      expired =
         false;

      active =
         false;

      valid =
         false;

      invalidation_reason =
         "";

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether price is inside the pool zone.                   |
   //+------------------------------------------------------------------+
   bool ContainsPrice(
      const double price)
     {
      if(!valid ||
         !MathIsValidNumber(price))
         return(false);

      return(
         price >= zone_low &&
         price <= zone_high);
     }

   //+------------------------------------------------------------------+
   //| Return zone width.                                              |
   //+------------------------------------------------------------------+
   double ZoneWidth()
     {
      if(!MathIsValidNumber(zone_low) ||
         !MathIsValidNumber(zone_high) ||
         zone_high < zone_low)
         return(0.0);

      return(
         zone_high-
         zone_low);
     }

   //+------------------------------------------------------------------+
   //| Return whether pool can still be targeted.                      |
   //+------------------------------------------------------------------+
   bool IsTargetable()
     {
      return(
         valid &&
         active &&
         !consumed &&
         !invalidated &&
         !expired);
     }
  };

//+------------------------------------------------------------------+
//| Complete liquidity sweep or grab event.                          |
//+------------------------------------------------------------------+
struct SFTSLiquiditySweep
  {
   ulong                              event_id;
   ulong                              pool_id;

   string                             symbol;
   ENUM_TIMEFRAMES                    timeframe;

   ENUM_FTS_LIQUIDITY_SIDE            swept_side;
   ENUM_FTS_LIQUIDITY_EVENT_TYPE      event_type;
   ENUM_FTS_LIQUIDITY_CONFIRMATION_MODE confirmation_mode;

   datetime                           event_time;
   int                                event_bar_shift;

   double                             pool_level;
   double                             penetration_price;
   double                             rejection_close;
   double                             penetration_distance;
   double                             rejection_distance;

   ENUM_FTS_BREAK_TYPE                related_structure_break_type;
   ENUM_FTS_BREAK_DIRECTION           related_break_direction;
   ENUM_FTS_MARKET_TREND              trend_before;
   ENUM_FTS_MARKET_TREND              trend_after;

   bool                               wick_crossed;
   bool                               close_crossed;
   bool                               closed_back_inside;
   bool                               structure_confirmed;
   bool                               confirmed;
   bool                               valid;

   string                             rejection_reason;
   string                             error_message;

   //+------------------------------------------------------------------+
   //| Reset event.                                                     |
   //+------------------------------------------------------------------+
   void Reset()
     {
      event_id =
         0;

      pool_id =
         0;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      swept_side =
         FTS_LIQUIDITY_SIDE_NONE;

      event_type =
         FTS_LIQUIDITY_EVENT_NONE;

      confirmation_mode =
         FTS_LIQUIDITY_CONFIRMATION_CLOSE_BACK;

      event_time =
         0;

      event_bar_shift =
         -1;

      pool_level =
         0.0;

      penetration_price =
         0.0;

      rejection_close =
         0.0;

      penetration_distance =
         0.0;

      rejection_distance =
         0.0;

      related_structure_break_type =
         FTS_BREAK_NONE;

      related_break_direction =
         FTS_BREAK_DIRECTION_NONE;

      trend_before =
         FTS_TREND_UNKNOWN;

      trend_after =
         FTS_TREND_UNKNOWN;

      wick_crossed =
         false;

      close_crossed =
         false;

      closed_back_inside =
         false;

      structure_confirmed =
         false;

      confirmed =
         false;

      valid =
         false;

      rejection_reason =
         "";

      error_message =
         "";
     }
  };


//+------------------------------------------------------------------+
//| Phase 26 Part 6E: committed Liquidity event lifecycle.           |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIQUIDITY_COMMIT_STATE
  {
   FTS_LIQUIDITY_COMMIT_STATE_NONE=0,
   FTS_LIQUIDITY_COMMIT_STATE_DETECTED,
   FTS_LIQUIDITY_COMMIT_STATE_PENDING_COMMIT,
   FTS_LIQUIDITY_COMMIT_STATE_COMMITTED,
   FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED,
   FTS_LIQUIDITY_COMMIT_STATE_REJECTED
  };

struct SFTSCommittedLiquidityEvent
  {
   ulong liquidity_event_id;
   ulong liquidity_pool_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;

   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_LIQUIDITY_SIDE side;
   ENUM_FTS_LIQUIDITY_SOURCE_TYPE source_type;
   ENUM_FTS_LIQUIDITY_EVENT_TYPE event_type;
   ENUM_FTS_LIQUIDITY_POOL_STATE pool_state;
   ENUM_FTS_LIQUIDITY_COMMIT_STATE commit_state;

   datetime origin_bar_time;
   datetime confirmation_bar_time;
   datetime commit_time;

   double level;
   double zone_low;
   double zone_high;

   bool equal_high;
   bool equal_low;
   bool invalidation;
   bool historical_reconstruction;
   bool immutable;
   bool valid;

   string fingerprint;
   string message;
   string error_message;

   void Reset()
     {
      liquidity_event_id=0;
      liquidity_pool_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      side=FTS_LIQUIDITY_SIDE_NONE;
      source_type=FTS_LIQUIDITY_SOURCE_NONE;
      event_type=FTS_LIQUIDITY_EVENT_NONE;
      pool_state=FTS_LIQUIDITY_POOL_UNINITIALIZED;
      commit_state=FTS_LIQUIDITY_COMMIT_STATE_NONE;
      origin_bar_time=0;
      confirmation_bar_time=0;
      commit_time=0;
      level=0.0;
      zone_low=0.0;
      zone_high=0.0;
      equal_high=false;
      equal_low=false;
      invalidation=false;
      historical_reconstruction=false;
      immutable=false;
      valid=false;
      fingerprint="";
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         liquidity_event_id==0 ||
         liquidity_pool_id==0 ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         side==FTS_LIQUIDITY_SIDE_NONE ||
         source_type==FTS_LIQUIDITY_SOURCE_NONE ||
         event_type==FTS_LIQUIDITY_EVENT_NONE ||
         pool_state==FTS_LIQUIDITY_POOL_UNINITIALIZED ||
         origin_bar_time<=0 ||
         confirmation_bar_time<=0 ||
         !MathIsValidNumber(level) ||
         !MathIsValidNumber(zone_low) ||
         !MathIsValidNumber(zone_high) ||
         level<=0.0 ||
         zone_low<=0.0 ||
         zone_high<zone_low ||
         level<zone_low ||
         level>zone_high ||
         StringLen(fingerprint)==0 ||
         !immutable)
        {
         validation_error=
            "Committed Liquidity event identity is invalid.";
         return(false);
        }

      if(commit_state!=FTS_LIQUIDITY_COMMIT_STATE_PENDING_COMMIT &&
         commit_state!=FTS_LIQUIDITY_COMMIT_STATE_COMMITTED &&
         commit_state!=FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED)
        {
         validation_error=
            "Committed Liquidity event state is invalid.";
         return(false);
        }

      if((commit_state==FTS_LIQUIDITY_COMMIT_STATE_COMMITTED ||
          commit_state==FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED) &&
         commit_time<=0)
        {
         validation_error=
            "Committed Liquidity event has no commit timestamp.";
         return(false);
        }

      if(equal_high &&
         source_type!=FTS_LIQUIDITY_SOURCE_EQUAL_HIGH)
        {
         validation_error=
            "Equal-high flag conflicts with Liquidity source type.";
         return(false);
        }

      if(equal_low &&
         source_type!=FTS_LIQUIDITY_SOURCE_EQUAL_LOW)
        {
         validation_error=
            "Equal-low flag conflicts with Liquidity source type.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSCommittedLiquiditySnapshot
  {
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   datetime closed_bar_time;
   datetime commit_time;

   int active_pool_count;
   int equal_high_count;
   int equal_low_count;
   int committed_event_count;
   int invalidation_event_count;

   ulong latest_event_id;
   string latest_event_fingerprint;

   bool committed;
   bool immutable;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      analysis_cycle_id=0;
      snapshot_generation=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      commit_time=0;
      active_pool_count=0;
      equal_high_count=0;
      equal_low_count=0;
      committed_event_count=0;
      invalidation_event_count=0;
      latest_event_id=0;
      latest_event_fingerprint="";
      committed=false;
      immutable=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         closed_bar_time<=0 ||
         active_pool_count<0 ||
         equal_high_count<0 ||
         equal_low_count<0 ||
         committed_event_count<0 ||
         invalidation_event_count<0 ||
         invalidation_event_count>committed_event_count ||
         !immutable)
        {
         validation_error=
            "Committed Liquidity snapshot is invalid.";
         return(false);
        }

      if(committed)
        {
         if(commit_time<=0)
           {
            validation_error=
               "Committed Liquidity snapshot lacks commit time.";
            return(false);
           }

         if(committed_event_count>0 &&
            (latest_event_id==0 ||
             StringLen(latest_event_fingerprint)==0))
           {
            validation_error=
               "Committed Liquidity snapshot lacks latest event provenance.";
            return(false);
           }
        }

      return(true);
     }
  };

string FTSBuildLiquidityEventFingerprint(
   const string symbol,
   const ENUM_TIMEFRAMES timeframe,
   const ulong pool_id,
   const ENUM_FTS_LIQUIDITY_EVENT_TYPE event_type,
   const datetime origin_time,
   const datetime confirmation_time,
   const double level,
   const double zone_low,
   const double zone_high)
  {
   return(StringFormat(
      "%s|%d|%I64u|%d|%I64d|%I64d|%.10f|%.10f|%.10f",
      symbol,
      (int)timeframe,
      pool_id,
      (int)event_type,
      (long)origin_time,
      (long)confirmation_time,
      level,
      zone_low,
      zone_high));
  }

//+------------------------------------------------------------------+
//| Liquidity Engine configuration.                                  |
//+------------------------------------------------------------------+
struct SFTSLiquidityEngineConfig
  {
   int                                    history_bars;

   int                                    equal_level_tolerance_points;
   int                                    sweep_tolerance_points;
   int                                    close_rejection_points;
   int                                    zone_half_width_points;

   int                                    minimum_equal_level_touches;
   int                                    pool_expiry_bars;

   bool                                   detect_swing_liquidity;
   bool                                   detect_equal_high_liquidity;
   bool                                   detect_equal_low_liquidity;
   bool                                   detect_internal_liquidity;
   bool                                   detect_external_liquidity;

   bool                                   require_closed_bars;
   bool                                   require_structure_confirmation;
   bool                                   allow_wick_only_sweeps;

   bool                                   invalidate_on_close_through;
   bool                                   expire_old_pools;
   bool                                   preserve_swept_pools;

   bool                                   enable_scoring;
   bool                                   publish_events;
   bool                                   log_pool_creation;
   bool                                   log_sweeps;
   bool                                   log_invalidations;

   ENUM_FTS_LIQUIDITY_CONFIRMATION_MODE   confirmation_mode;

   double                                 minimum_accepted_score;

   //+------------------------------------------------------------------+
   //| Set production defaults.                                        |
   //+------------------------------------------------------------------+
   void SetDefaults()
     {
      history_bars =
         FTS_DEFAULT_LIQUIDITY_HISTORY_BARS;

      equal_level_tolerance_points =
         FTS_DEFAULT_EQUAL_LEVEL_TOLERANCE_POINTS;

      sweep_tolerance_points =
         FTS_DEFAULT_SWEEP_TOLERANCE_POINTS;

      close_rejection_points =
         FTS_DEFAULT_CLOSE_REJECTION_POINTS;

      zone_half_width_points =
         FTS_DEFAULT_POOL_ZONE_HALF_WIDTH_POINTS;

      minimum_equal_level_touches =
         FTS_DEFAULT_MIN_EQUAL_LEVEL_TOUCHES;

      pool_expiry_bars =
         FTS_DEFAULT_POOL_EXPIRY_BARS;

      detect_swing_liquidity =
         true;

      detect_equal_high_liquidity =
         true;

      detect_equal_low_liquidity =
         true;

      detect_internal_liquidity =
         true;

      detect_external_liquidity =
         true;

      require_closed_bars =
         true;

      require_structure_confirmation =
         true;

      allow_wick_only_sweeps =
         false;

      invalidate_on_close_through =
         true;

      expire_old_pools =
         true;

      preserve_swept_pools =
         true;

      enable_scoring =
         true;

      publish_events =
         true;

      log_pool_creation =
         false;

      log_sweeps =
         false;

      log_invalidations =
         false;

      confirmation_mode =
         FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE;

      minimum_accepted_score =
         30.0;
     }

   //+------------------------------------------------------------------+
   //| Validate configuration.                                         |
   //+------------------------------------------------------------------+
   bool Validate(
      string &error_message)
     {
      error_message =
         "";

      if(history_bars <
            FTS_MIN_LIQUIDITY_HISTORY_BARS ||
         history_bars >
            FTS_MAX_LIQUIDITY_HISTORY_BARS)
        {
         error_message =
            StringFormat(
               "Liquidity history bars must be between %d and %d.",
               FTS_MIN_LIQUIDITY_HISTORY_BARS,
               FTS_MAX_LIQUIDITY_HISTORY_BARS);

         return(false);
        }

      if(equal_level_tolerance_points < 0)
        {
         error_message =
            "Equal-level tolerance cannot be negative.";

         return(false);
        }

      if(sweep_tolerance_points < 0)
        {
         error_message =
            "Sweep tolerance cannot be negative.";

         return(false);
        }

      if(close_rejection_points < 0)
        {
         error_message =
            "Close-rejection tolerance cannot be negative.";

         return(false);
        }

      if(zone_half_width_points < 0)
        {
         error_message =
            "Liquidity zone half-width cannot be negative.";

         return(false);
        }

      if(minimum_equal_level_touches < 2 ||
         minimum_equal_level_touches >
            FTS_MAX_EQUAL_LEVEL_TOUCHES)
        {
         error_message =
            StringFormat(
               "Minimum equal-level touches must be between 2 and %d.",
               FTS_MAX_EQUAL_LEVEL_TOUCHES);

         return(false);
        }

      if(pool_expiry_bars < 1)
        {
         error_message =
            "Liquidity pool expiry must be at least one bar.";

         return(false);
        }

      if((int)confirmation_mode <
            (int)FTS_LIQUIDITY_CONFIRMATION_CLOSE_BACK ||
         (int)confirmation_mode >
            (int)FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE)
        {
         error_message =
            "Liquidity confirmation mode is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            minimum_accepted_score) ||
         minimum_accepted_score <
            FTS_LIQUIDITY_SCORE_MIN ||
         minimum_accepted_score >
            FTS_LIQUIDITY_SCORE_MAX)
        {
         error_message =
            StringFormat(
               "Minimum liquidity score must be between %.2f and %.2f.",
               FTS_LIQUIDITY_SCORE_MIN,
               FTS_LIQUIDITY_SCORE_MAX);

         return(false);
        }

      if(!detect_swing_liquidity &&
         !detect_equal_high_liquidity &&
         !detect_equal_low_liquidity)
        {
         error_message =
            "At least one liquidity source detector must be enabled.";

         return(false);
        }

      if(!detect_internal_liquidity &&
         !detect_external_liquidity)
        {
         error_message =
            "At least one liquidity scope must be enabled.";

         return(false);
        }

      if(confirmation_mode ==
            FTS_LIQUIDITY_CONFIRMATION_WICK_ONLY &&
         !allow_wick_only_sweeps)
        {
         error_message =
            "Wick-only confirmation requires allow_wick_only_sweeps=true.";

         return(false);
        }

      if(confirmation_mode ==
            FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE &&
         !require_structure_confirmation)
        {
         error_message =
            "Close-and-structure mode requires structure confirmation.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Liquidity Engine statistics.                                    |
//+------------------------------------------------------------------+
struct SFTSLiquidityStatistics
  {
   ulong scan_attempts;
   ulong successful_scans;
   ulong failed_scans;

   ulong pools_detected;
   ulong buy_side_pools;
   ulong sell_side_pools;

   ulong swing_high_pools;
   ulong swing_low_pools;
   ulong equal_high_pools;
   ulong equal_low_pools;

   ulong internal_pools;
   ulong external_pools;

   ulong active_pools;
   ulong touched_pools;
   ulong swept_pools;
   ulong consumed_pools;
   ulong invalidated_pools;
   ulong expired_pools;

   ulong sweep_checks;
   ulong confirmed_sweeps;
   ulong confirmed_grabs;
   ulong rejected_sweeps;
   ulong breakout_events;

   ulong scoring_attempts;
   ulong successful_scores;
   ulong rejected_low_score_pools;

   ulong duplicate_pool_rejections;
   ulong duplicate_event_rejections;

   ulong published_pool_events;
   ulong published_sweep_events;
   ulong published_invalidation_events;
   ulong publication_failures;

   datetime initialization_time;
   datetime last_scan_time;
   datetime last_success_time;
   datetime last_failure_time;
   datetime last_pool_time;
   datetime last_sweep_time;

   string   last_error;

   //+------------------------------------------------------------------+
   //| Reset statistics.                                                |
   //+------------------------------------------------------------------+
   void Reset()
     {
      scan_attempts =
         0;

      successful_scans =
         0;

      failed_scans =
         0;

      pools_detected =
         0;

      buy_side_pools =
         0;

      sell_side_pools =
         0;

      swing_high_pools =
         0;

      swing_low_pools =
         0;

      equal_high_pools =
         0;

      equal_low_pools =
         0;

      internal_pools =
         0;

      external_pools =
         0;

      active_pools =
         0;

      touched_pools =
         0;

      swept_pools =
         0;

      consumed_pools =
         0;

      invalidated_pools =
         0;

      expired_pools =
         0;

      sweep_checks =
         0;

      confirmed_sweeps =
         0;

      confirmed_grabs =
         0;

      rejected_sweeps =
         0;

      breakout_events =
         0;

      scoring_attempts =
         0;

      successful_scores =
         0;

      rejected_low_score_pools =
         0;

      duplicate_pool_rejections =
         0;

      duplicate_event_rejections =
         0;

      published_pool_events =
         0;

      published_sweep_events =
         0;

      published_invalidation_events =
         0;

      publication_failures =
         0;

      initialization_time =
         0;

      last_scan_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      last_pool_time =
         0;

      last_sweep_time =
         0;

      last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return scan success percentage.                                 |
   //+------------------------------------------------------------------+
   double ScanSuccessRatePercent()
     {
      if(scan_attempts == 0)
         return(0.0);

      return(
         100.0*
         (double)successful_scans/
         (double)scan_attempts);
     }

   //+------------------------------------------------------------------+
   //| Return sweep-confirmation percentage.                           |
   //+------------------------------------------------------------------+
   double SweepConfirmationRatePercent()
     {
      if(sweep_checks == 0)
         return(0.0);

      return(
         100.0*
         (double)confirmed_sweeps/
         (double)sweep_checks);
     }
  };

//+------------------------------------------------------------------+
//| Public Liquidity Engine snapshot.                                |
//+------------------------------------------------------------------+
struct SFTSLiquidityEngineSnapshot
  {
   string                            symbol;
   ENUM_TIMEFRAMES                   timeframe;

   ENUM_FTS_LIQUIDITY_ENGINE_STATE   state;

   int                               total_pool_count;
   int                               active_pool_count;
   int                               buy_side_pool_count;
   int                               sell_side_pool_count;

   int                               internal_pool_count;
   int                               external_pool_count;

   int                               swept_pool_count;
   int                               consumed_pool_count;
   int                               invalidated_pool_count;
   int                               expired_pool_count;

   int                               confirmed_sweep_count;
   int                               confirmed_grab_count;

   double                            strongest_buy_side_score;
   double                            strongest_sell_side_score;

   double                            nearest_buy_side_level;
   double                            nearest_sell_side_level;

   datetime                          initialization_time;
   datetime                          last_refresh_time;
   datetime                          last_success_time;
   datetime                          last_failure_time;
   datetime                          latest_pool_time;
   datetime                          latest_sweep_time;

   ulong                             refresh_cycle;

   bool                              has_active_buy_side_liquidity;
   bool                              has_active_sell_side_liquidity;
   bool                              configured;
   bool                              initialized;
   bool                              running;
   bool                              operational;
   bool                              valid;

   string                            last_error;

   //+------------------------------------------------------------------+
   //| Reset snapshot.                                                  |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      state =
         FTS_LIQUIDITY_ENGINE_UNCONFIGURED;

      total_pool_count =
         0;

      active_pool_count =
         0;

      buy_side_pool_count =
         0;

      sell_side_pool_count =
         0;

      internal_pool_count =
         0;

      external_pool_count =
         0;

      swept_pool_count =
         0;

      consumed_pool_count =
         0;

      invalidated_pool_count =
         0;

      expired_pool_count =
         0;

      confirmed_sweep_count =
         0;

      confirmed_grab_count =
         0;

      strongest_buy_side_score =
         0.0;

      strongest_sell_side_score =
         0.0;

      nearest_buy_side_level =
         0.0;

      nearest_sell_side_level =
         0.0;

      initialization_time =
         0;

      last_refresh_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      latest_pool_time =
         0;

      latest_sweep_time =
         0;

      refresh_cycle =
         0;

      has_active_buy_side_liquidity =
         false;

      has_active_sell_side_liquidity =
         false;

      configured =
         false;

      initialized =
         false;

      running =
         false;

      operational =
         false;

      valid =
         false;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Convert liquidity side to readable text.                         |
//+------------------------------------------------------------------+
string FTSLiquiditySideToString(
   const ENUM_FTS_LIQUIDITY_SIDE side)
  {
   switch(side)
     {
      case FTS_LIQUIDITY_SIDE_NONE:
         return("NONE");

      case FTS_LIQUIDITY_BUY_SIDE:
         return("BUY_SIDE");

      case FTS_LIQUIDITY_SELL_SIDE:
         return("SELL_SIDE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert source type to readable text.                            |
//+------------------------------------------------------------------+
string FTSLiquiditySourceTypeToString(
   const ENUM_FTS_LIQUIDITY_SOURCE_TYPE source_type)
  {
   switch(source_type)
     {
      case FTS_LIQUIDITY_SOURCE_NONE:
         return("NONE");

      case FTS_LIQUIDITY_SOURCE_SWING_HIGH:
         return("SWING_HIGH");

      case FTS_LIQUIDITY_SOURCE_SWING_LOW:
         return("SWING_LOW");

      case FTS_LIQUIDITY_SOURCE_EQUAL_HIGH:
         return("EQUAL_HIGH");

      case FTS_LIQUIDITY_SOURCE_EQUAL_LOW:
         return("EQUAL_LOW");

      case FTS_LIQUIDITY_SOURCE_PREVIOUS_DAY_HIGH:
         return("PREVIOUS_DAY_HIGH");

      case FTS_LIQUIDITY_SOURCE_PREVIOUS_DAY_LOW:
         return("PREVIOUS_DAY_LOW");

      case FTS_LIQUIDITY_SOURCE_PREVIOUS_WEEK_HIGH:
         return("PREVIOUS_WEEK_HIGH");

      case FTS_LIQUIDITY_SOURCE_PREVIOUS_WEEK_LOW:
         return("PREVIOUS_WEEK_LOW");

      case FTS_LIQUIDITY_SOURCE_PREVIOUS_MONTH_HIGH:
         return("PREVIOUS_MONTH_HIGH");

      case FTS_LIQUIDITY_SOURCE_PREVIOUS_MONTH_LOW:
         return("PREVIOUS_MONTH_LOW");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert pool scope to readable text.                             |
//+------------------------------------------------------------------+
string FTSLiquidityScopeToString(
   const ENUM_FTS_LIQUIDITY_SCOPE scope)
  {
   switch(scope)
     {
      case FTS_LIQUIDITY_SCOPE_UNKNOWN:
         return("UNKNOWN");

      case FTS_LIQUIDITY_INTERNAL:
         return("INTERNAL");

      case FTS_LIQUIDITY_EXTERNAL:
         return("EXTERNAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert pool state to readable text.                             |
//+------------------------------------------------------------------+
string FTSLiquidityPoolStateToString(
   const ENUM_FTS_LIQUIDITY_POOL_STATE state)
  {
   switch(state)
     {
      case FTS_LIQUIDITY_POOL_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_LIQUIDITY_POOL_ACTIVE:
         return("ACTIVE");

      case FTS_LIQUIDITY_POOL_TOUCHED:
         return("TOUCHED");

      case FTS_LIQUIDITY_POOL_SWEPT:
         return("SWEPT");

      case FTS_LIQUIDITY_POOL_CONSUMED:
         return("CONSUMED");

      case FTS_LIQUIDITY_POOL_INVALIDATED:
         return("INVALIDATED");

      case FTS_LIQUIDITY_POOL_EXPIRED:
         return("EXPIRED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert liquidity event type to readable text.                   |
//+------------------------------------------------------------------+
string FTSLiquidityEventTypeToString(
   const ENUM_FTS_LIQUIDITY_EVENT_TYPE event_type)
  {
   switch(event_type)
     {
      case FTS_LIQUIDITY_EVENT_NONE:
         return("NONE");

      case FTS_LIQUIDITY_EVENT_TOUCH:
         return("TOUCH");

      case FTS_LIQUIDITY_EVENT_SWEEP:
         return("SWEEP");

      case FTS_LIQUIDITY_EVENT_GRAB:
         return("GRAB");

      case FTS_LIQUIDITY_EVENT_BREAKOUT:
         return("BREAKOUT");

      case FTS_LIQUIDITY_EVENT_CONSUMPTION:
         return("CONSUMPTION");

      case FTS_LIQUIDITY_EVENT_INVALIDATION:
         return("INVALIDATION");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert confirmation mode to readable text.                      |
//+------------------------------------------------------------------+
string FTSLiquidityConfirmationModeToString(
   const ENUM_FTS_LIQUIDITY_CONFIRMATION_MODE mode)
  {
   switch(mode)
     {
      case FTS_LIQUIDITY_CONFIRMATION_CLOSE_BACK:
         return("CLOSE_BACK");

      case FTS_LIQUIDITY_CONFIRMATION_WICK_ONLY:
         return("WICK_ONLY");

      case FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE:
         return("CLOSE_AND_STRUCTURE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert strength to readable text.                               |
//+------------------------------------------------------------------+
string FTSLiquidityStrengthToString(
   const ENUM_FTS_LIQUIDITY_STRENGTH strength)
  {
   switch(strength)
     {
      case FTS_LIQUIDITY_STRENGTH_UNKNOWN:
         return("UNKNOWN");

      case FTS_LIQUIDITY_STRENGTH_WEAK:
         return("WEAK");

      case FTS_LIQUIDITY_STRENGTH_MODERATE:
         return("MODERATE");

      case FTS_LIQUIDITY_STRENGTH_STRONG:
         return("STRONG");

      case FTS_LIQUIDITY_STRENGTH_INSTITUTIONAL:
         return("INSTITUTIONAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Engine state to readable text.                           |
//+------------------------------------------------------------------+
string FTSLiquidityEngineStateToString(
   const ENUM_FTS_LIQUIDITY_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_LIQUIDITY_ENGINE_UNCONFIGURED:
         return("UNCONFIGURED");

      case FTS_LIQUIDITY_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_LIQUIDITY_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_LIQUIDITY_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_LIQUIDITY_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_LIQUIDITY_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_LIQUIDITY_ENGINE_FAILED:
         return("FAILED");

      case FTS_LIQUIDITY_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate one liquidity source reference.                         |
//+------------------------------------------------------------------+
bool FTSValidateLiquiditySourceReference(
   SFTSLiquiditySourceReference &source,
   string                       &error_message)
  {
   error_message =
      "";

   if(!source.valid)
     {
      error_message =
         "Liquidity source reference is not marked valid.";

      return(false);
     }

   if(!source.confirmed)
     {
      error_message =
         "Liquidity source reference is not confirmed.";

      return(false);
     }

   if(source.source_time <= 0)
     {
      error_message =
         "Liquidity source timestamp is invalid.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         source.timeframe))
     {
      error_message =
         "Liquidity source timeframe is invalid.";

      return(false);
     }

   if(source.source_shift < 1)
     {
      error_message =
         "Liquidity source must reference a closed-bar shift.";

      return(false);
     }

   if(!MathIsValidNumber(
         source.source_price) ||
      source.source_price <= 0.0)
     {
      error_message =
         "Liquidity source price is invalid.";

      return(false);
     }

   if(source.source_type ==
      FTS_LIQUIDITY_SOURCE_NONE)
     {
      error_message =
         "Liquidity source type is undefined.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one complete liquidity pool.                            |
//+------------------------------------------------------------------+
bool FTSValidateLiquidityPool(
   SFTSLiquidityPool &pool,
   string            &error_message)
  {
   error_message =
      "";

   if(!pool.valid)
     {
      error_message =
         "Liquidity pool is not marked valid.";

      return(false);
     }

   if(pool.pool_id == 0)
     {
      error_message =
         "Liquidity pool identifier is invalid.";

      return(false);
     }

   if(StringLen(
         pool.symbol) == 0)
     {
      error_message =
         "Liquidity pool symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         pool.timeframe))
     {
      error_message =
         "Liquidity pool timeframe is invalid.";

      return(false);
     }

   if(pool.side != FTS_LIQUIDITY_BUY_SIDE &&
      pool.side != FTS_LIQUIDITY_SELL_SIDE)
     {
      error_message =
         "Liquidity pool side is invalid.";

      return(false);
     }

   if(pool.source_type ==
      FTS_LIQUIDITY_SOURCE_NONE)
     {
      error_message =
         "Liquidity pool source type is undefined.";

      return(false);
     }

   if(pool.scope != FTS_LIQUIDITY_INTERNAL &&
      pool.scope != FTS_LIQUIDITY_EXTERNAL)
     {
      error_message =
         "Liquidity pool scope is invalid.";

      return(false);
     }

   if(pool.state ==
      FTS_LIQUIDITY_POOL_UNINITIALIZED)
     {
      error_message =
         "Liquidity pool state is uninitialized.";

      return(false);
     }

   if(!MathIsValidNumber(pool.level) ||
      !MathIsValidNumber(pool.zone_low) ||
      !MathIsValidNumber(pool.zone_high))
     {
      error_message =
         "Liquidity pool contains a non-finite level.";

      return(false);
     }

   if(pool.level <= 0.0 ||
      pool.zone_low <= 0.0 ||
      pool.zone_high <= 0.0)
     {
      error_message =
         "Liquidity pool prices must be positive.";

      return(false);
     }

   if(pool.zone_low >
      pool.zone_high)
     {
      error_message =
         "Liquidity pool zone lower boundary exceeds upper boundary.";

      return(false);
     }

   if(pool.level <
         pool.zone_low ||
      pool.level >
         pool.zone_high)
     {
      error_message =
         "Liquidity pool level lies outside its zone.";

      return(false);
     }

   if(!MathIsValidNumber(
         pool.score) ||
      pool.score <
         FTS_LIQUIDITY_SCORE_MIN ||
      pool.score >
         FTS_LIQUIDITY_SCORE_MAX)
     {
      error_message =
         "Liquidity pool score is outside the accepted range.";

      return(false);
     }

   if(pool.creation_time <= 0)
     {
      error_message =
         "Liquidity pool creation time is invalid.";

      return(false);
     }

   if(pool.creation_shift < 1)
     {
      error_message =
         "Liquidity pool creation shift must reference a closed bar.";

      return(false);
     }

   if(pool.age_bars < 0 ||
      pool.touch_count < 0 ||
      pool.source_count < 1)
     {
      error_message =
         "Liquidity pool contains invalid counters.";

      return(false);
     }

   string source_error =
      "";

   if(!FTSValidateLiquiditySourceReference(
         pool.primary_source,
         source_error))
     {
      error_message =
         StringFormat(
            "Liquidity pool primary source is invalid: %s",
            source_error);

      return(false);
     }

   if(pool.equal_level_pool)
     {
      if(pool.source_count < 2)
        {
         error_message =
            "Equal-level liquidity pool requires at least two sources.";

         return(false);
        }

      if(!FTSValidateLiquiditySourceReference(
            pool.secondary_source,
            source_error))
        {
         error_message =
            StringFormat(
               "Equal-level liquidity secondary source is invalid: %s",
               source_error);

         return(false);
        }
     }

   if(pool.active &&
      (pool.consumed ||
       pool.invalidated ||
       pool.expired))
     {
      error_message =
         "Inactive terminal pool state is incorrectly marked active.";

      return(false);
     }

   if(pool.swept &&
      pool.sweep_time <= 0)
     {
      error_message =
         "Swept liquidity pool has no sweep timestamp.";

      return(false);
     }

   if(pool.consumed &&
      pool.consumption_time <= 0)
     {
      error_message =
         "Consumed liquidity pool has no consumption timestamp.";

      return(false);
     }

   if(pool.invalidated &&
      pool.invalidation_time <= 0)
     {
      error_message =
         "Invalidated liquidity pool has no invalidation timestamp.";

      return(false);
     }

   if(pool.expired &&
      pool.expiry_time <= 0)
     {
      error_message =
         "Expired liquidity pool has no expiry timestamp.";

      return(false);
     }

   return(true);
  }
  
  //+------------------------------------------------------------------+
//| Validate one liquidity sweep, grab, breakout, or terminal event. |
//+------------------------------------------------------------------+
bool FTSValidateLiquiditySweep(
   SFTSLiquiditySweep &sweep,
   string             &error_message)
  {
   error_message =
      "";

   if(!sweep.valid)
     {
      error_message =
         "Liquidity event is not marked valid.";

      return(false);
     }

   if(!sweep.confirmed)
     {
      error_message =
         "Liquidity event is not confirmed.";

      return(false);
     }

   if(sweep.event_id == 0 ||
      sweep.pool_id == 0)
     {
      error_message =
         "Liquidity event identifiers are invalid.";

      return(false);
     }

   if(StringLen(
         sweep.symbol) == 0)
     {
      error_message =
         "Liquidity event symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         sweep.timeframe))
     {
      error_message =
         "Liquidity event timeframe is invalid.";

      return(false);
     }

   if(sweep.swept_side !=
         FTS_LIQUIDITY_BUY_SIDE &&
      sweep.swept_side !=
         FTS_LIQUIDITY_SELL_SIDE)
     {
      error_message =
         "Liquidity event side is invalid.";

      return(false);
     }

   if(sweep.event_type !=
         FTS_LIQUIDITY_EVENT_SWEEP &&
      sweep.event_type !=
         FTS_LIQUIDITY_EVENT_GRAB &&
      sweep.event_type !=
         FTS_LIQUIDITY_EVENT_BREAKOUT &&
      sweep.event_type !=
         FTS_LIQUIDITY_EVENT_CONSUMPTION &&
      sweep.event_type !=
         FTS_LIQUIDITY_EVENT_INVALIDATION)
     {
      error_message =
         "Liquidity event type is invalid.";

      return(false);
     }

   if((int)sweep.confirmation_mode <
         (int)FTS_LIQUIDITY_CONFIRMATION_CLOSE_BACK ||
      (int)sweep.confirmation_mode >
         (int)FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE)
     {
      error_message =
         "Liquidity event confirmation mode is invalid.";

      return(false);
     }

   if(sweep.event_time <= 0)
     {
      error_message =
         "Liquidity event timestamp is invalid.";

      return(false);
     }

   if(sweep.event_bar_shift < 1)
     {
      error_message =
         "Liquidity event must reference a closed-bar shift.";

      return(false);
     }

   if(!MathIsValidNumber(
         sweep.pool_level) ||
      !MathIsValidNumber(
         sweep.penetration_price) ||
      !MathIsValidNumber(
         sweep.rejection_close) ||
      !MathIsValidNumber(
         sweep.penetration_distance) ||
      !MathIsValidNumber(
         sweep.rejection_distance))
     {
      error_message =
         "Liquidity event contains a non-finite price.";

      return(false);
     }

   if(sweep.pool_level <= 0.0 ||
      sweep.penetration_price <= 0.0 ||
      sweep.rejection_close <= 0.0)
     {
      error_message =
         "Liquidity event prices must be positive.";

      return(false);
     }

   if(sweep.penetration_distance <= 0.0)
     {
      error_message =
         "Liquidity event penetration distance must be positive.";

      return(false);
     }

   if(!sweep.wick_crossed &&
      !sweep.close_crossed)
     {
      error_message =
         "Liquidity event contains no level-crossing evidence.";

      return(false);
     }

   // ---------------------------------------------------------------
   // Sweep validation
   // ---------------------------------------------------------------
   if(sweep.event_type ==
      FTS_LIQUIDITY_EVENT_SWEEP)
     {
      if(!sweep.wick_crossed)
        {
         error_message =
            "Liquidity sweep requires wick penetration.";

         return(false);
        }

      if(sweep.confirmation_mode ==
            FTS_LIQUIDITY_CONFIRMATION_CLOSE_BACK &&
         !sweep.closed_back_inside)
        {
         error_message =
            "Close-back sweep did not close back inside liquidity.";

         return(false);
        }

      if(sweep.confirmation_mode ==
            FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE &&
         (!sweep.closed_back_inside ||
          !sweep.structure_confirmed))
        {
         error_message =
            "Close-and-structure sweep lacks required rejection confirmation.";

         return(false);
        }

      return(true);
     }

   // ---------------------------------------------------------------
   // Liquidity-grab validation
   // ---------------------------------------------------------------
   if(sweep.event_type ==
      FTS_LIQUIDITY_EVENT_GRAB)
     {
      if(!sweep.wick_crossed)
        {
         error_message =
            "Liquidity grab requires wick penetration.";

         return(false);
        }

      if(!sweep.closed_back_inside)
        {
         error_message =
            "Liquidity grab must close back inside liquidity.";

         return(false);
        }

      if(!sweep.structure_confirmed)
        {
         error_message =
            "Liquidity grab requires structural reversal confirmation.";

         return(false);
        }

      if(sweep.related_structure_break_type !=
         FTS_BREAK_CHOCH)
        {
         error_message =
            "Liquidity grab requires a related CHoCH event.";

         return(false);
        }

      if(sweep.related_break_direction ==
         FTS_BREAK_DIRECTION_NONE)
        {
         error_message =
            "Liquidity grab has no structural reversal direction.";

         return(false);
        }

      return(true);
     }

   // ---------------------------------------------------------------
   // Structural-breakout validation
   // ---------------------------------------------------------------
   if(sweep.event_type ==
      FTS_LIQUIDITY_EVENT_BREAKOUT)
     {
      if(!sweep.close_crossed)
        {
         error_message =
            "Liquidity breakout requires a close through the pool.";

         return(false);
        }

      if(sweep.closed_back_inside)
        {
         error_message =
            "Liquidity breakout cannot close back inside the pool.";

         return(false);
        }

      if(!sweep.structure_confirmed)
        {
         error_message =
            "Liquidity breakout requires structural confirmation.";

         return(false);
        }

      if(sweep.related_structure_break_type !=
            FTS_BREAK_BOS &&
         sweep.related_structure_break_type !=
            FTS_BREAK_CHOCH)
        {
         error_message =
            "Liquidity breakout requires a related BOS or CHoCH event.";

         return(false);
        }

      if(sweep.related_break_direction ==
         FTS_BREAK_DIRECTION_NONE)
        {
         error_message =
            "Liquidity breakout has no structural break direction.";

         return(false);
        }

      if(sweep.swept_side ==
            FTS_LIQUIDITY_BUY_SIDE &&
         sweep.related_break_direction !=
            FTS_BREAK_DIRECTION_BULLISH)
        {
         error_message =
            "Buy-side liquidity breakout requires bullish structural direction.";

         return(false);
        }

      if(sweep.swept_side ==
            FTS_LIQUIDITY_SELL_SIDE &&
         sweep.related_break_direction !=
            FTS_BREAK_DIRECTION_BEARISH)
        {
         error_message =
            "Sell-side liquidity breakout requires bearish structural direction.";

         return(false);
        }

      return(true);
     }

   // ---------------------------------------------------------------
   // Unconfirmed structural consumption validation
   // ---------------------------------------------------------------
   if(sweep.event_type ==
      FTS_LIQUIDITY_EVENT_CONSUMPTION)
     {
      if(!sweep.close_crossed)
        {
         error_message =
            "Liquidity consumption requires a close through the pool.";

         return(false);
        }

      if(sweep.closed_back_inside)
        {
         error_message =
            "Liquidity consumption cannot close back inside the pool.";

         return(false);
        }

      return(true);
     }

   // ---------------------------------------------------------------
   // Invalidation / expiry-compatible lifecycle validation
   // ---------------------------------------------------------------
   if(sweep.event_type ==
      FTS_LIQUIDITY_EVENT_INVALIDATION)
     {
      if(StringLen(
            sweep.rejection_reason) == 0)
        {
         error_message =
            "Liquidity invalidation requires a reason.";

         return(false);
        }

      return(true);
     }

   error_message =
      "Liquidity event failed type-specific validation.";

   return(false);
  }

//+------------------------------------------------------------------+
//| Return readable pool text.                                       |
//+------------------------------------------------------------------+
string FTSLiquidityPoolToString(
   SFTSLiquidityPool &pool)
  {
   return(
      StringFormat(
         "id=%I64u symbol=%s timeframe=%s side=%s source=%s "
         "scope=%s state=%s strength=%s level=%.10f "
         "zone_low=%.10f zone_high=%.10f score=%.2f "
         "touches=%d age=%d active=%s swept=%s consumed=%s "
         "invalidated=%s expired=%s valid=%s",
         pool.pool_id,
         pool.symbol,
         EnumToString(
            pool.timeframe),
         FTSLiquiditySideToString(
            pool.side),
         FTSLiquiditySourceTypeToString(
            pool.source_type),
         FTSLiquidityScopeToString(
            pool.scope),
         FTSLiquidityPoolStateToString(
            pool.state),
         FTSLiquidityStrengthToString(
            pool.strength),
         pool.level,
         pool.zone_low,
         pool.zone_high,
         pool.score,
         pool.touch_count,
         pool.age_bars,
         pool.active ?
            "true" :
            "false",
         pool.swept ?
            "true" :
            "false",
         pool.consumed ?
            "true" :
            "false",
         pool.invalidated ?
            "true" :
            "false",
         pool.expired ?
            "true" :
            "false",
         pool.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Return readable sweep text.                                      |
//+------------------------------------------------------------------+
string FTSLiquiditySweepToString(
   SFTSLiquiditySweep &sweep)
  {
   return(
      StringFormat(
         "event_id=%I64u pool_id=%I64u symbol=%s timeframe=%s "
         "side=%s type=%s mode=%s time=%s shift=%d "
         "level=%.10f penetration=%.10f close=%.10f "
         "penetration_distance=%.10f rejection_distance=%.10f "
         "wick_crossed=%s close_crossed=%s closed_back=%s "
         "structure_confirmed=%s valid=%s",
         sweep.event_id,
         sweep.pool_id,
         sweep.symbol,
         EnumToString(
            sweep.timeframe),
         FTSLiquiditySideToString(
            sweep.swept_side),
         FTSLiquidityEventTypeToString(
            sweep.event_type),
         FTSLiquidityConfirmationModeToString(
            sweep.confirmation_mode),
         TimeToString(
            sweep.event_time,
            TIME_DATE|TIME_SECONDS),
         sweep.event_bar_shift,
         sweep.pool_level,
         sweep.penetration_price,
         sweep.rejection_close,
         sweep.penetration_distance,
         sweep.rejection_distance,
         sweep.wick_crossed ?
            "true" :
            "false",
         sweep.close_crossed ?
            "true" :
            "false",
         sweep.closed_back_inside ?
            "true" :
            "false",
         sweep.structure_confirmed ?
            "true" :
            "false",
         sweep.valid ?
            "true" :
            "false"));
  }
  
  //+------------------------------------------------------------------+
//| Result of one swing-liquidity pool detection scan.               |
//+------------------------------------------------------------------+
struct SFTSLiquidityPoolDetectionResult
  {
   SFTSLiquidityPool pools[];

   string            symbol;
   ENUM_TIMEFRAMES   timeframe;

   int               input_swing_count;
   int               evaluated_swing_count;
   int               detected_pool_count;

   int               buy_side_pool_count;
   int               sell_side_pool_count;

   int               swing_high_pool_count;
   int               swing_low_pool_count;

   int               internal_pool_count;
   int               external_pool_count;

   int               duplicate_rejection_count;
   int               unsupported_swing_count;

   double            point_size;
   double            tick_size;
   double            equality_tolerance_price;
   double            zone_half_width_price;

   datetime          first_pool_time;
   datetime          last_pool_time;
   datetime          scan_time;

   bool              input_valid;
   bool              succeeded;
   bool              valid;

   string            error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(pools);

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      input_swing_count =
         0;

      evaluated_swing_count =
         0;

      detected_pool_count =
         0;

      buy_side_pool_count =
         0;

      sell_side_pool_count =
         0;

      swing_high_pool_count =
         0;

      swing_low_pool_count =
         0;

      internal_pool_count =
         0;

      external_pool_count =
         0;

      duplicate_rejection_count =
         0;

      unsupported_swing_count =
         0;

      point_size =
         0.0;

      tick_size =
         0.0;

      equality_tolerance_price =
         0.0;

      zone_half_width_price =
         0.0;

      first_pool_time =
         0;

      last_pool_time =
         0;

      scan_time =
         0;

      input_valid =
         false;

      succeeded =
         false;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one pool is available.                           |
   //+------------------------------------------------------------------+
   bool HasPool(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < detected_pool_count &&
         index < ArraySize(pools));
     }
  };

//+------------------------------------------------------------------+
//| Validate complete pool-detection result.                         |
//+------------------------------------------------------------------+
bool FTSValidateLiquidityPoolDetectionResult(
   SFTSLiquidityPoolDetectionResult &result,
   string                           &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Liquidity pool detection did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Liquidity pool detection result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Liquidity pool detection input was invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Liquidity pool detection symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Liquidity pool detection timeframe is invalid.";

      return(false);
     }

   if(result.input_swing_count <= 0 ||
      result.evaluated_swing_count < 0 ||
      result.detected_pool_count < 0 ||
      result.buy_side_pool_count < 0 ||
      result.sell_side_pool_count < 0 ||
      result.swing_high_pool_count < 0 ||
      result.swing_low_pool_count < 0 ||
      result.internal_pool_count < 0 ||
      result.external_pool_count < 0 ||
      result.duplicate_rejection_count < 0 ||
      result.unsupported_swing_count < 0)
     {
      error_message =
         "Liquidity pool detection contains an invalid counter.";

      return(false);
     }

   if(result.evaluated_swing_count >
      result.input_swing_count)
     {
      error_message =
         "Evaluated swing count exceeds input swing count.";

      return(false);
     }

   if(result.detected_pool_count !=
      ArraySize(result.pools))
     {
      error_message =
         StringFormat(
            "Detected pool count mismatch: recorded=%d array=%d.",
            result.detected_pool_count,
            ArraySize(result.pools));

      return(false);
     }

   if(result.detected_pool_count !=
      result.buy_side_pool_count+
      result.sell_side_pool_count)
     {
      error_message =
         "Buy-side and sell-side pool totals do not equal all pools.";

      return(false);
     }

   if(result.detected_pool_count !=
      result.swing_high_pool_count+
      result.swing_low_pool_count)
     {
      error_message =
         "Swing-high and swing-low pool totals do not equal all pools.";

      return(false);
     }

   if(result.detected_pool_count !=
      result.internal_pool_count+
      result.external_pool_count)
     {
      error_message =
         "Internal and external pool totals do not equal all pools.";

      return(false);
     }

   if(result.detected_pool_count >
      FTS_MAX_LIQUIDITY_POOLS)
     {
      error_message =
         "Liquidity pool detection exceeds pool capacity.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.point_size) ||
      result.point_size <= 0.0)
     {
      error_message =
         "Liquidity detection point size is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.tick_size) ||
      result.tick_size <= 0.0)
     {
      error_message =
         "Liquidity detection tick size is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.equality_tolerance_price) ||
      result.equality_tolerance_price < 0.0)
     {
      error_message =
         "Liquidity detection equality tolerance is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.zone_half_width_price) ||
      result.zone_half_width_price < 0.0)
     {
      error_message =
         "Liquidity detection zone width is invalid.";

      return(false);
     }

   datetime previous_creation_time =
      0;

   for(int i = 0;
       i < result.detected_pool_count;
       i++)
     {
      string pool_error =
         "";

      if(!FTSValidateLiquidityPool(
            result.pools[i],
            pool_error))
        {
         error_message =
            StringFormat(
               "Detected liquidity pool %d is invalid: %s",
               i,
               pool_error);

         return(false);
        }

      if(result.pools[i].symbol !=
         result.symbol)
        {
         error_message =
            StringFormat(
               "Liquidity pool %d has a mismatched symbol.",
               i);

         return(false);
        }

      if(result.pools[i].timeframe !=
         result.timeframe)
        {
         error_message =
            StringFormat(
               "Liquidity pool %d has a mismatched timeframe.",
               i);

         return(false);
        }

      if(i > 0 &&
         result.pools[i].creation_time <
            previous_creation_time)
        {
         error_message =
            "Liquidity pool output is not chronological.";

         return(false);
        }

      previous_creation_time =
         result.pools[i].creation_time;
     }

   if(result.detected_pool_count > 0)
     {
      if(result.first_pool_time !=
            result.pools[0].creation_time ||
         result.last_pool_time !=
            result.pools[
               result.detected_pool_count-1].creation_time)
        {
         error_message =
            "Liquidity pool boundary timestamps do not match the result array.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable pool-detection result.                           |
//+------------------------------------------------------------------+
string FTSLiquidityPoolDetectionResultToString(
   SFTSLiquidityPoolDetectionResult &result)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s input_swings=%d evaluated=%d "
         "pools=%d buy_side=%d sell_side=%d swing_high=%d "
         "swing_low=%d internal=%d external=%d duplicates=%d "
         "unsupported=%d point=%.10f tick=%.10f "
         "equality_tolerance=%.10f zone_half_width=%.10f valid=%s",
         result.symbol,
         EnumToString(
            result.timeframe),
         result.input_swing_count,
         result.evaluated_swing_count,
         result.detected_pool_count,
         result.buy_side_pool_count,
         result.sell_side_pool_count,
         result.swing_high_pool_count,
         result.swing_low_pool_count,
         result.internal_pool_count,
         result.external_pool_count,
         result.duplicate_rejection_count,
         result.unsupported_swing_count,
         result.point_size,
         result.tick_size,
         result.equality_tolerance_price,
         result.zone_half_width_price,
         result.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Confirmed swing-liquidity pool detector.                         |
//+------------------------------------------------------------------+
class CFTSLiquidityPoolDetector
  {
private:
   string                       m_symbol;

   SFTSLiquidityEngineConfig    m_config;

   double                       m_point_size;
   double                       m_tick_size;
   double                       m_equality_tolerance_price;
   double                       m_zone_half_width_price;

   ulong                        m_next_pool_id;

   bool                         m_initialized;

   //+------------------------------------------------------------------+
   //| Return usable current time.                                     |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time =
         TimeCurrent();

      if(current_time <= 0)
         current_time =
            TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Normalize price to symbol tick-size grid.                       |
   //+------------------------------------------------------------------+
   double NormalizeToTickSize(
      const double price)
     {
      if(!MathIsValidNumber(
            price) ||
         m_tick_size <= 0.0)
         return(price);

      const double tick_count =
         MathRound(
            price/
            m_tick_size);

      return(
         tick_count*
         m_tick_size);
     }

   //+------------------------------------------------------------------+
   //| Validate input swing sequence.                                  |
   //+------------------------------------------------------------------+
   bool ValidateInputSwings(
      SFTSSwingPoint &swings[],
      const int       swing_count,
      ENUM_TIMEFRAMES &timeframe,
      string         &error_message)
     {
      timeframe =
         PERIOD_CURRENT;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Liquidity pool detector is not initialized.";

         return(false);
        }

      if(swing_count <= 0 ||
         swing_count >
            ArraySize(swings))
        {
         error_message =
            "Liquidity pool detector received an invalid swing count.";

         return(false);
        }

      if(swing_count >
         FTS_MAX_STRUCTURE_POINTS)
        {
         error_message =
            "Liquidity pool detector input exceeds structural capacity.";

         return(false);
        }

      timeframe =
         swings[0].timeframe;

      if(!FTSIsValidTimeframe(
            timeframe))
        {
         error_message =
            "Liquidity pool detector input timeframe is invalid.";

         return(false);
        }

      datetime previous_time =
         0;

      for(int i = 0;
          i < swing_count;
          i++)
        {
         string swing_error =
            "";

         if(!FTSValidateSwingPoint(
               swings[i],
               swing_error))
           {
            error_message =
               StringFormat(
                  "Liquidity detector swing %d is invalid: %s",
                  i,
                  swing_error);

            return(false);
           }

         if(swings[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Liquidity detector input contains mixed timeframes at index %d.",
                  i);

            return(false);
           }

         if(i > 0 &&
            swings[i].time <
               previous_time)
           {
            error_message =
               StringFormat(
                  "Liquidity detector swings are not chronological at indexes %d and %d.",
                  i-1,
                  i);

            return(false);
           }

         if(i > 0 &&
            swings[i].time ==
               swings[i-1].time &&
            swings[i].type ==
               swings[i-1].type)
           {
            error_message =
               StringFormat(
                  "Liquidity detector input contains duplicate same-side swings at indexes %d and %d.",
                  i-1,
                  i);

            return(false);
           }

         previous_time =
            swings[i].time;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Map one swing to liquidity side.                               |
   //+------------------------------------------------------------------+
   ENUM_FTS_LIQUIDITY_SIDE ResolveLiquiditySide(
      const SFTSSwingPoint &swing)
     {
      if(swing.type ==
         FTS_SWING_HIGH)
         return(
            FTS_LIQUIDITY_BUY_SIDE);

      if(swing.type ==
         FTS_SWING_LOW)
         return(
            FTS_LIQUIDITY_SELL_SIDE);

      return(
         FTS_LIQUIDITY_SIDE_NONE);
     }

   //+------------------------------------------------------------------+
   //| Map one swing to initial source type.                           |
   //+------------------------------------------------------------------+
   ENUM_FTS_LIQUIDITY_SOURCE_TYPE ResolveSourceType(
      const SFTSSwingPoint &swing)
     {
      if(swing.type ==
         FTS_SWING_HIGH)
        {
         if(swing.classification ==
            FTS_STRUCTURE_EQUAL_HIGH)
            return(
               FTS_LIQUIDITY_SOURCE_EQUAL_HIGH);

         return(
            FTS_LIQUIDITY_SOURCE_SWING_HIGH);
        }

      if(swing.type ==
         FTS_SWING_LOW)
        {
         if(swing.classification ==
            FTS_STRUCTURE_EQUAL_LOW)
            return(
               FTS_LIQUIDITY_SOURCE_EQUAL_LOW);

         return(
            FTS_LIQUIDITY_SOURCE_SWING_LOW);
        }

      return(
         FTS_LIQUIDITY_SOURCE_NONE);
     }

   //+------------------------------------------------------------------+
   //| Resolve initial structural scope.                               |
   //+------------------------------------------------------------------+
   ENUM_FTS_LIQUIDITY_SCOPE ResolveScope(
      const SFTSSwingPoint &swing)
     {
      switch(swing.classification)
        {
         case FTS_STRUCTURE_HL:
         case FTS_STRUCTURE_LH:
            return(
               FTS_LIQUIDITY_INTERNAL);

         case FTS_STRUCTURE_HH:
         case FTS_STRUCTURE_LL:
         case FTS_STRUCTURE_EQUAL_HIGH:
         case FTS_STRUCTURE_EQUAL_LOW:
         case FTS_STRUCTURE_UNKNOWN:
         default:
            return(
               FTS_LIQUIDITY_EXTERNAL);
        }
     }

   //+------------------------------------------------------------------+
   //| Return whether configured scope permits the pool.               |
   //+------------------------------------------------------------------+
   bool IsScopeEnabled(
      const ENUM_FTS_LIQUIDITY_SCOPE scope)
     {
      if(scope ==
         FTS_LIQUIDITY_INTERNAL)
         return(
            m_config.detect_internal_liquidity);

      if(scope ==
         FTS_LIQUIDITY_EXTERNAL)
         return(
            m_config.detect_external_liquidity);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether configured source permits the pool.              |
   //+------------------------------------------------------------------+
   bool IsSourceEnabled(
      const ENUM_FTS_LIQUIDITY_SOURCE_TYPE source_type)
     {
      switch(source_type)
        {
         case FTS_LIQUIDITY_SOURCE_SWING_HIGH:
         case FTS_LIQUIDITY_SOURCE_SWING_LOW:
            return(
               m_config.detect_swing_liquidity);

         case FTS_LIQUIDITY_SOURCE_EQUAL_HIGH:
            return(
               m_config.detect_equal_high_liquidity);

         case FTS_LIQUIDITY_SOURCE_EQUAL_LOW:
            return(
               m_config.detect_equal_low_liquidity);

         default:
            return(false);
        }
     }

   //+------------------------------------------------------------------+
   //| Build one source reference from a confirmed swing.              |
   //+------------------------------------------------------------------+
   bool BuildSourceReference(
      const SFTSSwingPoint          &swing,
      const ENUM_FTS_LIQUIDITY_SOURCE_TYPE source_type,
      SFTSLiquiditySourceReference &source,
      string                       &error_message)
     {
      source.Reset();

      error_message =
         "";

      string swing_error =
         "";

      if(!FTSValidateSwingPoint(
            swing,
            swing_error))
        {
         error_message =
            StringFormat(
               "Cannot build liquidity source from invalid swing: %s",
               swing_error);

         return(false);
        }

      if(source_type ==
         FTS_LIQUIDITY_SOURCE_NONE)
        {
         error_message =
            "Cannot build liquidity source with undefined source type.";

         return(false);
        }

      source.source_time =
         swing.time;

      source.timeframe =
         swing.timeframe;

      source.source_shift =
         swing.shift;

      source.source_price =
         swing.price;

      source.source_type =
         source_type;

      source.structure_point_type =
         swing.type;

      source.structure_classification =
         swing.classification;

      source.confirmed =
         swing.confirmed;

      source.valid =
         true;

      if(!FTSValidateLiquiditySourceReference(
            source,
            error_message))
        {
         source.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build one initial active liquidity pool.                        |
   //+------------------------------------------------------------------+
   bool BuildPool(
      const SFTSSwingPoint &swing,
      SFTSLiquidityPool   &pool,
      string              &error_message)
     {
      pool.Reset();

      error_message =
         "";

      const ENUM_FTS_LIQUIDITY_SIDE side =
         ResolveLiquiditySide(
            swing);

      const ENUM_FTS_LIQUIDITY_SOURCE_TYPE source_type =
         ResolveSourceType(
            swing);

      const ENUM_FTS_LIQUIDITY_SCOPE scope =
         ResolveScope(
            swing);

      if(side ==
         FTS_LIQUIDITY_SIDE_NONE)
        {
         error_message =
            "Swing cannot be mapped to a liquidity side.";

         return(false);
        }

      if(source_type ==
         FTS_LIQUIDITY_SOURCE_NONE)
        {
         error_message =
            "Swing cannot be mapped to a liquidity source type.";

         return(false);
        }

      if(!IsSourceEnabled(
            source_type))
        {
         error_message =
            "Liquidity source type is disabled by configuration.";

         return(false);
        }

      if(!IsScopeEnabled(
            scope))
        {
         error_message =
            "Liquidity scope is disabled by configuration.";

         return(false);
        }

      SFTSLiquiditySourceReference source;
      source.Reset();

      if(!BuildSourceReference(
            swing,
            source_type,
            source,
            error_message))
         return(false);

      const double normalized_level =
         NormalizeToTickSize(
            swing.price);

      double zone_low =
         NormalizeToTickSize(
            normalized_level-
            m_zone_half_width_price);

      double zone_high =
         NormalizeToTickSize(
            normalized_level+
            m_zone_half_width_price);

      if(zone_low <= 0.0)
         zone_low =
            normalized_level;

      if(zone_high <
         zone_low)
        {
         const double temporary =
            zone_low;

         zone_low =
            zone_high;

         zone_high =
            temporary;
        }

      pool.pool_id =
         m_next_pool_id;

      pool.symbol =
         m_symbol;

      pool.timeframe =
         swing.timeframe;

      pool.side =
         side;

      pool.source_type =
         source_type;

      pool.scope =
         scope;

      pool.state =
         FTS_LIQUIDITY_POOL_ACTIVE;

      pool.strength =
         FTS_LIQUIDITY_STRENGTH_UNKNOWN;

      pool.primary_source =
         source;

      pool.secondary_source.Reset();

      pool.creation_time =
         swing.time;

      pool.last_update_time =
         swing.time;

      pool.creation_shift =
         swing.shift;

      pool.age_bars =
         0;

      pool.touch_count =
         0;

      pool.source_count =
         1;

      pool.level =
         normalized_level;

      pool.zone_low =
         zone_low;

      pool.zone_high =
         zone_high;

      pool.distance_from_market =
         0.0;

      pool.score =
         0.0;

      pool.raw_score =
         0.0;

      pool.equal_level_pool =
         false;

      pool.untouched =
         true;

      pool.swept =
         false;

      pool.consumed =
         false;

      pool.invalidated =
         false;

      pool.expired =
         false;

      pool.active =
         true;

      pool.valid =
         true;

      pool.invalidation_reason =
         "";

      pool.error_message =
         "";

      if(!FTSValidateLiquidityPool(
            pool,
            error_message))
        {
         pool.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether a pool duplicates one already emitted.           |
   //+------------------------------------------------------------------+
   bool ContainsDuplicatePool(
      SFTSLiquidityPool &pools[],
      const int          pool_count,
      const SFTSLiquidityPool &candidate)
     {
      for(int i = 0;
          i < pool_count;
          i++)
        {
         if(pools[i].side !=
            candidate.side)
            continue;

         if(pools[i].timeframe !=
            candidate.timeframe)
            continue;

         if(pools[i].primary_source.source_time ==
               candidate.primary_source.source_time &&
            pools[i].primary_source.source_type ==
               candidate.primary_source.source_type)
            return(true);

         if(MathAbs(
               pools[i].level-
               candidate.level) <=
            m_equality_tolerance_price &&
            pools[i].primary_source.structure_point_type ==
               candidate.primary_source.structure_point_type &&
            pools[i].primary_source.source_time ==
               candidate.primary_source.source_time)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Append one pool to bounded temporary storage.                   |
   //+------------------------------------------------------------------+
   bool AppendPool(
      SFTSLiquidityPool &temporary_pools[],
      int                &pool_count,
      const SFTSLiquidityPool &pool,
      string             &error_message)
     {
      error_message =
         "";

      if(pool_count < 0 ||
         pool_count >=
            FTS_MAX_LIQUIDITY_POOLS)
        {
         error_message =
            StringFormat(
               "Liquidity pool capacity of %d has been reached.",
               FTS_MAX_LIQUIDITY_POOLS);

         return(false);
        }

      if(pool_count >=
         ArraySize(temporary_pools))
        {
         error_message =
            "Temporary liquidity pool storage is exhausted.";

         return(false);
        }

      temporary_pools[pool_count] =
         pool;

      pool_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Increment result counters for one pool.                         |
   //+------------------------------------------------------------------+
   void CountPool(
      const SFTSLiquidityPool &pool,
      SFTSLiquidityPoolDetectionResult &result)
     {
      if(pool.side ==
         FTS_LIQUIDITY_BUY_SIDE)
         result.buy_side_pool_count++;
      else if(pool.side ==
              FTS_LIQUIDITY_SELL_SIDE)
         result.sell_side_pool_count++;

      if(pool.source_type ==
         FTS_LIQUIDITY_SOURCE_SWING_HIGH ||
         pool.source_type ==
         FTS_LIQUIDITY_SOURCE_EQUAL_HIGH)
         result.swing_high_pool_count++;

      if(pool.source_type ==
         FTS_LIQUIDITY_SOURCE_SWING_LOW ||
         pool.source_type ==
         FTS_LIQUIDITY_SOURCE_EQUAL_LOW)
         result.swing_low_pool_count++;

      if(pool.scope ==
         FTS_LIQUIDITY_INTERNAL)
         result.internal_pool_count++;
      else if(pool.scope ==
              FTS_LIQUIDITY_EXTERNAL)
         result.external_pool_count++;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSLiquidityPoolDetector()
     {
      m_symbol =
         "";

      m_point_size =
         0.0;

      m_tick_size =
         0.0;

      m_equality_tolerance_price =
         0.0;

      m_zone_half_width_price =
         0.0;

      m_next_pool_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize detector for one symbol.                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                symbol,
      SFTSLiquidityEngineConfig  &configuration,
      string                     &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Liquidity pool detector is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Liquidity pool detector symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      double point_size =
         0.0;

      ResetLastError();

      if(!SymbolInfoDouble(
            symbol,
            SYMBOL_POINT,
            point_size))
        {
         error_message =
            StringFormat(
               "Unable to read point size for symbol %s. Error=%d.",
               symbol,
               GetLastError());

         return(false);
        }

      if(!MathIsValidNumber(
            point_size) ||
         point_size <= 0.0)
        {
         error_message =
            StringFormat(
               "Symbol %s has an invalid point size.",
               symbol);

         return(false);
        }

      double tick_size =
         0.0;

      ResetLastError();

      if(!SymbolInfoDouble(
            symbol,
            SYMBOL_TRADE_TICK_SIZE,
            tick_size))
        {
         tick_size =
            point_size;
        }

      if(!MathIsValidNumber(
            tick_size) ||
         tick_size <= 0.0)
         tick_size =
            point_size;

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_point_size =
         point_size;

      m_tick_size =
         tick_size;

      m_equality_tolerance_price =
         m_point_size*
         (double)m_config.equal_level_tolerance_points;

      m_zone_half_width_price =
         m_point_size*
         (double)m_config.zone_half_width_points;

      m_next_pool_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down detector.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_point_size =
         0.0;

      m_tick_size =
         0.0;

      m_equality_tolerance_price =
         0.0;

      m_zone_half_width_price =
         0.0;

      m_next_pool_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Detect initial liquidity pools from confirmed swings.           |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSSwingPoint                    &swings[],
      const int                          swing_count,
      SFTSLiquidityStatistics           &statistics,
      SFTSLiquidityPoolDetectionResult  &result,
      string                            &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.scan_time =
         SafeCurrentTime();

      statistics.scan_attempts++;

      ENUM_TIMEFRAMES timeframe =
         PERIOD_CURRENT;

      if(!ValidateInputSwings(
            swings,
            swing_count,
            timeframe,
            error_message))
        {
         statistics.failed_scans++;

         statistics.last_failure_time =
            result.scan_time;

         statistics.last_error =
            error_message;

         result.error_message =
            error_message;

         return(false);
        }

      result.symbol =
         m_symbol;

      result.timeframe =
         timeframe;

      result.input_swing_count =
         swing_count;

      result.point_size =
         m_point_size;

      result.tick_size =
         m_tick_size;

      result.equality_tolerance_price =
         m_equality_tolerance_price;

      result.zone_half_width_price =
         m_zone_half_width_price;

      result.input_valid =
         true;

      const int maximum_output =
         MathMin(
            swing_count,
            FTS_MAX_LIQUIDITY_POOLS);

      SFTSLiquidityPool temporary_pools[];

      const int resized =
         ArrayResize(
            temporary_pools,
            maximum_output);

      if(resized !=
         maximum_output)
        {
         error_message =
            StringFormat(
               "Unable to allocate temporary storage for %d liquidity pools.",
               maximum_output);

         statistics.failed_scans++;

         statistics.last_failure_time =
            result.scan_time;

         statistics.last_error =
            error_message;

         result.error_message =
            error_message;

         return(false);
        }

      int pool_count =
         0;

      for(int i = 0;
          i < swing_count;
          i++)
        {
         result.evaluated_swing_count++;

         const ENUM_FTS_LIQUIDITY_SIDE side =
            ResolveLiquiditySide(
               swings[i]);

         if(side ==
            FTS_LIQUIDITY_SIDE_NONE)
           {
            result.unsupported_swing_count++;

            continue;
           }

         const ENUM_FTS_LIQUIDITY_SOURCE_TYPE source_type =
            ResolveSourceType(
               swings[i]);

         const ENUM_FTS_LIQUIDITY_SCOPE scope =
            ResolveScope(
               swings[i]);

         if(!IsSourceEnabled(
               source_type) ||
            !IsScopeEnabled(
               scope))
            continue;

         SFTSLiquidityPool pool;
         pool.Reset();

         string pool_error =
            "";

         if(!BuildPool(
               swings[i],
               pool,
               pool_error))
           {
            ArrayFree(
               temporary_pools);

            error_message =
               StringFormat(
                  "Unable to build liquidity pool from swing %d: %s",
                  i,
                  pool_error);

            statistics.failed_scans++;

            statistics.last_failure_time =
               result.scan_time;

            statistics.last_error =
               error_message;

            result.error_message =
               error_message;

            return(false);
           }

         if(ContainsDuplicatePool(
               temporary_pools,
               pool_count,
               pool))
           {
            result.duplicate_rejection_count++;

            statistics.duplicate_pool_rejections++;

            continue;
           }

         if(!AppendPool(
               temporary_pools,
               pool_count,
               pool,
               pool_error))
           {
            ArrayFree(
               temporary_pools);

            error_message =
               pool_error;

            statistics.failed_scans++;

            statistics.last_failure_time =
               result.scan_time;

            statistics.last_error =
               error_message;

            result.error_message =
               error_message;

            return(false);
           }

         CountPool(
            pool,
            result);

         m_next_pool_id++;
        }

      if(pool_count > 0)
        {
         const int output_resized =
            ArrayResize(
               result.pools,
               pool_count);

         if(output_resized !=
            pool_count)
           {
            ArrayFree(
               temporary_pools);

            error_message =
               StringFormat(
                  "Unable to allocate final storage for %d liquidity pools.",
                  pool_count);

            statistics.failed_scans++;

            statistics.last_failure_time =
               result.scan_time;

            statistics.last_error =
               error_message;

            result.error_message =
               error_message;

            return(false);
           }

         for(int i = 0;
             i < pool_count;
             i++)
           {
            result.pools[i] =
               temporary_pools[i];
           }

         result.first_pool_time =
            result.pools[0].creation_time;

         result.last_pool_time =
            result.pools[
               pool_count-1].creation_time;
        }

      ArrayFree(
         temporary_pools);

      result.detected_pool_count =
         pool_count;

      result.succeeded =
         true;

      result.valid =
         true;

      statistics.successful_scans++;

      statistics.pools_detected +=
         (ulong)pool_count;

      statistics.buy_side_pools +=
         (ulong)result.buy_side_pool_count;

      statistics.sell_side_pools +=
         (ulong)result.sell_side_pool_count;

      statistics.swing_high_pools +=
         (ulong)result.swing_high_pool_count;

      statistics.swing_low_pools +=
         (ulong)result.swing_low_pool_count;

      statistics.internal_pools +=
         (ulong)result.internal_pool_count;

      statistics.external_pools +=
         (ulong)result.external_pool_count;

      statistics.active_pools +=
         (ulong)pool_count;

      statistics.last_scan_time =
         result.scan_time;

      statistics.last_success_time =
         result.scan_time;

      statistics.last_error =
         "";

      if(pool_count > 0)
         statistics.last_pool_time =
            result.last_pool_time;

      string validation_error =
         "";

      if(!FTSValidateLiquidityPoolDetectionResult(
            result,
            validation_error))
        {
         result.succeeded =
            false;

         result.valid =
            false;

         result.error_message =
            validation_error;

         error_message =
            validation_error;

         statistics.successful_scans--;

         statistics.failed_scans++;

         statistics.last_failure_time =
            result.scan_time;

         statistics.last_error =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detect directly from persistent Market Structure history.       |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSMarketStructureSwingHistory      &history,
      SFTSLiquidityStatistics              &statistics,
      SFTSLiquidityPoolDetectionResult     &result,
      string                               &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!history.valid)
        {
         error_message =
            "Cannot detect liquidity from invalid Market Structure history.";

         result.error_message =
            error_message;

         return(false);
        }

      if(history.copied_count <= 0 ||
         history.copied_count >
            ArraySize(history.swings))
        {
         error_message =
            "Market Structure swing-history count is invalid.";

         result.error_message =
            error_message;

         return(false);
        }

      return(
         Detect(
            history.swings,
            history.copied_count,
            statistics,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return configured symbol.                                       |
   //+------------------------------------------------------------------+
   string Symbol()
     {
      return(m_symbol);
     }

   //+------------------------------------------------------------------+
   //| Return symbol point size.                                       |
   //+------------------------------------------------------------------+
   double PointSize()
     {
      return(m_point_size);
     }

   //+------------------------------------------------------------------+
   //| Return symbol tick size.                                        |
   //+------------------------------------------------------------------+
   double TickSize()
     {
      return(m_tick_size);
     }

   //+------------------------------------------------------------------+
   //| Return equal-level tolerance in price units.                    |
   //+------------------------------------------------------------------+
   double EqualityTolerancePrice()
     {
      return(m_equality_tolerance_price);
     }

   //+------------------------------------------------------------------+
   //| Return zone half-width in price units.                          |
   //+------------------------------------------------------------------+
   double ZoneHalfWidthPrice()
     {
      return(m_zone_half_width_price);
     }

   //+------------------------------------------------------------------+
   //| Return next generated pool identifier.                          |
   //+------------------------------------------------------------------+
   ulong NextPoolId()
     {
      return(m_next_pool_id);
     }
  };
  
  //+------------------------------------------------------------------+
//| One temporary equal-liquidity cluster.                           |
//+------------------------------------------------------------------+
struct SFTSEqualLiquidityCluster
  {
   int                            swing_indexes[];

   ENUM_FTS_LIQUIDITY_SIDE        side;
   ENUM_TIMEFRAMES                timeframe;

   int                            touch_count;

   double                         minimum_price;
   double                         maximum_price;
   double                         average_price;
   double                         normalized_level;

   datetime                       first_source_time;
   datetime                       last_source_time;

   bool                           valid;

   string                         error_message;

   //+------------------------------------------------------------------+
   //| Reset cluster.                                                   |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         swing_indexes);

      side =
         FTS_LIQUIDITY_SIDE_NONE;

      timeframe =
         PERIOD_CURRENT;

      touch_count =
         0;

      minimum_price =
         0.0;

      maximum_price =
         0.0;

      average_price =
         0.0;

      normalized_level =
         0.0;

      first_source_time =
         0;

      last_source_time =
         0;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one touch index exists.                          |
   //+------------------------------------------------------------------+
   bool HasTouch(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < touch_count &&
         index < ArraySize(
            swing_indexes));
     }
  };

//+------------------------------------------------------------------+
//| Complete result of equal-level liquidity detection.              |
//+------------------------------------------------------------------+
struct SFTSEqualLiquidityDetectionResult
  {
   SFTSLiquidityPool pools[];

   int               superseded_single_pool_indexes[];

   string            symbol;
   ENUM_TIMEFRAMES   timeframe;

   int               input_swing_count;
   int               evaluated_high_count;
   int               evaluated_low_count;

   int               cluster_attempt_count;
   int               accepted_cluster_count;
   int               rejected_cluster_count;

   int               equal_high_pool_count;
   int               equal_low_pool_count;

   int               total_cluster_touch_count;
   int               superseded_single_pool_count;

   double            point_size;
   double            tick_size;
   double            equality_tolerance_price;
   double            zone_half_width_price;

   datetime          first_pool_time;
   datetime          last_pool_time;
   datetime          scan_time;

   bool              input_valid;
   bool              succeeded;
   bool              valid;

   string            error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         pools);

      ArrayFree(
         superseded_single_pool_indexes);

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      input_swing_count =
         0;

      evaluated_high_count =
         0;

      evaluated_low_count =
         0;

      cluster_attempt_count =
         0;

      accepted_cluster_count =
         0;

      rejected_cluster_count =
         0;

      equal_high_pool_count =
         0;

      equal_low_pool_count =
         0;

      total_cluster_touch_count =
         0;

      superseded_single_pool_count =
         0;

      point_size =
         0.0;

      tick_size =
         0.0;

      equality_tolerance_price =
         0.0;

      zone_half_width_price =
         0.0;

      first_pool_time =
         0;

      last_pool_time =
         0;

      scan_time =
         0;

      input_valid =
         false;

      succeeded =
         false;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one equal-level pool is available.               |
   //+------------------------------------------------------------------+
   bool HasPool(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index <
            accepted_cluster_count &&
         index <
            ArraySize(
               pools));
     }

   //+------------------------------------------------------------------+
   //| Return whether one superseded pool index is available.          |
   //+------------------------------------------------------------------+
   bool HasSupersededPoolIndex(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index <
            superseded_single_pool_count &&
         index <
            ArraySize(
               superseded_single_pool_indexes));
     }
  };

//+------------------------------------------------------------------+
//| Validate one equal-liquidity cluster.                            |
//+------------------------------------------------------------------+
bool FTSValidateEqualLiquidityCluster(
   SFTSEqualLiquidityCluster &cluster,
   const int                  minimum_touches,
   string                    &error_message)
  {
   error_message =
      "";

   if(!cluster.valid)
     {
      error_message =
         "Equal-liquidity cluster is not marked valid.";

      return(false);
     }

   if(cluster.side !=
         FTS_LIQUIDITY_BUY_SIDE &&
      cluster.side !=
         FTS_LIQUIDITY_SELL_SIDE)
     {
      error_message =
         "Equal-liquidity cluster side is invalid.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         cluster.timeframe))
     {
      error_message =
         "Equal-liquidity cluster timeframe is invalid.";

      return(false);
     }

   if(cluster.touch_count <
      minimum_touches)
     {
      error_message =
         StringFormat(
            "Equal-liquidity cluster has %d touches; at least %d are required.",
            cluster.touch_count,
            minimum_touches);

      return(false);
     }

   if(cluster.touch_count !=
      ArraySize(
         cluster.swing_indexes))
     {
      error_message =
         "Equal-liquidity cluster touch count does not match index storage.";

      return(false);
     }

   if(!MathIsValidNumber(
         cluster.minimum_price) ||
      !MathIsValidNumber(
         cluster.maximum_price) ||
      !MathIsValidNumber(
         cluster.average_price) ||
      !MathIsValidNumber(
         cluster.normalized_level))
     {
      error_message =
         "Equal-liquidity cluster contains a non-finite price.";

      return(false);
     }

   if(cluster.minimum_price <= 0.0 ||
      cluster.maximum_price <= 0.0 ||
      cluster.average_price <= 0.0 ||
      cluster.normalized_level <= 0.0)
     {
      error_message =
         "Equal-liquidity cluster prices must be positive.";

      return(false);
     }

   if(cluster.minimum_price >
      cluster.maximum_price)
     {
      error_message =
         "Equal-liquidity cluster minimum exceeds maximum.";

      return(false);
     }

   if(cluster.average_price <
         cluster.minimum_price ||
      cluster.average_price >
         cluster.maximum_price)
     {
      error_message =
         "Equal-liquidity cluster average lies outside its range.";

      return(false);
     }

   if(cluster.first_source_time <= 0 ||
      cluster.last_source_time <= 0 ||
      cluster.last_source_time <
         cluster.first_source_time)
     {
      error_message =
         "Equal-liquidity cluster timestamps are invalid.";

      return(false);
     }

   for(int i = 0;
       i <
          cluster.touch_count;
       i++)
     {
      if(cluster.swing_indexes[i] < 0)
        {
         error_message =
            StringFormat(
               "Equal-liquidity cluster contains an invalid swing index at position %d.",
               i);

         return(false);
        }

      for(int previous = 0;
          previous < i;
          previous++)
        {
         if(cluster.swing_indexes[previous] ==
            cluster.swing_indexes[i])
           {
            error_message =
               "Equal-liquidity cluster contains a duplicate swing index.";

            return(false);
           }
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate equal-liquidity detection result.                       |
//+------------------------------------------------------------------+
bool FTSValidateEqualLiquidityDetectionResult(
   SFTSEqualLiquidityDetectionResult &result,
   string                            &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Equal-liquidity detection did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Equal-liquidity detection result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Equal-liquidity detection input is invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Equal-liquidity detection symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Equal-liquidity detection timeframe is invalid.";

      return(false);
     }

   if(result.input_swing_count <= 0 ||
      result.evaluated_high_count < 0 ||
      result.evaluated_low_count < 0 ||
      result.cluster_attempt_count < 0 ||
      result.accepted_cluster_count < 0 ||
      result.rejected_cluster_count < 0 ||
      result.equal_high_pool_count < 0 ||
      result.equal_low_pool_count < 0 ||
      result.total_cluster_touch_count < 0 ||
      result.superseded_single_pool_count < 0)
     {
      error_message =
         "Equal-liquidity detection contains an invalid counter.";

      return(false);
     }

   if(result.evaluated_high_count+
      result.evaluated_low_count >
      result.input_swing_count)
     {
      error_message =
         "Evaluated equal-liquidity swings exceed input swings.";

      return(false);
     }

   if(result.accepted_cluster_count !=
      ArraySize(
         result.pools))
     {
      error_message =
         StringFormat(
            "Equal-liquidity pool count mismatch: recorded=%d array=%d.",
            result.accepted_cluster_count,
            ArraySize(
               result.pools));

      return(false);
     }

   if(result.accepted_cluster_count !=
      result.equal_high_pool_count+
      result.equal_low_pool_count)
     {
      error_message =
         "Equal-high and equal-low totals do not equal accepted clusters.";

      return(false);
     }

   if(result.accepted_cluster_count >
      FTS_MAX_LIQUIDITY_POOLS)
     {
      error_message =
         "Equal-liquidity pool count exceeds capacity.";

      return(false);
     }

   if(result.superseded_single_pool_count !=
      ArraySize(
         result.superseded_single_pool_indexes))
     {
      error_message =
         "Superseded pool count does not match index storage.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.point_size) ||
      result.point_size <= 0.0)
     {
      error_message =
         "Equal-liquidity result point size is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.tick_size) ||
      result.tick_size <= 0.0)
     {
      error_message =
         "Equal-liquidity result tick size is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.equality_tolerance_price) ||
      result.equality_tolerance_price < 0.0)
     {
      error_message =
         "Equal-liquidity result tolerance is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.zone_half_width_price) ||
      result.zone_half_width_price < 0.0)
     {
      error_message =
         "Equal-liquidity result zone width is invalid.";

      return(false);
     }

   datetime previous_creation_time =
      0;

   int calculated_touch_count =
      0;

   for(int i = 0;
       i <
          result.accepted_cluster_count;
       i++)
     {
      string pool_error =
         "";

      if(!FTSValidateLiquidityPool(
            result.pools[i],
            pool_error))
        {
         error_message =
            StringFormat(
               "Equal-liquidity pool %d is invalid: %s",
               i,
               pool_error);

         return(false);
        }

      if(!result.pools[i].equal_level_pool)
        {
         error_message =
            StringFormat(
               "Equal-liquidity result pool %d is not marked as an equal-level pool.",
               i);

         return(false);
        }

      if(result.pools[i].source_count < 2)
        {
         error_message =
            StringFormat(
               "Equal-liquidity result pool %d has fewer than two sources.",
               i);

         return(false);
        }

      if(result.pools[i].source_type !=
            FTS_LIQUIDITY_SOURCE_EQUAL_HIGH &&
         result.pools[i].source_type !=
            FTS_LIQUIDITY_SOURCE_EQUAL_LOW)
        {
         error_message =
            StringFormat(
               "Equal-liquidity result pool %d has an invalid source type.",
               i);

         return(false);
        }

      if(result.pools[i].symbol !=
         result.symbol)
        {
         error_message =
            "Equal-liquidity result contains a mismatched pool symbol.";

         return(false);
        }

      if(result.pools[i].timeframe !=
         result.timeframe)
        {
         error_message =
            "Equal-liquidity result contains a mismatched pool timeframe.";

         return(false);
        }

      if(i > 0 &&
         result.pools[i].creation_time <
            previous_creation_time)
        {
         error_message =
            "Equal-liquidity pools are not chronological.";

         return(false);
        }

      calculated_touch_count +=
         result.pools[i].source_count;

      previous_creation_time =
         result.pools[i].creation_time;
     }

   if(calculated_touch_count !=
      result.total_cluster_touch_count)
     {
      error_message =
         StringFormat(
            "Equal-liquidity touch accounting mismatch: recorded=%d calculated=%d.",
            result.total_cluster_touch_count,
            calculated_touch_count);

      return(false);
     }

   for(int i = 0;
       i <
          result.superseded_single_pool_count;
       i++)
     {
      if(result.superseded_single_pool_indexes[i] < 0)
        {
         error_message =
            "Equal-liquidity result contains an invalid superseded pool index.";

         return(false);
        }

      for(int previous = 0;
          previous < i;
          previous++)
        {
         if(result.superseded_single_pool_indexes[previous] ==
            result.superseded_single_pool_indexes[i])
           {
            error_message =
               "Equal-liquidity result contains a duplicate superseded pool index.";

            return(false);
           }
        }
     }

   if(result.accepted_cluster_count > 0)
     {
      if(result.first_pool_time !=
            result.pools[0].creation_time ||
         result.last_pool_time !=
            result.pools[
               result.accepted_cluster_count-1].creation_time)
        {
         error_message =
            "Equal-liquidity result boundary timestamps are inconsistent.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable equal-liquidity detection summary.               |
//+------------------------------------------------------------------+
string FTSEqualLiquidityDetectionResultToString(
   SFTSEqualLiquidityDetectionResult &result)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s swings=%d highs=%d lows=%d "
         "cluster_attempts=%d accepted=%d rejected=%d "
         "equal_highs=%d equal_lows=%d touches=%d superseded=%d "
         "point=%.10f tick=%.10f tolerance=%.10f "
         "zone_half_width=%.10f valid=%s",
         result.symbol,
         EnumToString(
            result.timeframe),
         result.input_swing_count,
         result.evaluated_high_count,
         result.evaluated_low_count,
         result.cluster_attempt_count,
         result.accepted_cluster_count,
         result.rejected_cluster_count,
         result.equal_high_pool_count,
         result.equal_low_pool_count,
         result.total_cluster_touch_count,
         result.superseded_single_pool_count,
         result.point_size,
         result.tick_size,
         result.equality_tolerance_price,
         result.zone_half_width_price,
         result.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Equal-high and equal-low liquidity detector.                     |
//+------------------------------------------------------------------+
class CFTSEqualLiquidityDetector
  {
private:
   string                      m_symbol;

   SFTSLiquidityEngineConfig   m_config;

   double                      m_point_size;
   double                      m_tick_size;
   double                      m_equality_tolerance_price;
   double                      m_zone_half_width_price;

   ulong                       m_next_pool_id;

   bool                        m_initialized;

   //+------------------------------------------------------------------+
   //| Return usable current time.                                     |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time =
         TimeCurrent();

      if(current_time <= 0)
         current_time =
            TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Normalize price to tradable tick grid.                          |
   //+------------------------------------------------------------------+
   double NormalizeToTickSize(
      const double price)
     {
      if(!MathIsValidNumber(
            price) ||
         m_tick_size <= 0.0)
         return(price);

      const double ticks =
         MathRound(
            price/
            m_tick_size);

      return(
         ticks*
         m_tick_size);
     }

   //+------------------------------------------------------------------+
   //| Resolve liquidity side from swing.                              |
   //+------------------------------------------------------------------+
   ENUM_FTS_LIQUIDITY_SIDE ResolveSide(
      SFTSSwingPoint &swing)
     {
      if(swing.type ==
         FTS_SWING_HIGH)
         return(
            FTS_LIQUIDITY_BUY_SIDE);

      if(swing.type ==
         FTS_SWING_LOW)
         return(
            FTS_LIQUIDITY_SELL_SIDE);

      return(
         FTS_LIQUIDITY_SIDE_NONE);
     }

   //+------------------------------------------------------------------+
   //| Return whether side is enabled.                                 |
   //+------------------------------------------------------------------+
   bool IsSideEnabled(
      const ENUM_FTS_LIQUIDITY_SIDE side)
     {
      if(side ==
         FTS_LIQUIDITY_BUY_SIDE)
         return(
            m_config.detect_equal_high_liquidity);

      if(side ==
         FTS_LIQUIDITY_SELL_SIDE)
         return(
            m_config.detect_equal_low_liquidity);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Validate chronological swing input.                             |
   //+------------------------------------------------------------------+
   bool ValidateInputSwings(
      SFTSSwingPoint &swings[],
      const int       swing_count,
      ENUM_TIMEFRAMES &timeframe,
      string         &error_message)
     {
      timeframe =
         PERIOD_CURRENT;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Equal-liquidity detector is not initialized.";

         return(false);
        }

      if(swing_count <= 0 ||
         swing_count >
            ArraySize(
               swings))
        {
         error_message =
            "Equal-liquidity detector received an invalid swing count.";

         return(false);
        }

      if(swing_count >
         FTS_MAX_STRUCTURE_POINTS)
        {
         error_message =
            "Equal-liquidity detector input exceeds structural capacity.";

         return(false);
        }

      timeframe =
         swings[0].timeframe;

      if(!FTSIsValidTimeframe(
            timeframe))
        {
         error_message =
            "Equal-liquidity detector input timeframe is invalid.";

         return(false);
        }

      datetime previous_time =
         0;

      for(int i = 0;
          i < swing_count;
          i++)
        {
         string swing_error =
            "";

         if(!FTSValidateSwingPoint(
               swings[i],
               swing_error))
           {
            error_message =
               StringFormat(
                  "Equal-liquidity input swing %d is invalid: %s",
                  i,
                  swing_error);

            return(false);
           }

         if(swings[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Equal-liquidity input contains mixed timeframes at index %d.",
                  i);

            return(false);
           }

         if(i > 0 &&
            swings[i].time <
               previous_time)
           {
            error_message =
               StringFormat(
                  "Equal-liquidity input is not chronological at indexes %d and %d.",
                  i-1,
                  i);

            return(false);
           }

         if(i > 0 &&
            swings[i].time ==
               swings[i-1].time &&
            swings[i].type ==
               swings[i-1].type)
           {
            error_message =
               StringFormat(
                  "Equal-liquidity input contains duplicate same-side swings at indexes %d and %d.",
                  i-1,
                  i);

            return(false);
           }

         previous_time =
            swings[i].time;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build source reference.                                         |
   //+------------------------------------------------------------------+
   bool BuildSourceReference(
      SFTSSwingPoint                  &swing,
      const ENUM_FTS_LIQUIDITY_SOURCE_TYPE source_type,
      SFTSLiquiditySourceReference   &source,
      string                         &error_message)
     {
      source.Reset();

      error_message =
         "";

      string swing_error =
         "";

      if(!FTSValidateSwingPoint(
            swing,
            swing_error))
        {
         error_message =
            StringFormat(
               "Cannot build equal-liquidity source from invalid swing: %s",
               swing_error);

         return(false);
        }

      source.source_time =
         swing.time;

      source.timeframe =
         swing.timeframe;

      source.source_shift =
         swing.shift;

      source.source_price =
         swing.price;

      source.source_type =
         source_type;

      source.structure_point_type =
         swing.type;

      source.structure_classification =
         swing.classification;

      source.confirmed =
         true;

      source.valid =
         true;

      if(!FTSValidateLiquiditySourceReference(
            source,
            error_message))
        {
         source.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append one swing index to cluster.                              |
   //+------------------------------------------------------------------+
   bool AppendClusterIndex(
      SFTSEqualLiquidityCluster &cluster,
      const int                  swing_index,
      string                    &error_message)
     {
      error_message =
         "";

      const int current_count =
         ArraySize(
            cluster.swing_indexes);

      if(current_count >=
         FTS_MAX_EQUAL_LEVEL_TOUCHES)
        {
         error_message =
            StringFormat(
               "Equal-liquidity cluster touch capacity of %d has been reached.",
               FTS_MAX_EQUAL_LEVEL_TOUCHES);

         return(false);
        }

      const int resized =
         ArrayResize(
            cluster.swing_indexes,
            current_count+1);

      if(resized !=
         current_count+1)
        {
         error_message =
            "Unable to expand equal-liquidity cluster storage.";

         return(false);
        }

      cluster.swing_indexes[current_count] =
         swing_index;

      cluster.touch_count =
         current_count+1;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build one cluster around an unassigned anchor.                  |
   //+------------------------------------------------------------------+
   bool BuildCluster(
      SFTSSwingPoint              &swings[],
      const int                    swing_count,
      const int                    anchor_index,
      bool                        &assigned[],
      SFTSEqualLiquidityCluster   &cluster,
      string                      &error_message)
     {
      cluster.Reset();

      error_message =
         "";

      if(anchor_index < 0 ||
         anchor_index >=
            swing_count)
        {
         error_message =
            "Equal-liquidity anchor index is invalid.";

         return(false);
        }

      if(assigned[anchor_index])
        {
         error_message =
            "Equal-liquidity anchor is already assigned.";

         return(false);
        }

      const ENUM_FTS_LIQUIDITY_SIDE side =
         ResolveSide(
            swings[anchor_index]);

      if(side ==
         FTS_LIQUIDITY_SIDE_NONE)
        {
         error_message =
            "Equal-liquidity anchor has unsupported swing type.";

         return(false);
        }

      if(!IsSideEnabled(
            side))
        {
         error_message =
            "Equal-liquidity anchor side is disabled.";

         return(false);
        }

      cluster.side =
         side;

      cluster.timeframe =
         swings[anchor_index].timeframe;

      double running_sum =
         0.0;

      double running_average =
         swings[anchor_index].price;

      double minimum_price =
         swings[anchor_index].price;

      double maximum_price =
         swings[anchor_index].price;

      if(!AppendClusterIndex(
            cluster,
            anchor_index,
            error_message))
         return(false);

      running_sum =
         swings[anchor_index].price;

      for(int candidate_index =
             anchor_index+1;
          candidate_index <
             swing_count;
          candidate_index++)
        {
         if(assigned[candidate_index])
            continue;

         if(ResolveSide(
               swings[candidate_index]) !=
            side)
            continue;

         if(MathAbs(
               swings[candidate_index].price-
               running_average) >
            m_equality_tolerance_price)
            continue;

         if(!AppendClusterIndex(
               cluster,
               candidate_index,
               error_message))
            return(false);

         running_sum +=
            swings[candidate_index].price;

         running_average =
            running_sum/
            (double)cluster.touch_count;

         if(swings[candidate_index].price <
            minimum_price)
            minimum_price =
               swings[candidate_index].price;

         if(swings[candidate_index].price >
            maximum_price)
            maximum_price =
               swings[candidate_index].price;
        }

      cluster.minimum_price =
         minimum_price;

      cluster.maximum_price =
         maximum_price;

      cluster.average_price =
         running_average;

      cluster.normalized_level =
         NormalizeToTickSize(
            running_average);

      cluster.first_source_time =
         swings[
            cluster.swing_indexes[0]].time;

      cluster.last_source_time =
         swings[
            cluster.swing_indexes[
               cluster.touch_count-1]].time;

      cluster.valid =
         cluster.touch_count >=
         m_config.minimum_equal_level_touches;

      if(!cluster.valid)
        {
         cluster.error_message =
            StringFormat(
               "Equal-liquidity cluster has %d touches; %d required.",
               cluster.touch_count,
               m_config.minimum_equal_level_touches);

         return(true);
        }

      string validation_error =
         "";

      if(!FTSValidateEqualLiquidityCluster(
            cluster,
            m_config.minimum_equal_level_touches,
            validation_error))
        {
         error_message =
            validation_error;

         cluster.valid =
            false;

         cluster.error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark all accepted cluster swings as assigned.                   |
   //+------------------------------------------------------------------+
   void MarkClusterAssigned(
      SFTSEqualLiquidityCluster &cluster,
      bool                      &assigned[])
     {
      for(int i = 0;
          i <
             cluster.touch_count;
          i++)
        {
         const int swing_index =
            cluster.swing_indexes[i];

         if(swing_index >= 0 &&
            swing_index <
               ArraySize(
                  assigned))
            assigned[swing_index] =
               true;
        }
     }

   //+------------------------------------------------------------------+
   //| Build one equal-high or equal-low pool.                         |
   //+------------------------------------------------------------------+
   bool BuildEqualPool(
      SFTSSwingPoint            &swings[],
      SFTSEqualLiquidityCluster &cluster,
      SFTSLiquidityPool         &pool,
      string                    &error_message)
     {
      pool.Reset();

      error_message =
         "";

      if(!cluster.valid)
        {
         error_message =
            "Cannot build pool from invalid equal-liquidity cluster.";

         return(false);
        }

      const int first_swing_index =
         cluster.swing_indexes[0];

      const int last_swing_index =
         cluster.swing_indexes[
            cluster.touch_count-1];

      if(first_swing_index < 0 ||
         last_swing_index < 0 ||
         first_swing_index >=
            ArraySize(swings) ||
         last_swing_index >=
            ArraySize(swings))
        {
         error_message =
            "Equal-liquidity cluster references an unavailable swing.";

         return(false);
        }

      const ENUM_FTS_LIQUIDITY_SOURCE_TYPE source_type =
         cluster.side ==
            FTS_LIQUIDITY_BUY_SIDE ?
         FTS_LIQUIDITY_SOURCE_EQUAL_HIGH :
         FTS_LIQUIDITY_SOURCE_EQUAL_LOW;

      SFTSLiquiditySourceReference primary_source;
      primary_source.Reset();

      if(!BuildSourceReference(
            swings[first_swing_index],
            source_type,
            primary_source,
            error_message))
         return(false);

      SFTSLiquiditySourceReference secondary_source;
      secondary_source.Reset();

      if(!BuildSourceReference(
            swings[last_swing_index],
            source_type,
            secondary_source,
            error_message))
         return(false);

      const double level =
         cluster.normalized_level;

      double zone_low =
         NormalizeToTickSize(
            level-
            m_zone_half_width_price);

      double zone_high =
         NormalizeToTickSize(
            level+
            m_zone_half_width_price);

      if(zone_low <= 0.0)
         zone_low =
            level;

      if(zone_high <
         zone_low)
        {
         const double temporary =
            zone_low;

         zone_low =
            zone_high;

         zone_high =
            temporary;
        }

      pool.pool_id =
         m_next_pool_id;

      pool.symbol =
         m_symbol;

      pool.timeframe =
         cluster.timeframe;

      pool.side =
         cluster.side;

      pool.source_type =
         source_type;

      pool.scope =
         FTS_LIQUIDITY_EXTERNAL;

      pool.state =
         FTS_LIQUIDITY_POOL_ACTIVE;

      pool.strength =
         FTS_LIQUIDITY_STRENGTH_UNKNOWN;

      pool.primary_source =
         primary_source;

      pool.secondary_source =
         secondary_source;

      pool.creation_time =
         cluster.first_source_time;

      pool.last_update_time =
         cluster.last_source_time;

      pool.creation_shift =
         swings[first_swing_index].shift;

      pool.age_bars =
         0;

      pool.touch_count =
         cluster.touch_count;

      pool.source_count =
         cluster.touch_count;

      pool.level =
         level;

      pool.zone_low =
         zone_low;

      pool.zone_high =
         zone_high;

      pool.distance_from_market =
         0.0;

      pool.score =
         0.0;

      pool.raw_score =
         0.0;

      pool.equal_level_pool =
         true;

      pool.untouched =
         true;

      pool.swept =
         false;

      pool.consumed =
         false;

      pool.invalidated =
         false;

      pool.expired =
         false;

      pool.active =
         true;

      pool.valid =
         true;

      pool.invalidation_reason =
         "";

      pool.error_message =
         "";

      if(!FTSValidateLiquidityPool(
            pool,
            error_message))
        {
         pool.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether equal pool duplicates an emitted equal pool.     |
   //+------------------------------------------------------------------+
   bool ContainsDuplicateEqualPool(
      SFTSLiquidityPool &pools[],
      const int          pool_count,
      SFTSLiquidityPool &candidate)
     {
      for(int i = 0;
          i <
             pool_count;
          i++)
        {
         if(pools[i].side !=
            candidate.side)
            continue;

         if(pools[i].timeframe !=
            candidate.timeframe)
            continue;

         if(MathAbs(
               pools[i].level-
               candidate.level) >
            m_equality_tolerance_price)
            continue;

         if(pools[i].primary_source.source_time ==
               candidate.primary_source.source_time ||
            pools[i].secondary_source.source_time ==
               candidate.secondary_source.source_time)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Append one equal-level pool.                                    |
   //+------------------------------------------------------------------+
   bool AppendPool(
      SFTSLiquidityPool &temporary_pools[],
      int                &pool_count,
      SFTSLiquidityPool  &pool,
      string             &error_message)
     {
      error_message =
         "";

      if(pool_count < 0 ||
         pool_count >=
            FTS_MAX_LIQUIDITY_POOLS)
        {
         error_message =
            "Equal-liquidity output capacity has been reached.";

         return(false);
        }

      if(pool_count >=
         ArraySize(
            temporary_pools))
        {
         error_message =
            "Temporary equal-liquidity pool storage is exhausted.";

         return(false);
        }

      temporary_pools[pool_count] =
         pool;

      pool_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append unique superseded Part 2 pool index.                     |
   //+------------------------------------------------------------------+
   bool AppendSupersededIndex(
      int       &indexes[],
      int       &index_count,
      const int  pool_index,
      string    &error_message)
     {
      error_message =
         "";

      if(pool_index < 0)
        {
         error_message =
            "Superseded pool index is invalid.";

         return(false);
        }

      for(int i = 0;
          i <
             index_count;
          i++)
        {
         if(indexes[i] ==
            pool_index)
            return(true);
        }

      const int resized =
         ArrayResize(
            indexes,
            index_count+1);

      if(resized !=
         index_count+1)
        {
         error_message =
            "Unable to expand superseded pool index storage.";

         return(false);
        }

      indexes[index_count] =
         pool_index;

      index_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find Part 2 single pools superseded by accepted equal pool.     |
   //+------------------------------------------------------------------+
   bool FindSupersededPools(
      SFTSLiquidityPoolDetectionResult &single_pool_result,
      SFTSLiquidityPool                &equal_pool,
      int                              &superseded_indexes[],
      int                              &superseded_count,
      string                           &error_message)
     {
      error_message =
         "";

      if(!single_pool_result.valid)
         return(true);

      for(int pool_index = 0;
          pool_index <
             single_pool_result.detected_pool_count;
          pool_index++)
        {
         SFTSLiquidityPool single_pool =
            single_pool_result.pools[
               pool_index];

         if(single_pool.side !=
            equal_pool.side)
            continue;

         if(single_pool.timeframe !=
            equal_pool.timeframe)
            continue;

         if(MathAbs(
               single_pool.level-
               equal_pool.level) >
            m_equality_tolerance_price)
            continue;

         const bool source_inside_cluster_period =
            single_pool.primary_source.source_time >=
               equal_pool.primary_source.source_time &&
            single_pool.primary_source.source_time <=
               equal_pool.secondary_source.source_time;

         if(!source_inside_cluster_period)
            continue;

         if(!AppendSupersededIndex(
               superseded_indexes,
               superseded_count,
               pool_index,
               error_message))
            return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEqualLiquidityDetector()
     {
      m_symbol =
         "";

      m_point_size =
         0.0;

      m_tick_size =
         0.0;

      m_equality_tolerance_price =
         0.0;

      m_zone_half_width_price =
         0.0;

      m_next_pool_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize detector.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                symbol,
      SFTSLiquidityEngineConfig  &configuration,
      string                     &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Equal-liquidity detector is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Equal-liquidity detector symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      double point_size =
         0.0;

      ResetLastError();

      if(!SymbolInfoDouble(
            symbol,
            SYMBOL_POINT,
            point_size))
        {
         error_message =
            StringFormat(
               "Unable to obtain point size for %s. Error=%d.",
               symbol,
               GetLastError());

         return(false);
        }

      if(!MathIsValidNumber(
            point_size) ||
         point_size <= 0.0)
        {
         error_message =
            StringFormat(
               "Symbol %s has an invalid point size.",
               symbol);

         return(false);
        }

      double tick_size =
         0.0;

      ResetLastError();

      if(!SymbolInfoDouble(
            symbol,
            SYMBOL_TRADE_TICK_SIZE,
            tick_size))
        {
         tick_size =
            point_size;
        }

      if(!MathIsValidNumber(
            tick_size) ||
         tick_size <= 0.0)
         tick_size =
            point_size;

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_point_size =
         point_size;

      m_tick_size =
         tick_size;

      m_equality_tolerance_price =
         m_point_size*
         (double)m_config.equal_level_tolerance_points;

      m_zone_half_width_price =
         m_point_size*
         (double)m_config.zone_half_width_points;

      m_next_pool_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down detector.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_point_size =
         0.0;

      m_tick_size =
         0.0;

      m_equality_tolerance_price =
         0.0;

      m_zone_half_width_price =
         0.0;

      m_next_pool_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Detect equal highs and equal lows from confirmed swings.        |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSSwingPoint                         &swings[],
      const int                               swing_count,
      SFTSLiquidityPoolDetectionResult       &single_pool_result,
      SFTSLiquidityStatistics                &statistics,
      SFTSEqualLiquidityDetectionResult      &result,
      string                                 &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.scan_time =
         SafeCurrentTime();

      ENUM_TIMEFRAMES timeframe =
         PERIOD_CURRENT;

      if(!ValidateInputSwings(
            swings,
            swing_count,
            timeframe,
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      result.symbol =
         m_symbol;

      result.timeframe =
         timeframe;

      result.input_swing_count =
         swing_count;

      result.point_size =
         m_point_size;

      result.tick_size =
         m_tick_size;

      result.equality_tolerance_price =
         m_equality_tolerance_price;

      result.zone_half_width_price =
         m_zone_half_width_price;

      result.input_valid =
         true;

      bool assigned[];

      if(ArrayResize(
            assigned,
            swing_count) !=
         swing_count)
        {
         error_message =
            "Unable to allocate equal-liquidity assignment storage.";

         result.error_message =
            error_message;

         return(false);
        }

      for(int i = 0;
          i <
             swing_count;
          i++)
        {
         assigned[i] =
            false;

         if(swings[i].type ==
            FTS_SWING_HIGH)
            result.evaluated_high_count++;
         else if(swings[i].type ==
                 FTS_SWING_LOW)
            result.evaluated_low_count++;
        }

      const int maximum_output =
         MathMin(
            swing_count/
            MathMax(
               m_config.minimum_equal_level_touches,
               2),
            FTS_MAX_LIQUIDITY_POOLS);

      SFTSLiquidityPool temporary_pools[];

      if(maximum_output > 0)
        {
         if(ArrayResize(
               temporary_pools,
               maximum_output) !=
            maximum_output)
           {
            ArrayFree(
               assigned);

            error_message =
               "Unable to allocate temporary equal-liquidity pool storage.";

            result.error_message =
               error_message;

            return(false);
           }
        }

      int pool_count =
         0;

      int superseded_count =
         0;

      for(int anchor_index = 0;
          anchor_index <
             swing_count;
          anchor_index++)
        {
         if(assigned[anchor_index])
            continue;

         const ENUM_FTS_LIQUIDITY_SIDE side =
            ResolveSide(
               swings[anchor_index]);

         if(side ==
               FTS_LIQUIDITY_SIDE_NONE ||
            !IsSideEnabled(
               side))
            continue;

         result.cluster_attempt_count++;

         SFTSEqualLiquidityCluster cluster;
         cluster.Reset();

         string cluster_error =
            "";

         if(!BuildCluster(
               swings,
               swing_count,
               anchor_index,
               assigned,
               cluster,
               cluster_error))
           {
            ArrayFree(
               assigned);

            ArrayFree(
               temporary_pools);

            error_message =
               StringFormat(
                  "Unable to build equal-liquidity cluster at swing %d: %s",
                  anchor_index,
                  cluster_error);

            result.error_message =
               error_message;

            return(false);
           }

         if(!cluster.valid)
           {
            result.rejected_cluster_count++;

            continue;
           }

         SFTSLiquidityPool pool;
         pool.Reset();

         string pool_error =
            "";

         if(!BuildEqualPool(
               swings,
               cluster,
               pool,
               pool_error))
           {
            ArrayFree(
               assigned);

            ArrayFree(
               temporary_pools);

            error_message =
               StringFormat(
                  "Unable to build equal-liquidity pool at swing %d: %s",
                  anchor_index,
                  pool_error);

            result.error_message =
               error_message;

            return(false);
           }

         if(ContainsDuplicateEqualPool(
               temporary_pools,
               pool_count,
               pool))
           {
            statistics.duplicate_pool_rejections++;

            result.rejected_cluster_count++;

            MarkClusterAssigned(
               cluster,
               assigned);

            continue;
           }

         if(!AppendPool(
               temporary_pools,
               pool_count,
               pool,
               pool_error))
           {
            ArrayFree(
               assigned);

            ArrayFree(
               temporary_pools);

            error_message =
               pool_error;

            result.error_message =
               error_message;

            return(false);
           }

         if(!FindSupersededPools(
               single_pool_result,
               pool,
               result.superseded_single_pool_indexes,
               superseded_count,
               pool_error))
           {
            ArrayFree(
               assigned);

            ArrayFree(
               temporary_pools);

            error_message =
               pool_error;

            result.error_message =
               error_message;

            return(false);
           }

         MarkClusterAssigned(
            cluster,
            assigned);

         result.total_cluster_touch_count +=
            cluster.touch_count;

         if(pool.side ==
            FTS_LIQUIDITY_BUY_SIDE)
            result.equal_high_pool_count++;
         else
            result.equal_low_pool_count++;

         result.accepted_cluster_count++;

         m_next_pool_id++;
        }

      ArrayFree(
         assigned);

      if(pool_count > 0)
        {
         if(ArrayResize(
               result.pools,
               pool_count) !=
            pool_count)
           {
            ArrayFree(
               temporary_pools);

            error_message =
               "Unable to allocate final equal-liquidity pool storage.";

            result.error_message =
               error_message;

            return(false);
           }

         for(int i = 0;
             i <
                pool_count;
             i++)
           {
            result.pools[i] =
               temporary_pools[i];
           }

         result.first_pool_time =
            result.pools[0].creation_time;

         result.last_pool_time =
            result.pools[
               pool_count-1].creation_time;
        }

      ArrayFree(
         temporary_pools);

      result.superseded_single_pool_count =
         superseded_count;

      result.succeeded =
         true;

      result.valid =
         true;

      statistics.pools_detected +=
         (ulong)pool_count;

      statistics.buy_side_pools +=
         (ulong)result.equal_high_pool_count;

      statistics.sell_side_pools +=
         (ulong)result.equal_low_pool_count;

      statistics.equal_high_pools +=
         (ulong)result.equal_high_pool_count;

      statistics.equal_low_pools +=
         (ulong)result.equal_low_pool_count;

      statistics.external_pools +=
         (ulong)pool_count;

      statistics.active_pools +=
         (ulong)pool_count;

      if(pool_count > 0)
         statistics.last_pool_time =
            result.last_pool_time;

      string validation_error =
         "";

      if(!FTSValidateEqualLiquidityDetectionResult(
            result,
            validation_error))
        {
         result.succeeded =
            false;

         result.valid =
            false;

         result.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detect without a Part 2 supersession source.                    |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSSwingPoint                      &swings[],
      const int                            swing_count,
      SFTSLiquidityStatistics             &statistics,
      SFTSEqualLiquidityDetectionResult   &result,
      string                              &error_message)
     {
      SFTSLiquidityPoolDetectionResult empty_single_result;
      empty_single_result.Reset();

      return(
         Detect(
            swings,
            swing_count,
            empty_single_result,
            statistics,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Detect directly from persistent Market Structure history.       |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSMarketStructureSwingHistory     &history,
      SFTSLiquidityPoolDetectionResult    &single_pool_result,
      SFTSLiquidityStatistics             &statistics,
      SFTSEqualLiquidityDetectionResult   &result,
      string                              &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!history.valid)
        {
         error_message =
            "Cannot detect equal liquidity from invalid Market Structure history.";

         result.error_message =
            error_message;

         return(false);
        }

      if(history.copied_count <= 0 ||
         history.copied_count >
            ArraySize(
               history.swings))
        {
         error_message =
            "Market Structure history count is invalid.";

         result.error_message =
            error_message;

         return(false);
        }

      return(
         Detect(
            history.swings,
            history.copied_count,
            single_pool_result,
            statistics,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return configured symbol.                                       |
   //+------------------------------------------------------------------+
   string Symbol()
     {
      return(m_symbol);
     }

   //+------------------------------------------------------------------+
   //| Return point size.                                              |
   //+------------------------------------------------------------------+
   double PointSize()
     {
      return(m_point_size);
     }

   //+------------------------------------------------------------------+
   //| Return tick size.                                               |
   //+------------------------------------------------------------------+
   double TickSize()
     {
      return(m_tick_size);
     }

   //+------------------------------------------------------------------+
   //| Return active equality tolerance in price units.                |
   //+------------------------------------------------------------------+
   double EqualityTolerancePrice()
     {
      return(m_equality_tolerance_price);
     }

   //+------------------------------------------------------------------+
   //| Return next generated pool identifier.                          |
   //+------------------------------------------------------------------+
   ulong NextPoolId()
     {
      return(m_next_pool_id);
     }
  };
  
  //+------------------------------------------------------------------+
//| One copied liquidity-pool lifecycle update.                      |
//+------------------------------------------------------------------+
struct SFTSLiquidityPoolLifecycleUpdate
  {
   SFTSLiquidityPool original_pool;
   SFTSLiquidityPool updated_pool;

   ENUM_FTS_LIQUIDITY_EVENT_TYPE terminal_event_type;

   datetime                       first_evaluated_bar_time;
   datetime                       last_evaluated_bar_time;

   int                            evaluated_bar_count;
   int                            touch_event_count;
   int                            penetration_event_count;

   bool                           changed;
   bool                           terminal;
   bool                           valid;

   string                         error_message;

   //+------------------------------------------------------------------+
   //| Reset lifecycle update.                                         |
   //+------------------------------------------------------------------+
   void Reset()
     {
      original_pool.Reset();
      updated_pool.Reset();

      terminal_event_type =
         FTS_LIQUIDITY_EVENT_NONE;

      first_evaluated_bar_time =
         0;

      last_evaluated_bar_time =
         0;

      evaluated_bar_count =
         0;

      touch_event_count =
         0;

      penetration_event_count =
         0;

      changed =
         false;

      terminal =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete liquidity sweep and lifecycle scan result.              |
//+------------------------------------------------------------------+
struct SFTSLiquiditySweepDetectionResult
  {
   SFTSLiquiditySweep             events[];
   SFTSLiquidityPoolLifecycleUpdate pool_updates[];

   string                         symbol;
   ENUM_TIMEFRAMES                timeframe;

   int                            input_bar_count;
   int                            input_pool_count;
   int                            input_structure_break_count;

   int                            evaluated_pool_count;
   int                            skipped_terminal_pool_count;
   int                            active_pool_count_after_scan;

   int                            touch_event_count;
   int                            sweep_event_count;
   int                            grab_event_count;
   int                            breakout_event_count;
   int                            consumption_event_count;
   int                            invalidation_event_count;
   int                            expiry_event_count;

   int                            confirmed_event_count;
   int                            rejected_candidate_count;
   int                            duplicate_event_count;

   double                         point_size;
   double                         tick_size;
   double                         sweep_tolerance_price;
   double                         close_rejection_price;

   datetime                       first_event_time;
   datetime                       last_event_time;
   datetime                       scan_time;

   bool                           structure_history_supplied;
   bool                           input_valid;
   bool                           succeeded;
   bool                           valid;

   string                         error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(events);
      ArrayFree(pool_updates);

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      input_bar_count =
         0;

      input_pool_count =
         0;

      input_structure_break_count =
         0;

      evaluated_pool_count =
         0;

      skipped_terminal_pool_count =
         0;

      active_pool_count_after_scan =
         0;

      touch_event_count =
         0;

      sweep_event_count =
         0;

      grab_event_count =
         0;

      breakout_event_count =
         0;

      consumption_event_count =
         0;

      invalidation_event_count =
         0;

      expiry_event_count =
         0;

      confirmed_event_count =
         0;

      rejected_candidate_count =
         0;

      duplicate_event_count =
         0;

      point_size =
         0.0;

      tick_size =
         0.0;

      sweep_tolerance_price =
         0.0;

      close_rejection_price =
         0.0;

      first_event_time =
         0;

      last_event_time =
         0;

      scan_time =
         0;

      structure_history_supplied =
         false;

      input_valid =
         false;

      succeeded =
         false;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one event exists.                                |
   //+------------------------------------------------------------------+
   bool HasEvent(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < confirmed_event_count &&
         index < ArraySize(events));
     }

   //+------------------------------------------------------------------+
   //| Return whether one pool update exists.                          |
   //+------------------------------------------------------------------+
   bool HasPoolUpdate(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < input_pool_count &&
         index < ArraySize(pool_updates));
     }
  };

//+------------------------------------------------------------------+
//| Validate one liquidity-pool lifecycle update.                    |
//+------------------------------------------------------------------+
bool FTSValidateLiquidityPoolLifecycleUpdate(
   SFTSLiquidityPoolLifecycleUpdate &update,
   string                           &error_message)
  {
   error_message =
      "";

   if(!update.valid)
     {
      error_message =
         "Liquidity lifecycle update is not marked valid.";

      return(false);
     }

   string original_error =
      "";

   if(!FTSValidateLiquidityPool(
         update.original_pool,
         original_error))
     {
      error_message =
         StringFormat(
            "Original liquidity pool is invalid: %s",
            original_error);

      return(false);
     }

   string updated_error =
      "";

   if(!FTSValidateLiquidityPool(
         update.updated_pool,
         updated_error))
     {
      error_message =
         StringFormat(
            "Updated liquidity pool is invalid: %s",
            updated_error);

      return(false);
     }

   if(update.original_pool.pool_id !=
      update.updated_pool.pool_id)
     {
      error_message =
         "Liquidity lifecycle update changed the pool identifier.";

      return(false);
     }

   if(update.original_pool.symbol !=
      update.updated_pool.symbol)
     {
      error_message =
         "Liquidity lifecycle update changed the pool symbol.";

      return(false);
     }

   if(update.original_pool.timeframe !=
      update.updated_pool.timeframe)
     {
      error_message =
         "Liquidity lifecycle update changed the pool timeframe.";

      return(false);
     }

   if(update.evaluated_bar_count < 0 ||
      update.touch_event_count < 0 ||
      update.penetration_event_count < 0)
     {
      error_message =
         "Liquidity lifecycle update contains a negative counter.";

      return(false);
     }

   if(update.evaluated_bar_count > 0)
     {
      if(update.first_evaluated_bar_time <= 0 ||
         update.last_evaluated_bar_time <= 0 ||
         update.last_evaluated_bar_time <
            update.first_evaluated_bar_time)
        {
         error_message =
            "Liquidity lifecycle evaluation timestamps are invalid.";

         return(false);
        }
     }

   if(update.terminal &&
      update.terminal_event_type ==
         FTS_LIQUIDITY_EVENT_NONE)
     {
      error_message =
         "Terminal liquidity lifecycle update has no terminal event type.";

      return(false);
     }

   if(!update.changed &&
      update.terminal)
     {
      error_message =
         "Unchanged liquidity pool cannot be terminal.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete liquidity sweep-detection result.              |
//+------------------------------------------------------------------+
bool FTSValidateLiquiditySweepDetectionResult(
   SFTSLiquiditySweepDetectionResult &result,
   string                            &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Liquidity sweep detection did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Liquidity sweep result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Liquidity sweep input is invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Liquidity sweep result symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Liquidity sweep result timeframe is invalid.";

      return(false);
     }

   if(result.input_bar_count <= 0 ||
      result.input_pool_count <= 0 ||
      result.input_structure_break_count < 0 ||
      result.evaluated_pool_count < 0 ||
      result.skipped_terminal_pool_count < 0 ||
      result.active_pool_count_after_scan < 0 ||
      result.touch_event_count < 0 ||
      result.sweep_event_count < 0 ||
      result.grab_event_count < 0 ||
      result.breakout_event_count < 0 ||
      result.consumption_event_count < 0 ||
      result.invalidation_event_count < 0 ||
      result.expiry_event_count < 0 ||
      result.confirmed_event_count < 0 ||
      result.rejected_candidate_count < 0 ||
      result.duplicate_event_count < 0)
     {
      error_message =
         "Liquidity sweep result contains an invalid counter.";

      return(false);
     }

   if(result.confirmed_event_count !=
      ArraySize(result.events))
     {
      error_message =
         StringFormat(
            "Liquidity event count mismatch: recorded=%d array=%d.",
            result.confirmed_event_count,
            ArraySize(result.events));

      return(false);
     }

   if(result.input_pool_count !=
      ArraySize(result.pool_updates))
     {
      error_message =
         StringFormat(
            "Liquidity pool-update count mismatch: pools=%d updates=%d.",
            result.input_pool_count,
            ArraySize(result.pool_updates));

      return(false);
     }

   const int classified_event_total =
      result.touch_event_count+
      result.sweep_event_count+
      result.grab_event_count+
      result.breakout_event_count+
      result.consumption_event_count+
      result.invalidation_event_count+
      result.expiry_event_count;

   if(classified_event_total !=
      result.confirmed_event_count)
     {
      error_message =
         StringFormat(
            "Liquidity event counters do not equal confirmed events: counters=%d events=%d.",
            classified_event_total,
            result.confirmed_event_count);

      return(false);
     }

   if(result.confirmed_event_count >
      FTS_MAX_LIQUIDITY_SWEEPS)
     {
      error_message =
         "Liquidity event result exceeds event capacity.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.point_size) ||
      result.point_size <= 0.0 ||
      !MathIsValidNumber(
         result.tick_size) ||
      result.tick_size <= 0.0)
     {
      error_message =
         "Liquidity sweep result contains invalid symbol pricing metadata.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.sweep_tolerance_price) ||
      result.sweep_tolerance_price < 0.0 ||
      !MathIsValidNumber(
         result.close_rejection_price) ||
      result.close_rejection_price < 0.0)
     {
      error_message =
         "Liquidity sweep result contains invalid tolerance values.";

      return(false);
     }

   datetime previous_event_time =
      0;

   for(int i = 0;
       i < result.confirmed_event_count;
       i++)
     {
      string event_error =
         "";

      if(!FTSValidateLiquiditySweep(
            result.events[i],
            event_error))
        {
         error_message =
            StringFormat(
               "Liquidity event %d is invalid: %s",
               i,
               event_error);

         return(false);
        }

      if(result.events[i].symbol !=
         result.symbol)
        {
         error_message =
            "Liquidity event contains a mismatched symbol.";

         return(false);
        }

      if(result.events[i].timeframe !=
         result.timeframe)
        {
         error_message =
            "Liquidity event contains a mismatched timeframe.";

         return(false);
        }

      if(i > 0 &&
         result.events[i].event_time <
            previous_event_time)
        {
         error_message =
            "Liquidity events are not chronological.";

         return(false);
        }

      previous_event_time =
         result.events[i].event_time;
     }

   for(int i = 0;
       i < result.input_pool_count;
       i++)
     {
      string update_error =
         "";

      if(!FTSValidateLiquidityPoolLifecycleUpdate(
            result.pool_updates[i],
            update_error))
        {
         error_message =
            StringFormat(
               "Liquidity pool update %d is invalid: %s",
               i,
               update_error);

         return(false);
        }
     }

   if(result.confirmed_event_count > 0)
     {
      if(result.first_event_time !=
            result.events[0].event_time ||
         result.last_event_time !=
            result.events[
               result.confirmed_event_count-1].event_time)
        {
         error_message =
            "Liquidity event boundary timestamps are inconsistent.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable sweep-detection summary.                         |
//+------------------------------------------------------------------+
string FTSLiquiditySweepDetectionResultToString(
   SFTSLiquiditySweepDetectionResult &result)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s bars=%d pools=%d structure_breaks=%d "
         "evaluated=%d skipped_terminal=%d active_after=%d "
         "touches=%d sweeps=%d grabs=%d breakouts=%d consumptions=%d "
         "invalidations=%d expiries=%d events=%d rejected=%d duplicates=%d "
         "sweep_tolerance=%.10f close_rejection=%.10f valid=%s",
         result.symbol,
         EnumToString(
            result.timeframe),
         result.input_bar_count,
         result.input_pool_count,
         result.input_structure_break_count,
         result.evaluated_pool_count,
         result.skipped_terminal_pool_count,
         result.active_pool_count_after_scan,
         result.touch_event_count,
         result.sweep_event_count,
         result.grab_event_count,
         result.breakout_event_count,
         result.consumption_event_count,
         result.invalidation_event_count,
         result.expiry_event_count,
         result.confirmed_event_count,
         result.rejected_candidate_count,
         result.duplicate_event_count,
         result.sweep_tolerance_price,
         result.close_rejection_price,
         result.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Closed-bar liquidity sweep and lifecycle detector.               |
//+------------------------------------------------------------------+
class CFTSLiquiditySweepDetector
  {
private:
   string                       m_symbol;

   SFTSLiquidityEngineConfig    m_config;

   double                       m_point_size;
   double                       m_tick_size;
   double                       m_sweep_tolerance_price;
   double                       m_close_rejection_price;

   ulong                        m_next_event_id;

   bool                         m_initialized;

   //+------------------------------------------------------------------+
   //| Return usable current time.                                     |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time =
         TimeCurrent();

      if(current_time <= 0)
         current_time =
            TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Validate bars, pools, and optional structure history.           |
   //+------------------------------------------------------------------+
   bool ValidateInputs(
      SFTSTimeframeBar              &bars[],
      const int                      bar_count,
      SFTSLiquidityPool             &pools[],
      const int                      pool_count,
      SFTSStructureBreakEvent       &structure_breaks[],
      const int                      structure_break_count,
      ENUM_TIMEFRAMES              &timeframe,
      string                       &error_message)
     {
      timeframe =
         PERIOD_CURRENT;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Liquidity sweep detector is not initialized.";

         return(false);
        }

      if(bar_count <= 0 ||
         bar_count >
            ArraySize(bars))
        {
         error_message =
            "Liquidity sweep detector received an invalid bar count.";

         return(false);
        }

      if(pool_count <= 0 ||
         pool_count >
            ArraySize(pools))
        {
         error_message =
            "Liquidity sweep detector received an invalid pool count.";

         return(false);
        }

      if(structure_break_count < 0 ||
         structure_break_count >
            ArraySize(structure_breaks))
        {
         error_message =
            "Liquidity sweep detector received an invalid structure-break count.";

         return(false);
        }

      timeframe =
         bars[0].timeframe;

      if(!FTSIsValidTimeframe(
            timeframe))
        {
         error_message =
            "Liquidity sweep detector timeframe is invalid.";

         return(false);
        }

      for(int i = 0;
          i < bar_count;
          i++)
        {
         string bar_error =
            "";

         if(!FTSValidateClosedTimeframeBar(
               bars[i],
               bar_error))
           {
            error_message =
               StringFormat(
                  "Liquidity sweep bar %d is invalid: %s",
                  i,
                  bar_error);

            return(false);
           }

         if(bars[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Liquidity sweep bars contain a mismatched symbol at index %d.",
                  i);

            return(false);
           }

         if(bars[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Liquidity sweep bars contain mixed timeframes at index %d.",
                  i);

            return(false);
           }

         if(i >=
            bar_count-1)
            continue;

         if(bars[i].open_time <=
            bars[i+1].open_time)
           {
            error_message =
               StringFormat(
                  "Liquidity sweep bars are not strictly descending by time at indexes %d and %d.",
                  i,
                  i+1);

            return(false);
           }

         if(bars[i].shift >=
            bars[i+1].shift)
           {
            error_message =
               StringFormat(
                  "Liquidity sweep bar shifts are not increasing with age at indexes %d and %d.",
                  i,
                  i+1);

            return(false);
           }
        }

      datetime previous_pool_time =
         0;

      for(int i = 0;
          i < pool_count;
          i++)
        {
         string pool_error =
            "";

         if(!FTSValidateLiquidityPool(
               pools[i],
               pool_error))
           {
            error_message =
               StringFormat(
                  "Liquidity sweep input pool %d is invalid: %s",
                  i,
                  pool_error);

            return(false);
           }

         if(pools[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Liquidity sweep pools contain a mismatched symbol at index %d.",
                  i);

            return(false);
           }

         if(pools[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Liquidity sweep pools contain a mismatched timeframe at index %d.",
                  i);

            return(false);
           }

         if(i > 0 &&
            pools[i].creation_time <
               previous_pool_time)
           {
            error_message =
               "Liquidity sweep pools are not chronological.";

            return(false);
           }

         previous_pool_time =
            pools[i].creation_time;
        }

      datetime previous_break_time =
         0;

      for(int i = 0;
          i < structure_break_count;
          i++)
        {
         string break_error =
            "";

         if(!FTSValidateStructureBreakEvent(
               structure_breaks[i],
               break_error))
           {
            error_message =
               StringFormat(
                  "Liquidity sweep structure break %d is invalid: %s",
                  i,
                  break_error);

            return(false);
           }

         if(structure_breaks[i].symbol !=
            m_symbol)
           {
            error_message =
               "Liquidity sweep structure history contains a mismatched symbol.";

            return(false);
           }

         if(structure_breaks[i].timeframe !=
            timeframe)
           {
            error_message =
               "Liquidity sweep structure history contains a mismatched timeframe.";

            return(false);
           }

         if(i > 0 &&
            structure_breaks[i].break_time <
               previous_break_time)
           {
            error_message =
               "Liquidity sweep structure-break history is not chronological.";

            return(false);
           }

         previous_break_time =
            structure_breaks[i].break_time;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether pool is already in a terminal state.             |
   //+------------------------------------------------------------------+
   bool IsTerminalPool(
      SFTSLiquidityPool &pool)
     {
      return(
         pool.state ==
            FTS_LIQUIDITY_POOL_CONSUMED ||
         pool.state ==
            FTS_LIQUIDITY_POOL_INVALIDATED ||
         pool.state ==
            FTS_LIQUIDITY_POOL_EXPIRED ||
         pool.consumed ||
         pool.invalidated ||
         pool.expired);
     }

   //+------------------------------------------------------------------+
   //| Return whether one bar touches the pool zone.                   |
   //+------------------------------------------------------------------+
   bool BarTouchesPool(
      SFTSTimeframeBar  &bar,
      SFTSLiquidityPool &pool)
     {
      return(
         bar.high >=
            pool.zone_low &&
         bar.low <=
            pool.zone_high);
     }

   //+------------------------------------------------------------------+
   //| Return whether one bar penetrates pool beyond tolerance.        |
   //+------------------------------------------------------------------+
   bool BarPenetratesPool(
      SFTSTimeframeBar  &bar,
      SFTSLiquidityPool &pool)
     {
      if(pool.side ==
         FTS_LIQUIDITY_BUY_SIDE)
        {
         return(
            bar.high >
            pool.level+
            m_sweep_tolerance_price);
        }

      if(pool.side ==
         FTS_LIQUIDITY_SELL_SIDE)
        {
         return(
            bar.low <
            pool.level-
            m_sweep_tolerance_price);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether bar closes through liquidity.                    |
   //+------------------------------------------------------------------+
   bool BarClosesThroughPool(
      SFTSTimeframeBar  &bar,
      SFTSLiquidityPool &pool)
     {
      if(pool.side ==
         FTS_LIQUIDITY_BUY_SIDE)
        {
         return(
            bar.close >
            pool.level+
            m_sweep_tolerance_price);
        }

      if(pool.side ==
         FTS_LIQUIDITY_SELL_SIDE)
        {
         return(
            bar.close <
            pool.level-
            m_sweep_tolerance_price);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether penetrated bar closes back inside.               |
   //+------------------------------------------------------------------+
   bool BarClosesBackInside(
      SFTSTimeframeBar  &bar,
      SFTSLiquidityPool &pool)
     {
      if(pool.side ==
         FTS_LIQUIDITY_BUY_SIDE)
        {
         return(
            bar.close <
            pool.level-
            m_close_rejection_price);
        }

      if(pool.side ==
         FTS_LIQUIDITY_SELL_SIDE)
        {
         return(
            bar.close >
            pool.level+
            m_close_rejection_price);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return event penetration price.                                |
   //+------------------------------------------------------------------+
   double ResolvePenetrationPrice(
      SFTSTimeframeBar  &bar,
      SFTSLiquidityPool &pool)
     {
      if(pool.side ==
         FTS_LIQUIDITY_BUY_SIDE)
         return(bar.high);

      return(bar.low);
     }

   //+------------------------------------------------------------------+
   //| Return event penetration distance.                             |
   //+------------------------------------------------------------------+
   double ResolvePenetrationDistance(
      SFTSTimeframeBar  &bar,
      SFTSLiquidityPool &pool)
     {
      if(pool.side ==
         FTS_LIQUIDITY_BUY_SIDE)
        {
         return(
            bar.high-
            pool.level);
        }

      return(
         pool.level-
         bar.low);
     }

   //+------------------------------------------------------------------+
   //| Return rejection distance from level.                           |
   //+------------------------------------------------------------------+
   double ResolveRejectionDistance(
      SFTSTimeframeBar  &bar,
      SFTSLiquidityPool &pool)
     {
      if(pool.side ==
         FTS_LIQUIDITY_BUY_SIDE)
        {
         return(
            MathMax(
               0.0,
               pool.level-
               bar.close));
        }

      return(
         MathMax(
            0.0,
            bar.close-
            pool.level));
     }

   //+------------------------------------------------------------------+
   //| Return expected breakout direction for one pool.                |
   //+------------------------------------------------------------------+
   ENUM_FTS_BREAK_DIRECTION PoolBreakDirection(
      SFTSLiquidityPool &pool)
     {
      if(pool.side ==
         FTS_LIQUIDITY_BUY_SIDE)
         return(
            FTS_BREAK_DIRECTION_BULLISH);

      if(pool.side ==
         FTS_LIQUIDITY_SELL_SIDE)
         return(
            FTS_BREAK_DIRECTION_BEARISH);

      return(
         FTS_BREAK_DIRECTION_NONE);
     }

   //+------------------------------------------------------------------+
   //| Return expected reversal direction after sweep.                 |
   //+------------------------------------------------------------------+
   ENUM_FTS_BREAK_DIRECTION PoolReversalDirection(
      SFTSLiquidityPool &pool)
     {
      if(pool.side ==
         FTS_LIQUIDITY_BUY_SIDE)
         return(
            FTS_BREAK_DIRECTION_BEARISH);

      if(pool.side ==
         FTS_LIQUIDITY_SELL_SIDE)
         return(
            FTS_BREAK_DIRECTION_BULLISH);

      return(
         FTS_BREAK_DIRECTION_NONE);
     }

   //+------------------------------------------------------------------+
   //| Find structural event matching one liquidity event.             |
   //+------------------------------------------------------------------+
   bool FindStructureConfirmation(
      SFTSStructureBreakEvent    &structure_breaks[],
      const int                   structure_break_count,
      SFTSLiquidityPool          &pool,
      const datetime              event_time,
      const bool                  reversal_required,
      SFTSStructureBreakEvent    &matched_break)
     {
      matched_break.Reset();

      if(structure_break_count <= 0)
         return(false);

      const ENUM_FTS_BREAK_DIRECTION expected_direction =
         reversal_required ?
         PoolReversalDirection(
            pool) :
         PoolBreakDirection(
            pool);

      for(int i = 0;
          i < structure_break_count;
          i++)
        {
         if(structure_breaks[i].break_time <
            event_time)
            continue;

         if(structure_breaks[i].direction !=
            expected_direction)
            continue;

         matched_break =
            structure_breaks[i];

         return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Classify one penetration event.                                 |
   //+------------------------------------------------------------------+
   ENUM_FTS_LIQUIDITY_EVENT_TYPE ClassifyPenetration(
      SFTSTimeframeBar          &bar,
      SFTSLiquidityPool         &pool,
      SFTSStructureBreakEvent   &structure_breaks[],
      const int                  structure_break_count,
      SFTSStructureBreakEvent   &matched_break,
      bool                      &structure_confirmed,
      string                    &rejection_reason)
     {
      matched_break.Reset();

      structure_confirmed =
         false;

      rejection_reason =
         "";

      const bool closes_back =
         BarClosesBackInside(
            bar,
            pool);

      const bool closes_through =
         BarClosesThroughPool(
            bar,
            pool);

      if(closes_back)
        {
         const bool reversal_structure =
            FindStructureConfirmation(
               structure_breaks,
               structure_break_count,
               pool,
               bar.open_time,
               true,
               matched_break);

         structure_confirmed =
            reversal_structure;

         if(reversal_structure &&
            matched_break.break_type ==
               FTS_BREAK_CHOCH)
            return(
               FTS_LIQUIDITY_EVENT_GRAB);

         if(m_config.confirmation_mode ==
            FTS_LIQUIDITY_CONFIRMATION_WICK_ONLY)
            return(
               FTS_LIQUIDITY_EVENT_SWEEP);

         if(m_config.confirmation_mode ==
            FTS_LIQUIDITY_CONFIRMATION_CLOSE_BACK)
            return(
               FTS_LIQUIDITY_EVENT_SWEEP);

         if(m_config.confirmation_mode ==
            FTS_LIQUIDITY_CONFIRMATION_CLOSE_AND_STRUCTURE)
           {
            if(reversal_structure)
               return(
                  FTS_LIQUIDITY_EVENT_SWEEP);

            rejection_reason =
               "Sweep closed back inside but lacked structural confirmation.";

            return(
               FTS_LIQUIDITY_EVENT_NONE);
           }
        }

      if(closes_through)
        {
         const bool breakout_structure =
            FindStructureConfirmation(
               structure_breaks,
               structure_break_count,
               pool,
               bar.open_time,
               false,
               matched_break);

         structure_confirmed =
            breakout_structure;

         if(breakout_structure)
            return(
               FTS_LIQUIDITY_EVENT_BREAKOUT);

         if(m_config.invalidate_on_close_through)
            return(
               FTS_LIQUIDITY_EVENT_CONSUMPTION);

         rejection_reason =
            "Price closed through liquidity without structural confirmation.";

         return(
            FTS_LIQUIDITY_EVENT_INVALIDATION);
        }

      if(m_config.confirmation_mode ==
            FTS_LIQUIDITY_CONFIRMATION_WICK_ONLY &&
         m_config.allow_wick_only_sweeps)
        {
         return(
            FTS_LIQUIDITY_EVENT_SWEEP);
        }

      rejection_reason =
         "Liquidity penetration did not satisfy the configured confirmation policy.";

      return(
         FTS_LIQUIDITY_EVENT_NONE);
     }

   //+------------------------------------------------------------------+
   //| Build one liquidity event.                                      |
   //+------------------------------------------------------------------+
   bool BuildEvent(
      SFTSTimeframeBar               &bar,
      SFTSLiquidityPool              &pool,
      const ENUM_FTS_LIQUIDITY_EVENT_TYPE event_type,
      const bool                      structure_confirmed,
      SFTSStructureBreakEvent        &matched_break,
      const string                    rejection_reason,
      SFTSLiquiditySweep             &event,
      string                         &error_message)
     {
      event.Reset();

      error_message =
         "";

      if(event_type ==
         FTS_LIQUIDITY_EVENT_NONE)
        {
         error_message =
            "Cannot build liquidity event with undefined event type.";

         return(false);
        }

      event.event_id =
         m_next_event_id;

      event.pool_id =
         pool.pool_id;

      event.symbol =
         pool.symbol;

      event.timeframe =
         pool.timeframe;

      event.swept_side =
         pool.side;

      event.event_type =
         event_type;

      event.confirmation_mode =
         m_config.confirmation_mode;

      event.event_time =
         bar.open_time;

      event.event_bar_shift =
         bar.shift;

      event.pool_level =
         pool.level;

      event.penetration_price =
         ResolvePenetrationPrice(
            bar,
            pool);

      event.rejection_close =
         bar.close;

      event.penetration_distance =
         ResolvePenetrationDistance(
            bar,
            pool);

      event.rejection_distance =
         ResolveRejectionDistance(
            bar,
            pool);

      event.wick_crossed =
         BarPenetratesPool(
            bar,
            pool);

      event.close_crossed =
         BarClosesThroughPool(
            bar,
            pool);

      event.closed_back_inside =
         BarClosesBackInside(
            bar,
            pool);

      event.structure_confirmed =
         structure_confirmed;

      if(matched_break.valid)
        {
         event.related_structure_break_type =
            matched_break.break_type;

         event.related_break_direction =
            matched_break.direction;

         event.trend_before =
            matched_break.previous_trend;

         event.trend_after =
            matched_break.resulting_trend;
        }
      else
        {
         event.related_structure_break_type =
            FTS_BREAK_NONE;

         event.related_break_direction =
            FTS_BREAK_DIRECTION_NONE;

         event.trend_before =
            FTS_TREND_UNKNOWN;

         event.trend_after =
            FTS_TREND_UNKNOWN;
        }

      event.confirmed =
         true;

      event.valid =
         true;

      event.rejection_reason =
         rejection_reason;

      event.error_message =
         "";

      if(event_type ==
            FTS_LIQUIDITY_EVENT_CONSUMPTION ||
         event_type ==
            FTS_LIQUIDITY_EVENT_INVALIDATION)
        {
         event.closed_back_inside =
            false;
        }

      if(!FTSValidateLiquiditySweep(
            event,
            error_message))
        {
         event.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Apply one event to copied pool lifecycle.                       |
   //+------------------------------------------------------------------+
   void ApplyEventToPool(
      SFTSLiquidityPool                 &pool,
      const SFTSLiquiditySweep          &event)
     {
      pool.last_update_time =
         event.event_time;

      switch(event.event_type)
        {
         case FTS_LIQUIDITY_EVENT_TOUCH:
           {
            pool.state =
               FTS_LIQUIDITY_POOL_TOUCHED;

            pool.first_touch_time =
               event.event_time;

            pool.touch_count++;

            pool.untouched =
               false;

            pool.active =
               true;

            return;
           }

         case FTS_LIQUIDITY_EVENT_SWEEP:
         case FTS_LIQUIDITY_EVENT_GRAB:
           {
            pool.state =
               FTS_LIQUIDITY_POOL_SWEPT;

            pool.sweep_time =
               event.event_time;

            pool.swept =
               true;

            pool.untouched =
               false;

            pool.active =
               m_config.preserve_swept_pools;

            if(!m_config.preserve_swept_pools)
              {
               pool.consumed =
                  true;

               pool.consumption_time =
                  event.event_time;

               pool.state =
                  FTS_LIQUIDITY_POOL_CONSUMED;

               pool.active =
                  false;
              }

            return;
           }

         case FTS_LIQUIDITY_EVENT_BREAKOUT:
         case FTS_LIQUIDITY_EVENT_CONSUMPTION:
           {
            pool.state =
               FTS_LIQUIDITY_POOL_CONSUMED;

            pool.consumed =
               true;

            pool.consumption_time =
               event.event_time;

            pool.untouched =
               false;

            pool.active =
               false;

            return;
           }

         case FTS_LIQUIDITY_EVENT_INVALIDATION:
           {
            pool.state =
               FTS_LIQUIDITY_POOL_INVALIDATED;

            pool.invalidated =
               true;

            pool.invalidation_time =
               event.event_time;

            pool.invalidation_reason =
               event.rejection_reason;

            pool.untouched =
               false;

            pool.active =
               false;

            return;
           }

         default:
            return;
        }
     }

   //+------------------------------------------------------------------+
   //| Apply expiry to one copied pool.                                |
   //+------------------------------------------------------------------+
   void ApplyExpiry(
      SFTSLiquidityPool &pool,
      const datetime     expiry_time)
     {
      pool.state =
         FTS_LIQUIDITY_POOL_EXPIRED;

      pool.expired =
         true;

      pool.expiry_time =
         expiry_time;

      pool.last_update_time =
         expiry_time;

      pool.active =
         false;
     }

   //+------------------------------------------------------------------+
   //| Build a synthetic expiry event using sweep contract.            |
   //+------------------------------------------------------------------+
   bool BuildExpiryEvent(
      SFTSLiquidityPool  &pool,
      const datetime      expiry_time,
      const int           expiry_shift,
      SFTSLiquiditySweep &event,
      string             &error_message)
     {
      event.Reset();

      error_message =
         "";

      event.event_id =
         m_next_event_id;

      event.pool_id =
         pool.pool_id;

      event.symbol =
         pool.symbol;

      event.timeframe =
         pool.timeframe;

      event.swept_side =
         pool.side;

      event.event_type =
         FTS_LIQUIDITY_EVENT_INVALIDATION;

      event.confirmation_mode =
         m_config.confirmation_mode;

      event.event_time =
         expiry_time;

      event.event_bar_shift =
         MathMax(
            expiry_shift,
            1);

      event.pool_level =
         pool.level;

      event.penetration_price =
         pool.level;

      event.rejection_close =
         pool.level;

      event.penetration_distance =
         m_tick_size;

      event.rejection_distance =
         0.0;

      event.related_structure_break_type =
         FTS_BREAK_NONE;

      event.related_break_direction =
         FTS_BREAK_DIRECTION_NONE;

      event.trend_before =
         FTS_TREND_UNKNOWN;

      event.trend_after =
         FTS_TREND_UNKNOWN;

      event.wick_crossed =
         true;

      event.close_crossed =
         false;

      event.closed_back_inside =
         true;

      event.structure_confirmed =
         false;

      event.confirmed =
         true;

      event.valid =
         true;

      event.rejection_reason =
         "Liquidity pool expired by configured age limit.";

      if(!FTSValidateLiquiditySweep(
            event,
            error_message))
        {
         event.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether an event duplicates one already emitted.         |
   //+------------------------------------------------------------------+
   bool ContainsDuplicateEvent(
      SFTSLiquiditySweep &events[],
      const int           event_count,
      SFTSLiquiditySweep &candidate)
     {
      for(int i = 0;
          i < event_count;
          i++)
        {
         if(events[i].pool_id !=
            candidate.pool_id)
            continue;

         if(events[i].event_time !=
            candidate.event_time)
            continue;

         if(events[i].event_type !=
            candidate.event_type)
            continue;

         return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Append event to bounded temporary storage.                      |
   //+------------------------------------------------------------------+
   bool AppendEvent(
      SFTSLiquiditySweep &events[],
      int                 &event_count,
      SFTSLiquiditySweep  &event,
      string              &error_message)
     {
      error_message =
         "";

      if(event_count < 0 ||
         event_count >=
            FTS_MAX_LIQUIDITY_SWEEPS)
        {
         error_message =
            "Liquidity event capacity has been reached.";

         return(false);
        }

      if(event_count >=
         ArraySize(events))
        {
         error_message =
            "Temporary liquidity-event storage is exhausted.";

         return(false);
        }

      events[event_count] =
         event;

      event_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Sort events chronologically.                                    |
   //+------------------------------------------------------------------+
   void SortEventsChronologically(
      SFTSLiquiditySweep &events[],
      const int           count)
     {
      for(int i = 1;
          i < count;
          i++)
        {
         SFTSLiquiditySweep key =
            events[i];

         int j =
            i-1;

         while(j >= 0)
           {
            bool move_right =
               false;

            if(events[j].event_time >
               key.event_time)
              {
               move_right =
                  true;
              }
            else if(events[j].event_time ==
                    key.event_time &&
                    events[j].pool_id >
                    key.pool_id)
              {
               move_right =
                  true;
              }

            if(!move_right)
               break;

            events[j+1] =
               events[j];

            j--;
           }

         events[j+1] =
            key;
        }
     }

   //+------------------------------------------------------------------+
   //| Count one event in result.                                      |
   //+------------------------------------------------------------------+
   void CountEvent(
      const ENUM_FTS_LIQUIDITY_EVENT_TYPE event_type,
      SFTSLiquiditySweepDetectionResult  &result)
     {
      switch(event_type)
        {
         case FTS_LIQUIDITY_EVENT_TOUCH:
            result.touch_event_count++;
            return;

         case FTS_LIQUIDITY_EVENT_SWEEP:
            result.sweep_event_count++;
            return;

         case FTS_LIQUIDITY_EVENT_GRAB:
            result.grab_event_count++;
            return;

         case FTS_LIQUIDITY_EVENT_BREAKOUT:
            result.breakout_event_count++;
            return;

         case FTS_LIQUIDITY_EVENT_CONSUMPTION:
            result.consumption_event_count++;
            return;

         case FTS_LIQUIDITY_EVENT_INVALIDATION:
            result.invalidation_event_count++;
            return;

         default:
            return;
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSLiquiditySweepDetector()
     {
      m_symbol =
         "";

      m_point_size =
         0.0;

      m_tick_size =
         0.0;

      m_sweep_tolerance_price =
         0.0;

      m_close_rejection_price =
         0.0;

      m_next_event_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize detector.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                symbol,
      SFTSLiquidityEngineConfig  &configuration,
      string                     &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Liquidity sweep detector is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Liquidity sweep detector symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      double point_size =
         0.0;

      ResetLastError();

      if(!SymbolInfoDouble(
            symbol,
            SYMBOL_POINT,
            point_size))
        {
         error_message =
            StringFormat(
               "Unable to read point size for %s. Error=%d.",
               symbol,
               GetLastError());

         return(false);
        }

      if(!MathIsValidNumber(
            point_size) ||
         point_size <= 0.0)
        {
         error_message =
            StringFormat(
               "Symbol %s has an invalid point size.",
               symbol);

         return(false);
        }

      double tick_size =
         0.0;

      ResetLastError();

      if(!SymbolInfoDouble(
            symbol,
            SYMBOL_TRADE_TICK_SIZE,
            tick_size))
        {
         tick_size =
            point_size;
        }

      if(!MathIsValidNumber(
            tick_size) ||
         tick_size <= 0.0)
         tick_size =
            point_size;

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_point_size =
         point_size;

      m_tick_size =
         tick_size;

      m_sweep_tolerance_price =
         m_point_size*
         (double)m_config.sweep_tolerance_points;

      m_close_rejection_price =
         m_point_size*
         (double)m_config.close_rejection_points;

      m_next_event_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down detector.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_point_size =
         0.0;

      m_tick_size =
         0.0;

      m_sweep_tolerance_price =
         0.0;

      m_close_rejection_price =
         0.0;

      m_next_event_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Detect touches, sweeps, grabs, breakouts, and lifecycle states. |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSTimeframeBar                    &bars[],
      const int                            bar_count,
      SFTSLiquidityPool                   &pools[],
      const int                            pool_count,
      SFTSStructureBreakEvent             &structure_breaks[],
      const int                            structure_break_count,
      SFTSLiquidityStatistics             &statistics,
      SFTSLiquiditySweepDetectionResult   &result,
      string                              &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.scan_time =
         SafeCurrentTime();

      ENUM_TIMEFRAMES timeframe =
         PERIOD_CURRENT;

      if(!ValidateInputs(
            bars,
            bar_count,
            pools,
            pool_count,
            structure_breaks,
            structure_break_count,
            timeframe,
            error_message))
        {
         statistics.last_failure_time =
            result.scan_time;

         statistics.last_error =
            error_message;

         result.error_message =
            error_message;

         return(false);
        }

      result.symbol =
         m_symbol;

      result.timeframe =
         timeframe;

      result.input_bar_count =
         bar_count;

      result.input_pool_count =
         pool_count;

      result.input_structure_break_count =
         structure_break_count;

      result.structure_history_supplied =
         structure_break_count > 0;

      result.point_size =
         m_point_size;

      result.tick_size =
         m_tick_size;

      result.sweep_tolerance_price =
         m_sweep_tolerance_price;

      result.close_rejection_price =
         m_close_rejection_price;

      result.input_valid =
         true;

      if(ArrayResize(
            result.pool_updates,
            pool_count) !=
         pool_count)
        {
         error_message =
            "Unable to allocate liquidity pool lifecycle updates.";

         result.error_message =
            error_message;

         return(false);
        }

      const int maximum_events =
         MathMin(
            pool_count*2,
            FTS_MAX_LIQUIDITY_SWEEPS);

      SFTSLiquiditySweep temporary_events[];

      if(maximum_events > 0)
        {
         if(ArrayResize(
               temporary_events,
               maximum_events) !=
            maximum_events)
           {
            error_message =
               "Unable to allocate temporary liquidity event storage.";

            result.error_message =
               error_message;

            return(false);
           }
        }

      int event_count =
         0;

      for(int pool_index = 0;
          pool_index < pool_count;
          pool_index++)
        {
         SFTSLiquidityPoolLifecycleUpdate update;
         update.Reset();

         update.original_pool =
            pools[pool_index];

         update.updated_pool =
            pools[pool_index];

         if(IsTerminalPool(
               update.original_pool))
           {
            result.skipped_terminal_pool_count++;

            update.valid =
               true;

            result.pool_updates[
               pool_index] =
               update;

            continue;
           }

         result.evaluated_pool_count++;

         bool touch_recorded =
            false;

         bool terminal_recorded =
            false;

         int post_creation_bar_count =
            0;

         // Oldest to newest so first event is chronologically correct.
         for(int bar_index = bar_count-1;
             bar_index >= 0;
             bar_index--)
           {
            if(bars[bar_index].open_time <=
               update.original_pool.creation_time)
               continue;

            post_creation_bar_count++;

            update.evaluated_bar_count++;

            if(update.first_evaluated_bar_time <= 0)
               update.first_evaluated_bar_time =
                  bars[bar_index].open_time;

            update.last_evaluated_bar_time =
               bars[bar_index].open_time;

            update.updated_pool.age_bars =
               post_creation_bar_count;

            if(m_config.expire_old_pools &&
               post_creation_bar_count >
                  m_config.pool_expiry_bars)
              {
               ApplyExpiry(
                  update.updated_pool,
                  bars[bar_index].open_time);

               SFTSLiquiditySweep expiry_event;
               expiry_event.Reset();

               string expiry_error =
                  "";

               if(!BuildExpiryEvent(
                     update.original_pool,
                     bars[bar_index].open_time,
                     bars[bar_index].shift,
                     expiry_event,
                     expiry_error))
                 {
                  ArrayFree(
                     temporary_events);

                  error_message =
                     StringFormat(
                        "Unable to build expiry event for pool %I64u: %s",
                        update.original_pool.pool_id,
                        expiry_error);

                  result.error_message =
                     error_message;

                  return(false);
                 }

               if(!ContainsDuplicateEvent(
                     temporary_events,
                     event_count,
                     expiry_event))
                 {
                  string append_error =
                     "";

                  if(!AppendEvent(
                        temporary_events,
                        event_count,
                        expiry_event,
                        append_error))
                    {
                     ArrayFree(
                        temporary_events);

                     error_message =
                        append_error;

                     result.error_message =
                        error_message;

                     return(false);
                    }

                  result.expiry_event_count++;

                  m_next_event_id++;
                 }

               update.terminal_event_type =
                  FTS_LIQUIDITY_EVENT_INVALIDATION;

               update.changed =
                  true;

               update.terminal =
                  true;

               terminal_recorded =
                  true;

               break;
              }

            const bool touches =
               BarTouchesPool(
                  bars[bar_index],
                  update.original_pool);

            if(touches &&
               !touch_recorded)
              {
               update.touch_event_count++;

               update.updated_pool.first_touch_time =
                  bars[bar_index].open_time;

               update.updated_pool.touch_count++;

               update.updated_pool.state =
                  FTS_LIQUIDITY_POOL_TOUCHED;

               update.updated_pool.untouched =
                  false;

               update.updated_pool.last_update_time =
                  bars[bar_index].open_time;

               update.changed =
                  true;

               touch_recorded =
                  true;
              }

            const bool penetrates =
               BarPenetratesPool(
                  bars[bar_index],
                  update.original_pool);

            statistics.sweep_checks++;

            if(!penetrates)
               continue;

            update.penetration_event_count++;

            SFTSStructureBreakEvent matched_break;
            matched_break.Reset();

            bool structure_confirmed =
               false;

            string rejection_reason =
               "";

            const ENUM_FTS_LIQUIDITY_EVENT_TYPE event_type =
               ClassifyPenetration(
                  bars[bar_index],
                  update.original_pool,
                  structure_breaks,
                  structure_break_count,
                  matched_break,
                  structure_confirmed,
                  rejection_reason);

            if(event_type ==
               FTS_LIQUIDITY_EVENT_NONE)
              {
               statistics.rejected_sweeps++;

               result.rejected_candidate_count++;

               continue;
              }

            SFTSLiquiditySweep event;
            event.Reset();

            string event_error =
               "";

            if(!BuildEvent(
                  bars[bar_index],
                  update.original_pool,
                  event_type,
                  structure_confirmed,
                  matched_break,
                  rejection_reason,
                  event,
                  event_error))
              {
               ArrayFree(
                  temporary_events);

               error_message =
                  StringFormat(
                     "Unable to build liquidity event for pool %I64u: %s",
                     update.original_pool.pool_id,
                     event_error);

               result.error_message =
                  error_message;

               return(false);
              }

            if(ContainsDuplicateEvent(
                  temporary_events,
                  event_count,
                  event))
              {
               statistics.duplicate_event_rejections++;

               result.duplicate_event_count++;

               continue;
              }

            string append_error =
               "";

            if(!AppendEvent(
                  temporary_events,
                  event_count,
                  event,
                  append_error))
              {
               ArrayFree(
                  temporary_events);

               error_message =
                  append_error;

               result.error_message =
                  error_message;

               return(false);
              }

            ApplyEventToPool(
               update.updated_pool,
               event);

            CountEvent(
               event_type,
               result);

            update.terminal_event_type =
               event_type;

            update.changed =
               true;

            update.terminal =
               event_type !=
               FTS_LIQUIDITY_EVENT_TOUCH;

            terminal_recorded =
               update.terminal;

            if(event_type ==
               FTS_LIQUIDITY_EVENT_SWEEP)
               statistics.confirmed_sweeps++;
            else if(event_type ==
                    FTS_LIQUIDITY_EVENT_GRAB)
              {
               statistics.confirmed_sweeps++;
               statistics.confirmed_grabs++;
              }
            else if(event_type ==
                    FTS_LIQUIDITY_EVENT_BREAKOUT)
              {
               statistics.breakout_events++;
              }
            else if(event_type ==
                    FTS_LIQUIDITY_EVENT_CONSUMPTION)
              {
               statistics.consumed_pools++;
              }
            else if(event_type ==
                    FTS_LIQUIDITY_EVENT_INVALIDATION)
              {
               statistics.invalidated_pools++;
              }

            m_next_event_id++;

            if(terminal_recorded)
               break;
           }

         if(!update.changed)
           {
            update.updated_pool.age_bars =
               post_creation_bar_count;

            update.updated_pool.last_update_time =
               post_creation_bar_count > 0 ?
               update.last_evaluated_bar_time :
               update.original_pool.last_update_time;
           }

         if(update.updated_pool.IsTargetable())
            result.active_pool_count_after_scan++;

         update.valid =
            true;

         string update_error =
            "";

         if(!FTSValidateLiquidityPoolLifecycleUpdate(
               update,
               update_error))
           {
            ArrayFree(
               temporary_events);

            error_message =
               StringFormat(
                  "Liquidity lifecycle update for pool %I64u is invalid: %s",
                  update.original_pool.pool_id,
                  update_error);

            result.error_message =
               error_message;

            return(false);
           }

         result.pool_updates[
            pool_index] =
            update;
        }

      if(event_count > 1)
        {
         SortEventsChronologically(
            temporary_events,
            event_count);
        }

      if(event_count > 0)
        {
         if(ArrayResize(
               result.events,
               event_count) !=
            event_count)
           {
            ArrayFree(
               temporary_events);

            error_message =
               "Unable to allocate final liquidity event storage.";

            result.error_message =
               error_message;

            return(false);
           }

         for(int i = 0;
             i < event_count;
             i++)
           {
            result.events[i] =
               temporary_events[i];
           }

         result.first_event_time =
            result.events[0].event_time;

         result.last_event_time =
            result.events[
               event_count-1].event_time;
        }

      ArrayFree(
         temporary_events);

      result.confirmed_event_count =
         event_count;

      result.succeeded =
         true;

      result.valid =
         true;

      statistics.last_scan_time =
         result.scan_time;

      statistics.last_success_time =
         result.scan_time;

      statistics.last_error =
         "";

      if(result.sweep_event_count > 0 ||
         result.grab_event_count > 0)
        {
         statistics.last_sweep_time =
            result.last_event_time;
        }

      statistics.touched_pools +=
         (ulong)result.touch_event_count;

      statistics.swept_pools +=
         (ulong)(
            result.sweep_event_count+
            result.grab_event_count);

      statistics.expired_pools +=
         (ulong)result.expiry_event_count;

      string validation_error =
         "";

      if(!FTSValidateLiquiditySweepDetectionResult(
            result,
            validation_error))
        {
         result.succeeded =
            false;

         result.valid =
            false;

         result.error_message =
            validation_error;

         error_message =
            validation_error;

         statistics.last_failure_time =
            result.scan_time;

         statistics.last_error =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detect without structure-break history.                         |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSTimeframeBar                    &bars[],
      const int                            bar_count,
      SFTSLiquidityPool                   &pools[],
      const int                            pool_count,
      SFTSLiquidityStatistics             &statistics,
      SFTSLiquiditySweepDetectionResult   &result,
      string                              &error_message)
     {
      SFTSStructureBreakEvent empty_breaks[];

      return(
         Detect(
            bars,
            bar_count,
            pools,
            pool_count,
            empty_breaks,
            0,
            statistics,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Detect with Market Structure break-history wrapper.             |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSTimeframeBar                    &bars[],
      const int                            bar_count,
      SFTSLiquidityPool                   &pools[],
      const int                            pool_count,
      SFTSMarketStructureBreakHistory     &break_history,
      SFTSLiquidityStatistics             &statistics,
      SFTSLiquiditySweepDetectionResult   &result,
      string                              &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!break_history.valid)
        {
         error_message =
            "Cannot detect liquidity events from invalid Market Structure break history.";

         result.error_message =
            error_message;

         return(false);
        }

      if(break_history.copied_count < 0 ||
         break_history.copied_count >
            ArraySize(
               break_history.breaks))
        {
         error_message =
            "Market Structure break-history count is invalid.";

         result.error_message =
            error_message;

         return(false);
        }

      return(
         Detect(
            bars,
            bar_count,
            pools,
            pool_count,
            break_history.breaks,
            break_history.copied_count,
            statistics,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return configured symbol.                                       |
   //+------------------------------------------------------------------+
   string Symbol()
     {
      return(m_symbol);
     }

   //+------------------------------------------------------------------+
   //| Return symbol point size.                                       |
   //+------------------------------------------------------------------+
   double PointSize()
     {
      return(m_point_size);
     }

   //+------------------------------------------------------------------+
   //| Return symbol tick size.                                        |
   //+------------------------------------------------------------------+
   double TickSize()
     {
      return(m_tick_size);
     }

   //+------------------------------------------------------------------+
   //| Return active sweep tolerance.                                  |
   //+------------------------------------------------------------------+
   double SweepTolerancePrice()
     {
      return(m_sweep_tolerance_price);
     }

   //+------------------------------------------------------------------+
   //| Return active close-rejection tolerance.                        |
   //+------------------------------------------------------------------+
   double CloseRejectionPrice()
     {
      return(m_close_rejection_price);
     }

   //+------------------------------------------------------------------+
   //| Return next event identifier.                                   |
   //+------------------------------------------------------------------+
   ulong NextEventId()
     {
      return(m_next_event_id);
     }
  };
  
  //+------------------------------------------------------------------+
//| Detailed score contribution for one liquidity pool.              |
//+------------------------------------------------------------------+
struct SFTSLiquidityScoreBreakdown
  {
   double scope_score;
   double equal_level_score;
   double touch_score;
   double source_structure_score;
   double lifecycle_score;
   double age_score;
   double proximity_score;
   double trend_alignment_score;
   double terminal_penalty;

   double raw_total;
   double normalized_total;

   bool   valid;

   string error_message;

   //+------------------------------------------------------------------+
   //| Reset score breakdown.                                          |
   //+------------------------------------------------------------------+
   void Reset()
     {
      scope_score =
         0.0;

      equal_level_score =
         0.0;

      touch_score =
         0.0;

      source_structure_score =
         0.0;

      lifecycle_score =
         0.0;

      age_score =
         0.0;

      proximity_score =
         0.0;

      trend_alignment_score =
         0.0;

      terminal_penalty =
         0.0;

      raw_total =
         0.0;

      normalized_total =
         0.0;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| One scored liquidity-pool result.                                |
//+------------------------------------------------------------------+
struct SFTSLiquidityScoredPool
  {
   SFTSLiquidityPool          pool;
   SFTSLiquidityScoreBreakdown breakdown;

   bool                        accepted;
   bool                        valid;

   string                      rejection_reason;
   string                      error_message;

   //+------------------------------------------------------------------+
   //| Reset scored-pool result.                                       |
   //+------------------------------------------------------------------+
   void Reset()
     {
      pool.Reset();
      breakdown.Reset();

      accepted =
         false;

      valid =
         false;

      rejection_reason =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete liquidity scoring result.                               |
//+------------------------------------------------------------------+
struct SFTSLiquidityScoringResult
  {
   SFTSLiquidityScoredPool scored_pools[];

   string                  symbol;
   ENUM_TIMEFRAMES         timeframe;

   ENUM_FTS_MARKET_TREND   market_trend;

   int                     input_pool_count;
   int                     evaluated_pool_count;
   int                     accepted_pool_count;
   int                     rejected_pool_count;

   int                     weak_pool_count;
   int                     moderate_pool_count;
   int                     strong_pool_count;
   int                     institutional_pool_count;

   int                     active_pool_count;
   int                     terminal_pool_count;

   double                  market_price;
   double                  point_size;
   double                  tick_size;

   double                  minimum_accepted_score;
   double                  highest_score;
   double                  lowest_score;
   double                  average_score;

   int                     highest_scored_pool_index;

   datetime                scoring_time;

   bool                    input_valid;
   bool                    succeeded;
   bool                    valid;

   string                  error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         scored_pools);

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      market_trend =
         FTS_TREND_UNKNOWN;

      input_pool_count =
         0;

      evaluated_pool_count =
         0;

      accepted_pool_count =
         0;

      rejected_pool_count =
         0;

      weak_pool_count =
         0;

      moderate_pool_count =
         0;

      strong_pool_count =
         0;

      institutional_pool_count =
         0;

      active_pool_count =
         0;

      terminal_pool_count =
         0;

      market_price =
         0.0;

      point_size =
         0.0;

      tick_size =
         0.0;

      minimum_accepted_score =
         0.0;

      highest_score =
         0.0;

      lowest_score =
         0.0;

      average_score =
         0.0;

      highest_scored_pool_index =
         -1;

      scoring_time =
         0;

      input_valid =
         false;

      succeeded =
         false;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one scored pool is available.                    |
   //+------------------------------------------------------------------+
   bool HasScoredPool(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index <
            evaluated_pool_count &&
         index <
            ArraySize(
               scored_pools));
     }

   //+------------------------------------------------------------------+
   //| Return whether one scored pool is accepted.                     |
   //+------------------------------------------------------------------+
   bool IsAccepted(
      const int index)
     {
      return(
         HasScoredPool(
            index) &&
         scored_pools[index].accepted);
     }
  };

//+------------------------------------------------------------------+
//| Validate one liquidity score breakdown.                          |
//+------------------------------------------------------------------+
bool FTSValidateLiquidityScoreBreakdown(
   SFTSLiquidityScoreBreakdown &breakdown,
   string                      &error_message)
  {
   error_message =
      "";

   if(!breakdown.valid)
     {
      error_message =
         "Liquidity score breakdown is not marked valid.";

      return(false);
     }

   if(!MathIsValidNumber(
         breakdown.scope_score) ||
      !MathIsValidNumber(
         breakdown.equal_level_score) ||
      !MathIsValidNumber(
         breakdown.touch_score) ||
      !MathIsValidNumber(
         breakdown.source_structure_score) ||
      !MathIsValidNumber(
         breakdown.lifecycle_score) ||
      !MathIsValidNumber(
         breakdown.age_score) ||
      !MathIsValidNumber(
         breakdown.proximity_score) ||
      !MathIsValidNumber(
         breakdown.trend_alignment_score) ||
      !MathIsValidNumber(
         breakdown.terminal_penalty) ||
      !MathIsValidNumber(
         breakdown.raw_total) ||
      !MathIsValidNumber(
         breakdown.normalized_total))
     {
      error_message =
         "Liquidity score breakdown contains a non-finite value.";

      return(false);
     }

   if(breakdown.normalized_total <
         FTS_LIQUIDITY_SCORE_MIN ||
      breakdown.normalized_total >
         FTS_LIQUIDITY_SCORE_MAX)
     {
      error_message =
         "Liquidity normalized score lies outside the valid range.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one scored liquidity pool.                              |
//+------------------------------------------------------------------+
bool FTSValidateLiquidityScoredPool(
   SFTSLiquidityScoredPool &scored_pool,
   const double             minimum_accepted_score,
   string                  &error_message)
  {
   error_message =
      "";

   if(!scored_pool.valid)
     {
      error_message =
         "Scored liquidity pool is not marked valid.";

      return(false);
     }

   string pool_error =
      "";

   if(!FTSValidateLiquidityPool(
         scored_pool.pool,
         pool_error))
     {
      error_message =
         StringFormat(
            "Scored liquidity pool contract is invalid: %s",
            pool_error);

      return(false);
     }

   string breakdown_error =
      "";

   if(!FTSValidateLiquidityScoreBreakdown(
         scored_pool.breakdown,
         breakdown_error))
     {
      error_message =
         StringFormat(
            "Scored liquidity breakdown is invalid: %s",
            breakdown_error);

      return(false);
     }

   if(MathAbs(
         scored_pool.pool.score-
         scored_pool.breakdown.normalized_total) >
      0.0000001)
     {
      error_message =
         "Pool score does not equal normalized score breakdown.";

      return(false);
     }

   if(scored_pool.accepted &&
      scored_pool.pool.score <
         minimum_accepted_score)
     {
      error_message =
         "Pool below the configured threshold is marked accepted.";

      return(false);
     }

   if(!scored_pool.accepted &&
      scored_pool.pool.score >=
         minimum_accepted_score &&
      scored_pool.pool.IsTargetable())
     {
      error_message =
         "Targetable pool above threshold is incorrectly rejected.";

      return(false);
     }

   if(scored_pool.accepted &&
      !scored_pool.pool.IsTargetable())
     {
      error_message =
         "Non-targetable liquidity pool is marked accepted.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete liquidity scoring result.                      |
//+------------------------------------------------------------------+
bool FTSValidateLiquidityScoringResult(
   SFTSLiquidityScoringResult &result,
   string                     &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Liquidity scoring operation did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Liquidity scoring result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Liquidity scoring input was invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Liquidity scoring symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Liquidity scoring timeframe is invalid.";

      return(false);
     }

   if(result.input_pool_count <= 0 ||
      result.evaluated_pool_count < 0 ||
      result.accepted_pool_count < 0 ||
      result.rejected_pool_count < 0 ||
      result.weak_pool_count < 0 ||
      result.moderate_pool_count < 0 ||
      result.strong_pool_count < 0 ||
      result.institutional_pool_count < 0 ||
      result.active_pool_count < 0 ||
      result.terminal_pool_count < 0)
     {
      error_message =
         "Liquidity scoring result contains an invalid counter.";

      return(false);
     }

   if(result.evaluated_pool_count !=
      result.input_pool_count)
     {
      error_message =
         "Evaluated pool count does not equal input pool count.";

      return(false);
     }

   if(result.evaluated_pool_count !=
      ArraySize(
         result.scored_pools))
     {
      error_message =
         StringFormat(
            "Scored-pool count mismatch: evaluated=%d array=%d.",
            result.evaluated_pool_count,
            ArraySize(
               result.scored_pools));

      return(false);
     }

   if(result.evaluated_pool_count !=
      result.accepted_pool_count+
      result.rejected_pool_count)
     {
      error_message =
         "Accepted and rejected totals do not equal evaluated pools.";

      return(false);
     }

   const int strength_total =
      result.weak_pool_count+
      result.moderate_pool_count+
      result.strong_pool_count+
      result.institutional_pool_count;

   if(strength_total !=
      result.evaluated_pool_count)
     {
      error_message =
         "Liquidity strength totals do not equal evaluated pools.";

      return(false);
     }

   if(result.active_pool_count+
      result.terminal_pool_count !=
      result.evaluated_pool_count)
     {
      error_message =
         "Active and terminal pool totals do not equal evaluated pools.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.market_price) ||
      result.market_price <= 0.0)
     {
      error_message =
         "Liquidity scoring market price is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.point_size) ||
      result.point_size <= 0.0 ||
      !MathIsValidNumber(
         result.tick_size) ||
      result.tick_size <= 0.0)
     {
      error_message =
         "Liquidity scoring symbol pricing metadata is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.minimum_accepted_score) ||
      result.minimum_accepted_score <
         FTS_LIQUIDITY_SCORE_MIN ||
      result.minimum_accepted_score >
         FTS_LIQUIDITY_SCORE_MAX)
     {
      error_message =
         "Liquidity scoring threshold is invalid.";

      return(false);
     }

   double calculated_total =
      0.0;

   double calculated_highest =
      0.0;

   double calculated_lowest =
      0.0;

   int calculated_highest_index =
      -1;

   for(int i = 0;
       i <
          result.evaluated_pool_count;
       i++)
     {
      string scored_error =
         "";

      if(!FTSValidateLiquidityScoredPool(
            result.scored_pools[i],
            result.minimum_accepted_score,
            scored_error))
        {
         error_message =
            StringFormat(
               "Scored pool %d is invalid: %s",
               i,
               scored_error);

         return(false);
        }

      if(result.scored_pools[i].pool.symbol !=
         result.symbol)
        {
         error_message =
            "Liquidity scoring result contains a mismatched symbol.";

         return(false);
        }

      if(result.scored_pools[i].pool.timeframe !=
         result.timeframe)
        {
         error_message =
            "Liquidity scoring result contains a mismatched timeframe.";

         return(false);
        }

      const double score =
         result.scored_pools[i].pool.score;

      calculated_total +=
         score;

      if(i == 0 ||
         score >
            calculated_highest)
        {
         calculated_highest =
            score;

         calculated_highest_index =
            i;
        }

      if(i == 0 ||
         score <
            calculated_lowest)
        {
         calculated_lowest =
            score;
        }

      for(int previous = 0;
          previous < i;
          previous++)
        {
         if(result.scored_pools[previous].pool.pool_id ==
            result.scored_pools[i].pool.pool_id)
           {
            error_message =
               "Liquidity scoring input contains duplicate pool identifiers.";

            return(false);
           }
        }
     }

   const double calculated_average =
      result.evaluated_pool_count > 0 ?
      calculated_total/
      (double)result.evaluated_pool_count :
      0.0;

   if(MathAbs(
         calculated_highest-
         result.highest_score) >
      0.000001)
     {
      error_message =
         "Liquidity scoring highest score is inconsistent.";

      return(false);
     }

   if(MathAbs(
         calculated_lowest-
         result.lowest_score) >
      0.000001)
     {
      error_message =
         "Liquidity scoring lowest score is inconsistent.";

      return(false);
     }

   if(MathAbs(
         calculated_average-
         result.average_score) >
      0.000001)
     {
      error_message =
         "Liquidity scoring average score is inconsistent.";

      return(false);
     }

   if(calculated_highest_index !=
      result.highest_scored_pool_index)
     {
      error_message =
         "Liquidity scoring highest-pool index is inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable score breakdown.                                 |
//+------------------------------------------------------------------+
string FTSLiquidityScoreBreakdownToString(
   SFTSLiquidityScoreBreakdown &breakdown)
  {
   return(
      StringFormat(
         "scope=%.2f equal=%.2f touches=%.2f structure=%.2f "
         "lifecycle=%.2f age=%.2f proximity=%.2f trend=%.2f "
         "terminal_penalty=%.2f raw=%.2f normalized=%.2f valid=%s",
         breakdown.scope_score,
         breakdown.equal_level_score,
         breakdown.touch_score,
         breakdown.source_structure_score,
         breakdown.lifecycle_score,
         breakdown.age_score,
         breakdown.proximity_score,
         breakdown.trend_alignment_score,
         breakdown.terminal_penalty,
         breakdown.raw_total,
         breakdown.normalized_total,
         breakdown.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Return readable scoring-result summary.                          |
//+------------------------------------------------------------------+
string FTSLiquidityScoringResultToString(
   SFTSLiquidityScoringResult &result)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s trend=%s pools=%d accepted=%d rejected=%d "
         "weak=%d moderate=%d strong=%d institutional=%d "
         "active=%d terminal=%d market_price=%.10f minimum_score=%.2f "
         "highest=%.2f lowest=%.2f average=%.2f highest_index=%d valid=%s",
         result.symbol,
         EnumToString(
            result.timeframe),
         FTSMarketTrendToString(
            result.market_trend),
         result.evaluated_pool_count,
         result.accepted_pool_count,
         result.rejected_pool_count,
         result.weak_pool_count,
         result.moderate_pool_count,
         result.strong_pool_count,
         result.institutional_pool_count,
         result.active_pool_count,
         result.terminal_pool_count,
         result.market_price,
         result.minimum_accepted_score,
         result.highest_score,
         result.lowest_score,
         result.average_score,
         result.highest_scored_pool_index,
         result.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Deterministic liquidity-pool scoring engine.                     |
//+------------------------------------------------------------------+
class CFTSLiquidityScoringEngine
  {
private:
   string                     m_symbol;

   SFTSLiquidityEngineConfig  m_config;

   double                     m_point_size;
   double                     m_tick_size;

   bool                       m_initialized;

   //+------------------------------------------------------------------+
   //| Return usable current time.                                     |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time =
         TimeCurrent();

      if(current_time <= 0)
         current_time =
            TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Clamp score to production range.                               |
   //+------------------------------------------------------------------+
   double ClampScore(
      const double score)
     {
      return(
         MathMax(
            FTS_LIQUIDITY_SCORE_MIN,
            MathMin(
               FTS_LIQUIDITY_SCORE_MAX,
               score)));
     }

   //+------------------------------------------------------------------+
   //| Return whether pool is terminal.                               |
   //+------------------------------------------------------------------+
   bool IsTerminalPool(
      SFTSLiquidityPool &pool)
     {
      return(
         pool.state ==
            FTS_LIQUIDITY_POOL_CONSUMED ||
         pool.state ==
            FTS_LIQUIDITY_POOL_INVALIDATED ||
         pool.state ==
            FTS_LIQUIDITY_POOL_EXPIRED ||
         pool.consumed ||
         pool.invalidated ||
         pool.expired);
     }

   //+------------------------------------------------------------------+
   //| Resolve scope contribution.                                    |
   //+------------------------------------------------------------------+
   double ScoreScope(
      SFTSLiquidityPool &pool)
     {
      if(pool.scope ==
         FTS_LIQUIDITY_EXTERNAL)
         return(20.0);

      if(pool.scope ==
         FTS_LIQUIDITY_INTERNAL)
         return(8.0);

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Resolve equal-level contribution.                              |
   //+------------------------------------------------------------------+
   double ScoreEqualLevel(
      SFTSLiquidityPool &pool)
     {
      if(pool.equal_level_pool ||
         pool.source_type ==
            FTS_LIQUIDITY_SOURCE_EQUAL_HIGH ||
         pool.source_type ==
            FTS_LIQUIDITY_SOURCE_EQUAL_LOW)
         return(15.0);

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Resolve touch-count contribution.                              |
   //+------------------------------------------------------------------+
   double ScoreTouches(
      SFTSLiquidityPool &pool)
     {
      if(pool.source_count <= 1)
         return(0.0);

      const int additional_touches =
         pool.source_count-1;

      return(
         MathMin(
            10.0,
            2.0*
            (double)additional_touches));
     }

   //+------------------------------------------------------------------+
   //| Resolve structural-source contribution.                        |
   //+------------------------------------------------------------------+
   double ScoreSourceStructure(
      SFTSLiquidityPool &pool)
     {
      const ENUM_FTS_STRUCTURE_CLASSIFICATION classification =
         pool.primary_source.structure_classification;

      switch(classification)
        {
         case FTS_STRUCTURE_HH:
         case FTS_STRUCTURE_LL:
            return(10.0);

         case FTS_STRUCTURE_EQUAL_HIGH:
         case FTS_STRUCTURE_EQUAL_LOW:
            return(10.0);

         case FTS_STRUCTURE_HL:
         case FTS_STRUCTURE_LH:
            return(5.0);

         case FTS_STRUCTURE_UNKNOWN:
         default:
            return(3.0);
        }
     }

   //+------------------------------------------------------------------+
   //| Resolve lifecycle contribution.                                |
   //+------------------------------------------------------------------+
   double ScoreLifecycle(
      SFTSLiquidityPool &pool)
     {
      if(pool.untouched &&
         pool.state ==
            FTS_LIQUIDITY_POOL_ACTIVE)
         return(15.0);

      if(pool.state ==
         FTS_LIQUIDITY_POOL_TOUCHED)
         return(6.0);

      if(pool.state ==
         FTS_LIQUIDITY_POOL_SWEPT &&
         pool.active)
         return(3.0);

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Resolve age contribution.                                      |
   //+------------------------------------------------------------------+
   double ScoreAge(
      SFTSLiquidityPool &pool)
     {
      if(pool.age_bars < 0)
         return(0.0);

      const int expiry_limit =
         MathMax(
            1,
            m_config.pool_expiry_bars);

      if(pool.age_bars >
         expiry_limit)
         return(0.0);

      const double age_ratio =
         (double)pool.age_bars/
         (double)expiry_limit;

      return(
         5.0*
         MathMax(
            0.0,
            1.0-age_ratio));
     }

   //+------------------------------------------------------------------+
   //| Resolve proximity contribution.                                |
   //+------------------------------------------------------------------+
   double ScoreProximity(
      SFTSLiquidityPool &pool,
      const double       market_price)
     {
      if(m_point_size <= 0.0)
         return(0.0);

      const double distance_points =
         MathAbs(
            pool.level-
            market_price)/
         m_point_size;

      const double distance_limit =
         (double)MathMax(
            100,
            m_config.pool_expiry_bars);

      const double ratio =
         MathMin(
            1.0,
            distance_points/
            distance_limit);

      return(
         15.0*
         MathMax(
            0.0,
            1.0-ratio));
     }

   //+------------------------------------------------------------------+
   //| Resolve trend-alignment contribution.                          |
   //+------------------------------------------------------------------+
   double ScoreTrendAlignment(
      SFTSLiquidityPool        &pool,
      const ENUM_FTS_MARKET_TREND market_trend)
     {
      if(market_trend ==
         FTS_TREND_UNKNOWN)
         return(0.0);

      if(market_trend ==
         FTS_TREND_RANGE)
        {
         if(pool.equal_level_pool)
            return(7.0);

         return(3.0);
        }

      if(market_trend ==
         FTS_TREND_BULLISH)
        {
         if(pool.side ==
            FTS_LIQUIDITY_BUY_SIDE)
            return(10.0);

         return(4.0);
        }

      if(market_trend ==
         FTS_TREND_BEARISH)
        {
         if(pool.side ==
            FTS_LIQUIDITY_SELL_SIDE)
            return(10.0);

         return(4.0);
        }

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Resolve terminal-state penalty.                                |
   //+------------------------------------------------------------------+
   double ScoreTerminalPenalty(
      SFTSLiquidityPool &pool)
     {
      if(pool.state ==
            FTS_LIQUIDITY_POOL_CONSUMED ||
         pool.consumed)
         return(-100.0);

      if(pool.state ==
            FTS_LIQUIDITY_POOL_INVALIDATED ||
         pool.invalidated)
         return(-100.0);

      if(pool.state ==
            FTS_LIQUIDITY_POOL_EXPIRED ||
         pool.expired)
         return(-100.0);

      if(pool.state ==
            FTS_LIQUIDITY_POOL_SWEPT &&
         !pool.active)
         return(-50.0);

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Convert score to strength class.                               |
   //+------------------------------------------------------------------+
   ENUM_FTS_LIQUIDITY_STRENGTH ResolveStrength(
      const double score)
     {
      if(score >= 75.0)
         return(
            FTS_LIQUIDITY_STRENGTH_INSTITUTIONAL);

      if(score >= 50.0)
         return(
            FTS_LIQUIDITY_STRENGTH_STRONG);

      if(score >= 30.0)
         return(
            FTS_LIQUIDITY_STRENGTH_MODERATE);

      return(
         FTS_LIQUIDITY_STRENGTH_WEAK);
     }

   //+------------------------------------------------------------------+
   //| Validate scoring input pools.                                  |
   //+------------------------------------------------------------------+
   bool ValidateInputs(
      SFTSLiquidityPool &pools[],
      const int          pool_count,
      const double       market_price,
      ENUM_TIMEFRAMES   &timeframe,
      string            &error_message)
     {
      timeframe =
         PERIOD_CURRENT;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Liquidity scoring engine is not initialized.";

         return(false);
        }

      if(pool_count <= 0 ||
         pool_count >
            ArraySize(
               pools))
        {
         error_message =
            "Liquidity scoring engine received an invalid pool count.";

         return(false);
        }

      if(pool_count >
         FTS_MAX_LIQUIDITY_POOLS)
        {
         error_message =
            "Liquidity scoring input exceeds pool capacity.";

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0)
        {
         error_message =
            "Liquidity scoring market price is invalid.";

         return(false);
        }

      timeframe =
         pools[0].timeframe;

      if(!FTSIsValidTimeframe(
            timeframe))
        {
         error_message =
            "Liquidity scoring input timeframe is invalid.";

         return(false);
        }

      for(int i = 0;
          i <
             pool_count;
          i++)
        {
         string pool_error =
            "";

         if(!FTSValidateLiquidityPool(
               pools[i],
               pool_error))
           {
            error_message =
               StringFormat(
                  "Liquidity scoring input pool %d is invalid: %s",
                  i,
                  pool_error);

            return(false);
           }

         if(pools[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Liquidity scoring input contains a mismatched symbol at index %d.",
                  i);

            return(false);
           }

         if(pools[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Liquidity scoring input contains mixed timeframes at index %d.",
                  i);

            return(false);
           }

         for(int previous = 0;
             previous < i;
             previous++)
           {
            if(pools[previous].pool_id ==
               pools[i].pool_id)
              {
               error_message =
                  StringFormat(
                     "Liquidity scoring input contains duplicate pool ID %I64u.",
                     pools[i].pool_id);

               return(false);
              }
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Score one liquidity pool.                                      |
   //+------------------------------------------------------------------+
   bool ScorePool(
      SFTSLiquidityPool           &input_pool,
      const double                 market_price,
      const ENUM_FTS_MARKET_TREND market_trend,
      SFTSLiquidityScoredPool     &scored_pool,
      string                      &error_message)
     {
      scored_pool.Reset();

      error_message =
         "";

      scored_pool.pool =
         input_pool;

      scored_pool.pool.distance_from_market =
         MathAbs(
            scored_pool.pool.level-
            market_price);

      scored_pool.breakdown.scope_score =
         ScoreScope(
            scored_pool.pool);

      scored_pool.breakdown.equal_level_score =
         ScoreEqualLevel(
            scored_pool.pool);

      scored_pool.breakdown.touch_score =
         ScoreTouches(
            scored_pool.pool);

      scored_pool.breakdown.source_structure_score =
         ScoreSourceStructure(
            scored_pool.pool);

      scored_pool.breakdown.lifecycle_score =
         ScoreLifecycle(
            scored_pool.pool);

      scored_pool.breakdown.age_score =
         ScoreAge(
            scored_pool.pool);

      scored_pool.breakdown.proximity_score =
         ScoreProximity(
            scored_pool.pool,
            market_price);

      scored_pool.breakdown.trend_alignment_score =
         ScoreTrendAlignment(
            scored_pool.pool,
            market_trend);

      scored_pool.breakdown.terminal_penalty =
         ScoreTerminalPenalty(
            scored_pool.pool);

      scored_pool.breakdown.raw_total =
         scored_pool.breakdown.scope_score+
         scored_pool.breakdown.equal_level_score+
         scored_pool.breakdown.touch_score+
         scored_pool.breakdown.source_structure_score+
         scored_pool.breakdown.lifecycle_score+
         scored_pool.breakdown.age_score+
         scored_pool.breakdown.proximity_score+
         scored_pool.breakdown.trend_alignment_score+
         scored_pool.breakdown.terminal_penalty;

      scored_pool.breakdown.normalized_total =
         ClampScore(
            scored_pool.breakdown.raw_total);

      scored_pool.breakdown.valid =
         true;

      scored_pool.pool.raw_score =
         scored_pool.breakdown.raw_total;

      scored_pool.pool.score =
         scored_pool.breakdown.normalized_total;

      scored_pool.pool.strength =
         ResolveStrength(
            scored_pool.pool.score);

      scored_pool.accepted =
         scored_pool.pool.IsTargetable() &&
         scored_pool.pool.score >=
            m_config.minimum_accepted_score;

      if(!scored_pool.accepted)
        {
         if(!scored_pool.pool.IsTargetable())
           {
            scored_pool.rejection_reason =
               "Liquidity pool is not targetable.";
           }
         else
           {
            scored_pool.rejection_reason =
               StringFormat(
                  "Liquidity pool score %.2f is below minimum %.2f.",
                  scored_pool.pool.score,
                  m_config.minimum_accepted_score);
           }
        }

      scored_pool.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateLiquidityScoredPool(
            scored_pool,
            m_config.minimum_accepted_score,
            validation_error))
        {
         scored_pool.valid =
            false;

         scored_pool.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Count one strength class.                                      |
   //+------------------------------------------------------------------+
   void CountStrength(
      const ENUM_FTS_LIQUIDITY_STRENGTH strength,
      SFTSLiquidityScoringResult       &result)
     {
      switch(strength)
        {
         case FTS_LIQUIDITY_STRENGTH_WEAK:
            result.weak_pool_count++;
            return;

         case FTS_LIQUIDITY_STRENGTH_MODERATE:
            result.moderate_pool_count++;
            return;

         case FTS_LIQUIDITY_STRENGTH_STRONG:
            result.strong_pool_count++;
            return;

         case FTS_LIQUIDITY_STRENGTH_INSTITUTIONAL:
            result.institutional_pool_count++;
            return;

         case FTS_LIQUIDITY_STRENGTH_UNKNOWN:
         default:
            result.weak_pool_count++;
            return;
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSLiquidityScoringEngine()
     {
      m_symbol =
         "";

      m_point_size =
         0.0;

      m_tick_size =
         0.0;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize scoring engine.                                      |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                symbol,
      SFTSLiquidityEngineConfig  &configuration,
      string                     &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Liquidity scoring engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Liquidity scoring engine symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      double point_size =
         0.0;

      ResetLastError();

      if(!SymbolInfoDouble(
            symbol,
            SYMBOL_POINT,
            point_size))
        {
         error_message =
            StringFormat(
               "Unable to read point size for %s. Error=%d.",
               symbol,
               GetLastError());

         return(false);
        }

      if(!MathIsValidNumber(
            point_size) ||
         point_size <= 0.0)
        {
         error_message =
            StringFormat(
               "Symbol %s has an invalid point size.",
               symbol);

         return(false);
        }

      double tick_size =
         0.0;

      ResetLastError();

      if(!SymbolInfoDouble(
            symbol,
            SYMBOL_TRADE_TICK_SIZE,
            tick_size))
        {
         tick_size =
            point_size;
        }

      if(!MathIsValidNumber(
            tick_size) ||
         tick_size <= 0.0)
         tick_size =
            point_size;

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_point_size =
         point_size;

      m_tick_size =
         tick_size;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down scoring engine.                                       |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_point_size =
         0.0;

      m_tick_size =
         0.0;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Score complete pool collection.                                |
   //+------------------------------------------------------------------+
   bool Score(
      SFTSLiquidityPool                &pools[],
      const int                         pool_count,
      const double                      market_price,
      const ENUM_FTS_MARKET_TREND       market_trend,
      SFTSLiquidityStatistics          &statistics,
      SFTSLiquidityScoringResult       &result,
      string                           &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.scoring_time =
         SafeCurrentTime();

      ENUM_TIMEFRAMES timeframe =
         PERIOD_CURRENT;

      if(!ValidateInputs(
            pools,
            pool_count,
            market_price,
            timeframe,
            error_message))
        {
         result.error_message =
            error_message;

         statistics.last_failure_time =
            result.scoring_time;

         statistics.last_error =
            error_message;

         return(false);
        }

      result.symbol =
         m_symbol;

      result.timeframe =
         timeframe;

      result.market_trend =
         market_trend;

      result.input_pool_count =
         pool_count;

      result.market_price =
         market_price;

      result.point_size =
         m_point_size;

      result.tick_size =
         m_tick_size;

      result.minimum_accepted_score =
         m_config.minimum_accepted_score;

      result.input_valid =
         true;

      if(ArrayResize(
            result.scored_pools,
            pool_count) !=
         pool_count)
        {
         error_message =
            "Unable to allocate liquidity scoring output.";

         result.error_message =
            error_message;

         return(false);
        }

      double score_total =
         0.0;

      for(int i = 0;
          i <
             pool_count;
          i++)
        {
         statistics.scoring_attempts++;

         SFTSLiquidityScoredPool scored_pool;
         scored_pool.Reset();

         string score_error =
            "";

         if(!ScorePool(
               pools[i],
               market_price,
               market_trend,
               scored_pool,
               score_error))
           {
            error_message =
               StringFormat(
                  "Unable to score liquidity pool %I64u: %s",
                  pools[i].pool_id,
                  score_error);

            result.error_message =
               error_message;

            statistics.last_failure_time =
               result.scoring_time;

            statistics.last_error =
               error_message;

            return(false);
           }

         result.scored_pools[i] =
            scored_pool;

         result.evaluated_pool_count++;

         statistics.successful_scores++;

         if(scored_pool.accepted)
           {
            result.accepted_pool_count++;
           }
         else
           {
            result.rejected_pool_count++;

            if(scored_pool.pool.IsTargetable())
               statistics.rejected_low_score_pools++;
           }

         if(scored_pool.pool.IsTargetable())
            result.active_pool_count++;
         else
            result.terminal_pool_count++;

         CountStrength(
            scored_pool.pool.strength,
            result);

         const double score =
            scored_pool.pool.score;

         score_total +=
            score;

         if(i == 0 ||
            score >
               result.highest_score)
           {
            result.highest_score =
               score;

            result.highest_scored_pool_index =
               i;
           }

         if(i == 0 ||
            score <
               result.lowest_score)
           {
            result.lowest_score =
               score;
           }
        }

      result.average_score =
         pool_count > 0 ?
         score_total/
         (double)pool_count :
         0.0;

      result.succeeded =
         true;

      result.valid =
         true;

      statistics.last_scan_time =
         result.scoring_time;

      statistics.last_success_time =
         result.scoring_time;

      statistics.last_error =
         "";

      string validation_error =
         "";

      if(!FTSValidateLiquidityScoringResult(
            result,
            validation_error))
        {
         result.succeeded =
            false;

         result.valid =
            false;

         result.error_message =
            validation_error;

         error_message =
            validation_error;

         statistics.last_failure_time =
            result.scoring_time;

         statistics.last_error =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Score pools from lifecycle-update output.                      |
   //+------------------------------------------------------------------+
   bool Score(
      SFTSLiquiditySweepDetectionResult &sweep_result,
      const double                       market_price,
      const ENUM_FTS_MARKET_TREND        market_trend,
      SFTSLiquidityStatistics           &statistics,
      SFTSLiquidityScoringResult        &result,
      string                            &error_message)
     {
      result.Reset();

      error_message =
         "";

      string sweep_error =
         "";

      if(!FTSValidateLiquiditySweepDetectionResult(
            sweep_result,
            sweep_error))
        {
         error_message =
            StringFormat(
               "Cannot score invalid liquidity lifecycle result: %s",
               sweep_error);

         result.error_message =
            error_message;

         return(false);
        }

      const int pool_count =
         sweep_result.input_pool_count;

      SFTSLiquidityPool updated_pools[];

      if(ArrayResize(
            updated_pools,
            pool_count) !=
         pool_count)
        {
         error_message =
            "Unable to allocate lifecycle pool scoring input.";

         result.error_message =
            error_message;

         return(false);
        }

      for(int i = 0;
          i <
             pool_count;
          i++)
        {
         updated_pools[i] =
            sweep_result.pool_updates[i].updated_pool;
        }

      const bool scored =
         Score(
            updated_pools,
            pool_count,
            market_price,
            market_trend,
            statistics,
            result,
            error_message);

      ArrayFree(
         updated_pools);

      return(scored);
     }

   //+------------------------------------------------------------------+
   //| Return highest accepted pool of requested side.                |
   //+------------------------------------------------------------------+
   bool GetStrongestAcceptedPool(
      SFTSLiquidityScoringResult &result,
      const ENUM_FTS_LIQUIDITY_SIDE side,
      SFTSLiquidityScoredPool    &scored_pool,
      string                     &error_message)
     {
      scored_pool.Reset();

      error_message =
         "";

      string result_error =
         "";

      if(!FTSValidateLiquidityScoringResult(
            result,
            result_error))
        {
         error_message =
            StringFormat(
               "Cannot query invalid liquidity scoring result: %s",
               result_error);

         return(false);
        }

      if(side !=
            FTS_LIQUIDITY_BUY_SIDE &&
         side !=
            FTS_LIQUIDITY_SELL_SIDE)
        {
         error_message =
            "Strongest-pool query side is invalid.";

         return(false);
        }

      int best_index =
         -1;

      double best_score =
         -1.0;

      for(int i = 0;
          i <
             result.evaluated_pool_count;
          i++)
        {
         if(!result.scored_pools[i].accepted)
            continue;

         if(result.scored_pools[i].pool.side !=
            side)
            continue;

         if(result.scored_pools[i].pool.score >
            best_score)
           {
            best_score =
               result.scored_pools[i].pool.score;

            best_index =
               i;
           }
        }

      if(best_index < 0)
        {
         error_message =
            StringFormat(
               "No accepted %s liquidity pool is available.",
               FTSLiquiditySideToString(
                  side));

         return(false);
        }

      scored_pool =
         result.scored_pools[
            best_index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return configured symbol.                                       |
   //+------------------------------------------------------------------+
   string Symbol()
     {
      return(m_symbol);
     }

   //+------------------------------------------------------------------+
   //| Return symbol point size.                                       |
   //+------------------------------------------------------------------+
   double PointSize()
     {
      return(m_point_size);
     }

   //+------------------------------------------------------------------+
   //| Return symbol tick size.                                        |
   //+------------------------------------------------------------------+
   double TickSize()
     {
      return(m_tick_size);
     }

   //+------------------------------------------------------------------+
   //| Return minimum accepted score.                                  |
   //+------------------------------------------------------------------+
   double MinimumAcceptedScore()
     {
      return(
         m_config.minimum_accepted_score);
     }
  };
  
  //+------------------------------------------------------------------+
//| Complete institutional Liquidity Engine orchestrator.            |
//+------------------------------------------------------------------+
class CFTSLiquidityEngine : public CFTSModule
  {
private:
   string                         m_symbol;
   ENUM_TIMEFRAMES                m_timeframe;

   SFTSLiquidityEngineConfig      m_config;
   SFTSLiquidityStatistics        m_statistics;
   SFTSLiquidityEngineSnapshot    m_snapshot;

   CFTSLiquidityPoolDetector      m_pool_detector;
   CFTSEqualLiquidityDetector     m_equal_detector;
   CFTSLiquiditySweepDetector     m_sweep_detector;
   CFTSLiquidityScoringEngine     m_scoring_engine;

   SFTSLiquidityPool              m_persistent_pools[];
   SFTSLiquiditySweep             m_persistent_events[];

   SFTSCommittedLiquidityEvent     m_pending_liquidity_events[];
   SFTSCommittedLiquidityEvent     m_committed_liquidity_events[];
   SFTSCommittedLiquiditySnapshot  m_committed_liquidity_snapshot;

   ulong                           m_bound_analysis_cycle_id;
   ulong                           m_bound_snapshot_generation;
   datetime                        m_bound_closed_bar_time;
   ulong                           m_next_committed_liquidity_event_id;

   CFTSRuntimeContext            *m_runtime_context;
   CFTSMarketDataEngine          *m_market_data_engine;
   CFTSIndicatorEngine           *m_indicator_engine;
   CFTSTimeframeEngine           *m_timeframe_engine;
   CFTSMarketStructureEngine     *m_structure_engine;

   CFTSLogger                    *m_logger;
   CFTSErrorHandler              *m_error_handler;
   CFTSPerformanceMonitor        *m_performance_monitor;
   CFTSEventBus                  *m_event_bus;

   ENUM_FTS_LIQUIDITY_ENGINE_STATE m_state;

   ulong                          m_refresh_cycle;
   ulong                          m_next_persistent_pool_id;
   ulong                          m_next_persistent_event_id;

   datetime                       m_initialization_time;
   datetime                       m_last_refresh_time;
   datetime                       m_last_success_time;
   datetime                       m_last_failure_time;

   string                         m_last_error;

   bool                           m_configured;
   bool                           m_initialized;
   bool                           m_running;

   //+------------------------------------------------------------------+
   //| Return usable current time.                                     |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time =
         TimeCurrent();

      if(current_time <= 0)
         current_time =
            TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Return current market reference price.                          |
   //+------------------------------------------------------------------+
   bool ResolveMarketPrice(
      double &market_price,
      string &error_message)
     {
      market_price =
         0.0;

      error_message =
         "";

      MqlTick tick;
      ZeroMemory(tick);

      ResetLastError();

      if(SymbolInfoTick(
            m_symbol,
            tick))
        {
         if(MathIsValidNumber(
               tick.bid) &&
            MathIsValidNumber(
               tick.ask) &&
            tick.bid > 0.0 &&
            tick.ask > 0.0)
           {
            market_price =
               (tick.bid+
                tick.ask)/
               2.0;

            return(true);
           }

         if(MathIsValidNumber(
               tick.last) &&
            tick.last > 0.0)
           {
            market_price =
               tick.last;

            return(true);
           }
        }

      double close_price =
         0.0;

      ResetLastError();

      if(SymbolInfoDouble(
            m_symbol,
            SYMBOL_BID,
            close_price) &&
         MathIsValidNumber(
            close_price) &&
         close_price > 0.0)
        {
         market_price =
            close_price;

         return(true);
        }

      error_message =
         StringFormat(
            "Unable to resolve a valid market price for %s. Error=%d.",
            m_symbol,
            GetLastError());

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Record one failed engine operation.                             |
   //+------------------------------------------------------------------+
   bool RecordFailure(
      const string operation,
      const string error_message)
     {
      m_last_failure_time =
         SafeCurrentTime();

      m_last_error =
         error_message;

      m_statistics.last_failure_time =
         m_last_failure_time;

      m_statistics.last_error =
         error_message;

      m_state =
         FTS_LIQUIDITY_ENGINE_FAILED;

      if(m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_GENERAL,
            "LiquidityEngine",
            StringFormat(
               "%s failed: %s",
               operation,
               error_message),
            GetLastError());
        }

      UpdateSnapshot();

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Record one performance observation.                             |
   //+------------------------------------------------------------------+
   void RecordPerformance(
      const string metric_name,
      const ulong  started_at,
      const bool   succeeded)
     {
      if(m_performance_monitor == NULL)
         return;

      const ulong elapsed =
         GetMicrosecondCount()-
         started_at;

      m_performance_monitor.Record(
         metric_name,
         elapsed,
         succeeded);
     }


   bool QueuePendingLiquidityEvent(
      const SFTSLiquidityPool &pool,
      const ENUM_FTS_LIQUIDITY_EVENT_TYPE event_type,
      const datetime confirmation_time,
      const bool invalidation,
      string &error_message)
     {
      error_message="";

      if(m_bound_analysis_cycle_id==0 ||
         m_bound_snapshot_generation==0 ||
         m_bound_closed_bar_time<=0)
        {
         error_message=
            "Liquidity Engine has no bound closed-bar cycle.";
         return(false);
        }

      if(!pool.valid || pool.pool_id==0)
        {
         error_message=
            "Cannot queue a Liquidity event from an invalid pool.";
         return(false);
        }

      const datetime resolved_confirmation_time=
         confirmation_time>0 ?
         confirmation_time :
         m_bound_closed_bar_time;

      const string fingerprint=
         FTSBuildLiquidityEventFingerprint(
            pool.symbol,
            pool.timeframe,
            pool.pool_id,
            event_type,
            pool.creation_time,
            resolved_confirmation_time,
            pool.level,
            pool.zone_low,
            pool.zone_high);

      for(int index=0;
          index<ArraySize(m_pending_liquidity_events);
          index++)
        {
         if(m_pending_liquidity_events[index].fingerprint==
            fingerprint)
            return(true);
        }

      for(int index=0;
          index<ArraySize(m_committed_liquidity_events);
          index++)
        {
         if(m_committed_liquidity_events[index].fingerprint==
            fingerprint)
            return(true);
        }

      if(m_next_committed_liquidity_event_id==0)
         m_next_committed_liquidity_event_id=1;

      const int new_size=
         ArraySize(m_pending_liquidity_events)+1;

      if(ArrayResize(
            m_pending_liquidity_events,
            new_size)!=new_size)
        {
         error_message=
            "Unable to allocate pending Liquidity-event storage.";
         return(false);
        }

      SFTSCommittedLiquidityEvent pending;
      pending.Reset();
      pending.liquidity_event_id=
         m_next_committed_liquidity_event_id++;
      pending.liquidity_pool_id=pool.pool_id;
      pending.analysis_cycle_id=m_bound_analysis_cycle_id;
      pending.snapshot_generation=m_bound_snapshot_generation;
      pending.symbol=pool.symbol;
      pending.timeframe=pool.timeframe;
      pending.side=pool.side;
      pending.source_type=pool.source_type;
      pending.event_type=event_type;
      pending.pool_state=pool.state;
      pending.commit_state=
         FTS_LIQUIDITY_COMMIT_STATE_PENDING_COMMIT;
      pending.origin_bar_time=pool.creation_time;
      pending.confirmation_bar_time=
         resolved_confirmation_time;
      pending.level=pool.level;
      pending.zone_low=pool.zone_low;
      pending.zone_high=pool.zone_high;
      pending.equal_high=
         pool.source_type==FTS_LIQUIDITY_SOURCE_EQUAL_HIGH;
      pending.equal_low=
         pool.source_type==FTS_LIQUIDITY_SOURCE_EQUAL_LOW;
      pending.invalidation=invalidation;
      pending.historical_reconstruction=false;
      pending.immutable=true;
      pending.fingerprint=fingerprint;
      pending.message=
         "Liquidity event is pending closed-bar commit.";
      pending.valid=true;

      string validation_error="";
      if(!pending.Validate(validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      m_pending_liquidity_events[new_size-1]=pending;
      return(true);
     }

   bool FindPoolById(
      const ulong pool_id,
      SFTSLiquidityPool &pool) const
     {
      pool.Reset();

      for(int index=0;
          index<ArraySize(m_persistent_pools);
          index++)
        {
         if(m_persistent_pools[index].pool_id==pool_id)
           {
            pool=m_persistent_pools[index];
            return(true);
           }
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Publish one custom Liquidity Engine event.                      |
   //+------------------------------------------------------------------+
   bool PublishLiquidityEvent(
      const string          event_code,
      const datetime        event_time,
      const double          price,
      const long            integer_value,
      const string          details)
     {
      if(!m_config.publish_events ||
         m_event_bus == NULL)
         return(true);

      SFTSEvent event;
      event.Reset();

      event.type =
         FTS_EVENT_CUSTOM;

      event.priority =
         FTS_EVENT_PRIORITY_NORMAL;

      event.dispatch_mode =
         FTS_EVENT_DISPATCH_SYNCHRONOUS;

      event.source =
         "LiquidityEngine";

      event.symbol =
         m_symbol;

      event.timeframe =
         m_timeframe;

      event.datetime_value_1 =
         event_time;

      event.double_value_1 =
         price;

      event.integer_value_1 =
         integer_value;

      event.integer_value_2 =
         (long)m_refresh_cycle;

      event.text_value_1 =
         event_code;

      event.text_value_2 =
         details;

      string publish_error =
         "";

      const bool published =
         m_event_bus.Publish(
            event,
            publish_error);

      if(published)
         return(true);

      m_statistics.publication_failures++;

      if(m_logger != NULL)
        {
         m_logger.Warn(
            FTS_CATEGORY_GENERAL,
            "LiquidityEngine",
            StringFormat(
               "Event publication failed: code=%s error=%s",
               event_code,
               publish_error));
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Validate external dependencies.                                 |
   //+------------------------------------------------------------------+
   bool ValidateDependencies(
      string &error_message)
     {
      error_message =
         "";

      if(m_runtime_context == NULL)
        {
         error_message =
            "Runtime Context dependency is required.";

         return(false);
        }

      if(m_market_data_engine == NULL)
        {
         error_message =
            "Market Data Engine dependency is required.";

         return(false);
        }

      if(m_indicator_engine == NULL)
        {
         error_message =
            "Indicator Engine dependency is required.";

         return(false);
        }

      if(m_timeframe_engine == NULL)
        {
         error_message =
            "Timeframe Engine dependency is required.";

         return(false);
        }

      if(m_structure_engine == NULL)
        {
         error_message =
            "Market Structure Engine dependency is required.";

         return(false);
        }

      if(!m_runtime_context.IsInitialized())
        {
         error_message =
            "Runtime Context is not initialized.";

         return(false);
        }

      if(!m_market_data_engine.IsInitialized())
        {
         error_message =
            "Market Data Engine is not initialized.";

         return(false);
        }

      if(!m_indicator_engine.IsInitialized())
        {
         error_message =
            "Indicator Engine is not initialized.";

         return(false);
        }

      if(!m_timeframe_engine.IsInitialized() ||
         !m_timeframe_engine.IsRunning())
        {
         error_message =
            "Timeframe Engine is not initialized and running.";

         return(false);
        }

      if(!m_structure_engine.IsInitialized() ||
         !m_structure_engine.IsRunning())
        {
         error_message =
            "Market Structure Engine is not initialized and running.";

         return(false);
        }

      if(!m_structure_engine.IsValid())
        {
         error_message =
            "Market Structure Engine is not structurally valid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether one Part 2 pool is superseded.                   |
   //+------------------------------------------------------------------+
   bool IsSupersededPoolIndex(
      const int                              pool_index,
      const SFTSEqualLiquidityDetectionResult &equal_result)
     {
      for(int i = 0;
          i <
             equal_result.superseded_single_pool_count;
          i++)
        {
         if(equal_result.superseded_single_pool_indexes[i] ==
            pool_index)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Append one pool to a bounded candidate array.                   |
   //+------------------------------------------------------------------+
   bool AppendCandidatePool(
      SFTSLiquidityPool &destination[],
      int                &count,
      const SFTSLiquidityPool &pool,
      string             &error_message)
     {
      error_message =
         "";

      if(count < 0 ||
         count >=
            FTS_MAX_LIQUIDITY_POOLS)
        {
         error_message =
            "Candidate liquidity pool capacity has been reached.";

         return(false);
        }

      const int resized =
         ArrayResize(
            destination,
            count+1);

      if(resized !=
         count+1)
        {
         error_message =
            "Unable to expand candidate liquidity pool storage.";

         return(false);
        }

      destination[count] =
         pool;

      count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether the left pool must appear after the right pool. |
   //|                                                                |
   //| The sweep detector contract requires oldest-to-newest pool      |
   //| ordering. Tie-breakers make equal-time ordering deterministic.  |
   //+------------------------------------------------------------------+
   bool CandidatePoolComesAfter(
      const SFTSLiquidityPool &left,
      const SFTSLiquidityPool &right)
     {
      if(left.creation_time !=
         right.creation_time)
        {
         return(
            left.creation_time >
            right.creation_time);
        }

      if(left.primary_source.source_time !=
         right.primary_source.source_time)
        {
         return(
            left.primary_source.source_time >
            right.primary_source.source_time);
        }

      if((int)left.side !=
         (int)right.side)
        {
         return(
            (int)left.side >
            (int)right.side);
        }

      if(left.level !=
         right.level)
        {
         return(
            left.level >
            right.level);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Normalize candidate pools into oldest-to-newest order.          |
   //|                                                                |
   //| Stable insertion sort is appropriate because the candidate set  |
   //| is bounded and normally small compared with the bar history.    |
   //+------------------------------------------------------------------+
   void SortCandidatePoolsChronologically(
      SFTSLiquidityPool &pools[],
      const int          pool_count)
     {
      if(pool_count <= 1)
         return;

      for(int i = 1;
          i < pool_count;
          i++)
        {
         SFTSLiquidityPool current =
            pools[i];

         int insertion_index =
            i-1;

         while(insertion_index >= 0 &&
               CandidatePoolComesAfter(
                  pools[insertion_index],
                  current))
           {
            pools[insertion_index+1] =
               pools[insertion_index];

            insertion_index--;
           }

         pools[insertion_index+1] =
            current;
        }
     }

   //+------------------------------------------------------------------+
   //| Merge single-swing and equal-level pool results.                |
   //+------------------------------------------------------------------+
   bool MergeCandidatePools(
      SFTSLiquidityPoolDetectionResult    &single_result,
      SFTSEqualLiquidityDetectionResult   &equal_result,
      SFTSLiquidityPool                   &merged_pools[],
      int                                 &merged_count,
      string                              &error_message)
     {
      ArrayFree(
         merged_pools);

      merged_count =
         0;

      error_message =
         "";

      for(int i = 0;
          i <
             single_result.detected_pool_count;
          i++)
        {
         if(IsSupersededPoolIndex(
               i,
               equal_result))
            continue;

         if(!AppendCandidatePool(
               merged_pools,
               merged_count,
               single_result.pools[i],
               error_message))
            return(false);
        }

      for(int i = 0;
          i <
             equal_result.accepted_cluster_count;
          i++)
        {
         if(!AppendCandidatePool(
               merged_pools,
               merged_count,
               equal_result.pools[i],
               error_message))
            return(false);
        }

      if(merged_count <= 0)
        {
         error_message =
            "Liquidity analysis produced no candidate pools.";

         return(false);
        }

      // Single-swing and equal-level detectors can each return valid
      // chronological sequences, but concatenating those sequences does
      // not guarantee that the merged result remains chronological.
      SortCandidatePoolsChronologically(
         merged_pools,
         merged_count);

      for(int i = 1;
          i < merged_count;
          i++)
        {
         if(merged_pools[i].creation_time <
            merged_pools[i-1].creation_time)
           {
            error_message =
               StringFormat(
                  "Candidate pool normalization failed at indexes %d and %d.",
                  i-1,
                  i);

            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether one persistent pool matches a candidate source.  |
   //+------------------------------------------------------------------+
   int FindPersistentPoolIndex(
      const SFTSLiquidityPool &candidate)
     {
      const double tolerance =
         MathMax(
            m_pool_detector.EqualityTolerancePrice(),
            m_pool_detector.TickSize());

      const int count =
         ArraySize(
            m_persistent_pools);

      for(int i = 0;
          i < count;
          i++)
        {
         if(m_persistent_pools[i].symbol !=
            candidate.symbol)
            continue;

         if(m_persistent_pools[i].timeframe !=
            candidate.timeframe)
            continue;

         if(m_persistent_pools[i].side !=
            candidate.side)
            continue;

         if(m_persistent_pools[i].source_type !=
            candidate.source_type)
            continue;

         if(m_persistent_pools[i].primary_source.source_time ==
               candidate.primary_source.source_time &&
            m_persistent_pools[i].primary_source.structure_point_type ==
               candidate.primary_source.structure_point_type)
            return(i);

         if(candidate.equal_level_pool &&
            m_persistent_pools[i].equal_level_pool &&
            MathAbs(
               m_persistent_pools[i].level-
               candidate.level) <=
               tolerance &&
            m_persistent_pools[i].primary_source.source_time ==
               candidate.primary_source.source_time)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Return whether one persistent event already exists.             |
   //+------------------------------------------------------------------+
   int FindPersistentEventIndex(
      const SFTSLiquiditySweep &candidate)
     {
      const int count =
         ArraySize(
            m_persistent_events);

      for(int i = 0;
          i < count;
          i++)
        {
         if(m_persistent_events[i].pool_id !=
            candidate.pool_id)
            continue;

         if(m_persistent_events[i].event_time !=
            candidate.event_time)
            continue;

         if(m_persistent_events[i].event_type !=
            candidate.event_type)
            continue;

         return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Replace temporary candidate IDs with persistent IDs.            |
   //+------------------------------------------------------------------+
   bool AssignPersistentPoolIds(
      SFTSLiquidityPool &pools[],
      const int          pool_count,
      string            &error_message)
     {
      error_message =
         "";

      for(int i = 0;
          i < pool_count;
          i++)
        {
         const int existing_index =
            FindPersistentPoolIndex(
               pools[i]);

         if(existing_index >= 0)
           {
            pools[i].pool_id =
               m_persistent_pools[
                  existing_index].pool_id;

            continue;
           }

         if(m_next_persistent_pool_id == 0)
           {
            error_message =
               "Persistent liquidity pool identifier overflow.";

            return(false);
           }

         pools[i].pool_id =
            m_next_persistent_pool_id;

         m_next_persistent_pool_id++;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Apply scored lifecycle pools to persistent storage.             |
   //+------------------------------------------------------------------+
   bool CommitPools(
      SFTSLiquidityScoringResult &scoring_result,
      string                     &error_message)
     {
      error_message =
         "";

      for(int i = 0;
          i <
             scoring_result.evaluated_pool_count;
          i++)
        {
         SFTSLiquidityPool pool =
            scoring_result.scored_pools[i].pool;

         const int existing_index =
            FindPersistentPoolIndex(
               pool);

         if(existing_index >= 0)
           {
            const ulong persistent_id =
               m_persistent_pools[
                  existing_index].pool_id;

            pool.pool_id =
               persistent_id;

            m_persistent_pools[
               existing_index] =
               pool;

            continue;
           }

         const int current_count =
            ArraySize(
               m_persistent_pools);

         if(current_count >=
             FTS_MAX_LIQUIDITY_POOLS)
           {
            error_message =
               "Persistent liquidity pool capacity has been reached.";

            return(false);
           }

         const int resized =
            ArrayResize(
               m_persistent_pools,
               current_count+1);

         if(resized !=
            current_count+1)
           {
            error_message =
               "Unable to expand persistent liquidity pool storage.";

            return(false);
           }

         m_persistent_pools[current_count] =
            pool;

         m_statistics.pools_detected++;

         if(pool.side ==
            FTS_LIQUIDITY_BUY_SIDE)
            m_statistics.buy_side_pools++;
         else
            m_statistics.sell_side_pools++;

         if(pool.source_type ==
            FTS_LIQUIDITY_SOURCE_SWING_HIGH)
            m_statistics.swing_high_pools++;
         else if(pool.source_type ==
                 FTS_LIQUIDITY_SOURCE_SWING_LOW)
            m_statistics.swing_low_pools++;
         else if(pool.source_type ==
                 FTS_LIQUIDITY_SOURCE_EQUAL_HIGH)
            m_statistics.equal_high_pools++;
         else if(pool.source_type ==
                 FTS_LIQUIDITY_SOURCE_EQUAL_LOW)
            m_statistics.equal_low_pools++;

         if(pool.scope ==
            FTS_LIQUIDITY_EXTERNAL)
            m_statistics.external_pools++;
         else if(pool.scope ==
                 FTS_LIQUIDITY_INTERNAL)
            m_statistics.internal_pools++;

         m_statistics.last_pool_time =
            pool.creation_time;

         if(m_config.log_pool_creation &&
            m_logger != NULL)
           {
            m_logger.Info(
               FTS_CATEGORY_GENERAL,
               "LiquidityEngine",
               StringFormat(
                  "Committed liquidity pool: %s",
                  FTSLiquidityPoolToString(
                     pool)));
           }

         string queue_error="";

         if(!QueuePendingLiquidityEvent(
               pool,
               FTS_LIQUIDITY_EVENT_TOUCH,
               pool.creation_time,
               false,
               queue_error))
           {
            error_message=
               "Unable to queue Liquidity pool creation: "+
               queue_error;
            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Commit unique sweep, grab, breakout, and lifecycle events.      |
   //+------------------------------------------------------------------+
   bool CommitEvents(
      SFTSLiquiditySweepDetectionResult &sweep_result,
      string                            &error_message)
     {
      error_message =
         "";

      for(int i = 0;
          i <
             sweep_result.confirmed_event_count;
          i++)
        {
         SFTSLiquiditySweep event =
            sweep_result.events[i];

         if(FindPersistentEventIndex(
               event) >= 0)
           {
            m_statistics.duplicate_event_rejections++;

            continue;
           }

         if(m_next_persistent_event_id == 0)
           {
            error_message =
               "Persistent liquidity event identifier overflow.";

            return(false);
           }

         event.event_id =
            m_next_persistent_event_id;

         m_next_persistent_event_id++;

         const int current_count =
            ArraySize(
               m_persistent_events);

         if(current_count >=
             FTS_MAX_LIQUIDITY_SWEEPS)
           {
            error_message =
               "Persistent liquidity event capacity has been reached.";

            return(false);
           }

         const int resized =
            ArrayResize(
               m_persistent_events,
               current_count+1);

         if(resized !=
            current_count+1)
           {
            error_message =
               "Unable to expand persistent liquidity event storage.";

            return(false);
           }

         // Discovery Item D12 (docs/institutional-roadmap/00-MASTER-ROADMAP.md): source-level fix,
         // mirroring the analogous fix in MarketStructure/FTS_MarketStructureEngine.mqh's CommitBreak().
         // Confirmation lag on the underlying pool/sweep detection means an event can be *discovered*
         // (and thus committed here) long after event_times that were discovered sooner, so an
         // unconditional end-of-array append does not keep m_persistent_events[] in event_time order --
         // which every reader of this array (CopyEvents() and its downstream consumer fixed this
         // session, GetLatestEvent()) already assumes. Insert at the correct sorted position instead --
         // discovery/commit order and event_id assignment above are unchanged; only this array's
         // position is corrected.
         int insert_index=current_count;

         while(insert_index>0 &&
               m_persistent_events[insert_index-1].event_time>
                  event.event_time)
           {
            m_persistent_events[insert_index]=
               m_persistent_events[insert_index-1];

            insert_index--;
           }

         m_persistent_events[insert_index] =
            event;

         if(event.event_type ==
            FTS_LIQUIDITY_EVENT_SWEEP)
           {
            m_statistics.confirmed_sweeps++;
            m_statistics.swept_pools++;
           }
         else if(event.event_type ==
                 FTS_LIQUIDITY_EVENT_GRAB)
           {
            m_statistics.confirmed_sweeps++;
            m_statistics.confirmed_grabs++;
            m_statistics.swept_pools++;
           }
         else if(event.event_type ==
                 FTS_LIQUIDITY_EVENT_BREAKOUT)
           {
            m_statistics.breakout_events++;
            m_statistics.consumed_pools++;
           }
         else if(event.event_type ==
                 FTS_LIQUIDITY_EVENT_CONSUMPTION)
           {
            m_statistics.consumed_pools++;
           }
         else if(event.event_type ==
                 FTS_LIQUIDITY_EVENT_INVALIDATION)
           {
            m_statistics.invalidated_pools++;
           }

         m_statistics.last_sweep_time =
            event.event_time;

         if(m_config.log_sweeps &&
            m_logger != NULL)
           {
            m_logger.Info(
               FTS_CATEGORY_GENERAL,
               "LiquidityEngine",
               StringFormat(
                  "Committed liquidity event: %s",
                  FTSLiquiditySweepToString(
                     event)));
           }

         const string event_code =
            event.event_type ==
               FTS_LIQUIDITY_EVENT_GRAB ?
               "LIQUIDITY_GRAB" :
            event.event_type ==
               FTS_LIQUIDITY_EVENT_BREAKOUT ?
               "LIQUIDITY_BREAKOUT" :
            event.event_type ==
               FTS_LIQUIDITY_EVENT_CONSUMPTION ?
               "LIQUIDITY_CONSUMPTION" :
            event.event_type ==
               FTS_LIQUIDITY_EVENT_INVALIDATION ?
               "LIQUIDITY_INVALIDATION" :
               "LIQUIDITY_SWEEP";

         SFTSLiquidityPool source_pool;
         source_pool.Reset();

         if(!FindPoolById(
               event.pool_id,
               source_pool))
           {
            error_message=
               "Liquidity event references an unknown persistent pool.";
            return(false);
           }

         const bool invalidation=
            event.event_type==FTS_LIQUIDITY_EVENT_INVALIDATION ||
            event.event_type==FTS_LIQUIDITY_EVENT_CONSUMPTION;

         string queue_error="";

         if(!QueuePendingLiquidityEvent(
               source_pool,
               event.event_type,
               event.event_time,
               invalidation,
               queue_error))
           {
            error_message=
               "Unable to queue Liquidity lifecycle event: "+
               queue_error;
            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Recalculate lifecycle counters from persistent state.           |
   //+------------------------------------------------------------------+
   void RebuildLifecycleStatistics()
     {
      m_statistics.active_pools =
         0;

      m_statistics.touched_pools =
         0;

      m_statistics.expired_pools =
         0;

      const int pool_count =
         ArraySize(
            m_persistent_pools);

      for(int i = 0;
          i < pool_count;
          i++)
        {
         if(m_persistent_pools[i].IsTargetable())
            m_statistics.active_pools++;

         if(m_persistent_pools[i].state ==
            FTS_LIQUIDITY_POOL_TOUCHED)
            m_statistics.touched_pools++;

         if(m_persistent_pools[i].expired)
            m_statistics.expired_pools++;
        }
     }

   //+------------------------------------------------------------------+
   //| Update public Liquidity Engine snapshot.                        |
   //+------------------------------------------------------------------+
   void UpdateSnapshot()
     {
      m_snapshot.symbol =
         m_symbol;

      m_snapshot.timeframe =
         m_timeframe;

      m_snapshot.state =
         m_state;

      m_snapshot.total_pool_count =
         ArraySize(
            m_persistent_pools);

      m_snapshot.active_pool_count =
         0;

      m_snapshot.buy_side_pool_count =
         0;

      m_snapshot.sell_side_pool_count =
         0;

      m_snapshot.internal_pool_count =
         0;

      m_snapshot.external_pool_count =
         0;

      m_snapshot.swept_pool_count =
         0;

      m_snapshot.consumed_pool_count =
         0;

      m_snapshot.invalidated_pool_count =
         0;

      m_snapshot.expired_pool_count =
         0;

      m_snapshot.strongest_buy_side_score =
         0.0;

      m_snapshot.strongest_sell_side_score =
         0.0;

      m_snapshot.nearest_buy_side_level =
         0.0;

      m_snapshot.nearest_sell_side_level =
         0.0;

      m_snapshot.has_active_buy_side_liquidity =
         false;

      m_snapshot.has_active_sell_side_liquidity =
         false;

      double market_price =
         0.0;

      string market_error =
         "";

      const bool market_price_available =
         ResolveMarketPrice(
            market_price,
            market_error);

      double nearest_buy_distance =
         0.0;

      double nearest_sell_distance =
         0.0;

      const int pool_count =
         ArraySize(
            m_persistent_pools);

      for(int i = 0;
          i < pool_count;
          i++)
        {
         SFTSLiquidityPool pool =
            m_persistent_pools[i];

         if(pool.side ==
            FTS_LIQUIDITY_BUY_SIDE)
            m_snapshot.buy_side_pool_count++;
         else if(pool.side ==
                 FTS_LIQUIDITY_SELL_SIDE)
            m_snapshot.sell_side_pool_count++;

         if(pool.scope ==
            FTS_LIQUIDITY_INTERNAL)
            m_snapshot.internal_pool_count++;
         else if(pool.scope ==
                 FTS_LIQUIDITY_EXTERNAL)
            m_snapshot.external_pool_count++;

         if(pool.swept)
            m_snapshot.swept_pool_count++;

         if(pool.consumed)
            m_snapshot.consumed_pool_count++;

         if(pool.invalidated)
            m_snapshot.invalidated_pool_count++;

         if(pool.expired)
            m_snapshot.expired_pool_count++;

         if(!pool.IsTargetable())
            continue;

         m_snapshot.active_pool_count++;

         if(pool.side ==
            FTS_LIQUIDITY_BUY_SIDE)
           {
            m_snapshot.has_active_buy_side_liquidity =
               true;

            if(pool.score >
               m_snapshot.strongest_buy_side_score)
               m_snapshot.strongest_buy_side_score =
                  pool.score;

            if(market_price_available)
              {
               const double distance =
                  MathAbs(
                     pool.level-
                     market_price);

               if(m_snapshot.nearest_buy_side_level <= 0.0 ||
                  distance <
                     nearest_buy_distance)
                 {
                  nearest_buy_distance =
                     distance;

                  m_snapshot.nearest_buy_side_level =
                     pool.level;
                 }
              }
           }
         else if(pool.side ==
                 FTS_LIQUIDITY_SELL_SIDE)
           {
            m_snapshot.has_active_sell_side_liquidity =
               true;

            if(pool.score >
               m_snapshot.strongest_sell_side_score)
               m_snapshot.strongest_sell_side_score =
                  pool.score;

            if(market_price_available)
              {
               const double distance =
                  MathAbs(
                     pool.level-
                     market_price);

               if(m_snapshot.nearest_sell_side_level <= 0.0 ||
                  distance <
                     nearest_sell_distance)
                 {
                  nearest_sell_distance =
                     distance;

                  m_snapshot.nearest_sell_side_level =
                     pool.level;
                 }
              }
           }
        }

      m_snapshot.confirmed_sweep_count =
         (int)m_statistics.confirmed_sweeps;

      m_snapshot.confirmed_grab_count =
         (int)m_statistics.confirmed_grabs;

      m_snapshot.initialization_time =
         m_initialization_time;

      m_snapshot.last_refresh_time =
         m_last_refresh_time;

      m_snapshot.last_success_time =
         m_last_success_time;

      m_snapshot.last_failure_time =
         m_last_failure_time;

      m_snapshot.latest_pool_time =
         m_statistics.last_pool_time;

      m_snapshot.latest_sweep_time =
         m_statistics.last_sweep_time;

      m_snapshot.refresh_cycle =
         m_refresh_cycle;

      m_snapshot.configured =
         m_configured;

      m_snapshot.initialized =
         m_initialized;

      m_snapshot.running =
         m_running;

      m_snapshot.valid =
         m_initialized &&
         m_pool_detector.IsInitialized() &&
         m_equal_detector.IsInitialized() &&
         m_sweep_detector.IsInitialized() &&
         m_scoring_engine.IsInitialized() &&
         m_structure_engine != NULL &&
         m_timeframe_engine != NULL;

      m_snapshot.operational =
         m_snapshot.valid &&
         m_running &&
         m_structure_engine.IsRunning() &&
         m_timeframe_engine.IsRunning() &&
         m_snapshot.active_pool_count > 0;

      m_snapshot.last_error =
         m_last_error;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSLiquidityEngine()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_runtime_context =
         NULL;

      m_market_data_engine =
         NULL;

      m_indicator_engine =
         NULL;

      m_timeframe_engine =
         NULL;

      m_structure_engine =
         NULL;

      m_logger =
         NULL;

      m_error_handler =
         NULL;

      m_performance_monitor =
         NULL;

      m_event_bus =
         NULL;

      m_state =
         FTS_LIQUIDITY_ENGINE_UNCONFIGURED;

      m_refresh_cycle =
         0;

      m_next_persistent_pool_id =
         1;

      m_next_persistent_event_id =
         1;

      m_bound_analysis_cycle_id=0;
      m_bound_snapshot_generation=0;
      m_bound_closed_bar_time=0;
      m_next_committed_liquidity_event_id=1;
      ArrayResize(m_pending_liquidity_events,0);
      ArrayResize(m_committed_liquidity_events,0);
      m_committed_liquidity_snapshot.Reset();

      m_initialization_time =
         0;

      m_last_refresh_time =
         0;

      m_last_success_time =
         0;

      m_last_failure_time =
         0;

      m_last_error =
         "";

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_config.SetDefaults();
      m_statistics.Reset();
      m_snapshot.Reset();

      ArrayFree(
         m_persistent_pools);

      ArrayFree(
         m_persistent_events);
     }

   //+------------------------------------------------------------------+
   //| Return module name.                                             |
   //+------------------------------------------------------------------+
   virtual string Name()
     {
      return(
         "LiquidityEngine");
     }

   //+------------------------------------------------------------------+
   //| Configure module and dependencies.                              |
   //+------------------------------------------------------------------+
   bool Configure(
      const string                    symbol,
      const ENUM_TIMEFRAMES           timeframe,
      SFTSLiquidityEngineConfig      &configuration,
      CFTSRuntimeContext             *runtime_context,
      CFTSMarketDataEngine           *market_data_engine,
      CFTSIndicatorEngine            *indicator_engine,
      CFTSTimeframeEngine            *timeframe_engine,
      CFTSMarketStructureEngine      *structure_engine,
      CFTSLogger                     *logger,
      CFTSErrorHandler               *error_handler,
      CFTSPerformanceMonitor         *performance_monitor,
      CFTSEventBus                   *event_bus,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Liquidity Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Liquidity Engine symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Liquidity Engine timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(runtime_context == NULL ||
         market_data_engine == NULL ||
         indicator_engine == NULL ||
         timeframe_engine == NULL ||
         structure_engine == NULL)
        {
         error_message =
            "Liquidity Engine core dependencies cannot be null.";

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_runtime_context =
         runtime_context;

      m_market_data_engine =
         market_data_engine;

      m_indicator_engine =
         indicator_engine;

      m_timeframe_engine =
         timeframe_engine;

      m_structure_engine =
         structure_engine;

      m_logger =
         logger;

      m_error_handler =
         error_handler;

      m_performance_monitor =
         performance_monitor;

      m_event_bus =
         event_bus;

      m_configured =
         true;

      m_state =
         FTS_LIQUIDITY_ENGINE_CONFIGURED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize all Liquidity Engine components.                     |
   //+------------------------------------------------------------------+
   virtual bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Liquidity Engine is already initialized.";

         return(false);
        }

      if(!m_configured)
        {
         error_message =
            "Liquidity Engine has not been configured.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_state =
         FTS_LIQUIDITY_ENGINE_INITIALIZING;

      m_statistics.Reset();

      ArrayFree(
         m_persistent_pools);

      ArrayFree(
         m_persistent_events);

      if(!m_pool_detector.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         return(
            RecordFailure(
               "Initialize.PoolDetector",
               error_message));
        }

      if(!m_equal_detector.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_pool_detector.Shutdown();

         return(
            RecordFailure(
               "Initialize.EqualDetector",
               error_message));
        }

      if(!m_sweep_detector.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_equal_detector.Shutdown();
         m_pool_detector.Shutdown();

         return(
            RecordFailure(
               "Initialize.SweepDetector",
               error_message));
        }

      if(!m_scoring_engine.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_sweep_detector.Shutdown();
         m_equal_detector.Shutdown();
         m_pool_detector.Shutdown();

         return(
            RecordFailure(
               "Initialize.ScoringEngine",
               error_message));
        }

      m_refresh_cycle =
         0;

      m_next_persistent_pool_id =
         1;

      m_next_persistent_event_id =
         1;

      m_initialization_time =
         SafeCurrentTime();

      m_last_refresh_time =
         0;

      m_last_success_time =
         0;

      m_last_failure_time =
         0;

      m_last_error =
         "";

      m_statistics.initialization_time =
         m_initialization_time;

      m_initialized =
         true;

      m_running =
         false;

      m_state =
         FTS_LIQUIDITY_ENGINE_INITIALIZED;

      if(m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "LiquidityEngine.Refresh",
            "LiquidityEngine",
            200000);

         m_performance_monitor.RegisterMetric(
            "LiquidityEngine.PoolDetection",
            "LiquidityEngine",
            75000);

         m_performance_monitor.RegisterMetric(
            "LiquidityEngine.EqualDetection",
            "LiquidityEngine",
            100000);

         m_performance_monitor.RegisterMetric(
            "LiquidityEngine.SweepDetection",
            "LiquidityEngine",
            200000);

         m_performance_monitor.RegisterMetric(
            "LiquidityEngine.Scoring",
            "LiquidityEngine",
            75000);
        }

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "LiquidityEngine",
            StringFormat(
               "Initialized symbol=%s timeframe=%s history=%d "
               "confirmation=%s minimum_score=%.2f",
               m_symbol,
               EnumToString(
                  m_timeframe),
               m_config.history_bars,
               FTSLiquidityConfirmationModeToString(
                  m_config.confirmation_mode),
               m_config.minimum_accepted_score));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start Liquidity Engine.                                         |
   //+------------------------------------------------------------------+
   virtual bool Start(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Liquidity Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Liquidity Engine is already running.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_running =
         true;

      m_state =
         FTS_LIQUIDITY_ENGINE_RUNNING;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop while preserving persistent liquidity state.              |
   //+------------------------------------------------------------------+
   virtual bool Stop(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
         return(true);

      m_running =
         false;

      m_state =
         FTS_LIQUIDITY_ENGINE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Execute complete Liquidity Engine refresh.                      |
   //+------------------------------------------------------------------+
   bool Refresh(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Liquidity Engine must be initialized and running.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
        {
         return(
            RecordFailure(
               "Refresh.Dependencies",
               error_message));
        }

      const ulong refresh_started =
         GetMicrosecondCount();

      m_refresh_cycle++;

      m_statistics.scan_attempts++;

      SFTSSwingPoint structure_swings[];

      int structure_swing_count =
         0;

      if(!m_structure_engine.CopySwings(
            structure_swings,
            structure_swing_count,
            error_message))
        {
         ArrayFree(
            structure_swings);

         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CopyStructureSwings",
               error_message));
        }

      if(structure_swing_count <= 0)
        {
         ArrayFree(
            structure_swings);

         error_message =
            "Market Structure Engine returned no confirmed swings.";

         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.NoStructure",
               error_message));
        }

      SFTSLiquidityStatistics temporary_statistics;
      temporary_statistics.Reset();

      SFTSLiquidityPoolDetectionResult single_result;
      single_result.Reset();

      const ulong pool_detection_started =
         GetMicrosecondCount();

      const bool single_detected =
         m_pool_detector.Detect(
            structure_swings,
            structure_swing_count,
            temporary_statistics,
            single_result,
            error_message);

      RecordPerformance(
         "LiquidityEngine.PoolDetection",
         pool_detection_started,
         single_detected);

      if(!single_detected)
        {
         ArrayFree(
            structure_swings);

         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.PoolDetection",
               error_message));
        }

      SFTSEqualLiquidityDetectionResult equal_result;
      equal_result.Reset();

      const ulong equal_detection_started =
         GetMicrosecondCount();

      const bool equal_detected =
         m_equal_detector.Detect(
            structure_swings,
            structure_swing_count,
            single_result,
            temporary_statistics,
            equal_result,
            error_message);

      RecordPerformance(
         "LiquidityEngine.EqualDetection",
         equal_detection_started,
         equal_detected);

      ArrayFree(
         structure_swings);

      if(!equal_detected)
        {
         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.EqualDetection",
               error_message));
        }

      SFTSLiquidityPool candidate_pools[];

      int candidate_pool_count =
         0;

      if(!MergeCandidatePools(
            single_result,
            equal_result,
            candidate_pools,
            candidate_pool_count,
            error_message))
        {
         ArrayFree(
            candidate_pools);

         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.MergePools",
               error_message));
        }

      if(!AssignPersistentPoolIds(
            candidate_pools,
            candidate_pool_count,
            error_message))
        {
         ArrayFree(
            candidate_pools);

         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.AssignPoolIds",
               error_message));
        }

      SFTSTimeframeRefreshResult timeframe_refresh;
      timeframe_refresh.Reset();

      SFTSTimeframeNewBarResult new_bar_result;
      new_bar_result.Reset();

      if(!m_timeframe_engine.RefreshTimeframe(
            m_timeframe,
            timeframe_refresh,
            new_bar_result,
            error_message))
        {
         ArrayFree(
            candidate_pools);

         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.Timeframe",
               error_message));
        }

      // Liquidity analysis begins at shift 1 because only completed
      // candles may contribute to institutional liquidity detection.
      // A cache containing N bars exposes indices 0..N-1; therefore a
      // request starting at shift 1 can safely consume at most N-1 bars.
      const int closed_bar_start_shift =
         1;

      const SFTSTimeframeEngineConfig timeframe_configuration =
         m_timeframe_engine.Configuration();

      const int configured_cache_bars =
         timeframe_configuration.default_history_bars;

      const int maximum_closed_bars_from_cache =
         configured_cache_bars-
         closed_bar_start_shift;

      if(maximum_closed_bars_from_cache <
         FTS_MIN_LIQUIDITY_HISTORY_BARS)
        {
         ArrayFree(
            candidate_pools);

         error_message =
            StringFormat(
               "Configured Timeframe cache is insufficient for Liquidity "
               "analysis: cache=%d closed_capacity=%d required=%d.",
               configured_cache_bars,
               maximum_closed_bars_from_cache,
               FTS_MIN_LIQUIDITY_HISTORY_BARS);

         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CacheCapacity",
               error_message));
        }

      const int requested_bars =
         MathMin(
            MathMax(
               FTS_MIN_LIQUIDITY_HISTORY_BARS,
               m_config.history_bars),
            MathMin(
               FTS_MAX_LIQUIDITY_HISTORY_BARS,
               maximum_closed_bars_from_cache));

      SFTSTimeframeBar bars[];

      int copied_bars =
         0;

      if(!m_timeframe_engine.CopyBars(
            m_timeframe,
            closed_bar_start_shift,
            requested_bars,
            true,
            true,
            bars,
            copied_bars,
            error_message))
        {
         ArrayFree(
            candidate_pools);

         ArrayFree(
            bars);

         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CopyBars",
               error_message));
        }

      if(copied_bars <= 0)
        {
         ArrayFree(
            candidate_pools);

         ArrayFree(
            bars);

         error_message =
            "Liquidity Engine received no closed timeframe bars.";

         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.NoBars",
               error_message));
        }

      SFTSStructureBreakEvent structure_breaks[];

      int structure_break_count =
         0;

      string structure_break_error =
         "";

      if(!m_structure_engine.CopyBreaks(
            structure_breaks,
            structure_break_count,
            structure_break_error))
        {
         ArrayFree(
            structure_breaks);

         structure_break_count =
            0;
        }

      // Discovery Item D12 (docs/institutional-roadmap/D12-pipeline-invariant-audit.md): the
      // chronological-order check applied to structure_breaks[] later in this pass requires strict
      // non-decreasing break_time, but CopyBreaks() offers no ordering guarantee of its own. Sorting
      // defensively at the point of consumption is correct regardless of whether the upstream
      // Market Structure list is itself ever out of order -- not yet traced to that origin (see
      // D12's own "root not yet fully traced" note), but sorting here is the correct fix either way.
      // Insertion sort: structure_break_count is bounded and the source is expected to already be
      // close to sorted, matching the same reasoning used for the identical OrderBlock fix.
      for(int structure_break_index = 1;
          structure_break_index < structure_break_count;
          structure_break_index++)
        {
         SFTSStructureBreakEvent structure_break_key =
            structure_breaks[structure_break_index];

         int structure_break_j =
            structure_break_index - 1;

         while(structure_break_j >= 0 &&
               structure_breaks[structure_break_j].break_time >
                  structure_break_key.break_time)
           {
            structure_breaks[structure_break_j + 1] =
               structure_breaks[structure_break_j];

            structure_break_j--;
           }

         structure_breaks[structure_break_j + 1] =
            structure_break_key;
        }

      SFTSLiquiditySweepDetectionResult sweep_result;
      sweep_result.Reset();

      const ulong sweep_detection_started =
         GetMicrosecondCount();

      const bool sweeps_detected =
         m_sweep_detector.Detect(
            bars,
            copied_bars,
            candidate_pools,
            candidate_pool_count,
            structure_breaks,
            structure_break_count,
            temporary_statistics,
            sweep_result,
            error_message);

      RecordPerformance(
         "LiquidityEngine.SweepDetection",
         sweep_detection_started,
         sweeps_detected);

      ArrayFree(
         bars);

      ArrayFree(
         structure_breaks);

      ArrayFree(
         candidate_pools);

      if(!sweeps_detected)
        {
         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.SweepDetection",
               error_message));
        }

      double market_price =
         0.0;

      if(!ResolveMarketPrice(
            market_price,
            error_message))
        {
         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.MarketPrice",
               error_message));
        }

      const ENUM_FTS_MARKET_TREND structure_trend =
         m_structure_engine.Trend();

      SFTSLiquidityScoringResult scoring_result;
      scoring_result.Reset();

      const ulong scoring_started =
         GetMicrosecondCount();

      const bool scored =
         m_scoring_engine.Score(
            sweep_result,
            market_price,
            structure_trend,
            temporary_statistics,
            scoring_result,
            error_message);

      RecordPerformance(
         "LiquidityEngine.Scoring",
         scoring_started,
         scored);

      if(!scored)
        {
         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.Scoring",
               error_message));
        }

      if(!CommitPools(
            scoring_result,
            error_message))
        {
         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CommitPools",
               error_message));
        }

      if(!CommitEvents(
            sweep_result,
            error_message))
        {
         m_statistics.failed_scans++;

         RecordPerformance(
            "LiquidityEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CommitEvents",
               error_message));
        }

      RebuildLifecycleStatistics();

      m_statistics.successful_scans++;

      m_statistics.last_scan_time =
         SafeCurrentTime();

      m_statistics.last_success_time =
         m_statistics.last_scan_time;

      m_statistics.last_error =
         "";

      m_last_refresh_time =
         m_statistics.last_scan_time;

      m_last_success_time =
         m_last_refresh_time;

      m_last_error =
         "";

      m_state =
         FTS_LIQUIDITY_ENGINE_RUNNING;

      UpdateSnapshot();

      RecordPerformance(
         "LiquidityEngine.Refresh",
         refresh_started,
         true);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset persistent state while retaining configuration.           |
   //+------------------------------------------------------------------+
   virtual bool Reset(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Liquidity Engine is not initialized.";

         return(false);
        }

      ArrayFree(
         m_persistent_pools);

      ArrayFree(
         m_persistent_events);

      m_statistics.Reset();

      m_statistics.initialization_time =
         m_initialization_time;

      m_refresh_cycle =
         0;

      m_next_persistent_pool_id =
         1;

      m_next_persistent_event_id =
         1;

      m_last_refresh_time =
         0;

      m_last_success_time =
         0;

      m_last_failure_time =
         0;

      m_last_error =
         "";

      m_state =
         m_running ?
         FTS_LIQUIDITY_ENGINE_RUNNING :
         FTS_LIQUIDITY_ENGINE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down Liquidity Engine.                                     |
   //+------------------------------------------------------------------+
   virtual bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized &&
         !m_configured)
         return(true);

      m_running =
         false;

      m_scoring_engine.Shutdown();
      m_sweep_detector.Shutdown();
      m_equal_detector.Shutdown();
      m_pool_detector.Shutdown();

      ArrayFree(
         m_persistent_pools);

      ArrayFree(
         m_persistent_events);

      m_statistics.Reset();

      m_runtime_context =
         NULL;

      m_market_data_engine =
         NULL;

      m_indicator_engine =
         NULL;

      m_timeframe_engine =
         NULL;

      m_structure_engine =
         NULL;

      m_logger =
         NULL;

      m_error_handler =
         NULL;

      m_performance_monitor =
         NULL;

      m_event_bus =
         NULL;

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_refresh_cycle =
         0;

      m_next_persistent_pool_id =
         1;

      m_next_persistent_event_id =
         1;

      m_configured =
         false;

      m_initialized =
         false;

      m_state =
         FTS_LIQUIDITY_ENGINE_SHUTDOWN;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve persistent pool by index.                              |
   //+------------------------------------------------------------------+
   bool GetPool(
      const int          index,
      SFTSLiquidityPool &pool,
      string            &error_message)
     {
      pool.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Liquidity Engine is not initialized.";

         return(false);
        }

      const int count =
         ArraySize(
            m_persistent_pools);

      if(index < 0 ||
         index >= count)
        {
         error_message =
            StringFormat(
               "Liquidity pool index %d is unavailable. Count=%d.",
               index,
               count);

         return(false);
        }

      pool =
         m_persistent_pools[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve persistent event by index.                             |
   //+------------------------------------------------------------------+
   bool GetEvent(
      const int           index,
      SFTSLiquiditySweep &event,
      string             &error_message)
     {
      event.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Liquidity Engine is not initialized.";

         return(false);
        }

      const int count =
         ArraySize(
            m_persistent_events);

      if(index < 0 ||
         index >= count)
        {
         error_message =
            StringFormat(
               "Liquidity event index %d is unavailable. Count=%d.",
               index,
               count);

         return(false);
        }

      event =
         m_persistent_events[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest event.                                            |
   //+------------------------------------------------------------------+
   bool GetLatestEvent(
      SFTSLiquiditySweep &event,
      string             &error_message)
     {
      event.Reset();

      error_message =
         "";

      const int count =
         ArraySize(
            m_persistent_events);

      if(count <= 0)
        {
         error_message =
            "No persistent liquidity event is available.";

         return(false);
        }

      event =
         m_persistent_events[
            count-1];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return strongest targetable pool of requested side.             |
   //+------------------------------------------------------------------+
   bool GetStrongestPool(
      const ENUM_FTS_LIQUIDITY_SIDE side,
      SFTSLiquidityPool            &pool,
      string                       &error_message)
     {
      pool.Reset();

      error_message =
         "";

      if(side !=
            FTS_LIQUIDITY_BUY_SIDE &&
         side !=
            FTS_LIQUIDITY_SELL_SIDE)
        {
         error_message =
            "Strongest liquidity pool query side is invalid.";

         return(false);
        }

      int best_index =
         -1;

      double best_score =
         -1.0;

      const int count =
         ArraySize(
            m_persistent_pools);

      for(int i = 0;
          i < count;
          i++)
        {
         if(m_persistent_pools[i].side !=
            side)
            continue;

         if(!m_persistent_pools[i].IsTargetable())
            continue;

         if(m_persistent_pools[i].score <
            m_config.minimum_accepted_score)
            continue;

         if(m_persistent_pools[i].score >
            best_score)
           {
            best_score =
               m_persistent_pools[i].score;

            best_index =
               i;
           }
        }

      if(best_index < 0)
        {
         error_message =
            StringFormat(
               "No accepted targetable %s liquidity pool is available.",
               FTSLiquiditySideToString(
                  side));

         return(false);
        }

      pool =
         m_persistent_pools[
            best_index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return nearest targetable pool of requested side.               |
   //+------------------------------------------------------------------+
   bool GetNearestPool(
      const ENUM_FTS_LIQUIDITY_SIDE side,
      const double                  market_price,
      SFTSLiquidityPool            &pool,
      string                       &error_message)
     {
      pool.Reset();

      error_message =
         "";

      if(side !=
            FTS_LIQUIDITY_BUY_SIDE &&
         side !=
            FTS_LIQUIDITY_SELL_SIDE)
        {
         error_message =
            "Nearest liquidity pool query side is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0)
        {
         error_message =
            "Nearest liquidity pool query market price is invalid.";

         return(false);
        }

      int best_index =
         -1;

      double best_distance =
         0.0;

      const int count =
         ArraySize(
            m_persistent_pools);

      for(int i = 0;
          i < count;
          i++)
        {
         if(m_persistent_pools[i].side !=
            side)
            continue;

         if(!m_persistent_pools[i].IsTargetable())
            continue;

         const double distance =
            MathAbs(
               m_persistent_pools[i].level-
               market_price);

         if(best_index < 0 ||
            distance <
               best_distance)
           {
            best_index =
               i;

            best_distance =
               distance;
           }
        }

      if(best_index < 0)
        {
         error_message =
            StringFormat(
               "No targetable %s liquidity pool is available.",
               FTSLiquiditySideToString(
                  side));

         return(false);
        }

      pool =
         m_persistent_pools[
            best_index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all persistent pools.                                      |
   //+------------------------------------------------------------------+
   bool CopyPools(
      SFTSLiquidityPool &destination[],
      int                &copied_count,
      string             &error_message)
     {
      ArrayFree(
         destination);

      copied_count =
         0;

      error_message =
         "";

      const int count =
         ArraySize(
            m_persistent_pools);

      if(count <= 0)
        {
         error_message =
            "No persistent liquidity pools are available.";

         return(false);
        }

      if(ArrayResize(
            destination,
            count) !=
         count)
        {
         error_message =
            "Unable to allocate liquidity pool destination array.";

         return(false);
        }

      for(int i = 0;
          i < count;
          i++)
        {
         destination[i] =
            m_persistent_pools[i];
        }

      copied_count =
         count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all persistent liquidity events.                           |
   //+------------------------------------------------------------------+
   //| Return latest committed Liquidity event usable by Confirmation. |
   //+------------------------------------------------------------------+
   bool GetLatestConfirmationLiquidityEvent(
      SFTSCommittedLiquidityEvent &event,
      string                      &error_message) const
     {
      event.Reset();
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Liquidity Engine is not initialized.";
         return(false);
        }

      if(!m_running)
        {
         error_message=
            "Liquidity Engine is not running.";
         return(false);
        }

      int selected_index=-1;
      datetime selected_confirmation_time=0;
      ulong selected_event_id=0;

      const int committed_count=
         ArraySize(m_committed_liquidity_events);

      for(int index=0;
          index<committed_count;
          index++)
        {
         SFTSCommittedLiquidityEvent candidate=
            m_committed_liquidity_events[index];

         if(!candidate.valid ||
            !candidate.immutable ||
            candidate.commit_state!=FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED)
            continue;

         if(candidate.symbol!=m_symbol ||
            candidate.timeframe!=m_timeframe)
            continue;

         if(candidate.event_type!=FTS_LIQUIDITY_EVENT_SWEEP &&
            candidate.event_type!=FTS_LIQUIDITY_EVENT_GRAB &&
            candidate.event_type!=FTS_LIQUIDITY_EVENT_BREAKOUT)
            continue;

         if(candidate.invalidation ||
            candidate.confirmation_bar_time<=0 ||
            candidate.analysis_cycle_id==0 ||
            candidate.snapshot_generation==0 ||
            StringLen(candidate.fingerprint)==0)
            continue;

         string validation_error="";
         if(!candidate.Validate(validation_error))
            continue;

         const bool newer_time=
            candidate.confirmation_bar_time>
            selected_confirmation_time;

         const bool deterministic_tie_break=
            candidate.confirmation_bar_time==
               selected_confirmation_time &&
            candidate.liquidity_event_id>
               selected_event_id;

         if(selected_index<0 ||
            newer_time ||
            deterministic_tie_break)
           {
            selected_index=index;
            selected_confirmation_time=
               candidate.confirmation_bar_time;
            selected_event_id=
               candidate.liquidity_event_id;
           }
        }

      if(selected_index<0)
        {
         error_message=
            "No published committed Liquidity event is eligible for Confirmation.";
         return(false);
        }

      event=
         m_committed_liquidity_events[selected_index];

      string validation_error="";
      if(!event.Validate(validation_error))
        {
         error_message=
            "Selected committed Liquidity event is invalid: "+
            validation_error;
         event.Reset();
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all immutable committed Liquidity events.                 |
   //|                                                                |
   //| This is a read-only copy API. It exposes only authoritative    |
   //| COMMITTED or PUBLISHED events and never exposes pending state. |
   //+------------------------------------------------------------------+
   bool CopyCommittedLiquidityEvents(
      SFTSCommittedLiquidityEvent &destination[],
      int                         &copied_count,
      string                      &error_message) const
     {
      ArrayFree(destination);
      copied_count=0;
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Liquidity Engine is not initialized.";
         return(false);
        }

      const int source_count=
         ArraySize(m_committed_liquidity_events);

      int eligible_count=0;

      for(int index=0;
          index<source_count;
          index++)
        {
         const SFTSCommittedLiquidityEvent candidate=
            m_committed_liquidity_events[index];

         if(!candidate.valid ||
            !candidate.immutable)
            continue;

         if(candidate.commit_state!=
               FTS_LIQUIDITY_COMMIT_STATE_COMMITTED &&
            candidate.commit_state!=
               FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED)
            continue;

         if(candidate.symbol!=m_symbol ||
            candidate.timeframe!=m_timeframe)
            continue;

         if(candidate.event_type!=FTS_LIQUIDITY_EVENT_SWEEP &&
            candidate.event_type!=FTS_LIQUIDITY_EVENT_GRAB &&
            candidate.event_type!=FTS_LIQUIDITY_EVENT_BREAKOUT)
            continue;

         if(candidate.invalidation)
            continue;

         string validation_error="";
         if(!candidate.Validate(validation_error))
           {
            error_message=
               StringFormat(
                  "Committed Liquidity event at index %d is invalid: %s",
                  index,
                  validation_error);
            ArrayFree(destination);
            copied_count=0;
            return(false);
           }

         eligible_count++;
        }

      if(eligible_count<=0)
         return(true);

      if(ArrayResize(destination,eligible_count)!=eligible_count)
        {
         error_message=
            StringFormat(
               "Unable to allocate destination storage for %d committed Liquidity events.",
               eligible_count);
         ArrayFree(destination);
         copied_count=0;
         return(false);
        }

      int destination_index=0;

      for(int index=0;
          index<source_count;
          index++)
        {
         const SFTSCommittedLiquidityEvent candidate=
            m_committed_liquidity_events[index];

         if(!candidate.valid ||
            !candidate.immutable)
            continue;

         if(candidate.commit_state!=
               FTS_LIQUIDITY_COMMIT_STATE_COMMITTED &&
            candidate.commit_state!=
               FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED)
            continue;

         if(candidate.symbol!=m_symbol ||
            candidate.timeframe!=m_timeframe)
            continue;

         if(candidate.event_type!=FTS_LIQUIDITY_EVENT_SWEEP &&
            candidate.event_type!=FTS_LIQUIDITY_EVENT_GRAB &&
            candidate.event_type!=FTS_LIQUIDITY_EVENT_BREAKOUT)
            continue;

         if(candidate.invalidation)
            continue;

         destination[destination_index]=candidate;
         destination_index++;
        }

      copied_count=destination_index;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy immutable committed Liquidity events for one transaction. |
   //|                                                                |
   //| The cycle and generation filter prevents downstream engines    |
   //| from correlating an analytical event against stale provenance. |
   //+------------------------------------------------------------------+
   bool CopyCommittedLiquidityEventsForTransaction(
      const ulong                   analysis_cycle_id,
      const ulong                   snapshot_generation,
      SFTSCommittedLiquidityEvent  &destination[],
      int                          &copied_count,
      string                       &error_message) const
     {
      ArrayFree(destination);
      copied_count=0;
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Liquidity Engine is not initialized.";
         return(false);
        }

      if(analysis_cycle_id==0 ||
         snapshot_generation==0)
        {
         error_message=
            "Committed Liquidity transaction identity is invalid.";
         return(false);
        }

      const int source_count=
         ArraySize(m_committed_liquidity_events);

      int eligible_count=0;

      for(int index=0;
          index<source_count;
          index++)
        {
         const SFTSCommittedLiquidityEvent candidate=
            m_committed_liquidity_events[index];

         // Program 25 Discovery Item D11 (docs/institutional-roadmap/00-MASTER-ROADMAP.md): a real
         // liquidity sweep confirming an order block essentially never happens in the exact same
         // closed-bar cycle as the order block candidate itself -- it is normally committed several
         // bars earlier. An exact analysis_cycle_id/snapshot_generation match here required a
         // same-bar coincidence that almost never occurs, which made this query return zero results
         // on effectively every call under the default STRUCTURE_AND_LIQUIDITY confirmation mode,
         // structurally preventing the trading gate from ever opening. Relaxed to "committed at or
         // before this transaction's cycle" -- still excludes anything from a later cycle (impossible
         // in a real single-pass backtest/live run, but kept for defensiveness), while allowing the
         // genuinely historical committed events this query exists to find. Every other filter below
         // (valid, immutable, commit_state, symbol/timeframe, event_type, invalidation) is unchanged.
         if(candidate.analysis_cycle_id==0 ||
            candidate.snapshot_generation==0 ||
            candidate.analysis_cycle_id>analysis_cycle_id ||
            candidate.snapshot_generation>snapshot_generation)
            continue;

         if(!candidate.valid ||
            !candidate.immutable)
            continue;

         if(candidate.commit_state!=
               FTS_LIQUIDITY_COMMIT_STATE_COMMITTED &&
            candidate.commit_state!=
               FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED)
            continue;

         if(candidate.symbol!=m_symbol ||
            candidate.timeframe!=m_timeframe)
            continue;

         if(candidate.event_type!=FTS_LIQUIDITY_EVENT_SWEEP &&
            candidate.event_type!=FTS_LIQUIDITY_EVENT_GRAB &&
            candidate.event_type!=FTS_LIQUIDITY_EVENT_BREAKOUT)
            continue;

         if(candidate.invalidation)
            continue;

         string validation_error="";
         if(!candidate.Validate(validation_error))
           {
            error_message=
               StringFormat(
                  "Committed Liquidity transaction event at index %d is invalid: %s",
                  index,
                  validation_error);
            ArrayFree(destination);
            copied_count=0;
            return(false);
           }

         eligible_count++;
        }

      if(eligible_count<=0)
         return(true);

      if(ArrayResize(destination,eligible_count)!=eligible_count)
        {
         error_message=
            StringFormat(
               "Unable to allocate destination storage for %d transaction-scoped Liquidity events.",
               eligible_count);
         ArrayFree(destination);
         copied_count=0;
         return(false);
        }

      int destination_index=0;

      for(int index=0;
          index<source_count;
          index++)
        {
         const SFTSCommittedLiquidityEvent candidate=
            m_committed_liquidity_events[index];

         // Program 25 Discovery Item D11 (docs/institutional-roadmap/00-MASTER-ROADMAP.md): a real
         // liquidity sweep confirming an order block essentially never happens in the exact same
         // closed-bar cycle as the order block candidate itself -- it is normally committed several
         // bars earlier. An exact analysis_cycle_id/snapshot_generation match here required a
         // same-bar coincidence that almost never occurs, which made this query return zero results
         // on effectively every call under the default STRUCTURE_AND_LIQUIDITY confirmation mode,
         // structurally preventing the trading gate from ever opening. Relaxed to "committed at or
         // before this transaction's cycle" -- still excludes anything from a later cycle (impossible
         // in a real single-pass backtest/live run, but kept for defensiveness), while allowing the
         // genuinely historical committed events this query exists to find. Every other filter below
         // (valid, immutable, commit_state, symbol/timeframe, event_type, invalidation) is unchanged.
         if(candidate.analysis_cycle_id==0 ||
            candidate.snapshot_generation==0 ||
            candidate.analysis_cycle_id>analysis_cycle_id ||
            candidate.snapshot_generation>snapshot_generation)
            continue;

         if(!candidate.valid ||
            !candidate.immutable)
            continue;

         if(candidate.commit_state!=
               FTS_LIQUIDITY_COMMIT_STATE_COMMITTED &&
            candidate.commit_state!=
               FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED)
            continue;

         if(candidate.symbol!=m_symbol ||
            candidate.timeframe!=m_timeframe)
            continue;

         if(candidate.event_type!=FTS_LIQUIDITY_EVENT_SWEEP &&
            candidate.event_type!=FTS_LIQUIDITY_EVENT_GRAB &&
            candidate.event_type!=FTS_LIQUIDITY_EVENT_BREAKOUT)
            continue;

         if(candidate.invalidation)
            continue;

         destination[destination_index]=candidate;
         destination_index++;
        }

      copied_count=destination_index;
      return(true);
     }

   //+------------------------------------------------------------------+
   bool CopyEvents(
      SFTSLiquiditySweep &destination[],
      int                 &copied_count,
      string              &error_message)
     {
      ArrayFree(
         destination);

      copied_count =
         0;

      error_message =
         "";

      const int count =
         ArraySize(
            m_persistent_events);

      if(count <= 0)
        {
         error_message =
            "No persistent liquidity events are available.";

         return(false);
        }

      if(ArrayResize(
            destination,
            count) !=
         count)
        {
         error_message =
            "Unable to allocate liquidity event destination array.";

         return(false);
        }

      for(int i = 0;
          i < count;
          i++)
        {
         destination[i] =
            m_persistent_events[i];
        }

      copied_count =
         count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return module health.                                           |
   //+------------------------------------------------------------------+
   virtual ENUM_FTS_MODULE_HEALTH HealthCheck(
      string &health_message)
     {
      health_message =
         "";

      UpdateSnapshot();

      if(!m_initialized)
        {
         health_message =
            "Liquidity Engine is not initialized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_snapshot.valid)
        {
         health_message =
            "Liquidity Engine internal state is invalid.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_state ==
         FTS_LIQUIDITY_ENGINE_FAILED)
        {
         health_message =
            StringFormat(
               "Liquidity Engine failed: %s",
               m_last_error);

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_running)
        {
         health_message =
            "Liquidity Engine is stopped.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(m_snapshot.active_pool_count <= 0)
        {
         health_message =
            "Liquidity Engine has no active targetable pools.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      health_message =
         "Liquidity Engine is healthy.";

      return(
         FTS_MODULE_HEALTH_HEALTHY);
     }

   //+------------------------------------------------------------------+
   //| Return public snapshot.                                         |
   //+------------------------------------------------------------------+
   SFTSLiquidityEngineSnapshot Snapshot()
     {
      UpdateSnapshot();

      return(m_snapshot);
     }

   //+------------------------------------------------------------------+
   //| Return cumulative statistics.                                   |
   //+------------------------------------------------------------------+
   SFTSLiquidityStatistics Statistics()
     {
      return(m_statistics);
     }

   //+------------------------------------------------------------------+
   //| Return current configuration.                                   |
   //+------------------------------------------------------------------+
   SFTSLiquidityEngineConfig Configuration()
     {
      return(m_config);
     }

   //+------------------------------------------------------------------+
   //| Return persistent pool count.                                   |
   //+------------------------------------------------------------------+
   int PoolCount()
     {
      return(
         ArraySize(
            m_persistent_pools));
     }

   //+------------------------------------------------------------------+
   //| Return persistent event count.                                  |
   //+------------------------------------------------------------------+
   int EventCount()
     {
      return(
         ArraySize(
            m_persistent_events));
     }

   //+------------------------------------------------------------------+
   //| Return lifecycle state.                                         |
   //+------------------------------------------------------------------+
   ENUM_FTS_LIQUIDITY_ENGINE_STATE State()
     {
      return(m_state);
     }

   //+------------------------------------------------------------------+
   //| Return refresh cycle.                                           |
   //+------------------------------------------------------------------+
   ulong RefreshCycle()
     {
      return(m_refresh_cycle);
     }

   //+------------------------------------------------------------------+
   //| Return initialized state.                                       |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return running state.                                           |
   //+------------------------------------------------------------------+
   bool IsRunning()
     {
      return(m_running);
     }

   //+------------------------------------------------------------------+
   //| Return internal validity.                                       |
   //+------------------------------------------------------------------+
   bool IsValid()
     {
      UpdateSnapshot();

      return(m_snapshot.valid);
     }

   //+------------------------------------------------------------------+
   //| Return concise engine status text.                              |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      UpdateSnapshot();

      return(
         StringFormat(
            "state=%s symbol=%s timeframe=%s pools=%d active=%d "
            "buy_side=%d sell_side=%d internal=%d external=%d "
            "swept=%d consumed=%d invalidated=%d expired=%d "
            "sweeps=%d grabs=%d strongest_buy=%.2f "
            "strongest_sell=%.2f nearest_buy=%.10f "
            "nearest_sell=%.10f refresh_cycle=%I64u "
            "initialized=%s running=%s operational=%s valid=%s "
            "last_error=%s",
            FTSLiquidityEngineStateToString(
               m_state),
            m_symbol,
            EnumToString(
               m_timeframe),
            m_snapshot.total_pool_count,
            m_snapshot.active_pool_count,
            m_snapshot.buy_side_pool_count,
            m_snapshot.sell_side_pool_count,
            m_snapshot.internal_pool_count,
            m_snapshot.external_pool_count,
            m_snapshot.swept_pool_count,
            m_snapshot.consumed_pool_count,
            m_snapshot.invalidated_pool_count,
            m_snapshot.expired_pool_count,
            m_snapshot.confirmed_sweep_count,
            m_snapshot.confirmed_grab_count,
            m_snapshot.strongest_buy_side_score,
            m_snapshot.strongest_sell_side_score,
            m_snapshot.nearest_buy_side_level,
            m_snapshot.nearest_sell_side_level,
            m_refresh_cycle,
            m_initialized ?
               "true" :
               "false",
            m_running ?
               "true" :
               "false",
            m_snapshot.operational ?
               "true" :
               "false",
            m_snapshot.valid ?
               "true" :
               "false",
            m_last_error));
     }

   bool BindClosedBarCycle(
      const ulong analysis_cycle_id,
      const ulong snapshot_generation,
      const datetime closed_bar_time,
      string &error_message)
     {
      error_message="";

      if(analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         closed_bar_time<=0)
        {
         error_message=
            "Liquidity closed-bar cycle identity is invalid.";
         return(false);
        }

      if(ArraySize(m_pending_liquidity_events)>0 &&
         (m_bound_analysis_cycle_id!=analysis_cycle_id ||
          m_bound_snapshot_generation!=snapshot_generation))
        {
         error_message=
            "Uncommitted Liquidity events exist for another cycle.";
         return(false);
        }

      m_bound_analysis_cycle_id=analysis_cycle_id;
      m_bound_snapshot_generation=snapshot_generation;
      m_bound_closed_bar_time=closed_bar_time;
      return(true);
     }

   int PendingLiquidityEventCount() const
     {
      return(ArraySize(m_pending_liquidity_events));
     }

   bool GetPendingLiquidityEvent(
      const int index,
      SFTSCommittedLiquidityEvent &event,
      string &error_message) const
     {
      event.Reset();
      error_message="";

      if(index<0 ||
         index>=ArraySize(m_pending_liquidity_events))
        {
         error_message=
            "Pending Liquidity-event index is invalid.";
         return(false);
        }

      event=m_pending_liquidity_events[index];
      return(true);
     }

   bool GetPendingLiquiditySnapshot(
      SFTSCommittedLiquiditySnapshot &snapshot,
      string &error_message) const
     {
      snapshot.Reset();
      error_message="";

      if(m_bound_analysis_cycle_id==0 ||
         m_bound_snapshot_generation==0 ||
         m_bound_closed_bar_time<=0)
        {
         error_message=
            "Liquidity Engine has no bound closed-bar cycle.";
         return(false);
        }

      snapshot.analysis_cycle_id=m_bound_analysis_cycle_id;
      snapshot.snapshot_generation=m_bound_snapshot_generation;
      snapshot.symbol=m_symbol;
      snapshot.timeframe=m_timeframe;
      snapshot.closed_bar_time=m_bound_closed_bar_time;

      for(int index=0;
          index<ArraySize(m_persistent_pools);
          index++)
        {
         SFTSLiquidityPool pool=m_persistent_pools[index];

         if(pool.IsTargetable())
            snapshot.active_pool_count++;

         if(pool.source_type==FTS_LIQUIDITY_SOURCE_EQUAL_HIGH &&
            !pool.invalidated && !pool.expired)
            snapshot.equal_high_count++;

         if(pool.source_type==FTS_LIQUIDITY_SOURCE_EQUAL_LOW &&
            !pool.invalidated && !pool.expired)
            snapshot.equal_low_count++;
        }

      snapshot.committed_event_count=
         ArraySize(m_pending_liquidity_events);

      for(int index=0;
          index<ArraySize(m_pending_liquidity_events);
          index++)
        {
         if(m_pending_liquidity_events[index].invalidation)
            snapshot.invalidation_event_count++;

         snapshot.latest_event_id=
            m_pending_liquidity_events[index].liquidity_event_id;
         snapshot.latest_event_fingerprint=
            m_pending_liquidity_events[index].fingerprint;
        }

      snapshot.committed=false;
      snapshot.immutable=true;
      snapshot.valid=true;
      snapshot.message=
         "Liquidity snapshot is pending closed-bar commit.";

      string validation_error="";
      if(!snapshot.Validate(validation_error))
        {
         error_message=validation_error;
         snapshot.Reset();
         return(false);
        }

      return(true);
     }

   bool CommitPendingLiquidityEvents(
      const ulong analysis_cycle_id,
      const ulong snapshot_generation,
      const datetime commit_time,
      SFTSCommittedLiquiditySnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();
      error_message="";

      if(analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         commit_time<=0 ||
         analysis_cycle_id!=m_bound_analysis_cycle_id ||
         snapshot_generation!=m_bound_snapshot_generation)
        {
         error_message=
            "Liquidity commit does not match the bound cycle.";
         return(false);
        }

      if(!GetPendingLiquiditySnapshot(
            snapshot,
            error_message))
         return(false);

      for(int index=0;
          index<ArraySize(m_pending_liquidity_events);
          index++)
        {
         SFTSCommittedLiquidityEvent committed=
            m_pending_liquidity_events[index];

         if(committed.analysis_cycle_id!=analysis_cycle_id ||
            committed.snapshot_generation!=snapshot_generation)
           {
            error_message=
               "Pending Liquidity event contains mixed-cycle data.";
            return(false);
           }

         bool duplicate=false;

         for(int committed_index=0;
             committed_index<ArraySize(m_committed_liquidity_events);
             committed_index++)
           {
            if(m_committed_liquidity_events[committed_index].fingerprint==
               committed.fingerprint)
              {
               duplicate=true;
               break;
              }
           }

         if(duplicate)
            continue;

         committed.commit_time=commit_time;
         committed.commit_state=
            FTS_LIQUIDITY_COMMIT_STATE_COMMITTED;
         committed.message=
            "Liquidity event committed by closed-bar runtime.";

         string validation_error="";
         if(!committed.Validate(validation_error))
           {
            error_message=validation_error;
            return(false);
           }

         const int new_size=
            ArraySize(m_committed_liquidity_events)+1;

         if(ArrayResize(
               m_committed_liquidity_events,
               new_size)!=new_size)
           {
            error_message=
               "Unable to allocate committed Liquidity-event storage.";
            return(false);
           }

         m_committed_liquidity_events[new_size-1]=committed;

         const bool invalidation=
            committed.invalidation ||
            committed.event_type==FTS_LIQUIDITY_EVENT_INVALIDATION ||
            committed.event_type==FTS_LIQUIDITY_EVENT_CONSUMPTION;

         if(m_config.publish_events && m_event_bus!=NULL)
           {
            SFTSEvent bus_event;
            bus_event.Reset();
            bus_event.type=
               invalidation ?
               FTS_EVENT_LIQUIDITY_INVALIDATED :
               FTS_EVENT_LIQUIDITY_COMMITTED;
            bus_event.priority=FTS_EVENT_PRIORITY_NORMAL;
            bus_event.dispatch_mode=FTS_EVENT_DISPATCH_SYNCHRONOUS;
            bus_event.source="LiquidityEngine";
            bus_event.symbol=committed.symbol;
            bus_event.timeframe=committed.timeframe;
            bus_event.integer_value_1=(long)committed.event_type;
            bus_event.integer_value_2=(long)committed.liquidity_pool_id;
            bus_event.double_value_1=committed.level;
            bus_event.double_value_2=committed.zone_high;
            bus_event.datetime_value_1=
               committed.confirmation_bar_time;
            bus_event.text_value_1=committed.fingerprint;
            bus_event.text_value_2=committed.message;

            bool duplicate_suppressed=false;
            string publish_error="";

            if(!m_event_bus.PublishCommittedLiquidityEvent(
                  committed.fingerprint,
                  invalidation,
                  bus_event,
                  duplicate_suppressed,
                  publish_error))
              {
               error_message=
                  "Committed Liquidity event publication failed: "+
                  publish_error;
               return(false);
              }
           }

         m_committed_liquidity_events[new_size-1].commit_state=
            FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED;

         if(invalidation)
            m_statistics.published_invalidation_events++;
         else if(committed.event_type==FTS_LIQUIDITY_EVENT_TOUCH)
            m_statistics.published_pool_events++;
         else
            m_statistics.published_sweep_events++;
        }

      snapshot.commit_time=commit_time;
      snapshot.committed=true;
      snapshot.message=
         "Liquidity snapshot committed by closed-bar runtime.";

      string snapshot_error="";
      if(!snapshot.Validate(snapshot_error))
        {
         error_message=snapshot_error;
         return(false);
        }

      m_committed_liquidity_snapshot=snapshot;
      ArrayResize(m_pending_liquidity_events,0);
      return(true);
     }

   void RejectPendingLiquidityEvents(
      const ulong analysis_cycle_id)
     {
      if(analysis_cycle_id==0 ||
         analysis_cycle_id!=m_bound_analysis_cycle_id)
         return;

      ArrayResize(m_pending_liquidity_events,0);
     }

   bool GetCommittedLiquiditySnapshot(
      SFTSCommittedLiquiditySnapshot &snapshot) const
     {
      snapshot.Reset();

      if(!m_committed_liquidity_snapshot.valid ||
         !m_committed_liquidity_snapshot.committed)
         return(false);

      snapshot=m_committed_liquidity_snapshot;
      return(true);
     }
  };
  
  //+------------------------------------------------------------------+
//| Persistent liquidity-pool history result.                        |
//+------------------------------------------------------------------+
struct SFTSLiquidityPoolHistory
  {
   SFTSLiquidityPool pools[];

   int               copied_count;
   int               active_count;
   int               buy_side_count;
   int               sell_side_count;

   datetime          first_creation_time;
   datetime          last_creation_time;

   bool              valid;

   string            error_message;

   //+------------------------------------------------------------------+
   //| Reset history.                                                   |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         pools);

      copied_count =
         0;

      active_count =
         0;

      buy_side_count =
         0;

      sell_side_count =
         0;

      first_creation_time =
         0;

      last_creation_time =
         0;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one pool exists.                                 |
   //+------------------------------------------------------------------+
   bool HasPool(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < copied_count &&
         index < ArraySize(
            pools));
     }
  };

//+------------------------------------------------------------------+
//| Persistent liquidity-event history result.                       |
//+------------------------------------------------------------------+
struct SFTSLiquidityEventHistory
  {
   SFTSLiquiditySweep events[];

   int                copied_count;
   int                sweep_count;
   int                grab_count;
   int                breakout_count;
   int                consumption_count;
   int                invalidation_count;

   datetime           first_event_time;
   datetime           last_event_time;

   bool               valid;

   string             error_message;

   //+------------------------------------------------------------------+
   //| Reset history.                                                   |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         events);

      copied_count =
         0;

      sweep_count =
         0;

      grab_count =
         0;

      breakout_count =
         0;

      consumption_count =
         0;

      invalidation_count =
         0;

      first_event_time =
         0;

      last_event_time =
         0;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one event exists.                                |
   //+------------------------------------------------------------------+
   bool HasEvent(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < copied_count &&
         index < ArraySize(
            events));
     }
  };

//+------------------------------------------------------------------+
//| Current Liquidity Engine state for downstream modules.           |
//+------------------------------------------------------------------+
struct SFTSLiquidityStateResult
  {
   string                       symbol;
   ENUM_TIMEFRAMES              timeframe;

   SFTSLiquidityPool            strongest_buy_side_pool;
   SFTSLiquidityPool            strongest_sell_side_pool;

   SFTSLiquidityPool            nearest_buy_side_pool;
   SFTSLiquidityPool            nearest_sell_side_pool;

   SFTSLiquiditySweep           latest_event;

   bool                         has_strongest_buy_side;
   bool                         has_strongest_sell_side;
   bool                         has_nearest_buy_side;
   bool                         has_nearest_sell_side;
   bool                         has_latest_event;

   bool                         has_confirmed_sweep;
   bool                         has_confirmed_grab;

   bool                         operational;
   bool                         valid;

   string                       error_message;

   //+------------------------------------------------------------------+
   //| Reset state.                                                     |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      strongest_buy_side_pool.Reset();
      strongest_sell_side_pool.Reset();

      nearest_buy_side_pool.Reset();
      nearest_sell_side_pool.Reset();

      latest_event.Reset();

      has_strongest_buy_side =
         false;

      has_strongest_sell_side =
         false;

      has_nearest_buy_side =
         false;

      has_nearest_sell_side =
         false;

      has_latest_event =
         false;

      has_confirmed_sweep =
         false;

      has_confirmed_grab =
         false;

      operational =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete Liquidity Engine diagnostic report.                     |
//+------------------------------------------------------------------+
struct SFTSLiquidityDiagnosticReport
  {
   SFTSLiquidityEngineSnapshot snapshot;
   SFTSLiquidityStatistics     statistics;
   SFTSLiquidityEngineConfig   configuration;

   ENUM_FTS_MODULE_HEALTH      module_health;

   string                      health_message;
   string                      summary_text;

   bool                        snapshot_consistent;
   bool                        statistics_consistent;
   bool                        pool_history_consistent;
   bool                        event_history_consistent;

   bool                        operational;
   bool                        valid;

   string                      error_message;

   //+------------------------------------------------------------------+
   //| Reset report.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      snapshot.Reset();
      statistics.Reset();
      configuration.SetDefaults();

      module_health =
         FTS_MODULE_HEALTH_UNHEALTHY;

      health_message =
         "";

      summary_text =
         "";

      snapshot_consistent =
         false;

      statistics_consistent =
         false;

      pool_history_consistent =
         false;

      event_history_consistent =
         false;

      operational =
         false;

      valid =
         false;

      error_message =
         "";
     }


  };

//+------------------------------------------------------------------+
//| Validate Liquidity Engine configuration.                         |
//+------------------------------------------------------------------+
bool FTSValidateLiquidityEngineConfiguration(
   SFTSLiquidityEngineConfig &configuration,
   string                    &error_message)
  {
   error_message =
      "";

   return(
      configuration.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate cumulative Liquidity Engine statistics.                 |
//+------------------------------------------------------------------+
bool FTSValidateLiquidityStatistics(
   SFTSLiquidityStatistics &statistics,
   string                  &error_message)
  {
   error_message =
      "";

   if(statistics.successful_scans+
      statistics.failed_scans >
      statistics.scan_attempts)
     {
      error_message =
         StringFormat(
            "Liquidity scan accounting is inconsistent: attempts=%I64u successful=%I64u failed=%I64u.",
            statistics.scan_attempts,
            statistics.successful_scans,
            statistics.failed_scans);

      return(false);
     }

   if(statistics.buy_side_pools+
      statistics.sell_side_pools !=
      statistics.pools_detected)
     {
      error_message =
         StringFormat(
            "Liquidity side accounting is inconsistent: pools=%I64u buy=%I64u sell=%I64u.",
            statistics.pools_detected,
            statistics.buy_side_pools,
            statistics.sell_side_pools);

      return(false);
     }

   if(statistics.internal_pools+
      statistics.external_pools !=
      statistics.pools_detected)
     {
      error_message =
         StringFormat(
            "Liquidity scope accounting is inconsistent: pools=%I64u internal=%I64u external=%I64u.",
            statistics.pools_detected,
            statistics.internal_pools,
            statistics.external_pools);

      return(false);
     }

   const ulong source_total =
      statistics.swing_high_pools+
      statistics.swing_low_pools+
      statistics.equal_high_pools+
      statistics.equal_low_pools;

   if(source_total !=
      statistics.pools_detected)
     {
      error_message =
         StringFormat(
            "Liquidity source accounting is inconsistent: pools=%I64u sources=%I64u.",
            statistics.pools_detected,
            source_total);

      return(false);
     }

   if(statistics.confirmed_grabs >
      statistics.confirmed_sweeps)
     {
      error_message =
         "Confirmed liquidity grabs exceed confirmed sweeps.";

      return(false);
     }

   if(statistics.successful_scores >
      statistics.scoring_attempts)
     {
      error_message =
         "Successful liquidity scores exceed scoring attempts.";

      return(false);
     }

   if(statistics.rejected_low_score_pools >
      statistics.successful_scores)
     {
      error_message =
         "Rejected low-score pools exceed successful scores.";

      return(false);
     }

   if(statistics.published_pool_events+
      statistics.published_sweep_events+
      statistics.published_invalidation_events+
      statistics.publication_failures <
      statistics.publication_failures)
     {
      error_message =
         "Liquidity publication accounting overflow was detected.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate public Liquidity Engine snapshot.                       |
//+------------------------------------------------------------------+
bool FTSValidateLiquidityEngineSnapshot(
   SFTSLiquidityEngineSnapshot &snapshot,
   string                      &error_message)
  {
   error_message =
      "";

   if(snapshot.total_pool_count < 0 ||
      snapshot.active_pool_count < 0 ||
      snapshot.buy_side_pool_count < 0 ||
      snapshot.sell_side_pool_count < 0 ||
      snapshot.internal_pool_count < 0 ||
      snapshot.external_pool_count < 0 ||
      snapshot.swept_pool_count < 0 ||
      snapshot.consumed_pool_count < 0 ||
      snapshot.invalidated_pool_count < 0 ||
      snapshot.expired_pool_count < 0 ||
      snapshot.confirmed_sweep_count < 0 ||
      snapshot.confirmed_grab_count < 0)
     {
      error_message =
         "Liquidity snapshot contains a negative counter.";

      return(false);
     }

   if(snapshot.total_pool_count >
      FTS_MAX_LIQUIDITY_POOLS)
     {
      error_message =
         "Liquidity snapshot exceeds persistent pool capacity.";

      return(false);
     }

   if(snapshot.buy_side_pool_count+
      snapshot.sell_side_pool_count !=
      snapshot.total_pool_count)
     {
      error_message =
         "Liquidity snapshot side counts do not equal total pools.";

      return(false);
     }

   if(snapshot.internal_pool_count+
      snapshot.external_pool_count !=
      snapshot.total_pool_count)
     {
      error_message =
         "Liquidity snapshot scope counts do not equal total pools.";

      return(false);
     }

   if(snapshot.active_pool_count >
      snapshot.total_pool_count)
     {
      error_message =
         "Liquidity snapshot active count exceeds total pools.";

      return(false);
     }

   if(snapshot.confirmed_grab_count >
      snapshot.confirmed_sweep_count)
     {
      error_message =
         "Liquidity snapshot grabs exceed confirmed sweeps.";

      return(false);
     }

   if(!MathIsValidNumber(
         snapshot.strongest_buy_side_score) ||
      !MathIsValidNumber(
         snapshot.strongest_sell_side_score))
     {
      error_message =
         "Liquidity snapshot contains a non-finite score.";

      return(false);
     }

   if(snapshot.strongest_buy_side_score <
         FTS_LIQUIDITY_SCORE_MIN ||
      snapshot.strongest_buy_side_score >
         FTS_LIQUIDITY_SCORE_MAX ||
      snapshot.strongest_sell_side_score <
         FTS_LIQUIDITY_SCORE_MIN ||
      snapshot.strongest_sell_side_score >
         FTS_LIQUIDITY_SCORE_MAX)
     {
      error_message =
         "Liquidity snapshot contains a score outside the accepted range.";

      return(false);
     }

   if(snapshot.nearest_buy_side_level < 0.0 ||
      snapshot.nearest_sell_side_level < 0.0)
     {
      error_message =
         "Liquidity snapshot contains a negative nearest level.";

      return(false);
     }

   if(snapshot.configured)
     {
      if(StringLen(
            snapshot.symbol) == 0)
        {
         error_message =
            "Configured Liquidity Engine snapshot has an empty symbol.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            snapshot.timeframe))
        {
         error_message =
            "Configured Liquidity Engine snapshot has an invalid timeframe.";

         return(false);
        }
     }

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running Liquidity Engine snapshot is not initialized.";

      return(false);
     }

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.running ||
       !snapshot.valid))
     {
      error_message =
         "Operational Liquidity Engine snapshot must be initialized, running, and valid.";

      return(false);
     }

   if(snapshot.operational &&
      snapshot.active_pool_count <= 0)
     {
      error_message =
         "Operational Liquidity Engine snapshot has no active pools.";

      return(false);
     }

   if(snapshot.has_active_buy_side_liquidity &&
      snapshot.buy_side_pool_count <= 0)
     {
      error_message =
         "Snapshot reports active buy-side liquidity without buy-side pools.";

      return(false);
     }

   if(snapshot.has_active_sell_side_liquidity &&
      snapshot.sell_side_pool_count <= 0)
     {
      error_message =
         "Snapshot reports active sell-side liquidity without sell-side pools.";

      return(false);
     }

   if(!snapshot.has_active_buy_side_liquidity &&
      snapshot.strongest_buy_side_score > 0.0)
     {
      error_message =
         "Snapshot has a buy-side score without active buy-side liquidity.";

      return(false);
     }

   if(!snapshot.has_active_sell_side_liquidity &&
      snapshot.strongest_sell_side_score > 0.0)
     {
      error_message =
         "Snapshot has a sell-side score without active sell-side liquidity.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate persistent liquidity-pool history.                      |
//+------------------------------------------------------------------+
bool FTSValidateLiquidityPoolHistory(
   SFTSLiquidityPool &pools[],
   const int          pool_count,
   string            &error_message)
  {
   error_message =
      "";

   if(pool_count < 0 ||
      pool_count >
         ArraySize(
            pools))
     {
      error_message =
         "Liquidity pool history count is invalid.";

      return(false);
     }

   if(pool_count >
      FTS_MAX_LIQUIDITY_POOLS)
     {
      error_message =
         "Liquidity pool history exceeds persistent capacity.";

      return(false);
     }

   datetime previous_creation_time =
      0;

   for(int i = 0;
       i < pool_count;
       i++)
     {
      string pool_error =
         "";

      if(!FTSValidateLiquidityPool(
            pools[i],
            pool_error))
        {
         error_message =
            StringFormat(
               "Persistent liquidity pool %d is invalid: %s",
               i,
               pool_error);

         return(false);
        }

      if(i > 0 &&
         pools[i].creation_time <
            previous_creation_time)
        {
         error_message =
            StringFormat(
               "Persistent liquidity pools are not chronological at indexes %d and %d.",
               i-1,
               i);

         return(false);
        }

      for(int previous = 0;
          previous < i;
          previous++)
        {
         if(pools[previous].pool_id ==
            pools[i].pool_id)
           {
            error_message =
               StringFormat(
                  "Persistent liquidity history contains duplicate pool ID %I64u.",
                  pools[i].pool_id);

            return(false);
           }
        }

      previous_creation_time =
         pools[i].creation_time;
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate persistent liquidity-event history.                    |
//+------------------------------------------------------------------+
bool FTSValidateLiquidityEventHistory(
   SFTSLiquiditySweep &events[],
   const int           event_count,
   string             &error_message)
  {
   error_message =
      "";

   if(event_count < 0 ||
      event_count >
         ArraySize(
            events))
     {
      error_message =
         "Liquidity event history count is invalid.";

      return(false);
     }

   if(event_count >
      FTS_MAX_LIQUIDITY_SWEEPS)
     {
      error_message =
         "Liquidity event history exceeds persistent capacity.";

      return(false);
     }

   datetime previous_event_time =
      0;

   for(int i = 0;
       i < event_count;
       i++)
     {
      string event_error =
         "";

      if(!FTSValidateLiquiditySweep(
            events[i],
            event_error))
        {
         error_message =
            StringFormat(
               "Persistent liquidity event %d is invalid: %s",
               i,
               event_error);

         return(false);
        }

      if(i > 0 &&
         events[i].event_time <
            previous_event_time)
        {
         error_message =
            StringFormat(
               "Persistent liquidity events are not chronological at indexes %d and %d.",
               i-1,
               i);

         return(false);
        }

      for(int previous = 0;
          previous < i;
          previous++)
        {
         if(events[previous].event_id ==
            events[i].event_id)
           {
            error_message =
               StringFormat(
                  "Persistent liquidity history contains duplicate event ID %I64u.",
                  events[i].event_id);

            return(false);
           }

         if(events[previous].pool_id ==
               events[i].pool_id &&
            events[previous].event_time ==
               events[i].event_time &&
            events[previous].event_type ==
               events[i].event_type)
           {
            error_message =
               StringFormat(
                  "Persistent liquidity history contains duplicate pool event at indexes %d and %d.",
                  previous,
                  i);

            return(false);
           }
        }

      previous_event_time =
         events[i].event_time;
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return whether event is a confirmed sweep or grab.               |
//+------------------------------------------------------------------+
bool FTSIsConfirmedLiquidityRejectionEvent(
   SFTSLiquiditySweep &event)
  {
   return(
      event.valid &&
      event.confirmed &&
      (event.event_type ==
          FTS_LIQUIDITY_EVENT_SWEEP ||
       event.event_type ==
          FTS_LIQUIDITY_EVENT_GRAB));
  }

//+------------------------------------------------------------------+
//| Return whether event is a confirmed liquidity grab.              |
//+------------------------------------------------------------------+
bool FTSIsConfirmedLiquidityGrab(
   SFTSLiquiditySweep &event)
  {
   return(
      event.valid &&
      event.confirmed &&
      event.event_type ==
         FTS_LIQUIDITY_EVENT_GRAB);
  }

//+------------------------------------------------------------------+
//| Return whether event consumed liquidity.                         |
//+------------------------------------------------------------------+
bool FTSIsLiquidityConsumptionEvent(
   SFTSLiquiditySweep &event)
  {
   return(
      event.valid &&
      event.confirmed &&
      (event.event_type ==
          FTS_LIQUIDITY_EVENT_BREAKOUT ||
       event.event_type ==
          FTS_LIQUIDITY_EVENT_CONSUMPTION));
  }

//+------------------------------------------------------------------+
//| Non-owning downstream Liquidity Engine query facade.             |
//+------------------------------------------------------------------+
class CFTSLiquidityQueryFacade
  {
private:
   CFTSLiquidityEngine *m_engine;

   bool                 m_initialized;

   //+------------------------------------------------------------------+
   //| Validate facade and engine state.                               |
   //+------------------------------------------------------------------+
   bool ValidateState(
      const bool require_running,
      string    &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Liquidity Query facade is not initialized.";

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Liquidity Engine is not initialized.";

         return(false);
        }

      if(require_running &&
         !m_engine.IsRunning())
        {
         error_message =
            "Liquidity Engine is not running.";

         return(false);
        }

      if(!m_engine.IsValid())
        {
         error_message =
            "Liquidity Engine is invalid.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSLiquidityQueryFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize facade.                                              |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSLiquidityEngine *engine,
      string              &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Liquidity Query facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Liquidity Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Liquidity Engine must be initialized before its Query facade.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detach facade.                                                  |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return facade state.                                            |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(
         m_initialized &&
         m_engine != NULL);
     }

   //+------------------------------------------------------------------+
   //| Build current complete liquidity state.                         |
   //+------------------------------------------------------------------+
   bool GetState(
      SFTSLiquidityStateResult &result,
      string                   &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      const SFTSLiquidityEngineSnapshot snapshot =
         m_engine.Snapshot();

      result.symbol =
         snapshot.symbol;

      result.timeframe =
         snapshot.timeframe;

      result.operational =
         snapshot.operational;

      string query_error =
         "";

      result.has_strongest_buy_side =
         m_engine.GetStrongestPool(
            FTS_LIQUIDITY_BUY_SIDE,
            result.strongest_buy_side_pool,
            query_error);

      query_error =
         "";

      result.has_strongest_sell_side =
         m_engine.GetStrongestPool(
            FTS_LIQUIDITY_SELL_SIDE,
            result.strongest_sell_side_pool,
            query_error);

      double market_price =
         0.0;

      if(snapshot.nearest_buy_side_level > 0.0)
         market_price =
            snapshot.nearest_buy_side_level;

      if(snapshot.nearest_sell_side_level > 0.0)
        {
         if(market_price <= 0.0)
            market_price =
               snapshot.nearest_sell_side_level;
         else
            market_price =
               (market_price+
                snapshot.nearest_sell_side_level)/
               2.0;
        }

      if(market_price > 0.0)
        {
         query_error =
            "";

         result.has_nearest_buy_side =
            m_engine.GetNearestPool(
               FTS_LIQUIDITY_BUY_SIDE,
               market_price,
               result.nearest_buy_side_pool,
               query_error);

         query_error =
            "";

         result.has_nearest_sell_side =
            m_engine.GetNearestPool(
               FTS_LIQUIDITY_SELL_SIDE,
               market_price,
               result.nearest_sell_side_pool,
               query_error);
        }

      query_error =
         "";

      result.has_latest_event =
         m_engine.GetLatestEvent(
            result.latest_event,
            query_error);

      if(result.has_latest_event)
        {
         result.has_confirmed_sweep =
            FTSIsConfirmedLiquidityRejectionEvent(
               result.latest_event);

         result.has_confirmed_grab =
            FTSIsConfirmedLiquidityGrab(
               result.latest_event);
        }

      result.valid =
         snapshot.valid &&
         (result.has_strongest_buy_side ||
          result.has_strongest_sell_side);

      if(!result.valid)
        {
         error_message =
            StringFormat(
               "Incomplete liquidity state: strongest_buy=%s strongest_sell=%s latest_event=%s operational=%s.",
               result.has_strongest_buy_side ?
                  "true" :
                  "false",
               result.has_strongest_sell_side ?
                  "true" :
                  "false",
               result.has_latest_event ?
                  "true" :
                  "false",
               result.operational ?
                  "true" :
                  "false");

         result.error_message =
            error_message;

         return(false);
        }

      result.error_message =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return strongest accepted pool of requested side.               |
   //+------------------------------------------------------------------+
   bool GetStrongestPool(
      const ENUM_FTS_LIQUIDITY_SIDE side,
      SFTSLiquidityPool            &pool,
      string                       &error_message)
     {
      pool.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetStrongestPool(
            side,
            pool,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return nearest targetable pool of requested side.               |
   //+------------------------------------------------------------------+
   bool GetNearestPool(
      const ENUM_FTS_LIQUIDITY_SIDE side,
      const double                  market_price,
      SFTSLiquidityPool            &pool,
      string                       &error_message)
     {
      pool.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetNearestPool(
            side,
            market_price,
            pool,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest persistent liquidity event.                       |
   //+------------------------------------------------------------------+
   bool GetLatestEvent(
      SFTSLiquiditySweep &event,
      string             &error_message)
     {
      event.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetLatestEvent(
            event,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Require latest confirmed liquidity sweep or grab.               |
   //+------------------------------------------------------------------+
   bool GetLatestConfirmedRejection(
      SFTSLiquiditySweep &event,
      string             &error_message)
     {
      event.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      SFTSLiquiditySweep events[];

      int event_count =
         0;

      if(!m_engine.CopyEvents(
            events,
            event_count,
            error_message))
        {
         ArrayFree(
            events);

         return(false);
        }

      for(int i =
            event_count-1;
          i >= 0;
          i--)
        {
         if(!FTSIsConfirmedLiquidityRejectionEvent(
               events[i]))
            continue;

         event =
            events[i];

         ArrayFree(
            events);

         return(true);
        }

      ArrayFree(
         events);

      error_message =
         "No confirmed liquidity sweep or grab is available.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent pool history.                          |
   //+------------------------------------------------------------------+
   bool CopyPoolHistory(
      SFTSLiquidityPoolHistory &history,
      string                   &error_message)
     {
      history.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.CopyPools(
            history.pools,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateLiquidityPoolHistory(
            history.pools,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      for(int i = 0;
          i <
             history.copied_count;
          i++)
        {
         if(history.pools[i].IsTargetable())
            history.active_count++;

         if(history.pools[i].side ==
            FTS_LIQUIDITY_BUY_SIDE)
            history.buy_side_count++;
         else if(history.pools[i].side ==
                 FTS_LIQUIDITY_SELL_SIDE)
            history.sell_side_count++;
        }

      history.first_creation_time =
         history.pools[0].creation_time;

      history.last_creation_time =
         history.pools[
            history.copied_count-1].creation_time;

      history.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent event history.                         |
   //+------------------------------------------------------------------+
   bool CopyEventHistory(
      SFTSLiquidityEventHistory &history,
      string                    &error_message)
     {
      history.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.CopyEvents(
            history.events,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateLiquidityEventHistory(
            history.events,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      for(int i = 0;
          i <
             history.copied_count;
          i++)
        {
         switch(history.events[i].event_type)
           {
            case FTS_LIQUIDITY_EVENT_SWEEP:
               history.sweep_count++;
               break;

            case FTS_LIQUIDITY_EVENT_GRAB:
               history.grab_count++;
               break;

            case FTS_LIQUIDITY_EVENT_BREAKOUT:
               history.breakout_count++;
               break;

            case FTS_LIQUIDITY_EVENT_CONSUMPTION:
               history.consumption_count++;
               break;

            case FTS_LIQUIDITY_EVENT_INVALIDATION:
               history.invalidation_count++;
               break;

            default:
               break;
           }
        }

      history.first_event_time =
         history.events[0].event_time;

      history.last_event_time =
         history.events[
            history.copied_count-1].event_time;

      history.valid =
         true;

      return(true);
     }



  };

//+------------------------------------------------------------------+
//| Non-owning Liquidity Engine diagnostics facade.                  |
//+------------------------------------------------------------------+
class CFTSLiquidityDiagnosticsFacade
  {
private:
   CFTSLiquidityEngine *m_engine;

   bool                 m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSLiquidityDiagnosticsFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize diagnostics facade.                                  |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSLiquidityEngine *engine,
      string              &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Liquidity Diagnostics facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Liquidity Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Liquidity Engine must be initialized before diagnostics.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detach facade.                                                  |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(
         m_initialized &&
         m_engine != NULL);
     }

   //+------------------------------------------------------------------+
   //| Build complete diagnostic report.                               |
   //+------------------------------------------------------------------+
   bool BuildReport(
      SFTSLiquidityDiagnosticReport &report,
      string                        &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Liquidity Diagnostics facade is not initialized.";

         report.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Liquidity Engine is not initialized.";

         report.error_message =
            error_message;

         return(false);
        }

      report.snapshot =
         m_engine.Snapshot();

      report.statistics =
         m_engine.Statistics();

      report.configuration =
         m_engine.Configuration();

      report.module_health =
         m_engine.HealthCheck(
            report.health_message);

      report.summary_text =
         m_engine.SummaryText();

      string validation_error =
         "";

      report.snapshot_consistent =
         FTSValidateLiquidityEngineSnapshot(
            report.snapshot,
            validation_error);

      if(!report.snapshot_consistent)
        {
         error_message =
            validation_error;

         report.error_message =
            error_message;

         return(false);
        }

      validation_error =
         "";

      report.statistics_consistent =
         FTSValidateLiquidityStatistics(
            report.statistics,
            validation_error);

      if(!report.statistics_consistent)
        {
         error_message =
            validation_error;

         report.error_message =
            error_message;

         return(false);
        }

      if(report.snapshot.total_pool_count > 0)
        {
         SFTSLiquidityPool pools[];

         int pool_count =
            0;

         if(!m_engine.CopyPools(
               pools,
               pool_count,
               validation_error))
           {
            ArrayFree(
               pools);

            error_message =
               validation_error;

            report.error_message =
               error_message;

            return(false);
           }

         report.pool_history_consistent =
            FTSValidateLiquidityPoolHistory(
               pools,
               pool_count,
               validation_error);

         ArrayFree(
            pools);

         if(!report.pool_history_consistent)
           {
            error_message =
               validation_error;

            report.error_message =
               error_message;

            return(false);
           }
        }
      else
        {
         report.pool_history_consistent =
            true;
        }

      if(m_engine.EventCount() > 0)
        {
         SFTSLiquiditySweep events[];

         int event_count =
            0;

         if(!m_engine.CopyEvents(
               events,
               event_count,
               validation_error))
           {
            ArrayFree(
               events);

            error_message =
               validation_error;

            report.error_message =
               error_message;

            return(false);
           }

         report.event_history_consistent =
            FTSValidateLiquidityEventHistory(
               events,
               event_count,
               validation_error);

         ArrayFree(
            events);

         if(!report.event_history_consistent)
           {
            error_message =
               validation_error;

            report.error_message =
               error_message;

            return(false);
           }
        }
      else
        {
         report.event_history_consistent =
            true;
        }

      report.operational =
         report.snapshot.operational &&
         report.module_health ==
            FTS_MODULE_HEALTH_HEALTHY;

      report.valid =
         report.snapshot.valid &&
         report.snapshot_consistent &&
         report.statistics_consistent &&
         report.pool_history_consistent &&
         report.event_history_consistent &&
         StringLen(
            report.summary_text) > 0;

      if(!report.valid)
        {
         error_message =
            StringFormat(
               "Liquidity diagnostic report is invalid: snapshot=%s statistics=%s pools=%s events=%s snapshot_valid=%s health=%d.",
               report.snapshot_consistent ?
                  "true" :
                  "false",
               report.statistics_consistent ?
                  "true" :
                  "false",
               report.pool_history_consistent ?
                  "true" :
                  "false",
               report.event_history_consistent ?
                  "true" :
                  "false",
               report.snapshot.valid ?
                  "true" :
                  "false",
               (int)report.module_health);

         report.error_message =
            error_message;

         return(false);
        }

      report.error_message =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return readable diagnostic report.                              |
   //+------------------------------------------------------------------+
   string ReportText(
      SFTSLiquidityDiagnosticReport &report)
     {
      return(
         StringFormat(
            "operational=%s valid=%s health=%d health_message=%s "
            "snapshot_consistent=%s statistics_consistent=%s "
            "pool_history_consistent=%s event_history_consistent=%s | %s",
            report.operational ?
               "true" :
               "false",
            report.valid ?
               "true" :
               "false",
            (int)report.module_health,
            report.health_message,
            report.snapshot_consistent ?
               "true" :
               "false",
            report.statistics_consistent ?
               "true" :
               "false",
            report.pool_history_consistent ?
               "true" :
               "false",
            report.event_history_consistent ?
               "true" :
               "false",
            report.summary_text));
     }
  };
#endif 