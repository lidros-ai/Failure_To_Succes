//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_OperationResult.mqh                                 |
//+------------------------------------------------------------------+
#ifndef FTS_OPERATION_RESULT_MQH
#define FTS_OPERATION_RESULT_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>

//+------------------------------------------------------------------+
//| Contract version.                                                |
//+------------------------------------------------------------------+
#define FTS_OPERATION_RESULT_VERSION_MAJOR             1
#define FTS_OPERATION_RESULT_VERSION_MINOR             0
#define FTS_OPERATION_RESULT_VERSION_PATCH             0

#define FTS_OPERATION_RESULT_MAX_MESSAGE_LENGTH       512
#define FTS_OPERATION_RESULT_MAX_ERROR_LENGTH        1024
#define FTS_OPERATION_RESULT_MAX_FIELD_LENGTH         128

//+------------------------------------------------------------------+
//| Final semantic outcome of one cross-engine operation.            |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPERATION_OUTCOME
  {
   FTS_OPERATION_OUTCOME_NONE = 0,

   // The requested action completed successfully and mutated state.
   FTS_OPERATION_OUTCOME_SUCCESS_ACTION,

   // Processing completed normally but no action was required.
   FTS_OPERATION_OUTCOME_SUCCESS_NO_ACTION,

   // A valid strategy rule rejected the setup.
   FTS_OPERATION_OUTCOME_STRATEGY_REJECTION,

   // A capital-safety, structural, or gate rule rejected the action.
   FTS_OPERATION_OUTCOME_SAFETY_REJECTION,

   // The broker rejected a valid attempted request.
   FTS_OPERATION_OUTCOME_BROKER_REJECTION,

   // The event or request was already processed.
   FTS_OPERATION_OUTCOME_DUPLICATE_SUPPRESSED,

   // Required input exists but is no longer sufficiently current.
   FTS_OPERATION_OUTCOME_STALE_INPUT,

   // Processing did not complete and a bounded retry is appropriate.
   FTS_OPERATION_OUTCOME_RETRY_REQUIRED,

   // Core state was committed successfully.
   FTS_OPERATION_OUTCOME_CORE_STATE_COMMITTED,

   // Core state committed, but non-core publication or reporting failed.
   FTS_OPERATION_OUTCOME_ANCILLARY_FAILURE,

   // The responsible engine failed to perform its required operation.
   FTS_OPERATION_OUTCOME_ENGINE_FAILURE
  };

//+------------------------------------------------------------------+
//| Severity of one operation result.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPERATION_SEVERITY
  {
   FTS_OPERATION_SEVERITY_NONE = 0,
   FTS_OPERATION_SEVERITY_INFORMATIONAL,
   FTS_OPERATION_SEVERITY_WARNING,
   FTS_OPERATION_SEVERITY_HIGH,
   FTS_OPERATION_SEVERITY_CRITICAL
  };

//+------------------------------------------------------------------+
//| State mutation or commitment level.                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPERATION_COMMIT_STATE
  {
   FTS_OPERATION_COMMIT_NONE = 0,

   // Validation or evaluation completed without state mutation.
   FTS_OPERATION_COMMIT_EVALUATED,

   // A partial non-terminal mutation occurred.
   FTS_OPERATION_COMMIT_PARTIAL,

   // The authoritative core state was committed.
   FTS_OPERATION_COMMIT_CORE,

   // Core and ancillary publication completed.
   FTS_OPERATION_COMMIT_COMPLETE
  };

//+------------------------------------------------------------------+
//| Retry disposition.                                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPERATION_RETRY_STATE
  {
   FTS_OPERATION_RETRY_NONE = 0,
   FTS_OPERATION_RETRY_NOT_ALLOWED,
   FTS_OPERATION_RETRY_ALLOWED,
   FTS_OPERATION_RETRY_REQUIRED
  };

//+------------------------------------------------------------------+
//| Canonical component identity.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_OPERATION_COMPONENT
  {
   FTS_OPERATION_COMPONENT_NONE = 0,
   FTS_OPERATION_COMPONENT_ROOT,
   FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
   FTS_OPERATION_COMPONENT_MARKET_DATA,
   FTS_OPERATION_COMPONENT_TIMEFRAME,
   FTS_OPERATION_COMPONENT_INDICATOR,
   FTS_OPERATION_COMPONENT_MARKET_STRUCTURE,
   FTS_OPERATION_COMPONENT_LIQUIDITY,
   FTS_OPERATION_COMPONENT_ORDER_BLOCK,
   FTS_OPERATION_COMPONENT_CONFIRMATION,
   FTS_OPERATION_COMPONENT_ENTRY,
   FTS_OPERATION_COMPONENT_RISK,
   FTS_OPERATION_COMPONENT_EXECUTION,
   FTS_OPERATION_COMPONENT_POSITION_MANAGEMENT,
   FTS_OPERATION_COMPONENT_TRADE_LIFECYCLE,
   FTS_OPERATION_COMPONENT_PORTFOLIO,
   FTS_OPERATION_COMPONENT_RECOVERY,
   FTS_OPERATION_COMPONENT_ANALYTICS,
   FTS_OPERATION_COMPONENT_OPTIMIZATION,
   FTS_OPERATION_COMPONENT_VISUALIZATION,
   FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION
  };

//+------------------------------------------------------------------+
//| Return a safe current timestamp.                                 |
//+------------------------------------------------------------------+
datetime FTSOperationSafeCurrentTime()
  {
   datetime current_time=TimeCurrent();

   if(current_time>0)
      return(current_time);

   current_time=TimeTradeServer();

   if(current_time>0)
      return(current_time);

   return(TimeLocal());
  }

//+------------------------------------------------------------------+
//| Return elapsed microseconds without unsigned underflow.           |
//+------------------------------------------------------------------+
ulong FTSOperationElapsedMicroseconds(
   const ulong start_microseconds)
  {
   const ulong current_microseconds=
      (ulong)GetMicrosecondCount();

   if(current_microseconds<start_microseconds)
      return(0);

   return(current_microseconds-start_microseconds);
  }

//+------------------------------------------------------------------+
//| Trim a string to a controlled maximum length.                    |
//+------------------------------------------------------------------+
string FTSOperationTrimText(
   const string source,
   const int    maximum_length)
  {
   if(maximum_length<=0)
      return("");

   if(StringLen(source)<=maximum_length)
      return(source);

   return(StringSubstr(source,0,maximum_length));
  }

//+------------------------------------------------------------------+
//| Convert operation outcome to text.                               |
//+------------------------------------------------------------------+
string FTSOperationOutcomeToString(
   const ENUM_FTS_OPERATION_OUTCOME outcome)
  {
   switch(outcome)
     {
      case FTS_OPERATION_OUTCOME_NONE:
         return("NONE");

      case FTS_OPERATION_OUTCOME_SUCCESS_ACTION:
         return("SUCCESS_ACTION");

      case FTS_OPERATION_OUTCOME_SUCCESS_NO_ACTION:
         return("SUCCESS_NO_ACTION");

      case FTS_OPERATION_OUTCOME_STRATEGY_REJECTION:
         return("STRATEGY_REJECTION");

      case FTS_OPERATION_OUTCOME_SAFETY_REJECTION:
         return("SAFETY_REJECTION");

      case FTS_OPERATION_OUTCOME_BROKER_REJECTION:
         return("BROKER_REJECTION");

      case FTS_OPERATION_OUTCOME_DUPLICATE_SUPPRESSED:
         return("DUPLICATE_SUPPRESSED");

      case FTS_OPERATION_OUTCOME_STALE_INPUT:
         return("STALE_INPUT");

      case FTS_OPERATION_OUTCOME_RETRY_REQUIRED:
         return("RETRY_REQUIRED");

      case FTS_OPERATION_OUTCOME_CORE_STATE_COMMITTED:
         return("CORE_STATE_COMMITTED");

      case FTS_OPERATION_OUTCOME_ANCILLARY_FAILURE:
         return("ANCILLARY_FAILURE");

      case FTS_OPERATION_OUTCOME_ENGINE_FAILURE:
         return("ENGINE_FAILURE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert severity to text.                                        |
//+------------------------------------------------------------------+
string FTSOperationSeverityToString(
   const ENUM_FTS_OPERATION_SEVERITY severity)
  {
   switch(severity)
     {
      case FTS_OPERATION_SEVERITY_NONE:
         return("NONE");

      case FTS_OPERATION_SEVERITY_INFORMATIONAL:
         return("INFORMATIONAL");

      case FTS_OPERATION_SEVERITY_WARNING:
         return("WARNING");

      case FTS_OPERATION_SEVERITY_HIGH:
         return("HIGH");

      case FTS_OPERATION_SEVERITY_CRITICAL:
         return("CRITICAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert commit state to text.                                    |
//+------------------------------------------------------------------+
string FTSOperationCommitStateToString(
   const ENUM_FTS_OPERATION_COMMIT_STATE state)
  {
   switch(state)
     {
      case FTS_OPERATION_COMMIT_NONE:
         return("NONE");

      case FTS_OPERATION_COMMIT_EVALUATED:
         return("EVALUATED");

      case FTS_OPERATION_COMMIT_PARTIAL:
         return("PARTIAL");

      case FTS_OPERATION_COMMIT_CORE:
         return("CORE");

      case FTS_OPERATION_COMMIT_COMPLETE:
         return("COMPLETE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert retry state to text.                                     |
//+------------------------------------------------------------------+
string FTSOperationRetryStateToString(
   const ENUM_FTS_OPERATION_RETRY_STATE state)
  {
   switch(state)
     {
      case FTS_OPERATION_RETRY_NONE:
         return("NONE");

      case FTS_OPERATION_RETRY_NOT_ALLOWED:
         return("NOT_ALLOWED");

      case FTS_OPERATION_RETRY_ALLOWED:
         return("ALLOWED");

      case FTS_OPERATION_RETRY_REQUIRED:
         return("REQUIRED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert component identity to text.                              |
//+------------------------------------------------------------------+
string FTSOperationComponentToString(
   const ENUM_FTS_OPERATION_COMPONENT component)
  {
   switch(component)
     {
      case FTS_OPERATION_COMPONENT_NONE:
         return("NONE");

      case FTS_OPERATION_COMPONENT_ROOT:
         return("ROOT");

      case FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT:
         return("RUNTIME_CONTEXT");

      case FTS_OPERATION_COMPONENT_MARKET_DATA:
         return("MARKET_DATA");

      case FTS_OPERATION_COMPONENT_TIMEFRAME:
         return("TIMEFRAME");

      case FTS_OPERATION_COMPONENT_INDICATOR:
         return("INDICATOR");

      case FTS_OPERATION_COMPONENT_MARKET_STRUCTURE:
         return("MARKET_STRUCTURE");

      case FTS_OPERATION_COMPONENT_LIQUIDITY:
         return("LIQUIDITY");

      case FTS_OPERATION_COMPONENT_ORDER_BLOCK:
         return("ORDER_BLOCK");

      case FTS_OPERATION_COMPONENT_CONFIRMATION:
         return("CONFIRMATION");

      case FTS_OPERATION_COMPONENT_ENTRY:
         return("ENTRY");

      case FTS_OPERATION_COMPONENT_RISK:
         return("RISK");

      case FTS_OPERATION_COMPONENT_EXECUTION:
         return("EXECUTION");

      case FTS_OPERATION_COMPONENT_POSITION_MANAGEMENT:
         return("POSITION_MANAGEMENT");

      case FTS_OPERATION_COMPONENT_TRADE_LIFECYCLE:
         return("TRADE_LIFECYCLE");

      case FTS_OPERATION_COMPONENT_PORTFOLIO:
         return("PORTFOLIO");

      case FTS_OPERATION_COMPONENT_RECOVERY:
         return("RECOVERY");

      case FTS_OPERATION_COMPONENT_ANALYTICS:
         return("ANALYTICS");

      case FTS_OPERATION_COMPONENT_OPTIMIZATION:
         return("OPTIMIZATION");

      case FTS_OPERATION_COMPONENT_VISUALIZATION:
         return("VISUALIZATION");

      case FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION:
         return("SYSTEM_INTEGRATION");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Shared cross-engine operation result.                            |
//+------------------------------------------------------------------+
struct SFTSOperationResult
  {
   ulong                            operation_id;
   ulong                            correlation_id;
   ulong                            parent_operation_id;
   ulong                            source_record_id;

   ENUM_FTS_OPERATION_COMPONENT     component;
   ENUM_FTS_OPERATION_COMPONENT     source_component;
   ENUM_FTS_OPERATION_OUTCOME       outcome;
   ENUM_FTS_OPERATION_SEVERITY      severity;
   ENUM_FTS_OPERATION_COMMIT_STATE  commit_state;
   ENUM_FTS_OPERATION_RETRY_STATE   retry_state;

   datetime                         operation_time;
   datetime                         source_time;
   datetime                         completion_time;

   ulong                            elapsed_microseconds;
   uint                             attempt_number;
   uint                             maximum_attempts;

   bool                             completed;
   bool                             successful;
   bool                             action_performed;
   bool                             no_action_required;
   bool                             rejected;
   bool                             strategy_rejection;
   bool                             safety_rejection;
   bool                             broker_rejection;
   bool                             duplicate_suppressed;
   bool                             stale_input;
   bool                             retryable;
   bool                             retry_required;
   bool                             core_state_committed;
   bool                             ancillary_failure;
   bool                             engine_failure;
   bool                             gate_closure_required;
   bool                             valid;

   int                              error_code;
   string                           field_name;
   string                           message;
   string                           error_message;

   //+----------------------------------------------------------------+
   //| Reset to a fail-safe empty state.                              |
   //+----------------------------------------------------------------+
   void Reset()
     {
      operation_id=0;
      correlation_id=0;
      parent_operation_id=0;
      source_record_id=0;

      component=FTS_OPERATION_COMPONENT_NONE;
      source_component=FTS_OPERATION_COMPONENT_NONE;
      outcome=FTS_OPERATION_OUTCOME_NONE;
      severity=FTS_OPERATION_SEVERITY_NONE;
      commit_state=FTS_OPERATION_COMMIT_NONE;
      retry_state=FTS_OPERATION_RETRY_NONE;

      operation_time=0;
      source_time=0;
      completion_time=0;

      elapsed_microseconds=0;
      attempt_number=0;
      maximum_attempts=0;

      completed=false;
      successful=false;
      action_performed=false;
      no_action_required=false;
      rejected=false;
      strategy_rejection=false;
      safety_rejection=false;
      broker_rejection=false;
      duplicate_suppressed=false;
      stale_input=false;
      retryable=false;
      retry_required=false;
      core_state_committed=false;
      ancillary_failure=false;
      engine_failure=false;
      gate_closure_required=false;
      valid=false;

      error_code=0;
      field_name="";
      message="";
      error_message="";
     }

   //+----------------------------------------------------------------+
   //| Return true for successful operation outcomes.                 |
   //+----------------------------------------------------------------+
   bool IsSuccess() const
     {
      if(!valid || !completed)
         return(false);

      return(outcome==FTS_OPERATION_OUTCOME_SUCCESS_ACTION ||
             outcome==FTS_OPERATION_OUTCOME_SUCCESS_NO_ACTION ||
             outcome==FTS_OPERATION_OUTCOME_DUPLICATE_SUPPRESSED ||
             outcome==FTS_OPERATION_OUTCOME_CORE_STATE_COMMITTED);
     }

   //+----------------------------------------------------------------+
   //| Return true for a valid completed no-action result.            |
   //+----------------------------------------------------------------+
   bool IsNormalNoAction() const
     {
      if(!valid || !completed)
         return(false);

      return(outcome==FTS_OPERATION_OUTCOME_SUCCESS_NO_ACTION ||
             outcome==FTS_OPERATION_OUTCOME_DUPLICATE_SUPPRESSED);
     }

   //+----------------------------------------------------------------+
   //| Return true for strategy, safety, or broker rejection.         |
   //+----------------------------------------------------------------+
   bool IsRejection() const
     {
      if(!valid || !completed)
         return(false);

      return(outcome==FTS_OPERATION_OUTCOME_STRATEGY_REJECTION ||
             outcome==FTS_OPERATION_OUTCOME_SAFETY_REJECTION ||
             outcome==FTS_OPERATION_OUTCOME_BROKER_REJECTION);
     }

   //+----------------------------------------------------------------+
   //| Return true when capital-safety authority rejected the action. |
   //+----------------------------------------------------------------+
   bool IsSafetyRejection() const
     {
      return(valid &&
             completed &&
             outcome==FTS_OPERATION_OUTCOME_SAFETY_REJECTION);
     }

   //+----------------------------------------------------------------+
   //| Return true when another bounded attempt is permitted.         |
   //+----------------------------------------------------------------+
   bool IsRetryable() const
     {
      if(!valid)
         return(false);

      return(retry_state==FTS_OPERATION_RETRY_ALLOWED ||
             retry_state==FTS_OPERATION_RETRY_REQUIRED);
     }

   //+----------------------------------------------------------------+
   //| Return true when a critical engine failure occurred.           |
   //+----------------------------------------------------------------+
   bool IsCriticalFailure() const
     {
      if(!valid)
         return(true);

      return(engine_failure &&
             severity==FTS_OPERATION_SEVERITY_CRITICAL);
     }

   //+----------------------------------------------------------------+
   //| Return true after authoritative core state was committed.      |
   //+----------------------------------------------------------------+
   bool HasCommittedCoreState() const
     {
      if(!valid)
         return(false);

      return(core_state_committed ||
             commit_state==FTS_OPERATION_COMMIT_CORE ||
             commit_state==FTS_OPERATION_COMMIT_COMPLETE);
     }

   //+----------------------------------------------------------------+
   //| Return true when the result requires fail-closed gate action.  |
   //+----------------------------------------------------------------+
   bool RequiresGateClosure() const
     {
      if(!valid)
         return(true);

      return(gate_closure_required ||
             safety_rejection ||
             engine_failure ||
             stale_input);
     }

   //+----------------------------------------------------------------+
   //| Validate internal semantic consistency.                        |
   //+----------------------------------------------------------------+
   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Operation result is not marked valid.";

         return(false);
        }

      if(operation_id==0)
        {
         validation_error=
            "Operation result has no operation identifier.";

         return(false);
        }

      if(component==FTS_OPERATION_COMPONENT_NONE)
        {
         validation_error=
            "Operation result has no component identity.";

         return(false);
        }

      if(outcome==FTS_OPERATION_OUTCOME_NONE)
        {
         validation_error=
            "Operation result has no semantic outcome.";

         return(false);
        }

      if(operation_time<=0 || completion_time<=0)
        {
         validation_error=
            "Operation result contains an invalid timestamp.";

         return(false);
        }

      if(completion_time<operation_time)
        {
         validation_error=
            "Operation completion time precedes its operation time.";

         return(false);
        }

      if(StringLen(field_name)>FTS_OPERATION_RESULT_MAX_FIELD_LENGTH)
        {
         validation_error=
            "Operation field name exceeds the supported length.";

         return(false);
        }

      if(StringLen(message)>FTS_OPERATION_RESULT_MAX_MESSAGE_LENGTH)
        {
         validation_error=
            "Operation message exceeds the supported length.";

         return(false);
        }

      if(StringLen(error_message)>FTS_OPERATION_RESULT_MAX_ERROR_LENGTH)
        {
         validation_error=
            "Operation error message exceeds the supported length.";

         return(false);
        }

      if(attempt_number>0 &&
         maximum_attempts>0 &&
         attempt_number>maximum_attempts)
        {
         validation_error=
            "Operation attempt number exceeds the maximum attempts.";

         return(false);
        }

      if(outcome==FTS_OPERATION_OUTCOME_SUCCESS_ACTION)
        {
         if(!completed ||
            !successful ||
            !action_performed ||
            no_action_required ||
            rejected ||
            engine_failure)
           {
            validation_error=
               "SUCCESS_ACTION result contains inconsistent flags.";

            return(false);
           }
        }

      if(outcome==FTS_OPERATION_OUTCOME_SUCCESS_NO_ACTION)
        {
         if(!completed ||
            !successful ||
            action_performed ||
            !no_action_required ||
            rejected ||
            engine_failure)
           {
            validation_error=
               "SUCCESS_NO_ACTION result contains inconsistent flags.";

            return(false);
           }
        }

      if(outcome==FTS_OPERATION_OUTCOME_STRATEGY_REJECTION)
        {
         if(!completed ||
            successful ||
            !rejected ||
            !strategy_rejection ||
            safety_rejection ||
            broker_rejection ||
            engine_failure)
           {
            validation_error=
               "STRATEGY_REJECTION result contains inconsistent flags.";

            return(false);
           }
        }

      if(outcome==FTS_OPERATION_OUTCOME_SAFETY_REJECTION)
        {
         if(!completed ||
            successful ||
            !rejected ||
            !safety_rejection ||
            !gate_closure_required ||
            engine_failure)
           {
            validation_error=
               "SAFETY_REJECTION result contains inconsistent flags.";

            return(false);
           }
        }

      if(outcome==FTS_OPERATION_OUTCOME_BROKER_REJECTION)
        {
         if(!completed ||
            successful ||
            !rejected ||
            !broker_rejection ||
            engine_failure)
           {
            validation_error=
               "BROKER_REJECTION result contains inconsistent flags.";

            return(false);
           }
        }

      if(outcome==FTS_OPERATION_OUTCOME_DUPLICATE_SUPPRESSED)
        {
         if(!completed ||
            !successful ||
            action_performed ||
            !no_action_required ||
            !duplicate_suppressed ||
            engine_failure)
           {
            validation_error=
               "DUPLICATE_SUPPRESSED result contains inconsistent flags.";

            return(false);
           }
        }

      if(outcome==FTS_OPERATION_OUTCOME_STALE_INPUT)
        {
         if(!completed ||
            successful ||
            !stale_input ||
            !gate_closure_required ||
            engine_failure)
           {
            validation_error=
               "STALE_INPUT result contains inconsistent flags.";

            return(false);
           }
        }

      if(outcome==FTS_OPERATION_OUTCOME_RETRY_REQUIRED)
        {
         if(!completed ||
            successful ||
            !retryable ||
            !retry_required ||
            retry_state!=FTS_OPERATION_RETRY_REQUIRED ||
            engine_failure)
           {
            validation_error=
               "RETRY_REQUIRED result contains inconsistent flags.";

            return(false);
           }
        }

      if(outcome==FTS_OPERATION_OUTCOME_CORE_STATE_COMMITTED)
        {
         if(!completed ||
            !successful ||
            !core_state_committed ||
            !HasCommittedCoreState() ||
            engine_failure)
           {
            validation_error=
               "CORE_STATE_COMMITTED result contains inconsistent flags.";

            return(false);
           }
        }

      if(outcome==FTS_OPERATION_OUTCOME_ANCILLARY_FAILURE)
        {
         if(!completed ||
            successful ||
            !core_state_committed ||
            !ancillary_failure ||
            engine_failure ||
            !HasCommittedCoreState())
           {
            validation_error=
               "ANCILLARY_FAILURE result contains inconsistent flags.";

            return(false);
           }
        }

      if(outcome==FTS_OPERATION_OUTCOME_ENGINE_FAILURE)
        {
         if(!completed ||
            successful ||
            !engine_failure ||
            severity<FTS_OPERATION_SEVERITY_HIGH ||
            !gate_closure_required)
           {
            validation_error=
               "ENGINE_FAILURE result contains inconsistent flags.";

            return(false);
           }
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Populate common result fields.                                   |
//+------------------------------------------------------------------+
void FTSInitializeOperationResult(
   const ulong                           operation_id,
   const ulong                           correlation_id,
   const ulong                           parent_operation_id,
   const ulong                           source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT    component,
   const ENUM_FTS_OPERATION_COMPONENT    source_component,
   const ENUM_FTS_OPERATION_OUTCOME      outcome,
   const ENUM_FTS_OPERATION_SEVERITY     severity,
   const ENUM_FTS_OPERATION_COMMIT_STATE commit_state,
   const ENUM_FTS_OPERATION_RETRY_STATE  retry_state,
   const datetime                        source_time,
   const ulong                           elapsed_microseconds,
   const uint                            attempt_number,
   const uint                            maximum_attempts,
   const int                             error_code,
   const string                          field_name,
   const string                          message,
   const string                          error_message,
   SFTSOperationResult                  &result)
  {
   result.Reset();

   result.operation_id=operation_id;
   result.correlation_id=correlation_id;
   result.parent_operation_id=parent_operation_id;
   result.source_record_id=source_record_id;

   result.component=component;
   result.source_component=source_component;
   result.outcome=outcome;
   result.severity=severity;
   result.commit_state=commit_state;
   result.retry_state=retry_state;

   result.operation_time=FTSOperationSafeCurrentTime();
   result.source_time=source_time;
   result.completion_time=result.operation_time;

   result.elapsed_microseconds=elapsed_microseconds;
   result.attempt_number=attempt_number;
   result.maximum_attempts=maximum_attempts;

   result.error_code=error_code;

   result.field_name=
      FTSOperationTrimText(
         field_name,
         FTS_OPERATION_RESULT_MAX_FIELD_LENGTH);

   result.message=
      FTSOperationTrimText(
         message,
         FTS_OPERATION_RESULT_MAX_MESSAGE_LENGTH);

   result.error_message=
      FTSOperationTrimText(
         error_message,
         FTS_OPERATION_RESULT_MAX_ERROR_LENGTH);
  }

//+------------------------------------------------------------------+
//| Finalize and validate a result.                                  |
//+------------------------------------------------------------------+
bool FTSFinalizeOperationResult(
   SFTSOperationResult &result,
   string              &validation_error)
  {
   result.valid=true;

   if(!result.Validate(validation_error))
     {
      result.valid=false;
      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Build a successful action result.                                |
//+------------------------------------------------------------------+
bool FTSBuildSuccessActionResult(
   const ulong                        operation_id,
   const ulong                        correlation_id,
   const ulong                        parent_operation_id,
   const ulong                        source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT component,
   const ENUM_FTS_OPERATION_COMPONENT source_component,
   const datetime                     source_time,
   const ulong                        elapsed_microseconds,
   const string                       message,
   SFTSOperationResult               &result,
   string                            &validation_error)
  {
   FTSInitializeOperationResult(
      operation_id,
      correlation_id,
      parent_operation_id,
      source_record_id,
      component,
      source_component,
      FTS_OPERATION_OUTCOME_SUCCESS_ACTION,
      FTS_OPERATION_SEVERITY_INFORMATIONAL,
      FTS_OPERATION_COMMIT_COMPLETE,
      FTS_OPERATION_RETRY_NOT_ALLOWED,
      source_time,
      elapsed_microseconds,
      1,
      1,
      0,
      "",
      message,
      "",
      result);

   result.completed=true;
   result.successful=true;
   result.action_performed=true;
   result.core_state_committed=true;

   return(FTSFinalizeOperationResult(result,validation_error));
  }

//+------------------------------------------------------------------+
//| Build a successful no-action result.                             |
//+------------------------------------------------------------------+
bool FTSBuildSuccessNoActionResult(
   const ulong                        operation_id,
   const ulong                        correlation_id,
   const ulong                        parent_operation_id,
   const ulong                        source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT component,
   const ENUM_FTS_OPERATION_COMPONENT source_component,
   const datetime                     source_time,
   const ulong                        elapsed_microseconds,
   const string                       message,
   SFTSOperationResult               &result,
   string                            &validation_error)
  {
   FTSInitializeOperationResult(
      operation_id,
      correlation_id,
      parent_operation_id,
      source_record_id,
      component,
      source_component,
      FTS_OPERATION_OUTCOME_SUCCESS_NO_ACTION,
      FTS_OPERATION_SEVERITY_INFORMATIONAL,
      FTS_OPERATION_COMMIT_EVALUATED,
      FTS_OPERATION_RETRY_NOT_ALLOWED,
      source_time,
      elapsed_microseconds,
      1,
      1,
      0,
      "",
      message,
      "",
      result);

   result.completed=true;
   result.successful=true;
   result.no_action_required=true;

   return(FTSFinalizeOperationResult(result,validation_error));
  }

//+------------------------------------------------------------------+
//| Build a normal strategy rejection.                              |
//+------------------------------------------------------------------+
bool FTSBuildStrategyRejectionResult(
   const ulong                        operation_id,
   const ulong                        correlation_id,
   const ulong                        parent_operation_id,
   const ulong                        source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT component,
   const ENUM_FTS_OPERATION_COMPONENT source_component,
   const datetime                     source_time,
   const ulong                        elapsed_microseconds,
   const int                          rejection_code,
   const string                       field_name,
   const string                       message,
   SFTSOperationResult               &result,
   string                            &validation_error)
  {
   FTSInitializeOperationResult(
      operation_id,
      correlation_id,
      parent_operation_id,
      source_record_id,
      component,
      source_component,
      FTS_OPERATION_OUTCOME_STRATEGY_REJECTION,
      FTS_OPERATION_SEVERITY_INFORMATIONAL,
      FTS_OPERATION_COMMIT_EVALUATED,
      FTS_OPERATION_RETRY_NOT_ALLOWED,
      source_time,
      elapsed_microseconds,
      1,
      1,
      rejection_code,
      field_name,
      message,
      "",
      result);

   result.completed=true;
   result.rejected=true;
   result.strategy_rejection=true;
   result.no_action_required=true;

   return(FTSFinalizeOperationResult(result,validation_error));
  }

//+------------------------------------------------------------------+
//| Build a capital-safety rejection.                                |
//+------------------------------------------------------------------+
bool FTSBuildSafetyRejectionResult(
   const ulong                        operation_id,
   const ulong                        correlation_id,
   const ulong                        parent_operation_id,
   const ulong                        source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT component,
   const ENUM_FTS_OPERATION_COMPONENT source_component,
   const datetime                     source_time,
   const ulong                        elapsed_microseconds,
   const int                          rejection_code,
   const string                       field_name,
   const string                       message,
   SFTSOperationResult               &result,
   string                            &validation_error)
  {
   FTSInitializeOperationResult(
      operation_id,
      correlation_id,
      parent_operation_id,
      source_record_id,
      component,
      source_component,
      FTS_OPERATION_OUTCOME_SAFETY_REJECTION,
      FTS_OPERATION_SEVERITY_HIGH,
      FTS_OPERATION_COMMIT_EVALUATED,
      FTS_OPERATION_RETRY_NOT_ALLOWED,
      source_time,
      elapsed_microseconds,
      1,
      1,
      rejection_code,
      field_name,
      message,
      "",
      result);

   result.completed=true;
   result.rejected=true;
   result.safety_rejection=true;
   result.no_action_required=true;
   result.gate_closure_required=true;

   return(FTSFinalizeOperationResult(result,validation_error));
  }

//+------------------------------------------------------------------+
//| Build a broker rejection result.                                 |
//+------------------------------------------------------------------+
bool FTSBuildBrokerRejectionResult(
   const ulong                        operation_id,
   const ulong                        correlation_id,
   const ulong                        parent_operation_id,
   const ulong                        source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT component,
   const ENUM_FTS_OPERATION_COMPONENT source_component,
   const datetime                     source_time,
   const ulong                        elapsed_microseconds,
   const int                          broker_code,
   const string                       message,
   const string                       broker_message,
   SFTSOperationResult               &result,
   string                            &validation_error)
  {
   FTSInitializeOperationResult(
      operation_id,
      correlation_id,
      parent_operation_id,
      source_record_id,
      component,
      source_component,
      FTS_OPERATION_OUTCOME_BROKER_REJECTION,
      FTS_OPERATION_SEVERITY_WARNING,
      FTS_OPERATION_COMMIT_EVALUATED,
      FTS_OPERATION_RETRY_NOT_ALLOWED,
      source_time,
      elapsed_microseconds,
      1,
      1,
      broker_code,
      "",
      message,
      broker_message,
      result);

   result.completed=true;
   result.rejected=true;
   result.broker_rejection=true;
   result.no_action_required=true;

   return(FTSFinalizeOperationResult(result,validation_error));
  }

//+------------------------------------------------------------------+
//| Build a duplicate-suppressed result.                             |
//+------------------------------------------------------------------+
bool FTSBuildDuplicateSuppressedResult(
   const ulong                        operation_id,
   const ulong                        correlation_id,
   const ulong                        parent_operation_id,
   const ulong                        source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT component,
   const ENUM_FTS_OPERATION_COMPONENT source_component,
   const datetime                     source_time,
   const ulong                        elapsed_microseconds,
   const string                       message,
   SFTSOperationResult               &result,
   string                            &validation_error)
  {
   FTSInitializeOperationResult(
      operation_id,
      correlation_id,
      parent_operation_id,
      source_record_id,
      component,
      source_component,
      FTS_OPERATION_OUTCOME_DUPLICATE_SUPPRESSED,
      FTS_OPERATION_SEVERITY_INFORMATIONAL,
      FTS_OPERATION_COMMIT_EVALUATED,
      FTS_OPERATION_RETRY_NOT_ALLOWED,
      source_time,
      elapsed_microseconds,
      1,
      1,
      0,
      "",
      message,
      "",
      result);

   result.completed=true;
   result.successful=true;
   result.no_action_required=true;
   result.duplicate_suppressed=true;

   return(FTSFinalizeOperationResult(result,validation_error));
  }

//+------------------------------------------------------------------+
//| Build a stale-input result.                                      |
//+------------------------------------------------------------------+
bool FTSBuildStaleInputResult(
   const ulong                        operation_id,
   const ulong                        correlation_id,
   const ulong                        parent_operation_id,
   const ulong                        source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT component,
   const ENUM_FTS_OPERATION_COMPONENT source_component,
   const datetime                     source_time,
   const ulong                        elapsed_microseconds,
   const string                       field_name,
   const string                       message,
   SFTSOperationResult               &result,
   string                            &validation_error)
  {
   FTSInitializeOperationResult(
      operation_id,
      correlation_id,
      parent_operation_id,
      source_record_id,
      component,
      source_component,
      FTS_OPERATION_OUTCOME_STALE_INPUT,
      FTS_OPERATION_SEVERITY_HIGH,
      FTS_OPERATION_COMMIT_NONE,
      FTS_OPERATION_RETRY_ALLOWED,
      source_time,
      elapsed_microseconds,
      1,
      0,
      0,
      field_name,
      message,
      "",
      result);

   result.completed=true;
   result.stale_input=true;
   result.retryable=true;
   result.gate_closure_required=true;

   return(FTSFinalizeOperationResult(result,validation_error));
  }

//+------------------------------------------------------------------+
//| Build a bounded retry-required result.                           |
//+------------------------------------------------------------------+
bool FTSBuildRetryRequiredResult(
   const ulong                        operation_id,
   const ulong                        correlation_id,
   const ulong                        parent_operation_id,
   const ulong                        source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT component,
   const ENUM_FTS_OPERATION_COMPONENT source_component,
   const datetime                     source_time,
   const ulong                        elapsed_microseconds,
   const uint                         attempt_number,
   const uint                         maximum_attempts,
   const int                          error_code,
   const string                       message,
   const string                       error_message,
   SFTSOperationResult               &result,
   string                            &validation_error)
  {
   FTSInitializeOperationResult(
      operation_id,
      correlation_id,
      parent_operation_id,
      source_record_id,
      component,
      source_component,
      FTS_OPERATION_OUTCOME_RETRY_REQUIRED,
      FTS_OPERATION_SEVERITY_WARNING,
      FTS_OPERATION_COMMIT_NONE,
      FTS_OPERATION_RETRY_REQUIRED,
      source_time,
      elapsed_microseconds,
      attempt_number,
      maximum_attempts,
      error_code,
      "",
      message,
      error_message,
      result);

   result.completed=true;
   result.retryable=true;
   result.retry_required=true;

   return(FTSFinalizeOperationResult(result,validation_error));
  }

//+------------------------------------------------------------------+
//| Build a core-state-committed result.                             |
//+------------------------------------------------------------------+
bool FTSBuildCoreCommittedResult(
   const ulong                        operation_id,
   const ulong                        correlation_id,
   const ulong                        parent_operation_id,
   const ulong                        source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT component,
   const ENUM_FTS_OPERATION_COMPONENT source_component,
   const datetime                     source_time,
   const ulong                        elapsed_microseconds,
   const string                       message,
   SFTSOperationResult               &result,
   string                            &validation_error)
  {
   FTSInitializeOperationResult(
      operation_id,
      correlation_id,
      parent_operation_id,
      source_record_id,
      component,
      source_component,
      FTS_OPERATION_OUTCOME_CORE_STATE_COMMITTED,
      FTS_OPERATION_SEVERITY_INFORMATIONAL,
      FTS_OPERATION_COMMIT_CORE,
      FTS_OPERATION_RETRY_NOT_ALLOWED,
      source_time,
      elapsed_microseconds,
      1,
      1,
      0,
      "",
      message,
      "",
      result);

   result.completed=true;
   result.successful=true;
   result.action_performed=true;
   result.core_state_committed=true;

   return(FTSFinalizeOperationResult(result,validation_error));
  }

//+------------------------------------------------------------------+
//| Build an ancillary-failure result after core commit.             |
//+------------------------------------------------------------------+
bool FTSBuildAncillaryFailureResult(
   const ulong                        operation_id,
   const ulong                        correlation_id,
   const ulong                        parent_operation_id,
   const ulong                        source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT component,
   const ENUM_FTS_OPERATION_COMPONENT source_component,
   const datetime                     source_time,
   const ulong                        elapsed_microseconds,
   const int                          error_code,
   const string                       field_name,
   const string                       message,
   const string                       error_message,
   SFTSOperationResult               &result,
   string                            &validation_error)
  {
   FTSInitializeOperationResult(
      operation_id,
      correlation_id,
      parent_operation_id,
      source_record_id,
      component,
      source_component,
      FTS_OPERATION_OUTCOME_ANCILLARY_FAILURE,
      FTS_OPERATION_SEVERITY_WARNING,
      FTS_OPERATION_COMMIT_CORE,
      FTS_OPERATION_RETRY_ALLOWED,
      source_time,
      elapsed_microseconds,
      1,
      0,
      error_code,
      field_name,
      message,
      error_message,
      result);

   result.completed=true;
   result.retryable=true;
   result.core_state_committed=true;
   result.ancillary_failure=true;

   return(FTSFinalizeOperationResult(result,validation_error));
  }

//+------------------------------------------------------------------+
//| Build a critical engine-failure result.                          |
//+------------------------------------------------------------------+
bool FTSBuildEngineFailureResult(
   const ulong                        operation_id,
   const ulong                        correlation_id,
   const ulong                        parent_operation_id,
   const ulong                        source_record_id,
   const ENUM_FTS_OPERATION_COMPONENT component,
   const ENUM_FTS_OPERATION_COMPONENT source_component,
   const datetime                     source_time,
   const ulong                        elapsed_microseconds,
   const int                          error_code,
   const string                       field_name,
   const string                       message,
   const string                       error_message,
   SFTSOperationResult               &result,
   string                            &validation_error)
  {
   FTSInitializeOperationResult(
      operation_id,
      correlation_id,
      parent_operation_id,
      source_record_id,
      component,
      source_component,
      FTS_OPERATION_OUTCOME_ENGINE_FAILURE,
      FTS_OPERATION_SEVERITY_CRITICAL,
      FTS_OPERATION_COMMIT_NONE,
      FTS_OPERATION_RETRY_NOT_ALLOWED,
      source_time,
      elapsed_microseconds,
      1,
      1,
      error_code,
      field_name,
      message,
      error_message,
      result);

   result.completed=true;
   result.engine_failure=true;
   result.gate_closure_required=true;

   return(FTSFinalizeOperationResult(result,validation_error));
  }

//+------------------------------------------------------------------+
//| Validate one shared result through a free-function facade.       |
//+------------------------------------------------------------------+
bool FTSValidateOperationResult(
   const SFTSOperationResult &result,
   string                    &validation_error)
  {
   return(result.Validate(validation_error));
  }

#endif // FTS_OPERATION_RESULT_MQH