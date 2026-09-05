//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_LifecycleGateCommitCoordinator.mqh                  |
//+------------------------------------------------------------------+
#ifndef FTS_LIFECYCLE_GATE_COMMIT_COORDINATOR_MQH
#define FTS_LIFECYCLE_GATE_COMMIT_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_RecoveryGateCommitCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_PortfolioGateCommitCoordinator.mqh>

//+------------------------------------------------------------------+
//| Version and limits.                                              |
//+------------------------------------------------------------------+
#define FTS_LIFECYCLE_GATE_VERSION_MAJOR                     1
#define FTS_LIFECYCLE_GATE_VERSION_MINOR                     0
#define FTS_LIFECYCLE_GATE_VERSION_PATCH                     0

#define FTS_LIFECYCLE_GATE_SCHEMA_VERSION                26038
#define FTS_LIFECYCLE_GATE_MAX_TEXT_LENGTH                 256

//+------------------------------------------------------------------+
//| Lifecycle Gate state.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIFECYCLE_GATE_STATE
  {
   FTS_LIFECYCLE_GATE_STATE_CREATED = 0,
   FTS_LIFECYCLE_GATE_STATE_CONFIGURED,
   FTS_LIFECYCLE_GATE_STATE_CYCLE_ACTIVE,
   FTS_LIFECYCLE_GATE_STATE_COMMITTED,
   FTS_LIFECYCLE_GATE_STATE_INVALIDATED,
   FTS_LIFECYCLE_GATE_STATE_REJECTED,
   FTS_LIFECYCLE_GATE_STATE_FAILED
  };

//+------------------------------------------------------------------+
//| Typed Lifecycle Gate issue.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIFECYCLE_GATE_ISSUE
  {
   FTS_LIFECYCLE_GATE_ISSUE_NONE = 0,

   FTS_LIFECYCLE_GATE_ISSUE_NOT_CONFIGURED,
   FTS_LIFECYCLE_GATE_ISSUE_INVALID_POLICY,
   FTS_LIFECYCLE_GATE_ISSUE_INVALID_STATE,
   FTS_LIFECYCLE_GATE_ISSUE_INVALID_CYCLE,
   FTS_LIFECYCLE_GATE_ISSUE_STALE_CYCLE,
   FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_COMMIT,
   FTS_LIFECYCLE_GATE_ISSUE_CYCLE_INVALIDATED,

   FTS_LIFECYCLE_GATE_ISSUE_RECOVERY_NOT_COMMITTED,
   FTS_LIFECYCLE_GATE_ISSUE_RECOVERY_GATE_CLOSED,
   FTS_LIFECYCLE_GATE_ISSUE_PORTFOLIO_NOT_COMMITTED,
   FTS_LIFECYCLE_GATE_ISSUE_PORTFOLIO_GATE_CLOSED,
   FTS_LIFECYCLE_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH,
   FTS_LIFECYCLE_GATE_ISSUE_PORTFOLIO_CYCLE_MISMATCH,

   FTS_LIFECYCLE_GATE_ISSUE_INVALID_SNAPSHOT,
   FTS_LIFECYCLE_GATE_ISSUE_STALE_SNAPSHOT,
   FTS_LIFECYCLE_GATE_ISSUE_INVENTORY_INCOMPLETE,
   FTS_LIFECYCLE_GATE_ISSUE_INVENTORY_UNSYNCHRONIZED,

   FTS_LIFECYCLE_GATE_ISSUE_POSITION_COUNT_MISMATCH,
   FTS_LIFECYCLE_GATE_ISSUE_ORPHAN_POSITION,
   FTS_LIFECYCLE_GATE_ISSUE_ORPHAN_LIFECYCLE,
   FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_POSITION,
   FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_LIFECYCLE,
   FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_APPROVED_PLAN,
   FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_EXECUTION,
   FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_PERSISTENCE,

   FTS_LIFECYCLE_GATE_ISSUE_MISSING_APPROVED_PLAN,
   FTS_LIFECYCLE_GATE_ISSUE_MISSING_EXECUTION,
   FTS_LIFECYCLE_GATE_ISSUE_MISSING_PERSISTENCE,
   FTS_LIFECYCLE_GATE_ISSUE_MISSING_POSITION_TICKET,
   FTS_LIFECYCLE_GATE_ISSUE_MISSING_ENTRY_DEAL,
   FTS_LIFECYCLE_GATE_ISSUE_MISSING_TP_LADDER,
   FTS_LIFECYCLE_GATE_ISSUE_MISSING_MANAGEMENT_OWNER,

   FTS_LIFECYCLE_GATE_ISSUE_ACTIVE_POSITION_CLOSED_LIFECYCLE,
   FTS_LIFECYCLE_GATE_ISSUE_CLOSED_POSITION_ACTIVE_LIFECYCLE,
   FTS_LIFECYCLE_GATE_ISSUE_UNRESOLVED_TRANSACTION,
   FTS_LIFECYCLE_GATE_ISSUE_PERSISTENCE_INTEGRITY,
   FTS_LIFECYCLE_GATE_ISSUE_MANAGEMENT_STATE_INVALID,

   FTS_LIFECYCLE_GATE_ISSUE_COMMIT_TIME_INVALID,
   FTS_LIFECYCLE_GATE_ISSUE_EXPLICIT_INVALIDATION,
   FTS_LIFECYCLE_GATE_ISSUE_INTERNAL_FAILURE
  };

//+------------------------------------------------------------------+
//| State text.                                                      |
//+------------------------------------------------------------------+
string FTSLifecycleGateStateToString(
   const ENUM_FTS_LIFECYCLE_GATE_STATE state)
  {
   switch(state)
     {
      case FTS_LIFECYCLE_GATE_STATE_CREATED:
         return("CREATED");

      case FTS_LIFECYCLE_GATE_STATE_CONFIGURED:
         return("CONFIGURED");

      case FTS_LIFECYCLE_GATE_STATE_CYCLE_ACTIVE:
         return("CYCLE_ACTIVE");

      case FTS_LIFECYCLE_GATE_STATE_COMMITTED:
         return("COMMITTED");

      case FTS_LIFECYCLE_GATE_STATE_INVALIDATED:
         return("INVALIDATED");

      case FTS_LIFECYCLE_GATE_STATE_REJECTED:
         return("REJECTED");

      case FTS_LIFECYCLE_GATE_STATE_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Issue text.                                                      |
//+------------------------------------------------------------------+
string FTSLifecycleGateIssueToString(
   const ENUM_FTS_LIFECYCLE_GATE_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_LIFECYCLE_GATE_ISSUE_NONE:
         return("NONE");

      case FTS_LIFECYCLE_GATE_ISSUE_NOT_CONFIGURED:
         return("NOT_CONFIGURED");

      case FTS_LIFECYCLE_GATE_ISSUE_INVALID_POLICY:
         return("INVALID_POLICY");

      case FTS_LIFECYCLE_GATE_ISSUE_INVALID_STATE:
         return("INVALID_STATE");

      case FTS_LIFECYCLE_GATE_ISSUE_INVALID_CYCLE:
         return("INVALID_CYCLE");

      case FTS_LIFECYCLE_GATE_ISSUE_STALE_CYCLE:
         return("STALE_CYCLE");

      case FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_COMMIT:
         return("DUPLICATE_COMMIT");

      case FTS_LIFECYCLE_GATE_ISSUE_CYCLE_INVALIDATED:
         return("CYCLE_INVALIDATED");

      case FTS_LIFECYCLE_GATE_ISSUE_RECOVERY_NOT_COMMITTED:
         return("RECOVERY_NOT_COMMITTED");

      case FTS_LIFECYCLE_GATE_ISSUE_RECOVERY_GATE_CLOSED:
         return("RECOVERY_GATE_CLOSED");

      case FTS_LIFECYCLE_GATE_ISSUE_PORTFOLIO_NOT_COMMITTED:
         return("PORTFOLIO_NOT_COMMITTED");

      case FTS_LIFECYCLE_GATE_ISSUE_PORTFOLIO_GATE_CLOSED:
         return("PORTFOLIO_GATE_CLOSED");

      case FTS_LIFECYCLE_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH:
         return("RECOVERY_CYCLE_MISMATCH");

      case FTS_LIFECYCLE_GATE_ISSUE_PORTFOLIO_CYCLE_MISMATCH:
         return("PORTFOLIO_CYCLE_MISMATCH");

      case FTS_LIFECYCLE_GATE_ISSUE_INVALID_SNAPSHOT:
         return("INVALID_SNAPSHOT");

      case FTS_LIFECYCLE_GATE_ISSUE_STALE_SNAPSHOT:
         return("STALE_SNAPSHOT");

      case FTS_LIFECYCLE_GATE_ISSUE_INVENTORY_INCOMPLETE:
         return("INVENTORY_INCOMPLETE");

      case FTS_LIFECYCLE_GATE_ISSUE_INVENTORY_UNSYNCHRONIZED:
         return("INVENTORY_UNSYNCHRONIZED");

      case FTS_LIFECYCLE_GATE_ISSUE_POSITION_COUNT_MISMATCH:
         return("POSITION_COUNT_MISMATCH");

      case FTS_LIFECYCLE_GATE_ISSUE_ORPHAN_POSITION:
         return("ORPHAN_POSITION");

      case FTS_LIFECYCLE_GATE_ISSUE_ORPHAN_LIFECYCLE:
         return("ORPHAN_LIFECYCLE");

      case FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_POSITION:
         return("DUPLICATE_POSITION");

      case FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_LIFECYCLE:
         return("DUPLICATE_LIFECYCLE");

      case FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_APPROVED_PLAN:
         return("DUPLICATE_APPROVED_PLAN");

      case FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_EXECUTION:
         return("DUPLICATE_EXECUTION");

      case FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_PERSISTENCE:
         return("DUPLICATE_PERSISTENCE");

      case FTS_LIFECYCLE_GATE_ISSUE_MISSING_APPROVED_PLAN:
         return("MISSING_APPROVED_PLAN");

      case FTS_LIFECYCLE_GATE_ISSUE_MISSING_EXECUTION:
         return("MISSING_EXECUTION");

      case FTS_LIFECYCLE_GATE_ISSUE_MISSING_PERSISTENCE:
         return("MISSING_PERSISTENCE");

      case FTS_LIFECYCLE_GATE_ISSUE_MISSING_POSITION_TICKET:
         return("MISSING_POSITION_TICKET");

      case FTS_LIFECYCLE_GATE_ISSUE_MISSING_ENTRY_DEAL:
         return("MISSING_ENTRY_DEAL");

      case FTS_LIFECYCLE_GATE_ISSUE_MISSING_TP_LADDER:
         return("MISSING_TP_LADDER");

      case FTS_LIFECYCLE_GATE_ISSUE_MISSING_MANAGEMENT_OWNER:
         return("MISSING_MANAGEMENT_OWNER");

      case FTS_LIFECYCLE_GATE_ISSUE_ACTIVE_POSITION_CLOSED_LIFECYCLE:
         return("ACTIVE_POSITION_CLOSED_LIFECYCLE");

      case FTS_LIFECYCLE_GATE_ISSUE_CLOSED_POSITION_ACTIVE_LIFECYCLE:
         return("CLOSED_POSITION_ACTIVE_LIFECYCLE");

      case FTS_LIFECYCLE_GATE_ISSUE_UNRESOLVED_TRANSACTION:
         return("UNRESOLVED_TRANSACTION");

      case FTS_LIFECYCLE_GATE_ISSUE_PERSISTENCE_INTEGRITY:
         return("PERSISTENCE_INTEGRITY");

      case FTS_LIFECYCLE_GATE_ISSUE_MANAGEMENT_STATE_INVALID:
         return("MANAGEMENT_STATE_INVALID");

      case FTS_LIFECYCLE_GATE_ISSUE_COMMIT_TIME_INVALID:
         return("COMMIT_TIME_INVALID");

      case FTS_LIFECYCLE_GATE_ISSUE_EXPLICIT_INVALIDATION:
         return("EXPLICIT_INVALIDATION");

      case FTS_LIFECYCLE_GATE_ISSUE_INTERNAL_FAILURE:
         return("INTERNAL_FAILURE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Bounded text helper.                                             |
//+------------------------------------------------------------------+
string FTSLifecycleGateTrimText(
   const string value,
   const int maximum_length)
  {
   if(maximum_length<=0)
      return("");

   if(StringLen(value)<=maximum_length)
      return(value);

   return(StringSubstr(value,0,maximum_length));
  }

//+------------------------------------------------------------------+
//| Lifecycle provenance inventory.                                  |
//+------------------------------------------------------------------+
struct SFTSLifecycleProvenanceSnapshot
  {
   ulong lifecycle_cycle_id;
   ulong portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong snapshot_id;

   datetime snapshot_time;

   int active_position_count;
   int active_lifecycle_count;
   int matched_position_lifecycle_count;

   int orphan_position_count;
   int orphan_lifecycle_count;

   int duplicate_position_ticket_count;
   int duplicate_lifecycle_id_count;
   int duplicate_approved_plan_id_count;
   int duplicate_execution_id_count;
   int duplicate_persistence_id_count;

   int missing_approved_plan_count;
   int missing_execution_record_count;
   int missing_persistence_record_count;
   int missing_position_ticket_count;
   int missing_entry_deal_ticket_count;
   int missing_tp_ladder_count;
   int missing_position_management_owner_count;

   int active_position_closed_lifecycle_count;
   int closed_position_active_lifecycle_count;

   int unresolved_transaction_count;
   int persistence_integrity_failure_count;
   int invalid_management_state_count;

   bool inventory_complete;
   bool inventory_synchronized;
   bool broker_positions_current;
   bool persistence_current;
   bool lifecycle_state_current;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      lifecycle_cycle_id=0;
      portfolio_cycle_id=0;
      recovery_cycle_id=0;
      snapshot_id=0;

      snapshot_time=0;

      active_position_count=0;
      active_lifecycle_count=0;
      matched_position_lifecycle_count=0;

      orphan_position_count=0;
      orphan_lifecycle_count=0;

      duplicate_position_ticket_count=0;
      duplicate_lifecycle_id_count=0;
      duplicate_approved_plan_id_count=0;
      duplicate_execution_id_count=0;
      duplicate_persistence_id_count=0;

      missing_approved_plan_count=0;
      missing_execution_record_count=0;
      missing_persistence_record_count=0;
      missing_position_ticket_count=0;
      missing_entry_deal_ticket_count=0;
      missing_tp_ladder_count=0;
      missing_position_management_owner_count=0;

      active_position_closed_lifecycle_count=0;
      closed_position_active_lifecycle_count=0;

      unresolved_transaction_count=0;
      persistence_integrity_failure_count=0;
      invalid_management_state_count=0;

      inventory_complete=false;
      inventory_synchronized=false;
      broker_positions_current=false;
      persistence_current=false;
      lifecycle_state_current=false;
      valid=false;

      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Lifecycle provenance snapshot is not marked valid.";

         return(false);
        }

      if(lifecycle_cycle_id==0 ||
         portfolio_cycle_id==0 ||
         recovery_cycle_id==0 ||
         snapshot_id==0 ||
         snapshot_time<=0)
        {
         validation_error=
            "Lifecycle provenance snapshot has invalid identity.";

         return(false);
        }

      if(active_position_count<0 ||
         active_lifecycle_count<0 ||
         matched_position_lifecycle_count<0 ||
         orphan_position_count<0 ||
         orphan_lifecycle_count<0 ||
         duplicate_position_ticket_count<0 ||
         duplicate_lifecycle_id_count<0 ||
         duplicate_approved_plan_id_count<0 ||
         duplicate_execution_id_count<0 ||
         duplicate_persistence_id_count<0 ||
         missing_approved_plan_count<0 ||
         missing_execution_record_count<0 ||
         missing_persistence_record_count<0 ||
         missing_position_ticket_count<0 ||
         missing_entry_deal_ticket_count<0 ||
         missing_tp_ladder_count<0 ||
         missing_position_management_owner_count<0 ||
         active_position_closed_lifecycle_count<0 ||
         closed_position_active_lifecycle_count<0 ||
         unresolved_transaction_count<0 ||
         persistence_integrity_failure_count<0 ||
         invalid_management_state_count<0)
        {
         validation_error=
            "Lifecycle provenance snapshot contains negative counters.";

         return(false);
        }

      if(matched_position_lifecycle_count>
            active_position_count ||
         matched_position_lifecycle_count>
            active_lifecycle_count)
        {
         validation_error=
            "Matched lifecycle count exceeds inventory counts.";

         return(false);
        }

      if(StringLen(message)>
            FTS_LIFECYCLE_GATE_MAX_TEXT_LENGTH ||
         StringLen(error_message)>
            FTS_LIFECYCLE_GATE_MAX_TEXT_LENGTH)
        {
         validation_error=
            "Lifecycle snapshot diagnostic text is too long.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Lifecycle Gate policy.                                           |
//+------------------------------------------------------------------+
struct SFTSLifecycleGatePolicy
  {
   int maximum_snapshot_age_seconds;

   bool require_recovery_gate;
   bool require_portfolio_gate;
   bool require_exact_recovery_cycle;
   bool require_exact_portfolio_cycle;

   bool require_complete_inventory;
   bool require_synchronized_inventory;
   bool require_current_broker_positions;
   bool require_current_persistence;
   bool require_current_lifecycle_state;

   bool require_one_to_one_position_lifecycle;
   bool reject_orphan_positions;
   bool reject_orphan_lifecycles;
   bool reject_duplicate_identities;
   bool reject_missing_provenance;
   bool reject_state_conflicts;
   bool reject_unresolved_transactions;
   bool reject_persistence_integrity_failures;
   bool reject_invalid_management_state;

   bool reject_duplicate_commit;
   bool close_downstream_on_new_cycle;
   bool close_downstream_on_invalidation;

   bool valid;

   void Reset()
     {
      maximum_snapshot_age_seconds=60;

      require_recovery_gate=true;
      require_portfolio_gate=true;
      require_exact_recovery_cycle=true;
      require_exact_portfolio_cycle=true;

      require_complete_inventory=true;
      require_synchronized_inventory=true;
      require_current_broker_positions=true;
      require_current_persistence=true;
      require_current_lifecycle_state=true;

      require_one_to_one_position_lifecycle=true;
      reject_orphan_positions=true;
      reject_orphan_lifecycles=true;
      reject_duplicate_identities=true;
      reject_missing_provenance=true;
      reject_state_conflicts=true;
      reject_unresolved_transactions=true;
      reject_persistence_integrity_failures=true;
      reject_invalid_management_state=true;

      reject_duplicate_commit=true;
      close_downstream_on_new_cycle=true;
      close_downstream_on_invalidation=true;

      valid=false;
     }

   void SetDefaults()
     {
      Reset();
      valid=true;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Lifecycle Gate policy is not marked valid.";

         return(false);
        }

      if(maximum_snapshot_age_seconds<=0 ||
         maximum_snapshot_age_seconds>3600)
        {
         validation_error=
            "Lifecycle snapshot maximum age is invalid.";

         return(false);
        }

      if(!require_recovery_gate ||
         !require_portfolio_gate ||
         !require_exact_recovery_cycle ||
         !require_exact_portfolio_cycle ||
         !require_complete_inventory ||
         !require_synchronized_inventory ||
         !require_current_broker_positions ||
         !require_current_persistence ||
         !require_current_lifecycle_state ||
         !require_one_to_one_position_lifecycle ||
         !reject_orphan_positions ||
         !reject_orphan_lifecycles ||
         !reject_duplicate_identities ||
         !reject_missing_provenance ||
         !reject_state_conflicts ||
         !reject_unresolved_transactions ||
         !reject_persistence_integrity_failures ||
         !reject_invalid_management_state ||
         !reject_duplicate_commit ||
         !close_downstream_on_new_cycle ||
         !close_downstream_on_invalidation)
        {
         validation_error=
            "Lifecycle policy weakens mandatory fail-closed controls.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Lifecycle Gate runtime snapshot.                                 |
//+------------------------------------------------------------------+
struct SFTSLifecycleGateSnapshot
  {
   ulong active_lifecycle_cycle_id;
   ulong committed_lifecycle_cycle_id;
   ulong portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong provenance_snapshot_id;

   ENUM_FTS_LIFECYCLE_GATE_STATE state;
   ENUM_FTS_LIFECYCLE_GATE_ISSUE last_issue;

   datetime cycle_start_time;
   datetime provenance_snapshot_time;
   datetime commit_time;
   datetime invalidation_time;
   datetime snapshot_time;

   bool recovery_gate_open;
   bool portfolio_gate_open;
   bool lifecycle_gate_open;
   bool health_evaluation_eligible;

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
      active_lifecycle_cycle_id=0;
      committed_lifecycle_cycle_id=0;
      portfolio_cycle_id=0;
      recovery_cycle_id=0;
      provenance_snapshot_id=0;

      state=FTS_LIFECYCLE_GATE_STATE_CREATED;
      last_issue=FTS_LIFECYCLE_GATE_ISSUE_NONE;

      cycle_start_time=0;
      provenance_snapshot_time=0;
      commit_time=0;
      invalidation_time=0;
      snapshot_time=0;

      recovery_gate_open=false;
      portfolio_gate_open=false;
      lifecycle_gate_open=false;
      health_evaluation_eligible=false;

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

   bool LifecycleGateOpen() const
     {
      return(
         valid &&
         recovery_gate_open &&
         portfolio_gate_open &&
         lifecycle_gate_open &&
         completion_committed &&
         !invalidated &&
         state==FTS_LIFECYCLE_GATE_STATE_COMMITTED);
     }

   bool HealthEvaluationEligible() const
     {
      return(
         LifecycleGateOpen() &&
         health_evaluation_eligible);
     }

   bool IsCommitted() const
     {
      return(
         LifecycleGateOpen() &&
         committed_lifecycle_cycle_id==
            active_lifecycle_cycle_id);
     }

   bool RequiresGateClosure() const
     {
      if(!valid)
         return(true);

      return(gate_closure_required);
     }

   bool DownstreamTradingAuthorityDisabled() const
     {
      return(
         !health_gate_open &&
         !trading_gate_open &&
         !entry_gate_open &&
         !risk_gate_open &&
         !execution_gate_open);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Lifecycle Gate snapshot is not marked valid.";

         return(false);
        }

      if(snapshot_time<=0)
        {
         validation_error=
            "Lifecycle Gate snapshot time is invalid.";

         return(false);
        }

      if(completion_committed)
        {
         if(state!=FTS_LIFECYCLE_GATE_STATE_COMMITTED ||
            active_lifecycle_cycle_id==0 ||
            committed_lifecycle_cycle_id!=
               active_lifecycle_cycle_id ||
            portfolio_cycle_id==0 ||
            recovery_cycle_id==0 ||
            provenance_snapshot_id==0 ||
            provenance_snapshot_time<=0 ||
            commit_time<=0 ||
            !recovery_gate_open ||
            !portfolio_gate_open ||
            !lifecycle_gate_open ||
            !health_evaluation_eligible ||
            invalidated ||
            gate_closure_required)
           {
            validation_error=
               "Committed Lifecycle Gate snapshot is inconsistent.";

            return(false);
           }
        }
      else
        {
         if(lifecycle_gate_open ||
            health_evaluation_eligible)
           {
            validation_error=
               "Uncommitted Lifecycle snapshot contains authority.";

            return(false);
           }
        }

      if(!DownstreamTradingAuthorityDisabled())
        {
         validation_error=
            "Lifecycle snapshot improperly opens downstream gates.";

         return(false);
        }

      if(invalidated &&
         state!=FTS_LIFECYCLE_GATE_STATE_INVALIDATED)
        {
         validation_error=
            "Invalidated Lifecycle snapshot has inconsistent state.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Lifecycle Gate result.                                           |
//+------------------------------------------------------------------+
struct SFTSLifecycleGateCommitResult
  {
   int schema_version;

   ulong operation_id;
   ulong lifecycle_cycle_id;
   ulong portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong provenance_snapshot_id;

   ENUM_FTS_LIFECYCLE_GATE_STATE state;
   ENUM_FTS_LIFECYCLE_GATE_ISSUE issue;

   datetime operation_time;

   bool accepted;
   bool committed;
   bool lifecycle_gate_open;
   bool health_evaluation_eligible;
   bool trading_authority_enabled;
   bool gate_closure_required;
   bool valid;

   string message;
   string error_message;

   SFTSLifecycleGateSnapshot gate_snapshot;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_LIFECYCLE_GATE_SCHEMA_VERSION;

      operation_id=0;
      lifecycle_cycle_id=0;
      portfolio_cycle_id=0;
      recovery_cycle_id=0;
      provenance_snapshot_id=0;

      state=FTS_LIFECYCLE_GATE_STATE_CREATED;
      issue=FTS_LIFECYCLE_GATE_ISSUE_NONE;

      operation_time=0;

      accepted=false;
      committed=false;
      lifecycle_gate_open=false;
      health_evaluation_eligible=false;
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
         lifecycle_gate_open &&
         health_evaluation_eligible &&
         !trading_authority_enabled &&
         !gate_closure_required &&
         state==FTS_LIFECYCLE_GATE_STATE_COMMITTED &&
         issue==FTS_LIFECYCLE_GATE_ISSUE_NONE);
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
            "Lifecycle Gate result is not marked valid.";

         return(false);
        }

      if(schema_version!=FTS_LIFECYCLE_GATE_SCHEMA_VERSION)
        {
         validation_error=
            "Lifecycle Gate result schema is unsupported.";

         return(false);
        }

      if(operation_id==0 ||
         lifecycle_cycle_id==0 ||
         portfolio_cycle_id==0 ||
         recovery_cycle_id==0 ||
         operation_time<=0)
        {
         validation_error=
            "Lifecycle Gate result has invalid identity.";

         return(false);
        }

      if(committed)
        {
         if(!accepted ||
            provenance_snapshot_id==0 ||
            state!=FTS_LIFECYCLE_GATE_STATE_COMMITTED ||
            issue!=FTS_LIFECYCLE_GATE_ISSUE_NONE ||
            !lifecycle_gate_open ||
            !health_evaluation_eligible ||
            trading_authority_enabled ||
            gate_closure_required)
           {
            validation_error=
               "Committed Lifecycle Gate result is inconsistent.";

            return(false);
           }
        }
      else
        {
         if(lifecycle_gate_open ||
            health_evaluation_eligible ||
            trading_authority_enabled)
           {
            validation_error=
               "Rejected Lifecycle result contains authority.";

            return(false);
           }
        }

      string snapshot_error="";

      if(!gate_snapshot.Validate(snapshot_error))
        {
         validation_error=
            "Lifecycle Gate snapshot is invalid: "+
            snapshot_error;

         return(false);
        }

      string operation_error="";

      if(!operation_result.Validate(operation_error))
        {
         validation_error=
            "Lifecycle Gate operation result is invalid: "+
            operation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Lifecycle Gate coordinator.                                      |
//+------------------------------------------------------------------+
class CFTSLifecycleGateCommitCoordinator
  {
private:
   SFTSLifecycleGatePolicy m_policy;
   SFTSLifecycleGateSnapshot m_snapshot;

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

   void CloseLifecycleAndDownstream()
     {
      m_snapshot.lifecycle_gate_open=false;
      m_snapshot.health_evaluation_eligible=false;

      m_snapshot.health_gate_open=false;
      m_snapshot.trading_gate_open=false;
      m_snapshot.entry_gate_open=false;
      m_snapshot.risk_gate_open=false;
      m_snapshot.execution_gate_open=false;

      m_snapshot.gate_closure_required=true;
     }

   void CopySnapshot(
      const datetime snapshot_time,
      SFTSLifecycleGateSnapshot &destination)
     {
      m_snapshot.snapshot_time=snapshot_time;
      m_snapshot.valid=true;

      destination=m_snapshot;
     }

   bool BuildOperation(
      const ulong operation_id,
      const ulong lifecycle_cycle_id,
      const datetime operation_time,
      const bool success,
      const ENUM_FTS_LIFECYCLE_GATE_ISSUE issue,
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
               lifecycle_cycle_id,
               0,
               lifecycle_cycle_id,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               FTS_OPERATION_COMPONENT_TRADE_LIFECYCLE,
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
            lifecycle_cycle_id,
            0,
            lifecycle_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_TRADE_LIFECYCLE,
            operation_time,
            0,
            (int)issue,
            "lifecycle_gate_commit",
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
      const ulong lifecycle_cycle_id,
      const ulong portfolio_cycle_id,
      const ulong recovery_cycle_id,
      const ulong provenance_snapshot_id,
      const datetime operation_time,
      const ENUM_FTS_LIFECYCLE_GATE_STATE state,
      const ENUM_FTS_LIFECYCLE_GATE_ISSUE issue,
      const bool accepted,
      const bool committed,
      const string message,
      const string detailed_error,
      SFTSLifecycleGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      result.operation_id=NextOperationId();
      result.lifecycle_cycle_id=lifecycle_cycle_id;
      result.portfolio_cycle_id=portfolio_cycle_id;
      result.recovery_cycle_id=recovery_cycle_id;
      result.provenance_snapshot_id=provenance_snapshot_id;

      result.state=state;
      result.issue=issue;
      result.operation_time=operation_time;

      result.accepted=accepted;
      result.committed=committed;

      result.lifecycle_gate_open=
         committed && m_snapshot.lifecycle_gate_open;

      result.health_evaluation_eligible=
         committed &&
         m_snapshot.health_evaluation_eligible;

      result.trading_authority_enabled=false;
      result.gate_closure_required=!committed;

      result.message=
         FTSLifecycleGateTrimText(
            message,
            FTS_LIFECYCLE_GATE_MAX_TEXT_LENGTH);

      result.error_message=
         FTSLifecycleGateTrimText(
            detailed_error,
            FTS_LIFECYCLE_GATE_MAX_TEXT_LENGTH);

      CopySnapshot(operation_time,result.gate_snapshot);

      if(!BuildOperation(
            result.operation_id,
            lifecycle_cycle_id,
            operation_time,
            committed,
            issue,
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
      const ulong lifecycle_cycle_id,
      const ulong portfolio_cycle_id,
      const ulong recovery_cycle_id,
      const datetime operation_time,
      const ENUM_FTS_LIFECYCLE_GATE_ISSUE issue,
      const string message,
      SFTSLifecycleGateCommitResult &result,
      string &error_message)
     {
      CloseLifecycleAndDownstream();

      m_snapshot.state=FTS_LIFECYCLE_GATE_STATE_REJECTED;
      m_snapshot.last_issue=issue;
      m_snapshot.completion_committed=false;
      m_snapshot.committed_lifecycle_cycle_id=0;
      m_snapshot.commit_time=0;

      m_snapshot.last_message=
         FTSLifecycleGateTrimText(
            message,
            FTS_LIFECYCLE_GATE_MAX_TEXT_LENGTH);

      m_snapshot.last_error=
         FTSLifecycleGateIssueToString(issue);

      return(
         BuildResult(
            lifecycle_cycle_id,
            portfolio_cycle_id,
            recovery_cycle_id,
            0,
            operation_time,
            FTS_LIFECYCLE_GATE_STATE_REJECTED,
            issue,
            false,
            false,
            message,
            m_snapshot.last_error,
            result,
            error_message));
     }

   bool ValidateProvenance(
      const SFTSLifecycleProvenanceSnapshot &provenance,
      const SFTSRecoveryGateSnapshot &recovery_snapshot,
      const SFTSPortfolioGateSnapshot &portfolio_snapshot,
      const datetime commit_time,
      ENUM_FTS_LIFECYCLE_GATE_ISSUE &issue,
      string &message)
     {
      issue=FTS_LIFECYCLE_GATE_ISSUE_NONE;
      message="";

      string provenance_error="";

      if(!provenance.Validate(provenance_error))
        {
         issue=FTS_LIFECYCLE_GATE_ISSUE_INVALID_SNAPSHOT;

         message=
            "Lifecycle provenance snapshot is invalid: "+
            provenance_error;

         return(false);
        }

      if(m_policy.require_recovery_gate)
        {
         if(!recovery_snapshot.IsCommitted())
           {
            issue=
               FTS_LIFECYCLE_GATE_ISSUE_RECOVERY_NOT_COMMITTED;

            message="Recovery completion is not committed.";
            return(false);
           }

         if(!recovery_snapshot.RecoveryGateOpen())
           {
            issue=
               FTS_LIFECYCLE_GATE_ISSUE_RECOVERY_GATE_CLOSED;

            message="Recovery Gate is closed.";
            return(false);
           }
        }

      if(m_policy.require_portfolio_gate)
        {
         if(!portfolio_snapshot.IsCommitted())
           {
            issue=
               FTS_LIFECYCLE_GATE_ISSUE_PORTFOLIO_NOT_COMMITTED;

            message="Portfolio completion is not committed.";
            return(false);
           }

         if(!portfolio_snapshot.PortfolioGateOpen())
           {
            issue=
               FTS_LIFECYCLE_GATE_ISSUE_PORTFOLIO_GATE_CLOSED;

            message="Portfolio Gate is closed.";
            return(false);
           }
        }

      if(m_policy.require_exact_recovery_cycle &&
         provenance.recovery_cycle_id!=
            recovery_snapshot.committed_recovery_cycle_id)
        {
         issue=
            FTS_LIFECYCLE_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH;

         message=
            "Lifecycle provenance references another Recovery cycle.";

         return(false);
        }

      if(m_policy.require_exact_portfolio_cycle &&
         provenance.portfolio_cycle_id!=
            portfolio_snapshot.committed_portfolio_cycle_id)
        {
         issue=
            FTS_LIFECYCLE_GATE_ISSUE_PORTFOLIO_CYCLE_MISMATCH;

         message=
            "Lifecycle provenance references another Portfolio cycle.";

         return(false);
        }

      if(provenance.lifecycle_cycle_id!=
         m_snapshot.active_lifecycle_cycle_id)
        {
         issue=FTS_LIFECYCLE_GATE_ISSUE_STALE_CYCLE;

         message=
            "Lifecycle snapshot does not match the active lifecycle cycle.";

         return(false);
        }

      if(commit_time<provenance.snapshot_time)
        {
         issue=FTS_LIFECYCLE_GATE_ISSUE_COMMIT_TIME_INVALID;

         message=
            "Lifecycle commit time precedes provenance snapshot.";

         return(false);
        }

      if((long)(commit_time-provenance.snapshot_time)>
         m_policy.maximum_snapshot_age_seconds)
        {
         issue=FTS_LIFECYCLE_GATE_ISSUE_STALE_SNAPSHOT;
         message="Lifecycle provenance snapshot is stale.";
         return(false);
        }

      if(m_policy.require_complete_inventory &&
         !provenance.inventory_complete)
        {
         issue=FTS_LIFECYCLE_GATE_ISSUE_INVENTORY_INCOMPLETE;
         message="Lifecycle inventory is incomplete.";
         return(false);
        }

      if(m_policy.require_synchronized_inventory &&
         !provenance.inventory_synchronized)
        {
         issue=
            FTS_LIFECYCLE_GATE_ISSUE_INVENTORY_UNSYNCHRONIZED;

         message="Lifecycle inventory is not synchronized.";
         return(false);
        }

      if(m_policy.require_current_broker_positions &&
         !provenance.broker_positions_current)
        {
         issue=
            FTS_LIFECYCLE_GATE_ISSUE_INVENTORY_UNSYNCHRONIZED;

         message="Broker-position inventory is not current.";
         return(false);
        }

      if(m_policy.require_current_persistence &&
         !provenance.persistence_current)
        {
         issue=
            FTS_LIFECYCLE_GATE_ISSUE_PERSISTENCE_INTEGRITY;

         message="Lifecycle persistence state is not current.";
         return(false);
        }

      if(m_policy.require_current_lifecycle_state &&
         !provenance.lifecycle_state_current)
        {
         issue=
            FTS_LIFECYCLE_GATE_ISSUE_INVENTORY_UNSYNCHRONIZED;

         message="Lifecycle engine state is not current.";
         return(false);
        }

      if(m_policy.require_one_to_one_position_lifecycle)
        {
         if(provenance.active_position_count!=
               provenance.active_lifecycle_count ||
            provenance.matched_position_lifecycle_count!=
               provenance.active_position_count)
           {
            issue=
               FTS_LIFECYCLE_GATE_ISSUE_POSITION_COUNT_MISMATCH;

            message=
               "Active positions and lifecycle records are not one-to-one.";

            return(false);
           }
        }

      if(m_policy.reject_orphan_positions &&
         provenance.orphan_position_count>0)
        {
         issue=FTS_LIFECYCLE_GATE_ISSUE_ORPHAN_POSITION;
         message="One or more broker positions lack lifecycle provenance.";
         return(false);
        }

      if(m_policy.reject_orphan_lifecycles &&
         provenance.orphan_lifecycle_count>0)
        {
         issue=FTS_LIFECYCLE_GATE_ISSUE_ORPHAN_LIFECYCLE;
         message="One or more lifecycle records lack broker positions.";
         return(false);
        }

      if(m_policy.reject_duplicate_identities)
        {
         if(provenance.duplicate_position_ticket_count>0)
           {
            issue=FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_POSITION;
            message="Duplicate position-ticket ownership was detected.";
            return(false);
           }

         if(provenance.duplicate_lifecycle_id_count>0)
           {
            issue=FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_LIFECYCLE;
            message="Duplicate lifecycle identity was detected.";
            return(false);
           }

         if(provenance.duplicate_approved_plan_id_count>0)
           {
            issue=
               FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_APPROVED_PLAN;

            message="Duplicate approved-plan ownership was detected.";
            return(false);
           }

         if(provenance.duplicate_execution_id_count>0)
           {
            issue=FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_EXECUTION;
            message="Duplicate execution identity was detected.";
            return(false);
           }

         if(provenance.duplicate_persistence_id_count>0)
           {
            issue=FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_PERSISTENCE;
            message="Duplicate persistence identity was detected.";
            return(false);
           }
        }

      if(m_policy.reject_missing_provenance)
        {
         if(provenance.missing_approved_plan_count>0)
           {
            issue=
               FTS_LIFECYCLE_GATE_ISSUE_MISSING_APPROVED_PLAN;

            message="Lifecycle records lack approved-plan provenance.";
            return(false);
           }

         if(provenance.missing_execution_record_count>0)
           {
            issue=FTS_LIFECYCLE_GATE_ISSUE_MISSING_EXECUTION;
            message="Lifecycle records lack execution provenance.";
            return(false);
           }

         if(provenance.missing_persistence_record_count>0)
           {
            issue=FTS_LIFECYCLE_GATE_ISSUE_MISSING_PERSISTENCE;
            message="Lifecycle records lack persistence provenance.";
            return(false);
           }

         if(provenance.missing_position_ticket_count>0)
           {
            issue=
               FTS_LIFECYCLE_GATE_ISSUE_MISSING_POSITION_TICKET;

            message="Lifecycle records lack position tickets.";
            return(false);
           }

         if(provenance.missing_entry_deal_ticket_count>0)
           {
            issue=FTS_LIFECYCLE_GATE_ISSUE_MISSING_ENTRY_DEAL;
            message="Lifecycle records lack Entry deal evidence.";
            return(false);
           }

         if(provenance.missing_tp_ladder_count>0)
           {
            issue=FTS_LIFECYCLE_GATE_ISSUE_MISSING_TP_LADDER;
            message="Lifecycle records lack TP-ladder ownership.";
            return(false);
           }

         if(provenance.
            missing_position_management_owner_count>0)
           {
            issue=
               FTS_LIFECYCLE_GATE_ISSUE_MISSING_MANAGEMENT_OWNER;

            message=
               "Lifecycle records lack Position Management ownership.";

            return(false);
           }
        }

      if(m_policy.reject_state_conflicts)
        {
         if(provenance.
            active_position_closed_lifecycle_count>0)
           {
            issue=
               FTS_LIFECYCLE_GATE_ISSUE_ACTIVE_POSITION_CLOSED_LIFECYCLE;

            message=
               "Active broker positions are attached to closed lifecycles.";

            return(false);
           }

         if(provenance.
            closed_position_active_lifecycle_count>0)
           {
            issue=
               FTS_LIFECYCLE_GATE_ISSUE_CLOSED_POSITION_ACTIVE_LIFECYCLE;

            message=
               "Closed broker positions remain attached to active lifecycles.";

            return(false);
           }
        }

      if(m_policy.reject_unresolved_transactions &&
         provenance.unresolved_transaction_count>0)
        {
         issue=
            FTS_LIFECYCLE_GATE_ISSUE_UNRESOLVED_TRANSACTION;

         message="Lifecycle inventory contains unresolved transactions.";
         return(false);
        }

      if(m_policy.reject_persistence_integrity_failures &&
         provenance.persistence_integrity_failure_count>0)
        {
         issue=
            FTS_LIFECYCLE_GATE_ISSUE_PERSISTENCE_INTEGRITY;

         message="Lifecycle persistence integrity verification failed.";
         return(false);
        }

      if(m_policy.reject_invalid_management_state &&
         provenance.invalid_management_state_count>0)
        {
         issue=
            FTS_LIFECYCLE_GATE_ISSUE_MANAGEMENT_STATE_INVALID;

         message="Position Management state is invalid.";
         return(false);
        }

      return(true);
     }

public:
   CFTSLifecycleGateCommitCoordinator()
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
      const SFTSLifecycleGatePolicy &policy,
      string &error_message)
     {
      error_message="";

      string policy_error="";

      if(!policy.Validate(policy_error))
        {
         m_snapshot.state=FTS_LIFECYCLE_GATE_STATE_FAILED;
         m_snapshot.last_issue=
            FTS_LIFECYCLE_GATE_ISSUE_INVALID_POLICY;

         m_snapshot.last_error=
            FTSLifecycleGateTrimText(
               policy_error,
               FTS_LIFECYCLE_GATE_MAX_TEXT_LENGTH);

         CloseLifecycleAndDownstream();

         error_message=policy_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;

      m_snapshot.Reset();
      m_snapshot.state=FTS_LIFECYCLE_GATE_STATE_CONFIGURED;
      m_snapshot.valid=true;

      return(true);
     }

   bool BeginLifecycleCycle(
      const ulong lifecycle_cycle_id,
      const SFTSRecoveryGateSnapshot &recovery_snapshot,
      const SFTSPortfolioGateSnapshot &portfolio_snapshot,
      const datetime cycle_start_time,
      SFTSLifecycleGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_lifecycle_cycle=
         lifecycle_cycle_id==0 ? 1 : lifecycle_cycle_id;

      const ulong safe_portfolio_cycle=
         portfolio_snapshot.active_portfolio_cycle_id==0 ?
         1 : portfolio_snapshot.active_portfolio_cycle_id;

      const ulong safe_recovery_cycle=
         recovery_snapshot.active_recovery_cycle_id==0 ?
         1 : recovery_snapshot.active_recovery_cycle_id;

      const datetime safe_time=
         cycle_start_time<=0 ? TimeLocal() : cycle_start_time;

      if(!m_configured)
        {
         return(
            Reject(
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_LIFECYCLE_GATE_ISSUE_NOT_CONFIGURED,
               "Lifecycle Gate coordinator is not configured.",
               result,
               error_message));
        }

      if(lifecycle_cycle_id==0 || cycle_start_time<=0)
        {
         return(
            Reject(
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_LIFECYCLE_GATE_ISSUE_INVALID_CYCLE,
               "Lifecycle cycle identity is invalid.",
               result,
               error_message));
        }

      if(!recovery_snapshot.IsCommitted() ||
         !recovery_snapshot.RecoveryGateOpen())
        {
         return(
            Reject(
               lifecycle_cycle_id,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               cycle_start_time,
               FTS_LIFECYCLE_GATE_ISSUE_RECOVERY_NOT_COMMITTED,
               "Lifecycle cycle cannot begin before Recovery commit.",
               result,
               error_message));
        }

      if(!portfolio_snapshot.IsCommitted() ||
         !portfolio_snapshot.PortfolioGateOpen())
        {
         return(
            Reject(
               lifecycle_cycle_id,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               cycle_start_time,
               FTS_LIFECYCLE_GATE_ISSUE_PORTFOLIO_NOT_COMMITTED,
               "Lifecycle cycle cannot begin before Portfolio commit.",
               result,
               error_message));
        }

      if(portfolio_snapshot.recovery_cycle_id!=
         recovery_snapshot.committed_recovery_cycle_id)
        {
         return(
            Reject(
               lifecycle_cycle_id,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               cycle_start_time,
               FTS_LIFECYCLE_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH,
               "Portfolio and Recovery snapshots do not share one Recovery cycle.",
               result,
               error_message));
        }

      if(m_policy.close_downstream_on_new_cycle)
         CloseLifecycleAndDownstream();

      m_snapshot.active_lifecycle_cycle_id=
         lifecycle_cycle_id;

      m_snapshot.committed_lifecycle_cycle_id=0;

      m_snapshot.portfolio_cycle_id=
         portfolio_snapshot.committed_portfolio_cycle_id;

      m_snapshot.recovery_cycle_id=
         recovery_snapshot.committed_recovery_cycle_id;

      m_snapshot.provenance_snapshot_id=0;

      m_snapshot.state=
         FTS_LIFECYCLE_GATE_STATE_CYCLE_ACTIVE;

      m_snapshot.last_issue=
         FTS_LIFECYCLE_GATE_ISSUE_NONE;

      m_snapshot.cycle_start_time=cycle_start_time;
      m_snapshot.provenance_snapshot_time=0;
      m_snapshot.commit_time=0;
      m_snapshot.invalidation_time=0;

      m_snapshot.recovery_gate_open=true;
      m_snapshot.portfolio_gate_open=true;

      m_snapshot.cycle_active=true;
      m_snapshot.completion_committed=false;
      m_snapshot.invalidated=false;
      m_snapshot.gate_closure_required=true;

      m_snapshot.last_message=
         "Lifecycle cycle started; Lifecycle and downstream gates are closed.";

      m_snapshot.last_error="";
      m_snapshot.valid=true;

      return(
         BuildResult(
            lifecycle_cycle_id,
            m_snapshot.portfolio_cycle_id,
            m_snapshot.recovery_cycle_id,
            0,
            cycle_start_time,
            FTS_LIFECYCLE_GATE_STATE_CYCLE_ACTIVE,
            FTS_LIFECYCLE_GATE_ISSUE_NONE,
            true,
            false,
            m_snapshot.last_message,
            "",
            result,
            error_message));
     }

   bool CommitLifecycleProvenance(
      const SFTSLifecycleProvenanceSnapshot &provenance,
      const SFTSRecoveryGateSnapshot &recovery_snapshot,
      const SFTSPortfolioGateSnapshot &portfolio_snapshot,
      const datetime commit_time,
      SFTSLifecycleGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_lifecycle_cycle=
         provenance.lifecycle_cycle_id==0 ?
         (m_snapshot.active_lifecycle_cycle_id==0 ?
          1 : m_snapshot.active_lifecycle_cycle_id) :
         provenance.lifecycle_cycle_id;

      const ulong safe_portfolio_cycle=
         provenance.portfolio_cycle_id==0 ?
         (m_snapshot.portfolio_cycle_id==0 ?
          1 : m_snapshot.portfolio_cycle_id) :
         provenance.portfolio_cycle_id;

      const ulong safe_recovery_cycle=
         provenance.recovery_cycle_id==0 ?
         (m_snapshot.recovery_cycle_id==0 ?
          1 : m_snapshot.recovery_cycle_id) :
         provenance.recovery_cycle_id;

      const datetime safe_time=
         commit_time<=0 ? TimeLocal() : commit_time;

      if(!m_configured)
        {
         return(
            Reject(
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_LIFECYCLE_GATE_ISSUE_NOT_CONFIGURED,
               "Lifecycle Gate coordinator is not configured.",
               result,
               error_message));
        }

      if(!m_snapshot.cycle_active ||
         m_snapshot.active_lifecycle_cycle_id==0)
        {
         return(
            Reject(
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_LIFECYCLE_GATE_ISSUE_INVALID_STATE,
               "No active Lifecycle cycle is available.",
               result,
               error_message));
        }

      if(m_snapshot.invalidated)
        {
         return(
            Reject(
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_LIFECYCLE_GATE_ISSUE_CYCLE_INVALIDATED,
               "The active Lifecycle cycle was invalidated.",
               result,
               error_message));
        }

      if(m_policy.reject_duplicate_commit &&
         m_snapshot.completion_committed)
        {
         return(
            Reject(
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_LIFECYCLE_GATE_ISSUE_DUPLICATE_COMMIT,
               "Lifecycle provenance was already committed.",
               result,
               error_message));
        }

      if(commit_time<=0)
        {
         return(
            Reject(
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_LIFECYCLE_GATE_ISSUE_COMMIT_TIME_INVALID,
               "Lifecycle commit time is invalid.",
               result,
               error_message));
        }

      ENUM_FTS_LIFECYCLE_GATE_ISSUE validation_issue=
         FTS_LIFECYCLE_GATE_ISSUE_NONE;

      string validation_message="";

      if(!ValidateProvenance(
            provenance,
            recovery_snapshot,
            portfolio_snapshot,
            commit_time,
            validation_issue,
            validation_message))
        {
         return(
            Reject(
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               commit_time,
               validation_issue,
               validation_message,
               result,
               error_message));
        }

      CloseLifecycleAndDownstream();

      m_snapshot.recovery_gate_open=true;
      m_snapshot.portfolio_gate_open=true;
      m_snapshot.lifecycle_gate_open=true;
      m_snapshot.health_evaluation_eligible=true;

      m_snapshot.committed_lifecycle_cycle_id=
         provenance.lifecycle_cycle_id;

      m_snapshot.portfolio_cycle_id=
         provenance.portfolio_cycle_id;

      m_snapshot.recovery_cycle_id=
         provenance.recovery_cycle_id;

      m_snapshot.provenance_snapshot_id=
         provenance.snapshot_id;

      m_snapshot.state=
         FTS_LIFECYCLE_GATE_STATE_COMMITTED;

      m_snapshot.last_issue=
         FTS_LIFECYCLE_GATE_ISSUE_NONE;

      m_snapshot.provenance_snapshot_time=
         provenance.snapshot_time;

      m_snapshot.commit_time=commit_time;
      m_snapshot.invalidation_time=0;

      m_snapshot.cycle_active=true;
      m_snapshot.completion_committed=true;
      m_snapshot.invalidated=false;
      m_snapshot.gate_closure_required=false;

      m_snapshot.last_message=
         "Lifecycle provenance reconciled and Lifecycle Gate committed.";

      m_snapshot.last_error="";
      m_snapshot.valid=true;

      return(
         BuildResult(
            provenance.lifecycle_cycle_id,
            provenance.portfolio_cycle_id,
            provenance.recovery_cycle_id,
            provenance.snapshot_id,
            commit_time,
            FTS_LIFECYCLE_GATE_STATE_COMMITTED,
            FTS_LIFECYCLE_GATE_ISSUE_NONE,
            true,
            true,
            m_snapshot.last_message,
            "",
            result,
            error_message));
     }

   bool InvalidateLifecycleCommit(
      const ulong lifecycle_cycle_id,
      const datetime invalidation_time,
      const string reason,
      SFTSLifecycleGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_portfolio_cycle=
         m_snapshot.portfolio_cycle_id==0 ?
         1 : m_snapshot.portfolio_cycle_id;

      const ulong safe_recovery_cycle=
         m_snapshot.recovery_cycle_id==0 ?
         1 : m_snapshot.recovery_cycle_id;

      if(!m_configured)
        {
         return(
            Reject(
               lifecycle_cycle_id==0 ? 1 : lifecycle_cycle_id,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               invalidation_time<=0 ?
                  TimeLocal() : invalidation_time,
               FTS_LIFECYCLE_GATE_ISSUE_NOT_CONFIGURED,
               "Lifecycle Gate coordinator is not configured.",
               result,
               error_message));
        }

      if(lifecycle_cycle_id==0 ||
         lifecycle_cycle_id!=
            m_snapshot.active_lifecycle_cycle_id)
        {
         return(
            Reject(
               lifecycle_cycle_id==0 ? 1 : lifecycle_cycle_id,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               invalidation_time<=0 ?
                  TimeLocal() : invalidation_time,
               FTS_LIFECYCLE_GATE_ISSUE_STALE_CYCLE,
               "Lifecycle invalidation references a non-active cycle.",
               result,
               error_message));
        }

      if(invalidation_time<=0)
        {
         return(
            Reject(
               lifecycle_cycle_id,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               TimeLocal(),
               FTS_LIFECYCLE_GATE_ISSUE_COMMIT_TIME_INVALID,
               "Lifecycle invalidation time is invalid.",
               result,
               error_message));
        }

      if(m_policy.close_downstream_on_invalidation)
         CloseLifecycleAndDownstream();

      m_snapshot.state=
         FTS_LIFECYCLE_GATE_STATE_INVALIDATED;

      m_snapshot.last_issue=
         FTS_LIFECYCLE_GATE_ISSUE_EXPLICIT_INVALIDATION;

      m_snapshot.committed_lifecycle_cycle_id=0;
      m_snapshot.provenance_snapshot_id=0;
      m_snapshot.commit_time=0;
      m_snapshot.invalidation_time=invalidation_time;

      m_snapshot.cycle_active=false;
      m_snapshot.completion_committed=false;
      m_snapshot.invalidated=true;
      m_snapshot.gate_closure_required=true;

      m_snapshot.last_message=
         FTSLifecycleGateTrimText(
            reason,
            FTS_LIFECYCLE_GATE_MAX_TEXT_LENGTH);

      if(StringLen(m_snapshot.last_message)==0)
         m_snapshot.last_message=
            "Lifecycle authority was explicitly invalidated.";

      m_snapshot.last_error="EXPLICIT_INVALIDATION";
      m_snapshot.valid=true;

      return(
         BuildResult(
            lifecycle_cycle_id,
            safe_portfolio_cycle,
            safe_recovery_cycle,
            0,
            invalidation_time,
            FTS_LIFECYCLE_GATE_STATE_INVALIDATED,
            FTS_LIFECYCLE_GATE_ISSUE_EXPLICIT_INVALIDATION,
            true,
            false,
            m_snapshot.last_message,
            m_snapshot.last_error,
            result,
            error_message));
     }

   bool Snapshot(
      const datetime snapshot_time,
      SFTSLifecycleGateSnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();
      error_message="";

      if(!m_configured)
        {
         error_message=
            "Lifecycle Gate coordinator is not configured.";

         return(false);
        }

      if(snapshot_time<=0)
        {
         error_message=
            "Lifecycle Gate snapshot time is invalid.";

         return(false);
        }

      CopySnapshot(snapshot_time,snapshot);

      return(snapshot.Validate(error_message));
     }

   bool LifecycleGateOpen() const
     {
      return(m_snapshot.LifecycleGateOpen());
     }

   bool HealthEvaluationEligible() const
     {
      return(m_snapshot.HealthEvaluationEligible());
     }

   bool IsCommitted() const
     {
      return(m_snapshot.IsCommitted());
     }

   bool RequiresGateClosure() const
     {
      return(m_snapshot.RequiresGateClosure());
     }

   ulong ActiveLifecycleCycleId() const
     {
      return(m_snapshot.active_lifecycle_cycle_id);
     }

   ulong CommittedLifecycleCycleId() const
     {
      return(m_snapshot.committed_lifecycle_cycle_id);
     }

   ENUM_FTS_LIFECYCLE_GATE_STATE State() const
     {
      return(m_snapshot.state);
     }
  };

#endif // FTS_LIFECYCLE_GATE_COMMIT_COORDINATOR_MQH