#ifndef FTS_LOGGER_MQH
#define FTS_LOGGER_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>

//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_Logger.mqh                                          |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Log-output destination flags.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_LOG_SINK
  {
   FTS_LOG_SINK_NONE     = 0,
   FTS_LOG_SINK_TERMINAL = 1,
   FTS_LOG_SINK_FILE     = 2,
   FTS_LOG_SINK_BOTH     = 3
  };

//+------------------------------------------------------------------+
//| Diagnostic category.                                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_LOG_CATEGORY
  {
   FTS_CATEGORY_GENERAL       = 0,
   FTS_CATEGORY_LIFECYCLE     = 1,
   FTS_CATEGORY_CONFIGURATION = 2,
   FTS_CATEGORY_MARKET_DATA   = 3,
   FTS_CATEGORY_SIGNAL        = 4,
   FTS_CATEGORY_RISK          = 5,
   FTS_CATEGORY_EXECUTION     = 6,
   FTS_CATEGORY_TRADE         = 7,
   FTS_CATEGORY_PERFORMANCE   = 8,
   FTS_CATEGORY_TEST          = 9
  };

//+------------------------------------------------------------------+
//| Logger configuration.                                            |
//+------------------------------------------------------------------+
struct SFTSLogConfiguration
  {
   bool               enabled;
   ENUM_FTS_LOG_LEVEL minimum_level;
   ENUM_FTS_LOG_SINK  sink;
   string             file_name;
   bool               flush_after_write;
   bool               include_timestamp;
   bool               include_microseconds;
   bool               include_symbol;
   bool               include_timeframe;
   bool               suppress_duplicates;
   int                duplicate_window_seconds;
   bool               enable_rate_limit;
   int                maximum_messages_per_window;
   int                rate_window_seconds;
   bool               fail_initialization_on_file_error;

   void SetDefaults()
     {
      enabled                           = true;
      minimum_level                     = FTS_LOG_INFO;
      sink                              = FTS_LOG_SINK_TERMINAL;
      file_name                         = "Failure_To_Success.log";
      flush_after_write                 = false;
      include_timestamp                 = true;
      include_microseconds              = false;
      include_symbol                    = true;
      include_timeframe                 = true;
      suppress_duplicates               = true;
      duplicate_window_seconds          = 5;
      enable_rate_limit                 = true;
      maximum_messages_per_window       = 1000;
      rate_window_seconds               = 60;
      fail_initialization_on_file_error = false;
     }

   bool Validate(string &error_message)
     {
      error_message = "";

      if((int)minimum_level < (int)FTS_LOG_DEBUG ||
         (int)minimum_level > (int)FTS_LOG_FATAL)
        {
         error_message = "Invalid minimum log level.";
         return(false);
        }

      if((int)sink < (int)FTS_LOG_SINK_NONE ||
         (int)sink > (int)FTS_LOG_SINK_BOTH)
        {
         error_message = "Invalid logging sink.";
         return(false);
        }

      if((sink == FTS_LOG_SINK_FILE ||
          sink == FTS_LOG_SINK_BOTH) &&
         StringLen(file_name) == 0)
        {
         error_message = "File name is required for file logging.";
         return(false);
        }

      if(duplicate_window_seconds < 0 ||
         duplicate_window_seconds > 86400)
        {
         error_message =
            "Duplicate window must be between 0 and 86400 seconds.";
         return(false);
        }

      if(maximum_messages_per_window < 1 ||
         maximum_messages_per_window > 1000000)
        {
         error_message =
            "Maximum messages per window must be between 1 and 1000000.";
         return(false);
        }

      if(rate_window_seconds < 1 ||
         rate_window_seconds > 86400)
        {
         error_message =
            "Rate window must be between 1 and 86400 seconds.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Structured log record.                                           |
//+------------------------------------------------------------------+
struct SFTSLogRecord
  {
   datetime              timestamp;
   ulong                 microsecond_counter;
   ENUM_FTS_LOG_LEVEL    level;
   ENUM_FTS_LOG_CATEGORY category;
   string                component;
   string                symbol;
   ENUM_TIMEFRAMES       timeframe;
   int                   error_code;
   string                message;

   void Reset()
     {
      timestamp           = 0;
      microsecond_counter = 0;
      level               = FTS_LOG_INFO;
      category            = FTS_CATEGORY_GENERAL;
      component           = "";
      symbol              = "";
      timeframe           = PERIOD_CURRENT;
      error_code           = 0;
      message             = "";
     }
  };

//+------------------------------------------------------------------+
//| Logger diagnostic counters.                                      |
//+------------------------------------------------------------------+
struct SFTSDiagnosticCounters
  {
   ulong attempted_messages;
   ulong emitted_messages;
   ulong terminal_messages;
   ulong file_messages;
   ulong filtered_messages;
   ulong duplicate_messages;
   ulong rate_limited_messages;
   ulong invalid_messages;
   ulong file_write_failures;
   ulong debug_messages;
   ulong info_messages;
   ulong warning_messages;
   ulong error_messages;
   ulong fatal_messages;

   void Reset()
     {
      attempted_messages     = 0;
      emitted_messages       = 0;
      terminal_messages      = 0;
      file_messages          = 0;
      filtered_messages      = 0;
      duplicate_messages     = 0;
      rate_limited_messages  = 0;
      invalid_messages       = 0;
      file_write_failures    = 0;
      debug_messages         = 0;
      info_messages          = 0;
      warning_messages       = 0;
      error_messages         = 0;
      fatal_messages         = 0;
     }
  };

//+------------------------------------------------------------------+
//| Captured terminal/runtime error.                                  |
//+------------------------------------------------------------------+
struct SFTSErrorSnapshot
  {
   int      error_code;
   datetime timestamp;
   string   context;

   void Reset()
     {
      error_code = 0;
      timestamp  = 0;
      context    = "";
     }

   void Capture(const string operation_context)
     {
      error_code = GetLastError();
      timestamp  = TimeCurrent();
      context    = operation_context;
     }

   bool HasError()
     {
      return(error_code != 0);
     }
  };

//+------------------------------------------------------------------+
//| Logging and diagnostics service.                                 |
//+------------------------------------------------------------------+
class CFTSLogger
  {
private:
   SFTSLogConfiguration  m_config;
   SFTSDiagnosticCounters m_counters;

   bool                  m_initialized;
   int                   m_file_handle;
   string                m_default_component;

   string                m_last_message;
   string                m_last_component;
   ENUM_FTS_LOG_LEVEL    m_last_level;
   datetime              m_last_message_time;

   datetime              m_rate_window_start;
   int                   m_rate_window_count;

   string LevelToString(const ENUM_FTS_LOG_LEVEL level)
     {
      switch(level)
        {
         case FTS_LOG_DEBUG:
            return("DEBUG");

         case FTS_LOG_INFO:
            return("INFO");

         case FTS_LOG_WARN:
            return("WARN");

         case FTS_LOG_ERROR:
            return("ERROR");

         case FTS_LOG_FATAL:
            return("FATAL");
        }

      return("UNKNOWN");
     }

   string CategoryToString(const ENUM_FTS_LOG_CATEGORY category)
     {
      switch(category)
        {
         case FTS_CATEGORY_GENERAL:
            return("GENERAL");

         case FTS_CATEGORY_LIFECYCLE:
            return("LIFECYCLE");

         case FTS_CATEGORY_CONFIGURATION:
            return("CONFIG");

         case FTS_CATEGORY_MARKET_DATA:
            return("MARKET_DATA");

         case FTS_CATEGORY_SIGNAL:
            return("SIGNAL");

         case FTS_CATEGORY_RISK:
            return("RISK");

         case FTS_CATEGORY_EXECUTION:
            return("EXECUTION");

         case FTS_CATEGORY_TRADE:
            return("TRADE");

         case FTS_CATEGORY_PERFORMANCE:
            return("PERFORMANCE");

         case FTS_CATEGORY_TEST:
            return("TEST");
        }

      return("UNKNOWN");
     }

   void CountLevel(const ENUM_FTS_LOG_LEVEL level)
     {
      switch(level)
        {
         case FTS_LOG_DEBUG:
            m_counters.debug_messages++;
            break;

         case FTS_LOG_INFO:
            m_counters.info_messages++;
            break;

         case FTS_LOG_WARN:
            m_counters.warning_messages++;
            break;

         case FTS_LOG_ERROR:
            m_counters.error_messages++;
            break;

         case FTS_LOG_FATAL:
            m_counters.fatal_messages++;
            break;
        }
     }

   bool UsesTerminalSink()
     {
      return(m_config.sink == FTS_LOG_SINK_TERMINAL ||
             m_config.sink == FTS_LOG_SINK_BOTH);
     }

   bool UsesFileSink()
     {
      return(m_config.sink == FTS_LOG_SINK_FILE ||
             m_config.sink == FTS_LOG_SINK_BOTH);
     }

   bool IsRateLimited(const datetime current_time)
     {
      if(!m_config.enable_rate_limit)
         return(false);

      if(m_rate_window_start == 0)
        {
         m_rate_window_start = current_time;
         m_rate_window_count = 0;
        }

      if(current_time - m_rate_window_start >=
         m_config.rate_window_seconds)
        {
         m_rate_window_start = current_time;
         m_rate_window_count = 0;
        }

      if(m_rate_window_count >=
         m_config.maximum_messages_per_window)
         return(true);

      m_rate_window_count++;
      return(false);
     }

   bool IsDuplicate(const ENUM_FTS_LOG_LEVEL level,
                    const string             component,
                    const string             message,
                    const datetime           current_time)
     {
      if(!m_config.suppress_duplicates)
         return(false);

      if(m_config.duplicate_window_seconds <= 0)
         return(false);

      if(level != m_last_level)
         return(false);

      if(component != m_last_component)
         return(false);

      if(message != m_last_message)
         return(false);

      if(current_time - m_last_message_time >
         m_config.duplicate_window_seconds)
         return(false);

      return(true);
     }

   void UpdateLastMessage(const ENUM_FTS_LOG_LEVEL level,
                          const string             component,
                          const string             message,
                          const datetime           current_time)
     {
      m_last_level        = level;
      m_last_component    = component;
      m_last_message      = message;
      m_last_message_time = current_time;
     }

   string FormatRecord(SFTSLogRecord &record)
     {
      string output = "[Failure_To_Success]";

      if(m_config.include_timestamp)
        {
         output +=
            "[" +
            TimeToString(record.timestamp,
                         TIME_DATE | TIME_SECONDS) +
            "]";
        }

      if(m_config.include_microseconds)
        {
         output +=
            "[US=" +
            (string)record.microsecond_counter +
            "]";
        }

      output +=
         "[" + LevelToString(record.level) + "]";

      output +=
         "[" + CategoryToString(record.category) + "]";

      output +=
         "[" + record.component + "]";

      if(m_config.include_symbol &&
         StringLen(record.symbol) > 0)
        {
         output +=
            "[" + record.symbol + "]";
        }

      if(m_config.include_timeframe)
        {
         output +=
            "[" + EnumToString(record.timeframe) + "]";
        }

      if(record.error_code != 0)
        {
         output +=
            "[ERROR_CODE=" +
            IntegerToString(record.error_code) +
            "]";
        }

      output += " " + record.message;

      return(output);
     }

   bool WriteToFile(const string line)
     {
      if(m_file_handle == INVALID_HANDLE)
        {
         m_counters.file_write_failures++;
         return(false);
        }

      const uint written =
         FileWriteString(m_file_handle,line + "\r\n");

      if(written == 0)
        {
         m_counters.file_write_failures++;
         return(false);
        }

      m_counters.file_messages++;

      if(m_config.flush_after_write)
         FileFlush(m_file_handle);

      return(true);
     }

   bool OpenLogFile(string &error_message)
     {
      error_message = "";

      ResetLastError();

      m_file_handle =
         FileOpen(m_config.file_name,
                  FILE_READ |
                  FILE_WRITE |
                  FILE_TXT |
                  FILE_ANSI |
                  FILE_SHARE_READ |
                  FILE_SHARE_WRITE);

      if(m_file_handle == INVALID_HANDLE)
        {
         const int error_code = GetLastError();

         error_message =
            StringFormat("Unable to open log file '%s'. Error=%d.",
                         m_config.file_name,
                         error_code);

         return(false);
        }

      if(!FileSeek(m_file_handle,0,SEEK_END))
        {
         const int error_code = GetLastError();

         FileClose(m_file_handle);
         m_file_handle = INVALID_HANDLE;

         error_message =
            StringFormat("Unable to seek to end of log file. Error=%d.",
                         error_code);

         return(false);
        }

      return(true);
     }

public:
                     CFTSLogger()
     {
      m_initialized       = false;
      m_file_handle       = INVALID_HANDLE;
      m_default_component = "Core";

      m_last_message      = "";
      m_last_component    = "";
      m_last_level        = FTS_LOG_INFO;
      m_last_message_time = 0;

      m_rate_window_start = 0;
      m_rate_window_count = 0;

      m_config.SetDefaults();
      m_counters.Reset();
     }

                    ~CFTSLogger()
     {
      Shutdown();
     }

   bool Initialize(SFTSLogConfiguration &configuration,
                   const string          default_component,
                   string               &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message = "Logger is already initialized.";
         return(false);
        }

      if(!configuration.Validate(error_message))
         return(false);

      if(StringLen(default_component) == 0)
        {
         error_message = "Default component cannot be empty.";
         return(false);
        }

      m_config            = configuration;
      m_default_component = default_component;
      m_counters.Reset();

      m_last_message      = "";
      m_last_component    = "";
      m_last_level        = FTS_LOG_INFO;
      m_last_message_time = 0;

      m_rate_window_start = 0;
      m_rate_window_count = 0;

      if(m_config.enabled && UsesFileSink())
        {
         if(!OpenLogFile(error_message))
           {
            if(m_config.fail_initialization_on_file_error)
               return(false);

            PrintFormat("[Failure_To_Success][WARN][LOGGER] %s",
                        error_message);

            if(m_config.sink == FTS_LOG_SINK_BOTH)
               m_config.sink = FTS_LOG_SINK_TERMINAL;
            else
               m_config.sink = FTS_LOG_SINK_NONE;
           }
        }

      m_initialized = true;

      Log(FTS_LOG_INFO,
          FTS_CATEGORY_LIFECYCLE,
          m_default_component,
          "Logger initialized.",
          0,
          _Symbol,
          (ENUM_TIMEFRAMES)_Period);

      return(true);
     }

   void Shutdown()
     {
      if(!m_initialized &&
         m_file_handle == INVALID_HANDLE)
         return;

      if(m_initialized)
        {
         Log(FTS_LOG_INFO,
             FTS_CATEGORY_LIFECYCLE,
             m_default_component,
             "Logger shutting down.",
             0,
             _Symbol,
             (ENUM_TIMEFRAMES)_Period);
        }

      if(m_file_handle != INVALID_HANDLE)
        {
         FileFlush(m_file_handle);
         FileClose(m_file_handle);
         m_file_handle = INVALID_HANDLE;
        }

      m_initialized = false;
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool ShouldLog(const ENUM_FTS_LOG_LEVEL level)
     {
      if(!m_initialized)
         return(false);

      if(!m_config.enabled)
         return(false);

      return((int)level >=
             (int)m_config.minimum_level);
     }

   bool Log(const ENUM_FTS_LOG_LEVEL    level,
            const ENUM_FTS_LOG_CATEGORY category,
            const string                component,
            const string                message,
            const int                   error_code,
            const string                symbol,
            const ENUM_TIMEFRAMES       timeframe)
     {
      m_counters.attempted_messages++;

      if(!m_initialized ||
         !m_config.enabled)
        {
         m_counters.filtered_messages++;
         return(false);
        }

      if((int)level < (int)m_config.minimum_level)
        {
         m_counters.filtered_messages++;
         return(false);
        }

      if(StringLen(component) == 0 ||
         StringLen(message) == 0)
        {
         m_counters.invalid_messages++;
         return(false);
        }

      const datetime current_time = TimeCurrent();

      if(IsDuplicate(level,
                     component,
                     message,
                     current_time))
        {
         m_counters.duplicate_messages++;
         return(false);
        }

      if(IsRateLimited(current_time))
        {
         m_counters.rate_limited_messages++;
         return(false);
        }

      SFTSLogRecord record;
      record.Reset();

      record.timestamp           = current_time;
      record.microsecond_counter = GetMicrosecondCount();
      record.level               = level;
      record.category            = category;
      record.component           = component;
      record.symbol              = symbol;
      record.timeframe           = timeframe;
      record.error_code           = error_code;
      record.message             = message;

      const string formatted = FormatRecord(record);

      bool emitted = false;

      if(UsesTerminalSink())
        {
         Print(formatted);
         m_counters.terminal_messages++;
         emitted = true;
        }

      if(UsesFileSink())
        {
         if(WriteToFile(formatted))
            emitted = true;
        }

      if(!emitted)
         return(false);

      m_counters.emitted_messages++;
      CountLevel(level);

      UpdateLastMessage(level,
                        component,
                        message,
                        current_time);

      return(true);
     }

   bool Log(const ENUM_FTS_LOG_LEVEL    level,
            const ENUM_FTS_LOG_CATEGORY category,
            const string                component,
            const string                message)
     {
      return(Log(level,
                 category,
                 component,
                 message,
                 0,
                 _Symbol,
                 (ENUM_TIMEFRAMES)_Period));
     }

   bool Log(const ENUM_FTS_LOG_LEVEL    level,
            const ENUM_FTS_LOG_CATEGORY category,
            const string                message)
     {
      return(Log(level,
                 category,
                 m_default_component,
                 message,
                 0,
                 _Symbol,
                 (ENUM_TIMEFRAMES)_Period));
     }

   bool Debug(const ENUM_FTS_LOG_CATEGORY category,
              const string                component,
              const string                message)
     {
      return(Log(FTS_LOG_DEBUG,
                 category,
                 component,
                 message));
     }

   bool Info(const ENUM_FTS_LOG_CATEGORY category,
             const string                component,
             const string                message)
     {
      return(Log(FTS_LOG_INFO,
                 category,
                 component,
                 message));
     }

   bool Warn(const ENUM_FTS_LOG_CATEGORY category,
             const string                component,
             const string                message)
     {
      return(Log(FTS_LOG_WARN,
                 category,
                 component,
                 message));
     }

   bool Error(const ENUM_FTS_LOG_CATEGORY category,
              const string                component,
              const string                message,
              const int                   error_code)
     {
      return(Log(FTS_LOG_ERROR,
                 category,
                 component,
                 message,
                 error_code,
                 _Symbol,
                 (ENUM_TIMEFRAMES)_Period));
     }

   bool Fatal(const ENUM_FTS_LOG_CATEGORY category,
              const string                component,
              const string                message,
              const int                   error_code)
     {
      return(Log(FTS_LOG_FATAL,
                 category,
                 component,
                 message,
                 error_code,
                 _Symbol,
                 (ENUM_TIMEFRAMES)_Period));
     }

   bool LogLastError(const ENUM_FTS_LOG_CATEGORY category,
                     const string                component,
                     const string                operation)
     {
      const int error_code = GetLastError();

      return(Error(category,
                   component,
                   StringFormat("%s failed.",operation),
                   error_code));
     }

   void Flush()
     {
      if(m_file_handle != INVALID_HANDLE)
         FileFlush(m_file_handle);
     }

   SFTSDiagnosticCounters Counters()
     {
      return(m_counters);
     }

   string CountersSummary()
     {
      return(StringFormat(
         "attempted=%I64u emitted=%I64u filtered=%I64u duplicates=%I64u rate_limited=%I64u invalid=%I64u terminal=%I64u file=%I64u file_failures=%I64u",
         m_counters.attempted_messages,
         m_counters.emitted_messages,
         m_counters.filtered_messages,
         m_counters.duplicate_messages,
         m_counters.rate_limited_messages,
         m_counters.invalid_messages,
         m_counters.terminal_messages,
         m_counters.file_messages,
         m_counters.file_write_failures));
     }
  };

//+------------------------------------------------------------------+
//| Operation performance timer.                                     |
//+------------------------------------------------------------------+
class CFTSOperationTimer
  {
private:
   CFTSLogger            *m_logger;
   string                 m_component;
   string                 m_operation;
   ENUM_FTS_LOG_LEVEL     m_level;
   ENUM_FTS_LOG_CATEGORY  m_category;
   ulong                  m_start_microseconds;
   ulong                  m_elapsed_microseconds;
   bool                   m_running;

public:
                     CFTSOperationTimer()
     {
      m_logger               = NULL;
      m_component            = "";
      m_operation            = "";
      m_level                = FTS_LOG_DEBUG;
      m_category             = FTS_CATEGORY_PERFORMANCE;
      m_start_microseconds   = 0;
      m_elapsed_microseconds = 0;
      m_running              = false;
     }

   void Configure(CFTSLogger            *logger,
                  const string           component,
                  const string           operation,
                  const ENUM_FTS_LOG_LEVEL level,
                  const ENUM_FTS_LOG_CATEGORY category)
     {
      m_logger    = logger;
      m_component = component;
      m_operation = operation;
      m_level     = level;
      m_category  = category;
     }

   bool Start()
     {
      if(m_running)
         return(false);

      if(StringLen(m_component) == 0 ||
         StringLen(m_operation) == 0)
         return(false);

      m_start_microseconds   = GetMicrosecondCount();
      m_elapsed_microseconds = 0;
      m_running              = true;

      return(true);
     }

   bool Stop(const bool write_log)
     {
      if(!m_running)
         return(false);

      m_elapsed_microseconds =
         GetMicrosecondCount() -
         m_start_microseconds;

      m_running = false;

      if(write_log &&
         m_logger != NULL)
        {
         m_logger.Log(
            m_level,
            m_category,
            m_component,
            StringFormat("%s completed in %I64u microseconds.",
                         m_operation,
                         m_elapsed_microseconds));
        }

      return(true);
     }

   bool IsRunning()
     {
      return(m_running);
     }

   ulong ElapsedMicroseconds()
     {
      if(m_running)
         return(GetMicrosecondCount() -
                m_start_microseconds);

      return(m_elapsed_microseconds);
     }

   void Reset()
     {
      m_start_microseconds   = 0;
      m_elapsed_microseconds = 0;
      m_running              = false;
     }
  };

#endif