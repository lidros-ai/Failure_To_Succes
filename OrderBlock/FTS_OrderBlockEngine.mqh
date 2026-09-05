//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_OrderBlockEngine.mqh                                |
//+------------------------------------------------------------------+
#ifndef FTS_ORDER_BLOCK_ENGINE_MQH
#define FTS_ORDER_BLOCK_ENGINE_MQH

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
#include <Failure_To_Success/Liquidity/FTS_LiquidityEngine.mqh>
#include <Failure_To_Success/Domain/FTS_DisplacementMeasurement.mqh>

//+------------------------------------------------------------------+
//| Order Block Engine constants.                                    |
//+------------------------------------------------------------------+
#define FTS_MAX_ORDER_BLOCKS                         5000
#define FTS_MAX_ORDER_BLOCK_EVENTS                   5000

#define FTS_DEFAULT_ORDER_BLOCK_HISTORY_BARS         1500
#define FTS_MIN_ORDER_BLOCK_HISTORY_BARS               50
#define FTS_MAX_ORDER_BLOCK_HISTORY_BARS             5000

#define FTS_DEFAULT_ORIGIN_SEARCH_BARS                 12
#define FTS_MIN_ORIGIN_SEARCH_BARS                      1
#define FTS_MAX_ORIGIN_SEARCH_BARS                    100

#define FTS_DEFAULT_MIN_DISPLACEMENT_POINTS             5
#define FTS_DEFAULT_MIN_DISPLACEMENT_ATR_RATIO         1.0
#define FTS_DEFAULT_MIN_BODY_RATIO                    0.50
#define FTS_DEFAULT_MAX_ORIGIN_BODY_RATIO             0.85

#define FTS_DEFAULT_ZONE_PADDING_POINTS                  1
#define FTS_DEFAULT_INVALIDATION_BUFFER_POINTS            1

#define FTS_DEFAULT_PARTIAL_MITIGATION_PERCENT         50.0
#define FTS_DEFAULT_FULL_MITIGATION_PERCENT           100.0

#define FTS_DEFAULT_ORDER_BLOCK_EXPIRY_BARS              500
#define FTS_DEFAULT_MIN_ORDER_BLOCK_SCORE               30.0

#define FTS_ORDER_BLOCK_SCORE_MIN                        0.0
#define FTS_ORDER_BLOCK_SCORE_MAX                      100.0

//+------------------------------------------------------------------+
//| Order Block direction.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_DIRECTION
  {
   FTS_ORDER_BLOCK_DIRECTION_NONE = 0,
   FTS_ORDER_BLOCK_BULLISH,
   FTS_ORDER_BLOCK_BEARISH
  };

//+------------------------------------------------------------------+
//| Order Block structural scope.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_SCOPE
  {
   FTS_ORDER_BLOCK_SCOPE_UNKNOWN = 0,
   FTS_ORDER_BLOCK_INTERNAL,
   FTS_ORDER_BLOCK_EXTERNAL
  };

//+------------------------------------------------------------------+
//| Order Block semantic classification.                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_CLASS
  {
   FTS_ORDER_BLOCK_CLASS_UNKNOWN = 0,
   FTS_ORDER_BLOCK_CONTINUATION,
   FTS_ORDER_BLOCK_REVERSAL,
   FTS_ORDER_BLOCK_BREAKER,
   FTS_ORDER_BLOCK_MITIGATION
  };

//+------------------------------------------------------------------+
//| Origin-candle source type.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_SOURCE_TYPE
  {
   FTS_ORDER_BLOCK_SOURCE_NONE = 0,
   FTS_ORDER_BLOCK_LAST_OPPOSING_CANDLE,
   FTS_ORDER_BLOCK_DISPLACEMENT_ORIGIN,
   FTS_ORDER_BLOCK_ENGULFING_ORIGIN,
   FTS_ORDER_BLOCK_STRUCTURE_BREAK_ORIGIN,
   FTS_ORDER_BLOCK_BREAKER_ORIGIN,
   FTS_ORDER_BLOCK_MITIGATION_ORIGIN
  };

//+------------------------------------------------------------------+
//| Order Block zone-boundary policy.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_BOUNDARY_MODE
  {
   FTS_ORDER_BLOCK_BOUNDARY_FULL_CANDLE = 0,
   FTS_ORDER_BLOCK_BOUNDARY_BODY_ONLY,
   FTS_ORDER_BLOCK_BOUNDARY_HYBRID
  };

//+------------------------------------------------------------------+
//| Order Block confirmation policy.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_CONFIRMATION_MODE
  {
   FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY = 0,
   FTS_ORDER_BLOCK_CONFIRM_LIQUIDITY_ONLY,
   FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY,
   FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY
  };

//+------------------------------------------------------------------+
//| Order Block mitigation policy.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_MITIGATION_MODE
  {
   FTS_ORDER_BLOCK_MITIGATION_WICK = 0,
   FTS_ORDER_BLOCK_MITIGATION_BODY,
   FTS_ORDER_BLOCK_MITIGATION_CLOSE
  };

//+------------------------------------------------------------------+
//| Order Block invalidation policy.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_INVALIDATION_MODE
  {
   FTS_ORDER_BLOCK_INVALIDATE_WICK_THROUGH = 0,
   FTS_ORDER_BLOCK_INVALIDATE_CLOSE_THROUGH,
   FTS_ORDER_BLOCK_INVALIDATE_BODY_THROUGH
  };

//+------------------------------------------------------------------+
//| Order Block lifecycle state.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_STATE
  {
   FTS_ORDER_BLOCK_UNINITIALIZED = 0,
   FTS_ORDER_BLOCK_CANDIDATE,
   FTS_ORDER_BLOCK_CONFIRMED,
   FTS_ORDER_BLOCK_ACTIVE,
   FTS_ORDER_BLOCK_PARTIALLY_MITIGATED,
   FTS_ORDER_BLOCK_FULLY_MITIGATED,
   FTS_ORDER_BLOCK_INVALIDATED,
   FTS_ORDER_BLOCK_ARCHIVED,
   FTS_ORDER_BLOCK_EXPIRED
  };

//+------------------------------------------------------------------+
//| Order Block event type.                                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_EVENT_TYPE
  {
   FTS_ORDER_BLOCK_EVENT_NONE = 0,
   FTS_ORDER_BLOCK_EVENT_CANDIDATE_CREATED,
   FTS_ORDER_BLOCK_EVENT_CONFIRMED,
   FTS_ORDER_BLOCK_EVENT_ACTIVATED,
   FTS_ORDER_BLOCK_EVENT_TOUCHED,
   FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION,
   FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION,
   FTS_ORDER_BLOCK_EVENT_INVALIDATED,
   FTS_ORDER_BLOCK_EVENT_ARCHIVED,
   FTS_ORDER_BLOCK_EVENT_EXPIRED
  };

//+------------------------------------------------------------------+
//| Order Block strength classification.                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_STRENGTH
  {
   FTS_ORDER_BLOCK_STRENGTH_UNKNOWN = 0,
   FTS_ORDER_BLOCK_STRENGTH_WEAK,
   FTS_ORDER_BLOCK_STRENGTH_MODERATE,
   FTS_ORDER_BLOCK_STRENGTH_STRONG,
   FTS_ORDER_BLOCK_STRENGTH_INSTITUTIONAL
  };

//+------------------------------------------------------------------+
//| Order Block Engine lifecycle state.                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_ENGINE_STATE
  {
   FTS_ORDER_BLOCK_ENGINE_UNCONFIGURED = 0,
   FTS_ORDER_BLOCK_ENGINE_CONFIGURED,
   FTS_ORDER_BLOCK_ENGINE_INITIALIZING,
   FTS_ORDER_BLOCK_ENGINE_INITIALIZED,
   FTS_ORDER_BLOCK_ENGINE_RUNNING,
   FTS_ORDER_BLOCK_ENGINE_STOPPED,
   FTS_ORDER_BLOCK_ENGINE_FAILED,
   FTS_ORDER_BLOCK_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Compact reference to one structural confirmation.                |
//+------------------------------------------------------------------+
struct SFTSOrderBlockStructureReference
  {
   datetime                       break_time;
   ENUM_TIMEFRAMES                timeframe;

   ENUM_FTS_BREAK_TYPE            break_type;
   ENUM_FTS_BREAK_DIRECTION       break_direction;

   ENUM_FTS_MARKET_TREND          previous_trend;
   ENUM_FTS_MARKET_TREND          resulting_trend;

   datetime                       broken_swing_time;
   ENUM_FTS_STRUCTURE_POINT_TYPE  broken_swing_type;

   double                         broken_level;
   double                         confirmation_price;
   double                         penetration_distance;

   bool                           close_confirmed;
   bool                           confirmed;
   bool                           valid;

   //+------------------------------------------------------------------+
   //| Reset structure reference.                                      |
   //+------------------------------------------------------------------+
   void Reset()
     {
      break_time =
         0;

      timeframe =
         PERIOD_CURRENT;

      break_type =
         FTS_BREAK_NONE;

      break_direction =
         FTS_BREAK_DIRECTION_NONE;

      previous_trend =
         FTS_TREND_UNKNOWN;

      resulting_trend =
         FTS_TREND_UNKNOWN;

      broken_swing_time =
         0;

      broken_swing_type =
         FTS_STRUCTURE_NONE;

      broken_level =
         0.0;

      confirmation_price =
         0.0;

      penetration_distance =
         0.0;

      close_confirmed =
         false;

      confirmed =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Compact immutable reference to one Liquidity confirmation.       |
//+------------------------------------------------------------------+
struct SFTSOrderBlockLiquidityReference
  {
   ulong                           liquidity_event_id;
   ulong                           liquidity_pool_id;

   // Exact immutable fingerprint published by the committed
   // Liquidity event that authorized this Order Block.
   string                          liquidity_event_fingerprint;

   datetime                        event_time;
   ENUM_TIMEFRAMES                 timeframe;

   ENUM_FTS_LIQUIDITY_SIDE         swept_side;
   ENUM_FTS_LIQUIDITY_EVENT_TYPE   event_type;

   double                          pool_level;
   double                          penetration_price;
   double                          rejection_close;

   bool                            structure_confirmed;
   bool                            confirmed;
   bool                            valid;

   //+------------------------------------------------------------------+
   //| Reset Liquidity reference.                                      |
   //+------------------------------------------------------------------+
   void Reset()
     {
      liquidity_event_id =
         0;

      liquidity_pool_id =
         0;

      liquidity_event_fingerprint =
         "";

      event_time =
         0;

      timeframe =
         PERIOD_CURRENT;

      swept_side =
         FTS_LIQUIDITY_SIDE_NONE;

      event_type =
         FTS_LIQUIDITY_EVENT_NONE;

      pool_level =
         0.0;

      penetration_price =
         0.0;

      rejection_close =
         0.0;

      structure_confirmed =
         false;

      confirmed =
         false;

      valid =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return whether immutable Liquidity identity is present.         |
   //+------------------------------------------------------------------+
   bool HasIdentity() const
     {
      return(
         liquidity_event_id > 0 &&
         liquidity_pool_id > 0 &&
         StringLen(
            liquidity_event_fingerprint) > 0);
     }

   //+------------------------------------------------------------------+
   //| Return whether complete source provenance is present.           |
   //+------------------------------------------------------------------+
   bool HasCompleteProvenance() const
     {
      if(!valid ||
         !confirmed ||
         !HasIdentity())
         return(false);

      if(event_time <= 0 ||
         !FTSIsValidTimeframe(
            timeframe))
         return(false);

      if(swept_side !=
            FTS_LIQUIDITY_BUY_SIDE &&
         swept_side !=
            FTS_LIQUIDITY_SELL_SIDE)
         return(false);

      if(event_type !=
            FTS_LIQUIDITY_EVENT_SWEEP &&
         event_type !=
            FTS_LIQUIDITY_EVENT_GRAB &&
         event_type !=
            FTS_LIQUIDITY_EVENT_BREAKOUT)
         return(false);

      if(!MathIsValidNumber(
            pool_level) ||
         !MathIsValidNumber(
            penetration_price) ||
         !MathIsValidNumber(
            rejection_close))
         return(false);

      if(pool_level <= 0.0 ||
         penetration_price <= 0.0 ||
         rejection_close <= 0.0)
         return(false);

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Source candle and displacement evidence.                         |
//+------------------------------------------------------------------+
struct SFTSOrderBlockOrigin
  {
   datetime                         candle_time;
   ENUM_TIMEFRAMES                  timeframe;
   int                              candle_shift;

   double                           open;
   double                           high;
   double                           low;
   double                           close;

   long                             tick_volume;
   long                             real_volume;
   int                              spread;

   ENUM_FTS_ORDER_BLOCK_DIRECTION   block_direction;
   ENUM_FTS_ORDER_BLOCK_SOURCE_TYPE source_type;

   double                           candle_range;
   double                           candle_body;
   double                           body_ratio;

   double                           upper_wick;
   double                           lower_wick;
   double                           upper_wick_ratio;
   double                           lower_wick_ratio;

   bool                             bearish_candle;
   bool                             bullish_candle;
   bool                             neutral_candle;
   bool                             closed_bar;
   bool                             valid;

   //+------------------------------------------------------------------+
   //| Reset origin.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      candle_time =
         0;

      timeframe =
         PERIOD_CURRENT;

      candle_shift =
         -1;

      open =
         0.0;

      high =
         0.0;

      low =
         0.0;

      close =
         0.0;

      tick_volume =
         0;

      real_volume =
         0;

      spread =
         0;

      block_direction =
         FTS_ORDER_BLOCK_DIRECTION_NONE;

      source_type =
         FTS_ORDER_BLOCK_SOURCE_NONE;

      candle_range =
         0.0;

      candle_body =
         0.0;

      body_ratio =
         0.0;

      upper_wick =
         0.0;

      lower_wick =
         0.0;

      upper_wick_ratio =
         0.0;

      lower_wick_ratio =
         0.0;

      bearish_candle =
         false;

      bullish_candle =
         false;

      neutral_candle =
         false;

      closed_bar =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Displacement evidence following an Order Block origin.           |
//+------------------------------------------------------------------+
struct SFTSOrderBlockDisplacement
  {
   datetime                         start_time;
   datetime                         end_time;

   ENUM_TIMEFRAMES                  timeframe;
   ENUM_FTS_ORDER_BLOCK_DIRECTION   direction;

   int                              start_shift;
   int                              end_shift;
   int                              bar_count;

   double                           start_price;
   double                           end_price;

   double                           highest_price;
   double                           lowest_price;

   double                           displacement_distance;
   double                           displacement_points;

   double                           atr_value;
   double                           atr_ratio;

   double                           aggregate_body;
   double                           aggregate_range;
   double                           aggregate_body_ratio;

   long                             aggregate_tick_volume;

   bool                             impulsive;
   bool                             atr_confirmed;
   bool                             body_confirmed;
   bool                             valid;

   //+------------------------------------------------------------------+
   //| Reset displacement evidence.                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      start_time =
         0;

      end_time =
         0;

      timeframe =
         PERIOD_CURRENT;

      direction =
         FTS_ORDER_BLOCK_DIRECTION_NONE;

      start_shift =
         -1;

      end_shift =
         -1;

      bar_count =
         0;

      start_price =
         0.0;

      end_price =
         0.0;

      highest_price =
         0.0;

      lowest_price =
         0.0;

      displacement_distance =
         0.0;

      displacement_points =
         0.0;

      atr_value =
         0.0;

      atr_ratio =
         0.0;

      aggregate_body =
         0.0;

      aggregate_range =
         0.0;

      aggregate_body_ratio =
         0.0;

      aggregate_tick_volume =
         0;

      impulsive =
         false;

      atr_confirmed =
         false;

      body_confirmed =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Complete institutional Order Block contract.                     |
//+------------------------------------------------------------------+
struct SFTSOrderBlock
  {
   ulong                              order_block_id;

   string                             symbol;
   ENUM_TIMEFRAMES                    timeframe;

   ENUM_FTS_ORDER_BLOCK_DIRECTION     direction;
   ENUM_FTS_ORDER_BLOCK_SCOPE         scope;
   ENUM_FTS_ORDER_BLOCK_CLASS         block_class;
   ENUM_FTS_ORDER_BLOCK_SOURCE_TYPE   source_type;
   ENUM_FTS_ORDER_BLOCK_STATE         state;
   ENUM_FTS_ORDER_BLOCK_STRENGTH      strength;

   ENUM_FTS_ORDER_BLOCK_BOUNDARY_MODE boundary_mode;

   SFTSOrderBlockOrigin               origin;
   SFTSOrderBlockDisplacement         displacement;

   datetime                           base_start_time;
   datetime                           base_end_time;
   int                                base_bar_count;
   double                             base_low;
   double                             base_high;
   double                             base_overlap_ratio;
   double                             base_drift_ratio;
   bool                               base_reconstructed;

   // Executable child zone refined from the immutable reconstructed base.
   datetime                           execution_start_time;
   datetime                           execution_end_time;
   int                                execution_bar_count;
   double                             execution_low;
   double                             execution_high;
   double                             execution_overlap_ratio;
   double                             execution_drift_ratio;
   double                             compression_ratio;
   double                             refinement_percent;
   bool                               execution_refined;

   SFTSOrderBlockStructureReference   structure_reference;
   SFTSOrderBlockLiquidityReference   liquidity_reference;

   datetime                           candidate_time;
   datetime                           confirmation_time;
   datetime                           activation_time;
   datetime                           first_touch_time;
   datetime                           partial_mitigation_time;
   datetime                           full_mitigation_time;
   datetime                           invalidation_time;
   datetime                           archival_time;
   datetime                           expiry_time;
   datetime                           last_update_time;

   int                                creation_shift;
   int                                age_bars;
   int                                touch_count;
   int                                mitigation_count;

   double                             zone_low;
   double                             zone_high;

   double                             proximal_level;
   double                             distal_level;
   double                             midpoint;

   double                             invalidation_level;
   double                             invalidation_buffer;

   double                             zone_width;
   double                             penetrated_depth;
   double                             mitigation_percent;

   double                             distance_from_market;

   double                             raw_score;
   double                             score;

   bool                               structure_confirmed;
   bool                               liquidity_confirmed;
   bool                               displacement_confirmed;

   bool                               untouched;
   bool                               mitigated;
   bool                               fully_mitigated;
   bool                               invalidated;
   bool                               archived;
   bool                               expired;
   bool                               active;
   bool                               valid;

   string                             invalidation_reason;
   string                             archival_reason;
   string                             error_message;

   //+------------------------------------------------------------------+
   //| Reset Order Block.                                              |
   //+------------------------------------------------------------------+
   void Reset()
     {
      order_block_id =
         0;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      direction =
         FTS_ORDER_BLOCK_DIRECTION_NONE;

      scope =
         FTS_ORDER_BLOCK_SCOPE_UNKNOWN;

      block_class =
         FTS_ORDER_BLOCK_CLASS_UNKNOWN;

      source_type =
         FTS_ORDER_BLOCK_SOURCE_NONE;

      state =
         FTS_ORDER_BLOCK_UNINITIALIZED;

      strength =
         FTS_ORDER_BLOCK_STRENGTH_UNKNOWN;

      boundary_mode =
         FTS_ORDER_BLOCK_BOUNDARY_FULL_CANDLE;

      origin.Reset();
      displacement.Reset();

      base_start_time=0;
      base_end_time=0;
      base_bar_count=0;
      base_low=0.0;
      base_high=0.0;
      base_overlap_ratio=0.0;
      base_drift_ratio=0.0;
      base_reconstructed=false;

      execution_start_time=0;
      execution_end_time=0;
      execution_bar_count=0;
      execution_low=0.0;
      execution_high=0.0;
      execution_overlap_ratio=0.0;
      execution_drift_ratio=0.0;
      compression_ratio=1.0;
      refinement_percent=0.0;
      execution_refined=false;

      structure_reference.Reset();
      liquidity_reference.Reset();

      candidate_time =
         0;

      confirmation_time =
         0;

      activation_time =
         0;

      first_touch_time =
         0;

      partial_mitigation_time =
         0;

      full_mitigation_time =
         0;

      invalidation_time =
         0;

      archival_time =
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

      mitigation_count =
         0;

      zone_low =
         0.0;

      zone_high =
         0.0;

      proximal_level =
         0.0;

      distal_level =
         0.0;

      midpoint =
         0.0;

      invalidation_level =
         0.0;

      invalidation_buffer =
         0.0;

      zone_width =
         0.0;

      penetrated_depth =
         0.0;

      mitigation_percent =
         0.0;

      distance_from_market =
         0.0;

      raw_score =
         0.0;

      score =
         0.0;

      structure_confirmed =
         false;

      liquidity_confirmed =
         false;

      displacement_confirmed =
         false;

      untouched =
         true;

      mitigated =
         false;

      fully_mitigated =
         false;

      invalidated =
         false;

      archived =
         false;

      expired =
         false;

      active =
         false;

      valid =
         false;

      invalidation_reason =
         "";

      archival_reason =
         "";

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether price is inside the Order Block.                 |
   //+------------------------------------------------------------------+
   bool ContainsPrice(
      const double price)
     {
      if(!valid ||
         !MathIsValidNumber(
            price))
         return(false);

      return(
         price >= zone_low &&
         price <= zone_high);
     }

   //+------------------------------------------------------------------+
   //| Return whether the block can be used as an active zone.         |
   //+------------------------------------------------------------------+
   bool IsTargetable()
     {
      return(
         valid &&
         active &&
         !fully_mitigated &&
         !invalidated &&
         !archived &&
         !expired);
     }

   //+------------------------------------------------------------------+
   //| Return whether lifecycle state is terminal.                     |
   //+------------------------------------------------------------------+
   bool IsTerminal()
     {
      return(
         state ==
            FTS_ORDER_BLOCK_FULLY_MITIGATED ||
         state ==
            FTS_ORDER_BLOCK_INVALIDATED ||
         state ==
            FTS_ORDER_BLOCK_ARCHIVED ||
         state ==
            FTS_ORDER_BLOCK_EXPIRED ||
         fully_mitigated ||
         invalidated ||
         archived ||
         expired);
     }
  };

//+------------------------------------------------------------------+
//| Order Block lifecycle event.                                     |
//+------------------------------------------------------------------+
struct SFTSOrderBlockEvent
  {
   ulong                           event_id;
   ulong                           order_block_id;

   string                          symbol;
   ENUM_TIMEFRAMES                 timeframe;

   ENUM_FTS_ORDER_BLOCK_EVENT_TYPE event_type;
   ENUM_FTS_ORDER_BLOCK_STATE      previous_state;
   ENUM_FTS_ORDER_BLOCK_STATE      resulting_state;

   datetime                        event_time;
   int                             event_bar_shift;

   double                          event_price;
   double                          zone_penetration;
   double                          mitigation_percent;

   bool                            confirmed;
   bool                            valid;

   string                          reason;
   string                          error_message;

   //+------------------------------------------------------------------+
   //| Reset event.                                                     |
   //+------------------------------------------------------------------+
   void Reset()
     {
      event_id =
         0;

      order_block_id =
         0;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      event_type =
         FTS_ORDER_BLOCK_EVENT_NONE;

      previous_state =
         FTS_ORDER_BLOCK_UNINITIALIZED;

      resulting_state =
         FTS_ORDER_BLOCK_UNINITIALIZED;

      event_time =
         0;

      event_bar_shift =
         -1;

      event_price =
         0.0;

      zone_penetration =
         0.0;

      mitigation_percent =
         0.0;

      confirmed =
         false;

      valid =
         false;

      reason =
         "";

      error_message =
         "";
     }
  };


//+------------------------------------------------------------------+
//| Phase 26 Part 6F: committed Order-Block lifecycle routing.       |
//+------------------------------------------------------------------+
enum ENUM_FTS_ORDER_BLOCK_COMMIT_STATE
  {
   FTS_ORDER_BLOCK_COMMIT_NONE=0,
   FTS_ORDER_BLOCK_COMMIT_PENDING,
   FTS_ORDER_BLOCK_COMMIT_COMMITTED,
   FTS_ORDER_BLOCK_COMMIT_PUBLISHED,
   FTS_ORDER_BLOCK_COMMIT_REJECTED
  };

struct SFTSCommittedOrderBlockEvent
  {
   ulong lifecycle_event_id;
   ulong order_block_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_ORDER_BLOCK_DIRECTION direction;
   ENUM_FTS_ORDER_BLOCK_EVENT_TYPE event_type;
   ENUM_FTS_ORDER_BLOCK_STATE previous_state;
   ENUM_FTS_ORDER_BLOCK_STATE resulting_state;
   datetime origin_bar_time;
   datetime event_time;
   datetime commit_time;
   double zone_low;
   double zone_high;
   double event_price;
   double mitigation_percent;
   ulong source_structure_event_id;
   string source_structure_fingerprint;
   ulong source_liquidity_event_id;
   string source_liquidity_event_fingerprint;
   bool liquidity_confirmed;
   ENUM_FTS_ORDER_BLOCK_COMMIT_STATE commit_state;
   bool mitigated;
   bool invalidated;
   bool consumed;
   bool historical_reconstruction;
   bool immutable;
   bool valid;
   string fingerprint;
   string reason;
   string error_message;

   void Reset()
     {
      lifecycle_event_id=0;
      order_block_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      direction=FTS_ORDER_BLOCK_DIRECTION_NONE;
      event_type=FTS_ORDER_BLOCK_EVENT_NONE;
      previous_state=FTS_ORDER_BLOCK_UNINITIALIZED;
      resulting_state=FTS_ORDER_BLOCK_UNINITIALIZED;
      origin_bar_time=0;
      event_time=0;
      commit_time=0;
      zone_low=0.0;
      zone_high=0.0;
      event_price=0.0;
      mitigation_percent=0.0;
      source_structure_event_id=0;
      source_structure_fingerprint="";
      source_liquidity_event_id=0;
      source_liquidity_event_fingerprint="";
      liquidity_confirmed=false;
      commit_state=FTS_ORDER_BLOCK_COMMIT_NONE;
      mitigated=false;
      invalidated=false;
      consumed=false;
      historical_reconstruction=false;
      immutable=false;
      valid=false;
      fingerprint="";
      reason="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || lifecycle_event_id==0 || order_block_id==0 ||
         analysis_cycle_id==0 || snapshot_generation==0 ||
         StringLen(symbol)==0 || timeframe==PERIOD_CURRENT ||
         direction==FTS_ORDER_BLOCK_DIRECTION_NONE ||
         event_type==FTS_ORDER_BLOCK_EVENT_NONE ||
         origin_bar_time<=0 || event_time<=0 ||
         !MathIsValidNumber(zone_low) ||
         !MathIsValidNumber(zone_high) ||
         zone_low<=0.0 || zone_high<=zone_low ||
         !MathIsValidNumber(event_price) ||
         !MathIsValidNumber(mitigation_percent) ||
         mitigation_percent<0.0 || mitigation_percent>100.0 ||
         source_structure_event_id==0 ||
         StringLen(source_structure_fingerprint)==0 ||
         StringLen(fingerprint)==0 || !immutable)
        {
         validation_error="Committed Order Block event identity is invalid.";
         return(false);
        }

      if(commit_state!=FTS_ORDER_BLOCK_COMMIT_PENDING &&
         commit_state!=FTS_ORDER_BLOCK_COMMIT_COMMITTED &&
         commit_state!=FTS_ORDER_BLOCK_COMMIT_PUBLISHED)
        {
         validation_error="Order Block commit state is invalid.";
         return(false);
        }

      if((commit_state==FTS_ORDER_BLOCK_COMMIT_COMMITTED ||
          commit_state==FTS_ORDER_BLOCK_COMMIT_PUBLISHED) &&
         commit_time<=0)
        {
         validation_error="Committed Order Block event lacks commit time.";
         return(false);
        }

      // Authoritative Order Block events must retain the exact committed
      // Liquidity event that authorized their creation -- UNLESS this
      // event's own liquidity_confirmed flag (captured at queue time from
      // the originating block) records that the block was legitimately
      // accepted on structure alone under STRUCTURE_ONLY/
      // STRUCTURE_OR_LIQUIDITY (REM-001 fix): in that case an absent
      // Liquidity provenance is expected, not an error. Pending events may
      // still be assembled before final provenance binding, but committed
      // and published events that DO claim liquidity_confirmed are rejected
      // when that provenance is absent.
      if(liquidity_confirmed &&
         (commit_state==FTS_ORDER_BLOCK_COMMIT_COMMITTED ||
          commit_state==FTS_ORDER_BLOCK_COMMIT_PUBLISHED))
        {
         if(source_liquidity_event_id==0)
           {
            validation_error=
               "Committed Order Block is missing source Liquidity event ID.";
            return(false);
           }

         if(StringLen(source_liquidity_event_fingerprint)==0)
           {
            validation_error=
               "Committed Order Block is missing source Liquidity fingerprint.";
            return(false);
           }
        }

      if(consumed && !invalidated &&
         event_type!=FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION &&
         event_type!=FTS_ORDER_BLOCK_EVENT_ARCHIVED &&
         event_type!=FTS_ORDER_BLOCK_EVENT_EXPIRED)
        {
         validation_error="Consumed Order Block event has invalid lifecycle semantics.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSCommittedOrderBlockSnapshot
  {
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   datetime closed_bar_time;
   datetime commit_time;
   int active_count;
   int bullish_count;
   int bearish_count;
   int mitigated_count;
   int invalidated_count;
   int consumed_count;
   int event_count;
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
      active_count=0;
      bullish_count=0;
      bearish_count=0;
      mitigated_count=0;
      invalidated_count=0;
      consumed_count=0;
      event_count=0;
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

      if(!valid || analysis_cycle_id==0 ||
         snapshot_generation==0 || StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT || closed_bar_time<=0 ||
         active_count<0 || bullish_count<0 || bearish_count<0 ||
         mitigated_count<0 || invalidated_count<0 ||
         consumed_count<0 || event_count<0 || !immutable)
        {
         validation_error="Committed Order Block snapshot is invalid.";
         return(false);
        }

      if(committed && commit_time<=0)
        {
         validation_error="Committed Order Block snapshot lacks commit time.";
         return(false);
        }

      if(event_count>0 &&
         (latest_event_id==0 ||
          StringLen(latest_event_fingerprint)==0))
        {
         validation_error="Order Block snapshot lacks latest-event provenance.";
         return(false);
        }

      return(true);
     }
  };

string FTSBuildOrderBlockLifecycleFingerprint(
   const string symbol,
   const ENUM_TIMEFRAMES timeframe,
   const ulong order_block_id,
   const ENUM_FTS_ORDER_BLOCK_EVENT_TYPE event_type,
   const datetime origin_time,
   const datetime event_time,
   const double zone_low,
   const double zone_high,
   const string structure_fingerprint,
   const string liquidity_fingerprint)
  {
   return(StringFormat(
      "%s|%d|%I64u|%d|%I64d|%I64d|%.10f|%.10f|%s|%s",
      symbol,(int)timeframe,order_block_id,(int)event_type,
      (long)origin_time,(long)event_time,zone_low,zone_high,
      structure_fingerprint,liquidity_fingerprint));
  }

//+------------------------------------------------------------------+
//| Order Block Engine configuration.                                |
//+------------------------------------------------------------------+
struct SFTSOrderBlockEngineConfig
  {
   int                                      history_bars;
   int                                      origin_search_bars;

   int                                      minimum_displacement_points;
   int                                      zone_padding_points;
   int                                      invalidation_buffer_points;

   int                                      order_block_expiry_bars;

   double                                   minimum_displacement_atr_ratio;
   double                                   minimum_displacement_body_ratio;
   double                                   maximum_origin_body_ratio;

   double                                   partial_mitigation_percent;
   double                                   full_mitigation_percent;

   double                                   minimum_accepted_score;

   bool                                     detect_bullish_blocks;
   bool                                     detect_bearish_blocks;

   bool                                     detect_internal_blocks;
   bool                                     detect_external_blocks;

   bool                                     detect_continuation_blocks;
   bool                                     detect_reversal_blocks;
   bool                                     detect_breaker_blocks;
   bool                                     detect_mitigation_blocks;

   bool                                     require_closed_bars;
   bool                                     require_displacement;
   bool                                     require_atr_confirmation;
   bool                                     require_body_confirmation;

   bool                                     require_structure_confirmation;
   bool                                     require_liquidity_confirmation;

   bool                                     invalidate_on_boundary_break;
   bool                                     expire_old_blocks;
   bool                                     preserve_mitigated_blocks;
   bool                                     archive_invalidated_blocks;

   bool                                     enable_scoring;
   bool                                     publish_events;

   bool                                     log_candidates;
   bool                                     log_confirmations;
   bool                                     log_mitigation;
   bool                                     log_invalidations;

   ENUM_FTS_ORDER_BLOCK_BOUNDARY_MODE       boundary_mode;
   ENUM_FTS_ORDER_BLOCK_CONFIRMATION_MODE   confirmation_mode;
   ENUM_FTS_ORDER_BLOCK_MITIGATION_MODE     mitigation_mode;
   ENUM_FTS_ORDER_BLOCK_INVALIDATION_MODE   invalidation_mode;

   //+------------------------------------------------------------------+
   //| Set production defaults.                                        |
   //+------------------------------------------------------------------+
   void SetDefaults()
     {
      history_bars =
         FTS_DEFAULT_ORDER_BLOCK_HISTORY_BARS;

      origin_search_bars =
         FTS_DEFAULT_ORIGIN_SEARCH_BARS;

      minimum_displacement_points =
         FTS_DEFAULT_MIN_DISPLACEMENT_POINTS;

      zone_padding_points =
         FTS_DEFAULT_ZONE_PADDING_POINTS;

      invalidation_buffer_points =
         FTS_DEFAULT_INVALIDATION_BUFFER_POINTS;

      order_block_expiry_bars =
         FTS_DEFAULT_ORDER_BLOCK_EXPIRY_BARS;

      minimum_displacement_atr_ratio =
         FTS_DEFAULT_MIN_DISPLACEMENT_ATR_RATIO;

      minimum_displacement_body_ratio =
         FTS_DEFAULT_MIN_BODY_RATIO;

      maximum_origin_body_ratio =
         FTS_DEFAULT_MAX_ORIGIN_BODY_RATIO;

      partial_mitigation_percent =
         FTS_DEFAULT_PARTIAL_MITIGATION_PERCENT;

      full_mitigation_percent =
         FTS_DEFAULT_FULL_MITIGATION_PERCENT;

      minimum_accepted_score =
         FTS_DEFAULT_MIN_ORDER_BLOCK_SCORE;

      detect_bullish_blocks =
         true;

      detect_bearish_blocks =
         true;

      detect_internal_blocks =
         true;

      detect_external_blocks =
         true;

      detect_continuation_blocks =
         true;

      detect_reversal_blocks =
         true;

      detect_breaker_blocks =
         true;

      detect_mitigation_blocks =
         true;

      require_closed_bars =
         true;

      require_displacement =
         true;

      require_atr_confirmation =
         true;

      require_body_confirmation =
         true;

      require_structure_confirmation =
         true;

      require_liquidity_confirmation =
         true;

      invalidate_on_boundary_break =
         true;

      expire_old_blocks =
         true;

      preserve_mitigated_blocks =
         true;

      archive_invalidated_blocks =
         true;

      enable_scoring =
         true;

      publish_events =
         true;

      log_candidates =
         false;

      log_confirmations =
         false;

      log_mitigation =
         false;

      log_invalidations =
         false;

      boundary_mode =
         FTS_ORDER_BLOCK_BOUNDARY_FULL_CANDLE;

      confirmation_mode =
         FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY;

      mitigation_mode =
         FTS_ORDER_BLOCK_MITIGATION_BODY;

      invalidation_mode =
         FTS_ORDER_BLOCK_INVALIDATE_CLOSE_THROUGH;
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
            FTS_MIN_ORDER_BLOCK_HISTORY_BARS ||
         history_bars >
            FTS_MAX_ORDER_BLOCK_HISTORY_BARS)
        {
         error_message =
            StringFormat(
               "Order Block history bars must be between %d and %d.",
               FTS_MIN_ORDER_BLOCK_HISTORY_BARS,
               FTS_MAX_ORDER_BLOCK_HISTORY_BARS);

         return(false);
        }

      if(origin_search_bars <
            FTS_MIN_ORIGIN_SEARCH_BARS ||
         origin_search_bars >
            FTS_MAX_ORIGIN_SEARCH_BARS)
        {
         error_message =
            StringFormat(
               "Order Block origin search bars must be between %d and %d.",
               FTS_MIN_ORIGIN_SEARCH_BARS,
               FTS_MAX_ORIGIN_SEARCH_BARS);

         return(false);
        }

      if(minimum_displacement_points < 0)
        {
         error_message =
            "Minimum displacement points cannot be negative.";

         return(false);
        }

      if(zone_padding_points < 0)
        {
         error_message =
            "Order Block zone padding cannot be negative.";

         return(false);
        }

      if(invalidation_buffer_points < 0)
        {
         error_message =
            "Order Block invalidation buffer cannot be negative.";

         return(false);
        }

      if(order_block_expiry_bars < 1)
        {
         error_message =
            "Order Block expiry must be at least one bar.";

         return(false);
        }

      if(!MathIsValidNumber(
            minimum_displacement_atr_ratio) ||
         minimum_displacement_atr_ratio < 0.0)
        {
         error_message =
            "Minimum displacement ATR ratio is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            minimum_displacement_body_ratio) ||
         minimum_displacement_body_ratio < 0.0 ||
         minimum_displacement_body_ratio > 1.0)
        {
         error_message =
            "Minimum displacement body ratio must be between 0 and 1.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_origin_body_ratio) ||
         maximum_origin_body_ratio < 0.0 ||
         maximum_origin_body_ratio > 1.0)
        {
         error_message =
            "Maximum origin body ratio must be between 0 and 1.";

         return(false);
        }

      if(!MathIsValidNumber(
            partial_mitigation_percent) ||
         partial_mitigation_percent <= 0.0 ||
         partial_mitigation_percent >= 100.0)
        {
         error_message =
            "Partial mitigation percent must be greater than 0 and below 100.";

         return(false);
        }

      if(!MathIsValidNumber(
            full_mitigation_percent) ||
         full_mitigation_percent <= 0.0 ||
         full_mitigation_percent > 100.0)
        {
         error_message =
            "Full mitigation percent must be greater than 0 and at most 100.";

         return(false);
        }

      if(partial_mitigation_percent >=
         full_mitigation_percent)
        {
         error_message =
            "Partial mitigation threshold must be below full mitigation threshold.";

         return(false);
        }

      if(!MathIsValidNumber(
            minimum_accepted_score) ||
         minimum_accepted_score <
            FTS_ORDER_BLOCK_SCORE_MIN ||
         minimum_accepted_score >
            FTS_ORDER_BLOCK_SCORE_MAX)
        {
         error_message =
            StringFormat(
               "Minimum Order Block score must be between %.2f and %.2f.",
               FTS_ORDER_BLOCK_SCORE_MIN,
               FTS_ORDER_BLOCK_SCORE_MAX);

         return(false);
        }

      if(!detect_bullish_blocks &&
         !detect_bearish_blocks)
        {
         error_message =
            "At least one Order Block direction must be enabled.";

         return(false);
        }

      if(!detect_internal_blocks &&
         !detect_external_blocks)
        {
         error_message =
            "At least one Order Block scope must be enabled.";

         return(false);
        }

      if(!detect_continuation_blocks &&
         !detect_reversal_blocks &&
         !detect_breaker_blocks &&
         !detect_mitigation_blocks)
        {
         error_message =
            "At least one Order Block class must be enabled.";

         return(false);
        }

      if(require_atr_confirmation &&
         !require_displacement)
        {
         error_message =
            "ATR confirmation requires displacement validation.";

         return(false);
        }

      if(require_body_confirmation &&
         !require_displacement)
        {
         error_message =
            "Body confirmation requires displacement validation.";

         return(false);
        }

      if(confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY &&
         !require_structure_confirmation)
        {
         error_message =
            "Structure-only confirmation requires structure confirmation.";

         return(false);
        }

      if(confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_LIQUIDITY_ONLY &&
         !require_liquidity_confirmation)
        {
         error_message =
            "Liquidity-only confirmation requires liquidity confirmation.";

         return(false);
        }

      if(confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY &&
         (!require_structure_confirmation ||
          !require_liquidity_confirmation))
        {
         error_message =
            "Structure-and-liquidity mode requires both confirmations.";

         return(false);
        }

      if(confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY &&
         (!require_structure_confirmation &&
          !require_liquidity_confirmation))
        {
         error_message =
            "Structure-or-liquidity mode requires at least one confirmation source.";

         return(false);
        }

      if((int)boundary_mode <
            (int)FTS_ORDER_BLOCK_BOUNDARY_FULL_CANDLE ||
         (int)boundary_mode >
            (int)FTS_ORDER_BLOCK_BOUNDARY_HYBRID)
        {
         error_message =
            "Order Block boundary mode is invalid.";

         return(false);
        }

      if((int)mitigation_mode <
            (int)FTS_ORDER_BLOCK_MITIGATION_WICK ||
         (int)mitigation_mode >
            (int)FTS_ORDER_BLOCK_MITIGATION_CLOSE)
        {
         error_message =
            "Order Block mitigation mode is invalid.";

         return(false);
        }

      if((int)invalidation_mode <
            (int)FTS_ORDER_BLOCK_INVALIDATE_WICK_THROUGH ||
         (int)invalidation_mode >
            (int)FTS_ORDER_BLOCK_INVALIDATE_BODY_THROUGH)
        {
         error_message =
            "Order Block invalidation mode is invalid.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Order Block Engine statistics.                                   |
//+------------------------------------------------------------------+
struct SFTSOrderBlockStatistics
  {
   ulong scan_attempts;
   ulong successful_scans;
   ulong failed_scans;

   ulong candidates_detected;
   ulong candidates_rejected;
   ulong confirmed_blocks;

   ulong bullish_blocks;
   ulong bearish_blocks;

   ulong internal_blocks;
   ulong external_blocks;

   ulong continuation_blocks;
   ulong reversal_blocks;
   ulong breaker_blocks;
   ulong mitigation_blocks;

   ulong active_blocks;
   ulong untouched_blocks;
   ulong partially_mitigated_blocks;
   ulong fully_mitigated_blocks;
   ulong invalidated_blocks;
   ulong archived_blocks;
   ulong expired_blocks;

   ulong structure_confirmed_blocks;
   ulong liquidity_confirmed_blocks;
   ulong displacement_confirmed_blocks;

   ulong duplicate_block_rejections;
   ulong duplicate_event_rejections;

   ulong scoring_attempts;
   ulong successful_scores;
   ulong rejected_low_score_blocks;

   ulong published_candidate_events;
   ulong published_confirmation_events;
   ulong published_mitigation_events;
   ulong published_invalidation_events;
   ulong publication_failures;

   datetime initialization_time;
   datetime last_scan_time;
   datetime last_success_time;
   datetime last_failure_time;
   datetime last_candidate_time;
   datetime last_confirmation_time;
   datetime last_mitigation_time;
   datetime last_invalidation_time;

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

      candidates_detected =
         0;

      candidates_rejected =
         0;

      confirmed_blocks =
         0;

      bullish_blocks =
         0;

      bearish_blocks =
         0;

      internal_blocks =
         0;

      external_blocks =
         0;

      continuation_blocks =
         0;

      reversal_blocks =
         0;

      breaker_blocks =
         0;

      mitigation_blocks =
         0;

      active_blocks =
         0;

      untouched_blocks =
         0;

      partially_mitigated_blocks =
         0;

      fully_mitigated_blocks =
         0;

      invalidated_blocks =
         0;

      archived_blocks =
         0;

      expired_blocks =
         0;

      structure_confirmed_blocks =
         0;

      liquidity_confirmed_blocks =
         0;

      displacement_confirmed_blocks =
         0;

      duplicate_block_rejections =
         0;

      duplicate_event_rejections =
         0;

      scoring_attempts =
         0;

      successful_scores =
         0;

      rejected_low_score_blocks =
         0;

      published_candidate_events =
         0;

      published_confirmation_events =
         0;

      published_mitigation_events =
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

      last_candidate_time =
         0;

      last_confirmation_time =
         0;

      last_mitigation_time =
         0;

      last_invalidation_time =
         0;

      last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return scan success rate.                                       |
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
   //| Return candidate confirmation rate.                             |
   //+------------------------------------------------------------------+
   double CandidateConfirmationRatePercent()
     {
      if(candidates_detected == 0)
         return(0.0);

      return(
         100.0*
         (double)confirmed_blocks/
         (double)candidates_detected);
     }
  };

//+------------------------------------------------------------------+
//| Public Order Block Engine snapshot.                              |
//+------------------------------------------------------------------+
struct SFTSOrderBlockEngineSnapshot
  {
   string                            symbol;
   ENUM_TIMEFRAMES                   timeframe;

   ENUM_FTS_ORDER_BLOCK_ENGINE_STATE state;

   int                               total_block_count;
   int                               active_block_count;

   int                               bullish_block_count;
   int                               bearish_block_count;

   int                               internal_block_count;
   int                               external_block_count;

   int                               untouched_block_count;
   int                               partially_mitigated_count;
   int                               fully_mitigated_count;
   int                               invalidated_block_count;
   int                               archived_block_count;
   int                               expired_block_count;

   int                               event_count;

   double                            strongest_bullish_score;
   double                            strongest_bearish_score;

   double                            nearest_bullish_level;
   double                            nearest_bearish_level;

   datetime                          initialization_time;
   datetime                          last_refresh_time;
   datetime                          last_success_time;
   datetime                          last_failure_time;
   datetime                          latest_block_time;
   datetime                          latest_event_time;

   ulong                             refresh_cycle;

   bool                              has_active_bullish_block;
   bool                              has_active_bearish_block;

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
         FTS_ORDER_BLOCK_ENGINE_UNCONFIGURED;

      total_block_count =
         0;

      active_block_count =
         0;

      bullish_block_count =
         0;

      bearish_block_count =
         0;

      internal_block_count =
         0;

      external_block_count =
         0;

      untouched_block_count =
         0;

      partially_mitigated_count =
         0;

      fully_mitigated_count =
         0;

      invalidated_block_count =
         0;

      archived_block_count =
         0;

      expired_block_count =
         0;

      event_count =
         0;

      strongest_bullish_score =
         0.0;

      strongest_bearish_score =
         0.0;

      nearest_bullish_level =
         0.0;

      nearest_bearish_level =
         0.0;

      initialization_time =
         0;

      last_refresh_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      latest_block_time =
         0;

      latest_event_time =
         0;

      refresh_cycle =
         0;

      has_active_bullish_block =
         false;

      has_active_bearish_block =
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
//| Convert Order Block direction to text.                           |
//+------------------------------------------------------------------+
string FTSOrderBlockDirectionToString(
   const ENUM_FTS_ORDER_BLOCK_DIRECTION direction)
  {
   switch(direction)
     {
      case FTS_ORDER_BLOCK_DIRECTION_NONE:
         return("NONE");

      case FTS_ORDER_BLOCK_BULLISH:
         return("BULLISH");

      case FTS_ORDER_BLOCK_BEARISH:
         return("BEARISH");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Order Block scope to text.                               |
//+------------------------------------------------------------------+
string FTSOrderBlockScopeToString(
   const ENUM_FTS_ORDER_BLOCK_SCOPE scope)
  {
   switch(scope)
     {
      case FTS_ORDER_BLOCK_SCOPE_UNKNOWN:
         return("UNKNOWN");

      case FTS_ORDER_BLOCK_INTERNAL:
         return("INTERNAL");

      case FTS_ORDER_BLOCK_EXTERNAL:
         return("EXTERNAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Order Block class to text.                               |
//+------------------------------------------------------------------+
string FTSOrderBlockClassToString(
   const ENUM_FTS_ORDER_BLOCK_CLASS block_class)
  {
   switch(block_class)
     {
      case FTS_ORDER_BLOCK_CLASS_UNKNOWN:
         return("UNKNOWN");

      case FTS_ORDER_BLOCK_CONTINUATION:
         return("CONTINUATION");

      case FTS_ORDER_BLOCK_REVERSAL:
         return("REVERSAL");

      case FTS_ORDER_BLOCK_BREAKER:
         return("BREAKER");

      case FTS_ORDER_BLOCK_MITIGATION:
         return("MITIGATION");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Order Block source type to text.                         |
//+------------------------------------------------------------------+
string FTSOrderBlockSourceTypeToString(
   const ENUM_FTS_ORDER_BLOCK_SOURCE_TYPE source_type)
  {
   switch(source_type)
     {
      case FTS_ORDER_BLOCK_SOURCE_NONE:
         return("NONE");

      case FTS_ORDER_BLOCK_LAST_OPPOSING_CANDLE:
         return("LAST_OPPOSING_CANDLE");

      case FTS_ORDER_BLOCK_DISPLACEMENT_ORIGIN:
         return("DISPLACEMENT_ORIGIN");

      case FTS_ORDER_BLOCK_ENGULFING_ORIGIN:
         return("ENGULFING_ORIGIN");

      case FTS_ORDER_BLOCK_STRUCTURE_BREAK_ORIGIN:
         return("STRUCTURE_BREAK_ORIGIN");

      case FTS_ORDER_BLOCK_BREAKER_ORIGIN:
         return("BREAKER_ORIGIN");

      case FTS_ORDER_BLOCK_MITIGATION_ORIGIN:
         return("MITIGATION_ORIGIN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Order Block state to text.                               |
//+------------------------------------------------------------------+
string FTSOrderBlockStateToString(
   const ENUM_FTS_ORDER_BLOCK_STATE state)
  {
   switch(state)
     {
      case FTS_ORDER_BLOCK_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_ORDER_BLOCK_CANDIDATE:
         return("CANDIDATE");

      case FTS_ORDER_BLOCK_CONFIRMED:
         return("CONFIRMED");

      case FTS_ORDER_BLOCK_ACTIVE:
         return("ACTIVE");

      case FTS_ORDER_BLOCK_PARTIALLY_MITIGATED:
         return("PARTIALLY_MITIGATED");

      case FTS_ORDER_BLOCK_FULLY_MITIGATED:
         return("FULLY_MITIGATED");

      case FTS_ORDER_BLOCK_INVALIDATED:
         return("INVALIDATED");

      case FTS_ORDER_BLOCK_ARCHIVED:
         return("ARCHIVED");

      case FTS_ORDER_BLOCK_EXPIRED:
         return("EXPIRED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Order Block event type to text.                          |
//+------------------------------------------------------------------+
string FTSOrderBlockEventTypeToString(
   const ENUM_FTS_ORDER_BLOCK_EVENT_TYPE event_type)
  {
   switch(event_type)
     {
      case FTS_ORDER_BLOCK_EVENT_NONE:
         return("NONE");

      case FTS_ORDER_BLOCK_EVENT_CANDIDATE_CREATED:
         return("CANDIDATE_CREATED");

      case FTS_ORDER_BLOCK_EVENT_CONFIRMED:
         return("CONFIRMED");

      case FTS_ORDER_BLOCK_EVENT_ACTIVATED:
         return("ACTIVATED");

      case FTS_ORDER_BLOCK_EVENT_TOUCHED:
         return("TOUCHED");

      case FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION:
         return("PARTIAL_MITIGATION");

      case FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION:
         return("FULL_MITIGATION");

      case FTS_ORDER_BLOCK_EVENT_INVALIDATED:
         return("INVALIDATED");

      case FTS_ORDER_BLOCK_EVENT_ARCHIVED:
         return("ARCHIVED");

      case FTS_ORDER_BLOCK_EVENT_EXPIRED:
         return("EXPIRED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Order Block strength to text.                            |
//+------------------------------------------------------------------+
string FTSOrderBlockStrengthToString(
   const ENUM_FTS_ORDER_BLOCK_STRENGTH strength)
  {
   switch(strength)
     {
      case FTS_ORDER_BLOCK_STRENGTH_UNKNOWN:
         return("UNKNOWN");

      case FTS_ORDER_BLOCK_STRENGTH_WEAK:
         return("WEAK");

      case FTS_ORDER_BLOCK_STRENGTH_MODERATE:
         return("MODERATE");

      case FTS_ORDER_BLOCK_STRENGTH_STRONG:
         return("STRONG");

      case FTS_ORDER_BLOCK_STRENGTH_INSTITUTIONAL:
         return("INSTITUTIONAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert boundary mode to text.                                   |
//+------------------------------------------------------------------+
string FTSOrderBlockBoundaryModeToString(
   const ENUM_FTS_ORDER_BLOCK_BOUNDARY_MODE mode)
  {
   switch(mode)
     {
      case FTS_ORDER_BLOCK_BOUNDARY_FULL_CANDLE:
         return("FULL_CANDLE");

      case FTS_ORDER_BLOCK_BOUNDARY_BODY_ONLY:
         return("BODY_ONLY");

      case FTS_ORDER_BLOCK_BOUNDARY_HYBRID:
         return("HYBRID");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert confirmation mode to text.                               |
//+------------------------------------------------------------------+
string FTSOrderBlockConfirmationModeToString(
   const ENUM_FTS_ORDER_BLOCK_CONFIRMATION_MODE mode)
  {
   switch(mode)
     {
      case FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY:
         return("STRUCTURE_ONLY");

      case FTS_ORDER_BLOCK_CONFIRM_LIQUIDITY_ONLY:
         return("LIQUIDITY_ONLY");

      case FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY:
         return("STRUCTURE_AND_LIQUIDITY");

      case FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY:
         return("STRUCTURE_OR_LIQUIDITY");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Engine state to text.                                    |
//+------------------------------------------------------------------+
string FTSOrderBlockEngineStateToString(
   const ENUM_FTS_ORDER_BLOCK_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_ORDER_BLOCK_ENGINE_UNCONFIGURED:
         return("UNCONFIGURED");

      case FTS_ORDER_BLOCK_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_ORDER_BLOCK_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_ORDER_BLOCK_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_ORDER_BLOCK_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_ORDER_BLOCK_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_ORDER_BLOCK_ENGINE_FAILED:
         return("FAILED");

      case FTS_ORDER_BLOCK_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate structural reference.                                   |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockStructureReference(
   SFTSOrderBlockStructureReference &reference,
   string                           &error_message)
  {
   error_message =
      "";

   if(!reference.valid)
     {
      error_message =
         "Order Block structure reference is not marked valid.";

      return(false);
     }

   if(!reference.confirmed)
     {
      error_message =
         "Order Block structure reference is not confirmed.";

      return(false);
     }

   if(reference.break_time <= 0)
     {
      error_message =
         "Order Block structure reference time is invalid.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         reference.timeframe))
     {
      error_message =
         "Order Block structure reference timeframe is invalid.";

      return(false);
     }

   if(reference.break_type !=
         FTS_BREAK_BOS &&
      reference.break_type !=
         FTS_BREAK_CHOCH)
     {
      error_message =
         "Order Block structure reference must use BOS or CHoCH.";

      return(false);
     }

   if(reference.break_direction !=
         FTS_BREAK_DIRECTION_BULLISH &&
      reference.break_direction !=
         FTS_BREAK_DIRECTION_BEARISH)
     {
      error_message =
         "Order Block structure break direction is invalid.";

      return(false);
     }

   if(reference.broken_swing_time <= 0)
     {
      error_message =
         "Order Block broken-swing time is invalid.";

      return(false);
     }

   if(reference.broken_swing_type !=
         FTS_SWING_HIGH &&
      reference.broken_swing_type !=
         FTS_SWING_LOW)
     {
      error_message =
         "Order Block broken-swing type is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         reference.broken_level) ||
      reference.broken_level <= 0.0)
     {
      error_message =
         "Order Block broken level is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         reference.confirmation_price) ||
      reference.confirmation_price <= 0.0)
     {
      error_message =
         "Order Block structure confirmation price is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         reference.penetration_distance) ||
      reference.penetration_distance <= 0.0)
     {
      error_message =
         "Order Block structural penetration must be positive.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate immutable Order Block Liquidity provenance.             |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockLiquidityReference(
   SFTSOrderBlockLiquidityReference &reference,
   string                           &error_message)
  {
   error_message =
      "";

   if(!reference.valid)
     {
      error_message =
         "Order Block Liquidity reference is not marked valid.";

      return(false);
     }

   if(!reference.confirmed)
     {
      error_message =
         "Order Block Liquidity reference is not confirmed.";

      return(false);
     }

   if(reference.liquidity_event_id == 0)
     {
      error_message =
         "Order Block Liquidity event ID is invalid.";

      return(false);
     }

   if(reference.liquidity_pool_id == 0)
     {
      error_message =
         "Order Block Liquidity pool ID is invalid.";

      return(false);
     }

   if(StringLen(
         reference.liquidity_event_fingerprint) == 0)
     {
      error_message =
         "Order Block Liquidity event fingerprint is missing.";

      return(false);
     }

   if(reference.event_time <= 0)
     {
      error_message =
         "Order Block Liquidity event time is invalid.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         reference.timeframe))
     {
      error_message =
         "Order Block Liquidity reference timeframe is invalid.";

      return(false);
     }

   if(reference.swept_side !=
         FTS_LIQUIDITY_BUY_SIDE &&
      reference.swept_side !=
         FTS_LIQUIDITY_SELL_SIDE)
     {
      error_message =
         "Order Block Liquidity side is invalid.";

      return(false);
     }

   if(reference.event_type !=
         FTS_LIQUIDITY_EVENT_SWEEP &&
      reference.event_type !=
         FTS_LIQUIDITY_EVENT_GRAB &&
      reference.event_type !=
         FTS_LIQUIDITY_EVENT_BREAKOUT)
     {
      error_message =
         "Order Block Liquidity event must be a sweep, grab, or breakout.";

      return(false);
     }

   if(!MathIsValidNumber(
         reference.pool_level) ||
      !MathIsValidNumber(
         reference.penetration_price) ||
      !MathIsValidNumber(
         reference.rejection_close))
     {
      error_message =
         "Order Block Liquidity reference contains a non-finite price.";

      return(false);
     }

   if(reference.pool_level <= 0.0 ||
      reference.penetration_price <= 0.0 ||
      reference.rejection_close <= 0.0)
     {
      error_message =
         "Order Block Liquidity prices must be positive.";

      return(false);
     }

   if(!reference.HasCompleteProvenance())
     {
      error_message =
         "Order Block Liquidity reference does not contain complete immutable provenance.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Order Block origin candle.                              |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockOrigin(
   SFTSOrderBlockOrigin &origin,
   string               &error_message)
  {
   error_message =
      "";

   if(!origin.valid)
     {
      error_message =
         "Order Block origin is not marked valid.";

      return(false);
     }

   if(!origin.closed_bar)
     {
      error_message =
         "Order Block origin must be a closed bar.";

      return(false);
     }

   if(origin.candle_time <= 0)
     {
      error_message =
         "Order Block origin time is invalid.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         origin.timeframe))
     {
      error_message =
         "Order Block origin timeframe is invalid.";

      return(false);
     }

   if(origin.candle_shift < 1)
     {
      error_message =
         "Order Block origin must reference a closed-bar shift.";

      return(false);
     }

   if(origin.block_direction !=
         FTS_ORDER_BLOCK_BULLISH &&
      origin.block_direction !=
         FTS_ORDER_BLOCK_BEARISH)
     {
      error_message =
         "Order Block origin direction is invalid.";

      return(false);
     }

   if(origin.source_type ==
      FTS_ORDER_BLOCK_SOURCE_NONE)
     {
      error_message =
         "Order Block origin source type is undefined.";

      return(false);
     }

   if(!MathIsValidNumber(origin.open) ||
      !MathIsValidNumber(origin.high) ||
      !MathIsValidNumber(origin.low) ||
      !MathIsValidNumber(origin.close))
     {
      error_message =
         "Order Block origin contains a non-finite OHLC value.";

      return(false);
     }

   if(origin.open <= 0.0 ||
      origin.high <= 0.0 ||
      origin.low <= 0.0 ||
      origin.close <= 0.0)
     {
      error_message =
         "Order Block origin OHLC values must be positive.";

      return(false);
     }

   if(origin.high < origin.low ||
      origin.high < origin.open ||
      origin.high < origin.close ||
      origin.low > origin.open ||
      origin.low > origin.close)
     {
      error_message =
         "Order Block origin OHLC geometry is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         origin.candle_range) ||
      origin.candle_range <= 0.0)
     {
      error_message =
         "Order Block origin range must be positive.";

      return(false);
     }

   if(!MathIsValidNumber(
         origin.candle_body) ||
      origin.candle_body < 0.0 ||
      origin.candle_body >
         origin.candle_range)
     {
      error_message =
         "Order Block origin body is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         origin.body_ratio) ||
      origin.body_ratio < 0.0 ||
      origin.body_ratio > 1.0)
     {
      error_message =
         "Order Block origin body ratio must be between 0 and 1.";

      return(false);
     }

   const int candle_direction_flags =
      (origin.bearish_candle ? 1 : 0)+
      (origin.bullish_candle ? 1 : 0)+
      (origin.neutral_candle ? 1 : 0);

   if(candle_direction_flags != 1)
     {
      error_message =
         "Order Block origin must have exactly one candle-direction classification.";

      return(false);
     }

   if(origin.block_direction ==
         FTS_ORDER_BLOCK_BULLISH &&
      origin.bullish_candle &&
      origin.source_type ==
         FTS_ORDER_BLOCK_LAST_OPPOSING_CANDLE)
     {
      error_message =
         "Bullish last-opposing-candle Order Block cannot originate from a bullish candle.";

      return(false);
     }

   if(origin.block_direction ==
         FTS_ORDER_BLOCK_BEARISH &&
      origin.bearish_candle &&
      origin.source_type ==
         FTS_ORDER_BLOCK_LAST_OPPOSING_CANDLE)
     {
      error_message =
         "Bearish last-opposing-candle Order Block cannot originate from a bearish candle.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate displacement evidence.                                  |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockDisplacement(
   SFTSOrderBlockDisplacement &displacement,
   string                     &error_message)
  {
   error_message =
      "";

   if(!displacement.valid)
     {
      error_message =
         "Order Block displacement is not marked valid.";

      return(false);
     }

   if(displacement.direction !=
         FTS_ORDER_BLOCK_BULLISH &&
      displacement.direction !=
         FTS_ORDER_BLOCK_BEARISH)
     {
      error_message =
         "Order Block displacement direction is invalid.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         displacement.timeframe))
     {
      error_message =
         "Order Block displacement timeframe is invalid.";

      return(false);
     }

   if(displacement.start_time <= 0 ||
      displacement.end_time <= 0 ||
      displacement.end_time <
         displacement.start_time)
     {
      error_message =
         "Order Block displacement timestamps are invalid.";

      return(false);
     }

   if(displacement.start_shift < 1 ||
      displacement.end_shift < 1)
     {
      error_message =
         "Order Block displacement must reference closed bars.";

      return(false);
     }

   if(displacement.bar_count < 1)
     {
      error_message =
         "Order Block displacement bar count must be positive.";

      return(false);
     }

   if(!MathIsValidNumber(
         displacement.start_price) ||
      !MathIsValidNumber(
         displacement.end_price) ||
      !MathIsValidNumber(
         displacement.highest_price) ||
      !MathIsValidNumber(
         displacement.lowest_price))
     {
      error_message =
         "Order Block displacement contains a non-finite price.";

      return(false);
     }

   if(displacement.start_price <= 0.0 ||
      displacement.end_price <= 0.0 ||
      displacement.highest_price <= 0.0 ||
      displacement.lowest_price <= 0.0)
     {
      error_message =
         "Order Block displacement prices must be positive.";

      return(false);
     }

   if(displacement.highest_price <
      displacement.lowest_price)
     {
      error_message =
         "Order Block displacement high is below its low.";

      return(false);
     }

   if(!MathIsValidNumber(
         displacement.displacement_distance) ||
      displacement.displacement_distance <= 0.0)
     {
      error_message =
         "Order Block displacement distance must be positive.";

      return(false);
     }

   if(!MathIsValidNumber(
         displacement.displacement_points) ||
      displacement.displacement_points <= 0.0)
     {
      error_message =
         "Order Block displacement points must be positive.";

      return(false);
     }

   if(!MathIsValidNumber(
         displacement.aggregate_body_ratio) ||
      displacement.aggregate_body_ratio < 0.0 ||
      displacement.aggregate_body_ratio > 1.0)
     {
      error_message =
         "Order Block displacement body ratio must be between 0 and 1.";

      return(false);
     }

   if(displacement.atr_confirmed)
     {
      if(!MathIsValidNumber(
            displacement.atr_value) ||
         displacement.atr_value <= 0.0 ||
         !MathIsValidNumber(
            displacement.atr_ratio) ||
         displacement.atr_ratio <= 0.0)
        {
         error_message =
            "ATR-confirmed displacement contains invalid ATR evidence.";

         return(false);
        }
     }

   if(!displacement.impulsive)
     {
      error_message =
         "Order Block displacement is not marked impulsive.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one complete Order Block.                               |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlock(
   SFTSOrderBlock &block,
   string         &error_message)
  {
   error_message =
      "";

   if(!block.valid)
     {
      error_message =
         "Order Block is not marked valid.";

      return(false);
     }

   if(block.order_block_id == 0)
     {
      error_message =
         "Order Block identifier is invalid.";

      return(false);
     }

   if(StringLen(
         block.symbol) == 0)
     {
      error_message =
         "Order Block symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         block.timeframe))
     {
      error_message =
         "Order Block timeframe is invalid.";

      return(false);
     }

   if(block.direction !=
         FTS_ORDER_BLOCK_BULLISH &&
      block.direction !=
         FTS_ORDER_BLOCK_BEARISH)
     {
      error_message =
         "Order Block direction is invalid.";

      return(false);
     }

   if(block.scope !=
         FTS_ORDER_BLOCK_INTERNAL &&
      block.scope !=
         FTS_ORDER_BLOCK_EXTERNAL)
     {
      error_message =
         "Order Block scope is invalid.";

      return(false);
     }

   if(block.block_class ==
      FTS_ORDER_BLOCK_CLASS_UNKNOWN)
     {
      error_message =
         "Order Block class is undefined.";

      return(false);
     }

   if(block.source_type ==
      FTS_ORDER_BLOCK_SOURCE_NONE)
     {
      error_message =
         "Order Block source type is undefined.";

      return(false);
     }

   if(block.state ==
      FTS_ORDER_BLOCK_UNINITIALIZED)
     {
      error_message =
         "Order Block state is uninitialized.";

      return(false);
     }

   string origin_error =
      "";

   if(!FTSValidateOrderBlockOrigin(
         block.origin,
         origin_error))
     {
      error_message =
         StringFormat(
            "Order Block origin is invalid: %s",
            origin_error);

      return(false);
     }

   if(block.origin.block_direction !=
      block.direction)
     {
      error_message =
         "Order Block direction does not match its origin.";

      return(false);
     }

   if(block.origin.timeframe !=
      block.timeframe)
     {
      error_message =
         "Order Block timeframe does not match its origin.";

      return(false);
     }

   if(block.displacement_confirmed)
     {
      string displacement_error =
         "";

      if(!FTSValidateOrderBlockDisplacement(
            block.displacement,
            displacement_error))
        {
         error_message =
            StringFormat(
               "Order Block displacement is invalid: %s",
               displacement_error);

         return(false);
        }

      if(block.displacement.direction !=
         block.direction)
        {
         error_message =
            "Order Block displacement direction does not match the block.";

         return(false);
        }
     }

   if(block.structure_confirmed)
     {
      string structure_error =
         "";

      if(!FTSValidateOrderBlockStructureReference(
            block.structure_reference,
            structure_error))
        {
         error_message =
            StringFormat(
               "Order Block structure reference is invalid: %s",
               structure_error);

         return(false);
        }
     }

   if(block.liquidity_confirmed)
     {
      string liquidity_error =
         "";

      if(!FTSValidateOrderBlockLiquidityReference(
            block.liquidity_reference,
            liquidity_error))
        {
         error_message =
            StringFormat(
               "Order Block liquidity reference is invalid: %s",
               liquidity_error);

         return(false);
        }
     }

   if(block.execution_refined)
     {
      if(block.execution_start_time<=0 ||
         block.execution_end_time<block.execution_start_time ||
         block.execution_bar_count<=0)
        {
         error_message =
            "Refined Order Block executable-zone time contract is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(block.execution_low) ||
         !MathIsValidNumber(block.execution_high) ||
         !MathIsValidNumber(block.execution_overlap_ratio) ||
         !MathIsValidNumber(block.execution_drift_ratio) ||
         !MathIsValidNumber(block.compression_ratio) ||
         !MathIsValidNumber(block.refinement_percent) ||
         block.execution_low<=0.0 ||
         block.execution_high<=block.execution_low ||
         block.execution_low<block.base_low-0.0000001 ||
         block.execution_high>block.base_high+0.0000001 ||
         block.execution_overlap_ratio<0.0 ||
         block.execution_overlap_ratio>1.0 ||
         block.execution_drift_ratio<0.0 ||
         block.compression_ratio<=0.0 ||
         block.compression_ratio>1.0000001 ||
         block.refinement_percent<0.0 ||
         block.refinement_percent>100.0)
        {
         error_message =
            "Refined Order Block executable-zone geometry is invalid.";

         return(false);
        }
     }

   if(!MathIsValidNumber(block.zone_low) ||
      !MathIsValidNumber(block.zone_high) ||
      !MathIsValidNumber(block.proximal_level) ||
      !MathIsValidNumber(block.distal_level) ||
      !MathIsValidNumber(block.midpoint) ||
      !MathIsValidNumber(block.invalidation_level) ||
      !MathIsValidNumber(block.zone_width))
     {
      error_message =
         "Order Block contains a non-finite zone value.";

      return(false);
     }

   if(block.zone_low <= 0.0 ||
      block.zone_high <= 0.0 ||
      block.proximal_level <= 0.0 ||
      block.distal_level <= 0.0 ||
      block.midpoint <= 0.0 ||
      block.invalidation_level <= 0.0)
     {
      error_message =
         "Order Block zone prices must be positive.";

      return(false);
     }

   if(block.zone_low >=
      block.zone_high)
     {
      error_message =
         "Order Block zone lower boundary must be below upper boundary.";

      return(false);
     }

   if(block.proximal_level <
         block.zone_low ||
      block.proximal_level >
         block.zone_high)
     {
      error_message =
         "Order Block proximal level lies outside the zone.";

      return(false);
     }

   if(block.distal_level <
         block.zone_low ||
      block.distal_level >
         block.zone_high)
     {
      error_message =
         "Order Block distal level lies outside the zone.";

      return(false);
     }

   if(block.midpoint <
         block.zone_low ||
      block.midpoint >
         block.zone_high)
     {
      error_message =
         "Order Block midpoint lies outside the zone.";

      return(false);
     }

   const double calculated_width =
      block.zone_high-
      block.zone_low;

   if(MathAbs(
         calculated_width-
         block.zone_width) >
      0.0000001)
     {
      error_message =
         "Order Block stored zone width is inconsistent.";

      return(false);
     }

   if(block.direction ==
         FTS_ORDER_BLOCK_BULLISH &&
      block.distal_level >
         block.proximal_level)
     {
      error_message =
         "Bullish Order Block distal level must not exceed proximal level.";

      return(false);
     }

   if(block.direction ==
         FTS_ORDER_BLOCK_BEARISH &&
      block.distal_level <
         block.proximal_level)
     {
      error_message =
         "Bearish Order Block distal level must not be below proximal level.";

      return(false);
     }

   if(block.age_bars < 0 ||
      block.touch_count < 0 ||
      block.mitigation_count < 0)
     {
      error_message =
         "Order Block contains a negative counter.";

      return(false);
     }

   if(!MathIsValidNumber(
         block.mitigation_percent) ||
      block.mitigation_percent < 0.0 ||
      block.mitigation_percent > 100.0)
     {
      error_message =
         "Order Block mitigation percentage must be between 0 and 100.";

      return(false);
     }

   if(!MathIsValidNumber(
         block.score) ||
      block.score <
         FTS_ORDER_BLOCK_SCORE_MIN ||
      block.score >
         FTS_ORDER_BLOCK_SCORE_MAX)
     {
      error_message =
         "Order Block score lies outside the valid range.";

      return(false);
     }

   if(block.active &&
      block.IsTerminal())
     {
      error_message =
         "Terminal Order Block is incorrectly marked active.";

      return(false);
     }

   if(block.mitigated &&
      block.mitigation_percent <= 0.0)
     {
      error_message =
         "Mitigated Order Block has no mitigation depth.";

      return(false);
     }

   if(block.fully_mitigated &&
      block.mitigation_percent < 100.0 &&
      block.state !=
         FTS_ORDER_BLOCK_FULLY_MITIGATED)
     {
      error_message =
         "Fully mitigated Order Block has inconsistent mitigation state.";

      return(false);
     }

   if(block.invalidated &&
      block.invalidation_time <= 0)
     {
      error_message =
         "Invalidated Order Block has no invalidation time.";

      return(false);
     }

   if(block.archived &&
      block.archival_time <= 0)
     {
      error_message =
         "Archived Order Block has no archival time.";

      return(false);
     }

   if(block.expired &&
      block.expiry_time <= 0)
     {
      error_message =
         "Expired Order Block has no expiry time.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one Order Block lifecycle event.                        |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockEvent(
   SFTSOrderBlockEvent &event,
   string              &error_message)
  {
   error_message =
      "";

   if(!event.valid)
     {
      error_message =
         "Order Block event is not marked valid.";

      return(false);
     }

   if(!event.confirmed)
     {
      error_message =
         "Order Block event is not confirmed.";

      return(false);
     }

   if(event.event_id == 0 ||
      event.order_block_id == 0)
     {
      error_message =
         "Order Block event identifiers are invalid.";

      return(false);
     }

   if(StringLen(
         event.symbol) == 0)
     {
      error_message =
         "Order Block event symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         event.timeframe))
     {
      error_message =
         "Order Block event timeframe is invalid.";

      return(false);
     }

   if(event.event_type ==
      FTS_ORDER_BLOCK_EVENT_NONE)
     {
      error_message =
         "Order Block event type is undefined.";

      return(false);
     }

   if(event.event_time <= 0)
     {
      error_message =
         "Order Block event time is invalid.";

      return(false);
     }

   if(event.event_bar_shift < 1)
     {
      error_message =
         "Order Block event must reference a closed bar.";

      return(false);
     }

   if(!MathIsValidNumber(
         event.event_price) ||
      event.event_price <= 0.0)
     {
      error_message =
         "Order Block event price is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         event.zone_penetration) ||
      event.zone_penetration < 0.0)
     {
      error_message =
         "Order Block event penetration is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         event.mitigation_percent) ||
      event.mitigation_percent < 0.0 ||
      event.mitigation_percent > 100.0)
     {
      error_message =
         "Order Block event mitigation percentage is invalid.";

      return(false);
     }

   if(event.previous_state ==
         FTS_ORDER_BLOCK_UNINITIALIZED &&
      event.event_type !=
         FTS_ORDER_BLOCK_EVENT_CANDIDATE_CREATED)
     {
      error_message =
         "Only candidate creation may originate from uninitialized state.";

      return(false);
     }

   if(event.resulting_state ==
      FTS_ORDER_BLOCK_UNINITIALIZED)
     {
      error_message =
         "Order Block event cannot result in an uninitialized state.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable Order Block text.                                |
//+------------------------------------------------------------------+
string FTSOrderBlockToString(
   SFTSOrderBlock &block)
  {
   return(
      StringFormat(
         "id=%I64u symbol=%s timeframe=%s direction=%s scope=%s "
         "class=%s source=%s state=%s strength=%s "
         "zone_low=%.10f zone_high=%.10f proximal=%.10f "
         "distal=%.10f midpoint=%.10f score=%.2f "
         "mitigation=%.2f age=%d touches=%d structure=%s "
         "liquidity=%s displacement=%s active=%s valid=%s",
         block.order_block_id,
         block.symbol,
         EnumToString(
            block.timeframe),
         FTSOrderBlockDirectionToString(
            block.direction),
         FTSOrderBlockScopeToString(
            block.scope),
         FTSOrderBlockClassToString(
            block.block_class),
         FTSOrderBlockSourceTypeToString(
            block.source_type),
         FTSOrderBlockStateToString(
            block.state),
         FTSOrderBlockStrengthToString(
            block.strength),
         block.zone_low,
         block.zone_high,
         block.proximal_level,
         block.distal_level,
         block.midpoint,
         block.score,
         block.mitigation_percent,
         block.age_bars,
         block.touch_count,
         block.structure_confirmed ?
            "true" :
            "false",
         block.liquidity_confirmed ?
            "true" :
            "false",
         block.displacement_confirmed ?
            "true" :
            "false",
         block.active ?
            "true" :
            "false",
         block.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Return readable Order Block event text.                          |
//+------------------------------------------------------------------+
string FTSOrderBlockEventToString(
   SFTSOrderBlockEvent &event)
  {
   return(
      StringFormat(
         "event_id=%I64u block_id=%I64u symbol=%s timeframe=%s "
         "type=%s previous=%s resulting=%s time=%s shift=%d "
         "price=%.10f penetration=%.10f mitigation=%.2f "
         "confirmed=%s valid=%s reason=%s",
         event.event_id,
         event.order_block_id,
         event.symbol,
         EnumToString(
            event.timeframe),
         FTSOrderBlockEventTypeToString(
            event.event_type),
         FTSOrderBlockStateToString(
            event.previous_state),
         FTSOrderBlockStateToString(
            event.resulting_state),
         TimeToString(
            event.event_time,
            TIME_DATE|TIME_SECONDS),
         event.event_bar_shift,
         event.event_price,
         event.zone_penetration,
         event.mitigation_percent,
         event.confirmed ?
            "true" :
            "false",
         event.valid ?
            "true" :
            "false",
         event.reason));
  }
  
  //+------------------------------------------------------------------+
//| Result of one Order Block candidate-detection scan.              |
//+------------------------------------------------------------------+
struct SFTSOrderBlockCandidateDetectionResult
  {
   SFTSOrderBlock candidates[];

   string        symbol;
   ENUM_TIMEFRAMES timeframe;

   int           input_bar_count;
   int           input_structure_break_count;

   int           evaluated_structure_break_count;
   int           located_break_bar_count;
   int           origin_search_attempt_count;

   int           detected_candidate_count;
   int           bullish_candidate_count;
   int           bearish_candidate_count;

   int           internal_candidate_count;
   int           external_candidate_count;

   int           continuation_candidate_count;
   int           reversal_candidate_count;

   int           rejected_direction_count;
   int           rejected_scope_count;
   int           rejected_class_count;
   int           rejected_origin_count;
   int           rejected_displacement_count;
   int           duplicate_rejection_count;

   double        point_size;
   double        tick_size;
   double        zone_padding_price;
   double        invalidation_buffer_price;

   datetime      first_candidate_time;
   datetime      last_candidate_time;
   datetime      scan_time;

   bool          atr_input_supplied;
   bool          input_valid;
   bool          succeeded;
   bool          valid;

   string        error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         candidates);

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      input_bar_count =
         0;

      input_structure_break_count =
         0;

      evaluated_structure_break_count =
         0;

      located_break_bar_count =
         0;

      origin_search_attempt_count =
         0;

      detected_candidate_count =
         0;

      bullish_candidate_count =
         0;

      bearish_candidate_count =
         0;

      internal_candidate_count =
         0;

      external_candidate_count =
         0;

      continuation_candidate_count =
         0;

      reversal_candidate_count =
         0;

      rejected_direction_count =
         0;

      rejected_scope_count =
         0;

      rejected_class_count =
         0;

      rejected_origin_count =
         0;

      rejected_displacement_count =
         0;

      duplicate_rejection_count =
         0;

      point_size =
         0.0;

      tick_size =
         0.0;

      zone_padding_price =
         0.0;

      invalidation_buffer_price =
         0.0;

      first_candidate_time =
         0;

      last_candidate_time =
         0;

      scan_time =
         0;

      atr_input_supplied =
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
   //| Return whether one candidate exists.                            |
   //+------------------------------------------------------------------+
   bool HasCandidate(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < detected_candidate_count &&
         index < ArraySize(
            candidates));
     }
  };

//+------------------------------------------------------------------+
//| Validate complete candidate-detection result.                    |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockCandidateDetectionResult(
   SFTSOrderBlockCandidateDetectionResult &result,
   string                                 &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Order Block candidate detection did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Order Block candidate result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Order Block candidate input is invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Order Block candidate result symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Order Block candidate result timeframe is invalid.";

      return(false);
     }

   if(result.input_bar_count <= 0 ||
      result.input_structure_break_count <= 0 ||
      result.evaluated_structure_break_count < 0 ||
      result.located_break_bar_count < 0 ||
      result.origin_search_attempt_count < 0 ||
      result.detected_candidate_count < 0 ||
      result.bullish_candidate_count < 0 ||
      result.bearish_candidate_count < 0 ||
      result.internal_candidate_count < 0 ||
      result.external_candidate_count < 0 ||
      result.continuation_candidate_count < 0 ||
      result.reversal_candidate_count < 0 ||
      result.rejected_direction_count < 0 ||
      result.rejected_scope_count < 0 ||
      result.rejected_class_count < 0 ||
      result.rejected_origin_count < 0 ||
      result.rejected_displacement_count < 0 ||
      result.duplicate_rejection_count < 0)
     {
      error_message =
         "Order Block candidate result contains an invalid counter.";

      return(false);
     }

   if(result.evaluated_structure_break_count >
      result.input_structure_break_count)
     {
      error_message =
         "Evaluated structure-break count exceeds input count.";

      return(false);
     }

   if(result.located_break_bar_count >
      result.evaluated_structure_break_count)
     {
      error_message =
         "Located break-bar count exceeds evaluated structure breaks.";

      return(false);
     }

   if(result.detected_candidate_count !=
      ArraySize(
         result.candidates))
     {
      error_message =
         StringFormat(
            "Order Block candidate count mismatch: recorded=%d array=%d.",
            result.detected_candidate_count,
            ArraySize(
               result.candidates));

      return(false);
     }

   if(result.detected_candidate_count !=
      result.bullish_candidate_count+
      result.bearish_candidate_count)
     {
      error_message =
         "Bullish and bearish candidate totals do not equal all candidates.";

      return(false);
     }

   if(result.detected_candidate_count !=
      result.internal_candidate_count+
      result.external_candidate_count)
     {
      error_message =
         "Internal and external candidate totals do not equal all candidates.";

      return(false);
     }

   if(result.detected_candidate_count !=
      result.continuation_candidate_count+
      result.reversal_candidate_count)
     {
      error_message =
         "Continuation and reversal candidate totals do not equal all candidates.";

      return(false);
     }

   if(result.detected_candidate_count >
      FTS_MAX_ORDER_BLOCKS)
     {
      error_message =
         "Order Block candidate result exceeds capacity.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.point_size) ||
      result.point_size <= 0.0)
     {
      error_message =
         "Order Block candidate point size is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.tick_size) ||
      result.tick_size <= 0.0)
     {
      error_message =
         "Order Block candidate tick size is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.zone_padding_price) ||
      result.zone_padding_price < 0.0)
     {
      error_message =
         "Order Block candidate zone padding is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.invalidation_buffer_price) ||
      result.invalidation_buffer_price < 0.0)
     {
      error_message =
         "Order Block candidate invalidation buffer is invalid.";

      return(false);
     }

   datetime previous_candidate_time =
      0;

   for(int i = 0;
       i < result.detected_candidate_count;
       i++)
     {
      string block_error =
         "";

      if(!FTSValidateOrderBlock(
            result.candidates[i],
            block_error))
        {
         error_message =
            StringFormat(
               "Order Block candidate %d is invalid: %s",
               i,
               block_error);

         return(false);
        }

      if(result.candidates[i].symbol !=
         result.symbol)
        {
         error_message =
            StringFormat(
               "Order Block candidate %d has a mismatched symbol.",
               i);

         return(false);
        }

      if(result.candidates[i].timeframe !=
         result.timeframe)
        {
         error_message =
            StringFormat(
               "Order Block candidate %d has a mismatched timeframe.",
               i);

         return(false);
        }

      if(result.candidates[i].state !=
         FTS_ORDER_BLOCK_CANDIDATE)
        {
         error_message =
            StringFormat(
               "Order Block candidate %d is not in candidate state.",
               i);

         return(false);
        }

      if(result.candidates[i].active)
        {
         error_message =
            StringFormat(
               "Order Block candidate %d is incorrectly active.",
               i);

         return(false);
        }

      if(i > 0 &&
         result.candidates[i].candidate_time <
            previous_candidate_time)
        {
         error_message =
            "Order Block candidates are not chronological.";

         return(false);
        }

      previous_candidate_time =
         result.candidates[i].candidate_time;
     }

   if(result.detected_candidate_count > 0)
     {
      if(result.first_candidate_time !=
            result.candidates[0].candidate_time ||
         result.last_candidate_time !=
            result.candidates[
               result.detected_candidate_count-1].candidate_time)
        {
         error_message =
            "Order Block candidate boundary timestamps are inconsistent.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable candidate-detection summary.                     |
//+------------------------------------------------------------------+
string FTSOrderBlockCandidateDetectionResultToString(
   SFTSOrderBlockCandidateDetectionResult &result)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s bars=%d breaks=%d evaluated=%d "
         "located_break_bars=%d origin_attempts=%d candidates=%d "
         "bullish=%d bearish=%d internal=%d external=%d "
         "continuation=%d reversal=%d rejected_direction=%d "
         "rejected_scope=%d rejected_class=%d rejected_origin=%d "
         "rejected_displacement=%d duplicates=%d point=%.10f "
         "tick=%.10f padding=%.10f invalidation_buffer=%.10f valid=%s",
         result.symbol,
         EnumToString(
            result.timeframe),
         result.input_bar_count,
         result.input_structure_break_count,
         result.evaluated_structure_break_count,
         result.located_break_bar_count,
         result.origin_search_attempt_count,
         result.detected_candidate_count,
         result.bullish_candidate_count,
         result.bearish_candidate_count,
         result.internal_candidate_count,
         result.external_candidate_count,
         result.continuation_candidate_count,
         result.reversal_candidate_count,
         result.rejected_direction_count,
         result.rejected_scope_count,
         result.rejected_class_count,
         result.rejected_origin_count,
         result.rejected_displacement_count,
         result.duplicate_rejection_count,
         result.point_size,
         result.tick_size,
         result.zone_padding_price,
         result.invalidation_buffer_price,
         result.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Institutional Order Block candidate detector.                   |
//+------------------------------------------------------------------+
class CFTSOrderBlockCandidateDetector
  {
private:
   string                         m_symbol;

   SFTSOrderBlockEngineConfig     m_config;

   double                         m_point_size;
   double                         m_tick_size;
   double                         m_zone_padding_price;
   double                         m_invalidation_buffer_price;

   ulong                          m_next_candidate_id;

   int                            m_selected_base_oldest_index;
   int                            m_selected_base_newest_index;
   int                            m_selected_base_bar_count;
   double                         m_selected_base_low;
   double                         m_selected_base_high;
   double                         m_selected_base_overlap;
   double                         m_selected_base_drift;
   bool                           m_selected_base_valid;

   bool                           m_initialized;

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
   //| Normalize price to symbol tick grid.                            |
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
   //| Validate closed bars and structural-break history.              |
   //+------------------------------------------------------------------+
   bool ValidateInputs(
      SFTSTimeframeBar        &bars[],
      const int                bar_count,
      SFTSStructureBreakEvent &structure_breaks[],
      const int                structure_break_count,
      double                  &atr_values[],
      const int                atr_count,
      ENUM_TIMEFRAMES         &timeframe,
      string                  &error_message)
     {
      timeframe =
         PERIOD_CURRENT;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Order Block candidate detector is not initialized.";

         return(false);
        }

      if(bar_count <= 0 ||
         bar_count >
            ArraySize(
               bars))
        {
         error_message =
            "Order Block detector received an invalid bar count.";

         return(false);
        }

      if(structure_break_count <= 0 ||
         structure_break_count >
            ArraySize(
               structure_breaks))
        {
         error_message =
            "Order Block detector received an invalid structure-break count.";

         return(false);
        }

      if(atr_count < 0 ||
         atr_count >
            ArraySize(
               atr_values))
        {
         error_message =
            "Order Block detector received an invalid ATR count.";

         return(false);
        }

      if(atr_count > 0 &&
         atr_count < bar_count)
        {
         error_message =
            "Order Block ATR input does not cover all supplied bars.";

         return(false);
        }

      timeframe =
         bars[0].timeframe;

      if(!FTSIsValidTimeframe(
            timeframe))
        {
         error_message =
            "Order Block candidate timeframe is invalid.";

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
                  "Order Block input bar %d is invalid: %s",
                  i,
                  bar_error);

            return(false);
           }

         if(bars[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Order Block bars contain a mismatched symbol at index %d.",
                  i);

            return(false);
           }

         if(bars[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Order Block bars contain mixed timeframes at index %d.",
                  i);

            return(false);
           }

         if(i < bar_count-1)
           {
            if(bars[i].open_time <=
               bars[i+1].open_time)
              {
               error_message =
                  StringFormat(
                     "Order Block bars are not descending by time at indexes %d and %d.",
                     i,
                     i+1);

               return(false);
              }

            if(bars[i].shift >=
               bars[i+1].shift)
              {
               error_message =
                  StringFormat(
                     "Order Block bar shifts are not increasing with age at indexes %d and %d.",
                     i,
                     i+1);

               return(false);
              }
           }

         if(atr_count > 0)
           {
            if(!MathIsValidNumber(
                  atr_values[i]) ||
               atr_values[i] <= 0.0)
              {
               error_message =
                  StringFormat(
                     "Order Block ATR value %d is invalid.",
                     i);

               return(false);
              }
           }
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
                  "Order Block structure break %d is invalid: %s",
                  i,
                  break_error);

            return(false);
           }

         if(structure_breaks[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Order Block structure history contains a mismatched symbol at index %d.",
                  i);

            return(false);
           }

         if(structure_breaks[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Order Block structure history contains a mismatched timeframe at index %d.",
                  i);

            return(false);
           }

         if(i > 0 &&
            structure_breaks[i].break_time <
               previous_break_time)
           {
            error_message =
               "Order Block structure-break history is not chronological.";

            return(false);
           }

         previous_break_time =
            structure_breaks[i].break_time;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Convert structural-break direction to Order Block direction.    |
   //+------------------------------------------------------------------+
   ENUM_FTS_ORDER_BLOCK_DIRECTION ResolveDirection(
      const SFTSStructureBreakEvent &structure_break)
     {
      if(structure_break.direction ==
         FTS_BREAK_DIRECTION_BULLISH)
         return(
            FTS_ORDER_BLOCK_BULLISH);

      if(structure_break.direction ==
         FTS_BREAK_DIRECTION_BEARISH)
         return(
            FTS_ORDER_BLOCK_BEARISH);

      return(
         FTS_ORDER_BLOCK_DIRECTION_NONE);
     }

   //+------------------------------------------------------------------+
   //| Resolve continuation or reversal class.                         |
   //+------------------------------------------------------------------+
   ENUM_FTS_ORDER_BLOCK_CLASS ResolveClass(
      const SFTSStructureBreakEvent &structure_break)
     {
      if(structure_break.break_type ==
         FTS_BREAK_CHOCH)
         return(
            FTS_ORDER_BLOCK_REVERSAL);

      if(structure_break.break_type ==
         FTS_BREAK_BOS)
         return(
            FTS_ORDER_BLOCK_CONTINUATION);

      return(
         FTS_ORDER_BLOCK_CLASS_UNKNOWN);
     }

   //+------------------------------------------------------------------+
   //| Resolve internal or external scope.                             |
   //+------------------------------------------------------------------+
   ENUM_FTS_ORDER_BLOCK_SCOPE ResolveScope(
      const SFTSStructureBreakEvent &structure_break)
     {
      const ENUM_FTS_STRUCTURE_CLASSIFICATION classification =
         structure_break.broken_swing.classification;

      if(classification ==
            FTS_STRUCTURE_HH ||
         classification ==
            FTS_STRUCTURE_LL ||
         classification ==
            FTS_STRUCTURE_EQUAL_HIGH ||
         classification ==
            FTS_STRUCTURE_EQUAL_LOW)
         return(
            FTS_ORDER_BLOCK_EXTERNAL);

      return(
         FTS_ORDER_BLOCK_INTERNAL);
     }

   //+------------------------------------------------------------------+
   //| Return whether configured direction is enabled.                 |
   //+------------------------------------------------------------------+
   bool IsDirectionEnabled(
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction)
     {
      if(direction ==
         FTS_ORDER_BLOCK_BULLISH)
         return(
            m_config.detect_bullish_blocks);

      if(direction ==
         FTS_ORDER_BLOCK_BEARISH)
         return(
            m_config.detect_bearish_blocks);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether configured scope is enabled.                     |
   //+------------------------------------------------------------------+
   bool IsScopeEnabled(
      const ENUM_FTS_ORDER_BLOCK_SCOPE scope)
     {
      if(scope ==
         FTS_ORDER_BLOCK_INTERNAL)
         return(
            m_config.detect_internal_blocks);

      if(scope ==
         FTS_ORDER_BLOCK_EXTERNAL)
         return(
            m_config.detect_external_blocks);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether configured block class is enabled.               |
   //+------------------------------------------------------------------+
   bool IsClassEnabled(
      const ENUM_FTS_ORDER_BLOCK_CLASS block_class)
     {
      if(block_class ==
         FTS_ORDER_BLOCK_CONTINUATION)
         return(
            m_config.detect_continuation_blocks);

      if(block_class ==
         FTS_ORDER_BLOCK_REVERSAL)
         return(
            m_config.detect_reversal_blocks);

      if(block_class ==
         FTS_ORDER_BLOCK_BREAKER)
         return(
            m_config.detect_breaker_blocks);

      if(block_class ==
         FTS_ORDER_BLOCK_MITIGATION)
         return(
            m_config.detect_mitigation_blocks);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Locate the bar that contains the structural break.              |
   //+------------------------------------------------------------------+
   int FindBreakBarIndex(
      SFTSTimeframeBar              &bars[],
      const int                      bar_count,
      const SFTSStructureBreakEvent &structure_break)
     {
      for(int i = 0;
          i < bar_count;
          i++)
        {
         if(bars[i].open_time ==
            structure_break.break_time)
            return(i);

         if(structure_break.break_bar_shift > 0 &&
            bars[i].shift ==
               structure_break.break_bar_shift)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Return whether bar is an opposing origin candle.                |
   //+------------------------------------------------------------------+
   bool IsOpposingOriginBar(
      const SFTSTimeframeBar            &bar,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction)
     {
      const double body =
         MathAbs(
            bar.close-
            bar.open);

      const double range =
         bar.high-
         bar.low;

      if(range <= 0.0)
         return(false);

      const bool neutral =
         body <=
         m_point_size;

      if(direction ==
         FTS_ORDER_BLOCK_BULLISH)
        {
         return(
            bar.close <
               bar.open ||
            neutral);
        }

      if(direction ==
         FTS_ORDER_BLOCK_BEARISH)
        {
         return(
            bar.close >
               bar.open ||
            neutral);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Locate final opposing candle older than structural-break bar.   |
   //+------------------------------------------------------------------+
   //+------------------------------------------------------------------+
   //| Measure directional coherence of an origin-to-break impulse.    |
   //+------------------------------------------------------------------+
   bool EvaluateOriginImpulseCandidate(
      SFTSTimeframeBar                   &bars[],
      const int                           bar_count,
      const int                           break_bar_index,
      const int                           origin_bar_index,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      double                             &atr_values[],
      const int                           atr_count,
      double                             &score,
      double                             &directional_ratio,
      double                             &adverse_ratio,
      SFTSOrderBlockDisplacement         &displacement,
      string                             &rejection_reason)
     {
      score=0.0;
      directional_ratio=0.0;
      adverse_ratio=0.0;
      displacement.Reset();
      rejection_reason="";

      if(origin_bar_index<=break_bar_index ||
         origin_bar_index>=bar_count ||
         break_bar_index<0)
        {
         rejection_reason="Invalid origin-to-break indexes.";
         return(false);
        }

      if(!IsOpposingOriginBar(bars[origin_bar_index],direction))
        {
         rejection_reason="Candidate is not an opposing origin candle.";
         return(false);
        }

      // The candle immediately after the origin must begin, or at least
      // participate in, the directional displacement. This prevents a
      // random opposing candle inside pre-break consolidation from being
      // selected merely because it is nearest to the break.
      const int first_impulse_index=origin_bar_index-1;
      if(first_impulse_index<break_bar_index)
        {
         rejection_reason="Origin has no post-origin displacement candle.";
         return(false);
        }

      int directional_bars=0;
      int opposing_bars=0;
      double directional_body=0.0;
      double opposing_body=0.0;
      double maximum_adverse=0.0;
      const double origin_close=bars[origin_bar_index].close;

      for(int i=first_impulse_index;i>=break_bar_index;i--)
        {
         const double body=MathAbs(bars[i].close-bars[i].open);
         const bool aligned=
            (direction==FTS_ORDER_BLOCK_BULLISH && bars[i].close>bars[i].open) ||
            (direction==FTS_ORDER_BLOCK_BEARISH && bars[i].close<bars[i].open);
         const bool opposed=
            (direction==FTS_ORDER_BLOCK_BULLISH && bars[i].close<bars[i].open) ||
            (direction==FTS_ORDER_BLOCK_BEARISH && bars[i].close>bars[i].open);

         if(aligned)
           {
            directional_bars++;
            directional_body+=body;
           }
         else if(opposed)
           {
            opposing_bars++;
            opposing_body+=body;
           }

         double adverse=0.0;
         if(direction==FTS_ORDER_BLOCK_BULLISH)
            adverse=MathMax(0.0,origin_close-bars[i].low);
         else
            adverse=MathMax(0.0,bars[i].high-origin_close);
         maximum_adverse=MathMax(maximum_adverse,adverse);
        }

      const int impulse_bars=origin_bar_index-break_bar_index;
      if(impulse_bars<=0)
        {
         rejection_reason="Impulse contains no bars.";
         return(false);
        }

      directional_ratio=(double)directional_bars/(double)impulse_bars;

      // The first post-origin candle must not be a strong candle against
      // the intended displacement. A neutral candle is allowed because
      // institutional displacement can begin with compression.
      const double first_body=MathAbs(bars[first_impulse_index].close-
                                      bars[first_impulse_index].open);
      const double first_range=MathMax(0.0,bars[first_impulse_index].high-
                                           bars[first_impulse_index].low);
      const bool first_strongly_opposed=
         first_range>0.0 &&
         first_body/first_range>=0.60 &&
         ((direction==FTS_ORDER_BLOCK_BULLISH &&
           bars[first_impulse_index].close<bars[first_impulse_index].open) ||
          (direction==FTS_ORDER_BLOCK_BEARISH &&
           bars[first_impulse_index].close>bars[first_impulse_index].open));

      if(first_strongly_opposed)
        {
         rejection_reason="First post-origin candle strongly opposes displacement.";
         return(false);
        }

      string displacement_error="";
      if(!BuildDisplacement(bars,bar_count,break_bar_index,origin_bar_index,
                            direction,atr_values,atr_count,displacement,
                            displacement_error))
        {
         rejection_reason=displacement_error;
         return(false);
        }

      adverse_ratio=displacement.displacement_distance>0.0 ?
                    maximum_adverse/displacement.displacement_distance : 1.0;

      // Institutional reconstruction score:
      //  - rewards strong, body-supported displacement;
      //  - rewards directional candle dominance;
      //  - penalizes adverse excursion and unnecessarily old origins;
      //  - strongly favors compact impulse legs adjacent to the break.
      const double body_dominance=
         (directional_body+opposing_body)>0.0 ?
         directional_body/(directional_body+opposing_body) : 0.0;
      const double compactness=1.0/(double)impulse_bars;

      score=
         displacement.atr_ratio*35.0+
         displacement.aggregate_body_ratio*25.0+
         directional_ratio*25.0+
         body_dominance*20.0+
         compactness*40.0-
         adverse_ratio*35.0-
         (double)MathMax(0,impulse_bars-6)*2.0;

      // Require minimum directional coherence. This is intentionally
      // modest so valid two-sided displacement legs are not discarded.
      if(directional_ratio<0.40 || body_dominance<0.45)
        {
         rejection_reason=StringFormat(
            "Impulse coherence failed: directional_ratio=%.4f body_dominance=%.4f.",
            directional_ratio,body_dominance);
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reconstruct a bounded accumulation/base around an origin.       |
   //+------------------------------------------------------------------+
   bool EvaluateBaseReconstructionCandidate(
      SFTSTimeframeBar                   &bars[],
      const int                           bar_count,
      const int                           break_bar_index,
      const int                           origin_bar_index,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      double                             &atr_values[],
      const int                           atr_count,
      double                             &final_score,
      int                                &base_oldest_index,
      int                                &base_newest_index,
      int                                &base_bar_count,
      double                             &base_low,
      double                             &base_high,
      double                             &base_overlap_ratio,
      double                             &base_drift_ratio,
      SFTSOrderBlockDisplacement         &displacement,
      string                             &rejection_reason)
     {
      final_score=0.0;
      base_oldest_index=origin_bar_index;
      base_newest_index=origin_bar_index;
      base_bar_count=1;
      base_low=bars[origin_bar_index].low;
      base_high=bars[origin_bar_index].high;
      base_overlap_ratio=1.0;
      base_drift_ratio=0.0;
      displacement.Reset();
      rejection_reason="";

      double impulse_score=0.0;
      double directional_ratio=0.0;
      double adverse_ratio=0.0;
      if(!EvaluateOriginImpulseCandidate(
            bars,bar_count,break_bar_index,origin_bar_index,direction,
            atr_values,atr_count,impulse_score,directional_ratio,
            adverse_ratio,displacement,rejection_reason))
         return(false);

      const int maximum_base_bars=6;
      const double origin_range=MathMax(
         m_point_size,
         bars[origin_bar_index].high-bars[origin_bar_index].low);
      double overlap_sum=1.0;

      // Expand older from the opposing origin while candles continue to
      // overlap the developing base. This reconstructs compression rather
      // than selecting a statistically strong candle in isolation.
      for(int i=origin_bar_index+1;
          i<bar_count &&
          base_bar_count<maximum_base_bars &&
          i<=break_bar_index+m_config.origin_search_bars;
          i++)
        {
         const double candidate_low=bars[i].low;
         const double candidate_high=bars[i].high;
         const double candidate_range=candidate_high-candidate_low;
         if(candidate_range<=0.0)
            break;

         const double current_range=MathMax(m_point_size,base_high-base_low);
         const double overlap_low=MathMax(base_low,candidate_low);
         const double overlap_high=MathMin(base_high,candidate_high);
         const double overlap=MathMax(0.0,overlap_high-overlap_low);
         const double overlap_ratio=overlap/MathMax(m_point_size,
            MathMin(current_range,candidate_range));

         // A valid institutional base must remain spatially compact. A
         // candle that expands far outside the overlap terminates the base.
         if(overlap_ratio<0.30 || candidate_range>origin_range*2.25)
            break;

         base_low=MathMin(base_low,candidate_low);
         base_high=MathMax(base_high,candidate_high);
         base_oldest_index=i;
         base_bar_count++;
         overlap_sum+=overlap_ratio;
        }

      base_overlap_ratio=overlap_sum/(double)base_bar_count;
      const double base_range=MathMax(m_point_size,base_high-base_low);
      const double newest_mid=(bars[base_newest_index].open+
                               bars[base_newest_index].close)*0.5;
      const double oldest_mid=(bars[base_oldest_index].open+
                               bars[base_oldest_index].close)*0.5;
      base_drift_ratio=MathAbs(newest_mid-oldest_mid)/base_range;

      // The post-base impulse must actually leave the reconstructed base
      // before or on the structural break candle.
      double impulse_extreme=(direction==FTS_ORDER_BLOCK_BULLISH ?
                              -1.0e100 : 1.0e100);
      for(int i=origin_bar_index-1;i>=break_bar_index;i--)
        {
         if(direction==FTS_ORDER_BLOCK_BULLISH)
            impulse_extreme=MathMax(impulse_extreme,bars[i].close);
         else
            impulse_extreme=MathMin(impulse_extreme,bars[i].close);
        }

      const double breakout_margin=base_range*0.15;
      const bool departed_base=
         (direction==FTS_ORDER_BLOCK_BULLISH &&
          impulse_extreme>base_high+breakout_margin) ||
         (direction==FTS_ORDER_BLOCK_BEARISH &&
          impulse_extreme<base_low-breakout_margin);

      if(!departed_base)
        {
         rejection_reason="Displacement did not decisively depart the reconstructed base.";
         return(false);
        }

      // A base may be one candle, but multi-candle overlap receives an
      // explicit quality premium. Excessive drift is penalized because it
      // indicates trend continuation rather than accumulation/compression.
      const double multi_bar_bonus=(double)MathMin(base_bar_count,4)*7.5;
      const double overlap_bonus=base_overlap_ratio*30.0;
      const double drift_penalty=base_drift_ratio*30.0;
      const double width_penalty=MathMax(0.0,
         base_range/origin_range-2.0)*10.0;

      final_score=impulse_score+multi_bar_bonus+overlap_bonus-
                  drift_penalty-width_penalty;

      if(base_bar_count>=2 && base_overlap_ratio<0.40)
        {
         rejection_reason=StringFormat(
            "Reconstructed base overlap %.4f is below minimum 0.4000.",
            base_overlap_ratio);
         return(false);
        }

      if(base_drift_ratio>1.25)
        {
         rejection_reason=StringFormat(
            "Reconstructed base drift %.4f exceeds maximum 1.2500.",
            base_drift_ratio);
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reconstruct displacement origin and its preceding base.          |
   //+------------------------------------------------------------------+
   int FindOriginBarIndex(
      SFTSTimeframeBar                   &bars[],
      const int                           bar_count,
      const int                           break_bar_index,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      double                             &atr_values[],
      const int                           atr_count)
     {
      m_selected_base_oldest_index=-1;
      m_selected_base_newest_index=-1;
      m_selected_base_bar_count=0;
      m_selected_base_low=0.0;
      m_selected_base_high=0.0;
      m_selected_base_overlap=0.0;
      m_selected_base_drift=0.0;
      m_selected_base_valid=false;

      if(break_bar_index<0 || break_bar_index>=bar_count)
         return(-1);

      const int oldest_search_index=MathMin(
         bar_count-1,
         break_bar_index+m_config.origin_search_bars);

      int selected_index=-1;
      int evaluated_candidate_count=0;
      int accepted_candidate_count=0;
      int rejected_candidate_count=0;
      int selected_base_oldest=-1;
      int selected_base_newest=-1;
      int selected_base_bars=0;
      double selected_base_low=0.0;
      double selected_base_high=0.0;
      double selected_overlap=0.0;
      double selected_drift=0.0;
      double selected_score=-1.0e100;

      for(int i=break_bar_index+1;i<=oldest_search_index;i++)
        {
         if(!IsOpposingOriginBar(bars[i],direction))
            continue;

         evaluated_candidate_count++;

         double score=0.0;
         int base_oldest=i;
         int base_newest=i;
         int base_bars=1;
         double base_low=bars[i].low;
         double base_high=bars[i].high;
         double base_overlap=1.0;
         double base_drift=0.0;
         SFTSOrderBlockDisplacement displacement;
         displacement.Reset();
         string rejection_reason="";

         const bool accepted=EvaluateBaseReconstructionCandidate(
            bars,bar_count,break_bar_index,i,direction,
            atr_values,atr_count,score,base_oldest,base_newest,
            base_bars,base_low,base_high,base_overlap,base_drift,
            displacement,rejection_reason);

         if(m_config.log_candidates)
           {
            PrintFormat(
               "[Failure_To_Success] OrderBlockBaseReconstruction | candidate_time=%s break_time=%s shift=%d accepted=%s score=%.6f base_start=%s base_end=%s base_bars=%d base_low=%.10f base_high=%.10f overlap=%.4f drift=%.4f impulse_bars=%d atr_ratio=%.4f body_ratio=%.4f reason=%s",
               TimeToString(bars[i].open_time,TIME_DATE|TIME_MINUTES),
               TimeToString(bars[break_bar_index].open_time,TIME_DATE|TIME_MINUTES),
               bars[i].shift,
               accepted?"true":"false",
               score,
               TimeToString(bars[base_oldest].open_time,TIME_DATE|TIME_MINUTES),
               TimeToString(bars[base_newest].open_time,TIME_DATE|TIME_MINUTES),
               base_bars,base_low,base_high,base_overlap,base_drift,
               accepted?displacement.bar_count:0,
               accepted?displacement.atr_ratio:0.0,
               accepted?displacement.aggregate_body_ratio:0.0,
               rejection_reason);
           }

         if(!accepted)
           {
            rejected_candidate_count++;
            continue;
           }

         accepted_candidate_count++;

         if(selected_index<0 ||
            score>selected_score+1.0e-9 ||
            (MathAbs(score-selected_score)<=1.0e-9 && i<selected_index))
           {
            selected_index=i;
            selected_base_oldest=base_oldest;
            selected_base_newest=base_newest;
            selected_base_bars=base_bars;
            selected_base_low=base_low;
            selected_base_high=base_high;
            selected_overlap=base_overlap;
            selected_drift=base_drift;
            selected_score=score;
           }
        }

      if(selected_index>=0)
        {
         m_selected_base_oldest_index=selected_base_oldest;
         m_selected_base_newest_index=selected_base_newest;
         m_selected_base_bar_count=selected_base_bars;
         m_selected_base_low=selected_base_low;
         m_selected_base_high=selected_base_high;
         m_selected_base_overlap=selected_overlap;
         m_selected_base_drift=selected_drift;
         m_selected_base_valid=(selected_base_bars>0 && selected_base_low>0.0 && selected_base_high>selected_base_low);
        }

      if(m_config.log_candidates)
        {
         if(selected_index>=0)
           {
            PrintFormat(
               "[Failure_To_Success] OrderBlockBaseReconstruction | SELECTED break_time=%s selected_time=%s selected_shift=%d score=%.6f base_start=%s base_end=%s base_bars=%d base_low=%.10f base_high=%.10f overlap=%.4f drift=%.4f evaluated=%d accepted=%d rejected=%d",
               TimeToString(bars[break_bar_index].open_time,TIME_DATE|TIME_MINUTES),
               TimeToString(bars[selected_index].open_time,TIME_DATE|TIME_MINUTES),
               bars[selected_index].shift,
               selected_score,
               TimeToString(bars[selected_base_oldest].open_time,TIME_DATE|TIME_MINUTES),
               TimeToString(bars[selected_base_newest].open_time,TIME_DATE|TIME_MINUTES),
               selected_base_bars,selected_base_low,selected_base_high,
               selected_overlap,selected_drift,
               evaluated_candidate_count,accepted_candidate_count,rejected_candidate_count);
           }
         else
           {
            PrintFormat(
               "[Failure_To_Success] OrderBlockBaseReconstruction | NO_VALID_CANDIDATE break_time=%s evaluated=%d accepted=0 rejected=%d search_bars=%d",
               TimeToString(bars[break_bar_index].open_time,TIME_DATE|TIME_MINUTES),
               evaluated_candidate_count,rejected_candidate_count,
               m_config.origin_search_bars);
           }
        }

      return(selected_index);
     }

   //+------------------------------------------------------------------+
   //| Build origin-candle evidence.                                   |
   //+------------------------------------------------------------------+
   bool BuildOrigin(
      const SFTSTimeframeBar             &bar,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      SFTSOrderBlockOrigin               &origin,
      string                             &error_message)
     {
      origin.Reset();

      error_message =
         "";

      const double range =
         bar.high-
         bar.low;

      if(!MathIsValidNumber(
            range) ||
         range <= 0.0)
        {
         error_message =
            "Order Block origin candle has an invalid range.";

         return(false);
        }

      const double body =
         MathAbs(
            bar.close-
            bar.open);

      const double upper_body_price =
         MathMax(
            bar.open,
            bar.close);

      const double lower_body_price =
         MathMin(
            bar.open,
            bar.close);

      const double upper_wick =
         MathMax(
            0.0,
            bar.high-
            upper_body_price);

      const double lower_wick =
         MathMax(
            0.0,
            lower_body_price-
            bar.low);

      const bool bullish =
         bar.close >
         bar.open+
         m_point_size;

      const bool bearish =
         bar.close <
         bar.open-
         m_point_size;

      const bool neutral =
         !bullish &&
         !bearish;

      origin.candle_time =
         bar.open_time;

      origin.timeframe =
         bar.timeframe;

      origin.candle_shift =
         bar.shift;

      origin.open =
         bar.open;

      origin.high =
         bar.high;

      origin.low =
         bar.low;

      origin.close =
         bar.close;

      origin.tick_volume =
         bar.tick_volume;

      origin.real_volume =
         bar.real_volume;

      origin.spread =
         bar.spread;

      origin.block_direction =
         direction;

      origin.source_type =
         FTS_ORDER_BLOCK_LAST_OPPOSING_CANDLE;

      origin.candle_range =
         range;

      origin.candle_body =
         body;

      origin.body_ratio =
         body/
         range;

      origin.upper_wick =
         upper_wick;

      origin.lower_wick =
         lower_wick;

      origin.upper_wick_ratio =
         upper_wick/
         range;

      origin.lower_wick_ratio =
         lower_wick/
         range;

      origin.bearish_candle =
         bearish;

      origin.bullish_candle =
         bullish;

      origin.neutral_candle =
         neutral;

      origin.closed_bar =
         !bar.forming &&
         bar.shift >= 1;

      origin.valid =
         true;

      if(origin.body_ratio >
         m_config.maximum_origin_body_ratio)
        {
         error_message =
            StringFormat(
               "Order Block origin body ratio %.4f exceeds maximum %.4f.",
               origin.body_ratio,
               m_config.maximum_origin_body_ratio);

         origin.valid =
            false;

         return(false);
        }

      if(!FTSValidateOrderBlockOrigin(
            origin,
            error_message))
        {
         origin.valid =
            false;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build structural confirmation reference.                        |
   //+------------------------------------------------------------------+
   bool BuildStructureReference(
      const SFTSStructureBreakEvent    &structure_break,
      SFTSOrderBlockStructureReference &reference,
      string                           &error_message)
     {
      reference.Reset();

      error_message =
         "";

      string break_error =
         "";

      SFTSStructureBreakEvent copied_break =
         structure_break;

      if(!FTSValidateStructureBreakEvent(
            copied_break,
            break_error))
        {
         error_message =
            StringFormat(
               "Cannot build Order Block structure reference: %s",
               break_error);

         return(false);
        }

      reference.break_time =
         structure_break.break_time;

      reference.timeframe =
         structure_break.timeframe;

      reference.break_type =
         structure_break.break_type;

      reference.break_direction =
         structure_break.direction;

      reference.previous_trend =
         structure_break.previous_trend;

      reference.resulting_trend =
         structure_break.resulting_trend;

      reference.broken_swing_time =
         structure_break.broken_swing.time;

      reference.broken_swing_type =
         structure_break.broken_swing.type;

      reference.broken_level =
         structure_break.broken_level;

      reference.confirmation_price =
         structure_break.confirmation_price;

      reference.penetration_distance =
         structure_break.penetration_distance;

      reference.close_confirmed =
         structure_break.close_confirmed;

      reference.confirmed =
         structure_break.confirmed;

      reference.valid =
         true;

      if(!FTSValidateOrderBlockStructureReference(
            reference,
            error_message))
        {
         reference.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build displacement evidence between origin and break bar.       |
   //+------------------------------------------------------------------+
   bool BuildDisplacement(
      SFTSTimeframeBar                  &bars[],
      const int                          bar_count,
      const int                          break_bar_index,
      const int                          origin_bar_index,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      double                            &atr_values[],
      const int                          atr_count,
      SFTSOrderBlockDisplacement        &displacement,
      string                            &error_message)
     {
      displacement.Reset();

      error_message =
         "";

      if(break_bar_index < 0 ||
         origin_bar_index <=
            break_bar_index ||
         origin_bar_index >=
            bar_count)
        {
         error_message =
            "Order Block displacement indexes are invalid.";

         return(false);
        }

      // Deterministic leg measurement (highest/lowest price, aggregate
      // body/range, distance, points, atr_ratio, aggregate_body_ratio) is
      // delegated to the shared Displacement Measurement Framework
      // (Program 7 / Discovery Item D7). Origin/break selection, ATR
      // sourcing/indexing, and every qualification threshold below remain
      // entirely this engine's own authority -- unchanged. See
      // docs/displacement-consolidation/architecture-design.md.
      //
      // SFTSTimeframeBar is adapted to MqlRates for this one call; only
      // OHLC + tick_volume are read by FTSMeasureLegDisplacement(), and
      // indexes stay aligned 1:1 with break_bar_index/origin_bar_index.
      MqlRates measurement_bars[];
      ArrayResize(measurement_bars,bar_count);

      for(int fill_index=break_bar_index;fill_index<=origin_bar_index;fill_index++)
        {
         measurement_bars[fill_index].time=bars[fill_index].open_time;
         measurement_bars[fill_index].open=bars[fill_index].open;
         measurement_bars[fill_index].high=bars[fill_index].high;
         measurement_bars[fill_index].low=bars[fill_index].low;
         measurement_bars[fill_index].close=bars[fill_index].close;
         measurement_bars[fill_index].tick_volume=bars[fill_index].tick_volume;
         measurement_bars[fill_index].spread=bars[fill_index].spread;
         measurement_bars[fill_index].real_volume=bars[fill_index].real_volume;
        }

      const ENUM_FTS_DIRECTION measurement_direction=
         (direction==FTS_ORDER_BLOCK_BULLISH ? FTS_DIRECTION_BUY :
          (direction==FTS_ORDER_BLOCK_BEARISH ? FTS_DIRECTION_SELL :
           FTS_DIRECTION_NONE));

      double atr_value =
         0.0;

      if(atr_count > 0)
        {
         atr_value =
            atr_values[
               break_bar_index];
        }

      SFTSDisplacementLegMetrics leg_metrics;
      string measurement_error =
         "";

      if(!FTSMeasureLegDisplacement(
            measurement_bars,bar_count,origin_bar_index,break_bar_index,
            measurement_direction,m_point_size,atr_value,leg_metrics,
            measurement_error))
        {
         error_message =
            "Order Block displacement distance is not positive.";

         return(false);
        }

      const double highest_price =
         leg_metrics.highest_price;

      const double lowest_price =
         leg_metrics.lowest_price;

      const double aggregate_body =
         leg_metrics.aggregate_body;

      const double aggregate_range =
         leg_metrics.aggregate_range;

      const long aggregate_tick_volume =
         leg_metrics.aggregate_tick_volume;

      const int displacement_bar_count =
         leg_metrics.bar_count;

      const double start_price =
         bars[origin_bar_index].close;

      const double end_price =
         bars[break_bar_index].close;

      const double displacement_distance =
         leg_metrics.distance;

      if(!MathIsValidNumber(
            displacement_distance) ||
         displacement_distance <= 0.0)
        {
         error_message =
            "Order Block displacement distance is not positive.";

         return(false);
        }

      const double displacement_points =
         leg_metrics.points;

      const double aggregate_body_ratio =
         leg_metrics.aggregate_body_ratio;

      const double atr_ratio =
         leg_metrics.atr_ratio;

      bool atr_confirmed =
         false;

      if(atr_count > 0)
        {
         if(MathIsValidNumber(
               atr_value) &&
            atr_value > 0.0)
           {
            atr_confirmed =
               atr_ratio >=
               m_config.minimum_displacement_atr_ratio;
           }
        }

      const bool body_confirmed =
         aggregate_body_ratio >=
         m_config.minimum_displacement_body_ratio;

      const bool points_confirmed =
         displacement_points >=
         (double)m_config.minimum_displacement_points;

      const bool impulsive =
         points_confirmed &&
         (!m_config.require_atr_confirmation ||
          atr_confirmed) &&
         (!m_config.require_body_confirmation ||
          body_confirmed);

      displacement.start_time =
         bars[origin_bar_index].open_time;

      displacement.end_time =
         bars[break_bar_index].open_time;

      displacement.timeframe =
         bars[break_bar_index].timeframe;

      displacement.direction =
         direction;

      displacement.start_shift =
         bars[origin_bar_index].shift;

      displacement.end_shift =
         bars[break_bar_index].shift;

      displacement.bar_count =
         displacement_bar_count;

      displacement.start_price =
         start_price;

      displacement.end_price =
         end_price;

      displacement.highest_price =
         highest_price;

      displacement.lowest_price =
         lowest_price;

      displacement.displacement_distance =
         displacement_distance;

      displacement.displacement_points =
         displacement_points;

      displacement.atr_value =
         atr_value;

      displacement.atr_ratio =
         atr_ratio;

      displacement.aggregate_body =
         aggregate_body;

      displacement.aggregate_range =
         aggregate_range;

      displacement.aggregate_body_ratio =
         aggregate_body_ratio;

      displacement.aggregate_tick_volume =
         aggregate_tick_volume;

      displacement.impulsive =
         impulsive;

      displacement.atr_confirmed =
         atr_confirmed;

      displacement.body_confirmed =
         body_confirmed;

      displacement.valid =
         true;

      if(m_config.require_displacement &&
         !points_confirmed)
        {
         error_message =
            StringFormat(
               "Order Block displacement %.2f points is below minimum %d.",
               displacement_points,
               m_config.minimum_displacement_points);

         displacement.valid =
            false;

         return(false);
        }

      if(m_config.require_atr_confirmation &&
         atr_count <= 0)
        {
         error_message =
            "Order Block ATR confirmation is required but no ATR input was supplied.";

         displacement.valid =
            false;

         return(false);
        }

      if(m_config.require_atr_confirmation &&
         !atr_confirmed)
        {
         error_message =
            StringFormat(
               "Order Block ATR ratio %.4f is below minimum %.4f.",
               atr_ratio,
               m_config.minimum_displacement_atr_ratio);

         displacement.valid =
            false;

         return(false);
        }

      if(m_config.require_body_confirmation &&
         !body_confirmed)
        {
         error_message =
            StringFormat(
               "Order Block displacement body ratio %.4f is below minimum %.4f.",
               aggregate_body_ratio,
               m_config.minimum_displacement_body_ratio);

         displacement.valid =
            false;

         return(false);
        }

      if(!FTSValidateOrderBlockDisplacement(
            displacement,
            error_message))
        {
         displacement.valid =
            false;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refine parent base into the final executable compression zone.  |
   //+------------------------------------------------------------------+
   bool RefineExecutableZone(
      SFTSTimeframeBar                   &bars[],
      const int                           bar_count,
      const int                           base_oldest_index,
      const int                           base_newest_index,
      const double                        parent_low,
      const double                        parent_high,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      datetime                           &execution_start_time,
      datetime                           &execution_end_time,
      int                                &execution_bar_count,
      double                             &execution_low,
      double                             &execution_high,
      double                             &execution_overlap_ratio,
      double                             &execution_drift_ratio,
      double                             &compression_ratio,
      double                             &refinement_percent,
      bool                               &execution_refined,
      string                             &error_message)
     {
      execution_start_time=0;
      execution_end_time=0;
      execution_bar_count=0;
      execution_low=parent_low;
      execution_high=parent_high;
      execution_overlap_ratio=1.0;
      execution_drift_ratio=0.0;
      compression_ratio=1.0;
      refinement_percent=0.0;
      execution_refined=false;
      error_message="";

      if(base_newest_index<0 || base_newest_index>=bar_count ||
         base_oldest_index<base_newest_index || base_oldest_index>=bar_count ||
         parent_low<=0.0 || parent_high<=parent_low ||
         direction==FTS_ORDER_BLOCK_DIRECTION_NONE)
        {
         error_message="Executable Order Block refinement received invalid parent-base inputs.";
         return(false);
        }

      // The candle nearest displacement is the mandatory anchor. Older
      // candles may join only while they remain a compact opposing/neutral
      // compression cluster. The scan is strictly bounded to three bars.
      int selected_oldest=base_newest_index;
      int selected_newest=base_newest_index;
      int selected_count=1;
      double selected_low=bars[base_newest_index].low;
      double selected_high=bars[base_newest_index].high;
      double overlap_sum=1.0;

      const int maximum_cluster_bars=3;
      const double minimum_overlap=0.60;
      const double maximum_drift=0.35;
      const int scan_limit=MathMin(base_oldest_index,base_newest_index+maximum_cluster_bars-1);

      for(int i=base_newest_index+1;i<=scan_limit;i++)
        {
         const double candle_range=bars[i].high-bars[i].low;
         if(candle_range<=0.0)
            break;

         const double candle_body=MathAbs(bars[i].close-bars[i].open);
         const double body_ratio=candle_body/candle_range;
         const bool opposing=
            (direction==FTS_ORDER_BLOCK_BULLISH && bars[i].close<bars[i].open) ||
            (direction==FTS_ORDER_BLOCK_BEARISH && bars[i].close>bars[i].open);
         const bool neutral_compression=(body_ratio<=0.35);
         if(!opposing && !neutral_compression)
            break;

         const double current_range=MathMax(m_point_size,selected_high-selected_low);
         const double overlap_low=MathMax(selected_low,bars[i].low);
         const double overlap_high=MathMin(selected_high,bars[i].high);
         const double overlap=MathMax(0.0,overlap_high-overlap_low);
         const double overlap_ratio=overlap/MathMax(m_point_size,MathMin(current_range,candle_range));
         if(overlap_ratio<minimum_overlap)
            break;

         const double proposed_low=MathMin(selected_low,bars[i].low);
         const double proposed_high=MathMax(selected_high,bars[i].high);
         const double proposed_range=MathMax(m_point_size,proposed_high-proposed_low);
         const double newest_mid=(bars[selected_newest].open+bars[selected_newest].close)*0.5;
         const double oldest_mid=(bars[i].open+bars[i].close)*0.5;
         const double proposed_drift=MathAbs(newest_mid-oldest_mid)/proposed_range;
         if(proposed_drift>maximum_drift)
            break;

         selected_oldest=i;
         selected_count++;
         selected_low=proposed_low;
         selected_high=proposed_high;
         overlap_sum+=overlap_ratio;
        }

      const double parent_width=MathMax(m_point_size,parent_high-parent_low);
      const double executable_width=MathMax(m_point_size,selected_high-selected_low);
      compression_ratio=MathMin(1.0,executable_width/parent_width);
      refinement_percent=MathMax(0.0,(1.0-compression_ratio)*100.0);
      execution_overlap_ratio=overlap_sum/(double)selected_count;
      const double selected_range=MathMax(m_point_size,selected_high-selected_low);
      const double selected_newest_mid=(bars[selected_newest].open+bars[selected_newest].close)*0.5;
      const double selected_oldest_mid=(bars[selected_oldest].open+bars[selected_oldest].close)*0.5;
      execution_drift_ratio=MathAbs(selected_newest_mid-selected_oldest_mid)/selected_range;

      execution_start_time=bars[selected_oldest].open_time;
      execution_end_time=bars[selected_newest].open_time;
      execution_bar_count=selected_count;
      execution_low=selected_low;
      execution_high=selected_high;
      execution_refined=(execution_low>0.0 && execution_high>execution_low &&
                         execution_low>=parent_low-0.0000001 &&
                         execution_high<=parent_high+0.0000001 &&
                         executable_width<parent_width-0.0000001);

      // A non-reducing cluster is a valid deterministic fallback, not an
      // error. It preserves the parent geometry and avoids false precision.
      if(!execution_refined)
        {
         execution_start_time=bars[base_oldest_index].open_time;
         execution_end_time=bars[base_newest_index].open_time;
         execution_bar_count=base_oldest_index-base_newest_index+1;
         execution_low=parent_low;
         execution_high=parent_high;
         execution_overlap_ratio=1.0;
         execution_drift_ratio=0.0;
         compression_ratio=1.0;
         refinement_percent=0.0;
        }

      if(m_config.log_candidates)
        {
         PrintFormat(
            "[Failure_To_Success] OrderBlockExecutableRefinement | result=%s parent_start=%s parent_end=%s parent_bars=%d parent_low=%.10f parent_high=%.10f parent_width_points=%.2f execution_start=%s execution_end=%s execution_bars=%d execution_low=%.10f execution_high=%.10f execution_width_points=%.2f overlap=%.4f drift=%.4f compression_ratio=%.4f refinement_percent=%.2f",
            execution_refined?"REFINED":"PARENT_FALLBACK",
            TimeToString(bars[base_oldest_index].open_time,TIME_DATE|TIME_MINUTES),
            TimeToString(bars[base_newest_index].open_time,TIME_DATE|TIME_MINUTES),
            base_oldest_index-base_newest_index+1,parent_low,parent_high,parent_width/m_point_size,
            TimeToString(execution_start_time,TIME_DATE|TIME_MINUTES),
            TimeToString(execution_end_time,TIME_DATE|TIME_MINUTES),
            execution_bar_count,execution_low,execution_high,
            (execution_high-execution_low)/m_point_size,execution_overlap_ratio,
            execution_drift_ratio,compression_ratio,refinement_percent);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Construct bullish or bearish Order Block zone.                  |
   //+------------------------------------------------------------------+
   bool BuildZone(
      const SFTSOrderBlockOrigin         &origin,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      const bool                          use_reconstructed_base,
      const double                        reconstructed_base_low,
      const double                        reconstructed_base_high,
      double                             &zone_low,
      double                             &zone_high,
      double                             &proximal_level,
      double                             &distal_level,
      double                             &midpoint,
      double                             &invalidation_level,
      string                             &error_message)
     {
      zone_low =
         0.0;

      zone_high =
         0.0;

      proximal_level =
         0.0;

      distal_level =
         0.0;

      midpoint =
         0.0;

      invalidation_level =
         0.0;

      error_message =
         "";

      const double body_low =
         MathMin(
            origin.open,
            origin.close);

      const double body_high =
         MathMax(
            origin.open,
            origin.close);

      double raw_zone_low=0.0;
      double raw_zone_high=0.0;

      if(use_reconstructed_base && reconstructed_base_low>0.0 && reconstructed_base_high>reconstructed_base_low)
        {
         raw_zone_low=reconstructed_base_low;
         raw_zone_high=reconstructed_base_high;
        }
      else if(m_config.boundary_mode ==
         FTS_ORDER_BLOCK_BOUNDARY_FULL_CANDLE)
        {
         raw_zone_low =
            origin.low;

         raw_zone_high =
            origin.high;
        }
      else if(m_config.boundary_mode ==
              FTS_ORDER_BLOCK_BOUNDARY_BODY_ONLY)
        {
         raw_zone_low =
            body_low;

         raw_zone_high =
            body_high;
        }
      else
        {
         if(direction ==
            FTS_ORDER_BLOCK_BULLISH)
           {
            raw_zone_low =
               origin.low;

            raw_zone_high =
               body_high;
           }
         else
           {
            raw_zone_low =
               body_low;

            raw_zone_high =
               origin.high;
           }
        }

      raw_zone_low -=
         m_zone_padding_price;

      raw_zone_high +=
         m_zone_padding_price;

      zone_low =
         NormalizeToTickSize(
            raw_zone_low);

      zone_high =
         NormalizeToTickSize(
            raw_zone_high);

      if(zone_low <= 0.0 ||
         zone_high <= 0.0 ||
         zone_low >=
            zone_high)
        {
         error_message =
            "Constructed Order Block zone is invalid.";

         return(false);
        }

      midpoint =
         NormalizeToTickSize(
            (zone_low+
             zone_high)/
            2.0);

      if(direction ==
         FTS_ORDER_BLOCK_BULLISH)
        {
         distal_level =
            zone_low;

         proximal_level =
            zone_high;

         invalidation_level =
            NormalizeToTickSize(
               zone_low-
               m_invalidation_buffer_price);
        }
      else if(direction ==
              FTS_ORDER_BLOCK_BEARISH)
        {
         proximal_level =
            zone_low;

         distal_level =
            zone_high;

         invalidation_level =
            NormalizeToTickSize(
               zone_high+
               m_invalidation_buffer_price);
        }
      else
        {
         error_message =
            "Cannot construct zone for undefined Order Block direction.";

         return(false);
        }

      if(invalidation_level <= 0.0)
        {
         error_message =
            "Constructed Order Block invalidation level is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build one complete Order Block candidate.                       |
   //+------------------------------------------------------------------+
   bool BuildCandidate(
      SFTSTimeframeBar              &bars[],
      const int                      bar_count,
      const int                      break_bar_index,
      const int                      origin_bar_index,
      const SFTSStructureBreakEvent &structure_break,
      double                        &atr_values[],
      const int                      atr_count,
      SFTSOrderBlock               &candidate,
      string                       &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction =
         ResolveDirection(
            structure_break);

      const ENUM_FTS_ORDER_BLOCK_CLASS block_class =
         ResolveClass(
            structure_break);

      const ENUM_FTS_ORDER_BLOCK_SCOPE scope =
         ResolveScope(
            structure_break);

      if(direction ==
         FTS_ORDER_BLOCK_DIRECTION_NONE)
        {
         error_message =
            "Structural break cannot be mapped to an Order Block direction.";

         return(false);
        }

      if(block_class ==
         FTS_ORDER_BLOCK_CLASS_UNKNOWN)
        {
         error_message =
            "Structural break cannot be mapped to an Order Block class.";

         return(false);
        }

      if(scope ==
         FTS_ORDER_BLOCK_SCOPE_UNKNOWN)
        {
         error_message =
            "Structural break cannot be mapped to an Order Block scope.";

         return(false);
        }

      SFTSOrderBlockOrigin origin;
      origin.Reset();

      if(!BuildOrigin(
            bars[origin_bar_index],
            direction,
            origin,
            error_message))
         return(false);

      SFTSOrderBlockDisplacement displacement;
      displacement.Reset();

      if(!BuildDisplacement(
            bars,
            bar_count,
            break_bar_index,
            origin_bar_index,
            direction,
            atr_values,
            atr_count,
            displacement,
            error_message))
         return(false);

      SFTSOrderBlockStructureReference structure_reference;
      structure_reference.Reset();

      if(!BuildStructureReference(
            structure_break,
            structure_reference,
            error_message))
         return(false);

      double zone_low =
         0.0;

      double zone_high =
         0.0;

      double proximal_level =
         0.0;

      double distal_level =
         0.0;

      double midpoint =
         0.0;

      double invalidation_level =
         0.0;

      datetime execution_start_time=origin.candle_time;
      datetime execution_end_time=origin.candle_time;
      int execution_bar_count=1;
      double execution_low=(m_selected_base_valid ? m_selected_base_low : origin.low);
      double execution_high=(m_selected_base_valid ? m_selected_base_high : origin.high);
      double execution_overlap_ratio=1.0;
      double execution_drift_ratio=0.0;
      double compression_ratio=1.0;
      double refinement_percent=0.0;
      bool execution_refined=false;

      if(m_selected_base_valid)
        {
         if(!RefineExecutableZone(
               bars,bar_count,m_selected_base_oldest_index,m_selected_base_newest_index,
               m_selected_base_low,m_selected_base_high,direction,
               execution_start_time,execution_end_time,execution_bar_count,
               execution_low,execution_high,execution_overlap_ratio,
               execution_drift_ratio,compression_ratio,refinement_percent,
               execution_refined,error_message))
            return(false);
        }

      if(!BuildZone(
            origin,
            direction,
            (m_selected_base_valid || execution_refined),
            execution_low,
            execution_high,
            zone_low,
            zone_high,
            proximal_level,
            distal_level,
            midpoint,
            invalidation_level,
            error_message))
         return(false);

      candidate.order_block_id =
         m_next_candidate_id;

      candidate.symbol =
         m_symbol;

      candidate.timeframe =
         structure_break.timeframe;

      candidate.direction =
         direction;

      candidate.scope =
         scope;

      candidate.block_class =
         block_class;

      candidate.source_type =
         FTS_ORDER_BLOCK_STRUCTURE_BREAK_ORIGIN;

      candidate.state =
         FTS_ORDER_BLOCK_CANDIDATE;

      candidate.strength =
         FTS_ORDER_BLOCK_STRENGTH_UNKNOWN;

      candidate.boundary_mode =
         m_config.boundary_mode;

      candidate.origin =
         origin;

      candidate.origin.source_type =
         FTS_ORDER_BLOCK_LAST_OPPOSING_CANDLE;

      candidate.displacement =
         displacement;

      candidate.base_start_time=(m_selected_base_valid && m_selected_base_oldest_index>=0 ? bars[m_selected_base_oldest_index].open_time : origin.candle_time);
      candidate.base_end_time=(m_selected_base_valid && m_selected_base_newest_index>=0 ? bars[m_selected_base_newest_index].open_time : origin.candle_time);
      candidate.base_bar_count=(m_selected_base_valid ? m_selected_base_bar_count : 1);
      candidate.base_low=(m_selected_base_valid ? m_selected_base_low : origin.low);
      candidate.base_high=(m_selected_base_valid ? m_selected_base_high : origin.high);
      candidate.base_overlap_ratio=(m_selected_base_valid ? m_selected_base_overlap : 1.0);
      candidate.base_drift_ratio=(m_selected_base_valid ? m_selected_base_drift : 0.0);
      candidate.base_reconstructed=m_selected_base_valid;

      candidate.execution_start_time=execution_start_time;
      candidate.execution_end_time=execution_end_time;
      candidate.execution_bar_count=execution_bar_count;
      candidate.execution_low=execution_low;
      candidate.execution_high=execution_high;
      candidate.execution_overlap_ratio=execution_overlap_ratio;
      candidate.execution_drift_ratio=execution_drift_ratio;
      candidate.compression_ratio=compression_ratio;
      candidate.refinement_percent=refinement_percent;
      candidate.execution_refined=execution_refined;

      candidate.structure_reference =
         structure_reference;

      candidate.liquidity_reference.Reset();

      candidate.candidate_time =
         structure_break.break_time;

      candidate.confirmation_time =
         0;

      candidate.activation_time =
         0;

      candidate.first_touch_time =
         0;

      candidate.partial_mitigation_time =
         0;

      candidate.full_mitigation_time =
         0;

      candidate.invalidation_time =
         0;

      candidate.archival_time =
         0;

      candidate.expiry_time =
         0;

      candidate.last_update_time =
         structure_break.break_time;

      candidate.creation_shift =
         origin.candle_shift;

      candidate.age_bars =
         0;

      candidate.touch_count =
         0;

      candidate.mitigation_count =
         0;

      candidate.zone_low =
         zone_low;

      candidate.zone_high =
         zone_high;

      candidate.proximal_level =
         proximal_level;

      candidate.distal_level =
         distal_level;

      candidate.midpoint =
         midpoint;

      candidate.invalidation_level =
         invalidation_level;

      candidate.invalidation_buffer =
         m_invalidation_buffer_price;

      candidate.zone_width =
         zone_high-
         zone_low;

      candidate.penetrated_depth =
         0.0;

      candidate.mitigation_percent =
         0.0;

      candidate.distance_from_market =
         0.0;

      candidate.raw_score =
         0.0;

      candidate.score =
         0.0;

      candidate.structure_confirmed =
         true;

      candidate.liquidity_confirmed =
         false;

      candidate.displacement_confirmed =
         displacement.impulsive;

      candidate.untouched =
         true;

      candidate.mitigated =
         false;

      candidate.fully_mitigated =
         false;

      candidate.invalidated =
         false;

      candidate.archived =
         false;

      candidate.expired =
         false;

      candidate.active =
         false;

      candidate.valid =
         true;

      candidate.invalidation_reason =
         "";

      candidate.archival_reason =
         "";

      candidate.error_message =
         "";

      if(!FTSValidateOrderBlock(
            candidate,
            error_message))
        {
         candidate.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether candidate duplicates one already emitted.        |
   //+------------------------------------------------------------------+
   bool ContainsDuplicateCandidate(
      SFTSOrderBlock       &candidates[],
      const int             candidate_count,
      const SFTSOrderBlock &candidate)
     {
      const double price_tolerance =
         MathMax(
            m_tick_size,
            m_zone_padding_price);

      for(int i = 0;
          i < candidate_count;
          i++)
        {
         if(candidates[i].symbol !=
            candidate.symbol)
            continue;

         if(candidates[i].timeframe !=
            candidate.timeframe)
            continue;

         if(candidates[i].direction !=
            candidate.direction)
            continue;

         // REM-002 fix: two candidates belonging to different ownership
         // scopes (internal vs. external/swing) are never the same
         // Order Block, even if they happen to share an origin bar and
         // near-identical zone geometry. Without this check, a genuinely
         // distinct, differently-scoped candidate was silently discarded
         // as a "duplicate" of the first-registered one.
         if(candidates[i].scope !=
            candidate.scope)
            continue;

         if(candidates[i].origin.candle_time ==
               candidate.origin.candle_time &&
            candidates[i].structure_reference.break_time ==
               candidate.structure_reference.break_time)
            return(true);

         if(candidates[i].origin.candle_time ==
               candidate.origin.candle_time &&
            MathAbs(
               candidates[i].midpoint-
               candidate.midpoint) <=
               price_tolerance)
            return(true);

         // VIS-UP-001: two same-scope, same-direction candidates from the SAME structure break with
         // effectively identical zone geometry are the same Order Block even when the origin scan
         // anchored them to different origin candles. The origin-equality conditions above miss that
         // case (confirmed: id 6 origin 16:40 vs id 9 origin 16:30, same break 17:00, identical
         // proximal/distal/midpoint), letting a spurious duplicate through. Collapse on same break +
         // identical geometry, independent of origin candle. (The scope check above still preserves
         // the REM-002 internal-vs-external distinctness.)
         if(candidates[i].structure_reference.break_time ==
               candidate.structure_reference.break_time &&
            MathAbs(
               candidates[i].midpoint-
               candidate.midpoint) <=
               price_tolerance &&
            MathAbs(
               candidates[i].proximal_level-
               candidate.proximal_level) <=
               price_tolerance &&
            MathAbs(
               candidates[i].distal_level-
               candidate.distal_level) <=
               price_tolerance)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Append one candidate to bounded temporary storage.              |
   //+------------------------------------------------------------------+
   bool AppendCandidate(
      SFTSOrderBlock       &temporary_candidates[],
      int                  &candidate_count,
      const SFTSOrderBlock &candidate,
      string               &error_message)
     {
      error_message =
         "";

      if(candidate_count < 0 ||
         candidate_count >=
            FTS_MAX_ORDER_BLOCKS)
        {
         error_message =
            "Order Block candidate capacity has been reached.";

         return(false);
        }

      if(candidate_count >=
         ArraySize(
            temporary_candidates))
        {
         error_message =
            "Temporary Order Block candidate storage is exhausted.";

         return(false);
        }

      temporary_candidates[candidate_count] =
         candidate;

      candidate_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Count accepted candidate.                                       |
   //+------------------------------------------------------------------+
   void CountCandidate(
      const SFTSOrderBlock                   &candidate,
      SFTSOrderBlockCandidateDetectionResult &result)
     {
      if(candidate.direction ==
         FTS_ORDER_BLOCK_BULLISH)
         result.bullish_candidate_count++;
      else if(candidate.direction ==
              FTS_ORDER_BLOCK_BEARISH)
         result.bearish_candidate_count++;

      if(candidate.scope ==
         FTS_ORDER_BLOCK_INTERNAL)
         result.internal_candidate_count++;
      else if(candidate.scope ==
              FTS_ORDER_BLOCK_EXTERNAL)
         result.external_candidate_count++;

      if(candidate.block_class ==
         FTS_ORDER_BLOCK_CONTINUATION)
         result.continuation_candidate_count++;
      else if(candidate.block_class ==
              FTS_ORDER_BLOCK_REVERSAL)
         result.reversal_candidate_count++;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOrderBlockCandidateDetector()
     {
      m_symbol =
         "";

      m_point_size =
         0.0;

      m_tick_size =
         0.0;

      m_zone_padding_price =
         0.0;

      m_invalidation_buffer_price =
         0.0;

      m_next_candidate_id =
         1;

      m_selected_base_oldest_index=-1;
      m_selected_base_newest_index=-1;
      m_selected_base_bar_count=0;
      m_selected_base_low=0.0;
      m_selected_base_high=0.0;
      m_selected_base_overlap=0.0;
      m_selected_base_drift=0.0;
      m_selected_base_valid=false;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize candidate detector.                                  |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                 symbol,
      SFTSOrderBlockEngineConfig  &configuration,
      string                      &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Order Block candidate detector is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Order Block candidate detector symbol cannot be empty.";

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
         tick_size =
            point_size;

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

      m_zone_padding_price =
         m_point_size*
         (double)m_config.zone_padding_points;

      m_invalidation_buffer_price =
         m_point_size*
         (double)m_config.invalidation_buffer_points;

      m_next_candidate_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down candidate detector.                                   |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_point_size =
         0.0;

      m_tick_size =
         0.0;

      m_zone_padding_price =
         0.0;

      m_invalidation_buffer_price =
         0.0;

      m_next_candidate_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Detect Order Block candidates with optional ATR input.          |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSTimeframeBar                         &bars[],
      const int                                 bar_count,
      SFTSStructureBreakEvent                  &structure_breaks[],
      const int                                 structure_break_count,
      double                                   &atr_values[],
      const int                                 atr_count,
      SFTSOrderBlockStatistics                 &statistics,
      SFTSOrderBlockCandidateDetectionResult   &result,
      string                                   &error_message)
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
            structure_breaks,
            structure_break_count,
            atr_values,
            atr_count,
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

      result.input_bar_count =
         bar_count;

      result.input_structure_break_count =
         structure_break_count;

      result.point_size =
         m_point_size;

      result.tick_size =
         m_tick_size;

      result.zone_padding_price =
         m_zone_padding_price;

      result.invalidation_buffer_price =
         m_invalidation_buffer_price;

      result.atr_input_supplied =
         atr_count > 0;

      result.input_valid =
         true;

      const int maximum_candidates =
         MathMin(
            structure_break_count,
            FTS_MAX_ORDER_BLOCKS);

      SFTSOrderBlock temporary_candidates[];

      if(ArrayResize(
            temporary_candidates,
            maximum_candidates) !=
         maximum_candidates)
        {
         error_message =
            "Unable to allocate temporary Order Block candidate storage.";

         statistics.failed_scans++;

         statistics.last_failure_time =
            result.scan_time;

         statistics.last_error =
            error_message;

         result.error_message =
            error_message;

         return(false);
        }

      int candidate_count =
         0;

      for(int break_index = 0;
          break_index <
             structure_break_count;
          break_index++)
        {
         result.evaluated_structure_break_count++;

         const ENUM_FTS_ORDER_BLOCK_DIRECTION direction =
            ResolveDirection(
               structure_breaks[break_index]);

         if(!IsDirectionEnabled(
               direction))
           {
            result.rejected_direction_count++;

            continue;
           }

         const ENUM_FTS_ORDER_BLOCK_SCOPE scope =
            ResolveScope(
               structure_breaks[break_index]);

         if(!IsScopeEnabled(
               scope))
           {
            result.rejected_scope_count++;

            continue;
           }

         const ENUM_FTS_ORDER_BLOCK_CLASS block_class =
            ResolveClass(
               structure_breaks[break_index]);

         if(!IsClassEnabled(
               block_class))
           {
            result.rejected_class_count++;

            continue;
           }

         const int break_bar_index =
            FindBreakBarIndex(
               bars,
               bar_count,
               structure_breaks[break_index]);

         if(break_bar_index < 0)
           {
            result.rejected_origin_count++;

            continue;
           }

         result.located_break_bar_count++;

         result.origin_search_attempt_count++;

         const int origin_bar_index =
            FindOriginBarIndex(
               bars,
               bar_count,
               break_bar_index,
               direction,
               atr_values,
               atr_count);

         if(origin_bar_index < 0)
           {
            result.rejected_origin_count++;

            statistics.candidates_rejected++;

            continue;
           }

         SFTSOrderBlock candidate;
         candidate.Reset();

         string candidate_error =
            "";

         if(!BuildCandidate(
               bars,
               bar_count,
               break_bar_index,
               origin_bar_index,
               structure_breaks[break_index],
               atr_values,
               atr_count,
               candidate,
               candidate_error))
           {
            if(StringFind(
                  candidate_error,
                  "displacement") >= 0 ||
               StringFind(
                  candidate_error,
                  "ATR") >= 0 ||
               StringFind(
                  candidate_error,
                  "body ratio") >= 0)
              {
               result.rejected_displacement_count++;
              }
            else
              {
               result.rejected_origin_count++;
              }

            statistics.candidates_rejected++;

            continue;
           }

         if(ContainsDuplicateCandidate(
               temporary_candidates,
               candidate_count,
               candidate))
           {
            result.duplicate_rejection_count++;

            statistics.duplicate_block_rejections++;

            continue;
           }

         if(!AppendCandidate(
               temporary_candidates,
               candidate_count,
               candidate,
               candidate_error))
           {
            ArrayFree(
               temporary_candidates);

            error_message =
               candidate_error;

            statistics.failed_scans++;

            statistics.last_failure_time =
               result.scan_time;

            statistics.last_error =
               error_message;

            result.error_message =
               error_message;

            return(false);
           }

         CountCandidate(
            candidate,
            result);

         statistics.candidates_detected++;

         statistics.last_candidate_time =
            candidate.candidate_time;

         m_next_candidate_id++;
        }

      if(candidate_count > 0)
        {
         if(ArrayResize(
               result.candidates,
               candidate_count) !=
            candidate_count)
           {
            ArrayFree(
               temporary_candidates);

            error_message =
               "Unable to allocate final Order Block candidate storage.";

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
             i < candidate_count;
             i++)
           {
            result.candidates[i] =
               temporary_candidates[i];
           }

         result.first_candidate_time =
            result.candidates[0].candidate_time;

         result.last_candidate_time =
            result.candidates[
               candidate_count-1].candidate_time;
        }

      ArrayFree(
         temporary_candidates);

      result.detected_candidate_count =
         candidate_count;

      result.succeeded =
         true;

      result.valid =
         true;

      statistics.successful_scans++;

      statistics.last_scan_time =
         result.scan_time;

      statistics.last_success_time =
         result.scan_time;

      statistics.last_error =
         "";

      string validation_error =
         "";

      if(!FTSValidateOrderBlockCandidateDetectionResult(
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

         if(statistics.successful_scans > 0)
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
   //| Detect candidates without ATR input.                            |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSTimeframeBar                         &bars[],
      const int                                 bar_count,
      SFTSStructureBreakEvent                  &structure_breaks[],
      const int                                 structure_break_count,
      SFTSOrderBlockStatistics                 &statistics,
      SFTSOrderBlockCandidateDetectionResult   &result,
      string                                   &error_message)
     {
      double empty_atr_values[];

      return(
         Detect(
            bars,
            bar_count,
            structure_breaks,
            structure_break_count,
            empty_atr_values,
            0,
            statistics,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Detect from Market Structure break-history wrapper.             |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSTimeframeBar                         &bars[],
      const int                                 bar_count,
      SFTSMarketStructureBreakHistory          &break_history,
      double                                   &atr_values[],
      const int                                 atr_count,
      SFTSOrderBlockStatistics                 &statistics,
      SFTSOrderBlockCandidateDetectionResult   &result,
      string                                   &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!break_history.valid)
        {
         error_message =
            "Cannot detect Order Blocks from invalid Market Structure break history.";

         result.error_message =
            error_message;

         return(false);
        }

      if(break_history.copied_count <= 0 ||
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
            break_history.breaks,
            break_history.copied_count,
            atr_values,
            atr_count,
            statistics,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Detect from Market Structure history without ATR input.         |
   //+------------------------------------------------------------------+
   bool Detect(
      SFTSTimeframeBar                         &bars[],
      const int                                 bar_count,
      SFTSMarketStructureBreakHistory          &break_history,
      SFTSOrderBlockStatistics                 &statistics,
      SFTSOrderBlockCandidateDetectionResult   &result,
      string                                   &error_message)
     {
      double empty_atr_values[];

      return(
         Detect(
            bars,
            bar_count,
            break_history,
            empty_atr_values,
            0,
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
   //| Return zone padding in price units.                             |
   //+------------------------------------------------------------------+
   double ZonePaddingPrice()
     {
      return(m_zone_padding_price);
     }

   //+------------------------------------------------------------------+
   //| Return invalidation buffer in price units.                      |
   //+------------------------------------------------------------------+
   double InvalidationBufferPrice()
     {
      return(m_invalidation_buffer_price);
     }

   //+------------------------------------------------------------------+
   //| Return next temporary candidate identifier.                     |
   //+------------------------------------------------------------------+
   ulong NextCandidateId()
     {
      return(m_next_candidate_id);
     }
  };
  
//+------------------------------------------------------------------+
//| One Order Block confirmation decision.                           |
//+------------------------------------------------------------------+
struct SFTSOrderBlockConfirmationDecision
  {
   ulong                                      candidate_id;

   ENUM_FTS_ORDER_BLOCK_DIRECTION             direction;
   ENUM_FTS_ORDER_BLOCK_CONFIRMATION_MODE     confirmation_mode;

   bool                                       structure_available;
   bool                                       liquidity_available;

   bool                                       structure_required;
   bool                                       liquidity_required;

   bool                                       structure_accepted;
   bool                                       liquidity_accepted;

   bool                                       accepted;
   bool                                       valid;

   datetime                                   decision_time;

   // Index of the analytical SFTSLiquiditySweep selected for market
   // evidence such as penetration and rejection-close prices.
   int                                        matched_liquidity_event_index;

   // Index of the immutable SFTSCommittedLiquidityEvent proving the
   // exact committed source identity of the analytical event.
   int                                        matched_committed_liquidity_event_index;

   string                                     rejection_reason;
   string                                     error_message;

   //+------------------------------------------------------------------+
   //| Reset decision.                                                  |
   //+------------------------------------------------------------------+
   void Reset()
     {
      candidate_id =
         0;

      direction =
         FTS_ORDER_BLOCK_DIRECTION_NONE;

      confirmation_mode =
         FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY;

      structure_available =
         false;

      liquidity_available =
         false;

      structure_required =
         false;

      liquidity_required =
         false;

      structure_accepted =
         false;

      liquidity_accepted =
         false;

      accepted =
         false;

      valid =
         false;

      decision_time =
         0;

      matched_liquidity_event_index =
         -1;

      matched_committed_liquidity_event_index =
         -1;

      rejection_reason =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete Order Block confirmation result.                        |
//+------------------------------------------------------------------+
struct SFTSOrderBlockConfirmationResult
  {
   SFTSOrderBlock                     confirmed_blocks[];
   SFTSOrderBlockConfirmationDecision decisions[];
   SFTSOrderBlockEvent                events[];

   string                             symbol;
   ENUM_TIMEFRAMES                    timeframe;

   int                                input_candidate_count;
   int                                input_liquidity_event_count;

   int                                evaluated_candidate_count;
   int                                accepted_candidate_count;
   int                                rejected_candidate_count;

   int                                structure_confirmed_count;
   int                                liquidity_confirmed_count;
   int                                dual_confirmed_count;

   int                                bullish_confirmed_count;
   int                                bearish_confirmed_count;

   int                                continuation_confirmed_count;
   int                                reversal_confirmed_count;

   int                                confirmation_event_count;
   int                                activation_event_count;
   int                                total_event_count;

   int                                no_structure_rejection_count;
   int                                no_liquidity_rejection_count;
   int                                incompatible_liquidity_rejection_count;
   int                                duplicate_candidate_rejection_count;

   datetime                           first_confirmation_time;
   datetime                           last_confirmation_time;
   datetime                           scan_time;

   bool                               liquidity_history_supplied;
   bool                               input_valid;
   bool                               succeeded;
   bool                               valid;

   string                             error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         confirmed_blocks);

      ArrayFree(
         decisions);

      ArrayFree(
         events);

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      input_candidate_count =
         0;

      input_liquidity_event_count =
         0;

      evaluated_candidate_count =
         0;

      accepted_candidate_count =
         0;

      rejected_candidate_count =
         0;

      structure_confirmed_count =
         0;

      liquidity_confirmed_count =
         0;

      dual_confirmed_count =
         0;

      bullish_confirmed_count =
         0;

      bearish_confirmed_count =
         0;

      continuation_confirmed_count =
         0;

      reversal_confirmed_count =
         0;

      confirmation_event_count =
         0;

      activation_event_count =
         0;

      total_event_count =
         0;

      no_structure_rejection_count =
         0;

      no_liquidity_rejection_count =
         0;

      incompatible_liquidity_rejection_count =
         0;

      duplicate_candidate_rejection_count =
         0;

      first_confirmation_time =
         0;

      last_confirmation_time =
         0;

      scan_time =
         0;

      liquidity_history_supplied =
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
   //| Return whether one confirmed block exists.                      |
   //+------------------------------------------------------------------+
   bool HasConfirmedBlock(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < accepted_candidate_count &&
         index < ArraySize(
            confirmed_blocks));
     }

   //+------------------------------------------------------------------+
   //| Return whether one decision exists.                             |
   //+------------------------------------------------------------------+
   bool HasDecision(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < evaluated_candidate_count &&
         index < ArraySize(
            decisions));
     }

   //+------------------------------------------------------------------+
   //| Return whether one lifecycle event exists.                      |
   //+------------------------------------------------------------------+
   bool HasEvent(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < total_event_count &&
         index < ArraySize(
            events));
     }
  };

//+------------------------------------------------------------------+
//| Validate one Order Block confirmation decision.                  |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockConfirmationDecision(
   SFTSOrderBlockConfirmationDecision &decision,
   string                             &error_message)
  {
   error_message =
      "";

   if(!decision.valid)
     {
      error_message =
         "Order Block confirmation decision is not marked valid.";

      return(false);
     }

   if(decision.candidate_id == 0)
     {
      error_message =
         "Order Block confirmation decision candidate ID is invalid.";

      return(false);
     }

   if(decision.direction !=
         FTS_ORDER_BLOCK_BULLISH &&
      decision.direction !=
         FTS_ORDER_BLOCK_BEARISH)
     {
      error_message =
         "Order Block confirmation decision direction is invalid.";

      return(false);
     }

   if((int)decision.confirmation_mode <
         (int)FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY ||
      (int)decision.confirmation_mode >
         (int)FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY)
     {
      error_message =
         "Order Block confirmation decision mode is invalid.";

      return(false);
     }

   if(decision.decision_time <= 0)
     {
      error_message =
         "Order Block confirmation decision time is invalid.";

      return(false);
     }

   if(decision.structure_accepted &&
      !decision.structure_available)
     {
      error_message =
         "Order Block structure confirmation was accepted without available evidence.";

      return(false);
     }

   if(decision.liquidity_accepted &&
      !decision.liquidity_available)
     {
      error_message =
         "Order Block Liquidity confirmation was accepted without available evidence.";

      return(false);
     }

   if(decision.liquidity_available)
     {
      if(decision.matched_liquidity_event_index < 0)
        {
         error_message =
            "Order Block Liquidity evidence lacks an analytical event index.";

         return(false);
        }

      if(decision.matched_committed_liquidity_event_index < 0)
        {
         error_message =
            "Order Block Liquidity evidence lacks a committed-event index.";

         return(false);
        }
     }
   else
     {
      if(decision.matched_liquidity_event_index >= 0)
        {
         error_message =
            "Order Block decision contains an analytical Liquidity index without accepted evidence.";

         return(false);
        }

      if(decision.matched_committed_liquidity_event_index >= 0)
        {
         error_message =
            "Order Block decision contains a committed Liquidity index without accepted evidence.";

         return(false);
        }
     }

   if(decision.accepted)
     {
      if(decision.confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY &&
         !decision.structure_accepted)
        {
         error_message =
            "Structure-only Order Block decision lacks structure confirmation.";

         return(false);
        }

      if(decision.confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_LIQUIDITY_ONLY &&
         !decision.liquidity_accepted)
        {
         error_message =
            "Liquidity-only Order Block decision lacks Liquidity confirmation.";

         return(false);
        }

      if(decision.confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY &&
         (!decision.structure_accepted ||
          !decision.liquidity_accepted))
        {
         error_message =
            "Dual-confirmation Order Block decision lacks required evidence.";

         return(false);
        }

      if(decision.confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY &&
         (!decision.structure_accepted &&
          !decision.liquidity_accepted))
        {
         error_message =
            "Structure-or-Liquidity Order Block decision lacks all evidence.";

         return(false);
        }
     }
   else if(StringLen(
              decision.rejection_reason) == 0)
     {
      error_message =
         "Rejected Order Block decision requires a reason.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete Order Block confirmation result.               |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockConfirmationResult(
   SFTSOrderBlockConfirmationResult &result,
   string                           &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Order Block confirmation did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Order Block confirmation result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Order Block confirmation input is invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Order Block confirmation result symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Order Block confirmation result timeframe is invalid.";

      return(false);
     }

   if(result.input_candidate_count <= 0 ||
      result.input_liquidity_event_count < 0 ||
      result.evaluated_candidate_count < 0 ||
      result.accepted_candidate_count < 0 ||
      result.rejected_candidate_count < 0 ||
      result.structure_confirmed_count < 0 ||
      result.liquidity_confirmed_count < 0 ||
      result.dual_confirmed_count < 0 ||
      result.bullish_confirmed_count < 0 ||
      result.bearish_confirmed_count < 0 ||
      result.continuation_confirmed_count < 0 ||
      result.reversal_confirmed_count < 0 ||
      result.confirmation_event_count < 0 ||
      result.activation_event_count < 0 ||
      result.total_event_count < 0 ||
      result.no_structure_rejection_count < 0 ||
      result.no_liquidity_rejection_count < 0 ||
      result.incompatible_liquidity_rejection_count < 0 ||
      result.duplicate_candidate_rejection_count < 0)
     {
      error_message =
         "Order Block confirmation result contains an invalid counter.";

      return(false);
     }

   if(result.evaluated_candidate_count !=
      result.input_candidate_count)
     {
      error_message =
         "Evaluated Order Block candidates do not equal input candidates.";

      return(false);
     }

   if(result.evaluated_candidate_count !=
      result.accepted_candidate_count+
      result.rejected_candidate_count)
     {
      error_message =
         "Accepted and rejected Order Block totals do not equal evaluated candidates.";

      return(false);
     }

   if(result.evaluated_candidate_count !=
      ArraySize(
         result.decisions))
     {
      error_message =
         StringFormat(
            "Order Block decision count mismatch: evaluated=%d array=%d.",
            result.evaluated_candidate_count,
            ArraySize(
               result.decisions));

      return(false);
     }

   if(result.accepted_candidate_count !=
      ArraySize(
         result.confirmed_blocks))
     {
      error_message =
         StringFormat(
            "Confirmed Order Block count mismatch: accepted=%d array=%d.",
            result.accepted_candidate_count,
            ArraySize(
               result.confirmed_blocks));

      return(false);
     }

   if(result.total_event_count !=
      ArraySize(
         result.events))
     {
      error_message =
         StringFormat(
            "Order Block event count mismatch: recorded=%d array=%d.",
            result.total_event_count,
            ArraySize(
               result.events));

      return(false);
     }

   if(result.total_event_count !=
      result.confirmation_event_count+
      result.activation_event_count)
     {
      error_message =
         "Order Block confirmation and activation event totals are inconsistent.";

      return(false);
     }

   if(result.confirmation_event_count !=
         result.accepted_candidate_count ||
      result.activation_event_count !=
         result.accepted_candidate_count)
     {
      error_message =
         "Every accepted Order Block must emit one confirmation and one activation event.";

      return(false);
     }

   if(result.accepted_candidate_count !=
      result.bullish_confirmed_count+
      result.bearish_confirmed_count)
     {
      error_message =
         "Bullish and bearish confirmed totals do not equal accepted blocks.";

      return(false);
     }

   if(result.accepted_candidate_count !=
      result.continuation_confirmed_count+
      result.reversal_confirmed_count)
     {
      error_message =
         "Continuation and reversal confirmed totals do not equal accepted blocks.";

      return(false);
     }

   if(result.dual_confirmed_count >
         result.structure_confirmed_count ||
      result.dual_confirmed_count >
         result.liquidity_confirmed_count)
     {
      error_message =
         "Dual-confirmed Order Blocks exceed one of their confirmation totals.";

      return(false);
     }

   datetime previous_confirmation_time =
      0;

   for(int i = 0;
       i < result.accepted_candidate_count;
       i++)
     {
      string block_error =
         "";

      if(!FTSValidateOrderBlock(
            result.confirmed_blocks[i],
            block_error))
        {
         error_message =
            StringFormat(
               "Confirmed Order Block %d is invalid: %s",
               i,
               block_error);

         return(false);
        }

      if(result.confirmed_blocks[i].state !=
         FTS_ORDER_BLOCK_ACTIVE)
        {
         error_message =
            StringFormat(
               "Confirmed Order Block %d is not active.",
               i);

         return(false);
        }

      if(!result.confirmed_blocks[i].active)
        {
         error_message =
            StringFormat(
               "Confirmed Order Block %d is not marked active.",
               i);

         return(false);
        }

      if(result.confirmed_blocks[i].confirmation_time <= 0 ||
         result.confirmed_blocks[i].activation_time <= 0)
        {
         error_message =
            StringFormat(
               "Confirmed Order Block %d lacks lifecycle timestamps.",
               i);

         return(false);
        }

      if(result.confirmed_blocks[i].symbol !=
         result.symbol)
        {
         error_message =
            "Confirmed Order Block result contains a mismatched symbol.";

         return(false);
        }

      if(result.confirmed_blocks[i].timeframe !=
         result.timeframe)
        {
         error_message =
            "Confirmed Order Block result contains a mismatched timeframe.";

         return(false);
        }

      if(i > 0 &&
         result.confirmed_blocks[i].confirmation_time <
            previous_confirmation_time)
        {
         error_message =
            "Confirmed Order Blocks are not chronological.";

         return(false);
        }

      previous_confirmation_time =
         result.confirmed_blocks[i].confirmation_time;
     }

   for(int i = 0;
       i < result.evaluated_candidate_count;
       i++)
     {
      string decision_error =
         "";

      if(!FTSValidateOrderBlockConfirmationDecision(
            result.decisions[i],
            decision_error))
        {
         error_message =
            StringFormat(
               "Order Block confirmation decision %d is invalid: %s",
               i,
               decision_error);

         return(false);
        }
     }

   datetime previous_event_time =
      0;

   for(int i = 0;
       i < result.total_event_count;
       i++)
     {
      string event_error =
         "";

      if(!FTSValidateOrderBlockEvent(
            result.events[i],
            event_error))
        {
         error_message =
            StringFormat(
               "Order Block confirmation event %d is invalid: %s",
               i,
               event_error);

         return(false);
        }

      if(i > 0 &&
         result.events[i].event_time <
            previous_event_time)
        {
         error_message =
            "Order Block confirmation events are not chronological.";

         return(false);
        }

      previous_event_time =
         result.events[i].event_time;
     }

   if(result.accepted_candidate_count > 0)
     {
      if(result.first_confirmation_time !=
            result.confirmed_blocks[0].confirmation_time ||
         result.last_confirmation_time !=
            result.confirmed_blocks[
               result.accepted_candidate_count-1].confirmation_time)
        {
         error_message =
            "Order Block confirmation boundary timestamps are inconsistent.";

         return(false);
        }
     }
     
   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable Order Block confirmation summary.                |
//+------------------------------------------------------------------+
string FTSOrderBlockConfirmationResultToString(
   SFTSOrderBlockConfirmationResult &result)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s candidates=%d liquidity_events=%d "
         "evaluated=%d accepted=%d rejected=%d structure=%d liquidity=%d "
         "dual=%d bullish=%d bearish=%d continuation=%d reversal=%d "
         "confirmation_events=%d activation_events=%d total_events=%d "
         "no_structure=%d no_liquidity=%d incompatible_liquidity=%d "
         "duplicate_candidates=%d valid=%s",
         result.symbol,
         EnumToString(
            result.timeframe),
         result.input_candidate_count,
         result.input_liquidity_event_count,
         result.evaluated_candidate_count,
         result.accepted_candidate_count,
         result.rejected_candidate_count,
         result.structure_confirmed_count,
         result.liquidity_confirmed_count,
         result.dual_confirmed_count,
         result.bullish_confirmed_count,
         result.bearish_confirmed_count,
         result.continuation_confirmed_count,
         result.reversal_confirmed_count,
         result.confirmation_event_count,
         result.activation_event_count,
         result.total_event_count,
         result.no_structure_rejection_count,
         result.no_liquidity_rejection_count,
         result.incompatible_liquidity_rejection_count,
         result.duplicate_candidate_rejection_count,
         result.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Institutional Order Block confirmation engine.                  |
//+------------------------------------------------------------------+
class CFTSOrderBlockConfirmationEngine
  {
private:
   string                       m_symbol;

   SFTSOrderBlockEngineConfig   m_config;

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
   //| Validate candidates and liquidity history.                      |
   //+------------------------------------------------------------------+
   bool ValidateInputs(
      SFTSOrderBlock       &candidates[],
      const int             candidate_count,
      SFTSLiquiditySweep   &liquidity_events[],
      const int             liquidity_event_count,
      ENUM_TIMEFRAMES      &timeframe,
      string               &error_message)
     {
      timeframe =
         PERIOD_CURRENT;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Order Block confirmation engine is not initialized.";

         return(false);
        }

      if(candidate_count <= 0 ||
         candidate_count >
            ArraySize(
               candidates))
        {
         error_message =
            "Order Block confirmation engine received an invalid candidate count.";

         return(false);
        }

      if(liquidity_event_count < 0 ||
         liquidity_event_count >
            ArraySize(
               liquidity_events))
        {
         error_message =
            "Order Block confirmation engine received an invalid liquidity-event count.";

         return(false);
        }

      timeframe =
         candidates[0].timeframe;

      if(!FTSIsValidTimeframe(
            timeframe))
        {
         error_message =
            "Order Block confirmation input timeframe is invalid.";

         return(false);
        }

      datetime previous_candidate_time =
         0;

      for(int i = 0;
          i < candidate_count;
          i++)
        {
         string candidate_error =
            "";

         if(!FTSValidateOrderBlock(
               candidates[i],
               candidate_error))
           {
            error_message =
               StringFormat(
                  "Order Block confirmation candidate %d is invalid: %s",
                  i,
                  candidate_error);

            return(false);
           }

         if(candidates[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Order Block confirmation candidate %d has a mismatched symbol.",
                  i);

            return(false);
           }

         if(candidates[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Order Block confirmation candidates contain mixed timeframes at index %d.",
                  i);

            return(false);
           }

         if(candidates[i].state !=
            FTS_ORDER_BLOCK_CANDIDATE)
           {
            error_message =
               StringFormat(
                  "Order Block input %d is not in candidate state.",
                  i);

            return(false);
           }

         if(candidates[i].active ||
            candidates[i].IsTerminal())
           {
            error_message =
               StringFormat(
                  "Order Block candidate %d has an invalid lifecycle state.",
                  i);

            return(false);
           }

         if(i > 0 &&
            candidates[i].candidate_time <
               previous_candidate_time)
           {
            error_message =
               "Order Block confirmation candidates are not chronological.";

            return(false);
           }

         for(int previous = 0;
             previous < i;
             previous++)
           {
            if(candidates[previous].order_block_id ==
               candidates[i].order_block_id)
              {
               error_message =
                  StringFormat(
                     "Order Block confirmation input contains duplicate candidate ID %I64u.",
                     candidates[i].order_block_id);

               return(false);
              }
           }

         previous_candidate_time =
            candidates[i].candidate_time;
        }

      datetime previous_liquidity_time =
         0;

      for(int i = 0;
          i < liquidity_event_count;
          i++)
        {
         string liquidity_error =
            "";

         if(!FTSValidateLiquiditySweep(
               liquidity_events[i],
               liquidity_error))
           {
            error_message =
               StringFormat(
                  "Order Block confirmation liquidity event %d is invalid: %s",
                  i,
                  liquidity_error);

            return(false);
           }

         if(liquidity_events[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Order Block confirmation liquidity event %d has a mismatched symbol.",
                  i);

            return(false);
           }

         if(liquidity_events[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Order Block confirmation liquidity events contain mixed timeframes at index %d.",
                  i);

            return(false);
           }

         if(i > 0 &&
            liquidity_events[i].event_time <
               previous_liquidity_time)
           {
            error_message =
               "Order Block confirmation liquidity events are not chronological.";

            return(false);
           }

         previous_liquidity_time =
            liquidity_events[i].event_time;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether structure evidence is directionally valid.       |
   //+------------------------------------------------------------------+
   bool HasValidStructureConfirmation(
      SFTSOrderBlock &candidate)
     {
      if(!candidate.structure_confirmed)
         return(false);

      string structure_error =
         "";

      if(!FTSValidateOrderBlockStructureReference(
            candidate.structure_reference,
            structure_error))
         return(false);

      if(candidate.direction ==
            FTS_ORDER_BLOCK_BULLISH &&
         candidate.structure_reference.break_direction !=
            FTS_BREAK_DIRECTION_BULLISH)
         return(false);

      if(candidate.direction ==
            FTS_ORDER_BLOCK_BEARISH &&
         candidate.structure_reference.break_direction !=
            FTS_BREAK_DIRECTION_BEARISH)
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether liquidity event supports candidate direction.    |
   //+------------------------------------------------------------------+
   bool IsLiquidityDirectionCompatible(
      SFTSOrderBlock      &candidate,
      SFTSLiquiditySweep  &liquidity_event)
     {
      if(liquidity_event.event_type ==
            FTS_LIQUIDITY_EVENT_SWEEP ||
         liquidity_event.event_type ==
            FTS_LIQUIDITY_EVENT_GRAB)
        {
         if(candidate.direction ==
               FTS_ORDER_BLOCK_BULLISH &&
            liquidity_event.swept_side ==
               FTS_LIQUIDITY_SELL_SIDE)
            return(true);

         if(candidate.direction ==
               FTS_ORDER_BLOCK_BEARISH &&
            liquidity_event.swept_side ==
               FTS_LIQUIDITY_BUY_SIDE)
            return(true);

         return(false);
        }

      if(liquidity_event.event_type ==
         FTS_LIQUIDITY_EVENT_BREAKOUT)
        {
         if(candidate.direction ==
               FTS_ORDER_BLOCK_BULLISH &&
            liquidity_event.swept_side ==
               FTS_LIQUIDITY_BUY_SIDE &&
            liquidity_event.related_break_direction ==
               FTS_BREAK_DIRECTION_BULLISH)
            return(true);

         if(candidate.direction ==
               FTS_ORDER_BLOCK_BEARISH &&
            liquidity_event.swept_side ==
               FTS_LIQUIDITY_SELL_SIDE &&
            liquidity_event.related_break_direction ==
               FTS_BREAK_DIRECTION_BEARISH)
            return(true);

         return(false);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether event timing can confirm candidate.              |
   //+------------------------------------------------------------------+
   bool IsLiquidityTimeCompatible(
      SFTSOrderBlock     &candidate,
      SFTSLiquiditySweep &liquidity_event)
     {
      if(liquidity_event.event_time >
         candidate.candidate_time)
         return(false);

      if(liquidity_event.event_time <
         candidate.origin.candle_time)
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether structural references are compatible.            |
   //+------------------------------------------------------------------+
   bool IsLiquidityStructureCompatible(
      SFTSOrderBlock     &candidate,
      SFTSLiquiditySweep &liquidity_event)
     {
      if(!liquidity_event.structure_confirmed)
         return(true);

      if(liquidity_event.related_break_direction ==
         FTS_BREAK_DIRECTION_NONE)
         return(false);

      if(candidate.direction ==
            FTS_ORDER_BLOCK_BULLISH &&
         liquidity_event.event_type ==
            FTS_LIQUIDITY_EVENT_BREAKOUT &&
         liquidity_event.related_break_direction !=
            FTS_BREAK_DIRECTION_BULLISH)
         return(false);

      if(candidate.direction ==
            FTS_ORDER_BLOCK_BEARISH &&
         liquidity_event.event_type ==
            FTS_LIQUIDITY_EVENT_BREAKOUT &&
         liquidity_event.related_break_direction !=
            FTS_BREAK_DIRECTION_BEARISH)
         return(false);

      if(liquidity_event.event_type ==
            FTS_LIQUIDITY_EVENT_GRAB &&
         liquidity_event.related_structure_break_type !=
            FTS_BREAK_CHOCH)
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find best matching liquidity event.                             |
   //+------------------------------------------------------------------+
   int FindBestLiquidityEvent(
      SFTSOrderBlock      &candidate,
      SFTSLiquiditySweep  &liquidity_events[],
      const int            liquidity_event_count,
      bool                &found_directional_candidate)
     {
      found_directional_candidate =
         false;

      int best_index =
         -1;

      long best_time_distance =
         0;

      for(int i = 0;
          i < liquidity_event_count;
          i++)
        {
         if(!IsLiquidityDirectionCompatible(
               candidate,
               liquidity_events[i]))
            continue;

         found_directional_candidate =
            true;

         if(!IsLiquidityTimeCompatible(
               candidate,
               liquidity_events[i]))
            continue;

         if(!IsLiquidityStructureCompatible(
               candidate,
               liquidity_events[i]))
            continue;

         const long time_distance =
            (long)(
               candidate.candidate_time-
               liquidity_events[i].event_time);

         if(best_index < 0 ||
            time_distance <
               best_time_distance)
           {
            best_index =
               i;

            best_time_distance =
               time_distance;
           }
        }

      return(best_index);
     }
    
    //+------------------------------------------------------------------+
//| Return whether a committed event can authorize an Order Block.   |
//+------------------------------------------------------------------+
bool IsUsableCommittedLiquidityEvent(
   const SFTSCommittedLiquidityEvent &committed_event)
  {
   if(!committed_event.valid ||
      !committed_event.immutable ||
      committed_event.liquidity_event_id == 0 ||
      committed_event.liquidity_pool_id == 0 ||
      StringLen(
         committed_event.fingerprint) == 0)
      return(false);

   if(committed_event.commit_state !=
         FTS_LIQUIDITY_COMMIT_STATE_COMMITTED &&
      committed_event.commit_state !=
         FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED)
      return(false);

   if(committed_event.commit_time <= 0 ||
      committed_event.confirmation_bar_time <= 0)
      return(false);

   string validation_error =
      "";

   if(!committed_event.Validate(
         validation_error))
      return(false);

   return(true);
  }

//+------------------------------------------------------------------+
//| Compare analytical and committed Liquidity source identities.    |
//+------------------------------------------------------------------+
bool IsCommittedLiquidityMatch(
   const SFTSLiquiditySweep         &analytical_event,
   const SFTSCommittedLiquidityEvent &committed_event)
  {
   if(!IsUsableCommittedLiquidityEvent(
         committed_event))
      return(false);

   if(analytical_event.symbol !=
      committed_event.symbol)
      return(false);

   if(analytical_event.timeframe !=
      committed_event.timeframe)
      return(false);

   if(analytical_event.pool_id !=
      committed_event.liquidity_pool_id)
      return(false);

   if(analytical_event.event_type !=
      committed_event.event_type)
      return(false);

   if(analytical_event.event_time !=
      committed_event.confirmation_bar_time)
      return(false);

   if(analytical_event.swept_side !=
      committed_event.side)
      return(false);

   const double price_tolerance =
      0.0000001;

   if(MathAbs(
         analytical_event.pool_level-
         committed_event.level) >
      price_tolerance)
      return(false);

   return(true);
  }

//+------------------------------------------------------------------+
//| Find exact committed provenance for an analytical Liquidity event.|
//+------------------------------------------------------------------+
int FindCommittedLiquidityEvent(
   const SFTSLiquiditySweep          &analytical_event,
   SFTSCommittedLiquidityEvent       &committed_events[],
   const int                          committed_event_count,
   bool                              &ambiguous_match)
  {
   ambiguous_match =
      false;

   int matched_index =
      -1;

   for(int i = 0;
       i < committed_event_count;
       i++)
     {
      if(!IsCommittedLiquidityMatch(
            analytical_event,
            committed_events[i]))
         continue;

      if(matched_index >= 0)
        {
         ambiguous_match =
            true;

         return(-1);
        }

      matched_index =
         i;
     }

   return(matched_index);
  }
    

    //+------------------------------------------------------------------+
//| Build immutable block-specific Liquidity provenance.             |
//+------------------------------------------------------------------+
bool BuildLiquidityReference(
   SFTSLiquiditySweep                 &analytical_event,
   SFTSCommittedLiquidityEvent        &committed_event,
   SFTSOrderBlockLiquidityReference   &reference,
   string                             &error_message)
  {
   reference.Reset();

   error_message =
      "";

   string analytical_error =
      "";

   if(!FTSValidateLiquiditySweep(
         analytical_event,
         analytical_error))
     {
      error_message =
         StringFormat(
            "Cannot build Order Block Liquidity reference from invalid "
            "analytical evidence: %s",
            analytical_error);

      return(false);
     }

   if(!IsUsableCommittedLiquidityEvent(
         committed_event))
     {
      error_message =
         "Cannot build Order Block Liquidity reference from an invalid "
         "or uncommitted Liquidity event.";

      return(false);
     }

   if(!IsCommittedLiquidityMatch(
         analytical_event,
         committed_event))
     {
      error_message =
         "Analytical Liquidity evidence does not match its committed "
         "Liquidity provenance.";

      return(false);
     }

   reference.liquidity_event_id =
      committed_event.liquidity_event_id;

   reference.liquidity_pool_id =
      committed_event.liquidity_pool_id;

   reference.liquidity_event_fingerprint =
      committed_event.fingerprint;

   reference.event_time =
      analytical_event.event_time;

   reference.timeframe =
      analytical_event.timeframe;

   reference.swept_side =
      analytical_event.swept_side;

   reference.event_type =
      analytical_event.event_type;

   reference.pool_level =
      analytical_event.pool_level;

   reference.penetration_price =
      analytical_event.penetration_price;

   reference.rejection_close =
      analytical_event.rejection_close;

   reference.structure_confirmed =
      analytical_event.structure_confirmed;

   reference.confirmed =
      analytical_event.confirmed;

   reference.valid =
      true;

   if(!FTSValidateOrderBlockLiquidityReference(
         reference,
         error_message))
     {
      reference.Reset();

      return(false);
     }

   return(true);
  }
    
   //+------------------------------------------------------------------+
   //| Resolve policy requirements.                                    |
   //+------------------------------------------------------------------+
   void ResolveRequirements(
      bool &structure_required,
      bool &liquidity_required)
     {
      structure_required =
         false;

      liquidity_required =
         false;

      switch(m_config.confirmation_mode)
        {
         case FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY:
            structure_required =
               true;
            return;

         case FTS_ORDER_BLOCK_CONFIRM_LIQUIDITY_ONLY:
            liquidity_required =
               true;
            return;

         case FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY:
            structure_required =
               true;

            liquidity_required =
               true;

            return;

         case FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY:
            return;
        }
     }

   //+------------------------------------------------------------------+
   //| Evaluate confirmation policy.                                   |
   //+------------------------------------------------------------------+
   bool EvaluateConfirmationPolicy(
      const bool structure_available,
      const bool liquidity_available)
     {
      switch(m_config.confirmation_mode)
        {
         case FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY:
            return(
               structure_available);

         case FTS_ORDER_BLOCK_CONFIRM_LIQUIDITY_ONLY:
            return(
               liquidity_available);

         case FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY:
            return(
               structure_available &&
               liquidity_available);

         case FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY:
            return(
               structure_available ||
               liquidity_available);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
//| Build one provenance-complete confirmation decision.             |
//+------------------------------------------------------------------+
bool BuildDecision(
   SFTSOrderBlock                      &candidate,
   SFTSLiquiditySweep                  &liquidity_events[],
   const int                            liquidity_event_count,
   SFTSCommittedLiquidityEvent         &committed_events[],
   const int                            committed_event_count,
   SFTSOrderBlockConfirmationDecision  &decision,
   string                              &error_message)
  {
   decision.Reset();

   error_message =
      "";

   decision.candidate_id =
      candidate.order_block_id;

   decision.direction =
      candidate.direction;

   decision.confirmation_mode =
      m_config.confirmation_mode;

   decision.decision_time =
      candidate.candidate_time;

   ResolveRequirements(
      decision.structure_required,
      decision.liquidity_required);

   decision.structure_available =
      HasValidStructureConfirmation(
         candidate);

   decision.structure_accepted =
      decision.structure_available;

   bool found_directional_candidate =
      false;

   decision.matched_liquidity_event_index =
      FindBestLiquidityEvent(
         candidate,
         liquidity_events,
         liquidity_event_count,
         found_directional_candidate);

   if(decision.matched_liquidity_event_index >= 0)
     {
      bool ambiguous_match =
         false;

      decision.matched_committed_liquidity_event_index =
         FindCommittedLiquidityEvent(
            liquidity_events[
               decision.matched_liquidity_event_index],
            committed_events,
            committed_event_count,
            ambiguous_match);

      if(ambiguous_match)
        {
         decision.matched_liquidity_event_index =
            -1;

         decision.matched_committed_liquidity_event_index =
            -1;

         decision.liquidity_available =
            false;

         decision.liquidity_accepted =
            false;

         decision.accepted =
            false;

         decision.rejection_reason =
            "Matched analytical Liquidity evidence has ambiguous committed provenance.";

         decision.valid =
            true;

         return(
            FTSValidateOrderBlockConfirmationDecision(
               decision,
               error_message));
        }
     }

   decision.liquidity_available =
      decision.matched_liquidity_event_index >= 0 &&
      decision.matched_committed_liquidity_event_index >= 0;

   decision.liquidity_accepted =
      decision.liquidity_available;

   decision.accepted =
      EvaluateConfirmationPolicy(
         decision.structure_available,
         decision.liquidity_available);

   if(!decision.accepted)
     {
      if(decision.structure_required &&
         !decision.structure_available &&
         decision.liquidity_required &&
         !decision.liquidity_available)
        {
         decision.rejection_reason =
            "Order Block lacks both required Structure and committed "
            "Liquidity confirmation.";
        }
      else if(decision.structure_required &&
              !decision.structure_available)
        {
         decision.rejection_reason =
            "Order Block lacks required Structure confirmation.";
        }
      else if(decision.liquidity_required &&
              !decision.liquidity_available)
        {
         if(decision.matched_liquidity_event_index >= 0 &&
            decision.matched_committed_liquidity_event_index < 0)
           {
            decision.rejection_reason =
               "Compatible analytical Liquidity evidence exists, but its "
               "immutable committed provenance is unavailable.";
           }
         else if(found_directional_candidate)
           {
            decision.rejection_reason =
               "Directional Liquidity evidence exists but is temporally, "
               "structurally, or provenance-incompatible.";
           }
         else
           {
            decision.rejection_reason =
               "Order Block lacks required committed Liquidity confirmation.";
           }
        }
      else
        {
         decision.rejection_reason =
            "Order Block does not satisfy the configured confirmation policy.";
        }
     }

   decision.valid =
      true;

   if(!FTSValidateOrderBlockConfirmationDecision(
         decision,
         error_message))
     {
      decision.valid =
         false;

      decision.error_message =
         error_message;

      return(false);
     }

   return(true);
  }
  
  

   //+------------------------------------------------------------------+
   //| Build confirmation lifecycle event.                             |
   //+------------------------------------------------------------------+
   bool BuildConfirmationEvent(
      SFTSOrderBlock      &candidate,
      const datetime       confirmation_time,
      SFTSOrderBlockEvent &event,
      string              &error_message)
     {
      event.Reset();

      error_message =
         "";

      event.event_id =
         m_next_event_id;

      event.order_block_id =
         candidate.order_block_id;

      event.symbol =
         candidate.symbol;

      event.timeframe =
         candidate.timeframe;

      event.event_type =
         FTS_ORDER_BLOCK_EVENT_CONFIRMED;

      event.previous_state =
         FTS_ORDER_BLOCK_CANDIDATE;

      event.resulting_state =
         FTS_ORDER_BLOCK_CONFIRMED;

      event.event_time =
         confirmation_time;

      event.event_bar_shift =
         MathMax(
            candidate.structure_reference.valid ?
            candidate.structure_reference.break_time ==
               candidate.candidate_time ?
               candidate.displacement.end_shift :
               candidate.creation_shift :
            candidate.creation_shift,
            1);

      event.event_price =
         candidate.structure_reference.valid ?
         candidate.structure_reference.confirmation_price :
         candidate.midpoint;

      event.zone_penetration =
         0.0;

      event.mitigation_percent =
         0.0;

      event.confirmed =
         true;

      event.valid =
         true;

      event.reason =
         "Order Block satisfied the configured confirmation policy.";

      if(!FTSValidateOrderBlockEvent(
            event,
            error_message))
        {
         event.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build activation lifecycle event.                               |
   //+------------------------------------------------------------------+
   bool BuildActivationEvent(
      SFTSOrderBlock      &block,
      const datetime       activation_time,
      SFTSOrderBlockEvent &event,
      string              &error_message)
     {
      event.Reset();

      error_message =
         "";

      event.event_id =
         m_next_event_id;

      event.order_block_id =
         block.order_block_id;

      event.symbol =
         block.symbol;

      event.timeframe =
         block.timeframe;

      event.event_type =
         FTS_ORDER_BLOCK_EVENT_ACTIVATED;

      event.previous_state =
         FTS_ORDER_BLOCK_CONFIRMED;

      event.resulting_state =
         FTS_ORDER_BLOCK_ACTIVE;

      event.event_time =
         activation_time;

      event.event_bar_shift =
         MathMax(
            block.displacement.end_shift,
            1);

      event.event_price =
         block.midpoint;

      event.zone_penetration =
         0.0;

      event.mitigation_percent =
         0.0;

      event.confirmed =
         true;

      event.valid =
         true;

      event.reason =
         "Confirmed Order Block activated for lifecycle tracking.";

      if(!FTSValidateOrderBlockEvent(
            event,
            error_message))
        {
         event.Reset();

         return(false);
        }

      return(true);
     }
     
     //+------------------------------------------------------------------+
//| Apply accepted provenance-complete confirmation to candidate.    |
//+------------------------------------------------------------------+
bool ConfirmCandidate(
   SFTSOrderBlock                     &candidate,
   SFTSLiquiditySweep                 &liquidity_events[],
   SFTSCommittedLiquidityEvent        &committed_events[],
   SFTSOrderBlockConfirmationDecision &decision,
   SFTSOrderBlock                     &confirmed_block,
   SFTSOrderBlockEvent                &confirmation_event,
   SFTSOrderBlockEvent                &activation_event,
   string                             &error_message)
  {
   confirmed_block.Reset();
   confirmation_event.Reset();
   activation_event.Reset();

   error_message =
      "";

   if(!decision.accepted)
     {
      error_message =
         "Cannot confirm a rejected Order Block candidate.";

      return(false);
     }

   confirmed_block =
      candidate;

   confirmed_block.structure_confirmed =
      decision.structure_accepted;

   confirmed_block.liquidity_confirmed =
      decision.liquidity_accepted;

   if(decision.liquidity_accepted)
     {
      if(decision.matched_liquidity_event_index < 0 ||
         decision.matched_liquidity_event_index >=
            ArraySize(
               liquidity_events))
        {
         error_message =
            "Accepted Order Block references unavailable analytical "
            "Liquidity evidence.";

         return(false);
        }

      if(decision.matched_committed_liquidity_event_index < 0 ||
         decision.matched_committed_liquidity_event_index >=
            ArraySize(
               committed_events))
        {
         error_message =
            "Accepted Order Block references unavailable committed "
            "Liquidity provenance.";

         return(false);
        }

      if(!BuildLiquidityReference(
            liquidity_events[
               decision.matched_liquidity_event_index],
            committed_events[
               decision.matched_committed_liquidity_event_index],
            confirmed_block.liquidity_reference,
            error_message))
         return(false);
     }
   else
     {
      confirmed_block.liquidity_reference.Reset();
     }

   const datetime confirmation_time =
      confirmed_block.candidate_time;

   confirmed_block.state =
      FTS_ORDER_BLOCK_CONFIRMED;

   confirmed_block.confirmation_time =
      confirmation_time;

   confirmed_block.last_update_time =
      confirmation_time;

   confirmed_block.active =
      false;

   if(!BuildConfirmationEvent(
         confirmed_block,
         confirmation_time,
         confirmation_event,
         error_message))
      return(false);

   m_next_event_id++;

   confirmed_block.state =
      FTS_ORDER_BLOCK_ACTIVE;

   confirmed_block.activation_time =
      confirmation_time;

   confirmed_block.last_update_time =
      confirmation_time;

   confirmed_block.active =
      true;

   confirmed_block.untouched =
      true;

   confirmed_block.mitigated =
      false;

   confirmed_block.fully_mitigated =
      false;

   confirmed_block.invalidated =
      false;

   confirmed_block.archived =
      false;

   confirmed_block.expired =
      false;

   if(!BuildActivationEvent(
         confirmed_block,
         confirmation_time,
         activation_event,
         error_message))
      return(false);

   m_next_event_id++;

   if(decision.liquidity_accepted &&
      !confirmed_block.liquidity_reference.HasCompleteProvenance())
     {
      error_message =
         "Confirmed Order Block lost immutable Liquidity provenance.";

      confirmed_block.Reset();
      confirmation_event.Reset();
      activation_event.Reset();

      return(false);
     }

   if(!FTSValidateOrderBlock(
         confirmed_block,
         error_message))
     {
      confirmed_block.Reset();
      confirmation_event.Reset();
      activation_event.Reset();

      return(false);
     }

   return(true);
  }

   //+------------------------------------------------------------------+
   //| Append confirmed block.                                         |
   //+------------------------------------------------------------------+
   bool AppendConfirmedBlock(
      SFTSOrderBlock &blocks[],
      int            &block_count,
      SFTSOrderBlock &block,
      string         &error_message)
     {
      error_message =
         "";

      if(block_count < 0 ||
         block_count >=
            FTS_MAX_ORDER_BLOCKS)
        {
         error_message =
            "Confirmed Order Block capacity has been reached.";

         return(false);
        }

      if(block_count >=
         ArraySize(
            blocks))
        {
         error_message =
            "Temporary confirmed Order Block storage is exhausted.";

         return(false);
        }

      blocks[block_count] =
         block;

      block_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append one lifecycle event.                                     |
   //+------------------------------------------------------------------+
   bool AppendEvent(
      SFTSOrderBlockEvent &events[],
      int                 &event_count,
      SFTSOrderBlockEvent &event,
      string              &error_message)
     {
      error_message =
         "";

      if(event_count < 0 ||
         event_count >=
            FTS_MAX_ORDER_BLOCK_EVENTS)
        {
         error_message =
            "Order Block confirmation event capacity has been reached.";

         return(false);
        }

      if(event_count >=
         ArraySize(
            events))
        {
         error_message =
            "Temporary Order Block confirmation event storage is exhausted.";

         return(false);
        }

      events[event_count] =
         event;

      event_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Sort lifecycle events chronologically.                          |
   //+------------------------------------------------------------------+
   void SortEventsChronologically(
      SFTSOrderBlockEvent &events[],
      const int            event_count)
     {
      for(int i = 1;
          i < event_count;
          i++)
        {
         SFTSOrderBlockEvent key =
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
                    events[j].order_block_id >
                    key.order_block_id)
              {
               move_right =
                  true;
              }
            else if(events[j].event_time ==
                    key.event_time &&
                    events[j].order_block_id ==
                       key.order_block_id &&
                    (int)events[j].event_type >
                       (int)key.event_type)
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
   //| Count accepted confirmed block.                                 |
   //+------------------------------------------------------------------+
   void CountConfirmedBlock(
      SFTSOrderBlock                    &block,
      SFTSOrderBlockConfirmationResult  &result)
     {
      if(block.structure_confirmed)
         result.structure_confirmed_count++;

      if(block.liquidity_confirmed)
         result.liquidity_confirmed_count++;

      if(block.structure_confirmed &&
         block.liquidity_confirmed)
         result.dual_confirmed_count++;

      if(block.direction ==
         FTS_ORDER_BLOCK_BULLISH)
         result.bullish_confirmed_count++;
      else if(block.direction ==
              FTS_ORDER_BLOCK_BEARISH)
         result.bearish_confirmed_count++;

      if(block.block_class ==
         FTS_ORDER_BLOCK_CONTINUATION)
         result.continuation_confirmed_count++;
      else if(block.block_class ==
              FTS_ORDER_BLOCK_REVERSAL)
         result.reversal_confirmed_count++;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOrderBlockConfirmationEngine()
     {
      m_symbol =
         "";

      m_next_event_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize confirmation engine.                                 |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                 symbol,
      SFTSOrderBlockEngineConfig  &configuration,
      string                      &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Order Block confirmation engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Order Block confirmation engine symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_next_event_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down confirmation engine.                                  |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_next_event_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Confirm candidates against supplied liquidity events.           |
   //+------------------------------------------------------------------+
   bool Confirm(
      SFTSOrderBlock                    &candidates[],
      const int                          candidate_count,
      SFTSLiquiditySweep                &liquidity_events[],
      const int                          liquidity_event_count,
      SFTSCommittedLiquidityEvent       &committed_events[],
      const int                          committed_event_count,
      SFTSOrderBlockStatistics          &statistics,
      SFTSOrderBlockConfirmationResult  &result,
      string                            &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.scan_time =
         SafeCurrentTime();

      ENUM_TIMEFRAMES timeframe =
         PERIOD_CURRENT;

      if(!ValidateInputs(
            candidates,
            candidate_count,
            liquidity_events,
            liquidity_event_count,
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

      if(committed_event_count < 0 ||
         committed_event_count >
            ArraySize(
               committed_events))
        {
         error_message =
            "Order Block confirmation received an invalid committed Liquidity-event count.";

         statistics.last_failure_time =
            result.scan_time;

         statistics.last_error =
            error_message;

         result.error_message =
            error_message;

         return(false);
        }

      const bool immutable_liquidity_required =
         m_config.require_liquidity_confirmation ||
         m_config.confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_LIQUIDITY_ONLY ||
         m_config.confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY;

      if(liquidity_event_count > 0 &&
         committed_event_count <= 0 &&
         immutable_liquidity_required)
        {
         error_message =
            "Order Block confirmation requires immutable committed Liquidity provenance, but none was supplied.";

         statistics.last_failure_time =
            result.scan_time;

         statistics.last_error =
            error_message;

         result.error_message =
            error_message;

         return(false);
        }

      for(int committed_index = 0;
          committed_index < committed_event_count;
          committed_index++)
        {
         if(!IsUsableCommittedLiquidityEvent(
               committed_events[committed_index]))
           {
            error_message =
               StringFormat(
                  "Committed Liquidity event %d is invalid or not authoritative.",
                  committed_index);

            statistics.last_failure_time =
               result.scan_time;

            statistics.last_error =
               error_message;

            result.error_message =
               error_message;

            return(false);
           }

         if(committed_events[committed_index].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Committed Liquidity event %d has a mismatched symbol.",
                  committed_index);

            statistics.last_failure_time =
               result.scan_time;

            statistics.last_error =
               error_message;

            result.error_message =
               error_message;

            return(false);
           }

         if(committed_events[committed_index].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Committed Liquidity event %d has a mismatched timeframe.",
                  committed_index);

            statistics.last_failure_time =
               result.scan_time;

            statistics.last_error =
               error_message;

            result.error_message =
               error_message;

            return(false);
           }
        }

      result.symbol =
         m_symbol;

      result.timeframe =
         timeframe;

      result.input_candidate_count =
         candidate_count;

      result.input_liquidity_event_count =
         liquidity_event_count;

      result.liquidity_history_supplied =
         liquidity_event_count > 0;

      result.input_valid =
         true;

      if(ArrayResize(
            result.decisions,
            candidate_count) !=
         candidate_count)
        {
         error_message =
            "Unable to allocate Order Block confirmation decisions.";

         result.error_message =
            error_message;

         return(false);
        }

      SFTSOrderBlock temporary_confirmed_blocks[];

      if(ArrayResize(
            temporary_confirmed_blocks,
            candidate_count) !=
         candidate_count)
        {
         error_message =
            "Unable to allocate temporary confirmed Order Block storage.";

         result.error_message =
            error_message;

         return(false);
        }

      const int maximum_events =
         MathMin(
            candidate_count*2,
            FTS_MAX_ORDER_BLOCK_EVENTS);

      SFTSOrderBlockEvent temporary_events[];

      if(ArrayResize(
            temporary_events,
            maximum_events) !=
         maximum_events)
        {
         ArrayFree(
            temporary_confirmed_blocks);

         error_message =
            "Unable to allocate temporary Order Block confirmation events.";

         result.error_message =
            error_message;

         return(false);
        }

      int confirmed_block_count =
         0;

      int event_count =
         0;

      for(int candidate_index = 0;
          candidate_index < candidate_count;
          candidate_index++)
        {
         result.evaluated_candidate_count++;

         SFTSOrderBlockConfirmationDecision decision;
         decision.Reset();

         string decision_error =
            "";

         if(!BuildDecision(
            candidates[candidate_index],
            liquidity_events,
            liquidity_event_count,
            committed_events,
            committed_event_count,
            decision,
            decision_error))
           {
            ArrayFree(
               temporary_confirmed_blocks);

            ArrayFree(
               temporary_events);

            error_message =
               StringFormat(
                  "Unable to evaluate Order Block candidate %I64u: %s",
                  candidates[candidate_index].order_block_id,
                  decision_error);

            result.error_message =
               error_message;

            statistics.last_failure_time =
               result.scan_time;

            statistics.last_error =
               error_message;

            return(false);
           }

         result.decisions[candidate_index] =
            decision;

         if(!decision.accepted)
           {
            result.rejected_candidate_count++;

            statistics.candidates_rejected++;

            if(decision.structure_required &&
               !decision.structure_available)
               result.no_structure_rejection_count++;

            if(decision.liquidity_required &&
               !decision.liquidity_available)
              {
               result.no_liquidity_rejection_count++;

               if(StringFind(
                     decision.rejection_reason,
                     "incompatible") >= 0)
                  result.incompatible_liquidity_rejection_count++;
              }

            continue;
           }

         SFTSOrderBlock confirmed_block;
         confirmed_block.Reset();

         SFTSOrderBlockEvent confirmation_event;
         confirmation_event.Reset();

         SFTSOrderBlockEvent activation_event;
         activation_event.Reset();

         string confirmation_error =
            "";

      if(!ConfirmCandidate(
            candidates[candidate_index],
            liquidity_events,
            committed_events,
            decision,
            confirmed_block,
            confirmation_event,
            activation_event,
            confirmation_error))
           {
            ArrayFree(
               temporary_confirmed_blocks);

            ArrayFree(
               temporary_events);

            error_message =
               StringFormat(
                  "Unable to confirm Order Block candidate %I64u: %s",
                  candidates[candidate_index].order_block_id,
                  confirmation_error);

            result.error_message =
               error_message;

            statistics.last_failure_time =
               result.scan_time;

            statistics.last_error =
               error_message;

            return(false);
           }

         if(!AppendConfirmedBlock(
               temporary_confirmed_blocks,
               confirmed_block_count,
               confirmed_block,
               confirmation_error))
           {
            ArrayFree(
               temporary_confirmed_blocks);

            ArrayFree(
               temporary_events);

            error_message =
               confirmation_error;

            result.error_message =
               error_message;

            return(false);
           }

         if(!AppendEvent(
               temporary_events,
               event_count,
               confirmation_event,
               confirmation_error))
           {
            ArrayFree(
               temporary_confirmed_blocks);

            ArrayFree(
               temporary_events);

            error_message =
               confirmation_error;

            result.error_message =
               error_message;

            return(false);
           }

         if(!AppendEvent(
               temporary_events,
               event_count,
               activation_event,
               confirmation_error))
           {
            ArrayFree(
               temporary_confirmed_blocks);

            ArrayFree(
               temporary_events);

            error_message =
               confirmation_error;

            result.error_message =
               error_message;

            return(false);
           }

         result.accepted_candidate_count++;

         result.confirmation_event_count++;

         result.activation_event_count++;

         CountConfirmedBlock(
            confirmed_block,
            result);

         statistics.confirmed_blocks++;

         if(confirmed_block.direction ==
            FTS_ORDER_BLOCK_BULLISH)
            statistics.bullish_blocks++;
         else
            statistics.bearish_blocks++;

         if(confirmed_block.scope ==
            FTS_ORDER_BLOCK_INTERNAL)
            statistics.internal_blocks++;
         else
            statistics.external_blocks++;

         if(confirmed_block.block_class ==
            FTS_ORDER_BLOCK_CONTINUATION)
            statistics.continuation_blocks++;
         else if(confirmed_block.block_class ==
                 FTS_ORDER_BLOCK_REVERSAL)
            statistics.reversal_blocks++;

         if(confirmed_block.structure_confirmed)
            statistics.structure_confirmed_blocks++;

         if(confirmed_block.liquidity_confirmed)
            statistics.liquidity_confirmed_blocks++;

         if(confirmed_block.displacement_confirmed)
            statistics.displacement_confirmed_blocks++;

         statistics.active_blocks++;

         statistics.untouched_blocks++;

         statistics.last_confirmation_time =
            confirmed_block.confirmation_time;
        }

      if(confirmed_block_count > 0)
        {
         if(ArrayResize(
               result.confirmed_blocks,
               confirmed_block_count) !=
            confirmed_block_count)
           {
            ArrayFree(
               temporary_confirmed_blocks);

            ArrayFree(
               temporary_events);

            error_message =
               "Unable to allocate final confirmed Order Block storage.";

            result.error_message =
               error_message;

            return(false);
           }

         for(int i = 0;
             i < confirmed_block_count;
             i++)
           {
            result.confirmed_blocks[i] =
               temporary_confirmed_blocks[i];
           }

         result.first_confirmation_time =
            result.confirmed_blocks[0].confirmation_time;

         result.last_confirmation_time =
            result.confirmed_blocks[
               confirmed_block_count-1].confirmation_time;
        }

      ArrayFree(
         temporary_confirmed_blocks);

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
               "Unable to allocate final Order Block confirmation-event storage.";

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
        }

      ArrayFree(
         temporary_events);

      result.total_event_count =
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

      string validation_error =
         "";

      if(!FTSValidateOrderBlockConfirmationResult(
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
   //| Confirm candidates without Liquidity evidence.                   |
   //+------------------------------------------------------------------+
   bool Confirm(
      SFTSOrderBlock                    &candidates[],
      const int                          candidate_count,
      SFTSOrderBlockStatistics          &statistics,
      SFTSOrderBlockConfirmationResult  &result,
      string                            &error_message)
     {
      SFTSLiquiditySweep empty_liquidity_events[];
      SFTSCommittedLiquidityEvent empty_committed_events[];

       return(
         Confirm(
         candidates,
         candidate_count,
         empty_liquidity_events,
         0,
         empty_committed_events,
         0,
         statistics,
         result,
         error_message));
       }

//+------------------------------------------------------------------+
//| Confirm candidate result with analytical and committed Liquidity.|
//+------------------------------------------------------------------+
bool Confirm(
   SFTSOrderBlockCandidateDetectionResult &candidate_result,
   SFTSLiquiditySweep                     &liquidity_events[],
   const int                               liquidity_event_count,
   SFTSCommittedLiquidityEvent            &committed_events[],
   const int                               committed_event_count,
   SFTSOrderBlockStatistics               &statistics,
   SFTSOrderBlockConfirmationResult       &result,
   string                                 &error_message)
  {
   result.Reset();

   error_message =
      "";

   string candidate_error =
      "";

   if(!FTSValidateOrderBlockCandidateDetectionResult(
         candidate_result,
         candidate_error))
     {
      error_message =
         StringFormat(
            "Cannot confirm invalid Order Block candidate result: %s",
            candidate_error);

      result.error_message =
         error_message;

      return(false);
     }

   if(candidate_result.detected_candidate_count <= 0)
     {
      error_message =
         "Order Block candidate result contains no candidates.";

      result.error_message =
         error_message;

      return(false);
     }

   return(
      Confirm(
         candidate_result.candidates,
         candidate_result.detected_candidate_count,
         liquidity_events,
         liquidity_event_count,
         committed_events,
         committed_event_count,
         statistics,
         result,
         error_message));
  }

   //+------------------------------------------------------------------+
   //| Confirm Part 2 result from Liquidity Engine event history.       |
   //+------------------------------------------------------------------+
   bool Confirm(
      SFTSOrderBlockCandidateDetectionResult &candidate_result,
      SFTSLiquidityEventHistory              &liquidity_history,
      SFTSOrderBlockStatistics               &statistics,
      SFTSOrderBlockConfirmationResult       &result,
      string                                 &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!liquidity_history.valid)
        {
         error_message =
            "Cannot confirm Order Blocks from invalid liquidity-event history.";

         result.error_message =
            error_message;

         return(false);
        }

      if(liquidity_history.copied_count <= 0 ||
         liquidity_history.copied_count >
            ArraySize(
               liquidity_history.events))
        {
         error_message =
            "Liquidity-event history count is invalid.";

         result.error_message =
            error_message;

         return(false);
        }

      SFTSCommittedLiquidityEvent empty_committed_events[];

      return(
         Confirm(
            candidate_result,
            liquidity_history.events,
            liquidity_history.copied_count,
            empty_committed_events,
            0,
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
   //| Return confirmation mode.                                       |
   //+------------------------------------------------------------------+
   ENUM_FTS_ORDER_BLOCK_CONFIRMATION_MODE ConfirmationMode()
     {
      return(
         m_config.confirmation_mode);
     }

   //+------------------------------------------------------------------+
   //| Return next temporary event identifier.                         |
   //+------------------------------------------------------------------+
   ulong NextEventId()
     {
      return(m_next_event_id);
     }
  };
  
  //+------------------------------------------------------------------+
//| One copied Order Block lifecycle update.                         |
//+------------------------------------------------------------------+
struct SFTSOrderBlockLifecycleUpdate
  {
   SFTSOrderBlock original_block;
   SFTSOrderBlock updated_block;

   ENUM_FTS_ORDER_BLOCK_EVENT_TYPE terminal_event_type;

   datetime                       first_evaluated_bar_time;
   datetime                       last_evaluated_bar_time;

   int                            evaluated_bar_count;
   int                            touch_event_count;
   int                            partial_mitigation_event_count;
   int                            full_mitigation_event_count;
   int                            invalidation_event_count;
   int                            expiry_event_count;
   int                            archival_event_count;

   double                         maximum_penetrated_depth;
   double                         maximum_mitigation_percent;

   bool                           changed;
   bool                           terminal;
   bool                           valid;

   string                         error_message;

   //+------------------------------------------------------------------+
   //| Reset lifecycle update.                                         |
   //+------------------------------------------------------------------+
   void Reset()
     {
      original_block.Reset();
      updated_block.Reset();

      terminal_event_type =
         FTS_ORDER_BLOCK_EVENT_NONE;

      first_evaluated_bar_time =
         0;

      last_evaluated_bar_time =
         0;

      evaluated_bar_count =
         0;

      touch_event_count =
         0;

      partial_mitigation_event_count =
         0;

      full_mitigation_event_count =
         0;

      invalidation_event_count =
         0;

      expiry_event_count =
         0;

      archival_event_count =
         0;

      maximum_penetrated_depth =
         0.0;

      maximum_mitigation_percent =
         0.0;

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
//| Complete Order Block lifecycle result.                           |
//+------------------------------------------------------------------+
struct SFTSOrderBlockLifecycleResult
  {
   SFTSOrderBlockLifecycleUpdate updates[];
   SFTSOrderBlockEvent           events[];

   string                        symbol;
   ENUM_TIMEFRAMES               timeframe;

   int                           input_block_count;
   int                           input_bar_count;

   int                           evaluated_block_count;
   int                           skipped_terminal_block_count;

   int                           active_block_count_after_scan;
   int                           touched_block_count;
   int                           partially_mitigated_block_count;
   int                           fully_mitigated_block_count;
   int                           invalidated_block_count;
   int                           expired_block_count;
   int                           archived_block_count;

   int                           touch_event_count;
   int                           partial_mitigation_event_count;
   int                           full_mitigation_event_count;
   int                           invalidation_event_count;
   int                           expiry_event_count;
   int                           archival_event_count;

   int                           total_event_count;
   int                           duplicate_event_count;

   datetime                      first_event_time;
   datetime                      last_event_time;
   datetime                      scan_time;

   bool                          input_valid;
   bool                          succeeded;
   bool                          valid;

   string                        error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         updates);

      ArrayFree(
         events);

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      input_block_count =
         0;

      input_bar_count =
         0;

      evaluated_block_count =
         0;

      skipped_terminal_block_count =
         0;

      active_block_count_after_scan =
         0;

      touched_block_count =
         0;

      partially_mitigated_block_count =
         0;

      fully_mitigated_block_count =
         0;

      invalidated_block_count =
         0;

      expired_block_count =
         0;

      archived_block_count =
         0;

      touch_event_count =
         0;

      partial_mitigation_event_count =
         0;

      full_mitigation_event_count =
         0;

      invalidation_event_count =
         0;

      expiry_event_count =
         0;

      archival_event_count =
         0;

      total_event_count =
         0;

      duplicate_event_count =
         0;

      first_event_time =
         0;

      last_event_time =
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
   //| Return whether one update exists.                               |
   //+------------------------------------------------------------------+
   bool HasUpdate(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < input_block_count &&
         index < ArraySize(
            updates));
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
         index < total_event_count &&
         index < ArraySize(
            events));
     }
  };

//+------------------------------------------------------------------+
//| Validate one Order Block lifecycle update.                       |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockLifecycleUpdate(
   SFTSOrderBlockLifecycleUpdate &update,
   string                        &error_message)
  {
   error_message =
      "";

   if(!update.valid)
     {
      error_message =
         "Order Block lifecycle update is not marked valid.";

      return(false);
     }

   string original_error =
      "";

   if(!FTSValidateOrderBlock(
         update.original_block,
         original_error))
     {
      error_message =
         StringFormat(
            "Original Order Block is invalid: %s",
            original_error);

      return(false);
     }

   string updated_error =
      "";

   if(!FTSValidateOrderBlock(
         update.updated_block,
         updated_error))
     {
      error_message =
         StringFormat(
            "Updated Order Block is invalid: %s",
            updated_error);

      return(false);
     }

   if(update.original_block.order_block_id !=
      update.updated_block.order_block_id)
     {
      error_message =
         "Order Block lifecycle update changed the block identifier.";

      return(false);
     }

   if(update.original_block.symbol !=
      update.updated_block.symbol)
     {
      error_message =
         "Order Block lifecycle update changed the block symbol.";

      return(false);
     }

   if(update.original_block.timeframe !=
      update.updated_block.timeframe)
     {
      error_message =
         "Order Block lifecycle update changed the block timeframe.";

      return(false);
     }

   if(update.evaluated_bar_count < 0 ||
      update.touch_event_count < 0 ||
      update.partial_mitigation_event_count < 0 ||
      update.full_mitigation_event_count < 0 ||
      update.invalidation_event_count < 0 ||
      update.expiry_event_count < 0 ||
      update.archival_event_count < 0)
     {
      error_message =
         "Order Block lifecycle update contains a negative counter.";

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
            "Order Block lifecycle evaluation timestamps are invalid.";

         return(false);
        }
     }

   if(!MathIsValidNumber(
         update.maximum_penetrated_depth) ||
      update.maximum_penetrated_depth < 0.0)
     {
      error_message =
         "Order Block lifecycle maximum penetration is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         update.maximum_mitigation_percent) ||
      update.maximum_mitigation_percent < 0.0 ||
      update.maximum_mitigation_percent > 100.0)
     {
      error_message =
         "Order Block lifecycle maximum mitigation is invalid.";

      return(false);
     }

   if(update.maximum_mitigation_percent <
      update.updated_block.mitigation_percent)
     {
      error_message =
         "Lifecycle update maximum mitigation is below updated block mitigation.";

      return(false);
     }

   if(update.terminal &&
      update.terminal_event_type ==
         FTS_ORDER_BLOCK_EVENT_NONE)
     {
      error_message =
         "Terminal Order Block update has no terminal event type.";

      return(false);
     }

   if(!update.changed &&
      update.terminal)
     {
      error_message =
         "Unchanged Order Block update cannot be terminal.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete Order Block lifecycle result.                  |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockLifecycleResult(
   SFTSOrderBlockLifecycleResult &result,
   string                        &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Order Block lifecycle scan did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Order Block lifecycle result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Order Block lifecycle input is invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Order Block lifecycle result symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Order Block lifecycle result timeframe is invalid.";

      return(false);
     }

   if(result.input_block_count <= 0 ||
      result.input_bar_count <= 0 ||
      result.evaluated_block_count < 0 ||
      result.skipped_terminal_block_count < 0 ||
      result.active_block_count_after_scan < 0 ||
      result.touched_block_count < 0 ||
      result.partially_mitigated_block_count < 0 ||
      result.fully_mitigated_block_count < 0 ||
      result.invalidated_block_count < 0 ||
      result.expired_block_count < 0 ||
      result.archived_block_count < 0 ||
      result.touch_event_count < 0 ||
      result.partial_mitigation_event_count < 0 ||
      result.full_mitigation_event_count < 0 ||
      result.invalidation_event_count < 0 ||
      result.expiry_event_count < 0 ||
      result.archival_event_count < 0 ||
      result.total_event_count < 0 ||
      result.duplicate_event_count < 0)
     {
      error_message =
         "Order Block lifecycle result contains an invalid counter.";

      return(false);
     }

   if(result.input_block_count !=
      ArraySize(
         result.updates))
     {
      error_message =
         StringFormat(
            "Order Block update count mismatch: blocks=%d updates=%d.",
            result.input_block_count,
            ArraySize(
               result.updates));

      return(false);
     }

   if(result.total_event_count !=
      ArraySize(
         result.events))
     {
      error_message =
         StringFormat(
            "Order Block event count mismatch: recorded=%d array=%d.",
            result.total_event_count,
            ArraySize(
               result.events));

      return(false);
     }

   const int classified_event_count =
      result.touch_event_count+
      result.partial_mitigation_event_count+
      result.full_mitigation_event_count+
      result.invalidation_event_count+
      result.expiry_event_count+
      result.archival_event_count;

   if(classified_event_count !=
      result.total_event_count)
     {
      error_message =
         "Order Block lifecycle event counters do not equal total events.";

      return(false);
     }

   if(result.evaluated_block_count+
      result.skipped_terminal_block_count !=
      result.input_block_count)
     {
      error_message =
         "Evaluated and skipped Order Block counts do not equal input blocks.";

      return(false);
     }

   if(result.total_event_count >
      FTS_MAX_ORDER_BLOCK_EVENTS)
     {
      error_message =
         "Order Block lifecycle result exceeds event capacity.";

      return(false);
     }

   for(int i = 0;
       i < result.input_block_count;
       i++)
     {
      string update_error =
         "";

      if(!FTSValidateOrderBlockLifecycleUpdate(
            result.updates[i],
            update_error))
        {
         error_message =
            StringFormat(
               "Order Block lifecycle update %d is invalid: %s",
               i,
               update_error);

         return(false);
        }
     }

   datetime previous_event_time =
      0;

   for(int i = 0;
       i < result.total_event_count;
       i++)
     {
      string event_error =
         "";

      if(!FTSValidateOrderBlockEvent(
            result.events[i],
            event_error))
        {
         error_message =
            StringFormat(
               "Order Block lifecycle event %d is invalid: %s",
               i,
               event_error);

         return(false);
        }

      if(result.events[i].symbol !=
         result.symbol)
        {
         error_message =
            "Order Block lifecycle event contains a mismatched symbol.";

         return(false);
        }

      if(result.events[i].timeframe !=
         result.timeframe)
        {
         error_message =
            "Order Block lifecycle event contains a mismatched timeframe.";

         return(false);
        }

      if(i > 0 &&
         result.events[i].event_time <
            previous_event_time)
        {
         error_message =
            "Order Block lifecycle events are not chronological.";

         return(false);
        }

      previous_event_time =
         result.events[i].event_time;
     }

   if(result.total_event_count > 0)
     {
      if(result.first_event_time !=
            result.events[0].event_time ||
         result.last_event_time !=
            result.events[
               result.total_event_count-1].event_time)
        {
         error_message =
            "Order Block lifecycle event boundaries are inconsistent.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable lifecycle-result summary.                        |
//+------------------------------------------------------------------+
string FTSOrderBlockLifecycleResultToString(
   SFTSOrderBlockLifecycleResult &result)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s blocks=%d bars=%d evaluated=%d "
         "skipped_terminal=%d active_after=%d touched=%d partial=%d "
         "full=%d invalidated=%d expired=%d archived=%d "
         "touch_events=%d partial_events=%d full_events=%d "
         "invalidation_events=%d expiry_events=%d archival_events=%d "
         "events=%d duplicates=%d valid=%s",
         result.symbol,
         EnumToString(
            result.timeframe),
         result.input_block_count,
         result.input_bar_count,
         result.evaluated_block_count,
         result.skipped_terminal_block_count,
         result.active_block_count_after_scan,
         result.touched_block_count,
         result.partially_mitigated_block_count,
         result.fully_mitigated_block_count,
         result.invalidated_block_count,
         result.expired_block_count,
         result.archived_block_count,
         result.touch_event_count,
         result.partial_mitigation_event_count,
         result.full_mitigation_event_count,
         result.invalidation_event_count,
         result.expiry_event_count,
         result.archival_event_count,
         result.total_event_count,
         result.duplicate_event_count,
         result.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Institutional Order Block lifecycle engine.                     |
//+------------------------------------------------------------------+
class CFTSOrderBlockLifecycleEngine
  {
private:
   string                       m_symbol;

   SFTSOrderBlockEngineConfig   m_config;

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
   //| Validate lifecycle inputs.                                      |
   //+------------------------------------------------------------------+
   bool ValidateInputs(
      SFTSOrderBlock     &blocks[],
      const int           block_count,
      SFTSTimeframeBar   &bars[],
      const int           bar_count,
      ENUM_TIMEFRAMES    &timeframe,
      string             &error_message)
     {
      timeframe =
         PERIOD_CURRENT;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Order Block lifecycle engine is not initialized.";

         return(false);
        }

      if(block_count <= 0 ||
         block_count >
            ArraySize(
               blocks))
        {
         error_message =
            "Order Block lifecycle engine received an invalid block count.";

         return(false);
        }

      if(bar_count <= 0 ||
         bar_count >
            ArraySize(
               bars))
        {
         error_message =
            "Order Block lifecycle engine received an invalid bar count.";

         return(false);
        }

      timeframe =
         bars[0].timeframe;

      if(!FTSIsValidTimeframe(
            timeframe))
        {
         error_message =
            "Order Block lifecycle timeframe is invalid.";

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
                  "Order Block lifecycle bar %d is invalid: %s",
                  i,
                  bar_error);

            return(false);
           }

         if(bars[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Order Block lifecycle bar %d has a mismatched symbol.",
                  i);

            return(false);
           }

         if(bars[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Order Block lifecycle bars contain mixed timeframes at index %d.",
                  i);

            return(false);
           }

         if(i < bar_count-1)
           {
            if(bars[i].open_time <=
               bars[i+1].open_time)
              {
               error_message =
                  "Order Block lifecycle bars are not descending by time.";

               return(false);
              }

            if(bars[i].shift >=
               bars[i+1].shift)
              {
               error_message =
                  "Order Block lifecycle bar shifts are not increasing with age.";

               return(false);
              }
           }
        }

      datetime previous_block_time =
         0;

      for(int i = 0;
          i < block_count;
          i++)
        {
         string block_error =
            "";

         if(!FTSValidateOrderBlock(
               blocks[i],
               block_error))
           {
            error_message =
               StringFormat(
                  "Order Block lifecycle input block %d is invalid: %s",
                  i,
                  block_error);

            return(false);
           }

         if(blocks[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Order Block lifecycle input block %d has a mismatched symbol.",
                  i);

            return(false);
           }

         if(blocks[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Order Block lifecycle block %d has a mismatched timeframe.",
                  i);

            return(false);
           }

         if(i > 0 &&
            blocks[i].activation_time <
               previous_block_time)
           {
            error_message =
               "Order Block lifecycle input blocks are not chronological.";

            return(false);
           }

         for(int previous = 0;
             previous < i;
             previous++)
           {
            if(blocks[previous].order_block_id ==
               blocks[i].order_block_id)
              {
               error_message =
                  StringFormat(
                     "Order Block lifecycle input contains duplicate block ID %I64u.",
                     blocks[i].order_block_id);

               return(false);
              }
           }

         previous_block_time =
            blocks[i].activation_time;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Normalize lifecycle-update terminal metadata.                   |
   //|                                                                  |
   //| The updated block can already be terminal while this particular |
   //| scan produced no transition. In that case the update is          |
   //| unchanged and must not claim a new terminal event.               |
   //+------------------------------------------------------------------+
   void NormalizeLifecycleUpdateTerminalState(
      SFTSOrderBlockLifecycleUpdate &update)
     {
      if(!update.changed)
        {
         update.terminal =
            false;

         update.terminal_event_type =
            FTS_ORDER_BLOCK_EVENT_NONE;

         return;
        }

      if(IsTerminalBlock(
            update.updated_block))
        {
         update.terminal =
            true;

         return;
        }

      update.terminal =
         false;

      update.terminal_event_type =
         FTS_ORDER_BLOCK_EVENT_NONE;
     }

   //+------------------------------------------------------------------+
   //| Return whether a block is already terminal.                     |
   //+------------------------------------------------------------------+
   bool IsTerminalBlock(
      SFTSOrderBlock &block)
     {
      return(
         block.IsTerminal() ||
         block.state ==
            FTS_ORDER_BLOCK_FULLY_MITIGATED ||
         block.state ==
            FTS_ORDER_BLOCK_INVALIDATED ||
         block.state ==
            FTS_ORDER_BLOCK_ARCHIVED ||
         block.state ==
            FTS_ORDER_BLOCK_EXPIRED);
     }

   //+------------------------------------------------------------------+
   //| Return whether bar overlaps the Order Block zone.               |
   //+------------------------------------------------------------------+
   bool BarTouchesBlock(
      SFTSTimeframeBar &bar,
      SFTSOrderBlock   &block)
     {
      return(
         bar.high >=
            block.zone_low &&
         bar.low <=
            block.zone_high);
     }

   //+------------------------------------------------------------------+
   //| Resolve the mitigation test price.                              |
   //+------------------------------------------------------------------+
   double ResolveMitigationPrice(
      SFTSTimeframeBar &bar,
      SFTSOrderBlock   &block)
     {
      if(m_config.mitigation_mode ==
         FTS_ORDER_BLOCK_MITIGATION_WICK)
        {
         if(block.direction ==
            FTS_ORDER_BLOCK_BULLISH)
            return(bar.low);

         return(bar.high);
        }

      if(m_config.mitigation_mode ==
         FTS_ORDER_BLOCK_MITIGATION_CLOSE)
         return(bar.close);

      if(block.direction ==
         FTS_ORDER_BLOCK_BULLISH)
         return(
            MathMin(
               bar.open,
               bar.close));

      return(
         MathMax(
            bar.open,
            bar.close));
     }

   //+------------------------------------------------------------------+
   //| Calculate penetration depth.                                    |
   //+------------------------------------------------------------------+
   double CalculatePenetratedDepth(
      SFTSTimeframeBar &bar,
      SFTSOrderBlock   &block)
     {
      const double mitigation_price =
         ResolveMitigationPrice(
            bar,
            block);

      double depth =
         0.0;

      if(block.direction ==
         FTS_ORDER_BLOCK_BULLISH)
        {
         depth =
            block.zone_high-
            mitigation_price;
        }
      else
        {
         depth =
            mitigation_price-
            block.zone_low;
        }

      return(
         MathMax(
            0.0,
            MathMin(
               block.zone_width,
               depth)));
     }

   //+------------------------------------------------------------------+
   //| Convert penetration depth to mitigation percentage.             |
   //+------------------------------------------------------------------+
   double CalculateMitigationPercent(
      const double         penetration_depth,
      SFTSOrderBlock      &block)
     {
      if(block.zone_width <= 0.0)
         return(0.0);

      return(
         MathMax(
            0.0,
            MathMin(
               100.0,
               100.0*
               penetration_depth/
               block.zone_width)));
     }

   //+------------------------------------------------------------------+
   //| Return whether one bar invalidates a block.                     |
   //+------------------------------------------------------------------+
   bool BarInvalidatesBlock(
      SFTSTimeframeBar &bar,
      SFTSOrderBlock   &block)
     {
      if(block.direction ==
         FTS_ORDER_BLOCK_BULLISH)
        {
         if(m_config.invalidation_mode ==
            FTS_ORDER_BLOCK_INVALIDATE_WICK_THROUGH)
           {
            return(
               bar.low <
               block.invalidation_level);
           }

         if(m_config.invalidation_mode ==
            FTS_ORDER_BLOCK_INVALIDATE_CLOSE_THROUGH)
           {
            return(
               bar.close <
               block.invalidation_level);
           }

         const double body_high =
            MathMax(
               bar.open,
               bar.close);

         return(
            body_high <
            block.invalidation_level);
        }

      if(block.direction ==
         FTS_ORDER_BLOCK_BEARISH)
        {
         if(m_config.invalidation_mode ==
            FTS_ORDER_BLOCK_INVALIDATE_WICK_THROUGH)
           {
            return(
               bar.high >
               block.invalidation_level);
           }

         if(m_config.invalidation_mode ==
            FTS_ORDER_BLOCK_INVALIDATE_CLOSE_THROUGH)
           {
            return(
               bar.close >
               block.invalidation_level);
           }

         const double body_low =
            MathMin(
               bar.open,
               bar.close);

         return(
            body_low >
            block.invalidation_level);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Resolve invalidation event price.                               |
   //+------------------------------------------------------------------+
   double ResolveInvalidationPrice(
      SFTSTimeframeBar &bar,
      SFTSOrderBlock   &block)
     {
      if(m_config.invalidation_mode ==
         FTS_ORDER_BLOCK_INVALIDATE_CLOSE_THROUGH)
         return(bar.close);

      if(m_config.invalidation_mode ==
         FTS_ORDER_BLOCK_INVALIDATE_BODY_THROUGH)
        {
         if(block.direction ==
            FTS_ORDER_BLOCK_BULLISH)
            return(
               MathMax(
                  bar.open,
                  bar.close));

         return(
            MathMin(
               bar.open,
               bar.close));
        }

      if(block.direction ==
         FTS_ORDER_BLOCK_BULLISH)
         return(bar.low);

      return(bar.high);
     }

   //+------------------------------------------------------------------+
   //| Build lifecycle event.                                          |
   //+------------------------------------------------------------------+
   bool BuildEvent(
      SFTSOrderBlock                   &block,
      const ENUM_FTS_ORDER_BLOCK_EVENT_TYPE event_type,
      const ENUM_FTS_ORDER_BLOCK_STATE previous_state,
      const ENUM_FTS_ORDER_BLOCK_STATE resulting_state,
      const datetime                   event_time,
      const int                        event_bar_shift,
      const double                     event_price,
      const double                     penetration,
      const double                     mitigation_percent,
      const string                     reason,
      SFTSOrderBlockEvent             &event,
      string                          &error_message)
     {
      event.Reset();

      error_message =
         "";

      event.event_id =
         m_next_event_id;

      event.order_block_id =
         block.order_block_id;

      event.symbol =
         block.symbol;

      event.timeframe =
         block.timeframe;

      event.event_type =
         event_type;

      event.previous_state =
         previous_state;

      event.resulting_state =
         resulting_state;

      event.event_time =
         event_time;

      event.event_bar_shift =
         MathMax(
            event_bar_shift,
            1);

      event.event_price =
         event_price;

      event.zone_penetration =
         MathMax(
            0.0,
            penetration);

      event.mitigation_percent =
         MathMax(
            0.0,
            MathMin(
               100.0,
               mitigation_percent));

      event.confirmed =
         true;

      event.valid =
         true;

      event.reason =
         reason;

      event.error_message =
         "";

      if(!FTSValidateOrderBlockEvent(
            event,
            error_message))
        {
         event.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether event already exists.                            |
   //+------------------------------------------------------------------+
   bool ContainsDuplicateEvent(
      SFTSOrderBlockEvent &events[],
      const int            event_count,
      SFTSOrderBlockEvent &candidate)
     {
      for(int i = 0;
          i < event_count;
          i++)
        {
         if(events[i].order_block_id !=
            candidate.order_block_id)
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
   //| Append one event.                                               |
   //+------------------------------------------------------------------+
   bool AppendEvent(
      SFTSOrderBlockEvent &events[],
      int                 &event_count,
      SFTSOrderBlockEvent &event,
      string              &error_message)
     {
      error_message =
         "";

      if(event_count < 0 ||
         event_count >=
            FTS_MAX_ORDER_BLOCK_EVENTS)
        {
         error_message =
            "Order Block lifecycle event capacity has been reached.";

         return(false);
        }

      if(event_count >=
         ArraySize(
            events))
        {
         error_message =
            "Temporary Order Block lifecycle event storage is exhausted.";

         return(false);
        }

      events[event_count] =
         event;

      event_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append event unless duplicate.                                  |
   //+------------------------------------------------------------------+
   bool AppendUniqueEvent(
      SFTSOrderBlockEvent          &events[],
      int                          &event_count,
      SFTSOrderBlockEvent          &event,
      SFTSOrderBlockLifecycleResult &result,
      string                       &error_message)
     {
      error_message =
         "";

      if(ContainsDuplicateEvent(
            events,
            event_count,
            event))
        {
         result.duplicate_event_count++;

         return(true);
        }

      if(!AppendEvent(
            events,
            event_count,
            event,
            error_message))
         return(false);

      m_next_event_id++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Apply first touch.                                              |
   //+------------------------------------------------------------------+
   bool ApplyTouch(
      SFTSTimeframeBar               &bar,
      SFTSOrderBlockLifecycleUpdate  &update,
      SFTSOrderBlockEvent            &event,
      string                         &error_message)
     {
      event.Reset();

      error_message =
         "";

      const ENUM_FTS_ORDER_BLOCK_STATE previous_state =
         update.updated_block.state;

      if(update.updated_block.first_touch_time <= 0)
         update.updated_block.first_touch_time =
            bar.open_time;

      update.updated_block.touch_count++;

      update.updated_block.untouched =
         false;

      update.updated_block.last_update_time =
         bar.open_time;

      update.changed =
         true;

      update.touch_event_count++;

      return(
         BuildEvent(
            update.updated_block,
            FTS_ORDER_BLOCK_EVENT_TOUCHED,
            previous_state,
            previous_state,
            bar.open_time,
            bar.shift,
            ResolveMitigationPrice(
               bar,
               update.updated_block),
            0.0,
            update.updated_block.mitigation_percent,
            "Price touched the active Order Block zone.",
            event,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Apply partial mitigation.                                       |
   //+------------------------------------------------------------------+
   bool ApplyPartialMitigation(
      SFTSTimeframeBar               &bar,
      const double                    penetration_depth,
      const double                    mitigation_percent,
      SFTSOrderBlockLifecycleUpdate  &update,
      SFTSOrderBlockEvent            &event,
      string                         &error_message)
     {
      event.Reset();

      error_message =
         "";

      const ENUM_FTS_ORDER_BLOCK_STATE previous_state =
         update.updated_block.state;

      update.updated_block.state =
         FTS_ORDER_BLOCK_PARTIALLY_MITIGATED;

      update.updated_block.partial_mitigation_time =
         bar.open_time;

      update.updated_block.last_update_time =
         bar.open_time;

      update.updated_block.penetrated_depth =
         penetration_depth;

      update.updated_block.mitigation_percent =
         mitigation_percent;

      update.updated_block.mitigation_count++;

      update.updated_block.mitigated =
         true;

      update.updated_block.untouched =
         false;

      update.updated_block.active =
         true;

      update.changed =
         true;

      update.partial_mitigation_event_count++;

      return(
         BuildEvent(
            update.updated_block,
            FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION,
            previous_state,
            FTS_ORDER_BLOCK_PARTIALLY_MITIGATED,
            bar.open_time,
            bar.shift,
            ResolveMitigationPrice(
               bar,
               update.updated_block),
            penetration_depth,
            mitigation_percent,
            "Order Block reached the configured partial mitigation threshold.",
            event,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Apply full mitigation.                                          |
   //+------------------------------------------------------------------+
   bool ApplyFullMitigation(
      SFTSTimeframeBar               &bar,
      const double                    penetration_depth,
      const double                    mitigation_percent,
      SFTSOrderBlockLifecycleUpdate  &update,
      SFTSOrderBlockEvent            &event,
      string                         &error_message)
     {
      event.Reset();

      error_message =
         "";

      const ENUM_FTS_ORDER_BLOCK_STATE previous_state =
         update.updated_block.state;

      update.updated_block.state =
         FTS_ORDER_BLOCK_FULLY_MITIGATED;

      update.updated_block.full_mitigation_time =
         bar.open_time;

      update.updated_block.last_update_time =
         bar.open_time;

      update.updated_block.penetrated_depth =
         penetration_depth;

      update.updated_block.mitigation_percent =
         mitigation_percent;

      update.updated_block.mitigation_count++;

      update.updated_block.mitigated =
         true;

      update.updated_block.fully_mitigated =
         true;

      update.updated_block.untouched =
         false;

      update.updated_block.active =
         false;

      update.changed =
         true;

      update.terminal =
         true;

      update.terminal_event_type =
         FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION;

      update.full_mitigation_event_count++;

      return(
         BuildEvent(
            update.updated_block,
            FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION,
            previous_state,
            FTS_ORDER_BLOCK_FULLY_MITIGATED,
            bar.open_time,
            bar.shift,
            ResolveMitigationPrice(
               bar,
               update.updated_block),
            penetration_depth,
            mitigation_percent,
            "Order Block reached the configured full mitigation threshold.",
            event,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Apply invalidation.                                             |
   //+------------------------------------------------------------------+
   bool ApplyInvalidation(
      SFTSTimeframeBar               &bar,
      SFTSOrderBlockLifecycleUpdate  &update,
      SFTSOrderBlockEvent            &event,
      string                         &error_message)
     {
      event.Reset();

      error_message =
         "";

      const ENUM_FTS_ORDER_BLOCK_STATE previous_state =
         update.updated_block.state;

      const double invalidation_price =
         ResolveInvalidationPrice(
            bar,
            update.updated_block);

      update.updated_block.state =
         FTS_ORDER_BLOCK_INVALIDATED;

      update.updated_block.invalidation_time =
         bar.open_time;

      update.updated_block.last_update_time =
         bar.open_time;

      update.updated_block.invalidated =
         true;

      update.updated_block.active =
         false;

      update.updated_block.untouched =
         false;

      update.updated_block.invalidation_reason =
         StringFormat(
            "Price invalidated the Order Block using %d policy at %.10f.",
            (int)m_config.invalidation_mode,
            invalidation_price);

      update.changed =
         true;

      update.terminal =
         true;

      update.terminal_event_type =
         FTS_ORDER_BLOCK_EVENT_INVALIDATED;

      update.invalidation_event_count++;

      return(
         BuildEvent(
            update.updated_block,
            FTS_ORDER_BLOCK_EVENT_INVALIDATED,
            previous_state,
            FTS_ORDER_BLOCK_INVALIDATED,
            bar.open_time,
            bar.shift,
            invalidation_price,
            update.updated_block.penetrated_depth,
            update.updated_block.mitigation_percent,
            update.updated_block.invalidation_reason,
            event,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Apply expiry.                                                   |
   //+------------------------------------------------------------------+
   bool ApplyExpiry(
      SFTSTimeframeBar               &bar,
      SFTSOrderBlockLifecycleUpdate  &update,
      SFTSOrderBlockEvent            &event,
      string                         &error_message)
     {
      event.Reset();

      error_message =
         "";

      const ENUM_FTS_ORDER_BLOCK_STATE previous_state =
         update.updated_block.state;

      update.updated_block.state =
         FTS_ORDER_BLOCK_EXPIRED;

      update.updated_block.expiry_time =
         bar.open_time;

      update.updated_block.last_update_time =
         bar.open_time;

      update.updated_block.expired =
         true;

      update.updated_block.active =
         false;

      update.updated_block.archival_reason =
         "Order Block exceeded configured lifecycle age.";

      update.changed =
         true;

      update.terminal =
         true;

      update.terminal_event_type =
         FTS_ORDER_BLOCK_EVENT_EXPIRED;

      update.expiry_event_count++;

      return(
         BuildEvent(
            update.updated_block,
            FTS_ORDER_BLOCK_EVENT_EXPIRED,
            previous_state,
            FTS_ORDER_BLOCK_EXPIRED,
            bar.open_time,
            bar.shift,
            update.updated_block.midpoint,
            update.updated_block.penetrated_depth,
            update.updated_block.mitigation_percent,
            "Order Block expired after exceeding the configured age limit.",
            event,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Apply archival after terminal state.                            |
   //+------------------------------------------------------------------+
   bool ApplyArchival(
      const datetime                  event_time,
      const int                       event_bar_shift,
      const string                    reason,
      SFTSOrderBlockLifecycleUpdate  &update,
      SFTSOrderBlockEvent            &event,
      string                         &error_message)
     {
      event.Reset();

      error_message =
         "";

      const ENUM_FTS_ORDER_BLOCK_STATE previous_state =
         update.updated_block.state;

      update.updated_block.state =
         FTS_ORDER_BLOCK_ARCHIVED;

      update.updated_block.archival_time =
         event_time;

      update.updated_block.last_update_time =
         event_time;

      update.updated_block.archived =
         true;

      update.updated_block.active =
         false;

      update.updated_block.archival_reason =
         reason;

      update.changed =
         true;

      update.terminal =
         true;

      update.terminal_event_type =
         FTS_ORDER_BLOCK_EVENT_ARCHIVED;

      update.archival_event_count++;

      return(
         BuildEvent(
            update.updated_block,
            FTS_ORDER_BLOCK_EVENT_ARCHIVED,
            previous_state,
            FTS_ORDER_BLOCK_ARCHIVED,
            event_time,
            event_bar_shift,
            update.updated_block.midpoint,
            update.updated_block.penetrated_depth,
            update.updated_block.mitigation_percent,
            reason,
            event,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Sort lifecycle events chronologically.                          |
   //+------------------------------------------------------------------+
   void SortEventsChronologically(
      SFTSOrderBlockEvent &events[],
      const int            event_count)
     {
      for(int i = 1;
          i < event_count;
          i++)
        {
         SFTSOrderBlockEvent key =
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
                    events[j].order_block_id >
                    key.order_block_id)
              {
               move_right =
                  true;
              }
            else if(events[j].event_time ==
                    key.event_time &&
                    events[j].order_block_id ==
                       key.order_block_id &&
                    (int)events[j].event_type >
                       (int)key.event_type)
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
   //| Count final updated block state.                                |
   //+------------------------------------------------------------------+
   void CountUpdatedBlockState(
      SFTSOrderBlock                &block,
      SFTSOrderBlockLifecycleResult &result)
     {
      if(block.IsTargetable())
         result.active_block_count_after_scan++;

      if(block.touch_count > 0)
         result.touched_block_count++;

      if(block.state ==
         FTS_ORDER_BLOCK_PARTIALLY_MITIGATED)
         result.partially_mitigated_block_count++;

      if(block.fully_mitigated)
         result.fully_mitigated_block_count++;

      if(block.invalidated)
         result.invalidated_block_count++;

      if(block.expired)
         result.expired_block_count++;

      if(block.archived)
         result.archived_block_count++;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOrderBlockLifecycleEngine()
     {
      m_symbol =
         "";

      m_next_event_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize lifecycle engine.                                    |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                 symbol,
      SFTSOrderBlockEngineConfig  &configuration,
      string                      &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Order Block lifecycle engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Order Block lifecycle engine symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_next_event_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down lifecycle engine.                                     |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_next_event_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Process complete Order Block lifecycle.                         |
   //+------------------------------------------------------------------+
   bool Process(
      SFTSOrderBlock                 &blocks[],
      const int                       block_count,
      SFTSTimeframeBar               &bars[],
      const int                       bar_count,
      SFTSOrderBlockStatistics       &statistics,
      SFTSOrderBlockLifecycleResult  &result,
      string                         &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.scan_time =
         SafeCurrentTime();

      ENUM_TIMEFRAMES timeframe =
         PERIOD_CURRENT;

      if(!ValidateInputs(
            blocks,
            block_count,
            bars,
            bar_count,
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

      result.input_block_count =
         block_count;

      result.input_bar_count =
         bar_count;

      result.input_valid =
         true;

      if(ArrayResize(
            result.updates,
            block_count) !=
         block_count)
        {
         error_message =
            "Unable to allocate Order Block lifecycle updates.";

         result.error_message =
            error_message;

         return(false);
        }

      const int maximum_events =
         MathMin(
            block_count*4,
            FTS_MAX_ORDER_BLOCK_EVENTS);

      SFTSOrderBlockEvent temporary_events[];

      if(maximum_events > 0)
        {
         if(ArrayResize(
               temporary_events,
               maximum_events) !=
            maximum_events)
           {
            error_message =
               "Unable to allocate temporary Order Block lifecycle events.";

            result.error_message =
               error_message;

            return(false);
           }
        }

      int event_count =
         0;

      for(int block_index = 0;
          block_index < block_count;
          block_index++)
        {
         SFTSOrderBlockLifecycleUpdate update;
         update.Reset();

         update.original_block =
            blocks[block_index];

         update.updated_block =
            blocks[block_index];

         update.maximum_penetrated_depth =
            update.updated_block.penetrated_depth;

         update.maximum_mitigation_percent =
            update.updated_block.mitigation_percent;

         if(IsTerminalBlock(
               update.original_block))
           {
            result.skipped_terminal_block_count++;

            // The input block is already terminal, but this scan did not
            // create a new lifecycle transition. Preserve the terminal
            // block state while keeping the update itself unchanged and
            // non-terminal.
            update.changed =
               false;

            NormalizeLifecycleUpdateTerminalState(
               update);

            update.valid =
               true;

            result.updates[
               block_index] =
               update;

            CountUpdatedBlockState(
               update.updated_block,
               result);

            continue;
           }

         result.evaluated_block_count++;

         bool partial_event_emitted =
            update.updated_block.state ==
            FTS_ORDER_BLOCK_PARTIALLY_MITIGATED;

         bool terminal_event_emitted =
            false;

         int post_activation_bar_count =
            0;

         for(int bar_index =
               bar_count-1;
             bar_index >= 0;
             bar_index--)
           {
            if(bars[bar_index].open_time <=
               update.original_block.activation_time)
               continue;

            post_activation_bar_count++;

            update.evaluated_bar_count++;

            if(update.first_evaluated_bar_time <= 0)
               update.first_evaluated_bar_time =
                  bars[bar_index].open_time;

            update.last_evaluated_bar_time =
               bars[bar_index].open_time;

            update.updated_block.age_bars =
               post_activation_bar_count;

            if(m_config.expire_old_blocks &&
               post_activation_bar_count >
                  m_config.order_block_expiry_bars)
              {
               SFTSOrderBlockEvent expiry_event;
               expiry_event.Reset();

               string expiry_error =
                  "";

               if(!ApplyExpiry(
                     bars[bar_index],
                     update,
                     expiry_event,
                     expiry_error))
                 {
                  ArrayFree(
                     temporary_events);

                  error_message =
                     StringFormat(
                        "Unable to expire Order Block %I64u: %s",
                        update.original_block.order_block_id,
                        expiry_error);

                  result.error_message =
                     error_message;

                  return(false);
                 }

               if(!AppendUniqueEvent(
                     temporary_events,
                     event_count,
                     expiry_event,
                     result,
                     expiry_error))
                 {
                  ArrayFree(
                     temporary_events);

                  error_message =
                     expiry_error;

                  result.error_message =
                     error_message;

                  return(false);
                 }

               result.expiry_event_count++;

               statistics.expired_blocks++;

               terminal_event_emitted =
                  true;

               break;
              }

            if(m_config.invalidate_on_boundary_break &&
               BarInvalidatesBlock(
                  bars[bar_index],
                  update.updated_block))
              {
               SFTSOrderBlockEvent invalidation_event;
               invalidation_event.Reset();

               string invalidation_error =
                  "";

               if(!ApplyInvalidation(
                     bars[bar_index],
                     update,
                     invalidation_event,
                     invalidation_error))
                 {
                  ArrayFree(
                     temporary_events);

                  error_message =
                     StringFormat(
                        "Unable to invalidate Order Block %I64u: %s",
                        update.original_block.order_block_id,
                        invalidation_error);

                  result.error_message =
                     error_message;

                  return(false);
                 }

               if(!AppendUniqueEvent(
                     temporary_events,
                     event_count,
                     invalidation_event,
                     result,
                     invalidation_error))
                 {
                  ArrayFree(
                     temporary_events);

                  error_message =
                     invalidation_error;

                  result.error_message =
                     error_message;

                  return(false);
                 }

               result.invalidation_event_count++;

               statistics.invalidated_blocks++;

               statistics.last_invalidation_time =
                  bars[bar_index].open_time;

               if(m_config.archive_invalidated_blocks)
                 {
                  SFTSOrderBlockEvent archival_event;
                  archival_event.Reset();

                  if(!ApplyArchival(
                        bars[bar_index].open_time,
                        bars[bar_index].shift,
                        "Invalidated Order Block archived by configured lifecycle policy.",
                        update,
                        archival_event,
                        invalidation_error))
                    {
                     ArrayFree(
                        temporary_events);

                     error_message =
                        StringFormat(
                           "Unable to archive invalidated Order Block %I64u: %s",
                           update.original_block.order_block_id,
                           invalidation_error);

                     result.error_message =
                        error_message;

                     return(false);
                    }

                  if(!AppendUniqueEvent(
                        temporary_events,
                        event_count,
                        archival_event,
                        result,
                        invalidation_error))
                    {
                     ArrayFree(
                        temporary_events);

                     error_message =
                        invalidation_error;

                     result.error_message =
                        error_message;

                     return(false);
                    }

                  result.archival_event_count++;

                  statistics.archived_blocks++;
                 }

               terminal_event_emitted =
                  true;

               break;
              }

            if(!BarTouchesBlock(
                  bars[bar_index],
                  update.updated_block))
               continue;

            const bool first_touch =
               update.updated_block.first_touch_time <= 0;

            if(first_touch)
              {
               SFTSOrderBlockEvent touch_event;
               touch_event.Reset();

               string touch_error =
                  "";

               if(!ApplyTouch(
                     bars[bar_index],
                     update,
                     touch_event,
                     touch_error))
                 {
                  ArrayFree(
                     temporary_events);

                  error_message =
                     StringFormat(
                        "Unable to apply touch to Order Block %I64u: %s",
                        update.original_block.order_block_id,
                        touch_error);

                  result.error_message =
                     error_message;

                  return(false);
                 }

               if(!AppendUniqueEvent(
                     temporary_events,
                     event_count,
                     touch_event,
                     result,
                     touch_error))
                 {
                  ArrayFree(
                     temporary_events);

                  error_message =
                     touch_error;

                  result.error_message =
                     error_message;

                  return(false);
                 }

               result.touch_event_count++;
              }
            else
              {
               update.updated_block.touch_count++;

               update.updated_block.last_update_time =
                  bars[bar_index].open_time;

               update.updated_block.untouched =
                  false;

               update.changed =
                  true;
              }

            const double penetration_depth =
               CalculatePenetratedDepth(
                  bars[bar_index],
                  update.updated_block);

            const double mitigation_percent =
               CalculateMitigationPercent(
                  penetration_depth,
                  update.updated_block);

            if(penetration_depth >
               update.maximum_penetrated_depth)
               update.maximum_penetrated_depth =
                  penetration_depth;

            if(mitigation_percent >
               update.maximum_mitigation_percent)
               update.maximum_mitigation_percent =
                  mitigation_percent;

            if(mitigation_percent <=
               update.updated_block.mitigation_percent)
               continue;

            update.updated_block.penetrated_depth =
               penetration_depth;

            update.updated_block.mitigation_percent =
               mitigation_percent;

            update.updated_block.last_update_time =
               bars[bar_index].open_time;

            update.changed =
               true;

            if(mitigation_percent >=
               m_config.full_mitigation_percent)
              {
               SFTSOrderBlockEvent full_event;
               full_event.Reset();

               string full_error =
                  "";

               if(!ApplyFullMitigation(
                     bars[bar_index],
                     penetration_depth,
                     mitigation_percent,
                     update,
                     full_event,
                     full_error))
                 {
                  ArrayFree(
                     temporary_events);

                  error_message =
                     StringFormat(
                        "Unable to fully mitigate Order Block %I64u: %s",
                        update.original_block.order_block_id,
                        full_error);

                  result.error_message =
                     error_message;

                  return(false);
                 }

               if(!AppendUniqueEvent(
                     temporary_events,
                     event_count,
                     full_event,
                     result,
                     full_error))
                 {
                  ArrayFree(
                     temporary_events);

                  error_message =
                     full_error;

                  result.error_message =
                     error_message;

                  return(false);
                 }

               result.full_mitigation_event_count++;

               statistics.fully_mitigated_blocks++;

               statistics.last_mitigation_time =
                  bars[bar_index].open_time;

               if(!m_config.preserve_mitigated_blocks)
                 {
                  SFTSOrderBlockEvent archival_event;
                  archival_event.Reset();

                  if(!ApplyArchival(
                        bars[bar_index].open_time,
                        bars[bar_index].shift,
                        "Fully mitigated Order Block archived by configured lifecycle policy.",
                        update,
                        archival_event,
                        full_error))
                    {
                     ArrayFree(
                        temporary_events);

                     error_message =
                        StringFormat(
                           "Unable to archive fully mitigated Order Block %I64u: %s",
                           update.original_block.order_block_id,
                           full_error);

                     result.error_message =
                        error_message;

                     return(false);
                    }

                  if(!AppendUniqueEvent(
                        temporary_events,
                        event_count,
                        archival_event,
                        result,
                        full_error))
                    {
                     ArrayFree(
                        temporary_events);

                     error_message =
                        full_error;

                     result.error_message =
                        error_message;

                     return(false);
                    }

                  result.archival_event_count++;

                  statistics.archived_blocks++;
                 }

               terminal_event_emitted =
                  true;

               break;
              }

            if(mitigation_percent >=
                  m_config.partial_mitigation_percent &&
               !partial_event_emitted)
              {
               SFTSOrderBlockEvent partial_event;
               partial_event.Reset();

               string partial_error =
                  "";

               if(!ApplyPartialMitigation(
                     bars[bar_index],
                     penetration_depth,
                     mitigation_percent,
                     update,
                     partial_event,
                     partial_error))
                 {
                  ArrayFree(
                     temporary_events);

                  error_message =
                     StringFormat(
                        "Unable to partially mitigate Order Block %I64u: %s",
                        update.original_block.order_block_id,
                        partial_error);

                  result.error_message =
                     error_message;

                  return(false);
                 }

               if(!AppendUniqueEvent(
                     temporary_events,
                     event_count,
                     partial_event,
                     result,
                     partial_error))
                 {
                  ArrayFree(
                     temporary_events);

                  error_message =
                     partial_error;

                  result.error_message =
                     error_message;

                  return(false);
                 }

               result.partial_mitigation_event_count++;

               statistics.partially_mitigated_blocks++;

               statistics.last_mitigation_time =
                  bars[bar_index].open_time;

               partial_event_emitted =
                  true;
              }
           }

         if(!update.changed)
           {
            update.updated_block.age_bars =
               post_activation_bar_count;

            if(post_activation_bar_count > 0)
               update.updated_block.last_update_time =
                  update.last_evaluated_bar_time;
           }

         if(!terminal_event_emitted &&
            update.updated_block.IsTargetable())
           {
            update.updated_block.active =
               true;
           }

         NormalizeLifecycleUpdateTerminalState(
            update);

         update.valid =
            true;

         string update_error =
            "";

         if(!FTSValidateOrderBlockLifecycleUpdate(
               update,
               update_error))
           {
            ArrayFree(
               temporary_events);

            error_message =
               StringFormat(
                  "Order Block lifecycle update for block %I64u is invalid: %s",
                  update.original_block.order_block_id,
                  update_error);

            result.error_message =
               error_message;

            return(false);
           }

         result.updates[
            block_index] =
            update;

         CountUpdatedBlockState(
            update.updated_block,
            result);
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
               "Unable to allocate final Order Block lifecycle event storage.";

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

      result.total_event_count =
         event_count;

      result.succeeded =
         true;

      result.valid =
         true;

      statistics.active_blocks =
         (ulong)result.active_block_count_after_scan;

      statistics.untouched_blocks =
         0;

      for(int i = 0;
          i < result.input_block_count;
          i++)
        {
         if(result.updates[i].updated_block.untouched &&
            result.updates[i].updated_block.IsTargetable())
            statistics.untouched_blocks++;
        }

      statistics.last_scan_time =
         result.scan_time;

      statistics.last_success_time =
         result.scan_time;

      statistics.last_error =
         "";

      string validation_error =
         "";

      if(!FTSValidateOrderBlockLifecycleResult(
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
   //| Process blocks directly from confirmation result.               |
   //+------------------------------------------------------------------+
   bool Process(
      SFTSOrderBlockConfirmationResult &confirmation_result,
      SFTSTimeframeBar                 &bars[],
      const int                         bar_count,
      SFTSOrderBlockStatistics         &statistics,
      SFTSOrderBlockLifecycleResult    &result,
      string                           &error_message)
     {
      result.Reset();

      error_message =
         "";

      string confirmation_error =
         "";

      if(!FTSValidateOrderBlockConfirmationResult(
            confirmation_result,
            confirmation_error))
        {
         error_message =
            StringFormat(
               "Cannot process invalid Order Block confirmation result: %s",
               confirmation_error);

         result.error_message =
            error_message;

         return(false);
        }

      if(confirmation_result.accepted_candidate_count <= 0)
        {
         error_message =
            "Order Block confirmation result contains no active blocks.";

         result.error_message =
            error_message;

         return(false);
        }

      return(
         Process(
            confirmation_result.confirmed_blocks,
            confirmation_result.accepted_candidate_count,
            bars,
            bar_count,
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
   //| Return mitigation mode.                                         |
   //+------------------------------------------------------------------+
   ENUM_FTS_ORDER_BLOCK_MITIGATION_MODE MitigationMode()
     {
      return(
         m_config.mitigation_mode);
     }

   //+------------------------------------------------------------------+
   //| Return invalidation mode.                                       |
   //+------------------------------------------------------------------+
   ENUM_FTS_ORDER_BLOCK_INVALIDATION_MODE InvalidationMode()
     {
      return(
         m_config.invalidation_mode);
     }

   //+------------------------------------------------------------------+
   //| Return next temporary event ID.                                 |
   //+------------------------------------------------------------------+
   ulong NextEventId()
     {
      return(m_next_event_id);
     }
  };
  
  //+------------------------------------------------------------------+
//| Detailed score contributions for one Order Block.                |
//+------------------------------------------------------------------+
struct SFTSOrderBlockScoreBreakdown
  {
   double structure_score;
   double liquidity_score;
   double displacement_score;
   double parent_base_score;
   double executable_refinement_score;
   double origin_quality_score;
   double freshness_score;
   double mitigation_score;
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
      structure_score =
         0.0;

      liquidity_score =
         0.0;

      displacement_score =
         0.0;

      parent_base_score =
         0.0;

      executable_refinement_score =
         0.0;

      origin_quality_score =
         0.0;

      freshness_score =
         0.0;

      mitigation_score =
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
//| One scored Order Block.                                          |
//+------------------------------------------------------------------+
struct SFTSOrderBlockScoredBlock
  {
   SFTSOrderBlock               block;
   SFTSOrderBlockScoreBreakdown breakdown;

   bool                         accepted;
   bool                         valid;

   string                       rejection_reason;
   string                       error_message;

   //+------------------------------------------------------------------+
   //| Reset scored block.                                              |
   //+------------------------------------------------------------------+
   void Reset()
     {
      block.Reset();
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
//| Complete Order Block scoring result.                             |
//+------------------------------------------------------------------+
struct SFTSOrderBlockScoringResult
  {
   SFTSOrderBlockScoredBlock scored_blocks[];

   string                    symbol;
   ENUM_TIMEFRAMES           timeframe;

   ENUM_FTS_MARKET_TREND     market_trend;

   int                       input_block_count;
   int                       evaluated_block_count;

   int                       accepted_block_count;
   int                       rejected_block_count;

   int                       bullish_accepted_count;
   int                       bearish_accepted_count;

   int                       weak_block_count;
   int                       moderate_block_count;
   int                       strong_block_count;
   int                       institutional_block_count;

   int                       active_block_count;
   int                       terminal_block_count;

   double                    market_price;
   double                    point_size;
   double                    tick_size;

   double                    minimum_accepted_score;

   double                    highest_score;
   double                    lowest_score;
   double                    average_score;

   int                       highest_scored_block_index;
   int                       highest_bullish_block_index;
   int                       highest_bearish_block_index;

   datetime                  scoring_time;

   bool                      input_valid;
   bool                      succeeded;
   bool                      valid;

   string                    error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         scored_blocks);

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      market_trend =
         FTS_TREND_UNKNOWN;

      input_block_count =
         0;

      evaluated_block_count =
         0;

      accepted_block_count =
         0;

      rejected_block_count =
         0;

      bullish_accepted_count =
         0;

      bearish_accepted_count =
         0;

      weak_block_count =
         0;

      moderate_block_count =
         0;

      strong_block_count =
         0;

      institutional_block_count =
         0;

      active_block_count =
         0;

      terminal_block_count =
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

      highest_scored_block_index =
         -1;

      highest_bullish_block_index =
         -1;

      highest_bearish_block_index =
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
   //| Return whether one scored block exists.                         |
   //+------------------------------------------------------------------+
   bool HasScoredBlock(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < evaluated_block_count &&
         index < ArraySize(
            scored_blocks));
     }

   //+------------------------------------------------------------------+
   //| Return whether scored block is accepted.                        |
   //+------------------------------------------------------------------+
   bool IsAccepted(
      const int index)
     {
      return(
         HasScoredBlock(
            index) &&
         scored_blocks[index].accepted);
     }
  };

//+------------------------------------------------------------------+
//| Validate one Order Block score breakdown.                        |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockScoreBreakdown(
   SFTSOrderBlockScoreBreakdown &breakdown,
   string                       &error_message)
  {
   error_message =
      "";

   if(!breakdown.valid)
     {
      error_message =
         "Order Block score breakdown is not marked valid.";

      return(false);
     }

   if(!MathIsValidNumber(
         breakdown.structure_score) ||
      !MathIsValidNumber(
         breakdown.liquidity_score) ||
      !MathIsValidNumber(
         breakdown.displacement_score) ||
      !MathIsValidNumber(
         breakdown.parent_base_score) ||
      !MathIsValidNumber(
         breakdown.executable_refinement_score) ||
      !MathIsValidNumber(
         breakdown.origin_quality_score) ||
      !MathIsValidNumber(
         breakdown.freshness_score) ||
      !MathIsValidNumber(
         breakdown.mitigation_score) ||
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
         "Order Block score breakdown contains a non-finite value.";

      return(false);
     }

   const double component_total =
      breakdown.structure_score+
      breakdown.liquidity_score+
      breakdown.displacement_score+
      breakdown.parent_base_score+
      breakdown.executable_refinement_score+
      breakdown.origin_quality_score+
      breakdown.freshness_score+
      breakdown.mitigation_score+
      breakdown.proximity_score+
      breakdown.trend_alignment_score+
      breakdown.terminal_penalty;

   if(MathAbs(component_total-breakdown.raw_total)>0.000001)
     {
      error_message =
         "Order Block score components do not reproduce raw total.";

      return(false);
     }

   if(breakdown.structure_score<0.0 || breakdown.structure_score>15.0 ||
      breakdown.liquidity_score<0.0 || breakdown.liquidity_score>10.0 ||
      breakdown.displacement_score<0.0 || breakdown.displacement_score>15.0 ||
      breakdown.parent_base_score<0.0 || breakdown.parent_base_score>10.0 ||
      breakdown.executable_refinement_score<0.0 || breakdown.executable_refinement_score>15.0 ||
      breakdown.origin_quality_score<0.0 || breakdown.origin_quality_score>8.0 ||
      breakdown.freshness_score<0.0 || breakdown.freshness_score>8.0 ||
      breakdown.mitigation_score<0.0 || breakdown.mitigation_score>8.0 ||
      breakdown.proximity_score<0.0 || breakdown.proximity_score>5.0 ||
      breakdown.trend_alignment_score<0.0 || breakdown.trend_alignment_score>6.0 ||
      breakdown.terminal_penalty>0.0)
     {
      error_message =
         "Order Block score component lies outside its institutional weight boundary.";

      return(false);
     }

   if(breakdown.normalized_total <
         FTS_ORDER_BLOCK_SCORE_MIN ||
      breakdown.normalized_total >
         FTS_ORDER_BLOCK_SCORE_MAX)
     {
      error_message =
         "Order Block normalized score lies outside the valid range.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one scored Order Block.                                 |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockScoredBlock(
   SFTSOrderBlockScoredBlock &scored_block,
   const double               minimum_accepted_score,
   string                    &error_message)
  {
   error_message =
      "";

   if(!scored_block.valid)
     {
      error_message =
         "Scored Order Block is not marked valid.";

      return(false);
     }

   string block_error =
      "";

   if(!FTSValidateOrderBlock(
         scored_block.block,
         block_error))
     {
      error_message =
         StringFormat(
            "Scored Order Block contract is invalid: %s",
            block_error);

      return(false);
     }

   string breakdown_error =
      "";

   if(!FTSValidateOrderBlockScoreBreakdown(
         scored_block.breakdown,
         breakdown_error))
     {
      error_message =
         StringFormat(
            "Scored Order Block breakdown is invalid: %s",
            breakdown_error);

      return(false);
     }

   if(MathAbs(
         scored_block.block.score-
         scored_block.breakdown.normalized_total) >
      0.000001)
     {
      error_message =
         "Order Block score does not equal its normalized breakdown.";

      return(false);
     }

   if(scored_block.accepted &&
      scored_block.block.score <
         minimum_accepted_score)
     {
      error_message =
         "Order Block below minimum score is marked accepted.";

      return(false);
     }

   if(scored_block.accepted &&
      !scored_block.block.IsTargetable())
     {
      error_message =
         "Non-targetable Order Block is marked accepted.";

      return(false);
     }

   if(!scored_block.accepted &&
      scored_block.block.IsTargetable() &&
      scored_block.block.score >=
         minimum_accepted_score)
     {
      error_message =
         "Targetable Order Block above threshold is incorrectly rejected.";

      return(false);
     }

   if(!scored_block.accepted &&
      StringLen(
         scored_block.rejection_reason) == 0)
     {
      error_message =
         "Rejected scored Order Block has no rejection reason.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete Order Block scoring result.                    |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockScoringResult(
   SFTSOrderBlockScoringResult &result,
   string                      &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Order Block scoring operation did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Order Block scoring result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Order Block scoring input is invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Order Block scoring symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Order Block scoring timeframe is invalid.";

      return(false);
     }

   if(result.input_block_count <= 0 ||
      result.evaluated_block_count < 0 ||
      result.accepted_block_count < 0 ||
      result.rejected_block_count < 0 ||
      result.bullish_accepted_count < 0 ||
      result.bearish_accepted_count < 0 ||
      result.weak_block_count < 0 ||
      result.moderate_block_count < 0 ||
      result.strong_block_count < 0 ||
      result.institutional_block_count < 0 ||
      result.active_block_count < 0 ||
      result.terminal_block_count < 0)
     {
      error_message =
         "Order Block scoring result contains an invalid counter.";

      return(false);
     }

   if(result.evaluated_block_count !=
      result.input_block_count)
     {
      error_message =
         "Evaluated Order Block count does not equal input count.";

      return(false);
     }

   if(result.evaluated_block_count !=
      ArraySize(
         result.scored_blocks))
     {
      error_message =
         StringFormat(
            "Scored Order Block count mismatch: evaluated=%d array=%d.",
            result.evaluated_block_count,
            ArraySize(
               result.scored_blocks));

      return(false);
     }

   if(result.evaluated_block_count !=
      result.accepted_block_count+
      result.rejected_block_count)
     {
      error_message =
         "Accepted and rejected Order Block counts do not equal evaluated blocks.";

      return(false);
     }

   if(result.accepted_block_count !=
      result.bullish_accepted_count+
      result.bearish_accepted_count)
     {
      error_message =
         "Accepted directional Order Block counts are inconsistent.";

      return(false);
     }

   const int strength_total =
      result.weak_block_count+
      result.moderate_block_count+
      result.strong_block_count+
      result.institutional_block_count;

   if(strength_total !=
      result.evaluated_block_count)
     {
      error_message =
         "Order Block strength counts do not equal evaluated blocks.";

      return(false);
     }

   if(result.active_block_count+
      result.terminal_block_count !=
      result.evaluated_block_count)
     {
      error_message =
         "Active and terminal Order Block counts do not equal evaluated blocks.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.market_price) ||
      result.market_price <= 0.0)
     {
      error_message =
         "Order Block scoring market price is invalid.";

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
         "Order Block scoring symbol pricing metadata is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.minimum_accepted_score) ||
      result.minimum_accepted_score <
         FTS_ORDER_BLOCK_SCORE_MIN ||
      result.minimum_accepted_score >
         FTS_ORDER_BLOCK_SCORE_MAX)
     {
      error_message =
         "Order Block minimum accepted score is invalid.";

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

   int calculated_highest_bullish_index =
      -1;

   int calculated_highest_bearish_index =
      -1;

   double highest_bullish_score =
      -1.0;

   double highest_bearish_score =
      -1.0;

   for(int i = 0;
       i < result.evaluated_block_count;
       i++)
     {
      string scored_error =
         "";

      if(!FTSValidateOrderBlockScoredBlock(
            result.scored_blocks[i],
            result.minimum_accepted_score,
            scored_error))
        {
         error_message =
            StringFormat(
               "Scored Order Block %d is invalid: %s",
               i,
               scored_error);

         return(false);
        }

      if(result.scored_blocks[i].block.symbol !=
         result.symbol)
        {
         error_message =
            "Order Block scoring result contains a mismatched symbol.";

         return(false);
        }

      if(result.scored_blocks[i].block.timeframe !=
         result.timeframe)
        {
         error_message =
            "Order Block scoring result contains a mismatched timeframe.";

         return(false);
        }

      for(int previous = 0;
          previous < i;
          previous++)
        {
         if(result.scored_blocks[previous].block.order_block_id ==
            result.scored_blocks[i].block.order_block_id)
           {
            error_message =
               StringFormat(
                  "Order Block scoring result contains duplicate block ID %I64u.",
                  result.scored_blocks[i].block.order_block_id);

            return(false);
           }
        }

      const double score =
         result.scored_blocks[i].block.score;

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

      if(result.scored_blocks[i].accepted &&
         result.scored_blocks[i].block.direction ==
            FTS_ORDER_BLOCK_BULLISH &&
         score >
            highest_bullish_score)
        {
         highest_bullish_score =
            score;

         calculated_highest_bullish_index =
            i;
        }

      if(result.scored_blocks[i].accepted &&
         result.scored_blocks[i].block.direction ==
            FTS_ORDER_BLOCK_BEARISH &&
         score >
            highest_bearish_score)
        {
         highest_bearish_score =
            score;

         calculated_highest_bearish_index =
            i;
        }
     }

   const double calculated_average =
      result.evaluated_block_count > 0 ?
      calculated_total/
      (double)result.evaluated_block_count :
      0.0;

   if(MathAbs(
         calculated_highest-
         result.highest_score) >
      0.000001)
     {
      error_message =
         "Order Block highest score is inconsistent.";

      return(false);
     }

   if(MathAbs(
         calculated_lowest-
         result.lowest_score) >
      0.000001)
     {
      error_message =
         "Order Block lowest score is inconsistent.";

      return(false);
     }

   if(MathAbs(
         calculated_average-
         result.average_score) >
      0.000001)
     {
      error_message =
         "Order Block average score is inconsistent.";

      return(false);
     }

   if(calculated_highest_index !=
      result.highest_scored_block_index)
     {
      error_message =
         "Order Block highest-score index is inconsistent.";

      return(false);
     }

   if(calculated_highest_bullish_index !=
      result.highest_bullish_block_index)
     {
      error_message =
         "Order Block highest bullish index is inconsistent.";

      return(false);
     }

   if(calculated_highest_bearish_index !=
      result.highest_bearish_block_index)
     {
      error_message =
         "Order Block highest bearish index is inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable Order Block score breakdown.                     |
//+------------------------------------------------------------------+
string FTSOrderBlockScoreBreakdownToString(
   SFTSOrderBlockScoreBreakdown &breakdown)
  {
   return(
      StringFormat(
         "structure=%.2f liquidity=%.2f displacement=%.2f "
         "parent_base=%.2f executable_refinement=%.2f origin=%.2f freshness=%.2f "
         "mitigation=%.2f proximity=%.2f trend=%.2f "
         "terminal_penalty=%.2f raw=%.2f normalized=%.2f valid=%s",
         breakdown.structure_score,
         breakdown.liquidity_score,
         breakdown.displacement_score,
         breakdown.parent_base_score,
         breakdown.executable_refinement_score,
         breakdown.origin_quality_score,
         breakdown.freshness_score,
         breakdown.mitigation_score,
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
//| Return readable Order Block scoring summary.                     |
//+------------------------------------------------------------------+
string FTSOrderBlockScoringResultToString(
   SFTSOrderBlockScoringResult &result)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s trend=%s blocks=%d accepted=%d rejected=%d "
         "bullish_accepted=%d bearish_accepted=%d weak=%d moderate=%d "
         "strong=%d institutional=%d active=%d terminal=%d "
         "market_price=%.10f minimum_score=%.2f highest=%.2f "
         "lowest=%.2f average=%.2f highest_index=%d "
         "highest_bullish_index=%d highest_bearish_index=%d valid=%s",
         result.symbol,
         EnumToString(
            result.timeframe),
         FTSMarketTrendToString(
            result.market_trend),
         result.evaluated_block_count,
         result.accepted_block_count,
         result.rejected_block_count,
         result.bullish_accepted_count,
         result.bearish_accepted_count,
         result.weak_block_count,
         result.moderate_block_count,
         result.strong_block_count,
         result.institutional_block_count,
         result.active_block_count,
         result.terminal_block_count,
         result.market_price,
         result.minimum_accepted_score,
         result.highest_score,
         result.lowest_score,
         result.average_score,
         result.highest_scored_block_index,
         result.highest_bullish_block_index,
         result.highest_bearish_block_index,
         result.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Deterministic institutional Order Block scoring engine.          |
//+------------------------------------------------------------------+
class CFTSOrderBlockScoringEngine
  {
private:
   string                       m_symbol;

   SFTSOrderBlockEngineConfig   m_config;

   double                       m_point_size;
   double                       m_tick_size;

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
   //| Clamp score to supported range.                                |
   //+------------------------------------------------------------------+
   double ClampScore(
      const double score)
     {
      return(
         MathMax(
            FTS_ORDER_BLOCK_SCORE_MIN,
            MathMin(
               FTS_ORDER_BLOCK_SCORE_MAX,
               score)));
     }

   //+------------------------------------------------------------------+
   //| Return structure contribution.                                 |
   //+------------------------------------------------------------------+
   double ScoreStructure(
      SFTSOrderBlock &block)
     {
      if(!block.structure_confirmed ||
         !block.structure_reference.valid ||
         !block.structure_reference.confirmed)
         return(0.0);

      if(block.structure_reference.break_type ==
         FTS_BREAK_CHOCH)
         return(15.0);

      if(block.structure_reference.break_type ==
         FTS_BREAK_BOS)
         return(13.0);

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Return liquidity contribution.                                 |
   //+------------------------------------------------------------------+
   double ScoreLiquidity(
      SFTSOrderBlock &block)
     {
      if(!block.liquidity_confirmed ||
         !block.liquidity_reference.valid ||
         !block.liquidity_reference.confirmed)
         return(0.0);

      if(block.liquidity_reference.event_type ==
         FTS_LIQUIDITY_EVENT_GRAB)
         return(10.0);

      if(block.liquidity_reference.event_type ==
         FTS_LIQUIDITY_EVENT_SWEEP)
         return(9.0);

      if(block.liquidity_reference.event_type ==
         FTS_LIQUIDITY_EVENT_BREAKOUT)
         return(6.0);

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Return displacement contribution.                              |
   //+------------------------------------------------------------------+
   double ScoreDisplacement(
      SFTSOrderBlock &block)
     {
      if(!block.displacement_confirmed ||
         !block.displacement.valid ||
         !block.displacement.impulsive)
         return(0.0);

      double points_component =
         0.0;

      if(m_config.minimum_displacement_points > 0)
        {
         const double points_ratio =
            block.displacement.displacement_points/
            (double)m_config.minimum_displacement_points;

         points_component =
            6.0*
            MathMin(
               1.0,
               points_ratio);
        }
      else
        {
         points_component =
            6.0;
        }

      double atr_component =
         0.0;

      if(block.displacement.atr_value > 0.0 &&
         block.displacement.atr_ratio > 0.0)
        {
         const double required_atr_ratio =
            MathMax(
               0.000001,
               m_config.minimum_displacement_atr_ratio);

         atr_component =
            5.0*
            MathMin(
               1.0,
               block.displacement.atr_ratio/
               required_atr_ratio);
        }
      else if(!m_config.require_atr_confirmation)
        {
         atr_component =
            2.5;
        }

      const double required_body_ratio =
         MathMax(
            0.000001,
            m_config.minimum_displacement_body_ratio);

      const double body_component =
         4.0*
         MathMin(
            1.0,
            block.displacement.aggregate_body_ratio/
            required_body_ratio);

      return(
         MathMin(
            15.0,
            points_component+
            atr_component+
            body_component));
     }

   //+------------------------------------------------------------------+
   //| Return scope contribution.                                     |
   //+------------------------------------------------------------------+
   double ScoreParentBaseQuality(
      SFTSOrderBlock &block)
     {
      if(!block.base_reconstructed ||
         block.base_bar_count<=0 ||
         block.base_high<=block.base_low)
         return(0.0);

      const double overlap_component =
         5.0*MathMax(0.0,MathMin(1.0,block.base_overlap_ratio));

      const double drift_quality =
         1.0-MathMin(1.0,block.base_drift_ratio/1.25);

      const double drift_component =
         3.0*MathMax(0.0,drift_quality);

      double bars_component=0.0;
      if(block.base_bar_count>=2 && block.base_bar_count<=6)
         bars_component=2.0;
      else if(block.base_bar_count==1 || block.base_bar_count<=8)
         bars_component=1.0;

      return(MathMin(10.0,overlap_component+drift_component+bars_component));
     }

   //+------------------------------------------------------------------+
   //| Return executable-zone refinement contribution.                |
   //+------------------------------------------------------------------+
   double ScoreExecutableRefinement(
      SFTSOrderBlock &block)
     {
      if(!block.execution_refined)
         return(0.0);

      if(block.execution_start_time<=0 ||
         block.execution_end_time<block.execution_start_time ||
         block.execution_bar_count<=0 ||
         block.execution_low<=0.0 ||
         block.execution_high<=block.execution_low ||
         block.base_low<=0.0 ||
         block.base_high<=block.base_low)
         return(0.0);

      const double tolerance=MathMax(m_tick_size,m_point_size);
      if(block.execution_low<block.base_low-tolerance ||
         block.execution_high>block.base_high+tolerance)
         return(0.0);

      const double parent_width=block.base_high-block.base_low;
      const double execution_width=block.execution_high-block.execution_low;
      if(parent_width<=0.0 || execution_width<=0.0 || execution_width>=parent_width)
         return(0.0);

      const double reduction_ratio=
         MathMax(0.0,MathMin(1.0,1.0-execution_width/parent_width));
      const double balanced_reduction=
         1.0-MathMin(1.0,MathAbs(reduction_ratio-0.60)/0.60);
      const double reduction_component=
         5.0*MathMax(0.0,balanced_reduction);

      const double overlap_component=
         5.0*MathMax(0.0,MathMin(1.0,block.execution_overlap_ratio));

      const double drift_quality=
         1.0-MathMin(1.0,block.execution_drift_ratio/0.35);
      const double drift_component=
         3.0*MathMax(0.0,drift_quality);

      double cluster_component=0.0;
      if(block.execution_bar_count>=2 && block.execution_bar_count<=3)
         cluster_component=2.0;
      else if(block.execution_bar_count==1)
         cluster_component=1.0;

      return(MathMin(15.0,reduction_component+overlap_component+drift_component+cluster_component));
     }

   //+------------------------------------------------------------------+
   //| Return origin-candle quality contribution.                     |
   //+------------------------------------------------------------------+
   double ScoreOriginQuality(
      SFTSOrderBlock &block)
     {
      if(!block.origin.valid ||
         block.origin.candle_range <= 0.0)
         return(0.0);

      double opposing_score =
         0.0;

      if(block.direction ==
            FTS_ORDER_BLOCK_BULLISH &&
         block.origin.bearish_candle)
         opposing_score =
            3.2;
      else if(block.direction ==
                 FTS_ORDER_BLOCK_BEARISH &&
              block.origin.bullish_candle)
         opposing_score =
            3.2;
      else if(block.origin.neutral_candle)
         opposing_score =
            1.6;

      const double maximum_body_ratio =
         MathMax(
            0.000001,
            m_config.maximum_origin_body_ratio);

      const double body_quality =
         1.0-
         MathMin(
            1.0,
            block.origin.body_ratio/
            maximum_body_ratio);

      const double body_score =
         3.2*
         MathMax(
            0.0,
            body_quality);

      double wick_score =
         0.0;

      if(block.direction ==
         FTS_ORDER_BLOCK_BULLISH)
        {
         wick_score =
            1.6*
            MathMin(
               1.0,
               block.origin.lower_wick_ratio);
        }
      else
        {
         wick_score =
            1.6*
            MathMin(
               1.0,
               block.origin.upper_wick_ratio);
        }

      return(
         MathMin(
            8.0,
            opposing_score+
            body_score+
            wick_score));
     }

   //+------------------------------------------------------------------+
   //| Return freshness contribution.                                 |
   //+------------------------------------------------------------------+
   double ScoreFreshness(
      SFTSOrderBlock &block)
     {
      if(block.age_bars < 0)
         return(0.0);

      const double expiry_bars =
         (double)MathMax(
            1,
            m_config.order_block_expiry_bars);

      const double age_ratio =
         MathMin(
            1.0,
            (double)block.age_bars/
            expiry_bars);

      return(
         8.0*
         MathMax(
            0.0,
            1.0-age_ratio));
     }

   //+------------------------------------------------------------------+
   //| Return mitigation contribution.                                |
   //+------------------------------------------------------------------+
   double ScoreMitigation(
      SFTSOrderBlock &block)
     {
      if(block.IsTerminal())
         return(0.0);

      if(block.untouched &&
         block.mitigation_percent <= 0.0)
         return(8.0);

      if(block.mitigation_percent <
         m_config.partial_mitigation_percent)
        {
         const double ratio =
            block.mitigation_percent/
            MathMax(
               0.000001,
               m_config.partial_mitigation_percent);

         return(
            7.0-
            2.0*
            MathMin(
               1.0,
               ratio));
        }

      if(block.mitigation_percent <
         m_config.full_mitigation_percent)
        {
         const double range =
            MathMax(
               0.000001,
               m_config.full_mitigation_percent-
               m_config.partial_mitigation_percent);

         const double ratio =
            (block.mitigation_percent-
             m_config.partial_mitigation_percent)/
            range;

         return(
            4.0*
            MathMax(
               0.0,
               1.0-ratio));
        }

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Return market-proximity contribution.                          |
   //+------------------------------------------------------------------+
   double ScoreProximity(
      SFTSOrderBlock &block,
      const double    market_price)
     {
      if(m_point_size <= 0.0)
         return(0.0);

      const double distance_points =
         MathAbs(
            block.midpoint-
            market_price)/
         m_point_size;

      const double distance_limit =
         (double)MathMax(
            100,
            m_config.order_block_expiry_bars);

      const double distance_ratio =
         MathMin(
            1.0,
            distance_points/
            distance_limit);

      return(
         5.0*
         MathMax(
            0.0,
            1.0-distance_ratio));
     }

   //+------------------------------------------------------------------+
   //| Return trend-alignment contribution.                            |
   //+------------------------------------------------------------------+
   double ScoreTrendAlignment(
      SFTSOrderBlock          &block,
      const ENUM_FTS_MARKET_TREND market_trend)
     {
      if(market_trend ==
         FTS_TREND_UNKNOWN)
         return(0.0);

      if(market_trend ==
         FTS_TREND_RANGE)
        {
         if(block.block_class ==
            FTS_ORDER_BLOCK_REVERSAL)
            return(4.0);

         return(2.0);
        }

      if(market_trend ==
         FTS_TREND_BULLISH)
        {
         if(block.direction ==
            FTS_ORDER_BLOCK_BULLISH)
            return(6.0);

         return(0.0);
        }

      if(market_trend ==
         FTS_TREND_BEARISH)
        {
         if(block.direction ==
            FTS_ORDER_BLOCK_BEARISH)
            return(6.0);

         return(0.0);
        }

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Return terminal-state penalty.                                 |
   //+------------------------------------------------------------------+
   double ScoreTerminalPenalty(
      SFTSOrderBlock &block)
     {
      if(block.invalidated ||
         block.state ==
            FTS_ORDER_BLOCK_INVALIDATED)
         return(-100.0);

      if(block.fully_mitigated ||
         block.state ==
            FTS_ORDER_BLOCK_FULLY_MITIGATED)
         return(-100.0);

      if(block.expired ||
         block.state ==
            FTS_ORDER_BLOCK_EXPIRED)
         return(-100.0);

      if(block.archived ||
         block.state ==
            FTS_ORDER_BLOCK_ARCHIVED)
         return(-100.0);

      if(!block.active)
         return(-50.0);

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Resolve strength from normalized score.                        |
   //+------------------------------------------------------------------+
   ENUM_FTS_ORDER_BLOCK_STRENGTH ResolveStrength(
      const double score)
     {
      if(score >= 75.0)
         return(
            FTS_ORDER_BLOCK_STRENGTH_INSTITUTIONAL);

      if(score >= 50.0)
         return(
            FTS_ORDER_BLOCK_STRENGTH_STRONG);

      if(score >= 30.0)
         return(
            FTS_ORDER_BLOCK_STRENGTH_MODERATE);

      return(
         FTS_ORDER_BLOCK_STRENGTH_WEAK);
     }

   //+------------------------------------------------------------------+
   //| Validate complete scoring input.                               |
   //+------------------------------------------------------------------+
   bool ValidateInputs(
      SFTSOrderBlock   &blocks[],
      const int         block_count,
      const double      market_price,
      ENUM_TIMEFRAMES  &timeframe,
      string           &error_message)
     {
      timeframe =
         PERIOD_CURRENT;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Order Block scoring engine is not initialized.";

         return(false);
        }

      if(block_count <= 0 ||
         block_count >
            ArraySize(
               blocks))
        {
         error_message =
            "Order Block scoring engine received an invalid block count.";

         return(false);
        }

      if(block_count >
         FTS_MAX_ORDER_BLOCKS)
        {
         error_message =
            "Order Block scoring input exceeds block capacity.";

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0)
        {
         error_message =
            "Order Block scoring market price is invalid.";

         return(false);
        }

      timeframe =
         blocks[0].timeframe;

      if(!FTSIsValidTimeframe(
            timeframe))
        {
         error_message =
            "Order Block scoring input timeframe is invalid.";

         return(false);
        }

      for(int i = 0;
          i < block_count;
          i++)
        {
         string block_error =
            "";

         if(!FTSValidateOrderBlock(
               blocks[i],
               block_error))
           {
            error_message =
               StringFormat(
                  "Order Block scoring input block %d is invalid: %s",
                  i,
                  block_error);

            return(false);
           }

         if(blocks[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Order Block scoring input block %d has a mismatched symbol.",
                  i);

            return(false);
           }

         if(blocks[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Order Block scoring input contains mixed timeframes at index %d.",
                  i);

            return(false);
           }

         for(int previous = 0;
             previous < i;
             previous++)
           {
            if(blocks[previous].order_block_id ==
               blocks[i].order_block_id)
              {
               error_message =
                  StringFormat(
                     "Order Block scoring input contains duplicate block ID %I64u.",
                     blocks[i].order_block_id);

               return(false);
              }
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Score one Order Block.                                         |
   //+------------------------------------------------------------------+
   bool ScoreBlock(
      SFTSOrderBlock          &input_block,
      const double             market_price,
      const ENUM_FTS_MARKET_TREND market_trend,
      SFTSOrderBlockScoredBlock &scored_block,
      string                  &error_message)
     {
      scored_block.Reset();

      error_message =
         "";

      scored_block.block =
         input_block;

      scored_block.block.distance_from_market =
         MathAbs(
            scored_block.block.midpoint-
            market_price);

      scored_block.breakdown.structure_score =
         ScoreStructure(
            scored_block.block);

      scored_block.breakdown.liquidity_score =
         ScoreLiquidity(
            scored_block.block);

      scored_block.breakdown.displacement_score =
         ScoreDisplacement(
            scored_block.block);

      scored_block.breakdown.parent_base_score =
         ScoreParentBaseQuality(
            scored_block.block);

      scored_block.breakdown.executable_refinement_score =
         ScoreExecutableRefinement(
            scored_block.block);

      scored_block.breakdown.origin_quality_score =
         ScoreOriginQuality(
            scored_block.block);

      scored_block.breakdown.freshness_score =
         ScoreFreshness(
            scored_block.block);

      scored_block.breakdown.mitigation_score =
         ScoreMitigation(
            scored_block.block);

      scored_block.breakdown.proximity_score =
         ScoreProximity(
            scored_block.block,
            market_price);

      scored_block.breakdown.trend_alignment_score =
         ScoreTrendAlignment(
            scored_block.block,
            market_trend);

      scored_block.breakdown.terminal_penalty =
         ScoreTerminalPenalty(
            scored_block.block);

      scored_block.breakdown.raw_total =
         scored_block.breakdown.structure_score+
         scored_block.breakdown.liquidity_score+
         scored_block.breakdown.displacement_score+
         scored_block.breakdown.parent_base_score+
         scored_block.breakdown.executable_refinement_score+
         scored_block.breakdown.origin_quality_score+
         scored_block.breakdown.freshness_score+
         scored_block.breakdown.mitigation_score+
         scored_block.breakdown.proximity_score+
         scored_block.breakdown.trend_alignment_score+
         scored_block.breakdown.terminal_penalty;

      scored_block.breakdown.normalized_total =
         ClampScore(
            scored_block.breakdown.raw_total);

      scored_block.breakdown.valid =
         true;

      scored_block.block.raw_score =
         scored_block.breakdown.raw_total;

      scored_block.block.score =
         scored_block.breakdown.normalized_total;

      scored_block.block.strength =
         ResolveStrength(
            scored_block.block.score);

      scored_block.accepted =
         scored_block.block.IsTargetable() &&
         scored_block.block.score >=
            m_config.minimum_accepted_score;

      if(!scored_block.accepted)
        {
         if(!scored_block.block.IsTargetable())
           {
            scored_block.rejection_reason =
               "Order Block is not targetable.";
           }
         else
           {
            scored_block.rejection_reason =
               StringFormat(
                  "Order Block score %.2f is below minimum %.2f.",
                  scored_block.block.score,
                  m_config.minimum_accepted_score);
           }
        }

      scored_block.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateOrderBlockScoredBlock(
            scored_block,
            m_config.minimum_accepted_score,
            validation_error))
        {
         scored_block.valid =
            false;

         scored_block.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Count one strength classification.                             |
   //+------------------------------------------------------------------+
   void CountStrength(
      const ENUM_FTS_ORDER_BLOCK_STRENGTH strength,
      SFTSOrderBlockScoringResult        &result)
     {
      switch(strength)
        {
         case FTS_ORDER_BLOCK_STRENGTH_WEAK:
            result.weak_block_count++;
            return;

         case FTS_ORDER_BLOCK_STRENGTH_MODERATE:
            result.moderate_block_count++;
            return;

         case FTS_ORDER_BLOCK_STRENGTH_STRONG:
            result.strong_block_count++;
            return;

         case FTS_ORDER_BLOCK_STRENGTH_INSTITUTIONAL:
            result.institutional_block_count++;
            return;

         case FTS_ORDER_BLOCK_STRENGTH_UNKNOWN:
         default:
            result.weak_block_count++;
            return;
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOrderBlockScoringEngine()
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
      const string                 symbol,
      SFTSOrderBlockEngineConfig  &configuration,
      string                      &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Order Block scoring engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Order Block scoring engine symbol cannot be empty.";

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
         tick_size =
            point_size;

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
   //| Score complete Order Block collection.                         |
   //+------------------------------------------------------------------+
   bool Score(
      SFTSOrderBlock               &blocks[],
      const int                     block_count,
      const double                  market_price,
      const ENUM_FTS_MARKET_TREND   market_trend,
      SFTSOrderBlockStatistics     &statistics,
      SFTSOrderBlockScoringResult  &result,
      string                       &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.scoring_time =
         SafeCurrentTime();

      ENUM_TIMEFRAMES timeframe =
         PERIOD_CURRENT;

      if(!ValidateInputs(
            blocks,
            block_count,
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

      result.input_block_count =
         block_count;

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
            result.scored_blocks,
            block_count) !=
         block_count)
        {
         error_message =
            "Unable to allocate Order Block scoring output.";

         result.error_message =
            error_message;

         return(false);
        }

      double score_total =
         0.0;

      double highest_bullish_score =
         -1.0;

      double highest_bearish_score =
         -1.0;

      for(int i = 0;
          i < block_count;
          i++)
        {
         statistics.scoring_attempts++;

         SFTSOrderBlockScoredBlock scored_block;
         scored_block.Reset();

         string score_error =
            "";

         if(!ScoreBlock(
               blocks[i],
               market_price,
               market_trend,
               scored_block,
               score_error))
           {
            error_message =
               StringFormat(
                  "Unable to score Order Block %I64u: %s",
                  blocks[i].order_block_id,
                  score_error);

            result.error_message =
               error_message;

            statistics.last_failure_time =
               result.scoring_time;

            statistics.last_error =
               error_message;

            return(false);
           }

         result.scored_blocks[i] =
            scored_block;

         result.evaluated_block_count++;

         statistics.successful_scores++;

         if(scored_block.accepted)
           {
            result.accepted_block_count++;

            if(scored_block.block.direction ==
               FTS_ORDER_BLOCK_BULLISH)
              {
               result.bullish_accepted_count++;

               if(scored_block.block.score >
                  highest_bullish_score)
                 {
                  highest_bullish_score =
                     scored_block.block.score;

                  result.highest_bullish_block_index =
                     i;
                 }
              }
            else
              {
               result.bearish_accepted_count++;

               if(scored_block.block.score >
                  highest_bearish_score)
                 {
                  highest_bearish_score =
                     scored_block.block.score;

                  result.highest_bearish_block_index =
                     i;
                 }
              }
           }
         else
           {
            result.rejected_block_count++;

            if(scored_block.block.IsTargetable())
               statistics.rejected_low_score_blocks++;
           }

         if(scored_block.block.IsTargetable())
            result.active_block_count++;
         else
            result.terminal_block_count++;

         CountStrength(
            scored_block.block.strength,
            result);

         const double score =
            scored_block.block.score;

         score_total +=
            score;

         if(i == 0 ||
            score >
               result.highest_score)
           {
            result.highest_score =
               score;

            result.highest_scored_block_index =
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
         block_count > 0 ?
         score_total/
         (double)block_count :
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

      if(!FTSValidateOrderBlockScoringResult(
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
   //| Score blocks from lifecycle result.                            |
   //+------------------------------------------------------------------+
   bool Score(
      SFTSOrderBlockLifecycleResult &lifecycle_result,
      const double                   market_price,
      const ENUM_FTS_MARKET_TREND    market_trend,
      SFTSOrderBlockStatistics      &statistics,
      SFTSOrderBlockScoringResult   &result,
      string                        &error_message)
     {
      result.Reset();

      error_message =
         "";

      string lifecycle_error =
         "";

      if(!FTSValidateOrderBlockLifecycleResult(
            lifecycle_result,
            lifecycle_error))
        {
         error_message =
            StringFormat(
               "Cannot score invalid Order Block lifecycle result: %s",
               lifecycle_error);

         result.error_message =
            error_message;

         return(false);
        }

      const int block_count =
         lifecycle_result.input_block_count;

      SFTSOrderBlock updated_blocks[];

      if(ArrayResize(
            updated_blocks,
            block_count) !=
         block_count)
        {
         error_message =
            "Unable to allocate lifecycle Order Block scoring input.";

         result.error_message =
            error_message;

         return(false);
        }

      for(int i = 0;
          i < block_count;
          i++)
        {
         updated_blocks[i] =
            lifecycle_result.updates[i].updated_block;
        }

      const bool scored =
         Score(
            updated_blocks,
            block_count,
            market_price,
            market_trend,
            statistics,
            result,
            error_message);

      ArrayFree(
         updated_blocks);

      return(scored);
     }

   //+------------------------------------------------------------------+
   //| Return strongest accepted block of requested direction.         |
   //+------------------------------------------------------------------+
   bool GetStrongestAcceptedBlock(
      SFTSOrderBlockScoringResult       &result,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      SFTSOrderBlockScoredBlock         &scored_block,
      string                            &error_message)
     {
      scored_block.Reset();

      error_message =
         "";

      string result_error =
         "";

      if(!FTSValidateOrderBlockScoringResult(
            result,
            result_error))
        {
         error_message =
            StringFormat(
               "Cannot query invalid Order Block scoring result: %s",
               result_error);

         return(false);
        }

      if(direction !=
            FTS_ORDER_BLOCK_BULLISH &&
         direction !=
            FTS_ORDER_BLOCK_BEARISH)
        {
         error_message =
            "Strongest Order Block query direction is invalid.";

         return(false);
        }

      int best_index =
         -1;

      double best_score =
         -1.0;

      for(int i = 0;
          i < result.evaluated_block_count;
          i++)
        {
         if(!result.scored_blocks[i].accepted)
            continue;

         if(result.scored_blocks[i].block.direction !=
            direction)
            continue;

         if(result.scored_blocks[i].block.score >
            best_score)
           {
            best_score =
               result.scored_blocks[i].block.score;

            best_index =
               i;
           }
        }

      if(best_index < 0)
        {
         error_message =
            StringFormat(
               "No accepted %s Order Block is available.",
               FTSOrderBlockDirectionToString(
                  direction));

         return(false);
        }

      scored_block =
         result.scored_blocks[
            best_index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return nearest accepted block of requested direction.           |
   //+------------------------------------------------------------------+
   bool GetNearestAcceptedBlock(
      SFTSOrderBlockScoringResult       &result,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      const double                       market_price,
      SFTSOrderBlockScoredBlock         &scored_block,
      string                            &error_message)
     {
      scored_block.Reset();

      error_message =
         "";

      string result_error =
         "";

      if(!FTSValidateOrderBlockScoringResult(
            result,
            result_error))
        {
         error_message =
            StringFormat(
               "Cannot query invalid Order Block scoring result: %s",
               result_error);

         return(false);
        }

      if(direction !=
            FTS_ORDER_BLOCK_BULLISH &&
         direction !=
            FTS_ORDER_BLOCK_BEARISH)
        {
         error_message =
            "Nearest Order Block query direction is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0)
        {
         error_message =
            "Nearest Order Block query market price is invalid.";

         return(false);
        }

      int best_index =
         -1;

      double best_distance =
         0.0;

      for(int i = 0;
          i < result.evaluated_block_count;
          i++)
        {
         if(!result.scored_blocks[i].accepted)
            continue;

         if(result.scored_blocks[i].block.direction !=
            direction)
            continue;

         const double distance =
            MathAbs(
               result.scored_blocks[i].block.midpoint-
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
               "No accepted %s Order Block is available.",
               FTSOrderBlockDirectionToString(
                  direction));

         return(false);
        }

      scored_block =
         result.scored_blocks[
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
   //| Return configured minimum score.                               |
   //+------------------------------------------------------------------+
   double MinimumAcceptedScore()
     {
      return(
         m_config.minimum_accepted_score);
     }
  };
  
  //+------------------------------------------------------------------+
//| Complete institutional Order Block Engine orchestrator.          |
//+------------------------------------------------------------------+
class CFTSOrderBlockEngine : public CFTSModule
  {
private:
   string                             m_symbol;
   ENUM_TIMEFRAMES                    m_timeframe;

   SFTSOrderBlockEngineConfig         m_config;
   SFTSOrderBlockStatistics           m_statistics;
   SFTSOrderBlockEngineSnapshot       m_snapshot;

   CFTSOrderBlockCandidateDetector    m_candidate_detector;
   CFTSOrderBlockConfirmationEngine   m_confirmation_engine;
   CFTSOrderBlockLifecycleEngine      m_lifecycle_engine;
   CFTSOrderBlockScoringEngine        m_scoring_engine;

   SFTSOrderBlock                     m_persistent_blocks[];
   SFTSOrderBlockEvent                m_persistent_events[];

   SFTSCommittedOrderBlockEvent        m_pending_order_block_events[];
   SFTSCommittedOrderBlockEvent        m_committed_order_block_events[];
   SFTSCommittedOrderBlockSnapshot     m_committed_order_block_snapshot;

   ulong                               m_bound_analysis_cycle_id;
   ulong                               m_bound_snapshot_generation;
   datetime                            m_bound_closed_bar_time;
   ulong                               m_bound_structure_event_id;
   string                              m_bound_structure_fingerprint;
   ulong                               m_bound_liquidity_event_id;
   string                              m_bound_liquidity_fingerprint;
   ulong                               m_next_lifecycle_event_id;

   CFTSRuntimeContext                *m_runtime_context;
   CFTSMarketDataEngine              *m_market_data_engine;
   CFTSIndicatorEngine               *m_indicator_engine;
   CFTSTimeframeEngine               *m_timeframe_engine;
   CFTSMarketStructureEngine         *m_structure_engine;
   CFTSLiquidityEngine               *m_liquidity_engine;

   CFTSLogger                        *m_logger;
   CFTSErrorHandler                  *m_error_handler;
   CFTSPerformanceMonitor            *m_performance_monitor;
   CFTSEventBus                      *m_event_bus;

   ENUM_FTS_ORDER_BLOCK_ENGINE_STATE  m_state;

   ulong                              m_refresh_cycle;
   ulong                              m_next_persistent_block_id;
   ulong                              m_next_persistent_event_id;

   datetime                           m_initialization_time;
   datetime                           m_last_refresh_time;
   datetime                           m_last_success_time;
   datetime                           m_last_failure_time;

   string                             m_last_error;

   int                                m_atr_period;
   int                                m_atr_handle;

   bool                               m_configured;
   bool                               m_initialized;
   bool                               m_running;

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
   //| Emit one structural-audit line directly to the Experts log.     |
   //| Direct Print is intentional: it bypasses logger category filters |
   //| during Phase 27.5 calibration without changing trading logic.    |
   //+------------------------------------------------------------------+
   void EmitStructuralAuditLine(const string line)
     {
      PrintFormat(
         "[Failure_To_Success] OrderBlockStructuralAudit | %s",
         line);

      if(m_logger != NULL)
         m_logger.Info(
            FTS_CATEGORY_GENERAL,
            "OrderBlockStructuralAudit",
            line);
     }

   //+------------------------------------------------------------------+
   //| Emit structural audit evidence for confirmed Order Blocks.      |
   //+------------------------------------------------------------------+
   void LogStructuralAudit(
      SFTSOrderBlockConfirmationResult &confirmation_result,
      SFTSOrderBlockLifecycleResult    &lifecycle_result)
     {
      EmitStructuralAuditLine(
         StringFormat(
            "SUMMARY cycle=%I64u confirmed=%d lifecycle_inputs=%d evaluated=%d skipped_terminal=%d events=%d replay_mode=HISTORICAL_POST_ACTIVATION",
            m_refresh_cycle,
            confirmation_result.accepted_candidate_count,
            lifecycle_result.input_block_count,
            lifecycle_result.evaluated_block_count,
            lifecycle_result.skipped_terminal_block_count,
            lifecycle_result.total_event_count));

      for(int i=0; i<confirmation_result.accepted_candidate_count; i++)
        {
         SFTSOrderBlock block=confirmation_result.confirmed_blocks[i];

         EmitStructuralAuditLine(
            StringFormat(
               "CONFIRMED id=%I64u symbol=%s timeframe=%s direction=%s class=%s source=%s break_type=%s break_time=%s broken_swing=%s broken_level=%.10f confirmation_price=%.10f origin_time=%s origin_shift=%d origin_ohlc=%.10f/%.10f/%.10f/%.10f origin_body_ratio=%.6f displacement_start=%s displacement_end=%s displacement_bars=%d displacement_points=%.2f displacement_atr_ratio=%.6f zone_low=%.10f zone_high=%.10f proximal=%.10f distal=%.10f width=%.10f base_start=%s base_end=%s base_bars=%d base_low=%.10f base_high=%.10f base_overlap=%.4f base_drift=%.4f execution_refined=%s execution_start=%s execution_end=%s execution_bars=%d execution_low=%.10f execution_high=%.10f compression_ratio=%.4f refinement_percent=%.2f activation_time=%s creation_shift=%d state=%s",
               block.order_block_id,
               block.symbol,
               EnumToString(block.timeframe),
               FTSOrderBlockDirectionToString(block.direction),
               FTSOrderBlockClassToString(block.block_class),
               FTSOrderBlockSourceTypeToString(block.source_type),
               EnumToString(block.structure_reference.break_type),
               TimeToString(block.structure_reference.break_time,TIME_DATE|TIME_MINUTES),
               TimeToString(block.structure_reference.broken_swing_time,TIME_DATE|TIME_MINUTES),
               block.structure_reference.broken_level,
               block.structure_reference.confirmation_price,
               TimeToString(block.origin.candle_time,TIME_DATE|TIME_MINUTES),
               block.origin.candle_shift,
               block.origin.open,
               block.origin.high,
               block.origin.low,
               block.origin.close,
               block.origin.body_ratio,
               TimeToString(block.displacement.start_time,TIME_DATE|TIME_MINUTES),
               TimeToString(block.displacement.end_time,TIME_DATE|TIME_MINUTES),
               block.displacement.bar_count,
               block.displacement.displacement_points,
               block.displacement.atr_ratio,
               block.zone_low,
               block.zone_high,
               block.proximal_level,
               block.distal_level,
               block.zone_width,
               TimeToString(block.base_start_time,TIME_DATE|TIME_MINUTES),
               TimeToString(block.base_end_time,TIME_DATE|TIME_MINUTES),
               block.base_bar_count,block.base_low,block.base_high,
               block.base_overlap_ratio,block.base_drift_ratio,
               block.execution_refined?"true":"false",
               TimeToString(block.execution_start_time,TIME_DATE|TIME_MINUTES),
               TimeToString(block.execution_end_time,TIME_DATE|TIME_MINUTES),
               block.execution_bar_count,block.execution_low,block.execution_high,
               block.compression_ratio,block.refinement_percent,
               TimeToString(block.activation_time,TIME_DATE|TIME_MINUTES),
               block.creation_shift,
               FTSOrderBlockStateToString(block.state)));
        }

      for(int i=0; i<ArraySize(lifecycle_result.updates); i++)
        {
         SFTSOrderBlockLifecycleUpdate update=lifecycle_result.updates[i];

         EmitStructuralAuditLine(
            StringFormat(
               "LIFECYCLE id=%I64u original_state=%s final_state=%s activation_time=%s first_eligible_bar=%s last_evaluated_bar=%s first_delay_seconds=%I64d evaluated_bars=%d age_bars=%d changed=%s terminal=%s terminal_event=%s first_touch=%s partial_time=%s full_time=%s invalidation_time=%s expiry_time=%s archival_time=%s touches=%d mitigations=%d penetration=%.10f mitigation_percent=%.4f invalidation_level=%.10f invalidated=%s expired=%s archived=%s active=%s invalidation_reason=%s archival_reason=%s",
               update.original_block.order_block_id,
               FTSOrderBlockStateToString(update.original_block.state),
               FTSOrderBlockStateToString(update.updated_block.state),
               TimeToString(update.original_block.activation_time,TIME_DATE|TIME_MINUTES),
               TimeToString(update.first_evaluated_bar_time,TIME_DATE|TIME_MINUTES),
               TimeToString(update.last_evaluated_bar_time,TIME_DATE|TIME_MINUTES),
               (long)(update.first_evaluated_bar_time-update.original_block.activation_time),
               update.evaluated_bar_count,
               update.updated_block.age_bars,
               update.changed ? "true" : "false",
               update.terminal ? "true" : "false",
               FTSOrderBlockEventTypeToString(update.terminal_event_type),
               TimeToString(update.updated_block.first_touch_time,TIME_DATE|TIME_MINUTES),
               TimeToString(update.updated_block.partial_mitigation_time,TIME_DATE|TIME_MINUTES),
               TimeToString(update.updated_block.full_mitigation_time,TIME_DATE|TIME_MINUTES),
               TimeToString(update.updated_block.invalidation_time,TIME_DATE|TIME_MINUTES),
               TimeToString(update.updated_block.expiry_time,TIME_DATE|TIME_MINUTES),
               TimeToString(update.updated_block.archival_time,TIME_DATE|TIME_MINUTES),
               update.updated_block.touch_count,
               update.updated_block.mitigation_count,
               update.updated_block.penetrated_depth,
               update.updated_block.mitigation_percent,
               update.updated_block.invalidation_level,
               update.updated_block.invalidated ? "true" : "false",
               update.updated_block.expired ? "true" : "false",
               update.updated_block.archived ? "true" : "false",
               update.updated_block.active ? "true" : "false",
               update.updated_block.invalidation_reason,
               update.updated_block.archival_reason));
        }

      for(int i=0; i<lifecycle_result.total_event_count; i++)
        {
         SFTSOrderBlockEvent event=lifecycle_result.events[i];

         EmitStructuralAuditLine(
            StringFormat(
               "TRANSITION id=%I64u event=%s previous=%s next=%s event_time=%s event_shift=%d event_price=%.10f penetration=%.10f mitigation_percent=%.4f reason=%s",
               event.order_block_id,
               FTSOrderBlockEventTypeToString(event.event_type),
               FTSOrderBlockStateToString(event.previous_state),
               FTSOrderBlockStateToString(event.resulting_state),
               TimeToString(event.event_time,TIME_DATE|TIME_MINUTES),
               event.event_bar_shift,
               event.event_price,
               event.zone_penetration,
               event.mitigation_percent,
               event.reason));
        }
     }

   //+------------------------------------------------------------------+
   //| Emit institutional quality scoring audit.                      |
   //+------------------------------------------------------------------+
   void LogQualityScoring(
      SFTSOrderBlockScoringResult &result)
     {
      if(!m_config.log_confirmations)
         return;

      PrintFormat(
         "[Failure_To_Success] OrderBlockQualityScoring | SUMMARY blocks=%d accepted=%d rejected=%d highest=%.2f average=%.2f highest_bullish_index=%d highest_bearish_index=%d",
         result.evaluated_block_count,
         result.accepted_block_count,
         result.rejected_block_count,
         result.highest_score,
         result.average_score,
         result.highest_bullish_block_index,
         result.highest_bearish_block_index);

      for(int i=0;i<result.evaluated_block_count;i++)
        {
         SFTSOrderBlockScoredBlock scored=result.scored_blocks[i];
         PrintFormat(
            "[Failure_To_Success] OrderBlockQualityScoring | id=%I64u score=%.2f strength=%s accepted=%s structure=%.2f liquidity=%.2f displacement=%.2f parent_base=%.2f executable_refinement=%.2f origin=%.2f freshness=%.2f mitigation=%.2f proximity=%.2f trend=%.2f terminal_penalty=%.2f",
            scored.block.order_block_id,
            scored.block.score,
            FTSOrderBlockStrengthToString(scored.block.strength),
            scored.accepted?"true":"false",
            scored.breakdown.structure_score,
            scored.breakdown.liquidity_score,
            scored.breakdown.displacement_score,
            scored.breakdown.parent_base_score,
            scored.breakdown.executable_refinement_score,
            scored.breakdown.origin_quality_score,
            scored.breakdown.freshness_score,
            scored.breakdown.mitigation_score,
            scored.breakdown.proximity_score,
            scored.breakdown.trend_alignment_score,
            scored.breakdown.terminal_penalty);
        }
     }

   //+------------------------------------------------------------------+
   //| Resolve current market reference price.                         |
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
      ZeroMemory(
         tick);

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

      double bid =
         0.0;

      ResetLastError();

      if(SymbolInfoDouble(
            m_symbol,
            SYMBOL_BID,
            bid) &&
         MathIsValidNumber(
            bid) &&
         bid > 0.0)
        {
         market_price =
            bid;

         return(true);
        }

      double last_closed_price =
         iClose(
            m_symbol,
            m_timeframe,
            1);

      if(MathIsValidNumber(
            last_closed_price) &&
         last_closed_price > 0.0)
        {
         market_price =
            last_closed_price;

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
   //| Record one failed module operation.                             |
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
         FTS_ORDER_BLOCK_ENGINE_FAILED;

      if(m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_GENERAL,
            "OrderBlockEngine",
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
   //| Record one performance measurement.                             |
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

   //+------------------------------------------------------------------+
   //| Publish one custom Order Block event.                           |
   //+------------------------------------------------------------------+

   bool FindPersistentBlockById(
      const ulong order_block_id,
      SFTSOrderBlock &block) const
     {
      block.Reset();

      for(int index=0;index<ArraySize(m_persistent_blocks);index++)
        {
         if(m_persistent_blocks[index].order_block_id==order_block_id)
           {
            block=m_persistent_blocks[index];
            return(true);
           }
        }

      return(false);
     }

//+------------------------------------------------------------------+
//| Queue one provenance-complete pending Order Block event.         |
//+------------------------------------------------------------------+
bool QueuePendingOrderBlockEvent(
   const SFTSOrderBlock      &block,
   const SFTSOrderBlockEvent &source_event,
   string                    &error_message)
  {
   error_message =
      "";

   // The closed-bar transaction must already be bound to authoritative
   // cycle and Structure provenance. Liquidity source identity is owned
   // by the individual Order Block and is validated separately below.
   if(m_bound_analysis_cycle_id == 0 ||
      m_bound_snapshot_generation == 0 ||
      m_bound_closed_bar_time <= 0 ||
      m_bound_structure_event_id == 0 ||
      StringLen(
         m_bound_structure_fingerprint) == 0)
     {
      error_message =
         "Order Block Engine has no committed upstream cycle provenance.";

      return(false);
     }

   if(!block.valid ||
      block.order_block_id == 0)
     {
      error_message =
         "Cannot queue a lifecycle event for an invalid Order Block.";

      return(false);
     }

   if(StringLen(
         block.symbol) == 0 ||
      !FTSIsValidTimeframe(
         block.timeframe) ||
      block.direction ==
         FTS_ORDER_BLOCK_DIRECTION_NONE ||
      block.origin.candle_time <= 0)
     {
      error_message =
         "Cannot queue an Order Block with invalid identity or origin provenance.";

      return(false);
     }

   if(!MathIsValidNumber(
         block.zone_low) ||
      !MathIsValidNumber(
         block.zone_high) ||
      block.zone_low <= 0.0 ||
      block.zone_high <=
         block.zone_low)
     {
      error_message =
         "Cannot queue an Order Block event with invalid zone geometry.";

      return(false);
     }

   if(!source_event.valid ||
      !source_event.confirmed ||
      source_event.event_id == 0 ||
      source_event.order_block_id == 0 ||
      source_event.event_type ==
         FTS_ORDER_BLOCK_EVENT_NONE)
     {
      error_message =
         "Cannot queue an invalid Order Block lifecycle event.";

      return(false);
     }

   if(source_event.order_block_id !=
      block.order_block_id)
     {
      error_message =
         "Order Block lifecycle event references a different Order Block ID.";

      return(false);
     }

   if(source_event.symbol !=
      block.symbol)
     {
      error_message =
         "Order Block lifecycle event symbol does not match its block.";

      return(false);
     }

   if(source_event.timeframe !=
      block.timeframe)
     {
      error_message =
         "Order Block lifecycle event timeframe does not match its block.";

      return(false);
     }

   if(source_event.event_time <= 0)
     {
      error_message =
         "Order Block lifecycle event time is invalid.";

      return(false);
     }

   if(source_event.event_time >
      m_bound_closed_bar_time)
     {
      error_message =
         "Order Block lifecycle event occurs after the bound closed bar.";

      return(false);
     }

   if(!MathIsValidNumber(
         source_event.event_price) ||
      source_event.event_price <= 0.0)
     {
      error_message =
         "Order Block lifecycle event price is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         source_event.mitigation_percent) ||
      source_event.mitigation_percent < 0.0 ||
      source_event.mitigation_percent > 100.0)
     {
      error_message =
         "Order Block lifecycle event mitigation percentage is invalid.";

      return(false);
     }

   // Every immutable lifecycle event must retain the exact Liquidity
   // event that originally authorized this individual Order Block --
   // UNLESS the block's own confirmation_mode legitimately permits
   // structure-alone acceptance (REM-001 fix): a block correctly accepted
   // without Liquidity confirmation under STRUCTURE_ONLY or
   // STRUCTURE_OR_LIQUIDITY is not required to carry Liquidity provenance
   // at all. Every other mode (the shipped default STRUCTURE_AND_LIQUIDITY,
   // and LIQUIDITY_ONLY) retains the original, unconditional requirement.
   const bool liquidity_legitimately_absent =
      !block.liquidity_confirmed &&
      (m_config.confirmation_mode ==
          FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_ONLY ||
       m_config.confirmation_mode ==
          FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_OR_LIQUIDITY);

   SFTSOrderBlockLiquidityReference liquidity_reference =
      block.liquidity_reference;

   if(!liquidity_legitimately_absent)
     {
      if(!block.liquidity_confirmed)
        {
         error_message =
            "Cannot queue an immutable Order Block event without Liquidity confirmation.";

         return(false);
        }

      if(!block.liquidity_reference.HasCompleteProvenance())
        {
         error_message =
            "Cannot queue an Order Block event with incomplete Liquidity provenance.";

         return(false);
        }

      string liquidity_validation_error =
         "";

      if(!FTSValidateOrderBlockLiquidityReference(
            liquidity_reference,
            liquidity_validation_error))
        {
         error_message =
            StringFormat(
               "Cannot queue Order Block lifecycle event: %s",
               liquidity_validation_error);

         return(false);
        }

      if(liquidity_reference.timeframe !=
         block.timeframe)
        {
         error_message =
            "Order Block Liquidity provenance timeframe does not match the block.";

         return(false);
        }

      if(liquidity_reference.event_time >
         block.confirmation_time &&
         block.confirmation_time > 0)
        {
         error_message =
            "Order Block Liquidity provenance occurs after block confirmation.";

         return(false);
        }
     }

   // Validate the complete source lifecycle contract before converting
   // it into the immutable committed-event representation.
   SFTSOrderBlockEvent validated_source_event =
      source_event;

   string source_validation_error =
      "";

   if(!FTSValidateOrderBlockEvent(
         validated_source_event,
         source_validation_error))
     {
      error_message =
         StringFormat(
            "Cannot queue invalid Order Block source event: %s",
            source_validation_error);

      return(false);
     }

   const string liquidity_fingerprint =
      liquidity_reference.liquidity_event_fingerprint;

   const string fingerprint =
      FTSBuildOrderBlockLifecycleFingerprint(
         block.symbol,
         block.timeframe,
         block.order_block_id,
         source_event.event_type,
         block.origin.candle_time,
         source_event.event_time,
         block.zone_low,
         block.zone_high,
         m_bound_structure_fingerprint,
         liquidity_fingerprint);

   if(StringLen(
         fingerprint) == 0)
     {
      error_message =
         "Unable to construct Order Block lifecycle fingerprint.";

      return(false);
     }

   // A matching pending or committed fingerprint means this exact
   // immutable lifecycle transition has already been accepted.
   for(int index = 0;
       index < ArraySize(
          m_pending_order_block_events);
       index++)
     {
      if(m_pending_order_block_events[index].fingerprint ==
         fingerprint)
         return(true);
     }

   for(int index = 0;
       index < ArraySize(
          m_committed_order_block_events);
       index++)
     {
      if(m_committed_order_block_events[index].fingerprint ==
         fingerprint)
         return(true);
     }

   if(m_next_lifecycle_event_id == 0)
      m_next_lifecycle_event_id =
         1;

   SFTSCommittedOrderBlockEvent pending;
   pending.Reset();

   pending.lifecycle_event_id =
      m_next_lifecycle_event_id;

   pending.order_block_id =
      block.order_block_id;

   pending.analysis_cycle_id =
      m_bound_analysis_cycle_id;

   pending.snapshot_generation =
      m_bound_snapshot_generation;

   pending.symbol =
      block.symbol;

   pending.timeframe =
      block.timeframe;

   pending.direction =
      block.direction;

   pending.event_type =
      source_event.event_type;

   pending.previous_state =
      source_event.previous_state;

   pending.resulting_state =
      source_event.resulting_state;

   pending.origin_bar_time =
      block.origin.candle_time;

   pending.event_time =
      source_event.event_time;

   pending.commit_time =
      0;

   pending.zone_low =
      block.zone_low;

   pending.zone_high =
      block.zone_high;

   pending.event_price =
      source_event.event_price;

   pending.mitigation_percent =
      source_event.mitigation_percent;

   // Structure remains part of the bound closed-bar transaction.
   pending.source_structure_event_id =
      m_bound_structure_event_id;

   pending.source_structure_fingerprint =
      m_bound_structure_fingerprint;

   // Liquidity provenance is block-specific and must never be replaced
   // by the current cycle's latest Liquidity event.
   pending.source_liquidity_event_id =
      liquidity_reference.liquidity_event_id;

   pending.source_liquidity_event_fingerprint =
      liquidity_reference.liquidity_event_fingerprint;

   // REM-001 fix: captured once here so downstream commit/publish gates
   // (CommitPendingOrderBlockEvents() Stage 3, and this struct's own
   // Validate()) can distinguish "legitimately confirmed on structure
   // alone" from "should have had Liquidity confirmation but doesn't"
   // without needing confirmation_mode context of their own.
   pending.liquidity_confirmed =
      block.liquidity_confirmed;

   pending.commit_state =
      FTS_ORDER_BLOCK_COMMIT_PENDING;

   pending.mitigated =
      source_event.event_type ==
         FTS_ORDER_BLOCK_EVENT_TOUCHED ||
      source_event.event_type ==
         FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION ||
      source_event.event_type ==
         FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION;

   pending.invalidated =
      source_event.event_type ==
         FTS_ORDER_BLOCK_EVENT_INVALIDATED ||
      source_event.event_type ==
         FTS_ORDER_BLOCK_EVENT_EXPIRED;

   pending.consumed =
      source_event.event_type ==
         FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION ||
      source_event.event_type ==
         FTS_ORDER_BLOCK_EVENT_ARCHIVED ||
      source_event.event_type ==
         FTS_ORDER_BLOCK_EVENT_EXPIRED ||
      source_event.event_type ==
         FTS_ORDER_BLOCK_EVENT_INVALIDATED;

   pending.historical_reconstruction =
      false;

   pending.immutable =
      true;

   pending.valid =
      true;

   pending.fingerprint =
      fingerprint;

   pending.reason =
      source_event.reason;

   pending.error_message =
      "";

   // Validate before mutating pending storage. This prevents a failed
   // event from leaving a resized but uninitialized array element.
   string validation_error =
      "";

   if(!pending.Validate(
         validation_error))
     {
      error_message =
         validation_error;

      return(false);
     }

   const int old_size =
      ArraySize(
         m_pending_order_block_events);

   const int new_size =
      old_size+
      1;

   if(ArrayResize(
         m_pending_order_block_events,
         new_size) !=
      new_size)
     {
      error_message =
         "Unable to allocate pending Order Block event storage.";

      return(false);
     }

   m_pending_order_block_events[old_size] =
      pending;

   // Advance the identity only after the event has been validated and
   // successfully appended to authoritative pending storage.
   m_next_lifecycle_event_id++;

   if(m_next_lifecycle_event_id == 0)
      m_next_lifecycle_event_id =
         1;

   return(true);
  }

   bool PublishOrderBlockEvent(
      const string   event_code,
      const datetime event_time,
      const double   event_price,
      const long     integer_value,
      const string   details)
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
         "OrderBlockEngine";

      event.symbol =
         m_symbol;

      event.timeframe =
         m_timeframe;

      event.datetime_value_1 =
         event_time;

      event.double_value_1 =
         event_price;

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
            "OrderBlockEngine",
            StringFormat(
               "Order Block event publication failed: code=%s error=%s",
               event_code,
               publish_error));
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Validate all required upstream dependencies.                    |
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

      if(m_liquidity_engine == NULL)
        {
         error_message =
            "Liquidity Engine dependency is required.";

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

      if(!m_liquidity_engine.IsInitialized() ||
         !m_liquidity_engine.IsRunning())
        {
         error_message =
            "Liquidity Engine is not initialized and running.";

         return(false);
        }

      if(!m_liquidity_engine.IsValid())
        {
         error_message =
            "Liquidity Engine is not valid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize native ATR handle.                                   |
   //+------------------------------------------------------------------+
   bool InitializeATR(
      string &error_message)
     {
      error_message =
         "";

      if(m_atr_handle !=
         INVALID_HANDLE)
        {
         IndicatorRelease(
            m_atr_handle);

         m_atr_handle =
            INVALID_HANDLE;
        }

      ResetLastError();

      m_atr_handle =
         iATR(
            m_symbol,
            m_timeframe,
            m_atr_period);

      if(m_atr_handle ==
         INVALID_HANDLE)
        {
         error_message =
            StringFormat(
               "Unable to create ATR(%d) handle for %s %s. Error=%d.",
               m_atr_period,
               m_symbol,
               EnumToString(
                  m_timeframe),
               GetLastError());

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Release native ATR handle.                                      |
   //+------------------------------------------------------------------+
   void ReleaseATR()
     {
      if(m_atr_handle ==
         INVALID_HANDLE)
         return;

      IndicatorRelease(
         m_atr_handle);

      m_atr_handle =
         INVALID_HANDLE;
     }

   //+------------------------------------------------------------------+
   //| Copy ATR values aligned with series-ordered closed bars.        |
   //+------------------------------------------------------------------+
   bool BuildATRValues(
      SFTSTimeframeBar &bars[],
      const int         bar_count,
      double           &atr_values[],
      int              &atr_count,
      string           &error_message)
     {
      ArrayFree(
         atr_values);

      atr_count =
         0;

      error_message =
         "";

      if(bar_count <= 0 ||
         bar_count >
            ArraySize(
               bars))
        {
         error_message =
            "ATR builder received an invalid bar count.";

         return(false);
        }

      if(m_atr_handle ==
         INVALID_HANDLE)
        {
         error_message =
            "ATR handle is not initialized.";

         return(false);
        }

      if(!m_config.require_atr_confirmation)
        {
         return(true);
        }

      if(ArrayResize(
            atr_values,
            bar_count) !=
         bar_count)
        {
         error_message =
            "Unable to allocate Order Block ATR storage.";

         return(false);
        }

      ArrayInitialize(
         atr_values,
         0.0);

      const int calculated =
         BarsCalculated(
            m_atr_handle);

      if(calculated <=
         m_atr_period)
        {
         error_message =
            StringFormat(
               "ATR indicator is not ready. BarsCalculated=%d required>%d.",
               calculated,
               m_atr_period);

         ArrayFree(
            atr_values);

         return(false);
        }

      for(int i = 0;
          i < bar_count;
          i++)
        {
         double copied_value[];

         if(ArrayResize(
               copied_value,
               1) != 1)
           {
            ArrayFree(
               atr_values);

            error_message =
               "Unable to allocate temporary ATR value storage.";

            return(false);
           }

         ResetLastError();

         const int copied =
            CopyBuffer(
               m_atr_handle,
               0,
               bars[i].shift,
               1,
               copied_value);

         if(copied != 1)
           {
            const int copy_error =
               GetLastError();

            ArrayFree(
               copied_value);

            ArrayFree(
               atr_values);

            error_message =
               StringFormat(
                  "Unable to copy ATR at bar index %d shift %d. Copied=%d Error=%d.",
                  i,
                  bars[i].shift,
                  copied,
                  copy_error);

            return(false);
           }

         atr_values[i] =
            copied_value[0];

         ArrayFree(
            copied_value);

         if(!MathIsValidNumber(
               atr_values[i]) ||
            atr_values[i] <= 0.0)
           {
            ArrayFree(
               atr_values);

            error_message =
               StringFormat(
                  "ATR value is invalid at bar index %d.",
                  i);

            return(false);
           }
        }

      atr_count =
         bar_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether confirmation mode requires liquidity history.    |
   //+------------------------------------------------------------------+
   bool LiquidityHistoryRequired()
     {
      return(
         m_config.confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_LIQUIDITY_ONLY ||
         m_config.confirmation_mode ==
            FTS_ORDER_BLOCK_CONFIRM_STRUCTURE_AND_LIQUIDITY);
     }

   //+------------------------------------------------------------------+
   //| Copy Liquidity Engine events when available.                    |
   //+------------------------------------------------------------------+
   bool CopyLiquidityEventsForConfirmation(
      SFTSLiquiditySweep &liquidity_events[],
      int                 &liquidity_event_count,
      string              &error_message)
     {
      ArrayFree(
         liquidity_events);

      liquidity_event_count =
         0;

      error_message =
         "";

      string copy_error =
         "";

      if(m_liquidity_engine.CopyEvents(
            liquidity_events,
            liquidity_event_count,
            copy_error))
        {
         // Discovery Item D12 (docs/institutional-roadmap/00-MASTER-ROADMAP.md): the chronological-order
         // check applied to liquidity_events[] in ValidateInputs() (~line 8293) requires strict
         // non-decreasing event_time, but CopyEvents() offers no ordering guarantee of its own -- the
         // same defect class already fixed for OrderBlock's own structure-break copy and Liquidity's
         // structure-break copy. This is a fourth, independent call site: OrderBlock's own copy of
         // Liquidity's event list. Sorting defensively at the point of consumption is correct regardless
         // of whether the upstream Liquidity list is itself ever out of order. Insertion sort:
         // liquidity_event_count is bounded and the source is expected to already be close to sorted.
         for(int liquidity_event_index=1;
             liquidity_event_index<liquidity_event_count;
             liquidity_event_index++)
           {
            SFTSLiquiditySweep liquidity_event_key=
               liquidity_events[liquidity_event_index];

            int liquidity_event_j=
               liquidity_event_index-1;

            while(liquidity_event_j>=0 &&
                  liquidity_events[liquidity_event_j].event_time>
                     liquidity_event_key.event_time)
              {
               liquidity_events[liquidity_event_j+1]=
                  liquidity_events[liquidity_event_j];

               liquidity_event_j--;
              }

            liquidity_events[liquidity_event_j+1]=
               liquidity_event_key;
           }

         return(true);
        }

      ArrayFree(
         liquidity_events);

      liquidity_event_count =
         0;

      if(LiquidityHistoryRequired())
        {
         error_message =
            StringFormat(
               "Order Block confirmation requires liquidity history: %s",
               copy_error);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy immutable committed Liquidity events for this transaction. |
   //+------------------------------------------------------------------+
   bool CopyCommittedLiquidityEventsForConfirmation(
      const int                      analytical_event_count,
      SFTSCommittedLiquidityEvent   &committed_events[],
      int                           &committed_event_count,
      string                        &error_message)
     {
      ArrayFree(
         committed_events);

      committed_event_count =
         0;

      error_message =
         "";

      // No analytical Liquidity evidence means there is nothing to
      // correlate. Structure-only confirmation may continue safely.
      if(analytical_event_count <= 0)
         return(true);

      if(m_liquidity_engine == NULL)
        {
         if(LiquidityHistoryRequired())
           {
            error_message =
               "Order Block confirmation requires committed Liquidity provenance, but the Liquidity Engine is unavailable.";

            return(false);
           }

         return(true);
        }

      if(m_bound_analysis_cycle_id == 0 ||
         m_bound_snapshot_generation == 0)
        {
         if(LiquidityHistoryRequired())
           {
            error_message =
               "Order Block confirmation requires a bound closed-bar transaction before committed Liquidity provenance can be copied.";

            return(false);
           }

         return(true);
        }

      string copy_error =
         "";

      if(!m_liquidity_engine.CopyCommittedLiquidityEventsForTransaction(
            m_bound_analysis_cycle_id,
            m_bound_snapshot_generation,
            committed_events,
            committed_event_count,
            copy_error))
        {
         ArrayFree(
            committed_events);

         committed_event_count =
            0;

         if(LiquidityHistoryRequired())
           {
            error_message =
               StringFormat(
                  "Order Block confirmation requires committed Liquidity provenance: %s",
                  copy_error);

            return(false);
           }

         return(true);
        }

      if(LiquidityHistoryRequired() &&
         committed_event_count <= 0)
        {
         error_message =
            "Order Block confirmation received analytical Liquidity evidence but no immutable committed Liquidity event for the bound transaction.";

         ArrayFree(
            committed_events);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return persistent block matching one candidate source.          |
   //+------------------------------------------------------------------+
   int FindPersistentBlockIndex(
      const SFTSOrderBlock &candidate)
     {
      const int block_count =
         ArraySize(
            m_persistent_blocks);

      for(int i = 0;
          i < block_count;
          i++)
        {
         if(m_persistent_blocks[i].symbol !=
            candidate.symbol)
            continue;

         if(m_persistent_blocks[i].timeframe !=
            candidate.timeframe)
            continue;

         if(m_persistent_blocks[i].direction !=
            candidate.direction)
            continue;

         // REM-002 fix: same scope-awareness gate as
         // ContainsDuplicateCandidate() -- a persistent block and an
         // incoming candidate from different ownership scopes are never
         // the same Order Block. Harmless for the order_block_id match
         // below: a genuinely re-matched persistent block's scope cannot
         // legitimately differ from its own stored value, so this filter
         // never excludes a true ID match, only false geometry matches
         // across differently-scoped entities.
         if(m_persistent_blocks[i].scope !=
            candidate.scope)
            continue;

         if(m_persistent_blocks[i].origin.candle_time ==
               candidate.origin.candle_time &&
            m_persistent_blocks[i].structure_reference.break_time ==
               candidate.structure_reference.break_time)
            return(i);

         if(m_persistent_blocks[i].order_block_id ==
            candidate.order_block_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Return persistent event matching one lifecycle event.           |
   //+------------------------------------------------------------------+
   int FindPersistentEventIndex(
      const SFTSOrderBlockEvent &candidate)
     {
      const int event_count =
         ArraySize(
            m_persistent_events);

      for(int i = 0;
          i < event_count;
          i++)
        {
         if(m_persistent_events[i].order_block_id !=
            candidate.order_block_id)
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
   //| Assign stable persistent block IDs.                             |
   //+------------------------------------------------------------------+
   bool AssignPersistentBlockIds(
      SFTSOrderBlock &blocks[],
      const int       block_count,
      string         &error_message)
     {
      error_message =
         "";

      for(int i = 0;
          i < block_count;
          i++)
        {
         const int persistent_index =
            FindPersistentBlockIndex(
               blocks[i]);

         if(persistent_index >= 0)
           {
            blocks[i].order_block_id =
               m_persistent_blocks[
                  persistent_index].order_block_id;

            continue;
           }

         if(m_next_persistent_block_id == 0)
           {
            error_message =
               "Persistent Order Block identifier overflow.";

            return(false);
           }

         blocks[i].order_block_id =
            m_next_persistent_block_id;

         m_next_persistent_block_id++;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Replace temporary block IDs inside generated events.            |
   //+------------------------------------------------------------------+
   void RemapEventBlockId(
      SFTSOrderBlockEvent &event,
      SFTSOrderBlock      &original_blocks[],
      SFTSOrderBlock      &persistent_blocks[],
      const int            block_count)
     {
      for(int i = 0;
          i < block_count;
          i++)
        {
         if(event.order_block_id !=
            original_blocks[i].order_block_id)
            continue;

         event.order_block_id =
            persistent_blocks[i].order_block_id;

         return;
        }
     }

   //+------------------------------------------------------------------+
   //| Commit scored Order Blocks into persistent storage.             |
   //+------------------------------------------------------------------+
   bool CommitBlocks(
      SFTSOrderBlockScoringResult &scoring_result,
      string                      &error_message)
     {
      error_message =
         "";

      for(int i = 0;
          i <
             scoring_result.evaluated_block_count;
          i++)
        {
         SFTSOrderBlock block =
            scoring_result.scored_blocks[i].block;

         const int existing_index =
            FindPersistentBlockIndex(
               block);

         if(existing_index >= 0)
           {
            const ulong persistent_id =
               m_persistent_blocks[
                  existing_index].order_block_id;

            block.order_block_id =
               persistent_id;

            m_persistent_blocks[
               existing_index] =
               block;

            continue;
           }

         const int current_count =
            ArraySize(
               m_persistent_blocks);

         if(current_count >=
             FTS_MAX_ORDER_BLOCKS)
           {
            error_message =
               "Persistent Order Block capacity has been reached.";

            return(false);
           }

         if(ArrayResize(
               m_persistent_blocks,
               current_count+1) !=
            current_count+1)
           {
            error_message =
               "Unable to expand persistent Order Block storage.";

            return(false);
           }

         m_persistent_blocks[current_count] =
            block;

         m_statistics.confirmed_blocks++;

         if(block.direction ==
            FTS_ORDER_BLOCK_BULLISH)
            m_statistics.bullish_blocks++;
         else
            m_statistics.bearish_blocks++;

         if(block.scope ==
            FTS_ORDER_BLOCK_INTERNAL)
            m_statistics.internal_blocks++;
         else
            m_statistics.external_blocks++;

         switch(block.block_class)
           {
            case FTS_ORDER_BLOCK_CONTINUATION:
               m_statistics.continuation_blocks++;
               break;

            case FTS_ORDER_BLOCK_REVERSAL:
               m_statistics.reversal_blocks++;
               break;

            case FTS_ORDER_BLOCK_BREAKER:
               m_statistics.breaker_blocks++;
               break;

            case FTS_ORDER_BLOCK_MITIGATION:
               m_statistics.mitigation_blocks++;
               break;

            default:
               break;
           }

         if(block.structure_confirmed)
            m_statistics.structure_confirmed_blocks++;

         if(block.liquidity_confirmed)
            m_statistics.liquidity_confirmed_blocks++;

         if(block.displacement_confirmed)
            m_statistics.displacement_confirmed_blocks++;

         m_statistics.last_confirmation_time =
            block.confirmation_time;

         if(m_config.log_confirmations &&
            m_logger != NULL)
           {
            m_logger.Info(
               FTS_CATEGORY_GENERAL,
               "OrderBlockEngine",
               StringFormat(
                  "Committed Order Block: %s",
                  FTSOrderBlockToString(
                     block)));
           }

        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Commit unique Order Block lifecycle events.                     |
   //+------------------------------------------------------------------+
   bool CommitEvents(
      SFTSOrderBlockEvent &events[],
      const int            event_count,
      string              &error_message)
     {
      error_message =
         "";

      for(int i = 0;
          i < event_count;
          i++)
        {
         SFTSOrderBlockEvent event =
            events[i];

         if(FindPersistentEventIndex(
               event) >= 0)
           {
            m_statistics.duplicate_event_rejections++;

            continue;
           }

         if(m_next_persistent_event_id == 0)
           {
            error_message =
               "Persistent Order Block event identifier overflow.";

            return(false);
           }

         event.event_id =
            m_next_persistent_event_id;

         m_next_persistent_event_id++;

         const int current_count =
            ArraySize(
               m_persistent_events);

         if(current_count >=
             FTS_MAX_ORDER_BLOCK_EVENTS)
           {
            error_message =
               "Persistent Order Block event capacity has been reached.";

            return(false);
           }

         if(ArrayResize(
               m_persistent_events,
               current_count+1) !=
            current_count+1)
           {
            error_message =
               "Unable to expand persistent Order Block event storage.";

            return(false);
           }

         m_persistent_events[current_count] =
            event;

         string event_code =
            "ORDER_BLOCK_EVENT";

         switch(event.event_type)
           {
            case FTS_ORDER_BLOCK_EVENT_CANDIDATE_CREATED:
               event_code =
                  "ORDER_BLOCK_CANDIDATE";

               m_statistics.published_candidate_events++;
               break;

            case FTS_ORDER_BLOCK_EVENT_CONFIRMED:
               event_code =
                  "ORDER_BLOCK_CONFIRMED";

               m_statistics.last_confirmation_time =
                  event.event_time;
               break;

            case FTS_ORDER_BLOCK_EVENT_ACTIVATED:
               event_code =
                  "ORDER_BLOCK_ACTIVATED";
               break;

            case FTS_ORDER_BLOCK_EVENT_TOUCHED:
               event_code =
                  "ORDER_BLOCK_TOUCHED";

               m_statistics.last_mitigation_time =
                  event.event_time;
               break;

            case FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION:
               event_code =
                  "ORDER_BLOCK_PARTIAL_MITIGATION";

               m_statistics.last_mitigation_time =
                  event.event_time;
               break;

            case FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION:
               event_code =
                  "ORDER_BLOCK_FULL_MITIGATION";

               m_statistics.last_mitigation_time =
                  event.event_time;
               break;

            case FTS_ORDER_BLOCK_EVENT_INVALIDATED:
               event_code =
                  "ORDER_BLOCK_INVALIDATED";

               m_statistics.last_invalidation_time =
                  event.event_time;
               break;

            case FTS_ORDER_BLOCK_EVENT_ARCHIVED:
               event_code =
                  "ORDER_BLOCK_ARCHIVED";
               break;

            case FTS_ORDER_BLOCK_EVENT_EXPIRED:
               event_code =
                  "ORDER_BLOCK_EXPIRED";
               break;

            default:
               break;
           }

         if(m_config.log_mitigation &&
            (event.event_type ==
                FTS_ORDER_BLOCK_EVENT_TOUCHED ||
             event.event_type ==
                FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION ||
             event.event_type ==
                FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION) &&
            m_logger != NULL)
           {
            m_logger.Info(
               FTS_CATEGORY_GENERAL,
               "OrderBlockEngine",
               FTSOrderBlockEventToString(
                  event));
           }

         if(m_config.log_invalidations &&
            (event.event_type ==
                FTS_ORDER_BLOCK_EVENT_INVALIDATED ||
             event.event_type ==
                FTS_ORDER_BLOCK_EVENT_EXPIRED ||
             event.event_type ==
                FTS_ORDER_BLOCK_EVENT_ARCHIVED) &&
            m_logger != NULL)
           {
            m_logger.Info(
               FTS_CATEGORY_GENERAL,
               "OrderBlockEngine",
               FTSOrderBlockEventToString(
                  event));
           }

         SFTSOrderBlock source_block;
         source_block.Reset();

         if(!FindPersistentBlockById(
               event.order_block_id,
               source_block))
           {
            error_message="Order Block lifecycle event references an unknown block.";
            return(false);
           }

         string queue_error="";
         if(!QueuePendingOrderBlockEvent(
               source_block,
               event,
               queue_error))
           {
            error_message="Unable to queue Order Block lifecycle event: "+queue_error;
            return(false);
           }

         const bool published=true;

         if(event.event_type ==
               FTS_ORDER_BLOCK_EVENT_CONFIRMED ||
            event.event_type ==
               FTS_ORDER_BLOCK_EVENT_ACTIVATED)
           {
            m_statistics.published_confirmation_events++;
           }
         else if(event.event_type ==
                    FTS_ORDER_BLOCK_EVENT_TOUCHED ||
                 event.event_type ==
                    FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION ||
                 event.event_type ==
                    FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION)
           {
            m_statistics.published_mitigation_events++;
           }
         else if(event.event_type ==
                    FTS_ORDER_BLOCK_EVENT_INVALIDATED ||
                 event.event_type ==
                    FTS_ORDER_BLOCK_EVENT_EXPIRED ||
                 event.event_type ==
                    FTS_ORDER_BLOCK_EVENT_ARCHIVED)
           {
            m_statistics.published_invalidation_events++;
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Recalculate persistent lifecycle statistics.                    |
   //+------------------------------------------------------------------+
   void RebuildLifecycleStatistics()
     {
      m_statistics.active_blocks =
         0;

      m_statistics.untouched_blocks =
         0;

      m_statistics.partially_mitigated_blocks =
         0;

      m_statistics.fully_mitigated_blocks =
         0;

      m_statistics.invalidated_blocks =
         0;

      m_statistics.archived_blocks =
         0;

      m_statistics.expired_blocks =
         0;

      const int block_count =
         ArraySize(
            m_persistent_blocks);

      for(int i = 0;
          i < block_count;
          i++)
        {
         SFTSOrderBlock block =
            m_persistent_blocks[i];

         if(block.IsTargetable())
            m_statistics.active_blocks++;

         if(block.untouched &&
            block.IsTargetable())
            m_statistics.untouched_blocks++;

         if(block.state ==
            FTS_ORDER_BLOCK_PARTIALLY_MITIGATED)
            m_statistics.partially_mitigated_blocks++;

         if(block.fully_mitigated)
            m_statistics.fully_mitigated_blocks++;

         if(block.invalidated)
            m_statistics.invalidated_blocks++;

         if(block.archived)
            m_statistics.archived_blocks++;

         if(block.expired)
            m_statistics.expired_blocks++;
        }
     }

   //+------------------------------------------------------------------+
   //| Update public Order Block Engine snapshot.                      |
   //+------------------------------------------------------------------+
   void UpdateSnapshot()
     {
      m_snapshot.symbol =
         m_symbol;

      m_snapshot.timeframe =
         m_timeframe;

      m_snapshot.state =
         m_state;

      m_snapshot.total_block_count =
         ArraySize(
            m_persistent_blocks);

      m_snapshot.active_block_count =
         0;

      m_snapshot.bullish_block_count =
         0;

      m_snapshot.bearish_block_count =
         0;

      m_snapshot.internal_block_count =
         0;

      m_snapshot.external_block_count =
         0;

      m_snapshot.untouched_block_count =
         0;

      m_snapshot.partially_mitigated_count =
         0;

      m_snapshot.fully_mitigated_count =
         0;

      m_snapshot.invalidated_block_count =
         0;

      m_snapshot.archived_block_count =
         0;

      m_snapshot.expired_block_count =
         0;

      m_snapshot.event_count =
         ArraySize(
            m_persistent_events);

      m_snapshot.strongest_bullish_score =
         0.0;

      m_snapshot.strongest_bearish_score =
         0.0;

      m_snapshot.nearest_bullish_level =
         0.0;

      m_snapshot.nearest_bearish_level =
         0.0;

      m_snapshot.has_active_bullish_block =
         false;

      m_snapshot.has_active_bearish_block =
         false;

      double market_price =
         0.0;

      string market_error =
         "";

      const bool market_price_available =
         ResolveMarketPrice(
            market_price,
            market_error);

      double nearest_bullish_distance =
         0.0;

      double nearest_bearish_distance =
         0.0;

      datetime latest_block_time =
         0;

      const int block_count =
         ArraySize(
            m_persistent_blocks);

      for(int i = 0;
          i < block_count;
          i++)
        {
         SFTSOrderBlock block =
            m_persistent_blocks[i];

         if(block.direction ==
            FTS_ORDER_BLOCK_BULLISH)
            m_snapshot.bullish_block_count++;
         else
            m_snapshot.bearish_block_count++;

         if(block.scope ==
            FTS_ORDER_BLOCK_INTERNAL)
            m_snapshot.internal_block_count++;
         else
            m_snapshot.external_block_count++;

         if(block.untouched &&
            block.IsTargetable())
            m_snapshot.untouched_block_count++;

         if(block.state ==
            FTS_ORDER_BLOCK_PARTIALLY_MITIGATED)
            m_snapshot.partially_mitigated_count++;

         if(block.fully_mitigated)
            m_snapshot.fully_mitigated_count++;

         if(block.invalidated)
            m_snapshot.invalidated_block_count++;

         if(block.archived)
            m_snapshot.archived_block_count++;

         if(block.expired)
            m_snapshot.expired_block_count++;

         if(block.confirmation_time >
            latest_block_time)
            latest_block_time =
               block.confirmation_time;

         if(!block.IsTargetable())
            continue;

         m_snapshot.active_block_count++;

         if(block.direction ==
            FTS_ORDER_BLOCK_BULLISH)
           {
            m_snapshot.has_active_bullish_block =
               true;

            if(block.score >
               m_snapshot.strongest_bullish_score)
               m_snapshot.strongest_bullish_score =
                  block.score;

            if(market_price_available)
              {
               const double distance =
                  MathAbs(
                     block.midpoint-
                     market_price);

               if(m_snapshot.nearest_bullish_level <= 0.0 ||
                  distance <
                     nearest_bullish_distance)
                 {
                  nearest_bullish_distance =
                     distance;

                  m_snapshot.nearest_bullish_level =
                     block.midpoint;
                 }
              }
           }
         else
           {
            m_snapshot.has_active_bearish_block =
               true;

            if(block.score >
               m_snapshot.strongest_bearish_score)
               m_snapshot.strongest_bearish_score =
                  block.score;

            if(market_price_available)
              {
               const double distance =
                  MathAbs(
                     block.midpoint-
                     market_price);

               if(m_snapshot.nearest_bearish_level <= 0.0 ||
                  distance <
                     nearest_bearish_distance)
                 {
                  nearest_bearish_distance =
                     distance;

                  m_snapshot.nearest_bearish_level =
                     block.midpoint;
                 }
              }
           }
        }

      datetime latest_event_time =
         0;

      const int event_count =
         ArraySize(
            m_persistent_events);

      if(event_count > 0)
         latest_event_time =
            m_persistent_events[
               event_count-1].event_time;

      m_snapshot.initialization_time =
         m_initialization_time;

      m_snapshot.last_refresh_time =
         m_last_refresh_time;

      m_snapshot.last_success_time =
         m_last_success_time;

      m_snapshot.last_failure_time =
         m_last_failure_time;

      m_snapshot.latest_block_time =
         latest_block_time;

      m_snapshot.latest_event_time =
         latest_event_time;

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
         m_candidate_detector.IsInitialized() &&
         m_confirmation_engine.IsInitialized() &&
         m_lifecycle_engine.IsInitialized() &&
         m_scoring_engine.IsInitialized() &&
         m_timeframe_engine != NULL &&
         m_structure_engine != NULL &&
         m_liquidity_engine != NULL &&
         m_atr_handle !=
            INVALID_HANDLE;

      m_snapshot.operational =
         m_snapshot.valid &&
         m_running &&
         m_snapshot.active_block_count > 0;

      m_snapshot.last_error =
         m_last_error;
     }

   //+------------------------------------------------------------------+
   //| Merge newly scored blocks with existing persistent blocks.      |
   //+------------------------------------------------------------------+
   bool BuildLifecycleInput(
      SFTSOrderBlockScoringResult &new_scoring_result,
      SFTSOrderBlock              &combined_blocks[],
      int                         &combined_count,
      string                      &error_message)
     {
      ArrayFree(
         combined_blocks);

      combined_count =
         0;

      error_message =
         "";

      const int persistent_count =
         ArraySize(
            m_persistent_blocks);

      const int new_count =
         new_scoring_result.evaluated_block_count;

      const int required_capacity =
         persistent_count+
         new_count;

      if(required_capacity <= 0)
        {
         error_message =
            "No Order Blocks are available for lifecycle processing.";

         return(false);
        }

      if(required_capacity >
         FTS_MAX_ORDER_BLOCKS)
        {
         error_message =
            "Combined Order Block lifecycle input exceeds capacity.";

         return(false);
        }

      if(ArrayResize(
            combined_blocks,
            required_capacity) !=
         required_capacity)
        {
         error_message =
            "Unable to allocate combined Order Block lifecycle input.";

         return(false);
        }

      for(int i = 0;
          i < persistent_count;
          i++)
        {
         combined_blocks[
            combined_count] =
            m_persistent_blocks[i];

         combined_count++;
        }

      for(int i = 0;
          i < new_count;
          i++)
        {
         SFTSOrderBlock candidate =
            new_scoring_result.scored_blocks[i].block;

         bool duplicate =
            false;

         for(int existing = 0;
             existing < combined_count;
             existing++)
           {
            // REM-002 fix: same scope-awareness gate as
            // ContainsDuplicateCandidate()/FindPersistentBlockIndex() --
            // this merge step shares the identical scope-blind dedup-key
            // design (discovered during Phase 11, formally fixed here as
            // part of REM-002 remediation) and would otherwise silently
            // re-conflate two differently-scoped candidates that already
            // survived detection as distinct entities.
            // VIS-UP-001: two blocks sharing break_time + direction + scope are the same Order Block
            // when their zone geometry is effectively identical, even if the origin scan anchored them
            // to different origin candles (confirmed: persistent id 9 origin 16:30 vs new id 6 origin
            // 16:40, same 17:00 break, bit-identical proximal/distal/midpoint). The origin-equality
            // key below missed that cross-cycle case, so the later candidate persisted as a duplicate.
            // The scope gate (REM-002) is preserved: differently-scoped blocks are never conflated.
            const double merge_tolerance =
               MathMax(
                  SymbolInfoDouble(m_symbol,SYMBOL_POINT),
                  0.0000001);

            const bool same_break_direction_scope =
               combined_blocks[existing].structure_reference.break_time ==
                  candidate.structure_reference.break_time &&
               combined_blocks[existing].direction ==
                  candidate.direction &&
               combined_blocks[existing].scope ==
                  candidate.scope;

            const bool same_origin_candle =
               combined_blocks[existing].origin.candle_time ==
                  candidate.origin.candle_time;

            const bool same_zone_geometry =
               MathAbs(combined_blocks[existing].midpoint-
                       candidate.midpoint) <= merge_tolerance &&
               MathAbs(combined_blocks[existing].proximal_level-
                       candidate.proximal_level) <= merge_tolerance &&
               MathAbs(combined_blocks[existing].distal_level-
                       candidate.distal_level) <= merge_tolerance;

            if(same_break_direction_scope &&
               (same_origin_candle || same_zone_geometry))
              {
               duplicate =
                  true;

               break;
              }
           }

         if(duplicate)
           {
            m_statistics.duplicate_block_rejections++;

            continue;
           }

         combined_blocks[
            combined_count] =
            candidate;

         combined_count++;
        }

      if(ArrayResize(
            combined_blocks,
            combined_count) !=
         combined_count)
        {
         error_message =
            "Unable to finalize combined Order Block lifecycle input.";

         return(false);
        }

      // Discovery Item D12 (docs/institutional-roadmap/D12-pipeline-invariant-audit.md, proven root
      // cause): m_persistent_blocks[] and the newly-scored candidates above are each individually
      // ordered, but simple concatenation of two independently-ordered lists does not produce a
      // combined chronologically sorted list -- ValidateInputs() (this file) enforces exactly that
      // ordering immediately after this function returns, and a new candidate's activation_time can
      // legitimately predate an already-tracked persistent block's. Insertion sort is used
      // deliberately, not ArraySort/quicksort: both input runs are already individually sorted, so
      // the combined array is "almost sorted" (few out-of-order elements near the persistent/new
      // boundary), which is insertion sort's best case -- O(n) in practice here, not O(n^2).
      for(int i = 1; i < combined_count; i++)
        {
         SFTSOrderBlock key = combined_blocks[i];
         int j = i - 1;

         while(j >= 0 &&
               combined_blocks[j].activation_time > key.activation_time)
           {
            combined_blocks[j + 1] = combined_blocks[j];
            j--;
           }

         combined_blocks[j + 1] = key;
        }

      return(
         combined_count > 0);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOrderBlockEngine()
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

      m_liquidity_engine =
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
         FTS_ORDER_BLOCK_ENGINE_UNCONFIGURED;

      m_refresh_cycle =
         0;

      m_next_persistent_block_id =
         1;

      m_next_persistent_event_id =
         1;

      m_bound_analysis_cycle_id=0;
      m_bound_snapshot_generation=0;
      m_bound_closed_bar_time=0;
      m_bound_structure_event_id=0;
      m_bound_structure_fingerprint="";
      m_bound_liquidity_event_id=0;
      m_bound_liquidity_fingerprint="";
      m_next_lifecycle_event_id=1;
      ArrayResize(m_pending_order_block_events,0);
      ArrayResize(m_committed_order_block_events,0);
      m_committed_order_block_snapshot.Reset();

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

      m_atr_period =
         14;

      m_atr_handle =
         INVALID_HANDLE;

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
         m_persistent_blocks);

      ArrayFree(
         m_persistent_events);
     }

   //+------------------------------------------------------------------+
   //| Return module name.                                             |
   //+------------------------------------------------------------------+
   virtual string Name()
     {
      return(
         "OrderBlockEngine");
     }

   //+------------------------------------------------------------------+
   //| Configure module and dependencies.                              |
   //+------------------------------------------------------------------+
   bool Configure(
      const string                     symbol,
      const ENUM_TIMEFRAMES            timeframe,
      SFTSOrderBlockEngineConfig      &configuration,
      CFTSRuntimeContext              *runtime_context,
      CFTSMarketDataEngine            *market_data_engine,
      CFTSIndicatorEngine             *indicator_engine,
      CFTSTimeframeEngine             *timeframe_engine,
      CFTSMarketStructureEngine       *structure_engine,
      CFTSLiquidityEngine             *liquidity_engine,
      CFTSLogger                      *logger,
      CFTSErrorHandler                *error_handler,
      CFTSPerformanceMonitor          *performance_monitor,
      CFTSEventBus                    *event_bus,
      string                          &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Order Block Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Order Block Engine symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Order Block Engine timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(runtime_context == NULL ||
         market_data_engine == NULL ||
         indicator_engine == NULL ||
         timeframe_engine == NULL ||
         structure_engine == NULL ||
         liquidity_engine == NULL)
        {
         error_message =
            "Order Block Engine core dependencies cannot be null.";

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

      m_liquidity_engine =
         liquidity_engine;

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
         FTS_ORDER_BLOCK_ENGINE_CONFIGURED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Set ATR period before initialization.                           |
   //+------------------------------------------------------------------+
   bool SetATRPeriod(
      const int period,
      string   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "ATR period cannot be changed after initialization.";

         return(false);
        }

      if(period < 2 ||
         period > 500)
        {
         error_message =
            "ATR period must be between 2 and 500.";

         return(false);
        }

      m_atr_period =
         period;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize all Order Block Engine components.                   |
   //+------------------------------------------------------------------+
   virtual bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Order Block Engine is already initialized.";

         return(false);
        }

      if(!m_configured)
        {
         error_message =
            "Order Block Engine has not been configured.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_state =
         FTS_ORDER_BLOCK_ENGINE_INITIALIZING;

      m_statistics.Reset();

      ArrayFree(
         m_persistent_blocks);

      ArrayFree(
         m_persistent_events);

      if(!m_candidate_detector.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         return(
            RecordFailure(
               "Initialize.CandidateDetector",
               error_message));
        }

      if(!m_confirmation_engine.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_candidate_detector.Shutdown();

         return(
            RecordFailure(
               "Initialize.ConfirmationEngine",
               error_message));
        }

      if(!m_lifecycle_engine.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_confirmation_engine.Shutdown();
         m_candidate_detector.Shutdown();

         return(
            RecordFailure(
               "Initialize.LifecycleEngine",
               error_message));
        }

      if(!m_scoring_engine.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_lifecycle_engine.Shutdown();
         m_confirmation_engine.Shutdown();
         m_candidate_detector.Shutdown();

         return(
            RecordFailure(
               "Initialize.ScoringEngine",
               error_message));
        }

      if(!InitializeATR(
            error_message))
        {
         m_scoring_engine.Shutdown();
         m_lifecycle_engine.Shutdown();
         m_confirmation_engine.Shutdown();
         m_candidate_detector.Shutdown();

         return(
            RecordFailure(
               "Initialize.ATR",
               error_message));
        }

      m_refresh_cycle =
         0;

      m_next_persistent_block_id =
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
         FTS_ORDER_BLOCK_ENGINE_INITIALIZED;

      if(m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "OrderBlockEngine.Refresh",
            "OrderBlockEngine",
            500000);

         m_performance_monitor.RegisterMetric(
            "OrderBlockEngine.CandidateDetection",
            "OrderBlockEngine",
            150000);

         m_performance_monitor.RegisterMetric(
            "OrderBlockEngine.Confirmation",
            "OrderBlockEngine",
            150000);

         m_performance_monitor.RegisterMetric(
            "OrderBlockEngine.Lifecycle",
            "OrderBlockEngine",
            250000);

         m_performance_monitor.RegisterMetric(
            "OrderBlockEngine.Scoring",
            "OrderBlockEngine",
            100000);
        }

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "OrderBlockEngine",
            StringFormat(
               "Initialized symbol=%s timeframe=%s history=%d "
               "origin_search=%d ATR=%d confirmation=%s minimum_score=%.2f "
               "mitigation_mode=%s partial=%.2f full=%.2f invalidation_mode=%s "
               "expiry_bars=%d preserve_mitigated=%s archive_invalidated=%s",
               m_symbol,
               EnumToString(
                  m_timeframe),
               m_config.history_bars,
               m_config.origin_search_bars,
               m_atr_period,
               FTSOrderBlockConfirmationModeToString(
                  m_config.confirmation_mode),
               m_config.minimum_accepted_score,
               EnumToString(
                  m_config.mitigation_mode),
               m_config.partial_mitigation_percent,
               m_config.full_mitigation_percent,
               EnumToString(
                  m_config.invalidation_mode),
               m_config.order_block_expiry_bars,
               m_config.preserve_mitigated_blocks ? "true" : "false",
               m_config.archive_invalidated_blocks ? "true" : "false"));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start Order Block Engine.                                       |
   //+------------------------------------------------------------------+
   virtual bool Start(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Order Block Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Order Block Engine is already running.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_running =
         true;

      m_state =
         FTS_ORDER_BLOCK_ENGINE_RUNNING;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop while preserving persistent state.                         |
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
         FTS_ORDER_BLOCK_ENGINE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Execute complete Order Block refresh.                           |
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
            "Order Block Engine must be initialized and running.";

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
         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.Timeframe",
               error_message));
        }

      // Order Block analysis uses only completed candles beginning at
      // shift 1. A cache containing N bars exposes indices 0..N-1, so
      // the maximum safe request from shift 1 is N-1 bars.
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
         FTS_MIN_ORDER_BLOCK_HISTORY_BARS)
        {
         error_message =
            StringFormat(
               "Configured Timeframe cache is insufficient for Order Block "
               "analysis: cache=%d closed_capacity=%d required=%d.",
               configured_cache_bars,
               maximum_closed_bars_from_cache,
               FTS_MIN_ORDER_BLOCK_HISTORY_BARS);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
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
               FTS_MIN_ORDER_BLOCK_HISTORY_BARS,
               m_config.history_bars),
            MathMin(
               FTS_MAX_ORDER_BLOCK_HISTORY_BARS,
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
            bars);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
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
            bars);

         error_message =
            "Order Block Engine received no closed timeframe bars.";

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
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

      if(!m_structure_engine.CopyBreaks(
            structure_breaks,
            structure_break_count,
            error_message))
        {
         ArrayFree(
            bars);

         ArrayFree(
            structure_breaks);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CopyStructureBreaks",
               error_message));
        }

      // Discovery Item D12 (docs/institutional-roadmap/D12-pipeline-invariant-audit.md): the
      // chronological-order check applied to structure_breaks[] later in this pass (ValidateInputs(),
      // ~line 4464) requires strict non-decreasing break_time, but CopyBreaks() offers no ordering
      // guarantee of its own. This is OrderBlockEngine's own independent copy of Market Structure's
      // break history -- separate from Liquidity's own copy, which already has this identical fix.
      // Sorting defensively at the point of consumption is correct regardless of whether the upstream
      // Market Structure list is itself ever out of order. Insertion sort: structure_break_count is
      // bounded and the source is expected to already be close to sorted.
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

      if(structure_break_count <= 0)
        {
         ArrayFree(
            bars);

         ArrayFree(
            structure_breaks);

         m_last_refresh_time =
            SafeCurrentTime();

         m_last_success_time =
            m_last_refresh_time;

         m_last_error =
            "";

         m_statistics.successful_scans++;

         m_statistics.last_scan_time =
            m_last_refresh_time;

         m_statistics.last_success_time =
            m_last_refresh_time;

         m_state =
            FTS_ORDER_BLOCK_ENGINE_RUNNING;

         UpdateSnapshot();

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            true);

         return(true);
        }

      double atr_values[];

      int atr_count =
         0;

      if(!BuildATRValues(
            bars,
            copied_bars,
            atr_values,
            atr_count,
            error_message))
        {
         ArrayFree(
            bars);

         ArrayFree(
            structure_breaks);

         ArrayFree(
            atr_values);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.ATR",
               error_message));
        }

      SFTSOrderBlockStatistics temporary_statistics;
      temporary_statistics.Reset();

      SFTSOrderBlockCandidateDetectionResult candidate_result;
      candidate_result.Reset();

      const ulong candidate_started =
         GetMicrosecondCount();

      bool candidates_detected =
         false;

      if(m_config.require_atr_confirmation)
        {
         candidates_detected =
            m_candidate_detector.Detect(
               bars,
               copied_bars,
               structure_breaks,
               structure_break_count,
               atr_values,
               atr_count,
               temporary_statistics,
               candidate_result,
               error_message);
        }
      else
        {
         candidates_detected =
            m_candidate_detector.Detect(
               bars,
               copied_bars,
               structure_breaks,
               structure_break_count,
               temporary_statistics,
               candidate_result,
               error_message);
        }

      RecordPerformance(
         "OrderBlockEngine.CandidateDetection",
         candidate_started,
         candidates_detected);

      ArrayFree(
         structure_breaks);

      ArrayFree(
         atr_values);

      if(!candidates_detected)
        {
         ArrayFree(
            bars);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CandidateDetection",
               error_message));
        }

      if(candidate_result.detected_candidate_count <= 0)
        {
         ArrayFree(
            bars);

         m_last_refresh_time =
            SafeCurrentTime();

         m_last_success_time =
            m_last_refresh_time;

         m_last_error =
            "";

         m_statistics.successful_scans++;

         m_statistics.last_scan_time =
            m_last_refresh_time;

         m_statistics.last_success_time =
            m_last_refresh_time;

         m_state =
            FTS_ORDER_BLOCK_ENGINE_RUNNING;

         UpdateSnapshot();

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            true);

         return(true);
        }

      SFTSLiquiditySweep liquidity_events[];

      int liquidity_event_count =
         0;

      if(!CopyLiquidityEventsForConfirmation(
            liquidity_events,
            liquidity_event_count,
            error_message))
        {
         ArrayFree(
            bars);

         ArrayFree(
            liquidity_events);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CopyLiquidityEvents",
               error_message));
        }

      SFTSCommittedLiquidityEvent committed_liquidity_events[];

      int committed_liquidity_event_count =
         0;

      if(!CopyCommittedLiquidityEventsForConfirmation(
            liquidity_event_count,
            committed_liquidity_events,
            committed_liquidity_event_count,
            error_message))
        {
         ArrayFree(
            bars);

         ArrayFree(
            liquidity_events);

         ArrayFree(
            committed_liquidity_events);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CopyCommittedLiquidityEvents",
               error_message));
        }

      SFTSOrderBlockConfirmationResult confirmation_result;
      confirmation_result.Reset();

      const ulong confirmation_started =
         GetMicrosecondCount();

      const bool confirmed =
         m_confirmation_engine.Confirm(
            candidate_result,
            liquidity_events,
            liquidity_event_count,
            committed_liquidity_events,
            committed_liquidity_event_count,
            temporary_statistics,
            confirmation_result,
            error_message);

      RecordPerformance(
         "OrderBlockEngine.Confirmation",
         confirmation_started,
         confirmed);

      ArrayFree(
         liquidity_events);

      ArrayFree(
         committed_liquidity_events);

      if(!confirmed)
        {
         ArrayFree(
            bars);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.Confirmation",
               error_message));
        }

      if(confirmation_result.accepted_candidate_count <= 0)
        {
         ArrayFree(
            bars);

         m_last_refresh_time =
            SafeCurrentTime();

         m_last_success_time =
            m_last_refresh_time;

         m_last_error =
            "";

         m_statistics.successful_scans++;

         m_statistics.last_scan_time =
            m_last_refresh_time;

         m_statistics.last_success_time =
            m_last_refresh_time;

         m_state =
            FTS_ORDER_BLOCK_ENGINE_RUNNING;

         UpdateSnapshot();

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            true);

         return(true);
        }

      SFTSOrderBlock original_confirmed_blocks[];

      const int new_block_count =
         confirmation_result.accepted_candidate_count;

      if(ArrayResize(
            original_confirmed_blocks,
            new_block_count) !=
         new_block_count)
        {
         ArrayFree(
            bars);

         error_message =
            "Unable to allocate temporary confirmed Order Block ID map.";

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.AllocateBlockIdMap",
               error_message));
        }

      for(int i = 0;
          i < new_block_count;
          i++)
        {
         original_confirmed_blocks[i] =
            confirmation_result.confirmed_blocks[i];
        }

      if(!AssignPersistentBlockIds(
            confirmation_result.confirmed_blocks,
            new_block_count,
            error_message))
        {
         ArrayFree(
            bars);

         ArrayFree(
            original_confirmed_blocks);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.AssignPersistentIds",
               error_message));
        }

      for(int i = 0;
          i <
             confirmation_result.total_event_count;
          i++)
        {
         RemapEventBlockId(
            confirmation_result.events[i],
            original_confirmed_blocks,
            confirmation_result.confirmed_blocks,
            new_block_count);
        }

      ArrayFree(
         original_confirmed_blocks);

      double market_price =
         0.0;

      if(!ResolveMarketPrice(
            market_price,
            error_message))
        {
         ArrayFree(
            bars);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.MarketPrice",
               error_message));
        }

      const ENUM_FTS_MARKET_TREND market_trend =
         m_structure_engine.Trend();

      SFTSOrderBlockScoringResult initial_scoring_result;
      initial_scoring_result.Reset();

      const bool initially_scored =
         m_scoring_engine.Score(
            confirmation_result.confirmed_blocks,
            confirmation_result.accepted_candidate_count,
            market_price,
            market_trend,
            temporary_statistics,
            initial_scoring_result,
            error_message);

      if(!initially_scored)
        {
         ArrayFree(
            bars);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.InitialScoring",
               error_message));
        }

      SFTSOrderBlock combined_blocks[];

      int combined_block_count =
         0;

      if(!BuildLifecycleInput(
            initial_scoring_result,
            combined_blocks,
            combined_block_count,
            error_message))
        {
         ArrayFree(
            bars);

         ArrayFree(
            combined_blocks);

         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.BuildLifecycleInput",
               error_message));
        }

      SFTSOrderBlockLifecycleResult lifecycle_result;
      lifecycle_result.Reset();

      const ulong lifecycle_started =
         GetMicrosecondCount();

      const bool lifecycle_processed =
         m_lifecycle_engine.Process(
            combined_blocks,
            combined_block_count,
            bars,
            copied_bars,
            temporary_statistics,
            lifecycle_result,
            error_message);

      RecordPerformance(
         "OrderBlockEngine.Lifecycle",
         lifecycle_started,
         lifecycle_processed);

      if(lifecycle_processed)
         LogStructuralAudit(
            confirmation_result,
            lifecycle_result);

      ArrayFree(
         combined_blocks);

      ArrayFree(
         bars);

      if(!lifecycle_processed)
        {
         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.Lifecycle",
               error_message));
        }

      SFTSOrderBlockScoringResult final_scoring_result;
      final_scoring_result.Reset();

      const ulong scoring_started =
         GetMicrosecondCount();

      const bool final_scored =
         m_scoring_engine.Score(
            lifecycle_result,
            market_price,
            market_trend,
            temporary_statistics,
            final_scoring_result,
            error_message);

      RecordPerformance(
         "OrderBlockEngine.Scoring",
         scoring_started,
         final_scored);

      if(!final_scored)
        {
         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.FinalScoring",
               error_message));
        }

      LogQualityScoring(
         final_scoring_result);

      if(!CommitBlocks(
            final_scoring_result,
            error_message))
        {
         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CommitBlocks",
               error_message));
        }

      if(!CommitEvents(
            confirmation_result.events,
            confirmation_result.total_event_count,
            error_message))
        {
         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CommitConfirmationEvents",
               error_message));
        }

      if(!CommitEvents(
            lifecycle_result.events,
            lifecycle_result.total_event_count,
            error_message))
        {
         m_statistics.failed_scans++;

         RecordPerformance(
            "OrderBlockEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CommitLifecycleEvents",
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
         FTS_ORDER_BLOCK_ENGINE_RUNNING;

      UpdateSnapshot();

      RecordPerformance(
         "OrderBlockEngine.Refresh",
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
            "Order Block Engine is not initialized.";

         return(false);
        }

      ArrayFree(
         m_persistent_blocks);

      ArrayFree(
         m_persistent_events);

      m_statistics.Reset();

      m_statistics.initialization_time =
         m_initialization_time;

      m_refresh_cycle =
         0;

      m_next_persistent_block_id =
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
         FTS_ORDER_BLOCK_ENGINE_RUNNING :
         FTS_ORDER_BLOCK_ENGINE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down Order Block Engine.                                   |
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

      ReleaseATR();

      m_scoring_engine.Shutdown();
      m_lifecycle_engine.Shutdown();
      m_confirmation_engine.Shutdown();
      m_candidate_detector.Shutdown();

      ArrayFree(
         m_persistent_blocks);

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

      m_liquidity_engine =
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

      m_next_persistent_block_id =
         1;

      m_next_persistent_event_id =
         1;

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

      m_state =
         FTS_ORDER_BLOCK_ENGINE_SHUTDOWN;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve one persistent Order Block.                            |
   //+------------------------------------------------------------------+
   bool GetBlock(
      const int       index,
      SFTSOrderBlock &block,
      string         &error_message)
     {
      block.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Order Block Engine is not initialized.";

         return(false);
        }

      const int block_count =
         ArraySize(
            m_persistent_blocks);

      if(index < 0 ||
         index >= block_count)
        {
         error_message =
            StringFormat(
               "Order Block index %d is unavailable. Count=%d.",
               index,
               block_count);

         return(false);
        }

      block =
         m_persistent_blocks[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve one persistent lifecycle event.                        |
   //+------------------------------------------------------------------+
   bool GetEvent(
      const int            index,
      SFTSOrderBlockEvent &event,
      string              &error_message)
     {
      event.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Order Block Engine is not initialized.";

         return(false);
        }

      const int event_count =
         ArraySize(
            m_persistent_events);

      if(index < 0 ||
         index >= event_count)
        {
         error_message =
            StringFormat(
               "Order Block event index %d is unavailable. Count=%d.",
               index,
               event_count);

         return(false);
        }

      event =
         m_persistent_events[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest persistent lifecycle event.                       |
   //+------------------------------------------------------------------+
   bool GetLatestEvent(
      SFTSOrderBlockEvent &event,
      string              &error_message)
     {
      event.Reset();

      error_message =
         "";

      const int event_count =
         ArraySize(
            m_persistent_events);

      if(event_count <= 0)
        {
         error_message =
            "No persistent Order Block event is available.";

         return(false);
        }

      event =
         m_persistent_events[
            event_count-1];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return strongest accepted block by direction.                   |
   //+------------------------------------------------------------------+
   bool GetStrongestBlock(
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      SFTSOrderBlock                      &block,
      string                              &error_message)
     {
      block.Reset();

      error_message =
         "";

      if(direction !=
            FTS_ORDER_BLOCK_BULLISH &&
         direction !=
            FTS_ORDER_BLOCK_BEARISH)
        {
         error_message =
            "Strongest Order Block query direction is invalid.";

         return(false);
        }

      int best_index =
         -1;

      double best_score =
         -1.0;

      const int block_count =
         ArraySize(
            m_persistent_blocks);

      for(int i = 0;
          i < block_count;
          i++)
        {
         if(m_persistent_blocks[i].direction !=
            direction)
            continue;

         if(!m_persistent_blocks[i].IsTargetable())
            continue;

         if(m_persistent_blocks[i].score <
            m_config.minimum_accepted_score)
            continue;

         if(m_persistent_blocks[i].score >
            best_score)
           {
            best_score =
               m_persistent_blocks[i].score;

            best_index =
               i;
           }
        }

      if(best_index < 0)
        {
         error_message =
            StringFormat(
               "No accepted targetable %s Order Block is available.",
               FTSOrderBlockDirectionToString(
                  direction));

         return(false);
        }

      block =
         m_persistent_blocks[
            best_index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return nearest accepted block by direction.                     |
   //+------------------------------------------------------------------+
   bool GetNearestBlock(
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      const double                         market_price,
      SFTSOrderBlock                      &block,
      string                              &error_message)
     {
      block.Reset();

      error_message =
         "";

      if(direction !=
            FTS_ORDER_BLOCK_BULLISH &&
         direction !=
            FTS_ORDER_BLOCK_BEARISH)
        {
         error_message =
            "Nearest Order Block query direction is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0)
        {
         error_message =
            "Nearest Order Block query market price is invalid.";

         return(false);
        }

      int best_index =
         -1;

      double best_distance =
         0.0;

      const int block_count =
         ArraySize(
            m_persistent_blocks);

      for(int i = 0;
          i < block_count;
          i++)
        {
         if(m_persistent_blocks[i].direction !=
            direction)
            continue;

         if(!m_persistent_blocks[i].IsTargetable())
            continue;

         if(m_persistent_blocks[i].score <
            m_config.minimum_accepted_score)
            continue;

         const double distance =
            MathAbs(
               m_persistent_blocks[i].midpoint-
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
               "No accepted targetable %s Order Block is available.",
               FTSOrderBlockDirectionToString(
                  direction));

         return(false);
        }

      block =
         m_persistent_blocks[
            best_index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent Order Block collection.                |
   //+------------------------------------------------------------------+
   bool CopyBlocks(
      SFTSOrderBlock &destination[],
      int            &copied_count,
      string         &error_message)
     {
      ArrayFree(
         destination);

      copied_count =
         0;

      error_message =
         "";

      const int block_count =
         ArraySize(
            m_persistent_blocks);

      if(block_count <= 0)
        {
         error_message =
            "No persistent Order Blocks are available.";

         return(false);
        }

      if(ArrayResize(
            destination,
            block_count) !=
         block_count)
        {
         error_message =
            "Unable to allocate Order Block destination array.";

         return(false);
        }

      for(int i = 0;
          i < block_count;
          i++)
        {
         destination[i] =
            m_persistent_blocks[i];
        }

      copied_count =
         block_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent Order Block event collection.          |
   //+------------------------------------------------------------------+
   bool CopyEvents(
      SFTSOrderBlockEvent &destination[],
      int                 &copied_count,
      string              &error_message)
     {
      ArrayFree(
         destination);

      copied_count =
         0;

      error_message =
         "";

      const int event_count =
         ArraySize(
            m_persistent_events);

      if(event_count <= 0)
        {
         error_message =
            "No persistent Order Block events are available.";

         return(false);
        }

      if(ArrayResize(
            destination,
            event_count) !=
         event_count)
        {
         error_message =
            "Unable to allocate Order Block event destination array.";

         return(false);
        }

      for(int i = 0;
          i < event_count;
          i++)
        {
         destination[i] =
            m_persistent_events[i];
        }

      copied_count =
         event_count;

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
            "Order Block Engine is not initialized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_snapshot.valid)
        {
         health_message =
            "Order Block Engine internal state is invalid.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_state ==
         FTS_ORDER_BLOCK_ENGINE_FAILED)
        {
         health_message =
            StringFormat(
               "Order Block Engine failed: %s",
               m_last_error);

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_running)
        {
         health_message =
            "Order Block Engine is stopped.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(m_snapshot.active_block_count <= 0)
        {
         health_message =
            "Order Block Engine has no active accepted blocks.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      health_message =
         "Order Block Engine is healthy.";

      return(
         FTS_MODULE_HEALTH_HEALTHY);
     }

   //+------------------------------------------------------------------+
   //| Return public snapshot.                                         |
   //+------------------------------------------------------------------+
   SFTSOrderBlockEngineSnapshot Snapshot()
     {
      UpdateSnapshot();

      return(m_snapshot);
     }

   //+------------------------------------------------------------------+
   //| Return cumulative statistics.                                   |
   //+------------------------------------------------------------------+
   SFTSOrderBlockStatistics Statistics()
     {
      return(m_statistics);
     }

   //+------------------------------------------------------------------+
   //| Return current configuration.                                   |
   //+------------------------------------------------------------------+
   SFTSOrderBlockEngineConfig Configuration()
     {
      return(m_config);
     }

   //+------------------------------------------------------------------+
   //| Return persistent block count.                                  |
   //+------------------------------------------------------------------+
   int BlockCount()
     {
      return(
         ArraySize(
            m_persistent_blocks));
     }

   //+------------------------------------------------------------------+
   //| Return persistent lifecycle-event count.                        |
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
   ENUM_FTS_ORDER_BLOCK_ENGINE_STATE State()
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
   //| Return configured ATR period.                                   |
   //+------------------------------------------------------------------+
   int ATRPeriod()
     {
      return(m_atr_period);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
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
   //| Return concise engine status.                                   |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      UpdateSnapshot();

      return(
         StringFormat(
            "state=%s symbol=%s timeframe=%s blocks=%d active=%d "
            "bullish=%d bearish=%d internal=%d external=%d untouched=%d "
            "partial=%d full=%d invalidated=%d archived=%d expired=%d "
            "events=%d strongest_bullish=%.2f strongest_bearish=%.2f "
            "nearest_bullish=%.10f nearest_bearish=%.10f "
            "refresh_cycle=%I64u atr_period=%d initialized=%s "
            "running=%s operational=%s valid=%s last_error=%s",
            FTSOrderBlockEngineStateToString(
               m_state),
            m_symbol,
            EnumToString(
               m_timeframe),
            m_snapshot.total_block_count,
            m_snapshot.active_block_count,
            m_snapshot.bullish_block_count,
            m_snapshot.bearish_block_count,
            m_snapshot.internal_block_count,
            m_snapshot.external_block_count,
            m_snapshot.untouched_block_count,
            m_snapshot.partially_mitigated_count,
            m_snapshot.fully_mitigated_count,
            m_snapshot.invalidated_block_count,
            m_snapshot.archived_block_count,
            m_snapshot.expired_block_count,
            m_snapshot.event_count,
            m_snapshot.strongest_bullish_score,
            m_snapshot.strongest_bearish_score,
            m_snapshot.nearest_bullish_level,
            m_snapshot.nearest_bearish_level,
            m_refresh_cycle,
            m_atr_period,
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
      const ulong structure_event_id,
      const string structure_fingerprint,
      const ulong liquidity_event_id,
      const string liquidity_fingerprint,
      string &error_message)
     {
      error_message="";

      if(analysis_cycle_id==0 || snapshot_generation==0 ||
         closed_bar_time<=0 || structure_event_id==0 ||
         StringLen(structure_fingerprint)==0)
        {
         error_message="Order Block closed-bar provenance is invalid.";
         return(false);
        }

      if(ArraySize(m_pending_order_block_events)>0 &&
         (m_bound_analysis_cycle_id!=analysis_cycle_id ||
          m_bound_snapshot_generation!=snapshot_generation))
        {
         error_message="Uncommitted Order Block events exist for another cycle.";
         return(false);
        }

      m_bound_analysis_cycle_id=analysis_cycle_id;
      m_bound_snapshot_generation=snapshot_generation;
      m_bound_closed_bar_time=closed_bar_time;
      m_bound_structure_event_id=structure_event_id;
      m_bound_structure_fingerprint=structure_fingerprint;
      m_bound_liquidity_event_id=liquidity_event_id;
      m_bound_liquidity_fingerprint=liquidity_fingerprint;
      return(true);
     }

   int PendingOrderBlockEventCount() const
     {
      return(ArraySize(m_pending_order_block_events));
     }

   bool GetPendingOrderBlockSnapshot(
      SFTSCommittedOrderBlockSnapshot &snapshot,
      string &error_message) const
     {
      snapshot.Reset();
      error_message="";

      if(m_bound_analysis_cycle_id==0 ||
         m_bound_snapshot_generation==0 ||
         m_bound_closed_bar_time<=0)
        {
         error_message="Order Block Engine has no bound closed-bar cycle.";
         return(false);
        }

      snapshot.analysis_cycle_id=m_bound_analysis_cycle_id;
      snapshot.snapshot_generation=m_bound_snapshot_generation;
      snapshot.symbol=m_symbol;
      snapshot.timeframe=m_timeframe;
      snapshot.closed_bar_time=m_bound_closed_bar_time;

      for(int index=0;index<ArraySize(m_persistent_blocks);index++)
        {
         SFTSOrderBlock block=m_persistent_blocks[index];

         if(block.IsTargetable())
            snapshot.active_count++;

         if(block.direction==FTS_ORDER_BLOCK_BULLISH)
            snapshot.bullish_count++;
         else if(block.direction==FTS_ORDER_BLOCK_BEARISH)
            snapshot.bearish_count++;

         if(block.mitigated || block.fully_mitigated)
            snapshot.mitigated_count++;

         if(block.invalidated || block.expired)
            snapshot.invalidated_count++;

         if(block.IsTerminal())
            snapshot.consumed_count++;
        }

      snapshot.event_count=ArraySize(m_pending_order_block_events);

      for(int index=0;index<ArraySize(m_pending_order_block_events);index++)
        {
         snapshot.latest_event_id=
            m_pending_order_block_events[index].lifecycle_event_id;
         snapshot.latest_event_fingerprint=
            m_pending_order_block_events[index].fingerprint;
        }

      snapshot.committed=false;
      snapshot.immutable=true;
      snapshot.valid=true;
      snapshot.message="Order Block snapshot is pending closed-bar commit.";

      string validation_error="";
      if(!snapshot.Validate(validation_error))
        {
         error_message=validation_error;
         snapshot.Reset();
         return(false);
        }

      return(true);
     }

//+------------------------------------------------------------------+
//| Atomically publish and commit pending Order Block events.        |
//|                                                                  |
//| Authoritative local event storage, the committed snapshot, and   |
//| pending storage are mutated only after the complete staged batch |
//| validates and every required EventBus publication succeeds.      |
//+------------------------------------------------------------------+
bool CommitPendingOrderBlockEvents(
   const ulong                       analysis_cycle_id,
   const ulong                       snapshot_generation,
   const datetime                    commit_time,
   SFTSCommittedOrderBlockSnapshot  &snapshot,
   string                           &error_message)
  {
   snapshot.Reset();

   error_message =
      "";

   //+------------------------------------------------------------------+
   //| Stage 1: Validate the requested transaction identity.            |
   //+------------------------------------------------------------------+
   if(analysis_cycle_id == 0 ||
      snapshot_generation == 0 ||
      commit_time <= 0)
     {
      error_message =
         "Order Block commit identity is invalid.";

      return(false);
     }

   if(analysis_cycle_id !=
         m_bound_analysis_cycle_id ||
      snapshot_generation !=
         m_bound_snapshot_generation)
     {
      error_message =
         "Order Block commit does not match the bound cycle.";

      return(false);
     }

   if(m_bound_closed_bar_time <= 0)
     {
      error_message =
         "Order Block commit has no bound closed-bar time.";

      return(false);
     }

   if(commit_time <
      m_bound_closed_bar_time)
     {
      error_message =
         "Order Block commit time precedes the bound closed bar.";

      return(false);
     }

   if(m_config.publish_events &&
      m_event_bus == NULL)
     {
      error_message =
         "Order Block event publication is enabled, but no EventBus is available.";

      return(false);
     }

   // Build the pending snapshot before any authoritative mutation.
   if(!GetPendingOrderBlockSnapshot(
         snapshot,
         error_message))
      return(false);

   if(snapshot.analysis_cycle_id !=
         analysis_cycle_id ||
      snapshot.snapshot_generation !=
         snapshot_generation ||
      snapshot.closed_bar_time !=
         m_bound_closed_bar_time)
     {
      error_message =
         "Pending Order Block snapshot does not match the commit transaction.";

      snapshot.Reset();

      return(false);
     }

   const int pending_count =
      ArraySize(
         m_pending_order_block_events);

   const int original_committed_count =
      ArraySize(
         m_committed_order_block_events);

   //+------------------------------------------------------------------+
   //| Stage 2: Allocate temporary transaction storage.                 |
   //+------------------------------------------------------------------+
   SFTSCommittedOrderBlockEvent staged_events[];

   if(pending_count > 0)
     {
      if(ArrayResize(
            staged_events,
            pending_count) !=
         pending_count)
        {
         error_message =
            "Unable to allocate staged Order Block commit storage.";

         snapshot.Reset();

         return(false);
        }
     }

   int staged_count =
      0;

   //+------------------------------------------------------------------+
   //| Stage 3: Stage and validate every non-duplicate pending event.   |
   //+------------------------------------------------------------------+
   for(int pending_index = 0;
       pending_index < pending_count;
       pending_index++)
     {
      SFTSCommittedOrderBlockEvent committed =
         m_pending_order_block_events[
            pending_index];

      if(!committed.valid ||
         !committed.immutable ||
         committed.commit_state !=
            FTS_ORDER_BLOCK_COMMIT_PENDING)
        {
         error_message =
            StringFormat(
               "Pending Order Block event %d has an invalid commit state.",
               pending_index);

         ArrayFree(
            staged_events);

         snapshot.Reset();

         return(false);
        }

      if(committed.analysis_cycle_id !=
            analysis_cycle_id ||
         committed.snapshot_generation !=
            snapshot_generation)
        {
         error_message =
            StringFormat(
               "Pending Order Block event %d has stale snapshot currency.",
               pending_index);

         ArrayFree(
            staged_events);

         snapshot.Reset();

         return(false);
        }

      if(committed.event_time <= 0 ||
         committed.event_time >
            m_bound_closed_bar_time)
        {
         error_message =
            StringFormat(
               "Pending Order Block event %d lies outside the bound closed-bar transaction.",
               pending_index);

         ArrayFree(
            staged_events);

         snapshot.Reset();

         return(false);
        }

      if(committed.source_structure_event_id == 0 ||
         StringLen(
            committed.source_structure_fingerprint) == 0)
        {
         error_message =
            StringFormat(
               "Pending Order Block event %d lacks Structure provenance.",
               pending_index);

         ArrayFree(
            staged_events);

         snapshot.Reset();

         return(false);
        }

      // REM-001 fix: an event legitimately queued without Liquidity
      // confirmation (committed.liquidity_confirmed == false, decided once
      // at queue time under STRUCTURE_ONLY/STRUCTURE_OR_LIQUIDITY) is not
      // required to carry Liquidity provenance here either.
      if(committed.liquidity_confirmed &&
         (committed.source_liquidity_event_id == 0 ||
          StringLen(
             committed.source_liquidity_event_fingerprint) == 0))
        {
         error_message =
            StringFormat(
               "Pending Order Block event %d lacks Liquidity provenance.",
               pending_index);

         ArrayFree(
            staged_events);

         snapshot.Reset();

         return(false);
        }

      bool already_committed =
         false;

      for(int committed_index = 0;
          committed_index <
             original_committed_count;
          committed_index++)
        {
         if(m_committed_order_block_events[
               committed_index].fingerprint ==
            committed.fingerprint)
           {
            already_committed =
               true;

            break;
           }
        }

      if(already_committed)
         continue;

      // Duplicate fingerprints inside the same pending transaction are
      // rejected rather than silently committed twice.
      for(int staged_index = 0;
          staged_index < staged_count;
          staged_index++)
        {
         if(staged_events[
               staged_index].fingerprint ==
            committed.fingerprint)
           {
            error_message =
               StringFormat(
                  "Pending Order Block batch contains duplicate fingerprint at index %d.",
                  pending_index);

            ArrayFree(
               staged_events);

            snapshot.Reset();

            return(false);
           }
        }

      committed.commit_time =
         commit_time;

      committed.commit_state =
         FTS_ORDER_BLOCK_COMMIT_COMMITTED;

      string committed_validation_error =
         "";

      if(!committed.Validate(
            committed_validation_error))
        {
         error_message =
            StringFormat(
               "Pending Order Block event %d cannot be committed: %s",
               pending_index,
               committed_validation_error);

         ArrayFree(
            staged_events);

         snapshot.Reset();

         return(false);
        }

      staged_events[staged_count] =
         committed;

      staged_count++;
     }

   if(ArrayResize(
         staged_events,
         staged_count) !=
      staged_count)
     {
      error_message =
         "Unable to finalize staged Order Block commit storage.";

      ArrayFree(
         staged_events);

      snapshot.Reset();

      return(false);
     }

   const int final_committed_count =
      original_committed_count+
      staged_count;

   //+------------------------------------------------------------------+
   //| Stage 4: Prepare and validate the final snapshot before publish. |
   //+------------------------------------------------------------------+
   snapshot.commit_time =
      commit_time;

   snapshot.committed =
      true;

   snapshot.immutable =
      true;

   snapshot.valid =
      true;

   snapshot.message =
      "Order Block snapshot committed by closed-bar runtime.";

   string snapshot_validation_error =
      "";

   if(!snapshot.Validate(
         snapshot_validation_error))
     {
      error_message =
         snapshot_validation_error;

      ArrayFree(
         staged_events);

      snapshot.Reset();

      return(false);
     }

   if(snapshot.analysis_cycle_id !=
         m_bound_analysis_cycle_id ||
      snapshot.snapshot_generation !=
         m_bound_snapshot_generation ||
      snapshot.closed_bar_time !=
         m_bound_closed_bar_time)
     {
      error_message =
         "Committed Order Block snapshot currency changed during transaction.";

      ArrayFree(
         staged_events);

      snapshot.Reset();

      return(false);
     }

   // Preflight the final event-storage capacity without changing its
   // logical size. The third parameter reserves capacity for the staged
   // batch while new_size remains the original authoritative count.
   if(staged_count > 0)
     {
      if(ArrayResize(
            m_committed_order_block_events,
            original_committed_count,
            staged_count) !=
         original_committed_count)
        {
         error_message =
            "Unable to reserve committed Order Block event storage.";

         ArrayFree(
            staged_events);

         snapshot.Reset();

         return(false);
        }
     }

   //+------------------------------------------------------------------+
   //| Stage 5: Publish the complete staged batch.                      |
   //+------------------------------------------------------------------+
   for(int staged_index = 0;
       staged_index < staged_count;
       staged_index++)
     {
      if(m_config.publish_events)
        {
         SFTSEvent bus_event;
         bus_event.Reset();

         bus_event.source =
            "OrderBlockEngine";

         bus_event.symbol =
            staged_events[
               staged_index].symbol;

         bus_event.timeframe =
            staged_events[
               staged_index].timeframe;

         bus_event.priority =
            FTS_EVENT_PRIORITY_NORMAL;

         bus_event.dispatch_mode =
            FTS_EVENT_DISPATCH_SYNCHRONOUS;

         bus_event.integer_value_1 =
            (long)staged_events[
               staged_index].event_type;

         bus_event.integer_value_2 =
            (long)staged_events[
               staged_index].order_block_id;

         bus_event.double_value_1 =
            staged_events[
               staged_index].event_price;

         bus_event.double_value_2 =
            staged_events[
               staged_index].mitigation_percent;

         bus_event.datetime_value_1 =
            staged_events[
               staged_index].event_time;

         bus_event.bool_value_1 =
            staged_events[
               staged_index].invalidated;

         bus_event.bool_value_2 =
            staged_events[
               staged_index].consumed;

         bus_event.text_value_1 =
            staged_events[
               staged_index].fingerprint;

         bus_event.text_value_2 =
            staged_events[
               staged_index].reason;

         bool duplicate_suppressed =
            false;

         string publish_error =
            "";

         if(!m_event_bus.PublishCommittedOrderBlockEvent(
               staged_events[
                  staged_index].fingerprint,
               staged_events[
                  staged_index].event_type,
               bus_event,
               duplicate_suppressed,
               publish_error))
           {
            error_message =
               StringFormat(
                  "Committed Order Block publication failed at staged event %d: %s",
                  staged_index,
                  publish_error);

            ArrayFree(
               staged_events);

            snapshot.Reset();

            return(false);
           }

         staged_events[
            staged_index].commit_state =
            FTS_ORDER_BLOCK_COMMIT_PUBLISHED;
        }
      else
        {
         // Publication was not configured. The event remains an
         // authoritative locally committed event, not a published one.
         staged_events[
            staged_index].commit_state =
            FTS_ORDER_BLOCK_COMMIT_COMMITTED;
        }

      string final_event_validation_error =
         "";

      if(!staged_events[
            staged_index].Validate(
               final_event_validation_error))
        {
         error_message =
            StringFormat(
               "Staged Order Block event %d failed final validation: %s",
               staged_index,
               final_event_validation_error);

         ArrayFree(
            staged_events);

         snapshot.Reset();

         return(false);
        }
     }

   // Recheck transaction currency immediately before authoritative local
   // mutation. This prevents stale staged data from replacing newer state.
   if(analysis_cycle_id !=
         m_bound_analysis_cycle_id ||
      snapshot_generation !=
         m_bound_snapshot_generation ||
      snapshot.closed_bar_time !=
         m_bound_closed_bar_time)
     {
      error_message =
         "Order Block transaction currency changed before local commit.";

      ArrayFree(
         staged_events);

      snapshot.Reset();

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Stage 6: Perform the complete authoritative local commit.        |
   //+------------------------------------------------------------------+
   if(staged_count > 0)
     {
      if(ArrayResize(
            m_committed_order_block_events,
            final_committed_count) !=
         final_committed_count)
        {
         // Capacity was preflighted. Retain this rollback guard in case
         // the runtime allocator nevertheless fails at the final resize.
         ArrayResize(
            m_committed_order_block_events,
            original_committed_count);

         error_message =
            "Unable to finalize committed Order Block event storage after publication.";

         ArrayFree(
            staged_events);

         snapshot.Reset();

         return(false);
        }

      for(int staged_index = 0;
          staged_index < staged_count;
          staged_index++)
        {
         m_committed_order_block_events[
            original_committed_count+
            staged_index] =
            staged_events[
               staged_index];
        }
     }

   // Snapshot assignment and pending-clear form the final local commit
   // boundary after the complete event array has been installed.
   m_committed_order_block_snapshot =
      snapshot;

   if(ArrayResize(
         m_pending_order_block_events,
         0) !=
      0)
     {
      // ArrayResize(...,0) is expected to return zero. If it does not,
      // roll back the local event batch and snapshot authority.
      if(staged_count > 0)
         ArrayResize(
            m_committed_order_block_events,
            original_committed_count);

      m_committed_order_block_snapshot.Reset();

      error_message =
         "Unable to clear pending Order Block events after local commit.";

      ArrayFree(
         staged_events);

      snapshot.Reset();

      return(false);
     }

   ArrayFree(
      staged_events);

   return(true);
  }

   void RejectPendingOrderBlockEvents(const ulong analysis_cycle_id)
     {
      if(analysis_cycle_id==m_bound_analysis_cycle_id)
         ArrayResize(m_pending_order_block_events,0);
     }

   //+------------------------------------------------------------------+
   //| Copy authoritative committed Order Block lifecycle events.      |
   //| Internal ownership remains with the Order Block Engine.         |
   //+------------------------------------------------------------------+
   bool CopyCommittedOrderBlockEvents(
      SFTSCommittedOrderBlockEvent &destination[],
      int                          &copied_count,
      string                       &error_message) const
     {
      ArrayFree(destination);
      copied_count=0;
      error_message="";

      if(!m_initialized)
        {
         error_message="Order Block Engine is not initialized.";
         return(false);
        }

      if(!m_running)
        {
         error_message="Order Block Engine is not running.";
         return(false);
        }

      const int event_count=ArraySize(m_committed_order_block_events);

      if(event_count<=0)
        {
         error_message="No committed Order Block events are available.";
         return(false);
        }

      if(ArrayResize(destination,event_count)!=event_count)
        {
         error_message="Unable to allocate committed Order Block event destination array.";
         return(false);
        }

      for(int i=0;i<event_count;i++)
        {
         string validation_error="";

         if(!m_committed_order_block_events[i].Validate(validation_error) ||
            (m_committed_order_block_events[i].commit_state!=FTS_ORDER_BLOCK_COMMIT_COMMITTED &&
             m_committed_order_block_events[i].commit_state!=FTS_ORDER_BLOCK_COMMIT_PUBLISHED))
           {
            ArrayFree(destination);
            copied_count=0;
            error_message=StringFormat(
               "Committed Order Block event %d is not authoritative: %s",
               i,validation_error);
            return(false);
           }

         destination[i]=m_committed_order_block_events[i];
        }

      copied_count=event_count;
      return(true);
     }

   bool GetCommittedOrderBlockSnapshot(
      SFTSCommittedOrderBlockSnapshot &snapshot) const
     {
      snapshot.Reset();
      if(!m_committed_order_block_snapshot.valid ||
         !m_committed_order_block_snapshot.committed)
         return(false);

      snapshot=m_committed_order_block_snapshot;
      return(true);
     }

  };
  
  //+------------------------------------------------------------------+
//| Persistent Order Block history result.                           |
//+------------------------------------------------------------------+
struct SFTSOrderBlockHistory
  {
   SFTSOrderBlock blocks[];

   int            copied_count;
   int            active_count;
   int            bullish_count;
   int            bearish_count;
   int            internal_count;
   int            external_count;
   int            untouched_count;
   int            partially_mitigated_count;
   int            fully_mitigated_count;
   int            invalidated_count;
   int            archived_count;
   int            expired_count;

   datetime       first_confirmation_time;
   datetime       last_confirmation_time;

   bool           valid;

   string         error_message;

   //+------------------------------------------------------------------+
   //| Reset history.                                                   |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         blocks);

      copied_count =
         0;

      active_count =
         0;

      bullish_count =
         0;

      bearish_count =
         0;

      internal_count =
         0;

      external_count =
         0;

      untouched_count =
         0;

      partially_mitigated_count =
         0;

      fully_mitigated_count =
         0;

      invalidated_count =
         0;

      archived_count =
         0;

      expired_count =
         0;

      first_confirmation_time =
         0;

      last_confirmation_time =
         0;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one block exists.                                |
   //+------------------------------------------------------------------+
   bool HasBlock(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < copied_count &&
         index < ArraySize(
            blocks));
     }
  };

//+------------------------------------------------------------------+
//| Persistent Order Block lifecycle-event history.                  |
//+------------------------------------------------------------------+
struct SFTSOrderBlockEventHistory
  {
   SFTSOrderBlockEvent events[];

   int                 copied_count;
   int                 candidate_event_count;
   int                 confirmation_event_count;
   int                 activation_event_count;
   int                 touch_event_count;
   int                 partial_mitigation_event_count;
   int                 full_mitigation_event_count;
   int                 invalidation_event_count;
   int                 archival_event_count;
   int                 expiry_event_count;

   datetime            first_event_time;
   datetime            last_event_time;

   bool                valid;

   string              error_message;

   //+------------------------------------------------------------------+
   //| Reset history.                                                   |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         events);

      copied_count =
         0;

      candidate_event_count =
         0;

      confirmation_event_count =
         0;

      activation_event_count =
         0;

      touch_event_count =
         0;

      partial_mitigation_event_count =
         0;

      full_mitigation_event_count =
         0;

      invalidation_event_count =
         0;

      archival_event_count =
         0;

      expiry_event_count =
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
//| Current downstream Order Block state.                            |
//+------------------------------------------------------------------+
struct SFTSOrderBlockStateResult
  {
   string                symbol;
   ENUM_TIMEFRAMES       timeframe;

   SFTSOrderBlock        strongest_bullish_block;
   SFTSOrderBlock        strongest_bearish_block;

   SFTSOrderBlock        nearest_bullish_block;
   SFTSOrderBlock        nearest_bearish_block;

   SFTSOrderBlockEvent   latest_event;

   bool                  has_strongest_bullish;
   bool                  has_strongest_bearish;

   bool                  has_nearest_bullish;
   bool                  has_nearest_bearish;

   bool                  has_latest_event;

   bool                  has_active_bullish;
   bool                  has_active_bearish;

   bool                  operational;
   bool                  valid;

   string                error_message;

   //+------------------------------------------------------------------+
   //| Reset state.                                                     |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      strongest_bullish_block.Reset();
      strongest_bearish_block.Reset();

      nearest_bullish_block.Reset();
      nearest_bearish_block.Reset();

      latest_event.Reset();

      has_strongest_bullish =
         false;

      has_strongest_bearish =
         false;

      has_nearest_bullish =
         false;

      has_nearest_bearish =
         false;

      has_latest_event =
         false;

      has_active_bullish =
         false;

      has_active_bearish =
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
//| Complete Order Block diagnostic report.                          |
//+------------------------------------------------------------------+
struct SFTSOrderBlockDiagnosticReport
  {
   SFTSOrderBlockEngineSnapshot snapshot;
   SFTSOrderBlockStatistics     statistics;
   SFTSOrderBlockEngineConfig   configuration;

   ENUM_FTS_MODULE_HEALTH       module_health;

   string                       health_message;
   string                       summary_text;

   bool                         configuration_consistent;
   bool                         snapshot_consistent;
   bool                         statistics_consistent;
   bool                         block_history_consistent;
   bool                         event_history_consistent;

   bool                         operational;
   bool                         valid;

   string                       error_message;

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

      configuration_consistent =
         false;

      snapshot_consistent =
         false;

      statistics_consistent =
         false;

      block_history_consistent =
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
//| Validate Order Block Engine configuration.                       |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockEngineConfiguration(
   SFTSOrderBlockEngineConfig &configuration,
   string                     &error_message)
  {
   error_message =
      "";

   return(
      configuration.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate cumulative Order Block Engine statistics.               |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockStatistics(
   SFTSOrderBlockStatistics &statistics,
   string                   &error_message)
  {
   error_message =
      "";

   if(statistics.successful_scans+
      statistics.failed_scans >
      statistics.scan_attempts)
     {
      error_message =
         StringFormat(
            "Order Block scan accounting is inconsistent: attempts=%I64u successful=%I64u failed=%I64u.",
            statistics.scan_attempts,
            statistics.successful_scans,
            statistics.failed_scans);

      return(false);
     }

   if(statistics.candidates_rejected >
      statistics.candidates_detected+
      statistics.candidates_rejected)
     {
      error_message =
         "Order Block candidate accounting overflow was detected.";

      return(false);
     }

   if(statistics.bullish_blocks+
      statistics.bearish_blocks !=
      statistics.confirmed_blocks)
     {
      error_message =
         StringFormat(
            "Order Block directional accounting is inconsistent: confirmed=%I64u bullish=%I64u bearish=%I64u.",
            statistics.confirmed_blocks,
            statistics.bullish_blocks,
            statistics.bearish_blocks);

      return(false);
     }

   if(statistics.internal_blocks+
      statistics.external_blocks !=
      statistics.confirmed_blocks)
     {
      error_message =
         StringFormat(
            "Order Block scope accounting is inconsistent: confirmed=%I64u internal=%I64u external=%I64u.",
            statistics.confirmed_blocks,
            statistics.internal_blocks,
            statistics.external_blocks);

      return(false);
     }

   const ulong class_total =
      statistics.continuation_blocks+
      statistics.reversal_blocks+
      statistics.breaker_blocks+
      statistics.mitigation_blocks;

   if(class_total !=
      statistics.confirmed_blocks)
     {
      error_message =
         StringFormat(
            "Order Block class accounting is inconsistent: confirmed=%I64u classified=%I64u.",
            statistics.confirmed_blocks,
            class_total);

      return(false);
     }

   if(statistics.structure_confirmed_blocks >
      statistics.confirmed_blocks)
     {
      error_message =
         "Structure-confirmed Order Blocks exceed confirmed blocks.";

      return(false);
     }

   if(statistics.liquidity_confirmed_blocks >
      statistics.confirmed_blocks)
     {
      error_message =
         "Liquidity-confirmed Order Blocks exceed confirmed blocks.";

      return(false);
     }

   if(statistics.displacement_confirmed_blocks >
      statistics.confirmed_blocks)
     {
      error_message =
         "Displacement-confirmed Order Blocks exceed confirmed blocks.";

      return(false);
     }

   if(statistics.successful_scores >
      statistics.scoring_attempts)
     {
      error_message =
         "Successful Order Block scores exceed scoring attempts.";

      return(false);
     }

   if(statistics.rejected_low_score_blocks >
      statistics.successful_scores)
     {
      error_message =
         "Rejected low-score Order Blocks exceed successful scores.";

      return(false);
     }

   if(statistics.untouched_blocks >
      statistics.active_blocks)
     {
      error_message =
         "Untouched Order Blocks exceed active Order Blocks.";

      return(false);
     }

   if(statistics.partially_mitigated_blocks >
      statistics.confirmed_blocks)
     {
      error_message =
         "Partially mitigated blocks exceed confirmed blocks.";

      return(false);
     }

   if(statistics.fully_mitigated_blocks >
      statistics.confirmed_blocks)
     {
      error_message =
         "Fully mitigated blocks exceed confirmed blocks.";

      return(false);
     }

   if(statistics.invalidated_blocks >
      statistics.confirmed_blocks)
     {
      error_message =
         "Invalidated blocks exceed confirmed blocks.";

      return(false);
     }

   if(statistics.archived_blocks >
      statistics.confirmed_blocks)
     {
      error_message =
         "Archived blocks exceed confirmed blocks.";

      return(false);
     }

   if(statistics.expired_blocks >
      statistics.confirmed_blocks)
     {
      error_message =
         "Expired blocks exceed confirmed blocks.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate public Order Block Engine snapshot.                     |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockEngineSnapshot(
   SFTSOrderBlockEngineSnapshot &snapshot,
   string                       &error_message)
  {
   error_message =
      "";

   if(snapshot.total_block_count < 0 ||
      snapshot.active_block_count < 0 ||
      snapshot.bullish_block_count < 0 ||
      snapshot.bearish_block_count < 0 ||
      snapshot.internal_block_count < 0 ||
      snapshot.external_block_count < 0 ||
      snapshot.untouched_block_count < 0 ||
      snapshot.partially_mitigated_count < 0 ||
      snapshot.fully_mitigated_count < 0 ||
      snapshot.invalidated_block_count < 0 ||
      snapshot.archived_block_count < 0 ||
      snapshot.expired_block_count < 0 ||
      snapshot.event_count < 0)
     {
      error_message =
         "Order Block snapshot contains a negative counter.";

      return(false);
     }

   if(snapshot.total_block_count >
      FTS_MAX_ORDER_BLOCKS)
     {
      error_message =
         "Order Block snapshot exceeds persistent block capacity.";

      return(false);
     }

   if(snapshot.event_count >
      FTS_MAX_ORDER_BLOCK_EVENTS)
     {
      error_message =
         "Order Block snapshot exceeds persistent event capacity.";

      return(false);
     }

   if(snapshot.bullish_block_count+
      snapshot.bearish_block_count !=
      snapshot.total_block_count)
     {
      error_message =
         "Order Block snapshot directional counts do not equal total blocks.";

      return(false);
     }

   if(snapshot.internal_block_count+
      snapshot.external_block_count !=
      snapshot.total_block_count)
     {
      error_message =
         "Order Block snapshot scope counts do not equal total blocks.";

      return(false);
     }

   if(snapshot.active_block_count >
      snapshot.total_block_count)
     {
      error_message =
         "Order Block snapshot active count exceeds total blocks.";

      return(false);
     }

   if(snapshot.untouched_block_count >
      snapshot.active_block_count)
     {
      error_message =
         "Order Block snapshot untouched count exceeds active blocks.";

      return(false);
     }

   if(snapshot.partially_mitigated_count >
      snapshot.total_block_count ||
      snapshot.fully_mitigated_count >
      snapshot.total_block_count ||
      snapshot.invalidated_block_count >
      snapshot.total_block_count ||
      snapshot.archived_block_count >
      snapshot.total_block_count ||
      snapshot.expired_block_count >
      snapshot.total_block_count)
     {
      error_message =
         "Order Block snapshot lifecycle count exceeds total blocks.";

      return(false);
     }

   if(!MathIsValidNumber(
         snapshot.strongest_bullish_score) ||
      !MathIsValidNumber(
         snapshot.strongest_bearish_score))
     {
      error_message =
         "Order Block snapshot contains a non-finite score.";

      return(false);
     }

   if(snapshot.strongest_bullish_score <
         FTS_ORDER_BLOCK_SCORE_MIN ||
      snapshot.strongest_bullish_score >
         FTS_ORDER_BLOCK_SCORE_MAX ||
      snapshot.strongest_bearish_score <
         FTS_ORDER_BLOCK_SCORE_MIN ||
      snapshot.strongest_bearish_score >
         FTS_ORDER_BLOCK_SCORE_MAX)
     {
      error_message =
         "Order Block snapshot score lies outside the supported range.";

      return(false);
     }

   if(snapshot.nearest_bullish_level < 0.0 ||
      snapshot.nearest_bearish_level < 0.0)
     {
      error_message =
         "Order Block snapshot contains a negative nearest level.";

      return(false);
     }

   if(snapshot.configured)
     {
      if(StringLen(
            snapshot.symbol) == 0)
        {
         error_message =
            "Configured Order Block snapshot has an empty symbol.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            snapshot.timeframe))
        {
         error_message =
            "Configured Order Block snapshot has an invalid timeframe.";

         return(false);
        }
     }

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running Order Block snapshot is not initialized.";

      return(false);
     }

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.running ||
       !snapshot.valid))
     {
      error_message =
         "Operational Order Block snapshot must be initialized, running, and valid.";

      return(false);
     }

   if(snapshot.operational &&
      snapshot.active_block_count <= 0)
     {
      error_message =
         "Operational Order Block snapshot has no active blocks.";

      return(false);
     }

   if(snapshot.has_active_bullish_block &&
      snapshot.bullish_block_count <= 0)
     {
      error_message =
         "Snapshot reports active bullish Order Blocks without bullish blocks.";

      return(false);
     }

   if(snapshot.has_active_bearish_block &&
      snapshot.bearish_block_count <= 0)
     {
      error_message =
         "Snapshot reports active bearish Order Blocks without bearish blocks.";

      return(false);
     }

   if(!snapshot.has_active_bullish_block &&
      snapshot.strongest_bullish_score > 0.0)
     {
      error_message =
         "Snapshot has a bullish score without active bullish Order Blocks.";

      return(false);
     }

   if(!snapshot.has_active_bearish_block &&
      snapshot.strongest_bearish_score > 0.0)
     {
      error_message =
         "Snapshot has a bearish score without active bearish Order Blocks.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate persistent Order Block history.                         |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockHistory(
   SFTSOrderBlock &blocks[],
   const int       block_count,
   string         &error_message)
  {
   error_message =
      "";

   if(block_count < 0 ||
      block_count >
         ArraySize(
            blocks))
     {
      error_message =
         "Order Block history count is invalid.";

      return(false);
     }

   if(block_count >
      FTS_MAX_ORDER_BLOCKS)
     {
      error_message =
         "Order Block history exceeds persistent capacity.";

      return(false);
     }

   datetime previous_confirmation_time =
      0;

   for(int i = 0;
       i < block_count;
       i++)
     {
      string block_error =
         "";

      if(!FTSValidateOrderBlock(
            blocks[i],
            block_error))
        {
         error_message =
            StringFormat(
               "Persistent Order Block %d is invalid: %s",
               i,
               block_error);

         return(false);
        }

      if(i > 0 &&
         blocks[i].confirmation_time <
            previous_confirmation_time)
        {
         error_message =
            StringFormat(
               "Persistent Order Blocks are not chronological at indexes %d and %d.",
               i-1,
               i);

         return(false);
        }

      for(int previous = 0;
          previous < i;
          previous++)
        {
         if(blocks[previous].order_block_id ==
            blocks[i].order_block_id)
           {
            error_message =
               StringFormat(
                  "Persistent Order Block history contains duplicate block ID %I64u.",
                  blocks[i].order_block_id);

            return(false);
           }

         // REM-002 fix: same scope-awareness gate as
         // ContainsDuplicateCandidate()/FindPersistentBlockIndex()/
         // BuildLifecycleInput() -- two blocks with different ownership
         // scope sharing an origin bar and break event are legitimately
         // distinct entities, not a consistency violation. Without this
         // check, this validator would have rejected as "duplicate" the
         // exact state the rest of the REM-002 fix now correctly permits
         // (two differently-scoped blocks coexisting in persistent
         // history).
         if(blocks[previous].symbol ==
               blocks[i].symbol &&
            blocks[previous].timeframe ==
               blocks[i].timeframe &&
            blocks[previous].direction ==
               blocks[i].direction &&
            blocks[previous].scope ==
               blocks[i].scope &&
            blocks[previous].origin.candle_time ==
               blocks[i].origin.candle_time &&
            blocks[previous].structure_reference.break_time ==
               blocks[i].structure_reference.break_time)
           {
            error_message =
               StringFormat(
                  "Persistent Order Block history contains duplicate structural origin at indexes %d and %d.",
                  previous,
                  i);

            return(false);
           }
        }

      previous_confirmation_time =
         blocks[i].confirmation_time;
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate persistent Order Block event history.                   |
//+------------------------------------------------------------------+
bool FTSValidateOrderBlockEventHistory(
   SFTSOrderBlockEvent &events[],
   const int            event_count,
   string              &error_message)
  {
   error_message =
      "";

   if(event_count < 0 ||
      event_count >
         ArraySize(
            events))
     {
      error_message =
         "Order Block event-history count is invalid.";

      return(false);
     }

   if(event_count >
      FTS_MAX_ORDER_BLOCK_EVENTS)
     {
      error_message =
         "Order Block event history exceeds persistent capacity.";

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

      if(!FTSValidateOrderBlockEvent(
            events[i],
            event_error))
        {
         error_message =
            StringFormat(
               "Persistent Order Block event %d is invalid: %s",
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
               "Persistent Order Block events are not chronological at indexes %d and %d.",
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
                  "Persistent Order Block history contains duplicate event ID %I64u.",
                  events[i].event_id);

            return(false);
           }

         if(events[previous].order_block_id ==
               events[i].order_block_id &&
            events[previous].event_time ==
               events[i].event_time &&
            events[previous].event_type ==
               events[i].event_type)
           {
            error_message =
               StringFormat(
                  "Persistent Order Block history contains duplicate lifecycle event at indexes %d and %d.",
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
//| Return whether an Order Block is accepted for downstream use.    |
//+------------------------------------------------------------------+
bool FTSIsAcceptedOrderBlock(
   SFTSOrderBlock &block,
   const double    minimum_score)
  {
   return(
      block.valid &&
      block.IsTargetable() &&
      MathIsValidNumber(
         block.score) &&
      block.score >=
         minimum_score);
  }

//+------------------------------------------------------------------+
//| Return whether lifecycle event is terminal.                      |
//+------------------------------------------------------------------+
bool FTSIsTerminalOrderBlockEvent(
   SFTSOrderBlockEvent &event)
  {
   return(
      event.valid &&
      event.confirmed &&
      (event.event_type ==
          FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION ||
       event.event_type ==
          FTS_ORDER_BLOCK_EVENT_INVALIDATED ||
       event.event_type ==
          FTS_ORDER_BLOCK_EVENT_ARCHIVED ||
       event.event_type ==
          FTS_ORDER_BLOCK_EVENT_EXPIRED));
  }

//+------------------------------------------------------------------+
//| Return whether event represents mitigation.                      |
//+------------------------------------------------------------------+
bool FTSIsOrderBlockMitigationEvent(
   SFTSOrderBlockEvent &event)
  {
   return(
      event.valid &&
      event.confirmed &&
      (event.event_type ==
          FTS_ORDER_BLOCK_EVENT_TOUCHED ||
       event.event_type ==
          FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION ||
       event.event_type ==
          FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION));
  }

//+------------------------------------------------------------------+
//| Non-owning downstream Order Block query facade.                  |
//+------------------------------------------------------------------+
class CFTSOrderBlockQueryFacade
  {
private:
   CFTSOrderBlockEngine *m_engine;

   bool                  m_initialized;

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
            "Order Block Query facade is not initialized.";

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Order Block Engine is not initialized.";

         return(false);
        }

      if(require_running &&
         !m_engine.IsRunning())
        {
         error_message =
            "Order Block Engine is not running.";

         return(false);
        }

      if(!m_engine.IsValid())
        {
         error_message =
            "Order Block Engine is invalid.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOrderBlockQueryFacade()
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
      CFTSOrderBlockEngine *engine,
      string               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Order Block Query facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Order Block Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Order Block Engine must be initialized before its Query facade.";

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
   //| Build complete current Order Block state.                       |
   //+------------------------------------------------------------------+
   bool GetState(
      const double                 market_price,
      SFTSOrderBlockStateResult   &result,
      string                      &error_message)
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

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0)
        {
         error_message =
            "Order Block state market price is invalid.";

         result.error_message =
            error_message;

         return(false);
        }

      const SFTSOrderBlockEngineSnapshot snapshot =
         m_engine.Snapshot();

      result.symbol =
         snapshot.symbol;

      result.timeframe =
         snapshot.timeframe;

      result.operational =
         snapshot.operational;

      result.has_active_bullish =
         snapshot.has_active_bullish_block;

      result.has_active_bearish =
         snapshot.has_active_bearish_block;

      string query_error =
         "";

      result.has_strongest_bullish =
         m_engine.GetStrongestBlock(
            FTS_ORDER_BLOCK_BULLISH,
            result.strongest_bullish_block,
            query_error);

      query_error =
         "";

      result.has_strongest_bearish =
         m_engine.GetStrongestBlock(
            FTS_ORDER_BLOCK_BEARISH,
            result.strongest_bearish_block,
            query_error);

      query_error =
         "";

      result.has_nearest_bullish =
         m_engine.GetNearestBlock(
            FTS_ORDER_BLOCK_BULLISH,
            market_price,
            result.nearest_bullish_block,
            query_error);

      query_error =
         "";

      result.has_nearest_bearish =
         m_engine.GetNearestBlock(
            FTS_ORDER_BLOCK_BEARISH,
            market_price,
            result.nearest_bearish_block,
            query_error);

      query_error =
         "";

      result.has_latest_event =
         m_engine.GetLatestEvent(
            result.latest_event,
            query_error);

      result.valid =
         snapshot.valid &&
         (result.has_strongest_bullish ||
          result.has_strongest_bearish);

      if(!result.valid)
        {
         error_message =
            StringFormat(
               "Incomplete Order Block state: strongest_bullish=%s strongest_bearish=%s nearest_bullish=%s nearest_bearish=%s operational=%s.",
               result.has_strongest_bullish ?
                  "true" :
                  "false",
               result.has_strongest_bearish ?
                  "true" :
                  "false",
               result.has_nearest_bullish ?
                  "true" :
                  "false",
               result.has_nearest_bearish ?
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
   //| Return strongest accepted block by direction.                   |
   //+------------------------------------------------------------------+
   bool GetStrongestBlock(
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      SFTSOrderBlock                      &block,
      string                              &error_message)
     {
      block.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetStrongestBlock(
            direction,
            block,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return nearest accepted block by direction.                     |
   //+------------------------------------------------------------------+
   bool GetNearestBlock(
      const ENUM_FTS_ORDER_BLOCK_DIRECTION direction,
      const double                         market_price,
      SFTSOrderBlock                      &block,
      string                              &error_message)
     {
      block.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetNearestBlock(
            direction,
            market_price,
            block,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest lifecycle event.                                  |
   //+------------------------------------------------------------------+
   bool GetLatestEvent(
      SFTSOrderBlockEvent &event,
      string              &error_message)
     {
      event.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
         return(false);

      return(
         m_engine.GetLatestEvent(
            event,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest terminal lifecycle event.                         |
   //+------------------------------------------------------------------+
   bool GetLatestTerminalEvent(
      SFTSOrderBlockEvent &event,
      string              &error_message)
     {
      event.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
         return(false);

      SFTSOrderBlockEvent events[];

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
         if(!FTSIsTerminalOrderBlockEvent(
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
         "No terminal Order Block lifecycle event is available.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent Order Block history.                   |
   //+------------------------------------------------------------------+
   bool CopyBlockHistory(
      SFTSOrderBlockHistory &history,
      string                &error_message)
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

      if(!m_engine.CopyBlocks(
            history.blocks,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateOrderBlockHistory(
            history.blocks,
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
         SFTSOrderBlock block =
            history.blocks[i];

         if(block.IsTargetable())
            history.active_count++;

         if(block.direction ==
            FTS_ORDER_BLOCK_BULLISH)
            history.bullish_count++;
         else if(block.direction ==
                 FTS_ORDER_BLOCK_BEARISH)
            history.bearish_count++;

         if(block.scope ==
            FTS_ORDER_BLOCK_INTERNAL)
            history.internal_count++;
         else if(block.scope ==
                 FTS_ORDER_BLOCK_EXTERNAL)
            history.external_count++;

         if(block.untouched &&
            block.IsTargetable())
            history.untouched_count++;

         if(block.state ==
            FTS_ORDER_BLOCK_PARTIALLY_MITIGATED)
            history.partially_mitigated_count++;

         if(block.fully_mitigated)
            history.fully_mitigated_count++;

         if(block.invalidated)
            history.invalidated_count++;

         if(block.archived)
            history.archived_count++;

         if(block.expired)
            history.expired_count++;
        }

      history.first_confirmation_time =
         history.blocks[0].confirmation_time;

      history.last_confirmation_time =
         history.blocks[
            history.copied_count-1].confirmation_time;

      history.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent lifecycle-event history.              |
   //+------------------------------------------------------------------+
   bool CopyEventHistory(
      SFTSOrderBlockEventHistory &history,
      string                     &error_message)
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

      if(!FTSValidateOrderBlockEventHistory(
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
            case FTS_ORDER_BLOCK_EVENT_CANDIDATE_CREATED:
               history.candidate_event_count++;
               break;

            case FTS_ORDER_BLOCK_EVENT_CONFIRMED:
               history.confirmation_event_count++;
               break;

            case FTS_ORDER_BLOCK_EVENT_ACTIVATED:
               history.activation_event_count++;
               break;

            case FTS_ORDER_BLOCK_EVENT_TOUCHED:
               history.touch_event_count++;
               break;

            case FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION:
               history.partial_mitigation_event_count++;
               break;

            case FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION:
               history.full_mitigation_event_count++;
               break;

            case FTS_ORDER_BLOCK_EVENT_INVALIDATED:
               history.invalidation_event_count++;
               break;

            case FTS_ORDER_BLOCK_EVENT_ARCHIVED:
               history.archival_event_count++;
               break;

            case FTS_ORDER_BLOCK_EVENT_EXPIRED:
               history.expiry_event_count++;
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
//| Non-owning Order Block diagnostics facade.                       |
//+------------------------------------------------------------------+
class CFTSOrderBlockDiagnosticsFacade
  {
private:
   CFTSOrderBlockEngine *m_engine;

   bool                  m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSOrderBlockDiagnosticsFacade()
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
      CFTSOrderBlockEngine *engine,
      string               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Order Block Diagnostics facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Order Block Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Order Block Engine must be initialized before diagnostics.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detach diagnostics facade.                                      |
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
      SFTSOrderBlockDiagnosticReport &report,
      string                         &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Order Block Diagnostics facade is not initialized.";

         report.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Order Block Engine is not initialized.";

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

      report.configuration_consistent =
         FTSValidateOrderBlockEngineConfiguration(
            report.configuration,
            validation_error);

      if(!report.configuration_consistent)
        {
         error_message =
            validation_error;

         report.error_message =
            error_message;

         return(false);
        }

      validation_error =
         "";

      report.snapshot_consistent =
         FTSValidateOrderBlockEngineSnapshot(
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
         FTSValidateOrderBlockStatistics(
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

      if(report.snapshot.total_block_count > 0)
        {
         SFTSOrderBlock blocks[];

         int block_count =
            0;

         if(!m_engine.CopyBlocks(
               blocks,
               block_count,
               validation_error))
           {
            ArrayFree(
               blocks);

            error_message =
               validation_error;

            report.error_message =
               error_message;

            return(false);
           }

         report.block_history_consistent =
            FTSValidateOrderBlockHistory(
               blocks,
               block_count,
               validation_error);

         ArrayFree(
            blocks);

         if(!report.block_history_consistent)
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
         report.block_history_consistent =
            true;
        }

      if(report.snapshot.event_count > 0)
        {
         SFTSOrderBlockEvent events[];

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
            FTSValidateOrderBlockEventHistory(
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
         report.configuration_consistent &&
         report.snapshot.valid &&
         report.snapshot_consistent &&
         report.statistics_consistent &&
         report.block_history_consistent &&
         report.event_history_consistent &&
         StringLen(
            report.summary_text) > 0;

      if(!report.valid)
        {
         error_message =
            StringFormat(
               "Order Block diagnostic report is invalid: configuration=%s snapshot=%s statistics=%s blocks=%s events=%s snapshot_valid=%s health=%d.",
               report.configuration_consistent ?
                  "true" :
                  "false",
               report.snapshot_consistent ?
                  "true" :
                  "false",
               report.statistics_consistent ?
                  "true" :
                  "false",
               report.block_history_consistent ?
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
      SFTSOrderBlockDiagnosticReport &report)
     {
      return(
         StringFormat(
            "operational=%s valid=%s health=%d health_message=%s "
            "configuration_consistent=%s snapshot_consistent=%s "
            "statistics_consistent=%s block_history_consistent=%s "
            "event_history_consistent=%s | %s",
            report.operational ?
               "true" :
               "false",
            report.valid ?
               "true" :
               "false",
            (int)report.module_health,
            report.health_message,
            report.configuration_consistent ?
               "true" :
               "false",
            report.snapshot_consistent ?
               "true" :
               "false",
            report.statistics_consistent ?
               "true" :
               "false",
            report.block_history_consistent ?
               "true" :
               "false",
            report.event_history_consistent ?
               "true" :
               "false",
            report.summary_text));
     }
  };

#endif