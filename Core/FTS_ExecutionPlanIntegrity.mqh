//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ExecutionPlanIntegrity.mqh                          |
//| Phase:   26 - System Integration                                 |
//| Part:    3B - Execution Plan-Integrity Enforcement               |
//| Purpose: Prevent Execution from deviating from Risk approval.    |
//+------------------------------------------------------------------+
#ifndef FTS_EXECUTION_PLAN_INTEGRITY_MQH
#define FTS_EXECUTION_PLAN_INTEGRITY_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh>

//+------------------------------------------------------------------+
//| Contract constants.                                              |
//+------------------------------------------------------------------+
#define FTS_EXECUTION_PLAN_INTEGRITY_VERSION_MAJOR          1
#define FTS_EXECUTION_PLAN_INTEGRITY_VERSION_MINOR          0
#define FTS_EXECUTION_PLAN_INTEGRITY_VERSION_PATCH          2

#define FTS_EXECUTION_PLAN_INTEGRITY_SCHEMA_VERSION      26032
#define FTS_EXECUTION_PLAN_MAX_TEXT_LENGTH                 256

//+------------------------------------------------------------------+
//| Final integrity state.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_PLAN_INTEGRITY_STATE
  {
   FTS_EXECUTION_PLAN_INTEGRITY_NONE = 0,
   FTS_EXECUTION_PLAN_INTEGRITY_APPROVED,
   FTS_EXECUTION_PLAN_INTEGRITY_REJECTED,
   FTS_EXECUTION_PLAN_INTEGRITY_INVALID
  };

//+------------------------------------------------------------------+
//| Exact reason why the plan was rejected.                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_PLAN_MISMATCH
  {
   FTS_EXECUTION_PLAN_MISMATCH_NONE = 0,

   FTS_EXECUTION_PLAN_MISMATCH_INVALID_POLICY,
   FTS_EXECUTION_PLAN_MISMATCH_INVALID_INPUT,
   FTS_EXECUTION_PLAN_MISMATCH_INVALID_APPROVED_PLAN,
   FTS_EXECUTION_PLAN_MISMATCH_FINGERPRINT,
   FTS_EXECUTION_PLAN_MISMATCH_PLAN_NOT_APPROVED,
   FTS_EXECUTION_PLAN_MISMATCH_PLAN_EXPIRED,
   FTS_EXECUTION_PLAN_MISMATCH_PLAN_ALREADY_BOUND,
   FTS_EXECUTION_PLAN_MISMATCH_PLAN_CONSUMED,
   FTS_EXECUTION_PLAN_MISMATCH_RISK_CONSUMED,

   FTS_EXECUTION_PLAN_MISMATCH_ANALYSIS_CYCLE_ID,
   FTS_EXECUTION_PLAN_MISMATCH_CONFIRMATION_ID,
   FTS_EXECUTION_PLAN_MISMATCH_CANDIDATE_ID,
   FTS_EXECUTION_PLAN_MISMATCH_RISK_DECISION_ID,

   FTS_EXECUTION_PLAN_MISMATCH_SYMBOL,
   FTS_EXECUTION_PLAN_MISMATCH_TIMEFRAME,
   FTS_EXECUTION_PLAN_MISMATCH_DIRECTION,
   FTS_EXECUTION_PLAN_MISMATCH_ORDER_STYLE,

   FTS_EXECUTION_PLAN_MISMATCH_ENTRY_PRICE,
   FTS_EXECUTION_PLAN_MISMATCH_STOP_LOSS,
   FTS_EXECUTION_PLAN_MISMATCH_TP1,
   FTS_EXECUTION_PLAN_MISMATCH_TP2,
   FTS_EXECUTION_PLAN_MISMATCH_TP3,

   FTS_EXECUTION_PLAN_MISMATCH_TP1_ALLOCATION,
   FTS_EXECUTION_PLAN_MISMATCH_TP2_ALLOCATION,
   FTS_EXECUTION_PLAN_MISMATCH_TP3_ALLOCATION,

   FTS_EXECUTION_PLAN_MISMATCH_VOLUME,
   FTS_EXECUTION_PLAN_MISMATCH_EXPIRATION,
   FTS_EXECUTION_PLAN_MISMATCH_CONFIGURATION,

   FTS_EXECUTION_PLAN_MISMATCH_ENTRY_GATE_CLOSED,
   FTS_EXECUTION_PLAN_MISMATCH_RISK_GATE_CLOSED,
   FTS_EXECUTION_PLAN_MISMATCH_EXECUTION_GATE_CLOSED,
   FTS_EXECUTION_PLAN_MISMATCH_TRADING_GATE_CLOSED,

   FTS_EXECUTION_PLAN_MISMATCH_BROKER_CONSTRAINTS,
   FTS_EXECUTION_PLAN_MISMATCH_CANDIDATE_INVALID,
   FTS_EXECUTION_PLAN_MISMATCH_RISK_APPROVAL_INVALID,

   FTS_EXECUTION_PLAN_MISMATCH_PRICE_TOLERANCE,
   FTS_EXECUTION_PLAN_MISMATCH_VOLUME_TOLERANCE,
   FTS_EXECUTION_PLAN_MISMATCH_RISK_GEOMETRY
  };

//+------------------------------------------------------------------+
//| Convert integrity state to text.                                 |
//+------------------------------------------------------------------+
string FTSExecutionPlanIntegrityStateToString(
   const ENUM_FTS_EXECUTION_PLAN_INTEGRITY_STATE state)
  {
   switch(state)
     {
      case FTS_EXECUTION_PLAN_INTEGRITY_NONE:
         return("NONE");

      case FTS_EXECUTION_PLAN_INTEGRITY_APPROVED:
         return("APPROVED");

      case FTS_EXECUTION_PLAN_INTEGRITY_REJECTED:
         return("REJECTED");

      case FTS_EXECUTION_PLAN_INTEGRITY_INVALID:
         return("INVALID");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert mismatch reason to text.                                 |
//+------------------------------------------------------------------+
string FTSExecutionPlanMismatchToString(
   const ENUM_FTS_EXECUTION_PLAN_MISMATCH mismatch)
  {
   switch(mismatch)
     {
      case FTS_EXECUTION_PLAN_MISMATCH_NONE:
         return("NONE");

      case FTS_EXECUTION_PLAN_MISMATCH_INVALID_POLICY:
         return("INVALID_POLICY");

      case FTS_EXECUTION_PLAN_MISMATCH_INVALID_INPUT:
         return("INVALID_INPUT");

      case FTS_EXECUTION_PLAN_MISMATCH_INVALID_APPROVED_PLAN:
         return("INVALID_APPROVED_PLAN");

      case FTS_EXECUTION_PLAN_MISMATCH_FINGERPRINT:
         return("FINGERPRINT");

      case FTS_EXECUTION_PLAN_MISMATCH_PLAN_NOT_APPROVED:
         return("PLAN_NOT_APPROVED");

      case FTS_EXECUTION_PLAN_MISMATCH_PLAN_EXPIRED:
         return("PLAN_EXPIRED");

      case FTS_EXECUTION_PLAN_MISMATCH_PLAN_ALREADY_BOUND:
         return("PLAN_ALREADY_BOUND");

      case FTS_EXECUTION_PLAN_MISMATCH_PLAN_CONSUMED:
         return("PLAN_CONSUMED");

      case FTS_EXECUTION_PLAN_MISMATCH_RISK_CONSUMED:
         return("RISK_CONSUMED");

      case FTS_EXECUTION_PLAN_MISMATCH_ANALYSIS_CYCLE_ID:
         return("ANALYSIS_CYCLE_ID");

      case FTS_EXECUTION_PLAN_MISMATCH_CONFIRMATION_ID:
         return("CONFIRMATION_ID");

      case FTS_EXECUTION_PLAN_MISMATCH_CANDIDATE_ID:
         return("CANDIDATE_ID");

      case FTS_EXECUTION_PLAN_MISMATCH_RISK_DECISION_ID:
         return("RISK_DECISION_ID");

      case FTS_EXECUTION_PLAN_MISMATCH_SYMBOL:
         return("SYMBOL");

      case FTS_EXECUTION_PLAN_MISMATCH_TIMEFRAME:
         return("TIMEFRAME");

      case FTS_EXECUTION_PLAN_MISMATCH_DIRECTION:
         return("DIRECTION");

      case FTS_EXECUTION_PLAN_MISMATCH_ORDER_STYLE:
         return("ORDER_STYLE");

      case FTS_EXECUTION_PLAN_MISMATCH_ENTRY_PRICE:
         return("ENTRY_PRICE");

      case FTS_EXECUTION_PLAN_MISMATCH_STOP_LOSS:
         return("STOP_LOSS");

      case FTS_EXECUTION_PLAN_MISMATCH_TP1:
         return("TP1");

      case FTS_EXECUTION_PLAN_MISMATCH_TP2:
         return("TP2");

      case FTS_EXECUTION_PLAN_MISMATCH_TP3:
         return("TP3");

      case FTS_EXECUTION_PLAN_MISMATCH_TP1_ALLOCATION:
         return("TP1_ALLOCATION");

      case FTS_EXECUTION_PLAN_MISMATCH_TP2_ALLOCATION:
         return("TP2_ALLOCATION");

      case FTS_EXECUTION_PLAN_MISMATCH_TP3_ALLOCATION:
         return("TP3_ALLOCATION");

      case FTS_EXECUTION_PLAN_MISMATCH_VOLUME:
         return("VOLUME");

      case FTS_EXECUTION_PLAN_MISMATCH_EXPIRATION:
         return("EXPIRATION");

      case FTS_EXECUTION_PLAN_MISMATCH_CONFIGURATION:
         return("CONFIGURATION");

      case FTS_EXECUTION_PLAN_MISMATCH_ENTRY_GATE_CLOSED:
         return("ENTRY_GATE_CLOSED");

      case FTS_EXECUTION_PLAN_MISMATCH_RISK_GATE_CLOSED:
         return("RISK_GATE_CLOSED");

      case FTS_EXECUTION_PLAN_MISMATCH_EXECUTION_GATE_CLOSED:
         return("EXECUTION_GATE_CLOSED");

      case FTS_EXECUTION_PLAN_MISMATCH_TRADING_GATE_CLOSED:
         return("TRADING_GATE_CLOSED");

      case FTS_EXECUTION_PLAN_MISMATCH_BROKER_CONSTRAINTS:
         return("BROKER_CONSTRAINTS");

      case FTS_EXECUTION_PLAN_MISMATCH_CANDIDATE_INVALID:
         return("CANDIDATE_INVALID");

      case FTS_EXECUTION_PLAN_MISMATCH_RISK_APPROVAL_INVALID:
         return("RISK_APPROVAL_INVALID");

      case FTS_EXECUTION_PLAN_MISMATCH_PRICE_TOLERANCE:
         return("PRICE_TOLERANCE");

      case FTS_EXECUTION_PLAN_MISMATCH_VOLUME_TOLERANCE:
         return("VOLUME_TOLERANCE");

      case FTS_EXECUTION_PLAN_MISMATCH_RISK_GEOMETRY:
         return("RISK_GEOMETRY");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Trim bounded text.                                               |
//+------------------------------------------------------------------+
string FTSExecutionPlanTrimText(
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
//| Execution-integrity validation policy.                           |
//+------------------------------------------------------------------+
struct SFTSExecutionPlanIntegrityPolicy
  {
   double price_tolerance;
   double maximum_price_tolerance;

   double volume_tolerance;
   double maximum_volume_tolerance;

   bool require_entry_gate;
   bool require_risk_gate;
   bool require_execution_gate;
   bool require_trading_gate;

   bool require_configuration_fingerprint;
   bool require_exact_expiration;
   bool require_exact_target_allocations;
   bool require_unconsumed_risk_decision;
   bool require_unbound_plan;

   bool reject_risk_geometry_weakening;
   bool valid;

   void Reset()
     {
      price_tolerance=0.0;
      maximum_price_tolerance=0.0;

      volume_tolerance=0.0;
      maximum_volume_tolerance=0.0;

      require_entry_gate=true;
      require_risk_gate=true;
      require_execution_gate=true;
      require_trading_gate=true;

      require_configuration_fingerprint=true;
      require_exact_expiration=true;
      require_exact_target_allocations=true;
      require_unconsumed_risk_decision=true;
      require_unbound_plan=true;

      reject_risk_geometry_weakening=true;
      valid=false;
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid)
        {
         error_message=
            "Execution plan-integrity policy is not marked valid.";

         return(false);
        }

      if(!MathIsValidNumber(price_tolerance) ||
         !MathIsValidNumber(maximum_price_tolerance) ||
         price_tolerance<=0.0 ||
         maximum_price_tolerance<=0.0)
        {
         error_message=
            "Execution price tolerance contains invalid values.";

         return(false);
        }

      if(price_tolerance>maximum_price_tolerance)
        {
         error_message=
            "Execution price tolerance exceeds its maximum.";

         return(false);
        }

      if(!MathIsValidNumber(volume_tolerance) ||
         !MathIsValidNumber(maximum_volume_tolerance) ||
         volume_tolerance<=0.0 ||
         maximum_volume_tolerance<=0.0)
        {
         error_message=
            "Execution volume tolerance contains invalid values.";

         return(false);
        }

      if(volume_tolerance>maximum_volume_tolerance)
        {
         error_message=
            "Execution volume tolerance exceeds its maximum.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Current execution submission state.                              |
//+------------------------------------------------------------------+
struct SFTSExecutionPlanIntegrityInput
  {
   SFTSApprovedTradePlanComparison current_plan;

   datetime evaluation_time;

   bool entry_gate_open;
   bool risk_gate_open;
   bool execution_gate_open;
   bool trading_gate_open;

   bool broker_constraints_current;
   bool candidate_still_valid;
   bool risk_decision_still_approved;

   bool valid;

   void Reset()
     {
      current_plan.Reset();

      evaluation_time=0;

      entry_gate_open=false;
      risk_gate_open=false;
      execution_gate_open=false;
      trading_gate_open=false;

      broker_constraints_current=false;
      candidate_still_valid=false;
      risk_decision_still_approved=false;

      valid=false;
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid)
        {
         error_message=
            "Execution plan-integrity input is not marked valid.";

         return(false);
        }

      if(evaluation_time<=0)
        {
         error_message=
            "Execution plan-integrity evaluation time is invalid.";

         return(false);
        }

      if(current_plan.analysis_cycle_id==0 ||
         current_plan.confirmation_id==0 ||
         current_plan.candidate_id==0 ||
         current_plan.risk_decision_id==0)
        {
         error_message=
            "Execution plan-integrity input contains missing identities.";

         return(false);
        }

      if(StringLen(current_plan.symbol)<=0)
        {
         error_message=
            "Execution plan-integrity input has no symbol.";

         return(false);
        }

      if(current_plan.timeframe==PERIOD_CURRENT)
        {
         error_message=
            "Execution plan-integrity timeframe is unresolved.";

         return(false);
        }

      if(current_plan.direction==FTS_APPROVED_DIRECTION_NONE)
        {
         error_message=
            "Execution plan-integrity input has no direction.";

         return(false);
        }

      if(current_plan.order_style==FTS_APPROVED_ORDER_STYLE_NONE)
        {
         error_message=
            "Execution plan-integrity input has no order style.";

         return(false);
        }

      if(!FTSApprovedPlanPositiveDouble(current_plan.entry_price))
        {
         error_message=
            "Execution plan-integrity input has invalid Entry price.";

         return(false);
        }

      if(!FTSApprovedPlanPositiveDouble(current_plan.stop_loss_price))
        {
         error_message=
            "Execution plan-integrity input has invalid Stop-Loss.";

         return(false);
        }

      if(!FTSApprovedPlanPositiveDouble(current_plan.volume))
        {
         error_message=
            "Execution plan-integrity input has invalid volume.";

         return(false);
        }

      if(current_plan.expiration_time<=0)
        {
         error_message=
            "Execution plan-integrity input has no expiration time.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Validation result.                                               |
//+------------------------------------------------------------------+
struct SFTSExecutionPlanIntegrityResult
  {
   ENUM_FTS_EXECUTION_PLAN_INTEGRITY_STATE state;
   ENUM_FTS_EXECUTION_PLAN_MISMATCH mismatch;

   ulong approved_plan_id;
   ulong candidate_id;
   ulong risk_decision_id;

   datetime evaluation_time;

   bool approved;
   bool can_construct_broker_request;
   bool gate_closure_required;
   bool valid;

   string message;
   string error_message;

   SFTSOperationResult operation_result;

   void Reset()
     {
      state=FTS_EXECUTION_PLAN_INTEGRITY_NONE;
      mismatch=FTS_EXECUTION_PLAN_MISMATCH_NONE;

      approved_plan_id=0;
      candidate_id=0;
      risk_decision_id=0;

      evaluation_time=0;

      approved=false;
      can_construct_broker_request=false;
      gate_closure_required=true;
      valid=false;

      message="";
      error_message="";

      operation_result.Reset();
     }

   bool IsApproved() const
     {
      return(
         valid &&
         approved &&
         state==FTS_EXECUTION_PLAN_INTEGRITY_APPROVED &&
         mismatch==FTS_EXECUTION_PLAN_MISMATCH_NONE);
     }

   bool RequiresGateClosure() const
     {
      if(!valid)
         return(true);

      return(gate_closure_required);
     }

   bool CanConstructBrokerRequest() const
     {
      return(
         IsApproved() &&
         can_construct_broker_request);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Execution plan-integrity result is not marked valid.";

         return(false);
        }

      if(state==FTS_EXECUTION_PLAN_INTEGRITY_NONE)
        {
         validation_error=
            "Execution plan-integrity result has no state.";

         return(false);
        }

      if(approved_plan_id==0 ||
         candidate_id==0 ||
         risk_decision_id==0)
        {
         validation_error=
            "Execution plan-integrity result has missing identities.";

         return(false);
        }

      if(evaluation_time<=0)
        {
         validation_error=
            "Execution plan-integrity result has invalid evaluation time.";

         return(false);
        }

      if(approved)
        {
         if(state!=FTS_EXECUTION_PLAN_INTEGRITY_APPROVED)
           {
            validation_error=
               "Approved integrity result has an invalid state.";

            return(false);
           }

         if(mismatch!=FTS_EXECUTION_PLAN_MISMATCH_NONE)
           {
            validation_error=
               "Approved integrity result contains a mismatch.";

            return(false);
           }

         if(!can_construct_broker_request)
           {
            validation_error=
               "Approved integrity result blocks request construction.";

            return(false);
           }

         if(gate_closure_required)
           {
            validation_error=
               "Approved integrity result requires gate closure.";

            return(false);
           }
        }
      else
        {
         if(state!=FTS_EXECUTION_PLAN_INTEGRITY_REJECTED &&
            state!=FTS_EXECUTION_PLAN_INTEGRITY_INVALID)
           {
            validation_error=
               "Non-approved integrity result has invalid state.";

            return(false);
           }

         if(can_construct_broker_request)
           {
            validation_error=
               "Rejected integrity result permits request construction.";

            return(false);
           }
        }

      string operation_error="";

      if(!operation_result.Validate(operation_error))
        {
         validation_error=
            "Execution-integrity operation result is invalid: "+
            operation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Execution plan-integrity validator.                              |
//+------------------------------------------------------------------+
class CFTSExecutionPlanIntegrityValidator
  {
private:
   ulong m_next_operation_id;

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

   bool BuildRejection(
      const SFTSApprovedTradePlan             &approved_plan,
      const datetime                           evaluation_time,
      const ENUM_FTS_EXECUTION_PLAN_MISMATCH  mismatch,
      const string                             field_name,
      const string                             message,
      SFTSExecutionPlanIntegrityResult        &result,
      string                                  &error_message)
     {
      error_message="";

      result.state=
         FTS_EXECUTION_PLAN_INTEGRITY_REJECTED;

      result.mismatch=mismatch;
      result.approved=false;
      result.can_construct_broker_request=false;
      result.gate_closure_required=true;

      result.message=
         FTSExecutionPlanTrimText(
            message,
            FTS_EXECUTION_PLAN_MAX_TEXT_LENGTH);

      result.error_message=result.message;

      string operation_error="";

      if(!FTSBuildSafetyRejectionResult(
            NextOperationId(),
            approved_plan.analysis_cycle_id,
            0,
            approved_plan.approved_plan_id,
            FTS_OPERATION_COMPONENT_EXECUTION,
            FTS_OPERATION_COMPONENT_RISK,
            approved_plan.risk_evaluation_time,
            0,
            (int)mismatch,
            field_name,
            result.message,
            result.operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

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

   bool RiskGeometryIsNotWeakened(
      const SFTSApprovedTradePlan           &approved_plan,
      const SFTSApprovedTradePlanComparison &current_plan,
      const double                           price_tolerance)
     {
      if(approved_plan.direction==
         FTS_APPROVED_DIRECTION_BUY)
        {
         const double approved_risk=
            approved_plan.entry_price-
            approved_plan.stop_loss_price;

         const double current_risk=
            current_plan.entry_price-
            current_plan.stop_loss_price;

         if(!MathIsValidNumber(approved_risk) ||
            !MathIsValidNumber(current_risk))
            return(false);

         if(approved_risk<=0.0 ||
            current_risk<=0.0)
            return(false);

         return(
            current_risk<=
            approved_risk+price_tolerance);
        }

      if(approved_plan.direction==
         FTS_APPROVED_DIRECTION_SELL)
        {
         const double approved_risk=
            approved_plan.stop_loss_price-
            approved_plan.entry_price;

         const double current_risk=
            current_plan.stop_loss_price-
            current_plan.entry_price;

         if(!MathIsValidNumber(approved_risk) ||
            !MathIsValidNumber(current_risk))
            return(false);

         if(approved_risk<=0.0 ||
            current_risk<=0.0)
            return(false);

         return(
            current_risk<=
            approved_risk+price_tolerance);
        }

      return(false);
     }

   bool BuildInvalidResult(
      const SFTSApprovedTradePlan            &approved_plan,
      const datetime                          evaluation_time,
      const ENUM_FTS_EXECUTION_PLAN_MISMATCH mismatch,
      const string                            field_name,
      const string                            message,
      const string                            detailed_error,
      SFTSExecutionPlanIntegrityResult       &result,
      string                                 &error_message)
     {
      result.state=
         FTS_EXECUTION_PLAN_INTEGRITY_INVALID;

      result.mismatch=mismatch;
      result.approved=false;
      result.can_construct_broker_request=false;
      result.gate_closure_required=true;

      result.message=
         FTSExecutionPlanTrimText(
            message,
            FTS_EXECUTION_PLAN_MAX_TEXT_LENGTH);

      result.error_message=
         FTSExecutionPlanTrimText(
            detailed_error,
            FTS_EXECUTION_PLAN_MAX_TEXT_LENGTH);

      string operation_error="";

      if(!FTSBuildEngineFailureResult(
            NextOperationId(),
            approved_plan.analysis_cycle_id,
            0,
            approved_plan.approved_plan_id,
            FTS_OPERATION_COMPONENT_EXECUTION,
            FTS_OPERATION_COMPONENT_RISK,
            approved_plan.risk_evaluation_time,
            0,
            (int)mismatch,
            field_name,
            result.message,
            result.error_message,
            result.operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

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

public:
   CFTSExecutionPlanIntegrityValidator()
     {
      m_next_operation_id=1;
     }

   void Reset()
     {
      m_next_operation_id=1;
     }

   bool Validate(
      const SFTSApprovedTradePlan             &approved_plan,
      const SFTSExecutionPlanIntegrityInput   &integrity_input,
      const SFTSExecutionPlanIntegrityPolicy  &policy,
      SFTSExecutionPlanIntegrityResult        &result,
      string                                  &error_message)
     {
      result.Reset();
      error_message="";

      result.approved_plan_id=
         approved_plan.approved_plan_id;

      result.candidate_id=
         approved_plan.candidate_id;

      result.risk_decision_id=
         approved_plan.risk_decision_id;

      result.evaluation_time=
         integrity_input.evaluation_time;

      string policy_error="";

      if(!policy.Validate(policy_error))
        {
         return(
            BuildInvalidResult(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_INVALID_POLICY,
               "integrity_policy",
               "Execution plan-integrity policy is invalid.",
               policy_error,
               result,
               error_message));
        }

      string input_error="";

      if(!integrity_input.Validate(input_error))
        {
         return(
            BuildInvalidResult(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_INVALID_INPUT,
               "integrity_input",
               "Execution plan-integrity input is invalid.",
               input_error,
               result,
               error_message));
        }

      string plan_error="";

      if(!approved_plan.Validate(plan_error))
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_INVALID_APPROVED_PLAN,
               "approved_plan",
               "Risk-approved trade plan is structurally invalid: "+
               plan_error,
               result,
               error_message));
        }

      CFTSApprovedTradePlanValidator plan_validator;

      if(!plan_validator.VerifyFingerprint(
            approved_plan,
            plan_error))
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_FINGERPRINT,
               "plan_fingerprint",
               plan_error,
               result,
               error_message));
        }

      if(!approved_plan.risk_approved ||
         approved_plan.risk_vetoed ||
         approved_plan.risk_rejected ||
         approved_plan.state!=
            FTS_APPROVED_PLAN_STATE_APPROVED)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_PLAN_NOT_APPROVED,
               "risk_approval",
               "Trade plan no longer contains executable Risk approval.",
               result,
               error_message));
        }

      if(approved_plan.candidate_expiration_time<=
         integrity_input.evaluation_time)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_PLAN_EXPIRED,
               "candidate_expiration_time",
               "Risk-approved trade plan has expired.",
               result,
               error_message));
        }

      if(policy.require_unbound_plan &&
         approved_plan.execution_bound)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_PLAN_ALREADY_BOUND,
               "execution_bound",
               "Risk-approved trade plan is already bound to Execution.",
               result,
               error_message));
        }

      if(approved_plan.consumed)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_PLAN_CONSUMED,
               "consumed",
               "Risk-approved trade plan was already consumed.",
               result,
               error_message));
        }

      if(policy.require_unconsumed_risk_decision &&
         approved_plan.risk_consumed)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_RISK_CONSUMED,
               "risk_consumed",
               "Risk Decision was already consumed.",
               result,
               error_message));
        }

      if(policy.require_entry_gate &&
         !integrity_input.entry_gate_open)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_ENTRY_GATE_CLOSED,
               "entry_gate",
               "Entry Gate is closed.",
               result,
               error_message));
        }

      if(policy.require_risk_gate &&
         !integrity_input.risk_gate_open)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_RISK_GATE_CLOSED,
               "risk_gate",
               "Risk Gate is closed.",
               result,
               error_message));
        }

      if(policy.require_execution_gate &&
         !integrity_input.execution_gate_open)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_EXECUTION_GATE_CLOSED,
               "execution_gate",
               "Execution Gate is closed.",
               result,
               error_message));
        }

      if(policy.require_trading_gate &&
         !integrity_input.trading_gate_open)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_TRADING_GATE_CLOSED,
               "trading_gate",
               "Final Trading Gate is closed.",
               result,
               error_message));
        }

      if(!integrity_input.broker_constraints_current)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_BROKER_CONSTRAINTS,
               "broker_constraints",
               "Current broker constraints are unavailable.",
               result,
               error_message));
        }

      if(!integrity_input.candidate_still_valid)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_CANDIDATE_INVALID,
               "candidate_valid",
               "Entry Candidate is no longer valid.",
               result,
               error_message));
        }

      if(!integrity_input.risk_decision_still_approved)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_RISK_APPROVAL_INVALID,
               "risk_decision_approved",
               "Risk Decision is no longer approved.",
               result,
               error_message));
        }

      // Local object references are not used here.
      // A bounded value copy avoids the MQL5 local-reference restriction.
      SFTSApprovedTradePlanComparison current_plan;
      current_plan=integrity_input.current_plan;

      if(current_plan.analysis_cycle_id!=
         approved_plan.analysis_cycle_id)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_ANALYSIS_CYCLE_ID,
               "analysis_cycle_id",
               "Execution analysis cycle differs from Risk approval.",
               result,
               error_message));
        }

      if(current_plan.confirmation_id!=
         approved_plan.confirmation_id)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_CONFIRMATION_ID,
               "confirmation_id",
               "Execution Confirmation ID differs from Risk approval.",
               result,
               error_message));
        }

      if(current_plan.candidate_id!=
         approved_plan.candidate_id)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_CANDIDATE_ID,
               "candidate_id",
               "Execution Candidate ID differs from Risk approval.",
               result,
               error_message));
        }

      if(current_plan.risk_decision_id!=
         approved_plan.risk_decision_id)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_RISK_DECISION_ID,
               "risk_decision_id",
               "Execution Risk Decision ID differs from Risk approval.",
               result,
               error_message));
        }

      if(current_plan.symbol!=approved_plan.symbol)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_SYMBOL,
               "symbol",
               "Execution symbol differs from Risk approval.",
               result,
               error_message));
        }

      if(current_plan.timeframe!=approved_plan.timeframe)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_TIMEFRAME,
               "timeframe",
               "Execution timeframe differs from Risk approval.",
               result,
               error_message));
        }

      if(current_plan.direction!=approved_plan.direction)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_DIRECTION,
               "direction",
               "Execution direction differs from Risk approval.",
               result,
               error_message));
        }

      if(current_plan.order_style!=approved_plan.order_style)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_ORDER_STYLE,
               "order_style",
               "Execution order style differs from Risk approval.",
               result,
               error_message));
        }

      if(!FTSApprovedPlanNearlyEqual(
            current_plan.entry_price,
            approved_plan.entry_price,
            policy.price_tolerance))
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_ENTRY_PRICE,
               "entry_price",
               "Execution Entry differs from Risk approval.",
               result,
               error_message));
        }

      if(!FTSApprovedPlanNearlyEqual(
            current_plan.stop_loss_price,
            approved_plan.stop_loss_price,
            policy.price_tolerance))
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_STOP_LOSS,
               "stop_loss_price",
               "Execution Stop-Loss differs from Risk approval.",
               result,
               error_message));
        }

      for(int target_index=0;
          target_index<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;
          target_index++)
        {
         if(!FTSApprovedPlanNearlyEqual(
               current_plan.target_prices[target_index],
               approved_plan.targets[target_index].price,
               policy.price_tolerance))
           {
            ENUM_FTS_EXECUTION_PLAN_MISMATCH target_mismatch=
               FTS_EXECUTION_PLAN_MISMATCH_TP1;

            if(target_index==1)
               target_mismatch=
                  FTS_EXECUTION_PLAN_MISMATCH_TP2;
            else
            if(target_index==2)
               target_mismatch=
                  FTS_EXECUTION_PLAN_MISMATCH_TP3;

            return(
               BuildRejection(
                  approved_plan,
                  integrity_input.evaluation_time,
                  target_mismatch,
                  StringFormat("tp%d",target_index+1),
                  StringFormat(
                     "Execution TP%d differs from Risk approval.",
                     target_index+1),
                  result,
                  error_message));
           }

         if(policy.require_exact_target_allocations &&
            !FTSApprovedPlanNearlyEqual(
               current_plan.target_allocations[target_index],
               approved_plan.targets[target_index].
                  allocation_percent,
               FTS_APPROVED_TRADE_PLAN_PERCENT_EPSILON))
           {
            ENUM_FTS_EXECUTION_PLAN_MISMATCH allocation_mismatch=
               FTS_EXECUTION_PLAN_MISMATCH_TP1_ALLOCATION;

            if(target_index==1)
               allocation_mismatch=
                  FTS_EXECUTION_PLAN_MISMATCH_TP2_ALLOCATION;
            else
            if(target_index==2)
               allocation_mismatch=
                  FTS_EXECUTION_PLAN_MISMATCH_TP3_ALLOCATION;

            return(
               BuildRejection(
                  approved_plan,
                  integrity_input.evaluation_time,
                  allocation_mismatch,
                  StringFormat(
                     "tp%d_allocation",
                     target_index+1),
                  StringFormat(
                     "Execution TP%d allocation differs from Risk approval.",
                     target_index+1),
                  result,
                  error_message));
           }
        }

      if(!FTSApprovedPlanNearlyEqual(
            current_plan.volume,
            approved_plan.approved_volume,
            policy.volume_tolerance))
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_VOLUME,
               "volume",
               "Execution volume differs from Risk approval.",
               result,
               error_message));
        }

      if(policy.require_exact_expiration &&
         current_plan.expiration_time!=
            approved_plan.candidate_expiration_time)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_EXPIRATION,
               "expiration_time",
               "Execution expiry differs from Risk approval.",
               result,
               error_message));
        }

      if(policy.require_configuration_fingerprint &&
         current_plan.configuration_fingerprint!=
            approved_plan.configuration_fingerprint)
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_CONFIGURATION,
               "configuration_fingerprint",
               "Execution configuration differs from Risk approval.",
               result,
               error_message));
        }

      if(policy.reject_risk_geometry_weakening &&
         !RiskGeometryIsNotWeakened(
            approved_plan,
            current_plan,
            policy.price_tolerance))
        {
         return(
            BuildRejection(
               approved_plan,
               integrity_input.evaluation_time,
               FTS_EXECUTION_PLAN_MISMATCH_RISK_GEOMETRY,
               "risk_geometry",
               "Execution normalization weakens the Risk-approved geometry.",
               result,
               error_message));
        }

      result.state=
         FTS_EXECUTION_PLAN_INTEGRITY_APPROVED;

      result.mismatch=
         FTS_EXECUTION_PLAN_MISMATCH_NONE;

      result.approved=true;
      result.can_construct_broker_request=true;
      result.gate_closure_required=false;

      result.message=
         "Execution plan exactly matches the Risk-approved plan.";

      result.error_message="";

      string operation_error="";

      if(!FTSBuildSuccessActionResult(
            NextOperationId(),
            approved_plan.analysis_cycle_id,
            0,
            approved_plan.approved_plan_id,
            FTS_OPERATION_COMPONENT_EXECUTION,
            FTS_OPERATION_COMPONENT_RISK,
            approved_plan.risk_evaluation_time,
            0,
            result.message,
            result.operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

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
  };

//+------------------------------------------------------------------+
//| PGM-26 Phase 05 (F-007): extend plan-integrity reach to the      |
//| entry request builder's SL/TP fields. The values a built broker  |
//| request actually carries must equal the Risk-approved plan's     |
//| protective levels within normalization tolerance (half a tick,   |
//| the maximum drift FTSExecutionNormalizePrice can introduce). A   |
//| dropped or altered level fails closed BEFORE any OrderCheck.     |
//+------------------------------------------------------------------+
bool FTSValidateRequestProtectiveLevels(
   const double planned_stop_loss,
   const double planned_take_profit,
   const double request_stop_loss,
   const double request_take_profit,
   const double normalization_tolerance,
   string      &error_message)
  {
   error_message="";

   if(!MathIsValidNumber(normalization_tolerance) ||
      normalization_tolerance<=0.0)
     {
      error_message=
         "Request protective-level normalization tolerance is invalid.";

      return(false);
     }

   if(planned_stop_loss>FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON)
     {
      if(!MathIsValidNumber(request_stop_loss) ||
         request_stop_loss<=FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON)
        {
         error_message=
            "Request stop loss was dropped; the Risk-approved plan carries a structural stop loss.";

         return(false);
        }

      if(MathAbs(request_stop_loss-planned_stop_loss)>
         normalization_tolerance)
        {
         error_message=
            StringFormat(
               "Request stop loss %.10f deviates from the Risk-approved plan stop loss %.10f beyond normalization tolerance %.10f.",
               request_stop_loss,
               planned_stop_loss,
               normalization_tolerance);

         return(false);
        }
     }
   else
   if(MathIsValidNumber(request_stop_loss) &&
      request_stop_loss>FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON)
     {
      error_message=
         "Request carries a stop loss while the Risk-approved plan has none.";

      return(false);
     }

   if(planned_take_profit>FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON)
     {
      if(!MathIsValidNumber(request_take_profit) ||
         request_take_profit<=FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON)
        {
         error_message=
            "Request take profit was dropped; the Risk-approved plan carries a take profit.";

         return(false);
        }

      if(MathAbs(request_take_profit-planned_take_profit)>
         normalization_tolerance)
        {
         error_message=
            StringFormat(
               "Request take profit %.10f deviates from the Risk-approved plan take profit %.10f beyond normalization tolerance %.10f.",
               request_take_profit,
               planned_take_profit,
               normalization_tolerance);

         return(false);
        }
     }
   else
   if(MathIsValidNumber(request_take_profit) &&
      request_take_profit>FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON)
     {
      error_message=
         "Request carries a take profit while the Risk-approved plan has none.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Free-function policy validation facade.                          |
//+------------------------------------------------------------------+
bool FTSValidateExecutionPlanIntegrityPolicy(
   const SFTSExecutionPlanIntegrityPolicy &policy,
   string                                 &error_message)
  {
   return(policy.Validate(error_message));
  }

//+------------------------------------------------------------------+
//| Free-function input validation facade.                           |
//+------------------------------------------------------------------+
bool FTSValidateExecutionPlanIntegrityInput(
   const SFTSExecutionPlanIntegrityInput &integrity_input,
   string                                &error_message)
  {
   return(integrity_input.Validate(error_message));
  }

//+------------------------------------------------------------------+
//| Free-function result validation facade.                          |
//+------------------------------------------------------------------+
bool FTSValidateExecutionPlanIntegrityResult(
   const SFTSExecutionPlanIntegrityResult &result,
   string                                 &error_message)
  {
   return(result.Validate(error_message));
  }

#endif // FTS_EXECUTION_PLAN_INTEGRITY_MQH