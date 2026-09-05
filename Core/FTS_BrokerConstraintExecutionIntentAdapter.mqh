//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_BrokerConstraintExecutionIntentAdapter.mqh          |
//| Phase:   26 - System Integration                                 |
//| Part:    4D - Broker Constraint Normalization and Intent Adapter |
//+------------------------------------------------------------------+
#ifndef FTS_BROKER_CONSTRAINT_EXECUTION_INTENT_ADAPTER_MQH
#define FTS_BROKER_CONSTRAINT_EXECUTION_INTENT_ADAPTER_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_ApprovedPlanExecutionRequestAdapter.mqh>
#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>

#define FTS_BROKER_INTENT_ADAPTER_SCHEMA_VERSION          26044
#define FTS_BROKER_INTENT_ADAPTER_MAX_TEXT_LENGTH           256
#define FTS_BROKER_INTENT_ADAPTER_EPSILON            0.00000001

enum ENUM_FTS_BROKER_INTENT_ADAPTER_STATE
  {
   FTS_BROKER_INTENT_ADAPTER_STATE_CREATED=0,
   FTS_BROKER_INTENT_ADAPTER_STATE_CONFIGURED,
   FTS_BROKER_INTENT_ADAPTER_STATE_CYCLE_ACTIVE,
   FTS_BROKER_INTENT_ADAPTER_STATE_INTENT_BUILT,
   FTS_BROKER_INTENT_ADAPTER_STATE_INVALIDATED,
   FTS_BROKER_INTENT_ADAPTER_STATE_REJECTED,
   FTS_BROKER_INTENT_ADAPTER_STATE_FAILED
  };

enum ENUM_FTS_BROKER_INTENT_ADAPTER_ISSUE
  {
   FTS_BROKER_INTENT_ADAPTER_ISSUE_NONE=0,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_NOT_CONFIGURED,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_POLICY,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_STATE,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_CYCLE,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_STALE_CYCLE,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_CYCLE_INVALIDATED,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_DUPLICATE_INTENT,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_EXECUTION_REQUEST,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_CONSTRAINTS,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_SYMBOL_MISMATCH,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_TERMINAL_DISCONNECTED,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_TRADING_DISABLED,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_ORDER_STYLE_UNSUPPORTED,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_ORDER_MODE_UNAVAILABLE,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_INVALID,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_BELOW_MINIMUM,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_ABOVE_MAXIMUM,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_LIMIT_EXCEEDED,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_NORMALIZATION_INCREASE,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_PRICE_INVALID,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_PRICE_NOT_ALIGNED,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_STOP_LEVEL_VIOLATION,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_DIRECTION_INVALID,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_EXPIRATION_INVALID,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_INTENT_INVALID,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_EXPLICIT_INVALIDATION,
   FTS_BROKER_INTENT_ADAPTER_ISSUE_INTERNAL_FAILURE
  };

string FTSBrokerIntentAdapterStateToString(
   const ENUM_FTS_BROKER_INTENT_ADAPTER_STATE state)
  {
   switch(state)
     {
      case FTS_BROKER_INTENT_ADAPTER_STATE_CREATED:      return("CREATED");
      case FTS_BROKER_INTENT_ADAPTER_STATE_CONFIGURED:   return("CONFIGURED");
      case FTS_BROKER_INTENT_ADAPTER_STATE_CYCLE_ACTIVE: return("CYCLE_ACTIVE");
      case FTS_BROKER_INTENT_ADAPTER_STATE_INTENT_BUILT: return("INTENT_BUILT");
      case FTS_BROKER_INTENT_ADAPTER_STATE_INVALIDATED:  return("INVALIDATED");
      case FTS_BROKER_INTENT_ADAPTER_STATE_REJECTED:     return("REJECTED");
      case FTS_BROKER_INTENT_ADAPTER_STATE_FAILED:       return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSBrokerIntentAdapterIssueToString(
   const ENUM_FTS_BROKER_INTENT_ADAPTER_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_NONE:                          return("NONE");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_NOT_CONFIGURED:                return("NOT_CONFIGURED");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_POLICY:                return("INVALID_POLICY");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_STATE:                 return("INVALID_STATE");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_CYCLE:                 return("INVALID_CYCLE");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_STALE_CYCLE:                   return("STALE_CYCLE");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_CYCLE_INVALIDATED:             return("CYCLE_INVALIDATED");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_DUPLICATE_INTENT:              return("DUPLICATE_INTENT");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_EXECUTION_REQUEST:     return("INVALID_EXECUTION_REQUEST");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_CONSTRAINTS:           return("INVALID_CONSTRAINTS");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_SYMBOL_MISMATCH:               return("SYMBOL_MISMATCH");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_TERMINAL_DISCONNECTED:         return("TERMINAL_DISCONNECTED");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_TRADING_DISABLED:              return("TRADING_DISABLED");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_ORDER_STYLE_UNSUPPORTED:       return("ORDER_STYLE_UNSUPPORTED");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_ORDER_MODE_UNAVAILABLE:        return("ORDER_MODE_UNAVAILABLE");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_INVALID:                return("VOLUME_INVALID");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_BELOW_MINIMUM:          return("VOLUME_BELOW_MINIMUM");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_ABOVE_MAXIMUM:          return("VOLUME_ABOVE_MAXIMUM");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_LIMIT_EXCEEDED:         return("VOLUME_LIMIT_EXCEEDED");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_NORMALIZATION_INCREASE: return("VOLUME_NORMALIZATION_INCREASE");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_PRICE_INVALID:                 return("PRICE_INVALID");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_PRICE_NOT_ALIGNED:             return("PRICE_NOT_ALIGNED");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_STOP_LEVEL_VIOLATION:          return("STOP_LEVEL_VIOLATION");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_DIRECTION_INVALID:             return("DIRECTION_INVALID");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_EXPIRATION_INVALID:            return("EXPIRATION_INVALID");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_INTENT_INVALID:                return("INTENT_INVALID");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_EXPLICIT_INVALIDATION:         return("EXPLICIT_INVALIDATION");
      case FTS_BROKER_INTENT_ADAPTER_ISSUE_INTERNAL_FAILURE:              return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

string FTSBrokerIntentTrimText(const string value,const int maximum_length)
  {
   if(maximum_length<=0) return("");
   if(StringLen(value)<=maximum_length) return(value);
   return(StringSubstr(value,0,maximum_length));
  }

struct SFTSBrokerIntentAdapterPolicy
  {
   bool require_valid_execution_request;
   bool require_valid_constraints;
   bool require_terminal_connection;
   bool require_trade_permissions;
   bool require_exact_symbol;
   bool reject_unsupported_order_style;
   bool normalize_volume_downward;
   bool reject_price_mutation;
   bool enforce_volume_limit;
   bool enforce_stop_level;
   bool use_first_take_profit;
   bool reject_duplicate_intent;
   bool valid;

   void Reset()
     {
      require_valid_execution_request=true;
      require_valid_constraints=true;
      require_terminal_connection=true;
      require_trade_permissions=true;
      require_exact_symbol=true;
      reject_unsupported_order_style=true;
      normalize_volume_downward=true;
      reject_price_mutation=true;
      enforce_volume_limit=true;
      enforce_stop_level=true;
      use_first_take_profit=true;
      reject_duplicate_intent=true;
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
         error_message="Broker Intent adapter policy is not marked valid.";
         return(false);
        }
      if(!require_valid_execution_request || !require_valid_constraints ||
         !require_terminal_connection || !require_trade_permissions ||
         !require_exact_symbol || !reject_unsupported_order_style ||
         !normalize_volume_downward || !reject_price_mutation ||
         !enforce_volume_limit || !enforce_stop_level ||
         !use_first_take_profit || !reject_duplicate_intent)
        {
         error_message="Broker Intent policy weakens mandatory fail-closed controls.";
         return(false);
        }
      return(true);
     }
  };

struct SFTSBrokerIntentAdapterResult
  {
   int schema_version;
   ulong operation_id;
   ulong adapter_cycle_id;
   ulong execution_request_id;
   ulong intent_id;
   ENUM_FTS_BROKER_INTENT_ADAPTER_STATE state;
   ENUM_FTS_BROKER_INTENT_ADAPTER_ISSUE issue;
   datetime operation_time;
   bool accepted;
   bool intent_built;
   bool volume_reduced;
   bool prices_unchanged;
   bool broker_request_built;
   bool order_check_performed;
   bool order_send_performed;
   bool execution_enabled;
   bool valid;
   string message;
   string error_message;
   SFTSExecutionIntent intent;
   SFTSBrokerExecutionConstraints constraints;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_BROKER_INTENT_ADAPTER_SCHEMA_VERSION;
      operation_id=0;
      adapter_cycle_id=0;
      execution_request_id=0;
      intent_id=0;
      state=FTS_BROKER_INTENT_ADAPTER_STATE_CREATED;
      issue=FTS_BROKER_INTENT_ADAPTER_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      intent_built=false;
      volume_reduced=false;
      prices_unchanged=false;
      broker_request_built=false;
      order_check_performed=false;
      order_send_performed=false;
      execution_enabled=false;
      valid=false;
      message="";
      error_message="";
      intent.Reset();
      constraints.Reset();
      operation_result.Reset();
     }

   bool IsBuilt() const
     {
      return(valid && accepted && intent_built &&
             prices_unchanged && !broker_request_built &&
             !order_check_performed && !order_send_performed &&
             !execution_enabled &&
             state==FTS_BROKER_INTENT_ADAPTER_STATE_INTENT_BUILT &&
             issue==FTS_BROKER_INTENT_ADAPTER_ISSUE_NONE);
     }
  };

class CFTSBrokerConstraintExecutionIntentAdapter
  {
private:
   SFTSBrokerIntentAdapterPolicy m_policy;
   ENUM_FTS_BROKER_INTENT_ADAPTER_STATE m_state;
   ulong m_adapter_cycle_id;
   ulong m_next_operation_id;
   ulong m_next_intent_id;
   ulong m_built_request_id;
   bool m_configured;
   bool m_cycle_active;
   bool m_invalidated;
   bool m_intent_built;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0) m_next_operation_id=1;
      const ulong value=m_next_operation_id++;
      if(m_next_operation_id==0) m_next_operation_id=1;
      return(value);
     }

   ulong NextIntentId()
     {
      if(m_next_intent_id==0) m_next_intent_id=1;
      const ulong value=m_next_intent_id++;
      if(m_next_intent_id==0) m_next_intent_id=1;
      return(value);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_BROKER_INTENT_ADAPTER_ISSUE issue,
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
            "broker_constraint_execution_intent_adapter",
            message,operation_result,operation_error))
        {
         error_message=operation_error;
         return(false);
        }
      return(true);
     }

   bool Reject(const ulong execution_request_id,
               const datetime operation_time,
               const ENUM_FTS_BROKER_INTENT_ADAPTER_ISSUE issue,
               const string message,
               SFTSBrokerIntentAdapterResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_BROKER_INTENT_ADAPTER_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.adapter_cycle_id=(m_adapter_cycle_id==0 ? 1 : m_adapter_cycle_id);
      result.execution_request_id=(execution_request_id==0 ? 1 : execution_request_id);
      result.state=FTS_BROKER_INTENT_ADAPTER_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time<=0 ? TimeLocal() : operation_time);
      result.message=FTSBrokerIntentTrimText(message,FTS_BROKER_INTENT_ADAPTER_MAX_TEXT_LENGTH);
      result.error_message=FTSBrokerIntentAdapterIssueToString(issue);

      if(!BuildOperation(result.operation_id,false,issue,result.operation_time,
                         result.message,result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool ResolveDirection(
      const ENUM_FTS_APPROVED_TRADE_DIRECTION source_direction,
      ENUM_FTS_ENTRY_DIRECTION &target_direction)
     {
      target_direction=FTS_ENTRY_DIRECTION_NONE;
      if(source_direction==FTS_APPROVED_DIRECTION_BUY)
        {
         target_direction=FTS_ENTRY_BUY;
         return(true);
        }
      if(source_direction==FTS_APPROVED_DIRECTION_SELL)
        {
         target_direction=FTS_ENTRY_SELL;
         return(true);
        }
      return(false);
     }

   bool ResolveSubmissionType(
      const ENUM_FTS_APPROVED_ORDER_STYLE source_style,
      ENUM_FTS_EXECUTION_SUBMISSION_TYPE &submission_type)
     {
      submission_type=FTS_EXECUTION_SUBMISSION_NONE;
      if(source_style==FTS_APPROVED_ORDER_STYLE_MARKET)
        {
         submission_type=FTS_EXECUTION_SUBMISSION_MARKET;
         return(true);
        }
      if(source_style==FTS_APPROVED_ORDER_STYLE_LIMIT)
        {
         submission_type=FTS_EXECUTION_SUBMISSION_LIMIT;
         return(true);
        }
      if(source_style==FTS_APPROVED_ORDER_STYLE_STOP)
        {
         submission_type=FTS_EXECUTION_SUBMISSION_STOP;
         return(true);
        }
      return(false);
     }

   double NormalizeVolumeDown(const double volume,
                              const SFTSBrokerExecutionConstraints &constraints)
     {
      if(constraints.volume_step<=0.0)
         return(0.0);

      const double steps=MathFloor(
         (volume-constraints.volume_minimum+
          FTS_BROKER_INTENT_ADAPTER_EPSILON)/
         constraints.volume_step);

      double normalized=constraints.volume_minimum+
                        MathMax(0.0,steps)*constraints.volume_step;

      if(normalized>volume+FTS_BROKER_INTENT_ADAPTER_EPSILON)
         normalized-=constraints.volume_step;

      return(NormalizeDouble(normalized,8));
     }

   bool PriceAligned(const double price,
                     const SFTSBrokerExecutionConstraints &constraints)
     {
      const double normalized=
         FTSExecutionNormalizePrice(price,constraints.tick_size,constraints.digits);

      return(MathAbs(normalized-price)<=
             FTS_BROKER_INTENT_ADAPTER_EPSILON);
     }

   bool ValidateStopLevel(
      const SFTSApprovedPlanExecutionRequest &request,
      const SFTSBrokerExecutionConstraints &constraints,
      string &error_message)
     {
      error_message="";
      if(constraints.stops_level_points<=0)
         return(true);

      const double minimum_distance=
         (double)constraints.stops_level_points*constraints.point;

      if(MathAbs(request.entry_price-request.stop_loss_price)+
         FTS_BROKER_INTENT_ADAPTER_EPSILON<minimum_distance)
        {
         error_message="Entry-to-Stop-Loss distance is below broker stop level.";
         return(false);
        }

      if(MathAbs(request.target_prices[0]-request.entry_price)+
         FTS_BROKER_INTENT_ADAPTER_EPSILON<minimum_distance)
        {
         error_message="Entry-to-TP1 distance is below broker stop level.";
         return(false);
        }

      return(true);
     }

public:
   CFTSBrokerConstraintExecutionIntentAdapter()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_state=FTS_BROKER_INTENT_ADAPTER_STATE_CREATED;
      m_adapter_cycle_id=0;
      m_next_operation_id=1;
      m_next_intent_id=1;
      m_built_request_id=0;
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
      m_intent_built=false;
     }

   bool Configure(const SFTSBrokerIntentAdapterPolicy &policy,
                  string &error_message)
     {
      error_message="";
      string policy_error="";
      if(!policy.Validate(policy_error))
        {
         m_state=FTS_BROKER_INTENT_ADAPTER_STATE_FAILED;
         error_message=policy_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;
      m_state=FTS_BROKER_INTENT_ADAPTER_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong execution_cycle_id,
                   const datetime cycle_start_time,
                   SFTSBrokerIntentAdapterResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(execution_cycle_id==0 ? 1 : execution_cycle_id);
      const datetime safe_time=(cycle_start_time<=0 ? TimeLocal() : cycle_start_time);

      if(!m_configured)
         return(Reject(safe_cycle,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Broker Intent adapter is not configured.",
                       result,error_message));

      if(execution_cycle_id==0 || cycle_start_time<=0)
         return(Reject(safe_cycle,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_CYCLE,
                       "Broker Intent cycle identity is invalid.",
                       result,error_message));

      m_adapter_cycle_id=execution_cycle_id;
      m_built_request_id=0;
      m_cycle_active=true;
      m_invalidated=false;
      m_intent_built=false;
      m_state=FTS_BROKER_INTENT_ADAPTER_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=m_adapter_cycle_id;
      result.execution_request_id=m_adapter_cycle_id;
      result.state=FTS_BROKER_INTENT_ADAPTER_STATE_CYCLE_ACTIVE;
      result.issue=FTS_BROKER_INTENT_ADAPTER_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.message="Broker Constraint normalization cycle started.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         cycle_start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool BuildExecutionIntent(
      const SFTSApprovedPlanExecutionRequest &execution_request,
      const SFTSBrokerExecutionConstraints &constraints,
      const datetime build_time,
      SFTSBrokerIntentAdapterResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_request=(execution_request.request_id==0 ?
                                1 : execution_request.request_id);
      const datetime safe_time=(build_time<=0 ? TimeLocal() : build_time);

      if(!m_configured)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Broker Intent adapter is not configured.",
                       result,error_message));

      if(!m_cycle_active)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_STATE,
                       "No active Broker Intent cycle exists.",
                       result,error_message));

      if(m_invalidated)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_CYCLE_INVALIDATED,
                       "Broker Intent cycle is invalidated.",
                       result,error_message));

      if(m_policy.reject_duplicate_intent && m_intent_built)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_DUPLICATE_INTENT,
                       "The active cycle already built an execution intent.",
                       result,error_message));

      string request_error="";
      if(!execution_request.Validate(request_error))
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_EXECUTION_REQUEST,
                       "Execution request is invalid: "+request_error,
                       result,error_message));

      string constraints_error="";
      SFTSBrokerExecutionConstraints mutable_constraints=constraints;
      if(!FTSValidateBrokerExecutionConstraints(
            mutable_constraints,constraints_error))
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_INVALID_CONSTRAINTS,
                       "Broker constraints are invalid: "+constraints_error,
                       result,error_message));

      if(execution_request.adapter_cycle_id!=m_adapter_cycle_id)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_STALE_CYCLE,
                       "Execution request references another adapter cycle.",
                       result,error_message));

      if(m_policy.require_exact_symbol &&
         execution_request.symbol!=constraints.symbol)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_SYMBOL_MISMATCH,
                       "Execution request and broker constraints symbols differ.",
                       result,error_message));

      if(m_policy.require_terminal_connection &&
         !constraints.terminal_connected)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_TERMINAL_DISCONNECTED,
                       "Terminal connection is unavailable.",
                       result,error_message));

      if(m_policy.require_trade_permissions &&
         (!constraints.terminal_trade_allowed ||
          !constraints.account_trade_allowed ||
          !constraints.expert_trade_allowed))
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_TRADING_DISABLED,
                       "Terminal, account, or Expert trading permission is unavailable.",
                       result,error_message));

      ENUM_FTS_ENTRY_DIRECTION direction=FTS_ENTRY_DIRECTION_NONE;
      ENUM_FTS_EXECUTION_SUBMISSION_TYPE submission=FTS_EXECUTION_SUBMISSION_NONE;

      if(!ResolveDirection(execution_request.direction,direction))
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_DIRECTION_INVALID,
                       "Approved direction cannot be translated.",
                       result,error_message));

      if(!ResolveSubmissionType(execution_request.order_style,submission))
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_ORDER_STYLE_UNSUPPORTED,
                       "Approved order style is unsupported.",
                       result,error_message));

      if((submission==FTS_EXECUTION_SUBMISSION_MARKET &&
          !constraints.market_orders_allowed) ||
         (submission==FTS_EXECUTION_SUBMISSION_LIMIT &&
          !constraints.limit_orders_allowed) ||
         (submission==FTS_EXECUTION_SUBMISSION_STOP &&
          !constraints.stop_orders_allowed))
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_ORDER_MODE_UNAVAILABLE,
                       "Broker order mode does not permit the approved submission type.",
                       result,error_message));

      if(execution_request.approved_volume<
         constraints.volume_minimum-FTS_BROKER_INTENT_ADAPTER_EPSILON)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_BELOW_MINIMUM,
                       "Risk-approved volume is below broker minimum.",
                       result,error_message));

      if(execution_request.approved_volume>
         constraints.volume_maximum+FTS_BROKER_INTENT_ADAPTER_EPSILON)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_ABOVE_MAXIMUM,
                       "Risk-approved volume exceeds broker maximum.",
                       result,error_message));

      if(m_policy.enforce_volume_limit &&
         constraints.volume_limit>0.0 &&
         execution_request.approved_volume>
            constraints.volume_limit+FTS_BROKER_INTENT_ADAPTER_EPSILON)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_LIMIT_EXCEEDED,
                       "Risk-approved volume exceeds broker directional limit.",
                       result,error_message));

      const double normalized_volume=
         NormalizeVolumeDown(execution_request.approved_volume,constraints);

      if(normalized_volume<=0.0 ||
         normalized_volume<
            constraints.volume_minimum-FTS_BROKER_INTENT_ADAPTER_EPSILON)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_INVALID,
                       "Broker-aligned volume is invalid.",
                       result,error_message));

      if(normalized_volume>
         execution_request.approved_volume+
            FTS_BROKER_INTENT_ADAPTER_EPSILON)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_VOLUME_NORMALIZATION_INCREASE,
                       "Volume normalization would increase Risk-approved exposure.",
                       result,error_message));

      if(m_policy.reject_price_mutation &&
         (!PriceAligned(execution_request.entry_price,constraints) ||
          !PriceAligned(execution_request.stop_loss_price,constraints) ||
          !PriceAligned(execution_request.target_prices[0],constraints)))
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_PRICE_NOT_ALIGNED,
                       "Entry, Stop Loss, or TP1 is not broker tick-aligned; mutation is forbidden.",
                       result,error_message));

      string stop_error="";
      if(m_policy.enforce_stop_level &&
         !ValidateStopLevel(execution_request,constraints,stop_error))
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_STOP_LEVEL_VIOLATION,
                       stop_error,result,error_message));

      if(build_time<=0 ||
         build_time>=execution_request.expiration_time)
         return(Reject(safe_request,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_EXPIRATION_INVALID,
                       "Execution request is expired or build time is invalid.",
                       result,error_message));

      SFTSExecutionIntent intent;
      intent.Reset();
      intent.intent_id=NextIntentId();
      intent.candidate_id=execution_request.candidate_id;
      intent.risk_decision_id=execution_request.risk_decision_id;
      intent.symbol=execution_request.symbol;
      intent.timeframe=execution_request.timeframe;
      intent.direction=direction;
      intent.submission_type=submission;
      intent.approved_volume=normalized_volume;
      intent.requested_entry_price=execution_request.entry_price;
      intent.stop_loss_price=execution_request.stop_loss_price;
      intent.take_profit_price=execution_request.target_prices[0];
      intent.candidate_time=execution_request.request_created_time;
      intent.risk_evaluation_time=execution_request.request_created_time;
      intent.expiration_time=execution_request.expiration_time;
      intent.creation_time=build_time;
      intent.candidate_valid=true;
      intent.candidate_risk_eligible=true;
      intent.risk_decision_valid=true;
      intent.risk_approved=true;
      intent.risk_consumed=false;
      intent.executable=true;
      intent.valid=true;
      intent.summary="Broker-normalized execution intent from immutable approved plan.";

      string intent_error="";
      if(!FTSValidateExecutionIntent(intent,intent_error))
         return(Reject(safe_request,build_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_INTENT_INVALID,
                       "Built execution intent is invalid: "+intent_error,
                       result,error_message));

      m_intent_built=true;
      m_built_request_id=execution_request.request_id;
      m_state=FTS_BROKER_INTENT_ADAPTER_STATE_INTENT_BUILT;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=m_adapter_cycle_id;
      result.execution_request_id=execution_request.request_id;
      result.intent_id=intent.intent_id;
      result.state=FTS_BROKER_INTENT_ADAPTER_STATE_INTENT_BUILT;
      result.issue=FTS_BROKER_INTENT_ADAPTER_ISSUE_NONE;
      result.operation_time=build_time;
      result.accepted=true;
      result.intent_built=true;
      result.volume_reduced=
         normalized_volume<
            execution_request.approved_volume-
            FTS_BROKER_INTENT_ADAPTER_EPSILON;
      result.prices_unchanged=true;
      result.broker_request_built=false;
      result.order_check_performed=false;
      result.order_send_performed=false;
      result.execution_enabled=false;
      result.message="Broker constraints validated and execution intent built.";
      result.intent=intent;
      result.constraints=constraints;

      if(!BuildOperation(result.operation_id,true,result.issue,build_time,
                         result.message,result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool InvalidateCycle(const ulong execution_cycle_id,
                        const datetime invalidation_time,
                        const string reason,
                        SFTSBrokerIntentAdapterResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(execution_cycle_id==0 ? 1 : execution_cycle_id);
      const datetime safe_time=(invalidation_time<=0 ? TimeLocal() : invalidation_time);

      if(!m_configured)
         return(Reject(safe_cycle,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Broker Intent adapter is not configured.",
                       result,error_message));

      if(execution_cycle_id==0 || execution_cycle_id!=m_adapter_cycle_id)
         return(Reject(safe_cycle,safe_time,
                       FTS_BROKER_INTENT_ADAPTER_ISSUE_STALE_CYCLE,
                       "Invalidation references a non-active cycle.",
                       result,error_message));

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_BROKER_INTENT_ADAPTER_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.adapter_cycle_id=m_adapter_cycle_id;
      result.execution_request_id=(m_built_request_id==0 ?
                                   m_adapter_cycle_id : m_built_request_id);
      result.state=FTS_BROKER_INTENT_ADAPTER_STATE_INVALIDATED;
      result.issue=FTS_BROKER_INTENT_ADAPTER_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.message=FTSBrokerIntentTrimText(
         reason,FTS_BROKER_INTENT_ADAPTER_MAX_TEXT_LENGTH);
      if(StringLen(result.message)==0)
         result.message="Broker Intent adapter cycle invalidated.";
      result.error_message="EXPLICIT_INVALIDATION";

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool IntentBuilt() const { return(m_intent_built); }
   ulong BuiltRequestId() const { return(m_built_request_id); }
   ENUM_FTS_BROKER_INTENT_ADAPTER_STATE State() const { return(m_state); }
  };

#endif // FTS_BROKER_CONSTRAINT_EXECUTION_INTENT_ADAPTER_MQH
