//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_RecoveryReconciliationCoordinator.mqh               |
//| Purpose: Match, reconcile and commit complete Recovery inventory.|
//+------------------------------------------------------------------+
#ifndef FTS_RECOVERY_RECONCILIATION_COORDINATOR_MQH
#define FTS_RECOVERY_RECONCILIATION_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_TradePlanPersistence.mqh>
#include <Failure_To_Success/Core/FTS_RestartRecoveryReconciliation.mqh>

//+------------------------------------------------------------------+
//| Version and limits.                                              |
//+------------------------------------------------------------------+
#define FTS_RECOVERY_COORDINATOR_VERSION_MAJOR                 1
#define FTS_RECOVERY_COORDINATOR_VERSION_MINOR                 0
#define FTS_RECOVERY_COORDINATOR_VERSION_PATCH                 1

#define FTS_RECOVERY_COORDINATOR_SCHEMA_VERSION            26035
#define FTS_RECOVERY_COORDINATOR_DEFAULT_MAX_RECORDS          128
#define FTS_RECOVERY_COORDINATOR_HARD_MAX_RECORDS            2048
#define FTS_RECOVERY_COORDINATOR_MAX_TEXT_LENGTH              256

//+------------------------------------------------------------------+
//| Coordinator lifecycle state.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_COORDINATOR_STATE
  {
   FTS_RECOVERY_COORDINATOR_STATE_CREATED = 0,
   FTS_RECOVERY_COORDINATOR_STATE_CONFIGURED,
   FTS_RECOVERY_COORDINATOR_STATE_COLLECTING,
   FTS_RECOVERY_COORDINATOR_STATE_MATCHED,
   FTS_RECOVERY_COORDINATOR_STATE_RECONCILED,
   FTS_RECOVERY_COORDINATOR_STATE_WAITING_FOR_SAVES,
   FTS_RECOVERY_COORDINATOR_STATE_COMPLETED,
   FTS_RECOVERY_COORDINATOR_STATE_FAILED
  };

//+------------------------------------------------------------------+
//| Match state for one inventory item.                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_MATCH_STATE
  {
   FTS_RECOVERY_MATCH_STATE_NONE = 0,
   FTS_RECOVERY_MATCH_STATE_MATCHED_BY_POSITION_TICKET,
   FTS_RECOVERY_MATCH_STATE_MATCHED_BY_OPENING_DEAL,
   FTS_RECOVERY_MATCH_STATE_MATCHED_BY_OPENING_ORDER,
   FTS_RECOVERY_MATCH_STATE_PERSISTED_WITHOUT_POSITION,
   FTS_RECOVERY_MATCH_STATE_BROKER_WITHOUT_PERSISTENCE,
   FTS_RECOVERY_MATCH_STATE_CLOSED_RECORD,
   FTS_RECOVERY_MATCH_STATE_DUPLICATE,
   FTS_RECOVERY_MATCH_STATE_INVALID
  };

//+------------------------------------------------------------------+
//| Final Recovery Gate decision.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_GATE_DECISION
  {
   FTS_RECOVERY_GATE_DECISION_UNDECIDED = 0,
   FTS_RECOVERY_GATE_DECISION_KEEP_CLOSED,
   FTS_RECOVERY_GATE_DECISION_ELIGIBLE_TO_OPEN
  };

//+------------------------------------------------------------------+
//| Repository-wide issue classification.                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_COORDINATOR_ISSUE
  {
   FTS_RECOVERY_COORDINATOR_ISSUE_NONE = 0,
   FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_POLICY,
   FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_STATE,
   FTS_RECOVERY_COORDINATOR_ISSUE_CAPACITY_EXCEEDED,
   FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_PERSISTED_RECORD,
   FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_BROKER_POSITION,
   FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_PERSISTENCE_ID,
   FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_APPROVED_PLAN_ID,
   FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_POSITION_TICKET,
   FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_BROKER_POSITION,
   FTS_RECOVERY_COORDINATOR_ISSUE_UNMATCHED_PERSISTED_RECORD,
   FTS_RECOVERY_COORDINATOR_ISSUE_UNMATCHED_BROKER_POSITION,
   FTS_RECOVERY_COORDINATOR_ISSUE_RECONCILIATION_FAILED,
   FTS_RECOVERY_COORDINATOR_ISSUE_MANUAL_REVIEW_REQUIRED,
   FTS_RECOVERY_COORDINATOR_ISSUE_PERSISTENCE_SAVE_PENDING,
   FTS_RECOVERY_COORDINATOR_ISSUE_PERSISTENCE_SAVE_FAILED,
   FTS_RECOVERY_COORDINATOR_ISSUE_INCOMPLETE_OUTCOME
  };

//+------------------------------------------------------------------+
//| Enum text helpers.                                               |
//+------------------------------------------------------------------+
string FTSRecoveryCoordinatorStateToString(
   const ENUM_FTS_RECOVERY_COORDINATOR_STATE state)
  {
   switch(state)
     {
      case FTS_RECOVERY_COORDINATOR_STATE_CREATED:
         return("CREATED");

      case FTS_RECOVERY_COORDINATOR_STATE_CONFIGURED:
         return("CONFIGURED");

      case FTS_RECOVERY_COORDINATOR_STATE_COLLECTING:
         return("COLLECTING");

      case FTS_RECOVERY_COORDINATOR_STATE_MATCHED:
         return("MATCHED");

      case FTS_RECOVERY_COORDINATOR_STATE_RECONCILED:
         return("RECONCILED");

      case FTS_RECOVERY_COORDINATOR_STATE_WAITING_FOR_SAVES:
         return("WAITING_FOR_SAVES");

      case FTS_RECOVERY_COORDINATOR_STATE_COMPLETED:
         return("COMPLETED");

      case FTS_RECOVERY_COORDINATOR_STATE_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
string FTSRecoveryMatchStateToString(
   const ENUM_FTS_RECOVERY_MATCH_STATE state)
  {
   switch(state)
     {
      case FTS_RECOVERY_MATCH_STATE_NONE:
         return("NONE");

      case FTS_RECOVERY_MATCH_STATE_MATCHED_BY_POSITION_TICKET:
         return("MATCHED_BY_POSITION_TICKET");

      case FTS_RECOVERY_MATCH_STATE_MATCHED_BY_OPENING_DEAL:
         return("MATCHED_BY_OPENING_DEAL");

      case FTS_RECOVERY_MATCH_STATE_MATCHED_BY_OPENING_ORDER:
         return("MATCHED_BY_OPENING_ORDER");

      case FTS_RECOVERY_MATCH_STATE_PERSISTED_WITHOUT_POSITION:
         return("PERSISTED_WITHOUT_POSITION");

      case FTS_RECOVERY_MATCH_STATE_BROKER_WITHOUT_PERSISTENCE:
         return("BROKER_WITHOUT_PERSISTENCE");

      case FTS_RECOVERY_MATCH_STATE_CLOSED_RECORD:
         return("CLOSED_RECORD");

      case FTS_RECOVERY_MATCH_STATE_DUPLICATE:
         return("DUPLICATE");

      case FTS_RECOVERY_MATCH_STATE_INVALID:
         return("INVALID");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
string FTSRecoveryGateDecisionToString(
   const ENUM_FTS_RECOVERY_GATE_DECISION decision)
  {
   switch(decision)
     {
      case FTS_RECOVERY_GATE_DECISION_UNDECIDED:
         return("UNDECIDED");

      case FTS_RECOVERY_GATE_DECISION_KEEP_CLOSED:
         return("KEEP_CLOSED");

      case FTS_RECOVERY_GATE_DECISION_ELIGIBLE_TO_OPEN:
         return("ELIGIBLE_TO_OPEN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
string FTSRecoveryCoordinatorIssueToString(
   const ENUM_FTS_RECOVERY_COORDINATOR_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_RECOVERY_COORDINATOR_ISSUE_NONE:
         return("NONE");

      case FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_POLICY:
         return("INVALID_POLICY");

      case FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_STATE:
         return("INVALID_STATE");

      case FTS_RECOVERY_COORDINATOR_ISSUE_CAPACITY_EXCEEDED:
         return("CAPACITY_EXCEEDED");

      case FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_PERSISTED_RECORD:
         return("INVALID_PERSISTED_RECORD");

      case FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_BROKER_POSITION:
         return("INVALID_BROKER_POSITION");

      case FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_PERSISTENCE_ID:
         return("DUPLICATE_PERSISTENCE_ID");

      case FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_APPROVED_PLAN_ID:
         return("DUPLICATE_APPROVED_PLAN_ID");

      case FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_POSITION_TICKET:
         return("DUPLICATE_POSITION_TICKET");

      case FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_BROKER_POSITION:
         return("DUPLICATE_BROKER_POSITION");

      case FTS_RECOVERY_COORDINATOR_ISSUE_UNMATCHED_PERSISTED_RECORD:
         return("UNMATCHED_PERSISTED_RECORD");

      case FTS_RECOVERY_COORDINATOR_ISSUE_UNMATCHED_BROKER_POSITION:
         return("UNMATCHED_BROKER_POSITION");

      case FTS_RECOVERY_COORDINATOR_ISSUE_RECONCILIATION_FAILED:
         return("RECONCILIATION_FAILED");

      case FTS_RECOVERY_COORDINATOR_ISSUE_MANUAL_REVIEW_REQUIRED:
         return("MANUAL_REVIEW_REQUIRED");

      case FTS_RECOVERY_COORDINATOR_ISSUE_PERSISTENCE_SAVE_PENDING:
         return("PERSISTENCE_SAVE_PENDING");

      case FTS_RECOVERY_COORDINATOR_ISSUE_PERSISTENCE_SAVE_FAILED:
         return("PERSISTENCE_SAVE_FAILED");

      case FTS_RECOVERY_COORDINATOR_ISSUE_INCOMPLETE_OUTCOME:
         return("INCOMPLETE_OUTCOME");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Bounded diagnostic text.                                         |
//+------------------------------------------------------------------+
string FTSRecoveryCoordinatorTrim(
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
//| Coordinator policy.                                              |
//+------------------------------------------------------------------+
struct SFTSRecoveryCoordinatorPolicy
  {
   int maximum_persisted_records;
   int maximum_broker_positions;

   bool match_by_position_ticket;
   bool allow_opening_deal_fallback;
   bool allow_opening_order_fallback;

   bool reject_duplicate_persistence_ids;
   bool reject_duplicate_approved_plan_ids;
   bool reject_duplicate_position_tickets;
   bool reject_unmatched_broker_positions;
   bool reconcile_active_record_without_position;
   bool ignore_closed_records;

   bool require_all_changed_records_saved;
   bool require_terminal_outcome_for_every_item;

   SFTSRestartReconciliationPolicy item_reconciliation_policy;

   bool valid;

   void Reset()
     {
      maximum_persisted_records=
         FTS_RECOVERY_COORDINATOR_DEFAULT_MAX_RECORDS;

      maximum_broker_positions=
         FTS_RECOVERY_COORDINATOR_DEFAULT_MAX_RECORDS;

      match_by_position_ticket=true;
      allow_opening_deal_fallback=true;
      allow_opening_order_fallback=true;

      reject_duplicate_persistence_ids=true;
      reject_duplicate_approved_plan_ids=true;
      reject_duplicate_position_tickets=true;
      reject_unmatched_broker_positions=true;
      reconcile_active_record_without_position=true;
      ignore_closed_records=true;

      require_all_changed_records_saved=true;
      require_terminal_outcome_for_every_item=true;

      item_reconciliation_policy.Reset();

      valid=false;
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid)
        {
         error_message=
            "Recovery coordinator policy is not marked valid.";

         return(false);
        }

      if(maximum_persisted_records<=0 ||
         maximum_persisted_records>
            FTS_RECOVERY_COORDINATOR_HARD_MAX_RECORDS)
        {
         error_message=
            "Maximum persisted-record capacity is invalid.";

         return(false);
        }

      if(maximum_broker_positions<=0 ||
         maximum_broker_positions>
            FTS_RECOVERY_COORDINATOR_HARD_MAX_RECORDS)
        {
         error_message=
            "Maximum broker-position capacity is invalid.";

         return(false);
        }

      if(!match_by_position_ticket &&
         !allow_opening_deal_fallback &&
         !allow_opening_order_fallback)
        {
         error_message=
            "Recovery coordinator has no enabled matching method.";

         return(false);
        }

      string item_policy_error="";

      if(!item_reconciliation_policy.Validate(item_policy_error))
        {
         error_message=
            "Item reconciliation policy is invalid: "+
            item_policy_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Outcome for one persisted record.                                |
//+------------------------------------------------------------------+
struct SFTSRecoveryRecordOutcome
  {
   int record_index;
   int broker_index;

   ulong persistence_record_id;
   ulong approved_plan_id;
   ulong position_ticket;

   ENUM_FTS_RECOVERY_MATCH_STATE match_state;

   SFTSRestartReconciliationResult reconciliation_result;

   bool active_record;
   bool matched;
   bool reconciled;
   bool terminal;
   bool persistence_changed;
   bool save_required;
   bool save_confirmed;
   bool save_succeeded;
   bool manual_review_required;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      record_index=-1;
      broker_index=-1;

      persistence_record_id=0;
      approved_plan_id=0;
      position_ticket=0;

      match_state=FTS_RECOVERY_MATCH_STATE_NONE;

      reconciliation_result.Reset();

      active_record=false;
      matched=false;
      reconciled=false;
      terminal=false;
      persistence_changed=false;
      save_required=false;
      save_confirmed=false;
      save_succeeded=false;
      manual_review_required=false;
      valid=false;

      message="";
      error_message="";
     }

   bool IsResolved() const
     {
      if(!valid ||
         !terminal ||
         manual_review_required ||
         !reconciled)
         return(false);

      if(save_required &&
         (!save_confirmed || !save_succeeded))
         return(false);

      return(true);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Recovery record outcome is not marked valid.";

         return(false);
        }

      if(record_index<0 ||
         persistence_record_id==0 ||
         approved_plan_id==0)
        {
         validation_error=
            "Recovery record outcome has invalid identity.";

         return(false);
        }

      if(match_state==FTS_RECOVERY_MATCH_STATE_NONE)
        {
         validation_error=
            "Recovery record outcome has no match state.";

         return(false);
        }

      if(matched && broker_index<0)
        {
         validation_error=
            "Matched recovery record has no broker index.";

         return(false);
        }

      if(save_confirmed && !save_required)
        {
         validation_error=
            "Save confirmation exists for a record not requiring save.";

         return(false);
        }

      if(save_succeeded && !save_confirmed)
        {
         validation_error=
            "Successful persistence save was not confirmed.";

         return(false);
        }

      if(reconciled)
        {
         string reconciliation_error="";

         if(!reconciliation_result.Validate(
               reconciliation_error))
           {
            validation_error=
               "Record reconciliation result is invalid: "+
               reconciliation_error;

            return(false);
           }
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Outcome for one broker position.                                 |
//+------------------------------------------------------------------+
struct SFTSRecoveryBrokerOutcome
  {
   int broker_index;
   int record_index;

   ulong position_ticket;

   ENUM_FTS_RECOVERY_MATCH_STATE match_state;

   bool matched;
   bool terminal;
   bool manual_review_required;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      broker_index=-1;
      record_index=-1;

      position_ticket=0;

      match_state=FTS_RECOVERY_MATCH_STATE_NONE;

      matched=false;
      terminal=false;
      manual_review_required=false;
      valid=false;

      message="";
      error_message="";
     }

   bool IsResolved() const
     {
      return(
         valid &&
         terminal &&
         matched &&
         !manual_review_required);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Recovery broker outcome is not marked valid.";

         return(false);
        }

      if(broker_index<0 || position_ticket==0)
        {
         validation_error=
            "Recovery broker outcome has invalid identity.";

         return(false);
        }

      if(match_state==FTS_RECOVERY_MATCH_STATE_NONE)
        {
         validation_error=
            "Recovery broker outcome has no match state.";

         return(false);
        }

      if(matched && record_index<0)
        {
         validation_error=
            "Matched broker outcome has no record index.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Repository-wide result.                                         |
//+------------------------------------------------------------------+
struct SFTSRecoveryCoordinatorResult
  {
   int schema_version;

   ulong cycle_id;

   ENUM_FTS_RECOVERY_COORDINATOR_STATE state;
   ENUM_FTS_RECOVERY_GATE_DECISION gate_decision;
   ENUM_FTS_RECOVERY_COORDINATOR_ISSUE primary_issue;

   datetime cycle_start_time;
   datetime cycle_end_time;

   int persisted_record_count;
   int active_record_count;
   int closed_record_count;
   int broker_position_count;

   int matched_pair_count;
   int reconciled_count;
   int updated_count;
   int closed_count;

   int pending_save_count;
   int successful_save_count;
   int failed_save_count;

   int unmatched_record_count;
   int unmatched_broker_count;
   int duplicate_count;
   int manual_review_count;
   int invalid_count;

   bool inventory_complete;
   bool matching_complete;
   bool reconciliation_complete;
   bool persistence_commit_complete;
   bool recovery_gate_may_open;
   bool valid;

   string message;
   string error_message;

   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=
         FTS_RECOVERY_COORDINATOR_SCHEMA_VERSION;

      cycle_id=0;

      state=FTS_RECOVERY_COORDINATOR_STATE_CREATED;
      gate_decision=FTS_RECOVERY_GATE_DECISION_UNDECIDED;
      primary_issue=FTS_RECOVERY_COORDINATOR_ISSUE_NONE;

      cycle_start_time=0;
      cycle_end_time=0;

      persisted_record_count=0;
      active_record_count=0;
      closed_record_count=0;
      broker_position_count=0;

      matched_pair_count=0;
      reconciled_count=0;
      updated_count=0;
      closed_count=0;

      pending_save_count=0;
      successful_save_count=0;
      failed_save_count=0;

      unmatched_record_count=0;
      unmatched_broker_count=0;
      duplicate_count=0;
      manual_review_count=0;
      invalid_count=0;

      inventory_complete=false;
      matching_complete=false;
      reconciliation_complete=false;
      persistence_commit_complete=false;
      recovery_gate_may_open=false;
      valid=false;

      message="";
      error_message="";

      operation_result.Reset();
     }

   bool CanOpenRecoveryGate() const
     {
      return(
         valid &&
         state==FTS_RECOVERY_COORDINATOR_STATE_COMPLETED &&
         gate_decision==
            FTS_RECOVERY_GATE_DECISION_ELIGIBLE_TO_OPEN &&
         inventory_complete &&
         matching_complete &&
         reconciliation_complete &&
         persistence_commit_complete &&
         recovery_gate_may_open &&
         duplicate_count==0 &&
         manual_review_count==0 &&
         invalid_count==0 &&
         unmatched_broker_count==0 &&
         unmatched_record_count==0 &&
         pending_save_count==0 &&
         failed_save_count==0);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Recovery coordinator result is not marked valid.";

         return(false);
        }

      if(schema_version!=
         FTS_RECOVERY_COORDINATOR_SCHEMA_VERSION)
        {
         validation_error=
            "Recovery coordinator result schema is unsupported.";

         return(false);
        }

      if(cycle_id==0 || cycle_start_time<=0)
        {
         validation_error=
            "Recovery coordinator result has invalid cycle identity.";

         return(false);
        }

      if(persisted_record_count<0 ||
         active_record_count<0 ||
         closed_record_count<0 ||
         broker_position_count<0 ||
         matched_pair_count<0 ||
         reconciled_count<0 ||
         updated_count<0 ||
         closed_count<0 ||
         pending_save_count<0 ||
         successful_save_count<0 ||
         failed_save_count<0 ||
         unmatched_record_count<0 ||
         unmatched_broker_count<0 ||
         duplicate_count<0 ||
         manual_review_count<0 ||
         invalid_count<0)
        {
         validation_error=
            "Recovery coordinator result contains negative counters.";

         return(false);
        }

      if(recovery_gate_may_open &&
         gate_decision!=
            FTS_RECOVERY_GATE_DECISION_ELIGIBLE_TO_OPEN)
        {
         validation_error=
            "Recovery Gate permission conflicts with gate decision.";

         return(false);
        }

      if(state==FTS_RECOVERY_COORDINATOR_STATE_WAITING_FOR_SAVES)
        {
         if(pending_save_count<=0 ||
            gate_decision!=
               FTS_RECOVERY_GATE_DECISION_KEEP_CLOSED ||
            recovery_gate_may_open)
           {
            validation_error=
               "Waiting-for-saves result is inconsistent.";

            return(false);
           }
        }

      if(state==FTS_RECOVERY_COORDINATOR_STATE_COMPLETED &&
         cycle_end_time<=0)
        {
         validation_error=
            "Completed Recovery result has no completion time.";

         return(false);
        }

      string operation_error="";

      if(!operation_result.Validate(operation_error))
        {
         validation_error=
            "Recovery coordinator operation result is invalid: "+
            operation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Repository-wide Recovery reconciliation coordinator.            |
//+------------------------------------------------------------------+
class CFTSRecoveryReconciliationCoordinator
  {
private:
   SFTSRecoveryCoordinatorPolicy m_policy;

   SFTSPersistedTradePlanRecord m_records[];
   SFTSRestartBrokerPositionSnapshot m_brokers[];

   SFTSRecoveryRecordOutcome m_record_outcomes[];
   SFTSRecoveryBrokerOutcome m_broker_outcomes[];

   CFTSRestartRecoveryReconciler m_item_reconciler;

   ENUM_FTS_RECOVERY_COORDINATOR_STATE m_state;

   ulong m_cycle_id;
   ulong m_next_operation_id;

   datetime m_cycle_start_time;
   datetime m_cycle_end_time;

   bool m_configured;
   bool m_inventory_complete;
   bool m_matching_complete;
   bool m_reconciliation_complete;

   ENUM_FTS_RECOVERY_COORDINATOR_ISSUE m_primary_issue;
   string m_last_error;

   datetime SafeTime()
     {
      datetime current_time=TimeCurrent();

      if(current_time<=0)
         current_time=TimeTradeServer();

      if(current_time<=0)
         current_time=TimeLocal();

      return(current_time);
     }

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

   bool IsClosedRecord(
      const SFTSPersistedTradePlanRecord &record)
     {
      return(
         record.fully_closed ||
         record.state==FTS_PERSISTED_PLAN_STATE_CLOSED ||
         record.state==FTS_PERSISTED_PLAN_STATE_CANCELLED);
     }

   void SetFailure(
      const ENUM_FTS_RECOVERY_COORDINATOR_ISSUE issue,
      const string message)
     {
      if(m_primary_issue==FTS_RECOVERY_COORDINATOR_ISSUE_NONE)
         m_primary_issue=issue;

      m_last_error=
         FTSRecoveryCoordinatorTrim(
            message,
            FTS_RECOVERY_COORDINATOR_MAX_TEXT_LENGTH);

      m_state=FTS_RECOVERY_COORDINATOR_STATE_FAILED;
     }

   bool BrokerMatchesRecord(
      const SFTSPersistedTradePlanRecord &record,
      const SFTSRestartBrokerPositionSnapshot   &broker,
      ENUM_FTS_RECOVERY_MATCH_STATE      &match_state)
     {
      match_state=FTS_RECOVERY_MATCH_STATE_NONE;

      if(!broker.position_exists)
         return(false);

      if(m_policy.match_by_position_ticket &&
         record.position_ticket>0 &&
         broker.position_ticket==record.position_ticket)
        {
         match_state=
            FTS_RECOVERY_MATCH_STATE_MATCHED_BY_POSITION_TICKET;

         return(true);
        }

      if(m_policy.allow_opening_deal_fallback &&
         record.entry_deal_ticket>0 &&
         broker.opening_deal_ticket>0 &&
         broker.opening_deal_ticket==
            record.entry_deal_ticket)
        {
         match_state=
            FTS_RECOVERY_MATCH_STATE_MATCHED_BY_OPENING_DEAL;

         return(true);
        }

      if(m_policy.allow_opening_order_fallback &&
         record.order_ticket>0 &&
         broker.opening_order_ticket>0 &&
         broker.opening_order_ticket==
            record.order_ticket)
        {
         match_state=
            FTS_RECOVERY_MATCH_STATE_MATCHED_BY_OPENING_ORDER;

         return(true);
        }

      return(false);
     }

   bool ValidateInventoryDuplicates(string &error_message)
     {
      error_message="";

      const int record_count=ArraySize(m_records);
      const int broker_count=ArraySize(m_brokers);

      for(int first_index=0;
          first_index<record_count;
          first_index++)
        {
         for(int second_index=first_index+1;
             second_index<record_count;
             second_index++)
           {
            if(m_policy.reject_duplicate_persistence_ids &&
               m_records[first_index].persistence_record_id==
                  m_records[second_index].persistence_record_id)
              {
               error_message=
                  "Duplicate persistence-record ID detected.";

               SetFailure(
                  FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_PERSISTENCE_ID,
                  error_message);

               return(false);
              }

            if(m_policy.reject_duplicate_approved_plan_ids &&
               m_records[first_index].approved_plan_id==
                  m_records[second_index].approved_plan_id)
              {
               error_message=
                  "Duplicate approved-plan ID detected.";

               SetFailure(
                  FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_APPROVED_PLAN_ID,
                  error_message);

               return(false);
              }

            if(m_policy.reject_duplicate_position_tickets &&
               m_records[first_index].position_ticket>0 &&
               m_records[first_index].position_ticket==
                  m_records[second_index].position_ticket)
              {
               error_message=
                  "Duplicate persisted position ticket detected.";

               SetFailure(
                  FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_POSITION_TICKET,
                  error_message);

               return(false);
              }
           }
        }

      for(int first_index=0;
          first_index<broker_count;
          first_index++)
        {
         for(int second_index=first_index+1;
             second_index<broker_count;
             second_index++)
           {
            if(m_brokers[first_index].position_ticket==
               m_brokers[second_index].position_ticket)
              {
               error_message=
                  "Duplicate broker-position ticket detected.";

               SetFailure(
                  FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_BROKER_POSITION,
                  error_message);

               return(false);
              }
           }
        }

      return(true);
     }

   bool BuildCoordinatorOperation(
      const bool success,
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
               NextOperationId(),
               m_cycle_id,
               0,
               m_cycle_id,
               FTS_OPERATION_COMPONENT_RECOVERY,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               m_cycle_start_time,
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
            NextOperationId(),
            m_cycle_id,
            0,
            m_cycle_id,
            FTS_OPERATION_COMPONENT_RECOVERY,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            m_cycle_start_time,
            0,
            (int)m_primary_issue,
            "recovery_coordinator",
            message,
            operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

      return(true);
     }

   bool HasPendingSaves()
     {
      for(int index=0;
          index<ArraySize(m_record_outcomes);
          index++)
        {
         if(m_record_outcomes[index].save_required &&
            !m_record_outcomes[index].save_confirmed)
            return(true);
        }

      return(false);
     }

   bool HasFailedSaves()
     {
      for(int index=0;
          index<ArraySize(m_record_outcomes);
          index++)
        {
         if(m_record_outcomes[index].save_required &&
            m_record_outcomes[index].save_confirmed &&
            !m_record_outcomes[index].save_succeeded)
            return(true);
        }

      return(false);
     }

public:
   CFTSRecoveryReconciliationCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();

      ArrayResize(m_records,0);
      ArrayResize(m_brokers,0);
      ArrayResize(m_record_outcomes,0);
      ArrayResize(m_broker_outcomes,0);

      m_item_reconciler.Reset();

      m_state=FTS_RECOVERY_COORDINATOR_STATE_CREATED;

      m_cycle_id=0;
      m_next_operation_id=1;

      m_cycle_start_time=0;
      m_cycle_end_time=0;

      m_configured=false;
      m_inventory_complete=false;
      m_matching_complete=false;
      m_reconciliation_complete=false;

      m_primary_issue=FTS_RECOVERY_COORDINATOR_ISSUE_NONE;
      m_last_error="";
     }

   bool Configure(
      const SFTSRecoveryCoordinatorPolicy &policy,
      string                              &error_message)
     {
      error_message="";

      string policy_error="";

      if(!policy.Validate(policy_error))
        {
         error_message=policy_error;

         SetFailure(
            FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_POLICY,
            policy_error);

         return(false);
        }

      m_policy=policy;
      m_configured=true;
      m_state=FTS_RECOVERY_COORDINATOR_STATE_CONFIGURED;
      m_primary_issue=FTS_RECOVERY_COORDINATOR_ISSUE_NONE;
      m_last_error="";

      return(true);
     }

   bool BeginCycle(
      const ulong    cycle_id,
      const datetime cycle_start_time,
      string        &error_message)
     {
      error_message="";

      if(!m_configured)
        {
         error_message=
            "Recovery coordinator is not configured.";

         return(false);
        }

      if(cycle_id==0 || cycle_start_time<=0)
        {
         error_message=
            "Recovery cycle identity is invalid.";

         SetFailure(
            FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_STATE,
            error_message);

         return(false);
        }

      ArrayResize(m_records,0);
      ArrayResize(m_brokers,0);
      ArrayResize(m_record_outcomes,0);
      ArrayResize(m_broker_outcomes,0);

      m_item_reconciler.Reset();

      m_cycle_id=cycle_id;
      m_cycle_start_time=cycle_start_time;
      m_cycle_end_time=0;

      m_inventory_complete=false;
      m_matching_complete=false;
      m_reconciliation_complete=false;

      m_primary_issue=FTS_RECOVERY_COORDINATOR_ISSUE_NONE;
      m_last_error="";

      m_state=FTS_RECOVERY_COORDINATOR_STATE_COLLECTING;

      return(true);
     }

   bool AddPersistedRecord(
      const SFTSPersistedTradePlanRecord &record,
      string                             &error_message)
     {
      error_message="";

      if(m_state!=FTS_RECOVERY_COORDINATOR_STATE_COLLECTING)
        {
         error_message=
            "Persisted records can be added only during collection.";

         return(false);
        }

      if(ArraySize(m_records)>=
         m_policy.maximum_persisted_records)
        {
         error_message=
            "Persisted-record capacity was exceeded.";

         SetFailure(
            FTS_RECOVERY_COORDINATOR_ISSUE_CAPACITY_EXCEEDED,
            error_message);

         return(false);
        }

      string record_error="";

      if(!record.Validate(record_error))
        {
         error_message=
            "Invalid persisted record: "+
            record_error;

         SetFailure(
            FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_PERSISTED_RECORD,
            error_message);

         return(false);
        }

      const int next_count=ArraySize(m_records)+1;

      if(ArrayResize(m_records,next_count)!=next_count)
        {
         error_message=
            "Unable to allocate persisted-record inventory.";

         return(false);
        }

      m_records[next_count-1]=record;

      return(true);
     }

   bool AddBrokerPosition(
      const SFTSRestartBrokerPositionSnapshot &broker,
      string                           &error_message)
     {
      error_message="";

      if(m_state!=FTS_RECOVERY_COORDINATOR_STATE_COLLECTING)
        {
         error_message=
            "Broker positions can be added only during collection.";

         return(false);
        }

      if(ArraySize(m_brokers)>=
         m_policy.maximum_broker_positions)
        {
         error_message=
            "Broker-position capacity was exceeded.";

         SetFailure(
            FTS_RECOVERY_COORDINATOR_ISSUE_CAPACITY_EXCEEDED,
            error_message);

         return(false);
        }

      string broker_error="";

      if(!broker.Validate(broker_error))
        {
         error_message=
            "Invalid broker-position snapshot: "+
            broker_error;

         SetFailure(
            FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_BROKER_POSITION,
            error_message);

         return(false);
        }

      if(!broker.position_exists)
        {
         error_message=
            "Repository-wide broker inventory accepts existing positions only.";

         SetFailure(
            FTS_RECOVERY_COORDINATOR_ISSUE_INVALID_BROKER_POSITION,
            error_message);

         return(false);
        }

      const int next_count=ArraySize(m_brokers)+1;

      if(ArrayResize(m_brokers,next_count)!=next_count)
        {
         error_message=
            "Unable to allocate broker-position inventory.";

         return(false);
        }

      m_brokers[next_count-1]=broker;

      return(true);
     }

   bool BuildMatches(string &error_message)
     {
      error_message="";

      if(m_state!=FTS_RECOVERY_COORDINATOR_STATE_COLLECTING)
        {
         error_message=
            "Recovery matching requires collection state.";

         return(false);
        }

      if(!ValidateInventoryDuplicates(error_message))
         return(false);

      const int record_count=ArraySize(m_records);
      const int broker_count=ArraySize(m_brokers);

      if(ArrayResize(m_record_outcomes,record_count)!=record_count)
        {
         error_message=
            "Unable to allocate record outcomes.";

         return(false);
        }

      if(ArrayResize(m_broker_outcomes,broker_count)!=broker_count)
        {
         error_message=
            "Unable to allocate broker outcomes.";

         return(false);
        }

      for(int record_index=0;
          record_index<record_count;
          record_index++)
        {
         m_record_outcomes[record_index].Reset();

         m_record_outcomes[record_index].record_index=
            record_index;

         m_record_outcomes[record_index].persistence_record_id=
            m_records[record_index].persistence_record_id;

         m_record_outcomes[record_index].approved_plan_id=
            m_records[record_index].approved_plan_id;

         m_record_outcomes[record_index].position_ticket=
            m_records[record_index].position_ticket;

         m_record_outcomes[record_index].active_record=
            !IsClosedRecord(m_records[record_index]);

         m_record_outcomes[record_index].valid=true;
        }

      for(int broker_index=0;
          broker_index<broker_count;
          broker_index++)
        {
         m_broker_outcomes[broker_index].Reset();

         m_broker_outcomes[broker_index].broker_index=
            broker_index;

         m_broker_outcomes[broker_index].position_ticket=
            m_brokers[broker_index].position_ticket;

         m_broker_outcomes[broker_index].valid=true;
        }

      for(int record_index=0;
          record_index<record_count;
          record_index++)
        {
         if(IsClosedRecord(m_records[record_index]) &&
            m_policy.ignore_closed_records)
           {
            m_record_outcomes[record_index].match_state=
               FTS_RECOVERY_MATCH_STATE_CLOSED_RECORD;

            m_record_outcomes[record_index].matched=false;
            m_record_outcomes[record_index].reconciled=true;
            m_record_outcomes[record_index].terminal=true;
            m_record_outcomes[record_index].
               manual_review_required=false;

            m_record_outcomes[record_index].message=
               "Closed persistence record requires no broker match.";

            continue;
           }

         int selected_broker=-1;

         ENUM_FTS_RECOVERY_MATCH_STATE selected_match=
            FTS_RECOVERY_MATCH_STATE_NONE;

         for(int broker_index=0;
             broker_index<broker_count;
             broker_index++)
           {
            if(m_broker_outcomes[broker_index].matched)
               continue;

            ENUM_FTS_RECOVERY_MATCH_STATE candidate_match=
               FTS_RECOVERY_MATCH_STATE_NONE;

            if(!BrokerMatchesRecord(
                  m_records[record_index],
                  m_brokers[broker_index],
                  candidate_match))
               continue;

            if(selected_broker>=0)
              {
               m_record_outcomes[record_index].match_state=
                  FTS_RECOVERY_MATCH_STATE_DUPLICATE;

               m_record_outcomes[record_index].terminal=true;
               m_record_outcomes[record_index].
                  manual_review_required=true;

               m_record_outcomes[record_index].error_message=
                  "One persisted record matches multiple broker positions.";

               SetFailure(
                  FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_BROKER_POSITION,
                  m_record_outcomes[record_index].error_message);

               return(false);
              }

            selected_broker=broker_index;
            selected_match=candidate_match;
           }

         if(selected_broker>=0)
           {
            m_record_outcomes[record_index].broker_index=
               selected_broker;

            m_record_outcomes[record_index].match_state=
               selected_match;

            m_record_outcomes[record_index].matched=true;

            m_broker_outcomes[selected_broker].record_index=
               record_index;

            m_broker_outcomes[selected_broker].match_state=
               selected_match;

            m_broker_outcomes[selected_broker].matched=true;
           }
         else
           {
            m_record_outcomes[record_index].match_state=
               FTS_RECOVERY_MATCH_STATE_PERSISTED_WITHOUT_POSITION;

            m_record_outcomes[record_index].matched=false;
           }
        }

      for(int broker_index=0;
          broker_index<broker_count;
          broker_index++)
        {
         if(m_broker_outcomes[broker_index].matched)
            continue;

         m_broker_outcomes[broker_index].match_state=
            FTS_RECOVERY_MATCH_STATE_BROKER_WITHOUT_PERSISTENCE;

         m_broker_outcomes[broker_index].terminal=true;
         m_broker_outcomes[broker_index].
            manual_review_required=true;

         m_broker_outcomes[broker_index].message=
            "Broker position has no persisted trade-plan provenance.";
        }

      m_inventory_complete=true;
      m_matching_complete=true;
      m_state=FTS_RECOVERY_COORDINATOR_STATE_MATCHED;

      return(true);
     }

   bool ReconcileMatches(
      const datetime evaluation_time,
      string        &error_message)
     {
      error_message="";

      if(m_state!=FTS_RECOVERY_COORDINATOR_STATE_MATCHED)
        {
         error_message=
            "Reconciliation requires completed matching.";

         return(false);
        }

      if(evaluation_time<=0)
        {
         error_message=
            "Recovery reconciliation evaluation time is invalid.";

         return(false);
        }

      const int record_count=ArraySize(m_records);

      for(int record_index=0;
          record_index<record_count;
          record_index++)
        {
         if(m_record_outcomes[record_index].terminal)
            continue;

         SFTSRestartBrokerPositionSnapshot broker_snapshot;
         broker_snapshot.Reset();

         if(m_record_outcomes[record_index].matched)
           {
            const int broker_index=
               m_record_outcomes[record_index].broker_index;

            broker_snapshot=m_brokers[broker_index];
           }
         else
           {
            if(!m_policy.reconcile_active_record_without_position)
              {
               m_record_outcomes[record_index].terminal=true;
               m_record_outcomes[record_index].
                  manual_review_required=true;

               m_record_outcomes[record_index].error_message=
                  "Active persisted record has no broker position.";

               continue;
              }

            broker_snapshot.position_exists=false;
            broker_snapshot.snapshot_time=evaluation_time;
            broker_snapshot.symbol_trade_state_current=true;
            broker_snapshot.synchronized=true;
            broker_snapshot.valid=true;
           }

         SFTSRestartReconciliationResult item_result;
         item_result.Reset();

         string item_error="";

         const bool item_completed=
            m_item_reconciler.Reconcile(
               m_records[record_index],
               broker_snapshot,
               m_policy.item_reconciliation_policy,
               evaluation_time,
               item_result,
               item_error);

         if(!item_completed)
           {
            m_record_outcomes[record_index].terminal=true;
            m_record_outcomes[record_index].
               manual_review_required=true;

            m_record_outcomes[record_index].error_message=
               item_error;

            continue;
           }

         m_record_outcomes[record_index].
            reconciliation_result=item_result;

         m_record_outcomes[record_index].reconciled=
            item_result.IsReconciled();

         m_record_outcomes[record_index].persistence_changed=
            item_result.persistence_changed;

         m_record_outcomes[record_index].save_required=
            item_result.RequiresPersistenceSave();

         m_record_outcomes[record_index].
            manual_review_required=
            item_result.RequiresManualIntervention();

         m_record_outcomes[record_index].terminal=true;

         m_record_outcomes[record_index].message=
            item_result.message;

         m_record_outcomes[record_index].error_message=
            item_result.error_message;

         if(m_record_outcomes[record_index].matched)
           {
            const int broker_index=
               m_record_outcomes[record_index].broker_index;

            m_broker_outcomes[broker_index].terminal=true;

            m_broker_outcomes[broker_index].
               manual_review_required=
               item_result.RequiresManualIntervention();

            m_broker_outcomes[broker_index].message=
               item_result.message;

            m_broker_outcomes[broker_index].error_message=
               item_result.error_message;
           }
        }

      m_reconciliation_complete=true;

      if(HasPendingSaves())
         m_state=FTS_RECOVERY_COORDINATOR_STATE_WAITING_FOR_SAVES;
      else
         m_state=FTS_RECOVERY_COORDINATOR_STATE_RECONCILED;

      return(true);
     }

   bool GetUpdatedRecord(
      const ulong                    persistence_record_id,
      SFTSPersistedTradePlanRecord  &record,
      string                        &error_message)
     {
      record.Reset();
      error_message="";

      if(!m_reconciliation_complete)
        {
         error_message=
            "Recovery reconciliation is not complete.";

         return(false);
        }

      for(int record_index=0;
          record_index<ArraySize(m_records);
          record_index++)
        {
         if(m_records[record_index].persistence_record_id!=
            persistence_record_id)
            continue;

         record=m_records[record_index];
         return(true);
        }

      error_message=
         "Requested persistence record was not found.";

      return(false);
     }

   bool ConfirmPersistenceSaved(
      const ulong  persistence_record_id,
      const bool   save_succeeded,
      const string save_error,
      string      &error_message)
     {
      error_message="";

      if(m_state!=
            FTS_RECOVERY_COORDINATOR_STATE_WAITING_FOR_SAVES &&
         m_state!=
            FTS_RECOVERY_COORDINATOR_STATE_RECONCILED)
        {
         error_message=
            "Persistence save confirmation is not currently accepted.";

         return(false);
        }

      for(int record_index=0;
          record_index<ArraySize(m_record_outcomes);
          record_index++)
        {
         if(m_record_outcomes[record_index].persistence_record_id!=
            persistence_record_id)
            continue;

         if(!m_record_outcomes[record_index].save_required)
           {
            error_message=
               "Persistence record does not require saving.";

            return(false);
           }

         if(m_record_outcomes[record_index].save_confirmed)
           {
            error_message=
               "Persistence save was already confirmed.";

            return(false);
           }

         m_record_outcomes[record_index].save_confirmed=true;
         m_record_outcomes[record_index].save_succeeded=
            save_succeeded;

         if(!save_succeeded)
           {
            m_record_outcomes[record_index].
               manual_review_required=true;

            m_record_outcomes[record_index].error_message=
               FTSRecoveryCoordinatorTrim(
                  save_error,
                  FTS_RECOVERY_COORDINATOR_MAX_TEXT_LENGTH);

            SetFailure(
               FTS_RECOVERY_COORDINATOR_ISSUE_PERSISTENCE_SAVE_FAILED,
               "Required reconciled record could not be saved.");

            return(true);
           }

         if(HasPendingSaves())
           {
            m_state=
               FTS_RECOVERY_COORDINATOR_STATE_WAITING_FOR_SAVES;
           }
         else
         if(HasFailedSaves())
           {
            SetFailure(
               FTS_RECOVERY_COORDINATOR_ISSUE_PERSISTENCE_SAVE_FAILED,
               "One or more persistence saves failed.");
           }
         else
           {
            m_state=
               FTS_RECOVERY_COORDINATOR_STATE_RECONCILED;

            if(m_primary_issue==
               FTS_RECOVERY_COORDINATOR_ISSUE_PERSISTENCE_SAVE_PENDING)
               m_primary_issue=
                  FTS_RECOVERY_COORDINATOR_ISSUE_NONE;
           }

         return(true);
        }

      error_message=
         "Persistence save confirmation references an unknown record.";

      return(false);
     }

   bool FinalizeCycle(
      const datetime completion_time,
      SFTSRecoveryCoordinatorResult &result,
      string                        &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_inventory_complete ||
         !m_matching_complete ||
         !m_reconciliation_complete)
        {
         error_message=
            "Recovery cycle cannot finalize before reconciliation.";

         return(false);
        }

      if(completion_time<=0 ||
         completion_time<m_cycle_start_time)
        {
         error_message=
            "Recovery completion time is invalid.";

         return(false);
        }

      result.cycle_id=m_cycle_id;
      result.cycle_start_time=m_cycle_start_time;
      result.cycle_end_time=completion_time;

      result.persisted_record_count=ArraySize(m_records);
      result.broker_position_count=ArraySize(m_brokers);

      result.inventory_complete=m_inventory_complete;
      result.matching_complete=m_matching_complete;
      result.reconciliation_complete=
         m_reconciliation_complete;

      for(int record_index=0;
          record_index<ArraySize(m_record_outcomes);
          record_index++)
        {
         SFTSRecoveryRecordOutcome outcome;
         outcome=m_record_outcomes[record_index];

         if(outcome.active_record)
            result.active_record_count++;
         else
            result.closed_record_count++;

         if(outcome.matched)
            result.matched_pair_count++;

         if(outcome.reconciled)
            result.reconciled_count++;

         if(outcome.reconciliation_result.state==
            FTS_RESTART_RECONCILIATION_UPDATED)
            result.updated_count++;

         if(outcome.reconciliation_result.state==
            FTS_RESTART_RECONCILIATION_CLOSED)
            result.closed_count++;

         if(outcome.save_required)
           {
            if(!outcome.save_confirmed)
               result.pending_save_count++;
            else
            if(outcome.save_succeeded)
               result.successful_save_count++;
            else
               result.failed_save_count++;
           }

         if(outcome.match_state==
            FTS_RECOVERY_MATCH_STATE_PERSISTED_WITHOUT_POSITION &&
            !outcome.reconciled)
            result.unmatched_record_count++;

         if(outcome.match_state==
            FTS_RECOVERY_MATCH_STATE_DUPLICATE)
            result.duplicate_count++;

         if(outcome.manual_review_required)
            result.manual_review_count++;

         if(!outcome.valid || !outcome.terminal)
            result.invalid_count++;
        }

      for(int broker_index=0;
          broker_index<ArraySize(m_broker_outcomes);
          broker_index++)
        {
         SFTSRecoveryBrokerOutcome broker_outcome;
         broker_outcome=m_broker_outcomes[broker_index];

         if(broker_outcome.match_state==
            FTS_RECOVERY_MATCH_STATE_BROKER_WITHOUT_PERSISTENCE)
            result.unmatched_broker_count++;

         if(broker_outcome.match_state==
            FTS_RECOVERY_MATCH_STATE_DUPLICATE)
            result.duplicate_count++;

         if(broker_outcome.manual_review_required)
            result.manual_review_count++;

         if(!broker_outcome.valid ||
            !broker_outcome.terminal)
            result.invalid_count++;
        }

      result.persistence_commit_complete=
         (result.pending_save_count==0 &&
          result.failed_save_count==0);

      const bool non_save_state_clean=
         result.inventory_complete &&
         result.matching_complete &&
         result.reconciliation_complete &&
         result.unmatched_record_count==0 &&
         result.unmatched_broker_count==0 &&
         result.duplicate_count==0 &&
         result.manual_review_count==0 &&
         result.invalid_count==0;

      const bool clean_cycle=
         non_save_state_clean &&
         result.persistence_commit_complete;

      // Recoverable state: reconciliation succeeded but one or more
      // persistence commits are still pending.
      if(non_save_state_clean &&
         result.pending_save_count>0 &&
         result.failed_save_count==0)
        {
         result.state=
            FTS_RECOVERY_COORDINATOR_STATE_WAITING_FOR_SAVES;

         result.gate_decision=
            FTS_RECOVERY_GATE_DECISION_KEEP_CLOSED;

         result.primary_issue=
            FTS_RECOVERY_COORDINATOR_ISSUE_PERSISTENCE_SAVE_PENDING;

         result.recovery_gate_may_open=false;

         result.message=
            "Recovery reconciliation is complete, but durable persistence saves remain pending.";

         result.error_message=
            "PERSISTENCE_SAVE_PENDING";

         m_state=
            FTS_RECOVERY_COORDINATOR_STATE_WAITING_FOR_SAVES;

         m_primary_issue=
            FTS_RECOVERY_COORDINATOR_ISSUE_PERSISTENCE_SAVE_PENDING;

         if(!BuildCoordinatorOperation(
               false,
               result.message,
               result.operation_result,
               error_message))
            return(false);
        }
      else
      if(clean_cycle)
        {
         result.state=
            FTS_RECOVERY_COORDINATOR_STATE_COMPLETED;

         result.gate_decision=
            FTS_RECOVERY_GATE_DECISION_ELIGIBLE_TO_OPEN;

         result.primary_issue=
            FTS_RECOVERY_COORDINATOR_ISSUE_NONE;

         result.recovery_gate_may_open=true;

         result.message=
            "Repository-wide Recovery completed without unresolved state.";

         result.error_message="";

         if(!BuildCoordinatorOperation(
               true,
               result.message,
               result.operation_result,
               error_message))
            return(false);

         m_state=FTS_RECOVERY_COORDINATOR_STATE_COMPLETED;
         m_primary_issue=FTS_RECOVERY_COORDINATOR_ISSUE_NONE;
        }
      else
        {
         result.state=
            FTS_RECOVERY_COORDINATOR_STATE_FAILED;

         result.gate_decision=
            FTS_RECOVERY_GATE_DECISION_KEEP_CLOSED;

         if(result.failed_save_count>0)
           {
            result.primary_issue=
               FTS_RECOVERY_COORDINATOR_ISSUE_PERSISTENCE_SAVE_FAILED;
           }
         else
         if(result.unmatched_broker_count>0)
           {
            result.primary_issue=
               FTS_RECOVERY_COORDINATOR_ISSUE_UNMATCHED_BROKER_POSITION;
           }
         else
         if(result.unmatched_record_count>0)
           {
            result.primary_issue=
               FTS_RECOVERY_COORDINATOR_ISSUE_UNMATCHED_PERSISTED_RECORD;
           }
         else
         if(result.manual_review_count>0)
           {
            result.primary_issue=
               FTS_RECOVERY_COORDINATOR_ISSUE_MANUAL_REVIEW_REQUIRED;
           }
         else
         if(result.duplicate_count>0)
           {
            result.primary_issue=
               FTS_RECOVERY_COORDINATOR_ISSUE_DUPLICATE_POSITION_TICKET;
           }
         else
         if(result.invalid_count>0)
           {
            result.primary_issue=
               FTS_RECOVERY_COORDINATOR_ISSUE_INCOMPLETE_OUTCOME;
           }
         else
         if(m_primary_issue!=
            FTS_RECOVERY_COORDINATOR_ISSUE_NONE)
           {
            result.primary_issue=m_primary_issue;
           }
         else
           {
            result.primary_issue=
               FTS_RECOVERY_COORDINATOR_ISSUE_INCOMPLETE_OUTCOME;
           }

         result.recovery_gate_may_open=false;

         result.message=
            "Repository-wide Recovery contains unresolved state.";

         result.error_message=
            FTSRecoveryCoordinatorIssueToString(
               result.primary_issue);

         m_primary_issue=result.primary_issue;

         if(!BuildCoordinatorOperation(
               false,
               result.message,
               result.operation_result,
               error_message))
            return(false);

         m_state=FTS_RECOVERY_COORDINATOR_STATE_FAILED;
        }

      result.valid=true;

      string validation_error="";

      if(!result.Validate(validation_error))
        {
         result.valid=false;
         error_message=validation_error;

         return(false);
        }

      m_cycle_end_time=completion_time;

      return(true);
     }

   bool Snapshot(
      SFTSRecoveryCoordinatorResult &result,
      string                        &error_message)
     {
      const datetime snapshot_time=
         (m_cycle_end_time>0 ?
          m_cycle_end_time :
          SafeTime());

      return(
         FinalizeCycle(
            snapshot_time,
            result,
            error_message));
     }

   bool IsConfigured() const
     {
      return(m_configured);
     }

   bool IsWaitingForSaves() const
     {
      return(
         m_state==
         FTS_RECOVERY_COORDINATOR_STATE_WAITING_FOR_SAVES);
     }

   ENUM_FTS_RECOVERY_COORDINATOR_STATE State() const
     {
      return(m_state);
     }

   string LastError() const
     {
      return(m_last_error);
     }

   int PersistedRecordCount() const
     {
      return(ArraySize(m_records));
     }

   int BrokerPositionCount() const
     {
      return(ArraySize(m_brokers));
     }
  };

#endif // FTS_RECOVERY_RECONCILIATION_COORDINATOR_MQH