//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_TimeframeEngine.mqh                                 |
//+------------------------------------------------------------------+

#ifndef FTS_TIMEFRAME_ENGINE_MQH
#define FTS_TIMEFRAME_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>
#include <Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh>
#include <Failure_To_Success/TimeframeEngine/FTS_PreviousPeriodLevels.mqh>

#define FTS_TIMEFRAME_ENGINE_VERSION                 "1.00"

#define FTS_MAX_TIMEFRAME_CONTEXTS                    21
#define FTS_MAX_TIMEFRAME_CACHE_BARS                  10000
#define FTS_MIN_TIMEFRAME_CACHE_BARS                  10
#define FTS_MAX_TIMEFRAME_SYNC_RETRIES                100
#define FTS_MAX_TIMEFRAME_RETRY_DELAY_MS              1000
#define FTS_MAX_TIMEFRAME_GAP_MULTIPLIER               1000
#define FTS_TIMEFRAME_INVALID_INDEX                    -1
#define FTS_TIMEFRAME_INVALID_SHIFT                    -1

//+------------------------------------------------------------------+
//| Supported timeframe-engine lifecycle state.                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_TIMEFRAME_ENGINE_STATE
  {
   FTS_TIMEFRAME_ENGINE_UNCONFIGURED = 0,
   FTS_TIMEFRAME_ENGINE_CONFIGURED,
   FTS_TIMEFRAME_ENGINE_INITIALIZING,
   FTS_TIMEFRAME_ENGINE_INITIALIZED,
   FTS_TIMEFRAME_ENGINE_RUNNING,
   FTS_TIMEFRAME_ENGINE_STOPPED,
   FTS_TIMEFRAME_ENGINE_FAILED,
   FTS_TIMEFRAME_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Per-timeframe synchronization state.                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_TIMEFRAME_SYNC_STATE
  {
   FTS_TIMEFRAME_SYNC_UNKNOWN = 0,
   FTS_TIMEFRAME_SYNC_PENDING,
   FTS_TIMEFRAME_SYNC_SYNCHRONIZED,
   FTS_TIMEFRAME_SYNC_STALE,
   FTS_TIMEFRAME_SYNC_INSUFFICIENT_HISTORY,
   FTS_TIMEFRAME_SYNC_FAILED
  };

//+------------------------------------------------------------------+
//| Per-timeframe cache state.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_TIMEFRAME_CACHE_STATE
  {
   FTS_TIMEFRAME_CACHE_EMPTY = 0,
   FTS_TIMEFRAME_CACHE_LOADING,
   FTS_TIMEFRAME_CACHE_READY,
   FTS_TIMEFRAME_CACHE_STALE,
   FTS_TIMEFRAME_CACHE_FAILED
  };

//+------------------------------------------------------------------+
//| Refresh policy.                                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_TIMEFRAME_REFRESH_POLICY
  {
   FTS_TIMEFRAME_REFRESH_MANUAL = 0,
   FTS_TIMEFRAME_REFRESH_EVERY_TICK,
   FTS_TIMEFRAME_REFRESH_NEW_BASE_BAR,
   FTS_TIMEFRAME_REFRESH_ON_DEMAND
  };

//+------------------------------------------------------------------+
//| Bar mapping policy.                                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_TIMEFRAME_MAPPING_MODE
  {
   FTS_TIMEFRAME_MAPPING_EXACT = 0,
   FTS_TIMEFRAME_MAPPING_NEAREST_OLDER
  };

//+------------------------------------------------------------------+
//| Bar closure policy.                                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_TIMEFRAME_BAR_POLICY
  {
   FTS_TIMEFRAME_ALLOW_FORMING_BAR = 0,
   FTS_TIMEFRAME_CLOSED_BARS_ONLY
  };

//+------------------------------------------------------------------+
//| Timeframe ordering classification.                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_TIMEFRAME_RELATION
  {
   FTS_TIMEFRAME_RELATION_UNKNOWN = 0,
   FTS_TIMEFRAME_RELATION_LOWER,
   FTS_TIMEFRAME_RELATION_EQUAL,
   FTS_TIMEFRAME_RELATION_HIGHER
  };

//+------------------------------------------------------------------+
//| Data-health classification.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_TIMEFRAME_HEALTH
  {
   FTS_TIMEFRAME_HEALTH_UNKNOWN = 0,
   FTS_TIMEFRAME_HEALTH_HEALTHY,
   FTS_TIMEFRAME_HEALTH_DEGRADED,
   FTS_TIMEFRAME_HEALTH_UNHEALTHY
  };

//+------------------------------------------------------------------+
//| One configured timeframe descriptor.                             |
//+------------------------------------------------------------------+
struct SFTSTimeframeDescriptor
  {
   ENUM_TIMEFRAMES timeframe;

   int             seconds;
   int             requested_bars;
   int             minimum_required_bars;

   bool            enabled;
   bool            required;
   bool            allow_forming_bar;

   string          label;

   //+------------------------------------------------------------------+
   //| Reset descriptor.                                               |
   //+------------------------------------------------------------------+
   void Reset()
     {
      timeframe =
         PERIOD_CURRENT;

      seconds =
         0;

      requested_bars =
         0;

      minimum_required_bars =
         0;

      enabled =
         false;

      required =
         false;

      allow_forming_bar =
         false;

      label =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return effective first usable shift.                            |
   //+------------------------------------------------------------------+
   int FirstUsableShift() const
     {
      if(allow_forming_bar)
         return(0);

      return(1);
     }
  };

//+------------------------------------------------------------------+
//| Engine-level configuration.                                      |
//+------------------------------------------------------------------+
struct SFTSTimeframeEngineConfig
  {
   bool enabled;

   string symbol;

   ENUM_TIMEFRAMES base_timeframe;

   int  maximum_timeframes;
   int  default_history_bars;
   int  minimum_required_bars;

   bool require_symbol_synchronization;
   bool require_all_timeframes_ready;
   bool validate_every_bar;
   bool reject_invalid_bars;
   bool reject_duplicate_timestamps;
   bool reject_non_monotonic_time;
   bool detect_abnormal_gaps;
   bool reject_abnormal_gaps;
   bool preserve_previous_cache_on_failure;

   bool publish_refresh_events;
   bool publish_new_bar_events;
   bool publish_health_warnings;

   bool log_successful_refreshes;
   bool log_mapping_failures;

   bool enable_synchronous_warmup;

   int synchronization_retry_attempts;
   int synchronization_retry_delay_milliseconds;

   int maximum_gap_multiplier;

   ENUM_FTS_TIMEFRAME_REFRESH_POLICY refresh_policy;
   ENUM_FTS_TIMEFRAME_MAPPING_MODE   default_mapping_mode;
   ENUM_FTS_TIMEFRAME_BAR_POLICY     default_bar_policy;

   ulong refresh_threshold_microseconds;
   ulong mapping_threshold_microseconds;
   ulong validation_threshold_microseconds;

   //+------------------------------------------------------------------+
   //| Set production-safe defaults.                                   |
   //+------------------------------------------------------------------+
   void SetDefaults()
     {
      enabled =
         true;

      symbol =
         _Symbol;

      base_timeframe =
         (ENUM_TIMEFRAMES)_Period;

      maximum_timeframes =
         8;

      default_history_bars =
         1500;

      minimum_required_bars =
         300;

      require_symbol_synchronization =
         true;

      require_all_timeframes_ready =
         true;

      validate_every_bar =
         true;

      reject_invalid_bars =
         true;

      reject_duplicate_timestamps =
         true;

      reject_non_monotonic_time =
         true;

      detect_abnormal_gaps =
         true;

      reject_abnormal_gaps =
         false;

      preserve_previous_cache_on_failure =
         true;

      publish_refresh_events =
         true;

      publish_new_bar_events =
         true;

      publish_health_warnings =
         true;

      log_successful_refreshes =
         false;

      log_mapping_failures =
         false;

      enable_synchronous_warmup =
         true;

      synchronization_retry_attempts =
         10;

      synchronization_retry_delay_milliseconds =
         20;

      maximum_gap_multiplier =
         100;

      // D12 (docs/institutional-roadmap/00-MASTER-ROADMAP.md, Blocker 3): ON_DEMAND makes
      // ProcessRefreshPolicy() a no-op on every call, so RefreshFromMarketState() -- invoked every
      // closed-bar cycle as the pipeline's "Timeframe" stage -- never calls RefreshAll(). The only time
      // every registered context (including the higher alignment timeframes M15/H1/H4, which nothing
      // else ever explicitly refreshes) gets updated is Start()'s one-time startup warm-up, leaving
      // their cached bars frozen at whatever was current at EA startup for the rest of the run.
      // NEW_BASE_BAR makes the already-correct new_base_bar dispatch in ProcessRefreshPolicy() actually
      // fire, refreshing every registered context once per new base bar.
      refresh_policy =
         FTS_TIMEFRAME_REFRESH_NEW_BASE_BAR;

      default_mapping_mode =
         FTS_TIMEFRAME_MAPPING_NEAREST_OLDER;

      default_bar_policy =
         FTS_TIMEFRAME_CLOSED_BARS_ONLY;

      refresh_threshold_microseconds =
         25000;

      mapping_threshold_microseconds =
         2000;

      validation_threshold_microseconds =
         10000;
     }

   //+------------------------------------------------------------------+
   //| Return maximum synchronous wait.                                |
   //+------------------------------------------------------------------+
   int MaximumSynchronizationWaitMilliseconds() const
     {
      if(!enable_synchronous_warmup ||
         synchronization_retry_attempts <= 1)
         return(0);

      return(
         (synchronization_retry_attempts-1) *
         synchronization_retry_delay_milliseconds);
     }

   //+------------------------------------------------------------------+
   //| Validate configuration.                                         |
   //+------------------------------------------------------------------+
   bool Validate(string &error_message) const
     {
      error_message =
         "";

      if(!enabled)
        {
         // Disabled configuration remains structurally valid.
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Timeframe Engine symbol cannot be empty.";

         return(false);
        }

      if(base_timeframe == PERIOD_CURRENT)
        {
         error_message =
            "Timeframe Engine base timeframe must resolve to an explicit timeframe.";

         return(false);
        }

      const int base_seconds =
         PeriodSeconds(base_timeframe);

      if(base_seconds <= 0)
        {
         error_message =
            "Timeframe Engine base timeframe has an invalid duration.";

         return(false);
        }

      if(maximum_timeframes < 1 ||
         maximum_timeframes >
            FTS_MAX_TIMEFRAME_CONTEXTS)
        {
         error_message =
            StringFormat(
               "Maximum timeframes must be between 1 and %d.",
               FTS_MAX_TIMEFRAME_CONTEXTS);

         return(false);
        }

      if(default_history_bars <
            FTS_MIN_TIMEFRAME_CACHE_BARS ||
         default_history_bars >
            FTS_MAX_TIMEFRAME_CACHE_BARS)
        {
         error_message =
            StringFormat(
               "Default history bars must be between %d and %d.",
               FTS_MIN_TIMEFRAME_CACHE_BARS,
               FTS_MAX_TIMEFRAME_CACHE_BARS);

         return(false);
        }

      if(minimum_required_bars < 1 ||
         minimum_required_bars >
            default_history_bars)
        {
         error_message =
            "Minimum required bars must be positive and cannot exceed default history bars.";

         return(false);
        }

      if(synchronization_retry_attempts < 1 ||
         synchronization_retry_attempts >
            FTS_MAX_TIMEFRAME_SYNC_RETRIES)
        {
         error_message =
            StringFormat(
               "Synchronization retry attempts must be between 1 and %d.",
               FTS_MAX_TIMEFRAME_SYNC_RETRIES);

         return(false);
        }

      if(synchronization_retry_delay_milliseconds < 0 ||
         synchronization_retry_delay_milliseconds >
            FTS_MAX_TIMEFRAME_RETRY_DELAY_MS)
        {
         error_message =
            StringFormat(
               "Synchronization retry delay must be between 0 and %d milliseconds.",
               FTS_MAX_TIMEFRAME_RETRY_DELAY_MS);

         return(false);
        }

      if(!enable_synchronous_warmup &&
         synchronization_retry_attempts != 1)
        {
         error_message =
            "Synchronization retry attempts must equal one when synchronous warm-up is disabled.";

         return(false);
        }

      if(maximum_gap_multiplier < 1 ||
         maximum_gap_multiplier >
            FTS_MAX_TIMEFRAME_GAP_MULTIPLIER)
        {
         error_message =
            StringFormat(
               "Maximum gap multiplier must be between 1 and %d.",
               FTS_MAX_TIMEFRAME_GAP_MULTIPLIER);

         return(false);
        }

      if((int)refresh_policy <
            (int)FTS_TIMEFRAME_REFRESH_MANUAL ||
         (int)refresh_policy >
            (int)FTS_TIMEFRAME_REFRESH_ON_DEMAND)
        {
         error_message =
            "Timeframe refresh policy is invalid.";

         return(false);
        }

      if((int)default_mapping_mode <
            (int)FTS_TIMEFRAME_MAPPING_EXACT ||
         (int)default_mapping_mode >
            (int)FTS_TIMEFRAME_MAPPING_NEAREST_OLDER)
        {
         error_message =
            "Default timeframe mapping mode is invalid.";

         return(false);
        }

      if((int)default_bar_policy <
            (int)FTS_TIMEFRAME_ALLOW_FORMING_BAR ||
         (int)default_bar_policy >
            (int)FTS_TIMEFRAME_CLOSED_BARS_ONLY)
        {
         error_message =
            "Default timeframe bar policy is invalid.";

         return(false);
        }

      if(refresh_threshold_microseconds >
            3600000000 ||
         mapping_threshold_microseconds >
            3600000000 ||
         validation_threshold_microseconds >
            3600000000)
        {
         error_message =
            "Timeframe performance thresholds cannot exceed 3600000000 microseconds.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Normalized public bar structure.                                 |
//+------------------------------------------------------------------+
struct SFTSTimeframeBar
  {
   string          symbol;
   ENUM_TIMEFRAMES timeframe;

   int             shift;

   datetime        open_time;
   datetime        close_time;

   double          open;
   double          high;
   double          low;
   double          close;

   long            tick_volume;
   long            real_volume;

   int             spread;

   bool            forming;
   bool            valid;

   //+------------------------------------------------------------------+
   //| Reset bar.                                                      |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      shift =
         FTS_TIMEFRAME_INVALID_SHIFT;

      open_time =
         0;

      close_time =
         0;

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

      forming =
         false;

      valid =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return candle range.                                            |
   //+------------------------------------------------------------------+
   double Range() const
     {
      return(
         high-low);
     }

   //+------------------------------------------------------------------+
   //| Return candle body size.                                        |
   //+------------------------------------------------------------------+
   double BodySize() const
     {
      return(
         MathAbs(close-open));
     }

   //+------------------------------------------------------------------+
   //| Return upper wick size.                                         |
   //+------------------------------------------------------------------+
   double UpperWick() const
     {
      return(
         high-
         MathMax(open,close));
     }

   //+------------------------------------------------------------------+
   //| Return lower wick size.                                         |
   //+------------------------------------------------------------------+
   double LowerWick() const
     {
      return(
         MathMin(open,close)-
         low);
     }

   //+------------------------------------------------------------------+
   //| Return bullish state.                                           |
   //+------------------------------------------------------------------+
   bool IsBullish() const
     {
      return(
         valid &&
         close > open);
     }

   //+------------------------------------------------------------------+
   //| Return bearish state.                                           |
   //+------------------------------------------------------------------+
   bool IsBearish() const
     {
      return(
         valid &&
         close < open);
     }

   //+------------------------------------------------------------------+
   //| Return doji state within supplied point tolerance.              |
   //+------------------------------------------------------------------+
   bool IsDoji(const double tolerance) const
     {
      if(!valid ||
         !MathIsValidNumber(tolerance) ||
         tolerance < 0.0)
         return(false);

      return(
         MathAbs(close-open) <= tolerance);
     }
  };

//+------------------------------------------------------------------+
//| Per-timeframe cache metadata.                                    |
//+------------------------------------------------------------------+
struct SFTSTimeframeCacheMetadata
  {
   string                        symbol;
   ENUM_TIMEFRAMES               timeframe;

   ENUM_FTS_TIMEFRAME_CACHE_STATE cache_state;
   ENUM_FTS_TIMEFRAME_SYNC_STATE  sync_state;
   ENUM_FTS_TIMEFRAME_HEALTH      health;

   int                           requested_bars;
   int                           copied_bars;
   int                           valid_bars;

   int                           timeframe_seconds;

   datetime                      oldest_bar_time;
   datetime                      newest_bar_time;
   datetime                      last_refresh_time;
   datetime                      last_success_time;
   datetime                      last_failure_time;

   ulong                         refresh_cycle;

   bool                          synchronized;
   bool                          new_bar_detected;
   bool                          contains_forming_bar;
   bool                          valid;

   string                        last_error;

   //+------------------------------------------------------------------+
   //| Reset metadata.                                                 |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      cache_state =
         FTS_TIMEFRAME_CACHE_EMPTY;

      sync_state =
         FTS_TIMEFRAME_SYNC_UNKNOWN;

      health =
         FTS_TIMEFRAME_HEALTH_UNKNOWN;

      requested_bars =
         0;

      copied_bars =
         0;

      valid_bars =
         0;

      timeframe_seconds =
         0;

      oldest_bar_time =
         0;

      newest_bar_time =
         0;

      last_refresh_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      refresh_cycle =
         0;

      synchronized =
         false;

      new_bar_detected =
         false;

      contains_forming_bar =
         false;

      valid =
         false;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Result of mapping one timestamp to another timeframe.            |
//+------------------------------------------------------------------+
struct SFTSTimeframeMappingResult
  {
   string                          symbol;

   ENUM_TIMEFRAMES                 source_timeframe;
   ENUM_TIMEFRAMES                 target_timeframe;

   datetime                        requested_time;
   datetime                        mapped_open_time;
   datetime                        mapped_close_time;

   int                             target_shift;

   ENUM_FTS_TIMEFRAME_MAPPING_MODE mapping_mode;

   bool                            exact_match;
   bool                            closed_bar;
   bool                            valid;

   string                          error_message;

   //+------------------------------------------------------------------+
   //| Reset mapping result.                                           |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      source_timeframe =
         PERIOD_CURRENT;

      target_timeframe =
         PERIOD_CURRENT;

      requested_time =
         0;

      mapped_open_time =
         0;

      mapped_close_time =
         0;

      target_shift =
         FTS_TIMEFRAME_INVALID_SHIFT;

      mapping_mode =
         FTS_TIMEFRAME_MAPPING_NEAREST_OLDER;

      exact_match =
         false;

      closed_bar =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| New-bar detection result.                                        |
//+------------------------------------------------------------------+
struct SFTSTimeframeNewBarResult
  {
   string          symbol;
   ENUM_TIMEFRAMES timeframe;

   datetime        previous_bar_time;
   datetime        current_bar_time;

   ulong           detection_cycle;

   bool            new_bar;
   bool            valid;

   string          error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      previous_bar_time =
         0;

      current_bar_time =
         0;

      detection_cycle =
         0;

      new_bar =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Engine public snapshot.                                          |
//+------------------------------------------------------------------+
struct SFTSTimeframeEngineSnapshot
  {
   ENUM_FTS_TIMEFRAME_ENGINE_STATE state;

   int configured_timeframes;
   int synchronized_timeframes;
   int ready_timeframes;
   int stale_timeframes;
   int failed_timeframes;

   int total_cached_bars;
   int total_valid_bars;

   ulong refresh_cycle;
   ulong mapping_cycle;

   datetime initialization_time;
   datetime last_refresh_time;
   datetime last_mapping_time;
   datetime last_success_time;
   datetime last_failure_time;

   bool initialized;
   bool running;
   bool operational;
   bool valid;

   string last_error;

   //+------------------------------------------------------------------+
   //| Reset snapshot.                                                  |
   //+------------------------------------------------------------------+
   void Reset()
     {
      state =
         FTS_TIMEFRAME_ENGINE_UNCONFIGURED;

      configured_timeframes =
         0;

      synchronized_timeframes =
         0;

      ready_timeframes =
         0;

      stale_timeframes =
         0;

      failed_timeframes =
         0;

      total_cached_bars =
         0;

      total_valid_bars =
         0;

      refresh_cycle =
         0;

      mapping_cycle =
         0;

      initialization_time =
         0;

      last_refresh_time =
         0;

      last_mapping_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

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
//| Aggregate Timeframe Engine statistics.                           |
//+------------------------------------------------------------------+
struct SFTSTimeframeEngineStatistics
  {
   ulong timeframe_registration_attempts;
   ulong successful_timeframe_registrations;
   ulong failed_timeframe_registrations;
   ulong duplicate_timeframe_requests;

   ulong synchronization_attempts;
   ulong successful_synchronizations;
   ulong failed_synchronizations;
   ulong synchronization_retry_events;
   ulong synchronization_success_after_retry;
   ulong synchronization_timeouts;

   ulong refresh_attempts;
   ulong successful_refreshes;
   ulong failed_refreshes;
   ulong copied_bars;
   ulong validated_bars;
   ulong rejected_bars;

   ulong invalid_ohlc_bars;
   ulong duplicate_timestamp_bars;
   ulong non_monotonic_timestamp_bars;
   ulong abnormal_gap_events;

   ulong cache_reads;
   ulong successful_cache_reads;
   ulong failed_cache_reads;

   ulong mapping_attempts;
   ulong successful_mappings;
   ulong failed_mappings;
   ulong exact_mappings;
   ulong nearest_older_mappings;

   ulong new_bar_checks;
   ulong new_bars_detected;

   ulong published_refresh_events;
   ulong published_new_bar_events;
   ulong published_health_warnings;
   ulong publication_failures;

   datetime initialization_time;
   datetime last_registration_time;
   datetime last_synchronization_time;
   datetime last_refresh_time;
   datetime last_mapping_time;
   datetime last_success_time;
   datetime last_failure_time;

   string last_error;

   //+------------------------------------------------------------------+
   //| Reset statistics.                                               |
   //+------------------------------------------------------------------+
   void Reset()
     {
      timeframe_registration_attempts =
         0;

      successful_timeframe_registrations =
         0;

      failed_timeframe_registrations =
         0;

      duplicate_timeframe_requests =
         0;

      synchronization_attempts =
         0;

      successful_synchronizations =
         0;

      failed_synchronizations =
         0;

      synchronization_retry_events =
         0;

      synchronization_success_after_retry =
         0;

      synchronization_timeouts =
         0;

      refresh_attempts =
         0;

      successful_refreshes =
         0;

      failed_refreshes =
         0;

      copied_bars =
         0;

      validated_bars =
         0;

      rejected_bars =
         0;

      invalid_ohlc_bars =
         0;

      duplicate_timestamp_bars =
         0;

      non_monotonic_timestamp_bars =
         0;

      abnormal_gap_events =
         0;

      cache_reads =
         0;

      successful_cache_reads =
         0;

      failed_cache_reads =
         0;

      mapping_attempts =
         0;

      successful_mappings =
         0;

      failed_mappings =
         0;

      exact_mappings =
         0;

      nearest_older_mappings =
         0;

      new_bar_checks =
         0;

      new_bars_detected =
         0;

      published_refresh_events =
         0;

      published_new_bar_events =
         0;

      published_health_warnings =
         0;

      publication_failures =
         0;

      initialization_time =
         0;

      last_registration_time =
         0;

      last_synchronization_time =
         0;

      last_refresh_time =
         0;

      last_mapping_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return registration success rate.                               |
   //+------------------------------------------------------------------+
   double RegistrationSuccessRatePercent() const
     {
      if(timeframe_registration_attempts == 0)
         return(0.0);

      return(
         (double)successful_timeframe_registrations /
         (double)timeframe_registration_attempts *
         100.0);
     }

   //+------------------------------------------------------------------+
   //| Return synchronization success rate.                            |
   //+------------------------------------------------------------------+
   double SynchronizationSuccessRatePercent() const
     {
      if(synchronization_attempts == 0)
         return(0.0);

      return(
         (double)successful_synchronizations /
         (double)synchronization_attempts *
         100.0);
     }

   //+------------------------------------------------------------------+
   //| Return refresh success rate.                                    |
   //+------------------------------------------------------------------+
   double RefreshSuccessRatePercent() const
     {
      if(refresh_attempts == 0)
         return(0.0);

      return(
         (double)successful_refreshes /
         (double)refresh_attempts *
         100.0);
     }

   //+------------------------------------------------------------------+
   //| Return cache-read success rate.                                 |
   //+------------------------------------------------------------------+
   double CacheReadSuccessRatePercent() const
     {
      if(cache_reads == 0)
         return(0.0);

      return(
         (double)successful_cache_reads /
         (double)cache_reads *
         100.0);
     }

   //+------------------------------------------------------------------+
   //| Return mapping success rate.                                    |
   //+------------------------------------------------------------------+
   double MappingSuccessRatePercent() const
     {
      if(mapping_attempts == 0)
         return(0.0);

      return(
         (double)successful_mappings /
         (double)mapping_attempts *
         100.0);
     }
  };

//+------------------------------------------------------------------+
//| Convert engine state to text.                                    |
//+------------------------------------------------------------------+
string FTSTimeframeEngineStateToString(
   const ENUM_FTS_TIMEFRAME_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_TIMEFRAME_ENGINE_UNCONFIGURED:
         return("UNCONFIGURED");

      case FTS_TIMEFRAME_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_TIMEFRAME_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_TIMEFRAME_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_TIMEFRAME_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_TIMEFRAME_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_TIMEFRAME_ENGINE_FAILED:
         return("FAILED");

      case FTS_TIMEFRAME_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert synchronization state to text.                           |
//+------------------------------------------------------------------+
string FTSTimeframeSyncStateToString(
   const ENUM_FTS_TIMEFRAME_SYNC_STATE state)
  {
   switch(state)
     {
      case FTS_TIMEFRAME_SYNC_UNKNOWN:
         return("UNKNOWN");

      case FTS_TIMEFRAME_SYNC_PENDING:
         return("PENDING");

      case FTS_TIMEFRAME_SYNC_SYNCHRONIZED:
         return("SYNCHRONIZED");

      case FTS_TIMEFRAME_SYNC_STALE:
         return("STALE");

      case FTS_TIMEFRAME_SYNC_INSUFFICIENT_HISTORY:
         return("INSUFFICIENT_HISTORY");

      case FTS_TIMEFRAME_SYNC_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert cache state to text.                                     |
//+------------------------------------------------------------------+
string FTSTimeframeCacheStateToString(
   const ENUM_FTS_TIMEFRAME_CACHE_STATE state)
  {
   switch(state)
     {
      case FTS_TIMEFRAME_CACHE_EMPTY:
         return("EMPTY");

      case FTS_TIMEFRAME_CACHE_LOADING:
         return("LOADING");

      case FTS_TIMEFRAME_CACHE_READY:
         return("READY");

      case FTS_TIMEFRAME_CACHE_STALE:
         return("STALE");

      case FTS_TIMEFRAME_CACHE_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert refresh policy to text.                                  |
//+------------------------------------------------------------------+
string FTSTimeframeRefreshPolicyToString(
   const ENUM_FTS_TIMEFRAME_REFRESH_POLICY policy)
  {
   switch(policy)
     {
      case FTS_TIMEFRAME_REFRESH_MANUAL:
         return("MANUAL");

      case FTS_TIMEFRAME_REFRESH_EVERY_TICK:
         return("EVERY_TICK");

      case FTS_TIMEFRAME_REFRESH_NEW_BASE_BAR:
         return("NEW_BASE_BAR");

      case FTS_TIMEFRAME_REFRESH_ON_DEMAND:
         return("ON_DEMAND");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert mapping mode to text.                                    |
//+------------------------------------------------------------------+
string FTSTimeframeMappingModeToString(
   const ENUM_FTS_TIMEFRAME_MAPPING_MODE mode)
  {
   switch(mode)
     {
      case FTS_TIMEFRAME_MAPPING_EXACT:
         return("EXACT");

      case FTS_TIMEFRAME_MAPPING_NEAREST_OLDER:
         return("NEAREST_OLDER");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert relation to text.                                        |
//+------------------------------------------------------------------+
string FTSTimeframeRelationToString(
   const ENUM_FTS_TIMEFRAME_RELATION relation)
  {
   switch(relation)
     {
      case FTS_TIMEFRAME_RELATION_UNKNOWN:
         return("UNKNOWN");

      case FTS_TIMEFRAME_RELATION_LOWER:
         return("LOWER");

      case FTS_TIMEFRAME_RELATION_EQUAL:
         return("EQUAL");

      case FTS_TIMEFRAME_RELATION_HIGHER:
         return("HIGHER");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert timeframe health to text.                                |
//+------------------------------------------------------------------+
string FTSTimeframeHealthToString(
   const ENUM_FTS_TIMEFRAME_HEALTH health)
  {
   switch(health)
     {
      case FTS_TIMEFRAME_HEALTH_UNKNOWN:
         return("UNKNOWN");

      case FTS_TIMEFRAME_HEALTH_HEALTHY:
         return("HEALTHY");

      case FTS_TIMEFRAME_HEALTH_DEGRADED:
         return("DEGRADED");

      case FTS_TIMEFRAME_HEALTH_UNHEALTHY:
         return("UNHEALTHY");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Return explicit timeframe duration in seconds.                   |
//+------------------------------------------------------------------+
int FTSTimeframeSeconds(
   const ENUM_TIMEFRAMES timeframe)
  {
   if(timeframe == PERIOD_CURRENT)
      return(
         PeriodSeconds(
            (ENUM_TIMEFRAMES)_Period));

   return(
      PeriodSeconds(
         timeframe));
  }

//+------------------------------------------------------------------+
//| Return whether timeframe is usable by the Engine.                |
//+------------------------------------------------------------------+
bool FTSIsValidTimeframe(
   const ENUM_TIMEFRAMES timeframe)
  {
   if(timeframe == PERIOD_CURRENT)
      return(false);

   return(
      FTSTimeframeSeconds(
         timeframe) > 0);
  }

//+------------------------------------------------------------------+
//| Resolve PERIOD_CURRENT to an explicit timeframe.                 |
//+------------------------------------------------------------------+
ENUM_TIMEFRAMES FTSResolveTimeframe(
   const ENUM_TIMEFRAMES timeframe)
  {
   if(timeframe == PERIOD_CURRENT)
      return(
         (ENUM_TIMEFRAMES)_Period);

   return(timeframe);
  }

//+------------------------------------------------------------------+
//| Compare timeframe duration.                                      |
//+------------------------------------------------------------------+
ENUM_FTS_TIMEFRAME_RELATION FTSTimeframeRelation(
   const ENUM_TIMEFRAMES candidate,
   const ENUM_TIMEFRAMES reference)
  {
   const int candidate_seconds =
      FTSTimeframeSeconds(
         candidate);

   const int reference_seconds =
      FTSTimeframeSeconds(
         reference);

   if(candidate_seconds <= 0 ||
      reference_seconds <= 0)
      return(
         FTS_TIMEFRAME_RELATION_UNKNOWN);

   if(candidate_seconds <
      reference_seconds)
      return(
         FTS_TIMEFRAME_RELATION_LOWER);

   if(candidate_seconds >
      reference_seconds)
      return(
         FTS_TIMEFRAME_RELATION_HIGHER);

   return(
      FTS_TIMEFRAME_RELATION_EQUAL);
  }

//+------------------------------------------------------------------+
//| Return whether candidate is higher than reference.               |
//+------------------------------------------------------------------+
bool FTSIsHigherTimeframe(
   const ENUM_TIMEFRAMES candidate,
   const ENUM_TIMEFRAMES reference)
  {
   return(
      FTSTimeframeRelation(
         candidate,
         reference) ==
      FTS_TIMEFRAME_RELATION_HIGHER);
  }

//+------------------------------------------------------------------+
//| Return whether candidate is lower than reference.                |
//+------------------------------------------------------------------+
bool FTSIsLowerTimeframe(
   const ENUM_TIMEFRAMES candidate,
   const ENUM_TIMEFRAMES reference)
  {
   return(
      FTSTimeframeRelation(
         candidate,
         reference) ==
      FTS_TIMEFRAME_RELATION_LOWER);
  }

//+------------------------------------------------------------------+
//| Align timestamp to the theoretical opening time of a fixed       |
//| timeframe interval.                                              |
//|                                                                  |
//| This arithmetic is suitable for intraday and standard fixed      |
//| periods. Monthly bars must use terminal series timestamps because |
//| calendar months are not fixed-length intervals.                  |
//+------------------------------------------------------------------+
datetime FTSAlignTimeToTimeframe(
   const datetime        timestamp,
   const ENUM_TIMEFRAMES timeframe)
  {
   if(timestamp <= 0)
      return(0);

   const ENUM_TIMEFRAMES resolved =
      FTSResolveTimeframe(
         timeframe);

   if(resolved == PERIOD_MN1)
      return(0);

   const int seconds =
      FTSTimeframeSeconds(
         resolved);

   if(seconds <= 0)
      return(0);

   const long raw_time =
      (long)timestamp;

   const long aligned =
      (raw_time/
       (long)seconds)*
      (long)seconds;

   return(
      (datetime)aligned);
  }

//+------------------------------------------------------------------+
//| Return theoretical close time for one bar opening.               |
//+------------------------------------------------------------------+
datetime FTSTimeframeBarCloseTime(
   const datetime        open_time,
   const ENUM_TIMEFRAMES timeframe)
  {
   if(open_time <= 0)
      return(0);

   const int seconds =
      FTSTimeframeSeconds(
         timeframe);

   if(seconds <= 0)
      return(0);

   return(
      open_time+
      seconds);
  }

//+------------------------------------------------------------------+
//| Validate normalized bar structure.                               |
//+------------------------------------------------------------------+
bool FTSValidateTimeframeBar(
   const SFTSTimeframeBar &bar,
   string                 &error_message)
  {
   error_message =
      "";

   if(StringLen(
         bar.symbol) == 0)
     {
      error_message =
         "Timeframe bar symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         bar.timeframe))
     {
      error_message =
         "Timeframe bar uses an invalid timeframe.";

      return(false);
     }

   if(bar.shift <
      0)
     {
      error_message =
         "Timeframe bar shift cannot be negative.";

      return(false);
     }

   if(bar.open_time <=
      0)
     {
      error_message =
         "Timeframe bar opening time is invalid.";

      return(false);
     }

   if(bar.close_time <=
      bar.open_time)
     {
      error_message =
         "Timeframe bar closing time must be after its opening time.";

      return(false);
     }

   if(!MathIsValidNumber(
         bar.open) ||
      !MathIsValidNumber(
         bar.high) ||
      !MathIsValidNumber(
         bar.low) ||
      !MathIsValidNumber(
         bar.close))
     {
      error_message =
         "Timeframe bar contains a non-finite price.";

      return(false);
     }

   if(bar.high <
      bar.low)
     {
      error_message =
         "Timeframe bar high is below its low.";

      return(false);
     }

   if(bar.high <
      MathMax(
         bar.open,
         bar.close))
     {
      error_message =
         "Timeframe bar high is below its open or close.";

      return(false);
     }

   if(bar.low >
      MathMin(
         bar.open,
         bar.close))
     {
      error_message =
         "Timeframe bar low is above its open or close.";

      return(false);
     }

   if(bar.tick_volume <
      0)
     {
      error_message =
         "Timeframe bar tick volume cannot be negative.";

      return(false);
     }

   if(bar.real_volume <
      0)
     {
      error_message =
         "Timeframe bar real volume cannot be negative.";

      return(false);
     }

   if(bar.spread <
      0)
     {
      error_message =
         "Timeframe bar spread cannot be negative.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Build one normalized bar from MqlRates.                          |
//+------------------------------------------------------------------+
bool FTSBuildTimeframeBar(
   const string          symbol,
   const ENUM_TIMEFRAMES timeframe,
   const int             shift,
   const MqlRates       &source,
   SFTSTimeframeBar     &bar,
   string               &error_message)
  {
   bar.Reset();

   error_message =
      "";

   const ENUM_TIMEFRAMES resolved =
      FTSResolveTimeframe(
         timeframe);

   if(StringLen(symbol) == 0)
     {
      error_message =
         "Cannot build timeframe bar with an empty symbol.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         resolved))
     {
      error_message =
         "Cannot build timeframe bar with an invalid timeframe.";

      return(false);
     }

   if(shift < 0)
     {
      error_message =
         "Cannot build timeframe bar with a negative shift.";

      return(false);
     }

   const int seconds =
      FTSTimeframeSeconds(
         resolved);

   if(seconds <= 0)
     {
      error_message =
         "Cannot determine timeframe duration.";

      return(false);
     }

   bar.symbol =
      symbol;

   bar.timeframe =
      resolved;

   bar.shift =
      shift;

   bar.open_time =
      source.time;

   bar.close_time =
      source.time+
      seconds;

   bar.open =
      source.open;

   bar.high =
      source.high;

   bar.low =
      source.low;

   bar.close =
      source.close;

   bar.tick_volume =
      source.tick_volume;

   bar.real_volume =
      source.real_volume;

   bar.spread =
      source.spread;

   bar.forming =
      (shift == 0);

   bar.valid =
      FTSValidateTimeframeBar(
         bar,
         error_message);

   return(
      bar.valid);
  }

//+------------------------------------------------------------------+
//| Validate one timeframe descriptor.                              |
//+------------------------------------------------------------------+
bool FTSValidateTimeframeDescriptor(
   const SFTSTimeframeDescriptor &descriptor,
   const int                      maximum_history_bars,
   string                        &error_message)
  {
   error_message =
      "";

   if(!descriptor.enabled)
      return(true);

   if(!FTSIsValidTimeframe(
         descriptor.timeframe))
     {
      error_message =
         "Enabled timeframe descriptor contains an invalid timeframe.";

      return(false);
     }

   const int expected_seconds =
      FTSTimeframeSeconds(
         descriptor.timeframe);

   if(descriptor.seconds !=
      expected_seconds)
     {
      error_message =
         StringFormat(
            "Timeframe descriptor duration mismatch: timeframe=%s configured=%d expected=%d.",
            EnumToString(
               descriptor.timeframe),
            descriptor.seconds,
            expected_seconds);

      return(false);
     }

   if(descriptor.requested_bars <
         FTS_MIN_TIMEFRAME_CACHE_BARS ||
      descriptor.requested_bars >
         maximum_history_bars)
     {
      error_message =
         StringFormat(
            "Timeframe descriptor requested bars must be between %d and %d.",
            FTS_MIN_TIMEFRAME_CACHE_BARS,
            maximum_history_bars);

      return(false);
     }

   if(descriptor.minimum_required_bars <
         1 ||
      descriptor.minimum_required_bars >
         descriptor.requested_bars)
     {
      error_message =
         "Timeframe descriptor minimum required bars must be positive and cannot exceed requested bars.";

      return(false);
     }

   if(StringLen(
         descriptor.label) == 0)
     {
      error_message =
         "Enabled timeframe descriptor label cannot be empty.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Build one standard descriptor.                                   |
//+------------------------------------------------------------------+
SFTSTimeframeDescriptor FTSBuildTimeframeDescriptor(
   const ENUM_TIMEFRAMES timeframe,
   const int             requested_bars,
   const int             minimum_required_bars,
   const bool            required,
   const bool            allow_forming_bar)
  {
   SFTSTimeframeDescriptor descriptor;
   descriptor.Reset();

   const ENUM_TIMEFRAMES resolved =
      FTSResolveTimeframe(
         timeframe);

   descriptor.timeframe =
      resolved;

   descriptor.seconds =
      FTSTimeframeSeconds(
         resolved);

   descriptor.requested_bars =
      requested_bars;

   descriptor.minimum_required_bars =
      minimum_required_bars;

   descriptor.enabled =
      true;

   descriptor.required =
      required;

   descriptor.allow_forming_bar =
      allow_forming_bar;

   descriptor.label =
      EnumToString(
         resolved);

   return(descriptor);
  }

//+------------------------------------------------------------------+
//| Return readable bar text.                                        |
//+------------------------------------------------------------------+
string FTSTimeframeBarToString(
   const SFTSTimeframeBar &bar)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s shift=%d open_time=%s close_time=%s "
         "open=%.10f high=%.10f low=%.10f close=%.10f "
         "tick_volume=%I64d real_volume=%I64d spread=%d "
         "forming=%s valid=%s",
         bar.symbol,
         EnumToString(
            bar.timeframe),
         bar.shift,
         TimeToString(
            bar.open_time,
            TIME_DATE|TIME_SECONDS),
         TimeToString(
            bar.close_time,
            TIME_DATE|TIME_SECONDS),
         bar.open,
         bar.high,
         bar.low,
         bar.close,
         bar.tick_volume,
         bar.real_volume,
         bar.spread,
         bar.forming ?
            "true" :
            "false",
         bar.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Return readable configuration text.                              |
//+------------------------------------------------------------------+
string FTSTimeframeConfigurationToString(
   const SFTSTimeframeEngineConfig &configuration)
  {
   return(
      StringFormat(
         "enabled=%s symbol=%s base_timeframe=%s maximum_timeframes=%d "
         "history_bars=%d minimum_bars=%d synchronization_required=%s "
         "all_timeframes_required=%s validate_every_bar=%s "
         "reject_invalid=%s reject_duplicates=%s reject_non_monotonic=%s "
         "detect_gaps=%s reject_gaps=%s preserve_cache=%s "
         "warmup=%s retry_attempts=%d retry_delay_ms=%d "
         "maximum_wait_ms=%d gap_multiplier=%d refresh_policy=%s "
         "mapping_mode=%s bar_policy=%d",
         configuration.enabled ?
            "true" :
            "false",
         configuration.symbol,
         EnumToString(
            configuration.base_timeframe),
         configuration.maximum_timeframes,
         configuration.default_history_bars,
         configuration.minimum_required_bars,
         configuration.require_symbol_synchronization ?
            "true" :
            "false",
         configuration.require_all_timeframes_ready ?
            "true" :
            "false",
         configuration.validate_every_bar ?
            "true" :
            "false",
         configuration.reject_invalid_bars ?
            "true" :
            "false",
         configuration.reject_duplicate_timestamps ?
            "true" :
            "false",
         configuration.reject_non_monotonic_time ?
            "true" :
            "false",
         configuration.detect_abnormal_gaps ?
            "true" :
            "false",
         configuration.reject_abnormal_gaps ?
            "true" :
            "false",
         configuration.preserve_previous_cache_on_failure ?
            "true" :
            "false",
         configuration.enable_synchronous_warmup ?
            "true" :
            "false",
         configuration.synchronization_retry_attempts,
         configuration.synchronization_retry_delay_milliseconds,
         configuration.MaximumSynchronizationWaitMilliseconds(),
         configuration.maximum_gap_multiplier,
         FTSTimeframeRefreshPolicyToString(
            configuration.refresh_policy),
         FTSTimeframeMappingModeToString(
            configuration.default_mapping_mode),
         (int)configuration.default_bar_policy));
  }
  
  //+------------------------------------------------------------------+
//| Result of one timeframe-cache refresh operation.                 |
//+------------------------------------------------------------------+
struct SFTSTimeframeRefreshResult
  {
   int      context_index;

   string   symbol;
   ENUM_TIMEFRAMES timeframe;

   int      requested_bars;
   int      copied_bars;
   int      committed_bars;
   int      valid_bars;
   int      rejected_bars;

   int      duplicate_timestamp_count;
   int      non_monotonic_count;
   int      abnormal_gap_count;

   int      synchronization_attempts;

   ulong    refresh_cycle;

   datetime refresh_time;
   datetime previous_newest_bar_time;
   datetime newest_bar_time;
   datetime oldest_bar_time;

   bool     synchronized;
   bool     new_bar_detected;
   bool     previous_cache_preserved;
   bool     cache_replaced;
   bool     succeeded;

   string   error_message;

   //+------------------------------------------------------------------+
   //| Reset refresh result.                                           |
   //+------------------------------------------------------------------+
   void Reset()
     {
      context_index =
         FTS_TIMEFRAME_INVALID_INDEX;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      requested_bars =
         0;

      copied_bars =
         0;

      committed_bars =
         0;

      valid_bars =
         0;

      rejected_bars =
         0;

      duplicate_timestamp_count =
         0;

      non_monotonic_count =
         0;

      abnormal_gap_count =
         0;

      synchronization_attempts =
         0;

      refresh_cycle =
         0;

      refresh_time =
         0;

      previous_newest_bar_time =
         0;

      newest_bar_time =
         0;

      oldest_bar_time =
         0;

      synchronized =
         false;

      new_bar_detected =
         false;

      previous_cache_preserved =
         false;

      cache_replaced =
         false;

      succeeded =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| One independently managed timeframe cache.                       |
//+------------------------------------------------------------------+
class CFTSTimeframeCache
  {
private:
   SFTSTimeframeDescriptor  m_descriptor;
   SFTSTimeframeCacheMetadata m_metadata;

   SFTSTimeframeBar         m_bars[];

   datetime                 m_previous_newest_bar_time;

   bool                     m_initialized;

   //+------------------------------------------------------------------+
   //| Return a usable timestamp.                                      |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime value =
         TimeCurrent();

      if(value <= 0)
         value =
            TimeLocal();

      return(value);
     }

   //+------------------------------------------------------------------+
   //| Return whether index is within committed cache.                 |
   //+------------------------------------------------------------------+
   bool IsValidShift(
      const int shift)
     {
      return(
         shift >= 0 &&
         shift < m_metadata.copied_bars &&
         shift < ArraySize(m_bars));
     }

   //+------------------------------------------------------------------+
   //| Validate one temporary normalized bar array.                    |
   //+------------------------------------------------------------------+
   bool ValidateTemporaryBars(
      SFTSTimeframeBar              &bars[],
      const int                      count,
      const SFTSTimeframeEngineConfig &configuration,
      int                           &valid_bars,
      int                           &rejected_bars,
      int                           &duplicate_count,
      int                           &non_monotonic_count,
      int                           &abnormal_gap_count,
      string                        &error_message)
     {
      valid_bars =
         0;

      rejected_bars =
         0;

      duplicate_count =
         0;

      non_monotonic_count =
         0;

      abnormal_gap_count =
         0;

      error_message =
         "";

      if(count <= 0 ||
         count >
            ArraySize(bars))
        {
         error_message =
            "Temporary timeframe cache has an invalid bar count.";

         return(false);
        }

      const int expected_seconds =
         m_descriptor.seconds;

      if(expected_seconds <= 0)
        {
         error_message =
            "Timeframe descriptor contains an invalid duration.";

         return(false);
        }

      for(int i = 0;
          i < count;
          i++)
        {
         string bar_error =
            "";

         const bool bar_valid =
            FTSValidateTimeframeBar(
               bars[i],
               bar_error);

         if(!bar_valid)
           {
            rejected_bars++;

            if(configuration.validate_every_bar)
              {
               if(bars[i].high <
                     MathMax(
                        bars[i].open,
                        bars[i].close) ||
                  bars[i].low >
                     MathMin(
                        bars[i].open,
                        bars[i].close) ||
                  bars[i].high <
                     bars[i].low)
                 {
                  // Invalid OHLC accounting is incremented by the
                  // owning Engine after this method returns.
                 }
              }

            if(configuration.reject_invalid_bars)
              {
               error_message =
                  StringFormat(
                     "Invalid timeframe bar at shift %d: %s",
                     i,
                     bar_error);

               return(false);
              }

            continue;
           }

         valid_bars++;

         if(i >= count-1)
            continue;

         const datetime newer_time =
            bars[i].open_time;

         const datetime older_time =
            bars[i+1].open_time;

         if(newer_time ==
            older_time)
           {
            duplicate_count++;

            if(configuration.reject_duplicate_timestamps)
              {
               error_message =
                  StringFormat(
                     "Duplicate timeframe timestamp detected at shifts %d and %d: %s.",
                     i,
                     i+1,
                     TimeToString(
                        newer_time,
                        TIME_DATE|TIME_SECONDS));

               return(false);
              }
           }

         if(newer_time <
            older_time)
           {
            non_monotonic_count++;

            if(configuration.reject_non_monotonic_time)
              {
               error_message =
                  StringFormat(
                     "Non-monotonic timeframe timestamps detected: shift %d time=%s, shift %d time=%s.",
                     i,
                     TimeToString(
                        newer_time,
                        TIME_DATE|TIME_SECONDS),
                     i+1,
                     TimeToString(
                        older_time,
                        TIME_DATE|TIME_SECONDS));

               return(false);
              }
           }

         if(configuration.detect_abnormal_gaps &&
            newer_time >
               older_time)
           {
            const long difference =
               (long)newer_time-
               (long)older_time;

            const long maximum_expected =
               (long)expected_seconds*
               (long)configuration.maximum_gap_multiplier;

            if(difference >
               maximum_expected)
              {
               abnormal_gap_count++;

               if(configuration.reject_abnormal_gaps)
                 {
                  error_message =
                     StringFormat(
                        "Abnormal timeframe gap detected between shifts %d and %d: gap=%I64d seconds maximum=%I64d.",
                        i,
                        i+1,
                        difference,
                        maximum_expected);

                  return(false);
                 }
              }
           }
        }

      if(valid_bars <
         m_descriptor.minimum_required_bars)
        {
         error_message =
            StringFormat(
               "Timeframe cache contains insufficient valid history: valid=%d required=%d.",
               valid_bars,
               m_descriptor.minimum_required_bars);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Commit validated temporary bars transactionally.                |
   //+------------------------------------------------------------------+
   bool CommitBars(
      SFTSTimeframeBar &temporary_bars[],
      const int         count,
      string           &error_message)
     {
      error_message =
         "";

      if(count <= 0 ||
         count >
            ArraySize(temporary_bars))
        {
         error_message =
            "Cannot commit an invalid temporary timeframe cache.";

         return(false);
        }

      SFTSTimeframeBar committed[];

      const int resized =
         ArrayResize(
            committed,
            count);

      if(resized !=
         count)
        {
         error_message =
            StringFormat(
               "Unable to allocate transactional timeframe cache for %d bars.",
               count);

         return(false);
        }

      ArraySetAsSeries(
         committed,
         true);

      for(int i = 0;
          i < count;
          i++)
        {
         committed[i] =
            temporary_bars[i];
        }

      ArrayFree(
         m_bars);

      const int active_resized =
         ArrayResize(
            m_bars,
            count);

      if(active_resized !=
         count)
        {
         error_message =
            StringFormat(
               "Unable to allocate active timeframe cache for %d bars.",
               count);

         ArrayFree(
            m_bars);

         return(false);
        }

      ArraySetAsSeries(
         m_bars,
         true);

      for(int i = 0;
          i < count;
          i++)
        {
         m_bars[i] =
            committed[i];
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark failed refresh while optionally preserving old cache.      |
   //+------------------------------------------------------------------+
   void MarkRefreshFailure(
      const SFTSTimeframeEngineConfig &configuration,
      const string                     error_message,
      const datetime                   failure_time,
      SFTSTimeframeRefreshResult      &result)
     {
      m_metadata.last_failure_time =
         failure_time;

      m_metadata.last_error =
         error_message;

      if(configuration.preserve_previous_cache_on_failure &&
         m_metadata.valid &&
         m_metadata.copied_bars > 0)
        {
         m_metadata.cache_state =
            FTS_TIMEFRAME_CACHE_STALE;

         m_metadata.sync_state =
            FTS_TIMEFRAME_SYNC_STALE;

         m_metadata.health =
            FTS_TIMEFRAME_HEALTH_DEGRADED;

         result.previous_cache_preserved =
            true;

         return;
        }

      m_metadata.cache_state =
         FTS_TIMEFRAME_CACHE_FAILED;

      m_metadata.sync_state =
         FTS_TIMEFRAME_SYNC_FAILED;

      m_metadata.health =
         FTS_TIMEFRAME_HEALTH_UNHEALTHY;

      m_metadata.valid =
         false;

      m_metadata.synchronized =
         false;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTimeframeCache()
     {
      m_descriptor.Reset();
      m_metadata.Reset();

      ArrayFree(
         m_bars);

      m_previous_newest_bar_time =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize one cache from a validated descriptor.               |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      const SFTSTimeframeDescriptor  &descriptor,
      const SFTSTimeframeEngineConfig &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Timeframe cache is already initialized.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Timeframe cache symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(!FTSValidateTimeframeDescriptor(
            descriptor,
            configuration.default_history_bars,
            error_message))
         return(false);

      if(!descriptor.enabled)
        {
         error_message =
            "Disabled timeframe descriptor cannot initialize an active cache.";

         return(false);
        }

      m_descriptor =
         descriptor;

      m_metadata.Reset();

      m_metadata.symbol =
         symbol;

      m_metadata.timeframe =
         descriptor.timeframe;

      m_metadata.timeframe_seconds =
         descriptor.seconds;

      m_metadata.requested_bars =
         descriptor.requested_bars;

      m_metadata.cache_state =
         FTS_TIMEFRAME_CACHE_EMPTY;

      m_metadata.sync_state =
         FTS_TIMEFRAME_SYNC_UNKNOWN;

      m_metadata.health =
         FTS_TIMEFRAME_HEALTH_UNKNOWN;

      ArrayFree(
         m_bars);

      m_previous_newest_bar_time =
         0;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh cache transactionally from terminal history.            |
   //+------------------------------------------------------------------+
   bool Refresh(
      const SFTSTimeframeEngineConfig &configuration,
      const ulong                      refresh_cycle,
      const bool                       synchronized,
      const int                        synchronization_attempts,
      SFTSTimeframeRefreshResult      &result)
     {
      result.Reset();

      result.symbol =
         m_metadata.symbol;

      result.timeframe =
         m_metadata.timeframe;

      result.requested_bars =
         m_descriptor.requested_bars;

      result.refresh_cycle =
         refresh_cycle;

      result.synchronization_attempts =
         synchronization_attempts;

      result.synchronized =
         synchronized;

      const datetime refresh_time =
         SafeCurrentTime();

      result.refresh_time =
         refresh_time;

      if(!m_initialized)
        {
         result.error_message =
            "Timeframe cache is not initialized.";

         return(false);
        }

      if(refresh_cycle == 0)
        {
         result.error_message =
            "Timeframe refresh cycle must be greater than zero.";

         return(false);
        }

      if(!synchronized &&
         configuration.require_symbol_synchronization)
        {
         result.error_message =
            StringFormat(
               "Timeframe series is not synchronized: symbol=%s timeframe=%s.",
               m_metadata.symbol,
               EnumToString(
                  m_metadata.timeframe));

         MarkRefreshFailure(
            configuration,
            result.error_message,
            refresh_time,
            result);

         return(false);
        }

      m_metadata.cache_state =
         FTS_TIMEFRAME_CACHE_LOADING;

      m_metadata.sync_state =
         synchronized ?
         FTS_TIMEFRAME_SYNC_SYNCHRONIZED :
         FTS_TIMEFRAME_SYNC_PENDING;

      MqlRates source_rates[];

      const int resized =
         ArrayResize(
            source_rates,
            m_descriptor.requested_bars);

      if(resized !=
         m_descriptor.requested_bars)
        {
         result.error_message =
            StringFormat(
               "Unable to allocate CopyRates buffer for %d bars.",
               m_descriptor.requested_bars);

         MarkRefreshFailure(
            configuration,
            result.error_message,
            refresh_time,
            result);

         return(false);
        }

      ArraySetAsSeries(
         source_rates,
         true);

      ResetLastError();

      const int copied =
         CopyRates(
            m_metadata.symbol,
            m_metadata.timeframe,
            0,
            m_descriptor.requested_bars,
            source_rates);

      result.copied_bars =
         copied;

      if(copied <= 0)
        {
         result.error_message =
            StringFormat(
               "CopyRates failed for %s/%s. Copied=%d Error=%d.",
               m_metadata.symbol,
               EnumToString(
                  m_metadata.timeframe),
               copied,
               GetLastError());

         MarkRefreshFailure(
            configuration,
            result.error_message,
            refresh_time,
            result);

         return(false);
        }

      if(copied <
         m_descriptor.minimum_required_bars)
        {
         result.error_message =
            StringFormat(
               "CopyRates returned insufficient history for %s/%s: copied=%d required=%d.",
               m_metadata.symbol,
               EnumToString(
                  m_metadata.timeframe),
               copied,
               m_descriptor.minimum_required_bars);

         m_metadata.sync_state =
            FTS_TIMEFRAME_SYNC_INSUFFICIENT_HISTORY;

         MarkRefreshFailure(
            configuration,
            result.error_message,
            refresh_time,
            result);

         return(false);
        }

      SFTSTimeframeBar temporary_bars[];

      const int bars_resized =
         ArrayResize(
            temporary_bars,
            copied);

      if(bars_resized !=
         copied)
        {
         result.error_message =
            StringFormat(
               "Unable to allocate normalized timeframe cache for %d bars.",
               copied);

         MarkRefreshFailure(
            configuration,
            result.error_message,
            refresh_time,
            result);

         return(false);
        }

      ArraySetAsSeries(
         temporary_bars,
         true);

      int build_failures =
         0;

      string first_build_error =
         "";

      for(int shift = 0;
          shift < copied;
          shift++)
        {
         temporary_bars[shift].Reset();

         string bar_error =
            "";

         const bool built =
            FTSBuildTimeframeBar(
               m_metadata.symbol,
               m_metadata.timeframe,
               shift,
               source_rates[shift],
               temporary_bars[shift],
               bar_error);

         if(!built)
           {
            build_failures++;

            if(StringLen(
                  first_build_error) == 0)
              {
               first_build_error =
                  StringFormat(
                     "Shift %d: %s",
                     shift,
                     bar_error);
              }

            if(configuration.reject_invalid_bars)
              {
               result.rejected_bars =
                  build_failures;

               result.error_message =
                  StringFormat(
                     "Failed to normalize timeframe history: %s",
                     first_build_error);

               MarkRefreshFailure(
                  configuration,
                  result.error_message,
                  refresh_time,
                  result);

               return(false);
              }
           }
        }

      int valid_bars =
         0;

      int rejected_bars =
         0;

      int duplicate_count =
         0;

      int non_monotonic_count =
         0;

      int abnormal_gap_count =
         0;

      string validation_error =
         "";

      const bool validation_succeeded =
         ValidateTemporaryBars(
            temporary_bars,
            copied,
            configuration,
            valid_bars,
            rejected_bars,
            duplicate_count,
            non_monotonic_count,
            abnormal_gap_count,
            validation_error);

      result.valid_bars =
         valid_bars;

      result.rejected_bars =
         rejected_bars+
         build_failures;

      result.duplicate_timestamp_count =
         duplicate_count;

      result.non_monotonic_count =
         non_monotonic_count;

      result.abnormal_gap_count =
         abnormal_gap_count;

      if(!validation_succeeded)
        {
         result.error_message =
            validation_error;

         MarkRefreshFailure(
            configuration,
            result.error_message,
            refresh_time,
            result);

         return(false);
        }

      const datetime previous_newest =
         m_metadata.newest_bar_time;

      result.previous_newest_bar_time =
         previous_newest;

      string commit_error =
         "";

      if(!CommitBars(
            temporary_bars,
            copied,
            commit_error))
        {
         result.error_message =
            commit_error;

         MarkRefreshFailure(
            configuration,
            result.error_message,
            refresh_time,
            result);

         return(false);
        }

      m_previous_newest_bar_time =
         previous_newest;

      m_metadata.requested_bars =
         m_descriptor.requested_bars;

      m_metadata.copied_bars =
         copied;

      m_metadata.valid_bars =
         valid_bars;

      m_metadata.newest_bar_time =
         m_bars[0].open_time;

      m_metadata.oldest_bar_time =
         m_bars[copied-1].open_time;

      m_metadata.last_refresh_time =
         refresh_time;

      m_metadata.last_success_time =
         refresh_time;

      m_metadata.refresh_cycle =
         refresh_cycle;

      m_metadata.synchronized =
         synchronized;

      m_metadata.contains_forming_bar =
         (copied > 0 &&
          m_bars[0].forming);

      m_metadata.new_bar_detected =
         (previous_newest > 0 &&
          m_metadata.newest_bar_time >
             previous_newest);

      m_metadata.cache_state =
         FTS_TIMEFRAME_CACHE_READY;

      m_metadata.sync_state =
         synchronized ?
         FTS_TIMEFRAME_SYNC_SYNCHRONIZED :
         FTS_TIMEFRAME_SYNC_PENDING;

      m_metadata.health =
         FTS_TIMEFRAME_HEALTH_HEALTHY;

      m_metadata.valid =
         true;

      m_metadata.last_error =
         "";

      result.committed_bars =
         copied;

      result.newest_bar_time =
         m_metadata.newest_bar_time;

      result.oldest_bar_time =
         m_metadata.oldest_bar_time;

      result.new_bar_detected =
         m_metadata.new_bar_detected;

      result.cache_replaced =
         true;

      result.succeeded =
         true;

      result.error_message =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve one normalized bar by shift.                           |
   //+------------------------------------------------------------------+
   bool GetBar(
      const int             shift,
      const bool            require_closed,
      const bool            require_fresh,
      SFTSTimeframeBar     &bar,
      string               &error_message)
     {
      bar.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Timeframe cache is not initialized.";

         return(false);
        }

      if(!m_metadata.valid)
        {
         error_message =
            "Timeframe cache is invalid.";

         return(false);
        }

      if(require_fresh &&
         m_metadata.cache_state !=
            FTS_TIMEFRAME_CACHE_READY)
        {
         error_message =
            StringFormat(
               "Timeframe cache is not fresh. State=%s.",
               FTSTimeframeCacheStateToString(
                  m_metadata.cache_state));

         return(false);
        }

      if(!IsValidShift(
            shift))
        {
         error_message =
            StringFormat(
               "Timeframe cache shift %d is unavailable. CachedBars=%d.",
               shift,
               m_metadata.copied_bars);

         return(false);
        }

      if(require_closed &&
         shift == 0)
        {
         error_message =
            "Closed-bar access cannot use shift zero.";

         return(false);
        }

      bar =
         m_bars[shift];

      if(require_closed &&
         bar.forming)
        {
         error_message =
            "Requested timeframe bar is still forming.";

         bar.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy a contiguous range of cached bars.                         |
   //+------------------------------------------------------------------+
   bool CopyBars(
      const int             start_shift,
      const int             requested_count,
      const bool            require_closed,
      const bool            require_fresh,
      SFTSTimeframeBar     &destination[],
      int                  &copied_count,
      string               &error_message)
     {
      copied_count =
         0;

      error_message =
         "";

      ArrayFree(
         destination);

      if(!m_initialized)
        {
         error_message =
            "Timeframe cache is not initialized.";

         return(false);
        }

      if(start_shift < 0)
        {
         error_message =
            "Timeframe range start shift cannot be negative.";

         return(false);
        }

      if(requested_count <= 0)
        {
         error_message =
            "Timeframe range requested count must be positive.";

         return(false);
        }

      if(require_closed &&
         start_shift == 0)
        {
         error_message =
            "Closed-bar range cannot begin at shift zero.";

         return(false);
        }

      const long final_shift =
         (long)start_shift+
         (long)requested_count-
         1;

      if(final_shift >=
         (long)m_metadata.copied_bars)
        {
         error_message =
            StringFormat(
               "Requested timeframe range exceeds cache: start=%d count=%d cached=%d.",
               start_shift,
               requested_count,
               m_metadata.copied_bars);

         return(false);
        }

      if(require_fresh &&
         m_metadata.cache_state !=
            FTS_TIMEFRAME_CACHE_READY)
        {
         error_message =
            "Timeframe range requires a fresh cache.";

         return(false);
        }

      const int resized =
         ArrayResize(
            destination,
            requested_count);

      if(resized !=
         requested_count)
        {
         error_message =
            StringFormat(
               "Unable to allocate destination range for %d timeframe bars.",
               requested_count);

         return(false);
        }

      ArraySetAsSeries(
         destination,
         true);

      for(int i = 0;
          i < requested_count;
          i++)
        {
         const int source_shift =
            start_shift+i;

         if(!IsValidShift(
               source_shift))
           {
            ArrayFree(
               destination);

            copied_count =
               0;

            error_message =
               StringFormat(
                  "Timeframe range source shift %d is unavailable.",
                  source_shift);

            return(false);
           }

         if(require_closed &&
            m_bars[source_shift].forming)
           {
            ArrayFree(
               destination);

            copied_count =
               0;

            error_message =
               StringFormat(
                  "Timeframe range contains a forming bar at shift %d.",
                  source_shift);

            return(false);
           }

         destination[i] =
            m_bars[source_shift];

         copied_count =
            i+1;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find cached bar by exact opening timestamp.                     |
   //+------------------------------------------------------------------+
   int FindExactOpenTime(
      const datetime open_time)
     {
      if(!m_initialized ||
         !m_metadata.valid ||
         open_time <= 0)
         return(
            FTS_TIMEFRAME_INVALID_SHIFT);

      int left =
         0;

      int right =
         m_metadata.copied_bars-1;

      while(left <= right)
        {
         const int middle =
            left+
            (right-left)/2;

         const datetime current =
            m_bars[middle].open_time;

         if(current ==
            open_time)
            return(middle);

         // Series order is descending by time:
         // lower shift means newer timestamp.
         if(current >
            open_time)
           {
            left =
               middle+1;
           }
         else
           {
            right =
               middle-1;
           }
        }

      return(
         FTS_TIMEFRAME_INVALID_SHIFT);
     }

   //+------------------------------------------------------------------+
   //| Find nearest cached bar whose open time is not after timestamp. |
   //+------------------------------------------------------------------+
   int FindNearestOlderOpenTime(
      const datetime timestamp)
     {
      if(!m_initialized ||
         !m_metadata.valid ||
         timestamp <= 0)
         return(
            FTS_TIMEFRAME_INVALID_SHIFT);

      int left =
         0;

      int right =
         m_metadata.copied_bars-1;

      int candidate =
         FTS_TIMEFRAME_INVALID_SHIFT;

      while(left <= right)
        {
         const int middle =
            left+
            (right-left)/2;

         const datetime current =
            m_bars[middle].open_time;

         if(current <=
            timestamp)
           {
            candidate =
               middle;

            right =
               middle-1;
           }
         else
           {
            left =
               middle+1;
           }
        }

      return(candidate);
     }

   //+------------------------------------------------------------------+
   //| Mark cache stale without removing committed bars.               |
   //+------------------------------------------------------------------+
   void MarkStale(
      const string reason)
     {
      if(!m_initialized)
         return;

      if(m_metadata.valid &&
         m_metadata.copied_bars > 0)
        {
         m_metadata.cache_state =
            FTS_TIMEFRAME_CACHE_STALE;

         m_metadata.sync_state =
            FTS_TIMEFRAME_SYNC_STALE;

         m_metadata.health =
            FTS_TIMEFRAME_HEALTH_DEGRADED;
        }

      m_metadata.last_error =
         reason;
     }

   //+------------------------------------------------------------------+
   //| Reset cache while retaining descriptor configuration.           |
   //+------------------------------------------------------------------+
   void ResetCache()
     {
      if(!m_initialized)
         return;

      const string symbol =
         m_metadata.symbol;

      const ENUM_TIMEFRAMES timeframe =
         m_metadata.timeframe;

      const int seconds =
         m_metadata.timeframe_seconds;

      const int requested_bars =
         m_metadata.requested_bars;

      ArrayFree(
         m_bars);

      m_metadata.Reset();

      m_metadata.symbol =
         symbol;

      m_metadata.timeframe =
         timeframe;

      m_metadata.timeframe_seconds =
         seconds;

      m_metadata.requested_bars =
         requested_bars;

      m_previous_newest_bar_time =
         0;
     }

   //+------------------------------------------------------------------+
   //| Fully shut down cache.                                          |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ArrayFree(
         m_bars);

      m_descriptor.Reset();
      m_metadata.Reset();

      m_previous_newest_bar_time =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return descriptor.                                              |
   //+------------------------------------------------------------------+
   SFTSTimeframeDescriptor Descriptor()
     {
      return(m_descriptor);
     }

   //+------------------------------------------------------------------+
   //| Return metadata.                                                |
   //+------------------------------------------------------------------+
   SFTSTimeframeCacheMetadata Metadata()
     {
      return(m_metadata);
     }

   //+------------------------------------------------------------------+
   //| Return cache initialization state.                              |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return cache validity.                                          |
   //+------------------------------------------------------------------+
   bool IsValid()
     {
      return(
         m_initialized &&
         m_metadata.valid &&
         m_metadata.copied_bars > 0 &&
         ArraySize(m_bars) ==
            m_metadata.copied_bars);
     }

   //+------------------------------------------------------------------+
   //| Return cache freshness.                                         |
   //+------------------------------------------------------------------+
   bool IsFresh()
     {
      return(
         IsValid() &&
         m_metadata.cache_state ==
            FTS_TIMEFRAME_CACHE_READY);
     }

   //+------------------------------------------------------------------+
   //| Return configured timeframe.                                    |
   //+------------------------------------------------------------------+
   ENUM_TIMEFRAMES Timeframe()
     {
      return(
         m_descriptor.timeframe);
     }

   //+------------------------------------------------------------------+
   //| Return committed bar count.                                     |
   //+------------------------------------------------------------------+
   int Count()
     {
      return(
         m_metadata.copied_bars);
     }

   //+------------------------------------------------------------------+
   //| Return newest cached bar time.                                  |
   //+------------------------------------------------------------------+
   datetime NewestBarTime()
     {
      return(
         m_metadata.newest_bar_time);
     }

   //+------------------------------------------------------------------+
   //| Return oldest cached bar time.                                  |
   //+------------------------------------------------------------------+
   datetime OldestBarTime()
     {
      return(
         m_metadata.oldest_bar_time);
     }

   //+------------------------------------------------------------------+
   //| Return whether last successful refresh detected a new bar.      |
   //+------------------------------------------------------------------+
   bool NewBarDetected()
     {
      return(
         m_metadata.new_bar_detected);
     }
  };

//+------------------------------------------------------------------+
//| Fixed-capacity collection of timeframe caches.                   |
//+------------------------------------------------------------------+
class CFTSTimeframeCacheRegistry
  {
private:
   CFTSTimeframeCache m_caches[
      FTS_MAX_TIMEFRAME_CONTEXTS];

   int                m_capacity;
   int                m_count;

   bool               m_initialized;

   //+------------------------------------------------------------------+
   //| Return whether cache index is valid.                            |
   //+------------------------------------------------------------------+
   bool IsValidIndex(
      const int index)
     {
      return(
         index >= 0 &&
         index < m_count);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTimeframeCacheRegistry()
     {
      m_capacity =
         0;

      m_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize fixed-capacity registry.                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      const int capacity,
      string   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Timeframe cache registry is already initialized.";

         return(false);
        }

      if(capacity < 1 ||
         capacity >
            FTS_MAX_TIMEFRAME_CONTEXTS)
        {
         error_message =
            StringFormat(
               "Timeframe cache registry capacity must be between 1 and %d.",
               FTS_MAX_TIMEFRAME_CONTEXTS);

         return(false);
        }

      for(int i = 0;
          i <
             FTS_MAX_TIMEFRAME_CONTEXTS;
          i++)
        {
         m_caches[i].Shutdown();
        }

      m_capacity =
         capacity;

      m_count =
         0;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find cache by explicit timeframe.                               |
   //+------------------------------------------------------------------+
   int Find(
      const ENUM_TIMEFRAMES timeframe)
     {
      if(!m_initialized)
         return(
            FTS_TIMEFRAME_INVALID_INDEX);

      const ENUM_TIMEFRAMES resolved =
         FTSResolveTimeframe(
            timeframe);

      for(int i = 0;
          i < m_count;
          i++)
        {
         if(m_caches[i].Timeframe() ==
            resolved)
            return(i);
        }

      return(
         FTS_TIMEFRAME_INVALID_INDEX);
     }

   //+------------------------------------------------------------------+
   //| Register or reuse one timeframe cache.                          |
   //+------------------------------------------------------------------+
   bool Register(
      const string                    symbol,
      const SFTSTimeframeDescriptor  &descriptor,
      const SFTSTimeframeEngineConfig &configuration,
      int                            &context_index,
      bool                           &duplicate,
      string                         &error_message)
     {
      context_index =
         FTS_TIMEFRAME_INVALID_INDEX;

      duplicate =
         false;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Timeframe cache registry is not initialized.";

         return(false);
        }

      if(!FTSValidateTimeframeDescriptor(
            descriptor,
            configuration.default_history_bars,
            error_message))
         return(false);

      const int existing =
         Find(
            descriptor.timeframe);

      if(existing >= 0)
        {
         context_index =
            existing;

         duplicate =
            true;

         return(true);
        }

      if(m_count >=
         m_capacity)
        {
         error_message =
            StringFormat(
               "Timeframe cache registry capacity of %d has been reached.",
               m_capacity);

         return(false);
        }

      const int target_index =
         m_count;

      if(!m_caches[target_index].Initialize(
            symbol,
            descriptor,
            configuration,
            error_message))
         return(false);

      m_count++;

      context_index =
         target_index;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh one registered cache.                                   |
   //+------------------------------------------------------------------+
   bool RefreshAt(
      const int                       context_index,
      const SFTSTimeframeEngineConfig &configuration,
      const ulong                     refresh_cycle,
      const bool                      synchronized,
      const int                       synchronization_attempts,
      SFTSTimeframeRefreshResult      &result,
      string                          &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!IsValidIndex(
            context_index))
        {
         error_message =
            "Invalid timeframe cache registry index.";

         result.error_message =
            error_message;

         return(false);
        }

      result.context_index =
         context_index;

      const bool refreshed =
         m_caches[context_index].Refresh(
            configuration,
            refresh_cycle,
            synchronized,
            synchronization_attempts,
            result);

      result.context_index =
         context_index;

      if(!refreshed)
        {
         error_message =
            result.error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve one bar from registered cache.                         |
   //+------------------------------------------------------------------+
   bool GetBarAt(
      const int             context_index,
      const int             shift,
      const bool            require_closed,
      const bool            require_fresh,
      SFTSTimeframeBar     &bar,
      string               &error_message)
     {
      bar.Reset();

      error_message =
         "";

      if(!IsValidIndex(
            context_index))
        {
         error_message =
            "Invalid timeframe cache registry index.";

         return(false);
        }

      return(
         m_caches[context_index].GetBar(
            shift,
            require_closed,
            require_fresh,
            bar,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve one bar by timeframe.                                  |
   //+------------------------------------------------------------------+
   bool GetBar(
      const ENUM_TIMEFRAMES timeframe,
      const int             shift,
      const bool            require_closed,
      const bool            require_fresh,
      SFTSTimeframeBar     &bar,
      string               &error_message)
     {
      bar.Reset();

      error_message =
         "";

      const int index =
         Find(
            timeframe);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "Timeframe %s is not registered.",
               EnumToString(
                  FTSResolveTimeframe(
                     timeframe)));

         return(false);
        }

      return(
         GetBarAt(
            index,
            shift,
            require_closed,
            require_fresh,
            bar,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy cached range by registry index.                            |
   //+------------------------------------------------------------------+
   bool CopyBarsAt(
      const int             context_index,
      const int             start_shift,
      const int             requested_count,
      const bool            require_closed,
      const bool            require_fresh,
      SFTSTimeframeBar     &destination[],
      int                  &copied_count,
      string               &error_message)
     {
      copied_count =
         0;

      error_message =
         "";

      ArrayFree(
         destination);

      if(!IsValidIndex(
            context_index))
        {
         error_message =
            "Invalid timeframe cache registry index.";

         return(false);
        }

      return(
         m_caches[context_index].CopyBars(
            start_shift,
            requested_count,
            require_closed,
            require_fresh,
            destination,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Find exact cached opening timestamp.                            |
   //+------------------------------------------------------------------+
   int FindExactOpenTimeAt(
      const int      context_index,
      const datetime open_time)
     {
      if(!IsValidIndex(
            context_index))
         return(
            FTS_TIMEFRAME_INVALID_SHIFT);

      return(
         m_caches[context_index]
            .FindExactOpenTime(
               open_time));
     }

   //+------------------------------------------------------------------+
   //| Find nearest older cached opening timestamp.                    |
   //+------------------------------------------------------------------+
   int FindNearestOlderOpenTimeAt(
      const int      context_index,
      const datetime timestamp)
     {
      if(!IsValidIndex(
            context_index))
         return(
            FTS_TIMEFRAME_INVALID_SHIFT);

      return(
         m_caches[context_index]
            .FindNearestOlderOpenTime(
               timestamp));
     }

   //+------------------------------------------------------------------+
   //| Return one cache metadata snapshot.                             |
   //+------------------------------------------------------------------+
   bool MetadataAt(
      const int                    context_index,
      SFTSTimeframeCacheMetadata &metadata)
     {
      metadata.Reset();

      if(!IsValidIndex(
            context_index))
         return(false);

      metadata =
         m_caches[context_index]
            .Metadata();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return one descriptor.                                          |
   //+------------------------------------------------------------------+
   bool DescriptorAt(
      const int                   context_index,
      SFTSTimeframeDescriptor   &descriptor)
     {
      descriptor.Reset();

      if(!IsValidIndex(
            context_index))
         return(false);

      descriptor =
         m_caches[context_index]
            .Descriptor();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark every cache stale.                                         |
   //+------------------------------------------------------------------+
   void MarkAllStale(
      const string reason)
     {
      if(!m_initialized)
         return;

      for(int i = 0;
          i < m_count;
          i++)
        {
         m_caches[i].MarkStale(
            reason);
        }
     }

   //+------------------------------------------------------------------+
   //| Reset all cache contents while keeping registrations.           |
   //+------------------------------------------------------------------+
   void ResetCaches()
     {
      if(!m_initialized)
         return;

      for(int i = 0;
          i < m_count;
          i++)
        {
         m_caches[i].ResetCache();
        }
     }

   //+------------------------------------------------------------------+
   //| Shut down all caches and clear registrations.                   |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      for(int i = 0;
          i <
             FTS_MAX_TIMEFRAME_CONTEXTS;
          i++)
        {
         m_caches[i].Shutdown();
        }

      m_capacity =
         0;

      m_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return registry initialization state.                           |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return registered cache count.                                  |
   //+------------------------------------------------------------------+
   int Count()
     {
      return(m_count);
     }

   //+------------------------------------------------------------------+
   //| Return capacity.                                                |
   //+------------------------------------------------------------------+
   int Capacity()
     {
      return(m_capacity);
     }

   //+------------------------------------------------------------------+
   //| Count synchronized caches.                                      |
   //+------------------------------------------------------------------+
   int SynchronizedCount()
     {
      int count =
         0;

      for(int i = 0;
          i < m_count;
          i++)
        {
         const SFTSTimeframeCacheMetadata metadata =
            m_caches[i].Metadata();

         if(metadata.synchronized &&
            metadata.sync_state ==
               FTS_TIMEFRAME_SYNC_SYNCHRONIZED)
            count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Count ready caches.                                             |
   //+------------------------------------------------------------------+
   int ReadyCount()
     {
      int count =
         0;

      for(int i = 0;
          i < m_count;
          i++)
        {
         if(m_caches[i].IsFresh())
            count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Count stale caches.                                             |
   //+------------------------------------------------------------------+
   int StaleCount()
     {
      int count =
         0;

      for(int i = 0;
          i < m_count;
          i++)
        {
         const SFTSTimeframeCacheMetadata metadata =
            m_caches[i].Metadata();

         if(metadata.cache_state ==
            FTS_TIMEFRAME_CACHE_STALE)
            count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Count failed caches.                                            |
   //+------------------------------------------------------------------+
   int FailedCount()
     {
      int count =
         0;

      for(int i = 0;
          i < m_count;
          i++)
        {
         const SFTSTimeframeCacheMetadata metadata =
            m_caches[i].Metadata();

         if(metadata.cache_state ==
               FTS_TIMEFRAME_CACHE_FAILED ||
            metadata.sync_state ==
               FTS_TIMEFRAME_SYNC_FAILED)
            count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Return total committed bars across all caches.                  |
   //+------------------------------------------------------------------+
   int TotalCachedBars()
     {
      int total =
         0;

      for(int i = 0;
          i < m_count;
          i++)
        {
         total +=
            m_caches[i].Count();
        }

      return(total);
     }

   //+------------------------------------------------------------------+
   //| Return total valid bars across all caches.                      |
   //+------------------------------------------------------------------+
   int TotalValidBars()
     {
      int total =
         0;

      for(int i = 0;
          i < m_count;
          i++)
        {
         const SFTSTimeframeCacheMetadata metadata =
            m_caches[i].Metadata();

         total +=
            metadata.valid_bars;
        }

      return(total);
     }

   //+------------------------------------------------------------------+
   //| Return whether every required cache is ready.                   |
   //+------------------------------------------------------------------+
   bool RequiredCachesReady()
     {
      if(!m_initialized)
         return(false);

      for(int i = 0;
          i < m_count;
          i++)
        {
         const SFTSTimeframeDescriptor descriptor =
            m_caches[i].Descriptor();

         if(!descriptor.required)
            continue;

         if(!m_caches[i].IsFresh())
            return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether every registered cache is ready.                 |
   //+------------------------------------------------------------------+
   bool AllCachesReady()
     {
      if(!m_initialized)
         return(false);

      if(m_count <= 0)
         return(false);

      for(int i = 0;
          i < m_count;
          i++)
        {
         if(!m_caches[i].IsFresh())
            return(false);
        }

      return(true);
     }
  };
  
  //+------------------------------------------------------------------+
//| Result of one synchronization operation.                         |
//+------------------------------------------------------------------+
struct SFTSTimeframeSynchronizationResult
  {
   string                       symbol;
   ENUM_TIMEFRAMES              timeframe;

   int                          required_bars;
   int                          available_bars;
   int                          attempts;

   bool                         terminal_synchronized;
   bool                         history_sufficient;
   bool                         succeeded;

   ENUM_FTS_TIMEFRAME_SYNC_STATE state;

   datetime                     check_time;

   string                       error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      required_bars =
         0;

      available_bars =
         0;

      attempts =
         0;

      terminal_synchronized =
         false;

      history_sufficient =
         false;

      succeeded =
         false;

      state =
         FTS_TIMEFRAME_SYNC_UNKNOWN;

      check_time =
         0;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Bounded terminal-series synchronizer.                            |
//+------------------------------------------------------------------+
class CFTSTimeframeSynchronizer
  {
private:
   string m_symbol;

   bool   m_require_symbol_synchronization;
   bool   m_enable_synchronous_warmup;

   int    m_retry_attempts;
   int    m_retry_delay_milliseconds;

   bool   m_initialized;

   //+------------------------------------------------------------------+
   //| Return a usable current timestamp.                              |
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
   //| Execute bounded delay.                                          |
   //+------------------------------------------------------------------+
   void RetryDelay()
     {
      if(!m_enable_synchronous_warmup)
         return;

      if(m_retry_delay_milliseconds <= 0)
         return;

      Sleep(
         m_retry_delay_milliseconds);
     }

   //+------------------------------------------------------------------+
   //| Read current terminal-series state once.                        |
   //+------------------------------------------------------------------+
   bool CheckSeriesState(
      const ENUM_TIMEFRAMES timeframe,
      const int             required_bars,
      bool                 &terminal_synchronized,
      int                  &available_bars,
      int                  &terminal_error,
      string               &error_message)
     {
      terminal_synchronized =
         false;

      available_bars =
         0;

      terminal_error =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Timeframe synchronizer is not initialized.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved))
        {
         error_message =
            "Cannot synchronize an invalid timeframe.";

         return(false);
        }

      if(required_bars < 1)
        {
         error_message =
            "Required synchronization history must be positive.";

         return(false);
        }

      ResetLastError();

      long synchronized_value =
         0;

      const bool property_read =
         SeriesInfoInteger(
            m_symbol,
            resolved,
            SERIES_SYNCHRONIZED,
            synchronized_value);

      terminal_error =
         GetLastError();

      if(property_read)
        {
         terminal_synchronized =
            (synchronized_value != 0);
        }
      else
        {
         terminal_synchronized =
            false;
        }

      ResetLastError();

      available_bars =
         Bars(
            m_symbol,
            resolved);

      const int bars_error =
         GetLastError();

      if(available_bars < 0)
         available_bars = 0;

      if(!property_read &&
         terminal_error == 0)
        {
         terminal_error =
            bars_error;
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTimeframeSynchronizer()
     {
      m_symbol =
         "";

      m_require_symbol_synchronization =
         true;

      m_enable_synchronous_warmup =
         true;

      m_retry_attempts =
         1;

      m_retry_delay_milliseconds =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize synchronizer.                                        |
   //+------------------------------------------------------------------+
   bool Initialize(
      const SFTSTimeframeEngineConfig &configuration,
      string                          &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Timeframe synchronizer is already initialized.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         configuration.symbol;

      m_require_symbol_synchronization =
         configuration.require_symbol_synchronization;

      m_enable_synchronous_warmup =
         configuration.enable_synchronous_warmup;

      m_retry_attempts =
         configuration.synchronization_retry_attempts;

      m_retry_delay_milliseconds =
         configuration
            .synchronization_retry_delay_milliseconds;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down synchronizer.                                         |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_require_symbol_synchronization =
         true;

      m_enable_synchronous_warmup =
         true;

      m_retry_attempts =
         1;

      m_retry_delay_milliseconds =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Synchronize one timeframe with bounded polling.                 |
   //+------------------------------------------------------------------+
   bool Synchronize(
      const ENUM_TIMEFRAMES           timeframe,
      const int                       required_bars,
      SFTSTimeframeEngineStatistics  &statistics,
      SFTSTimeframeSynchronizationResult &result)
     {
      result.Reset();

      result.symbol =
         m_symbol;

      result.timeframe =
         FTSResolveTimeframe(
            timeframe);

      result.required_bars =
         required_bars;

      result.check_time =
         SafeCurrentTime();

      if(!m_initialized)
        {
         result.state =
            FTS_TIMEFRAME_SYNC_FAILED;

         result.error_message =
            "Timeframe synchronizer is not initialized.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            result.timeframe))
        {
         result.state =
            FTS_TIMEFRAME_SYNC_FAILED;

         result.error_message =
            "Synchronization request contains an invalid timeframe.";

         return(false);
        }

      if(required_bars < 1)
        {
         result.state =
            FTS_TIMEFRAME_SYNC_FAILED;

         result.error_message =
            "Synchronization required bars must be positive.";

         return(false);
        }

      statistics.synchronization_attempts++;

      const int attempts =
         m_enable_synchronous_warmup ?
         m_retry_attempts :
         1;

      int last_terminal_error =
         0;

      for(int attempt = 1;
          attempt <= attempts;
          attempt++)
        {
         bool terminal_synchronized =
            false;

         int available_bars =
            0;

         int terminal_error =
            0;

         string state_error =
            "";

         const bool checked =
            CheckSeriesState(
               result.timeframe,
               required_bars,
               terminal_synchronized,
               available_bars,
               terminal_error,
               state_error);

         result.attempts =
            attempt;

         result.terminal_synchronized =
            terminal_synchronized;

         result.available_bars =
            available_bars;

         result.history_sufficient =
            (available_bars >=
             required_bars);

         last_terminal_error =
            terminal_error;

         const bool synchronization_acceptable =
            (!m_require_symbol_synchronization ||
             terminal_synchronized);

         if(checked &&
            synchronization_acceptable &&
            result.history_sufficient)
           {
            result.state =
               terminal_synchronized ?
               FTS_TIMEFRAME_SYNC_SYNCHRONIZED :
               FTS_TIMEFRAME_SYNC_PENDING;

            result.succeeded =
               true;

            result.error_message =
               "";

            statistics.successful_synchronizations++;

            if(attempt > 1)
              {
               statistics
                  .synchronization_success_after_retry++;
              }

            statistics.last_synchronization_time =
               result.check_time;

            statistics.last_success_time =
               result.check_time;

            statistics.last_error =
               "";

            return(true);
           }

         if(attempt < attempts)
           {
            statistics.synchronization_retry_events++;

            RetryDelay();
           }
        }

      statistics.failed_synchronizations++;

      statistics.synchronization_timeouts++;

      statistics.last_failure_time =
         result.check_time;

      if(result.available_bars <
         required_bars)
        {
         result.state =
            FTS_TIMEFRAME_SYNC_INSUFFICIENT_HISTORY;

         result.error_message =
            StringFormat(
               "Timeframe history is insufficient after %d attempt(s): symbol=%s timeframe=%s available=%d required=%d synchronized=%s error=%d.",
               result.attempts,
               result.symbol,
               EnumToString(
                  result.timeframe),
               result.available_bars,
               required_bars,
               result.terminal_synchronized ?
                  "true" :
                  "false",
               last_terminal_error);
        }
      else
        {
         result.state =
            FTS_TIMEFRAME_SYNC_PENDING;

         result.error_message =
            StringFormat(
               "Timeframe series did not synchronize after %d attempt(s): symbol=%s timeframe=%s available=%d required=%d error=%d.",
               result.attempts,
               result.symbol,
               EnumToString(
                  result.timeframe),
               result.available_bars,
               required_bars,
               last_terminal_error);
        }

      statistics.last_error =
         result.error_message;

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return configured retry attempts.                               |
   //+------------------------------------------------------------------+
   int RetryAttempts()
     {
      return(m_retry_attempts);
     }

   //+------------------------------------------------------------------+
   //| Return configured retry delay.                                  |
   //+------------------------------------------------------------------+
   int RetryDelayMilliseconds()
     {
      return(m_retry_delay_milliseconds);
     }
  };

//+------------------------------------------------------------------+
//| Cached and terminal-assisted timeframe mapper.                   |
//+------------------------------------------------------------------+
class CFTSTimeframeMapper
  {
private:
   CFTSTimeframeCacheRegistry *m_registry;

   string                      m_symbol;

   bool                        m_log_mapping_failures;
   bool                        m_initialized;

   //+------------------------------------------------------------------+
   //| Return a usable timestamp.                                      |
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
   //| Validate target cache and obtain its context index.             |
   //+------------------------------------------------------------------+
   bool ResolveTargetContext(
      const ENUM_TIMEFRAMES target_timeframe,
      int                  &context_index,
      string               &error_message)
     {
      context_index =
         FTS_TIMEFRAME_INVALID_INDEX;

      error_message =
         "";

      if(!m_initialized ||
         m_registry == NULL)
        {
         error_message =
            "Timeframe mapper is not initialized.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved =
         FTSResolveTimeframe(
            target_timeframe);

      if(!FTSIsValidTimeframe(
            resolved))
        {
         error_message =
            "Target timeframe is invalid.";

         return(false);
        }

      context_index =
         m_registry.Find(
            resolved);

      if(context_index < 0)
        {
         error_message =
            StringFormat(
               "Target timeframe %s is not registered.",
               EnumToString(
                  resolved));

         return(false);
        }

      SFTSTimeframeCacheMetadata metadata;
      metadata.Reset();

      if(!m_registry.MetadataAt(
            context_index,
            metadata))
        {
         error_message =
            "Unable to retrieve target timeframe metadata.";

         return(false);
        }

      if(!metadata.valid ||
         metadata.copied_bars <= 0)
        {
         error_message =
            StringFormat(
               "Target timeframe cache is unavailable: timeframe=%s state=%s.",
               EnumToString(
                  resolved),
               FTSTimeframeCacheStateToString(
                  metadata.cache_state));

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate one mapped cache shift and populate result.            |
   //+------------------------------------------------------------------+
   bool BuildMappingResult(
      const int                            context_index,
      const ENUM_TIMEFRAMES                source_timeframe,
      const ENUM_TIMEFRAMES                target_timeframe,
      const datetime                       requested_time,
      const ENUM_FTS_TIMEFRAME_MAPPING_MODE mapping_mode,
      const int                            target_shift,
      const bool                           require_closed,
      SFTSTimeframeMappingResult          &result,
      string                              &error_message)
     {
      error_message =
         "";

      if(target_shift < 0)
        {
         error_message =
            "Mapped target shift is invalid.";

         return(false);
        }

      SFTSTimeframeBar mapped_bar;
      mapped_bar.Reset();

      if(!m_registry.GetBarAt(
            context_index,
            target_shift,
            require_closed,
            false,
            mapped_bar,
            error_message))
         return(false);

      if(requested_time <
            mapped_bar.open_time ||
         requested_time >=
            mapped_bar.close_time)
        {
         error_message =
            StringFormat(
               "Mapped target bar does not contain the requested timestamp: requested=%s open=%s close=%s shift=%d.",
               TimeToString(
                  requested_time,
                  TIME_DATE|TIME_SECONDS),
               TimeToString(
                  mapped_bar.open_time,
                  TIME_DATE|TIME_SECONDS),
               TimeToString(
                  mapped_bar.close_time,
                  TIME_DATE|TIME_SECONDS),
               target_shift);

         return(false);
        }

      result.symbol =
         m_symbol;

      result.source_timeframe =
         FTSResolveTimeframe(
            source_timeframe);

      result.target_timeframe =
         FTSResolveTimeframe(
            target_timeframe);

      result.requested_time =
         requested_time;

      result.mapped_open_time =
         mapped_bar.open_time;

      result.mapped_close_time =
         mapped_bar.close_time;

      result.target_shift =
         target_shift;

      result.mapping_mode =
         mapping_mode;

      result.exact_match =
         (mapped_bar.open_time ==
          requested_time);

      result.closed_bar =
         !mapped_bar.forming;

      result.valid =
         true;

      result.error_message =
         "";

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTimeframeMapper()
     {
      m_registry =
         NULL;

      m_symbol =
         "";

      m_log_mapping_failures =
         false;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize mapper.                                              |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSTimeframeCacheRegistry    *registry,
      const SFTSTimeframeEngineConfig &configuration,
      string                        &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Timeframe mapper is already initialized.";

         return(false);
        }

      if(registry == NULL)
        {
         error_message =
            "Timeframe cache registry pointer cannot be null.";

         return(false);
        }

      if(!registry.IsInitialized())
        {
         error_message =
            "Timeframe cache registry must be initialized before the mapper.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_registry =
         registry;

      m_symbol =
         configuration.symbol;

      m_log_mapping_failures =
         configuration.log_mapping_failures;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down mapper.                                               |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_registry =
         NULL;

      m_symbol =
         "";

      m_log_mapping_failures =
         false;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Map timestamp to target timeframe using cache first.            |
   //+------------------------------------------------------------------+
   bool MapByTime(
      const ENUM_TIMEFRAMES                 source_timeframe,
      const ENUM_TIMEFRAMES                 target_timeframe,
      const datetime                        requested_time,
      const ENUM_FTS_TIMEFRAME_MAPPING_MODE mapping_mode,
      const bool                            require_closed,
      const bool                            allow_terminal_fallback,
      SFTSTimeframeEngineStatistics        &statistics,
      SFTSTimeframeMappingResult           &result)
     {
      result.Reset();

      result.symbol =
         m_symbol;

      result.source_timeframe =
         FTSResolveTimeframe(
            source_timeframe);

      result.target_timeframe =
         FTSResolveTimeframe(
            target_timeframe);

      result.requested_time =
         requested_time;

      result.mapping_mode =
         mapping_mode;

      statistics.mapping_attempts++;

      statistics.last_mapping_time =
         SafeCurrentTime();

      if(!m_initialized ||
         m_registry == NULL)
        {
         result.error_message =
            "Timeframe mapper is not initialized.";

         statistics.failed_mappings++;

         statistics.last_failure_time =
            statistics.last_mapping_time;

         statistics.last_error =
            result.error_message;

         return(false);
        }

      if(!FTSIsValidTimeframe(
            result.source_timeframe) ||
         !FTSIsValidTimeframe(
            result.target_timeframe))
        {
         result.error_message =
            "Timeframe mapping request contains an invalid timeframe.";

         statistics.failed_mappings++;

         statistics.last_failure_time =
            statistics.last_mapping_time;

         statistics.last_error =
            result.error_message;

         return(false);
        }

      if(requested_time <= 0)
        {
         result.error_message =
            "Timeframe mapping timestamp must be positive.";

         statistics.failed_mappings++;

         statistics.last_failure_time =
            statistics.last_mapping_time;

         statistics.last_error =
            result.error_message;

         return(false);
        }

      if((int)mapping_mode <
            (int)FTS_TIMEFRAME_MAPPING_EXACT ||
         (int)mapping_mode >
            (int)FTS_TIMEFRAME_MAPPING_NEAREST_OLDER)
        {
         result.error_message =
            "Timeframe mapping mode is invalid.";

         statistics.failed_mappings++;

         statistics.last_failure_time =
            statistics.last_mapping_time;

         statistics.last_error =
            result.error_message;

         return(false);
        }

      int context_index =
         FTS_TIMEFRAME_INVALID_INDEX;

      string resolve_error =
         "";

      if(!ResolveTargetContext(
            result.target_timeframe,
            context_index,
            resolve_error))
        {
         result.error_message =
            resolve_error;

         statistics.failed_mappings++;

         statistics.last_failure_time =
            statistics.last_mapping_time;

         statistics.last_error =
            result.error_message;

         return(false);
        }

      int mapped_shift =
         FTS_TIMEFRAME_INVALID_SHIFT;

      if(mapping_mode ==
         FTS_TIMEFRAME_MAPPING_EXACT)
        {
         mapped_shift =
            m_registry.FindExactOpenTimeAt(
               context_index,
               requested_time);
        }
      else
        {
         mapped_shift =
            m_registry.FindNearestOlderOpenTimeAt(
               context_index,
               requested_time);
        }

      if(mapped_shift < 0 &&
         allow_terminal_fallback)
        {
         ResetLastError();

         const bool exact =
            (mapping_mode ==
             FTS_TIMEFRAME_MAPPING_EXACT);

         const int terminal_shift =
            iBarShift(
               m_symbol,
               result.target_timeframe,
               requested_time,
               exact);

         if(terminal_shift >= 0)
           {
            SFTSTimeframeCacheMetadata metadata;
            metadata.Reset();

            if(m_registry.MetadataAt(
                  context_index,
                  metadata) &&
               terminal_shift <
                  metadata.copied_bars)
              {
               mapped_shift =
                  terminal_shift;
              }
           }
        }

      if(mapped_shift < 0)
        {
         result.error_message =
            StringFormat(
               "Unable to map timestamp %s to timeframe %s using mode %s.",
               TimeToString(
                  requested_time,
                  TIME_DATE|TIME_SECONDS),
               EnumToString(
                  result.target_timeframe),
               FTSTimeframeMappingModeToString(
                  mapping_mode));

         statistics.failed_mappings++;

         statistics.last_failure_time =
            statistics.last_mapping_time;

         statistics.last_error =
            result.error_message;

         return(false);
        }

      string build_error =
         "";

      if(!BuildMappingResult(
            context_index,
            result.source_timeframe,
            result.target_timeframe,
            requested_time,
            mapping_mode,
            mapped_shift,
            require_closed,
            result,
            build_error))
        {
         result.error_message =
            build_error;

         statistics.failed_mappings++;

         statistics.last_failure_time =
            statistics.last_mapping_time;

         statistics.last_error =
            result.error_message;

         return(false);
        }

      if(mapping_mode ==
         FTS_TIMEFRAME_MAPPING_EXACT &&
         !result.exact_match)
        {
         result.valid =
            false;

         result.error_message =
            "Exact timeframe mapping did not produce an exact opening timestamp.";

         statistics.failed_mappings++;

         statistics.last_failure_time =
            statistics.last_mapping_time;

         statistics.last_error =
            result.error_message;

         return(false);
        }

      if(require_closed &&
         !result.closed_bar)
        {
         result.valid =
            false;

         result.error_message =
            "Timeframe mapping resolved to the current forming bar.";

         statistics.failed_mappings++;

         statistics.last_failure_time =
            statistics.last_mapping_time;

         statistics.last_error =
            result.error_message;

         return(false);
        }

      statistics.successful_mappings++;

      if(result.exact_match)
         statistics.exact_mappings++;
      else
         statistics.nearest_older_mappings++;

      statistics.last_success_time =
         statistics.last_mapping_time;

      statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Map one cached source bar to a target timeframe.                |
   //+------------------------------------------------------------------+
   bool MapSourceBar(
      const SFTSTimeframeBar               &source_bar,
      const ENUM_TIMEFRAMES                 target_timeframe,
      const ENUM_FTS_TIMEFRAME_MAPPING_MODE mapping_mode,
      const bool                            require_closed,
      const bool                            allow_terminal_fallback,
      SFTSTimeframeEngineStatistics        &statistics,
      SFTSTimeframeMappingResult           &result)
     {
      result.Reset();

      string bar_error =
         "";

      if(!FTSValidateTimeframeBar(
            source_bar,
            bar_error))
        {
         statistics.mapping_attempts++;

         statistics.failed_mappings++;

         statistics.last_mapping_time =
            SafeCurrentTime();

         statistics.last_failure_time =
            statistics.last_mapping_time;

         statistics.last_error =
            StringFormat(
               "Source bar is invalid for timeframe mapping: %s",
               bar_error);

         result.error_message =
            statistics.last_error;

         return(false);
        }

      return(
         MapByTime(
            source_bar.timeframe,
            target_timeframe,
            source_bar.open_time,
            mapping_mode,
            require_closed,
            allow_terminal_fallback,
            statistics,
            result));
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
//| Per-context new-bar state.                                       |
//+------------------------------------------------------------------+
struct SFTSTimeframeNewBarState
  {
   datetime last_seen_open_time;
   ulong    last_detection_cycle;

   bool     initialized;

   //+------------------------------------------------------------------+
   //| Reset state.                                                     |
   //+------------------------------------------------------------------+
   void Reset()
     {
      last_seen_open_time =
         0;

      last_detection_cycle =
         0;

      initialized =
         false;
     }
  };

//+------------------------------------------------------------------+
//| New-bar detector using committed cache timestamps.               |
//+------------------------------------------------------------------+
class CFTSTimeframeNewBarDetector
  {
private:
   CFTSTimeframeCacheRegistry *m_registry;

   SFTSTimeframeNewBarState    m_states[
      FTS_MAX_TIMEFRAME_CONTEXTS];

   bool                        m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTimeframeNewBarDetector()
     {
      m_registry =
         NULL;

      m_initialized =
         false;

      for(int i = 0;
          i <
             FTS_MAX_TIMEFRAME_CONTEXTS;
          i++)
        {
         m_states[i].Reset();
        }
     }

   //+------------------------------------------------------------------+
   //| Initialize detector.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSTimeframeCacheRegistry *registry,
      string                     &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Timeframe new-bar detector is already initialized.";

         return(false);
        }

      if(registry == NULL)
        {
         error_message =
            "Timeframe cache registry pointer cannot be null.";

         return(false);
        }

      if(!registry.IsInitialized())
        {
         error_message =
            "Timeframe cache registry must be initialized before the new-bar detector.";

         return(false);
        }

      m_registry =
         registry;

      for(int i = 0;
          i <
             FTS_MAX_TIMEFRAME_CONTEXTS;
          i++)
        {
         m_states[i].Reset();
        }

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down detector.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_registry =
         NULL;

      for(int i = 0;
          i <
             FTS_MAX_TIMEFRAME_CONTEXTS;
          i++)
        {
         m_states[i].Reset();
        }

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Seed one context baseline without reporting a new bar.          |
   //+------------------------------------------------------------------+
   bool SeedContext(
      const int context_index,
      string   &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         m_registry == NULL)
        {
         error_message =
            "Timeframe new-bar detector is not initialized.";

         return(false);
        }

      if(context_index < 0 ||
         context_index >=
            m_registry.Count())
        {
         error_message =
            "New-bar detector context index is invalid.";

         return(false);
        }

      SFTSTimeframeCacheMetadata metadata;
      metadata.Reset();

      if(!m_registry.MetadataAt(
            context_index,
            metadata))
        {
         error_message =
            "Unable to retrieve cache metadata for new-bar baseline.";

         return(false);
        }

      if(!metadata.valid ||
         metadata.newest_bar_time <= 0)
        {
         error_message =
            "Cannot seed new-bar detector from an invalid or empty cache.";

         return(false);
        }

      m_states[context_index]
         .last_seen_open_time =
            metadata.newest_bar_time;

      m_states[context_index]
         .last_detection_cycle =
            0;

      m_states[context_index]
         .initialized =
            true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Seed all currently valid registered contexts.                   |
   //+------------------------------------------------------------------+
   bool SeedAll(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         m_registry == NULL)
        {
         error_message =
            "Timeframe new-bar detector is not initialized.";

         return(false);
        }

      bool all_seeded =
         true;

      for(int i = 0;
          i <
             m_registry.Count();
          i++)
        {
         string local_error =
            "";

         if(!SeedContext(
               i,
               local_error))
           {
            all_seeded =
               false;

            if(StringLen(
                  error_message) == 0)
              {
               error_message =
                  StringFormat(
                     "Unable to seed context %d: %s",
                     i,
                     local_error);
              }
           }
        }

      return(all_seeded);
     }

   //+------------------------------------------------------------------+
   //| Check one context for a newly committed current bar.            |
   //+------------------------------------------------------------------+
   bool CheckContext(
      const int                      context_index,
      const ulong                    detection_cycle,
      SFTSTimeframeEngineStatistics &statistics,
      SFTSTimeframeNewBarResult     &result)
     {
      result.Reset();

      result.detection_cycle =
         detection_cycle;

      statistics.new_bar_checks++;

      if(!m_initialized ||
         m_registry == NULL)
        {
         result.error_message =
            "Timeframe new-bar detector is not initialized.";

         return(false);
        }

      if(context_index < 0 ||
         context_index >=
            m_registry.Count())
        {
         result.error_message =
            "New-bar detector context index is invalid.";

         return(false);
        }

      if(detection_cycle == 0)
        {
         result.error_message =
            "New-bar detection cycle must be greater than zero.";

         return(false);
        }

      SFTSTimeframeCacheMetadata metadata;
      metadata.Reset();

      if(!m_registry.MetadataAt(
            context_index,
            metadata))
        {
         result.error_message =
            "Unable to retrieve timeframe metadata for new-bar detection.";

         return(false);
        }

      result.symbol =
         metadata.symbol;

      result.timeframe =
         metadata.timeframe;

      result.current_bar_time =
         metadata.newest_bar_time;

      if(!metadata.valid ||
         metadata.newest_bar_time <= 0)
        {
         result.error_message =
            "New-bar detection requires a valid non-empty timeframe cache.";

         return(false);
        }

      if(m_states[context_index]
            .initialized &&
         m_states[context_index]
            .last_detection_cycle ==
         detection_cycle)
        {
         result.previous_bar_time =
            m_states[context_index]
               .last_seen_open_time;

         result.new_bar =
            false;

         result.valid =
            true;

         return(true);
        }

      if(!m_states[context_index]
            .initialized)
        {
         m_states[context_index]
            .last_seen_open_time =
               metadata.newest_bar_time;

         m_states[context_index]
            .last_detection_cycle =
               detection_cycle;

         m_states[context_index]
            .initialized =
               true;

         result.previous_bar_time =
            0;

         result.new_bar =
            false;

         result.valid =
            true;

         return(true);
        }

      const datetime previous_time =
         m_states[context_index]
            .last_seen_open_time;

      result.previous_bar_time =
         previous_time;

      if(metadata.newest_bar_time <
         previous_time)
        {
         result.error_message =
            StringFormat(
               "Timeframe current bar moved backward: previous=%s current=%s.",
               TimeToString(
                  previous_time,
                  TIME_DATE|TIME_SECONDS),
               TimeToString(
                  metadata.newest_bar_time,
                  TIME_DATE|TIME_SECONDS));

         result.valid =
            false;

         return(false);
        }

      result.new_bar =
         (metadata.newest_bar_time >
          previous_time);

      result.valid =
         true;

      if(result.new_bar)
        {
         statistics.new_bars_detected++;

         m_states[context_index]
            .last_seen_open_time =
               metadata.newest_bar_time;
        }

      m_states[context_index]
         .last_detection_cycle =
            detection_cycle;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Check all contexts for new bars.                                |
   //+------------------------------------------------------------------+
   bool CheckAll(
      const ulong                    detection_cycle,
      SFTSTimeframeEngineStatistics &statistics,
      SFTSTimeframeNewBarResult     &results[],
      int                           &result_count,
      string                        &error_message)
     {
      result_count =
         0;

      error_message =
         "";

      ArrayFree(
         results);

      if(!m_initialized ||
         m_registry == NULL)
        {
         error_message =
            "Timeframe new-bar detector is not initialized.";

         return(false);
        }

      if(detection_cycle == 0)
        {
         error_message =
            "New-bar detection cycle must be greater than zero.";

         return(false);
        }

      const int context_count =
         m_registry.Count();

      if(context_count <= 0)
        {
         error_message =
            "No timeframe contexts are registered.";

         return(false);
        }

      const int resized =
         ArrayResize(
            results,
            context_count);

      if(resized !=
         context_count)
        {
         error_message =
            StringFormat(
               "Unable to allocate new-bar results for %d contexts.",
               context_count);

         return(false);
        }

      bool all_succeeded =
         true;

      for(int i = 0;
          i < context_count;
          i++)
        {
         results[i].Reset();

         if(!CheckContext(
               i,
               detection_cycle,
               statistics,
               results[i]))
           {
            all_succeeded =
               false;

            if(StringLen(
                  error_message) == 0)
              {
               error_message =
                  StringFormat(
                     "New-bar check failed for context %d: %s",
                     i,
                     results[i].error_message);
              }
           }

         result_count =
            i+1;
        }

      return(all_succeeded);
     }

   //+------------------------------------------------------------------+
   //| Reset all detection baselines.                                  |
   //+------------------------------------------------------------------+
   void Reset()
     {
      for(int i = 0;
          i <
             FTS_MAX_TIMEFRAME_CONTEXTS;
          i++)
        {
         m_states[i].Reset();
        }
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return last observed opening time for one context.              |
   //+------------------------------------------------------------------+
   datetime LastSeenOpenTime(
      const int context_index)
     {
      if(context_index < 0 ||
         context_index >=
            FTS_MAX_TIMEFRAME_CONTEXTS)
         return(0);

      if(!m_states[context_index]
            .initialized)
         return(0);

      return(
         m_states[context_index]
            .last_seen_open_time);
     }
  };
  
  //+------------------------------------------------------------------+
//| Core multi-timeframe orchestration module.                       |
//+------------------------------------------------------------------+
class CFTSTimeframeEngine : public CFTSModule
  {
private:
   SFTSTimeframeEngineConfig       m_config;
   SFTSTimeframeEngineSnapshot     m_snapshot;
   SFTSTimeframeEngineStatistics   m_statistics;

   CFTSTimeframeCacheRegistry      m_registry;
   CFTSTimeframeSynchronizer       m_synchronizer;
   CFTSTimeframeMapper             m_mapper;
   CFTSTimeframeNewBarDetector     m_new_bar_detector;
   CFTSPreviousPeriodLevels        m_previous_period_levels;

   CFTSRuntimeContext             *m_runtime_context;
   CFTSMarketDataEngine           *m_market_data_engine;
   CFTSLogger                     *m_logger;
   CFTSErrorHandler               *m_error_handler;
   CFTSPerformanceMonitor         *m_performance_monitor;
   CFTSEventBus                   *m_event_bus;

   bool                            m_configured;
   bool                            m_initialized;
   bool                            m_running;

   ulong                           m_refresh_cycle;
   ulong                           m_mapping_cycle;
   ulong                           m_detection_cycle;

   datetime                        m_last_base_bar_time;

   //+------------------------------------------------------------------+
   //| Return a usable current timestamp.                              |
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
   //| Record one performance observation.                             |
   //+------------------------------------------------------------------+
   void RecordPerformance(
      const string metric_name,
      const ulong  start_microseconds,
      const bool   succeeded)
     {
      if(m_performance_monitor == NULL)
         return;

      const ulong elapsed_microseconds =
         GetMicrosecondCount()-
         start_microseconds;

      m_performance_monitor.Record(
         metric_name,
         elapsed_microseconds,
         succeeded);
     }

   //+------------------------------------------------------------------+
   //| Publish one Timeframe Engine event.                             |
   //+------------------------------------------------------------------+
   bool PublishEvent(
      const string          event_code,
      const bool            health_warning,
      const bool            new_bar_event,
      const ENUM_TIMEFRAMES timeframe,
      const int             context_index,
      const datetime        event_time,
      const string          details)
     {
      if(m_event_bus == NULL)
         return(true);

      if(health_warning &&
         !m_config.publish_health_warnings)
         return(true);

      if(new_bar_event &&
         !m_config.publish_new_bar_events)
         return(true);

      if(!health_warning &&
         !new_bar_event &&
         !m_config.publish_refresh_events)
         return(true);

      SFTSEvent event;
      event.Reset();

      if(health_warning)
         event.type =
            FTS_EVENT_HEALTH_WARNING;
      else
         event.type =
            FTS_EVENT_CUSTOM;

      event.priority =
         health_warning ?
         FTS_EVENT_PRIORITY_HIGH :
         FTS_EVENT_PRIORITY_NORMAL;

      event.dispatch_mode =
         FTS_EVENT_DISPATCH_SYNCHRONOUS;

      event.source =
         "TimeframeEngine";

      event.symbol =
         m_config.symbol;

      event.timeframe =
         timeframe;

      event.integer_value_1 =
         context_index;

      event.integer_value_2 =
         (long)m_refresh_cycle;

      event.datetime_value_1 =
         event_time;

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

      if(!published)
        {
         m_statistics.publication_failures++;

         if(m_logger != NULL)
           {
            m_logger.Warn(
               FTS_CATEGORY_GENERAL,
               "TimeframeEngine",
               StringFormat(
                  "Event publication failed: code=%s error=%s",
                  event_code,
                  publish_error));
           }

         return(false);
        }

      if(health_warning)
         m_statistics.published_health_warnings++;
      else if(new_bar_event)
         m_statistics.published_new_bar_events++;
      else
         m_statistics.published_refresh_events++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Record one Engine-level failure.                                |
   //+------------------------------------------------------------------+
   bool RecordFailure(
      const string operation,
      const string error_message,
      const bool   publish_warning)
     {
      const datetime failure_time =
         SafeCurrentTime();

      m_statistics.last_failure_time =
         failure_time;

      m_statistics.last_error =
         error_message;

      m_snapshot.last_failure_time =
         failure_time;

      m_snapshot.last_error =
         error_message;

      if(m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_GENERAL,
            "TimeframeEngine",
            StringFormat(
               "%s failed: %s",
               operation,
               error_message),
            GetLastError());
        }

      if(publish_warning)
        {
         PublishEvent(
            operation,
            true,
            false,
            m_config.base_timeframe,
            FTS_TIMEFRAME_INVALID_INDEX,
            failure_time,
            error_message);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Validate configured external dependencies.                      |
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

      if(!m_runtime_context.IsValid())
        {
         error_message =
            "Runtime Context is invalid.";

         return(false);
        }

      if(!m_market_data_engine.IsValid())
        {
         error_message =
            "Market Data Engine is invalid.";

         return(false);
        }

      SFTSSymbolContext symbol_context =
         m_runtime_context.Symbol();

      if(symbol_context.symbol !=
         m_config.symbol)
        {
         error_message =
            StringFormat(
               "Configured symbol '%s' does not match Runtime Context symbol '%s'.",
               m_config.symbol,
               symbol_context.symbol);

         return(false);
        }

      SFTSMarketDataSnapshot market_snapshot =
         m_market_data_engine.Snapshot();

      if(market_snapshot.symbol !=
         m_config.symbol)
        {
         error_message =
            StringFormat(
               "Configured symbol '%s' does not match Market Data symbol '%s'.",
               m_config.symbol,
               market_snapshot.symbol);

         return(false);
        }

      if(symbol_context.timeframe !=
         m_config.base_timeframe)
        {
         error_message =
            StringFormat(
               "Configured base timeframe '%s' does not match Runtime Context timeframe '%s'.",
               EnumToString(
                  m_config.base_timeframe),
               EnumToString(
                  symbol_context.timeframe));

         return(false);
        }

      if(market_snapshot.timeframe !=
         m_config.base_timeframe)
        {
         error_message =
            StringFormat(
               "Configured base timeframe '%s' does not match Market Data timeframe '%s'.",
               EnumToString(
                  m_config.base_timeframe),
               EnumToString(
                  market_snapshot.timeframe));

         return(false);
        }

      if(m_config.require_symbol_synchronization)
        {
         if(!symbol_context.synchronized ||
            !market_snapshot.synchronized)
           {
            error_message =
               "Runtime Context or Market Data synchronization is unavailable.";

            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update public snapshot from registered cache state.             |
   //+------------------------------------------------------------------+
   void UpdateSnapshot()
     {
      m_snapshot.configured_timeframes =
         m_registry.Count();

      m_snapshot.synchronized_timeframes =
         m_registry.SynchronizedCount();

      m_snapshot.ready_timeframes =
         m_registry.ReadyCount();

      m_snapshot.stale_timeframes =
         m_registry.StaleCount();

      m_snapshot.failed_timeframes =
         m_registry.FailedCount();

      m_snapshot.total_cached_bars =
         m_registry.TotalCachedBars();

      m_snapshot.total_valid_bars =
         m_registry.TotalValidBars();

      m_snapshot.refresh_cycle =
         m_refresh_cycle;

      m_snapshot.mapping_cycle =
         m_mapping_cycle;

      m_snapshot.initialization_time =
         m_statistics.initialization_time;

      m_snapshot.last_refresh_time =
         m_statistics.last_refresh_time;

      m_snapshot.last_mapping_time =
         m_statistics.last_mapping_time;

      m_snapshot.last_success_time =
         m_statistics.last_success_time;

      m_snapshot.last_failure_time =
         m_statistics.last_failure_time;

      m_snapshot.initialized =
         m_initialized;

      m_snapshot.running =
         m_running;

      bool required_ready =
         m_registry.RequiredCachesReady();

      if(m_config.require_all_timeframes_ready)
         required_ready =
            m_registry.AllCachesReady();

      m_snapshot.operational =
         m_initialized &&
         m_running &&
         required_ready &&
         m_snapshot.failed_timeframes == 0;

      m_snapshot.valid =
         m_initialized &&
         m_registry.IsInitialized() &&
         m_synchronizer.IsInitialized() &&
         m_mapper.IsInitialized() &&
         m_new_bar_detector.IsInitialized() &&
         m_snapshot.failed_timeframes == 0;

      if(!m_initialized)
        {
         if(m_configured)
            m_snapshot.state =
               FTS_TIMEFRAME_ENGINE_CONFIGURED;
         else
            m_snapshot.state =
               FTS_TIMEFRAME_ENGINE_UNCONFIGURED;
        }
      else if(m_running)
        {
         m_snapshot.state =
            FTS_TIMEFRAME_ENGINE_RUNNING;
        }
      else
        {
         m_snapshot.state =
            FTS_TIMEFRAME_ENGINE_STOPPED;
        }

      m_snapshot.last_error =
         m_statistics.last_error;
     }

   //+------------------------------------------------------------------+
   //| Validate one descriptor against Engine-level policy.            |
   //+------------------------------------------------------------------+
   bool ValidateRegistrationDescriptor(
      const SFTSTimeframeDescriptor &descriptor,
      string                        &error_message)
     {
      error_message =
         "";

      if(!FTSValidateTimeframeDescriptor(
            descriptor,
            m_config.default_history_bars,
            error_message))
         return(false);

      if(!descriptor.enabled)
        {
         error_message =
            "Disabled descriptor cannot be registered.";

         return(false);
        }

      if(descriptor.requested_bars >
         m_config.default_history_bars)
        {
         error_message =
            StringFormat(
               "Descriptor requests %d bars, exceeding Engine history limit %d.",
               descriptor.requested_bars,
               m_config.default_history_bars);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh one cache through synchronization and transactional load.|
   //+------------------------------------------------------------------+
   bool RefreshContextInternal(
      const int                    context_index,
      const ulong                  refresh_cycle,
      SFTSTimeframeRefreshResult  &refresh_result,
      SFTSTimeframeNewBarResult   &new_bar_result,
      string                      &error_message)
     {
      refresh_result.Reset();
      new_bar_result.Reset();

      error_message =
         "";

      if(context_index < 0 ||
         context_index >=
            m_registry.Count())
        {
         error_message =
            "Timeframe context index is invalid.";

         return(false);
        }

      SFTSTimeframeDescriptor descriptor;
      descriptor.Reset();

      if(!m_registry.DescriptorAt(
            context_index,
            descriptor))
        {
         error_message =
            "Unable to retrieve timeframe descriptor.";

         return(false);
        }

      SFTSTimeframeSynchronizationResult synchronization_result;
      synchronization_result.Reset();

      const bool synchronized =
         m_synchronizer.Synchronize(
            descriptor.timeframe,
            descriptor.minimum_required_bars,
            m_statistics,
            synchronization_result);

      if(!synchronized)
        {
         refresh_result.context_index =
            context_index;

         refresh_result.symbol =
            m_config.symbol;

         refresh_result.timeframe =
            descriptor.timeframe;

         refresh_result.refresh_cycle =
            refresh_cycle;

         refresh_result.synchronization_attempts =
            synchronization_result.attempts;

         refresh_result.synchronized =
            false;

         refresh_result.error_message =
            synchronization_result.error_message;

         error_message =
            synchronization_result.error_message;

         return(false);
        }

      const ulong refresh_start =
         GetMicrosecondCount();

      const bool refreshed =
         m_registry.RefreshAt(
            context_index,
            m_config,
            refresh_cycle,
            synchronization_result.terminal_synchronized,
            synchronization_result.attempts,
            refresh_result,
            error_message);

      RecordPerformance(
         "TimeframeEngine.RefreshContext",
         refresh_start,
         refreshed);

      m_statistics.refresh_attempts++;

      m_statistics.copied_bars +=
         (ulong)MathMax(
            refresh_result.copied_bars,
            0);

      m_statistics.validated_bars +=
         (ulong)MathMax(
            refresh_result.valid_bars,
            0);

      m_statistics.rejected_bars +=
         (ulong)MathMax(
            refresh_result.rejected_bars,
            0);

      m_statistics.duplicate_timestamp_bars +=
         (ulong)MathMax(
            refresh_result.duplicate_timestamp_count,
            0);

      m_statistics.non_monotonic_timestamp_bars +=
         (ulong)MathMax(
            refresh_result.non_monotonic_count,
            0);

      m_statistics.abnormal_gap_events +=
         (ulong)MathMax(
            refresh_result.abnormal_gap_count,
            0);

      if(!refreshed)
        {
         m_statistics.failed_refreshes++;

         m_statistics.last_failure_time =
            SafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_statistics.successful_refreshes++;

      m_statistics.last_refresh_time =
         refresh_result.refresh_time;

      m_statistics.last_success_time =
         refresh_result.refresh_time;

      m_statistics.last_error =
         "";

      m_detection_cycle++;

      const bool detection_succeeded =
         m_new_bar_detector.CheckContext(
            context_index,
            m_detection_cycle,
            m_statistics,
            new_bar_result);

      if(!detection_succeeded)
        {
         error_message =
            new_bar_result.error_message;

         return(false);
        }

      if(new_bar_result.new_bar)
        {
         PublishEvent(
            "TIMEFRAME_NEW_BAR",
            false,
            true,
            descriptor.timeframe,
            context_index,
            new_bar_result.current_bar_time,
            StringFormat(
               "Previous=%s Current=%s Cycle=%I64u",
               TimeToString(
                  new_bar_result.previous_bar_time,
                  TIME_DATE|TIME_SECONDS),
               TimeToString(
                  new_bar_result.current_bar_time,
                  TIME_DATE|TIME_SECONDS),
               new_bar_result.detection_cycle));
        }

      PublishEvent(
         "TIMEFRAME_REFRESHED",
         false,
         false,
         descriptor.timeframe,
         context_index,
         refresh_result.refresh_time,
         StringFormat(
            "Copied=%d Valid=%d NewBar=%s Cycle=%I64u",
            refresh_result.copied_bars,
            refresh_result.valid_bars,
            refresh_result.new_bar_detected ?
               "true" :
               "false",
            refresh_result.refresh_cycle));

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register configured base timeframe automatically.               |
   //+------------------------------------------------------------------+
   bool RegisterBaseTimeframe(
      string &error_message)
     {
      error_message =
         "";

      const SFTSTimeframeDescriptor descriptor =
         FTSBuildTimeframeDescriptor(
            m_config.base_timeframe,
            m_config.default_history_bars,
            m_config.minimum_required_bars,
            true,
            m_config.default_bar_policy ==
               FTS_TIMEFRAME_ALLOW_FORMING_BAR);

      int context_index =
         FTS_TIMEFRAME_INVALID_INDEX;

      bool duplicate =
         false;

      return(
         RegisterTimeframe(
            descriptor,
            context_index,
            duplicate,
            error_message));
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTimeframeEngine()
     {
      m_runtime_context =
         NULL;

      m_market_data_engine =
         NULL;

      m_logger =
         NULL;

      m_error_handler =
         NULL;

      m_performance_monitor =
         NULL;

      m_event_bus =
         NULL;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_refresh_cycle =
         0;

      m_mapping_cycle =
         0;

      m_detection_cycle =
         0;

      m_last_base_bar_time =
         0;

      m_config.SetDefaults();
      m_snapshot.Reset();
      m_statistics.Reset();
     }

   //+------------------------------------------------------------------+
   //| Return module name.                                             |
   //+------------------------------------------------------------------+
   virtual string Name()
     {
      return(
         "TimeframeEngine");
     }

   //+------------------------------------------------------------------+
   //| Configure Engine dependencies and policies.                     |
   //+------------------------------------------------------------------+
   bool Configure(
      SFTSTimeframeEngineConfig &configuration,
      CFTSRuntimeContext        *runtime_context,
      CFTSMarketDataEngine      *market_data_engine,
      CFTSLogger                *logger,
      CFTSErrorHandler          *error_handler,
      CFTSPerformanceMonitor    *performance_monitor,
      CFTSEventBus              *event_bus,
      string                    &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Timeframe Engine is already initialized.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(runtime_context == NULL)
        {
         error_message =
            "Runtime Context pointer cannot be null.";

         return(false);
        }

      if(market_data_engine == NULL)
        {
         error_message =
            "Market Data Engine pointer cannot be null.";

         return(false);
        }

      m_config =
         configuration;

      m_runtime_context =
         runtime_context;

      m_market_data_engine =
         market_data_engine;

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

      m_snapshot.state =
         FTS_TIMEFRAME_ENGINE_CONFIGURED;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize internal Timeframe Engine components.                |
   //+------------------------------------------------------------------+
   virtual bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Timeframe Engine is already initialized.";

         return(false);
        }

      if(!m_configured)
        {
         error_message =
            "Timeframe Engine has not been configured.";

         return(false);
        }

      if(!m_config.enabled)
        {
         error_message =
            "Timeframe Engine is disabled by configuration.";

         return(false);
        }

      if(!m_config.Validate(
            error_message))
         return(false);

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_snapshot.Reset();
      m_statistics.Reset();

      m_snapshot.state =
         FTS_TIMEFRAME_ENGINE_INITIALIZING;

      if(!m_registry.Initialize(
            m_config.maximum_timeframes,
            error_message))
        {
         return(
            RecordFailure(
               "Initialize.Registry",
               error_message,
               true));
        }

      if(!m_synchronizer.Initialize(
            m_config,
            error_message))
        {
         m_registry.Shutdown();

         return(
            RecordFailure(
               "Initialize.Synchronizer",
               error_message,
               true));
        }

      if(!m_mapper.Initialize(
            &m_registry,
            m_config,
            error_message))
        {
         m_synchronizer.Shutdown();
         m_registry.Shutdown();

         return(
            RecordFailure(
               "Initialize.Mapper",
               error_message,
               true));
        }

      if(!m_new_bar_detector.Initialize(
            &m_registry,
            error_message))
        {
         m_mapper.Shutdown();
         m_synchronizer.Shutdown();
         m_registry.Shutdown();

         return(
            RecordFailure(
               "Initialize.NewBarDetector",
               error_message,
               true));
        }

      // Previous D/W/M levels are supplementary context, not a mandatory
      // per-timeframe registry requirement — a failure here does not veto
      // Timeframe Engine initialization, matching the sub-component's own
      // "require_all_periods=false" tolerance for partial history.
      string previous_levels_error =
         "";

      if(!m_previous_period_levels.Initialize(
            m_config.symbol,
            false,
            previous_levels_error))
        {
         if(m_logger != NULL)
            m_logger.Warn(
               FTS_CATEGORY_GENERAL,
               "TimeframeEngine",
               StringFormat(
                  "Previous-Period-Levels initialization failed: %s",
                  previous_levels_error));
        }

      m_refresh_cycle =
         0;

      m_mapping_cycle =
         0;

      m_detection_cycle =
         0;

      SFTSMarketDataSnapshot market_snapshot =
         m_market_data_engine.Snapshot();

      m_last_base_bar_time =
         market_snapshot.current_bar_time;

      m_statistics.initialization_time =
         SafeCurrentTime();

      m_initialized =
         true;

      m_running =
         false;

      if(!RegisterBaseTimeframe(
            error_message))
        {
         string shutdown_error =
            "";

         Shutdown(
            shutdown_error);

         return(
            RecordFailure(
               "Initialize.RegisterBaseTimeframe",
               error_message,
               true));
        }

      if(m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "TimeframeEngine.RefreshContext",
            "TimeframeEngine",
            m_config.refresh_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "TimeframeEngine.RefreshAll",
            "TimeframeEngine",
            m_config.refresh_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "TimeframeEngine.Mapping",
            "TimeframeEngine",
            m_config.mapping_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "TimeframeEngine.CacheRead",
            "TimeframeEngine",
            m_config.validation_threshold_microseconds);
        }

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "TimeframeEngine",
            StringFormat(
               "Timeframe Engine initialized: %s",
               FTSTimeframeConfigurationToString(
                  m_config)));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start Engine execution.                                         |
   //+------------------------------------------------------------------+
   virtual bool Start(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Timeframe Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Timeframe Engine is already running.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      const int registered_context_count =
         m_registry.Count();

      if(registered_context_count <= 0)
        {
         error_message =
            "Timeframe Engine cannot start without registered contexts.";

         return(
            RecordFailure(
               "Start.NoRegisteredContexts",
               error_message,
               true));
        }

      // Existing refresh functions intentionally require a running engine.
      // Enter a provisional running state, warm every registered cache, and
      // roll back immediately if any context cannot become valid.
      m_running =
         true;

      UpdateSnapshot();

      string warmup_error =
         "";

      if(!RefreshAll(
            warmup_error))
        {
         m_running =
            false;

         UpdateSnapshot();

         error_message =
            "Timeframe Engine startup cache warm-up failed: "+
            warmup_error;

         return(
            RecordFailure(
               "Start.CacheWarmup",
               error_message,
               true));
        }

      if(m_registry.TotalCachedBars() <= 0)
        {
         m_running =
            false;

         UpdateSnapshot();

         error_message =
            "Timeframe Engine startup cache warm-up produced no cached bars.";

         return(
            RecordFailure(
               "Start.EmptyCaches",
               error_message,
               true));
        }

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "TimeframeEngine",
            StringFormat(
               "Timeframe Engine started with validated caches: "
               "contexts=%d cached_bars=%d.",
               registered_context_count,
               m_registry.TotalCachedBars()));
        }

      PrintFormat(
         "[Failure_To_Success] Timeframe startup cache warm-up completed | "
         "contexts=%d | cached_bars=%d | refresh_cycle=%I64u",
         registered_context_count,
         m_registry.TotalCachedBars(),
         m_refresh_cycle);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop Engine execution while preserving caches.                  |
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

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "TimeframeEngine",
            "Timeframe Engine stopped.");
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset cache data and runtime statistics, keeping registrations. |
   //+------------------------------------------------------------------+
   virtual bool Reset(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Timeframe Engine is not initialized.";

         return(false);
        }

      const bool was_running =
         m_running;

      m_running =
         false;

      m_registry.ResetCaches();
      m_new_bar_detector.Reset();

      m_statistics.Reset();

      m_statistics.initialization_time =
         SafeCurrentTime();

      m_refresh_cycle =
         0;

      m_mapping_cycle =
         0;

      m_detection_cycle =
         0;

      SFTSMarketDataSnapshot market_snapshot =
         m_market_data_engine.Snapshot();

      m_last_base_bar_time =
         market_snapshot.current_bar_time;

      m_running =
         was_running;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down Engine and release internal resources.                |
   //+------------------------------------------------------------------+
   virtual bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
         return(true);

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "TimeframeEngine",
            StringFormat(
               "Timeframe Engine shutdown requested: %s",
               StatisticsText()));
        }

      m_running =
         false;

      m_previous_period_levels.Shutdown();
      m_new_bar_detector.Shutdown();
      m_mapper.Shutdown();
      m_synchronizer.Shutdown();
      m_registry.Shutdown();

      m_initialized =
         false;

      m_configured =
         false;

      m_snapshot.Reset();

      m_snapshot.state =
         FTS_TIMEFRAME_ENGINE_SHUTDOWN;

      m_runtime_context =
         NULL;

      m_market_data_engine =
         NULL;

      m_logger =
         NULL;

      m_error_handler =
         NULL;

      m_performance_monitor =
         NULL;

      m_event_bus =
         NULL;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one timeframe descriptor.                              |
   //+------------------------------------------------------------------+
   bool RegisterTimeframe(
      const SFTSTimeframeDescriptor &descriptor,
      int                           &context_index,
      bool                          &duplicate,
      string                        &error_message)
     {
      context_index =
         FTS_TIMEFRAME_INVALID_INDEX;

      duplicate =
         false;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Timeframe Engine is not initialized.";

         return(false);
        }

      m_statistics.timeframe_registration_attempts++;

      if(!ValidateRegistrationDescriptor(
            descriptor,
            error_message))
        {
         m_statistics.failed_timeframe_registrations++;

         m_statistics.last_failure_time =
            SafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      const bool registered =
         m_registry.Register(
            m_config.symbol,
            descriptor,
            m_config,
            context_index,
            duplicate,
            error_message);

      if(!registered)
        {
         m_statistics.failed_timeframe_registrations++;

         m_statistics.last_failure_time =
            SafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_statistics.successful_timeframe_registrations++;

      if(duplicate)
         m_statistics.duplicate_timeframe_requests++;

      m_statistics.last_registration_time =
         SafeCurrentTime();

      m_statistics.last_success_time =
         m_statistics.last_registration_time;

      m_statistics.last_error =
         "";

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register timeframe using standard Engine defaults.              |
   //+------------------------------------------------------------------+
   bool RegisterTimeframe(
      const ENUM_TIMEFRAMES timeframe,
      const bool            required,
      const bool            allow_forming_bar,
      int                  &context_index,
      string               &error_message)
     {
      bool duplicate =
         false;

      const SFTSTimeframeDescriptor descriptor =
         FTSBuildTimeframeDescriptor(
            timeframe,
            m_config.default_history_bars,
            m_config.minimum_required_bars,
            required,
            allow_forming_bar);

      return(
         RegisterTimeframe(
            descriptor,
            context_index,
            duplicate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Refresh one registered timeframe by context index.              |
   //+------------------------------------------------------------------+
   bool RefreshContext(
      const int                    context_index,
      SFTSTimeframeRefreshResult  &refresh_result,
      SFTSTimeframeNewBarResult   &new_bar_result,
      string                      &error_message)
     {
      refresh_result.Reset();
      new_bar_result.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Timeframe Engine must be initialized and running.";

         return(false);
        }

      m_refresh_cycle++;

      const bool refreshed =
         RefreshContextInternal(
            context_index,
            m_refresh_cycle,
            refresh_result,
            new_bar_result,
            error_message);

      UpdateSnapshot();

      if(!refreshed)
        {
         PublishEvent(
            "TIMEFRAME_REFRESH_FAILED",
            true,
            false,
            refresh_result.timeframe,
            context_index,
            SafeCurrentTime(),
            error_message);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh one registered timeframe by enum.                       |
   //+------------------------------------------------------------------+
   bool RefreshTimeframe(
      const ENUM_TIMEFRAMES       timeframe,
      SFTSTimeframeRefreshResult &refresh_result,
      SFTSTimeframeNewBarResult  &new_bar_result,
      string                     &error_message)
     {
      refresh_result.Reset();
      new_bar_result.Reset();

      error_message =
         "";

      const int context_index =
         m_registry.Find(
            timeframe);

      if(context_index < 0)
        {
         error_message =
            StringFormat(
               "Timeframe %s is not registered.",
               EnumToString(
                  FTSResolveTimeframe(
                     timeframe)));

         return(false);
        }

      return(
         RefreshContext(
            context_index,
            refresh_result,
            new_bar_result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Refresh every registered timeframe in one common cycle.         |
   //+------------------------------------------------------------------+
   bool RefreshAll(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Timeframe Engine must be initialized and running.";

         return(false);
        }

      const int context_count =
         m_registry.Count();

      if(context_count <= 0)
        {
         error_message =
            "No timeframe contexts are registered.";

         return(false);
        }

      const ulong start_microseconds =
         GetMicrosecondCount();

      m_refresh_cycle++;

      bool all_succeeded =
         true;

      for(int context_index = 0;
          context_index < context_count;
          context_index++)
        {
         SFTSTimeframeRefreshResult refresh_result;
         refresh_result.Reset();

         SFTSTimeframeNewBarResult new_bar_result;
         new_bar_result.Reset();

         string local_error =
            "";

         if(!RefreshContextInternal(
               context_index,
               m_refresh_cycle,
               refresh_result,
               new_bar_result,
               local_error))
           {
            all_succeeded =
               false;

            if(StringLen(
                  error_message) == 0)
              {
               error_message =
                  StringFormat(
                     "Timeframe context %d refresh failed: %s",
                     context_index,
                     local_error);
              }
           }
        }

      // Previous D/W/M levels are supplementary context: a refresh failure
      // here is logged but does not fail the whole cycle, matching the
      // "all_succeeded" contract's scope of mandatory per-timeframe
      // contexts only.
      string previous_levels_error =
         "";

      if(m_previous_period_levels.IsInitialized() &&
         m_previous_period_levels.Refresh(
            previous_levels_error))
        {
         SFTSPreviousPeriodLevelsSnapshot previous_levels_snapshot;
         previous_levels_snapshot.Reset();

         string snapshot_error =
            "";

         if(m_previous_period_levels.GetPreviousPeriodLevelsSnapshot(
               previous_levels_snapshot,
               snapshot_error) &&
            m_config.publish_refresh_events &&
            m_event_bus != NULL)
           {
            SFTSEvent previous_levels_event;
            previous_levels_event.Reset();
            previous_levels_event.source =
               "TimeframeEngine";
            previous_levels_event.symbol =
               previous_levels_snapshot.symbol;
            previous_levels_event.timestamp =
               previous_levels_snapshot.generated_time;
            previous_levels_event.integer_value_1 =
               (long)previous_levels_snapshot.snapshot_id;
            previous_levels_event.bool_value_1 =
               previous_levels_snapshot.all_required_available;

            bool previous_levels_duplicate =
               false;

            string publish_error =
               "";

            m_event_bus.PublishCommittedContextEvent(
               previous_levels_snapshot.fingerprint,
               FTS_EVENT_PREVIOUS_LEVELS_COMMITTED,
               previous_levels_event,
               previous_levels_duplicate,
               publish_error);
           }
        }
      else if(m_previous_period_levels.IsInitialized() &&
              m_logger != NULL)
        {
         m_logger.Warn(
            FTS_CATEGORY_GENERAL,
            "TimeframeEngine",
            StringFormat(
               "Previous-Period-Levels refresh failed: %s",
               previous_levels_error));
        }

      RecordPerformance(
         "TimeframeEngine.RefreshAll",
         start_microseconds,
         all_succeeded);

      UpdateSnapshot();

      if(all_succeeded)
        {
         PublishEvent(
            "TIMEFRAME_REFRESH_ALL_COMPLETED",
            false,
            false,
            m_config.base_timeframe,
            FTS_TIMEFRAME_INVALID_INDEX,
            m_statistics.last_refresh_time,
            StringFormat(
               "Cycle=%I64u Contexts=%d CachedBars=%d",
               m_refresh_cycle,
               m_registry.Count(),
               m_registry.TotalCachedBars()));
        }
      else
        {
         PublishEvent(
            "TIMEFRAME_REFRESH_ALL_PARTIAL",
            true,
            false,
            m_config.base_timeframe,
            FTS_TIMEFRAME_INVALID_INDEX,
            SafeCurrentTime(),
            error_message);
        }

      return(all_succeeded);
     }

   //+------------------------------------------------------------------+
   //| Process configured refresh policy.                              |
   //+------------------------------------------------------------------+
   bool ProcessRefreshPolicy(
      const bool new_tick,
      const bool new_base_bar,
      string    &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Timeframe Engine must be initialized and running.";

         return(false);
        }

      switch(m_config.refresh_policy)
        {
         case FTS_TIMEFRAME_REFRESH_MANUAL:
            return(true);

         case FTS_TIMEFRAME_REFRESH_ON_DEMAND:
            return(true);

         case FTS_TIMEFRAME_REFRESH_EVERY_TICK:
           {
            if(!new_tick)
               return(true);

            return(
               RefreshAll(
                  error_message));
           }

         case FTS_TIMEFRAME_REFRESH_NEW_BASE_BAR:
           {
            if(!new_base_bar)
               return(true);

            return(
               RefreshAll(
                  error_message));
           }
        }

      error_message =
         "Unsupported Timeframe Engine refresh policy.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Process current Runtime and Market Data state.                   |
   //+------------------------------------------------------------------+
   bool RefreshFromMarketState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Timeframe Engine must be initialized and running.";

         return(false);
        }

      SFTSMarketDataSnapshot market_snapshot =
         m_market_data_engine.Snapshot();

      if(!market_snapshot.valid)
        {
         error_message =
            "Market Data snapshot is invalid.";

         return(false);
        }

      const bool new_base_bar =
         (m_last_base_bar_time > 0 &&
          market_snapshot.current_bar_time >
             m_last_base_bar_time);

      m_last_base_bar_time =
         market_snapshot.current_bar_time;

      SFTSSymbolContext symbol_context =
         m_runtime_context.Symbol();

      return(
         ProcessRefreshPolicy(
            symbol_context.new_tick,
            new_base_bar,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve the committed previous D/W/M levels snapshot.          |
   //+------------------------------------------------------------------+
   bool GetPreviousPeriodLevelsSnapshot(
      SFTSPreviousPeriodLevelsSnapshot &snapshot,
      string                           &error_message)
     {
      snapshot.Reset();
      error_message =
         "";

      if(!m_previous_period_levels.IsInitialized())
        {
         error_message =
            "Previous-Period-Levels provider is not initialized.";

         return(false);
        }

      return(
         m_previous_period_levels.GetPreviousPeriodLevelsSnapshot(
            snapshot,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve one cached bar.                                        |
   //+------------------------------------------------------------------+
   bool GetBar(
      const ENUM_TIMEFRAMES timeframe,
      const int             shift,
      const bool            require_closed,
      const bool            require_fresh,
      SFTSTimeframeBar     &bar,
      string               &error_message)
     {
      bar.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         GetMicrosecondCount();

      m_statistics.cache_reads++;

      if(!m_initialized ||
         !m_running)
        {
         m_statistics.failed_cache_reads++;

         error_message =
            "Timeframe Engine must be initialized and running.";

         RecordPerformance(
            "TimeframeEngine.CacheRead",
            start_microseconds,
            false);

         return(false);
        }

      const bool succeeded =
         m_registry.GetBar(
            timeframe,
            shift,
            require_closed,
            require_fresh,
            bar,
            error_message);

      if(succeeded)
        {
         m_statistics.successful_cache_reads++;

         m_statistics.last_success_time =
            SafeCurrentTime();

         m_statistics.last_error =
            "";
        }
      else
        {
         m_statistics.failed_cache_reads++;

         m_statistics.last_failure_time =
            SafeCurrentTime();

         m_statistics.last_error =
            error_message;
        }

      RecordPerformance(
         "TimeframeEngine.CacheRead",
         start_microseconds,
         succeeded);

      return(succeeded);
     }

   //+------------------------------------------------------------------+
   //| Copy a cached range.                                            |
   //+------------------------------------------------------------------+
   bool CopyBars(
      const ENUM_TIMEFRAMES timeframe,
      const int             start_shift,
      const int             requested_count,
      const bool            require_closed,
      const bool            require_fresh,
      SFTSTimeframeBar     &destination[],
      int                  &copied_count,
      string               &error_message)
     {
      copied_count =
         0;

      error_message =
         "";

      ArrayFree(
         destination);

      const int context_index =
         m_registry.Find(
            timeframe);

      if(context_index < 0)
        {
         error_message =
            "Requested timeframe is not registered.";

         return(false);
        }

      return(
         m_registry.CopyBarsAt(
            context_index,
            start_shift,
            requested_count,
            require_closed,
            require_fresh,
            destination,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Map one timestamp to a registered target timeframe.             |
   //+------------------------------------------------------------------+
   bool MapByTime(
      const ENUM_TIMEFRAMES                 source_timeframe,
      const ENUM_TIMEFRAMES                 target_timeframe,
      const datetime                        requested_time,
      const ENUM_FTS_TIMEFRAME_MAPPING_MODE mapping_mode,
      const bool                            require_closed,
      const bool                            allow_terminal_fallback,
      SFTSTimeframeMappingResult           &result)
     {
      result.Reset();

      if(!m_initialized ||
         !m_running)
        {
         result.error_message =
            "Timeframe Engine must be initialized and running.";

         return(false);
        }

      const ulong start_microseconds =
         GetMicrosecondCount();

      m_mapping_cycle++;

      const bool mapped =
         m_mapper.MapByTime(
            source_timeframe,
            target_timeframe,
            requested_time,
            mapping_mode,
            require_closed,
            allow_terminal_fallback,
            m_statistics,
            result);

      RecordPerformance(
         "TimeframeEngine.Mapping",
         start_microseconds,
         mapped);

      UpdateSnapshot();

      return(mapped);
     }

   //+------------------------------------------------------------------+
   //| Map one cached source bar to another timeframe.                 |
   //+------------------------------------------------------------------+
   bool MapSourceBar(
      const SFTSTimeframeBar               &source_bar,
      const ENUM_TIMEFRAMES                 target_timeframe,
      const ENUM_FTS_TIMEFRAME_MAPPING_MODE mapping_mode,
      const bool                            require_closed,
      const bool                            allow_terminal_fallback,
      SFTSTimeframeMappingResult           &result)
     {
      result.Reset();

      if(!m_initialized ||
         !m_running)
        {
         result.error_message =
            "Timeframe Engine must be initialized and running.";

         return(false);
        }

      const ulong start_microseconds =
         GetMicrosecondCount();

      m_mapping_cycle++;

      const bool mapped =
         m_mapper.MapSourceBar(
            source_bar,
            target_timeframe,
            mapping_mode,
            require_closed,
            allow_terminal_fallback,
            m_statistics,
            result);

      RecordPerformance(
         "TimeframeEngine.Mapping",
         start_microseconds,
         mapped);

      UpdateSnapshot();

      return(mapped);
     }

   //+------------------------------------------------------------------+
   //| Mark all caches stale.                                          |
   //+------------------------------------------------------------------+
   void MarkAllStale(
      const string reason)
     {
      m_registry.MarkAllStale(
         reason);

      UpdateSnapshot();
     }

   //+------------------------------------------------------------------+
   //| Return module health.                                           |
   //+------------------------------------------------------------------+
   virtual ENUM_FTS_MODULE_HEALTH HealthCheck(
      string &health_message)
     {
      health_message =
         "";

      if(!m_initialized)
        {
         health_message =
            "Timeframe Engine is not initialized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_registry.IsInitialized() ||
         !m_synchronizer.IsInitialized() ||
         !m_mapper.IsInitialized() ||
         !m_new_bar_detector.IsInitialized())
        {
         health_message =
            "One or more Timeframe Engine internal components are unavailable.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      UpdateSnapshot();

      if(m_snapshot.failed_timeframes > 0)
        {
         health_message =
            StringFormat(
               "Timeframe Engine has %d failed timeframe cache(s).",
               m_snapshot.failed_timeframes);

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_snapshot.stale_timeframes > 0)
        {
         health_message =
            StringFormat(
               "Timeframe Engine has %d stale timeframe cache(s).",
               m_snapshot.stale_timeframes);

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(m_config.require_all_timeframes_ready &&
         !m_registry.AllCachesReady())
        {
         health_message =
            "Not all registered timeframe caches are ready.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(!m_config.require_all_timeframes_ready &&
         !m_registry.RequiredCachesReady())
        {
         health_message =
            "One or more required timeframe caches are not ready.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      health_message =
         "Timeframe Engine is healthy.";

      return(
         FTS_MODULE_HEALTH_HEALTHY);
     }

   //+------------------------------------------------------------------+
   //| Return public snapshot.                                         |
   //+------------------------------------------------------------------+
   SFTSTimeframeEngineSnapshot Snapshot()
     {
      UpdateSnapshot();

      return(m_snapshot);
     }

   //+------------------------------------------------------------------+
   //| Return aggregate statistics.                                    |
   //+------------------------------------------------------------------+
   SFTSTimeframeEngineStatistics Statistics()
     {
      return(m_statistics);
     }

   //+------------------------------------------------------------------+
   //| Return current configuration.                                   |
   //+------------------------------------------------------------------+
   SFTSTimeframeEngineConfig Configuration()
     {
      return(m_config);
     }

   //+------------------------------------------------------------------+
   //| Return current refresh cycle.                                   |
   //+------------------------------------------------------------------+
   ulong RefreshCycle()
     {
      return(m_refresh_cycle);
     }

   //+------------------------------------------------------------------+
   //| Return current mapping cycle.                                   |
   //+------------------------------------------------------------------+
   ulong MappingCycle()
     {
      return(m_mapping_cycle);
     }

   //+------------------------------------------------------------------+
   //| Return number of registered timeframes.                         |
   //+------------------------------------------------------------------+
   int TimeframeCount()
     {
      return(
         m_registry.Count());
     }

   //+------------------------------------------------------------------+
   //| Return whether one timeframe is registered.                     |
   //+------------------------------------------------------------------+
   bool ContainsTimeframe(
      const ENUM_TIMEFRAMES timeframe)
     {
      return(
         m_registry.Find(
            timeframe) >= 0);
     }

   //+------------------------------------------------------------------+
   //| Return lifecycle state.                                         |
   //+------------------------------------------------------------------+
   ENUM_FTS_TIMEFRAME_ENGINE_STATE State()
     {
      UpdateSnapshot();

      return(
         m_snapshot.state);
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
   //| Return structural validity.                                     |
   //+------------------------------------------------------------------+
   bool IsValid()
     {
      UpdateSnapshot();

      return(m_snapshot.valid);
     }

   //+------------------------------------------------------------------+
   //| Return concise Engine summary.                                  |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      UpdateSnapshot();

      return(
         StringFormat(
            "state=%s configured=%d synchronized=%d ready=%d stale=%d "
            "failed=%d cached_bars=%d valid_bars=%d refresh_cycle=%I64u "
            "mapping_cycle=%I64u initialized=%s running=%s "
            "operational=%s valid=%s",
            FTSTimeframeEngineStateToString(
               m_snapshot.state),
            m_snapshot.configured_timeframes,
            m_snapshot.synchronized_timeframes,
            m_snapshot.ready_timeframes,
            m_snapshot.stale_timeframes,
            m_snapshot.failed_timeframes,
            m_snapshot.total_cached_bars,
            m_snapshot.total_valid_bars,
            m_snapshot.refresh_cycle,
            m_snapshot.mapping_cycle,
            m_snapshot.initialized ?
               "true" :
               "false",
            m_snapshot.running ?
               "true" :
               "false",
            m_snapshot.operational ?
               "true" :
               "false",
            m_snapshot.valid ?
               "true" :
               "false"));
     }

   //+------------------------------------------------------------------+
   //| Return detailed Engine statistics.                              |
   //+------------------------------------------------------------------+
   string StatisticsText()
     {
      return(
         StringFormat(
            "registration_attempts=%I64u registration_success=%I64u "
            "registration_failure=%I64u registration_rate=%.2f%% "
            "duplicates=%I64u synchronization_attempts=%I64u "
            "synchronization_success=%I64u synchronization_failure=%I64u "
            "synchronization_rate=%.2f%% synchronization_retries=%I64u "
            "synchronization_retry_success=%I64u timeouts=%I64u "
            "refresh_attempts=%I64u refresh_success=%I64u "
            "refresh_failure=%I64u refresh_rate=%.2f%% copied_bars=%I64u "
            "validated_bars=%I64u rejected_bars=%I64u invalid_ohlc=%I64u "
            "duplicate_timestamps=%I64u non_monotonic=%I64u gaps=%I64u "
            "cache_reads=%I64u cache_success=%I64u cache_failure=%I64u "
            "cache_rate=%.2f%% mapping_attempts=%I64u mapping_success=%I64u "
            "mapping_failure=%I64u mapping_rate=%.2f%% exact=%I64u "
            "nearest_older=%I64u new_bar_checks=%I64u new_bars=%I64u "
            "refresh_events=%I64u new_bar_events=%I64u health_events=%I64u "
            "publication_failures=%I64u last_error=%s",
            m_statistics.timeframe_registration_attempts,
            m_statistics.successful_timeframe_registrations,
            m_statistics.failed_timeframe_registrations,
            m_statistics.RegistrationSuccessRatePercent(),
            m_statistics.duplicate_timeframe_requests,
            m_statistics.synchronization_attempts,
            m_statistics.successful_synchronizations,
            m_statistics.failed_synchronizations,
            m_statistics.SynchronizationSuccessRatePercent(),
            m_statistics.synchronization_retry_events,
            m_statistics.synchronization_success_after_retry,
            m_statistics.synchronization_timeouts,
            m_statistics.refresh_attempts,
            m_statistics.successful_refreshes,
            m_statistics.failed_refreshes,
            m_statistics.RefreshSuccessRatePercent(),
            m_statistics.copied_bars,
            m_statistics.validated_bars,
            m_statistics.rejected_bars,
            m_statistics.invalid_ohlc_bars,
            m_statistics.duplicate_timestamp_bars,
            m_statistics.non_monotonic_timestamp_bars,
            m_statistics.abnormal_gap_events,
            m_statistics.cache_reads,
            m_statistics.successful_cache_reads,
            m_statistics.failed_cache_reads,
            m_statistics.CacheReadSuccessRatePercent(),
            m_statistics.mapping_attempts,
            m_statistics.successful_mappings,
            m_statistics.failed_mappings,
            m_statistics.MappingSuccessRatePercent(),
            m_statistics.exact_mappings,
            m_statistics.nearest_older_mappings,
            m_statistics.new_bar_checks,
            m_statistics.new_bars_detected,
            m_statistics.published_refresh_events,
            m_statistics.published_new_bar_events,
            m_statistics.published_health_warnings,
            m_statistics.publication_failures,
            m_statistics.last_error));
     }
  };
  
  //+------------------------------------------------------------------+
//| Public timeframe-bar range.                                      |
//+------------------------------------------------------------------+
struct SFTSTimeframeBarRange
  {
   SFTSTimeframeBar bars[];

   ENUM_TIMEFRAMES timeframe;

   int             start_shift;
   int             requested_count;
   int             copied_count;

   bool            closed_bars_only;
   bool            fresh_required;
   bool            valid;

   string          error_message;

   //+------------------------------------------------------------------+
   //| Reset range.                                                     |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(bars);

      timeframe =
         PERIOD_CURRENT;

      start_shift =
         FTS_TIMEFRAME_INVALID_SHIFT;

      requested_count =
         0;

      copied_count =
         0;

      closed_bars_only =
         true;

      fresh_required =
         true;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one range index is available.                    |
   //+------------------------------------------------------------------+
   bool HasBar(
      const int index) const
     {
      return(
         valid &&
         index >= 0 &&
         index < copied_count &&
         index < ArraySize(bars));
     }
  };

//+------------------------------------------------------------------+
//| Public comparison between two timeframe bars.                    |
//+------------------------------------------------------------------+
struct SFTSTimeframeBarComparison
  {
   SFTSTimeframeBar first;
   SFTSTimeframeBar second;

   double           high_difference;
   double           low_difference;
   double           close_difference;
   double           range_difference;
   double           body_difference;

   bool             first_higher_high;
   bool             first_higher_low;
   bool             first_lower_high;
   bool             first_lower_low;

   bool             valid;

   string           error_message;

   //+------------------------------------------------------------------+
   //| Reset comparison.                                                |
   //+------------------------------------------------------------------+
   void Reset()
     {
      first.Reset();
      second.Reset();

      high_difference =
         0.0;

      low_difference =
         0.0;

      close_difference =
         0.0;

      range_difference =
         0.0;

      body_difference =
         0.0;

      first_higher_high =
         false;

      first_higher_low =
         false;

      first_lower_high =
         false;

      first_lower_low =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete Timeframe Engine diagnostic report.                     |
//+------------------------------------------------------------------+
struct SFTSTimeframeDiagnosticReport
  {
   SFTSTimeframeEngineSnapshot   snapshot;
   SFTSTimeframeEngineStatistics statistics;
   SFTSTimeframeEngineConfig     configuration;

   ENUM_FTS_MODULE_HEALTH        module_health;

   string                        health_message;
   string                        summary_text;
   string                        statistics_text;
   string                        configuration_text;

   bool                          statistics_consistent;
   bool                          synchronization_consistent;
   bool                          mapping_consistent;
   bool                          snapshot_consistent;
   bool                          operational;
   bool                          valid;

   string                        error_message;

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

      statistics_text =
         "";

      configuration_text =
         "";

      statistics_consistent =
         false;

      synchronization_consistent =
         false;

      mapping_consistent =
         false;

      snapshot_consistent =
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
//| Convert bar policy to text.                                      |
//+------------------------------------------------------------------+
string FTSTimeframeBarPolicyToString(
   const ENUM_FTS_TIMEFRAME_BAR_POLICY policy)
  {
   switch(policy)
     {
      case FTS_TIMEFRAME_ALLOW_FORMING_BAR:
         return("ALLOW_FORMING_BAR");

      case FTS_TIMEFRAME_CLOSED_BARS_ONLY:
         return("CLOSED_BARS_ONLY");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate one closed timeframe bar.                               |
//+------------------------------------------------------------------+
bool FTSValidateClosedTimeframeBar(
   const SFTSTimeframeBar &bar,
   string                 &error_message)
  {
   error_message =
      "";

   if(!FTSValidateTimeframeBar(
         bar,
         error_message))
      return(false);

   if(bar.shift < 1)
     {
      error_message =
         "Closed timeframe bar must have shift one or greater.";

      return(false);
     }

   if(bar.forming)
     {
      error_message =
         "Closed timeframe bar cannot be marked as forming.";

      return(false);
     }

   if(!bar.valid)
     {
      error_message =
         "Closed timeframe bar is not marked valid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one mapped timeframe result.                            |
//+------------------------------------------------------------------+
bool FTSValidateTimeframeMappingResult(
   const SFTSTimeframeMappingResult &result,
   const bool                        require_closed,
   string                           &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Timeframe mapping result is invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Timeframe mapping result has no symbol.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.source_timeframe))
     {
      error_message =
         "Timeframe mapping source timeframe is invalid.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.target_timeframe))
     {
      error_message =
         "Timeframe mapping target timeframe is invalid.";

      return(false);
     }

   if(result.requested_time <= 0)
     {
      error_message =
         "Timeframe mapping requested time is invalid.";

      return(false);
     }

   if(result.mapped_open_time <= 0 ||
      result.mapped_close_time <=
         result.mapped_open_time)
     {
      error_message =
         "Timeframe mapping bar boundaries are invalid.";

      return(false);
     }

   if(result.requested_time <
         result.mapped_open_time ||
      result.requested_time >=
         result.mapped_close_time)
     {
      error_message =
         "Mapped timeframe bar does not contain the requested timestamp.";

      return(false);
     }

   if(result.target_shift < 0)
     {
      error_message =
         "Timeframe mapping target shift is invalid.";

      return(false);
     }

   if(result.mapping_mode ==
         FTS_TIMEFRAME_MAPPING_EXACT &&
      !result.exact_match)
     {
      error_message =
         "Exact timeframe mapping is not an exact timestamp match.";

      return(false);
     }

   if(require_closed &&
      !result.closed_bar)
     {
      error_message =
         "Timeframe mapping resolved to a forming bar.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate logical Timeframe Engine statistics accounting.         |
//+------------------------------------------------------------------+
bool FTSValidateTimeframeStatisticsAccounting(
   const SFTSTimeframeEngineStatistics &statistics,
   string                              &error_message)
  {
   error_message =
      "";

   if(statistics.successful_timeframe_registrations +
      statistics.failed_timeframe_registrations >
      statistics.timeframe_registration_attempts)
     {
      error_message =
         "Timeframe registration outcomes exceed registration attempts.";

      return(false);
     }

   if(statistics.duplicate_timeframe_requests >
      statistics.successful_timeframe_registrations)
     {
      error_message =
         "Duplicate timeframe requests exceed successful registrations.";

      return(false);
     }

   if(statistics.successful_synchronizations +
      statistics.failed_synchronizations >
      statistics.synchronization_attempts)
     {
      error_message =
         "Synchronization outcomes exceed synchronization attempts.";

      return(false);
     }

   if(statistics.successful_refreshes +
      statistics.failed_refreshes >
      statistics.refresh_attempts)
     {
      error_message =
         "Refresh outcomes exceed refresh attempts.";

      return(false);
     }

   if(statistics.successful_cache_reads +
      statistics.failed_cache_reads >
      statistics.cache_reads)
     {
      error_message =
         "Cache-read outcomes exceed cache-read attempts.";

      return(false);
     }

   if(statistics.successful_mappings +
      statistics.failed_mappings >
      statistics.mapping_attempts)
     {
      error_message =
         "Mapping outcomes exceed mapping attempts.";

      return(false);
     }

   if(statistics.exact_mappings +
      statistics.nearest_older_mappings >
      statistics.successful_mappings)
     {
      error_message =
         "Mapping classifications exceed successful mappings.";

      return(false);
     }

   if(statistics.new_bars_detected >
      statistics.new_bar_checks)
     {
      error_message =
         "Detected new bars exceed new-bar checks.";

      return(false);
     }

   if(statistics.validated_bars >
      statistics.copied_bars)
     {
      error_message =
         "Validated bars exceed copied bars.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate synchronization retry accounting.                       |
//+------------------------------------------------------------------+
bool FTSValidateTimeframeSynchronizationAccounting(
   const SFTSTimeframeEngineStatistics &statistics,
   string                              &error_message)
  {
   error_message =
      "";

   if(statistics.synchronization_retry_events >
      statistics.synchronization_attempts *
      (ulong)FTS_MAX_TIMEFRAME_SYNC_RETRIES)
     {
      error_message =
         "Synchronization retry events exceed the bounded maximum.";

      return(false);
     }

   if(statistics.synchronization_success_after_retry >
      statistics.successful_synchronizations)
     {
      error_message =
         "Synchronization successes after retry exceed successful synchronizations.";

      return(false);
     }

   if(statistics.synchronization_timeouts >
      statistics.failed_synchronizations)
     {
      error_message =
         "Synchronization timeouts exceed failed synchronizations.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate mapping accounting.                                     |
//+------------------------------------------------------------------+
bool FTSValidateTimeframeMappingAccounting(
   const SFTSTimeframeEngineStatistics &statistics,
   string                              &error_message)
  {
   error_message =
      "";

   if(statistics.successful_mappings +
      statistics.failed_mappings >
      statistics.mapping_attempts)
     {
      error_message =
         "Mapping outcomes exceed mapping attempts.";

      return(false);
     }

   if(statistics.exact_mappings >
      statistics.successful_mappings)
     {
      error_message =
         "Exact mappings exceed successful mappings.";

      return(false);
     }

   if(statistics.nearest_older_mappings >
      statistics.successful_mappings)
     {
      error_message =
         "Nearest-older mappings exceed successful mappings.";

      return(false);
     }

   if(statistics.exact_mappings +
      statistics.nearest_older_mappings >
      statistics.successful_mappings)
     {
      error_message =
         "Mapping subtype totals exceed successful mappings.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate snapshot consistency.                                   |
//+------------------------------------------------------------------+
bool FTSValidateTimeframeSnapshot(
   const SFTSTimeframeEngineSnapshot &snapshot,
   string                            &error_message)
  {
   error_message =
      "";

   if(snapshot.configured_timeframes < 0 ||
      snapshot.configured_timeframes >
         FTS_MAX_TIMEFRAME_CONTEXTS)
     {
      error_message =
         "Configured timeframe count is outside supported bounds.";

      return(false);
     }

   if(snapshot.synchronized_timeframes < 0 ||
      snapshot.ready_timeframes < 0 ||
      snapshot.stale_timeframes < 0 ||
      snapshot.failed_timeframes < 0)
     {
      error_message =
         "Snapshot contains a negative timeframe-state count.";

      return(false);
     }

   if(snapshot.synchronized_timeframes >
      snapshot.configured_timeframes)
     {
      error_message =
         "Synchronized timeframe count exceeds configured timeframe count.";

      return(false);
     }

   if(snapshot.ready_timeframes >
      snapshot.configured_timeframes)
     {
      error_message =
         "Ready timeframe count exceeds configured timeframe count.";

      return(false);
     }

   if(snapshot.stale_timeframes >
      snapshot.configured_timeframes)
     {
      error_message =
         "Stale timeframe count exceeds configured timeframe count.";

      return(false);
     }

   if(snapshot.failed_timeframes >
      snapshot.configured_timeframes)
     {
      error_message =
         "Failed timeframe count exceeds configured timeframe count.";

      return(false);
     }

   if(snapshot.total_cached_bars < 0 ||
      snapshot.total_valid_bars < 0)
     {
      error_message =
         "Snapshot contains a negative cached-bar count.";

      return(false);
     }

   if(snapshot.total_valid_bars >
      snapshot.total_cached_bars)
     {
      error_message =
         "Total valid bars exceed total cached bars.";

      return(false);
     }

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.running ||
       !snapshot.valid))
     {
      error_message =
         "Operational snapshot must be initialized, running, and valid.";

      return(false);
     }

   if(snapshot.failed_timeframes > 0 &&
      snapshot.operational)
     {
      error_message =
         "Snapshot cannot be operational while timeframe caches have failed.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Compare two valid timeframe bars.                                |
//+------------------------------------------------------------------+
bool FTSCompareTimeframeBars(
   const SFTSTimeframeBar       &first,
   const SFTSTimeframeBar       &second,
   SFTSTimeframeBarComparison  &comparison,
   string                      &error_message)
  {
   comparison.Reset();

   error_message =
      "";

   string first_error =
      "";

   if(!FTSValidateTimeframeBar(
         first,
         first_error))
     {
      error_message =
         StringFormat(
            "First timeframe bar is invalid: %s",
            first_error);

      comparison.error_message =
         error_message;

      return(false);
     }

   string second_error =
      "";

   if(!FTSValidateTimeframeBar(
         second,
         second_error))
     {
      error_message =
         StringFormat(
            "Second timeframe bar is invalid: %s",
            second_error);

      comparison.error_message =
         error_message;

      return(false);
     }

   if(first.symbol !=
      second.symbol)
     {
      error_message =
         "Timeframe bars cannot be compared across different symbols.";

      comparison.error_message =
         error_message;

      return(false);
     }

   comparison.first =
      first;

   comparison.second =
      second;

   comparison.high_difference =
      first.high-
      second.high;

   comparison.low_difference =
      first.low-
      second.low;

   comparison.close_difference =
      first.close-
      second.close;

   comparison.range_difference =
      first.Range()-
      second.Range();

   comparison.body_difference =
      first.BodySize()-
      second.BodySize();

   comparison.first_higher_high =
      first.high >
      second.high;

   comparison.first_higher_low =
      first.low >
      second.low;

   comparison.first_lower_high =
      first.high <
      second.high;

   comparison.first_lower_low =
      first.low <
      second.low;

   comparison.valid =
      true;

   return(true);
  }

//+------------------------------------------------------------------+
//| Non-owning query facade for downstream modules.                  |
//+------------------------------------------------------------------+
class CFTSTimeframeQueryFacade
  {
private:
   CFTSTimeframeEngine *m_engine;

   bool                 m_initialized;

   //+------------------------------------------------------------------+
   //| Validate facade and Engine state.                               |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Timeframe Query facade is not initialized.";

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Timeframe Engine is not initialized.";

         return(false);
        }

      if(!m_engine.IsRunning())
        {
         error_message =
            "Timeframe Engine is not running.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTimeframeQueryFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize with externally owned Engine.                        |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSTimeframeEngine *engine,
      string              &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Timeframe Query facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Timeframe Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Timeframe Engine must be initialized before the Query facade.";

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
   //| Retrieve one closed bar.                                        |
   //+------------------------------------------------------------------+
   bool GetClosedBar(
      const ENUM_TIMEFRAMES timeframe,
      const int             shift,
      const bool            require_fresh,
      SFTSTimeframeBar     &bar,
      string               &error_message)
     {
      bar.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

      if(shift < 1)
        {
         error_message =
            "Closed-bar query requires shift one or greater.";

         return(false);
        }

      if(!m_engine.GetBar(
            timeframe,
            shift,
            true,
            require_fresh,
            bar,
            error_message))
         return(false);

      string validation_error =
         "";

      if(!FTSValidateClosedTimeframeBar(
            bar,
            validation_error))
        {
         error_message =
            validation_error;

         bar.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve current forming bar.                                   |
   //+------------------------------------------------------------------+
   bool GetFormingBar(
      const ENUM_TIMEFRAMES timeframe,
      const bool            require_fresh,
      SFTSTimeframeBar     &bar,
      string               &error_message)
     {
      bar.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

      if(!m_engine.GetBar(
            timeframe,
            0,
            false,
            require_fresh,
            bar,
            error_message))
         return(false);

      if(!bar.forming)
        {
         error_message =
            "Shift-zero timeframe bar is not marked as forming.";

         bar.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy a range containing closed bars only.                       |
   //+------------------------------------------------------------------+
   bool CopyClosedBars(
      const ENUM_TIMEFRAMES timeframe,
      const int             start_shift,
      const int             requested_count,
      const bool            require_fresh,
      SFTSTimeframeBarRange &range,
      string               &error_message)
     {
      range.Reset();

      error_message =
         "";

      range.timeframe =
         FTSResolveTimeframe(
            timeframe);

      range.start_shift =
         start_shift;

      range.requested_count =
         requested_count;

      range.closed_bars_only =
         true;

      range.fresh_required =
         require_fresh;

      if(!ValidateState(
            error_message))
        {
         range.error_message =
            error_message;

         return(false);
        }

      if(start_shift < 1)
        {
         error_message =
            "Closed-bar range must begin at shift one or greater.";

         range.error_message =
            error_message;

         return(false);
        }

      if(requested_count < 1 ||
         requested_count >
            FTS_MAX_TIMEFRAME_CACHE_BARS)
        {
         error_message =
            StringFormat(
               "Closed-bar range count must be between 1 and %d.",
               FTS_MAX_TIMEFRAME_CACHE_BARS);

         range.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.CopyBars(
            timeframe,
            start_shift,
            requested_count,
            true,
            require_fresh,
            range.bars,
            range.copied_count,
            error_message))
        {
         range.error_message =
            error_message;

         return(false);
        }

      if(range.copied_count !=
         requested_count ||
         ArraySize(range.bars) !=
            requested_count)
        {
         error_message =
            StringFormat(
               "Closed-bar range is incomplete: requested=%d copied=%d array=%d.",
               requested_count,
               range.copied_count,
               ArraySize(range.bars));

         range.error_message =
            error_message;

         return(false);
        }

      for(int i = 0;
          i < range.copied_count;
          i++)
        {
         string bar_error =
            "";

         if(!FTSValidateClosedTimeframeBar(
               range.bars[i],
               bar_error))
           {
            error_message =
               StringFormat(
                  "Closed-bar range validation failed at index %d: %s",
                  i,
                  bar_error);

            range.error_message =
               error_message;

            return(false);
           }
        }

      range.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Map timestamp to a closed target bar.                           |
   //+------------------------------------------------------------------+
   bool MapClosedTime(
      const ENUM_TIMEFRAMES                 source_timeframe,
      const ENUM_TIMEFRAMES                 target_timeframe,
      const datetime                        requested_time,
      const ENUM_FTS_TIMEFRAME_MAPPING_MODE mapping_mode,
      const bool                            allow_terminal_fallback,
      SFTSTimeframeMappingResult           &result,
      string                               &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

      if(!m_engine.MapByTime(
            source_timeframe,
            target_timeframe,
            requested_time,
            mapping_mode,
            true,
            allow_terminal_fallback,
            result))
        {
         error_message =
            result.error_message;

         return(false);
        }

      if(!FTSValidateTimeframeMappingResult(
            result,
            true,
            error_message))
        {
         result.valid =
            false;

         result.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Map one closed source bar to a closed target bar.               |
   //+------------------------------------------------------------------+
   bool MapClosedBar(
      const SFTSTimeframeBar               &source_bar,
      const ENUM_TIMEFRAMES                 target_timeframe,
      const ENUM_FTS_TIMEFRAME_MAPPING_MODE mapping_mode,
      const bool                            allow_terminal_fallback,
      SFTSTimeframeMappingResult           &result,
      string                               &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

      string source_error =
         "";

      if(!FTSValidateClosedTimeframeBar(
            source_bar,
            source_error))
        {
         error_message =
            StringFormat(
               "Source bar cannot be mapped as a closed bar: %s",
               source_error);

         return(false);
        }

      if(!m_engine.MapSourceBar(
            source_bar,
            target_timeframe,
            mapping_mode,
            true,
            allow_terminal_fallback,
            result))
        {
         error_message =
            result.error_message;

         return(false);
        }

      if(!FTSValidateTimeframeMappingResult(
            result,
            true,
            error_message))
        {
         result.valid =
            false;

         result.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Compare two cached closed bars.                                 |
   //+------------------------------------------------------------------+
   bool CompareClosedBars(
      const ENUM_TIMEFRAMES        timeframe,
      const int                    first_shift,
      const int                    second_shift,
      const bool                   require_fresh,
      SFTSTimeframeBarComparison  &comparison,
      string                      &error_message)
     {
      comparison.Reset();

      error_message =
         "";

      if(!ValidateState(
            error_message))
         return(false);

      SFTSTimeframeBar first;
      first.Reset();

      if(!GetClosedBar(
            timeframe,
            first_shift,
            require_fresh,
            first,
            error_message))
         return(false);

      SFTSTimeframeBar second;
      second.Reset();

      if(!GetClosedBar(
            timeframe,
            second_shift,
            require_fresh,
            second,
            error_message))
         return(false);

      return(
         FTSCompareTimeframeBars(
            first,
            second,
            comparison,
            error_message));
     }
  };

//+------------------------------------------------------------------+
//| Non-owning Timeframe Engine diagnostics facade.                  |
//+------------------------------------------------------------------+
class CFTSTimeframeDiagnosticsFacade
  {
private:
   CFTSTimeframeEngine *m_engine;

   bool                 m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTimeframeDiagnosticsFacade()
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
      CFTSTimeframeEngine *engine,
      string              &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Timeframe Diagnostics facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Timeframe Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Timeframe Engine must be initialized before diagnostics.";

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
   //| Return diagnostics-facade state.                                |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(
         m_initialized &&
         m_engine != NULL);
     }

   //+------------------------------------------------------------------+
   //| Build complete diagnostic report.                              |
   //+------------------------------------------------------------------+
   bool BuildReport(
      SFTSTimeframeDiagnosticReport &report,
      string                       &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Timeframe Diagnostics facade is not initialized.";

         report.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Timeframe Engine is not initialized.";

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

      report.statistics_text =
         m_engine.StatisticsText();

      report.configuration_text =
         FTSTimeframeConfigurationToString(
            report.configuration);

      string accounting_error =
         "";

      report.statistics_consistent =
         FTSValidateTimeframeStatisticsAccounting(
            report.statistics,
            accounting_error);

      if(!report.statistics_consistent)
        {
         error_message =
            accounting_error;

         report.error_message =
            error_message;

         return(false);
        }

      string synchronization_error =
         "";

      report.synchronization_consistent =
         FTSValidateTimeframeSynchronizationAccounting(
            report.statistics,
            synchronization_error);

      if(!report.synchronization_consistent)
        {
         error_message =
            synchronization_error;

         report.error_message =
            error_message;

         return(false);
        }

      string mapping_error =
         "";

      report.mapping_consistent =
         FTSValidateTimeframeMappingAccounting(
            report.statistics,
            mapping_error);

      if(!report.mapping_consistent)
        {
         error_message =
            mapping_error;

         report.error_message =
            error_message;

         return(false);
        }

      string snapshot_error =
         "";

      report.snapshot_consistent =
         FTSValidateTimeframeSnapshot(
            report.snapshot,
            snapshot_error);

      if(!report.snapshot_consistent)
        {
         error_message =
            snapshot_error;

         report.error_message =
            error_message;

         return(false);
        }

      report.operational =
         report.snapshot.operational &&
         report.module_health ==
            FTS_MODULE_HEALTH_HEALTHY;

      report.valid =
         report.snapshot.valid &&
         report.statistics_consistent &&
         report.synchronization_consistent &&
         report.mapping_consistent &&
         report.snapshot_consistent &&
         StringLen(
            report.summary_text) > 0 &&
         StringLen(
            report.statistics_text) > 0 &&
         StringLen(
            report.configuration_text) > 0;

      if(!report.valid)
        {
         error_message =
            StringFormat(
               "Timeframe diagnostic report is invalid: "
               "snapshot_valid=%s statistics=%s synchronization=%s "
               "mapping=%s snapshot_consistency=%s health=%d.",
               report.snapshot.valid ?
                  "true" :
                  "false",
               report.statistics_consistent ?
                  "true" :
                  "false",
               report.synchronization_consistent ?
                  "true" :
                  "false",
               report.mapping_consistent ?
                  "true" :
                  "false",
               report.snapshot_consistent ?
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
      const SFTSTimeframeDiagnosticReport &report)
     {
      return(
         StringFormat(
            "operational=%s valid=%s statistics_consistent=%s "
            "synchronization_consistent=%s mapping_consistent=%s "
            "snapshot_consistent=%s health=%d health_message=%s | "
            "%s | %s | %s",
            report.operational ?
               "true" :
               "false",
            report.valid ?
               "true" :
               "false",
            report.statistics_consistent ?
               "true" :
               "false",
            report.synchronization_consistent ?
               "true" :
               "false",
            report.mapping_consistent ?
               "true" :
               "false",
            report.snapshot_consistent ?
               "true" :
               "false",
            (int)report.module_health,
            report.health_message,
            report.summary_text,
            report.statistics_text,
            report.configuration_text));
     }
  };
#endif