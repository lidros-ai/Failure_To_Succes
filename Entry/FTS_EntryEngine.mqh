//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_EntryEngine.mqh                                     |
//+------------------------------------------------------------------+
#ifndef FTS_ENTRY_ENGINE_MQH
#define FTS_ENTRY_ENGINE_MQH
#define FTS_ENTRY_RR_EPSILON 0.00000001

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>

#include <Failure_To_Success/TimeframeEngine/FTS_TimeframeEngine.mqh>
#include <Failure_To_Success/MarketStructure/FTS_MarketStructureEngine.mqh>
#include <Failure_To_Success/Liquidity/FTS_LiquidityEngine.mqh>
#include <Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh>
#include <Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh>
#include <Failure_To_Success/Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh>

//+------------------------------------------------------------------+
//| Entry Engine constants.                                          |
//+------------------------------------------------------------------+
#define FTS_MAX_ENTRY_TAKE_PROFITS                    3
#define FTS_MAX_ENTRY_REJECTIONS                     32
#define FTS_MAX_ENTRY_CANDIDATES                   2000

#define FTS_ENTRY_SCORE_MIN                           0.0
#define FTS_ENTRY_SCORE_MAX                         100.0

#define FTS_DEFAULT_ENTRY_MINIMUM_CONFIRMATION_SCORE 60.0
#define FTS_DEFAULT_ENTRY_MINIMUM_QUALITY_SCORE      60.0
#define FTS_DEFAULT_ENTRY_MINIMUM_RISK_REWARD         1.50
#define FTS_DEFAULT_ENTRY_TARGET_1_RR                 1.50
#define FTS_DEFAULT_ENTRY_TARGET_2_RR                 2.50
#define FTS_DEFAULT_ENTRY_TARGET_3_RR                 4.00

#define FTS_DEFAULT_ENTRY_STOP_BUFFER_POINTS         10
#define FTS_DEFAULT_ENTRY_MAX_DISTANCE_POINTS       250
// Timeframe-robust entry-distance cap: effective cap = multiple x ATR(runtime TF).
// Default 11.0 is calibrated from the empirical M15 setup distribution (2026-08-12):
// M15 order-block entries sit ~7.5-10.5x ATR from price (640-1182 pts vs ATR ~90-120),
// because the price->OB distance scales with swing size, which grows faster than
// single-bar ATR from M5->M15. k=11 admits the full observed M15 cluster while still
// rejecting genuinely unreachable setups. On M5 the cap becomes looser than the former
// fixed 250 (M5 was only a regression baseline; M15 is the primary trading timeframe).
// When ATR is unavailable (warm-up / invalid handle) the fixed
// FTS_DEFAULT_ENTRY_MAX_DISTANCE_POINTS above is used as the fallback.
#define FTS_DEFAULT_ENTRY_MAX_DISTANCE_ATR_MULTIPLE  11.0
#define FTS_DEFAULT_ENTRY_DISTANCE_ATR_PERIOD        14
// Entry-candidate lifetime = expiration_bars x bar-seconds (TF-relative in time).
// Raised 5 -> 96 (2026-08-12): the former 5 bars = 75 min on M15 expired every pending
// SELL LIMIT before price could retrace to the far order-block zone (~64-118 pips out),
// so 0 fills on M15 (and none on the M5 baseline either). 96 bars = 1 M15 trading day /
// ~8 h on M5 gives the OB-retracement entry a realistic window to fill. Tunable.
// duplicate_lookback_bars must be >= expiration_bars (REM-P12-001), so raised in lockstep.
#define FTS_DEFAULT_ENTRY_EXPIRATION_BARS            96
#define FTS_DEFAULT_ENTRY_DUPLICATE_LOOKBACK_BARS    96

//+------------------------------------------------------------------+
//| Entry direction.                                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_DIRECTION
  {
   FTS_ENTRY_DIRECTION_NONE = 0,
   FTS_ENTRY_BUY,
   FTS_ENTRY_SELL
  };

//+------------------------------------------------------------------+
//| Entry Engine lifecycle state.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_ENGINE_STATE
  {
   FTS_ENTRY_ENGINE_UNINITIALIZED = 0,
   FTS_ENTRY_ENGINE_CONFIGURED,
   FTS_ENTRY_ENGINE_INITIALIZING,
   FTS_ENTRY_ENGINE_INITIALIZED,
   FTS_ENTRY_ENGINE_RUNNING,
   FTS_ENTRY_ENGINE_STOPPED,
   FTS_ENTRY_ENGINE_FAILED,
   FTS_ENTRY_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Entry-candidate lifecycle state.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_CANDIDATE_STATE
  {
   FTS_ENTRY_CANDIDATE_UNINITIALIZED = 0,
   FTS_ENTRY_CANDIDATE_CREATED,
   FTS_ENTRY_CANDIDATE_VALIDATED,
   FTS_ENTRY_CANDIDATE_ACTIVE,
   FTS_ENTRY_CANDIDATE_REJECTED,
   FTS_ENTRY_CANDIDATE_EXPIRED,
   FTS_ENTRY_CANDIDATE_CANCELLED,
   FTS_ENTRY_CANDIDATE_CONSUMED,
   FTS_ENTRY_CANDIDATE_ARCHIVED
  };

//+------------------------------------------------------------------+
//| Intended order style.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_ORDER_STYLE
  {
   FTS_ENTRY_ORDER_STYLE_MARKET = 0,
   FTS_ENTRY_ORDER_STYLE_LIMIT,
   FTS_ENTRY_ORDER_STYLE_STOP
  };

//+------------------------------------------------------------------+
//| Entry-price calculation method.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_PRICE_METHOD
  {
   FTS_ENTRY_PRICE_MARKET = 0,
   FTS_ENTRY_PRICE_ORDER_BLOCK_PROXIMAL,
   FTS_ENTRY_PRICE_ORDER_BLOCK_MIDPOINT,
   FTS_ENTRY_PRICE_ORDER_BLOCK_DISTAL,
   FTS_ENTRY_PRICE_CONFIRMATION_CLOSE,
   FTS_ENTRY_PRICE_CUSTOM_OFFSET
  };

//+------------------------------------------------------------------+
//| Stop-loss calculation method.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_STOP_LOSS_METHOD
  {
   FTS_ENTRY_STOP_LOSS_ORDER_BLOCK_INVALIDATION = 0,
   FTS_ENTRY_STOP_LOSS_ORDER_BLOCK_DISTAL,
   FTS_ENTRY_STOP_LOSS_STRUCTURE_SWING,
   FTS_ENTRY_STOP_LOSS_LIQUIDITY_EXTREME,
   FTS_ENTRY_STOP_LOSS_FIXED_POINTS
  };

//+------------------------------------------------------------------+
//| Take-profit calculation method.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_TAKE_PROFIT_METHOD
  {
   FTS_ENTRY_TAKE_PROFIT_RISK_REWARD = 0,
   FTS_ENTRY_TAKE_PROFIT_LIQUIDITY_TARGET,
   FTS_ENTRY_TAKE_PROFIT_STRUCTURE_TARGET,
   FTS_ENTRY_TAKE_PROFIT_HYBRID
  };

//+------------------------------------------------------------------+
//| Entry quality classification.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_QUALITY
  {
   FTS_ENTRY_QUALITY_NONE = 0,
   FTS_ENTRY_QUALITY_REJECTED,
   FTS_ENTRY_QUALITY_LOW,
   FTS_ENTRY_QUALITY_MODERATE,
   FTS_ENTRY_QUALITY_HIGH,
   FTS_ENTRY_QUALITY_VERY_HIGH,
   FTS_ENTRY_QUALITY_INSTITUTIONAL
  };

//+------------------------------------------------------------------+
//| Entry rejection reason.                                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_REJECTION_REASON
  {
   FTS_ENTRY_REJECTION_NONE = 0,
   FTS_ENTRY_REJECTION_INVALID_INPUT,
   FTS_ENTRY_REJECTION_CONFIRMATION_MISSING,
   FTS_ENTRY_REJECTION_CONFIRMATION_INVALID,
   FTS_ENTRY_REJECTION_CONFIRMATION_NOT_ACTIONABLE,
   FTS_ENTRY_REJECTION_STRUCTURAL_VETO,
   FTS_ENTRY_REJECTION_DIRECTION_DISABLED,
   FTS_ENTRY_REJECTION_ENTRY_PRICE_INVALID,
   FTS_ENTRY_REJECTION_ENTRY_TOO_FAR,
   FTS_ENTRY_REJECTION_STOP_LOSS_INVALID,
   FTS_ENTRY_REJECTION_TAKE_PROFIT_INVALID,
   FTS_ENTRY_REJECTION_RISK_DISTANCE_INVALID,
   FTS_ENTRY_REJECTION_RISK_REWARD_LOW,
   FTS_ENTRY_REJECTION_ORDER_BLOCK_INVALID,
   FTS_ENTRY_REJECTION_DUPLICATE,
   FTS_ENTRY_REJECTION_EXPIRED,
   FTS_ENTRY_REJECTION_SPREAD_UNAVAILABLE,
   FTS_ENTRY_REJECTION_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Entry expiration reason.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_EXPIRATION_REASON
  {
   FTS_ENTRY_EXPIRATION_NONE = 0,
   FTS_ENTRY_EXPIRATION_AGE_BARS,
   FTS_ENTRY_EXPIRATION_CONFIRMATION_CHANGED,
   FTS_ENTRY_EXPIRATION_ORDER_BLOCK_INVALIDATED,
   FTS_ENTRY_EXPIRATION_CONTEXT_CHANGED,
   FTS_ENTRY_EXPIRATION_PRICE_MOVED_AWAY,
   FTS_ENTRY_EXPIRATION_MANUAL
  };

//+------------------------------------------------------------------+
//| One entry rejection record.                                      |
//+------------------------------------------------------------------+
struct SFTSEntryRejection
  {
   ENUM_FTS_ENTRY_REJECTION_REASON reason;

   string                          message;

   double                          penalty;

   bool                            hard_veto;
   bool                            valid;

   //+------------------------------------------------------------------+
   //| Reset rejection.                                                |
   //+------------------------------------------------------------------+
   void Reset()
     {
      reason =
         FTS_ENTRY_REJECTION_NONE;

      message =
         "";

      penalty =
         0.0;

      hard_veto =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Entry-price result.                                              |
//+------------------------------------------------------------------+
struct SFTSEntryPriceResult
  {
   ENUM_FTS_ENTRY_PRICE_METHOD method;

   double                      requested_price;
   double                      calculated_price;
   double                      current_market_price;
   double                      distance_from_market;
   double                      distance_points;
   double                      offset_points;

   bool                        market_entry;
   bool                        pending_entry;
   bool                        normalized;
   bool                        valid;

   string                      explanation;
   string                      error_message;

   //+------------------------------------------------------------------+
   //| Reset entry-price result.                                       |
   //+------------------------------------------------------------------+
   void Reset()
     {
      method =
         FTS_ENTRY_PRICE_MARKET;

      requested_price =
         0.0;

      calculated_price =
         0.0;

      current_market_price =
         0.0;

      distance_from_market =
         0.0;

      distance_points =
         0.0;

      offset_points =
         0.0;

      market_entry =
         false;

      pending_entry =
         false;

      normalized =
         false;

      valid =
         false;

      explanation =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Stop-loss result.                                                |
//+------------------------------------------------------------------+
struct SFTSEntryStopLossResult
  {
   ENUM_FTS_ENTRY_STOP_LOSS_METHOD method;

   double                          structural_level;
   double                          buffer_price;
   double                          buffer_points;
   double                          calculated_price;
   double                          risk_distance;
   double                          risk_points;

   bool                            below_entry;
   bool                            above_entry;
   bool                            structurally_anchored;
   bool                            normalized;
   bool                            valid;

   string                          explanation;
   string                          error_message;

   //+------------------------------------------------------------------+
   //| Reset stop-loss result.                                         |
   //+------------------------------------------------------------------+
   void Reset()
     {
      method =
         FTS_ENTRY_STOP_LOSS_ORDER_BLOCK_INVALIDATION;

      structural_level =
         0.0;

      buffer_price =
         0.0;

      buffer_points =
         0.0;

      calculated_price =
         0.0;

      risk_distance =
         0.0;

      risk_points =
         0.0;

      below_entry =
         false;

      above_entry =
         false;

      structurally_anchored =
         false;

      normalized =
         false;

      valid =
         false;

      explanation =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| One take-profit target.                                          |
//+------------------------------------------------------------------+
struct SFTSEntryTakeProfitTarget
  {
   int                              target_index;

   ENUM_FTS_ENTRY_TAKE_PROFIT_METHOD method;

   double                           target_price;
   double                           reward_distance;
   double                           reward_points;
   double                           risk_reward_ratio;
   double                           close_percentage;

   bool                             enabled;
   bool                             structurally_anchored;
   bool                             normalized;
   bool                             valid;

   string                           explanation;
   string                           error_message;

   //+------------------------------------------------------------------+
   //| Reset target.                                                   |
   //+------------------------------------------------------------------+
   void Reset()
     {
      target_index =
         0;

      method =
         FTS_ENTRY_TAKE_PROFIT_RISK_REWARD;

      target_price =
         0.0;

      reward_distance =
         0.0;

      reward_points =
         0.0;

      risk_reward_ratio =
         0.0;

      close_percentage =
         0.0;

      enabled =
         false;

      structurally_anchored =
         false;

      normalized =
         false;

      valid =
         false;

      explanation =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete take-profit ladder.                                     |
//+------------------------------------------------------------------+
struct SFTSEntryTakeProfitResult
  {
   SFTSEntryTakeProfitTarget targets[
      FTS_MAX_ENTRY_TAKE_PROFITS];

   int                       enabled_target_count;
   int                       valid_target_count;

   double                    minimum_risk_reward;
   double                    maximum_risk_reward;
   double                    total_close_percentage;

   bool                      valid;

   string                    error_message;

   //+------------------------------------------------------------------+
   //| Reset take-profit result.                                       |
   //+------------------------------------------------------------------+
   void Reset()
     {
      for(int i = 0;
          i < FTS_MAX_ENTRY_TAKE_PROFITS;
          i++)
        {
         targets[i].Reset();
         targets[i].target_index =
            i+1;
        }

      enabled_target_count =
         0;

      valid_target_count =
         0;

      minimum_risk_reward =
         0.0;

      maximum_risk_reward =
         0.0;

      total_close_percentage =
         0.0;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Entry risk and reward metrics.                                   |
//+------------------------------------------------------------------+
struct SFTSEntryRiskResult
  {
   double entry_price;
   double stop_loss_price;

   double risk_distance;
   double risk_points;

   double minimum_reward_distance;
   double maximum_reward_distance;

   double minimum_risk_reward;
   double maximum_risk_reward;

   bool   risk_positive;
   bool   minimum_rr_passed;
   bool   valid;

   string error_message;

   //+------------------------------------------------------------------+
   //| Reset risk result.                                              |
   //+------------------------------------------------------------------+
   void Reset()
     {
      entry_price =
         0.0;

      stop_loss_price =
         0.0;

      risk_distance =
         0.0;

      risk_points =
         0.0;

      minimum_reward_distance =
         0.0;

      maximum_reward_distance =
         0.0;

      minimum_risk_reward =
         0.0;

      maximum_risk_reward =
         0.0;

      risk_positive =
         false;

      minimum_rr_passed =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Confirmation evidence retained by the Entry Engine.              |
//+------------------------------------------------------------------+
struct SFTSEntryConfirmationEvidence
  {
   ulong                                confirmation_id;

   ENUM_FTS_CONFIRMATION_DIRECTION      confirmation_direction;
   ENUM_FTS_CONFIRMATION_CONFIDENCE     confidence;

   datetime                             confirmation_time;
   datetime                             evidence_time;

   double                               confirmation_score;
   double                               confirmation_threshold;
   double                               directional_advantage;

   ulong                                order_block_id;
   ulong                                order_block_event_id;
   ulong                                order_block_analysis_cycle_id;
   ulong                                order_block_snapshot_generation;
   string                               order_block_event_fingerprint;

   ulong                                context_analysis_cycle_id;
   ulong                                context_snapshot_generation;
   datetime                             context_closed_bar_time;
   string                               context_fingerprint;
   bool                                 context_committed;
   bool                                 context_current;

   ulong                                fvg_snapshot_id;
   ulong                                fvg_snapshot_generation;
   string                               fvg_snapshot_fingerprint;
   datetime                             fvg_generated_time;
   bool                                 fvg_snapshot_committed;
   bool                                 fvg_snapshot_current;
   bool                                 fvg_snapshot_valid;

   int                                  bullish_fvg_count;
   int                                  bearish_fvg_count;
   int                                  active_fvg_count;
   ulong                                selected_fvg_id;
   string                               selected_fvg_fingerprint;
   ENUM_FTS_FVG_DIRECTION               selected_fvg_direction;
   ENUM_FTS_FVG_STATE                   selected_fvg_state;
   bool                                 selected_fvg_active;
   bool                                 selected_fvg_invalidated;

   bool                                 dealing_range_available;
   bool                                 dealing_range_valid;
   ulong                                dealing_range_id;
   ENUM_FTS_MARKET_CONTEXT_LOCATION     market_context_location;

   bool                                 previous_daily_levels_available;
   bool                                 previous_weekly_levels_available;
   bool                                 previous_monthly_levels_available;
   double                               previous_daily_high;
   double                               previous_daily_low;
   double                               previous_weekly_high;
   double                               previous_weekly_low;
   double                               previous_monthly_high;
   double                               previous_monthly_low;

   bool                                 order_block_committed;
   bool                                 order_block_terminal;
   bool                                 order_block_consumed;
   bool                                 actionable;
   bool                                 structural_veto;
   bool                                 confirmation_valid;
   bool                                 valid;

   string                               summary;
   string                               error_message;

   //+------------------------------------------------------------------+
   //| Reset confirmation evidence.                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      confirmation_id =
         0;

      confirmation_direction =
         FTS_CONFIRMATION_DIRECTION_NONE;

      confidence =
         FTS_CONFIRMATION_CONFIDENCE_NONE;

      confirmation_time =
         0;

      evidence_time =
         0;

      confirmation_score =
         0.0;

      confirmation_threshold =
         0.0;

      directional_advantage =
         0.0;

      order_block_id =
         0;

      order_block_event_id=0;
      order_block_analysis_cycle_id=0;
      order_block_snapshot_generation=0;
      order_block_event_fingerprint="";

      context_analysis_cycle_id=0;
      context_snapshot_generation=0;
      context_closed_bar_time=0;
      context_fingerprint="";
      context_committed=false;
      context_current=false;

      fvg_snapshot_id=0;
      fvg_snapshot_generation=0;
      fvg_snapshot_fingerprint="";
      fvg_generated_time=0;
      fvg_snapshot_committed=false;
      fvg_snapshot_current=false;
      fvg_snapshot_valid=false;

      bullish_fvg_count=0;
      bearish_fvg_count=0;
      active_fvg_count=0;
      selected_fvg_id=0;
      selected_fvg_fingerprint="";
      selected_fvg_direction=FTS_FVG_DIRECTION_NONE;
      selected_fvg_state=FTS_FVG_STATE_UNINITIALIZED;
      selected_fvg_active=false;
      selected_fvg_invalidated=false;

      dealing_range_available=false;
      dealing_range_valid=false;
      dealing_range_id=0;
      market_context_location=FTS_CONTEXT_LOCATION_UNAVAILABLE;

      previous_daily_levels_available=false;
      previous_weekly_levels_available=false;
      previous_monthly_levels_available=false;
      previous_daily_high=0.0;
      previous_daily_low=0.0;
      previous_weekly_high=0.0;
      previous_weekly_low=0.0;
      previous_monthly_high=0.0;
      previous_monthly_low=0.0;

      order_block_committed=false;
      order_block_terminal=false;
      order_block_consumed=false;

      actionable =
         false;

      structural_veto =
         false;

      confirmation_valid =
         false;

      valid =
         false;

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Entry quality breakdown.                                        |
//+------------------------------------------------------------------+
struct SFTSEntryQualityResult
  {
   ENUM_FTS_ENTRY_QUALITY quality;

   double                 confirmation_component;
   double                 location_component;
   double                 stop_component;
   double                 risk_reward_component;
   double                 freshness_component;
   double                 total_penalty;
   double                 raw_score;
   double                 final_score;

   bool                   threshold_passed;
   bool                   valid;

   string                 explanation;
   string                 error_message;

   //+------------------------------------------------------------------+
   //| Reset quality result.                                           |
   //+------------------------------------------------------------------+
   void Reset()
     {
      quality =
         FTS_ENTRY_QUALITY_NONE;

      confirmation_component =
         0.0;

      location_component =
         0.0;

      stop_component =
         0.0;

      risk_reward_component =
         0.0;

      freshness_component =
         0.0;

      total_penalty =
         0.0;

      raw_score =
         0.0;

      final_score =
         0.0;

      threshold_passed =
         false;

      valid =
         false;

      explanation =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete Entry Engine configuration.                             |
//+------------------------------------------------------------------+
struct SFTSEntryEngineConfig
  {
   ENUM_FTS_ENTRY_ORDER_STYLE        order_style;
   ENUM_FTS_ENTRY_PRICE_METHOD       entry_price_method;
   ENUM_FTS_ENTRY_STOP_LOSS_METHOD   stop_loss_method;
   ENUM_FTS_ENTRY_TAKE_PROFIT_METHOD take_profit_method;

   double minimum_confirmation_score;
   double minimum_quality_score;
   double minimum_risk_reward;

   double target_risk_reward[
      FTS_MAX_ENTRY_TAKE_PROFITS];

   double target_close_percentage[
      FTS_MAX_ENTRY_TAKE_PROFITS];

   int    stop_loss_buffer_points;
   int    maximum_entry_distance_points;
   double maximum_entry_distance_atr_multiple;
   int    entry_distance_atr_period;
   int    expiration_bars;
   int    duplicate_lookback_bars;

   int    fixed_stop_loss_points;
   int    custom_entry_offset_points;

   bool   enable_buy_entries;
   bool   enable_sell_entries;

   bool   require_actionable_confirmation;
   bool   require_order_block;
   bool   require_structural_stop;
   bool   reject_structural_veto;
   bool   reject_expired_candidates;
   bool   reject_duplicate_candidates;
   bool   require_all_take_profit_targets;
   bool   normalize_prices;

   bool   publish_events;
   bool   log_candidates;
   bool   log_rejections;
   bool   log_expirations;

   //+------------------------------------------------------------------+
   //| Set production defaults.                                        |
   //+------------------------------------------------------------------+
   void SetDefaults()
     {
      order_style =
         FTS_ENTRY_ORDER_STYLE_LIMIT;

      entry_price_method =
         FTS_ENTRY_PRICE_ORDER_BLOCK_MIDPOINT;

      stop_loss_method =
         FTS_ENTRY_STOP_LOSS_ORDER_BLOCK_INVALIDATION;

      take_profit_method =
         FTS_ENTRY_TAKE_PROFIT_RISK_REWARD;

      minimum_confirmation_score =
         FTS_DEFAULT_ENTRY_MINIMUM_CONFIRMATION_SCORE;

      minimum_quality_score =
         FTS_DEFAULT_ENTRY_MINIMUM_QUALITY_SCORE;

      minimum_risk_reward =
         FTS_DEFAULT_ENTRY_MINIMUM_RISK_REWARD;

      target_risk_reward[0] =
         FTS_DEFAULT_ENTRY_TARGET_1_RR;

      target_risk_reward[1] =
         FTS_DEFAULT_ENTRY_TARGET_2_RR;

      target_risk_reward[2] =
         FTS_DEFAULT_ENTRY_TARGET_3_RR;

      target_close_percentage[0] =
         40.0;

      target_close_percentage[1] =
         35.0;

      target_close_percentage[2] =
         25.0;

      stop_loss_buffer_points =
         FTS_DEFAULT_ENTRY_STOP_BUFFER_POINTS;

      maximum_entry_distance_points =
         FTS_DEFAULT_ENTRY_MAX_DISTANCE_POINTS;

      maximum_entry_distance_atr_multiple =
         FTS_DEFAULT_ENTRY_MAX_DISTANCE_ATR_MULTIPLE;

      entry_distance_atr_period =
         FTS_DEFAULT_ENTRY_DISTANCE_ATR_PERIOD;

      expiration_bars =
         FTS_DEFAULT_ENTRY_EXPIRATION_BARS;

      duplicate_lookback_bars =
         FTS_DEFAULT_ENTRY_DUPLICATE_LOOKBACK_BARS;

      fixed_stop_loss_points =
         100;

      custom_entry_offset_points =
         0;

      enable_buy_entries =
         true;

      enable_sell_entries =
         true;

      require_actionable_confirmation =
         true;

      require_order_block =
         true;

      require_structural_stop =
         true;

      reject_structural_veto =
         true;

      reject_expired_candidates =
         true;

      reject_duplicate_candidates =
         true;

      require_all_take_profit_targets =
         true;

      normalize_prices =
         true;

      publish_events =
         true;

      log_candidates =
         true;

      log_rejections =
         true;

      log_expirations =
         true;
     }

   //+------------------------------------------------------------------+
   //| Validate configuration.                                         |
   //+------------------------------------------------------------------+
   bool Validate(
      string &error_message)
     {
      error_message =
         "";

      if(order_style !=
            FTS_ENTRY_ORDER_STYLE_MARKET &&
         order_style !=
            FTS_ENTRY_ORDER_STYLE_LIMIT &&
         order_style !=
            FTS_ENTRY_ORDER_STYLE_STOP)
        {
         error_message =
            "Entry order style is invalid.";

         return(false);
        }

      if(entry_price_method <
            FTS_ENTRY_PRICE_MARKET ||
         entry_price_method >
            FTS_ENTRY_PRICE_CUSTOM_OFFSET)
        {
         error_message =
            "Entry-price method is invalid.";

         return(false);
        }

      if(stop_loss_method <
            FTS_ENTRY_STOP_LOSS_ORDER_BLOCK_INVALIDATION ||
         stop_loss_method >
            FTS_ENTRY_STOP_LOSS_FIXED_POINTS)
        {
         error_message =
            "Stop-loss method is invalid.";

         return(false);
        }

      if(take_profit_method <
            FTS_ENTRY_TAKE_PROFIT_RISK_REWARD ||
         take_profit_method >
            FTS_ENTRY_TAKE_PROFIT_HYBRID)
        {
         error_message =
            "Take-profit method is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            minimum_confirmation_score) ||
         minimum_confirmation_score <
            FTS_ENTRY_SCORE_MIN ||
         minimum_confirmation_score >
            FTS_ENTRY_SCORE_MAX)
        {
         error_message =
            "Minimum confirmation score is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            minimum_quality_score) ||
         minimum_quality_score <
            FTS_ENTRY_SCORE_MIN ||
         minimum_quality_score >
            FTS_ENTRY_SCORE_MAX)
        {
         error_message =
            "Minimum entry-quality score is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            minimum_risk_reward) ||
         minimum_risk_reward <= 0.0)
        {
         error_message =
            "Minimum risk-to-reward ratio must be positive.";

         return(false);
        }

      double close_percentage_total =
         0.0;

      double previous_target_rr =
         0.0;

      for(int i = 0;
          i < FTS_MAX_ENTRY_TAKE_PROFITS;
          i++)
        {
         if(!MathIsValidNumber(
               target_risk_reward[i]) ||
            target_risk_reward[i] <= 0.0)
           {
            error_message =
               StringFormat(
                  "Take-profit risk-to-reward target %d is invalid.",
                  i+1);

            return(false);
           }

         if(i > 0 &&
            target_risk_reward[i] <=
               previous_target_rr)
           {
            error_message =
               "Take-profit risk-to-reward targets must increase monotonically.";

            return(false);
           }

         if(!MathIsValidNumber(
               target_close_percentage[i]) ||
            target_close_percentage[i] <= 0.0 ||
            target_close_percentage[i] > 100.0)
           {
            error_message =
               StringFormat(
                  "Take-profit close percentage %d is invalid.",
                  i+1);

            return(false);
           }

         previous_target_rr =
            target_risk_reward[i];

         close_percentage_total +=
            target_close_percentage[i];
        }

      if(MathAbs(
            close_percentage_total-
            100.0) >
         0.000001)
        {
         error_message =
            StringFormat(
               "Take-profit close percentages must total 100. Actual=%.6f.",
               close_percentage_total);

         return(false);
        }

      if(stop_loss_buffer_points < 0)
        {
         error_message =
            "Stop-loss buffer points cannot be negative.";

         return(false);
        }

      if(maximum_entry_distance_points < 1)
        {
         error_message =
            "Maximum entry distance must be at least one point.";

         return(false);
        }

      if(maximum_entry_distance_atr_multiple < 0.0)
        {
         error_message =
            "Maximum entry distance ATR multiple cannot be negative.";

         return(false);
        }

      if(maximum_entry_distance_atr_multiple > 0.0 &&
         entry_distance_atr_period < 1)
        {
         error_message =
            "Entry distance ATR period must be at least one bar when the ATR multiple is enabled.";

         return(false);
        }

      if(expiration_bars < 1)
        {
         error_message =
            "Entry expiration must be at least one bar.";

         return(false);
        }

      if(duplicate_lookback_bars < 1)
        {
         error_message =
            "Duplicate lookback must be at least one bar.";

         return(false);
        }

      // REM-P12-001: duplicate_lookback_bars must never be shorter than expiration_bars, or a
      // still-ACTIVE (not yet expired) candidate can age past the duplicate-lookback window while
      // still live, letting CFTSEntryDuplicateDetector::IsComparable() silently exclude it and an
      // exact duplicate go undetected. See docs/entry-lifecycle-certification/remediation-register.md.
      if(duplicate_lookback_bars <
         expiration_bars)
        {
         error_message =
            "Duplicate lookback must be at least as long as the expiration window.";

         return(false);
        }

      if(stop_loss_method ==
            FTS_ENTRY_STOP_LOSS_FIXED_POINTS &&
         fixed_stop_loss_points < 1)
        {
         error_message =
            "Fixed stop-loss points must be positive.";

         return(false);
        }

      if(!enable_buy_entries &&
         !enable_sell_entries)
        {
         error_message =
            "At least one Entry direction must be enabled.";

         return(false);
        }

      if(require_structural_stop &&
         stop_loss_method ==
            FTS_ENTRY_STOP_LOSS_FIXED_POINTS)
        {
         error_message =
            "A fixed stop loss cannot satisfy the structural-stop requirement.";

         return(false);
        }

      if(order_style ==
            FTS_ENTRY_ORDER_STYLE_MARKET &&
         entry_price_method !=
            FTS_ENTRY_PRICE_MARKET &&
         entry_price_method !=
            FTS_ENTRY_PRICE_CONFIRMATION_CLOSE)
        {
         error_message =
            "Market order style requires a market or confirmation-close entry method.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Complete persistent entry candidate.                             |
//+------------------------------------------------------------------+
struct SFTSEntryCandidate
  {
   ulong                            candidate_id;

   string                           symbol;
   ENUM_TIMEFRAMES                  timeframe;

   ENUM_FTS_ENTRY_DIRECTION         direction;
   ENUM_FTS_ENTRY_ORDER_STYLE       order_style;
   ENUM_FTS_ENTRY_CANDIDATE_STATE   state;
   ENUM_FTS_ENTRY_QUALITY           quality;

   SFTSEntryConfirmationEvidence    confirmation;
   SFTSEntryPriceResult             entry_price;
   SFTSEntryStopLossResult          stop_loss;
   SFTSEntryTakeProfitResult        take_profit;
   SFTSEntryRiskResult              risk;
   SFTSEntryQualityResult           quality_result;

   SFTSEntryRejection               rejections[];

   datetime                         creation_time;
   datetime                         evidence_time;
   datetime                         activation_time;
   datetime                         expiration_time;
   datetime                         last_update_time;

   int                              creation_bar_shift;
   int                              age_bars;
   int                              expiration_bars;
   int                              rejection_count;
   int                              hard_veto_count;

   ENUM_FTS_ENTRY_EXPIRATION_REASON expiration_reason;

   bool                             buy_candidate;
   bool                             sell_candidate;
   bool                             active;
   bool                             actionable;
   bool                             duplicate;
   bool                             expired;
   bool                             rejected;
   bool                             risk_engine_approved;
   bool                             valid;

   string                           summary;
   string                           error_message;

   //+------------------------------------------------------------------+
   //| Reset candidate.                                                |
   //+------------------------------------------------------------------+
   void Reset()
     {
      candidate_id =
         0;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      direction =
         FTS_ENTRY_DIRECTION_NONE;

      order_style =
         FTS_ENTRY_ORDER_STYLE_LIMIT;

      state =
         FTS_ENTRY_CANDIDATE_UNINITIALIZED;

      quality =
         FTS_ENTRY_QUALITY_NONE;

      confirmation.Reset();
      entry_price.Reset();
      stop_loss.Reset();
      take_profit.Reset();
      risk.Reset();
      quality_result.Reset();

      ArrayFree(
         rejections);

      creation_time =
         0;

      evidence_time =
         0;

      activation_time =
         0;

      expiration_time =
         0;

      last_update_time =
         0;

      creation_bar_shift =
         0;

      age_bars =
         0;

      expiration_bars =
         0;

      rejection_count =
         0;

      hard_veto_count =
         0;

      expiration_reason =
         FTS_ENTRY_EXPIRATION_NONE;

      buy_candidate =
         false;

      sell_candidate =
         false;

      active =
         false;

      actionable =
         false;

      duplicate =
         false;

      expired =
         false;

      rejected =
         false;

      risk_engine_approved =
         false;

      valid =
         false;

      summary =
         "";

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether candidate may be considered by Risk Engine.      |
   //+------------------------------------------------------------------+
   bool IsRiskEligible()
     {
      return(
         valid &&
         actionable &&
         active &&
         !duplicate &&
         !expired &&
         !rejected &&
         hard_veto_count == 0 &&
         confirmation.actionable &&
         !confirmation.structural_veto &&
         confirmation.order_block_id != 0 &&
         confirmation.order_block_event_id != 0 &&
         confirmation.order_block_analysis_cycle_id != 0 &&
         confirmation.order_block_snapshot_generation != 0 &&
         StringLen(confirmation.order_block_event_fingerprint)>0 &&
         confirmation.order_block_committed &&
         confirmation.context_analysis_cycle_id != 0 &&
         confirmation.context_snapshot_generation != 0 &&
         confirmation.context_closed_bar_time > 0 &&
         StringLen(confirmation.context_fingerprint)>0 &&
         confirmation.context_committed &&
         confirmation.context_current &&
         confirmation.order_block_analysis_cycle_id ==
            confirmation.context_analysis_cycle_id &&
         confirmation.order_block_snapshot_generation ==
            confirmation.context_snapshot_generation &&
         (!confirmation.dealing_range_available ||
          confirmation.dealing_range_valid) &&
         (confirmation.active_fvg_count<=0 ||
          (confirmation.selected_fvg_active &&
           !confirmation.selected_fvg_invalidated)) &&
         !confirmation.order_block_terminal &&
         !confirmation.order_block_consumed &&
         (buy_candidate ||
          sell_candidate));
     }

   //+------------------------------------------------------------------+
   //| Return whether candidate is BUY.                                |
   //+------------------------------------------------------------------+
   bool IsBuy()
     {
      return(
         IsRiskEligible() &&
         direction ==
            FTS_ENTRY_BUY &&
         buy_candidate &&
         !sell_candidate);
     }

   //+------------------------------------------------------------------+
   //| Return whether candidate is SELL.                               |
   //+------------------------------------------------------------------+
   bool IsSell()
     {
      return(
         IsRiskEligible() &&
         direction ==
            FTS_ENTRY_SELL &&
         sell_candidate &&
         !buy_candidate);
     }
  };

//+------------------------------------------------------------------+
//| Entry Engine cumulative statistics.                             |
//+------------------------------------------------------------------+
struct SFTSEntryStatistics
  {
   ulong evaluation_attempts;
   ulong successful_evaluations;
   ulong failed_evaluations;

   ulong candidates_created;
   ulong buy_candidates;
   ulong sell_candidates;
   ulong rejected_candidates;
   ulong expired_candidates;
   ulong duplicate_candidates;
   ulong risk_eligible_candidates;

   ulong confirmation_rejections;
   ulong structural_veto_rejections;
   ulong entry_price_rejections;
   ulong stop_loss_rejections;
   ulong take_profit_rejections;
   ulong risk_reward_rejections;
   ulong expiration_rejections;
   ulong duplicate_rejections;

   ulong published_candidate_events;
   ulong published_rejection_events;
   ulong publication_failures;

   datetime initialization_time;
   datetime last_evaluation_time;
   datetime last_success_time;
   datetime last_failure_time;
   datetime last_candidate_time;
   datetime last_buy_candidate_time;
   datetime last_sell_candidate_time;
   datetime last_rejection_time;

   double highest_quality_score;
   double lowest_quality_score;
   double cumulative_quality_score;

   string last_error;

   //+------------------------------------------------------------------+
   //| Reset statistics.                                               |
   //+------------------------------------------------------------------+
   void Reset()
     {
      evaluation_attempts =
         0;

      successful_evaluations =
         0;

      failed_evaluations =
         0;

      candidates_created =
         0;

      buy_candidates =
         0;

      sell_candidates =
         0;

      rejected_candidates =
         0;

      expired_candidates =
         0;

      duplicate_candidates =
         0;

      risk_eligible_candidates =
         0;

      confirmation_rejections =
         0;

      structural_veto_rejections =
         0;

      entry_price_rejections =
         0;

      stop_loss_rejections =
         0;

      take_profit_rejections =
         0;

      risk_reward_rejections =
         0;

      expiration_rejections =
         0;

      duplicate_rejections =
         0;

      published_candidate_events =
         0;

      published_rejection_events =
         0;

      publication_failures =
         0;

      initialization_time =
         0;

      last_evaluation_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      last_candidate_time =
         0;

      last_buy_candidate_time =
         0;

      last_sell_candidate_time =
         0;

      last_rejection_time =
         0;

      highest_quality_score =
         0.0;

      lowest_quality_score =
         0.0;

      cumulative_quality_score =
         0.0;

      last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return average quality score.                                   |
   //+------------------------------------------------------------------+
   double AverageQualityScore()
     {
      if(candidates_created == 0)
         return(0.0);

      return(
         cumulative_quality_score/
         (double)candidates_created);
     }
  };

//+------------------------------------------------------------------+
//| Public Entry Engine snapshot.                                    |
//+------------------------------------------------------------------+
struct SFTSEntryEngineSnapshot
  {
   string                         symbol;
   ENUM_TIMEFRAMES                timeframe;

   ENUM_FTS_ENTRY_ENGINE_STATE    state;
   ENUM_FTS_ENTRY_DIRECTION       latest_direction;
   ENUM_FTS_ENTRY_QUALITY         latest_quality;

   ulong                          evaluation_cycle;
   ulong                          candidate_count;

   datetime                       initialization_time;
   datetime                       last_evaluation_time;
   datetime                       last_success_time;
   datetime                       last_failure_time;
   datetime                       latest_candidate_time;

   double                         latest_entry_price;
   double                         latest_stop_loss;
   double                         latest_quality_score;
   double                         latest_minimum_risk_reward;

   bool                           has_latest_candidate;
   bool                           latest_candidate_actionable;
   bool                           latest_candidate_risk_eligible;
   bool                           configured;
   bool                           initialized;
   bool                           running;
   bool                           operational;
   bool                           valid;

   string                         last_error;

   //+------------------------------------------------------------------+
   //| Reset snapshot.                                                 |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      state =
         FTS_ENTRY_ENGINE_UNINITIALIZED;

      latest_direction =
         FTS_ENTRY_DIRECTION_NONE;

      latest_quality =
         FTS_ENTRY_QUALITY_NONE;

      evaluation_cycle =
         0;

      candidate_count =
         0;

      initialization_time =
         0;

      last_evaluation_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      latest_candidate_time =
         0;

      latest_entry_price =
         0.0;

      latest_stop_loss =
         0.0;

      latest_quality_score =
         0.0;

      latest_minimum_risk_reward =
         0.0;

      has_latest_candidate =
         false;

      latest_candidate_actionable =
         false;

      latest_candidate_risk_eligible =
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
//| Convert Entry direction to text.                                 |
//+------------------------------------------------------------------+
string FTSEntryDirectionToString(
   const ENUM_FTS_ENTRY_DIRECTION direction)
  {
   switch(direction)
     {
      case FTS_ENTRY_DIRECTION_NONE:
         return("NONE");

      case FTS_ENTRY_BUY:
         return("BUY");

      case FTS_ENTRY_SELL:
         return("SELL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert candidate state to text.                                 |
//+------------------------------------------------------------------+
string FTSEntryCandidateStateToString(
   const ENUM_FTS_ENTRY_CANDIDATE_STATE state)
  {
   switch(state)
     {
      case FTS_ENTRY_CANDIDATE_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_ENTRY_CANDIDATE_CREATED:
         return("CREATED");

      case FTS_ENTRY_CANDIDATE_VALIDATED:
         return("VALIDATED");

      case FTS_ENTRY_CANDIDATE_ACTIVE:
         return("ACTIVE");

      case FTS_ENTRY_CANDIDATE_REJECTED:
         return("REJECTED");

      case FTS_ENTRY_CANDIDATE_EXPIRED:
         return("EXPIRED");

      case FTS_ENTRY_CANDIDATE_CANCELLED:
         return("CANCELLED");

      case FTS_ENTRY_CANDIDATE_CONSUMED:
         return("CONSUMED");

      case FTS_ENTRY_CANDIDATE_ARCHIVED:
         return("ARCHIVED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Entry quality to text.                                   |
//+------------------------------------------------------------------+
string FTSEntryQualityToString(
   const ENUM_FTS_ENTRY_QUALITY quality)
  {
   switch(quality)
     {
      case FTS_ENTRY_QUALITY_NONE:
         return("NONE");

      case FTS_ENTRY_QUALITY_REJECTED:
         return("REJECTED");

      case FTS_ENTRY_QUALITY_LOW:
         return("LOW");

      case FTS_ENTRY_QUALITY_MODERATE:
         return("MODERATE");

      case FTS_ENTRY_QUALITY_HIGH:
         return("HIGH");

      case FTS_ENTRY_QUALITY_VERY_HIGH:
         return("VERY_HIGH");

      case FTS_ENTRY_QUALITY_INSTITUTIONAL:
         return("INSTITUTIONAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Entry Engine state to text.                              |
//+------------------------------------------------------------------+
string FTSEntryEngineStateToString(
   const ENUM_FTS_ENTRY_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_ENTRY_ENGINE_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_ENTRY_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_ENTRY_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_ENTRY_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_ENTRY_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_ENTRY_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_ENTRY_ENGINE_FAILED:
         return("FAILED");

      case FTS_ENTRY_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert rejection reason to text.                               |
//+------------------------------------------------------------------+
string FTSEntryRejectionReasonToString(
   const ENUM_FTS_ENTRY_REJECTION_REASON reason)
  {
   switch(reason)
     {
      case FTS_ENTRY_REJECTION_NONE:
         return("NONE");

      case FTS_ENTRY_REJECTION_INVALID_INPUT:
         return("INVALID_INPUT");

      case FTS_ENTRY_REJECTION_CONFIRMATION_MISSING:
         return("CONFIRMATION_MISSING");

      case FTS_ENTRY_REJECTION_CONFIRMATION_INVALID:
         return("CONFIRMATION_INVALID");

      case FTS_ENTRY_REJECTION_CONFIRMATION_NOT_ACTIONABLE:
         return("CONFIRMATION_NOT_ACTIONABLE");

      case FTS_ENTRY_REJECTION_STRUCTURAL_VETO:
         return("STRUCTURAL_VETO");

      case FTS_ENTRY_REJECTION_DIRECTION_DISABLED:
         return("DIRECTION_DISABLED");

      case FTS_ENTRY_REJECTION_ENTRY_PRICE_INVALID:
         return("ENTRY_PRICE_INVALID");

      case FTS_ENTRY_REJECTION_ENTRY_TOO_FAR:
         return("ENTRY_TOO_FAR");

      case FTS_ENTRY_REJECTION_STOP_LOSS_INVALID:
         return("STOP_LOSS_INVALID");

      case FTS_ENTRY_REJECTION_TAKE_PROFIT_INVALID:
         return("TAKE_PROFIT_INVALID");

      case FTS_ENTRY_REJECTION_RISK_DISTANCE_INVALID:
         return("RISK_DISTANCE_INVALID");

      case FTS_ENTRY_REJECTION_RISK_REWARD_LOW:
         return("RISK_REWARD_LOW");

      case FTS_ENTRY_REJECTION_ORDER_BLOCK_INVALID:
         return("ORDER_BLOCK_INVALID");

      case FTS_ENTRY_REJECTION_DUPLICATE:
         return("DUPLICATE");

      case FTS_ENTRY_REJECTION_EXPIRED:
         return("EXPIRED");

      case FTS_ENTRY_REJECTION_SPREAD_UNAVAILABLE:
         return("SPREAD_UNAVAILABLE");

      case FTS_ENTRY_REJECTION_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Resolve Entry quality from score.                                |
//+------------------------------------------------------------------+
ENUM_FTS_ENTRY_QUALITY FTSResolveEntryQuality(
   const double score,
   const bool   rejected)
  {
   if(rejected)
      return(
         FTS_ENTRY_QUALITY_REJECTED);

   if(score >= 95.0)
      return(
         FTS_ENTRY_QUALITY_INSTITUTIONAL);

   if(score >= 85.0)
      return(
         FTS_ENTRY_QUALITY_VERY_HIGH);

   if(score >= 75.0)
      return(
         FTS_ENTRY_QUALITY_HIGH);

   if(score >= 60.0)
      return(
         FTS_ENTRY_QUALITY_MODERATE);

   return(
      FTS_ENTRY_QUALITY_LOW);
  }

//+------------------------------------------------------------------+
//| Validate one rejection record.                                   |
//+------------------------------------------------------------------+
bool FTSValidateEntryRejection(
   SFTSEntryRejection &rejection,
   string             &error_message)
  {
   error_message =
      "";

   if(!rejection.valid)
     {
      error_message =
         "Entry rejection is not marked valid.";

      return(false);
     }

   if(rejection.reason ==
      FTS_ENTRY_REJECTION_NONE)
     {
      error_message =
         "Entry rejection reason is undefined.";

      return(false);
     }

   if(StringLen(
         rejection.message) == 0)
     {
      error_message =
         "Entry rejection message is empty.";

      return(false);
     }

   if(!MathIsValidNumber(
         rejection.penalty) ||
      rejection.penalty < 0.0 ||
      rejection.penalty >
         FTS_ENTRY_SCORE_MAX)
     {
      error_message =
         "Entry rejection penalty is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate entry-price result.                                     |
//+------------------------------------------------------------------+
bool FTSValidateEntryPriceResult(
   SFTSEntryPriceResult &price_result,
   string               &error_message)
  {
   error_message =
      "";

   if(!price_result.valid)
     {
      error_message =
         "Entry-price result is not marked valid.";

      return(false);
     }

   if(!MathIsValidNumber(
         price_result.calculated_price) ||
      price_result.calculated_price <= 0.0)
     {
      error_message =
         "Calculated Entry price is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         price_result.current_market_price) ||
      price_result.current_market_price <= 0.0)
     {
      error_message =
         "Entry market price is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         price_result.distance_from_market) ||
      !MathIsValidNumber(
         price_result.distance_points) ||
      price_result.distance_from_market < 0.0 ||
      price_result.distance_points < 0.0)
     {
      error_message =
         "Entry distance from market is invalid.";

      return(false);
     }

   if(price_result.market_entry ==
      price_result.pending_entry)
     {
      error_message =
         "Entry-price result must be either market or pending.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate stop-loss result.                                       |
//+------------------------------------------------------------------+
bool FTSValidateEntryStopLossResult(
   SFTSEntryStopLossResult &stop_result,
   string                  &error_message)
  {
   error_message =
      "";

   if(!stop_result.valid)
     {
      error_message =
         "Entry stop-loss result is not marked valid.";

      return(false);
     }

   if(!MathIsValidNumber(
         stop_result.calculated_price) ||
      stop_result.calculated_price <= 0.0)
     {
      error_message =
         "Calculated stop-loss price is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         stop_result.risk_distance) ||
      !MathIsValidNumber(
         stop_result.risk_points) ||
      stop_result.risk_distance <= 0.0 ||
      stop_result.risk_points <= 0.0)
     {
      error_message =
         "Stop-loss risk distance is invalid.";

      return(false);
     }

   if(stop_result.below_entry ==
      stop_result.above_entry)
     {
      error_message =
         "Stop loss must lie on exactly one side of Entry.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one take-profit target.                                 |
//+------------------------------------------------------------------+
bool FTSValidateEntryTakeProfitTarget(
   SFTSEntryTakeProfitTarget &target,
   string                    &error_message)
  {
   error_message =
      "";

   if(!target.enabled)
      return(true);

   if(!target.valid)
     {
      error_message =
         "Enabled take-profit target is not marked valid.";

      return(false);
     }

   if(target.target_index < 1 ||
      target.target_index >
         FTS_MAX_ENTRY_TAKE_PROFITS)
     {
      error_message =
         "Take-profit target index is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         target.target_price) ||
      target.target_price <= 0.0 ||
      !MathIsValidNumber(
         target.reward_distance) ||
      target.reward_distance <= 0.0 ||
      !MathIsValidNumber(
         target.reward_points) ||
      target.reward_points <= 0.0 ||
      !MathIsValidNumber(
         target.risk_reward_ratio) ||
      target.risk_reward_ratio <= 0.0)
     {
      error_message =
         "Take-profit target geometry is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         target.close_percentage) ||
      target.close_percentage <= 0.0 ||
      target.close_percentage > 100.0)
     {
      error_message =
         "Take-profit close percentage is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate take-profit ladder.                                     |
//+------------------------------------------------------------------+
bool FTSValidateEntryTakeProfitResult(
   SFTSEntryTakeProfitResult &take_profit,
   string                    &error_message)
  {
   error_message =
      "";

   if(!take_profit.valid)
     {
      error_message =
         "Entry take-profit result is not marked valid.";

      return(false);
     }

   if(take_profit.enabled_target_count < 1 ||
      take_profit.enabled_target_count >
         FTS_MAX_ENTRY_TAKE_PROFITS ||
      take_profit.valid_target_count !=
         take_profit.enabled_target_count)
     {
      error_message =
         "Take-profit target counters are invalid.";

      return(false);
     }

   int calculated_enabled_count =
      0;

   double calculated_close_percentage =
      0.0;

   double previous_target_price =
      0.0;

   for(int i = 0;
       i < FTS_MAX_ENTRY_TAKE_PROFITS;
       i++)
     {
      string target_error =
         "";

      if(!FTSValidateEntryTakeProfitTarget(
            take_profit.targets[i],
            target_error))
        {
         error_message =
            StringFormat(
               "Take-profit target %d is invalid: %s",
               i+1,
               target_error);

         return(false);
        }

      if(!take_profit.targets[i].enabled)
         continue;

      calculated_enabled_count++;

      calculated_close_percentage +=
         take_profit.targets[i].close_percentage;

      if(previous_target_price > 0.0 &&
         take_profit.targets[i].target_price ==
            previous_target_price)
        {
         error_message =
            "Enabled take-profit targets cannot share the same price.";

         return(false);
        }

      previous_target_price =
         take_profit.targets[i].target_price;
     }

   if(calculated_enabled_count !=
      take_profit.enabled_target_count)
     {
      error_message =
         "Take-profit enabled-target count is inconsistent.";

      return(false);
     }

   if(MathAbs(
         calculated_close_percentage-
         take_profit.total_close_percentage) >
      0.000001)
     {
      error_message =
         "Take-profit close-percentage total is inconsistent.";

      return(false);
     }

   if(MathAbs(
         take_profit.total_close_percentage-
         100.0) >
      0.000001)
     {
      error_message =
         "Enabled take-profit close percentages must total 100.";

      return(false);
     }

   if(take_profit.minimum_risk_reward <= 0.0 ||
      take_profit.maximum_risk_reward <
         take_profit.minimum_risk_reward)
     {
      error_message =
         "Take-profit risk-to-reward range is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Entry risk result.                                      |
//+------------------------------------------------------------------+
bool FTSValidateEntryRiskResult(
   SFTSEntryRiskResult &risk,
   string              &error_message)
  {
   error_message =
      "";

   if(!risk.valid)
     {
      error_message =
         "Entry risk result is not marked valid.";

      return(false);
     }

   if(!MathIsValidNumber(
         risk.entry_price) ||
      risk.entry_price <= 0.0 ||
      !MathIsValidNumber(
         risk.stop_loss_price) ||
      risk.stop_loss_price <= 0.0)
     {
      error_message =
         "Entry risk prices are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         risk.risk_distance) ||
      risk.risk_distance <= 0.0 ||
      !MathIsValidNumber(
         risk.risk_points) ||
      risk.risk_points <= 0.0)
     {
      error_message =
         "Entry risk distance is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         risk.minimum_risk_reward) ||
      !MathIsValidNumber(
         risk.maximum_risk_reward) ||
      risk.minimum_risk_reward <= 0.0 ||
      risk.maximum_risk_reward <
         risk.minimum_risk_reward)
     {
      error_message =
         "Entry risk-to-reward range is invalid.";

      return(false);
     }

   if(!risk.risk_positive)
     {
      error_message =
         "Entry risk is not positive.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate retained Confirmation evidence.                         |
//+------------------------------------------------------------------+
bool FTSValidateEntryConfirmationEvidence(
   SFTSEntryConfirmationEvidence &evidence,
   string                        &error_message)
  {
   error_message =
      "";

   if(!evidence.valid)
     {
      error_message =
         "Entry Confirmation evidence is not marked valid.";

      return(false);
     }

   if(evidence.confirmation_id == 0)
     {
      error_message =
         "Entry Confirmation identifier is invalid.";

      return(false);
     }

   if(evidence.confirmation_direction !=
         FTS_CONFIRMATION_BUY &&
      evidence.confirmation_direction !=
         FTS_CONFIRMATION_SELL)
     {
      error_message =
         "Entry Confirmation direction must be BUY or SELL.";

      return(false);
     }

   if(evidence.confirmation_time <= 0 ||
      evidence.evidence_time <= 0)
     {
      error_message =
         "Entry Confirmation timestamps are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         evidence.confirmation_score) ||
      evidence.confirmation_score <
         FTS_CONFIRMATION_SCORE_MIN ||
      evidence.confirmation_score >
         FTS_CONFIRMATION_SCORE_MAX ||
      !MathIsValidNumber(
         evidence.confirmation_threshold) ||
      evidence.confirmation_threshold <
         FTS_CONFIRMATION_SCORE_MIN ||
      evidence.confirmation_threshold >
         FTS_CONFIRMATION_SCORE_MAX)
     {
      error_message =
         "Entry Confirmation score or threshold is invalid.";

      return(false);
     }

   if(evidence.actionable &&
      (!evidence.confirmation_valid ||
       evidence.structural_veto ||
       evidence.confirmation_score <
          evidence.confirmation_threshold))
     {
      error_message =
         "Actionable Entry Confirmation evidence violates safety constraints.";

      return(false);
     }

   if(evidence.order_block_id==0 ||
      evidence.order_block_event_id==0 ||
      evidence.order_block_analysis_cycle_id==0 ||
      evidence.order_block_snapshot_generation==0 ||
      StringLen(evidence.order_block_event_fingerprint)==0)
     {
      error_message=
         "Entry Confirmation evidence lacks immutable committed Order Block provenance.";
      return(false);
     }

   if(!evidence.order_block_committed ||
      evidence.order_block_terminal ||
      evidence.order_block_consumed)
     {
      error_message=
         "Entry Confirmation evidence references an unavailable Order Block lifecycle state.";
      return(false);
     }

   if(!evidence.context_committed ||
      !evidence.context_current ||
      evidence.context_analysis_cycle_id==0 ||
      evidence.context_snapshot_generation==0 ||
      evidence.context_closed_bar_time<=0 ||
      StringLen(evidence.context_fingerprint)==0)
     {
      error_message=
         "Entry Confirmation evidence lacks current committed Part 6G context.";
      return(false);
     }

   if(evidence.order_block_analysis_cycle_id !=
         evidence.context_analysis_cycle_id ||
      evidence.order_block_snapshot_generation !=
         evidence.context_snapshot_generation)
     {
      error_message=
         "Entry Confirmation evidence mixes Order Block and context analytical identities.";
      return(false);
     }

   if(evidence.fvg_snapshot_id==0 ||
      evidence.fvg_snapshot_generation==0 ||
      StringLen(evidence.fvg_snapshot_fingerprint)==0 ||
      evidence.fvg_generated_time<=0 ||
      !evidence.fvg_snapshot_committed ||
      !evidence.fvg_snapshot_current ||
      !evidence.fvg_snapshot_valid)
     {
      error_message=
         "Entry Confirmation evidence lacks committed FVG snapshot provenance.";
      return(false);
     }

   if(evidence.active_fvg_count>0)
     {
      if(evidence.selected_fvg_id==0 ||
         StringLen(evidence.selected_fvg_fingerprint)==0 ||
         !evidence.selected_fvg_active ||
         evidence.selected_fvg_invalidated ||
         evidence.selected_fvg_state==FTS_FVG_STATE_FILLED ||
         evidence.selected_fvg_state==FTS_FVG_STATE_INVALIDATED ||
         evidence.selected_fvg_state==FTS_FVG_STATE_EXPIRED)
        {
         error_message=
            "Entry Confirmation evidence references a terminal or invalid FVG.";
         return(false);
        }

      if(evidence.confirmation_direction==FTS_CONFIRMATION_BUY &&
         evidence.selected_fvg_direction!=FTS_FVG_BULLISH)
        {
         error_message=
            "BUY Entry evidence conflicts with selected FVG direction.";
         return(false);
        }

      if(evidence.confirmation_direction==FTS_CONFIRMATION_SELL &&
         evidence.selected_fvg_direction!=FTS_FVG_BEARISH)
        {
         error_message=
            "SELL Entry evidence conflicts with selected FVG direction.";
         return(false);
        }
     }

   if(evidence.dealing_range_available &&
      (!evidence.dealing_range_valid ||
       evidence.dealing_range_id==0 ||
       evidence.market_context_location==
          FTS_CONTEXT_LOCATION_UNAVAILABLE))
     {
      error_message=
         "Entry Confirmation evidence contains invalid premium/discount context.";
      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Entry quality result.                                   |
//+------------------------------------------------------------------+
bool FTSValidateEntryQualityResult(
   SFTSEntryQualityResult &quality_result,
   string                 &error_message)
  {
   error_message =
      "";

   if(!quality_result.valid)
     {
      error_message =
         "Entry quality result is not marked valid.";

      return(false);
     }

   if(!MathIsValidNumber(
         quality_result.final_score) ||
      quality_result.final_score <
         FTS_ENTRY_SCORE_MIN ||
      quality_result.final_score >
         FTS_ENTRY_SCORE_MAX)
     {
      error_message =
         "Entry quality score is invalid.";

      return(false);
     }

   if(quality_result.quality ==
      FTS_ENTRY_QUALITY_NONE)
     {
      error_message =
         "Entry quality classification is undefined.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable Entry Candidate text.                            |
//+------------------------------------------------------------------+
string FTSEntryCandidateToString(
   SFTSEntryCandidate &candidate)
  {
   return(
      StringFormat(
         "id=%I64u symbol=%s timeframe=%s direction=%s state=%s "
         "quality=%s quality_score=%.2f entry=%.10f stop=%.10f "
         "minimum_rr=%.2f maximum_rr=%.2f age_bars=%d "
         "rejections=%d vetoes=%d active=%s actionable=%s "
         "risk_eligible=%s duplicate=%s expired=%s rejected=%s "
         "risk_approved=%s valid=%s",
         candidate.candidate_id,
         candidate.symbol,
         EnumToString(
            candidate.timeframe),
         FTSEntryDirectionToString(
            candidate.direction),
         FTSEntryCandidateStateToString(
            candidate.state),
         FTSEntryQualityToString(
            candidate.quality),
         candidate.quality_result.final_score,
         candidate.entry_price.calculated_price,
         candidate.stop_loss.calculated_price,
         candidate.risk.minimum_risk_reward,
         candidate.risk.maximum_risk_reward,
         candidate.age_bars,
         candidate.rejection_count,
         candidate.hard_veto_count,
         candidate.active ?
            "true" :
            "false",
         candidate.actionable ?
            "true" :
            "false",
         candidate.IsRiskEligible() ?
            "true" :
            "false",
         candidate.duplicate ?
            "true" :
            "false",
         candidate.expired ?
            "true" :
            "false",
         candidate.rejected ?
            "true" :
            "false",
         candidate.risk_engine_approved ?
            "true" :
            "false",
         candidate.valid ?
            "true" :
            "false"));
  }
  
  //+------------------------------------------------------------------+
//| Resolve valid symbol digits.                                     |
//+------------------------------------------------------------------+
int FTSEntrySymbolDigits(
   const string symbol)
  {
   if(StringLen(symbol) == 0)
      return(-1);

   long digits_value =
      0;

   if(!SymbolInfoInteger(
         symbol,
         SYMBOL_DIGITS,
         digits_value))
      return(-1);

   if(digits_value < 0 ||
      digits_value > 16)
      return(-1);

   return((int)digits_value);
  }

//+------------------------------------------------------------------+
//| Resolve valid symbol point size.                                 |
//+------------------------------------------------------------------+
double FTSEntrySymbolPoint(
   const string symbol)
  {
   if(StringLen(symbol) == 0)
      return(0.0);

   double point_value =
      0.0;

   if(!SymbolInfoDouble(
         symbol,
         SYMBOL_POINT,
         point_value))
      return(0.0);

   if(!MathIsValidNumber(
         point_value) ||
      point_value <= 0.0)
      return(0.0);

   return(point_value);
  }

//+------------------------------------------------------------------+
//| Normalize one symbol price.                                      |
//+------------------------------------------------------------------+
double FTSNormalizeEntryPrice(
   const string symbol,
   const double price)
  {
   if(!MathIsValidNumber(
         price) ||
      price <= 0.0)
      return(0.0);

   const int digits =
      FTSEntrySymbolDigits(
         symbol);

   if(digits < 0)
      return(0.0);

   return(
      NormalizeDouble(
         price,
         digits));
  }

//+------------------------------------------------------------------+
//| Resolve Entry direction from Confirmation direction.             |
//+------------------------------------------------------------------+
ENUM_FTS_ENTRY_DIRECTION FTSEntryDirectionFromConfirmation(
   const ENUM_FTS_CONFIRMATION_DIRECTION direction)
  {
   if(direction ==
      FTS_CONFIRMATION_BUY)
      return(FTS_ENTRY_BUY);

   if(direction ==
      FTS_CONFIRMATION_SELL)
      return(FTS_ENTRY_SELL);

   return(FTS_ENTRY_DIRECTION_NONE);
  }

//+------------------------------------------------------------------+
//| Validate Entry direction.                                        |
//+------------------------------------------------------------------+
bool FTSIsValidEntryDirection(
   const ENUM_FTS_ENTRY_DIRECTION direction)
  {
   return(
      direction ==
         FTS_ENTRY_BUY ||
      direction ==
         FTS_ENTRY_SELL);
  }

//+------------------------------------------------------------------+
//| Confirmation-result to Entry-evidence adapter.                   |
//+------------------------------------------------------------------+
class CFTSEntryConfirmationAdapter
  {
private:
   string                 m_symbol;
   ENUM_TIMEFRAMES        m_timeframe;
   SFTSEntryEngineConfig  m_config;
   bool                   m_initialized;

   //+------------------------------------------------------------------+
   //| Validate adapter state.                                         |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Confirmation Adapter is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0)
        {
         error_message =
            "Entry Confirmation Adapter symbol is empty.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Entry Confirmation Adapter timeframe is invalid.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryConfirmationAdapter()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize adapter.                                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string             symbol,
      const ENUM_TIMEFRAMES    timeframe,
      SFTSEntryEngineConfig   &configuration,
      string                  &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Confirmation Adapter is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Entry Confirmation Adapter symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Entry Confirmation Adapter timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down adapter.                                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Convert Confirmation result into Entry evidence.                |
   //+------------------------------------------------------------------+
   bool BuildEvidence(
      SFTSConfirmationResult          &confirmation,
      SFTSEntryConfirmationEvidence   &evidence,
      ENUM_FTS_ENTRY_DIRECTION        &entry_direction,
      string                          &error_message)
     {
      evidence.Reset();

      entry_direction =
         FTS_ENTRY_DIRECTION_NONE;

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         evidence.error_message =
            error_message;

         return(false);
        }

      string confirmation_error =
         "";

      if(!FTSValidateConfirmationResult(
            confirmation,
            confirmation_error))
        {
         error_message =
            StringFormat(
               "Confirmation result is invalid: %s",
               confirmation_error);

         evidence.error_message =
            error_message;

         return(false);
        }

      string context_error="";
      if(!confirmation.context_evidence.Validate(context_error))
        {
         error_message=
            StringFormat(
               "Confirmation Part 6G context is invalid: %s",
               context_error);
         evidence.error_message=error_message;
         return(false);
        }

      if(confirmation.symbol !=
         m_symbol)
        {
         error_message =
            "Confirmation symbol does not match the Entry adapter.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(confirmation.timeframe !=
         m_timeframe)
        {
         error_message =
            "Confirmation timeframe does not match the Entry adapter.";

         evidence.error_message =
            error_message;

         return(false);
        }

      entry_direction =
         FTSEntryDirectionFromConfirmation(
            confirmation.direction);

      if(!FTSIsValidEntryDirection(
            entry_direction))
        {
         error_message =
            "Confirmation direction cannot produce an Entry direction.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(entry_direction ==
            FTS_ENTRY_BUY &&
         !m_config.enable_buy_entries)
        {
         error_message =
            "BUY entries are disabled by Entry configuration.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(entry_direction ==
            FTS_ENTRY_SELL &&
         !m_config.enable_sell_entries)
        {
         error_message =
            "SELL entries are disabled by Entry configuration.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(m_config.reject_structural_veto &&
         confirmation.structural_veto)
        {
         error_message =
            "Confirmation contains a structural veto.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(m_config.require_actionable_confirmation &&
         !confirmation.IsActionable())
        {
         error_message =
            "Confirmation is not actionable.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(!confirmation.confirmation_valid)
        {
         error_message =
            "Confirmation is not marked valid for downstream consideration.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(confirmation.score <
         m_config.minimum_confirmation_score)
        {
         error_message =
            StringFormat(
               "Confirmation score %.2f is below Entry minimum %.2f.",
               confirmation.score,
               m_config.minimum_confirmation_score);

         evidence.error_message =
            error_message;

         return(false);
        }

      if(m_config.require_order_block)
        {
         if(!confirmation.order_block_evidence.valid ||
            confirmation.order_block_evidence.order_block_id == 0 ||
            !confirmation.order_block_evidence.targetable ||
            confirmation.order_block_evidence.terminal)
           {
            error_message =
               "Confirmation does not contain a valid targetable Order Block.";

            evidence.error_message =
               error_message;

            return(false);
           }
        }

      evidence.confirmation_id =
         confirmation.confirmation_id;

      evidence.confirmation_direction =
         confirmation.direction;

      evidence.confidence =
         confirmation.confidence;

      evidence.confirmation_time =
         confirmation.evaluation_time;

      evidence.evidence_time =
         confirmation.evidence_time;

      evidence.confirmation_score =
         confirmation.score;

      evidence.confirmation_threshold =
         confirmation.threshold;

      evidence.directional_advantage =
         confirmation.directional_advantage;

      evidence.order_block_id =
         confirmation.order_block_evidence.valid ?
         confirmation.order_block_evidence.order_block_id :
         0;

      evidence.order_block_event_id =
         confirmation.order_block_evidence.order_block_event_id;

      evidence.order_block_analysis_cycle_id =
         confirmation.order_block_evidence.analysis_cycle_id;

      evidence.order_block_snapshot_generation =
         confirmation.order_block_evidence.snapshot_generation;

      evidence.order_block_event_fingerprint =
         confirmation.order_block_evidence.order_block_event_fingerprint;

      evidence.order_block_committed =
         confirmation.order_block_evidence.committed;

      evidence.order_block_terminal =
         confirmation.order_block_evidence.terminal;

      evidence.order_block_consumed =
         confirmation.order_block_evidence.consumed;

      evidence.context_analysis_cycle_id=
         confirmation.context_evidence.analysis_cycle_id;
      evidence.context_snapshot_generation=
         confirmation.context_evidence.snapshot_generation;
      evidence.context_closed_bar_time=
         confirmation.context_evidence.closed_bar_time;
      evidence.context_fingerprint=
         confirmation.context_evidence.context_fingerprint;
      evidence.context_committed=
         confirmation.context_evidence.committed;
      evidence.context_current=
         confirmation.context_evidence.current;

      evidence.fvg_snapshot_id=
         confirmation.context_evidence.fvg_snapshot_id;
      evidence.fvg_snapshot_generation=
         confirmation.context_evidence.fvg_snapshot_generation;
      evidence.fvg_snapshot_fingerprint=
         confirmation.context_evidence.fvg_snapshot_fingerprint;
      evidence.fvg_generated_time=
         confirmation.context_evidence.fvg_generated_time;
      evidence.fvg_snapshot_committed=
         confirmation.context_evidence.fvg_snapshot_committed;
      evidence.fvg_snapshot_current=
         confirmation.context_evidence.fvg_snapshot_current;
      evidence.fvg_snapshot_valid=
         confirmation.context_evidence.fvg_snapshot_valid;

      evidence.bullish_fvg_count=
         confirmation.context_evidence.bullish_fvg_count;
      evidence.bearish_fvg_count=
         confirmation.context_evidence.bearish_fvg_count;
      evidence.active_fvg_count=
         confirmation.context_evidence.active_fvg_count;
      evidence.selected_fvg_id=
         confirmation.context_evidence.selected_fvg_id;
      evidence.selected_fvg_fingerprint=
         confirmation.context_evidence.selected_fvg_fingerprint;
      evidence.selected_fvg_direction=
         confirmation.context_evidence.selected_fvg_direction;
      evidence.selected_fvg_state=
         confirmation.context_evidence.selected_fvg_state;
      evidence.selected_fvg_active=
         confirmation.context_evidence.selected_fvg_active;
      evidence.selected_fvg_invalidated=
         confirmation.context_evidence.selected_fvg_invalidated;

      evidence.dealing_range_available=
         confirmation.context_evidence.dealing_range_available;
      evidence.dealing_range_valid=
         confirmation.context_evidence.dealing_range_available &&
         confirmation.context_evidence.dealing_range_committed &&
         !confirmation.context_evidence.dealing_range_invalidated;
      evidence.dealing_range_id=
         confirmation.context_evidence.dealing_range_id;
      evidence.market_context_location=
         confirmation.context_evidence.market_context_location;

      evidence.previous_daily_levels_available=
         confirmation.context_evidence.previous_daily_levels_available;
      evidence.previous_weekly_levels_available=
         confirmation.context_evidence.previous_weekly_levels_available;
      evidence.previous_monthly_levels_available=
         confirmation.context_evidence.previous_monthly_levels_available;
      evidence.previous_daily_high=
         confirmation.context_evidence.previous_daily_high;
      evidence.previous_daily_low=
         confirmation.context_evidence.previous_daily_low;
      evidence.previous_weekly_high=
         confirmation.context_evidence.previous_weekly_high;
      evidence.previous_weekly_low=
         confirmation.context_evidence.previous_weekly_low;
      evidence.previous_monthly_high=
         confirmation.context_evidence.previous_monthly_high;
      evidence.previous_monthly_low=
         confirmation.context_evidence.previous_monthly_low;

      evidence.actionable =
         confirmation.IsActionable();

      evidence.structural_veto =
         confirmation.structural_veto;

      evidence.confirmation_valid =
         confirmation.confirmation_valid;

      evidence.summary =
         confirmation.summary;

      evidence.valid =
         true;

      if(!FTSValidateEntryConfirmationEvidence(
            evidence,
            error_message))
        {
         evidence.valid =
            false;

         evidence.error_message =
            error_message;

         entry_direction =
            FTS_ENTRY_DIRECTION_NONE;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Resolve ATR (in points) on the supplied symbol/timeframe.        |
//| Returns 0.0 when ATR cannot be computed (invalid handle, no bars,|
//| warm-up) so callers can fall back to the fixed points cap.       |
//+------------------------------------------------------------------+
double FTSEntryResolveAtrPoints(
   const string          symbol,
   const ENUM_TIMEFRAMES timeframe,
   const int             period)
  {
   const double point =
      SymbolInfoDouble(
         symbol,
         SYMBOL_POINT);

   if(point <= 0.0 ||
      period < 1)
      return(0.0);

   const int handle =
      iATR(
         symbol,
         timeframe,
         period);

   if(handle == INVALID_HANDLE)
      return(0.0);

   double atr_buffer[];

   // Shift 1 = last CLOSED bar (analysis operates on committed bars).
   if(CopyBuffer(
         handle,
         0,
         1,
         1,
         atr_buffer) < 1)
      return(0.0);

   if(!MathIsValidNumber(
         atr_buffer[0]) ||
      atr_buffer[0] <= 0.0)
      return(0.0);

   return(atr_buffer[0] / point);
  }

//+------------------------------------------------------------------+
//| Timeframe-robust effective entry-distance cap (in points).       |
//| effective = multiple x ATR(runtime TF); falls back to the fixed  |
//| maximum_entry_distance_points when the multiple is disabled (<=0) |
//| or ATR is unavailable. This keeps the M5 baseline near its tuned |
//| 250-point cap while auto-scaling on higher timeframes.           |
//+------------------------------------------------------------------+
double FTSEntryEffectiveMaxDistancePoints(
   const string                 symbol,
   const ENUM_TIMEFRAMES        timeframe,
   const SFTSEntryEngineConfig &config)
  {
   if(config.maximum_entry_distance_atr_multiple > 0.0)
     {
      const double atr_points =
         FTSEntryResolveAtrPoints(
            symbol,
            timeframe,
            config.entry_distance_atr_period);

      if(atr_points > 0.0)
         return(config.maximum_entry_distance_atr_multiple *
                atr_points);
     }

   return((double)config.maximum_entry_distance_points);
  }

//+------------------------------------------------------------------+
//| Institutional Entry-price calculator.                            |
//+------------------------------------------------------------------+
class CFTSEntryPriceCalculator
  {
private:
   string                m_symbol;
   ENUM_TIMEFRAMES       m_timeframe;
   SFTSEntryEngineConfig m_config;

   double                m_point;
   int                   m_digits;

   bool                  m_initialized;

   //+------------------------------------------------------------------+
   //| Validate calculator state.                                      |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Price Calculator is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0 ||
         !FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Entry Price Calculator state is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            m_point) ||
         m_point <= 0.0 ||
         m_digits < 0)
        {
         error_message =
            "Entry Price Calculator symbol precision is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve bullish Order Block proximal level.                     |
   //+------------------------------------------------------------------+
   double BullishProximal(
      SFTSConfirmationOrderBlockEvidence &order_block)
     {
      return(order_block.zone_high);
     }

   //+------------------------------------------------------------------+
   //| Resolve bullish Order Block distal level.                       |
   //+------------------------------------------------------------------+
   double BullishDistal(
      SFTSConfirmationOrderBlockEvidence &order_block)
     {
      return(order_block.zone_low);
     }

   //+------------------------------------------------------------------+
   //| Resolve bearish Order Block proximal level.                     |
   //+------------------------------------------------------------------+
   double BearishProximal(
      SFTSConfirmationOrderBlockEvidence &order_block)
     {
      return(order_block.zone_low);
     }

   //+------------------------------------------------------------------+
   //| Resolve bearish Order Block distal level.                       |
   //+------------------------------------------------------------------+
   double BearishDistal(
      SFTSConfirmationOrderBlockEvidence &order_block)
     {
      return(order_block.zone_high);
     }

   //+------------------------------------------------------------------+
   //| Resolve raw entry price.                                        |
   //+------------------------------------------------------------------+
   bool ResolveRawPrice(
      SFTSConfirmationResult   &confirmation,
      const ENUM_FTS_ENTRY_DIRECTION direction,
      const double              market_price,
      double                   &raw_price,
      string                   &explanation,
      string                   &error_message)
     {
      raw_price =
         0.0;

      explanation =
         "";

      error_message =
         "";

      const bool order_block_available =
         confirmation.order_block_evidence.valid &&
         confirmation.order_block_evidence.zone_low > 0.0 &&
         confirmation.order_block_evidence.zone_high >
            confirmation.order_block_evidence.zone_low;

      switch(m_config.entry_price_method)
        {
         case FTS_ENTRY_PRICE_MARKET:
           {
            raw_price =
               market_price;

            explanation =
               "Entry price uses current market price.";

            return(true);
           }

         case FTS_ENTRY_PRICE_ORDER_BLOCK_PROXIMAL:
           {
            if(!order_block_available)
              {
               error_message =
                  "Order Block proximal entry requires valid Order Block geometry.";

               return(false);
              }

            raw_price =
               direction ==
                  FTS_ENTRY_BUY ?
               BullishProximal(
                  confirmation.order_block_evidence) :
               BearishProximal(
                  confirmation.order_block_evidence);

            explanation =
               "Entry price uses the Order Block proximal boundary.";

            return(true);
           }

         case FTS_ENTRY_PRICE_ORDER_BLOCK_MIDPOINT:
           {
            if(!order_block_available ||
               confirmation.order_block_evidence.midpoint <= 0.0)
              {
               error_message =
                  "Order Block midpoint entry requires valid Order Block geometry.";

               return(false);
              }

            raw_price =
               confirmation.order_block_evidence.midpoint;

            explanation =
               "Entry price uses the Order Block midpoint.";

            return(true);
           }

         case FTS_ENTRY_PRICE_ORDER_BLOCK_DISTAL:
           {
            if(!order_block_available)
              {
               error_message =
                  "Order Block distal entry requires valid Order Block geometry.";

               return(false);
              }

            raw_price =
               direction ==
                  FTS_ENTRY_BUY ?
               BullishDistal(
                  confirmation.order_block_evidence) :
               BearishDistal(
                  confirmation.order_block_evidence);

            explanation =
               "Entry price uses the Order Block distal boundary.";

            return(true);
           }

         case FTS_ENTRY_PRICE_CONFIRMATION_CLOSE:
           {
            if(confirmation.structure_evidence.valid &&
               confirmation.structure_evidence.confirmation_price > 0.0)
              {
               raw_price =
                  confirmation.structure_evidence.confirmation_price;

               explanation =
                  "Entry price uses the structural confirmation close.";
              }
            else
              {
               raw_price =
                  market_price;

               explanation =
                  "Structural confirmation close is unavailable; market price is used.";
              }

            return(true);
           }

         case FTS_ENTRY_PRICE_CUSTOM_OFFSET:
           {
            const double offset_price =
               (double)m_config.custom_entry_offset_points*
               m_point;

            raw_price =
               direction ==
                  FTS_ENTRY_BUY ?
               market_price-
               offset_price :
               market_price+
               offset_price;

            explanation =
               StringFormat(
                  "Entry price uses a custom offset of %d points.",
                  m_config.custom_entry_offset_points);

            return(true);
           }
        }

      error_message =
         "Entry-price method is unsupported.";

      return(false);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryPriceCalculator()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_digits =
         -1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize calculator.                                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string            symbol,
      const ENUM_TIMEFRAMES   timeframe,
      SFTSEntryEngineConfig  &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Price Calculator is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Entry Price Calculator symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Entry Price Calculator timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      const double point_value =
         FTSEntrySymbolPoint(
            symbol);

      const int digits_value =
         FTSEntrySymbolDigits(
            symbol);

      if(point_value <= 0.0 ||
         digits_value < 0)
        {
         error_message =
            "Unable to resolve Entry symbol point or digits.";

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_point =
         point_value;

      m_digits =
         digits_value;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down calculator.                                          |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_digits =
         -1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Calculate Entry price.                                         |
   //+------------------------------------------------------------------+
   bool Calculate(
      SFTSConfirmationResult       &confirmation,
      const ENUM_FTS_ENTRY_DIRECTION direction,
      const double                  market_price,
      SFTSEntryPriceResult         &price_result,
      string                       &error_message)
     {
      price_result.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         price_result.error_message =
            error_message;

         return(false);
        }

      if(!FTSIsValidEntryDirection(
            direction))
        {
         error_message =
            "Entry Price Calculator received an invalid direction.";

         price_result.error_message =
            error_message;

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0)
        {
         error_message =
            "Entry Price Calculator received an invalid market price.";

         price_result.error_message =
            error_message;

         return(false);
        }

      if(confirmation.symbol !=
            m_symbol ||
         confirmation.timeframe !=
            m_timeframe)
        {
         error_message =
            "Entry Price Calculator received mismatched Confirmation context.";

         price_result.error_message =
            error_message;

         return(false);
        }

      double raw_price =
         0.0;

      string explanation =
         "";

      if(!ResolveRawPrice(
            confirmation,
            direction,
            market_price,
            raw_price,
            explanation,
            error_message))
        {
         price_result.error_message =
            error_message;

         return(false);
        }

      if(!MathIsValidNumber(
            raw_price) ||
         raw_price <= 0.0)
        {
         error_message =
            "Resolved Entry price is invalid.";

         price_result.error_message =
            error_message;

         return(false);
        }

      const double calculated_price =
         m_config.normalize_prices ?
         NormalizeDouble(
            raw_price,
            m_digits) :
         raw_price;

      if(!MathIsValidNumber(
            calculated_price) ||
         calculated_price <= 0.0)
        {
         error_message =
            "Normalized Entry price is invalid.";

         price_result.error_message =
            error_message;

         return(false);
        }

      const double distance =
         MathAbs(
            calculated_price-
            market_price);

      const double distance_points =
         distance/
         m_point;

      const double effective_max_distance_points =
         FTSEntryEffectiveMaxDistancePoints(
            m_symbol,
            m_timeframe,
            m_config);

      if(!MathIsValidNumber(
            distance_points) ||
         distance_points >
            effective_max_distance_points)
        {
         error_message =
            StringFormat(
               "Entry distance %.2f points exceeds maximum %.2f.",
               distance_points,
               effective_max_distance_points);

         price_result.error_message =
            error_message;

         return(false);
        }

      price_result.method =
         m_config.entry_price_method;

      price_result.requested_price =
         raw_price;

      price_result.calculated_price =
         calculated_price;

      price_result.current_market_price =
         market_price;

      price_result.distance_from_market =
         distance;

      price_result.distance_points =
         distance_points;

      price_result.offset_points =
         (double)m_config.custom_entry_offset_points;

      price_result.market_entry =
         m_config.order_style ==
            FTS_ENTRY_ORDER_STYLE_MARKET;

      price_result.pending_entry =
         m_config.order_style !=
            FTS_ENTRY_ORDER_STYLE_MARKET;

      price_result.normalized =
         m_config.normalize_prices;

      price_result.explanation =
         explanation;

      price_result.valid =
         true;

      if(!FTSValidateEntryPriceResult(
            price_result,
            error_message))
        {
         price_result.valid =
            false;

         price_result.error_message =
            error_message;

         return(false);
        }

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
   //| Return symbol point.                                            |
   //+------------------------------------------------------------------+
   double PointSize()
     {
      return(m_point);
     }
  };

//+------------------------------------------------------------------+
//| Institutional stop-loss calculator.                             |
//+------------------------------------------------------------------+
class CFTSEntryStopLossCalculator
  {
private:
   string                m_symbol;
   ENUM_TIMEFRAMES       m_timeframe;
   SFTSEntryEngineConfig m_config;

   double                m_point;
   int                   m_digits;

   bool                  m_initialized;

   //+------------------------------------------------------------------+
   //| Validate calculator state.                                      |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Stop-Loss Calculator is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0 ||
         !FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Entry Stop-Loss Calculator state is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            m_point) ||
         m_point <= 0.0 ||
         m_digits < 0)
        {
         error_message =
            "Entry Stop-Loss Calculator symbol precision is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve structural stop reference.                              |
   //+------------------------------------------------------------------+
   bool ResolveStructuralLevel(
      SFTSConfirmationResult         &confirmation,
      const ENUM_FTS_ENTRY_DIRECTION direction,
      const double                    entry_price,
      double                         &structural_level,
      bool                           &structurally_anchored,
      string                         &explanation,
      string                         &error_message)
     {
      structural_level =
         0.0;

      structurally_anchored =
         false;

      explanation =
         "";

      error_message =
         "";

      switch(m_config.stop_loss_method)
        {
         case FTS_ENTRY_STOP_LOSS_ORDER_BLOCK_INVALIDATION:
           {
            if(!confirmation.order_block_evidence.valid)
              {
               error_message =
                  "Order Block invalidation stop requires Order Block evidence.";

               return(false);
              }

            structural_level =
               direction ==
                  FTS_ENTRY_BUY ?
               confirmation.order_block_evidence.zone_low :
               confirmation.order_block_evidence.zone_high;

            structurally_anchored =
               true;

            explanation =
               "Stop loss is anchored beyond the Order Block invalidation boundary.";

            return(true);
           }

         case FTS_ENTRY_STOP_LOSS_ORDER_BLOCK_DISTAL:
           {
            if(!confirmation.order_block_evidence.valid)
              {
               error_message =
                  "Order Block distal stop requires Order Block evidence.";

               return(false);
              }

            structural_level =
               direction ==
                  FTS_ENTRY_BUY ?
               confirmation.order_block_evidence.zone_low :
               confirmation.order_block_evidence.zone_high;

            structurally_anchored =
               true;

            explanation =
               "Stop loss is anchored beyond the Order Block distal boundary.";

            return(true);
           }

         case FTS_ENTRY_STOP_LOSS_STRUCTURE_SWING:
           {
            if(!confirmation.structure_evidence.valid ||
               confirmation.structure_evidence.broken_level <= 0.0)
              {
               error_message =
                  "Structure-swing stop requires valid structural evidence.";

               return(false);
              }

            structural_level =
               confirmation.structure_evidence.broken_level;

            structurally_anchored =
               true;

            explanation =
               "Stop loss is anchored beyond the structural swing level.";

            return(true);
           }

         case FTS_ENTRY_STOP_LOSS_LIQUIDITY_EXTREME:
           {
            if(!confirmation.liquidity_evidence.valid ||
               confirmation.liquidity_evidence.penetration_price <= 0.0)
              {
               error_message =
                  "Liquidity-extreme stop requires valid liquidity evidence.";

               return(false);
              }

            structural_level =
               confirmation.liquidity_evidence.penetration_price;

            structurally_anchored =
               true;

            explanation =
               "Stop loss is anchored beyond the liquidity penetration extreme.";

            return(true);
           }

         case FTS_ENTRY_STOP_LOSS_FIXED_POINTS:
           {
            structural_level =
               direction ==
                  FTS_ENTRY_BUY ?
               entry_price-
               (double)m_config.fixed_stop_loss_points*
               m_point :
               entry_price+
               (double)m_config.fixed_stop_loss_points*
               m_point;

            structurally_anchored =
               false;

            explanation =
               StringFormat(
                  "Stop loss uses a fixed distance of %d points.",
                  m_config.fixed_stop_loss_points);

            return(true);
           }
        }

      error_message =
         "Stop-loss method is unsupported.";

      return(false);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryStopLossCalculator()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_digits =
         -1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize calculator.                                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string            symbol,
      const ENUM_TIMEFRAMES   timeframe,
      SFTSEntryEngineConfig  &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Stop-Loss Calculator is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Entry Stop-Loss Calculator symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Entry Stop-Loss Calculator timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      const double point_value =
         FTSEntrySymbolPoint(
            symbol);

      const int digits_value =
         FTSEntrySymbolDigits(
            symbol);

      if(point_value <= 0.0 ||
         digits_value < 0)
        {
         error_message =
            "Unable to resolve Stop-Loss symbol point or digits.";

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_point =
         point_value;

      m_digits =
         digits_value;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down calculator.                                          |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_digits =
         -1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Calculate stop loss.                                           |
   //+------------------------------------------------------------------+
   bool Calculate(
      SFTSConfirmationResult         &confirmation,
      const ENUM_FTS_ENTRY_DIRECTION direction,
      SFTSEntryPriceResult           &entry_price,
      SFTSEntryStopLossResult        &stop_result,
      string                         &error_message)
     {
      stop_result.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         stop_result.error_message =
            error_message;

         return(false);
        }

      if(!FTSIsValidEntryDirection(
            direction))
        {
         error_message =
            "Entry Stop-Loss Calculator received an invalid direction.";

         stop_result.error_message =
            error_message;

         return(false);
        }

      string price_error =
         "";

      if(!FTSValidateEntryPriceResult(
            entry_price,
            price_error))
        {
         error_message =
            StringFormat(
               "Entry price is invalid for stop calculation: %s",
               price_error);

         stop_result.error_message =
            error_message;

         return(false);
        }

      if(confirmation.symbol !=
            m_symbol ||
         confirmation.timeframe !=
            m_timeframe)
        {
         error_message =
            "Entry Stop-Loss Calculator received mismatched Confirmation context.";

         stop_result.error_message =
            error_message;

         return(false);
        }

      double structural_level =
         0.0;

      bool structurally_anchored =
         false;

      string explanation =
         "";

      if(!ResolveStructuralLevel(
            confirmation,
            direction,
            entry_price.calculated_price,
            structural_level,
            structurally_anchored,
            explanation,
            error_message))
        {
         stop_result.error_message =
            error_message;

         return(false);
        }

      if(!MathIsValidNumber(
            structural_level) ||
         structural_level <= 0.0)
        {
         error_message =
            "Resolved structural stop level is invalid.";

         stop_result.error_message =
            error_message;

         return(false);
        }

      if(m_config.require_structural_stop &&
         !structurally_anchored)
        {
         error_message =
            "Entry configuration requires a structurally anchored stop loss.";

         stop_result.error_message =
            error_message;

         return(false);
        }

      const double buffer_price =
         (double)m_config.stop_loss_buffer_points*
         m_point;

      double raw_stop_price =
         structural_level;

      if(m_config.stop_loss_method !=
         FTS_ENTRY_STOP_LOSS_FIXED_POINTS)
        {
         raw_stop_price =
            direction ==
               FTS_ENTRY_BUY ?
            structural_level-
            buffer_price :
            structural_level+
            buffer_price;
        }

      const double calculated_stop =
         m_config.normalize_prices ?
         NormalizeDouble(
            raw_stop_price,
            m_digits) :
         raw_stop_price;

      if(!MathIsValidNumber(
            calculated_stop) ||
         calculated_stop <= 0.0)
        {
         error_message =
            "Calculated stop-loss price is invalid.";

         stop_result.error_message =
            error_message;

         return(false);
        }

      const bool below_entry =
         calculated_stop <
         entry_price.calculated_price;

      const bool above_entry =
         calculated_stop >
         entry_price.calculated_price;

      if(direction ==
            FTS_ENTRY_BUY &&
         !below_entry)
        {
         error_message =
            StringFormat(
               "BUY stop loss %.10f must be below Entry %.10f.",
               calculated_stop,
               entry_price.calculated_price);

         stop_result.error_message =
            error_message;

         return(false);
        }

      if(direction ==
            FTS_ENTRY_SELL &&
         !above_entry)
        {
         error_message =
            StringFormat(
               "SELL stop loss %.10f must be above Entry %.10f.",
               calculated_stop,
               entry_price.calculated_price);

         stop_result.error_message =
            error_message;

         return(false);
        }

      const double risk_distance =
         MathAbs(
            entry_price.calculated_price-
            calculated_stop);

      const double risk_points =
         risk_distance/
         m_point;

      if(!MathIsValidNumber(
            risk_distance) ||
         !MathIsValidNumber(
            risk_points) ||
         risk_distance <= 0.0 ||
         risk_points <= 0.0)
        {
         error_message =
            "Calculated stop-loss risk distance is invalid.";

         stop_result.error_message =
            error_message;

         return(false);
        }

      stop_result.method =
         m_config.stop_loss_method;

      stop_result.structural_level =
         structural_level;

      stop_result.buffer_price =
         m_config.stop_loss_method ==
            FTS_ENTRY_STOP_LOSS_FIXED_POINTS ?
         0.0 :
         buffer_price;

      stop_result.buffer_points =
         m_config.stop_loss_method ==
            FTS_ENTRY_STOP_LOSS_FIXED_POINTS ?
         0.0 :
         (double)m_config.stop_loss_buffer_points;

      stop_result.calculated_price =
         calculated_stop;

      stop_result.risk_distance =
         risk_distance;

      stop_result.risk_points =
         risk_points;

      stop_result.below_entry =
         below_entry;

      stop_result.above_entry =
         above_entry;

      stop_result.structurally_anchored =
         structurally_anchored;

      stop_result.normalized =
         m_config.normalize_prices;

      stop_result.explanation =
         explanation;

      stop_result.valid =
         true;

      if(!FTSValidateEntryStopLossResult(
            stop_result,
            error_message))
        {
         stop_result.valid =
            false;

         stop_result.error_message =
            error_message;

         return(false);
        }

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
   //| Return symbol point.                                            |
   //+------------------------------------------------------------------+
   double PointSize()
     {
      return(m_point);
     }
  };
  
  //+------------------------------------------------------------------+
//| Institutional take-profit calculator.                            |
//+------------------------------------------------------------------+
class CFTSEntryTakeProfitCalculator
  {
private:
   string                m_symbol;
   ENUM_TIMEFRAMES       m_timeframe;
   SFTSEntryEngineConfig m_config;

   double                m_point;
   int                   m_digits;

   bool                  m_initialized;
   double NormalizeTarget(const double price,const ENUM_FTS_ENTRY_DIRECTION direction,
                          const bool structurally_anchored)
     {
      if(!m_config.normalize_prices) return(price);
      if(structurally_anchored) return(NormalizeDouble(price,m_digits));
      const double tick_size=SymbolInfoDouble(m_symbol,SYMBOL_TRADE_TICK_SIZE);
      if(!MathIsValidNumber(tick_size) || tick_size<=0.0) return(0.0);
      // An RR-generated target must round away from Entry, never below its
      // configured reward. Eight step decimals remove binary grid noise.
      const double steps=NormalizeDouble(price/tick_size,8);
      const double grid=(direction==FTS_ENTRY_BUY ? MathCeil(steps) : MathFloor(steps));
      return(NormalizeDouble(grid*tick_size,m_digits));
     }

   //+------------------------------------------------------------------+
   //| Validate calculator state.                                      |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Take-Profit Calculator is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0 ||
         !FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Entry Take-Profit Calculator state is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            m_point) ||
         m_point <= 0.0 ||
         m_digits < 0)
        {
         error_message =
            "Entry Take-Profit Calculator symbol precision is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate directional target geometry.                           |
   //+------------------------------------------------------------------+
   bool IsDirectionalTargetValid(
      const ENUM_FTS_ENTRY_DIRECTION direction,
      const double                   entry_price,
      const double                   target_price)
     {
      if(direction ==
         FTS_ENTRY_BUY)
         return(
            target_price >
            entry_price);

      if(direction ==
         FTS_ENTRY_SELL)
         return(
            target_price <
            entry_price);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Resolve deterministic RR target.                                |
   //+------------------------------------------------------------------+
   double ResolveRiskRewardTarget(
      const ENUM_FTS_ENTRY_DIRECTION direction,
      const double                   entry_price,
      const double                   risk_distance,
      const double                   risk_reward)
     {
      if(direction ==
         FTS_ENTRY_BUY)
        {
         return(
            entry_price+
            risk_distance*
            risk_reward);
        }

      return(
         entry_price-
         risk_distance*
         risk_reward);
     }

   //+------------------------------------------------------------------+
   //| Resolve directional structure target.                           |
   //+------------------------------------------------------------------+
   bool ResolveStructureTarget(
      SFTSConfirmationResult         &confirmation,
      const ENUM_FTS_ENTRY_DIRECTION direction,
      const double                   entry_price,
      double                        &target_price)
     {
      target_price =
         0.0;

      if(!confirmation.structure_evidence.valid)
         return(false);

      const double broken_level =
         confirmation.structure_evidence.broken_level;

      const double confirmation_price =
         confirmation.structure_evidence.confirmation_price;

      if(MathIsValidNumber(
            confirmation_price) &&
         confirmation_price > 0.0 &&
         IsDirectionalTargetValid(
            direction,
            entry_price,
            confirmation_price))
        {
         target_price =
            confirmation_price;

         return(true);
        }

      if(MathIsValidNumber(
            broken_level) &&
         broken_level > 0.0 &&
         IsDirectionalTargetValid(
            direction,
            entry_price,
            broken_level))
        {
         target_price =
            broken_level;

         return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Resolve directional liquidity target.                           |
   //+------------------------------------------------------------------+
   bool ResolveLiquidityTarget(
      SFTSConfirmationResult         &confirmation,
      const ENUM_FTS_ENTRY_DIRECTION direction,
      const double                   entry_price,
      double                        &target_price)
     {
      target_price =
         0.0;

      if(!confirmation.liquidity_evidence.valid)
         return(false);

      const double pool_level =
         confirmation.liquidity_evidence.pool_level;

      const double rejection_close =
         confirmation.liquidity_evidence.rejection_close;

      if(MathIsValidNumber(
            pool_level) &&
         pool_level > 0.0 &&
         IsDirectionalTargetValid(
            direction,
            entry_price,
            pool_level))
        {
         target_price =
            pool_level;

         return(true);
        }

      if(MathIsValidNumber(
            rejection_close) &&
         rejection_close > 0.0 &&
         IsDirectionalTargetValid(
            direction,
            entry_price,
            rejection_close))
        {
         target_price =
            rejection_close;

         return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Resolve raw target by configured policy.                        |
   //+------------------------------------------------------------------+
   bool ResolveTargetPrice(
      SFTSConfirmationResult         &confirmation,
      const ENUM_FTS_ENTRY_DIRECTION direction,
      const int                      target_index,
      const double                   entry_price,
      const double                   risk_distance,
      double                        &target_price,
      bool                          &structurally_anchored,
      string                        &explanation,
      string                        &error_message)
     {
      target_price =
         0.0;

      structurally_anchored =
         false;

      explanation =
         "";

      error_message =
         "";

      if(target_index < 0 ||
         target_index >=
            FTS_MAX_ENTRY_TAKE_PROFITS)
        {
         error_message =
            "Take-profit target index is invalid.";

         return(false);
        }

      const double configured_rr =
         m_config.target_risk_reward[
            target_index];

      if(m_config.take_profit_method ==
         FTS_ENTRY_TAKE_PROFIT_RISK_REWARD)
        {
         target_price =
            ResolveRiskRewardTarget(
               direction,
               entry_price,
               risk_distance,
               configured_rr);

         explanation =
            StringFormat(
               "Take profit uses configured %.2fR target.",
               configured_rr);

         return(true);
        }

      if(m_config.take_profit_method ==
         FTS_ENTRY_TAKE_PROFIT_STRUCTURE_TARGET)
        {
         double structure_target =
            0.0;

         if(ResolveStructureTarget(
               confirmation,
               direction,
               entry_price,
               structure_target))
           {
            target_price =
               structure_target;

            structurally_anchored =
               true;

            explanation =
               "Take profit uses directional Market Structure target.";

            return(true);
           }

         target_price =
            ResolveRiskRewardTarget(
               direction,
               entry_price,
               risk_distance,
               configured_rr);

         explanation =
            "Structure target unavailable; configured RR fallback is used.";

         return(true);
        }

      if(m_config.take_profit_method ==
         FTS_ENTRY_TAKE_PROFIT_LIQUIDITY_TARGET)
        {
         double liquidity_target =
            0.0;

         if(ResolveLiquidityTarget(
               confirmation,
               direction,
               entry_price,
               liquidity_target))
           {
            target_price =
               liquidity_target;

            structurally_anchored =
               true;

            explanation =
               "Take profit uses directional Liquidity target.";

            return(true);
           }

         target_price =
            ResolveRiskRewardTarget(
               direction,
               entry_price,
               risk_distance,
               configured_rr);

         explanation =
            "Liquidity target unavailable; configured RR fallback is used.";

         return(true);
        }

      if(m_config.take_profit_method ==
         FTS_ENTRY_TAKE_PROFIT_HYBRID)
        {
         if(target_index == 0)
           {
            double structure_target =
               0.0;

            if(ResolveStructureTarget(
                  confirmation,
                  direction,
                  entry_price,
                  structure_target))
              {
               target_price =
                  structure_target;

               structurally_anchored =
                  true;

               explanation =
                  "Hybrid TP1 uses Market Structure target.";

               return(true);
              }
           }

         if(target_index == 1)
           {
            double liquidity_target =
               0.0;

            if(ResolveLiquidityTarget(
                  confirmation,
                  direction,
                  entry_price,
                  liquidity_target))
              {
               target_price =
                  liquidity_target;

               structurally_anchored =
                  true;

               explanation =
                  "Hybrid TP2 uses Liquidity target.";

               return(true);
              }
           }

         target_price =
            ResolveRiskRewardTarget(
               direction,
               entry_price,
               risk_distance,
               configured_rr);

         explanation =
            StringFormat(
               "Hybrid target uses %.2fR fallback.",
               configured_rr);

         return(true);
        }

      error_message =
         "Take-profit method is unsupported.";

      return(false);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryTakeProfitCalculator()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_digits =
         -1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize calculator.                                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string            symbol,
      const ENUM_TIMEFRAMES   timeframe,
      SFTSEntryEngineConfig  &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Take-Profit Calculator is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Entry Take-Profit Calculator symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Entry Take-Profit Calculator timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      const double point_value =
         FTSEntrySymbolPoint(
            symbol);

      const int digits_value =
         FTSEntrySymbolDigits(
            symbol);

      if(point_value <= 0.0 ||
         digits_value < 0)
        {
         error_message =
            "Unable to resolve Take-Profit symbol point or digits.";

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_point =
         point_value;

      m_digits =
         digits_value;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down calculator.                                          |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_digits =
         -1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Calculate complete take-profit ladder.                          |
   //+------------------------------------------------------------------+
   bool Calculate(
      SFTSConfirmationResult         &confirmation,
      const ENUM_FTS_ENTRY_DIRECTION direction,
      SFTSEntryPriceResult           &entry_price,
      SFTSEntryStopLossResult        &stop_loss,
      SFTSEntryTakeProfitResult      &take_profit,
      string                         &error_message)
     {
      take_profit.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         take_profit.error_message =
            error_message;

         return(false);
        }

      if(!FTSIsValidEntryDirection(
            direction))
        {
         error_message =
            "Entry Take-Profit Calculator received an invalid direction.";

         take_profit.error_message =
            error_message;

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateEntryPriceResult(
            entry_price,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry price is invalid for take-profit calculation: %s",
               validation_error);

         take_profit.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryStopLossResult(
            stop_loss,
            validation_error))
        {
         error_message =
            StringFormat(
               "Stop loss is invalid for take-profit calculation: %s",
               validation_error);

         take_profit.error_message =
            error_message;

         return(false);
        }

      if(confirmation.symbol !=
            m_symbol ||
         confirmation.timeframe !=
            m_timeframe)
        {
         error_message =
            "Take-Profit Calculator received mismatched Confirmation context.";

         take_profit.error_message =
            error_message;

         return(false);
        }

      const double risk_distance =
         stop_loss.risk_distance;

      if(!MathIsValidNumber(
            risk_distance) ||
         risk_distance <= 0.0)
        {
         error_message =
            "Take-Profit Calculator received invalid risk distance.";

         take_profit.error_message =
            error_message;

         return(false);
        }

      double previous_target_price =
         0.0;

      double minimum_rr =
         0.0;

      double maximum_rr =
         0.0;

      for(int target_index = 0;
          target_index <
             FTS_MAX_ENTRY_TAKE_PROFITS;
          target_index++)
        {
         double raw_target =
            0.0;

         bool structurally_anchored =
            false;

         string explanation =
            "";

         if(!ResolveTargetPrice(
               confirmation,
               direction,
               target_index,
               entry_price.calculated_price,
               risk_distance,
               raw_target,
               structurally_anchored,
               explanation,
               error_message))
           {
            take_profit.error_message =
               error_message;

            return(false);
           }

         const double normalized_target =
            NormalizeTarget(raw_target,direction,structurally_anchored);

         if(!MathIsValidNumber(
               normalized_target) ||
            normalized_target <= 0.0)
           {
            error_message =
               StringFormat(
                  "Take-profit target %d resolved to an invalid price.",
                  target_index+1);

            take_profit.error_message =
               error_message;

            return(false);
           }

         if(!IsDirectionalTargetValid(
               direction,
               entry_price.calculated_price,
               normalized_target))
           {
            const double fallback_target =
               ResolveRiskRewardTarget(
                  direction,
                  entry_price.calculated_price,
                  risk_distance,
                  m_config.target_risk_reward[
                     target_index]);

            raw_target =
               fallback_target;

            structurally_anchored =
               false;

            explanation =
               "Directional structural target was invalid; RR fallback is used.";
           }

         const double final_target =
            NormalizeTarget(raw_target,direction,structurally_anchored);

         if(!IsDirectionalTargetValid(
               direction,
               entry_price.calculated_price,
               final_target))
           {
            error_message =
               StringFormat(
                  "Take-profit target %d lies on the wrong side of Entry.",
                  target_index+1);

            take_profit.error_message =
               error_message;

            return(false);
           }

         if(previous_target_price > 0.0)
           {
            const bool correctly_ordered =
               direction ==
                  FTS_ENTRY_BUY ?
               final_target >
                  previous_target_price :
               final_target <
                  previous_target_price;

            if(!correctly_ordered)
              {
               raw_target =
                  ResolveRiskRewardTarget(
                     direction,
                     entry_price.calculated_price,
                     risk_distance,
                     m_config.target_risk_reward[
                        target_index]);

               structurally_anchored =
                  false;

               explanation =
                  "Target ordering conflict resolved with configured RR fallback.";
              }
           }

         const double ordered_target =
            NormalizeTarget(raw_target,direction,structurally_anchored);

         const double reward_distance =
            MathAbs(
               ordered_target-
               entry_price.calculated_price);

         const double reward_points =
            reward_distance/
            m_point;

         const double risk_reward =
            reward_distance/
            risk_distance;

         if(!MathIsValidNumber(
               reward_distance) ||
            !MathIsValidNumber(
               reward_points) ||
            !MathIsValidNumber(
               risk_reward) ||
            reward_distance <= 0.0 ||
            reward_points <= 0.0 ||
            risk_reward <= 0.0)
           {
            error_message =
               StringFormat(
                  "Take-profit target %d has invalid reward geometry.",
                  target_index+1);

            take_profit.error_message =
               error_message;

            return(false);
           }

         SFTSEntryTakeProfitTarget target;
         target.Reset();

         target.target_index =
            target_index+1;

         target.method =
            m_config.take_profit_method;

         target.target_price =
            ordered_target;

         target.reward_distance =
            reward_distance;

         target.reward_points =
            reward_points;

         target.risk_reward_ratio =
            risk_reward;

         target.close_percentage =
            m_config.target_close_percentage[
               target_index];

         target.enabled =
            true;

         target.structurally_anchored =
            structurally_anchored;

         target.normalized =
            m_config.normalize_prices;

         target.explanation =
            explanation;

         target.valid =
            true;

         if(!FTSValidateEntryTakeProfitTarget(
               target,
               validation_error))
           {
            error_message =
               StringFormat(
                  "Take-profit target %d is invalid: %s",
                  target_index+1,
                  validation_error);

            take_profit.error_message =
               error_message;

            return(false);
           }

         take_profit.targets[
            target_index] =
            target;

         take_profit.enabled_target_count++;

         take_profit.valid_target_count++;

         take_profit.total_close_percentage +=
            target.close_percentage;

         if(target_index == 0)
           {
            minimum_rr =
               risk_reward;

            maximum_rr =
               risk_reward;
           }
         else
           {
            minimum_rr =
               MathMin(
                  minimum_rr,
                  risk_reward);

            maximum_rr =
               MathMax(
                  maximum_rr,
                  risk_reward);
           }

         previous_target_price =
            ordered_target;
        }

      take_profit.minimum_risk_reward =
         minimum_rr;

      take_profit.maximum_risk_reward =
         maximum_rr;

      take_profit.valid =
         true;

      if(!FTSValidateEntryTakeProfitResult(
            take_profit,
            error_message))
        {
         take_profit.valid =
            false;

         take_profit.error_message =
            error_message;

         return(false);
        }

      if(m_config.require_all_take_profit_targets &&
         take_profit.valid_target_count !=
            FTS_MAX_ENTRY_TAKE_PROFITS)
        {
         error_message =
            "Entry configuration requires all take-profit targets.";

         take_profit.valid =
            false;

         take_profit.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Institutional Entry risk calculator.                            |
//+------------------------------------------------------------------+
class CFTSEntryRiskCalculator
  {
private:
   string                m_symbol;
   ENUM_TIMEFRAMES       m_timeframe;
   SFTSEntryEngineConfig m_config;

   double                m_point;

   bool                  m_initialized;

   //+------------------------------------------------------------------+
   //| Validate calculator state.                                      |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Risk Calculator is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0 ||
         !FTSIsValidTimeframe(
            m_timeframe) ||
         !MathIsValidNumber(
            m_point) ||
         m_point <= 0.0)
        {
         error_message =
            "Entry Risk Calculator state is invalid.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryRiskCalculator()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize calculator.                                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string            symbol,
      const ENUM_TIMEFRAMES   timeframe,
      SFTSEntryEngineConfig  &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Risk Calculator is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Entry Risk Calculator symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Entry Risk Calculator timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      const double point_value =
         FTSEntrySymbolPoint(
            symbol);

      if(point_value <= 0.0)
        {
         error_message =
            "Unable to resolve Entry Risk Calculator point size.";

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_point =
         point_value;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down calculator.                                          |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Calculate aggregate risk metrics.                               |
   //+------------------------------------------------------------------+
   bool Calculate(
      SFTSEntryPriceResult       &entry_price,
      SFTSEntryStopLossResult    &stop_loss,
      SFTSEntryTakeProfitResult  &take_profit,
      SFTSEntryRiskResult        &risk_result,
      string                     &error_message)
     {
      risk_result.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         risk_result.error_message =
            error_message;

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateEntryPriceResult(
            entry_price,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry price is invalid for risk calculation: %s",
               validation_error);

         risk_result.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryStopLossResult(
            stop_loss,
            validation_error))
        {
         error_message =
            StringFormat(
               "Stop loss is invalid for risk calculation: %s",
               validation_error);

         risk_result.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryTakeProfitResult(
            take_profit,
            validation_error))
        {
         error_message =
            StringFormat(
               "Take-profit result is invalid for risk calculation: %s",
               validation_error);

         risk_result.error_message =
            error_message;

         return(false);
        }

      const double risk_distance =
         MathAbs(
            entry_price.calculated_price-
            stop_loss.calculated_price);

      const double risk_points =
         risk_distance/
         m_point;

      if(!MathIsValidNumber(
            risk_distance) ||
         !MathIsValidNumber(
            risk_points) ||
         risk_distance <= 0.0 ||
         risk_points <= 0.0)
        {
         error_message =
            "Entry risk distance is invalid.";

         risk_result.error_message =
            error_message;

         return(false);
        }

      double minimum_reward =
         0.0;

      double maximum_reward =
         0.0;

      double minimum_rr =
         0.0;

      double maximum_rr =
         0.0;

      bool first_target =
         true;

      for(int i = 0;
          i < FTS_MAX_ENTRY_TAKE_PROFITS;
          i++)
        {
         if(!take_profit.targets[i].enabled)
            continue;

         const double reward_distance =
            take_profit.targets[i].reward_distance;

         const double risk_reward =
            reward_distance/
            risk_distance;

         if(first_target)
           {
            minimum_reward =
               reward_distance;

            maximum_reward =
               reward_distance;

            minimum_rr =
               risk_reward;

            maximum_rr =
               risk_reward;

            first_target =
               false;
           }
         else
           {
            minimum_reward =
               MathMin(
                  minimum_reward,
                  reward_distance);

            maximum_reward =
               MathMax(
                  maximum_reward,
                  reward_distance);

            minimum_rr =
               MathMin(
                  minimum_rr,
                  risk_reward);

            maximum_rr =
               MathMax(
                  maximum_rr,
                  risk_reward);
           }
        }

      if(first_target)
        {
         error_message =
            "No enabled take-profit target is available for risk calculation.";

         risk_result.error_message =
            error_message;

         return(false);
        }

      risk_result.entry_price =
         entry_price.calculated_price;

      risk_result.stop_loss_price =
         stop_loss.calculated_price;

      risk_result.risk_distance =
         risk_distance;

      risk_result.risk_points =
         risk_points;

      risk_result.minimum_reward_distance =
         minimum_reward;

      risk_result.maximum_reward_distance =
         maximum_reward;

      risk_result.minimum_risk_reward =
         minimum_rr;

      risk_result.maximum_risk_reward =
         maximum_rr;

      risk_result.risk_positive =
         risk_distance > 0.0;
         
      risk_result.minimum_rr_passed =
         minimum_rr+
         FTS_ENTRY_RR_EPSILON >=
         m_config.minimum_risk_reward;

      risk_result.valid =
         true;

      if(!FTSValidateEntryRiskResult(
            risk_result,
            error_message))
        {
         risk_result.valid =
            false;

         risk_result.error_message =
            error_message;

         return(false);
        }

      if(!risk_result.minimum_rr_passed)
        {
        
         error_message =
            StringFormat(
               "Minimum risk-to-reward %.12f is below required %.12f.",
                risk_result.minimum_risk_reward,
                m_config.minimum_risk_reward);

         risk_result.valid =
            false;

         risk_result.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Institutional Entry quality evaluator.                           |
//+------------------------------------------------------------------+
class CFTSEntryQualityEvaluator
  {
private:
   string                m_symbol;
   ENUM_TIMEFRAMES       m_timeframe;
   SFTSEntryEngineConfig m_config;

   bool                  m_initialized;

   //+------------------------------------------------------------------+
   //| Clamp quality score.                                            |
   //+------------------------------------------------------------------+
   double ClampScore(
      const double score)
     {
      return(
         MathMax(
            FTS_ENTRY_SCORE_MIN,
            MathMin(
               FTS_ENTRY_SCORE_MAX,
               score)));
     }

   //+------------------------------------------------------------------+
   //| Validate evaluator state.                                       |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Quality Evaluator is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0 ||
         !FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Entry Quality Evaluator state is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Score confirmation strength.                                    |
   //+------------------------------------------------------------------+
   double ScoreConfirmation(
      SFTSEntryConfirmationEvidence &confirmation)
     {
      return(
         MathMax(
            0.0,
            MathMin(
               35.0,
               confirmation.confirmation_score*
               0.35)));
     }

   //+------------------------------------------------------------------+
   //| Score entry location.                                           |
   //+------------------------------------------------------------------+
   double ScoreLocation(
      SFTSEntryPriceResult &entry_price)
     {
      if(entry_price.distance_points <= 0.0)
         return(20.0);

      const double maximum_distance =
         FTSEntryEffectiveMaxDistancePoints(
            m_symbol,
            m_timeframe,
            m_config);

      if(maximum_distance <= 0.0)
         return(0.0);

      const double distance_ratio =
         MathMin(
            1.0,
            entry_price.distance_points/
            maximum_distance);

      return(
         20.0*
         (1.0-
          distance_ratio));
     }

   //+------------------------------------------------------------------+
   //| Score stop quality.                                             |
   //+------------------------------------------------------------------+
   double ScoreStop(
      SFTSEntryStopLossResult &stop_loss)
     {
      double score =
         5.0;

      if(stop_loss.structurally_anchored)
         score +=
            10.0;

      if(stop_loss.buffer_points >= 0.0)
         score +=
            5.0;

      return(
         MathMin(
            20.0,
            score));
     }

   //+------------------------------------------------------------------+
   //| Score risk/reward quality.                                      |
   //+------------------------------------------------------------------+
   double ScoreRiskReward(
      SFTSEntryRiskResult &risk)
     {
      if(risk.minimum_risk_reward <= 0.0)
         return(0.0);

      const double rr_ratio =
         MathMin(
            1.0,
            risk.minimum_risk_reward/
            MathMax(
               1.0,
               m_config.target_risk_reward[
                  FTS_MAX_ENTRY_TAKE_PROFITS-1]));

      return(
         20.0*
         rr_ratio);
     }

   //+------------------------------------------------------------------+
   //| Score freshness.                                                |
   //+------------------------------------------------------------------+
   double ScoreFreshness(
      const int age_bars)
     {
      if(age_bars <= 0)
         return(5.0);

      const double expiration =
         (double)m_config.expiration_bars;

      if(expiration <= 0.0)
         return(0.0);

      const double age_ratio =
         MathMin(
            1.0,
            (double)age_bars/
            expiration);

      return(
         5.0*
         (1.0-
          age_ratio));
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryQualityEvaluator()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize evaluator.                                          |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string            symbol,
      const ENUM_TIMEFRAMES   timeframe,
      SFTSEntryEngineConfig  &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Quality Evaluator is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Entry Quality Evaluator symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Entry Quality Evaluator timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down evaluator.                                           |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Evaluate complete Entry quality.                                |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSEntryConfirmationEvidence &confirmation,
      SFTSEntryPriceResult          &entry_price,
      SFTSEntryStopLossResult       &stop_loss,
      SFTSEntryRiskResult           &risk,
      const int                      age_bars,
      SFTSEntryQualityResult        &quality_result,
      string                        &error_message)
     {
      quality_result.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         quality_result.error_message =
            error_message;

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateEntryConfirmationEvidence(
            confirmation,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry Confirmation evidence is invalid for quality evaluation: %s",
               validation_error);

         quality_result.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryPriceResult(
            entry_price,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry price is invalid for quality evaluation: %s",
               validation_error);

         quality_result.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryStopLossResult(
            stop_loss,
            validation_error))
        {
         error_message =
            StringFormat(
               "Stop loss is invalid for quality evaluation: %s",
               validation_error);

         quality_result.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryRiskResult(
            risk,
            validation_error))
        {
         error_message =
            StringFormat(
               "Risk result is invalid for quality evaluation: %s",
               validation_error);

         quality_result.error_message =
            error_message;

         return(false);
        }

      if(age_bars < 0)
        {
         error_message =
            "Entry quality age cannot be negative.";

         quality_result.error_message =
            error_message;

         return(false);
        }

      quality_result.confirmation_component =
         ScoreConfirmation(
            confirmation);

      quality_result.location_component =
         ScoreLocation(
            entry_price);

      quality_result.stop_component =
         ScoreStop(
            stop_loss);

      quality_result.risk_reward_component =
         ScoreRiskReward(
            risk);

      quality_result.freshness_component =
         ScoreFreshness(
            age_bars);

      quality_result.total_penalty =
         0.0;

      if(!confirmation.actionable)
         quality_result.total_penalty +=
            40.0;

      if(confirmation.structural_veto)
         quality_result.total_penalty +=
            100.0;

      if(!risk.minimum_rr_passed)
         quality_result.total_penalty +=
            30.0;

      if(age_bars >
         m_config.expiration_bars)
         quality_result.total_penalty +=
            25.0;

      quality_result.raw_score =
         quality_result.confirmation_component+
         quality_result.location_component+
         quality_result.stop_component+
         quality_result.risk_reward_component+
         quality_result.freshness_component-
         quality_result.total_penalty;

      quality_result.final_score =
         ClampScore(
            quality_result.raw_score);

      quality_result.threshold_passed =
         quality_result.final_score >=
         m_config.minimum_quality_score;

      quality_result.quality =
         FTSResolveEntryQuality(
            quality_result.final_score,
            !quality_result.threshold_passed);

      quality_result.explanation =
         StringFormat(
            "confirmation=%.2f location=%.2f stop=%.2f rr=%.2f freshness=%.2f penalty=%.2f final=%.2f threshold=%.2f",
            quality_result.confirmation_component,
            quality_result.location_component,
            quality_result.stop_component,
            quality_result.risk_reward_component,
            quality_result.freshness_component,
            quality_result.total_penalty,
            quality_result.final_score,
            m_config.minimum_quality_score);

      quality_result.valid =
         true;

      if(!FTSValidateEntryQualityResult(
            quality_result,
            error_message))
        {
         quality_result.valid =
            false;

         quality_result.error_message =
            error_message;

         return(false);
        }

      if(!quality_result.threshold_passed)
        {
         error_message =
            StringFormat(
               "Entry quality score %.2f is below minimum %.2f.",
               quality_result.final_score,
               m_config.minimum_quality_score);

         quality_result.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };
  
  //+------------------------------------------------------------------+
//| Calculate Entry age in timeframe bars.                           |
//+------------------------------------------------------------------+
int FTSCalculateEntryAgeBars(
   const datetime        creation_time,
   const datetime        reference_time,
   const ENUM_TIMEFRAMES timeframe)
  {
   if(creation_time <= 0 ||
      reference_time <= 0)
      return(-1);

   int timeframe_seconds =
      PeriodSeconds(
         FTSResolveTimeframe(
            timeframe));

   if(timeframe_seconds <= 0)
      return(-1);

   if(reference_time ==
      creation_time)
      return(0);

   if(reference_time >
      creation_time)
     {
      return(
         (int)(
            (reference_time-
             creation_time)/
            timeframe_seconds));
     }

   const long future_seconds =
      (long)creation_time-
      (long)reference_time;

   int future_bars =
      (int)(
         future_seconds/
         timeframe_seconds);

   if(future_bars < 1)
      future_bars =
         1;

   return(-future_bars);
  }

//+------------------------------------------------------------------+
//| Resolve Entry expiration timestamp.                              |
//+------------------------------------------------------------------+
datetime FTSResolveEntryExpirationTime(
   const datetime        creation_time,
   const ENUM_TIMEFRAMES timeframe,
   const int             expiration_bars)
  {
   if(creation_time <= 0 ||
      expiration_bars < 1)
      return(0);

   const int timeframe_seconds =
      PeriodSeconds(
         FTSResolveTimeframe(
            timeframe));

   if(timeframe_seconds <= 0)
      return(0);

   return(
      creation_time+
      (datetime)(
         timeframe_seconds*
         expiration_bars));
  }

//+------------------------------------------------------------------+
//| Validate one complete Entry Candidate.                           |
//+------------------------------------------------------------------+
bool FTSValidateEntryCandidate(
   SFTSEntryCandidate &candidate,
   string             &error_message)
  {
   error_message =
      "";

   if(!candidate.valid)
     {
      error_message =
         "Entry Candidate is not marked valid.";

      return(false);
     }

   if(candidate.candidate_id == 0)
     {
      error_message =
         "Entry Candidate identifier is invalid.";

      return(false);
     }

   if(StringLen(
         candidate.symbol) == 0)
     {
      error_message =
         "Entry Candidate symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         candidate.timeframe))
     {
      error_message =
         "Entry Candidate timeframe is invalid.";

      return(false);
     }

   if(!FTSIsValidEntryDirection(
         candidate.direction))
     {
      error_message =
         "Entry Candidate direction is invalid.";

      return(false);
     }

   if(candidate.creation_time <= 0 ||
      candidate.evidence_time <= 0 ||
      candidate.last_update_time <= 0 ||
      candidate.expiration_time <= 0)
     {
      error_message =
         "Entry Candidate timestamps are invalid.";

      return(false);
     }

   if(candidate.expiration_time <=
      candidate.creation_time)
     {
      error_message =
         "Entry Candidate expiration time must follow creation time.";

      return(false);
     }

   if(candidate.age_bars < 0 ||
      candidate.expiration_bars < 1 ||
      candidate.rejection_count < 0 ||
      candidate.hard_veto_count < 0 ||
      candidate.hard_veto_count >
         candidate.rejection_count)
     {
      error_message =
         "Entry Candidate counters are invalid.";

      return(false);
     }

   if(candidate.rejection_count !=
      ArraySize(
         candidate.rejections))
     {
      error_message =
         "Entry Candidate rejection count does not match its array.";

      return(false);
     }

   for(int i = 0;
       i < candidate.rejection_count;
       i++)
     {
      string rejection_error =
         "";

      if(!FTSValidateEntryRejection(
            candidate.rejections[i],
            rejection_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate rejection %d is invalid: %s",
               i,
               rejection_error);

         return(false);
        }
     }

   const int direction_flags =
      (candidate.buy_candidate ? 1 : 0)+
      (candidate.sell_candidate ? 1 : 0);

   if(direction_flags != 1)
     {
      error_message =
         "Entry Candidate requires exactly one directional flag.";

      return(false);
     }

   if(candidate.buy_candidate &&
      candidate.direction !=
         FTS_ENTRY_BUY)
     {
      error_message =
         "BUY Entry Candidate has mismatched direction.";

      return(false);
     }

   if(candidate.sell_candidate &&
      candidate.direction !=
         FTS_ENTRY_SELL)
     {
      error_message =
         "SELL Entry Candidate has mismatched direction.";

      return(false);
     }

   string confirmation_error =
      "";

   if(!FTSValidateEntryConfirmationEvidence(
         candidate.confirmation,
         confirmation_error))
     {
      error_message =
         StringFormat(
            "Entry Candidate Confirmation evidence is invalid: %s",
            confirmation_error);

      return(false);
     }

   if(!candidate.rejected &&
      !candidate.expired)
     {
      string price_error =
         "";

      if(!FTSValidateEntryPriceResult(
            candidate.entry_price,
            price_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate price is invalid: %s",
               price_error);

         return(false);
        }

      string stop_error =
         "";

      if(!FTSValidateEntryStopLossResult(
            candidate.stop_loss,
            stop_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate stop loss is invalid: %s",
               stop_error);

         return(false);
        }

      string take_profit_error =
         "";

      if(!FTSValidateEntryTakeProfitResult(
            candidate.take_profit,
            take_profit_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate take profit is invalid: %s",
               take_profit_error);

         return(false);
        }

      string risk_error =
         "";

      if(!FTSValidateEntryRiskResult(
            candidate.risk,
            risk_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate risk is invalid: %s",
               risk_error);

         return(false);
        }

      string quality_error =
         "";

      if(!FTSValidateEntryQualityResult(
            candidate.quality_result,
            quality_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate quality is invalid: %s",
               quality_error);

         return(false);
        }
     }

   if(candidate.active &&
      candidate.state !=
         FTS_ENTRY_CANDIDATE_ACTIVE)
     {
      error_message =
         "Active Entry Candidate has an inconsistent state.";

      return(false);
     }

   if(candidate.expired)
     {
      if(candidate.state !=
         FTS_ENTRY_CANDIDATE_EXPIRED)
        {
         error_message =
            "Expired Entry Candidate has an inconsistent state.";

         return(false);
        }

      if(candidate.expiration_reason ==
         FTS_ENTRY_EXPIRATION_NONE)
        {
         error_message =
            "Expired Entry Candidate has no expiration reason.";

         return(false);
        }
     }

   if(candidate.rejected &&
      candidate.state !=
         FTS_ENTRY_CANDIDATE_REJECTED)
     {
      error_message =
         "Rejected Entry Candidate has an inconsistent state.";

      return(false);
     }

   if(candidate.duplicate &&
      !candidate.rejected)
     {
      error_message =
         "Duplicate Entry Candidate must be rejected.";

      return(false);
     }

   if(candidate.actionable &&
      (!candidate.active ||
       candidate.rejected ||
       candidate.expired ||
       candidate.duplicate ||
       candidate.hard_veto_count > 0))
     {
      error_message =
         "Actionable Entry Candidate violates lifecycle constraints.";

      return(false);
     }

   if(candidate.risk_engine_approved)
     {
      error_message =
         "Phase 16 Entry Candidate cannot contain Risk Engine approval.";

      return(false);
     }

   if(candidate.IsRiskEligible() &&
      (!candidate.actionable ||
       !candidate.active ||
       candidate.rejected ||
       candidate.expired ||
       candidate.duplicate))
     {
      error_message =
         "Risk-eligible Entry Candidate violates safety constraints.";

      return(false);
     }

   if(StringLen(
         candidate.summary) == 0)
     {
      error_message =
         "Entry Candidate summary is empty.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Institutional Entry duplicate detector.                         |
//+------------------------------------------------------------------+
class CFTSEntryDuplicateDetector
  {
private:
   string                m_symbol;
   ENUM_TIMEFRAMES       m_timeframe;
   SFTSEntryEngineConfig m_config;

   double                m_point;

   bool                  m_initialized;

   //+------------------------------------------------------------------+
   //| Validate detector state.                                        |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Duplicate Detector is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0 ||
         !FTSIsValidTimeframe(
            m_timeframe) ||
         !MathIsValidNumber(
            m_point) ||
         m_point <= 0.0)
        {
         error_message =
            "Entry Duplicate Detector state is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether prices are materially equal.                     |
   //+------------------------------------------------------------------+
   bool PricesEqual(
      const double first_price,
      const double second_price)
     {
      if(!MathIsValidNumber(
            first_price) ||
         !MathIsValidNumber(
            second_price) ||
         first_price <= 0.0 ||
         second_price <= 0.0)
         return(false);

      return(
         MathAbs(
            first_price-
            second_price) <=
         m_point*
         0.5);
     }

   //+------------------------------------------------------------------+
   //| Return whether stored candidate is eligible for comparison.     |
   //+------------------------------------------------------------------+
   bool IsComparable(
      SFTSEntryCandidate &stored_candidate,
      const datetime      reference_time)
     {
      if(!stored_candidate.valid)
         return(false);

      if(stored_candidate.symbol !=
            m_symbol ||
         stored_candidate.timeframe !=
            m_timeframe)
         return(false);
         
       if(stored_candidate.state ==
           FTS_ENTRY_CANDIDATE_CANCELLED ||
              stored_candidate.state ==
              FTS_ENTRY_CANDIDATE_ARCHIVED)
         return(false);

      const int age_bars =
         FTSCalculateEntryAgeBars(
            stored_candidate.creation_time,
            reference_time,
            m_timeframe);

      return(
         age_bars >= 0 &&
         age_bars <=
         m_config.duplicate_lookback_bars);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryDuplicateDetector()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize detector.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string            symbol,
      const ENUM_TIMEFRAMES   timeframe,
      SFTSEntryEngineConfig  &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Duplicate Detector is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Entry Duplicate Detector symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Entry Duplicate Detector timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      const double point_value =
         FTSEntrySymbolPoint(
            symbol);

      if(point_value <= 0.0)
        {
         error_message =
            "Unable to resolve Entry Duplicate Detector point size.";

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_point =
         point_value;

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

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Detect duplicate candidate.                                     |
   //+------------------------------------------------------------------+
   bool IsDuplicate(
      SFTSEntryCandidate &candidate,
      SFTSEntryCandidate &history[],
      const int           history_count,
      const datetime      reference_time,
      int                &duplicate_index,
      string             &error_message)
     {
      duplicate_index =
         -1;

      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

      if(history_count < 0 ||
         history_count >
            ArraySize(
               history))
        {
         error_message =
            "Entry Duplicate Detector received an invalid history count.";

         return(false);
        }

      if(reference_time <= 0)
        {
         error_message =
            "Entry Duplicate Detector reference time is invalid.";

         return(false);
        }

      if(candidate.symbol !=
            m_symbol ||
         candidate.timeframe !=
            m_timeframe)
        {
         error_message =
            "Entry Duplicate Detector received mismatched candidate context.";

         return(false);
        }

      for(int i =
            history_count-1;
          i >= 0;
          i--)
        {
         if(!IsComparable(
               history[i],
               reference_time))
            continue;

         if(history[i].direction !=
            candidate.direction)
            continue;

         if(history[i].confirmation.context_fingerprint==
               candidate.confirmation.context_fingerprint &&
            StringLen(candidate.confirmation.context_fingerprint)>0 &&
            history[i].direction==candidate.direction)
           {
            duplicate_index=i;
            return(true);
           }

         if(history[i].confirmation.confirmation_id ==
               candidate.confirmation.confirmation_id &&
            history[i].confirmation.confirmation_id != 0)
           {
            duplicate_index =
               i;

            return(true);
           }

         if(history[i].confirmation.order_block_id ==
               candidate.confirmation.order_block_id &&
            history[i].confirmation.order_block_id != 0 &&
            PricesEqual(
               history[i].entry_price.calculated_price,
               candidate.entry_price.calculated_price))
           {
            duplicate_index =
               i;

            return(true);
           }

         if(history[i].evidence_time ==
               candidate.evidence_time &&
            PricesEqual(
               history[i].entry_price.calculated_price,
               candidate.entry_price.calculated_price))
           {
            duplicate_index =
               i;

            return(true);
           }
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Institutional Entry expiration engine.                          |
//+------------------------------------------------------------------+
class CFTSEntryExpirationEngine
  {
private:
   string                m_symbol;
   ENUM_TIMEFRAMES       m_timeframe;
   SFTSEntryEngineConfig m_config;

   double                m_point;

   bool                  m_initialized;

   //+------------------------------------------------------------------+
   //| Validate engine state.                                          |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Expiration Engine is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0 ||
         !FTSIsValidTimeframe(
            m_timeframe) ||
         !MathIsValidNumber(
            m_point) ||
         m_point <= 0.0)
        {
         error_message =
            "Entry Expiration Engine state is invalid.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryExpirationEngine()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize expiration engine.                                   |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string            symbol,
      const ENUM_TIMEFRAMES   timeframe,
      SFTSEntryEngineConfig  &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Expiration Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Entry Expiration Engine symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Entry Expiration Engine timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      const double point_value =
         FTSEntrySymbolPoint(
            symbol);

      if(point_value <= 0.0)
        {
         error_message =
            "Unable to resolve Entry Expiration Engine point size.";

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_point =
         point_value;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down expiration engine.                                    |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_point =
         0.0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Evaluate candidate expiration.                                  |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSEntryCandidate              &candidate,
      const datetime                   reference_time,
      const double                     market_price,
      const ulong                      current_confirmation_id,
      const bool                       order_block_still_valid,
      const string                     current_context_fingerprint,
      bool                            &expired,
      ENUM_FTS_ENTRY_EXPIRATION_REASON &expiration_reason,
      string                          &error_message)
     {
      expired =
         false;

      expiration_reason =
         FTS_ENTRY_EXPIRATION_NONE;

      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

      if(candidate.symbol !=
            m_symbol ||
         candidate.timeframe !=
            m_timeframe)
        {
         error_message =
            "Entry Expiration Engine received mismatched candidate context.";

         return(false);
        }

      if(reference_time <= 0)
        {
         error_message =
            "Entry Expiration Engine reference time is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0)
        {
         error_message =
            "Entry Expiration Engine market price is invalid.";

         return(false);
        }

      candidate.age_bars =
         FTSCalculateEntryAgeBars(
            candidate.creation_time,
            reference_time,
            m_timeframe);

      if(m_config.reject_expired_candidates &&
         candidate.age_bars >=
            candidate.expiration_bars)
        {
         expired =
            true;

         expiration_reason =
            FTS_ENTRY_EXPIRATION_AGE_BARS;

         return(true);
        }

      if(current_confirmation_id != 0 &&
         candidate.confirmation.confirmation_id !=
            current_confirmation_id)
        {
         expired =
            true;

         expiration_reason =
            FTS_ENTRY_EXPIRATION_CONFIRMATION_CHANGED;

         return(true);
        }

      if(!order_block_still_valid &&
         candidate.confirmation.order_block_id != 0)
        {
         expired =
            true;

         expiration_reason =
            FTS_ENTRY_EXPIRATION_ORDER_BLOCK_INVALIDATED;

         return(true);
        }

      if(StringLen(current_context_fingerprint)>0 &&
         candidate.confirmation.context_fingerprint!=
            current_context_fingerprint)
        {
         expired=true;
         expiration_reason=
            FTS_ENTRY_EXPIRATION_CONTEXT_CHANGED;
         return(true);
        }

      const double distance_points =
         MathAbs(
            market_price-
            candidate.entry_price.calculated_price)/
         m_point;

      if(distance_points >
         FTSEntryEffectiveMaxDistancePoints(
            m_symbol,
            m_timeframe,
            m_config))
        {
         expired =
            true;

         expiration_reason =
            FTS_ENTRY_EXPIRATION_PRICE_MOVED_AWAY;

         return(true);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Expire candidate in place.                                      |
   //+------------------------------------------------------------------+
   bool ApplyExpiration(
      SFTSEntryCandidate               &candidate,
      const ENUM_FTS_ENTRY_EXPIRATION_REASON expiration_reason,
      const datetime                    update_time,
      string                           &error_message)
     {
      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

      if(expiration_reason ==
         FTS_ENTRY_EXPIRATION_NONE)
        {
         error_message =
            "Entry expiration reason is undefined.";

         return(false);
        }

      if(update_time <= 0)
        {
         error_message =
            "Entry expiration update time is invalid.";

         return(false);
        }

      candidate.expired =
         true;

      candidate.active =
         false;

      candidate.actionable =
         false;

      candidate.rejected =
         false;

      candidate.state =
         FTS_ENTRY_CANDIDATE_EXPIRED;

      candidate.expiration_reason =
         expiration_reason;

      candidate.last_update_time =
         update_time;

      candidate.risk_engine_approved =
         false;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Complete Entry Candidate Builder.                               |
//+------------------------------------------------------------------+
class CFTSEntryCandidateBuilder
  {
private:
   string                m_symbol;
   ENUM_TIMEFRAMES       m_timeframe;
   SFTSEntryEngineConfig m_config;

   CFTSEntryDuplicateDetector m_duplicate_detector;
   CFTSEntryExpirationEngine  m_expiration_engine;

   ulong                 m_next_candidate_id;

   bool                  m_initialized;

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
   //| Validate builder state.                                         |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Candidate Builder is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0 ||
         !FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Entry Candidate Builder state is invalid.";

         return(false);
        }

      if(!m_duplicate_detector.IsInitialized() ||
         !m_expiration_engine.IsInitialized())
        {
         error_message =
            "Entry Candidate Builder subcomponents are not initialized.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append one rejection.                                           |
   //+------------------------------------------------------------------+
   bool AppendRejection(
      SFTSEntryCandidate                    &candidate,
      const ENUM_FTS_ENTRY_REJECTION_REASON reason,
      const string                          message,
      const double                          penalty,
      const bool                            hard_veto,
      string                               &error_message)
     {
      error_message =
         "";

      if(candidate.rejection_count >=
         FTS_MAX_ENTRY_REJECTIONS)
        {
         error_message =
            "Entry rejection capacity has been reached.";

         return(false);
        }

      const int new_size =
         candidate.rejection_count+
         1;

      if(ArrayResize(
            candidate.rejections,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Entry rejection storage.";

         return(false);
        }

      SFTSEntryRejection rejection;
      rejection.Reset();

      rejection.reason =
         reason;

      rejection.message =
         message;

      rejection.penalty =
         MathMax(
            0.0,
            MathMin(
               FTS_ENTRY_SCORE_MAX,
               penalty));

      rejection.hard_veto =
         hard_veto;

      rejection.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateEntryRejection(
            rejection,
            validation_error))
        {
         ArrayResize(
            candidate.rejections,
            candidate.rejection_count);

         error_message =
            validation_error;

         return(false);
        }

      candidate.rejections[
         candidate.rejection_count] =
         rejection;

      candidate.rejection_count++;

      if(hard_veto)
         candidate.hard_veto_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve candidate rejection state.                              |
   //+------------------------------------------------------------------+
   void RejectCandidate(
      SFTSEntryCandidate &candidate)
     {
      candidate.state =
         FTS_ENTRY_CANDIDATE_REJECTED;

      candidate.active =
         false;

      candidate.actionable =
         false;

      candidate.rejected =
         true;

      candidate.expired =
         false;

      candidate.risk_engine_approved =
         false;

      candidate.quality =
         FTS_ENTRY_QUALITY_REJECTED;
     }

   //+------------------------------------------------------------------+
   //| Build candidate summary.                                        |
   //+------------------------------------------------------------------+
   string BuildSummary(
      SFTSEntryCandidate &candidate)
     {
      return(
         StringFormat(
            "direction=%s state=%s quality=%s quality_score=%.2f "
            "entry=%.10f stop=%.10f tp1=%.10f tp2=%.10f tp3=%.10f "
            "min_rr=%.2f max_rr=%.2f age_bars=%d expiration_bars=%d "
            "duplicate=%s expired=%s rejected=%s actionable=%s "
            "risk_eligible=%s risk_engine_approved=%s",
            FTSEntryDirectionToString(
               candidate.direction),
            FTSEntryCandidateStateToString(
               candidate.state),
            FTSEntryQualityToString(
               candidate.quality),
            candidate.quality_result.final_score,
            candidate.entry_price.calculated_price,
            candidate.stop_loss.calculated_price,
            candidate.take_profit.targets[0].target_price,
            candidate.take_profit.targets[1].target_price,
            candidate.take_profit.targets[2].target_price,
            candidate.risk.minimum_risk_reward,
            candidate.risk.maximum_risk_reward,
            candidate.age_bars,
            candidate.expiration_bars,
            candidate.duplicate ?
               "true" :
               "false",
            candidate.expired ?
               "true" :
               "false",
            candidate.rejected ?
               "true" :
               "false",
            candidate.actionable ?
               "true" :
               "false",
            candidate.IsRiskEligible() ?
               "true" :
               "false",
            candidate.risk_engine_approved ?
               "true" :
               "false"));
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryCandidateBuilder()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_next_candidate_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize builder.                                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string            symbol,
      const ENUM_TIMEFRAMES   timeframe,
      SFTSEntryEngineConfig  &configuration,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Candidate Builder is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Entry Candidate Builder symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Entry Candidate Builder timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      if(!m_duplicate_detector.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
         return(false);

      if(!m_expiration_engine.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         m_duplicate_detector.Shutdown();

         return(false);
        }

      m_next_candidate_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down builder.                                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_expiration_engine.Shutdown();
      m_duplicate_detector.Shutdown();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_next_candidate_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Build complete candidate.                                       |
   //+------------------------------------------------------------------+
   bool Build(
      SFTSConfirmationResult          &confirmation_result,
      SFTSEntryConfirmationEvidence   &confirmation_evidence,
      const ENUM_FTS_ENTRY_DIRECTION   direction,
      SFTSEntryPriceResult            &entry_price,
      SFTSEntryStopLossResult         &stop_loss,
      SFTSEntryTakeProfitResult       &take_profit,
      SFTSEntryRiskResult             &risk,
      SFTSEntryQualityResult          &quality_result,
      SFTSEntryCandidate              &history[],
      const int                        history_count,
      const datetime                   reference_time,
      const double                     market_price,
      SFTSEntryCandidate              &candidate,
      string                          &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         candidate.error_message =
            error_message;

         return(false);
        }

      if(!FTSIsValidEntryDirection(
            direction))
        {
         error_message =
            "Entry Candidate Builder received an invalid direction.";

         candidate.error_message =
            error_message;

         return(false);
        }

      if(history_count < 0 ||
         history_count >
            ArraySize(
               history))
        {
         error_message =
            "Entry Candidate Builder received an invalid history count.";

         candidate.error_message =
            error_message;

         return(false);
        }

      if(reference_time <= 0 ||
         !MathIsValidNumber(
            market_price) ||
         market_price <= 0.0)
        {
         error_message =
            "Entry Candidate Builder reference time or market price is invalid.";

         candidate.error_message =
            error_message;

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateConfirmationResult(
            confirmation_result,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate Confirmation result is invalid: %s",
               validation_error);

         candidate.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryConfirmationEvidence(
            confirmation_evidence,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate Confirmation evidence is invalid: %s",
               validation_error);

         candidate.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryPriceResult(
            entry_price,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate price is invalid: %s",
               validation_error);

         candidate.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryStopLossResult(
            stop_loss,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate stop loss is invalid: %s",
               validation_error);

         candidate.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryTakeProfitResult(
            take_profit,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate take profit is invalid: %s",
               validation_error);

         candidate.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryRiskResult(
            risk,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate risk is invalid: %s",
               validation_error);

         candidate.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryQualityResult(
            quality_result,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate quality is invalid: %s",
               validation_error);

         candidate.error_message =
            error_message;

         return(false);
        }

      if(confirmation_result.symbol !=
            m_symbol ||
         confirmation_result.timeframe !=
            m_timeframe)
        {
         error_message =
            "Entry Candidate Confirmation context is mismatched.";

         candidate.error_message =
            error_message;

         return(false);
        }

      if(m_next_candidate_id == 0)
        {
         error_message =
            "Entry Candidate identifier overflow.";

         candidate.error_message =
            error_message;

         return(false);
        }

      candidate.candidate_id =
         m_next_candidate_id;

      m_next_candidate_id++;

      candidate.symbol =
         m_symbol;

      candidate.timeframe =
         m_timeframe;

      candidate.direction =
         direction;

      candidate.order_style =
         m_config.order_style;

      candidate.state =
         FTS_ENTRY_CANDIDATE_CREATED;

      candidate.confirmation =
         confirmation_evidence;

      candidate.entry_price =
         entry_price;

      candidate.stop_loss =
         stop_loss;

      candidate.take_profit =
         take_profit;

      candidate.risk =
         risk;

      candidate.quality_result =
         quality_result;

      candidate.quality =
         quality_result.quality;

      candidate.creation_time =
         reference_time;

      candidate.evidence_time =
         confirmation_evidence.evidence_time;

      candidate.activation_time =
         reference_time;

      candidate.expiration_bars =
         m_config.expiration_bars;

      candidate.expiration_time =
         FTSResolveEntryExpirationTime(
            candidate.creation_time,
            m_timeframe,
            candidate.expiration_bars);

      candidate.last_update_time =
         reference_time;

      candidate.creation_bar_shift =
         0;

      candidate.age_bars =
         0;

      candidate.expiration_reason =
         FTS_ENTRY_EXPIRATION_NONE;

      candidate.buy_candidate =
         direction ==
         FTS_ENTRY_BUY;

      candidate.sell_candidate =
         direction ==
         FTS_ENTRY_SELL;

      candidate.active =
         true;

      candidate.actionable =
         confirmation_evidence.actionable &&
         quality_result.threshold_passed &&
         risk.minimum_rr_passed;

      candidate.duplicate =
         false;

      candidate.expired =
         false;

      candidate.rejected =
         false;

      candidate.risk_engine_approved =
         false;

      if(m_config.reject_structural_veto &&
         confirmation_evidence.structural_veto)
        {
         if(!AppendRejection(
               candidate,
               FTS_ENTRY_REJECTION_STRUCTURAL_VETO,
               "Entry Candidate contains a structural veto.",
               100.0,
               true,
               error_message))
           {
            candidate.error_message =
               error_message;

            return(false);
           }

         RejectCandidate(
            candidate);
        }

      if(candidate.actionable &&
         m_config.reject_duplicate_candidates)
        {
         int duplicate_index =
            -1;

         string duplicate_error =
            "";

         const bool duplicate =
            m_duplicate_detector.IsDuplicate(
               candidate,
               history,
               history_count,
               reference_time,
               duplicate_index,
               duplicate_error);

         if(StringLen(
               duplicate_error) > 0)
           {
            candidate.error_message =
               duplicate_error;

            error_message =
               duplicate_error;

            return(false);
           }

         if(duplicate)
           {
            candidate.duplicate =
               true;

            if(!AppendRejection(
                  candidate,
                  FTS_ENTRY_REJECTION_DUPLICATE,
                  StringFormat(
                     "Entry Candidate duplicates history index %d.",
                     duplicate_index),
                  0.0,
                  false,
                  error_message))
              {
               candidate.error_message =
                  error_message;

               return(false);
              }

            RejectCandidate(
               candidate);
           }
        }

      if(candidate.actionable &&
         m_config.reject_expired_candidates)
        {
         bool expired =
            false;

         ENUM_FTS_ENTRY_EXPIRATION_REASON expiration_reason =
            FTS_ENTRY_EXPIRATION_NONE;

         if(!m_expiration_engine.Evaluate(
               candidate,
               reference_time,
               market_price,
               confirmation_evidence.confirmation_id,
               true,
               confirmation_evidence.context_fingerprint,
               expired,
               expiration_reason,
               error_message))
           {
            candidate.error_message =
               error_message;

            return(false);
           }

         if(expired)
           {
            if(!AppendRejection(
                  candidate,
                  FTS_ENTRY_REJECTION_EXPIRED,
                  "Entry Candidate expired during construction.",
                  0.0,
                  false,
                  error_message))
              {
               candidate.error_message =
                  error_message;

               return(false);
              }

            if(!m_expiration_engine.ApplyExpiration(
                  candidate,
                  expiration_reason,
                  reference_time,
                  error_message))
              {
               candidate.error_message =
                  error_message;

               return(false);
              }
           }
        }

      if(!candidate.rejected &&
         !candidate.expired)
        {
         if(!candidate.actionable)
           {
            if(!AppendRejection(
                  candidate,
                  FTS_ENTRY_REJECTION_CONFIRMATION_NOT_ACTIONABLE,
                  "Entry Candidate failed actionable confirmation, quality, or RR requirements.",
                  0.0,
                  false,
                  error_message))
              {
               candidate.error_message =
                  error_message;

               return(false);
              }

            RejectCandidate(
               candidate);
           }
         else
           {
            candidate.state =
               FTS_ENTRY_CANDIDATE_ACTIVE;

            candidate.active =
               true;

            candidate.actionable =
               true;

            candidate.rejected =
               false;

            candidate.expired =
               false;
           }
        }

      candidate.summary =
         BuildSummary(
            candidate);

      candidate.valid =
         true;

      if(!FTSValidateEntryCandidate(
            candidate,
            validation_error))
        {
         candidate.valid =
            false;

         candidate.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh expiration status of an existing candidate.             |
   //+------------------------------------------------------------------+
   bool RefreshExpiration(
      SFTSEntryCandidate &candidate,
      const datetime      reference_time,
      const double        market_price,
      const ulong         current_confirmation_id,
      const bool          order_block_still_valid,
      const string        current_context_fingerprint,
      string             &error_message)
     {
      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

      bool expired =
         false;

      ENUM_FTS_ENTRY_EXPIRATION_REASON expiration_reason =
         FTS_ENTRY_EXPIRATION_NONE;

      if(!m_expiration_engine.Evaluate(
            candidate,
            reference_time,
            market_price,
            current_confirmation_id,
            order_block_still_valid,
            current_context_fingerprint,
            expired,
            expiration_reason,
            error_message))
         return(false);

      candidate.last_update_time =
         reference_time;

      if(!expired)
         return(true);

      if(candidate.expired)
         return(true);

      if(!AppendRejection(
            candidate,
            FTS_ENTRY_REJECTION_EXPIRED,
            "Entry Candidate expired after creation.",
            0.0,
            false,
            error_message))
         return(false);

      if(!m_expiration_engine.ApplyExpiration(
            candidate,
            expiration_reason,
            reference_time,
            error_message))
         return(false);

      candidate.summary =
         BuildSummary(
            candidate);

      candidate.valid =
         true;

      return(
         FTSValidateEntryCandidate(
            candidate,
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
   //| Return next candidate ID.                                       |
   //+------------------------------------------------------------------+
   ulong NextCandidateId()
     {
      return(m_next_candidate_id);
     }
  };
  
  
 //+------------------------------------------------------------------+
//| Scheduled Entry execution audit.                                |
//+------------------------------------------------------------------+
struct SFTSEntryScheduledEvaluationAudit
  {
   ulong permit_id;
   ulong confirmation_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;

   datetime closed_bar_time;
   datetime issue_time;
   datetime reservation_time;
   datetime consumption_time;

   ENUM_FTS_SCHEDULE_DECISION issue_decision;
   ENUM_FTS_SCHEDULE_DECISION reservation_decision;
   ENUM_FTS_SCHEDULE_DECISION consumption_decision;
   ENUM_FTS_SCHEDULE_PERMIT_STATE final_permit_state;

   string confirmation_fingerprint;
   string context_fingerprint;
   string order_block_fingerprint;
   string fvg_snapshot_fingerprint;
   string permit_fingerprint;

   bool confirmation_permit_consumed;
   bool entry_permit_issued;
   bool entry_permit_reserved;
   bool engine_evaluated;
   bool candidate_committed;
   bool entry_permit_consumed;

   bool risk_approval_created;
   bool broker_operation_performed;
   bool trading_authority_enabled;

   bool successful;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      permit_id=0;
      confirmation_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      closed_bar_time=0;
      issue_time=0;
      reservation_time=0;
      consumption_time=0;

      issue_decision=FTS_SCHEDULE_DECISION_NONE;
      reservation_decision=FTS_SCHEDULE_DECISION_NONE;
      consumption_decision=FTS_SCHEDULE_DECISION_NONE;
      final_permit_state=FTS_SCHEDULE_PERMIT_NONE;

      confirmation_fingerprint="";
      context_fingerprint="";
      order_block_fingerprint="";
      fvg_snapshot_fingerprint="";
      permit_fingerprint="";

      confirmation_permit_consumed=false;
      entry_permit_issued=false;
      entry_permit_reserved=false;
      engine_evaluated=false;
      candidate_committed=false;
      entry_permit_consumed=false;

      risk_approval_created=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;

      successful=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         permit_id==0 ||
         confirmation_id==0 ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         closed_bar_time<=0 ||
         issue_time<=0 ||
         reservation_time<=issue_time ||
         consumption_time<reservation_time ||
         StringLen(confirmation_fingerprint)==0 ||
         StringLen(context_fingerprint)==0 ||
         StringLen(order_block_fingerprint)==0 ||
         StringLen(fvg_snapshot_fingerprint)==0 ||
         StringLen(permit_fingerprint)==0 ||
         risk_approval_created ||
         broker_operation_performed ||
         trading_authority_enabled)
        {
         validation_error=
            "Scheduled Entry audit identity or safety state is invalid.";
         return(false);
        }

      if(successful &&
         (!confirmation_permit_consumed ||
          !entry_permit_issued ||
          !entry_permit_reserved ||
          !engine_evaluated ||
          !candidate_committed ||
          !entry_permit_consumed ||
          final_permit_state!=FTS_SCHEDULE_PERMIT_CONSUMED))
        {
         validation_error=
            "Successful scheduled Entry lacks complete permit lifecycle.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Complete institutional Entry Engine orchestrator.                |
//+------------------------------------------------------------------+
class CFTSEntryEngine : public CFTSModule
  {
private:
   string                       m_symbol;
   ENUM_TIMEFRAMES              m_timeframe;

   SFTSEntryEngineConfig        m_config;
   ENUM_FTS_ENTRY_ENGINE_STATE  m_state;

   CFTSEntryConfirmationAdapter m_confirmation_adapter;
   CFTSEntryPriceCalculator     m_price_calculator;
   CFTSEntryStopLossCalculator  m_stop_loss_calculator;
   CFTSEntryTakeProfitCalculator m_take_profit_calculator;
   CFTSEntryRiskCalculator      m_risk_calculator;
   CFTSEntryQualityEvaluator    m_quality_evaluator;
   CFTSEntryCandidateBuilder    m_candidate_builder;

   SFTSEntryCandidate           m_candidates[];

   SFTSEntryStatistics          m_statistics;
   SFTSEntryEngineSnapshot      m_snapshot;

   CFTSRuntimeContext          *m_runtime_context;
   CFTSConfirmationEngine      *m_confirmation_engine;
   CFTSConfirmationEntrySchedulingCoordinator *m_scheduling_coordinator;

   SFTSEntrySchedulePermit      m_active_entry_permit;
   bool                         m_entry_permit_reserved;

   CFTSLogger                  *m_logger;
   CFTSErrorHandler            *m_error_handler;
   CFTSPerformanceMonitor      *m_performance_monitor;
   CFTSEventBus                *m_event_bus;

   ulong                        m_evaluation_cycle;

   datetime                     m_initialization_time;
   datetime                     m_last_evaluation_time;
   datetime                     m_last_success_time;
   datetime                     m_last_failure_time;

   string                       m_last_error;

   bool                         m_configured;
   bool                         m_initialized;
   bool                         m_running;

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
   //| Validate configured dependencies.                               |
   //+------------------------------------------------------------------+
   bool ValidateDependencies(
      string &error_message)
     {
      error_message =
         "";

      if(m_runtime_context == NULL)
        {
         error_message =
            "Entry Engine Runtime Context dependency is null.";

         return(false);
        }

      if(m_confirmation_engine == NULL)
        {
         error_message =
            "Entry Engine Confirmation Engine dependency is null.";

         return(false);
        }

      if(!m_runtime_context.IsInitialized())
        {
         error_message =
            "Entry Engine Runtime Context is not initialized.";

         return(false);
        }

      if(!m_confirmation_engine.IsInitialized())
        {
         error_message =
            "Confirmation Engine is not initialized.";

         return(false);
        }

      if(!m_confirmation_engine.IsRunning())
        {
         error_message =
            "Confirmation Engine is not running.";

         return(false);
        }

      if(!m_confirmation_engine.IsValid())
        {
         error_message =
            "Confirmation Engine is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate initialized Entry Engine state.                        |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Engine is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0)
        {
         error_message =
            "Entry Engine symbol is empty.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Entry Engine timeframe is invalid.";

         return(false);
        }

      if(!m_confirmation_adapter.IsInitialized() ||
         !m_price_calculator.IsInitialized() ||
         !m_stop_loss_calculator.IsInitialized() ||
         !m_take_profit_calculator.IsInitialized() ||
         !m_risk_calculator.IsInitialized() ||
         !m_quality_evaluator.IsInitialized() ||
         !m_candidate_builder.IsInitialized())
        {
         error_message =
            "One or more Entry Engine subcomponents are not initialized.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Record elapsed operation time.                                  |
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
   //| Record a failed engine operation.                               |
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
         FTS_ENTRY_ENGINE_FAILED;

      if(m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_GENERAL,
            "EntryEngine",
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
   //| Resolve current market price.                                   |
   //+------------------------------------------------------------------+
   bool ResolveMarketPrice(
      SFTSConfirmationResult &confirmation,
      double                 &market_price,
      string                 &error_message)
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

      if(confirmation.structure_evidence.valid &&
         MathIsValidNumber(
            confirmation.structure_evidence.confirmation_price) &&
         confirmation.structure_evidence.confirmation_price > 0.0)
        {
         market_price =
            confirmation.structure_evidence.confirmation_price;

         return(true);
        }

      if(confirmation.order_block_evidence.valid &&
         MathIsValidNumber(
            confirmation.order_block_evidence.midpoint) &&
         confirmation.order_block_evidence.midpoint > 0.0)
        {
         market_price =
            confirmation.order_block_evidence.midpoint;

         return(true);
        }

      error_message =
         "Unable to resolve a valid Entry Engine market price.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Calculate confirmation age in Entry timeframe bars.             |
   //+------------------------------------------------------------------+
   int ResolveConfirmationAgeBars(
      SFTSConfirmationResult &confirmation,
      const datetime          reference_time)
     {
      datetime evidence_time =
         confirmation.evidence_time;

      if(evidence_time <= 0)
         evidence_time =
            confirmation.evaluation_time;

      return(
         FTSCalculateEntryAgeBars(
            evidence_time,
            reference_time,
            m_timeframe));
     }

   //+------------------------------------------------------------------+
   //| Return latest candidate index.                                  |
   //+------------------------------------------------------------------+
   int LatestCandidateIndex()
     {
      const int candidate_count =
         ArraySize(
            m_candidates);

      if(candidate_count <= 0)
         return(-1);

      return(
         candidate_count-1);
     }

   //+------------------------------------------------------------------+
   //| Persist one complete candidate.                                 |
   //+------------------------------------------------------------------+
   bool CommitCandidate(
      SFTSEntryCandidate &candidate,
      string             &error_message)
     {
      error_message =
         "";

      if(ArraySize(
            m_candidates) >=
         FTS_MAX_ENTRY_CANDIDATES)
        {
         error_message =
            "Persistent Entry Candidate capacity has been reached.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateEntryCandidate(
            candidate,
            validation_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate cannot be persisted: %s",
               validation_error);

         return(false);
        }

      const int candidate_count =
         ArraySize(
            m_candidates);

      if(ArrayResize(
            m_candidates,
            candidate_count+1) !=
         candidate_count+1)
        {
         error_message =
            "Unable to expand persistent Entry Candidate storage.";

         return(false);
        }

      m_candidates[candidate_count] =
         candidate;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update cumulative Entry statistics.                             |
   //+------------------------------------------------------------------+
   void UpdateCandidateStatistics(
      SFTSEntryCandidate &candidate)
     {
      m_statistics.candidates_created++;

      m_statistics.last_candidate_time =
         candidate.creation_time;

      if(candidate.buy_candidate)
        {
         m_statistics.buy_candidates++;

         m_statistics.last_buy_candidate_time =
            candidate.creation_time;
        }

      if(candidate.sell_candidate)
        {
         m_statistics.sell_candidates++;

         m_statistics.last_sell_candidate_time =
            candidate.creation_time;
        }

      if(candidate.rejected)
        {
         m_statistics.rejected_candidates++;

         m_statistics.last_rejection_time =
            candidate.last_update_time;
        }

      if(candidate.expired)
         m_statistics.expired_candidates++;

      if(candidate.duplicate)
         m_statistics.duplicate_candidates++;

      if(candidate.IsRiskEligible())
         m_statistics.risk_eligible_candidates++;

      for(int i = 0;
          i < candidate.rejection_count;
          i++)
        {
         switch(candidate.rejections[i].reason)
           {
            case FTS_ENTRY_REJECTION_CONFIRMATION_MISSING:
            case FTS_ENTRY_REJECTION_CONFIRMATION_INVALID:
            case FTS_ENTRY_REJECTION_CONFIRMATION_NOT_ACTIONABLE:
               m_statistics.confirmation_rejections++;
               break;

            case FTS_ENTRY_REJECTION_STRUCTURAL_VETO:
               m_statistics.structural_veto_rejections++;
               break;

            case FTS_ENTRY_REJECTION_ENTRY_PRICE_INVALID:
            case FTS_ENTRY_REJECTION_ENTRY_TOO_FAR:
               m_statistics.entry_price_rejections++;
               break;

            case FTS_ENTRY_REJECTION_STOP_LOSS_INVALID:
            case FTS_ENTRY_REJECTION_RISK_DISTANCE_INVALID:
               m_statistics.stop_loss_rejections++;
               break;

            case FTS_ENTRY_REJECTION_TAKE_PROFIT_INVALID:
               m_statistics.take_profit_rejections++;
               break;

            case FTS_ENTRY_REJECTION_RISK_REWARD_LOW:
               m_statistics.risk_reward_rejections++;
               break;

            case FTS_ENTRY_REJECTION_EXPIRED:
               m_statistics.expiration_rejections++;
               break;

            case FTS_ENTRY_REJECTION_DUPLICATE:
               m_statistics.duplicate_rejections++;
               break;

            default:
               break;
           }
        }

      const double quality_score =
         candidate.quality_result.final_score;

      if(m_statistics.candidates_created == 1)
        {
         m_statistics.highest_quality_score =
            quality_score;

         m_statistics.lowest_quality_score =
            quality_score;
        }
      else
        {
         if(quality_score >
            m_statistics.highest_quality_score)
            m_statistics.highest_quality_score =
               quality_score;

         if(quality_score <
            m_statistics.lowest_quality_score)
            m_statistics.lowest_quality_score =
               quality_score;
        }

      m_statistics.cumulative_quality_score +=
         quality_score;
     }

   //+------------------------------------------------------------------+
   //| Publish candidate or rejection event.                           |
   //+------------------------------------------------------------------+
   bool PublishCandidateEvent(
      SFTSEntryCandidate &candidate)
     {
      if(!m_config.publish_events ||
         m_event_bus == NULL)
         return(true);

      SFTSEvent event;
      event.Reset();

      event.type =
         FTS_EVENT_CUSTOM;

      event.priority =
         candidate.IsRiskEligible() ?
         FTS_EVENT_PRIORITY_HIGH :
         FTS_EVENT_PRIORITY_NORMAL;

      event.dispatch_mode =
         FTS_EVENT_DISPATCH_SYNCHRONOUS;

      event.source =
         "EntryEngine";

      event.symbol =
         candidate.symbol;

      event.timeframe =
         candidate.timeframe;

      event.datetime_value_1 =
         candidate.creation_time;

      event.datetime_value_2 =
         candidate.expiration_time;

      event.double_value_1 =
         candidate.entry_price.calculated_price;

      event.double_value_2 =
         candidate.stop_loss.calculated_price;

      event.integer_value_1 =
         (long)candidate.direction;

      event.integer_value_2 =
         (long)candidate.quality;

      event.text_value_1 =
         candidate.IsRiskEligible() ?
         "ENTRY_CANDIDATE_RISK_ELIGIBLE" :
         candidate.expired ?
         "ENTRY_CANDIDATE_EXPIRED" :
         candidate.rejected ?
         "ENTRY_CANDIDATE_REJECTED" :
         "ENTRY_CANDIDATE_NON_ACTIONABLE";

      event.text_value_2 =
         candidate.summary;

      string publish_error =
         "";

      if(m_event_bus.Publish(
            event,
            publish_error))
        {
         if(candidate.IsRiskEligible())
            m_statistics.published_candidate_events++;
         else
            m_statistics.published_rejection_events++;

         return(true);
        }

      m_statistics.publication_failures++;

      if(m_logger != NULL)
        {
         m_logger.Warn(
            FTS_CATEGORY_GENERAL,
            "EntryEngine",
            StringFormat(
               "Entry Candidate event publication failed: %s",
               publish_error));
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Log candidate according to configuration.                       |
   //+------------------------------------------------------------------+
   void LogCandidate(
      SFTSEntryCandidate &candidate)
     {
      if(m_logger == NULL)
         return;

      if(candidate.IsRiskEligible() &&
         m_config.log_candidates)
        {
         m_logger.Info(
            FTS_CATEGORY_GENERAL,
            "EntryEngine",
            StringFormat(
               "Risk-eligible Entry Candidate: %s",
               FTSEntryCandidateToString(
                  candidate)));

         return;
        }

      if(candidate.expired &&
         m_config.log_expirations)
        {
         m_logger.Warn(
            FTS_CATEGORY_GENERAL,
            "EntryEngine",
            StringFormat(
               "Expired Entry Candidate: %s",
               FTSEntryCandidateToString(
                  candidate)));

         return;
        }

      if(candidate.rejected &&
         m_config.log_rejections)
        {
         m_logger.Warn(
            FTS_CATEGORY_GENERAL,
            "EntryEngine",
            StringFormat(
               "Rejected Entry Candidate: %s",
               FTSEntryCandidateToString(
                  candidate)));
        }
     }

   //+------------------------------------------------------------------+
   //| Rebuild public Entry Engine snapshot.                            |
   //+------------------------------------------------------------------+
   void UpdateSnapshot()
     {
      m_snapshot.symbol =
         m_symbol;

      m_snapshot.timeframe =
         m_timeframe;

      m_snapshot.state =
         m_state;

      m_snapshot.evaluation_cycle =
         m_evaluation_cycle;

      m_snapshot.candidate_count =
         (ulong)ArraySize(
            m_candidates);

      m_snapshot.initialization_time =
         m_initialization_time;

      m_snapshot.last_evaluation_time =
         m_last_evaluation_time;

      m_snapshot.last_success_time =
         m_last_success_time;

      m_snapshot.last_failure_time =
         m_last_failure_time;

      m_snapshot.latest_direction =
         FTS_ENTRY_DIRECTION_NONE;

      m_snapshot.latest_quality =
         FTS_ENTRY_QUALITY_NONE;

      m_snapshot.latest_candidate_time =
         0;

      m_snapshot.latest_entry_price =
         0.0;

      m_snapshot.latest_stop_loss =
         0.0;

      m_snapshot.latest_quality_score =
         0.0;

      m_snapshot.latest_minimum_risk_reward =
         0.0;

      m_snapshot.has_latest_candidate =
         false;

      m_snapshot.latest_candidate_actionable =
         false;

      m_snapshot.latest_candidate_risk_eligible =
         false;

      const int latest_index =
         LatestCandidateIndex();

      if(latest_index >= 0)
        {
         m_snapshot.latest_direction =
            m_candidates[latest_index].direction;

         m_snapshot.latest_quality =
            m_candidates[latest_index].quality;

         m_snapshot.latest_candidate_time =
            m_candidates[latest_index].creation_time;

         m_snapshot.latest_entry_price =
            m_candidates[latest_index].entry_price.calculated_price;

         m_snapshot.latest_stop_loss =
            m_candidates[latest_index].stop_loss.calculated_price;

         m_snapshot.latest_quality_score =
            m_candidates[latest_index].quality_result.final_score;

         m_snapshot.latest_minimum_risk_reward =
            m_candidates[latest_index].risk.minimum_risk_reward;

         m_snapshot.has_latest_candidate =
            true;

         m_snapshot.latest_candidate_actionable =
            m_candidates[latest_index].actionable;

         m_snapshot.latest_candidate_risk_eligible =
            m_candidates[latest_index].IsRiskEligible();
        }

      m_snapshot.configured =
         m_configured;

      m_snapshot.initialized =
         m_initialized;

      m_snapshot.running =
         m_running;

      m_snapshot.valid =
         m_initialized &&
         m_confirmation_adapter.IsInitialized() &&
         m_price_calculator.IsInitialized() &&
         m_stop_loss_calculator.IsInitialized() &&
         m_take_profit_calculator.IsInitialized() &&
         m_risk_calculator.IsInitialized() &&
         m_quality_evaluator.IsInitialized() &&
         m_candidate_builder.IsInitialized() &&
         m_runtime_context != NULL &&
         m_confirmation_engine != NULL;

      m_snapshot.operational =
         m_snapshot.valid &&
         m_running;

      m_snapshot.last_error =
         m_last_error;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryEngine()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_state =
         FTS_ENTRY_ENGINE_UNINITIALIZED;

      m_runtime_context =
         NULL;

      m_confirmation_engine =
         NULL;

      m_scheduling_coordinator =
         NULL;

      m_active_entry_permit.Reset();

      m_entry_permit_reserved =
         false;

      m_logger =
         NULL;

      m_error_handler =
         NULL;

      m_performance_monitor =
         NULL;

      m_event_bus =
         NULL;

      m_evaluation_cycle =
         0;

      m_initialization_time =
         0;

      m_last_evaluation_time =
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

      m_statistics.Reset();
      m_snapshot.Reset();

      ArrayFree(
         m_candidates);
     }

   //+------------------------------------------------------------------+
   //| Return module name.                                             |
   //+------------------------------------------------------------------+
   virtual string Name()
     {
      return(
         "EntryEngine");
     }

   //+------------------------------------------------------------------+
   //| Configure Entry Engine and dependencies.                        |
   //+------------------------------------------------------------------+
   bool Configure(
      const string             symbol,
      const ENUM_TIMEFRAMES    timeframe,
      SFTSEntryEngineConfig   &configuration,
      CFTSRuntimeContext      *runtime_context,
      CFTSConfirmationEngine  *confirmation_engine,
      CFTSLogger              *logger,
      CFTSErrorHandler        *error_handler,
      CFTSPerformanceMonitor  *performance_monitor,
      CFTSEventBus            *event_bus,
      string                  &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Entry Engine symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Entry Engine timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(runtime_context == NULL ||
         confirmation_engine == NULL)
        {
         error_message =
            "Entry Engine core dependencies cannot be null.";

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

      m_confirmation_engine =
         confirmation_engine;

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
         FTS_ENTRY_ENGINE_CONFIGURED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize all Entry Engine subcomponents.                      |
   //+------------------------------------------------------------------+
   virtual bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Engine is already initialized.";

         return(false);
        }

      if(!m_configured)
        {
         error_message =
            "Entry Engine has not been configured.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_state =
         FTS_ENTRY_ENGINE_INITIALIZING;

      m_statistics.Reset();

      ArrayFree(
         m_candidates);

      if(!m_confirmation_adapter.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
         return(
            RecordFailure(
               "Initialize.ConfirmationAdapter",
               error_message));

      if(!m_price_calculator.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         m_confirmation_adapter.Shutdown();

         return(
            RecordFailure(
               "Initialize.PriceCalculator",
               error_message));
        }

      if(!m_stop_loss_calculator.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         m_price_calculator.Shutdown();
         m_confirmation_adapter.Shutdown();

         return(
            RecordFailure(
               "Initialize.StopLossCalculator",
               error_message));
        }

      if(!m_take_profit_calculator.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         m_stop_loss_calculator.Shutdown();
         m_price_calculator.Shutdown();
         m_confirmation_adapter.Shutdown();

         return(
            RecordFailure(
               "Initialize.TakeProfitCalculator",
               error_message));
        }

      if(!m_risk_calculator.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         m_take_profit_calculator.Shutdown();
         m_stop_loss_calculator.Shutdown();
         m_price_calculator.Shutdown();
         m_confirmation_adapter.Shutdown();

         return(
            RecordFailure(
               "Initialize.RiskCalculator",
               error_message));
        }

      if(!m_quality_evaluator.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         m_risk_calculator.Shutdown();
         m_take_profit_calculator.Shutdown();
         m_stop_loss_calculator.Shutdown();
         m_price_calculator.Shutdown();
         m_confirmation_adapter.Shutdown();

         return(
            RecordFailure(
               "Initialize.QualityEvaluator",
               error_message));
        }

      if(!m_candidate_builder.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         m_quality_evaluator.Shutdown();
         m_risk_calculator.Shutdown();
         m_take_profit_calculator.Shutdown();
         m_stop_loss_calculator.Shutdown();
         m_price_calculator.Shutdown();
         m_confirmation_adapter.Shutdown();

         return(
            RecordFailure(
               "Initialize.CandidateBuilder",
               error_message));
        }

      m_evaluation_cycle =
         0;

      m_initialization_time =
         SafeCurrentTime();

      m_last_evaluation_time =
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
         FTS_ENTRY_ENGINE_INITIALIZED;

      if(m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "EntryEngine.Evaluate",
            "EntryEngine",
            150000);

         m_performance_monitor.RegisterMetric(
            "EntryEngine.Calculate",
            "EntryEngine",
            100000);

         m_performance_monitor.RegisterMetric(
            "EntryEngine.Refresh",
            "EntryEngine",
            100000);
        }

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "EntryEngine",
            StringFormat(
               "Initialized symbol=%s timeframe=%s minimum_confirmation=%.2f "
               "minimum_quality=%.2f minimum_rr=%.2f entry_method=%d "
               "stop_method=%d take_profit_method=%d",
               m_symbol,
               EnumToString(
                  m_timeframe),
               m_config.minimum_confirmation_score,
               m_config.minimum_quality_score,
               m_config.minimum_risk_reward,
               (int)m_config.entry_price_method,
               (int)m_config.stop_loss_method,
               (int)m_config.take_profit_method));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start Entry Engine.                                             |
   //+------------------------------------------------------------------+
   virtual bool Start(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Entry Engine is already running.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_running =
         true;

      m_state =
         FTS_ENTRY_ENGINE_RUNNING;

      m_last_error =
         "";

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop Entry Engine while preserving candidate history.           |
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
         FTS_ENTRY_ENGINE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Bind the running Confirmation/Entry scheduling authority.      |
   //+------------------------------------------------------------------+
   bool BindSchedulingCoordinator(
      CFTSConfirmationEntrySchedulingCoordinator *coordinator,
      string                                     &error_message)
     {
      error_message="";

      if(coordinator==NULL)
        {
         error_message=
            "Entry scheduling coordinator pointer cannot be null.";
         return(false);
        }

      if(!coordinator.IsRunning())
        {
         error_message=
            "Entry scheduling coordinator must be running before binding.";
         return(false);
        }

      m_scheduling_coordinator=coordinator;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate one supplied Confirmation result.                      |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSConfirmationResult &confirmation,
      SFTSEntryCandidate     &candidate,
      string                 &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Entry Engine must be initialized and running.";

         return(false);
        }

      if(!ValidateState(
            error_message))
         return(
            RecordFailure(
               "Evaluate.State",
               error_message));

      if(!ValidateDependencies(
            error_message))
         return(
            RecordFailure(
               "Evaluate.Dependencies",
               error_message));

      const ulong evaluation_started =
         GetMicrosecondCount();

      m_evaluation_cycle++;

      m_statistics.evaluation_attempts++;

      const datetime reference_time =
         SafeCurrentTime();

      m_last_evaluation_time =
         reference_time;

      m_statistics.last_evaluation_time =
         reference_time;

      string validation_error =
         "";

      if(!FTSValidateConfirmationResult(
            confirmation,
            validation_error))
        {
         m_statistics.failed_evaluations++;

         error_message =
            StringFormat(
               "Entry Engine received invalid Confirmation result: %s",
               validation_error);

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.ConfirmationValidation",
               error_message));
        }

      if(confirmation.symbol !=
            m_symbol ||
         confirmation.timeframe !=
            m_timeframe)
        {
         m_statistics.failed_evaluations++;

         error_message =
            "Entry Engine received mismatched Confirmation context.";

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.ConfirmationContext",
               error_message));
        }

      double market_price =
         0.0;

      if(!ResolveMarketPrice(
            confirmation,
            market_price,
            error_message))
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.MarketPrice",
               error_message));
        }

      const ulong calculation_started =
         GetMicrosecondCount();

      SFTSEntryConfirmationEvidence entry_confirmation;
      entry_confirmation.Reset();

      ENUM_FTS_ENTRY_DIRECTION direction =
         FTS_ENTRY_DIRECTION_NONE;

      if(!m_confirmation_adapter.BuildEvidence(
            confirmation,
            entry_confirmation,
            direction,
            error_message))
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "EntryEngine.Calculate",
            calculation_started,
            false);

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.ConfirmationAdapter",
               error_message));
        }

      SFTSEntryPriceResult entry_price;
      entry_price.Reset();

      if(!m_price_calculator.Calculate(
            confirmation,
            direction,
            market_price,
            entry_price,
            error_message))
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "EntryEngine.Calculate",
            calculation_started,
            false);

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.EntryPrice",
               error_message));
        }

      SFTSEntryStopLossResult stop_loss;
      stop_loss.Reset();

      if(!m_stop_loss_calculator.Calculate(
            confirmation,
            direction,
            entry_price,
            stop_loss,
            error_message))
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "EntryEngine.Calculate",
            calculation_started,
            false);

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.StopLoss",
               error_message));
        }

      SFTSEntryTakeProfitResult take_profit;
      take_profit.Reset();

      if(!m_take_profit_calculator.Calculate(
            confirmation,
            direction,
            entry_price,
            stop_loss,
            take_profit,
            error_message))
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "EntryEngine.Calculate",
            calculation_started,
            false);

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.TakeProfit",
               error_message));
        }

      SFTSEntryRiskResult risk_result;
      risk_result.Reset();

      if(!m_risk_calculator.Calculate(
            entry_price,
            stop_loss,
            take_profit,
            risk_result,
            error_message))
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "EntryEngine.Calculate",
            calculation_started,
            false);

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.Risk",
               error_message));
        }

      const int confirmation_age_bars =
         ResolveConfirmationAgeBars(
            confirmation,
            reference_time);

      SFTSEntryQualityResult quality_result;
      quality_result.Reset();

      if(!m_quality_evaluator.Evaluate(
            entry_confirmation,
            entry_price,
            stop_loss,
            risk_result,
            confirmation_age_bars,
            quality_result,
            error_message))
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "EntryEngine.Calculate",
            calculation_started,
            false);

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.Quality",
               error_message));
        }

      RecordPerformance(
         "EntryEngine.Calculate",
         calculation_started,
         true);

      if(!m_candidate_builder.Build(
            confirmation,
            entry_confirmation,
            direction,
            entry_price,
            stop_loss,
            take_profit,
            risk_result,
            quality_result,
            m_candidates,
            ArraySize(
               m_candidates),
            reference_time,
            market_price,
            candidate,
            error_message))
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.CandidateBuilder",
               error_message));
        }

      if(candidate.risk_engine_approved)
        {
         m_statistics.failed_evaluations++;

         error_message =
            "Entry Candidate incorrectly contains Risk Engine approval.";

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.CapitalSafety",
               error_message));
        }

      if(!CommitCandidate(
            candidate,
            error_message))
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "EntryEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.Commit",
               error_message));
        }

      m_statistics.successful_evaluations++;

      m_last_success_time =
         reference_time;

      m_statistics.last_success_time =
         reference_time;

      m_last_error =
         "";

      UpdateCandidateStatistics(
         candidate);

      LogCandidate(
         candidate);

      PublishCandidateEvent(
         candidate);

      m_state =
         FTS_ENTRY_ENGINE_RUNNING;

      UpdateSnapshot();

      RecordPerformance(
         "EntryEngine.Evaluate",
         evaluation_started,
         true);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Issue, reserve, evaluate, and consume one Entry permit.        |
   //+------------------------------------------------------------------+
   bool EvaluateScheduled(
      SFTSConfirmationResult &confirmation,
      const SFTSConfirmationScheduledEvaluationAudit &confirmation_audit,
      const datetime issue_time,
      const datetime reservation_time,
      const datetime consumption_time,
      SFTSEntryCandidate &candidate,
      SFTSEntryScheduledEvaluationAudit &audit,
      string &error_message)
     {
      candidate.Reset();
      audit.Reset();
      error_message="";

      if(!m_initialized || !m_running)
        {
         error_message=
            "Entry Engine must be initialized and running.";
         audit.error_message=error_message;
         return(false);
        }

      if(m_scheduling_coordinator==NULL ||
         !m_scheduling_coordinator.IsRunning())
        {
         error_message=
            "Running Entry scheduling coordinator is not bound.";
         audit.error_message=error_message;
         return(false);
        }

      string confirmation_error="";
      if(!FTSValidateConfirmationResult(
            confirmation,
            confirmation_error))
        {
         error_message=
            "Scheduled Entry received invalid committed Confirmation: "+
            confirmation_error;
         audit.error_message=error_message;
         return(false);
        }

      string confirmation_audit_error="";
      if(!confirmation_audit.Validate(
            confirmation_audit_error))
        {
         error_message=
            "Confirmation scheduling audit is invalid: "+
            confirmation_audit_error;
         audit.error_message=error_message;
         return(false);
        }

      if(!confirmation_audit.successful ||
         !confirmation_audit.permit_consumed ||
         confirmation_audit.final_permit_state!=
            FTS_SCHEDULE_PERMIT_CONSUMED)
        {
         error_message=
            "Entry cannot be scheduled before atomic Confirmation permit consumption.";
         audit.error_message=error_message;
         return(false);
        }

      if(confirmation.context_evidence.analysis_cycle_id!=
            confirmation_audit.analysis_cycle_id ||
         confirmation.context_evidence.snapshot_generation!=
            confirmation_audit.snapshot_generation ||
         confirmation.context_evidence.closed_bar_time!=
            confirmation_audit.closed_bar_time ||
         confirmation.context_evidence.context_fingerprint!=
            confirmation_audit.context_fingerprint ||
         confirmation.order_block_evidence.order_block_event_fingerprint!=
            confirmation_audit.order_block_fingerprint ||
         confirmation.context_evidence.fvg_snapshot_fingerprint!=
            confirmation_audit.fvg_snapshot_fingerprint)
        {
         error_message=
            "Committed Confirmation and scheduling audit provenance are mismatched.";
         audit.error_message=error_message;
         return(false);
        }

      if(issue_time<confirmation_audit.consumption_time ||
         reservation_time<=issue_time ||
         consumption_time<reservation_time)
        {
         error_message=
            "Entry permit issue, reservation, or consumption timestamp is invalid.";
         audit.error_message=error_message;
         return(false);
        }

      SFTSCommittedConfirmationScheduleInput scheduling_input;
      scheduling_input.Reset();

      scheduling_input.cycle.analysis_cycle_id=
         confirmation.context_evidence.analysis_cycle_id;
      scheduling_input.cycle.snapshot_generation=
         confirmation.context_evidence.snapshot_generation;
      scheduling_input.cycle.symbol=confirmation.symbol;
      scheduling_input.cycle.timeframe=confirmation.timeframe;
      scheduling_input.cycle.closed_bar_time=
         confirmation.context_evidence.closed_bar_time;
      scheduling_input.cycle.closed_bar_confirmed=true;
      scheduling_input.cycle.immutable=true;
      scheduling_input.cycle.valid=true;
      scheduling_input.cycle.fingerprint=
         FTSBuildSchedulingCycleFingerprint(
            scheduling_input.cycle.analysis_cycle_id,
            scheduling_input.cycle.snapshot_generation,
            scheduling_input.cycle.symbol,
            scheduling_input.cycle.timeframe,
            scheduling_input.cycle.closed_bar_time);

      scheduling_input.confirmation_id=
         confirmation.confirmation_id;
      scheduling_input.confirmation_time=
         confirmation.evaluation_time;
      scheduling_input.confirmation_fingerprint=
         StringFormat(
            "CONFIRMATION|%I64u|%I64u|%I64u|%s",
            confirmation.confirmation_id,
            scheduling_input.cycle.analysis_cycle_id,
            scheduling_input.cycle.snapshot_generation,
            confirmation.context_evidence.context_fingerprint);
      scheduling_input.context_fingerprint=
         confirmation.context_evidence.context_fingerprint;
      scheduling_input.order_block_fingerprint=
         confirmation.order_block_evidence.order_block_event_fingerprint;
      scheduling_input.fvg_snapshot_fingerprint=
         confirmation.context_evidence.fvg_snapshot_fingerprint;
      scheduling_input.confirmation_committed=true;
      scheduling_input.confirmation_actionable=
         confirmation.IsActionable() &&
         confirmation.valid &&
         !confirmation.structural_veto;
      scheduling_input.structural_veto_present=
         confirmation.structural_veto;
      scheduling_input.valid=true;

      string scheduling_input_error="";
      if(!scheduling_input.Validate(
            scheduling_input_error))
        {
         error_message=
            "Committed Confirmation scheduling input is invalid: "+
            scheduling_input_error;
         audit.error_message=error_message;
         return(false);
        }

      audit.confirmation_id=
         scheduling_input.confirmation_id;
      audit.analysis_cycle_id=
         scheduling_input.cycle.analysis_cycle_id;
      audit.snapshot_generation=
         scheduling_input.cycle.snapshot_generation;
      audit.closed_bar_time=
         scheduling_input.cycle.closed_bar_time;
      audit.issue_time=issue_time;
      audit.reservation_time=reservation_time;
      audit.consumption_time=consumption_time;
      audit.confirmation_fingerprint=
         scheduling_input.confirmation_fingerprint;
      audit.context_fingerprint=
         scheduling_input.context_fingerprint;
      audit.order_block_fingerprint=
         scheduling_input.order_block_fingerprint;
      audit.fvg_snapshot_fingerprint=
         scheduling_input.fvg_snapshot_fingerprint;
      audit.confirmation_permit_consumed=true;

      SFTSEntrySchedulePermit issued_permit;
      SFTSSchedulingResult issue_result;
      issued_permit.Reset();
      issue_result.Reset();

      string scheduler_error="";
      if(!m_scheduling_coordinator.IssueEntryPermit(
            scheduling_input,
            issue_time,
            issued_permit,
            issue_result,
            scheduler_error))
        {
         error_message=
            "Entry permit issuance failed: "+scheduler_error;
         audit.error_message=error_message;
         return(false);
        }

      audit.issue_decision=issue_result.decision;

      if(!issue_result.valid)
        {
         error_message=
            "Entry permit issuance returned an invalid scheduling result.";
         audit.error_message=error_message;
         return(false);
        }

      if(issue_result.decision==
            FTS_SCHEDULE_DECISION_NO_ACTION)
        {
         audit.valid=true;
         audit.successful=false;
         audit.message=issue_result.message;
         audit.error_message=issue_result.message;
         return(false);
        }

      if(!issue_result.successful ||
         issue_result.decision!=
            FTS_SCHEDULE_DECISION_PERMIT_ISSUED ||
         issued_permit.state!=FTS_SCHEDULE_PERMIT_ISSUED)
        {
         error_message=
            "Entry permit was not issued: "+issue_result.message;
         audit.error_message=error_message;
         audit.valid=true;
         return(false);
        }

      string permit_error="";
      if(!issued_permit.Validate(permit_error))
        {
         error_message=
            "Issued Entry permit is invalid: "+permit_error;
         audit.error_message=error_message;
         return(false);
        }

      audit.permit_id=issued_permit.permit_id;
      audit.permit_fingerprint=
         issued_permit.permit_fingerprint;
      audit.entry_permit_issued=true;

      SFTSEntrySchedulePermit reserved_permit;
      SFTSSchedulingResult reservation_result;
      reserved_permit.Reset();
      reservation_result.Reset();

      if(!m_scheduling_coordinator.ReserveEntryPermit(
            issued_permit.permit_id,
            reservation_time,
            reserved_permit,
            reservation_result,
            scheduler_error))
        {
         error_message=
            "Entry permit reservation failed: "+scheduler_error;
         audit.error_message=error_message;
         return(false);
        }

      audit.reservation_decision=
         reservation_result.decision;
      audit.final_permit_state=
         reserved_permit.state;

      if(!reservation_result.valid ||
         !reservation_result.successful ||
         reserved_permit.state!=FTS_SCHEDULE_PERMIT_RESERVED)
        {
         error_message=
            "Entry permit was not reservable: "+
            reservation_result.message;
         audit.error_message=error_message;
         audit.valid=true;
         return(false);
        }

      m_active_entry_permit=reserved_permit;
      m_entry_permit_reserved=true;
      audit.entry_permit_reserved=true;

      string evaluation_error="";
      const bool evaluated=
         Evaluate(
            confirmation,
            candidate,
            evaluation_error);

      audit.engine_evaluated=evaluated;
      audit.candidate_committed=
         evaluated &&
         candidate.valid &&
         candidate.confirmation.context_fingerprint==
            issued_permit.context_fingerprint &&
         !candidate.risk_engine_approved;

      SFTSEntrySchedulePermit final_permit;
      SFTSSchedulingResult consumption_result;
      final_permit.Reset();
      consumption_result.Reset();

      string consumption_error="";
      const bool finalized=
         m_scheduling_coordinator.ConsumeEntryPermit(
            issued_permit.permit_id,
            consumption_time,
            evaluated && audit.candidate_committed,
            final_permit,
            consumption_result,
            consumption_error);

      audit.consumption_decision=
         consumption_result.decision;
      audit.final_permit_state=
         final_permit.state;
      audit.entry_permit_consumed=
         finalized &&
         consumption_result.valid &&
         consumption_result.successful &&
         final_permit.state==FTS_SCHEDULE_PERMIT_CONSUMED;

      m_active_entry_permit.Reset();
      m_entry_permit_reserved=false;

      audit.risk_approval_created=
         candidate.risk_engine_approved;
      audit.broker_operation_performed=false;
      audit.trading_authority_enabled=false;

      if(!evaluated)
        {
         error_message=
            StringLen(evaluation_error)>0 ?
            evaluation_error :
            "Scheduled Entry evaluation failed.";

         if(!finalized && StringLen(consumption_error)>0)
            error_message+=" Permit finalization failed: "+consumption_error;

         audit.error_message=error_message;
         audit.valid=true;
         return(false);
        }

      if(candidate.risk_engine_approved)
        {
         error_message=
            "Scheduled Entry candidate incorrectly contains Risk Engine approval.";
         audit.error_message=error_message;
         audit.valid=true;
         return(false);
        }

      if(!audit.entry_permit_consumed)
        {
         error_message=
            StringLen(consumption_error)>0 ?
            "Entry candidate committed but permit consumption failed: "+
            consumption_error :
            "Entry candidate committed but permit did not enter CONSUMED state.";

         audit.error_message=error_message;
         audit.valid=true;
         return(false);
        }

      audit.successful=true;
      audit.valid=true;
      audit.message=
         "Entry evaluated from one committed Confirmation and atomically consumed its permit.";

      string audit_error="";
      if(!audit.Validate(audit_error))
        {
         error_message=audit_error;
         audit.successful=false;
         audit.error_message=error_message;
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Schedule and evaluate the latest committed Confirmation.       |
   //+------------------------------------------------------------------+
   bool EvaluateLatestScheduled(
      const SFTSConfirmationScheduledEvaluationAudit &confirmation_audit,
      const datetime issue_time,
      const datetime reservation_time,
      const datetime consumption_time,
      SFTSEntryCandidate &candidate,
      SFTSEntryScheduledEvaluationAudit &audit,
      string &error_message)
     {
      candidate.Reset();
      audit.Reset();
      error_message="";

      if(m_confirmation_engine==NULL)
        {
         error_message=
            "Entry Engine Confirmation dependency is null.";
         audit.error_message=error_message;
         return(false);
        }

      SFTSConfirmationResult confirmation;
      confirmation.Reset();

      if(!m_confirmation_engine.GetLatestResult(
            confirmation,
            error_message))
        {
         audit.error_message=error_message;
         return(false);
        }

      return(
         EvaluateScheduled(
            confirmation,
            confirmation_audit,
            issue_time,
            reservation_time,
            consumption_time,
            candidate,
            audit,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Evaluate latest Confirmation Engine result.                     |
   //+------------------------------------------------------------------+
   bool EvaluateLatest(
      SFTSEntryCandidate &candidate,
      string             &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Entry Engine must be initialized and running.";

         return(false);
        }

      if(m_confirmation_engine == NULL)
        {
         error_message =
            "Entry Engine Confirmation dependency is null.";

         return(false);
        }

      SFTSConfirmationResult confirmation;
      confirmation.Reset();

      if(!m_confirmation_engine.GetLatestResult(
            confirmation,
            error_message))
         return(false);

      return(
         Evaluate(
            confirmation,
            candidate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Refresh all active candidate expiration states.                 |
   //+------------------------------------------------------------------+
   bool RefreshActiveCandidates(
      const ulong current_confirmation_id,
      const bool  order_block_still_valid,
      int        &refreshed_count,
      int        &expired_count,
      string     &error_message)
     {
      refreshed_count =
         0;

      expired_count =
         0;

      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Entry Engine must be initialized and running.";

         return(false);
        }

      if(!ValidateState(
            error_message))
         return(false);

      const ulong refresh_started =
         GetMicrosecondCount();

      const datetime reference_time =
         SafeCurrentTime();

      double market_price =
         0.0;

      SFTSConfirmationResult latest_confirmation;
      latest_confirmation.Reset();

      string latest_error =
         "";

      if(m_confirmation_engine != NULL &&
         m_confirmation_engine.GetLatestResult(
            latest_confirmation,
            latest_error))
        {
         if(!ResolveMarketPrice(
               latest_confirmation,
               market_price,
               error_message))
           {
            RecordPerformance(
               "EntryEngine.Refresh",
               refresh_started,
               false);

            return(false);
           }
        }
      else
        {
         MqlTick tick;
         ZeroMemory(
            tick);

         if(!SymbolInfoTick(
               m_symbol,
               tick))
           {
            error_message =
               "Unable to resolve market price for Entry Candidate refresh.";

            RecordPerformance(
               "EntryEngine.Refresh",
               refresh_started,
               false);

            return(false);
           }

         if(tick.bid > 0.0 &&
            tick.ask > 0.0)
            market_price =
               (tick.bid+
                tick.ask)/
               2.0;
         else
            market_price =
               tick.last;
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0)
        {
         error_message =
            "Entry Candidate refresh market price is invalid.";

         RecordPerformance(
            "EntryEngine.Refresh",
            refresh_started,
            false);

         return(false);
        }

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int i = 0;
          i < candidate_count;
          i++)
        {
         if(!m_candidates[i].valid)
            continue;

         if(!m_candidates[i].active)
            continue;

         if(m_candidates[i].rejected ||
            m_candidates[i].expired ||
            m_candidates[i].duplicate)
            continue;

         const bool was_expired =
            m_candidates[i].expired;

         if(!m_candidate_builder.RefreshExpiration(
               m_candidates[i],
               reference_time,
               market_price,
               current_confirmation_id,
               order_block_still_valid,
               latest_confirmation.context_evidence.context_fingerprint,
               error_message))
           {
            RecordPerformance(
               "EntryEngine.Refresh",
               refresh_started,
               false);

            return(false);
           }

         refreshed_count++;

         if(!was_expired &&
            m_candidates[i].expired)
           {
            expired_count++;

            m_statistics.expired_candidates++;

            m_statistics.expiration_rejections++;

            LogCandidate(
               m_candidates[i]);

            PublishCandidateEvent(
               m_candidates[i]);
           }
        }

      UpdateSnapshot();

      RecordPerformance(
         "EntryEngine.Refresh",
         refresh_started,
         true);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh using latest Confirmation ID.                           |
   //+------------------------------------------------------------------+
   bool RefreshActiveCandidates(
      const bool order_block_still_valid,
      int       &refreshed_count,
      int       &expired_count,
      string    &error_message)
     {
      refreshed_count =
         0;

      expired_count =
         0;

      error_message =
         "";

      if(m_confirmation_engine == NULL)
        {
         error_message =
            "Entry Engine Confirmation dependency is null.";

         return(false);
        }

      SFTSConfirmationResult latest_confirmation;
      latest_confirmation.Reset();

      if(!m_confirmation_engine.GetLatestResult(
            latest_confirmation,
            error_message))
         return(false);

      return(
         RefreshActiveCandidates(
            latest_confirmation.confirmation_id,
            order_block_still_valid,
            refreshed_count,
            expired_count,
            error_message));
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
            "Entry Engine is not initialized.";

         return(false);
        }

      ArrayFree(
         m_candidates);

      m_statistics.Reset();

      m_statistics.initialization_time =
         m_initialization_time;

      m_evaluation_cycle =
         0;

      m_last_evaluation_time =
         0;

      m_last_success_time =
         0;

      m_last_failure_time =
         0;

      m_last_error =
         "";

      m_state =
         m_running ?
         FTS_ENTRY_ENGINE_RUNNING :
         FTS_ENTRY_ENGINE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down Entry Engine.                                         |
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

      m_candidate_builder.Shutdown();
      m_quality_evaluator.Shutdown();
      m_risk_calculator.Shutdown();
      m_take_profit_calculator.Shutdown();
      m_stop_loss_calculator.Shutdown();
      m_price_calculator.Shutdown();
      m_confirmation_adapter.Shutdown();

      ArrayFree(
         m_candidates);

      m_statistics.Reset();

      m_active_entry_permit.Reset();
      m_entry_permit_reserved=false;

      m_runtime_context =
         NULL;

      m_confirmation_engine =
         NULL;

      m_scheduling_coordinator =
         NULL;

      m_active_entry_permit.Reset();
      m_entry_permit_reserved =
         false;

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

      m_evaluation_cycle =
         0;

      m_initialization_time =
         0;

      m_last_evaluation_time =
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
         FTS_ENTRY_ENGINE_SHUTDOWN;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return candidate by persistent index.                           |
   //+------------------------------------------------------------------+
   bool GetCandidate(
      const int           index,
      SFTSEntryCandidate &candidate,
      string             &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Entry Engine is not initialized.";

         return(false);
        }

      const int candidate_count =
         ArraySize(
            m_candidates);

      if(index < 0 ||
         index >= candidate_count)
        {
         error_message =
            StringFormat(
               "Entry Candidate index %d is unavailable. Count=%d.",
               index,
               candidate_count);

         return(false);
        }

      candidate =
         m_candidates[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest persistent candidate.                             |
   //+------------------------------------------------------------------+
   bool GetLatestCandidate(
      SFTSEntryCandidate &candidate,
      string             &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      const int latest_index =
         LatestCandidateIndex();

      if(latest_index < 0)
        {
         error_message =
            "No persistent Entry Candidate is available.";

         return(false);
        }

      candidate =
         m_candidates[latest_index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest risk-eligible candidate by direction.             |
   //+------------------------------------------------------------------+
   bool GetLatestRiskEligibleCandidate(
      const ENUM_FTS_ENTRY_DIRECTION direction,
      SFTSEntryCandidate             &candidate,
      string                         &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(direction !=
            FTS_ENTRY_BUY &&
         direction !=
            FTS_ENTRY_SELL)
        {
         error_message =
            "Entry Candidate query direction must be BUY or SELL.";

         return(false);
        }

      const int candidate_count =
         ArraySize(
            m_candidates);

      for(int i =
            candidate_count-1;
          i >= 0;
          i--)
        {
         if(m_candidates[i].direction !=
            direction)
            continue;

         if(!m_candidates[i].IsRiskEligible())
            continue;

         candidate =
            m_candidates[i];

         return(true);
        }

      error_message =
         StringFormat(
            "No risk-eligible %s Entry Candidate is available.",
            FTSEntryDirectionToString(
               direction));

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return latest risk-eligible BUY candidate.                      |
   //+------------------------------------------------------------------+
   bool GetLatestBuyCandidate(
      SFTSEntryCandidate &candidate,
      string             &error_message)
     {
      return(
         GetLatestRiskEligibleCandidate(
            FTS_ENTRY_BUY,
            candidate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest risk-eligible SELL candidate.                     |
   //+------------------------------------------------------------------+
   bool GetLatestSellCandidate(
      SFTSEntryCandidate &candidate,
      string             &error_message)
     {
      return(
         GetLatestRiskEligibleCandidate(
            FTS_ENTRY_SELL,
            candidate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent candidate history.                     |
   //+------------------------------------------------------------------+
   bool CopyCandidates(
      SFTSEntryCandidate &destination[],
      int                &copied_count,
      string             &error_message)
     {
      ArrayFree(
         destination);

      copied_count =
         0;

      error_message =
         "";

      const int candidate_count =
         ArraySize(
            m_candidates);

      if(candidate_count <= 0)
        {
         error_message =
            "No persistent Entry Candidates are available.";

         return(false);
        }

      if(ArrayResize(
            destination,
            candidate_count) !=
         candidate_count)
        {
         error_message =
            "Unable to allocate Entry Candidate destination array.";

         return(false);
        }

      for(int i = 0;
          i < candidate_count;
          i++)
        {
         destination[i] =
            m_candidates[i];
        }

      copied_count =
         candidate_count;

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
            "Entry Engine is not initialized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_snapshot.valid)
        {
         health_message =
            "Entry Engine internal state is invalid.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_state ==
         FTS_ENTRY_ENGINE_FAILED)
        {
         health_message =
            StringFormat(
               "Entry Engine failed: %s",
               m_last_error);

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_running)
        {
         health_message =
            "Entry Engine is stopped.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(!m_snapshot.has_latest_candidate)
        {
         health_message =
            "Entry Engine is running but has no evaluated candidate.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(!m_snapshot.latest_candidate_risk_eligible)
        {
         health_message =
            "Entry Engine is healthy; latest candidate is not risk-eligible.";

         return(
            FTS_MODULE_HEALTH_HEALTHY);
        }

      health_message =
         "Entry Engine is healthy with a risk-eligible latest candidate.";

      return(
         FTS_MODULE_HEALTH_HEALTHY);
     }

   //+------------------------------------------------------------------+
   //| Return current public snapshot.                                 |
   //+------------------------------------------------------------------+
   SFTSEntryEngineSnapshot Snapshot()
     {
      UpdateSnapshot();

      return(m_snapshot);
     }

   //+------------------------------------------------------------------+
   //| Return cumulative statistics.                                   |
   //+------------------------------------------------------------------+
   SFTSEntryStatistics Statistics()
     {
      return(m_statistics);
     }

   //+------------------------------------------------------------------+
   //| Return current configuration.                                   |
   //+------------------------------------------------------------------+
   SFTSEntryEngineConfig Configuration()
     {
      return(m_config);
     }

   //+------------------------------------------------------------------+
   //| Return persistent candidate count.                              |
   //+------------------------------------------------------------------+
   int CandidateCount()
     {
      return(
         ArraySize(
            m_candidates));
     }

   //+------------------------------------------------------------------+
   //| Return evaluation cycle.                                        |
   //+------------------------------------------------------------------+
   ulong EvaluationCycle()
     {
      return(m_evaluation_cycle);
     }

   //+------------------------------------------------------------------+
   //| Return current lifecycle state.                                 |
   //+------------------------------------------------------------------+
   ENUM_FTS_ENTRY_ENGINE_STATE State()
     {
      return(m_state);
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
   //| Return concise Entry Engine summary.                            |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      UpdateSnapshot();

      return(
         StringFormat(
            "state=%s symbol=%s timeframe=%s cycle=%I64u candidates=%I64u "
            "latest_direction=%s latest_quality=%s latest_entry=%.10f "
            "latest_stop=%.10f latest_quality_score=%.2f latest_min_rr=%.2f "
            "latest_actionable=%s latest_risk_eligible=%s configured=%s "
            "initialized=%s running=%s operational=%s valid=%s "
            "evaluations=%I64u successful=%I64u failed=%I64u "
            "created=%I64u buy=%I64u sell=%I64u rejected=%I64u "
            "expired=%I64u duplicates=%I64u risk_eligible=%I64u "
            "average_quality=%.2f highest_quality=%.2f lowest_quality=%.2f "
            "risk_engine_approval=false last_error=%s",
            FTSEntryEngineStateToString(
               m_state),
            m_symbol,
            EnumToString(
               m_timeframe),
            m_evaluation_cycle,
            m_snapshot.candidate_count,
            FTSEntryDirectionToString(
               m_snapshot.latest_direction),
            FTSEntryQualityToString(
               m_snapshot.latest_quality),
            m_snapshot.latest_entry_price,
            m_snapshot.latest_stop_loss,
            m_snapshot.latest_quality_score,
            m_snapshot.latest_minimum_risk_reward,
            m_snapshot.latest_candidate_actionable ?
               "true" :
               "false",
            m_snapshot.latest_candidate_risk_eligible ?
               "true" :
               "false",
            m_configured ?
               "true" :
               "false",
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
            m_statistics.evaluation_attempts,
            m_statistics.successful_evaluations,
            m_statistics.failed_evaluations,
            m_statistics.candidates_created,
            m_statistics.buy_candidates,
            m_statistics.sell_candidates,
            m_statistics.rejected_candidates,
            m_statistics.expired_candidates,
            m_statistics.duplicate_candidates,
            m_statistics.risk_eligible_candidates,
            m_statistics.AverageQualityScore(),
            m_statistics.highest_quality_score,
            m_statistics.lowest_quality_score,
            m_last_error));
     }
  };
  
  //+------------------------------------------------------------------+
//| Persistent Entry Candidate history contract.                     |
//+------------------------------------------------------------------+
struct SFTSEntryHistory
  {
   SFTSEntryCandidate candidates[];

   int                copied_count;
   int                active_count;
   int                risk_eligible_count;
   int                buy_count;
   int                sell_count;
   int                rejected_count;
   int                expired_count;
   int                duplicate_count;
   int                structural_veto_count;

   datetime           first_creation_time;
   datetime           last_creation_time;
   datetime           latest_active_time;
   datetime           latest_risk_eligible_time;

   double             highest_quality_score;
   double             lowest_quality_score;
   double             average_quality_score;

   bool               valid;

   string             error_message;

   //+------------------------------------------------------------------+
   //| Reset Entry history.                                            |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         candidates);

      copied_count =
         0;

      active_count =
         0;

      risk_eligible_count =
         0;

      buy_count =
         0;

      sell_count =
         0;

      rejected_count =
         0;

      expired_count =
         0;

      duplicate_count =
         0;

      structural_veto_count =
         0;

      first_creation_time =
         0;

      last_creation_time =
         0;

      latest_active_time =
         0;

      latest_risk_eligible_time =
         0;

      highest_quality_score =
         0.0;

      lowest_quality_score =
         0.0;

      average_quality_score =
         0.0;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether candidate index exists.                          |
   //+------------------------------------------------------------------+
   bool HasCandidate(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < copied_count &&
         index < ArraySize(
            candidates));
     }
  };

//+------------------------------------------------------------------+
//| Current downstream Entry state contract.                         |
//+------------------------------------------------------------------+
struct SFTSEntryStateResult
  {
   string                       symbol;
   ENUM_TIMEFRAMES              timeframe;

   SFTSEntryCandidate           latest_candidate;
   SFTSEntryCandidate           latest_buy_candidate;
   SFTSEntryCandidate           latest_sell_candidate;

   ENUM_FTS_ENTRY_DIRECTION     latest_direction;
   ENUM_FTS_ENTRY_QUALITY       latest_quality;
   ENUM_FTS_ENTRY_ENGINE_STATE  engine_state;

   double                       latest_entry_price;
   double                       latest_stop_loss;
   double                       latest_quality_score;
   double                       latest_minimum_risk_reward;

   bool                         has_latest_candidate;
   bool                         has_latest_buy;
   bool                         has_latest_sell;

   bool                         latest_actionable;
   bool                         latest_risk_eligible;

   bool                         buy_available;
   bool                         sell_available;

   bool                         operational;
   bool                         valid;

   string                       error_message;

   //+------------------------------------------------------------------+
   //| Reset Entry state.                                              |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      latest_candidate.Reset();
      latest_buy_candidate.Reset();
      latest_sell_candidate.Reset();

      latest_direction =
         FTS_ENTRY_DIRECTION_NONE;

      latest_quality =
         FTS_ENTRY_QUALITY_NONE;

      engine_state =
         FTS_ENTRY_ENGINE_UNINITIALIZED;

      latest_entry_price =
         0.0;

      latest_stop_loss =
         0.0;

      latest_quality_score =
         0.0;

      latest_minimum_risk_reward =
         0.0;

      has_latest_candidate =
         false;

      has_latest_buy =
         false;

      has_latest_sell =
         false;

      latest_actionable =
         false;

      latest_risk_eligible =
         false;

      buy_available =
         false;

      sell_available =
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
//| Complete Entry Engine diagnostic report.                         |
//+------------------------------------------------------------------+
struct SFTSEntryDiagnosticReport
  {
   SFTSEntryEngineSnapshot snapshot;
   SFTSEntryStatistics     statistics;
   SFTSEntryEngineConfig   configuration;

   ENUM_FTS_MODULE_HEALTH  module_health;

   string                  health_message;
   string                  summary_text;

   bool                    configuration_consistent;
   bool                    statistics_consistent;
   bool                    snapshot_consistent;
   bool                    history_consistent;

   bool                    capital_safety_consistent;
   bool                    operational;
   bool                    valid;

   string                  error_message;

   //+------------------------------------------------------------------+
   //| Reset diagnostic report.                                        |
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

      statistics_consistent =
         false;

      snapshot_consistent =
         false;

      history_consistent =
         false;

      capital_safety_consistent =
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
//| Validate Entry Engine configuration.                             |
//+------------------------------------------------------------------+
bool FTSValidateEntryEngineConfiguration(
   SFTSEntryEngineConfig &configuration,
   string                &error_message)
  {
   error_message =
      "";

   return(
      configuration.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate cumulative Entry statistics.                            |
//+------------------------------------------------------------------+
bool FTSValidateEntryStatistics(
   SFTSEntryStatistics &statistics,
   string              &error_message)
  {
   error_message =
      "";

   if(statistics.successful_evaluations+
      statistics.failed_evaluations >
      statistics.evaluation_attempts)
     {
      error_message =
         StringFormat(
            "Entry evaluation accounting is inconsistent: attempts=%I64u successful=%I64u failed=%I64u.",
            statistics.evaluation_attempts,
            statistics.successful_evaluations,
            statistics.failed_evaluations);

      return(false);
     }

   if(statistics.candidates_created >
      statistics.successful_evaluations)
     {
      error_message =
         "Entry candidates created exceed successful evaluations.";

      return(false);
     }

   if(statistics.buy_candidates >
         statistics.candidates_created ||
      statistics.sell_candidates >
         statistics.candidates_created ||
      statistics.rejected_candidates >
         statistics.candidates_created ||
      statistics.expired_candidates >
         statistics.candidates_created ||
      statistics.duplicate_candidates >
         statistics.candidates_created ||
      statistics.risk_eligible_candidates >
         statistics.candidates_created)
     {
      error_message =
         "One or more Entry candidate counters exceed candidates created.";

      return(false);
     }

   if(statistics.buy_candidates+
      statistics.sell_candidates <
      statistics.candidates_created)
     {
      error_message =
         "Entry directional candidate accounting is incomplete.";

      return(false);
     }

   if(statistics.risk_eligible_candidates >
      statistics.buy_candidates+
      statistics.sell_candidates)
     {
      error_message =
         "Risk-eligible Entry Candidates exceed directional candidates.";

      return(false);
     }

   if(statistics.confirmation_rejections >
         statistics.candidates_created ||
      statistics.structural_veto_rejections >
         statistics.candidates_created ||
      statistics.entry_price_rejections >
         statistics.candidates_created ||
      statistics.stop_loss_rejections >
         statistics.candidates_created ||
      statistics.take_profit_rejections >
         statistics.candidates_created ||
      statistics.risk_reward_rejections >
         statistics.candidates_created ||
      statistics.expiration_rejections >
         statistics.candidates_created ||
      statistics.duplicate_rejections >
         statistics.candidates_created)
     {
      error_message =
         "One or more Entry rejection counters exceed candidates created.";

      return(false);
     }

   if(statistics.published_candidate_events+
      statistics.published_rejection_events >
      statistics.candidates_created+
      statistics.expired_candidates)
     {
      error_message =
         "Entry event publication counters are inconsistent.";

      return(false);
     }

   if(!MathIsValidNumber(
         statistics.highest_quality_score) ||
      !MathIsValidNumber(
         statistics.lowest_quality_score) ||
      !MathIsValidNumber(
         statistics.cumulative_quality_score))
     {
      error_message =
         "Entry statistics contain a non-finite quality score.";

      return(false);
     }

   if(statistics.highest_quality_score <
         FTS_ENTRY_SCORE_MIN ||
      statistics.highest_quality_score >
         FTS_ENTRY_SCORE_MAX ||
      statistics.lowest_quality_score <
         FTS_ENTRY_SCORE_MIN ||
      statistics.lowest_quality_score >
         FTS_ENTRY_SCORE_MAX)
     {
      error_message =
         "Entry highest or lowest quality score is outside the supported range.";

      return(false);
     }

   if(statistics.cumulative_quality_score < 0.0)
     {
      error_message =
         "Entry cumulative quality score is negative.";

      return(false);
     }

   if(statistics.candidates_created == 0)
     {
      if(statistics.cumulative_quality_score != 0.0 ||
         statistics.highest_quality_score != 0.0 ||
         statistics.lowest_quality_score != 0.0)
        {
         error_message =
            "Entry quality statistics exist without created candidates.";

         return(false);
        }
     }
   else
     {
      if(statistics.highest_quality_score <
         statistics.lowest_quality_score)
        {
         error_message =
            "Entry highest quality score is below lowest quality score.";

         return(false);
        }

      const double average_quality =
         statistics.AverageQualityScore();

      if(!MathIsValidNumber(
            average_quality) ||
         average_quality <
            FTS_ENTRY_SCORE_MIN ||
         average_quality >
            FTS_ENTRY_SCORE_MAX)
        {
         error_message =
            "Entry average quality score is invalid.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate public Entry Engine snapshot.                           |
//+------------------------------------------------------------------+
bool FTSValidateEntryEngineSnapshot(
   SFTSEntryEngineSnapshot &snapshot,
   string                  &error_message)
  {
   error_message =
      "";

   if(snapshot.candidate_count >
      FTS_MAX_ENTRY_CANDIDATES)
     {
      error_message =
         "Entry snapshot candidate count exceeds persistent capacity.";

      return(false);
     }

   if(!MathIsValidNumber(
         snapshot.latest_entry_price) ||
      !MathIsValidNumber(
         snapshot.latest_stop_loss) ||
      !MathIsValidNumber(
         snapshot.latest_quality_score) ||
      !MathIsValidNumber(
         snapshot.latest_minimum_risk_reward))
     {
      error_message =
         "Entry snapshot contains a non-finite numeric value.";

      return(false);
     }

   if(snapshot.latest_quality_score <
         FTS_ENTRY_SCORE_MIN ||
      snapshot.latest_quality_score >
         FTS_ENTRY_SCORE_MAX)
     {
      error_message =
         "Entry snapshot quality score is outside the supported range.";

      return(false);
     }

   if(snapshot.configured)
     {
      if(StringLen(
            snapshot.symbol) == 0)
        {
         error_message =
            "Configured Entry snapshot has an empty symbol.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            snapshot.timeframe))
        {
         error_message =
            "Configured Entry snapshot has an invalid timeframe.";

         return(false);
        }
     }

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running Entry snapshot is not initialized.";

      return(false);
     }

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.running ||
       !snapshot.valid))
     {
      error_message =
         "Operational Entry snapshot must be initialized, running, and valid.";

      return(false);
     }

   if(snapshot.has_latest_candidate &&
      snapshot.candidate_count == 0)
     {
      error_message =
         "Entry snapshot reports a latest candidate while history is empty.";

      return(false);
     }

   if(!snapshot.has_latest_candidate &&
      snapshot.candidate_count > 0)
     {
      error_message =
         "Entry snapshot contains candidates but has no latest-candidate flag.";

      return(false);
     }

   if(snapshot.latest_candidate_risk_eligible &&
      !snapshot.has_latest_candidate)
     {
      error_message =
         "Entry snapshot reports risk eligibility without a latest candidate.";

      return(false);
     }

   if(snapshot.latest_candidate_risk_eligible &&
      !snapshot.latest_candidate_actionable)
     {
      error_message =
         "Risk-eligible Entry snapshot candidate is not actionable.";

      return(false);
     }

   if(snapshot.latest_candidate_risk_eligible &&
      snapshot.latest_direction !=
         FTS_ENTRY_BUY &&
      snapshot.latest_direction !=
         FTS_ENTRY_SELL)
     {
      error_message =
         "Risk-eligible Entry snapshot has invalid direction.";

      return(false);
     }

   if(snapshot.has_latest_candidate)
     {
      if(snapshot.latest_candidate_time <= 0)
        {
         error_message =
            "Entry snapshot latest candidate has no creation time.";

         return(false);
        }

      if(snapshot.latest_direction !=
            FTS_ENTRY_BUY &&
         snapshot.latest_direction !=
            FTS_ENTRY_SELL)
        {
         error_message =
            "Entry snapshot latest candidate has invalid direction.";

         return(false);
        }
     }

   if(!snapshot.has_latest_candidate)
     {
      if(snapshot.latest_direction !=
            FTS_ENTRY_DIRECTION_NONE ||
         snapshot.latest_quality !=
            FTS_ENTRY_QUALITY_NONE ||
         snapshot.latest_candidate_time != 0 ||
         snapshot.latest_entry_price != 0.0 ||
         snapshot.latest_stop_loss != 0.0 ||
         snapshot.latest_quality_score != 0.0 ||
         snapshot.latest_minimum_risk_reward != 0.0)
        {
         error_message =
            "Empty Entry snapshot retains latest-candidate values.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate persistent Entry Candidate history.                     |
//+------------------------------------------------------------------+
bool FTSValidateEntryCandidateHistory(
   SFTSEntryCandidate &candidates[],
   const int           candidate_count,
   string             &error_message)
  {
   error_message =
      "";

   if(candidate_count < 0 ||
      candidate_count >
         ArraySize(
            candidates))
     {
      error_message =
         "Entry Candidate history count is invalid.";

      return(false);
     }

   if(candidate_count >
      FTS_MAX_ENTRY_CANDIDATES)
     {
      error_message =
         "Entry Candidate history exceeds persistent capacity.";

      return(false);
     }

   datetime previous_creation_time =
      0;

   for(int i = 0;
       i < candidate_count;
       i++)
     {
      string candidate_error =
         "";

      if(!FTSValidateEntryCandidate(
            candidates[i],
            candidate_error))
        {
         error_message =
            StringFormat(
               "Persistent Entry Candidate %d is invalid: %s",
               i,
               candidate_error);

         return(false);
        }

      if(candidates[i].risk_engine_approved)
        {
         error_message =
            StringFormat(
               "Persistent Entry Candidate %d incorrectly contains Risk Engine approval.",
               i);

         return(false);
        }

      if(i > 0 &&
         candidates[i].creation_time <
            previous_creation_time)
        {
         error_message =
            StringFormat(
               "Entry Candidate history is not chronological at indexes %d and %d.",
               i-1,
               i);

         return(false);
        }

      for(int previous = 0;
          previous < i;
          previous++)
        {
         if(candidates[previous].candidate_id ==
            candidates[i].candidate_id)
           {
            error_message =
               StringFormat(
                  "Entry Candidate history contains duplicate candidate ID %I64u.",
                  candidates[i].candidate_id);

            return(false);
           }
        }

      previous_creation_time =
         candidates[i].creation_time;
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete Entry history wrapper.                         |
//+------------------------------------------------------------------+
bool FTSValidateEntryHistoryContract(
   SFTSEntryHistory &history,
   string           &error_message)
  {
   error_message =
      "";

   if(!history.valid)
     {
      error_message =
         "Entry history contract is not marked valid.";

      return(false);
     }

   if(history.copied_count <= 0 ||
      history.copied_count >
         ArraySize(
            history.candidates))
     {
      error_message =
         "Entry history copied count is invalid.";

      return(false);
     }

   if(history.active_count < 0 ||
      history.risk_eligible_count < 0 ||
      history.buy_count < 0 ||
      history.sell_count < 0 ||
      history.rejected_count < 0 ||
      history.expired_count < 0 ||
      history.duplicate_count < 0 ||
      history.structural_veto_count < 0)
     {
      error_message =
         "Entry history contains a negative counter.";

      return(false);
     }

   if(history.buy_count+
      history.sell_count !=
      history.copied_count)
     {
      error_message =
         "Entry history directional counts do not equal copied count.";

      return(false);
     }

   if(history.active_count >
         history.copied_count ||
      history.risk_eligible_count >
         history.copied_count ||
      history.rejected_count >
         history.copied_count ||
      history.expired_count >
         history.copied_count ||
      history.duplicate_count >
         history.copied_count ||
      history.structural_veto_count >
         history.copied_count)
     {
      error_message =
         "One or more Entry history counters exceed copied count.";

      return(false);
     }

   if(history.risk_eligible_count >
      history.active_count)
     {
      error_message =
         "Risk-eligible Entry history count exceeds active candidates.";

      return(false);
     }

   if(history.first_creation_time <= 0 ||
      history.last_creation_time <= 0 ||
      history.first_creation_time >
         history.last_creation_time)
     {
      error_message =
         "Entry history creation timestamps are invalid.";

      return(false);
     }

   if(history.active_count > 0 &&
      history.latest_active_time <= 0)
     {
      error_message =
         "Entry history has active candidates but no latest active time.";

      return(false);
     }

   if(history.risk_eligible_count > 0 &&
      history.latest_risk_eligible_time <= 0)
     {
      error_message =
         "Entry history has risk-eligible candidates but no latest risk-eligible time.";

      return(false);
     }

   if(!MathIsValidNumber(
         history.highest_quality_score) ||
      !MathIsValidNumber(
         history.lowest_quality_score) ||
      !MathIsValidNumber(
         history.average_quality_score))
     {
      error_message =
         "Entry history contains a non-finite quality score.";

      return(false);
     }

   if(history.highest_quality_score <
         FTS_ENTRY_SCORE_MIN ||
      history.highest_quality_score >
         FTS_ENTRY_SCORE_MAX ||
      history.lowest_quality_score <
         FTS_ENTRY_SCORE_MIN ||
      history.lowest_quality_score >
         FTS_ENTRY_SCORE_MAX ||
      history.average_quality_score <
         FTS_ENTRY_SCORE_MIN ||
      history.average_quality_score >
         FTS_ENTRY_SCORE_MAX)
     {
      error_message =
         "Entry history quality score is outside the supported range.";

      return(false);
     }

   if(history.highest_quality_score <
      history.lowest_quality_score)
     {
      error_message =
         "Entry history highest quality is below lowest quality.";

      return(false);
     }

   string history_error =
      "";

   if(!FTSValidateEntryCandidateHistory(
         history.candidates,
         history.copied_count,
         history_error))
     {
      error_message =
         history_error;

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate capital-safety state across Entry Candidate history.    |
//+------------------------------------------------------------------+
bool FTSValidateEntryCapitalSafety(
   SFTSEntryCandidate &candidates[],
   const int           candidate_count,
   string             &error_message)
  {
   error_message =
      "";

   if(candidate_count < 0 ||
      candidate_count >
         ArraySize(
            candidates))
     {
      error_message =
         "Entry capital-safety candidate count is invalid.";

      return(false);
     }

   for(int i = 0;
       i < candidate_count;
       i++)
     {
      if(candidates[i].risk_engine_approved)
        {
         error_message =
            StringFormat(
               "Entry Candidate %d violates capital safety by containing Risk Engine approval.",
               i);

         return(false);
        }

      if(candidates[i].IsRiskEligible() &&
         candidates[i].confirmation.structural_veto)
        {
         error_message =
            StringFormat(
               "Risk-eligible Entry Candidate %d contains structural veto evidence.",
               i);

         return(false);
        }

      if(candidates[i].IsRiskEligible() &&
         candidates[i].hard_veto_count > 0)
        {
         error_message =
            StringFormat(
               "Risk-eligible Entry Candidate %d contains a hard veto.",
               i);

         return(false);
        }

      if(candidates[i].IsRiskEligible() &&
         (candidates[i].rejected ||
          candidates[i].expired ||
          candidates[i].duplicate))
        {
         error_message =
            StringFormat(
               "Risk-eligible Entry Candidate %d violates lifecycle safety.",
               i);

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return whether Entry Candidate is currently analytically usable. |
//+------------------------------------------------------------------+
bool FTSIsUsableEntryCandidate(
   SFTSEntryCandidate &candidate)
  {
   return(
      candidate.valid &&
      candidate.IsRiskEligible() &&
      !candidate.risk_engine_approved &&
      candidate.confirmation.actionable &&
      !candidate.confirmation.structural_veto);
  }

//+------------------------------------------------------------------+
//| Non-owning Entry Engine query facade.                            |
//+------------------------------------------------------------------+
class CFTSEntryQueryFacade
  {
private:
   CFTSEntryEngine *m_engine;

   bool             m_initialized;

   //+------------------------------------------------------------------+
   //| Validate facade and Entry Engine state.                         |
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
            "Entry Query facade is not initialized.";

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Entry Engine is not initialized.";

         return(false);
        }

      if(require_running &&
         !m_engine.IsRunning())
        {
         error_message =
            "Entry Engine is not running.";

         return(false);
        }

      if(!m_engine.IsValid())
        {
         error_message =
            "Entry Engine is invalid.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryQueryFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize query facade.                                       |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSEntryEngine *engine,
      string          &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Query facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Entry Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Entry Engine must be initialized before its Query facade.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down query facade.                                        |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(
         m_initialized &&
         m_engine != NULL);
     }

   //+------------------------------------------------------------------+
   //| Return latest persistent Entry Candidate.                       |
   //+------------------------------------------------------------------+
   bool GetLatestCandidate(
      SFTSEntryCandidate &candidate,
      string             &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
         return(false);

      return(
         m_engine.GetLatestCandidate(
            candidate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest risk-eligible BUY candidate.                      |
   //+------------------------------------------------------------------+
   bool GetLatestBuyCandidate(
      SFTSEntryCandidate &candidate,
      string             &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetLatestBuyCandidate(
            candidate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest risk-eligible SELL candidate.                     |
   //+------------------------------------------------------------------+
   bool GetLatestSellCandidate(
      SFTSEntryCandidate &candidate,
      string             &error_message)
     {
      candidate.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetLatestSellCandidate(
            candidate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build current downstream Entry state.                           |
   //+------------------------------------------------------------------+
   bool GetState(
      SFTSEntryStateResult &state,
      string               &error_message)
     {
      state.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
        {
         state.error_message =
            error_message;

         return(false);
        }

      SFTSEntryEngineSnapshot snapshot =
         m_engine.Snapshot();

      state.symbol =
         snapshot.symbol;

      state.timeframe =
         snapshot.timeframe;

      state.latest_direction =
         snapshot.latest_direction;

      state.latest_quality =
         snapshot.latest_quality;

      state.engine_state =
         snapshot.state;

      state.latest_entry_price =
         snapshot.latest_entry_price;

      state.latest_stop_loss =
         snapshot.latest_stop_loss;

      state.latest_quality_score =
         snapshot.latest_quality_score;

      state.latest_minimum_risk_reward =
         snapshot.latest_minimum_risk_reward;

      state.latest_actionable =
         snapshot.latest_candidate_actionable;

      state.latest_risk_eligible =
         snapshot.latest_candidate_risk_eligible;

      state.operational =
         snapshot.operational;

      string query_error =
         "";

      state.has_latest_candidate =
         m_engine.GetLatestCandidate(
            state.latest_candidate,
            query_error);

      query_error =
         "";

      state.has_latest_buy =
         m_engine.GetLatestBuyCandidate(
            state.latest_buy_candidate,
            query_error);

      query_error =
         "";

      state.has_latest_sell =
         m_engine.GetLatestSellCandidate(
            state.latest_sell_candidate,
            query_error);

      state.buy_available =
         state.has_latest_buy &&
         FTSIsUsableEntryCandidate(
            state.latest_buy_candidate);

      state.sell_available =
         state.has_latest_sell &&
         FTSIsUsableEntryCandidate(
            state.latest_sell_candidate);

      state.valid =
         snapshot.valid;

      if(snapshot.has_latest_candidate &&
         !state.has_latest_candidate)
        {
         error_message =
            "Entry snapshot reports a candidate that the engine cannot return.";

         state.valid =
            false;

         state.error_message =
            error_message;

         return(false);
        }

      if(state.has_latest_candidate &&
         state.latest_candidate.risk_engine_approved)
        {
         error_message =
            "Latest Entry Candidate violates Phase 16 capital safety.";

         state.valid =
            false;

         state.error_message =
            error_message;

         return(false);
        }

      if(!state.valid)
        {
         error_message =
            "Current Entry state is invalid.";

         state.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent Entry Candidate history.               |
   //+------------------------------------------------------------------+
   bool CopyHistory(
      SFTSEntryHistory &history,
      string           &error_message)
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

      if(!m_engine.CopyCandidates(
            history.candidates,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateEntryCandidateHistory(
            history.candidates,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      double cumulative_quality =
         0.0;

      for(int i = 0;
          i < history.copied_count;
          i++)
        {
         SFTSEntryCandidate candidate =
            history.candidates[i];

         if(candidate.active)
           {
            history.active_count++;

            history.latest_active_time =
               candidate.last_update_time;
           }

         if(candidate.IsRiskEligible())
           {
            history.risk_eligible_count++;

            history.latest_risk_eligible_time =
               candidate.last_update_time;
           }

         if(candidate.buy_candidate)
            history.buy_count++;

         if(candidate.sell_candidate)
            history.sell_count++;

         if(candidate.rejected)
            history.rejected_count++;

         if(candidate.expired)
            history.expired_count++;

         if(candidate.duplicate)
            history.duplicate_count++;

         if(candidate.hard_veto_count > 0 ||
            candidate.confirmation.structural_veto)
            history.structural_veto_count++;

         const double quality_score =
            candidate.quality_result.final_score;

         if(i == 0)
           {
            history.highest_quality_score =
               quality_score;

            history.lowest_quality_score =
               quality_score;
           }
         else
           {
            if(quality_score >
               history.highest_quality_score)
               history.highest_quality_score =
                  quality_score;

            if(quality_score <
               history.lowest_quality_score)
               history.lowest_quality_score =
                  quality_score;
           }

         cumulative_quality +=
            quality_score;
        }

      history.first_creation_time =
         history.candidates[0].creation_time;

      history.last_creation_time =
         history.candidates[
            history.copied_count-1].creation_time;

      history.average_quality_score =
         cumulative_quality/
         (double)history.copied_count;

      history.valid =
         true;

      string history_error =
         "";

      if(!FTSValidateEntryHistoryContract(
            history,
            history_error))
        {
         history.valid =
            false;

         history.error_message =
            history_error;

         error_message =
            history_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Non-owning Entry Engine diagnostics facade.                      |
//+------------------------------------------------------------------+
class CFTSEntryDiagnosticsFacade
  {
private:
   CFTSEntryEngine *m_engine;

   bool             m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSEntryDiagnosticsFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize diagnostics facade.                                 |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSEntryEngine *engine,
      string          &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Entry Diagnostics facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Entry Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Entry Engine must be initialized before diagnostics.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down diagnostics facade.                                  |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(
         m_initialized &&
         m_engine != NULL);
     }

   //+------------------------------------------------------------------+
   //| Build complete Entry diagnostic report.                         |
   //+------------------------------------------------------------------+
   bool BuildReport(
      SFTSEntryDiagnosticReport &report,
      string                    &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Entry Diagnostics facade is not initialized.";

         report.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Entry Engine is not initialized.";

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
         FTSValidateEntryEngineConfiguration(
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

      report.statistics_consistent =
         FTSValidateEntryStatistics(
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

      validation_error =
         "";

      report.snapshot_consistent =
         FTSValidateEntryEngineSnapshot(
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

      if(report.snapshot.candidate_count > 0)
        {
         SFTSEntryCandidate candidates[];

         int candidate_count =
            0;

         if(!m_engine.CopyCandidates(
               candidates,
               candidate_count,
               validation_error))
           {
            ArrayFree(
               candidates);

            error_message =
               validation_error;

            report.error_message =
               error_message;

            return(false);
           }

         report.history_consistent =
            FTSValidateEntryCandidateHistory(
               candidates,
               candidate_count,
               validation_error);

         if(!report.history_consistent)
           {
            ArrayFree(
               candidates);

            error_message =
               validation_error;

            report.error_message =
               error_message;

            return(false);
           }

         validation_error =
            "";

         report.capital_safety_consistent =
            FTSValidateEntryCapitalSafety(
               candidates,
               candidate_count,
               validation_error);

         ArrayFree(
            candidates);

         if(!report.capital_safety_consistent)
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
         report.history_consistent =
            true;

         report.capital_safety_consistent =
            true;
        }

      report.operational =
         report.snapshot.operational &&
         report.module_health ==
            FTS_MODULE_HEALTH_HEALTHY;

      report.valid =
         report.configuration_consistent &&
         report.statistics_consistent &&
         report.snapshot_consistent &&
         report.history_consistent &&
         report.capital_safety_consistent &&
         report.snapshot.valid &&
         StringLen(
            report.summary_text) > 0;

      if(!report.valid)
        {
         error_message =
            StringFormat(
               "Entry diagnostic report is invalid: configuration=%s statistics=%s snapshot=%s history=%s capital_safety=%s snapshot_valid=%s health=%d.",
               report.configuration_consistent ?
                  "true" :
                  "false",
               report.statistics_consistent ?
                  "true" :
                  "false",
               report.snapshot_consistent ?
                  "true" :
                  "false",
               report.history_consistent ?
                  "true" :
                  "false",
               report.capital_safety_consistent ?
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

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return readable diagnostic report.                              |
   //+------------------------------------------------------------------+
   string ReportText(
      SFTSEntryDiagnosticReport &report)
     {
      return(
         StringFormat(
            "operational=%s valid=%s health=%d health_message=%s "
            "configuration_consistent=%s statistics_consistent=%s "
            "snapshot_consistent=%s history_consistent=%s "
            "capital_safety_consistent=%s | %s",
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
            report.statistics_consistent ?
               "true" :
               "false",
            report.snapshot_consistent ?
               "true" :
               "false",
            report.history_consistent ?
               "true" :
               "false",
            report.capital_safety_consistent ?
               "true" :
               "false",
            report.summary_text));
     }
  };

#endif