//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_RiskDecisionApprovedPlanAdapter.mqh                 |
//+------------------------------------------------------------------+
#ifndef FTS_RISK_DECISION_APPROVED_PLAN_ADAPTER_MQH
#define FTS_RISK_DECISION_APPROVED_PLAN_ADAPTER_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_EntryCandidateRiskAdapter.mqh>
#include <Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh>
#include <Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh>

#define FTS_RISK_PLAN_ADAPTER_SCHEMA_VERSION        26042
#define FTS_RISK_PLAN_ADAPTER_MAX_TEXT_LENGTH         256
#define FTS_RISK_PLAN_ADAPTER_NUMERIC_EPSILON   0.00000001

enum ENUM_FTS_RISK_PLAN_ADAPTER_STATE
  {
   FTS_RISK_PLAN_ADAPTER_STATE_CREATED=0,
   FTS_RISK_PLAN_ADAPTER_STATE_CONFIGURED,
   FTS_RISK_PLAN_ADAPTER_STATE_CYCLE_ACTIVE,
   FTS_RISK_PLAN_ADAPTER_STATE_PLAN_BUILT,
   FTS_RISK_PLAN_ADAPTER_STATE_INVALIDATED,
   FTS_RISK_PLAN_ADAPTER_STATE_REJECTED,
   FTS_RISK_PLAN_ADAPTER_STATE_FAILED
  };

enum ENUM_FTS_RISK_PLAN_ADAPTER_ISSUE
  {
   FTS_RISK_PLAN_ADAPTER_ISSUE_NONE=0,
   FTS_RISK_PLAN_ADAPTER_ISSUE_NOT_CONFIGURED,
   FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_POLICY,
   FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_STATE,
   FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_CYCLE,
   FTS_RISK_PLAN_ADAPTER_ISSUE_STALE_CYCLE,
   FTS_RISK_PLAN_ADAPTER_ISSUE_CYCLE_INVALIDATED,
   FTS_RISK_PLAN_ADAPTER_ISSUE_DUPLICATE_CONVERSION,
   FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_REQUEST,
   FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_DECISION,
   FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_NOT_APPROVED,
   FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_REJECTED,
   FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_VETOED,
   FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_CONSUMED,
   FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_EXPIRED,
   FTS_RISK_PLAN_ADAPTER_ISSUE_CANDIDATE_MISMATCH,
   FTS_RISK_PLAN_ADAPTER_ISSUE_SYMBOL_MISMATCH,
   FTS_RISK_PLAN_ADAPTER_ISSUE_TIMEFRAME_MISMATCH,
   FTS_RISK_PLAN_ADAPTER_ISSUE_DIRECTION_MISMATCH,
   FTS_RISK_PLAN_ADAPTER_ISSUE_ENTRY_PRICE_MISMATCH,
   FTS_RISK_PLAN_ADAPTER_ISSUE_STOP_LOSS_MISMATCH,
   FTS_RISK_PLAN_ADAPTER_ISSUE_TARGET_COUNT_INVALID,
   FTS_RISK_PLAN_ADAPTER_ISSUE_TARGET_INVALID,
   FTS_RISK_PLAN_ADAPTER_ISSUE_VOLUME_INVALID,
   FTS_RISK_PLAN_ADAPTER_ISSUE_RISK_BUDGET_INVALID,
   FTS_RISK_PLAN_ADAPTER_ISSUE_RISK_INCREASE,
   FTS_RISK_PLAN_ADAPTER_ISSUE_FINGERPRINT_INVALID,
   FTS_RISK_PLAN_ADAPTER_ISSUE_BUILD_TIME_INVALID,
   FTS_RISK_PLAN_ADAPTER_ISSUE_PLAN_BUILD_FAILED,
   FTS_RISK_PLAN_ADAPTER_ISSUE_EXPLICIT_INVALIDATION,
   FTS_RISK_PLAN_ADAPTER_ISSUE_INTERNAL_FAILURE
  };

string FTSRiskPlanAdapterStateToString(const ENUM_FTS_RISK_PLAN_ADAPTER_STATE state)
  {
   switch(state)
     {
      case FTS_RISK_PLAN_ADAPTER_STATE_CREATED:      return("CREATED");
      case FTS_RISK_PLAN_ADAPTER_STATE_CONFIGURED:   return("CONFIGURED");
      case FTS_RISK_PLAN_ADAPTER_STATE_CYCLE_ACTIVE: return("CYCLE_ACTIVE");
      case FTS_RISK_PLAN_ADAPTER_STATE_PLAN_BUILT:   return("PLAN_BUILT");
      case FTS_RISK_PLAN_ADAPTER_STATE_INVALIDATED:  return("INVALIDATED");
      case FTS_RISK_PLAN_ADAPTER_STATE_REJECTED:     return("REJECTED");
      case FTS_RISK_PLAN_ADAPTER_STATE_FAILED:       return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSRiskPlanAdapterIssueToString(const ENUM_FTS_RISK_PLAN_ADAPTER_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_RISK_PLAN_ADAPTER_ISSUE_NONE:                  return("NONE");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_NOT_CONFIGURED:        return("NOT_CONFIGURED");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_POLICY:        return("INVALID_POLICY");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_STATE:         return("INVALID_STATE");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_CYCLE:         return("INVALID_CYCLE");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_STALE_CYCLE:           return("STALE_CYCLE");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_CYCLE_INVALIDATED:     return("CYCLE_INVALIDATED");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_DUPLICATE_CONVERSION:  return("DUPLICATE_CONVERSION");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_REQUEST:       return("INVALID_REQUEST");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_DECISION:      return("INVALID_DECISION");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_NOT_APPROVED: return("DECISION_NOT_APPROVED");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_REJECTED:     return("DECISION_REJECTED");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_VETOED:       return("DECISION_VETOED");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_CONSUMED:     return("DECISION_CONSUMED");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_EXPIRED:      return("DECISION_EXPIRED");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_CANDIDATE_MISMATCH:    return("CANDIDATE_MISMATCH");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_SYMBOL_MISMATCH:       return("SYMBOL_MISMATCH");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_TIMEFRAME_MISMATCH:    return("TIMEFRAME_MISMATCH");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_DIRECTION_MISMATCH:    return("DIRECTION_MISMATCH");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_ENTRY_PRICE_MISMATCH:  return("ENTRY_PRICE_MISMATCH");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_STOP_LOSS_MISMATCH:    return("STOP_LOSS_MISMATCH");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_TARGET_COUNT_INVALID:  return("TARGET_COUNT_INVALID");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_TARGET_INVALID:        return("TARGET_INVALID");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_VOLUME_INVALID:        return("VOLUME_INVALID");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_RISK_BUDGET_INVALID:   return("RISK_BUDGET_INVALID");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_RISK_INCREASE:         return("RISK_INCREASE");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_FINGERPRINT_INVALID:   return("FINGERPRINT_INVALID");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_BUILD_TIME_INVALID:    return("BUILD_TIME_INVALID");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_PLAN_BUILD_FAILED:     return("PLAN_BUILD_FAILED");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_EXPLICIT_INVALIDATION: return("EXPLICIT_INVALIDATION");
      case FTS_RISK_PLAN_ADAPTER_ISSUE_INTERNAL_FAILURE:      return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

string FTSRiskPlanTrimText(const string value,const int maximum_length)
  {
   if(maximum_length<=0) return("");
   if(StringLen(value)<=maximum_length) return(value);
   return(StringSubstr(value,0,maximum_length));
  }

struct SFTSRiskPlanAdapterPolicy
  {
   double price_tolerance;
   double risk_tolerance;
   bool require_approved_decision;
   bool reject_rejected_decision;
   bool reject_vetoed_decision;
   bool reject_consumed_decision;
   bool reject_expired_decision;
   bool require_exact_candidate;
   bool require_exact_symbol;
   bool require_exact_timeframe;
   bool require_exact_direction;
   bool require_exact_entry;
   bool require_exact_stop;
   bool require_three_targets;
   bool prevent_risk_increase;
   bool consume_decision_after_success;
   bool reject_duplicate_conversion;
   bool valid;

   void Reset()
     {
      price_tolerance=FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON;
      risk_tolerance=FTS_RISK_PLAN_ADAPTER_NUMERIC_EPSILON;
      require_approved_decision=true;
      reject_rejected_decision=true;
      reject_vetoed_decision=true;
      reject_consumed_decision=true;
      reject_expired_decision=true;
      require_exact_candidate=true;
      require_exact_symbol=true;
      require_exact_timeframe=true;
      require_exact_direction=true;
      require_exact_entry=true;
      require_exact_stop=true;
      require_three_targets=true;
      prevent_risk_increase=true;
      consume_decision_after_success=true;
      reject_duplicate_conversion=true;
      valid=false;
     }

   void SetDefaults()
     {
      Reset();
      valid=true;
     }

   bool Validate(string &error_message)
     {
      error_message="";
      if(!valid)
        {
         error_message="Risk-to-Plan policy is not marked valid.";
         return(false);
        }
      if(!MathIsValidNumber(price_tolerance) || price_tolerance<0.0 ||
         !MathIsValidNumber(risk_tolerance) || risk_tolerance<0.0)
        {
         error_message="Risk-to-Plan tolerances are invalid.";
         return(false);
        }
      if(!require_approved_decision || !reject_rejected_decision ||
         !reject_vetoed_decision || !reject_consumed_decision ||
         !reject_expired_decision || !require_exact_candidate ||
         !require_exact_symbol || !require_exact_timeframe ||
         !require_exact_direction || !require_exact_entry ||
         !require_exact_stop || !require_three_targets ||
         !prevent_risk_increase || !consume_decision_after_success ||
         !reject_duplicate_conversion)
        {
         error_message="Risk-to-Plan policy weakens mandatory fail-closed controls.";
         return(false);
        }
      return(true);
     }
  };

struct SFTSRiskPlanAdapterResult
  {
   int schema_version;
   ulong operation_id;
   ulong adapter_cycle_id;
   ulong request_id;
   ulong decision_id;
   ulong candidate_id;
   ulong approved_plan_id;
   ENUM_FTS_RISK_PLAN_ADAPTER_STATE state;
   ENUM_FTS_RISK_PLAN_ADAPTER_ISSUE issue;
   datetime operation_time;
   bool accepted;
   bool plan_built;
   bool decision_consumed;
   bool execution_enabled;
   bool valid;
   string message;
   string error_message;
   SFTSApprovedTradePlan approved_plan;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_RISK_PLAN_ADAPTER_SCHEMA_VERSION;
      operation_id=0;
      adapter_cycle_id=0;
      request_id=0;
      decision_id=0;
      candidate_id=0;
      approved_plan_id=0;
      state=FTS_RISK_PLAN_ADAPTER_STATE_CREATED;
      issue=FTS_RISK_PLAN_ADAPTER_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      plan_built=false;
      decision_consumed=false;
      execution_enabled=false;
      valid=false;
      message="";
      error_message="";
      approved_plan.Reset();
      operation_result.Reset();
     }

   bool IsBuilt()
     {
      return(valid && accepted && plan_built && decision_consumed &&
             !execution_enabled && approved_plan_id>0 &&
             state==FTS_RISK_PLAN_ADAPTER_STATE_PLAN_BUILT &&
             issue==FTS_RISK_PLAN_ADAPTER_ISSUE_NONE);
     }

   bool Validate(string &validation_error)
     {
      validation_error="";
      if(!valid)
        {
         validation_error="Risk-to-Plan result is not marked valid.";
         return(false);
        }
      if(schema_version!=FTS_RISK_PLAN_ADAPTER_SCHEMA_VERSION ||
         operation_id==0 || adapter_cycle_id==0 || candidate_id==0 ||
         operation_time<=0)
        {
         validation_error="Risk-to-Plan result identity is invalid.";
         return(false);
        }
      if(plan_built)
        {
         if(!accepted || request_id==0 || decision_id==0 ||
            approved_plan_id==0 || !decision_consumed ||
            execution_enabled ||
            state!=FTS_RISK_PLAN_ADAPTER_STATE_PLAN_BUILT ||
            issue!=FTS_RISK_PLAN_ADAPTER_ISSUE_NONE)
           {
            validation_error="Built Risk-to-Plan result is inconsistent.";
            return(false);
           }
         string plan_error="";
         if(!approved_plan.Validate(plan_error))
           {
            validation_error="Approved plan is invalid: "+plan_error;
            return(false);
           }
        }
      else if(approved_plan_id!=0 || execution_enabled)
        {
         validation_error="Rejected Risk-to-Plan result contains authority.";
         return(false);
        }

      string operation_error="";
      if(!operation_result.Validate(operation_error))
        {
         validation_error="Operation result is invalid: "+operation_error;
         return(false);
        }
      return(true);
     }
  };

class CFTSRiskDecisionApprovedPlanAdapter
  {
private:
   SFTSRiskPlanAdapterPolicy m_policy;
   CFTSApprovedTradePlanBuilder m_builder;
   ENUM_FTS_RISK_PLAN_ADAPTER_STATE m_state;
   ulong m_adapter_cycle_id;
   ulong m_next_operation_id;
   ulong m_consumed_decision_id;
   ulong m_built_candidate_id;
   bool m_configured;
   bool m_cycle_active;
   bool m_invalidated;
   bool m_plan_built;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0) m_next_operation_id=1;
      const ulong value=m_next_operation_id++;
      if(m_next_operation_id==0) m_next_operation_id=1;
      return(value);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_RISK_PLAN_ADAPTER_ISSUE issue,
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
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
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
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,0,(int)issue,
            "risk_decision_approved_plan_adapter",
            message,operation_result,operation_error))
        {
         error_message=operation_error;
         return(false);
        }
      return(true);
     }

   bool Reject(const ulong request_id,
               const ulong decision_id,
               const ulong candidate_id,
               const datetime operation_time,
               const ENUM_FTS_RISK_PLAN_ADAPTER_ISSUE issue,
               const string message,
               SFTSRiskPlanAdapterResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_RISK_PLAN_ADAPTER_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.adapter_cycle_id=(m_adapter_cycle_id==0 ? 1 : m_adapter_cycle_id);
      result.request_id=request_id;
      result.decision_id=decision_id;
      result.candidate_id=(candidate_id==0 ? 1 : candidate_id);
      result.state=FTS_RISK_PLAN_ADAPTER_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time<=0 ? TimeLocal() : operation_time);
      result.accepted=false;
      result.plan_built=false;
      result.decision_consumed=false;
      result.execution_enabled=false;
      result.message=FTSRiskPlanTrimText(message,FTS_RISK_PLAN_ADAPTER_MAX_TEXT_LENGTH);
      result.error_message=FTSRiskPlanAdapterIssueToString(issue);

      if(!BuildOperation(result.operation_id,false,issue,result.operation_time,
                         result.message,result.operation_result,error_message))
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

   bool ResolveDirection(const ENUM_FTS_RISK_REQUEST_DIRECTION request_direction,
                         ENUM_FTS_APPROVED_TRADE_DIRECTION &approved_direction)
     {
      approved_direction=FTS_APPROVED_DIRECTION_NONE;
      if(request_direction==FTS_RISK_REQUEST_DIRECTION_BUY)
        {
         approved_direction=FTS_APPROVED_DIRECTION_BUY;
         return(true);
        }
      if(request_direction==FTS_RISK_REQUEST_DIRECTION_SELL)
        {
         approved_direction=FTS_APPROVED_DIRECTION_SELL;
         return(true);
        }
      return(false);
     }

   bool ResolveOrderStyle(const ENUM_FTS_RISK_REQUEST_ORDER_STYLE request_style,
                          ENUM_FTS_APPROVED_ORDER_STYLE &approved_style)
     {
      approved_style=FTS_APPROVED_ORDER_STYLE_NONE;
      if(request_style==FTS_RISK_REQUEST_ORDER_STYLE_MARKET)
        {
         approved_style=FTS_APPROVED_ORDER_STYLE_MARKET;
         return(true);
        }
      if(request_style==FTS_RISK_REQUEST_ORDER_STYLE_LIMIT)
        {
         approved_style=FTS_APPROVED_ORDER_STYLE_LIMIT;
         return(true);
        }
      if(request_style==FTS_RISK_REQUEST_ORDER_STYLE_STOP)
        {
         approved_style=FTS_APPROVED_ORDER_STYLE_STOP;
         return(true);
        }
      return(false);
     }

   bool DirectionMatches(const ENUM_FTS_RISK_REQUEST_DIRECTION request_direction,
                         const ENUM_FTS_ENTRY_DIRECTION decision_direction)
     {
      if(request_direction==FTS_RISK_REQUEST_DIRECTION_BUY)
         return(decision_direction==FTS_ENTRY_BUY);
      if(request_direction==FTS_RISK_REQUEST_DIRECTION_SELL)
         return(decision_direction==FTS_ENTRY_SELL);
      return(false);
     }

   bool ValidateContracts(SFTSRiskEvaluationRequest &risk_request,
                          SFTSRiskEngineDecision &risk_decision,
                          const datetime build_time,
                          ENUM_FTS_RISK_PLAN_ADAPTER_ISSUE &issue,
                          string &message)
     {
      issue=FTS_RISK_PLAN_ADAPTER_ISSUE_NONE;
      message="";

      // The authoritative Risk Engine stamps downstream decision state on
      // the immutable request after evaluation. Validate the immutable
      // pre-decision contract on a copy, then verify the expected
      // post-evaluation authority explicitly below.
      SFTSRiskEvaluationRequest validation_request=risk_request;
      validation_request.risk_decision_created=false;
      validation_request.risk_approved=false;
      validation_request.risk_vetoed=false;
      validation_request.consumed=false;

      string request_error="";
      if(!validation_request.Validate(request_error))
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_REQUEST;
         message="Risk request is invalid: "+request_error;
         return(false);
        }

      if(!risk_request.risk_decision_created ||
         !risk_request.risk_approved ||
         risk_request.risk_vetoed ||
         risk_request.consumed)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_REQUEST;
         message="Risk request does not carry one active approved Risk decision.";
         return(false);
        }

      string decision_error="";
      if(!FTSValidateRiskDecision(risk_decision,decision_error))
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_DECISION;
         message="Risk Decision is invalid: "+decision_error;
         return(false);
        }

      if(build_time<=0)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_BUILD_TIME_INVALID;
         message="Approved-plan build time is invalid.";
         return(false);
        }

      if(m_policy.reject_consumed_decision && risk_decision.consumed)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_CONSUMED;
         message="Risk Decision is already consumed.";
         return(false);
        }

      if(m_policy.reject_vetoed_decision && risk_decision.vetoed)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_VETOED;
         message="Risk Decision contains a structural or capital veto.";
         return(false);
        }

      if(m_policy.reject_rejected_decision && risk_decision.rejected)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_REJECTED;
         message="Risk Decision is rejected.";
         return(false);
        }

      if(m_policy.require_approved_decision && !risk_decision.IsApproved())
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_NOT_APPROVED;
         message="Risk Decision is not an active executable approval.";
         return(false);
        }

      if(m_policy.reject_expired_decision &&
         risk_decision.expiration_time>0 &&
         build_time>=risk_decision.expiration_time)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_DECISION_EXPIRED;
         message="Risk Decision has expired.";
         return(false);
        }

      if(risk_request.adapter_cycle_id!=m_adapter_cycle_id)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_STALE_CYCLE;
         message="Risk request references another adapter cycle.";
         return(false);
        }

      if(m_policy.require_exact_candidate &&
         risk_request.candidate_id!=risk_decision.candidate_id)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_CANDIDATE_MISMATCH;
         message="Risk request and Risk Decision candidate IDs differ.";
         return(false);
        }

      if(m_policy.require_exact_symbol &&
         risk_request.symbol!=risk_decision.symbol)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_SYMBOL_MISMATCH;
         message="Risk request and Risk Decision symbols differ.";
         return(false);
        }

      if(m_policy.require_exact_timeframe &&
         risk_request.timeframe!=risk_decision.timeframe)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_TIMEFRAME_MISMATCH;
         message="Risk request and Risk Decision timeframes differ.";
         return(false);
        }

      if(m_policy.require_exact_direction &&
         !DirectionMatches(risk_request.direction,risk_decision.entry_direction))
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_DIRECTION_MISMATCH;
         message="Risk request and Risk Decision directions differ.";
         return(false);
        }

      if(m_policy.require_exact_entry &&
         MathAbs(risk_request.proposed_entry_price-risk_decision.entry_price)>
            m_policy.price_tolerance)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_ENTRY_PRICE_MISMATCH;
         message="Risk Decision changed the Entry price.";
         return(false);
        }

      if(m_policy.require_exact_stop &&
         MathAbs(risk_request.proposed_stop_loss_price-risk_decision.stop_loss_price)>
            m_policy.price_tolerance)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_STOP_LOSS_MISMATCH;
         message="Risk Decision changed the Stop-Loss price.";
         return(false);
        }

      if(m_policy.require_three_targets &&
         risk_request.target_count!=FTS_APPROVED_TRADE_PLAN_TARGET_COUNT)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_TARGET_COUNT_INVALID;
         message="Approved plan requires exactly three targets.";
         return(false);
        }

      for(int i=0;i<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;i++)
        {
         string target_error="";
         if(!risk_request.targets[i].Validate(target_error))
           {
            issue=FTS_RISK_PLAN_ADAPTER_ISSUE_TARGET_INVALID;
            message=StringFormat("Risk request target %d is invalid: %s",i+1,target_error);
            return(false);
           }
        }

      if(!risk_decision.position_size.valid ||
         !risk_decision.position_size.volume_valid ||
         risk_decision.position_size.normalized_volume<=0.0)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_VOLUME_INVALID;
         message="Risk Decision approved volume is invalid.";
         return(false);
        }

      if(!risk_decision.risk_budget.valid ||
         risk_decision.risk_budget.approved_risk_money<=0.0 ||
         risk_decision.risk_budget.approved_risk_percent<=0.0)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_RISK_BUDGET_INVALID;
         message="Risk Decision approved budget is invalid.";
         return(false);
        }

      if(m_policy.prevent_risk_increase)
        {
         if(risk_decision.risk_budget.approved_risk_money>
               risk_decision.risk_budget.requested_risk_money+
               m_policy.risk_tolerance ||
            risk_decision.risk_budget.approved_risk_percent>
               risk_decision.risk_budget.requested_risk_percent+
               m_policy.risk_tolerance ||
            risk_decision.position_size.monetary_risk>
               risk_decision.risk_budget.approved_risk_money+
               m_policy.risk_tolerance)
           {
            issue=FTS_RISK_PLAN_ADAPTER_ISSUE_RISK_INCREASE;
            message="Approved Risk values exceed the requested or approved budget.";
            return(false);
           }
        }

      if(StringLen(risk_request.configuration_fingerprint)==0 ||
         StringLen(risk_request.request_fingerprint)==0 ||
         StringLen(risk_request.candidate_fingerprint)==0)
        {
         issue=FTS_RISK_PLAN_ADAPTER_ISSUE_FINGERPRINT_INVALID;
         message="Risk request fingerprints are incomplete.";
         return(false);
        }

      return(true);
     }

public:
   CFTSRiskDecisionApprovedPlanAdapter()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_builder.Reset();
      m_state=FTS_RISK_PLAN_ADAPTER_STATE_CREATED;
      m_adapter_cycle_id=0;
      m_next_operation_id=1;
      m_consumed_decision_id=0;
      m_built_candidate_id=0;
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
      m_plan_built=false;
     }

   bool Configure(SFTSRiskPlanAdapterPolicy &policy,string &error_message)
     {
      error_message="";
      string policy_error="";
      if(!policy.Validate(policy_error))
        {
         m_state=FTS_RISK_PLAN_ADAPTER_STATE_FAILED;
         error_message=policy_error;
         return(false);
        }
      m_policy=policy;
      m_configured=true;
      m_state=FTS_RISK_PLAN_ADAPTER_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong risk_cycle_id,
                   const datetime cycle_start_time,
                   SFTSRiskPlanAdapterResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(risk_cycle_id==0 ? 1 : risk_cycle_id);
      const datetime safe_time=(cycle_start_time<=0 ? TimeLocal() : cycle_start_time);

      if(!m_configured)
         return(Reject(0,0,safe_cycle,safe_time,
                       FTS_RISK_PLAN_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Risk-to-Plan adapter is not configured.",result,error_message));

      if(risk_cycle_id==0 || cycle_start_time<=0)
         return(Reject(0,0,safe_cycle,safe_time,
                       FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_CYCLE,
                       "Risk-to-Plan cycle identity is invalid.",result,error_message));

      m_adapter_cycle_id=risk_cycle_id;
      m_consumed_decision_id=0;
      m_built_candidate_id=0;
      m_cycle_active=true;
      m_invalidated=false;
      m_plan_built=false;
      m_state=FTS_RISK_PLAN_ADAPTER_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=risk_cycle_id;
      result.candidate_id=risk_cycle_id;
      result.state=FTS_RISK_PLAN_ADAPTER_STATE_CYCLE_ACTIVE;
      result.issue=FTS_RISK_PLAN_ADAPTER_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.message="Risk-to-Plan adapter cycle started.";

      if(!BuildOperation(result.operation_id,true,result.issue,cycle_start_time,
                         result.message,result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool BuildApprovedTradePlan(SFTSRiskEvaluationRequest &risk_request,
                               SFTSRiskEngineDecision &risk_decision,
                               const datetime build_time,
                               SFTSRiskPlanAdapterResult &result,
                               string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_candidate=(risk_request.candidate_id==0 ? 1 : risk_request.candidate_id);
      const datetime safe_time=(build_time<=0 ? TimeLocal() : build_time);

      if(!m_configured)
         return(Reject(risk_request.request_id,risk_decision.decision_id,safe_candidate,safe_time,
                       FTS_RISK_PLAN_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Risk-to-Plan adapter is not configured.",result,error_message));

      if(!m_cycle_active)
         return(Reject(risk_request.request_id,risk_decision.decision_id,safe_candidate,safe_time,
                       FTS_RISK_PLAN_ADAPTER_ISSUE_INVALID_STATE,
                       "No active Risk-to-Plan cycle exists.",result,error_message));

      if(m_invalidated)
         return(Reject(risk_request.request_id,risk_decision.decision_id,safe_candidate,safe_time,
                       FTS_RISK_PLAN_ADAPTER_ISSUE_CYCLE_INVALIDATED,
                       "Risk-to-Plan cycle is invalidated.",result,error_message));

      if(m_policy.reject_duplicate_conversion && m_plan_built)
         return(Reject(risk_request.request_id,risk_decision.decision_id,safe_candidate,safe_time,
                       FTS_RISK_PLAN_ADAPTER_ISSUE_DUPLICATE_CONVERSION,
                       "The active Risk-to-Plan cycle already built a plan.",result,error_message));

      ENUM_FTS_RISK_PLAN_ADAPTER_ISSUE validation_issue=FTS_RISK_PLAN_ADAPTER_ISSUE_NONE;
      string validation_message="";
      if(!ValidateContracts(risk_request,risk_decision,build_time,
                            validation_issue,validation_message))
         return(Reject(risk_request.request_id,risk_decision.decision_id,safe_candidate,safe_time,
                       validation_issue,validation_message,result,error_message));

      ENUM_FTS_APPROVED_TRADE_DIRECTION approved_direction=FTS_APPROVED_DIRECTION_NONE;
      ENUM_FTS_APPROVED_ORDER_STYLE approved_style=FTS_APPROVED_ORDER_STYLE_NONE;
      if(!ResolveDirection(risk_request.direction,approved_direction) ||
         !ResolveOrderStyle(risk_request.order_style,approved_style))
         return(Reject(risk_request.request_id,risk_decision.decision_id,safe_candidate,build_time,
                       FTS_RISK_PLAN_ADAPTER_ISSUE_INTERNAL_FAILURE,
                       "Unable to translate request direction or order style.",result,error_message));

      SFTSApprovedTradePlanInput plan_input;
      plan_input.Reset();
      plan_input.analysis_cycle_id=risk_request.analysis_cycle_id;
      plan_input.confirmation_id=risk_request.confirmation_id;
      plan_input.candidate_id=risk_request.candidate_id;
      plan_input.risk_decision_id=risk_decision.decision_id;
      plan_input.symbol=risk_request.symbol;
      plan_input.timeframe=risk_request.timeframe;
      plan_input.direction=approved_direction;
      plan_input.order_style=approved_style;
      plan_input.entry_price=risk_decision.entry_price;
      plan_input.stop_loss_price=risk_decision.stop_loss_price;

      for(int i=0;i<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;i++)
        {
         plan_input.targets[i].Reset();
         plan_input.targets[i].target_number=risk_request.targets[i].target_number;
         plan_input.targets[i].price=risk_request.targets[i].price;
         plan_input.targets[i].allocation_percent=risk_request.targets[i].allocation_percent;
         plan_input.targets[i].reward_distance=risk_request.targets[i].reward_distance;
         plan_input.targets[i].risk_reward_ratio=risk_request.targets[i].risk_reward_ratio;
         plan_input.targets[i].enabled=true;
         plan_input.targets[i].final_target=risk_request.targets[i].final_target;
         plan_input.targets[i].valid=true;
         plan_input.targets[i].label=risk_request.targets[i].label;
        }

      plan_input.approved_volume=risk_decision.position_size.normalized_volume;
      plan_input.approved_monetary_risk=risk_decision.position_size.monetary_risk;
      plan_input.approved_risk_percent=risk_decision.risk_budget.approved_risk_percent;
      plan_input.risk_distance=risk_request.risk_distance;
      plan_input.minimum_required_rr=risk_decision.minimum_risk_reward;
      plan_input.approved_primary_rr=risk_request.targets[0].risk_reward_ratio;
      plan_input.candidate_created_time=risk_request.candidate_created_time;
      plan_input.candidate_expiration_time=risk_request.candidate_expiration_time;
      if(risk_decision.expiration_time>0 &&
         risk_decision.expiration_time<plan_input.candidate_expiration_time)
         plan_input.candidate_expiration_time=risk_decision.expiration_time;
      plan_input.risk_evaluation_time=risk_decision.evaluation_time;
      plan_input.configuration_fingerprint=risk_request.configuration_fingerprint;
      plan_input.candidate_valid=risk_decision.candidate_valid;
      plan_input.candidate_risk_eligible=risk_decision.candidate_risk_eligible;
      plan_input.risk_decision_valid=risk_decision.valid;
      plan_input.risk_approved=risk_decision.approved;
      plan_input.risk_vetoed=risk_decision.vetoed;
      plan_input.risk_rejected=risk_decision.rejected;
      plan_input.risk_consumed=false;
      plan_input.valid=true;
      plan_input.approval_message=risk_decision.summary;

      SFTSApprovedTradePlan approved_plan;
      approved_plan.Reset();
      string plan_error="";
      if(!m_builder.Build(plan_input,build_time,approved_plan,plan_error))
         return(Reject(risk_request.request_id,risk_decision.decision_id,safe_candidate,build_time,
                       FTS_RISK_PLAN_ADAPTER_ISSUE_PLAN_BUILD_FAILED,
                       "Approved trade-plan build failed: "+plan_error,result,error_message));

      if(m_policy.consume_decision_after_success)
        {
         risk_decision.consumed=true;
         risk_decision.executable_by_risk=false;
         risk_decision.state=FTS_RISK_DECISION_STATE_CONSUMED;
        }

      m_consumed_decision_id=risk_decision.decision_id;
      m_built_candidate_id=risk_request.candidate_id;
      m_plan_built=true;
      m_state=FTS_RISK_PLAN_ADAPTER_STATE_PLAN_BUILT;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=m_adapter_cycle_id;
      result.request_id=risk_request.request_id;
      result.decision_id=risk_decision.decision_id;
      result.candidate_id=risk_request.candidate_id;
      result.approved_plan_id=approved_plan.approved_plan_id;
      result.state=FTS_RISK_PLAN_ADAPTER_STATE_PLAN_BUILT;
      result.issue=FTS_RISK_PLAN_ADAPTER_ISSUE_NONE;
      result.operation_time=build_time;
      result.accepted=true;
      result.plan_built=true;
      result.decision_consumed=risk_decision.consumed;
      result.execution_enabled=false;
      result.message="Risk Decision converted to immutable approved trade plan.";
      result.approved_plan=approved_plan;

      if(!BuildOperation(result.operation_id,true,result.issue,build_time,
                         result.message,result.operation_result,error_message))
         return(false);

      result.valid=true;
      string result_error="";
      if(!result.Validate(result_error))
        {
         result.valid=false;
         error_message=result_error;
         return(false);
        }
      return(true);
     }

   bool InvalidateCycle(const ulong risk_cycle_id,
                        const datetime invalidation_time,
                        const string reason,
                        SFTSRiskPlanAdapterResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(risk_cycle_id==0 ? 1 : risk_cycle_id);
      const datetime safe_time=(invalidation_time<=0 ? TimeLocal() : invalidation_time);

      if(!m_configured)
         return(Reject(0,0,safe_cycle,safe_time,
                       FTS_RISK_PLAN_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Risk-to-Plan adapter is not configured.",result,error_message));

      if(risk_cycle_id==0 || risk_cycle_id!=m_adapter_cycle_id)
         return(Reject(0,0,safe_cycle,safe_time,
                       FTS_RISK_PLAN_ADAPTER_ISSUE_STALE_CYCLE,
                       "Invalidation references a non-active Risk cycle.",result,error_message));

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_RISK_PLAN_ADAPTER_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=m_adapter_cycle_id;
      result.candidate_id=(m_built_candidate_id==0 ? m_adapter_cycle_id : m_built_candidate_id);
      result.state=FTS_RISK_PLAN_ADAPTER_STATE_INVALIDATED;
      result.issue=FTS_RISK_PLAN_ADAPTER_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.message=FTSRiskPlanTrimText(reason,FTS_RISK_PLAN_ADAPTER_MAX_TEXT_LENGTH);
      if(StringLen(result.message)==0) result.message="Risk-to-Plan cycle invalidated.";
      result.error_message="EXPLICIT_INVALIDATION";

      if(!BuildOperation(result.operation_id,false,result.issue,invalidation_time,
                         result.message,result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() { return(m_configured); }
   bool PlanBuilt() { return(m_plan_built); }
   bool RiskDecisionConsumed() { return(m_consumed_decision_id>0); }
   ENUM_FTS_RISK_PLAN_ADAPTER_STATE State() { return(m_state); }
  };

#endif // FTS_RISK_DECISION_APPROVED_PLAN_ADAPTER_MQH
