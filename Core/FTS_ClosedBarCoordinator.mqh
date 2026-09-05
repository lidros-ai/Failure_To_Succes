//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ClosedBarCoordinator.mqh                            |
//| Phase:   26 - System Integration                                 |
//| Part:    2C - Closed-Bar Pending/Commit Coordinator              |
//+------------------------------------------------------------------+
#ifndef FTS_CLOSED_BAR_COORDINATOR_MQH
#define FTS_CLOSED_BAR_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>

#define FTS_CLOSED_BAR_COORDINATOR_VERSION_MAJOR 1
#define FTS_CLOSED_BAR_COORDINATOR_VERSION_MINOR 0
#define FTS_CLOSED_BAR_COORDINATOR_VERSION_PATCH 0

#define FTS_CLOSED_BAR_DEFAULT_MAX_RETRIES       3
#define FTS_CLOSED_BAR_MAX_RETRIES               20

//+------------------------------------------------------------------+
//| Coordinator lifecycle state.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_CLOSED_BAR_COORDINATOR_STATE
  {
   FTS_CLOSED_BAR_STATE_CREATED = 0,
   FTS_CLOSED_BAR_STATE_CONFIGURED,
   FTS_CLOSED_BAR_STATE_IDLE,
   FTS_CLOSED_BAR_STATE_PENDING,
   FTS_CLOSED_BAR_STATE_PROCESSING,
   FTS_CLOSED_BAR_STATE_RETRY_WAIT,
   FTS_CLOSED_BAR_STATE_EXHAUSTED,
   FTS_CLOSED_BAR_STATE_STOPPED
  };

//+------------------------------------------------------------------+
//| Closed-bar observation classification.                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_CLOSED_BAR_OBSERVATION
  {
   FTS_CLOSED_BAR_OBSERVATION_NONE = 0,
   FTS_CLOSED_BAR_OBSERVATION_ACCEPTED,
   FTS_CLOSED_BAR_OBSERVATION_ALREADY_PENDING,
   FTS_CLOSED_BAR_OBSERVATION_ALREADY_COMMITTED,
   FTS_CLOSED_BAR_OBSERVATION_NEWER_WHILE_PENDING,
   FTS_CLOSED_BAR_OBSERVATION_OUT_OF_ORDER,
   FTS_CLOSED_BAR_OBSERVATION_INVALID
  };

//+------------------------------------------------------------------+
//| Configuration.                                                   |
//+------------------------------------------------------------------+
struct SFTSClosedBarCoordinatorConfig
  {
   uint maximum_attempts;
   bool retain_pending_after_failure;
   bool require_chronological_processing;
   bool allow_manual_pending_cancel;
   bool valid;

   void Reset()
     {
      maximum_attempts=FTS_CLOSED_BAR_DEFAULT_MAX_RETRIES;
      retain_pending_after_failure=true;
      require_chronological_processing=true;
      allow_manual_pending_cancel=false;
      valid=false;
     }

   void SetDefaults()
     {
      Reset();
      valid=true;
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid)
        {
         error_message="Closed-bar coordinator configuration is invalid.";
         return(false);
        }

      if(maximum_attempts==0 ||
         maximum_attempts>FTS_CLOSED_BAR_MAX_RETRIES)
        {
         error_message="Closed-bar maximum attempts are outside supported bounds.";
         return(false);
        }

      if(!retain_pending_after_failure)
        {
         error_message=
            "Pending closed bars must remain retained after processing failure.";
         return(false);
        }

      if(!require_chronological_processing)
        {
         error_message=
            "Chronological closed-bar processing cannot be disabled.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Read-only coordinator state snapshot.                            |
//+------------------------------------------------------------------+
struct SFTSClosedBarCoordinatorSnapshot
  {
   ENUM_FTS_CLOSED_BAR_COORDINATOR_STATE state;

   datetime latest_observed_bar_time;
   datetime pending_bar_time;
   datetime last_committed_bar_time;

   datetime pending_since;
   datetime last_attempt_time;
   datetime last_success_time;
   datetime last_failure_time;

   uint current_attempt;
   uint maximum_attempts;

   ulong observations;
   ulong accepted_observations;
   ulong committed_bars;
   ulong failed_attempts;
   ulong retries_started;
   ulong duplicates_suppressed;
   ulong out_of_order_observations;
   ulong newer_bars_deferred;

   bool configured;
   bool pending;
   bool processing;
   bool retry_due;
   bool attempts_exhausted;
   bool valid;

   string last_error;

   void Reset()
     {
      state=FTS_CLOSED_BAR_STATE_CREATED;

      latest_observed_bar_time=0;
      pending_bar_time=0;
      last_committed_bar_time=0;

      pending_since=0;
      last_attempt_time=0;
      last_success_time=0;
      last_failure_time=0;

      current_attempt=0;
      maximum_attempts=0;

      observations=0;
      accepted_observations=0;
      committed_bars=0;
      failed_attempts=0;
      retries_started=0;
      duplicates_suppressed=0;
      out_of_order_observations=0;
      newer_bars_deferred=0;

      configured=false;
      pending=false;
      processing=false;
      retry_due=false;
      attempts_exhausted=false;
      valid=false;

      last_error="";
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid)
        {
         error_message="Closed-bar coordinator snapshot is invalid.";
         return(false);
        }

      if(!configured)
        {
         error_message="Closed-bar coordinator snapshot is not configured.";
         return(false);
        }

      if(maximum_attempts==0)
        {
         error_message="Closed-bar snapshot has zero maximum attempts.";
         return(false);
        }

      if(pending && pending_bar_time<=0)
        {
         error_message="Pending state has no valid pending bar.";
         return(false);
        }

      if(processing && !pending)
        {
         error_message="Processing state requires a pending bar.";
         return(false);
        }

      if(last_committed_bar_time>0 &&
         pending_bar_time>0 &&
         pending_bar_time<=last_committed_bar_time)
        {
         error_message=
            "Pending bar is not newer than the committed watermark.";
         return(false);
        }

      if(current_attempt>maximum_attempts)
        {
         error_message="Attempt count exceeds configured maximum.";
         return(false);
        }

      if(attempts_exhausted &&
         current_attempt<maximum_attempts)
        {
         error_message="Attempts-exhausted state is inconsistent.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Closed-bar pending/commit coordinator.                           |
//+------------------------------------------------------------------+
class CFTSClosedBarCoordinator
  {
private:
   SFTSClosedBarCoordinatorConfig m_config;

   ENUM_FTS_CLOSED_BAR_COORDINATOR_STATE m_state;

   datetime m_latest_observed_bar_time;
   datetime m_pending_bar_time;
   datetime m_last_committed_bar_time;

   datetime m_pending_since;
   datetime m_last_attempt_time;
   datetime m_last_success_time;
   datetime m_last_failure_time;

   uint m_current_attempt;

   ulong m_observations;
   ulong m_accepted_observations;
   ulong m_committed_bars;
   ulong m_failed_attempts;
   ulong m_retries_started;
   ulong m_duplicates_suppressed;
   ulong m_out_of_order_observations;
   ulong m_newer_bars_deferred;

   ulong m_next_operation_id;

   bool m_configured;
   bool m_processing;
   bool m_retry_due;
   bool m_attempts_exhausted;

   string m_last_error;

   datetime SafeTime()
     {
      datetime value=TimeCurrent();

      if(value<=0)
         value=TimeTradeServer();

      if(value<=0)
         value=TimeLocal();

      return(value);
     }

   ulong NextOperationId()
     {
      if(m_next_operation_id==0)
         m_next_operation_id=1;

      return(m_next_operation_id++);
     }

   void ClearPending()
     {
      m_pending_bar_time=0;
      m_pending_since=0;
      m_current_attempt=0;
      m_processing=false;
      m_retry_due=false;
      m_attempts_exhausted=false;
     }

   bool BuildNoAction(
      const ulong  source_record_id,
      const string message,
      SFTSOperationResult &operation_result,
      string &error_message)
     {
      string validation_error="";

      const bool built=
         FTSBuildSuccessNoActionResult(
            NextOperationId(),
            source_record_id,
            0,
            source_record_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
            SafeTime(),
            0,
            message,
            operation_result,
            validation_error);

      if(!built)
         error_message=validation_error;

      return(built);
     }

public:
   CFTSClosedBarCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_config.Reset();

      m_state=FTS_CLOSED_BAR_STATE_CREATED;

      m_latest_observed_bar_time=0;
      m_pending_bar_time=0;
      m_last_committed_bar_time=0;

      m_pending_since=0;
      m_last_attempt_time=0;
      m_last_success_time=0;
      m_last_failure_time=0;

      m_current_attempt=0;

      m_observations=0;
      m_accepted_observations=0;
      m_committed_bars=0;
      m_failed_attempts=0;
      m_retries_started=0;
      m_duplicates_suppressed=0;
      m_out_of_order_observations=0;
      m_newer_bars_deferred=0;

      m_next_operation_id=1;

      m_configured=false;
      m_processing=false;
      m_retry_due=false;
      m_attempts_exhausted=false;

      m_last_error="";
     }

   bool Configure(
      const SFTSClosedBarCoordinatorConfig &configuration,
      string &error_message)
     {
      error_message="";

      string validation_error="";

      if(!configuration.Validate(validation_error))
        {
         error_message=validation_error;
         m_last_error=error_message;
         return(false);
        }

      if(m_processing)
        {
         error_message=
            "Closed-bar coordinator cannot be configured while processing.";
         m_last_error=error_message;
         return(false);
        }

      m_config=configuration;
      m_configured=true;
      m_state=FTS_CLOSED_BAR_STATE_IDLE;
      m_last_error="";

      return(true);
     }

   bool SeedCommittedBar(
      const datetime closed_bar_time,
      SFTSOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();
      error_message="";

      if(!m_configured)
        {
         error_message="Closed-bar coordinator is not configured.";
         m_last_error=error_message;
         return(false);
        }

      if(closed_bar_time<=0)
        {
         error_message="Committed seed bar time is invalid.";
         m_last_error=error_message;
         return(false);
        }

      if(m_pending_bar_time>0 || m_processing)
        {
         error_message=
            "Committed watermark cannot be seeded while a bar is pending.";
         m_last_error=error_message;
         return(false);
        }

      if(m_last_committed_bar_time>0 &&
         closed_bar_time<m_last_committed_bar_time)
        {
         error_message=
            "Committed watermark cannot move backwards.";
         m_last_error=error_message;
         return(false);
        }

      m_last_committed_bar_time=closed_bar_time;

      if(closed_bar_time>m_latest_observed_bar_time)
         m_latest_observed_bar_time=closed_bar_time;

      m_last_success_time=SafeTime();
      m_state=FTS_CLOSED_BAR_STATE_IDLE;
      m_last_error="";

      string validation_error="";

      return(
         FTSBuildCoreCommittedResult(
            NextOperationId(),
            (ulong)closed_bar_time,
            0,
            (ulong)closed_bar_time,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
            closed_bar_time,
            0,
            "Closed-bar committed watermark was seeded.",
            operation_result,
            validation_error));
     }

   bool Observe(
      const datetime closed_bar_time,
      ENUM_FTS_CLOSED_BAR_OBSERVATION &observation,
      SFTSOperationResult &operation_result,
      string &error_message)
     {
      observation=FTS_CLOSED_BAR_OBSERVATION_NONE;
      operation_result.Reset();
      error_message="";

      m_observations++;

      if(!m_configured)
        {
         observation=FTS_CLOSED_BAR_OBSERVATION_INVALID;
         error_message="Closed-bar coordinator is not configured.";
         m_last_error=error_message;
         return(false);
        }

      if(closed_bar_time<=0)
        {
         observation=FTS_CLOSED_BAR_OBSERVATION_INVALID;
         error_message="Observed closed-bar time is invalid.";
         m_last_error=error_message;
         return(false);
        }

      if(closed_bar_time>m_latest_observed_bar_time)
         m_latest_observed_bar_time=closed_bar_time;

      if(m_last_committed_bar_time>0 &&
         closed_bar_time<=m_last_committed_bar_time)
        {
         if(closed_bar_time==m_last_committed_bar_time)
           {
            observation=
               FTS_CLOSED_BAR_OBSERVATION_ALREADY_COMMITTED;

            m_duplicates_suppressed++;

            return(
               FTSBuildDuplicateSuppressedResult(
                  NextOperationId(),
                  (ulong)closed_bar_time,
                  0,
                  (ulong)closed_bar_time,
                  FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
                  FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
                  closed_bar_time,
                  0,
                  "Closed bar was already committed.",
                  operation_result,
                  error_message));
           }

         observation=FTS_CLOSED_BAR_OBSERVATION_OUT_OF_ORDER;
         m_out_of_order_observations++;

         return(
            BuildNoAction(
               (ulong)closed_bar_time,
               "Out-of-order closed bar was ignored.",
               operation_result,
               error_message));
        }

      if(m_pending_bar_time>0)
        {
         if(closed_bar_time==m_pending_bar_time)
           {
            observation=
               FTS_CLOSED_BAR_OBSERVATION_ALREADY_PENDING;

            m_duplicates_suppressed++;

            return(
               FTSBuildDuplicateSuppressedResult(
                  NextOperationId(),
                  (ulong)closed_bar_time,
                  0,
                  (ulong)closed_bar_time,
                  FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
                  FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
                  closed_bar_time,
                  0,
                  "Closed bar is already pending.",
                  operation_result,
                  error_message));
           }

         if(closed_bar_time>m_pending_bar_time)
           {
            observation=
               FTS_CLOSED_BAR_OBSERVATION_NEWER_WHILE_PENDING;

            m_newer_bars_deferred++;

            return(
               FTSBuildStaleInputResult(
                  NextOperationId(),
                  (ulong)m_pending_bar_time,
                  0,
                  (ulong)closed_bar_time,
                  FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
                  FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
                  closed_bar_time,
                  0,
                  "pending_closed_bar",
                  "A newer bar was observed while an earlier bar remains unresolved.",
                  operation_result,
                  error_message));
           }

         observation=FTS_CLOSED_BAR_OBSERVATION_OUT_OF_ORDER;
         m_out_of_order_observations++;

         return(
            BuildNoAction(
               (ulong)closed_bar_time,
               "Observed closed bar precedes the pending bar.",
               operation_result,
               error_message));
        }

      m_pending_bar_time=closed_bar_time;
      m_pending_since=SafeTime();
      m_current_attempt=0;
      m_processing=false;
      m_retry_due=true;
      m_attempts_exhausted=false;

      m_accepted_observations++;
      m_state=FTS_CLOSED_BAR_STATE_PENDING;
      m_last_error="";

      observation=FTS_CLOSED_BAR_OBSERVATION_ACCEPTED;

      string validation_error="";

      return(
         FTSBuildCoreCommittedResult(
            NextOperationId(),
            (ulong)closed_bar_time,
            0,
            (ulong)closed_bar_time,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
            closed_bar_time,
            0,
            "Closed bar accepted into pending state.",
            operation_result,
            validation_error));
     }

   bool BeginAttempt(
      datetime &closed_bar_time,
      SFTSOperationResult &operation_result,
      string &error_message)
     {
      closed_bar_time=0;
      operation_result.Reset();
      error_message="";

      if(!m_configured)
        {
         error_message="Closed-bar coordinator is not configured.";
         m_last_error=error_message;
         return(false);
        }

      if(m_pending_bar_time<=0)
        {
         return(
            BuildNoAction(
               0,
               "No pending closed bar requires processing.",
               operation_result,
               error_message));
        }

      if(m_processing)
        {
         error_message="Pending closed bar is already processing.";
         m_last_error=error_message;
         return(false);
        }

      if(m_attempts_exhausted ||
         m_current_attempt>=m_config.maximum_attempts)
        {
         m_attempts_exhausted=true;
         m_retry_due=false;
         m_state=FTS_CLOSED_BAR_STATE_EXHAUSTED;

         string validation_error="";

         return(
            FTSBuildSafetyRejectionResult(
               NextOperationId(),
               (ulong)m_pending_bar_time,
               0,
               (ulong)m_pending_bar_time,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
               m_pending_bar_time,
               0,
               1,
               "closed_bar_attempts",
               "Closed-bar processing attempts are exhausted.",
               operation_result,
               validation_error));
        }

      m_current_attempt++;
      m_processing=true;
      m_retry_due=false;
      m_last_attempt_time=SafeTime();
      m_state=FTS_CLOSED_BAR_STATE_PROCESSING;

      if(m_current_attempt>1)
         m_retries_started++;

      closed_bar_time=m_pending_bar_time;
      m_last_error="";

      string validation_error="";

      return(
         FTSBuildSuccessActionResult(
            NextOperationId(),
            (ulong)m_pending_bar_time,
            0,
            (ulong)m_pending_bar_time,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
            m_pending_bar_time,
            0,
            "Closed-bar processing attempt started.",
            operation_result,
            validation_error));
     }

   bool CommitSuccess(
      const datetime closed_bar_time,
      SFTSOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();
      error_message="";

      if(!m_configured || !m_processing)
        {
         error_message=
            "No active closed-bar processing attempt can be committed.";
         m_last_error=error_message;
         return(false);
        }

      if(closed_bar_time<=0 ||
         closed_bar_time!=m_pending_bar_time)
        {
         error_message=
            "Committed closed-bar time does not match the pending bar.";
         m_last_error=error_message;
         return(false);
        }

      if(m_last_committed_bar_time>0 &&
         closed_bar_time<=m_last_committed_bar_time)
        {
         error_message=
            "Committed closed-bar watermark cannot move backwards.";
         m_last_error=error_message;
         return(false);
        }

      m_last_committed_bar_time=closed_bar_time;
      m_last_success_time=SafeTime();
      m_committed_bars++;

      ClearPending();

      m_state=FTS_CLOSED_BAR_STATE_IDLE;
      m_last_error="";

      string validation_error="";

      return(
         FTSBuildCoreCommittedResult(
            NextOperationId(),
            (ulong)closed_bar_time,
            0,
            (ulong)closed_bar_time,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
            closed_bar_time,
            0,
            "Closed-bar pipeline completed and watermark committed.",
            operation_result,
            validation_error));
     }

   bool CommitFailure(
      const datetime closed_bar_time,
      const int error_code,
      const string failure_message,
      SFTSOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();
      error_message="";

      if(!m_configured || !m_processing)
        {
         error_message=
            "No active closed-bar processing attempt can be failed.";
         m_last_error=error_message;
         return(false);
        }

      if(closed_bar_time<=0 ||
         closed_bar_time!=m_pending_bar_time)
        {
         error_message=
            "Failed closed-bar time does not match the pending bar.";
         m_last_error=error_message;
         return(false);
        }

      m_processing=false;
      m_last_failure_time=SafeTime();
      m_failed_attempts++;
      m_last_error=failure_message;

      if(m_current_attempt>=m_config.maximum_attempts)
        {
         m_attempts_exhausted=true;
         m_retry_due=false;
         m_state=FTS_CLOSED_BAR_STATE_EXHAUSTED;

         string validation_error="";

         return(
            FTSBuildEngineFailureResult(
               NextOperationId(),
               (ulong)closed_bar_time,
               0,
               (ulong)closed_bar_time,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
               closed_bar_time,
               0,
               error_code,
               "closed_bar_pipeline",
               "Closed-bar pipeline failed and retry capacity is exhausted.",
               failure_message,
               operation_result,
               validation_error));
        }

      m_retry_due=true;
      m_state=FTS_CLOSED_BAR_STATE_RETRY_WAIT;

      string validation_error="";

      return(
         FTSBuildRetryRequiredResult(
            NextOperationId(),
            (ulong)closed_bar_time,
            0,
            (ulong)closed_bar_time,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT,
            closed_bar_time,
            0,
            m_current_attempt,
            m_config.maximum_attempts,
            error_code,
            "Closed-bar pipeline failed and remains pending for retry.",
            failure_message,
            operation_result,
            validation_error));
     }

   bool CancelPending(
      const string reason,
      string &error_message)
     {
      error_message="";

      if(!m_configured)
        {
         error_message="Closed-bar coordinator is not configured.";
         return(false);
        }

      if(!m_config.allow_manual_pending_cancel)
        {
         error_message="Manual pending-bar cancellation is disabled.";
         return(false);
        }

      if(m_processing)
        {
         error_message="A processing attempt cannot be cancelled.";
         return(false);
        }

      ClearPending();
      m_state=FTS_CLOSED_BAR_STATE_IDLE;
      m_last_error=reason;

      return(true);
     }

   bool Snapshot(
      SFTSClosedBarCoordinatorSnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();
      error_message="";

      if(!m_configured)
        {
         error_message="Closed-bar coordinator is not configured.";
         return(false);
        }

      snapshot.state=m_state;

      snapshot.latest_observed_bar_time=m_latest_observed_bar_time;
      snapshot.pending_bar_time=m_pending_bar_time;
      snapshot.last_committed_bar_time=m_last_committed_bar_time;

      snapshot.pending_since=m_pending_since;
      snapshot.last_attempt_time=m_last_attempt_time;
      snapshot.last_success_time=m_last_success_time;
      snapshot.last_failure_time=m_last_failure_time;

      snapshot.current_attempt=m_current_attempt;
      snapshot.maximum_attempts=m_config.maximum_attempts;

      snapshot.observations=m_observations;
      snapshot.accepted_observations=m_accepted_observations;
      snapshot.committed_bars=m_committed_bars;
      snapshot.failed_attempts=m_failed_attempts;
      snapshot.retries_started=m_retries_started;
      snapshot.duplicates_suppressed=m_duplicates_suppressed;
      snapshot.out_of_order_observations=m_out_of_order_observations;
      snapshot.newer_bars_deferred=m_newer_bars_deferred;

      snapshot.configured=m_configured;
      snapshot.pending=(m_pending_bar_time>0);
      snapshot.processing=m_processing;
      snapshot.retry_due=m_retry_due;
      snapshot.attempts_exhausted=m_attempts_exhausted;
      snapshot.valid=true;

      snapshot.last_error=m_last_error;

      string validation_error="";

      if(!snapshot.Validate(validation_error))
        {
         snapshot.valid=false;
         error_message=validation_error;
         return(false);
        }

      return(true);
     }

   bool IsConfigured() const
     {
      return(m_configured);
     }

   bool HasPendingBar() const
     {
      return(m_pending_bar_time>0);
     }

   bool IsProcessing() const
     {
      return(m_processing);
     }

   bool RetryDue() const
     {
      return(m_retry_due && !m_attempts_exhausted);
     }

   bool AttemptsExhausted() const
     {
      return(m_attempts_exhausted);
     }

   datetime PendingBarTime() const
     {
      return(m_pending_bar_time);
     }

   datetime LastCommittedBarTime() const
     {
      return(m_last_committed_bar_time);
     }

   datetime LatestObservedBarTime() const
     {
      return(m_latest_observed_bar_time);
     }

   uint CurrentAttempt() const
     {
      return(m_current_attempt);
     }

   string LastError() const
     {
      return(m_last_error);
     }
  };

#endif // FTS_CLOSED_BAR_COORDINATOR_MQH