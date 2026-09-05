//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_RecoveryGateCommitCoordinator.mqh                   |
//| Purpose: Commit Recovery authority without propagating trading.  |
//+------------------------------------------------------------------+
#ifndef FTS_RECOVERY_GATE_COMMIT_COORDINATOR_MQH
#define FTS_RECOVERY_GATE_COMMIT_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_RecoveryReconciliationCoordinator.mqh>

//+------------------------------------------------------------------+
//| Version and limits.                                              |
//+------------------------------------------------------------------+
#define FTS_RECOVERY_GATE_COMMIT_VERSION_MAJOR                 1
#define FTS_RECOVERY_GATE_COMMIT_VERSION_MINOR                 0
#define FTS_RECOVERY_GATE_COMMIT_VERSION_PATCH                 0

#define FTS_RECOVERY_GATE_COMMIT_SCHEMA_VERSION            26036
#define FTS_RECOVERY_GATE_COMMIT_MAX_TEXT_LENGTH             256

//+------------------------------------------------------------------+
//| Recovery Gate commit lifecycle.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_GATE_COMMIT_STATE
  {
   FTS_RECOVERY_GATE_COMMIT_STATE_CREATED = 0,
   FTS_RECOVERY_GATE_COMMIT_STATE_CONFIGURED,
   FTS_RECOVERY_GATE_COMMIT_STATE_CYCLE_ACTIVE,
   FTS_RECOVERY_GATE_COMMIT_STATE_COMMITTED,
   FTS_RECOVERY_GATE_COMMIT_STATE_INVALIDATED,
   FTS_RECOVERY_GATE_COMMIT_STATE_REJECTED,
   FTS_RECOVERY_GATE_COMMIT_STATE_FAILED
  };

//+------------------------------------------------------------------+
//| Typed commit issue.                                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_GATE_COMMIT_ISSUE
  {
   FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE = 0,

   FTS_RECOVERY_GATE_COMMIT_ISSUE_NOT_CONFIGURED,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_INVALID_POLICY,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_INVALID_STATE,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_INVALID_CYCLE,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_NO_ACTIVE_CYCLE,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_STALE_CYCLE,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_DUPLICATE_COMMIT,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_CYCLE_INVALIDATED,

   FTS_RECOVERY_GATE_COMMIT_ISSUE_INVALID_RECOVERY_RESULT,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_RECOVERY_NOT_COMPLETED,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_GATE_NOT_ELIGIBLE,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_INVENTORY_INCOMPLETE,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_MATCHING_INCOMPLETE,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_RECONCILIATION_INCOMPLETE,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_PERSISTENCE_INCOMPLETE,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_PENDING_SAVES,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_FAILED_SAVES,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_UNRESOLVED_ITEMS,

   FTS_RECOVERY_GATE_COMMIT_ISSUE_COMMIT_TIME_INVALID,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_EXPIRED_RESULT,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_EXPLICIT_INVALIDATION,
   FTS_RECOVERY_GATE_COMMIT_ISSUE_INTERNAL_FAILURE
  };

//+------------------------------------------------------------------+
//| State text.                                                      |
//+------------------------------------------------------------------+
string FTSRecoveryGateCommitStateToString(
   const ENUM_FTS_RECOVERY_GATE_COMMIT_STATE state)
  {
   switch(state)
     {
      case FTS_RECOVERY_GATE_COMMIT_STATE_CREATED:
         return("CREATED");

      case FTS_RECOVERY_GATE_COMMIT_STATE_CONFIGURED:
         return("CONFIGURED");

      case FTS_RECOVERY_GATE_COMMIT_STATE_CYCLE_ACTIVE:
         return("CYCLE_ACTIVE");

      case FTS_RECOVERY_GATE_COMMIT_STATE_COMMITTED:
         return("COMMITTED");

      case FTS_RECOVERY_GATE_COMMIT_STATE_INVALIDATED:
         return("INVALIDATED");

      case FTS_RECOVERY_GATE_COMMIT_STATE_REJECTED:
         return("REJECTED");

      case FTS_RECOVERY_GATE_COMMIT_STATE_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Issue text.                                                      |
//+------------------------------------------------------------------+
string FTSRecoveryGateCommitIssueToString(
   const ENUM_FTS_RECOVERY_GATE_COMMIT_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE:
         return("NONE");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_NOT_CONFIGURED:
         return("NOT_CONFIGURED");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_INVALID_POLICY:
         return("INVALID_POLICY");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_INVALID_STATE:
         return("INVALID_STATE");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_INVALID_CYCLE:
         return("INVALID_CYCLE");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_NO_ACTIVE_CYCLE:
         return("NO_ACTIVE_CYCLE");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_STALE_CYCLE:
         return("STALE_CYCLE");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_DUPLICATE_COMMIT:
         return("DUPLICATE_COMMIT");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_CYCLE_INVALIDATED:
         return("CYCLE_INVALIDATED");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_INVALID_RECOVERY_RESULT:
         return("INVALID_RECOVERY_RESULT");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_RECOVERY_NOT_COMPLETED:
         return("RECOVERY_NOT_COMPLETED");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_GATE_NOT_ELIGIBLE:
         return("GATE_NOT_ELIGIBLE");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_INVENTORY_INCOMPLETE:
         return("INVENTORY_INCOMPLETE");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_MATCHING_INCOMPLETE:
         return("MATCHING_INCOMPLETE");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_RECONCILIATION_INCOMPLETE:
         return("RECONCILIATION_INCOMPLETE");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_PERSISTENCE_INCOMPLETE:
         return("PERSISTENCE_INCOMPLETE");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_PENDING_SAVES:
         return("PENDING_SAVES");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_FAILED_SAVES:
         return("FAILED_SAVES");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_UNRESOLVED_ITEMS:
         return("UNRESOLVED_ITEMS");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_COMMIT_TIME_INVALID:
         return("COMMIT_TIME_INVALID");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_EXPIRED_RESULT:
         return("EXPIRED_RESULT");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_EXPLICIT_INVALIDATION:
         return("EXPLICIT_INVALIDATION");

      case FTS_RECOVERY_GATE_COMMIT_ISSUE_INTERNAL_FAILURE:
         return("INTERNAL_FAILURE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Bounded text.                                                    |
//+------------------------------------------------------------------+
string FTSRecoveryGateCommitTrimText(
   const string value,
   const int    maximum_length)
  {
   if(maximum_length<=0)
      return("");

   if(StringLen(value)<=maximum_length)
      return(value);

   return(StringSubstr(value,0,maximum_length));
  }

//+------------------------------------------------------------------+
//| Commit policy.                                                   |
//+------------------------------------------------------------------+
struct SFTSRecoveryGateCommitPolicy
  {
   int maximum_result_age_seconds;

   bool require_completed_state;
   bool require_gate_eligibility;

   bool require_inventory_complete;
   bool require_matching_complete;
   bool require_reconciliation_complete;
   bool require_persistence_commit_complete;

   bool reject_pending_saves;
   bool reject_failed_saves;
   bool reject_unmatched_records;
   bool reject_unmatched_brokers;
   bool reject_duplicates;
   bool reject_manual_review;
   bool reject_invalid_items;

   bool require_exact_cycle_id;
   bool reject_duplicate_commit;
   bool close_all_gates_on_new_cycle;
   bool close_all_gates_on_invalidation;

   bool valid;

   void Reset()
     {
      maximum_result_age_seconds=300;

      require_completed_state=true;
      require_gate_eligibility=true;

      require_inventory_complete=true;
      require_matching_complete=true;
      require_reconciliation_complete=true;
      require_persistence_commit_complete=true;

      reject_pending_saves=true;
      reject_failed_saves=true;
      reject_unmatched_records=true;
      reject_unmatched_brokers=true;
      reject_duplicates=true;
      reject_manual_review=true;
      reject_invalid_items=true;

      require_exact_cycle_id=true;
      reject_duplicate_commit=true;
      close_all_gates_on_new_cycle=true;
      close_all_gates_on_invalidation=true;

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
         error_message=
            "Recovery Gate commit policy is not marked valid.";

         return(false);
        }

      if(maximum_result_age_seconds<=0 ||
         maximum_result_age_seconds>86400)
        {
         error_message=
            "Recovery result maximum age is invalid.";

         return(false);
        }

      if(!require_completed_state ||
         !require_gate_eligibility ||
         !require_inventory_complete ||
         !require_matching_complete ||
         !require_reconciliation_complete ||
         !require_persistence_commit_complete ||
         !require_exact_cycle_id ||
         !reject_duplicate_commit ||
         !close_all_gates_on_new_cycle ||
         !close_all_gates_on_invalidation)
        {
         error_message=
            "Recovery Gate policy weakens mandatory fail-closed controls.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Complete represented gate snapshot.                              |
//+------------------------------------------------------------------+
struct SFTSRecoveryGateSnapshot
  {
   ulong active_recovery_cycle_id;
   ulong committed_recovery_cycle_id;

   ENUM_FTS_RECOVERY_GATE_COMMIT_STATE state;
   ENUM_FTS_RECOVERY_GATE_COMMIT_ISSUE last_issue;

   datetime cycle_start_time;
   datetime commit_time;
   datetime invalidation_time;
   datetime snapshot_time;

   bool recovery_gate_open;
   bool downstream_evaluation_eligible;

   bool portfolio_gate_open;
   bool lifecycle_gate_open;
   bool health_gate_open;
   bool trading_gate_open;
   bool entry_gate_open;
   bool risk_gate_open;
   bool execution_gate_open;

   bool cycle_active;
   bool completion_committed;
   bool invalidated;
   bool gate_closure_required;
   bool valid;

   string last_message;
   string last_error;

   void Reset()
     {
      active_recovery_cycle_id=0;
      committed_recovery_cycle_id=0;

      state=FTS_RECOVERY_GATE_COMMIT_STATE_CREATED;
      last_issue=FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE;

      cycle_start_time=0;
      commit_time=0;
      invalidation_time=0;
      snapshot_time=0;

      recovery_gate_open=false;
      downstream_evaluation_eligible=false;

      portfolio_gate_open=false;
      lifecycle_gate_open=false;
      health_gate_open=false;
      trading_gate_open=false;
      entry_gate_open=false;
      risk_gate_open=false;
      execution_gate_open=false;

      cycle_active=false;
      completion_committed=false;
      invalidated=false;
      gate_closure_required=true;
      valid=false;

      last_message="";
      last_error="";
     }

   bool RecoveryGateOpen() const
     {
      return(
         valid &&
         recovery_gate_open &&
         completion_committed &&
         !invalidated &&
         state==FTS_RECOVERY_GATE_COMMIT_STATE_COMMITTED);
     }

   bool DownstreamEvaluationEligible() const
     {
      return(
         RecoveryGateOpen() &&
         downstream_evaluation_eligible);
     }

   bool IsCommitted() const
     {
      return(
         valid &&
         completion_committed &&
         committed_recovery_cycle_id>0 &&
         state==FTS_RECOVERY_GATE_COMMIT_STATE_COMMITTED);
     }

   bool RequiresGateClosure() const
     {
      if(!valid)
         return(true);

      return(gate_closure_required);
     }

   bool TradingAuthorityDisabled() const
     {
      return(
         !portfolio_gate_open &&
         !lifecycle_gate_open &&
         !health_gate_open &&
         !trading_gate_open &&
         !entry_gate_open &&
         !risk_gate_open &&
         !execution_gate_open);
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid)
        {
         error_message=
            "Recovery Gate snapshot is not marked valid.";

         return(false);
        }

      if(snapshot_time<=0)
        {
         error_message=
            "Recovery Gate snapshot time is invalid.";

         return(false);
        }

      if(completion_committed)
        {
         if(state!=FTS_RECOVERY_GATE_COMMIT_STATE_COMMITTED ||
            active_recovery_cycle_id==0 ||
            committed_recovery_cycle_id!=active_recovery_cycle_id ||
            commit_time<=0 ||
            !recovery_gate_open ||
            !downstream_evaluation_eligible ||
            gate_closure_required ||
            invalidated)
           {
            error_message=
               "Committed Recovery Gate snapshot is inconsistent.";

            return(false);
           }
        }
      else
        {
         if(recovery_gate_open ||
            downstream_evaluation_eligible)
           {
            error_message=
               "Uncommitted Recovery snapshot contains Recovery authority.";

            return(false);
           }
        }

      if(!TradingAuthorityDisabled())
        {
         error_message=
            "Recovery Gate snapshot improperly opens downstream trading gates.";

         return(false);
        }

      if(invalidated &&
         state!=FTS_RECOVERY_GATE_COMMIT_STATE_INVALIDATED)
        {
         error_message=
            "Invalidated snapshot has inconsistent state.";

         return(false);
        }

      if(StringLen(last_message)>
            FTS_RECOVERY_GATE_COMMIT_MAX_TEXT_LENGTH ||
         StringLen(last_error)>
            FTS_RECOVERY_GATE_COMMIT_MAX_TEXT_LENGTH)
        {
         error_message=
            "Recovery Gate diagnostic text exceeds supported length.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Result of a begin, commit, or invalidate operation.              |
//+------------------------------------------------------------------+
struct SFTSRecoveryGateCommitResult
  {
   int schema_version;

   ulong operation_id;
   ulong recovery_cycle_id;

   ENUM_FTS_RECOVERY_GATE_COMMIT_STATE state;
   ENUM_FTS_RECOVERY_GATE_COMMIT_ISSUE issue;

   datetime operation_time;

   bool accepted;
   bool committed;
   bool recovery_gate_open;
   bool downstream_evaluation_eligible;
   bool trading_authority_enabled;
   bool gate_closure_required;
   bool valid;

   string message;
   string error_message;

   SFTSRecoveryGateSnapshot gate_snapshot;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=
         FTS_RECOVERY_GATE_COMMIT_SCHEMA_VERSION;

      operation_id=0;
      recovery_cycle_id=0;

      state=FTS_RECOVERY_GATE_COMMIT_STATE_CREATED;
      issue=FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE;

      operation_time=0;

      accepted=false;
      committed=false;
      recovery_gate_open=false;
      downstream_evaluation_eligible=false;
      trading_authority_enabled=false;
      gate_closure_required=true;
      valid=false;

      message="";
      error_message="";

      gate_snapshot.Reset();
      operation_result.Reset();
     }

   bool IsCommitted() const
     {
      return(
         valid &&
         accepted &&
         committed &&
         recovery_gate_open &&
         downstream_evaluation_eligible &&
         !trading_authority_enabled &&
         !gate_closure_required &&
         state==FTS_RECOVERY_GATE_COMMIT_STATE_COMMITTED &&
         issue==FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE);
     }

   bool RequiresGateClosure() const
     {
      if(!valid)
         return(true);

      return(gate_closure_required);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Recovery Gate commit result is not marked valid.";

         return(false);
        }

      if(schema_version!=
         FTS_RECOVERY_GATE_COMMIT_SCHEMA_VERSION)
        {
         validation_error=
            "Recovery Gate commit schema is unsupported.";

         return(false);
        }

      if(operation_id==0 ||
         recovery_cycle_id==0 ||
         operation_time<=0)
        {
         validation_error=
            "Recovery Gate commit result has invalid identity.";

         return(false);
        }

      if(committed)
        {
         if(!accepted ||
            state!=FTS_RECOVERY_GATE_COMMIT_STATE_COMMITTED ||
            issue!=FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE ||
            !recovery_gate_open ||
            !downstream_evaluation_eligible ||
            trading_authority_enabled ||
            gate_closure_required)
           {
            validation_error=
               "Successful Recovery Gate commit result is inconsistent.";

            return(false);
           }
        }
      else
        {
         if(recovery_gate_open ||
            downstream_evaluation_eligible ||
            trading_authority_enabled)
           {
            validation_error=
               "Non-committed result contains runtime authority.";

            return(false);
           }
        }

      string snapshot_error="";

      if(!gate_snapshot.Validate(snapshot_error))
        {
         validation_error=
            "Recovery Gate snapshot is invalid: "+
            snapshot_error;

         return(false);
        }

      string operation_error="";

      if(!operation_result.Validate(operation_error))
        {
         validation_error=
            "Recovery Gate operation result is invalid: "+
            operation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Recovery completion commit coordinator.                          |
//+------------------------------------------------------------------+
class CFTSRecoveryGateCommitCoordinator
  {
private:
   SFTSRecoveryGateCommitPolicy m_policy;
   SFTSRecoveryGateSnapshot m_snapshot;

   ulong m_next_operation_id;

   bool m_configured;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0)
         m_next_operation_id=1;

      const ulong operation_id=m_next_operation_id;

      m_next_operation_id++;

      if(m_next_operation_id==0)
         m_next_operation_id=1;

      return(operation_id);
     }

   void CloseAllRepresentedGates()
     {
      m_snapshot.recovery_gate_open=false;
      m_snapshot.downstream_evaluation_eligible=false;

      m_snapshot.portfolio_gate_open=false;
      m_snapshot.lifecycle_gate_open=false;
      m_snapshot.health_gate_open=false;
      m_snapshot.trading_gate_open=false;
      m_snapshot.entry_gate_open=false;
      m_snapshot.risk_gate_open=false;
      m_snapshot.execution_gate_open=false;

      m_snapshot.gate_closure_required=true;
     }

   void CopySnapshot(
      const datetime snapshot_time,
      SFTSRecoveryGateSnapshot &destination)
     {
      m_snapshot.snapshot_time=snapshot_time;
      m_snapshot.valid=true;

      destination=m_snapshot;
     }

   bool BuildOperationResult(
      const ulong operation_id,
      const ulong cycle_id,
      const datetime operation_time,
      const bool success,
      const ENUM_FTS_RECOVERY_GATE_COMMIT_ISSUE issue,
      const string field_name,
      const string message,
      SFTSOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();
      error_message="";

      string operation_error="";

      if(success)
        {
         if(!FTSBuildCoreCommittedResult(
               operation_id,
               cycle_id,
               0,
               cycle_id,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               FTS_OPERATION_COMPONENT_RECOVERY,
               operation_time,
               0,
               message,
               operation_result,
               operation_error))
           {
            error_message=operation_error;
            return(false);
           }

         return(true);
        }

      if(!FTSBuildSafetyRejectionResult(
            operation_id,
            cycle_id,
            0,
            cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_RECOVERY,
            operation_time,
            0,
            (int)issue,
            field_name,
            message,
            operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

      return(true);
     }

   bool BuildResult(
      const ulong operation_id,
      const ulong cycle_id,
      const datetime operation_time,
      const ENUM_FTS_RECOVERY_GATE_COMMIT_STATE state,
      const ENUM_FTS_RECOVERY_GATE_COMMIT_ISSUE issue,
      const bool accepted,
      const bool committed,
      const string message,
      const string detailed_error,
      SFTSRecoveryGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      result.operation_id=operation_id;
      result.recovery_cycle_id=cycle_id;
      result.state=state;
      result.issue=issue;
      result.operation_time=operation_time;

      result.accepted=accepted;
      result.committed=committed;

      result.recovery_gate_open=
         committed && m_snapshot.recovery_gate_open;

      result.downstream_evaluation_eligible=
         committed &&
         m_snapshot.downstream_evaluation_eligible;

      result.trading_authority_enabled=false;

      result.gate_closure_required=
         !committed;

      result.message=
         FTSRecoveryGateCommitTrimText(
            message,
            FTS_RECOVERY_GATE_COMMIT_MAX_TEXT_LENGTH);

      result.error_message=
         FTSRecoveryGateCommitTrimText(
            detailed_error,
            FTS_RECOVERY_GATE_COMMIT_MAX_TEXT_LENGTH);

      CopySnapshot(operation_time,result.gate_snapshot);

      if(!BuildOperationResult(
            operation_id,
            cycle_id,
            operation_time,
            committed,
            issue,
            "recovery_gate_commit",
            result.message,
            result.operation_result,
            error_message))
         return(false);

      result.valid=true;

      string validation_error="";

      if(!result.Validate(validation_error))
        {
         result.valid=false;
         error_message=validation_error;
         return(false);
        }

      return(true);
     }

   bool Reject(
      const ulong cycle_id,
      const datetime operation_time,
      const ENUM_FTS_RECOVERY_GATE_COMMIT_ISSUE issue,
      const string message,
      SFTSRecoveryGateCommitResult &result,
      string &error_message)
     {
      CloseAllRepresentedGates();

      m_snapshot.state=
         FTS_RECOVERY_GATE_COMMIT_STATE_REJECTED;

      m_snapshot.last_issue=issue;
      m_snapshot.completion_committed=false;
      m_snapshot.committed_recovery_cycle_id=0;
      m_snapshot.commit_time=0;
      m_snapshot.last_message=
         FTSRecoveryGateCommitTrimText(
            message,
            FTS_RECOVERY_GATE_COMMIT_MAX_TEXT_LENGTH);

      m_snapshot.last_error=
         FTSRecoveryGateCommitIssueToString(issue);

      return(
         BuildResult(
            NextOperationId(),
            cycle_id,
            operation_time,
            FTS_RECOVERY_GATE_COMMIT_STATE_REJECTED,
            issue,
            false,
            false,
            message,
            m_snapshot.last_error,
            result,
            error_message));
     }

   bool ValidateRecoveryResultForCommit(
      const SFTSRecoveryCoordinatorResult &recovery_result,
      const datetime commit_time,
      ENUM_FTS_RECOVERY_GATE_COMMIT_ISSUE &issue,
      string &message)
     {
      issue=FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE;
      message="";

      string recovery_error="";

      if(!recovery_result.Validate(recovery_error))
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_INVALID_RECOVERY_RESULT;

         message=
            "Repository-wide Recovery result is invalid: "+
            recovery_error;

         return(false);
        }

      if(m_policy.require_exact_cycle_id &&
         recovery_result.cycle_id!=
            m_snapshot.active_recovery_cycle_id)
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_STALE_CYCLE;

         message=
            "Recovery result cycle does not match the active Recovery cycle.";

         return(false);
        }

      if(m_policy.require_completed_state &&
         recovery_result.state!=
            FTS_RECOVERY_COORDINATOR_STATE_COMPLETED)
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_RECOVERY_NOT_COMPLETED;

         message=
            "Repository-wide Recovery has not reached completed state.";

         return(false);
        }

      if(m_policy.require_gate_eligibility &&
         !recovery_result.CanOpenRecoveryGate())
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_GATE_NOT_ELIGIBLE;

         message=
            "Repository-wide Recovery did not authorize Recovery Gate eligibility.";

         return(false);
        }

      if(m_policy.require_inventory_complete &&
         !recovery_result.inventory_complete)
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_INVENTORY_INCOMPLETE;

         message=
            "Recovery inventory is incomplete.";

         return(false);
        }

      if(m_policy.require_matching_complete &&
         !recovery_result.matching_complete)
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_MATCHING_INCOMPLETE;

         message=
            "Recovery matching is incomplete.";

         return(false);
        }

      if(m_policy.require_reconciliation_complete &&
         !recovery_result.reconciliation_complete)
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_RECONCILIATION_INCOMPLETE;

         message=
            "Recovery reconciliation is incomplete.";

         return(false);
        }

      if(m_policy.require_persistence_commit_complete &&
         !recovery_result.persistence_commit_complete)
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_PERSISTENCE_INCOMPLETE;

         message=
            "Recovery persistence commit is incomplete.";

         return(false);
        }

      if(m_policy.reject_pending_saves &&
         recovery_result.pending_save_count>0)
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_PENDING_SAVES;

         message=
            "Recovery contains pending persistence saves.";

         return(false);
        }

      if(m_policy.reject_failed_saves &&
         recovery_result.failed_save_count>0)
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_FAILED_SAVES;

         message=
            "Recovery contains failed persistence saves.";

         return(false);
        }

      if((m_policy.reject_unmatched_records &&
          recovery_result.unmatched_record_count>0) ||
         (m_policy.reject_unmatched_brokers &&
          recovery_result.unmatched_broker_count>0) ||
         (m_policy.reject_duplicates &&
          recovery_result.duplicate_count>0) ||
         (m_policy.reject_manual_review &&
          recovery_result.manual_review_count>0) ||
         (m_policy.reject_invalid_items &&
          recovery_result.invalid_count>0))
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_UNRESOLVED_ITEMS;

         message=
            "Recovery result contains unresolved repository items.";

         return(false);
        }

      if(recovery_result.cycle_end_time<=0 ||
         commit_time<recovery_result.cycle_end_time)
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_COMMIT_TIME_INVALID;

         message=
            "Recovery commit time precedes Recovery completion.";

         return(false);
        }

      const long result_age_seconds=
         (long)(commit_time-recovery_result.cycle_end_time);

      if(result_age_seconds>
         m_policy.maximum_result_age_seconds)
        {
         issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_EXPIRED_RESULT;

         message=
            "Recovery completion result is too old to commit.";

         return(false);
        }

      return(true);
     }

public:
   CFTSRecoveryGateCommitCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_snapshot.Reset();

      m_next_operation_id=1;
      m_configured=false;
     }

   bool Configure(
      const SFTSRecoveryGateCommitPolicy &policy,
      string                             &error_message)
     {
      error_message="";

      string policy_error="";

      if(!policy.Validate(policy_error))
        {
         m_snapshot.state=
            FTS_RECOVERY_GATE_COMMIT_STATE_FAILED;

         m_snapshot.last_issue=
            FTS_RECOVERY_GATE_COMMIT_ISSUE_INVALID_POLICY;

         m_snapshot.last_error=
            FTSRecoveryGateCommitTrimText(
               policy_error,
               FTS_RECOVERY_GATE_COMMIT_MAX_TEXT_LENGTH);

         CloseAllRepresentedGates();

         error_message=policy_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;

      m_snapshot.Reset();

      m_snapshot.state=
         FTS_RECOVERY_GATE_COMMIT_STATE_CONFIGURED;

      m_snapshot.last_issue=
         FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE;

      m_snapshot.gate_closure_required=true;
      m_snapshot.valid=true;

      return(true);
     }

   bool BeginRecoveryCycle(
      const ulong recovery_cycle_id,
      const datetime cycle_start_time,
      SFTSRecoveryGateCommitResult &result,
      string                       &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
        {
         return(
            Reject(
               recovery_cycle_id,
               cycle_start_time,
               FTS_RECOVERY_GATE_COMMIT_ISSUE_NOT_CONFIGURED,
               "Recovery Gate commit coordinator is not configured.",
               result,
               error_message));
        }

      if(recovery_cycle_id==0 ||
         cycle_start_time<=0)
        {
         return(
            Reject(
               recovery_cycle_id==0 ? 1 : recovery_cycle_id,
               cycle_start_time<=0 ? TimeLocal() : cycle_start_time,
               FTS_RECOVERY_GATE_COMMIT_ISSUE_INVALID_CYCLE,
               "Recovery cycle identity is invalid.",
               result,
               error_message));
        }

      if(m_policy.close_all_gates_on_new_cycle)
         CloseAllRepresentedGates();

      m_snapshot.active_recovery_cycle_id=
         recovery_cycle_id;

      m_snapshot.committed_recovery_cycle_id=0;

      m_snapshot.state=
         FTS_RECOVERY_GATE_COMMIT_STATE_CYCLE_ACTIVE;

      m_snapshot.last_issue=
         FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE;

      m_snapshot.cycle_start_time=cycle_start_time;
      m_snapshot.commit_time=0;
      m_snapshot.invalidation_time=0;

      m_snapshot.cycle_active=true;
      m_snapshot.completion_committed=false;
      m_snapshot.invalidated=false;
      m_snapshot.gate_closure_required=true;

      m_snapshot.last_message=
         "Recovery cycle started; all represented gates are closed.";

      m_snapshot.last_error="";
      m_snapshot.valid=true;

      return(
         BuildResult(
            NextOperationId(),
            recovery_cycle_id,
            cycle_start_time,
            FTS_RECOVERY_GATE_COMMIT_STATE_CYCLE_ACTIVE,
            FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE,
            true,
            false,
            m_snapshot.last_message,
            "",
            result,
            error_message));
     }

   bool CommitRecoveryCompletion(
      const SFTSRecoveryCoordinatorResult &recovery_result,
      const datetime                       commit_time,
      SFTSRecoveryGateCommitResult        &result,
      string                              &error_message)
     {
      result.Reset();
      error_message="";

      ulong result_cycle_id=
         recovery_result.cycle_id;

      if(result_cycle_id==0)
         result_cycle_id=
            (m_snapshot.active_recovery_cycle_id>0 ?
             m_snapshot.active_recovery_cycle_id :
             1);

      if(!m_configured)
        {
         return(
            Reject(
               result_cycle_id,
               commit_time,
               FTS_RECOVERY_GATE_COMMIT_ISSUE_NOT_CONFIGURED,
               "Recovery Gate commit coordinator is not configured.",
               result,
               error_message));
        }

      if(!m_snapshot.cycle_active ||
         m_snapshot.active_recovery_cycle_id==0)
        {
         return(
            Reject(
               result_cycle_id,
               commit_time,
               FTS_RECOVERY_GATE_COMMIT_ISSUE_NO_ACTIVE_CYCLE,
               "No active Recovery cycle is available for completion commit.",
               result,
               error_message));
        }

      if(m_snapshot.invalidated ||
         m_snapshot.state==
            FTS_RECOVERY_GATE_COMMIT_STATE_INVALIDATED)
        {
         return(
            Reject(
               result_cycle_id,
               commit_time,
               FTS_RECOVERY_GATE_COMMIT_ISSUE_CYCLE_INVALIDATED,
               "The active Recovery cycle was invalidated.",
               result,
               error_message));
        }

      if(m_policy.reject_duplicate_commit &&
         m_snapshot.completion_committed)
        {
         return(
            Reject(
               result_cycle_id,
               commit_time,
               FTS_RECOVERY_GATE_COMMIT_ISSUE_DUPLICATE_COMMIT,
               "Recovery completion was already committed for this cycle.",
               result,
               error_message));
        }

      if(commit_time<=0)
        {
         return(
            Reject(
               result_cycle_id,
               TimeLocal(),
               FTS_RECOVERY_GATE_COMMIT_ISSUE_COMMIT_TIME_INVALID,
               "Recovery completion commit time is invalid.",
               result,
               error_message));
        }

      ENUM_FTS_RECOVERY_GATE_COMMIT_ISSUE validation_issue=
         FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE;

      string validation_message="";

      if(!ValidateRecoveryResultForCommit(
            recovery_result,
            commit_time,
            validation_issue,
            validation_message))
        {
         return(
            Reject(
               result_cycle_id,
               commit_time,
               validation_issue,
               validation_message,
               result,
               error_message));
        }

      CloseAllRepresentedGates();

      m_snapshot.recovery_gate_open=true;
      m_snapshot.downstream_evaluation_eligible=true;

      m_snapshot.portfolio_gate_open=false;
      m_snapshot.lifecycle_gate_open=false;
      m_snapshot.health_gate_open=false;
      m_snapshot.trading_gate_open=false;
      m_snapshot.entry_gate_open=false;
      m_snapshot.risk_gate_open=false;
      m_snapshot.execution_gate_open=false;

      m_snapshot.committed_recovery_cycle_id=
         recovery_result.cycle_id;

      m_snapshot.state=
         FTS_RECOVERY_GATE_COMMIT_STATE_COMMITTED;

      m_snapshot.last_issue=
         FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE;

      m_snapshot.commit_time=commit_time;
      m_snapshot.invalidation_time=0;

      m_snapshot.cycle_active=true;
      m_snapshot.completion_committed=true;
      m_snapshot.invalidated=false;
      m_snapshot.gate_closure_required=false;

      m_snapshot.last_message=
         "Recovery completion committed; downstream gate evaluation is eligible.";

      m_snapshot.last_error="";
      m_snapshot.valid=true;

      return(
         BuildResult(
            NextOperationId(),
            recovery_result.cycle_id,
            commit_time,
            FTS_RECOVERY_GATE_COMMIT_STATE_COMMITTED,
            FTS_RECOVERY_GATE_COMMIT_ISSUE_NONE,
            true,
            true,
            m_snapshot.last_message,
            "",
            result,
            error_message));
     }

   bool InvalidateRecoveryCommit(
      const ulong recovery_cycle_id,
      const datetime invalidation_time,
      const string reason,
      SFTSRecoveryGateCommitResult &result,
      string                       &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
        {
         return(
            Reject(
               recovery_cycle_id==0 ? 1 : recovery_cycle_id,
               invalidation_time,
               FTS_RECOVERY_GATE_COMMIT_ISSUE_NOT_CONFIGURED,
               "Recovery Gate commit coordinator is not configured.",
               result,
               error_message));
        }

      if(recovery_cycle_id==0 ||
         recovery_cycle_id!=m_snapshot.active_recovery_cycle_id)
        {
         return(
            Reject(
               recovery_cycle_id==0 ? 1 : recovery_cycle_id,
               invalidation_time,
               FTS_RECOVERY_GATE_COMMIT_ISSUE_STALE_CYCLE,
               "Recovery invalidation references a non-active cycle.",
               result,
               error_message));
        }

      if(invalidation_time<=0)
        {
         return(
            Reject(
               recovery_cycle_id,
               TimeLocal(),
               FTS_RECOVERY_GATE_COMMIT_ISSUE_COMMIT_TIME_INVALID,
               "Recovery invalidation time is invalid.",
               result,
               error_message));
        }

      if(m_policy.close_all_gates_on_invalidation)
         CloseAllRepresentedGates();

      m_snapshot.state=
         FTS_RECOVERY_GATE_COMMIT_STATE_INVALIDATED;

      m_snapshot.last_issue=
         FTS_RECOVERY_GATE_COMMIT_ISSUE_EXPLICIT_INVALIDATION;

      m_snapshot.committed_recovery_cycle_id=0;
      m_snapshot.commit_time=0;
      m_snapshot.invalidation_time=invalidation_time;

      m_snapshot.cycle_active=false;
      m_snapshot.completion_committed=false;
      m_snapshot.invalidated=true;
      m_snapshot.gate_closure_required=true;

      m_snapshot.last_message=
         FTSRecoveryGateCommitTrimText(
            reason,
            FTS_RECOVERY_GATE_COMMIT_MAX_TEXT_LENGTH);

      if(StringLen(m_snapshot.last_message)==0)
         m_snapshot.last_message=
            "Recovery authority was explicitly invalidated.";

      m_snapshot.last_error=
         "EXPLICIT_INVALIDATION";

      m_snapshot.valid=true;

      return(
         BuildResult(
            NextOperationId(),
            recovery_cycle_id,
            invalidation_time,
            FTS_RECOVERY_GATE_COMMIT_STATE_INVALIDATED,
            FTS_RECOVERY_GATE_COMMIT_ISSUE_EXPLICIT_INVALIDATION,
            true,
            false,
            m_snapshot.last_message,
            m_snapshot.last_error,
            result,
            error_message));
     }

   bool Snapshot(
      const datetime snapshot_time,
      SFTSRecoveryGateSnapshot &snapshot,
      string                   &error_message)
     {
      snapshot.Reset();
      error_message="";

      if(!m_configured)
        {
         error_message=
            "Recovery Gate commit coordinator is not configured.";

         return(false);
        }

      if(snapshot_time<=0)
        {
         error_message=
            "Recovery Gate snapshot time is invalid.";

         return(false);
        }

      CopySnapshot(snapshot_time,snapshot);

      return(snapshot.Validate(error_message));
     }

   bool RecoveryGateOpen() const
     {
      return(m_snapshot.RecoveryGateOpen());
     }

   bool DownstreamEvaluationEligible() const
     {
      return(m_snapshot.DownstreamEvaluationEligible());
     }

   bool IsCommitted() const
     {
      return(m_snapshot.IsCommitted());
     }

   bool RequiresGateClosure() const
     {
      return(m_snapshot.RequiresGateClosure());
     }

   ulong ActiveRecoveryCycleId() const
     {
      return(m_snapshot.active_recovery_cycle_id);
     }

   ulong CommittedRecoveryCycleId() const
     {
      return(m_snapshot.committed_recovery_cycle_id);
     }

   ENUM_FTS_RECOVERY_GATE_COMMIT_STATE State() const
     {
      return(m_snapshot.state);
     }
  };

#endif // FTS_RECOVERY_GATE_COMMIT_COORDINATOR_MQH