//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_MarketAnalysisRoutingCoordinator.mqh                |
//+------------------------------------------------------------------+
#ifndef FTS_MARKET_ANALYSIS_ROUTING_COORDINATOR_MQH
#define FTS_MARKET_ANALYSIS_ROUTING_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_ClosedBarRuntimeCoordinator.mqh>

#define FTS_ANALYSIS_ROUTE_SCHEMA_VERSION 26067
#define FTS_ANALYSIS_ROUTE_COMPONENT_COUNT 8
#define FTS_ANALYSIS_ROUTE_MAX_TEXT 256

enum ENUM_FTS_ANALYSIS_ROUTE_STATE
  {
   FTS_ANALYSIS_ROUTE_STATE_CREATED=0,
   FTS_ANALYSIS_ROUTE_STATE_CONFIGURED,
   FTS_ANALYSIS_ROUTE_STATE_INITIALIZED,
   FTS_ANALYSIS_ROUTE_STATE_IDLE,
   FTS_ANALYSIS_ROUTE_STATE_ACTIVE,
   FTS_ANALYSIS_ROUTE_STATE_PROCESSING,
   FTS_ANALYSIS_ROUTE_STATE_VALIDATED,
   FTS_ANALYSIS_ROUTE_STATE_PUBLISHED,
   FTS_ANALYSIS_ROUTE_STATE_REJECTED,
   FTS_ANALYSIS_ROUTE_STATE_INVALIDATED,
   FTS_ANALYSIS_ROUTE_STATE_FAILED
  };

enum ENUM_FTS_ANALYSIS_ROUTE_COMPONENT
  {
   FTS_ANALYSIS_ROUTE_COMPONENT_NONE=0,
   FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_DATA,
   FTS_ANALYSIS_ROUTE_COMPONENT_TIMEFRAME,
   FTS_ANALYSIS_ROUTE_COMPONENT_INDICATORS,
   FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_STRUCTURE,
   FTS_ANALYSIS_ROUTE_COMPONENT_LIQUIDITY,
   FTS_ANALYSIS_ROUTE_COMPONENT_ORDER_BLOCKS,
   FTS_ANALYSIS_ROUTE_COMPONENT_CONFIRMATION,
   FTS_ANALYSIS_ROUTE_COMPONENT_ENTRY
  };

enum ENUM_FTS_ANALYSIS_ROUTE_ISSUE
  {
   FTS_ANALYSIS_ROUTE_ISSUE_NONE=0,
   FTS_ANALYSIS_ROUTE_ISSUE_NOT_CONFIGURED,
   FTS_ANALYSIS_ROUTE_ISSUE_NOT_INITIALIZED,
   FTS_ANALYSIS_ROUTE_ISSUE_INVALID_POLICY,
   FTS_ANALYSIS_ROUTE_ISSUE_INVALID_STATE,
   FTS_ANALYSIS_ROUTE_ISSUE_INVALID_CYCLE,
   FTS_ANALYSIS_ROUTE_ISSUE_DUPLICATE_CYCLE,
   FTS_ANALYSIS_ROUTE_ISSUE_DUPLICATE_COMPONENT,
   FTS_ANALYSIS_ROUTE_ISSUE_ORDER_VIOLATION,
   FTS_ANALYSIS_ROUTE_ISSUE_CYCLE_MISMATCH,
   FTS_ANALYSIS_ROUTE_ISSUE_SNAPSHOT_MISMATCH,
   FTS_ANALYSIS_ROUTE_ISSUE_BAR_MISMATCH,
   FTS_ANALYSIS_ROUTE_ISSUE_SYMBOL_MISMATCH,
   FTS_ANALYSIS_ROUTE_ISSUE_TIMEFRAME_MISMATCH,
   FTS_ANALYSIS_ROUTE_ISSUE_DEPENDENCY_MISSING,
   FTS_ANALYSIS_ROUTE_ISSUE_COMPONENT_FAILED,
   FTS_ANALYSIS_ROUTE_ISSUE_OUTPUT_INVALID,
   FTS_ANALYSIS_ROUTE_ISSUE_OUTPUT_STALE,
   FTS_ANALYSIS_ROUTE_ISSUE_PIPELINE_INCOMPLETE,
   FTS_ANALYSIS_ROUTE_ISSUE_RUNTIME_PUBLICATION_FAILED,
   FTS_ANALYSIS_ROUTE_ISSUE_EXPLICIT_REJECTION,
   FTS_ANALYSIS_ROUTE_ISSUE_EXPLICIT_INVALIDATION,
   FTS_ANALYSIS_ROUTE_ISSUE_INTERNAL_FAILURE
  };

string FTSAnalysisRouteStateToString(const ENUM_FTS_ANALYSIS_ROUTE_STATE value)
  {
   switch(value)
     {
      case FTS_ANALYSIS_ROUTE_STATE_CREATED:     return("CREATED");
      case FTS_ANALYSIS_ROUTE_STATE_CONFIGURED:  return("CONFIGURED");
      case FTS_ANALYSIS_ROUTE_STATE_INITIALIZED: return("INITIALIZED");
      case FTS_ANALYSIS_ROUTE_STATE_IDLE:        return("IDLE");
      case FTS_ANALYSIS_ROUTE_STATE_ACTIVE:      return("ACTIVE");
      case FTS_ANALYSIS_ROUTE_STATE_PROCESSING:  return("PROCESSING");
      case FTS_ANALYSIS_ROUTE_STATE_VALIDATED:   return("VALIDATED");
      case FTS_ANALYSIS_ROUTE_STATE_PUBLISHED:   return("PUBLISHED");
      case FTS_ANALYSIS_ROUTE_STATE_REJECTED:    return("REJECTED");
      case FTS_ANALYSIS_ROUTE_STATE_INVALIDATED: return("INVALIDATED");
      case FTS_ANALYSIS_ROUTE_STATE_FAILED:      return("FAILED");
     }

   return("UNKNOWN");
  }

string FTSAnalysisRouteComponentToString(
   const ENUM_FTS_ANALYSIS_ROUTE_COMPONENT value)
  {
   switch(value)
     {
      case FTS_ANALYSIS_ROUTE_COMPONENT_NONE:
         return("NONE");

      case FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_DATA:
         return("MARKET_DATA");

      case FTS_ANALYSIS_ROUTE_COMPONENT_TIMEFRAME:
         return("TIMEFRAME");

      case FTS_ANALYSIS_ROUTE_COMPONENT_INDICATORS:
         return("INDICATORS");

      case FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_STRUCTURE:
         return("MARKET_STRUCTURE");

      case FTS_ANALYSIS_ROUTE_COMPONENT_LIQUIDITY:
         return("LIQUIDITY");

      case FTS_ANALYSIS_ROUTE_COMPONENT_ORDER_BLOCKS:
         return("ORDER_BLOCKS");

      case FTS_ANALYSIS_ROUTE_COMPONENT_CONFIRMATION:
         return("CONFIRMATION");

      case FTS_ANALYSIS_ROUTE_COMPONENT_ENTRY:
         return("ENTRY");
     }

   return("UNKNOWN");
  }

string FTSAnalysisRouteIssueToString(
   const ENUM_FTS_ANALYSIS_ROUTE_ISSUE value)
  {
   switch(value)
     {
      case FTS_ANALYSIS_ROUTE_ISSUE_NONE:
         return("NONE");

      case FTS_ANALYSIS_ROUTE_ISSUE_NOT_CONFIGURED:
         return("NOT_CONFIGURED");

      case FTS_ANALYSIS_ROUTE_ISSUE_NOT_INITIALIZED:
         return("NOT_INITIALIZED");

      case FTS_ANALYSIS_ROUTE_ISSUE_INVALID_POLICY:
         return("INVALID_POLICY");

      case FTS_ANALYSIS_ROUTE_ISSUE_INVALID_STATE:
         return("INVALID_STATE");

      case FTS_ANALYSIS_ROUTE_ISSUE_INVALID_CYCLE:
         return("INVALID_CYCLE");

      case FTS_ANALYSIS_ROUTE_ISSUE_DUPLICATE_CYCLE:
         return("DUPLICATE_CYCLE");

      case FTS_ANALYSIS_ROUTE_ISSUE_DUPLICATE_COMPONENT:
         return("DUPLICATE_COMPONENT");

      case FTS_ANALYSIS_ROUTE_ISSUE_ORDER_VIOLATION:
         return("ORDER_VIOLATION");

      case FTS_ANALYSIS_ROUTE_ISSUE_CYCLE_MISMATCH:
         return("CYCLE_MISMATCH");

      case FTS_ANALYSIS_ROUTE_ISSUE_SNAPSHOT_MISMATCH:
         return("SNAPSHOT_MISMATCH");

      case FTS_ANALYSIS_ROUTE_ISSUE_BAR_MISMATCH:
         return("BAR_MISMATCH");

      case FTS_ANALYSIS_ROUTE_ISSUE_SYMBOL_MISMATCH:
         return("SYMBOL_MISMATCH");

      case FTS_ANALYSIS_ROUTE_ISSUE_TIMEFRAME_MISMATCH:
         return("TIMEFRAME_MISMATCH");

      case FTS_ANALYSIS_ROUTE_ISSUE_DEPENDENCY_MISSING:
         return("DEPENDENCY_MISSING");

      case FTS_ANALYSIS_ROUTE_ISSUE_COMPONENT_FAILED:
         return("COMPONENT_FAILED");

      case FTS_ANALYSIS_ROUTE_ISSUE_OUTPUT_INVALID:
         return("OUTPUT_INVALID");

      case FTS_ANALYSIS_ROUTE_ISSUE_OUTPUT_STALE:
         return("OUTPUT_STALE");

      case FTS_ANALYSIS_ROUTE_ISSUE_PIPELINE_INCOMPLETE:
         return("PIPELINE_INCOMPLETE");

      case FTS_ANALYSIS_ROUTE_ISSUE_RUNTIME_PUBLICATION_FAILED:
         return("RUNTIME_PUBLICATION_FAILED");

      case FTS_ANALYSIS_ROUTE_ISSUE_EXPLICIT_REJECTION:
         return("EXPLICIT_REJECTION");

      case FTS_ANALYSIS_ROUTE_ISSUE_EXPLICIT_INVALIDATION:
         return("EXPLICIT_INVALIDATION");

      case FTS_ANALYSIS_ROUTE_ISSUE_INTERNAL_FAILURE:
         return("INTERNAL_FAILURE");
     }

   return("UNKNOWN");
  }

struct SFTSMarketAnalysisRoutingPolicy
  {
   string symbol;
   ENUM_TIMEFRAMES primary_timeframe;

   bool require_strict_order;
   bool require_same_cycle;
   bool require_same_snapshot_generation;
   bool require_same_closed_bar;
   bool require_fresh_outputs;
   bool permit_valid_no_confirmation;
   bool permit_valid_no_entry;
   bool prohibit_risk_approval;
   bool prohibit_broker_operation;
   bool prohibit_trading_authority_grant;
   bool valid;

   void Reset()
     {
      symbol="";
      primary_timeframe=PERIOD_CURRENT;
      require_strict_order=true;
      require_same_cycle=true;
      require_same_snapshot_generation=true;
      require_same_closed_bar=true;
      require_fresh_outputs=true;
      permit_valid_no_confirmation=true;
      permit_valid_no_entry=true;
      prohibit_risk_approval=true;
      prohibit_broker_operation=true;
      prohibit_trading_authority_grant=true;
      valid=false;
     }

   void SetDefaults(const string configured_symbol,
                    const ENUM_TIMEFRAMES configured_timeframe)
     {
      Reset();
      symbol=configured_symbol;
      primary_timeframe=configured_timeframe;
      valid=true;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Market-analysis routing policy is not marked valid.";
         return(false);
        }

      if(StringLen(symbol)==0)
        {
         validation_error=
            "Market-analysis routing symbol is empty.";
         return(false);
        }

      if(primary_timeframe==PERIOD_CURRENT)
        {
         validation_error=
            "Market-analysis routing timeframe must be explicit.";
         return(false);
        }

      if(!require_strict_order ||
         !require_same_cycle ||
         !require_same_snapshot_generation ||
         !require_same_closed_bar ||
         !require_fresh_outputs ||
         !permit_valid_no_confirmation ||
         !permit_valid_no_entry ||
         !prohibit_risk_approval ||
         !prohibit_broker_operation ||
         !prohibit_trading_authority_grant)
        {
         validation_error=
            "Market-analysis routing policy weakens mandatory controls.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSMarketAnalysisRouteIdentity
  {
   ulong runtime_id;
   ulong cycle_id;
   ulong snapshot_generation;
   string symbol;
   ENUM_TIMEFRAMES primary_timeframe;
   datetime closed_bar_time;
   datetime begin_time;
   bool valid;

   void Reset()
     {
      runtime_id=0;
      cycle_id=0;
      snapshot_generation=0;
      symbol="";
      primary_timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      begin_time=0;
      valid=false;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || runtime_id==0 || cycle_id==0 ||
         snapshot_generation==0 || StringLen(symbol)==0 ||
         primary_timeframe==PERIOD_CURRENT ||
         closed_bar_time<=0 || begin_time<=0)
        {
         validation_error=
            "Market-analysis route identity is invalid.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSMarketAnalysisStagePublication
  {
   ulong publication_id;
   ulong cycle_id;
   ulong snapshot_generation;
   ENUM_FTS_ANALYSIS_ROUTE_COMPONENT component;
   string component_name;
   string symbol;
   ENUM_TIMEFRAMES primary_timeframe;
   datetime closed_bar_time;
   datetime start_time;
   datetime completion_time;
   ulong elapsed_microseconds;

   bool engine_called;
   bool engine_completed;
   bool dependency_complete;
   bool output_valid;
   bool output_fresh;
   bool no_action_outcome;
   bool warning;
   bool fatal;
   bool risk_approval_created;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool immutable;
   bool valid;

   ulong output_identity;

   bool structure_event_available;
   int structure_event_count;
   ulong latest_structure_event_id;
   string latest_structure_event_fingerprint;

   bool liquidity_snapshot_available;
   int liquidity_event_count;
   int active_liquidity_pool_count;
   int equal_high_count;
   int equal_low_count;
   int liquidity_invalidation_count;
   ulong latest_liquidity_event_id;
   string latest_liquidity_event_fingerprint;
   ulong source_structure_event_id;
   string source_structure_event_fingerprint;

   bool order_block_snapshot_available;
   int order_block_event_count;
   int active_order_block_count;
   int bullish_order_block_count;
   int bearish_order_block_count;
   int mitigated_order_block_count;
   int invalidated_order_block_count;
   int consumed_order_block_count;
   ulong latest_order_block_event_id;
   string latest_order_block_event_fingerprint;
   ulong order_block_source_structure_event_id;
   string order_block_source_structure_fingerprint;
   ulong order_block_source_liquidity_event_id;
   string order_block_source_liquidity_fingerprint;

   // Phase 26 Part 6G-F: context is owned by the existing
   // INDICATORS stage to preserve the established eight-stage route.
   bool context_snapshot_available;

   int bullish_fvg_count;
   int bearish_fvg_count;
   int active_fvg_count;
   int partially_filled_fvg_count;
   int filled_fvg_count;
   int invalidated_fvg_count;
   int expired_fvg_count;

   ulong latest_fvg_id;
   string latest_fvg_fingerprint;

   bool dealing_range_available;
   bool dealing_range_committed;
   bool dealing_range_invalidated;
   ulong dealing_range_id;
   double dealing_range_low;
   double dealing_range_high;
   double equilibrium_price;
   double discount_upper;
   double premium_lower;
   int market_context_location;

   bool previous_daily_levels_available;
   bool previous_weekly_levels_available;
   bool previous_monthly_levels_available;

   double previous_daily_high;
   double previous_daily_low;
   double previous_weekly_high;
   double previous_weekly_low;
   double previous_monthly_high;
   double previous_monthly_low;

   string context_fingerprint;

   string message;
   string error_message;
   SFTSOperationResult operation_result;

   void Reset()
     {
      publication_id=0;
      cycle_id=0;
      snapshot_generation=0;
      component=FTS_ANALYSIS_ROUTE_COMPONENT_NONE;
      component_name="";
      symbol="";
      primary_timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      start_time=0;
      completion_time=0;
      elapsed_microseconds=0;
      engine_called=false;
      engine_completed=false;
      dependency_complete=false;
      output_valid=false;
      output_fresh=false;
      no_action_outcome=false;
      warning=false;
      fatal=false;
      risk_approval_created=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      immutable=false;
      valid=false;
      output_identity=0;
      structure_event_available=false;
      structure_event_count=0;
      latest_structure_event_id=0;
      latest_structure_event_fingerprint="";

      liquidity_snapshot_available=false;
      liquidity_event_count=0;
      active_liquidity_pool_count=0;
      equal_high_count=0;
      equal_low_count=0;
      liquidity_invalidation_count=0;
      latest_liquidity_event_id=0;
      latest_liquidity_event_fingerprint="";
      source_structure_event_id=0;
      source_structure_event_fingerprint="";

      order_block_snapshot_available=false;
      order_block_event_count=0;
      active_order_block_count=0;
      bullish_order_block_count=0;
      bearish_order_block_count=0;
      mitigated_order_block_count=0;
      invalidated_order_block_count=0;
      consumed_order_block_count=0;
      latest_order_block_event_id=0;
      latest_order_block_event_fingerprint="";
      order_block_source_structure_event_id=0;
      order_block_source_structure_fingerprint="";
      order_block_source_liquidity_event_id=0;
      order_block_source_liquidity_fingerprint="";

      context_snapshot_available=false;

      bullish_fvg_count=0;
      bearish_fvg_count=0;
      active_fvg_count=0;
      partially_filled_fvg_count=0;
      filled_fvg_count=0;
      invalidated_fvg_count=0;
      expired_fvg_count=0;

      latest_fvg_id=0;
      latest_fvg_fingerprint="";

      dealing_range_available=false;
      dealing_range_committed=false;
      dealing_range_invalidated=false;
      dealing_range_id=0;
      dealing_range_low=0.0;
      dealing_range_high=0.0;
      equilibrium_price=0.0;
      discount_upper=0.0;
      premium_lower=0.0;
      market_context_location=0;

      previous_daily_levels_available=false;
      previous_weekly_levels_available=false;
      previous_monthly_levels_available=false;

      previous_daily_high=0.0;
      previous_daily_low=0.0;
      previous_weekly_high=0.0;
      previous_weekly_low=0.0;
      previous_monthly_high=0.0;
      previous_monthly_low=0.0;

      context_fingerprint="";

      message="";
      error_message="";
      operation_result.Reset();
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || publication_id==0 || cycle_id==0 ||
         snapshot_generation==0 ||
         component==FTS_ANALYSIS_ROUTE_COMPONENT_NONE ||
         StringLen(component_name)==0 ||
         StringLen(symbol)==0 ||
         primary_timeframe==PERIOD_CURRENT ||
         closed_bar_time<=0 || start_time<=0 ||
         completion_time<start_time)
        {
         validation_error=
            "Market-analysis stage publication identity is invalid.";
         return(false);
        }

      if(!engine_called || !engine_completed ||
         !dependency_complete || !output_valid ||
         !output_fresh || !immutable)
        {
         validation_error=
            "Market-analysis stage publication is incomplete.";
         return(false);
        }

      if(fatal)
        {
         validation_error=
            "Market-analysis stage publication is fatal.";
         return(false);
        }

      if(component==FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_STRUCTURE)
        {
         if(structure_event_count<0)
           {
            validation_error=
               "Structure-event count cannot be negative.";
            return(false);
           }

         if(structure_event_available &&
            (structure_event_count<=0 ||
             latest_structure_event_id==0 ||
             StringLen(latest_structure_event_fingerprint)==0))
           {
            validation_error=
               "Market Structure publication has invalid event provenance.";
            return(false);
           }

         if(!structure_event_available &&
            structure_event_count!=0)
           {
            validation_error=
               "Structure-event count exists without an available event.";
            return(false);
           }
        }

      if(component==FTS_ANALYSIS_ROUTE_COMPONENT_LIQUIDITY)
        {
         if(!liquidity_snapshot_available ||
            liquidity_event_count<0 ||
            active_liquidity_pool_count<0 ||
            equal_high_count<0 ||
            equal_low_count<0 ||
            liquidity_invalidation_count<0 ||
            liquidity_invalidation_count>liquidity_event_count)
           {
            validation_error=
               "Liquidity publication summary is invalid.";
            return(false);
           }

         if(liquidity_event_count>0 &&
            (latest_liquidity_event_id==0 ||
             StringLen(latest_liquidity_event_fingerprint)==0))
           {
            validation_error=
               "Liquidity events lack latest-event provenance.";
            return(false);
           }

         if(source_structure_event_id==0 ||
            StringLen(source_structure_event_fingerprint)==0)
           {
            validation_error=
               "Liquidity publication lacks committed Structure provenance.";
            return(false);
           }
        }

      if(component==FTS_ANALYSIS_ROUTE_COMPONENT_ORDER_BLOCKS)
        {
         if(!order_block_snapshot_available ||
            order_block_event_count<0 ||
            active_order_block_count<0 ||
            bullish_order_block_count<0 ||
            bearish_order_block_count<0 ||
            mitigated_order_block_count<0 ||
            invalidated_order_block_count<0 ||
            consumed_order_block_count<0)
           {
            validation_error="Order Block publication summary is invalid.";
            return(false);
           }

         if(order_block_event_count>0 &&
            (latest_order_block_event_id==0 ||
             StringLen(latest_order_block_event_fingerprint)==0))
           {
            validation_error="Order Block events lack latest-event provenance.";
            return(false);
           }

         if(order_block_source_structure_event_id==0 ||
            StringLen(order_block_source_structure_fingerprint)==0)
           {
            validation_error="Order Block publication lacks Structure provenance.";
            return(false);
           }
        }

      if(component==FTS_ANALYSIS_ROUTE_COMPONENT_INDICATORS)
        {
         if(!context_snapshot_available ||
            bullish_fvg_count<0 ||
            bearish_fvg_count<0 ||
            active_fvg_count<0 ||
            partially_filled_fvg_count<0 ||
            filled_fvg_count<0 ||
            invalidated_fvg_count<0 ||
            expired_fvg_count<0)
           {
            validation_error=
               "Part 6G Market Context summary is invalid.";
            return(false);
           }

         if(active_fvg_count>0 &&
            (latest_fvg_id==0 ||
             StringLen(latest_fvg_fingerprint)==0))
           {
            validation_error=
               "Active FVG summary lacks latest-zone provenance.";
            return(false);
           }

         if(dealing_range_available)
           {
            if(!dealing_range_committed ||
               dealing_range_id==0 ||
               !MathIsValidNumber(dealing_range_low) ||
               !MathIsValidNumber(dealing_range_high) ||
               !MathIsValidNumber(equilibrium_price) ||
               !MathIsValidNumber(discount_upper) ||
               !MathIsValidNumber(premium_lower) ||
               dealing_range_low<=0.0 ||
               dealing_range_high<=dealing_range_low ||
               equilibrium_price<dealing_range_low ||
               equilibrium_price>dealing_range_high ||
               discount_upper<dealing_range_low ||
               discount_upper>equilibrium_price ||
               premium_lower<equilibrium_price ||
               premium_lower>dealing_range_high)
              {
               validation_error=
                  "Committed premium/discount range is invalid.";
               return(false);
              }
           }

         if(previous_daily_levels_available &&
            (!MathIsValidNumber(previous_daily_high) ||
             !MathIsValidNumber(previous_daily_low) ||
             previous_daily_high<previous_daily_low))
           {
            validation_error=
               "Previous daily high/low pair is invalid.";
            return(false);
           }

         if(previous_weekly_levels_available &&
            (!MathIsValidNumber(previous_weekly_high) ||
             !MathIsValidNumber(previous_weekly_low) ||
             previous_weekly_high<previous_weekly_low))
           {
            validation_error=
               "Previous weekly high/low pair is invalid.";
            return(false);
           }

         if(previous_monthly_levels_available &&
            (!MathIsValidNumber(previous_monthly_high) ||
             !MathIsValidNumber(previous_monthly_low) ||
             previous_monthly_high<previous_monthly_low))
           {
            validation_error=
               "Previous monthly high/low pair is invalid.";
            return(false);
           }

         if(StringLen(context_fingerprint)==0)
           {
            validation_error=
               "Part 6G Market Context fingerprint is missing.";
            return(false);
           }
        }

      if(risk_approval_created ||
         broker_operation_performed ||
         trading_authority_enabled)
        {
         validation_error=
            "Market-analysis stage exceeded analysis-only authority.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSMarketAnalysisCommitPackage
  {
   int schema_version;
   ulong package_id;
   SFTSMarketAnalysisRouteIdentity identity;
   SFTSMarketAnalysisStagePublication stages[
      FTS_ANALYSIS_ROUTE_COMPONENT_COUNT];

   int completed_component_count;
   int warning_count;

   bool market_data_complete;
   bool timeframe_complete;
   bool indicators_complete;
   bool market_structure_complete;
   bool liquidity_complete;
   bool order_blocks_complete;
   bool confirmation_complete;
   bool entry_complete;

   int structure_event_count;
   ulong latest_structure_event_id;
   string latest_structure_event_fingerprint;

   int liquidity_event_count;
   int active_liquidity_pool_count;
   int equal_high_count;
   int equal_low_count;
   int liquidity_invalidation_count;
   ulong latest_liquidity_event_id;
   string latest_liquidity_event_fingerprint;

   int order_block_event_count;
   int active_order_block_count;
   int bullish_order_block_count;
   int bearish_order_block_count;
   int mitigated_order_block_count;
   int invalidated_order_block_count;
   int consumed_order_block_count;
   ulong latest_order_block_event_id;
   string latest_order_block_event_fingerprint;

   int bullish_fvg_count;
   int bearish_fvg_count;
   int active_fvg_count;
   int partially_filled_fvg_count;
   int filled_fvg_count;
   int invalidated_fvg_count;
   int expired_fvg_count;
   ulong latest_fvg_id;
   string latest_fvg_fingerprint;

   bool dealing_range_available;
   bool dealing_range_committed;
   bool dealing_range_invalidated;
   ulong dealing_range_id;
   double dealing_range_low;
   double dealing_range_high;
   double equilibrium_price;
   double discount_upper;
   double premium_lower;
   int market_context_location;

   bool previous_daily_levels_available;
   bool previous_weekly_levels_available;
   bool previous_monthly_levels_available;
   double previous_daily_high;
   double previous_daily_low;
   double previous_weekly_high;
   double previous_weekly_low;
   double previous_monthly_high;
   double previous_monthly_low;

   string context_fingerprint;

   bool confirmation_available;
   bool entry_candidate_available;
   bool valid_no_confirmation;
   bool valid_no_entry;

   bool risk_approval_created;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool immutable;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_ANALYSIS_ROUTE_SCHEMA_VERSION;
      package_id=0;
      identity.Reset();

      for(int index=0;
          index<FTS_ANALYSIS_ROUTE_COMPONENT_COUNT;
          index++)
         stages[index].Reset();

      completed_component_count=0;
      warning_count=0;
      market_data_complete=false;
      timeframe_complete=false;
      indicators_complete=false;
      market_structure_complete=false;
      liquidity_complete=false;
      order_blocks_complete=false;
      confirmation_complete=false;
      entry_complete=false;
      structure_event_count=0;
      latest_structure_event_id=0;
      latest_structure_event_fingerprint="";

      liquidity_event_count=0;
      active_liquidity_pool_count=0;
      equal_high_count=0;
      equal_low_count=0;
      liquidity_invalidation_count=0;
      latest_liquidity_event_id=0;
      latest_liquidity_event_fingerprint="";

      order_block_event_count=0;
      active_order_block_count=0;
      bullish_order_block_count=0;
      bearish_order_block_count=0;
      mitigated_order_block_count=0;
      invalidated_order_block_count=0;
      consumed_order_block_count=0;
      latest_order_block_event_id=0;
      latest_order_block_event_fingerprint="";

      bullish_fvg_count=0;
      bearish_fvg_count=0;
      active_fvg_count=0;
      partially_filled_fvg_count=0;
      filled_fvg_count=0;
      invalidated_fvg_count=0;
      expired_fvg_count=0;
      latest_fvg_id=0;
      latest_fvg_fingerprint="";

      dealing_range_available=false;
      dealing_range_committed=false;
      dealing_range_invalidated=false;
      dealing_range_id=0;
      dealing_range_low=0.0;
      dealing_range_high=0.0;
      equilibrium_price=0.0;
      discount_upper=0.0;
      premium_lower=0.0;
      market_context_location=0;

      previous_daily_levels_available=false;
      previous_weekly_levels_available=false;
      previous_monthly_levels_available=false;
      previous_daily_high=0.0;
      previous_daily_low=0.0;
      previous_weekly_high=0.0;
      previous_weekly_low=0.0;
      previous_monthly_high=0.0;
      previous_monthly_low=0.0;

      context_fingerprint="";

      confirmation_available=false;
      entry_candidate_available=false;
      valid_no_confirmation=false;
      valid_no_entry=false;
      risk_approval_created=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      immutable=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         schema_version!=FTS_ANALYSIS_ROUTE_SCHEMA_VERSION ||
         package_id==0)
        {
         validation_error=
            "Market-analysis commit package identity is invalid.";
         return(false);
        }

      string identity_error="";
      if(!identity.Validate(identity_error))
        {
         validation_error=identity_error;
         return(false);
        }

      if(completed_component_count!=
         FTS_ANALYSIS_ROUTE_COMPONENT_COUNT)
        {
         validation_error=
            "Market-analysis commit package is incomplete.";
         return(false);
        }

      if(!market_data_complete ||
         !timeframe_complete ||
         !indicators_complete ||
         !market_structure_complete ||
         !liquidity_complete ||
         !order_blocks_complete ||
         !confirmation_complete ||
         !entry_complete)
        {
         validation_error=
            "Market-analysis commit flags are incomplete.";
         return(false);
        }

      if(structure_event_count<0 ||
         (structure_event_count>0 &&
          (latest_structure_event_id==0 ||
           StringLen(latest_structure_event_fingerprint)==0)))
        {
         validation_error=
            "Market-analysis structure-event summary is invalid.";
         return(false);
        }

      if(liquidity_event_count<0 ||
         active_liquidity_pool_count<0 ||
         equal_high_count<0 ||
         equal_low_count<0 ||
         liquidity_invalidation_count<0 ||
         liquidity_invalidation_count>liquidity_event_count ||
         (liquidity_event_count>0 &&
          (latest_liquidity_event_id==0 ||
           StringLen(latest_liquidity_event_fingerprint)==0)))
        {
         validation_error=
            "Market-analysis Liquidity summary is invalid.";
         return(false);
        }

      if(order_block_event_count<0 ||
         active_order_block_count<0 ||
         bullish_order_block_count<0 ||
         bearish_order_block_count<0 ||
         mitigated_order_block_count<0 ||
         invalidated_order_block_count<0 ||
         consumed_order_block_count<0 ||
         (order_block_event_count>0 &&
          (latest_order_block_event_id==0 ||
           StringLen(latest_order_block_event_fingerprint)==0)))
        {
         validation_error="Market-analysis Order Block summary is invalid.";
         return(false);
        }

      if(!confirmation_available &&
         !valid_no_confirmation)
        {
         validation_error=
            "Confirmation stage has no valid outcome.";
         return(false);
        }

      if(!entry_candidate_available &&
         !valid_no_entry)
        {
         validation_error=
            "Entry stage has no valid outcome.";
         return(false);
        }

      if(risk_approval_created ||
         broker_operation_performed ||
         trading_authority_enabled ||
         !immutable)
        {
         validation_error=
            "Market-analysis commit package violated authority.";
         return(false);
        }

      for(int index=0;
          index<FTS_ANALYSIS_ROUTE_COMPONENT_COUNT;
          index++)
        {
         string stage_error="";

         if(!stages[index].Validate(stage_error))
           {
            validation_error=StringFormat(
               "Stage %d invalid: %s",
               index,
               stage_error);

            return(false);
           }
        }

      return(true);
     }
  };

struct SFTSMarketAnalysisRoutingResult
  {
   int schema_version;
   ulong operation_id;
   ulong runtime_id;
   ulong cycle_id;
   ENUM_FTS_ANALYSIS_ROUTE_STATE state;
   ENUM_FTS_ANALYSIS_ROUTE_ISSUE issue;
   ENUM_FTS_ANALYSIS_ROUTE_COMPONENT component;
   datetime operation_time;

   bool accepted;
   bool component_published;
   bool pipeline_complete;
   bool runtime_publication_complete;
   bool duplicate_suppressed;
   bool risk_approval_created;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool valid;

   string message;
   string error_message;

   SFTSMarketAnalysisRouteIdentity identity;
   SFTSMarketAnalysisCommitPackage package;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_ANALYSIS_ROUTE_SCHEMA_VERSION;
      operation_id=0;
      runtime_id=0;
      cycle_id=0;
      state=FTS_ANALYSIS_ROUTE_STATE_CREATED;
      issue=FTS_ANALYSIS_ROUTE_ISSUE_NONE;
      component=FTS_ANALYSIS_ROUTE_COMPONENT_NONE;
      operation_time=0;
      accepted=false;
      component_published=false;
      pipeline_complete=false;
      runtime_publication_complete=false;
      duplicate_suppressed=false;
      risk_approval_created=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      valid=false;
      message="";
      error_message="";
      identity.Reset();
      package.Reset();
      operation_result.Reset();
     }

   bool IsComplete() const
     {
      return(valid && accepted && pipeline_complete &&
             runtime_publication_complete &&
             !duplicate_suppressed &&
             !risk_approval_created &&
             !broker_operation_performed &&
             !trading_authority_enabled &&
             state==FTS_ANALYSIS_ROUTE_STATE_PUBLISHED &&
             issue==FTS_ANALYSIS_ROUTE_ISSUE_NONE);
     }
  };

class CFTSMarketAnalysisRoutingCoordinator
  {
private:
   SFTSMarketAnalysisRoutingPolicy m_policy;
   CFTSClosedBarRuntimeCoordinator *m_closed_bar_runtime;

   ENUM_FTS_ANALYSIS_ROUTE_STATE m_state;
   ulong m_runtime_id;
   ulong m_next_operation_id;
   ulong m_next_publication_id;
   ulong m_next_package_id;

   SFTSMarketAnalysisRouteIdentity m_identity;
   SFTSMarketAnalysisStagePublication m_stages[
      FTS_ANALYSIS_ROUTE_COMPONENT_COUNT];

   bool m_component_complete[
      FTS_ANALYSIS_ROUTE_COMPONENT_COUNT];

   int m_last_component_index;
   int m_completed_component_count;
   int m_warning_count;

   bool m_confirmation_available;
   bool m_entry_candidate_available;
   bool m_valid_no_confirmation;
   bool m_valid_no_entry;

   int m_structure_event_count;
   ulong m_latest_structure_event_id;
   string m_latest_structure_event_fingerprint;

   int m_liquidity_event_count;
   int m_active_liquidity_pool_count;
   int m_equal_high_count;
   int m_equal_low_count;
   int m_liquidity_invalidation_count;
   ulong m_latest_liquidity_event_id;
   string m_latest_liquidity_event_fingerprint;

   int m_order_block_event_count;
   int m_active_order_block_count;
   int m_bullish_order_block_count;
   int m_bearish_order_block_count;
   int m_mitigated_order_block_count;
   int m_invalidated_order_block_count;
   int m_consumed_order_block_count;
   ulong m_latest_order_block_event_id;
   string m_latest_order_block_event_fingerprint;

   int m_bullish_fvg_count;
   int m_bearish_fvg_count;
   int m_active_fvg_count;
   int m_partially_filled_fvg_count;
   int m_filled_fvg_count;
   int m_invalidated_fvg_count;
   int m_expired_fvg_count;
   ulong m_latest_fvg_id;
   string m_latest_fvg_fingerprint;

   bool m_dealing_range_available;
   bool m_dealing_range_committed;
   bool m_dealing_range_invalidated;
   ulong m_dealing_range_id;
   double m_dealing_range_low;
   double m_dealing_range_high;
   double m_equilibrium_price;
   double m_discount_upper;
   double m_premium_lower;
   int m_market_context_location;

   bool m_previous_daily_levels_available;
   bool m_previous_weekly_levels_available;
   bool m_previous_monthly_levels_available;
   double m_previous_daily_high;
   double m_previous_daily_low;
   double m_previous_weekly_high;
   double m_previous_weekly_low;
   double m_previous_monthly_high;
   double m_previous_monthly_low;

   string m_context_fingerprint;

   ulong m_last_completed_cycle_id;

   bool m_configured;
   bool m_initialized;
   bool m_active;
   bool m_invalidated;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0)
         m_next_operation_id=1;

      const ulong value=m_next_operation_id;
      m_next_operation_id++;

      if(m_next_operation_id==0)
         m_next_operation_id=1;

      return(value);
     }

   ulong NextPublicationId()
     {
      if(m_next_publication_id==0)
         m_next_publication_id=1;

      const ulong value=m_next_publication_id;
      m_next_publication_id++;

      if(m_next_publication_id==0)
         m_next_publication_id=1;

      return(value);
     }

   ulong NextPackageId()
     {
      if(m_next_package_id==0)
         m_next_package_id=1;

      const ulong value=m_next_package_id;
      m_next_package_id++;

      if(m_next_package_id==0)
         m_next_package_id=1;

      return(value);
     }

   int ComponentIndex(
      const ENUM_FTS_ANALYSIS_ROUTE_COMPONENT component) const
     {
      const int value=(int)component-1;

      if(value<0 ||
         value>=FTS_ANALYSIS_ROUTE_COMPONENT_COUNT)
         return(-1);

      return(value);
     }

   ENUM_FTS_ANALYSIS_ROUTE_COMPONENT PreviousComponent(
      const ENUM_FTS_ANALYSIS_ROUTE_COMPONENT component) const
     {
      switch(component)
        {
         case FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_DATA:
            return(FTS_ANALYSIS_ROUTE_COMPONENT_NONE);

         case FTS_ANALYSIS_ROUTE_COMPONENT_TIMEFRAME:
            return(FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_DATA);

         case FTS_ANALYSIS_ROUTE_COMPONENT_INDICATORS:
            return(FTS_ANALYSIS_ROUTE_COMPONENT_TIMEFRAME);

         case FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_STRUCTURE:
            return(FTS_ANALYSIS_ROUTE_COMPONENT_INDICATORS);

         case FTS_ANALYSIS_ROUTE_COMPONENT_LIQUIDITY:
            return(FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_STRUCTURE);

         case FTS_ANALYSIS_ROUTE_COMPONENT_ORDER_BLOCKS:
            return(FTS_ANALYSIS_ROUTE_COMPONENT_LIQUIDITY);

         case FTS_ANALYSIS_ROUTE_COMPONENT_CONFIRMATION:
            return(FTS_ANALYSIS_ROUTE_COMPONENT_ORDER_BLOCKS);

         case FTS_ANALYSIS_ROUTE_COMPONENT_ENTRY:
            return(FTS_ANALYSIS_ROUTE_COMPONENT_CONFIRMATION);

         default:
            return(FTS_ANALYSIS_ROUTE_COMPONENT_NONE);
        }
     }

   ENUM_FTS_CLOSED_BAR_STAGE ClosedBarStage(
      const ENUM_FTS_ANALYSIS_ROUTE_COMPONENT component) const
     {
      switch(component)
        {
         case FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_DATA:
            return(FTS_CLOSED_BAR_STAGE_MARKET_DATA);

         case FTS_ANALYSIS_ROUTE_COMPONENT_TIMEFRAME:
            return(FTS_CLOSED_BAR_STAGE_TIMEFRAME_SYNC);

         case FTS_ANALYSIS_ROUTE_COMPONENT_INDICATORS:
            return(FTS_CLOSED_BAR_STAGE_INDICATORS);

         case FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_STRUCTURE:
            return(FTS_CLOSED_BAR_STAGE_MARKET_STRUCTURE);

         case FTS_ANALYSIS_ROUTE_COMPONENT_LIQUIDITY:
            return(FTS_CLOSED_BAR_STAGE_LIQUIDITY);

         case FTS_ANALYSIS_ROUTE_COMPONENT_ORDER_BLOCKS:
            return(FTS_CLOSED_BAR_STAGE_ORDER_BLOCKS);

         case FTS_ANALYSIS_ROUTE_COMPONENT_CONFIRMATION:
            return(FTS_CLOSED_BAR_STAGE_CONFIRMATION);

         case FTS_ANALYSIS_ROUTE_COMPONENT_ENTRY:
            return(FTS_CLOSED_BAR_STAGE_ENTRY);

         default:
            return(FTS_CLOSED_BAR_STAGE_NONE);
        }
     }

   void ClearCycle()
     {
      m_identity.Reset();

      for(int index=0;
          index<FTS_ANALYSIS_ROUTE_COMPONENT_COUNT;
          index++)
        {
         m_stages[index].Reset();
         m_component_complete[index]=false;
        }

      m_last_component_index=-1;
      m_completed_component_count=0;
      m_warning_count=0;
      m_confirmation_available=false;
      m_entry_candidate_available=false;
      m_valid_no_confirmation=false;
      m_valid_no_entry=false;
      m_structure_event_count=0;
      m_latest_structure_event_id=0;
      m_latest_structure_event_fingerprint="";

      m_liquidity_event_count=0;
      m_active_liquidity_pool_count=0;
      m_equal_high_count=0;
      m_equal_low_count=0;
      m_liquidity_invalidation_count=0;
      m_latest_liquidity_event_id=0;
      m_latest_liquidity_event_fingerprint="";

      m_order_block_event_count=0;
      m_active_order_block_count=0;
      m_bullish_order_block_count=0;
      m_bearish_order_block_count=0;
      m_mitigated_order_block_count=0;
      m_invalidated_order_block_count=0;
      m_consumed_order_block_count=0;
      m_latest_order_block_event_id=0;
      m_latest_order_block_event_fingerprint="";

      m_bullish_fvg_count=0;
      m_bearish_fvg_count=0;
      m_active_fvg_count=0;
      m_partially_filled_fvg_count=0;
      m_filled_fvg_count=0;
      m_invalidated_fvg_count=0;
      m_expired_fvg_count=0;
      m_latest_fvg_id=0;
      m_latest_fvg_fingerprint="";

      m_dealing_range_available=false;
      m_dealing_range_committed=false;
      m_dealing_range_invalidated=false;
      m_dealing_range_id=0;
      m_dealing_range_low=0.0;
      m_dealing_range_high=0.0;
      m_equilibrium_price=0.0;
      m_discount_upper=0.0;
      m_premium_lower=0.0;
      m_market_context_location=0;

      m_previous_daily_levels_available=false;
      m_previous_weekly_levels_available=false;
      m_previous_monthly_levels_available=false;
      m_previous_daily_high=0.0;
      m_previous_daily_low=0.0;
      m_previous_weekly_high=0.0;
      m_previous_weekly_low=0.0;
      m_previous_monthly_high=0.0;
      m_previous_monthly_low=0.0;

      m_context_fingerprint="";

      m_active=false;
     }

   bool BuildOperation(
      const ulong operation_id,
      const bool success,
      const ENUM_FTS_ANALYSIS_ROUTE_ISSUE issue,
      const datetime operation_time,
      const string message,
      SFTSOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();
      error_message="";
      string local_error="";

      if(success)
        {
         const bool built=FTSBuildCoreCommittedResult(
            operation_id,
            m_runtime_id,
            m_identity.cycle_id,
            m_identity.snapshot_generation,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,
            0,
            message,
            operation_result,
            local_error);

         if(!built)
            error_message=local_error;

         return(built);
        }

      const bool built=FTSBuildSafetyRejectionResult(
         operation_id,
         m_runtime_id,
         m_identity.cycle_id,
         m_identity.snapshot_generation,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         operation_time,
         0,
         (int)issue,
         "market_analysis_routing",
         message,
         operation_result,
         local_error);

      if(!built)
         error_message=local_error;

      return(built);
     }

   bool Reject(
      const datetime operation_time,
      const ENUM_FTS_ANALYSIS_ROUTE_ISSUE issue,
      const ENUM_FTS_ANALYSIS_ROUTE_COMPONENT component,
      const string message,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_ANALYSIS_ROUTE_STATE_REJECTED;

      result.operation_id=NextOperationId();
      result.runtime_id=
         (m_runtime_id==0 ? 1 : m_runtime_id);

      result.cycle_id=m_identity.cycle_id;
      result.state=FTS_ANALYSIS_ROUTE_STATE_REJECTED;
      result.issue=issue;
      result.component=component;
      result.operation_time=
         (operation_time>0 ? operation_time : TimeLocal());

      result.accepted=false;
      result.message=message;
      result.error_message=
         FTSAnalysisRouteIssueToString(issue);

      result.identity=m_identity;
      result.risk_approval_created=false;
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(
            result.operation_id,
            false,
            issue,
            result.operation_time,
            message,
            result.operation_result,
            error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool ValidatePublicationAgainstCycle(
      const SFTSMarketAnalysisStagePublication &publication,
      string &validation_error) const
     {
      validation_error="";

      string publication_error="";

      if(!publication.Validate(publication_error))
        {
         validation_error=publication_error;
         return(false);
        }

      if(publication.cycle_id!=m_identity.cycle_id)
        {
         validation_error=
            "Stage publication references another cycle.";
         return(false);
        }

      if(publication.snapshot_generation!=
         m_identity.snapshot_generation)
        {
         validation_error=
            "Stage publication references another snapshot generation.";
         return(false);
        }

      if(publication.symbol!=m_identity.symbol)
        {
         validation_error=
            "Stage publication references another symbol.";
         return(false);
        }

      if(publication.primary_timeframe!=
         m_identity.primary_timeframe)
        {
         validation_error=
            "Stage publication references another timeframe.";
         return(false);
        }

      if(publication.closed_bar_time!=
         m_identity.closed_bar_time)
        {
         validation_error=
            "Stage publication references another closed bar.";
         return(false);
        }

      return(true);
     }

   bool PublishComponent(
      SFTSMarketAnalysisStagePublication &publication,
      const bool semantic_output_available,
      const bool semantic_no_action,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_initialized || m_invalidated)
         return(Reject(
            publication.completion_time,
            FTS_ANALYSIS_ROUTE_ISSUE_NOT_INITIALIZED,
            publication.component,
            "Market-analysis router is not initialized.",
            result,
            error_message));

      if(!m_active ||
         (m_state!=FTS_ANALYSIS_ROUTE_STATE_ACTIVE &&
          m_state!=FTS_ANALYSIS_ROUTE_STATE_PROCESSING))
         return(Reject(
            publication.completion_time,
            FTS_ANALYSIS_ROUTE_ISSUE_INVALID_STATE,
            publication.component,
            "No active market-analysis cycle exists.",
            result,
            error_message));

      const int component_index=
         ComponentIndex(publication.component);

      if(component_index<0)
         return(Reject(
            publication.completion_time,
            FTS_ANALYSIS_ROUTE_ISSUE_ORDER_VIOLATION,
            publication.component,
            "Market-analysis component is invalid.",
            result,
            error_message));

      if(m_component_complete[component_index])
        {
         result.operation_id=NextOperationId();
         result.runtime_id=m_runtime_id;
         result.cycle_id=m_identity.cycle_id;
         result.state=m_state;
         result.issue=
            FTS_ANALYSIS_ROUTE_ISSUE_DUPLICATE_COMPONENT;
         result.component=publication.component;
         result.operation_time=publication.completion_time;
         result.accepted=true;
         result.component_published=false;
         result.duplicate_suppressed=true;
         result.identity=m_identity;
         result.message=StringFormat(
            "Duplicate %s publication suppressed.",
            FTSAnalysisRouteComponentToString(
               publication.component));

         if(!BuildOperation(
               result.operation_id,
               true,
               result.issue,
               result.operation_time,
               result.message,
               result.operation_result,
               error_message))
            return(false);

         result.valid=true;
         return(true);
        }

      if(m_policy.require_strict_order)
        {
         const ENUM_FTS_ANALYSIS_ROUTE_COMPONENT previous=
            PreviousComponent(publication.component);

         if(previous!=FTS_ANALYSIS_ROUTE_COMPONENT_NONE)
           {
            const int previous_index=
               ComponentIndex(previous);

            if(previous_index<0 ||
               !m_component_complete[previous_index])
               return(Reject(
                  publication.completion_time,
                  FTS_ANALYSIS_ROUTE_ISSUE_DEPENDENCY_MISSING,
                  publication.component,
                  StringFormat(
                     "Required upstream component %s is incomplete.",
                     FTSAnalysisRouteComponentToString(previous)),
                  result,
                  error_message));
           }

         if(component_index!=m_last_component_index+1)
            return(Reject(
               publication.completion_time,
               FTS_ANALYSIS_ROUTE_ISSUE_ORDER_VIOLATION,
               publication.component,
               "Market-analysis component order is invalid.",
               result,
               error_message));
        }

      string validation_error="";

      if(!ValidatePublicationAgainstCycle(
            publication,
            validation_error))
        {
         ENUM_FTS_ANALYSIS_ROUTE_ISSUE issue=
            FTS_ANALYSIS_ROUTE_ISSUE_OUTPUT_INVALID;

         if(publication.cycle_id!=m_identity.cycle_id)
            issue=FTS_ANALYSIS_ROUTE_ISSUE_CYCLE_MISMATCH;
         else if(publication.snapshot_generation!=
                 m_identity.snapshot_generation)
            issue=FTS_ANALYSIS_ROUTE_ISSUE_SNAPSHOT_MISMATCH;
         else if(publication.closed_bar_time!=
                 m_identity.closed_bar_time)
            issue=FTS_ANALYSIS_ROUTE_ISSUE_BAR_MISMATCH;
         else if(publication.symbol!=m_identity.symbol)
            issue=FTS_ANALYSIS_ROUTE_ISSUE_SYMBOL_MISMATCH;
         else if(publication.primary_timeframe!=
                 m_identity.primary_timeframe)
            issue=FTS_ANALYSIS_ROUTE_ISSUE_TIMEFRAME_MISMATCH;
         else if(!publication.output_fresh)
            issue=FTS_ANALYSIS_ROUTE_ISSUE_OUTPUT_STALE;
         else if(publication.fatal)
            issue=FTS_ANALYSIS_ROUTE_ISSUE_COMPONENT_FAILED;

         return(Reject(
            publication.completion_time,
            issue,
            publication.component,
            validation_error,
            result,
            error_message));
        }

      if(publication.risk_approval_created ||
         publication.broker_operation_performed ||
         publication.trading_authority_enabled)
         return(Reject(
            publication.completion_time,
            FTS_ANALYSIS_ROUTE_ISSUE_COMPONENT_FAILED,
            publication.component,
            "Analysis component exceeded its authority.",
            result,
            error_message));

      if(publication.component==
         FTS_ANALYSIS_ROUTE_COMPONENT_INDICATORS)
        {
         m_bullish_fvg_count=
            publication.bullish_fvg_count;
         m_bearish_fvg_count=
            publication.bearish_fvg_count;
         m_active_fvg_count=
            publication.active_fvg_count;
         m_partially_filled_fvg_count=
            publication.partially_filled_fvg_count;
         m_filled_fvg_count=
            publication.filled_fvg_count;
         m_invalidated_fvg_count=
            publication.invalidated_fvg_count;
         m_expired_fvg_count=
            publication.expired_fvg_count;
         m_latest_fvg_id=
            publication.latest_fvg_id;
         m_latest_fvg_fingerprint=
            publication.latest_fvg_fingerprint;

         m_dealing_range_available=
            publication.dealing_range_available;
         m_dealing_range_committed=
            publication.dealing_range_committed;
         m_dealing_range_invalidated=
            publication.dealing_range_invalidated;
         m_dealing_range_id=
            publication.dealing_range_id;
         m_dealing_range_low=
            publication.dealing_range_low;
         m_dealing_range_high=
            publication.dealing_range_high;
         m_equilibrium_price=
            publication.equilibrium_price;
         m_discount_upper=
            publication.discount_upper;
         m_premium_lower=
            publication.premium_lower;
         m_market_context_location=
            publication.market_context_location;

         m_previous_daily_levels_available=
            publication.previous_daily_levels_available;
         m_previous_weekly_levels_available=
            publication.previous_weekly_levels_available;
         m_previous_monthly_levels_available=
            publication.previous_monthly_levels_available;
         m_previous_daily_high=
            publication.previous_daily_high;
         m_previous_daily_low=
            publication.previous_daily_low;
         m_previous_weekly_high=
            publication.previous_weekly_high;
         m_previous_weekly_low=
            publication.previous_weekly_low;
         m_previous_monthly_high=
            publication.previous_monthly_high;
         m_previous_monthly_low=
            publication.previous_monthly_low;

         m_context_fingerprint=
            publication.context_fingerprint;
        }

      if(publication.component==
         FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_STRUCTURE)
        {
         m_structure_event_count=
            publication.structure_event_count;
         m_latest_structure_event_id=
            publication.latest_structure_event_id;
         m_latest_structure_event_fingerprint=
            publication.latest_structure_event_fingerprint;
        }

      if(publication.component==
         FTS_ANALYSIS_ROUTE_COMPONENT_LIQUIDITY)
        {
         if(publication.source_structure_event_id!=
               m_latest_structure_event_id ||
            publication.source_structure_event_fingerprint!=
               m_latest_structure_event_fingerprint)
            return(Reject(
               publication.completion_time,
               FTS_ANALYSIS_ROUTE_ISSUE_DEPENDENCY_MISSING,
               publication.component,
               "Liquidity publication does not reference the current committed Structure output.",
               result,
               error_message));

         m_liquidity_event_count=
            publication.liquidity_event_count;
         m_active_liquidity_pool_count=
            publication.active_liquidity_pool_count;
         m_equal_high_count=
            publication.equal_high_count;
         m_equal_low_count=
            publication.equal_low_count;
         m_liquidity_invalidation_count=
            publication.liquidity_invalidation_count;
         m_latest_liquidity_event_id=
            publication.latest_liquidity_event_id;
         m_latest_liquidity_event_fingerprint=
            publication.latest_liquidity_event_fingerprint;
        }

      if(publication.component==
         FTS_ANALYSIS_ROUTE_COMPONENT_ORDER_BLOCKS)
        {
         if(publication.order_block_source_structure_event_id!=
               m_latest_structure_event_id ||
            publication.order_block_source_structure_fingerprint!=
               m_latest_structure_event_fingerprint)
            return(Reject(
               publication.completion_time,
               FTS_ANALYSIS_ROUTE_ISSUE_DEPENDENCY_MISSING,
               publication.component,
               "Order Block publication does not reference current Structure provenance.",
               result,
               error_message));

         if(publication.order_block_source_liquidity_event_id!=
               m_latest_liquidity_event_id ||
            publication.order_block_source_liquidity_fingerprint!=
               m_latest_liquidity_event_fingerprint)
            return(Reject(
               publication.completion_time,
               FTS_ANALYSIS_ROUTE_ISSUE_DEPENDENCY_MISSING,
               publication.component,
               "Order Block publication does not reference current Liquidity provenance.",
               result,
               error_message));

         m_order_block_event_count=publication.order_block_event_count;
         m_active_order_block_count=publication.active_order_block_count;
         m_bullish_order_block_count=publication.bullish_order_block_count;
         m_bearish_order_block_count=publication.bearish_order_block_count;
         m_mitigated_order_block_count=publication.mitigated_order_block_count;
         m_invalidated_order_block_count=publication.invalidated_order_block_count;
         m_consumed_order_block_count=publication.consumed_order_block_count;
         m_latest_order_block_event_id=publication.latest_order_block_event_id;
         m_latest_order_block_event_fingerprint=
            publication.latest_order_block_event_fingerprint;
        }

      if(publication.component==
         FTS_ANALYSIS_ROUTE_COMPONENT_CONFIRMATION)
        {
         if(!semantic_output_available &&
            !semantic_no_action)
            return(Reject(
               publication.completion_time,
               FTS_ANALYSIS_ROUTE_ISSUE_OUTPUT_INVALID,
               publication.component,
               "Confirmation has neither a valid confirmation nor a valid no-confirmation outcome.",
               result,
               error_message));

         m_confirmation_available=
            semantic_output_available;

         m_valid_no_confirmation=
            semantic_no_action;
        }

      if(publication.component==
         FTS_ANALYSIS_ROUTE_COMPONENT_ENTRY)
        {
         if(!semantic_output_available &&
            !semantic_no_action)
            return(Reject(
               publication.completion_time,
               FTS_ANALYSIS_ROUTE_ISSUE_OUTPUT_INVALID,
               publication.component,
               "Entry has neither a candidate nor a valid no-entry outcome.",
               result,
               error_message));

         m_entry_candidate_available=
            semantic_output_available;

         m_valid_no_entry=
            semantic_no_action;
        }

      m_stages[component_index]=publication;
      m_component_complete[component_index]=true;
      m_last_component_index=component_index;
      m_completed_component_count++;

      if(publication.warning)
         m_warning_count++;

      m_state=FTS_ANALYSIS_ROUTE_STATE_PROCESSING;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.cycle_id=m_identity.cycle_id;
      result.state=m_state;
      result.issue=FTS_ANALYSIS_ROUTE_ISSUE_NONE;
      result.component=publication.component;
      result.operation_time=publication.completion_time;
      result.accepted=true;
      result.component_published=true;
      result.identity=m_identity;
      result.message=StringFormat(
         "%s publication accepted for cycle %I64u.",
         FTSAnalysisRouteComponentToString(
            publication.component),
         m_identity.cycle_id);

      if(!BuildOperation(
            result.operation_id,
            true,
            result.issue,
            result.operation_time,
            result.message,
            result.operation_result,
            error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool BuildClosedBarStageResult(
      const SFTSMarketAnalysisStagePublication &publication,
      SFTSClosedBarEngineStageResult &stage_result,
      string &error_message) const
     {
      stage_result.Reset();
      error_message="";

      const ENUM_FTS_CLOSED_BAR_STAGE stage=
         ClosedBarStage(publication.component);

      if(stage==FTS_CLOSED_BAR_STAGE_NONE)
        {
         error_message=
            "Cannot map analysis component to closed-bar stage.";
         return(false);
        }

      stage_result.cycle_id=publication.cycle_id;
      stage_result.snapshot_generation=
         publication.snapshot_generation;

      stage_result.stage=stage;
      stage_result.closed_bar_time=
         publication.closed_bar_time;

      stage_result.start_time=publication.start_time;
      stage_result.completion_time=
         publication.completion_time;

      stage_result.elapsed_microseconds=
         publication.elapsed_microseconds;

      stage_result.required=true;
      stage_result.started=publication.engine_called;
      stage_result.completed=publication.engine_completed;
      stage_result.dependency_complete=
         publication.dependency_complete;

      stage_result.output_valid=
         publication.output_valid;

      stage_result.output_fresh=
         publication.output_fresh;

      stage_result.warning=publication.warning;
      stage_result.fatal=publication.fatal;

      stage_result.broker_operation_performed=
         publication.broker_operation_performed;

      stage_result.trading_authority_enabled=
         publication.trading_authority_enabled;

      stage_result.component_name=
         publication.component_name;

      stage_result.message=publication.message;
      stage_result.error_message=
         publication.error_message;

      stage_result.operation_result=
         publication.operation_result;

      stage_result.valid=true;

      string validation_error="";

      if(!stage_result.Validate(validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      return(true);
     }

public:
   CFTSMarketAnalysisRoutingCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_closed_bar_runtime=NULL;
      m_state=FTS_ANALYSIS_ROUTE_STATE_CREATED;
      m_runtime_id=0;
      m_next_operation_id=1;
      m_next_publication_id=1;
      m_next_package_id=1;
      m_last_completed_cycle_id=0;
      m_configured=false;
      m_initialized=false;
      m_active=false;
      m_invalidated=false;
      ClearCycle();
     }

   bool Configure(
      CFTSClosedBarRuntimeCoordinator *closed_bar_runtime,
      const SFTSMarketAnalysisRoutingPolicy &policy,
      string &error_message)
     {
      error_message="";
      string validation_error="";

      if(!policy.Validate(validation_error))
        {
         m_state=FTS_ANALYSIS_ROUTE_STATE_FAILED;
         error_message=validation_error;
         return(false);
        }

      if(closed_bar_runtime==NULL)
        {
         m_state=FTS_ANALYSIS_ROUTE_STATE_FAILED;
         error_message=
            "Closed-bar runtime dependency is null.";
         return(false);
        }

      m_policy=policy;
      m_closed_bar_runtime=closed_bar_runtime;
      m_configured=true;
      m_initialized=false;
      m_invalidated=false;
      m_state=FTS_ANALYSIS_ROUTE_STATE_CONFIGURED;
      return(true);
     }

   bool Initialize(
      const ulong runtime_id,
      const datetime initialization_time,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(
            initialization_time,
            FTS_ANALYSIS_ROUTE_ISSUE_NOT_CONFIGURED,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            "Market-analysis router is not configured.",
            result,
            error_message));

      if(runtime_id==0 || initialization_time<=0 ||
         m_closed_bar_runtime==NULL ||
         !m_closed_bar_runtime.IsInitialized())
         return(Reject(
            initialization_time,
            FTS_ANALYSIS_ROUTE_ISSUE_NOT_INITIALIZED,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            "Market-analysis router dependencies are not initialized.",
            result,
            error_message));

      m_runtime_id=runtime_id;
      m_initialized=true;
      m_invalidated=false;
      m_state=FTS_ANALYSIS_ROUTE_STATE_IDLE;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.state=m_state;
      result.issue=FTS_ANALYSIS_ROUTE_ISSUE_NONE;
      result.operation_time=initialization_time;
      result.accepted=true;
      result.message=
         "Market-analysis routing coordinator initialized.";

      if(!BuildOperation(
            result.operation_id,
            true,
            result.issue,
            initialization_time,
            result.message,
            result.operation_result,
            error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool BeginCycle(
      const SFTSClosedBarIdentity &closed_bar_identity,
      const SFTSClosedBarSnapshotManifest &snapshot_manifest,
      const datetime begin_time,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_initialized || m_invalidated)
         return(Reject(
            begin_time,
            FTS_ANALYSIS_ROUTE_ISSUE_NOT_INITIALIZED,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            "Market-analysis router is not initialized.",
            result,
            error_message));

      if(m_active)
         return(Reject(
            begin_time,
            FTS_ANALYSIS_ROUTE_ISSUE_INVALID_STATE,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            "Another market-analysis cycle is active.",
            result,
            error_message));

      if(closed_bar_identity.cycle_id==
         m_last_completed_cycle_id)
        {
         result.operation_id=NextOperationId();
         result.runtime_id=m_runtime_id;
         result.cycle_id=closed_bar_identity.cycle_id;
         result.state=FTS_ANALYSIS_ROUTE_STATE_IDLE;
         result.issue=
            FTS_ANALYSIS_ROUTE_ISSUE_DUPLICATE_CYCLE;
         result.operation_time=begin_time;
         result.accepted=true;
         result.duplicate_suppressed=true;
         result.message=
            "Duplicate market-analysis cycle suppressed.";

         if(!BuildOperation(
               result.operation_id,
               true,
               result.issue,
               begin_time,
               result.message,
               result.operation_result,
               error_message))
            return(false);

         result.valid=true;
         return(true);
        }

      string identity_error="";
      SFTSClosedBarIdentity identity_copy=
         closed_bar_identity;

      if(!identity_copy.Validate(identity_error))
         return(Reject(
            begin_time,
            FTS_ANALYSIS_ROUTE_ISSUE_INVALID_CYCLE,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            identity_error,
            result,
            error_message));

      string manifest_error="";
      SFTSClosedBarSnapshotManifest manifest_copy=
         snapshot_manifest;

      if(!manifest_copy.Validate(manifest_error))
         return(Reject(
            begin_time,
            FTS_ANALYSIS_ROUTE_ISSUE_INVALID_CYCLE,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            manifest_error,
            result,
            error_message));

      if(closed_bar_identity.cycle_id!=
            snapshot_manifest.cycle_id ||
         closed_bar_identity.snapshot_generation!=
            snapshot_manifest.snapshot_generation ||
         closed_bar_identity.closed_bar_time!=
            snapshot_manifest.primary_closed_bar_time ||
         closed_bar_identity.symbol!=
            snapshot_manifest.symbol ||
         closed_bar_identity.primary_timeframe!=
            snapshot_manifest.primary_timeframe)
         return(Reject(
            begin_time,
            FTS_ANALYSIS_ROUTE_ISSUE_INVALID_CYCLE,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            "Closed-bar identity and snapshot manifest differ.",
            result,
            error_message));

      if(closed_bar_identity.symbol!=m_policy.symbol ||
         closed_bar_identity.primary_timeframe!=
            m_policy.primary_timeframe)
         return(Reject(
            begin_time,
            FTS_ANALYSIS_ROUTE_ISSUE_SYMBOL_MISMATCH,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            "Closed-bar cycle differs from routing policy.",
            result,
            error_message));

      ClearCycle();

      m_identity.runtime_id=m_runtime_id;
      m_identity.cycle_id=
         closed_bar_identity.cycle_id;

      m_identity.snapshot_generation=
         closed_bar_identity.snapshot_generation;

      m_identity.symbol=
         closed_bar_identity.symbol;

      m_identity.primary_timeframe=
         closed_bar_identity.primary_timeframe;

      m_identity.closed_bar_time=
         closed_bar_identity.closed_bar_time;

      m_identity.begin_time=begin_time;
      m_identity.valid=true;

      string route_identity_error="";

      if(!m_identity.Validate(route_identity_error))
         return(Reject(
            begin_time,
            FTS_ANALYSIS_ROUTE_ISSUE_INTERNAL_FAILURE,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            route_identity_error,
            result,
            error_message));

      m_active=true;
      m_state=FTS_ANALYSIS_ROUTE_STATE_ACTIVE;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.cycle_id=m_identity.cycle_id;
      result.state=m_state;
      result.issue=FTS_ANALYSIS_ROUTE_ISSUE_NONE;
      result.operation_time=begin_time;
      result.accepted=true;
      result.identity=m_identity;
      result.message=StringFormat(
         "Market-analysis cycle %I64u started.",
         m_identity.cycle_id);

      if(!BuildOperation(
            result.operation_id,
            true,
            result.issue,
            begin_time,
            result.message,
            result.operation_result,
            error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool ProcessMarketData(
      SFTSMarketAnalysisStagePublication &publication,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      publication.component=
         FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_DATA;

      publication.publication_id=
         (publication.publication_id==0 ?
          NextPublicationId() :
          publication.publication_id);

      return(PublishComponent(
         publication,
         true,
         false,
         result,
         error_message));
     }

   bool ProcessTimeframe(
      SFTSMarketAnalysisStagePublication &publication,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      publication.component=
         FTS_ANALYSIS_ROUTE_COMPONENT_TIMEFRAME;

      publication.publication_id=
         (publication.publication_id==0 ?
          NextPublicationId() :
          publication.publication_id);

      return(PublishComponent(
         publication,
         true,
         false,
         result,
         error_message));
     }

   bool ProcessIndicators(
      SFTSMarketAnalysisStagePublication &publication,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      publication.component=
         FTS_ANALYSIS_ROUTE_COMPONENT_INDICATORS;

      publication.publication_id=
         (publication.publication_id==0 ?
          NextPublicationId() :
          publication.publication_id);

      return(PublishComponent(
         publication,
         true,
         false,
         result,
         error_message));
     }

   bool ProcessMarketStructure(
      SFTSMarketAnalysisStagePublication &publication,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      publication.component=
         FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_STRUCTURE;

      publication.publication_id=
         (publication.publication_id==0 ?
          NextPublicationId() :
          publication.publication_id);

      return(PublishComponent(
         publication,
         true,
         false,
         result,
         error_message));
     }

   bool ProcessLiquidity(
      SFTSMarketAnalysisStagePublication &publication,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      publication.component=
         FTS_ANALYSIS_ROUTE_COMPONENT_LIQUIDITY;

      publication.publication_id=
         (publication.publication_id==0 ?
          NextPublicationId() :
          publication.publication_id);

      return(PublishComponent(
         publication,
         true,
         false,
         result,
         error_message));
     }

   bool ProcessOrderBlocks(
      SFTSMarketAnalysisStagePublication &publication,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      publication.component=
         FTS_ANALYSIS_ROUTE_COMPONENT_ORDER_BLOCKS;

      publication.publication_id=
         (publication.publication_id==0 ?
          NextPublicationId() :
          publication.publication_id);

      return(PublishComponent(
         publication,
         true,
         false,
         result,
         error_message));
     }

   bool ProcessConfirmation(
      SFTSMarketAnalysisStagePublication &publication,
      const bool confirmation_available,
      const bool valid_no_confirmation,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      publication.component=
         FTS_ANALYSIS_ROUTE_COMPONENT_CONFIRMATION;

      publication.publication_id=
         (publication.publication_id==0 ?
          NextPublicationId() :
          publication.publication_id);

      publication.no_action_outcome=
         valid_no_confirmation;

      return(PublishComponent(
         publication,
         confirmation_available,
         valid_no_confirmation,
         result,
         error_message));
     }

   bool ProcessEntry(
      SFTSMarketAnalysisStagePublication &publication,
      const bool entry_candidate_available,
      const bool valid_no_entry,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      publication.component=
         FTS_ANALYSIS_ROUTE_COMPONENT_ENTRY;

      publication.publication_id=
         (publication.publication_id==0 ?
          NextPublicationId() :
          publication.publication_id);

      publication.no_action_outcome=
         valid_no_entry;

      return(PublishComponent(
         publication,
         entry_candidate_available,
         valid_no_entry,
         result,
         error_message));
     }

   bool ValidateCompletePipeline(
      const datetime validation_time,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_active ||
         m_state!=FTS_ANALYSIS_ROUTE_STATE_PROCESSING)
         return(Reject(
            validation_time,
            FTS_ANALYSIS_ROUTE_ISSUE_INVALID_STATE,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            "Market-analysis pipeline is not processing.",
            result,
            error_message));

      if(m_completed_component_count!=
         FTS_ANALYSIS_ROUTE_COMPONENT_COUNT)
         return(Reject(
            validation_time,
            FTS_ANALYSIS_ROUTE_ISSUE_PIPELINE_INCOMPLETE,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            "Market-analysis pipeline is incomplete.",
            result,
            error_message));

      for(int index=0;
          index<FTS_ANALYSIS_ROUTE_COMPONENT_COUNT;
          index++)
        {
         if(!m_component_complete[index])
            return(Reject(
               validation_time,
               FTS_ANALYSIS_ROUTE_ISSUE_PIPELINE_INCOMPLETE,
               (ENUM_FTS_ANALYSIS_ROUTE_COMPONENT)(index+1),
               "A market-analysis component is missing.",
               result,
               error_message));

         string stage_error="";

         if(!ValidatePublicationAgainstCycle(
               m_stages[index],
               stage_error))
            return(Reject(
               validation_time,
               FTS_ANALYSIS_ROUTE_ISSUE_OUTPUT_INVALID,
               m_stages[index].component,
               stage_error,
               result,
               error_message));
        }

      if(!m_confirmation_available &&
         !m_valid_no_confirmation)
         return(Reject(
            validation_time,
            FTS_ANALYSIS_ROUTE_ISSUE_OUTPUT_INVALID,
            FTS_ANALYSIS_ROUTE_COMPONENT_CONFIRMATION,
            "Confirmation has no valid outcome.",
            result,
            error_message));

      if(!m_entry_candidate_available &&
         !m_valid_no_entry)
         return(Reject(
            validation_time,
            FTS_ANALYSIS_ROUTE_ISSUE_OUTPUT_INVALID,
            FTS_ANALYSIS_ROUTE_COMPONENT_ENTRY,
            "Entry has no valid outcome.",
            result,
            error_message));

      m_state=FTS_ANALYSIS_ROUTE_STATE_VALIDATED;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.cycle_id=m_identity.cycle_id;
      result.state=m_state;
      result.issue=FTS_ANALYSIS_ROUTE_ISSUE_NONE;
      result.operation_time=validation_time;
      result.accepted=true;
      result.pipeline_complete=true;
      result.identity=m_identity;
      result.message=
         "Complete Market Data-to-Entry pipeline validated.";

      if(!BuildOperation(
            result.operation_id,
            true,
            result.issue,
            validation_time,
            result.message,
            result.operation_result,
            error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool PublishToClosedBarRuntime(
      const datetime publication_time,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_active ||
         m_state!=FTS_ANALYSIS_ROUTE_STATE_VALIDATED ||
         m_closed_bar_runtime==NULL)
         return(Reject(
            publication_time,
            FTS_ANALYSIS_ROUTE_ISSUE_INVALID_STATE,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            "Validated pipeline and closed-bar runtime are required.",
            result,
            error_message));

      string context_summary_error="";

      if(!m_closed_bar_runtime.BindPendingContextSummary(
            m_identity.cycle_id,
            m_identity.snapshot_generation,
            m_bullish_fvg_count,
            m_bearish_fvg_count,
            m_active_fvg_count,
            m_partially_filled_fvg_count,
            m_filled_fvg_count,
            m_invalidated_fvg_count,
            m_expired_fvg_count,
            m_latest_fvg_id,
            m_latest_fvg_fingerprint,
            m_dealing_range_available,
            m_dealing_range_committed,
            m_dealing_range_invalidated,
            m_dealing_range_id,
            m_dealing_range_low,
            m_dealing_range_high,
            m_equilibrium_price,
            m_discount_upper,
            m_premium_lower,
            m_market_context_location,
            m_previous_daily_levels_available,
            m_previous_weekly_levels_available,
            m_previous_monthly_levels_available,
            m_previous_daily_high,
            m_previous_daily_low,
            m_previous_weekly_high,
            m_previous_weekly_low,
            m_previous_monthly_high,
            m_previous_monthly_low,
            m_context_fingerprint,
            context_summary_error))
         return(Reject(
            publication_time,
            FTS_ANALYSIS_ROUTE_ISSUE_RUNTIME_PUBLICATION_FAILED,
            FTS_ANALYSIS_ROUTE_COMPONENT_INDICATORS,
            "Unable to bind Part 6G Market Context summary: "+
            context_summary_error,
            result,
            error_message));

      string structure_summary_error="";

      if(!m_closed_bar_runtime.BindPendingStructureEventSummary(
            m_identity.cycle_id,
            m_identity.snapshot_generation,
            m_structure_event_count,
            m_latest_structure_event_id,
            m_latest_structure_event_fingerprint,
            structure_summary_error))
         return(Reject(
            publication_time,
            FTS_ANALYSIS_ROUTE_ISSUE_RUNTIME_PUBLICATION_FAILED,
            FTS_ANALYSIS_ROUTE_COMPONENT_MARKET_STRUCTURE,
            "Unable to bind structure-event summary: "+
            structure_summary_error,
            result,
            error_message));

      string liquidity_summary_error="";

      if(!m_closed_bar_runtime.BindPendingLiquiditySummary(
            m_identity.cycle_id,
            m_identity.snapshot_generation,
            m_liquidity_event_count,
            m_active_liquidity_pool_count,
            m_equal_high_count,
            m_equal_low_count,
            m_liquidity_invalidation_count,
            m_latest_liquidity_event_id,
            m_latest_liquidity_event_fingerprint,
            liquidity_summary_error))
         return(Reject(
            publication_time,
            FTS_ANALYSIS_ROUTE_ISSUE_RUNTIME_PUBLICATION_FAILED,
            FTS_ANALYSIS_ROUTE_COMPONENT_LIQUIDITY,
            "Unable to bind Liquidity summary: "+
            liquidity_summary_error,
            result,
            error_message));

      string order_block_summary_error="";

      if(!m_closed_bar_runtime.BindPendingOrderBlockSummary(
            m_identity.cycle_id,
            m_identity.snapshot_generation,
            m_order_block_event_count,
            m_active_order_block_count,
            m_bullish_order_block_count,
            m_bearish_order_block_count,
            m_mitigated_order_block_count,
            m_invalidated_order_block_count,
            m_consumed_order_block_count,
            m_latest_order_block_event_id,
            m_latest_order_block_event_fingerprint,
            order_block_summary_error))
         return(Reject(
            publication_time,
            FTS_ANALYSIS_ROUTE_ISSUE_RUNTIME_PUBLICATION_FAILED,
            FTS_ANALYSIS_ROUTE_COMPONENT_ORDER_BLOCKS,
            "Unable to bind Order Block summary: "+order_block_summary_error,
            result,
            error_message));

      for(int index=0;
          index<FTS_ANALYSIS_ROUTE_COMPONENT_COUNT;
          index++)
        {
         SFTSClosedBarEngineStageResult stage_result;
         stage_result.Reset();

         string stage_error="";

         if(!BuildClosedBarStageResult(
               m_stages[index],
               stage_result,
               stage_error))
            return(Reject(
               publication_time,
               FTS_ANALYSIS_ROUTE_ISSUE_RUNTIME_PUBLICATION_FAILED,
               m_stages[index].component,
               stage_error,
               result,
               error_message));

         SFTSClosedBarRuntimeResult runtime_result;
         runtime_result.Reset();

         if(!m_closed_bar_runtime.MarkStageCompleted(
               stage_result,
               runtime_result,
               stage_error))
            return(Reject(
               publication_time,
               FTS_ANALYSIS_ROUTE_ISSUE_RUNTIME_PUBLICATION_FAILED,
               m_stages[index].component,
               "Closed-bar stage publication failed: "+
               stage_error,
               result,
               error_message));

         if(!runtime_result.valid ||
            !runtime_result.accepted)
            return(Reject(
               publication_time,
               FTS_ANALYSIS_ROUTE_ISSUE_RUNTIME_PUBLICATION_FAILED,
               m_stages[index].component,
               "Closed-bar runtime rejected an analysis stage.",
               result,
               error_message));
        }

      SFTSMarketAnalysisCommitPackage package;
      package.Reset();

      package.package_id=NextPackageId();
      package.identity=m_identity;

      for(int index=0;
          index<FTS_ANALYSIS_ROUTE_COMPONENT_COUNT;
          index++)
         package.stages[index]=m_stages[index];

      package.completed_component_count=
         m_completed_component_count;

      package.warning_count=m_warning_count;
      package.market_data_complete=true;
      package.timeframe_complete=true;
      package.indicators_complete=true;
      package.market_structure_complete=true;
      package.liquidity_complete=true;
      package.order_blocks_complete=true;
      package.confirmation_complete=true;
      package.entry_complete=true;

      package.structure_event_count=
         m_structure_event_count;
      package.latest_structure_event_id=
         m_latest_structure_event_id;
      package.latest_structure_event_fingerprint=
         m_latest_structure_event_fingerprint;

      package.liquidity_event_count=
         m_liquidity_event_count;
      package.active_liquidity_pool_count=
         m_active_liquidity_pool_count;
      package.equal_high_count=
         m_equal_high_count;
      package.equal_low_count=
         m_equal_low_count;
      package.liquidity_invalidation_count=
         m_liquidity_invalidation_count;
      package.latest_liquidity_event_id=
         m_latest_liquidity_event_id;
      package.latest_liquidity_event_fingerprint=
         m_latest_liquidity_event_fingerprint;

      package.order_block_event_count=m_order_block_event_count;
      package.active_order_block_count=m_active_order_block_count;
      package.bullish_order_block_count=m_bullish_order_block_count;
      package.bearish_order_block_count=m_bearish_order_block_count;
      package.mitigated_order_block_count=m_mitigated_order_block_count;
      package.invalidated_order_block_count=m_invalidated_order_block_count;
      package.consumed_order_block_count=m_consumed_order_block_count;
      package.latest_order_block_event_id=m_latest_order_block_event_id;
      package.latest_order_block_event_fingerprint=
         m_latest_order_block_event_fingerprint;

      package.bullish_fvg_count=m_bullish_fvg_count;
      package.bearish_fvg_count=m_bearish_fvg_count;
      package.active_fvg_count=m_active_fvg_count;
      package.partially_filled_fvg_count=
         m_partially_filled_fvg_count;
      package.filled_fvg_count=m_filled_fvg_count;
      package.invalidated_fvg_count=m_invalidated_fvg_count;
      package.expired_fvg_count=m_expired_fvg_count;
      package.latest_fvg_id=m_latest_fvg_id;
      package.latest_fvg_fingerprint=
         m_latest_fvg_fingerprint;

      package.dealing_range_available=
         m_dealing_range_available;
      package.dealing_range_committed=
         m_dealing_range_committed;
      package.dealing_range_invalidated=
         m_dealing_range_invalidated;
      package.dealing_range_id=m_dealing_range_id;
      package.dealing_range_low=m_dealing_range_low;
      package.dealing_range_high=m_dealing_range_high;
      package.equilibrium_price=m_equilibrium_price;
      package.discount_upper=m_discount_upper;
      package.premium_lower=m_premium_lower;
      package.market_context_location=
         m_market_context_location;

      package.previous_daily_levels_available=
         m_previous_daily_levels_available;
      package.previous_weekly_levels_available=
         m_previous_weekly_levels_available;
      package.previous_monthly_levels_available=
         m_previous_monthly_levels_available;
      package.previous_daily_high=m_previous_daily_high;
      package.previous_daily_low=m_previous_daily_low;
      package.previous_weekly_high=m_previous_weekly_high;
      package.previous_weekly_low=m_previous_weekly_low;
      package.previous_monthly_high=m_previous_monthly_high;
      package.previous_monthly_low=m_previous_monthly_low;

      package.context_fingerprint=m_context_fingerprint;

      package.confirmation_available=
         m_confirmation_available;

      package.entry_candidate_available=
         m_entry_candidate_available;

      package.valid_no_confirmation=
         m_valid_no_confirmation;

      package.valid_no_entry=
         m_valid_no_entry;

      package.risk_approval_created=false;
      package.broker_operation_performed=false;
      package.trading_authority_enabled=false;
      package.immutable=true;
      package.valid=true;
      package.message=
         "Complete closed-bar market-analysis package published.";

      string package_error="";

      if(!package.Validate(package_error))
         return(Reject(
            publication_time,
            FTS_ANALYSIS_ROUTE_ISSUE_INTERNAL_FAILURE,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            package_error,
            result,
            error_message));

      m_last_completed_cycle_id=m_identity.cycle_id;
      m_state=FTS_ANALYSIS_ROUTE_STATE_PUBLISHED;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.cycle_id=m_identity.cycle_id;
      result.state=m_state;
      result.issue=FTS_ANALYSIS_ROUTE_ISSUE_NONE;
      result.operation_time=publication_time;
      result.accepted=true;
      result.pipeline_complete=true;
      result.runtime_publication_complete=true;
      result.identity=m_identity;
      result.package=package;
      result.message=package.message;

      if(!BuildOperation(
            result.operation_id,
            true,
            result.issue,
            publication_time,
            result.message,
            result.operation_result,
            error_message))
         return(false);

      result.valid=true;

      ClearCycle();
      m_state=FTS_ANALYSIS_ROUTE_STATE_IDLE;
      return(true);
     }

   bool RejectCycle(
      const datetime rejection_time,
      const ENUM_FTS_ANALYSIS_ROUTE_ISSUE issue,
      const ENUM_FTS_ANALYSIS_ROUTE_COMPONENT component,
      const string reason,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      if(!m_active)
         return(Reject(
            rejection_time,
            FTS_ANALYSIS_ROUTE_ISSUE_INVALID_STATE,
            component,
            "No active market-analysis cycle exists.",
            result,
            error_message));

      const bool rejected=Reject(
         rejection_time,
         issue==FTS_ANALYSIS_ROUTE_ISSUE_NONE ?
            FTS_ANALYSIS_ROUTE_ISSUE_EXPLICIT_REJECTION :
            issue,
         component,
         StringLen(reason)>0 ?
            reason :
            "Market-analysis cycle rejected explicitly.",
         result,
         error_message);

      ClearCycle();
      m_state=FTS_ANALYSIS_ROUTE_STATE_IDLE;
      return(rejected);
     }

   bool InvalidateRuntime(
      const ulong runtime_id,
      const datetime invalidation_time,
      const string reason,
      SFTSMarketAnalysisRoutingResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(runtime_id==0 || runtime_id!=m_runtime_id)
         return(Reject(
            invalidation_time,
            FTS_ANALYSIS_ROUTE_ISSUE_INVALID_STATE,
            FTS_ANALYSIS_ROUTE_COMPONENT_NONE,
            "Invalidation references another runtime.",
            result,
            error_message));

      m_invalidated=true;
      m_initialized=false;
      m_active=false;
      m_state=FTS_ANALYSIS_ROUTE_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.runtime_id=m_runtime_id;
      result.cycle_id=m_identity.cycle_id;
      result.state=m_state;
      result.issue=
         FTS_ANALYSIS_ROUTE_ISSUE_EXPLICIT_INVALIDATION;

      result.operation_time=invalidation_time;
      result.accepted=true;
      result.identity=m_identity;
      result.message=StringLen(reason)>0 ?
         reason :
         "Market-analysis routing runtime invalidated.";

      if(!BuildOperation(
            result.operation_id,
            false,
            result.issue,
            invalidation_time,
            result.message,
            result.operation_result,
            error_message))
         return(false);

      result.valid=true;
      ClearCycle();
      return(true);
     }

   bool IsConfigured() const
     {
      return(m_configured);
     }

   bool IsInitialized() const
     {
      return(m_initialized && !m_invalidated);
     }

   bool HasActiveCycle() const
     {
      return(m_active);
     }

   ulong CurrentCycleId() const
     {
      return(m_active ? m_identity.cycle_id : 0);
     }

   ENUM_FTS_ANALYSIS_ROUTE_COMPONENT
   LastCompletedComponent() const
     {
      if(m_last_component_index<0)
         return(FTS_ANALYSIS_ROUTE_COMPONENT_NONE);

      return(
         (ENUM_FTS_ANALYSIS_ROUTE_COMPONENT)
         (m_last_component_index+1));
     }

   bool PipelineComplete() const
     {
      return(
         m_completed_component_count==
         FTS_ANALYSIS_ROUTE_COMPONENT_COUNT);
     }

   ENUM_FTS_ANALYSIS_ROUTE_STATE State() const
     {
      return(m_state);
     }
  };

#endif // FTS_MARKET_ANALYSIS_ROUTING_COORDINATOR_MQH
