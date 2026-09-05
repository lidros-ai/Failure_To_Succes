//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ApprovedPlanExecutionRequestAdapter.mqh             |
//| Phase:   26 - System Integration                                 |
//| Part:    4C - Approved Plan to Execution Request Adapter         |
//+------------------------------------------------------------------+
#ifndef FTS_APPROVED_PLAN_EXECUTION_REQUEST_ADAPTER_MQH
#define FTS_APPROVED_PLAN_EXECUTION_REQUEST_ADAPTER_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh>
#include <Failure_To_Success/Core/FTS_ExecutionPlanIntegrity.mqh>

#define FTS_APPROVED_PLAN_EXECUTION_REQUEST_SCHEMA_VERSION 26043
#define FTS_APPROVED_PLAN_EXECUTION_REQUEST_MAX_TEXT_LENGTH 256

enum ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE
  {
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_CREATED=0,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_CONFIGURED,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_CYCLE_ACTIVE,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_REQUEST_BUILT,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_INVALIDATED,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_REJECTED,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_FAILED
  };

enum ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE
  {
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_NONE=0,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_NOT_CONFIGURED,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INVALID_POLICY,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INVALID_STATE,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INVALID_CYCLE,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_STALE_CYCLE,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_CYCLE_INVALIDATED,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_DUPLICATE_REQUEST,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INVALID_PLAN,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INTEGRITY_REJECTED,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_REQUEST_BUILD_FAILED,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_EXPLICIT_INVALIDATION,
   FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INTERNAL_FAILURE
  };

string FTSApprovedPlanExecutionAdapterStateToString(
   const ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE state)
  {
   switch(state)
     {
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_CREATED:       return("CREATED");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_CONFIGURED:    return("CONFIGURED");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_CYCLE_ACTIVE:  return("CYCLE_ACTIVE");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_REQUEST_BUILT: return("REQUEST_BUILT");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_INVALIDATED:   return("INVALIDATED");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_REJECTED:      return("REJECTED");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_FAILED:        return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSApprovedPlanExecutionAdapterIssueToString(
   const ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_NONE:                  return("NONE");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_NOT_CONFIGURED:        return("NOT_CONFIGURED");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INVALID_POLICY:        return("INVALID_POLICY");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INVALID_STATE:         return("INVALID_STATE");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INVALID_CYCLE:         return("INVALID_CYCLE");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_STALE_CYCLE:           return("STALE_CYCLE");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_CYCLE_INVALIDATED:     return("CYCLE_INVALIDATED");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_DUPLICATE_REQUEST:     return("DUPLICATE_REQUEST");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INVALID_PLAN:          return("INVALID_PLAN");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INTEGRITY_REJECTED:    return("INTEGRITY_REJECTED");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_REQUEST_BUILD_FAILED:  return("REQUEST_BUILD_FAILED");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_EXPLICIT_INVALIDATION: return("EXPLICIT_INVALIDATION");
      case FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INTERNAL_FAILURE:      return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

struct SFTSApprovedPlanExecutionRequest
  {
   int schema_version;
   ulong request_id;
   ulong adapter_cycle_id;
   ulong approved_plan_id;
   ulong analysis_cycle_id;
   ulong confirmation_id;
   ulong candidate_id;
   ulong risk_decision_id;

   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_APPROVED_TRADE_DIRECTION direction;
   ENUM_FTS_APPROVED_ORDER_STYLE order_style;

   double entry_price;
   double stop_loss_price;
   double target_prices[FTS_APPROVED_TRADE_PLAN_TARGET_COUNT];
   double target_allocations[FTS_APPROVED_TRADE_PLAN_TARGET_COUNT];
   double approved_volume;
   double approved_monetary_risk;
   double approved_risk_percent;

   datetime expiration_time;
   datetime request_created_time;

   string configuration_fingerprint;
   string approved_plan_fingerprint;

   bool integrity_approved;
   bool broker_request_construction_allowed;
   bool broker_request_built;
   bool order_check_performed;
   bool order_send_performed;
   bool execution_authority_granted;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_APPROVED_PLAN_EXECUTION_REQUEST_SCHEMA_VERSION;
      request_id=0;
      adapter_cycle_id=0;
      approved_plan_id=0;
      analysis_cycle_id=0;
      confirmation_id=0;
      candidate_id=0;
      risk_decision_id=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      direction=FTS_APPROVED_DIRECTION_NONE;
      order_style=FTS_APPROVED_ORDER_STYLE_NONE;
      entry_price=0.0;
      stop_loss_price=0.0;
      for(int i=0;i<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;i++)
        {
         target_prices[i]=0.0;
         target_allocations[i]=0.0;
        }
      approved_volume=0.0;
      approved_monetary_risk=0.0;
      approved_risk_percent=0.0;
      expiration_time=0;
      request_created_time=0;
      configuration_fingerprint="";
      approved_plan_fingerprint="";
      integrity_approved=false;
      broker_request_construction_allowed=false;
      broker_request_built=false;
      order_check_performed=false;
      order_send_performed=false;
      execution_authority_granted=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";
      if(!valid)
        {
         validation_error="Execution request is not marked valid.";
         return(false);
        }
      if(schema_version!=FTS_APPROVED_PLAN_EXECUTION_REQUEST_SCHEMA_VERSION ||
         request_id==0 || adapter_cycle_id==0 || approved_plan_id==0 ||
         analysis_cycle_id==0 || confirmation_id==0 ||
         candidate_id==0 || risk_decision_id==0)
        {
         validation_error="Execution request identity is invalid.";
         return(false);
        }
      if(StringLen(symbol)==0 || timeframe==PERIOD_CURRENT ||
         direction==FTS_APPROVED_DIRECTION_NONE ||
         order_style==FTS_APPROVED_ORDER_STYLE_NONE)
        {
         validation_error="Execution request market identity is invalid.";
         return(false);
        }
      if(!FTSApprovedPlanPositiveDouble(entry_price) ||
         !FTSApprovedPlanPositiveDouble(stop_loss_price) ||
         !FTSApprovedPlanPositiveDouble(approved_volume) ||
         !FTSApprovedPlanPositiveDouble(approved_monetary_risk) ||
         !FTSApprovedPlanPositiveDouble(approved_risk_percent))
        {
         validation_error="Execution request contains invalid approved values.";
         return(false);
        }
      for(int i=0;i<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;i++)
        {
         if(!FTSApprovedPlanPositiveDouble(target_prices[i]) ||
            !FTSApprovedPlanPositiveDouble(target_allocations[i]))
           {
            validation_error=StringFormat("Execution request TP%d is invalid.",i+1);
            return(false);
           }
        }
      if(expiration_time<=request_created_time || request_created_time<=0)
        {
         validation_error="Execution request timing is invalid.";
         return(false);
        }
      if(StringLen(configuration_fingerprint)==0 ||
         StringLen(approved_plan_fingerprint)==0)
        {
         validation_error="Execution request fingerprints are incomplete.";
         return(false);
        }
      if(!integrity_approved || !broker_request_construction_allowed)
        {
         validation_error="Execution request lacks integrity authority.";
         return(false);
        }
      if(broker_request_built || order_check_performed ||
         order_send_performed || execution_authority_granted)
        {
         validation_error="Adapter output contains broker or execution authority.";
         return(false);
        }
      return(true);
     }
  };

struct SFTSApprovedPlanExecutionAdapterPolicy
  {
   SFTSExecutionPlanIntegrityPolicy integrity_policy;
   bool reject_duplicate_request;
   bool require_integrity_approval;
   bool forbid_broker_operations;
   bool valid;

   void Reset()
     {
      integrity_policy.Reset();
      reject_duplicate_request=true;
      require_integrity_approval=true;
      forbid_broker_operations=true;
      valid=false;
     }

   void SetDefaults()
     {
      Reset();
      integrity_policy.price_tolerance=FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON;
      integrity_policy.maximum_price_tolerance=FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON;
      integrity_policy.volume_tolerance=FTS_APPROVED_TRADE_PLAN_VOLUME_EPSILON;
      integrity_policy.maximum_volume_tolerance=FTS_APPROVED_TRADE_PLAN_VOLUME_EPSILON;
      integrity_policy.valid=true;
      valid=true;
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(!valid)
        {
         error_message="Approved-plan execution adapter policy is not marked valid.";
         return(false);
        }
      string integrity_error="";
      if(!integrity_policy.Validate(integrity_error))
        {
         error_message="Integrity policy is invalid: "+integrity_error;
         return(false);
        }
      if(!reject_duplicate_request || !require_integrity_approval ||
         !forbid_broker_operations)
        {
         error_message="Adapter policy weakens mandatory fail-closed controls.";
         return(false);
        }
      return(true);
     }
  };

struct SFTSApprovedPlanExecutionAdapterResult
  {
   int schema_version;
   ulong operation_id;
   ulong adapter_cycle_id;
   ulong approved_plan_id;
   ulong execution_request_id;
   ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE state;
   ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE issue;
   datetime operation_time;
   bool accepted;
   bool request_built;
   bool plan_bound;
   bool execution_enabled;
   bool valid;
   string message;
   string error_message;
   SFTSExecutionPlanIntegrityResult integrity_result;
   SFTSApprovedPlanExecutionRequest execution_request;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_APPROVED_PLAN_EXECUTION_REQUEST_SCHEMA_VERSION;
      operation_id=0;
      adapter_cycle_id=0;
      approved_plan_id=0;
      execution_request_id=0;
      state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_CREATED;
      issue=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      request_built=false;
      plan_bound=false;
      execution_enabled=false;
      valid=false;
      message="";
      error_message="";
      integrity_result.Reset();
      execution_request.Reset();
      operation_result.Reset();
     }

   bool IsBuilt() const
     {
      return(valid && accepted && request_built && !plan_bound &&
             !execution_enabled &&
             state==FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_REQUEST_BUILT &&
             issue==FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_NONE);
     }
  };

class CFTSApprovedPlanExecutionRequestAdapter
  {
private:
   SFTSApprovedPlanExecutionAdapterPolicy m_policy;
   CFTSExecutionPlanIntegrityValidator m_integrity_validator;
   ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE m_state;
   ulong m_adapter_cycle_id;
   ulong m_next_operation_id;
   ulong m_next_request_id;
   ulong m_built_plan_id;
   bool m_configured;
   bool m_cycle_active;
   bool m_invalidated;
   bool m_request_built;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0) m_next_operation_id=1;
      const ulong value=m_next_operation_id++;
      if(m_next_operation_id==0) m_next_operation_id=1;
      return(value);
     }

   ulong NextRequestId()
     {
      if(m_next_request_id==0) m_next_request_id=1;
      const ulong value=m_next_request_id++;
      if(m_next_request_id==0) m_next_request_id=1;
      return(value);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE issue,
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
               operation_id,m_adapter_cycle_id,0,m_adapter_cycle_id,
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
            operation_id,m_adapter_cycle_id,0,m_adapter_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_EXECUTION,
            operation_time,0,(int)issue,
            "approved_plan_execution_request_adapter",
            message,operation_result,operation_error))
        {
         error_message=operation_error;
         return(false);
        }
      return(true);
     }

   bool Reject(const ulong approved_plan_id,
               const datetime operation_time,
               const ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE issue,
               const string message,
               SFTSApprovedPlanExecutionAdapterResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.adapter_cycle_id=(m_adapter_cycle_id==0 ? 1 : m_adapter_cycle_id);
      result.approved_plan_id=(approved_plan_id==0 ? 1 : approved_plan_id);
      result.state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time<=0 ? TimeLocal() : operation_time);
      result.message=message;
      result.error_message=FTSApprovedPlanExecutionAdapterIssueToString(issue);
      if(!BuildOperation(result.operation_id,false,issue,result.operation_time,
                         result.message,result.operation_result,error_message))
         return(false);
      result.valid=true;
      return(true);
     }

public:
   CFTSApprovedPlanExecutionRequestAdapter()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_integrity_validator.Reset();
      m_state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_CREATED;
      m_adapter_cycle_id=0;
      m_next_operation_id=1;
      m_next_request_id=1;
      m_built_plan_id=0;
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
      m_request_built=false;
     }

   bool Configure(const SFTSApprovedPlanExecutionAdapterPolicy &policy,
                  string &error_message)
     {
      error_message="";
      string policy_error="";
      if(!policy.Validate(policy_error))
        {
         m_state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_FAILED;
         error_message=policy_error;
         return(false);
        }
      m_policy=policy;
      m_configured=true;
      m_state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong execution_cycle_id,
                   const datetime cycle_start_time,
                   SFTSApprovedPlanExecutionAdapterResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(execution_cycle_id==0 ? 1 : execution_cycle_id);
      const datetime safe_time=(cycle_start_time<=0 ? TimeLocal() : cycle_start_time);

      if(!m_configured)
         return(Reject(safe_cycle,safe_time,
                       FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Approved-plan execution adapter is not configured.",
                       result,error_message));

      if(execution_cycle_id==0 || cycle_start_time<=0)
         return(Reject(safe_cycle,safe_time,
                       FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INVALID_CYCLE,
                       "Execution adapter cycle identity is invalid.",
                       result,error_message));

      m_adapter_cycle_id=execution_cycle_id;
      m_built_plan_id=0;
      m_cycle_active=true;
      m_invalidated=false;
      m_request_built=false;
      m_state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=m_adapter_cycle_id;
      result.approved_plan_id=m_adapter_cycle_id;
      result.state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_CYCLE_ACTIVE;
      result.issue=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.message="Approved-plan execution adapter cycle started.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         cycle_start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool BuildExecutionRequest(
      const SFTSApprovedTradePlan &approved_plan,
      const SFTSExecutionPlanIntegrityInput &integrity_input,
      const datetime build_time,
      SFTSApprovedPlanExecutionAdapterResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_plan=(approved_plan.approved_plan_id==0 ?
                             1 : approved_plan.approved_plan_id);
      const datetime safe_time=(build_time<=0 ? TimeLocal() : build_time);

      if(!m_configured)
         return(Reject(safe_plan,safe_time,
                       FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Approved-plan execution adapter is not configured.",
                       result,error_message));

      if(!m_cycle_active)
         return(Reject(safe_plan,safe_time,
                       FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INVALID_STATE,
                       "No active execution-adapter cycle exists.",
                       result,error_message));

      if(m_invalidated)
         return(Reject(safe_plan,safe_time,
                       FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_CYCLE_INVALIDATED,
                       "Execution-adapter cycle is invalidated.",
                       result,error_message));

      if(m_policy.reject_duplicate_request && m_request_built)
         return(Reject(safe_plan,safe_time,
                       FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_DUPLICATE_REQUEST,
                       "The active cycle already built an execution request.",
                       result,error_message));

      string plan_error="";
      if(!approved_plan.Validate(plan_error))
         return(Reject(safe_plan,safe_time,
                       FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INVALID_PLAN,
                       "Approved trade plan is invalid: "+plan_error,
                       result,error_message));

      SFTSExecutionPlanIntegrityResult integrity_result;
      integrity_result.Reset();
      string integrity_error="";
      if(!m_integrity_validator.Validate(
            approved_plan,integrity_input,m_policy.integrity_policy,
            integrity_result,integrity_error))
        {
         error_message=integrity_error;
         return(false);
        }

      if(m_policy.require_integrity_approval &&
         !integrity_result.CanConstructBrokerRequest())
        {
         result.integrity_result=integrity_result;
         return(Reject(safe_plan,safe_time,
                       FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_INTEGRITY_REJECTED,
                       "Execution plan-integrity rejected request construction: "+
                       integrity_result.message,
                       result,error_message));
        }

      SFTSApprovedPlanExecutionRequest request;
      request.Reset();
      request.request_id=NextRequestId();
      request.adapter_cycle_id=m_adapter_cycle_id;
      request.approved_plan_id=approved_plan.approved_plan_id;
      request.analysis_cycle_id=approved_plan.analysis_cycle_id;
      request.confirmation_id=approved_plan.confirmation_id;
      request.candidate_id=approved_plan.candidate_id;
      request.risk_decision_id=approved_plan.risk_decision_id;
      request.symbol=approved_plan.symbol;
      request.timeframe=approved_plan.timeframe;
      request.direction=approved_plan.direction;
      request.order_style=approved_plan.order_style;
      request.entry_price=approved_plan.entry_price;
      request.stop_loss_price=approved_plan.stop_loss_price;
      for(int i=0;i<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;i++)
        {
         request.target_prices[i]=approved_plan.targets[i].price;
         request.target_allocations[i]=approved_plan.targets[i].allocation_percent;
        }
      request.approved_volume=approved_plan.approved_volume;
      request.approved_monetary_risk=approved_plan.approved_monetary_risk;
      request.approved_risk_percent=approved_plan.approved_risk_percent;
      request.expiration_time=approved_plan.candidate_expiration_time;
      request.request_created_time=build_time;
      request.configuration_fingerprint=approved_plan.configuration_fingerprint;
      request.approved_plan_fingerprint=approved_plan.plan_fingerprint;
      request.integrity_approved=true;
      request.broker_request_construction_allowed=true;
      request.broker_request_built=false;
      request.order_check_performed=false;
      request.order_send_performed=false;
      request.execution_authority_granted=false;
      request.valid=true;
      request.message="Immutable execution request created from approved trade plan.";

      string request_error="";
      if(!request.Validate(request_error))
         return(Reject(safe_plan,safe_time,
                       FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_REQUEST_BUILD_FAILED,
                       "Execution request validation failed: "+request_error,
                       result,error_message));

      m_request_built=true;
      m_built_plan_id=approved_plan.approved_plan_id;
      m_state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_REQUEST_BUILT;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=m_adapter_cycle_id;
      result.approved_plan_id=approved_plan.approved_plan_id;
      result.execution_request_id=request.request_id;
      result.state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_REQUEST_BUILT;
      result.issue=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_NONE;
      result.operation_time=build_time;
      result.accepted=true;
      result.request_built=true;
      result.plan_bound=false;
      result.execution_enabled=false;
      result.message="Approved trade plan converted to immutable execution request.";
      result.integrity_result=integrity_result;
      result.execution_request=request;

      if(!BuildOperation(result.operation_id,true,result.issue,build_time,
                         result.message,result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool InvalidateCycle(const ulong execution_cycle_id,
                        const datetime invalidation_time,
                        const string reason,
                        SFTSApprovedPlanExecutionAdapterResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(execution_cycle_id==0 ? 1 : execution_cycle_id);
      const datetime safe_time=(invalidation_time<=0 ? TimeLocal() : invalidation_time);

      if(!m_configured)
         return(Reject(safe_cycle,safe_time,
                       FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Approved-plan execution adapter is not configured.",
                       result,error_message));

      if(execution_cycle_id==0 || execution_cycle_id!=m_adapter_cycle_id)
         return(Reject(safe_cycle,safe_time,
                       FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_STALE_CYCLE,
                       "Invalidation references a non-active adapter cycle.",
                       result,error_message));

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=m_adapter_cycle_id;
      result.approved_plan_id=(m_built_plan_id==0 ?
                               m_adapter_cycle_id : m_built_plan_id);
      result.state=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE_INVALIDATED;
      result.issue=FTS_APPROVED_PLAN_EXECUTION_ADAPTER_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.message=reason;
      if(StringLen(result.message)==0)
         result.message="Approved-plan execution adapter cycle invalidated.";
      result.error_message="EXPLICIT_INVALIDATION";

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool RequestBuilt() const { return(m_request_built); }
   ulong BuiltPlanId() const { return(m_built_plan_id); }
   ENUM_FTS_APPROVED_PLAN_EXECUTION_ADAPTER_STATE State() const
     {
      return(m_state);
     }
  };

#endif
