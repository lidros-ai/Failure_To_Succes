//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_TPLadderBindingCoordinator.mqh                      |
//| Purpose: Bind the persisted three-target ladder into the         |
//|          Position Management partial-exit runtime without        |
//|          performing any broker operation.                        |
//+------------------------------------------------------------------+
#ifndef FTS_TP_LADDER_BINDING_COORDINATOR_MQH
#define FTS_TP_LADDER_BINDING_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_TradePlanPersistence.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>

#define FTS_TP_BIND_SCHEMA_VERSION 26052
#define FTS_TP_BIND_LEVEL_COUNT 3
#define FTS_TP_BIND_PRICE_EPSILON 0.00000001
#define FTS_TP_BIND_VOLUME_EPSILON 0.00000001
#define FTS_TP_BIND_PERCENT_EPSILON 0.000001

enum ENUM_FTS_TP_BIND_STATE
  {
   FTS_TP_BIND_STATE_CREATED=0,
   FTS_TP_BIND_STATE_CONFIGURED,
   FTS_TP_BIND_STATE_CYCLE_ACTIVE,
   FTS_TP_BIND_STATE_BOUND,
   FTS_TP_BIND_STATE_INVALIDATED,
   FTS_TP_BIND_STATE_REJECTED,
   FTS_TP_BIND_STATE_FAILED
  };

enum ENUM_FTS_TP_BIND_ISSUE
  {
   FTS_TP_BIND_ISSUE_NONE=0,
   FTS_TP_BIND_ISSUE_NOT_CONFIGURED,
   FTS_TP_BIND_ISSUE_INVALID_POLICY,
   FTS_TP_BIND_ISSUE_INVALID_STATE,
   FTS_TP_BIND_ISSUE_INVALID_CYCLE,
   FTS_TP_BIND_ISSUE_STALE_CYCLE,
   FTS_TP_BIND_ISSUE_INVALID_POSITION,
   FTS_TP_BIND_ISSUE_INVALID_RECORD,
   FTS_TP_BIND_ISSUE_FINGERPRINT_FAILED,
   FTS_TP_BIND_ISSUE_POSITION_ID_MISMATCH,
   FTS_TP_BIND_ISSUE_EXECUTION_ID_MISMATCH,
   FTS_TP_BIND_ISSUE_SYMBOL_MISMATCH,
   FTS_TP_BIND_ISSUE_TIMEFRAME_MISMATCH,
   FTS_TP_BIND_ISSUE_DIRECTION_MISMATCH,
   FTS_TP_BIND_ISSUE_ENTRY_MISMATCH,
   FTS_TP_BIND_ISSUE_STOP_MISMATCH,
   FTS_TP_BIND_ISSUE_TARGET_INVALID,
   FTS_TP_BIND_ISSUE_TARGET_ORDER_INVALID,
   FTS_TP_BIND_ISSUE_ALLOCATION_INVALID,
   FTS_TP_BIND_ISSUE_VOLUME_INVALID,
   FTS_TP_BIND_ISSUE_STATE_REGRESSION,
   FTS_TP_BIND_ISSUE_DUPLICATE_BINDING,
   FTS_TP_BIND_ISSUE_RUNTIME_INVALID,
   FTS_TP_BIND_ISSUE_EXPLICIT_INVALIDATION,
   FTS_TP_BIND_ISSUE_INTERNAL_FAILURE
  };

string FTSTPBindStateToString(const ENUM_FTS_TP_BIND_STATE state)
  {
   switch(state)
     {
      case FTS_TP_BIND_STATE_CREATED:      return("CREATED");
      case FTS_TP_BIND_STATE_CONFIGURED:   return("CONFIGURED");
      case FTS_TP_BIND_STATE_CYCLE_ACTIVE: return("CYCLE_ACTIVE");
      case FTS_TP_BIND_STATE_BOUND:        return("BOUND");
      case FTS_TP_BIND_STATE_INVALIDATED:  return("INVALIDATED");
      case FTS_TP_BIND_STATE_REJECTED:     return("REJECTED");
      case FTS_TP_BIND_STATE_FAILED:       return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSTPBindIssueToString(const ENUM_FTS_TP_BIND_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_TP_BIND_ISSUE_NONE:                 return("NONE");
      case FTS_TP_BIND_ISSUE_NOT_CONFIGURED:       return("NOT_CONFIGURED");
      case FTS_TP_BIND_ISSUE_INVALID_POLICY:       return("INVALID_POLICY");
      case FTS_TP_BIND_ISSUE_INVALID_STATE:        return("INVALID_STATE");
      case FTS_TP_BIND_ISSUE_INVALID_CYCLE:        return("INVALID_CYCLE");
      case FTS_TP_BIND_ISSUE_STALE_CYCLE:          return("STALE_CYCLE");
      case FTS_TP_BIND_ISSUE_INVALID_POSITION:     return("INVALID_POSITION");
      case FTS_TP_BIND_ISSUE_INVALID_RECORD:       return("INVALID_RECORD");
      case FTS_TP_BIND_ISSUE_FINGERPRINT_FAILED:   return("FINGERPRINT_FAILED");
      case FTS_TP_BIND_ISSUE_POSITION_ID_MISMATCH: return("POSITION_ID_MISMATCH");
      case FTS_TP_BIND_ISSUE_EXECUTION_ID_MISMATCH:return("EXECUTION_ID_MISMATCH");
      case FTS_TP_BIND_ISSUE_SYMBOL_MISMATCH:      return("SYMBOL_MISMATCH");
      case FTS_TP_BIND_ISSUE_TIMEFRAME_MISMATCH:   return("TIMEFRAME_MISMATCH");
      case FTS_TP_BIND_ISSUE_DIRECTION_MISMATCH:   return("DIRECTION_MISMATCH");
      case FTS_TP_BIND_ISSUE_ENTRY_MISMATCH:       return("ENTRY_MISMATCH");
      case FTS_TP_BIND_ISSUE_STOP_MISMATCH:        return("STOP_MISMATCH");
      case FTS_TP_BIND_ISSUE_TARGET_INVALID:       return("TARGET_INVALID");
      case FTS_TP_BIND_ISSUE_TARGET_ORDER_INVALID: return("TARGET_ORDER_INVALID");
      case FTS_TP_BIND_ISSUE_ALLOCATION_INVALID:   return("ALLOCATION_INVALID");
      case FTS_TP_BIND_ISSUE_VOLUME_INVALID:       return("VOLUME_INVALID");
      case FTS_TP_BIND_ISSUE_STATE_REGRESSION:     return("STATE_REGRESSION");
      case FTS_TP_BIND_ISSUE_DUPLICATE_BINDING:    return("DUPLICATE_BINDING");
      case FTS_TP_BIND_ISSUE_RUNTIME_INVALID:      return("RUNTIME_INVALID");
      case FTS_TP_BIND_ISSUE_EXPLICIT_INVALIDATION:return("EXPLICIT_INVALIDATION");
      case FTS_TP_BIND_ISSUE_INTERNAL_FAILURE:     return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

struct SFTSTPBindPolicy
  {
   double price_tolerance;
   double volume_tolerance;
   double percent_tolerance;

   bool require_valid_position;
   bool require_valid_record;
   bool require_persistence_fingerprint;
   bool require_exact_identity;
   bool require_exact_entry_and_stop;
   bool require_strict_target_order;
   bool require_all_three_targets;
   bool require_full_allocation;
   bool prevent_state_regression;
   bool reject_duplicate_binding;
   bool valid;

   void Reset()
     {
      price_tolerance=FTS_TP_BIND_PRICE_EPSILON;
      volume_tolerance=FTS_TP_BIND_VOLUME_EPSILON;
      percent_tolerance=FTS_TP_BIND_PERCENT_EPSILON;
      require_valid_position=true;
      require_valid_record=true;
      require_persistence_fingerprint=true;
      require_exact_identity=true;
      require_exact_entry_and_stop=true;
      require_strict_target_order=true;
      require_all_three_targets=true;
      require_full_allocation=true;
      prevent_state_regression=true;
      reject_duplicate_binding=true;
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
         validation_error="TP ladder binding policy is not marked valid.";
         return(false);
        }

      if(!MathIsValidNumber(price_tolerance) ||
         !MathIsValidNumber(volume_tolerance) ||
         !MathIsValidNumber(percent_tolerance) ||
         price_tolerance<0.0 ||
         volume_tolerance<0.0 ||
         percent_tolerance<0.0)
        {
         validation_error="TP ladder binding tolerances are invalid.";
         return(false);
        }

      if(!require_valid_position ||
         !require_valid_record ||
         !require_persistence_fingerprint ||
         !require_exact_identity ||
         !require_exact_entry_and_stop ||
         !require_strict_target_order ||
         !require_all_three_targets ||
         !require_full_allocation ||
         !prevent_state_regression ||
         !reject_duplicate_binding)
        {
         validation_error="TP ladder binding policy weakens fail-closed controls.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSTPBoundLevel
  {
   int index;
   int target_number;
   double target_price;
   double trigger_risk_reward;
   double allocation_percent;
   double planned_volume;
   double completed_volume;
   ENUM_FTS_PERSISTED_TARGET_STATE persisted_state;
   ENUM_FTS_PARTIAL_EXIT_STATE runtime_state;
   datetime eligibility_time;
   datetime request_time;
   datetime completion_time;
   bool enabled;
   bool final_target;
   bool triggered;
   bool applied;
   bool valid;
   string error_message;

   void Reset()
     {
      index=0;
      target_number=0;
      target_price=0.0;
      trigger_risk_reward=0.0;
      allocation_percent=0.0;
      planned_volume=0.0;
      completed_volume=0.0;
      persisted_state=FTS_PERSISTED_TARGET_STATE_DISABLED;
      runtime_state=FTS_PARTIAL_EXIT_DISABLED;
      eligibility_time=0;
      request_time=0;
      completion_time=0;
      enabled=false;
      final_target=false;
      triggered=false;
      applied=false;
      valid=false;
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Bound TP level is not marked valid.";
         return(false);
        }

      if(index<0 || index>=FTS_TP_BIND_LEVEL_COUNT ||
         target_number!=index+1)
        {
         validation_error="Bound TP level index is invalid.";
         return(false);
        }

      if(enabled)
        {
         if(!MathIsValidNumber(target_price) || target_price<=0.0 ||
            !MathIsValidNumber(trigger_risk_reward) ||
            trigger_risk_reward<=0.0 ||
            !MathIsValidNumber(allocation_percent) ||
            allocation_percent<=0.0 ||
            allocation_percent>100.0 ||
            !MathIsValidNumber(planned_volume) ||
            planned_volume<=0.0 ||
            !MathIsValidNumber(completed_volume) ||
            completed_volume<0.0 ||
            completed_volume>planned_volume+FTS_TP_BIND_VOLUME_EPSILON)
           {
            validation_error="Enabled bound TP level contains invalid values.";
            return(false);
           }
        }
      else
        {
         if(runtime_state!=FTS_PARTIAL_EXIT_DISABLED)
           {
            validation_error="Disabled TP level has active runtime state.";
            return(false);
           }
        }

      return(true);
     }
  };

struct SFTSTPBindingReceipt
  {
   int schema_version;
   ulong binding_id;
   ulong cycle_id;
   ulong persistence_record_id;
   ulong approved_plan_id;
   ulong managed_position_id;
   ulong execution_record_id;
   ulong lifecycle_id;
   ulong position_ticket;
   datetime binding_time;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_POSITION_DIRECTION direction;
   double entry_price;
   double initial_stop_loss;
   double initial_volume;
   double current_volume;
   double total_allocation_percent;
   double total_planned_volume;
   double total_completed_volume;
   string persistence_fingerprint;
   SFTSTPBoundLevel levels[FTS_TP_BIND_LEVEL_COUNT];
   bool position_runtime_updated;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_TP_BIND_SCHEMA_VERSION;
      binding_id=0;
      cycle_id=0;
      persistence_record_id=0;
      approved_plan_id=0;
      managed_position_id=0;
      execution_record_id=0;
      lifecycle_id=0;
      position_ticket=0;
      binding_time=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      direction=FTS_POSITION_DIRECTION_NONE;
      entry_price=0.0;
      initial_stop_loss=0.0;
      initial_volume=0.0;
      current_volume=0.0;
      total_allocation_percent=0.0;
      total_planned_volume=0.0;
      total_completed_volume=0.0;
      persistence_fingerprint="";
      for(int i=0;i<FTS_TP_BIND_LEVEL_COUNT;i++)
         levels[i].Reset();
      position_runtime_updated=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error="TP ladder binding receipt is not marked valid.";
         return(false);
        }

      if(schema_version!=FTS_TP_BIND_SCHEMA_VERSION ||
         binding_id==0 || cycle_id==0 ||
         persistence_record_id==0 || approved_plan_id==0 ||
         managed_position_id==0 || execution_record_id==0 ||
         lifecycle_id==0 || position_ticket==0 ||
         binding_time<=0 || StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         direction==FTS_POSITION_DIRECTION_NONE ||
         entry_price<=0.0 || initial_stop_loss<=0.0 ||
         initial_volume<=0.0 || current_volume<0.0 ||
         StringLen(persistence_fingerprint)==0)
        {
         validation_error="TP ladder binding receipt identity is invalid.";
         return(false);
        }

      for(int i=0;i<FTS_TP_BIND_LEVEL_COUNT;i++)
        {
         string level_error="";
         if(!levels[i].Validate(level_error))
           {
            validation_error=StringFormat("TP%d receipt invalid: %s",i+1,level_error);
            return(false);
           }
        }

      if(!position_runtime_updated ||
         broker_operation_performed ||
         trading_authority_enabled)
        {
         validation_error="TP ladder binding receipt safety state is invalid.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSTPBindResult
  {
   int schema_version;
   ulong operation_id;
   ulong cycle_id;
   ulong binding_id;
   ENUM_FTS_TP_BIND_STATE state;
   ENUM_FTS_TP_BIND_ISSUE issue;
   datetime operation_time;
   bool accepted;
   bool ladder_bound;
   bool position_runtime_updated;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool valid;
   string message;
   string error_message;
   SFTSTPBindingReceipt receipt;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_TP_BIND_SCHEMA_VERSION;
      operation_id=0;
      cycle_id=0;
      binding_id=0;
      state=FTS_TP_BIND_STATE_CREATED;
      issue=FTS_TP_BIND_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      ladder_bound=false;
      position_runtime_updated=false;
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
      return(valid && accepted && ladder_bound &&
             position_runtime_updated &&
             !broker_operation_performed &&
             !trading_authority_enabled &&
             state==FTS_TP_BIND_STATE_BOUND &&
             issue==FTS_TP_BIND_ISSUE_NONE);
     }
  };

class CFTSTPLadderBindingCoordinator
  {
private:
   SFTSTPBindPolicy m_policy;
   ENUM_FTS_TP_BIND_STATE m_state;
   ulong m_cycle_id;
   ulong m_next_operation_id;
   ulong m_next_binding_id;
   ulong m_bound_position_tickets[];
   string m_bound_fingerprints[];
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

   bool ContainsPosition(const ulong ticket) const
     {
      for(int i=0;i<ArraySize(m_bound_position_tickets);i++)
         if(m_bound_position_tickets[i]==ticket) return(true);
      return(false);
     }

   bool ContainsFingerprint(const string fingerprint) const
     {
      for(int i=0;i<ArraySize(m_bound_fingerprints);i++)
         if(m_bound_fingerprints[i]==fingerprint) return(true);
      return(false);
     }

   bool AppendBindingIdentity(const ulong ticket,const string fingerprint)
     {
      int size=ArraySize(m_bound_position_tickets)+1;
      if(ArrayResize(m_bound_position_tickets,size)!=size) return(false);
      m_bound_position_tickets[size-1]=ticket;

      size=ArraySize(m_bound_fingerprints)+1;
      if(ArrayResize(m_bound_fingerprints,size)!=size) return(false);
      m_bound_fingerprints[size-1]=fingerprint;
      return(true);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_TP_BIND_ISSUE issue,
                       const datetime operation_time,
                       const string message,
                       SFTSOperationResult &operation_result,
                       string &error_message)
     {
      operation_result.Reset();
      error_message="";
      string local_error="";

      if(success)
         return(FTSBuildCoreCommittedResult(
            operation_id,m_cycle_id,0,m_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,0,message,
            operation_result,local_error));

      const bool built=FTSBuildSafetyRejectionResult(
         operation_id,m_cycle_id,0,m_cycle_id,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         operation_time,0,(int)issue,
         "tp_ladder_binding",
         message,operation_result,local_error);

      if(!built)
         error_message=local_error;

      return(built);
     }

   bool Reject(const ulong position_ticket,
               const datetime operation_time,
               const ENUM_FTS_TP_BIND_ISSUE issue,
               const string message,
               SFTSTPBindResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_TP_BIND_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.cycle_id=(m_cycle_id==0 ? 1 : m_cycle_id);
      result.state=FTS_TP_BIND_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time>0 ? operation_time : TimeLocal());
      result.message=message;
      result.error_message=FTSTPBindIssueToString(issue);
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,false,issue,
                         result.operation_time,message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   ENUM_FTS_PARTIAL_EXIT_STATE MapRuntimeState(
      const ENUM_FTS_PERSISTED_TARGET_STATE state) const
     {
      switch(state)
        {
         case FTS_PERSISTED_TARGET_STATE_DISABLED:
         case FTS_PERSISTED_TARGET_STATE_CANCELLED:
            return(FTS_PARTIAL_EXIT_DISABLED);

         case FTS_PERSISTED_TARGET_STATE_PENDING:
            return(FTS_PARTIAL_EXIT_WAITING);

         case FTS_PERSISTED_TARGET_STATE_REACHED:
            return(FTS_PARTIAL_EXIT_ELIGIBLE);

         case FTS_PERSISTED_TARGET_STATE_PARTIALLY_COMPLETED:
            return(FTS_PARTIAL_EXIT_APPLIED);

         case FTS_PERSISTED_TARGET_STATE_COMPLETED:
            return(FTS_PARTIAL_EXIT_COMPLETED);
        }

      return(FTS_PARTIAL_EXIT_DISABLED);
     }

   bool IsRuntimeRegression(
      const SFTSPositionPartialExitRuntime &existing,
      const ENUM_FTS_PARTIAL_EXIT_STATE proposed) const
     {
      if(!existing.valid)
         return(false);

      if(existing.state==FTS_PARTIAL_EXIT_COMPLETED &&
         proposed!=FTS_PARTIAL_EXIT_COMPLETED)
         return(true);

      if((existing.state==FTS_PARTIAL_EXIT_APPLIED ||
          existing.state==FTS_PARTIAL_EXIT_REQUESTED) &&
         (proposed==FTS_PARTIAL_EXIT_WAITING ||
          proposed==FTS_PARTIAL_EXIT_ELIGIBLE ||
          proposed==FTS_PARTIAL_EXIT_DISABLED))
         return(true);

      return(false);
     }

   bool DirectionMatches(
      const ENUM_FTS_APPROVED_TRADE_DIRECTION persisted_direction,
      const ENUM_FTS_POSITION_DIRECTION position_direction) const
     {
      if(persisted_direction==FTS_APPROVED_DIRECTION_BUY)
         return(position_direction==FTS_POSITION_DIRECTION_BUY);

      if(persisted_direction==FTS_APPROVED_DIRECTION_SELL)
         return(position_direction==FTS_POSITION_DIRECTION_SELL);

      return(false);
     }

   double CalculateTrigger(
      const SFTSPersistedTradePlanRecord &record,
      const SFTSPersistedTargetState &target) const
     {
      if(record.direction==FTS_APPROVED_DIRECTION_BUY)
         return((target.target_price-record.actual_entry_price)/
                (record.actual_entry_price-record.initial_stop_loss));

      if(record.direction==FTS_APPROVED_DIRECTION_SELL)
         return((record.actual_entry_price-target.target_price)/
                (record.initial_stop_loss-record.actual_entry_price));

      return(0.0);
     }

public:
   CFTSTPLadderBindingCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_state=FTS_TP_BIND_STATE_CREATED;
      m_cycle_id=0;
      m_next_operation_id=1;
      m_next_binding_id=1;
      ArrayResize(m_bound_position_tickets,0);
      ArrayResize(m_bound_fingerprints,0);
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
     }

   bool Configure(const SFTSTPBindPolicy &policy,
                  string &error_message)
     {
      error_message="";
      string validation_error="";

      if(!policy.Validate(validation_error))
        {
         m_state=FTS_TP_BIND_STATE_FAILED;
         error_message=validation_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;
      m_state=FTS_TP_BIND_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong cycle_id,
                   const datetime cycle_start_time,
                   SFTSTPBindResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(0,cycle_start_time,
                       FTS_TP_BIND_ISSUE_NOT_CONFIGURED,
                       "TP ladder binding coordinator is not configured.",
                       result,error_message));

      if(cycle_id==0 || cycle_start_time<=0)
         return(Reject(0,cycle_start_time,
                       FTS_TP_BIND_ISSUE_INVALID_CYCLE,
                       "TP ladder binding cycle identity is invalid.",
                       result,error_message));

      m_cycle_id=cycle_id;
      m_cycle_active=true;
      m_invalidated=false;
      m_state=FTS_TP_BIND_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_TP_BIND_STATE_CYCLE_ACTIVE;
      result.issue=FTS_TP_BIND_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.message="TP ladder binding cycle started.";
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,true,result.issue,
                         cycle_start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool BindLadder(SFTSManagedPosition &position,
                   const SFTSPersistedTradePlanRecord &record,
                   const datetime binding_time,
                   SFTSTPBindResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_NOT_CONFIGURED,
                       "TP ladder binding coordinator is not configured.",
                       result,error_message));

      if(!m_cycle_active || m_invalidated)
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_INVALID_STATE,
                       "No active TP ladder binding cycle exists.",
                       result,error_message));

      string validation_error="";
      SFTSManagedPosition mutable_position=position;

      if(!FTSValidateManagedPosition(mutable_position,validation_error))
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_INVALID_POSITION,
                       "Managed position is invalid: "+validation_error,
                       result,error_message));

      if(!record.Validate(validation_error))
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_INVALID_RECORD,
                       "Persisted trade plan is invalid: "+validation_error,
                       result,error_message));

      CFTSTradePlanPersistenceBuilder persistence_builder;
      if(!persistence_builder.VerifyFingerprint(record,validation_error))
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_FINGERPRINT_FAILED,
                       "Persistence fingerprint verification failed: "+
                       validation_error,result,error_message));

      if(position.position_ticket!=record.position_ticket ||
         position.managed_position_id==0)
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_POSITION_ID_MISMATCH,
                       "Managed position and persistence ticket identities differ.",
                       result,error_message));

      if(position.execution_record_id!=record.execution_record_id)
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_EXECUTION_ID_MISMATCH,
                       "Managed position and persistence execution IDs differ.",
                       result,error_message));

      if(position.symbol!=record.symbol)
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_SYMBOL_MISMATCH,
                       "Managed position and persistence symbols differ.",
                       result,error_message));

      if(position.timeframe!=record.timeframe)
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_TIMEFRAME_MISMATCH,
                       "Managed position and persistence timeframes differ.",
                       result,error_message));

      if(!DirectionMatches(record.direction,position.direction))
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_DIRECTION_MISMATCH,
                       "Managed position and persistence directions differ.",
                       result,error_message));

      if(MathAbs(position.initial_entry_price-record.actual_entry_price)>
         m_policy.price_tolerance)
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_ENTRY_MISMATCH,
                       "Managed position and persistence Entry prices differ.",
                       result,error_message));

      if(MathAbs(position.initial_stop_loss-record.initial_stop_loss)>
         m_policy.price_tolerance)
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_STOP_MISMATCH,
                       "Managed position and persistence initial Stop Loss differ.",
                       result,error_message));

      if(m_policy.reject_duplicate_binding &&
         (ContainsPosition(position.position_ticket) ||
          ContainsFingerprint(record.persistence_fingerprint)))
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_DUPLICATE_BINDING,
                       "The TP ladder is already bound.",
                       result,error_message));

      const double risk_distance=
         MathAbs(record.actual_entry_price-record.initial_stop_loss);

      if(!MathIsValidNumber(risk_distance) ||
         risk_distance<=m_policy.price_tolerance)
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_STOP_MISMATCH,
                       "Persisted Entry-to-Stop distance is invalid.",
                       result,error_message));

      double allocation_total=0.0;
      double planned_total=0.0;
      double completed_total=0.0;
      double previous_target=0.0;
      double previous_trigger=0.0;

      SFTSTPBindingReceipt receipt;
      receipt.Reset();
      receipt.binding_id=NextBindingId();
      receipt.cycle_id=m_cycle_id;
      receipt.persistence_record_id=record.persistence_record_id;
      receipt.approved_plan_id=record.approved_plan_id;
      receipt.managed_position_id=position.managed_position_id;
      receipt.execution_record_id=position.execution_record_id;
      receipt.lifecycle_id=record.lifecycle_id;
      receipt.position_ticket=position.position_ticket;
      receipt.binding_time=binding_time;
      receipt.symbol=position.symbol;
      receipt.timeframe=position.timeframe;
      receipt.direction=position.direction;
      receipt.entry_price=position.initial_entry_price;
      receipt.initial_stop_loss=position.initial_stop_loss;
      receipt.initial_volume=position.initial_volume;
      receipt.current_volume=position.current_volume;
      receipt.persistence_fingerprint=record.persistence_fingerprint;

      SFTSManagedPosition original_position=position;

      for(int i=0;i<FTS_TP_BIND_LEVEL_COUNT;i++)
        {
         const SFTSPersistedTargetState target=record.targets[i];
         string target_error="";

         if(!target.Validate(target_error))
           {
            position=original_position;
            return(Reject(position.position_ticket,binding_time,
                          FTS_TP_BIND_ISSUE_TARGET_INVALID,
                          StringFormat("TP%d is invalid: %s",i+1,target_error),
                          result,error_message));
           }

         if(m_policy.require_all_three_targets && !target.enabled)
           {
            position=original_position;
            return(Reject(position.position_ticket,binding_time,
                          FTS_TP_BIND_ISSUE_TARGET_INVALID,
                          StringFormat("TP%d must be enabled.",i+1),
                          result,error_message));
           }

         const double trigger=CalculateTrigger(record,target);

         if(target.enabled &&
            (!MathIsValidNumber(trigger) || trigger<=0.0))
           {
            position=original_position;
            return(Reject(position.position_ticket,binding_time,
                          FTS_TP_BIND_ISSUE_TARGET_INVALID,
                          StringFormat("TP%d has invalid derived R trigger.",i+1),
                          result,error_message));
           }

         if(i>0 && target.enabled)
           {
            bool ordered=false;

            if(record.direction==FTS_APPROVED_DIRECTION_BUY)
               ordered=(target.target_price>
                        previous_target+m_policy.price_tolerance);
            else if(record.direction==FTS_APPROVED_DIRECTION_SELL)
               ordered=(target.target_price<
                        previous_target-m_policy.price_tolerance);

            if(!ordered ||
               trigger<=previous_trigger+m_policy.price_tolerance)
              {
               position=original_position;
               return(Reject(position.position_ticket,binding_time,
                             FTS_TP_BIND_ISSUE_TARGET_ORDER_INVALID,
                             "TP prices or derived R triggers are not strictly ordered.",
                             result,error_message));
              }
           }

         const ENUM_FTS_PARTIAL_EXIT_STATE runtime_state=
            MapRuntimeState(target.state);

         if(m_policy.prevent_state_regression &&
            IsRuntimeRegression(position.partial_exits[i],runtime_state))
           {
            position=original_position;
            return(Reject(position.position_ticket,binding_time,
                          FTS_TP_BIND_ISSUE_STATE_REGRESSION,
                          StringFormat("TP%d binding would regress runtime state.",i+1),
                          result,error_message));
           }

         SFTSPositionPartialExitRuntime runtime;
         runtime.Reset();
         runtime.index=i;
         runtime.state=runtime_state;
         runtime.trigger_risk_reward=target.enabled ? trigger : 0.0;
         runtime.configured_close_percent=
            target.enabled ? target.allocation_percent : 0.0;
         runtime.requested_close_volume=
            target.enabled ? target.planned_volume : 0.0;
         runtime.executed_close_volume=
            target.enabled ? target.completed_volume : 0.0;
         runtime.eligibility_time=target.reached_time;
         runtime.request_time=target.first_completion_time;
         runtime.completion_time=target.completion_time;
         runtime.triggered=
            target.state==FTS_PERSISTED_TARGET_STATE_REACHED ||
            target.state==FTS_PERSISTED_TARGET_STATE_PARTIALLY_COMPLETED ||
            target.state==FTS_PERSISTED_TARGET_STATE_COMPLETED;
         runtime.applied=
            target.state==FTS_PERSISTED_TARGET_STATE_PARTIALLY_COMPLETED ||
            target.state==FTS_PERSISTED_TARGET_STATE_COMPLETED;
         runtime.valid=true;
         runtime.error_message="";

         position.partial_exits[i]=runtime;

         receipt.levels[i].Reset();
         receipt.levels[i].index=i;
         receipt.levels[i].target_number=i+1;
         receipt.levels[i].target_price=target.target_price;
         receipt.levels[i].trigger_risk_reward=trigger;
         receipt.levels[i].allocation_percent=target.allocation_percent;
         receipt.levels[i].planned_volume=target.planned_volume;
         receipt.levels[i].completed_volume=target.completed_volume;
         receipt.levels[i].persisted_state=target.state;
         receipt.levels[i].runtime_state=runtime_state;
         receipt.levels[i].eligibility_time=target.reached_time;
         receipt.levels[i].request_time=target.first_completion_time;
         receipt.levels[i].completion_time=target.completion_time;
         receipt.levels[i].enabled=target.enabled;
         receipt.levels[i].final_target=target.final_target;
         receipt.levels[i].triggered=runtime.triggered;
         receipt.levels[i].applied=runtime.applied;
         receipt.levels[i].valid=true;

         if(!receipt.levels[i].Validate(target_error))
           {
            position=original_position;
            return(Reject(position.position_ticket,binding_time,
                          FTS_TP_BIND_ISSUE_RUNTIME_INVALID,
                          StringFormat("TP%d binding receipt invalid: %s",
                                       i+1,target_error),
                          result,error_message));
           }

         if(target.enabled)
           {
            allocation_total+=target.allocation_percent;
            planned_total+=target.planned_volume;
            completed_total+=target.completed_volume;
            previous_target=target.target_price;
            previous_trigger=trigger;
           }
        }

      if(m_policy.require_full_allocation &&
         MathAbs(allocation_total-100.0)>m_policy.percent_tolerance)
        {
         position=original_position;
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_ALLOCATION_INVALID,
                       "Enabled TP allocation does not total 100 percent.",
                       result,error_message));
        }

      if(planned_total>
         position.initial_volume+m_policy.volume_tolerance ||
         completed_total>
         planned_total+m_policy.volume_tolerance ||
         position.current_volume+completed_total>
         position.initial_volume+m_policy.volume_tolerance)
        {
         position=original_position;
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_VOLUME_INVALID,
                       "TP ladder volumes violate position-volume conservation.",
                       result,error_message));
        }

      string position_error="";
      if(!FTSValidateManagedPosition(position,position_error))
        {
         position=original_position;
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_RUNTIME_INVALID,
                       "Bound managed position is invalid: "+position_error,
                       result,error_message));
        }

      receipt.total_allocation_percent=allocation_total;
      receipt.total_planned_volume=planned_total;
      receipt.total_completed_volume=completed_total;
      receipt.position_runtime_updated=true;
      receipt.broker_operation_performed=false;
      receipt.trading_authority_enabled=false;
      receipt.valid=true;
      receipt.message="Persisted TP1/TP2/TP3 ladder bound to Position Management.";

      string receipt_error="";
      if(!receipt.Validate(receipt_error))
        {
         position=original_position;
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_INTERNAL_FAILURE,
                       "TP ladder binding receipt failed validation: "+
                       receipt_error,result,error_message));
        }

      if(!AppendBindingIdentity(position.position_ticket,
                                record.persistence_fingerprint))
        {
         position=original_position;
         return(Reject(position.position_ticket,binding_time,
                       FTS_TP_BIND_ISSUE_INTERNAL_FAILURE,
                       "Unable to store TP ladder duplicate identity.",
                       result,error_message));
        }

      m_state=FTS_TP_BIND_STATE_BOUND;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.binding_id=receipt.binding_id;
      result.state=FTS_TP_BIND_STATE_BOUND;
      result.issue=FTS_TP_BIND_ISSUE_NONE;
      result.operation_time=binding_time;
      result.accepted=true;
      result.ladder_bound=true;
      result.position_runtime_updated=true;
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;
      result.message="TP1/TP2/TP3 ladder binding completed.";
      result.receipt=receipt;

      if(!BuildOperation(result.operation_id,true,result.issue,
                         binding_time,result.message,
                         result.operation_result,error_message))
        {
         position=original_position;
         return(false);
        }

      result.valid=true;
      return(true);
     }

   bool InvalidateCycle(const ulong cycle_id,
                        const datetime invalidation_time,
                        const string reason,
                        SFTSTPBindResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";

      if(cycle_id==0 || cycle_id!=m_cycle_id)
         return(Reject(0,invalidation_time,
                       FTS_TP_BIND_ISSUE_STALE_CYCLE,
                       "Invalidation references another TP binding cycle.",
                       result,error_message));

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_TP_BIND_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_TP_BIND_STATE_INVALIDATED;
      result.issue=FTS_TP_BIND_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.message=reason;
      if(StringLen(result.message)==0)
         result.message="TP ladder binding cycle invalidated.";
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool IsCycleActive() const { return(m_cycle_active && !m_invalidated); }
   ENUM_FTS_TP_BIND_STATE State() const { return(m_state); }
  };

#endif // FTS_TP_LADDER_BINDING_COORDINATOR_MQH
