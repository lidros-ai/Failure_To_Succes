//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_MarketDataEngine.mqh                                |
//+------------------------------------------------------------------+

#ifndef FTS_MARKET_DATA_ENGINE_MQH
#define FTS_MARKET_DATA_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>

#define FTS_MARKET_DATA_MIN_HISTORY_BARS  10
#define FTS_MARKET_DATA_MAX_HISTORY_BARS  1000000

//+------------------------------------------------------------------+
//| Market Data Engine configuration.                                |
//+------------------------------------------------------------------+
struct SFTSMarketDataConfig
  {
   string          symbol;
   ENUM_TIMEFRAMES timeframe;

   int             history_bars;
   int             minimum_required_bars;

   bool            include_current_bar;
   bool            require_symbol_synchronization;
   bool            validate_all_bars;
   bool            reject_invalid_bars;
   bool            reject_duplicate_timestamps;
   bool            reject_non_monotonic_time;
   bool            detect_abnormal_gaps;
   bool            reject_abnormal_gaps;

   int             maximum_gap_periods;

   bool            publish_refresh_events;
   bool            publish_new_bar_events;
   bool            log_successful_refreshes;

   ulong           refresh_threshold_microseconds;
   ulong           validation_threshold_microseconds;

   void SetDefaults()
     {
      symbol                         = _Symbol;
      timeframe                      = (ENUM_TIMEFRAMES)_Period;
      history_bars                   = 2000;
      minimum_required_bars          = 300;
      include_current_bar            = true;
      require_symbol_synchronization = true;
      validate_all_bars              = true;
      reject_invalid_bars            = true;
      reject_duplicate_timestamps    = true;
      reject_non_monotonic_time      = true;
      detect_abnormal_gaps           = true;
      reject_abnormal_gaps           = false;
      maximum_gap_periods            = 20;
      publish_refresh_events         = true;
      publish_new_bar_events         = true;
      log_successful_refreshes       = false;
      refresh_threshold_microseconds = 10000;
      validation_threshold_microseconds = 10000;
     }

   bool Validate(string &error_message)
     {
      error_message = "";

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Market Data symbol cannot be empty.";

         return(false);
        }

      if(history_bars <
            FTS_MARKET_DATA_MIN_HISTORY_BARS ||
         history_bars >
            FTS_MARKET_DATA_MAX_HISTORY_BARS)
        {
         error_message =
            StringFormat(
               "History bars must be between %d and %d.",
               FTS_MARKET_DATA_MIN_HISTORY_BARS,
               FTS_MARKET_DATA_MAX_HISTORY_BARS);

         return(false);
        }

      if(minimum_required_bars <
            FTS_MARKET_DATA_MIN_HISTORY_BARS ||
         minimum_required_bars >
            history_bars)
        {
         error_message =
            "Minimum required bars must be at least 10 and cannot exceed history bars.";

         return(false);
        }

      if(maximum_gap_periods < 1 ||
         maximum_gap_periods > 100000)
        {
         error_message =
            "Maximum gap periods must be between 1 and 100000.";

         return(false);
        }

      if(refresh_threshold_microseconds >
         3600000000)
        {
         error_message =
            "Refresh threshold cannot exceed 3600000000 microseconds.";

         return(false);
        }

      if(validation_threshold_microseconds >
         3600000000)
        {
         error_message =
            "Validation threshold cannot exceed 3600000000 microseconds.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Immutable-style candle value object.                             |
//+------------------------------------------------------------------+
struct SFTSBar
  {
   string          symbol;
   ENUM_TIMEFRAMES timeframe;
   int             shift;

   datetime        time;
   double          open;
   double          high;
   double          low;
   double          close;

   long            tick_volume;
   long            real_volume;
   int             spread;

   bool            current_bar;
   bool            valid;

   void Reset()
     {
      symbol       = "";
      timeframe    = PERIOD_CURRENT;
      shift        = -1;
      time         = 0;
      open         = 0.0;
      high         = 0.0;
      low          = 0.0;
      close        = 0.0;
      tick_volume  = 0;
      real_volume  = 0;
      spread       = 0;
      current_bar  = false;
      valid        = false;
     }

   bool IsBullish() const
     {
      return(valid &&
             close > open);
     }

   bool IsBearish() const
     {
      return(valid &&
             close < open);
     }

   bool IsDoji(const double tolerance) const
     {
      if(!valid ||
         tolerance < 0.0 ||
         !MathIsValidNumber(tolerance))
         return(false);

      return(MathAbs(close-open) <=
             tolerance);
     }

   double Range() const
     {
      if(!valid)
         return(0.0);

      return(high-low);
     }

   double Body() const
     {
      if(!valid)
         return(0.0);

      return(MathAbs(close-open));
     }

   double UpperWick() const
     {
      if(!valid)
         return(0.0);

      return(high-MathMax(open,close));
     }

   double LowerWick() const
     {
      if(!valid)
         return(0.0);

      return(MathMin(open,close)-low);
     }

   double MedianPrice() const
     {
      if(!valid)
         return(0.0);

      return((high+low)/2.0);
     }

   double TypicalPrice() const
     {
      if(!valid)
         return(0.0);

      return((high+low+close)/3.0);
     }

   double WeightedPrice() const
     {
      if(!valid)
         return(0.0);

      return((high+low+(2.0*close))/4.0);
     }

   double BodyPercent() const
     {
      const double range = Range();

      if(range <= 0.0)
         return(0.0);

      return((Body()/range)*100.0);
     }

   double UpperWickPercent() const
     {
      const double range = Range();

      if(range <= 0.0)
         return(0.0);

      return((UpperWick()/range)*100.0);
     }

   double LowerWickPercent() const
     {
      const double range = Range();

      if(range <= 0.0)
         return(0.0);

      return((LowerWick()/range)*100.0);
     }
  };

//+------------------------------------------------------------------+
//| Public cache snapshot.                                           |
//+------------------------------------------------------------------+
struct SFTSMarketDataSnapshot
  {
   string          symbol;
   ENUM_TIMEFRAMES timeframe;

   int             requested_bars;
   int             loaded_bars;
   int             usable_bars;

   datetime        current_bar_time;
   datetime        last_closed_bar_time;
   datetime        oldest_bar_time;
   datetime        refresh_time;

   ulong           refresh_sequence;
   ulong           history_version;

   bool            synchronized;
   bool            current_bar_included;
   bool            new_bar_detected;
   bool            valid;

   void Reset()
     {
      symbol               = "";
      timeframe            = PERIOD_CURRENT;
      requested_bars       = 0;
      loaded_bars          = 0;
      usable_bars          = 0;
      current_bar_time     = 0;
      last_closed_bar_time = 0;
      oldest_bar_time      = 0;
      refresh_time         = 0;
      refresh_sequence     = 0;
      history_version      = 0;
      synchronized         = false;
      current_bar_included = true;
      new_bar_detected     = false;
      valid                = false;
     }
  };

//+------------------------------------------------------------------+
//| Market Data Engine statistics.                                   |
//+------------------------------------------------------------------+
struct SFTSMarketDataStatistics
  {
   ulong initialization_count;
   ulong full_load_attempts;
   ulong successful_full_loads;
   ulong failed_full_loads;

   ulong refresh_attempts;
   ulong successful_refreshes;
   ulong failed_refreshes;

   ulong current_bar_updates;
   ulong new_bar_reloads;

   ulong bars_copied;
   ulong bars_validated;
   ulong invalid_bars;
   ulong duplicate_timestamps;
   ulong non_monotonic_timestamps;
   ulong abnormal_gaps;

   ulong cache_reads;
   ulong rejected_cache_reads;

   ulong published_refresh_events;
   ulong published_new_bar_events;
   ulong publication_failures;

   datetime initialization_time;
   datetime last_full_load_time;
   datetime last_refresh_time;
   datetime last_success_time;
   datetime last_failure_time;

   string last_error;

   void Reset()
     {
      initialization_count       = 0;
      full_load_attempts         = 0;
      successful_full_loads      = 0;
      failed_full_loads          = 0;
      refresh_attempts           = 0;
      successful_refreshes       = 0;
      failed_refreshes           = 0;
      current_bar_updates        = 0;
      new_bar_reloads            = 0;
      bars_copied                = 0;
      bars_validated             = 0;
      invalid_bars               = 0;
      duplicate_timestamps       = 0;
      non_monotonic_timestamps   = 0;
      abnormal_gaps              = 0;
      cache_reads                = 0;
      rejected_cache_reads       = 0;
      published_refresh_events   = 0;
      published_new_bar_events   = 0;
      publication_failures       = 0;
      initialization_time        = 0;
      last_full_load_time        = 0;
      last_refresh_time          = 0;
      last_success_time          = 0;
      last_failure_time          = 0;
      last_error                 = "";
     }

   double RefreshSuccessRatePercent() const
     {
      if(refresh_attempts == 0)
         return(0.0);

      return(
         (double)successful_refreshes /
         (double)refresh_attempts *
         100.0);
     }

   double FullLoadSuccessRatePercent() const
     {
      if(full_load_attempts == 0)
         return(0.0);

      return(
         (double)successful_full_loads /
         (double)full_load_attempts *
         100.0);
     }
  };

//+------------------------------------------------------------------+
//| Validated historical-data cache.                                 |
//+------------------------------------------------------------------+
class CFTSMarketDataEngine : public CFTSModule
  {
private:
   SFTSMarketDataConfig     m_config;
   SFTSMarketDataSnapshot   m_snapshot;
   SFTSMarketDataStatistics m_statistics;

   MqlRates                 m_rates[];

   CFTSRuntimeContext      *m_runtime_context;
   CFTSLogger              *m_logger;
   CFTSErrorHandler        *m_error_handler;
   CFTSPerformanceMonitor  *m_performance_monitor;
   CFTSEventBus            *m_event_bus;

   bool                     m_configured;
   bool                     m_initialized;
   bool                     m_running;

   ulong                    m_refresh_sequence;
   ulong                    m_history_version;

   //+------------------------------------------------------------------+
   //| Return a usable current time.                                    |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time = TimeCurrent();

      if(current_time <= 0)
         current_time = TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Record one performance measurement.                             |
   //+------------------------------------------------------------------+
   void RecordPerformance(const string metric_name,
                          const ulong  start_microseconds,
                          const bool   succeeded)
     {
      if(m_performance_monitor == NULL)
         return;

      const ulong elapsed =
         GetMicrosecondCount()-
         start_microseconds;

      m_performance_monitor.Record(
         metric_name,
         elapsed,
         succeeded);
     }

   //+------------------------------------------------------------------+
   //| Centralized failure reporting.                                  |
   //+------------------------------------------------------------------+
   bool ReportFailure(const string operation,
                      const string message,
                      const int    error_code)
     {
      m_statistics.last_error        = message;
      m_statistics.last_failure_time = SafeCurrentTime();

      if(m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_MARKET_DATA,
            "MarketDataEngine",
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

         context.module         = "MarketDataEngine";
         context.operation      = operation;
         context.symbol         = m_config.symbol;
         context.timeframe      = m_config.timeframe;
         context.source         = FTS_ERROR_SOURCE_MARKET_DATA;
         context.timestamp      = SafeCurrentTime();
         context.attempt_number = 0;
         context.details        = message;

         SFTSErrorRecord record;

         int supplied_error_code = error_code;

         if(supplied_error_code == 0)
            supplied_error_code = 1;

         m_error_handler.ProcessError(
            supplied_error_code,
            message,
            context,
            record);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Validate compatibility with the Runtime Context.                |
   //+------------------------------------------------------------------+
   bool ValidateRuntimeContext(string &error_message)
     {
      error_message = "";

      if(m_runtime_context == NULL)
         return(true);

      if(!m_runtime_context.IsInitialized())
        {
         error_message =
            "Runtime Context is not initialized.";

         return(false);
        }

      SFTSSymbolContext runtime_symbol =
         m_runtime_context.Symbol();

      if(runtime_symbol.symbol !=
         m_config.symbol)
        {
         error_message =
            StringFormat(
               "Runtime Context symbol '%s' does not match Market Data symbol '%s'.",
               runtime_symbol.symbol,
               m_config.symbol);

         return(false);
        }

      if(runtime_symbol.timeframe !=
         m_config.timeframe)
        {
         error_message =
            StringFormat(
               "Runtime Context timeframe '%s' does not match Market Data timeframe '%s'.",
               EnumToString(runtime_symbol.timeframe),
               EnumToString(m_config.timeframe));

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate symbol selection and synchronization.                  |
   //+------------------------------------------------------------------+
   bool PrepareSymbol(string &error_message)
     {
      error_message = "";

      ResetLastError();

      if(!SymbolSelect(
            m_config.symbol,
            true))
        {
         error_message =
            StringFormat(
               "SymbolSelect failed for %s. Error=%d.",
               m_config.symbol,
               GetLastError());

         return(false);
        }

      const bool synchronized =
         SymbolIsSynchronized(
            m_config.symbol);

      m_snapshot.synchronized =
         synchronized;

      if(m_config.require_symbol_synchronization &&
         !synchronized)
        {
         error_message =
            StringFormat(
               "Symbol %s is not synchronized.",
               m_config.symbol);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate one raw MqlRates record.                               |
   //+------------------------------------------------------------------+
   bool ValidateRawRate(MqlRates &rate,
                        string   &error_message)
     {
      error_message = "";

      if(rate.time <= 0)
        {
         error_message =
            "Bar timestamp is not positive.";

         return(false);
        }

      if(!MathIsValidNumber(rate.open) ||
         !MathIsValidNumber(rate.high) ||
         !MathIsValidNumber(rate.low) ||
         !MathIsValidNumber(rate.close))
        {
         error_message =
            "Bar contains an invalid floating-point price.";

         return(false);
        }

      if(rate.open <= 0.0 ||
         rate.high <= 0.0 ||
         rate.low <= 0.0 ||
         rate.close <= 0.0)
        {
         error_message =
            "Bar contains a non-positive price.";

         return(false);
        }

      if(rate.high < rate.low)
        {
         error_message =
            "Bar High is below Low.";

         return(false);
        }

      if(rate.high < rate.open ||
         rate.high < rate.close)
        {
         error_message =
            "Bar High is below Open or Close.";

         return(false);
        }

      if(rate.low > rate.open ||
         rate.low > rate.close)
        {
         error_message =
            "Bar Low is above Open or Close.";

         return(false);
        }

      if(rate.tick_volume < 0)
        {
         error_message =
            "Bar tick volume is negative.";

         return(false);
        }

      if(rate.real_volume < 0)
        {
         error_message =
            "Bar real volume is negative.";

         return(false);
        }

      if(rate.spread < 0)
        {
         error_message =
            "Bar spread is negative.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate the complete cached history.                           |
   //+------------------------------------------------------------------+
   bool ValidateHistory(string &error_message)
     {
      error_message = "";

      const ulong validation_start =
         GetMicrosecondCount();

      const int count =
         ArraySize(m_rates);

      if(count <
         m_config.minimum_required_bars)
        {
         error_message =
            StringFormat(
               "Loaded history is insufficient. Loaded=%d Required=%d.",
               count,
               m_config.minimum_required_bars);

         RecordPerformance(
            "MarketData.Validate",
            validation_start,
            false);

         return(false);
        }

      const int bars_to_validate =
         m_config.validate_all_bars ?
         count :
         MathMin(
            count,
            m_config.minimum_required_bars);

      const int period_seconds =
         PeriodSeconds(m_config.timeframe);

      for(int shift = 0;
          shift < bars_to_validate;
          shift++)
        {
         string bar_error = "";

         const bool valid =
            ValidateRawRate(
               m_rates[shift],
               bar_error);

         m_statistics.bars_validated++;

         if(!valid)
           {
            m_statistics.invalid_bars++;

            if(m_config.reject_invalid_bars)
              {
               error_message =
                  StringFormat(
                     "Invalid bar at shift %d: %s",
                     shift,
                     bar_error);

               RecordPerformance(
                  "MarketData.Validate",
                  validation_start,
                  false);

               return(false);
              }
           }

         if(shift >= bars_to_validate-1)
            continue;

         const datetime newer_time =
            m_rates[shift].time;

         const datetime older_time =
            m_rates[shift+1].time;

         if(newer_time ==
            older_time)
           {
            m_statistics
               .duplicate_timestamps++;

            if(m_config
                  .reject_duplicate_timestamps)
              {
               error_message =
                  StringFormat(
                     "Duplicate bar timestamp detected at shifts %d and %d.",
                     shift,
                     shift+1);

               RecordPerformance(
                  "MarketData.Validate",
                  validation_start,
                  false);

               return(false);
              }
           }

         if(newer_time <
            older_time)
           {
            m_statistics
               .non_monotonic_timestamps++;

            if(m_config
                  .reject_non_monotonic_time)
              {
               error_message =
                  StringFormat(
                     "Non-monotonic bar order detected at shifts %d and %d.",
                     shift,
                     shift+1);

               RecordPerformance(
                  "MarketData.Validate",
                  validation_start,
                  false);

               return(false);
              }
           }

         if(m_config.detect_abnormal_gaps &&
            period_seconds > 0 &&
            newer_time > older_time)
           {
            const long gap_seconds =
               (long)(newer_time-older_time);

            const long allowed_gap =
               (long)period_seconds *
               (long)m_config.maximum_gap_periods;

            if(gap_seconds > allowed_gap)
              {
               m_statistics.abnormal_gaps++;

               if(m_config.reject_abnormal_gaps)
                 {
                  error_message =
                     StringFormat(
                        "Abnormal time gap detected between shifts %d and %d. Gap=%I64d seconds Allowed=%I64d seconds.",
                        shift,
                        shift+1,
                        gap_seconds,
                        allowed_gap);

                  RecordPerformance(
                     "MarketData.Validate",
                     validation_start,
                     false);

                  return(false);
                 }
              }
           }
        }

      RecordPerformance(
         "MarketData.Validate",
         validation_start,
         true);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update public snapshot from the internal cache.                 |
   //+------------------------------------------------------------------+
   bool UpdateSnapshot()
     {
      const int count =
         ArraySize(m_rates);

      m_snapshot.symbol =
         m_config.symbol;

      m_snapshot.timeframe =
         m_config.timeframe;

      m_snapshot.requested_bars =
         m_config.history_bars;

      m_snapshot.loaded_bars =
         count;

      m_snapshot.current_bar_included =
         m_config.include_current_bar;

      if(m_config.include_current_bar)
         m_snapshot.usable_bars = count;
      else
         m_snapshot.usable_bars =
            MathMax(0,count-1);

      if(count > 0)
         m_snapshot.current_bar_time =
            m_rates[0].time;
      else
         m_snapshot.current_bar_time = 0;

      if(count > 1)
         m_snapshot.last_closed_bar_time =
            m_rates[1].time;
      else
         m_snapshot.last_closed_bar_time = 0;

      if(count > 0)
         m_snapshot.oldest_bar_time =
            m_rates[count-1].time;
      else
         m_snapshot.oldest_bar_time = 0;

      m_snapshot.refresh_time =
         SafeCurrentTime();

      m_snapshot.refresh_sequence =
         m_refresh_sequence;

      m_snapshot.history_version =
         m_history_version;

      m_snapshot.valid =
         (count >=
          m_config.minimum_required_bars &&
          m_snapshot.current_bar_time > 0);

      return(m_snapshot.valid);
     }

   //+------------------------------------------------------------------+
   //| Publish one generic Market Data event.                          |
   //+------------------------------------------------------------------+
   bool PublishMarketDataEvent(const string event_code,
                               const bool   new_bar)
     {
      if(m_event_bus == NULL)
         return(true);

      if(!m_config.publish_refresh_events &&
         !new_bar)
         return(true);

      if(!m_config.publish_new_bar_events &&
         new_bar)
         return(true);

      SFTSEvent event;
      event.Reset();

      event.type =
         new_bar ?
         FTS_EVENT_NEW_BAR :
         FTS_EVENT_CUSTOM;

      event.priority =
         new_bar ?
         FTS_EVENT_PRIORITY_HIGH :
         FTS_EVENT_PRIORITY_NORMAL;

      event.dispatch_mode =
         FTS_EVENT_DISPATCH_SYNCHRONOUS;

      event.source =
         "MarketDataEngine";

      event.symbol =
         m_config.symbol;

      event.timeframe =
         m_config.timeframe;

      event.integer_value_1 =
         m_snapshot.loaded_bars;

      event.integer_value_2 =
         (long)m_snapshot.history_version;

      event.datetime_value_1 =
         m_snapshot.current_bar_time;

      event.datetime_value_2 =
         m_snapshot.last_closed_bar_time;

      event.text_value_1 =
         event_code;

      event.text_value_2 =
         StringFormat(
            "Loaded=%d Usable=%d HistoryVersion=%I64u",
            m_snapshot.loaded_bars,
            m_snapshot.usable_bars,
            m_snapshot.history_version);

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
               FTS_CATEGORY_MARKET_DATA,
               "MarketDataEngine",
               StringFormat(
                  "Event publication failed: %s",
                  publish_error));
           }

         return(false);
        }

      if(new_bar)
         m_statistics.published_new_bar_events++;
      else
         m_statistics.published_refresh_events++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Perform complete bounded history load.                          |
   //+------------------------------------------------------------------+
   bool LoadFullHistory(string &error_message,
                        const bool count_as_new_bar_reload)
     {
      error_message = "";

      const ulong load_start =
         GetMicrosecondCount();

      m_statistics.full_load_attempts++;

      string preparation_error = "";

      if(!PrepareSymbol(
            preparation_error))
        {
         m_statistics.failed_full_loads++;
         error_message = preparation_error;

         RecordPerformance(
            "MarketData.FullLoad",
            load_start,
            false);

         return(false);
        }

      MqlRates copied_rates[];
      ArraySetAsSeries(copied_rates,true);

      ResetLastError();

      const int copied =
         CopyRates(
            m_config.symbol,
            m_config.timeframe,
            0,
            m_config.history_bars,
            copied_rates);

      if(copied <= 0)
        {
         m_statistics.failed_full_loads++;

         error_message =
            StringFormat(
               "CopyRates returned %d. Error=%d.",
               copied,
               GetLastError());

         RecordPerformance(
            "MarketData.FullLoad",
            load_start,
            false);

         return(false);
        }

      if(copied <
         m_config.minimum_required_bars)
        {
         m_statistics.failed_full_loads++;

         error_message =
            StringFormat(
               "CopyRates returned insufficient data. Copied=%d Required=%d.",
               copied,
               m_config.minimum_required_bars);

         RecordPerformance(
            "MarketData.FullLoad",
            load_start,
            false);

         return(false);
        }

      ArrayResize(m_rates,copied);

      for(int i = 0;
          i < copied;
          i++)
        {
         m_rates[i] =
            copied_rates[i];
        }

      ArraySetAsSeries(m_rates,true);

      m_statistics.bars_copied +=
         (ulong)copied;

      string validation_error = "";

      if(!ValidateHistory(
            validation_error))
        {
         m_statistics.failed_full_loads++;
         error_message = validation_error;

         RecordPerformance(
            "MarketData.FullLoad",
            load_start,
            false);

         return(false);
        }

      m_refresh_sequence++;
      m_history_version++;

      m_snapshot.new_bar_detected =
         count_as_new_bar_reload;

      if(!UpdateSnapshot())
        {
         m_statistics.failed_full_loads++;

         error_message =
            "Market Data snapshot is invalid after full history load.";

         RecordPerformance(
            "MarketData.FullLoad",
            load_start,
            false);

         return(false);
        }

      m_statistics.successful_full_loads++;
      m_statistics.last_full_load_time =
         m_snapshot.refresh_time;

      m_statistics.last_success_time =
         m_snapshot.refresh_time;

      m_statistics.last_error = "";

      if(count_as_new_bar_reload)
         m_statistics.new_bar_reloads++;

      RecordPerformance(
         "MarketData.FullLoad",
         load_start,
         true);

      PublishMarketDataEvent(
         count_as_new_bar_reload ?
            "MARKET_DATA_NEW_BAR_RELOAD" :
            "MARKET_DATA_FULL_LOAD",
         count_as_new_bar_reload);

      if(m_config.log_successful_refreshes &&
         m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_MARKET_DATA,
            "MarketDataEngine",
            StringFormat(
               "Full history loaded: symbol=%s timeframe=%s bars=%d version=%I64u.",
               m_config.symbol,
               EnumToString(m_config.timeframe),
               copied,
               m_history_version));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update current forming bar without reloading full history.       |
   //| Takes the already-copied latest bar (Refresh() fetches it once   |
   //| to detect new-bar-vs-forming; this avoids a second, redundant    |
   //| CopyRates() call for the same bar on every non-new-bar tick).    |
   //+------------------------------------------------------------------+
   bool UpdateCurrentBar(MqlRates &latest_bar,
                         string   &error_message)
     {
      error_message = "";

      const int current_count =
         ArraySize(m_rates);

      if(current_count <= 0)
        {
         error_message =
            "Current-bar update requested with an empty cache.";

         return(false);
        }

      string bar_error = "";

      if(!ValidateRawRate(
            latest_bar,
            bar_error))
        {
         m_statistics.invalid_bars++;

         error_message =
            StringFormat(
               "Latest bar is invalid: %s",
               bar_error);

         return(false);
        }

      if(latest_bar.time !=
         m_rates[0].time)
        {
         error_message =
            "Latest bar timestamp changed during current-bar update.";

         return(false);
        }

      m_rates[0] =
         latest_bar;

      m_refresh_sequence++;

      m_snapshot.new_bar_detected =
         false;

      if(!UpdateSnapshot())
        {
         error_message =
            "Market Data snapshot became invalid after current-bar update.";

         return(false);
        }

      m_statistics.current_bar_updates++;
      m_statistics.bars_copied++;
      m_statistics.last_success_time =
         m_snapshot.refresh_time;
      m_statistics.last_error = "";

      PublishMarketDataEvent(
         "MARKET_DATA_CURRENT_BAR_UPDATED",
         false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Convert raw cache record into public SFTSBar.                    |
   //+------------------------------------------------------------------+
   bool BuildBar(const int shift,
                 SFTSBar  &bar)
     {
      bar.Reset();

      const int count =
         ArraySize(m_rates);

      if(shift < 0 ||
         shift >= count)
         return(false);

      MqlRates rate =
         m_rates[shift];

      string validation_error = "";

      if(!ValidateRawRate(
            rate,
            validation_error))
         return(false);

      bar.symbol      = m_config.symbol;
      bar.timeframe   = m_config.timeframe;
      bar.shift       = shift;
      bar.time        = rate.time;
      bar.open        = rate.open;
      bar.high        = rate.high;
      bar.low         = rate.low;
      bar.close       = rate.close;
      bar.tick_volume = rate.tick_volume;
      bar.real_volume = rate.real_volume;
      bar.spread      = rate.spread;
      bar.current_bar = (shift == 0);
      bar.valid       = true;

      return(true);
     }

public:
                     CFTSMarketDataEngine()
     {
      m_runtime_context     = NULL;
      m_logger              = NULL;
      m_error_handler       = NULL;
      m_performance_monitor = NULL;
      m_event_bus           = NULL;

      m_configured = false;
      m_initialized= false;
      m_running    = false;

      m_refresh_sequence = 0;
      m_history_version  = 0;

      m_config.SetDefaults();
      m_snapshot.Reset();
      m_statistics.Reset();

      ArrayResize(m_rates,0);
      ArraySetAsSeries(m_rates,true);
     }

   //+------------------------------------------------------------------+
   //| Configure dependencies before Module Manager initialization.     |
   //+------------------------------------------------------------------+
   bool Configure(
      SFTSMarketDataConfig    &configuration,
      CFTSRuntimeContext      *runtime_context,
      CFTSLogger              *logger,
      CFTSErrorHandler        *error_handler,
      CFTSPerformanceMonitor  *performance_monitor,
      CFTSEventBus            *event_bus,
      string                  &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Market Data Engine is already initialized.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_config              = configuration;
      m_runtime_context     = runtime_context;
      m_logger              = logger;
      m_error_handler       = error_handler;
      m_performance_monitor = performance_monitor;
      m_event_bus           = event_bus;

      m_configured = true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| CFTSModule name.                                                |
   //+------------------------------------------------------------------+
   virtual string Name()
     {
      return("MarketDataEngine");
     }

   //+------------------------------------------------------------------+
   //| Initialize and load full history.                               |
   //+------------------------------------------------------------------+
   virtual bool Initialize(
      string &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Market Data Engine is already initialized.";

         return(false);
        }

      if(!m_configured)
        {
         error_message =
            "Market Data Engine has not been configured.";

         return(false);
        }

      if(!m_config.Validate(
            error_message))
         return(false);

      if(!ValidateRuntimeContext(
            error_message))
         return(false);

      m_snapshot.Reset();
      m_statistics.Reset();

      ArrayResize(m_rates,0);
      ArraySetAsSeries(m_rates,true);

      m_refresh_sequence = 0;
      m_history_version  = 0;
      m_running          = false;

      m_statistics.initialization_count++;
      m_statistics.initialization_time =
         SafeCurrentTime();

      if(m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "MarketData.FullLoad",
            "MarketDataEngine",
            m_config.refresh_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "MarketData.Refresh",
            "MarketDataEngine",
            m_config.refresh_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "MarketData.Validate",
            "MarketDataEngine",
            m_config.validation_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "MarketData.CacheRead",
            "MarketDataEngine",
            1000);
        }

      m_initialized = true;

      if(!LoadFullHistory(
            error_message,
            false))
        {
         m_initialized = false;

         return(ReportFailure(
            "Initialize.LoadFullHistory",
            error_message,
            GetLastError()));
        }

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "MarketDataEngine",
            StringFormat(
               "Market Data Engine initialized: symbol=%s timeframe=%s loaded=%d.",
               m_config.symbol,
               EnumToString(m_config.timeframe),
               m_snapshot.loaded_bars));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start controlled refresh operation.                             |
   //+------------------------------------------------------------------+
   virtual bool Start(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Market Data Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Market Data Engine is already running.";

         return(false);
        }

      m_running = true;

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "MarketDataEngine",
            "Market Data Engine started.");
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop automatic refresh usage.                                   |
   //+------------------------------------------------------------------+
   virtual bool Stop(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
         return(true);

      m_running = false;

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "MarketDataEngine",
            "Market Data Engine stopped.");
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Release cache and infrastructure references.                    |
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
            "MarketDataEngine",
            StringFormat(
               "Market Data Engine shutdown: %s",
               StatisticsText()));
        }

      m_running     = false;
      m_initialized = false;

      ArrayFree(m_rates);

      m_runtime_context     = NULL;
      m_logger              = NULL;
      m_error_handler       = NULL;
      m_performance_monitor = NULL;
      m_event_bus           = NULL;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Module health evaluation.                                       |
   //+------------------------------------------------------------------+
   virtual ENUM_FTS_MODULE_HEALTH HealthCheck(
      string &health_message)
     {
      health_message = "";

      if(!m_initialized)
        {
         health_message =
            "Market Data Engine is not initialized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_snapshot.valid)
        {
         health_message =
            "Market Data snapshot is invalid.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_snapshot.loaded_bars <
         m_config.minimum_required_bars)
        {
         health_message =
            "Market Data cache contains insufficient bars.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_config.require_symbol_synchronization &&
         !m_snapshot.synchronized)
        {
         health_message =
            "Market Data symbol is not synchronized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_statistics.invalid_bars > 0 ||
         m_statistics.duplicate_timestamps > 0 ||
         m_statistics.non_monotonic_timestamps > 0)
        {
         health_message =
            "Market Data cache contains validation warnings.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      health_message =
         "Market Data Engine is healthy.";

      return(
         FTS_MODULE_HEALTH_HEALTHY);
     }

   //+------------------------------------------------------------------+
   //| Reset cache and reload full history.                            |
   //+------------------------------------------------------------------+
   virtual bool Reset(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Market Data Engine is not initialized.";

         return(false);
        }

      const bool was_running =
         m_running;

      ArrayResize(m_rates,0);
      ArraySetAsSeries(m_rates,true);

      m_snapshot.Reset();
      m_statistics.Reset();

      m_refresh_sequence = 0;
      m_history_version  = 0;
      m_running          = was_running;

      m_statistics.initialization_count++;
      m_statistics.initialization_time =
         SafeCurrentTime();

      if(!LoadFullHistory(
            error_message,
            false))
        {
         return(ReportFailure(
            "Reset.LoadFullHistory",
            error_message,
            GetLastError()));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh latest data. Full reload occurs on a new bar.           |
   //+------------------------------------------------------------------+
   bool Refresh(string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Market Data Engine is not initialized.";

         return(false);
        }

      if(!m_running)
        {
         error_message =
            "Market Data Engine is not running.";

         return(false);
        }

      const ulong refresh_start =
         GetMicrosecondCount();

      m_statistics.refresh_attempts++;
      m_statistics.last_refresh_time =
         SafeCurrentTime();

      const int count =
         ArraySize(m_rates);

      if(count <= 0)
        {
         m_statistics.failed_refreshes++;

         error_message =
            "Market Data cache is empty.";

         RecordPerformance(
            "MarketData.Refresh",
            refresh_start,
            false);

         return(ReportFailure(
            "Refresh",
            error_message,
            1));
        }

      MqlRates latest[];
      ArraySetAsSeries(latest,true);

      ResetLastError();

      const int copied =
         CopyRates(
            m_config.symbol,
            m_config.timeframe,
            0,
            1,
            latest);

      if(copied != 1)
        {
         m_statistics.failed_refreshes++;

         error_message =
            StringFormat(
               "Unable to inspect latest bar. Copied=%d Error=%d.",
               copied,
               GetLastError());

         RecordPerformance(
            "MarketData.Refresh",
            refresh_start,
            false);

         return(ReportFailure(
            "Refresh.CopyLatest",
            error_message,
            GetLastError()));
        }

      const bool new_bar =
         (latest[0].time !=
          m_rates[0].time);

      bool succeeded = false;

      if(new_bar)
        {
         succeeded =
            LoadFullHistory(
               error_message,
               true);
        }
      else
        {
         succeeded =
            UpdateCurrentBar(
               latest[0],
               error_message);
        }

      if(!succeeded)
        {
         m_statistics.failed_refreshes++;

         RecordPerformance(
            "MarketData.Refresh",
            refresh_start,
            false);

         return(ReportFailure(
            new_bar ?
               "Refresh.NewBarReload" :
               "Refresh.CurrentBarUpdate",
            error_message,
            GetLastError()));
        }

      m_statistics.successful_refreshes++;
      m_statistics.last_success_time =
         SafeCurrentTime();

      RecordPerformance(
         "MarketData.Refresh",
         refresh_start,
         true);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Force complete reload regardless of current-bar timestamp.       |
   //+------------------------------------------------------------------+
   bool ReloadHistory(string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Market Data Engine is not initialized.";

         return(false);
        }

      return(
         LoadFullHistory(
            error_message,
            false));
     }

   //+------------------------------------------------------------------+
   //| Retrieve one validated bar by series shift.                     |
   //+------------------------------------------------------------------+
   bool GetBar(const int shift,
               SFTSBar  &bar)
     {
      const ulong read_start =
         GetMicrosecondCount();

      m_statistics.cache_reads++;

      const bool succeeded =
         BuildBar(
            shift,
            bar);

      if(!succeeded)
         m_statistics.rejected_cache_reads++;

      RecordPerformance(
         "MarketData.CacheRead",
         read_start,
         succeeded);

      return(succeeded);
     }

   //+------------------------------------------------------------------+
   //| Retrieve one raw MqlRates copy by series shift.                 |
   //+------------------------------------------------------------------+
   bool GetRate(const int shift,
                MqlRates &rate)
     {
      ZeroMemory(rate);

      m_statistics.cache_reads++;

      const int count =
         ArraySize(m_rates);

      if(shift < 0 ||
         shift >= count)
        {
         m_statistics.rejected_cache_reads++;
         return(false);
        }

      rate = m_rates[shift];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy a bounded range into caller-owned dynamic array.           |
   //+------------------------------------------------------------------+
   bool CopyCachedRates(const int start_shift,
                        const int requested_count,
                        MqlRates &output[])
     {
      ArrayResize(output,0);
      ArraySetAsSeries(output,true);

      m_statistics.cache_reads++;

      const int cache_count =
         ArraySize(m_rates);

      if(start_shift < 0 ||
         requested_count <= 0 ||
         start_shift >= cache_count)
        {
         m_statistics.rejected_cache_reads++;
         return(false);
        }

      const int available =
         cache_count-start_shift;

      const int copy_count =
         MathMin(
            requested_count,
            available);

      if(copy_count <= 0)
        {
         m_statistics.rejected_cache_reads++;
         return(false);
        }

      ArrayResize(output,copy_count);
      ArraySetAsSeries(output,true);

      for(int i = 0;
          i < copy_count;
          i++)
        {
         output[i] =
            m_rates[start_shift+i];
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy validated SFTSBar objects into caller-owned array.          |
   //+------------------------------------------------------------------+
   bool CopyBars(const int start_shift,
                 const int requested_count,
                 SFTSBar  &output[])
     {
      ArrayResize(output,0);

      m_statistics.cache_reads++;

      const int cache_count =
         ArraySize(m_rates);

      if(start_shift < 0 ||
         requested_count <= 0 ||
         start_shift >= cache_count)
        {
         m_statistics.rejected_cache_reads++;
         return(false);
        }

      const int available =
         cache_count-start_shift;

      const int copy_count =
         MathMin(
            requested_count,
            available);

      if(copy_count <= 0)
        {
         m_statistics.rejected_cache_reads++;
         return(false);
        }

      ArrayResize(output,copy_count);

      for(int i = 0;
          i < copy_count;
          i++)
        {
         if(!BuildBar(
               start_shift+i,
               output[i]))
           {
            ArrayResize(output,0);
            m_statistics.rejected_cache_reads++;
            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find exact cached shift for a timestamp.                         |
   //+------------------------------------------------------------------+
   int FindBarShift(const datetime bar_time)
     {
      if(bar_time <= 0)
         return(-1);

      const int count =
         ArraySize(m_rates);

      int left  = 0;
      int right = count-1;

      while(left <= right)
        {
         const int middle =
            left+((right-left)/2);

         const datetime middle_time =
            m_rates[middle].time;

         if(middle_time == bar_time)
            return(middle);

         if(middle_time > bar_time)
            left = middle+1;
         else
            right = middle-1;
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Determine whether a shift exists.                               |
   //+------------------------------------------------------------------+
   bool HasBar(const int shift)
     {
      return(
         shift >= 0 &&
         shift < ArraySize(m_rates));
     }

   //+------------------------------------------------------------------+
   //| Return loaded cache size.                                       |
   //+------------------------------------------------------------------+
   int BarCount()
     {
      return(ArraySize(m_rates));
     }

   //+------------------------------------------------------------------+
   //| Return analysis-usable bar count.                               |
   //+------------------------------------------------------------------+
   int UsableBarCount()
     {
      return(m_snapshot.usable_bars);
     }

   //+------------------------------------------------------------------+
   //| Return first allowed analysis shift.                            |
   //+------------------------------------------------------------------+
   int FirstUsableShift()
     {
      if(m_config.include_current_bar)
         return(0);

      return(1);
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
   //| Return cache validity.                                          |
   //+------------------------------------------------------------------+
   bool IsValid()
     {
      return(m_snapshot.valid);
     }

   //+------------------------------------------------------------------+
   //| Return public snapshot copy.                                    |
   //+------------------------------------------------------------------+
   SFTSMarketDataSnapshot Snapshot()
     {
      return(m_snapshot);
     }

   //+------------------------------------------------------------------+
   //| Return statistics copy.                                         |
   //+------------------------------------------------------------------+
   SFTSMarketDataStatistics Statistics()
     {
      return(m_statistics);
     }

   //+------------------------------------------------------------------+
   //| Return concise market-data summary.                             |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      return(StringFormat(
         "symbol=%s timeframe=%s requested=%d loaded=%d usable=%d current=%s closed=%s oldest=%s refresh_sequence=%I64u history_version=%I64u synchronized=%s new_bar=%s valid=%s",
         m_snapshot.symbol,
         EnumToString(m_snapshot.timeframe),
         m_snapshot.requested_bars,
         m_snapshot.loaded_bars,
         m_snapshot.usable_bars,
         TimeToString(
            m_snapshot.current_bar_time,
            TIME_DATE|TIME_SECONDS),
         TimeToString(
            m_snapshot.last_closed_bar_time,
            TIME_DATE|TIME_SECONDS),
         TimeToString(
            m_snapshot.oldest_bar_time,
            TIME_DATE|TIME_SECONDS),
         m_snapshot.refresh_sequence,
         m_snapshot.history_version,
         m_snapshot.synchronized ?
            "true" : "false",
         m_snapshot.new_bar_detected ?
            "true" : "false",
         m_snapshot.valid ?
            "true" : "false"));
     }

   //+------------------------------------------------------------------+
   //| Return diagnostic statistics text.                              |
   //+------------------------------------------------------------------+
   string StatisticsText()
     {
      return(StringFormat(
         "full_attempts=%I64u full_success=%I64u full_failure=%I64u full_rate=%.2f%% refresh_attempts=%I64u refresh_success=%I64u refresh_failure=%I64u refresh_rate=%.2f%% current_updates=%I64u new_bar_reloads=%I64u bars_copied=%I64u validated=%I64u invalid=%I64u duplicates=%I64u non_monotonic=%I64u gaps=%I64u reads=%I64u rejected_reads=%I64u refresh_events=%I64u new_bar_events=%I64u publication_failures=%I64u last_error=%s",
         m_statistics.full_load_attempts,
         m_statistics.successful_full_loads,
         m_statistics.failed_full_loads,
         m_statistics.FullLoadSuccessRatePercent(),
         m_statistics.refresh_attempts,
         m_statistics.successful_refreshes,
         m_statistics.failed_refreshes,
         m_statistics.RefreshSuccessRatePercent(),
         m_statistics.current_bar_updates,
         m_statistics.new_bar_reloads,
         m_statistics.bars_copied,
         m_statistics.bars_validated,
         m_statistics.invalid_bars,
         m_statistics.duplicate_timestamps,
         m_statistics.non_monotonic_timestamps,
         m_statistics.abnormal_gaps,
         m_statistics.cache_reads,
         m_statistics.rejected_cache_reads,
         m_statistics.published_refresh_events,
         m_statistics.published_new_bar_events,
         m_statistics.publication_failures,
         m_statistics.last_error));
     }
  };

#endif