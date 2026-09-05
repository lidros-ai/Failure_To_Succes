//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ClosedBarRuntimeCoordinator.mqh                     |
//| Phase:   26 - System Integration                                 |
//| Part:    6A - Closed-Bar Runtime Coordinator                     |
//| Purpose: Coordinate pending analysis, immutable snapshot capture,|
//|          ordered engine processing, validation, and atomic commit.|
//| Safety:  No broker operation and no trading-authority grant.     |
//+------------------------------------------------------------------+
#ifndef FTS_CLOSED_BAR_RUNTIME_COORDINATOR_MQH
#define FTS_CLOSED_BAR_RUNTIME_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>

#define FTS_CLOSED_BAR_SCHEMA_VERSION     26061
#define FTS_CLOSED_BAR_MAX_STAGES         16
#define FTS_CLOSED_BAR_MAX_TEXT           256
#define FTS_CLOSED_BAR_DEFAULT_MAX_AGE    120
#define FTS_CLOSED_BAR_DEFAULT_MAX_CYCLE  300

//+------------------------------------------------------------------+
//| Runtime state.                                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_CLOSED_BAR_STATE
  {
   FTS_CLOSED_BAR_STATE_CREATED=0,
   FTS_CLOSED_BAR_STATE_CONFIGURED,
   FTS_CLOSED_BAR_STATE_INITIALIZED,
   FTS_CLOSED_BAR_STATE_IDLE,
   FTS_CLOSED_BAR_STATE_PENDING,
   FTS_CLOSED_BAR_STATE_SNAPSHOT_CAPTURED,
   FTS_CLOSED_BAR_STATE_PROCESSING,
   FTS_CLOSED_BAR_STATE_VALIDATED,
   FTS_CLOSED_BAR_STATE_COMMIT_READY,
   FTS_CLOSED_BAR_STATE_COMMITTED,
   FTS_CLOSED_BAR_STATE_REJECTED,
   FTS_CLOSED_BAR_STATE_INVALIDATED,
   FTS_CLOSED_BAR_STATE_FAILED
  };

//+------------------------------------------------------------------+
//| Processing stages in dependency order.                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_CLOSED_BAR_STAGE
  {
   FTS_CLOSED_BAR_STAGE_NONE=0,
   FTS_CLOSED_BAR_STAGE_MARKET_DATA,
   FTS_CLOSED_BAR_STAGE_TIMEFRAME_SYNC,
   FTS_CLOSED_BAR_STAGE_INDICATORS,
   FTS_CLOSED_BAR_STAGE_MARKET_STRUCTURE,
   FTS_CLOSED_BAR_STAGE_LIQUIDITY,
   FTS_CLOSED_BAR_STAGE_ORDER_BLOCKS,
   FTS_CLOSED_BAR_STAGE_CONTEXT_ZONES,
   FTS_CLOSED_BAR_STAGE_CONFIRMATION,
   FTS_CLOSED_BAR_STAGE_ENTRY,
   FTS_CLOSED_BAR_STAGE_RISK_REQUEST,
   FTS_CLOSED_BAR_STAGE_VISUALIZATION,
   FTS_CLOSED_BAR_STAGE_DIAGNOSTICS
  };

//+------------------------------------------------------------------+
//| Typed issue classification.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_CLOSED_BAR_ISSUE
  {
   FTS_CLOSED_BAR_ISSUE_NONE=0,
   FTS_CLOSED_BAR_ISSUE_NOT_CONFIGURED,
   FTS_CLOSED_BAR_ISSUE_NOT_INITIALIZED,
   FTS_CLOSED_BAR_ISSUE_INVALID_POLICY,
   FTS_CLOSED_BAR_ISSUE_INVALID_STATE,
   FTS_CLOSED_BAR_ISSUE_INVALID_SYMBOL,
   FTS_CLOSED_BAR_ISSUE_INVALID_TIMEFRAME,
   FTS_CLOSED_BAR_ISSUE_INVALID_CLOSED_BAR,
   FTS_CLOSED_BAR_ISSUE_DUPLICATE_PENDING_CYCLE,
   FTS_CLOSED_BAR_ISSUE_DUPLICATE_COMMIT,
   FTS_CLOSED_BAR_ISSUE_STALE_BAR,
   FTS_CLOSED_BAR_ISSUE_SNAPSHOT_INCOMPLETE,
   FTS_CLOSED_BAR_ISSUE_SNAPSHOT_GENERATION_MISMATCH,
   FTS_CLOSED_BAR_ISSUE_SNAPSHOT_BAR_MISMATCH,
   FTS_CLOSED_BAR_ISSUE_REQUIRED_TIMEFRAME_STALE,
   FTS_CLOSED_BAR_ISSUE_STAGE_ORDER_VIOLATION,
   FTS_CLOSED_BAR_ISSUE_STAGE_CYCLE_MISMATCH,
   FTS_CLOSED_BAR_ISSUE_STAGE_SNAPSHOT_MISMATCH,
   FTS_CLOSED_BAR_ISSUE_STAGE_BAR_MISMATCH,
   FTS_CLOSED_BAR_ISSUE_STAGE_OUTPUT_INVALID,
   FTS_CLOSED_BAR_ISSUE_STAGE_OUTPUT_STALE,
   FTS_CLOSED_BAR_ISSUE_STAGE_DEPENDENCY_FAILED,
   FTS_CLOSED_BAR_ISSUE_REQUIRED_STAGE_MISSING,
   FTS_CLOSED_BAR_ISSUE_FATAL_STAGE_FAILURE,
   FTS_CLOSED_BAR_ISSUE_CROSS_ENGINE_VALIDATION_FAILED,
   FTS_CLOSED_BAR_ISSUE_COMMIT_NOT_READY,
   FTS_CLOSED_BAR_ISSUE_COMMIT_RECEIPT_INVALID,
   FTS_CLOSED_BAR_ISSUE_CYCLE_TIMEOUT,
   FTS_CLOSED_BAR_ISSUE_EXPLICIT_REJECTION,
   FTS_CLOSED_BAR_ISSUE_EXPLICIT_INVALIDATION,
   FTS_CLOSED_BAR_ISSUE_INTERNAL_FAILURE
  };

//+------------------------------------------------------------------+
//| Text conversion.                                                 |
//+------------------------------------------------------------------+
string FTSClosedBarStateToString(const ENUM_FTS_CLOSED_BAR_STATE state)
  {
   switch(state)
     {
      case FTS_CLOSED_BAR_STATE_CREATED:           return("CREATED");
      case FTS_CLOSED_BAR_STATE_CONFIGURED:        return("CONFIGURED");
      case FTS_CLOSED_BAR_STATE_INITIALIZED:       return("INITIALIZED");
      case FTS_CLOSED_BAR_STATE_IDLE:              return("IDLE");
      case FTS_CLOSED_BAR_STATE_PENDING:           return("PENDING");
      case FTS_CLOSED_BAR_STATE_SNAPSHOT_CAPTURED:return("SNAPSHOT_CAPTURED");
      case FTS_CLOSED_BAR_STATE_PROCESSING:        return("PROCESSING");
      case FTS_CLOSED_BAR_STATE_VALIDATED:         return("VALIDATED");
      case FTS_CLOSED_BAR_STATE_COMMIT_READY:      return("COMMIT_READY");
      case FTS_CLOSED_BAR_STATE_COMMITTED:         return("COMMITTED");
      case FTS_CLOSED_BAR_STATE_REJECTED:          return("REJECTED");
      case FTS_CLOSED_BAR_STATE_INVALIDATED:       return("INVALIDATED");
      case FTS_CLOSED_BAR_STATE_FAILED:            return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSClosedBarStageToString(const ENUM_FTS_CLOSED_BAR_STAGE stage)
  {
   switch(stage)
     {
      case FTS_CLOSED_BAR_STAGE_NONE:             return("NONE");
      case FTS_CLOSED_BAR_STAGE_MARKET_DATA:      return("MARKET_DATA");
      case FTS_CLOSED_BAR_STAGE_TIMEFRAME_SYNC:   return("TIMEFRAME_SYNC");
      case FTS_CLOSED_BAR_STAGE_INDICATORS:       return("INDICATORS");
      case FTS_CLOSED_BAR_STAGE_MARKET_STRUCTURE: return("MARKET_STRUCTURE");
      case FTS_CLOSED_BAR_STAGE_LIQUIDITY:        return("LIQUIDITY");
      case FTS_CLOSED_BAR_STAGE_ORDER_BLOCKS:     return("ORDER_BLOCKS");
      case FTS_CLOSED_BAR_STAGE_CONTEXT_ZONES:    return("CONTEXT_ZONES");
      case FTS_CLOSED_BAR_STAGE_CONFIRMATION:     return("CONFIRMATION");
      case FTS_CLOSED_BAR_STAGE_ENTRY:            return("ENTRY");
      case FTS_CLOSED_BAR_STAGE_RISK_REQUEST:     return("RISK_REQUEST");
      case FTS_CLOSED_BAR_STAGE_VISUALIZATION:    return("VISUALIZATION");
      case FTS_CLOSED_BAR_STAGE_DIAGNOSTICS:      return("DIAGNOSTICS");
     }
   return("UNKNOWN");
  }

string FTSClosedBarIssueToString(const ENUM_FTS_CLOSED_BAR_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_CLOSED_BAR_ISSUE_NONE:                         return("NONE");
      case FTS_CLOSED_BAR_ISSUE_NOT_CONFIGURED:               return("NOT_CONFIGURED");
      case FTS_CLOSED_BAR_ISSUE_NOT_INITIALIZED:              return("NOT_INITIALIZED");
      case FTS_CLOSED_BAR_ISSUE_INVALID_POLICY:               return("INVALID_POLICY");
      case FTS_CLOSED_BAR_ISSUE_INVALID_STATE:                return("INVALID_STATE");
      case FTS_CLOSED_BAR_ISSUE_INVALID_SYMBOL:               return("INVALID_SYMBOL");
      case FTS_CLOSED_BAR_ISSUE_INVALID_TIMEFRAME:            return("INVALID_TIMEFRAME");
      case FTS_CLOSED_BAR_ISSUE_INVALID_CLOSED_BAR:           return("INVALID_CLOSED_BAR");
      case FTS_CLOSED_BAR_ISSUE_DUPLICATE_PENDING_CYCLE:      return("DUPLICATE_PENDING_CYCLE");
      case FTS_CLOSED_BAR_ISSUE_DUPLICATE_COMMIT:             return("DUPLICATE_COMMIT");
      case FTS_CLOSED_BAR_ISSUE_STALE_BAR:                    return("STALE_BAR");
      case FTS_CLOSED_BAR_ISSUE_SNAPSHOT_INCOMPLETE:          return("SNAPSHOT_INCOMPLETE");
      case FTS_CLOSED_BAR_ISSUE_SNAPSHOT_GENERATION_MISMATCH: return("SNAPSHOT_GENERATION_MISMATCH");
      case FTS_CLOSED_BAR_ISSUE_SNAPSHOT_BAR_MISMATCH:        return("SNAPSHOT_BAR_MISMATCH");
      case FTS_CLOSED_BAR_ISSUE_REQUIRED_TIMEFRAME_STALE:     return("REQUIRED_TIMEFRAME_STALE");
      case FTS_CLOSED_BAR_ISSUE_STAGE_ORDER_VIOLATION:        return("STAGE_ORDER_VIOLATION");
      case FTS_CLOSED_BAR_ISSUE_STAGE_CYCLE_MISMATCH:         return("STAGE_CYCLE_MISMATCH");
      case FTS_CLOSED_BAR_ISSUE_STAGE_SNAPSHOT_MISMATCH:      return("STAGE_SNAPSHOT_MISMATCH");
      case FTS_CLOSED_BAR_ISSUE_STAGE_BAR_MISMATCH:           return("STAGE_BAR_MISMATCH");
      case FTS_CLOSED_BAR_ISSUE_STAGE_OUTPUT_INVALID:         return("STAGE_OUTPUT_INVALID");
      case FTS_CLOSED_BAR_ISSUE_STAGE_OUTPUT_STALE:           return("STAGE_OUTPUT_STALE");
      case FTS_CLOSED_BAR_ISSUE_STAGE_DEPENDENCY_FAILED:      return("STAGE_DEPENDENCY_FAILED");
      case FTS_CLOSED_BAR_ISSUE_REQUIRED_STAGE_MISSING:       return("REQUIRED_STAGE_MISSING");
      case FTS_CLOSED_BAR_ISSUE_FATAL_STAGE_FAILURE:          return("FATAL_STAGE_FAILURE");
      case FTS_CLOSED_BAR_ISSUE_CROSS_ENGINE_VALIDATION_FAILED:return("CROSS_ENGINE_VALIDATION_FAILED");
      case FTS_CLOSED_BAR_ISSUE_COMMIT_NOT_READY:             return("COMMIT_NOT_READY");
      case FTS_CLOSED_BAR_ISSUE_COMMIT_RECEIPT_INVALID:       return("COMMIT_RECEIPT_INVALID");
      case FTS_CLOSED_BAR_ISSUE_CYCLE_TIMEOUT:                return("CYCLE_TIMEOUT");
      case FTS_CLOSED_BAR_ISSUE_EXPLICIT_REJECTION:           return("EXPLICIT_REJECTION");
      case FTS_CLOSED_BAR_ISSUE_EXPLICIT_INVALIDATION:        return("EXPLICIT_INVALIDATION");
      case FTS_CLOSED_BAR_ISSUE_INTERNAL_FAILURE:             return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Runtime policy.                                                  |
//+------------------------------------------------------------------+
struct SFTSClosedBarRuntimePolicy
  {
   string symbol;
   ENUM_TIMEFRAMES primary_timeframe;
   uint maximum_bar_age_seconds;
   uint maximum_cycle_duration_seconds;

   bool require_primary_timeframe_sync;
   bool require_secondary_timeframe_sync;
   bool require_snapshot_manifest;
   bool require_strict_stage_order;
   bool require_fresh_stage_outputs;
   bool require_same_snapshot_generation;
   bool require_same_closed_bar;
   bool require_all_mandatory_stages;
   bool reject_fatal_stage;
   bool reject_duplicate_pending_cycle;
   bool reject_duplicate_commit;
   bool allow_optional_stage_warning;
   bool prohibit_broker_operation;
   bool prohibit_trading_authority_grant;
   bool valid;

   void Reset()
     {
      symbol="";
      primary_timeframe=PERIOD_CURRENT;
      maximum_bar_age_seconds=FTS_CLOSED_BAR_DEFAULT_MAX_AGE;
      maximum_cycle_duration_seconds=FTS_CLOSED_BAR_DEFAULT_MAX_CYCLE;
      require_primary_timeframe_sync=true;
      require_secondary_timeframe_sync=true;
      require_snapshot_manifest=true;
      require_strict_stage_order=true;
      require_fresh_stage_outputs=true;
      require_same_snapshot_generation=true;
      require_same_closed_bar=true;
      require_all_mandatory_stages=true;
      reject_fatal_stage=true;
      reject_duplicate_pending_cycle=true;
      reject_duplicate_commit=true;
      allow_optional_stage_warning=true;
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
         validation_error="Closed-bar runtime policy is not marked valid.";
         return(false);
        }

      if(StringLen(symbol)==0)
        {
         validation_error="Closed-bar runtime symbol is empty.";
         return(false);
        }

      if(primary_timeframe==PERIOD_CURRENT)
        {
         validation_error="Closed-bar runtime primary timeframe is invalid.";
         return(false);
        }

      if(maximum_bar_age_seconds==0 ||
         maximum_cycle_duration_seconds==0)
        {
         validation_error="Closed-bar runtime policy timing is invalid.";
         return(false);
        }

      if(!require_primary_timeframe_sync ||
         !require_snapshot_manifest ||
         !require_strict_stage_order ||
         !require_fresh_stage_outputs ||
         !require_same_snapshot_generation ||
         !require_same_closed_bar ||
         !require_all_mandatory_stages ||
         !reject_fatal_stage ||
         !reject_duplicate_pending_cycle ||
         !reject_duplicate_commit ||
         !prohibit_broker_operation ||
         !prohibit_trading_authority_grant)
        {
         validation_error="Closed-bar runtime policy weakens mandatory safety controls.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Canonical closed-bar identity.                                   |
//+------------------------------------------------------------------+
struct SFTSClosedBarIdentity
  {
   ulong cycle_id;
   ulong snapshot_generation;
   string symbol;
   ENUM_TIMEFRAMES primary_timeframe;
   datetime closed_bar_time;
   datetime pending_time;
   bool bar_confirmed_closed;
   bool valid;

   void Reset()
     {
      cycle_id=0;
      snapshot_generation=0;
      symbol="";
      primary_timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      pending_time=0;
      bar_confirmed_closed=false;
      valid=false;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || cycle_id==0 || snapshot_generation==0 ||
         StringLen(symbol)==0 ||
         primary_timeframe==PERIOD_CURRENT ||
         closed_bar_time<=0 || pending_time<=0 ||
         !bar_confirmed_closed)
        {
         validation_error="Closed-bar identity is invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Snapshot manifest.                                               |
//+------------------------------------------------------------------+
struct SFTSClosedBarSnapshotManifest
  {
   ulong cycle_id;
   ulong snapshot_generation;
   string symbol;
   ENUM_TIMEFRAMES primary_timeframe;
   datetime primary_closed_bar_time;
   datetime capture_time;

   int required_timeframe_count;
   int available_timeframe_count;
   int optional_timeframe_warning_count;

   bool primary_timeframe_synchronized;
   bool required_timeframes_synchronized;
   bool market_data_available;
   bool indicators_available;
   bool symbol_properties_available;
   bool market_reference_available;
   bool configuration_fingerprint_available;
   bool runtime_policy_fingerprint_available;
   bool immutable;
   bool complete;
   bool valid;

   string configuration_fingerprint;
   string runtime_policy_fingerprint;
   string message;
   string error_message;

   void Reset()
     {
      cycle_id=0;
      snapshot_generation=0;
      symbol="";
      primary_timeframe=PERIOD_CURRENT;
      primary_closed_bar_time=0;
      capture_time=0;
      required_timeframe_count=0;
      available_timeframe_count=0;
      optional_timeframe_warning_count=0;
      primary_timeframe_synchronized=false;
      required_timeframes_synchronized=false;
      market_data_available=false;
      indicators_available=false;
      symbol_properties_available=false;
      market_reference_available=false;
      configuration_fingerprint_available=false;
      runtime_policy_fingerprint_available=false;
      immutable=false;
      complete=false;
      valid=false;
      configuration_fingerprint="";
      runtime_policy_fingerprint="";
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || cycle_id==0 || snapshot_generation==0 ||
         StringLen(symbol)==0 ||
         primary_timeframe==PERIOD_CURRENT ||
         primary_closed_bar_time<=0 || capture_time<=0)
        {
         validation_error="Snapshot manifest identity is invalid.";
         return(false);
        }

      if(required_timeframe_count<0 ||
         available_timeframe_count<0 ||
         available_timeframe_count<required_timeframe_count)
        {
         validation_error="Snapshot timeframe counts are invalid.";
         return(false);
        }

      if(!primary_timeframe_synchronized ||
         !required_timeframes_synchronized ||
         !market_data_available ||
         !indicators_available ||
         !symbol_properties_available ||
         !market_reference_available ||
         !configuration_fingerprint_available ||
         !runtime_policy_fingerprint_available ||
         !immutable || !complete)
        {
         validation_error="Snapshot manifest is incomplete.";
         return(false);
        }

      if(StringLen(configuration_fingerprint)==0 ||
         StringLen(runtime_policy_fingerprint)==0)
        {
         validation_error="Snapshot manifest fingerprints are missing.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| One engine-stage result.                                         |
//+------------------------------------------------------------------+
struct SFTSClosedBarEngineStageResult
  {
   ulong cycle_id;
   ulong snapshot_generation;
   ENUM_FTS_CLOSED_BAR_STAGE stage;
   datetime closed_bar_time;
   datetime start_time;
   datetime completion_time;
   ulong elapsed_microseconds;

   bool required;
   bool started;
   bool completed;
   bool dependency_complete;
   bool output_valid;
   bool output_fresh;
   bool warning;
   bool fatal;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool valid;

   string component_name;
   string message;
   string error_message;
   SFTSOperationResult operation_result;

   void Reset()
     {
      cycle_id=0;
      snapshot_generation=0;
      stage=FTS_CLOSED_BAR_STAGE_NONE;
      closed_bar_time=0;
      start_time=0;
      completion_time=0;
      elapsed_microseconds=0;
      required=true;
      started=false;
      completed=false;
      dependency_complete=false;
      output_valid=false;
      output_fresh=false;
      warning=false;
      fatal=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      valid=false;
      component_name="";
      message="";
      error_message="";
      operation_result.Reset();
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || cycle_id==0 || snapshot_generation==0 ||
         stage==FTS_CLOSED_BAR_STAGE_NONE ||
         closed_bar_time<=0 || start_time<=0 ||
         completion_time<start_time)
        {
         validation_error="Closed-bar stage identity or timing is invalid.";
         return(false);
        }

      if(!started || !completed || !dependency_complete)
        {
         validation_error="Closed-bar stage did not complete its dependency contract.";
         return(false);
        }

      if(required && (!output_valid || !output_fresh))
        {
         validation_error="Required closed-bar stage output is invalid or stale.";
         return(false);
        }

      if(fatal)
        {
         validation_error="Closed-bar stage is marked fatal.";
         return(false);
        }

      if(broker_operation_performed || trading_authority_enabled)
        {
         validation_error="Closed-bar stage violated analysis-only authority.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Commit receipt.                                                  |
//+------------------------------------------------------------------+
struct SFTSClosedBarCommitReceipt
  {
   int schema_version;
   ulong commit_id;
   ulong cycle_id;
   ulong snapshot_generation;
   string symbol;
   ENUM_TIMEFRAMES primary_timeframe;
   datetime closed_bar_time;
   datetime commit_time;
   int completed_stage_count;
   int required_stage_count;
   int warning_count;
   int committed_structure_event_count;
   ulong latest_structure_event_id;
   string latest_structure_event_fingerprint;

   int committed_liquidity_event_count;
   int committed_active_liquidity_pool_count;
   int committed_equal_high_count;
   int committed_equal_low_count;
   int committed_liquidity_invalidation_count;
   ulong latest_liquidity_event_id;
   string latest_liquidity_event_fingerprint;
   bool liquidity_snapshot_committed;

   int committed_order_block_event_count;
   int committed_active_order_block_count;
   int committed_bullish_order_block_count;
   int committed_bearish_order_block_count;
   int committed_mitigated_order_block_count;
   int committed_invalidated_order_block_count;
   int committed_consumed_order_block_count;
   ulong latest_order_block_event_id;
   string latest_order_block_event_fingerprint;
   bool order_block_snapshot_committed;

   int committed_bullish_fvg_count;
   int committed_bearish_fvg_count;
   int committed_active_fvg_count;
   int committed_partial_fvg_count;
   int committed_filled_fvg_count;
   int committed_invalidated_fvg_count;
   int committed_expired_fvg_count;
   ulong latest_fvg_id;
   string latest_fvg_fingerprint;

   bool market_context_snapshot_committed;
   bool premium_discount_committed;
   bool previous_daily_levels_committed;
   bool previous_weekly_levels_committed;
   bool previous_monthly_levels_committed;
   string committed_context_fingerprint;

   ENUM_FTS_CLOSED_BAR_STAGE final_stage;

   bool snapshot_committed;
   bool analysis_committed;
   bool visualization_committed;
   bool diagnostics_committed;
   bool entry_candidate_committed;
   bool risk_request_committed;
   bool duplicate_commit;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool immutable;
   bool valid;

   string snapshot_fingerprint;
   string message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_CLOSED_BAR_SCHEMA_VERSION;
      commit_id=0;
      cycle_id=0;
      snapshot_generation=0;
      symbol="";
      primary_timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      commit_time=0;
      completed_stage_count=0;
      required_stage_count=0;
      warning_count=0;
      committed_structure_event_count=0;
      latest_structure_event_id=0;
      latest_structure_event_fingerprint="";

      committed_liquidity_event_count=0;
      committed_active_liquidity_pool_count=0;
      committed_equal_high_count=0;
      committed_equal_low_count=0;
      committed_liquidity_invalidation_count=0;
      latest_liquidity_event_id=0;
      latest_liquidity_event_fingerprint="";
      liquidity_snapshot_committed=false;

      committed_order_block_event_count=0;
      committed_active_order_block_count=0;
      committed_bullish_order_block_count=0;
      committed_bearish_order_block_count=0;
      committed_mitigated_order_block_count=0;
      committed_invalidated_order_block_count=0;
      committed_consumed_order_block_count=0;
      latest_order_block_event_id=0;
      latest_order_block_event_fingerprint="";
      order_block_snapshot_committed=false;

      committed_bullish_fvg_count=0;
      committed_bearish_fvg_count=0;
      committed_active_fvg_count=0;
      committed_partial_fvg_count=0;
      committed_filled_fvg_count=0;
      committed_invalidated_fvg_count=0;
      committed_expired_fvg_count=0;
      latest_fvg_id=0;
      latest_fvg_fingerprint="";

      market_context_snapshot_committed=false;
      premium_discount_committed=false;
      previous_daily_levels_committed=false;
      previous_weekly_levels_committed=false;
      previous_monthly_levels_committed=false;
      committed_context_fingerprint="";

      final_stage=FTS_CLOSED_BAR_STAGE_NONE;
      snapshot_committed=false;
      analysis_committed=false;
      visualization_committed=false;
      diagnostics_committed=false;
      entry_candidate_committed=false;
      risk_request_committed=false;
      duplicate_commit=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      immutable=false;
      valid=false;
      snapshot_fingerprint="";
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || schema_version!=FTS_CLOSED_BAR_SCHEMA_VERSION ||
         commit_id==0 || cycle_id==0 || snapshot_generation==0 ||
         StringLen(symbol)==0 ||
         primary_timeframe==PERIOD_CURRENT ||
         closed_bar_time<=0 || commit_time<=0 ||
         completed_stage_count<=0 ||
         required_stage_count<=0 ||
         completed_stage_count<required_stage_count ||
         final_stage==FTS_CLOSED_BAR_STAGE_NONE ||
         StringLen(snapshot_fingerprint)==0 ||
         committed_structure_event_count<0 ||
         (committed_structure_event_count>0 &&
          (latest_structure_event_id==0 ||
           StringLen(latest_structure_event_fingerprint)==0)) ||
         committed_liquidity_event_count<0 ||
         committed_active_liquidity_pool_count<0 ||
         committed_equal_high_count<0 ||
         committed_equal_low_count<0 ||
         committed_liquidity_invalidation_count<0 ||
         committed_liquidity_invalidation_count>
            committed_liquidity_event_count ||
         (committed_liquidity_event_count>0 &&
          (latest_liquidity_event_id==0 ||
           StringLen(latest_liquidity_event_fingerprint)==0)) ||
         !liquidity_snapshot_committed ||
         committed_order_block_event_count<0 ||
         committed_active_order_block_count<0 ||
         committed_bullish_order_block_count<0 ||
         committed_bearish_order_block_count<0 ||
         committed_mitigated_order_block_count<0 ||
         committed_invalidated_order_block_count<0 ||
         committed_consumed_order_block_count<0 ||
         (committed_order_block_event_count>0 &&
          (latest_order_block_event_id==0 ||
           StringLen(latest_order_block_event_fingerprint)==0)) ||
         !order_block_snapshot_committed ||
         committed_bullish_fvg_count<0 ||
         committed_bearish_fvg_count<0 ||
         committed_active_fvg_count<0 ||
         committed_partial_fvg_count<0 ||
         committed_filled_fvg_count<0 ||
         committed_invalidated_fvg_count<0 ||
         committed_expired_fvg_count<0 ||
         (committed_active_fvg_count>0 &&
          (latest_fvg_id==0 ||
           StringLen(latest_fvg_fingerprint)==0)) ||
         !market_context_snapshot_committed ||
         StringLen(committed_context_fingerprint)==0)
        {
         validation_error="Closed-bar commit receipt identity is invalid.";
         return(false);
        }

      if(!snapshot_committed ||
         !analysis_committed ||
         !diagnostics_committed ||
         duplicate_commit ||
         broker_operation_performed ||
         trading_authority_enabled ||
         !immutable)
        {
         validation_error="Closed-bar commit receipt state is invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Runtime operation result.                                        |
//+------------------------------------------------------------------+
struct SFTSClosedBarRuntimeResult
  {
   int schema_version;
   ulong operation_id;
   ulong cycle_id;
   ENUM_FTS_CLOSED_BAR_STATE state;
   ENUM_FTS_CLOSED_BAR_ISSUE issue;
   ENUM_FTS_CLOSED_BAR_STAGE failure_stage;
   datetime operation_time;

   bool accepted;
   bool pending_cycle_created;
   bool snapshot_captured;
   bool processing_complete;
   bool commit_ready;
   bool cycle_committed;
   bool duplicate_suppressed;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool valid;

   string message;
   string error_message;

   SFTSClosedBarIdentity identity;
   SFTSClosedBarSnapshotManifest snapshot_manifest;
   SFTSClosedBarCommitReceipt commit_receipt;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_CLOSED_BAR_SCHEMA_VERSION;
      operation_id=0;
      cycle_id=0;
      state=FTS_CLOSED_BAR_STATE_CREATED;
      issue=FTS_CLOSED_BAR_ISSUE_NONE;
      failure_stage=FTS_CLOSED_BAR_STAGE_NONE;
      operation_time=0;
      accepted=false;
      pending_cycle_created=false;
      snapshot_captured=false;
      processing_complete=false;
      commit_ready=false;
      cycle_committed=false;
      duplicate_suppressed=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      valid=false;
      message="";
      error_message="";
      identity.Reset();
      snapshot_manifest.Reset();
      commit_receipt.Reset();
      operation_result.Reset();
     }

   bool IsCommitted() const
     {
      return(valid && accepted && cycle_committed &&
             !duplicate_suppressed &&
             !broker_operation_performed &&
             !trading_authority_enabled &&
             state==FTS_CLOSED_BAR_STATE_COMMITTED &&
             issue==FTS_CLOSED_BAR_ISSUE_NONE);
     }
  };

//+------------------------------------------------------------------+
//| Closed-bar runtime coordinator.                                  |
//+------------------------------------------------------------------+
class CFTSClosedBarRuntimeCoordinator
  {
private:
   SFTSClosedBarRuntimePolicy m_policy;
   ENUM_FTS_CLOSED_BAR_STATE m_state;

   ulong m_runtime_id;
   ulong m_next_operation_id;
   ulong m_next_cycle_id;
   ulong m_next_snapshot_generation;
   ulong m_next_commit_id;

   SFTSClosedBarIdentity m_pending_identity;
   SFTSClosedBarSnapshotManifest m_snapshot_manifest;
   SFTSClosedBarEngineStageResult m_stages[FTS_CLOSED_BAR_MAX_STAGES];
   SFTSClosedBarCommitReceipt m_last_commit;

   datetime m_last_committed_bar_time;
   ulong m_last_committed_cycle_id;
   ulong m_last_committed_snapshot_generation;

   int m_last_completed_stage_index;
   int m_completed_stage_count;
   int m_required_stage_count;
   int m_warning_count;
   int m_pending_structure_event_count;
   ulong m_pending_latest_structure_event_id;
   string m_pending_latest_structure_event_fingerprint;

   int m_pending_liquidity_event_count;
   int m_pending_active_liquidity_pool_count;
   int m_pending_equal_high_count;
   int m_pending_equal_low_count;
   int m_pending_liquidity_invalidation_count;
   ulong m_pending_latest_liquidity_event_id;
   string m_pending_latest_liquidity_event_fingerprint;
   bool m_pending_liquidity_snapshot_available;

   int m_pending_order_block_event_count;
   int m_pending_active_order_block_count;
   int m_pending_bullish_order_block_count;
   int m_pending_bearish_order_block_count;
   int m_pending_mitigated_order_block_count;
   int m_pending_invalidated_order_block_count;
   int m_pending_consumed_order_block_count;
   ulong m_pending_latest_order_block_event_id;
   string m_pending_latest_order_block_event_fingerprint;
   bool m_pending_order_block_snapshot_available;

   int m_pending_bullish_fvg_count;
   int m_pending_bearish_fvg_count;
   int m_pending_active_fvg_count;
   int m_pending_partial_fvg_count;
   int m_pending_filled_fvg_count;
   int m_pending_invalidated_fvg_count;
   int m_pending_expired_fvg_count;
   ulong m_pending_latest_fvg_id;
   string m_pending_latest_fvg_fingerprint;

   bool m_pending_market_context_snapshot_available;
   bool m_pending_premium_discount_available;
   bool m_pending_previous_daily_available;
   bool m_pending_previous_weekly_available;
   bool m_pending_previous_monthly_available;
   string m_pending_context_fingerprint;

   bool m_configured;
   bool m_initialized;
   bool m_pending;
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

   ulong NextCycleId()
     {
      if(m_next_cycle_id==0)
         m_next_cycle_id=1;

      const ulong value=m_next_cycle_id;
      m_next_cycle_id++;

      if(m_next_cycle_id==0)
         m_next_cycle_id=1;

      return(value);
     }

   ulong NextSnapshotGeneration()
     {
      if(m_next_snapshot_generation==0)
         m_next_snapshot_generation=1;

      const ulong value=m_next_snapshot_generation;
      m_next_snapshot_generation++;

      if(m_next_snapshot_generation==0)
         m_next_snapshot_generation=1;

      return(value);
     }

   ulong NextCommitId()
     {
      if(m_next_commit_id==0)
         m_next_commit_id=1;

      const ulong value=m_next_commit_id;
      m_next_commit_id++;

      if(m_next_commit_id==0)
         m_next_commit_id=1;

      return(value);
     }

   int StageIndex(const ENUM_FTS_CLOSED_BAR_STAGE stage) const
     {
      const int index=(int)stage;

      if(index<0 || index>=FTS_CLOSED_BAR_MAX_STAGES)
         return(-1);

      return(index);
     }

   bool IsRequiredStage(const ENUM_FTS_CLOSED_BAR_STAGE stage) const
     {
      switch(stage)
        {
         case FTS_CLOSED_BAR_STAGE_MARKET_DATA:
         case FTS_CLOSED_BAR_STAGE_TIMEFRAME_SYNC:
         case FTS_CLOSED_BAR_STAGE_INDICATORS:
         case FTS_CLOSED_BAR_STAGE_MARKET_STRUCTURE:
         case FTS_CLOSED_BAR_STAGE_LIQUIDITY:
         case FTS_CLOSED_BAR_STAGE_ORDER_BLOCKS:
         case FTS_CLOSED_BAR_STAGE_CONTEXT_ZONES:
         case FTS_CLOSED_BAR_STAGE_CONFIRMATION:
         case FTS_CLOSED_BAR_STAGE_ENTRY:
         case FTS_CLOSED_BAR_STAGE_RISK_REQUEST:
         case FTS_CLOSED_BAR_STAGE_DIAGNOSTICS:
            return(true);

         case FTS_CLOSED_BAR_STAGE_VISUALIZATION:
            return(false);

         default:
            return(false);
        }
     }

   ENUM_FTS_CLOSED_BAR_STAGE PreviousRequiredStage(
      const ENUM_FTS_CLOSED_BAR_STAGE stage) const
     {
      switch(stage)
        {
         case FTS_CLOSED_BAR_STAGE_MARKET_DATA:
            return(FTS_CLOSED_BAR_STAGE_NONE);
         case FTS_CLOSED_BAR_STAGE_TIMEFRAME_SYNC:
            return(FTS_CLOSED_BAR_STAGE_MARKET_DATA);
         case FTS_CLOSED_BAR_STAGE_INDICATORS:
            return(FTS_CLOSED_BAR_STAGE_TIMEFRAME_SYNC);
         case FTS_CLOSED_BAR_STAGE_MARKET_STRUCTURE:
            return(FTS_CLOSED_BAR_STAGE_INDICATORS);
         case FTS_CLOSED_BAR_STAGE_LIQUIDITY:
            return(FTS_CLOSED_BAR_STAGE_MARKET_STRUCTURE);
         case FTS_CLOSED_BAR_STAGE_ORDER_BLOCKS:
            return(FTS_CLOSED_BAR_STAGE_LIQUIDITY);
         case FTS_CLOSED_BAR_STAGE_CONTEXT_ZONES:
            return(FTS_CLOSED_BAR_STAGE_ORDER_BLOCKS);
         case FTS_CLOSED_BAR_STAGE_CONFIRMATION:
            return(FTS_CLOSED_BAR_STAGE_CONTEXT_ZONES);
         case FTS_CLOSED_BAR_STAGE_ENTRY:
            return(FTS_CLOSED_BAR_STAGE_CONFIRMATION);
         case FTS_CLOSED_BAR_STAGE_RISK_REQUEST:
            return(FTS_CLOSED_BAR_STAGE_ENTRY);
         case FTS_CLOSED_BAR_STAGE_VISUALIZATION:
            return(FTS_CLOSED_BAR_STAGE_RISK_REQUEST);
         case FTS_CLOSED_BAR_STAGE_DIAGNOSTICS:
            return(FTS_CLOSED_BAR_STAGE_RISK_REQUEST);
         default:
            return(FTS_CLOSED_BAR_STAGE_NONE);
        }
     }

   void ClearActiveCycle()
     {
      m_pending_identity.Reset();
      m_snapshot_manifest.Reset();

      for(int index=0;index<FTS_CLOSED_BAR_MAX_STAGES;index++)
         m_stages[index].Reset();

      m_last_completed_stage_index=0;
      m_completed_stage_count=0;
      m_required_stage_count=0;
      m_warning_count=0;
      m_pending_structure_event_count=0;
      m_pending_latest_structure_event_id=0;
      m_pending_latest_structure_event_fingerprint="";

      m_pending_liquidity_event_count=0;
      m_pending_active_liquidity_pool_count=0;
      m_pending_equal_high_count=0;
      m_pending_equal_low_count=0;
      m_pending_liquidity_invalidation_count=0;
      m_pending_latest_liquidity_event_id=0;
      m_pending_latest_liquidity_event_fingerprint="";
      m_pending_liquidity_snapshot_available=false;

      m_pending_order_block_event_count=0;
      m_pending_active_order_block_count=0;
      m_pending_bullish_order_block_count=0;
      m_pending_bearish_order_block_count=0;
      m_pending_mitigated_order_block_count=0;
      m_pending_invalidated_order_block_count=0;
      m_pending_consumed_order_block_count=0;
      m_pending_latest_order_block_event_id=0;
      m_pending_latest_order_block_event_fingerprint="";
      m_pending_order_block_snapshot_available=false;

      m_pending_bullish_fvg_count=0;
      m_pending_bearish_fvg_count=0;
      m_pending_active_fvg_count=0;
      m_pending_partial_fvg_count=0;
      m_pending_filled_fvg_count=0;
      m_pending_invalidated_fvg_count=0;
      m_pending_expired_fvg_count=0;
      m_pending_latest_fvg_id=0;
      m_pending_latest_fvg_fingerprint="";

      m_pending_market_context_snapshot_available=false;
      m_pending_premium_discount_available=false;
      m_pending_previous_daily_available=false;
      m_pending_previous_weekly_available=false;
      m_pending_previous_monthly_available=false;
      m_pending_context_fingerprint="";

      m_pending=false;
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_CLOSED_BAR_ISSUE issue,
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
            m_pending_identity.cycle_id,
            m_pending_identity.snapshot_generation,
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
         m_pending_identity.cycle_id,
         m_pending_identity.snapshot_generation,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         operation_time,
         0,
         (int)issue,
         "closed_bar_runtime",
         message,
         operation_result,
         local_error);

      if(!built)
         error_message=local_error;

      return(built);
     }

   bool Reject(const datetime operation_time,
               const ENUM_FTS_CLOSED_BAR_ISSUE issue,
               const ENUM_FTS_CLOSED_BAR_STAGE failure_stage,
               const string message,
               SFTSClosedBarRuntimeResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_CLOSED_BAR_STATE_REJECTED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_pending_identity.cycle_id;
      result.state=FTS_CLOSED_BAR_STATE_REJECTED;
      result.issue=issue;
      result.failure_stage=failure_stage;
      result.operation_time=(operation_time>0 ? operation_time : TimeLocal());
      result.accepted=false;
      result.message=message;
      result.error_message=FTSClosedBarIssueToString(issue);
      result.identity=m_pending_identity;
      result.snapshot_manifest=m_snapshot_manifest;
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,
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

   bool CycleTimedOut(const datetime now) const
     {
      if(!m_pending || m_pending_identity.pending_time<=0 || now<=0)
         return(false);

      if(now<m_pending_identity.pending_time)
         return(true);

      return((ulong)(now-m_pending_identity.pending_time)>
             (ulong)m_policy.maximum_cycle_duration_seconds);
     }

public:
   CFTSClosedBarRuntimeCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_state=FTS_CLOSED_BAR_STATE_CREATED;
      m_runtime_id=0;
      m_next_operation_id=1;
      m_next_cycle_id=1;
      m_next_snapshot_generation=1;
      m_next_commit_id=1;
      m_last_commit.Reset();
      m_last_committed_bar_time=0;
      m_last_committed_cycle_id=0;
      m_last_committed_snapshot_generation=0;
      m_configured=false;
      m_initialized=false;
      m_pending=false;
      m_invalidated=false;
      ClearActiveCycle();
     }

   bool Configure(const SFTSClosedBarRuntimePolicy &policy,
                  string &error_message)
     {
      error_message="";
      string validation_error="";

      if(!policy.Validate(validation_error))
        {
         m_state=FTS_CLOSED_BAR_STATE_FAILED;
         error_message=validation_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;
      m_initialized=false;
      m_invalidated=false;
      m_state=FTS_CLOSED_BAR_STATE_CONFIGURED;
      return(true);
     }

   bool Initialize(const ulong runtime_id,
                   const datetime initialization_time,
                   SFTSClosedBarRuntimeResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(initialization_time,
                       FTS_CLOSED_BAR_ISSUE_NOT_CONFIGURED,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Closed-bar runtime coordinator is not configured.",
                       result,
                       error_message));

      if(runtime_id==0 || initialization_time<=0)
         return(Reject(initialization_time,
                       FTS_CLOSED_BAR_ISSUE_INVALID_STATE,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Closed-bar runtime initialization identity is invalid.",
                       result,
                       error_message));

      m_runtime_id=runtime_id;
      m_initialized=true;
      m_invalidated=false;
      m_state=FTS_CLOSED_BAR_STATE_IDLE;

      result.operation_id=NextOperationId();
      result.state=FTS_CLOSED_BAR_STATE_IDLE;
      result.issue=FTS_CLOSED_BAR_ISSUE_NONE;
      result.operation_time=initialization_time;
      result.accepted=true;
      result.message="Closed-bar runtime coordinator initialized.";
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,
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

   bool DetectPendingCycle(const datetime closed_bar_time,
                           const datetime detection_time,
                           bool &pending_detected,
                           SFTSClosedBarRuntimeResult &result,
                           string &error_message)
     {
      result.Reset();
      error_message="";
      pending_detected=false;

      if(!m_configured)
         return(Reject(detection_time,
                       FTS_CLOSED_BAR_ISSUE_NOT_CONFIGURED,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Closed-bar runtime coordinator is not configured.",
                       result,
                       error_message));

      if(!m_initialized || m_invalidated)
         return(Reject(detection_time,
                       FTS_CLOSED_BAR_ISSUE_NOT_INITIALIZED,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Closed-bar runtime coordinator is not initialized.",
                       result,
                       error_message));

      if(closed_bar_time<=0 || detection_time<=0 ||
         closed_bar_time>=detection_time)
         return(Reject(detection_time,
                       FTS_CLOSED_BAR_ISSUE_INVALID_CLOSED_BAR,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Closed-bar time is invalid or not confirmed closed.",
                       result,
                       error_message));

      if((ulong)(detection_time-closed_bar_time)>
         (ulong)m_policy.maximum_bar_age_seconds)
         return(Reject(detection_time,
                       FTS_CLOSED_BAR_ISSUE_STALE_BAR,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Closed bar is older than the configured runtime policy.",
                       result,
                       error_message));

      if(m_pending)
        {
         if(m_pending_identity.closed_bar_time==closed_bar_time)
           {
            pending_detected=false;

            result.operation_id=NextOperationId();
            result.cycle_id=m_pending_identity.cycle_id;
            result.state=m_state;
            result.issue=FTS_CLOSED_BAR_ISSUE_DUPLICATE_PENDING_CYCLE;
            result.operation_time=detection_time;
            result.accepted=true;
            result.duplicate_suppressed=true;
            result.identity=m_pending_identity;
            result.message="Duplicate pending-cycle detection suppressed.";
            result.broker_operation_performed=false;
            result.trading_authority_enabled=false;

            if(!BuildOperation(result.operation_id,
                               true,
                               result.issue,
                               detection_time,
                               result.message,
                               result.operation_result,
                               error_message))
               return(false);

            result.valid=true;
            return(true);
           }

         return(Reject(detection_time,
                       FTS_CLOSED_BAR_ISSUE_DUPLICATE_PENDING_CYCLE,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Another unresolved closed-bar cycle is already pending.",
                       result,
                       error_message));
        }

      if(closed_bar_time<=m_last_committed_bar_time)
        {
         pending_detected=false;

         result.operation_id=NextOperationId();
         result.cycle_id=m_last_committed_cycle_id;
         result.state=FTS_CLOSED_BAR_STATE_COMMITTED;
         result.issue=FTS_CLOSED_BAR_ISSUE_DUPLICATE_COMMIT;
         result.operation_time=detection_time;
         result.accepted=true;
         result.duplicate_suppressed=true;
         result.commit_receipt=m_last_commit;
         result.message="Closed bar was already committed.";
         result.broker_operation_performed=false;
         result.trading_authority_enabled=false;

         if(!BuildOperation(result.operation_id,
                            true,
                            result.issue,
                            detection_time,
                            result.message,
                            result.operation_result,
                            error_message))
            return(false);

         result.valid=true;
         return(true);
        }

      pending_detected=true;
      result.operation_id=NextOperationId();
      result.state=FTS_CLOSED_BAR_STATE_IDLE;
      result.issue=FTS_CLOSED_BAR_ISSUE_NONE;
      result.operation_time=detection_time;
      result.accepted=true;
      result.message="New confirmed closed bar detected.";
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,
                         true,
                         result.issue,
                         detection_time,
                         result.message,
                         result.operation_result,
                         error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool BeginPendingCycle(const datetime closed_bar_time,
                          const datetime pending_time,
                          SFTSClosedBarRuntimeResult &result,
                          string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_initialized || m_invalidated)
         return(Reject(pending_time,
                       FTS_CLOSED_BAR_ISSUE_NOT_INITIALIZED,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Closed-bar runtime is unavailable.",
                       result,
                       error_message));

      if(m_pending)
         return(Reject(pending_time,
                       FTS_CLOSED_BAR_ISSUE_DUPLICATE_PENDING_CYCLE,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "A closed-bar cycle is already pending.",
                       result,
                       error_message));

      if(closed_bar_time<=0 || pending_time<=0 ||
         closed_bar_time>=pending_time ||
         closed_bar_time<=m_last_committed_bar_time)
         return(Reject(pending_time,
                       FTS_CLOSED_BAR_ISSUE_INVALID_CLOSED_BAR,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Pending cycle references an invalid closed bar.",
                       result,
                       error_message));

      ClearActiveCycle();

      m_pending_identity.cycle_id=NextCycleId();
      m_pending_identity.snapshot_generation=NextSnapshotGeneration();
      m_pending_identity.symbol=m_policy.symbol;
      m_pending_identity.primary_timeframe=m_policy.primary_timeframe;
      m_pending_identity.closed_bar_time=closed_bar_time;
      m_pending_identity.pending_time=pending_time;
      m_pending_identity.bar_confirmed_closed=true;
      m_pending_identity.valid=true;

      string identity_error="";
      if(!m_pending_identity.Validate(identity_error))
         return(Reject(pending_time,
                       FTS_CLOSED_BAR_ISSUE_INTERNAL_FAILURE,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       identity_error,
                       result,
                       error_message));

      m_pending=true;
      m_state=FTS_CLOSED_BAR_STATE_PENDING;

      result.operation_id=NextOperationId();
      result.cycle_id=m_pending_identity.cycle_id;
      result.state=m_state;
      result.issue=FTS_CLOSED_BAR_ISSUE_NONE;
      result.operation_time=pending_time;
      result.accepted=true;
      result.pending_cycle_created=true;
      result.identity=m_pending_identity;
      result.message="Closed-bar analysis cycle entered pending state.";
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,
                         true,
                         result.issue,
                         pending_time,
                         result.message,
                         result.operation_result,
                         error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool CaptureSnapshots(const SFTSClosedBarSnapshotManifest &manifest,
                         const datetime capture_completion_time,
                         SFTSClosedBarRuntimeResult &result,
                         string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_pending || m_state!=FTS_CLOSED_BAR_STATE_PENDING)
         return(Reject(capture_completion_time,
                       FTS_CLOSED_BAR_ISSUE_INVALID_STATE,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Snapshot capture requires a pending cycle.",
                       result,
                       error_message));

      if(CycleTimedOut(capture_completion_time))
         return(Reject(capture_completion_time,
                       FTS_CLOSED_BAR_ISSUE_CYCLE_TIMEOUT,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Closed-bar cycle timed out before snapshot capture.",
                       result,
                       error_message));

      string manifest_error="";
      if(!manifest.Validate(manifest_error))
         return(Reject(capture_completion_time,
                       FTS_CLOSED_BAR_ISSUE_SNAPSHOT_INCOMPLETE,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       manifest_error,
                       result,
                       error_message));

      if(manifest.cycle_id!=m_pending_identity.cycle_id)
         return(Reject(capture_completion_time,
                       FTS_CLOSED_BAR_ISSUE_STAGE_CYCLE_MISMATCH,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Snapshot manifest references another cycle.",
                       result,
                       error_message));

      if(manifest.snapshot_generation!=
         m_pending_identity.snapshot_generation)
         return(Reject(capture_completion_time,
                       FTS_CLOSED_BAR_ISSUE_SNAPSHOT_GENERATION_MISMATCH,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Snapshot manifest generation differs from the pending cycle.",
                       result,
                       error_message));

      if(manifest.symbol!=m_pending_identity.symbol ||
         manifest.primary_timeframe!=
         m_pending_identity.primary_timeframe ||
         manifest.primary_closed_bar_time!=
         m_pending_identity.closed_bar_time)
         return(Reject(capture_completion_time,
                       FTS_CLOSED_BAR_ISSUE_SNAPSHOT_BAR_MISMATCH,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Snapshot manifest does not match the pending closed bar.",
                       result,
                       error_message));

      if(m_policy.require_secondary_timeframe_sync &&
         !manifest.required_timeframes_synchronized)
         return(Reject(capture_completion_time,
                       FTS_CLOSED_BAR_ISSUE_REQUIRED_TIMEFRAME_STALE,
                       FTS_CLOSED_BAR_STAGE_TIMEFRAME_SYNC,
                       "A required timeframe snapshot is stale or unavailable.",
                       result,
                       error_message));

      m_snapshot_manifest=manifest;
      m_state=FTS_CLOSED_BAR_STATE_SNAPSHOT_CAPTURED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_pending_identity.cycle_id;
      result.state=m_state;
      result.issue=FTS_CLOSED_BAR_ISSUE_NONE;
      result.operation_time=capture_completion_time;
      result.accepted=true;
      result.snapshot_captured=true;
      result.identity=m_pending_identity;
      result.snapshot_manifest=m_snapshot_manifest;
      result.message="Immutable closed-bar snapshot manifest captured.";
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,
                         true,
                         result.issue,
                         capture_completion_time,
                         result.message,
                         result.operation_result,
                         error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool MarkStageCompleted(
      const SFTSClosedBarEngineStageResult &stage_result,
      SFTSClosedBarRuntimeResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_pending ||
         (m_state!=FTS_CLOSED_BAR_STATE_SNAPSHOT_CAPTURED &&
          m_state!=FTS_CLOSED_BAR_STATE_PROCESSING))
         return(Reject(stage_result.completion_time,
                       FTS_CLOSED_BAR_ISSUE_INVALID_STATE,
                       stage_result.stage,
                       "Engine-stage completion requires captured snapshots.",
                       result,
                       error_message));

      if(CycleTimedOut(stage_result.completion_time))
         return(Reject(stage_result.completion_time,
                       FTS_CLOSED_BAR_ISSUE_CYCLE_TIMEOUT,
                       stage_result.stage,
                       "Closed-bar cycle timed out during engine processing.",
                       result,
                       error_message));

      const int stage_index=StageIndex(stage_result.stage);
      if(stage_index<=0)
         return(Reject(stage_result.completion_time,
                       FTS_CLOSED_BAR_ISSUE_STAGE_ORDER_VIOLATION,
                       stage_result.stage,
                       "Engine-stage identifier is invalid.",
                       result,
                       error_message));

      if(stage_result.cycle_id!=m_pending_identity.cycle_id)
         return(Reject(stage_result.completion_time,
                       FTS_CLOSED_BAR_ISSUE_STAGE_CYCLE_MISMATCH,
                       stage_result.stage,
                       "Engine-stage output references another analysis cycle.",
                       result,
                       error_message));

      if(stage_result.snapshot_generation!=
         m_pending_identity.snapshot_generation)
         return(Reject(stage_result.completion_time,
                       FTS_CLOSED_BAR_ISSUE_STAGE_SNAPSHOT_MISMATCH,
                       stage_result.stage,
                       "Engine-stage output references another snapshot generation.",
                       result,
                       error_message));

      if(stage_result.closed_bar_time!=
         m_pending_identity.closed_bar_time)
         return(Reject(stage_result.completion_time,
                       FTS_CLOSED_BAR_ISSUE_STAGE_BAR_MISMATCH,
                       stage_result.stage,
                       "Engine-stage output references another closed bar.",
                       result,
                       error_message));

      if(m_stages[stage_index].completed)
         return(Reject(stage_result.completion_time,
                       FTS_CLOSED_BAR_ISSUE_STAGE_ORDER_VIOLATION,
                       stage_result.stage,
                       "Engine stage was already completed for this cycle.",
                       result,
                       error_message));

      if(m_policy.require_strict_stage_order)
        {
         const ENUM_FTS_CLOSED_BAR_STAGE previous=
            PreviousRequiredStage(stage_result.stage);

         if(previous!=FTS_CLOSED_BAR_STAGE_NONE)
           {
            const int previous_index=StageIndex(previous);

            if(previous_index<=0 ||
               !m_stages[previous_index].completed ||
               !m_stages[previous_index].output_valid ||
               !m_stages[previous_index].output_fresh)
               return(Reject(stage_result.completion_time,
                             FTS_CLOSED_BAR_ISSUE_STAGE_DEPENDENCY_FAILED,
                             stage_result.stage,
                             "Required upstream engine stage is incomplete.",
                             result,
                             error_message));
           }
        }

      string stage_error="";
      if(!stage_result.Validate(stage_error))
        {
         ENUM_FTS_CLOSED_BAR_ISSUE issue=
            stage_result.fatal ?
            FTS_CLOSED_BAR_ISSUE_FATAL_STAGE_FAILURE :
            (!stage_result.output_fresh ?
             FTS_CLOSED_BAR_ISSUE_STAGE_OUTPUT_STALE :
             FTS_CLOSED_BAR_ISSUE_STAGE_OUTPUT_INVALID);

         return(Reject(stage_result.completion_time,
                       issue,
                       stage_result.stage,
                       stage_error,
                       result,
                       error_message));
        }

      m_stages[stage_index]=stage_result;
      m_last_completed_stage_index=stage_index;
      m_completed_stage_count++;

      if(stage_result.required)
         m_required_stage_count++;

      if(stage_result.warning)
         m_warning_count++;

      m_state=FTS_CLOSED_BAR_STATE_PROCESSING;

      result.operation_id=NextOperationId();
      result.cycle_id=m_pending_identity.cycle_id;
      result.state=m_state;
      result.issue=FTS_CLOSED_BAR_ISSUE_NONE;
      result.operation_time=stage_result.completion_time;
      result.accepted=true;
      result.identity=m_pending_identity;
      result.snapshot_manifest=m_snapshot_manifest;
      result.message=StringFormat(
         "Closed-bar stage %s completed.",
         FTSClosedBarStageToString(stage_result.stage));
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,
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

   bool PrepareCommit(const datetime validation_time,
                      SFTSClosedBarRuntimeResult &result,
                      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_pending || m_state!=FTS_CLOSED_BAR_STATE_PROCESSING)
         return(Reject(validation_time,
                       FTS_CLOSED_BAR_ISSUE_INVALID_STATE,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Commit preparation requires completed engine processing.",
                       result,
                       error_message));

      if(CycleTimedOut(validation_time))
         return(Reject(validation_time,
                       FTS_CLOSED_BAR_ISSUE_CYCLE_TIMEOUT,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Closed-bar cycle timed out before validation.",
                       result,
                       error_message));

      const ENUM_FTS_CLOSED_BAR_STAGE mandatory_stages[]=
        {
         FTS_CLOSED_BAR_STAGE_MARKET_DATA,
         FTS_CLOSED_BAR_STAGE_TIMEFRAME_SYNC,
         FTS_CLOSED_BAR_STAGE_INDICATORS,
         FTS_CLOSED_BAR_STAGE_MARKET_STRUCTURE,
         FTS_CLOSED_BAR_STAGE_LIQUIDITY,
         FTS_CLOSED_BAR_STAGE_ORDER_BLOCKS,
         FTS_CLOSED_BAR_STAGE_CONTEXT_ZONES,
         FTS_CLOSED_BAR_STAGE_CONFIRMATION,
         FTS_CLOSED_BAR_STAGE_ENTRY,
         FTS_CLOSED_BAR_STAGE_RISK_REQUEST,
         FTS_CLOSED_BAR_STAGE_DIAGNOSTICS
        };

      for(int index=0;index<ArraySize(mandatory_stages);index++)
        {
         const int stage_index=StageIndex(mandatory_stages[index]);

         if(stage_index<=0 ||
            !m_stages[stage_index].completed ||
            !m_stages[stage_index].dependency_complete ||
            !m_stages[stage_index].output_valid ||
            !m_stages[stage_index].output_fresh)
            return(Reject(validation_time,
                          FTS_CLOSED_BAR_ISSUE_REQUIRED_STAGE_MISSING,
                          mandatory_stages[index],
                          StringFormat(
                             "Required stage %s is not commit-ready.",
                             FTSClosedBarStageToString(
                                mandatory_stages[index])),
                          result,
                          error_message));

         if(m_stages[stage_index].cycle_id!=
               m_pending_identity.cycle_id ||
            m_stages[stage_index].snapshot_generation!=
               m_pending_identity.snapshot_generation ||
            m_stages[stage_index].closed_bar_time!=
               m_pending_identity.closed_bar_time)
            return(Reject(validation_time,
                          FTS_CLOSED_BAR_ISSUE_CROSS_ENGINE_VALIDATION_FAILED,
                          mandatory_stages[index],
                          "Cross-engine cycle, generation, or closed-bar identity differs.",
                          result,
                          error_message));

         if(m_stages[stage_index].fatal)
            return(Reject(validation_time,
                          FTS_CLOSED_BAR_ISSUE_FATAL_STAGE_FAILURE,
                          mandatory_stages[index],
                          "A required engine stage reported a fatal result.",
                          result,
                          error_message));
        }

      const int confirmation_index=
         StageIndex(FTS_CLOSED_BAR_STAGE_CONFIRMATION);
      const int entry_index=
         StageIndex(FTS_CLOSED_BAR_STAGE_ENTRY);
      const int risk_index=
         StageIndex(FTS_CLOSED_BAR_STAGE_RISK_REQUEST);

      if(m_stages[entry_index].completion_time<
            m_stages[confirmation_index].completion_time ||
         m_stages[risk_index].completion_time<
            m_stages[entry_index].completion_time)
         return(Reject(validation_time,
                       FTS_CLOSED_BAR_ISSUE_STAGE_ORDER_VIOLATION,
                       FTS_CLOSED_BAR_STAGE_RISK_REQUEST,
                       "Confirmation, Entry, and Risk-request completion order is invalid.",
                       result,
                       error_message));

      m_state=FTS_CLOSED_BAR_STATE_VALIDATED;
      m_state=FTS_CLOSED_BAR_STATE_COMMIT_READY;

      result.operation_id=NextOperationId();
      result.cycle_id=m_pending_identity.cycle_id;
      result.state=m_state;
      result.issue=FTS_CLOSED_BAR_ISSUE_NONE;
      result.operation_time=validation_time;
      result.accepted=true;
      result.processing_complete=true;
      result.commit_ready=true;
      result.identity=m_pending_identity;
      result.snapshot_manifest=m_snapshot_manifest;
      result.message="Closed-bar cycle passed cross-engine validation and is commit-ready.";
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,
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

   bool CommitCycle(const datetime commit_time,
                    const bool entry_candidate_committed,
                    const bool risk_request_committed,
                    const bool visualization_committed,
                    SFTSClosedBarRuntimeResult &result,
                    string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_pending || m_state!=FTS_CLOSED_BAR_STATE_COMMIT_READY)
         return(Reject(commit_time,
                       FTS_CLOSED_BAR_ISSUE_COMMIT_NOT_READY,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Closed-bar cycle is not ready for commit.",
                       result,
                       error_message));

      if(m_pending_identity.closed_bar_time<=m_last_committed_bar_time ||
         m_pending_identity.cycle_id==m_last_committed_cycle_id)
        {
         result.operation_id=NextOperationId();
         result.cycle_id=m_pending_identity.cycle_id;
         result.state=FTS_CLOSED_BAR_STATE_COMMITTED;
         result.issue=FTS_CLOSED_BAR_ISSUE_DUPLICATE_COMMIT;
         result.operation_time=commit_time;
         result.accepted=true;
         result.duplicate_suppressed=true;
         result.commit_receipt=m_last_commit;
         result.message="Duplicate closed-bar commit suppressed.";
         result.broker_operation_performed=false;
         result.trading_authority_enabled=false;

         if(!BuildOperation(result.operation_id,
                            true,
                            result.issue,
                            commit_time,
                            result.message,
                            result.operation_result,
                            error_message))
            return(false);

         result.valid=true;
         return(true);
        }

      SFTSClosedBarCommitReceipt receipt;
      receipt.Reset();
      receipt.commit_id=NextCommitId();
      receipt.cycle_id=m_pending_identity.cycle_id;
      receipt.snapshot_generation=
         m_pending_identity.snapshot_generation;
      receipt.symbol=m_pending_identity.symbol;
      receipt.primary_timeframe=
         m_pending_identity.primary_timeframe;
      receipt.closed_bar_time=
         m_pending_identity.closed_bar_time;
      receipt.commit_time=commit_time;
      receipt.completed_stage_count=m_completed_stage_count;
      receipt.required_stage_count=m_required_stage_count;
      receipt.warning_count=m_warning_count;
      receipt.committed_structure_event_count=
         m_pending_structure_event_count;
      receipt.latest_structure_event_id=
         m_pending_latest_structure_event_id;
      receipt.latest_structure_event_fingerprint=
         m_pending_latest_structure_event_fingerprint;

      receipt.committed_liquidity_event_count=
         m_pending_liquidity_event_count;
      receipt.committed_active_liquidity_pool_count=
         m_pending_active_liquidity_pool_count;
      receipt.committed_equal_high_count=
         m_pending_equal_high_count;
      receipt.committed_equal_low_count=
         m_pending_equal_low_count;
      receipt.committed_liquidity_invalidation_count=
         m_pending_liquidity_invalidation_count;
      receipt.latest_liquidity_event_id=
         m_pending_latest_liquidity_event_id;
      receipt.latest_liquidity_event_fingerprint=
         m_pending_latest_liquidity_event_fingerprint;
      receipt.liquidity_snapshot_committed=
         m_pending_liquidity_snapshot_available;

      receipt.committed_order_block_event_count=
         m_pending_order_block_event_count;
      receipt.committed_active_order_block_count=
         m_pending_active_order_block_count;
      receipt.committed_bullish_order_block_count=
         m_pending_bullish_order_block_count;
      receipt.committed_bearish_order_block_count=
         m_pending_bearish_order_block_count;
      receipt.committed_mitigated_order_block_count=
         m_pending_mitigated_order_block_count;
      receipt.committed_invalidated_order_block_count=
         m_pending_invalidated_order_block_count;
      receipt.committed_consumed_order_block_count=
         m_pending_consumed_order_block_count;
      receipt.latest_order_block_event_id=
         m_pending_latest_order_block_event_id;
      receipt.latest_order_block_event_fingerprint=
         m_pending_latest_order_block_event_fingerprint;
      receipt.order_block_snapshot_committed=
         m_pending_order_block_snapshot_available;

      receipt.committed_bullish_fvg_count=
         m_pending_bullish_fvg_count;
      receipt.committed_bearish_fvg_count=
         m_pending_bearish_fvg_count;
      receipt.committed_active_fvg_count=
         m_pending_active_fvg_count;
      receipt.committed_partial_fvg_count=
         m_pending_partial_fvg_count;
      receipt.committed_filled_fvg_count=
         m_pending_filled_fvg_count;
      receipt.committed_invalidated_fvg_count=
         m_pending_invalidated_fvg_count;
      receipt.committed_expired_fvg_count=
         m_pending_expired_fvg_count;
      receipt.latest_fvg_id=
         m_pending_latest_fvg_id;
      receipt.latest_fvg_fingerprint=
         m_pending_latest_fvg_fingerprint;

      receipt.market_context_snapshot_committed=
         m_pending_market_context_snapshot_available;
      receipt.premium_discount_committed=
         m_pending_premium_discount_available;
      receipt.previous_daily_levels_committed=
         m_pending_previous_daily_available;
      receipt.previous_weekly_levels_committed=
         m_pending_previous_weekly_available;
      receipt.previous_monthly_levels_committed=
         m_pending_previous_monthly_available;
      receipt.committed_context_fingerprint=
         m_pending_context_fingerprint;

      receipt.final_stage=
         FTS_CLOSED_BAR_STAGE_DIAGNOSTICS;
      receipt.snapshot_committed=true;
      receipt.analysis_committed=true;
      receipt.visualization_committed=
         visualization_committed;
      receipt.diagnostics_committed=true;
      receipt.entry_candidate_committed=
         entry_candidate_committed;
      receipt.risk_request_committed=
         risk_request_committed;
      receipt.duplicate_commit=false;
      receipt.broker_operation_performed=false;
      receipt.trading_authority_enabled=false;
      receipt.immutable=true;
      receipt.snapshot_fingerprint=
         m_snapshot_manifest.configuration_fingerprint+
         "|"+
         m_snapshot_manifest.runtime_policy_fingerprint;
      receipt.message=
         "Closed-bar analysis cycle committed atomically.";
      receipt.valid=true;

      string receipt_error="";
      if(!receipt.Validate(receipt_error))
         return(Reject(commit_time,
                       FTS_CLOSED_BAR_ISSUE_COMMIT_RECEIPT_INVALID,
                       FTS_CLOSED_BAR_STAGE_DIAGNOSTICS,
                       receipt_error,
                       result,
                       error_message));

      m_last_commit=receipt;
      m_last_committed_bar_time=
         m_pending_identity.closed_bar_time;
      m_last_committed_cycle_id=
         m_pending_identity.cycle_id;
      m_last_committed_snapshot_generation=
         m_pending_identity.snapshot_generation;
      m_state=FTS_CLOSED_BAR_STATE_COMMITTED;

      result.operation_id=NextOperationId();
      result.cycle_id=receipt.cycle_id;
      result.state=m_state;
      result.issue=FTS_CLOSED_BAR_ISSUE_NONE;
      result.operation_time=commit_time;
      result.accepted=true;
      result.processing_complete=true;
      result.commit_ready=true;
      result.cycle_committed=true;
      result.identity=m_pending_identity;
      result.snapshot_manifest=m_snapshot_manifest;
      result.commit_receipt=receipt;
      result.message=receipt.message;
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,
                         true,
                         result.issue,
                         commit_time,
                         result.message,
                         result.operation_result,
                         error_message))
         return(false);

      result.valid=true;

      ClearActiveCycle();
      m_state=FTS_CLOSED_BAR_STATE_IDLE;
      return(true);
     }

   bool RejectCycle(const ENUM_FTS_CLOSED_BAR_ISSUE issue,
                    const ENUM_FTS_CLOSED_BAR_STAGE failure_stage,
                    const datetime rejection_time,
                    const string reason,
                    SFTSClosedBarRuntimeResult &result,
                    string &error_message)
     {
      if(!m_pending)
         return(Reject(rejection_time,
                       FTS_CLOSED_BAR_ISSUE_INVALID_STATE,
                       failure_stage,
                       "No active closed-bar cycle exists to reject.",
                       result,
                       error_message));

      const bool rejected=Reject(
         rejection_time,
         issue==FTS_CLOSED_BAR_ISSUE_NONE ?
            FTS_CLOSED_BAR_ISSUE_EXPLICIT_REJECTION :
            issue,
         failure_stage,
         StringLen(reason)>0 ?
            reason :
            "Closed-bar cycle rejected explicitly.",
         result,
         error_message);

      ClearActiveCycle();
      m_state=FTS_CLOSED_BAR_STATE_IDLE;
      return(rejected);
     }

   bool InvalidateRuntime(const ulong runtime_id,
                          const datetime invalidation_time,
                          const string reason,
                          SFTSClosedBarRuntimeResult &result,
                          string &error_message)
     {
      result.Reset();
      error_message="";

      if(runtime_id==0 || runtime_id!=m_runtime_id)
         return(Reject(invalidation_time,
                       FTS_CLOSED_BAR_ISSUE_INVALID_STATE,
                       FTS_CLOSED_BAR_STAGE_NONE,
                       "Invalidation references another runtime.",
                       result,
                       error_message));

      m_invalidated=true;
      m_initialized=false;
      m_pending=false;
      m_state=FTS_CLOSED_BAR_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_pending_identity.cycle_id;
      result.state=m_state;
      result.issue=FTS_CLOSED_BAR_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.identity=m_pending_identity;
      result.snapshot_manifest=m_snapshot_manifest;
      result.message=StringLen(reason)>0 ?
         reason :
         "Closed-bar runtime coordinator invalidated.";
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,
                         false,
                         result.issue,
                         invalidation_time,
                         result.message,
                         result.operation_result,
                         error_message))
         return(false);

      result.valid=true;
      ClearActiveCycle();
      return(true);
     }

   bool GetPendingIdentity(SFTSClosedBarIdentity &identity) const
     {
      identity.Reset();

      if(!m_pending)
         return(false);

      identity=m_pending_identity;
      return(true);
     }

   bool GetSnapshotManifest(
      SFTSClosedBarSnapshotManifest &manifest) const
     {
      manifest.Reset();

      if(!m_pending ||
         (m_state!=FTS_CLOSED_BAR_STATE_SNAPSHOT_CAPTURED &&
          m_state!=FTS_CLOSED_BAR_STATE_PROCESSING &&
          m_state!=FTS_CLOSED_BAR_STATE_COMMIT_READY))
         return(false);

      manifest=m_snapshot_manifest;
      return(true);
     }

   bool GetStageResult(
      const ENUM_FTS_CLOSED_BAR_STAGE stage,
      SFTSClosedBarEngineStageResult &stage_result) const
     {
      stage_result.Reset();
      const int index=StageIndex(stage);

      if(index<=0 || !m_stages[index].completed)
         return(false);

      stage_result=m_stages[index];
      return(true);
     }

   bool GetLastCommit(SFTSClosedBarCommitReceipt &receipt) const
     {
      receipt.Reset();

      if(!m_last_commit.valid)
         return(false);

      receipt=m_last_commit;
      return(true);
     }


   bool BindPendingStructureEventSummary(
      const ulong cycle_id,
      const ulong snapshot_generation,
      const int event_count,
      const ulong latest_event_id,
      const string latest_fingerprint,
      string &error_message)
     {
      error_message="";

      if(!m_pending ||
         cycle_id!=m_pending_identity.cycle_id ||
         snapshot_generation!=m_pending_identity.snapshot_generation)
        {
         error_message=
            "Structure-event summary references another closed-bar cycle.";
         return(false);
        }

      if(event_count<0 ||
         (event_count>0 &&
          (latest_event_id==0 ||
           StringLen(latest_fingerprint)==0)))
        {
         error_message="Structure-event summary is invalid.";
         return(false);
        }

      m_pending_structure_event_count=event_count;
      m_pending_latest_structure_event_id=latest_event_id;
      m_pending_latest_structure_event_fingerprint=
         latest_fingerprint;
      return(true);
     }



   bool BindPendingLiquiditySummary(
      const ulong cycle_id,
      const ulong snapshot_generation,
      const int event_count,
      const int active_pool_count,
      const int equal_high_count,
      const int equal_low_count,
      const int invalidation_count,
      const ulong latest_event_id,
      const string latest_fingerprint,
      string &error_message)
     {
      error_message="";

      if(!m_pending ||
         cycle_id!=m_pending_identity.cycle_id ||
         snapshot_generation!=m_pending_identity.snapshot_generation)
        {
         error_message=
            "Liquidity summary references another closed-bar cycle.";
         return(false);
        }

      if(event_count<0 ||
         active_pool_count<0 ||
         equal_high_count<0 ||
         equal_low_count<0 ||
         invalidation_count<0 ||
         invalidation_count>event_count ||
         (event_count>0 &&
          (latest_event_id==0 ||
           StringLen(latest_fingerprint)==0)))
        {
         error_message="Liquidity summary is invalid.";
         return(false);
        }

      m_pending_liquidity_event_count=event_count;
      m_pending_active_liquidity_pool_count=active_pool_count;
      m_pending_equal_high_count=equal_high_count;
      m_pending_equal_low_count=equal_low_count;
      m_pending_liquidity_invalidation_count=invalidation_count;
      m_pending_latest_liquidity_event_id=latest_event_id;
      m_pending_latest_liquidity_event_fingerprint=
         latest_fingerprint;
      m_pending_liquidity_snapshot_available=true;
      return(true);
     }



   bool BindPendingContextSummary(
      const ulong cycle_id,
      const ulong snapshot_generation,
      const int bullish_fvg_count,
      const int bearish_fvg_count,
      const int active_fvg_count,
      const int partial_fvg_count,
      const int filled_fvg_count,
      const int invalidated_fvg_count,
      const int expired_fvg_count,
      const ulong latest_fvg_id,
      const string latest_fvg_fingerprint,
      const bool dealing_range_available,
      const bool dealing_range_committed,
      const bool dealing_range_invalidated,
      const ulong dealing_range_id,
      const double dealing_range_low,
      const double dealing_range_high,
      const double equilibrium_price,
      const double discount_upper,
      const double premium_lower,
      const int market_context_location,
      const bool previous_daily_available,
      const bool previous_weekly_available,
      const bool previous_monthly_available,
      const double previous_daily_high,
      const double previous_daily_low,
      const double previous_weekly_high,
      const double previous_weekly_low,
      const double previous_monthly_high,
      const double previous_monthly_low,
      const string context_fingerprint,
      string &error_message)
     {
      error_message="";

      if(!m_pending ||
         cycle_id!=m_pending_identity.cycle_id ||
         snapshot_generation!=
            m_pending_identity.snapshot_generation)
        {
         error_message=
            "Part 6G context summary references another closed-bar cycle.";
         return(false);
        }

      if(bullish_fvg_count<0 ||
         bearish_fvg_count<0 ||
         active_fvg_count<0 ||
         partial_fvg_count<0 ||
         filled_fvg_count<0 ||
         invalidated_fvg_count<0 ||
         expired_fvg_count<0)
        {
         error_message=
            "Part 6G FVG counts cannot be negative.";
         return(false);
        }

      if(active_fvg_count>0 &&
         (latest_fvg_id==0 ||
          StringLen(latest_fvg_fingerprint)==0))
        {
         error_message=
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
            error_message=
               "Part 6G premium/discount range is invalid.";
            return(false);
           }
        }

      if(previous_daily_available &&
         (!MathIsValidNumber(previous_daily_high) ||
          !MathIsValidNumber(previous_daily_low) ||
          previous_daily_high<previous_daily_low))
        {
         error_message=
            "Part 6G previous daily pair is invalid.";
         return(false);
        }

      if(previous_weekly_available &&
         (!MathIsValidNumber(previous_weekly_high) ||
          !MathIsValidNumber(previous_weekly_low) ||
          previous_weekly_high<previous_weekly_low))
        {
         error_message=
            "Part 6G previous weekly pair is invalid.";
         return(false);
        }

      if(previous_monthly_available &&
         (!MathIsValidNumber(previous_monthly_high) ||
          !MathIsValidNumber(previous_monthly_low) ||
          previous_monthly_high<previous_monthly_low))
        {
         error_message=
            "Part 6G previous monthly pair is invalid.";
         return(false);
        }

      if(StringLen(context_fingerprint)==0)
        {
         error_message=
            "Part 6G context fingerprint is missing.";
         return(false);
        }

      m_pending_bullish_fvg_count=
         bullish_fvg_count;
      m_pending_bearish_fvg_count=
         bearish_fvg_count;
      m_pending_active_fvg_count=
         active_fvg_count;
      m_pending_partial_fvg_count=
         partial_fvg_count;
      m_pending_filled_fvg_count=
         filled_fvg_count;
      m_pending_invalidated_fvg_count=
         invalidated_fvg_count;
      m_pending_expired_fvg_count=
         expired_fvg_count;
      m_pending_latest_fvg_id=
         latest_fvg_id;
      m_pending_latest_fvg_fingerprint=
         latest_fvg_fingerprint;

      m_pending_market_context_snapshot_available=true;
      m_pending_premium_discount_available=
         dealing_range_available &&
         dealing_range_committed &&
         !dealing_range_invalidated;
      m_pending_previous_daily_available=
         previous_daily_available;
      m_pending_previous_weekly_available=
         previous_weekly_available;
      m_pending_previous_monthly_available=
         previous_monthly_available;
      m_pending_context_fingerprint=
         context_fingerprint;

      return(true);
     }

   bool BindPendingOrderBlockSummary(
      const ulong cycle_id,
      const ulong snapshot_generation,
      const int event_count,
      const int active_count,
      const int bullish_count,
      const int bearish_count,
      const int mitigated_count,
      const int invalidated_count,
      const int consumed_count,
      const ulong latest_event_id,
      const string latest_fingerprint,
      string &error_message)
     {
      error_message="";

      if(!m_pending ||
         cycle_id!=m_pending_identity.cycle_id ||
         snapshot_generation!=m_pending_identity.snapshot_generation)
        {
         error_message="Order Block summary references another cycle.";
         return(false);
        }

      if(event_count<0 || active_count<0 || bullish_count<0 ||
         bearish_count<0 || mitigated_count<0 ||
         invalidated_count<0 || consumed_count<0 ||
         (event_count>0 &&
          (latest_event_id==0 || StringLen(latest_fingerprint)==0)))
        {
         error_message="Order Block summary is invalid.";
         return(false);
        }

      m_pending_order_block_event_count=event_count;
      m_pending_active_order_block_count=active_count;
      m_pending_bullish_order_block_count=bullish_count;
      m_pending_bearish_order_block_count=bearish_count;
      m_pending_mitigated_order_block_count=mitigated_count;
      m_pending_invalidated_order_block_count=invalidated_count;
      m_pending_consumed_order_block_count=consumed_count;
      m_pending_latest_order_block_event_id=latest_event_id;
      m_pending_latest_order_block_event_fingerprint=latest_fingerprint;
      m_pending_order_block_snapshot_available=true;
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

   bool HasPendingCycle() const
     {
      return(m_pending);
     }

   bool HasCommittedCycle() const
     {
      return(m_last_commit.valid);
     }

   ulong PendingCycleId() const
     {
      return(m_pending ? m_pending_identity.cycle_id : 0);
     }

   ulong CommittedCycleId() const
     {
      return(m_last_committed_cycle_id);
     }

   ulong CommittedSnapshotGeneration() const
     {
      return(m_last_committed_snapshot_generation);
     }

   datetime LastCommittedBarTime() const
     {
      return(m_last_committed_bar_time);
     }

   ENUM_FTS_CLOSED_BAR_STATE State() const
     {
      return(m_state);
     }
  };

#endif // FTS_CLOSED_BAR_RUNTIME_COORDINATOR_MQH
