//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_VisualizationRenderContext.mqh                      |
//+------------------------------------------------------------------+
#ifndef FTS_VISUALIZATION_RENDER_CONTEXT_MQH
#define FTS_VISUALIZATION_RENDER_CONTEXT_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>

// Phase 02 (core-foundation-contracts): the payload types below were
// relocated here from Visualization/FTS_VisualizationEngine.mqh. Core must
// not depend on any Engine-layer file; Visualization now includes this file
// for these definitions instead of defining them itself. Guarded so this
// file and Visualization's own remaining array-size constants (shared by
// code that stays in Visualization) can be included in either order without
// a duplicate-definition error.
#ifndef FTS_VISUALIZATION_MAX_TAKE_PROFITS
#define FTS_VISUALIZATION_MAX_TAKE_PROFITS             3
#endif
#ifndef FTS_VISUALIZATION_MAX_PARTIAL_CLOSES
#define FTS_VISUALIZATION_MAX_PARTIAL_CLOSES            8
#endif
#ifndef FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS
#define FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS        64
#endif
#ifndef FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS
#define FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS         64
#endif
#ifndef FTS_VISUALIZATION_MAX_ORDER_BLOCK_ZONES
#define FTS_VISUALIZATION_MAX_ORDER_BLOCK_ZONES        32
#endif
#ifndef FTS_VISUALIZATION_MAX_FVG_ZONES
#define FTS_VISUALIZATION_MAX_FVG_ZONES                32
#endif

enum ENUM_FTS_VISUALIZATION_STRUCTURE_TYPE
  {
   FTS_VISUALIZATION_STRUCTURE_NONE = 0,
   FTS_VISUALIZATION_STRUCTURE_SWING_HIGH,
   FTS_VISUALIZATION_STRUCTURE_SWING_LOW,
   FTS_VISUALIZATION_STRUCTURE_BOS,
   FTS_VISUALIZATION_STRUCTURE_CHOCH
  };

//+------------------------------------------------------------------+
//| Analytical direction.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_VISUALIZATION_ANALYSIS_DIRECTION
  {
   FTS_VISUALIZATION_ANALYSIS_NONE = 0,
   FTS_VISUALIZATION_ANALYSIS_BULLISH,
   FTS_VISUALIZATION_ANALYSIS_BEARISH,
   FTS_VISUALIZATION_ANALYSIS_NEUTRAL
  };

//+------------------------------------------------------------------+
//| Liquidity classification.                                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_VISUALIZATION_LIQUIDITY_TYPE
  {
   FTS_VISUALIZATION_LIQUIDITY_NONE = 0,
   FTS_VISUALIZATION_LIQUIDITY_BUY_SIDE,
   FTS_VISUALIZATION_LIQUIDITY_SELL_SIDE,
   FTS_VISUALIZATION_LIQUIDITY_EQUAL_HIGH,
   FTS_VISUALIZATION_LIQUIDITY_EQUAL_LOW
  };

//+------------------------------------------------------------------+
//| Order Block classification.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_VISUALIZATION_ORDER_BLOCK_TYPE
  {
   FTS_VISUALIZATION_ORDER_BLOCK_NONE = 0,
   FTS_VISUALIZATION_ORDER_BLOCK_BULLISH,
   FTS_VISUALIZATION_ORDER_BLOCK_BEARISH
  };

//+------------------------------------------------------------------+
//| Fair Value Gap direction.                                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_VISUALIZATION_FVG_TYPE
  {
   FTS_VISUALIZATION_FVG_NONE = 0,
   FTS_VISUALIZATION_FVG_BULLISH,
   FTS_VISUALIZATION_FVG_BEARISH
  };

//+------------------------------------------------------------------+
//| One Market Structure marker.                                     |
//+------------------------------------------------------------------+
struct SFTSVisualizationStructureMarker
  {
   ulong marker_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   string event_fingerprint;
   ENUM_FTS_VISUALIZATION_STRUCTURE_TYPE structure_type;
   ENUM_FTS_VISUALIZATION_ANALYSIS_DIRECTION direction;

   datetime segment_start_time;
   datetime event_time;
   double price;

   bool confirmed;
   bool committed;
   bool active;
   bool valid;

   string label;

   void Reset()
     {
      marker_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      event_fingerprint="";
      structure_type=FTS_VISUALIZATION_STRUCTURE_NONE;
      direction=FTS_VISUALIZATION_ANALYSIS_NONE;
      segment_start_time=0;
      event_time=0;
      price=0.0;
      confirmed=false;
      committed=false;
      active=false;
      valid=false;
      label="";
     }

   bool Validate(string &error_message)
     {
      error_message="";

      if(!valid)
        {
         error_message="Structure marker is not marked valid.";
         return(false);
        }

      if(marker_id==0 ||
         structure_type<=FTS_VISUALIZATION_STRUCTURE_NONE ||
         structure_type>FTS_VISUALIZATION_STRUCTURE_CHOCH ||
         event_time<=0 ||
         !MathIsValidNumber(price) ||
         price<=0.0)
        {
         error_message="Structure marker identity or anchor is invalid.";
         return(false);
        }

      if((structure_type==FTS_VISUALIZATION_STRUCTURE_BOS ||
          structure_type==FTS_VISUALIZATION_STRUCTURE_CHOCH) &&
         segment_start_time>0 &&
         segment_start_time>event_time)
        {
         error_message=
            "BOS/CHOCH segment start cannot be after its break time.";
         return(false);
        }

      if((structure_type==FTS_VISUALIZATION_STRUCTURE_BOS ||
          structure_type==FTS_VISUALIZATION_STRUCTURE_CHOCH) &&
         (!confirmed || !committed ||
          analysis_cycle_id==0 ||
          snapshot_generation==0 ||
          StringLen(event_fingerprint)==0))
        {
         error_message=
            "BOS/CHOCH marker must reference a committed structure event.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| One Liquidity level.                                             |
//+------------------------------------------------------------------+
struct SFTSVisualizationLiquidityLevel
  {
   ulong liquidity_id;
   ulong liquidity_event_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   string event_fingerprint;
   ENUM_FTS_VISUALIZATION_LIQUIDITY_TYPE liquidity_type;

   double price;
   datetime detection_time;
   datetime expiration_time;

   int touch_count;
   double strength;

   bool swept;
   bool consumed;
   bool invalidated;
   bool committed;
   bool active;
   bool valid;

   string label;

   void Reset()
     {
      liquidity_id=0;
      liquidity_event_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      event_fingerprint="";
      liquidity_type=FTS_VISUALIZATION_LIQUIDITY_NONE;
      price=0.0;
      detection_time=0;
      expiration_time=0;
      touch_count=0;
      strength=0.0;
      swept=false;
      consumed=false;
      invalidated=false;
      committed=false;
      active=false;
      valid=false;
      label="";
     }

   bool Validate(string &error_message)
     {
      error_message="";

      if(!valid)
        {
         error_message="Liquidity level is not marked valid.";
         return(false);
        }

      if(liquidity_id==0 ||
         liquidity_type<=FTS_VISUALIZATION_LIQUIDITY_NONE ||
         liquidity_type>FTS_VISUALIZATION_LIQUIDITY_EQUAL_LOW ||
         !MathIsValidNumber(price) ||
         price<=0.0 ||
         detection_time<=0 ||
         touch_count<0 ||
         !MathIsValidNumber(strength) ||
         strength<0.0 ||
         liquidity_event_id==0 ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         StringLen(event_fingerprint)==0 ||
         !committed)
        {
         error_message=
            "Liquidity level must reference a committed Liquidity event.";
         return(false);
        }

      if(active &&
         (consumed || invalidated))
        {
         error_message=
            "Terminal Liquidity state cannot remain active.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| One Order Block zone.                                            |
//+------------------------------------------------------------------+
struct SFTSVisualizationOrderBlockZone
  {
   ulong order_block_id;
   ulong order_block_event_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   ulong source_structure_event_id;
   ulong source_liquidity_event_id;
   string event_fingerprint;
   ENUM_FTS_VISUALIZATION_ORDER_BLOCK_TYPE order_block_type;

   datetime start_time;
   datetime base_end_time;
   datetime end_time;
   bool reconstructed_base;

   double upper_price;
   double lower_price;
   double strength;

   bool mitigated;
   bool invalidated;
   bool consumed;
   bool committed;
   bool active;
   bool valid;

   string label;

   void Reset()
     {
      order_block_id=0;
      order_block_event_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      source_structure_event_id=0;
      source_liquidity_event_id=0;
      event_fingerprint="";
      order_block_type=FTS_VISUALIZATION_ORDER_BLOCK_NONE;
      start_time=0;
      base_end_time=0;
      end_time=0;
      reconstructed_base=false;
      upper_price=0.0;
      lower_price=0.0;
      strength=0.0;
      mitigated=false;
      invalidated=false;
      consumed=false;
      committed=false;
      active=false;
      valid=false;
      label="";
     }

   bool Validate(string &error_message)
     {
      error_message="";

      if(!valid)
        {
         error_message="Order Block zone is not marked valid.";
         return(false);
        }

      if(order_block_id==0 ||
         order_block_type<=FTS_VISUALIZATION_ORDER_BLOCK_NONE ||
         order_block_type>FTS_VISUALIZATION_ORDER_BLOCK_BEARISH ||
         start_time<=0 ||
         (reconstructed_base && (base_end_time<start_time || base_end_time<=0)) ||
         end_time<=start_time ||
         !MathIsValidNumber(upper_price) ||
         !MathIsValidNumber(lower_price) ||
         upper_price<=lower_price ||
         lower_price<=0.0 ||
         !MathIsValidNumber(strength) ||
         strength<0.0 ||
         order_block_event_id==0 ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         source_structure_event_id==0 ||
         StringLen(event_fingerprint)==0 ||
         !committed)
        {
         error_message=
            "Order Block zone must reference a committed lifecycle event.";
         return(false);
        }

      if(active && (invalidated || consumed))
        {
         error_message=
            "Terminal Order Block zone cannot remain active.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| One authoritative Fair Value Gap zone.                           |
//+------------------------------------------------------------------+
struct SFTSVisualizationFairValueGapZone
  {
   ulong fvg_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   string event_fingerprint;
   ENUM_FTS_VISUALIZATION_FVG_TYPE fvg_type;
   datetime start_time;
   datetime base_end_time;
   datetime end_time;
   bool reconstructed_base;
   double upper_price;
   double lower_price;
   double strength;
   bool mitigated;
   bool invalidated;
   bool active;
   bool valid;
   string label;

   void Reset()
     {
      fvg_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      event_fingerprint="";
      fvg_type=FTS_VISUALIZATION_FVG_NONE;
      start_time=0;
      end_time=0;
      upper_price=0.0;
      lower_price=0.0;
      strength=0.0;
      mitigated=false;
      invalidated=false;
      active=false;
      valid=false;
      label="";
     }

   bool Validate(string &error_message)
     {
      error_message="";

      if(!valid)
        {
         error_message="FVG zone is not marked valid.";
         return(false);
        }

      if(fvg_id==0 ||
         fvg_type<=FTS_VISUALIZATION_FVG_NONE ||
         fvg_type>FTS_VISUALIZATION_FVG_BEARISH ||
         start_time<=0 ||
         end_time<=start_time ||
         !MathIsValidNumber(upper_price) ||
         !MathIsValidNumber(lower_price) ||
         upper_price<=lower_price ||
         lower_price<=0.0 ||
         !MathIsValidNumber(strength) ||
         strength<0.0 ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         StringLen(event_fingerprint)==0)
        {
         error_message="FVG zone fields or committed provenance are invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Committed live market-analysis payload.                          |
//+------------------------------------------------------------------+
struct SFTSVisualizationMarketAnalysis
  {
   ulong analysis_id;
   string symbol;
   ENUM_TIMEFRAMES timeframe;

   datetime closed_bar_time;
   ENUM_FTS_VISUALIZATION_ANALYSIS_DIRECTION bias;

   SFTSVisualizationStructureMarker structure_markers[
      FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS];

   SFTSVisualizationLiquidityLevel liquidity_levels[
      FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS];

   SFTSVisualizationOrderBlockZone order_blocks[
      FTS_VISUALIZATION_MAX_ORDER_BLOCK_ZONES];

   SFTSVisualizationFairValueGapZone fair_value_gaps[
      FTS_VISUALIZATION_MAX_FVG_ZONES];

   int structure_marker_count;
   int liquidity_level_count;
   int order_block_count;
   int fair_value_gap_count;

   bool analysis_complete;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      analysis_id=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      bias=FTS_VISUALIZATION_ANALYSIS_NONE;

      structure_marker_count=0;
      liquidity_level_count=0;
      order_block_count=0;
      fair_value_gap_count=0;

      for(int i=0;i<FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS;i++)
         structure_markers[i].Reset();

      for(int i=0;i<FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS;i++)
         liquidity_levels[i].Reset();

      for(int i=0;i<FTS_VISUALIZATION_MAX_ORDER_BLOCK_ZONES;i++)
         order_blocks[i].Reset();

      for(int i=0;i<FTS_VISUALIZATION_MAX_FVG_ZONES;i++)
         fair_value_gaps[i].Reset();

      analysis_complete=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error)
     {
      validation_error="";

      if(!valid ||
         !analysis_complete ||
         analysis_id==0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         closed_bar_time<=0)
        {
         validation_error="Market Analysis visualization snapshot is invalid.";
         return(false);
        }

      if(structure_marker_count<0 ||
         structure_marker_count>FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS ||
         liquidity_level_count<0 ||
         liquidity_level_count>FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS ||
         order_block_count<0 ||
         order_block_count>FTS_VISUALIZATION_MAX_ORDER_BLOCK_ZONES ||
         fair_value_gap_count<0 ||
         fair_value_gap_count>FTS_VISUALIZATION_MAX_FVG_ZONES)
        {
         validation_error="Market Analysis visualization counts are invalid.";
         return(false);
        }

      for(int i=0;i<structure_marker_count;i++)
        {
         string item_error="";
         if(!structure_markers[i].Validate(item_error))
           {
            validation_error=StringFormat("Structure marker %d invalid: %s",i,item_error);
            return(false);
           }
        }

      for(int i=0;i<liquidity_level_count;i++)
        {
         string item_error="";
         if(!liquidity_levels[i].Validate(item_error))
           {
            validation_error=StringFormat("Liquidity level %d invalid: %s",i,item_error);
            return(false);
           }
        }

      for(int i=0;i<order_block_count;i++)
        {
         string item_error="";
         if(!order_blocks[i].Validate(item_error))
           {
            validation_error=StringFormat("Order Block %d invalid: %s",i,item_error);
            return(false);
           }
        }

      for(int i=0;i<fair_value_gap_count;i++)
        {
         string item_error="";
         if(!fair_value_gaps[i].Validate(item_error))
           {
            validation_error=StringFormat("FVG %d invalid: %s",i,item_error);
            return(false);
           }
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Trade direction (Visualization payload).                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_VISUALIZATION_TRADE_DIRECTION
  {
   FTS_VISUALIZATION_DIRECTION_NONE = 0,
   FTS_VISUALIZATION_DIRECTION_BUY,
   FTS_VISUALIZATION_DIRECTION_SELL
  };

//+------------------------------------------------------------------+
//| One TP level in a visualization trade plan.                       |
//+------------------------------------------------------------------+
struct SFTSVisualizationTakeProfit
  {
   int target_index;

   double target_price;
   double risk_reward_ratio;
   double close_percentage;

   bool enabled;
   bool valid;

   string label;

   void Reset()
     {
      target_index=0;

      target_price=0.0;
      risk_reward_ratio=0.0;
      close_percentage=0.0;

      enabled=false;
      valid=false;

      label="";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error="";

      if(!enabled)
         return(true);

      if(!valid)
        {
         validation_error=
            "Enabled visualization TP is not marked valid.";

         return(false);
        }

      if(target_index<1 ||
         target_index>
            FTS_VISUALIZATION_MAX_TAKE_PROFITS)
        {
         validation_error=
            "Visualization TP index is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(target_price) ||
         target_price<=0.0 ||
         !MathIsValidNumber(risk_reward_ratio) ||
         risk_reward_ratio<=0.0 ||
         !MathIsValidNumber(close_percentage) ||
         close_percentage<0.0 ||
         close_percentage>100.0)
        {
         validation_error=
            "Visualization TP numeric values are invalid.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Read-only Entry/Risk trade-plan adapter.                          |
//|                                                                  |
//| Part 6H maps SFTSEntryCandidate and SFTSRiskDecision into this.   |
//+------------------------------------------------------------------+
struct SFTSVisualizationTradePlan
  {
   ulong candidate_id;
   ulong risk_decision_id;

   string symbol;
   ENUM_TIMEFRAMES timeframe;

   ENUM_FTS_VISUALIZATION_TRADE_DIRECTION direction;

   datetime creation_time;
   datetime expiration_time;

   double entry_price;
   double stop_loss_price;
   double approved_volume;
   double risk_percent;
   double quality_score;

   SFTSVisualizationTakeProfit take_profits[
      FTS_VISUALIZATION_MAX_TAKE_PROFITS];

   int enabled_take_profit_count;

   bool candidate_valid;
   bool candidate_active;
   bool risk_evaluated;
   bool risk_approved;
   bool risk_vetoed;
   bool consumed;
   bool expired;
   bool cancelled;

   bool display_pending_plan;
   bool valid;

   string status_text;
   string veto_reason;
   string error_message;

   void Reset()
     {
      candidate_id=0;
      risk_decision_id=0;

      symbol="";
      timeframe=PERIOD_CURRENT;

      direction=FTS_VISUALIZATION_DIRECTION_NONE;

      creation_time=0;
      expiration_time=0;

      entry_price=0.0;
      stop_loss_price=0.0;
      approved_volume=0.0;
      risk_percent=0.0;
      quality_score=0.0;

      enabled_take_profit_count=0;

      for(int index=0;
          index<FTS_VISUALIZATION_MAX_TAKE_PROFITS;
          index++)
        {
         take_profits[index].Reset();
         take_profits[index].target_index=index+1;
        }

      candidate_valid=false;
      candidate_active=false;
      risk_evaluated=false;
      risk_approved=false;
      risk_vetoed=false;
      consumed=false;
      expired=false;
      cancelled=false;

      display_pending_plan=true;
      valid=false;

      status_text="";
      veto_reason="";
      error_message="";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Visualization trade plan is not marked valid.";

         return(false);
        }

      if(candidate_id==0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT)
        {
         validation_error=
            "Visualization trade-plan identity is invalid.";

         return(false);
        }

      if(direction!=FTS_VISUALIZATION_DIRECTION_BUY &&
         direction!=FTS_VISUALIZATION_DIRECTION_SELL)
        {
         validation_error=
            "Visualization trade-plan direction is invalid.";

         return(false);
        }

      if(creation_time<=0)
        {
         validation_error=
            "Visualization trade plan creation time is invalid.";

         return(false);
        }

      if(!candidate_valid)
        {
         validation_error=
            "Visualization trade plan candidate is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(entry_price) ||
         !MathIsValidNumber(stop_loss_price) ||
         entry_price<=0.0 ||
         stop_loss_price<=0.0 ||
         entry_price==stop_loss_price)
        {
         validation_error=
            "Visualization Entry or Stop Loss price is invalid.";

         return(false);
        }

      if(direction==FTS_VISUALIZATION_DIRECTION_BUY &&
         stop_loss_price>=entry_price)
        {
         validation_error=
            "BUY visualization plan requires Stop Loss below Entry.";

         return(false);
        }

      if(direction==FTS_VISUALIZATION_DIRECTION_SELL &&
         stop_loss_price<=entry_price)
        {
         validation_error=
            "SELL visualization plan requires Stop Loss above Entry.";

         return(false);
        }

      if(enabled_take_profit_count<0 ||
         enabled_take_profit_count>
            FTS_VISUALIZATION_MAX_TAKE_PROFITS)
        {
         validation_error=
            "Visualization enabled TP count is invalid.";

         return(false);
        }

      int validated_enabled_count=0;

      for(int index=0;
          index<FTS_VISUALIZATION_MAX_TAKE_PROFITS;
          index++)
        {
         string tp_error="";

         if(!take_profits[index].Validate(
               tp_error))
           {
            validation_error=
               StringFormat(
                  "Visualization TP%d is invalid: %s",
                  index+1,
                  tp_error);

            return(false);
           }

         if(!take_profits[index].enabled)
            continue;

         validated_enabled_count++;

         if(direction==FTS_VISUALIZATION_DIRECTION_BUY &&
            take_profits[index].target_price<=entry_price)
           {
            validation_error=
               "BUY visualization TP must be above Entry.";

            return(false);
           }

         if(direction==FTS_VISUALIZATION_DIRECTION_SELL &&
            take_profits[index].target_price>=entry_price)
           {
            validation_error=
               "SELL visualization TP must be below Entry.";

            return(false);
           }
        }

      if(validated_enabled_count!=
         enabled_take_profit_count)
        {
         validation_error=
            "Visualization enabled TP count does not match TP records.";

         return(false);
        }

      if(risk_approved &&
         (!risk_evaluated ||
          risk_vetoed ||
          risk_decision_id==0))
        {
         validation_error=
            "Visualization approved Risk state is inconsistent.";

         return(false);
        }

      if(risk_vetoed &&
         risk_approved)
        {
         validation_error=
            "Visualization Risk state cannot be approved and vetoed.";

         return(false);
        }

      if(!MathIsValidNumber(approved_volume) ||
         approved_volume<0.0 ||
         !MathIsValidNumber(risk_percent) ||
         risk_percent<0.0 ||
         !MathIsValidNumber(quality_score) ||
         quality_score<0.0 ||
         quality_score>100.0)
        {
         validation_error=
            "Visualization trade-plan metrics are invalid.";

         return(false);
        }

      return(true);
     }

   bool ShouldDisplay()
     {
      if(!valid ||
         !candidate_valid ||
         expired ||
         cancelled)
         return(false);

      if(risk_vetoed)
         return(false);

      if(risk_approved)
         return(true);

      return(
         display_pending_plan &&
         candidate_active);
     }
  };

//+------------------------------------------------------------------+
//| One authoritative partial-close execution record.                |
//+------------------------------------------------------------------+
struct SFTSVisualizationPartialCloseRecord
  {
   ulong event_id;
   datetime execution_time;
   double execution_price;
   double closed_volume;
   double remaining_volume;
   double realized_profit;
   bool valid;
   string reason;

   void Reset()
     {
      event_id=0;
      execution_time=0;
      execution_price=0.0;
      closed_volume=0.0;
      remaining_volume=0.0;
      realized_profit=0.0;
      valid=false;
      reason="";
     }

   bool Validate(string &validation_error)
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Partial-close record is not marked valid.";
         return(false);
        }

      if(event_id==0 ||
         execution_time<=0 ||
         !MathIsValidNumber(execution_price) ||
         execution_price<=0.0 ||
         !MathIsValidNumber(closed_volume) ||
         closed_volume<=0.0 ||
         !MathIsValidNumber(remaining_volume) ||
         remaining_volume<0.0 ||
         !MathIsValidNumber(realized_profit))
        {
         validation_error="Partial-close record fields are invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Authoritative executed-position lifecycle snapshot.               |
//+------------------------------------------------------------------+
struct SFTSVisualizationPositionSnapshot
  {
   ulong position_id;
   ulong lifecycle_id;
   ulong candidate_id;

   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_VISUALIZATION_TRADE_DIRECTION direction;

   datetime update_time;
   datetime open_time;
   datetime close_time;

   double open_price;
   double initial_volume;
   double current_volume;
   double current_stop_loss;
   double take_profit_1;
   double take_profit_2;
   double take_profit_3;
   double trailing_stop_price;
   double close_price;
   double floating_profit;
   double realized_profit;

   SFTSVisualizationPartialCloseRecord partial_closes[
      FTS_VISUALIZATION_MAX_PARTIAL_CLOSES];

   int partial_close_count;

   bool break_even_active;
   bool trailing_stop_active;
   bool active;
   bool closed;
   bool recovered;
   bool valid;

   string lifecycle_state;
   string close_reason;
   string message;

   void Reset()
     {
      position_id=0;
      lifecycle_id=0;
      candidate_id=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      direction=FTS_VISUALIZATION_DIRECTION_NONE;
      update_time=0;
      open_time=0;
      close_time=0;
      open_price=0.0;
      initial_volume=0.0;
      current_volume=0.0;
      current_stop_loss=0.0;
      take_profit_1=0.0;
      take_profit_2=0.0;
      take_profit_3=0.0;
      trailing_stop_price=0.0;
      close_price=0.0;
      floating_profit=0.0;
      realized_profit=0.0;
      partial_close_count=0;

      for(int index=0;
          index<FTS_VISUALIZATION_MAX_PARTIAL_CLOSES;
          index++)
         partial_closes[index].Reset();

      break_even_active=false;
      trailing_stop_active=false;
      active=false;
      closed=false;
      recovered=false;
      valid=false;
      lifecycle_state="";
      close_reason="";
      message="";
     }

   bool Validate(string &validation_error)
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Position snapshot is not marked valid.";
         return(false);
        }

      if(position_id==0 ||
         lifecycle_id==0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         direction==FTS_VISUALIZATION_DIRECTION_NONE ||
         update_time<=0 ||
         open_time<=0)
        {
         validation_error="Position snapshot identity is invalid.";
         return(false);
        }

      if(update_time<open_time)
        {
         validation_error="Position snapshot update precedes open time.";
         return(false);
        }

      if(!MathIsValidNumber(open_price) ||
         open_price<=0.0 ||
         !MathIsValidNumber(initial_volume) ||
         initial_volume<=0.0 ||
         !MathIsValidNumber(current_volume) ||
         current_volume<0.0 ||
         current_volume>initial_volume ||
         !MathIsValidNumber(current_stop_loss) ||
         current_stop_loss<0.0 ||
         !MathIsValidNumber(take_profit_1) ||
         take_profit_1<0.0 ||
         !MathIsValidNumber(take_profit_2) ||
         take_profit_2<0.0 ||
         !MathIsValidNumber(take_profit_3) ||
         take_profit_3<0.0 ||
         !MathIsValidNumber(trailing_stop_price) ||
         trailing_stop_price<0.0 ||
         !MathIsValidNumber(close_price) ||
         close_price<0.0 ||
         !MathIsValidNumber(floating_profit) ||
         !MathIsValidNumber(realized_profit))
        {
         validation_error="Position snapshot numeric fields are invalid.";
         return(false);
        }

      if(active && closed)
        {
         validation_error="Position cannot be active and closed simultaneously.";
         return(false);
        }

      if(closed)
        {
         if(close_time<open_time ||
            close_price<=0.0 ||
            current_volume!=0.0)
           {
            validation_error="Closed-position fields are inconsistent.";
            return(false);
           }
        }
      else if(close_time!=0 || close_price!=0.0)
        {
         validation_error="Open-position snapshot contains close fields.";
         return(false);
        }

      if(trailing_stop_active && trailing_stop_price<=0.0)
        {
         validation_error="Trailing state requires a valid trailing-stop price.";
         return(false);
        }

      if(partial_close_count<0 ||
         partial_close_count>FTS_VISUALIZATION_MAX_PARTIAL_CLOSES)
        {
         validation_error="Partial-close count is invalid.";
         return(false);
        }

      datetime previous_time=open_time;
      double remaining=initial_volume;

      for(int index=0;index<partial_close_count;index++)
        {
         string partial_error="";

         if(!partial_closes[index].Validate(partial_error))
           {
            validation_error=StringFormat(
               "Partial close %d is invalid: %s",
               index+1,
               partial_error);
            return(false);
           }

         if(partial_closes[index].execution_time<previous_time ||
            partial_closes[index].execution_time>update_time ||
            partial_closes[index].closed_volume>remaining)
           {
            validation_error="Partial-close chronology or volume is invalid.";
            return(false);
           }

         remaining=partial_closes[index].remaining_volume;
         previous_time=partial_closes[index].execution_time;
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| System/engine health classification (Visualization payload).    |
//+------------------------------------------------------------------+
enum ENUM_FTS_VISUALIZATION_HEALTH
  {
   FTS_VISUALIZATION_HEALTH_UNKNOWN = 0,
   FTS_VISUALIZATION_HEALTH_HEALTHY,
   FTS_VISUALIZATION_HEALTH_DEGRADED,
   FTS_VISUALIZATION_HEALTH_UNHEALTHY
  };

//+------------------------------------------------------------------+
//| Runtime status adapter consumed by the Visualization Engine.      |
//|                                                                  |
//| The Integration Engine will populate this structure in Part 6H.  |
//| It intentionally avoids including the Integration header here,    |
//| preventing a circular include dependency.                         |
//+------------------------------------------------------------------+
struct SFTSVisualizationRuntimeStatus
  {
   string symbol;
   ENUM_TIMEFRAMES timeframe;

   string system_state;
   ENUM_FTS_VISUALIZATION_HEALTH health;

   datetime evaluation_time;

   int required_engine_count;
   int healthy_engine_count;
   int degraded_engine_count;
   int unhealthy_engine_count;

   int optional_engine_count;
   int optional_unhealthy_engine_count;
   int optional_not_required_engine_count;

   string engine_health_alert;
   string engine_health_detail;

   bool configured;
   bool initialized;
   bool running;
   bool operational;

   bool terminal_connected;
   bool symbol_synchronized;
   bool terminal_trade_allowed;
   bool mql_trade_allowed;

   bool market_analysis_gate_open;
   bool entry_gate_open;
   bool risk_gate_open;
   bool execution_gate_open;
   bool recovery_gate_open;
   bool portfolio_gate_open;
   bool lifecycle_gate_open;
   bool health_gate_open;
   bool trading_gate_open;

   bool entries_enabled;
   bool execution_enabled;
   bool position_management_enabled;

   bool analytics_enabled;
   bool ai_runtime_enabled;

   double current_spread_points;
   bool spread_available;

   // Phase 20D authoritative dashboard values. These are populated by
   // SystemIntegration from their owning runtime engines. Visualization
   // formats and displays them but never recalculates them.
   bool trend_available;
   bool confirmation_score_available;
   bool entry_score_available;
   bool atr_available;
   bool risk_percent_available;
   bool position_volume_available;
   bool floating_profit_available;
   bool trade_state_available;
   bool active_trade_exists;

   double confirmation_score;
   double entry_score;
   double atr_value;
   double floating_profit;
   string trade_state;

   bool market_snapshot_available;
   ENUM_FTS_VISUALIZATION_ANALYSIS_DIRECTION market_bias;

   int structure_marker_count;
   int liquidity_level_count;
   int order_block_count;

   string confirmation_status;
   string entry_status;
   string risk_status;
   string execution_status;

   ulong active_candidate_id;

   ENUM_FTS_VISUALIZATION_TRADE_DIRECTION displayed_direction;

   double displayed_entry_price;
   double displayed_stop_loss_price;
   double displayed_take_profit_price;
   double displayed_take_profit_2_price;
   double displayed_take_profit_3_price;

   double displayed_position_volume;
   double displayed_risk_percent;
   double displayed_r_multiple;

   string message;
   string last_error;

   bool valid;

   void Reset()
     {
      symbol="";
      timeframe=PERIOD_CURRENT;

      system_state="";
      health=FTS_VISUALIZATION_HEALTH_UNKNOWN;

      evaluation_time=0;

      required_engine_count=0;
      healthy_engine_count=0;
      degraded_engine_count=0;
      unhealthy_engine_count=0;

      optional_engine_count=0;
      optional_unhealthy_engine_count=0;
      optional_not_required_engine_count=0;

      engine_health_alert="UNKNOWN";
      engine_health_detail="";

      configured=false;
      initialized=false;
      running=false;
      operational=false;

      terminal_connected=false;
      symbol_synchronized=false;
      terminal_trade_allowed=false;
      mql_trade_allowed=false;

      market_analysis_gate_open=false;
      entry_gate_open=false;
      risk_gate_open=false;
      execution_gate_open=false;
      recovery_gate_open=false;
      portfolio_gate_open=false;
      lifecycle_gate_open=false;
      health_gate_open=false;
      trading_gate_open=false;

      entries_enabled=false;
      execution_enabled=false;
      position_management_enabled=false;

      analytics_enabled=false;
      ai_runtime_enabled=false;

      current_spread_points=0.0;
      spread_available=false;

      trend_available=false;
      confirmation_score_available=false;
      entry_score_available=false;
      atr_available=false;
      risk_percent_available=false;
      position_volume_available=false;
      floating_profit_available=false;
      trade_state_available=false;
      active_trade_exists=false;

      confirmation_score=0.0;
      entry_score=0.0;
      atr_value=0.0;
      floating_profit=0.0;
      trade_state="IDLE";

      market_snapshot_available=false;
      market_bias=FTS_VISUALIZATION_ANALYSIS_NONE;

      structure_marker_count=0;
      liquidity_level_count=0;
      order_block_count=0;

      confirmation_status="WAITING";
      entry_status="WAITING";
      risk_status="WAITING";
      execution_status="WAITING";

      active_candidate_id=0;

      displayed_direction=
         FTS_VISUALIZATION_DIRECTION_NONE;

      displayed_entry_price=0.0;
      displayed_stop_loss_price=0.0;
      displayed_take_profit_price=0.0;
      displayed_take_profit_2_price=0.0;
      displayed_take_profit_3_price=0.0;

      displayed_position_volume=0.0;
      displayed_risk_percent=0.0;
      displayed_r_multiple=0.0;

      message="";
      last_error="";

      valid=false;
     }

   bool Validate(
      string &validation_error)
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Visualization runtime status is not marked valid.";

         return(false);
        }

      if(StringLen(symbol)==0)
        {
         validation_error=
            "Visualization runtime status symbol is required.";

         return(false);
        }

      if(timeframe==PERIOD_CURRENT)
        {
         validation_error=
            "Visualization runtime status timeframe must be explicit.";

         return(false);
        }

      if(StringLen(system_state)==0 ||
         evaluation_time<=0)
        {
         validation_error=
            "Visualization runtime status identity is invalid.";

         return(false);
        }

      if(required_engine_count<0 ||
         healthy_engine_count<0 ||
         degraded_engine_count<0 ||
         unhealthy_engine_count<0)
        {
         validation_error=
            "Visualization runtime status engine counts cannot be negative.";

         return(false);
        }

      if(healthy_engine_count+
            degraded_engine_count+
            unhealthy_engine_count>
         required_engine_count)
        {
         validation_error=
            "Visualization runtime status engine counts are inconsistent.";

         return(false);
        }

      if(trading_gate_open &&
         (!market_analysis_gate_open ||
          !entry_gate_open ||
          !risk_gate_open ||
          !execution_gate_open ||
          !recovery_gate_open ||
          !portfolio_gate_open ||
          !lifecycle_gate_open ||
          !health_gate_open))
        {
         validation_error=
            "Visualization runtime status trading gate is inconsistent.";

         return(false);
        }

      if(entries_enabled &&
         !trading_gate_open)
        {
         validation_error=
            "Visualization runtime status entries are enabled while trading is gated.";

         return(false);
        }

      if(execution_enabled &&
         !trading_gate_open)
        {
         validation_error=
            "Visualization runtime status execution is enabled while trading is gated.";

         return(false);
        }

      if(ai_runtime_enabled)
        {
         validation_error=
            "Visualization runtime status AI runtime must remain disabled in v1.0.";

         return(false);
        }

      if(!MathIsValidNumber(current_spread_points) ||
         current_spread_points<0.0)
        {
         validation_error=
            "Visualization runtime status spread is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(confirmation_score) ||
         confirmation_score<0.0 ||
         !MathIsValidNumber(entry_score) ||
         entry_score<0.0 ||
         !MathIsValidNumber(atr_value) ||
         atr_value<0.0 ||
         !MathIsValidNumber(floating_profit))
        {
         validation_error=
            "Visualization runtime dashboard values are invalid.";

         return(false);
        }

      if((confirmation_score_available && confirmation_score>100.0) ||
         (entry_score_available && entry_score>100.0))
        {
         validation_error=
            "Visualization runtime score exceeds the supported 0-100 range.";

         return(false);
        }

      if(trade_state_available && StringLen(trade_state)==0)
        {
         validation_error=
            "Visualization runtime trade state is empty.";

         return(false);
        }

      if(structure_marker_count<0 ||
         liquidity_level_count<0 ||
         order_block_count<0)
        {
         validation_error=
            "Visualization runtime analytical counts cannot be negative.";

         return(false);
        }

      if(displayed_direction<
            FTS_VISUALIZATION_DIRECTION_NONE ||
         displayed_direction>
            FTS_VISUALIZATION_DIRECTION_SELL)
        {
         validation_error=
            "Visualization runtime trade direction is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(displayed_entry_price) ||
         !MathIsValidNumber(displayed_stop_loss_price) ||
         !MathIsValidNumber(displayed_take_profit_price) ||
         !MathIsValidNumber(displayed_take_profit_2_price) ||
         !MathIsValidNumber(displayed_take_profit_3_price) ||
         displayed_entry_price<0.0 ||
         displayed_stop_loss_price<0.0 ||
         displayed_take_profit_price<0.0 ||
         displayed_take_profit_2_price<0.0 ||
         displayed_take_profit_3_price<0.0)
        {
         validation_error=
            "Visualization runtime trade prices are invalid.";

         return(false);
        }

      if(!MathIsValidNumber(displayed_position_volume) ||
         displayed_position_volume<0.0 ||
         !MathIsValidNumber(displayed_risk_percent) ||
         displayed_risk_percent<0.0 ||
         displayed_risk_percent>100.0 ||
         !MathIsValidNumber(displayed_r_multiple) ||
         displayed_r_multiple<0.0)
        {
         validation_error=
            "Visualization runtime trade metrics are invalid.";

         return(false);
        }

      if(active_candidate_id>0 &&
         displayed_direction==
            FTS_VISUALIZATION_DIRECTION_NONE)
        {
         validation_error=
            "Active visualization candidate requires a trade direction.";

         return(false);
        }

      if(active_candidate_id==0 && !active_trade_exists &&
         (displayed_entry_price>0.0 ||
          displayed_stop_loss_price>0.0 ||
          displayed_take_profit_price>0.0 ||
          displayed_take_profit_2_price>0.0 ||
          displayed_take_profit_3_price>0.0 ||
          displayed_position_volume>0.0 ||
          displayed_risk_percent>0.0 ||
          displayed_r_multiple>0.0 ||
          position_volume_available ||
          risk_percent_available ||
          floating_profit_available))
        {
         validation_error=
            "Visualization runtime trade metrics require a candidate or live trade.";

         return(false);
        }

      return(true);
     }
  };

#define FTS_VISUALIZATION_RENDER_CONTEXT_VERSION_MAJOR 1
#define FTS_VISUALIZATION_RENDER_CONTEXT_VERSION_MINOR 0
#define FTS_VISUALIZATION_RENDER_CONTEXT_VERSION_PATCH 0

//+------------------------------------------------------------------+
//| Provenance supplied by the integration layer.                    |
//+------------------------------------------------------------------+
struct SFTSVisualizationSnapshotProvenance
  {
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   datetime closed_bar_time;

   string market_structure_fingerprint;
   string liquidity_fingerprint;
   string order_block_fingerprint;
   string fvg_snapshot_fingerprint;
   string confirmation_context_fvg_fingerprint;
   string entry_fvg_fingerprint;
   string approved_trade_plan_fingerprint;

   bool market_structure_committed;
   bool liquidity_committed;
   bool order_block_committed;
   bool fvg_committed;
   bool confirmation_required;
   bool confirmation_committed;
   bool entry_required;
   bool entry_committed;
   bool approved_trade_plan_required;
   bool approved_trade_plan_committed;
   bool valid;

   void Reset()
     {
      analysis_cycle_id=0;
      snapshot_generation=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      market_structure_fingerprint="";
      liquidity_fingerprint="";
      order_block_fingerprint="";
      fvg_snapshot_fingerprint="";
      confirmation_context_fvg_fingerprint="";
      entry_fvg_fingerprint="";
      approved_trade_plan_fingerprint="";
      market_structure_committed=false;
      liquidity_committed=false;
      order_block_committed=false;
      fvg_committed=false;
      confirmation_required=false;
      confirmation_committed=false;
      entry_required=false;
      entry_committed=false;
      approved_trade_plan_required=false;
      approved_trade_plan_committed=false;
      valid=false;
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         closed_bar_time<=0)
        {
         error_message="Visualization snapshot provenance identity is invalid.";
         return(false);
        }

      if(!market_structure_committed ||
         !liquidity_committed ||
         !order_block_committed ||
         !fvg_committed)
        {
         error_message="One or more mandatory analytical snapshots are not committed.";
         return(false);
        }

      if(StringLen(market_structure_fingerprint)==0 ||
         StringLen(liquidity_fingerprint)==0 ||
         StringLen(order_block_fingerprint)==0 ||
         StringLen(fvg_snapshot_fingerprint)==0)
        {
         error_message="One or more mandatory analytical fingerprints are empty.";
         return(false);
        }

      if(confirmation_required)
        {
         if(!confirmation_committed ||
            StringLen(confirmation_context_fvg_fingerprint)==0)
           {
            error_message="Required Confirmation provenance is incomplete.";
            return(false);
           }

         if(confirmation_context_fvg_fingerprint!=fvg_snapshot_fingerprint)
           {
            error_message="Confirmation FVG fingerprint differs from the authoritative FVG snapshot.";
            return(false);
           }
        }

      if(entry_required)
        {
         if(!entry_committed ||
            StringLen(entry_fvg_fingerprint)==0)
           {
            error_message="Required Entry provenance is incomplete.";
            return(false);
           }

         if(entry_fvg_fingerprint!=fvg_snapshot_fingerprint)
           {
            error_message="Entry FVG fingerprint differs from the authoritative FVG snapshot.";
            return(false);
           }
        }

      if(approved_trade_plan_required)
        {
         if(!approved_trade_plan_committed ||
            StringLen(approved_trade_plan_fingerprint)==0)
           {
            error_message="Required approved trade-plan provenance is incomplete.";
            return(false);
           }
        }

      return(true);
     }

   // Stable upstream identity. Coordinator-owned publication metadata is
   // deliberately excluded so retries of the same analytical state compare
   // equal before a generation or publication id is allocated.
   string BuildSourceFingerprint() const
     {
      return(
         StringFormat(
            "VIS_SOURCE|%s|%d|%I64u|%I64d|MS=%s|LQ=%s|OB=%s|FVG=%s|CFVG=%s|EFVG=%s|ATP=%s",
            symbol,
            (int)timeframe,
            analysis_cycle_id,
            (long)closed_bar_time,
            market_structure_fingerprint,
            liquidity_fingerprint,
            order_block_fingerprint,
            fvg_snapshot_fingerprint,
            confirmation_context_fvg_fingerprint,
            entry_fvg_fingerprint,
            approved_trade_plan_fingerprint));
     }

   string BuildFingerprint() const
     {
      return(
         StringFormat(
            "VIS_CONTEXT|%s|%d|%I64u|%I64u|%I64d|MS=%s|LQ=%s|OB=%s|FVG=%s|CFVG=%s|EFVG=%s|ATP=%s",
            symbol,
            (int)timeframe,
            analysis_cycle_id,
            snapshot_generation,
            (long)closed_bar_time,
            market_structure_fingerprint,
            liquidity_fingerprint,
            order_block_fingerprint,
            fvg_snapshot_fingerprint,
            confirmation_context_fvg_fingerprint,
            entry_fvg_fingerprint,
            approved_trade_plan_fingerprint));
     }
  };

//+------------------------------------------------------------------+
//| Immutable rendering contract.                                    |
//+------------------------------------------------------------------+
struct SFTSVisualizationRenderContext
  {
   ulong publication_id;
   datetime publication_time;
   SFTSVisualizationSnapshotProvenance provenance;
   SFTSVisualizationMarketAnalysis market_analysis;
   SFTSVisualizationTradePlan trade_plan;
   bool trade_plan_available;
   string context_fingerprint;
   bool committed;
   bool valid;
   string message;

   void Reset()
     {
      publication_id=0;
      publication_time=0;
      provenance.Reset();
      market_analysis.Reset();
      trade_plan.Reset();
      trade_plan_available=false;
      context_fingerprint="";
      committed=false;
      valid=false;
      message="";
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      string provenance_error="";
      if(!provenance.Validate(provenance_error))
        {
         error_message="Visualization provenance invalid: "+provenance_error;
         return(false);
        }

      string analysis_error="";
      SFTSVisualizationMarketAnalysis analysis_copy=market_analysis;
      if(!analysis_copy.Validate(analysis_error))
        {
         error_message="Visualization market analysis invalid: "+analysis_error;
         return(false);
        }

      if(publication_id==0 ||
         publication_time<=0 ||
         !committed ||
         !valid ||
         StringLen(context_fingerprint)==0)
        {
         error_message="Visualization render context publication state is invalid.";
         return(false);
        }

      if(market_analysis.analysis_id!=provenance.analysis_cycle_id ||
         market_analysis.symbol!=provenance.symbol ||
         market_analysis.timeframe!=provenance.timeframe ||
         market_analysis.closed_bar_time!=provenance.closed_bar_time)
        {
         error_message="Visualization market analysis identity differs from render-context provenance.";
         return(false);
        }

      if(context_fingerprint!=provenance.BuildFingerprint())
        {
         error_message="Visualization render-context fingerprint is not reproducible.";
         return(false);
        }

      if(trade_plan_available)
        {
         string plan_error="";
         SFTSVisualizationTradePlan plan_copy=trade_plan;
         if(!plan_copy.Validate(plan_error))
           {
            error_message="Visualization trade plan invalid: "+plan_error;
            return(false);
           }

         if(trade_plan.symbol!=provenance.symbol ||
            trade_plan.timeframe!=provenance.timeframe)
           {
            error_message="Visualization trade-plan symbol or timeframe differs from render-context provenance.";
            return(false);
           }

         if(provenance.approved_trade_plan_required &&
            !provenance.approved_trade_plan_committed)
           {
            error_message="Visualization trade plan is available but its committed provenance is incomplete.";
            return(false);
           }
        }
      else if(provenance.approved_trade_plan_required)
        {
         error_message="Committed trade plan is required but absent from the render context.";
         return(false);
        }

      return(true);
     }

   bool IsForChart(const string chart_symbol,
                   const ENUM_TIMEFRAMES chart_timeframe,
                   string &error_message) const
     {
      error_message="";

      if(chart_symbol!=provenance.symbol)
        {
         error_message=StringFormat(
            "Visualization context symbol mismatch: expected=%s received=%s.",
            provenance.symbol,
            chart_symbol);
         return(false);
        }

      if(chart_timeframe!=provenance.timeframe)
        {
         error_message=StringFormat(
            "Visualization context timeframe mismatch: expected=%d received=%d.",
            (int)provenance.timeframe,
            (int)chart_timeframe);
         return(false);
        }

      return(true);
     }

   int RenderableObjectCount() const
     {
      int count=0;
      count+=market_analysis.structure_marker_count;
      count+=market_analysis.liquidity_level_count;
      count+=market_analysis.order_block_count;
      count+=market_analysis.fair_value_gap_count;

      SFTSVisualizationTradePlan plan_copy=trade_plan;
      if(trade_plan_available && plan_copy.ShouldDisplay())
        {
         count+=2; // Entry and Stop Loss.
         count+=trade_plan.enabled_take_profit_count;
        }

      return(count);
     }
  };

//+------------------------------------------------------------------+
//| Backward-compatible committed snapshot contract.                 |
//+------------------------------------------------------------------+
struct SFTSCommittedVisualizationSnapshot
  {
   ulong publication_id;
   datetime publication_time;
   SFTSVisualizationSnapshotProvenance provenance;
   SFTSVisualizationMarketAnalysis market_analysis;
   SFTSVisualizationTradePlan trade_plan;
   bool trade_plan_available;
   string snapshot_fingerprint;
   bool committed;
   bool valid;
   string message;

   void Reset()
     {
      publication_id=0;
      publication_time=0;
      provenance.Reset();
      market_analysis.Reset();
      trade_plan.Reset();
      trade_plan_available=false;
      snapshot_fingerprint="";
      committed=false;
      valid=false;
      message="";
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      SFTSVisualizationRenderContext context;
      context.Reset();
      context.publication_id=publication_id;
      context.publication_time=publication_time;
      context.provenance=provenance;
      context.market_analysis=market_analysis;
      context.trade_plan=trade_plan;
      context.trade_plan_available=trade_plan_available;
      context.context_fingerprint=snapshot_fingerprint;
      context.committed=committed;
      context.valid=valid;
      context.message=message;

      return(context.Validate(error_message));
     }

   void ToRenderContext(SFTSVisualizationRenderContext &context) const
     {
      context.Reset();
      context.publication_id=publication_id;
      context.publication_time=publication_time;
      context.provenance=provenance;
      context.market_analysis=market_analysis;
      context.trade_plan=trade_plan;
      context.trade_plan_available=trade_plan_available;
      context.context_fingerprint=snapshot_fingerprint;
      context.committed=committed;
      context.valid=valid;
      context.message=message;
     }
  };

// Runtime-only presentation is intentionally outside the immutable analytical
// context. These values may change on a timer or tick without publishing a new
// analytical generation.
struct SFTSVisualizationRuntimePresentationContext
  {
   bool position_available;
   bool dashboard_available;
   bool clear_trade_plan;
   bool clear_market_analysis;
   SFTSVisualizationPositionSnapshot position_snapshot;
   SFTSVisualizationRuntimeStatus runtime_status;

   void Reset()
     {
      position_available=false;
      dashboard_available=false;
      clear_trade_plan=false;
      clear_market_analysis=false;
      position_snapshot.Reset();
      runtime_status.Reset();
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(position_available)
        {
         string position_error="";
         SFTSVisualizationPositionSnapshot position_copy=position_snapshot;
         if(!position_copy.Validate(position_error))
           {
            error_message="Visualization position presentation is invalid: "+position_error;
            return(false);
           }
        }
      if(dashboard_available)
        {
         string dashboard_error="";
         SFTSVisualizationRuntimeStatus status_copy=runtime_status;
         if(!status_copy.Validate(dashboard_error))
           {
            error_message="Visualization dashboard presentation is invalid: "+dashboard_error;
            return(false);
           }
        }
      return(true);
     }
  };

// Higher-level transaction accepted by integration adapters. It prevents
// runtime presentation state and lifecycle commands from mutating the
// committed analytical transport.
struct SFTSVisualizationRendererTransaction
  {
   SFTSVisualizationRenderContext committed_context;
   SFTSVisualizationRuntimePresentationContext runtime_context;

   void Reset()
     {
      committed_context.Reset();
      runtime_context.Reset();
     }
  };

#endif
