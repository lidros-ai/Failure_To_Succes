#ifndef FTS_ERROR_MQH
#define FTS_ERROR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>

//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_Error.mqh                                           |
//| Phase:   4 - Error Handling Framework                            |
//| Purpose: Classification, retries, circuit breaking and recovery. |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Error origin.                                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_ERROR_SOURCE
  {
   FTS_ERROR_SOURCE_UNKNOWN       = 0,
   FTS_ERROR_SOURCE_CONFIGURATION = 1,
   FTS_ERROR_SOURCE_RUNTIME       = 2,
   FTS_ERROR_SOURCE_TERMINAL      = 3,
   FTS_ERROR_SOURCE_MARKET_DATA   = 4,
   FTS_ERROR_SOURCE_INDICATOR     = 5,
   FTS_ERROR_SOURCE_FILE          = 6,
   FTS_ERROR_SOURCE_NETWORK       = 7,
   FTS_ERROR_SOURCE_TRADE_SERVER  = 8,
   FTS_ERROR_SOURCE_EXECUTION     = 9,
   FTS_ERROR_SOURCE_RISK          = 10,
   FTS_ERROR_SOURCE_INTERNAL      = 11
  };

//+------------------------------------------------------------------+
//| Error severity.                                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_ERROR_SEVERITY
  {
   FTS_ERROR_SEVERITY_INFO        = 0,
   FTS_ERROR_SEVERITY_WARNING     = 1,
   FTS_ERROR_SEVERITY_RECOVERABLE = 2,
   FTS_ERROR_SEVERITY_CRITICAL    = 3,
   FTS_ERROR_SEVERITY_FATAL       = 4
  };

//+------------------------------------------------------------------+
//| Recoverability classification.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERABILITY
  {
   FTS_RECOVERY_UNKNOWN       = 0,
   FTS_RECOVERY_NOT_REQUIRED  = 1,
   FTS_RECOVERY_RETRYABLE     = 2,
   FTS_RECOVERY_REINITIALIZE  = 3,
   FTS_RECOVERY_NON_RECOVERABLE = 4
  };

//+------------------------------------------------------------------+
//| Recovery action returned to the caller.                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_ACTION
  {
   FTS_ACTION_NONE            = 0,
   FTS_ACTION_CONTINUE        = 1,
   FTS_ACTION_RETRY           = 2,
   FTS_ACTION_RETRY_WITH_DELAY= 3,
   FTS_ACTION_ABORT_OPERATION = 4,
   FTS_ACTION_REINITIALIZE    = 5,
   FTS_ACTION_DISABLE_MODULE  = 6,
   FTS_ACTION_DISABLE_TRADING = 7,
   FTS_ACTION_SHUTDOWN_RUNTIME= 8
  };

//+------------------------------------------------------------------+
//| Retry strategy.                                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_RETRY_STRATEGY
  {
   FTS_RETRY_NONE        = 0,
   FTS_RETRY_IMMEDIATE   = 1,
   FTS_RETRY_FIXED       = 2,
   FTS_RETRY_LINEAR      = 3,
   FTS_RETRY_EXPONENTIAL = 4
  };

//+------------------------------------------------------------------+
//| Circuit-breaker state.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_CIRCUIT_STATE
  {
   FTS_CIRCUIT_CLOSED    = 0,
   FTS_CIRCUIT_OPEN      = 1,
   FTS_CIRCUIT_HALF_OPEN = 2
  };

//+------------------------------------------------------------------+
//| Retry policy.                                                    |
//+------------------------------------------------------------------+
struct SFTSRetryPolicy
  {
   ENUM_FTS_RETRY_STRATEGY strategy;
   int                     maximum_attempts;
   int                     initial_delay_milliseconds;
   int                     linear_increment_milliseconds;
   int                     maximum_delay_milliseconds;

   void SetDefaults()
     {
      strategy                      = FTS_RETRY_EXPONENTIAL;
      maximum_attempts              = 3;
      initial_delay_milliseconds    = 250;
      linear_increment_milliseconds = 250;
      maximum_delay_milliseconds    = 5000;
     }

   bool Validate(string &error_message)
     {
      error_message = "";

      if((int)strategy < (int)FTS_RETRY_NONE ||
         (int)strategy > (int)FTS_RETRY_EXPONENTIAL)
        {
         error_message = "Invalid retry strategy.";
         return(false);
        }

      if(maximum_attempts < 0 || maximum_attempts > 100)
        {
         error_message =
            "Maximum retry attempts must be between 0 and 100.";
         return(false);
        }

      if(initial_delay_milliseconds < 0 ||
         initial_delay_milliseconds > 600000)
        {
         error_message =
            "Initial retry delay must be between 0 and 600000 milliseconds.";
         return(false);
        }

      if(linear_increment_milliseconds < 0 ||
         linear_increment_milliseconds > 600000)
        {
         error_message =
            "Linear increment must be between 0 and 600000 milliseconds.";
         return(false);
        }

      if(maximum_delay_milliseconds < 0 ||
         maximum_delay_milliseconds > 3600000)
        {
         error_message =
            "Maximum retry delay must be between 0 and 3600000 milliseconds.";
         return(false);
        }

      if(maximum_delay_milliseconds <
         initial_delay_milliseconds)
        {
         error_message =
            "Maximum retry delay cannot be lower than the initial delay.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Circuit-breaker configuration.                                   |
//+------------------------------------------------------------------+
struct SFTSCircuitBreakerConfig
  {
   bool enabled;
   int  failure_threshold;
   int  recovery_timeout_seconds;
   int  half_open_maximum_probes;

   void SetDefaults()
     {
      enabled                   = true;
      failure_threshold         = 5;
      recovery_timeout_seconds  = 60;
      half_open_maximum_probes  = 1;
     }

   bool Validate(string &error_message)
     {
      error_message = "";

      if(failure_threshold < 1 ||
         failure_threshold > 100000)
        {
         error_message =
            "Circuit failure threshold must be between 1 and 100000.";
         return(false);
        }

      if(recovery_timeout_seconds < 1 ||
         recovery_timeout_seconds > 86400)
        {
         error_message =
            "Circuit recovery timeout must be between 1 and 86400 seconds.";
         return(false);
        }

      if(half_open_maximum_probes < 1 ||
         half_open_maximum_probes > 100)
        {
         error_message =
            "Half-open probes must be between 1 and 100.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Complete error-handler configuration.                            |
//+------------------------------------------------------------------+
struct SFTSErrorHandlingConfig
  {
   bool                    enabled;
   bool                    log_errors;
   bool                    capture_terminal_error;
   bool                    open_circuit_on_critical;
   bool                    disable_trading_on_fatal;
   SFTSRetryPolicy         retry_policy;
   SFTSCircuitBreakerConfig circuit_breaker;

   void SetDefaults()
     {
      enabled                  = true;
      log_errors               = true;
      capture_terminal_error   = true;
      open_circuit_on_critical = true;
      disable_trading_on_fatal = true;

      retry_policy.SetDefaults();
      circuit_breaker.SetDefaults();
     }

   bool Validate(string &error_message)
     {
      error_message = "";

      if(!retry_policy.Validate(error_message))
         return(false);

      if(!circuit_breaker.Validate(error_message))
         return(false);

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Error context.                                                   |
//+------------------------------------------------------------------+
struct SFTSErrorContext
  {
   string               module;
   string               operation;
   string               symbol;
   ENUM_TIMEFRAMES      timeframe;
   ENUM_FTS_ERROR_SOURCE source;
   datetime             timestamp;
   int                  attempt_number;
   string               details;

   void Reset()
     {
      module         = "";
      operation      = "";
      symbol         = "";
      timeframe      = PERIOD_CURRENT;
      source         = FTS_ERROR_SOURCE_UNKNOWN;
      timestamp      = 0;
      attempt_number = 0;
      details        = "";
     }

   bool Validate()
     {
      if(StringLen(module) == 0)
         return(false);

      if(StringLen(operation) == 0)
         return(false);

      if(attempt_number < 0)
         return(false);

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Structured error record.                                         |
//+------------------------------------------------------------------+
struct SFTSErrorRecord
  {
   ulong                     sequence_id;
   int                       error_code;
   string                    description;
   ENUM_FTS_ERROR_SEVERITY   severity;
   ENUM_FTS_RECOVERABILITY   recoverability;
   ENUM_FTS_RECOVERY_ACTION  recommended_action;
   int                       retry_delay_milliseconds;
   SFTSErrorContext          context;

   void Reset()
     {
      sequence_id                = 0;
      error_code                 = 0;
      description                = "";
      severity                   = FTS_ERROR_SEVERITY_WARNING;
      recoverability             = FTS_RECOVERY_UNKNOWN;
      recommended_action         = FTS_ACTION_NONE;
      retry_delay_milliseconds   = 0;
      context.Reset();
     }

   bool IsValid()
     {
      if(sequence_id == 0)
         return(false);

      if(error_code == 0)
         return(false);

      if(StringLen(description) == 0)
         return(false);

      if(!context.Validate())
         return(false);

      if(retry_delay_milliseconds < 0)
         return(false);

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Error statistics.                                                |
//+------------------------------------------------------------------+
struct SFTSErrorStatistics
  {
   ulong total_errors;
   ulong informational_errors;
   ulong warning_errors;
   ulong recoverable_errors;
   ulong critical_errors;
   ulong fatal_errors;
   ulong retry_actions;
   ulong abort_actions;
   ulong reinitialize_actions;
   ulong disable_module_actions;
   ulong disable_trading_actions;
   ulong shutdown_actions;
   ulong circuit_open_events;
   ulong circuit_rejected_operations;
   datetime first_error_time;
   datetime last_error_time;
   int      last_error_code;

   void Reset()
     {
      total_errors                = 0;
      informational_errors        = 0;
      warning_errors              = 0;
      recoverable_errors          = 0;
      critical_errors             = 0;
      fatal_errors                = 0;
      retry_actions               = 0;
      abort_actions               = 0;
      reinitialize_actions        = 0;
      disable_module_actions      = 0;
      disable_trading_actions     = 0;
      shutdown_actions            = 0;
      circuit_open_events         = 0;
      circuit_rejected_operations = 0;
      first_error_time            = 0;
      last_error_time             = 0;
      last_error_code             = 0;
     }
  };

//+------------------------------------------------------------------+
//| Enum conversion helpers.                                         |
//+------------------------------------------------------------------+
string FTSErrorSourceToString(const ENUM_FTS_ERROR_SOURCE source)
  {
   switch(source)
     {
      case FTS_ERROR_SOURCE_CONFIGURATION:
         return("CONFIGURATION");

      case FTS_ERROR_SOURCE_RUNTIME:
         return("RUNTIME");

      case FTS_ERROR_SOURCE_TERMINAL:
         return("TERMINAL");

      case FTS_ERROR_SOURCE_MARKET_DATA:
         return("MARKET_DATA");

      case FTS_ERROR_SOURCE_INDICATOR:
         return("INDICATOR");

      case FTS_ERROR_SOURCE_FILE:
         return("FILE");

      case FTS_ERROR_SOURCE_NETWORK:
         return("NETWORK");

      case FTS_ERROR_SOURCE_TRADE_SERVER:
         return("TRADE_SERVER");

      case FTS_ERROR_SOURCE_EXECUTION:
         return("EXECUTION");

      case FTS_ERROR_SOURCE_RISK:
         return("RISK");

      case FTS_ERROR_SOURCE_INTERNAL:
         return("INTERNAL");

      case FTS_ERROR_SOURCE_UNKNOWN:
         return("UNKNOWN");
     }

   return("UNKNOWN");
  }

string FTSErrorSeverityToString(const ENUM_FTS_ERROR_SEVERITY severity)
  {
   switch(severity)
     {
      case FTS_ERROR_SEVERITY_INFO:
         return("INFO");

      case FTS_ERROR_SEVERITY_WARNING:
         return("WARNING");

      case FTS_ERROR_SEVERITY_RECOVERABLE:
         return("RECOVERABLE");

      case FTS_ERROR_SEVERITY_CRITICAL:
         return("CRITICAL");

      case FTS_ERROR_SEVERITY_FATAL:
         return("FATAL");
     }

   return("UNKNOWN");
  }

string FTSRecoveryActionToString(const ENUM_FTS_RECOVERY_ACTION action)
  {
   switch(action)
     {
      case FTS_ACTION_NONE:
         return("NONE");

      case FTS_ACTION_CONTINUE:
         return("CONTINUE");

      case FTS_ACTION_RETRY:
         return("RETRY");

      case FTS_ACTION_RETRY_WITH_DELAY:
         return("RETRY_WITH_DELAY");

      case FTS_ACTION_ABORT_OPERATION:
         return("ABORT_OPERATION");

      case FTS_ACTION_REINITIALIZE:
         return("REINITIALIZE");

      case FTS_ACTION_DISABLE_MODULE:
         return("DISABLE_MODULE");

      case FTS_ACTION_DISABLE_TRADING:
         return("DISABLE_TRADING");

      case FTS_ACTION_SHUTDOWN_RUNTIME:
         return("SHUTDOWN_RUNTIME");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Retry-delay calculator.                                          |
//+------------------------------------------------------------------+
class CFTSRetryManager
  {
private:
   SFTSRetryPolicy m_policy;

   int ClampDelay(const double value)
     {
      if(value <= 0.0)
         return(0);

      if(value >= (double)m_policy.maximum_delay_milliseconds)
         return(m_policy.maximum_delay_milliseconds);

      return((int)MathRound(value));
     }

public:
                     CFTSRetryManager()
     {
      m_policy.SetDefaults();
     }

   void Configure(SFTSRetryPolicy &policy)
     {
      m_policy = policy;
     }

   bool CanRetry(const int completed_attempts)
     {
      if(m_policy.strategy == FTS_RETRY_NONE)
         return(false);

      if(completed_attempts < 0)
         return(false);

      return(completed_attempts <
             m_policy.maximum_attempts);
     }

   int CalculateDelayMilliseconds(const int retry_number)
     {
      if(retry_number <= 0)
         return(0);

      switch(m_policy.strategy)
        {
         case FTS_RETRY_NONE:
            return(0);

         case FTS_RETRY_IMMEDIATE:
            return(0);

         case FTS_RETRY_FIXED:
            return(ClampDelay(
               (double)m_policy.initial_delay_milliseconds));

         case FTS_RETRY_LINEAR:
           {
            const double linear_delay =
               (double)m_policy.initial_delay_milliseconds +
               (double)(retry_number-1) *
               (double)m_policy.linear_increment_milliseconds;

            return(ClampDelay(linear_delay));
           }

         case FTS_RETRY_EXPONENTIAL:
           {
            const double multiplier =
               MathPow(2.0,(double)(retry_number-1));

            const double exponential_delay =
               (double)m_policy.initial_delay_milliseconds *
               multiplier;

            return(ClampDelay(exponential_delay));
           }
        }

      return(0);
     }

   ENUM_FTS_RECOVERY_ACTION RetryAction()
     {
      if(m_policy.strategy == FTS_RETRY_NONE)
         return(FTS_ACTION_ABORT_OPERATION);

      if(m_policy.strategy == FTS_RETRY_IMMEDIATE)
         return(FTS_ACTION_RETRY);

      return(FTS_ACTION_RETRY_WITH_DELAY);
     }
  };

//+------------------------------------------------------------------+
//| Circuit breaker.                                                 |
//+------------------------------------------------------------------+
class CFTSCircuitBreaker
  {
private:
   SFTSCircuitBreakerConfig m_config;
   ENUM_FTS_CIRCUIT_STATE   m_state;
   int                      m_consecutive_failures;
   int                      m_half_open_probes;
   datetime                 m_opened_time;
   datetime                 m_last_failure_time;
   datetime                 m_last_success_time;

   datetime SafeCurrentTime()
     {
      datetime current_time = TimeCurrent();

      if(current_time <= 0)
         current_time = TimeLocal();

      return(current_time);
     }

   void OpenCircuit()
     {
      m_state         = FTS_CIRCUIT_OPEN;
      m_opened_time   = SafeCurrentTime();
      m_half_open_probes = 0;
     }

public:
                     CFTSCircuitBreaker()
     {
      m_config.SetDefaults();
      Reset();
     }

   void Configure(SFTSCircuitBreakerConfig &configuration)
     {
      m_config = configuration;
      Reset();
     }

   void Reset()
     {
      m_state                = FTS_CIRCUIT_CLOSED;
      m_consecutive_failures = 0;
      m_half_open_probes     = 0;
      m_opened_time          = 0;
      m_last_failure_time    = 0;
      m_last_success_time    = 0;
     }

   ENUM_FTS_CIRCUIT_STATE State()
     {
      RefreshState();
      return(m_state);
     }

   int ConsecutiveFailures()
     {
      return(m_consecutive_failures);
     }

   void RefreshState()
     {
      if(!m_config.enabled)
        {
         m_state = FTS_CIRCUIT_CLOSED;
         return;
        }

      if(m_state != FTS_CIRCUIT_OPEN)
         return;

      const datetime current_time = SafeCurrentTime();

      if(current_time < m_opened_time)
         return;

      if(current_time - m_opened_time >=
         m_config.recovery_timeout_seconds)
        {
         m_state            = FTS_CIRCUIT_HALF_OPEN;
         m_half_open_probes = 0;
        }
     }

   bool AllowOperation()
     {
      if(!m_config.enabled)
         return(true);

      RefreshState();

      if(m_state == FTS_CIRCUIT_CLOSED)
         return(true);

      if(m_state == FTS_CIRCUIT_OPEN)
         return(false);

      if(m_half_open_probes >=
         m_config.half_open_maximum_probes)
         return(false);

      m_half_open_probes++;
      return(true);
     }

   bool RecordFailure(const bool force_open)
     {
      if(!m_config.enabled)
         return(false);

      const ENUM_FTS_CIRCUIT_STATE previous_state = m_state;

      m_last_failure_time = SafeCurrentTime();

      if(m_state == FTS_CIRCUIT_HALF_OPEN)
        {
         m_consecutive_failures++;
         OpenCircuit();
         return(previous_state != m_state);
        }

      if(m_state == FTS_CIRCUIT_OPEN)
         return(false);

      m_consecutive_failures++;

      if(force_open ||
         m_consecutive_failures >=
         m_config.failure_threshold)
        {
         OpenCircuit();
        }

      return(previous_state != m_state);
     }

   bool RecordSuccess()
     {
      if(!m_config.enabled)
         return(false);

      const ENUM_FTS_CIRCUIT_STATE previous_state = m_state;

      m_last_success_time    = SafeCurrentTime();
      m_consecutive_failures = 0;
      m_half_open_probes     = 0;
      m_opened_time          = 0;
      m_state                = FTS_CIRCUIT_CLOSED;

      return(previous_state != m_state);
     }

   void ForceOpen()
     {
      if(!m_config.enabled)
         return;

      OpenCircuit();
     }

   void ForceClose()
     {
      Reset();
     }

   datetime OpenedTime()
     {
      return(m_opened_time);
     }
  };

//+------------------------------------------------------------------+
//| Central error handler.                                           |
//+------------------------------------------------------------------+
class CFTSErrorHandler
  {
private:
   SFTSErrorHandlingConfig m_config;
   CFTSLogger             *m_logger;
   CFTSRetryManager        m_retry_manager;
   CFTSCircuitBreaker      m_circuit_breaker;
   SFTSErrorStatistics     m_statistics;
   ulong                   m_sequence;
   bool                    m_initialized;

   ENUM_FTS_ERROR_SEVERITY ClassifySeverity(
      const ENUM_FTS_ERROR_SOURCE source,
      const int                   error_code)
     {
      if(error_code == 0)
         return(FTS_ERROR_SEVERITY_INFO);

      switch(source)
        {
         case FTS_ERROR_SOURCE_CONFIGURATION:
            return(FTS_ERROR_SEVERITY_FATAL);

         case FTS_ERROR_SOURCE_RISK:
            return(FTS_ERROR_SEVERITY_CRITICAL);

         case FTS_ERROR_SOURCE_INTERNAL:
            return(FTS_ERROR_SEVERITY_CRITICAL);

         case FTS_ERROR_SOURCE_NETWORK:
            return(FTS_ERROR_SEVERITY_RECOVERABLE);

         case FTS_ERROR_SOURCE_MARKET_DATA:
            return(FTS_ERROR_SEVERITY_RECOVERABLE);

         case FTS_ERROR_SOURCE_INDICATOR:
            return(FTS_ERROR_SEVERITY_RECOVERABLE);

         case FTS_ERROR_SOURCE_FILE:
            return(FTS_ERROR_SEVERITY_WARNING);

         case FTS_ERROR_SOURCE_TERMINAL:
            return(FTS_ERROR_SEVERITY_RECOVERABLE);

         case FTS_ERROR_SOURCE_TRADE_SERVER:
            return(FTS_ERROR_SEVERITY_RECOVERABLE);

         case FTS_ERROR_SOURCE_EXECUTION:
            return(FTS_ERROR_SEVERITY_RECOVERABLE);

         case FTS_ERROR_SOURCE_RUNTIME:
            return(FTS_ERROR_SEVERITY_CRITICAL);

         case FTS_ERROR_SOURCE_UNKNOWN:
            return(FTS_ERROR_SEVERITY_WARNING);
        }

      return(FTS_ERROR_SEVERITY_WARNING);
     }

   ENUM_FTS_RECOVERABILITY ClassifyRecoverability(
      const ENUM_FTS_ERROR_SOURCE source,
      const ENUM_FTS_ERROR_SEVERITY severity)
     {
      if(severity == FTS_ERROR_SEVERITY_INFO ||
         severity == FTS_ERROR_SEVERITY_WARNING)
         return(FTS_RECOVERY_NOT_REQUIRED);

      if(severity == FTS_ERROR_SEVERITY_FATAL)
         return(FTS_RECOVERY_NON_RECOVERABLE);

      if(source == FTS_ERROR_SOURCE_CONFIGURATION ||
         source == FTS_ERROR_SOURCE_RISK)
         return(FTS_RECOVERY_NON_RECOVERABLE);

      if(source == FTS_ERROR_SOURCE_RUNTIME ||
         source == FTS_ERROR_SOURCE_INTERNAL)
         return(FTS_RECOVERY_REINITIALIZE);

      return(FTS_RECOVERY_RETRYABLE);
     }

   ENUM_FTS_RECOVERY_ACTION SelectAction(
      const ENUM_FTS_ERROR_SEVERITY severity,
      const ENUM_FTS_RECOVERABILITY recoverability,
      const int                     completed_attempts,
      int                          &retry_delay)
     {
      retry_delay = 0;

      if(severity == FTS_ERROR_SEVERITY_INFO)
         return(FTS_ACTION_CONTINUE);

      if(severity == FTS_ERROR_SEVERITY_WARNING)
         return(FTS_ACTION_ABORT_OPERATION);

      if(severity == FTS_ERROR_SEVERITY_FATAL)
        {
         if(m_config.disable_trading_on_fatal)
            return(FTS_ACTION_DISABLE_TRADING);

         return(FTS_ACTION_SHUTDOWN_RUNTIME);
        }

      if(recoverability == FTS_RECOVERY_REINITIALIZE)
         return(FTS_ACTION_REINITIALIZE);

      if(recoverability == FTS_RECOVERY_NON_RECOVERABLE)
         return(FTS_ACTION_DISABLE_MODULE);

      if(recoverability == FTS_RECOVERY_RETRYABLE)
        {
         if(m_retry_manager.CanRetry(completed_attempts))
           {
            const int retry_number =
               completed_attempts + 1;

            retry_delay =
               m_retry_manager.CalculateDelayMilliseconds(
                  retry_number);

            return(m_retry_manager.RetryAction());
           }

         return(FTS_ACTION_ABORT_OPERATION);
        }

      return(FTS_ACTION_ABORT_OPERATION);
     }

   ENUM_FTS_LOG_LEVEL SeverityToLogLevel(
      const ENUM_FTS_ERROR_SEVERITY severity)
     {
      switch(severity)
        {
         case FTS_ERROR_SEVERITY_INFO:
            return(FTS_LOG_INFO);

         case FTS_ERROR_SEVERITY_WARNING:
            return(FTS_LOG_WARN);

         case FTS_ERROR_SEVERITY_RECOVERABLE:
            return(FTS_LOG_ERROR);

         case FTS_ERROR_SEVERITY_CRITICAL:
            return(FTS_LOG_ERROR);

         case FTS_ERROR_SEVERITY_FATAL:
            return(FTS_LOG_FATAL);
        }

      return(FTS_LOG_ERROR);
     }

   ENUM_FTS_LOG_CATEGORY SourceToLogCategory(
      const ENUM_FTS_ERROR_SOURCE source)
     {
      switch(source)
        {
         case FTS_ERROR_SOURCE_CONFIGURATION:
            return(FTS_CATEGORY_CONFIGURATION);

         case FTS_ERROR_SOURCE_MARKET_DATA:
         case FTS_ERROR_SOURCE_INDICATOR:
            return(FTS_CATEGORY_MARKET_DATA);

         case FTS_ERROR_SOURCE_RISK:
            return(FTS_CATEGORY_RISK);

         case FTS_ERROR_SOURCE_TRADE_SERVER:
         case FTS_ERROR_SOURCE_EXECUTION:
            return(FTS_CATEGORY_EXECUTION);

         case FTS_ERROR_SOURCE_RUNTIME:
         case FTS_ERROR_SOURCE_TERMINAL:
         case FTS_ERROR_SOURCE_NETWORK:
         case FTS_ERROR_SOURCE_FILE:
         case FTS_ERROR_SOURCE_INTERNAL:
         case FTS_ERROR_SOURCE_UNKNOWN:
            return(FTS_CATEGORY_GENERAL);
        }

      return(FTS_CATEGORY_GENERAL);
     }

   void CountSeverity(const ENUM_FTS_ERROR_SEVERITY severity)
     {
      switch(severity)
        {
         case FTS_ERROR_SEVERITY_INFO:
            m_statistics.informational_errors++;
            break;

         case FTS_ERROR_SEVERITY_WARNING:
            m_statistics.warning_errors++;
            break;

         case FTS_ERROR_SEVERITY_RECOVERABLE:
            m_statistics.recoverable_errors++;
            break;

         case FTS_ERROR_SEVERITY_CRITICAL:
            m_statistics.critical_errors++;
            break;

         case FTS_ERROR_SEVERITY_FATAL:
            m_statistics.fatal_errors++;
            break;
        }
     }

   void CountAction(const ENUM_FTS_RECOVERY_ACTION action)
     {
      switch(action)
        {
         case FTS_ACTION_RETRY:
         case FTS_ACTION_RETRY_WITH_DELAY:
            m_statistics.retry_actions++;
            break;

         case FTS_ACTION_ABORT_OPERATION:
            m_statistics.abort_actions++;
            break;

         case FTS_ACTION_REINITIALIZE:
            m_statistics.reinitialize_actions++;
            break;

         case FTS_ACTION_DISABLE_MODULE:
            m_statistics.disable_module_actions++;
            break;

         case FTS_ACTION_DISABLE_TRADING:
            m_statistics.disable_trading_actions++;
            break;

         case FTS_ACTION_SHUTDOWN_RUNTIME:
            m_statistics.shutdown_actions++;
            break;

         case FTS_ACTION_NONE:
         case FTS_ACTION_CONTINUE:
            break;
        }
     }

   void LogRecord(SFTSErrorRecord &record)
     {
      if(!m_config.log_errors ||
         m_logger == NULL)
         return;

      const string message =
         StringFormat(
            "Error sequence=%I64u source=%s operation=%s code=%d severity=%s action=%s attempt=%d delay_ms=%d description=%s details=%s",
            record.sequence_id,
            FTSErrorSourceToString(record.context.source),
            record.context.operation,
            record.error_code,
            FTSErrorSeverityToString(record.severity),
            FTSRecoveryActionToString(record.recommended_action),
            record.context.attempt_number,
            record.retry_delay_milliseconds,
            record.description,
            record.context.details);

      m_logger.Log(
         SeverityToLogLevel(record.severity),
         SourceToLogCategory(record.context.source),
         record.context.module,
         message,
         record.error_code,
         record.context.symbol,
         record.context.timeframe);
     }

public:
                     CFTSErrorHandler()
     {
      m_config.SetDefaults();
      m_logger      = NULL;
      m_sequence    = 0;
      m_initialized = false;
      m_statistics.Reset();
     }

   bool Initialize(SFTSErrorHandlingConfig &configuration,
                   CFTSLogger              *logger,
                   string                  &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message = "Error handler is already initialized.";
         return(false);
        }

      if(!configuration.Validate(error_message))
         return(false);

      m_config = configuration;
      m_logger = logger;

      m_retry_manager.Configure(
         m_config.retry_policy);

      m_circuit_breaker.Configure(
         m_config.circuit_breaker);

      m_statistics.Reset();
      m_sequence    = 0;
      m_initialized = true;

      return(true);
     }

   void Shutdown()
     {
      m_logger      = NULL;
      m_initialized = false;
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool AllowOperation()
     {
      if(!m_initialized ||
         !m_config.enabled)
         return(true);

      const bool allowed =
         m_circuit_breaker.AllowOperation();

      if(!allowed)
         m_statistics.circuit_rejected_operations++;

      return(allowed);
     }

   bool ProcessError(const int                      supplied_error_code,
                     const string                   description,
                     SFTSErrorContext              &context,
                     SFTSErrorRecord               &record)
     {
      record.Reset();

      if(!m_initialized ||
         !m_config.enabled)
         return(false);

      if(!context.Validate())
         return(false);

      int error_code = supplied_error_code;

      if(error_code == 0 &&
         m_config.capture_terminal_error)
        {
         error_code = GetLastError();
        }

      if(error_code == 0)
         return(false);

      m_sequence++;

      record.sequence_id = m_sequence;
      record.error_code  = error_code;

      if(StringLen(description) > 0)
         record.description = description;
      else
         record.description =
            StringFormat("External error code %d.",
                         error_code);

      record.context = context;

      if(record.context.timestamp <= 0)
         record.context.timestamp = TimeCurrent();

      record.severity =
         ClassifySeverity(context.source,
                          error_code);

      record.recoverability =
         ClassifyRecoverability(context.source,
                                record.severity);

      record.recommended_action =
         SelectAction(record.severity,
                      record.recoverability,
                      context.attempt_number,
                      record.retry_delay_milliseconds);

      const datetime current_time =
         record.context.timestamp;

      m_statistics.total_errors++;

      if(m_statistics.first_error_time == 0)
         m_statistics.first_error_time = current_time;

      m_statistics.last_error_time = current_time;
      m_statistics.last_error_code = error_code;

      CountSeverity(record.severity);
      CountAction(record.recommended_action);

      bool force_open = false;

      if(m_config.open_circuit_on_critical &&
         (record.severity == FTS_ERROR_SEVERITY_CRITICAL ||
          record.severity == FTS_ERROR_SEVERITY_FATAL))
        {
         force_open = true;
        }

      const bool circuit_opened =
         m_circuit_breaker.RecordFailure(force_open);

      if(circuit_opened)
         m_statistics.circuit_open_events++;

      LogRecord(record);

      return(record.IsValid());
     }

   bool ProcessLastError(const string            description,
                         SFTSErrorContext        &context,
                         SFTSErrorRecord         &record)
     {
      const int error_code = GetLastError();

      return(ProcessError(error_code,
                          description,
                          context,
                          record));
     }

   void RecordSuccess()
     {
      if(!m_initialized ||
         !m_config.enabled)
         return;

      m_circuit_breaker.RecordSuccess();
     }

   ENUM_FTS_CIRCUIT_STATE CircuitState()
     {
      return(m_circuit_breaker.State());
     }

   void ForceOpenCircuit()
     {
      if(!m_initialized)
         return;

      m_circuit_breaker.ForceOpen();
      m_statistics.circuit_open_events++;
     }

   void ForceCloseCircuit()
     {
      if(!m_initialized)
         return;

      m_circuit_breaker.ForceClose();
     }

   SFTSErrorStatistics Statistics()
     {
      return(m_statistics);
     }

   string StatisticsSummary()
     {
      return(StringFormat(
         "total=%I64u warning=%I64u recoverable=%I64u critical=%I64u fatal=%I64u retry=%I64u abort=%I64u disable_module=%I64u disable_trading=%I64u shutdown=%I64u circuit_open=%I64u circuit_rejected=%I64u",
         m_statistics.total_errors,
         m_statistics.warning_errors,
         m_statistics.recoverable_errors,
         m_statistics.critical_errors,
         m_statistics.fatal_errors,
         m_statistics.retry_actions,
         m_statistics.abort_actions,
         m_statistics.disable_module_actions,
         m_statistics.disable_trading_actions,
         m_statistics.shutdown_actions,
         m_statistics.circuit_open_events,
         m_statistics.circuit_rejected_operations));
     }
  };

#endif