//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_IndicatorEngine.mqh                                 |
//+------------------------------------------------------------------+

#ifndef FTS_INDICATOR_ENGINE_MQH
#define FTS_INDICATOR_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>
#include <Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh>

#define FTS_INDICATOR_ENGINE_VERSION                  "1.10"
#define FTS_MAX_INDICATOR_HANDLES                      128
#define FTS_MAX_INDICATOR_BUFFERS_PER_HANDLE           8
#define FTS_MAX_INDICATOR_CACHE_VALUES                 4096
#define FTS_MAX_INDICATOR_NAME_LENGTH                  128
#define FTS_INDICATOR_DEFAULT_EMPTY_VALUE              DBL_MAX

#define FTS_MAX_INDICATOR_READINESS_RETRY_ATTEMPTS     100
#define FTS_MAX_INDICATOR_COPY_RETRY_ATTEMPTS          20
#define FTS_MAX_INDICATOR_RETRY_DELAY_MILLISECONDS     1000
#define FTS_MAX_INDICATOR_TOTAL_WARMUP_MILLISECONDS    10000

//+------------------------------------------------------------------+
//| Supported built-in indicator families.                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_INDICATOR_TYPE
  {
   FTS_INDICATOR_NONE = 0,

   FTS_INDICATOR_MA,
   FTS_INDICATOR_ATR,
   FTS_INDICATOR_RSI,
   FTS_INDICATOR_ADX,
   FTS_INDICATOR_MACD,
   FTS_INDICATOR_STOCHASTIC,
   FTS_INDICATOR_CCI,
   FTS_INDICATOR_MOMENTUM,
   FTS_INDICATOR_WPR,
   FTS_INDICATOR_MFI,
   FTS_INDICATOR_OBV,
   FTS_INDICATOR_STDDEV,
   FTS_INDICATOR_BANDS,
   FTS_INDICATOR_ENVELOPES,
   FTS_INDICATOR_ICHIMOKU,
   FTS_INDICATOR_FRACTALS,
   FTS_INDICATOR_ALLIGATOR,
   FTS_INDICATOR_AO,
   FTS_INDICATOR_AC,
   FTS_INDICATOR_CUSTOM
  };

//+------------------------------------------------------------------+
//| Indicator-handle lifecycle state.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_INDICATOR_HANDLE_STATE
  {
   FTS_INDICATOR_HANDLE_UNREGISTERED = 0,
   FTS_INDICATOR_HANDLE_REGISTERED,
   FTS_INDICATOR_HANDLE_CREATING,
   FTS_INDICATOR_HANDLE_READY,
   FTS_INDICATOR_HANDLE_REFRESHING,
   FTS_INDICATOR_HANDLE_STALE,
   FTS_INDICATOR_HANDLE_FAILED,
   FTS_INDICATOR_HANDLE_RELEASED
  };

//+------------------------------------------------------------------+
//| Indicator data-health state.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_INDICATOR_HEALTH
  {
   FTS_INDICATOR_HEALTH_UNKNOWN = 0,
   FTS_INDICATOR_HEALTH_HEALTHY,
   FTS_INDICATOR_HEALTH_DEGRADED,
   FTS_INDICATOR_HEALTH_UNHEALTHY
  };

//+------------------------------------------------------------------+
//| Refresh policy.                                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_INDICATOR_REFRESH_POLICY
  {
   FTS_INDICATOR_REFRESH_MANUAL = 0,
   FTS_INDICATOR_REFRESH_EVERY_TICK,
   FTS_INDICATOR_REFRESH_NEW_BAR,
   FTS_INDICATOR_REFRESH_ON_DEMAND
  };

//+------------------------------------------------------------------+
//| Standard logical indicator-buffer roles.                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_INDICATOR_BUFFER_ROLE
  {
   FTS_BUFFER_ROLE_NONE = 0,

   FTS_BUFFER_ROLE_MAIN,
   FTS_BUFFER_ROLE_SIGNAL,

   FTS_BUFFER_ROLE_PLUS_DI,
   FTS_BUFFER_ROLE_MINUS_DI,

   FTS_BUFFER_ROLE_UPPER,
   FTS_BUFFER_ROLE_MIDDLE,
   FTS_BUFFER_ROLE_LOWER,

   FTS_BUFFER_ROLE_TENKAN,
   FTS_BUFFER_ROLE_KIJUN,
   FTS_BUFFER_ROLE_SENKOU_A,
   FTS_BUFFER_ROLE_SENKOU_B,
   FTS_BUFFER_ROLE_CHIKOU,

   FTS_BUFFER_ROLE_UPPER_FRACTAL,
   FTS_BUFFER_ROLE_LOWER_FRACTAL,

   FTS_BUFFER_ROLE_GATOR_JAW,
   FTS_BUFFER_ROLE_GATOR_TEETH,
   FTS_BUFFER_ROLE_GATOR_LIPS,

   FTS_BUFFER_ROLE_CUSTOM_1,
   FTS_BUFFER_ROLE_CUSTOM_2,
   FTS_BUFFER_ROLE_CUSTOM_3,
   FTS_BUFFER_ROLE_CUSTOM_4,
   FTS_BUFFER_ROLE_CUSTOM_5,
   FTS_BUFFER_ROLE_CUSTOM_6,
   FTS_BUFFER_ROLE_CUSTOM_7,
   FTS_BUFFER_ROLE_CUSTOM_8
  };

//+------------------------------------------------------------------+
//| Indicator Engine configuration.                                  |
//+------------------------------------------------------------------+
struct SFTSIndicatorEngineConfig
  {
   bool enabled;

   int  maximum_handles;
   int  maximum_buffers_per_handle;
   int  default_cache_values;
   int  minimum_calculated_bars;

   bool require_symbol_synchronization;
   bool validate_every_value;
   bool reject_empty_values;
   bool recreate_invalid_handles;
   bool release_handles_on_stop;
   bool publish_refresh_events;
   bool publish_health_warnings;
   bool log_successful_handle_creation;
   bool log_successful_refreshes;

   //--- Bounded terminal-calculation readiness controls.
   bool enable_synchronous_warmup;
   int  readiness_retry_attempts;
   int  readiness_retry_delay_milliseconds;
   int  copy_retry_attempts;
   int  copy_retry_delay_milliseconds;

   ENUM_FTS_INDICATOR_REFRESH_POLICY refresh_policy;

   ulong handle_creation_threshold_microseconds;
   ulong buffer_refresh_threshold_microseconds;
   ulong cache_read_threshold_microseconds;

   //+------------------------------------------------------------------+
   //| Set safe production defaults.                                   |
   //+------------------------------------------------------------------+
   void SetDefaults()
     {
      enabled =
         true;

      maximum_handles =
         64;

      maximum_buffers_per_handle =
         FTS_MAX_INDICATOR_BUFFERS_PER_HANDLE;

      default_cache_values =
         500;

      minimum_calculated_bars =
         50;

      require_symbol_synchronization =
         true;

      validate_every_value =
         true;

      reject_empty_values =
         true;

      recreate_invalid_handles =
         true;

      release_handles_on_stop =
         false;

      publish_refresh_events =
         true;

      publish_health_warnings =
         true;

      log_successful_handle_creation =
         false;

      log_successful_refreshes =
         false;

      enable_synchronous_warmup =
         true;

      readiness_retry_attempts =
         10;

      readiness_retry_delay_milliseconds =
         20;

      copy_retry_attempts =
         3;

      copy_retry_delay_milliseconds =
         10;

      refresh_policy =
         FTS_INDICATOR_REFRESH_ON_DEMAND;

      handle_creation_threshold_microseconds =
         10000;

      buffer_refresh_threshold_microseconds =
         10000;

      cache_read_threshold_microseconds =
         1000;
     }

   //+------------------------------------------------------------------+
   //| Return configured maximum BarsCalculated wait time.             |
   //+------------------------------------------------------------------+
   int ReadinessMaximumWaitMilliseconds() const
     {
      if(!enable_synchronous_warmup ||
         readiness_retry_attempts <= 1)
         return(0);

      return(
         (readiness_retry_attempts-1) *
         readiness_retry_delay_milliseconds);
     }

   //+------------------------------------------------------------------+
   //| Return configured maximum CopyBuffer wait per buffer.           |
   //+------------------------------------------------------------------+
   int CopyMaximumWaitMilliseconds() const
     {
      if(!enable_synchronous_warmup ||
         copy_retry_attempts <= 1)
         return(0);

      return(
         (copy_retry_attempts-1) *
         copy_retry_delay_milliseconds);
     }

   //+------------------------------------------------------------------+
   //| Validate configuration boundaries.                              |
   //+------------------------------------------------------------------+
   bool Validate(
      string &error_message) const
     {
      error_message = "";

      if(maximum_handles < 1 ||
         maximum_handles >
            FTS_MAX_INDICATOR_HANDLES)
        {
         error_message =
            StringFormat(
               "Maximum indicator handles must be between 1 and %d.",
               FTS_MAX_INDICATOR_HANDLES);

         return(false);
        }

      if(maximum_buffers_per_handle < 1 ||
         maximum_buffers_per_handle >
            FTS_MAX_INDICATOR_BUFFERS_PER_HANDLE)
        {
         error_message =
            StringFormat(
               "Maximum buffers per handle must be between 1 and %d.",
               FTS_MAX_INDICATOR_BUFFERS_PER_HANDLE);

         return(false);
        }

      if(default_cache_values < 1 ||
         default_cache_values >
            FTS_MAX_INDICATOR_CACHE_VALUES)
        {
         error_message =
            StringFormat(
               "Default cache values must be between 1 and %d.",
               FTS_MAX_INDICATOR_CACHE_VALUES);

         return(false);
        }

      if(minimum_calculated_bars < 1 ||
         minimum_calculated_bars >
            FTS_MAX_INDICATOR_CACHE_VALUES)
        {
         error_message =
            StringFormat(
               "Minimum calculated bars must be between 1 and %d.",
               FTS_MAX_INDICATOR_CACHE_VALUES);

         return(false);
        }

      if(minimum_calculated_bars >
         default_cache_values)
        {
         error_message =
            "Minimum calculated bars cannot exceed default cache values.";

         return(false);
        }

      if(readiness_retry_attempts < 1 ||
         readiness_retry_attempts >
            FTS_MAX_INDICATOR_READINESS_RETRY_ATTEMPTS)
        {
         error_message =
            StringFormat(
               "Readiness retry attempts must be between 1 and %d.",
               FTS_MAX_INDICATOR_READINESS_RETRY_ATTEMPTS);

         return(false);
        }

      if(readiness_retry_delay_milliseconds < 0 ||
         readiness_retry_delay_milliseconds >
            FTS_MAX_INDICATOR_RETRY_DELAY_MILLISECONDS)
        {
         error_message =
            StringFormat(
               "Readiness retry delay must be between 0 and %d milliseconds.",
               FTS_MAX_INDICATOR_RETRY_DELAY_MILLISECONDS);

         return(false);
        }

      if(copy_retry_attempts < 1 ||
         copy_retry_attempts >
            FTS_MAX_INDICATOR_COPY_RETRY_ATTEMPTS)
        {
         error_message =
            StringFormat(
               "Copy retry attempts must be between 1 and %d.",
               FTS_MAX_INDICATOR_COPY_RETRY_ATTEMPTS);

         return(false);
        }

      if(copy_retry_delay_milliseconds < 0 ||
         copy_retry_delay_milliseconds >
            FTS_MAX_INDICATOR_RETRY_DELAY_MILLISECONDS)
        {
         error_message =
            StringFormat(
               "Copy retry delay must be between 0 and %d milliseconds.",
               FTS_MAX_INDICATOR_RETRY_DELAY_MILLISECONDS);

         return(false);
        }

      const int readiness_wait =
         ReadinessMaximumWaitMilliseconds();

      const int copy_wait =
         CopyMaximumWaitMilliseconds();

      if(readiness_wait >
         FTS_MAX_INDICATOR_TOTAL_WARMUP_MILLISECONDS)
        {
         error_message =
            StringFormat(
               "Readiness maximum wait of %d milliseconds exceeds the permitted limit of %d.",
               readiness_wait,
               FTS_MAX_INDICATOR_TOTAL_WARMUP_MILLISECONDS);

         return(false);
        }

      if(copy_wait >
         FTS_MAX_INDICATOR_TOTAL_WARMUP_MILLISECONDS)
        {
         error_message =
            StringFormat(
               "Copy maximum wait of %d milliseconds exceeds the permitted limit of %d.",
               copy_wait,
               FTS_MAX_INDICATOR_TOTAL_WARMUP_MILLISECONDS);

         return(false);
        }

      if(!enable_synchronous_warmup)
        {
         if(readiness_retry_attempts != 1 ||
            copy_retry_attempts != 1)
           {
            error_message =
               "When synchronous warm-up is disabled, readiness and copy retry attempts must both equal one.";

            return(false);
           }
        }

      if((int)refresh_policy <
            (int)FTS_INDICATOR_REFRESH_MANUAL ||
         (int)refresh_policy >
            (int)FTS_INDICATOR_REFRESH_ON_DEMAND)
        {
         error_message =
            "Indicator refresh policy is invalid.";

         return(false);
        }

      if(handle_creation_threshold_microseconds >
            3600000000 ||
         buffer_refresh_threshold_microseconds >
            3600000000 ||
         cache_read_threshold_microseconds >
            3600000000)
        {
         error_message =
            "Indicator performance thresholds cannot exceed 3600000000 microseconds.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Unified parameter block for all supported indicators.            |
//+------------------------------------------------------------------+
struct SFTSIndicatorParameters
  {
   int period;
   int fast_period;
   int slow_period;
   int signal_period;

   int period_2;
   int period_3;

   int shift;
   int shift_2;
   int shift_3;

   int slowing;

   double deviation;
   double deviation_2;

   ENUM_MA_METHOD      ma_method;
   ENUM_MA_METHOD      ma_method_2;
   ENUM_MA_METHOD      ma_method_3;
   ENUM_APPLIED_PRICE  applied_price;
   ENUM_APPLIED_VOLUME applied_volume;
   ENUM_STO_PRICE      stochastic_price_field;

   string custom_indicator_name;

   double custom_parameter_1;
   double custom_parameter_2;
   double custom_parameter_3;
   double custom_parameter_4;

   int custom_integer_1;
   int custom_integer_2;
   int custom_integer_3;
   int custom_integer_4;

   //+------------------------------------------------------------------+
   //| Reset every parameter.                                         |
   //+------------------------------------------------------------------+
   void Reset()
     {
      period =
         0;

      fast_period =
         0;

      slow_period =
         0;

      signal_period =
         0;

      period_2 =
         0;

      period_3 =
         0;

      shift =
         0;

      shift_2 =
         0;

      shift_3 =
         0;

      slowing =
         0;

      deviation =
         0.0;

      deviation_2 =
         0.0;

      ma_method =
         MODE_SMA;

      ma_method_2 =
         MODE_SMA;

      ma_method_3 =
         MODE_SMA;

      applied_price =
         PRICE_CLOSE;

      applied_volume =
         VOLUME_TICK;

      stochastic_price_field =
         STO_LOWHIGH;

      custom_indicator_name =
         "";

      custom_parameter_1 =
         0.0;

      custom_parameter_2 =
         0.0;

      custom_parameter_3 =
         0.0;

      custom_parameter_4 =
         0.0;

      custom_integer_1 =
         0;

      custom_integer_2 =
         0;

      custom_integer_3 =
         0;

      custom_integer_4 =
         0;
     }

   //+------------------------------------------------------------------+
   //| Compare complete parameter identity.                            |
   //+------------------------------------------------------------------+
   bool Equals(
      const SFTSIndicatorParameters &other) const
     {
      return(
         period ==
            other.period &&
         fast_period ==
            other.fast_period &&
         slow_period ==
            other.slow_period &&
         signal_period ==
            other.signal_period &&
         period_2 ==
            other.period_2 &&
         period_3 ==
            other.period_3 &&
         shift ==
            other.shift &&
         shift_2 ==
            other.shift_2 &&
         shift_3 ==
            other.shift_3 &&
         slowing ==
            other.slowing &&
         deviation ==
            other.deviation &&
         deviation_2 ==
            other.deviation_2 &&
         ma_method ==
            other.ma_method &&
         ma_method_2 ==
            other.ma_method_2 &&
         ma_method_3 ==
            other.ma_method_3 &&
         applied_price ==
            other.applied_price &&
         applied_volume ==
            other.applied_volume &&
         stochastic_price_field ==
            other.stochastic_price_field &&
         custom_indicator_name ==
            other.custom_indicator_name &&
         custom_parameter_1 ==
            other.custom_parameter_1 &&
         custom_parameter_2 ==
            other.custom_parameter_2 &&
         custom_parameter_3 ==
            other.custom_parameter_3 &&
         custom_parameter_4 ==
            other.custom_parameter_4 &&
         custom_integer_1 ==
            other.custom_integer_1 &&
         custom_integer_2 ==
            other.custom_integer_2 &&
         custom_integer_3 ==
            other.custom_integer_3 &&
         custom_integer_4 ==
            other.custom_integer_4);
     }
  };

//+------------------------------------------------------------------+
//| Complete indicator request.                                      |
//+------------------------------------------------------------------+
struct SFTSIndicatorRequest
  {
   ENUM_FTS_INDICATOR_TYPE type;
   string                  symbol;
   ENUM_TIMEFRAMES         timeframe;
   SFTSIndicatorParameters parameters;

   int cache_values;
   int requested_buffers;

   //+------------------------------------------------------------------+
   //| Reset request.                                                  |
   //+------------------------------------------------------------------+
   void Reset()
     {
      type =
         FTS_INDICATOR_NONE;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      cache_values =
         0;

      requested_buffers =
         0;

      parameters.Reset();
     }

   //+------------------------------------------------------------------+
   //| Validate structural request fields.                             |
   //+------------------------------------------------------------------+
   bool IsStructurallyValid(
      string &error_message) const
     {
      error_message = "";

      if(type ==
         FTS_INDICATOR_NONE)
        {
         error_message =
            "Indicator request type cannot be NONE.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Indicator request symbol cannot be empty.";

         return(false);
        }

      if(cache_values < 1 ||
         cache_values >
            FTS_MAX_INDICATOR_CACHE_VALUES)
        {
         error_message =
            StringFormat(
               "Indicator cache values must be between 1 and %d.",
               FTS_MAX_INDICATOR_CACHE_VALUES);

         return(false);
        }

      if(requested_buffers < 1 ||
         requested_buffers >
            FTS_MAX_INDICATOR_BUFFERS_PER_HANDLE)
        {
         error_message =
            StringFormat(
               "Requested indicator buffers must be between 1 and %d.",
               FTS_MAX_INDICATOR_BUFFERS_PER_HANDLE);

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Unique registry key.                                             |
//+------------------------------------------------------------------+
struct SFTSIndicatorKey
  {
   ENUM_FTS_INDICATOR_TYPE type;
   string                  symbol;
   ENUM_TIMEFRAMES         timeframe;
   SFTSIndicatorParameters parameters;

   //+------------------------------------------------------------------+
   //| Reset key.                                                      |
   //+------------------------------------------------------------------+
   void Reset()
     {
      type =
         FTS_INDICATOR_NONE;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      parameters.Reset();
     }

   //+------------------------------------------------------------------+
   //| Compare complete key identity.                                  |
   //+------------------------------------------------------------------+
   bool Equals(
      const SFTSIndicatorKey &other) const
     {
      return(
         type ==
            other.type &&
         symbol ==
            other.symbol &&
         timeframe ==
            other.timeframe &&
         parameters.Equals(
            other.parameters));
     }

   //+------------------------------------------------------------------+
   //| Return diagnostic text.                                         |
   //+------------------------------------------------------------------+
   string ToText() const
     {
      return(
         StringFormat(
            "type=%d symbol=%s timeframe=%s period=%d fast=%d slow=%d signal=%d p2=%d p3=%d shift=%d shift2=%d shift3=%d deviation=%.8f method=%d price=%d volume=%d custom=%s",
            (int)type,
            symbol,
            EnumToString(
               timeframe),
            parameters.period,
            parameters.fast_period,
            parameters.slow_period,
            parameters.signal_period,
            parameters.period_2,
            parameters.period_3,
            parameters.shift,
            parameters.shift_2,
            parameters.shift_3,
            parameters.deviation,
            (int)parameters.ma_method,
            (int)parameters.applied_price,
            (int)parameters.applied_volume,
            parameters.custom_indicator_name));
     }
  };

//+------------------------------------------------------------------+
//| One cached indicator buffer.                                     |
//+------------------------------------------------------------------+
struct SFTSIndicatorBufferCache
  {
   int                            buffer_index;
   ENUM_FTS_INDICATOR_BUFFER_ROLE role;

   double                         values[];

   int                            value_count;
   int                            requested_count;
   int                            calculated_bars;

   ulong                          refresh_cycle;
   datetime                       refresh_time;
   datetime                       source_bar_time;

   double                         empty_value;

   bool                           initialized;
   bool                           fresh;
   bool                           valid;

   //+------------------------------------------------------------------+
   //| Reset cache.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      buffer_index =
         -1;

      role =
         FTS_BUFFER_ROLE_NONE;

      value_count =
         0;

      requested_count =
         0;

      calculated_bars =
         0;

      refresh_cycle =
         0;

      refresh_time =
         0;

      source_bar_time =
         0;

      empty_value =
         FTS_INDICATOR_DEFAULT_EMPTY_VALUE;

      initialized =
         false;

      fresh =
         false;

      valid =
         false;

      ArrayFree(values);
     }

   //+------------------------------------------------------------------+
   //| Return whether one cached shift is available.                   |
   //+------------------------------------------------------------------+
   bool HasValue(
      const int shift) const
     {
      return(
         valid &&
         shift >= 0 &&
         shift < value_count &&
         shift < ArraySize(values));
     }
  };

//+------------------------------------------------------------------+
//| Handle-registry record.                                          |
//+------------------------------------------------------------------+
struct SFTSIndicatorHandleRecord
  {
   SFTSIndicatorKey                key;

   int                             handle;
   ENUM_FTS_INDICATOR_HANDLE_STATE state;
   ENUM_FTS_INDICATOR_HEALTH       health;

   SFTSIndicatorBufferCache        buffers[
      FTS_MAX_INDICATOR_BUFFERS_PER_HANDLE];

   int                             buffer_count;
   int                             cache_values;

   ulong                           registration_order;
   ulong                           creation_count;
   ulong                           recreation_count;
   ulong                           release_count;
   ulong                           refresh_count;
   ulong                           refresh_failure_count;
   ulong                           cache_read_count;
   ulong                           cache_read_failure_count;

   datetime                        creation_time;
   datetime                        last_refresh_time;
   datetime                        last_success_time;
   datetime                        last_failure_time;

   string                          last_error;

   bool                            enabled;
   bool                            registered;

   //+------------------------------------------------------------------+
   //| Reset complete record.                                          |
   //+------------------------------------------------------------------+
   void Reset()
     {
      key.Reset();

      handle =
         INVALID_HANDLE;

      state =
         FTS_INDICATOR_HANDLE_UNREGISTERED;

      health =
         FTS_INDICATOR_HEALTH_UNKNOWN;

      buffer_count =
         0;

      cache_values =
         0;

      registration_order =
         0;

      creation_count =
         0;

      recreation_count =
         0;

      release_count =
         0;

      refresh_count =
         0;

      refresh_failure_count =
         0;

      cache_read_count =
         0;

      cache_read_failure_count =
         0;

      creation_time =
         0;

      last_refresh_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      last_error =
         "";

      enabled =
         false;

      registered =
         false;

      for(int i = 0;
          i <
             FTS_MAX_INDICATOR_BUFFERS_PER_HANDLE;
          i++)
        {
         buffers[i].Reset();
        }
     }

   //+------------------------------------------------------------------+
   //| Return whether record is immediately cache-ready.               |
   //+------------------------------------------------------------------+
   bool HasUsableHandle() const
     {
      return(
         registered &&
         enabled &&
         handle !=
            INVALID_HANDLE &&
         state ==
            FTS_INDICATOR_HANDLE_READY);
     }
  };

//+------------------------------------------------------------------+
//| Public indicator-value result.                                   |
//+------------------------------------------------------------------+
struct SFTSIndicatorValue
  {
   SFTSIndicatorKey               key;
   ENUM_FTS_INDICATOR_BUFFER_ROLE role;

   int                            buffer_index;
   int                            shift;

   double                         value;
   datetime                       source_bar_time;
   datetime                       cache_refresh_time;
   ulong                          refresh_cycle;

   bool                           fresh;
   bool                           valid;

   //+------------------------------------------------------------------+
   //| Reset public value.                                             |
   //+------------------------------------------------------------------+
   void Reset()
     {
      key.Reset();

      role =
         FTS_BUFFER_ROLE_NONE;

      buffer_index =
         -1;

      shift =
         -1;

      value =
         0.0;

      source_bar_time =
         0;

      cache_refresh_time =
         0;

      refresh_cycle =
         0;

      fresh =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Public Engine snapshot.                                          |
//+------------------------------------------------------------------+
struct SFTSIndicatorEngineSnapshot
  {
   int      registered_handles;
   int      ready_handles;
   int      stale_handles;
   int      failed_handles;
   int      total_buffers;
   int      valid_buffers;

   ulong    refresh_cycle;

   datetime initialization_time;
   datetime last_refresh_time;

   bool     initialized;
   bool     running;
   bool     valid;

   //+------------------------------------------------------------------+
   //| Reset snapshot.                                                 |
   //+------------------------------------------------------------------+
   void Reset()
     {
      registered_handles =
         0;

      ready_handles =
         0;

      stale_handles =
         0;

      failed_handles =
         0;

      total_buffers =
         0;

      valid_buffers =
         0;

      refresh_cycle =
         0;

      initialization_time =
         0;

      last_refresh_time =
         0;

      initialized =
         false;

      running =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Aggregate Indicator Engine statistics.                           |
//+------------------------------------------------------------------+
struct SFTSIndicatorEngineStatistics
  {
   ulong registration_attempts;
   ulong successful_registrations;
   ulong failed_registrations;
   ulong duplicate_requests;

   ulong handle_creation_attempts;
   ulong successful_handle_creations;
   ulong failed_handle_creations;
   ulong handle_recreations;
   ulong handle_releases;

   ulong refresh_attempts;
   ulong successful_refreshes;
   ulong failed_refreshes;

   ulong buffer_copy_attempts;
   ulong successful_buffer_copies;
   ulong failed_buffer_copies;

   ulong cache_reads;
   ulong successful_cache_reads;
   ulong failed_cache_reads;

   ulong invalid_values;
   ulong empty_values;
   ulong insufficient_calculation_events;

   //--- Readiness and transient retry diagnostics.
   ulong readiness_poll_attempts;
   ulong readiness_retry_events;
   ulong readiness_success_after_retry;
   ulong readiness_timeouts;
   ulong transient_bars_calculated_errors;

   ulong copy_retry_events;
   ulong copy_success_after_retry;
   ulong copy_retry_exhaustions;

   ulong published_refresh_events;
   ulong published_health_warnings;
   ulong publication_failures;

   datetime initialization_time;
   datetime last_registration_time;
   datetime last_handle_creation_time;
   datetime last_refresh_time;
   datetime last_success_time;
   datetime last_failure_time;

   string last_error;

   //+------------------------------------------------------------------+
   //| Reset statistics.                                               |
   //+------------------------------------------------------------------+
   void Reset()
     {
      registration_attempts =
         0;

      successful_registrations =
         0;

      failed_registrations =
         0;

      duplicate_requests =
         0;

      handle_creation_attempts =
         0;

      successful_handle_creations =
         0;

      failed_handle_creations =
         0;

      handle_recreations =
         0;

      handle_releases =
         0;

      refresh_attempts =
         0;

      successful_refreshes =
         0;

      failed_refreshes =
         0;

      buffer_copy_attempts =
         0;

      successful_buffer_copies =
         0;

      failed_buffer_copies =
         0;

      cache_reads =
         0;

      successful_cache_reads =
         0;

      failed_cache_reads =
         0;

      invalid_values =
         0;

      empty_values =
         0;

      insufficient_calculation_events =
         0;

      readiness_poll_attempts =
         0;

      readiness_retry_events =
         0;

      readiness_success_after_retry =
         0;

      readiness_timeouts =
         0;

      transient_bars_calculated_errors =
         0;

      copy_retry_events =
         0;

      copy_success_after_retry =
         0;

      copy_retry_exhaustions =
         0;

      published_refresh_events =
         0;

      published_health_warnings =
         0;

      publication_failures =
         0;

      initialization_time =
         0;

      last_registration_time =
         0;

      last_handle_creation_time =
         0;

      last_refresh_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Registration success percentage.                               |
   //+------------------------------------------------------------------+
   double RegistrationSuccessRatePercent() const
     {
      if(registration_attempts == 0)
         return(0.0);

      return(
         (double)successful_registrations /
         (double)registration_attempts *
         100.0);
     }

   //+------------------------------------------------------------------+
   //| Handle creation success percentage.                            |
   //+------------------------------------------------------------------+
   double HandleCreationSuccessRatePercent() const
     {
      if(handle_creation_attempts == 0)
         return(0.0);

      return(
         (double)successful_handle_creations /
         (double)handle_creation_attempts *
         100.0);
     }

   //+------------------------------------------------------------------+
   //| Refresh success percentage.                                    |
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
   //| Cache-read success percentage.                                 |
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
  };

//+------------------------------------------------------------------+
//| Convert indicator type to readable text.                         |
//+------------------------------------------------------------------+
string FTSIndicatorTypeToString(
   const ENUM_FTS_INDICATOR_TYPE type)
  {
   switch(type)
     {
      case FTS_INDICATOR_MA:
         return("MA");

      case FTS_INDICATOR_ATR:
         return("ATR");

      case FTS_INDICATOR_RSI:
         return("RSI");

      case FTS_INDICATOR_ADX:
         return("ADX");

      case FTS_INDICATOR_MACD:
         return("MACD");

      case FTS_INDICATOR_STOCHASTIC:
         return("STOCHASTIC");

      case FTS_INDICATOR_CCI:
         return("CCI");

      case FTS_INDICATOR_MOMENTUM:
         return("MOMENTUM");

      case FTS_INDICATOR_WPR:
         return("WPR");

      case FTS_INDICATOR_MFI:
         return("MFI");

      case FTS_INDICATOR_OBV:
         return("OBV");

      case FTS_INDICATOR_STDDEV:
         return("STDDEV");

      case FTS_INDICATOR_BANDS:
         return("BANDS");

      case FTS_INDICATOR_ENVELOPES:
         return("ENVELOPES");

      case FTS_INDICATOR_ICHIMOKU:
         return("ICHIMOKU");

      case FTS_INDICATOR_FRACTALS:
         return("FRACTALS");

      case FTS_INDICATOR_ALLIGATOR:
         return("ALLIGATOR");

      case FTS_INDICATOR_AO:
         return("AO");

      case FTS_INDICATOR_AC:
         return("AC");

      case FTS_INDICATOR_CUSTOM:
         return("CUSTOM");

      case FTS_INDICATOR_NONE:
         return("NONE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert handle state to readable text.                           |
//+------------------------------------------------------------------+
string FTSIndicatorHandleStateToString(
   const ENUM_FTS_INDICATOR_HANDLE_STATE state)
  {
   switch(state)
     {
      case FTS_INDICATOR_HANDLE_UNREGISTERED:
         return("UNREGISTERED");

      case FTS_INDICATOR_HANDLE_REGISTERED:
         return("REGISTERED");

      case FTS_INDICATOR_HANDLE_CREATING:
         return("CREATING");

      case FTS_INDICATOR_HANDLE_READY:
         return("READY");

      case FTS_INDICATOR_HANDLE_REFRESHING:
         return("REFRESHING");

      case FTS_INDICATOR_HANDLE_STALE:
         return("STALE");

      case FTS_INDICATOR_HANDLE_FAILED:
         return("FAILED");

      case FTS_INDICATOR_HANDLE_RELEASED:
         return("RELEASED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Build a complete key from a validated request.                   |
//+------------------------------------------------------------------+
SFTSIndicatorKey FTSBuildIndicatorKey(
   const SFTSIndicatorRequest &request)
  {
   SFTSIndicatorKey key;
   key.Reset();

   key.type =
      request.type;

   key.symbol =
      request.symbol;

   key.timeframe =
      request.timeframe;

   key.parameters =
      request.parameters;

   return(key);
  }

//+------------------------------------------------------------------+
//| Return expected native buffer count.                             |
//+------------------------------------------------------------------+
int FTSExpectedIndicatorBufferCount(
   const ENUM_FTS_INDICATOR_TYPE type)
  {
   switch(type)
     {
      case FTS_INDICATOR_MA:
      case FTS_INDICATOR_ATR:
      case FTS_INDICATOR_RSI:
      case FTS_INDICATOR_CCI:
      case FTS_INDICATOR_MOMENTUM:
      case FTS_INDICATOR_WPR:
      case FTS_INDICATOR_MFI:
      case FTS_INDICATOR_OBV:
      case FTS_INDICATOR_STDDEV:
      case FTS_INDICATOR_AO:
      case FTS_INDICATOR_AC:
         return(1);

      case FTS_INDICATOR_MACD:
      case FTS_INDICATOR_STOCHASTIC:
      case FTS_INDICATOR_ENVELOPES:
      case FTS_INDICATOR_FRACTALS:
         return(2);

      case FTS_INDICATOR_ADX:
      case FTS_INDICATOR_BANDS:
      case FTS_INDICATOR_ALLIGATOR:
         return(3);

      case FTS_INDICATOR_ICHIMOKU:
         return(5);

      case FTS_INDICATOR_CUSTOM:
      case FTS_INDICATOR_NONE:
         return(0);
     }

   return(0);
  }

//+------------------------------------------------------------------+
//| Return logical role for one native indicator buffer.             |
//+------------------------------------------------------------------+
ENUM_FTS_INDICATOR_BUFFER_ROLE
FTSIndicatorBufferRole(
   const ENUM_FTS_INDICATOR_TYPE type,
   const int                     buffer_index)
  {
   if(buffer_index < 0)
      return(FTS_BUFFER_ROLE_NONE);

   switch(type)
     {
      case FTS_INDICATOR_MA:
      case FTS_INDICATOR_ATR:
      case FTS_INDICATOR_RSI:
      case FTS_INDICATOR_CCI:
      case FTS_INDICATOR_MOMENTUM:
      case FTS_INDICATOR_WPR:
      case FTS_INDICATOR_MFI:
      case FTS_INDICATOR_OBV:
      case FTS_INDICATOR_STDDEV:
      case FTS_INDICATOR_AO:
      case FTS_INDICATOR_AC:
        {
         if(buffer_index == 0)
            return(FTS_BUFFER_ROLE_MAIN);

         return(FTS_BUFFER_ROLE_NONE);
        }

      case FTS_INDICATOR_ADX:
        {
         if(buffer_index == 0)
            return(FTS_BUFFER_ROLE_MAIN);

         if(buffer_index == 1)
            return(FTS_BUFFER_ROLE_PLUS_DI);

         if(buffer_index == 2)
            return(FTS_BUFFER_ROLE_MINUS_DI);

         return(FTS_BUFFER_ROLE_NONE);
        }

      case FTS_INDICATOR_MACD:
      case FTS_INDICATOR_STOCHASTIC:
        {
         if(buffer_index == 0)
            return(FTS_BUFFER_ROLE_MAIN);

         if(buffer_index == 1)
            return(FTS_BUFFER_ROLE_SIGNAL);

         return(FTS_BUFFER_ROLE_NONE);
        }

      case FTS_INDICATOR_BANDS:
        {
         if(buffer_index == 0)
            return(FTS_BUFFER_ROLE_MIDDLE);

         if(buffer_index == 1)
            return(FTS_BUFFER_ROLE_UPPER);

         if(buffer_index == 2)
            return(FTS_BUFFER_ROLE_LOWER);

         return(FTS_BUFFER_ROLE_NONE);
        }

      case FTS_INDICATOR_ENVELOPES:
        {
         if(buffer_index == 0)
            return(FTS_BUFFER_ROLE_UPPER);

         if(buffer_index == 1)
            return(FTS_BUFFER_ROLE_LOWER);

         return(FTS_BUFFER_ROLE_NONE);
        }

      case FTS_INDICATOR_ICHIMOKU:
        {
         if(buffer_index == 0)
            return(FTS_BUFFER_ROLE_TENKAN);

         if(buffer_index == 1)
            return(FTS_BUFFER_ROLE_KIJUN);

         if(buffer_index == 2)
            return(FTS_BUFFER_ROLE_SENKOU_A);

         if(buffer_index == 3)
            return(FTS_BUFFER_ROLE_SENKOU_B);

         if(buffer_index == 4)
            return(FTS_BUFFER_ROLE_CHIKOU);

         return(FTS_BUFFER_ROLE_NONE);
        }

      case FTS_INDICATOR_FRACTALS:
        {
         if(buffer_index == 0)
            return(FTS_BUFFER_ROLE_UPPER_FRACTAL);

         if(buffer_index == 1)
            return(FTS_BUFFER_ROLE_LOWER_FRACTAL);

         return(FTS_BUFFER_ROLE_NONE);
        }

      case FTS_INDICATOR_ALLIGATOR:
        {
         if(buffer_index == 0)
            return(FTS_BUFFER_ROLE_GATOR_JAW);

         if(buffer_index == 1)
            return(FTS_BUFFER_ROLE_GATOR_TEETH);

         if(buffer_index == 2)
            return(FTS_BUFFER_ROLE_GATOR_LIPS);

         return(FTS_BUFFER_ROLE_NONE);
        }

      case FTS_INDICATOR_CUSTOM:
      case FTS_INDICATOR_NONE:
         return(FTS_BUFFER_ROLE_NONE);
     }

   return(FTS_BUFFER_ROLE_NONE);
  }

//+------------------------------------------------------------------+
//| Validate positive period.                                       |
//+------------------------------------------------------------------+
bool FTSValidatePositivePeriod(
   const int     period,
   const string  parameter_name,
   string       &error_message)
  {
   error_message = "";

   if(period <= 0)
     {
      error_message =
         StringFormat(
            "%s must be greater than zero.",
            parameter_name);

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate indicator-specific request parameters.                  |
//+------------------------------------------------------------------+
bool FTSValidateIndicatorRequest(
   const SFTSIndicatorRequest &request,
   string                     &error_message)
  {
   error_message = "";

   if(!request.IsStructurallyValid(
         error_message))
      return(false);

   const int expected_buffers =
      FTSExpectedIndicatorBufferCount(
         request.type);

   if(expected_buffers <= 0)
     {
      if(request.type ==
         FTS_INDICATOR_CUSTOM)
        {
         error_message =
            "Custom indicators are not supported by the Phase 10 built-in handle factory.";

         return(false);
        }

      error_message =
         "Indicator type has no supported buffer contract.";

      return(false);
     }

   if(request.requested_buffers !=
      expected_buffers)
     {
      error_message =
         StringFormat(
            "%s requires exactly %d buffers, but %d were requested.",
            FTSIndicatorTypeToString(
               request.type),
            expected_buffers,
            request.requested_buffers);

      return(false);
     }

   switch(request.type)
     {
      case FTS_INDICATOR_MA:
      case FTS_INDICATOR_ATR:
      case FTS_INDICATOR_RSI:
      case FTS_INDICATOR_CCI:
      case FTS_INDICATOR_MOMENTUM:
      case FTS_INDICATOR_WPR:
      case FTS_INDICATOR_MFI:
      case FTS_INDICATOR_STDDEV:
        {
         if(!FTSValidatePositivePeriod(
               request.parameters.period,
               "Indicator period",
               error_message))
            return(false);

         break;
        }

      case FTS_INDICATOR_ADX:
        {
         if(!FTSValidatePositivePeriod(
               request.parameters.period,
               "ADX period",
               error_message))
            return(false);

         break;
        }

      case FTS_INDICATOR_MACD:
        {
         if(!FTSValidatePositivePeriod(
               request.parameters.fast_period,
               "MACD fast period",
               error_message))
            return(false);

         if(!FTSValidatePositivePeriod(
               request.parameters.slow_period,
               "MACD slow period",
               error_message))
            return(false);

         if(!FTSValidatePositivePeriod(
               request.parameters.signal_period,
               "MACD signal period",
               error_message))
            return(false);

         if(request.parameters.fast_period >=
            request.parameters.slow_period)
           {
            error_message =
               "MACD fast period must be below the slow period.";

            return(false);
           }

         break;
        }

      case FTS_INDICATOR_STOCHASTIC:
        {
         if(!FTSValidatePositivePeriod(
               request.parameters.fast_period,
               "Stochastic K period",
               error_message))
            return(false);

         if(!FTSValidatePositivePeriod(
               request.parameters.slow_period,
               "Stochastic D period",
               error_message))
            return(false);

         if(!FTSValidatePositivePeriod(
               request.parameters.slowing,
               "Stochastic slowing",
               error_message))
            return(false);

         break;
        }

      case FTS_INDICATOR_BANDS:
      case FTS_INDICATOR_ENVELOPES:
        {
         if(!FTSValidatePositivePeriod(
               request.parameters.period,
               "Band period",
               error_message))
            return(false);

         if(!MathIsValidNumber(
               request.parameters.deviation) ||
            request.parameters.deviation <= 0.0)
           {
            error_message =
               "Indicator deviation must be a positive valid number.";

            return(false);
           }

         break;
        }

      case FTS_INDICATOR_ICHIMOKU:
        {
         if(!FTSValidatePositivePeriod(
               request.parameters.period,
               "Ichimoku Tenkan period",
               error_message))
            return(false);

         if(!FTSValidatePositivePeriod(
               request.parameters.period_2,
               "Ichimoku Kijun period",
               error_message))
            return(false);

         if(!FTSValidatePositivePeriod(
               request.parameters.period_3,
               "Ichimoku Senkou Span B period",
               error_message))
            return(false);

         break;
        }

      case FTS_INDICATOR_ALLIGATOR:
        {
         if(!FTSValidatePositivePeriod(
               request.parameters.period,
               "Alligator jaw period",
               error_message))
            return(false);

         if(!FTSValidatePositivePeriod(
               request.parameters.period_2,
               "Alligator teeth period",
               error_message))
            return(false);

         if(!FTSValidatePositivePeriod(
               request.parameters.period_3,
               "Alligator lips period",
               error_message))
            return(false);

         if(request.parameters.shift < 0 ||
            request.parameters.shift_2 < 0 ||
            request.parameters.shift_3 < 0)
           {
            error_message =
               "Alligator line shifts cannot be negative.";

            return(false);
           }

         break;
        }

      case FTS_INDICATOR_OBV:
      case FTS_INDICATOR_FRACTALS:
      case FTS_INDICATOR_AO:
      case FTS_INDICATOR_AC:
         break;

      case FTS_INDICATOR_CUSTOM:
      case FTS_INDICATOR_NONE:
        {
         error_message =
            "Unsupported indicator type.";

         return(false);
        }
     }

   return(true);
  }
  
  //+------------------------------------------------------------------+
//| Result returned by one indicator refresh operation.              |
//+------------------------------------------------------------------+
struct SFTSIndicatorRefreshResult
  {
   int      record_index;
   int      refreshed_buffers;
   int      copied_values;
   int      valid_values;
   int      empty_values;
   int      calculated_bars;

   int      readiness_attempts;
   int      copy_retry_events;

   ulong    refresh_cycle;
   datetime refresh_time;
   datetime source_bar_time;

   bool     skipped_same_cycle;
   bool     readiness_retried;
   bool     copy_retried;
   bool     succeeded;

   string   error_message;

   //+------------------------------------------------------------------+
   //| Reset refresh result.                                           |
   //+------------------------------------------------------------------+
   void Reset()
     {
      record_index        = -1;
      refreshed_buffers   = 0;
      copied_values       = 0;
      valid_values        = 0;
      empty_values        = 0;
      calculated_bars     = 0;
      readiness_attempts  = 0;
      copy_retry_events   = 0;
      refresh_cycle       = 0;
      refresh_time        = 0;
      source_bar_time     = 0;
      skipped_same_cycle  = false;
      readiness_retried   = false;
      copy_retried        = false;
      succeeded           = false;
      error_message       = "";
     }
  };

//+------------------------------------------------------------------+
//| Stateless native built-in indicator-handle factory.              |
//+------------------------------------------------------------------+
class CFTSIndicatorHandleFactory
  {
public:
   //+------------------------------------------------------------------+
   //| Create one native MQL5 indicator handle.                        |
   //+------------------------------------------------------------------+
   int Create(
      const SFTSIndicatorRequest &request,
      string                     &error_message)
     {
      error_message = "";

      if(!FTSValidateIndicatorRequest(
            request,
            error_message))
         return(INVALID_HANDLE);

      ResetLastError();

      int handle = INVALID_HANDLE;

      switch(request.type)
        {
         case FTS_INDICATOR_MA:
           {
            handle =
               iMA(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period,
                  request.parameters.shift,
                  request.parameters.ma_method,
                  request.parameters.applied_price);

            break;
           }

         case FTS_INDICATOR_ATR:
           {
            handle =
               iATR(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period);

            break;
           }

         case FTS_INDICATOR_RSI:
           {
            handle =
               iRSI(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period,
                  request.parameters.applied_price);

            break;
           }

         case FTS_INDICATOR_ADX:
           {
            handle =
               iADX(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period);

            break;
           }

         case FTS_INDICATOR_MACD:
           {
            handle =
               iMACD(
                  request.symbol,
                  request.timeframe,
                  request.parameters.fast_period,
                  request.parameters.slow_period,
                  request.parameters.signal_period,
                  request.parameters.applied_price);

            break;
           }

         case FTS_INDICATOR_STOCHASTIC:
           {
            handle =
               iStochastic(
                  request.symbol,
                  request.timeframe,
                  request.parameters.fast_period,
                  request.parameters.slow_period,
                  request.parameters.slowing,
                  request.parameters.ma_method,
                  request.parameters.stochastic_price_field);

            break;
           }

         case FTS_INDICATOR_CCI:
           {
            handle =
               iCCI(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period,
                  request.parameters.applied_price);

            break;
           }

         case FTS_INDICATOR_MOMENTUM:
           {
            handle =
               iMomentum(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period,
                  request.parameters.applied_price);

            break;
           }

         case FTS_INDICATOR_WPR:
           {
            handle =
               iWPR(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period);

            break;
           }

         case FTS_INDICATOR_MFI:
           {
            handle =
               iMFI(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period,
                  request.parameters.applied_volume);

            break;
           }

         case FTS_INDICATOR_OBV:
           {
            handle =
               iOBV(
                  request.symbol,
                  request.timeframe,
                  request.parameters.applied_volume);

            break;
           }

         case FTS_INDICATOR_STDDEV:
           {
            handle =
               iStdDev(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period,
                  request.parameters.shift,
                  request.parameters.ma_method,
                  request.parameters.applied_price);

            break;
           }

         case FTS_INDICATOR_BANDS:
           {
            handle =
               iBands(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period,
                  request.parameters.shift,
                  request.parameters.deviation,
                  request.parameters.applied_price);

            break;
           }

         case FTS_INDICATOR_ENVELOPES:
           {
            handle =
               iEnvelopes(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period,
                  request.parameters.shift,
                  request.parameters.ma_method,
                  request.parameters.applied_price,
                  request.parameters.deviation);

            break;
           }

         case FTS_INDICATOR_ICHIMOKU:
           {
            handle =
               iIchimoku(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period,
                  request.parameters.period_2,
                  request.parameters.period_3);

            break;
           }

         case FTS_INDICATOR_FRACTALS:
           {
            handle =
               iFractals(
                  request.symbol,
                  request.timeframe);

            break;
           }

         case FTS_INDICATOR_ALLIGATOR:
           {
            handle =
               iAlligator(
                  request.symbol,
                  request.timeframe,
                  request.parameters.period,
                  request.parameters.shift,
                  request.parameters.period_2,
                  request.parameters.shift_2,
                  request.parameters.period_3,
                  request.parameters.shift_3,
                  request.parameters.ma_method,
                  request.parameters.applied_price);

            break;
           }

         case FTS_INDICATOR_AO:
           {
            handle =
               iAO(
                  request.symbol,
                  request.timeframe);

            break;
           }

         case FTS_INDICATOR_AC:
           {
            handle =
               iAC(
                  request.symbol,
                  request.timeframe);

            break;
           }

         case FTS_INDICATOR_CUSTOM:
         case FTS_INDICATOR_NONE:
           {
            error_message =
               "Unsupported indicator type in built-in handle factory.";

            return(INVALID_HANDLE);
           }
        }

      if(handle == INVALID_HANDLE)
        {
         const int terminal_error =
            GetLastError();

         error_message =
            StringFormat(
               "Failed to create %s handle for %s/%s. Error=%d.",
               FTSIndicatorTypeToString(
                  request.type),
               request.symbol,
               EnumToString(
                  request.timeframe),
               terminal_error);

         return(INVALID_HANDLE);
        }

      return(handle);
     }

   //+------------------------------------------------------------------+
   //| Release one native indicator handle.                            |
   //+------------------------------------------------------------------+
   bool Release(
      int    &handle,
      string &error_message)
     {
      error_message = "";

      if(handle == INVALID_HANDLE)
         return(true);

      ResetLastError();

      const bool released =
         IndicatorRelease(handle);

      if(!released)
        {
         error_message =
            StringFormat(
               "IndicatorRelease failed for handle %d. Error=%d.",
               handle,
               GetLastError());

         return(false);
        }

      handle = INVALID_HANDLE;

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Fixed-capacity native handle and buffer-cache registry.           |
//+------------------------------------------------------------------+
class CFTSIndicatorHandleRegistry
  {
private:
   SFTSIndicatorHandleRecord m_records[
      FTS_MAX_INDICATOR_HANDLES];

   CFTSIndicatorHandleFactory m_factory;

   int   m_capacity;
   int   m_count;
   ulong m_registration_sequence;
   bool  m_initialized;

   //+------------------------------------------------------------------+
   //| Validate registry record index.                                 |
   //+------------------------------------------------------------------+
   bool IsValidIndex(
      const int index)
     {
      return(
         index >= 0 &&
         index < m_count);
     }

   //+------------------------------------------------------------------+
   //| Configure native buffer metadata for one record.                |
   //+------------------------------------------------------------------+
   bool ConfigureRecordBuffers(
      const int index,
      string   &error_message)
     {
      error_message = "";

      if(!IsValidIndex(index))
        {
         error_message =
            "Invalid registry index while configuring indicator buffers.";

         return(false);
        }

      const int expected_count =
         FTSExpectedIndicatorBufferCount(
            m_records[index].key.type);

      if(expected_count <= 0 ||
         expected_count >
            FTS_MAX_INDICATOR_BUFFERS_PER_HANDLE)
        {
         error_message =
            "Indicator buffer contract is invalid.";

         return(false);
        }

      m_records[index].buffer_count =
         expected_count;

      for(int slot = 0;
          slot <
             FTS_MAX_INDICATOR_BUFFERS_PER_HANDLE;
          slot++)
        {
         m_records[index].buffers[slot].Reset();

         if(slot >= expected_count)
            continue;

         m_records[index]
            .buffers[slot]
            .buffer_index =
               slot;

         m_records[index]
            .buffers[slot]
            .role =
               FTSIndicatorBufferRole(
                  m_records[index].key.type,
                  slot);

         m_records[index]
            .buffers[slot]
            .requested_count =
               m_records[index].cache_values;

         m_records[index]
            .buffers[slot]
            .empty_value =
               FTS_INDICATOR_DEFAULT_EMPTY_VALUE;

         m_records[index]
            .buffers[slot]
            .initialized =
               true;
        }

      return(true);
     }

public:
                     CFTSIndicatorHandleRegistry()
     {
      m_capacity =
         0;

      m_count =
         0;

      m_registration_sequence =
         0;

      m_initialized =
         false;

      for(int i = 0;
          i <
             FTS_MAX_INDICATOR_HANDLES;
          i++)
        {
         m_records[i].Reset();
        }
     }

   //+------------------------------------------------------------------+
   //| Initialize registry.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      const int capacity,
      string   &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Indicator handle registry is already initialized.";

         return(false);
        }

      if(capacity < 1 ||
         capacity >
            FTS_MAX_INDICATOR_HANDLES)
        {
         error_message =
            StringFormat(
               "Registry capacity must be between 1 and %d.",
               FTS_MAX_INDICATOR_HANDLES);

         return(false);
        }

      for(int i = 0;
          i <
             FTS_MAX_INDICATOR_HANDLES;
          i++)
        {
         m_records[i].Reset();
        }

      m_capacity =
         capacity;

      m_count =
         0;

      m_registration_sequence =
         0;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find record by complete key.                                    |
   //+------------------------------------------------------------------+
   int Find(
      const SFTSIndicatorKey &key)
     {
      if(!m_initialized)
         return(-1);

      for(int i = 0;
          i < m_count;
          i++)
        {
         if(!m_records[i].registered)
            continue;

         if(m_records[i].key.Equals(
               key))
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Register request or return matching record.                     |
   //+------------------------------------------------------------------+
   bool Register(
      const SFTSIndicatorRequest &request,
      int                        &record_index,
      bool                       &duplicate,
      string                     &error_message)
     {
      record_index =
         -1;

      duplicate =
         false;

      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Indicator handle registry is not initialized.";

         return(false);
        }

      if(!FTSValidateIndicatorRequest(
            request,
            error_message))
         return(false);

      const SFTSIndicatorKey key =
         FTSBuildIndicatorKey(
            request);

      const int existing_index =
         Find(key);

      if(existing_index >= 0)
        {
         record_index =
            existing_index;

         duplicate =
            true;

         return(true);
        }

      if(m_count >=
         m_capacity)
        {
         error_message =
            StringFormat(
               "Indicator handle registry capacity of %d has been reached.",
               m_capacity);

         return(false);
        }

      const int index =
         m_count;

      m_records[index].Reset();

      m_records[index].key =
         key;

      m_records[index].cache_values =
         request.cache_values;

      m_records[index].registered =
         true;

      m_records[index].enabled =
         true;

      m_records[index].state =
         FTS_INDICATOR_HANDLE_REGISTERED;

      m_records[index].health =
         FTS_INDICATOR_HEALTH_UNKNOWN;

      m_registration_sequence++;

      m_records[index].registration_order =
         m_registration_sequence;

      m_count++;

      if(!ConfigureRecordBuffers(
            index,
            error_message))
        {
         m_count--;

         m_records[index].Reset();

         return(false);
        }

      record_index =
         index;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Create native handle for one registered record.                 |
   //+------------------------------------------------------------------+
   bool CreateHandle(
      const int index,
      string   &error_message)
     {
      error_message = "";

      if(!IsValidIndex(index))
        {
         error_message =
            "Invalid registry index for indicator handle creation.";

         return(false);
        }

      if(!m_records[index].registered)
        {
         error_message =
            "Indicator record is not registered.";

         return(false);
        }

      if(m_records[index].handle !=
         INVALID_HANDLE)
        {
         error_message =
            "Indicator record already owns a native handle.";

         return(false);
        }

      m_records[index].state =
         FTS_INDICATOR_HANDLE_CREATING;

      SFTSIndicatorRequest request;
      request.Reset();

      request.type =
         m_records[index].key.type;

      request.symbol =
         m_records[index].key.symbol;

      request.timeframe =
         m_records[index].key.timeframe;

      request.parameters =
         m_records[index].key.parameters;

      request.cache_values =
         m_records[index].cache_values;

      request.requested_buffers =
         m_records[index].buffer_count;

      const int handle =
         m_factory.Create(
            request,
            error_message);

      m_records[index].creation_count++;

      if(handle == INVALID_HANDLE)
        {
         m_records[index].state =
            FTS_INDICATOR_HANDLE_FAILED;

         m_records[index].health =
            FTS_INDICATOR_HEALTH_UNHEALTHY;

         m_records[index].last_error =
            error_message;

         m_records[index].last_failure_time =
            TimeCurrent();

         return(false);
        }

      m_records[index].handle =
         handle;

      m_records[index].state =
         FTS_INDICATOR_HANDLE_READY;

      m_records[index].health =
         FTS_INDICATOR_HEALTH_UNKNOWN;

      m_records[index].creation_time =
         TimeCurrent();

      m_records[index].last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Release native handle for one record.                           |
   //+------------------------------------------------------------------+
   bool ReleaseHandle(
      const int index,
      string   &error_message)
     {
      error_message = "";

      if(!IsValidIndex(index))
        {
         error_message =
            "Invalid registry index for indicator handle release.";

         return(false);
        }

      if(m_records[index].handle ==
         INVALID_HANDLE)
        {
         m_records[index].state =
            FTS_INDICATOR_HANDLE_RELEASED;

         m_records[index].health =
            FTS_INDICATOR_HEALTH_UNKNOWN;

         return(true);
        }

      int handle =
         m_records[index].handle;

      if(!m_factory.Release(
            handle,
            error_message))
        {
         m_records[index].last_error =
            error_message;

         m_records[index].last_failure_time =
            TimeCurrent();

         return(false);
        }

      m_records[index].handle =
         INVALID_HANDLE;

      m_records[index].release_count++;

      m_records[index].state =
         FTS_INDICATOR_HANDLE_RELEASED;

      m_records[index].health =
         FTS_INDICATOR_HEALTH_UNKNOWN;

      m_records[index].last_error =
         "";

      for(int buffer = 0;
          buffer <
             m_records[index].buffer_count;
          buffer++)
        {
         m_records[index]
            .buffers[buffer]
            .fresh =
               false;

         m_records[index]
            .buffers[buffer]
            .valid =
               false;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Recreate one native handle.                                     |
   //+------------------------------------------------------------------+
   bool RecreateHandle(
      const int index,
      string   &error_message)
     {
      error_message = "";

      if(!IsValidIndex(index))
        {
         error_message =
            "Invalid registry index for indicator handle recreation.";

         return(false);
        }

      if(m_records[index].handle !=
         INVALID_HANDLE)
        {
         string release_error = "";

         if(!ReleaseHandle(
               index,
               release_error))
           {
            error_message =
               StringFormat(
                  "Unable to release existing indicator handle: %s",
                  release_error);

            return(false);
           }
        }

      m_records[index].recreation_count++;

      return(
         CreateHandle(
            index,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Release every native indicator handle.                          |
   //+------------------------------------------------------------------+
   bool ReleaseAll(
      string &error_message)
     {
      error_message = "";

      bool all_released =
         true;

      for(int i = m_count-1;
          i >= 0;
          i--)
        {
         string local_error = "";

         if(!ReleaseHandle(
               i,
               local_error))
           {
            all_released =
               false;

            if(StringLen(
                  error_message) == 0)
              {
               error_message =
                  StringFormat(
                     "Failed to release indicator record %d: %s",
                     i,
                     local_error);
              }
           }
        }

      return(all_released);
     }

   //+------------------------------------------------------------------+
   //| Reset registry while retaining configured capacity.             |
   //+------------------------------------------------------------------+
   bool Reset(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
         return(true);

      if(!ReleaseAll(
            error_message))
         return(false);

      for(int i = 0;
          i <
             FTS_MAX_INDICATOR_HANDLES;
          i++)
        {
         m_records[i].Reset();
        }

      m_count =
         0;

      m_registration_sequence =
         0;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down registry and release all resources.                   |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
         return(true);

      const bool released =
         ReleaseAll(
            error_message);

      for(int i = 0;
          i <
             FTS_MAX_INDICATOR_HANDLES;
          i++)
        {
         m_records[i].Reset();
        }

      m_count =
         0;

      m_capacity =
         0;

      m_registration_sequence =
         0;

      m_initialized =
         false;

      return(released);
     }

   //+------------------------------------------------------------------+
   //| Store copied values in one buffer cache.                        |
   //+------------------------------------------------------------------+
   bool UpdateBuffer(
      const int       record_index,
      const int       buffer_slot,
      const double   &source_values[],
      const int       value_count,
      const int       calculated_bars,
      const ulong     refresh_cycle,
      const datetime  refresh_time,
      const datetime  source_bar_time,
      const double    empty_value,
      string         &error_message)
     {
      error_message = "";

      if(!IsValidIndex(
            record_index))
        {
         error_message =
            "Invalid record index for indicator buffer update.";

         return(false);
        }

      if(buffer_slot < 0 ||
         buffer_slot >=
            m_records[record_index].buffer_count)
        {
         error_message =
            "Invalid indicator buffer slot.";

         return(false);
        }

      if(value_count < 1 ||
         value_count >
            m_records[record_index].cache_values ||
         value_count >
            ArraySize(source_values))
        {
         error_message =
            "Invalid value count for indicator buffer update.";

         return(false);
        }

      const int resized =
         ArrayResize(
            m_records[record_index]
               .buffers[buffer_slot]
               .values,
            value_count);

      if(resized !=
         value_count)
        {
         error_message =
            StringFormat(
               "Unable to resize indicator cache to %d values.",
               value_count);

         return(false);
        }

      ArraySetAsSeries(
         m_records[record_index]
            .buffers[buffer_slot]
            .values,
         true);

      for(int i = 0;
          i < value_count;
          i++)
        {
         m_records[record_index]
            .buffers[buffer_slot]
            .values[i] =
               source_values[i];
        }

      m_records[record_index]
         .buffers[buffer_slot]
         .value_count =
            value_count;

      m_records[record_index]
         .buffers[buffer_slot]
         .calculated_bars =
            calculated_bars;

      m_records[record_index]
         .buffers[buffer_slot]
         .refresh_cycle =
            refresh_cycle;

      m_records[record_index]
         .buffers[buffer_slot]
         .refresh_time =
            refresh_time;

      m_records[record_index]
         .buffers[buffer_slot]
         .source_bar_time =
            source_bar_time;

      m_records[record_index]
         .buffers[buffer_slot]
         .empty_value =
            empty_value;

      m_records[record_index]
         .buffers[buffer_slot]
         .fresh =
            true;

      m_records[record_index]
         .buffers[buffer_slot]
         .valid =
            true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve one cached indicator value.                            |
   //+------------------------------------------------------------------+
   bool GetBufferValue(
      const int   record_index,
      const int   buffer_slot,
      const int   shift,
      double     &value,
      datetime   &source_bar_time,
      datetime   &refresh_time,
      ulong      &refresh_cycle,
      bool       &fresh)
     {
      value =
         0.0;

      source_bar_time =
         0;

      refresh_time =
         0;

      refresh_cycle =
         0;

      fresh =
         false;

      if(!IsValidIndex(
            record_index))
         return(false);

      if(buffer_slot < 0 ||
         buffer_slot >=
            m_records[record_index].buffer_count)
        {
         m_records[record_index]
            .cache_read_failure_count++;

         return(false);
        }

      m_records[record_index]
         .cache_read_count++;

      if(!m_records[record_index]
            .buffers[buffer_slot]
            .HasValue(
               shift))
        {
         m_records[record_index]
            .cache_read_failure_count++;

         return(false);
        }

      value =
         m_records[record_index]
            .buffers[buffer_slot]
            .values[shift];

      source_bar_time =
         m_records[record_index]
            .buffers[buffer_slot]
            .source_bar_time;

      refresh_time =
         m_records[record_index]
            .buffers[buffer_slot]
            .refresh_time;

      refresh_cycle =
         m_records[record_index]
            .buffers[buffer_slot]
            .refresh_cycle;

      fresh =
         m_records[record_index]
            .buffers[buffer_slot]
            .fresh;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark record refresh result.                                     |
   //+------------------------------------------------------------------+
   void MarkRefreshResult(
      const int      index,
      const bool     succeeded,
      const datetime refresh_time,
      const string   error_message)
     {
      if(!IsValidIndex(index))
         return;

      m_records[index].refresh_count++;

      m_records[index].last_refresh_time =
         refresh_time;

      if(succeeded)
        {
         m_records[index].state =
            FTS_INDICATOR_HANDLE_READY;

         m_records[index].health =
            FTS_INDICATOR_HEALTH_HEALTHY;

         m_records[index].last_success_time =
            refresh_time;

         m_records[index].last_error =
            "";

         return;
        }

      m_records[index].refresh_failure_count++;

      m_records[index].state =
         FTS_INDICATOR_HANDLE_STALE;

      m_records[index].health =
         FTS_INDICATOR_HEALTH_DEGRADED;

      m_records[index].last_failure_time =
         refresh_time;

      m_records[index].last_error =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Mark record as transiently waiting for calculated data.         |
   //+------------------------------------------------------------------+
   bool MarkPendingCalculation(
      const int    index,
      const string message)
     {
      if(!IsValidIndex(index))
         return(false);

      m_records[index].state =
         FTS_INDICATOR_HANDLE_STALE;

      m_records[index].health =
         FTS_INDICATOR_HEALTH_DEGRADED;

      m_records[index].last_error =
         message;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear record error after readiness recovery.                    |
   //+------------------------------------------------------------------+
   bool ClearRecordError(
      const int index)
     {
      if(!IsValidIndex(index))
         return(false);

      m_records[index].last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark all cached buffers stale.                                  |
   //+------------------------------------------------------------------+
   void MarkAllBuffersStale()
     {
      for(int record = 0;
          record < m_count;
          record++)
        {
         for(int buffer = 0;
             buffer <
                m_records[record].buffer_count;
             buffer++)
           {
            m_records[record]
               .buffers[buffer]
               .fresh =
                  false;
           }

         if(m_records[record].state ==
            FTS_INDICATOR_HANDLE_READY)
           {
            m_records[record].state =
               FTS_INDICATOR_HANDLE_STALE;

            m_records[record].health =
               FTS_INDICATOR_HEALTH_DEGRADED;
           }
        }
     }

   //+------------------------------------------------------------------+
   //| Set record state and health.                                    |
   //+------------------------------------------------------------------+
   bool SetState(
      const int                             index,
      const ENUM_FTS_INDICATOR_HANDLE_STATE state,
      const ENUM_FTS_INDICATOR_HEALTH       health)
     {
      if(!IsValidIndex(index))
         return(false);

      m_records[index].state =
         state;

      m_records[index].health =
         health;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return native handle.                                           |
   //+------------------------------------------------------------------+
   int HandleAt(
      const int index)
     {
      if(!IsValidIndex(index))
         return(INVALID_HANDLE);

      return(
         m_records[index].handle);
     }

   //+------------------------------------------------------------------+
   //| Return complete key.                                            |
   //+------------------------------------------------------------------+
   bool GetKey(
      const int         index,
      SFTSIndicatorKey &key)
     {
      key.Reset();

      if(!IsValidIndex(index))
         return(false);

      key =
         m_records[index].key;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return lifecycle state.                                         |
   //+------------------------------------------------------------------+
   ENUM_FTS_INDICATOR_HANDLE_STATE StateAt(
      const int index)
     {
      if(!IsValidIndex(index))
         return(
            FTS_INDICATOR_HANDLE_UNREGISTERED);

      return(
         m_records[index].state);
     }

   //+------------------------------------------------------------------+
   //| Return health state.                                            |
   //+------------------------------------------------------------------+
   ENUM_FTS_INDICATOR_HEALTH HealthAt(
      const int index)
     {
      if(!IsValidIndex(index))
         return(
            FTS_INDICATOR_HEALTH_UNKNOWN);

      return(
         m_records[index].health);
     }

   //+------------------------------------------------------------------+
   //| Return number of configured buffers.                            |
   //+------------------------------------------------------------------+
   int BufferCountAt(
      const int index)
     {
      if(!IsValidIndex(index))
         return(0);

      return(
         m_records[index].buffer_count);
     }

   //+------------------------------------------------------------------+
   //| Return cache value capacity.                                    |
   //+------------------------------------------------------------------+
   int CacheValuesAt(
      const int index)
     {
      if(!IsValidIndex(index))
         return(0);

      return(
         m_records[index].cache_values);
     }

   //+------------------------------------------------------------------+
   //| Return native indicator buffer index.                           |
   //+------------------------------------------------------------------+
   int NativeBufferIndex(
      const int record_index,
      const int buffer_slot)
     {
      if(!IsValidIndex(
            record_index))
         return(-1);

      if(buffer_slot < 0 ||
         buffer_slot >=
            m_records[record_index].buffer_count)
         return(-1);

      return(
         m_records[record_index]
            .buffers[buffer_slot]
            .buffer_index);
     }

   //+------------------------------------------------------------------+
   //| Return logical buffer role.                                     |
   //+------------------------------------------------------------------+
   ENUM_FTS_INDICATOR_BUFFER_ROLE BufferRole(
      const int record_index,
      const int buffer_slot)
     {
      if(!IsValidIndex(
            record_index))
         return(
            FTS_BUFFER_ROLE_NONE);

      if(buffer_slot < 0 ||
         buffer_slot >=
            m_records[record_index].buffer_count)
         return(
            FTS_BUFFER_ROLE_NONE);

      return(
         m_records[record_index]
            .buffers[buffer_slot]
            .role);
     }

   //+------------------------------------------------------------------+
   //| Find buffer slot by logical role.                               |
   //+------------------------------------------------------------------+
   int FindBufferSlotByRole(
      const int                            record_index,
      const ENUM_FTS_INDICATOR_BUFFER_ROLE role)
     {
      if(!IsValidIndex(
            record_index))
         return(-1);

      for(int slot = 0;
          slot <
             m_records[record_index].buffer_count;
          slot++)
        {
         if(m_records[record_index]
               .buffers[slot]
               .role ==
            role)
            return(slot);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Return record diagnostics.                                      |
   //+------------------------------------------------------------------+
   bool GetRecordDiagnostics(
      const int index,
      ulong    &creation_count,
      ulong    &recreation_count,
      ulong    &release_count,
      ulong    &refresh_count,
      ulong    &refresh_failure_count,
      ulong    &cache_read_count,
      ulong    &cache_read_failure_count,
      datetime &creation_time,
      datetime &last_refresh_time,
      string   &last_error)
     {
      creation_count =
         0;

      recreation_count =
         0;

      release_count =
         0;

      refresh_count =
         0;

      refresh_failure_count =
         0;

      cache_read_count =
         0;

      cache_read_failure_count =
         0;

      creation_time =
         0;

      last_refresh_time =
         0;

      last_error =
         "";

      if(!IsValidIndex(index))
         return(false);

      creation_count =
         m_records[index].creation_count;

      recreation_count =
         m_records[index].recreation_count;

      release_count =
         m_records[index].release_count;

      refresh_count =
         m_records[index].refresh_count;

      refresh_failure_count =
         m_records[index].refresh_failure_count;

      cache_read_count =
         m_records[index].cache_read_count;

      cache_read_failure_count =
         m_records[index].cache_read_failure_count;

      creation_time =
         m_records[index].creation_time;

      last_refresh_time =
         m_records[index].last_refresh_time;

      last_error =
         m_records[index].last_error;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return registered record count.                                 |
   //+------------------------------------------------------------------+
   int Count()
     {
      return(m_count);
     }

   //+------------------------------------------------------------------+
   //| Return registry capacity.                                       |
   //+------------------------------------------------------------------+
   int Capacity()
     {
      return(m_capacity);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Count records in one lifecycle state.                           |
   //+------------------------------------------------------------------+
   int CountByState(
      const ENUM_FTS_INDICATOR_HANDLE_STATE state)
     {
      int count =
         0;

      for(int i = 0;
          i < m_count;
          i++)
        {
         if(m_records[i].state ==
            state)
            count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Count all configured buffers.                                   |
   //+------------------------------------------------------------------+
   int TotalBufferCount()
     {
      int total =
         0;

      for(int i = 0;
          i < m_count;
          i++)
        {
         total +=
            m_records[i].buffer_count;
        }

      return(total);
     }

   //+------------------------------------------------------------------+
   //| Count valid cached buffers.                                     |
   //+------------------------------------------------------------------+
   int ValidBufferCount()
     {
      int total =
         0;

      for(int record = 0;
          record < m_count;
          record++)
        {
         for(int buffer = 0;
             buffer <
                m_records[record].buffer_count;
             buffer++)
           {
            if(m_records[record]
                  .buffers[buffer]
                  .valid)
               total++;
           }
        }

      return(total);
     }
  };
  
  
 //+------------------------------------------------------------------+
//| Readiness-aware and displacement-aware buffer manager.           |
//+------------------------------------------------------------------+
class CFTSIndicatorBufferManager
  {
private:
   CFTSIndicatorHandleRegistry *m_registry;

   bool  m_validate_every_value;
   bool  m_reject_empty_values;
   bool  m_enable_synchronous_warmup;

   int   m_minimum_calculated_bars;

   int   m_readiness_retry_attempts;
   int   m_readiness_retry_delay_milliseconds;

   int   m_copy_retry_attempts;
   int   m_copy_retry_delay_milliseconds;

   ulong m_last_refresh_cycles[FTS_MAX_INDICATOR_HANDLES];

   bool  m_initialized;

   //+------------------------------------------------------------------+
   //| Return a usable timestamp.                                      |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time = TimeCurrent();

      if(current_time <= 0)
         current_time = TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Execute a bounded retry delay when synchronous warm-up is used. |
   //+------------------------------------------------------------------+
   void RetryDelay(const int delay_milliseconds)
     {
      if(!m_enable_synchronous_warmup)
         return;

      if(delay_milliseconds <= 0)
         return;

      Sleep(delay_milliseconds);
     }

   //+------------------------------------------------------------------+
   //| Determine whether a value represents an empty indicator cell.   |
   //+------------------------------------------------------------------+
   bool IsEmptyValue(const double value,
                     const double configured_empty_value)
     {
      if(value == EMPTY_VALUE)
         return(true);

      if(value == FTS_INDICATOR_DEFAULT_EMPTY_VALUE)
         return(true);

      if(value == configured_empty_value)
         return(true);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether an indicator can legitimately contain gaps.      |
   //+------------------------------------------------------------------+
   bool IsSparseIndicatorType(const ENUM_FTS_INDICATOR_TYPE type)
     {
      return(type == FTS_INDICATOR_FRACTALS ||
             type == FTS_INDICATOR_ICHIMOKU);
     }

   //+------------------------------------------------------------------+
   //| Resolve normalized CopyBuffer start position.                   |
   //|                                                                  |
   //| The cache is analytical rather than graphical.                  |
   //|                                                                  |
   //| Tenkan and Kijun require no displacement.                       |
   //| Senkou A/B are plotted forward and are normalized with -Kijun.  |
   //| Chikou is stored backward and is normalized with +Kijun.        |
   //+------------------------------------------------------------------+
   bool ResolveCopyStartPosition(const SFTSIndicatorKey &key,
                                 const int               native_buffer_index,
                                 int                    &start_position,
                                 string                 &error_message)
     {
      start_position = 0;
      error_message  = "";

      if(native_buffer_index < 0)
        {
         error_message =
            "Native indicator buffer index cannot be negative.";

         return(false);
        }

      if(key.type != FTS_INDICATOR_ICHIMOKU)
         return(true);

      if(native_buffer_index < 0 || native_buffer_index > 4)
        {
         error_message =
            StringFormat(
               "Invalid Ichimoku native buffer index %d.",
               native_buffer_index);

         return(false);
        }

      const int kijun_period = key.parameters.period_2;

      if(kijun_period <= 0)
        {
         error_message =
            StringFormat(
               "Ichimoku Kijun period is invalid while resolving "
               "buffer %d displacement.",
               native_buffer_index);

         return(false);
        }

      switch(native_buffer_index)
        {
         case 0:
            start_position = 0;
            return(true);

         case 1:
            start_position = 0;
            return(true);

         case 2:
            start_position = -kijun_period;
            return(true);

         case 3:
            start_position = -kijun_period;
            return(true);

         case 4:
            start_position = kijun_period;
            return(true);
        }

      error_message =
         StringFormat(
            "Unsupported Ichimoku native buffer index %d.",
            native_buffer_index);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Validate copied indicator values.                               |
   //+------------------------------------------------------------------+
   bool ValidateCopiedValues(
      const ENUM_FTS_INDICATOR_TYPE indicator_type,
      const double                 &values[],
      const int                     value_count,
      const double                  empty_value,
      int                          &valid_value_count,
      int                          &empty_value_count,
      int                          &invalid_value_count,
      string                       &error_message)
     {
      valid_value_count   = 0;
      empty_value_count   = 0;
      invalid_value_count = 0;
      error_message       = "";

      if(value_count <= 0 || value_count > ArraySize(values))
        {
         error_message =
            "Copied indicator buffer contains an invalid value count.";

         return(false);
        }

      for(int i = 0; i < value_count; i++)
        {
         const double value = values[i];

         if(IsEmptyValue(value, empty_value))
           {
            empty_value_count++;
            continue;
           }

         if(!MathIsValidNumber(value))
           {
            invalid_value_count++;

            if(m_validate_every_value)
              {
               error_message =
                  StringFormat(
                     "Indicator buffer contains an invalid numerical "
                     "value at cache index %d.",
                     i);

               return(false);
              }

            continue;
           }

         valid_value_count++;
        }

      if(valid_value_count <= 0)
        {
         if(IsSparseIndicatorType(indicator_type))
           {
            error_message =
               "Sparse indicator buffer contains no populated value "
               "in the requested cache window.";
           }
         else
           {
            error_message =
               "Indicator buffer contains no usable calculated values.";
           }

         return(false);
        }

      if(m_reject_empty_values &&
         !IsSparseIndicatorType(indicator_type) &&
         empty_value_count > 0)
        {
         error_message =
            StringFormat(
               "Dense indicator buffer contains %d empty value(s).",
               empty_value_count);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Poll BarsCalculated using a bounded retry budget.               |
   //+------------------------------------------------------------------+
   bool WaitForCalculationReadiness(
      const int                      record_index,
      const int                      handle,
      SFTSIndicatorEngineStatistics &statistics,
      SFTSIndicatorRefreshResult    &result,
      int                           &calculated_bars,
      string                        &error_message)
     {
      calculated_bars = -1;
      error_message   = "";

      const int attempts =
         m_enable_synchronous_warmup
         ? m_readiness_retry_attempts
         : 1;

      int last_terminal_error = 0;

      for(int attempt = 1; attempt <= attempts; attempt++)
        {
         ResetLastError();

         calculated_bars = BarsCalculated(handle);
         last_terminal_error = GetLastError();

         statistics.readiness_poll_attempts++;
         result.readiness_attempts = attempt;

         if(calculated_bars >= m_minimum_calculated_bars)
           {
            if(attempt > 1)
              {
               statistics.readiness_success_after_retry++;
               result.readiness_retried = true;
              }

            return(true);
           }

         if(calculated_bars < 0 && last_terminal_error != 0)
            statistics.transient_bars_calculated_errors++;

         if(attempt < attempts)
           {
            statistics.readiness_retry_events++;
            result.readiness_retried = true;

            RetryDelay(
               m_readiness_retry_delay_milliseconds);
           }
        }

      statistics.insufficient_calculation_events++;
      statistics.readiness_timeouts++;

      if(calculated_bars < 0)
        {
         error_message =
            StringFormat(
               "Indicator calculation is not ready after %d "
               "attempt(s): record=%d BarsCalculated=%d error=%d "
               "required=%d.",
               attempts,
               record_index,
               calculated_bars,
               last_terminal_error,
               m_minimum_calculated_bars);
        }
      else
        {
         error_message =
            StringFormat(
               "Indicator has insufficient calculated bars after %d "
               "attempt(s): record=%d calculated=%d required=%d.",
               attempts,
               record_index,
               calculated_bars,
               m_minimum_calculated_bars);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Copy one indicator buffer using bounded retries.                |
   //+------------------------------------------------------------------+
   bool CopyBufferWithRetry(
      const int                      record_index,
      const int                      handle,
      const int                      native_buffer_index,
      const int                      start_position,
      const int                      values_to_copy,
      double                        &copied_values[],
      SFTSIndicatorEngineStatistics &statistics,
      SFTSIndicatorRefreshResult    &result,
      int                           &copied_count,
      string                        &error_message)
     {
      copied_count = 0;
      error_message = "";

      if(values_to_copy <= 0)
        {
         error_message =
            "Indicator CopyBuffer request count must be positive.";

         return(false);
        }

      const int resized =
         ArrayResize(copied_values, values_to_copy);

      if(resized != values_to_copy)
        {
         error_message =
            StringFormat(
               "Unable to allocate indicator copy buffer for %d "
               "values.",
               values_to_copy);

         return(false);
        }

      ArraySetAsSeries(copied_values, true);

      const int attempts =
         m_enable_synchronous_warmup
         ? m_copy_retry_attempts
         : 1;

      int last_terminal_error = 0;

      for(int attempt = 1; attempt <= attempts; attempt++)
        {
         ResetLastError();

         statistics.buffer_copy_attempts++;

         copied_count =
            CopyBuffer(
               handle,
               native_buffer_index,
               start_position,
               values_to_copy,
               copied_values);

         last_terminal_error = GetLastError();

         if(copied_count == values_to_copy)
           {
            if(attempt > 1)
              {
               statistics.copy_success_after_retry++;
               result.copy_retried = true;
              }

            return(true);
           }

         if(attempt < attempts)
           {
            statistics.copy_retry_events++;
            result.copy_retry_events++;
            result.copy_retried = true;

            RetryDelay(
               m_copy_retry_delay_milliseconds);
           }
        }

      statistics.failed_buffer_copies++;
      statistics.copy_retry_exhaustions++;

      if(copied_count < 0)
        {
         error_message =
            StringFormat(
               "CopyBuffer failed after %d attempt(s): record=%d "
               "buffer=%d start=%d copied=%d expected=%d error=%d.",
               attempts,
               record_index,
               native_buffer_index,
               start_position,
               copied_count,
               values_to_copy,
               last_terminal_error);
        }
      else
        {
         error_message =
            StringFormat(
               "CopyBuffer returned incomplete data after %d "
               "attempt(s): record=%d buffer=%d start=%d copied=%d "
               "expected=%d error=%d.",
               attempts,
               record_index,
               native_buffer_index,
               start_position,
               copied_count,
               values_to_copy,
               last_terminal_error);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Refresh one configured indicator buffer.                        |
   //+------------------------------------------------------------------+
   bool RefreshBuffer(
      const int                      record_index,
      const int                      buffer_slot,
      const int                      handle,
      const int                      calculated_bars,
      const int                      requested_values,
      const ulong                    refresh_cycle,
      const datetime                 refresh_time,
      const datetime                 source_bar_time,
      const SFTSIndicatorKey        &key,
      SFTSIndicatorEngineStatistics &statistics,
      SFTSIndicatorRefreshResult    &result,
      int                           &copied_value_count,
      int                           &valid_value_count,
      int                           &empty_value_count,
      string                        &error_message)
     {
      copied_value_count = 0;
      valid_value_count  = 0;
      empty_value_count  = 0;
      error_message      = "";

      if(m_registry == NULL)
        {
         error_message =
            "Indicator registry is unavailable.";

         return(false);
        }

      const int native_buffer_index =
         m_registry.NativeBufferIndex(
            record_index,
            buffer_slot);

      if(native_buffer_index < 0)
        {
         error_message =
            StringFormat(
               "Invalid native indicator buffer index: "
               "record=%d slot=%d.",
               record_index,
               buffer_slot);

         return(false);
        }

      int start_position = 0;
      string position_error = "";

      if(!ResolveCopyStartPosition(
            key,
            native_buffer_index,
            start_position,
            position_error))
        {
         error_message =
            StringFormat(
               "Unable to resolve indicator copy position: "
               "record=%d slot=%d buffer=%d error=%s",
               record_index,
               buffer_slot,
               native_buffer_index,
               position_error);

         return(false);
        }

      int available_values = calculated_bars;

      if(start_position > 0)
         available_values =
            calculated_bars - start_position;

      if(available_values <= 0)
        {
         error_message =
            StringFormat(
               "Indicator has insufficient data for displaced copy: "
               "record=%d slot=%d buffer=%d calculated=%d start=%d.",
               record_index,
               buffer_slot,
               native_buffer_index,
               calculated_bars,
               start_position);

         return(false);
        }

      const int values_to_copy =
         MathMin(
            requested_values,
            available_values);

      if(values_to_copy <= 0)
        {
         error_message =
            "Indicator buffer copy count resolved to zero.";

         return(false);
        }

      double copied_values[];

      int copied = 0;
      string copy_error = "";

      if(!CopyBufferWithRetry(
            record_index,
            handle,
            native_buffer_index,
            start_position,
            values_to_copy,
            copied_values,
            statistics,
            result,
            copied,
            copy_error))
        {
         error_message = copy_error;
         return(false);
        }

      int usable_values  = 0;
      int empty_values   = 0;
      int invalid_values = 0;

      string validation_error = "";

      const bool values_valid =
         ValidateCopiedValues(
            key.type,
            copied_values,
            copied,
            FTS_INDICATOR_DEFAULT_EMPTY_VALUE,
            usable_values,
            empty_values,
            invalid_values,
            validation_error);

      statistics.empty_values +=
         (ulong)empty_values;

      statistics.invalid_values +=
         (ulong)invalid_values;

      if(!values_valid)
        {
         statistics.failed_buffer_copies++;

         error_message =
            StringFormat(
               "Indicator buffer validation failed: record=%d "
               "slot=%d buffer=%d start=%d error=%s",
               record_index,
               buffer_slot,
               native_buffer_index,
               start_position,
               validation_error);

         return(false);
        }

      string update_error = "";

      if(!m_registry.UpdateBuffer(
            record_index,
            buffer_slot,
            copied_values,
            copied,
            calculated_bars,
            refresh_cycle,
            refresh_time,
            source_bar_time,
            FTS_INDICATOR_DEFAULT_EMPTY_VALUE,
            update_error))
        {
         statistics.failed_buffer_copies++;

         error_message =
            StringFormat(
               "Unable to commit indicator buffer cache: "
               "record=%d slot=%d buffer=%d start=%d error=%s",
               record_index,
               buffer_slot,
               native_buffer_index,
               start_position,
               update_error);

         return(false);
        }

      statistics.successful_buffer_copies++;

      copied_value_count = copied;
      valid_value_count  = usable_values;
      empty_value_count  = empty_values;

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSIndicatorBufferManager()
     {
      m_registry = NULL;

      m_validate_every_value      = true;
      m_reject_empty_values       = true;
      m_enable_synchronous_warmup = true;

      m_minimum_calculated_bars = 1;

      m_readiness_retry_attempts = 1;
      m_readiness_retry_delay_milliseconds = 0;

      m_copy_retry_attempts = 1;
      m_copy_retry_delay_milliseconds = 0;

      m_initialized = false;

      for(int i = 0; i < FTS_MAX_INDICATOR_HANDLES; i++)
         m_last_refresh_cycles[i] = 0;
     }

   //+------------------------------------------------------------------+
   //| Initialize from complete Indicator Engine configuration.        |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSIndicatorHandleRegistry     *registry,
      const SFTSIndicatorEngineConfig &configuration,
      string                          &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Indicator buffer manager is already initialized.";

         return(false);
        }

      if(registry == NULL)
        {
         error_message =
            "Indicator registry pointer cannot be null.";

         return(false);
        }

      if(!registry.IsInitialized())
        {
         error_message =
            "Indicator registry must be initialized before the "
            "buffer manager.";

         return(false);
        }

      if(!configuration.Validate(error_message))
         return(false);

      m_registry = registry;

      m_validate_every_value =
         configuration.validate_every_value;

      m_reject_empty_values =
         configuration.reject_empty_values;

      m_enable_synchronous_warmup =
         configuration.enable_synchronous_warmup;

      m_minimum_calculated_bars =
         configuration.minimum_calculated_bars;

      m_readiness_retry_attempts =
         configuration.readiness_retry_attempts;

      m_readiness_retry_delay_milliseconds =
         configuration.readiness_retry_delay_milliseconds;

      m_copy_retry_attempts =
         configuration.copy_retry_attempts;

      m_copy_retry_delay_milliseconds =
         configuration.copy_retry_delay_milliseconds;

      for(int i = 0; i < FTS_MAX_INDICATOR_HANDLES; i++)
         m_last_refresh_cycles[i] = 0;

      m_initialized = true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Backward-compatible initialization overload.                    |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSIndicatorHandleRegistry *registry,
      const bool                   validate_every_value,
      const bool                   reject_empty_values,
      const int                    minimum_calculated_bars,
      string                      &error_message)
     {
      SFTSIndicatorEngineConfig configuration;
      configuration.SetDefaults();

      configuration.validate_every_value =
         validate_every_value;

      configuration.reject_empty_values =
         reject_empty_values;

      configuration.minimum_calculated_bars =
         minimum_calculated_bars;

      if(configuration.default_cache_values <
         minimum_calculated_bars)
        {
         configuration.default_cache_values =
            minimum_calculated_bars;
        }

      return(
         Initialize(
            registry,
            configuration,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Shut down without releasing registry-owned handles.             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_registry = NULL;
      m_initialized = false;

      for(int i = 0; i < FTS_MAX_INDICATOR_HANDLES; i++)
         m_last_refresh_cycles[i] = 0;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Refresh one complete indicator record.                          |
   //+------------------------------------------------------------------+
   bool RefreshRecord(
      const int                      record_index,
      const ulong                    refresh_cycle,
      SFTSIndicatorEngineStatistics &statistics,
      SFTSIndicatorRefreshResult    &result)
     {
      result.Reset();

      result.record_index  = record_index;
      result.refresh_cycle = refresh_cycle;

      if(!m_initialized || m_registry == NULL)
        {
         result.error_message =
            "Indicator buffer manager is not initialized.";

         return(false);
        }

      if(record_index < 0 ||
         record_index >= m_registry.Count())
        {
         result.error_message =
            "Indicator record index is invalid.";

         return(false);
        }

      if(refresh_cycle == 0)
        {
         result.error_message =
            "Indicator refresh cycle must be greater than zero.";

         return(false);
        }

      if(m_last_refresh_cycles[record_index] == refresh_cycle)
        {
         result.skipped_same_cycle = true;
         result.succeeded = true;
         result.refresh_time = SafeCurrentTime();

         return(true);
        }

      statistics.refresh_attempts++;

      const datetime refresh_time =
         SafeCurrentTime();

      result.refresh_time = refresh_time;

      const int handle =
         m_registry.HandleAt(record_index);

      if(handle == INVALID_HANDLE)
        {
         statistics.failed_refreshes++;
         statistics.last_failure_time = refresh_time;

         result.error_message =
            "Indicator record does not own a valid native handle.";

         statistics.last_error =
            result.error_message;

         m_registry.MarkRefreshResult(
            record_index,
            false,
            refresh_time,
            result.error_message);

         return(false);
        }

      m_registry.SetState(
         record_index,
         FTS_INDICATOR_HANDLE_REFRESHING,
         FTS_INDICATOR_HEALTH_UNKNOWN);

      int calculated_bars = -1;
      string readiness_error = "";

      if(!WaitForCalculationReadiness(
            record_index,
            handle,
            statistics,
            result,
            calculated_bars,
            readiness_error))
        {
         result.calculated_bars = calculated_bars;
         result.error_message   = readiness_error;

         statistics.failed_refreshes++;
         statistics.last_failure_time = refresh_time;
         statistics.last_error = readiness_error;

         m_registry.MarkPendingCalculation(
            record_index,
            readiness_error);

         return(false);
        }

      result.calculated_bars = calculated_bars;

      SFTSIndicatorKey key;
      key.Reset();

      if(!m_registry.GetKey(record_index, key))
        {
         statistics.failed_refreshes++;
         statistics.last_failure_time = refresh_time;

         result.error_message =
            "Unable to retrieve indicator key for buffer refresh.";

         statistics.last_error =
            result.error_message;

         m_registry.MarkRefreshResult(
            record_index,
            false,
            refresh_time,
            result.error_message);

         return(false);
        }

      ResetLastError();

      const datetime source_bar_time =
         iTime(
            key.symbol,
            key.timeframe,
            0);

      result.source_bar_time =
         source_bar_time;

      if(source_bar_time <= 0)
        {
         statistics.failed_refreshes++;
         statistics.last_failure_time = refresh_time;

         result.error_message =
            StringFormat(
               "Unable to determine source bar time for %s/%s. "
               "Error=%d.",
               key.symbol,
               EnumToString(key.timeframe),
               GetLastError());

         statistics.last_error =
            result.error_message;

         m_registry.MarkRefreshResult(
            record_index,
            false,
            refresh_time,
            result.error_message);

         return(false);
        }

      const int buffer_count =
         m_registry.BufferCountAt(record_index);

      const int cache_values =
         m_registry.CacheValuesAt(record_index);

      if(buffer_count <= 0 || cache_values <= 0)
        {
         statistics.failed_refreshes++;
         statistics.last_failure_time = refresh_time;

         result.error_message =
            "Indicator record contains an invalid buffer or cache "
            "configuration.";

         statistics.last_error =
            result.error_message;

         m_registry.MarkRefreshResult(
            record_index,
            false,
            refresh_time,
            result.error_message);

         return(false);
        }

      int total_copied_values = 0;
      int total_valid_values  = 0;
      int total_empty_values  = 0;

      for(int buffer_slot = 0;
          buffer_slot < buffer_count;
          buffer_slot++)
        {
         int copied_values = 0;
         int valid_values  = 0;
         int empty_values  = 0;

         string buffer_error = "";

         if(!RefreshBuffer(
               record_index,
               buffer_slot,
               handle,
               calculated_bars,
               cache_values,
               refresh_cycle,
               refresh_time,
               source_bar_time,
               key,
               statistics,
               result,
               copied_values,
               valid_values,
               empty_values,
               buffer_error))
           {
            statistics.failed_refreshes++;
            statistics.last_failure_time = refresh_time;

            result.error_message =
               buffer_error;

            statistics.last_error =
               result.error_message;

            m_registry.MarkRefreshResult(
               record_index,
               false,
               refresh_time,
               result.error_message);

            return(false);
           }

         result.refreshed_buffers++;

         total_copied_values += copied_values;
         total_valid_values  += valid_values;
         total_empty_values  += empty_values;
        }

      m_last_refresh_cycles[record_index] =
         refresh_cycle;

      m_registry.ClearRecordError(record_index);

      m_registry.MarkRefreshResult(
         record_index,
         true,
         refresh_time,
         "");

      statistics.successful_refreshes++;
      statistics.last_refresh_time = refresh_time;
      statistics.last_success_time = refresh_time;
      statistics.last_error = "";

      result.copied_values = total_copied_values;
      result.valid_values  = total_valid_values;
      result.empty_values  = total_empty_values;
      result.succeeded     = true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh all registered indicator records.                       |
   //+------------------------------------------------------------------+
   bool RefreshAll(
      const ulong                    refresh_cycle,
      SFTSIndicatorEngineStatistics &statistics,
      string                        &error_message)
     {
      error_message = "";

      if(!m_initialized || m_registry == NULL)
        {
         error_message =
            "Indicator buffer manager is not initialized.";

         return(false);
        }

      if(refresh_cycle == 0)
        {
         error_message =
            "Indicator refresh cycle must be greater than zero.";

         return(false);
        }

      bool all_succeeded = true;

      const int record_count =
         m_registry.Count();

      for(int record_index = 0;
          record_index < record_count;
          record_index++)
        {
         SFTSIndicatorRefreshResult result;
         result.Reset();

         if(!RefreshRecord(
               record_index,
               refresh_cycle,
               statistics,
               result))
           {
            all_succeeded = false;

            if(StringLen(error_message) == 0)
              {
               error_message =
                  StringFormat(
                     "Indicator record %d refresh failed: %s",
                     record_index,
                     result.error_message);
              }
           }
        }

      return(all_succeeded);
     }

   //+------------------------------------------------------------------+
   //| Retrieve cached value using a physical buffer slot.             |
   //+------------------------------------------------------------------+
   bool GetValueBySlot(
      const int                      record_index,
      const int                      buffer_slot,
      const int                      shift,
      SFTSIndicatorEngineStatistics &statistics,
      SFTSIndicatorValue            &indicator_value,
      string                        &error_message)
     {
      indicator_value.Reset();
      error_message = "";

      statistics.cache_reads++;

      if(!m_initialized || m_registry == NULL)
        {
         statistics.failed_cache_reads++;

         error_message =
            "Indicator buffer manager is not initialized.";

         statistics.last_error =
            error_message;

         return(false);
        }

      if(record_index < 0 ||
         record_index >= m_registry.Count())
        {
         statistics.failed_cache_reads++;

         error_message =
            "Indicator record index is invalid.";

         statistics.last_error =
            error_message;

         return(false);
        }

      if(buffer_slot < 0 ||
         buffer_slot >= m_registry.BufferCountAt(record_index))
        {
         statistics.failed_cache_reads++;

         error_message =
            "Indicator buffer slot is invalid.";

         statistics.last_error =
            error_message;

         return(false);
        }

      if(shift < 0)
        {
         statistics.failed_cache_reads++;

         error_message =
            "Indicator cache shift cannot be negative.";

         statistics.last_error =
            error_message;

         return(false);
        }

      double value = 0.0;

      datetime source_bar_time = 0;
      datetime refresh_time    = 0;

      ulong refresh_cycle = 0;
      bool fresh = false;

      if(!m_registry.GetBufferValue(
            record_index,
            buffer_slot,
            shift,
            value,
            source_bar_time,
            refresh_time,
            refresh_cycle,
            fresh))
        {
         statistics.failed_cache_reads++;

         error_message =
            StringFormat(
               "Indicator cached value is unavailable: "
               "record=%d slot=%d shift=%d.",
               record_index,
               buffer_slot,
               shift);

         statistics.last_error =
            error_message;

         return(false);
        }

      if(IsEmptyValue(
            value,
            FTS_INDICATOR_DEFAULT_EMPTY_VALUE))
        {
         statistics.empty_values++;
         statistics.failed_cache_reads++;

         error_message =
            StringFormat(
               "Indicator cached value is empty: "
               "record=%d slot=%d shift=%d.",
               record_index,
               buffer_slot,
               shift);

         statistics.last_error =
            error_message;

         return(false);
        }

      if(!MathIsValidNumber(value))
        {
         statistics.invalid_values++;
         statistics.failed_cache_reads++;

         error_message =
            StringFormat(
               "Indicator cached value is numerically invalid: "
               "record=%d slot=%d shift=%d.",
               record_index,
               buffer_slot,
               shift);

         statistics.last_error =
            error_message;

         return(false);
        }

      SFTSIndicatorKey key;
      key.Reset();

      if(!m_registry.GetKey(record_index, key))
        {
         statistics.failed_cache_reads++;

         error_message =
            "Unable to retrieve indicator key for cached value.";

         statistics.last_error =
            error_message;

         return(false);
        }

      indicator_value.key =
         key;

      indicator_value.role =
         m_registry.BufferRole(
            record_index,
            buffer_slot);

      indicator_value.buffer_index =
         m_registry.NativeBufferIndex(
            record_index,
            buffer_slot);

      indicator_value.shift =
         shift;

      indicator_value.value =
         value;

      indicator_value.source_bar_time =
         source_bar_time;

      indicator_value.cache_refresh_time =
         refresh_time;

      indicator_value.refresh_cycle =
         refresh_cycle;

      indicator_value.fresh =
         fresh;

      indicator_value.valid =
         true;

      statistics.successful_cache_reads++;
      statistics.last_error = "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve cached value using a logical buffer role.              |
   //+------------------------------------------------------------------+
   bool GetValueByRole(
      const int                            record_index,
      const ENUM_FTS_INDICATOR_BUFFER_ROLE role,
      const int                            shift,
      SFTSIndicatorEngineStatistics       &statistics,
      SFTSIndicatorValue                  &indicator_value,
      string                              &error_message)
     {
      indicator_value.Reset();
      error_message = "";

      if(!m_initialized || m_registry == NULL)
        {
         statistics.cache_reads++;
         statistics.failed_cache_reads++;

         error_message =
            "Indicator buffer manager is not initialized.";

         statistics.last_error =
            error_message;

         return(false);
        }

      if(role == FTS_BUFFER_ROLE_NONE)
        {
         statistics.cache_reads++;
         statistics.failed_cache_reads++;

         error_message =
            "Indicator buffer role cannot be NONE.";

         statistics.last_error =
            error_message;

         return(false);
        }

      const int buffer_slot =
         m_registry.FindBufferSlotByRole(
            record_index,
            role);

      if(buffer_slot < 0)
        {
         statistics.cache_reads++;
         statistics.failed_cache_reads++;

         error_message =
            StringFormat(
               "Indicator buffer role %d is unavailable for "
               "record %d.",
               (int)role,
               record_index);

         statistics.last_error =
            error_message;

         return(false);
        }

      return(
         GetValueBySlot(
            record_index,
            buffer_slot,
            shift,
            statistics,
            indicator_value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Mark all buffers stale and clear refresh-cycle deduplication.   |
   //+------------------------------------------------------------------+
   void MarkAllStale()
     {
      if(!m_initialized || m_registry == NULL)
         return;

      m_registry.MarkAllBuffersStale();

      for(int i = 0; i < FTS_MAX_INDICATOR_HANDLES; i++)
         m_last_refresh_cycles[i] = 0;
     }

   //+------------------------------------------------------------------+
   //| Reset cycle tracking without invalidating cached data.          |
   //+------------------------------------------------------------------+
   void ResetCycleTracking()
     {
      for(int i = 0; i < FTS_MAX_INDICATOR_HANDLES; i++)
         m_last_refresh_cycles[i] = 0;
     }

   //+------------------------------------------------------------------+
   //| Return the last completed refresh cycle for a record.           |
   //+------------------------------------------------------------------+
   ulong LastRefreshCycle(const int record_index)
     {
      if(record_index < 0 ||
         record_index >= FTS_MAX_INDICATOR_HANDLES)
         return(0);

      return(m_last_refresh_cycles[record_index]);
     }

   //+------------------------------------------------------------------+
   //| Return readiness retry-attempt configuration.                   |
   //+------------------------------------------------------------------+
   int ReadinessRetryAttempts()
     {
      return(m_readiness_retry_attempts);
     }

   //+------------------------------------------------------------------+
   //| Return readiness retry delay.                                   |
   //+------------------------------------------------------------------+
   int ReadinessRetryDelayMilliseconds()
     {
      return(
         m_readiness_retry_delay_milliseconds);
     }

   //+------------------------------------------------------------------+
   //| Return buffer-copy retry-attempt configuration.                 |
   //+------------------------------------------------------------------+
   int CopyRetryAttempts()
     {
      return(m_copy_retry_attempts);
     }

   //+------------------------------------------------------------------+
   //| Return buffer-copy retry delay.                                 |
   //+------------------------------------------------------------------+
   int CopyRetryDelayMilliseconds()
     {
      return(
         m_copy_retry_delay_milliseconds);
     }
  };
  
  
  //+------------------------------------------------------------------+
//| Central readiness-aware Indicator Engine.                        |
//+------------------------------------------------------------------+
class CFTSIndicatorEngine : public CFTSModule
  {
private:
   SFTSIndicatorEngineConfig      m_config;
   SFTSIndicatorEngineSnapshot    m_snapshot;
   SFTSIndicatorEngineStatistics  m_statistics;

   CFTSIndicatorHandleRegistry    m_registry;
   CFTSIndicatorBufferManager     m_buffer_manager;

   CFTSRuntimeContext            *m_runtime_context;
   CFTSMarketDataEngine          *m_market_data_engine;
   CFTSLogger                    *m_logger;
   CFTSErrorHandler              *m_error_handler;
   CFTSPerformanceMonitor        *m_performance_monitor;
   CFTSEventBus                  *m_event_bus;

   bool                           m_configured;
   bool                           m_initialized;
   bool                           m_running;

   ulong                          m_refresh_cycle;

   datetime                       m_last_observed_bar_time;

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
   //| Publish one Indicator Engine event.                             |
   //+------------------------------------------------------------------+
   bool PublishEvent(
      const string event_code,
      const bool   health_warning,
      const int    record_index,
      const string details)
     {
      if(m_event_bus == NULL)
         return(true);

      if(health_warning &&
         !m_config.publish_health_warnings)
         return(true);

      if(!health_warning &&
         !m_config.publish_refresh_events)
         return(true);

      SFTSEvent event;
      event.Reset();

      event.type =
         health_warning ?
         FTS_EVENT_HEALTH_WARNING :
         FTS_EVENT_CUSTOM;

      event.priority =
         health_warning ?
         FTS_EVENT_PRIORITY_HIGH :
         FTS_EVENT_PRIORITY_NORMAL;

      event.dispatch_mode =
         FTS_EVENT_DISPATCH_SYNCHRONOUS;

      event.source =
         "IndicatorEngine";

      if(m_runtime_context != NULL)
        {
         SFTSSymbolContext symbol_context =
            m_runtime_context.Symbol();

         event.symbol =
            symbol_context.symbol;

         event.timeframe =
            symbol_context.timeframe;
        }
      else
        {
         event.symbol =
            _Symbol;

         event.timeframe =
            (ENUM_TIMEFRAMES)_Period;
        }

      event.integer_value_1 =
         record_index;

      event.integer_value_2 =
         (long)m_refresh_cycle;

      event.datetime_value_1 =
         m_snapshot.last_refresh_time;

      event.text_value_1 =
         event_code;

      event.text_value_2 =
         details;

      string publish_error = "";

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
               "IndicatorEngine",
               StringFormat(
                  "Indicator event publication failed: code=%s error=%s",
                  event_code,
                  publish_error));
           }

         return(false);
        }

      if(health_warning)
         m_statistics.published_health_warnings++;
      else
         m_statistics.published_refresh_events++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Report one Engine failure to configured infrastructure.         |
   //+------------------------------------------------------------------+
   bool ReportFailure(
      const string operation,
      const string message,
      const int    error_code,
      const bool   publish_health_warning)
     {
      m_statistics.last_error =
         message;

      m_statistics.last_failure_time =
         SafeCurrentTime();

      if(m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_GENERAL,
            "IndicatorEngine",
            StringFormat(
               "%s failed: %s",
               operation,
               message),
            error_code);
        }

      if(m_error_handler != NULL)
        {
         SFTSErrorContext context;
         context.Reset();

         context.module =
            "IndicatorEngine";

         context.operation =
            operation;

         context.source =
            FTS_ERROR_SOURCE_INTERNAL;

         context.timestamp =
            SafeCurrentTime();

         context.attempt_number =
            0;

         context.details =
            message;

         if(m_runtime_context != NULL)
           {
            SFTSSymbolContext symbol_context =
               m_runtime_context.Symbol();

            context.symbol =
               symbol_context.symbol;

            context.timeframe =
               symbol_context.timeframe;
           }
         else
           {
            context.symbol =
               _Symbol;

            context.timeframe =
               (ENUM_TIMEFRAMES)_Period;
           }

         SFTSErrorRecord record;

         int supplied_error_code =
            error_code;

         if(supplied_error_code == 0)
            supplied_error_code =
               1;

         m_error_handler.ProcessError(
            supplied_error_code,
            message,
            context,
            record);
        }

      if(publish_health_warning)
        {
         PublishEvent(
            operation,
            true,
            -1,
            message);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Validate external infrastructure dependencies.                  |
   //+------------------------------------------------------------------+
   bool ValidateDependencies(
      string &error_message)
     {
      error_message = "";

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
            "Runtime Context snapshot is invalid.";

         return(false);
        }

      if(!m_market_data_engine.IsValid())
        {
         error_message =
            "Market Data Engine cache is invalid.";

         return(false);
        }

      SFTSSymbolContext runtime_symbol =
         m_runtime_context.Symbol();

      SFTSMarketDataSnapshot market_snapshot =
         m_market_data_engine.Snapshot();

      if(runtime_symbol.symbol !=
         market_snapshot.symbol)
        {
         error_message =
            StringFormat(
               "Runtime Context symbol '%s' does not match Market Data symbol '%s'.",
               runtime_symbol.symbol,
               market_snapshot.symbol);

         return(false);
        }

      if(runtime_symbol.timeframe !=
         market_snapshot.timeframe)
        {
         error_message =
            StringFormat(
               "Runtime Context timeframe '%s' does not match Market Data timeframe '%s'.",
               EnumToString(
                  runtime_symbol.timeframe),
               EnumToString(
                  market_snapshot.timeframe));

         return(false);
        }

      if(m_config.require_symbol_synchronization &&
         (!runtime_symbol.synchronized ||
          !market_snapshot.synchronized))
        {
         error_message =
            "Runtime Context or Market Data symbol synchronization is unavailable.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate a request against Engine policy and Runtime Context.    |
   //+------------------------------------------------------------------+
   bool ValidateEngineRequest(
      const SFTSIndicatorRequest &request,
      string                     &error_message)
     {
      error_message = "";

      if(!FTSValidateIndicatorRequest(
            request,
            error_message))
         return(false);

      if(request.cache_values >
         m_config.default_cache_values)
        {
         error_message =
            StringFormat(
               "Indicator request cache size %d exceeds Engine maximum %d.",
               request.cache_values,
               m_config.default_cache_values);

         return(false);
        }

      if(request.requested_buffers >
         m_config.maximum_buffers_per_handle)
        {
         error_message =
            StringFormat(
               "Indicator request requires %d buffers, but Engine limit is %d.",
               request.requested_buffers,
               m_config.maximum_buffers_per_handle);

         return(false);
        }

      if(m_runtime_context != NULL)
        {
         SFTSSymbolContext runtime_symbol =
            m_runtime_context.Symbol();

         if(request.symbol !=
            runtime_symbol.symbol)
           {
            error_message =
               StringFormat(
                  "Indicator request symbol '%s' does not match Runtime Context symbol '%s'.",
                  request.symbol,
                  runtime_symbol.symbol);

            return(false);
           }

         if(request.timeframe !=
            runtime_symbol.timeframe)
           {
            error_message =
               StringFormat(
                  "Indicator request timeframe '%s' does not match Runtime Context timeframe '%s'.",
                  EnumToString(
                     request.timeframe),
                  EnumToString(
                     runtime_symbol.timeframe));

            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update the public Engine snapshot.                              |
   //+------------------------------------------------------------------+
   void UpdateSnapshot()
     {
      m_snapshot.registered_handles =
         m_registry.Count();

      m_snapshot.ready_handles =
         m_registry.CountByState(
            FTS_INDICATOR_HANDLE_READY);

      m_snapshot.stale_handles =
         m_registry.CountByState(
            FTS_INDICATOR_HANDLE_STALE);

      m_snapshot.failed_handles =
         m_registry.CountByState(
            FTS_INDICATOR_HANDLE_FAILED);

      m_snapshot.total_buffers =
         m_registry.TotalBufferCount();

      m_snapshot.valid_buffers =
         m_registry.ValidBufferCount();

      m_snapshot.refresh_cycle =
         m_refresh_cycle;

      m_snapshot.initialization_time =
         m_statistics.initialization_time;

      m_snapshot.initialized =
         m_initialized;

      m_snapshot.running =
         m_running;

      bool structurally_valid =
         m_initialized &&
         m_registry.IsInitialized() &&
         m_buffer_manager.IsInitialized();

      if(m_snapshot.failed_handles > 0)
         structurally_valid =
            false;

      m_snapshot.valid =
         structurally_valid;
     }

   //+------------------------------------------------------------------+
   //| Create a native handle and update Engine statistics.            |
   //+------------------------------------------------------------------+
   bool CreateRecordHandle(
      const int record_index,
      string   &error_message)
     {
      error_message = "";

      const ulong start_microseconds =
         GetMicrosecondCount();

      m_statistics.handle_creation_attempts++;

      const bool created =
         m_registry.CreateHandle(
            record_index,
            error_message);

      RecordPerformance(
         "IndicatorEngine.CreateHandle",
         start_microseconds,
         created);

      if(!created)
        {
         m_statistics.failed_handle_creations++;

         m_statistics.last_failure_time =
            SafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_statistics.successful_handle_creations++;

      m_statistics.last_handle_creation_time =
         SafeCurrentTime();

      m_statistics.last_success_time =
         m_statistics.last_handle_creation_time;

      m_statistics.last_error =
         "";

      if(m_config.log_successful_handle_creation &&
         m_logger != NULL)
        {
         SFTSIndicatorKey key;
         key.Reset();

         if(m_registry.GetKey(
               record_index,
               key))
           {
            m_logger.Info(
               FTS_CATEGORY_GENERAL,
               "IndicatorEngine",
               StringFormat(
                  "Indicator handle created: record=%d %s",
                  record_index,
                  key.ToText()));
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Ensure a record owns a usable native handle.                    |
   //+------------------------------------------------------------------+
   bool EnsureRecordHandle(
      const int record_index,
      string   &error_message)
     {
      error_message = "";

      if(record_index < 0 ||
         record_index >=
            m_registry.Count())
        {
         error_message =
            "Indicator record index is invalid.";

         return(false);
        }

      const int current_handle =
         m_registry.HandleAt(
            record_index);

      const ENUM_FTS_INDICATOR_HANDLE_STATE state =
         m_registry.StateAt(
            record_index);

      if(current_handle !=
         INVALID_HANDLE &&
         (state ==
            FTS_INDICATOR_HANDLE_READY ||
          state ==
            FTS_INDICATOR_HANDLE_STALE ||
          state ==
            FTS_INDICATOR_HANDLE_REFRESHING))
        {
         return(true);
        }

      if(current_handle ==
         INVALID_HANDLE &&
         state ==
            FTS_INDICATOR_HANDLE_REGISTERED)
        {
         return(
            CreateRecordHandle(
               record_index,
               error_message));
        }

      if(!m_config.recreate_invalid_handles)
        {
         error_message =
            StringFormat(
               "Indicator handle is unusable and automatic recreation is disabled. Record=%d State=%s.",
               record_index,
               FTSIndicatorHandleStateToString(
                  state));

         return(false);
        }

      const ulong start_microseconds =
         GetMicrosecondCount();

      m_statistics.handle_creation_attempts++;

      const bool recreated =
         m_registry.RecreateHandle(
            record_index,
            error_message);

      RecordPerformance(
         "IndicatorEngine.CreateHandle",
         start_microseconds,
         recreated);

      if(!recreated)
        {
         m_statistics.failed_handle_creations++;

         m_statistics.last_failure_time =
            SafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_statistics.successful_handle_creations++;

      m_statistics.handle_recreations++;

      m_statistics.last_handle_creation_time =
         SafeCurrentTime();

      m_statistics.last_success_time =
         m_statistics.last_handle_creation_time;

      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh one record after ensuring its native handle.            |
   //+------------------------------------------------------------------+
   bool RefreshRecordInternal(
      const int                   record_index,
      const ulong                 refresh_cycle,
      SFTSIndicatorRefreshResult &result,
      string                     &error_message)
     {
      result.Reset();

      error_message = "";

      if(!EnsureRecordHandle(
            record_index,
            error_message))
        {
         result.record_index =
            record_index;

         result.refresh_cycle =
            refresh_cycle;

         result.error_message =
            error_message;

         return(false);
        }

      const ulong start_microseconds =
         GetMicrosecondCount();

      const bool refreshed =
         m_buffer_manager.RefreshRecord(
            record_index,
            refresh_cycle,
            m_statistics,
            result);

      RecordPerformance(
         "IndicatorEngine.RefreshRecord",
         start_microseconds,
         refreshed);

      if(!refreshed)
        {
         error_message =
            result.error_message;

         return(false);
        }

      if(m_config.log_successful_refreshes &&
         !result.skipped_same_cycle &&
         m_logger != NULL)
        {
         m_logger.Debug(
            FTS_CATEGORY_GENERAL,
            "IndicatorEngine",
            StringFormat(
               "Indicator refreshed: record=%d cycle=%I64u buffers=%d values=%d readiness_attempts=%d copy_retries=%d.",
               record_index,
               refresh_cycle,
               result.refreshed_buffers,
               result.copied_values,
               result.readiness_attempts,
               result.copy_retry_events));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Release every active native handle.                             |
   //+------------------------------------------------------------------+
   bool ReleaseAllHandles(
      string &error_message)
     {
      error_message = "";

      int active_handles =
         0;

      for(int i = 0;
          i <
             m_registry.Count();
          i++)
        {
         if(m_registry.HandleAt(i) !=
            INVALID_HANDLE)
            active_handles++;
        }

      const bool released =
         m_registry.ReleaseAll(
            error_message);

      if(released)
        {
         m_statistics.handle_releases +=
            (ulong)active_handles;
        }

      UpdateSnapshot();

      return(released);
     }

public:
                     CFTSIndicatorEngine()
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

      m_last_observed_bar_time =
         0;

      m_config.SetDefaults();
      m_snapshot.Reset();
      m_statistics.Reset();
     }

   //+------------------------------------------------------------------+
   //| Configure Engine policy and dependencies.                       |
   //+------------------------------------------------------------------+
   bool Configure(
      SFTSIndicatorEngineConfig &configuration,
      CFTSRuntimeContext        *runtime_context,
      CFTSMarketDataEngine      *market_data_engine,
      CFTSLogger                *logger,
      CFTSErrorHandler          *error_handler,
      CFTSPerformanceMonitor    *performance_monitor,
      CFTSEventBus              *event_bus,
      string                    &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Indicator Engine is already initialized.";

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

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Module identity.                                                |
   //+------------------------------------------------------------------+
   virtual string Name()
     {
      return(
         "IndicatorEngine");
     }

   //+------------------------------------------------------------------+
   //| Initialize internal managers and performance metrics.           |
   //+------------------------------------------------------------------+
   virtual bool Initialize(
      string &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Indicator Engine is already initialized.";

         return(false);
        }

      if(!m_configured)
        {
         error_message =
            "Indicator Engine has not been configured.";

         return(false);
        }

      if(!m_config.enabled)
        {
         error_message =
            "Indicator Engine is disabled by configuration.";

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

      m_refresh_cycle =
         0;

      SFTSMarketDataSnapshot market_snapshot =
         m_market_data_engine.Snapshot();

      m_last_observed_bar_time =
         market_snapshot.current_bar_time;

      m_statistics.initialization_time =
         SafeCurrentTime();

      if(!m_registry.Initialize(
            m_config.maximum_handles,
            error_message))
        {
         return(
            ReportFailure(
               "Initialize.Registry",
               error_message,
               GetLastError(),
               true));
        }

      if(!m_buffer_manager.Initialize(
            &m_registry,
            m_config,
            error_message))
        {
         string registry_error = "";

         m_registry.Shutdown(
            registry_error);

         return(
            ReportFailure(
               "Initialize.BufferManager",
               error_message,
               GetLastError(),
               true));
        }

      if(m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "IndicatorEngine.CreateHandle",
            "IndicatorEngine",
            m_config
               .handle_creation_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "IndicatorEngine.RefreshRecord",
            "IndicatorEngine",
            m_config
               .buffer_refresh_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "IndicatorEngine.RefreshAll",
            "IndicatorEngine",
            m_config
               .buffer_refresh_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "IndicatorEngine.CacheRead",
            "IndicatorEngine",
            m_config
               .cache_read_threshold_microseconds);
        }

      m_initialized =
         true;

      m_running =
         false;

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "IndicatorEngine",
            StringFormat(
               "Indicator Engine initialized: handles=%d cache=%d minimum_bars=%d policy=%d readiness_attempts=%d readiness_delay_ms=%d copy_attempts=%d copy_delay_ms=%d.",
               m_config.maximum_handles,
               m_config.default_cache_values,
               m_config.minimum_calculated_bars,
               (int)m_config.refresh_policy,
               m_config.readiness_retry_attempts,
               m_config.readiness_retry_delay_milliseconds,
               m_config.copy_retry_attempts,
               m_config.copy_retry_delay_milliseconds));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start Engine operation.                                         |
   //+------------------------------------------------------------------+
   virtual bool Start(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Indicator Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Indicator Engine is already running.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_running =
         true;

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "IndicatorEngine",
            "Indicator Engine started.");
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop Engine operation.                                          |
   //+------------------------------------------------------------------+
   virtual bool Stop(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
         return(true);

      m_running =
         false;

      if(m_config.release_handles_on_stop)
        {
         if(!ReleaseAllHandles(
               error_message))
           {
            return(
               ReportFailure(
                  "Stop.ReleaseHandles",
                  error_message,
                  GetLastError(),
                  true));
           }
        }

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "IndicatorEngine",
            "Indicator Engine stopped.");
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down and release all native resources.                     |
   //+------------------------------------------------------------------+
   virtual bool Shutdown(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
         return(true);

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "IndicatorEngine",
            StringFormat(
               "Indicator Engine shutdown requested: %s",
               StatisticsText()));
        }

      m_running =
         false;

      m_buffer_manager.Shutdown();

      string registry_error = "";

      const bool registry_shutdown =
         m_registry.Shutdown(
            registry_error);

      if(!registry_shutdown)
         error_message =
            registry_error;

      m_initialized =
         false;

      UpdateSnapshot();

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

      return(
         registry_shutdown);
     }

   //+------------------------------------------------------------------+
   //| Reset all registrations, handles, caches, and statistics.       |
   //+------------------------------------------------------------------+
   virtual bool Reset(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Indicator Engine is not initialized.";

         return(false);
        }

      const bool was_running =
         m_running;

      m_running =
         false;

      m_buffer_manager.Shutdown();

      if(!m_registry.Reset(
            error_message))
        {
         return(
            ReportFailure(
               "Reset.Registry",
               error_message,
               GetLastError(),
               true));
        }

      if(!m_buffer_manager.Initialize(
            &m_registry,
            m_config,
            error_message))
        {
         return(
            ReportFailure(
               "Reset.BufferManager",
               error_message,
               GetLastError(),
               true));
        }

      m_statistics.Reset();

      m_statistics.initialization_time =
         SafeCurrentTime();

      m_refresh_cycle =
         0;

      SFTSMarketDataSnapshot market_snapshot =
         m_market_data_engine.Snapshot();

      m_last_observed_bar_time =
         market_snapshot.current_bar_time;

      m_running =
         was_running;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one request and create its native handle.              |
   //+------------------------------------------------------------------+
   bool RegisterIndicator(
      const SFTSIndicatorRequest &request,
      int                        &record_index,
      bool                       &duplicate,
      string                     &error_message)
     {
      record_index =
         -1;

      duplicate =
         false;

      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Indicator Engine is not initialized.";

         return(false);
        }

      m_statistics.registration_attempts++;

      if(!ValidateEngineRequest(
            request,
            error_message))
        {
         m_statistics.failed_registrations++;

         m_statistics.last_failure_time =
            SafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      const bool registered =
         m_registry.Register(
            request,
            record_index,
            duplicate,
            error_message);

      if(!registered)
        {
         m_statistics.failed_registrations++;

         m_statistics.last_failure_time =
            SafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(duplicate)
        {
         m_statistics.duplicate_requests++;

         m_statistics.successful_registrations++;

         m_statistics.last_registration_time =
            SafeCurrentTime();

         m_statistics.last_success_time =
            m_statistics.last_registration_time;

         m_statistics.last_error =
            "";

         return(true);
        }

      if(!CreateRecordHandle(
            record_index,
            error_message))
        {
         m_statistics.failed_registrations++;

         return(
            ReportFailure(
               "RegisterIndicator.CreateHandle",
               error_message,
               GetLastError(),
               true));
        }

      m_statistics.successful_registrations++;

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
   //| Register a new request or return the existing matching record.  |
   //+------------------------------------------------------------------+
   bool EnsureIndicator(
      const SFTSIndicatorRequest &request,
      int                        &record_index,
      string                     &error_message)
     {
      record_index =
         -1;

      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Indicator Engine is not initialized.";

         return(false);
        }

      if(!ValidateEngineRequest(
            request,
            error_message))
         return(false);

      const SFTSIndicatorKey key =
         FTSBuildIndicatorKey(
            request);

      const int existing_index =
         m_registry.Find(
            key);

      if(existing_index >= 0)
        {
         record_index =
            existing_index;

         return(
            EnsureRecordHandle(
               record_index,
               error_message));
        }

      bool duplicate =
         false;

      return(
         RegisterIndicator(
            request,
            record_index,
            duplicate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Refresh one indicator using a newly allocated Engine cycle.     |
   //+------------------------------------------------------------------+
   bool RefreshIndicator(
      const int                   record_index,
      SFTSIndicatorRefreshResult &result,
      string                     &error_message)
     {
      result.Reset();

      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Indicator Engine is not initialized.";

         return(false);
        }

      if(!m_running)
        {
         error_message =
            "Indicator Engine is not running.";

         return(false);
        }

      m_refresh_cycle++;

      const bool refreshed =
         RefreshRecordInternal(
            record_index,
            m_refresh_cycle,
            result,
            error_message);

      m_snapshot.last_refresh_time =
         SafeCurrentTime();

      UpdateSnapshot();

      if(!refreshed)
        {
         PublishEvent(
            "INDICATOR_REFRESH_PENDING_OR_FAILED",
            true,
            record_index,
            error_message);

         return(false);
        }

      PublishEvent(
         "INDICATOR_REFRESHED",
         false,
         record_index,
         StringFormat(
            "Cycle=%I64u Buffers=%d Values=%d ReadinessAttempts=%d CopyRetries=%d",
            result.refresh_cycle,
            result.refreshed_buffers,
            result.copied_values,
            result.readiness_attempts,
            result.copy_retry_events));

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh one indicator within a caller-supplied cycle.           |
   //+------------------------------------------------------------------+
   bool RefreshIndicatorInCycle(
      const int                   record_index,
      const ulong                 refresh_cycle,
      SFTSIndicatorRefreshResult &result,
      string                     &error_message)
     {
      result.Reset();

      error_message = "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Indicator Engine must be initialized and running.";

         return(false);
        }

      if(refresh_cycle == 0)
        {
         error_message =
            "Refresh cycle must be greater than zero.";

         return(false);
        }

      if(refresh_cycle >
         m_refresh_cycle)
        {
         m_refresh_cycle =
            refresh_cycle;
        }

      const bool refreshed =
         RefreshRecordInternal(
            record_index,
            refresh_cycle,
            result,
            error_message);

      m_snapshot.last_refresh_time =
         SafeCurrentTime();

      UpdateSnapshot();

      return(
         refreshed);
     }

   //+------------------------------------------------------------------+
   //| Refresh every registered indicator.                             |
   //+------------------------------------------------------------------+
   bool RefreshAll(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Indicator Engine is not initialized.";

         return(false);
        }

      if(!m_running)
        {
         error_message =
            "Indicator Engine is not running.";

         return(false);
        }

      const ulong start_microseconds =
         GetMicrosecondCount();

      m_refresh_cycle++;

      bool all_succeeded =
         true;

      for(int record_index = 0;
          record_index <
             m_registry.Count();
          record_index++)
        {
         SFTSIndicatorRefreshResult result;
         result.Reset();

         string local_error = "";

         if(!RefreshRecordInternal(
               record_index,
               m_refresh_cycle,
               result,
               local_error))
           {
            all_succeeded =
               false;

            if(StringLen(
                  error_message) == 0)
              {
               error_message =
                  StringFormat(
                     "Indicator record %d refresh failed or remained pending: %s",
                     record_index,
                     local_error);
              }
           }
        }

      m_snapshot.last_refresh_time =
         SafeCurrentTime();

      RecordPerformance(
         "IndicatorEngine.RefreshAll",
         start_microseconds,
         all_succeeded);

      UpdateSnapshot();

      if(all_succeeded)
        {
         PublishEvent(
            "INDICATOR_REFRESH_ALL_COMPLETED",
            false,
            -1,
            StringFormat(
               "Cycle=%I64u Handles=%d ValidBuffers=%d",
               m_refresh_cycle,
               m_snapshot.registered_handles,
               m_snapshot.valid_buffers));
        }
      else
        {
         PublishEvent(
            "INDICATOR_REFRESH_ALL_PARTIAL",
            true,
            -1,
            error_message);
        }

      return(
         all_succeeded);
     }

   //+------------------------------------------------------------------+
   //| Execute the configured automatic refresh policy.                |
   //+------------------------------------------------------------------+
   bool ProcessRefreshPolicy(
      const bool new_tick,
      const bool new_bar,
      string    &error_message)
     {
      error_message = "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Indicator Engine must be initialized and running.";

         return(false);
        }

      switch(m_config.refresh_policy)
        {
         case FTS_INDICATOR_REFRESH_MANUAL:
            return(true);

         case FTS_INDICATOR_REFRESH_ON_DEMAND:
            return(true);

         case FTS_INDICATOR_REFRESH_EVERY_TICK:
           {
            if(!new_tick)
               return(true);

            return(
               RefreshAll(
                  error_message));
           }

         case FTS_INDICATOR_REFRESH_NEW_BAR:
           {
            if(!new_bar)
               return(true);

            return(
               RefreshAll(
                  error_message));
           }
        }

      error_message =
         "Indicator refresh policy is unsupported.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Detect current Market Data state and process refresh policy.    |
   //+------------------------------------------------------------------+
   bool RefreshFromMarketState(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Indicator Engine must be initialized and running.";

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

      const bool new_bar =
         (m_last_observed_bar_time > 0 &&
          market_snapshot.current_bar_time !=
             m_last_observed_bar_time);

      m_last_observed_bar_time =
         market_snapshot.current_bar_time;

      bool new_tick =
         false;

      if(m_runtime_context != NULL)
        {
         SFTSSymbolContext symbol_context =
            m_runtime_context.Symbol();

         new_tick =
            symbol_context.new_tick;
        }

      return(
         ProcessRefreshPolicy(
            new_tick,
            new_bar,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve one cached value by native buffer slot.                |
   //+------------------------------------------------------------------+
   bool GetValueBySlot(
      const int           record_index,
      const int           buffer_slot,
      const int           shift,
      SFTSIndicatorValue &indicator_value,
      string             &error_message)
     {
      indicator_value.Reset();

      error_message = "";

      const ulong start_microseconds =
         GetMicrosecondCount();

      const bool succeeded =
         m_buffer_manager.GetValueBySlot(
            record_index,
            buffer_slot,
            shift,
            m_statistics,
            indicator_value,
            error_message);

      RecordPerformance(
         "IndicatorEngine.CacheRead",
         start_microseconds,
         succeeded);

      return(
         succeeded);
     }

   //+------------------------------------------------------------------+
   //| Retrieve one cached value by logical buffer role.               |
   //+------------------------------------------------------------------+
   bool GetValueByRole(
      const int                            record_index,
      const ENUM_FTS_INDICATOR_BUFFER_ROLE role,
      const int                            shift,
      SFTSIndicatorValue                  &indicator_value,
      string                              &error_message)
     {
      indicator_value.Reset();

      error_message = "";

      const ulong start_microseconds =
         GetMicrosecondCount();

      const bool succeeded =
         m_buffer_manager.GetValueByRole(
            record_index,
            role,
            shift,
            m_statistics,
            indicator_value,
            error_message);

      RecordPerformance(
         "IndicatorEngine.CacheRead",
         start_microseconds,
         succeeded);

      return(
         succeeded);
     }

   //+------------------------------------------------------------------+
   //| Mark all cached values stale.                                   |
   //+------------------------------------------------------------------+
   void MarkAllStale()
     {
      m_buffer_manager.MarkAllStale();

      UpdateSnapshot();
     }

   //+------------------------------------------------------------------+
   //| Return module health.                                           |
   //+------------------------------------------------------------------+
   virtual ENUM_FTS_MODULE_HEALTH HealthCheck(
      string &health_message)
     {
      health_message = "";

      if(!m_initialized)
        {
         health_message =
            "Indicator Engine is not initialized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_registry.IsInitialized() ||
         !m_buffer_manager.IsInitialized())
        {
         health_message =
            "Indicator Engine internal managers are unavailable.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      UpdateSnapshot();

      if(m_snapshot.failed_handles > 0)
        {
         health_message =
            StringFormat(
               "Indicator Engine has %d permanently failed handle(s).",
               m_snapshot.failed_handles);

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_snapshot.stale_handles > 0)
        {
         health_message =
            StringFormat(
               "Indicator Engine has %d stale or calculation-pending handle(s).",
               m_snapshot.stale_handles);

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(m_snapshot.registered_handles > 0 &&
         m_snapshot.valid_buffers <
            m_snapshot.total_buffers)
        {
         health_message =
            StringFormat(
               "Indicator Engine has incomplete buffer caches: valid=%d total=%d.",
               m_snapshot.valid_buffers,
               m_snapshot.total_buffers);

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      health_message =
         "Indicator Engine is healthy.";

      return(
         FTS_MODULE_HEALTH_HEALTHY);
     }

   //+------------------------------------------------------------------+
   //| Return public snapshot.                                         |
   //+------------------------------------------------------------------+
   SFTSIndicatorEngineSnapshot Snapshot()
     {
      UpdateSnapshot();

      return(
         m_snapshot);
     }

   //+------------------------------------------------------------------+
   //| Return Engine statistics.                                       |
   //+------------------------------------------------------------------+
   SFTSIndicatorEngineStatistics Statistics()
     {
      return(
         m_statistics);
     }

   //+------------------------------------------------------------------+
   //| Return current configuration copy.                              |
   //+------------------------------------------------------------------+
   SFTSIndicatorEngineConfig Configuration()
     {
      return(
         m_config);
     }

   //+------------------------------------------------------------------+
   //| Return number of registered indicators.                         |
   //+------------------------------------------------------------------+
   int IndicatorCount()
     {
      return(
         m_registry.Count());
     }

   //+------------------------------------------------------------------+
   //| Return current Engine refresh cycle.                            |
   //+------------------------------------------------------------------+
   ulong RefreshCycle()
     {
      return(
         m_refresh_cycle);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(
         m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return running state.                                           |
   //+------------------------------------------------------------------+
   bool IsRunning()
     {
      return(
         m_running);
     }

   //+------------------------------------------------------------------+
   //| Return structural validity.                                     |
   //+------------------------------------------------------------------+
   bool IsValid()
     {
      UpdateSnapshot();

      return(
         m_snapshot.valid);
     }

   //+------------------------------------------------------------------+
   //| Return concise Engine summary.                                  |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      UpdateSnapshot();

      return(
         StringFormat(
            "registered=%d ready=%d stale=%d failed=%d buffers=%d valid_buffers=%d cycle=%I64u initialized=%s running=%s valid=%s",
            m_snapshot.registered_handles,
            m_snapshot.ready_handles,
            m_snapshot.stale_handles,
            m_snapshot.failed_handles,
            m_snapshot.total_buffers,
            m_snapshot.valid_buffers,
            m_snapshot.refresh_cycle,
            m_snapshot.initialized ?
               "true" : "false",
            m_snapshot.running ?
               "true" : "false",
            m_snapshot.valid ?
               "true" : "false"));
     }

   //+------------------------------------------------------------------+
   //| Return detailed Engine statistics.                              |
   //+------------------------------------------------------------------+
   string StatisticsText()
     {
      return(
         StringFormat(
            "registration_attempts=%I64u registration_success=%I64u registration_failure=%I64u registration_rate=%.2f%% duplicates=%I64u "
            "handle_attempts=%I64u handle_success=%I64u handle_failure=%I64u handle_rate=%.2f%% recreations=%I64u releases=%I64u "
            "refresh_attempts=%I64u refresh_success=%I64u refresh_failure=%I64u refresh_rate=%.2f%% "
            "buffer_attempts=%I64u buffer_success=%I64u buffer_failure=%I64u "
            "cache_reads=%I64u cache_success=%I64u cache_failure=%I64u cache_rate=%.2f%% "
            "invalid_values=%I64u empty_values=%I64u insufficient=%I64u "
            "readiness_polls=%I64u readiness_retries=%I64u readiness_retry_success=%I64u readiness_timeouts=%I64u transient_bars_errors=%I64u "
            "copy_retries=%I64u copy_retry_success=%I64u copy_retry_exhaustions=%I64u "
            "refresh_events=%I64u health_events=%I64u publication_failures=%I64u last_error=%s",
            m_statistics.registration_attempts,
            m_statistics.successful_registrations,
            m_statistics.failed_registrations,
            m_statistics.RegistrationSuccessRatePercent(),
            m_statistics.duplicate_requests,
            m_statistics.handle_creation_attempts,
            m_statistics.successful_handle_creations,
            m_statistics.failed_handle_creations,
            m_statistics.HandleCreationSuccessRatePercent(),
            m_statistics.handle_recreations,
            m_statistics.handle_releases,
            m_statistics.refresh_attempts,
            m_statistics.successful_refreshes,
            m_statistics.failed_refreshes,
            m_statistics.RefreshSuccessRatePercent(),
            m_statistics.buffer_copy_attempts,
            m_statistics.successful_buffer_copies,
            m_statistics.failed_buffer_copies,
            m_statistics.cache_reads,
            m_statistics.successful_cache_reads,
            m_statistics.failed_cache_reads,
            m_statistics.CacheReadSuccessRatePercent(),
            m_statistics.invalid_values,
            m_statistics.empty_values,
            m_statistics.insufficient_calculation_events,
            m_statistics.readiness_poll_attempts,
            m_statistics.readiness_retry_events,
            m_statistics.readiness_success_after_retry,
            m_statistics.readiness_timeouts,
            m_statistics.transient_bars_calculated_errors,
            m_statistics.copy_retry_events,
            m_statistics.copy_success_after_retry,
            m_statistics.copy_retry_exhaustions,
            m_statistics.published_refresh_events,
            m_statistics.published_health_warnings,
            m_statistics.publication_failures,
            m_statistics.last_error));
     }
  };
  
  //+------------------------------------------------------------------+
//| Compound ADX result.                                              |
//+------------------------------------------------------------------+
struct SFTSADXValues
  {
   SFTSIndicatorValue main;
   SFTSIndicatorValue plus_di;
   SFTSIndicatorValue minus_di;

   bool               valid;

   void Reset()
     {
      main.Reset();
      plus_di.Reset();
      minus_di.Reset();

      valid = false;
     }
  };

//+------------------------------------------------------------------+
//| Compound two-line indicator result.                              |
//+------------------------------------------------------------------+
struct SFTSTwoLineIndicatorValues
  {
   SFTSIndicatorValue main;
   SFTSIndicatorValue signal;

   bool               valid;

   void Reset()
     {
      main.Reset();
      signal.Reset();

      valid = false;
     }
  };

//+------------------------------------------------------------------+
//| Bollinger Bands result.                                          |
//+------------------------------------------------------------------+
struct SFTSBandsValues
  {
   SFTSIndicatorValue middle;
   SFTSIndicatorValue upper;
   SFTSIndicatorValue lower;

   bool               valid;

   void Reset()
     {
      middle.Reset();
      upper.Reset();
      lower.Reset();

      valid = false;
     }
  };

//+------------------------------------------------------------------+
//| Envelopes result.                                                |
//+------------------------------------------------------------------+
struct SFTSEnvelopesValues
  {
   SFTSIndicatorValue upper;
   SFTSIndicatorValue lower;

   bool               valid;

   void Reset()
     {
      upper.Reset();
      lower.Reset();

      valid = false;
     }
  };

//+------------------------------------------------------------------+
//| Ichimoku result.                                                 |
//+------------------------------------------------------------------+
struct SFTSIchimokuValues
  {
   SFTSIndicatorValue tenkan;
   SFTSIndicatorValue kijun;
   SFTSIndicatorValue senkou_a;
   SFTSIndicatorValue senkou_b;
   SFTSIndicatorValue chikou;

   bool               valid;

   void Reset()
     {
      tenkan.Reset();
      kijun.Reset();
      senkou_a.Reset();
      senkou_b.Reset();
      chikou.Reset();

      valid = false;
     }
  };

//+------------------------------------------------------------------+
//| Fractals result.                                                 |
//+------------------------------------------------------------------+
struct SFTSFractalValues
  {
   SFTSIndicatorValue upper;
   SFTSIndicatorValue lower;

   bool upper_available;
   bool lower_available;
   bool valid;

   void Reset()
     {
      upper.Reset();
      lower.Reset();

      upper_available = false;
      lower_available = false;
      valid           = false;
     }
  };

//+------------------------------------------------------------------+
//| Alligator result.                                                |
//+------------------------------------------------------------------+
struct SFTSAlligatorValues
  {
   SFTSIndicatorValue jaw;
   SFTSIndicatorValue teeth;
   SFTSIndicatorValue lips;

   bool               valid;

   void Reset()
     {
      jaw.Reset();
      teeth.Reset();
      lips.Reset();

      valid = false;
     }
  };

//+------------------------------------------------------------------+
//| Initialize common indicator request fields.                      |
//+------------------------------------------------------------------+
void FTSInitializeIndicatorRequest(
   SFTSIndicatorRequest          &request,
   const ENUM_FTS_INDICATOR_TYPE type,
   const string                  symbol,
   const ENUM_TIMEFRAMES         timeframe,
   const int                     cache_values)
  {
   request.Reset();

   request.type =
      type;

   request.symbol =
      symbol;

   request.timeframe =
      timeframe;

   request.cache_values =
      cache_values;

   request.requested_buffers =
      FTSExpectedIndicatorBufferCount(
         type);
  }

//+------------------------------------------------------------------+
//| Build Moving Average request.                                    |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildMARequest(
   const string             symbol,
   const ENUM_TIMEFRAMES    timeframe,
   const int                period,
   const int                ma_shift,
   const ENUM_MA_METHOD     method,
   const ENUM_APPLIED_PRICE applied_price,
   const int                cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_MA,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      period;

   request.parameters.shift =
      ma_shift;

   request.parameters.ma_method =
      method;

   request.parameters.applied_price =
      applied_price;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build ATR request.                                               |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildATRRequest(
   const string          symbol,
   const ENUM_TIMEFRAMES timeframe,
   const int             period,
   const int             cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_ATR,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      period;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build RSI request.                                               |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildRSIRequest(
   const string             symbol,
   const ENUM_TIMEFRAMES    timeframe,
   const int                period,
   const ENUM_APPLIED_PRICE applied_price,
   const int                cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_RSI,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      period;

   request.parameters.applied_price =
      applied_price;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build ADX request.                                               |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildADXRequest(
   const string          symbol,
   const ENUM_TIMEFRAMES timeframe,
   const int             period,
   const int             cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_ADX,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      period;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build MACD request.                                              |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildMACDRequest(
   const string             symbol,
   const ENUM_TIMEFRAMES    timeframe,
   const int                fast_period,
   const int                slow_period,
   const int                signal_period,
   const ENUM_APPLIED_PRICE applied_price,
   const int                cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_MACD,
      symbol,
      timeframe,
      cache_values);

   request.parameters.fast_period =
      fast_period;

   request.parameters.slow_period =
      slow_period;

   request.parameters.signal_period =
      signal_period;

   request.parameters.applied_price =
      applied_price;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Stochastic request.                                        |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildStochasticRequest(
   const string          symbol,
   const ENUM_TIMEFRAMES timeframe,
   const int             k_period,
   const int             d_period,
   const int             slowing,
   const ENUM_MA_METHOD  method,
   const ENUM_STO_PRICE  price_field,
   const int             cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_STOCHASTIC,
      symbol,
      timeframe,
      cache_values);

   request.parameters.fast_period =
      k_period;

   request.parameters.slow_period =
      d_period;

   request.parameters.slowing =
      slowing;

   request.parameters.ma_method =
      method;

   request.parameters.stochastic_price_field =
      price_field;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build CCI request.                                               |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildCCIRequest(
   const string             symbol,
   const ENUM_TIMEFRAMES    timeframe,
   const int                period,
   const ENUM_APPLIED_PRICE applied_price,
   const int                cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_CCI,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      period;

   request.parameters.applied_price =
      applied_price;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Momentum request.                                          |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildMomentumRequest(
   const string             symbol,
   const ENUM_TIMEFRAMES    timeframe,
   const int                period,
   const ENUM_APPLIED_PRICE applied_price,
   const int                cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_MOMENTUM,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      period;

   request.parameters.applied_price =
      applied_price;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Williams Percent Range request.                            |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildWPRRequest(
   const string          symbol,
   const ENUM_TIMEFRAMES timeframe,
   const int             period,
   const int             cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_WPR,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      period;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Money Flow Index request.                                  |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildMFIRequest(
   const string              symbol,
   const ENUM_TIMEFRAMES     timeframe,
   const int                 period,
   const ENUM_APPLIED_VOLUME volume_type,
   const int                 cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_MFI,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      period;

   request.parameters.applied_volume =
      volume_type;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build On Balance Volume request.                                 |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildOBVRequest(
   const string              symbol,
   const ENUM_TIMEFRAMES     timeframe,
   const ENUM_APPLIED_VOLUME volume_type,
   const int                 cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_OBV,
      symbol,
      timeframe,
      cache_values);

   request.parameters.applied_volume =
      volume_type;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Standard Deviation request.                                |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildStdDevRequest(
   const string             symbol,
   const ENUM_TIMEFRAMES    timeframe,
   const int                period,
   const int                ma_shift,
   const ENUM_MA_METHOD     method,
   const ENUM_APPLIED_PRICE applied_price,
   const int                cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_STDDEV,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      period;

   request.parameters.shift =
      ma_shift;

   request.parameters.ma_method =
      method;

   request.parameters.applied_price =
      applied_price;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Bollinger Bands request.                                   |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildBandsRequest(
   const string             symbol,
   const ENUM_TIMEFRAMES    timeframe,
   const int                period,
   const int                bands_shift,
   const double             deviation,
   const ENUM_APPLIED_PRICE applied_price,
   const int                cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_BANDS,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      period;

   request.parameters.shift =
      bands_shift;

   request.parameters.deviation =
      deviation;

   request.parameters.applied_price =
      applied_price;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Envelopes request.                                         |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildEnvelopesRequest(
   const string             symbol,
   const ENUM_TIMEFRAMES    timeframe,
   const int                period,
   const int                ma_shift,
   const ENUM_MA_METHOD     method,
   const ENUM_APPLIED_PRICE applied_price,
   const double             deviation,
   const int                cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_ENVELOPES,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      period;

   request.parameters.shift =
      ma_shift;

   request.parameters.ma_method =
      method;

   request.parameters.applied_price =
      applied_price;

   request.parameters.deviation =
      deviation;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Ichimoku request.                                          |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildIchimokuRequest(
   const string          symbol,
   const ENUM_TIMEFRAMES timeframe,
   const int             tenkan_period,
   const int             kijun_period,
   const int             senkou_b_period,
   const int             cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_ICHIMOKU,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      tenkan_period;

   request.parameters.period_2 =
      kijun_period;

   request.parameters.period_3 =
      senkou_b_period;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Fractals request.                                          |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildFractalsRequest(
   const string          symbol,
   const ENUM_TIMEFRAMES timeframe,
   const int             cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_FRACTALS,
      symbol,
      timeframe,
      cache_values);

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Alligator request.                                         |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildAlligatorRequest(
   const string             symbol,
   const ENUM_TIMEFRAMES    timeframe,
   const int                jaw_period,
   const int                jaw_shift,
   const int                teeth_period,
   const int                teeth_shift,
   const int                lips_period,
   const int                lips_shift,
   const ENUM_MA_METHOD     method,
   const ENUM_APPLIED_PRICE applied_price,
   const int                cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_ALLIGATOR,
      symbol,
      timeframe,
      cache_values);

   request.parameters.period =
      jaw_period;

   request.parameters.shift =
      jaw_shift;

   request.parameters.period_2 =
      teeth_period;

   request.parameters.shift_2 =
      teeth_shift;

   request.parameters.period_3 =
      lips_period;

   request.parameters.shift_3 =
      lips_shift;

   request.parameters.ma_method =
      method;

   request.parameters.applied_price =
      applied_price;

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Awesome Oscillator request.                                |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildAORequest(
   const string          symbol,
   const ENUM_TIMEFRAMES timeframe,
   const int             cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_AO,
      symbol,
      timeframe,
      cache_values);

   return(request);
  }

//+------------------------------------------------------------------+
//| Build Accelerator Oscillator request.                            |
//+------------------------------------------------------------------+
SFTSIndicatorRequest FTSBuildACRequest(
   const string          symbol,
   const ENUM_TIMEFRAMES timeframe,
   const int             cache_values)
  {
   SFTSIndicatorRequest request;

   FTSInitializeIndicatorRequest(
      request,
      FTS_INDICATOR_AC,
      symbol,
      timeframe,
      cache_values);

   return(request);
  }

//+------------------------------------------------------------------+
//| Typed facade over CFTSIndicatorEngine.                            |
//+------------------------------------------------------------------+
class CFTSTypedIndicatorFacade
  {
private:
   CFTSIndicatorEngine *m_engine;

   bool                 m_initialized;

   //+------------------------------------------------------------------+
   //| Validate facade and Engine state.                               |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Typed Indicator facade is not initialized.";

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Indicator Engine is not initialized.";

         return(false);
        }

      if(!m_engine.IsRunning())
        {
         error_message =
            "Indicator Engine is not running.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Ensure registration and optionally refresh the record.          |
   //+------------------------------------------------------------------+
   bool PrepareIndicator(
      const SFTSIndicatorRequest &request,
      const bool                  refresh,
      int                        &record_index,
      string                     &error_message)
     {
      record_index =
         -1;

      error_message = "";

      if(!ValidateState(
            error_message))
         return(false);

      if(!m_engine.EnsureIndicator(
            request,
            record_index,
            error_message))
         return(false);

      if(!refresh)
         return(true);

      SFTSIndicatorRefreshResult refresh_result;
      refresh_result.Reset();

      if(!m_engine.RefreshIndicator(
            record_index,
            refresh_result,
            error_message))
        {
         if(StringLen(error_message) == 0)
           {
            error_message =
               refresh_result.error_message;
           }

         return(false);
        }

      if(!refresh_result.succeeded)
        {
         error_message =
            StringFormat(
               "Indicator refresh did not complete successfully for record %d.",
               record_index);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Prepare and retrieve one MAIN-buffer value.                     |
   //+------------------------------------------------------------------+
   bool GetSingleBufferValue(
      const SFTSIndicatorRequest &request,
      const int                   shift,
      const bool                  refresh,
      SFTSIndicatorValue         &value,
      string                     &error_message)
     {
      value.Reset();

      error_message = "";

      if(shift < 0)
        {
         error_message =
            "Indicator shift cannot be negative.";

         return(false);
        }

      int record_index =
         -1;

      if(!PrepareIndicator(
            request,
            refresh,
            record_index,
            error_message))
         return(false);

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_MAIN,
            shift,
            value,
            error_message))
        {
         value.Reset();

         return(false);
        }

      return(true);
     }

public:
                     CFTSTypedIndicatorFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize with externally owned Indicator Engine.              |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSIndicatorEngine *engine,
      string              &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Typed Indicator facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Indicator Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Indicator Engine must be initialized before the typed facade.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detach without shutting down the Engine.                        |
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
   //| Retrieve Moving Average.                                        |
   //+------------------------------------------------------------------+
   bool GetMA(
      const string             symbol,
      const ENUM_TIMEFRAMES    timeframe,
      const int                period,
      const int                ma_shift,
      const ENUM_MA_METHOD     method,
      const ENUM_APPLIED_PRICE applied_price,
      const int                cache_values,
      const int                shift,
      const bool               refresh,
      SFTSIndicatorValue      &value,
      string                  &error_message)
     {
      const SFTSIndicatorRequest request =
         FTSBuildMARequest(
            symbol,
            timeframe,
            period,
            ma_shift,
            method,
            applied_price,
            cache_values);

      return(
         GetSingleBufferValue(
            request,
            shift,
            refresh,
            value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve ATR.                                                   |
   //+------------------------------------------------------------------+
   bool GetATR(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             period,
      const int             cache_values,
      const int             shift,
      const bool            refresh,
      SFTSIndicatorValue   &value,
      string               &error_message)
     {
      const SFTSIndicatorRequest request =
         FTSBuildATRRequest(
            symbol,
            timeframe,
            period,
            cache_values);

      return(
         GetSingleBufferValue(
            request,
            shift,
            refresh,
            value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve RSI.                                                   |
   //+------------------------------------------------------------------+
   bool GetRSI(
      const string             symbol,
      const ENUM_TIMEFRAMES    timeframe,
      const int                period,
      const ENUM_APPLIED_PRICE applied_price,
      const int                cache_values,
      const int                shift,
      const bool               refresh,
      SFTSIndicatorValue      &value,
      string                  &error_message)
     {
      const SFTSIndicatorRequest request =
         FTSBuildRSIRequest(
            symbol,
            timeframe,
            period,
            applied_price,
            cache_values);

      return(
         GetSingleBufferValue(
            request,
            shift,
            refresh,
            value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve ADX, +DI and -DI.                                      |
   //+------------------------------------------------------------------+
   bool GetADX(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             period,
      const int             cache_values,
      const int             shift,
      const bool            refresh,
      SFTSADXValues        &values,
      string               &error_message)
     {
      values.Reset();

      error_message = "";

      if(shift < 0)
        {
         error_message =
            "Indicator shift cannot be negative.";

         return(false);
        }

      const SFTSIndicatorRequest request =
         FTSBuildADXRequest(
            symbol,
            timeframe,
            period,
            cache_values);

      int record_index =
         -1;

      if(!PrepareIndicator(
            request,
            refresh,
            record_index,
            error_message))
         return(false);

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_MAIN,
            shift,
            values.main,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_PLUS_DI,
            shift,
            values.plus_di,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_MINUS_DI,
            shift,
            values.minus_di,
            error_message))
        {
         values.Reset();

         return(false);
        }

      values.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve MACD main and signal.                                  |
   //+------------------------------------------------------------------+
   bool GetMACD(
      const string                symbol,
      const ENUM_TIMEFRAMES       timeframe,
      const int                   fast_period,
      const int                   slow_period,
      const int                   signal_period,
      const ENUM_APPLIED_PRICE    applied_price,
      const int                   cache_values,
      const int                   shift,
      const bool                  refresh,
      SFTSTwoLineIndicatorValues &values,
      string                     &error_message)
     {
      values.Reset();

      error_message = "";

      if(shift < 0)
        {
         error_message =
            "Indicator shift cannot be negative.";

         return(false);
        }

      const SFTSIndicatorRequest request =
         FTSBuildMACDRequest(
            symbol,
            timeframe,
            fast_period,
            slow_period,
            signal_period,
            applied_price,
            cache_values);

      int record_index =
         -1;

      if(!PrepareIndicator(
            request,
            refresh,
            record_index,
            error_message))
         return(false);

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_MAIN,
            shift,
            values.main,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_SIGNAL,
            shift,
            values.signal,
            error_message))
        {
         values.Reset();

         return(false);
        }

      values.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve Stochastic main and signal.                            |
   //+------------------------------------------------------------------+
   bool GetStochastic(
      const string                symbol,
      const ENUM_TIMEFRAMES       timeframe,
      const int                   k_period,
      const int                   d_period,
      const int                   slowing,
      const ENUM_MA_METHOD        method,
      const ENUM_STO_PRICE        price_field,
      const int                   cache_values,
      const int                   shift,
      const bool                  refresh,
      SFTSTwoLineIndicatorValues &values,
      string                     &error_message)
     {
      values.Reset();

      error_message = "";

      if(shift < 0)
        {
         error_message =
            "Indicator shift cannot be negative.";

         return(false);
        }

      const SFTSIndicatorRequest request =
         FTSBuildStochasticRequest(
            symbol,
            timeframe,
            k_period,
            d_period,
            slowing,
            method,
            price_field,
            cache_values);

      int record_index =
         -1;

      if(!PrepareIndicator(
            request,
            refresh,
            record_index,
            error_message))
         return(false);

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_MAIN,
            shift,
            values.main,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_SIGNAL,
            shift,
            values.signal,
            error_message))
        {
         values.Reset();

         return(false);
        }

      values.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve CCI.                                                   |
   //+------------------------------------------------------------------+
   bool GetCCI(
      const string             symbol,
      const ENUM_TIMEFRAMES    timeframe,
      const int                period,
      const ENUM_APPLIED_PRICE applied_price,
      const int                cache_values,
      const int                shift,
      const bool               refresh,
      SFTSIndicatorValue      &value,
      string                  &error_message)
     {
      const SFTSIndicatorRequest request =
         FTSBuildCCIRequest(
            symbol,
            timeframe,
            period,
            applied_price,
            cache_values);

      return(
         GetSingleBufferValue(
            request,
            shift,
            refresh,
            value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve Momentum.                                              |
   //+------------------------------------------------------------------+
   bool GetMomentum(
      const string             symbol,
      const ENUM_TIMEFRAMES    timeframe,
      const int                period,
      const ENUM_APPLIED_PRICE applied_price,
      const int                cache_values,
      const int                shift,
      const bool               refresh,
      SFTSIndicatorValue      &value,
      string                  &error_message)
     {
      const SFTSIndicatorRequest request =
         FTSBuildMomentumRequest(
            symbol,
            timeframe,
            period,
            applied_price,
            cache_values);

      return(
         GetSingleBufferValue(
            request,
            shift,
            refresh,
            value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve Williams Percent Range.                               |
   //+------------------------------------------------------------------+
   bool GetWPR(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             period,
      const int             cache_values,
      const int             shift,
      const bool            refresh,
      SFTSIndicatorValue   &value,
      string               &error_message)
     {
      const SFTSIndicatorRequest request =
         FTSBuildWPRRequest(
            symbol,
            timeframe,
            period,
            cache_values);

      return(
         GetSingleBufferValue(
            request,
            shift,
            refresh,
            value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve Money Flow Index.                                      |
   //+------------------------------------------------------------------+
   bool GetMFI(
      const string              symbol,
      const ENUM_TIMEFRAMES     timeframe,
      const int                 period,
      const ENUM_APPLIED_VOLUME volume_type,
      const int                 cache_values,
      const int                 shift,
      const bool                refresh,
      SFTSIndicatorValue       &value,
      string                   &error_message)
     {
      const SFTSIndicatorRequest request =
         FTSBuildMFIRequest(
            symbol,
            timeframe,
            period,
            volume_type,
            cache_values);

      return(
         GetSingleBufferValue(
            request,
            shift,
            refresh,
            value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve On Balance Volume.                                     |
   //+------------------------------------------------------------------+
   bool GetOBV(
      const string              symbol,
      const ENUM_TIMEFRAMES     timeframe,
      const ENUM_APPLIED_VOLUME volume_type,
      const int                 cache_values,
      const int                 shift,
      const bool                refresh,
      SFTSIndicatorValue       &value,
      string                   &error_message)
     {
      const SFTSIndicatorRequest request =
         FTSBuildOBVRequest(
            symbol,
            timeframe,
            volume_type,
            cache_values);

      return(
         GetSingleBufferValue(
            request,
            shift,
            refresh,
            value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve Standard Deviation.                                    |
   //+------------------------------------------------------------------+
   bool GetStdDev(
      const string             symbol,
      const ENUM_TIMEFRAMES    timeframe,
      const int                period,
      const int                ma_shift,
      const ENUM_MA_METHOD     method,
      const ENUM_APPLIED_PRICE applied_price,
      const int                cache_values,
      const int                shift,
      const bool               refresh,
      SFTSIndicatorValue      &value,
      string                  &error_message)
     {
      const SFTSIndicatorRequest request =
         FTSBuildStdDevRequest(
            symbol,
            timeframe,
            period,
            ma_shift,
            method,
            applied_price,
            cache_values);

      return(
         GetSingleBufferValue(
            request,
            shift,
            refresh,
            value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve Bollinger Bands.                                       |
   //+------------------------------------------------------------------+
   bool GetBands(
      const string             symbol,
      const ENUM_TIMEFRAMES    timeframe,
      const int                period,
      const int                bands_shift,
      const double             deviation,
      const ENUM_APPLIED_PRICE applied_price,
      const int                cache_values,
      const int                shift,
      const bool               refresh,
      SFTSBandsValues         &values,
      string                  &error_message)
     {
      values.Reset();

      error_message = "";

      if(shift < 0)
        {
         error_message =
            "Indicator shift cannot be negative.";

         return(false);
        }

      const SFTSIndicatorRequest request =
         FTSBuildBandsRequest(
            symbol,
            timeframe,
            period,
            bands_shift,
            deviation,
            applied_price,
            cache_values);

      int record_index =
         -1;

      if(!PrepareIndicator(
            request,
            refresh,
            record_index,
            error_message))
         return(false);

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_MIDDLE,
            shift,
            values.middle,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_UPPER,
            shift,
            values.upper,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_LOWER,
            shift,
            values.lower,
            error_message))
        {
         values.Reset();

         return(false);
        }

      values.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve Envelopes.                                             |
   //+------------------------------------------------------------------+
   bool GetEnvelopes(
      const string             symbol,
      const ENUM_TIMEFRAMES    timeframe,
      const int                period,
      const int                ma_shift,
      const ENUM_MA_METHOD     method,
      const ENUM_APPLIED_PRICE applied_price,
      const double             deviation,
      const int                cache_values,
      const int                shift,
      const bool               refresh,
      SFTSEnvelopesValues     &values,
      string                  &error_message)
     {
      values.Reset();

      error_message = "";

      if(shift < 0)
        {
         error_message =
            "Indicator shift cannot be negative.";

         return(false);
        }

      const SFTSIndicatorRequest request =
         FTSBuildEnvelopesRequest(
            symbol,
            timeframe,
            period,
            ma_shift,
            method,
            applied_price,
            deviation,
            cache_values);

      int record_index =
         -1;

      if(!PrepareIndicator(
            request,
            refresh,
            record_index,
            error_message))
         return(false);

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_UPPER,
            shift,
            values.upper,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_LOWER,
            shift,
            values.lower,
            error_message))
        {
         values.Reset();

         return(false);
        }

      values.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve Ichimoku buffers.                                      |
   //+------------------------------------------------------------------+
   bool GetIchimoku(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             tenkan_period,
      const int             kijun_period,
      const int             senkou_b_period,
      const int             cache_values,
      const int             shift,
      const bool            refresh,
      SFTSIchimokuValues   &values,
      string               &error_message)
     {
      values.Reset();

      error_message = "";

      if(shift < 0)
        {
         error_message =
            "Indicator shift cannot be negative.";

         return(false);
        }

      const SFTSIndicatorRequest request =
         FTSBuildIchimokuRequest(
            symbol,
            timeframe,
            tenkan_period,
            kijun_period,
            senkou_b_period,
            cache_values);

      int record_index =
         -1;

      if(!PrepareIndicator(
            request,
            refresh,
            record_index,
            error_message))
         return(false);

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_TENKAN,
            shift,
            values.tenkan,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_KIJUN,
            shift,
            values.kijun,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_SENKOU_A,
            shift,
            values.senkou_a,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_SENKOU_B,
            shift,
            values.senkou_b,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_CHIKOU,
            shift,
            values.chikou,
            error_message))
        {
         values.Reset();

         return(false);
        }

      values.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve Fractal buffers.                                       |
   //| At least one side must exist at the requested shift.            |
   //+------------------------------------------------------------------+
   bool GetFractals(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             cache_values,
      const int             shift,
      const bool            refresh,
      SFTSFractalValues    &values,
      string               &error_message)
     {
      values.Reset();

      error_message = "";

      if(shift < 0)
        {
         error_message =
            "Indicator shift cannot be negative.";

         return(false);
        }

      const SFTSIndicatorRequest request =
         FTSBuildFractalsRequest(
            symbol,
            timeframe,
            cache_values);

      int record_index =
         -1;

      if(!PrepareIndicator(
            request,
            refresh,
            record_index,
            error_message))
         return(false);

      string upper_error = "";
      string lower_error = "";

      values.upper_available =
         m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_UPPER_FRACTAL,
            shift,
            values.upper,
            upper_error);

      values.lower_available =
         m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_LOWER_FRACTAL,
            shift,
            values.lower,
            lower_error);

      values.valid =
         values.upper_available ||
         values.lower_available;

      if(!values.valid)
        {
         values.Reset();

         error_message =
            StringFormat(
               "No Fractal value exists at shift %d. Upper=%s Lower=%s",
               shift,
               upper_error,
               lower_error);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve Alligator lines.                                       |
   //+------------------------------------------------------------------+
   bool GetAlligator(
      const string             symbol,
      const ENUM_TIMEFRAMES    timeframe,
      const int                jaw_period,
      const int                jaw_shift,
      const int                teeth_period,
      const int                teeth_shift,
      const int                lips_period,
      const int                lips_shift,
      const ENUM_MA_METHOD     method,
      const ENUM_APPLIED_PRICE applied_price,
      const int                cache_values,
      const int                shift,
      const bool               refresh,
      SFTSAlligatorValues     &values,
      string                  &error_message)
     {
      values.Reset();

      error_message = "";

      if(shift < 0)
        {
         error_message =
            "Indicator shift cannot be negative.";

         return(false);
        }

      const SFTSIndicatorRequest request =
         FTSBuildAlligatorRequest(
            symbol,
            timeframe,
            jaw_period,
            jaw_shift,
            teeth_period,
            teeth_shift,
            lips_period,
            lips_shift,
            method,
            applied_price,
            cache_values);

      int record_index =
         -1;

      if(!PrepareIndicator(
            request,
            refresh,
            record_index,
            error_message))
         return(false);

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_GATOR_JAW,
            shift,
            values.jaw,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_GATOR_TEETH,
            shift,
            values.teeth,
            error_message))
        {
         values.Reset();

         return(false);
        }

      if(!m_engine.GetValueByRole(
            record_index,
            FTS_BUFFER_ROLE_GATOR_LIPS,
            shift,
            values.lips,
            error_message))
        {
         values.Reset();

         return(false);
        }

      values.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve Awesome Oscillator.                                    |
   //+------------------------------------------------------------------+
   bool GetAO(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             cache_values,
      const int             shift,
      const bool            refresh,
      SFTSIndicatorValue   &value,
      string               &error_message)
     {
      const SFTSIndicatorRequest request =
         FTSBuildAORequest(
            symbol,
            timeframe,
            cache_values);

      return(
         GetSingleBufferValue(
            request,
            shift,
            refresh,
            value,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Retrieve Accelerator Oscillator.                                |
   //+------------------------------------------------------------------+
   bool GetAC(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const int             cache_values,
      const int             shift,
      const bool            refresh,
      SFTSIndicatorValue   &value,
      string               &error_message)
     {
      const SFTSIndicatorRequest request =
         FTSBuildACRequest(
            symbol,
            timeframe,
            cache_values);

      return(
         GetSingleBufferValue(
            request,
            shift,
            refresh,
            value,
            error_message));
     }
  };
  
  //+------------------------------------------------------------------+
//| Public cached indicator-value range.                             |
//+------------------------------------------------------------------+
struct SFTSIndicatorValueRange
  {
   SFTSIndicatorValue values[];

   int                 start_shift;
   int                 requested_count;
   int                 value_count;

   bool                all_fresh;
   bool                valid;

   string              error_message;

   //+------------------------------------------------------------------+
   //| Reset complete range.                                           |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(values);

      start_shift =
         -1;

      requested_count =
         0;

      value_count =
         0;

      all_fresh =
         false;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one range index is available.                    |
   //+------------------------------------------------------------------+
   bool HasValue(
      const int index) const
     {
      return(
         valid &&
         index >= 0 &&
         index < value_count &&
         index < ArraySize(values));
     }
  };

//+------------------------------------------------------------------+
//| Public Indicator Engine diagnostic report.                       |
//+------------------------------------------------------------------+
struct SFTSIndicatorDiagnosticReport
  {
   SFTSIndicatorEngineSnapshot   snapshot;
   SFTSIndicatorEngineStatistics statistics;
   SFTSIndicatorEngineConfig     configuration;

   ENUM_FTS_MODULE_HEALTH        module_health;

   string                        health_message;
   string                        summary_text;
   string                        statistics_text;
   string                        configuration_text;

   bool                          accounting_consistent;
   bool                          retry_accounting_consistent;
   bool                          operational;
   bool                          valid;

   //+------------------------------------------------------------------+
   //| Reset complete report.                                          |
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

      accounting_consistent =
         false;

      retry_accounting_consistent =
         false;

      operational =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Convert indicator buffer role to readable text.                  |
//+------------------------------------------------------------------+
string FTSIndicatorBufferRoleToString(
   const ENUM_FTS_INDICATOR_BUFFER_ROLE role)
  {
   switch(role)
     {
      case FTS_BUFFER_ROLE_NONE:
         return("NONE");

      case FTS_BUFFER_ROLE_MAIN:
         return("MAIN");

      case FTS_BUFFER_ROLE_SIGNAL:
         return("SIGNAL");

      case FTS_BUFFER_ROLE_PLUS_DI:
         return("PLUS_DI");

      case FTS_BUFFER_ROLE_MINUS_DI:
         return("MINUS_DI");

      case FTS_BUFFER_ROLE_UPPER:
         return("UPPER");

      case FTS_BUFFER_ROLE_MIDDLE:
         return("MIDDLE");

      case FTS_BUFFER_ROLE_LOWER:
         return("LOWER");

      case FTS_BUFFER_ROLE_TENKAN:
         return("TENKAN");

      case FTS_BUFFER_ROLE_KIJUN:
         return("KIJUN");

      case FTS_BUFFER_ROLE_SENKOU_A:
         return("SENKOU_A");

      case FTS_BUFFER_ROLE_SENKOU_B:
         return("SENKOU_B");

      case FTS_BUFFER_ROLE_CHIKOU:
         return("CHIKOU");

      case FTS_BUFFER_ROLE_UPPER_FRACTAL:
         return("UPPER_FRACTAL");

      case FTS_BUFFER_ROLE_LOWER_FRACTAL:
         return("LOWER_FRACTAL");

      case FTS_BUFFER_ROLE_GATOR_JAW:
         return("GATOR_JAW");

      case FTS_BUFFER_ROLE_GATOR_TEETH:
         return("GATOR_TEETH");

      case FTS_BUFFER_ROLE_GATOR_LIPS:
         return("GATOR_LIPS");

      case FTS_BUFFER_ROLE_CUSTOM_1:
         return("CUSTOM_1");

      case FTS_BUFFER_ROLE_CUSTOM_2:
         return("CUSTOM_2");

      case FTS_BUFFER_ROLE_CUSTOM_3:
         return("CUSTOM_3");

      case FTS_BUFFER_ROLE_CUSTOM_4:
         return("CUSTOM_4");

      case FTS_BUFFER_ROLE_CUSTOM_5:
         return("CUSTOM_5");

      case FTS_BUFFER_ROLE_CUSTOM_6:
         return("CUSTOM_6");

      case FTS_BUFFER_ROLE_CUSTOM_7:
         return("CUSTOM_7");

      case FTS_BUFFER_ROLE_CUSTOM_8:
         return("CUSTOM_8");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert indicator health to readable text.                       |
//+------------------------------------------------------------------+
string FTSIndicatorHealthToString(
   const ENUM_FTS_INDICATOR_HEALTH health)
  {
   switch(health)
     {
      case FTS_INDICATOR_HEALTH_UNKNOWN:
         return("UNKNOWN");

      case FTS_INDICATOR_HEALTH_HEALTHY:
         return("HEALTHY");

      case FTS_INDICATOR_HEALTH_DEGRADED:
         return("DEGRADED");

      case FTS_INDICATOR_HEALTH_UNHEALTHY:
         return("UNHEALTHY");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert module health to readable text.                          |
//+------------------------------------------------------------------+
string FTSModuleHealthToString(
   const ENUM_FTS_MODULE_HEALTH health)
  {
   switch(health)
     {
      case FTS_MODULE_HEALTH_HEALTHY:
         return("HEALTHY");

      case FTS_MODULE_HEALTH_DEGRADED:
         return("DEGRADED");

      case FTS_MODULE_HEALTH_UNHEALTHY:
         return("UNHEALTHY");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert refresh policy to readable text.                         |
//+------------------------------------------------------------------+
string FTSIndicatorRefreshPolicyToString(
   const ENUM_FTS_INDICATOR_REFRESH_POLICY policy)
  {
   switch(policy)
     {
      case FTS_INDICATOR_REFRESH_MANUAL:
         return("MANUAL");

      case FTS_INDICATOR_REFRESH_EVERY_TICK:
         return("EVERY_TICK");

      case FTS_INDICATOR_REFRESH_NEW_BAR:
         return("NEW_BAR");

      case FTS_INDICATOR_REFRESH_ON_DEMAND:
         return("ON_DEMAND");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate aggregate logical-operation accounting.                 |
//+------------------------------------------------------------------+
bool FTSValidateIndicatorStatisticsAccounting(
   const SFTSIndicatorEngineStatistics &statistics,
   string                              &error_message)
  {
   error_message = "";

   if(statistics.successful_registrations +
      statistics.failed_registrations >
      statistics.registration_attempts)
     {
      error_message =
         "Registration outcomes exceed registration attempts.";

      return(false);
     }

   if(statistics.successful_handle_creations +
      statistics.failed_handle_creations >
      statistics.handle_creation_attempts)
     {
      error_message =
         "Handle-creation outcomes exceed handle-creation attempts.";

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

   if(statistics.successful_buffer_copies +
      statistics.failed_buffer_copies >
      statistics.buffer_copy_attempts)
     {
      error_message =
         "Buffer-copy outcomes exceed buffer-copy attempts.";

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

   if(statistics.duplicate_requests >
      statistics.successful_registrations)
     {
      error_message =
         "Duplicate requests exceed successful registrations.";

      return(false);
     }

   if(statistics.handle_recreations >
      statistics.successful_handle_creations)
     {
      error_message =
         "Handle recreations exceed successful handle creations.";

      return(false);
     }

   if(statistics.handle_releases >
      statistics.successful_handle_creations)
     {
      error_message =
         "Handle releases exceed successful handle creations.";

      return(false);
     }

   if(statistics.publication_failures >
      statistics.published_refresh_events +
      statistics.published_health_warnings +
      statistics.publication_failures)
     {
      error_message =
         "Event publication accounting is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate readiness and copy-retry accounting.                    |
//+------------------------------------------------------------------+
bool FTSValidateIndicatorRetryAccounting(
   const SFTSIndicatorEngineStatistics &statistics,
   string                              &error_message)
  {
   error_message = "";

   if(statistics.readiness_retry_events >
      statistics.readiness_poll_attempts)
     {
      error_message =
         "Readiness retry events exceed readiness poll attempts.";

      return(false);
     }

   if(statistics.readiness_success_after_retry >
      statistics.readiness_retry_events)
     {
      error_message =
         "Readiness successes after retry exceed readiness retry events.";

      return(false);
     }

   if(statistics.readiness_timeouts >
      statistics.failed_refreshes)
     {
      error_message =
         "Readiness timeouts exceed failed refresh operations.";

      return(false);
     }

   if(statistics.transient_bars_calculated_errors >
      statistics.readiness_poll_attempts)
     {
      error_message =
         "Transient BarsCalculated errors exceed readiness poll attempts.";

      return(false);
     }

   if(statistics.copy_retry_events >
      statistics.buffer_copy_attempts)
     {
      error_message =
         "Copy retry events exceed CopyBuffer attempts.";

      return(false);
     }

   if(statistics.copy_success_after_retry >
      statistics.copy_retry_events)
     {
      error_message =
         "Copy successes after retry exceed copy retry events.";

      return(false);
     }

   if(statistics.copy_retry_exhaustions >
      statistics.failed_buffer_copies)
     {
      error_message =
         "Copy retry exhaustions exceed failed buffer copies.";

      return(false);
     }

   if(statistics.readiness_poll_attempts <
      statistics.refresh_attempts -
      statistics.failed_handle_creations)
     {
      error_message =
         "Readiness poll count is unexpectedly below logical refresh attempts.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one value for deterministic closed-bar use.             |
//+------------------------------------------------------------------+
bool FTSValidateClosedBarIndicatorValue(
   const SFTSIndicatorValue &value,
   const bool                require_fresh,
   string                   &error_message)
  {
   error_message = "";

   if(!value.valid)
     {
      error_message =
         "Indicator value is invalid.";

      return(false);
     }

   if(value.shift < 1)
     {
      error_message =
         "Closed-bar validation requires an indicator shift of at least one.";

      return(false);
     }

   if(!MathIsValidNumber(
         value.value))
     {
      error_message =
         "Indicator value is not a valid finite number.";

      return(false);
     }

   if(value.value ==
         EMPTY_VALUE ||
      value.value ==
         FTS_INDICATOR_DEFAULT_EMPTY_VALUE)
     {
      error_message =
         "Indicator value is empty.";

      return(false);
     }

   if(require_fresh &&
      !value.fresh)
     {
      error_message =
         "Indicator value is stale.";

      return(false);
     }

   if(value.key.type ==
      FTS_INDICATOR_NONE)
     {
      error_message =
         "Indicator value has no valid indicator type.";

      return(false);
     }

   if(StringLen(
         value.key.symbol) == 0)
     {
      error_message =
         "Indicator value has no symbol.";

      return(false);
     }

   if(value.role ==
      FTS_BUFFER_ROLE_NONE)
     {
      error_message =
         "Indicator value has no logical buffer role.";

      return(false);
     }

   if(value.buffer_index < 0)
     {
      error_message =
         "Indicator value has no valid native buffer index.";

      return(false);
     }

   if(value.source_bar_time <= 0)
     {
      error_message =
         "Indicator value has no source-bar timestamp.";

      return(false);
     }

   if(value.cache_refresh_time <= 0)
     {
      error_message =
         "Indicator value has no cache-refresh timestamp.";

      return(false);
     }

   if(value.refresh_cycle == 0)
     {
      error_message =
         "Indicator value has no refresh-cycle identifier.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable text for one indicator value.                    |
//+------------------------------------------------------------------+
string FTSIndicatorValueToText(
   const SFTSIndicatorValue &value)
  {
   return(
      StringFormat(
         "type=%s symbol=%s timeframe=%s role=%s buffer=%d shift=%d "
         "value=%.10f source_bar=%s cache_refresh=%s cycle=%I64u "
         "fresh=%s valid=%s",
         FTSIndicatorTypeToString(
            value.key.type),
         value.key.symbol,
         EnumToString(
            value.key.timeframe),
         FTSIndicatorBufferRoleToString(
            value.role),
         value.buffer_index,
         value.shift,
         value.value,
         TimeToString(
            value.source_bar_time,
            TIME_DATE|TIME_SECONDS),
         TimeToString(
            value.cache_refresh_time,
            TIME_DATE|TIME_SECONDS),
         value.refresh_cycle,
         value.fresh ?
            "true" :
            "false",
         value.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Return readable text for readiness and copy-retry configuration. |
//+------------------------------------------------------------------+
string FTSIndicatorConfigurationToText(
   const SFTSIndicatorEngineConfig &configuration)
  {
   return(
      StringFormat(
         "enabled=%s handles=%d buffers_per_handle=%d cache_values=%d "
         "minimum_bars=%d policy=%s synchronized=%s validate_values=%s "
         "reject_empty=%s recreate_handles=%s release_on_stop=%s "
         "synchronous_warmup=%s readiness_attempts=%d readiness_delay_ms=%d "
         "readiness_max_wait_ms=%d copy_attempts=%d copy_delay_ms=%d "
         "copy_max_wait_ms=%d",
         configuration.enabled ?
            "true" :
            "false",
         configuration.maximum_handles,
         configuration.maximum_buffers_per_handle,
         configuration.default_cache_values,
         configuration.minimum_calculated_bars,
         FTSIndicatorRefreshPolicyToString(
            configuration.refresh_policy),
         configuration.require_symbol_synchronization ?
            "true" :
            "false",
         configuration.validate_every_value ?
            "true" :
            "false",
         configuration.reject_empty_values ?
            "true" :
            "false",
         configuration.recreate_invalid_handles ?
            "true" :
            "false",
         configuration.release_handles_on_stop ?
            "true" :
            "false",
         configuration.enable_synchronous_warmup ?
            "true" :
            "false",
         configuration.readiness_retry_attempts,
         configuration.readiness_retry_delay_milliseconds,
         configuration.ReadinessMaximumWaitMilliseconds(),
         configuration.copy_retry_attempts,
         configuration.copy_retry_delay_milliseconds,
         configuration.CopyMaximumWaitMilliseconds()));
  }

//+------------------------------------------------------------------+
//| Append-safe range and diagnostics facade.                        |
//+------------------------------------------------------------------+
class CFTSIndicatorDiagnosticsFacade
  {
private:
   CFTSIndicatorEngine *m_engine;

   bool                 m_initialized;

   //+------------------------------------------------------------------+
   //| Validate facade and attached Engine.                            |
   //+------------------------------------------------------------------+
   bool ValidateState(
      const bool require_running,
      string    &error_message)
     {
      error_message = "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Indicator Diagnostics facade is not initialized.";

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Indicator Engine is not initialized.";

         return(false);
        }

      if(require_running &&
         !m_engine.IsRunning())
        {
         error_message =
            "Indicator Engine is not running.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate one range request.                                     |
   //+------------------------------------------------------------------+
   bool ValidateRangeRequest(
      const int start_shift,
      const int requested_count,
      string   &error_message)
     {
      error_message = "";

      if(start_shift < 0)
        {
         error_message =
            "Indicator range start shift cannot be negative.";

         return(false);
        }

      if(requested_count < 1 ||
         requested_count >
            FTS_MAX_INDICATOR_CACHE_VALUES)
        {
         error_message =
            StringFormat(
               "Indicator range count must be between 1 and %d.",
               FTS_MAX_INDICATOR_CACHE_VALUES);

         return(false);
        }

      const long final_shift =
         (long)start_shift +
         (long)requested_count -
         1;

      if(final_shift >
         (long)FTS_MAX_INDICATOR_CACHE_VALUES-1)
        {
         error_message =
            StringFormat(
               "Indicator range final shift %I64d exceeds maximum supported shift %d.",
               final_shift,
               FTS_MAX_INDICATOR_CACHE_VALUES-1);

         return(false);
        }

      return(true);
     }

public:
                     CFTSIndicatorDiagnosticsFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize with externally owned Indicator Engine.              |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSIndicatorEngine *engine,
      string              &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Indicator Diagnostics facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Indicator Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Indicator Engine must be initialized before diagnostics.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detach facade without shutting down the Engine.                 |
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
   //| Copy cached values by native buffer slot.                       |
   //+------------------------------------------------------------------+
   bool CopyValuesBySlot(
      const int                record_index,
      const int                buffer_slot,
      const int                start_shift,
      const int                requested_count,
      const bool               require_fresh,
      SFTSIndicatorValueRange &range,
      string                  &error_message)
     {
      range.Reset();

      error_message = "";

      range.start_shift =
         start_shift;

      range.requested_count =
         requested_count;

      if(!ValidateState(
            true,
            error_message))
        {
         range.error_message =
            error_message;

         return(false);
        }

      if(!ValidateRangeRequest(
            start_shift,
            requested_count,
            error_message))
        {
         range.error_message =
            error_message;

         return(false);
        }

      const int resized =
         ArrayResize(
            range.values,
            requested_count);

      if(resized !=
         requested_count)
        {
         error_message =
            StringFormat(
               "Unable to allocate indicator value range for %d values.",
               requested_count);

         range.error_message =
            error_message;

         return(false);
        }

      range.all_fresh =
         true;

      for(int i = 0;
          i < requested_count;
          i++)
        {
         range.values[i].Reset();

         string value_error = "";

         if(!m_engine.GetValueBySlot(
               record_index,
               buffer_slot,
               start_shift+i,
               range.values[i],
               value_error))
           {
            range.value_count =
               i;

            range.valid =
               false;

            range.all_fresh =
               false;

            range.error_message =
               StringFormat(
                  "Unable to copy indicator value at range index %d, shift %d: %s",
                  i,
                  start_shift+i,
                  value_error);

            error_message =
               range.error_message;

            return(false);
           }

         range.value_count =
            i+1;

         if(!range.values[i].fresh)
            range.all_fresh =
               false;

         if(require_fresh &&
            !range.values[i].fresh)
           {
            range.valid =
               false;

            range.error_message =
               StringFormat(
                  "Indicator value at shift %d is stale.",
                  start_shift+i);

            error_message =
               range.error_message;

            return(false);
           }
        }

      range.valid =
         (range.value_count ==
          requested_count);

      range.error_message =
         "";

      return(
         range.valid);
     }

   //+------------------------------------------------------------------+
   //| Copy cached values by logical buffer role.                      |
   //+------------------------------------------------------------------+
   bool CopyValuesByRole(
      const int                            record_index,
      const ENUM_FTS_INDICATOR_BUFFER_ROLE role,
      const int                            start_shift,
      const int                            requested_count,
      const bool                           require_fresh,
      SFTSIndicatorValueRange             &range,
      string                              &error_message)
     {
      range.Reset();

      error_message = "";

      range.start_shift =
         start_shift;

      range.requested_count =
         requested_count;

      if(!ValidateState(
            true,
            error_message))
        {
         range.error_message =
            error_message;

         return(false);
        }

      if(role ==
         FTS_BUFFER_ROLE_NONE)
        {
         error_message =
            "Indicator range buffer role cannot be NONE.";

         range.error_message =
            error_message;

         return(false);
        }

      if(!ValidateRangeRequest(
            start_shift,
            requested_count,
            error_message))
        {
         range.error_message =
            error_message;

         return(false);
        }

      const int resized =
         ArrayResize(
            range.values,
            requested_count);

      if(resized !=
         requested_count)
        {
         error_message =
            StringFormat(
               "Unable to allocate indicator role range for %d values.",
               requested_count);

         range.error_message =
            error_message;

         return(false);
        }

      range.all_fresh =
         true;

      for(int i = 0;
          i < requested_count;
          i++)
        {
         range.values[i].Reset();

         string value_error = "";

         if(!m_engine.GetValueByRole(
               record_index,
               role,
               start_shift+i,
               range.values[i],
               value_error))
           {
            range.value_count =
               i;

            range.valid =
               false;

            range.all_fresh =
               false;

            range.error_message =
               StringFormat(
                  "Unable to copy indicator role %s at range index %d, shift %d: %s",
                  FTSIndicatorBufferRoleToString(
                     role),
                  i,
                  start_shift+i,
                  value_error);

            error_message =
               range.error_message;

            return(false);
           }

         range.value_count =
            i+1;

         if(!range.values[i].fresh)
            range.all_fresh =
               false;

         if(require_fresh &&
            !range.values[i].fresh)
           {
            range.valid =
               false;

            range.error_message =
               StringFormat(
                  "Indicator role %s value at shift %d is stale.",
                  FTSIndicatorBufferRoleToString(
                     role),
                  start_shift+i);

            error_message =
               range.error_message;

            return(false);
           }
        }

      range.valid =
         (range.value_count ==
          requested_count);

      range.error_message =
         "";

      return(
         range.valid);
     }

   //+------------------------------------------------------------------+
   //| Validate every range element for closed-bar strategy use.       |
   //+------------------------------------------------------------------+
   bool ValidateClosedBarRange(
      const SFTSIndicatorValueRange &range,
      const bool                     require_fresh,
      string                        &error_message)
     {
      error_message = "";

      if(!range.valid)
        {
         error_message =
            "Indicator range is invalid.";

         return(false);
        }

      if(range.requested_count <= 0)
        {
         error_message =
            "Indicator range requested count is invalid.";

         return(false);
        }

      if(range.value_count <= 0 ||
         range.value_count !=
            range.requested_count ||
         range.value_count !=
            ArraySize(range.values))
        {
         error_message =
            StringFormat(
               "Indicator range count is inconsistent: requested=%d values=%d array=%d.",
               range.requested_count,
               range.value_count,
               ArraySize(range.values));

         return(false);
        }

      if(require_fresh &&
         !range.all_fresh)
        {
         error_message =
            "Indicator range is not fully fresh.";

         return(false);
        }

      for(int i = 0;
          i < range.value_count;
          i++)
        {
         string value_error = "";

         if(!FTSValidateClosedBarIndicatorValue(
               range.values[i],
               require_fresh,
               value_error))
           {
            error_message =
               StringFormat(
                  "Indicator range validation failed at index %d, shift %d: %s",
                  i,
                  range.values[i].shift,
                  value_error);

            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build complete Indicator Engine diagnostic report.              |
   //+------------------------------------------------------------------+
   bool BuildReport(
      SFTSIndicatorDiagnosticReport &report,
      string                        &error_message)
     {
      report.Reset();

      error_message = "";

      if(!ValidateState(
            false,
            error_message))
         return(false);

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
         FTSIndicatorConfigurationToText(
            report.configuration);

      string accounting_error = "";

      report.accounting_consistent =
         FTSValidateIndicatorStatisticsAccounting(
            report.statistics,
            accounting_error);

      string retry_error = "";

      report.retry_accounting_consistent =
         FTSValidateIndicatorRetryAccounting(
            report.statistics,
            retry_error);

      report.operational =
         report.snapshot.initialized &&
         report.snapshot.running &&
         report.module_health !=
            FTS_MODULE_HEALTH_UNHEALTHY;

      report.valid =
         report.snapshot.valid &&
         report.accounting_consistent &&
         report.retry_accounting_consistent &&
         StringLen(
            report.summary_text) > 0 &&
         StringLen(
            report.statistics_text) > 0 &&
         StringLen(
            report.configuration_text) > 0;

      if(!report.accounting_consistent)
        {
         error_message =
            accounting_error;

         return(false);
        }

      if(!report.retry_accounting_consistent)
        {
         error_message =
            retry_error;

         return(false);
        }

      if(!report.valid)
        {
         error_message =
            StringFormat(
               "Indicator diagnostic report is invalid. Health=%s SnapshotValid=%s SummaryLength=%d StatisticsLength=%d ConfigurationLength=%d.",
               FTSModuleHealthToString(
                  report.module_health),
               report.snapshot.valid ?
                  "true" :
                  "false",
               StringLen(
                  report.summary_text),
               StringLen(
                  report.statistics_text),
               StringLen(
                  report.configuration_text));

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return readable diagnostic report text.                         |
   //+------------------------------------------------------------------+
   string ReportText(
      const SFTSIndicatorDiagnosticReport &report)
     {
      return(
         StringFormat(
            "health=%s operational=%s accounting_consistent=%s "
            "retry_accounting_consistent=%s valid=%s | %s | %s | %s | "
            "health_message=%s",
            FTSModuleHealthToString(
               report.module_health),
            report.operational ?
               "true" :
               "false",
            report.accounting_consistent ?
               "true" :
               "false",
            report.retry_accounting_consistent ?
               "true" :
               "false",
            report.valid ?
               "true" :
               "false",
            report.summary_text,
            report.statistics_text,
            report.configuration_text,
            report.health_message));
     }
  };

#endif