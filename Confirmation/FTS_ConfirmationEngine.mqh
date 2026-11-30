//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ConfirmationEngine.mqh                              |
//+------------------------------------------------------------------+
#ifndef FTS_CONFIRMATION_ENGINE_MQH
#define FTS_CONFIRMATION_ENGINE_MQH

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
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>
#include <Failure_To_Success/MarketContext/FTS_MarketContextEngine.mqh>
#include <Failure_To_Success/TimeframeEngine/FTS_PreviousPeriodLevels.mqh>
#include <Failure_To_Success/Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh>

//+------------------------------------------------------------------+
//| Confirmation Engine constants.                                   |
//+------------------------------------------------------------------+
#define FTS_MAX_CONFIRMATION_TIMEFRAMES                  8
#define FTS_MAX_CONFIRMATION_RESULTS                  2000
#define FTS_MAX_CONFIRMATION_REJECTIONS                  32

#define FTS_CONFIRMATION_SCORE_MIN                       0.0
#define FTS_CONFIRMATION_SCORE_MAX                     100.0

#define FTS_DEFAULT_CONFIRMATION_THRESHOLD              60.0
#define FTS_DEFAULT_HIGH_CONFIDENCE_THRESHOLD           75.0
#define FTS_DEFAULT_VERY_HIGH_CONFIDENCE_THRESHOLD      85.0
#define FTS_DEFAULT_INSTITUTIONAL_THRESHOLD             95.0

#define FTS_DEFAULT_STRUCTURE_WEIGHT                    35.0
#define FTS_DEFAULT_LIQUIDITY_WEIGHT                    25.0
#define FTS_DEFAULT_ORDER_BLOCK_WEIGHT                  25.0
#define FTS_DEFAULT_TIMEFRAME_WEIGHT                    15.0

#define FTS_DEFAULT_CONTRADICTION_PENALTY               20.0
#define FTS_DEFAULT_NEUTRALITY_TOLERANCE                 5.0
#define FTS_DEFAULT_MIN_DIRECTIONAL_ADVANTAGE           10.0

#define FTS_DEFAULT_MAX_EVIDENCE_AGE_BARS               20
#define FTS_DEFAULT_MAX_TIMEFRAME_CONTRADICTIONS         1

//+------------------------------------------------------------------+
//| Final confirmation direction.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_CONFIRMATION_DIRECTION
  {
   FTS_CONFIRMATION_DIRECTION_NONE = 0,
   FTS_CONFIRMATION_BUY,
   FTS_CONFIRMATION_SELL,
   FTS_CONFIRMATION_NEUTRAL,
   FTS_CONFIRMATION_REJECTED
  };

//+------------------------------------------------------------------+
//| Confirmation confidence classification.                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_CONFIRMATION_CONFIDENCE
  {
   FTS_CONFIRMATION_CONFIDENCE_NONE = 0,
   FTS_CONFIRMATION_CONFIDENCE_REJECTED,
   FTS_CONFIRMATION_CONFIDENCE_LOW,
   FTS_CONFIRMATION_CONFIDENCE_MODERATE,
   FTS_CONFIRMATION_CONFIDENCE_HIGH,
   FTS_CONFIRMATION_CONFIDENCE_VERY_HIGH,
   FTS_CONFIRMATION_CONFIDENCE_INSTITUTIONAL
  };

//+------------------------------------------------------------------+
//| Multi-timeframe alignment quality.                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_CONFIRMATION_ALIGNMENT
  {
   FTS_CONFIRMATION_ALIGNMENT_UNKNOWN = 0,
   FTS_CONFIRMATION_ALIGNMENT_CONTRADICTORY,
   FTS_CONFIRMATION_ALIGNMENT_WEAK,
   FTS_CONFIRMATION_ALIGNMENT_PARTIAL,
   FTS_CONFIRMATION_ALIGNMENT_STRONG,
   FTS_CONFIRMATION_ALIGNMENT_FULL
  };

//+------------------------------------------------------------------+
//| Confirmation scoring component.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_CONFIRMATION_COMPONENT
  {
   FTS_CONFIRMATION_COMPONENT_NONE = 0,
   FTS_CONFIRMATION_COMPONENT_STRUCTURE,
   FTS_CONFIRMATION_COMPONENT_LIQUIDITY,
   FTS_CONFIRMATION_COMPONENT_ORDER_BLOCK,
   FTS_CONFIRMATION_COMPONENT_TIMEFRAME_ALIGNMENT,
   FTS_CONFIRMATION_COMPONENT_CONTRADICTION,
   FTS_CONFIRMATION_COMPONENT_FINAL
  };

//+------------------------------------------------------------------+
//| Confirmation rejection reason.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_CONFIRMATION_REJECTION_REASON
  {
   FTS_CONFIRMATION_REJECTION_NONE = 0,
   FTS_CONFIRMATION_REJECTION_INVALID_INPUT,
   FTS_CONFIRMATION_REJECTION_STRUCTURE_MISSING,
   FTS_CONFIRMATION_REJECTION_STRUCTURE_CONTRADICTION,
   FTS_CONFIRMATION_REJECTION_STRUCTURE_VETO,
   FTS_CONFIRMATION_REJECTION_LIQUIDITY_MISSING,
   FTS_CONFIRMATION_REJECTION_LIQUIDITY_CONTRADICTION,
   FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_MISSING,
   FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_INVALID,
   FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_TERMINAL,
   FTS_CONFIRMATION_REJECTION_TIMEFRAME_MISALIGNMENT,
   FTS_CONFIRMATION_REJECTION_TOO_MANY_CONTRADICTIONS,
   FTS_CONFIRMATION_REJECTION_DIRECTIONAL_TIE,
   FTS_CONFIRMATION_REJECTION_DIRECTIONAL_ADVANTAGE_LOW,
   FTS_CONFIRMATION_REJECTION_SCORE_BELOW_THRESHOLD,
   FTS_CONFIRMATION_REJECTION_STALE_EVIDENCE,
   FTS_CONFIRMATION_REJECTION_UPSTREAM_INVALID,
   FTS_CONFIRMATION_REJECTION_INTERNAL_ERROR,
   FTS_CONFIRMATION_REJECTION_CONTEXT_CONTRADICTION
  };

//+------------------------------------------------------------------+
//| Confirmation lifecycle state.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_CONFIRMATION_STATE
  {
   FTS_CONFIRMATION_STATE_UNINITIALIZED = 0,
   FTS_CONFIRMATION_STATE_CONFIGURED,
   FTS_CONFIRMATION_STATE_INITIALIZING,
   FTS_CONFIRMATION_STATE_INITIALIZED,
   FTS_CONFIRMATION_STATE_RUNNING,
   FTS_CONFIRMATION_STATE_STOPPED,
   FTS_CONFIRMATION_STATE_FAILED,
   FTS_CONFIRMATION_STATE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Directional evidence representation.                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION
  {
   FTS_CONFIRMATION_EVIDENCE_NONE = 0,
   FTS_CONFIRMATION_EVIDENCE_BULLISH,
   FTS_CONFIRMATION_EVIDENCE_BEARISH,
   FTS_CONFIRMATION_EVIDENCE_NEUTRAL,
   FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY
  };

//+------------------------------------------------------------------+
//| One rejection detail.                                            |
//+------------------------------------------------------------------+
struct SFTSConfirmationRejection
  {
   ENUM_FTS_CONFIRMATION_REJECTION_REASON reason;
   ENUM_FTS_CONFIRMATION_COMPONENT        component;

   string                                 message;

   double                                 penalty;

   bool                                   hard_veto;
   bool                                   valid;

   //+------------------------------------------------------------------+
   //| Reset rejection detail.                                         |
   //+------------------------------------------------------------------+
   void Reset()
     {
      reason =
         FTS_CONFIRMATION_REJECTION_NONE;

      component =
         FTS_CONFIRMATION_COMPONENT_NONE;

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
//| One weighted scoring component.                                  |
//+------------------------------------------------------------------+
struct SFTSConfirmationComponentScore
  {
   ENUM_FTS_CONFIRMATION_COMPONENT          component;
   ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION direction;

   double                                   raw_score;
   double                                   normalized_score;
   double                                   weight;
   double                                   weighted_score;
   double                                   penalty;

   bool                                     required;
   bool                                     available;
   bool                                     accepted;
   bool                                     contradictory;
   bool                                     hard_veto;
   bool                                     valid;

   string                                   explanation;
   string                                   error_message;

   //+------------------------------------------------------------------+
   //| Reset component score.                                          |
   //+------------------------------------------------------------------+
   void Reset()
     {
      component =
         FTS_CONFIRMATION_COMPONENT_NONE;

      direction =
         FTS_CONFIRMATION_EVIDENCE_NONE;

      raw_score =
         0.0;

      normalized_score =
         0.0;

      weight =
         0.0;

      weighted_score =
         0.0;

      penalty =
         0.0;

      required =
         false;

      available =
         false;

      accepted =
         false;

      contradictory =
         false;

      hard_veto =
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
//| Market Structure evidence contract.                              |
//+------------------------------------------------------------------+
struct SFTSConfirmationStructureEvidence
  {
   ENUM_FTS_CONFIRMATION_REJECTION_REASON collection_rejection;
   string                                      symbol;
   ENUM_TIMEFRAMES                             timeframe;

   ENUM_FTS_MARKET_TREND                       trend;
   ENUM_FTS_BREAK_TYPE                         latest_break_type;
   ENUM_FTS_BREAK_DIRECTION                    latest_break_direction;
   ENUM_FTS_STRUCTURE_POINT_TYPE               broken_swing_type;
   ENUM_FTS_STRUCTURE_CLASSIFICATION           broken_swing_classification;
   ENUM_FTS_PIVOT_OWNERSHIP                    ownership;
   ENUM_FTS_STRUCTURE_EVENT_COMMIT_STATE       commit_state;

   ulong                                       structure_event_id;
   ulong                                       analysis_cycle_id;
   ulong                                       snapshot_generation;

   datetime                                    source_bar_time;
   datetime                                    confirmation_bar_time;
   datetime                                    commit_time;
   datetime                                    evidence_time;
   datetime                                    break_time;

   double                                      broken_level;
   double                                      confirmation_price;
   double                                      penetration_distance;

   int                                         evidence_age_bars;

   bool                                        bullish;
   bool                                        bearish;
   bool                                        range_bound;
   bool                                        close_confirmed;
   bool                                        external_structure;
   bool                                        structure_confirmed;
   bool                                        hard_veto;
   bool                                        valid;

   bool                                        historical_reconstruction;

   string                                      structure_event_fingerprint;
   string                                      source_contract;
   string                                      veto_reason;
   string                                      error_message;

   //+------------------------------------------------------------------+
   //| Reset structure evidence.                                       |
   //+------------------------------------------------------------------+
   void Reset()
     {
      collection_rejection=FTS_CONFIRMATION_REJECTION_NONE;
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      trend =
         FTS_TREND_UNKNOWN;

      latest_break_type =
         FTS_BREAK_NONE;

      latest_break_direction =
         FTS_BREAK_DIRECTION_NONE;

      broken_swing_type =
         FTS_STRUCTURE_NONE;

      broken_swing_classification =
         (ENUM_FTS_STRUCTURE_CLASSIFICATION)0;

      ownership =
         FTS_PIVOT_OWNER_NONE;

      commit_state =
         FTS_STRUCTURE_EVENT_STATE_NONE;

      structure_event_id =
         0;

      analysis_cycle_id =
         0;

      snapshot_generation =
         0;

      source_bar_time =
         0;

      confirmation_bar_time =
         0;

      commit_time =
         0;

      evidence_time =
         0;

      break_time =
         0;

      broken_level =
         0.0;

      confirmation_price =
         0.0;

      penetration_distance =
         0.0;

      evidence_age_bars =
         0;

      bullish =
         false;

      bearish =
         false;

      range_bound =
         false;

      close_confirmed =
         false;

      external_structure =
         false;

      structure_confirmed =
         false;

      hard_veto =
         false;

      valid =
         false;

      historical_reconstruction =
         false;

      structure_event_fingerprint =
         "";

      source_contract =
         "";

      veto_reason =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Liquidity evidence contract.                                     |
//+------------------------------------------------------------------+
struct SFTSConfirmationLiquidityEvidence
  {
   string                             symbol;
   ENUM_TIMEFRAMES                    timeframe;

   ulong                              liquidity_event_id;
   ulong                              liquidity_pool_id;
   ulong                              analysis_cycle_id;
   ulong                              snapshot_generation;

   ENUM_FTS_LIQUIDITY_COMMIT_STATE    commit_state;

   datetime                           source_bar_time;
   datetime                           confirmation_bar_time;
   datetime                           commit_time;

   bool                               historical_reconstruction;

   string                             liquidity_event_fingerprint;
   string                             source_contract;

   ENUM_FTS_LIQUIDITY_SIDE            swept_side;
   ENUM_FTS_LIQUIDITY_EVENT_TYPE      event_type;

   ENUM_FTS_BREAK_DIRECTION           related_break_direction;
   ENUM_FTS_BREAK_TYPE                related_break_type;

   datetime                           evidence_time;

   double                             pool_level;
   double                             penetration_price;
   double                             rejection_close;
   double                             penetration_distance;

   int                                evidence_age_bars;

   bool                               bullish;
   bool                               bearish;
   bool                               rejection_event;
   bool                               continuation_event;
   bool                               structure_confirmed;
   bool                               confirmed;
   bool                               contradictory;
   bool                               valid;

   string                             error_message;

   //+------------------------------------------------------------------+
   //| Reset liquidity evidence.                                       |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      liquidity_event_id =
         0;

      liquidity_pool_id =
         0;

      analysis_cycle_id =
         0;

      snapshot_generation =
         0;

      commit_state =
         FTS_LIQUIDITY_COMMIT_STATE_NONE;

      source_bar_time =
         0;

      confirmation_bar_time =
         0;

      commit_time =
         0;

      historical_reconstruction =
         false;

      liquidity_event_fingerprint =
         "";

      source_contract =
         "";

      swept_side =
         FTS_LIQUIDITY_SIDE_NONE;

      event_type =
         FTS_LIQUIDITY_EVENT_NONE;

      related_break_direction =
         FTS_BREAK_DIRECTION_NONE;

      related_break_type =
         FTS_BREAK_NONE;

      evidence_time =
         0;

      pool_level =
         0.0;

      penetration_price =
         0.0;

      rejection_close =
         0.0;

      penetration_distance =
         0.0;

      evidence_age_bars =
         0;

      bullish =
         false;

      bearish =
         false;

      rejection_event =
         false;

      continuation_event =
         false;

      structure_confirmed =
         false;

      confirmed =
         false;

      contradictory =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Active Liquidity pool context contract.                           |
//| Context never substitutes for SWEEP/GRAB/BREAKOUT trigger.        |
//+------------------------------------------------------------------+
struct SFTSConfirmationLiquidityContextEvidence
  {
   string                           symbol;
   ENUM_TIMEFRAMES                  timeframe;
   ulong                            liquidity_pool_id;
   ENUM_FTS_LIQUIDITY_SIDE          side;
   ENUM_FTS_LIQUIDITY_SOURCE_TYPE   source_type;
   ENUM_FTS_LIQUIDITY_SCOPE         scope;
   ENUM_FTS_LIQUIDITY_POOL_STATE    state;
   ENUM_FTS_LIQUIDITY_STRENGTH      strength;
   datetime                         creation_time;
   datetime                         last_update_time;
   datetime                         evidence_time;
   int                              age_bars;
   int                              touch_count;
   int                              source_count;
   double                           level;
   double                           zone_low;
   double                           zone_high;
   double                           distance_from_market;
   double                           score;
   bool                             equal_level_pool;
   bool                             untouched;
   bool                             active;
   bool                             targetable;
   bool                             trigger_substitute;
   bool                             valid;
   string                           source_contract;
   string                           message;
   string                           error_message;

   void Reset()
     {
      symbol="";
      timeframe=PERIOD_CURRENT;
      liquidity_pool_id=0;
      side=FTS_LIQUIDITY_SIDE_NONE;
      source_type=FTS_LIQUIDITY_SOURCE_NONE;
      scope=FTS_LIQUIDITY_SCOPE_UNKNOWN;
      state=FTS_LIQUIDITY_POOL_UNINITIALIZED;
      strength=FTS_LIQUIDITY_STRENGTH_UNKNOWN;
      creation_time=0;
      last_update_time=0;
      evidence_time=0;
      age_bars=0;
      touch_count=0;
      source_count=0;
      level=0.0;
      zone_low=0.0;
      zone_high=0.0;
      distance_from_market=0.0;
      score=0.0;
      equal_level_pool=false;
      untouched=false;
      active=false;
      targetable=false;
      trigger_substitute=false;
      valid=false;
      source_contract="";
      message="";
      error_message="";
     }
  };

bool FTSValidateConfirmationLiquidityContextEvidence(
   SFTSConfirmationLiquidityContextEvidence &evidence,
   string                                   &error_message)
  {
   error_message="";

   if(!evidence.valid)
     {
      error_message="Confirmation Liquidity context is not marked valid.";
      return(false);
     }

   if(StringLen(evidence.symbol)==0 ||
      !FTSIsValidTimeframe(evidence.timeframe) ||
      evidence.liquidity_pool_id==0)
     {
      error_message="Confirmation Liquidity context identity is invalid.";
      return(false);
     }

   if(evidence.side!=FTS_LIQUIDITY_BUY_SIDE &&
      evidence.side!=FTS_LIQUIDITY_SELL_SIDE)
     {
      error_message="Confirmation Liquidity context side is invalid.";
      return(false);
     }

   if(evidence.creation_time<=0 ||
      evidence.evidence_time<=0 ||
      !MathIsValidNumber(evidence.level) ||
      evidence.level<=0.0 ||
      !MathIsValidNumber(evidence.zone_low) ||
      !MathIsValidNumber(evidence.zone_high) ||
      evidence.zone_high<evidence.zone_low ||
      !MathIsValidNumber(evidence.score) ||
      evidence.score<0.0)
     {
      error_message="Confirmation Liquidity context values are invalid.";
      return(false);
     }

   if(!evidence.active ||
      !evidence.targetable ||
      evidence.trigger_substitute)
     {
      error_message="Liquidity context must be active, targetable, and non-substituting.";
      return(false);
     }

   if(evidence.source_contract!="ACTIVE_LIQUIDITY_POOL_CONTEXT")
     {
      error_message="Confirmation Liquidity context source contract is invalid.";
      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Order Block evidence contract.                                   |
//+------------------------------------------------------------------+
struct SFTSConfirmationOrderBlockEvidence
  {
   string                               symbol;
   ENUM_TIMEFRAMES                      timeframe;

   ulong                                order_block_id;
   ulong                                order_block_event_id;
   ulong                                analysis_cycle_id;
   ulong                                snapshot_generation;
   string                               order_block_event_fingerprint;

   ENUM_FTS_ORDER_BLOCK_DIRECTION       direction;
   ENUM_FTS_ORDER_BLOCK_SCOPE           scope;
   ENUM_FTS_ORDER_BLOCK_CLASS           block_class;
   ENUM_FTS_ORDER_BLOCK_STATE           state;
   ENUM_FTS_ORDER_BLOCK_STRENGTH        strength;

   datetime                             evidence_time;
   datetime                             confirmation_time;
   datetime                             last_update_time;

   double                               zone_low;
   double                               zone_high;
   double                               midpoint;
   double                               score;
   double                               mitigation_percent;
   double                               distance_from_market;

   int                                  evidence_age_bars;

   bool                                 bullish;
   bool                                 bearish;
   bool                                 structure_confirmed;
   bool                                 liquidity_confirmed;
   bool                                 displacement_confirmed;
   bool                                 untouched;
   bool                                 targetable;
   bool                                 terminal;
   bool                                 committed;
   bool                                 consumed;
   bool                                 accepted;
   bool                                 contradictory;
   bool                                 valid;

   string                               error_message;

   //+------------------------------------------------------------------+
   //| Reset Order Block evidence.                                     |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      order_block_id =
         0;

      order_block_event_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      order_block_event_fingerprint="";

      direction =
         FTS_ORDER_BLOCK_DIRECTION_NONE;

      scope =
         FTS_ORDER_BLOCK_SCOPE_UNKNOWN;

      block_class =
         FTS_ORDER_BLOCK_CLASS_UNKNOWN;

      state =
         FTS_ORDER_BLOCK_UNINITIALIZED;

      strength =
         FTS_ORDER_BLOCK_STRENGTH_UNKNOWN;

      evidence_time =
         0;

      confirmation_time =
         0;

      last_update_time =
         0;

      zone_low =
         0.0;

      zone_high =
         0.0;

      midpoint =
         0.0;

      score =
         0.0;

      mitigation_percent =
         0.0;

      distance_from_market =
         0.0;

      evidence_age_bars =
         0;

      bullish =
         false;

      bearish =
         false;

      structure_confirmed =
         false;

      liquidity_confirmed =
         false;

      displacement_confirmed =
         false;

      untouched =
         false;

      targetable =
         false;

      terminal =
         false;

      committed=false;
      consumed=false;

      accepted =
         false;

      contradictory =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| One timeframe alignment record.                                  |
//+------------------------------------------------------------------+
struct SFTSConfirmationTimeframeEvidence
  {
   ENUM_TIMEFRAMES                           timeframe;
   ENUM_FTS_MARKET_TREND                     trend;
   ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION  direction;

   double                                    weight;
   double                                    directional_score;

   datetime                                  evidence_time;

   int                                       evidence_age_bars;

   bool                                      required;
   bool                                      available;
   bool                                      aligned;
   bool                                      contradictory;
   bool                                      valid;

   string                                    error_message;

   //+------------------------------------------------------------------+
   //| Reset timeframe evidence.                                       |
   //+------------------------------------------------------------------+
   void Reset()
     {
      timeframe =
         PERIOD_CURRENT;

      trend =
         FTS_TREND_UNKNOWN;

      direction =
         FTS_CONFIRMATION_EVIDENCE_NONE;

      weight =
         0.0;

      directional_score =
         0.0;

      evidence_time =
         0;

      evidence_age_bars =
         0;

      required =
         false;

      available =
         false;

      aligned =
         false;

      contradictory =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Multi-timeframe aggregate evidence.                              |
//+------------------------------------------------------------------+
struct SFTSConfirmationTimeframeAlignment
  {
   SFTSConfirmationTimeframeEvidence evidence[];

   ENUM_FTS_CONFIRMATION_ALIGNMENT          alignment;
   ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION dominant_direction;

   int                                      configured_count;
   int                                      available_count;
   int                                      bullish_count;
   int                                      bearish_count;
   int                                      neutral_count;
   int                                      contradiction_count;

   double                                   bullish_weight;
   double                                   bearish_weight;
   double                                   neutral_weight;
   double                                   total_available_weight;
   double                                   alignment_score;

   bool                                     valid;

   string                                   error_message;

   //+------------------------------------------------------------------+
   //| Reset timeframe alignment.                                      |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         evidence);

      alignment =
         FTS_CONFIRMATION_ALIGNMENT_UNKNOWN;

      dominant_direction =
         FTS_CONFIRMATION_EVIDENCE_NONE;

      configured_count =
         0;

      available_count =
         0;

      bullish_count =
         0;

      bearish_count =
         0;

      neutral_count =
         0;

      contradiction_count =
         0;

      bullish_weight =
         0.0;

      bearish_weight =
         0.0;

      neutral_weight =
         0.0;

      total_available_weight =
         0.0;

      alignment_score =
         0.0;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete confirmation score breakdown.                           |
//+------------------------------------------------------------------+
struct SFTSConfirmationScoreBreakdown
  {
   SFTSConfirmationComponentScore structure;
   SFTSConfirmationComponentScore liquidity;
   SFTSConfirmationComponentScore order_block;
   SFTSConfirmationComponentScore timeframe_alignment;
   SFTSConfirmationComponentScore contradiction;

   double                         bullish_evidence_score;
   double                         bearish_evidence_score;
   double                         neutral_evidence_score;

   double                         positive_score;
   double                         total_penalty;
   double                         raw_score;
   double                         final_score;
   double                         directional_advantage;

   bool                           hard_veto;
   bool                           valid;

   string                         error_message;

   //+------------------------------------------------------------------+
   //| Reset score breakdown.                                          |
   //+------------------------------------------------------------------+
   void Reset()
     {
      structure.Reset();
      liquidity.Reset();
      order_block.Reset();
      timeframe_alignment.Reset();
      contradiction.Reset();

      bullish_evidence_score =
         0.0;

      bearish_evidence_score =
         0.0;

      neutral_evidence_score =
         0.0;

      positive_score =
         0.0;

      total_penalty =
         0.0;

      raw_score =
         0.0;

      final_score =
         0.0;

      directional_advantage =
         0.0;

      hard_veto =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Committed Part 6G context retained by Confirmation.              |
//+------------------------------------------------------------------+
struct SFTSConfirmationContextEvidence
  {
   ulong                                  analysis_cycle_id;
   ulong                                  snapshot_generation;
   datetime                               closed_bar_time;
   datetime                               evidence_time;

   string                                 symbol;
   ENUM_TIMEFRAMES                        timeframe;
   string                                 context_fingerprint;

   ulong                                  fvg_snapshot_id;
   ulong                                  fvg_snapshot_generation;
   string                                 fvg_snapshot_fingerprint;
   datetime                               fvg_generated_time;
   bool                                   fvg_snapshot_committed;
   bool                                   fvg_snapshot_current;
   bool                                   fvg_snapshot_valid;

   int                                    bullish_fvg_count;
   int                                    bearish_fvg_count;
   int                                    active_fvg_count;

   ulong                                  selected_fvg_id;
   string                                 selected_fvg_fingerprint;
   ENUM_FTS_FVG_DIRECTION                 selected_fvg_direction;
   ENUM_FTS_FVG_STATE                     selected_fvg_state;
   bool                                   selected_fvg_active;
   bool                                   selected_fvg_partially_filled;
   bool                                   selected_fvg_invalidated;

   bool                                   dealing_range_available;
   bool                                   dealing_range_committed;
   bool                                   dealing_range_invalidated;
   ulong                                  dealing_range_id;
   double                                 dealing_range_low;
   double                                 dealing_range_high;
   double                                 equilibrium_price;
   ENUM_FTS_MARKET_CONTEXT_LOCATION       market_context_location;

   bool                                   previous_daily_levels_available;
   bool                                   previous_weekly_levels_available;
   bool                                   previous_monthly_levels_available;
   double                                 previous_daily_high;
   double                                 previous_daily_low;
   double                                 previous_weekly_high;
   double                                 previous_weekly_low;
   double                                 previous_monthly_high;
   double                                 previous_monthly_low;

   bool                                   committed;
   bool                                   current;
   bool                                   valid;
   string                                 summary;
   string                                 error_message;

   void Reset()
     {
      analysis_cycle_id=0;
      snapshot_generation=0;
      closed_bar_time=0;
      evidence_time=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      context_fingerprint="";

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
      selected_fvg_partially_filled=false;
      selected_fvg_invalidated=false;

      dealing_range_available=false;
      dealing_range_committed=false;
      dealing_range_invalidated=false;
      dealing_range_id=0;
      dealing_range_low=0.0;
      dealing_range_high=0.0;
      equilibrium_price=0.0;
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

      committed=false;
      current=false;
      valid=false;
      summary="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || !committed || !current ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         closed_bar_time<=0 ||
         evidence_time<=0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         StringLen(context_fingerprint)==0 ||
         fvg_snapshot_id==0 ||
         fvg_snapshot_generation==0 ||
         StringLen(fvg_snapshot_fingerprint)==0 ||
         fvg_generated_time<=0 ||
         !fvg_snapshot_committed ||
         !fvg_snapshot_current ||
         !fvg_snapshot_valid ||
         bullish_fvg_count<0 ||
         bearish_fvg_count<0 ||
         active_fvg_count<0)
        {
         validation_error="Confirmation context identity or state is invalid.";
         return(false);
        }

      if(active_fvg_count>0)
        {
         if(selected_fvg_id==0 ||
            StringLen(selected_fvg_fingerprint)==0 ||
            selected_fvg_direction==FTS_FVG_DIRECTION_NONE ||
            selected_fvg_state==FTS_FVG_STATE_FILLED ||
            selected_fvg_state==FTS_FVG_STATE_INVALIDATED ||
            selected_fvg_state==FTS_FVG_STATE_EXPIRED ||
            selected_fvg_invalidated ||
            !selected_fvg_active)
           {
            validation_error="Selected FVG is missing, terminal, stale, or invalidated.";
            return(false);
           }
        }

      if(dealing_range_available)
        {
         if(!dealing_range_committed ||
            dealing_range_invalidated ||
            dealing_range_id==0 ||
            !MathIsValidNumber(dealing_range_low) ||
            !MathIsValidNumber(dealing_range_high) ||
            !MathIsValidNumber(equilibrium_price) ||
            dealing_range_low<=0.0 ||
            dealing_range_high<=dealing_range_low ||
            equilibrium_price<dealing_range_low ||
            equilibrium_price>dealing_range_high ||
            market_context_location==FTS_CONTEXT_LOCATION_UNAVAILABLE)
           {
            validation_error="Committed premium/discount context is invalid.";
            return(false);
           }
        }

      if(previous_daily_levels_available &&
         (!MathIsValidNumber(previous_daily_high) ||
          !MathIsValidNumber(previous_daily_low) ||
          previous_daily_high<previous_daily_low))
        {
         validation_error="Previous daily high/low pair is invalid.";
         return(false);
        }

      if(previous_weekly_levels_available &&
         (!MathIsValidNumber(previous_weekly_high) ||
          !MathIsValidNumber(previous_weekly_low) ||
          previous_weekly_high<previous_weekly_low))
        {
         validation_error="Previous weekly high/low pair is invalid.";
         return(false);
        }

      if(previous_monthly_levels_available &&
         (!MathIsValidNumber(previous_monthly_high) ||
          !MathIsValidNumber(previous_monthly_low) ||
          previous_monthly_high<previous_monthly_low))
        {
         validation_error="Previous monthly high/low pair is invalid.";
         return(false);
        }

      return(true);
     }

   bool DirectionallyCompatible(
      const ENUM_FTS_CONFIRMATION_DIRECTION direction) const
     {
      if(active_fvg_count<=0)
         return(true);

      if(direction==FTS_CONFIRMATION_BUY)
         return(selected_fvg_direction==FTS_FVG_BULLISH);

      if(direction==FTS_CONFIRMATION_SELL)
         return(selected_fvg_direction==FTS_FVG_BEARISH);

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Final Confirmation Engine result.                                |
//+------------------------------------------------------------------+
struct SFTSConfirmationResult
  {
   ulong                                confirmation_id;

   string                               symbol;
   ENUM_TIMEFRAMES                      timeframe;

   ENUM_FTS_CONFIRMATION_DIRECTION      direction;
   ENUM_FTS_CONFIRMATION_CONFIDENCE     confidence;
   ENUM_FTS_CONFIRMATION_STATE          engine_state;

   SFTSConfirmationStructureEvidence    structure_evidence;
   SFTSConfirmationLiquidityEvidence    liquidity_evidence;
   SFTSConfirmationLiquidityContextEvidence
                                        liquidity_context_evidence;
   SFTSConfirmationOrderBlockEvidence   order_block_evidence;
   SFTSConfirmationTimeframeAlignment   timeframe_alignment;
   SFTSConfirmationScoreBreakdown       breakdown;
   SFTSConfirmationContextEvidence      context_evidence;

   SFTSConfirmationRejection            rejections[];

   datetime                             evaluation_time;
   datetime                             evidence_time;

   double                               score;
   double                               threshold;
   double                               bullish_score;
   double                               bearish_score;
   double                               directional_advantage;

   int                                  rejection_count;
   int                                  hard_veto_count;

   bool                                 buy_confirmed;
   bool                                 sell_confirmed;
   bool                                 neutral;
   bool                                 rejected;
   bool                                 threshold_passed;
   bool                                 structural_veto;
   bool                                 confirmation_valid;
   bool                                 valid;

   string                               summary;
   string                               error_message;

   //+------------------------------------------------------------------+
   //| Reset confirmation result.                                       |
   //+------------------------------------------------------------------+
   void Reset()
     {
      confirmation_id =
         0;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      direction =
         FTS_CONFIRMATION_DIRECTION_NONE;

      confidence =
         FTS_CONFIRMATION_CONFIDENCE_NONE;

      engine_state =
         FTS_CONFIRMATION_STATE_UNINITIALIZED;

      structure_evidence.Reset();
      liquidity_evidence.Reset();
      liquidity_context_evidence.Reset();
      order_block_evidence.Reset();
      timeframe_alignment.Reset();
      breakdown.Reset();
      context_evidence.Reset();

      ArrayFree(
         rejections);

      evaluation_time =
         0;

      evidence_time =
         0;

      score =
         0.0;

      threshold =
         0.0;

      bullish_score =
         0.0;

      bearish_score =
         0.0;

      directional_advantage =
         0.0;

      rejection_count =
         0;

      hard_veto_count =
         0;

      buy_confirmed =
         false;

      sell_confirmed =
         false;

      neutral =
         false;

      rejected =
         false;

      threshold_passed =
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

   //+------------------------------------------------------------------+
   //| Return whether confirmation authorizes downstream consideration.|
   //+------------------------------------------------------------------+
   bool IsActionable()
     {
      return(
         valid &&
         confirmation_valid &&
         threshold_passed &&
         !rejected &&
         !structural_veto &&
         (buy_confirmed ||
          sell_confirmed));
     }

   //+------------------------------------------------------------------+
   //| Return whether result is a BUY confirmation.                    |
   //+------------------------------------------------------------------+
   bool IsBuy()
     {
      return(
         IsActionable() &&
         direction ==
            FTS_CONFIRMATION_BUY &&
         buy_confirmed &&
         !sell_confirmed);
     }

   //+------------------------------------------------------------------+
   //| Return whether result is a SELL confirmation.                   |
   //+------------------------------------------------------------------+
   bool IsSell()
     {
      return(
         IsActionable() &&
         direction ==
            FTS_CONFIRMATION_SELL &&
         sell_confirmed &&
         !buy_confirmed);
     }
  };

//+------------------------------------------------------------------+
//| Confirmation Engine configuration.                              |
//+------------------------------------------------------------------+
struct SFTSConfirmationEngineConfig
  {
   double structure_weight;
   double liquidity_weight;
   double order_block_weight;
   double timeframe_alignment_weight;

   double confirmation_threshold;
   double high_confidence_threshold;
   double very_high_confidence_threshold;
   double institutional_threshold;

   double contradiction_penalty;
   double neutrality_tolerance;
   double minimum_directional_advantage;

   int    maximum_evidence_age_bars;
   int    maximum_timeframe_contradictions;

   bool   require_structure;
   bool   require_liquidity;
   bool   require_order_block;
   bool   require_timeframe_alignment;

   bool   structure_has_veto_authority;
   bool   liquidity_has_veto_authority;
   bool   order_block_has_veto_authority;
   bool   timeframe_alignment_has_veto_authority;
   bool   reject_terminal_order_blocks;
   bool   reject_stale_evidence;
   bool   reject_directional_ties;
   bool   reject_excessive_contradictions;

   bool   allow_structure_only;
   bool   allow_liquidity_only;
   bool   allow_order_block_only;

   bool   enable_buy_confirmations;
   bool   enable_sell_confirmations;

   bool   publish_events;
   bool   log_evaluations;
   bool   log_rejections;
   bool   log_confirmations;

   ENUM_TIMEFRAMES alignment_timeframes[
      FTS_MAX_CONFIRMATION_TIMEFRAMES];

   double alignment_weights[
      FTS_MAX_CONFIRMATION_TIMEFRAMES];

   bool   alignment_required[
      FTS_MAX_CONFIRMATION_TIMEFRAMES];

   int    alignment_timeframe_count;

   //+------------------------------------------------------------------+
   //| Set production defaults.                                        |
   //+------------------------------------------------------------------+
   void SetDefaults()
     {
      structure_weight =
         FTS_DEFAULT_STRUCTURE_WEIGHT;

      liquidity_weight =
         FTS_DEFAULT_LIQUIDITY_WEIGHT;

      order_block_weight =
         FTS_DEFAULT_ORDER_BLOCK_WEIGHT;

      timeframe_alignment_weight =
         FTS_DEFAULT_TIMEFRAME_WEIGHT;

      confirmation_threshold =
         FTS_DEFAULT_CONFIRMATION_THRESHOLD;

      high_confidence_threshold =
         FTS_DEFAULT_HIGH_CONFIDENCE_THRESHOLD;

      very_high_confidence_threshold =
         FTS_DEFAULT_VERY_HIGH_CONFIDENCE_THRESHOLD;

      institutional_threshold =
         FTS_DEFAULT_INSTITUTIONAL_THRESHOLD;

      contradiction_penalty =
         FTS_DEFAULT_CONTRADICTION_PENALTY;

      neutrality_tolerance =
         FTS_DEFAULT_NEUTRALITY_TOLERANCE;

      minimum_directional_advantage =
         FTS_DEFAULT_MIN_DIRECTIONAL_ADVANTAGE;

      maximum_evidence_age_bars =
         FTS_DEFAULT_MAX_EVIDENCE_AGE_BARS;

      maximum_timeframe_contradictions =
         FTS_DEFAULT_MAX_TIMEFRAME_CONTRADICTIONS;

      require_structure =
         true;

      require_liquidity =
         true;

      require_order_block =
         true;

      require_timeframe_alignment =
         true;

      structure_has_veto_authority =
         true;

      liquidity_has_veto_authority =
         true;

      order_block_has_veto_authority =
         true;

      timeframe_alignment_has_veto_authority =
         true;

      reject_terminal_order_blocks =
         true;

      reject_stale_evidence =
         true;

      reject_directional_ties =
         true;

      reject_excessive_contradictions =
         true;

      allow_structure_only =
         false;

      allow_liquidity_only =
         false;

      allow_order_block_only =
         false;

      enable_buy_confirmations =
         true;

      enable_sell_confirmations =
         true;

      publish_events =
         true;

      log_evaluations =
         false;

      log_rejections =
         true;

      log_confirmations =
         true;

      alignment_timeframe_count =
         3;

      for(int i = 0;
          i < FTS_MAX_CONFIRMATION_TIMEFRAMES;
          i++)
        {
         alignment_timeframes[i] =
            PERIOD_CURRENT;

         alignment_weights[i] =
            0.0;

         alignment_required[i] =
            false;
        }

      alignment_timeframes[0] =
         PERIOD_M15;

      alignment_timeframes[1] =
         PERIOD_H1;

      alignment_timeframes[2] =
         PERIOD_H4;

      alignment_weights[0] =
         0.20;

      alignment_weights[1] =
         0.30;

      alignment_weights[2] =
         0.50;

      alignment_required[0] =
         false;

      alignment_required[1] =
         true;

      alignment_required[2] =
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

      if(!MathIsValidNumber(
            structure_weight) ||
         structure_weight < 0.0)
        {
         error_message =
            "Structure weight is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            liquidity_weight) ||
         liquidity_weight < 0.0)
        {
         error_message =
            "Liquidity weight is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            order_block_weight) ||
         order_block_weight < 0.0)
        {
         error_message =
            "Order Block weight is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            timeframe_alignment_weight) ||
         timeframe_alignment_weight < 0.0)
        {
         error_message =
            "Timeframe-alignment weight is invalid.";

         return(false);
        }

      const double weight_total =
         structure_weight+
         liquidity_weight+
         order_block_weight+
         timeframe_alignment_weight;

      if(MathAbs(
            weight_total-
            FTS_CONFIRMATION_SCORE_MAX) >
         0.000001)
        {
         error_message =
            StringFormat(
               "Confirmation component weights must total %.2f. Actual=%.6f.",
               FTS_CONFIRMATION_SCORE_MAX,
               weight_total);

         return(false);
        }

      if(!MathIsValidNumber(
            confirmation_threshold) ||
         confirmation_threshold <
            FTS_CONFIRMATION_SCORE_MIN ||
         confirmation_threshold >
            FTS_CONFIRMATION_SCORE_MAX)
        {
         error_message =
            "Confirmation threshold is outside the valid score range.";

         return(false);
        }

      if(!MathIsValidNumber(
            high_confidence_threshold) ||
         !MathIsValidNumber(
            very_high_confidence_threshold) ||
         !MathIsValidNumber(
            institutional_threshold))
        {
         error_message =
            "One or more confidence thresholds are non-finite.";

         return(false);
        }

      if(high_confidence_threshold <
            confirmation_threshold ||
         very_high_confidence_threshold <
            high_confidence_threshold ||
         institutional_threshold <
            very_high_confidence_threshold ||
         institutional_threshold >
            FTS_CONFIRMATION_SCORE_MAX)
        {
         error_message =
            "Confirmation confidence thresholds are not monotonic.";

         return(false);
        }

      if(!MathIsValidNumber(
            contradiction_penalty) ||
         contradiction_penalty < 0.0 ||
         contradiction_penalty >
            FTS_CONFIRMATION_SCORE_MAX)
        {
         error_message =
            "Contradiction penalty is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            neutrality_tolerance) ||
         neutrality_tolerance < 0.0 ||
         neutrality_tolerance >
            FTS_CONFIRMATION_SCORE_MAX)
        {
         error_message =
            "Neutrality tolerance is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            minimum_directional_advantage) ||
         minimum_directional_advantage < 0.0 ||
         minimum_directional_advantage >
            FTS_CONFIRMATION_SCORE_MAX)
        {
         error_message =
            "Minimum directional advantage is invalid.";

         return(false);
        }

      if(maximum_evidence_age_bars < 1)
        {
         error_message =
            "Maximum evidence age must be at least one bar.";

         return(false);
        }

      if(maximum_timeframe_contradictions < 0 ||
         maximum_timeframe_contradictions >
            FTS_MAX_CONFIRMATION_TIMEFRAMES)
        {
         error_message =
            "Maximum timeframe contradictions is invalid.";

         return(false);
        }

      if(!enable_buy_confirmations &&
         !enable_sell_confirmations)
        {
         error_message =
            "At least one confirmation direction must be enabled.";

         return(false);
        }

      if(!require_structure &&
         !require_liquidity &&
         !require_order_block &&
         !require_timeframe_alignment &&
         !allow_structure_only &&
         !allow_liquidity_only &&
         !allow_order_block_only)
        {
         error_message =
            "Confirmation Engine has no enabled evidence source.";

         return(false);
        }

      if(require_timeframe_alignment)
        {
         if(alignment_timeframe_count < 1 ||
            alignment_timeframe_count >
               FTS_MAX_CONFIRMATION_TIMEFRAMES)
           {
            error_message =
               "Alignment timeframe count is invalid.";

            return(false);
           }

         double alignment_weight_total =
            0.0;

         for(int i = 0;
             i < alignment_timeframe_count;
             i++)
           {
            const ENUM_TIMEFRAMES resolved_timeframe =
               FTSResolveTimeframe(
                  alignment_timeframes[i]);

            if(!FTSIsValidTimeframe(
                  resolved_timeframe))
              {
               error_message =
                  StringFormat(
                     "Alignment timeframe %d is invalid.",
                     i);

               return(false);
              }

            if(!MathIsValidNumber(
                  alignment_weights[i]) ||
               alignment_weights[i] < 0.0)
              {
               error_message =
                  StringFormat(
                     "Alignment timeframe weight %d is invalid.",
                     i);

               return(false);
              }

            alignment_weight_total +=
               alignment_weights[i];

            for(int previous = 0;
                previous < i;
                previous++)
              {
               if(FTSResolveTimeframe(
                     alignment_timeframes[previous]) ==
                  resolved_timeframe)
                 {
                  error_message =
                     StringFormat(
                        "Alignment timeframe %s is duplicated.",
                        EnumToString(
                           resolved_timeframe));

                  return(false);
                 }
              }
           }

         if(MathAbs(
               alignment_weight_total-
               1.0) >
            0.000001)
           {
            error_message =
               StringFormat(
                  "Alignment timeframe weights must total 1.0. Actual=%.6f.",
                  alignment_weight_total);

            return(false);
           }
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Confirmation Engine cumulative statistics.                       |
//+------------------------------------------------------------------+
struct SFTSConfirmationStatistics
  {
   ulong evaluation_attempts;
   ulong successful_evaluations;
   ulong failed_evaluations;

   ulong buy_confirmations;
   ulong sell_confirmations;
   ulong neutral_results;
   ulong rejected_results;

   ulong threshold_passes;
   ulong threshold_failures;

   ulong structural_vetoes;
   ulong structure_missing_rejections;
   ulong liquidity_missing_rejections;
   ulong order_block_missing_rejections;
   ulong timeframe_alignment_rejections;
   ulong contradiction_rejections;
   ulong directional_tie_rejections;
   ulong stale_evidence_rejections;

   ulong institutional_confidence_results;
   ulong very_high_confidence_results;
   ulong high_confidence_results;
   ulong moderate_confidence_results;
   ulong low_confidence_results;

   ulong published_confirmation_events;
   ulong published_rejection_events;
   ulong publication_failures;

   datetime initialization_time;
   datetime last_evaluation_time;
   datetime last_success_time;
   datetime last_failure_time;
   datetime last_buy_confirmation_time;
   datetime last_sell_confirmation_time;
   datetime last_rejection_time;

   double   highest_score;
   double   lowest_score;
   double   cumulative_score;

   string   last_error;

   //+------------------------------------------------------------------+
   //| Reset statistics.                                                |
   //+------------------------------------------------------------------+
   void Reset()
     {
      evaluation_attempts =
         0;

      successful_evaluations =
         0;

      failed_evaluations =
         0;

      buy_confirmations =
         0;

      sell_confirmations =
         0;

      neutral_results =
         0;

      rejected_results =
         0;

      threshold_passes =
         0;

      threshold_failures =
         0;

      structural_vetoes =
         0;

      structure_missing_rejections =
         0;

      liquidity_missing_rejections =
         0;

      order_block_missing_rejections =
         0;

      timeframe_alignment_rejections =
         0;

      contradiction_rejections =
         0;

      directional_tie_rejections =
         0;

      stale_evidence_rejections =
         0;

      institutional_confidence_results =
         0;

      very_high_confidence_results =
         0;

      high_confidence_results =
         0;

      moderate_confidence_results =
         0;

      low_confidence_results =
         0;

      published_confirmation_events =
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

      last_buy_confirmation_time =
         0;

      last_sell_confirmation_time =
         0;

      last_rejection_time =
         0;

      highest_score =
         0.0;

      lowest_score =
         0.0;

      cumulative_score =
         0.0;

      last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return evaluation success rate.                                 |
   //+------------------------------------------------------------------+
   double SuccessRatePercent()
     {
      if(evaluation_attempts == 0)
         return(0.0);

      return(
         100.0*
         (double)successful_evaluations/
         (double)evaluation_attempts);
     }

   //+------------------------------------------------------------------+
   //| Return average successful score.                                |
   //+------------------------------------------------------------------+
   double AverageScore()
     {
      if(successful_evaluations == 0)
         return(0.0);

      return(
         cumulative_score/
         (double)successful_evaluations);
     }
  };

//+------------------------------------------------------------------+
//| Public Confirmation Engine snapshot.                             |
//+------------------------------------------------------------------+
struct SFTSConfirmationEngineSnapshot
  {
   string                          symbol;
   ENUM_TIMEFRAMES                 timeframe;

   ENUM_FTS_CONFIRMATION_STATE     state;
   ENUM_FTS_CONFIRMATION_DIRECTION latest_direction;
   ENUM_FTS_CONFIRMATION_CONFIDENCE latest_confidence;

   ulong                           evaluation_cycle;
   ulong                           result_count;

   datetime                        initialization_time;
   datetime                        last_evaluation_time;
   datetime                        last_success_time;
   datetime                        last_failure_time;
   datetime                        latest_confirmation_time;

   double                          latest_score;
   double                          confirmation_threshold;

   bool                            has_latest_result;
   bool                            latest_result_actionable;
   bool                            configured;
   bool                            initialized;
   bool                            running;
   bool                            operational;
   bool                            valid;

   string                          last_error;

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
         FTS_CONFIRMATION_STATE_UNINITIALIZED;

      latest_direction =
         FTS_CONFIRMATION_DIRECTION_NONE;

      latest_confidence =
         FTS_CONFIRMATION_CONFIDENCE_NONE;

      evaluation_cycle =
         0;

      result_count =
         0;

      initialization_time =
         0;

      last_evaluation_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      latest_confirmation_time =
         0;

      latest_score =
         0.0;

      confirmation_threshold =
         0.0;

      has_latest_result =
         false;

      latest_result_actionable =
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
//| Convert confirmation direction to text.                          |
//+------------------------------------------------------------------+
string FTSConfirmationDirectionToString(
   const ENUM_FTS_CONFIRMATION_DIRECTION direction)
  {
   switch(direction)
     {
      case FTS_CONFIRMATION_DIRECTION_NONE:
         return("NONE");

      case FTS_CONFIRMATION_BUY:
         return("BUY");

      case FTS_CONFIRMATION_SELL:
         return("SELL");

      case FTS_CONFIRMATION_NEUTRAL:
         return("NEUTRAL");

      case FTS_CONFIRMATION_REJECTED:
         return("REJECTED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert confidence to text.                                      |
//+------------------------------------------------------------------+
string FTSConfirmationConfidenceToString(
   const ENUM_FTS_CONFIRMATION_CONFIDENCE confidence)
  {
   switch(confidence)
     {
      case FTS_CONFIRMATION_CONFIDENCE_NONE:
         return("NONE");

      case FTS_CONFIRMATION_CONFIDENCE_REJECTED:
         return("REJECTED");

      case FTS_CONFIRMATION_CONFIDENCE_LOW:
         return("LOW");

      case FTS_CONFIRMATION_CONFIDENCE_MODERATE:
         return("MODERATE");

      case FTS_CONFIRMATION_CONFIDENCE_HIGH:
         return("HIGH");

      case FTS_CONFIRMATION_CONFIDENCE_VERY_HIGH:
         return("VERY_HIGH");

      case FTS_CONFIRMATION_CONFIDENCE_INSTITUTIONAL:
         return("INSTITUTIONAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert alignment quality to text.                               |
//+------------------------------------------------------------------+
string FTSConfirmationAlignmentToString(
   const ENUM_FTS_CONFIRMATION_ALIGNMENT alignment)
  {
   switch(alignment)
     {
      case FTS_CONFIRMATION_ALIGNMENT_UNKNOWN:
         return("UNKNOWN");

      case FTS_CONFIRMATION_ALIGNMENT_CONTRADICTORY:
         return("CONTRADICTORY");

      case FTS_CONFIRMATION_ALIGNMENT_WEAK:
         return("WEAK");

      case FTS_CONFIRMATION_ALIGNMENT_PARTIAL:
         return("PARTIAL");

      case FTS_CONFIRMATION_ALIGNMENT_STRONG:
         return("STRONG");

      case FTS_CONFIRMATION_ALIGNMENT_FULL:
         return("FULL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert component to text.                                       |
//+------------------------------------------------------------------+
string FTSConfirmationComponentToString(
   const ENUM_FTS_CONFIRMATION_COMPONENT component)
  {
   switch(component)
     {
      case FTS_CONFIRMATION_COMPONENT_NONE:
         return("NONE");

      case FTS_CONFIRMATION_COMPONENT_STRUCTURE:
         return("STRUCTURE");

      case FTS_CONFIRMATION_COMPONENT_LIQUIDITY:
         return("LIQUIDITY");

      case FTS_CONFIRMATION_COMPONENT_ORDER_BLOCK:
         return("ORDER_BLOCK");

      case FTS_CONFIRMATION_COMPONENT_TIMEFRAME_ALIGNMENT:
         return("TIMEFRAME_ALIGNMENT");

      case FTS_CONFIRMATION_COMPONENT_CONTRADICTION:
         return("CONTRADICTION");

      case FTS_CONFIRMATION_COMPONENT_FINAL:
         return("FINAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert evidence direction to text.                              |
//+------------------------------------------------------------------+
string FTSConfirmationEvidenceDirectionToString(
   const ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION direction)
  {
   switch(direction)
     {
      case FTS_CONFIRMATION_EVIDENCE_NONE:
         return("NONE");

      case FTS_CONFIRMATION_EVIDENCE_BULLISH:
         return("BULLISH");

      case FTS_CONFIRMATION_EVIDENCE_BEARISH:
         return("BEARISH");

      case FTS_CONFIRMATION_EVIDENCE_NEUTRAL:
         return("NEUTRAL");

      case FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY:
         return("CONTRADICTORY");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert rejection reason to text.                                |
//+------------------------------------------------------------------+
string FTSConfirmationRejectionReasonToString(
   const ENUM_FTS_CONFIRMATION_REJECTION_REASON reason)
  {
   switch(reason)
     {
      case FTS_CONFIRMATION_REJECTION_NONE:
         return("NONE");

      case FTS_CONFIRMATION_REJECTION_INVALID_INPUT:
         return("INVALID_INPUT");

      case FTS_CONFIRMATION_REJECTION_STRUCTURE_MISSING:
         return("STRUCTURE_MISSING");

      case FTS_CONFIRMATION_REJECTION_STRUCTURE_CONTRADICTION:
         return("STRUCTURE_CONTRADICTION");

      case FTS_CONFIRMATION_REJECTION_STRUCTURE_VETO:
         return("STRUCTURE_VETO");

      case FTS_CONFIRMATION_REJECTION_LIQUIDITY_MISSING:
         return("LIQUIDITY_MISSING");

      case FTS_CONFIRMATION_REJECTION_LIQUIDITY_CONTRADICTION:
         return("LIQUIDITY_CONTRADICTION");

      case FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_MISSING:
         return("ORDER_BLOCK_MISSING");

      case FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_INVALID:
         return("ORDER_BLOCK_INVALID");

      case FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_TERMINAL:
         return("ORDER_BLOCK_TERMINAL");

      case FTS_CONFIRMATION_REJECTION_TIMEFRAME_MISALIGNMENT:
         return("TIMEFRAME_MISALIGNMENT");

      case FTS_CONFIRMATION_REJECTION_TOO_MANY_CONTRADICTIONS:
         return("TOO_MANY_CONTRADICTIONS");

      case FTS_CONFIRMATION_REJECTION_DIRECTIONAL_TIE:
         return("DIRECTIONAL_TIE");

      case FTS_CONFIRMATION_REJECTION_DIRECTIONAL_ADVANTAGE_LOW:
         return("DIRECTIONAL_ADVANTAGE_LOW");

      case FTS_CONFIRMATION_REJECTION_SCORE_BELOW_THRESHOLD:
         return("SCORE_BELOW_THRESHOLD");

      case FTS_CONFIRMATION_REJECTION_STALE_EVIDENCE:
         return("STALE_EVIDENCE");

      case FTS_CONFIRMATION_REJECTION_UPSTREAM_INVALID:
         return("UPSTREAM_INVALID");

      case FTS_CONFIRMATION_REJECTION_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
      case FTS_CONFIRMATION_REJECTION_CONTEXT_CONTRADICTION:
         return("CONTEXT_CONTRADICTION");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert engine state to text.                                    |
//+------------------------------------------------------------------+
string FTSConfirmationStateToString(
   const ENUM_FTS_CONFIRMATION_STATE state)
  {
   switch(state)
     {
      case FTS_CONFIRMATION_STATE_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_CONFIRMATION_STATE_CONFIGURED:
         return("CONFIGURED");

      case FTS_CONFIRMATION_STATE_INITIALIZING:
         return("INITIALIZING");

      case FTS_CONFIRMATION_STATE_INITIALIZED:
         return("INITIALIZED");

      case FTS_CONFIRMATION_STATE_RUNNING:
         return("RUNNING");

      case FTS_CONFIRMATION_STATE_STOPPED:
         return("STOPPED");

      case FTS_CONFIRMATION_STATE_FAILED:
         return("FAILED");

      case FTS_CONFIRMATION_STATE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Resolve confidence from score and configuration.                 |
//+------------------------------------------------------------------+
ENUM_FTS_CONFIRMATION_CONFIDENCE FTSResolveConfirmationConfidence(
   const double                       score,
   SFTSConfirmationEngineConfig      &configuration,
   const bool                         rejected)
  {
   if(rejected)
      return(
         FTS_CONFIRMATION_CONFIDENCE_REJECTED);

   if(score >=
      configuration.institutional_threshold)
      return(
         FTS_CONFIRMATION_CONFIDENCE_INSTITUTIONAL);

   if(score >=
      configuration.very_high_confidence_threshold)
      return(
         FTS_CONFIRMATION_CONFIDENCE_VERY_HIGH);

   if(score >=
      configuration.high_confidence_threshold)
      return(
         FTS_CONFIRMATION_CONFIDENCE_HIGH);

   if(score >=
      configuration.confirmation_threshold)
      return(
         FTS_CONFIRMATION_CONFIDENCE_MODERATE);

   return(
      FTS_CONFIRMATION_CONFIDENCE_LOW);
  }

//+------------------------------------------------------------------+
//| Validate one rejection record.                                   |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationRejection(
   SFTSConfirmationRejection &rejection,
   string                    &error_message)
  {
   error_message =
      "";

   if(!rejection.valid)
     {
      error_message =
         "Confirmation rejection is not marked valid.";

      return(false);
     }

   if(rejection.reason ==
      FTS_CONFIRMATION_REJECTION_NONE)
     {
      error_message =
         "Confirmation rejection reason is undefined.";

      return(false);
     }

   if(rejection.component ==
      FTS_CONFIRMATION_COMPONENT_NONE)
     {
      error_message =
         "Confirmation rejection component is undefined.";

      return(false);
     }

   if(StringLen(
         rejection.message) == 0)
     {
      error_message =
         "Confirmation rejection message is empty.";

      return(false);
     }

   if(!MathIsValidNumber(
         rejection.penalty) ||
      rejection.penalty < 0.0 ||
      rejection.penalty >
         FTS_CONFIRMATION_SCORE_MAX)
     {
      error_message =
         "Confirmation rejection penalty is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one component score.                                    |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationComponentScore(
   SFTSConfirmationComponentScore &component,
   string                         &error_message)
  {
   error_message =
      "";

   if(!component.valid)
     {
      error_message =
         "Confirmation component score is not marked valid.";

      return(false);
     }

   if(component.component ==
      FTS_CONFIRMATION_COMPONENT_NONE)
     {
      error_message =
         "Confirmation component type is undefined.";

      return(false);
     }

   if(!MathIsValidNumber(
         component.raw_score) ||
      !MathIsValidNumber(
         component.normalized_score) ||
      !MathIsValidNumber(
         component.weight) ||
      !MathIsValidNumber(
         component.weighted_score) ||
      !MathIsValidNumber(
         component.penalty))
     {
      error_message =
         "Confirmation component contains a non-finite score.";

      return(false);
     }

   if(component.normalized_score < 0.0 ||
      component.normalized_score > 1.0)
     {
      error_message =
         "Confirmation normalized component score must be between 0 and 1.";

      return(false);
     }

   if(component.weight < 0.0 ||
      component.weight >
         FTS_CONFIRMATION_SCORE_MAX)
     {
      error_message =
         "Confirmation component weight is invalid.";

      return(false);
     }

   if(component.weighted_score < 0.0 ||
      component.weighted_score >
         component.weight+
         0.000001)
     {
      error_message =
         "Confirmation weighted component score exceeds its weight.";

      return(false);
     }

   if(component.penalty < 0.0 ||
      component.penalty >
         FTS_CONFIRMATION_SCORE_MAX)
     {
      error_message =
         "Confirmation component penalty is invalid.";

      return(false);
     }

   const double calculated_weighted_score =
      component.normalized_score*
      component.weight;

   if(MathAbs(
         calculated_weighted_score-
         component.weighted_score) >
      0.000001)
     {
      error_message =
         "Confirmation weighted component score is inconsistent.";

      return(false);
     }

   if(component.accepted &&
      !component.available)
     {
      error_message =
         "Unavailable confirmation component is marked accepted.";

      return(false);
     }

   if(component.hard_veto &&
      !component.contradictory)
     {
      error_message =
         "Hard-veto confirmation component is not marked contradictory.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Market Structure evidence.                              |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationStructureEvidence(
   SFTSConfirmationStructureEvidence &evidence,
   string                            &error_message)
  {
   error_message =
      "";

   if(!evidence.valid)
     {
      error_message =
         "Confirmation structure evidence is not marked valid.";

      return(false);
     }

   if(StringLen(
         evidence.symbol) == 0)
     {
      error_message =
         "Confirmation structure symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         evidence.timeframe))
     {
      error_message =
         "Confirmation structure timeframe is invalid.";

      return(false);
     }

   if(evidence.evidence_time <= 0)
     {
      error_message =
         "Confirmation structure evidence time is invalid.";

      return(false);
     }

   if(evidence.evidence_age_bars < 0)
     {
      error_message =
         "Confirmation structure evidence age is negative.";

      return(false);
     }

   if(evidence.source_contract ==
         "COMMITTED_STRUCTURE_EVENT")
     {
      if(evidence.structure_event_id == 0 ||
         evidence.analysis_cycle_id == 0 ||
         evidence.snapshot_generation == 0 ||
         evidence.commit_state !=
            FTS_STRUCTURE_EVENT_STATE_PUBLISHED ||
         evidence.ownership == FTS_PIVOT_OWNER_NONE ||
         evidence.source_bar_time <= 0 ||
         evidence.confirmation_bar_time <= 0 ||
         evidence.commit_time <= 0 ||
         StringLen(
            evidence.structure_event_fingerprint) == 0)
        {
         error_message =
            "Committed Confirmation structure provenance is invalid.";

         return(false);
        }

      if(evidence.evidence_time !=
         evidence.confirmation_bar_time)
        {
         error_message =
            "Committed structure evidence time does not equal its confirmation bar time.";

         return(false);
        }
     }

   const int direction_flags =
      (evidence.bullish ? 1 : 0)+
      (evidence.bearish ? 1 : 0)+
      (evidence.range_bound ? 1 : 0);

   if(direction_flags != 1)
     {
      error_message =
         "Confirmation structure evidence requires exactly one directional classification.";

      return(false);
     }

   if(evidence.structure_confirmed)
     {
      if(evidence.latest_break_type !=
            FTS_BREAK_BOS &&
         evidence.latest_break_type !=
            FTS_BREAK_CHOCH)
        {
         error_message =
            "Confirmed structure evidence requires BOS or CHoCH.";

         return(false);
        }

      if(evidence.latest_break_direction !=
            FTS_BREAK_DIRECTION_BULLISH &&
         evidence.latest_break_direction !=
            FTS_BREAK_DIRECTION_BEARISH)
        {
         error_message =
            "Confirmed structure evidence has an invalid break direction.";

         return(false);
        }

      if(evidence.break_time <= 0)
        {
         error_message =
            "Confirmed structure evidence has no break time.";

         return(false);
        }

      if(!MathIsValidNumber(
            evidence.broken_level) ||
         evidence.broken_level <= 0.0 ||
         !MathIsValidNumber(
            evidence.confirmation_price) ||
         evidence.confirmation_price <= 0.0)
        {
         error_message =
            "Confirmed structure evidence contains invalid prices.";

         return(false);
        }
     }

   if(evidence.hard_veto &&
      StringLen(
         evidence.veto_reason) == 0)
     {
      error_message =
         "Structural veto requires a reason.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate liquidity evidence.                                     |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationLiquidityEvidence(
   SFTSConfirmationLiquidityEvidence &evidence,
   string                            &error_message)
  {
   error_message =
      "";

   if(!evidence.valid)
     {
      error_message =
         "Confirmation liquidity evidence is not marked valid.";

      return(false);
     }

   if(StringLen(
         evidence.symbol) == 0)
     {
      error_message =
         "Confirmation liquidity symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         evidence.timeframe))
     {
      error_message =
         "Confirmation liquidity timeframe is invalid.";

      return(false);
     }

   if(evidence.liquidity_event_id == 0 ||
      evidence.liquidity_pool_id == 0)
     {
      error_message =
         "Confirmation liquidity identifiers are invalid.";

      return(false);
     }

   if(evidence.source_contract ==
         "COMMITTED_LIQUIDITY_EVENT")
     {
      if(evidence.analysis_cycle_id == 0 ||
         evidence.snapshot_generation == 0 ||
         evidence.commit_state !=
            FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED ||
         evidence.source_bar_time <= 0 ||
         evidence.confirmation_bar_time <= 0 ||
         evidence.commit_time <= 0 ||
         StringLen(
            evidence.liquidity_event_fingerprint) == 0)
        {
         error_message =
            "Committed Confirmation liquidity provenance is invalid.";

         return(false);
        }

      if(evidence.evidence_time !=
         evidence.confirmation_bar_time)
        {
         error_message =
            "Committed liquidity evidence time does not equal its confirmation bar time.";

         return(false);
        }
     }

   if(evidence.event_type !=
         FTS_LIQUIDITY_EVENT_SWEEP &&
      evidence.event_type !=
         FTS_LIQUIDITY_EVENT_GRAB &&
      evidence.event_type !=
         FTS_LIQUIDITY_EVENT_BREAKOUT)
     {
      error_message =
         "Confirmation liquidity event type is unsupported.";

      return(false);
     }

   if(evidence.swept_side !=
         FTS_LIQUIDITY_BUY_SIDE &&
      evidence.swept_side !=
         FTS_LIQUIDITY_SELL_SIDE)
     {
      error_message =
         "Confirmation liquidity side is invalid.";

      return(false);
     }

   if(evidence.evidence_time <= 0)
     {
      error_message =
         "Confirmation liquidity evidence time is invalid.";

      return(false);
     }

   if(evidence.evidence_age_bars < 0)
     {
      error_message =
         "Confirmation liquidity evidence age is negative.";

      return(false);
     }

   if(!MathIsValidNumber(
         evidence.pool_level) ||
      !MathIsValidNumber(
         evidence.penetration_price) ||
      !MathIsValidNumber(
         evidence.rejection_close) ||
      !MathIsValidNumber(
         evidence.penetration_distance))
     {
      error_message =
         "Confirmation liquidity evidence contains a non-finite price.";

      return(false);
     }

   if(evidence.pool_level <= 0.0 ||
      evidence.penetration_price <= 0.0 ||
      evidence.rejection_close <= 0.0 ||
      evidence.penetration_distance <= 0.0)
     {
      error_message =
         "Confirmation liquidity prices and penetration must be positive.";

      return(false);
     }

   if(evidence.bullish &&
      evidence.bearish)
     {
      error_message =
         "Confirmation liquidity evidence cannot be both bullish and bearish.";

      return(false);
     }

   if(!evidence.bullish &&
      !evidence.bearish &&
      !evidence.contradictory)
     {
      error_message =
         "Confirmation liquidity evidence has no direction.";

      return(false);
     }

   if(evidence.rejection_event &&
      evidence.continuation_event)
     {
      error_message =
         "Liquidity evidence cannot be both rejection and continuation.";

      return(false);
     }

   if(evidence.event_type ==
         FTS_LIQUIDITY_EVENT_BREAKOUT &&
      !evidence.continuation_event)
     {
      error_message =
         "Liquidity breakout must be classified as continuation evidence.";

      return(false);
     }

   if((evidence.event_type ==
          FTS_LIQUIDITY_EVENT_SWEEP ||
       evidence.event_type ==
          FTS_LIQUIDITY_EVENT_GRAB) &&
      !evidence.rejection_event)
     {
      error_message =
         "Liquidity sweep or grab must be classified as rejection evidence.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Order Block evidence.                                   |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationOrderBlockEvidence(
   SFTSConfirmationOrderBlockEvidence &evidence,
   string                             &error_message)
  {
   error_message =
      "";

   if(!evidence.valid)
     {
      error_message =
         "Confirmation Order Block evidence is not marked valid.";

      return(false);
     }

   if(StringLen(
         evidence.symbol) == 0)
     {
      error_message =
         "Confirmation Order Block symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         evidence.timeframe))
     {
      error_message =
         "Confirmation Order Block timeframe is invalid.";

      return(false);
     }

   if(evidence.order_block_id == 0)
     {
      error_message =
         "Confirmation Order Block identifier is invalid.";

      return(false);
     }

   if(evidence.direction !=
         FTS_ORDER_BLOCK_BULLISH &&
      evidence.direction !=
         FTS_ORDER_BLOCK_BEARISH)
     {
      error_message =
         "Confirmation Order Block direction is invalid.";

      return(false);
     }

   if(evidence.evidence_time <= 0 ||
      evidence.confirmation_time <= 0)
     {
      error_message =
         "Confirmation Order Block timestamps are invalid.";

      return(false);
     }

   if(evidence.evidence_age_bars < 0)
     {
      error_message =
         "Confirmation Order Block evidence age is negative.";

      return(false);
     }

   if(!MathIsValidNumber(
         evidence.zone_low) ||
      !MathIsValidNumber(
         evidence.zone_high) ||
      !MathIsValidNumber(
         evidence.midpoint) ||
      !MathIsValidNumber(
         evidence.score) ||
      !MathIsValidNumber(
         evidence.mitigation_percent) ||
      !MathIsValidNumber(
         evidence.distance_from_market))
     {
      error_message =
         "Confirmation Order Block evidence contains a non-finite value.";

      return(false);
     }

   if(evidence.zone_low <= 0.0 ||
      evidence.zone_high <= 0.0 ||
      evidence.midpoint <= 0.0 ||
      evidence.zone_low >=
         evidence.zone_high)
     {
      error_message =
         "Confirmation Order Block zone geometry is invalid.";

      return(false);
     }

   if(evidence.midpoint <
         evidence.zone_low ||
      evidence.midpoint >
         evidence.zone_high)
     {
      error_message =
         "Confirmation Order Block midpoint lies outside its zone.";

      return(false);
     }

   if(evidence.score <
         FTS_ORDER_BLOCK_SCORE_MIN ||
      evidence.score >
         FTS_ORDER_BLOCK_SCORE_MAX)
     {
      error_message =
         "Confirmation Order Block score is invalid.";

      return(false);
     }

   if(evidence.mitigation_percent < 0.0 ||
      evidence.mitigation_percent > 100.0)
     {
      error_message =
         "Confirmation Order Block mitigation percentage is invalid.";

      return(false);
     }

   if(evidence.distance_from_market < 0.0)
     {
      error_message =
         "Confirmation Order Block distance cannot be negative.";

      return(false);
     }

   if(evidence.bullish ==
      evidence.bearish)
     {
      error_message =
         "Confirmation Order Block requires exactly one direction.";

      return(false);
     }

   if(evidence.targetable &&
      evidence.terminal)
     {
      error_message =
         "Terminal Order Block evidence cannot be targetable.";

      return(false);
     }

   if(evidence.accepted &&
      !evidence.targetable)
     {
      error_message =
         "Accepted Order Block evidence is not targetable.";

      return(false);
     }


   // Committed evidence must carry complete authoritative provenance.
   // Raw analytical evidence is still permitted, but it must remain
   // fully uncommitted and may not carry partial commit identity.
   const bool has_any_commit_provenance =
      evidence.order_block_event_id > 0 ||
      evidence.analysis_cycle_id > 0 ||
      evidence.snapshot_generation > 0 ||
      StringLen(
         evidence.order_block_event_fingerprint) > 0;

   if(evidence.committed)
     {
      if(evidence.order_block_event_id == 0 ||
         evidence.analysis_cycle_id == 0 ||
         evidence.snapshot_generation == 0 ||
         StringLen(
            evidence.order_block_event_fingerprint) == 0)
        {
         error_message =
            "Committed Confirmation Order Block evidence lacks complete provenance.";

         return(false);
        }
     }
   else if(has_any_commit_provenance)
     {
      error_message =
         "Uncommitted Confirmation Order Block evidence contains partial commit provenance.";

      return(false);
     }

   if(evidence.consumed &&
      !evidence.committed)
     {
      error_message =
         "Consumed Confirmation Order Block evidence is not committed.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one timeframe evidence record.                          |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationTimeframeEvidence(
   SFTSConfirmationTimeframeEvidence &evidence,
   string                            &error_message)
  {
   error_message =
      "";

   if(!evidence.valid)
     {
      error_message =
         "Confirmation timeframe evidence is not marked valid.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         FTSResolveTimeframe(
            evidence.timeframe)))
     {
      error_message =
         "Confirmation timeframe evidence has an invalid timeframe.";

      return(false);
     }

   if(!MathIsValidNumber(
         evidence.weight) ||
      evidence.weight < 0.0 ||
      evidence.weight > 1.0)
     {
      error_message =
         "Confirmation timeframe evidence weight is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         evidence.directional_score) ||
      evidence.directional_score < 0.0 ||
      evidence.directional_score > 1.0)
     {
      error_message =
         "Confirmation timeframe directional score is invalid.";

      return(false);
     }

   if(evidence.evidence_age_bars < 0)
     {
      error_message =
         "Confirmation timeframe evidence age is negative.";

      return(false);
     }

   if(evidence.available &&
      evidence.evidence_time <= 0)
     {
      error_message =
         "Available timeframe evidence has no evidence time.";

      return(false);
     }

   if(evidence.aligned &&
      evidence.contradictory)
     {
      error_message =
         "Timeframe evidence cannot be aligned and contradictory.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate aggregate timeframe alignment.                          |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationTimeframeAlignment(
   SFTSConfirmationTimeframeAlignment &alignment,
   string                             &error_message)
  {
   error_message =
      "";

   if(!alignment.valid)
     {
      error_message =
         "Confirmation timeframe alignment is not marked valid.";

      return(false);
     }

   if(alignment.configured_count < 0 ||
      alignment.configured_count >
         FTS_MAX_CONFIRMATION_TIMEFRAMES ||
      alignment.available_count < 0 ||
      alignment.bullish_count < 0 ||
      alignment.bearish_count < 0 ||
      alignment.neutral_count < 0 ||
      alignment.contradiction_count < 0)
     {
      error_message =
         "Confirmation timeframe alignment contains an invalid counter.";

      return(false);
     }

   if(alignment.configured_count !=
      ArraySize(
         alignment.evidence))
     {
      error_message =
         "Confirmation timeframe alignment count does not match its array.";

      return(false);
     }

   if(alignment.available_count >
      alignment.configured_count)
     {
      error_message =
         "Available timeframe count exceeds configured timeframes.";

      return(false);
     }

   if(alignment.bullish_count+
      alignment.bearish_count+
      alignment.neutral_count >
      alignment.available_count)
     {
      error_message =
         "Timeframe directional counts exceed available evidence.";

      return(false);
     }

   if(alignment.contradiction_count >
      alignment.available_count)
     {
      error_message =
         "Timeframe contradiction count exceeds available evidence.";

      return(false);
     }

   if(!MathIsValidNumber(
         alignment.bullish_weight) ||
      !MathIsValidNumber(
         alignment.bearish_weight) ||
      !MathIsValidNumber(
         alignment.neutral_weight) ||
      !MathIsValidNumber(
         alignment.total_available_weight) ||
      !MathIsValidNumber(
         alignment.alignment_score))
     {
      error_message =
         "Timeframe alignment contains a non-finite value.";

      return(false);
     }

   if(alignment.bullish_weight < 0.0 ||
      alignment.bearish_weight < 0.0 ||
      alignment.neutral_weight < 0.0 ||
      alignment.total_available_weight < 0.0 ||
      alignment.total_available_weight > 1.000001 ||
      alignment.alignment_score < 0.0 ||
      alignment.alignment_score > 1.0)
     {
      error_message =
         "Timeframe alignment weight or score is invalid.";

      return(false);
     }

   for(int i = 0;
       i < alignment.configured_count;
       i++)
     {
      string evidence_error =
         "";

      if(!FTSValidateConfirmationTimeframeEvidence(
            alignment.evidence[i],
            evidence_error))
        {
         error_message =
            StringFormat(
               "Timeframe evidence %d is invalid: %s",
               i,
               evidence_error);

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete score breakdown.                               |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationScoreBreakdown(
   SFTSConfirmationScoreBreakdown &breakdown,
   string                         &error_message)
  {
   error_message =
      "";

   if(!breakdown.valid)
     {
      error_message =
         "Confirmation score breakdown is not marked valid.";

      return(false);
     }

   string component_error =
      "";

   if(!FTSValidateConfirmationComponentScore(
         breakdown.structure,
         component_error))
     {
      error_message =
         StringFormat(
            "Structure score is invalid: %s",
            component_error);

      return(false);
     }

   if(!FTSValidateConfirmationComponentScore(
         breakdown.liquidity,
         component_error))
     {
      error_message =
         StringFormat(
            "Liquidity score is invalid: %s",
            component_error);

      return(false);
     }

   if(!FTSValidateConfirmationComponentScore(
         breakdown.order_block,
         component_error))
     {
      error_message =
         StringFormat(
            "Order Block score is invalid: %s",
            component_error);

      return(false);
     }

   if(!FTSValidateConfirmationComponentScore(
         breakdown.timeframe_alignment,
         component_error))
     {
      error_message =
         StringFormat(
            "Timeframe score is invalid: %s",
            component_error);

      return(false);
     }

   if(!FTSValidateConfirmationComponentScore(
         breakdown.contradiction,
         component_error))
     {
      error_message =
         StringFormat(
            "Contradiction score is invalid: %s",
            component_error);

      return(false);
     }

   if(!MathIsValidNumber(
         breakdown.bullish_evidence_score) ||
      !MathIsValidNumber(
         breakdown.bearish_evidence_score) ||
      !MathIsValidNumber(
         breakdown.neutral_evidence_score) ||
      !MathIsValidNumber(
         breakdown.positive_score) ||
      !MathIsValidNumber(
         breakdown.total_penalty) ||
      !MathIsValidNumber(
         breakdown.raw_score) ||
      !MathIsValidNumber(
         breakdown.final_score) ||
      !MathIsValidNumber(
         breakdown.directional_advantage))
     {
      error_message =
         "Confirmation score breakdown contains a non-finite total.";

      return(false);
     }

   if(breakdown.bullish_evidence_score < 0.0 ||
      breakdown.bearish_evidence_score < 0.0 ||
      breakdown.neutral_evidence_score < 0.0 ||
      breakdown.positive_score < 0.0 ||
      breakdown.total_penalty < 0.0)
     {
      error_message =
         "Confirmation score breakdown contains a negative aggregate.";

      return(false);
     }

   if(breakdown.final_score <
         FTS_CONFIRMATION_SCORE_MIN ||
      breakdown.final_score >
         FTS_CONFIRMATION_SCORE_MAX)
     {
      error_message =
         "Confirmation final score lies outside the valid range.";

      return(false);
     }

   const double calculated_positive_score =
      breakdown.structure.weighted_score+
      breakdown.liquidity.weighted_score+
      breakdown.order_block.weighted_score+
      breakdown.timeframe_alignment.weighted_score;

   if(MathAbs(
         calculated_positive_score-
         breakdown.positive_score) >
      0.000001)
     {
      error_message =
         "Confirmation positive score is inconsistent.";

      return(false);
     }

   const double calculated_penalty =
      breakdown.structure.penalty+
      breakdown.liquidity.penalty+
      breakdown.order_block.penalty+
      breakdown.timeframe_alignment.penalty+
      breakdown.contradiction.penalty;

   if(MathAbs(
         calculated_penalty-
         breakdown.total_penalty) >
      0.000001)
     {
      error_message =
         "Confirmation total penalty is inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete confirmation result.                           |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationResult(
   SFTSConfirmationResult &result,
   string                 &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Confirmation result is not marked valid.";

      return(false);
     }

   if(result.confirmation_id == 0)
     {
      error_message =
         "Confirmation result identifier is invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Confirmation result symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Confirmation result timeframe is invalid.";

      return(false);
     }

   if(result.evaluation_time <= 0 ||
      result.evidence_time <= 0)
     {
      error_message =
         "Confirmation result timestamps are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.score) ||
      !MathIsValidNumber(
         result.threshold) ||
      !MathIsValidNumber(
         result.bullish_score) ||
      !MathIsValidNumber(
         result.bearish_score) ||
      !MathIsValidNumber(
         result.directional_advantage))
     {
      error_message =
         "Confirmation result contains a non-finite score.";

      return(false);
     }

   if(result.score <
         FTS_CONFIRMATION_SCORE_MIN ||
      result.score >
         FTS_CONFIRMATION_SCORE_MAX ||
      result.threshold <
         FTS_CONFIRMATION_SCORE_MIN ||
      result.threshold >
         FTS_CONFIRMATION_SCORE_MAX)
     {
      error_message =
         "Confirmation result score or threshold is outside the valid range.";

      return(false);
     }

   if(result.rejection_count < 0 ||
      result.hard_veto_count < 0 ||
      result.hard_veto_count >
         result.rejection_count)
     {
      error_message =
         "Confirmation result rejection counters are invalid.";

      return(false);
     }

   if(result.rejection_count !=
      ArraySize(
         result.rejections))
     {
      error_message =
         "Confirmation result rejection count does not match its array.";

      return(false);
     }

   for(int i = 0;
       i < result.rejection_count;
       i++)
     {
      string rejection_error =
         "";

      if(!FTSValidateConfirmationRejection(
            result.rejections[i],
            rejection_error))
        {
         error_message =
            StringFormat(
               "Confirmation rejection %d is invalid: %s",
               i,
               rejection_error);

         return(false);
        }
     }

   string context_error="";

   if(!result.context_evidence.Validate(context_error))
     {
      error_message=
         StringFormat(
            "Confirmation context evidence is invalid: %s",
            context_error);
      return(false);
     }

   if(!result.context_evidence.DirectionallyCompatible(
         result.direction))
     {
      error_message=
         "Confirmation direction conflicts with selected active FVG direction.";
      return(false);
     }

   string breakdown_error =
      "";

   if(!FTSValidateConfirmationScoreBreakdown(
         result.breakdown,
         breakdown_error))
     {
      error_message =
         StringFormat(
            "Confirmation score breakdown is invalid: %s",
            breakdown_error);

      return(false);
     }

   if(MathAbs(
         result.score-
         result.breakdown.final_score) >
      0.000001)
     {
      error_message =
         "Confirmation result score does not match its breakdown.";

      return(false);
     }

   if(MathAbs(
         result.bullish_score-
         result.breakdown.bullish_evidence_score) >
      0.000001 ||
      MathAbs(
         result.bearish_score-
         result.breakdown.bearish_evidence_score) >
      0.000001)
     {
      error_message =
         "Confirmation directional scores do not match the breakdown.";

      return(false);
     }

   const int result_flags =
      (result.buy_confirmed ? 1 : 0)+
      (result.sell_confirmed ? 1 : 0)+
      (result.neutral ? 1 : 0)+
      (result.rejected ? 1 : 0);

   if(result_flags != 1)
     {
      error_message =
         "Confirmation result must have exactly one final classification.";

      return(false);
     }

   if(result.buy_confirmed &&
      result.direction !=
         FTS_CONFIRMATION_BUY)
     {
      error_message =
         "BUY confirmation has a mismatched direction.";

      return(false);
     }

   if(result.sell_confirmed &&
      result.direction !=
         FTS_CONFIRMATION_SELL)
     {
      error_message =
         "SELL confirmation has a mismatched direction.";

      return(false);
     }

   if(result.neutral &&
      result.direction !=
         FTS_CONFIRMATION_NEUTRAL)
     {
      error_message =
         "Neutral confirmation has a mismatched direction.";

      return(false);
     }

   if(result.rejected &&
      result.direction !=
         FTS_CONFIRMATION_REJECTED)
     {
      error_message =
         "Rejected confirmation has a mismatched direction.";

      return(false);
     }

   if(result.threshold_passed !=
      (result.score >=
       result.threshold))
     {
      error_message =
         "Confirmation threshold status is inconsistent.";

      return(false);
     }

   if(result.structural_veto &&
      result.hard_veto_count <= 0)
     {
      error_message =
         "Structural veto exists without a hard-veto rejection.";

      return(false);
     }

   if(result.IsActionable() &&
      (!result.threshold_passed ||
       result.rejected ||
       result.structural_veto))
     {
      error_message =
         "Actionable confirmation violates a safety constraint.";

      return(false);
     }

   if(StringLen(
         result.summary) == 0)
     {
      error_message =
         "Confirmation result summary is empty.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable component-score text.                            |
//+------------------------------------------------------------------+
string FTSConfirmationComponentScoreToString(
   SFTSConfirmationComponentScore &component)
  {
   return(
      StringFormat(
         "component=%s direction=%s raw=%.4f normalized=%.4f "
         "weight=%.2f weighted=%.2f penalty=%.2f required=%s "
         "available=%s accepted=%s contradictory=%s veto=%s valid=%s "
         "explanation=%s",
         FTSConfirmationComponentToString(
            component.component),
         FTSConfirmationEvidenceDirectionToString(
            component.direction),
         component.raw_score,
         component.normalized_score,
         component.weight,
         component.weighted_score,
         component.penalty,
         component.required ?
            "true" :
            "false",
         component.available ?
            "true" :
            "false",
         component.accepted ?
            "true" :
            "false",
         component.contradictory ?
            "true" :
            "false",
         component.hard_veto ?
            "true" :
            "false",
         component.valid ?
            "true" :
            "false",
         component.explanation));
  }

//+------------------------------------------------------------------+
//| Return readable confirmation-result text.                        |
//+------------------------------------------------------------------+
string FTSConfirmationResultToString(
   SFTSConfirmationResult &result)
  {
   return(
      StringFormat(
         "id=%I64u symbol=%s timeframe=%s direction=%s confidence=%s "
         "score=%.2f threshold=%.2f bullish=%.2f bearish=%.2f "
         "advantage=%.2f rejections=%d vetoes=%d buy=%s sell=%s "
         "neutral=%s rejected=%s threshold_passed=%s actionable=%s "
         "valid=%s summary=%s",
         result.confirmation_id,
         result.symbol,
         EnumToString(
            result.timeframe),
         FTSConfirmationDirectionToString(
            result.direction),
         FTSConfirmationConfidenceToString(
            result.confidence),
         result.score,
         result.threshold,
         result.bullish_score,
         result.bearish_score,
         result.directional_advantage,
         result.rejection_count,
         result.hard_veto_count,
         result.buy_confirmed ?
            "true" :
            "false",
         result.sell_confirmed ?
            "true" :
            "false",
         result.neutral ?
            "true" :
            "false",
         result.rejected ?
            "true" :
            "false",
         result.threshold_passed ?
            "true" :
            "false",
         result.IsActionable() ?
            "true" :
            "false",
         result.valid ?
            "true" :
            "false",
         result.summary));
  }
  
  //+------------------------------------------------------------------+
//| Resolve elapsed evidence age in bars.                            |
//+------------------------------------------------------------------+
int FTSCalculateConfirmationEvidenceAgeBars(
   const datetime        evidence_time,
   const datetime        reference_time,
   const ENUM_TIMEFRAMES timeframe)
  {
   if(evidence_time <= 0 ||
      reference_time <= 0 ||
      reference_time <= evidence_time)
      return(0);

   int timeframe_seconds =
      FTSTimeframeSeconds(
         FTSResolveTimeframe(
            timeframe));

   if(timeframe_seconds <= 0)
      timeframe_seconds =
         PeriodSeconds(
            FTSResolveTimeframe(
               timeframe));

   if(timeframe_seconds <= 0)
      return(0);

   return(
      (int)(
         (reference_time-
          evidence_time)/
         timeframe_seconds));
  }

//+------------------------------------------------------------------+
//| Resolve structure trend into confirmation evidence direction.    |
//+------------------------------------------------------------------+
ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION
FTSConfirmationDirectionFromMarketTrend(
   const ENUM_FTS_MARKET_TREND trend)
  {
   if(trend ==
      FTS_TREND_BULLISH)
      return(
         FTS_CONFIRMATION_EVIDENCE_BULLISH);

   if(trend ==
      FTS_TREND_BEARISH)
      return(
         FTS_CONFIRMATION_EVIDENCE_BEARISH);

   if(trend ==
      FTS_TREND_RANGE)
      return(
         FTS_CONFIRMATION_EVIDENCE_NEUTRAL);

   return(
      FTS_CONFIRMATION_EVIDENCE_NONE);
  }

//+------------------------------------------------------------------+
//| Resolve break direction into confirmation evidence direction.    |
//+------------------------------------------------------------------+
ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION
FTSConfirmationDirectionFromBreak(
   const ENUM_FTS_BREAK_DIRECTION direction)
  {
   if(direction ==
      FTS_BREAK_DIRECTION_BULLISH)
      return(
         FTS_CONFIRMATION_EVIDENCE_BULLISH);

   if(direction ==
      FTS_BREAK_DIRECTION_BEARISH)
      return(
         FTS_CONFIRMATION_EVIDENCE_BEARISH);

   return(
      FTS_CONFIRMATION_EVIDENCE_NONE);
  }

//+------------------------------------------------------------------+
//| Resolve Order Block direction into confirmation direction.       |
//+------------------------------------------------------------------+
ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION
FTSConfirmationDirectionFromOrderBlock(
   const ENUM_FTS_ORDER_BLOCK_DIRECTION direction)
  {
   if(direction ==
      FTS_ORDER_BLOCK_BULLISH)
      return(
         FTS_CONFIRMATION_EVIDENCE_BULLISH);

   if(direction ==
      FTS_ORDER_BLOCK_BEARISH)
      return(
         FTS_CONFIRMATION_EVIDENCE_BEARISH);

   return(
      FTS_CONFIRMATION_EVIDENCE_NONE);
  }

//+------------------------------------------------------------------+
//| Convert evidence direction into final confirmation direction.    |
//+------------------------------------------------------------------+
ENUM_FTS_CONFIRMATION_DIRECTION
FTSConfirmationDirectionFromEvidence(
   const ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION direction)
  {
   if(direction ==
      FTS_CONFIRMATION_EVIDENCE_BULLISH)
      return(
         FTS_CONFIRMATION_BUY);

   if(direction ==
      FTS_CONFIRMATION_EVIDENCE_BEARISH)
      return(
         FTS_CONFIRMATION_SELL);

   if(direction ==
      FTS_CONFIRMATION_EVIDENCE_NEUTRAL)
      return(
         FTS_CONFIRMATION_NEUTRAL);

   return(
      FTS_CONFIRMATION_DIRECTION_NONE);
  }

//+------------------------------------------------------------------+
//| Determine whether evidence age exceeds configuration.            |
//+------------------------------------------------------------------+
bool FTSConfirmationEvidenceIsStale(
   const int                           evidence_age_bars,
   SFTSConfirmationEngineConfig       &configuration)
  {
   return(
      configuration.reject_stale_evidence &&
      evidence_age_bars >
         configuration.maximum_evidence_age_bars);
  }

//+------------------------------------------------------------------+
//| Market Structure to confirmation-evidence adapter.               |
//+------------------------------------------------------------------+
class CFTSConfirmationStructureAdapter
  {
private:
   string                       m_symbol;
   ENUM_TIMEFRAMES              m_timeframe;

   SFTSConfirmationEngineConfig m_config;

   bool                         m_initialized;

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
            "Confirmation Structure adapter is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0)
        {
         error_message =
            "Confirmation Structure adapter symbol is empty.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Confirmation Structure adapter timeframe is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find latest confirmed BOS or CHoCH.                             |
   //+------------------------------------------------------------------+
   int FindLatestConfirmedBreak(
      SFTSStructureBreakEvent &breaks[],
      const int                break_count)
     {
      for(int i =
            break_count-1;
          i >= 0;
          i--)
        {
         if(!breaks[i].valid ||
            !breaks[i].confirmed)
            continue;

         if(breaks[i].break_type !=
               FTS_BREAK_BOS &&
            breaks[i].break_type !=
               FTS_BREAK_CHOCH)
            continue;

         if(breaks[i].direction !=
               FTS_BREAK_DIRECTION_BULLISH &&
            breaks[i].direction !=
               FTS_BREAK_DIRECTION_BEARISH)
            continue;

         return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Determine whether break represents external structure.         |
   //+------------------------------------------------------------------+
   bool IsExternalBreak(
      SFTSStructureBreakEvent &break_event)
     {
      const ENUM_FTS_STRUCTURE_CLASSIFICATION classification =
         break_event.broken_swing.classification;

      return(
         classification ==
            FTS_STRUCTURE_HH ||
         classification ==
            FTS_STRUCTURE_LL ||
         classification ==
            FTS_STRUCTURE_EQUAL_HIGH ||
         classification ==
            FTS_STRUCTURE_EQUAL_LOW);
     }

   //+------------------------------------------------------------------+
   //| Resolve structural contradiction and veto.                     |
   //+------------------------------------------------------------------+
   void ResolveContradiction(
      const ENUM_FTS_MARKET_TREND       trend,
      const ENUM_FTS_BREAK_TYPE         break_type,
      const ENUM_FTS_BREAK_DIRECTION    break_direction,
      bool                             &contradictory,
      bool                             &hard_veto,
      string                           &veto_reason)
     {
      contradictory =
         false;

      hard_veto =
         false;

      veto_reason =
         "";

      if(trend ==
            FTS_TREND_UNKNOWN ||
         trend ==
            FTS_TREND_RANGE)
         return;

      const bool bullish_trend =
         trend ==
         FTS_TREND_BULLISH;

      const bool bullish_break =
         break_direction ==
         FTS_BREAK_DIRECTION_BULLISH;

      if(bullish_trend ==
         bullish_break)
         return;

      contradictory =
         true;

      if(break_type ==
         FTS_BREAK_CHOCH)
        {
         // A CHoCH opposing the previous trend may legitimately represent
         // a reversal. It is contradictory but not automatically a veto.
         return;
        }

      if(m_config.structure_has_veto_authority)
        {
         hard_veto =
            true;

         veto_reason =
            "Confirmed BOS direction contradicts the active Market Structure trend.";
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSConfirmationStructureAdapter()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize Structure adapter.                                   |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      const ENUM_TIMEFRAMES           timeframe,
      SFTSConfirmationEngineConfig   &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Confirmation Structure adapter is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Confirmation Structure adapter symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Confirmation Structure adapter timeframe is invalid.";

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

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Build evidence from immutable committed Structure provenance.   |
   //+------------------------------------------------------------------+
   bool BuildEvidence(
      SFTSCommittedStructureEvent          &committed_event,
      const ENUM_FTS_MARKET_TREND           current_trend,
      const datetime                        reference_time,
      SFTSConfirmationStructureEvidence    &evidence,
      string                               &error_message)
     {
      evidence.Reset();
      error_message="";

      if(!ValidateState(error_message))
        {
         evidence.error_message=error_message;
         return(false);
        }

      if(reference_time<=0)
        {
         error_message=
            "Confirmation Structure reference time is invalid.";
         evidence.error_message=error_message;
         return(false);
        }

      string committed_error="";
      if(!committed_event.Validate(committed_error))
        {
         error_message=
            "Committed Market Structure event is invalid: "+
            committed_error;
         evidence.error_message=error_message;
         return(false);
        }

      if(committed_event.state!=
         FTS_STRUCTURE_EVENT_STATE_PUBLISHED)
        {
         error_message=
            "Committed Market Structure event is not published.";
         evidence.error_message=error_message;
         return(false);
        }

      if(committed_event.symbol!=m_symbol ||
         committed_event.timeframe!=m_timeframe)
        {
         error_message=
            "Committed Market Structure event symbol or timeframe does not match Confirmation.";
         evidence.error_message=error_message;
         return(false);
        }

      if(committed_event.confirmation_bar_time>
         reference_time)
        {
         error_message=
            "Committed Market Structure confirmation time is later than the Confirmation reference time.";
         evidence.error_message=error_message;
         return(false);
        }

      SFTSStructureBreakEvent latest_break=
         committed_event.break_event;

      string break_error="";
      if(!FTSValidateStructureBreakEvent(
            latest_break,
            break_error))
        {
         error_message=
            "Embedded committed Market Structure break is invalid: "+
            break_error;
         evidence.error_message=error_message;
         return(false);
        }

      bool contradictory=false;
      bool hard_veto=false;
      string veto_reason="";

      ResolveContradiction(
         current_trend,
         committed_event.break_type,
         committed_event.direction,
         contradictory,
         hard_veto,
         veto_reason);

      evidence.symbol=
         committed_event.symbol;
      evidence.timeframe=
         committed_event.timeframe;
      evidence.trend=
         current_trend;
      evidence.latest_break_type=
         committed_event.break_type;
      evidence.latest_break_direction=
         committed_event.direction;
      evidence.broken_swing_type=
         latest_break.broken_swing.type;
      evidence.broken_swing_classification=
         latest_break.broken_swing.classification;
      evidence.ownership=
         committed_event.ownership;
      evidence.commit_state=
         committed_event.state;
      evidence.structure_event_id=
         committed_event.event_id;
      evidence.analysis_cycle_id=
         committed_event.analysis_cycle_id;
      evidence.snapshot_generation=
         committed_event.snapshot_generation;
      evidence.source_bar_time=
         committed_event.source_bar_time;
      evidence.confirmation_bar_time=
         committed_event.confirmation_bar_time;
      evidence.commit_time=
         committed_event.commit_time;
      evidence.historical_reconstruction=
         committed_event.historical_reconstruction;
      evidence.structure_event_fingerprint=
         committed_event.fingerprint;
      evidence.source_contract=
         "COMMITTED_STRUCTURE_EVENT";

      // Freshness is based on the immutable closed-bar confirmation
      // boundary, not on the historical source swing or break timestamp.
      evidence.evidence_time=
         committed_event.confirmation_bar_time;
      evidence.break_time=
         latest_break.break_time;
      evidence.broken_level=
         committed_event.broken_level;
      evidence.confirmation_price=
         committed_event.confirmation_price;
      evidence.penetration_distance=
         latest_break.penetration_distance;

      evidence.evidence_age_bars=
         FTSCalculateConfirmationEvidenceAgeBars(
            evidence.evidence_time,
            reference_time,
            m_timeframe);

      evidence.bullish=
         committed_event.direction==
         FTS_BREAK_DIRECTION_BULLISH;
      evidence.bearish=
         committed_event.direction==
         FTS_BREAK_DIRECTION_BEARISH;
      evidence.range_bound=false;
      evidence.close_confirmed=
         latest_break.close_confirmed;
      evidence.external_structure=
         committed_event.ownership==
         FTS_PIVOT_OWNER_SWING;
      evidence.structure_confirmed=
         latest_break.confirmed;
      evidence.hard_veto=
         hard_veto;
      evidence.veto_reason=
         veto_reason;
      evidence.valid=true;

      if(contradictory &&
         !hard_veto)
        {
         evidence.error_message=
            "Latest committed structural break contradicts the current trend without triggering a hard veto.";
        }

      if(FTSConfirmationEvidenceIsStale(
            evidence.evidence_age_bars,
            m_config))
        {
         // A policy rejection is only safe after the complete evidence contract
         // has passed validation. Invalid provenance remains an operational fault.
         if(!FTSValidateConfirmationStructureEvidence(evidence,error_message))
           {
            evidence.valid=false;
            evidence.error_message=error_message;
            return(false);
           }
         evidence.collection_rejection=FTS_CONFIRMATION_REJECTION_STALE_EVIDENCE;
         error_message=
            StringFormat(
               "Structure evidence is stale. source_contract=%s event_id=%I64u cycle=%I64u generation=%I64u confirmation_bar_time=%s reference_time=%s Age=%d maximum=%d.",
               evidence.source_contract,
               evidence.structure_event_id,
               evidence.analysis_cycle_id,
               evidence.snapshot_generation,
               TimeToString(
                  evidence.confirmation_bar_time,
                  TIME_DATE|TIME_MINUTES),
               TimeToString(
                  reference_time,
                  TIME_DATE|TIME_MINUTES),
               evidence.evidence_age_bars,
               m_config.maximum_evidence_age_bars);

         evidence.valid=false;
         evidence.error_message=error_message;
         return(false);
        }

      if(!FTSValidateConfirmationStructureEvidence(
            evidence,
            error_message))
        {
         evidence.valid=false;
         evidence.error_message=error_message;
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build evidence from structure-break history and current trend.  |
   //+------------------------------------------------------------------+
   bool BuildEvidence(
      SFTSStructureBreakEvent               &breaks[],
      const int                              break_count,
      const ENUM_FTS_MARKET_TREND            current_trend,
      const datetime                         reference_time,
      SFTSConfirmationStructureEvidence     &evidence,
      string                                &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         evidence.error_message =
            error_message;

         return(false);
        }

      if(break_count < 0 ||
         break_count >
            ArraySize(
               breaks))
        {
         error_message =
            "Confirmation Structure adapter received an invalid break count.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(reference_time <= 0)
        {
         error_message =
            "Confirmation Structure reference time is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(break_count <= 0)
        {
         if(m_config.require_structure)
           {
            error_message =
               "No Market Structure break is available.";

            evidence.error_message =
               error_message;

            return(false);
           }

         evidence.symbol =
            m_symbol;

         evidence.timeframe =
            m_timeframe;

         evidence.trend =
            current_trend;

         evidence.evidence_time =
            reference_time;

         evidence.range_bound =
            current_trend ==
            FTS_TREND_RANGE;

         evidence.bullish =
            current_trend ==
            FTS_TREND_BULLISH;

         evidence.bearish =
            current_trend ==
            FTS_TREND_BEARISH;

         if(!evidence.bullish &&
            !evidence.bearish &&
            !evidence.range_bound)
            evidence.range_bound =
               true;

         evidence.structure_confirmed =
            false;

         evidence.valid =
            true;

         return(true);
        }

      datetime previous_time =
         0;

      for(int i = 0;
          i < break_count;
          i++)
        {
         string break_error =
            "";

         if(!FTSValidateStructureBreakEvent(
               breaks[i],
               break_error))
           {
            error_message =
               StringFormat(
                  "Structure break %d is invalid: %s",
                  i,
                  break_error);

            evidence.error_message =
               error_message;

            return(false);
           }

         if(breaks[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Structure break %d has a mismatched symbol.",
                  i);

            evidence.error_message =
               error_message;

            return(false);
           }

         if(breaks[i].timeframe !=
            m_timeframe)
           {
            error_message =
               StringFormat(
                  "Structure break %d has a mismatched timeframe.",
                  i);

            evidence.error_message =
               error_message;

            return(false);
           }

         if(i > 0 &&
            breaks[i].break_time <
               previous_time)
           {
            error_message =
               "Structure-break history is not chronological.";

            evidence.error_message =
               error_message;

            return(false);
           }

         previous_time =
            breaks[i].break_time;
        }

      const int latest_index =
         FindLatestConfirmedBreak(
            breaks,
            break_count);

      if(latest_index < 0)
        {
         error_message =
            "No confirmed BOS or CHoCH exists in Market Structure history.";

         evidence.error_message =
            error_message;

         return(false);
        }

      SFTSStructureBreakEvent latest_break =
         breaks[latest_index];

      bool contradictory =
         false;

      bool hard_veto =
         false;

      string veto_reason =
         "";

      ResolveContradiction(
         current_trend,
         latest_break.break_type,
         latest_break.direction,
         contradictory,
         hard_veto,
         veto_reason);

      evidence.symbol =
         latest_break.symbol;

      evidence.timeframe =
         latest_break.timeframe;

      evidence.trend =
         current_trend;

      evidence.latest_break_type =
         latest_break.break_type;

      evidence.latest_break_direction =
         latest_break.direction;

      evidence.broken_swing_type =
         latest_break.broken_swing.type;

      evidence.broken_swing_classification =
         latest_break.broken_swing.classification;

      evidence.evidence_time =
         latest_break.break_time;

      evidence.break_time =
         latest_break.break_time;

      evidence.broken_level =
         latest_break.broken_level;

      evidence.confirmation_price =
         latest_break.confirmation_price;

      evidence.penetration_distance =
         latest_break.penetration_distance;

      evidence.evidence_age_bars =
         FTSCalculateConfirmationEvidenceAgeBars(
            evidence.evidence_time,
            reference_time,
            m_timeframe);

      evidence.bullish =
         latest_break.direction ==
         FTS_BREAK_DIRECTION_BULLISH;

      evidence.bearish =
         latest_break.direction ==
         FTS_BREAK_DIRECTION_BEARISH;

      evidence.range_bound =
         false;

      evidence.close_confirmed =
         latest_break.close_confirmed;

      evidence.external_structure =
         IsExternalBreak(
            latest_break);

      evidence.structure_confirmed =
         latest_break.confirmed;

      evidence.hard_veto =
         hard_veto;

      evidence.veto_reason =
         veto_reason;

      evidence.valid =
         true;

      if(contradictory &&
         !hard_veto)
        {
         evidence.error_message =
            "Latest structural break contradicts the current trend without triggering a hard veto.";
        }

      if(FTSConfirmationEvidenceIsStale(
            evidence.evidence_age_bars,
            m_config))
        {
         error_message =
            StringFormat(
               "Structure evidence is stale. Age=%d maximum=%d.",
               evidence.evidence_age_bars,
               m_config.maximum_evidence_age_bars);

         evidence.valid =
            false;

         evidence.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateConfirmationStructureEvidence(
            evidence,
            error_message))
        {
         evidence.valid =
            false;

         evidence.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build evidence from Market Structure break-history wrapper.     |
   //+------------------------------------------------------------------+
   bool BuildEvidence(
      SFTSMarketStructureBreakHistory      &break_history,
      const ENUM_FTS_MARKET_TREND           current_trend,
      const datetime                        reference_time,
      SFTSConfirmationStructureEvidence    &evidence,
      string                               &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!break_history.valid)
        {
         error_message =
            "Market Structure break history is invalid.";

         evidence.error_message =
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

         evidence.error_message =
            error_message;

         return(false);
        }

      return(
         BuildEvidence(
            break_history.breaks,
            break_history.copied_count,
            current_trend,
            reference_time,
            evidence,
            error_message));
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
//| Liquidity Engine to confirmation-evidence adapter.               |
//+------------------------------------------------------------------+
class CFTSConfirmationLiquidityAdapter
  {
private:
   string                       m_symbol;
   ENUM_TIMEFRAMES              m_timeframe;

   SFTSConfirmationEngineConfig m_config;

   bool                         m_initialized;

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
            "Confirmation Liquidity adapter is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0 ||
         !FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Confirmation Liquidity adapter state is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find latest supported confirmed liquidity event.               |
   //+------------------------------------------------------------------+
   int FindLatestConfirmedEvent(
      SFTSLiquiditySweep &events[],
      const int           event_count)
     {
      for(int i =
            event_count-1;
          i >= 0;
          i--)
        {
         if(!events[i].valid ||
            !events[i].confirmed)
            continue;

         if(events[i].event_type !=
               FTS_LIQUIDITY_EVENT_SWEEP &&
            events[i].event_type !=
               FTS_LIQUIDITY_EVENT_GRAB &&
            events[i].event_type !=
               FTS_LIQUIDITY_EVENT_BREAKOUT)
            continue;

         return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Resolve liquidity direction.                                    |
   //+------------------------------------------------------------------+
   ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION ResolveDirection(
      SFTSLiquiditySweep &event)
     {
      if(event.event_type ==
            FTS_LIQUIDITY_EVENT_SWEEP ||
         event.event_type ==
            FTS_LIQUIDITY_EVENT_GRAB)
        {
         if(event.swept_side ==
            FTS_LIQUIDITY_SELL_SIDE)
            return(
               FTS_CONFIRMATION_EVIDENCE_BULLISH);

         if(event.swept_side ==
            FTS_LIQUIDITY_BUY_SIDE)
            return(
               FTS_CONFIRMATION_EVIDENCE_BEARISH);
        }

      if(event.event_type ==
         FTS_LIQUIDITY_EVENT_BREAKOUT)
        {
         if(event.swept_side ==
               FTS_LIQUIDITY_BUY_SIDE &&
            event.related_break_direction ==
               FTS_BREAK_DIRECTION_BULLISH)
            return(
               FTS_CONFIRMATION_EVIDENCE_BULLISH);

         if(event.swept_side ==
               FTS_LIQUIDITY_SELL_SIDE &&
            event.related_break_direction ==
               FTS_BREAK_DIRECTION_BEARISH)
            return(
               FTS_CONFIRMATION_EVIDENCE_BEARISH);

         return(
            FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY);
        }

      return(
         FTS_CONFIRMATION_EVIDENCE_NONE);
     }

   //+------------------------------------------------------------------+
   //| Resolve direction from immutable committed Liquidity event.     |
   //+------------------------------------------------------------------+
   ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION ResolveCommittedDirection(
      SFTSCommittedLiquidityEvent &event)
     {
      if(event.event_type==
            FTS_LIQUIDITY_EVENT_SWEEP ||
         event.event_type==
            FTS_LIQUIDITY_EVENT_GRAB)
        {
         if(event.side==
            FTS_LIQUIDITY_SELL_SIDE)
            return(FTS_CONFIRMATION_EVIDENCE_BULLISH);

         if(event.side==
            FTS_LIQUIDITY_BUY_SIDE)
            return(FTS_CONFIRMATION_EVIDENCE_BEARISH);
        }

      if(event.event_type==
         FTS_LIQUIDITY_EVENT_BREAKOUT)
        {
         if(event.side==
            FTS_LIQUIDITY_BUY_SIDE)
            return(FTS_CONFIRMATION_EVIDENCE_BULLISH);

         if(event.side==
            FTS_LIQUIDITY_SELL_SIDE)
            return(FTS_CONFIRMATION_EVIDENCE_BEARISH);
        }

      return(FTS_CONFIRMATION_EVIDENCE_NONE);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSConfirmationLiquidityAdapter()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize Liquidity adapter.                                   |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      const ENUM_TIMEFRAMES           timeframe,
      SFTSConfirmationEngineConfig   &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Confirmation Liquidity adapter is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Confirmation Liquidity adapter symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Confirmation Liquidity adapter timeframe is invalid.";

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

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Build evidence from immutable committed Liquidity provenance.   |
   //+------------------------------------------------------------------+
   bool BuildEvidence(
      SFTSCommittedLiquidityEvent          &committed_event,
      const datetime                        reference_time,
      SFTSConfirmationLiquidityEvidence    &evidence,
      string                               &error_message)
     {
      evidence.Reset();
      error_message="";

      if(!ValidateState(error_message))
        {
         evidence.error_message=error_message;
         return(false);
        }

      if(reference_time<=0)
        {
         error_message=
            "Confirmation Liquidity reference time is invalid.";
         evidence.error_message=error_message;
         return(false);
        }

      string committed_error="";
      if(!committed_event.Validate(committed_error))
        {
         error_message=
            "Committed Liquidity event is invalid: "+
            committed_error;
         evidence.error_message=error_message;
         return(false);
        }

      if(committed_event.commit_state!=
         FTS_LIQUIDITY_COMMIT_STATE_PUBLISHED)
        {
         error_message=
            "Committed Liquidity event is not published.";
         evidence.error_message=error_message;
         return(false);
        }

      if(committed_event.symbol!=m_symbol ||
         committed_event.timeframe!=m_timeframe)
        {
         error_message=
            "Committed Liquidity event symbol or timeframe does not match Confirmation.";
         evidence.error_message=error_message;
         return(false);
        }

      if(committed_event.event_type!=
            FTS_LIQUIDITY_EVENT_SWEEP &&
         committed_event.event_type!=
            FTS_LIQUIDITY_EVENT_GRAB &&
         committed_event.event_type!=
            FTS_LIQUIDITY_EVENT_BREAKOUT)
        {
         error_message=
            "Committed Liquidity event type is unsupported by Confirmation.";
         evidence.error_message=error_message;
         return(false);
        }

      if(committed_event.invalidation)
        {
         error_message=
            "Invalidation Liquidity events cannot be used as positive Confirmation evidence.";
         evidence.error_message=error_message;
         return(false);
        }

      if(committed_event.confirmation_bar_time>
         reference_time)
        {
         error_message=
            "Committed Liquidity confirmation time is later than the Confirmation reference time.";
         evidence.error_message=error_message;
         return(false);
        }

      const ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION direction=
         ResolveCommittedDirection(committed_event);

      if(direction==FTS_CONFIRMATION_EVIDENCE_NONE)
        {
         error_message=
            "Committed Liquidity event has no resolvable Confirmation direction.";
         evidence.error_message=error_message;
         return(false);
        }

      evidence.symbol=
         committed_event.symbol;
      evidence.timeframe=
         committed_event.timeframe;
      evidence.liquidity_event_id=
         committed_event.liquidity_event_id;
      evidence.liquidity_pool_id=
         committed_event.liquidity_pool_id;
      evidence.analysis_cycle_id=
         committed_event.analysis_cycle_id;
      evidence.snapshot_generation=
         committed_event.snapshot_generation;
      evidence.commit_state=
         committed_event.commit_state;
      evidence.source_bar_time=
         committed_event.origin_bar_time;
      evidence.confirmation_bar_time=
         committed_event.confirmation_bar_time;
      evidence.commit_time=
         committed_event.commit_time;
      evidence.historical_reconstruction=
         committed_event.historical_reconstruction;
      evidence.liquidity_event_fingerprint=
         committed_event.fingerprint;
      evidence.source_contract=
         "COMMITTED_LIQUIDITY_EVENT";

      evidence.swept_side=
         committed_event.side;
      evidence.event_type=
         committed_event.event_type;

      // The immutable committed contract does not carry the legacy
      // structure-break payload. Direction is derived deterministically
      // from event type and liquidity side.
      evidence.related_break_direction=
         direction==FTS_CONFIRMATION_EVIDENCE_BULLISH ?
         FTS_BREAK_DIRECTION_BULLISH :
         direction==FTS_CONFIRMATION_EVIDENCE_BEARISH ?
         FTS_BREAK_DIRECTION_BEARISH :
         FTS_BREAK_DIRECTION_NONE;

      evidence.related_break_type=
         committed_event.event_type==
            FTS_LIQUIDITY_EVENT_BREAKOUT ?
         FTS_BREAK_BOS :
         FTS_BREAK_NONE;

      evidence.evidence_time=
         committed_event.confirmation_bar_time;

      evidence.pool_level=
         committed_event.level;

      // Preserve the legacy evidence-price contract with values derived
      // exclusively from the immutable committed zone.
      evidence.penetration_price=
         committed_event.side==FTS_LIQUIDITY_BUY_SIDE ?
         committed_event.zone_high :
         committed_event.zone_low;

      evidence.rejection_close=
         committed_event.level;

      evidence.penetration_distance=
         MathMax(
            MathAbs(
               evidence.penetration_price-
               committed_event.level),
            _Point);

      evidence.evidence_age_bars=
         FTSCalculateConfirmationEvidenceAgeBars(
            evidence.evidence_time,
            reference_time,
            m_timeframe);

      evidence.bullish=
         direction==FTS_CONFIRMATION_EVIDENCE_BULLISH;
      evidence.bearish=
         direction==FTS_CONFIRMATION_EVIDENCE_BEARISH;
      evidence.rejection_event=
         committed_event.event_type==
            FTS_LIQUIDITY_EVENT_SWEEP ||
         committed_event.event_type==
            FTS_LIQUIDITY_EVENT_GRAB;
      evidence.continuation_event=
         committed_event.event_type==
            FTS_LIQUIDITY_EVENT_BREAKOUT;
      evidence.structure_confirmed=
         committed_event.event_type==
            FTS_LIQUIDITY_EVENT_GRAB ||
         committed_event.event_type==
            FTS_LIQUIDITY_EVENT_BREAKOUT;
      evidence.confirmed=true;
      evidence.contradictory=
         direction==FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY;
      evidence.valid=true;

      if(FTSConfirmationEvidenceIsStale(
            evidence.evidence_age_bars,
            m_config))
        {
         error_message=
            StringFormat(
               "Liquidity evidence is stale. source_contract=%s event_id=%I64u cycle=%I64u generation=%I64u confirmation_bar_time=%s reference_time=%s Age=%d maximum=%d.",
               evidence.source_contract,
               evidence.liquidity_event_id,
               evidence.analysis_cycle_id,
               evidence.snapshot_generation,
               TimeToString(
                  evidence.confirmation_bar_time,
                  TIME_DATE|TIME_MINUTES),
               TimeToString(
                  reference_time,
                  TIME_DATE|TIME_MINUTES),
               evidence.evidence_age_bars,
               m_config.maximum_evidence_age_bars);

         evidence.valid=false;
         evidence.error_message=error_message;
         return(false);
        }

      if(!FTSValidateConfirmationLiquidityEvidence(
            evidence,
            error_message))
        {
         evidence.valid=false;
         evidence.error_message=error_message;
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build liquidity evidence from raw event history.                |
   //+------------------------------------------------------------------+
   bool BuildEvidence(
      SFTSLiquiditySweep                   &events[],
      const int                             event_count,
      const datetime                        reference_time,
      SFTSConfirmationLiquidityEvidence    &evidence,
      string                               &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         evidence.error_message =
            error_message;

         return(false);
        }

      if(event_count < 0 ||
         event_count >
            ArraySize(
               events))
        {
         error_message =
            "Confirmation Liquidity adapter received an invalid event count.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(reference_time <= 0)
        {
         error_message =
            "Confirmation Liquidity reference time is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(event_count <= 0)
        {
         if(m_config.require_liquidity)
           {
            error_message =
               "No confirmed liquidity event is available.";

            evidence.error_message =
               error_message;

            return(false);
           }

         return(true);
        }

      datetime previous_time =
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
                  "Liquidity event %d is invalid: %s",
                  i,
                  event_error);

            evidence.error_message =
               error_message;

            return(false);
           }

         if(events[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Liquidity event %d has a mismatched symbol.",
                  i);

            evidence.error_message =
               error_message;

            return(false);
           }

         if(events[i].timeframe !=
            m_timeframe)
           {
            error_message =
               StringFormat(
                  "Liquidity event %d has a mismatched timeframe.",
                  i);

            evidence.error_message =
               error_message;

            return(false);
           }

         if(i > 0 &&
            events[i].event_time <
               previous_time)
           {
            error_message =
               "Liquidity-event history is not chronological.";

            evidence.error_message =
               error_message;

            return(false);
           }

         previous_time =
            events[i].event_time;
        }

      const int latest_index =
         FindLatestConfirmedEvent(
            events,
            event_count);

      if(latest_index < 0)
        {
         error_message =
            "No supported confirmed liquidity event exists.";

         evidence.error_message =
            error_message;

         return(false);
        }

      SFTSLiquiditySweep latest_event =
         events[latest_index];

      const ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION direction =
         ResolveDirection(
            latest_event);

      evidence.symbol =
         latest_event.symbol;

      evidence.timeframe =
         latest_event.timeframe;

      evidence.liquidity_event_id =
         latest_event.event_id;

      evidence.liquidity_pool_id =
         latest_event.pool_id;

      evidence.swept_side =
         latest_event.swept_side;

      evidence.event_type =
         latest_event.event_type;

      evidence.related_break_direction =
         latest_event.related_break_direction;

      evidence.related_break_type =
         latest_event.related_structure_break_type;

      evidence.evidence_time =
         latest_event.event_time;

      evidence.pool_level =
         latest_event.pool_level;

      evidence.penetration_price =
         latest_event.penetration_price;

      evidence.rejection_close =
         latest_event.rejection_close;

      evidence.penetration_distance =
         latest_event.penetration_distance;

      evidence.evidence_age_bars =
         FTSCalculateConfirmationEvidenceAgeBars(
            evidence.evidence_time,
            reference_time,
            m_timeframe);

      evidence.bullish =
         direction ==
         FTS_CONFIRMATION_EVIDENCE_BULLISH;

      evidence.bearish =
         direction ==
         FTS_CONFIRMATION_EVIDENCE_BEARISH;

      evidence.rejection_event =
         latest_event.event_type ==
            FTS_LIQUIDITY_EVENT_SWEEP ||
         latest_event.event_type ==
            FTS_LIQUIDITY_EVENT_GRAB;

      evidence.continuation_event =
         latest_event.event_type ==
         FTS_LIQUIDITY_EVENT_BREAKOUT;

      evidence.structure_confirmed =
         latest_event.structure_confirmed;

      evidence.confirmed =
         latest_event.confirmed;

      evidence.contradictory =
         direction ==
         FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY;

      evidence.valid =
         true;

      if(FTSConfirmationEvidenceIsStale(
            evidence.evidence_age_bars,
            m_config))
        {
         error_message =
            StringFormat(
               "Liquidity evidence is stale. Age=%d maximum=%d.",
               evidence.evidence_age_bars,
               m_config.maximum_evidence_age_bars);

         evidence.valid =
            false;

         evidence.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateConfirmationLiquidityEvidence(
            evidence,
            error_message))
        {
         evidence.valid =
            false;

         evidence.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build evidence from Liquidity Engine history wrapper.           |
   //+------------------------------------------------------------------+
   bool BuildEvidence(
      SFTSLiquidityEventHistory            &history,
      const datetime                        reference_time,
      SFTSConfirmationLiquidityEvidence    &evidence,
      string                               &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!history.valid)
        {
         error_message =
            "Liquidity-event history is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(history.copied_count < 0 ||
         history.copied_count >
            ArraySize(
               history.events))
        {
         error_message =
            "Liquidity-event history count is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      return(
         BuildEvidence(
            history.events,
            history.copied_count,
            reference_time,
            evidence,
            error_message));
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
//| Order Block Engine to confirmation-evidence adapter.             |
//+------------------------------------------------------------------+
class CFTSConfirmationOrderBlockAdapter
  {
private:
   string                       m_symbol;
   ENUM_TIMEFRAMES              m_timeframe;

   SFTSConfirmationEngineConfig m_config;

   double                       m_minimum_order_block_score;

   bool                         m_initialized;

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
            "Confirmation Order Block adapter is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0 ||
         !FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Confirmation Order Block adapter state is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            m_minimum_order_block_score) ||
         m_minimum_order_block_score <
            FTS_ORDER_BLOCK_SCORE_MIN ||
         m_minimum_order_block_score >
            FTS_ORDER_BLOCK_SCORE_MAX)
        {
         error_message =
            "Confirmation Order Block minimum score is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether block can be used as positive evidence.          |
   //+------------------------------------------------------------------+
   bool IsAcceptedBlock(
      SFTSOrderBlock &block)
     {
      if(!block.valid)
         return(false);

      if(m_config.reject_terminal_order_blocks &&
         block.IsTerminal())
         return(false);

      if(!block.IsTargetable())
         return(false);

      if(block.score <
         m_minimum_order_block_score)
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find strongest accepted block by optional direction.            |
   //+------------------------------------------------------------------+
   int FindStrongestAcceptedBlock(
      SFTSOrderBlock                         &blocks[],
      const int                               block_count,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION    direction)
     {
      int best_index =
         -1;

      double best_score =
         -1.0;

      for(int i = 0;
          i < block_count;
          i++)
        {
         if(direction !=
               FTS_ORDER_BLOCK_DIRECTION_NONE &&
            blocks[i].direction !=
               direction)
            continue;

         if(!IsAcceptedBlock(
               blocks[i]))
            continue;

         if(best_index < 0 ||
            blocks[i].score >
               best_score)
           {
            best_index =
               i;

            best_score =
               blocks[i].score;
           }
        }

      return(best_index);
     }

   //+------------------------------------------------------------------+
   //| Find nearest accepted block by optional direction.              |
   //+------------------------------------------------------------------+
   int FindNearestAcceptedBlock(
      SFTSOrderBlock                         &blocks[],
      const int                               block_count,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION    direction,
      const double                            market_price)
     {
      int best_index =
         -1;

      double best_distance =
         0.0;

      for(int i = 0;
          i < block_count;
          i++)
        {
         if(direction !=
               FTS_ORDER_BLOCK_DIRECTION_NONE &&
            blocks[i].direction !=
               direction)
            continue;

         if(!IsAcceptedBlock(
               blocks[i]))
            continue;

         const double distance =
            MathAbs(
               blocks[i].midpoint-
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

      return(best_index);
     }

   //+------------------------------------------------------------------+
   //| Populate evidence from one Order Block.                         |
   //+------------------------------------------------------------------+
   //| Resolve zone-comparison tolerance from the configured symbol.   |
   //+------------------------------------------------------------------+
   double ResolveZoneTolerance()
     {
      double tick_size =
         0.0;

      ResetLastError();

      if(!SymbolInfoDouble(
            m_symbol,
            SYMBOL_TRADE_TICK_SIZE,
            tick_size) ||
         !MathIsValidNumber(
            tick_size) ||
         tick_size <= 0.0)
        {
         ResetLastError();

         if(!SymbolInfoDouble(
               m_symbol,
               SYMBOL_POINT,
               tick_size) ||
            !MathIsValidNumber(
               tick_size) ||
            tick_size <= 0.0)
            tick_size =
               0.0000001;
        }

      return(
         MathMax(
            tick_size,
            0.0000001));
     }

   //+------------------------------------------------------------------+
   //| Return whether committed lifecycle state is terminal.           |
   //+------------------------------------------------------------------+
   bool IsCommittedEventTerminal(
      SFTSCommittedOrderBlockEvent &committed_event)
     {
      if(committed_event.invalidated ||
         committed_event.consumed)
         return(true);

      return(
         committed_event.resulting_state ==
            FTS_ORDER_BLOCK_FULLY_MITIGATED ||
         committed_event.resulting_state ==
            FTS_ORDER_BLOCK_INVALIDATED ||
         committed_event.resulting_state ==
            FTS_ORDER_BLOCK_ARCHIVED ||
         committed_event.resulting_state ==
            FTS_ORDER_BLOCK_EXPIRED);
     }

   //+------------------------------------------------------------------+
   //| Return whether block and committed lifecycle states agree.      |
   //+------------------------------------------------------------------+
   bool LifecycleStatesCompatible(
      SFTSOrderBlock               &block,
      SFTSCommittedOrderBlockEvent &committed_event)
     {
      if(block.IsTerminal())
         return(
            IsCommittedEventTerminal(
               committed_event));

      if(IsCommittedEventTerminal(
            committed_event))
         return(false);

      if(block.state ==
            FTS_ORDER_BLOCK_ACTIVE ||
         block.state ==
            FTS_ORDER_BLOCK_PARTIALLY_MITIGATED)
        {
         return(
            committed_event.resulting_state ==
               FTS_ORDER_BLOCK_ACTIVE ||
            committed_event.resulting_state ==
               FTS_ORDER_BLOCK_PARTIALLY_MITIGATED);
        }

      if(block.state ==
         FTS_ORDER_BLOCK_CONFIRMED)
        {
         return(
            committed_event.resulting_state ==
               FTS_ORDER_BLOCK_CONFIRMED ||
            committed_event.resulting_state ==
               FTS_ORDER_BLOCK_ACTIVE);
        }

      return(
         block.state ==
         committed_event.resulting_state);
     }

   //+------------------------------------------------------------------+
   //| Validate authoritative raw-block/committed-event join.          |
   //+------------------------------------------------------------------+
   bool ValidateCommittedJoin(
      SFTSOrderBlock               &block,
      SFTSCommittedOrderBlockEvent &committed_event,
      string                       &error_message)
     {
      error_message =
         "";

      string block_error =
         "";

      if(!FTSValidateOrderBlock(
            block,
            block_error))
        {
         error_message =
            StringFormat(
               "Selected Order Block is invalid: %s",
               block_error);

         return(false);
        }

      string committed_error =
         "";

      if(!committed_event.Validate(
            committed_error))
        {
         error_message =
            StringFormat(
               "Committed Order Block event is invalid: %s",
               committed_error);

         return(false);
        }

      if(committed_event.commit_state !=
            FTS_ORDER_BLOCK_COMMIT_COMMITTED &&
         committed_event.commit_state !=
            FTS_ORDER_BLOCK_COMMIT_PUBLISHED)
        {
         error_message =
            "Order Block event is not committed or published.";

         return(false);
        }

      if(!committed_event.immutable)
        {
         error_message =
            "Committed Order Block event is mutable.";

         return(false);
        }

      if(block.order_block_id !=
         committed_event.order_block_id)
        {
         error_message =
            "Order Block and committed-event identifiers do not match.";

         return(false);
        }

      if(block.symbol !=
            committed_event.symbol ||
         block.symbol !=
            m_symbol)
        {
         error_message =
            "Order Block committed-event symbol does not match the adapter.";

         return(false);
        }

      if(block.timeframe !=
            committed_event.timeframe ||
         block.timeframe !=
            m_timeframe)
        {
         error_message =
            "Order Block committed-event timeframe does not match the adapter.";

         return(false);
        }

      if(block.direction !=
         committed_event.direction)
        {
         error_message =
            "Order Block committed-event direction does not match the block.";

         return(false);
        }

      const double zone_tolerance =
         ResolveZoneTolerance();

      if(MathAbs(
            block.zone_low-
            committed_event.zone_low) >
            zone_tolerance ||
         MathAbs(
            block.zone_high-
            committed_event.zone_high) >
            zone_tolerance)
        {
         error_message =
            "Order Block committed-event zone does not match the analytical block.";

         return(false);
        }

      if(!LifecycleStatesCompatible(
            block,
            committed_event))
        {
         error_message =
            "Order Block state is incompatible with the committed lifecycle event.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether candidate event is newer than selected event.    |
   //+------------------------------------------------------------------+
   bool IsNewerCommittedEvent(
      SFTSCommittedOrderBlockEvent &candidate,
      SFTSCommittedOrderBlockEvent &selected)
     {
      if(candidate.snapshot_generation !=
         selected.snapshot_generation)
         return(
            candidate.snapshot_generation >
            selected.snapshot_generation);

      if(candidate.analysis_cycle_id !=
         selected.analysis_cycle_id)
         return(
            candidate.analysis_cycle_id >
            selected.analysis_cycle_id);

      if(candidate.event_time !=
         selected.event_time)
         return(
            candidate.event_time >
            selected.event_time);

      return(
         candidate.lifecycle_event_id >
         selected.lifecycle_event_id);
     }

   //+------------------------------------------------------------------+
   //| Find latest authoritative committed event for one block.        |
   //+------------------------------------------------------------------+
   int FindLatestCommittedEventIndex(
      SFTSOrderBlock               &block,
      SFTSCommittedOrderBlockEvent &committed_events[],
      const int                     committed_event_count)
     {
      int selected_index =
         -1;

      for(int i = 0;
          i < committed_event_count;
          i++)
        {
         if(committed_events[i].order_block_id !=
               block.order_block_id ||
            committed_events[i].symbol !=
               block.symbol ||
            committed_events[i].timeframe !=
               block.timeframe ||
            committed_events[i].direction !=
               block.direction)
            continue;

         string committed_error =
            "";

         if(!committed_events[i].Validate(
               committed_error))
            continue;

         if(committed_events[i].commit_state !=
               FTS_ORDER_BLOCK_COMMIT_COMMITTED &&
            committed_events[i].commit_state !=
               FTS_ORDER_BLOCK_COMMIT_PUBLISHED)
            continue;

         if(selected_index < 0 ||
            IsNewerCommittedEvent(
               committed_events[i],
               committed_events[selected_index]))
            selected_index =
               i;
        }

      return(selected_index);
     }

   //+------------------------------------------------------------------+
   //| Populate evidence from authoritative committed provenance.      |
   //+------------------------------------------------------------------+
   bool BuildFromCommittedBlock(
      SFTSOrderBlock                     &block,
      SFTSCommittedOrderBlockEvent       &committed_event,
      const double                        market_price,
      const datetime                      reference_time,
      SFTSConfirmationOrderBlockEvidence &evidence,
      string                             &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!ValidateCommittedJoin(
            block,
            committed_event,
            error_message))
        {
         evidence.error_message =
            error_message;

         return(false);
        }

      if(!BuildFromBlock(
            block,
            market_price,
            reference_time,
            evidence,
            error_message))
         return(false);

      evidence.order_block_event_id =
         committed_event.lifecycle_event_id;

      evidence.analysis_cycle_id =
         committed_event.analysis_cycle_id;

      evidence.snapshot_generation =
         committed_event.snapshot_generation;

      evidence.order_block_event_fingerprint =
         committed_event.fingerprint;

      evidence.committed =
         committed_event.commit_state ==
            FTS_ORDER_BLOCK_COMMIT_COMMITTED ||
         committed_event.commit_state ==
            FTS_ORDER_BLOCK_COMMIT_PUBLISHED;

      evidence.consumed =
         committed_event.consumed;

      evidence.terminal =
         evidence.terminal ||
         IsCommittedEventTerminal(
            committed_event);

      evidence.targetable =
         evidence.targetable &&
         !evidence.terminal &&
         !evidence.consumed;

      evidence.accepted =
         evidence.accepted &&
         evidence.committed &&
         !evidence.terminal &&
         !evidence.consumed;

      evidence.valid =
         true;

      if(m_config.reject_terminal_order_blocks &&
         evidence.terminal)
        {
         error_message =
            "Committed Order Block evidence is terminal.";

         evidence.valid =
            false;

         evidence.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateConfirmationOrderBlockEvidence(
            evidence,
            error_message))
        {
         evidence.valid =
            false;

         evidence.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   bool BuildFromBlock(
      SFTSOrderBlock                         &block,
      const double                            market_price,
      const datetime                          reference_time,
      SFTSConfirmationOrderBlockEvidence     &evidence,
      string                                 &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      string block_error =
         "";

      if(!FTSValidateOrderBlock(
            block,
            block_error))
        {
         error_message =
            StringFormat(
               "Selected Order Block is invalid: %s",
               block_error);

         evidence.error_message =
            error_message;

         return(false);
        }

      if(block.symbol !=
         m_symbol)
        {
         error_message =
            "Selected Order Block symbol does not match the adapter.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(block.timeframe !=
         m_timeframe)
        {
         error_message =
            "Selected Order Block timeframe does not match the adapter.";

         evidence.error_message =
            error_message;

         return(false);
        }

      evidence.symbol =
         block.symbol;

      evidence.timeframe =
         block.timeframe;

      evidence.order_block_id =
         block.order_block_id;

      evidence.direction =
         block.direction;

      evidence.scope =
         block.scope;

      evidence.block_class =
         block.block_class;

      evidence.state =
         block.state;

      evidence.strength =
         block.strength;

      evidence.evidence_time =
         block.last_update_time > 0 ?
         block.last_update_time :
         block.confirmation_time;

      evidence.confirmation_time =
         block.confirmation_time;

      evidence.last_update_time =
         block.last_update_time;

      evidence.zone_low =
         block.zone_low;

      evidence.zone_high =
         block.zone_high;

      evidence.midpoint =
         block.midpoint;

      evidence.score =
         block.score;

      evidence.mitigation_percent =
         block.mitigation_percent;

      evidence.distance_from_market =
         MathAbs(
            block.midpoint-
            market_price);

      evidence.evidence_age_bars =
         FTSCalculateConfirmationEvidenceAgeBars(
            evidence.evidence_time,
            reference_time,
            m_timeframe);

      evidence.bullish =
         block.direction ==
         FTS_ORDER_BLOCK_BULLISH;

      evidence.bearish =
         block.direction ==
         FTS_ORDER_BLOCK_BEARISH;

      evidence.structure_confirmed =
         block.structure_confirmed;

      evidence.liquidity_confirmed =
         block.liquidity_confirmed;

      evidence.displacement_confirmed =
         block.displacement_confirmed;

      evidence.untouched =
         block.untouched;

      evidence.targetable =
         block.IsTargetable();

      evidence.terminal =
         block.IsTerminal();

      evidence.accepted =
         IsAcceptedBlock(
            block);

      evidence.contradictory =
         false;

      evidence.valid =
         true;

      if(FTSConfirmationEvidenceIsStale(
            evidence.evidence_age_bars,
            m_config))
        {
         error_message =
            StringFormat(
               "Order Block evidence is stale. Age=%d maximum=%d.",
               evidence.evidence_age_bars,
               m_config.maximum_evidence_age_bars);

         evidence.valid =
            false;

         evidence.error_message =
            error_message;

         return(false);
        }

      if(m_config.reject_terminal_order_blocks &&
         evidence.terminal)
        {
         error_message =
            "Selected Order Block is terminal.";

         evidence.valid =
            false;

         evidence.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateConfirmationOrderBlockEvidence(
            evidence,
            error_message))
        {
         evidence.valid =
            false;

         evidence.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSConfirmationOrderBlockAdapter()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_minimum_order_block_score =
         0.0;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize Order Block adapter.                                 |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      const ENUM_TIMEFRAMES           timeframe,
      SFTSConfirmationEngineConfig   &configuration,
      const double                    minimum_order_block_score,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Confirmation Order Block adapter is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Confirmation Order Block adapter symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Confirmation Order Block adapter timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(!MathIsValidNumber(
            minimum_order_block_score) ||
         minimum_order_block_score <
            FTS_ORDER_BLOCK_SCORE_MIN ||
         minimum_order_block_score >
            FTS_ORDER_BLOCK_SCORE_MAX)
        {
         error_message =
            "Confirmation Order Block minimum score is outside the valid range.";

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_minimum_order_block_score =
         minimum_order_block_score;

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

      m_minimum_order_block_score =
         0.0;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Build strongest accepted Order Block evidence.                  |
   //+------------------------------------------------------------------+
   bool BuildStrongestEvidence(
      SFTSOrderBlock                         &blocks[],
      const int                               block_count,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION    direction,
      const double                            market_price,
      const datetime                          reference_time,
      SFTSConfirmationOrderBlockEvidence     &evidence,
      string                                 &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         evidence.error_message =
            error_message;

         return(false);
        }

      if(block_count < 0 ||
         block_count >
            ArraySize(
               blocks))
        {
         error_message =
            "Confirmation Order Block adapter received an invalid block count.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0 ||
         reference_time <= 0)
        {
         error_message =
            "Confirmation Order Block market price or reference time is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(direction !=
            FTS_ORDER_BLOCK_DIRECTION_NONE &&
         direction !=
            FTS_ORDER_BLOCK_BULLISH &&
         direction !=
            FTS_ORDER_BLOCK_BEARISH)
        {
         error_message =
            "Confirmation Order Block requested direction is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      const int selected_index =
         FindStrongestAcceptedBlock(
            blocks,
            block_count,
            direction);

      if(selected_index < 0)
        {
         error_message =
            "No accepted targetable Order Block satisfies the strongest-block query.";

         evidence.error_message =
            error_message;

         return(false);
        }

      return(
         BuildFromBlock(
            blocks[selected_index],
            market_price,
            reference_time,
            evidence,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build nearest accepted Order Block evidence.                    |
   //+------------------------------------------------------------------+
   bool BuildNearestEvidence(
      SFTSOrderBlock                         &blocks[],
      const int                               block_count,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION    direction,
      const double                            market_price,
      const datetime                          reference_time,
      SFTSConfirmationOrderBlockEvidence     &evidence,
      string                                 &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         evidence.error_message =
            error_message;

         return(false);
        }

      if(block_count < 0 ||
         block_count >
            ArraySize(
               blocks))
        {
         error_message =
            "Confirmation Order Block adapter received an invalid block count.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0 ||
         reference_time <= 0)
        {
         error_message =
            "Confirmation Order Block market price or reference time is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(direction !=
            FTS_ORDER_BLOCK_DIRECTION_NONE &&
         direction !=
            FTS_ORDER_BLOCK_BULLISH &&
         direction !=
            FTS_ORDER_BLOCK_BEARISH)
        {
         error_message =
            "Confirmation Order Block requested direction is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      const int selected_index =
         FindNearestAcceptedBlock(
            blocks,
            block_count,
            direction,
            market_price);

      if(selected_index < 0)
        {
         error_message =
            "No accepted targetable Order Block satisfies the nearest-block query.";

         evidence.error_message =
            error_message;

         return(false);
        }

      return(
         BuildFromBlock(
            blocks[selected_index],
            market_price,
            reference_time,
            evidence,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build evidence directly from one selected Order Block.          |
   //+------------------------------------------------------------------+
   bool BuildEvidence(
      SFTSOrderBlock                         &block,
      const double                            market_price,
      const datetime                          reference_time,
      SFTSConfirmationOrderBlockEvidence     &evidence,
      string                                 &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         evidence.error_message =
            error_message;

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0 ||
         reference_time <= 0)
        {
         error_message =
            "Confirmation Order Block market price or reference time is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      return(
         BuildFromBlock(
            block,
            market_price,
            reference_time,
            evidence,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build evidence from one authoritative block/event pair.         |
   //+------------------------------------------------------------------+
   bool BuildEvidence(
      SFTSOrderBlock                     &block,
      SFTSCommittedOrderBlockEvent       &committed_event,
      const double                        market_price,
      const datetime                      reference_time,
      SFTSConfirmationOrderBlockEvidence &evidence,
      string                             &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         evidence.error_message =
            error_message;

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0 ||
         reference_time <= 0)
        {
         error_message =
            "Confirmation Order Block market price or reference time is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      return(
         BuildFromCommittedBlock(
            block,
            committed_event,
            market_price,
            reference_time,
            evidence,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build evidence using latest authoritative event for one block.  |
   //+------------------------------------------------------------------+
   bool BuildEvidence(
      SFTSOrderBlock                     &block,
      SFTSCommittedOrderBlockEvent       &committed_events[],
      const int                           committed_event_count,
      const double                        market_price,
      const datetime                      reference_time,
      SFTSConfirmationOrderBlockEvidence &evidence,
      string                             &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         evidence.error_message =
            error_message;

         return(false);
        }

      if(committed_event_count <= 0 ||
         committed_event_count >
            ArraySize(
               committed_events))
        {
         error_message =
            "Confirmation Order Block committed-event count is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(!MathIsValidNumber(
            market_price) ||
         market_price <= 0.0 ||
         reference_time <= 0)
        {
         error_message =
            "Confirmation Order Block market price or reference time is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      const int event_index =
         FindLatestCommittedEventIndex(
            block,
            committed_events,
            committed_event_count);

      if(event_index < 0)
        {
         error_message =
            "No authoritative committed Order Block event matches the selected block.";

         evidence.error_message =
            error_message;

         return(false);
        }

      return(
         BuildFromCommittedBlock(
            block,
            committed_events[event_index],
            market_price,
            reference_time,
            evidence,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build strongest authoritative Order Block evidence.             |
   //+------------------------------------------------------------------+
   bool BuildStrongestEvidence(
      SFTSOrderBlock                         &blocks[],
      const int                               block_count,
      SFTSCommittedOrderBlockEvent           &committed_events[],
      const int                               committed_event_count,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION    direction,
      const double                            market_price,
      const datetime                          reference_time,
      SFTSConfirmationOrderBlockEvidence     &evidence,
      string                                 &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         evidence.error_message =
            error_message;

         return(false);
        }

      if(block_count <= 0 ||
         block_count >
            ArraySize(
               blocks) ||
         committed_event_count <= 0 ||
         committed_event_count >
            ArraySize(
               committed_events))
        {
         error_message =
            "Confirmation Order Block authoritative input counts are invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      int selected_block_index =
         -1;

      int selected_event_index =
         -1;

      double best_score =
         -1.0;

      for(int i = 0;
          i < block_count;
          i++)
        {
         if(direction !=
               FTS_ORDER_BLOCK_DIRECTION_NONE &&
            blocks[i].direction !=
               direction)
            continue;

         if(!IsAcceptedBlock(
               blocks[i]))
            continue;

         const int event_index =
            FindLatestCommittedEventIndex(
               blocks[i],
               committed_events,
               committed_event_count);

         if(event_index < 0)
            continue;

         string join_error =
            "";

         if(!ValidateCommittedJoin(
               blocks[i],
               committed_events[event_index],
               join_error))
            continue;

         if(IsCommittedEventTerminal(
               committed_events[event_index]) ||
            committed_events[event_index].consumed)
            continue;

         if(selected_block_index < 0 ||
            blocks[i].score >
               best_score)
           {
            selected_block_index =
               i;

            selected_event_index =
               event_index;

            best_score =
               blocks[i].score;
           }
        }

      if(selected_block_index < 0 ||
         selected_event_index < 0)
        {
         error_message =
            "No accepted Order Block has matching authoritative committed provenance.";

         evidence.error_message =
            error_message;

         return(false);
        }

      return(
         BuildFromCommittedBlock(
            blocks[selected_block_index],
            committed_events[selected_event_index],
            market_price,
            reference_time,
            evidence,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build nearest authoritative Order Block evidence.               |
   //+------------------------------------------------------------------+
   bool BuildNearestEvidence(
      SFTSOrderBlock                         &blocks[],
      const int                               block_count,
      SFTSCommittedOrderBlockEvent           &committed_events[],
      const int                               committed_event_count,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION    direction,
      const double                            market_price,
      const datetime                          reference_time,
      SFTSConfirmationOrderBlockEvidence     &evidence,
      string                                 &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         evidence.error_message =
            error_message;

         return(false);
        }

      if(block_count <= 0 ||
         block_count >
            ArraySize(
               blocks) ||
         committed_event_count <= 0 ||
         committed_event_count >
            ArraySize(
               committed_events) ||
         !MathIsValidNumber(
            market_price) ||
         market_price <= 0.0 ||
         reference_time <= 0)
        {
         error_message =
            "Confirmation Order Block authoritative nearest-query input is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      int selected_block_index =
         -1;

      int selected_event_index =
         -1;

      double best_distance =
         0.0;

      for(int i = 0;
          i < block_count;
          i++)
        {
         if(direction !=
               FTS_ORDER_BLOCK_DIRECTION_NONE &&
            blocks[i].direction !=
               direction)
            continue;

         if(!IsAcceptedBlock(
               blocks[i]))
            continue;

         const int event_index =
            FindLatestCommittedEventIndex(
               blocks[i],
               committed_events,
               committed_event_count);

         if(event_index < 0)
            continue;

         string join_error =
            "";

         if(!ValidateCommittedJoin(
               blocks[i],
               committed_events[event_index],
               join_error))
            continue;

         if(IsCommittedEventTerminal(
               committed_events[event_index]) ||
            committed_events[event_index].consumed)
            continue;

         const double distance =
            MathAbs(
               blocks[i].midpoint-
               market_price);

         if(selected_block_index < 0 ||
            distance <
               best_distance)
           {
            selected_block_index =
               i;

            selected_event_index =
               event_index;

            best_distance =
               distance;
           }
        }

      if(selected_block_index < 0 ||
         selected_event_index < 0)
        {
         error_message =
            "No accepted nearest Order Block has matching authoritative committed provenance.";

         evidence.error_message =
            error_message;

         return(false);
        }

      return(
         BuildFromCommittedBlock(
            blocks[selected_block_index],
            committed_events[selected_event_index],
            market_price,
            reference_time,
            evidence,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build strongest evidence from persistent Order Block history.   |
   //+------------------------------------------------------------------+
   bool BuildStrongestEvidence(
      SFTSOrderBlockHistory                  &history,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION    direction,
      const double                            market_price,
      const datetime                          reference_time,
      SFTSConfirmationOrderBlockEvidence     &evidence,
      string                                 &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!history.valid)
        {
         error_message =
            "Order Block history is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(history.copied_count < 0 ||
         history.copied_count >
            ArraySize(
               history.blocks))
        {
         error_message =
            "Order Block history count is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      return(
         BuildStrongestEvidence(
            history.blocks,
            history.copied_count,
            direction,
            market_price,
            reference_time,
            evidence,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build nearest evidence from persistent Order Block history.     |
   //+------------------------------------------------------------------+
   bool BuildNearestEvidence(
      SFTSOrderBlockHistory                  &history,
      const ENUM_FTS_ORDER_BLOCK_DIRECTION    direction,
      const double                            market_price,
      const datetime                          reference_time,
      SFTSConfirmationOrderBlockEvidence     &evidence,
      string                                 &error_message)
     {
      evidence.Reset();

      error_message =
         "";

      if(!history.valid)
        {
         error_message =
            "Order Block history is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      if(history.copied_count < 0 ||
         history.copied_count >
            ArraySize(
               history.blocks))
        {
         error_message =
            "Order Block history count is invalid.";

         evidence.error_message =
            error_message;

         return(false);
        }

      return(
         BuildNearestEvidence(
            history.blocks,
            history.copied_count,
            direction,
            market_price,
            reference_time,
            evidence,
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
   //| Return configured minimum Order Block score.                    |
   //+------------------------------------------------------------------+
   double MinimumOrderBlockScore()
     {
      return(m_minimum_order_block_score);
     }
  };
  
  
  //+------------------------------------------------------------------+
//| Input record for one timeframe alignment evaluation.             |
//+------------------------------------------------------------------+
struct SFTSConfirmationTimeframeInput
  {
   string                symbol;
   ENUM_TIMEFRAMES       timeframe;
   ENUM_FTS_MARKET_TREND trend;

   datetime              evidence_time;

   bool                  available;
   bool                  valid;

   string                error_message;

   //+------------------------------------------------------------------+
   //| Reset timeframe input.                                          |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      trend =
         FTS_TREND_UNKNOWN;

      evidence_time =
         0;

      available =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete alignment-engine operation result.                      |
//+------------------------------------------------------------------+
struct SFTSConfirmationTimeframeAlignmentResult
  {
   ENUM_FTS_CONFIRMATION_REJECTION_REASON collection_rejection;
   SFTSConfirmationTimeframeAlignment alignment;

   string                             symbol;
   ENUM_TIMEFRAMES                    execution_timeframe;

   int                                input_record_count;
   int                                configured_timeframe_count;
   int                                matched_record_count;
   int                                missing_required_count;
   int                                missing_optional_count;
   int                                stale_required_count;
   int                                stale_optional_count;
   int                                duplicate_input_count;
   int                                contradictory_count;

   datetime                           reference_time;
   datetime                           evaluation_time;

   bool                               input_valid;
   bool                               succeeded;
   bool                               valid;

   string                             error_message;

   //+------------------------------------------------------------------+
   //| Reset alignment result.                                         |
   //+------------------------------------------------------------------+
   void Reset()
     {
      collection_rejection=FTS_CONFIRMATION_REJECTION_NONE;
      alignment.Reset();

      symbol =
         "";

      execution_timeframe =
         PERIOD_CURRENT;

      input_record_count =
         0;

      configured_timeframe_count =
         0;

      matched_record_count =
         0;

      missing_required_count =
         0;

      missing_optional_count =
         0;

      stale_required_count =
         0;

      stale_optional_count =
         0;

      duplicate_input_count =
         0;

      contradictory_count =
         0;

      reference_time =
         0;

      evaluation_time =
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
  };

//+------------------------------------------------------------------+
//| Validate one timeframe-alignment input record.                   |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationTimeframeInput(
   SFTSConfirmationTimeframeInput &record_input,
   string                         &error_message)
  {
   error_message =
      "";

   if(!record_input.valid)
     {
      error_message =
         "Confirmation timeframe input is not marked valid.";

      return(false);
     }

   if(StringLen(
         record_input.symbol) == 0)
     {
      error_message =
         "Confirmation timeframe input symbol is empty.";

      return(false);
     }

   const ENUM_TIMEFRAMES resolved_timeframe =
      FTSResolveTimeframe(
         record_input.timeframe);

   if(!FTSIsValidTimeframe(
         resolved_timeframe))
     {
      error_message =
         "Confirmation timeframe input timeframe is invalid.";

      return(false);
     }

   if(record_input.available)
     {
      if(record_input.evidence_time <= 0)
        {
         error_message =
            "Available confirmation timeframe input has no evidence time.";

         return(false);
        }

      if(record_input.trend !=
            FTS_TREND_BULLISH &&
         record_input.trend !=
            FTS_TREND_BEARISH &&
         record_input.trend !=
            FTS_TREND_RANGE)
        {
         error_message =
            "Available confirmation timeframe input has an unsupported trend.";

         return(false);
        }
     }
   else
     {
      if(record_input.trend !=
            FTS_TREND_UNKNOWN &&
         record_input.evidence_time > 0)
        {
         error_message =
            "Unavailable confirmation timeframe input contains active evidence.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete timeframe-alignment operation result.          |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationTimeframeAlignmentResult(
   SFTSConfirmationTimeframeAlignmentResult &result,
   string                                   &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Confirmation timeframe alignment operation did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Confirmation timeframe alignment result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Confirmation timeframe alignment input is invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Confirmation timeframe alignment result symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.execution_timeframe))
     {
      error_message =
         "Confirmation timeframe alignment execution timeframe is invalid.";

      return(false);
     }

   if(result.input_record_count < 0 ||
      result.configured_timeframe_count < 0 ||
      result.matched_record_count < 0 ||
      result.missing_required_count < 0 ||
      result.missing_optional_count < 0 ||
      result.stale_required_count < 0 ||
      result.stale_optional_count < 0 ||
      result.duplicate_input_count < 0 ||
      result.contradictory_count < 0)
     {
      error_message =
         "Confirmation timeframe alignment result contains a negative counter.";

      return(false);
     }

   if(result.configured_timeframe_count >
      FTS_MAX_CONFIRMATION_TIMEFRAMES)
     {
      error_message =
         "Configured alignment timeframe count exceeds capacity.";

      return(false);
     }

   if(result.matched_record_count >
      result.configured_timeframe_count)
     {
      error_message =
         "Matched alignment records exceed configured timeframes.";

      return(false);
     }

   if(result.reference_time <= 0 ||
      result.evaluation_time <= 0)
     {
      error_message =
         "Confirmation timeframe alignment timestamps are invalid.";

      return(false);
     }

   if(result.missing_required_count > 0 ||
      result.stale_required_count > 0)
     {
      error_message =
         "Successful alignment result contains missing or stale required evidence.";

      return(false);
     }

   string alignment_error =
      "";

   if(!FTSValidateConfirmationTimeframeAlignment(
         result.alignment,
         alignment_error))
     {
      error_message =
         StringFormat(
            "Confirmation timeframe alignment contract is invalid: %s",
            alignment_error);

      return(false);
     }

   if(result.alignment.configured_count !=
      result.configured_timeframe_count)
     {
      error_message =
         "Alignment configured count does not match operation metadata.";

      return(false);
     }

   if(result.alignment.contradiction_count !=
      result.contradictory_count)
     {
      error_message =
         "Alignment contradiction count does not match operation metadata.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable timeframe input text.                            |
//+------------------------------------------------------------------+
string FTSConfirmationTimeframeInputToString(
   SFTSConfirmationTimeframeInput &record_input)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s trend=%s evidence_time=%s "
         "available=%s valid=%s error=%s",
         record_input.symbol,
         EnumToString(
            FTSResolveTimeframe(
               record_input.timeframe)),
         FTSMarketTrendToString(
            record_input.trend),
         TimeToString(
            record_input.evidence_time,
            TIME_DATE|TIME_MINUTES),
         record_input.available ?
            "true" :
            "false",
         record_input.valid ?
            "true" :
            "false",
         record_input.error_message));
  }

//+------------------------------------------------------------------+
//| Return readable timeframe-alignment summary.                     |
//+------------------------------------------------------------------+
string FTSConfirmationTimeframeAlignmentToString(
   SFTSConfirmationTimeframeAlignment &alignment)
  {
   return(
      StringFormat(
         "alignment=%s dominant=%s configured=%d available=%d "
         "bullish=%d bearish=%d neutral=%d contradictions=%d "
         "bullish_weight=%.4f bearish_weight=%.4f neutral_weight=%.4f "
         "available_weight=%.4f alignment_score=%.4f valid=%s",
         FTSConfirmationAlignmentToString(
            alignment.alignment),
         FTSConfirmationEvidenceDirectionToString(
            alignment.dominant_direction),
         alignment.configured_count,
         alignment.available_count,
         alignment.bullish_count,
         alignment.bearish_count,
         alignment.neutral_count,
         alignment.contradiction_count,
         alignment.bullish_weight,
         alignment.bearish_weight,
         alignment.neutral_weight,
         alignment.total_available_weight,
         alignment.alignment_score,
         alignment.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Return readable alignment-operation result.                      |
//+------------------------------------------------------------------+
string FTSConfirmationTimeframeAlignmentResultToString(
   SFTSConfirmationTimeframeAlignmentResult &result)
  {
   return(
      StringFormat(
         "symbol=%s execution_timeframe=%s inputs=%d configured=%d "
         "matched=%d missing_required=%d missing_optional=%d "
         "stale_required=%d stale_optional=%d duplicates=%d "
         "contradictions=%d succeeded=%s valid=%s | %s",
         result.symbol,
         EnumToString(
            result.execution_timeframe),
         result.input_record_count,
         result.configured_timeframe_count,
         result.matched_record_count,
         result.missing_required_count,
         result.missing_optional_count,
         result.stale_required_count,
         result.stale_optional_count,
         result.duplicate_input_count,
         result.contradictory_count,
         result.succeeded ?
            "true" :
            "false",
         result.valid ?
            "true" :
            "false",
         FTSConfirmationTimeframeAlignmentToString(
            result.alignment)));
  }

//+------------------------------------------------------------------+
//| Institutional multi-timeframe alignment engine.                  |
//+------------------------------------------------------------------+
class CFTSConfirmationTimeframeAlignmentEngine
  {
private:
   string                       m_symbol;
   ENUM_TIMEFRAMES              m_execution_timeframe;

   SFTSConfirmationEngineConfig m_config;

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
   //| Validate initialized engine state.                              |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Confirmation Timeframe Alignment Engine is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0)
        {
         error_message =
            "Confirmation Timeframe Alignment Engine symbol is empty.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            m_execution_timeframe))
        {
         error_message =
            "Confirmation Timeframe Alignment Engine execution timeframe is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return configured timeframe index.                              |
   //+------------------------------------------------------------------+
   int FindConfiguredTimeframeIndex(
      const ENUM_TIMEFRAMES timeframe)
     {
      const ENUM_TIMEFRAMES resolved =
         FTSResolveTimeframe(
            timeframe);

      for(int i = 0;
          i <
             m_config.alignment_timeframe_count;
          i++)
        {
         if(FTSResolveTimeframe(
               m_config.alignment_timeframes[i]) ==
            resolved)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find one supplied input by configured timeframe.                |
   //+------------------------------------------------------------------+
   int FindInputIndex(
      SFTSConfirmationTimeframeInput &inputs[],
      const int                       input_count,
      const ENUM_TIMEFRAMES           timeframe,
      int                            &match_count)
     {
      match_count =
         0;

      int matched_index =
         -1;

      const ENUM_TIMEFRAMES resolved =
         FTSResolveTimeframe(
            timeframe);

      for(int i = 0;
          i < input_count;
          i++)
        {
         if(FTSResolveTimeframe(
               inputs[i].timeframe) !=
            resolved)
            continue;

         match_count++;

         if(matched_index < 0)
            matched_index =
               i;
        }

      return(matched_index);
     }

   //+------------------------------------------------------------------+
   //| Validate supplied input collection.                             |
   //+------------------------------------------------------------------+
   bool ValidateInputs(
      SFTSConfirmationTimeframeInput &inputs[],
      const int                       input_count,
      const datetime                  reference_time,
      int                            &duplicate_count,
      string                         &error_message)
     {
      duplicate_count =
         0;

      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

      if(input_count < 0 ||
         input_count >
            ArraySize(
               inputs))
        {
         error_message =
            "Confirmation Timeframe Alignment Engine received an invalid input count.";

         return(false);
        }

      if(reference_time <= 0)
        {
         error_message =
            "Confirmation Timeframe Alignment reference time is invalid.";

         return(false);
        }

      for(int i = 0;
          i < input_count;
          i++)
        {
         string input_error =
            "";

         if(!FTSValidateConfirmationTimeframeInput(
               inputs[i],
               input_error))
           {
            error_message =
               StringFormat(
                  "Confirmation timeframe input %d is invalid: %s",
                  i,
                  input_error);

            return(false);
           }

         if(inputs[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Confirmation timeframe input %d has a mismatched symbol.",
                  i);

            return(false);
           }

         if(FindConfiguredTimeframeIndex(
               inputs[i].timeframe) < 0)
           {
            error_message =
               StringFormat(
                  "Confirmation timeframe input %d uses unconfigured timeframe %s.",
                  i,
                  EnumToString(
                     FTSResolveTimeframe(
                        inputs[i].timeframe)));

            return(false);
           }

         if(inputs[i].available &&
            inputs[i].evidence_time >
               reference_time)
           {
            error_message =
               StringFormat(
                  "Confirmation timeframe input %d is dated after the reference time.",
                  i);

            return(false);
           }

         for(int previous = 0;
             previous < i;
             previous++)
           {
            if(FTSResolveTimeframe(
                  inputs[previous].timeframe) ==
               FTSResolveTimeframe(
                  inputs[i].timeframe))
              {
               duplicate_count++;

               error_message =
                  StringFormat(
                     "Confirmation timeframe input contains duplicate timeframe %s.",
                     EnumToString(
                        FTSResolveTimeframe(
                           inputs[i].timeframe)));

               return(false);
              }
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve evidence direction from trend.                          |
   //+------------------------------------------------------------------+
   ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION ResolveDirection(
      const ENUM_FTS_MARKET_TREND trend)
     {
      return(
         FTSConfirmationDirectionFromMarketTrend(
            trend));
     }

   //+------------------------------------------------------------------+
   //| Populate one configured timeframe evidence record.              |
   //+------------------------------------------------------------------+
   bool BuildEvidenceRecord(
      const int                         configured_index,
      SFTSConfirmationTimeframeInput   &inputs[],
      const int                         input_count,
      const datetime                    reference_time,
      SFTSConfirmationTimeframeEvidence &evidence,
      bool                              &missing,
      bool                              &stale,
      int                               &matched_input_count,
      string                            &error_message)
     {
      evidence.Reset();

      missing =
         false;

      stale =
         false;

      matched_input_count =
         0;

      error_message =
         "";

      if(configured_index < 0 ||
         configured_index >=
            m_config.alignment_timeframe_count)
        {
         error_message =
            "Configured timeframe index is invalid.";

         return(false);
        }

      const ENUM_TIMEFRAMES configured_timeframe =
         FTSResolveTimeframe(
            m_config.alignment_timeframes[
               configured_index]);

      evidence.timeframe =
         configured_timeframe;

      evidence.weight =
         m_config.alignment_weights[
            configured_index];

      evidence.required =
         m_config.alignment_required[
            configured_index];

      const int input_index =
         FindInputIndex(
            inputs,
            input_count,
            configured_timeframe,
            matched_input_count);

      if(input_index < 0 ||
         !inputs[input_index].available)
        {
         missing =
            true;

         evidence.trend =
            FTS_TREND_UNKNOWN;

         evidence.direction =
            FTS_CONFIRMATION_EVIDENCE_NONE;

         evidence.directional_score =
            0.0;

         evidence.evidence_time =
            0;

         evidence.evidence_age_bars =
            0;

         evidence.available =
            false;

         evidence.aligned =
            false;

         evidence.contradictory =
            false;

         evidence.valid =
            true;

         if(evidence.required)
           {
            evidence.error_message =
               "Required timeframe evidence is unavailable.";
           }
         else
           {
            evidence.error_message =
               "Optional timeframe evidence is unavailable.";
           }

         return(true);
        }

      SFTSConfirmationTimeframeInput record_input =
         inputs[input_index];

      evidence.trend =
         record_input.trend;

      evidence.direction =
         ResolveDirection(
            record_input.trend);

      evidence.directional_score =
         evidence.direction ==
            FTS_CONFIRMATION_EVIDENCE_BULLISH ||
         evidence.direction ==
            FTS_CONFIRMATION_EVIDENCE_BEARISH ?
         1.0 :
         evidence.direction ==
            FTS_CONFIRMATION_EVIDENCE_NEUTRAL ?
         0.5 :
         0.0;

      evidence.evidence_time =
         record_input.evidence_time;

      evidence.evidence_age_bars =
         FTSCalculateConfirmationEvidenceAgeBars(
            record_input.evidence_time,
            reference_time,
            configured_timeframe);

      evidence.available =
         true;

      evidence.aligned =
         false;

      evidence.contradictory =
         false;

      evidence.valid =
         true;

      stale =
         FTSConfirmationEvidenceIsStale(
            evidence.evidence_age_bars,
            m_config);

      if(stale)
        {
         evidence.available =
            false;

         evidence.aligned =
            false;

         evidence.contradictory =
            false;

         evidence.error_message =
            StringFormat(
               "%s timeframe evidence is stale. Age=%d maximum=%d.",
               evidence.required ?
                  "Required" :
                  "Optional",
               evidence.evidence_age_bars,
               m_config.maximum_evidence_age_bars);
        }

      string evidence_error =
         "";

      if(!FTSValidateConfirmationTimeframeEvidence(
            evidence,
            evidence_error))
        {
         error_message =
            StringFormat(
               "Configured timeframe evidence %d is invalid: %s",
               configured_index,
               evidence_error);

         evidence.valid =
            false;

         evidence.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Accumulate available directional weights.                       |
   //+------------------------------------------------------------------+
   void AccumulateWeights(
      SFTSConfirmationTimeframeEvidence &evidence,
      SFTSConfirmationTimeframeAlignment &alignment)
     {
      if(!evidence.available)
         return;

      alignment.available_count++;

      alignment.total_available_weight +=
         evidence.weight;

      if(evidence.direction ==
         FTS_CONFIRMATION_EVIDENCE_BULLISH)
        {
         alignment.bullish_count++;

         alignment.bullish_weight +=
            evidence.weight;

         return;
        }

      if(evidence.direction ==
         FTS_CONFIRMATION_EVIDENCE_BEARISH)
        {
         alignment.bearish_count++;

         alignment.bearish_weight +=
            evidence.weight;

         return;
        }

      alignment.neutral_count++;

      alignment.neutral_weight +=
         evidence.weight;
     }

   //+------------------------------------------------------------------+
   //| Resolve dominant directional evidence.                          |
   //+------------------------------------------------------------------+
   ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION ResolveDominantDirection(
      SFTSConfirmationTimeframeAlignment &alignment)
     {
      const double directional_weight =
         alignment.bullish_weight+
         alignment.bearish_weight;

      if(directional_weight <=
         0.000001)
        {
         if(alignment.neutral_weight > 0.0)
            return(
               FTS_CONFIRMATION_EVIDENCE_NEUTRAL);

         return(
            FTS_CONFIRMATION_EVIDENCE_NONE);
        }

      const double difference =
         MathAbs(
            alignment.bullish_weight-
            alignment.bearish_weight);

      const double difference_percent =
         100.0*
         difference/
         directional_weight;

      if(difference_percent <=
         m_config.neutrality_tolerance)
        {
         return(
            FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY);
        }

      if(alignment.bullish_weight >
         alignment.bearish_weight)
        {
         return(
            FTS_CONFIRMATION_EVIDENCE_BULLISH);
        }

      return(
         FTS_CONFIRMATION_EVIDENCE_BEARISH);
     }

   //+------------------------------------------------------------------+
   //| Mark record alignment and contradictions.                       |
   //+------------------------------------------------------------------+
   void ClassifyEvidenceRecords(
      SFTSConfirmationTimeframeAlignment &alignment)
     {
      alignment.contradiction_count =
         0;

      for(int i = 0;
          i <
             alignment.configured_count;
          i++)
        {
         alignment.evidence[i].aligned =
            false;

         alignment.evidence[i].contradictory =
            false;

         if(!alignment.evidence[i].available)
            continue;

         if(alignment.dominant_direction ==
               FTS_CONFIRMATION_EVIDENCE_BULLISH ||
            alignment.dominant_direction ==
               FTS_CONFIRMATION_EVIDENCE_BEARISH)
           {
            if(alignment.evidence[i].direction ==
               alignment.dominant_direction)
              {
               alignment.evidence[i].aligned =
                  true;

               continue;
              }

            if(alignment.evidence[i].direction ==
                  FTS_CONFIRMATION_EVIDENCE_BULLISH ||
               alignment.evidence[i].direction ==
                  FTS_CONFIRMATION_EVIDENCE_BEARISH)
              {
               alignment.evidence[i].contradictory =
                  true;

               alignment.contradiction_count++;

               continue;
              }

            continue;
           }

         if(alignment.dominant_direction ==
            FTS_CONFIRMATION_EVIDENCE_NEUTRAL)
           {
            if(alignment.evidence[i].direction ==
               FTS_CONFIRMATION_EVIDENCE_NEUTRAL)
              {
               alignment.evidence[i].aligned =
                  true;
              }
            else
              {
               alignment.evidence[i].contradictory =
                  true;

               alignment.contradiction_count++;
              }

            continue;
           }

         if(alignment.dominant_direction ==
            FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY)
           {
            if(alignment.evidence[i].direction ==
                  FTS_CONFIRMATION_EVIDENCE_BULLISH ||
               alignment.evidence[i].direction ==
                  FTS_CONFIRMATION_EVIDENCE_BEARISH)
              {
               alignment.evidence[i].contradictory =
                  true;

               alignment.contradiction_count++;
              }
           }
        }
     }

   //+------------------------------------------------------------------+
   //| Calculate normalized alignment score.                           |
   //+------------------------------------------------------------------+
   double CalculateAlignmentScore(
      SFTSConfirmationTimeframeAlignment &alignment)
     {
      if(alignment.total_available_weight <=
         0.000001)
         return(0.0);

      double dominant_weight =
         0.0;

      if(alignment.dominant_direction ==
         FTS_CONFIRMATION_EVIDENCE_BULLISH)
        {
         dominant_weight =
            alignment.bullish_weight;
        }
      else if(alignment.dominant_direction ==
              FTS_CONFIRMATION_EVIDENCE_BEARISH)
        {
         dominant_weight =
            alignment.bearish_weight;
        }
      else if(alignment.dominant_direction ==
              FTS_CONFIRMATION_EVIDENCE_NEUTRAL)
        {
         dominant_weight =
            alignment.neutral_weight;
        }
      else
        {
         return(0.0);
        }

      return(
         MathMax(
            0.0,
            MathMin(
               1.0,
               dominant_weight/
               alignment.total_available_weight)));
     }

   //+------------------------------------------------------------------+
   //| Classify aggregate alignment quality.                           |
   //+------------------------------------------------------------------+
   ENUM_FTS_CONFIRMATION_ALIGNMENT ResolveAlignmentClass(
      SFTSConfirmationTimeframeAlignment &alignment)
     {
      if(alignment.available_count <= 0)
         return(
            FTS_CONFIRMATION_ALIGNMENT_UNKNOWN);

      if(alignment.dominant_direction ==
         FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY)
         return(
            FTS_CONFIRMATION_ALIGNMENT_CONTRADICTORY);

      if(m_config.reject_excessive_contradictions &&
         alignment.contradiction_count >
            m_config.maximum_timeframe_contradictions)
         return(
            FTS_CONFIRMATION_ALIGNMENT_CONTRADICTORY);

      if(alignment.alignment_score >= 0.90)
         return(
            FTS_CONFIRMATION_ALIGNMENT_FULL);

      if(alignment.alignment_score >= 0.70)
         return(
            FTS_CONFIRMATION_ALIGNMENT_STRONG);

      if(alignment.alignment_score >= 0.50)
         return(
            FTS_CONFIRMATION_ALIGNMENT_PARTIAL);

      return(
         FTS_CONFIRMATION_ALIGNMENT_WEAK);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSConfirmationTimeframeAlignmentEngine()
     {
      m_symbol =
         "";

      m_execution_timeframe =
         PERIOD_CURRENT;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize alignment engine.                                    |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      const ENUM_TIMEFRAMES           execution_timeframe,
      SFTSConfirmationEngineConfig   &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Confirmation Timeframe Alignment Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Confirmation Timeframe Alignment Engine symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_execution_timeframe =
         FTSResolveTimeframe(
            execution_timeframe);

      if(!FTSIsValidTimeframe(
            resolved_execution_timeframe))
        {
         error_message =
            "Confirmation Timeframe Alignment Engine execution timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(!configuration.require_timeframe_alignment &&
         configuration.alignment_timeframe_count <= 0)
        {
         error_message =
            "Alignment Engine requires at least one configured timeframe.";

         return(false);
        }

      m_symbol =
         symbol;

      m_execution_timeframe =
         resolved_execution_timeframe;

      m_config =
         configuration;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down alignment engine.                                     |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_execution_timeframe =
         PERIOD_CURRENT;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Build multi-timeframe alignment.                                |
   //+------------------------------------------------------------------+
   bool BuildAlignment(
      SFTSConfirmationTimeframeInput          &inputs[],
      const int                                input_count,
      const datetime                           reference_time,
      SFTSConfirmationTimeframeAlignmentResult &result,
      string                                  &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.evaluation_time =
         SafeCurrentTime();

      result.reference_time =
         reference_time;

      result.input_record_count =
         input_count;

      result.configured_timeframe_count =
         m_config.alignment_timeframe_count;

      result.symbol =
         m_symbol;

      result.execution_timeframe =
         m_execution_timeframe;

      int duplicate_count =
         0;

      if(!ValidateInputs(
            inputs,
            input_count,
            reference_time,
            duplicate_count,
            error_message))
        {
         result.duplicate_input_count =
            duplicate_count;

         result.error_message =
            error_message;

         return(false);
        }

      result.duplicate_input_count =
         duplicate_count;

      result.input_valid =
         true;

      result.alignment.configured_count =
         m_config.alignment_timeframe_count;

      if(ArrayResize(
            result.alignment.evidence,
            result.alignment.configured_count) !=
         result.alignment.configured_count)
        {
         error_message =
            "Unable to allocate Confirmation timeframe evidence array.";

         result.error_message =
            error_message;

         return(false);
        }

      for(int configured_index = 0;
          configured_index <
             result.alignment.configured_count;
          configured_index++)
        {
         bool missing =
            false;

         bool stale =
            false;

         int matched_input_count =
            0;

         string record_error =
            "";

         if(!BuildEvidenceRecord(
               configured_index,
               inputs,
               input_count,
               reference_time,
               result.alignment.evidence[
                  configured_index],
               missing,
               stale,
               matched_input_count,
               record_error))
           {
            error_message =
               record_error;

            result.error_message =
               error_message;

            return(false);
           }

         if(matched_input_count > 0)
            result.matched_record_count++;

         if(missing)
           {
            if(result.alignment.evidence[
                  configured_index].required)
               result.missing_required_count++;
            else
               result.missing_optional_count++;
           }

         if(stale)
           {
            if(result.alignment.evidence[
                  configured_index].required)
               result.stale_required_count++;
            else
               result.stale_optional_count++;
           }

         AccumulateWeights(
            result.alignment.evidence[
               configured_index],
            result.alignment);
        }

      if(result.missing_required_count > 0)
        {
         result.collection_rejection=FTS_CONFIRMATION_REJECTION_TIMEFRAME_MISALIGNMENT;
         error_message =
            StringFormat(
               "Confirmation alignment is missing %d required timeframe record(s).",
               result.missing_required_count);

         result.error_message =
            error_message;

         return(false);
        }

      if(result.stale_required_count > 0)
        {
         result.collection_rejection=FTS_CONFIRMATION_REJECTION_STALE_EVIDENCE;
         error_message =
            StringFormat(
               "Confirmation alignment contains %d stale required timeframe record(s).",
               result.stale_required_count);

         result.error_message =
            error_message;

         return(false);
        }

      if(m_config.require_timeframe_alignment &&
         result.alignment.available_count <= 0)
        {
         error_message =
            "Confirmation alignment has no available timeframe evidence.";

         result.error_message =
            error_message;

         return(false);
        }

      result.alignment.dominant_direction =
         ResolveDominantDirection(
            result.alignment);

      ClassifyEvidenceRecords(
         result.alignment);

      result.alignment.alignment_score =
         CalculateAlignmentScore(
            result.alignment);

      result.alignment.alignment =
         ResolveAlignmentClass(
            result.alignment);

      result.alignment.valid =
         true;

      result.contradictory_count =
         result.alignment.contradiction_count;

      string alignment_error =
         "";

      if(!FTSValidateConfirmationTimeframeAlignment(
            result.alignment,
            alignment_error))
        {
         result.alignment.valid =
            false;

         error_message =
            alignment_error;

         result.error_message =
            error_message;

         return(false);
        }

      result.succeeded =
         true;

      result.valid =
         true;

      string result_error =
         "";

      if(!FTSValidateConfirmationTimeframeAlignmentResult(
            result,
            result_error))
        {
         result.succeeded =
            false;

         result.valid =
            false;

         error_message =
            result_error;

         result.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build alignment using one input per configured timeframe.       |
   //+------------------------------------------------------------------+
   bool BuildAlignment(
      SFTSConfirmationTimeframeInput          &inputs[],
      const datetime                           reference_time,
      SFTSConfirmationTimeframeAlignmentResult &result,
      string                                  &error_message)
     {
      return(
         BuildAlignment(
            inputs,
            ArraySize(
               inputs),
            reference_time,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build alignment from raw trend and timestamp arrays.            |
   //+------------------------------------------------------------------+
   bool BuildAlignment(
      ENUM_TIMEFRAMES                         &timeframes[],
      ENUM_FTS_MARKET_TREND                   &trends[],
      datetime                                &evidence_times[],
      const int                                record_count,
      const datetime                           reference_time,
      SFTSConfirmationTimeframeAlignmentResult &result,
      string                                  &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(record_count < 0 ||
         record_count >
            ArraySize(
               timeframes) ||
         record_count >
            ArraySize(
               trends) ||
         record_count >
            ArraySize(
               evidence_times))
        {
         error_message =
            "Raw Confirmation alignment array counts are inconsistent.";

         result.error_message =
            error_message;

         return(false);
        }

      SFTSConfirmationTimeframeInput inputs[];

      if(ArrayResize(
            inputs,
            record_count) !=
         record_count)
        {
         error_message =
            "Unable to allocate raw Confirmation alignment inputs.";

         result.error_message =
            error_message;

         return(false);
        }

      for(int i = 0;
          i < record_count;
          i++)
        {
         inputs[i].Reset();

         inputs[i].symbol =
            m_symbol;

         inputs[i].timeframe =
            FTSResolveTimeframe(
               timeframes[i]);

         inputs[i].trend =
            trends[i];

         inputs[i].evidence_time =
            evidence_times[i];

         inputs[i].available =
            trends[i] !=
               FTS_TREND_UNKNOWN &&
            evidence_times[i] > 0;

         inputs[i].valid =
            true;
        }

      const bool aligned =
         BuildAlignment(
            inputs,
            record_count,
            reference_time,
            result,
            error_message);

      ArrayFree(
         inputs);

      return(aligned);
     }

   //+------------------------------------------------------------------+
   //| Build alignment when every configured timeframe is available.  |
   //+------------------------------------------------------------------+
   bool BuildConfiguredAlignment(
      ENUM_FTS_MARKET_TREND                   &trends[],
      datetime                                &evidence_times[],
      const datetime                           reference_time,
      SFTSConfirmationTimeframeAlignmentResult &result,
      string                                  &error_message)
     {
      result.Reset();

      error_message =
         "";

      const int configured_count =
         m_config.alignment_timeframe_count;

      if(ArraySize(
            trends) <
            configured_count ||
         ArraySize(
            evidence_times) <
            configured_count)
        {
         error_message =
            "Configured Confirmation alignment arrays do not cover all configured timeframes.";

         result.error_message =
            error_message;

         return(false);
        }

      ENUM_TIMEFRAMES timeframes[];

      if(ArrayResize(
            timeframes,
            configured_count) !=
         configured_count)
        {
         error_message =
            "Unable to allocate configured Confirmation alignment timeframe array.";

         result.error_message =
            error_message;

         return(false);
        }

      for(int i = 0;
          i < configured_count;
          i++)
        {
         timeframes[i] =
            FTSResolveTimeframe(
               m_config.alignment_timeframes[i]);
        }

      const bool aligned =
         BuildAlignment(
            timeframes,
            trends,
            evidence_times,
            configured_count,
            reference_time,
            result,
            error_message);

      ArrayFree(
         timeframes);

      return(aligned);
     }

   //+------------------------------------------------------------------+
   //| Return configured timeframe count.                              |
   //+------------------------------------------------------------------+
   int TimeframeCount()
     {
      return(
         m_config.alignment_timeframe_count);
     }

   //+------------------------------------------------------------------+
   //| Return configured timeframe at index.                           |
   //+------------------------------------------------------------------+
   bool GetConfiguredTimeframe(
      const int          index,
      ENUM_TIMEFRAMES   &timeframe,
      double            &weight,
      bool              &required,
      string            &error_message)
     {
      timeframe =
         PERIOD_CURRENT;

      weight =
         0.0;

      required =
         false;

      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

      if(index < 0 ||
         index >=
            m_config.alignment_timeframe_count)
        {
         error_message =
            StringFormat(
               "Confirmation alignment timeframe index %d is unavailable.",
               index);

         return(false);
        }

      timeframe =
         FTSResolveTimeframe(
            m_config.alignment_timeframes[index]);

      weight =
         m_config.alignment_weights[index];

      required =
         m_config.alignment_required[index];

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
   //| Return execution timeframe.                                     |
   //+------------------------------------------------------------------+
   ENUM_TIMEFRAMES ExecutionTimeframe()
     {
      return(m_execution_timeframe);
     }
  };
  
  //+------------------------------------------------------------------+
//| Complete input contract for one confirmation-scoring operation.  |
//+------------------------------------------------------------------+
bool FTSConfirmationIsPolicyRejection(const ENUM_FTS_CONFIRMATION_REJECTION_REASON reason)
  {
   return(reason==FTS_CONFIRMATION_REJECTION_STALE_EVIDENCE ||
          reason==FTS_CONFIRMATION_REJECTION_STRUCTURE_MISSING ||
          reason==FTS_CONFIRMATION_REJECTION_LIQUIDITY_MISSING ||
          reason==FTS_CONFIRMATION_REJECTION_TIMEFRAME_MISALIGNMENT);
  }

struct SFTSConfirmationScoringInput
  {
   ENUM_FTS_CONFIRMATION_REJECTION_REASON policy_rejection;
   string policy_message;
   SFTSConfirmationStructureEvidence   structure;
   SFTSConfirmationLiquidityEvidence   liquidity;
   SFTSConfirmationLiquidityContextEvidence
                                       liquidity_context;
   SFTSConfirmationOrderBlockEvidence  order_block;
   SFTSConfirmationTimeframeAlignment  timeframe_alignment;
   SFTSConfirmationContextEvidence     context_evidence;

   string                              symbol;
   ENUM_TIMEFRAMES                     timeframe;

   datetime                            reference_time;

   bool                                structure_supplied;
   bool                                liquidity_supplied;
   bool                                liquidity_context_supplied;
   bool                                order_block_supplied;
   bool                                timeframe_alignment_supplied;
   bool                                context_supplied;

   bool                                valid;

   string                              error_message;

   //+------------------------------------------------------------------+
   //| Reset scoring input.                                             |
   //+------------------------------------------------------------------+
   void Reset()
     {
      policy_rejection=FTS_CONFIRMATION_REJECTION_NONE;
      policy_message="";
      structure.Reset();
      liquidity.Reset();
      order_block.Reset();
      timeframe_alignment.Reset();
      context_evidence.Reset();

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      reference_time =
         0;

      structure_supplied =
         false;

      liquidity_supplied =
         false;

      liquidity_context_supplied =
         false;

      order_block_supplied =
         false;

      timeframe_alignment_supplied =
         false;

      context_supplied =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete scoring-operation result.                              |
//+------------------------------------------------------------------+
struct SFTSConfirmationScoringOperationResult
  {
   SFTSConfirmationResult confirmation;

   int                    supplied_component_count;
   int                    accepted_component_count;
   int                    contradictory_component_count;
   int                    missing_required_component_count;
   int                    hard_veto_count;
   int                    rejection_count;

   datetime               evaluation_time;

   bool                   input_valid;
   bool                   succeeded;
   bool                   valid;

   string                 error_message;

   //+------------------------------------------------------------------+
   //| Reset operation result.                                         |
   //+------------------------------------------------------------------+
   void Reset()
     {
      confirmation.Reset();

      supplied_component_count =
         0;

      accepted_component_count =
         0;

      contradictory_component_count =
         0;

      missing_required_component_count =
         0;

      hard_veto_count =
         0;

      rejection_count =
         0;

      evaluation_time =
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
  };

//+------------------------------------------------------------------+
//| Validate complete scoring input.                                |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationScoringInput(
   SFTSConfirmationScoringInput &record_input,
   string                       &error_message)
  {
   error_message =
      "";

   if(!record_input.valid)
     {
      error_message =
         "Confirmation scoring input is not marked valid.";

      return(false);
     }

   if(StringLen(
         record_input.symbol) == 0)
     {
      error_message =
         "Confirmation scoring input symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         record_input.timeframe))
     {
      error_message =
         "Confirmation scoring input timeframe is invalid.";

      return(false);
     }

   if(record_input.reference_time <= 0)
     {
      error_message =
         "Confirmation scoring reference time is invalid.";

      return(false);
     }

   if(record_input.policy_rejection!=FTS_CONFIRMATION_REJECTION_NONE &&
      (!FTSConfirmationIsPolicyRejection(record_input.policy_rejection) ||
       StringLen(record_input.policy_message)==0))
     {
      error_message="Confirmation policy rejection is invalid or has no diagnostic reason.";
      return(false);
     }

   if(record_input.structure_supplied)
     {
      string structure_error =
         "";

      if(!FTSValidateConfirmationStructureEvidence(
            record_input.structure,
            structure_error))
        {
         error_message =
            StringFormat(
               "Confirmation scoring structure evidence is invalid: %s",
               structure_error);

         return(false);
        }

      if(record_input.structure.symbol !=
         record_input.symbol)
        {
         error_message =
            "Confirmation scoring structure symbol is mismatched.";

         return(false);
        }

      if(record_input.structure.timeframe !=
         record_input.timeframe)
        {
         error_message =
            "Confirmation scoring structure timeframe is mismatched.";

         return(false);
        }
     }

   if(record_input.liquidity_supplied)
     {
      string liquidity_error =
         "";

      if(!FTSValidateConfirmationLiquidityEvidence(
            record_input.liquidity,
            liquidity_error))
        {
         error_message =
            StringFormat(
               "Confirmation scoring liquidity evidence is invalid: %s",
               liquidity_error);

         return(false);
        }

      if(record_input.liquidity.symbol !=
         record_input.symbol)
        {
         error_message =
            "Confirmation scoring liquidity symbol is mismatched.";

         return(false);
        }

      if(record_input.liquidity.timeframe !=
         record_input.timeframe)
        {
         error_message =
            "Confirmation scoring liquidity timeframe is mismatched.";

         return(false);
        }
     }

   if(record_input.liquidity_context_supplied)
     {
      string context_error="";

      if(!FTSValidateConfirmationLiquidityContextEvidence(
            record_input.liquidity_context,
            context_error))
        {
         error_message=
            StringFormat(
               "Confirmation scoring Liquidity context is invalid: %s",
               context_error);
         return(false);
        }

      if(record_input.liquidity_context.symbol!=record_input.symbol ||
         record_input.liquidity_context.timeframe!=record_input.timeframe)
        {
         error_message=
            "Confirmation scoring Liquidity context identity is mismatched.";
         return(false);
        }
     }

   if(record_input.order_block_supplied)
     {
      string order_block_error =
         "";

      if(!FTSValidateConfirmationOrderBlockEvidence(
            record_input.order_block,
            order_block_error))
        {
         error_message =
            StringFormat(
               "Confirmation scoring Order Block evidence is invalid: %s",
               order_block_error);

         return(false);
        }

      if(record_input.order_block.symbol !=
         record_input.symbol)
        {
         error_message =
            "Confirmation scoring Order Block symbol is mismatched.";

         return(false);
        }

      if(record_input.order_block.timeframe !=
         record_input.timeframe)
        {
         error_message =
            "Confirmation scoring Order Block timeframe is mismatched.";

         return(false);
        }
     }

   if(record_input.timeframe_alignment_supplied)
     {
      string alignment_error =
         "";

      if(!FTSValidateConfirmationTimeframeAlignment(
            record_input.timeframe_alignment,
            alignment_error))
        {
         error_message =
            StringFormat(
               "Confirmation scoring timeframe alignment is invalid: %s",
               alignment_error);

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate scoring operation result.                              |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationScoringOperationResult(
   SFTSConfirmationScoringOperationResult &result,
   string                                 &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Confirmation scoring operation did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Confirmation scoring operation result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Confirmation scoring operation input is invalid.";

      return(false);
     }

   if(result.supplied_component_count < 0 ||
      result.accepted_component_count < 0 ||
      result.contradictory_component_count < 0 ||
      result.missing_required_component_count < 0 ||
      result.hard_veto_count < 0 ||
      result.rejection_count < 0)
     {
      error_message =
         "Confirmation scoring operation contains a negative counter.";

      return(false);
     }

   if(result.accepted_component_count >
      result.supplied_component_count)
     {
      error_message =
         "Accepted confirmation components exceed supplied components.";

      return(false);
     }

   if(result.evaluation_time <= 0)
     {
      error_message =
         "Confirmation scoring operation evaluation time is invalid.";

      return(false);
     }

   string confirmation_error =
      "";

   if(!FTSValidateConfirmationResult(
         result.confirmation,
         confirmation_error))
     {
      error_message =
         StringFormat(
            "Confirmation scoring result is invalid: %s",
            confirmation_error);

      return(false);
     }

   if(result.rejection_count !=
      result.confirmation.rejection_count)
     {
      error_message =
         "Scoring operation rejection count does not match confirmation result.";

      return(false);
     }

   if(result.hard_veto_count !=
      result.confirmation.hard_veto_count)
     {
      error_message =
         "Scoring operation hard-veto count does not match confirmation result.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable scoring operation summary.                      |
//+------------------------------------------------------------------+
string FTSConfirmationScoringOperationResultToString(
   SFTSConfirmationScoringOperationResult &result)
  {
   return(
      StringFormat(
         "supplied=%d accepted=%d contradictory=%d missing_required=%d "
         "vetoes=%d rejections=%d succeeded=%s valid=%s | %s",
         result.supplied_component_count,
         result.accepted_component_count,
         result.contradictory_component_count,
         result.missing_required_component_count,
         result.hard_veto_count,
         result.rejection_count,
         result.succeeded ?
            "true" :
            "false",
         result.valid ?
            "true" :
            "false",
         FTSConfirmationResultToString(
            result.confirmation)));
  }

//+------------------------------------------------------------------+
//| Institutional Confirmation scoring engine.                      |
//+------------------------------------------------------------------+
class CFTSConfirmationScoringEngine
  {
private:
   string                       m_symbol;
   ENUM_TIMEFRAMES              m_timeframe;

   SFTSConfirmationEngineConfig m_config;

   ulong                        m_next_confirmation_id;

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
   //| Clamp confirmation score.                                       |
   //+------------------------------------------------------------------+
   double ClampScore(
      const double score)
     {
      return(
         MathMax(
            FTS_CONFIRMATION_SCORE_MIN,
            MathMin(
               FTS_CONFIRMATION_SCORE_MAX,
               score)));
     }

   //+------------------------------------------------------------------+
   //| Validate initialized scoring engine.                            |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Confirmation Scoring Engine is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0)
        {
         error_message =
            "Confirmation Scoring Engine symbol is empty.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Confirmation Scoring Engine timeframe is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize one component-score contract.                        |
   //+------------------------------------------------------------------+
   void InitializeComponent(
      SFTSConfirmationComponentScore      &component,
      const ENUM_FTS_CONFIRMATION_COMPONENT component_type,
      const double                         weight,
      const bool                           required)
     {
      component.Reset();

      component.component =
         component_type;

      component.direction =
         FTS_CONFIRMATION_EVIDENCE_NONE;

      component.raw_score =
         0.0;

      component.normalized_score =
         0.0;

      component.weight =
         weight;

      component.weighted_score =
         0.0;

      component.penalty =
         0.0;

      component.required =
         required;

      component.available =
         false;

      component.accepted =
         false;

      component.contradictory =
         false;

      component.hard_veto =
         false;

      component.valid =
         true;

      component.explanation =
         "";

      component.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Append one rejection record.                                    |
   //+------------------------------------------------------------------+
   bool AppendRejection(
      SFTSConfirmationResult                    &result,
      const ENUM_FTS_CONFIRMATION_REJECTION_REASON reason,
      const ENUM_FTS_CONFIRMATION_COMPONENT      component,
      const string                               message,
      const double                               penalty,
      const bool                                 hard_veto,
      string                                    &error_message)
     {
      error_message =
         "";

      if(result.rejection_count >=
         FTS_MAX_CONFIRMATION_REJECTIONS)
        {
         error_message =
            "Confirmation rejection capacity has been reached.";

         return(false);
        }

      const int new_size =
         result.rejection_count+1;

      if(ArrayResize(
            result.rejections,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Confirmation rejection storage.";

         return(false);
        }

      SFTSConfirmationRejection rejection;
      rejection.Reset();

      rejection.reason =
         reason;

      rejection.component =
         component;

      rejection.message =
         message;

      rejection.penalty =
         MathMax(
            0.0,
            MathMin(
               FTS_CONFIRMATION_SCORE_MAX,
               penalty));

      rejection.hard_veto =
         hard_veto;

      rejection.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateConfirmationRejection(
            rejection,
            validation_error))
        {
         ArrayResize(
            result.rejections,
            result.rejection_count);

         error_message =
            validation_error;

         return(false);
        }

      result.rejections[
         result.rejection_count] =
         rejection;

      result.rejection_count++;

      if(hard_veto)
         result.hard_veto_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Score Market Structure evidence.                                |
   //+------------------------------------------------------------------+
   bool ScoreStructure(
      SFTSConfirmationScoringInput   &record_input,
      SFTSConfirmationResult         &result,
      string                         &error_message)
     {
      InitializeComponent(
         result.breakdown.structure,
         FTS_CONFIRMATION_COMPONENT_STRUCTURE,
         m_config.structure_weight,
         m_config.require_structure);

      error_message =
         "";

      if(!record_input.structure_supplied)
        {
         result.breakdown.structure.explanation =
            "Market Structure evidence is unavailable.";

         if(result.breakdown.structure.required)
           {
            if(!AppendRejection(
                  result,
                  FTS_CONFIRMATION_REJECTION_STRUCTURE_MISSING,
                  FTS_CONFIRMATION_COMPONENT_STRUCTURE,
                  "Required Market Structure evidence is unavailable.",
                  0.0,
                  false,
                  error_message))
               return(false);
           }

         return(true);
        }

      result.breakdown.structure.available =
         true;

      SFTSConfirmationStructureEvidence evidence =
         record_input.structure;

      if(evidence.bullish)
         result.breakdown.structure.direction =
            FTS_CONFIRMATION_EVIDENCE_BULLISH;
      else if(evidence.bearish)
         result.breakdown.structure.direction =
            FTS_CONFIRMATION_EVIDENCE_BEARISH;
      else
         result.breakdown.structure.direction =
            FTS_CONFIRMATION_EVIDENCE_NEUTRAL;

      double normalized_score =
         0.0;

      if(evidence.structure_confirmed)
        {
         if(evidence.latest_break_type ==
            FTS_BREAK_CHOCH)
            normalized_score +=
               0.40;
         else if(evidence.latest_break_type ==
                 FTS_BREAK_BOS)
            normalized_score +=
               0.35;

         if(evidence.close_confirmed)
            normalized_score +=
               0.20;

         if(evidence.external_structure)
            normalized_score +=
               0.20;
         else
            normalized_score +=
               0.10;

         if(evidence.penetration_distance > 0.0)
            normalized_score +=
               0.10;

         if(evidence.trend ==
               FTS_TREND_BULLISH &&
            evidence.bullish)
            normalized_score +=
               0.10;
         else if(evidence.trend ==
                    FTS_TREND_BEARISH &&
                 evidence.bearish)
            normalized_score +=
               0.10;
        }
      else if(evidence.range_bound)
        {
         normalized_score =
            0.20;
        }

      result.breakdown.structure.normalized_score =
         MathMax(
            0.0,
            MathMin(
               1.0,
               normalized_score));

      result.breakdown.structure.raw_score =
         result.breakdown.structure.normalized_score;

      result.breakdown.structure.weighted_score =
         result.breakdown.structure.normalized_score*
         result.breakdown.structure.weight;

      result.breakdown.structure.accepted =
         evidence.structure_confirmed ||
         (!result.breakdown.structure.required &&
          evidence.range_bound);

      result.breakdown.structure.contradictory =
         evidence.hard_veto ||
         StringLen(
            evidence.error_message) > 0;

      result.breakdown.structure.hard_veto =
         evidence.hard_veto &&
         m_config.structure_has_veto_authority;

      result.breakdown.structure.explanation =
         StringFormat(
            "Structure direction=%s break=%s external=%s close_confirmed=%s age=%d.",
            FTSConfirmationEvidenceDirectionToString(
               result.breakdown.structure.direction),
            EnumToString(
               evidence.latest_break_type),
            evidence.external_structure ?
               "true" :
               "false",
            evidence.close_confirmed ?
               "true" :
               "false",
            evidence.evidence_age_bars);

      if(result.breakdown.structure.contradictory)
        {
         result.breakdown.structure.penalty =
            m_config.contradiction_penalty;

         if(result.breakdown.structure.hard_veto)
           {
            if(!AppendRejection(
                  result,
                  FTS_CONFIRMATION_REJECTION_STRUCTURE_VETO,
                  FTS_CONFIRMATION_COMPONENT_STRUCTURE,
                  StringLen(
                     evidence.veto_reason) > 0 ?
                  evidence.veto_reason :
                  "Market Structure applied a hard veto.",
                  result.breakdown.structure.penalty,
                  true,
                  error_message))
               return(false);
           }
         else
           {
            if(!AppendRejection(
                  result,
                  FTS_CONFIRMATION_REJECTION_STRUCTURE_CONTRADICTION,
                  FTS_CONFIRMATION_COMPONENT_STRUCTURE,
                  "Market Structure direction contradicts the active structural trend.",
                  result.breakdown.structure.penalty,
                  false,
                  error_message))
               return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Score Liquidity evidence.                                       |
   //+------------------------------------------------------------------+
   bool ScoreLiquidity(
      SFTSConfirmationScoringInput   &record_input,
      SFTSConfirmationResult         &result,
      string                         &error_message)
     {
      InitializeComponent(
         result.breakdown.liquidity,
         FTS_CONFIRMATION_COMPONENT_LIQUIDITY,
         m_config.liquidity_weight,
         m_config.require_liquidity);

      error_message =
         "";

      if(!record_input.liquidity_supplied)
        {
         result.breakdown.liquidity.explanation =
            "Liquidity evidence is unavailable.";

         if(result.breakdown.liquidity.required)
           {
            if(!AppendRejection(
                  result,
                  FTS_CONFIRMATION_REJECTION_LIQUIDITY_MISSING,
                  FTS_CONFIRMATION_COMPONENT_LIQUIDITY,
                  "Required liquidity evidence is unavailable.",
                  0.0,
                  false,
                  error_message))
               return(false);
           }

         return(true);
        }

      result.breakdown.liquidity.available =
         true;

      SFTSConfirmationLiquidityEvidence evidence =
         record_input.liquidity;

      if(evidence.bullish)
         result.breakdown.liquidity.direction =
            FTS_CONFIRMATION_EVIDENCE_BULLISH;
      else if(evidence.bearish)
         result.breakdown.liquidity.direction =
            FTS_CONFIRMATION_EVIDENCE_BEARISH;
      else if(evidence.contradictory)
         result.breakdown.liquidity.direction =
            FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY;
      else
         result.breakdown.liquidity.direction =
            FTS_CONFIRMATION_EVIDENCE_NONE;

      double normalized_score =
         0.0;

      if(evidence.confirmed)
        {
         if(evidence.event_type ==
            FTS_LIQUIDITY_EVENT_GRAB)
            normalized_score +=
               0.45;
         else if(evidence.event_type ==
                 FTS_LIQUIDITY_EVENT_SWEEP)
            normalized_score +=
               0.40;
         else if(evidence.event_type ==
                 FTS_LIQUIDITY_EVENT_BREAKOUT)
            normalized_score +=
               0.35;

         if(evidence.structure_confirmed)
            normalized_score +=
               0.25;

         if(evidence.penetration_distance > 0.0)
            normalized_score +=
               0.15;

         if(evidence.rejection_event)
            normalized_score +=
               0.15;

         if(evidence.continuation_event)
            normalized_score +=
               0.10;
        }

      result.breakdown.liquidity.normalized_score =
         MathMax(
            0.0,
            MathMin(
               1.0,
               normalized_score));

      result.breakdown.liquidity.raw_score =
         result.breakdown.liquidity.normalized_score;

      result.breakdown.liquidity.weighted_score =
         result.breakdown.liquidity.normalized_score*
         result.breakdown.liquidity.weight;

      result.breakdown.liquidity.accepted =
         evidence.confirmed &&
         !evidence.contradictory;

      result.breakdown.liquidity.contradictory =
         evidence.contradictory;

      // REM-P11-001 fix: a contradictory liquidity event can now independently veto,
      // gated by liquidity_has_veto_authority, mirroring ScoreStructure()'s own
      // evidence.hard_veto && structure_has_veto_authority pattern. Previously this was
      // unconditionally false, so a contradictory liquidity event never blocked a setup
      // whose other three components' combined score cleared the confirmation threshold.
      result.breakdown.liquidity.hard_veto =
         result.breakdown.liquidity.contradictory &&
         m_config.liquidity_has_veto_authority;

      result.breakdown.liquidity.explanation =
         StringFormat(
            "Liquidity direction=%s event=%s structure_confirmed=%s age=%d.",
            FTSConfirmationEvidenceDirectionToString(
               result.breakdown.liquidity.direction),
            FTSLiquidityEventTypeToString(
               evidence.event_type),
            evidence.structure_confirmed ?
               "true" :
               "false",
            evidence.evidence_age_bars);

      if(result.breakdown.liquidity.contradictory)
        {
         result.breakdown.liquidity.penalty =
            m_config.contradiction_penalty;

         // REM-P11-001 fix: propagate the component's own computed hard_veto (previously
         // hardcoded false here, which silently prevented result.hard_veto_count from ever
         // reflecting a contradictory liquidity event no matter what the breakdown field said).
         if(!AppendRejection(
               result,
               FTS_CONFIRMATION_REJECTION_LIQUIDITY_CONTRADICTION,
               FTS_CONFIRMATION_COMPONENT_LIQUIDITY,
               "Liquidity evidence is directionally contradictory.",
               result.breakdown.liquidity.penalty,
               result.breakdown.liquidity.hard_veto,
               error_message))
            return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Score Order Block evidence.                                     |
   //+------------------------------------------------------------------+
   bool ScoreOrderBlock(
      SFTSConfirmationScoringInput   &record_input,
      SFTSConfirmationResult         &result,
      string                         &error_message)
     {
      InitializeComponent(
         result.breakdown.order_block,
         FTS_CONFIRMATION_COMPONENT_ORDER_BLOCK,
         m_config.order_block_weight,
         m_config.require_order_block);

      error_message =
         "";

      if(!record_input.order_block_supplied)
        {
         result.breakdown.order_block.explanation =
            "Order Block evidence is unavailable.";

         if(result.breakdown.order_block.required)
           {
            if(!AppendRejection(
                  result,
                  FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_MISSING,
                  FTS_CONFIRMATION_COMPONENT_ORDER_BLOCK,
                  "Required Order Block evidence is unavailable.",
                  0.0,
                  false,
                  error_message))
               return(false);
           }

         return(true);
        }

      result.breakdown.order_block.available =
         true;

      SFTSConfirmationOrderBlockEvidence evidence =
         record_input.order_block;

      if(evidence.bullish)
         result.breakdown.order_block.direction =
            FTS_CONFIRMATION_EVIDENCE_BULLISH;
      else if(evidence.bearish)
         result.breakdown.order_block.direction =
            FTS_CONFIRMATION_EVIDENCE_BEARISH;
      else
         result.breakdown.order_block.direction =
            FTS_CONFIRMATION_EVIDENCE_NONE;

      if(evidence.terminal &&
         m_config.reject_terminal_order_blocks)
        {
         result.breakdown.order_block.contradictory =
            true;

         result.breakdown.order_block.penalty =
            m_config.contradiction_penalty;

         result.breakdown.order_block.explanation =
            "Selected Order Block is terminal.";

         if(!AppendRejection(
               result,
               FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_TERMINAL,
               FTS_CONFIRMATION_COMPONENT_ORDER_BLOCK,
               "Selected Order Block is terminal and cannot support confirmation.",
               result.breakdown.order_block.penalty,
               false,
               error_message))
            return(false);

         return(true);
        }

      if(!evidence.targetable ||
         !evidence.accepted)
        {
         result.breakdown.order_block.contradictory =
            true;

         result.breakdown.order_block.penalty =
            m_config.contradiction_penalty;

         result.breakdown.order_block.explanation =
            "Selected Order Block is not accepted or targetable.";

         if(!AppendRejection(
               result,
               FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_INVALID,
               FTS_CONFIRMATION_COMPONENT_ORDER_BLOCK,
               "Selected Order Block is not accepted for downstream analysis.",
               result.breakdown.order_block.penalty,
               false,
               error_message))
            return(false);

         return(true);
        }

      double normalized_score =
         evidence.score/
         FTS_ORDER_BLOCK_SCORE_MAX;

      if(evidence.untouched)
         normalized_score +=
            0.10;

      if(evidence.scope ==
         FTS_ORDER_BLOCK_EXTERNAL)
         normalized_score +=
            0.05;

      if(evidence.structure_confirmed)
         normalized_score +=
            0.05;

      if(evidence.liquidity_confirmed)
         normalized_score +=
            0.05;

      if(evidence.displacement_confirmed)
         normalized_score +=
            0.05;

      const double mitigation_factor =
         1.0-
         MathMin(
            1.0,
            evidence.mitigation_percent/
            100.0);

      normalized_score *=
         MathMax(
            0.0,
            mitigation_factor);

      result.breakdown.order_block.normalized_score =
         MathMax(
            0.0,
            MathMin(
               1.0,
               normalized_score));

      result.breakdown.order_block.raw_score =
         result.breakdown.order_block.normalized_score;

      result.breakdown.order_block.weighted_score =
         result.breakdown.order_block.normalized_score*
         result.breakdown.order_block.weight;

      result.breakdown.order_block.accepted =
         true;

      result.breakdown.order_block.contradictory =
         evidence.contradictory;

      // REM-P11-001 fix: mirrors the ScoreLiquidity() fix above.
      result.breakdown.order_block.hard_veto =
         result.breakdown.order_block.contradictory &&
         m_config.order_block_has_veto_authority;

      result.breakdown.order_block.explanation =
         StringFormat(
            "Order Block direction=%s score=%.2f mitigation=%.2f targetable=%s accepted=%s.",
            FTSConfirmationEvidenceDirectionToString(
               result.breakdown.order_block.direction),
            evidence.score,
            evidence.mitigation_percent,
            evidence.targetable ?
               "true" :
               "false",
            evidence.accepted ?
               "true" :
               "false");

      if(result.breakdown.order_block.contradictory)
        {
         result.breakdown.order_block.penalty =
            m_config.contradiction_penalty;

         // REM-P11-001 fix: propagate the component's own computed hard_veto (see the matching
         // ScoreLiquidity() fix above for the full rationale).
         if(!AppendRejection(
               result,
               FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_INVALID,
               FTS_CONFIRMATION_COMPONENT_ORDER_BLOCK,
               "Selected Order Block evidence is contradictory.",
               result.breakdown.order_block.penalty,
               result.breakdown.order_block.hard_veto,
               error_message))
            return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Score multi-timeframe alignment.                                |
   //+------------------------------------------------------------------+
   bool ScoreTimeframeAlignment(
      SFTSConfirmationScoringInput   &record_input,
      SFTSConfirmationResult         &result,
      string                         &error_message)
     {
      InitializeComponent(
         result.breakdown.timeframe_alignment,
         FTS_CONFIRMATION_COMPONENT_TIMEFRAME_ALIGNMENT,
         m_config.timeframe_alignment_weight,
         m_config.require_timeframe_alignment);

      error_message =
         "";

      if(!record_input.timeframe_alignment_supplied)
        {
         result.breakdown.timeframe_alignment.explanation =
            "Timeframe alignment evidence is unavailable.";

         if(result.breakdown.timeframe_alignment.required)
           {
            if(!AppendRejection(
                  result,
                  FTS_CONFIRMATION_REJECTION_TIMEFRAME_MISALIGNMENT,
                  FTS_CONFIRMATION_COMPONENT_TIMEFRAME_ALIGNMENT,
                  "Required multi-timeframe alignment evidence is unavailable.",
                  0.0,
                  false,
                  error_message))
               return(false);
           }

         return(true);
        }

      result.breakdown.timeframe_alignment.available =
         true;

      SFTSConfirmationTimeframeAlignment alignment =
         record_input.timeframe_alignment;

      result.breakdown.timeframe_alignment.direction =
         alignment.dominant_direction;

      result.breakdown.timeframe_alignment.normalized_score =
         MathMax(
            0.0,
            MathMin(
               1.0,
               alignment.alignment_score));

      result.breakdown.timeframe_alignment.raw_score =
         result.breakdown.timeframe_alignment.normalized_score;

      result.breakdown.timeframe_alignment.weighted_score =
         result.breakdown.timeframe_alignment.normalized_score*
         result.breakdown.timeframe_alignment.weight;

      result.breakdown.timeframe_alignment.accepted =
         alignment.alignment !=
            FTS_CONFIRMATION_ALIGNMENT_UNKNOWN &&
         alignment.alignment !=
            FTS_CONFIRMATION_ALIGNMENT_CONTRADICTORY;

      result.breakdown.timeframe_alignment.contradictory =
         alignment.alignment ==
            FTS_CONFIRMATION_ALIGNMENT_CONTRADICTORY ||
         (m_config.reject_excessive_contradictions &&
          alignment.contradiction_count >
             m_config.maximum_timeframe_contradictions);

      // REM-P11-001 fix: mirrors the ScoreLiquidity() fix above.
      result.breakdown.timeframe_alignment.hard_veto =
         result.breakdown.timeframe_alignment.contradictory &&
         m_config.timeframe_alignment_has_veto_authority;

      result.breakdown.timeframe_alignment.explanation =
         StringFormat(
            "Alignment=%s dominant=%s score=%.4f contradictions=%d.",
            FTSConfirmationAlignmentToString(
               alignment.alignment),
            FTSConfirmationEvidenceDirectionToString(
               alignment.dominant_direction),
            alignment.alignment_score,
            alignment.contradiction_count);

      if(result.breakdown.timeframe_alignment.contradictory)
        {
         result.breakdown.timeframe_alignment.penalty =
            m_config.contradiction_penalty;

         // REM-P11-001 fix: propagate the component's own computed hard_veto (see the matching
         // ScoreLiquidity() fix above for the full rationale).
         if(!AppendRejection(
               result,
               alignment.contradiction_count >
                  m_config.maximum_timeframe_contradictions ?
               FTS_CONFIRMATION_REJECTION_TOO_MANY_CONTRADICTIONS :
               FTS_CONFIRMATION_REJECTION_TIMEFRAME_MISALIGNMENT,
               FTS_CONFIRMATION_COMPONENT_TIMEFRAME_ALIGNMENT,
               "Multi-timeframe alignment is contradictory.",
               result.breakdown.timeframe_alignment.penalty,
               result.breakdown.timeframe_alignment.hard_veto,
               error_message))
            return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Determine whether two directional components conflict.          |
   //+------------------------------------------------------------------+
   bool DirectionsConflict(
      const ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION first,
      const ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION second)
     {
      return(
         (first ==
             FTS_CONFIRMATION_EVIDENCE_BULLISH &&
          second ==
             FTS_CONFIRMATION_EVIDENCE_BEARISH) ||
         (first ==
             FTS_CONFIRMATION_EVIDENCE_BEARISH &&
          second ==
             FTS_CONFIRMATION_EVIDENCE_BULLISH));
     }

   //+------------------------------------------------------------------+
   //| Count cross-component directional contradictions.              |
   //+------------------------------------------------------------------+
   int CountCrossComponentContradictions(
      SFTSConfirmationResult &result)
     {
      ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION directions[4];

      directions[0] =
         result.breakdown.structure.direction;

      directions[1] =
         result.breakdown.liquidity.direction;

      directions[2] =
         result.breakdown.order_block.direction;

      directions[3] =
         result.breakdown.timeframe_alignment.direction;

      bool available[4];

      available[0] =
         result.breakdown.structure.available;

      available[1] =
         result.breakdown.liquidity.available;

      available[2] =
         result.breakdown.order_block.available;

      available[3] =
         result.breakdown.timeframe_alignment.available;

      int contradiction_count =
         0;

      for(int i = 0;
          i < 4;
          i++)
        {
         if(!available[i])
            continue;

         for(int j =
               i+1;
             j < 4;
             j++)
           {
            if(!available[j])
               continue;

            if(DirectionsConflict(
                  directions[i],
                  directions[j]))
               contradiction_count++;
           }
        }

      return(contradiction_count);
     }

   //+------------------------------------------------------------------+
   //| Build aggregate contradiction component.                        |
   //+------------------------------------------------------------------+
   bool ScoreContradictions(
      SFTSConfirmationResult &result,
      string                 &error_message)
     {
      InitializeComponent(
         result.breakdown.contradiction,
         FTS_CONFIRMATION_COMPONENT_CONTRADICTION,
         0.0,
         false);

      error_message =
         "";

      result.breakdown.contradiction.available =
         true;

      const int cross_contradictions =
         CountCrossComponentContradictions(
            result);

      int explicit_contradictions =
         0;

      if(result.breakdown.structure.contradictory)
         explicit_contradictions++;

      if(result.breakdown.liquidity.contradictory)
         explicit_contradictions++;

      if(result.breakdown.order_block.contradictory)
         explicit_contradictions++;

      if(result.breakdown.timeframe_alignment.contradictory)
         explicit_contradictions++;

      const int total_contradictions =
         cross_contradictions+
         explicit_contradictions;

      result.breakdown.contradiction.direction =
         total_contradictions > 0 ?
         FTS_CONFIRMATION_EVIDENCE_CONTRADICTORY :
         FTS_CONFIRMATION_EVIDENCE_NEUTRAL;

      result.breakdown.contradiction.raw_score =
         0.0;

      result.breakdown.contradiction.normalized_score =
         0.0;

      result.breakdown.contradiction.weighted_score =
         0.0;

      result.breakdown.contradiction.accepted =
         total_contradictions == 0;

      result.breakdown.contradiction.contradictory =
         total_contradictions > 0;

      result.breakdown.contradiction.hard_veto =
         result.breakdown.structure.hard_veto;

      result.breakdown.contradiction.penalty =
         total_contradictions > 0 ?
         MathMin(
            FTS_CONFIRMATION_SCORE_MAX,
            m_config.contradiction_penalty*
            (double)total_contradictions) :
         0.0;

      result.breakdown.contradiction.explanation =
         StringFormat(
            "Cross-result.breakdown.contradiction contradictions=%d explicit contradictions=%d total=%d.",
            cross_contradictions,
            explicit_contradictions,
            total_contradictions);

      if(m_config.reject_excessive_contradictions &&
         total_contradictions >
            m_config.maximum_timeframe_contradictions)
        {
         if(!AppendRejection(
               result,
               FTS_CONFIRMATION_REJECTION_TOO_MANY_CONTRADICTIONS,
               FTS_CONFIRMATION_COMPONENT_CONTRADICTION,
               StringFormat(
                  "Confirmation evidence contains %d contradictions, exceeding maximum %d.",
                  total_contradictions,
                  m_config.maximum_timeframe_contradictions),
               result.breakdown.contradiction.penalty,
               false,
               error_message))
            return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Accumulate directional evidence totals.                         |
   //+------------------------------------------------------------------+
   void AccumulateDirectionalScore(
      SFTSConfirmationComponentScore &component,
      SFTSConfirmationScoreBreakdown &breakdown)
     {
      if(!component.available)
         return;

      if(component.direction ==
         FTS_CONFIRMATION_EVIDENCE_BULLISH)
        {
         breakdown.bullish_evidence_score +=
            component.weighted_score;

         return;
        }

      if(component.direction ==
         FTS_CONFIRMATION_EVIDENCE_BEARISH)
        {
         breakdown.bearish_evidence_score +=
            component.weighted_score;

         return;
        }

      if(component.direction ==
         FTS_CONFIRMATION_EVIDENCE_NEUTRAL)
        {
         breakdown.neutral_evidence_score +=
            component.weighted_score;
        }
     }

   //+------------------------------------------------------------------+
   //| Finalize score arithmetic.                                      |
   //+------------------------------------------------------------------+
   void FinalizeBreakdown(
      SFTSConfirmationResult &result)
     {
      result.breakdown.bullish_evidence_score =
         0.0;

      result.breakdown.bearish_evidence_score =
         0.0;

      result.breakdown.neutral_evidence_score =
         0.0;

      AccumulateDirectionalScore(
         result.breakdown.structure,
         result.breakdown);

      AccumulateDirectionalScore(
         result.breakdown.liquidity,
         result.breakdown);

      AccumulateDirectionalScore(
         result.breakdown.order_block,
         result.breakdown);

      AccumulateDirectionalScore(
         result.breakdown.timeframe_alignment,
         result.breakdown);

      result.breakdown.positive_score =
         result.breakdown.structure.weighted_score+
         result.breakdown.liquidity.weighted_score+
         result.breakdown.order_block.weighted_score+
         result.breakdown.timeframe_alignment.weighted_score;

      result.breakdown.total_penalty =
         result.breakdown.structure.penalty+
         result.breakdown.liquidity.penalty+
         result.breakdown.order_block.penalty+
         result.breakdown.timeframe_alignment.penalty+
         result.breakdown.contradiction.penalty;

      result.breakdown.raw_score =
         result.breakdown.positive_score-
         result.breakdown.total_penalty;

      result.breakdown.final_score =
         ClampScore(
            result.breakdown.raw_score);

      result.breakdown.directional_advantage =
         MathAbs(
            result.breakdown.bullish_evidence_score-
            result.breakdown.bearish_evidence_score);

      result.breakdown.hard_veto =
         result.breakdown.structure.hard_veto ||
         result.breakdown.liquidity.hard_veto ||
         result.breakdown.order_block.hard_veto ||
         result.breakdown.timeframe_alignment.hard_veto ||
         result.breakdown.contradiction.hard_veto;

      result.breakdown.valid =
         true;
     }

   //+------------------------------------------------------------------+
   //| Resolve final classification and safety rejections.             |
   //+------------------------------------------------------------------+
   bool ResolveFinalDecision(
      SFTSConfirmationResult &result,
      string                 &error_message)
     {
      error_message =
         "";

      result.score =
         result.breakdown.final_score;

      result.threshold =
         m_config.confirmation_threshold;

      result.bullish_score =
         result.breakdown.bullish_evidence_score;

      result.bearish_score =
         result.breakdown.bearish_evidence_score;

      result.directional_advantage =
         result.breakdown.directional_advantage;

      result.threshold_passed =
         result.score >=
         result.threshold;

      result.structural_veto =
         result.breakdown.structure.hard_veto;

      const double directional_difference =
         MathAbs(
            result.bullish_score-
            result.bearish_score);

      const double directional_total =
         result.bullish_score+
         result.bearish_score;

      const double tie_percentage =
         directional_total > 0.000001 ?
         100.0*
         directional_difference/
         directional_total :
         0.0;

      bool directional_tie =
         directional_total <= 0.000001 ||
         tie_percentage <=
            m_config.neutrality_tolerance;

      if(result.structural_veto)
        {
         result.direction =
            FTS_CONFIRMATION_REJECTED;

         result.rejected =
            true;

         result.buy_confirmed =
            false;

         result.sell_confirmed =
            false;

         result.neutral =
            false;
        }
      else if(result.rejection_count > 0 &&
              result.hard_veto_count > 0)
        {
         result.direction =
            FTS_CONFIRMATION_REJECTED;

         result.rejected =
            true;

         result.buy_confirmed =
            false;

         result.sell_confirmed =
            false;

         result.neutral =
            false;
        }
      else if(directional_tie &&
              m_config.reject_directional_ties)
        {
         if(!AppendRejection(
               result,
               FTS_CONFIRMATION_REJECTION_DIRECTIONAL_TIE,
               FTS_CONFIRMATION_COMPONENT_FINAL,
               "Bullish and bearish evidence are materially tied.",
               0.0,
               false,
               error_message))
            return(false);

         result.direction =
            FTS_CONFIRMATION_NEUTRAL;

         result.neutral =
            true;

         result.buy_confirmed =
            false;

         result.sell_confirmed =
            false;

         result.rejected =
            false;
        }
      else if(result.directional_advantage <
              m_config.minimum_directional_advantage)
        {
         if(!AppendRejection(
               result,
               FTS_CONFIRMATION_REJECTION_DIRECTIONAL_ADVANTAGE_LOW,
               FTS_CONFIRMATION_COMPONENT_FINAL,
               StringFormat(
                  "Directional advantage %.2f is below minimum %.2f.",
                  result.directional_advantage,
                  m_config.minimum_directional_advantage),
               0.0,
               false,
               error_message))
            return(false);

         result.direction =
            FTS_CONFIRMATION_NEUTRAL;

         result.neutral =
            true;

         result.buy_confirmed =
            false;

         result.sell_confirmed =
            false;

         result.rejected =
            false;
        }
      else if(!result.threshold_passed)
        {
         if(!AppendRejection(
               result,
               FTS_CONFIRMATION_REJECTION_SCORE_BELOW_THRESHOLD,
               FTS_CONFIRMATION_COMPONENT_FINAL,
               StringFormat(
                  "Confirmation score %.2f is below threshold %.2f.",
                  result.score,
                  result.threshold),
               0.0,
               false,
               error_message))
            return(false);

         result.direction =
            FTS_CONFIRMATION_REJECTED;

         result.rejected =
            true;

         result.buy_confirmed =
            false;

         result.sell_confirmed =
            false;

         result.neutral =
            false;
        }
      else if(result.bullish_score >
              result.bearish_score)
        {
         if(!m_config.enable_buy_confirmations)
           {
            if(!AppendRejection(
                  result,
                  FTS_CONFIRMATION_REJECTION_INTERNAL_ERROR,
                  FTS_CONFIRMATION_COMPONENT_FINAL,
                  "BUY confirmations are disabled by configuration.",
                  0.0,
                  false,
                  error_message))
               return(false);

            result.direction =
               FTS_CONFIRMATION_REJECTED;

            result.rejected =
               true;

            result.buy_confirmed =
               false;

            result.sell_confirmed =
               false;

            result.neutral =
               false;
           }
         else
           {
            result.direction =
               FTS_CONFIRMATION_BUY;

            result.buy_confirmed =
               true;

            result.sell_confirmed =
               false;

            result.neutral =
               false;

            result.rejected =
               false;
           }
        }
      else
        {
         if(!m_config.enable_sell_confirmations)
           {
            if(!AppendRejection(
                  result,
                  FTS_CONFIRMATION_REJECTION_INTERNAL_ERROR,
                  FTS_CONFIRMATION_COMPONENT_FINAL,
                  "SELL confirmations are disabled by configuration.",
                  0.0,
                  false,
                  error_message))
               return(false);

            result.direction =
               FTS_CONFIRMATION_REJECTED;

            result.rejected =
               true;

            result.buy_confirmed =
               false;

            result.sell_confirmed =
               false;

            result.neutral =
               false;
           }
         else
           {
            result.direction =
               FTS_CONFIRMATION_SELL;

            result.buy_confirmed =
               false;

            result.sell_confirmed =
               true;

            result.neutral =
               false;

            result.rejected =
               false;
           }
        }

      result.confirmation_valid =
         !result.structural_veto &&
         !result.rejected &&
         result.threshold_passed &&
         (result.buy_confirmed ||
          result.sell_confirmed);

      result.confidence =
         FTSResolveConfirmationConfidence(
            result.score,
            m_config,
            result.rejected);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build human-readable final summary.                             |
   //+------------------------------------------------------------------+
   string BuildSummary(
      SFTSConfirmationResult &result)
     {
      return(
         StringFormat(
            "direction=%s confidence=%s score=%.2f threshold=%.2f "
            "bullish=%.2f bearish=%.2f advantage=%.2f "
            "structure=%.2f liquidity=%.2f order_block=%.2f "
            "timeframes=%.2f penalties=%.2f rejections=%d vetoes=%d "
            "actionable=%s",
            FTSConfirmationDirectionToString(
               result.direction),
            FTSConfirmationConfidenceToString(
               result.confidence),
            result.score,
            result.threshold,
            result.bullish_score,
            result.bearish_score,
            result.directional_advantage,
            result.breakdown.structure.weighted_score,
            result.breakdown.liquidity.weighted_score,
            result.breakdown.order_block.weighted_score,
            result.breakdown.timeframe_alignment.weighted_score,
            result.breakdown.total_penalty,
            result.rejection_count,
            result.hard_veto_count,
            result.IsActionable() ?
               "true" :
               "false"));
     }

   //+------------------------------------------------------------------+
   //| Resolve latest evidence timestamp.                              |
   //+------------------------------------------------------------------+
   datetime ResolveEvidenceTime(
      SFTSConfirmationScoringInput &record_input)
     {
      datetime latest_time =
         0;

      if(record_input.structure_supplied &&
         record_input.structure.evidence_time >
            latest_time)
         latest_time =
            record_input.structure.evidence_time;

      if(record_input.liquidity_supplied &&
         record_input.liquidity.evidence_time >
            latest_time)
         latest_time =
            record_input.liquidity.evidence_time;

      if(record_input.order_block_supplied &&
         record_input.order_block.evidence_time >
            latest_time)
         latest_time =
            record_input.order_block.evidence_time;

      if(record_input.timeframe_alignment_supplied)
        {
         for(int i = 0;
             i <
                record_input.timeframe_alignment.configured_count;
             i++)
           {
            if(record_input.timeframe_alignment.evidence[i].available &&
               record_input.timeframe_alignment.evidence[i].evidence_time >
                  latest_time)
               latest_time =
                  record_input.timeframe_alignment.evidence[i].evidence_time;
           }
        }

      if(latest_time <= 0)
         latest_time =
            record_input.reference_time;

      return(latest_time);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSConfirmationScoringEngine()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_next_confirmation_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize scoring engine.                                      |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      const ENUM_TIMEFRAMES           timeframe,
      SFTSConfirmationEngineConfig   &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Confirmation Scoring Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Confirmation Scoring Engine symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Confirmation Scoring Engine timeframe is invalid.";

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

      m_next_confirmation_id =
         1;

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

      m_timeframe =
         PERIOD_CURRENT;

      m_next_confirmation_id =
         1;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Score complete confirmation evidence.                           |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSConfirmationScoringInput            &record_input,
      SFTSConfirmationScoringOperationResult  &operation_result,
      string                                  &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      operation_result.evaluation_time =
         SafeCurrentTime();

      if(!ValidateState(
            error_message))
        {
         operation_result.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateConfirmationScoringInput(
            record_input,
            error_message))
        {
         operation_result.error_message =
            error_message;

         return(false);
        }

      if(record_input.symbol !=
         m_symbol)
        {
         error_message =
            "Confirmation scoring input symbol does not match the engine.";

         operation_result.error_message =
            error_message;

         return(false);
        }

      if(record_input.timeframe !=
         m_timeframe)
        {
         error_message =
            "Confirmation scoring input timeframe does not match the engine.";

         operation_result.error_message =
            error_message;

         return(false);
        }

      // Part 6G context is an execution-time scoring prerequisite, not an
      // evidence-collection prerequisite. The collector builds and validates
      // the four market-evidence components before the orchestrator injects
      // the already-bound committed context. Validate that context here,
      // immediately before any score is calculated.
      if(!record_input.context_supplied)
        {
         error_message =
            "Committed Part 6G context was not supplied to Confirmation scoring.";

         operation_result.error_message =
            error_message;

         return(false);
        }

      string context_error =
         "";

      if(!record_input.context_evidence.Validate(
            context_error))
        {
         error_message =
            StringFormat(
               "Confirmation scoring context evidence is invalid: %s",
               context_error);

         operation_result.error_message =
            error_message;

         return(false);
        }

      // Part 6G is the canonical owner of the Confirmation cycle identity.
      // First validate the committed context against this engine. Only after
      // that validation may the mutable scoring input be normalized to the
      // committed symbol, timeframe, and closed-bar time.
      if(record_input.context_evidence.symbol !=
            m_symbol)
        {
         error_message =
            StringFormat(
               "Confirmation committed context symbol does not match the engine. "
               "context_symbol=%s | engine_symbol=%s",
               record_input.context_evidence.symbol,
               m_symbol);

         operation_result.error_message =
            error_message;

         return(false);
        }

      if(record_input.context_evidence.timeframe !=
            m_timeframe)
        {
         error_message =
            StringFormat(
               "Confirmation committed context timeframe does not match the engine. "
               "context_timeframe=%s | engine_timeframe=%s",
               EnumToString(record_input.context_evidence.timeframe),
               EnumToString(m_timeframe));

         operation_result.error_message =
            error_message;

         return(false);
        }

      const string original_scoring_symbol =
         record_input.symbol;

      const ENUM_TIMEFRAMES original_scoring_timeframe =
         record_input.timeframe;

      const datetime original_scoring_reference_time =
         record_input.reference_time;

      record_input.symbol =
         record_input.context_evidence.symbol;

      record_input.timeframe =
         record_input.context_evidence.timeframe;

      record_input.reference_time =
         record_input.context_evidence.closed_bar_time;

      if(original_scoring_symbol !=
            record_input.symbol ||
         original_scoring_timeframe !=
            record_input.timeframe ||
         original_scoring_reference_time !=
            record_input.reference_time)
        {
         Print(
            StringFormat(
               "[Failure_To_Success] Confirmation scoring identity normalized "
               "| original_symbol=%s | canonical_symbol=%s "
               "| original_timeframe=%s | canonical_timeframe=%s "
               "| original_reference=%s | canonical_reference=%s",
               original_scoring_symbol,
               record_input.symbol,
               EnumToString(original_scoring_timeframe),
               EnumToString(record_input.timeframe),
               TimeToString(
                  original_scoring_reference_time,
                  TIME_DATE|TIME_SECONDS),
               TimeToString(
                  record_input.reference_time,
                  TIME_DATE|TIME_SECONDS)));
        }

      operation_result.input_valid =
         true;

      operation_result.supplied_component_count =
         (record_input.structure_supplied ? 1 : 0)+
         (record_input.liquidity_supplied ? 1 : 0)+
         (record_input.order_block_supplied ? 1 : 0)+
         (record_input.timeframe_alignment_supplied ? 1 : 0);

      operation_result.confirmation.Reset();

      if(m_next_confirmation_id == 0)
        {
         error_message =
            "Confirmation identifier overflow.";

         operation_result.error_message =
            error_message;

         return(false);
        }

      operation_result.confirmation.confirmation_id =
         m_next_confirmation_id;

      m_next_confirmation_id++;

      operation_result.confirmation.symbol =
         m_symbol;

      operation_result.confirmation.timeframe =
         m_timeframe;

      operation_result.confirmation.engine_state =
         FTS_CONFIRMATION_STATE_RUNNING;

      operation_result.confirmation.evaluation_time =
         operation_result.evaluation_time;

      operation_result.confirmation.evidence_time =
         ResolveEvidenceTime(
            record_input);

      operation_result.confirmation.threshold =
         m_config.confirmation_threshold;

      operation_result.confirmation.context_evidence =
         record_input.context_evidence;

      if(record_input.structure_supplied)
         operation_result.confirmation.structure_evidence =
            record_input.structure;

      if(record_input.liquidity_supplied)
         operation_result.confirmation.liquidity_evidence =
            record_input.liquidity;

      if(record_input.liquidity_context_supplied)
         operation_result.confirmation.liquidity_context_evidence =
            record_input.liquidity_context;

      if(record_input.order_block_supplied)
        {
         operation_result.confirmation.order_block_evidence =
            record_input.order_block;

         // D12/Entry-provenance fix: the Order Block evidence's analytical-
         // PASS identity must reflect the CURRENT confirmation cycle (the same
         // pass as the Part 6G context assembled just above), not the frozen
         // cycle in which the Order Block's lifecycle event was originally
         // committed. The immutable "which Order Block / which transition"
         // identity is carried separately by order_block_id / order_block_
         // event_id / order_block_event_fingerprint (the lifecycle fingerprint
         // does NOT encode analysis_cycle_id), and the commit cycle remains
         // recorded on the committed event itself. Order Block evidence and
         // context are built from the same freshly-copied record_input in this
         // one pass, so they belong to the same cycle by construction. Without
         // this, the Entry Engine's order_block-vs-context identity equality
         // (Entry/FTS_EntryEngine.mqh:2459) is structurally unsatisfiable for
         // any revisit entry -- an Order Block always commits in an earlier
         // cycle than the bar on which price returns to it -- which blocked
         // every actionable confirmation from ever becoming a trade.
         operation_result.confirmation.order_block_evidence.analysis_cycle_id =
            record_input.context_evidence.analysis_cycle_id;
         operation_result.confirmation.order_block_evidence.snapshot_generation =
            record_input.context_evidence.snapshot_generation;
        }

      if(record_input.timeframe_alignment_supplied)
         operation_result.confirmation.timeframe_alignment =
            record_input.timeframe_alignment;

      if(!ScoreStructure(
            record_input,
            operation_result.confirmation,
            error_message))
        {
         operation_result.error_message =
            error_message;

         return(false);
        }

      if(!ScoreLiquidity(
            record_input,
            operation_result.confirmation,
            error_message))
        {
         operation_result.error_message =
            error_message;

         return(false);
        }

      if(!ScoreOrderBlock(
            record_input,
            operation_result.confirmation,
            error_message))
        {
         operation_result.error_message =
            error_message;

         return(false);
        }

      if(!ScoreTimeframeAlignment(
            record_input,
            operation_result.confirmation,
            error_message))
        {
         operation_result.error_message =
            error_message;

         return(false);
        }

      if(!ScoreContradictions(
            operation_result.confirmation,
            error_message))
        {
         operation_result.error_message =
            error_message;

         return(false);
        }

      // A rejected collection is a completed NO TRADE decision, never permission
      // to score stale/absent evidence or revive an earlier actionable result.
      if(record_input.policy_rejection!=FTS_CONFIRMATION_REJECTION_NONE)
        {
         if(!AppendRejection(operation_result.confirmation,
               record_input.policy_rejection,FTS_CONFIRMATION_COMPONENT_FINAL,
               record_input.policy_message,0.0,true,error_message))
           {
            operation_result.error_message=error_message;
            return(false);
           }
        }

      FinalizeBreakdown(
         operation_result.confirmation);

      if(!ResolveFinalDecision(
            operation_result.confirmation,
            error_message))
        {
         operation_result.error_message =
            error_message;

         return(false);
        }

      // Valid market context can oppose the scored direction. This is a
      // completed rejection; malformed context was already rejected above.
      if(!operation_result.confirmation.context_evidence.DirectionallyCompatible(
            operation_result.confirmation.direction))
        {
         if(!AppendRejection(operation_result.confirmation,
               FTS_CONFIRMATION_REJECTION_CONTEXT_CONTRADICTION,
               FTS_CONFIRMATION_COMPONENT_FINAL,
               "Scored direction conflicts with the selected active FVG direction.",
               0.0,true,error_message) ||
            !ResolveFinalDecision(operation_result.confirmation,error_message))
           {
            operation_result.error_message=error_message;
            return(false);
           }
        }

      operation_result.confirmation.summary =
         BuildSummary(
            operation_result.confirmation);

      operation_result.confirmation.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateConfirmationResult(
            operation_result.confirmation,
            validation_error))
        {
         operation_result.confirmation.valid =
            false;

         operation_result.confirmation.error_message =
            validation_error;

         operation_result.error_message =
            validation_error;

         error_message=validation_error;

         return(false);
        }

      operation_result.accepted_component_count =
         (operation_result.confirmation.breakdown.structure.accepted ? 1 : 0)+
         (operation_result.confirmation.breakdown.liquidity.accepted ? 1 : 0)+
         (operation_result.confirmation.breakdown.order_block.accepted ? 1 : 0)+
         (operation_result.confirmation.breakdown.timeframe_alignment.accepted ? 1 : 0);

      operation_result.contradictory_component_count =
         (operation_result.confirmation.breakdown.structure.contradictory ? 1 : 0)+
         (operation_result.confirmation.breakdown.liquidity.contradictory ? 1 : 0)+
         (operation_result.confirmation.breakdown.order_block.contradictory ? 1 : 0)+
         (operation_result.confirmation.breakdown.timeframe_alignment.contradictory ? 1 : 0)+
         (operation_result.confirmation.breakdown.contradiction.contradictory ? 1 : 0);

      operation_result.missing_required_component_count =
         ((!record_input.structure_supplied &&
           m_config.require_structure) ? 1 : 0)+
         ((!record_input.liquidity_supplied &&
           m_config.require_liquidity) ? 1 : 0)+
         ((!record_input.order_block_supplied &&
           m_config.require_order_block) ? 1 : 0)+
         ((!record_input.timeframe_alignment_supplied &&
           m_config.require_timeframe_alignment) ? 1 : 0);

      operation_result.hard_veto_count =
         operation_result.confirmation.hard_veto_count;

      operation_result.rejection_count =
         operation_result.confirmation.rejection_count;

      operation_result.succeeded =
         true;

      operation_result.valid =
         true;

      string operation_error =
         "";

      if(!FTSValidateConfirmationScoringOperationResult(
            operation_result,
            operation_error))
        {
         operation_result.succeeded =
            false;

         operation_result.valid =
            false;

         operation_result.error_message =
            operation_error;

         error_message =
            operation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate direct evidence contracts.                             |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSConfirmationStructureEvidence       &structure,
      SFTSConfirmationLiquidityEvidence       &liquidity,
      SFTSConfirmationOrderBlockEvidence      &order_block,
      SFTSConfirmationTimeframeAlignment      &timeframe_alignment,
      const datetime                           reference_time,
      SFTSConfirmationScoringOperationResult  &operation_result,
      string                                  &error_message)
     {
      SFTSConfirmationScoringInput record_input;
      record_input.Reset();

      record_input.symbol =
         m_symbol;

      record_input.timeframe =
         m_timeframe;

      record_input.reference_time =
         reference_time;

      record_input.structure =
         structure;

      record_input.liquidity =
         liquidity;

      record_input.order_block =
         order_block;

      record_input.timeframe_alignment =
         timeframe_alignment;

      record_input.structure_supplied =
         structure.valid;

      record_input.liquidity_supplied =
         liquidity.valid;

      record_input.order_block_supplied =
         order_block.valid;

      record_input.timeframe_alignment_supplied =
         timeframe_alignment.valid;

      record_input.valid =
         true;

      return(
         Evaluate(
            record_input,
            operation_result,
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
   //| Return configured timeframe.                                    |
   //+------------------------------------------------------------------+
   ENUM_TIMEFRAMES Timeframe()
     {
      return(m_timeframe);
     }

   //+------------------------------------------------------------------+
   //| Return next confirmation ID.                                    |
   //+------------------------------------------------------------------+
   ulong NextConfirmationId()
     {
      return(m_next_confirmation_id);
     }
  };
  
  //+------------------------------------------------------------------+
//| Order Block selection policy for confirmation evidence.          |
//+------------------------------------------------------------------+
enum ENUM_FTS_CONFIRMATION_ORDER_BLOCK_SELECTION
  {
   FTS_CONFIRMATION_ORDER_BLOCK_SELECT_STRONGEST = 0,
   FTS_CONFIRMATION_ORDER_BLOCK_SELECT_NEAREST
  };

//+------------------------------------------------------------------+
//| Complete evidence-collection operation result.                   |
//+------------------------------------------------------------------+
struct SFTSConfirmationEvidenceCollectionResult
  {
   ENUM_FTS_CONFIRMATION_REJECTION_REASON policy_rejection;
   SFTSConfirmationScoringInput             scoring_input;
   SFTSConfirmationTimeframeAlignmentResult alignment_result;
   SFTSConfirmationLiquidityContextEvidence liquidity_context_evidence;

   string                                   symbol;
   ENUM_TIMEFRAMES                          timeframe;

   ENUM_FTS_CONFIRMATION_ORDER_BLOCK_SELECTION
                                            order_block_selection;

   datetime                                 reference_time;
   datetime                                 collection_time;

   double                                   market_price;

   int                                      copied_bar_count;
   int                                      copied_structure_break_count;
   int                                      copied_liquidity_event_count;
   int                                      copied_liquidity_pool_count;
   int                                      copied_order_block_count;
   int                                      supplied_timeframe_input_count;

   int                                      supplied_component_count;
   int                                      missing_optional_component_count;
   int                                      missing_required_component_count;

   bool                                     structure_collected;
   bool                                     liquidity_collected;
   bool                                     liquidity_context_collected;
   bool                                     liquidity_trigger_stale;
   bool                                     order_block_context_available;
   bool                                     order_block_trigger_available;
   bool                                     order_block_trigger_unavailable;
   bool                                     order_block_collected;
   bool                                     timeframe_alignment_collected;

   bool                                     used_live_market_price;
   bool                                     used_closed_bar_market_price;

   bool                                     dependencies_valid;
   bool                                     synchronized;
   bool                                     input_valid;
   bool                                     succeeded;
   bool                                     valid;

   string                                   structure_message;
   string                                   liquidity_message;
   string                                   liquidity_context_message;
   string                                   order_block_context_message;
   string                                   order_block_trigger_message;
   string                                   order_block_message;
   string                                   timeframe_message;
   string                                   error_message;

   //+------------------------------------------------------------------+
   //| Reset collection result.                                        |
   //+------------------------------------------------------------------+
   void Reset()
     {
      policy_rejection=FTS_CONFIRMATION_REJECTION_NONE;
      scoring_input.Reset();
      alignment_result.Reset();
      liquidity_context_evidence.Reset();

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      order_block_selection =
         FTS_CONFIRMATION_ORDER_BLOCK_SELECT_STRONGEST;

      reference_time =
         0;

      collection_time =
         0;

      market_price =
         0.0;

      copied_bar_count =
         0;

      copied_structure_break_count =
         0;

      copied_liquidity_event_count =
         0;

      copied_liquidity_pool_count =
         0;

      copied_order_block_count =
         0;

      supplied_timeframe_input_count =
         0;

      supplied_component_count =
         0;

      missing_optional_component_count =
         0;

      missing_required_component_count =
         0;

      structure_collected =
         false;

      liquidity_collected =
         false;

      liquidity_context_collected =
         false;

      liquidity_trigger_stale =
         false;

      order_block_context_available =
         false;

      order_block_trigger_available =
         false;

      order_block_trigger_unavailable =
         false;

      order_block_collected =
         false;

      timeframe_alignment_collected =
         false;

      used_live_market_price =
         false;

      used_closed_bar_market_price =
         false;

      dependencies_valid =
         false;

      synchronized =
         false;

      input_valid =
         false;

      succeeded =
         false;

      valid =
         false;

      structure_message =
         "";

      liquidity_message =
         "";

      liquidity_context_message =
         "";

      order_block_context_message =
         "";

      order_block_trigger_message =
         "";

      order_block_message =
         "";

      timeframe_message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Convert Order Block selection policy to text.                    |
//+------------------------------------------------------------------+
string FTSConfirmationOrderBlockSelectionToString(
   const ENUM_FTS_CONFIRMATION_ORDER_BLOCK_SELECTION selection)
  {
   switch(selection)
     {
      case FTS_CONFIRMATION_ORDER_BLOCK_SELECT_STRONGEST:
         return("STRONGEST");

      case FTS_CONFIRMATION_ORDER_BLOCK_SELECT_NEAREST:
         return("NEAREST");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate evidence-collection result.                             |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationEvidenceCollectionResult(
   SFTSConfirmationEvidenceCollectionResult &result,
   string                                   &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Confirmation evidence collection did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Confirmation evidence collection result is not marked valid.";

      return(false);
     }

   if(!result.dependencies_valid)
     {
      error_message =
         "Confirmation evidence collection dependencies are invalid.";

      return(false);
     }

   if(!result.synchronized)
     {
      error_message =
         "Confirmation evidence collection is not synchronized.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Confirmation evidence collection scoring input is invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Confirmation evidence collection symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Confirmation evidence collection timeframe is invalid.";

      return(false);
     }

   if(result.reference_time <= 0 ||
      result.collection_time <= 0)
     {
      error_message =
         "Confirmation evidence collection timestamps are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.market_price) ||
      result.market_price <= 0.0)
     {
      error_message =
         "Confirmation evidence collection market price is invalid.";

      return(false);
     }

   if(result.copied_bar_count <= 0 ||
      result.copied_structure_break_count < 0 ||
      result.copied_liquidity_event_count < 0 ||
      result.copied_order_block_count < 0 ||
      result.supplied_timeframe_input_count < 0 ||
      result.supplied_component_count < 0 ||
      result.missing_optional_component_count < 0 ||
      result.missing_required_component_count < 0)
     {
      error_message =
         "Confirmation evidence collection contains an invalid counter.";

      return(false);
     }

   if(result.supplied_component_count > 4)
     {
      error_message =
         "Confirmation evidence collection supplied component count exceeds four.";

      return(false);
     }

   if(result.missing_required_component_count > 0)
     {
      error_message =
         "Successful evidence collection contains missing required components.";

      return(false);
     }

   const int calculated_supplied_count =
      (result.structure_collected ? 1 : 0)+
      (result.liquidity_collected ? 1 : 0)+
      (result.order_block_collected ? 1 : 0)+
      (result.timeframe_alignment_collected ? 1 : 0);

   if(calculated_supplied_count !=
      result.supplied_component_count)
     {
      error_message =
         "Evidence collection supplied-component count is inconsistent.";

      return(false);
     }

   if(result.used_live_market_price ==
      result.used_closed_bar_market_price)
     {
      error_message =
         "Evidence collection must use exactly one market-price source.";

      return(false);
     }

   string scoring_input_error =
      "";

   if(!FTSValidateConfirmationScoringInput(
         result.scoring_input,
         scoring_input_error))
     {
      error_message =
         StringFormat(
            "Collected Confirmation scoring input is invalid: %s",
            scoring_input_error);

      return(false);
     }

   if(result.scoring_input.symbol !=
      result.symbol)
     {
      error_message =
         "Collected Confirmation scoring input symbol is inconsistent.";

      return(false);
     }

   if(result.scoring_input.timeframe !=
      result.timeframe)
     {
      error_message =
         "Collected Confirmation scoring input timeframe is inconsistent.";

      return(false);
     }

   if(result.scoring_input.reference_time !=
      result.reference_time)
     {
      error_message =
         "Collected Confirmation scoring reference time is inconsistent.";

      return(false);
     }

   if(result.scoring_input.structure_supplied !=
      result.structure_collected ||
      result.scoring_input.liquidity_supplied !=
      result.liquidity_collected ||
      result.scoring_input.order_block_supplied !=
      result.order_block_collected ||
      result.scoring_input.timeframe_alignment_supplied !=
      result.timeframe_alignment_collected)
     {
      error_message =
         "Evidence collection component flags are inconsistent.";

      return(false);
     }

   if(result.timeframe_alignment_collected)
     {
      string alignment_error =
         "";

      if(!FTSValidateConfirmationTimeframeAlignmentResult(
            result.alignment_result,
            alignment_error))
        {
         error_message =
            StringFormat(
               "Collected timeframe alignment result is invalid: %s",
               alignment_error);

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable collection-result summary.                       |
//+------------------------------------------------------------------+
string FTSConfirmationEvidenceCollectionResultToString(
   SFTSConfirmationEvidenceCollectionResult &result)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s selection=%s reference_time=%s "
         "market_price=%.10f bars=%d structure_breaks=%d "
         "liquidity_events=%d order_blocks=%d timeframe_inputs=%d "
         "supplied=%d missing_optional=%d missing_required=%d "
         "structure=%s liquidity=%s order_block=%s timeframes=%s "
         "live_price=%s closed_bar_price=%s synchronized=%s "
         "succeeded=%s valid=%s",
         result.symbol,
         EnumToString(
            result.timeframe),
         FTSConfirmationOrderBlockSelectionToString(
            result.order_block_selection),
         TimeToString(
            result.reference_time,
            TIME_DATE|TIME_MINUTES),
         result.market_price,
         result.copied_bar_count,
         result.copied_structure_break_count,
         result.copied_liquidity_event_count,
         result.copied_order_block_count,
         result.supplied_timeframe_input_count,
         result.supplied_component_count,
         result.missing_optional_component_count,
         result.missing_required_component_count,
         result.structure_collected ?
            "true" :
            "false",
         result.liquidity_collected ?
            "true" :
            "false",
         result.order_block_collected ?
            "true" :
            "false",
         result.timeframe_alignment_collected ?
            "true" :
            "false",
         result.used_live_market_price ?
            "true" :
            "false",
         result.used_closed_bar_market_price ?
            "true" :
            "false",
         result.synchronized ?
            "true" :
            "false",
         result.succeeded ?
            "true" :
            "false",
         result.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Institutional Confirmation evidence collector.                  |
//+------------------------------------------------------------------+
class CFTSConfirmationEvidenceCollector
  {
private:
   string                                      m_symbol;
   ENUM_TIMEFRAMES                             m_timeframe;

   SFTSConfirmationEngineConfig                m_config;

   ENUM_FTS_CONFIRMATION_ORDER_BLOCK_SELECTION m_order_block_selection;

   CFTSTimeframeEngine                        *m_timeframe_engine;
   CFTSMarketStructureEngine                  *m_structure_engine;
   CFTSLiquidityEngine                        *m_liquidity_engine;
   CFTSOrderBlockEngine                       *m_order_block_engine;

   CFTSConfirmationStructureAdapter            m_structure_adapter;
   CFTSConfirmationLiquidityAdapter            m_liquidity_adapter;
   CFTSConfirmationOrderBlockAdapter           m_order_block_adapter;
   CFTSConfirmationTimeframeAlignmentEngine    m_alignment_engine;

   double                                      m_minimum_order_block_score;

   bool                                        m_initialized;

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
   //| Validate initialized collector state.                           |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Confirmation Evidence Collector is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0)
        {
         error_message =
            "Confirmation Evidence Collector symbol is empty.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Confirmation Evidence Collector timeframe is invalid.";

         return(false);
        }

      if(m_timeframe_engine == NULL ||
         m_structure_engine == NULL ||
         m_liquidity_engine == NULL ||
         m_order_block_engine == NULL)
        {
         error_message =
            "Confirmation Evidence Collector dependency pointer is null.";

         return(false);
        }

      if(!m_structure_adapter.IsInitialized() ||
         !m_liquidity_adapter.IsInitialized() ||
         !m_order_block_adapter.IsInitialized() ||
         !m_alignment_engine.IsInitialized())
        {
         error_message =
            "One or more Confirmation evidence subcomponents are not initialized.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate upstream engine lifecycle states.                      |
   //+------------------------------------------------------------------+
   bool ValidateDependencies(
      string &error_message)
     {
      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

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
            "Market Structure Engine is not valid.";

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

      if(!m_order_block_engine.IsInitialized() ||
         !m_order_block_engine.IsRunning())
        {
         error_message =
            "Order Block Engine is not initialized and running.";

         return(false);
        }

      if(!m_order_block_engine.IsValid())
        {
         error_message =
            "Order Block Engine is not valid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy latest closed execution bar.                               |
   //+------------------------------------------------------------------+
   bool CopyLatestClosedBar(
      SFTSTimeframeBar &bar,
      int              &copied_count,
      string           &error_message)
     {
      bar.Reset();

      copied_count =
         0;

      error_message =
         "";

      SFTSTimeframeBar bars[];

      int local_count =
         0;

      if(!m_timeframe_engine.CopyBars(
            m_timeframe,
            1,
            1,
            true,
            true,
            bars,
            local_count,
            error_message))
        {
         ArrayFree(
            bars);

         return(false);
        }

      if(local_count != 1 ||
         ArraySize(
            bars) < 1)
        {
         ArrayFree(
            bars);

         error_message =
            StringFormat(
               "Expected one closed execution bar. Copied=%d.",
               local_count);

         return(false);
        }

      string bar_error =
         "";

      if(!FTSValidateClosedTimeframeBar(
            bars[0],
            bar_error))
        {
         ArrayFree(
            bars);

         error_message =
            StringFormat(
               "Latest execution bar is invalid: %s",
               bar_error);

         return(false);
        }

      if(bars[0].symbol !=
         m_symbol)
        {
         ArrayFree(
            bars);

         error_message =
            "Latest execution bar has a mismatched symbol.";

         return(false);
        }

      if(bars[0].timeframe !=
         m_timeframe)
        {
         ArrayFree(
            bars);

         error_message =
            "Latest execution bar has a mismatched timeframe.";

         return(false);
        }

      bar =
         bars[0];

      copied_count =
         1;

      ArrayFree(
         bars);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve market price using live tick or latest closed bar.      |
   //+------------------------------------------------------------------+
   bool ResolveMarketPrice(
      SFTSTimeframeBar &latest_closed_bar,
      double           &market_price,
      bool             &used_live_price,
      bool             &used_closed_bar_price,
      string           &error_message)
     {
      market_price =
         0.0;

      used_live_price =
         false;

      used_closed_bar_price =
         false;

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

            used_live_price =
               true;

            return(true);
           }

         if(MathIsValidNumber(
               tick.last) &&
            tick.last > 0.0)
           {
            market_price =
               tick.last;

            used_live_price =
               true;

            return(true);
           }
        }

      if(MathIsValidNumber(
            latest_closed_bar.close) &&
         latest_closed_bar.close > 0.0)
        {
         market_price =
            latest_closed_bar.close;

         used_closed_bar_price =
            true;

         return(true);
        }

      error_message =
         "Unable to resolve a valid Confirmation market price.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Get latest committed Structure event for Confirmation.          |
   //+------------------------------------------------------------------+
   bool GetCommittedStructureEvent(
      SFTSCommittedStructureEvent &event,
      bool                        &available,
      string                      &error_message)
     {
      event.Reset();
      available=false;
      error_message="";

      if(m_structure_engine.GetLatestConfirmationStructureEvent(
            event,
            error_message))
        {
         available=true;
         return(true);
        }

      event.Reset();

      if(m_config.require_structure)
         return(false);

      error_message="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Get latest committed Liquidity event for Confirmation.          |
   //+------------------------------------------------------------------+
   bool GetCommittedLiquidityEvent(
      SFTSCommittedLiquidityEvent &event,
      bool                        &available,
      string                      &error_message)
     {
      event.Reset();
      available=false;
      error_message="";

      if(m_liquidity_engine.GetLatestConfirmationLiquidityEvent(
            event,
            error_message))
        {
         available=true;
         return(true);
        }

      event.Reset();

      if(m_config.require_liquidity)
         return(false);

      error_message="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy Liquidity pools for contextual evidence.                   |
   //+------------------------------------------------------------------+
   bool CopyLiquidityPools(
      SFTSLiquidityPool &pools[],
      int                &pool_count,
      string             &error_message)
     {
      ArrayFree(pools);
      pool_count=0;
      error_message="";

      if(m_liquidity_engine.CopyPools(
            pools,
            pool_count,
            error_message))
         return(true);

      // No pool context is allowed; trigger handling remains independent.
      ArrayFree(pools);
      pool_count=0;
      error_message="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy persistent Order Block history.                            |
   //+------------------------------------------------------------------+
   bool CopyOrderBlocks(
      SFTSOrderBlock &blocks[],
      int            &block_count,
      string         &error_message)
     {
      ArrayFree(
         blocks);

      block_count =
         0;

      error_message =
         "";

      if(m_order_block_engine.CopyBlocks(
            blocks,
            block_count,
            error_message))
         return(true);

      ArrayFree(
         blocks);

      block_count =
         0;

      if(m_config.require_order_block)
         return(false);

      error_message =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy authoritative committed Order Block lifecycle events.      |
   //+------------------------------------------------------------------+
   bool CopyCommittedOrderBlockEvents(
      SFTSCommittedOrderBlockEvent &events[],
      int                          &event_count,
      string                       &error_message)
     {
      ArrayFree(events);
      event_count=0;
      error_message="";

      if(m_order_block_engine.CopyCommittedOrderBlockEvents(
            events,event_count,error_message))
         return(true);

      if(error_message=="No committed Order Block events are available.")
        {
         ArrayFree(events);
         event_count=0;
         error_message="";
         return(true);
        }

      ArrayFree(events);
      event_count=0;
      return(false);
     }

   //+------------------------------------------------------------------+
   //| Validate supplied multi-timeframe input collection.             |
   //+------------------------------------------------------------------+
   bool ValidateTimeframeInputs(
      SFTSConfirmationTimeframeInput &inputs[],
      const int                       input_count,
      string                         &error_message)
     {
      error_message =
         "";

      if(input_count < 0 ||
         input_count >
            ArraySize(
               inputs))
        {
         error_message =
            "Confirmation Evidence Collector received an invalid timeframe-input count.";

         return(false);
        }

      for(int i = 0;
          i < input_count;
          i++)
        {
         string input_error =
            "";

         if(!FTSValidateConfirmationTimeframeInput(
               inputs[i],
               input_error))
           {
            error_message =
               StringFormat(
                  "Confirmation timeframe input %d is invalid: %s",
                  i,
                  input_error);

            return(false);
           }

         if(inputs[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Confirmation timeframe input %d has a mismatched symbol.",
                  i);

            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build Structure evidence from committed provenance.             |
   //+------------------------------------------------------------------+
   bool CollectStructure(
      SFTSCommittedStructureEvent          &event,
      const bool                            event_available,
      const datetime                        reference_time,
      SFTSConfirmationStructureEvidence    &evidence,
      bool                                 &collected,
      string                               &message,
      string                               &error_message)
     {
      evidence.Reset();
      collected=false;
      message="";
      error_message="";

      if(!event_available)
        {
         message=
            "No committed Market Structure event is available.";
         evidence.collection_rejection=FTS_CONFIRMATION_REJECTION_STRUCTURE_MISSING;

         if(m_config.require_structure)
           {
            error_message=message;
            return(false);
           }

         return(true);
        }

      const ENUM_FTS_MARKET_TREND trend=
         m_structure_engine.Trend();

      string adapter_error="";

      if(!m_structure_adapter.BuildEvidence(
            event,
            trend,
            reference_time,
            evidence,
            adapter_error))
        {
         message=adapter_error;

         if(m_config.require_structure)
           {
            error_message=adapter_error;
            return(false);
           }

         evidence.Reset();
         return(true);
        }

      collected=true;

      message=
         StringFormat(
            "Collected %s Market Structure evidence from committed event %I64u cycle=%I64u generation=%I64u confirmation=%s.",
            evidence.bullish ?
               "bullish" :
            evidence.bearish ?
               "bearish" :
               "neutral",
            evidence.structure_event_id,
            evidence.analysis_cycle_id,
            evidence.snapshot_generation,
            TimeToString(
               evidence.confirmation_bar_time,
               TIME_DATE|TIME_MINUTES));

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Collect strongest active pool as non-trigger context.           |
   //+------------------------------------------------------------------+
   bool CollectLiquidityContext(
      SFTSLiquidityPool                       &pools[],
      const int                                pool_count,
      const double                             market_price,
      const datetime                           reference_time,
      SFTSConfirmationLiquidityContextEvidence &evidence,
      bool                                    &collected,
      string                                  &message,
      string                                  &error_message)
     {
      evidence.Reset();
      collected=false;
      message="";
      error_message="";

      int selected_index=-1;
      double selected_score=-1.0;
      double selected_distance=0.0;

      for(int i=0; i<pool_count; i++)
        {
         if(!pools[i].valid ||
            !pools[i].active ||
            !pools[i].IsTargetable() ||
            pools[i].symbol!=m_symbol ||
            pools[i].timeframe!=m_timeframe)
            continue;

         const double distance=
            MathAbs(pools[i].level-market_price);

         if(selected_index<0 ||
            pools[i].score>selected_score ||
            (pools[i].score==selected_score &&
             distance<selected_distance) ||
            (pools[i].score==selected_score &&
             distance==selected_distance &&
             pools[i].pool_id>pools[selected_index].pool_id))
           {
            selected_index=i;
            selected_score=pools[i].score;
            selected_distance=distance;
           }
        }

      if(selected_index<0)
        {
         message="No active targetable Liquidity pool context is available.";
         return(true);
        }

      SFTSLiquidityPool selected=pools[selected_index];

      evidence.symbol=selected.symbol;
      evidence.timeframe=selected.timeframe;
      evidence.liquidity_pool_id=selected.pool_id;
      evidence.side=selected.side;
      evidence.source_type=selected.source_type;
      evidence.scope=selected.scope;
      evidence.state=selected.state;
      evidence.strength=selected.strength;
      evidence.creation_time=selected.creation_time;
      evidence.last_update_time=selected.last_update_time;
      evidence.evidence_time=
         selected.last_update_time>0 ?
         selected.last_update_time :
         reference_time;
      evidence.age_bars=selected.age_bars;
      evidence.touch_count=selected.touch_count;
      evidence.source_count=selected.source_count;
      evidence.level=selected.level;
      evidence.zone_low=selected.zone_low;
      evidence.zone_high=selected.zone_high;
      evidence.distance_from_market=selected_distance;
      evidence.score=selected.score;
      evidence.equal_level_pool=selected.equal_level_pool;
      evidence.untouched=selected.untouched;
      evidence.active=selected.active;
      evidence.targetable=selected.IsTargetable();
      evidence.trigger_substitute=false;
      evidence.source_contract="ACTIVE_LIQUIDITY_POOL_CONTEXT";
      evidence.message=
         "Active Liquidity context collected; trigger remains independently required.";
      evidence.valid=true;

      if(!FTSValidateConfirmationLiquidityContextEvidence(
            evidence,
            error_message))
        {
         evidence.valid=false;
         evidence.error_message=error_message;
         return(false);
        }

      collected=true;
      message=
         StringFormat(
            "Collected active Liquidity context pool %I64u side=%s score=%.2f age=%d trigger_substitute=false.",
            evidence.liquidity_pool_id,
            FTSLiquiditySideToString(evidence.side),
            evidence.score,
            evidence.age_bars);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build Liquidity evidence from committed provenance.             |
   //+------------------------------------------------------------------+
   bool CollectLiquidity(
      SFTSCommittedLiquidityEvent           &event,
      const bool                             event_available,
      const datetime                         reference_time,
      SFTSConfirmationLiquidityEvidence     &evidence,
      bool                                  &collected,
      string                                &message,
      string                                &error_message)
     {
      evidence.Reset();
      collected=false;
      message="";
      error_message="";

      if(!event_available)
        {
         message=
            "No committed Liquidity event is available.";

         if(m_config.require_liquidity)
           {
            error_message=message;
            return(false);
           }

         return(true);
        }

      string adapter_error="";

      if(!m_liquidity_adapter.BuildEvidence(
            event,
            reference_time,
            evidence,
            adapter_error))
        {
         message=adapter_error;

         if(StringFind(
               adapter_error,
               "Liquidity evidence is stale.")==0)
           {
            // Stale trigger is a normal non-actionable strategy state.
            // It remains unsupplied so required-liquidity scoring rejects
            // the setup without treating the engine as failed.
            evidence.Reset();
            return(true);
           }

         if(m_config.require_liquidity)
           {
            error_message=adapter_error;
            return(false);
           }

         evidence.Reset();
         return(true);
        }

      collected=true;

      message=
         StringFormat(
            "Collected %s Liquidity evidence from committed event %I64u cycle=%I64u generation=%I64u confirmation=%s.",
            evidence.bullish ?
               "bullish" :
            evidence.bearish ?
               "bearish" :
               "contradictory",
            evidence.liquidity_event_id,
            evidence.analysis_cycle_id,
            evidence.snapshot_generation,
            TimeToString(
               evidence.confirmation_bar_time,
               TIME_DATE|TIME_MINUTES));

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Classify persistent Order Blocks as non-trigger context.        |
   //|                                                                  |
   //| Context proves that the Order Block engine has historical or     |
   //| lifecycle state. It never substitutes for an accepted, active,   |
   //| targetable Order Block trigger and never contributes score.      |
   //+------------------------------------------------------------------+
   bool CollectOrderBlockContext(
      SFTSOrderBlock &blocks[],
      const int       block_count,
      bool           &context_available,
      string         &message,
      string         &error_message)
     {
      context_available=false;
      message="";
      error_message="";

      if(block_count < 0 ||
         block_count>ArraySize(blocks))
        {
         error_message=
            "Order Block context received an invalid block count.";
         return(false);
        }

      int valid_count=0;
      int targetable_count=0;
      int terminal_count=0;
      int bullish_count=0;
      int bearish_count=0;

      for(int i=0; i<block_count; i++)
        {
         if(!blocks[i].valid)
            continue;

         valid_count++;

         if(blocks[i].IsTargetable())
            targetable_count++;

         if(blocks[i].IsTerminal())
            terminal_count++;

         if(blocks[i].direction==FTS_ORDER_BLOCK_BULLISH)
            bullish_count++;
         else
         if(blocks[i].direction==FTS_ORDER_BLOCK_BEARISH)
            bearish_count++;
        }

      context_available=(valid_count>0);

      if(!context_available)
        {
         message=
            "No valid persistent Order Block context is available.";
         return(true);
        }

      message=
         StringFormat(
            "Order Block context available: valid=%d bullish=%d bearish=%d targetable=%d terminal=%d; context cannot substitute for an entry trigger.",
            valid_count,
            bullish_count,
            bearish_count,
            targetable_count,
            terminal_count);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build selected Order Block evidence.                            |
   //+------------------------------------------------------------------+
   bool CollectOrderBlock(
      SFTSOrderBlock                         &blocks[],
      const int                               block_count,
      SFTSCommittedOrderBlockEvent           &committed_events[],
      const int                               committed_event_count,
      const double                            market_price,
      const datetime                          reference_time,
      SFTSConfirmationOrderBlockEvidence     &evidence,
      bool                                   &collected,
      string                                 &message,
      string                                 &error_message)
     {
      evidence.Reset();

      collected =
         false;

      message =
         "";

      error_message =
         "";

      if(block_count <= 0)
        {
         message =
            "No persistent Order Blocks are available.";

         if(m_config.require_order_block)
           {
            error_message =
               message;

            return(false);
           }

         return(true);
        }

      if(committed_event_count<=0)
        {
         message="No committed Order Block lifecycle events are available.";
         evidence.Reset();
         return(true);
        }

      if(committed_event_count>ArraySize(committed_events))
        {
         error_message="Committed Order Block event count exceeds supplied storage.";
         return(false);
        }

      string adapter_error =
         "";

      bool selected =
         false;

      if(m_order_block_selection ==
         FTS_CONFIRMATION_ORDER_BLOCK_SELECT_STRONGEST)
        {
         selected =
            m_order_block_adapter.BuildStrongestEvidence(
               blocks,
               block_count,
               committed_events,
               committed_event_count,
               FTS_ORDER_BLOCK_DIRECTION_NONE,
               market_price,
               reference_time,
               evidence,
               adapter_error);
        }
      else
        {
         selected =
            m_order_block_adapter.BuildNearestEvidence(
               blocks,
               block_count,
               committed_events,
               committed_event_count,
               FTS_ORDER_BLOCK_DIRECTION_NONE,
               market_price,
               reference_time,
               evidence,
               adapter_error);
        }

      if(!selected)
        {
         message =
            adapter_error;

         // No accepted targetable block is a normal non-actionable market
         // state. It is not an Order Block engine or transport failure.
         // Leave trigger evidence unsupplied so required Order Block
         // scoring rejects the setup without failing closed-bar analysis.
         if(StringFind(
               adapter_error,
               "No accepted Order Block has matching authoritative committed provenance.")==0 ||
            StringFind(
               adapter_error,
               "No accepted nearest Order Block has matching authoritative committed provenance.")==0)
           {
            evidence.Reset();
            return(true);
           }

         // A stale otherwise-selected trigger is also a normal strategy
         // rejection. Invalid contracts and adapter-state failures remain
         // hard failures when Order Block evidence is required.
         if(StringFind(
               adapter_error,
               "Order Block evidence is stale.")==0)
           {
            evidence.Reset();
            return(true);
           }

         if(m_config.require_order_block)
           {
            error_message =
               adapter_error;

            return(false);
           }

         evidence.Reset();

         return(true);
        }

      collected =
         true;

      message =
         StringFormat(
            "Collected %s Order Block %I64u using %s selection.",
            evidence.bullish ?
               "bullish" :
               "bearish",
            evidence.order_block_id,
            FTSConfirmationOrderBlockSelectionToString(
               m_order_block_selection));

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build multi-timeframe alignment evidence.                       |
   //+------------------------------------------------------------------+
   bool CollectTimeframeAlignment(
      SFTSConfirmationTimeframeInput          &inputs[],
      const int                                input_count,
      const datetime                           reference_time,
      SFTSConfirmationTimeframeAlignmentResult &alignment_result,
      bool                                    &collected,
      string                                  &message,
      string                                  &error_message)
     {
      alignment_result.Reset();

      collected =
         false;

      message =
         "";

      error_message =
         "";

      if(input_count <= 0)
        {
         message =
            "No multi-timeframe alignment inputs are available.";

         if(m_config.require_timeframe_alignment)
           {
            error_message =
               message;

            return(false);
           }

         return(true);
        }

      string alignment_error =
         "";

      if(!m_alignment_engine.BuildAlignment(
            inputs,
            input_count,
            reference_time,
            alignment_result,
            alignment_error))
        {
         message =
            alignment_error;

         if(m_config.require_timeframe_alignment)
           {
            error_message =
               alignment_error;

            return(false);
           }

         alignment_result.Reset();

         return(true);
        }

      collected =
         true;

      message =
         FTSConfirmationTimeframeAlignmentToString(
            alignment_result.alignment);

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSConfirmationEvidenceCollector()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_order_block_selection =
         FTS_CONFIRMATION_ORDER_BLOCK_SELECT_STRONGEST;

      m_timeframe_engine =
         NULL;

      m_structure_engine =
         NULL;

      m_liquidity_engine =
         NULL;

      m_order_block_engine =
         NULL;

      m_minimum_order_block_score =
         0.0;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Initialize complete evidence collector.                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                                      symbol,
      const ENUM_TIMEFRAMES                             timeframe,
      SFTSConfirmationEngineConfig                     &configuration,
      const ENUM_FTS_CONFIRMATION_ORDER_BLOCK_SELECTION order_block_selection,
      CFTSTimeframeEngine                              *timeframe_engine,
      CFTSMarketStructureEngine                        *structure_engine,
      CFTSLiquidityEngine                              *liquidity_engine,
      CFTSOrderBlockEngine                             *order_block_engine,
      string                                           &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Confirmation Evidence Collector is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Confirmation Evidence Collector symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Confirmation Evidence Collector timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(order_block_selection !=
            FTS_CONFIRMATION_ORDER_BLOCK_SELECT_STRONGEST &&
         order_block_selection !=
            FTS_CONFIRMATION_ORDER_BLOCK_SELECT_NEAREST)
        {
         error_message =
            "Confirmation Order Block selection policy is invalid.";

         return(false);
        }

      if(timeframe_engine == NULL ||
         structure_engine == NULL ||
         liquidity_engine == NULL ||
         order_block_engine == NULL)
        {
         error_message =
            "Confirmation Evidence Collector dependencies cannot be null.";

         return(false);
        }

      const SFTSOrderBlockEngineConfig order_block_configuration =
         order_block_engine.Configuration();

      string order_block_configuration_error =
         "";

      SFTSOrderBlockEngineConfig mutable_order_block_configuration =
         order_block_configuration;

      if(!mutable_order_block_configuration.Validate(
            order_block_configuration_error))
        {
         error_message =
            StringFormat(
               "Order Block Engine configuration is invalid: %s",
               order_block_configuration_error);

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_order_block_selection =
         order_block_selection;

      m_timeframe_engine =
         timeframe_engine;

      m_structure_engine =
         structure_engine;

      m_liquidity_engine =
         liquidity_engine;

      m_order_block_engine =
         order_block_engine;

      m_minimum_order_block_score =
         mutable_order_block_configuration.minimum_accepted_score;

      if(!m_structure_adapter.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
         return(false);

      if(!m_liquidity_adapter.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         m_structure_adapter.Shutdown();

         return(false);
        }

      if(!m_order_block_adapter.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            m_minimum_order_block_score,
            error_message))
        {
         m_liquidity_adapter.Shutdown();
         m_structure_adapter.Shutdown();

         return(false);
        }

      if(!m_alignment_engine.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         m_order_block_adapter.Shutdown();
         m_liquidity_adapter.Shutdown();
         m_structure_adapter.Shutdown();

         return(false);
        }

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down collector and detach dependencies.                    |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_alignment_engine.Shutdown();
      m_order_block_adapter.Shutdown();
      m_liquidity_adapter.Shutdown();
      m_structure_adapter.Shutdown();

      m_timeframe_engine =
         NULL;

      m_structure_engine =
         NULL;

      m_liquidity_engine =
         NULL;

      m_order_block_engine =
         NULL;

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_order_block_selection =
         FTS_CONFIRMATION_ORDER_BLOCK_SELECT_STRONGEST;

      m_minimum_order_block_score =
         0.0;

      m_initialized =
         false;

      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Change selection policy without reinitializing adapters.        |
   //+------------------------------------------------------------------+
   bool SetOrderBlockSelection(
      const ENUM_FTS_CONFIRMATION_ORDER_BLOCK_SELECTION selection,
      string                                           &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Confirmation Evidence Collector is not initialized.";

         return(false);
        }

      if(selection !=
            FTS_CONFIRMATION_ORDER_BLOCK_SELECT_STRONGEST &&
         selection !=
            FTS_CONFIRMATION_ORDER_BLOCK_SELECT_NEAREST)
        {
         error_message =
            "Confirmation Order Block selection policy is invalid.";

         return(false);
        }

      m_order_block_selection =
         selection;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Collect synchronized evidence and build scoring input.          |
   //+------------------------------------------------------------------+
   bool Collect(
      SFTSConfirmationTimeframeInput          &timeframe_inputs[],
      const int                                timeframe_input_count,
      SFTSConfirmationEvidenceCollectionResult &result,
      string                                  &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.collection_time =
         SafeCurrentTime();

      result.symbol =
         m_symbol;

      result.timeframe =
         m_timeframe;

      result.order_block_selection =
         m_order_block_selection;

      result.supplied_timeframe_input_count =
         timeframe_input_count;

      if(!ValidateDependencies(
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      result.dependencies_valid =
         true;

      if(!ValidateTimeframeInputs(
            timeframe_inputs,
            timeframe_input_count,
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      SFTSTimeframeBar latest_closed_bar;
      latest_closed_bar.Reset();

      if(!CopyLatestClosedBar(
            latest_closed_bar,
            result.copied_bar_count,
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      // Multi-timeframe evidence is timestamped by candle close time.
      // The synchronization boundary must therefore use the completed
      // execution candle's close time as well. Comparing evidence close
      // times against the execution candle's open time incorrectly rejects
      // valid lower-timeframe candles that completed during that candle.
      result.reference_time =
         latest_closed_bar.close_time;

      if(result.reference_time <= 0)
        {
         error_message =
            "Latest closed execution bar has an invalid close-time reference.";

         result.error_message =
            error_message;

         return(false);
        }

      if(!ResolveMarketPrice(
            latest_closed_bar,
            result.market_price,
            result.used_live_market_price,
            result.used_closed_bar_market_price,
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      SFTSCommittedStructureEvent committed_structure_event;
      committed_structure_event.Reset();

      bool committed_structure_available =
         false;

      if(!GetCommittedStructureEvent(
            committed_structure_event,
            committed_structure_available,
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      result.copied_structure_break_count =
         committed_structure_available ?
         1 :
         0;

      SFTSCommittedLiquidityEvent committed_liquidity_event;
      committed_liquidity_event.Reset();

      bool committed_liquidity_available =
         false;

      if(!GetCommittedLiquidityEvent(
            committed_liquidity_event,
            committed_liquidity_available,
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      result.copied_liquidity_event_count =
         committed_liquidity_available ?
         1 :
         0;

      SFTSLiquidityPool liquidity_pools[];

      if(!CopyLiquidityPools(
            liquidity_pools,
            result.copied_liquidity_pool_count,
            error_message))
        {
         ArrayFree(liquidity_pools);
         result.error_message=error_message;
         return(false);
        }

      SFTSOrderBlock order_blocks[];

      if(!CopyOrderBlocks(
            order_blocks,
            result.copied_order_block_count,
            error_message))
        {
         ArrayFree(
            order_blocks);
         ArrayFree(
            liquidity_pools);

         result.error_message =
            error_message;

         return(false);
        }

      SFTSCommittedOrderBlockEvent committed_order_block_events[];
      int committed_order_block_event_count=0;

      if(!CopyCommittedOrderBlockEvents(
            committed_order_block_events,
            committed_order_block_event_count,
            error_message))
        {
         ArrayFree(order_blocks);
         ArrayFree(liquidity_pools);
         result.error_message=error_message;
         return(false);
        }

      SFTSConfirmationStructureEvidence structure_evidence;
      structure_evidence.Reset();

      if(!CollectStructure(
            committed_structure_event,
            committed_structure_available,
            result.reference_time,
            structure_evidence,
            result.structure_collected,
            result.structure_message,
            error_message))
        {
         result.policy_rejection=structure_evidence.collection_rejection;
         ArrayFree(committed_order_block_events);
         ArrayFree(
            order_blocks);
         ArrayFree(
            liquidity_pools);

         result.missing_required_component_count++;

         result.error_message =
            error_message;

         return(false);
        }

      SFTSConfirmationLiquidityContextEvidence liquidity_context_evidence;
      liquidity_context_evidence.Reset();

      if(!CollectLiquidityContext(
            liquidity_pools,
            result.copied_liquidity_pool_count,
            result.market_price,
            result.reference_time,
            liquidity_context_evidence,
            result.liquidity_context_collected,
            result.liquidity_context_message,
            error_message))
        {
         ArrayFree(liquidity_pools);
         ArrayFree(order_blocks);
         result.error_message=error_message;
         return(false);
        }

      result.liquidity_context_evidence=
         liquidity_context_evidence;

      SFTSConfirmationLiquidityEvidence liquidity_evidence;
      liquidity_evidence.Reset();

      if(!CollectLiquidity(
            committed_liquidity_event,
            committed_liquidity_available,
            result.reference_time,
            liquidity_evidence,
            result.liquidity_collected,
            result.liquidity_message,
            error_message))
        {
         if(!committed_liquidity_available)
            result.policy_rejection=FTS_CONFIRMATION_REJECTION_LIQUIDITY_MISSING;
         ArrayFree(committed_order_block_events);
         ArrayFree(
            order_blocks);
         ArrayFree(
            liquidity_pools);

         result.missing_required_component_count++;

         result.error_message =
            error_message;

         return(false);
        }

      result.liquidity_trigger_stale=
         (!result.liquidity_collected &&
          StringFind(
             result.liquidity_message,
             "Liquidity evidence is stale.")==0);

      if(!CollectOrderBlockContext(
            order_blocks,
            result.copied_order_block_count,
            result.order_block_context_available,
            result.order_block_context_message,
            error_message))
        {
         ArrayFree(committed_order_block_events);
         ArrayFree(
            order_blocks);
         ArrayFree(
            liquidity_pools);

         result.error_message =
            error_message;

         return(false);
        }

      SFTSConfirmationOrderBlockEvidence order_block_evidence;
      order_block_evidence.Reset();

      if(!CollectOrderBlock(
            order_blocks,
            result.copied_order_block_count,
            committed_order_block_events,
            committed_order_block_event_count,
            result.market_price,
            result.reference_time,
            order_block_evidence,
            result.order_block_collected,
            result.order_block_trigger_message,
            error_message))
        {
         ArrayFree(committed_order_block_events);
         ArrayFree(
            order_blocks);
         ArrayFree(
            liquidity_pools);

         result.missing_required_component_count++;

         result.error_message =
            error_message;

         return(false);
        }

      result.order_block_trigger_available =
         result.order_block_collected;

      result.order_block_trigger_unavailable =
         !result.order_block_collected;

      result.order_block_message =
         result.order_block_collected ?
         result.order_block_trigger_message :
         StringFormat(
            "%s | %s",
            result.order_block_context_message,
            result.order_block_trigger_message);

      ArrayFree(committed_order_block_events);
      ArrayFree(
         order_blocks);
      ArrayFree(
         liquidity_pools);

      if(!CollectTimeframeAlignment(
            timeframe_inputs,
            timeframe_input_count,
            result.reference_time,
            result.alignment_result,
            result.timeframe_alignment_collected,
            result.timeframe_message,
            error_message))
        {
         result.policy_rejection=result.alignment_result.collection_rejection;
         result.missing_required_component_count++;

         result.error_message =
            error_message;

         return(false);
        }

      result.scoring_input.Reset();

      result.scoring_input.symbol =
         m_symbol;

      result.scoring_input.timeframe =
         m_timeframe;

      result.scoring_input.reference_time =
         result.reference_time;

      if(result.structure_collected)
         result.scoring_input.structure =
            structure_evidence;

      if(result.liquidity_collected)
         result.scoring_input.liquidity =
            liquidity_evidence;

      if(result.liquidity_context_collected)
         result.scoring_input.liquidity_context =
            liquidity_context_evidence;

      if(result.order_block_collected)
         result.scoring_input.order_block =
            order_block_evidence;

      if(result.timeframe_alignment_collected)
         result.scoring_input.timeframe_alignment =
            result.alignment_result.alignment;

      result.scoring_input.structure_supplied =
         result.structure_collected;

      result.scoring_input.liquidity_supplied =
         result.liquidity_collected;

      result.scoring_input.liquidity_context_supplied =
         result.liquidity_context_collected;

      result.scoring_input.order_block_supplied =
         result.order_block_collected;

      result.scoring_input.timeframe_alignment_supplied =
         result.timeframe_alignment_collected;

      result.scoring_input.valid =
         true;

      result.supplied_component_count =
         (result.structure_collected ? 1 : 0)+
         (result.liquidity_collected ? 1 : 0)+
         (result.order_block_collected ? 1 : 0)+
         (result.timeframe_alignment_collected ? 1 : 0);

      result.missing_optional_component_count =
         ((!result.structure_collected &&
           !m_config.require_structure) ? 1 : 0)+
         ((!result.liquidity_collected &&
           !m_config.require_liquidity) ? 1 : 0)+
         ((!result.order_block_collected &&
           !m_config.require_order_block) ? 1 : 0)+
         ((!result.timeframe_alignment_collected &&
           !m_config.require_timeframe_alignment) ? 1 : 0);

      string scoring_input_error =
         "";

      if(!FTSValidateConfirmationScoringInput(
            result.scoring_input,
            scoring_input_error))
        {
         result.scoring_input.valid =
            false;

         error_message =
            scoring_input_error;

         result.error_message =
            error_message;

         return(false);
        }

      result.synchronized =
         true;

      result.input_valid =
         true;

      result.succeeded =
         true;

      result.valid =
         true;

      string result_error =
         "";

      if(!FTSValidateConfirmationEvidenceCollectionResult(
            result,
            result_error))
        {
         result.succeeded =
            false;

         result.valid =
            false;

         result.error_message =
            result_error;

         error_message =
            result_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Collect using all supplied timeframe records.                   |
   //+------------------------------------------------------------------+
   bool Collect(
      SFTSConfirmationTimeframeInput           &timeframe_inputs[],
      SFTSConfirmationEvidenceCollectionResult &result,
      string                                   &error_message)
     {
      return(
         Collect(
            timeframe_inputs,
            ArraySize(
               timeframe_inputs),
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Collect from raw configured timeframe trend arrays.             |
   //+------------------------------------------------------------------+
   bool CollectConfigured(
      ENUM_FTS_MARKET_TREND                    &trends[],
      datetime                                 &evidence_times[],
      SFTSConfirmationEvidenceCollectionResult &result,
      string                                   &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      const int configured_count =
         m_alignment_engine.TimeframeCount();

      if(configured_count <= 0)
        {
         error_message =
            "Confirmation alignment has no configured timeframes.";

         result.error_message =
            error_message;

         return(false);
        }

      if(ArraySize(
            trends) <
            configured_count ||
         ArraySize(
            evidence_times) <
            configured_count)
        {
         error_message =
            "Configured Confirmation trend arrays are incomplete.";

         result.error_message =
            error_message;

         return(false);
        }

      SFTSConfirmationTimeframeInput inputs[];

      if(ArrayResize(
            inputs,
            configured_count) !=
         configured_count)
        {
         error_message =
            "Unable to allocate configured Confirmation timeframe inputs.";

         result.error_message =
            error_message;

         return(false);
        }

      for(int i = 0;
          i < configured_count;
          i++)
        {
         ENUM_TIMEFRAMES configured_timeframe =
            PERIOD_CURRENT;

         double configured_weight =
            0.0;

         bool configured_required =
            false;

         string timeframe_error =
            "";

         if(!m_alignment_engine.GetConfiguredTimeframe(
               i,
               configured_timeframe,
               configured_weight,
               configured_required,
               timeframe_error))
           {
            ArrayFree(
               inputs);

            error_message =
               timeframe_error;

            result.error_message =
               error_message;

            return(false);
           }

         inputs[i].Reset();

         inputs[i].symbol =
            m_symbol;

         inputs[i].timeframe =
            configured_timeframe;

         inputs[i].trend =
            trends[i];

         inputs[i].evidence_time =
            evidence_times[i];

         inputs[i].available =
            trends[i] !=
               FTS_TREND_UNKNOWN &&
            evidence_times[i] > 0;

         inputs[i].valid =
            true;
        }

      const bool collected =
         Collect(
            inputs,
            configured_count,
            result,
            error_message);

      ArrayFree(
         inputs);

      return(collected);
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
   //| Return execution timeframe.                                     |
   //+------------------------------------------------------------------+
   ENUM_TIMEFRAMES Timeframe()
     {
      return(m_timeframe);
     }

   //+------------------------------------------------------------------+
   //| Return Order Block selection policy.                            |
   //+------------------------------------------------------------------+
   ENUM_FTS_CONFIRMATION_ORDER_BLOCK_SELECTION
   OrderBlockSelection()
     {
      return(m_order_block_selection);
     }

   //+------------------------------------------------------------------+
   //| Return minimum accepted Order Block score.                      |
   //+------------------------------------------------------------------+
   double MinimumOrderBlockScore()
     {
      return(m_minimum_order_block_score);
     }
  };
  
  //+------------------------------------------------------------------+
//| Scheduled Confirmation execution audit.                         |
//+------------------------------------------------------------------+
struct SFTSConfirmationScheduledEvaluationAudit
  {
   ulong permit_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   datetime closed_bar_time;
   datetime reservation_time;
   datetime consumption_time;

   ENUM_FTS_SCHEDULE_PERMIT_STATE final_permit_state;
   ENUM_FTS_SCHEDULE_DECISION reservation_decision;
   ENUM_FTS_SCHEDULE_DECISION consumption_decision;

   string permit_fingerprint;
   string context_fingerprint;
   string order_block_fingerprint;
   string fvg_snapshot_fingerprint;

   bool permit_reserved;
   bool engine_evaluated;
   bool result_committed;
   bool permit_consumed;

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
      analysis_cycle_id=0;
      snapshot_generation=0;
      closed_bar_time=0;
      reservation_time=0;
      consumption_time=0;
      final_permit_state=FTS_SCHEDULE_PERMIT_NONE;
      reservation_decision=FTS_SCHEDULE_DECISION_NONE;
      consumption_decision=FTS_SCHEDULE_DECISION_NONE;
      permit_fingerprint="";
      context_fingerprint="";
      order_block_fingerprint="";
      fvg_snapshot_fingerprint="";
      permit_reserved=false;
      engine_evaluated=false;
      result_committed=false;
      permit_consumed=false;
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
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         closed_bar_time<=0 ||
         reservation_time<=0 ||
         consumption_time<reservation_time ||
         StringLen(permit_fingerprint)==0 ||
         StringLen(context_fingerprint)==0 ||
         StringLen(order_block_fingerprint)==0 ||
         StringLen(fvg_snapshot_fingerprint)==0 ||
         risk_approval_created ||
         broker_operation_performed ||
         trading_authority_enabled)
        {
         validation_error=
            "Scheduled Confirmation audit identity or safety state is invalid.";
         return(false);
        }

      if(successful &&
         (!permit_reserved ||
          !engine_evaluated ||
          !result_committed ||
          !permit_consumed ||
          final_permit_state!=FTS_SCHEDULE_PERMIT_CONSUMED))
        {
         validation_error=
            "Successful scheduled Confirmation lacks atomic permit consumption.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Complete institutional Confirmation Engine orchestrator.         |
//+------------------------------------------------------------------+
class CFTSConfirmationEngine : public CFTSModule
  {
private:
   string                                      m_symbol;
   ENUM_TIMEFRAMES                             m_timeframe;

   SFTSConfirmationEngineConfig                m_config;

   ENUM_FTS_CONFIRMATION_ORDER_BLOCK_SELECTION m_order_block_selection;
   ENUM_FTS_CONFIRMATION_STATE                 m_state;

   CFTSConfirmationEvidenceCollector            m_collector;
   CFTSConfirmationScoringEngine                m_scoring_engine;

   // Program 10 (Discovery Item D2 resolution): Confirmation is the sole, authoritative bias owner.
   // The bias engine is decoupled from Evaluate()/EvaluateScheduled()'s setup-specific preconditions
   // (bound Part 6G context, Order Block targeting, etc.) -- it holds the most recent standing
   // multi-timeframe alignment result, updated on its own cadence via EvaluateBias(), independent of
   // whether any setup-evaluation cycle has run.
   CFTSConfirmationTimeframeAlignmentEngine     m_bias_engine;
   SFTSConfirmationTimeframeAlignmentResult     m_latest_bias;
   bool                                         m_bias_available;

   SFTSConfirmationResult                       m_results[];

   SFTSConfirmationStatistics                   m_statistics;
   SFTSConfirmationEngineSnapshot               m_snapshot;
   SFTSConfirmationContextEvidence              m_bound_context;
   bool                                         m_context_bound;

   CFTSConfirmationEntrySchedulingCoordinator  *m_scheduling_coordinator;
   SFTSConfirmationSchedulePermit               m_active_schedule_permit;
   bool                                         m_schedule_permit_reserved;

   CFTSRuntimeContext                          *m_runtime_context;
   CFTSTimeframeEngine                         *m_timeframe_engine;
   CFTSMarketStructureEngine                   *m_structure_engine;
   CFTSLiquidityEngine                         *m_liquidity_engine;
   CFTSOrderBlockEngine                        *m_order_block_engine;

   CFTSLogger                                  *m_logger;
   CFTSErrorHandler                            *m_error_handler;
   CFTSPerformanceMonitor                      *m_performance_monitor;
   CFTSEventBus                                *m_event_bus;

   ulong                                        m_evaluation_cycle;
   ulong                                        m_next_persistent_confirmation_id;

   datetime                                     m_initialization_time;
   datetime                                     m_last_evaluation_time;
   datetime                                     m_last_success_time;
   datetime                                     m_last_failure_time;

   string                                       m_last_error;

   bool                                         m_configured;
   bool                                         m_initialized;
   bool                                         m_running;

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
   //| Validate configured dependency pointers and lifecycle states.   |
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

      if(m_order_block_engine == NULL)
        {
         error_message =
            "Order Block Engine dependency is required.";

         return(false);
        }

      if(!m_runtime_context.IsInitialized())
        {
         error_message =
            "Runtime Context is not initialized.";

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
            "Market Structure Engine is invalid.";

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
            "Liquidity Engine is invalid.";

         return(false);
        }

      if(!m_order_block_engine.IsInitialized() ||
         !m_order_block_engine.IsRunning())
        {
         error_message =
            "Order Block Engine is not initialized and running.";

         return(false);
        }

      if(!m_order_block_engine.IsValid())
        {
         error_message =
            "Order Block Engine is invalid.";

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
         FTS_CONFIRMATION_STATE_FAILED;

      if(m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_GENERAL,
            "ConfirmationEngine",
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
   //| Publish one Confirmation Engine event.                          |
   //+------------------------------------------------------------------+
   bool PublishResultEvent(
      SFTSConfirmationResult &result)
     {
      if(!m_config.publish_events ||
         m_event_bus == NULL)
         return(true);

      SFTSEvent event;
      event.Reset();

      event.type =
         FTS_EVENT_CUSTOM;

      event.priority =
         result.IsActionable() ?
         FTS_EVENT_PRIORITY_HIGH :
         FTS_EVENT_PRIORITY_NORMAL;

      event.dispatch_mode =
         FTS_EVENT_DISPATCH_SYNCHRONOUS;

      event.source =
         "ConfirmationEngine";

      event.symbol =
         result.symbol;

      event.timeframe =
         result.timeframe;

      event.datetime_value_1 =
         result.evaluation_time;

      event.datetime_value_2 =
         result.evidence_time;

      event.double_value_1 =
         result.score;

      event.double_value_2 =
         result.directional_advantage;

      event.integer_value_1 =
         (long)result.direction;

      event.integer_value_2 =
         (long)result.confidence;

      event.text_value_1 =
         result.IsActionable() ?
         "CONFIRMATION_ACTIONABLE" :
         result.rejected ?
         "CONFIRMATION_REJECTED" :
         "CONFIRMATION_NEUTRAL";

      event.text_value_2 =
         result.summary;

      string publish_error =
         "";

      if(m_event_bus.Publish(
            event,
            publish_error))
        {
         if(result.IsActionable())
            m_statistics.published_confirmation_events++;
         else
            m_statistics.published_rejection_events++;

         return(true);
        }

      m_statistics.publication_failures++;

      if(m_logger != NULL)
        {
         m_logger.Warn(
            FTS_CATEGORY_GENERAL,
            "ConfirmationEngine",
            StringFormat(
               "Confirmation event publication failed: %s",
               publish_error));
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether candidate duplicates one persistent result.      |
   //+------------------------------------------------------------------+
   bool IsDuplicateResult(
      SFTSConfirmationResult &candidate)
     {
      const int result_count =
         ArraySize(
            m_results);

      for(int i = 0;
          i < result_count;
          i++)
        {
         if(m_results[i].symbol !=
            candidate.symbol)
            continue;

         if(m_results[i].timeframe !=
            candidate.timeframe)
            continue;

         if(m_results[i].evidence_time !=
            candidate.evidence_time)
            continue;

         if(m_results[i].direction !=
            candidate.direction)
            continue;

         const ulong existing_order_block_id =
            m_results[i].order_block_evidence.valid ?
            m_results[i].order_block_evidence.order_block_id :
            0;

         const ulong candidate_order_block_id =
            candidate.order_block_evidence.valid ?
            candidate.order_block_evidence.order_block_id :
            0;

         if(existing_order_block_id !=
            candidate_order_block_id)
            continue;

         return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Assign a stable persistent confirmation ID.                     |
   //+------------------------------------------------------------------+
   bool AssignPersistentId(
      SFTSConfirmationResult &result,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_next_persistent_confirmation_id == 0)
        {
         error_message =
            "Persistent Confirmation identifier overflow.";

         return(false);
        }

      result.confirmation_id =
         m_next_persistent_confirmation_id;

      m_next_persistent_confirmation_id++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update classification and confidence statistics.               |
   //+------------------------------------------------------------------+
   void UpdateResultStatistics(
      SFTSConfirmationResult &result)
     {
      if(result.buy_confirmed)
        {
         m_statistics.buy_confirmations++;

         m_statistics.last_buy_confirmation_time =
            result.evaluation_time;
        }
      else if(result.sell_confirmed)
        {
         m_statistics.sell_confirmations++;

         m_statistics.last_sell_confirmation_time =
            result.evaluation_time;
        }
      else if(result.neutral)
        {
         m_statistics.neutral_results++;
        }
      else if(result.rejected)
        {
         m_statistics.rejected_results++;

         m_statistics.last_rejection_time =
            result.evaluation_time;
        }

      if(result.threshold_passed)
         m_statistics.threshold_passes++;
      else
         m_statistics.threshold_failures++;

      if(result.structural_veto)
         m_statistics.structural_vetoes++;

      for(int i = 0;
          i < result.rejection_count;
          i++)
        {
         switch(result.rejections[i].reason)
           {
            case FTS_CONFIRMATION_REJECTION_STRUCTURE_MISSING:
               m_statistics.structure_missing_rejections++;
               break;

            case FTS_CONFIRMATION_REJECTION_LIQUIDITY_MISSING:
               m_statistics.liquidity_missing_rejections++;
               break;

            case FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_MISSING:
            case FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_INVALID:
            case FTS_CONFIRMATION_REJECTION_ORDER_BLOCK_TERMINAL:
               m_statistics.order_block_missing_rejections++;
               break;

            case FTS_CONFIRMATION_REJECTION_TIMEFRAME_MISALIGNMENT:
               m_statistics.timeframe_alignment_rejections++;
               break;

            case FTS_CONFIRMATION_REJECTION_TOO_MANY_CONTRADICTIONS:
            case FTS_CONFIRMATION_REJECTION_STRUCTURE_CONTRADICTION:
            case FTS_CONFIRMATION_REJECTION_LIQUIDITY_CONTRADICTION:
               m_statistics.contradiction_rejections++;
               break;

            case FTS_CONFIRMATION_REJECTION_DIRECTIONAL_TIE:
               m_statistics.directional_tie_rejections++;
               break;

            case FTS_CONFIRMATION_REJECTION_STALE_EVIDENCE:
               m_statistics.stale_evidence_rejections++;
               break;

            default:
               break;
           }
        }

      switch(result.confidence)
        {
         case FTS_CONFIRMATION_CONFIDENCE_INSTITUTIONAL:
            m_statistics.institutional_confidence_results++;
            break;

         case FTS_CONFIRMATION_CONFIDENCE_VERY_HIGH:
            m_statistics.very_high_confidence_results++;
            break;

         case FTS_CONFIRMATION_CONFIDENCE_HIGH:
            m_statistics.high_confidence_results++;
            break;

         case FTS_CONFIRMATION_CONFIDENCE_MODERATE:
            m_statistics.moderate_confidence_results++;
            break;

         case FTS_CONFIRMATION_CONFIDENCE_LOW:
            m_statistics.low_confidence_results++;
            break;

         default:
            break;
        }

      if(m_statistics.successful_evaluations == 1)
        {
         m_statistics.highest_score =
            result.score;

         m_statistics.lowest_score =
            result.score;
        }
      else
        {
         if(result.score >
            m_statistics.highest_score)
            m_statistics.highest_score =
               result.score;

         if(result.score <
            m_statistics.lowest_score)
            m_statistics.lowest_score =
               result.score;
        }

      m_statistics.cumulative_score +=
         result.score;
     }

   //+------------------------------------------------------------------+
   //| Commit one unique confirmation result.                          |
   //+------------------------------------------------------------------+
   bool CommitResult(
      SFTSConfirmationResult &result,
      bool                   &duplicate,
      string                 &error_message)
     {
      duplicate =
         false;

      error_message =
         "";

      if(IsDuplicateResult(
            result))
        {
         duplicate =
            true;

         return(true);
        }

      if(ArraySize(
            m_results) >=
         FTS_MAX_CONFIRMATION_RESULTS)
        {
         error_message =
            "Persistent Confirmation result capacity has been reached.";

         return(false);
        }

      if(!AssignPersistentId(
            result,
            error_message))
         return(false);

      string result_error =
         "";

      if(!FTSValidateConfirmationResult(
            result,
            result_error))
        {
         error_message =
            StringFormat(
               "Persistent Confirmation result is invalid: %s",
               result_error);

         return(false);
        }

      const int current_count =
         ArraySize(
            m_results);

      if(ArrayResize(
            m_results,
            current_count+1) !=
         current_count+1)
        {
         error_message =
            "Unable to expand persistent Confirmation result storage.";

         return(false);
        }

      m_results[current_count] =
         result;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest persisted result index.                           |
   //+------------------------------------------------------------------+
   int LatestResultIndex()
     {
      const int result_count =
         ArraySize(
            m_results);

      if(result_count <= 0)
         return(-1);

      return(
         result_count-1);
     }

   //+------------------------------------------------------------------+
   //| Rebuild public engine snapshot.                                 |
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

      m_snapshot.result_count =
         (ulong)ArraySize(
            m_results);

      m_snapshot.initialization_time =
         m_initialization_time;

      m_snapshot.last_evaluation_time =
         m_last_evaluation_time;

      m_snapshot.last_success_time =
         m_last_success_time;

      m_snapshot.last_failure_time =
         m_last_failure_time;

      m_snapshot.confirmation_threshold =
         m_config.confirmation_threshold;

      m_snapshot.latest_direction =
         FTS_CONFIRMATION_DIRECTION_NONE;

      m_snapshot.latest_confidence =
         FTS_CONFIRMATION_CONFIDENCE_NONE;

      m_snapshot.latest_confirmation_time =
         0;

      m_snapshot.latest_score =
         0.0;

      m_snapshot.has_latest_result =
         false;

      m_snapshot.latest_result_actionable =
         false;

      const int latest_index =
         LatestResultIndex();

      if(latest_index >= 0)
        {
         m_snapshot.latest_direction =
            m_results[latest_index].direction;

         m_snapshot.latest_confidence =
            m_results[latest_index].confidence;

         m_snapshot.latest_confirmation_time =
            m_results[latest_index].evaluation_time;

         m_snapshot.latest_score =
            m_results[latest_index].score;

         m_snapshot.has_latest_result =
            true;

         m_snapshot.latest_result_actionable =
            m_results[latest_index].IsActionable();
        }

      m_snapshot.configured =
         m_configured;

      m_snapshot.initialized =
         m_initialized;

      m_snapshot.running =
         m_running;

      m_snapshot.valid =
         m_initialized &&
         m_collector.IsInitialized() &&
         m_scoring_engine.IsInitialized() &&
         m_runtime_context != NULL &&
         m_timeframe_engine != NULL &&
         m_structure_engine != NULL &&
         m_liquidity_engine != NULL &&
         m_order_block_engine != NULL;

      m_snapshot.operational =
         m_snapshot.valid &&
         m_running;

      m_snapshot.last_error =
         m_last_error;
     }

   //+------------------------------------------------------------------+
   //| Log completed result according to configuration.                |
   //+------------------------------------------------------------------+
   void LogResult(
      SFTSConfirmationResult &result)
     {
      if((result.rejected || result.neutral) && m_config.log_rejections)
        {
         int primary_policy=-1;
         for(int i=0;i<result.rejection_count;i++)
            if(result.rejections[i].hard_veto &&
               result.rejections[i].component==FTS_CONFIRMATION_COMPONENT_FINAL &&
               FTSConfirmationIsPolicyRejection(result.rejections[i].reason)) primary_policy=i;
         for(int i=0;i<result.rejection_count;i++)
           {
            if(primary_policy>=0 && i!=primary_policy) continue;
            PrintFormat("[Failure_To_Success] Confirmation rejection | id=%I64u cycle=%I64u generation=%I64u symbol=%s timeframe=%s score=%.2f actionable=false reason=%s hard_veto=%s | %s",
                        result.confirmation_id,result.context_evidence.analysis_cycle_id,
                        result.context_evidence.snapshot_generation,result.symbol,EnumToString(result.timeframe),
                        result.score,FTSConfirmationRejectionReasonToString(result.rejections[i].reason),
                        result.rejections[i].hard_veto ? "true" : "false",result.rejections[i].message);
           }
        }
      if(m_logger == NULL)
         return;

      if(result.IsActionable() &&
         m_config.log_confirmations)
        {
         m_logger.Info(
            FTS_CATEGORY_GENERAL,
            "ConfirmationEngine",
            StringFormat(
               "Actionable Confirmation: %s",
               FTSConfirmationResultToString(
                  result)));

         return;
        }

      if((result.rejected ||
          result.neutral) &&
         m_config.log_rejections)
        {
         m_logger.Warn(
            FTS_CATEGORY_GENERAL,
            "ConfirmationEngine",
            StringFormat(
               "Non-actionable Confirmation: %s",
               FTSConfirmationResultToString(
                  result)));

         return;
        }

      if(m_config.log_evaluations)
        {
         m_logger.Info(
            FTS_CATEGORY_GENERAL,
            "ConfirmationEngine",
            FTSConfirmationResultToString(
               result));
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSConfirmationEngine()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_order_block_selection =
         FTS_CONFIRMATION_ORDER_BLOCK_SELECT_STRONGEST;

      m_state =
         FTS_CONFIRMATION_STATE_UNINITIALIZED;

      m_scheduling_coordinator =
         NULL;

      m_active_schedule_permit.Reset();

      m_schedule_permit_reserved =
         false;

      m_runtime_context =
         NULL;

      m_timeframe_engine =
         NULL;

      m_structure_engine =
         NULL;

      m_liquidity_engine =
         NULL;

      m_order_block_engine =
         NULL;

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

      m_next_persistent_confirmation_id =
         1;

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

      m_config.SetDefaults();
      m_statistics.Reset();
      m_snapshot.Reset();
      m_bound_context.Reset();
      m_context_bound=false;

      m_latest_bias.Reset();
      m_bias_available=false;

      ArrayFree(
         m_results);
     }

   //+------------------------------------------------------------------+
   //| Return module name.                                             |
   //+------------------------------------------------------------------+
   virtual string Name()
     {
      return(
         "ConfirmationEngine");
     }

   //+------------------------------------------------------------------+
   //| Configure Confirmation Engine and dependencies.                 |
   //+------------------------------------------------------------------+
   bool Configure(
      const string                                      symbol,
      const ENUM_TIMEFRAMES                             timeframe,
      SFTSConfirmationEngineConfig                     &configuration,
      const ENUM_FTS_CONFIRMATION_ORDER_BLOCK_SELECTION order_block_selection,
      CFTSRuntimeContext                               *runtime_context,
      CFTSTimeframeEngine                              *timeframe_engine,
      CFTSMarketStructureEngine                        *structure_engine,
      CFTSLiquidityEngine                              *liquidity_engine,
      CFTSOrderBlockEngine                             *order_block_engine,
      CFTSLogger                                       *logger,
      CFTSErrorHandler                                 *error_handler,
      CFTSPerformanceMonitor                           *performance_monitor,
      CFTSEventBus                                     *event_bus,
      string                                           &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Confirmation Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Confirmation Engine symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Confirmation Engine timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(order_block_selection !=
            FTS_CONFIRMATION_ORDER_BLOCK_SELECT_STRONGEST &&
         order_block_selection !=
            FTS_CONFIRMATION_ORDER_BLOCK_SELECT_NEAREST)
        {
         error_message =
            "Confirmation Engine Order Block selection policy is invalid.";

         return(false);
        }

      if(runtime_context == NULL ||
         timeframe_engine == NULL ||
         structure_engine == NULL ||
         liquidity_engine == NULL ||
         order_block_engine == NULL)
        {
         error_message =
            "Confirmation Engine core dependencies cannot be null.";

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_order_block_selection =
         order_block_selection;

      m_runtime_context =
         runtime_context;

      m_timeframe_engine =
         timeframe_engine;

      m_structure_engine =
         structure_engine;

      m_liquidity_engine =
         liquidity_engine;

      m_order_block_engine =
         order_block_engine;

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
         FTS_CONFIRMATION_STATE_CONFIGURED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize Confirmation Engine subcomponents.                   |
   //+------------------------------------------------------------------+
   virtual bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Confirmation Engine is already initialized.";

         return(false);
        }

      if(!m_configured)
        {
         error_message =
            "Confirmation Engine has not been configured.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_state =
         FTS_CONFIRMATION_STATE_INITIALIZING;

      m_statistics.Reset();

      ArrayFree(
         m_results);

      if(!m_collector.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            m_order_block_selection,
            m_timeframe_engine,
            m_structure_engine,
            m_liquidity_engine,
            m_order_block_engine,
            error_message))
        {
         return(
            RecordFailure(
               "Initialize.EvidenceCollector",
               error_message));
        }

      if(!m_scoring_engine.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         m_collector.Shutdown();

         return(
            RecordFailure(
               "Initialize.ScoringEngine",
               error_message));
        }

      if(!m_bias_engine.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         m_scoring_engine.Shutdown();
         m_collector.Shutdown();

         return(
            RecordFailure(
               "Initialize.BiasEngine",
               error_message));
        }

      m_latest_bias.Reset();
      m_bias_available=false;

      m_evaluation_cycle =
         0;

      m_next_persistent_confirmation_id =
         1;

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
         FTS_CONFIRMATION_STATE_INITIALIZED;

      if(m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "ConfirmationEngine.Evaluate",
            "ConfirmationEngine",
            250000);

         m_performance_monitor.RegisterMetric(
            "ConfirmationEngine.Collect",
            "ConfirmationEngine",
            175000);

         m_performance_monitor.RegisterMetric(
            "ConfirmationEngine.Score",
            "ConfirmationEngine",
            75000);
        }

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "ConfirmationEngine",
            StringFormat(
               "Initialized symbol=%s timeframe=%s threshold=%.2f "
               "weights=[structure=%.2f liquidity=%.2f order_block=%.2f "
               "timeframes=%.2f] selection=%s",
               m_symbol,
               EnumToString(
                  m_timeframe),
               m_config.confirmation_threshold,
               m_config.structure_weight,
               m_config.liquidity_weight,
               m_config.order_block_weight,
               m_config.timeframe_alignment_weight,
               FTSConfirmationOrderBlockSelectionToString(
                  m_order_block_selection)));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start Confirmation Engine.                                      |
   //+------------------------------------------------------------------+
   virtual bool Start(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Confirmation Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Confirmation Engine is already running.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_running =
         true;

      m_state =
         FTS_CONFIRMATION_STATE_RUNNING;

      m_last_error =
         "";

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop while preserving persistent results.                       |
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
         FTS_CONFIRMATION_STATE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Bind the running scheduling authority.                         |
   //+------------------------------------------------------------------+
   bool BindSchedulingCoordinator(
      CFTSConfirmationEntrySchedulingCoordinator *coordinator,
      string                                     &error_message)
     {
      error_message="";

      if(coordinator==NULL)
        {
         error_message=
            "Confirmation scheduling coordinator pointer cannot be null.";
         return(false);
        }

      if(!coordinator.IsRunning())
        {
         error_message=
            "Confirmation scheduling coordinator must be running before binding.";
         return(false);
        }

      m_scheduling_coordinator=coordinator;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Bind committed Part 6G context for the next evaluation cycle.  |
   //+------------------------------------------------------------------+
   bool BindCommittedContext(
      SFTSConfirmationContextEvidence &context,
      string                          &error_message)
     {
      error_message="";

      if(!m_initialized || !m_running)
        {
         error_message=
            "Confirmation Engine must be initialized and running before context binding.";
         return(false);
        }

      string validation_error="";
      if(!context.Validate(validation_error))
        {
         error_message=
            StringFormat(
               "Committed Confirmation context is invalid: %s",
               validation_error);
         return(false);
        }

      if(context.symbol!=m_symbol ||
         context.timeframe!=m_timeframe)
        {
         error_message=
            "Committed Confirmation context symbol or timeframe is mismatched.";
         return(false);
        }

      m_bound_context=context;
      m_context_bound=true;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear bound context after a rejected or abandoned cycle.       |
   //+------------------------------------------------------------------+
   void ClearCommittedContext()
     {
      m_bound_context.Reset();
      m_context_bound=false;
     }

   //+------------------------------------------------------------------+
   //| Reserve, evaluate, and consume one Confirmation permit.        |
   //+------------------------------------------------------------------+
   bool EvaluateScheduled(
      const SFTSConfirmationSchedulePermit &issued_permit,
      const datetime reservation_time,
      const datetime consumption_time,
      SFTSConfirmationTimeframeInput &timeframe_inputs[],
      const int timeframe_input_count,
      SFTSConfirmationResult &result,
      SFTSConfirmationScheduledEvaluationAudit &audit,
      string &error_message)
     {
      result.Reset();
      audit.Reset();
      error_message="";

      if(!m_initialized || !m_running)
        {
         error_message=
            "Confirmation Engine must be initialized and running.";
         audit.error_message=error_message;
         return(false);
        }

      if(m_scheduling_coordinator==NULL ||
         !m_scheduling_coordinator.IsRunning())
        {
         error_message=
            "Running Confirmation scheduling coordinator is not bound.";
         audit.error_message=error_message;
         return(false);
        }

      string permit_error="";
      if(!issued_permit.Validate(permit_error))
        {
         error_message=
            "Issued Confirmation permit is invalid: "+permit_error;
         audit.error_message=error_message;
         return(false);
        }

      if(issued_permit.state!=FTS_SCHEDULE_PERMIT_ISSUED)
        {
         error_message=
            "Confirmation permit must be ISSUED before reservation.";
         audit.error_message=error_message;
         return(false);
        }

      if(!m_context_bound)
        {
         error_message=
            "Committed Part 6G context must be bound before scheduled Confirmation.";
         audit.error_message=error_message;
         return(false);
        }

      if(issued_permit.cycle.analysis_cycle_id!=m_bound_context.analysis_cycle_id ||
         issued_permit.cycle.snapshot_generation!=m_bound_context.snapshot_generation ||
         issued_permit.cycle.closed_bar_time!=m_bound_context.closed_bar_time ||
         issued_permit.cycle.symbol!=m_bound_context.symbol ||
         issued_permit.cycle.timeframe!=m_bound_context.timeframe ||
         issued_permit.context_fingerprint!=m_bound_context.context_fingerprint ||
         issued_permit.fvg_snapshot_fingerprint!=
            m_bound_context.fvg_snapshot_fingerprint)
        {
         error_message=
            "Confirmation permit and committed context provenance are mismatched.";
         audit.error_message=error_message;
         return(false);
        }

      if(reservation_time<issued_permit.issued_time ||
         consumption_time<reservation_time)
        {
         error_message=
            "Confirmation reservation must not precede issuance, and consumption must not precede reservation.";
         audit.error_message=error_message;
         return(false);
        }

      audit.permit_id=issued_permit.permit_id;
      audit.analysis_cycle_id=issued_permit.cycle.analysis_cycle_id;
      audit.snapshot_generation=issued_permit.cycle.snapshot_generation;
      audit.closed_bar_time=issued_permit.cycle.closed_bar_time;
      audit.reservation_time=reservation_time;
      audit.consumption_time=consumption_time;
      audit.permit_fingerprint=issued_permit.permit_fingerprint;
      audit.context_fingerprint=issued_permit.context_fingerprint;
      audit.order_block_fingerprint=issued_permit.order_block_fingerprint;
      audit.fvg_snapshot_fingerprint=
         issued_permit.fvg_snapshot_fingerprint;

      SFTSConfirmationSchedulePermit reserved_permit;
      SFTSSchedulingResult reservation_result;
      reserved_permit.Reset();
      reservation_result.Reset();

      string scheduler_error="";
      if(!m_scheduling_coordinator.ReserveConfirmationPermit(
            issued_permit.permit_id,
            reservation_time,
            reserved_permit,
            reservation_result,
            scheduler_error))
        {
         error_message=
            "Confirmation permit reservation failed: "+scheduler_error;
         audit.error_message=error_message;
         return(false);
        }

      audit.reservation_decision=reservation_result.decision;
      audit.final_permit_state=reserved_permit.state;

      if(!reservation_result.valid ||
         !reservation_result.successful ||
         reserved_permit.state!=FTS_SCHEDULE_PERMIT_RESERVED)
        {
         error_message=
            "Confirmation permit was not reservable: "+
            reservation_result.message;
         audit.error_message=error_message;
         audit.valid=true;
         return(false);
        }

      m_active_schedule_permit=reserved_permit;
      m_schedule_permit_reserved=true;
      audit.permit_reserved=true;

      string evaluation_error="";
      const bool evaluated=
         Evaluate(
            timeframe_inputs,
            timeframe_input_count,
            result,
            evaluation_error);

      audit.engine_evaluated=evaluated;
      audit.result_committed=
         evaluated &&
         result.valid &&
         result.context_evidence.context_fingerprint==
            issued_permit.context_fingerprint &&
         result.context_evidence.fvg_snapshot_fingerprint==
            issued_permit.fvg_snapshot_fingerprint;

      SFTSConfirmationSchedulePermit final_permit;
      SFTSSchedulingResult consumption_result;
      final_permit.Reset();
      consumption_result.Reset();

      string consumption_error="";
      const bool finalized=
         m_scheduling_coordinator.ConsumeConfirmationPermit(
            issued_permit.permit_id,
            consumption_time,
            evaluated && audit.result_committed,
            final_permit,
            consumption_result,
            consumption_error);

      audit.consumption_decision=consumption_result.decision;
      audit.final_permit_state=final_permit.state;
      audit.permit_consumed=
         finalized &&
         consumption_result.valid &&
         consumption_result.successful &&
         final_permit.state==FTS_SCHEDULE_PERMIT_CONSUMED;

      m_active_schedule_permit.Reset();
      m_schedule_permit_reserved=false;

      if(!evaluated)
        {
         ClearCommittedContext();

         if(StringLen(evaluation_error)>0)
            error_message=evaluation_error;
         else if(StringLen(m_last_error)>0)
            error_message=m_last_error;
         else if(StringLen(result.error_message)>0)
            error_message=result.error_message;
         else
            error_message=
               "Scheduled Confirmation evaluation failed without diagnostic detail.";

         if(!finalized && StringLen(consumption_error)>0)
            error_message+=" Permit finalization failed: "+consumption_error;

         audit.error_message=error_message;
         audit.valid=true;
         return(false);
        }

      if(!audit.permit_consumed)
        {
         error_message=
            StringLen(consumption_error)>0 ?
            "Confirmation result committed but permit consumption failed: "+
            consumption_error :
            "Confirmation result committed but permit was not consumed.";

         audit.error_message=error_message;
         audit.valid=true;
         return(false);
        }

      audit.successful=true;
      audit.valid=true;
      audit.message=
         "Confirmation evaluated from one committed closed-bar permit and consumed it.";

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

   bool EvaluateScheduled(
      const SFTSConfirmationSchedulePermit &issued_permit,
      const datetime reservation_time,
      const datetime consumption_time,
      SFTSConfirmationTimeframeInput &timeframe_inputs[],
      SFTSConfirmationResult &result,
      SFTSConfirmationScheduledEvaluationAudit &audit,
      string &error_message)
     {
      return(
         EvaluateScheduled(
            issued_permit,
            reservation_time,
            consumption_time,
            timeframe_inputs,
            ArraySize(timeframe_inputs),
            result,
            audit,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Evaluate one synchronized Confirmation cycle.                   |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSConfirmationTimeframeInput &timeframe_inputs[],
      const int                       timeframe_input_count,
      SFTSConfirmationResult         &result,
      string                         &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Confirmation Engine must be initialized and running.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
        {
         return(
            RecordFailure(
               "Evaluate.Dependencies",
               error_message));
        }

      if(!m_context_bound)
        {
         error_message=
            "No committed Part 6G context is bound to this Confirmation cycle.";
         return(
            RecordFailure(
               "Evaluate.Context",
               error_message));
        }

      const ulong evaluation_started =
         GetMicrosecondCount();

      m_evaluation_cycle++;

      m_statistics.evaluation_attempts++;

      const datetime evaluation_time =
         SafeCurrentTime();

      SFTSConfirmationEvidenceCollectionResult collection_result;
      collection_result.Reset();

      const ulong collection_started =
         GetMicrosecondCount();

      const bool collected =
         m_collector.Collect(
            timeframe_inputs,
            timeframe_input_count,
            collection_result,
            error_message);

      const bool policy_rejected=
         !collected &&
         FTSConfirmationIsPolicyRejection(collection_result.policy_rejection);

      RecordPerformance(
         "ConfirmationEngine.Collect",
         collection_started,
         collected || policy_rejected);

      if(!collected && !policy_rejected)
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "ConfirmationEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.Collect",
               error_message));
        }

      if(policy_rejected)
        {
         // Reset every supplied flag and value, retaining only this collection's
         // identity and typed rejection. Scoring still validates bound context.
         collection_result.scoring_input.Reset();
         collection_result.scoring_input.symbol=collection_result.symbol;
         collection_result.scoring_input.timeframe=collection_result.timeframe;
         collection_result.scoring_input.reference_time=collection_result.reference_time;
         collection_result.scoring_input.policy_rejection=collection_result.policy_rejection;
         collection_result.scoring_input.policy_message=collection_result.error_message;
         collection_result.scoring_input.valid=true;
         error_message="";
        }

      // Part 6G ownership: the scoring engine validates the complete
      // Confirmation result, so the committed context must be present
      // before scoring begins, not attached after scoring returns.
      collection_result.scoring_input.context_evidence =
         m_bound_context;
      collection_result.scoring_input.context_supplied =
         true;

      SFTSConfirmationScoringOperationResult scoring_result;
      scoring_result.Reset();

      const ulong scoring_started =
         GetMicrosecondCount();

      const bool scored =
         m_scoring_engine.Evaluate(
            collection_result.scoring_input,
            scoring_result,
            error_message);

      RecordPerformance(
         "ConfirmationEngine.Score",
         scoring_started,
         scored);

      if(!scored)
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "ConfirmationEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.Score",
               error_message));
        }

      SFTSConfirmationResult persistent_result =
         scoring_result.confirmation;

      if(persistent_result.context_evidence.context_fingerprint !=
            m_bound_context.context_fingerprint)
        {
         error_message =
            "Confirmation scoring result lost committed Part 6G context ownership.";
         m_statistics.failed_evaluations++;
         RecordPerformance(
            "ConfirmationEngine.Evaluate",
            evaluation_started,
            false);
         return(
            RecordFailure(
               "Evaluate.ContextOwnership",
               error_message));
        }

      if(persistent_result.context_evidence.closed_bar_time!=
         collection_result.scoring_input.reference_time &&
         persistent_result.context_evidence.evidence_time>
         persistent_result.evaluation_time)
        {
         error_message=
            "Committed Part 6G context is newer than the Confirmation evaluation.";
         m_statistics.failed_evaluations++;
         RecordPerformance(
            "ConfirmationEngine.Evaluate",
            evaluation_started,
            false);
         return(
            RecordFailure(
               "Evaluate.ContextFreshness",
               error_message));
        }

      bool duplicate =
         false;

      if(!CommitResult(
            persistent_result,
            duplicate,
            error_message))
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "ConfirmationEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.Commit",
               error_message));
        }

      result =
         persistent_result;

      m_bound_context.Reset();
      m_context_bound=false;

      m_statistics.successful_evaluations++;

      m_statistics.last_evaluation_time =
         evaluation_time;

      m_statistics.last_success_time =
         evaluation_time;

      m_last_evaluation_time =
         evaluation_time;

      m_last_success_time =
         evaluation_time;

      m_last_error =
         "";

      if(!duplicate)
        {
         UpdateResultStatistics(
            result);

         LogResult(
            result);

         PublishResultEvent(
            result);
        }

      m_state =
         FTS_CONFIRMATION_STATE_RUNNING;

      UpdateSnapshot();

      RecordPerformance(
         "ConfirmationEngine.Evaluate",
         evaluation_started,
         true);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate using all supplied timeframe records.                  |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSConfirmationTimeframeInput &timeframe_inputs[],
      SFTSConfirmationResult         &result,
      string                         &error_message)
     {
      return(
         Evaluate(
            timeframe_inputs,
            ArraySize(
               timeframe_inputs),
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Evaluate configured timeframe trend arrays.                     |
   //+------------------------------------------------------------------+
   bool EvaluateConfigured(
      ENUM_FTS_MARKET_TREND  &trends[],
      datetime               &evidence_times[],
      SFTSConfirmationResult &result,
      string                 &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Confirmation Engine must be initialized and running.";

         return(false);
        }

      const int configured_count =
         m_config.alignment_timeframe_count;

      if(configured_count <= 0)
        {
         error_message =
            "Confirmation Engine has no configured alignment timeframes.";

         return(false);
        }

      if(ArraySize(
            trends) <
            configured_count ||
         ArraySize(
            evidence_times) <
            configured_count)
        {
         error_message =
            "Configured Confirmation trend arrays are incomplete.";

         return(false);
        }

      SFTSConfirmationTimeframeInput inputs[];

      if(ArrayResize(
            inputs,
            configured_count) !=
         configured_count)
        {
         error_message =
            "Unable to allocate Confirmation configured timeframe inputs.";

         return(false);
        }

      for(int i = 0;
          i < configured_count;
          i++)
        {
         inputs[i].Reset();

         inputs[i].symbol =
            m_symbol;

         inputs[i].timeframe =
            FTSResolveTimeframe(
               m_config.alignment_timeframes[i]);

         inputs[i].trend =
            trends[i];

         inputs[i].evidence_time =
            evidence_times[i];

         inputs[i].available =
            trends[i] !=
               FTS_TREND_UNKNOWN &&
            evidence_times[i] > 0;

         inputs[i].valid =
            true;
        }

      const bool evaluated =
         Evaluate(
            inputs,
            configured_count,
            result,
            error_message);

      ArrayFree(
         inputs);

      return(evaluated);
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
            "Confirmation Engine is not initialized.";

         return(false);
        }

      ArrayFree(
         m_results);

      m_bound_context.Reset();
      m_context_bound=false;
      m_active_schedule_permit.Reset();
      m_schedule_permit_reserved=false;

      m_statistics.Reset();

      m_statistics.initialization_time =
         m_initialization_time;

      m_evaluation_cycle =
         0;

      m_next_persistent_confirmation_id =
         1;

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
         FTS_CONFIRMATION_STATE_RUNNING :
         FTS_CONFIRMATION_STATE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down Confirmation Engine.                                  |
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
      m_bias_engine.Shutdown();
      m_collector.Shutdown();

      m_latest_bias.Reset();
      m_bias_available=false;

      ArrayFree(
         m_results);

      m_statistics.Reset();

      m_runtime_context =
         NULL;

      m_timeframe_engine =
         NULL;

      m_structure_engine =
         NULL;

      m_liquidity_engine =
         NULL;

      m_order_block_engine =
         NULL;

      m_logger =
         NULL;

      m_error_handler =
         NULL;

      m_performance_monitor =
         NULL;

      m_event_bus =
         NULL;

      m_bound_context.Reset();
      m_context_bound=false;
      m_active_schedule_permit.Reset();
      m_schedule_permit_reserved=false;
      m_scheduling_coordinator=NULL;

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_evaluation_cycle =
         0;

      m_next_persistent_confirmation_id =
         1;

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
         FTS_CONFIRMATION_STATE_SHUTDOWN;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Program 10 (Discovery Item D2 resolution): update the standing   |
   //| multi-timeframe bias state. Deliberately independent of          |
   //| Evaluate()/EvaluateScheduled() -- no bound Part 6G context, no   |
   //| Order Block/Liquidity/Structure evidence, and no scheduling      |
   //| permit are required, since CFTSConfirmationTimeframeAlignmentEngine|
   //| has no such dependency (Program 10 Phase 02). Callers may invoke |
   //| this on their own cadence (e.g. once per closed execution-       |
   //| timeframe bar) independent of whether a setup-evaluation cycle   |
   //| has run.                                                        |
   //+------------------------------------------------------------------+
   bool EvaluateBias(
      SFTSConfirmationTimeframeInput            &timeframe_inputs[],
      const int                                  timeframe_input_count,
      SFTSConfirmationTimeframeAlignmentResult  &result,
      string                                    &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Confirmation Engine must be initialized and running.";

         return(false);
        }

      if(!m_bias_engine.BuildAlignment(
            timeframe_inputs,
            timeframe_input_count,
            SafeCurrentTime(),
            result,
            error_message))
         return(false);

      m_latest_bias =
         result;

      m_bias_available =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return the most recent standing bias result, if any has been     |
   //| computed via EvaluateBias() since the last Initialize()/Shutdown().|
   //+------------------------------------------------------------------+
   bool LatestBias(
      SFTSConfirmationTimeframeAlignmentResult &result) const
     {
      if(!m_bias_available)
         return(false);

      result =
         m_latest_bias;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Convenience accessor: the standing bias direction alone          |
   //| (BULLISH/BEARISH/NEUTRAL/CONTRADICTORY), or NONE if unavailable  |
   //| or no directional evidence exists.                               |
   //+------------------------------------------------------------------+
   ENUM_FTS_CONFIRMATION_EVIDENCE_DIRECTION LatestBiasDirection() const
     {
      if(!m_bias_available)
         return(
            FTS_CONFIRMATION_EVIDENCE_NONE);

      return(
         m_latest_bias.alignment.dominant_direction);
     }

   //+------------------------------------------------------------------+
   //| Whether a standing bias result is currently available.           |
   //+------------------------------------------------------------------+
   bool BiasAvailable() const
     {
      return(
         m_bias_available);
     }

   //+------------------------------------------------------------------+
   //| Change Order Block selection policy.                            |
   //+------------------------------------------------------------------+
   bool SetOrderBlockSelection(
      const ENUM_FTS_CONFIRMATION_ORDER_BLOCK_SELECTION selection,
      string                                           &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Confirmation Engine is not initialized.";

         return(false);
        }

      if(!m_collector.SetOrderBlockSelection(
            selection,
            error_message))
         return(false);

      m_order_block_selection =
         selection;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return result by persistent array index.                        |
   //+------------------------------------------------------------------+
   bool GetResult(
      const int               index,
      SFTSConfirmationResult &result,
      string                 &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Confirmation Engine is not initialized.";

         return(false);
        }

      const int result_count =
         ArraySize(
            m_results);

      if(index < 0 ||
         index >= result_count)
        {
         error_message =
            StringFormat(
               "Confirmation result index %d is unavailable. Count=%d.",
               index,
               result_count);

         return(false);
        }

      result =
         m_results[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest persistent result.                                |
   //+------------------------------------------------------------------+
   bool GetLatestResult(
      SFTSConfirmationResult &result,
      string                 &error_message)
     {
      result.Reset();

      error_message =
         "";

      const int latest_index =
         LatestResultIndex();

      if(latest_index < 0)
        {
         error_message =
            "No persistent Confirmation result is available.";

         return(false);
        }

      result =
         m_results[latest_index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest actionable result of requested direction.         |
   //+------------------------------------------------------------------+
   bool GetLatestActionableResult(
      const ENUM_FTS_CONFIRMATION_DIRECTION direction,
      SFTSConfirmationResult               &result,
      string                               &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(direction !=
            FTS_CONFIRMATION_BUY &&
         direction !=
            FTS_CONFIRMATION_SELL)
        {
         error_message =
            "Actionable Confirmation query direction must be BUY or SELL.";

         return(false);
        }

      const int result_count =
         ArraySize(
            m_results);

      for(int i =
            result_count-1;
          i >= 0;
          i--)
        {
         if(!m_results[i].IsActionable())
            continue;

         if(m_results[i].direction !=
            direction)
            continue;

         result =
            m_results[i];

         return(true);
        }

      error_message =
         StringFormat(
            "No actionable %s Confirmation result is available.",
            FTSConfirmationDirectionToString(
               direction));

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return latest actionable BUY result.                            |
   //+------------------------------------------------------------------+
   bool GetLatestBuyResult(
      SFTSConfirmationResult &result,
      string                 &error_message)
     {
      return(
         GetLatestActionableResult(
            FTS_CONFIRMATION_BUY,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest actionable SELL result.                           |
   //+------------------------------------------------------------------+
   bool GetLatestSellResult(
      SFTSConfirmationResult &result,
      string                 &error_message)
     {
      return(
         GetLatestActionableResult(
            FTS_CONFIRMATION_SELL,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent Confirmation history.                  |
   //+------------------------------------------------------------------+
   bool CopyResults(
      SFTSConfirmationResult &destination[],
      int                    &copied_count,
      string                 &error_message)
     {
      ArrayFree(
         destination);

      copied_count =
         0;

      error_message =
         "";

      const int result_count =
         ArraySize(
            m_results);

      if(result_count <= 0)
        {
         error_message =
            "No persistent Confirmation results are available.";

         return(false);
        }

      if(ArrayResize(
            destination,
            result_count) !=
         result_count)
        {
         error_message =
            "Unable to allocate Confirmation result destination array.";

         return(false);
        }

      for(int i = 0;
          i < result_count;
          i++)
        {
         destination[i] =
            m_results[i];
        }

      copied_count =
         result_count;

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
            "Confirmation Engine is not initialized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_snapshot.valid)
        {
         health_message =
            "Confirmation Engine internal state is invalid.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_state ==
         FTS_CONFIRMATION_STATE_FAILED)
        {
         health_message =
            StringFormat(
               "Confirmation Engine failed: %s",
               m_last_error);

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_running)
        {
         health_message =
            "Confirmation Engine is stopped.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(!m_snapshot.has_latest_result)
        {
         health_message =
            "Confirmation Engine is running but has no evaluated result.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(!m_snapshot.latest_result_actionable)
        {
         health_message =
            "Confirmation Engine is healthy; latest result is non-actionable.";

         return(
            FTS_MODULE_HEALTH_HEALTHY);
        }

      health_message =
         "Confirmation Engine is healthy with an actionable latest result.";

      return(
         FTS_MODULE_HEALTH_HEALTHY);
     }

   //+------------------------------------------------------------------+
   //| Return current public snapshot.                                 |
   //+------------------------------------------------------------------+
   SFTSConfirmationEngineSnapshot Snapshot()
     {
      UpdateSnapshot();

      return(m_snapshot);
     }

   //+------------------------------------------------------------------+
   //| Return cumulative statistics.                                   |
   //+------------------------------------------------------------------+
   SFTSConfirmationStatistics Statistics()
     {
      return(m_statistics);
     }

   //+------------------------------------------------------------------+
   //| Return current configuration.                                   |
   //+------------------------------------------------------------------+
   SFTSConfirmationEngineConfig Configuration()
     {
      return(m_config);
     }

   //+------------------------------------------------------------------+
   //| Return persistent result count.                                 |
   //+------------------------------------------------------------------+
   int ResultCount()
     {
      return(
         ArraySize(
            m_results));
     }

   //+------------------------------------------------------------------+
   //| Return evaluation cycle.                                        |
   //+------------------------------------------------------------------+
   ulong EvaluationCycle()
     {
      return(m_evaluation_cycle);
     }

   //+------------------------------------------------------------------+
   //| Return lifecycle state.                                         |
   //+------------------------------------------------------------------+
   ENUM_FTS_CONFIRMATION_STATE State()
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
   //| Return concise engine summary.                                  |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      UpdateSnapshot();

      return(
         StringFormat(
            "state=%s symbol=%s timeframe=%s cycle=%I64u results=%I64u "
            "latest_direction=%s latest_confidence=%s latest_score=%.2f "
            "threshold=%.2f latest_actionable=%s configured=%s "
            "initialized=%s running=%s operational=%s valid=%s "
            "evaluations=%I64u successful=%I64u failed=%I64u "
            "buy=%I64u sell=%I64u neutral=%I64u rejected=%I64u "
            "average_score=%.2f highest_score=%.2f lowest_score=%.2f "
            "selection=%s last_error=%s",
            FTSConfirmationStateToString(
               m_state),
            m_symbol,
            EnumToString(
               m_timeframe),
            m_evaluation_cycle,
            m_snapshot.result_count,
            FTSConfirmationDirectionToString(
               m_snapshot.latest_direction),
            FTSConfirmationConfidenceToString(
               m_snapshot.latest_confidence),
            m_snapshot.latest_score,
            m_snapshot.confirmation_threshold,
            m_snapshot.latest_result_actionable ?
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
            m_statistics.buy_confirmations,
            m_statistics.sell_confirmations,
            m_statistics.neutral_results,
            m_statistics.rejected_results,
            m_statistics.AverageScore(),
            m_statistics.highest_score,
            m_statistics.lowest_score,
            FTSConfirmationOrderBlockSelectionToString(
               m_order_block_selection),
            m_last_error));
     }
  };
  
  //+------------------------------------------------------------------+
//| Persistent Confirmation result-history contract.                 |
//+------------------------------------------------------------------+
struct SFTSConfirmationHistory
  {
   SFTSConfirmationResult results[];

   int                    copied_count;
   int                    actionable_count;
   int                    buy_count;
   int                    sell_count;
   int                    neutral_count;
   int                    rejected_count;
   int                    structural_veto_count;
   int                    threshold_pass_count;
   int                    threshold_failure_count;

   datetime               first_evaluation_time;
   datetime               last_evaluation_time;
   datetime               latest_actionable_time;

   double                 highest_score;
   double                 lowest_score;
   double                 average_score;

   bool                   valid;

   string                 error_message;

   //+------------------------------------------------------------------+
   //| Reset history.                                                  |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         results);

      copied_count =
         0;

      actionable_count =
         0;

      buy_count =
         0;

      sell_count =
         0;

      neutral_count =
         0;

      rejected_count =
         0;

      structural_veto_count =
         0;

      threshold_pass_count =
         0;

      threshold_failure_count =
         0;

      first_evaluation_time =
         0;

      last_evaluation_time =
         0;

      latest_actionable_time =
         0;

      highest_score =
         0.0;

      lowest_score =
         0.0;

      average_score =
         0.0;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether an indexed result exists.                        |
   //+------------------------------------------------------------------+
   bool HasResult(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < copied_count &&
         index < ArraySize(
            results));
     }
  };

//+------------------------------------------------------------------+
//| Current downstream Confirmation state.                           |
//+------------------------------------------------------------------+
struct SFTSConfirmationStateResult
  {
   string                           symbol;
   ENUM_TIMEFRAMES                  timeframe;

   SFTSConfirmationResult           latest_result;
   SFTSConfirmationResult           latest_buy_result;
   SFTSConfirmationResult           latest_sell_result;

   ENUM_FTS_CONFIRMATION_DIRECTION  latest_direction;
   ENUM_FTS_CONFIRMATION_CONFIDENCE latest_confidence;

   double                           latest_score;
   double                           threshold;

   bool                             has_latest_result;
   bool                             has_latest_buy;
   bool                             has_latest_sell;
   bool                             latest_actionable;
   bool                             buy_available;
   bool                             sell_available;
   bool                             operational;
   bool                             valid;

   string                           error_message;

   //+------------------------------------------------------------------+
   //| Reset current state.                                            |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      latest_result.Reset();
      latest_buy_result.Reset();
      latest_sell_result.Reset();

      latest_direction =
         FTS_CONFIRMATION_DIRECTION_NONE;

      latest_confidence =
         FTS_CONFIRMATION_CONFIDENCE_NONE;

      latest_score =
         0.0;

      threshold =
         0.0;

      has_latest_result =
         false;

      has_latest_buy =
         false;

      has_latest_sell =
         false;

      latest_actionable =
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
//| Complete Confirmation Engine diagnostic report.                  |
//+------------------------------------------------------------------+
struct SFTSConfirmationDiagnosticReport
  {
   SFTSConfirmationEngineSnapshot snapshot;
   SFTSConfirmationStatistics     statistics;
   SFTSConfirmationEngineConfig   configuration;

   ENUM_FTS_MODULE_HEALTH         module_health;

   string                         health_message;
   string                         summary_text;

   bool                           configuration_consistent;
   bool                           statistics_consistent;
   bool                           snapshot_consistent;
   bool                           history_consistent;

   bool                           operational;
   bool                           valid;

   string                         error_message;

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

      operational =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate Confirmation Engine configuration.                      |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationEngineConfiguration(
   SFTSConfirmationEngineConfig &configuration,
   string                       &error_message)
  {
   error_message =
      "";

   return(
      configuration.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate cumulative Confirmation statistics.                    |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationStatistics(
   SFTSConfirmationStatistics &statistics,
   string                     &error_message)
  {
   error_message =
      "";

   if(statistics.successful_evaluations+
      statistics.failed_evaluations >
      statistics.evaluation_attempts)
     {
      error_message =
         StringFormat(
            "Confirmation evaluation accounting is inconsistent: attempts=%I64u successful=%I64u failed=%I64u.",
            statistics.evaluation_attempts,
            statistics.successful_evaluations,
            statistics.failed_evaluations);

      return(false);
     }

   const ulong classification_total =
      statistics.buy_confirmations+
      statistics.sell_confirmations+
      statistics.neutral_results+
      statistics.rejected_results;

   if(classification_total >
      statistics.successful_evaluations)
     {
      error_message =
         StringFormat(
            "Confirmation classification accounting exceeds successful evaluations: successful=%I64u classified=%I64u.",
            statistics.successful_evaluations,
            classification_total);

      return(false);
     }

   const ulong threshold_total =
      statistics.threshold_passes+
      statistics.threshold_failures;

   if(threshold_total >
      statistics.successful_evaluations)
     {
      error_message =
         StringFormat(
            "Confirmation threshold accounting exceeds successful evaluations: successful=%I64u threshold_total=%I64u.",
            statistics.successful_evaluations,
            threshold_total);

      return(false);
     }

   const ulong confidence_total =
      statistics.institutional_confidence_results+
      statistics.very_high_confidence_results+
      statistics.high_confidence_results+
      statistics.moderate_confidence_results+
      statistics.low_confidence_results;

   if(confidence_total >
      statistics.successful_evaluations)
     {
      error_message =
         StringFormat(
            "Confirmation confidence accounting exceeds successful evaluations: successful=%I64u confidence_total=%I64u.",
            statistics.successful_evaluations,
            confidence_total);

      return(false);
     }

   if(statistics.structural_vetoes >
      statistics.successful_evaluations)
     {
      error_message =
         "Structural veto count exceeds successful Confirmation evaluations.";

      return(false);
     }

   if(statistics.structure_missing_rejections >
         statistics.successful_evaluations ||
      statistics.liquidity_missing_rejections >
         statistics.successful_evaluations ||
      statistics.order_block_missing_rejections >
         statistics.successful_evaluations ||
      statistics.timeframe_alignment_rejections >
         statistics.successful_evaluations ||
      statistics.contradiction_rejections >
         statistics.successful_evaluations ||
      statistics.directional_tie_rejections >
         statistics.successful_evaluations ||
      statistics.stale_evidence_rejections >
         statistics.successful_evaluations)
     {
      error_message =
         "One or more Confirmation rejection counters exceed successful evaluations.";

      return(false);
     }

   if(!MathIsValidNumber(
         statistics.highest_score) ||
      !MathIsValidNumber(
         statistics.lowest_score) ||
      !MathIsValidNumber(
         statistics.cumulative_score))
     {
      error_message =
         "Confirmation statistics contain a non-finite score.";

      return(false);
     }

   if(statistics.highest_score <
         FTS_CONFIRMATION_SCORE_MIN ||
      statistics.highest_score >
         FTS_CONFIRMATION_SCORE_MAX ||
      statistics.lowest_score <
         FTS_CONFIRMATION_SCORE_MIN ||
      statistics.lowest_score >
         FTS_CONFIRMATION_SCORE_MAX)
     {
      error_message =
         "Confirmation highest or lowest score is outside the supported range.";

      return(false);
     }

   if(statistics.cumulative_score < 0.0)
     {
      error_message =
         "Confirmation cumulative score is negative.";

      return(false);
     }

   if(statistics.successful_evaluations == 0)
     {
      if(statistics.cumulative_score != 0.0 ||
         statistics.highest_score != 0.0 ||
         statistics.lowest_score != 0.0)
        {
         error_message =
            "Confirmation score statistics exist without successful evaluations.";

         return(false);
        }
     }
   else
     {
      if(statistics.highest_score <
         statistics.lowest_score)
        {
         error_message =
            "Confirmation highest score is below the lowest score.";

         return(false);
        }

      const double average_score =
         statistics.AverageScore();

      if(!MathIsValidNumber(
            average_score) ||
         average_score <
            FTS_CONFIRMATION_SCORE_MIN ||
         average_score >
            FTS_CONFIRMATION_SCORE_MAX)
        {
         error_message =
            "Confirmation average score is invalid.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate public Confirmation Engine snapshot.                    |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationEngineSnapshot(
   SFTSConfirmationEngineSnapshot &snapshot,
   string                         &error_message)
  {
   error_message =
      "";

   if(snapshot.result_count >
      FTS_MAX_CONFIRMATION_RESULTS)
     {
      error_message =
         "Confirmation snapshot result count exceeds persistent capacity.";

      return(false);
     }

   if(!MathIsValidNumber(
         snapshot.latest_score) ||
      !MathIsValidNumber(
         snapshot.confirmation_threshold))
     {
      error_message =
         "Confirmation snapshot contains a non-finite score.";

      return(false);
     }

   if(snapshot.latest_score <
         FTS_CONFIRMATION_SCORE_MIN ||
      snapshot.latest_score >
         FTS_CONFIRMATION_SCORE_MAX ||
      snapshot.confirmation_threshold <
         FTS_CONFIRMATION_SCORE_MIN ||
      snapshot.confirmation_threshold >
         FTS_CONFIRMATION_SCORE_MAX)
     {
      error_message =
         "Confirmation snapshot score or threshold is outside the supported range.";

      return(false);
     }

   if(snapshot.configured)
     {
      if(StringLen(
            snapshot.symbol) == 0)
        {
         error_message =
            "Configured Confirmation snapshot has an empty symbol.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            snapshot.timeframe))
        {
         error_message =
            "Configured Confirmation snapshot has an invalid timeframe.";

         return(false);
        }
     }

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running Confirmation snapshot is not initialized.";

      return(false);
     }

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.running ||
       !snapshot.valid))
     {
      error_message =
         "Operational Confirmation snapshot must be initialized, running, and valid.";

      return(false);
     }

   if(snapshot.has_latest_result &&
      snapshot.result_count == 0)
     {
      error_message =
         "Confirmation snapshot reports a latest result while history is empty.";

      return(false);
     }

   if(!snapshot.has_latest_result &&
      snapshot.result_count > 0)
     {
      error_message =
         "Confirmation snapshot contains results but has no latest-result flag.";

      return(false);
     }

   if(snapshot.latest_result_actionable &&
      !snapshot.has_latest_result)
     {
      error_message =
         "Confirmation snapshot reports actionable state without a latest result.";

      return(false);
     }

   if(snapshot.latest_result_actionable &&
      snapshot.latest_direction !=
         FTS_CONFIRMATION_BUY &&
      snapshot.latest_direction !=
         FTS_CONFIRMATION_SELL)
     {
      error_message =
         "Actionable Confirmation snapshot has an invalid direction.";

      return(false);
     }

   if(snapshot.has_latest_result &&
      snapshot.latest_confirmation_time <= 0)
     {
      error_message =
         "Confirmation snapshot latest result has no evaluation timestamp.";

      return(false);
     }

   if(!snapshot.has_latest_result)
     {
      if(snapshot.latest_direction !=
            FTS_CONFIRMATION_DIRECTION_NONE ||
         snapshot.latest_confidence !=
            FTS_CONFIRMATION_CONFIDENCE_NONE ||
         snapshot.latest_confirmation_time != 0 ||
         snapshot.latest_score != 0.0)
        {
         error_message =
            "Empty Confirmation snapshot retains latest-result values.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate persistent Confirmation result history.                 |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationHistory(
   SFTSConfirmationResult &results[],
   const int               result_count,
   string                 &error_message)
  {
   error_message =
      "";

   if(result_count < 0 ||
      result_count >
         ArraySize(
            results))
     {
      error_message =
         "Confirmation result-history count is invalid.";

      return(false);
     }

   if(result_count >
      FTS_MAX_CONFIRMATION_RESULTS)
     {
      error_message =
         "Confirmation result history exceeds persistent capacity.";

      return(false);
     }

   datetime previous_evaluation_time =
      0;

   for(int i = 0;
       i < result_count;
       i++)
     {
      string result_error =
         "";

      if(!FTSValidateConfirmationResult(
            results[i],
            result_error))
        {
         error_message =
            StringFormat(
               "Persistent Confirmation result %d is invalid: %s",
               i,
               result_error);

         return(false);
        }

      if(i > 0 &&
         results[i].evaluation_time <
            previous_evaluation_time)
        {
         error_message =
            StringFormat(
               "Confirmation result history is not chronological at indexes %d and %d.",
               i-1,
               i);

         return(false);
        }

      for(int previous = 0;
          previous < i;
          previous++)
        {
         if(results[previous].confirmation_id ==
            results[i].confirmation_id)
           {
            error_message =
               StringFormat(
                  "Confirmation result history contains duplicate confirmation ID %I64u.",
                  results[i].confirmation_id);

            return(false);
           }

         const ulong previous_order_block_id =
            results[previous].order_block_evidence.valid ?
            results[previous].order_block_evidence.order_block_id :
            0;

         const ulong current_order_block_id =
            results[i].order_block_evidence.valid ?
            results[i].order_block_evidence.order_block_id :
            0;

         if(results[previous].symbol ==
               results[i].symbol &&
            results[previous].timeframe ==
               results[i].timeframe &&
            results[previous].evidence_time ==
               results[i].evidence_time &&
            results[previous].direction ==
               results[i].direction &&
            previous_order_block_id ==
               current_order_block_id)
           {
            error_message =
               StringFormat(
                  "Confirmation history contains a duplicate analytical result at indexes %d and %d.",
                  previous,
                  i);

            return(false);
           }
        }

      previous_evaluation_time =
         results[i].evaluation_time;
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete Confirmation history wrapper.                  |
//+------------------------------------------------------------------+
bool FTSValidateConfirmationHistoryContract(
   SFTSConfirmationHistory &history,
   string                  &error_message)
  {
   error_message =
      "";

   if(!history.valid)
     {
      error_message =
         "Confirmation history contract is not marked valid.";

      return(false);
     }

   if(history.copied_count <= 0 ||
      history.copied_count >
         ArraySize(
            history.results))
     {
      error_message =
         "Confirmation history copied count is invalid.";

      return(false);
     }

   if(history.actionable_count < 0 ||
      history.buy_count < 0 ||
      history.sell_count < 0 ||
      history.neutral_count < 0 ||
      history.rejected_count < 0 ||
      history.structural_veto_count < 0 ||
      history.threshold_pass_count < 0 ||
      history.threshold_failure_count < 0)
     {
      error_message =
         "Confirmation history contains a negative counter.";

      return(false);
     }

   if(history.buy_count+
      history.sell_count+
      history.neutral_count+
      history.rejected_count !=
      history.copied_count)
     {
      error_message =
         "Confirmation history classification counters do not equal copied count.";

      return(false);
     }

   if(history.actionable_count !=
      history.buy_count+
      history.sell_count)
     {
      error_message =
         "Confirmation actionable count does not equal BUY plus SELL counts.";

      return(false);
     }

   if(history.threshold_pass_count+
      history.threshold_failure_count !=
      history.copied_count)
     {
      error_message =
         "Confirmation history threshold counters do not equal copied count.";

      return(false);
     }

   if(history.structural_veto_count >
      history.copied_count)
     {
      error_message =
         "Confirmation history structural-veto count exceeds copied results.";

      return(false);
     }

   if(history.first_evaluation_time <= 0 ||
      history.last_evaluation_time <= 0 ||
      history.first_evaluation_time >
         history.last_evaluation_time)
     {
      error_message =
         "Confirmation history timestamps are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         history.highest_score) ||
      !MathIsValidNumber(
         history.lowest_score) ||
      !MathIsValidNumber(
         history.average_score))
     {
      error_message =
         "Confirmation history contains a non-finite score.";

      return(false);
     }

   if(history.highest_score <
         FTS_CONFIRMATION_SCORE_MIN ||
      history.highest_score >
         FTS_CONFIRMATION_SCORE_MAX ||
      history.lowest_score <
         FTS_CONFIRMATION_SCORE_MIN ||
      history.lowest_score >
         FTS_CONFIRMATION_SCORE_MAX ||
      history.average_score <
         FTS_CONFIRMATION_SCORE_MIN ||
      history.average_score >
         FTS_CONFIRMATION_SCORE_MAX)
     {
      error_message =
         "Confirmation history score lies outside the supported range.";

      return(false);
     }

   if(history.highest_score <
      history.lowest_score)
     {
      error_message =
         "Confirmation history highest score is below its lowest score.";

      return(false);
     }

   string history_error =
      "";

   if(!FTSValidateConfirmationHistory(
         history.results,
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
//| Return whether one Confirmation result is analytically usable.   |
//+------------------------------------------------------------------+
bool FTSIsUsableConfirmationResult(
   SFTSConfirmationResult &result)
  {
   return(
      result.valid &&
      result.confirmation_valid &&
      result.threshold_passed &&
      !result.rejected &&
      !result.structural_veto &&
      result.IsActionable());
  }

//+------------------------------------------------------------------+
//| Non-owning Confirmation Engine query facade.                     |
//+------------------------------------------------------------------+
class CFTSConfirmationQueryFacade
  {
private:
   CFTSConfirmationEngine *m_engine;

   bool                    m_initialized;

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
            "Confirmation Query facade is not initialized.";

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Confirmation Engine is not initialized.";

         return(false);
        }

      if(require_running &&
         !m_engine.IsRunning())
        {
         error_message =
            "Confirmation Engine is not running.";

         return(false);
        }

      if(!m_engine.IsValid())
        {
         error_message =
            "Confirmation Engine is invalid.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSConfirmationQueryFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize query facade.                                        |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSConfirmationEngine *engine,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Confirmation Query facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Confirmation Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Confirmation Engine must be initialized before its Query facade.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down facade.                                               |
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
   //| Return latest persistent result.                                |
   //+------------------------------------------------------------------+
   bool GetLatestResult(
      SFTSConfirmationResult &result,
      string                 &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
         return(false);

      return(
         m_engine.GetLatestResult(
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest actionable BUY result.                            |
   //+------------------------------------------------------------------+
   bool GetLatestBuyResult(
      SFTSConfirmationResult &result,
      string                 &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetLatestBuyResult(
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest actionable SELL result.                           |
   //+------------------------------------------------------------------+
   bool GetLatestSellResult(
      SFTSConfirmationResult &result,
      string                 &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetLatestSellResult(
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build current downstream Confirmation state.                    |
   //+------------------------------------------------------------------+
   bool GetState(
      SFTSConfirmationStateResult &state,
      string                      &error_message)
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

      const SFTSConfirmationEngineSnapshot snapshot =
         m_engine.Snapshot();

      state.symbol =
         snapshot.symbol;

      state.timeframe =
         snapshot.timeframe;

      state.latest_direction =
         snapshot.latest_direction;

      state.latest_confidence =
         snapshot.latest_confidence;

      state.latest_score =
         snapshot.latest_score;

      state.threshold =
         snapshot.confirmation_threshold;

      state.latest_actionable =
         snapshot.latest_result_actionable;

      state.operational =
         snapshot.operational;

      string query_error =
         "";

      state.has_latest_result =
         m_engine.GetLatestResult(
            state.latest_result,
            query_error);

      query_error =
         "";

      state.has_latest_buy =
         m_engine.GetLatestBuyResult(
            state.latest_buy_result,
            query_error);

      query_error =
         "";

      state.has_latest_sell =
         m_engine.GetLatestSellResult(
            state.latest_sell_result,
            query_error);

      state.buy_available =
         state.has_latest_buy &&
         FTSIsUsableConfirmationResult(
            state.latest_buy_result);

      state.sell_available =
         state.has_latest_sell &&
         FTSIsUsableConfirmationResult(
            state.latest_sell_result);

      state.valid =
         snapshot.valid;

      if(snapshot.has_latest_result &&
         !state.has_latest_result)
        {
         error_message =
            "Confirmation snapshot reports a result that the engine cannot return.";

         state.valid =
            false;

         state.error_message =
            error_message;

         return(false);
        }

      if(!state.valid)
        {
         error_message =
            "Current Confirmation state is invalid.";

         state.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent Confirmation history.                  |
   //+------------------------------------------------------------------+
   bool CopyHistory(
      SFTSConfirmationHistory &history,
      string                  &error_message)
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

      if(!m_engine.CopyResults(
            history.results,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateConfirmationHistory(
            history.results,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      double cumulative_score =
         0.0;

      for(int i = 0;
          i < history.copied_count;
          i++)
        {
         SFTSConfirmationResult result =
            history.results[i];

         if(result.IsActionable())
           {
            history.actionable_count++;

            history.latest_actionable_time =
               result.evaluation_time;
           }

         if(result.buy_confirmed)
            history.buy_count++;
         else if(result.sell_confirmed)
            history.sell_count++;
         else if(result.neutral)
            history.neutral_count++;
         else if(result.rejected)
            history.rejected_count++;

         if(result.structural_veto)
            history.structural_veto_count++;

         if(result.threshold_passed)
            history.threshold_pass_count++;
         else
            history.threshold_failure_count++;

         if(i == 0)
           {
            history.highest_score =
               result.score;

            history.lowest_score =
               result.score;
           }
         else
           {
            if(result.score >
               history.highest_score)
               history.highest_score =
                  result.score;

            if(result.score <
               history.lowest_score)
               history.lowest_score =
                  result.score;
           }

         cumulative_score +=
            result.score;
        }

      history.first_evaluation_time =
         history.results[0].evaluation_time;

      history.last_evaluation_time =
         history.results[
            history.copied_count-1].evaluation_time;

      history.average_score =
         cumulative_score/
         (double)history.copied_count;

      history.valid =
         true;

      string history_error =
         "";

      if(!FTSValidateConfirmationHistoryContract(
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
//| Non-owning Confirmation Engine diagnostics facade.               |
//+------------------------------------------------------------------+
class CFTSConfirmationDiagnosticsFacade
  {
private:
   CFTSConfirmationEngine *m_engine;

   bool                    m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSConfirmationDiagnosticsFacade()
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
      CFTSConfirmationEngine *engine,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Confirmation Diagnostics facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Confirmation Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Confirmation Engine must be initialized before diagnostics.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down diagnostics facade.                                   |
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
      SFTSConfirmationDiagnosticReport &report,
      string                           &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Confirmation Diagnostics facade is not initialized.";

         report.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Confirmation Engine is not initialized.";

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
         FTSValidateConfirmationEngineConfiguration(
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
         FTSValidateConfirmationStatistics(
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
         FTSValidateConfirmationEngineSnapshot(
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

      if(report.snapshot.result_count > 0)
        {
         SFTSConfirmationResult results[];

         int result_count =
            0;

         if(!m_engine.CopyResults(
               results,
               result_count,
               validation_error))
           {
            ArrayFree(
               results);

            error_message =
               validation_error;

            report.error_message =
               error_message;

            return(false);
           }

         report.history_consistent =
            FTSValidateConfirmationHistory(
               results,
               result_count,
               validation_error);

         ArrayFree(
            results);

         if(!report.history_consistent)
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
         report.snapshot.valid &&
         StringLen(
            report.summary_text) > 0;

      if(!report.valid)
        {
         error_message =
            StringFormat(
               "Confirmation diagnostic report is invalid: configuration=%s statistics=%s snapshot=%s history=%s snapshot_valid=%s health=%d.",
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
      SFTSConfirmationDiagnosticReport &report)
     {
      return(
         StringFormat(
            "operational=%s valid=%s health=%d health_message=%s "
            "configuration_consistent=%s statistics_consistent=%s "
            "snapshot_consistent=%s history_consistent=%s | %s",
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
            report.summary_text));
     }
  };
#endif 