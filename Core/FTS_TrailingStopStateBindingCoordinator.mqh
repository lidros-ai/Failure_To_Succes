//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_TrailingStopStateBindingCoordinator.mqh             |
//| Purpose: Bind a broker-confirmed trailing Stop Loss into         |
//|          Position Management, persistence, and Trade Lifecycle.  |
//| Safety:  No broker operation and no trading authority.           |
//+------------------------------------------------------------------+
#ifndef FTS_TRAILING_STOP_STATE_BINDING_COORDINATOR_MQH
#define FTS_TRAILING_STOP_STATE_BINDING_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_TradePlanPersistence.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>
#include <Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh>

#define FTS_TS_BIND_SCHEMA_VERSION 26054
#define FTS_TS_BIND_PRICE_EPSILON  0.00000001
#define FTS_TS_BIND_MAX_TEXT       256

enum ENUM_FTS_TS_BIND_STATE
  {
   FTS_TS_BIND_STATE_CREATED=0,
   FTS_TS_BIND_STATE_CONFIGURED,
   FTS_TS_BIND_STATE_CYCLE_ACTIVE,
   FTS_TS_BIND_STATE_VALIDATED,
   FTS_TS_BIND_STATE_PERSISTED,
   FTS_TS_BIND_STATE_LIFECYCLE_UPDATED,
   FTS_TS_BIND_STATE_BOUND,
   FTS_TS_BIND_STATE_PARTIAL_COMMIT,
   FTS_TS_BIND_STATE_INVALIDATED,
   FTS_TS_BIND_STATE_REJECTED,
   FTS_TS_BIND_STATE_FAILED
  };

enum ENUM_FTS_TS_BIND_ISSUE
  {
   FTS_TS_BIND_ISSUE_NONE=0,
   FTS_TS_BIND_ISSUE_NOT_CONFIGURED,
   FTS_TS_BIND_ISSUE_INVALID_POLICY,
   FTS_TS_BIND_ISSUE_INVALID_STATE,
   FTS_TS_BIND_ISSUE_INVALID_CYCLE,
   FTS_TS_BIND_ISSUE_STALE_CYCLE,
   FTS_TS_BIND_ISSUE_INVALID_INTENT,
   FTS_TS_BIND_ISSUE_INVALID_REQUEST,
   FTS_TS_BIND_ISSUE_INVALID_RESULT,
   FTS_TS_BIND_ISSUE_ACTION_TYPE_MISMATCH,
   FTS_TS_BIND_ISSUE_BROKER_NOT_CONFIRMED,
   FTS_TS_BIND_ISSUE_INVALID_POSITION,
   FTS_TS_BIND_ISSUE_INVALID_RECORD,
   FTS_TS_BIND_ISSUE_INVALID_LIFECYCLE,
   FTS_TS_BIND_ISSUE_IDENTITY_MISMATCH,
   FTS_TS_BIND_ISSUE_SYMBOL_MISMATCH,
   FTS_TS_BIND_ISSUE_DIRECTION_MISMATCH,
   FTS_TS_BIND_ISSUE_STOP_MISMATCH,
   FTS_TS_BIND_ISSUE_PROTECTION_NOT_IMPROVED,
   FTS_TS_BIND_ISSUE_MARKET_CROSS,
   FTS_TS_BIND_ISSUE_STALE_CONFIRMATION,
   FTS_TS_BIND_ISSUE_DUPLICATE_BIND,
   FTS_TS_BIND_ISSUE_CONFLICTING_DUPLICATE,
   FTS_TS_BIND_ISSUE_PERSISTENCE_FAILED,
   FTS_TS_BIND_ISSUE_LIFECYCLE_FAILED,
   FTS_TS_BIND_ISSUE_PARTIAL_COMMIT,
   FTS_TS_BIND_ISSUE_EXPLICIT_INVALIDATION,
   FTS_TS_BIND_ISSUE_INTERNAL_FAILURE
  };

string FTSTrailingBindStateToString(const ENUM_FTS_TS_BIND_STATE state)
  {
   switch(state)
     {
      case FTS_TS_BIND_STATE_CREATED:           return("CREATED");
      case FTS_TS_BIND_STATE_CONFIGURED:        return("CONFIGURED");
      case FTS_TS_BIND_STATE_CYCLE_ACTIVE:      return("CYCLE_ACTIVE");
      case FTS_TS_BIND_STATE_VALIDATED:         return("VALIDATED");
      case FTS_TS_BIND_STATE_PERSISTED:         return("PERSISTED");
      case FTS_TS_BIND_STATE_LIFECYCLE_UPDATED: return("LIFECYCLE_UPDATED");
      case FTS_TS_BIND_STATE_BOUND:             return("BOUND");
      case FTS_TS_BIND_STATE_PARTIAL_COMMIT:    return("PARTIAL_COMMIT");
      case FTS_TS_BIND_STATE_INVALIDATED:       return("INVALIDATED");
      case FTS_TS_BIND_STATE_REJECTED:          return("REJECTED");
      case FTS_TS_BIND_STATE_FAILED:            return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSTrailingBindIssueToString(const ENUM_FTS_TS_BIND_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_TS_BIND_ISSUE_NONE:                    return("NONE");
      case FTS_TS_BIND_ISSUE_NOT_CONFIGURED:          return("NOT_CONFIGURED");
      case FTS_TS_BIND_ISSUE_INVALID_POLICY:          return("INVALID_POLICY");
      case FTS_TS_BIND_ISSUE_INVALID_STATE:           return("INVALID_STATE");
      case FTS_TS_BIND_ISSUE_INVALID_CYCLE:           return("INVALID_CYCLE");
      case FTS_TS_BIND_ISSUE_STALE_CYCLE:             return("STALE_CYCLE");
      case FTS_TS_BIND_ISSUE_INVALID_INTENT:          return("INVALID_INTENT");
      case FTS_TS_BIND_ISSUE_INVALID_REQUEST:         return("INVALID_REQUEST");
      case FTS_TS_BIND_ISSUE_INVALID_RESULT:          return("INVALID_RESULT");
      case FTS_TS_BIND_ISSUE_ACTION_TYPE_MISMATCH:    return("ACTION_TYPE_MISMATCH");
      case FTS_TS_BIND_ISSUE_BROKER_NOT_CONFIRMED:    return("BROKER_NOT_CONFIRMED");
      case FTS_TS_BIND_ISSUE_INVALID_POSITION:        return("INVALID_POSITION");
      case FTS_TS_BIND_ISSUE_INVALID_RECORD:          return("INVALID_RECORD");
      case FTS_TS_BIND_ISSUE_INVALID_LIFECYCLE:       return("INVALID_LIFECYCLE");
      case FTS_TS_BIND_ISSUE_IDENTITY_MISMATCH:       return("IDENTITY_MISMATCH");
      case FTS_TS_BIND_ISSUE_SYMBOL_MISMATCH:         return("SYMBOL_MISMATCH");
      case FTS_TS_BIND_ISSUE_DIRECTION_MISMATCH:      return("DIRECTION_MISMATCH");
      case FTS_TS_BIND_ISSUE_STOP_MISMATCH:           return("STOP_MISMATCH");
      case FTS_TS_BIND_ISSUE_PROTECTION_NOT_IMPROVED: return("PROTECTION_NOT_IMPROVED");
      case FTS_TS_BIND_ISSUE_MARKET_CROSS:            return("MARKET_CROSS");
      case FTS_TS_BIND_ISSUE_STALE_CONFIRMATION:      return("STALE_CONFIRMATION");
      case FTS_TS_BIND_ISSUE_DUPLICATE_BIND:          return("DUPLICATE_BIND");
      case FTS_TS_BIND_ISSUE_CONFLICTING_DUPLICATE:   return("CONFLICTING_DUPLICATE");
      case FTS_TS_BIND_ISSUE_PERSISTENCE_FAILED:      return("PERSISTENCE_FAILED");
      case FTS_TS_BIND_ISSUE_LIFECYCLE_FAILED:        return("LIFECYCLE_FAILED");
      case FTS_TS_BIND_ISSUE_PARTIAL_COMMIT:          return("PARTIAL_COMMIT");
      case FTS_TS_BIND_ISSUE_EXPLICIT_INVALIDATION:   return("EXPLICIT_INVALIDATION");
      case FTS_TS_BIND_ISSUE_INTERNAL_FAILURE:        return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

struct SFTSTrailingBindPolicy
  {
   double price_tolerance;
   uint maximum_confirmation_age_seconds;

   bool require_valid_action_contracts;
   bool require_broker_acceptance;
   bool require_protection_improvement;
   bool require_broker_stop_confirmation;
   bool require_exact_identity;
   bool require_persistence_commit;
   bool require_lifecycle_update;
   bool reject_conflicting_duplicate;
   bool require_recovery_on_partial_commit;
   bool valid;

   void Reset()
     {
      price_tolerance=FTS_TS_BIND_PRICE_EPSILON;
      maximum_confirmation_age_seconds=30;
      require_valid_action_contracts=true;
      require_broker_acceptance=true;
      require_protection_improvement=true;
      require_broker_stop_confirmation=true;
      require_exact_identity=true;
      require_persistence_commit=true;
      require_lifecycle_update=true;
      reject_conflicting_duplicate=true;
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
         validation_error="Trailing-stop binding policy is not marked valid.";
         return(false);
        }

      if(!MathIsValidNumber(price_tolerance) ||
         price_tolerance<0.0 ||
         maximum_confirmation_age_seconds==0)
        {
         validation_error="Trailing-stop binding policy values are invalid.";
         return(false);
        }

      if(!require_valid_action_contracts ||
         !require_broker_acceptance ||
         !require_protection_improvement ||
         !require_broker_stop_confirmation ||
         !require_exact_identity ||
         !require_persistence_commit ||
         !require_lifecycle_update ||
         !reject_conflicting_duplicate ||
         !require_recovery_on_partial_commit)
        {
         validation_error="Trailing-stop binding policy weakens fail-closed controls.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSTrailingBindingReceipt
  {
   int schema_version;
   ulong binding_id;
   ulong cycle_id;
   ulong action_id;
   ulong action_result_id;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong persistence_record_id;
   ulong position_ticket;

   datetime confirmation_time;
   double previous_stop_loss;
   double requested_stop_loss;
   double applied_stop_loss;
   double broker_confirmed_stop_loss;
   double market_price;

   bool position_updated;
   bool persistence_committed;
   bool lifecycle_updated;
   bool idempotent_duplicate;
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
      schema_version=FTS_TS_BIND_SCHEMA_VERSION;
      binding_id=0;
      cycle_id=0;
      action_id=0;
      action_result_id=0;
      managed_position_id=0;
      lifecycle_id=0;
      persistence_record_id=0;
      position_ticket=0;
      confirmation_time=0;
      previous_stop_loss=0.0;
      requested_stop_loss=0.0;
      applied_stop_loss=0.0;
      broker_confirmed_stop_loss=0.0;
      market_price=0.0;
      position_updated=false;
      persistence_committed=false;
      lifecycle_updated=false;
      idempotent_duplicate=false;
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
         validation_error="Trailing-stop receipt is not marked valid.";
         return(false);
        }

      if(schema_version!=FTS_TS_BIND_SCHEMA_VERSION ||
         binding_id==0 || cycle_id==0 || action_id==0 ||
         action_result_id==0 || managed_position_id==0 ||
         lifecycle_id==0 || persistence_record_id==0 ||
         position_ticket==0 || confirmation_time<=0 ||
         previous_stop_loss<=0.0 ||
         requested_stop_loss<=0.0 ||
         applied_stop_loss<=0.0 ||
         broker_confirmed_stop_loss<=0.0 ||
         market_price<=0.0 ||
         StringLen(persistence_fingerprint)==0)
        {
         validation_error="Trailing-stop receipt identity or prices are invalid.";
         return(false);
        }

      if(!position_updated ||
         !persistence_committed ||
         !lifecycle_updated ||
         recovery_required ||
         broker_operation_performed ||
         trading_authority_enabled)
        {
         validation_error="Trailing-stop receipt commit state is inconsistent.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSTrailingBindResult
  {
   int schema_version;
   ulong operation_id;
   ulong cycle_id;
   ulong binding_id;
   ENUM_FTS_TS_BIND_STATE state;
   ENUM_FTS_TS_BIND_ISSUE issue;
   datetime operation_time;

   bool accepted;
   bool trailing_bound;
   bool position_updated;
   bool persistence_committed;
   bool lifecycle_updated;
   bool idempotent_duplicate;
   bool partial_commit;
   bool recovery_required;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool valid;

   string message;
   string error_message;

   SFTSTrailingBindingReceipt receipt;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_TS_BIND_SCHEMA_VERSION;
      operation_id=0;
      cycle_id=0;
      binding_id=0;
      state=FTS_TS_BIND_STATE_CREATED;
      issue=FTS_TS_BIND_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      trailing_bound=false;
      position_updated=false;
      persistence_committed=false;
      lifecycle_updated=false;
      idempotent_duplicate=false;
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
      return(valid && accepted && trailing_bound &&
             position_updated && persistence_committed &&
             lifecycle_updated && !partial_commit &&
             !recovery_required && !broker_operation_performed &&
             !trading_authority_enabled &&
             state==FTS_TS_BIND_STATE_BOUND &&
             issue==FTS_TS_BIND_ISSUE_NONE);
     }
  };

class CFTSTrailingStopStateBindingCoordinator
  {
private:
   SFTSTrailingBindPolicy m_policy;
   CFTSTradePlanPersistenceRepository *m_persistence;
   CFTSTradeLifecycleRegistrationCoordinator *m_lifecycle_registry;

   ENUM_FTS_TS_BIND_STATE m_state;
   ulong m_cycle_id;
   ulong m_next_operation_id;
   ulong m_next_binding_id;
   ulong m_bound_action_ids[];
   double m_bound_stop_losses[];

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

   int FindActionIndex(const ulong action_id) const
     {
      for(int i=0;i<ArraySize(m_bound_action_ids);i++)
         if(m_bound_action_ids[i]==action_id) return(i);
      return(-1);
     }

   bool AppendBinding(const ulong action_id,const double stop_loss)
     {
      int size=ArraySize(m_bound_action_ids)+1;
      if(ArrayResize(m_bound_action_ids,size)!=size) return(false);
      m_bound_action_ids[size-1]=action_id;

      size=ArraySize(m_bound_stop_losses)+1;
      if(ArrayResize(m_bound_stop_losses,size)!=size) return(false);
      m_bound_stop_losses[size-1]=stop_loss;
      return(true);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_TS_BIND_ISSUE issue,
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
         "trailing_state_binding",
         message,operation_result,local_error);

      if(!built) error_message=local_error;
      return(built);
     }

   bool Reject(const datetime operation_time,
               const ENUM_FTS_TS_BIND_ISSUE issue,
               const string message,
               SFTSTrailingBindResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_TS_BIND_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.cycle_id=(m_cycle_id==0 ? 1 : m_cycle_id);
      result.state=FTS_TS_BIND_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time>0 ? operation_time : TimeLocal());
      result.message=message;
      result.error_message=FTSTrailingBindIssueToString(issue);

      if(!BuildOperation(result.operation_id,false,issue,
                         result.operation_time,message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool PartialCommit(const datetime operation_time,
                      const ENUM_FTS_TS_BIND_ISSUE issue,
                      const string message,
                      SFTSTrailingBindResult &result,
                      string &error_message)
     {
      m_state=FTS_TS_BIND_STATE_PARTIAL_COMMIT;
      result.state=FTS_TS_BIND_STATE_PARTIAL_COMMIT;
      result.issue=issue;
      result.operation_time=operation_time;
      result.accepted=false;
      result.partial_commit=true;
      result.recovery_required=m_policy.require_recovery_on_partial_commit;
      result.message=message;
      result.error_message=FTSTrailingBindIssueToString(issue);

      if(!BuildOperation(result.operation_id,false,issue,
                         operation_time,message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool ProtectionImproved(const ENUM_FTS_POSITION_DIRECTION direction,
                           const double previous_stop,
                           const double new_stop) const
     {
      if(direction==FTS_POSITION_DIRECTION_BUY)
         return(new_stop>previous_stop+m_policy.price_tolerance);

      if(direction==FTS_POSITION_DIRECTION_SELL)
         return(new_stop<previous_stop-m_policy.price_tolerance);

      return(false);
     }

   bool MarketSafe(const ENUM_FTS_POSITION_DIRECTION direction,
                   const double new_stop,
                   const double market_price) const
     {
      if(direction==FTS_POSITION_DIRECTION_BUY)
         return(new_stop<market_price-m_policy.price_tolerance);

      if(direction==FTS_POSITION_DIRECTION_SELL)
         return(new_stop>market_price+m_policy.price_tolerance);

      return(false);
     }

public:
   CFTSTrailingStopStateBindingCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_persistence=NULL;
      m_lifecycle_registry=NULL;
      m_state=FTS_TS_BIND_STATE_CREATED;
      m_cycle_id=0;
      m_next_operation_id=1;
      m_next_binding_id=1;
      ArrayResize(m_bound_action_ids,0);
      ArrayResize(m_bound_stop_losses,0);
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
     }

   bool Configure(
      CFTSTradePlanPersistenceRepository *persistence_repository,
      CFTSTradeLifecycleRegistrationCoordinator *lifecycle_registry,
      const SFTSTrailingBindPolicy &policy,
      string &error_message)
     {
      error_message="";
      string validation_error="";

      if(!policy.Validate(validation_error))
        {
         m_state=FTS_TS_BIND_STATE_FAILED;
         error_message=validation_error;
         return(false);
        }

      if(persistence_repository==NULL || lifecycle_registry==NULL)
        {
         m_state=FTS_TS_BIND_STATE_FAILED;
         error_message="Trailing-stop coordinator received a null dependency.";
         return(false);
        }

      m_policy=policy;
      m_persistence=persistence_repository;
      m_lifecycle_registry=lifecycle_registry;
      m_configured=true;
      m_state=FTS_TS_BIND_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong cycle_id,
                   const datetime cycle_start_time,
                   SFTSTrailingBindResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(cycle_start_time,
                       FTS_TS_BIND_ISSUE_NOT_CONFIGURED,
                       "Trailing-stop coordinator is not configured.",
                       result,error_message));

      if(cycle_id==0 || cycle_start_time<=0)
         return(Reject(cycle_start_time,
                       FTS_TS_BIND_ISSUE_INVALID_CYCLE,
                       "Trailing-stop cycle identity is invalid.",
                       result,error_message));

      m_cycle_id=cycle_id;
      m_cycle_active=true;
      m_invalidated=false;
      m_state=FTS_TS_BIND_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_TS_BIND_STATE_CYCLE_ACTIVE;
      result.issue=FTS_TS_BIND_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.message="Trailing-stop state-binding cycle started.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         cycle_start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool BindConfirmedTrailingStop(
      SFTSManagedPosition &managed_position,
      SFTSPersistedTradePlanRecord &persisted_record,
      SFTSTradeLifecycle &lifecycle,
      SFTSPositionActionIntent &action_intent,
      SFTSPositionActionRequest &action_request,
      SFTSPositionActionResult &action_result,
      const double broker_confirmed_stop_loss,
      const double confirmed_market_price,
      const datetime broker_confirmation_time,
      SFTSTrailingBindResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_NOT_CONFIGURED,
                       "Trailing-stop coordinator is not configured.",
                       result,error_message));

      if(!m_cycle_active || m_invalidated)
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_INVALID_STATE,
                       "No active trailing-stop binding cycle exists.",
                       result,error_message));

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.operation_time=broker_confirmation_time;

      string validation_error="";

      if(!FTSValidatePositionActionIntent(action_intent,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_INVALID_INTENT,
                       "Trailing-stop action intent is invalid: "+validation_error,
                       result,error_message));

      if(!FTSValidatePositionActionRequest(action_request,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_INVALID_REQUEST,
                       "Trailing-stop action request is invalid: "+validation_error,
                       result,error_message));

      if(!FTSValidatePositionActionResult(action_result,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_INVALID_RESULT,
                       "Trailing-stop action result is invalid: "+validation_error,
                       result,error_message));

      if(action_intent.action_type!=FTS_POSITION_ACTION_TRAIL_STOP ||
         action_request.action_type!=FTS_POSITION_ACTION_TRAIL_STOP ||
         action_result.action_type!=FTS_POSITION_ACTION_TRAIL_STOP)
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_ACTION_TYPE_MISMATCH,
                       "Action contracts are not trailing-stop actions.",
                       result,error_message));

      if(!action_result.successful ||
         !action_result.broker_accepted ||
         !action_result.protection_improved)
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_BROKER_NOT_CONFIRMED,
                       "Broker result does not prove successful protection improvement.",
                       result,error_message));

      SFTSManagedPosition position_copy=managed_position;
      if(!FTSValidateManagedPosition(position_copy,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_INVALID_POSITION,
                       "Managed position is invalid: "+validation_error,
                       result,error_message));

      if(!persisted_record.Validate(validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_INVALID_RECORD,
                       "Persisted record is invalid: "+validation_error,
                       result,error_message));

      CFTSTradePlanPersistenceBuilder persistence_builder;
      if(!persistence_builder.VerifyFingerprint(
            persisted_record,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_INVALID_RECORD,
                       "Persisted fingerprint is invalid: "+validation_error,
                       result,error_message));

      if(!FTSValidateTradeLifecycle(lifecycle,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_INVALID_LIFECYCLE,
                       "Trade Lifecycle is invalid: "+validation_error,
                       result,error_message));

      if(action_intent.action_id!=action_request.action_id ||
         action_intent.action_id!=action_result.action_id ||
         managed_position.managed_position_id!=action_intent.managed_position_id ||
         managed_position.managed_position_id!=action_request.managed_position_id ||
         managed_position.managed_position_id!=action_result.managed_position_id ||
         managed_position.managed_position_id!=lifecycle.managed_position_id ||
         managed_position.position_ticket!=action_intent.position_ticket ||
         managed_position.position_ticket!=action_request.position_ticket ||
         managed_position.position_ticket!=action_result.position_ticket ||
         managed_position.position_ticket!=persisted_record.position_ticket ||
         managed_position.position_ticket!=lifecycle.position_ticket)
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_IDENTITY_MISMATCH,
                       "Trailing-stop action, position, persistence, and Lifecycle identities differ.",
                       result,error_message));

      if(managed_position.symbol!=action_intent.symbol ||
         managed_position.symbol!=persisted_record.symbol ||
         managed_position.symbol!=lifecycle.symbol)
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_SYMBOL_MISMATCH,
                       "Trailing-stop symbols differ across contracts.",
                       result,error_message));

      if(managed_position.direction!=action_intent.direction ||
         managed_position.direction!=lifecycle.direction)
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_DIRECTION_MISMATCH,
                       "Trailing-stop directions differ across contracts.",
                       result,error_message));

      if(MathAbs(action_intent.requested_stop_loss-
                 action_request.normalized_stop_loss)>
            m_policy.price_tolerance ||
         MathAbs(action_result.requested_stop_loss-
                 action_request.normalized_stop_loss)>
            m_policy.price_tolerance ||
         MathAbs(action_result.applied_stop_loss-
                 broker_confirmed_stop_loss)>
            m_policy.price_tolerance)
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_STOP_MISMATCH,
                       "Requested, applied, normalized, and broker-confirmed Stop Loss differ.",
                       result,error_message));

      if(broker_confirmation_time<=0 ||
         action_result.completion_time<=0 ||
         broker_confirmation_time<action_result.completion_time ||
         (ulong)(broker_confirmation_time-action_result.completion_time)>
            (ulong)m_policy.maximum_confirmation_age_seconds)
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_STALE_CONFIRMATION,
                       "Broker trailing-stop confirmation is stale or invalid.",
                       result,error_message));

      if(!ProtectionImproved(managed_position.direction,
                             managed_position.current_stop_loss,
                             broker_confirmed_stop_loss))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_PROTECTION_NOT_IMPROVED,
                       "Confirmed Stop Loss does not improve protection.",
                       result,error_message));

      if(!MarketSafe(managed_position.direction,
                     broker_confirmed_stop_loss,
                     confirmed_market_price))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_MARKET_CROSS,
                       "Confirmed trailing Stop Loss crosses the current market.",
                       result,error_message));

      const int existing_index=FindActionIndex(action_intent.action_id);
      if(existing_index>=0)
        {
         if(MathAbs(m_bound_stop_losses[existing_index]-
                    broker_confirmed_stop_loss)<=m_policy.price_tolerance &&
            managed_position.trailing_state==FTS_TRAILING_APPLIED &&
            MathAbs(persisted_record.current_stop_loss-
                    broker_confirmed_stop_loss)<=m_policy.price_tolerance &&
            lifecycle.state==FTS_TRADE_LIFECYCLE_TRAILING)
           {
            result.operation_id=NextOperationId();
            result.cycle_id=m_cycle_id;
            result.binding_id=(ulong)(existing_index+1);
            result.state=FTS_TS_BIND_STATE_BOUND;
            result.issue=FTS_TS_BIND_ISSUE_NONE;
            result.operation_time=broker_confirmation_time;
            result.accepted=true;
            result.trailing_bound=true;
            result.position_updated=true;
            result.persistence_committed=true;
            result.lifecycle_updated=true;
            result.idempotent_duplicate=true;
            result.message="Identical trailing-stop modification already committed.";

            if(!BuildOperation(result.operation_id,true,result.issue,
                               broker_confirmation_time,result.message,
                               result.operation_result,error_message))
               return(false);

            result.valid=true;
            return(true);
           }

         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_CONFLICTING_DUPLICATE,
                       "Action ID was previously bound with different state.",
                       result,error_message));
        }

      m_state=FTS_TS_BIND_STATE_VALIDATED;

      SFTSManagedPosition updated_position=managed_position;
      SFTSPersistedTradePlanRecord updated_record=persisted_record;
      SFTSTradeLifecycle updated_lifecycle=lifecycle;

      const double previous_stop=managed_position.current_stop_loss;

      updated_position.current_stop_loss=broker_confirmed_stop_loss;
      updated_position.current_price=confirmed_market_price;
      updated_position.trailing_state=FTS_TRAILING_APPLIED;
      updated_position.state=FTS_MANAGED_POSITION_TRAILING;
      updated_position.last_action_time=broker_confirmation_time;
      updated_position.last_refresh_time=broker_confirmation_time;
      updated_position.summary="Broker-confirmed trailing Stop Loss applied.";
      updated_position.valid=true;

      if(!FTSValidateManagedPosition(updated_position,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_INVALID_POSITION,
                       "Updated managed position is invalid: "+validation_error,
                       result,error_message));

      updated_record.current_stop_loss=broker_confirmed_stop_loss;
      updated_record.last_management_time=broker_confirmation_time;
      updated_record.last_action=StringFormat(
         "Trailing-stop action %I64u confirmed at %.10f.",
         action_intent.action_id,broker_confirmed_stop_loss);
      updated_record.last_error="";
      updated_record.reconciliation_required=false;

      if(!persistence_builder.RefreshFingerprint(
            updated_record,
            broker_confirmation_time,
            updated_record.last_action,
            validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_INVALID_RECORD,
                       "Updated persisted record is invalid: "+validation_error,
                       result,error_message));

      updated_lifecycle.previous_state=updated_lifecycle.state;
      updated_lifecycle.state=FTS_TRADE_LIFECYCLE_TRAILING;
      updated_lifecycle.latest_transition_reason=
         FTS_TRADE_LIFECYCLE_REASON_TRAILING_ACTIVE;
      updated_lifecycle.current_stop_loss=broker_confirmed_stop_loss;
      updated_lifecycle.latest_transition_time=broker_confirmation_time;
      updated_lifecycle.latest_broker_sync_time=broker_confirmation_time;
      updated_lifecycle.transition_count++;
      updated_lifecycle.event_count++;
      updated_lifecycle.broker_position_present=true;
      updated_lifecycle.broker_state_confirmed=true;
      updated_lifecycle.reconciliation_required=false;
      updated_lifecycle.active=true;
      updated_lifecycle.closed=false;
      updated_lifecycle.summary="Broker-confirmed trailing-stop protection active.";
      updated_lifecycle.valid=true;

      if(!FTSValidateTradeLifecycle(updated_lifecycle,validation_error))
         return(Reject(broker_confirmation_time,
                       FTS_TS_BIND_ISSUE_INVALID_LIFECYCLE,
                       "Updated Lifecycle is invalid: "+validation_error,
                       result,error_message));

      result.receipt.Reset();
      result.receipt.binding_id=NextBindingId();
      result.receipt.cycle_id=m_cycle_id;
      result.receipt.action_id=action_intent.action_id;
      result.receipt.action_result_id=action_result.result_id;
      result.receipt.managed_position_id=managed_position.managed_position_id;
      result.receipt.lifecycle_id=lifecycle.lifecycle_id;
      result.receipt.persistence_record_id=persisted_record.persistence_record_id;
      result.receipt.position_ticket=managed_position.position_ticket;
      result.receipt.confirmation_time=broker_confirmation_time;
      result.receipt.previous_stop_loss=previous_stop;
      result.receipt.requested_stop_loss=action_intent.requested_stop_loss;
      result.receipt.applied_stop_loss=action_result.applied_stop_loss;
      result.receipt.broker_confirmed_stop_loss=broker_confirmed_stop_loss;
      result.receipt.market_price=confirmed_market_price;
      result.receipt.persistence_fingerprint=
         updated_record.persistence_fingerprint;

      result.receipt.lifecycle_event.Reset();
      result.receipt.lifecycle_event.event_id=action_result.result_id;
      result.receipt.lifecycle_event.lifecycle_id=lifecycle.lifecycle_id;
      result.receipt.lifecycle_event.managed_position_id=
         managed_position.managed_position_id;
      result.receipt.lifecycle_event.position_ticket=
         managed_position.position_ticket;
      result.receipt.lifecycle_event.event_type=
         FTS_TRADE_LIFECYCLE_EVENT_TRAILING_APPLIED;
      result.receipt.lifecycle_event.state_before=lifecycle.state;
      result.receipt.lifecycle_event.state_after=
         FTS_TRADE_LIFECYCLE_TRAILING;
      result.receipt.lifecycle_event.reason=
         FTS_TRADE_LIFECYCLE_REASON_TRAILING_ACTIVE;
      result.receipt.lifecycle_event.close_class=
         FTS_TRADE_LIFECYCLE_CLOSE_NONE;
      result.receipt.lifecycle_event.volume_before=
         managed_position.current_volume;
      result.receipt.lifecycle_event.volume_after=
         managed_position.current_volume;
      result.receipt.lifecycle_event.event_price=
         broker_confirmed_stop_loss;
      result.receipt.lifecycle_event.event_time=
         broker_confirmation_time;
      result.receipt.lifecycle_event.sequence_number=
         updated_lifecycle.event_count;
      result.receipt.lifecycle_event.broker_confirmed=true;
      result.receipt.lifecycle_event.duplicate_checked=true;
      result.receipt.lifecycle_event.recovery_event=false;
      result.receipt.lifecycle_event.reconciliation_event=false;
      result.receipt.lifecycle_event.immutable=true;
      result.receipt.lifecycle_event.valid=true;
      result.receipt.lifecycle_event.description=
         "Trailing Stop Loss confirmed by broker.";
      result.receipt.lifecycle_event.audit_summary=
         updated_record.last_action;

      if(!m_persistence.Save(updated_record,validation_error))
        {
         result.operation_id=NextOperationId();
         result.cycle_id=m_cycle_id;
         result.binding_id=result.receipt.binding_id;
         result.position_updated=false;
         result.persistence_committed=false;
         result.lifecycle_updated=false;
         return(PartialCommit(
            broker_confirmation_time,
            FTS_TS_BIND_ISSUE_PERSISTENCE_FAILED,
            "Broker Stop Loss changed, but persistence commit failed: "+
            validation_error,
            result,error_message));
        }

      result.persistence_committed=true;
      result.receipt.persistence_committed=true;
      m_state=FTS_TS_BIND_STATE_PERSISTED;

      if(!m_lifecycle_registry.UpdateLifecycle(
            updated_lifecycle,validation_error))
        {
         result.operation_id=NextOperationId();
         result.cycle_id=m_cycle_id;
         result.binding_id=result.receipt.binding_id;
         result.position_updated=false;
         result.lifecycle_updated=false;
         result.receipt.recovery_required=true;
         return(PartialCommit(
            broker_confirmation_time,
            FTS_TS_BIND_ISSUE_LIFECYCLE_FAILED,
            "Persistence committed, but Lifecycle update failed: "+
            validation_error,
            result,error_message));
        }

      result.lifecycle_updated=true;
      result.receipt.lifecycle_updated=true;
      m_state=FTS_TS_BIND_STATE_LIFECYCLE_UPDATED;

      managed_position=updated_position;
      persisted_record=updated_record;
      lifecycle=updated_lifecycle;

      result.position_updated=true;
      result.receipt.position_updated=true;

      if(!AppendBinding(action_intent.action_id,
                        broker_confirmed_stop_loss))
        {
         result.operation_id=NextOperationId();
         result.cycle_id=m_cycle_id;
         result.binding_id=result.receipt.binding_id;
         result.receipt.recovery_required=true;
         return(PartialCommit(
            broker_confirmation_time,
            FTS_TS_BIND_ISSUE_INTERNAL_FAILURE,
            "Trailing-stop committed, but duplicate registry allocation failed.",
            result,error_message));
        }

      result.receipt.idempotent_duplicate=false;
      result.receipt.recovery_required=false;
      result.receipt.broker_operation_performed=false;
      result.receipt.trading_authority_enabled=false;
      result.receipt.valid=true;
      result.receipt.message=
         "Trailing-stop state committed to Position, Persistence, and Lifecycle.";

      if(!result.receipt.Validate(validation_error))
         return(PartialCommit(
            broker_confirmation_time,
            FTS_TS_BIND_ISSUE_INTERNAL_FAILURE,
            "Committed trailing-stop receipt is invalid: "+validation_error,
            result,error_message));

      m_state=FTS_TS_BIND_STATE_BOUND;
      result.binding_id=result.receipt.binding_id;
      result.state=FTS_TS_BIND_STATE_BOUND;
      result.issue=FTS_TS_BIND_ISSUE_NONE;
      result.accepted=true;
      result.trailing_bound=true;
      result.position_updated=true;
      result.persistence_committed=true;
      result.lifecycle_updated=true;
      result.partial_commit=false;
      result.recovery_required=false;
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;
      result.message=
         "Broker-confirmed trailing-stop state binding completed.";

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
                        SFTSTrailingBindResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";

      if(cycle_id==0 || cycle_id!=m_cycle_id)
         return(Reject(invalidation_time,
                       FTS_TS_BIND_ISSUE_STALE_CYCLE,
                       "Invalidation references another trailing-stop cycle.",
                       result,error_message));

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_TS_BIND_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_TS_BIND_STATE_INVALIDATED;
      result.issue=FTS_TS_BIND_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.recovery_required=true;
      result.message=reason;
      if(StringLen(result.message)==0)
         result.message="Trailing-stop state-binding cycle invalidated.";

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool IsCycleActive() const { return(m_cycle_active && !m_invalidated); }
   ENUM_FTS_TS_BIND_STATE State() const { return(m_state); }
  };

#endif // FTS_TRAILING_STOP_STATE_BINDING_COORDINATOR_MQH
