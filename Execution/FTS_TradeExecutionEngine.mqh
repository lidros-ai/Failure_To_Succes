//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_TradeExecutionEngine.mqh                            |
//+------------------------------------------------------------------+
#ifndef FTS_TRADE_EXECUTION_ENGINE_MQH
#define FTS_TRADE_EXECUTION_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>

#include <Failure_To_Success/Entry/FTS_EntryEngine.mqh>
#include <Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh>
#include <Failure_To_Success/Core/FTS_ExecutionPlanIntegrity.mqh>
#include <Failure_To_Success/Core/FTS_ExecutionOutboxContract.mqh>

//+------------------------------------------------------------------+
//| Execution constants.                                             |
//+------------------------------------------------------------------+
#define FTS_MAX_EXECUTION_RECORDS                    2000
#define FTS_MAX_EXECUTION_POSITION_ACTION_RECORDS    2000
#define FTS_MAX_EXECUTION_RETRIES                      10
#define FTS_MAX_EXECUTION_COMMENT_LENGTH               31
#define FTS_DEFAULT_EXECUTION_DEVIATION_POINTS         20
#define FTS_DEFAULT_EXECUTION_RETRY_COUNT                2
#define FTS_DEFAULT_EXECUTION_RETRY_DELAY_MS           250
#define FTS_DEFAULT_EXECUTION_TIMEOUT_MS             5000
#define FTS_EXECUTION_NUMERIC_EPSILON           0.00000001

//+------------------------------------------------------------------+
//| Trade Execution Engine lifecycle state.                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_ENGINE_STATE
  {
   FTS_EXECUTION_ENGINE_UNINITIALIZED = 0,
   FTS_EXECUTION_ENGINE_CONFIGURED,
   FTS_EXECUTION_ENGINE_INITIALIZING,
   FTS_EXECUTION_ENGINE_INITIALIZED,
   FTS_EXECUTION_ENGINE_RUNNING,
   FTS_EXECUTION_ENGINE_STOPPED,
   FTS_EXECUTION_ENGINE_FAILED,
   FTS_EXECUTION_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Execution processing state.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_STATE
  {
   FTS_EXECUTION_STATE_NONE = 0,
   FTS_EXECUTION_STATE_CREATED,
   FTS_EXECUTION_STATE_VALIDATING,
   FTS_EXECUTION_STATE_VALIDATED,
   FTS_EXECUTION_STATE_BUILDING_REQUEST,
   FTS_EXECUTION_STATE_REQUEST_READY,
   FTS_EXECUTION_STATE_SENDING,
   FTS_EXECUTION_STATE_RETRYING,
   FTS_EXECUTION_STATE_ACCEPTED,
   FTS_EXECUTION_STATE_FILLED,
   FTS_EXECUTION_STATE_PARTIALLY_FILLED,
   FTS_EXECUTION_STATE_PENDING,
   FTS_EXECUTION_STATE_REJECTED,
   FTS_EXECUTION_STATE_FAILED,
   FTS_EXECUTION_STATE_CANCELLED,
   FTS_EXECUTION_STATE_ARCHIVED
  };

//+------------------------------------------------------------------+
//| Final execution outcome.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_OUTCOME
  {
   FTS_EXECUTION_OUTCOME_NONE = 0,
   FTS_EXECUTION_OUTCOME_FILLED,
   FTS_EXECUTION_OUTCOME_PARTIAL_FILL,
   FTS_EXECUTION_OUTCOME_PENDING_PLACED,
   FTS_EXECUTION_OUTCOME_REJECTED,
   FTS_EXECUTION_OUTCOME_FAILED,
   FTS_EXECUTION_OUTCOME_CANCELLED
  };

//+------------------------------------------------------------------+
//| Execution rejection or failure reason.                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_REJECTION_REASON
  {
   FTS_EXECUTION_REJECTION_NONE = 0,
   FTS_EXECUTION_REJECTION_INVALID_CONFIGURATION,
   FTS_EXECUTION_REJECTION_ENGINE_NOT_OPERATIONAL,
   FTS_EXECUTION_REJECTION_INVALID_ENTRY_CANDIDATE,
   FTS_EXECUTION_REJECTION_INVALID_RISK_DECISION,
   FTS_EXECUTION_REJECTION_RISK_NOT_APPROVED,
   FTS_EXECUTION_REJECTION_RISK_DECISION_CONSUMED,
   FTS_EXECUTION_REJECTION_CANDIDATE_ID_MISMATCH,
   FTS_EXECUTION_REJECTION_SYMBOL_MISMATCH,
   FTS_EXECUTION_REJECTION_TIMEFRAME_MISMATCH,
   FTS_EXECUTION_REJECTION_DIRECTION_MISMATCH,
   FTS_EXECUTION_REJECTION_DUPLICATE_EXECUTION,
   FTS_EXECUTION_REJECTION_INVALID_VOLUME,
   FTS_EXECUTION_REJECTION_VOLUME_BELOW_MINIMUM,
   FTS_EXECUTION_REJECTION_VOLUME_ABOVE_MAXIMUM,
   FTS_EXECUTION_REJECTION_VOLUME_STEP_INVALID,
   FTS_EXECUTION_REJECTION_INVALID_ENTRY_PRICE,
   FTS_EXECUTION_REJECTION_INVALID_STOP_LOSS,
   FTS_EXECUTION_REJECTION_INVALID_TAKE_PROFIT,
   FTS_EXECUTION_REJECTION_STOP_TOO_CLOSE,
   FTS_EXECUTION_REJECTION_PRICE_NOT_NORMALIZED,
   FTS_EXECUTION_REJECTION_VOLUME_NOT_NORMALIZED,
   FTS_EXECUTION_REJECTION_SYMBOL_TRADING_DISABLED,
   FTS_EXECUTION_REJECTION_TERMINAL_TRADING_DISABLED,
   FTS_EXECUTION_REJECTION_ACCOUNT_TRADING_DISABLED,
   FTS_EXECUTION_REJECTION_MARKET_CLOSED,
   FTS_EXECUTION_REJECTION_UNSUPPORTED_ORDER_TYPE,
   FTS_EXECUTION_REJECTION_UNSUPPORTED_FILL_MODE,
   FTS_EXECUTION_REJECTION_INVALID_REQUEST,
   FTS_EXECUTION_REJECTION_ORDER_CHECK_FAILED,
   FTS_EXECUTION_REJECTION_ORDER_SEND_FAILED,
   FTS_EXECUTION_REJECTION_REQUOTE,
   FTS_EXECUTION_REJECTION_PRICE_CHANGED,
   FTS_EXECUTION_REJECTION_NO_CONNECTION,
   FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY,
   FTS_EXECUTION_REJECTION_INSUFFICIENT_MARGIN,
   FTS_EXECUTION_REJECTION_INVALID_STOPS,
   FTS_EXECUTION_REJECTION_TIMEOUT,
   FTS_EXECUTION_REJECTION_RETRY_EXHAUSTED,
   FTS_EXECUTION_REJECTION_POSITION_NOT_FOUND,
   FTS_EXECUTION_REJECTION_MAGIC_MISMATCH,
   FTS_EXECUTION_REJECTION_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Retry policy.                                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_RETRY_POLICY
  {
   FTS_EXECUTION_RETRY_NONE = 0,
   FTS_EXECUTION_RETRY_BUSY,
   FTS_EXECUTION_RETRY_CONNECTION,
   FTS_EXECUTION_RETRY_REQUOTE,
   FTS_EXECUTION_RETRY_TRANSIENT
  };

//+------------------------------------------------------------------+
//| Requested filling policy.                                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_FILL_POLICY
  {
   FTS_EXECUTION_FILL_AUTO = 0,
   FTS_EXECUTION_FILL_FOK,
   FTS_EXECUTION_FILL_IOC,
   FTS_EXECUTION_FILL_RETURN
  };

//+------------------------------------------------------------------+
//| Execution submission type.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_SUBMISSION_TYPE
  {
   FTS_EXECUTION_SUBMISSION_NONE = 0,
   FTS_EXECUTION_SUBMISSION_MARKET,
   FTS_EXECUTION_SUBMISSION_LIMIT,
   FTS_EXECUTION_SUBMISSION_STOP,
   FTS_EXECUTION_SUBMISSION_STOP_LIMIT
  };

//+------------------------------------------------------------------+
//| Position-management action kind for the shared broker contract.  |
//| Program 14: Position's break-even/trailing/modify-SL/modify-TP/  |
//| modify-SL-TP actions all collapse into MODIFY (TRADE_ACTION_SLTP)|
//| and its partial-close/full-close actions collapse into CLOSE     |
//| (TRADE_ACTION_DEAL, close-by-ticket) -- mirroring how Position's  |
//| own CFTSPositionRequestBuilder::Build() already collapses all 7  |
//| action types into these same 2 broker-request shapes.            |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_POSITION_ACTION_KIND
  {
   FTS_EXECUTION_POSITION_ACTION_MODIFY = 0,
   FTS_EXECUTION_POSITION_ACTION_CLOSE
  };

//+------------------------------------------------------------------+
//| One execution rejection.                                         |
//+------------------------------------------------------------------+
struct SFTSExecutionRejection
  {
   ENUM_FTS_EXECUTION_REJECTION_REASON reason;

   string                              message;

   double                              observed_value;
   double                              permitted_value;

   uint                                broker_retcode;
   int                                 terminal_error;

   bool                                retryable;
   bool                                hard_veto;
   bool                                valid;

   //+------------------------------------------------------------------+
   //| Reset rejection.                                                |
   //+------------------------------------------------------------------+
   void Reset()
     {
      reason =
         FTS_EXECUTION_REJECTION_NONE;

      message =
         "";

      observed_value =
         0.0;

      permitted_value =
         0.0;

      broker_retcode =
         0;

      terminal_error =
         0;

      retryable =
         false;

      hard_veto =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Complete Trade Execution configuration.                          |
//+------------------------------------------------------------------+
struct SFTSTradeExecutionConfig
  {
   ulong                           magic_number;

   ENUM_FTS_EXECUTION_RETRY_POLICY retry_policy;
   ENUM_FTS_EXECUTION_FILL_POLICY  fill_policy;

   uint                            maximum_deviation_points;
   uint                            maximum_retries;
   uint                            retry_delay_milliseconds;
   uint                            execution_timeout_milliseconds;

   string                          comment_prefix;

   bool                            require_risk_approval;
   bool                            require_unconsumed_risk_decision;
   bool                            enforce_candidate_identity;
   bool                            enforce_symbol_match;
   bool                            enforce_timeframe_match;
   bool                            enforce_direction_match;
   bool                            enforce_broker_volume_limits;
   bool                            enforce_broker_stop_level;
   bool                            normalize_prices;
   bool                            normalize_volume;
   bool                            run_order_check;
   bool                            reject_duplicate_execution;
   bool                            attach_stop_loss;
   bool                            attach_first_take_profit;
   bool                            allow_market_orders;
   bool                            allow_limit_orders;
   bool                            allow_stop_orders;
   bool                            allow_stop_limit_orders;
   bool                            publish_events;
   bool                            log_successes;
   bool                            log_rejections;
   bool                            log_retries;

   //+------------------------------------------------------------------+
   //| Set safe defaults.                                              |
   //+------------------------------------------------------------------+
   void SetDefaults()
     {
      magic_number =
         18000001;

      retry_policy =
         FTS_EXECUTION_RETRY_TRANSIENT;

      fill_policy =
         FTS_EXECUTION_FILL_AUTO;

      maximum_deviation_points =
         FTS_DEFAULT_EXECUTION_DEVIATION_POINTS;

      maximum_retries =
         FTS_DEFAULT_EXECUTION_RETRY_COUNT;

      retry_delay_milliseconds =
         FTS_DEFAULT_EXECUTION_RETRY_DELAY_MS;

      execution_timeout_milliseconds =
         FTS_DEFAULT_EXECUTION_TIMEOUT_MS;

      comment_prefix =
         "FTS";

      require_risk_approval =
         true;

      require_unconsumed_risk_decision =
         true;

      enforce_candidate_identity =
         true;

      enforce_symbol_match =
         true;

      enforce_timeframe_match =
         true;

      enforce_direction_match =
         true;

      enforce_broker_volume_limits =
         true;

      enforce_broker_stop_level =
         true;

      normalize_prices =
         true;

      normalize_volume =
         true;

      run_order_check =
         true;

      reject_duplicate_execution =
         true;

      attach_stop_loss =
         true;

      attach_first_take_profit =
         true;

      allow_market_orders =
         true;

      allow_limit_orders =
         true;

      allow_stop_orders =
         true;

      allow_stop_limit_orders =
         false;

      publish_events =
         true;

      log_successes =
         true;

      log_rejections =
         true;

      log_retries =
         true;
     }

   //+------------------------------------------------------------------+
   //| Validate configuration.                                         |
   //+------------------------------------------------------------------+
   bool Validate(
      string &error_message)
     {
      error_message =
         "";

      if(magic_number == 0)
        {
         error_message =
            "Execution magic number cannot be zero.";

         return(false);
        }

      if(retry_policy <
            FTS_EXECUTION_RETRY_NONE ||
         retry_policy >
            FTS_EXECUTION_RETRY_TRANSIENT)
        {
         error_message =
            "Execution retry policy is invalid.";

         return(false);
        }

      if(fill_policy <
            FTS_EXECUTION_FILL_AUTO ||
         fill_policy >
            FTS_EXECUTION_FILL_RETURN)
        {
         error_message =
            "Execution fill policy is invalid.";

         return(false);
        }

      if(maximum_retries >
         FTS_MAX_EXECUTION_RETRIES)
        {
         error_message =
            "Maximum execution retries exceed the supported limit.";

         return(false);
        }

      if(retry_policy ==
            FTS_EXECUTION_RETRY_NONE &&
         maximum_retries != 0)
        {
         error_message =
            "No-retry policy requires maximum retries to be zero.";

         return(false);
        }

      if(retry_policy !=
            FTS_EXECUTION_RETRY_NONE &&
         maximum_retries == 0)
        {
         error_message =
            "Enabled retry policy requires at least one retry.";

         return(false);
        }

      if(execution_timeout_milliseconds == 0)
        {
         error_message =
            "Execution timeout must be positive.";

         return(false);
        }

      if(StringLen(
            comment_prefix) == 0)
        {
         error_message =
            "Execution comment prefix cannot be empty.";

         return(false);
        }

      if(StringLen(
            comment_prefix) >
         FTS_MAX_EXECUTION_COMMENT_LENGTH)
        {
         error_message =
            "Execution comment prefix exceeds the supported length.";

         return(false);
        }

      if(!allow_market_orders &&
         !allow_limit_orders &&
         !allow_stop_orders &&
         !allow_stop_limit_orders)
        {
         error_message =
            "At least one execution order type must be enabled.";

         return(false);
        }

      if(require_risk_approval &&
         !require_unconsumed_risk_decision)
        {
         error_message =
            "Risk approval enforcement requires unconsumed-decision enforcement.";

         return(false);
        }

      //+------------------------------------------------------------------+
      //| PGM-26 Phase 05 (F-007): OrderCheck bypass prohibition.         |
      //| Disabling the broker preflight while risk-approval enforcement  |
      //| is on would let margin/stop-constraint failures surface only    |
      //| as live retcodes; that combination is rejected at Configure.    |
      //+------------------------------------------------------------------+
      if(require_risk_approval &&
         !run_order_check)
        {
         error_message =
            "Risk approval enforcement requires run_order_check=true "
            "(OrderCheck bypass is prohibited under approval enforcement).";

         return(false);
        }

      return(true);
     }
   };

//+------------------------------------------------------------------+
//| Broker constraints used by execution.                            |
//+------------------------------------------------------------------+
struct SFTSBrokerExecutionConstraints
  {
   string symbol;

   double point;
   double tick_size;

   double volume_minimum;
   double volume_maximum;
   double volume_step;
   double volume_limit;

   int    digits;
   int    stops_level_points;
   int    freeze_level_points;

   long   trade_mode;
   long   order_mode;
   long   filling_mode;
   long   expiration_mode;

   bool   terminal_connected;
   bool   terminal_trade_allowed;
   bool   account_trade_allowed;
   bool   expert_trade_allowed;
   bool   market_orders_allowed;
   bool   limit_orders_allowed;
   bool   stop_orders_allowed;
   bool   stop_limit_orders_allowed;
   bool   stop_loss_allowed;
   bool   take_profit_allowed;
   bool   valid;

   string error_message;

   //+------------------------------------------------------------------+
   //| Reset constraints.                                              |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      point =
         0.0;

      tick_size =
         0.0;

      volume_minimum =
         0.0;

      volume_maximum =
         0.0;

      volume_step =
         0.0;

      volume_limit =
         0.0;

      digits =
         0;

      stops_level_points =
         0;

      freeze_level_points =
         0;

      trade_mode =
         0;

      order_mode =
         0;

      filling_mode =
         0;

      expiration_mode =
         0;

      terminal_connected =
         false;

      terminal_trade_allowed =
         false;

      account_trade_allowed =
         false;

      expert_trade_allowed =
         false;

      market_orders_allowed =
         false;

      limit_orders_allowed =
         false;

      stop_orders_allowed =
         false;

      stop_limit_orders_allowed =
         false;

      stop_loss_allowed =
         false;

      take_profit_allowed =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validated execution intent.                                      |
//+------------------------------------------------------------------+
struct SFTSExecutionIntent
  {
   ulong                              intent_id;
   ulong                              candidate_id;
   ulong                              risk_decision_id;

   string                             symbol;
   ENUM_TIMEFRAMES                    timeframe;

   ENUM_FTS_ENTRY_DIRECTION           direction;
   ENUM_FTS_EXECUTION_SUBMISSION_TYPE submission_type;

   double                             approved_volume;
   double                             requested_entry_price;
   double                             stop_loss_price;
   double                             take_profit_price;

   datetime                           candidate_time;
   datetime                           risk_evaluation_time;
   datetime                           expiration_time;
   datetime                           creation_time;

   bool                               candidate_valid;
   bool                               candidate_risk_eligible;
   bool                               risk_decision_valid;
   bool                               risk_approved;
   bool                               risk_consumed;
   bool                               executable;
   bool                               valid;

   string                             summary;
   string                             error_message;

   //+------------------------------------------------------------------+
   //| Reset intent.                                                   |
   //+------------------------------------------------------------------+
   void Reset()
     {
      intent_id =
         0;

      candidate_id =
         0;

      risk_decision_id =
         0;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      direction =
         FTS_ENTRY_DIRECTION_NONE;

      submission_type =
         FTS_EXECUTION_SUBMISSION_NONE;

      approved_volume =
         0.0;

      requested_entry_price =
         0.0;

      stop_loss_price =
         0.0;

      take_profit_price =
         0.0;

      candidate_time =
         0;

      risk_evaluation_time =
         0;

      expiration_time =
         0;

      creation_time =
         0;

      candidate_valid =
         false;

      candidate_risk_eligible =
         false;

      risk_decision_valid =
         false;

      risk_approved =
         false;

      risk_consumed =
         false;

      executable =
         false;

      valid =
         false;

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Immutable execution authorization supplied by ownership layer.  |
//+------------------------------------------------------------------+
struct SFTSExecutionAuthorization
  {
   ulong    binding_token;
   ulong    ownership_cycle_id;
   ulong    approved_plan_id;
   ulong    execution_request_id;
   ulong    intent_id;
   ulong    candidate_id;
   ulong    risk_decision_id;
   datetime binding_time;
   string   approved_plan_fingerprint;
   bool     bound;
   bool     consumed;
   bool     rolled_back;
   bool     valid;

   void Reset()
     {
      binding_token=0;
      ownership_cycle_id=0;
      approved_plan_id=0;
      execution_request_id=0;
      intent_id=0;
      candidate_id=0;
      risk_decision_id=0;
      binding_time=0;
      approved_plan_fingerprint="";
      bound=false;
      consumed=false;
      rolled_back=false;
      valid=false;
     }

   bool ValidateForIntent(SFTSExecutionIntent &intent,string &error_message) const
     {
      error_message="";
      if(!valid || !bound || consumed || rolled_back)
        {
         error_message="Execution authorization is not an active ownership binding.";
         return(false);
        }
      if(binding_token==0 || ownership_cycle_id==0 || approved_plan_id==0 ||
         execution_request_id==0 || intent_id==0 || candidate_id==0 ||
         risk_decision_id==0 || binding_time<=0 ||
         StringLen(approved_plan_fingerprint)==0)
        {
         error_message="Execution authorization identity is incomplete.";
         return(false);
        }
      if(intent.intent_id!=intent_id || intent.candidate_id!=candidate_id ||
         intent.risk_decision_id!=risk_decision_id)
        {
         error_message="Execution authorization does not match the broker intent identity.";
         return(false);
        }
      if(!intent.valid || !intent.executable || !intent.risk_approved ||
         intent.risk_consumed)
        {
         error_message="Broker intent is not executable under an unconsumed Risk approval.";
         return(false);
        }
      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Stored broker request.                                           |
//+------------------------------------------------------------------+
struct SFTSExecutionRequestRecord
  {
   ulong                  intent_id;
   ulong                  candidate_id;
   ulong                  risk_decision_id;

   MqlTradeRequest        request;

   ENUM_ORDER_TYPE        order_type;
   ENUM_ORDER_TYPE_FILLING filling_type;
   ENUM_ORDER_TYPE_TIME   time_type;

   double                 normalized_volume;
   double                 normalized_price;
   double                 normalized_stop_loss;
   double                 normalized_take_profit;

   datetime               build_time;

   bool                   checked;
   bool                   valid;

   string                 comment;
   string                 error_message;

   //+------------------------------------------------------------------+
   //| Reset request record.                                           |
   //+------------------------------------------------------------------+
   void Reset()
     {
      intent_id =
         0;

      candidate_id =
         0;

      risk_decision_id =
         0;

      ZeroMemory(
         request);

      order_type =
         ORDER_TYPE_BUY;

      filling_type =
         ORDER_FILLING_FOK;

      time_type =
         ORDER_TIME_GTC;

      normalized_volume =
         0.0;

      normalized_price =
         0.0;

      normalized_stop_loss =
         0.0;

      normalized_take_profit =
         0.0;

      build_time =
         0;

      checked =
         false;

      valid =
         false;

      comment =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| OrderCheck result wrapper.                                       |
//+------------------------------------------------------------------+
struct SFTSExecutionCheckResult
  {
   MqlTradeCheckResult check_result;

   uint                retcode;

   double              balance_after;
   double              equity_after;
   double              profit_after;
   double              margin_after;
   double              free_margin_after;
   double              margin_level_after;

   bool                accepted;
   bool                valid;

   string              comment;
   string              error_message;

   //+------------------------------------------------------------------+
   //| Reset check result.                                             |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ZeroMemory(
         check_result);

      retcode =
         0;

      balance_after =
         0.0;

      equity_after =
         0.0;

      profit_after =
         0.0;

      margin_after =
         0.0;

      free_margin_after =
         0.0;

      margin_level_after =
         0.0;

      accepted =
         false;

      valid =
         false;

      comment =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete broker execution result.                                |
//+------------------------------------------------------------------+
struct SFTSExecutionResult
  {
   ulong                              execution_id;
   ulong                              intent_id;
   ulong                              candidate_id;
   ulong                              risk_decision_id;

   ENUM_FTS_EXECUTION_STATE           state;
   ENUM_FTS_EXECUTION_OUTCOME         outcome;
   ENUM_FTS_EXECUTION_REJECTION_REASON failure_reason;

   MqlTradeResult                     broker_result;

   ulong                              order_ticket;
   ulong                              deal_ticket;
   ulong                              position_ticket;

   uint                               broker_retcode;
   int                                terminal_error;

   double                             requested_volume;
   double                             executed_volume;
   double                             requested_price;
   double                             executed_price;
   double                             slippage_points;

   uint                               attempts;
   ulong                              elapsed_microseconds;

   datetime                           request_time;
   datetime                           completion_time;

   bool                               broker_accepted;
   bool                               filled;
   bool                               partially_filled;
   bool                               pending_placed;
   bool                               retry_exhausted;
   bool                               successful;
   bool                               valid;

   string                             broker_comment;
   string                             summary;
   string                             error_message;

   //+------------------------------------------------------------------+
   //| Reset execution result.                                         |
   //+------------------------------------------------------------------+
   void Reset()
     {
      execution_id =
         0;

      intent_id =
         0;

      candidate_id =
         0;

      risk_decision_id =
         0;

      state =
         FTS_EXECUTION_STATE_NONE;

      outcome =
         FTS_EXECUTION_OUTCOME_NONE;

      failure_reason =
         FTS_EXECUTION_REJECTION_NONE;

      ZeroMemory(
         broker_result);

      order_ticket =
         0;

      deal_ticket =
         0;

      position_ticket =
         0;

      broker_retcode =
         0;

      terminal_error =
         0;

      requested_volume =
         0.0;

      executed_volume =
         0.0;

      requested_price =
         0.0;

      executed_price =
         0.0;

      slippage_points =
         0.0;

      attempts =
         0;

      elapsed_microseconds =
         0;

      request_time =
         0;

      completion_time =
         0;

      broker_accepted =
         false;

      filled =
         false;

      partially_filled =
         false;

      pending_placed =
         false;

      retry_exhausted =
         false;

      successful =
         false;

      valid =
         false;

      broker_comment =
         "";

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Persistent immutable execution record.                           |
//+------------------------------------------------------------------+
struct SFTSExecutionRecord
  {
   ulong                       record_id;

   SFTSExecutionIntent         intent;
   SFTSExecutionRequestRecord  request_record;
   SFTSExecutionCheckResult    check_result;
   SFTSExecutionResult         execution_result;

   datetime                    archive_time;

   bool                        risk_approval_consumed;
   bool                        duplicate_execution;
   bool                        valid;

   string                      audit_summary;
   string                      error_message;

   //+------------------------------------------------------------------+
   //| Reset execution record.                                         |
   //+------------------------------------------------------------------+
   void Reset()
     {
      record_id =
         0;

      intent.Reset();
      request_record.Reset();
      check_result.Reset();
      execution_result.Reset();

      archive_time =
         0;

      risk_approval_consumed =
         false;

      duplicate_execution =
         false;

      valid =
         false;

      audit_summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Program 14 - Position Action Contract                            |
//| Immutable broker-action intent for one Position Management       |
//| action (break-even/trailing/modify-SL/modify-TP/modify-SL-TP/    |
//| partial-close/full-close), routed through Execution instead of   |
//| Position calling OrderCheck()/OrderSend() directly. Mirrors       |
//| SFTSExecutionIntent's shape, substituting managed-position        |
//| identity for candidate/risk identity, since Position actions      |
//| carry no candidate_id or risk_decision_id.                       |
//+------------------------------------------------------------------+
struct SFTSExecutionPositionActionIntent
  {
   ulong                                    intent_id;
   ulong                                    managed_position_id;
   ulong                                    position_action_id;
   ulong                                    position_ticket;

   string                                   symbol;

   ENUM_FTS_EXECUTION_POSITION_ACTION_KIND  action_kind;

   double                                   requested_close_volume;
   double                                   requested_stop_loss;
   double                                   requested_take_profit;

   datetime                                 creation_time;
   datetime                                 expiration_time;

   bool                                     reduces_exposure;
   bool                                     improves_protection;
   bool                                     executable;
   bool                                     valid;

   string                                   summary;
   string                                   error_message;

   void Reset()
     {
      intent_id =
         0;

      managed_position_id =
         0;

      position_action_id =
         0;

      position_ticket =
         0;

      symbol =
         "";

      action_kind =
         FTS_EXECUTION_POSITION_ACTION_MODIFY;

      requested_close_volume =
         0.0;

      requested_stop_loss =
         0.0;

      requested_take_profit =
         0.0;

      creation_time =
         0;

      expiration_time =
         0;

      reduces_exposure =
         false;

      improves_protection =
         false;

      executable =
         false;

      valid =
         false;

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate one Position action intent.                             |
//+------------------------------------------------------------------+
bool FTSValidateExecutionPositionActionIntent(
   SFTSExecutionPositionActionIntent &intent,
   string                            &error_message)
  {
   error_message =
      "";

   if(!intent.valid)
     {
      error_message =
         "Position action intent is not marked valid.";

      return(false);
     }

   if(intent.intent_id == 0 ||
      intent.managed_position_id == 0 ||
      intent.position_action_id == 0 ||
      intent.position_ticket == 0)
     {
      error_message =
         "Position action intent identifiers are invalid.";

      return(false);
     }

   if(StringLen(
         intent.symbol) == 0)
     {
      error_message =
         "Position action intent symbol is empty.";

      return(false);
     }

   const bool is_close =
      intent.action_kind ==
      FTS_EXECUTION_POSITION_ACTION_CLOSE;

   if(is_close)
     {
      if(!MathIsValidNumber(
            intent.requested_close_volume) ||
         intent.requested_close_volume <= 0.0)
        {
         error_message =
            "Position close action requires a positive close volume.";

         return(false);
        }

      if(!intent.reduces_exposure)
        {
         error_message =
            "Position close action is not marked exposure-reducing.";

         return(false);
        }
     }
   else
     {
      if(intent.requested_stop_loss <= 0.0 &&
         intent.requested_take_profit <= 0.0)
        {
         error_message =
            "Position modification action contains no requested stop-loss or take-profit.";

         return(false);
        }
     }

   if(intent.creation_time <= 0)
     {
      error_message =
         "Position action intent creation time is invalid.";

      return(false);
     }

   if(intent.expiration_time > 0 &&
      intent.expiration_time <=
         intent.creation_time)
     {
      error_message =
         "Position action intent expiration must follow creation time.";

      return(false);
     }

   if(!intent.executable)
     {
      error_message =
         "Position action intent is not marked executable.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Immutable Position action authorization (ownership binding).     |
//| Mirrors SFTSExecutionAuthorization's shape and semantics for      |
//| Position-originated actions, which have no candidate_id or       |
//| risk_decision_id to carry.                                       |
//+------------------------------------------------------------------+
struct SFTSExecutionPositionActionAuthorization
  {
   ulong    binding_token;
   ulong    ownership_cycle_id;
   ulong    managed_position_id;
   ulong    position_action_id;
   datetime binding_time;
   bool     bound;
   bool     consumed;
   bool     rolled_back;
   bool     valid;

   void Reset()
     {
      binding_token =
         0;

      ownership_cycle_id =
         0;

      managed_position_id =
         0;

      position_action_id =
         0;

      binding_time =
         0;

      bound =
         false;

      consumed =
         false;

      rolled_back =
         false;

      valid =
         false;
     }

   bool ValidateForIntent(
      SFTSExecutionPositionActionIntent &intent,
      string                            &error_message) const
     {
      error_message =
         "";

      if(!valid ||
         !bound ||
         consumed ||
         rolled_back)
        {
         error_message =
            "Position action authorization is not an active ownership binding.";

         return(false);
        }

      if(binding_token == 0 ||
         ownership_cycle_id == 0 ||
         managed_position_id == 0 ||
         position_action_id == 0 ||
         binding_time <= 0)
        {
         error_message =
            "Position action authorization identity is incomplete.";

         return(false);
        }

      if(intent.managed_position_id !=
            managed_position_id ||
         intent.position_action_id !=
            position_action_id)
        {
         error_message =
            "Position action authorization does not match the broker intent identity.";

         return(false);
        }

      if(!intent.valid ||
         !intent.executable)
        {
         error_message =
            "Position action intent is not executable under this authorization.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Stored broker request for one position action.                  |
//+------------------------------------------------------------------+
struct SFTSExecutionPositionActionRequestRecord
  {
   ulong           intent_id;
   ulong           managed_position_id;
   ulong           position_action_id;

   MqlTradeRequest request;

   double          normalized_close_volume;
   double          normalized_stop_loss;
   double          normalized_take_profit;

   datetime        build_time;

   bool            checked;
   bool            valid;

   string          comment;
   string          error_message;

   void Reset()
     {
      intent_id =
         0;

      managed_position_id =
         0;

      position_action_id =
         0;

      ZeroMemory(
         request);

      normalized_close_volume =
         0.0;

      normalized_stop_loss =
         0.0;

      normalized_take_profit =
         0.0;

      build_time =
         0;

      checked =
         false;

      valid =
         false;

      comment =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate one prepared position-action request record.           |
//+------------------------------------------------------------------+
bool FTSValidateExecutionPositionActionRequestRecord(
   SFTSExecutionPositionActionRequestRecord &request_record,
   string                                   &error_message)
  {
   error_message =
      "";

   if(!request_record.valid)
     {
      error_message =
         "Position action request record is not marked valid.";

      return(false);
     }

   if(request_record.intent_id == 0 ||
      request_record.managed_position_id == 0 ||
      request_record.position_action_id == 0)
     {
      error_message =
         "Position action request record identifiers are invalid.";

      return(false);
     }

   if(StringLen(
         request_record.request.symbol) == 0)
     {
      error_message =
         "Position action request record symbol is empty.";

      return(false);
     }

   if(request_record.build_time <= 0)
     {
      error_message =
         "Position action request record build time is invalid.";

      return(false);
     }

   const bool close_action =
      request_record.request.action ==
      TRADE_ACTION_DEAL;

   if(close_action)
     {
      if(!MathIsValidNumber(
            request_record.normalized_close_volume) ||
         request_record.normalized_close_volume <= 0.0 ||
         request_record.request.volume <= 0.0)
        {
         error_message =
            "Position close request volume is invalid.";

         return(false);
        }
     }
   else
     {
      if(request_record.request.action !=
         TRADE_ACTION_SLTP)
        {
         error_message =
            "Position modification request must use TRADE_ACTION_SLTP.";

         return(false);
        }

      if(request_record.normalized_stop_loss <= 0.0 &&
         request_record.normalized_take_profit <= 0.0)
        {
         error_message =
            "Position modification request contains no normalized SL or TP.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Preflight OrderCheck() result for one position action.           |
//+------------------------------------------------------------------+
struct SFTSExecutionPositionActionCheckResult
  {
   ulong               intent_id;
   ulong               position_ticket;

   MqlTradeCheckResult check_result;

   uint                retcode;
   int                 terminal_error;

   datetime            check_time;

   bool                checked;
   bool                accepted;
   bool                valid;

   string              comment;
   string              error_message;

   void Reset()
     {
      intent_id =
         0;

      position_ticket =
         0;

      ZeroMemory(
         check_result);

      retcode =
         0;

      terminal_error =
         0;

      check_time =
         0;

      checked =
         false;

      accepted =
         false;

      valid =
         false;

      comment =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Final broker-confirmed result of one position action.           |
//+------------------------------------------------------------------+
struct SFTSExecutionPositionActionResult
  {
   ulong          result_id;
   ulong          intent_id;
   ulong          managed_position_id;
   ulong          position_ticket;

   MqlTradeResult broker_result;

   uint           broker_retcode;
   int            terminal_error;

   double         requested_close_volume;
   double         executed_close_volume;
   double         volume_before;
   double         volume_after;

   double         requested_stop_loss;
   double         applied_stop_loss;
   double         requested_take_profit;
   double         applied_take_profit;

   uint           attempts;
   ulong          elapsed_microseconds;

   datetime       request_time;
   datetime       completion_time;

   bool           broker_accepted;
   bool           exposure_reduced;
   bool           protection_improved;
   bool           retry_exhausted;
   bool           successful;
   bool           valid;

   string         broker_comment;
   string         summary;
   string         error_message;

   void Reset()
     {
      result_id =
         0;

      intent_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      ZeroMemory(
         broker_result);

      broker_retcode =
         0;

      terminal_error =
         0;

      requested_close_volume =
         0.0;

      executed_close_volume =
         0.0;

      volume_before =
         0.0;

      volume_after =
         0.0;

      requested_stop_loss =
         0.0;

      applied_stop_loss =
         0.0;

      requested_take_profit =
         0.0;

      applied_take_profit =
         0.0;

      attempts =
         0;

      elapsed_microseconds =
         0;

      request_time =
         0;

      completion_time =
         0;

      broker_accepted =
         false;

      exposure_reduced =
         false;

      protection_improved =
         false;

      retry_exhausted =
         false;

      successful =
         false;

      valid =
         false;

      broker_comment =
         "";

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Archived immutable record of one position action.                |
//+------------------------------------------------------------------+
struct SFTSExecutionPositionActionRecord
  {
   ulong                                     record_id;

   SFTSExecutionPositionActionIntent         intent;
   SFTSExecutionPositionActionRequestRecord  request_record;
   SFTSExecutionPositionActionCheckResult    check_result;
   SFTSExecutionPositionActionResult         execution_result;

   datetime                                  archive_time;

   bool                                      valid;

   string                                    audit_summary;
   string                                    error_message;

   void Reset()
     {
      record_id =
         0;

      intent.Reset();
      request_record.Reset();
      check_result.Reset();
      execution_result.Reset();

      archive_time =
         0;

      valid =
         false;

      audit_summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate one archived position-action record.                   |
//+------------------------------------------------------------------+
bool FTSValidateExecutionPositionActionRecord(
   SFTSExecutionPositionActionRecord &record,
   string                            &error_message)
  {
   error_message =
      "";

   if(!record.valid)
     {
      error_message =
         "Position action record is not marked valid.";

      return(false);
     }

   if(record.record_id == 0 ||
      record.archive_time <= 0)
     {
      error_message =
         "Position action record identity or archive time is invalid.";

      return(false);
     }

   string intent_error =
      "";

   if(!FTSValidateExecutionPositionActionIntent(
         record.intent,
         intent_error))
     {
      error_message =
         StringFormat(
            "Archived position action intent is invalid: %s",
            intent_error);

      return(false);
     }

   if(record.execution_result.valid &&
      record.execution_result.successful &&
      !record.execution_result.broker_accepted)
     {
      error_message =
         "Successful archived position action lacks broker acceptance.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Amendment 40 (ENTRY-ORDER-LIFECYCLE-GAP.md §1-2/§3.5): pending-   |
//| order cancellation intent. A pending LIMIT order whose candidate  |
//| has internally expired needs its resting broker order actively   |
//| removed -- nothing did this before. Deliberately lighter-weight   |
//| than SFTSExecutionPositionActionIntent's authorization ceremony:  |
//| a cancellation only removes a not-yet-filled order (no live P&L   |
//| exposure), unlike modifying or closing a real position.           |
//+------------------------------------------------------------------+
struct SFTSExecutionCancelIntent
  {
   ulong    intent_id;
   ulong    candidate_id;
   ulong    order_ticket;

   string   symbol;

   datetime creation_time;
   datetime expiration_time;

   bool     valid;

   string   summary;
   string   error_message;

   void Reset()
     {
      intent_id=0;
      candidate_id=0;
      order_ticket=0;
      symbol="";
      creation_time=0;
      expiration_time=0;
      valid=false;
      summary="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Validate one cancellation intent.                                |
//+------------------------------------------------------------------+
bool FTSValidateExecutionCancelIntent(
   SFTSExecutionCancelIntent &intent,
   string                    &error_message)
  {
   error_message=
      "";

   if(!intent.valid)
     {
      error_message=
         "Cancellation intent is not marked valid.";

      return(false);
     }

   if(intent.intent_id==0 ||
      intent.order_ticket==0)
     {
      error_message=
         "Cancellation intent identifiers are invalid.";

      return(false);
     }

   if(StringLen(
         intent.symbol)==0)
     {
      error_message=
         "Cancellation intent symbol is missing.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Outcome of one pending-order cancellation attempt. already_resolved|
//| covers the race explicitly flagged in ENTRY-ORDER-LIFECYCLE-GAP.md|
//| §3.5: the order filled or was already removed before/during this  |
//| call -- benign, not a failure, since the desired end state (no    |
//| live stale order) already holds.                                  |
//+------------------------------------------------------------------+
struct SFTSExecutionCancelResult
  {
   ulong    order_ticket;

   uint     attempts;
   uint     broker_retcode;

   bool     order_was_pending;
   bool     cancel_sent;
   bool     cancelled;
   bool     already_resolved;
   bool     valid;

   // PGM-26 Phase 06 (F-009): set when the retry loop exits via the no-retry
   // branch with the order still pending and the ticket NOT appended to cancel
   // history -- a resting broker order may remain while this call failed, so
   // Integration must escalate (reconciliation flag + counted warning) instead
   // of treating the failure as silent divergence.
   bool     retry_exhausted;
   bool     escalation_required;

   string   message;
   string   error_message;

   void Reset()
     {
      order_ticket=0;
      attempts=0;
      broker_retcode=0;
      order_was_pending=false;
      cancel_sent=false;
      cancelled=false;
      already_resolved=false;
      valid=false;
      retry_exhausted=false;
      escalation_required=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Cumulative execution statistics.                                 |
//+------------------------------------------------------------------+
struct SFTSTradeExecutionStatistics
  {
   ulong execution_attempts;
   ulong completed_executions;
   ulong successful_executions;
   ulong failed_executions;
   ulong rejected_executions;

   ulong market_orders;
   ulong pending_orders;
   ulong full_fills;
   ulong partial_fills;
   ulong retries;
   ulong retry_exhaustions;
   ulong duplicate_blocks;
   ulong order_check_failures;
   ulong order_send_failures;
   ulong publication_failures;

   datetime initialization_time;
   datetime last_attempt_time;
   datetime last_success_time;
   datetime last_failure_time;

   ulong cumulative_latency_microseconds;
   ulong highest_latency_microseconds;

   double cumulative_filled_volume;
   double highest_filled_volume;
   double cumulative_absolute_slippage_points;
   double highest_absolute_slippage_points;

   string last_error;

   //+------------------------------------------------------------------+
   //| Reset statistics.                                               |
   //+------------------------------------------------------------------+
   void Reset()
     {
      execution_attempts =
         0;

      completed_executions =
         0;

      successful_executions =
         0;

      failed_executions =
         0;

      rejected_executions =
         0;

      market_orders =
         0;

      pending_orders =
         0;

      full_fills =
         0;

      partial_fills =
         0;

      retries =
         0;

      retry_exhaustions =
         0;

      duplicate_blocks =
         0;

      order_check_failures =
         0;

      order_send_failures =
         0;

      publication_failures =
         0;

      initialization_time =
         0;

      last_attempt_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      cumulative_latency_microseconds =
         0;

      highest_latency_microseconds =
         0;

      cumulative_filled_volume =
         0.0;

      highest_filled_volume =
         0.0;

      cumulative_absolute_slippage_points =
         0.0;

      highest_absolute_slippage_points =
         0.0;

      last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return success rate.                                            |
   //+------------------------------------------------------------------+
   double SuccessRatePercent()
     {
      if(completed_executions == 0)
         return(0.0);

      return(
         (double)successful_executions/
         (double)completed_executions*
         100.0);
     }

   //+------------------------------------------------------------------+
   //| Return average execution latency.                               |
   //+------------------------------------------------------------------+
   double AverageLatencyMicroseconds()
     {
      if(completed_executions == 0)
         return(0.0);

      return(
         (double)cumulative_latency_microseconds/
         (double)completed_executions);
     }

   //+------------------------------------------------------------------+
   //| Return average filled volume.                                   |
   //+------------------------------------------------------------------+
   double AverageFilledVolume()
     {
      if(successful_executions == 0)
         return(0.0);

      return(
         cumulative_filled_volume/
         (double)successful_executions);
     }

   //+------------------------------------------------------------------+
   //| Return average absolute slippage.                               |
   //+------------------------------------------------------------------+
   double AverageAbsoluteSlippagePoints()
     {
      if(successful_executions == 0)
         return(0.0);

      return(
         cumulative_absolute_slippage_points/
         (double)successful_executions);
     }
  };

//+------------------------------------------------------------------+
//| Public Trade Execution Engine snapshot.                          |
//+------------------------------------------------------------------+
struct SFTSTradeExecutionSnapshot
  {
   string                          symbol;
   ENUM_TIMEFRAMES                 timeframe;

   ENUM_FTS_EXECUTION_ENGINE_STATE engine_state;
   ENUM_FTS_EXECUTION_STATE        latest_execution_state;
   ENUM_FTS_EXECUTION_OUTCOME      latest_outcome;

   ulong                           execution_cycle;
   ulong                           record_count;

   ulong                           latest_execution_id;
   ulong                           latest_candidate_id;
   ulong                           latest_risk_decision_id;
   ulong                           latest_order_ticket;
   ulong                           latest_deal_ticket;
   ulong                           latest_position_ticket;

   double                          latest_requested_volume;
   double                          latest_executed_volume;
   double                          latest_execution_price;
   double                          latest_slippage_points;

   datetime                        initialization_time;
   datetime                        latest_execution_time;

   bool                            has_latest_execution;
   bool                            latest_successful;
   bool                            configured;
   bool                            initialized;
   bool                            running;
   bool                            operational;
   bool                            valid;

   string                          last_error;

   //+------------------------------------------------------------------+
   //| Reset snapshot.                                                 |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      engine_state =
         FTS_EXECUTION_ENGINE_UNINITIALIZED;

      latest_execution_state =
         FTS_EXECUTION_STATE_NONE;

      latest_outcome =
         FTS_EXECUTION_OUTCOME_NONE;

      execution_cycle =
         0;

      record_count =
         0;

      latest_execution_id =
         0;

      latest_candidate_id =
         0;

      latest_risk_decision_id =
         0;

      latest_order_ticket =
         0;

      latest_deal_ticket =
         0;

      latest_position_ticket =
         0;

      latest_requested_volume =
         0.0;

      latest_executed_volume =
         0.0;

      latest_execution_price =
         0.0;

      latest_slippage_points =
         0.0;

      initialization_time =
         0;

      latest_execution_time =
         0;

      has_latest_execution =
         false;

      latest_successful =
         false;

      configured =
         false;

      initialized =
         false;

      running =
         false;

      operational =
         false;

      valid =
         false;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Convert engine state to text.                                    |
//+------------------------------------------------------------------+
string FTSExecutionEngineStateToString(
   const ENUM_FTS_EXECUTION_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_EXECUTION_ENGINE_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_EXECUTION_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_EXECUTION_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_EXECUTION_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_EXECUTION_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_EXECUTION_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_EXECUTION_ENGINE_FAILED:
         return("FAILED");

      case FTS_EXECUTION_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert execution state to text.                                 |
//+------------------------------------------------------------------+
string FTSExecutionStateToString(
   const ENUM_FTS_EXECUTION_STATE state)
  {
   switch(state)
     {
      case FTS_EXECUTION_STATE_NONE:
         return("NONE");

      case FTS_EXECUTION_STATE_CREATED:
         return("CREATED");

      case FTS_EXECUTION_STATE_VALIDATING:
         return("VALIDATING");

      case FTS_EXECUTION_STATE_VALIDATED:
         return("VALIDATED");

      case FTS_EXECUTION_STATE_BUILDING_REQUEST:
         return("BUILDING_REQUEST");

      case FTS_EXECUTION_STATE_REQUEST_READY:
         return("REQUEST_READY");

      case FTS_EXECUTION_STATE_SENDING:
         return("SENDING");

      case FTS_EXECUTION_STATE_RETRYING:
         return("RETRYING");

      case FTS_EXECUTION_STATE_ACCEPTED:
         return("ACCEPTED");

      case FTS_EXECUTION_STATE_FILLED:
         return("FILLED");

      case FTS_EXECUTION_STATE_PARTIALLY_FILLED:
         return("PARTIALLY_FILLED");

      case FTS_EXECUTION_STATE_PENDING:
         return("PENDING");

      case FTS_EXECUTION_STATE_REJECTED:
         return("REJECTED");

      case FTS_EXECUTION_STATE_FAILED:
         return("FAILED");

      case FTS_EXECUTION_STATE_CANCELLED:
         return("CANCELLED");

      case FTS_EXECUTION_STATE_ARCHIVED:
         return("ARCHIVED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert execution outcome to text.                               |
//+------------------------------------------------------------------+
string FTSExecutionOutcomeToString(
   const ENUM_FTS_EXECUTION_OUTCOME outcome)
  {
   switch(outcome)
     {
      case FTS_EXECUTION_OUTCOME_NONE:
         return("NONE");

      case FTS_EXECUTION_OUTCOME_FILLED:
         return("FILLED");

      case FTS_EXECUTION_OUTCOME_PARTIAL_FILL:
         return("PARTIAL_FILL");

      case FTS_EXECUTION_OUTCOME_PENDING_PLACED:
         return("PENDING_PLACED");

      case FTS_EXECUTION_OUTCOME_REJECTED:
         return("REJECTED");

      case FTS_EXECUTION_OUTCOME_FAILED:
         return("FAILED");

      case FTS_EXECUTION_OUTCOME_CANCELLED:
         return("CANCELLED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert rejection reason to text.                                |
//+------------------------------------------------------------------+
string FTSExecutionRejectionReasonToString(
   const ENUM_FTS_EXECUTION_REJECTION_REASON reason)
  {
   switch(reason)
     {
      case FTS_EXECUTION_REJECTION_NONE:
         return("NONE");

      case FTS_EXECUTION_REJECTION_INVALID_CONFIGURATION:
         return("INVALID_CONFIGURATION");

      case FTS_EXECUTION_REJECTION_ENGINE_NOT_OPERATIONAL:
         return("ENGINE_NOT_OPERATIONAL");

      case FTS_EXECUTION_REJECTION_INVALID_ENTRY_CANDIDATE:
         return("INVALID_ENTRY_CANDIDATE");

      case FTS_EXECUTION_REJECTION_INVALID_RISK_DECISION:
         return("INVALID_RISK_DECISION");

      case FTS_EXECUTION_REJECTION_RISK_NOT_APPROVED:
         return("RISK_NOT_APPROVED");

      case FTS_EXECUTION_REJECTION_RISK_DECISION_CONSUMED:
         return("RISK_DECISION_CONSUMED");

      case FTS_EXECUTION_REJECTION_CANDIDATE_ID_MISMATCH:
         return("CANDIDATE_ID_MISMATCH");

      case FTS_EXECUTION_REJECTION_SYMBOL_MISMATCH:
         return("SYMBOL_MISMATCH");

      case FTS_EXECUTION_REJECTION_TIMEFRAME_MISMATCH:
         return("TIMEFRAME_MISMATCH");

      case FTS_EXECUTION_REJECTION_DIRECTION_MISMATCH:
         return("DIRECTION_MISMATCH");

      case FTS_EXECUTION_REJECTION_DUPLICATE_EXECUTION:
         return("DUPLICATE_EXECUTION");

      case FTS_EXECUTION_REJECTION_INVALID_VOLUME:
         return("INVALID_VOLUME");

      case FTS_EXECUTION_REJECTION_VOLUME_BELOW_MINIMUM:
         return("VOLUME_BELOW_MINIMUM");

      case FTS_EXECUTION_REJECTION_VOLUME_ABOVE_MAXIMUM:
         return("VOLUME_ABOVE_MAXIMUM");

      case FTS_EXECUTION_REJECTION_VOLUME_STEP_INVALID:
         return("VOLUME_STEP_INVALID");

      case FTS_EXECUTION_REJECTION_INVALID_ENTRY_PRICE:
         return("INVALID_ENTRY_PRICE");

      case FTS_EXECUTION_REJECTION_INVALID_STOP_LOSS:
         return("INVALID_STOP_LOSS");

      case FTS_EXECUTION_REJECTION_INVALID_TAKE_PROFIT:
         return("INVALID_TAKE_PROFIT");

      case FTS_EXECUTION_REJECTION_STOP_TOO_CLOSE:
         return("STOP_TOO_CLOSE");

      case FTS_EXECUTION_REJECTION_PRICE_NOT_NORMALIZED:
         return("PRICE_NOT_NORMALIZED");

      case FTS_EXECUTION_REJECTION_VOLUME_NOT_NORMALIZED:
         return("VOLUME_NOT_NORMALIZED");

      case FTS_EXECUTION_REJECTION_SYMBOL_TRADING_DISABLED:
         return("SYMBOL_TRADING_DISABLED");

      case FTS_EXECUTION_REJECTION_TERMINAL_TRADING_DISABLED:
         return("TERMINAL_TRADING_DISABLED");

      case FTS_EXECUTION_REJECTION_ACCOUNT_TRADING_DISABLED:
         return("ACCOUNT_TRADING_DISABLED");

      case FTS_EXECUTION_REJECTION_MARKET_CLOSED:
         return("MARKET_CLOSED");

      case FTS_EXECUTION_REJECTION_UNSUPPORTED_ORDER_TYPE:
         return("UNSUPPORTED_ORDER_TYPE");

      case FTS_EXECUTION_REJECTION_UNSUPPORTED_FILL_MODE:
         return("UNSUPPORTED_FILL_MODE");

      case FTS_EXECUTION_REJECTION_INVALID_REQUEST:
         return("INVALID_REQUEST");

      case FTS_EXECUTION_REJECTION_ORDER_CHECK_FAILED:
         return("ORDER_CHECK_FAILED");

      case FTS_EXECUTION_REJECTION_ORDER_SEND_FAILED:
         return("ORDER_SEND_FAILED");

      case FTS_EXECUTION_REJECTION_REQUOTE:
         return("REQUOTE");

      case FTS_EXECUTION_REJECTION_PRICE_CHANGED:
         return("PRICE_CHANGED");

      case FTS_EXECUTION_REJECTION_NO_CONNECTION:
         return("NO_CONNECTION");

      case FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY:
         return("TRADE_CONTEXT_BUSY");

      case FTS_EXECUTION_REJECTION_INSUFFICIENT_MARGIN:
         return("INSUFFICIENT_MARGIN");

      case FTS_EXECUTION_REJECTION_INVALID_STOPS:
         return("INVALID_STOPS");

      case FTS_EXECUTION_REJECTION_TIMEOUT:
         return("TIMEOUT");

      case FTS_EXECUTION_REJECTION_RETRY_EXHAUSTED:
         return("RETRY_EXHAUSTED");

      case FTS_EXECUTION_REJECTION_POSITION_NOT_FOUND:
         return("POSITION_NOT_FOUND");

      case FTS_EXECUTION_REJECTION_MAGIC_MISMATCH:
         return("MAGIC_MISMATCH");

      case FTS_EXECUTION_REJECTION_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate execution rejection.                                    |
//+------------------------------------------------------------------+
bool FTSValidateExecutionRejection(
   SFTSExecutionRejection &rejection,
   string                 &error_message)
  {
   error_message =
      "";

   if(!rejection.valid)
     {
      error_message =
         "Execution rejection is not marked valid.";

      return(false);
     }

   if(rejection.reason ==
      FTS_EXECUTION_REJECTION_NONE)
     {
      error_message =
         "Execution rejection reason is undefined.";

      return(false);
     }

   if(StringLen(
         rejection.message) == 0)
     {
      error_message =
         "Execution rejection message is empty.";

      return(false);
     }

   if(!MathIsValidNumber(
         rejection.observed_value) ||
      !MathIsValidNumber(
         rejection.permitted_value))
     {
      error_message =
         "Execution rejection contains a non-finite value.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate broker execution constraints.                           |
//+------------------------------------------------------------------+
bool FTSValidateBrokerExecutionConstraints(
   SFTSBrokerExecutionConstraints &constraints,
   string                         &error_message)
  {
   error_message =
      "";

   if(!constraints.valid)
     {
      error_message =
         "Broker execution constraints are not marked valid.";

      return(false);
     }

   if(StringLen(
         constraints.symbol) == 0)
     {
      error_message =
         "Broker execution symbol is empty.";

      return(false);
     }

   if(!MathIsValidNumber(
         constraints.point) ||
      !MathIsValidNumber(
         constraints.tick_size) ||
      constraints.point <= 0.0 ||
      constraints.tick_size <= 0.0)
     {
      error_message =
         "Broker execution price increments are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         constraints.volume_minimum) ||
      !MathIsValidNumber(
         constraints.volume_maximum) ||
      !MathIsValidNumber(
         constraints.volume_step) ||
      constraints.volume_minimum <= 0.0 ||
      constraints.volume_maximum <
         constraints.volume_minimum ||
      constraints.volume_step <= 0.0)
     {
      error_message =
         "Broker execution volume constraints are invalid.";

      return(false);
     }

   if(constraints.digits < 0 ||
      constraints.digits > 16 ||
      constraints.stops_level_points < 0 ||
      constraints.freeze_level_points < 0)
     {
      error_message =
         "Broker execution integer constraints are invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate execution intent.                                       |
//+------------------------------------------------------------------+
bool FTSValidateExecutionIntent(
   SFTSExecutionIntent &intent,
   string              &error_message)
  {
   error_message =
      "";

   if(!intent.valid)
     {
      error_message =
         "Execution intent is not marked valid.";

      return(false);
     }

   if(intent.intent_id == 0 ||
      intent.candidate_id == 0 ||
      intent.risk_decision_id == 0)
     {
      error_message =
         "Execution intent identifiers are invalid.";

      return(false);
     }

   if(StringLen(
         intent.symbol) == 0 ||
      !FTSIsValidTimeframe(
         intent.timeframe) ||
      !FTSIsValidEntryDirection(
         intent.direction))
     {
      error_message =
         "Execution intent market context is invalid.";

      return(false);
     }

   if(intent.submission_type <=
         FTS_EXECUTION_SUBMISSION_NONE ||
      intent.submission_type >
         FTS_EXECUTION_SUBMISSION_STOP_LIMIT)
     {
      error_message =
         "Execution submission type is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         intent.approved_volume) ||
      !MathIsValidNumber(
         intent.requested_entry_price) ||
      !MathIsValidNumber(
         intent.stop_loss_price) ||
      !MathIsValidNumber(
         intent.take_profit_price) ||
      intent.approved_volume <= 0.0 ||
      intent.requested_entry_price <= 0.0 ||
      intent.stop_loss_price <= 0.0)
     {
      error_message =
         "Execution intent prices or volume are invalid.";

      return(false);
     }

   if(intent.candidate_time <= 0 ||
      intent.risk_evaluation_time <= 0 ||
      intent.creation_time <= 0)
     {
      error_message =
         "Execution intent timestamps are invalid.";

      return(false);
     }

   if(!intent.candidate_valid ||
      !intent.candidate_risk_eligible ||
      !intent.risk_decision_valid ||
      !intent.risk_approved ||
      intent.risk_consumed ||
      !intent.executable)
     {
      error_message =
         "Execution intent does not contain active Risk authorization.";

      return(false);
     }

   if(intent.direction ==
         FTS_ENTRY_BUY &&
      intent.stop_loss_price >=
         intent.requested_entry_price)
     {
      error_message =
         "BUY execution stop loss must be below entry price.";

      return(false);
     }

   if(intent.direction ==
         FTS_ENTRY_SELL &&
      intent.stop_loss_price <=
         intent.requested_entry_price)
     {
      error_message =
         "SELL execution stop loss must be above entry price.";

      return(false);
     }

   if(intent.take_profit_price > 0.0)
     {
      if(intent.direction ==
            FTS_ENTRY_BUY &&
         intent.take_profit_price <=
            intent.requested_entry_price)
        {
         error_message =
            "BUY execution take profit must be above entry price.";

         return(false);
        }

      if(intent.direction ==
            FTS_ENTRY_SELL &&
         intent.take_profit_price >=
            intent.requested_entry_price)
        {
         error_message =
            "SELL execution take profit must be below entry price.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate request record.                                         |
//+------------------------------------------------------------------+
bool FTSValidateExecutionRequestRecord(
   SFTSExecutionRequestRecord &record,
   string                     &error_message)
  {
   error_message =
      "";

   if(!record.valid)
     {
      error_message =
         "Execution request record is not marked valid.";

      return(false);
     }

   if(record.intent_id == 0 ||
      record.candidate_id == 0 ||
      record.risk_decision_id == 0)
     {
      error_message =
         "Execution request identifiers are invalid.";

      return(false);
     }

   if(record.request.action !=
         TRADE_ACTION_DEAL &&
      record.request.action !=
         TRADE_ACTION_PENDING)
     {
      error_message =
         "Execution request action is unsupported.";

      return(false);
     }

   if(StringLen(
         record.request.symbol) == 0)
     {
      error_message =
         "Execution request symbol is empty.";

      return(false);
     }

   if(!MathIsValidNumber(
         record.normalized_volume) ||
      !MathIsValidNumber(
         record.normalized_price) ||
      !MathIsValidNumber(
         record.normalized_stop_loss) ||
      !MathIsValidNumber(
         record.normalized_take_profit) ||
      record.normalized_volume <= 0.0 ||
      record.normalized_price <= 0.0 ||
      record.normalized_stop_loss <= 0.0)
     {
      error_message =
         "Execution request normalized values are invalid.";

      return(false);
     }

   if(record.build_time <= 0)
     {
      error_message =
         "Execution request build time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate execution result.                                       |
//+------------------------------------------------------------------+
bool FTSValidateExecutionResult(
   SFTSExecutionResult &result,
   string              &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Execution result is not marked valid.";

      return(false);
     }

   if(result.execution_id == 0 ||
      result.intent_id == 0 ||
      result.candidate_id == 0 ||
      result.risk_decision_id == 0)
     {
      error_message =
         "Execution result identifiers are invalid.";

      return(false);
     }

   if(result.state <=
         FTS_EXECUTION_STATE_NONE ||
      result.state >
         FTS_EXECUTION_STATE_ARCHIVED)
     {
      error_message =
         "Execution result state is invalid.";

      return(false);
     }

   if(result.outcome <=
         FTS_EXECUTION_OUTCOME_NONE ||
      result.outcome >
         FTS_EXECUTION_OUTCOME_CANCELLED)
     {
      error_message =
         "Execution result outcome is invalid.";

      return(false);
     }

   if(result.attempts == 0 ||
      result.request_time <= 0 ||
      result.completion_time <= 0 ||
      result.completion_time <
         result.request_time)
     {
      error_message =
         "Execution result attempts or timestamps are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.requested_volume) ||
      !MathIsValidNumber(
         result.executed_volume) ||
      !MathIsValidNumber(
         result.requested_price) ||
      !MathIsValidNumber(
         result.executed_price) ||
      !MathIsValidNumber(
         result.slippage_points) ||
      result.requested_volume <= 0.0 ||
      result.executed_volume < 0.0 ||
      result.requested_price <= 0.0)
     {
      error_message =
         "Execution result numeric values are invalid.";

      return(false);
     }

   const int final_flags =
      (result.filled ? 1 : 0)+
      (result.partially_filled ? 1 : 0)+
      (result.pending_placed ? 1 : 0);

   if(result.successful)
     {
      if(final_flags != 1 ||
         !result.broker_accepted ||
         result.failure_reason !=
            FTS_EXECUTION_REJECTION_NONE)
        {
         error_message =
            "Successful execution result has inconsistent final flags.";

         return(false);
        }
     }
   else
     {
      if(result.failure_reason ==
            FTS_EXECUTION_REJECTION_NONE ||
         final_flags != 0)
        {
         error_message =
            "Failed execution result lacks a valid failure reason.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate persistent execution record.                            |
//+------------------------------------------------------------------+
bool FTSValidateExecutionRecord(
   SFTSExecutionRecord &record,
   string              &error_message)
  {
   error_message =
      "";

   if(!record.valid)
     {
      error_message =
         "Execution record is not marked valid.";

      return(false);
     }

   if(record.record_id == 0)
     {
      error_message =
         "Execution record identifier is invalid.";

      return(false);
     }

   string intent_error =
      "";

   if(!FTSValidateExecutionIntent(
         record.intent,
         intent_error))
     {
      error_message =
         StringFormat(
            "Execution record intent is invalid: %s",
            intent_error);

      return(false);
     }

   string request_error =
      "";

   if(!FTSValidateExecutionRequestRecord(
         record.request_record,
         request_error))
     {
      error_message =
         StringFormat(
            "Execution record request is invalid: %s",
            request_error);

      return(false);
     }

   string result_error =
      "";

   if(!FTSValidateExecutionResult(
         record.execution_result,
         result_error))
     {
      error_message =
         StringFormat(
            "Execution record result is invalid: %s",
            result_error);

      return(false);
     }

   if(record.intent.intent_id !=
         record.request_record.intent_id ||
      record.intent.intent_id !=
         record.execution_result.intent_id ||
      record.intent.candidate_id !=
         record.execution_result.candidate_id ||
      record.intent.risk_decision_id !=
         record.execution_result.risk_decision_id)
     {
      error_message =
         "Execution record identifiers are inconsistent.";

      return(false);
     }

   if(record.archive_time <= 0)
     {
      error_message =
         "Execution record archive time is invalid.";

      return(false);
     }

   if(record.execution_result.successful &&
      !record.risk_approval_consumed)
     {
      error_message =
         "Successful execution record has not consumed Risk approval.";

      return(false);
     }

   if(record.duplicate_execution &&
      record.execution_result.successful)
     {
      error_message =
         "Duplicate execution record cannot be successful.";

      return(false);
     }

   if(StringLen(
         record.audit_summary) == 0)
     {
      error_message =
         "Execution record audit summary is empty.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate cumulative statistics.                                  |
//+------------------------------------------------------------------+
bool FTSValidateTradeExecutionStatistics(
   SFTSTradeExecutionStatistics &statistics,
   string                       &error_message)
  {
   error_message =
      "";

   if(statistics.completed_executions >
         statistics.execution_attempts ||
      statistics.successful_executions+
         statistics.failed_executions+
         statistics.rejected_executions >
         statistics.completed_executions)
     {
      error_message =
         "Execution statistics counters are inconsistent.";

      return(false);
     }

   if(statistics.full_fills+
         statistics.partial_fills >
         statistics.successful_executions)
     {
      error_message =
         "Execution fill counters exceed successful executions.";

      return(false);
     }

   if(statistics.retry_exhaustions >
         statistics.failed_executions+
         statistics.rejected_executions)
     {
      error_message =
         "Retry exhaustion count exceeds failed outcomes.";

      return(false);
     }

   if(!MathIsValidNumber(
         statistics.cumulative_filled_volume) ||
      !MathIsValidNumber(
         statistics.highest_filled_volume) ||
      !MathIsValidNumber(
         statistics.cumulative_absolute_slippage_points) ||
      !MathIsValidNumber(
         statistics.highest_absolute_slippage_points) ||
      statistics.cumulative_filled_volume < 0.0 ||
      statistics.highest_filled_volume < 0.0 ||
      statistics.cumulative_absolute_slippage_points < 0.0 ||
      statistics.highest_absolute_slippage_points < 0.0)
     {
      error_message =
         "Execution statistics numeric values are invalid.";

      return(false);
     }

   if(statistics.successful_executions == 0 &&
      (statistics.cumulative_filled_volume >
          FTS_EXECUTION_NUMERIC_EPSILON ||
       statistics.highest_filled_volume >
          FTS_EXECUTION_NUMERIC_EPSILON))
     {
      error_message =
         "Execution statistics contain fill values without successful executions.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate public engine snapshot.                                 |
//+------------------------------------------------------------------+
bool FTSValidateTradeExecutionSnapshot(
   SFTSTradeExecutionSnapshot &snapshot,
   string                     &error_message)
  {
   error_message =
      "";

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running execution snapshot is not initialized.";

      return(false);
     }

   if(snapshot.operational &&
      (!snapshot.valid ||
       !snapshot.running ||
       snapshot.engine_state !=
          FTS_EXECUTION_ENGINE_RUNNING))
     {
      error_message =
         "Operational execution snapshot is inconsistent.";

      return(false);
     }

   if(snapshot.has_latest_execution &&
      snapshot.record_count == 0)
     {
      error_message =
         "Execution snapshot contains latest execution with empty history.";

      return(false);
     }

   if(!snapshot.has_latest_execution &&
      (snapshot.latest_execution_id != 0 ||
       snapshot.latest_candidate_id != 0 ||
       snapshot.latest_risk_decision_id != 0 ||
       snapshot.latest_order_ticket != 0 ||
       snapshot.latest_deal_ticket != 0 ||
       snapshot.latest_position_ticket != 0 ||
       snapshot.latest_execution_state !=
          FTS_EXECUTION_STATE_NONE ||
       snapshot.latest_outcome !=
          FTS_EXECUTION_OUTCOME_NONE))
     {
      error_message =
         "Empty execution snapshot retains latest-execution values.";

      return(false);
     }

   if(snapshot.latest_successful &&
      !snapshot.has_latest_execution)
     {
      error_message =
         "Execution snapshot reports success without a latest execution.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return a safe execution timestamp.                               |
//+------------------------------------------------------------------+
datetime FTSExecutionSafeCurrentTime()
  {
   datetime current_time =
      TimeTradeServer();

   if(current_time <= 0)
      current_time =
         TimeCurrent();

   if(current_time <= 0)
      current_time =
         TimeLocal();

   return(current_time);
  }

//+------------------------------------------------------------------+
//| Resolve decimal precision required by a numeric increment.       |
//+------------------------------------------------------------------+
int FTSExecutionIncrementDigits(
   const double increment)
  {
   if(!MathIsValidNumber(
         increment) ||
      increment <= 0.0)
      return(8);

   double scaled =
      increment;

   for(int digits = 0;
       digits <= 12;
       digits++)
     {
      const double rounded =
         MathRound(
            scaled);

      if(MathAbs(
            scaled-
            rounded) <=
         FTS_EXECUTION_NUMERIC_EPSILON)
         return(digits);

      scaled *=
         10.0;
     }

   return(12);
  }

//+------------------------------------------------------------------+
//| Normalize price to symbol tick size.                             |
//+------------------------------------------------------------------+
double FTSExecutionNormalizePrice(
   const double price,
   const double tick_size,
   const int    digits)
  {
   if(!MathIsValidNumber(
         price) ||
      !MathIsValidNumber(
         tick_size) ||
      price <= 0.0 ||
      tick_size <= 0.0 ||
      digits < 0 ||
      digits > 16)
      return(0.0);

   const double tick_count =
      MathRound(
         price/
         tick_size);

   const double normalized_price =
      tick_count*
      tick_size;

   return(
      NormalizeDouble(
         normalized_price,
         digits));
  }

//+------------------------------------------------------------------+
//| Return whether price is aligned to symbol tick size.             |
//+------------------------------------------------------------------+
bool FTSExecutionIsPriceAligned(
   const double price,
   const double tick_size)
  {
   if(!MathIsValidNumber(
         price) ||
      !MathIsValidNumber(
         tick_size) ||
      price <= 0.0 ||
      tick_size <= 0.0)
      return(false);

   const double tick_count =
      price/
      tick_size;

   return(
      MathAbs(
         tick_count-
         MathRound(
            tick_count)) <=
      FTS_EXECUTION_NUMERIC_EPSILON);
  }

//+------------------------------------------------------------------+
//| Normalize volume downward to broker step.                        |
//+------------------------------------------------------------------+
double FTSExecutionNormalizeVolumeDown(
   const double volume,
   const double volume_step)
  {
   if(!MathIsValidNumber(
         volume) ||
      !MathIsValidNumber(
         volume_step) ||
      volume <= 0.0 ||
      volume_step <= 0.0)
      return(0.0);

   const double step_count =
      MathFloor(
         (volume+
          FTS_EXECUTION_NUMERIC_EPSILON)/
         volume_step);

   const double normalized_volume =
      step_count*
      volume_step;

   return(
      NormalizeDouble(
         normalized_volume,
         FTSExecutionIncrementDigits(
            volume_step)));
  }

//+------------------------------------------------------------------+
//| Return whether volume is aligned to broker step.                 |
//+------------------------------------------------------------------+
bool FTSExecutionIsVolumeAligned(
   const double volume,
   const double volume_step)
  {
   if(!MathIsValidNumber(
         volume) ||
      !MathIsValidNumber(
         volume_step) ||
      volume <= 0.0 ||
      volume_step <= 0.0)
      return(false);

   const double step_count =
      volume/
      volume_step;

   return(
      MathAbs(
         step_count-
         MathRound(
            step_count)) <=
      FTS_EXECUTION_NUMERIC_EPSILON);
  }

//+------------------------------------------------------------------+
//| Return whether one broker order-mode flag is available.          |
//+------------------------------------------------------------------+
bool FTSExecutionOrderModeSupported(
   const long order_mode,
   const long required_flag)
  {
   return(
      (order_mode &
       required_flag) ==
      required_flag);
  }

//+------------------------------------------------------------------+
//| Return whether broker supports FOK filling.                      |
//+------------------------------------------------------------------+
bool FTSExecutionSupportsFOK(
   const long filling_mode)
  {
   return(
      (filling_mode &
       SYMBOL_FILLING_FOK) ==
      SYMBOL_FILLING_FOK);
  }

//+------------------------------------------------------------------+
//| Return whether broker supports IOC filling.                      |
//+------------------------------------------------------------------+
bool FTSExecutionSupportsIOC(
   const long filling_mode)
  {
   return(
      (filling_mode &
       SYMBOL_FILLING_IOC) ==
      SYMBOL_FILLING_IOC);
  }

//+------------------------------------------------------------------+
//| Return whether broker supports BOC filling.                      |
//+------------------------------------------------------------------+
bool FTSExecutionSupportsBOC(
   const long filling_mode)
  {
   return(
      (filling_mode &
       SYMBOL_FILLING_BOC) ==
      SYMBOL_FILLING_BOC);
  }

//+------------------------------------------------------------------+
//| Convert Entry order style to Execution submission type.          |
//+------------------------------------------------------------------+
bool FTSExecutionResolveSubmissionType(
   const ENUM_FTS_ENTRY_ORDER_STYLE       order_style,
   ENUM_FTS_EXECUTION_SUBMISSION_TYPE    &submission_type,
   string                                &error_message)
  {
   submission_type =
      FTS_EXECUTION_SUBMISSION_NONE;

   error_message =
      "";

   switch(order_style)
     {
      case FTS_ENTRY_ORDER_STYLE_MARKET:
        {
         submission_type =
            FTS_EXECUTION_SUBMISSION_MARKET;

         return(true);
        }

      case FTS_ENTRY_ORDER_STYLE_LIMIT:
        {
         submission_type =
            FTS_EXECUTION_SUBMISSION_LIMIT;

         return(true);
        }

      case FTS_ENTRY_ORDER_STYLE_STOP:
        {
         submission_type =
            FTS_EXECUTION_SUBMISSION_STOP;

         return(true);
        }
     }

   error_message =
      "Entry order style cannot be converted to an execution submission type.";

   return(false);
  }

//+------------------------------------------------------------------+
//| Resolve first enabled valid take-profit target.                  |
//+------------------------------------------------------------------+
bool FTSExecutionResolveFirstTakeProfit(
   SFTSEntryCandidate &candidate,
   double             &take_profit_price,
   string             &error_message)
  {
   take_profit_price =
      0.0;

   error_message =
      "";

   for(int i = 0;
       i < FTS_MAX_ENTRY_TAKE_PROFITS;
       i++)
     {
      if(!candidate.take_profit.targets[i].enabled)
         continue;

      if(!candidate.take_profit.targets[i].valid)
         continue;

      if(candidate.take_profit.targets[i].target_price <= 0.0)
         continue;

      take_profit_price =
         candidate.take_profit.targets[i].target_price;

      return(true);
     }

   error_message =
      "Entry Candidate contains no enabled valid take-profit target.";

   return(false);
  }

//+------------------------------------------------------------------+
//| Live broker execution-constraint provider.                       |
//+------------------------------------------------------------------+
class CFTSBrokerExecutionConstraintsProvider
  {
private:
   string m_symbol;
   bool   m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSBrokerExecutionConstraintsProvider()
     {
      m_symbol =
         "";

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize provider.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string symbol,
      string      &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Broker Execution Constraints Provider is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Broker Execution Constraints Provider symbol cannot be empty.";

         return(false);
        }

      ResetLastError();

      if(!SymbolSelect(
            symbol,
            true))
        {
         error_message =
            StringFormat(
               "Unable to select execution symbol %s. Error=%d.",
               symbol,
               GetLastError());

         return(false);
        }

      m_symbol =
         symbol;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Capture live execution constraints.                             |
   //+------------------------------------------------------------------+
   bool Capture(
      SFTSBrokerExecutionConstraints &constraints,
      string                         &error_message)
     {
      constraints.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Broker Execution Constraints Provider is not initialized.";

         constraints.error_message =
            error_message;

         return(false);
        }

      double point =
         0.0;

      double tick_size =
         0.0;

      double volume_minimum =
         0.0;

      double volume_maximum =
         0.0;

      double volume_step =
         0.0;

      double volume_limit =
         0.0;

      long digits =
         0;

      long stops_level =
         0;

      long freeze_level =
         0;

      long trade_mode =
         0;

      long order_mode =
         0;

      long filling_mode =
         0;

      long expiration_mode =
         0;

      ResetLastError();

      if(!SymbolInfoDouble(
            m_symbol,
            SYMBOL_POINT,
            point) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_TRADE_TICK_SIZE,
            tick_size) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_VOLUME_MIN,
            volume_minimum) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_VOLUME_MAX,
            volume_maximum) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_VOLUME_STEP,
            volume_step) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_VOLUME_LIMIT,
            volume_limit) ||
         !SymbolInfoInteger(
            m_symbol,
            SYMBOL_DIGITS,
            digits) ||
         !SymbolInfoInteger(
            m_symbol,
            SYMBOL_TRADE_STOPS_LEVEL,
            stops_level) ||
         !SymbolInfoInteger(
            m_symbol,
            SYMBOL_TRADE_FREEZE_LEVEL,
            freeze_level) ||
         !SymbolInfoInteger(
            m_symbol,
            SYMBOL_TRADE_MODE,
            trade_mode) ||
         !SymbolInfoInteger(
            m_symbol,
            SYMBOL_ORDER_MODE,
            order_mode) ||
         !SymbolInfoInteger(
            m_symbol,
            SYMBOL_FILLING_MODE,
            filling_mode) ||
         !SymbolInfoInteger(
            m_symbol,
            SYMBOL_EXPIRATION_MODE,
            expiration_mode))
        {
         error_message =
            StringFormat(
               "Unable to capture execution constraints for %s. Error=%d.",
               m_symbol,
               GetLastError());

         constraints.error_message =
            error_message;

         return(false);
        }

      constraints.symbol =
         m_symbol;

      constraints.point =
         point;

      constraints.tick_size =
         tick_size;

      constraints.volume_minimum =
         volume_minimum;

      constraints.volume_maximum =
         volume_maximum;

      constraints.volume_step =
         volume_step;

      constraints.volume_limit =
         volume_limit;

      constraints.digits =
         (int)digits;

      constraints.stops_level_points =
         (int)stops_level;

      constraints.freeze_level_points =
         (int)freeze_level;

      constraints.trade_mode =
         trade_mode;

      constraints.order_mode =
         order_mode;

      constraints.filling_mode =
         filling_mode;

      constraints.expiration_mode =
         expiration_mode;

      constraints.terminal_connected =
         (bool)TerminalInfoInteger(
            TERMINAL_CONNECTED);

      constraints.terminal_trade_allowed =
         (bool)TerminalInfoInteger(
            TERMINAL_TRADE_ALLOWED);

      constraints.account_trade_allowed =
         (bool)AccountInfoInteger(
            ACCOUNT_TRADE_ALLOWED);

      constraints.expert_trade_allowed =
         (bool)AccountInfoInteger(
            ACCOUNT_TRADE_EXPERT);

      constraints.market_orders_allowed =
         FTSExecutionOrderModeSupported(
            order_mode,
            SYMBOL_ORDER_MARKET);

      constraints.limit_orders_allowed =
         FTSExecutionOrderModeSupported(
            order_mode,
            SYMBOL_ORDER_LIMIT);

      constraints.stop_orders_allowed =
         FTSExecutionOrderModeSupported(
            order_mode,
            SYMBOL_ORDER_STOP);

      constraints.stop_limit_orders_allowed =
         FTSExecutionOrderModeSupported(
            order_mode,
            SYMBOL_ORDER_STOP_LIMIT);

      constraints.stop_loss_allowed =
         FTSExecutionOrderModeSupported(
            order_mode,
            SYMBOL_ORDER_SL);

      constraints.take_profit_allowed =
         FTSExecutionOrderModeSupported(
            order_mode,
            SYMBOL_ORDER_TP);

      constraints.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateBrokerExecutionConstraints(
            constraints,
            validation_error))
        {
         constraints.valid =
            false;

         constraints.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down provider.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Risk-approved Candidate-to-Execution-Intent adapter.             |
//+------------------------------------------------------------------+
class CFTSExecutionIntentAdapter
  {
private:
   string                    m_symbol;
   ENUM_TIMEFRAMES           m_timeframe;
   SFTSTradeExecutionConfig  m_config;

   ulong                     m_next_intent_id;

   bool                      m_initialized;

   //+------------------------------------------------------------------+
   //| Validate Candidate and Risk identity.                           |
   //+------------------------------------------------------------------+
   bool ValidateIdentity(
      SFTSEntryCandidate &candidate,
      SFTSRiskEngineDecision   &risk_decision,
      string             &error_message)
     {
      error_message =
         "";

      if(m_config.enforce_candidate_identity &&
         candidate.candidate_id !=
            risk_decision.candidate_id)
        {
         error_message =
            "Entry Candidate ID does not match Risk decision Candidate ID.";

         return(false);
        }

      if(m_config.enforce_symbol_match &&
         (candidate.symbol !=
             risk_decision.symbol ||
          candidate.symbol !=
             m_symbol))
        {
         error_message =
            "Entry Candidate, Risk decision, and Execution Engine symbols do not match.";

         return(false);
        }

      if(m_config.enforce_timeframe_match &&
         (FTSResolveTimeframe(
             candidate.timeframe) !=
             FTSResolveTimeframe(
                risk_decision.timeframe) ||
          FTSResolveTimeframe(
             candidate.timeframe) !=
             m_timeframe))
        {
         error_message =
            "Entry Candidate, Risk decision, and Execution Engine timeframes do not match.";

         return(false);
        }

      if(m_config.enforce_direction_match &&
         candidate.direction !=
            risk_decision.entry_direction)
        {
         error_message =
            "Entry Candidate direction does not match Risk decision direction.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate active Risk authorization.                             |
   //+------------------------------------------------------------------+
   bool ValidateRiskAuthorization(
      SFTSRiskEngineDecision &risk_decision,
      string           &error_message)
     {
      error_message =
         "";

      string risk_error =
         "";

      if(!FTSValidateRiskDecision(
            risk_decision,
            risk_error))
        {
         error_message =
            StringFormat(
               "Risk decision is invalid for execution: %s",
               risk_error);

         return(false);
        }

      if(m_config.require_risk_approval &&
         !risk_decision.IsApproved())
        {
         error_message =
            "Risk decision does not contain active executable approval.";

         return(false);
        }

      if(risk_decision.rejected ||
         risk_decision.vetoed ||
         risk_decision.hard_veto_count > 0 ||
         !risk_decision.executable_by_risk)
        {
         error_message =
            "Rejected, vetoed, or non-executable Risk decision cannot authorize execution.";

         return(false);
        }

      if(m_config.require_unconsumed_risk_decision &&
         risk_decision.consumed)
        {
         error_message =
            "Consumed Risk decision cannot authorize another execution.";

         return(false);
        }

      if(risk_decision.expiration_time > 0 &&
         risk_decision.expiration_time <=
            FTSExecutionSafeCurrentTime())
        {
         error_message =
            "Risk decision has expired before execution.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionIntentAdapter()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_next_intent_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize adapter.                                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string               symbol,
      const ENUM_TIMEFRAMES      timeframe,
      SFTSTradeExecutionConfig  &configuration,
      string                    &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution Intent Adapter is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Execution Intent Adapter symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Execution Intent Adapter timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_next_intent_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build execution intent from Candidate and Risk approval.        |
   //+------------------------------------------------------------------+
   bool Build(
      SFTSEntryCandidate &candidate,
      SFTSRiskEngineDecision   &risk_decision,
      SFTSExecutionIntent &intent,
      string             &error_message)
     {
      intent.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Intent Adapter is not initialized.";

         intent.error_message =
            error_message;

         return(false);
        }

      string candidate_error =
         "";

      if(!FTSValidateEntryCandidate(
            candidate,
            candidate_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate is invalid for execution: %s",
               candidate_error);

         intent.error_message =
            error_message;

         return(false);
        }

      if(!candidate.IsRiskEligible())
        {
         error_message =
            "Entry Candidate is not risk-eligible.";

         intent.error_message =
            error_message;

         return(false);
        }

      if(!ValidateRiskAuthorization(
            risk_decision,
            error_message))
        {
         intent.error_message =
            error_message;

         return(false);
        }

      if(!ValidateIdentity(
            candidate,
            risk_decision,
            error_message))
        {
         intent.error_message =
            error_message;

         return(false);
        }

      ENUM_FTS_EXECUTION_SUBMISSION_TYPE submission_type =
         FTS_EXECUTION_SUBMISSION_NONE;

      if(!FTSExecutionResolveSubmissionType(
            candidate.order_style,
            submission_type,
            error_message))
        {
         intent.error_message =
            error_message;

         return(false);
        }

      if(submission_type ==
            FTS_EXECUTION_SUBMISSION_MARKET &&
         !m_config.allow_market_orders)
        {
         error_message =
            "Market executions are disabled by configuration.";

         intent.error_message =
            error_message;

         return(false);
        }

      if(submission_type ==
            FTS_EXECUTION_SUBMISSION_LIMIT &&
         !m_config.allow_limit_orders)
        {
         error_message =
            "Limit executions are disabled by configuration.";

         intent.error_message =
            error_message;

         return(false);
        }

      if(submission_type ==
            FTS_EXECUTION_SUBMISSION_STOP &&
         !m_config.allow_stop_orders)
        {
         error_message =
            "Stop executions are disabled by configuration.";

         intent.error_message =
            error_message;

         return(false);
        }

      if(submission_type ==
            FTS_EXECUTION_SUBMISSION_STOP_LIMIT &&
         !m_config.allow_stop_limit_orders)
        {
         error_message =
            "Stop-limit executions are disabled by configuration.";

         intent.error_message =
            error_message;

         return(false);
        }

      const double approved_volume =
         risk_decision.position_size.normalized_volume;

      if(!MathIsValidNumber(
            approved_volume) ||
         approved_volume <= 0.0)
        {
         error_message =
            "Risk-approved execution volume is invalid.";

         intent.error_message =
            error_message;

         return(false);
        }

      const double entry_price =
         candidate.entry_price.calculated_price;

      const double stop_loss_price =
         candidate.stop_loss.calculated_price;

      if(!MathIsValidNumber(
            entry_price) ||
         !MathIsValidNumber(
            stop_loss_price) ||
         entry_price <= 0.0 ||
         stop_loss_price <= 0.0)
        {
         error_message =
            "Entry Candidate execution prices are invalid.";

         intent.error_message =
            error_message;

         return(false);
        }

      // PGM-26 Phase 05 (F-007): the authorization validated above always
      // carries a structural stop loss. Silently zeroing it into the bound
      // intent (attach_stop_loss ? price : 0) would let a configuration
      // weaken a Risk-approved plan; refuse the bind fail-closed instead.
      if(!m_config.attach_stop_loss)
        {
         error_message =
            "attach_stop_loss is disabled while the Risk-approved plan carries "
            "a structural stop loss; Execution refuses to bind a naked entry intent.";

         intent.error_message =
            error_message;

         return(false);
        }

      double take_profit_price =
         0.0;

      string take_profit_error =
         "";

      if(m_config.attach_first_take_profit)
        {
         if(!FTSExecutionResolveFirstTakeProfit(
               candidate,
               take_profit_price,
               take_profit_error))
           {
            error_message =
               take_profit_error;

            intent.error_message =
               error_message;

            return(false);
           }
        }

      if(m_next_intent_id == 0)
        {
         error_message =
            "Execution Intent identifier overflow.";

         intent.error_message =
            error_message;

         return(false);
        }

      const datetime creation_time =
         FTSExecutionSafeCurrentTime();

      if(creation_time <= 0)
        {
         error_message =
            "Unable to resolve Execution Intent creation time.";

         intent.error_message =
            error_message;

         return(false);
        }

      intent.intent_id =
         m_next_intent_id;

      m_next_intent_id++;

      intent.candidate_id =
         candidate.candidate_id;

      intent.risk_decision_id =
         risk_decision.decision_id;

      intent.symbol =
         candidate.symbol;

      intent.timeframe =
         FTSResolveTimeframe(
            candidate.timeframe);

      intent.direction =
         candidate.direction;

      intent.submission_type =
         submission_type;

      intent.approved_volume =
         approved_volume;

      intent.requested_entry_price =
         entry_price;

      intent.stop_loss_price =
         m_config.attach_stop_loss ?
         stop_loss_price :
         0.0;

      intent.take_profit_price =
         m_config.attach_first_take_profit ?
         take_profit_price :
         0.0;

      intent.candidate_time =
         candidate.creation_time;

      intent.risk_evaluation_time =
         risk_decision.evaluation_time;

      intent.expiration_time =
         risk_decision.expiration_time;

      intent.creation_time =
         creation_time;

      intent.candidate_valid =
         candidate.valid;

      intent.candidate_risk_eligible =
         candidate.IsRiskEligible();

      intent.risk_decision_valid =
         risk_decision.valid;

      intent.risk_approved =
         risk_decision.IsApproved();

      intent.risk_consumed =
         risk_decision.consumed;

      intent.executable =
         intent.candidate_valid &&
         intent.candidate_risk_eligible &&
         intent.risk_decision_valid &&
         intent.risk_approved &&
         !intent.risk_consumed;

      intent.summary =
         StringFormat(
            "intent_id=%I64u candidate_id=%I64u risk_decision_id=%I64u "
            "symbol=%s timeframe=%s direction=%s submission=%d "
            "volume=%.8f entry=%.10f stop=%.10f take_profit=%.10f "
            "risk_approved=%s risk_consumed=%s executable=%s",
            intent.intent_id,
            intent.candidate_id,
            intent.risk_decision_id,
            intent.symbol,
            EnumToString(
               intent.timeframe),
            FTSEntryDirectionToString(
               intent.direction),
            (int)intent.submission_type,
            intent.approved_volume,
            intent.requested_entry_price,
            intent.stop_loss_price,
            intent.take_profit_price,
            intent.risk_approved ?
               "true" :
               "false",
            intent.risk_consumed ?
               "true" :
               "false",
            intent.executable ?
               "true" :
               "false");

      intent.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateExecutionIntent(
            intent,
            validation_error))
        {
         intent.valid =
            false;

         intent.executable =
            false;

         intent.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down adapter.                                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_next_intent_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return next intent identifier.                                  |
   //+------------------------------------------------------------------+
   ulong NextIntentId()
     {
      return(m_next_intent_id);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Broker filling-mode resolver.                                    |
//+------------------------------------------------------------------+
class CFTSExecutionFillResolver
  {
private:
   SFTSTradeExecutionConfig m_config;
   bool                     m_initialized;

   //+------------------------------------------------------------------+
   //| Resolve explicitly requested fill mode.                         |
   //+------------------------------------------------------------------+
   bool ResolveExplicit(
      SFTSBrokerExecutionConstraints &constraints,
      ENUM_ORDER_TYPE_FILLING        &filling_type,
      string                         &error_message)
     {
      error_message =
         "";

      switch(m_config.fill_policy)
        {
         case FTS_EXECUTION_FILL_FOK:
           {
            if(!FTSExecutionSupportsFOK(
                  constraints.filling_mode))
              {
               error_message =
                  "FOK filling is not supported by the broker.";

               return(false);
              }

            filling_type =
               ORDER_FILLING_FOK;

            return(true);
           }

         case FTS_EXECUTION_FILL_IOC:
           {
            if(!FTSExecutionSupportsIOC(
                  constraints.filling_mode))
              {
               error_message =
                  "IOC filling is not supported by the broker.";

               return(false);
              }

            filling_type =
               ORDER_FILLING_IOC;

            return(true);
           }

         case FTS_EXECUTION_FILL_RETURN:
           {
            filling_type =
               ORDER_FILLING_RETURN;

            return(true);
           }

         default:
           {
            error_message =
               "Explicit execution fill policy is unsupported.";

            return(false);
           }
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionFillResolver()
     {
      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize resolver.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSTradeExecutionConfig &configuration,
      string                   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution Fill Resolver is already initialized.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_config =
         configuration;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve broker-compatible filling mode.                         |
   //+------------------------------------------------------------------+
   bool Resolve(
      SFTSBrokerExecutionConstraints &constraints,
      const ENUM_FTS_EXECUTION_SUBMISSION_TYPE submission_type,
      ENUM_ORDER_TYPE_FILLING        &filling_type,
      string                         &error_message)
     {
      filling_type =
         ORDER_FILLING_FOK;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Fill Resolver is not initialized.";

         return(false);
        }

      string constraints_error =
         "";

      if(!FTSValidateBrokerExecutionConstraints(
            constraints,
            constraints_error))
        {
         error_message =
            StringFormat(
               "Broker constraints are invalid for fill resolution: %s",
               constraints_error);

         return(false);
        }

      if(submission_type <=
            FTS_EXECUTION_SUBMISSION_NONE ||
         submission_type >
            FTS_EXECUTION_SUBMISSION_STOP_LIMIT)
        {
         error_message =
            "Execution submission type is invalid for fill resolution.";

         return(false);
        }

      if(m_config.fill_policy !=
         FTS_EXECUTION_FILL_AUTO)
        {
         if(!ResolveExplicit(
               constraints,
               filling_type,
               error_message))
            return(false);

         if(submission_type !=
               FTS_EXECUTION_SUBMISSION_MARKET &&
            filling_type !=
               ORDER_FILLING_RETURN)
           {
            error_message =
               "Pending orders require ORDER_FILLING_RETURN.";

            return(false);
           }

         return(true);
        }

      // Pending orders use RETURN because they rest on the broker.
      if(submission_type !=
         FTS_EXECUTION_SUBMISSION_MARKET)
        {
         filling_type =
            ORDER_FILLING_RETURN;

         return(true);
        }

      // Market orders prefer FOK, then IOC, then RETURN.
      if(FTSExecutionSupportsFOK(
            constraints.filling_mode))
        {
         filling_type =
            ORDER_FILLING_FOK;

         return(true);
        }

      if(FTSExecutionSupportsIOC(
            constraints.filling_mode))
        {
         filling_type =
            ORDER_FILLING_IOC;

         return(true);
        }

      filling_type =
         ORDER_FILLING_RETURN;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down resolver.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Return absolute distance between two prices in symbol points.     |
//+------------------------------------------------------------------+
double FTSExecutionPriceDistancePoints(
   const double first_price,
   const double second_price,
   const double point)
  {
   if(!MathIsValidNumber(
         first_price) ||
      !MathIsValidNumber(
         second_price) ||
      !MathIsValidNumber(
         point) ||
      first_price <= 0.0 ||
      second_price <= 0.0 ||
      point <= 0.0)
      return(0.0);

   return(
      MathAbs(
         first_price-
         second_price)/
      point);
  }

//+------------------------------------------------------------------+
//| Resolve MT5 order type from execution direction and submission.   |
//+------------------------------------------------------------------+
bool FTSExecutionResolveOrderType(
   const ENUM_FTS_ENTRY_DIRECTION           direction,
   const ENUM_FTS_EXECUTION_SUBMISSION_TYPE submission_type,
   ENUM_ORDER_TYPE                         &order_type,
   string                                  &error_message)
  {
   order_type =
      ORDER_TYPE_BUY;

   error_message =
      "";

   if(direction !=
         FTS_ENTRY_BUY &&
      direction !=
         FTS_ENTRY_SELL)
     {
      error_message =
         "Execution direction cannot be converted to an MT5 order type.";

      return(false);
     }

   switch(submission_type)
     {
      case FTS_EXECUTION_SUBMISSION_MARKET:
        {
         order_type =
            direction ==
               FTS_ENTRY_BUY ?
            ORDER_TYPE_BUY :
            ORDER_TYPE_SELL;

         return(true);
        }

      case FTS_EXECUTION_SUBMISSION_LIMIT:
        {
         order_type =
            direction ==
               FTS_ENTRY_BUY ?
            ORDER_TYPE_BUY_LIMIT :
            ORDER_TYPE_SELL_LIMIT;

         return(true);
        }

      case FTS_EXECUTION_SUBMISSION_STOP:
        {
         order_type =
            direction ==
               FTS_ENTRY_BUY ?
            ORDER_TYPE_BUY_STOP :
            ORDER_TYPE_SELL_STOP;

         return(true);
        }

      case FTS_EXECUTION_SUBMISSION_STOP_LIMIT:
        {
         error_message =
            "Stop-limit execution requires a separate stop-limit activation price and is not supported in Part 3.";

         return(false);
        }

      default:
        {
         error_message =
            "Execution submission type is unsupported.";

         return(false);
        }
     }
  }

//+------------------------------------------------------------------+
//| Return reference execution price for one intent.                  |
//+------------------------------------------------------------------+
bool FTSExecutionResolveReferencePrice(
   SFTSExecutionIntent &intent,
   MqlTick             &tick,
   double              &reference_price,
   string              &error_message)
  {
   reference_price =
      0.0;

   error_message =
      "";

   if(!MathIsValidNumber(
         tick.bid) ||
      !MathIsValidNumber(
         tick.ask) ||
      tick.bid <= 0.0 ||
      tick.ask <= 0.0 ||
      tick.ask <
         tick.bid)
     {
      error_message =
         "Execution tick contains invalid Bid or Ask prices.";

      return(false);
     }

   if(intent.submission_type ==
      FTS_EXECUTION_SUBMISSION_MARKET)
     {
      reference_price =
         intent.direction ==
            FTS_ENTRY_BUY ?
         tick.ask :
         tick.bid;
     }
   else
     {
      reference_price =
         intent.requested_entry_price;
     }

   if(!MathIsValidNumber(
         reference_price) ||
      reference_price <= 0.0)
     {
      error_message =
         "Resolved execution reference price is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Build a broker-safe execution comment.                            |
//+------------------------------------------------------------------+
string FTSExecutionBuildComment(
   const string prefix,
   const ulong  candidate_id,
   const ulong  risk_decision_id)
  {
   string comment =
      StringFormat(
         "%s|C%I64u|R%I64u",
         prefix,
         candidate_id,
         risk_decision_id);

   if(StringLen(
         comment) >
      FTS_MAX_EXECUTION_COMMENT_LENGTH)
     {
      comment =
         StringSubstr(
            comment,
            0,
            FTS_MAX_EXECUTION_COMMENT_LENGTH);
     }

   return(comment);
  }

//+------------------------------------------------------------------+
//| Institutional broker-side execution validator.                   |
//+------------------------------------------------------------------+
class CFTSBrokerExecutionValidator
  {
private:
   string                    m_symbol;
   SFTSTradeExecutionConfig  m_config;
   bool                      m_initialized;

   //+------------------------------------------------------------------+
   //| Populate one execution rejection.                              |
   //+------------------------------------------------------------------+
   void SetRejection(
      SFTSExecutionRejection                    &rejection,
      const ENUM_FTS_EXECUTION_REJECTION_REASON reason,
      const string                              message,
      const double                              observed_value,
      const double                              permitted_value,
      const bool                                retryable,
      const bool                                hard_veto)
     {
      rejection.Reset();

      rejection.reason =
         reason;

      rejection.message =
         message;

      rejection.observed_value =
         observed_value;

      rejection.permitted_value =
         permitted_value;

      rejection.broker_retcode =
         0;

      rejection.terminal_error =
         0;

      rejection.retryable =
         retryable;

      rejection.hard_veto =
         hard_veto;

      rejection.valid =
         true;
     }

   //+------------------------------------------------------------------+
   //| Validate terminal, account, and symbol permissions.             |
   //+------------------------------------------------------------------+
   bool ValidatePermissions(
      SFTSExecutionIntent             &intent,
      SFTSBrokerExecutionConstraints  &constraints,
      SFTSExecutionRejection          &rejection,
      string                          &error_message)
     {
      error_message =
         "";

      if(!constraints.terminal_connected)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_NO_CONNECTION,
            "The terminal is not connected to the broker.",
            0.0,
            1.0,
            true,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(!constraints.terminal_trade_allowed)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_TERMINAL_TRADING_DISABLED,
            "Automated trading is disabled in the terminal.",
            0.0,
            1.0,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(!constraints.account_trade_allowed ||
         !constraints.expert_trade_allowed)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_ACCOUNT_TRADING_DISABLED,
            "Account or Expert Advisor trading permission is disabled.",
            0.0,
            1.0,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(constraints.trade_mode ==
            SYMBOL_TRADE_MODE_DISABLED ||
         constraints.trade_mode ==
            SYMBOL_TRADE_MODE_CLOSEONLY)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_SYMBOL_TRADING_DISABLED,
            "The broker does not permit opening new positions on this symbol.",
            (double)constraints.trade_mode,
            (double)SYMBOL_TRADE_MODE_FULL,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(intent.direction ==
            FTS_ENTRY_BUY &&
         constraints.trade_mode ==
            SYMBOL_TRADE_MODE_SHORTONLY)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_SYMBOL_TRADING_DISABLED,
            "The symbol currently permits SELL positions only.",
            (double)constraints.trade_mode,
            (double)SYMBOL_TRADE_MODE_FULL,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(intent.direction ==
            FTS_ENTRY_SELL &&
         constraints.trade_mode ==
            SYMBOL_TRADE_MODE_LONGONLY)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_SYMBOL_TRADING_DISABLED,
            "The symbol currently permits BUY positions only.",
            (double)constraints.trade_mode,
            (double)SYMBOL_TRADE_MODE_FULL,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate configured and broker-supported order style.           |
   //+------------------------------------------------------------------+
   bool ValidateSubmission(
      SFTSExecutionIntent             &intent,
      SFTSBrokerExecutionConstraints  &constraints,
      SFTSExecutionRejection          &rejection,
      string                          &error_message)
     {
      error_message =
         "";

      switch(intent.submission_type)
        {
         case FTS_EXECUTION_SUBMISSION_MARKET:
           {
            if(!m_config.allow_market_orders ||
               !constraints.market_orders_allowed)
              {
               SetRejection(
                  rejection,
                  FTS_EXECUTION_REJECTION_UNSUPPORTED_ORDER_TYPE,
                  "Market-order execution is disabled or unsupported.",
                  0.0,
                  1.0,
                  false,
                  true);

               error_message =
                  rejection.message;

               return(false);
              }

            return(true);
           }

         case FTS_EXECUTION_SUBMISSION_LIMIT:
           {
            if(!m_config.allow_limit_orders ||
               !constraints.limit_orders_allowed)
              {
               SetRejection(
                  rejection,
                  FTS_EXECUTION_REJECTION_UNSUPPORTED_ORDER_TYPE,
                  "Limit-order execution is disabled or unsupported.",
                  0.0,
                  1.0,
                  false,
                  true);

               error_message =
                  rejection.message;

               return(false);
              }

            return(true);
           }

         case FTS_EXECUTION_SUBMISSION_STOP:
           {
            if(!m_config.allow_stop_orders ||
               !constraints.stop_orders_allowed)
              {
               SetRejection(
                  rejection,
                  FTS_EXECUTION_REJECTION_UNSUPPORTED_ORDER_TYPE,
                  "Stop-order execution is disabled or unsupported.",
                  0.0,
                  1.0,
                  false,
                  true);

               error_message =
                  rejection.message;

               return(false);
              }

            return(true);
           }

         case FTS_EXECUTION_SUBMISSION_STOP_LIMIT:
           {
            SetRejection(
               rejection,
               FTS_EXECUTION_REJECTION_UNSUPPORTED_ORDER_TYPE,
               "Stop-limit execution is not implemented in the current request contract.",
               0.0,
               1.0,
               false,
               true);

            error_message =
               rejection.message;

            return(false);
           }

         default:
           {
            SetRejection(
               rejection,
               FTS_EXECUTION_REJECTION_UNSUPPORTED_ORDER_TYPE,
               "Execution submission type is invalid.",
               (double)intent.submission_type,
               0.0,
               false,
               true);

            error_message =
               rejection.message;

            return(false);
           }
        }
     }

   //+------------------------------------------------------------------+
   //| Validate Risk-approved volume against broker limits.            |
   //+------------------------------------------------------------------+
   bool ValidateVolume(
      SFTSExecutionIntent             &intent,
      SFTSBrokerExecutionConstraints  &constraints,
      SFTSExecutionRejection          &rejection,
      string                          &error_message)
     {
      error_message =
         "";

      const double approved_volume =
         intent.approved_volume;

      if(!MathIsValidNumber(
            approved_volume) ||
         approved_volume <= 0.0)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_VOLUME,
            "Risk-approved execution volume is invalid.",
            approved_volume,
            0.0,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(m_config.enforce_broker_volume_limits &&
         approved_volume+
            FTS_EXECUTION_NUMERIC_EPSILON <
         constraints.volume_minimum)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_VOLUME_BELOW_MINIMUM,
            StringFormat(
               "Risk-approved volume %.8f is below broker minimum %.8f.",
               approved_volume,
               constraints.volume_minimum),
            approved_volume,
            constraints.volume_minimum,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(m_config.enforce_broker_volume_limits &&
         approved_volume >
            constraints.volume_maximum+
            FTS_EXECUTION_NUMERIC_EPSILON)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_VOLUME_ABOVE_MAXIMUM,
            StringFormat(
               "Risk-approved volume %.8f exceeds broker maximum %.8f.",
               approved_volume,
               constraints.volume_maximum),
            approved_volume,
            constraints.volume_maximum,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(!m_config.normalize_volume &&
         !FTSExecutionIsVolumeAligned(
            approved_volume,
            constraints.volume_step))
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_VOLUME_STEP_INVALID,
            "Risk-approved volume is not aligned to broker volume step.",
            approved_volume,
            constraints.volume_step,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      const double normalized_volume =
         m_config.normalize_volume ?
         FTSExecutionNormalizeVolumeDown(
            approved_volume,
            constraints.volume_step) :
         approved_volume;

      if(!MathIsValidNumber(
            normalized_volume) ||
         normalized_volume <= 0.0 ||
         normalized_volume >
            approved_volume+
            FTS_EXECUTION_NUMERIC_EPSILON)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_VOLUME_NOT_NORMALIZED,
            "Volume normalization is invalid or exceeds Risk-approved volume.",
            normalized_volume,
            approved_volume,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(m_config.enforce_broker_volume_limits &&
         normalized_volume+
            FTS_EXECUTION_NUMERIC_EPSILON <
         constraints.volume_minimum)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_VOLUME_BELOW_MINIMUM,
            "Normalized execution volume lies below broker minimum.",
            normalized_volume,
            constraints.volume_minimum,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate current and pending entry-price geometry.              |
   //+------------------------------------------------------------------+
   bool ValidateEntryGeometry(
      SFTSExecutionIntent             &intent,
      SFTSBrokerExecutionConstraints  &constraints,
      MqlTick                         &tick,
      SFTSExecutionRejection          &rejection,
      string                          &error_message)
     {
      error_message =
         "";

      if(!MathIsValidNumber(
            tick.bid) ||
         !MathIsValidNumber(
            tick.ask) ||
         tick.bid <= 0.0 ||
         tick.ask <= 0.0 ||
         tick.ask <
            tick.bid)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_ENTRY_PRICE,
            "Current Bid and Ask are invalid.",
            tick.bid,
            tick.ask,
            true,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      const double entry_price =
         intent.requested_entry_price;

      if(!MathIsValidNumber(
            entry_price) ||
         entry_price <= 0.0)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_ENTRY_PRICE,
            "Requested execution entry price is invalid.",
            entry_price,
            0.0,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(intent.submission_type ==
         FTS_EXECUTION_SUBMISSION_MARKET)
         return(true);

      if(intent.submission_type ==
            FTS_EXECUTION_SUBMISSION_LIMIT &&
         intent.direction ==
            FTS_ENTRY_BUY &&
         entry_price >=
            tick.ask-
            FTS_EXECUTION_NUMERIC_EPSILON)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_ENTRY_PRICE,
            "BUY LIMIT entry must be below the current Ask.",
            entry_price,
            tick.ask,
            true,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(intent.submission_type ==
            FTS_EXECUTION_SUBMISSION_LIMIT &&
         intent.direction ==
            FTS_ENTRY_SELL &&
         entry_price <=
            tick.bid+
            FTS_EXECUTION_NUMERIC_EPSILON)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_ENTRY_PRICE,
            "SELL LIMIT entry must be above the current Bid.",
            entry_price,
            tick.bid,
            true,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(intent.submission_type ==
            FTS_EXECUTION_SUBMISSION_STOP &&
         intent.direction ==
            FTS_ENTRY_BUY &&
         entry_price <=
            tick.ask+
            FTS_EXECUTION_NUMERIC_EPSILON)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_ENTRY_PRICE,
            "BUY STOP entry must be above the current Ask.",
            entry_price,
            tick.ask,
            true,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(intent.submission_type ==
            FTS_EXECUTION_SUBMISSION_STOP &&
         intent.direction ==
            FTS_ENTRY_SELL &&
         entry_price >=
            tick.bid-
            FTS_EXECUTION_NUMERIC_EPSILON)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_ENTRY_PRICE,
            "SELL STOP entry must be below the current Bid.",
            entry_price,
            tick.bid,
            true,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      const double pending_distance =
         intent.direction ==
            FTS_ENTRY_BUY ?
         FTSExecutionPriceDistancePoints(
            entry_price,
            tick.ask,
            constraints.point) :
         FTSExecutionPriceDistancePoints(
            entry_price,
            tick.bid,
            constraints.point);

      if(m_config.enforce_broker_stop_level &&
         constraints.stops_level_points > 0 &&
         pending_distance+
            FTS_EXECUTION_NUMERIC_EPSILON <
         (double)constraints.stops_level_points)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_STOP_TOO_CLOSE,
            StringFormat(
               "Pending entry distance %.2f points is below broker minimum %d.",
               pending_distance,
               constraints.stops_level_points),
            pending_distance,
            (double)constraints.stops_level_points,
            true,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate protective SL and TP geometry.                         |
   //+------------------------------------------------------------------+
   bool ValidateProtectiveGeometry(
      SFTSExecutionIntent             &intent,
      SFTSBrokerExecutionConstraints  &constraints,
      MqlTick                         &tick,
      SFTSExecutionRejection          &rejection,
      string                          &error_message)
     {
      error_message =
         "";

      double reference_price =
         0.0;

      if(!FTSExecutionResolveReferencePrice(
            intent,
            tick,
            reference_price,
            error_message))
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_ENTRY_PRICE,
            error_message,
            0.0,
            0.0,
            true,
            true);

         return(false);
        }

      if(!m_config.attach_stop_loss ||
         !MathIsValidNumber(
            intent.stop_loss_price) ||
         intent.stop_loss_price <= 0.0)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_STOP_LOSS,
            "Execution requires a valid structural stop loss.",
            intent.stop_loss_price,
            0.0,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(!constraints.stop_loss_allowed)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_STOP_LOSS,
            "The broker does not permit stop-loss placement for this symbol.",
            0.0,
            1.0,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(intent.direction ==
            FTS_ENTRY_BUY &&
         intent.stop_loss_price >=
            reference_price)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_STOP_LOSS,
            "BUY stop loss must be below the execution reference price.",
            intent.stop_loss_price,
            reference_price,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(intent.direction ==
            FTS_ENTRY_SELL &&
         intent.stop_loss_price <=
            reference_price)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_STOP_LOSS,
            "SELL stop loss must be above the execution reference price.",
            intent.stop_loss_price,
            reference_price,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      const double stop_distance_points =
         FTSExecutionPriceDistancePoints(
            reference_price,
            intent.stop_loss_price,
            constraints.point);

      if(m_config.enforce_broker_stop_level &&
         constraints.stops_level_points > 0 &&
         stop_distance_points+
            FTS_EXECUTION_NUMERIC_EPSILON <
         (double)constraints.stops_level_points)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_STOP_TOO_CLOSE,
            StringFormat(
               "Stop-loss distance %.2f points is below broker minimum %d.",
               stop_distance_points,
               constraints.stops_level_points),
            stop_distance_points,
            (double)constraints.stops_level_points,
            true,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(!m_config.attach_first_take_profit)
         return(true);

      if(!MathIsValidNumber(
            intent.take_profit_price) ||
         intent.take_profit_price <= 0.0)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_TAKE_PROFIT,
            "Configured execution requires a valid first take-profit price.",
            intent.take_profit_price,
            0.0,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(!constraints.take_profit_allowed)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_TAKE_PROFIT,
            "The broker does not permit take-profit placement for this symbol.",
            0.0,
            1.0,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(intent.direction ==
            FTS_ENTRY_BUY &&
         intent.take_profit_price <=
            reference_price)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_TAKE_PROFIT,
            "BUY take profit must be above the execution reference price.",
            intent.take_profit_price,
            reference_price,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(intent.direction ==
            FTS_ENTRY_SELL &&
         intent.take_profit_price >=
            reference_price)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_TAKE_PROFIT,
            "SELL take profit must be below the execution reference price.",
            intent.take_profit_price,
            reference_price,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      const double take_profit_distance_points =
         FTSExecutionPriceDistancePoints(
            reference_price,
            intent.take_profit_price,
            constraints.point);

      if(m_config.enforce_broker_stop_level &&
         constraints.stops_level_points > 0 &&
         take_profit_distance_points+
            FTS_EXECUTION_NUMERIC_EPSILON <
         (double)constraints.stops_level_points)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_STOP_TOO_CLOSE,
            StringFormat(
               "Take-profit distance %.2f points is below broker minimum %d.",
               take_profit_distance_points,
               constraints.stops_level_points),
            take_profit_distance_points,
            (double)constraints.stops_level_points,
            true,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSBrokerExecutionValidator()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize validator.                                          |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string               symbol,
      SFTSTradeExecutionConfig  &configuration,
      string                    &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Broker Execution Validator is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Broker Execution Validator symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate one execution intent against broker constraints.       |
   //+------------------------------------------------------------------+
   bool Validate(
      SFTSExecutionIntent             &intent,
      SFTSBrokerExecutionConstraints  &constraints,
      MqlTick                         &tick,
      SFTSExecutionRejection          &rejection,
      string                          &error_message)
     {
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Broker Execution Validator is not initialized.";

         return(false);
        }

      string intent_error =
         "";

      if(!FTSValidateExecutionIntent(
            intent,
            intent_error))
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_INVALID_REQUEST,
            StringFormat(
               "Execution intent is invalid: %s",
               intent_error),
            0.0,
            1.0,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      string constraints_error =
         "";

      if(!FTSValidateBrokerExecutionConstraints(
            constraints,
            constraints_error))
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_SYMBOL_TRADING_DISABLED,
            StringFormat(
               "Broker execution constraints are invalid: %s",
               constraints_error),
            0.0,
            1.0,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(intent.symbol !=
            m_symbol ||
         constraints.symbol !=
            m_symbol)
        {
         SetRejection(
            rejection,
            FTS_EXECUTION_REJECTION_SYMBOL_MISMATCH,
            "Intent, constraints, and Execution Validator symbols do not match.",
            0.0,
            1.0,
            false,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(!ValidatePermissions(
            intent,
            constraints,
            rejection,
            error_message))
         return(false);

      if(!ValidateSubmission(
            intent,
            constraints,
            rejection,
            error_message))
         return(false);

      if(!ValidateVolume(
            intent,
            constraints,
            rejection,
            error_message))
         return(false);

      if(!ValidateEntryGeometry(
            intent,
            constraints,
            tick,
            rejection,
            error_message))
         return(false);

      if(!ValidateProtectiveGeometry(
            intent,
            constraints,
            tick,
            rejection,
            error_message))
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down validator.                                           |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Complete MqlTradeRequest builder.                                |
//+------------------------------------------------------------------+
class CFTSTradeRequestBuilder
  {
private:
   string                    m_symbol;
   SFTSTradeExecutionConfig  m_config;
   bool                      m_initialized;

   //+------------------------------------------------------------------+
   //| Validate filling type for request construction.                 |
   //+------------------------------------------------------------------+
   bool ValidateFillingType(
      const ENUM_ORDER_TYPE_FILLING filling_type,
      string                       &error_message)
     {
      error_message =
         "";

      if(filling_type !=
            ORDER_FILLING_FOK &&
         filling_type !=
            ORDER_FILLING_IOC &&
         filling_type !=
            ORDER_FILLING_RETURN)
        {
         error_message =
            "Execution request filling type is unsupported.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeRequestBuilder()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize builder.                                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string               symbol,
      SFTSTradeExecutionConfig  &configuration,
      string                    &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Request Builder is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Trade Request Builder symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build complete broker request.                                  |
   //+------------------------------------------------------------------+
   bool Build(
      SFTSExecutionIntent             &intent,
      SFTSBrokerExecutionConstraints  &constraints,
      MqlTick                         &tick,
      const ENUM_ORDER_TYPE_FILLING    filling_type,
      SFTSExecutionRequestRecord      &request_record,
      string                          &error_message)
     {
      request_record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Request Builder is not initialized.";

         request_record.error_message =
            error_message;

         return(false);
        }

      string intent_error =
         "";

      if(!FTSValidateExecutionIntent(
            intent,
            intent_error))
        {
         error_message =
            StringFormat(
               "Cannot build request from invalid execution intent: %s",
               intent_error);

         request_record.error_message =
            error_message;

         return(false);
        }

      string constraints_error =
         "";

      if(!FTSValidateBrokerExecutionConstraints(
            constraints,
            constraints_error))
        {
         error_message =
            StringFormat(
               "Cannot build request from invalid broker constraints: %s",
               constraints_error);

         request_record.error_message =
            error_message;

         return(false);
        }

      if(intent.symbol !=
            m_symbol ||
         constraints.symbol !=
            m_symbol)
        {
         error_message =
            "Trade Request Builder symbol does not match intent or constraints.";

         request_record.error_message =
            error_message;

         return(false);
        }

      if(!ValidateFillingType(
            filling_type,
            error_message))
        {
         request_record.error_message =
            error_message;

         return(false);
        }

      if(intent.submission_type !=
            FTS_EXECUTION_SUBMISSION_MARKET &&
         filling_type !=
            ORDER_FILLING_RETURN)
        {
         error_message =
            "Pending execution requests require ORDER_FILLING_RETURN.";

         request_record.error_message =
            error_message;

         return(false);
        }

      ENUM_ORDER_TYPE order_type =
         ORDER_TYPE_BUY;

      if(!FTSExecutionResolveOrderType(
            intent.direction,
            intent.submission_type,
            order_type,
            error_message))
        {
         request_record.error_message =
            error_message;

         return(false);
        }

      double reference_price =
         0.0;

      if(!FTSExecutionResolveReferencePrice(
            intent,
            tick,
            reference_price,
            error_message))
        {
         request_record.error_message =
            error_message;

         return(false);
        }

      const double normalized_volume =
         m_config.normalize_volume ?
         FTSExecutionNormalizeVolumeDown(
            intent.approved_volume,
            constraints.volume_step) :
         intent.approved_volume;

      if(!MathIsValidNumber(
            normalized_volume) ||
         normalized_volume <= 0.0 ||
         normalized_volume >
            intent.approved_volume+
            FTS_EXECUTION_NUMERIC_EPSILON)
        {
         error_message =
            "Request volume is invalid or exceeds Risk-approved volume.";

         request_record.error_message =
            error_message;

         return(false);
        }

      if(m_config.enforce_broker_volume_limits &&
         (normalized_volume+
             FTS_EXECUTION_NUMERIC_EPSILON <
             constraints.volume_minimum ||
          normalized_volume >
             constraints.volume_maximum+
             FTS_EXECUTION_NUMERIC_EPSILON))
        {
         error_message =
            "Request volume lies outside broker limits.";

         request_record.error_message =
            error_message;

         return(false);
        }

      if(!FTSExecutionIsVolumeAligned(
            normalized_volume,
            constraints.volume_step))
        {
         error_message =
            "Request volume is not aligned to broker volume step.";

         request_record.error_message =
            error_message;

         return(false);
        }

      const double normalized_price =
         m_config.normalize_prices ?
         FTSExecutionNormalizePrice(
            reference_price,
            constraints.tick_size,
            constraints.digits) :
         reference_price;

      const double normalized_stop_loss =
         m_config.attach_stop_loss ?
         (m_config.normalize_prices ?
          FTSExecutionNormalizePrice(
             intent.stop_loss_price,
             constraints.tick_size,
             constraints.digits) :
          intent.stop_loss_price) :
         0.0;

      const double normalized_take_profit =
         m_config.attach_first_take_profit ?
         (m_config.normalize_prices ?
          FTSExecutionNormalizePrice(
             intent.take_profit_price,
             constraints.tick_size,
             constraints.digits) :
          intent.take_profit_price) :
         0.0;

      if(normalized_price <= 0.0 ||
         normalized_stop_loss <= 0.0)
        {
         error_message =
            "Normalized execution price or stop loss is invalid.";

         request_record.error_message =
            error_message;

         return(false);
        }

      if(m_config.attach_first_take_profit &&
         normalized_take_profit <= 0.0)
        {
         error_message =
            "Normalized take-profit price is invalid.";

         request_record.error_message =
            error_message;

         return(false);
        }

      // PGM-26 Phase 05 (F-007): the SL/TP values this request will carry to
      // the broker must equal the Risk-approved plan's protective levels
      // within normalization tolerance (half a tick -- the maximum drift
      // FTSExecutionNormalizePrice can introduce). Deviation or a dropped
      // level is an integrity failure before OrderCheck.
      const double protective_normalization_tolerance =
         (constraints.tick_size > 0.0 ?
          constraints.tick_size*0.5 :
          0.0)+
         FTS_EXECUTION_NUMERIC_EPSILON;

      string protective_integrity_error =
         "";

      if(!FTSValidateRequestProtectiveLevels(
            intent.stop_loss_price,
            intent.take_profit_price,
            normalized_stop_loss,
            normalized_take_profit,
            protective_normalization_tolerance,
            protective_integrity_error))
        {
         error_message =
            protective_integrity_error;

         request_record.error_message =
            error_message;

         return(false);
        }

      if(!FTSExecutionIsPriceAligned(
            normalized_price,
            constraints.tick_size) ||
         !FTSExecutionIsPriceAligned(
            normalized_stop_loss,
            constraints.tick_size) ||
         (normalized_take_profit > 0.0 &&
          !FTSExecutionIsPriceAligned(
             normalized_take_profit,
             constraints.tick_size)))
        {
         error_message =
            "One or more execution prices are not aligned to broker tick size.";

         request_record.error_message =
            error_message;

         return(false);
        }

      const datetime build_time =
         FTSExecutionSafeCurrentTime();

      if(build_time <= 0)
        {
         error_message =
            "Unable to resolve execution request build time.";

         request_record.error_message =
            error_message;

         return(false);
        }

      MqlTradeRequest request;
      ZeroMemory(
         request);

      request.action =
         intent.submission_type ==
            FTS_EXECUTION_SUBMISSION_MARKET ?
         TRADE_ACTION_DEAL :
         TRADE_ACTION_PENDING;

      request.magic =
         m_config.magic_number;

      request.symbol =
         m_symbol;

      request.volume =
         normalized_volume;

      request.price =
         normalized_price;

      request.stoplimit =
         0.0;

      request.sl =
         normalized_stop_loss;

      request.tp =
         normalized_take_profit;

      request.deviation =
         m_config.maximum_deviation_points;

      request.type =
         order_type;

      request.type_filling =
         filling_type;

      request.type_time =
         ORDER_TIME_GTC;

      request.expiration =
         0;

      request.comment =
         FTSExecutionBuildComment(
            m_config.comment_prefix,
            intent.candidate_id,
            intent.risk_decision_id);

      request.order =
         0;

      request.position =
         0;

      request.position_by =
         0;

      request_record.intent_id =
         intent.intent_id;

      request_record.candidate_id =
         intent.candidate_id;

      request_record.risk_decision_id =
         intent.risk_decision_id;

      request_record.request =
         request;

      request_record.order_type =
         order_type;

      request_record.filling_type =
         filling_type;

      request_record.time_type =
         ORDER_TIME_GTC;

      request_record.normalized_volume =
         normalized_volume;

      request_record.normalized_price =
         normalized_price;

      request_record.normalized_stop_loss =
         normalized_stop_loss;

      request_record.normalized_take_profit =
         normalized_take_profit;

      request_record.build_time =
         build_time;

      request_record.checked =
         false;

      request_record.comment =
         request.comment;

      request_record.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateExecutionRequestRecord(
            request_record,
            validation_error))
        {
         request_record.valid =
            false;

         request_record.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down builder.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| One execution retry decision.                                    |
//+------------------------------------------------------------------+
struct SFTSExecutionRetryDecision
  {
   ENUM_FTS_EXECUTION_REJECTION_REASON reason;

   uint                                attempts_completed;
   uint                                retries_used;
   uint                                retries_remaining;
   uint                                delay_milliseconds;

   ulong                               elapsed_microseconds;

   bool                                transient_failure;
   bool                                policy_permits_retry;
   bool                                attempt_limit_reached;
   bool                                timeout_reached;
   bool                                should_retry;
   bool                                valid;

   string                              explanation;
   string                              error_message;

   //+------------------------------------------------------------------+
   //| Reset retry decision.                                           |
   //+------------------------------------------------------------------+
   void Reset()
     {
      reason =
         FTS_EXECUTION_REJECTION_NONE;

      attempts_completed =
         0;

      retries_used =
         0;

      retries_remaining =
         0;

      delay_milliseconds =
         0;

      elapsed_microseconds =
         0;

      transient_failure =
         false;

      policy_permits_retry =
         false;

      attempt_limit_reached =
         false;

      timeout_reached =
         false;

      should_retry =
         false;

      valid =
         false;

      explanation =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Return whether one trade-server retcode represents acceptance.   |
//+------------------------------------------------------------------+
bool FTSExecutionRetcodeAccepted(
   const uint retcode)
  {
   return(
      retcode ==
         TRADE_RETCODE_DONE ||
      retcode ==
         TRADE_RETCODE_PLACED ||
      retcode ==
         TRADE_RETCODE_DONE_PARTIAL);
  }

//+------------------------------------------------------------------+
//| Accept a successful preflight without weakening OrderSend.      |
//+------------------------------------------------------------------+
bool FTSExecutionOrderCheckAccepted(const bool checked,const uint retcode)
  {
   return(checked && (retcode==0 || FTSExecutionRetcodeAccepted(retcode)));
  }

bool FTSExecutionRetcodeIsFullFill(
   const uint retcode)
  {
   return(
      retcode ==
      TRADE_RETCODE_DONE);
  }

//+------------------------------------------------------------------+
//| Return whether retcode represents a partial fill.                |
//+------------------------------------------------------------------+
bool FTSExecutionRetcodeIsPartialFill(
   const uint retcode)
  {
   return(
      retcode ==
      TRADE_RETCODE_DONE_PARTIAL);
  }

//+------------------------------------------------------------------+
//| Return whether retcode represents pending-order placement.       |
//+------------------------------------------------------------------+
bool FTSExecutionRetcodeIsPendingPlacement(
   const uint retcode)
  {
   // Gate-16 fix: a placed pending order is signalled by TRADE_RETCODE_PLACED in live trading, but the
   // MT5 Strategy Tester returns TRADE_RETCODE_DONE when a pending order is placed. Recognise both, so a
   // successfully-placed pending order is classified as pending_placed (successful) rather than FAILED.
   // The caller already AND-gates this with request.action==TRADE_ACTION_PENDING, so accepting DONE here
   // does not affect market-order (DEAL) classification, which is handled by FTSExecutionRetcodeIsFullFill.
   return(
      retcode ==
         TRADE_RETCODE_PLACED ||
      retcode ==
         TRADE_RETCODE_DONE);
  }

//+------------------------------------------------------------------+
//| Convert MT5 trade retcode into an Execution rejection reason.    |
//+------------------------------------------------------------------+
ENUM_FTS_EXECUTION_REJECTION_REASON FTSExecutionClassifyRetcode(
   const uint retcode)
  {
   switch(retcode)
     {
      case TRADE_RETCODE_DONE:
      case TRADE_RETCODE_PLACED:
      case TRADE_RETCODE_DONE_PARTIAL:
         return(
            FTS_EXECUTION_REJECTION_NONE);

      case TRADE_RETCODE_REQUOTE:
         return(
            FTS_EXECUTION_REJECTION_REQUOTE);

      case TRADE_RETCODE_PRICE_CHANGED:
         return(
            FTS_EXECUTION_REJECTION_PRICE_CHANGED);

      case TRADE_RETCODE_PRICE_OFF:
         return(
            FTS_EXECUTION_REJECTION_PRICE_CHANGED);

      case TRADE_RETCODE_CONNECTION:
         return(
            FTS_EXECUTION_REJECTION_NO_CONNECTION);

      case TRADE_RETCODE_TIMEOUT:
         return(
            FTS_EXECUTION_REJECTION_TIMEOUT);

      case TRADE_RETCODE_TOO_MANY_REQUESTS:
      case TRADE_RETCODE_LOCKED:
         return(
            FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY);

      case TRADE_RETCODE_NO_MONEY:
         return(
            FTS_EXECUTION_REJECTION_INSUFFICIENT_MARGIN);

      case TRADE_RETCODE_INVALID_VOLUME:
      case TRADE_RETCODE_LIMIT_VOLUME:
         return(
            FTS_EXECUTION_REJECTION_INVALID_VOLUME);

      case TRADE_RETCODE_INVALID_PRICE:
         return(
            FTS_EXECUTION_REJECTION_INVALID_ENTRY_PRICE);

      case TRADE_RETCODE_INVALID_STOPS:
         return(
            FTS_EXECUTION_REJECTION_INVALID_STOPS);

      case TRADE_RETCODE_INVALID_FILL:
         return(
            FTS_EXECUTION_REJECTION_UNSUPPORTED_FILL_MODE);

      case TRADE_RETCODE_INVALID_ORDER:
      case TRADE_RETCODE_INVALID_EXPIRATION:
         return(
            FTS_EXECUTION_REJECTION_UNSUPPORTED_ORDER_TYPE);

      case TRADE_RETCODE_TRADE_DISABLED:
      case TRADE_RETCODE_SERVER_DISABLES_AT:
      case TRADE_RETCODE_CLIENT_DISABLES_AT:
         return(
            FTS_EXECUTION_REJECTION_TERMINAL_TRADING_DISABLED);

      case TRADE_RETCODE_MARKET_CLOSED:
         return(
            FTS_EXECUTION_REJECTION_MARKET_CLOSED);

      case TRADE_RETCODE_LIMIT_ORDERS:
      case TRADE_RETCODE_LIMIT_POSITIONS:
         return(
            FTS_EXECUTION_REJECTION_SYMBOL_TRADING_DISABLED);

      case TRADE_RETCODE_LONG_ONLY:
      case TRADE_RETCODE_SHORT_ONLY:
      case TRADE_RETCODE_CLOSE_ONLY:
         return(
            FTS_EXECUTION_REJECTION_SYMBOL_TRADING_DISABLED);

      case TRADE_RETCODE_FROZEN:
         return(
            FTS_EXECUTION_REJECTION_INVALID_STOPS);

      case TRADE_RETCODE_REJECT:
      case TRADE_RETCODE_CANCEL:
      case TRADE_RETCODE_ERROR:
      case TRADE_RETCODE_INVALID:
      case TRADE_RETCODE_ORDER_CHANGED:
      case TRADE_RETCODE_NO_CHANGES:
      case TRADE_RETCODE_ONLY_REAL:
      case TRADE_RETCODE_POSITION_CLOSED:
      case TRADE_RETCODE_INVALID_CLOSE_VOLUME:
      case TRADE_RETCODE_CLOSE_ORDER_EXIST:
      case TRADE_RETCODE_REJECT_CANCEL:
      case TRADE_RETCODE_FIFO_CLOSE:
      case TRADE_RETCODE_HEDGE_PROHIBITED:
         return(
            FTS_EXECUTION_REJECTION_ORDER_SEND_FAILED);
     }

   return(
      FTS_EXECUTION_REJECTION_INTERNAL_ERROR);
  }

//+------------------------------------------------------------------+
//| Return whether one classified reason is transient.               |
//+------------------------------------------------------------------+
bool FTSExecutionReasonIsTransient(
   const ENUM_FTS_EXECUTION_REJECTION_REASON reason)
  {
   switch(reason)
     {
      case FTS_EXECUTION_REJECTION_REQUOTE:
      case FTS_EXECUTION_REJECTION_PRICE_CHANGED:
      case FTS_EXECUTION_REJECTION_NO_CONNECTION:
      case FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY:
      case FTS_EXECUTION_REJECTION_TIMEOUT:
         return(true);

      default:
         return(false);
     }
  }

//+------------------------------------------------------------------+
//| Return whether one retry policy permits the failure category.    |
//+------------------------------------------------------------------+
bool FTSExecutionRetryPolicyPermits(
   const ENUM_FTS_EXECUTION_RETRY_POLICY    policy,
   const ENUM_FTS_EXECUTION_REJECTION_REASON reason)
  {
   if(policy ==
      FTS_EXECUTION_RETRY_NONE)
      return(false);

   switch(policy)
     {
      case FTS_EXECUTION_RETRY_BUSY:
         return(
            reason ==
            FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY);

      case FTS_EXECUTION_RETRY_CONNECTION:
         return(
            reason ==
            FTS_EXECUTION_REJECTION_NO_CONNECTION);

      case FTS_EXECUTION_RETRY_REQUOTE:
         return(
            reason ==
               FTS_EXECUTION_REJECTION_REQUOTE ||
            reason ==
               FTS_EXECUTION_REJECTION_PRICE_CHANGED);

      case FTS_EXECUTION_RETRY_TRANSIENT:
         return(
            FTSExecutionReasonIsTransient(
               reason));

      default:
         return(false);
     }
  }

//+------------------------------------------------------------------+
//| Build readable retcode description.                              |
//+------------------------------------------------------------------+
string FTSExecutionRetcodeDescription(
   const uint retcode)
  {
   switch(retcode)
     {
      case TRADE_RETCODE_REQUOTE:
         return("REQUOTE");

      case TRADE_RETCODE_REJECT:
         return("REJECT");

      case TRADE_RETCODE_CANCEL:
         return("CANCEL");

      case TRADE_RETCODE_PLACED:
         return("PLACED");

      case TRADE_RETCODE_DONE:
         return("DONE");

      case TRADE_RETCODE_DONE_PARTIAL:
         return("DONE_PARTIAL");

      case TRADE_RETCODE_ERROR:
         return("ERROR");

      case TRADE_RETCODE_TIMEOUT:
         return("TIMEOUT");

      case TRADE_RETCODE_INVALID:
         return("INVALID");

      case TRADE_RETCODE_INVALID_VOLUME:
         return("INVALID_VOLUME");

      case TRADE_RETCODE_INVALID_PRICE:
         return("INVALID_PRICE");

      case TRADE_RETCODE_INVALID_STOPS:
         return("INVALID_STOPS");

      case TRADE_RETCODE_TRADE_DISABLED:
         return("TRADE_DISABLED");

      case TRADE_RETCODE_MARKET_CLOSED:
         return("MARKET_CLOSED");

      case TRADE_RETCODE_NO_MONEY:
         return("NO_MONEY");

      case TRADE_RETCODE_PRICE_CHANGED:
         return("PRICE_CHANGED");

      case TRADE_RETCODE_PRICE_OFF:
         return("PRICE_OFF");

      case TRADE_RETCODE_INVALID_EXPIRATION:
         return("INVALID_EXPIRATION");

      case TRADE_RETCODE_ORDER_CHANGED:
         return("ORDER_CHANGED");

      case TRADE_RETCODE_TOO_MANY_REQUESTS:
         return("TOO_MANY_REQUESTS");

      case TRADE_RETCODE_NO_CHANGES:
         return("NO_CHANGES");

      case TRADE_RETCODE_SERVER_DISABLES_AT:
         return("SERVER_DISABLES_AT");

      case TRADE_RETCODE_CLIENT_DISABLES_AT:
         return("CLIENT_DISABLES_AT");

      case TRADE_RETCODE_LOCKED:
         return("LOCKED");

      case TRADE_RETCODE_FROZEN:
         return("FROZEN");

      case TRADE_RETCODE_INVALID_FILL:
         return("INVALID_FILL");

      case TRADE_RETCODE_CONNECTION:
         return("CONNECTION");

      case TRADE_RETCODE_ONLY_REAL:
         return("ONLY_REAL");

      case TRADE_RETCODE_LIMIT_ORDERS:
         return("LIMIT_ORDERS");

      case TRADE_RETCODE_LIMIT_VOLUME:
         return("LIMIT_VOLUME");

      case TRADE_RETCODE_INVALID_ORDER:
         return("INVALID_ORDER");

      case TRADE_RETCODE_POSITION_CLOSED:
         return("POSITION_CLOSED");

      case TRADE_RETCODE_INVALID_CLOSE_VOLUME:
         return("INVALID_CLOSE_VOLUME");

      case TRADE_RETCODE_CLOSE_ORDER_EXIST:
         return("CLOSE_ORDER_EXIST");

      case TRADE_RETCODE_LIMIT_POSITIONS:
         return("LIMIT_POSITIONS");

      case TRADE_RETCODE_REJECT_CANCEL:
         return("REJECT_CANCEL");

      case TRADE_RETCODE_LONG_ONLY:
         return("LONG_ONLY");

      case TRADE_RETCODE_SHORT_ONLY:
         return("SHORT_ONLY");

      case TRADE_RETCODE_CLOSE_ONLY:
         return("CLOSE_ONLY");

      case TRADE_RETCODE_FIFO_CLOSE:
         return("FIFO_CLOSE");

      case TRADE_RETCODE_HEDGE_PROHIBITED:
         return("HEDGE_PROHIBITED");
     }

   return(
      StringFormat(
         "RETCODE_%u",
         retcode));
  }

//+------------------------------------------------------------------+
//| Populate an execution rejection from a broker retcode.           |
//+------------------------------------------------------------------+
void FTSExecutionBuildRetcodeRejection(
   const uint                   retcode,
   const int                    terminal_error,
   const string                 broker_comment,
   SFTSExecutionRejection      &rejection)
  {
   rejection.Reset();

   rejection.reason =
      FTSExecutionClassifyRetcode(
         retcode);

   rejection.message =
      StringFormat(
         "Broker response %s (%u): %s",
         FTSExecutionRetcodeDescription(
            retcode),
         retcode,
         StringLen(
            broker_comment) > 0 ?
         broker_comment :
         "No broker comment.");

   rejection.observed_value =
      (double)retcode;

   rejection.permitted_value =
      0.0;

   rejection.broker_retcode =
      retcode;

   rejection.terminal_error =
      terminal_error;

   rejection.retryable =
      FTSExecutionReasonIsTransient(
         rejection.reason);

   rejection.hard_veto =
      !rejection.retryable;

   rejection.valid =
      rejection.reason !=
      FTS_EXECUTION_REJECTION_NONE;
  }

//+------------------------------------------------------------------+
//| Validate one retry-decision contract.                            |
//+------------------------------------------------------------------+
bool FTSValidateExecutionRetryDecision(
   SFTSExecutionRetryDecision &decision,
   string                     &error_message)
  {
   error_message =
      "";

   if(!decision.valid)
     {
      error_message =
         "Execution retry decision is not marked valid.";

      return(false);
     }

   if(decision.reason ==
      FTS_EXECUTION_REJECTION_NONE)
     {
      error_message =
         "Execution retry decision has no failure reason.";

      return(false);
     }

   if(decision.retries_used >
      decision.attempts_completed)
     {
      error_message =
         "Execution retry count exceeds completed attempts.";

      return(false);
     }

   if(decision.should_retry &&
      (!decision.transient_failure ||
       !decision.policy_permits_retry ||
       decision.attempt_limit_reached ||
       decision.timeout_reached))
     {
      error_message =
         "Execution retry authorization is internally inconsistent.";

      return(false);
     }

   if(decision.attempt_limit_reached &&
      decision.retries_remaining > 0)
     {
      error_message =
         "Execution retry decision retains retries after reaching its limit.";

      return(false);
     }

   if(StringLen(
         decision.explanation) == 0)
     {
      error_message =
         "Execution retry explanation is empty.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Institutional OrderCheck preflight engine.                       |
//+------------------------------------------------------------------+
class CFTSExecutionOrderChecker
  {
private:
   SFTSTradeExecutionConfig m_config;
   bool                     m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionOrderChecker()
     {
      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize checker.                                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSTradeExecutionConfig &configuration,
      string                   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution Order Checker is already initialized.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_config =
         configuration;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Execute broker preflight validation.                            |
   //+------------------------------------------------------------------+
   bool Check(
      SFTSExecutionRequestRecord &request_record,
      SFTSExecutionCheckResult   &check_result,
      SFTSExecutionRejection     &rejection,
      string                     &error_message)
     {
      check_result.Reset();
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Order Checker is not initialized.";

         return(false);
        }

      string request_error =
         "";

      if(!FTSValidateExecutionRequestRecord(
            request_record,
            request_error))
        {
         rejection.reason =
            FTS_EXECUTION_REJECTION_INVALID_REQUEST;

         rejection.message =
            StringFormat(
               "OrderCheck request is invalid: %s",
               request_error);

         rejection.observed_value =
            0.0;

         rejection.permitted_value =
            1.0;

         rejection.retryable =
            false;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!m_config.run_order_check)
        {
         check_result.retcode =
            TRADE_RETCODE_DONE;

         check_result.accepted =
            true;

         check_result.valid =
            true;

         check_result.comment =
            "OrderCheck bypassed by explicit configuration.";

         request_record.checked =
            false;

         return(true);
        }

      MqlTradeCheckResult broker_check;
      ZeroMemory(
         broker_check);

      ResetLastError();

      const bool checked =
         OrderCheck(
            request_record.request,
            broker_check);

      const int terminal_error =
         GetLastError();

      check_result.check_result =
         broker_check;

      check_result.retcode =
         broker_check.retcode;

      check_result.balance_after =
         broker_check.balance;

      check_result.equity_after =
         broker_check.equity;

      check_result.profit_after =
         broker_check.profit;

      check_result.margin_after =
         broker_check.margin;

      check_result.free_margin_after =
         broker_check.margin_free;

      check_result.margin_level_after =
         broker_check.margin_level;

      check_result.comment =
         broker_check.comment;

      // Gate-15 fix: MT5's OrderCheck() reports a successful pre-trade check by RETURNING TRUE with
      // MqlTradeCheckResult.retcode == 0 (no error) -- it does NOT set TRADE_RETCODE_DONE, which is an
      // OrderSend outcome. FTSExecutionRetcodeAccepted() only accepts DONE/PLACED/DONE_PARTIAL, so a
      // perfectly valid check (checked=true, retcode=0) was wrongly rejected as "not accepted", failing
      // execution before OrderSend and blocking every trade. Treat a passed OrderCheck (checked && (
      // retcode==0 || an accepted send-retcode)) as accepted. This does NOT touch OrderSend acceptance
      // (that path still uses FTSExecutionRetcodeAccepted directly), so a genuinely failed send is still
      // rejected.
      check_result.accepted =
         FTSExecutionOrderCheckAccepted(checked,broker_check.retcode);

      check_result.valid =
         true;

      request_record.checked =
         checked;

      if(!checked)
        {
         rejection.reason =
            terminal_error != 0 ?
            FTS_EXECUTION_REJECTION_ORDER_CHECK_FAILED :
            FTSExecutionClassifyRetcode(
               broker_check.retcode);

         if(rejection.reason ==
            FTS_EXECUTION_REJECTION_NONE)
            rejection.reason =
               FTS_EXECUTION_REJECTION_ORDER_CHECK_FAILED;

         rejection.message =
            StringFormat(
               "OrderCheck failed. Retcode=%u (%s), terminal_error=%d, comment=%s",
               broker_check.retcode,
               FTSExecutionRetcodeDescription(
                  broker_check.retcode),
               terminal_error,
               broker_check.comment);

         rejection.observed_value =
            (double)broker_check.retcode;

         rejection.permitted_value =
            (double)TRADE_RETCODE_DONE;

         rejection.broker_retcode =
            broker_check.retcode;

         rejection.terminal_error =
            terminal_error;

         rejection.retryable =
            FTSExecutionReasonIsTransient(
               rejection.reason);

         rejection.hard_veto =
            !rejection.retryable;

         rejection.valid =
            true;

         check_result.error_message =
            rejection.message;

         error_message =
            rejection.message;

         return(false);
        }

      if(!check_result.accepted)
        {
         FTSExecutionBuildRetcodeRejection(
            broker_check.retcode,
            terminal_error,
            broker_check.comment,
            rejection);

         if(!rejection.valid)
           {
            rejection.reason =
               FTS_EXECUTION_REJECTION_ORDER_CHECK_FAILED;

            rejection.message =
               StringFormat(
                  "OrderCheck returned unsupported retcode %u.",
                  broker_check.retcode);

            rejection.observed_value =
               (double)broker_check.retcode;

            rejection.permitted_value =
               (double)TRADE_RETCODE_DONE;

            rejection.broker_retcode =
               broker_check.retcode;

            rejection.terminal_error =
               terminal_error;

            rejection.retryable =
               false;

            rejection.hard_veto =
               true;

            rejection.valid =
               true;
           }

         check_result.error_message =
            rejection.message;

         error_message =
            rejection.message;

         return(false);
        }

      if(!MathIsValidNumber(
            check_result.balance_after) ||
         !MathIsValidNumber(
            check_result.equity_after) ||
         !MathIsValidNumber(
            check_result.margin_after) ||
         !MathIsValidNumber(
            check_result.free_margin_after) ||
         !MathIsValidNumber(
            check_result.margin_level_after))
        {
         rejection.reason =
            FTS_EXECUTION_REJECTION_ORDER_CHECK_FAILED;

         rejection.message =
            "OrderCheck returned non-finite projected account values.";

         rejection.observed_value =
            check_result.free_margin_after;

         rejection.permitted_value =
            0.0;

         rejection.broker_retcode =
            broker_check.retcode;

         rejection.terminal_error =
            terminal_error;

         rejection.retryable =
            false;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         check_result.accepted =
            false;

         check_result.error_message =
            rejection.message;

         error_message =
            rejection.message;

         return(false);
        }

      if(check_result.free_margin_after <
         -FTS_EXECUTION_NUMERIC_EPSILON)
        {
         rejection.reason =
            FTS_EXECUTION_REJECTION_INSUFFICIENT_MARGIN;

         rejection.message =
            StringFormat(
               "OrderCheck projects negative free margin %.2f.",
               check_result.free_margin_after);

         rejection.observed_value =
            check_result.free_margin_after;

         rejection.permitted_value =
            0.0;

         rejection.broker_retcode =
            broker_check.retcode;

         rejection.terminal_error =
            terminal_error;

         rejection.retryable =
            false;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         check_result.accepted =
            false;

         check_result.error_message =
            rejection.message;

         error_message =
            rejection.message;

         return(false);
        }

      request_record.checked =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down checker.                                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Institutional retry-policy controller.                           |
//+------------------------------------------------------------------+
class CFTSExecutionRetryController
  {
private:
   SFTSTradeExecutionConfig m_config;
   bool                     m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionRetryController()
     {
      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize controller.                                          |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSTradeExecutionConfig &configuration,
      string                   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution Retry Controller is already initialized.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_config =
         configuration;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate whether another broker attempt is authorized.          |
   //+------------------------------------------------------------------+
   bool Evaluate(
      const uint                  broker_retcode,
      const int                   terminal_error,
      const uint                  attempts_completed,
      const ulong                 elapsed_microseconds,
      SFTSExecutionRetryDecision &retry_decision,
      string                     &error_message)
     {
      retry_decision.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Retry Controller is not initialized.";

         retry_decision.error_message =
            error_message;

         return(false);
        }

      if(attempts_completed == 0)
        {
         error_message =
            "Retry evaluation requires at least one completed attempt.";

         retry_decision.error_message =
            error_message;

         return(false);
        }

      ENUM_FTS_EXECUTION_REJECTION_REASON reason =
         FTSExecutionClassifyRetcode(
            broker_retcode);

      if(reason ==
            FTS_EXECUTION_REJECTION_NONE &&
         terminal_error != 0)
        {
         reason =
            FTS_EXECUTION_REJECTION_ORDER_SEND_FAILED;
        }

      if(reason ==
         FTS_EXECUTION_REJECTION_NONE)
        {
         error_message =
            "Retry evaluation cannot process an accepted broker result.";

         retry_decision.error_message =
            error_message;

         return(false);
        }

      const uint retries_used =
         attempts_completed > 0 ?
         attempts_completed-
         1 :
         0;

      const bool attempt_limit_reached =
         retries_used >=
         m_config.maximum_retries;

      const ulong timeout_microseconds =
         (ulong)m_config.execution_timeout_milliseconds*
         1000;

      const bool timeout_reached =
         elapsed_microseconds >=
         timeout_microseconds;

      const bool transient_failure =
         FTSExecutionReasonIsTransient(
            reason);

      const bool policy_permits_retry =
         FTSExecutionRetryPolicyPermits(
            m_config.retry_policy,
            reason);

      uint retries_remaining =
         0;

      if(retries_used <
         m_config.maximum_retries)
        {
         retries_remaining =
            m_config.maximum_retries-
            retries_used;
        }

      const bool should_retry =
         transient_failure &&
         policy_permits_retry &&
         !attempt_limit_reached &&
         !timeout_reached;

      retry_decision.reason =
         reason;

      retry_decision.attempts_completed =
         attempts_completed;

      retry_decision.retries_used =
         retries_used;

      retry_decision.retries_remaining =
         attempt_limit_reached ?
         0 :
         retries_remaining;

      retry_decision.delay_milliseconds =
         should_retry ?
         m_config.retry_delay_milliseconds :
         0;

      retry_decision.elapsed_microseconds =
         elapsed_microseconds;

      retry_decision.transient_failure =
         transient_failure;

      retry_decision.policy_permits_retry =
         policy_permits_retry;

      retry_decision.attempt_limit_reached =
         attempt_limit_reached;

      retry_decision.timeout_reached =
         timeout_reached;

      retry_decision.should_retry =
         should_retry;

      retry_decision.explanation =
         StringFormat(
            "reason=%s retcode=%u terminal_error=%d attempts=%u "
            "retries_used=%u retries_remaining=%u transient=%s "
            "policy_permits=%s attempt_limit=%s timeout=%s retry=%s delay_ms=%u",
            FTSExecutionRejectionReasonToString(
               reason),
            broker_retcode,
            terminal_error,
            attempts_completed,
            retries_used,
            retry_decision.retries_remaining,
            transient_failure ?
               "true" :
               "false",
            policy_permits_retry ?
               "true" :
               "false",
            attempt_limit_reached ?
               "true" :
               "false",
            timeout_reached ?
               "true" :
               "false",
            should_retry ?
               "true" :
               "false",
            retry_decision.delay_milliseconds);

      retry_decision.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateExecutionRetryDecision(
            retry_decision,
            validation_error))
        {
         retry_decision.valid =
            false;

         retry_decision.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down controller.                                           |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Complete broker-result interpreter.                              |
//+------------------------------------------------------------------+
class CFTSExecutionResultInterpreter
  {
private:
   string                    m_symbol;
   SFTSTradeExecutionConfig  m_config;

   ulong                     m_next_execution_id;

   bool                      m_initialized;

   //+------------------------------------------------------------------+
   //| Resolve position ticket where broker result omits one.          |
   //+------------------------------------------------------------------+
   ulong ResolvePositionTicket(
      SFTSExecutionRequestRecord &request_record,
      MqlTradeResult             &broker_result)
     {
      if(request_record.request.position > 0)
         return(
            request_record.request.position);

      if(broker_result.deal > 0 &&
         HistoryDealSelect(
            broker_result.deal))
        {
         const ulong position_id =
            (ulong)HistoryDealGetInteger(
               broker_result.deal,
               DEAL_POSITION_ID);

         if(position_id > 0)
            return(position_id);
        }

      if(broker_result.order > 0 &&
         PositionSelectByTicket(
            broker_result.order))
         return(
            broker_result.order);

      return(0);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionResultInterpreter()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_next_execution_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize interpreter.                                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string               symbol,
      SFTSTradeExecutionConfig  &configuration,
      string                    &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution Result Interpreter is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Execution Result Interpreter symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_next_execution_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Interpret one final broker response.                            |
   //+------------------------------------------------------------------+
   bool Interpret(
      SFTSExecutionRequestRecord &request_record,
      MqlTradeResult             &broker_result,
      const int                   terminal_error,
      const uint                  attempts,
      const ulong                 elapsed_microseconds,
      SFTSExecutionResult        &execution_result,
      string                     &error_message)
     {
      execution_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Result Interpreter is not initialized.";

         execution_result.error_message =
            error_message;

         return(false);
        }

      string request_error =
         "";

      if(!FTSValidateExecutionRequestRecord(
            request_record,
            request_error))
        {
         error_message =
            StringFormat(
               "Execution result request record is invalid: %s",
               request_error);

         execution_result.error_message =
            error_message;

         return(false);
        }

      if(request_record.request.symbol !=
         m_symbol)
        {
         error_message =
            "Execution result request symbol does not match interpreter symbol.";

         execution_result.error_message =
            error_message;

         return(false);
        }

      if(attempts == 0)
        {
         error_message =
            "Execution result requires at least one broker attempt.";

         execution_result.error_message =
            error_message;

         return(false);
        }

      if(m_next_execution_id == 0)
        {
         error_message =
            "Execution result identifier overflow.";

         execution_result.error_message =
            error_message;

         return(false);
        }

      const datetime completion_time =
         FTSExecutionSafeCurrentTime();

      if(completion_time <= 0)
        {
         error_message =
            "Unable to resolve execution completion time.";

         execution_result.error_message =
            error_message;

         return(false);
        }

      const uint retcode =
         broker_result.retcode;

      const bool full_fill =
         FTSExecutionRetcodeIsFullFill(
            retcode) &&
         request_record.request.action ==
            TRADE_ACTION_DEAL;

      const bool partial_fill =
         FTSExecutionRetcodeIsPartialFill(
            retcode);

      const bool pending_placed =
         FTSExecutionRetcodeIsPendingPlacement(
            retcode) &&
         request_record.request.action ==
            TRADE_ACTION_PENDING;

      const bool accepted =
         FTSExecutionRetcodeAccepted(
            retcode);

      const bool successful =
         full_fill ||
         partial_fill ||
         pending_placed;

      ENUM_FTS_EXECUTION_STATE state =
         FTS_EXECUTION_STATE_FAILED;

      ENUM_FTS_EXECUTION_OUTCOME outcome =
         FTS_EXECUTION_OUTCOME_FAILED;

      if(full_fill)
        {
         state =
            FTS_EXECUTION_STATE_FILLED;

         outcome =
            FTS_EXECUTION_OUTCOME_FILLED;
        }
      else
      if(partial_fill)
        {
         state =
            FTS_EXECUTION_STATE_PARTIALLY_FILLED;

         outcome =
            FTS_EXECUTION_OUTCOME_PARTIAL_FILL;
        }
      else
      if(pending_placed)
        {
         state =
            FTS_EXECUTION_STATE_PENDING;

         outcome =
            FTS_EXECUTION_OUTCOME_PENDING_PLACED;
        }
      else
      if(!accepted)
        {
         const ENUM_FTS_EXECUTION_REJECTION_REASON reason =
            FTSExecutionClassifyRetcode(
               retcode);

         state =
            FTSExecutionReasonIsTransient(
               reason) ?
            FTS_EXECUTION_STATE_FAILED :
            FTS_EXECUTION_STATE_REJECTED;

         outcome =
            FTSExecutionReasonIsTransient(
               reason) ?
            FTS_EXECUTION_OUTCOME_FAILED :
            FTS_EXECUTION_OUTCOME_REJECTED;
        }

      const ENUM_FTS_EXECUTION_REJECTION_REASON failure_reason =
         successful ?
         FTS_EXECUTION_REJECTION_NONE :
         FTSExecutionClassifyRetcode(
            retcode);

      double executed_volume =
         broker_result.volume;

      if(!MathIsValidNumber(
            executed_volume) ||
         executed_volume < 0.0)
         executed_volume =
            0.0;

      if(full_fill &&
         executed_volume <= 0.0)
        {
         executed_volume =
            request_record.normalized_volume;
        }

      if(partial_fill &&
         (executed_volume <= 0.0 ||
          executed_volume >=
             request_record.normalized_volume-
             FTS_EXECUTION_NUMERIC_EPSILON))
        {
         error_message =
            "Partial-fill response does not contain a valid partial volume.";

         execution_result.error_message =
            error_message;

         return(false);
        }

      if(executed_volume >
         request_record.normalized_volume+
         FTS_EXECUTION_NUMERIC_EPSILON)
        {
         error_message =
            "Broker-reported executed volume exceeds requested Risk-approved volume.";

         execution_result.error_message =
            error_message;

         return(false);
        }

      double executed_price =
         broker_result.price;

      if(successful &&
         (!MathIsValidNumber(
             executed_price) ||
          executed_price <= 0.0))
        {
         if(pending_placed)
            executed_price =
               request_record.normalized_price;
         else
           {
            error_message =
               "Successful execution response contains no valid execution price.";

            execution_result.error_message =
               error_message;

            return(false);
           }
        }

      double slippage_points =
         0.0;

      double point =
         0.0;

      SymbolInfoDouble(
         m_symbol,
         SYMBOL_POINT,
         point);

      if(successful &&
         executed_price > 0.0 &&
         point > 0.0)
        {
         slippage_points =
            (executed_price-
             request_record.normalized_price)/
            point;
        }

      execution_result.execution_id =
         m_next_execution_id;

      m_next_execution_id++;

      execution_result.intent_id =
         request_record.intent_id;

      execution_result.candidate_id =
         request_record.candidate_id;

      execution_result.risk_decision_id =
         request_record.risk_decision_id;

      execution_result.state =
         state;

      execution_result.outcome =
         outcome;

      execution_result.failure_reason =
         failure_reason;

      execution_result.broker_result =
         broker_result;

      execution_result.order_ticket =
         broker_result.order;

      execution_result.deal_ticket =
         broker_result.deal;

      execution_result.position_ticket =
         successful ?
         ResolvePositionTicket(
            request_record,
            broker_result) :
         0;

      execution_result.broker_retcode =
         retcode;

      execution_result.terminal_error =
         terminal_error;

      execution_result.requested_volume =
         request_record.normalized_volume;

      execution_result.executed_volume =
         executed_volume;

      execution_result.requested_price =
         request_record.normalized_price;

      execution_result.executed_price =
         executed_price;

      execution_result.slippage_points =
         slippage_points;

      execution_result.attempts =
         attempts;

      execution_result.elapsed_microseconds =
         elapsed_microseconds;

      execution_result.request_time =
         request_record.build_time;

      execution_result.completion_time =
         completion_time;

      execution_result.broker_accepted =
         accepted;

      execution_result.filled =
         full_fill;

      execution_result.partially_filled =
         partial_fill;

      execution_result.pending_placed =
         pending_placed;

      execution_result.retry_exhausted =
         false;

      execution_result.successful =
         successful;

      execution_result.broker_comment =
         broker_result.comment;

      execution_result.summary =
         StringFormat(
            "execution_id=%I64u intent_id=%I64u candidate_id=%I64u "
            "risk_decision_id=%I64u state=%s outcome=%s retcode=%u "
            "retcode_text=%s order=%I64u deal=%I64u position=%I64u "
            "requested_volume=%.8f executed_volume=%.8f "
            "requested_price=%.10f executed_price=%.10f "
            "slippage_points=%.2f attempts=%u elapsed_us=%I64u "
            "accepted=%s successful=%s",
            execution_result.execution_id,
            execution_result.intent_id,
            execution_result.candidate_id,
            execution_result.risk_decision_id,
            FTSExecutionStateToString(
               execution_result.state),
            FTSExecutionOutcomeToString(
               execution_result.outcome),
            execution_result.broker_retcode,
            FTSExecutionRetcodeDescription(
               execution_result.broker_retcode),
            execution_result.order_ticket,
            execution_result.deal_ticket,
            execution_result.position_ticket,
            execution_result.requested_volume,
            execution_result.executed_volume,
            execution_result.requested_price,
            execution_result.executed_price,
            execution_result.slippage_points,
            execution_result.attempts,
            execution_result.elapsed_microseconds,
            execution_result.broker_accepted ?
               "true" :
               "false",
            execution_result.successful ?
               "true" :
               "false");

      if(!successful)
        {
         execution_result.error_message =
            StringFormat(
               "Execution failed: %s. Broker comment: %s",
               FTSExecutionRejectionReasonToString(
                  failure_reason),
               broker_result.comment);
        }

      execution_result.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateExecutionResult(
            execution_result,
            validation_error))
        {
         execution_result.valid =
            false;

         execution_result.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down interpreter.                                          |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_next_execution_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return next execution identifier.                               |
   //+------------------------------------------------------------------+
   ulong NextExecutionId()
     {
      return(m_next_execution_id);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Map a project rejection reason to a representative MT5 retcode.  |
//| Used only to construct a final analytical broker-style result.   |
//+------------------------------------------------------------------+
uint FTSExecutionRepresentativeRetcode(
   const ENUM_FTS_EXECUTION_REJECTION_REASON reason)
  {
   switch(reason)
     {
      case FTS_EXECUTION_REJECTION_REQUOTE:
         return(TRADE_RETCODE_REQUOTE);

      case FTS_EXECUTION_REJECTION_PRICE_CHANGED:
         return(TRADE_RETCODE_PRICE_CHANGED);

      case FTS_EXECUTION_REJECTION_NO_CONNECTION:
         return(TRADE_RETCODE_CONNECTION);

      case FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY:
         return(TRADE_RETCODE_LOCKED);

      case FTS_EXECUTION_REJECTION_INSUFFICIENT_MARGIN:
         return(TRADE_RETCODE_NO_MONEY);

      case FTS_EXECUTION_REJECTION_INVALID_VOLUME:
      case FTS_EXECUTION_REJECTION_VOLUME_BELOW_MINIMUM:
      case FTS_EXECUTION_REJECTION_VOLUME_ABOVE_MAXIMUM:
      case FTS_EXECUTION_REJECTION_VOLUME_STEP_INVALID:
      case FTS_EXECUTION_REJECTION_VOLUME_NOT_NORMALIZED:
         return(TRADE_RETCODE_INVALID_VOLUME);

      case FTS_EXECUTION_REJECTION_INVALID_ENTRY_PRICE:
      case FTS_EXECUTION_REJECTION_PRICE_NOT_NORMALIZED:
         return(TRADE_RETCODE_INVALID_PRICE);

      case FTS_EXECUTION_REJECTION_INVALID_STOP_LOSS:
      case FTS_EXECUTION_REJECTION_INVALID_TAKE_PROFIT:
      case FTS_EXECUTION_REJECTION_STOP_TOO_CLOSE:
      case FTS_EXECUTION_REJECTION_INVALID_STOPS:
         return(TRADE_RETCODE_INVALID_STOPS);

      case FTS_EXECUTION_REJECTION_UNSUPPORTED_FILL_MODE:
         return(TRADE_RETCODE_INVALID_FILL);

      case FTS_EXECUTION_REJECTION_UNSUPPORTED_ORDER_TYPE:
         return(TRADE_RETCODE_INVALID_ORDER);

      case FTS_EXECUTION_REJECTION_TERMINAL_TRADING_DISABLED:
      case FTS_EXECUTION_REJECTION_ACCOUNT_TRADING_DISABLED:
         return(TRADE_RETCODE_TRADE_DISABLED);

      case FTS_EXECUTION_REJECTION_SYMBOL_TRADING_DISABLED:
         return(TRADE_RETCODE_LIMIT_POSITIONS);

      case FTS_EXECUTION_REJECTION_MARKET_CLOSED:
         return(TRADE_RETCODE_MARKET_CLOSED);

      case FTS_EXECUTION_REJECTION_TIMEOUT:
      case FTS_EXECUTION_REJECTION_RETRY_EXHAUSTED:
         return(TRADE_RETCODE_TIMEOUT);

      case FTS_EXECUTION_REJECTION_ORDER_CHECK_FAILED:
      case FTS_EXECUTION_REJECTION_ORDER_SEND_FAILED:
      case FTS_EXECUTION_REJECTION_INVALID_REQUEST:
      case FTS_EXECUTION_REJECTION_INTERNAL_ERROR:
      default:
         return(TRADE_RETCODE_ERROR);
     }
  }

//+------------------------------------------------------------------+
//| Normalize an empty/undefined trade result into a classifiable one.|
//+------------------------------------------------------------------+
void FTSExecutionNormalizeFailedBrokerResult(
   MqlTradeResult                            &broker_result,
   const int                                  terminal_error,
   const ENUM_FTS_EXECUTION_REJECTION_REASON  fallback_reason,
   const string                               fallback_comment)
  {
   if(broker_result.retcode == 0)
     {
      if(!TerminalInfoInteger(
            TERMINAL_CONNECTED))
        {
         broker_result.retcode =
            TRADE_RETCODE_CONNECTION;
        }
      else
        {
         broker_result.retcode =
            FTSExecutionRepresentativeRetcode(
               fallback_reason);
        }
     }

   if(StringLen(
         broker_result.comment) == 0)
     {
      broker_result.comment =
         StringFormat(
            "%s Terminal error=%d.",
            fallback_comment,
            terminal_error);
     }
  }

//+------------------------------------------------------------------+
//| Build a synthetic final broker result from preflight rejection.  |
//+------------------------------------------------------------------+
void FTSExecutionBuildPreflightBrokerResult(
   SFTSExecutionRejection &rejection,
   MqlTradeResult         &broker_result)
  {
   ZeroMemory(
      broker_result);

   broker_result.retcode =
      rejection.broker_retcode > 0 ?
      rejection.broker_retcode :
      FTSExecutionRepresentativeRetcode(
         rejection.reason);

   broker_result.order =
      0;

   broker_result.deal =
      0;

   broker_result.volume =
      0.0;

   broker_result.price =
      0.0;

   broker_result.bid =
      0.0;

   broker_result.ask =
      0.0;

   broker_result.comment =
      rejection.message;

   broker_result.request_id =
      0;

   broker_result.retcode_external =
      0;
  }

//+------------------------------------------------------------------+
//| Institutional live trade executor.                               |
//+------------------------------------------------------------------+
class CFTSTradeExecutor
  {
private:
   string                    m_symbol;
   SFTSTradeExecutionConfig  m_config;

   bool                      m_initialized;
   bool                      m_executing;

   //+------------------------------------------------------------------+
   //| Return elapsed microseconds without unsigned underflow.          |
   //+------------------------------------------------------------------+
   ulong ElapsedMicroseconds(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         GetMicrosecondCount();

      if(current_microseconds >=
         start_microseconds)
        {
         return(
            current_microseconds-
            start_microseconds);
        }

      return(0);
     }

   //+------------------------------------------------------------------+
   //| Return whether the execution timeout has been reached.          |
   //+------------------------------------------------------------------+
   bool TimeoutReached(
      const ulong elapsed_microseconds)
     {
      const ulong timeout_microseconds =
         (ulong)m_config.execution_timeout_milliseconds*
         1000;

      return(
         elapsed_microseconds >=
         timeout_microseconds);
     }

   //+------------------------------------------------------------------+
   //| Resolve a final rejection when retry authorization ends.        |
   //+------------------------------------------------------------------+
   void FinalizeRetryRejection(
      SFTSExecutionRetryDecision &retry_decision,
      SFTSExecutionRejection     &rejection)
     {
      if(retry_decision.timeout_reached)
        {
         rejection.reason =
            FTS_EXECUTION_REJECTION_TIMEOUT;

         rejection.message =
            "Execution retry cycle reached the configured timeout.";

         rejection.retryable =
            false;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         return;
        }

      if(retry_decision.attempt_limit_reached)
        {
         rejection.reason =
            FTS_EXECUTION_REJECTION_RETRY_EXHAUSTED;

         rejection.message =
            "Execution retry cycle exhausted the configured retry limit.";

         rejection.retryable =
            false;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;
        }
     }

   //+------------------------------------------------------------------+
   //| Interpret a final preflight failure after a request was built.   |
   //+------------------------------------------------------------------+
   bool InterpretPreflightFailure(
      SFTSExecutionRequestRecord   &request_record,
      SFTSExecutionRejection       &rejection,
      const uint                    attempts,
      const ulong                   elapsed_microseconds,
      CFTSExecutionResultInterpreter &result_interpreter,
      SFTSExecutionResult          &execution_result,
      string                       &error_message)
     {
      MqlTradeResult synthetic_result;
      FTSExecutionBuildPreflightBrokerResult(
         rejection,
         synthetic_result);

      const bool interpreted =
         result_interpreter.Interpret(
            request_record,
            synthetic_result,
            rejection.terminal_error,
            attempts,
            elapsed_microseconds,
            execution_result,
            error_message);

      if(interpreted &&
         rejection.reason ==
            FTS_EXECUTION_REJECTION_RETRY_EXHAUSTED)
        {
         execution_result.retry_exhausted =
            true;
        }

      return(interpreted);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeExecutor()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_initialized =
         false;

      m_executing =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize executor.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string               symbol,
      SFTSTradeExecutionConfig  &configuration,
      string                    &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Executor is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Trade Executor symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_executing =
         false;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Execute one Risk-authorized intent through a bounded live loop.  |
   //+------------------------------------------------------------------+
   bool Execute(
      SFTSExecutionIntent                      &intent,
      CFTSBrokerExecutionConstraintsProvider   &constraints_provider,
      CFTSBrokerExecutionValidator             &broker_validator,
      CFTSExecutionFillResolver                &fill_resolver,
      CFTSTradeRequestBuilder                  &request_builder,
      CFTSExecutionOrderChecker                &order_checker,
      CFTSExecutionRetryController             &retry_controller,
      CFTSExecutionResultInterpreter           &result_interpreter,
      SFTSBrokerExecutionConstraints           &final_constraints,
      SFTSExecutionRequestRecord               &final_request,
      SFTSExecutionCheckResult                 &final_check,
      SFTSExecutionRetryDecision               &final_retry,
      SFTSExecutionRejection                   &final_rejection,
      SFTSExecutionResult                      &final_result,
      string                                   &error_message)
     {
      final_constraints.Reset();
      final_request.Reset();
      final_check.Reset();
      final_retry.Reset();
      final_rejection.Reset();
      final_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Executor is not initialized.";

         return(false);
        }

      if(m_executing)
        {
         error_message =
            "Trade Executor is already processing another execution.";

         return(false);
        }

      string intent_error =
         "";

      if(!FTSValidateExecutionIntent(
            intent,
            intent_error))
        {
         error_message =
            StringFormat(
               "Trade Executor received invalid execution intent: %s",
               intent_error);

         return(false);
        }

      if(intent.symbol !=
         m_symbol)
        {
         error_message =
            "Trade Executor symbol does not match execution intent symbol.";

         return(false);
        }

      if(!constraints_provider.IsInitialized() ||
         !broker_validator.IsInitialized() ||
         !fill_resolver.IsInitialized() ||
         !request_builder.IsInitialized() ||
         !order_checker.IsInitialized() ||
         !retry_controller.IsInitialized() ||
         !result_interpreter.IsInitialized())
        {
         error_message =
            "One or more Trade Executor dependencies are not initialized.";

         return(false);
        }

      m_executing =
         true;

      const ulong start_microseconds =
         GetMicrosecondCount();

      uint completed_send_attempts =
         0;

      uint retry_evaluation_attempts =
         0;

      bool request_has_been_built =
         false;

      while(true)
        {
         const ulong elapsed_before_attempt =
            ElapsedMicroseconds(
               start_microseconds);

         if(TimeoutReached(
               elapsed_before_attempt))
           {
            final_rejection.Reset();

            final_rejection.reason =
               FTS_EXECUTION_REJECTION_TIMEOUT;

            final_rejection.message =
               "Execution timed out before another broker attempt could begin.";

            final_rejection.observed_value =
               (double)elapsed_before_attempt;

            final_rejection.permitted_value =
               (double)m_config.execution_timeout_milliseconds*
               1000.0;

            final_rejection.retryable =
               false;

            final_rejection.hard_veto =
               true;

            final_rejection.valid =
               true;

            error_message =
               final_rejection.message;

            if(request_has_been_built)
              {
               InterpretPreflightFailure(
                  final_request,
                  final_rejection,
                  completed_send_attempts > 0 ?
                  completed_send_attempts :
                  1,
                  elapsed_before_attempt,
                  result_interpreter,
                  final_result,
                  error_message);
              }

            m_executing =
               false;

            return(false);
           }

         // -----------------------------------------------------------
         // Refresh broker constraints before every execution attempt.
         // -----------------------------------------------------------
         SFTSBrokerExecutionConstraints constraints;
         constraints.Reset();

         string stage_error =
            "";

         if(!constraints_provider.Capture(
               constraints,
               stage_error))
           {
            final_constraints =
               constraints;

            final_rejection.Reset();

            final_rejection.reason =
               !TerminalInfoInteger(
                  TERMINAL_CONNECTED) ?
               FTS_EXECUTION_REJECTION_NO_CONNECTION :
               FTS_EXECUTION_REJECTION_SYMBOL_TRADING_DISABLED;

            final_rejection.message =
               stage_error;

            final_rejection.observed_value =
               0.0;

            final_rejection.permitted_value =
               1.0;

            final_rejection.terminal_error =
               GetLastError();

            final_rejection.retryable =
               final_rejection.reason ==
               FTS_EXECUTION_REJECTION_NO_CONNECTION;

            final_rejection.hard_veto =
               !final_rejection.retryable;

            final_rejection.valid =
               true;

            retry_evaluation_attempts++;

            const uint representative_retcode =
               FTSExecutionRepresentativeRetcode(
                  final_rejection.reason);

            const ulong elapsed =
               ElapsedMicroseconds(
                  start_microseconds);

            if(final_rejection.retryable &&
               retry_controller.Evaluate(
                  representative_retcode,
                  final_rejection.terminal_error,
                  retry_evaluation_attempts,
                  elapsed,
                  final_retry,
                  stage_error) &&
               final_retry.should_retry)
              {
               if(final_retry.delay_milliseconds > 0)
                  Sleep(
                     final_retry.delay_milliseconds);

               continue;
              }

            if(final_retry.valid)
               FinalizeRetryRejection(
                  final_retry,
                  final_rejection);

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         final_constraints =
            constraints;

         // -----------------------------------------------------------
         // Refresh current Bid and Ask before validation and building.
         // -----------------------------------------------------------
         MqlTick tick;
         ZeroMemory(
            tick);

         ResetLastError();

         if(!SymbolInfoTick(
               m_symbol,
               tick))
           {
            const int terminal_error =
               GetLastError();

            final_rejection.Reset();

            final_rejection.reason =
               !TerminalInfoInteger(
                  TERMINAL_CONNECTED) ?
               FTS_EXECUTION_REJECTION_NO_CONNECTION :
               FTS_EXECUTION_REJECTION_PRICE_CHANGED;

            final_rejection.message =
               StringFormat(
                  "Unable to refresh execution tick for %s. Error=%d.",
                  m_symbol,
                  terminal_error);

            final_rejection.observed_value =
               0.0;

            final_rejection.permitted_value =
               1.0;

            final_rejection.terminal_error =
               terminal_error;

            final_rejection.retryable =
               true;

            final_rejection.hard_veto =
               false;

            final_rejection.valid =
               true;

            retry_evaluation_attempts++;

            const uint representative_retcode =
               FTSExecutionRepresentativeRetcode(
                  final_rejection.reason);

            const ulong elapsed =
               ElapsedMicroseconds(
                  start_microseconds);

            if(retry_controller.Evaluate(
                  representative_retcode,
                  terminal_error,
                  retry_evaluation_attempts,
                  elapsed,
                  final_retry,
                  stage_error) &&
               final_retry.should_retry)
              {
               if(final_retry.delay_milliseconds > 0)
                  Sleep(
                     final_retry.delay_milliseconds);

               continue;
              }

            if(final_retry.valid)
               FinalizeRetryRejection(
                  final_retry,
                  final_rejection);

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         // -----------------------------------------------------------
         // Revalidate against current broker state and refreshed price.
         // -----------------------------------------------------------
         SFTSExecutionRejection validation_rejection;
         validation_rejection.Reset();

         if(!broker_validator.Validate(
               intent,
               constraints,
               tick,
               validation_rejection,
               stage_error))
           {
            final_rejection =
               validation_rejection;

            retry_evaluation_attempts++;

            const uint representative_retcode =
               final_rejection.broker_retcode > 0 ?
               final_rejection.broker_retcode :
               FTSExecutionRepresentativeRetcode(
                  final_rejection.reason);

            const ulong elapsed =
               ElapsedMicroseconds(
                  start_microseconds);

            if(final_rejection.retryable &&
               retry_controller.Evaluate(
                  representative_retcode,
                  final_rejection.terminal_error,
                  retry_evaluation_attempts,
                  elapsed,
                  final_retry,
                  stage_error) &&
               final_retry.should_retry)
              {
               if(final_retry.delay_milliseconds > 0)
                  Sleep(
                     final_retry.delay_milliseconds);

               continue;
              }

            if(final_retry.valid)
               FinalizeRetryRejection(
                  final_retry,
                  final_rejection);

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         // -----------------------------------------------------------
         // Resolve filling mode from the latest broker constraints.
         // -----------------------------------------------------------
         ENUM_ORDER_TYPE_FILLING filling_type =
            ORDER_FILLING_FOK;

         if(!fill_resolver.Resolve(
               constraints,
               intent.submission_type,
               filling_type,
               stage_error))
           {
            final_rejection.Reset();

            final_rejection.reason =
               FTS_EXECUTION_REJECTION_UNSUPPORTED_FILL_MODE;

            final_rejection.message =
               stage_error;

            final_rejection.observed_value =
               (double)constraints.filling_mode;

            final_rejection.permitted_value =
               0.0;

            final_rejection.retryable =
               false;

            final_rejection.hard_veto =
               true;

            final_rejection.valid =
               true;

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         // -----------------------------------------------------------
         // Rebuild request from immutable Risk-authorized intent.
         // -----------------------------------------------------------
         SFTSExecutionRequestRecord request_record;
         request_record.Reset();

         if(!request_builder.Build(
               intent,
               constraints,
               tick,
               filling_type,
               request_record,
               stage_error))
           {
            final_rejection.Reset();

            final_rejection.reason =
               FTS_EXECUTION_REJECTION_INVALID_REQUEST;

            final_rejection.message =
               stage_error;

            final_rejection.observed_value =
               0.0;

            final_rejection.permitted_value =
               1.0;

            final_rejection.retryable =
               false;

            final_rejection.hard_veto =
               true;

            final_rejection.valid =
               true;

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         final_request =
            request_record;

         request_has_been_built =
            true;

         // -----------------------------------------------------------
         // Run OrderCheck immediately before transmission.
         // -----------------------------------------------------------
         SFTSExecutionCheckResult check_result;
         check_result.Reset();

         SFTSExecutionRejection check_rejection;
         check_rejection.Reset();

         if(!order_checker.Check(
               request_record,
               check_result,
               check_rejection,
               stage_error))
           {
            final_request =
               request_record;

            final_check =
               check_result;

            final_rejection =
               check_rejection;

            retry_evaluation_attempts++;

            const uint representative_retcode =
               final_rejection.broker_retcode > 0 ?
               final_rejection.broker_retcode :
               FTSExecutionRepresentativeRetcode(
                  final_rejection.reason);

            const ulong elapsed =
               ElapsedMicroseconds(
                  start_microseconds);

            if(final_rejection.retryable &&
               retry_controller.Evaluate(
                  representative_retcode,
                  final_rejection.terminal_error,
                  retry_evaluation_attempts,
                  elapsed,
                  final_retry,
                  stage_error) &&
               final_retry.should_retry)
              {
               if(final_retry.delay_milliseconds > 0)
                  Sleep(
                     final_retry.delay_milliseconds);

               continue;
              }

            if(final_retry.valid)
               FinalizeRetryRejection(
                  final_retry,
                  final_rejection);

            error_message =
               final_rejection.message;

            InterpretPreflightFailure(
               final_request,
               final_rejection,
               completed_send_attempts > 0 ?
               completed_send_attempts :
               1,
               elapsed,
               result_interpreter,
               final_result,
               stage_error);

            m_executing =
               false;

            return(false);
           }

         final_request =
            request_record;

         final_check =
            check_result;

         // -----------------------------------------------------------
         // Send the request to the trade server.
         // -----------------------------------------------------------
         MqlTradeResult broker_result;
         ZeroMemory(
            broker_result);

         ResetLastError();

         completed_send_attempts++;

         const bool send_returned_true =
            OrderSend(
               request_record.request,
               broker_result);

         const int terminal_error =
            GetLastError();

         const ulong elapsed_after_send =
            ElapsedMicroseconds(
               start_microseconds);

         if(!send_returned_true ||
            !FTSExecutionRetcodeAccepted(
               broker_result.retcode))
           {
            ENUM_FTS_EXECUTION_REJECTION_REASON fallback_reason =
               FTSExecutionClassifyRetcode(
                  broker_result.retcode);

            if(fallback_reason ==
               FTS_EXECUTION_REJECTION_NONE)
              {
               fallback_reason =
                  !TerminalInfoInteger(
                     TERMINAL_CONNECTED) ?
                  FTS_EXECUTION_REJECTION_NO_CONNECTION :
                  FTS_EXECUTION_REJECTION_ORDER_SEND_FAILED;
              }

            FTSExecutionNormalizeFailedBrokerResult(
               broker_result,
               terminal_error,
               fallback_reason,
               "OrderSend failed.");

            FTSExecutionBuildRetcodeRejection(
               broker_result.retcode,
               terminal_error,
               broker_result.comment,
               final_rejection);

            if(!final_rejection.valid)
              {
               final_rejection.reason =
                  fallback_reason;

               final_rejection.message =
                  broker_result.comment;

               final_rejection.broker_retcode =
                  broker_result.retcode;

               final_rejection.terminal_error =
                  terminal_error;

               final_rejection.retryable =
                  FTSExecutionReasonIsTransient(
                     fallback_reason);

               final_rejection.hard_veto =
                  !final_rejection.retryable;

               final_rejection.valid =
                  true;
              }

            if(retry_controller.Evaluate(
                  broker_result.retcode,
                  terminal_error,
                  completed_send_attempts,
                  elapsed_after_send,
                  final_retry,
                  stage_error) &&
               final_retry.should_retry)
              {
               if(final_retry.delay_milliseconds > 0)
                  Sleep(
                     final_retry.delay_milliseconds);

               continue;
              }

            if(final_retry.valid)
               FinalizeRetryRejection(
                  final_retry,
                  final_rejection);

            string interpretation_error =
               "";

            const bool interpreted =
               result_interpreter.Interpret(
                  request_record,
                  broker_result,
                  terminal_error,
                  completed_send_attempts,
                  elapsed_after_send,
                  final_result,
                  interpretation_error);

            if(interpreted &&
               final_retry.valid &&
               final_retry.attempt_limit_reached)
              {
               final_result.retry_exhausted =
                  true;
              }

            error_message =
               StringLen(
                  final_rejection.message) > 0 ?
               final_rejection.message :
               interpretation_error;

            m_executing =
               false;

            return(false);
           }

         // -----------------------------------------------------------
         // Accepted broker result: interpret full, partial, or pending.
         // -----------------------------------------------------------
         string interpretation_error =
            "";

         if(!result_interpreter.Interpret(
               request_record,
               broker_result,
               terminal_error,
               completed_send_attempts,
               elapsed_after_send,
               final_result,
               interpretation_error))
           {
            final_rejection.Reset();

            final_rejection.reason =
               FTS_EXECUTION_REJECTION_INTERNAL_ERROR;

            final_rejection.message =
               StringFormat(
                  "Broker accepted the request but result interpretation failed: %s",
                  interpretation_error);

            final_rejection.observed_value =
               (double)broker_result.retcode;

            final_rejection.permitted_value =
               (double)TRADE_RETCODE_DONE;

            final_rejection.broker_retcode =
               broker_result.retcode;

            final_rejection.terminal_error =
               terminal_error;

            final_rejection.retryable =
               false;

            final_rejection.hard_veto =
               true;

            final_rejection.valid =
               true;

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         if(!final_result.successful)
           {
            final_rejection.Reset();

            FTSExecutionBuildRetcodeRejection(
               final_result.broker_retcode,
               final_result.terminal_error,
               final_result.broker_comment,
               final_rejection);

            if(!final_rejection.valid)
              {
               final_rejection.reason =
                  FTS_EXECUTION_REJECTION_ORDER_SEND_FAILED;

               final_rejection.message =
                  "Execution result was not successful after broker acceptance.";

               final_rejection.retryable =
                  false;

               final_rejection.hard_veto =
                  true;

               final_rejection.valid =
                  true;
              }

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         final_rejection.Reset();
         final_retry.Reset();

         m_executing =
            false;

         return(true);
        }

      // Defensive fail-closed fallback for compiler-complete control flow.
      // Normal execution always returns from inside the bounded loop.
      m_executing =
         false;

      error_message =
         "Trade Executor exited its execution loop without a final broker outcome.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Shut down executor.                                             |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(m_executing)
        {
         error_message =
            "Trade Executor cannot shut down during an active execution.";

         return(false);
        }

      m_symbol =
         "";

      m_config.SetDefaults();

      m_initialized =
         false;

      m_executing =
         false;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return whether an execution is currently in progress.           |
   //+------------------------------------------------------------------+
   bool IsExecuting()
     {
      return(m_executing);
     }
  };

//+------------------------------------------------------------------+
//| Return whether one result is a completed broker outcome.         |
//+------------------------------------------------------------------+
bool FTSExecutionResultIsCompleted(
   SFTSExecutionResult &result)
  {
   if(!result.valid)
      return(false);

   return(
      result.state ==
         FTS_EXECUTION_STATE_FILLED ||
      result.state ==
         FTS_EXECUTION_STATE_PARTIALLY_FILLED ||
      result.state ==
         FTS_EXECUTION_STATE_PENDING ||
      result.state ==
         FTS_EXECUTION_STATE_REJECTED ||
      result.state ==
         FTS_EXECUTION_STATE_FAILED ||
      result.state ==
         FTS_EXECUTION_STATE_CANCELLED);
  }

//+------------------------------------------------------------------+
//| Build a readable execution-record audit summary.                 |
//+------------------------------------------------------------------+
string FTSExecutionBuildAuditSummary(
   SFTSExecutionIntent        &intent,
   SFTSExecutionResult        &result,
   const bool                  risk_approval_consumed,
   const bool                  duplicate_execution)
  {
   return(
      StringFormat(
         "intent_id=%I64u candidate_id=%I64u risk_decision_id=%I64u "
         "symbol=%s timeframe=%s state=%s outcome=%s reason=%s "
         "order=%I64u deal=%I64u position=%I64u requested_volume=%.8f "
         "executed_volume=%.8f requested_price=%.10f executed_price=%.10f "
         "attempts=%u latency_us=%I64u successful=%s consumed=%s duplicate=%s",
         intent.intent_id,
         intent.candidate_id,
         intent.risk_decision_id,
         intent.symbol,
         EnumToString(
            intent.timeframe),
         FTSExecutionStateToString(
            result.state),
         FTSExecutionOutcomeToString(
            result.outcome),
         FTSExecutionRejectionReasonToString(
            result.failure_reason),
         result.order_ticket,
         result.deal_ticket,
         result.position_ticket,
         result.requested_volume,
         result.executed_volume,
         result.requested_price,
         result.executed_price,
         result.attempts,
         result.elapsed_microseconds,
         result.successful ?
            "true" :
            "false",
         risk_approval_consumed ?
            "true" :
            "false",
         duplicate_execution ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Build a synthetic valid request record for an analytical failure.|
//+------------------------------------------------------------------+
bool FTSExecutionBuildFailureRequestRecord(
   SFTSExecutionIntent        &intent,
   SFTSTradeExecutionConfig   &configuration,
   SFTSExecutionRequestRecord &request_record,
   string                     &error_message)
  {
   request_record.Reset();

   error_message =
      "";

   string intent_error =
      "";

   if(!FTSValidateExecutionIntent(
         intent,
         intent_error))
     {
      error_message =
         StringFormat(
            "Cannot construct failure request from invalid intent: %s",
            intent_error);

      return(false);
     }

   ENUM_ORDER_TYPE order_type =
      ORDER_TYPE_BUY;

   string order_type_error =
      "";

   if(!FTSExecutionResolveOrderType(
         intent.direction,
         intent.submission_type,
         order_type,
         order_type_error))
     {
      error_message =
         order_type_error;

      return(false);
     }

   const datetime build_time =
      FTSExecutionSafeCurrentTime();

   if(build_time <= 0)
     {
      error_message =
         "Unable to resolve failure-request build time.";

      return(false);
     }

   MqlTradeRequest request;
   ZeroMemory(
      request);

   request.action =
      intent.submission_type ==
         FTS_EXECUTION_SUBMISSION_MARKET ?
      TRADE_ACTION_DEAL :
      TRADE_ACTION_PENDING;

   request.magic =
      configuration.magic_number;

   request.symbol =
      intent.symbol;

   request.volume =
      intent.approved_volume;

   request.price =
      intent.requested_entry_price;

   request.stoplimit =
      0.0;

   request.sl =
      intent.stop_loss_price;

   request.tp =
      intent.take_profit_price;

   request.deviation =
      configuration.maximum_deviation_points;

   request.type =
      order_type;

   request.type_filling =
      intent.submission_type ==
         FTS_EXECUTION_SUBMISSION_MARKET ?
      ORDER_FILLING_FOK :
      ORDER_FILLING_RETURN;

   request.type_time =
      ORDER_TIME_GTC;

   request.expiration =
      0;

   request.comment =
      FTSExecutionBuildComment(
         configuration.comment_prefix,
         intent.candidate_id,
         intent.risk_decision_id);

   request.order =
      0;

   request.position =
      0;

   request.position_by =
      0;

   request_record.intent_id =
      intent.intent_id;

   request_record.candidate_id =
      intent.candidate_id;

   request_record.risk_decision_id =
      intent.risk_decision_id;

   request_record.request =
      request;

   request_record.order_type =
      order_type;

   request_record.filling_type =
      request.type_filling;

   request_record.time_type =
      ORDER_TIME_GTC;

   request_record.normalized_volume =
      intent.approved_volume;

   request_record.normalized_price =
      intent.requested_entry_price;

   request_record.normalized_stop_loss =
      intent.stop_loss_price;

   request_record.normalized_take_profit =
      intent.take_profit_price;

   request_record.build_time =
      build_time;

   request_record.checked =
      false;

   request_record.comment =
      request.comment;

   request_record.valid =
      true;

   string validation_error =
      "";

   if(!FTSValidateExecutionRequestRecord(
         request_record,
         validation_error))
     {
      request_record.valid =
         false;

      request_record.error_message =
         validation_error;

      error_message =
         validation_error;

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Build a valid rejected/failed execution result.                  |
//+------------------------------------------------------------------+
bool FTSExecutionBuildFailureResult(
   SFTSExecutionIntent                    &intent,
   SFTSExecutionRequestRecord             &request_record,
   const ENUM_FTS_EXECUTION_REJECTION_REASON reason,
   const string                            message,
   const bool                              retry_exhausted,
   SFTSExecutionResult                    &execution_result,
   string                                 &error_message)
  {
   execution_result.Reset();

   error_message =
      "";

   if(reason ==
      FTS_EXECUTION_REJECTION_NONE)
     {
      error_message =
         "Failure-result construction requires a rejection reason.";

      return(false);
     }

   const datetime completion_time =
      FTSExecutionSafeCurrentTime();

   if(completion_time <= 0)
     {
      error_message =
         "Unable to resolve failure-result completion time.";

      return(false);
     }

   static ulong synthetic_execution_id =
      1000000000;

   if(synthetic_execution_id == 0)
      synthetic_execution_id =
         1000000000;

   MqlTradeResult broker_result;
   ZeroMemory(
      broker_result);

   broker_result.retcode =
      FTSExecutionRepresentativeRetcode(
         reason);

   broker_result.order =
      0;

   broker_result.deal =
      0;

   broker_result.volume =
      0.0;

   broker_result.price =
      0.0;

   broker_result.bid =
      0.0;

   broker_result.ask =
      0.0;

   broker_result.comment =
      message;

   broker_result.request_id =
      0;

   broker_result.retcode_external =
      0;

   execution_result.execution_id =
      synthetic_execution_id;

   synthetic_execution_id++;

   execution_result.intent_id =
      intent.intent_id;

   execution_result.candidate_id =
      intent.candidate_id;

   execution_result.risk_decision_id =
      intent.risk_decision_id;

   execution_result.state =
      FTSExecutionReasonIsTransient(
         reason) ?
      FTS_EXECUTION_STATE_FAILED :
      FTS_EXECUTION_STATE_REJECTED;

   execution_result.outcome =
      FTSExecutionReasonIsTransient(
         reason) ?
      FTS_EXECUTION_OUTCOME_FAILED :
      FTS_EXECUTION_OUTCOME_REJECTED;

   execution_result.failure_reason =
      reason;

   execution_result.broker_result =
      broker_result;

   execution_result.order_ticket =
      0;

   execution_result.deal_ticket =
      0;

   execution_result.position_ticket =
      0;

   execution_result.broker_retcode =
      broker_result.retcode;

   execution_result.terminal_error =
      GetLastError();

   execution_result.requested_volume =
      request_record.normalized_volume;

   execution_result.executed_volume =
      0.0;

   execution_result.requested_price =
      request_record.normalized_price;

   execution_result.executed_price =
      0.0;

   execution_result.slippage_points =
      0.0;

   execution_result.attempts =
      1;

   execution_result.elapsed_microseconds =
      0;

   execution_result.request_time =
      request_record.build_time;

   execution_result.completion_time =
      completion_time;

   execution_result.broker_accepted =
      false;

   execution_result.filled =
      false;

   execution_result.partially_filled =
      false;

   execution_result.pending_placed =
      false;

   execution_result.retry_exhausted =
      retry_exhausted;

   execution_result.successful =
      false;

   execution_result.broker_comment =
      message;

   execution_result.summary =
      StringFormat(
         "execution_id=%I64u intent_id=%I64u candidate_id=%I64u "
         "risk_decision_id=%I64u state=%s outcome=%s reason=%s "
         "requested_volume=%.8f requested_price=%.10f successful=false",
         execution_result.execution_id,
         execution_result.intent_id,
         execution_result.candidate_id,
         execution_result.risk_decision_id,
         FTSExecutionStateToString(
            execution_result.state),
         FTSExecutionOutcomeToString(
            execution_result.outcome),
         FTSExecutionRejectionReasonToString(
            execution_result.failure_reason),
         execution_result.requested_volume,
         execution_result.requested_price);

   execution_result.error_message =
      message;

   execution_result.valid =
      true;

   string validation_error =
      "";

   if(!FTSValidateExecutionResult(
         execution_result,
         validation_error))
     {
      execution_result.valid =
         false;

      execution_result.error_message =
         validation_error;

      error_message =
         validation_error;

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Duplicate execution guard.                                      |
//+------------------------------------------------------------------+
class CFTSExecutionDuplicateGuard
  {
private:
   bool m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionDuplicateGuard()
     {
      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize guard.                                               |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution Duplicate Guard is already initialized.";

         return(false);
        }

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether history already contains the Risk decision.      |
   //+------------------------------------------------------------------+
   bool ContainsRiskDecision(
      SFTSExecutionRecord &records[],
      const int            record_count,
      const ulong          risk_decision_id)
     {
      if(!m_initialized ||
         risk_decision_id == 0 ||
         record_count <= 0)
         return(false);

      const int available =
         ArraySize(
            records);

      const int count =
         record_count <
         available ?
         record_count :
         available;

      for(int i = 0;
          i < count;
          i++)
        {
         if(!records[i].valid)
            continue;

         if(records[i].intent.risk_decision_id ==
            risk_decision_id)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether Candidate already produced successful execution. |
   //+------------------------------------------------------------------+
   bool ContainsSuccessfulCandidate(
      SFTSExecutionRecord &records[],
      const int            record_count,
      const ulong          candidate_id)
     {
      if(!m_initialized ||
         candidate_id == 0 ||
         record_count <= 0)
         return(false);

      const int available =
         ArraySize(
            records);

      const int count =
         record_count <
         available ?
         record_count :
         available;

      for(int i = 0;
          i < count;
          i++)
        {
         if(!records[i].valid)
            continue;

         if(records[i].intent.candidate_id ==
               candidate_id &&
            records[i].execution_result.successful)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Program 14: return whether history already contains this        |
   //| Position action, identified by managed-position + action ID     |
   //| (Position actions carry no candidate_id/risk_decision_id).      |
   //+------------------------------------------------------------------+
   bool ContainsPositionAction(
      SFTSExecutionPositionActionRecord &records[],
      const int                          record_count,
      const ulong                        managed_position_id,
      const ulong                        position_action_id)
     {
      if(!m_initialized ||
         managed_position_id == 0 ||
         position_action_id == 0 ||
         record_count <= 0)
         return(false);

      const int available =
         ArraySize(
            records);

      const int count =
         record_count <
         available ?
         record_count :
         available;

      for(int i = 0;
          i < count;
          i++)
        {
         if(!records[i].valid)
            continue;

         if(records[i].intent.managed_position_id ==
               managed_position_id &&
            records[i].intent.position_action_id ==
               position_action_id)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Validate intent against execution history.                      |
   //+------------------------------------------------------------------+
   bool Validate(
      SFTSExecutionIntent   &intent,
      SFTSExecutionRecord   &records[],
      const int              record_count,
      SFTSExecutionRejection &rejection,
      string                &error_message)
     {
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Duplicate Guard is not initialized.";

         return(false);
        }

      string intent_error =
         "";

      if(!FTSValidateExecutionIntent(
            intent,
            intent_error))
        {
         error_message =
            StringFormat(
               "Duplicate validation received invalid intent: %s",
               intent_error);

         return(false);
        }

      if(ContainsRiskDecision(
            records,
            record_count,
            intent.risk_decision_id))
        {
         rejection.reason =
            FTS_EXECUTION_REJECTION_DUPLICATE_EXECUTION;

         rejection.message =
            StringFormat(
               "Risk decision %I64u already exists in execution history.",
               intent.risk_decision_id);

         rejection.observed_value =
            (double)intent.risk_decision_id;

         rejection.permitted_value =
            0.0;

         rejection.broker_retcode =
            0;

         rejection.terminal_error =
            0;

         rejection.retryable =
            false;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(ContainsSuccessfulCandidate(
            records,
            record_count,
            intent.candidate_id))
        {
         rejection.reason =
            FTS_EXECUTION_REJECTION_DUPLICATE_EXECUTION;

         rejection.message =
            StringFormat(
               "Candidate %I64u already produced a successful execution.",
               intent.candidate_id);

         rejection.observed_value =
            (double)intent.candidate_id;

         rejection.permitted_value =
            0.0;

         rejection.broker_retcode =
            0;

         rejection.terminal_error =
            0;

         rejection.retryable =
            false;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down guard.                                                |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Persistent in-memory execution history.                          |
//+------------------------------------------------------------------+
class CFTSExecutionHistory
  {
private:
   SFTSExecutionRecord m_records[];

   int                 m_record_count;
   ulong               m_next_record_id;

   bool                m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionHistory()
     {
      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_record_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize history.                                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution History is already initialized.";

         return(false);
        }

      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_record_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append one validated execution record.                          |
   //+------------------------------------------------------------------+
   bool Append(
      SFTSExecutionRecord &record,
      string              &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution History is not initialized.";

         return(false);
        }

      if(m_record_count >=
         FTS_MAX_EXECUTION_RECORDS)
        {
         error_message =
            "Execution History reached its maximum capacity.";

         return(false);
        }

      if(m_next_record_id == 0)
        {
         error_message =
            "Execution History record identifier overflow.";

         return(false);
        }

      record.record_id =
         m_next_record_id;

      record.archive_time =
         FTSExecutionSafeCurrentTime();

      if(record.archive_time <= 0)
        {
         error_message =
            "Unable to resolve execution record archive time.";

         return(false);
        }

      record.audit_summary =
         FTSExecutionBuildAuditSummary(
            record.intent,
            record.execution_result,
            record.risk_approval_consumed,
            record.duplicate_execution);

      record.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateExecutionRecord(
            record,
            validation_error))
        {
         record.valid =
            false;

         record.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      const int new_size =
         m_record_count+
         1;

      if(ArrayResize(
            m_records,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Execution History storage.";

         return(false);
        }

      m_records[m_record_count] =
         record;

      m_record_count =
         new_size;

      m_next_record_id++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Id the next appended record will receive. Used so BuildRecord()  |
   //| can stamp a provisional (non-zero) record_id before its own      |
   //| validation; Append() re-stamps the authoritative id on store.    |
   //+------------------------------------------------------------------+
   ulong PendingRecordId() const
     {
      return(m_next_record_id);
     }

   //+------------------------------------------------------------------+
   //| Return latest execution record.                                 |
   //+------------------------------------------------------------------+
   bool GetLatest(
      SFTSExecutionRecord &record,
      string              &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution History is not initialized.";

         return(false);
        }

      if(m_record_count <= 0)
        {
         error_message =
            "Execution History is empty.";

         return(false);
        }

      record =
         m_records[
            m_record_count-
            1];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find execution by Risk decision ID.                             |
   //+------------------------------------------------------------------+
   bool FindByRiskDecision(
      const ulong          risk_decision_id,
      SFTSExecutionRecord &record,
      string              &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution History is not initialized.";

         return(false);
        }

      if(risk_decision_id == 0)
        {
         error_message =
            "Risk decision identifier cannot be zero.";

         return(false);
        }

      for(int i = m_record_count-
              1;
          i >= 0;
          i--)
        {
         if(!m_records[i].valid)
            continue;

         if(m_records[i].intent.risk_decision_id ==
            risk_decision_id)
           {
            record =
               m_records[i];

            return(true);
           }
        }

      error_message =
         "No execution record matches the requested Risk decision.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Copy complete execution history.                                |
   //+------------------------------------------------------------------+
   bool Copy(
      SFTSExecutionRecord &records[],
      int                 &copied_count,
      string              &error_message)
     {
      ArrayFree(
         records);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution History is not initialized.";

         return(false);
        }

      if(m_record_count <= 0)
         return(true);

      if(ArrayResize(
            records,
            m_record_count) !=
         m_record_count)
        {
         error_message =
            "Unable to allocate copied Execution History.";

         return(false);
        }

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         records[i] =
            m_records[i];
        }

      copied_count =
         m_record_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return internal records for read-only validation.               |
   //+------------------------------------------------------------------+
   int CopyForGuard(
      SFTSExecutionRecord &records[])
     {
      ArrayFree(
         records);

      if(!m_initialized ||
         m_record_count <= 0)
         return(0);

      if(ArrayResize(
            records,
            m_record_count) !=
         m_record_count)
         return(0);

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         records[i] =
            m_records[i];
        }

      return(m_record_count);
     }

   //+------------------------------------------------------------------+
   //| Clear all execution history.                                    |
   //+------------------------------------------------------------------+
   bool Clear(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution History is not initialized.";

         return(false);
        }

      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_record_id =
         1;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down history.                                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_record_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return number of records.                                       |
   //+------------------------------------------------------------------+
   int RecordCount()
     {
      return(m_record_count);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Execution statistics aggregation engine.                         |
//+------------------------------------------------------------------+
class CFTSExecutionStatisticsEngine
  {
private:
   SFTSTradeExecutionStatistics m_statistics;
   bool                         m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionStatisticsEngine()
     {
      m_statistics.Reset();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize statistics engine.                                   |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution Statistics Engine is already initialized.";

         return(false);
        }

      m_statistics.Reset();

      m_statistics.initialization_time =
         FTSExecutionSafeCurrentTime();

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one archived execution record.                         |
   //+------------------------------------------------------------------+
   bool Register(
      SFTSExecutionRecord &record,
      string              &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Statistics Engine is not initialized.";

         return(false);
        }

      string record_error =
         "";

      if(!FTSValidateExecutionRecord(
            record,
            record_error))
        {
         error_message =
            StringFormat(
               "Cannot register invalid execution record: %s",
               record_error);

         return(false);
        }

      SFTSExecutionResult result =
         record.execution_result;

      m_statistics.execution_attempts++;

      m_statistics.completed_executions++;

      m_statistics.last_attempt_time =
         result.request_time;

      if(record.intent.submission_type ==
         FTS_EXECUTION_SUBMISSION_MARKET)
         m_statistics.market_orders++;
      else
         m_statistics.pending_orders++;

      if(record.duplicate_execution)
         m_statistics.duplicate_blocks++;

      if(result.successful)
        {
         m_statistics.successful_executions++;

         m_statistics.last_success_time =
            result.completion_time;

         if(result.filled)
            m_statistics.full_fills++;

         if(result.partially_filled)
            m_statistics.partial_fills++;

         m_statistics.cumulative_filled_volume +=
            result.executed_volume;

         if(result.executed_volume >
            m_statistics.highest_filled_volume)
           {
            m_statistics.highest_filled_volume =
               result.executed_volume;
           }

         const double absolute_slippage =
            MathAbs(
               result.slippage_points);

         m_statistics.cumulative_absolute_slippage_points +=
            absolute_slippage;

         if(absolute_slippage >
            m_statistics.highest_absolute_slippage_points)
           {
            m_statistics.highest_absolute_slippage_points =
               absolute_slippage;
           }
        }
      else
        {
         if(result.state ==
            FTS_EXECUTION_STATE_REJECTED)
            m_statistics.rejected_executions++;
         else
            m_statistics.failed_executions++;

         m_statistics.last_failure_time =
            result.completion_time;

         m_statistics.last_error =
            result.error_message;
        }

      if(result.attempts > 1)
        {
         m_statistics.retries +=
            result.attempts-
            1;
        }

      if(result.retry_exhausted)
         m_statistics.retry_exhaustions++;

      if(result.failure_reason ==
         FTS_EXECUTION_REJECTION_ORDER_CHECK_FAILED)
         m_statistics.order_check_failures++;

      if(result.failure_reason ==
            FTS_EXECUTION_REJECTION_ORDER_SEND_FAILED ||
         result.failure_reason ==
            FTS_EXECUTION_REJECTION_REQUOTE ||
         result.failure_reason ==
            FTS_EXECUTION_REJECTION_PRICE_CHANGED ||
         result.failure_reason ==
            FTS_EXECUTION_REJECTION_NO_CONNECTION ||
         result.failure_reason ==
            FTS_EXECUTION_REJECTION_TRADE_CONTEXT_BUSY ||
         result.failure_reason ==
            FTS_EXECUTION_REJECTION_TIMEOUT)
        {
         if(!result.successful)
            m_statistics.order_send_failures++;
        }

      m_statistics.cumulative_latency_microseconds +=
         result.elapsed_microseconds;

      if(result.elapsed_microseconds >
         m_statistics.highest_latency_microseconds)
        {
         m_statistics.highest_latency_microseconds =
            result.elapsed_microseconds;
        }

      string validation_error =
         "";

      if(!FTSValidateTradeExecutionStatistics(
            m_statistics,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return statistics snapshot.                                     |
   //+------------------------------------------------------------------+
   bool Get(
      SFTSTradeExecutionStatistics &statistics,
      string                       &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Statistics Engine is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset statistics.                                               |
   //+------------------------------------------------------------------+
   bool Reset(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Statistics Engine is not initialized.";

         return(false);
        }

      m_statistics.Reset();

      m_statistics.initialization_time =
         FTSExecutionSafeCurrentTime();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down statistics engine.                                    |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_statistics.Reset();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Complete institutional Trade Execution Engine.                   |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| Program 14 - validate one Position action against broker state   |
//| and live broker exposure. Transplants the validation logic       |
//| already proven correct in Position's own                         |
//| CFTSPositionModificationValidator (including its freeze-level     |
//| check, the exact gap Program 14 Phase 01 found unaddressed here). |
//+------------------------------------------------------------------+
class CFTSExecutionPositionActionValidator
  {
private:
   string                   m_symbol;
   ulong                    m_magic_number;
   SFTSTradeExecutionConfig m_config;
   bool                     m_initialized;

   bool Reject(
      const ENUM_FTS_EXECUTION_REJECTION_REASON reason,
      const string                              message,
      const double                              observed_value,
      const double                              permitted_value,
      SFTSExecutionRejection                    &rejection,
      string                                    &error_message)
     {
      rejection.Reset();

      rejection.reason =
         reason;

      rejection.message =
         message;

      rejection.observed_value =
         observed_value;

      rejection.permitted_value =
         permitted_value;

      rejection.retryable =
         false;

      rejection.hard_veto =
         true;

      rejection.valid =
         true;

      error_message =
         message;

      return(false);
     }

public:
   CFTSExecutionPositionActionValidator()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   bool Initialize(
      const string              symbol,
      const ulong               magic_number,
      SFTSTradeExecutionConfig &configuration,
      string                   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Action Validator is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0 ||
         magic_number == 0)
        {
         error_message =
            "Position Action Validator symbol or magic number is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_magic_number =
         magic_number;

      m_config =
         configuration;

      m_initialized =
         true;

      return(true);
     }

   bool Validate(
      SFTSExecutionPositionActionIntent &intent,
      SFTSBrokerExecutionConstraints    &constraints,
      SFTSExecutionRejection            &rejection,
      string                            &error_message)
     {
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action Validator is not initialized.";

         return(false);
        }

      string intent_error =
         "";

      if(!FTSValidateExecutionPositionActionIntent(
            intent,
            intent_error))
        {
         return(
            Reject(
               FTS_EXECUTION_REJECTION_INVALID_REQUEST,
               StringFormat(
                  "Position action intent is invalid: %s",
                  intent_error),
               0.0,
               0.0,
               rejection,
               error_message));
        }

      string constraints_error =
         "";

      if(!FTSValidateBrokerExecutionConstraints(
            constraints,
            constraints_error))
        {
         return(
            Reject(
               FTS_EXECUTION_REJECTION_INVALID_CONFIGURATION,
               StringFormat(
                  "Broker constraints are invalid: %s",
                  constraints_error),
               0.0,
               0.0,
               rejection,
               error_message));
        }

      if(intent.symbol !=
            constraints.symbol ||
         intent.symbol !=
            m_symbol)
        {
         return(
            Reject(
               FTS_EXECUTION_REJECTION_SYMBOL_MISMATCH,
               "Position action symbol does not match engine or constraints symbol.",
               0.0,
               0.0,
               rejection,
               error_message));
        }

      if(intent.expiration_time > 0 &&
         FTSExecutionSafeCurrentTime() >
            intent.expiration_time)
        {
         return(
            Reject(
               FTS_EXECUTION_REJECTION_TIMEOUT,
               "Position action intent has expired.",
               (double)FTSExecutionSafeCurrentTime(),
               (double)intent.expiration_time,
               rejection,
               error_message));
        }

      if(!PositionSelectByTicket(
            intent.position_ticket))
        {
         return(
            Reject(
               FTS_EXECUTION_REJECTION_POSITION_NOT_FOUND,
               "Managed broker position no longer exists.",
               (double)intent.position_ticket,
               0.0,
               rejection,
               error_message));
        }

      const string broker_symbol =
         PositionGetString(
            POSITION_SYMBOL);

      const ulong broker_magic =
         (ulong)PositionGetInteger(
            POSITION_MAGIC);

      const double broker_volume =
         PositionGetDouble(
            POSITION_VOLUME);

      const double broker_stop_loss =
         PositionGetDouble(
            POSITION_SL);

      const ENUM_POSITION_TYPE broker_type =
         (ENUM_POSITION_TYPE)PositionGetInteger(
            POSITION_TYPE);

      if(broker_symbol !=
         m_symbol)
        {
         return(
            Reject(
               FTS_EXECUTION_REJECTION_SYMBOL_MISMATCH,
               "Selected broker position symbol does not match engine symbol.",
               0.0,
               0.0,
               rejection,
               error_message));
        }

      if(broker_magic !=
         m_magic_number)
        {
         return(
            Reject(
               FTS_EXECUTION_REJECTION_MAGIC_MISMATCH,
               "Selected broker position magic does not match engine magic.",
               (double)broker_magic,
               (double)m_magic_number,
               rejection,
               error_message));
        }

      const bool close_action =
         intent.action_kind ==
         FTS_EXECUTION_POSITION_ACTION_CLOSE;

      if(close_action)
        {
         if(!intent.reduces_exposure)
           {
            return(
               Reject(
                  FTS_EXECUTION_REJECTION_INVALID_VOLUME,
                  "Close action is not marked as exposure reducing.",
                  0.0,
                  1.0,
                  rejection,
                  error_message));
           }

         if(intent.requested_close_volume >
            broker_volume+
            FTS_EXECUTION_NUMERIC_EPSILON)
           {
            return(
               Reject(
                  FTS_EXECUTION_REJECTION_INVALID_VOLUME,
                  "Requested close volume exceeds live broker volume.",
                  intent.requested_close_volume,
                  broker_volume,
                  rejection,
                  error_message));
           }

         return(true);
        }

      const bool buy_position =
         broker_type ==
         POSITION_TYPE_BUY;

      MqlTick tick;
      ZeroMemory(
         tick);

      if((intent.requested_stop_loss > 0.0 ||
          intent.requested_take_profit > 0.0) &&
         !SymbolInfoTick(
            m_symbol,
            tick))
        {
         return(
            Reject(
               FTS_EXECUTION_REJECTION_INVALID_CONFIGURATION,
               "Unable to capture live tick for position action validation.",
               0.0,
               0.0,
               rejection,
               error_message));
        }

      if(intent.requested_stop_loss > 0.0)
        {
         if(!constraints.stop_loss_allowed)
           {
            return(
               Reject(
                  FTS_EXECUTION_REJECTION_INVALID_STOP_LOSS,
                  "Broker does not permit stop-loss orders for this symbol.",
                  0.0,
                  0.0,
                  rejection,
                  error_message));
           }

         if(broker_stop_loss > 0.0)
           {
            const bool improves_protection =
               buy_position ?
               intent.requested_stop_loss >
                  broker_stop_loss+
                  FTS_EXECUTION_NUMERIC_EPSILON :
               intent.requested_stop_loss <
                  broker_stop_loss-
                  FTS_EXECUTION_NUMERIC_EPSILON;

            if(!improves_protection)
              {
               return(
                  Reject(
                     FTS_EXECUTION_REJECTION_INVALID_STOP_LOSS,
                     "Requested stop loss does not improve current protection.",
                     intent.requested_stop_loss,
                     broker_stop_loss,
                     rejection,
                     error_message));
              }
           }

         const double reference_price =
            buy_position ?
            tick.bid :
            tick.ask;

         if(buy_position &&
            intent.requested_stop_loss >=
               reference_price)
           {
            return(
               Reject(
                  FTS_EXECUTION_REJECTION_INVALID_STOP_LOSS,
                  "BUY stop loss must remain below Bid.",
                  intent.requested_stop_loss,
                  reference_price,
                  rejection,
                  error_message));
           }

         if(!buy_position &&
            intent.requested_stop_loss <=
               reference_price)
           {
            return(
               Reject(
                  FTS_EXECUTION_REJECTION_INVALID_STOP_LOSS,
                  "SELL stop loss must remain above Ask.",
                  intent.requested_stop_loss,
                  reference_price,
                  rejection,
                  error_message));
           }

         const double distance_points =
            MathAbs(
               reference_price-
               intent.requested_stop_loss)/
            constraints.point;

         if(m_config.enforce_broker_stop_level &&
            distance_points+
               FTS_EXECUTION_NUMERIC_EPSILON <
            (double)constraints.stops_level_points)
           {
            return(
               Reject(
                  FTS_EXECUTION_REJECTION_STOP_TOO_CLOSE,
                  "Requested stop loss violates broker stop level.",
                  distance_points,
                  (double)constraints.stops_level_points,
                  rejection,
                  error_message));
           }

         if(distance_points+
               FTS_EXECUTION_NUMERIC_EPSILON <
            (double)constraints.freeze_level_points)
           {
            return(
               Reject(
                  FTS_EXECUTION_REJECTION_STOP_TOO_CLOSE,
                  "Requested stop loss violates broker freeze level.",
                  distance_points,
                  (double)constraints.freeze_level_points,
                  rejection,
                  error_message));
           }
        }

      if(intent.requested_take_profit > 0.0)
        {
         if(!constraints.take_profit_allowed)
           {
            return(
               Reject(
                  FTS_EXECUTION_REJECTION_INVALID_TAKE_PROFIT,
                  "Broker does not permit take-profit orders for this symbol.",
                  0.0,
                  0.0,
                  rejection,
                  error_message));
           }

         if(buy_position &&
            intent.requested_take_profit <=
               tick.bid)
           {
            return(
               Reject(
                  FTS_EXECUTION_REJECTION_INVALID_TAKE_PROFIT,
                  "BUY take profit must remain above Bid.",
                  intent.requested_take_profit,
                  tick.bid,
                  rejection,
                  error_message));
           }

         if(!buy_position &&
            intent.requested_take_profit >=
               tick.ask)
           {
            return(
               Reject(
                  FTS_EXECUTION_REJECTION_INVALID_TAKE_PROFIT,
                  "SELL take profit must remain below Ask.",
                  intent.requested_take_profit,
                  tick.ask,
                  rejection,
                  error_message));
           }
        }

      return(true);
     }

   void Shutdown()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Program 14 - build broker-compatible requests for one Position   |
//| action. Transplants the request-shape logic already proven       |
//| correct in Position's own CFTSPositionRequestBuilder.             |
//+------------------------------------------------------------------+
class CFTSExecutionPositionActionRequestBuilder
  {
private:
   string m_symbol;
   ulong  m_magic_number;
   uint   m_close_deviation_points;
   bool   m_initialized;

   ENUM_ORDER_TYPE_FILLING ResolveCloseFillingMode(
      SFTSBrokerExecutionConstraints &constraints)
     {
      if((constraints.filling_mode &
          SYMBOL_FILLING_FOK) ==
         SYMBOL_FILLING_FOK)
         return(ORDER_FILLING_FOK);

      if((constraints.filling_mode &
          SYMBOL_FILLING_IOC) ==
         SYMBOL_FILLING_IOC)
         return(ORDER_FILLING_IOC);

      return(ORDER_FILLING_RETURN);
     }

   string BuildComment(
      SFTSExecutionPositionActionIntent &intent)
     {
      string comment =
         StringFormat(
            "FTS-P14-%I64u-%s",
            intent.position_action_id,
            intent.action_kind ==
               FTS_EXECUTION_POSITION_ACTION_CLOSE ?
               "CLOSE" :
               "MODIFY");

      if(StringLen(
            comment) >
         FTS_MAX_EXECUTION_COMMENT_LENGTH)
        {
         comment =
            StringSubstr(
               comment,
               0,
               FTS_MAX_EXECUTION_COMMENT_LENGTH);
        }

      return(comment);
     }

public:
   CFTSExecutionPositionActionRequestBuilder()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      m_close_deviation_points =
         FTS_DEFAULT_EXECUTION_DEVIATION_POINTS;

      m_initialized =
         false;
     }

   bool Initialize(
      const string symbol,
      const ulong  magic_number,
      const uint   close_deviation_points,
      string      &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Action Request Builder is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0 ||
         magic_number == 0)
        {
         error_message =
            "Position Action Request Builder symbol or magic number is invalid.";

         return(false);
        }

      m_symbol =
         symbol;

      m_magic_number =
         magic_number;

      m_close_deviation_points =
         close_deviation_points;

      m_initialized =
         true;

      return(true);
     }

   bool Build(
      SFTSExecutionPositionActionIntent        &intent,
      SFTSBrokerExecutionConstraints            &constraints,
      SFTSExecutionPositionActionRequestRecord  &request_record,
      string                                    &error_message)
     {
      request_record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action Request Builder is not initialized.";

         return(false);
        }

      if(intent.symbol !=
            constraints.symbol ||
         intent.symbol !=
            m_symbol)
        {
         error_message =
            "Position action request inputs do not share the same symbol.";

         return(false);
        }

      if(!PositionSelectByTicket(
            intent.position_ticket))
        {
         error_message =
            "Managed broker position no longer exists.";

         request_record.error_message =
            error_message;

         return(false);
        }

      const ENUM_POSITION_TYPE broker_type =
         (ENUM_POSITION_TYPE)PositionGetInteger(
            POSITION_TYPE);

      const datetime build_time =
         FTSExecutionSafeCurrentTime();

      if(build_time <= 0)
        {
         error_message =
            "Unable to resolve position action request build time.";

         return(false);
        }

      request_record.intent_id =
         intent.intent_id;

      request_record.managed_position_id =
         intent.managed_position_id;

      request_record.position_action_id =
         intent.position_action_id;

      request_record.build_time =
         build_time;

      request_record.comment =
         BuildComment(
            intent);

      ZeroMemory(
         request_record.request);

      request_record.request.magic =
         m_magic_number;

      request_record.request.symbol =
         m_symbol;

      request_record.request.position =
         intent.position_ticket;

      request_record.request.comment =
         request_record.comment;

      const bool close_action =
         intent.action_kind ==
         FTS_EXECUTION_POSITION_ACTION_CLOSE;

      if(close_action)
        {
         const double normalized_close_volume =
            FTSExecutionNormalizeVolumeDown(
               intent.requested_close_volume,
               constraints.volume_step);

         if(normalized_close_volume <= 0.0)
           {
            error_message =
               "Position close volume normalized to zero.";

            request_record.error_message =
               error_message;

            return(false);
           }

         MqlTick tick;
         ZeroMemory(
            tick);

         if(!SymbolInfoTick(
               m_symbol,
               tick))
           {
            error_message =
               "Unable to capture live tick for position close request.";

            request_record.error_message =
               error_message;

            return(false);
           }

         request_record.request.action =
            TRADE_ACTION_DEAL;

         request_record.request.volume =
            normalized_close_volume;

         request_record.request.deviation =
            m_close_deviation_points;

         request_record.request.type_filling =
            ResolveCloseFillingMode(
               constraints);

         request_record.request.type_time =
            ORDER_TIME_GTC;

         if(broker_type ==
            POSITION_TYPE_BUY)
           {
            request_record.request.type =
               ORDER_TYPE_SELL;

            request_record.request.price =
               tick.bid;
           }
         else
           {
            request_record.request.type =
               ORDER_TYPE_BUY;

            request_record.request.price =
               tick.ask;
           }

         request_record.normalized_close_volume =
            normalized_close_volume;
        }
      else
        {
         double normalized_stop_loss =
            0.0;

         double normalized_take_profit =
            0.0;

         if(intent.requested_stop_loss > 0.0)
           {
            normalized_stop_loss =
               FTSExecutionNormalizePrice(
                  intent.requested_stop_loss,
                  constraints.tick_size,
                  constraints.digits);
           }

         if(intent.requested_take_profit > 0.0)
           {
            normalized_take_profit =
               FTSExecutionNormalizePrice(
                  intent.requested_take_profit,
                  constraints.tick_size,
                  constraints.digits);
           }

         if(normalized_stop_loss <= 0.0 &&
            normalized_take_profit <= 0.0)
           {
            error_message =
               "Position modification contains no normalized SL or TP.";

            request_record.error_message =
               error_message;

            return(false);
           }

         request_record.request.action =
            TRADE_ACTION_SLTP;

         request_record.request.sl =
            normalized_stop_loss;

         request_record.request.tp =
            normalized_take_profit;

         request_record.request.volume =
            0.0;

         request_record.request.price =
            0.0;

         request_record.request.deviation =
            0;

         request_record.request.type =
            broker_type ==
               POSITION_TYPE_BUY ?
               ORDER_TYPE_BUY :
               ORDER_TYPE_SELL;

         request_record.request.type_filling =
            ORDER_FILLING_RETURN;

         request_record.request.type_time =
            ORDER_TIME_GTC;

         request_record.normalized_stop_loss =
            normalized_stop_loss;

         request_record.normalized_take_profit =
            normalized_take_profit;
        }

      request_record.checked =
         false;

      request_record.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateExecutionPositionActionRequestRecord(
            request_record,
            validation_error))
        {
         request_record.valid =
            false;

         request_record.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   void Shutdown()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      m_close_deviation_points =
         FTS_DEFAULT_EXECUTION_DEVIATION_POINTS;

      m_initialized =
         false;
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Program 14 - interpret final broker state after one position     |
//| action. Transplants the interpretation logic already proven      |
//| correct in Position's own CFTSPositionActionResultInterpreter.    |
//+------------------------------------------------------------------+
class CFTSExecutionPositionActionResultInterpreter
  {
private:
   ulong m_next_result_id;
   bool  m_initialized;

public:
   CFTSExecutionPositionActionResultInterpreter()
     {
      m_next_result_id =
         1;

      m_initialized =
         false;
     }

   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Action Result Interpreter is already initialized.";

         return(false);
        }

      m_next_result_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   bool Interpret(
      SFTSExecutionPositionActionIntent        &intent,
      SFTSExecutionPositionActionRequestRecord  &request_record,
      MqlTradeResult                            &broker_result,
      const int                                  terminal_error,
      const uint                                  attempts,
      const ulong                                 elapsed_microseconds,
      const double                                volume_before,
      const double                                stop_loss_before,
      const double                                take_profit_before,
      SFTSExecutionPositionActionResult         &result,
      string                                    &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action Result Interpreter is not initialized.";

         return(false);
        }

      if(attempts == 0)
        {
         error_message =
            "Position action result requires at least one attempt.";

         return(false);
        }

      if(m_next_result_id == 0)
        {
         error_message =
            "Position action result identifier overflow.";

         return(false);
        }

      const datetime completion_time =
         FTSExecutionSafeCurrentTime();

      if(completion_time <= 0)
        {
         error_message =
            "Unable to resolve position action completion time.";

         return(false);
        }

      const bool accepted =
         FTSExecutionRetcodeAccepted(
            broker_result.retcode);

      const bool close_action =
         intent.action_kind ==
         FTS_EXECUTION_POSITION_ACTION_CLOSE;

      double volume_after =
         volume_before;

      double applied_stop_loss =
         stop_loss_before;

      double applied_take_profit =
         take_profit_before;

      const bool broker_position_exists =
         PositionSelectByTicket(
            intent.position_ticket);

      if(broker_position_exists)
        {
         volume_after =
            PositionGetDouble(
               POSITION_VOLUME);

         applied_stop_loss =
            PositionGetDouble(
               POSITION_SL);

         applied_take_profit =
            PositionGetDouble(
               POSITION_TP);
        }
      else
      if(close_action &&
         accepted)
        {
         volume_after =
            0.0;
        }

      double executed_close_volume =
         0.0;

      if(close_action)
        {
         executed_close_volume =
            MathMax(
               0.0,
               volume_before-
               volume_after);
        }

      const bool exposure_reduced =
         close_action &&
         executed_close_volume >
         FTS_EXECUTION_NUMERIC_EPSILON;

      bool protection_improved =
         false;

      if(!close_action &&
         accepted)
        {
         if(intent.requested_stop_loss > 0.0)
           {
            protection_improved =
               MathAbs(
                  applied_stop_loss-
                  stop_loss_before) >
               FTS_EXECUTION_NUMERIC_EPSILON;
           }

         if(intent.requested_take_profit > 0.0)
           {
            protection_improved =
               protection_improved ||
               MathAbs(
                  applied_take_profit-
                  take_profit_before) >
               FTS_EXECUTION_NUMERIC_EPSILON;
           }
        }

      const bool successful =
         accepted &&
         (close_action ?
          exposure_reduced :
          protection_improved);

      result.result_id =
         m_next_result_id;

      m_next_result_id++;

      result.intent_id =
         intent.intent_id;

      result.managed_position_id =
         intent.managed_position_id;

      result.position_ticket =
         intent.position_ticket;

      result.broker_result =
         broker_result;

      result.broker_retcode =
         broker_result.retcode;

      result.terminal_error =
         terminal_error;

      result.requested_close_volume =
         request_record.normalized_close_volume;

      result.executed_close_volume =
         executed_close_volume;

      result.volume_before =
         volume_before;

      result.volume_after =
         volume_after;

      result.requested_stop_loss =
         request_record.normalized_stop_loss;

      result.applied_stop_loss =
         applied_stop_loss;

      result.requested_take_profit =
         request_record.normalized_take_profit;

      result.applied_take_profit =
         applied_take_profit;

      result.attempts =
         attempts;

      result.elapsed_microseconds =
         elapsed_microseconds;

      result.request_time =
         request_record.build_time;

      result.completion_time =
         completion_time;

      result.broker_accepted =
         accepted;

      result.exposure_reduced =
         exposure_reduced;

      result.protection_improved =
         protection_improved;

      result.retry_exhausted =
         false;

      result.successful =
         successful;

      result.broker_comment =
         broker_result.comment;

      if(!successful)
        {
         result.error_message =
            StringFormat(
               "Position action did not satisfy its success criteria. broker_comment=%s",
               broker_result.comment);
        }

      result.summary =
         StringFormat(
            "result_id=%I64u intent_id=%I64u managed_id=%I64u ticket=%I64u "
            "retcode=%u volume_before=%.8f volume_after=%.8f "
            "sl_before=%.10f sl_after=%.10f successful=%s",
            result.result_id,
            result.intent_id,
            result.managed_position_id,
            result.position_ticket,
            result.broker_retcode,
            result.volume_before,
            result.volume_after,
            stop_loss_before,
            result.applied_stop_loss,
            result.successful ?
               "true" :
               "false");

      result.valid =
         true;

      return(true);
     }

   void Shutdown()
     {
      m_next_result_id =
         1;

      m_initialized =
         false;
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Program 14 - bounded live executor for one Position action. This |
//| is the second OrderCheck()/OrderSend() call site inside           |
//| Execution/FTS_TradeExecutionEngine.mqh -- Position's own former   |
//| call sites are removed in Phase 05, leaving every broker mutation |
//| in the repository routed through this file, satisfying this      |
//| program's own "sole broker-call authority" requirement.           |
//+------------------------------------------------------------------+
class CFTSExecutionPositionActionExecutor
  {
private:
   SFTSTradeExecutionConfig m_config;

   bool                     m_initialized;
   bool                     m_executing;

   ulong ElapsedMicroseconds(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         GetMicrosecondCount();

      if(current_microseconds >=
         start_microseconds)
        {
         return(
            current_microseconds-
            start_microseconds);
        }

      return(0);
     }

public:
   CFTSExecutionPositionActionExecutor()
     {
      m_config.SetDefaults();

      m_initialized =
         false;

      m_executing =
         false;
     }

   bool Initialize(
      SFTSTradeExecutionConfig &configuration,
      string                   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Action Executor is already initialized.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_config =
         configuration;

      m_initialized =
         true;

      m_executing =
         false;

      return(true);
     }

   bool Execute(
      SFTSExecutionPositionActionIntent            &intent,
      CFTSBrokerExecutionConstraintsProvider       &constraints_provider,
      CFTSExecutionPositionActionValidator         &validator,
      CFTSExecutionPositionActionRequestBuilder    &request_builder,
      CFTSExecutionRetryController                 &retry_controller,
      CFTSExecutionPositionActionResultInterpreter &result_interpreter,
      SFTSBrokerExecutionConstraints               &final_constraints,
      SFTSExecutionPositionActionRequestRecord     &final_request,
      SFTSExecutionPositionActionCheckResult       &final_check,
      SFTSExecutionRetryDecision                   &final_retry,
      SFTSExecutionRejection                       &final_rejection,
      SFTSExecutionPositionActionResult            &final_result,
      string                                       &error_message)
     {
      final_constraints.Reset();
      final_request.Reset();
      final_check.Reset();
      final_retry.Reset();
      final_rejection.Reset();
      final_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action Executor is not initialized.";

         return(false);
        }

      if(m_executing)
        {
         error_message =
            "Position Action Executor is already processing another action.";

         return(false);
        }

      m_executing =
         true;

      const ulong start_microseconds =
         GetMicrosecondCount();

      double volume_before =
         0.0;

      double stop_loss_before =
         0.0;

      double take_profit_before =
         0.0;

      if(PositionSelectByTicket(
            intent.position_ticket))
        {
         volume_before =
            PositionGetDouble(
               POSITION_VOLUME);

         stop_loss_before =
            PositionGetDouble(
               POSITION_SL);

         take_profit_before =
            PositionGetDouble(
               POSITION_TP);
        }

      uint attempts =
         0;

      while(true)
        {
         SFTSBrokerExecutionConstraints constraints;
         constraints.Reset();

         string stage_error =
            "";

         if(!constraints_provider.Capture(
               constraints,
               stage_error))
           {
            final_rejection.reason =
               FTS_EXECUTION_REJECTION_INVALID_CONFIGURATION;

            final_rejection.message =
               stage_error;

            final_rejection.retryable =
               false;

            final_rejection.hard_veto =
               true;

            final_rejection.valid =
               true;

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         final_constraints =
            constraints;

         SFTSExecutionRejection validation_rejection;
         validation_rejection.Reset();

         if(!validator.Validate(
               intent,
               constraints,
               validation_rejection,
               stage_error))
           {
            final_rejection =
               validation_rejection;

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         SFTSExecutionPositionActionRequestRecord request_record;
         request_record.Reset();

         if(!request_builder.Build(
               intent,
               constraints,
               request_record,
               stage_error))
           {
            final_rejection.reason =
               FTS_EXECUTION_REJECTION_INVALID_REQUEST;

            final_rejection.message =
               stage_error;

            final_rejection.retryable =
               false;

            final_rejection.hard_veto =
               true;

            final_rejection.valid =
               true;

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         final_request =
            request_record;

         MqlTradeCheckResult broker_check;
         ZeroMemory(
            broker_check);

         ResetLastError();

         const bool checked =
            OrderCheck(
               request_record.request,
               broker_check);

         const int check_terminal_error =
            GetLastError();

         SFTSExecutionPositionActionCheckResult check_result;
         check_result.Reset();

         check_result.intent_id =
            intent.intent_id;

         check_result.position_ticket =
            intent.position_ticket;

         check_result.check_result =
            broker_check;

         check_result.retcode =
            broker_check.retcode;

         check_result.terminal_error =
            check_terminal_error;

         check_result.check_time =
            FTSExecutionSafeCurrentTime();

         check_result.checked =
            checked;

         check_result.accepted =
            FTSExecutionOrderCheckAccepted(checked,broker_check.retcode);

         check_result.comment =
            broker_check.comment;

         check_result.valid =
            true;

         final_check =
            check_result;

         if(!checked ||
            !check_result.accepted)
           {
            attempts++;

            const ulong elapsed =
               ElapsedMicroseconds(
                  start_microseconds);

            ENUM_FTS_EXECUTION_REJECTION_REASON reason =
               broker_check.retcode > 0 ?
               FTSExecutionClassifyRetcode(
                  broker_check.retcode) :
               FTS_EXECUTION_REJECTION_ORDER_CHECK_FAILED;

            if(reason ==
               FTS_EXECUTION_REJECTION_NONE)
              {
               reason =
                  FTS_EXECUTION_REJECTION_ORDER_CHECK_FAILED;
              }

            final_rejection.reason =
               reason;

            final_rejection.message =
               StringFormat(
                  "Position action OrderCheck failed. retcode=%u, terminal_error=%d, comment=%s",
                  broker_check.retcode,
                  check_terminal_error,
                  broker_check.comment);

            final_rejection.broker_retcode =
               broker_check.retcode;

            final_rejection.terminal_error =
               check_terminal_error;

            final_rejection.retryable =
               FTSExecutionReasonIsTransient(
                  reason);

            final_rejection.hard_veto =
               !final_rejection.retryable;

            final_rejection.valid =
               true;

            if(final_rejection.retryable)
              {
               string retry_error =
                  "";

               if(retry_controller.Evaluate(
                     broker_check.retcode,
                     check_terminal_error,
                     attempts,
                     elapsed,
                     final_retry,
                     retry_error) &&
                  final_retry.should_retry)
                 {
                  if(final_retry.delay_milliseconds > 0)
                    {
                     Sleep(
                        final_retry.delay_milliseconds);
                    }

                  continue;
                 }
              }

            if(final_retry.valid &&
               final_retry.attempt_limit_reached)
              {
               final_rejection.reason =
                  FTS_EXECUTION_REJECTION_RETRY_EXHAUSTED;

               final_rejection.message =
                  "Position action retry limit was exhausted.";

               final_rejection.retryable =
                  false;

               final_rejection.hard_veto =
                  true;
              }

            if(final_retry.valid &&
               final_retry.timeout_reached)
              {
               final_rejection.reason =
                  FTS_EXECUTION_REJECTION_TIMEOUT;

               final_rejection.message =
                  "Position action retry timeout was reached.";

               final_rejection.retryable =
                  false;

               final_rejection.hard_veto =
                  true;
              }

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         MqlTradeResult broker_result;
         ZeroMemory(
            broker_result);

         ResetLastError();

         attempts++;

         const bool send_returned_true =
            OrderSend(
               request_record.request,
               broker_result);

         const int send_terminal_error =
            GetLastError();

         const ulong elapsed_after_send =
            ElapsedMicroseconds(
               start_microseconds);

         if(!send_returned_true ||
            !FTSExecutionRetcodeAccepted(
               broker_result.retcode))
           {
            if(broker_result.retcode == 0)
              {
               broker_result.retcode =
                  !TerminalInfoInteger(
                     TERMINAL_CONNECTED) ?
                  TRADE_RETCODE_CONNECTION :
                  TRADE_RETCODE_ERROR;
              }

            if(StringLen(
                  broker_result.comment) == 0)
              {
               broker_result.comment =
                  StringFormat(
                     "Position action OrderSend failed. terminal_error=%d.",
                     send_terminal_error);
              }

            final_rejection.reason =
               FTSExecutionClassifyRetcode(
                  broker_result.retcode);

            final_rejection.message =
               StringFormat(
                  "Position action broker failure. retcode=%u, terminal_error=%d, comment=%s",
                  broker_result.retcode,
                  send_terminal_error,
                  broker_result.comment);

            final_rejection.broker_retcode =
               broker_result.retcode;

            final_rejection.terminal_error =
               send_terminal_error;

            final_rejection.retryable =
               FTSExecutionReasonIsTransient(
                  final_rejection.reason);

            final_rejection.hard_veto =
               !final_rejection.retryable;

            final_rejection.valid =
               true;

            if(final_rejection.retryable)
              {
               string retry_error =
                  "";

               if(retry_controller.Evaluate(
                     broker_result.retcode,
                     send_terminal_error,
                     attempts,
                     elapsed_after_send,
                     final_retry,
                     retry_error) &&
                  final_retry.should_retry)
                 {
                  if(final_retry.delay_milliseconds > 0)
                    {
                     Sleep(
                        final_retry.delay_milliseconds);
                    }

                  continue;
                 }
              }

            if(final_retry.valid &&
               final_retry.attempt_limit_reached)
              {
               final_rejection.reason =
                  FTS_EXECUTION_REJECTION_RETRY_EXHAUSTED;

               final_rejection.message =
                  "Position action retry limit was exhausted.";

               final_rejection.retryable =
                  false;

               final_rejection.hard_veto =
                  true;
              }

            if(final_retry.valid &&
               final_retry.timeout_reached)
              {
               final_rejection.reason =
                  FTS_EXECUTION_REJECTION_TIMEOUT;

               final_rejection.message =
                  "Position action retry timeout was reached.";

               final_rejection.retryable =
                  false;

               final_rejection.hard_veto =
                  true;
              }

            string interpretation_error =
               "";

            result_interpreter.Interpret(
               intent,
               request_record,
               broker_result,
               send_terminal_error,
               attempts,
               elapsed_after_send,
               volume_before,
               stop_loss_before,
               take_profit_before,
               final_result,
               interpretation_error);

            if(final_result.valid &&
               final_retry.valid &&
               final_retry.attempt_limit_reached)
              {
               final_result.retry_exhausted =
                  true;
              }

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         string interpretation_error =
            "";

         if(!result_interpreter.Interpret(
               intent,
               request_record,
               broker_result,
               send_terminal_error,
               attempts,
               elapsed_after_send,
               volume_before,
               stop_loss_before,
               take_profit_before,
               final_result,
               interpretation_error))
           {
            final_rejection.reason =
               FTS_EXECUTION_REJECTION_INTERNAL_ERROR;

            final_rejection.message =
               StringFormat(
                  "Broker accepted position action, but result interpretation failed: %s",
                  interpretation_error);

            final_rejection.broker_retcode =
               broker_result.retcode;

            final_rejection.terminal_error =
               send_terminal_error;

            final_rejection.retryable =
               false;

            final_rejection.hard_veto =
               true;

            final_rejection.valid =
               true;

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         if(!final_result.successful)
           {
            final_rejection.reason =
               FTS_EXECUTION_REJECTION_INTERNAL_ERROR;

            final_rejection.message =
               final_result.error_message;

            final_rejection.broker_retcode =
               final_result.broker_retcode;

            final_rejection.terminal_error =
               final_result.terminal_error;

            final_rejection.retryable =
               false;

            final_rejection.hard_veto =
               true;

            final_rejection.valid =
               true;

            error_message =
               final_rejection.message;

            m_executing =
               false;

            return(false);
           }

         final_retry.Reset();
         final_rejection.Reset();

         m_executing =
            false;

         return(true);
        }

      // Defensive fail-closed fallback for compiler control-flow analysis.
      m_executing =
         false;

      error_message =
         "Position Action Executor exited without a final broker outcome.";

      return(false);
     }

   bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(m_executing)
        {
         error_message =
            "Position Action Executor cannot shut down during an active execution.";

         return(false);
        }

      m_config.SetDefaults();

      m_initialized =
         false;

      m_executing =
         false;

      return(true);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool IsExecuting()
     {
      return(m_executing);
     }
  };

//+------------------------------------------------------------------+
//| Program 14 - persistent in-memory Position action history.       |
//+------------------------------------------------------------------+
class CFTSExecutionPositionActionHistory
  {
private:
   SFTSExecutionPositionActionRecord m_records[];

   int                                m_record_count;
   ulong                              m_next_record_id;

   bool                               m_initialized;

public:
   CFTSExecutionPositionActionHistory()
     {
      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_record_id =
         1;

      m_initialized =
         false;
     }

   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Action History is already initialized.";

         return(false);
        }

      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_record_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   bool Append(
      SFTSExecutionPositionActionRecord &record,
      string                            &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action History is not initialized.";

         return(false);
        }

      if(m_record_count >=
         FTS_MAX_EXECUTION_POSITION_ACTION_RECORDS)
        {
         error_message =
            "Position Action History reached its maximum capacity.";

         return(false);
        }

      if(m_next_record_id == 0)
        {
         error_message =
            "Position Action History record identifier overflow.";

         return(false);
        }

      record.record_id =
         m_next_record_id;

      record.archive_time =
         FTSExecutionSafeCurrentTime();

      if(record.archive_time <= 0)
        {
         error_message =
            "Unable to resolve position action record archive time.";

         return(false);
        }

      record.audit_summary =
         StringFormat(
            "record_id=%I64u managed_id=%I64u action_id=%I64u ticket=%I64u "
            "successful=%s retcode=%u",
            record.record_id,
            record.intent.managed_position_id,
            record.intent.position_action_id,
            record.intent.position_ticket,
            record.execution_result.successful ?
               "true" :
               "false",
            record.execution_result.broker_retcode);

      record.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateExecutionPositionActionRecord(
            record,
            validation_error))
        {
         record.valid =
            false;

         record.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      const int new_size =
         m_record_count+
         1;

      if(ArrayResize(
            m_records,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Position Action History storage.";

         return(false);
        }

      m_records[m_record_count] =
         record;

      m_record_count =
         new_size;

      m_next_record_id++;

      return(true);
     }

   bool Copy(
      SFTSExecutionPositionActionRecord &records[],
      int                               &copied_count,
      string                            &error_message)
     {
      ArrayFree(
         records);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action History is not initialized.";

         return(false);
        }

      if(m_record_count <= 0)
         return(true);

      if(ArrayResize(
            records,
            m_record_count) !=
         m_record_count)
        {
         error_message =
            "Unable to allocate copied Position Action History.";

         return(false);
        }

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         records[i] =
            m_records[i];
        }

      copied_count =
         m_record_count;

      return(true);
     }

   int CopyForGuard(
      SFTSExecutionPositionActionRecord &records[])
     {
      ArrayFree(
         records);

      if(!m_initialized ||
         m_record_count <= 0)
         return(0);

      if(ArrayResize(
            records,
            m_record_count) !=
         m_record_count)
         return(0);

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         records[i] =
            m_records[i];
        }

      return(m_record_count);
     }

   bool GetLatest(
      SFTSExecutionPositionActionRecord &record,
      string                            &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action History is not initialized.";

         return(false);
        }

      if(m_record_count <= 0)
        {
         error_message =
            "Position Action History is empty.";

         return(false);
        }

      record =
         m_records[m_record_count-
            1];

      return(true);
     }

   int RecordCount()
     {
      return(m_record_count);
     }

   void Shutdown()
     {
      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_record_id =
         1;

      m_initialized =
         false;
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

class CFTSTradeExecutionEngine
  {
private:
   string                                     m_symbol;
   ENUM_TIMEFRAMES                            m_timeframe;

   SFTSTradeExecutionConfig                   m_config;

   ENUM_FTS_EXECUTION_ENGINE_STATE            m_state;

   CFTSBrokerExecutionConstraintsProvider     m_constraints_provider;
   CFTSExecutionIntentAdapter                 m_intent_adapter;
   CFTSExecutionFillResolver                  m_fill_resolver;
   CFTSBrokerExecutionValidator               m_broker_validator;
   CFTSTradeRequestBuilder                    m_request_builder;
   CFTSExecutionOrderChecker                  m_order_checker;
   CFTSExecutionRetryController               m_retry_controller;
   CFTSExecutionResultInterpreter             m_result_interpreter;
   CFTSTradeExecutor                          m_executor;

   // PGM-26 Phase 02 (F-002): durable send-outbox.
   CFTSExecutionOutboxStore                   m_outbox;
   ulong                                      m_outbox_active_record_id;

   bool EnsureOutbox(string &error_message)
     {
      if(m_outbox.IsConfigured())
         return(true);
      SFTSExecutionOutboxConfig outbox_config;
      outbox_config.SetDefaults();
      return(m_outbox.Configure(outbox_config,error_message));
     }

   CFTSExecutionDuplicateGuard                m_duplicate_guard;
   CFTSExecutionHistory                       m_history;
   CFTSExecutionStatisticsEngine              m_statistics_engine;

   // Program 14 - Position Management action contract components.
   CFTSExecutionPositionActionValidator          m_position_action_validator;
   CFTSExecutionPositionActionRequestBuilder     m_position_action_request_builder;
   CFTSExecutionPositionActionResultInterpreter  m_position_action_result_interpreter;
   CFTSExecutionPositionActionExecutor           m_position_action_executor;
   CFTSExecutionPositionActionHistory            m_position_action_history;

   // Amendment 40: pending-order cancellation duplicate guard -- tickets already resolved
   // (cancelled, or found already gone) this run, so a repeated CancelPendingOrder() call for the
   // same ticket is a safe no-op instead of a redundant broker request.
   ulong                                          m_cancel_history_tickets[];

   ulong                                      m_execution_cycle;

   datetime                                   m_initialization_time;

   bool                                       m_configured;
   bool                                       m_initialized;
   bool                                       m_running;

   string                                     m_last_error;

   //+------------------------------------------------------------------+
   //| Set engine failure state.                                        |
   //+------------------------------------------------------------------+
   void SetFailure(
      const string error_message)
     {
      m_last_error =
         error_message;

      m_state =
         FTS_EXECUTION_ENGINE_FAILED;
     }

   //+------------------------------------------------------------------+
   //| Record a resolved cancellation ticket in the duplicate guard.   |
   //+------------------------------------------------------------------+
   void AppendCancelHistory(
      const ulong ticket)
     {
      const int size =
         ArraySize(
            m_cancel_history_tickets);

      ArrayResize(
         m_cancel_history_tickets,
         size + 1);

      m_cancel_history_tickets[size] =
         ticket;
     }

   //+------------------------------------------------------------------+
   //| Build one complete execution record.                            |
   //+------------------------------------------------------------------+
   bool BuildRecord(
      SFTSExecutionIntent        &intent,
      SFTSExecutionRequestRecord &request_record,
      SFTSExecutionCheckResult   &check_result,
      SFTSExecutionResult        &result,
      const bool                  risk_approval_consumed,
      const bool                  duplicate_execution,
      SFTSExecutionRecord        &record,
      string                     &error_message)
     {
      record.Reset();

      error_message =
         "";

      record.intent =
         intent;

      record.request_record =
         request_record;

      record.check_result =
         check_result;

      record.execution_result =
         result;

      record.risk_approval_consumed =
         risk_approval_consumed;

      record.duplicate_execution =
         duplicate_execution;

      record.archive_time =
         FTSExecutionSafeCurrentTime();

      record.audit_summary =
         FTSExecutionBuildAuditSummary(
            intent,
            result,
            risk_approval_consumed,
            duplicate_execution);

      record.valid =
         true;

      // Gate-14 fix: FTSValidateExecutionRecord() requires record_id != 0, but the
      // authoritative record_id is only assigned by CFTSExecutionHistory::Append() at store
      // time (record.record_id=m_next_record_id). BuildRecord()'s own validation therefore
      // always failed with "Execution record identifier is invalid", so the engine could
      // never produce a valid audit record and no order ever reached OrderSend. Stamp the
      // pending history id here so this pre-store validation passes; Append() re-stamps the
      // authoritative id (and increments the counter) when the record is actually persisted.
      record.record_id =
         m_history.PendingRecordId();

      string validation_error =
         "";

      if(!FTSValidateExecutionRecord(
            record,
            validation_error))
        {
         record.valid =
            false;

         record.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build and archive one analytical rejection record.              |
   //+------------------------------------------------------------------+
   bool ArchiveRejection(
      SFTSExecutionIntent                     &intent,
      const ENUM_FTS_EXECUTION_REJECTION_REASON reason,
      const string                              message,
      const bool                                duplicate_execution,
      SFTSExecutionRecord                     &record,
      string                                  &error_message)
     {
      error_message =
         "";

      SFTSExecutionRequestRecord request_record;
      request_record.Reset();

      if(!FTSExecutionBuildFailureRequestRecord(
            intent,
            m_config,
            request_record,
            error_message))
         return(false);

      SFTSExecutionResult result;
      result.Reset();

      if(!FTSExecutionBuildFailureResult(
            intent,
            request_record,
            reason,
            message,
            reason ==
               FTS_EXECUTION_REJECTION_RETRY_EXHAUSTED,
            result,
            error_message))
         return(false);

      SFTSExecutionCheckResult check_result;
      check_result.Reset();

      check_result.retcode =
         result.broker_retcode;

      check_result.accepted =
         false;

      check_result.valid =
         true;

      check_result.comment =
         message;

      check_result.error_message =
         message;

      if(!BuildRecord(
            intent,
            request_record,
            check_result,
            result,
            false,
            duplicate_execution,
            record,
            error_message))
         return(false);

      if(!m_history.Append(
            record,
            error_message))
         return(false);

      if(!m_statistics_engine.Register(
            record,
            error_message))
         return(false);

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeExecutionEngine()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_state =
         FTS_EXECUTION_ENGINE_UNINITIALIZED;

      m_execution_cycle =
         0;

      m_initialization_time =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Configure engine.                                               |
   //+------------------------------------------------------------------+
   bool Configure(
      const string               symbol,
      const ENUM_TIMEFRAMES      timeframe,
      SFTSTradeExecutionConfig  &configuration,
      string                    &error_message)
     {
      error_message =
         "";

      if(m_initialized ||
         m_running)
        {
         error_message =
            "Trade Execution Engine cannot be configured while initialized or running.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Trade Execution Engine symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Trade Execution Engine timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_state =
         FTS_EXECUTION_ENGINE_CONFIGURED;

      m_configured =
         true;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize all Execution Engine components.                     |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(!m_configured)
        {
         error_message =
            "Trade Execution Engine must be configured before initialization.";

         return(false);
        }

      if(m_initialized)
        {
         error_message =
            "Trade Execution Engine is already initialized.";

         return(false);
        }

      m_state =
         FTS_EXECUTION_ENGINE_INITIALIZING;

      if(!m_constraints_provider.Initialize(
            m_symbol,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_intent_adapter.Initialize(
            m_symbol,
            m_timeframe,
            m_config,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_fill_resolver.Initialize(
            m_config,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_broker_validator.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_request_builder.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_order_checker.Initialize(
            m_config,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_retry_controller.Initialize(
            m_config,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_result_interpreter.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_executor.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_duplicate_guard.Initialize(
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_history.Initialize(
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_statistics_engine.Initialize(
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      // Program 14 - Position Management action contract components.
      if(!m_position_action_validator.Initialize(
            m_symbol,
            m_config.magic_number,
            m_config,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_position_action_request_builder.Initialize(
            m_symbol,
            m_config.magic_number,
            m_config.maximum_deviation_points,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_position_action_result_interpreter.Initialize(
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_position_action_executor.Initialize(
            m_config,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_position_action_history.Initialize(
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      m_execution_cycle =
         0;

      m_initialization_time =
         FTSExecutionSafeCurrentTime();

      m_initialized =
         true;

      m_running =
         false;

      m_state =
         FTS_EXECUTION_ENGINE_INITIALIZED;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start execution engine.                                         |
   //+------------------------------------------------------------------+
   bool Start(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Execution Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Trade Execution Engine is already running.";

         return(false);
        }

      if(m_state ==
         FTS_EXECUTION_ENGINE_FAILED)
        {
         error_message =
            "Failed Trade Execution Engine cannot be started.";

         return(false);
        }

      m_running =
         true;

      m_state =
         FTS_EXECUTION_ENGINE_RUNNING;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Read-only discovery for the single standing pending contract. |
   //+------------------------------------------------------------------+
   bool FindStandingPendingOrder(const string symbol,const ENUM_TIMEFRAMES timeframe,
                                 ulong &ticket,string &error_message)
     {
      ticket=0; error_message="";
      if(!m_initialized) { error_message="Execution is not initialized for pending-order discovery."; return(false); }
      if(symbol!=m_symbol || timeframe!=m_timeframe)
        { error_message="Pending admission context does not match Execution."; return(false); }
      for(int i=OrdersTotal()-1;i>=0;i--)
        {
         const ulong selected=OrderGetTicket(i);
         if(selected==0) { error_message="Pending-order inventory changed during admission; retry after reconciliation."; return(false); }
         if(OrderGetString(ORDER_SYMBOL)!=m_symbol ||
            (ulong)OrderGetInteger(ORDER_MAGIC)!=m_config.magic_number) continue;
         const ENUM_ORDER_TYPE kind=(ENUM_ORDER_TYPE)OrderGetInteger(ORDER_TYPE);
         if(kind==ORDER_TYPE_BUY_LIMIT || kind==ORDER_TYPE_SELL_LIMIT ||
            kind==ORDER_TYPE_BUY_STOP || kind==ORDER_TYPE_SELL_STOP ||
            kind==ORDER_TYPE_BUY_STOP_LIMIT || kind==ORDER_TYPE_SELL_STOP_LIMIT)
           { ticket=selected; return(true); }
        }
      return(true);
     }

   // Retired mutable Candidate/Risk execution compatibility route.
   bool ExecuteCandidate(
      SFTSEntryCandidate  &candidate,
      SFTSRiskEngineDecision    &risk_decision,
      SFTSExecutionRecord &execution_record,
      string              &error_message)
     {
      execution_record.Reset();
      error_message=
         "Legacy Candidate/Risk execution is retired. "
         "Use ExecuteAuthorizedIntent() with immutable Broker Intent "
         "and active Execution Authorization.";
      m_last_error=error_message;
      return(false);
     }

   //+------------------------------------------------------------------+
   //| Execute one immutable broker intent under ownership authority. |
   //+------------------------------------------------------------------+
   bool ExecuteAuthorizedIntent(
      SFTSExecutionIntent        &intent,
      SFTSExecutionAuthorization &authorization,
      SFTSExecutionRecord        &execution_record,
      string                     &error_message)
     {
      execution_record.Reset();
      error_message="";

      if(!m_initialized || !m_running ||
         m_state!=FTS_EXECUTION_ENGINE_RUNNING)
        {
         error_message="Trade Execution Engine is not operational.";
         return(false);
        }

      if(m_executor.IsExecuting())
        {
         error_message="Trade Execution Engine is already processing another request.";
         return(false);
        }

      string authorization_error="";
      if(!authorization.ValidateForIntent(intent,authorization_error))
        {
         error_message=authorization_error;
         m_last_error=error_message;
         return(false);
        }

      string intent_error="";
      if(!FTSValidateExecutionIntent(intent,intent_error))
        {
         error_message=StringFormat("Authorized broker intent is invalid: %s",intent_error);
         m_last_error=error_message;
         return(false);
        }

      if(intent.symbol!=m_symbol || intent.timeframe!=m_timeframe)
        {
         error_message="Authorized broker intent does not match the configured execution context.";
         m_last_error=error_message;
         return(false);
        }

      const datetime now=FTSExecutionSafeCurrentTime();
      if(intent.expiration_time>0 && now>intent.expiration_time)
        {
         error_message="Authorized broker intent has expired.";
         m_last_error=error_message;
         return(false);
        }

      m_execution_cycle++;

      SFTSExecutionRecord guard_records[];

      const int guard_record_count =
         m_history.CopyForGuard(
            guard_records);

      SFTSExecutionRejection duplicate_rejection;
      duplicate_rejection.Reset();

      string duplicate_error =
         "";

      if(m_config.reject_duplicate_execution &&
         !m_duplicate_guard.Validate(
            intent,
            guard_records,
            guard_record_count,
            duplicate_rejection,
            duplicate_error))
        {
         ArrayFree(
            guard_records);

         if(duplicate_rejection.valid)
           {
            if(!ArchiveRejection(
                  intent,
                  duplicate_rejection.reason,
                  duplicate_rejection.message,
                  true,
                  execution_record,
                  error_message))
              {
               m_last_error =
                  error_message;

               return(false);
              }

            m_last_error =
               duplicate_rejection.message;

            error_message =
               duplicate_rejection.message;

            return(false);
           }

         m_last_error =
            duplicate_error;

         error_message =
            duplicate_error;

         return(false);
        }

      ArrayFree(
         guard_records);

      SFTSBrokerExecutionConstraints final_constraints;
      final_constraints.Reset();

      SFTSExecutionRequestRecord final_request;
      final_request.Reset();

      SFTSExecutionCheckResult final_check;
      final_check.Reset();

      SFTSExecutionRetryDecision final_retry;
      final_retry.Reset();

      SFTSExecutionRejection final_rejection;
      final_rejection.Reset();

      SFTSExecutionResult final_result;
      final_result.Reset();

      string execution_error =
         "";

      // PGM-26 Phase 02 (F-002): durable pre-send intent. A send without a
      // durable record is refused (fail-closed).
      string outbox_persist_error="";
      if(!EnsureOutbox(outbox_persist_error))
        {
         error_message="Execution outbox unavailable: "+outbox_persist_error;
         m_last_error=error_message;
         return(false);
        }

      SFTSExecutionOutboxRecord outbox_intent;
      outbox_intent.Reset();
      outbox_intent.kind=FTS_OUTBOX_KIND_ENTRY;
      outbox_intent.approved_plan_id=intent.risk_decision_id;
      outbox_intent.execution_record_id=intent.intent_id;
      outbox_intent.symbol=intent.symbol;
      outbox_intent.magic_number=(long)m_config.magic_number;
      outbox_intent.trade_action=TRADE_ACTION_PENDING;
      outbox_intent.order_type=(int)intent.submission_type;
      outbox_intent.requested_volume=intent.approved_volume;
      outbox_intent.price=intent.requested_entry_price;
      outbox_intent.stop_loss=intent.stop_loss_price;
      outbox_intent.take_profit=intent.take_profit_price;

      if(!m_outbox.SaveIntent(
            outbox_intent,
            outbox_persist_error))
        {
         error_message="Execution outbox persist failed: "+outbox_persist_error;
         m_last_error=error_message;
         return(false);
        }

      m_outbox_active_record_id=outbox_intent.record_id;

      const bool executed =
          m_executor.Execute(
            intent,
            m_constraints_provider,
            m_broker_validator,
            m_fill_resolver,
            m_request_builder,
            m_order_checker,
            m_retry_controller,
            m_result_interpreter,
            final_constraints,
            final_request,
            final_check,
            final_retry,
            final_rejection,
            final_result,
            execution_error);

      // PGM-26 Phase 02: resolve the durable intent now that the broker has
      // answered (crash window closed on both sides of the send).
      if(m_outbox_active_record_id>0)
        {
         const bool broker_accepted=
            (executed && final_result.valid && final_result.successful);

         string outbox_resolve_error="";
         m_outbox.Resolve(
            m_outbox_active_record_id,
            broker_accepted ? FTS_OUTBOX_BROKER_ACCEPTED :
               (final_request.valid ? FTS_OUTBOX_BROKER_REJECTED :
                                      FTS_OUTBOX_UNKNOWN),
            final_result.broker_retcode,
            final_result.order_ticket,
            outbox_resolve_error);
         m_outbox_active_record_id=0;
        }

      if(!executed)
        {
         if(final_request.valid &&
            final_result.valid)
           {
            if(!BuildRecord(
                  intent,
                  final_request,
                  final_check,
                  final_result,
                  false,
                  false,
                  execution_record,
                  error_message))
              {
               m_last_error =
                  error_message;

               return(false);
              }

            if(!m_history.Append(
                  execution_record,
                  error_message))
              {
               m_last_error =
                  error_message;

               return(false);
              }

            if(!m_statistics_engine.Register(
                  execution_record,
                  error_message))
              {
               m_last_error =
                  error_message;

               return(false);
              }
           }
         else
           {
            ENUM_FTS_EXECUTION_REJECTION_REASON reason =
               final_rejection.valid ?
               final_rejection.reason :
               FTS_EXECUTION_REJECTION_INTERNAL_ERROR;

            string message =
               final_rejection.valid ?
               final_rejection.message :
               execution_error;

            if(!ArchiveRejection(
                  intent,
                  reason,
                  message,
                  false,
                  execution_record,
                  error_message))
              {
               m_last_error =
                  error_message;

               return(false);
              }
           }

         m_last_error =
            StringLen(
               execution_error) > 0 ?
            execution_error :
            final_rejection.message;

         error_message =
            m_last_error;

         return(false);
        }

      if(!final_result.valid ||
         !final_result.successful)
        {
         error_message =
            "Trade Executor returned success without a valid successful result.";

         m_last_error =
            error_message;

         return(false);
        }

      // Risk approval is marked consumed in the record before archival.
      // The actual Risk decision is mutated only after archival succeeds.
      if(!BuildRecord(
            intent,
            final_request,
            final_check,
            final_result,
            true,
            false,
            execution_record,
            error_message))
        {
         m_last_error =
            error_message;

         return(false);
        }

      if(!m_history.Append(
            execution_record,
            error_message))
        {
         m_last_error =
            error_message;

         return(false);
        }

      // Broker operation evidence is archived. The external ownership
      // coordinator now performs the authoritative consumption commit.

      if(!m_statistics_engine.Register(
            execution_record,
            error_message))
        {
         m_last_error =
            error_message;

         return(false);
        }

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Capture current broker constraints for immutable intent build.  |
   //| This method performs no OrderCheck and no OrderSend operation.   |
   //+------------------------------------------------------------------+
   bool CaptureBrokerConstraints(
      SFTSBrokerExecutionConstraints &constraints,
      string                         &error_message)
     {
      constraints.Reset();
      error_message="";

      if(!m_initialized || !m_running)
        {
         error_message=
            "Trade Execution Engine must be initialized and running before broker constraints are captured.";
         return(false);
        }

      if(!m_constraints_provider.Capture(constraints,error_message))
         return(false);

      string validation_error="";
      if(!FTSValidateBrokerExecutionConstraints(constraints,validation_error))
        {
         error_message=
            "Captured broker constraints are invalid: "+validation_error;
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Program 14: execute one immutable Position Management action     |
   //| (break-even/trailing/modify-SL/modify-TP/modify-SL-TP/partial-   |
   //| close/full-close) under ownership authority. This is Position's  |
   //| sole route to the broker after its Phase 05 migration -- Position|
   //| no longer calls OrderCheck()/OrderSend() directly.                |
   //+------------------------------------------------------------------+
   bool ExecuteAuthorizedPositionAction(
      SFTSExecutionPositionActionIntent        &intent,
      SFTSExecutionPositionActionAuthorization  &authorization,
      SFTSExecutionPositionActionRecord         &action_record,
      string                                    &error_message)
     {
      action_record.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_running ||
         m_state !=
            FTS_EXECUTION_ENGINE_RUNNING)
        {
         error_message =
            "Trade Execution Engine is not operational.";

         return(false);
        }

      if(m_executor.IsExecuting() ||
         m_position_action_executor.IsExecuting())
        {
         error_message =
            "Trade Execution Engine is already processing another request.";

         return(false);
        }

      string authorization_error =
         "";

      if(!authorization.ValidateForIntent(
            intent,
            authorization_error))
        {
         error_message =
            authorization_error;

         m_last_error =
            error_message;

         return(false);
        }

      string intent_error =
         "";

      if(!FTSValidateExecutionPositionActionIntent(
            intent,
            intent_error))
        {
         error_message =
            StringFormat(
               "Authorized position action intent is invalid: %s",
               intent_error);

         m_last_error =
            error_message;

         return(false);
        }

      if(intent.symbol !=
         m_symbol)
        {
         error_message =
            "Authorized position action intent does not match the configured execution symbol.";

         m_last_error =
            error_message;

         return(false);
        }

      const datetime now =
         FTSExecutionSafeCurrentTime();

      if(intent.expiration_time > 0 &&
         now >
            intent.expiration_time)
        {
         error_message =
            "Authorized position action intent has expired.";

         m_last_error =
            error_message;

         return(false);
        }

      m_execution_cycle++;

      SFTSExecutionPositionActionRecord guard_records[];

      const int guard_record_count =
         m_position_action_history.CopyForGuard(
            guard_records);

      if(m_config.reject_duplicate_execution &&
         m_duplicate_guard.ContainsPositionAction(
            guard_records,
            guard_record_count,
            intent.managed_position_id,
            intent.position_action_id))
        {
         ArrayFree(
            guard_records);

         error_message =
            StringFormat(
               "Managed-position action %I64u for position %I64u is already present in Position action history.",
               intent.position_action_id,
               intent.managed_position_id);

         m_last_error =
            error_message;

         return(false);
        }

      ArrayFree(
         guard_records);

      SFTSBrokerExecutionConstraints final_constraints;
      final_constraints.Reset();

      SFTSExecutionPositionActionRequestRecord final_request;
      final_request.Reset();

      SFTSExecutionPositionActionCheckResult final_check;
      final_check.Reset();

      SFTSExecutionRetryDecision final_retry;
      final_retry.Reset();

      SFTSExecutionRejection final_rejection;
      final_rejection.Reset();

      SFTSExecutionPositionActionResult final_result;
      final_result.Reset();

      string execution_error =
         "";

      // PGM-26 Phase 02 (F-002): durable pre-send intent for position actions.
      string outbox_persist_error="";
      if(!EnsureOutbox(outbox_persist_error))
        {
         error_message="Execution outbox unavailable: "+outbox_persist_error;
         m_last_error=error_message;
         return(false);
        }

      SFTSExecutionOutboxRecord outbox_intent;
      outbox_intent.Reset();
      outbox_intent.kind=FTS_OUTBOX_KIND_POSITION_ACTION;
      outbox_intent.approved_plan_id=intent.managed_position_id;
      outbox_intent.execution_record_id=intent.position_action_id;
      outbox_intent.symbol=intent.symbol;
      outbox_intent.magic_number=(long)m_config.magic_number;
      outbox_intent.trade_action=TRADE_ACTION_SLTP;
      outbox_intent.order_type=-1;
      outbox_intent.requested_volume=intent.requested_close_volume;
      outbox_intent.price=0.0;
      outbox_intent.stop_loss=intent.requested_stop_loss;
      outbox_intent.take_profit=intent.requested_take_profit;

      if(!m_outbox.SaveIntent(
            outbox_intent,
            outbox_persist_error))
        {
         error_message="Execution outbox persist failed: "+outbox_persist_error;
         m_last_error=error_message;
         return(false);
        }

      m_outbox_active_record_id=outbox_intent.record_id;

      const bool executed =
          m_position_action_executor.Execute(
             intent,
             m_constraints_provider,
             m_position_action_validator,
             m_position_action_request_builder,
             m_retry_controller,
             m_position_action_result_interpreter,
             final_constraints,
             final_request,
             final_check,
             final_retry,
             final_rejection,
             final_result,
             execution_error);

      // PGM-26 Phase 02: resolve the durable position-action intent.
      if(m_outbox_active_record_id>0)
        {
         const bool broker_accepted=
            (executed && final_result.valid && final_result.successful);

         string outbox_resolve_error="";
         m_outbox.Resolve(
            m_outbox_active_record_id,
            broker_accepted ? FTS_OUTBOX_BROKER_ACCEPTED :
               (final_request.valid ? FTS_OUTBOX_BROKER_REJECTED :
                                      FTS_OUTBOX_UNKNOWN),
            final_result.broker_retcode,
            intent.position_ticket,
            outbox_resolve_error);
         m_outbox_active_record_id=0;
        }

      action_record.intent =
         intent;

      action_record.request_record =
         final_request;

      action_record.check_result =
         final_check;

      action_record.execution_result =
         final_result;

      if(!executed)
        {
         action_record.error_message =
            StringLen(
               execution_error) > 0 ?
            execution_error :
            final_rejection.message;

         action_record.valid =
            true;

         string archive_error =
            "";

         if(!m_position_action_history.Append(
               action_record,
               archive_error))
           {
            error_message =
               archive_error;

            m_last_error =
               error_message;

            return(false);
           }

         m_last_error =
            action_record.error_message;

         error_message =
            m_last_error;

         return(false);
        }

      if(!final_result.valid ||
         !final_result.successful)
        {
         error_message =
            "Position Action Executor returned success without a valid successful result.";

         m_last_error =
            error_message;

         return(false);
        }

      action_record.valid =
         true;

      string history_error =
         "";

      if(!m_position_action_history.Append(
            action_record,
            history_error))
        {
         error_message =
            history_error;

         m_last_error =
            error_message;

         return(false);
        }

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Amendment 40 (ENTRY-ORDER-LIFECYCLE-GAP.md §1-2/§3.5): cancel a  |
   //| resting pending order whose entry candidate has internally       |
   //| expired. Deliberately lighter-weight than                        |
   //| ExecuteAuthorizedPositionAction -- no authorization-object        |
   //| ceremony, since removing a not-yet-filled order carries no live  |
   //| P&L exposure, unlike modifying/closing a real position. Still    |
   //| has real retry handling (via the shared m_retry_controller) and  |
   //| explicit, safe handling of the race where the order fills or is  |
   //| already gone before/during this call.                            |
   //+------------------------------------------------------------------+
   bool CancelPendingOrder(
      SFTSExecutionCancelIntent &intent,
      SFTSExecutionCancelResult &result,
      string                    &error_message)
     {
      result.Reset();

      result.order_ticket =
         intent.order_ticket;

      error_message =
         "";

      if(!m_initialized ||
         !m_running ||
         m_state !=
            FTS_EXECUTION_ENGINE_RUNNING)
        {
         error_message =
            "Trade Execution Engine is not operational.";

         return(false);
        }

      if(m_executor.IsExecuting() ||
         m_position_action_executor.IsExecuting())
        {
         error_message =
            "Trade Execution Engine is already processing another request.";

         return(false);
        }

      string intent_error =
         "";

      if(!FTSValidateExecutionCancelIntent(
            intent,
            intent_error))
        {
         error_message =
            StringFormat(
               "Cancellation intent is invalid: %s",
               intent_error);

         m_last_error =
            error_message;

         return(false);
        }

      if(intent.symbol !=
         m_symbol)
        {
         error_message =
            "Cancellation intent does not match the configured execution symbol.";

         m_last_error =
            error_message;

         return(false);
        }

      const datetime now =
         FTSExecutionSafeCurrentTime();

      if(intent.expiration_time > 0 &&
         now >
            intent.expiration_time)
        {
         error_message =
            "Cancellation intent has expired.";

         m_last_error =
            error_message;

         return(false);
        }

      for(int i = 0;
          i < ArraySize(
                 m_cancel_history_tickets);
          i++)
        {
         if(m_cancel_history_tickets[i] ==
            intent.order_ticket)
           {
            result.already_resolved =
               true;

            result.cancelled =
               true;

            result.valid =
               true;

            result.message =
               "Order ticket already processed by a prior cancellation attempt.";

            return(true);
           }
        }

      // Race check (ENTRY-ORDER-LIFECYCLE-GAP.md §3.5): the order may already have filled or been
      // removed between the caller deciding to cancel and this call actually running. If it is no
      // longer a live pending order, there is nothing to cancel -- benign, not a failure.
      if(!OrderSelect(
            intent.order_ticket))
        {
         result.order_was_pending =
            false;

         result.already_resolved =
            true;

         result.cancelled =
            true;

         result.valid =
            true;

         result.message =
            "Order ticket is no longer a live pending order; nothing to cancel.";

         AppendCancelHistory(
            intent.order_ticket);

         return(true);
        }

      result.order_was_pending =
         true;

      MqlTradeRequest request;
      ZeroMemory(
         request);

      request.action =
         TRADE_ACTION_REMOVE;

      request.order =
         intent.order_ticket;

      request.symbol =
         m_symbol;

      request.magic =
         m_config.magic_number;

      const ulong started =
         GetMicrosecondCount();

      uint attempts =
         0;

      while(true)
        {
         // Re-check the race on every attempt too -- the order can resolve itself between retries.
         if(!OrderSelect(
               intent.order_ticket))
           {
            result.order_was_pending =
               false;

            result.already_resolved =
               true;

            result.cancelled =
               true;

            result.valid =
               true;

            result.message =
               "Order ticket resolved itself during cancellation retries; nothing left to cancel.";

            AppendCancelHistory(
               intent.order_ticket);

            return(true);
           }

         MqlTradeResult broker_result;
         ZeroMemory(
            broker_result);

         ResetLastError();

         attempts++;

         const bool send_returned_true =
            OrderSend(
               request,
               broker_result);

         const int terminal_error =
            GetLastError();

         result.attempts =
            attempts;

         result.broker_retcode =
            broker_result.retcode;

         result.cancel_sent =
            true;

         if(send_returned_true &&
            FTSExecutionRetcodeAccepted(
               broker_result.retcode))
           {
            result.cancelled =
               true;

            result.valid =
               true;

            result.message =
               StringFormat(
                  "Pending order %I64u cancellation accepted (retcode=%u).",
                  intent.order_ticket,
                  broker_result.retcode);

            AppendCancelHistory(
               intent.order_ticket);

            return(true);
           }

         SFTSExecutionRetryDecision retry_decision;
         retry_decision.Reset();

         string retry_error =
            "";

         if(!m_retry_controller.Evaluate(
               broker_result.retcode,
               terminal_error,
               attempts,
               GetMicrosecondCount() -
                  started,
               retry_decision,
               retry_error) ||
            !retry_decision.should_retry)
           {
            result.valid =
               false;

            // PGM-26 Phase 06 (F-009): this is the no-retry exit. The order
            // may still be resting at the broker (it was pending on entry to
            // the loop and the race re-check above passed), and the ticket was
            // NOT appended to cancel history on this path. Flag exhaustion and
            // escalation explicitly so Integration can raise reconciliation
            // instead of leaving silent local/broker divergence.
            result.retry_exhausted =
               true;

            bool ticket_in_cancel_history =
               false;

            for(int history_index = 0;
                history_index < ArraySize(
                                   m_cancel_history_tickets);
                history_index++)
              {
               if(m_cancel_history_tickets[history_index] ==
                  intent.order_ticket)
                 {
                  ticket_in_cancel_history =
                     true;

                  break;
                 }
              }

            result.escalation_required =
               result.order_was_pending &&
               !ticket_in_cancel_history;

            error_message =
               StringFormat(
                  "Pending order %I64u cancellation failed (retcode=%u, terminal_error=%d) after %u attempt(s).",
                  intent.order_ticket,
                  broker_result.retcode,
                  terminal_error,
                  attempts);

            if(result.escalation_required)
              {
               error_message =
                  StringFormat(
                     "%s Escalation required: order may still be resting at the broker.",
                     error_message);

               result.message =
                  error_message;
              }

            result.error_message =
               error_message;

            m_last_error =
               error_message;

            return(false);
           }

         Sleep(
            (int)retry_decision.delay_milliseconds);
        }
     }

   bool DiscoverUnresolvedOutbox(
      SFTSExecutionOutboxRecord &records[],
      string                    &error_message)
     {
      return(m_outbox.DiscoverUnresolved(records,error_message));
     }

   //+------------------------------------------------------------------+
   //| Stop engine without destroying history.                         |
   //+------------------------------------------------------------------+
   bool Stop(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Execution Engine is not initialized.";

         return(false);
        }

      if(!m_running)
        {
         error_message =
            "Trade Execution Engine is not running.";

         return(false);
        }

      if(m_executor.IsExecuting() ||
         m_position_action_executor.IsExecuting())
        {
         error_message =
            "Trade Execution Engine cannot stop during active execution.";

         return(false);
        }

      m_running =
         false;

      m_state =
         FTS_EXECUTION_ENGINE_STOPPED;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down complete execution engine.                            |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(m_executor.IsExecuting() ||
         m_position_action_executor.IsExecuting())
        {
         error_message =
            "Trade Execution Engine cannot shut down during active execution.";

         return(false);
        }

      string executor_error =
         "";

      if(m_executor.IsInitialized())
        {
         if(!m_executor.Shutdown(
               executor_error))
           {
            error_message =
               executor_error;

            return(false);
           }
        }

      m_statistics_engine.Shutdown();
      m_history.Shutdown();
      m_duplicate_guard.Shutdown();

      // Program 14 - Position Management action contract components.
      m_position_action_history.Shutdown();

      string position_executor_shutdown_error =
         "";

      if(m_position_action_executor.IsInitialized())
        {
         m_position_action_executor.Shutdown(
            position_executor_shutdown_error);
        }

      m_position_action_result_interpreter.Shutdown();
      m_position_action_request_builder.Shutdown();
      m_position_action_validator.Shutdown();

      m_result_interpreter.Shutdown();
      m_retry_controller.Shutdown();
      m_order_checker.Shutdown();
      m_request_builder.Shutdown();
      m_broker_validator.Shutdown();
      m_fill_resolver.Shutdown();
      m_intent_adapter.Shutdown();
      m_constraints_provider.Shutdown();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_execution_cycle =
         0;

      m_initialization_time =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_state =
         FTS_EXECUTION_ENGINE_SHUTDOWN;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest execution record.                                 |
   //+------------------------------------------------------------------+
   bool GetLatestExecution(
      SFTSExecutionRecord &record,
      string              &error_message)
     {
      return(
         m_history.GetLatest(
            record,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy complete execution history.                                |
   //+------------------------------------------------------------------+
   bool CopyExecutionHistory(
      SFTSExecutionRecord &records[],
      int                 &copied_count,
      string              &error_message)
     {
      return(
         m_history.Copy(
            records,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return cumulative statistics.                                   |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSTradeExecutionStatistics &statistics,
      string                       &error_message)
     {
      return(
         m_statistics_engine.Get(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Reset cumulative statistics.                                    |
   //+------------------------------------------------------------------+
   bool ResetStatistics(
      string &error_message)
     {
      return(
         m_statistics_engine.Reset(
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Program 14: return latest Position action record.                |
   //+------------------------------------------------------------------+
   bool GetLatestPositionAction(
      SFTSExecutionPositionActionRecord &record,
      string                            &error_message)
     {
      return(
         m_position_action_history.GetLatest(
            record,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Program 14: copy complete Position action history.               |
   //+------------------------------------------------------------------+
   bool CopyPositionActionHistory(
      SFTSExecutionPositionActionRecord &records[],
      int                               &copied_count,
      string                            &error_message)
     {
      return(
         m_position_action_history.Copy(
            records,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Program 14: return archived Position action record count.       |
   //+------------------------------------------------------------------+
   int PositionActionRecordCount()
     {
      return(
         m_position_action_history.RecordCount());
     }

   //+------------------------------------------------------------------+
   //| Build public engine snapshot.                                   |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSTradeExecutionSnapshot &snapshot,
      string                     &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      snapshot.symbol =
         m_symbol;

      snapshot.timeframe =
         m_timeframe;

      snapshot.engine_state =
         m_state;

      snapshot.execution_cycle =
         m_execution_cycle;

      snapshot.record_count =
         (ulong)m_history.RecordCount();

      snapshot.initialization_time =
         m_initialization_time;

      snapshot.configured =
         m_configured;

      snapshot.initialized =
         m_initialized;

      snapshot.running =
         m_running;

      snapshot.operational =
         m_initialized &&
         m_running &&
         m_state ==
            FTS_EXECUTION_ENGINE_RUNNING;

      snapshot.last_error =
         m_last_error;

      SFTSExecutionRecord latest_record;
      latest_record.Reset();

      string latest_error =
         "";

      if(m_history.GetLatest(
            latest_record,
            latest_error))
        {
         snapshot.latest_execution_state =
            latest_record.execution_result.state;

         snapshot.latest_outcome =
            latest_record.execution_result.outcome;

         snapshot.latest_execution_id =
            latest_record.execution_result.execution_id;

         snapshot.latest_candidate_id =
            latest_record.intent.candidate_id;

         snapshot.latest_risk_decision_id =
            latest_record.intent.risk_decision_id;

         snapshot.latest_order_ticket =
            latest_record.execution_result.order_ticket;

         snapshot.latest_deal_ticket =
            latest_record.execution_result.deal_ticket;

         snapshot.latest_position_ticket =
            latest_record.execution_result.position_ticket;

         snapshot.latest_requested_volume =
            latest_record.execution_result.requested_volume;

         snapshot.latest_executed_volume =
            latest_record.execution_result.executed_volume;

         snapshot.latest_execution_price =
            latest_record.execution_result.executed_price;

         snapshot.latest_slippage_points =
            latest_record.execution_result.slippage_points;

         snapshot.latest_execution_time =
            latest_record.execution_result.completion_time;

         snapshot.has_latest_execution =
            true;

         snapshot.latest_successful =
            latest_record.execution_result.successful;
        }

      snapshot.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateTradeExecutionSnapshot(
            snapshot,
            validation_error))
        {
         snapshot.valid =
            false;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return engine state.                                            |
   //+------------------------------------------------------------------+
   ENUM_FTS_EXECUTION_ENGINE_STATE State()
     {
      return(m_state);
     }

   //+------------------------------------------------------------------+
   //| Return configuration state.                                     |
   //+------------------------------------------------------------------+
   bool IsConfigured()
     {
      return(m_configured);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return running state.                                           |
   //+------------------------------------------------------------------+
   bool IsRunning()
     {
      return(m_running);
     }

   //+------------------------------------------------------------------+
   //| Return operational state.                                       |
   //+------------------------------------------------------------------+
   bool IsOperational()
     {
      return(
         m_initialized &&
         m_running &&
         m_state ==
            FTS_EXECUTION_ENGINE_RUNNING);
     }

   //+------------------------------------------------------------------+
   //| Return execution cycle.                                         |
   //+------------------------------------------------------------------+
   ulong ExecutionCycle()
     {
      return(m_execution_cycle);
     }

   //+------------------------------------------------------------------+
   //| Return execution history size.                                  |
   //+------------------------------------------------------------------+
   int ExecutionRecordCount()
     {
      return(
         m_history.RecordCount());
     }

   //+------------------------------------------------------------------+
   //| Return latest engine error.                                     |
   //+------------------------------------------------------------------+
   string LastError()
     {
      return(m_last_error);
     }
  };

//+------------------------------------------------------------------+
//| Part 7 constants.                                                 |
//+------------------------------------------------------------------+
#define FTS_MAX_EXECUTION_EVENTS                    4000
#define FTS_MAX_RECONCILIATION_RECORDS              4000
#define FTS_MAX_EXECUTION_RECOVERY_ITEMS            1000

//+------------------------------------------------------------------+
//| Execution lifecycle event type.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_EVENT_TYPE
  {
   FTS_EXECUTION_EVENT_NONE = 0,
   FTS_EXECUTION_EVENT_REQUEST_SUBMITTED,
   FTS_EXECUTION_EVENT_ORDER_ADDED,
   FTS_EXECUTION_EVENT_ORDER_UPDATED,
   FTS_EXECUTION_EVENT_ORDER_DELETED,
   FTS_EXECUTION_EVENT_DEAL_ADDED,
   FTS_EXECUTION_EVENT_DEAL_UPDATED,
   FTS_EXECUTION_EVENT_DEAL_DELETED,
   FTS_EXECUTION_EVENT_POSITION_CREATED,
   FTS_EXECUTION_EVENT_POSITION_UPDATED,
   FTS_EXECUTION_EVENT_POSITION_CLOSED,
   FTS_EXECUTION_EVENT_PENDING_ACTIVATED,
   FTS_EXECUTION_EVENT_PENDING_CANCELLED,
   FTS_EXECUTION_EVENT_PARTIAL_FILL,
   FTS_EXECUTION_EVENT_FULL_FILL,
   FTS_EXECUTION_EVENT_RECOVERY_POSITION_FOUND,
   FTS_EXECUTION_EVENT_RECOVERY_ORDER_FOUND,
   FTS_EXECUTION_EVENT_RECONCILIATION_WARNING
  };

//+------------------------------------------------------------------+
//| Reconciliation state.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_RECONCILIATION_STATE
  {
   FTS_EXECUTION_RECONCILIATION_NONE = 0,
   FTS_EXECUTION_RECONCILIATION_OBSERVED,
   FTS_EXECUTION_RECONCILIATION_PENDING,
   FTS_EXECUTION_RECONCILIATION_PARTIALLY_FILLED,
   FTS_EXECUTION_RECONCILIATION_FILLED,
   FTS_EXECUTION_RECONCILIATION_CANCELLED,
   FTS_EXECUTION_RECONCILIATION_CLOSED,
   FTS_EXECUTION_RECONCILIATION_RECOVERED,
   FTS_EXECUTION_RECONCILIATION_UNMATCHED,
   FTS_EXECUTION_RECONCILIATION_FAILED
  };

//+------------------------------------------------------------------+
//| Recovery item source.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_EXECUTION_RECOVERY_SOURCE
  {
   FTS_EXECUTION_RECOVERY_SOURCE_NONE = 0,
   FTS_EXECUTION_RECOVERY_SOURCE_POSITION,
   FTS_EXECUTION_RECOVERY_SOURCE_PENDING_ORDER
  };

//+------------------------------------------------------------------+
//| One immutable execution lifecycle event.                         |
//+------------------------------------------------------------------+
struct SFTSExecutionLifecycleEvent
  {
   ulong                                 event_id;

   ENUM_FTS_EXECUTION_EVENT_TYPE         event_type;

   string                                symbol;

   ulong                                 order_ticket;
   ulong                                 deal_ticket;
   ulong                                 position_ticket;

   ENUM_TRADE_TRANSACTION_TYPE           transaction_type;
   ENUM_ORDER_TYPE                       order_type;
   ENUM_ORDER_STATE                      order_state;
   ENUM_DEAL_TYPE                        deal_type;

   double                                price;
   double                                volume;

   datetime                              event_time;

   bool                                  broker_originated;
   bool                                  recovery_event;
   bool                                  warning;
   bool                                  valid;

   string                                description;
   string                                error_message;

   //+------------------------------------------------------------------+
   //| Reset lifecycle event.                                          |
   //+------------------------------------------------------------------+
   void Reset()
     {
      event_id =
         0;

      event_type =
         FTS_EXECUTION_EVENT_NONE;

      symbol =
         "";

      order_ticket =
         0;

      deal_ticket =
         0;

      position_ticket =
         0;

      transaction_type =
         TRADE_TRANSACTION_ORDER_ADD;

      order_type =
         ORDER_TYPE_BUY;

      order_state =
         ORDER_STATE_STARTED;

      deal_type =
         DEAL_TYPE_BUY;

      price =
         0.0;

      volume =
         0.0;

      event_time =
         0;

      broker_originated =
         false;

      recovery_event =
         false;

      warning =
         false;

      valid =
         false;

      description =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| One reconciled broker transaction.                               |
//+------------------------------------------------------------------+
struct SFTSExecutionReconciliationRecord
  {
   ulong                                      reconciliation_id;

   string                                     symbol;

   ulong                                      order_ticket;
   ulong                                      deal_ticket;
   ulong                                      position_ticket;

   ENUM_TRADE_TRANSACTION_TYPE                transaction_type;
   ENUM_FTS_EXECUTION_RECONCILIATION_STATE    state;

   ENUM_ORDER_TYPE                            order_type;
   ENUM_ORDER_STATE                           order_state;
   ENUM_DEAL_TYPE                             deal_type;

   double                                     transaction_price;
   double                                     transaction_volume;

   datetime                                   transaction_time;
   datetime                                   reconciliation_time;

   bool                                       order_selected;
   bool                                       deal_selected;
   bool                                       position_selected;
   bool                                       matched_magic_number;
   bool                                       matched_symbol;
   bool                                       valid;

   string                                     summary;
   string                                     error_message;

   //+------------------------------------------------------------------+
   //| Reset reconciliation record.                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      reconciliation_id =
         0;

      symbol =
         "";

      order_ticket =
         0;

      deal_ticket =
         0;

      position_ticket =
         0;

      transaction_type =
         TRADE_TRANSACTION_ORDER_ADD;

      state =
         FTS_EXECUTION_RECONCILIATION_NONE;

      order_type =
         ORDER_TYPE_BUY;

      order_state =
         ORDER_STATE_STARTED;

      deal_type =
         DEAL_TYPE_BUY;

      transaction_price =
         0.0;

      transaction_volume =
         0.0;

      transaction_time =
         0;

      reconciliation_time =
         0;

      order_selected =
         false;

      deal_selected =
         false;

      position_selected =
         false;

      matched_magic_number =
         false;

      matched_symbol =
         false;

      valid =
         false;

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| One broker-side recovery item.                                   |
//+------------------------------------------------------------------+
struct SFTSExecutionRecoveryItem
  {
   ENUM_FTS_EXECUTION_RECOVERY_SOURCE source;

   string                             symbol;

   ulong                              ticket;
   ulong                              position_ticket;

   long                               magic_number;
   long                               type;
   long                               state;

   double                             volume;
   double                             open_price;
   double                             stop_loss;
   double                             take_profit;

   datetime                           broker_time;

   bool                               requires_reconciliation;
   bool                               valid;

   string                             comment;
   string                             warning_message;

   //+------------------------------------------------------------------+
   //| Reset recovery item.                                            |
   //+------------------------------------------------------------------+
   void Reset()
     {
      source =
         FTS_EXECUTION_RECOVERY_SOURCE_NONE;

      symbol =
         "";

      ticket =
         0;

      position_ticket =
         0;

      magic_number =
         0;

      type =
         0;

      state =
         0;

      volume =
         0.0;

      open_price =
         0.0;

      stop_loss =
         0.0;

      take_profit =
         0.0;

      broker_time =
         0;

      requires_reconciliation =
         false;

      valid =
         false;

      comment =
         "";

      warning_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete restart-recovery snapshot.                              |
//+------------------------------------------------------------------+
struct SFTSExecutionRecoverySnapshot
  {
   string                    symbol;
   ulong                     magic_number;

   SFTSExecutionRecoveryItem items[];

   int                       item_count;
   int                       position_count;
   int                       pending_order_count;
   int                       warning_count;

   datetime                  scan_time;

   bool                      exposure_found;
   bool                      reconciliation_required;
   bool                      valid;

   string                    summary;
   string                    error_message;

   //+------------------------------------------------------------------+
   //| Reset recovery snapshot.                                        |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      magic_number =
         0;

      ArrayFree(
         items);

      item_count =
         0;

      position_count =
         0;

      pending_order_count =
         0;

      warning_count =
         0;

      scan_time =
         0;

      exposure_found =
         false;

      reconciliation_required =
         false;

      valid =
         false;

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete execution diagnostics snapshot.                         |
//+------------------------------------------------------------------+
struct SFTSExecutionDiagnosticsSnapshot
  {
   SFTSTradeExecutionSnapshot   engine_snapshot;
   SFTSTradeExecutionStatistics statistics;

   int                          execution_record_count;
   int                          reconciliation_record_count;
   int                          event_count;

   ulong                        latest_order_ticket;
   ulong                        latest_deal_ticket;
   ulong                        latest_position_ticket;

   datetime                     diagnostic_time;

   bool                         engine_operational;
   bool                         has_unmatched_transactions;
   bool                         recovery_exposure_found;
   bool                         capital_safety_warning;
   bool                         valid;

   string                       health_summary;
   string                       warning_summary;
   string                       error_message;

   //+------------------------------------------------------------------+
   //| Reset diagnostics snapshot.                                     |
   //+------------------------------------------------------------------+
   void Reset()
     {
      engine_snapshot.Reset();
      statistics.Reset();

      execution_record_count =
         0;

      reconciliation_record_count =
         0;

      event_count =
         0;

      latest_order_ticket =
         0;

      latest_deal_ticket =
         0;

      latest_position_ticket =
         0;

      diagnostic_time =
         0;

      engine_operational =
         false;

      has_unmatched_transactions =
         false;

      recovery_exposure_found =
         false;

      capital_safety_warning =
         false;

      valid =
         false;

      health_summary =
         "";

      warning_summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Convert execution event type to text.                            |
//+------------------------------------------------------------------+
string FTSExecutionEventTypeToString(
   const ENUM_FTS_EXECUTION_EVENT_TYPE event_type)
  {
   switch(event_type)
     {
      case FTS_EXECUTION_EVENT_NONE:
         return("NONE");

      case FTS_EXECUTION_EVENT_REQUEST_SUBMITTED:
         return("REQUEST_SUBMITTED");

      case FTS_EXECUTION_EVENT_ORDER_ADDED:
         return("ORDER_ADDED");

      case FTS_EXECUTION_EVENT_ORDER_UPDATED:
         return("ORDER_UPDATED");

      case FTS_EXECUTION_EVENT_ORDER_DELETED:
         return("ORDER_DELETED");

      case FTS_EXECUTION_EVENT_DEAL_ADDED:
         return("DEAL_ADDED");

      case FTS_EXECUTION_EVENT_DEAL_UPDATED:
         return("DEAL_UPDATED");

      case FTS_EXECUTION_EVENT_DEAL_DELETED:
         return("DEAL_DELETED");

      case FTS_EXECUTION_EVENT_POSITION_CREATED:
         return("POSITION_CREATED");

      case FTS_EXECUTION_EVENT_POSITION_UPDATED:
         return("POSITION_UPDATED");

      case FTS_EXECUTION_EVENT_POSITION_CLOSED:
         return("POSITION_CLOSED");

      case FTS_EXECUTION_EVENT_PENDING_ACTIVATED:
         return("PENDING_ACTIVATED");

      case FTS_EXECUTION_EVENT_PENDING_CANCELLED:
         return("PENDING_CANCELLED");

      case FTS_EXECUTION_EVENT_PARTIAL_FILL:
         return("PARTIAL_FILL");

      case FTS_EXECUTION_EVENT_FULL_FILL:
         return("FULL_FILL");

      case FTS_EXECUTION_EVENT_RECOVERY_POSITION_FOUND:
         return("RECOVERY_POSITION_FOUND");

      case FTS_EXECUTION_EVENT_RECOVERY_ORDER_FOUND:
         return("RECOVERY_ORDER_FOUND");

      case FTS_EXECUTION_EVENT_RECONCILIATION_WARNING:
         return("RECONCILIATION_WARNING");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert reconciliation state to text.                            |
//+------------------------------------------------------------------+
string FTSExecutionReconciliationStateToString(
   const ENUM_FTS_EXECUTION_RECONCILIATION_STATE state)
  {
   switch(state)
     {
      case FTS_EXECUTION_RECONCILIATION_NONE:
         return("NONE");

      case FTS_EXECUTION_RECONCILIATION_OBSERVED:
         return("OBSERVED");

      case FTS_EXECUTION_RECONCILIATION_PENDING:
         return("PENDING");

      case FTS_EXECUTION_RECONCILIATION_PARTIALLY_FILLED:
         return("PARTIALLY_FILLED");

      case FTS_EXECUTION_RECONCILIATION_FILLED:
         return("FILLED");

      case FTS_EXECUTION_RECONCILIATION_CANCELLED:
         return("CANCELLED");

      case FTS_EXECUTION_RECONCILIATION_CLOSED:
         return("CLOSED");

      case FTS_EXECUTION_RECONCILIATION_RECOVERED:
         return("RECOVERED");

      case FTS_EXECUTION_RECONCILIATION_UNMATCHED:
         return("UNMATCHED");

      case FTS_EXECUTION_RECONCILIATION_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate lifecycle event.                                        |
//+------------------------------------------------------------------+
bool FTSValidateExecutionLifecycleEvent(
   SFTSExecutionLifecycleEvent &event,
   string                      &error_message)
  {
   error_message =
      "";

   if(!event.valid)
     {
      error_message =
         "Execution lifecycle event is not marked valid.";

      return(false);
     }

   if(event.event_id == 0 ||
      event.event_type <=
         FTS_EXECUTION_EVENT_NONE ||
      event.event_type >
         FTS_EXECUTION_EVENT_RECONCILIATION_WARNING)
     {
      error_message =
         "Execution lifecycle event identity or type is invalid.";

      return(false);
     }

   if(StringLen(
         event.symbol) == 0 ||
      event.event_time <= 0)
     {
      error_message =
         "Execution lifecycle event context is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         event.price) ||
      !MathIsValidNumber(
         event.volume) ||
      event.price < 0.0 ||
      event.volume < 0.0)
     {
      error_message =
         "Execution lifecycle event numeric values are invalid.";

      return(false);
     }

   if(StringLen(
         event.description) == 0)
     {
      error_message =
         "Execution lifecycle event description is empty.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate reconciliation record.                                  |
//+------------------------------------------------------------------+
bool FTSValidateExecutionReconciliationRecord(
   SFTSExecutionReconciliationRecord &record,
   string                            &error_message)
  {
   error_message =
      "";

   if(!record.valid)
     {
      error_message =
         "Execution reconciliation record is not marked valid.";

      return(false);
     }

   if(record.reconciliation_id == 0 ||
      StringLen(
         record.symbol) == 0)
     {
      error_message =
         "Execution reconciliation identity is invalid.";

      return(false);
     }

   if(record.state <=
         FTS_EXECUTION_RECONCILIATION_NONE ||
      record.state >
         FTS_EXECUTION_RECONCILIATION_FAILED)
     {
      error_message =
         "Execution reconciliation state is invalid.";

      return(false);
     }

   if(record.transaction_time <= 0 ||
      record.reconciliation_time <= 0)
     {
      error_message =
         "Execution reconciliation timestamps are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         record.transaction_price) ||
      !MathIsValidNumber(
         record.transaction_volume) ||
      record.transaction_price < 0.0 ||
      record.transaction_volume < 0.0)
     {
      error_message =
         "Execution reconciliation numeric values are invalid.";

      return(false);
     }

   if(StringLen(
         record.summary) == 0)
     {
      error_message =
         "Execution reconciliation summary is empty.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| In-memory execution lifecycle event journal.                     |
//+------------------------------------------------------------------+
class CFTSExecutionEventJournal
  {
private:
   SFTSExecutionLifecycleEvent m_events[];

   int                         m_event_count;
   ulong                       m_next_event_id;

   bool                        m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionEventJournal()
     {
      ArrayFree(
         m_events);

      m_event_count =
         0;

      m_next_event_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize journal.                                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution Event Journal is already initialized.";

         return(false);
        }

      ArrayFree(
         m_events);

      m_event_count =
         0;

      m_next_event_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Publish one execution lifecycle event.                          |
   //+------------------------------------------------------------------+
   bool Publish(
      SFTSExecutionLifecycleEvent &event,
      string                      &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Event Journal is not initialized.";

         return(false);
        }

      if(m_event_count >=
         FTS_MAX_EXECUTION_EVENTS)
        {
         error_message =
            "Execution Event Journal reached maximum capacity.";

         return(false);
        }

      if(m_next_event_id == 0)
        {
         error_message =
            "Execution Event Journal identifier overflow.";

         return(false);
        }

      event.event_id =
         m_next_event_id;

      if(event.event_time <= 0)
         event.event_time =
            FTSExecutionSafeCurrentTime();

      event.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateExecutionLifecycleEvent(
            event,
            validation_error))
        {
         event.valid =
            false;

         event.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      const int new_size =
         m_event_count+
         1;

      if(ArrayResize(
            m_events,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Execution Event Journal.";

         return(false);
        }

      m_events[m_event_count] =
         event;

      m_event_count =
         new_size;

      m_next_event_id++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest event.                                            |
   //+------------------------------------------------------------------+
   bool GetLatest(
      SFTSExecutionLifecycleEvent &event,
      string                      &error_message)
     {
      event.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Event Journal is not initialized.";

         return(false);
        }

      if(m_event_count <= 0)
        {
         error_message =
            "Execution Event Journal is empty.";

         return(false);
        }

      event =
         m_events[
            m_event_count-
            1];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy complete journal.                                          |
   //+------------------------------------------------------------------+
   bool Copy(
      SFTSExecutionLifecycleEvent &events[],
      int                         &copied_count,
      string                      &error_message)
     {
      ArrayFree(
         events);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Event Journal is not initialized.";

         return(false);
        }

      if(m_event_count <= 0)
         return(true);

      if(ArrayResize(
            events,
            m_event_count) !=
         m_event_count)
        {
         error_message =
            "Unable to allocate copied Execution Event Journal.";

         return(false);
        }

      for(int i = 0;
          i < m_event_count;
          i++)
        {
         events[i] =
            m_events[i];
        }

      copied_count =
         m_event_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear journal.                                                  |
   //+------------------------------------------------------------------+
   bool Clear(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Event Journal is not initialized.";

         return(false);
        }

      ArrayFree(
         m_events);

      m_event_count =
         0;

      m_next_event_id =
         1;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down journal.                                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ArrayFree(
         m_events);

      m_event_count =
         0;

      m_next_event_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return event count.                                             |
   //+------------------------------------------------------------------+
   int EventCount()
     {
      return(m_event_count);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Trade-transaction and ticket synchronization engine.             |
//+------------------------------------------------------------------+
class CFTSExecutionTransactionSynchronizer
  {
private:
   string                              m_symbol;
   ulong                               m_magic_number;

   SFTSExecutionReconciliationRecord   m_records[];

   int                                 m_record_count;
   ulong                               m_next_reconciliation_id;

   bool                                m_initialized;

   //+------------------------------------------------------------------+
   //| Resolve event type from platform transaction type.              |
   //+------------------------------------------------------------------+
   ENUM_FTS_EXECUTION_EVENT_TYPE ResolveEventType(
      const MqlTradeTransaction &transaction)
     {
      switch(transaction.type)
        {
         case TRADE_TRANSACTION_ORDER_ADD:
            return(FTS_EXECUTION_EVENT_ORDER_ADDED);

         case TRADE_TRANSACTION_ORDER_UPDATE:
            return(FTS_EXECUTION_EVENT_ORDER_UPDATED);

         case TRADE_TRANSACTION_ORDER_DELETE:
            return(FTS_EXECUTION_EVENT_ORDER_DELETED);

         case TRADE_TRANSACTION_DEAL_ADD:
            return(FTS_EXECUTION_EVENT_DEAL_ADDED);

         case TRADE_TRANSACTION_DEAL_UPDATE:
            return(FTS_EXECUTION_EVENT_DEAL_UPDATED);

         case TRADE_TRANSACTION_DEAL_DELETE:
            return(FTS_EXECUTION_EVENT_DEAL_DELETED);

         case TRADE_TRANSACTION_POSITION:
            return(FTS_EXECUTION_EVENT_POSITION_UPDATED);

         case TRADE_TRANSACTION_REQUEST:
            return(FTS_EXECUTION_EVENT_REQUEST_SUBMITTED);
        }

      return(FTS_EXECUTION_EVENT_RECONCILIATION_WARNING);
     }

   //+------------------------------------------------------------------+
   //| Resolve reconciliation state.                                   |
   //+------------------------------------------------------------------+
   ENUM_FTS_EXECUTION_RECONCILIATION_STATE ResolveState(
      const MqlTradeTransaction &transaction)
     {
      if(transaction.type ==
         TRADE_TRANSACTION_DEAL_ADD)
        {
         if(transaction.volume > 0.0)
            return(
               FTS_EXECUTION_RECONCILIATION_FILLED);

         return(
            FTS_EXECUTION_RECONCILIATION_OBSERVED);
        }

      if(transaction.type ==
         TRADE_TRANSACTION_ORDER_ADD)
         return(
            FTS_EXECUTION_RECONCILIATION_PENDING);

      if(transaction.type ==
         TRADE_TRANSACTION_ORDER_UPDATE)
        {
         if(transaction.order_state ==
            ORDER_STATE_PARTIAL)
            return(
               FTS_EXECUTION_RECONCILIATION_PARTIALLY_FILLED);

         if(transaction.order_state ==
               ORDER_STATE_FILLED)
            return(
               FTS_EXECUTION_RECONCILIATION_FILLED);

         if(transaction.order_state ==
               ORDER_STATE_CANCELED ||
            transaction.order_state ==
               ORDER_STATE_REJECTED ||
            transaction.order_state ==
               ORDER_STATE_EXPIRED)
            return(
               FTS_EXECUTION_RECONCILIATION_CANCELLED);

         return(
            FTS_EXECUTION_RECONCILIATION_PENDING);
        }

      if(transaction.type ==
         TRADE_TRANSACTION_ORDER_DELETE)
        {
         if(transaction.order_state ==
               ORDER_STATE_FILLED)
            return(
               FTS_EXECUTION_RECONCILIATION_FILLED);

         return(
            FTS_EXECUTION_RECONCILIATION_CANCELLED);
        }

      if(transaction.type ==
         TRADE_TRANSACTION_POSITION)
        {
         if(transaction.position > 0 &&
            PositionSelectByTicket(
               transaction.position))
            return(
               FTS_EXECUTION_RECONCILIATION_OBSERVED);

         return(
            FTS_EXECUTION_RECONCILIATION_CLOSED);
        }

      return(
         FTS_EXECUTION_RECONCILIATION_OBSERVED);
     }

   //+------------------------------------------------------------------+
   //| Resolve magic number from available broker objects.             |
   //+------------------------------------------------------------------+
   long ResolveMagicNumber(
      const MqlTradeTransaction &transaction,
      bool                      &selected)
     {
      selected =
         false;

      if(transaction.order > 0 &&
         OrderSelect(
            transaction.order))
        {
         selected =
            true;

         return(
            OrderGetInteger(
               ORDER_MAGIC));
        }

      if(transaction.deal > 0 &&
         HistoryDealSelect(
            transaction.deal))
        {
         selected =
            true;

         return(
            HistoryDealGetInteger(
               transaction.deal,
               DEAL_MAGIC));
        }

      if(transaction.position > 0 &&
         PositionSelectByTicket(
            transaction.position))
        {
         selected =
            true;

         return(
            PositionGetInteger(
               POSITION_MAGIC));
        }

      return(0);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionTransactionSynchronizer()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_reconciliation_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize synchronizer.                                        |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string symbol,
      const ulong  magic_number,
      string      &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution Transaction Synchronizer is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0 ||
         magic_number == 0)
        {
         error_message =
            "Execution Transaction Synchronizer configuration is invalid.";

         return(false);
        }

      m_symbol =
         symbol;

      m_magic_number =
         magic_number;

      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_reconciliation_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Process one MT5 trade transaction.                              |
   //+------------------------------------------------------------------+
   bool Process(
      const MqlTradeTransaction &transaction,
      const MqlTradeRequest     &request,
      const MqlTradeResult      &result,
      CFTSExecutionEventJournal &event_journal,
      string                    &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Transaction Synchronizer is not initialized.";

         return(false);
        }

      if(!event_journal.IsInitialized())
        {
         error_message =
            "Execution Event Journal is not initialized.";

         return(false);
        }

      string transaction_symbol =
         transaction.symbol;

      if(StringLen(
            transaction_symbol) == 0)
         transaction_symbol =
            request.symbol;

      if(StringLen(
            transaction_symbol) == 0)
         transaction_symbol =
            m_symbol;

      if(transaction_symbol !=
         m_symbol)
         return(true);

      bool magic_selected =
         false;

      const long resolved_magic =
         ResolveMagicNumber(
            transaction,
            magic_selected);

      bool matched_magic =
         false;

      if(magic_selected)
        {
         matched_magic =
            (ulong)resolved_magic ==
            m_magic_number;
        }
      else
      if(request.magic > 0)
        {
         matched_magic =
            request.magic ==
            m_magic_number;
        }

      if(!matched_magic)
         return(true);

      if(m_record_count >=
         FTS_MAX_RECONCILIATION_RECORDS)
        {
         error_message =
            "Execution reconciliation storage reached maximum capacity.";

         return(false);
        }

      if(m_next_reconciliation_id == 0)
        {
         error_message =
            "Execution reconciliation identifier overflow.";

         return(false);
        }

      SFTSExecutionReconciliationRecord record;
      record.Reset();

      record.reconciliation_id =
         m_next_reconciliation_id;

      record.symbol =
         transaction_symbol;

      record.order_ticket =
         transaction.order > 0 ?
         transaction.order :
         result.order;

      record.deal_ticket =
         transaction.deal > 0 ?
         transaction.deal :
         result.deal;

      record.position_ticket =
         transaction.position;

      record.transaction_type =
         transaction.type;

      record.state =
         ResolveState(
            transaction);

      record.order_type =
         transaction.order_type;

      record.order_state =
         transaction.order_state;

      record.deal_type =
         transaction.deal_type;

      record.transaction_price =
         transaction.price;

      record.transaction_volume =
         transaction.volume;

      record.transaction_time =
         FTSExecutionSafeCurrentTime();

      record.reconciliation_time =
         record.transaction_time;

      record.order_selected =
         record.order_ticket > 0 &&
         OrderSelect(
            record.order_ticket);

      record.deal_selected =
         record.deal_ticket > 0 &&
         HistoryDealSelect(
            record.deal_ticket);

      record.position_selected =
         record.position_ticket > 0 &&
         PositionSelectByTicket(
            record.position_ticket);

      if(record.position_ticket == 0 &&
         record.deal_selected)
        {
         record.position_ticket =
            (ulong)HistoryDealGetInteger(
               record.deal_ticket,
               DEAL_POSITION_ID);

         record.position_selected =
            record.position_ticket > 0 &&
            PositionSelectByTicket(
               record.position_ticket);
        }

      record.matched_magic_number =
         matched_magic;

      record.matched_symbol =
         transaction_symbol ==
         m_symbol;

      record.summary =
         StringFormat(
            "reconciliation_id=%I64u symbol=%s transaction=%d state=%s "
            "order=%I64u deal=%I64u position=%I64u price=%.10f "
            "volume=%.8f order_selected=%s deal_selected=%s "
            "position_selected=%s magic_match=%s symbol_match=%s",
            record.reconciliation_id,
            record.symbol,
            (int)record.transaction_type,
            FTSExecutionReconciliationStateToString(
               record.state),
            record.order_ticket,
            record.deal_ticket,
            record.position_ticket,
            record.transaction_price,
            record.transaction_volume,
            record.order_selected ?
               "true" :
               "false",
            record.deal_selected ?
               "true" :
               "false",
            record.position_selected ?
               "true" :
               "false",
            record.matched_magic_number ?
               "true" :
               "false",
            record.matched_symbol ?
               "true" :
               "false");

      record.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateExecutionReconciliationRecord(
            record,
            validation_error))
        {
         record.valid =
            false;

         record.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      const int new_size =
         m_record_count+
         1;

      if(ArrayResize(
            m_records,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand execution reconciliation storage.";

         return(false);
        }

      m_records[m_record_count] =
         record;

      m_record_count =
         new_size;

      m_next_reconciliation_id++;

      SFTSExecutionLifecycleEvent event;
      event.Reset();

      event.event_type =
         ResolveEventType(
            transaction);

      event.symbol =
         transaction_symbol;

      event.order_ticket =
         record.order_ticket;

      event.deal_ticket =
         record.deal_ticket;

      event.position_ticket =
         record.position_ticket;

      event.transaction_type =
         transaction.type;

      event.order_type =
         transaction.order_type;

      event.order_state =
         transaction.order_state;

      event.deal_type =
         transaction.deal_type;

      event.price =
         transaction.price;

      event.volume =
         transaction.volume;

      event.event_time =
         record.transaction_time;

      event.broker_originated =
         true;

      event.recovery_event =
         false;

      event.warning =
         !record.position_selected &&
         record.state ==
            FTS_EXECUTION_RECONCILIATION_FILLED;

      event.description =
         record.summary;

      if(!event_journal.Publish(
            event,
            error_message))
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest reconciliation record.                            |
   //+------------------------------------------------------------------+
   bool GetLatest(
      SFTSExecutionReconciliationRecord &record,
      string                            &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Transaction Synchronizer is not initialized.";

         return(false);
        }

      if(m_record_count <= 0)
        {
         error_message =
            "Execution reconciliation history is empty.";

         return(false);
        }

      record =
         m_records[
            m_record_count-
            1];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy reconciliation history.                                    |
   //+------------------------------------------------------------------+
   bool Copy(
      SFTSExecutionReconciliationRecord &records[],
      int                               &copied_count,
      string                            &error_message)
     {
      ArrayFree(
         records);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Transaction Synchronizer is not initialized.";

         return(false);
        }

      if(m_record_count <= 0)
         return(true);

      if(ArrayResize(
            records,
            m_record_count) !=
         m_record_count)
        {
         error_message =
            "Unable to allocate copied reconciliation history.";

         return(false);
        }

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         records[i] =
            m_records[i];
        }

      copied_count =
         m_record_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether history contains unmatched records.              |
   //+------------------------------------------------------------------+
   bool HasUnmatchedTransactions()
     {
      if(!m_initialized)
         return(false);

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         if(!m_records[i].valid)
            continue;

         if(!m_records[i].matched_magic_number ||
            !m_records[i].matched_symbol)
            return(true);

         if(m_records[i].state ==
            FTS_EXECUTION_RECONCILIATION_UNMATCHED)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Shut down synchronizer.                                         |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_reconciliation_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return reconciliation record count.                             |
   //+------------------------------------------------------------------+
   int RecordCount()
     {
      return(m_record_count);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Restart and broker-exposure recovery scanner.                    |
//+------------------------------------------------------------------+
class CFTSExecutionRecoveryScanner
  {
private:
   string m_symbol;
   ulong  m_magic_number;

   bool   m_initialized;

   //+------------------------------------------------------------------+
   //| Append one recovery item.                                       |
   //+------------------------------------------------------------------+
   bool AppendItem(
      SFTSExecutionRecoverySnapshot &snapshot,
      SFTSExecutionRecoveryItem     &item,
      string                        &error_message)
     {
      if(snapshot.item_count >=
         FTS_MAX_EXECUTION_RECOVERY_ITEMS)
        {
         error_message =
            "Execution recovery snapshot reached maximum capacity.";

         return(false);
        }

      const int new_size =
         snapshot.item_count+
         1;

      if(ArrayResize(
            snapshot.items,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Execution Recovery Snapshot.";

         return(false);
        }

      snapshot.items[snapshot.item_count] =
         item;

      snapshot.item_count =
         new_size;

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionRecoveryScanner()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize scanner.                                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string symbol,
      const ulong  magic_number,
      string      &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution Recovery Scanner is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0 ||
         magic_number == 0)
        {
         error_message =
            "Execution Recovery Scanner configuration is invalid.";

         return(false);
        }

      m_symbol =
         symbol;

      m_magic_number =
         magic_number;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Scan active positions and pending orders.                       |
   //+------------------------------------------------------------------+
   bool Scan(
      SFTSExecutionRecoverySnapshot &snapshot,
      string                        &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Recovery Scanner is not initialized.";

         return(false);
        }

      snapshot.symbol =
         m_symbol;

      snapshot.magic_number =
         m_magic_number;

      snapshot.scan_time =
         FTSExecutionSafeCurrentTime();

      if(snapshot.scan_time <= 0)
        {
         error_message =
            "Unable to resolve Execution Recovery scan time.";

         return(false);
        }

      const int total_positions =
         PositionsTotal();

      for(int i = 0;
          i < total_positions;
          i++)
        {
         const ulong ticket =
            PositionGetTicket(
               i);

         if(ticket == 0 ||
            !PositionSelectByTicket(
               ticket))
            continue;

         const string symbol =
            PositionGetString(
               POSITION_SYMBOL);

         const ulong magic =
            (ulong)PositionGetInteger(
               POSITION_MAGIC);

         if(symbol !=
               m_symbol ||
            magic !=
               m_magic_number)
            continue;

         SFTSExecutionRecoveryItem item;
         item.Reset();

         item.source =
            FTS_EXECUTION_RECOVERY_SOURCE_POSITION;

         item.symbol =
            symbol;

         item.ticket =
            ticket;

         item.position_ticket =
            ticket;

         item.magic_number =
            (long)magic;

         item.type =
            PositionGetInteger(
               POSITION_TYPE);

         item.state =
            0;

         item.volume =
            PositionGetDouble(
               POSITION_VOLUME);

         item.open_price =
            PositionGetDouble(
               POSITION_PRICE_OPEN);

         item.stop_loss =
            PositionGetDouble(
               POSITION_SL);

         item.take_profit =
            PositionGetDouble(
               POSITION_TP);

         item.broker_time =
            (datetime)PositionGetInteger(
               POSITION_TIME);

         item.requires_reconciliation =
            true;

         item.valid =
            item.ticket > 0 &&
            item.volume > 0.0 &&
            item.open_price > 0.0;

         item.comment =
            PositionGetString(
               POSITION_COMMENT);

         item.warning_message =
            "Recovered live position requires reconciliation with execution history.";

         if(!item.valid)
            continue;

         if(!AppendItem(
               snapshot,
               item,
               error_message))
            return(false);

         snapshot.position_count++;

         snapshot.warning_count++;
        }

      const int total_orders =
         OrdersTotal();

      for(int i = 0;
          i < total_orders;
          i++)
        {
         const ulong ticket =
            OrderGetTicket(
               i);

         if(ticket == 0 ||
            !OrderSelect(
               ticket))
            continue;

         const string symbol =
            OrderGetString(
               ORDER_SYMBOL);

         const ulong magic =
            (ulong)OrderGetInteger(
               ORDER_MAGIC);

         if(symbol !=
               m_symbol ||
            magic !=
               m_magic_number)
            continue;

         SFTSExecutionRecoveryItem item;
         item.Reset();

         item.source =
            FTS_EXECUTION_RECOVERY_SOURCE_PENDING_ORDER;

         item.symbol =
            symbol;

         item.ticket =
            ticket;

         item.position_ticket =
            (ulong)OrderGetInteger(
               ORDER_POSITION_ID);

         item.magic_number =
            (long)magic;

         item.type =
            OrderGetInteger(
               ORDER_TYPE);

         item.state =
            OrderGetInteger(
               ORDER_STATE);

         item.volume =
            OrderGetDouble(
               ORDER_VOLUME_CURRENT);

         item.open_price =
            OrderGetDouble(
               ORDER_PRICE_OPEN);

         item.stop_loss =
            OrderGetDouble(
               ORDER_SL);

         item.take_profit =
            OrderGetDouble(
               ORDER_TP);

         item.broker_time =
            (datetime)OrderGetInteger(
               ORDER_TIME_SETUP);

         item.requires_reconciliation =
            true;

         item.valid =
            item.ticket > 0 &&
            item.volume > 0.0 &&
            item.open_price > 0.0;

         item.comment =
            OrderGetString(
               ORDER_COMMENT);

         item.warning_message =
            "Recovered pending order requires reconciliation with execution history.";

         if(!item.valid)
            continue;

         if(!AppendItem(
               snapshot,
               item,
               error_message))
            return(false);

         snapshot.pending_order_count++;

         snapshot.warning_count++;
        }

      snapshot.exposure_found =
         snapshot.item_count > 0;

      snapshot.reconciliation_required =
         snapshot.exposure_found;

      snapshot.summary =
         StringFormat(
            "symbol=%s magic=%I64u items=%d positions=%d pending_orders=%d "
            "warnings=%d exposure_found=%s reconciliation_required=%s",
            snapshot.symbol,
            snapshot.magic_number,
            snapshot.item_count,
            snapshot.position_count,
            snapshot.pending_order_count,
            snapshot.warning_count,
            snapshot.exposure_found ?
               "true" :
               "false",
            snapshot.reconciliation_required ?
               "true" :
               "false");

      snapshot.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down scanner.                                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Read-only Trade Execution query facade.                          |
//+------------------------------------------------------------------+
class CFTSTradeExecutionQueryFacade
  {
private:
   CFTSTradeExecutionEngine              *m_engine;
   CFTSExecutionTransactionSynchronizer  *m_synchronizer;
   CFTSExecutionEventJournal             *m_event_journal;

   bool                                   m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeExecutionQueryFacade()
     {
      m_engine =
         NULL;

      m_synchronizer =
         NULL;

      m_event_journal =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize facade.                                              |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSTradeExecutionEngine             &engine,
      CFTSExecutionTransactionSynchronizer &synchronizer,
      CFTSExecutionEventJournal            &event_journal,
      string                               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Execution Query Facade is already initialized.";

         return(false);
        }

      if(!engine.IsInitialized() ||
         !synchronizer.IsInitialized() ||
         !event_journal.IsInitialized())
        {
         error_message =
            "Trade Execution Query Facade dependencies are not initialized.";

         return(false);
        }

      m_engine =
         &engine;

      m_synchronizer =
         &synchronizer;

      m_event_journal =
         &event_journal;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest archived execution.                               |
   //+------------------------------------------------------------------+
   bool GetLatestExecution(
      SFTSExecutionRecord &record,
      string              &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Trade Execution Query Facade is not initialized.";

         return(false);
        }

      return(
         m_engine.GetLatestExecution(
            record,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest reconciliation record.                            |
   //+------------------------------------------------------------------+
   bool GetLatestReconciliation(
      SFTSExecutionReconciliationRecord &record,
      string                            &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_synchronizer == NULL)
        {
         error_message =
            "Trade Execution Query Facade is not initialized.";

         return(false);
        }

      return(
         m_synchronizer.GetLatest(
            record,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest lifecycle event.                                  |
   //+------------------------------------------------------------------+
   bool GetLatestEvent(
      SFTSExecutionLifecycleEvent &event,
      string                      &error_message)
     {
      event.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_event_journal == NULL)
        {
         error_message =
            "Trade Execution Query Facade is not initialized.";

         return(false);
        }

      return(
         m_event_journal.GetLatest(
            event,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy archived execution history.                                |
   //+------------------------------------------------------------------+
   bool CopyExecutionHistory(
      SFTSExecutionRecord &records[],
      int                 &copied_count,
      string              &error_message)
     {
      if(!m_initialized ||
         m_engine == NULL)
        {
         ArrayFree(
            records);

         copied_count =
            0;

         error_message =
            "Trade Execution Query Facade is not initialized.";

         return(false);
        }

      return(
         m_engine.CopyExecutionHistory(
            records,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy reconciliation history.                                    |
   //+------------------------------------------------------------------+
   bool CopyReconciliationHistory(
      SFTSExecutionReconciliationRecord &records[],
      int                               &copied_count,
      string                            &error_message)
     {
      if(!m_initialized ||
         m_synchronizer == NULL)
        {
         ArrayFree(
            records);

         copied_count =
            0;

         error_message =
            "Trade Execution Query Facade is not initialized.";

         return(false);
        }

      return(
         m_synchronizer.Copy(
            records,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy execution lifecycle journal.                               |
   //+------------------------------------------------------------------+
   bool CopyEvents(
      SFTSExecutionLifecycleEvent &events[],
      int                         &copied_count,
      string                      &error_message)
     {
      if(!m_initialized ||
         m_event_journal == NULL)
        {
         ArrayFree(
            events);

         copied_count =
            0;

         error_message =
            "Trade Execution Query Facade is not initialized.";

         return(false);
        }

      return(
         m_event_journal.Copy(
            events,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Shut down facade.                                               |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_engine =
         NULL;

      m_synchronizer =
         NULL;

      m_event_journal =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Trade Execution diagnostics facade.                              |
//+------------------------------------------------------------------+
class CFTSTradeExecutionDiagnosticsFacade
  {
private:
   CFTSTradeExecutionEngine             *m_engine;
   CFTSExecutionTransactionSynchronizer *m_synchronizer;
   CFTSExecutionEventJournal            *m_event_journal;

   bool                                  m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeExecutionDiagnosticsFacade()
     {
      m_engine =
         NULL;

      m_synchronizer =
         NULL;

      m_event_journal =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize diagnostics facade.                                  |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSTradeExecutionEngine             &engine,
      CFTSExecutionTransactionSynchronizer &synchronizer,
      CFTSExecutionEventJournal            &event_journal,
      string                               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Execution Diagnostics Facade is already initialized.";

         return(false);
        }

      if(!engine.IsInitialized() ||
         !synchronizer.IsInitialized() ||
         !event_journal.IsInitialized())
        {
         error_message =
            "Trade Execution Diagnostics Facade dependencies are not initialized.";

         return(false);
        }

      m_engine =
         &engine;

      m_synchronizer =
         &synchronizer;

      m_event_journal =
         &event_journal;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build complete diagnostic snapshot.                             |
   //+------------------------------------------------------------------+
   bool Build(
      SFTSExecutionRecoverySnapshot    &recovery_snapshot,
      SFTSExecutionDiagnosticsSnapshot &diagnostics,
      string                           &error_message)
     {
      diagnostics.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL ||
         m_synchronizer == NULL ||
         m_event_journal == NULL)
        {
         error_message =
            "Trade Execution Diagnostics Facade is not initialized.";

         return(false);
        }

      if(!m_engine.GetSnapshot(
            diagnostics.engine_snapshot,
            error_message))
         return(false);

      if(!m_engine.GetStatistics(
            diagnostics.statistics,
            error_message))
         return(false);

      diagnostics.execution_record_count =
         m_engine.ExecutionRecordCount();

      diagnostics.reconciliation_record_count =
         m_synchronizer.RecordCount();

      diagnostics.event_count =
         m_event_journal.EventCount();

      diagnostics.engine_operational =
         m_engine.IsOperational();

      diagnostics.has_unmatched_transactions =
         m_synchronizer.HasUnmatchedTransactions();

      diagnostics.recovery_exposure_found =
         recovery_snapshot.valid &&
         recovery_snapshot.exposure_found;

      diagnostics.capital_safety_warning =
         diagnostics.has_unmatched_transactions ||
         diagnostics.recovery_exposure_found;

      diagnostics.latest_order_ticket =
         diagnostics.engine_snapshot.latest_order_ticket;

      diagnostics.latest_deal_ticket =
         diagnostics.engine_snapshot.latest_deal_ticket;

      diagnostics.latest_position_ticket =
         diagnostics.engine_snapshot.latest_position_ticket;

      SFTSExecutionReconciliationRecord latest_reconciliation;
      latest_reconciliation.Reset();

      string latest_error =
         "";

      if(m_synchronizer.GetLatest(
            latest_reconciliation,
            latest_error))
        {
         if(latest_reconciliation.order_ticket > 0)
            diagnostics.latest_order_ticket =
               latest_reconciliation.order_ticket;

         if(latest_reconciliation.deal_ticket > 0)
            diagnostics.latest_deal_ticket =
               latest_reconciliation.deal_ticket;

         if(latest_reconciliation.position_ticket > 0)
            diagnostics.latest_position_ticket =
               latest_reconciliation.position_ticket;
        }

      diagnostics.diagnostic_time =
         FTSExecutionSafeCurrentTime();

      diagnostics.health_summary =
         StringFormat(
            "operational=%s execution_records=%d reconciliation_records=%d "
            "events=%d successes=%I64u failures=%I64u rejections=%I64u "
            "latest_order=%I64u latest_deal=%I64u latest_position=%I64u",
            diagnostics.engine_operational ?
               "true" :
               "false",
            diagnostics.execution_record_count,
            diagnostics.reconciliation_record_count,
            diagnostics.event_count,
            diagnostics.statistics.successful_executions,
            diagnostics.statistics.failed_executions,
            diagnostics.statistics.rejected_executions,
            diagnostics.latest_order_ticket,
            diagnostics.latest_deal_ticket,
            diagnostics.latest_position_ticket);

      diagnostics.warning_summary =
         diagnostics.capital_safety_warning ?
         StringFormat(
            "Capital-safety attention required: unmatched_transactions=%s "
            "recovery_exposure=%s.",
            diagnostics.has_unmatched_transactions ?
               "true" :
               "false",
            diagnostics.recovery_exposure_found ?
               "true" :
               "false") :
         "No execution reconciliation warning detected.";

      diagnostics.valid =
         diagnostics.diagnostic_time > 0;

      if(!diagnostics.valid)
        {
         error_message =
            "Execution diagnostics timestamp is invalid.";

         diagnostics.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down facade.                                               |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_engine =
         NULL;

      m_synchronizer =
         NULL;

      m_event_journal =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Complete execution lifecycle coordinator.                        |
//+------------------------------------------------------------------+
class CFTSExecutionLifecycleCoordinator
  {
private:
   string                                   m_symbol;
   ulong                                    m_magic_number;

   CFTSExecutionEventJournal                m_event_journal;
   CFTSExecutionTransactionSynchronizer     m_synchronizer;
   CFTSExecutionRecoveryScanner             m_recovery_scanner;

   CFTSTradeExecutionQueryFacade            m_query_facade;
   CFTSTradeExecutionDiagnosticsFacade      m_diagnostics_facade;

   bool                                     m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSExecutionLifecycleCoordinator()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize coordinator.                                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                 symbol,
      const ulong                  magic_number,
      CFTSTradeExecutionEngine    &execution_engine,
      string                      &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Execution Lifecycle Coordinator is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0 ||
         magic_number == 0 ||
         !execution_engine.IsInitialized())
        {
         error_message =
            "Execution Lifecycle Coordinator configuration is invalid.";

         return(false);
        }

      if(!m_event_journal.Initialize(
            error_message))
         return(false);

      if(!m_synchronizer.Initialize(
            symbol,
            magic_number,
            error_message))
        {
         m_event_journal.Shutdown();

         return(false);
        }

      if(!m_recovery_scanner.Initialize(
            symbol,
            magic_number,
            error_message))
        {
         m_synchronizer.Shutdown();
         m_event_journal.Shutdown();

         return(false);
        }

      if(!m_query_facade.Initialize(
            execution_engine,
            m_synchronizer,
            m_event_journal,
            error_message))
        {
         m_recovery_scanner.Shutdown();
         m_synchronizer.Shutdown();
         m_event_journal.Shutdown();

         return(false);
        }

      if(!m_diagnostics_facade.Initialize(
            execution_engine,
            m_synchronizer,
            m_event_journal,
            error_message))
        {
         m_query_facade.Shutdown();
         m_recovery_scanner.Shutdown();
         m_synchronizer.Shutdown();
         m_event_journal.Shutdown();

         return(false);
        }

      m_symbol =
         symbol;

      m_magic_number =
         magic_number;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Forward MT5 OnTradeTransaction event.                           |
   //+------------------------------------------------------------------+
   bool ProcessTradeTransaction(
      const MqlTradeTransaction &transaction,
      const MqlTradeRequest     &request,
      const MqlTradeResult      &result,
      string                    &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Lifecycle Coordinator is not initialized.";

         return(false);
        }

      return(
         m_synchronizer.Process(
            transaction,
            request,
            result,
            m_event_journal,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Run broker-state recovery scan.                                 |
   //+------------------------------------------------------------------+
   bool ScanRecovery(
      SFTSExecutionRecoverySnapshot &snapshot,
      string                        &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Lifecycle Coordinator is not initialized.";

         return(false);
        }

      if(!m_recovery_scanner.Scan(
            snapshot,
            error_message))
         return(false);

      for(int i = 0;
          i < snapshot.item_count;
          i++)
        {
         SFTSExecutionLifecycleEvent event;
         event.Reset();

         event.event_type =
            snapshot.items[i].source ==
               FTS_EXECUTION_RECOVERY_SOURCE_POSITION ?
            FTS_EXECUTION_EVENT_RECOVERY_POSITION_FOUND :
            FTS_EXECUTION_EVENT_RECOVERY_ORDER_FOUND;

         event.symbol =
            snapshot.items[i].symbol;

         event.order_ticket =
            snapshot.items[i].source ==
               FTS_EXECUTION_RECOVERY_SOURCE_PENDING_ORDER ?
            snapshot.items[i].ticket :
            0;

         event.deal_ticket =
            0;

         event.position_ticket =
            snapshot.items[i].position_ticket;

         event.price =
            snapshot.items[i].open_price;

         event.volume =
            snapshot.items[i].volume;

         event.event_time =
            snapshot.scan_time;

         event.broker_originated =
            true;

         event.recovery_event =
            true;

         event.warning =
            true;

         event.description =
            snapshot.items[i].warning_message;

         string publish_error =
            "";

         if(!m_event_journal.Publish(
               event,
               publish_error))
           {
            error_message =
               publish_error;

            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build full diagnostics.                                         |
   //+------------------------------------------------------------------+
   bool GetDiagnostics(
      SFTSExecutionRecoverySnapshot    &recovery_snapshot,
      SFTSExecutionDiagnosticsSnapshot &diagnostics,
      string                           &error_message)
     {
      diagnostics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Execution Lifecycle Coordinator is not initialized.";

         return(false);
        }

      return(
         m_diagnostics_facade.Build(
            recovery_snapshot,
            diagnostics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return query facade reference.                                  |
   //+------------------------------------------------------------------+
   CFTSTradeExecutionQueryFacade *QueryFacade()
     {
      if(!m_initialized)
         return(NULL);

      return(
         &m_query_facade);
     }

   //+------------------------------------------------------------------+
   //| Shut down coordinator.                                          |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_diagnostics_facade.Shutdown();
      m_query_facade.Shutdown();

      m_recovery_scanner.Shutdown();
      m_synchronizer.Shutdown();
      m_event_journal.Shutdown();

      m_symbol =
         "";

      m_magic_number =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return event count.                                             |
   //+------------------------------------------------------------------+
   int EventCount()
     {
      return(
         m_event_journal.EventCount());
     }

   //+------------------------------------------------------------------+
   //| Return reconciliation record count.                             |
   //+------------------------------------------------------------------+
   int ReconciliationRecordCount()
     {
      return(
         m_synchronizer.RecordCount());
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

#endif // FTS_TRADE_EXECUTION_ENGINE_MQH
