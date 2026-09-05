//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_PartialCloseTransactionBindingCoordinator.mqh       |
//| Purpose: Require confirmed broker deal evidence before a TP      |
//|          target is marked partially completed or completed.      |
//| Safety:  No broker operation and no trading-authority grant.     |
//+------------------------------------------------------------------+
#ifndef FTS_PARTIAL_CLOSE_TRANSACTION_BINDING_COORDINATOR_MQH
#define FTS_PARTIAL_CLOSE_TRANSACTION_BINDING_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_TradePlanPersistence.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>
#include <Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh>

#define FTS_PC_BIND_SCHEMA_VERSION 26055
#define FTS_PC_BIND_VOLUME_EPSILON 0.00000001
#define FTS_PC_BIND_PRICE_EPSILON  0.00000001

enum ENUM_FTS_PC_BIND_STATE
  {
   FTS_PC_BIND_STATE_CREATED=0,
   FTS_PC_BIND_STATE_CONFIGURED,
   FTS_PC_BIND_STATE_CYCLE_ACTIVE,
   FTS_PC_BIND_STATE_VALIDATED,
   FTS_PC_BIND_STATE_PERSISTED,
   FTS_PC_BIND_STATE_LIFECYCLE_UPDATED,
   FTS_PC_BIND_STATE_BOUND,
   FTS_PC_BIND_STATE_PARTIAL_COMMIT,
   FTS_PC_BIND_STATE_INVALIDATED,
   FTS_PC_BIND_STATE_REJECTED,
   FTS_PC_BIND_STATE_FAILED
  };

enum ENUM_FTS_PC_BIND_ISSUE
  {
   FTS_PC_BIND_ISSUE_NONE=0,
   FTS_PC_BIND_ISSUE_NOT_CONFIGURED,
   FTS_PC_BIND_ISSUE_INVALID_POLICY,
   FTS_PC_BIND_ISSUE_INVALID_STATE,
   FTS_PC_BIND_ISSUE_INVALID_CYCLE,
   FTS_PC_BIND_ISSUE_STALE_CYCLE,
   FTS_PC_BIND_ISSUE_INVALID_INTENT,
   FTS_PC_BIND_ISSUE_INVALID_REQUEST,
   FTS_PC_BIND_ISSUE_INVALID_RESULT,
   FTS_PC_BIND_ISSUE_ACTION_TYPE_MISMATCH,
   FTS_PC_BIND_ISSUE_BROKER_NOT_CONFIRMED,
   FTS_PC_BIND_ISSUE_INVALID_DEAL,
   FTS_PC_BIND_ISSUE_DEAL_ENTRY_INVALID,
   FTS_PC_BIND_ISSUE_DEAL_DIRECTION_INVALID,
   FTS_PC_BIND_ISSUE_INVALID_POSITION,
   FTS_PC_BIND_ISSUE_INVALID_RECORD,
   FTS_PC_BIND_ISSUE_INVALID_LIFECYCLE,
   FTS_PC_BIND_ISSUE_IDENTITY_MISMATCH,
   FTS_PC_BIND_ISSUE_SYMBOL_MISMATCH,
   FTS_PC_BIND_ISSUE_TARGET_INDEX_INVALID,
   FTS_PC_BIND_ISSUE_TARGET_STATE_INVALID,
   FTS_PC_BIND_ISSUE_VOLUME_INVALID,
   FTS_PC_BIND_ISSUE_RESIDUAL_VOLUME_MISMATCH,
   FTS_PC_BIND_ISSUE_STALE_CONFIRMATION,
   FTS_PC_BIND_ISSUE_DUPLICATE_DEAL,
   FTS_PC_BIND_ISSUE_STATE_REGRESSION,
   FTS_PC_BIND_ISSUE_PERSISTENCE_FAILED,
   FTS_PC_BIND_ISSUE_LIFECYCLE_FAILED,
   FTS_PC_BIND_ISSUE_PARTIAL_COMMIT,
   FTS_PC_BIND_ISSUE_EXPLICIT_INVALIDATION,
   FTS_PC_BIND_ISSUE_INTERNAL_FAILURE
  };

string FTSPartialCloseBindStateToString(const ENUM_FTS_PC_BIND_STATE state)
  {
   switch(state)
     {
      case FTS_PC_BIND_STATE_CREATED:           return("CREATED");
      case FTS_PC_BIND_STATE_CONFIGURED:        return("CONFIGURED");
      case FTS_PC_BIND_STATE_CYCLE_ACTIVE:      return("CYCLE_ACTIVE");
      case FTS_PC_BIND_STATE_VALIDATED:         return("VALIDATED");
      case FTS_PC_BIND_STATE_PERSISTED:         return("PERSISTED");
      case FTS_PC_BIND_STATE_LIFECYCLE_UPDATED: return("LIFECYCLE_UPDATED");
      case FTS_PC_BIND_STATE_BOUND:             return("BOUND");
      case FTS_PC_BIND_STATE_PARTIAL_COMMIT:    return("PARTIAL_COMMIT");
      case FTS_PC_BIND_STATE_INVALIDATED:       return("INVALIDATED");
      case FTS_PC_BIND_STATE_REJECTED:          return("REJECTED");
      case FTS_PC_BIND_STATE_FAILED:            return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSPartialCloseBindIssueToString(const ENUM_FTS_PC_BIND_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_PC_BIND_ISSUE_NONE:                     return("NONE");
      case FTS_PC_BIND_ISSUE_NOT_CONFIGURED:           return("NOT_CONFIGURED");
      case FTS_PC_BIND_ISSUE_INVALID_POLICY:           return("INVALID_POLICY");
      case FTS_PC_BIND_ISSUE_INVALID_STATE:            return("INVALID_STATE");
      case FTS_PC_BIND_ISSUE_INVALID_CYCLE:            return("INVALID_CYCLE");
      case FTS_PC_BIND_ISSUE_STALE_CYCLE:              return("STALE_CYCLE");
      case FTS_PC_BIND_ISSUE_INVALID_INTENT:           return("INVALID_INTENT");
      case FTS_PC_BIND_ISSUE_INVALID_REQUEST:          return("INVALID_REQUEST");
      case FTS_PC_BIND_ISSUE_INVALID_RESULT:           return("INVALID_RESULT");
      case FTS_PC_BIND_ISSUE_ACTION_TYPE_MISMATCH:     return("ACTION_TYPE_MISMATCH");
      case FTS_PC_BIND_ISSUE_BROKER_NOT_CONFIRMED:     return("BROKER_NOT_CONFIRMED");
      case FTS_PC_BIND_ISSUE_INVALID_DEAL:             return("INVALID_DEAL");
      case FTS_PC_BIND_ISSUE_DEAL_ENTRY_INVALID:       return("DEAL_ENTRY_INVALID");
      case FTS_PC_BIND_ISSUE_DEAL_DIRECTION_INVALID:   return("DEAL_DIRECTION_INVALID");
      case FTS_PC_BIND_ISSUE_INVALID_POSITION:         return("INVALID_POSITION");
      case FTS_PC_BIND_ISSUE_INVALID_RECORD:           return("INVALID_RECORD");
      case FTS_PC_BIND_ISSUE_INVALID_LIFECYCLE:        return("INVALID_LIFECYCLE");
      case FTS_PC_BIND_ISSUE_IDENTITY_MISMATCH:        return("IDENTITY_MISMATCH");
      case FTS_PC_BIND_ISSUE_SYMBOL_MISMATCH:          return("SYMBOL_MISMATCH");
      case FTS_PC_BIND_ISSUE_TARGET_INDEX_INVALID:     return("TARGET_INDEX_INVALID");
      case FTS_PC_BIND_ISSUE_TARGET_STATE_INVALID:     return("TARGET_STATE_INVALID");
      case FTS_PC_BIND_ISSUE_VOLUME_INVALID:           return("VOLUME_INVALID");
      case FTS_PC_BIND_ISSUE_RESIDUAL_VOLUME_MISMATCH: return("RESIDUAL_VOLUME_MISMATCH");
      case FTS_PC_BIND_ISSUE_STALE_CONFIRMATION:       return("STALE_CONFIRMATION");
      case FTS_PC_BIND_ISSUE_DUPLICATE_DEAL:           return("DUPLICATE_DEAL");
      case FTS_PC_BIND_ISSUE_STATE_REGRESSION:         return("STATE_REGRESSION");
      case FTS_PC_BIND_ISSUE_PERSISTENCE_FAILED:       return("PERSISTENCE_FAILED");
      case FTS_PC_BIND_ISSUE_LIFECYCLE_FAILED:         return("LIFECYCLE_FAILED");
      case FTS_PC_BIND_ISSUE_PARTIAL_COMMIT:           return("PARTIAL_COMMIT");
      case FTS_PC_BIND_ISSUE_EXPLICIT_INVALIDATION:    return("EXPLICIT_INVALIDATION");
      case FTS_PC_BIND_ISSUE_INTERNAL_FAILURE:         return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Immutable broker deal evidence.                                  |
//+------------------------------------------------------------------+
struct SFTSPartialCloseDealEvidence
  {
   ulong deal_ticket;
   ulong order_ticket;
   ulong position_ticket;
   ulong position_identifier;

   string symbol;
   ENUM_DEAL_ENTRY deal_entry;
   ENUM_DEAL_TYPE deal_type;
   ENUM_DEAL_REASON deal_reason;

   double deal_volume;
   double deal_price;
   double deal_profit;
   double deal_commission;
   double deal_swap;

   datetime deal_time;

   bool history_selected;
   bool position_link_confirmed;
   bool broker_confirmed;
   bool valid;

   string comment;
   string error_message;

   void Reset()
     {
      deal_ticket=0;
      order_ticket=0;
      position_ticket=0;
      position_identifier=0;
      symbol="";
      deal_entry=DEAL_ENTRY_IN;
      deal_type=DEAL_TYPE_BUY;
      deal_reason=DEAL_REASON_CLIENT;
      deal_volume=0.0;
      deal_price=0.0;
      deal_profit=0.0;
      deal_commission=0.0;
      deal_swap=0.0;
      deal_time=0;
      history_selected=false;
      position_link_confirmed=false;
      broker_confirmed=false;
      valid=false;
      comment="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Partial-close deal evidence is not marked valid.";
         return(false);
        }

      if(deal_ticket==0 || order_ticket==0 ||
         position_ticket==0 || StringLen(symbol)==0 ||
         !MathIsValidNumber(deal_volume) || deal_volume<=0.0 ||
         !MathIsValidNumber(deal_price) || deal_price<=0.0 ||
         deal_time<=0)
        {
         validation_error="Partial-close deal identity or values are invalid.";
         return(false);
        }

      if(deal_entry!=DEAL_ENTRY_OUT &&
         deal_entry!=DEAL_ENTRY_OUT_BY)
        {
         validation_error="Deal is not an exit transaction.";
         return(false);
        }

      if(!history_selected || !position_link_confirmed || !broker_confirmed)
        {
         validation_error="Deal is not confirmed by broker history and position linkage.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSPartialCloseBindPolicy
  {
   double volume_tolerance;
   double price_tolerance;
   uint maximum_confirmation_age_seconds;

   bool require_valid_action_contracts;
   bool require_broker_result_success;
   bool require_deal_history_evidence;
   bool require_exact_position_identity;
   bool require_exact_symbol;
   bool require_residual_volume_confirmation;
   bool prevent_target_overfill;
   bool prevent_state_regression;
   bool reject_duplicate_deal;
   bool require_persistence_commit;
   bool require_lifecycle_update;
   bool require_recovery_on_partial_commit;
   bool valid;

   void Reset()
     {
      volume_tolerance=FTS_PC_BIND_VOLUME_EPSILON;
      price_tolerance=FTS_PC_BIND_PRICE_EPSILON;
      maximum_confirmation_age_seconds=30;
      require_valid_action_contracts=true;
      require_broker_result_success=true;
      require_deal_history_evidence=true;
      require_exact_position_identity=true;
      require_exact_symbol=true;
      require_residual_volume_confirmation=true;
      prevent_target_overfill=true;
      prevent_state_regression=true;
      reject_duplicate_deal=true;
      require_persistence_commit=true;
      require_lifecycle_update=true;
      require_recovery_on_partial_commit=true;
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
         validation_error="Partial-close binding policy is not marked valid.";
         return(false);
        }

      if(!MathIsValidNumber(volume_tolerance) ||
         !MathIsValidNumber(price_tolerance) ||
         volume_tolerance<0.0 || price_tolerance<0.0 ||
         maximum_confirmation_age_seconds==0)
        {
         validation_error="Partial-close binding policy tolerances are invalid.";
         return(false);
        }

      if(!require_valid_action_contracts ||
         !require_broker_result_success ||
         !require_deal_history_evidence ||
         !require_exact_position_identity ||
         !require_exact_symbol ||
         !require_residual_volume_confirmation ||
         !prevent_target_overfill ||
         !prevent_state_regression ||
         !reject_duplicate_deal ||
         !require_persistence_commit ||
         !require_lifecycle_update ||
         !require_recovery_on_partial_commit)
        {
         validation_error="Partial-close binding policy weakens fail-closed controls.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSPartialCloseBindingReceipt
  {
   int schema_version;
   ulong binding_id;
   ulong cycle_id;
   ulong action_id;
   ulong result_id;
   ulong deal_ticket;
   ulong order_ticket;
   ulong position_ticket;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong persistence_record_id;

   int target_index;
   int target_number;

   double requested_close_volume;
   double confirmed_close_volume;
   double volume_before;
   double volume_after;
   double target_planned_volume;
   double target_completed_volume_before;
   double target_completed_volume_after;
   double deal_price;
   double realized_profit;
   double commission;
   double swap;

   datetime confirmation_time;

   ENUM_FTS_PERSISTED_TARGET_STATE target_state_after;
   ENUM_FTS_PARTIAL_EXIT_STATE runtime_state_after;

   bool target_completed;
   bool position_updated;
   bool persistence_committed;
   bool lifecycle_updated;
   bool recovery_required;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool valid;

   string persistence_fingerprint;
   string message;
   string error_message;
   SFTSTradeLifecycleEvent lifecycle_event;

   void Reset()
     {
      schema_version=FTS_PC_BIND_SCHEMA_VERSION;
      binding_id=0;
      cycle_id=0;
      action_id=0;
      result_id=0;
      deal_ticket=0;
      order_ticket=0;
      position_ticket=0;
      managed_position_id=0;
      lifecycle_id=0;
      persistence_record_id=0;
      target_index=-1;
      target_number=0;
      requested_close_volume=0.0;
      confirmed_close_volume=0.0;
      volume_before=0.0;
      volume_after=0.0;
      target_planned_volume=0.0;
      target_completed_volume_before=0.0;
      target_completed_volume_after=0.0;
      deal_price=0.0;
      realized_profit=0.0;
      commission=0.0;
      swap=0.0;
      confirmation_time=0;
      target_state_after=FTS_PERSISTED_TARGET_STATE_DISABLED;
      runtime_state_after=FTS_PARTIAL_EXIT_DISABLED;
      target_completed=false;
      position_updated=false;
      persistence_committed=false;
      lifecycle_updated=false;
      recovery_required=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      valid=false;
      persistence_fingerprint="";
      message="";
      error_message="";
      lifecycle_event.Reset();
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Partial-close binding receipt is not marked valid.";
         return(false);
        }

      if(schema_version!=FTS_PC_BIND_SCHEMA_VERSION ||
         binding_id==0 || cycle_id==0 || action_id==0 ||
         result_id==0 || deal_ticket==0 || order_ticket==0 ||
         position_ticket==0 || managed_position_id==0 ||
         lifecycle_id==0 || persistence_record_id==0 ||
         target_index<0 || target_index>=FTS_MAX_POSITION_PARTIAL_EXITS ||
         target_number!=target_index+1 ||
         requested_close_volume<=0.0 ||
         confirmed_close_volume<=0.0 ||
         volume_before<=0.0 || volume_after<0.0 ||
         target_planned_volume<=0.0 ||
         target_completed_volume_before<0.0 ||
         target_completed_volume_after<=0.0 ||
         deal_price<=0.0 || confirmation_time<=0 ||
         StringLen(persistence_fingerprint)==0)
        {
         validation_error="Partial-close binding receipt identity or values are invalid.";
         return(false);
        }

      if(!position_updated || !persistence_committed ||
         !lifecycle_updated || recovery_required ||
         broker_operation_performed || trading_authority_enabled)
        {
         validation_error="Partial-close binding receipt commit state is inconsistent.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSPartialCloseBindResult
  {
   int schema_version;
   ulong operation_id;
   ulong cycle_id;
   ulong binding_id;
   ENUM_FTS_PC_BIND_STATE state;
   ENUM_FTS_PC_BIND_ISSUE issue;
   datetime operation_time;

   bool accepted;
   bool transaction_bound;
   bool target_completed;
   bool position_updated;
   bool persistence_committed;
   bool lifecycle_updated;
   bool partial_commit;
   bool recovery_required;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool valid;

   string message;
   string error_message;

   SFTSPartialCloseBindingReceipt receipt;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_PC_BIND_SCHEMA_VERSION;
      operation_id=0;
      cycle_id=0;
      binding_id=0;
      state=FTS_PC_BIND_STATE_CREATED;
      issue=FTS_PC_BIND_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      transaction_bound=false;
      target_completed=false;
      position_updated=false;
      persistence_committed=false;
      lifecycle_updated=false;
      partial_commit=false;
      recovery_required=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      valid=false;
      message="";
      error_message="";
      receipt.Reset();
      operation_result.Reset();
     }

   bool IsBound() const
     {
      return(valid && accepted && transaction_bound &&
             position_updated && persistence_committed &&
             lifecycle_updated && !partial_commit &&
             !recovery_required && !broker_operation_performed &&
             !trading_authority_enabled &&
             state==FTS_PC_BIND_STATE_BOUND &&
             issue==FTS_PC_BIND_ISSUE_NONE);
     }
  };

class CFTSPartialCloseTransactionBindingCoordinator
  {
private:
   SFTSPartialCloseBindPolicy m_policy;
   CFTSTradePlanPersistenceRepository *m_persistence;
   CFTSTradeLifecycleRegistrationCoordinator *m_lifecycle_registry;

   ENUM_FTS_PC_BIND_STATE m_state;
   ulong m_cycle_id;
   ulong m_next_operation_id;
   ulong m_next_binding_id;
   ulong m_processed_deal_tickets[];

   bool m_configured;
   bool m_cycle_active;
   bool m_invalidated;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0) m_next_operation_id=1;
      const ulong value=m_next_operation_id++;
      if(m_next_operation_id==0) m_next_operation_id=1;
      return(value);
     }

   ulong NextBindingId()
     {
      if(m_next_binding_id==0) m_next_binding_id=1;
      const ulong value=m_next_binding_id++;
      if(m_next_binding_id==0) m_next_binding_id=1;
      return(value);
     }

   bool DealAlreadyProcessed(const ulong deal_ticket) const
     {
      for(int i=0;i<ArraySize(m_processed_deal_tickets);i++)
         if(m_processed_deal_tickets[i]==deal_ticket) return(true);
      return(false);
     }

   bool AppendDeal(const ulong deal_ticket)
     {
      const int size=ArraySize(m_processed_deal_tickets)+1;
      if(ArrayResize(m_processed_deal_tickets,size)!=size) return(false);
      m_processed_deal_tickets[size-1]=deal_ticket;
      return(true);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_PC_BIND_ISSUE issue,
                       const datetime operation_time,
                       const string message,
                       SFTSOperationResult &operation_result,
                       string &error_message)
     {
      operation_result.Reset();
      error_message="";
      string local_error="";

      if(success)
        {
         const bool built=FTSBuildCoreCommittedResult(
            operation_id,m_cycle_id,0,m_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,0,message,operation_result,local_error);
         if(!built) error_message=local_error;
         return(built);
        }

      const bool built=FTSBuildSafetyRejectionResult(
         operation_id,m_cycle_id,0,m_cycle_id,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         operation_time,0,(int)issue,
         "partial_close_transaction_binding",
         message,operation_result,local_error);

      if(!built) error_message=local_error;
      return(built);
     }

   bool Reject(const datetime operation_time,
               const ENUM_FTS_PC_BIND_ISSUE issue,
               const string message,
               SFTSPartialCloseBindResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_PC_BIND_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.cycle_id=(m_cycle_id==0 ? 1 : m_cycle_id);
      result.state=FTS_PC_BIND_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time>0 ? operation_time : TimeLocal());
      result.message=message;
      result.error_message=FTSPartialCloseBindIssueToString(issue);

      if(!BuildOperation(result.operation_id,false,issue,
                         result.operation_time,message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool PartialCommit(const datetime operation_time,
                      const ENUM_FTS_PC_BIND_ISSUE issue,
                      const string message,
                      SFTSPartialCloseBindResult &result,
                      string &error_message)
     {
      m_state=FTS_PC_BIND_STATE_PARTIAL_COMMIT;
      result.state=FTS_PC_BIND_STATE_PARTIAL_COMMIT;
      result.issue=issue;
      result.operation_time=operation_time;
      result.accepted=false;
      result.partial_commit=true;
      result.recovery_required=m_policy.require_recovery_on_partial_commit;
      result.message=message;
      result.error_message=FTSPartialCloseBindIssueToString(issue);

      if(!BuildOperation(result.operation_id,false,issue,
                         operation_time,message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool ClosingDirectionValid(const ENUM_FTS_POSITION_DIRECTION position_direction,
                              const ENUM_DEAL_TYPE deal_type) const
     {
      if(position_direction==FTS_POSITION_DIRECTION_BUY)
         return(deal_type==DEAL_TYPE_SELL);

      if(position_direction==FTS_POSITION_DIRECTION_SELL)
         return(deal_type==DEAL_TYPE_BUY);

      return(false);
     }

public:
   CFTSPartialCloseTransactionBindingCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_persistence=NULL;
      m_lifecycle_registry=NULL;
      m_state=FTS_PC_BIND_STATE_CREATED;
      m_cycle_id=0;
      m_next_operation_id=1;
      m_next_binding_id=1;
      ArrayResize(m_processed_deal_tickets,0);
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
     }

   bool Configure(
      CFTSTradePlanPersistenceRepository *persistence_repository,
      CFTSTradeLifecycleRegistrationCoordinator *lifecycle_registry,
      const SFTSPartialCloseBindPolicy &policy,
      string &error_message)
     {
      error_message="";
      string validation_error="";

      if(!policy.Validate(validation_error))
        {
         m_state=FTS_PC_BIND_STATE_FAILED;
         error_message=validation_error;
         return(false);
        }

      if(persistence_repository==NULL || lifecycle_registry==NULL)
        {
         m_state=FTS_PC_BIND_STATE_FAILED;
         error_message="Partial-close coordinator received a null dependency.";
         return(false);
        }

      m_policy=policy;
      m_persistence=persistence_repository;
      m_lifecycle_registry=lifecycle_registry;
      m_configured=true;
      m_state=FTS_PC_BIND_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong cycle_id,
                   const datetime cycle_start_time,
                   SFTSPartialCloseBindResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(cycle_start_time,
                       FTS_PC_BIND_ISSUE_NOT_CONFIGURED,
                       "Partial-close coordinator is not configured.",
                       result,error_message));

      if(cycle_id==0 || cycle_start_time<=0)
         return(Reject(cycle_start_time,
                       FTS_PC_BIND_ISSUE_INVALID_CYCLE,
                       "Partial-close cycle identity is invalid.",
                       result,error_message));

      m_cycle_id=cycle_id;
      m_cycle_active=true;
      m_invalidated=false;
      m_state=FTS_PC_BIND_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_PC_BIND_STATE_CYCLE_ACTIVE;
      result.issue=FTS_PC_BIND_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.message="Partial-close transaction-binding cycle started.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         cycle_start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool BindConfirmedPartialClose(
      SFTSManagedPosition &managed_position,
      SFTSPersistedTradePlanRecord &persisted_record,
      SFTSTradeLifecycle &lifecycle,
      SFTSPositionActionIntent &action_intent,
      SFTSPositionActionRequest &action_request,
      SFTSPositionActionResult &action_result,
      const SFTSPartialCloseDealEvidence &deal_evidence,
      const double broker_volume_after,
      const datetime broker_confirmation_time,
      SFTSPartialCloseBindResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_NOT_CONFIGURED,
                       "Partial-close coordinator is not configured.",
                       result,error_message));

      if(!m_cycle_active || m_invalidated)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_STATE,
                       "No active partial-close binding cycle exists.",
                       result,error_message));

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.operation_time=broker_confirmation_time;

      string validation_error="";

      if(!FTSValidatePositionActionIntent(action_intent,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_INTENT,
                       "Partial-close intent is invalid: "+validation_error,
                       result,error_message));

      if(!FTSValidatePositionActionRequest(action_request,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_REQUEST,
                       "Partial-close request is invalid: "+validation_error,
                       result,error_message));

      if(!FTSValidatePositionActionResult(action_result,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_RESULT,
                       "Partial-close result is invalid: "+validation_error,
                       result,error_message));

      if(action_intent.action_type!=FTS_POSITION_ACTION_PARTIAL_CLOSE ||
         action_request.action_type!=FTS_POSITION_ACTION_PARTIAL_CLOSE ||
         action_result.action_type!=FTS_POSITION_ACTION_PARTIAL_CLOSE)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_ACTION_TYPE_MISMATCH,
                       "Action contracts are not partial-close actions.",
                       result,error_message));

      if(!action_result.successful || !action_result.broker_accepted ||
         !action_result.exposure_reduced)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_BROKER_NOT_CONFIRMED,
                       "Action result does not prove broker-confirmed exposure reduction.",
                       result,error_message));

      if(!deal_evidence.Validate(validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_DEAL,
                       "Closing deal evidence is invalid: "+validation_error,
                       result,error_message));

      SFTSManagedPosition position_copy=managed_position;
      if(!FTSValidateManagedPosition(position_copy,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_POSITION,
                       "Managed position is invalid: "+validation_error,
                       result,error_message));

      if(!persisted_record.Validate(validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_RECORD,
                       "Persisted record is invalid: "+validation_error,
                       result,error_message));

      CFTSTradePlanPersistenceBuilder persistence_builder;
      if(!persistence_builder.VerifyFingerprint(
            persisted_record,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_RECORD,
                       "Persisted fingerprint is invalid: "+validation_error,
                       result,error_message));

      if(!FTSValidateTradeLifecycle(lifecycle,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_LIFECYCLE,
                       "Trade Lifecycle is invalid: "+validation_error,
                       result,error_message));

      if(action_intent.action_id!=action_request.action_id ||
         action_intent.action_id!=action_result.action_id ||
         action_intent.managed_position_id!=managed_position.managed_position_id ||
         action_request.managed_position_id!=managed_position.managed_position_id ||
         action_result.managed_position_id!=managed_position.managed_position_id ||
         lifecycle.managed_position_id!=managed_position.managed_position_id ||
         action_intent.position_ticket!=managed_position.position_ticket ||
         action_request.position_ticket!=managed_position.position_ticket ||
         action_result.position_ticket!=managed_position.position_ticket ||
         deal_evidence.position_ticket!=managed_position.position_ticket ||
         persisted_record.position_ticket!=managed_position.position_ticket ||
         lifecycle.position_ticket!=managed_position.position_ticket)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_IDENTITY_MISMATCH,
                       "Partial-close position provenance differs across contracts.",
                       result,error_message));

      if(action_intent.symbol!=managed_position.symbol ||
         deal_evidence.symbol!=managed_position.symbol ||
         persisted_record.symbol!=managed_position.symbol ||
         lifecycle.symbol!=managed_position.symbol)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_SYMBOL_MISMATCH,
                       "Partial-close symbols differ across contracts.",
                       result,error_message));

      if(!ClosingDirectionValid(managed_position.direction,
                                deal_evidence.deal_type))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_DEAL_DIRECTION_INVALID,
                       "Closing deal direction does not offset the managed position.",
                       result,error_message));

      const int target_index=action_intent.partial_exit_index;

      if(target_index<0 ||
         target_index>=FTS_MAX_POSITION_PARTIAL_EXITS ||
         persisted_record.targets[target_index].target_number!=target_index+1)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_TARGET_INDEX_INVALID,
                       "Partial-close target index is invalid.",
                       result,error_message));

      SFTSPersistedTargetState target_before=
         persisted_record.targets[target_index];

      if(!target_before.enabled ||
         target_before.state==FTS_PERSISTED_TARGET_STATE_DISABLED ||
         target_before.state==FTS_PERSISTED_TARGET_STATE_CANCELLED ||
         target_before.state==FTS_PERSISTED_TARGET_STATE_COMPLETED)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_TARGET_STATE_INVALID,
                       "Target state does not permit another close transaction.",
                       result,error_message));

      if(DealAlreadyProcessed(deal_evidence.deal_ticket))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_DUPLICATE_DEAL,
                       "Closing deal ticket was already processed.",
                       result,error_message));

      const double requested_volume=action_request.normalized_close_volume;
      const double confirmed_volume=deal_evidence.deal_volume;
      const double target_remaining=
         target_before.planned_volume-target_before.completed_volume;

      if(requested_volume<=0.0 || confirmed_volume<=0.0 ||
         broker_volume_after<0.0 ||
         confirmed_volume>requested_volume+m_policy.volume_tolerance ||
         confirmed_volume>managed_position.current_volume+
            m_policy.volume_tolerance ||
         confirmed_volume>persisted_record.current_volume+
            m_policy.volume_tolerance ||
         confirmed_volume>target_remaining+m_policy.volume_tolerance)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_VOLUME_INVALID,
                       "Confirmed close volume exceeds request, live volume, or target remainder.",
                       result,error_message));

      if(MathAbs(action_result.executed_close_volume-confirmed_volume)>
            m_policy.volume_tolerance)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_VOLUME_INVALID,
                       "Action-result volume differs from confirmed deal volume.",
                       result,error_message));

      const double expected_after=
         managed_position.current_volume-confirmed_volume;

      if(MathAbs(expected_after-broker_volume_after)>
            m_policy.volume_tolerance ||
         MathAbs(action_result.volume_after-broker_volume_after)>
            m_policy.volume_tolerance)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_RESIDUAL_VOLUME_MISMATCH,
                       "Post-deal broker volume does not conserve confirmed transaction volume.",
                       result,error_message));

      if(broker_confirmation_time<=0 ||
         broker_confirmation_time<deal_evidence.deal_time ||
         (ulong)(broker_confirmation_time-deal_evidence.deal_time)>
            (ulong)m_policy.maximum_confirmation_age_seconds)
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_STALE_CONFIRMATION,
                       "Closing-deal confirmation is stale or invalid.",
                       result,error_message));

      m_state=FTS_PC_BIND_STATE_VALIDATED;

      SFTSManagedPosition updated_position=managed_position;
      SFTSPersistedTradePlanRecord updated_record=persisted_record;
      SFTSTradeLifecycle updated_lifecycle=lifecycle;

      SFTSPositionPartialExitRuntime runtime=
         updated_position.partial_exits[target_index];

      const double completed_after=
         target_before.completed_volume+confirmed_volume;

      const bool target_completed=
         completed_after>=target_before.planned_volume-
                         m_policy.volume_tolerance;

      runtime.requested_close_volume=requested_volume;
      runtime.executed_close_volume=completed_after;
      runtime.request_time=action_result.request_time;
      runtime.completion_time=broker_confirmation_time;
      runtime.triggered=true;
      runtime.applied=true;
      runtime.state=target_completed ?
         FTS_PARTIAL_EXIT_COMPLETED :
         FTS_PARTIAL_EXIT_APPLIED;
      runtime.valid=true;
      runtime.error_message="";

      updated_position.partial_exits[target_index]=runtime;
      updated_position.current_volume=broker_volume_after;
      updated_position.realized_closed_volume+=confirmed_volume;
      updated_position.last_action_time=broker_confirmation_time;
      updated_position.last_refresh_time=broker_confirmation_time;
      updated_position.state=broker_volume_after>
         m_policy.volume_tolerance ?
         FTS_MANAGED_POSITION_PARTIALLY_CLOSED :
         FTS_MANAGED_POSITION_CLOSE_PENDING;
      updated_position.active=
         broker_volume_after>m_policy.volume_tolerance;
      updated_position.summary=StringFormat(
         "TP%d deal %I64u confirmed; closed %.8f, remaining %.8f.",
         target_index+1,deal_evidence.deal_ticket,
         confirmed_volume,broker_volume_after);
      updated_position.valid=true;

      if(!FTSValidateManagedPosition(updated_position,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_POSITION,
                       "Updated managed position is invalid: "+validation_error,
                       result,error_message));

      SFTSPersistedTargetState updated_target=target_before;
      updated_target.completed_volume=completed_after;
      updated_target.state=target_completed ?
         FTS_PERSISTED_TARGET_STATE_COMPLETED :
         FTS_PERSISTED_TARGET_STATE_PARTIALLY_COMPLETED;

      if(updated_target.first_completion_time<=0)
         updated_target.first_completion_time=broker_confirmation_time;

      if(updated_target.first_deal_ticket==0)
         updated_target.first_deal_ticket=deal_evidence.deal_ticket;

      updated_target.last_deal_ticket=deal_evidence.deal_ticket;
      updated_target.completion_time=target_completed ?
         broker_confirmation_time : 0;
      updated_target.valid=true;
      updated_record.targets[target_index]=updated_target;

      updated_record.current_volume=broker_volume_after;
      updated_record.total_closed_volume+=confirmed_volume;
      updated_record.partially_closed=
         broker_volume_after>m_policy.volume_tolerance;
      updated_record.fully_closed=
         broker_volume_after<=m_policy.volume_tolerance;
      updated_record.last_management_time=broker_confirmation_time;
      updated_record.last_action=StringFormat(
         "TP%d partial-close deal %I64u confirmed at %.10f for %.8f volume.",
         target_index+1,deal_evidence.deal_ticket,
         deal_evidence.deal_price,confirmed_volume);
      updated_record.last_error="";
      updated_record.reconciliation_required=false;

      if(updated_record.fully_closed)
        {
         // The persistence contract has no CLOSE_PENDING state. Once the
         // confirmed broker deal reduces residual volume to zero, durable
         // closure evidence must be recorded immediately.
         updated_record.partially_closed=false;
         updated_record.state=FTS_PERSISTED_PLAN_STATE_CLOSED;
         updated_record.closing_deal_ticket=deal_evidence.deal_ticket;
         updated_record.close_time=broker_confirmation_time;
        }
      else if(updated_record.total_closed_volume>
              m_policy.volume_tolerance)
        {
         updated_record.partially_closed=true;
         updated_record.state=FTS_PERSISTED_PLAN_STATE_PARTIALLY_CLOSED;
        }
      else
        {
         updated_record.partially_closed=false;
         updated_record.state=FTS_PERSISTED_PLAN_STATE_POSITION_OPEN;
        }

      if(!persistence_builder.RefreshFingerprint(
            updated_record,broker_confirmation_time,
            updated_record.last_action,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_RECORD,
                       "Updated persisted record is invalid: "+validation_error,
                       result,error_message));

      updated_lifecycle.previous_state=updated_lifecycle.state;
      updated_lifecycle.state=broker_volume_after>
         m_policy.volume_tolerance ?
         FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED :
         FTS_TRADE_LIFECYCLE_CLOSE_PENDING;
      updated_lifecycle.latest_transition_reason=
         FTS_TRADE_LIFECYCLE_REASON_PARTIAL_EXIT;
      updated_lifecycle.current_volume=broker_volume_after;
      updated_lifecycle.closed_volume+=confirmed_volume;
      updated_lifecycle.realized_profit+=deal_evidence.deal_profit;
      updated_lifecycle.realized_commission+=deal_evidence.deal_commission;
      updated_lifecycle.realized_swap+=deal_evidence.deal_swap;
      updated_lifecycle.closing_order_ticket=deal_evidence.order_ticket;
      updated_lifecycle.closing_deal_ticket=deal_evidence.deal_ticket;
      updated_lifecycle.close_price=deal_evidence.deal_price;
      updated_lifecycle.latest_transition_time=broker_confirmation_time;
      updated_lifecycle.latest_broker_sync_time=broker_confirmation_time;
      updated_lifecycle.transition_count++;
      updated_lifecycle.event_count++;
      updated_lifecycle.broker_state_confirmed=true;
      updated_lifecycle.reconciliation_required=false;
      updated_lifecycle.active=
         broker_volume_after>m_policy.volume_tolerance;
      updated_lifecycle.closed=false;
      updated_lifecycle.summary=updated_record.last_action;
      updated_lifecycle.valid=true;

      if(!FTSValidateTradeLifecycle(updated_lifecycle,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_PC_BIND_ISSUE_INVALID_LIFECYCLE,
                       "Updated Lifecycle is invalid: "+validation_error,
                       result,error_message));

      result.receipt.Reset();
      result.receipt.binding_id=NextBindingId();
      result.receipt.cycle_id=m_cycle_id;
      result.receipt.action_id=action_intent.action_id;
      result.receipt.result_id=action_result.result_id;
      result.receipt.deal_ticket=deal_evidence.deal_ticket;
      result.receipt.order_ticket=deal_evidence.order_ticket;
      result.receipt.position_ticket=managed_position.position_ticket;
      result.receipt.managed_position_id=managed_position.managed_position_id;
      result.receipt.lifecycle_id=lifecycle.lifecycle_id;
      result.receipt.persistence_record_id=
         persisted_record.persistence_record_id;
      result.receipt.target_index=target_index;
      result.receipt.target_number=target_index+1;
      result.receipt.requested_close_volume=requested_volume;
      result.receipt.confirmed_close_volume=confirmed_volume;
      result.receipt.volume_before=managed_position.current_volume;
      result.receipt.volume_after=broker_volume_after;
      result.receipt.target_planned_volume=target_before.planned_volume;
      result.receipt.target_completed_volume_before=
         target_before.completed_volume;
      result.receipt.target_completed_volume_after=completed_after;
      result.receipt.deal_price=deal_evidence.deal_price;
      result.receipt.realized_profit=deal_evidence.deal_profit;
      result.receipt.commission=deal_evidence.deal_commission;
      result.receipt.swap=deal_evidence.deal_swap;
      result.receipt.confirmation_time=broker_confirmation_time;
      result.receipt.target_state_after=updated_target.state;
      result.receipt.runtime_state_after=runtime.state;
      result.receipt.target_completed=target_completed;
      result.receipt.persistence_fingerprint=
         updated_record.persistence_fingerprint;

      result.receipt.lifecycle_event.Reset();
      result.receipt.lifecycle_event.event_id=deal_evidence.deal_ticket;
      result.receipt.lifecycle_event.lifecycle_id=lifecycle.lifecycle_id;
      result.receipt.lifecycle_event.managed_position_id=
         managed_position.managed_position_id;
      result.receipt.lifecycle_event.position_ticket=
         managed_position.position_ticket;
      result.receipt.lifecycle_event.event_type=
         FTS_TRADE_LIFECYCLE_EVENT_PARTIAL_CLOSE_APPLIED;
      result.receipt.lifecycle_event.state_before=lifecycle.state;
      result.receipt.lifecycle_event.state_after=updated_lifecycle.state;
      result.receipt.lifecycle_event.reason=
         FTS_TRADE_LIFECYCLE_REASON_PARTIAL_EXIT;
      result.receipt.lifecycle_event.close_class=
         FTS_TRADE_LIFECYCLE_CLOSE_NONE;
      result.receipt.lifecycle_event.volume_before=
         managed_position.current_volume;
      result.receipt.lifecycle_event.volume_after=broker_volume_after;
      result.receipt.lifecycle_event.event_price=deal_evidence.deal_price;
      result.receipt.lifecycle_event.event_time=broker_confirmation_time;
      result.receipt.lifecycle_event.sequence_number=
         updated_lifecycle.event_count;
      result.receipt.lifecycle_event.broker_confirmed=true;
      result.receipt.lifecycle_event.duplicate_checked=true;
      result.receipt.lifecycle_event.recovery_event=false;
      result.receipt.lifecycle_event.reconciliation_event=false;
      result.receipt.lifecycle_event.immutable=true;
      result.receipt.lifecycle_event.valid=true;
      result.receipt.lifecycle_event.description=StringFormat(
         "TP%d close confirmed by broker deal %I64u.",
         target_index+1,deal_evidence.deal_ticket);
      result.receipt.lifecycle_event.audit_summary=
         updated_record.last_action;

      if(!m_persistence.Save(updated_record,validation_error))
        {
         result.binding_id=result.receipt.binding_id;
         return(PartialCommit(
            broker_confirmation_time,
            FTS_PC_BIND_ISSUE_PERSISTENCE_FAILED,
            "Broker deal exists, but persistence commit failed: "+
            validation_error,result,error_message));
        }

      result.persistence_committed=true;
      result.receipt.persistence_committed=true;
      m_state=FTS_PC_BIND_STATE_PERSISTED;

      if(!m_lifecycle_registry.UpdateLifecycle(
            updated_lifecycle,validation_error))
        {
         result.binding_id=result.receipt.binding_id;
         result.receipt.recovery_required=true;
         return(PartialCommit(
            broker_confirmation_time,
            FTS_PC_BIND_ISSUE_LIFECYCLE_FAILED,
            "Persistence committed, but Lifecycle update failed: "+
            validation_error,result,error_message));
        }

      result.lifecycle_updated=true;
      result.receipt.lifecycle_updated=true;
      m_state=FTS_PC_BIND_STATE_LIFECYCLE_UPDATED;

      managed_position=updated_position;
      persisted_record=updated_record;
      lifecycle=updated_lifecycle;
      result.position_updated=true;
      result.receipt.position_updated=true;

      if(!AppendDeal(deal_evidence.deal_ticket))
        {
         result.binding_id=result.receipt.binding_id;
         result.receipt.recovery_required=true;
         return(PartialCommit(
            broker_confirmation_time,
            FTS_PC_BIND_ISSUE_INTERNAL_FAILURE,
            "Transaction committed, but processed-deal registry update failed.",
            result,error_message));
        }

      result.receipt.recovery_required=false;
      result.receipt.broker_operation_performed=false;
      result.receipt.trading_authority_enabled=false;
      result.receipt.valid=true;
      result.receipt.message=
         target_completed ?
         "Broker deal confirmed and TP target marked completed." :
         "Broker deal confirmed and TP target marked partially completed.";

      if(!result.receipt.Validate(validation_error))
         return(PartialCommit(
            broker_confirmation_time,
            FTS_PC_BIND_ISSUE_INTERNAL_FAILURE,
            "Committed partial-close receipt is invalid: "+
            validation_error,result,error_message));

      m_state=FTS_PC_BIND_STATE_BOUND;
      result.binding_id=result.receipt.binding_id;
      result.state=FTS_PC_BIND_STATE_BOUND;
      result.issue=FTS_PC_BIND_ISSUE_NONE;
      result.accepted=true;
      result.transaction_bound=true;
      result.target_completed=target_completed;
      result.position_updated=true;
      result.persistence_committed=true;
      result.lifecycle_updated=true;
      result.partial_commit=false;
      result.recovery_required=false;
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;
      result.message=result.receipt.message;

      if(!BuildOperation(result.operation_id,true,result.issue,
                         broker_confirmation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool InvalidateCycle(const ulong cycle_id,
                        const datetime invalidation_time,
                        const string reason,
                        SFTSPartialCloseBindResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";

      if(cycle_id==0 || cycle_id!=m_cycle_id)
         return(Reject(invalidation_time,
                       FTS_PC_BIND_ISSUE_STALE_CYCLE,
                       "Invalidation references another partial-close cycle.",
                       result,error_message));

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_PC_BIND_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_PC_BIND_STATE_INVALIDATED;
      result.issue=FTS_PC_BIND_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.recovery_required=true;
      result.message=reason;
      if(StringLen(result.message)==0)
         result.message="Partial-close transaction-binding cycle invalidated.";

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool IsCycleActive() const { return(m_cycle_active && !m_invalidated); }
   ENUM_FTS_PC_BIND_STATE State() const { return(m_state); }
  };

#endif // FTS_PARTIAL_CLOSE_TRANSACTION_BINDING_COORDINATOR_MQH
