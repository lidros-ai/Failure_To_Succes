//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ExecutionOwnershipConsumptionCoordinator.mqh        |
//| Phase:   26 - System Integration                                 |
//| Part:    4E - Ownership, Binding, and Atomic Consumption         |
//+------------------------------------------------------------------+
#ifndef FTS_EXECUTION_OWNERSHIP_CONSUMPTION_COORDINATOR_MQH
#define FTS_EXECUTION_OWNERSHIP_CONSUMPTION_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh>
#include <Failure_To_Success/Core/FTS_ApprovedPlanExecutionRequestAdapter.mqh>
#include <Failure_To_Success/Core/FTS_BrokerConstraintExecutionIntentAdapter.mqh>
#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>

#define FTS_EXECUTION_OWNERSHIP_SCHEMA_VERSION       26045
#define FTS_EXECUTION_OWNERSHIP_MAX_TEXT_LENGTH        256
#define FTS_EXECUTION_OWNERSHIP_PRICE_EPSILON   0.00000001
#define FTS_EXECUTION_OWNERSHIP_VOLUME_EPSILON  0.00000001

enum ENUM_FTS_EXECUTION_OWNERSHIP_STATE
  {
   FTS_EXECUTION_OWNERSHIP_STATE_CREATED=0,
   FTS_EXECUTION_OWNERSHIP_STATE_CONFIGURED,
   FTS_EXECUTION_OWNERSHIP_STATE_CYCLE_ACTIVE,
   FTS_EXECUTION_OWNERSHIP_STATE_BOUND,
   FTS_EXECUTION_OWNERSHIP_STATE_CONSUMED,
   FTS_EXECUTION_OWNERSHIP_STATE_ROLLED_BACK,
   FTS_EXECUTION_OWNERSHIP_STATE_INVALIDATED,
   FTS_EXECUTION_OWNERSHIP_STATE_REJECTED,
   FTS_EXECUTION_OWNERSHIP_STATE_FAILED
  };

enum ENUM_FTS_EXECUTION_OWNERSHIP_ISSUE
  {
   FTS_EXECUTION_OWNERSHIP_ISSUE_NONE=0,
   FTS_EXECUTION_OWNERSHIP_ISSUE_NOT_CONFIGURED,
   FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_POLICY,
   FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_STATE,
   FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_CYCLE,
   FTS_EXECUTION_OWNERSHIP_ISSUE_STALE_CYCLE,
   FTS_EXECUTION_OWNERSHIP_ISSUE_CYCLE_INVALIDATED,
   FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_PLAN,
   FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_NOT_EXECUTABLE,
   FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_ALREADY_BOUND,
   FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_ALREADY_CONSUMED,
   FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_EXECUTION_REQUEST,
   FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_INTENT,
   FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_ID_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_CANDIDATE_ID_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_RISK_DECISION_ID_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_SYMBOL_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_TIMEFRAME_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_DIRECTION_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_ENTRY_PRICE_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_STOP_LOSS_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_TAKE_PROFIT_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_VOLUME_INCREASE,
   FTS_EXECUTION_OWNERSHIP_ISSUE_FINGERPRINT_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_DUPLICATE_BIND,
   FTS_EXECUTION_OWNERSHIP_ISSUE_NO_ACTIVE_BINDING,
   FTS_EXECUTION_OWNERSHIP_ISSUE_BINDING_TOKEN_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_EXECUTION_RECORD,
   FTS_EXECUTION_OWNERSHIP_ISSUE_EXECUTION_NOT_SUCCESSFUL,
   FTS_EXECUTION_OWNERSHIP_ISSUE_EXECUTION_IDENTITY_MISMATCH,
   FTS_EXECUTION_OWNERSHIP_ISSUE_RISK_NOT_CONSUMED,
   FTS_EXECUTION_OWNERSHIP_ISSUE_DUPLICATE_CONSUMPTION,
   FTS_EXECUTION_OWNERSHIP_ISSUE_ROLLBACK_NOT_ALLOWED,
   FTS_EXECUTION_OWNERSHIP_ISSUE_OPERATION_TIME_INVALID,
   FTS_EXECUTION_OWNERSHIP_ISSUE_EXPLICIT_INVALIDATION,
   FTS_EXECUTION_OWNERSHIP_ISSUE_INTERNAL_FAILURE
  };

string FTSExecutionOwnershipStateToString(
   const ENUM_FTS_EXECUTION_OWNERSHIP_STATE state)
  {
   switch(state)
     {
      case FTS_EXECUTION_OWNERSHIP_STATE_CREATED:      return("CREATED");
      case FTS_EXECUTION_OWNERSHIP_STATE_CONFIGURED:   return("CONFIGURED");
      case FTS_EXECUTION_OWNERSHIP_STATE_CYCLE_ACTIVE: return("CYCLE_ACTIVE");
      case FTS_EXECUTION_OWNERSHIP_STATE_BOUND:        return("BOUND");
      case FTS_EXECUTION_OWNERSHIP_STATE_CONSUMED:     return("CONSUMED");
      case FTS_EXECUTION_OWNERSHIP_STATE_ROLLED_BACK:  return("ROLLED_BACK");
      case FTS_EXECUTION_OWNERSHIP_STATE_INVALIDATED:  return("INVALIDATED");
      case FTS_EXECUTION_OWNERSHIP_STATE_REJECTED:     return("REJECTED");
      case FTS_EXECUTION_OWNERSHIP_STATE_FAILED:       return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSExecutionOwnershipIssueToString(
   const ENUM_FTS_EXECUTION_OWNERSHIP_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_EXECUTION_OWNERSHIP_ISSUE_NONE:                          return("NONE");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_NOT_CONFIGURED:                return("NOT_CONFIGURED");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_POLICY:                return("INVALID_POLICY");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_STATE:                 return("INVALID_STATE");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_CYCLE:                 return("INVALID_CYCLE");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_STALE_CYCLE:                   return("STALE_CYCLE");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_CYCLE_INVALIDATED:             return("CYCLE_INVALIDATED");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_PLAN:                  return("INVALID_PLAN");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_NOT_EXECUTABLE:           return("PLAN_NOT_EXECUTABLE");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_ALREADY_BOUND:            return("PLAN_ALREADY_BOUND");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_ALREADY_CONSUMED:         return("PLAN_ALREADY_CONSUMED");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_EXECUTION_REQUEST:     return("INVALID_EXECUTION_REQUEST");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_INTENT:                return("INVALID_INTENT");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_ID_MISMATCH:              return("PLAN_ID_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_CANDIDATE_ID_MISMATCH:         return("CANDIDATE_ID_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_RISK_DECISION_ID_MISMATCH:     return("RISK_DECISION_ID_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_SYMBOL_MISMATCH:               return("SYMBOL_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_TIMEFRAME_MISMATCH:            return("TIMEFRAME_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_DIRECTION_MISMATCH:            return("DIRECTION_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_ENTRY_PRICE_MISMATCH:          return("ENTRY_PRICE_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_STOP_LOSS_MISMATCH:            return("STOP_LOSS_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_TAKE_PROFIT_MISMATCH:          return("TAKE_PROFIT_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_VOLUME_INCREASE:               return("VOLUME_INCREASE");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_FINGERPRINT_MISMATCH:          return("FINGERPRINT_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_DUPLICATE_BIND:                return("DUPLICATE_BIND");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_NO_ACTIVE_BINDING:             return("NO_ACTIVE_BINDING");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_BINDING_TOKEN_MISMATCH:        return("BINDING_TOKEN_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_EXECUTION_RECORD:      return("INVALID_EXECUTION_RECORD");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_EXECUTION_NOT_SUCCESSFUL:      return("EXECUTION_NOT_SUCCESSFUL");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_EXECUTION_IDENTITY_MISMATCH:   return("EXECUTION_IDENTITY_MISMATCH");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_RISK_NOT_CONSUMED:             return("RISK_NOT_CONSUMED");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_DUPLICATE_CONSUMPTION:        return("DUPLICATE_CONSUMPTION");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_ROLLBACK_NOT_ALLOWED:          return("ROLLBACK_NOT_ALLOWED");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_OPERATION_TIME_INVALID:        return("OPERATION_TIME_INVALID");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_EXPLICIT_INVALIDATION:         return("EXPLICIT_INVALIDATION");
      case FTS_EXECUTION_OWNERSHIP_ISSUE_INTERNAL_FAILURE:              return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

string FTSExecutionOwnershipTrimText(const string value,const int maximum_length)
  {
   if(maximum_length<=0) return("");
   if(StringLen(value)<=maximum_length) return(value);
   return(StringSubstr(value,0,maximum_length));
  }

struct SFTSExecutionOwnershipPolicy
  {
   double price_tolerance;
   double volume_tolerance;
   bool require_plan_fingerprint;
   bool require_unbound_plan;
   bool require_unconsumed_plan;
   bool require_exact_identity;
   bool require_exact_prices;
   bool prevent_volume_increase;
   bool require_successful_execution_record;
   bool require_execution_risk_consumption;
   bool allow_rollback_before_consumption;
   bool reject_duplicate_bind;
   bool reject_duplicate_consumption;
   bool valid;

   void Reset()
     {
      price_tolerance=FTS_EXECUTION_OWNERSHIP_PRICE_EPSILON;
      volume_tolerance=FTS_EXECUTION_OWNERSHIP_VOLUME_EPSILON;
      require_plan_fingerprint=true;
      require_unbound_plan=true;
      require_unconsumed_plan=true;
      require_exact_identity=true;
      require_exact_prices=true;
      prevent_volume_increase=true;
      require_successful_execution_record=true;
      require_execution_risk_consumption=true;
      allow_rollback_before_consumption=true;
      reject_duplicate_bind=true;
      reject_duplicate_consumption=true;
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
         error_message="Execution ownership policy is not marked valid.";
         return(false);
        }
      if(!MathIsValidNumber(price_tolerance) || price_tolerance<0.0 ||
         !MathIsValidNumber(volume_tolerance) || volume_tolerance<0.0)
        {
         error_message="Execution ownership tolerances are invalid.";
         return(false);
        }
      if(!require_plan_fingerprint || !require_unbound_plan ||
         !require_unconsumed_plan || !require_exact_identity ||
         !require_exact_prices || !prevent_volume_increase ||
         !require_successful_execution_record ||
         !require_execution_risk_consumption ||
         !allow_rollback_before_consumption ||
         !reject_duplicate_bind || !reject_duplicate_consumption)
        {
         error_message="Execution ownership policy weakens mandatory fail-closed controls.";
         return(false);
        }
      return(true);
     }
  };

struct SFTSExecutionOwnershipReceipt
  {
   int schema_version;
   ulong binding_token;
   ulong ownership_cycle_id;
   ulong approved_plan_id;
   ulong execution_request_id;
   ulong intent_id;
   ulong candidate_id;
   ulong risk_decision_id;
   datetime binding_time;
   datetime consumption_time;
   string approved_plan_fingerprint;
   bool bound;
   bool consumed;
   bool rolled_back;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_EXECUTION_OWNERSHIP_SCHEMA_VERSION;
      binding_token=0;
      ownership_cycle_id=0;
      approved_plan_id=0;
      execution_request_id=0;
      intent_id=0;
      candidate_id=0;
      risk_decision_id=0;
      binding_time=0;
      consumption_time=0;
      approved_plan_fingerprint="";
      bound=false;
      consumed=false;
      rolled_back=false;
      valid=false;
      message="";
      error_message="";
     }

   bool IsActive() const
     {
      return(valid && bound && !consumed && !rolled_back &&
             binding_token>0 && approved_plan_id>0 && intent_id>0);
     }

   bool IsConsumed() const
     {
      return(valid && bound && consumed && !rolled_back &&
             consumption_time>=binding_time);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";
      if(!valid)
        {
         validation_error="Ownership receipt is not marked valid.";
         return(false);
        }
      if(schema_version!=FTS_EXECUTION_OWNERSHIP_SCHEMA_VERSION ||
         binding_token==0 || ownership_cycle_id==0 ||
         approved_plan_id==0 || execution_request_id==0 ||
         intent_id==0 || candidate_id==0 || risk_decision_id==0 ||
         binding_time<=0 || StringLen(approved_plan_fingerprint)==0)
        {
         validation_error="Ownership receipt identity is invalid.";
         return(false);
        }
      if(!bound)
        {
         validation_error="Ownership receipt is not bound.";
         return(false);
        }
      if(consumed && (rolled_back || consumption_time<binding_time))
        {
         validation_error="Consumed ownership receipt is inconsistent.";
         return(false);
        }
      if(rolled_back && consumed)
        {
         validation_error="Rolled-back ownership receipt is consumed.";
         return(false);
        }
      return(true);
     }
  };

struct SFTSExecutionOwnershipResult
  {
   int schema_version;
   ulong operation_id;
   ulong ownership_cycle_id;
   ulong approved_plan_id;
   ulong binding_token;
   ENUM_FTS_EXECUTION_OWNERSHIP_STATE state;
   ENUM_FTS_EXECUTION_OWNERSHIP_ISSUE issue;
   datetime operation_time;
   bool accepted;
   bool plan_bound;
   bool plan_consumed;
   bool rollback_completed;
   bool broker_operation_performed;
   bool valid;
   string message;
   string error_message;
   SFTSExecutionOwnershipReceipt receipt;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_EXECUTION_OWNERSHIP_SCHEMA_VERSION;
      operation_id=0;
      ownership_cycle_id=0;
      approved_plan_id=0;
      binding_token=0;
      state=FTS_EXECUTION_OWNERSHIP_STATE_CREATED;
      issue=FTS_EXECUTION_OWNERSHIP_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      plan_bound=false;
      plan_consumed=false;
      rollback_completed=false;
      broker_operation_performed=false;
      valid=false;
      message="";
      error_message="";
      receipt.Reset();
      operation_result.Reset();
     }

   bool IsBound() const
     {
      return(valid && accepted && plan_bound && !plan_consumed &&
             !rollback_completed && !broker_operation_performed &&
             state==FTS_EXECUTION_OWNERSHIP_STATE_BOUND &&
             issue==FTS_EXECUTION_OWNERSHIP_ISSUE_NONE);
     }

   bool IsConsumed() const
     {
      return(valid && accepted && plan_bound && plan_consumed &&
             !rollback_completed && !broker_operation_performed &&
             state==FTS_EXECUTION_OWNERSHIP_STATE_CONSUMED &&
             issue==FTS_EXECUTION_OWNERSHIP_ISSUE_NONE);
     }
  };

class CFTSExecutionOwnershipConsumptionCoordinator
  {
private:
   SFTSExecutionOwnershipPolicy m_policy;
   SFTSExecutionOwnershipReceipt m_receipt;
   ENUM_FTS_EXECUTION_OWNERSHIP_STATE m_state;
   ulong m_cycle_id;
   ulong m_next_operation_id;
   ulong m_next_binding_token;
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

   ulong NextBindingToken()
     {
      if(m_next_binding_token==0) m_next_binding_token=1;
      const ulong value=m_next_binding_token++;
      if(m_next_binding_token==0) m_next_binding_token=1;
      return(value);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_EXECUTION_OWNERSHIP_ISSUE issue,
                       const datetime operation_time,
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
               operation_id,m_cycle_id,0,m_cycle_id,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               FTS_OPERATION_COMPONENT_EXECUTION,
               operation_time,0,message,operation_result,operation_error))
           {
            error_message=operation_error;
            return(false);
           }
         return(true);
        }

      if(!FTSBuildSafetyRejectionResult(
            operation_id,m_cycle_id,0,m_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_EXECUTION,
            operation_time,0,(int)issue,
            "execution_ownership_consumption",
            message,operation_result,operation_error))
        {
         error_message=operation_error;
         return(false);
        }
      return(true);
     }

   bool Reject(const ulong approved_plan_id,
               const datetime operation_time,
               const ENUM_FTS_EXECUTION_OWNERSHIP_ISSUE issue,
               const string message,
               SFTSExecutionOwnershipResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_EXECUTION_OWNERSHIP_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.ownership_cycle_id=(m_cycle_id==0 ? 1 : m_cycle_id);
      result.approved_plan_id=(approved_plan_id==0 ? 1 : approved_plan_id);
      result.binding_token=m_receipt.binding_token;
      result.state=FTS_EXECUTION_OWNERSHIP_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time<=0 ? TimeLocal() : operation_time);
      result.message=FTSExecutionOwnershipTrimText(
         message,FTS_EXECUTION_OWNERSHIP_MAX_TEXT_LENGTH);
      result.error_message=FTSExecutionOwnershipIssueToString(issue);
      result.receipt=m_receipt;

      if(!BuildOperation(result.operation_id,false,issue,result.operation_time,
                         result.message,result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool DirectionMatches(const SFTSApprovedTradePlan &plan,
                         const SFTSExecutionIntent &intent)
     {
      if(plan.direction==FTS_APPROVED_DIRECTION_BUY)
         return(intent.direction==FTS_ENTRY_BUY);
      if(plan.direction==FTS_APPROVED_DIRECTION_SELL)
         return(intent.direction==FTS_ENTRY_SELL);
      return(false);
     }

   bool ValidateBindingContracts(
      const SFTSApprovedTradePlan &plan,
      const SFTSApprovedPlanExecutionRequest &request,
      const SFTSExecutionIntent &intent,
      const datetime binding_time,
      ENUM_FTS_EXECUTION_OWNERSHIP_ISSUE &issue,
      string &message)
     {
      issue=FTS_EXECUTION_OWNERSHIP_ISSUE_NONE;
      message="";

      string plan_error="";
      if(!plan.Validate(plan_error))
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_PLAN;
         message="Approved plan is invalid: "+plan_error;
         return(false);
        }

      if(m_policy.require_unbound_plan && plan.execution_bound)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_ALREADY_BOUND;
         message="Approved plan is already execution-bound.";
         return(false);
        }

      if(m_policy.require_unconsumed_plan && plan.consumed)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_ALREADY_CONSUMED;
         message="Approved plan is already consumed.";
         return(false);
        }

      if(!plan.IsExecutable(binding_time))
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_NOT_EXECUTABLE;
         message="Approved plan is not executable at binding time.";
         return(false);
        }

      if(m_policy.require_plan_fingerprint)
        {
         CFTSApprovedTradePlanValidator validator;
         if(!validator.VerifyFingerprint(plan,plan_error))
           {
            issue=FTS_EXECUTION_OWNERSHIP_ISSUE_FINGERPRINT_MISMATCH;
            message=plan_error;
            return(false);
           }
      }

      string request_error="";
      if(!request.Validate(request_error))
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_EXECUTION_REQUEST;
         message="Execution request is invalid: "+request_error;
         return(false);
        }

      string intent_error="";
      SFTSExecutionIntent mutable_intent=intent;
      if(!FTSValidateExecutionIntent(mutable_intent,intent_error))
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_INTENT;
         message="Execution intent is invalid: "+intent_error;
         return(false);
        }

      if(request.approved_plan_id!=plan.approved_plan_id)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_PLAN_ID_MISMATCH;
         message="Execution request references another approved plan.";
         return(false);
        }

      if(request.candidate_id!=plan.candidate_id ||
         intent.candidate_id!=plan.candidate_id)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_CANDIDATE_ID_MISMATCH;
         message="Candidate identity differs across plan, request, and intent.";
         return(false);
        }

      if(request.risk_decision_id!=plan.risk_decision_id ||
         intent.risk_decision_id!=plan.risk_decision_id)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_RISK_DECISION_ID_MISMATCH;
         message="Risk Decision identity differs across ownership contracts.";
         return(false);
        }

      if(request.symbol!=plan.symbol || intent.symbol!=plan.symbol)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_SYMBOL_MISMATCH;
         message="Symbol differs across plan, request, and intent.";
         return(false);
        }

      if(request.timeframe!=plan.timeframe || intent.timeframe!=plan.timeframe)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_TIMEFRAME_MISMATCH;
         message="Timeframe differs across plan, request, and intent.";
         return(false);
        }

      if(request.direction!=plan.direction || !DirectionMatches(plan,intent))
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_DIRECTION_MISMATCH;
         message="Direction differs across plan, request, and intent.";
         return(false);
        }

      if(MathAbs(request.entry_price-plan.entry_price)>m_policy.price_tolerance ||
         MathAbs(intent.requested_entry_price-plan.entry_price)>m_policy.price_tolerance)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_ENTRY_PRICE_MISMATCH;
         message="Entry price differs across plan, request, and intent.";
         return(false);
        }

      if(MathAbs(request.stop_loss_price-plan.stop_loss_price)>m_policy.price_tolerance ||
         MathAbs(intent.stop_loss_price-plan.stop_loss_price)>m_policy.price_tolerance)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_STOP_LOSS_MISMATCH;
         message="Stop Loss differs across plan, request, and intent.";
         return(false);
        }

      if(MathAbs(request.target_prices[0]-plan.targets[0].price)>
            m_policy.price_tolerance ||
         MathAbs(intent.take_profit_price-plan.targets[0].price)>
            m_policy.price_tolerance)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_TAKE_PROFIT_MISMATCH;
         message="TP1 differs across plan, request, and intent.";
         return(false);
        }

      if(m_policy.prevent_volume_increase &&
         intent.approved_volume>plan.approved_volume+m_policy.volume_tolerance)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_VOLUME_INCREASE;
         message="Execution intent volume exceeds Risk-approved volume.";
         return(false);
        }

      if(request.approved_plan_fingerprint!=plan.plan_fingerprint)
        {
         issue=FTS_EXECUTION_OWNERSHIP_ISSUE_FINGERPRINT_MISMATCH;
         message="Execution request fingerprint differs from approved plan.";
         return(false);
        }

      return(true);
     }

public:
   CFTSExecutionOwnershipConsumptionCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_receipt.Reset();
      m_state=FTS_EXECUTION_OWNERSHIP_STATE_CREATED;
      m_cycle_id=0;
      m_next_operation_id=1;
      m_next_binding_token=1;
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
     }

   bool Configure(const SFTSExecutionOwnershipPolicy &policy,
                  string &error_message)
     {
      error_message="";
      string policy_error="";
      if(!policy.Validate(policy_error))
        {
         m_state=FTS_EXECUTION_OWNERSHIP_STATE_FAILED;
         error_message=policy_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;
      m_state=FTS_EXECUTION_OWNERSHIP_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong ownership_cycle_id,
                   const datetime cycle_start_time,
                   SFTSExecutionOwnershipResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(ownership_cycle_id==0 ? 1 : ownership_cycle_id);
      const datetime safe_time=(cycle_start_time<=0 ? TimeLocal() : cycle_start_time);

      if(!m_configured)
         return(Reject(safe_cycle,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_NOT_CONFIGURED,
                       "Execution ownership coordinator is not configured.",
                       result,error_message));

      if(ownership_cycle_id==0 || cycle_start_time<=0)
         return(Reject(safe_cycle,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_CYCLE,
                       "Execution ownership cycle identity is invalid.",
                       result,error_message));

      m_cycle_id=ownership_cycle_id;
      m_receipt.Reset();
      m_cycle_active=true;
      m_invalidated=false;
      m_state=FTS_EXECUTION_OWNERSHIP_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.ownership_cycle_id=m_cycle_id;
      result.approved_plan_id=m_cycle_id;
      result.state=FTS_EXECUTION_OWNERSHIP_STATE_CYCLE_ACTIVE;
      result.issue=FTS_EXECUTION_OWNERSHIP_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.message="Execution ownership cycle started.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         cycle_start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool BindExecutionIntent(
      SFTSApprovedTradePlan &approved_plan,
      const SFTSApprovedPlanExecutionRequest &execution_request,
      const SFTSExecutionIntent &intent,
      const datetime binding_time,
      SFTSExecutionOwnershipResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_plan=(approved_plan.approved_plan_id==0 ?
                             1 : approved_plan.approved_plan_id);
      const datetime safe_time=(binding_time<=0 ? TimeLocal() : binding_time);

      if(!m_configured)
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_NOT_CONFIGURED,
                       "Execution ownership coordinator is not configured.",
                       result,error_message));

      if(!m_cycle_active)
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_STATE,
                       "No active execution ownership cycle exists.",
                       result,error_message));

      if(m_invalidated)
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_CYCLE_INVALIDATED,
                       "Execution ownership cycle is invalidated.",
                       result,error_message));

      if(m_policy.reject_duplicate_bind && m_receipt.IsActive())
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_DUPLICATE_BIND,
                       "The active cycle already owns a bound execution intent.",
                       result,error_message));

      if(binding_time<=0)
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_OPERATION_TIME_INVALID,
                       "Execution binding time is invalid.",
                       result,error_message));

      ENUM_FTS_EXECUTION_OWNERSHIP_ISSUE validation_issue=
         FTS_EXECUTION_OWNERSHIP_ISSUE_NONE;
      string validation_message="";

      if(!ValidateBindingContracts(
            approved_plan,execution_request,intent,binding_time,
            validation_issue,validation_message))
         return(Reject(safe_plan,binding_time,validation_issue,
                       validation_message,result,error_message));

      SFTSApprovedTradePlan original_plan=approved_plan;

      approved_plan.execution_bound=true;
      approved_plan.state=FTS_APPROVED_PLAN_STATE_EXECUTION_BOUND;

      string bound_plan_error="";
      if(!approved_plan.Validate(bound_plan_error))
        {
         approved_plan=original_plan;
         return(Reject(safe_plan,binding_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_INTERNAL_FAILURE,
                       "Execution-bound plan validation failed: "+bound_plan_error,
                       result,error_message));
        }

      m_receipt.Reset();
      m_receipt.binding_token=NextBindingToken();
      m_receipt.ownership_cycle_id=m_cycle_id;
      m_receipt.approved_plan_id=approved_plan.approved_plan_id;
      m_receipt.execution_request_id=execution_request.request_id;
      m_receipt.intent_id=intent.intent_id;
      m_receipt.candidate_id=approved_plan.candidate_id;
      m_receipt.risk_decision_id=approved_plan.risk_decision_id;
      m_receipt.binding_time=binding_time;
      m_receipt.approved_plan_fingerprint=approved_plan.plan_fingerprint;
      m_receipt.bound=true;
      m_receipt.consumed=false;
      m_receipt.rolled_back=false;
      m_receipt.valid=true;
      m_receipt.message="Approved plan atomically bound to execution intent.";

      string receipt_error="";
      if(!m_receipt.Validate(receipt_error))
        {
         approved_plan=original_plan;
         m_receipt.Reset();
         return(Reject(safe_plan,binding_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_INTERNAL_FAILURE,
                       "Ownership receipt validation failed: "+receipt_error,
                       result,error_message));
        }

      m_state=FTS_EXECUTION_OWNERSHIP_STATE_BOUND;

      result.operation_id=NextOperationId();
      result.ownership_cycle_id=m_cycle_id;
      result.approved_plan_id=approved_plan.approved_plan_id;
      result.binding_token=m_receipt.binding_token;
      result.state=FTS_EXECUTION_OWNERSHIP_STATE_BOUND;
      result.issue=FTS_EXECUTION_OWNERSHIP_ISSUE_NONE;
      result.operation_time=binding_time;
      result.accepted=true;
      result.plan_bound=true;
      result.plan_consumed=false;
      result.rollback_completed=false;
      result.broker_operation_performed=false;
      result.message="Execution ownership committed; plan is bound but not consumed.";
      result.receipt=m_receipt;

      if(!BuildOperation(result.operation_id,true,result.issue,binding_time,
                         result.message,result.operation_result,error_message))
        {
         approved_plan=original_plan;
         m_receipt.Reset();
         m_state=FTS_EXECUTION_OWNERSHIP_STATE_CYCLE_ACTIVE;
         return(false);
        }

      result.valid=true;
      return(true);
     }

   bool CommitConsumption(
      SFTSApprovedTradePlan &approved_plan,
      const ulong binding_token,
      const SFTSExecutionRecord &execution_record,
      const datetime consumption_time,
      SFTSExecutionOwnershipResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_plan=(approved_plan.approved_plan_id==0 ?
                             1 : approved_plan.approved_plan_id);
      const datetime safe_time=(consumption_time<=0 ?
                                TimeLocal() : consumption_time);

      if(!m_configured)
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_NOT_CONFIGURED,
                       "Execution ownership coordinator is not configured.",
                       result,error_message));

      if(m_policy.reject_duplicate_consumption && m_receipt.IsConsumed())
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_DUPLICATE_CONSUMPTION,
                       "Approved plan consumption was already committed.",
                       result,error_message));

      if(!m_receipt.IsActive())
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_NO_ACTIVE_BINDING,
                       "No active execution binding exists.",
                       result,error_message));

      if(binding_token==0 || binding_token!=m_receipt.binding_token)
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_BINDING_TOKEN_MISMATCH,
                       "Binding token does not match active ownership.",
                       result,error_message));

      if(consumption_time<=0 || consumption_time<m_receipt.binding_time)
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_OPERATION_TIME_INVALID,
                       "Plan consumption time is invalid.",
                       result,error_message));

      if(!approved_plan.execution_bound ||
         approved_plan.state!=FTS_APPROVED_PLAN_STATE_EXECUTION_BOUND ||
         approved_plan.approved_plan_id!=m_receipt.approved_plan_id)
         return(Reject(safe_plan,consumption_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_NO_ACTIVE_BINDING,
                       "Approved plan does not match active bound ownership.",
                       result,error_message));

      if(approved_plan.consumed)
         return(Reject(safe_plan,consumption_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_DUPLICATE_CONSUMPTION,
                       "Approved plan is already consumed.",
                       result,error_message));

      if(!execution_record.valid || execution_record.record_id==0 ||
         !execution_record.intent.valid ||
         !execution_record.execution_result.valid)
         return(Reject(safe_plan,consumption_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_INVALID_EXECUTION_RECORD,
                       "Execution record is structurally invalid.",
                       result,error_message));

      if(m_policy.require_successful_execution_record &&
         !execution_record.execution_result.successful)
         return(Reject(safe_plan,consumption_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_EXECUTION_NOT_SUCCESSFUL,
                       "Execution record does not prove successful broker acceptance.",
                       result,error_message));

      if(execution_record.intent.intent_id!=m_receipt.intent_id ||
         execution_record.intent.candidate_id!=m_receipt.candidate_id ||
         execution_record.intent.risk_decision_id!=m_receipt.risk_decision_id)
         return(Reject(safe_plan,consumption_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_EXECUTION_IDENTITY_MISMATCH,
                       "Execution record does not match bound ownership identity.",
                       result,error_message));

      if(m_policy.require_execution_risk_consumption &&
         !execution_record.risk_approval_consumed)
         return(Reject(safe_plan,consumption_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_RISK_NOT_CONSUMED,
                       "Execution record did not consume Risk approval.",
                       result,error_message));

      SFTSApprovedTradePlan original_plan=approved_plan;
      SFTSExecutionOwnershipReceipt original_receipt=m_receipt;

      approved_plan.execution_bound=true;
      approved_plan.consumed=true;
      approved_plan.risk_consumed=true;
      approved_plan.state=FTS_APPROVED_PLAN_STATE_CONSUMED;

      string consumed_plan_error="";
      if(!approved_plan.Validate(consumed_plan_error))
        {
         approved_plan=original_plan;
         return(Reject(safe_plan,consumption_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_INTERNAL_FAILURE,
                       "Consumed plan validation failed: "+consumed_plan_error,
                       result,error_message));
        }

      m_receipt.consumed=true;
      m_receipt.consumption_time=consumption_time;
      m_receipt.message="Execution succeeded; approved plan atomically consumed.";

      string receipt_error="";
      if(!m_receipt.Validate(receipt_error))
        {
         approved_plan=original_plan;
         m_receipt=original_receipt;
         return(Reject(safe_plan,consumption_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_INTERNAL_FAILURE,
                       "Consumed receipt validation failed: "+receipt_error,
                       result,error_message));
        }

      m_state=FTS_EXECUTION_OWNERSHIP_STATE_CONSUMED;

      result.operation_id=NextOperationId();
      result.ownership_cycle_id=m_cycle_id;
      result.approved_plan_id=approved_plan.approved_plan_id;
      result.binding_token=m_receipt.binding_token;
      result.state=FTS_EXECUTION_OWNERSHIP_STATE_CONSUMED;
      result.issue=FTS_EXECUTION_OWNERSHIP_ISSUE_NONE;
      result.operation_time=consumption_time;
      result.accepted=true;
      result.plan_bound=true;
      result.plan_consumed=true;
      result.rollback_completed=false;
      result.broker_operation_performed=false;
      result.message="Approved trade plan consumption committed atomically.";
      result.receipt=m_receipt;

      if(!BuildOperation(result.operation_id,true,result.issue,
                         consumption_time,result.message,
                         result.operation_result,error_message))
        {
         approved_plan=original_plan;
         m_receipt=original_receipt;
         m_state=FTS_EXECUTION_OWNERSHIP_STATE_BOUND;
         return(false);
        }

      result.valid=true;
      return(true);
     }

   bool RollbackBinding(
      SFTSApprovedTradePlan &approved_plan,
      const ulong binding_token,
      const datetime rollback_time,
      const string reason,
      SFTSExecutionOwnershipResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_plan=(approved_plan.approved_plan_id==0 ?
                             1 : approved_plan.approved_plan_id);
      const datetime safe_time=(rollback_time<=0 ? TimeLocal() : rollback_time);

      if(!m_configured)
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_NOT_CONFIGURED,
                       "Execution ownership coordinator is not configured.",
                       result,error_message));

      if(!m_policy.allow_rollback_before_consumption ||
         !m_receipt.IsActive() || approved_plan.consumed)
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_ROLLBACK_NOT_ALLOWED,
                       "Execution binding cannot be rolled back.",
                       result,error_message));

      if(binding_token==0 || binding_token!=m_receipt.binding_token)
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_BINDING_TOKEN_MISMATCH,
                       "Rollback token does not match active ownership.",
                       result,error_message));

      if(rollback_time<=0 || rollback_time<m_receipt.binding_time)
         return(Reject(safe_plan,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_OPERATION_TIME_INVALID,
                       "Rollback time is invalid.",
                       result,error_message));

      SFTSApprovedTradePlan original_plan=approved_plan;
      SFTSExecutionOwnershipReceipt original_receipt=m_receipt;

      approved_plan.execution_bound=false;
      approved_plan.state=FTS_APPROVED_PLAN_STATE_APPROVED;

      string plan_error="";
      if(!approved_plan.Validate(plan_error))
        {
         approved_plan=original_plan;
         return(Reject(safe_plan,rollback_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_INTERNAL_FAILURE,
                       "Rolled-back plan validation failed: "+plan_error,
                       result,error_message));
        }

      m_receipt.rolled_back=true;
      m_receipt.message=FTSExecutionOwnershipTrimText(
         reason,FTS_EXECUTION_OWNERSHIP_MAX_TEXT_LENGTH);
      if(StringLen(m_receipt.message)==0)
         m_receipt.message="Execution binding rolled back before consumption.";

      string receipt_error="";
      if(!m_receipt.Validate(receipt_error))
        {
         approved_plan=original_plan;
         m_receipt=original_receipt;
         return(Reject(safe_plan,rollback_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_INTERNAL_FAILURE,
                       "Rolled-back receipt validation failed: "+receipt_error,
                       result,error_message));
        }

      m_cycle_active=false;
      m_state=FTS_EXECUTION_OWNERSHIP_STATE_ROLLED_BACK;

      result.operation_id=NextOperationId();
      result.ownership_cycle_id=m_cycle_id;
      result.approved_plan_id=approved_plan.approved_plan_id;
      result.binding_token=m_receipt.binding_token;
      result.state=FTS_EXECUTION_OWNERSHIP_STATE_ROLLED_BACK;
      result.issue=FTS_EXECUTION_OWNERSHIP_ISSUE_NONE;
      result.operation_time=rollback_time;
      result.accepted=true;
      result.plan_bound=false;
      result.plan_consumed=false;
      result.rollback_completed=true;
      result.broker_operation_performed=false;
      result.message=m_receipt.message;
      result.receipt=m_receipt;

      if(!BuildOperation(result.operation_id,true,result.issue,rollback_time,
                         result.message,result.operation_result,error_message))
        {
         approved_plan=original_plan;
         m_receipt=original_receipt;
         m_cycle_active=true;
         m_state=FTS_EXECUTION_OWNERSHIP_STATE_BOUND;
         return(false);
        }

      result.valid=true;
      return(true);
     }

   bool InvalidateCycle(const ulong ownership_cycle_id,
                        const datetime invalidation_time,
                        const string reason,
                        SFTSExecutionOwnershipResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(ownership_cycle_id==0 ? 1 : ownership_cycle_id);
      const datetime safe_time=(invalidation_time<=0 ? TimeLocal() : invalidation_time);

      if(!m_configured)
         return(Reject(safe_cycle,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_NOT_CONFIGURED,
                       "Execution ownership coordinator is not configured.",
                       result,error_message));

      if(ownership_cycle_id==0 || ownership_cycle_id!=m_cycle_id)
         return(Reject(safe_cycle,safe_time,
                       FTS_EXECUTION_OWNERSHIP_ISSUE_STALE_CYCLE,
                       "Invalidation references a non-active ownership cycle.",
                       result,error_message));

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_EXECUTION_OWNERSHIP_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.ownership_cycle_id=m_cycle_id;
      result.approved_plan_id=(m_receipt.approved_plan_id==0 ?
                               m_cycle_id : m_receipt.approved_plan_id);
      result.binding_token=m_receipt.binding_token;
      result.state=FTS_EXECUTION_OWNERSHIP_STATE_INVALIDATED;
      result.issue=FTS_EXECUTION_OWNERSHIP_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.plan_bound=m_receipt.IsActive();
      result.plan_consumed=m_receipt.IsConsumed();
      result.message=FTSExecutionOwnershipTrimText(
         reason,FTS_EXECUTION_OWNERSHIP_MAX_TEXT_LENGTH);
      if(StringLen(result.message)==0)
         result.message="Execution ownership cycle invalidated.";
      result.error_message="EXPLICIT_INVALIDATION";
      result.receipt=m_receipt;

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool HasActiveBinding() const { return(m_receipt.IsActive()); }
   bool IsConsumed() const { return(m_receipt.IsConsumed()); }
   ulong ActiveBindingToken() const { return(m_receipt.binding_token); }
   ENUM_FTS_EXECUTION_OWNERSHIP_STATE State() const { return(m_state); }
  };

#endif // FTS_EXECUTION_OWNERSHIP_CONSUMPTION_COORDINATOR_MQH
