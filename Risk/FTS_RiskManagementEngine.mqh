//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_RiskManagementEngine.mqh                            |
//+------------------------------------------------------------------+
#ifndef FTS_RISK_MANAGEMENT_ENGINE_MQH
#define FTS_RISK_MANAGEMENT_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>

#include <Failure_To_Success/Entry/FTS_EntryEngine.mqh>
#include <Failure_To_Success/Core/FTS_EntryCandidateRiskAdapter.mqh>

//+------------------------------------------------------------------+
//| Risk Management constants.                                       |
//+------------------------------------------------------------------+
#define FTS_MAX_RISK_REJECTIONS                        32
#define FTS_MAX_RISK_DECISIONS                       2000

#define FTS_RISK_PERCENT_MIN                           0.01
#define FTS_RISK_PERCENT_MAX                          10.00

#define FTS_DEFAULT_RISK_PER_TRADE_PERCENT             1.00
#define FTS_DEFAULT_MAX_DAILY_LOSS_PERCENT             3.00
#define FTS_DEFAULT_MAX_DRAWDOWN_PERCENT              10.00
#define FTS_DEFAULT_MAX_PORTFOLIO_RISK_PERCENT         5.00
#define FTS_DEFAULT_MAX_SYMBOL_RISK_PERCENT            2.00
#define FTS_DEFAULT_MINIMUM_FREE_MARGIN_PERCENT      150.00
#define FTS_DEFAULT_MAX_MARGIN_USAGE_PERCENT          35.00

#define FTS_DEFAULT_MAX_OPEN_POSITIONS                   5
#define FTS_DEFAULT_MAX_SYMBOL_POSITIONS                 1
#define FTS_DEFAULT_MAX_CORRELATED_POSITIONS             2

#define FTS_DEFAULT_MINIMUM_STOP_POINTS                 10
#define FTS_DEFAULT_MAXIMUM_STOP_POINTS               5000

#define FTS_DEFAULT_FIXED_LOT_SIZE                     0.01
#define FTS_DEFAULT_MINIMUM_RISK_REWARD                1.50

#define FTS_RISK_NUMERIC_EPSILON                 0.00000001

//+------------------------------------------------------------------+
//| Risk Engine lifecycle state.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_RISK_ENGINE_STATE
  {
   FTS_RISK_ENGINE_UNINITIALIZED = 0,
   FTS_RISK_ENGINE_CONFIGURED,
   FTS_RISK_ENGINE_INITIALIZING,
   FTS_RISK_ENGINE_INITIALIZED,
   FTS_RISK_ENGINE_RUNNING,
   FTS_RISK_ENGINE_STOPPED,
   FTS_RISK_ENGINE_FAILED,
   FTS_RISK_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Final Risk Management decision.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_RISK_ENGINE_DECISION
  {
   FTS_RISK_DECISION_NONE = 0,
   FTS_RISK_DECISION_APPROVED,
   FTS_RISK_DECISION_REJECTED,
   FTS_RISK_DECISION_VETOED
  };

//+------------------------------------------------------------------+
//| Risk severity.                                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_RISK_SEVERITY
  {
   FTS_RISK_SEVERITY_NONE = 0,
   FTS_RISK_SEVERITY_INFORMATIONAL,
   FTS_RISK_SEVERITY_WARNING,
   FTS_RISK_SEVERITY_HIGH,
   FTS_RISK_SEVERITY_CRITICAL
  };

//+------------------------------------------------------------------+
//| Position-sizing method.                                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_SIZE_METHOD
  {
   FTS_POSITION_SIZE_FIXED_LOT = 0,
   FTS_POSITION_SIZE_BALANCE_PERCENT,
   FTS_POSITION_SIZE_EQUITY_PERCENT,
   FTS_POSITION_SIZE_FREE_MARGIN_PERCENT,
   FTS_POSITION_SIZE_FIXED_MONETARY_RISK
  };

//+------------------------------------------------------------------+
//| Risk percentage base.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_RISK_BASE
  {
   FTS_RISK_BASE_BALANCE = 0,
   FTS_RISK_BASE_EQUITY,
   FTS_RISK_BASE_FREE_MARGIN
  };

//+------------------------------------------------------------------+
//| Risk rejection and veto reason.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_RISK_REJECTION_REASON
  {
   FTS_RISK_REJECTION_NONE = 0,
   FTS_RISK_REJECTION_INVALID_CONFIGURATION,
   FTS_RISK_REJECTION_INVALID_ENTRY_CANDIDATE,
   FTS_RISK_REJECTION_ENTRY_NOT_RISK_ELIGIBLE,
   FTS_RISK_REJECTION_STRUCTURAL_VETO,
   FTS_RISK_REJECTION_ACCOUNT_STATE_INVALID,
   FTS_RISK_REJECTION_ACCOUNT_TRADING_DISABLED,
   FTS_RISK_REJECTION_TERMINAL_TRADING_DISABLED,
   FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
   FTS_RISK_REJECTION_MARKET_CLOSED,
   FTS_RISK_REJECTION_INVALID_STOP_DISTANCE,
   FTS_RISK_REJECTION_STOP_TOO_CLOSE,
   FTS_RISK_REJECTION_STOP_TOO_FAR,
   FTS_RISK_REJECTION_RISK_BUDGET_INVALID,
   FTS_RISK_REJECTION_POSITION_SIZE_INVALID,
   FTS_RISK_REJECTION_VOLUME_BELOW_MINIMUM,
   FTS_RISK_REJECTION_VOLUME_ABOVE_MAXIMUM,
   FTS_RISK_REJECTION_VOLUME_STEP_INVALID,
   FTS_RISK_REJECTION_MARGIN_CALCULATION_FAILED,
   FTS_RISK_REJECTION_INSUFFICIENT_MARGIN,
   FTS_RISK_REJECTION_FREE_MARGIN_LOW,
   FTS_RISK_REJECTION_MARGIN_USAGE_HIGH,
   FTS_RISK_REJECTION_DAILY_LOSS_LIMIT,
   FTS_RISK_REJECTION_DRAWDOWN_LIMIT,
   FTS_RISK_REJECTION_PORTFOLIO_RISK_LIMIT,
   FTS_RISK_REJECTION_SYMBOL_RISK_LIMIT,
   FTS_RISK_REJECTION_MAX_POSITIONS,
   FTS_RISK_REJECTION_MAX_SYMBOL_POSITIONS,
   FTS_RISK_REJECTION_MAX_CORRELATED_POSITIONS,
   FTS_RISK_REJECTION_MINIMUM_RR_NOT_MET,
   FTS_RISK_REJECTION_DUPLICATE_APPROVAL,
   FTS_RISK_REJECTION_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Risk-decision lifecycle state.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_RISK_DECISION_STATE
  {
   FTS_RISK_DECISION_STATE_UNINITIALIZED = 0,
   FTS_RISK_DECISION_STATE_CREATED,
   FTS_RISK_DECISION_STATE_VALIDATED,
   FTS_RISK_DECISION_STATE_APPROVED,
   FTS_RISK_DECISION_STATE_REJECTED,
   FTS_RISK_DECISION_STATE_VETOED,
   FTS_RISK_DECISION_STATE_EXPIRED,
   FTS_RISK_DECISION_STATE_CONSUMED,
   FTS_RISK_DECISION_STATE_ARCHIVED
  };

//+------------------------------------------------------------------+
//| One Risk rejection or veto record.                               |
//+------------------------------------------------------------------+
struct SFTSRiskRejection
  {
   ENUM_FTS_RISK_REJECTION_REASON reason;
   ENUM_FTS_RISK_SEVERITY         severity;

   string                         message;

   double                         observed_value;
   double                         permitted_value;

   bool                           hard_veto;
   bool                           valid;

   //+------------------------------------------------------------------+
   //| Reset rejection.                                                |
   //+------------------------------------------------------------------+
   void Reset()
     {
      reason =
         FTS_RISK_REJECTION_NONE;

      severity =
         FTS_RISK_SEVERITY_NONE;

      message =
         "";

      observed_value =
         0.0;

      permitted_value =
         0.0;

      hard_veto =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Account state used by Risk Management.                           |
//+------------------------------------------------------------------+
struct SFTSRiskAccountState
  {
   long     login;
   string   currency;

   double   balance;
   double   equity;
   double   profit;
   double   credit;
   double   margin;
   double   free_margin;
   double   margin_level;

   double   daily_start_balance;
   double   daily_start_equity;
   double   peak_balance;
   double   peak_equity;

   double   daily_loss_money;
   double   daily_loss_percent;
   double   drawdown_money;
   double   drawdown_percent;
   double   margin_usage_percent;

   datetime snapshot_time;
   datetime trading_day_start;

   bool     account_trade_allowed;
   bool     expert_trade_allowed;
   bool     terminal_trade_allowed;
   bool     connected;
   bool     valid;

   string   error_message;

   //+------------------------------------------------------------------+
   //| Reset account state.                                            |
   //+------------------------------------------------------------------+
   void Reset()
     {
      login =
         0;

      currency =
         "";

      balance =
         0.0;

      equity =
         0.0;

      profit =
         0.0;

      credit =
         0.0;

      margin =
         0.0;

      free_margin =
         0.0;

      margin_level =
         0.0;

      daily_start_balance =
         0.0;

      daily_start_equity =
         0.0;

      peak_balance =
         0.0;

      peak_equity =
         0.0;

      daily_loss_money =
         0.0;

      daily_loss_percent =
         0.0;

      drawdown_money =
         0.0;

      drawdown_percent =
         0.0;

      margin_usage_percent =
         0.0;

      snapshot_time =
         0;

      trading_day_start =
         0;

      account_trade_allowed =
         false;

      expert_trade_allowed =
         false;

      terminal_trade_allowed =
         false;

      connected =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Broker and symbol constraints.                                   |
//+------------------------------------------------------------------+
struct SFTSRiskBrokerConstraints
  {
   string symbol;

   double point;
   double tick_size;
   double tick_value;
   double tick_value_profit;
   double tick_value_loss;
   double contract_size;

   double volume_min;
   double volume_max;
   double volume_step;
   double volume_limit;

   int    digits;
   int    stops_level_points;
   int    freeze_level_points;

   long   trade_mode;
   long   order_mode;
   long   filling_mode;

   bool   market_orders_allowed;
   bool   limit_orders_allowed;
   bool   stop_orders_allowed;
   bool   stop_loss_allowed;
   bool   take_profit_allowed;
   bool   valid;

   string error_message;

   //+------------------------------------------------------------------+
   //| Reset broker constraints.                                       |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      point =
         0.0;

      tick_size =
         0.0;

      tick_value =
         0.0;

      tick_value_profit =
         0.0;

      tick_value_loss =
         0.0;

      contract_size =
         0.0;

      volume_min =
         0.0;

      volume_max =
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

      market_orders_allowed =
         false;

      limit_orders_allowed =
         false;

      stop_orders_allowed =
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
//| Existing portfolio and symbol exposure.                          |
//+------------------------------------------------------------------+
struct SFTSRiskExposureState
  {
   int      total_open_positions;
   int      symbol_open_positions;
   int      correlated_open_positions;

   double   total_open_volume;
   double   symbol_open_volume;

   double   portfolio_risk_money;
   double   portfolio_risk_percent;
   double   symbol_risk_money;
   double   symbol_risk_percent;

   double   gross_long_exposure;
   double   gross_short_exposure;
   double   net_exposure;

   datetime snapshot_time;

   bool     calculated;
   bool     valid;

   string   error_message;

   //+------------------------------------------------------------------+
   //| Reset exposure state.                                           |
   //+------------------------------------------------------------------+
   void Reset()
     {
      total_open_positions =
         0;

      symbol_open_positions =
         0;

      correlated_open_positions =
         0;

      total_open_volume =
         0.0;

      symbol_open_volume =
         0.0;

      portfolio_risk_money =
         0.0;

      portfolio_risk_percent =
         0.0;

      symbol_risk_money =
         0.0;

      symbol_risk_percent =
         0.0;

      gross_long_exposure =
         0.0;

      gross_short_exposure =
         0.0;

      net_exposure =
         0.0;

      snapshot_time =
         0;

      calculated =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Monetary risk budget.                                            |
//+------------------------------------------------------------------+
struct SFTSRiskBudget
  {
   ENUM_FTS_RISK_BASE base;

   double             base_amount;
   double             requested_risk_percent;
   double             approved_risk_percent;
   double             requested_risk_money;
   double             approved_risk_money;

   bool               capped;
   bool               valid;

   string             explanation;
   string             error_message;

   //+------------------------------------------------------------------+
   //| Reset risk budget.                                              |
   //+------------------------------------------------------------------+
   void Reset()
     {
      base =
         FTS_RISK_BASE_EQUITY;

      base_amount =
         0.0;

      requested_risk_percent =
         0.0;

      approved_risk_percent =
         0.0;

      requested_risk_money =
         0.0;

      approved_risk_money =
         0.0;

      capped =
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
//| Position-size calculation result.                                |
//+------------------------------------------------------------------+
struct SFTSRiskPositionSize
  {
   ENUM_FTS_POSITION_SIZE_METHOD method;

   double requested_volume;
   double calculated_volume;
   double normalized_volume;

   double monetary_risk;
   double risk_per_lot;
   double stop_distance_price;
   double stop_distance_points;

   double broker_minimum_volume;
   double broker_maximum_volume;
   double broker_volume_step;

   bool   minimum_applied;
   bool   maximum_applied;
   bool   step_normalized;
   bool   volume_valid;
   bool   valid;

   string explanation;
   string error_message;

   //+------------------------------------------------------------------+
   //| Reset position-size result.                                     |
   //+------------------------------------------------------------------+
   void Reset()
     {
      method =
         FTS_POSITION_SIZE_EQUITY_PERCENT;

      requested_volume =
         0.0;

      calculated_volume =
         0.0;

      normalized_volume =
         0.0;

      monetary_risk =
         0.0;

      risk_per_lot =
         0.0;

      stop_distance_price =
         0.0;

      stop_distance_points =
         0.0;

      broker_minimum_volume =
         0.0;

      broker_maximum_volume =
         0.0;

      broker_volume_step =
         0.0;

      minimum_applied =
         false;

      maximum_applied =
         false;

      step_normalized =
         false;

      volume_valid =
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
//| Margin validation result.                                        |
//+------------------------------------------------------------------+
struct SFTSRiskMarginResult
  {
   double required_margin;
   double current_margin;
   double free_margin_before;
   double free_margin_after;
   double margin_level_after;
   double margin_usage_after_percent;

   bool   sufficient_margin;
   bool   free_margin_passed;
   bool   margin_usage_passed;
   bool   valid;

   string error_message;

   //+------------------------------------------------------------------+
   //| Reset margin result.                                            |
   //+------------------------------------------------------------------+
   void Reset()
     {
      required_margin =
         0.0;

      current_margin =
         0.0;

      free_margin_before =
         0.0;

      free_margin_after =
         0.0;

      margin_level_after =
         0.0;

      margin_usage_after_percent =
         0.0;

      sufficient_margin =
         false;

      free_margin_passed =
         false;

      margin_usage_passed =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Daily-loss and drawdown validation result.                       |
//+------------------------------------------------------------------+
struct SFTSRiskLossLimitResult
  {
   double daily_loss_money;
   double daily_loss_percent;
   double drawdown_money;
   double drawdown_percent;

   double maximum_daily_loss_percent;
   double maximum_drawdown_percent;

   bool   daily_loss_passed;
   bool   drawdown_passed;
   bool   hard_veto;
   bool   valid;

   string error_message;

   //+------------------------------------------------------------------+
   //| Reset loss-limit result.                                        |
   //+------------------------------------------------------------------+
   void Reset()
     {
      daily_loss_money =
         0.0;

      daily_loss_percent =
         0.0;

      drawdown_money =
         0.0;

      drawdown_percent =
         0.0;

      maximum_daily_loss_percent =
         0.0;

      maximum_drawdown_percent =
         0.0;

      daily_loss_passed =
         false;

      drawdown_passed =
         false;

      hard_veto =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete Risk Management configuration.                          |
//+------------------------------------------------------------------+
struct SFTSRiskEngineConfig
  {
   ENUM_FTS_POSITION_SIZE_METHOD position_size_method;
   ENUM_FTS_RISK_BASE            risk_base;

   double risk_per_trade_percent;
   double fixed_monetary_risk;
   double fixed_lot_size;

   double maximum_daily_loss_percent;
   double maximum_drawdown_percent;
   double maximum_portfolio_risk_percent;
   double maximum_symbol_risk_percent;

   double minimum_free_margin_percent;
   double maximum_margin_usage_percent;
   double minimum_risk_reward;

   int    maximum_open_positions;
   int    maximum_symbol_positions;
   int    maximum_correlated_positions;

   int    minimum_stop_distance_points;
   int    maximum_stop_distance_points;

   bool   require_risk_eligible_entry;
   bool   require_structural_stop;
   bool   reject_structural_veto;
   bool   enforce_daily_loss_limit;
   bool   enforce_drawdown_limit;
   bool   enforce_portfolio_risk_limit;
   bool   enforce_symbol_risk_limit;
   bool   enforce_margin_limit;
   bool   enforce_position_limits;
   bool   enforce_broker_volume_limits;
   bool   enforce_minimum_risk_reward;

   bool   cap_volume_to_broker_maximum;
   bool   reject_volume_below_minimum;
   bool   normalize_volume_to_step;

   bool   publish_events;
   bool   log_approvals;
   bool   log_rejections;
   bool   log_vetoes;

   //+------------------------------------------------------------------+
   //| Set institutional defaults.                                     |
   //+------------------------------------------------------------------+
   void SetDefaults()
     {
      position_size_method =
         FTS_POSITION_SIZE_EQUITY_PERCENT;

      risk_base =
         FTS_RISK_BASE_EQUITY;

      risk_per_trade_percent =
         FTS_DEFAULT_RISK_PER_TRADE_PERCENT;

      fixed_monetary_risk =
         100.0;

      fixed_lot_size =
         FTS_DEFAULT_FIXED_LOT_SIZE;

      maximum_daily_loss_percent =
         FTS_DEFAULT_MAX_DAILY_LOSS_PERCENT;

      maximum_drawdown_percent =
         FTS_DEFAULT_MAX_DRAWDOWN_PERCENT;

      maximum_portfolio_risk_percent =
         FTS_DEFAULT_MAX_PORTFOLIO_RISK_PERCENT;

      maximum_symbol_risk_percent =
         FTS_DEFAULT_MAX_SYMBOL_RISK_PERCENT;

      minimum_free_margin_percent =
         FTS_DEFAULT_MINIMUM_FREE_MARGIN_PERCENT;

      maximum_margin_usage_percent =
         FTS_DEFAULT_MAX_MARGIN_USAGE_PERCENT;

      minimum_risk_reward =
         FTS_DEFAULT_MINIMUM_RISK_REWARD;

      maximum_open_positions =
         FTS_DEFAULT_MAX_OPEN_POSITIONS;

      maximum_symbol_positions =
         FTS_DEFAULT_MAX_SYMBOL_POSITIONS;

      maximum_correlated_positions =
         FTS_DEFAULT_MAX_CORRELATED_POSITIONS;

      minimum_stop_distance_points =
         FTS_DEFAULT_MINIMUM_STOP_POINTS;

      maximum_stop_distance_points =
         FTS_DEFAULT_MAXIMUM_STOP_POINTS;

      require_risk_eligible_entry =
         true;

      require_structural_stop =
         true;

      reject_structural_veto =
         true;

      enforce_daily_loss_limit =
         true;

      enforce_drawdown_limit =
         true;

      enforce_portfolio_risk_limit =
         true;

      enforce_symbol_risk_limit =
         true;

      enforce_margin_limit =
         true;

      enforce_position_limits =
         true;

      enforce_broker_volume_limits =
         true;

      enforce_minimum_risk_reward =
         true;

      cap_volume_to_broker_maximum =
         false;

      reject_volume_below_minimum =
         true;

      normalize_volume_to_step =
         true;

      publish_events =
         true;

      log_approvals =
         true;

      log_rejections =
         true;

      log_vetoes =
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

      if(position_size_method <
            FTS_POSITION_SIZE_FIXED_LOT ||
         position_size_method >
            FTS_POSITION_SIZE_FIXED_MONETARY_RISK)
        {
         error_message =
            "Position-size method is invalid.";

         return(false);
        }

      if(risk_base <
            FTS_RISK_BASE_BALANCE ||
         risk_base >
            FTS_RISK_BASE_FREE_MARGIN)
        {
         error_message =
            "Risk base is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            risk_per_trade_percent) ||
         risk_per_trade_percent <
            FTS_RISK_PERCENT_MIN ||
         risk_per_trade_percent >
            FTS_RISK_PERCENT_MAX)
        {
         error_message =
            "Risk-per-trade percentage is outside the supported range.";

         return(false);
        }

      if(position_size_method ==
            FTS_POSITION_SIZE_FIXED_MONETARY_RISK &&
         (!MathIsValidNumber(
             fixed_monetary_risk) ||
          fixed_monetary_risk <= 0.0))
        {
         error_message =
            "Fixed monetary risk must be positive.";

         return(false);
        }

      if(position_size_method ==
            FTS_POSITION_SIZE_FIXED_LOT &&
         (!MathIsValidNumber(
             fixed_lot_size) ||
          fixed_lot_size <= 0.0))
        {
         error_message =
            "Fixed lot size must be positive.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_daily_loss_percent) ||
         maximum_daily_loss_percent <= 0.0 ||
         maximum_daily_loss_percent > 100.0)
        {
         error_message =
            "Maximum daily-loss percentage is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_drawdown_percent) ||
         maximum_drawdown_percent <= 0.0 ||
         maximum_drawdown_percent > 100.0)
        {
         error_message =
            "Maximum drawdown percentage is invalid.";

         return(false);
        }

      if(maximum_daily_loss_percent >
         maximum_drawdown_percent)
        {
         error_message =
            "Maximum daily loss cannot exceed maximum drawdown.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_portfolio_risk_percent) ||
         maximum_portfolio_risk_percent <= 0.0 ||
         maximum_portfolio_risk_percent > 100.0)
        {
         error_message =
            "Maximum portfolio-risk percentage is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_symbol_risk_percent) ||
         maximum_symbol_risk_percent <= 0.0 ||
         maximum_symbol_risk_percent >
            maximum_portfolio_risk_percent)
        {
         error_message =
            "Maximum symbol-risk percentage is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            minimum_free_margin_percent) ||
         minimum_free_margin_percent <= 0.0)
        {
         error_message =
            "Minimum free-margin percentage must be positive.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_margin_usage_percent) ||
         maximum_margin_usage_percent <= 0.0 ||
         maximum_margin_usage_percent >= 100.0)
        {
         error_message =
            "Maximum margin-usage percentage must be between zero and 100.";

         return(false);
        }

      if(!MathIsValidNumber(
            minimum_risk_reward) ||
         minimum_risk_reward <= 0.0)
        {
         error_message =
            "Minimum risk-to-reward ratio must be positive.";

         return(false);
        }

      if(maximum_open_positions < 1)
        {
         error_message =
            "Maximum open positions must be at least one.";

         return(false);
        }

      if(maximum_symbol_positions < 1 ||
         maximum_symbol_positions >
            maximum_open_positions)
        {
         error_message =
            "Maximum symbol positions are invalid.";

         return(false);
        }

      if(maximum_correlated_positions < 1 ||
         maximum_correlated_positions >
            maximum_open_positions)
        {
         error_message =
            "Maximum correlated positions are invalid.";

         return(false);
        }

      if(minimum_stop_distance_points < 1)
        {
         error_message =
            "Minimum stop distance must be at least one point.";

         return(false);
        }

      if(maximum_stop_distance_points <
         minimum_stop_distance_points)
        {
         error_message =
            "Maximum stop distance cannot be below minimum stop distance.";

         return(false);
        }

      if(require_structural_stop &&
         position_size_method ==
            FTS_POSITION_SIZE_FIXED_LOT)
        {
         // Fixed lot sizing remains allowed with structural stops.
         // No rejection is required here.
        }

      if(cap_volume_to_broker_maximum &&
         !enforce_broker_volume_limits)
        {
         error_message =
            "Broker maximum-volume capping requires broker-volume enforcement.";

         return(false);
        }

      if(normalize_volume_to_step &&
         !enforce_broker_volume_limits)
        {
         error_message =
            "Volume-step normalization requires broker-volume enforcement.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Complete Risk Management decision.                               |
//+------------------------------------------------------------------+
struct SFTSRiskEngineDecision
  {
   ulong                        decision_id;
   ulong                        candidate_id;

   // Immutable Entry-to-Risk request provenance.
   ulong                        risk_request_id;
   ulong                        risk_request_adapter_cycle_id;
   ulong                        risk_request_analysis_cycle_id;
   ulong                        risk_request_authority_cycle_id;

   string                       risk_request_fingerprint;
   string                       source_candidate_fingerprint;

   bool                         request_authoritative;

   string                       symbol;
   ENUM_TIMEFRAMES              timeframe;

   ENUM_FTS_ENTRY_DIRECTION     entry_direction;
   ENUM_FTS_RISK_ENGINE_DECISION       decision;
   ENUM_FTS_RISK_DECISION_STATE state;
   ENUM_FTS_RISK_SEVERITY       highest_severity;

   SFTSRiskAccountState         account_state;
   SFTSRiskBrokerConstraints    broker_constraints;
   SFTSRiskExposureState        exposure_state;
   SFTSRiskBudget               risk_budget;
   SFTSRiskPositionSize         position_size;
   SFTSRiskMarginResult         margin_result;
   SFTSRiskLossLimitResult      loss_limit_result;

   SFTSRiskRejection            rejections[];

   datetime                     evaluation_time;
   datetime                     candidate_time;
   datetime                     expiration_time;

   double                       entry_price;
   double                       stop_loss_price;
   double                       minimum_risk_reward;

   int                          rejection_count;
   int                          hard_veto_count;

   bool                         candidate_valid;
   bool                         candidate_risk_eligible;
   bool                         approved;
   bool                         rejected;
   bool                         vetoed;
   bool                         executable_by_risk;
   bool                         consumed;
   bool                         valid;

   string                       summary;
   string                       error_message;

   //+------------------------------------------------------------------+
   //| Reset decision.                                                 |
   //+------------------------------------------------------------------+
   void Reset()
     {
      decision_id =
         0;

      candidate_id =
         0;

      risk_request_id =
         0;

      risk_request_adapter_cycle_id =
         0;

      risk_request_analysis_cycle_id =
         0;

      risk_request_authority_cycle_id =
         0;

      risk_request_fingerprint =
         "";

      source_candidate_fingerprint =
         "";

      request_authoritative =
         false;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      entry_direction =
         FTS_ENTRY_DIRECTION_NONE;

      decision =
         FTS_RISK_DECISION_NONE;

      state =
         FTS_RISK_DECISION_STATE_UNINITIALIZED;

      highest_severity =
         FTS_RISK_SEVERITY_NONE;

      account_state.Reset();
      broker_constraints.Reset();
      exposure_state.Reset();
      risk_budget.Reset();
      position_size.Reset();
      margin_result.Reset();
      loss_limit_result.Reset();

      ArrayFree(
         rejections);

      evaluation_time =
         0;

      candidate_time =
         0;

      expiration_time =
         0;

      entry_price =
         0.0;

      stop_loss_price =
         0.0;

      minimum_risk_reward =
         0.0;

      rejection_count =
         0;

      hard_veto_count =
         0;

      candidate_valid =
         false;

      candidate_risk_eligible =
         false;

      approved =
         false;

      rejected =
         false;

      vetoed =
         false;

      executable_by_risk =
         false;

      consumed =
         false;

      valid =
         false;

      summary =
         "";

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether decision allows downstream execution review.     |
   //+------------------------------------------------------------------+
   bool IsApproved()
     {
      return(
         valid &&
         approved &&
         !rejected &&
         !vetoed &&
         hard_veto_count == 0 &&
         decision ==
            FTS_RISK_DECISION_APPROVED &&
         state ==
            FTS_RISK_DECISION_STATE_APPROVED &&
         candidate_valid &&
         candidate_risk_eligible &&
         position_size.valid &&
         position_size.volume_valid &&
         margin_result.valid &&
         margin_result.sufficient_margin &&
         loss_limit_result.valid &&
         loss_limit_result.daily_loss_passed &&
         loss_limit_result.drawdown_passed &&
         executable_by_risk &&
         !consumed);
     }
  };

//+------------------------------------------------------------------+
//| Cumulative Risk Engine statistics.                               |
//+------------------------------------------------------------------+
struct SFTSRiskStatistics
  {
   ulong evaluation_attempts;
   ulong successful_evaluations;
   ulong failed_evaluations;

   ulong approved_decisions;
   ulong rejected_decisions;
   ulong vetoed_decisions;

   ulong structural_vetoes;
   ulong account_rejections;
   ulong broker_rejections;
   ulong sizing_rejections;
   ulong margin_rejections;
   ulong loss_limit_vetoes;
   ulong drawdown_vetoes;
   ulong exposure_rejections;
   ulong position_limit_rejections;

   ulong published_approval_events;
   ulong published_rejection_events;
   ulong publication_failures;

   datetime initialization_time;
   datetime last_evaluation_time;
   datetime last_approval_time;
   datetime last_rejection_time;
   datetime last_veto_time;
   datetime last_failure_time;

   double cumulative_approved_risk_money;
   double cumulative_approved_volume;
   double highest_approved_risk_money;
   double highest_approved_volume;

   string last_error;

   //+------------------------------------------------------------------+
   //| Reset statistics.                                               |
   //+------------------------------------------------------------------+
   void Reset()
     {
      evaluation_attempts =
         0;

      successful_evaluations =
         0;

      failed_evaluations =
         0;

      approved_decisions =
         0;

      rejected_decisions =
         0;

      vetoed_decisions =
         0;

      structural_vetoes =
         0;

      account_rejections =
         0;

      broker_rejections =
         0;

      sizing_rejections =
         0;

      margin_rejections =
         0;

      loss_limit_vetoes =
         0;

      drawdown_vetoes =
         0;

      exposure_rejections =
         0;

      position_limit_rejections =
         0;

      published_approval_events =
         0;

      published_rejection_events =
         0;

      publication_failures =
         0;

      initialization_time =
         0;

      last_evaluation_time =
         0;

      last_approval_time =
         0;

      last_rejection_time =
         0;

      last_veto_time =
         0;

      last_failure_time =
         0;

      cumulative_approved_risk_money =
         0.0;

      cumulative_approved_volume =
         0.0;

      highest_approved_risk_money =
         0.0;

      highest_approved_volume =
         0.0;

      last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return average approved monetary risk.                          |
   //+------------------------------------------------------------------+
   double AverageApprovedRiskMoney()
     {
      if(approved_decisions == 0)
         return(0.0);

      return(
         cumulative_approved_risk_money/
         (double)approved_decisions);
     }

   //+------------------------------------------------------------------+
   //| Return average approved volume.                                 |
   //+------------------------------------------------------------------+
   double AverageApprovedVolume()
     {
      if(approved_decisions == 0)
         return(0.0);

      return(
         cumulative_approved_volume/
         (double)approved_decisions);
     }
  };

//+------------------------------------------------------------------+
//| Public Risk Engine snapshot.                                     |
//+------------------------------------------------------------------+
struct SFTSRiskEngineSnapshot
  {
   string                     symbol;
   ENUM_TIMEFRAMES            timeframe;

   ENUM_FTS_RISK_ENGINE_STATE state;
   ENUM_FTS_RISK_ENGINE_DECISION     latest_decision;

   ulong                      evaluation_cycle;
   ulong                      decision_count;

   datetime                   initialization_time;
   datetime                   last_evaluation_time;
   datetime                   latest_decision_time;

   double                     latest_approved_volume;
   double                     latest_risk_money;
   double                     latest_required_margin;
   double                     current_daily_loss_percent;
   double                     current_drawdown_percent;
   double                     current_portfolio_risk_percent;

   bool                       has_latest_decision;
   bool                       latest_approved;
   bool                       latest_vetoed;
   bool                       configured;
   bool                       initialized;
   bool                       running;
   bool                       operational;
   bool                       valid;

   string                     last_error;

   //+------------------------------------------------------------------+
   //| Reset snapshot.                                                 |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      state =
         FTS_RISK_ENGINE_UNINITIALIZED;

      latest_decision =
         FTS_RISK_DECISION_NONE;

      evaluation_cycle =
         0;

      decision_count =
         0;

      initialization_time =
         0;

      last_evaluation_time =
         0;

      latest_decision_time =
         0;

      latest_approved_volume =
         0.0;

      latest_risk_money =
         0.0;

      latest_required_margin =
         0.0;

      current_daily_loss_percent =
         0.0;

      current_drawdown_percent =
         0.0;

      current_portfolio_risk_percent =
         0.0;

      has_latest_decision =
         false;

      latest_approved =
         false;

      latest_vetoed =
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
//| Convert Risk Engine state to text.                               |
//+------------------------------------------------------------------+
string FTSRiskEngineStateToString(
   const ENUM_FTS_RISK_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_RISK_ENGINE_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_RISK_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_RISK_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_RISK_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_RISK_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_RISK_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_RISK_ENGINE_FAILED:
         return("FAILED");

      case FTS_RISK_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert final Risk decision to text.                             |
//+------------------------------------------------------------------+
string FTSRiskDecisionToString(
   const ENUM_FTS_RISK_ENGINE_DECISION decision)
  {
   switch(decision)
     {
      case FTS_RISK_DECISION_NONE:
         return("NONE");

      case FTS_RISK_DECISION_APPROVED:
         return("APPROVED");

      case FTS_RISK_DECISION_REJECTED:
         return("REJECTED");

      case FTS_RISK_DECISION_VETOED:
         return("VETOED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Risk severity to text.                                   |
//+------------------------------------------------------------------+
string FTSRiskSeverityToString(
   const ENUM_FTS_RISK_SEVERITY severity)
  {
   switch(severity)
     {
      case FTS_RISK_SEVERITY_NONE:
         return("NONE");

      case FTS_RISK_SEVERITY_INFORMATIONAL:
         return("INFORMATIONAL");

      case FTS_RISK_SEVERITY_WARNING:
         return("WARNING");

      case FTS_RISK_SEVERITY_HIGH:
         return("HIGH");

      case FTS_RISK_SEVERITY_CRITICAL:
         return("CRITICAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert rejection reason to text.                               |
//+------------------------------------------------------------------+
string FTSRiskRejectionReasonToString(
   const ENUM_FTS_RISK_REJECTION_REASON reason)
  {
   switch(reason)
     {
      case FTS_RISK_REJECTION_NONE:
         return("NONE");

      case FTS_RISK_REJECTION_INVALID_CONFIGURATION:
         return("INVALID_CONFIGURATION");

      case FTS_RISK_REJECTION_INVALID_ENTRY_CANDIDATE:
         return("INVALID_ENTRY_CANDIDATE");

      case FTS_RISK_REJECTION_ENTRY_NOT_RISK_ELIGIBLE:
         return("ENTRY_NOT_RISK_ELIGIBLE");

      case FTS_RISK_REJECTION_STRUCTURAL_VETO:
         return("STRUCTURAL_VETO");

      case FTS_RISK_REJECTION_ACCOUNT_STATE_INVALID:
         return("ACCOUNT_STATE_INVALID");

      case FTS_RISK_REJECTION_ACCOUNT_TRADING_DISABLED:
         return("ACCOUNT_TRADING_DISABLED");

      case FTS_RISK_REJECTION_TERMINAL_TRADING_DISABLED:
         return("TERMINAL_TRADING_DISABLED");

      case FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED:
         return("SYMBOL_TRADING_DISABLED");

      case FTS_RISK_REJECTION_MARKET_CLOSED:
         return("MARKET_CLOSED");

      case FTS_RISK_REJECTION_INVALID_STOP_DISTANCE:
         return("INVALID_STOP_DISTANCE");

      case FTS_RISK_REJECTION_STOP_TOO_CLOSE:
         return("STOP_TOO_CLOSE");

      case FTS_RISK_REJECTION_STOP_TOO_FAR:
         return("STOP_TOO_FAR");

      case FTS_RISK_REJECTION_RISK_BUDGET_INVALID:
         return("RISK_BUDGET_INVALID");

      case FTS_RISK_REJECTION_POSITION_SIZE_INVALID:
         return("POSITION_SIZE_INVALID");

      case FTS_RISK_REJECTION_VOLUME_BELOW_MINIMUM:
         return("VOLUME_BELOW_MINIMUM");

      case FTS_RISK_REJECTION_VOLUME_ABOVE_MAXIMUM:
         return("VOLUME_ABOVE_MAXIMUM");

      case FTS_RISK_REJECTION_VOLUME_STEP_INVALID:
         return("VOLUME_STEP_INVALID");

      case FTS_RISK_REJECTION_MARGIN_CALCULATION_FAILED:
         return("MARGIN_CALCULATION_FAILED");

      case FTS_RISK_REJECTION_INSUFFICIENT_MARGIN:
         return("INSUFFICIENT_MARGIN");

      case FTS_RISK_REJECTION_FREE_MARGIN_LOW:
         return("FREE_MARGIN_LOW");

      case FTS_RISK_REJECTION_MARGIN_USAGE_HIGH:
         return("MARGIN_USAGE_HIGH");

      case FTS_RISK_REJECTION_DAILY_LOSS_LIMIT:
         return("DAILY_LOSS_LIMIT");

      case FTS_RISK_REJECTION_DRAWDOWN_LIMIT:
         return("DRAWDOWN_LIMIT");

      case FTS_RISK_REJECTION_PORTFOLIO_RISK_LIMIT:
         return("PORTFOLIO_RISK_LIMIT");

      case FTS_RISK_REJECTION_SYMBOL_RISK_LIMIT:
         return("SYMBOL_RISK_LIMIT");

      case FTS_RISK_REJECTION_MAX_POSITIONS:
         return("MAX_POSITIONS");

      case FTS_RISK_REJECTION_MAX_SYMBOL_POSITIONS:
         return("MAX_SYMBOL_POSITIONS");

      case FTS_RISK_REJECTION_MAX_CORRELATED_POSITIONS:
         return("MAX_CORRELATED_POSITIONS");

      case FTS_RISK_REJECTION_MINIMUM_RR_NOT_MET:
         return("MINIMUM_RR_NOT_MET");

      case FTS_RISK_REJECTION_DUPLICATE_APPROVAL:
         return("DUPLICATE_APPROVAL");

      case FTS_RISK_REJECTION_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate one Risk rejection.                                     |
//+------------------------------------------------------------------+
bool FTSValidateRiskRejection(
   SFTSRiskRejection &rejection,
   string            &error_message)
  {
   error_message =
      "";

   if(!rejection.valid)
     {
      error_message =
         "Risk rejection is not marked valid.";

      return(false);
     }

   if(rejection.reason ==
      FTS_RISK_REJECTION_NONE)
     {
      error_message =
         "Risk rejection reason is undefined.";

      return(false);
     }

   if(rejection.severity ==
      FTS_RISK_SEVERITY_NONE)
     {
      error_message =
         "Risk rejection severity is undefined.";

      return(false);
     }

   if(StringLen(
         rejection.message) == 0)
     {
      error_message =
         "Risk rejection message is empty.";

      return(false);
     }

   if(!MathIsValidNumber(
         rejection.observed_value) ||
      !MathIsValidNumber(
         rejection.permitted_value))
     {
      error_message =
         "Risk rejection contains a non-finite value.";

      return(false);
     }

   if(rejection.hard_veto &&
      rejection.severity <
         FTS_RISK_SEVERITY_HIGH)
     {
      error_message =
         "Hard Risk veto must have HIGH or CRITICAL severity.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate account-state contract.                                 |
//+------------------------------------------------------------------+
bool FTSValidateRiskAccountState(
   SFTSRiskAccountState &account_state,
   string               &error_message)
  {
   error_message =
      "";

   if(!account_state.valid)
     {
      error_message =
         "Risk account state is not marked valid.";

      return(false);
     }

   if(account_state.login <= 0)
     {
      error_message =
         "Risk account login is invalid.";

      return(false);
     }

   if(StringLen(
         account_state.currency) == 0)
     {
      error_message =
         "Risk account currency is empty.";

      return(false);
     }

   if(!MathIsValidNumber(
         account_state.balance) ||
      !MathIsValidNumber(
         account_state.equity) ||
      !MathIsValidNumber(
         account_state.margin) ||
      !MathIsValidNumber(
         account_state.free_margin) ||
      account_state.balance <= 0.0 ||
      account_state.equity <= 0.0 ||
      account_state.margin < 0.0)
     {
      error_message =
         "Risk account monetary values are invalid.";

      return(false);
     }

   if(account_state.snapshot_time <= 0)
     {
      error_message =
         "Risk account snapshot time is invalid.";

      return(false);
     }

   if(account_state.daily_start_balance <= 0.0 ||
      account_state.daily_start_equity <= 0.0 ||
      account_state.peak_balance <= 0.0 ||
      account_state.peak_equity <= 0.0)
     {
      error_message =
         "Risk account baseline values are invalid.";

      return(false);
     }

   if(account_state.daily_loss_percent < 0.0 ||
      account_state.drawdown_percent < 0.0 ||
      account_state.margin_usage_percent < 0.0)
     {
      error_message =
         "Risk account percentage metrics cannot be negative.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate broker-constraint contract.                             |
//+------------------------------------------------------------------+
bool FTSValidateRiskBrokerConstraints(
   SFTSRiskBrokerConstraints &constraints,
   string                   &error_message)
  {
   error_message =
      "";

   if(!constraints.valid)
     {
      error_message =
         "Risk broker constraints are not marked valid.";

      return(false);
     }

   if(StringLen(
         constraints.symbol) == 0)
     {
      error_message =
         "Risk broker symbol is empty.";

      return(false);
     }

   if(!MathIsValidNumber(
         constraints.point) ||
      !MathIsValidNumber(
         constraints.tick_size) ||
      !MathIsValidNumber(
         constraints.contract_size) ||
      constraints.point <= 0.0 ||
      constraints.tick_size <= 0.0 ||
      constraints.contract_size <= 0.0)
     {
      error_message =
         "Risk broker pricing contract is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         constraints.volume_min) ||
      !MathIsValidNumber(
         constraints.volume_max) ||
      !MathIsValidNumber(
         constraints.volume_step) ||
      constraints.volume_min <= 0.0 ||
      constraints.volume_max <
         constraints.volume_min ||
      constraints.volume_step <= 0.0)
     {
      error_message =
         "Risk broker volume constraints are invalid.";

      return(false);
     }

   if(constraints.digits < 0 ||
      constraints.digits > 16 ||
      constraints.stops_level_points < 0 ||
      constraints.freeze_level_points < 0)
     {
      error_message =
         "Risk broker integer constraints are invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate exposure-state contract.                               |
//+------------------------------------------------------------------+
bool FTSValidateRiskExposureState(
   SFTSRiskExposureState &exposure,
   string                &error_message)
  {
   error_message =
      "";

   if(!exposure.valid ||
      !exposure.calculated)
     {
      error_message =
         "Risk exposure state is not valid and calculated.";

      return(false);
     }

   if(exposure.total_open_positions < 0 ||
      exposure.symbol_open_positions < 0 ||
      exposure.correlated_open_positions < 0 ||
      exposure.symbol_open_positions >
         exposure.total_open_positions ||
      exposure.correlated_open_positions >
         exposure.total_open_positions)
     {
      error_message =
         "Risk exposure position counters are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         exposure.portfolio_risk_money) ||
      !MathIsValidNumber(
         exposure.portfolio_risk_percent) ||
      !MathIsValidNumber(
         exposure.symbol_risk_money) ||
      !MathIsValidNumber(
         exposure.symbol_risk_percent) ||
      exposure.portfolio_risk_money < 0.0 ||
      exposure.portfolio_risk_percent < 0.0 ||
      exposure.symbol_risk_money < 0.0 ||
      exposure.symbol_risk_percent < 0.0)
     {
      error_message =
         "Risk exposure values are invalid.";

      return(false);
     }

   if(exposure.symbol_risk_money >
         exposure.portfolio_risk_money+
         FTS_RISK_NUMERIC_EPSILON ||
      exposure.symbol_risk_percent >
         exposure.portfolio_risk_percent+
         FTS_RISK_NUMERIC_EPSILON)
     {
      error_message =
         "Symbol risk exceeds portfolio risk.";

      return(false);
     }

   if(exposure.snapshot_time <= 0)
     {
      error_message =
         "Risk exposure snapshot time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate risk-budget contract.                                   |
//+------------------------------------------------------------------+
bool FTSValidateRiskBudget(
   SFTSRiskBudget &budget,
   string         &error_message)
  {
   error_message =
      "";

   if(!budget.valid)
     {
      error_message =
         "Risk budget is not marked valid.";

      return(false);
     }

   if(budget.base <
         FTS_RISK_BASE_BALANCE ||
      budget.base >
         FTS_RISK_BASE_FREE_MARGIN)
     {
      error_message =
         "Risk budget base is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         budget.base_amount) ||
      !MathIsValidNumber(
         budget.requested_risk_percent) ||
      !MathIsValidNumber(
         budget.approved_risk_percent) ||
      !MathIsValidNumber(
         budget.requested_risk_money) ||
      !MathIsValidNumber(
         budget.approved_risk_money) ||
      budget.base_amount <= 0.0 ||
      budget.requested_risk_percent <= 0.0 ||
      budget.approved_risk_percent <= 0.0 ||
      budget.requested_risk_money <= 0.0 ||
      budget.approved_risk_money <= 0.0)
     {
      error_message =
         "Risk budget values are invalid.";

      return(false);
     }

   if(budget.approved_risk_percent >
         budget.requested_risk_percent+
         FTS_RISK_NUMERIC_EPSILON ||
      budget.approved_risk_money >
         budget.requested_risk_money+
         FTS_RISK_NUMERIC_EPSILON)
     {
      error_message =
         "Approved risk budget exceeds requested risk.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate position-size contract.                                 |
//+------------------------------------------------------------------+
bool FTSValidateRiskPositionSize(
   SFTSRiskPositionSize &position_size,
   string               &error_message)
  {
   error_message =
      "";

   if(!position_size.valid ||
      !position_size.volume_valid)
     {
      error_message =
         "Risk position size is not valid.";

      return(false);
     }

   if(!MathIsValidNumber(
         position_size.normalized_volume) ||
      !MathIsValidNumber(
         position_size.monetary_risk) ||
      !MathIsValidNumber(
         position_size.risk_per_lot) ||
      !MathIsValidNumber(
         position_size.stop_distance_price) ||
      !MathIsValidNumber(
         position_size.stop_distance_points) ||
      position_size.normalized_volume <= 0.0 ||
      position_size.monetary_risk <= 0.0 ||
      position_size.risk_per_lot <= 0.0 ||
      position_size.stop_distance_price <= 0.0 ||
      position_size.stop_distance_points <= 0.0)
     {
      error_message =
         "Risk position-size values are invalid.";

      return(false);
     }

   if(position_size.broker_minimum_volume <= 0.0 ||
      position_size.broker_maximum_volume <
         position_size.broker_minimum_volume ||
      position_size.broker_volume_step <= 0.0)
     {
      error_message =
         "Risk position-size broker limits are invalid.";

      return(false);
     }

   if(position_size.normalized_volume+
         FTS_RISK_NUMERIC_EPSILON <
         position_size.broker_minimum_volume ||
      position_size.normalized_volume >
         position_size.broker_maximum_volume+
         FTS_RISK_NUMERIC_EPSILON)
     {
      error_message =
         "Risk position size lies outside broker volume limits.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate margin-result contract.                                 |
//+------------------------------------------------------------------+
bool FTSValidateRiskMarginResult(
   SFTSRiskMarginResult &margin_result,
   string               &error_message)
  {
   error_message =
      "";

   if(!margin_result.valid)
     {
      error_message =
         "Risk margin result is not marked valid.";

      return(false);
     }

   if(!MathIsValidNumber(
         margin_result.required_margin) ||
      !MathIsValidNumber(
         margin_result.free_margin_before) ||
      !MathIsValidNumber(
         margin_result.free_margin_after) ||
      !MathIsValidNumber(
         margin_result.margin_usage_after_percent) ||
      margin_result.required_margin < 0.0 ||
      margin_result.free_margin_before < 0.0 ||
      margin_result.margin_usage_after_percent < 0.0)
     {
      error_message =
         "Risk margin values are invalid.";

      return(false);
     }

   if(margin_result.sufficient_margin &&
      margin_result.free_margin_after < 0.0)
     {
      error_message =
         "Sufficient-margin result has negative remaining free margin.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate loss-limit result.                                      |
//+------------------------------------------------------------------+
bool FTSValidateRiskLossLimitResult(
   SFTSRiskLossLimitResult &loss_result,
   string                  &error_message)
  {
   error_message =
      "";

   if(!loss_result.valid)
     {
      error_message =
         "Risk loss-limit result is not marked valid.";

      return(false);
     }

   if(!MathIsValidNumber(
         loss_result.daily_loss_percent) ||
      !MathIsValidNumber(
         loss_result.drawdown_percent) ||
      !MathIsValidNumber(
         loss_result.maximum_daily_loss_percent) ||
      !MathIsValidNumber(
         loss_result.maximum_drawdown_percent) ||
      loss_result.daily_loss_percent < 0.0 ||
      loss_result.drawdown_percent < 0.0 ||
      loss_result.maximum_daily_loss_percent <= 0.0 ||
      loss_result.maximum_drawdown_percent <= 0.0)
     {
      error_message =
         "Risk loss-limit percentages are invalid.";

      return(false);
     }

   if(loss_result.hard_veto &&
      loss_result.daily_loss_passed &&
      loss_result.drawdown_passed)
     {
      error_message =
         "Risk loss-limit hard veto exists while all limits pass.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete Risk decision.                                 |
//+------------------------------------------------------------------+
bool FTSValidateRiskDecision(
   SFTSRiskEngineDecision &risk_decision,
   string           &error_message)
  {
   error_message =
      "";

   if(!risk_decision.valid)
     {
      error_message =
         "Risk decision is not marked valid.";

      return(false);
     }

   if(risk_decision.decision_id == 0 ||
      risk_decision.candidate_id == 0)
     {
      error_message =
         "Risk decision or candidate identifier is invalid.";

      return(false);
     }

   if(StringLen(
         risk_decision.symbol) == 0 ||
      !FTSIsValidTimeframe(
         risk_decision.timeframe) ||
      !FTSIsValidEntryDirection(
         risk_decision.entry_direction))
     {
      error_message =
         "Risk decision market context is invalid.";

      return(false);
     }

   if(risk_decision.evaluation_time <= 0 ||
      risk_decision.candidate_time <= 0)
     {
      error_message =
         "Risk decision timestamps are invalid.";

      return(false);
     }

   if(risk_decision.rejection_count !=
      ArraySize(
         risk_decision.rejections) ||
      risk_decision.hard_veto_count < 0 ||
      risk_decision.hard_veto_count >
         risk_decision.rejection_count)
     {
      error_message =
         "Risk decision rejection counters are invalid.";

      return(false);
     }

   for(int i = 0;
       i < risk_decision.rejection_count;
       i++)
     {
      string rejection_error =
         "";

      if(!FTSValidateRiskRejection(
            risk_decision.rejections[i],
            rejection_error))
        {
         error_message =
            StringFormat(
               "Risk rejection %d is invalid: %s",
               i,
               rejection_error);

         return(false);
        }
     }

   const int final_flags =
      (risk_decision.approved ? 1 : 0)+
      (risk_decision.rejected ? 1 : 0)+
      (risk_decision.vetoed ? 1 : 0);

   if(final_flags != 1)
     {
      error_message =
         "Risk decision requires exactly one final-state flag.";

      return(false);
     }

   if(risk_decision.approved)
     {
      if(risk_decision.decision !=
            FTS_RISK_DECISION_APPROVED ||
         risk_decision.state !=
            FTS_RISK_DECISION_STATE_APPROVED ||
         risk_decision.hard_veto_count > 0 ||
         risk_decision.rejection_count > 0 ||
         !risk_decision.candidate_valid ||
         !risk_decision.candidate_risk_eligible ||
         !risk_decision.executable_by_risk)
        {
         error_message =
            "Approved Risk decision violates approval constraints.";

         return(false);
        }

      string budget_error =
         "";

      if(!FTSValidateRiskBudget(
            risk_decision.risk_budget,
            budget_error))
        {
         error_message =
            StringFormat(
               "Approved Risk decision budget is invalid: %s",
               budget_error);

         return(false);
        }

      string size_error =
         "";

      if(!FTSValidateRiskPositionSize(
            risk_decision.position_size,
            size_error))
        {
         error_message =
            StringFormat(
               "Approved Risk decision position size is invalid: %s",
               size_error);

         return(false);
        }

      string margin_error =
         "";

      if(!FTSValidateRiskMarginResult(
            risk_decision.margin_result,
            margin_error))
        {
         error_message =
            StringFormat(
               "Approved Risk decision margin result is invalid: %s",
               margin_error);

         return(false);
        }

      string loss_error =
         "";

      if(!FTSValidateRiskLossLimitResult(
            risk_decision.loss_limit_result,
            loss_error))
        {
         error_message =
            StringFormat(
               "Approved Risk decision loss limits are invalid: %s",
               loss_error);

         return(false);
        }
     }

   if(risk_decision.rejected &&
      (risk_decision.decision !=
          FTS_RISK_DECISION_REJECTED ||
       risk_decision.state !=
          FTS_RISK_DECISION_STATE_REJECTED ||
       risk_decision.executable_by_risk))
     {
      error_message =
         "Rejected Risk decision has inconsistent state.";

      return(false);
     }

   if(risk_decision.vetoed &&
      (risk_decision.decision !=
          FTS_RISK_DECISION_VETOED ||
       risk_decision.state !=
          FTS_RISK_DECISION_STATE_VETOED ||
       risk_decision.hard_veto_count < 1 ||
       risk_decision.executable_by_risk))
     {
      error_message =
         "Vetoed Risk decision has inconsistent state.";

      return(false);
     }

   if(risk_decision.IsApproved() &&
      risk_decision.consumed)
     {
      error_message =
         "Consumed Risk decision cannot remain approved for execution.";

      return(false);
     }

   if(StringLen(
         risk_decision.summary) == 0)
     {
      error_message =
         "Risk decision summary is empty.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable Risk decision text.                              |
//+------------------------------------------------------------------+
string FTSRiskDecisionToText(
   SFTSRiskEngineDecision &risk_decision)
  {
   return(
      StringFormat(
         "decision_id=%I64u candidate_id=%I64u symbol=%s timeframe=%s "
         "direction=%s decision=%s state=%d severity=%s "
         "risk_money=%.2f volume=%.4f required_margin=%.2f "
         "daily_loss=%.2f%% drawdown=%.2f%% portfolio_risk=%.2f%% "
         "rejections=%d vetoes=%d approved=%s rejected=%s vetoed=%s "
         "executable_by_risk=%s consumed=%s valid=%s",
         risk_decision.decision_id,
         risk_decision.candidate_id,
         risk_decision.symbol,
         EnumToString(
            risk_decision.timeframe),
         FTSEntryDirectionToString(
            risk_decision.entry_direction),
         FTSRiskDecisionToString(
            risk_decision.decision),
         (int)risk_decision.state,
         FTSRiskSeverityToString(
            risk_decision.highest_severity),
         risk_decision.risk_budget.approved_risk_money,
         risk_decision.position_size.normalized_volume,
         risk_decision.margin_result.required_margin,
         risk_decision.loss_limit_result.daily_loss_percent,
         risk_decision.loss_limit_result.drawdown_percent,
         risk_decision.exposure_state.portfolio_risk_percent,
         risk_decision.rejection_count,
         risk_decision.hard_veto_count,
         risk_decision.approved ?
            "true" :
            "false",
         risk_decision.rejected ?
            "true" :
            "false",
         risk_decision.vetoed ?
            "true" :
            "false",
         risk_decision.executable_by_risk ?
            "true" :
            "false",
         risk_decision.consumed ?
            "true" :
            "false",
         risk_decision.valid ?
            "true" :
            "false"));
  }
  
  //+------------------------------------------------------------------+
//| Return a safe current server-oriented timestamp.                  |
//+------------------------------------------------------------------+
datetime FTSRiskSafeCurrentTime()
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
//| Resolve beginning of the trading day.                             |
//+------------------------------------------------------------------+
datetime FTSRiskTradingDayStart(
   const datetime reference_time)
  {
   if(reference_time <= 0)
      return(0);

   MqlDateTime date_parts;
   ZeroMemory(
      date_parts);

   if(!TimeToStruct(
         reference_time,
         date_parts))
      return(0);

   date_parts.hour =
      0;

   date_parts.min =
      0;

   date_parts.sec =
      0;

   return(
      StructToTime(
         date_parts));
  }

//+------------------------------------------------------------------+
//| Resolve decimal precision required by a volume step.              |
//+------------------------------------------------------------------+
int FTSRiskVolumeDigits(
   const double volume_step)
  {
   if(!MathIsValidNumber(
         volume_step) ||
      volume_step <= 0.0)
      return(2);

   double scaled_step =
      volume_step;

   for(int digits = 0;
       digits <= 8;
       digits++)
     {
      const double rounded_step =
         MathRound(
            scaled_step);

      if(MathAbs(
            scaled_step-
            rounded_step) <=
         FTS_RISK_NUMERIC_EPSILON)
         return(digits);

      scaled_step *=
         10.0;
     }

   return(8);
  }

//+------------------------------------------------------------------+
//| Normalize volume downward to broker step.                         |
//+------------------------------------------------------------------+
double FTSRiskNormalizeVolumeDown(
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
          FTS_RISK_NUMERIC_EPSILON)/
         volume_step);

   const double normalized_volume =
      step_count*
      volume_step;

   return(
      NormalizeDouble(
         normalized_volume,
         FTSRiskVolumeDigits(
            volume_step)));
  }

//+------------------------------------------------------------------+
//| Return whether volume is aligned to broker step.                  |
//+------------------------------------------------------------------+
bool FTSRiskIsVolumeStepAligned(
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
      FTS_RISK_NUMERIC_EPSILON);
  }

//+------------------------------------------------------------------+
//| Live MT5 account-state provider.                                  |
//+------------------------------------------------------------------+
class CFTSRiskAccountStateProvider
  {
private:
   double              m_daily_start_balance;
   double              m_daily_start_equity;

   double              m_peak_balance;
   double              m_peak_equity;

   datetime            m_trading_day_start;
   datetime            m_last_snapshot_time;

   SFTSRiskAccountState m_latest_state;

   bool                m_initialized;

   //+------------------------------------------------------------------+
   //| Reset day-specific baselines only. Does NOT touch the tracked   |
   //| peak -- REM-P13-002: peak_balance/peak_equity are the account's |
   //| all-time high since this provider started tracking (or since a |
   //| persisted high was restored via SetPeakState()), independent   |
   //| of trading-day boundaries. maximum_drawdown_percent is a       |
   //| distinct, intentionally separate control from                 |
   //| maximum_daily_loss_percent (which IS scoped to daily_start_*), |
   //| confirmed by SetDailyBaselines() below already ratcheting peak |
   //| upward rather than ever resetting it -- the account's peak     |
   //| must never regress merely because a new trading day began.     |
   //+------------------------------------------------------------------+
   void ResetDailyBaseline(
      const datetime trading_day_start,
      const double   current_balance,
      const double   current_equity)
     {
      m_trading_day_start =
         trading_day_start;

      m_daily_start_balance =
         current_balance;

      m_daily_start_equity =
         current_equity;
     }

   //+------------------------------------------------------------------+
   //| Update peak balance and equity.                                 |
   //+------------------------------------------------------------------+
   void UpdatePeaks(
      const double current_balance,
      const double current_equity)
     {
      if(current_balance >
         m_peak_balance)
         m_peak_balance =
            current_balance;

      if(current_equity >
         m_peak_equity)
         m_peak_equity =
            current_equity;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskAccountStateProvider()
     {
      m_daily_start_balance =
         0.0;

      m_daily_start_equity =
         0.0;

      m_peak_balance =
         0.0;

      m_peak_equity =
         0.0;

      m_trading_day_start =
         0;

      m_last_snapshot_time =
         0;

      m_latest_state.Reset();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize provider from current account state.                 |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Account-State Provider is already initialized.";

         return(false);
        }

      const datetime current_time =
         FTSRiskSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Risk account snapshot time.";

         return(false);
        }

      const double balance =
         AccountInfoDouble(
            ACCOUNT_BALANCE);

      const double equity =
         AccountInfoDouble(
            ACCOUNT_EQUITY);

      if(!MathIsValidNumber(
            balance) ||
         !MathIsValidNumber(
            equity) ||
         balance <= 0.0 ||
         equity <= 0.0)
        {
         error_message =
            "Unable to initialize Risk account baselines from invalid balance or equity.";

         return(false);
        }

      const datetime trading_day_start =
         FTSRiskTradingDayStart(
            current_time);

      if(trading_day_start <= 0)
        {
         error_message =
            "Unable to resolve Risk trading-day start.";

         return(false);
        }

      ResetDailyBaseline(
         trading_day_start,
         balance,
         equity);

      // One-time peak bootstrap: this provider has no persisted history yet, so the peak starts
      // at the current account values. A caller with a real historical high should immediately
      // follow Initialize() with SetPeakState() to restore it -- see REM-P13-002.
      m_peak_balance =
         balance;

      m_peak_equity =
         equity;

      m_last_snapshot_time =
         0;

      m_latest_state.Reset();

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Capture current live account state.                             |
   //+------------------------------------------------------------------+
   bool Capture(
      SFTSRiskAccountState &account_state,
      string               &error_message)
     {
      account_state.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Account-State Provider is not initialized.";

         account_state.error_message =
            error_message;

         return(false);
        }

      const datetime snapshot_time =
         FTSRiskSafeCurrentTime();

      if(snapshot_time <= 0)
        {
         error_message =
            "Unable to resolve Risk account snapshot time.";

         account_state.error_message =
            error_message;

         return(false);
        }

      const long login =
         AccountInfoInteger(
            ACCOUNT_LOGIN);

      const string currency =
         AccountInfoString(
            ACCOUNT_CURRENCY);

      const double balance =
         AccountInfoDouble(
            ACCOUNT_BALANCE);

      const double equity =
         AccountInfoDouble(
            ACCOUNT_EQUITY);

      const double profit =
         AccountInfoDouble(
            ACCOUNT_PROFIT);

      const double credit =
         AccountInfoDouble(
            ACCOUNT_CREDIT);

      const double margin =
         AccountInfoDouble(
            ACCOUNT_MARGIN);

      const double free_margin =
         AccountInfoDouble(
            ACCOUNT_MARGIN_FREE);

      const double margin_level =
         AccountInfoDouble(
            ACCOUNT_MARGIN_LEVEL);

      if(login <= 0 ||
         StringLen(
            currency) == 0 ||
         !MathIsValidNumber(
            balance) ||
         !MathIsValidNumber(
            equity) ||
         !MathIsValidNumber(
            profit) ||
         !MathIsValidNumber(
            credit) ||
         !MathIsValidNumber(
            margin) ||
         !MathIsValidNumber(
            free_margin) ||
         !MathIsValidNumber(
            margin_level) ||
         balance <= 0.0 ||
         equity <= 0.0 ||
         margin < 0.0)
        {
         error_message =
            "Live Risk account data is invalid.";

         account_state.error_message =
            error_message;

         return(false);
        }

      const datetime current_day_start =
         FTSRiskTradingDayStart(
            snapshot_time);

      if(current_day_start <= 0)
        {
         error_message =
            "Unable to resolve current Risk trading day.";

         account_state.error_message =
            error_message;

         return(false);
        }

      if(current_day_start !=
         m_trading_day_start)
        {
         // REM-P13-002: only the daily baseline resets on a trading-day rollover. The tracked
         // peak is intentionally NOT touched here -- it is an all-time high, independent of
         // calendar-day boundaries, and must only ever move via UpdatePeaks() below (never down).
         ResetDailyBaseline(
            current_day_start,
            balance,
            equity);
        }

      UpdatePeaks(
         balance,
         equity);

      const double daily_loss_money =
         MathMax(
            0.0,
            m_daily_start_equity-
            equity);

      const double daily_loss_percent =
         m_daily_start_equity > 0.0 ?
         daily_loss_money/
         m_daily_start_equity*
         100.0 :
         0.0;

      const double drawdown_money =
         MathMax(
            0.0,
            m_peak_equity-
            equity);

      const double drawdown_percent =
         m_peak_equity > 0.0 ?
         drawdown_money/
         m_peak_equity*
         100.0 :
         0.0;

      const double margin_usage_percent =
         equity > 0.0 ?
         margin/
         equity*
         100.0 :
         0.0;

      account_state.login =
         login;

      account_state.currency =
         currency;

      account_state.balance =
         balance;

      account_state.equity =
         equity;

      account_state.profit =
         profit;

      account_state.credit =
         credit;

      account_state.margin =
         margin;

      account_state.free_margin =
         free_margin;

      account_state.margin_level =
         margin_level;

      account_state.daily_start_balance =
         m_daily_start_balance;

      account_state.daily_start_equity =
         m_daily_start_equity;

      account_state.peak_balance =
         m_peak_balance;

      account_state.peak_equity =
         m_peak_equity;

      account_state.daily_loss_money =
         daily_loss_money;

      account_state.daily_loss_percent =
         daily_loss_percent;

      account_state.drawdown_money =
         drawdown_money;

      account_state.drawdown_percent =
         drawdown_percent;

      account_state.margin_usage_percent =
         margin_usage_percent;

      account_state.snapshot_time =
         snapshot_time;

      account_state.trading_day_start =
         m_trading_day_start;

      account_state.account_trade_allowed =
         (bool)AccountInfoInteger(
            ACCOUNT_TRADE_ALLOWED);

      account_state.expert_trade_allowed =
         (bool)AccountInfoInteger(
            ACCOUNT_TRADE_EXPERT);

      account_state.terminal_trade_allowed =
         (bool)TerminalInfoInteger(
            TERMINAL_TRADE_ALLOWED);

      account_state.connected =
         (bool)TerminalInfoInteger(
            TERMINAL_CONNECTED);

      account_state.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateRiskAccountState(
            account_state,
            validation_error))
        {
         account_state.valid =
            false;

         account_state.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      m_latest_state =
         account_state;

      m_last_snapshot_time =
         snapshot_time;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Override daily baselines for restored session state.            |
   //+------------------------------------------------------------------+
   bool SetDailyBaselines(
      const datetime trading_day_start,
      const double   daily_start_balance,
      const double   daily_start_equity,
      string        &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Account-State Provider is not initialized.";

         return(false);
        }

      if(trading_day_start <= 0 ||
         !MathIsValidNumber(
            daily_start_balance) ||
         !MathIsValidNumber(
            daily_start_equity) ||
         daily_start_balance <= 0.0 ||
         daily_start_equity <= 0.0)
        {
         error_message =
            "Risk daily baseline override is invalid.";

         return(false);
        }

      m_trading_day_start =
         trading_day_start;

      m_daily_start_balance =
         daily_start_balance;

      m_daily_start_equity =
         daily_start_equity;

      if(m_peak_balance <
         daily_start_balance)
         m_peak_balance =
            daily_start_balance;

      if(m_peak_equity <
         daily_start_equity)
         m_peak_equity =
            daily_start_equity;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Override peak state for persistence restoration.                |
   //+------------------------------------------------------------------+
   bool SetPeakState(
      const double peak_balance,
      const double peak_equity,
      string      &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Account-State Provider is not initialized.";

         return(false);
        }

      if(!MathIsValidNumber(
            peak_balance) ||
         !MathIsValidNumber(
            peak_equity) ||
         peak_balance <= 0.0 ||
         peak_equity <= 0.0)
        {
         error_message =
            "Risk peak-state override is invalid.";

         return(false);
        }

      m_peak_balance =
         peak_balance;

      m_peak_equity =
         peak_equity;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest captured state.                                   |
   //+------------------------------------------------------------------+
   bool GetLatest(
      SFTSRiskAccountState &account_state,
      string               &error_message)
     {
      account_state.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Account-State Provider is not initialized.";

         return(false);
        }

      if(!m_latest_state.valid)
        {
         error_message =
            "No valid Risk account snapshot is available.";

         return(false);
        }

      account_state =
         m_latest_state;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down provider.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_daily_start_balance =
         0.0;

      m_daily_start_equity =
         0.0;

      m_peak_balance =
         0.0;

      m_peak_equity =
         0.0;

      m_trading_day_start =
         0;

      m_last_snapshot_time =
         0;

      m_latest_state.Reset();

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

   //+------------------------------------------------------------------+
   //| Return current trading-day start.                               |
   //+------------------------------------------------------------------+
   datetime TradingDayStart()
     {
      return(m_trading_day_start);
     }

   //+------------------------------------------------------------------+
   //| Return last snapshot time.                                      |
   //+------------------------------------------------------------------+
   datetime LastSnapshotTime()
     {
      return(m_last_snapshot_time);
     }
  };

//+------------------------------------------------------------------+
//| Institutional account-state validator.                           |
//+------------------------------------------------------------------+
class CFTSRiskAccountValidator
  {
private:
   SFTSRiskEngineConfig m_config;
   bool                 m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskAccountValidator()
     {
      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize validator.                                          |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRiskEngineConfig &configuration,
      string               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Account Validator is already initialized.";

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
   //| Validate account state and permissions.                         |
   //+------------------------------------------------------------------+
   bool Validate(
      SFTSRiskAccountState &account_state,
      SFTSRiskRejection    &rejection,
      string               &error_message)
     {
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Account Validator is not initialized.";

         return(false);
        }

      string state_error =
         "";

      if(!FTSValidateRiskAccountState(
            account_state,
            state_error))
        {
         rejection.reason =
            FTS_RISK_REJECTION_ACCOUNT_STATE_INVALID;

         rejection.severity =
            FTS_RISK_SEVERITY_CRITICAL;

         rejection.message =
            StringFormat(
               "Risk account state is invalid: %s",
               state_error);

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!account_state.connected)
        {
         rejection.reason =
            FTS_RISK_REJECTION_ACCOUNT_STATE_INVALID;

         rejection.severity =
            FTS_RISK_SEVERITY_CRITICAL;

         rejection.message =
            "Trading terminal is disconnected from the broker.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!account_state.account_trade_allowed)
        {
         rejection.reason =
            FTS_RISK_REJECTION_ACCOUNT_TRADING_DISABLED;

         rejection.severity =
            FTS_RISK_SEVERITY_CRITICAL;

         rejection.message =
            "Trading is disabled for the current account.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!account_state.expert_trade_allowed)
        {
         rejection.reason =
            FTS_RISK_REJECTION_ACCOUNT_TRADING_DISABLED;

         rejection.severity =
            FTS_RISK_SEVERITY_CRITICAL;

         rejection.message =
            "Expert Advisor trading is disabled for the current account.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!account_state.terminal_trade_allowed)
        {
         rejection.reason =
            FTS_RISK_REJECTION_TERMINAL_TRADING_DISABLED;

         rejection.severity =
            FTS_RISK_SEVERITY_CRITICAL;

         rejection.message =
            "Automated trading is disabled in the terminal.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(account_state.balance <= 0.0 ||
         account_state.equity <= 0.0 ||
         account_state.free_margin < 0.0)
        {
         rejection.reason =
            FTS_RISK_REJECTION_ACCOUNT_STATE_INVALID;

         rejection.severity =
            FTS_RISK_SEVERITY_CRITICAL;

         rejection.message =
            "Account balance, equity, or free margin is unsafe.";

         rejection.observed_value =
            account_state.equity;

         rejection.permitted_value =
            0.0;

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
   //| Shut down validator.                                            |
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
//| Institutional monetary risk-budget calculator.                  |
//+------------------------------------------------------------------+
class CFTSRiskBudgetCalculator
  {
private:
   SFTSRiskEngineConfig m_config;
   bool                 m_initialized;

   //+------------------------------------------------------------------+
   //| Resolve configured risk-base amount.                            |
   //+------------------------------------------------------------------+
   bool ResolveBaseAmount(
      SFTSRiskAccountState &account_state,
      double               &base_amount,
      string               &error_message)
     {
      base_amount =
         0.0;

      error_message =
         "";

      switch(m_config.risk_base)
        {
         case FTS_RISK_BASE_BALANCE:
           {
            base_amount =
               account_state.balance;

            return(true);
           }

         case FTS_RISK_BASE_EQUITY:
           {
            base_amount =
               account_state.equity;

            return(true);
           }

         case FTS_RISK_BASE_FREE_MARGIN:
           {
            base_amount =
               account_state.free_margin;

            return(true);
           }
        }

      error_message =
         "Configured Risk base is unsupported.";

      return(false);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskBudgetCalculator()
     {
      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize calculator.                                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRiskEngineConfig &configuration,
      string               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Budget Calculator is already initialized.";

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
   //| Calculate monetary risk budget.                                |
   //+------------------------------------------------------------------+
   bool Calculate(
      SFTSRiskAccountState &account_state,
      SFTSRiskBudget       &budget,
      string               &error_message)
     {
      budget.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Budget Calculator is not initialized.";

         budget.error_message =
            error_message;

         return(false);
        }

      string account_error =
         "";

      if(!FTSValidateRiskAccountState(
            account_state,
            account_error))
        {
         error_message =
            StringFormat(
               "Risk budget account state is invalid: %s",
               account_error);

         budget.error_message =
            error_message;

         return(false);
        }

      double base_amount =
         0.0;

      if(!ResolveBaseAmount(
            account_state,
            base_amount,
            error_message))
        {
         budget.error_message =
            error_message;

         return(false);
        }

      if(!MathIsValidNumber(
            base_amount) ||
         base_amount <= 0.0)
        {
         error_message =
            "Risk budget base amount is invalid.";

         budget.error_message =
            error_message;

         return(false);
        }

      double requested_risk_percent =
         m_config.risk_per_trade_percent;

      double requested_risk_money =
         base_amount*
         requested_risk_percent/
         100.0;

      if(m_config.position_size_method ==
         FTS_POSITION_SIZE_FIXED_MONETARY_RISK)
        {
         requested_risk_money =
            m_config.fixed_monetary_risk;

         requested_risk_percent =
            requested_risk_money/
            base_amount*
            100.0;
        }

      if(!MathIsValidNumber(
            requested_risk_percent) ||
         !MathIsValidNumber(
            requested_risk_money) ||
         requested_risk_percent <= 0.0 ||
         requested_risk_money <= 0.0)
        {
         error_message =
            "Requested monetary Risk budget is invalid.";

         budget.error_message =
            error_message;

         return(false);
        }

      double approved_risk_percent =
         requested_risk_percent;

      double approved_risk_money =
         requested_risk_money;

      bool capped =
         false;

      if(approved_risk_percent >
         m_config.maximum_symbol_risk_percent)
        {
         approved_risk_percent =
            m_config.maximum_symbol_risk_percent;

         approved_risk_money =
            base_amount*
            approved_risk_percent/
            100.0;

         capped =
            true;
        }

      if(approved_risk_percent >
         m_config.maximum_portfolio_risk_percent)
        {
         approved_risk_percent =
            m_config.maximum_portfolio_risk_percent;

         approved_risk_money =
            base_amount*
            approved_risk_percent/
            100.0;

         capped =
            true;
        }

      if(!MathIsValidNumber(
            approved_risk_money) ||
         approved_risk_money <= 0.0)
        {
         error_message =
            "Approved monetary Risk budget is invalid.";

         budget.error_message =
            error_message;

         return(false);
        }

      budget.base =
         m_config.risk_base;

      budget.base_amount =
         base_amount;

      budget.requested_risk_percent =
         requested_risk_percent;

      budget.approved_risk_percent =
         approved_risk_percent;

      budget.requested_risk_money =
         requested_risk_money;

      budget.approved_risk_money =
         approved_risk_money;

      budget.capped =
         capped;

      budget.explanation =
         StringFormat(
            "base=%.2f requested=%.4f%% requested_money=%.2f approved=%.4f%% approved_money=%.2f capped=%s",
            budget.base_amount,
            budget.requested_risk_percent,
            budget.requested_risk_money,
            budget.approved_risk_percent,
            budget.approved_risk_money,
            budget.capped ?
               "true" :
               "false");

      budget.valid =
         true;

      if(!FTSValidateRiskBudget(
            budget,
            error_message))
        {
         budget.valid =
            false;

         budget.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down calculator.                                          |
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
//| Broker-aware institutional position sizer.                       |
//+------------------------------------------------------------------+
class CFTSRiskPositionSizer
  {
private:
   string              m_symbol;
   SFTSRiskEngineConfig m_config;
   bool                m_initialized;

   //+------------------------------------------------------------------+
   //| Validate Entry Candidate for sizing.                            |
   //+------------------------------------------------------------------+
   bool ValidateCandidate(
      SFTSEntryCandidate &candidate,
      string             &error_message)
     {
      error_message =
         "";

      string candidate_error =
         "";

      if(!FTSValidateEntryCandidate(
            candidate,
            candidate_error))
        {
         error_message =
            StringFormat(
               "Entry Candidate is invalid for position sizing: %s",
               candidate_error);

         return(false);
        }

      if(candidate.symbol !=
         m_symbol)
        {
         error_message =
            "Entry Candidate symbol does not match Position Sizer symbol.";

         return(false);
        }

      if(m_config.require_risk_eligible_entry &&
         !candidate.IsRiskEligible())
        {
         error_message =
            "Entry Candidate is not risk-eligible.";

         return(false);
        }

      if(m_config.reject_structural_veto &&
         (candidate.confirmation.structural_veto ||
          candidate.hard_veto_count > 0))
        {
         error_message =
            "Entry Candidate contains a structural or hard veto.";

         return(false);
        }

      if(m_config.require_structural_stop &&
         !candidate.stop_loss.structurally_anchored)
        {
         error_message =
            "Position sizing requires a structurally anchored stop loss.";

         return(false);
        }

      if(candidate.entry_price.calculated_price <= 0.0 ||
         candidate.stop_loss.calculated_price <= 0.0)
        {
         error_message =
            "Entry Candidate price geometry is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve trade order type from Entry direction.                  |
   //+------------------------------------------------------------------+
   bool ResolveOrderType(
      const ENUM_FTS_ENTRY_DIRECTION direction,
      ENUM_ORDER_TYPE                &order_type,
      string                         &error_message)
     {
      error_message =
         "";

      if(direction ==
         FTS_ENTRY_BUY)
        {
         order_type =
            ORDER_TYPE_BUY;

         return(true);
        }

      if(direction ==
         FTS_ENTRY_SELL)
        {
         order_type =
            ORDER_TYPE_SELL;

         return(true);
        }

      error_message =
         "Entry direction cannot be converted to an order type.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Calculate one-lot monetary risk through broker conversion.      |
   //+------------------------------------------------------------------+
   bool CalculateRiskPerLot(
      SFTSEntryCandidate       &candidate,
      double                  &risk_per_lot,
      string                  &error_message)
     {
      risk_per_lot =
         0.0;

      error_message =
         "";

      ENUM_ORDER_TYPE order_type =
         ORDER_TYPE_BUY;

      if(!ResolveOrderType(
            candidate.direction,
            order_type,
            error_message))
         return(false);

      double calculated_profit =
         0.0;

      ResetLastError();

      const bool calculated =
         OrderCalcProfit(
            order_type,
            m_symbol,
            1.0,
            candidate.entry_price.calculated_price,
            candidate.stop_loss.calculated_price,
            calculated_profit);

      if(!calculated)
        {
         error_message =
            StringFormat(
               "OrderCalcProfit failed for one-lot Risk calculation. Error=%d.",
               GetLastError());

         return(false);
        }

      risk_per_lot =
         MathAbs(
            calculated_profit);

      if(!MathIsValidNumber(
            risk_per_lot) ||
         risk_per_lot <= 0.0)
        {
         error_message =
            "Calculated one-lot monetary Risk is invalid.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Calculate actual monetary risk for normalized volume.           |
   //+------------------------------------------------------------------+
   bool CalculateActualRisk(
      SFTSEntryCandidate       &candidate,
      const double             normalized_volume,
      double                  &actual_risk_money,
      string                  &error_message)
     {
      actual_risk_money =
         0.0;

      error_message =
         "";

      ENUM_ORDER_TYPE order_type =
         ORDER_TYPE_BUY;

      if(!ResolveOrderType(
            candidate.direction,
            order_type,
            error_message))
         return(false);

      double calculated_profit =
         0.0;

      ResetLastError();

      const bool calculated =
         OrderCalcProfit(
            order_type,
            m_symbol,
            normalized_volume,
            candidate.entry_price.calculated_price,
            candidate.stop_loss.calculated_price,
            calculated_profit);

      if(!calculated)
        {
         error_message =
            StringFormat(
               "OrderCalcProfit failed for normalized-volume Risk calculation. Error=%d.",
               GetLastError());

         return(false);
        }

      actual_risk_money =
         MathAbs(
            calculated_profit);

      if(!MathIsValidNumber(
            actual_risk_money) ||
         actual_risk_money <= 0.0)
        {
         error_message =
            "Normalized-volume monetary Risk is invalid.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskPositionSizer()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize Position Sizer.                                     |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string          symbol,
      SFTSRiskEngineConfig &configuration,
      string               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Position Sizer is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Risk Position Sizer symbol cannot be empty.";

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
   //| Calculate broker-compliant position size.                       |
   //+------------------------------------------------------------------+
   bool Calculate(
      SFTSEntryCandidate        &candidate,
      SFTSRiskBrokerConstraints &constraints,
      SFTSRiskBudget            &budget,
      SFTSRiskPositionSize      &position_size,
      string                    &error_message)
     {
      position_size.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Position Sizer is not initialized.";

         position_size.error_message =
            error_message;

         return(false);
        }

      if(!ValidateCandidate(
            candidate,
            error_message))
        {
         position_size.error_message =
            error_message;

         return(false);
        }

      string constraints_error =
         "";

      if(!FTSValidateRiskBrokerConstraints(
            constraints,
            constraints_error))
        {
         error_message =
            StringFormat(
               "Broker constraints are invalid for position sizing: %s",
               constraints_error);

         position_size.error_message =
            error_message;

         return(false);
        }

      if(constraints.symbol !=
         m_symbol)
        {
         error_message =
            "Broker constraints symbol does not match Position Sizer symbol.";

         position_size.error_message =
            error_message;

         return(false);
        }

      string budget_error =
         "";

      if(!FTSValidateRiskBudget(
            budget,
            budget_error))
        {
         error_message =
            StringFormat(
               "Risk budget is invalid for position sizing: %s",
               budget_error);

         position_size.error_message =
            error_message;

         return(false);
        }

      const double stop_distance_price =
         MathAbs(
            candidate.entry_price.calculated_price-
            candidate.stop_loss.calculated_price);

      const double stop_distance_points =
         stop_distance_price/
         constraints.point;

      if(!MathIsValidNumber(
            stop_distance_price) ||
         !MathIsValidNumber(
            stop_distance_points) ||
         stop_distance_price <= 0.0 ||
         stop_distance_points <= 0.0)
        {
         error_message =
            "Position Sizer received invalid stop-loss distance.";

         position_size.error_message =
            error_message;

         return(false);
        }

      if(stop_distance_points+
            FTS_RISK_NUMERIC_EPSILON <
         (double)m_config.minimum_stop_distance_points)
        {
         error_message =
            StringFormat(
               "Stop distance %.2f points is below configured minimum %d.",
               stop_distance_points,
               m_config.minimum_stop_distance_points);

         position_size.error_message =
            error_message;

         return(false);
        }

      if(stop_distance_points >
         (double)m_config.maximum_stop_distance_points+
         FTS_RISK_NUMERIC_EPSILON)
        {
         error_message =
            StringFormat(
               "Stop distance %.2f points exceeds configured maximum %d.",
               stop_distance_points,
               m_config.maximum_stop_distance_points);

         position_size.error_message =
            error_message;

         return(false);
        }

      if(constraints.stops_level_points > 0 &&
         stop_distance_points+
            FTS_RISK_NUMERIC_EPSILON <
         (double)constraints.stops_level_points)
        {
         error_message =
            StringFormat(
               "Stop distance %.2f points is below broker minimum %d.",
               stop_distance_points,
               constraints.stops_level_points);

         position_size.error_message =
            error_message;

         return(false);
        }

      double risk_per_lot =
         0.0;

      if(!CalculateRiskPerLot(
            candidate,
            risk_per_lot,
            error_message))
        {
         position_size.error_message =
            error_message;

         return(false);
        }

      double requested_volume =
         0.0;

      if(m_config.position_size_method ==
         FTS_POSITION_SIZE_FIXED_LOT)
        {
         requested_volume =
            m_config.fixed_lot_size;
        }
      else
        {
         requested_volume =
            budget.approved_risk_money/
            risk_per_lot;
        }

      if(!MathIsValidNumber(
            requested_volume) ||
         requested_volume <= 0.0)
        {
         error_message =
            "Raw calculated Risk position volume is invalid.";

         position_size.error_message =
            error_message;

         return(false);
        }

      double bounded_volume =
         requested_volume;

      bool minimum_applied =
         false;

      bool maximum_applied =
         false;

      if(bounded_volume+
            FTS_RISK_NUMERIC_EPSILON <
         constraints.volume_min)
        {
         if(m_config.reject_volume_below_minimum)
           {
            error_message =
               StringFormat(
                  "Calculated volume %.8f is below broker minimum %.8f.",
                  bounded_volume,
                  constraints.volume_min);

            position_size.error_message =
               error_message;

            return(false);
           }

         bounded_volume =
            constraints.volume_min;

         minimum_applied =
            true;
        }

      if(bounded_volume >
         constraints.volume_max+
         FTS_RISK_NUMERIC_EPSILON)
        {
         if(!m_config.cap_volume_to_broker_maximum)
           {
            error_message =
               StringFormat(
                  "Calculated volume %.8f exceeds broker maximum %.8f.",
                  bounded_volume,
                  constraints.volume_max);

            position_size.error_message =
               error_message;

            return(false);
           }

         bounded_volume =
            constraints.volume_max;

         maximum_applied =
            true;
        }

      double normalized_volume =
         bounded_volume;

      bool step_normalized =
         false;

      if(m_config.normalize_volume_to_step)
        {
         normalized_volume =
            FTSRiskNormalizeVolumeDown(
               bounded_volume,
               constraints.volume_step);

         step_normalized =
            MathAbs(
               normalized_volume-
               bounded_volume) >
            FTS_RISK_NUMERIC_EPSILON;
        }

      if(!MathIsValidNumber(
            normalized_volume) ||
         normalized_volume <= 0.0)
        {
         error_message =
            "Broker-step normalization produced an invalid position volume.";

         position_size.error_message =
            error_message;

         return(false);
        }

      if(normalized_volume+
            FTS_RISK_NUMERIC_EPSILON <
         constraints.volume_min)
        {
         error_message =
            StringFormat(
               "Normalized volume %.8f lies below broker minimum %.8f.",
               normalized_volume,
               constraints.volume_min);

         position_size.error_message =
            error_message;

         return(false);
        }

      if(normalized_volume >
         constraints.volume_max+
         FTS_RISK_NUMERIC_EPSILON)
        {
         error_message =
            StringFormat(
               "Normalized volume %.8f exceeds broker maximum %.8f.",
               normalized_volume,
               constraints.volume_max);

         position_size.error_message =
            error_message;

         return(false);
        }

      if(m_config.normalize_volume_to_step &&
         !FTSRiskIsVolumeStepAligned(
            normalized_volume,
            constraints.volume_step))
        {
         error_message =
            "Normalized position volume is not aligned to broker volume step.";

         position_size.error_message =
            error_message;

         return(false);
        }

      double actual_risk_money =
         0.0;

      if(!CalculateActualRisk(
            candidate,
            normalized_volume,
            actual_risk_money,
            error_message))
        {
         position_size.error_message =
            error_message;

         return(false);
        }

      if(m_config.position_size_method !=
            FTS_POSITION_SIZE_FIXED_LOT &&
         actual_risk_money >
            budget.approved_risk_money+
            FTS_RISK_NUMERIC_EPSILON)
        {
         error_message =
            StringFormat(
               "Normalized monetary Risk %.8f exceeds approved budget %.8f.",
               actual_risk_money,
               budget.approved_risk_money);

         position_size.error_message =
            error_message;

         return(false);
        }

      if(m_config.position_size_method ==
            FTS_POSITION_SIZE_FIXED_LOT &&
         actual_risk_money >
            budget.approved_risk_money+
            FTS_RISK_NUMERIC_EPSILON)
        {
         error_message =
            StringFormat(
               "Fixed lot monetary Risk %.8f exceeds approved budget %.8f.",
               actual_risk_money,
               budget.approved_risk_money);

         position_size.error_message =
            error_message;

         return(false);
        }

      position_size.method =
         m_config.position_size_method;

      position_size.requested_volume =
         requested_volume;

      position_size.calculated_volume =
         bounded_volume;

      position_size.normalized_volume =
         normalized_volume;

      position_size.monetary_risk =
         actual_risk_money;

      position_size.risk_per_lot =
         risk_per_lot;

      position_size.stop_distance_price =
         stop_distance_price;

      position_size.stop_distance_points =
         stop_distance_points;

      position_size.broker_minimum_volume =
         constraints.volume_min;

      position_size.broker_maximum_volume =
         constraints.volume_max;

      position_size.broker_volume_step =
         constraints.volume_step;

      position_size.minimum_applied =
         minimum_applied;

      position_size.maximum_applied =
         maximum_applied;

      position_size.step_normalized =
         step_normalized;

      position_size.volume_valid =
         true;

      position_size.explanation =
         StringFormat(
            "method=%d requested=%.8f bounded=%.8f normalized=%.8f risk_per_lot=%.2f actual_risk=%.2f stop_points=%.2f min_applied=%s max_applied=%s step_normalized=%s",
            (int)position_size.method,
            position_size.requested_volume,
            position_size.calculated_volume,
            position_size.normalized_volume,
            position_size.risk_per_lot,
            position_size.monetary_risk,
            position_size.stop_distance_points,
            position_size.minimum_applied ?
               "true" :
               "false",
            position_size.maximum_applied ?
               "true" :
               "false",
            position_size.step_normalized ?
               "true" :
               "false");

      position_size.valid =
         true;

      if(!FTSValidateRiskPositionSize(
            position_size,
            error_message))
        {
         position_size.valid =
            false;

         position_size.volume_valid =
            false;

         position_size.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down Position Sizer.                                      |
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
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };
  
  //+------------------------------------------------------------------+
//| Return seconds elapsed since midnight.                            |
//+------------------------------------------------------------------+
int FTSRiskSecondsOfDay(
   const datetime value)
  {
   if(value <= 0)
      return(-1);

   MqlDateTime parts;
   ZeroMemory(parts);

   if(!TimeToStruct(value,parts))
      return(-1);

   return(
      parts.hour*3600+
      parts.min*60+
      parts.sec);
  }

//+------------------------------------------------------------------+
//| Return whether one time lies within a broker session.             |
//+------------------------------------------------------------------+
bool FTSRiskTimeWithinSession(
   const int current_seconds,
   const int session_from_seconds,
   const int session_to_seconds)
  {
   if(current_seconds < 0 ||
      session_from_seconds < 0 ||
      session_to_seconds < 0)
      return(false);

   if(session_from_seconds ==
      session_to_seconds)
      return(true);

   if(session_from_seconds <
      session_to_seconds)
     {
      return(
         current_seconds >=
            session_from_seconds &&
         current_seconds <
            session_to_seconds);
     }

   return(
      current_seconds >=
         session_from_seconds ||
      current_seconds <
         session_to_seconds);
  }

//+------------------------------------------------------------------+
//| Return whether current symbol trading session is open.            |
//+------------------------------------------------------------------+
bool FTSRiskIsTradingSessionOpen(
   const string   symbol,
   const datetime reference_time,
   string        &error_message)
  {
   error_message =
      "";

   if(StringLen(symbol) == 0 ||
      reference_time <= 0)
     {
      error_message =
         "Trading-session symbol or reference time is invalid.";

      return(false);
     }

   MqlDateTime reference_parts;
   ZeroMemory(reference_parts);

   if(!TimeToStruct(
         reference_time,
         reference_parts))
     {
      error_message =
         "Unable to decompose trading-session reference time.";

      return(false);
     }

   const ENUM_DAY_OF_WEEK day_of_week =
      (ENUM_DAY_OF_WEEK)reference_parts.day_of_week;

   const int current_seconds =
      reference_parts.hour*3600+
      reference_parts.min*60+
      reference_parts.sec;

   bool session_record_found =
      false;

   for(uint session_index = 0;
       session_index < 32;
       session_index++)
     {
      datetime session_from =
         0;

      datetime session_to =
         0;

      ResetLastError();

      if(!SymbolInfoSessionTrade(
            symbol,
            day_of_week,
            session_index,
            session_from,
            session_to))
        {
         break;
        }

      session_record_found =
         true;

      const int from_seconds =
         FTSRiskSecondsOfDay(
            session_from);

      const int to_seconds =
         FTSRiskSecondsOfDay(
            session_to);

      if(FTSRiskTimeWithinSession(
            current_seconds,
            from_seconds,
            to_seconds))
         return(true);
     }

   if(!session_record_found)
     {
      error_message =
         StringFormat(
            "No broker trading session is defined for %s on day %d.",
            symbol,
            (int)day_of_week);

      return(false);
     }

   error_message =
      StringFormat(
         "The broker trading session for %s is currently closed.",
         symbol);

   return(false);
  }

//+------------------------------------------------------------------+
//| Live broker-constraint provider.                                  |
//+------------------------------------------------------------------+
class CFTSRiskBrokerConstraintsProvider
  {
private:
   string m_symbol;
   bool   m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskBrokerConstraintsProvider()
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
            "Risk Broker-Constraints Provider is already initialized.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Risk Broker-Constraints Provider symbol cannot be empty.";

         return(false);
        }

      if(!SymbolSelect(
            symbol,
            true))
        {
         error_message =
            StringFormat(
               "Unable to select Risk symbol %s. Error=%d.",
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
   //| Capture live symbol constraints.                                |
   //+------------------------------------------------------------------+
   bool Capture(
      SFTSRiskBrokerConstraints &constraints,
      string                    &error_message)
     {
      constraints.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Broker-Constraints Provider is not initialized.";

         constraints.error_message =
            error_message;

         return(false);
        }

      double point =
         0.0;

      double tick_size =
         0.0;

      double tick_value =
         0.0;

      double tick_value_profit =
         0.0;

      double tick_value_loss =
         0.0;

      double contract_size =
         0.0;

      double volume_min =
         0.0;

      double volume_max =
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
            SYMBOL_TRADE_TICK_VALUE,
            tick_value) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_TRADE_TICK_VALUE_PROFIT,
            tick_value_profit) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_TRADE_TICK_VALUE_LOSS,
            tick_value_loss) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_TRADE_CONTRACT_SIZE,
            contract_size) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_VOLUME_MIN,
            volume_min) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_VOLUME_MAX,
            volume_max) ||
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
            filling_mode))
        {
         error_message =
            StringFormat(
               "Unable to capture broker constraints for %s. Error=%d.",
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

      constraints.tick_value =
         tick_value;

      constraints.tick_value_profit =
         tick_value_profit;

      constraints.tick_value_loss =
         tick_value_loss;

      constraints.contract_size =
         contract_size;

      constraints.volume_min =
         volume_min;

      constraints.volume_max =
         volume_max;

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

      constraints.market_orders_allowed =
         ((order_mode &
           SYMBOL_ORDER_MARKET) ==
          SYMBOL_ORDER_MARKET);

      constraints.limit_orders_allowed =
         ((order_mode &
           SYMBOL_ORDER_LIMIT) ==
          SYMBOL_ORDER_LIMIT);

      constraints.stop_orders_allowed =
         ((order_mode &
           SYMBOL_ORDER_STOP) ==
          SYMBOL_ORDER_STOP);

      constraints.stop_loss_allowed =
         ((order_mode &
           SYMBOL_ORDER_SL) ==
          SYMBOL_ORDER_SL);

      constraints.take_profit_allowed =
         ((order_mode &
           SYMBOL_ORDER_TP) ==
          SYMBOL_ORDER_TP);

      constraints.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateRiskBrokerConstraints(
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
//| Institutional broker and order-style validator.                  |
//+------------------------------------------------------------------+
class CFTSRiskBrokerValidator
  {
private:
   string              m_symbol;
   SFTSRiskEngineConfig m_config;
   bool                m_initialized;

   //+------------------------------------------------------------------+
   //| Populate one broker rejection.                                  |
   //+------------------------------------------------------------------+
   void SetRejection(
      SFTSRiskRejection                    &rejection,
      const ENUM_FTS_RISK_REJECTION_REASON reason,
      const ENUM_FTS_RISK_SEVERITY         severity,
      const string                         message,
      const double                         observed_value,
      const double                         permitted_value,
      const bool                           hard_veto)
     {
      rejection.Reset();

      rejection.reason =
         reason;

      rejection.severity =
         severity;

      rejection.message =
         message;

      rejection.observed_value =
         observed_value;

      rejection.permitted_value =
         permitted_value;

      rejection.hard_veto =
         hard_veto;

      rejection.valid =
         true;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskBrokerValidator()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize validator.                                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string          symbol,
      SFTSRiskEngineConfig &configuration,
      string               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Broker Validator is already initialized.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Risk Broker Validator symbol cannot be empty.";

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
   //| Validate candidate against broker constraints.                  |
   //+------------------------------------------------------------------+
   bool Validate(
      SFTSEntryCandidate        &candidate,
      SFTSRiskBrokerConstraints &constraints,
      SFTSRiskRejection         &rejection,
      string                    &error_message)
     {
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Broker Validator is not initialized.";

         return(false);
        }

      string constraints_error =
         "";

      if(!FTSValidateRiskBrokerConstraints(
            constraints,
            constraints_error))
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
            FTS_RISK_SEVERITY_CRITICAL,
            StringFormat(
               "Broker constraints are invalid: %s",
               constraints_error),
            0.0,
            0.0,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(candidate.symbol !=
            m_symbol ||
         constraints.symbol !=
            m_symbol)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_INVALID_ENTRY_CANDIDATE,
            FTS_RISK_SEVERITY_CRITICAL,
            "Candidate or broker-constraint symbol is mismatched.",
            0.0,
            0.0,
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
            FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
            FTS_RISK_SEVERITY_CRITICAL,
            "The broker does not permit opening new positions on this symbol.",
            (double)constraints.trade_mode,
            (double)SYMBOL_TRADE_MODE_FULL,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(candidate.direction ==
            FTS_ENTRY_BUY &&
         constraints.trade_mode ==
            SYMBOL_TRADE_MODE_SHORTONLY)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
            FTS_RISK_SEVERITY_HIGH,
            "The broker permits SELL positions only on this symbol.",
            (double)constraints.trade_mode,
            (double)SYMBOL_TRADE_MODE_FULL,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(candidate.direction ==
            FTS_ENTRY_SELL &&
         constraints.trade_mode ==
            SYMBOL_TRADE_MODE_LONGONLY)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
            FTS_RISK_SEVERITY_HIGH,
            "The broker permits BUY positions only on this symbol.",
            (double)constraints.trade_mode,
            (double)SYMBOL_TRADE_MODE_FULL,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(candidate.order_style ==
            FTS_ENTRY_ORDER_STYLE_MARKET &&
         !constraints.market_orders_allowed)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
            FTS_RISK_SEVERITY_HIGH,
            "Market orders are not permitted for this symbol.",
            0.0,
            1.0,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(candidate.order_style ==
            FTS_ENTRY_ORDER_STYLE_LIMIT &&
         !constraints.limit_orders_allowed)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
            FTS_RISK_SEVERITY_HIGH,
            "Limit orders are not permitted for this symbol.",
            0.0,
            1.0,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(candidate.order_style ==
            FTS_ENTRY_ORDER_STYLE_STOP &&
         !constraints.stop_orders_allowed)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
            FTS_RISK_SEVERITY_HIGH,
            "Stop-entry orders are not permitted for this symbol.",
            0.0,
            1.0,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(!constraints.stop_loss_allowed)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
            FTS_RISK_SEVERITY_CRITICAL,
            "The broker does not permit stop-loss placement for this symbol.",
            0.0,
            1.0,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(candidate.take_profit.enabled_target_count > 0 &&
         !constraints.take_profit_allowed)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
            FTS_RISK_SEVERITY_HIGH,
            "The broker does not permit take-profit placement for this symbol.",
            0.0,
            1.0,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      const double stop_distance_points =
         MathAbs(
            candidate.entry_price.calculated_price-
            candidate.stop_loss.calculated_price)/
         constraints.point;

      if(!MathIsValidNumber(
            stop_distance_points) ||
         stop_distance_points <= 0.0)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_INVALID_STOP_DISTANCE,
            FTS_RISK_SEVERITY_CRITICAL,
            "Candidate stop-loss distance is invalid.",
            stop_distance_points,
            0.0,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      const int required_stop_points =
         MathMax(
            m_config.minimum_stop_distance_points,
            constraints.stops_level_points);

      if(stop_distance_points+
            FTS_RISK_NUMERIC_EPSILON <
         (double)required_stop_points)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_STOP_TOO_CLOSE,
            FTS_RISK_SEVERITY_HIGH,
            StringFormat(
               "Stop distance %.2f points is below required minimum %d.",
               stop_distance_points,
               required_stop_points),
            stop_distance_points,
            (double)required_stop_points,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      if(stop_distance_points >
         (double)m_config.maximum_stop_distance_points+
         FTS_RISK_NUMERIC_EPSILON)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_STOP_TOO_FAR,
            FTS_RISK_SEVERITY_HIGH,
            StringFormat(
               "Stop distance %.2f points exceeds configured maximum %d.",
               stop_distance_points,
               m_config.maximum_stop_distance_points),
            stop_distance_points,
            (double)m_config.maximum_stop_distance_points,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      string session_error =
         "";

      if(!FTSRiskIsTradingSessionOpen(
            m_symbol,
            FTSRiskSafeCurrentTime(),
            session_error))
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_MARKET_CLOSED,
            FTS_RISK_SEVERITY_HIGH,
            session_error,
            0.0,
            1.0,
            true);

         error_message =
            rejection.message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down validator.                                            |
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
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Institutional margin validator.                                  |
//+------------------------------------------------------------------+
class CFTSRiskMarginValidator
  {
private:
   string              m_symbol;
   SFTSRiskEngineConfig m_config;
   bool                m_initialized;

   //+------------------------------------------------------------------+
   //| Resolve market-side order type.                                 |
   //+------------------------------------------------------------------+
   bool ResolveOrderType(
      const ENUM_FTS_ENTRY_DIRECTION direction,
      ENUM_ORDER_TYPE                &order_type,
      string                         &error_message)
     {
      error_message =
         "";

      if(direction ==
         FTS_ENTRY_BUY)
        {
         order_type =
            ORDER_TYPE_BUY;

         return(true);
        }

      if(direction ==
         FTS_ENTRY_SELL)
        {
         order_type =
            ORDER_TYPE_SELL;

         return(true);
        }

      error_message =
         "Risk Margin Validator received an invalid Entry direction.";

      return(false);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskMarginValidator()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize validator.                                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string          symbol,
      SFTSRiskEngineConfig &configuration,
      string               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Margin Validator is already initialized.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Risk Margin Validator symbol cannot be empty.";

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
   //| Calculate and validate projected margin state.                  |
   //+------------------------------------------------------------------+
   bool Validate(
      SFTSEntryCandidate   &candidate,
      SFTSRiskAccountState &account_state,
      SFTSRiskPositionSize &position_size,
      SFTSRiskMarginResult &margin_result,
      SFTSRiskRejection    &rejection,
      string               &error_message)
     {
      margin_result.Reset();
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Margin Validator is not initialized.";

         margin_result.error_message =
            error_message;

         return(false);
        }

      string account_error =
         "";

      if(!FTSValidateRiskAccountState(
            account_state,
            account_error))
        {
         error_message =
            StringFormat(
               "Margin account state is invalid: %s",
               account_error);

         margin_result.error_message =
            error_message;

         return(false);
        }

      string size_error =
         "";

      if(!FTSValidateRiskPositionSize(
            position_size,
            size_error))
        {
         error_message =
            StringFormat(
               "Margin position size is invalid: %s",
               size_error);

         margin_result.error_message =
            error_message;

         return(false);
        }

      if(candidate.symbol !=
         m_symbol)
        {
         error_message =
            "Margin candidate symbol does not match validator symbol.";

         margin_result.error_message =
            error_message;

         return(false);
        }

      ENUM_ORDER_TYPE order_type =
         ORDER_TYPE_BUY;

      if(!ResolveOrderType(
            candidate.direction,
            order_type,
            error_message))
        {
         margin_result.error_message =
            error_message;

         return(false);
        }

      double required_margin =
         0.0;

      ResetLastError();

      if(!OrderCalcMargin(
            order_type,
            m_symbol,
            position_size.normalized_volume,
            candidate.entry_price.calculated_price,
            required_margin))
        {
         rejection.reason =
            FTS_RISK_REJECTION_MARGIN_CALCULATION_FAILED;

         rejection.severity =
            FTS_RISK_SEVERITY_CRITICAL;

         rejection.message =
            StringFormat(
               "OrderCalcMargin failed. Error=%d.",
               GetLastError());

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         margin_result.error_message =
            error_message;

         return(false);
        }

      if(!MathIsValidNumber(
            required_margin) ||
         required_margin < 0.0)
        {
         rejection.reason =
            FTS_RISK_REJECTION_MARGIN_CALCULATION_FAILED;

         rejection.severity =
            FTS_RISK_SEVERITY_CRITICAL;

         rejection.message =
            "Calculated required margin is invalid.";

         rejection.observed_value =
            required_margin;

         rejection.permitted_value =
            0.0;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         margin_result.error_message =
            error_message;

         return(false);
        }

      const double total_margin_after =
         account_state.margin+
         required_margin;

      const double free_margin_after =
         account_state.free_margin-
         required_margin;

      const double margin_level_after =
         total_margin_after > 0.0 ?
         account_state.equity/
         total_margin_after*
         100.0 :
         0.0;

      const double margin_usage_after =
         account_state.equity > 0.0 ?
         total_margin_after/
         account_state.equity*
         100.0 :
         100.0;

      margin_result.required_margin =
         required_margin;

      margin_result.current_margin =
         account_state.margin;

      margin_result.free_margin_before =
         account_state.free_margin;

      margin_result.free_margin_after =
         free_margin_after;

      margin_result.margin_level_after =
         margin_level_after;

      margin_result.margin_usage_after_percent =
         margin_usage_after;

      margin_result.sufficient_margin =
         free_margin_after >=
         -FTS_RISK_NUMERIC_EPSILON;

      margin_result.free_margin_passed =
         margin_level_after+
            FTS_RISK_NUMERIC_EPSILON >=
         m_config.minimum_free_margin_percent;

      margin_result.margin_usage_passed =
         margin_usage_after <=
         m_config.maximum_margin_usage_percent+
         FTS_RISK_NUMERIC_EPSILON;

      margin_result.valid =
         true;

      if(!margin_result.sufficient_margin)
        {
         rejection.reason =
            FTS_RISK_REJECTION_INSUFFICIENT_MARGIN;

         rejection.severity =
            FTS_RISK_SEVERITY_CRITICAL;

         rejection.message =
            StringFormat(
               "Required margin %.2f exceeds free margin %.2f.",
               required_margin,
               account_state.free_margin);

         rejection.observed_value =
            required_margin;

         rejection.permitted_value =
            account_state.free_margin;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         margin_result.error_message =
            error_message;

         return(false);
        }

      if(m_config.enforce_margin_limit &&
         !margin_result.free_margin_passed)
        {
         rejection.reason =
            FTS_RISK_REJECTION_FREE_MARGIN_LOW;

         rejection.severity =
            FTS_RISK_SEVERITY_HIGH;

         rejection.message =
            StringFormat(
               "Projected margin level %.2f%% is below minimum %.2f%%.",
               margin_level_after,
               m_config.minimum_free_margin_percent);

         rejection.observed_value =
            margin_level_after;

         rejection.permitted_value =
            m_config.minimum_free_margin_percent;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         margin_result.error_message =
            error_message;

         return(false);
        }

      if(m_config.enforce_margin_limit &&
         !margin_result.margin_usage_passed)
        {
         rejection.reason =
            FTS_RISK_REJECTION_MARGIN_USAGE_HIGH;

         rejection.severity =
            FTS_RISK_SEVERITY_HIGH;

         rejection.message =
            StringFormat(
               "Projected margin usage %.2f%% exceeds maximum %.2f%%.",
               margin_usage_after,
               m_config.maximum_margin_usage_percent);

         rejection.observed_value =
            margin_usage_after;

         rejection.permitted_value =
            m_config.maximum_margin_usage_percent;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         margin_result.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateRiskMarginResult(
            margin_result,
            error_message))
        {
         margin_result.valid =
            false;

         margin_result.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down validator.                                            |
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
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Return whether two symbols share a currency component.            |
//+------------------------------------------------------------------+
bool FTSRiskSymbolsAreCurrencyCorrelated(
   const string first_symbol,
   const string second_symbol)
  {
   if(StringLen(first_symbol) == 0 ||
      StringLen(second_symbol) == 0)
      return(false);

   const string first_base =
      SymbolInfoString(
         first_symbol,
         SYMBOL_CURRENCY_BASE);

   const string first_profit =
      SymbolInfoString(
         first_symbol,
         SYMBOL_CURRENCY_PROFIT);

   const string second_base =
      SymbolInfoString(
         second_symbol,
         SYMBOL_CURRENCY_BASE);

   const string second_profit =
      SymbolInfoString(
         second_symbol,
         SYMBOL_CURRENCY_PROFIT);

   if(StringLen(first_base) == 0 ||
      StringLen(first_profit) == 0 ||
      StringLen(second_base) == 0 ||
      StringLen(second_profit) == 0)
      return(false);

   return(
      first_base ==
         second_base ||
      first_base ==
         second_profit ||
      first_profit ==
         second_base ||
      first_profit ==
         second_profit);
  }

//+------------------------------------------------------------------+
//| Live portfolio-exposure provider.                                |
//+------------------------------------------------------------------+
class CFTSRiskExposureProvider
  {
private:
   string m_symbol;
   bool   m_initialized;

   //+------------------------------------------------------------------+
   //| Resolve current mark price for one open position.               |
   //+------------------------------------------------------------------+
   bool ResolvePositionMarkPrice(
      const string             position_symbol,
      const ENUM_POSITION_TYPE position_type,
      const double             fallback_price,
      double                  &mark_price,
      string                  &error_message)
     {
      mark_price =
         0.0;

      error_message =
         "";

      MqlTick tick;
      ZeroMemory(tick);

      if(SymbolInfoTick(
            position_symbol,
            tick))
        {
         if(position_type ==
               POSITION_TYPE_BUY &&
            tick.bid > 0.0)
           {
            mark_price =
               tick.bid;

            return(true);
           }

         if(position_type ==
               POSITION_TYPE_SELL &&
            tick.ask > 0.0)
           {
            mark_price =
               tick.ask;

            return(true);
           }

         if(tick.last > 0.0)
           {
            mark_price =
               tick.last;

            return(true);
           }
        }

      if(fallback_price > 0.0)
        {
         mark_price =
            fallback_price;

         return(true);
        }

      error_message =
         StringFormat(
            "Unable to resolve mark price for open position symbol %s.",
            position_symbol);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Calculate remaining stop-loss risk for one open position.       |
   //+------------------------------------------------------------------+
   bool CalculatePositionRisk(
      const string             position_symbol,
      const ENUM_POSITION_TYPE position_type,
      const double             volume,
      const double             mark_price,
      const double             stop_loss,
      double                  &risk_money,
      string                  &error_message)
     {
      risk_money =
         0.0;

      error_message =
         "";

      if(volume <= 0.0 ||
         mark_price <= 0.0 ||
         stop_loss <= 0.0)
        {
         error_message =
            "Open position volume, mark price, or stop loss is invalid.";

         return(false);
        }

      ENUM_ORDER_TYPE order_type =
         ORDER_TYPE_BUY;

      if(position_type ==
         POSITION_TYPE_BUY)
         order_type =
            ORDER_TYPE_BUY;
      else
      if(position_type ==
         POSITION_TYPE_SELL)
         order_type =
            ORDER_TYPE_SELL;
      else
        {
         error_message =
            "Open position type is unsupported.";

         return(false);
        }

      double stop_profit =
         0.0;

      ResetLastError();

      if(!OrderCalcProfit(
            order_type,
            position_symbol,
            volume,
            mark_price,
            stop_loss,
            stop_profit))
        {
         error_message =
            StringFormat(
               "OrderCalcProfit failed for open-position exposure. Symbol=%s Error=%d.",
               position_symbol,
               GetLastError());

         return(false);
        }

      if(!MathIsValidNumber(
            stop_profit))
        {
         error_message =
            "Open-position stop-loss profit calculation is non-finite.";

         return(false);
        }

      risk_money =
         stop_profit < 0.0 ?
         MathAbs(
            stop_profit) :
         0.0;

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskExposureProvider()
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
            "Risk Exposure Provider is already initialized.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Risk Exposure Provider symbol cannot be empty.";

         return(false);
        }

      m_symbol =
         symbol;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Capture complete open-position exposure.                        |
   //+------------------------------------------------------------------+
   bool Capture(
      SFTSRiskAccountState &account_state,
      SFTSRiskExposureState &exposure,
      string               &error_message)
     {
      exposure.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Exposure Provider is not initialized.";

         exposure.error_message =
            error_message;

         return(false);
        }

      string account_error =
         "";

      if(!FTSValidateRiskAccountState(
            account_state,
            account_error))
        {
         error_message =
            StringFormat(
               "Exposure account state is invalid: %s",
               account_error);

         exposure.error_message =
            error_message;

         return(false);
        }

      const int position_count =
         PositionsTotal();

      for(int index = 0;
          index < position_count;
          index++)
        {
         const ulong ticket =
            PositionGetTicket(
               index);

         if(ticket == 0)
           {
            error_message =
               StringFormat(
                  "Unable to read open position ticket at index %d.",
                  index);

            exposure.error_message =
               error_message;

            return(false);
           }

         if(!PositionSelectByTicket(
               ticket))
           {
            error_message =
               StringFormat(
                  "Unable to select open position ticket %I64u.",
                  ticket);

            exposure.error_message =
               error_message;

            return(false);
           }

         const string position_symbol =
            PositionGetString(
               POSITION_SYMBOL);

         const ENUM_POSITION_TYPE position_type =
            (ENUM_POSITION_TYPE)PositionGetInteger(
               POSITION_TYPE);

         const double volume =
            PositionGetDouble(
               POSITION_VOLUME);

         const double open_price =
            PositionGetDouble(
               POSITION_PRICE_OPEN);

         const double stop_loss =
            PositionGetDouble(
               POSITION_SL);

         if(StringLen(position_symbol) == 0 ||
            volume <= 0.0 ||
            open_price <= 0.0)
           {
            error_message =
               StringFormat(
                  "Open position %I64u contains invalid symbol, volume, or price.",
                  ticket);

            exposure.error_message =
               error_message;

            return(false);
           }

         if(stop_loss <= 0.0)
           {
            error_message =
               StringFormat(
                  "Open position %I64u on %s has no measurable protective stop loss.",
                  ticket,
                  position_symbol);

            exposure.error_message =
               error_message;

            return(false);
           }

         double mark_price =
            0.0;

         if(!ResolvePositionMarkPrice(
               position_symbol,
               position_type,
               open_price,
               mark_price,
               error_message))
           {
            exposure.error_message =
               error_message;

            return(false);
           }

         double position_risk_money =
            0.0;

         if(!CalculatePositionRisk(
               position_symbol,
               position_type,
               volume,
               mark_price,
               stop_loss,
               position_risk_money,
               error_message))
           {
            exposure.error_message =
               error_message;

            return(false);
           }

         double contract_size =
            0.0;

         if(!SymbolInfoDouble(
               position_symbol,
               SYMBOL_TRADE_CONTRACT_SIZE,
               contract_size) ||
            contract_size <= 0.0)
           {
            error_message =
               StringFormat(
                  "Unable to resolve contract size for open position symbol %s.",
                  position_symbol);

            exposure.error_message =
               error_message;

            return(false);
           }

         const double notional_exposure =
            volume*
            contract_size*
            mark_price;

         exposure.total_open_positions++;

         exposure.total_open_volume +=
            volume;

         exposure.portfolio_risk_money +=
            position_risk_money;

         if(position_type ==
            POSITION_TYPE_BUY)
           {
            exposure.gross_long_exposure +=
               notional_exposure;

            exposure.net_exposure +=
               notional_exposure;
           }
         else
         if(position_type ==
            POSITION_TYPE_SELL)
           {
            exposure.gross_short_exposure +=
               notional_exposure;

            exposure.net_exposure -=
               notional_exposure;
           }

         if(position_symbol ==
            m_symbol)
           {
            exposure.symbol_open_positions++;

            exposure.symbol_open_volume +=
               volume;

            exposure.symbol_risk_money +=
               position_risk_money;
           }

         if(FTSRiskSymbolsAreCurrencyCorrelated(
               m_symbol,
               position_symbol))
           {
            exposure.correlated_open_positions++;
           }
        }

      exposure.portfolio_risk_percent =
         account_state.equity > 0.0 ?
         exposure.portfolio_risk_money/
         account_state.equity*
         100.0 :
         0.0;

      exposure.symbol_risk_percent =
         account_state.equity > 0.0 ?
         exposure.symbol_risk_money/
         account_state.equity*
         100.0 :
         0.0;

      exposure.snapshot_time =
         FTSRiskSafeCurrentTime();

      exposure.calculated =
         true;

      exposure.valid =
         true;

      if(!FTSValidateRiskExposureState(
            exposure,
            error_message))
        {
         exposure.valid =
            false;

         exposure.calculated =
            false;

         exposure.error_message =
            error_message;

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
//| Institutional exposure and position-limit validator.             |
//+------------------------------------------------------------------+
class CFTSRiskExposureValidator
  {
private:
   SFTSRiskEngineConfig m_config;
   bool                 m_initialized;

   //+------------------------------------------------------------------+
   //| Populate one exposure rejection.                                |
   //+------------------------------------------------------------------+
   void SetRejection(
      SFTSRiskRejection                    &rejection,
      const ENUM_FTS_RISK_REJECTION_REASON reason,
      const string                         message,
      const double                         observed_value,
      const double                         permitted_value)
     {
      rejection.Reset();

      rejection.reason =
         reason;

      rejection.severity =
         FTS_RISK_SEVERITY_HIGH;

      rejection.message =
         message;

      rejection.observed_value =
         observed_value;

      rejection.permitted_value =
         permitted_value;

      rejection.hard_veto =
         true;

      rejection.valid =
         true;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskExposureValidator()
     {
      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize validator.                                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRiskEngineConfig &configuration,
      string               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Exposure Validator is already initialized.";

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
   //| Validate projected portfolio exposure.                          |
   //+------------------------------------------------------------------+
   bool Validate(
      SFTSRiskAccountState  &account_state,
      SFTSRiskExposureState &exposure,
      SFTSRiskPositionSize  &position_size,
      SFTSRiskRejection     &rejection,
      string                &error_message)
     {
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Exposure Validator is not initialized.";

         return(false);
        }

      string account_error =
         "";

      if(!FTSValidateRiskAccountState(
            account_state,
            account_error))
        {
         error_message =
            StringFormat(
               "Exposure Validator account state is invalid: %s",
               account_error);

         return(false);
        }

      string exposure_error =
         "";

      if(!FTSValidateRiskExposureState(
            exposure,
            exposure_error))
        {
         error_message =
            StringFormat(
               "Exposure state is invalid: %s",
               exposure_error);

         return(false);
        }

      string size_error =
         "";

      if(!FTSValidateRiskPositionSize(
            position_size,
            size_error))
        {
         error_message =
            StringFormat(
               "Exposure position size is invalid: %s",
               size_error);

         return(false);
        }

      const double proposed_risk_money =
         position_size.monetary_risk;

      const double portfolio_risk_after_money =
         exposure.portfolio_risk_money+
         proposed_risk_money;

      const double symbol_risk_after_money =
         exposure.symbol_risk_money+
         proposed_risk_money;

      const double portfolio_risk_after_percent =
         account_state.equity > 0.0 ?
         portfolio_risk_after_money/
         account_state.equity*
         100.0 :
         100.0;

      const double symbol_risk_after_percent =
         account_state.equity > 0.0 ?
         symbol_risk_after_money/
         account_state.equity*
         100.0 :
         100.0;

      if(m_config.enforce_position_limits &&
         exposure.total_open_positions+1 >
            m_config.maximum_open_positions)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_MAX_POSITIONS,
            StringFormat(
               "Projected open-position count %d exceeds maximum %d.",
               exposure.total_open_positions+1,
               m_config.maximum_open_positions),
            (double)(exposure.total_open_positions+1),
            (double)m_config.maximum_open_positions);

         error_message =
            rejection.message;

         return(false);
        }

      if(m_config.enforce_position_limits &&
         exposure.symbol_open_positions+1 >
            m_config.maximum_symbol_positions)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_MAX_SYMBOL_POSITIONS,
            StringFormat(
               "Projected same-symbol position count %d exceeds maximum %d.",
               exposure.symbol_open_positions+1,
               m_config.maximum_symbol_positions),
            (double)(exposure.symbol_open_positions+1),
            (double)m_config.maximum_symbol_positions);

         error_message =
            rejection.message;

         return(false);
        }

      if(m_config.enforce_position_limits &&
         exposure.correlated_open_positions+1 >
            m_config.maximum_correlated_positions)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_MAX_CORRELATED_POSITIONS,
            StringFormat(
               "Projected currency-correlated position count %d exceeds maximum %d.",
               exposure.correlated_open_positions+1,
               m_config.maximum_correlated_positions),
            (double)(exposure.correlated_open_positions+1),
            (double)m_config.maximum_correlated_positions);

         error_message =
            rejection.message;

         return(false);
        }

      if(m_config.enforce_portfolio_risk_limit &&
         portfolio_risk_after_percent >
            m_config.maximum_portfolio_risk_percent+
            FTS_RISK_NUMERIC_EPSILON)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_PORTFOLIO_RISK_LIMIT,
            StringFormat(
               "Projected portfolio risk %.4f%% exceeds maximum %.4f%%.",
               portfolio_risk_after_percent,
               m_config.maximum_portfolio_risk_percent),
            portfolio_risk_after_percent,
            m_config.maximum_portfolio_risk_percent);

         error_message =
            rejection.message;

         return(false);
        }

      if(m_config.enforce_symbol_risk_limit &&
         symbol_risk_after_percent >
            m_config.maximum_symbol_risk_percent+
            FTS_RISK_NUMERIC_EPSILON)
        {
         SetRejection(
            rejection,
            FTS_RISK_REJECTION_SYMBOL_RISK_LIMIT,
            StringFormat(
               "Projected symbol risk %.4f%% exceeds maximum %.4f%%.",
               symbol_risk_after_percent,
               m_config.maximum_symbol_risk_percent),
            symbol_risk_after_percent,
            m_config.maximum_symbol_risk_percent);

         error_message =
            rejection.message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down validator.                                            |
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
//| Institutional daily-loss and drawdown validator.                 |
//+------------------------------------------------------------------+
class CFTSRiskLossLimitValidator
  {
private:
   SFTSRiskEngineConfig m_config;
   bool                 m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskLossLimitValidator()
     {
      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize validator.                                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRiskEngineConfig &configuration,
      string               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Loss-Limit Validator is already initialized.";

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
   //| Validate daily loss and drawdown.                               |
   //+------------------------------------------------------------------+
   bool Validate(
      SFTSRiskAccountState    &account_state,
      SFTSRiskLossLimitResult &loss_result,
      SFTSRiskRejection       &rejection,
      string                  &error_message)
     {
      loss_result.Reset();
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Loss-Limit Validator is not initialized.";

         loss_result.error_message =
            error_message;

         return(false);
        }

      string account_error =
         "";

      if(!FTSValidateRiskAccountState(
            account_state,
            account_error))
        {
         error_message =
            StringFormat(
               "Loss-limit account state is invalid: %s",
               account_error);

         loss_result.error_message =
            error_message;

         return(false);
        }

      loss_result.daily_loss_money =
         account_state.daily_loss_money;

      loss_result.daily_loss_percent =
         account_state.daily_loss_percent;

      loss_result.drawdown_money =
         account_state.drawdown_money;

      loss_result.drawdown_percent =
         account_state.drawdown_percent;

      loss_result.maximum_daily_loss_percent =
         m_config.maximum_daily_loss_percent;

      loss_result.maximum_drawdown_percent =
         m_config.maximum_drawdown_percent;

      loss_result.daily_loss_passed =
         !m_config.enforce_daily_loss_limit ||
         account_state.daily_loss_percent+
            FTS_RISK_NUMERIC_EPSILON <
         m_config.maximum_daily_loss_percent;

      loss_result.drawdown_passed =
         !m_config.enforce_drawdown_limit ||
         account_state.drawdown_percent+
            FTS_RISK_NUMERIC_EPSILON <
         m_config.maximum_drawdown_percent;

      loss_result.hard_veto =
         !loss_result.daily_loss_passed ||
         !loss_result.drawdown_passed;

      loss_result.valid =
         true;

      if(!loss_result.daily_loss_passed)
        {
         rejection.reason =
            FTS_RISK_REJECTION_DAILY_LOSS_LIMIT;

         rejection.severity =
            FTS_RISK_SEVERITY_CRITICAL;

         rejection.message =
            StringFormat(
               "Daily loss %.4f%% has reached or exceeded maximum %.4f%%.",
               account_state.daily_loss_percent,
               m_config.maximum_daily_loss_percent);

         rejection.observed_value =
            account_state.daily_loss_percent;

         rejection.permitted_value =
            m_config.maximum_daily_loss_percent;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         loss_result.error_message =
            error_message;

         return(false);
        }

      if(!loss_result.drawdown_passed)
        {
         rejection.reason =
            FTS_RISK_REJECTION_DRAWDOWN_LIMIT;

         rejection.severity =
            FTS_RISK_SEVERITY_CRITICAL;

         rejection.message =
            StringFormat(
               "Account drawdown %.4f%% has reached or exceeded maximum %.4f%%.",
               account_state.drawdown_percent,
               m_config.maximum_drawdown_percent);

         rejection.observed_value =
            account_state.drawdown_percent;

         rejection.permitted_value =
            m_config.maximum_drawdown_percent;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         loss_result.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateRiskLossLimitResult(
            loss_result,
            error_message))
        {
         loss_result.valid =
            false;

         loss_result.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down validator.                                            |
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
//| Return whether one Risk decision is an active approval.           |
//+------------------------------------------------------------------+
bool FTSRiskIsActiveApproval(
   SFTSRiskEngineDecision &decision)
  {
   return(
      decision.valid &&
      decision.approved &&
      !decision.rejected &&
      !decision.vetoed &&
      !decision.consumed &&
      decision.decision ==
         FTS_RISK_DECISION_APPROVED &&
      decision.state ==
         FTS_RISK_DECISION_STATE_APPROVED);
  }

//+------------------------------------------------------------------+
//| Institutional duplicate-approval guard.                          |
//+------------------------------------------------------------------+
class CFTSRiskDuplicateApprovalGuard
  {
private:
   bool m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskDuplicateApprovalGuard()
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
            "Risk Duplicate-Approval Guard is already initialized.";

         return(false);
        }

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detect an existing active approval for one Entry Candidate.     |
   //+------------------------------------------------------------------+
   bool HasDuplicateApproval(
      const ulong       candidate_id,
      SFTSRiskEngineDecision &history[],
      const int         history_count,
      int              &duplicate_index,
      string           &error_message)
     {
      duplicate_index =
         -1;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Duplicate-Approval Guard is not initialized.";

         return(false);
        }

      if(candidate_id == 0)
        {
         error_message =
            "Risk duplicate-check candidate ID is invalid.";

         return(false);
        }

      if(history_count < 0 ||
         history_count >
            ArraySize(
               history))
        {
         error_message =
            "Risk duplicate-check history count is invalid.";

         return(false);
        }

      for(int i =
            history_count-1;
          i >= 0;
          i--)
        {
         if(!history[i].valid)
            continue;

         if(history[i].candidate_id !=
            candidate_id)
            continue;

         if(!FTSRiskIsActiveApproval(
               history[i]))
            continue;

         duplicate_index =
            i;

         return(true);
        }

      return(false);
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
//| Complete Risk Decision Builder.                                  |
//+------------------------------------------------------------------+
class CFTSRiskDecisionBuilder
  {
private:
   ulong m_next_decision_id;
   bool  m_initialized;

   //+------------------------------------------------------------------+
   //| Append one rejection to a Risk decision.                        |
   //+------------------------------------------------------------------+
   bool AppendRejection(
      SFTSRiskEngineDecision  &decision,
      SFTSRiskRejection &rejection,
      string            &error_message)
     {
      error_message =
         "";

      if(!rejection.valid)
         return(true);

      if(decision.rejection_count >=
         FTS_MAX_RISK_REJECTIONS)
        {
         error_message =
            "Risk rejection capacity has been reached.";

         return(false);
        }

      string rejection_error =
         "";

      if(!FTSValidateRiskRejection(
            rejection,
            rejection_error))
        {
         error_message =
            StringFormat(
               "Risk rejection cannot be appended: %s",
               rejection_error);

         return(false);
        }

      const int new_size =
         decision.rejection_count+
         1;

      if(ArrayResize(
            decision.rejections,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Risk rejection storage.";

         return(false);
        }

      decision.rejections[
         decision.rejection_count] =
         rejection;

      decision.rejection_count++;

      if(rejection.hard_veto)
         decision.hard_veto_count++;

      if(rejection.severity >
         decision.highest_severity)
         decision.highest_severity =
            rejection.severity;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append internally generated rejection.                          |
   //+------------------------------------------------------------------+
   bool AppendGeneratedRejection(
      SFTSRiskEngineDecision                     &decision,
      const ENUM_FTS_RISK_REJECTION_REASON reason,
      const ENUM_FTS_RISK_SEVERITY         severity,
      const string                         message,
      const double                         observed_value,
      const double                         permitted_value,
      const bool                           hard_veto,
      string                              &error_message)
     {
      SFTSRiskRejection rejection;
      rejection.Reset();

      rejection.reason =
         reason;

      rejection.severity =
         severity;

      rejection.message =
         message;

      rejection.observed_value =
         observed_value;

      rejection.permitted_value =
         permitted_value;

      rejection.hard_veto =
         hard_veto;

      rejection.valid =
         true;

      return(
         AppendRejection(
            decision,
            rejection,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Resolve final lifecycle state.                                  |
   //+------------------------------------------------------------------+
   void ResolveFinalState(
      SFTSRiskEngineDecision &decision)
     {
      decision.approved =
         false;

      decision.rejected =
         false;

      decision.vetoed =
         false;

      decision.executable_by_risk =
         false;

      if(decision.hard_veto_count > 0)
        {
         decision.decision =
            FTS_RISK_DECISION_VETOED;

         decision.state =
            FTS_RISK_DECISION_STATE_VETOED;

         decision.vetoed =
            true;

         return;
        }

      if(decision.rejection_count > 0)
        {
         decision.decision =
            FTS_RISK_DECISION_REJECTED;

         decision.state =
            FTS_RISK_DECISION_STATE_REJECTED;

         decision.rejected =
            true;

         return;
        }

      decision.decision =
         FTS_RISK_DECISION_APPROVED;

      decision.state =
         FTS_RISK_DECISION_STATE_APPROVED;

      decision.approved =
         true;

      decision.executable_by_risk =
         true;

      decision.highest_severity =
         FTS_RISK_SEVERITY_INFORMATIONAL;
     }

   //+------------------------------------------------------------------+
   //| Build readable decision summary.                                |
   //+------------------------------------------------------------------+
   string BuildSummary(
      SFTSRiskEngineDecision &decision)
     {
      return(
         StringFormat(
            "decision_id=%I64u candidate_id=%I64u direction=%s "
            "decision=%s state=%d severity=%s entry=%.10f stop=%.10f "
            "risk_money=%.2f volume=%.4f required_margin=%.2f "
            "daily_loss=%.4f%% drawdown=%.4f%% portfolio_risk=%.4f%% "
            "symbol_risk=%.4f%% rejections=%d vetoes=%d "
            "candidate_valid=%s candidate_risk_eligible=%s "
            "approved=%s rejected=%s vetoed=%s executable_by_risk=%s "
            "consumed=%s",
            decision.decision_id,
            decision.candidate_id,
            FTSEntryDirectionToString(
               decision.entry_direction),
            FTSRiskDecisionToString(
               decision.decision),
            (int)decision.state,
            FTSRiskSeverityToString(
               decision.highest_severity),
            decision.entry_price,
            decision.stop_loss_price,
            decision.risk_budget.approved_risk_money,
            decision.position_size.normalized_volume,
            decision.margin_result.required_margin,
            decision.loss_limit_result.daily_loss_percent,
            decision.loss_limit_result.drawdown_percent,
            decision.exposure_state.portfolio_risk_percent,
            decision.exposure_state.symbol_risk_percent,
            decision.rejection_count,
            decision.hard_veto_count,
            decision.candidate_valid ?
               "true" :
               "false",
            decision.candidate_risk_eligible ?
               "true" :
               "false",
            decision.approved ?
               "true" :
               "false",
            decision.rejected ?
               "true" :
               "false",
            decision.vetoed ?
               "true" :
               "false",
            decision.executable_by_risk ?
               "true" :
               "false",
            decision.consumed ?
               "true" :
               "false"));
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskDecisionBuilder()
     {
      m_next_decision_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize builder.                                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Decision Builder is already initialized.";

         return(false);
        }

      m_next_decision_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build complete Risk decision.                                   |
   //+------------------------------------------------------------------+
   bool Build(
      SFTSEntryCandidate        &candidate,
      SFTSRiskAccountState      &account_state,
      SFTSRiskBrokerConstraints &broker_constraints,
      SFTSRiskExposureState     &exposure_state,
      SFTSRiskBudget            &risk_budget,
      SFTSRiskPositionSize      &position_size,
      SFTSRiskMarginResult      &margin_result,
      SFTSRiskLossLimitResult   &loss_limit_result,
      SFTSRiskRejection         &rejections[],
      const int                  rejection_count,
      const datetime             evaluation_time,
      SFTSRiskEngineDecision          &decision,
      string                    &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Decision Builder is not initialized.";

         decision.error_message =
            error_message;

         return(false);
        }

      if(rejection_count < 0 ||
         rejection_count >
            ArraySize(
               rejections))
        {
         error_message =
            "Risk Decision Builder rejection count is invalid.";

         decision.error_message =
            error_message;

         return(false);
        }

      if(evaluation_time <= 0)
        {
         error_message =
            "Risk Decision evaluation time is invalid.";

         decision.error_message =
            error_message;

         return(false);
        }

      if(m_next_decision_id == 0)
        {
         error_message =
            "Risk Decision identifier overflow.";

         decision.error_message =
            error_message;

         return(false);
        }

      decision.decision_id =
         m_next_decision_id;

      m_next_decision_id++;

      decision.candidate_id =
         candidate.candidate_id;

      decision.symbol =
         candidate.symbol;

      decision.timeframe =
         candidate.timeframe;

      decision.entry_direction =
         candidate.direction;

      decision.state =
         FTS_RISK_DECISION_STATE_CREATED;

      decision.account_state =
         account_state;

      decision.broker_constraints =
         broker_constraints;

      decision.exposure_state =
         exposure_state;

      decision.risk_budget =
         risk_budget;

      decision.position_size =
         position_size;

      decision.margin_result =
         margin_result;

      decision.loss_limit_result =
         loss_limit_result;

      decision.evaluation_time =
         evaluation_time;

      decision.candidate_time =
         candidate.creation_time;

      decision.expiration_time =
         candidate.expiration_time;

      decision.entry_price =
         candidate.entry_price.calculated_price;

      decision.stop_loss_price =
         candidate.stop_loss.calculated_price;

      decision.minimum_risk_reward =
         candidate.risk.minimum_risk_reward;

      decision.candidate_valid =
         candidate.valid;

      decision.candidate_risk_eligible =
         candidate.IsRiskEligible();

      decision.consumed =
         false;

      string candidate_error =
         "";

      if(!FTSValidateEntryCandidate(
            candidate,
            candidate_error))
        {
         if(!AppendGeneratedRejection(
               decision,
               FTS_RISK_REJECTION_INVALID_ENTRY_CANDIDATE,
               FTS_RISK_SEVERITY_CRITICAL,
               StringFormat(
                  "Entry Candidate is invalid: %s",
                  candidate_error),
               0.0,
               1.0,
               true,
               error_message))
           {
            decision.error_message =
               error_message;

            return(false);
           }
        }

      if(candidate.valid &&
         !candidate.IsRiskEligible())
        {
         if(!AppendGeneratedRejection(
               decision,
               FTS_RISK_REJECTION_ENTRY_NOT_RISK_ELIGIBLE,
               FTS_RISK_SEVERITY_HIGH,
               "Entry Candidate is not eligible for Risk approval.",
               0.0,
               1.0,
               true,
               error_message))
           {
            decision.error_message =
               error_message;

            return(false);
           }
        }

      if(candidate.confirmation.structural_veto ||
         candidate.hard_veto_count > 0)
        {
         if(!AppendGeneratedRejection(
               decision,
               FTS_RISK_REJECTION_STRUCTURAL_VETO,
               FTS_RISK_SEVERITY_CRITICAL,
               "Entry Candidate contains structural or hard-veto evidence.",
               (double)candidate.hard_veto_count,
               0.0,
               true,
               error_message))
           {
            decision.error_message =
               error_message;

            return(false);
           }
        }

      if(candidate.expired)
        {
         if(!AppendGeneratedRejection(
               decision,
               FTS_RISK_REJECTION_ENTRY_NOT_RISK_ELIGIBLE,
               FTS_RISK_SEVERITY_HIGH,
               "Entry Candidate has expired.",
               1.0,
               0.0,
               true,
               error_message))
           {
            decision.error_message =
               error_message;

            return(false);
           }
        }

      if(candidate.risk_engine_approved)
        {
         if(!AppendGeneratedRejection(
               decision,
               FTS_RISK_REJECTION_DUPLICATE_APPROVAL,
               FTS_RISK_SEVERITY_CRITICAL,
               "Entry Candidate already contains Risk Engine approval.",
               1.0,
               0.0,
               true,
               error_message))
           {
            decision.error_message =
               error_message;

            return(false);
           }
        }

      if(candidate.risk.minimum_risk_reward+
            FTS_RISK_NUMERIC_EPSILON <
         FTS_DEFAULT_MINIMUM_RISK_REWARD)
        {
         if(!AppendGeneratedRejection(
               decision,
               FTS_RISK_REJECTION_MINIMUM_RR_NOT_MET,
               FTS_RISK_SEVERITY_HIGH,
               StringFormat(
                  "Entry Candidate minimum RR %.8f is below baseline %.8f.",
                  candidate.risk.minimum_risk_reward,
                  FTS_DEFAULT_MINIMUM_RISK_REWARD),
               candidate.risk.minimum_risk_reward,
               FTS_DEFAULT_MINIMUM_RISK_REWARD,
               true,
               error_message))
           {
            decision.error_message =
               error_message;

            return(false);
           }
        }

      for(int i = 0;
          i < rejection_count;
          i++)
        {
         if(!rejections[i].valid)
            continue;

         if(!AppendRejection(
               decision,
               rejections[i],
               error_message))
           {
            decision.error_message =
               error_message;

            return(false);
           }
        }

      ResolveFinalState(
         decision);

      decision.summary =
         BuildSummary(
            decision);

      decision.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateRiskDecision(
            decision,
            validation_error))
        {
         decision.valid =
            false;

         decision.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark approved decision consumed.                                |
   //+------------------------------------------------------------------+
   bool MarkConsumed(
      SFTSRiskEngineDecision &decision,
      const datetime    consumed_time,
      string           &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Decision Builder is not initialized.";

         return(false);
        }

      if(consumed_time <= 0)
        {
         error_message =
            "Risk decision consumption time is invalid.";

         return(false);
        }

      if(!decision.valid ||
         !decision.approved ||
         decision.vetoed ||
         decision.rejected)
        {
         error_message =
            "Only a valid approved Risk decision may be consumed.";

         return(false);
        }

      if(decision.consumed)
        {
         error_message =
            "Risk decision has already been consumed.";

         return(false);
        }

      decision.consumed =
         true;

      decision.executable_by_risk =
         false;

      decision.state =
         FTS_RISK_DECISION_STATE_CONSUMED;

      decision.summary =
         BuildSummary(
            decision);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down builder.                                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_next_decision_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return next decision identifier.                                |
   //+------------------------------------------------------------------+
   ulong NextDecisionId()
     {
      return(m_next_decision_id);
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
//| Institutional Risk Decision Engine.                              |
//+------------------------------------------------------------------+
class CFTSRiskDecisionEngine
  {
private:
   SFTSRiskEngineConfig            m_config;
   CFTSRiskDuplicateApprovalGuard  m_duplicate_guard;
   CFTSRiskDecisionBuilder         m_builder;

   bool                            m_initialized;

   //+------------------------------------------------------------------+
   //| Append one rejection to temporary aggregation array.            |
   //+------------------------------------------------------------------+
   bool AppendTemporaryRejection(
      SFTSRiskRejection &destination[],
      int               &destination_count,
      SFTSRiskRejection &rejection,
      string            &error_message)
     {
      error_message =
         "";

      if(!rejection.valid)
         return(true);

      if(destination_count >=
         FTS_MAX_RISK_REJECTIONS)
        {
         error_message =
            "Temporary Risk rejection capacity has been reached.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateRiskRejection(
            rejection,
            validation_error))
        {
         error_message =
            StringFormat(
               "Temporary Risk rejection is invalid: %s",
               validation_error);

         return(false);
        }

      const int new_size =
         destination_count+
         1;

      if(ArrayResize(
            destination,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand temporary Risk rejection storage.";

         return(false);
        }

      destination[
         destination_count] =
         rejection;

      destination_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Create one generated rejection.                                 |
   //+------------------------------------------------------------------+
   SFTSRiskRejection CreateRejection(
      const ENUM_FTS_RISK_REJECTION_REASON reason,
      const ENUM_FTS_RISK_SEVERITY         severity,
      const string                         message,
      const double                         observed_value,
      const double                         permitted_value,
      const bool                           hard_veto)
     {
      SFTSRiskRejection rejection;
      rejection.Reset();

      rejection.reason =
         reason;

      rejection.severity =
         severity;

      rejection.message =
         message;

      rejection.observed_value =
         observed_value;

      rejection.permitted_value =
         permitted_value;

      rejection.hard_veto =
         hard_veto;

      rejection.valid =
         true;

      return(rejection);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskDecisionEngine()
     {
      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize decision engine.                                     |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRiskEngineConfig &configuration,
      string               &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Decision Engine is already initialized.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_config =
         configuration;

      if(!m_duplicate_guard.Initialize(
            error_message))
         return(false);

      if(!m_builder.Initialize(
            error_message))
        {
         m_duplicate_guard.Shutdown();

         return(false);
        }

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Produce final Risk decision from all validator outputs.          |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSEntryCandidate        &candidate,
      SFTSRiskAccountState      &account_state,
      SFTSRiskBrokerConstraints &broker_constraints,
      SFTSRiskExposureState     &exposure_state,
      SFTSRiskBudget            &risk_budget,
      SFTSRiskPositionSize      &position_size,
      SFTSRiskMarginResult      &margin_result,
      SFTSRiskLossLimitResult   &loss_limit_result,
      SFTSRiskRejection         &validator_rejections[],
      const int                  validator_rejection_count,
      SFTSRiskEngineDecision          &history[],
      const int                  history_count,
      const datetime             evaluation_time,
      SFTSRiskEngineDecision          &decision,
      string                    &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Decision Engine is not initialized.";

         decision.error_message =
            error_message;

         return(false);
        }

      if(validator_rejection_count < 0 ||
         validator_rejection_count >
            ArraySize(
               validator_rejections))
        {
         error_message =
            "Risk Decision Engine validator-rejection count is invalid.";

         decision.error_message =
            error_message;

         return(false);
        }

      if(history_count < 0 ||
         history_count >
            ArraySize(
               history))
        {
         error_message =
            "Risk Decision Engine history count is invalid.";

         decision.error_message =
            error_message;

         return(false);
        }

      if(evaluation_time <= 0)
        {
         error_message =
            "Risk Decision Engine evaluation time is invalid.";

         decision.error_message =
            error_message;

         return(false);
        }

      SFTSRiskRejection aggregated_rejections[];
      ArrayResize(
         aggregated_rejections,
         0);

      int aggregated_count =
         0;

      for(int i = 0;
          i < validator_rejection_count;
          i++)
        {
         if(!validator_rejections[i].valid)
            continue;

         if(!AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               validator_rejections[i],
               error_message))
           {
            ArrayFree(
               aggregated_rejections);

            decision.error_message =
               error_message;

            return(false);
           }
        }

      if(m_config.enforce_minimum_risk_reward &&
         candidate.risk.minimum_risk_reward+
            FTS_RISK_NUMERIC_EPSILON <
         m_config.minimum_risk_reward)
        {
         SFTSRiskRejection rr_rejection =
            CreateRejection(
               FTS_RISK_REJECTION_MINIMUM_RR_NOT_MET,
               FTS_RISK_SEVERITY_HIGH,
               StringFormat(
                  "Entry minimum RR %.8f is below configured minimum %.8f.",
                  candidate.risk.minimum_risk_reward,
                  m_config.minimum_risk_reward),
               candidate.risk.minimum_risk_reward,
               m_config.minimum_risk_reward,
               true);

         if(!AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               rr_rejection,
               error_message))
           {
            ArrayFree(
               aggregated_rejections);

            decision.error_message =
               error_message;

            return(false);
           }
        }

      int duplicate_index =
         -1;

      string duplicate_error =
         "";

      const bool duplicate_approval =
         candidate.candidate_id != 0 &&
         m_duplicate_guard.HasDuplicateApproval(
            candidate.candidate_id,
            history,
            history_count,
            duplicate_index,
            duplicate_error);

      if(StringLen(
            duplicate_error) > 0)
        {
         ArrayFree(
            aggregated_rejections);

         error_message =
            duplicate_error;

         decision.error_message =
            error_message;

         return(false);
        }

      if(duplicate_approval)
        {
         SFTSRiskRejection duplicate_rejection =
            CreateRejection(
               FTS_RISK_REJECTION_DUPLICATE_APPROVAL,
               FTS_RISK_SEVERITY_CRITICAL,
               StringFormat(
                  "Entry Candidate already has active Risk approval at history index %d.",
                  duplicate_index),
               (double)duplicate_index,
               0.0,
               true);

         if(!AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               duplicate_rejection,
               error_message))
           {
            ArrayFree(
               aggregated_rejections);

            decision.error_message =
               error_message;

            return(false);
           }
        }

      if(!candidate.valid)
        {
         SFTSRiskRejection invalid_candidate =
            CreateRejection(
               FTS_RISK_REJECTION_INVALID_ENTRY_CANDIDATE,
               FTS_RISK_SEVERITY_CRITICAL,
               "Risk Decision Engine received an invalid Entry Candidate.",
               0.0,
               1.0,
               true);

         if(!AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               invalid_candidate,
               error_message))
           {
            ArrayFree(
               aggregated_rejections);

            decision.error_message =
               error_message;

            return(false);
           }
        }

      if(m_config.require_risk_eligible_entry &&
         candidate.valid &&
         !candidate.IsRiskEligible())
        {
         SFTSRiskRejection ineligible_candidate =
            CreateRejection(
               FTS_RISK_REJECTION_ENTRY_NOT_RISK_ELIGIBLE,
               FTS_RISK_SEVERITY_HIGH,
               "Entry Candidate is not risk-eligible.",
               0.0,
               1.0,
               true);

         if(!AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               ineligible_candidate,
               error_message))
           {
            ArrayFree(
               aggregated_rejections);

            decision.error_message =
               error_message;

            return(false);
           }
        }

      if(m_config.reject_structural_veto &&
         (candidate.confirmation.structural_veto ||
          candidate.hard_veto_count > 0))
        {
         SFTSRiskRejection structural_veto =
            CreateRejection(
               FTS_RISK_REJECTION_STRUCTURAL_VETO,
               FTS_RISK_SEVERITY_CRITICAL,
               "Entry Candidate carries structural veto evidence.",
               (double)candidate.hard_veto_count,
               0.0,
               true);

         if(!AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               structural_veto,
               error_message))
           {
            ArrayFree(
               aggregated_rejections);

            decision.error_message =
               error_message;

            return(false);
           }
        }

      if(aggregated_count == 0)
        {
         string validation_error =
            "";

         if(!FTSValidateRiskAccountState(
               account_state,
               validation_error))
           {
            SFTSRiskRejection rejection =
               CreateRejection(
                  FTS_RISK_REJECTION_ACCOUNT_STATE_INVALID,
                  FTS_RISK_SEVERITY_CRITICAL,
                  StringFormat(
                     "Account state is invalid: %s",
                     validation_error),
                  0.0,
                  1.0,
                  true);

            AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               rejection,
               error_message);
           }

         validation_error =
            "";

         if(!FTSValidateRiskBrokerConstraints(
               broker_constraints,
               validation_error))
           {
            SFTSRiskRejection rejection =
               CreateRejection(
                  FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
                  FTS_RISK_SEVERITY_CRITICAL,
                  StringFormat(
                     "Broker constraints are invalid: %s",
                     validation_error),
                  0.0,
                  1.0,
                  true);

            AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               rejection,
               error_message);
           }

         validation_error =
            "";

         if(!FTSValidateRiskExposureState(
               exposure_state,
               validation_error))
           {
            SFTSRiskRejection rejection =
               CreateRejection(
                  FTS_RISK_REJECTION_PORTFOLIO_RISK_LIMIT,
                  FTS_RISK_SEVERITY_CRITICAL,
                  StringFormat(
                     "Exposure state is invalid: %s",
                     validation_error),
                  0.0,
                  1.0,
                  true);

            AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               rejection,
               error_message);
           }

         validation_error =
            "";

         if(!FTSValidateRiskBudget(
               risk_budget,
               validation_error))
           {
            SFTSRiskRejection rejection =
               CreateRejection(
                  FTS_RISK_REJECTION_RISK_BUDGET_INVALID,
                  FTS_RISK_SEVERITY_CRITICAL,
                  StringFormat(
                     "Risk budget is invalid: %s",
                     validation_error),
                  0.0,
                  1.0,
                  true);

            AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               rejection,
               error_message);
           }

         validation_error =
            "";

         if(!FTSValidateRiskPositionSize(
               position_size,
               validation_error))
           {
            SFTSRiskRejection rejection =
               CreateRejection(
                  FTS_RISK_REJECTION_POSITION_SIZE_INVALID,
                  FTS_RISK_SEVERITY_CRITICAL,
                  StringFormat(
                     "Position size is invalid: %s",
                     validation_error),
                  0.0,
                  1.0,
                  true);

            AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               rejection,
               error_message);
           }

         validation_error =
            "";

         if(!FTSValidateRiskMarginResult(
               margin_result,
               validation_error) ||
            !margin_result.sufficient_margin ||
            !margin_result.free_margin_passed ||
            !margin_result.margin_usage_passed)
           {
            SFTSRiskRejection rejection =
               CreateRejection(
                  FTS_RISK_REJECTION_INSUFFICIENT_MARGIN,
                  FTS_RISK_SEVERITY_CRITICAL,
                  StringFormat(
                     "Margin result is unsafe: %s",
                     validation_error),
                  margin_result.required_margin,
                  margin_result.free_margin_before,
                  true);

            AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               rejection,
               error_message);
           }

         validation_error =
            "";

         if(!FTSValidateRiskLossLimitResult(
               loss_limit_result,
               validation_error) ||
            !loss_limit_result.daily_loss_passed ||
            !loss_limit_result.drawdown_passed)
           {
            SFTSRiskRejection rejection =
               CreateRejection(
                  FTS_RISK_REJECTION_DAILY_LOSS_LIMIT,
                  FTS_RISK_SEVERITY_CRITICAL,
                  StringFormat(
                     "Loss-limit result is unsafe: %s",
                     validation_error),
                  loss_limit_result.daily_loss_percent,
                  loss_limit_result.maximum_daily_loss_percent,
                  true);

            AppendTemporaryRejection(
               aggregated_rejections,
               aggregated_count,
               rejection,
               error_message);
           }
        }

      const bool built =
         m_builder.Build(
            candidate,
            account_state,
            broker_constraints,
            exposure_state,
            risk_budget,
            position_size,
            margin_result,
            loss_limit_result,
            aggregated_rejections,
            aggregated_count,
            evaluation_time,
            decision,
            error_message);

      ArrayFree(
         aggregated_rejections);

      if(!built)
         return(false);

      if(decision.approved &&
         !decision.IsApproved())
        {
         decision.valid =
            false;

         decision.error_message =
            "Risk Decision Engine produced an internally inconsistent approval.";

         error_message =
            decision.error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark an approved decision consumed.                             |
   //+------------------------------------------------------------------+
   bool ConsumeApproval(
      SFTSRiskEngineDecision &decision,
      const datetime    consumed_time,
      string           &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Decision Engine is not initialized.";

         return(false);
        }

      return(
         m_builder.MarkConsumed(
            decision,
            consumed_time,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Shut down decision engine.                                      |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_builder.Shutdown();
      m_duplicate_guard.Shutdown();

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(
         m_initialized &&
         m_duplicate_guard.IsInitialized() &&
         m_builder.IsInitialized());
     }
  };
  
  //+------------------------------------------------------------------+
//| Complete institutional Risk Management Engine orchestrator.      |
//+------------------------------------------------------------------+
class CFTSRiskManagementEngine : public CFTSModule
  {
private:
   string                            m_symbol;
   ENUM_TIMEFRAMES                   m_timeframe;

   SFTSRiskEngineConfig              m_config;
   ENUM_FTS_RISK_ENGINE_STATE        m_state;

   CFTSRiskAccountStateProvider      m_account_state_provider;
   CFTSRiskAccountValidator          m_account_validator;

   CFTSRiskBrokerConstraintsProvider m_broker_constraints_provider;
   CFTSRiskBrokerValidator           m_broker_validator;

   CFTSRiskBudgetCalculator          m_budget_calculator;
   CFTSRiskPositionSizer             m_position_sizer;
   CFTSRiskMarginValidator           m_margin_validator;

   CFTSRiskExposureProvider          m_exposure_provider;
   CFTSRiskExposureValidator         m_exposure_validator;

   CFTSRiskLossLimitValidator        m_loss_limit_validator;
   CFTSRiskDecisionEngine            m_decision_engine;

   SFTSRiskEngineDecision                  m_decisions[];

   // Active immutable request binding used by the authoritative
   // Evaluate(request,candidate,decision,...) route.
   bool                               m_authoritative_request_active;
   ulong                              m_authoritative_request_id;
   ulong                              m_authoritative_adapter_cycle_id;
   ulong                              m_authoritative_analysis_cycle_id;
   ulong                              m_authoritative_authority_cycle_id;
   string                             m_authoritative_request_fingerprint;
   string                             m_authoritative_candidate_fingerprint;

   SFTSRiskStatistics                m_statistics;
   SFTSRiskEngineSnapshot            m_snapshot;

   CFTSRuntimeContext               *m_runtime_context;
   CFTSLogger                       *m_logger;
   CFTSErrorHandler                 *m_error_handler;
   CFTSPerformanceMonitor           *m_performance_monitor;
   CFTSEventBus                     *m_event_bus;

   ulong                             m_evaluation_cycle;

   datetime                          m_initialization_time;
   datetime                          m_last_evaluation_time;
   datetime                          m_last_success_time;
   datetime                          m_last_failure_time;

   string                            m_last_error;

   bool                              m_configured;
   bool                              m_initialized;
   bool                              m_running;

   //+------------------------------------------------------------------+
   //| Clear the transient immutable request binding.                  |
   //+------------------------------------------------------------------+
   void ClearAuthoritativeRequestBinding()
     {
      m_authoritative_request_active=false;
      m_authoritative_request_id=0;
      m_authoritative_adapter_cycle_id=0;
      m_authoritative_analysis_cycle_id=0;
      m_authoritative_authority_cycle_id=0;
      m_authoritative_request_fingerprint="";
      m_authoritative_candidate_fingerprint="";
     }

   //+------------------------------------------------------------------+
   //| Validate immutable request against its source evidence object.  |
   //+------------------------------------------------------------------+
   bool ValidateAuthoritativeRiskRequest(
      SFTSRiskEvaluationRequest &request,
      SFTSEntryCandidate        &candidate,
      string                    &error_message)
     {
      error_message="";

      string request_error="";
      if(!request.Validate(request_error))
        {
         error_message="Immutable Risk request is invalid: "+request_error;
         return(false);
        }

      if(request.consumed || request.risk_decision_created ||
         request.risk_approved || request.risk_vetoed)
        {
         error_message="Immutable Risk request already contains downstream authority.";
         return(false);
        }

      const datetime now=SafeCurrentTime();
      if(request.candidate_expiration_time>0 && now>=request.candidate_expiration_time)
        {
         error_message="Immutable Risk request has expired.";
         return(false);
        }

      if(!candidate.IsRiskEligible())
        {
         error_message="Source Entry Candidate is not Risk eligible.";
         return(false);
        }

      if(request.candidate_id!=candidate.candidate_id ||
         request.symbol!=candidate.symbol ||
         request.timeframe!=candidate.timeframe)
        {
         error_message="Immutable Risk request identity does not match the source Entry Candidate.";
         return(false);
        }

      const bool direction_matches=
         ((request.direction==FTS_RISK_REQUEST_DIRECTION_BUY &&
           candidate.direction==FTS_ENTRY_BUY && candidate.buy_candidate && !candidate.sell_candidate) ||
          (request.direction==FTS_RISK_REQUEST_DIRECTION_SELL &&
           candidate.direction==FTS_ENTRY_SELL && candidate.sell_candidate && !candidate.buy_candidate));

      if(!direction_matches)
        {
         error_message="Immutable Risk request direction does not match the source Entry Candidate.";
         return(false);
        }

      const double price_tolerance=MathMax(_Point*0.5,FTS_RISK_NUMERIC_EPSILON);
      if(MathAbs(request.proposed_entry_price-candidate.entry_price.calculated_price)>price_tolerance ||
         MathAbs(request.proposed_stop_loss_price-candidate.stop_loss.calculated_price)>price_tolerance ||
         MathAbs(request.risk_distance-candidate.risk.risk_distance)>price_tolerance)
        {
         error_message="Immutable Risk request price geometry does not match the source Entry Candidate.";
         return(false);
        }

      if(request.target_count!=candidate.take_profit.valid_target_count ||
         request.target_count<=0 || request.target_count>FTS_ENTRY_RISK_ADAPTER_MAX_TARGETS)
        {
         error_message="Immutable Risk request target count does not match the source Entry Candidate.";
         return(false);
        }

      for(int i=0;i<request.target_count;i++)
        {
         if(!candidate.take_profit.targets[i].valid ||
            MathAbs(request.targets[i].price-candidate.take_profit.targets[i].target_price)>price_tolerance ||
            MathAbs(request.targets[i].allocation_percent-candidate.take_profit.targets[i].close_percentage)>FTS_ENTRY_RISK_ALLOCATION_TOLERANCE)
           {
            error_message=StringFormat("Immutable Risk request target %d does not match the source Entry Candidate.",i+1);
            return(false);
           }
        }

      if(request.candidate_created_time!=candidate.creation_time ||
         request.candidate_expiration_time!=candidate.expiration_time)
        {
         error_message="Immutable Risk request timestamps do not match the source Entry Candidate.";
         return(false);
        }

      if(StringLen(request.request_fingerprint)==0 ||
         StringLen(request.candidate_fingerprint)==0 ||
         StringLen(request.analysis_fingerprint)==0 ||
         StringLen(request.configuration_fingerprint)==0)
        {
         error_message="Immutable Risk request fingerprints are incomplete.";
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return safe current time.                                       |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      return(
         FTSRiskSafeCurrentTime());
     }

   //+------------------------------------------------------------------+
   //| Validate configured external dependencies.                      |
   //+------------------------------------------------------------------+
   bool ValidateDependencies(
      string &error_message)
     {
      error_message =
         "";

      if(m_runtime_context == NULL)
        {
         error_message =
            "Risk Management Engine Runtime Context dependency is null.";

         return(false);
        }

      if(!m_runtime_context.IsInitialized())
        {
         error_message =
            "Risk Management Engine Runtime Context is not initialized.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate initialized internal state.                            |
   //+------------------------------------------------------------------+
   bool ValidateState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Management Engine is not initialized.";

         return(false);
        }

      if(StringLen(
            m_symbol) == 0)
        {
         error_message =
            "Risk Management Engine symbol is empty.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            m_timeframe))
        {
         error_message =
            "Risk Management Engine timeframe is invalid.";

         return(false);
        }

      if(!m_account_state_provider.IsInitialized() ||
         !m_account_validator.IsInitialized() ||
         !m_broker_constraints_provider.IsInitialized() ||
         !m_broker_validator.IsInitialized() ||
         !m_budget_calculator.IsInitialized() ||
         !m_position_sizer.IsInitialized() ||
         !m_margin_validator.IsInitialized() ||
         !m_exposure_provider.IsInitialized() ||
         !m_exposure_validator.IsInitialized() ||
         !m_loss_limit_validator.IsInitialized() ||
         !m_decision_engine.IsInitialized())
        {
         error_message =
            "One or more Risk Management Engine subcomponents are not initialized.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Record operation performance.                                   |
   //+------------------------------------------------------------------+
   void RecordPerformance(
      const string metric_name,
      const ulong  started_at,
      const bool   succeeded)
     {
      if(m_performance_monitor == NULL)
         return;

      const ulong elapsed =
         GetMicrosecondCount()-
         started_at;

      m_performance_monitor.Record(
         metric_name,
         elapsed,
         succeeded);
     }

   //+------------------------------------------------------------------+
   //| Record engine failure.                                          |
   //+------------------------------------------------------------------+
   bool RecordFailure(
      const string operation,
      const string error_message)
     {
      m_last_failure_time =
         SafeCurrentTime();

      m_last_error =
         error_message;

      m_statistics.last_failure_time =
         m_last_failure_time;

      m_statistics.last_error =
         error_message;

      m_state =
         FTS_RISK_ENGINE_FAILED;

      if(m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_GENERAL,
            "RiskManagementEngine",
            StringFormat(
               "%s failed: %s",
               operation,
               error_message),
            GetLastError());
        }

      UpdateSnapshot();

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Append one rejection to a temporary rejection array.            |
   //+------------------------------------------------------------------+
   bool AppendTemporaryRejection(
      SFTSRiskRejection &rejections[],
      int               &rejection_count,
      SFTSRiskRejection &rejection,
      string            &error_message)
     {
      error_message =
         "";

      if(!rejection.valid)
         return(true);

      if(rejection_count >=
         FTS_MAX_RISK_REJECTIONS)
        {
         error_message =
            "Temporary Risk rejection capacity has been reached.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateRiskRejection(
            rejection,
            validation_error))
        {
         error_message =
            StringFormat(
               "Temporary Risk rejection is invalid: %s",
               validation_error);

         return(false);
        }

      const int new_size =
         rejection_count+
         1;

      if(ArrayResize(
            rejections,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand temporary Risk rejection storage.";

         return(false);
        }

      rejections[
         rejection_count] =
         rejection;

      rejection_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Create one generated rejection.                                 |
   //+------------------------------------------------------------------+
   void CreateRejection(
      SFTSRiskRejection                    &rejection,
      const ENUM_FTS_RISK_REJECTION_REASON reason,
      const ENUM_FTS_RISK_SEVERITY         severity,
      const string                         message,
      const double                         observed_value,
      const double                         permitted_value,
      const bool                           hard_veto)
     {
      rejection.Reset();

      rejection.reason =
         reason;

      rejection.severity =
         severity;

      rejection.message =
         message;

      rejection.observed_value =
         observed_value;

      rejection.permitted_value =
         permitted_value;

      rejection.hard_veto =
         hard_veto;

      rejection.valid =
         true;
     }

   //+------------------------------------------------------------------+
   //| Append generated rejection to temporary storage.                |
   //+------------------------------------------------------------------+
   bool AppendGeneratedRejection(
      SFTSRiskRejection                    &rejections[],
      int                                 &rejection_count,
      const ENUM_FTS_RISK_REJECTION_REASON reason,
      const ENUM_FTS_RISK_SEVERITY         severity,
      const string                         message,
      const double                         observed_value,
      const double                         permitted_value,
      const bool                           hard_veto,
      string                              &error_message)
     {
      SFTSRiskRejection rejection;
      CreateRejection(
         rejection,
         reason,
         severity,
         message,
         observed_value,
         permitted_value,
         hard_veto);

      return(
         AppendTemporaryRejection(
            rejections,
            rejection_count,
            rejection,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest persistent decision index.                        |
   //+------------------------------------------------------------------+
   int LatestDecisionIndex()
     {
      const int decision_count =
         ArraySize(
            m_decisions);

      if(decision_count <= 0)
         return(-1);

      return(
         decision_count-1);
     }

   //+------------------------------------------------------------------+
   //| Persist one complete Risk decision.                             |
   //+------------------------------------------------------------------+
   bool CommitDecision(
      SFTSRiskEngineDecision &decision,
      string           &error_message)
     {
      error_message =
         "";

      if(ArraySize(
            m_decisions) >=
         FTS_MAX_RISK_DECISIONS)
        {
         error_message =
            "Persistent Risk decision capacity has been reached.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateRiskDecision(
            decision,
            validation_error))
        {
         error_message =
            StringFormat(
               "Risk decision cannot be persisted: %s",
               validation_error);

         return(false);
        }

      const int decision_count =
         ArraySize(
            m_decisions);

      if(ArrayResize(
            m_decisions,
            decision_count+1) !=
         decision_count+1)
        {
         error_message =
            "Unable to expand persistent Risk decision storage.";

         return(false);
        }

      m_decisions[
         decision_count] =
         decision;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update cumulative statistics from one persisted decision.       |
   //+------------------------------------------------------------------+
   void UpdateDecisionStatistics(
      SFTSRiskEngineDecision &decision)
     {
      if(decision.approved)
        {
         m_statistics.approved_decisions++;

         m_statistics.last_approval_time =
            decision.evaluation_time;

         m_statistics.cumulative_approved_risk_money +=
            decision.position_size.monetary_risk;

         m_statistics.cumulative_approved_volume +=
            decision.position_size.normalized_volume;

         if(decision.position_size.monetary_risk >
            m_statistics.highest_approved_risk_money)
           {
            m_statistics.highest_approved_risk_money =
               decision.position_size.monetary_risk;
           }

         if(decision.position_size.normalized_volume >
            m_statistics.highest_approved_volume)
           {
            m_statistics.highest_approved_volume =
               decision.position_size.normalized_volume;
           }
        }

      if(decision.rejected)
        {
         m_statistics.rejected_decisions++;

         m_statistics.last_rejection_time =
            decision.evaluation_time;
        }

      if(decision.vetoed)
        {
         m_statistics.vetoed_decisions++;

         m_statistics.last_veto_time =
            decision.evaluation_time;
        }

      for(int i = 0;
          i < decision.rejection_count;
          i++)
        {
         switch(decision.rejections[i].reason)
           {
            case FTS_RISK_REJECTION_STRUCTURAL_VETO:
               m_statistics.structural_vetoes++;
               break;

            case FTS_RISK_REJECTION_ACCOUNT_STATE_INVALID:
            case FTS_RISK_REJECTION_ACCOUNT_TRADING_DISABLED:
            case FTS_RISK_REJECTION_TERMINAL_TRADING_DISABLED:
               m_statistics.account_rejections++;
               break;

            case FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED:
            case FTS_RISK_REJECTION_MARKET_CLOSED:
            case FTS_RISK_REJECTION_INVALID_STOP_DISTANCE:
            case FTS_RISK_REJECTION_STOP_TOO_CLOSE:
            case FTS_RISK_REJECTION_STOP_TOO_FAR:
            case FTS_RISK_REJECTION_VOLUME_BELOW_MINIMUM:
            case FTS_RISK_REJECTION_VOLUME_ABOVE_MAXIMUM:
            case FTS_RISK_REJECTION_VOLUME_STEP_INVALID:
               m_statistics.broker_rejections++;
               break;

            case FTS_RISK_REJECTION_RISK_BUDGET_INVALID:
            case FTS_RISK_REJECTION_POSITION_SIZE_INVALID:
               m_statistics.sizing_rejections++;
               break;

            case FTS_RISK_REJECTION_MARGIN_CALCULATION_FAILED:
            case FTS_RISK_REJECTION_INSUFFICIENT_MARGIN:
            case FTS_RISK_REJECTION_FREE_MARGIN_LOW:
            case FTS_RISK_REJECTION_MARGIN_USAGE_HIGH:
               m_statistics.margin_rejections++;
               break;

            case FTS_RISK_REJECTION_DAILY_LOSS_LIMIT:
               m_statistics.loss_limit_vetoes++;
               break;

            case FTS_RISK_REJECTION_DRAWDOWN_LIMIT:
               m_statistics.drawdown_vetoes++;
               break;

            case FTS_RISK_REJECTION_PORTFOLIO_RISK_LIMIT:
            case FTS_RISK_REJECTION_SYMBOL_RISK_LIMIT:
               m_statistics.exposure_rejections++;
               break;

            case FTS_RISK_REJECTION_MAX_POSITIONS:
            case FTS_RISK_REJECTION_MAX_SYMBOL_POSITIONS:
            case FTS_RISK_REJECTION_MAX_CORRELATED_POSITIONS:
               m_statistics.position_limit_rejections++;
               break;

            default:
               break;
           }
        }
     }

   //+------------------------------------------------------------------+
   //| Publish Risk decision event.                                    |
   //+------------------------------------------------------------------+
   bool PublishDecisionEvent(
      SFTSRiskEngineDecision &decision)
     {
      if(!m_config.publish_events ||
         m_event_bus == NULL)
         return(true);

      SFTSEvent event;
      event.Reset();

      event.type =
         FTS_EVENT_CUSTOM;

      event.priority =
         decision.vetoed ?
         FTS_EVENT_PRIORITY_CRITICAL :
         decision.approved ?
         FTS_EVENT_PRIORITY_HIGH :
         FTS_EVENT_PRIORITY_NORMAL;

      event.dispatch_mode =
         FTS_EVENT_DISPATCH_SYNCHRONOUS;

      event.source =
         "RiskManagementEngine";

      event.symbol =
         decision.symbol;

      event.timeframe =
         decision.timeframe;

      event.datetime_value_1 =
         decision.evaluation_time;

      event.datetime_value_2 =
         decision.expiration_time;

      event.double_value_1 =
         decision.position_size.normalized_volume;

      event.double_value_2 =
         decision.position_size.monetary_risk;

      event.integer_value_1 =
         (long)decision.decision;

      event.integer_value_2 =
         (long)decision.highest_severity;

      if(decision.approved)
         event.text_value_1 =
            "RISK_DECISION_APPROVED";
      else
      if(decision.vetoed)
         event.text_value_1 =
            "RISK_DECISION_VETOED";
      else
         event.text_value_1 =
            "RISK_DECISION_REJECTED";

      event.text_value_2 =
         decision.summary;

      string publish_error =
         "";

      if(m_event_bus.Publish(
            event,
            publish_error))
        {
         if(decision.approved)
            m_statistics.published_approval_events++;
         else
            m_statistics.published_rejection_events++;

         return(true);
        }

      m_statistics.publication_failures++;

      if(m_logger != NULL)
        {
         m_logger.Warn(
            FTS_CATEGORY_GENERAL,
            "RiskManagementEngine",
            StringFormat(
               "Risk decision event publication failed: %s",
               publish_error));
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Log one Risk decision.                                          |
   //+------------------------------------------------------------------+
   void LogDecision(
      SFTSRiskEngineDecision &decision)
     {
      if(m_logger == NULL)
         return;

      if(decision.approved &&
         m_config.log_approvals)
        {
         m_logger.Info(
            FTS_CATEGORY_GENERAL,
            "RiskManagementEngine",
            StringFormat(
               "Risk approval: %s",
               FTSRiskDecisionToText(
                  decision)));

         return;
        }

      if(decision.vetoed &&
         m_config.log_vetoes)
        {
         m_logger.Error(
            FTS_CATEGORY_GENERAL,
            "RiskManagementEngine",
            StringFormat(
               "Risk veto: %s",
               FTSRiskDecisionToText(
                  decision)),
            0);

         return;
        }

      if(decision.rejected &&
         m_config.log_rejections)
        {
         m_logger.Warn(
            FTS_CATEGORY_GENERAL,
            "RiskManagementEngine",
            StringFormat(
               "Risk rejection: %s",
               FTSRiskDecisionToText(
                  decision)));
        }
     }

   //+------------------------------------------------------------------+
   //| Rebuild public snapshot.                                        |
   //+------------------------------------------------------------------+
   void UpdateSnapshot()
     {
      m_snapshot.symbol =
         m_symbol;

      m_snapshot.timeframe =
         m_timeframe;

      m_snapshot.state =
         m_state;

      m_snapshot.evaluation_cycle =
         m_evaluation_cycle;

      m_snapshot.decision_count =
         (ulong)ArraySize(
            m_decisions);

      m_snapshot.initialization_time =
         m_initialization_time;

      m_snapshot.last_evaluation_time =
         m_last_evaluation_time;

      m_snapshot.latest_decision =
         FTS_RISK_DECISION_NONE;

      m_snapshot.latest_decision_time =
         0;

      m_snapshot.latest_approved_volume =
         0.0;

      m_snapshot.latest_risk_money =
         0.0;

      m_snapshot.latest_required_margin =
         0.0;

      m_snapshot.current_daily_loss_percent =
         0.0;

      m_snapshot.current_drawdown_percent =
         0.0;

      m_snapshot.current_portfolio_risk_percent =
         0.0;

      m_snapshot.has_latest_decision =
         false;

      m_snapshot.latest_approved =
         false;

      m_snapshot.latest_vetoed =
         false;

      const int latest_index =
         LatestDecisionIndex();

      if(latest_index >= 0)
        {
         m_snapshot.latest_decision =
            m_decisions[
               latest_index].decision;

         m_snapshot.latest_decision_time =
            m_decisions[
               latest_index].evaluation_time;

         m_snapshot.latest_approved_volume =
            m_decisions[
               latest_index].position_size.normalized_volume;

         m_snapshot.latest_risk_money =
            m_decisions[
               latest_index].position_size.monetary_risk;

         m_snapshot.latest_required_margin =
            m_decisions[
               latest_index].margin_result.required_margin;

         m_snapshot.current_daily_loss_percent =
            m_decisions[
               latest_index].account_state.daily_loss_percent;

         m_snapshot.current_drawdown_percent =
            m_decisions[
               latest_index].account_state.drawdown_percent;

         m_snapshot.current_portfolio_risk_percent =
            m_decisions[
               latest_index].exposure_state.portfolio_risk_percent;

         m_snapshot.has_latest_decision =
            true;

         m_snapshot.latest_approved =
            m_decisions[
               latest_index].IsApproved();

         m_snapshot.latest_vetoed =
            m_decisions[
               latest_index].vetoed;
        }

      m_snapshot.configured =
         m_configured;

      m_snapshot.initialized =
         m_initialized;

      m_snapshot.running =
         m_running;

      m_snapshot.valid =
         m_initialized &&
         m_runtime_context != NULL &&
         m_account_state_provider.IsInitialized() &&
         m_account_validator.IsInitialized() &&
         m_broker_constraints_provider.IsInitialized() &&
         m_broker_validator.IsInitialized() &&
         m_budget_calculator.IsInitialized() &&
         m_position_sizer.IsInitialized() &&
         m_margin_validator.IsInitialized() &&
         m_exposure_provider.IsInitialized() &&
         m_exposure_validator.IsInitialized() &&
         m_loss_limit_validator.IsInitialized() &&
         m_decision_engine.IsInitialized();

      m_snapshot.operational =
         m_snapshot.valid &&
         m_running &&
         m_state ==
            FTS_RISK_ENGINE_RUNNING;

      m_snapshot.last_error =
         m_last_error;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskManagementEngine()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_state =
         FTS_RISK_ENGINE_UNINITIALIZED;

      m_runtime_context =
         NULL;

      m_logger =
         NULL;

      m_error_handler =
         NULL;

      m_performance_monitor =
         NULL;

      m_event_bus =
         NULL;

      m_evaluation_cycle =
         0;

      m_initialization_time =
         0;

      m_last_evaluation_time =
         0;

      m_last_success_time =
         0;

      m_last_failure_time =
         0;

      m_last_error =
         "";

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      ClearAuthoritativeRequestBinding();

      m_statistics.Reset();
      m_snapshot.Reset();

      ArrayFree(
         m_decisions);
     }

   //+------------------------------------------------------------------+
   //| Return module name.                                             |
   //+------------------------------------------------------------------+
   virtual string Name()
     {
      return(
         "RiskManagementEngine");
     }

   //+------------------------------------------------------------------+
   //| Configure Risk Management Engine.                               |
   //+------------------------------------------------------------------+
   bool Configure(
      const string            symbol,
      const ENUM_TIMEFRAMES   timeframe,
      SFTSRiskEngineConfig   &configuration,
      CFTSRuntimeContext     *runtime_context,
      CFTSLogger             *logger,
      CFTSErrorHandler       *error_handler,
      CFTSPerformanceMonitor *performance_monitor,
      CFTSEventBus           *event_bus,
      string                 &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Management Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Risk Management Engine symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Risk Management Engine timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(runtime_context == NULL)
        {
         error_message =
            "Risk Management Engine Runtime Context cannot be null.";

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_runtime_context =
         runtime_context;

      m_logger =
         logger;

      m_error_handler =
         error_handler;

      m_performance_monitor =
         performance_monitor;

      m_event_bus =
         event_bus;

      m_configured =
         true;

      m_state =
         FTS_RISK_ENGINE_CONFIGURED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize all Risk Management subcomponents.                   |
   //+------------------------------------------------------------------+
   virtual bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Management Engine is already initialized.";

         return(false);
        }

      if(!m_configured)
        {
         error_message =
            "Risk Management Engine has not been configured.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_state =
         FTS_RISK_ENGINE_INITIALIZING;

      m_statistics.Reset();

      ArrayFree(
         m_decisions);

      if(!m_account_state_provider.Initialize(
            error_message))
        {
         return(
            RecordFailure(
               "Initialize.AccountStateProvider",
               error_message));
        }

      if(!m_account_validator.Initialize(
            m_config,
            error_message))
        {
         m_account_state_provider.Shutdown();

         return(
            RecordFailure(
               "Initialize.AccountValidator",
               error_message));
        }

      if(!m_broker_constraints_provider.Initialize(
            m_symbol,
            error_message))
        {
         m_account_validator.Shutdown();
         m_account_state_provider.Shutdown();

         return(
            RecordFailure(
               "Initialize.BrokerConstraintsProvider",
               error_message));
        }

      if(!m_broker_validator.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_broker_constraints_provider.Shutdown();
         m_account_validator.Shutdown();
         m_account_state_provider.Shutdown();

         return(
            RecordFailure(
               "Initialize.BrokerValidator",
               error_message));
        }

      if(!m_budget_calculator.Initialize(
            m_config,
            error_message))
        {
         m_broker_validator.Shutdown();
         m_broker_constraints_provider.Shutdown();
         m_account_validator.Shutdown();
         m_account_state_provider.Shutdown();

         return(
            RecordFailure(
               "Initialize.BudgetCalculator",
               error_message));
        }

      if(!m_position_sizer.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_budget_calculator.Shutdown();
         m_broker_validator.Shutdown();
         m_broker_constraints_provider.Shutdown();
         m_account_validator.Shutdown();
         m_account_state_provider.Shutdown();

         return(
            RecordFailure(
               "Initialize.PositionSizer",
               error_message));
        }

      if(!m_margin_validator.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_position_sizer.Shutdown();
         m_budget_calculator.Shutdown();
         m_broker_validator.Shutdown();
         m_broker_constraints_provider.Shutdown();
         m_account_validator.Shutdown();
         m_account_state_provider.Shutdown();

         return(
            RecordFailure(
               "Initialize.MarginValidator",
               error_message));
        }

      if(!m_exposure_provider.Initialize(
            m_symbol,
            error_message))
        {
         m_margin_validator.Shutdown();
         m_position_sizer.Shutdown();
         m_budget_calculator.Shutdown();
         m_broker_validator.Shutdown();
         m_broker_constraints_provider.Shutdown();
         m_account_validator.Shutdown();
         m_account_state_provider.Shutdown();

         return(
            RecordFailure(
               "Initialize.ExposureProvider",
               error_message));
        }

      if(!m_exposure_validator.Initialize(
            m_config,
            error_message))
        {
         m_exposure_provider.Shutdown();
         m_margin_validator.Shutdown();
         m_position_sizer.Shutdown();
         m_budget_calculator.Shutdown();
         m_broker_validator.Shutdown();
         m_broker_constraints_provider.Shutdown();
         m_account_validator.Shutdown();
         m_account_state_provider.Shutdown();

         return(
            RecordFailure(
               "Initialize.ExposureValidator",
               error_message));
        }

      if(!m_loss_limit_validator.Initialize(
            m_config,
            error_message))
        {
         m_exposure_validator.Shutdown();
         m_exposure_provider.Shutdown();
         m_margin_validator.Shutdown();
         m_position_sizer.Shutdown();
         m_budget_calculator.Shutdown();
         m_broker_validator.Shutdown();
         m_broker_constraints_provider.Shutdown();
         m_account_validator.Shutdown();
         m_account_state_provider.Shutdown();

         return(
            RecordFailure(
               "Initialize.LossLimitValidator",
               error_message));
        }

      if(!m_decision_engine.Initialize(
            m_config,
            error_message))
        {
         m_loss_limit_validator.Shutdown();
         m_exposure_validator.Shutdown();
         m_exposure_provider.Shutdown();
         m_margin_validator.Shutdown();
         m_position_sizer.Shutdown();
         m_budget_calculator.Shutdown();
         m_broker_validator.Shutdown();
         m_broker_constraints_provider.Shutdown();
         m_account_validator.Shutdown();
         m_account_state_provider.Shutdown();

         return(
            RecordFailure(
               "Initialize.DecisionEngine",
               error_message));
        }

      m_evaluation_cycle =
         0;

      m_initialization_time =
         SafeCurrentTime();

      m_last_evaluation_time =
         0;

      m_last_success_time =
         0;

      m_last_failure_time =
         0;

      m_last_error =
         "";

      m_statistics.initialization_time =
         m_initialization_time;

      m_initialized =
         true;

      m_running =
         false;

      m_state =
         FTS_RISK_ENGINE_INITIALIZED;

      if(m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "RiskManagementEngine.Evaluate",
            "RiskManagementEngine",
            250000);

         m_performance_monitor.RegisterMetric(
            "RiskManagementEngine.Account",
            "RiskManagementEngine",
            50000);

         m_performance_monitor.RegisterMetric(
            "RiskManagementEngine.Broker",
            "RiskManagementEngine",
            50000);

         m_performance_monitor.RegisterMetric(
            "RiskManagementEngine.Exposure",
            "RiskManagementEngine",
            150000);

         m_performance_monitor.RegisterMetric(
            "RiskManagementEngine.Consume",
            "RiskManagementEngine",
            50000);
        }

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "RiskManagementEngine",
            StringFormat(
               "Initialized symbol=%s timeframe=%s risk_per_trade=%.4f%% "
               "max_daily_loss=%.4f%% max_drawdown=%.4f%% "
               "max_portfolio_risk=%.4f%% max_symbol_risk=%.4f%% "
               "minimum_margin_level=%.2f%% maximum_margin_usage=%.2f%% "
               "minimum_rr=%.4f sizing_method=%d",
               m_symbol,
               EnumToString(
                  m_timeframe),
               m_config.risk_per_trade_percent,
               m_config.maximum_daily_loss_percent,
               m_config.maximum_drawdown_percent,
               m_config.maximum_portfolio_risk_percent,
               m_config.maximum_symbol_risk_percent,
               m_config.minimum_free_margin_percent,
               m_config.maximum_margin_usage_percent,
               m_config.minimum_risk_reward,
               (int)m_config.position_size_method));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start Risk Management Engine.                                   |
   //+------------------------------------------------------------------+
   virtual bool Start(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Management Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Risk Management Engine is already running.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      if(!ValidateState(
            error_message))
         return(false);

      m_running =
         true;

      m_state =
         FTS_RISK_ENGINE_RUNNING;

      m_last_error =
         "";

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop Risk Management Engine while preserving history.           |
   //+------------------------------------------------------------------+
   virtual bool Stop(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
         return(true);

      m_running =
         false;

      m_state =
         FTS_RISK_ENGINE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate an immutable Risk request with bound source evidence.  |
   //| The request is the admission authority; the candidate supplies |
   //| the complete structural evidence required by existing vetoes.  |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSRiskEvaluationRequest &request,
      SFTSEntryCandidate        &candidate,
      SFTSRiskEngineDecision          &decision,
      string                    &error_message)
     {
      decision.Reset();
      error_message="";

      if(m_authoritative_request_active)
        {
         error_message="Another immutable Risk request evaluation is already active.";
         return(false);
        }

      if(!ValidateAuthoritativeRiskRequest(request,candidate,error_message))
         return(RecordFailure("Evaluate.AuthoritativeRequest",error_message));

      m_authoritative_request_active=true;
      m_authoritative_request_id=request.request_id;
      m_authoritative_adapter_cycle_id=request.adapter_cycle_id;
      m_authoritative_analysis_cycle_id=request.analysis_cycle_id;
      m_authoritative_authority_cycle_id=request.trading_authority_cycle_id;
      m_authoritative_request_fingerprint=request.request_fingerprint;
      m_authoritative_candidate_fingerprint=request.candidate_fingerprint;

      const bool evaluated=EvaluateBoundCandidateInternal(candidate,decision,error_message);

      if(evaluated)
        {
         decision.risk_request_id=m_authoritative_request_id;
         decision.risk_request_adapter_cycle_id=m_authoritative_adapter_cycle_id;
         decision.risk_request_analysis_cycle_id=m_authoritative_analysis_cycle_id;
         decision.risk_request_authority_cycle_id=m_authoritative_authority_cycle_id;
         decision.risk_request_fingerprint=m_authoritative_request_fingerprint;
         decision.source_candidate_fingerprint=m_authoritative_candidate_fingerprint;
         decision.request_authoritative=true;
        }

      ClearAuthoritativeRequestBinding();

      if(!evaluated)
         return(false);

      if(!decision.request_authoritative ||
         decision.risk_request_id!=request.request_id ||
         decision.risk_request_fingerprint!=request.request_fingerprint)
        {
         error_message="Risk Decision was not bound to the authoritative immutable request.";
         return(RecordFailure("Evaluate.AuthoritativeBinding",error_message));
        }

      request.risk_decision_created=true;
      request.risk_approved=decision.IsApproved();
      request.risk_vetoed=decision.vetoed;

      return(true);
     }

private:
   //+------------------------------------------------------------------+
   //| Internal bound-candidate Risk evaluation implementation.         |
   //| Reachable only after immutable request admission has succeeded.  |
   //+------------------------------------------------------------------+
   bool EvaluateBoundCandidateInternal(
      SFTSEntryCandidate &candidate,
      SFTSRiskEngineDecision   &decision,
      string             &error_message)
{
      decision.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Risk Management Engine must be initialized and running.";

         return(false);
        }

      if(!ValidateState(
            error_message))
        {
         return(
            RecordFailure(
               "Evaluate.State",
               error_message));
        }

      if(!ValidateDependencies(
            error_message))
        {
         return(
            RecordFailure(
               "Evaluate.Dependencies",
               error_message));
        }

      const ulong evaluation_started =
         GetMicrosecondCount();

      m_evaluation_cycle++;

      m_statistics.evaluation_attempts++;

      const datetime evaluation_time =
         SafeCurrentTime();

      m_last_evaluation_time =
         evaluation_time;

      m_statistics.last_evaluation_time =
         evaluation_time;

      SFTSRiskRejection validator_rejections[];
      ArrayResize(
         validator_rejections,
         0);

      int validator_rejection_count =
         0;

      SFTSRiskAccountState account_state;
      account_state.Reset();

      SFTSRiskBrokerConstraints broker_constraints;
      broker_constraints.Reset();

      SFTSRiskExposureState exposure_state;
      exposure_state.Reset();

      SFTSRiskBudget risk_budget;
      risk_budget.Reset();

      SFTSRiskPositionSize position_size;
      position_size.Reset();

      SFTSRiskMarginResult margin_result;
      margin_result.Reset();

      SFTSRiskLossLimitResult loss_limit_result;
      loss_limit_result.Reset();

      string stage_error =
         "";

      SFTSRiskRejection stage_rejection;
      stage_rejection.Reset();

      const ulong account_started =
         GetMicrosecondCount();

      if(!m_account_state_provider.Capture(
            account_state,
            stage_error))
        {
         if(!AppendGeneratedRejection(
               validator_rejections,
               validator_rejection_count,
               FTS_RISK_REJECTION_ACCOUNT_STATE_INVALID,
               FTS_RISK_SEVERITY_CRITICAL,
               StringFormat(
                  "Account-state capture failed: %s",
                  stage_error),
               0.0,
               1.0,
               true,
               error_message))
           {
            ArrayFree(
               validator_rejections);

            RecordPerformance(
               "RiskManagementEngine.Account",
               account_started,
               false);

            RecordPerformance(
               "RiskManagementEngine.Evaluate",
               evaluation_started,
               false);

            m_statistics.failed_evaluations++;

            return(
               RecordFailure(
                  "Evaluate.AccountCapture",
                  error_message));
           }
        }
      else
        {
         if(!m_account_validator.Validate(
               account_state,
               stage_rejection,
               stage_error))
           {
            if(!AppendTemporaryRejection(
                  validator_rejections,
                  validator_rejection_count,
                  stage_rejection,
                  error_message))
              {
               ArrayFree(
                  validator_rejections);

               RecordPerformance(
                  "RiskManagementEngine.Account",
                  account_started,
                  false);

               RecordPerformance(
                  "RiskManagementEngine.Evaluate",
                  evaluation_started,
                  false);

               m_statistics.failed_evaluations++;

               return(
                  RecordFailure(
                     "Evaluate.AccountValidation",
                     error_message));
              }
           }
        }

      RecordPerformance(
         "RiskManagementEngine.Account",
         account_started,
         account_state.valid);

      const ulong broker_started =
         GetMicrosecondCount();

      stage_error =
         "";

      stage_rejection.Reset();

      if(!m_broker_constraints_provider.Capture(
            broker_constraints,
            stage_error))
        {
         if(!AppendGeneratedRejection(
               validator_rejections,
               validator_rejection_count,
               FTS_RISK_REJECTION_SYMBOL_TRADING_DISABLED,
               FTS_RISK_SEVERITY_CRITICAL,
               StringFormat(
                  "Broker-constraint capture failed: %s",
                  stage_error),
               0.0,
               1.0,
               true,
               error_message))
           {
            ArrayFree(
               validator_rejections);

            RecordPerformance(
               "RiskManagementEngine.Broker",
               broker_started,
               false);

            RecordPerformance(
               "RiskManagementEngine.Evaluate",
               evaluation_started,
               false);

            m_statistics.failed_evaluations++;

            return(
               RecordFailure(
                  "Evaluate.BrokerCapture",
                  error_message));
           }
        }
      else
        {
         if(!m_broker_validator.Validate(
               candidate,
               broker_constraints,
               stage_rejection,
               stage_error))
           {
            if(!AppendTemporaryRejection(
                  validator_rejections,
                  validator_rejection_count,
                  stage_rejection,
                  error_message))
              {
               ArrayFree(
                  validator_rejections);

               RecordPerformance(
                  "RiskManagementEngine.Broker",
                  broker_started,
                  false);

               RecordPerformance(
                  "RiskManagementEngine.Evaluate",
                  evaluation_started,
                  false);

               m_statistics.failed_evaluations++;

               return(
                  RecordFailure(
                     "Evaluate.BrokerValidation",
                     error_message));
              }
           }
        }

      RecordPerformance(
         "RiskManagementEngine.Broker",
         broker_started,
         broker_constraints.valid);

      stage_error =
         "";

      stage_rejection.Reset();

      if(account_state.valid)
        {
         if(!m_loss_limit_validator.Validate(
               account_state,
               loss_limit_result,
               stage_rejection,
               stage_error))
           {
            if(!AppendTemporaryRejection(
                  validator_rejections,
                  validator_rejection_count,
                  stage_rejection,
                  error_message))
              {
               ArrayFree(
                  validator_rejections);

               RecordPerformance(
                  "RiskManagementEngine.Evaluate",
                  evaluation_started,
                  false);

               m_statistics.failed_evaluations++;

               return(
                  RecordFailure(
                     "Evaluate.LossLimits",
                     error_message));
              }
           }
        }
      else
        {
         loss_limit_result.valid =
            false;

         loss_limit_result.error_message =
            "Loss-limit validation skipped because account state is invalid.";
        }

      stage_error =
         "";

      if(account_state.valid)
        {
         if(!m_budget_calculator.Calculate(
               account_state,
               risk_budget,
               stage_error))
           {
            if(!AppendGeneratedRejection(
                  validator_rejections,
                  validator_rejection_count,
                  FTS_RISK_REJECTION_RISK_BUDGET_INVALID,
                  FTS_RISK_SEVERITY_CRITICAL,
                  StringFormat(
                     "Risk-budget calculation failed: %s",
                     stage_error),
                  0.0,
                  1.0,
                  true,
                  error_message))
              {
               ArrayFree(
                  validator_rejections);

               RecordPerformance(
                  "RiskManagementEngine.Evaluate",
                  evaluation_started,
                  false);

               m_statistics.failed_evaluations++;

               return(
                  RecordFailure(
                     "Evaluate.RiskBudget",
                     error_message));
              }
           }
        }
      else
        {
         risk_budget.valid =
            false;

         risk_budget.error_message =
            "Risk-budget calculation skipped because account state is invalid.";
        }

      stage_error =
         "";

      if(broker_constraints.valid &&
         risk_budget.valid)
        {
         if(!m_position_sizer.Calculate(
               candidate,
               broker_constraints,
               risk_budget,
               position_size,
               stage_error))
           {
            if(!AppendGeneratedRejection(
                  validator_rejections,
                  validator_rejection_count,
                  FTS_RISK_REJECTION_POSITION_SIZE_INVALID,
                  FTS_RISK_SEVERITY_CRITICAL,
                  StringFormat(
                     "Position-size calculation failed: %s",
                     stage_error),
                  0.0,
                  1.0,
                  true,
                  error_message))
              {
               ArrayFree(
                  validator_rejections);

               RecordPerformance(
                  "RiskManagementEngine.Evaluate",
                  evaluation_started,
                  false);

               m_statistics.failed_evaluations++;

               return(
                  RecordFailure(
                     "Evaluate.PositionSize",
                     error_message));
              }
           }
        }
      else
        {
         position_size.valid =
            false;

         position_size.error_message =
            "Position sizing skipped because broker constraints or risk budget are invalid.";
        }

      stage_error =
         "";

      stage_rejection.Reset();

      if(account_state.valid &&
         position_size.valid)
        {
         if(!m_margin_validator.Validate(
               candidate,
               account_state,
               position_size,
               margin_result,
               stage_rejection,
               stage_error))
           {
            if(stage_rejection.valid)
              {
               if(!AppendTemporaryRejection(
                     validator_rejections,
                     validator_rejection_count,
                     stage_rejection,
                     error_message))
                 {
                  ArrayFree(
                     validator_rejections);

                  RecordPerformance(
                     "RiskManagementEngine.Evaluate",
                     evaluation_started,
                     false);

                  m_statistics.failed_evaluations++;

                  return(
                     RecordFailure(
                        "Evaluate.MarginValidation",
                        error_message));
                 }
              }
            else
              {
               if(!AppendGeneratedRejection(
                     validator_rejections,
                     validator_rejection_count,
                     FTS_RISK_REJECTION_MARGIN_CALCULATION_FAILED,
                     FTS_RISK_SEVERITY_CRITICAL,
                     StringFormat(
                        "Margin validation failed: %s",
                        stage_error),
                     0.0,
                     1.0,
                     true,
                     error_message))
                 {
                  ArrayFree(
                     validator_rejections);

                  RecordPerformance(
                     "RiskManagementEngine.Evaluate",
                     evaluation_started,
                     false);

                  m_statistics.failed_evaluations++;

                  return(
                     RecordFailure(
                        "Evaluate.MarginValidation",
                        error_message));
                 }
              }
           }
        }
      else
        {
         margin_result.valid =
            false;

         margin_result.error_message =
            "Margin validation skipped because account state or position size is invalid.";
        }

      const ulong exposure_started =
         GetMicrosecondCount();

      stage_error =
         "";

      if(account_state.valid)
        {
         if(!m_exposure_provider.Capture(
               account_state,
               exposure_state,
               stage_error))
           {
            if(!AppendGeneratedRejection(
                  validator_rejections,
                  validator_rejection_count,
                  FTS_RISK_REJECTION_PORTFOLIO_RISK_LIMIT,
                  FTS_RISK_SEVERITY_CRITICAL,
                  StringFormat(
                     "Exposure capture failed: %s",
                     stage_error),
                  0.0,
                  1.0,
                  true,
                  error_message))
              {
               ArrayFree(
                  validator_rejections);

               RecordPerformance(
                  "RiskManagementEngine.Exposure",
                  exposure_started,
                  false);

               RecordPerformance(
                  "RiskManagementEngine.Evaluate",
                  evaluation_started,
                  false);

               m_statistics.failed_evaluations++;

               return(
                  RecordFailure(
                     "Evaluate.ExposureCapture",
                     error_message));
              }
           }
        }
      else
        {
         exposure_state.valid =
            false;

         exposure_state.calculated =
            false;

         exposure_state.error_message =
            "Exposure capture skipped because account state is invalid.";
        }

      RecordPerformance(
         "RiskManagementEngine.Exposure",
         exposure_started,
         exposure_state.valid);

      stage_error =
         "";

      stage_rejection.Reset();

      if(account_state.valid &&
         exposure_state.valid &&
         position_size.valid)
        {
         if(!m_exposure_validator.Validate(
               account_state,
               exposure_state,
               position_size,
               stage_rejection,
               stage_error))
           {
            if(stage_rejection.valid)
              {
               if(!AppendTemporaryRejection(
                     validator_rejections,
                     validator_rejection_count,
                     stage_rejection,
                     error_message))
                 {
                  ArrayFree(
                     validator_rejections);

                  RecordPerformance(
                     "RiskManagementEngine.Evaluate",
                     evaluation_started,
                     false);

                  m_statistics.failed_evaluations++;

                  return(
                     RecordFailure(
                        "Evaluate.ExposureValidation",
                        error_message));
                 }
              }
            else
              {
               if(!AppendGeneratedRejection(
                     validator_rejections,
                     validator_rejection_count,
                     FTS_RISK_REJECTION_PORTFOLIO_RISK_LIMIT,
                     FTS_RISK_SEVERITY_CRITICAL,
                     StringFormat(
                        "Exposure validation failed: %s",
                        stage_error),
                     0.0,
                     1.0,
                     true,
                     error_message))
                 {
                  ArrayFree(
                     validator_rejections);

                  RecordPerformance(
                     "RiskManagementEngine.Evaluate",
                     evaluation_started,
                     false);

                  m_statistics.failed_evaluations++;

                  return(
                     RecordFailure(
                        "Evaluate.ExposureValidation",
                        error_message));
                 }
              }
           }
        }

      const bool decision_built =
         m_decision_engine.Evaluate(
            candidate,
            account_state,
            broker_constraints,
            exposure_state,
            risk_budget,
            position_size,
            margin_result,
            loss_limit_result,
            validator_rejections,
            validator_rejection_count,
            m_decisions,
            ArraySize(
               m_decisions),
            evaluation_time,
            decision,
            error_message);

      ArrayFree(
         validator_rejections);

      if(!decision_built)
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "RiskManagementEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.DecisionEngine",
               error_message));
        }

      if(decision.approved &&
         !decision.IsApproved())
        {
         m_statistics.failed_evaluations++;

         error_message =
            "Risk Management Engine produced an internally inconsistent approval.";

         RecordPerformance(
            "RiskManagementEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.CapitalSafety",
               error_message));
        }

      if(!CommitDecision(
            decision,
            error_message))
        {
         m_statistics.failed_evaluations++;

         RecordPerformance(
            "RiskManagementEngine.Evaluate",
            evaluation_started,
            false);

         return(
            RecordFailure(
               "Evaluate.Commit",
               error_message));
        }

      m_statistics.successful_evaluations++;

      m_last_success_time =
         evaluation_time;

      m_last_error =
         "";

      UpdateDecisionStatistics(
         decision);

      LogDecision(
         decision);

      PublishDecisionEvent(
         decision);

      m_state =
         FTS_RISK_ENGINE_RUNNING;

      UpdateSnapshot();

      RecordPerformance(
         "RiskManagementEngine.Evaluate",
         evaluation_started,
         true);

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Retired mutable-candidate Risk entry point.                      |
   //| Production and external callers must use immutable Risk request. |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSEntryCandidate &candidate,
      SFTSRiskEngineDecision   &decision,
      string             &error_message)
     {
      decision.Reset();
      error_message=
         "Legacy mutable Candidate Risk evaluation is retired. "
         "Use Evaluate(SFTSRiskEvaluationRequest, SFTSEntryCandidate, "
         "SFTSRiskEngineDecision, string).";
      m_last_error=error_message;
      return(false);
     }

   //+------------------------------------------------------------------+
   //| Consume one approved persistent decision by index.              |
   //+------------------------------------------------------------------+
   bool ConsumeDecision(
      const int index,
      string   &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Risk Management Engine must be initialized and running.";

         return(false);
        }

      const int decision_count =
         ArraySize(
            m_decisions);

      if(index < 0 ||
         index >= decision_count)
        {
         error_message =
            StringFormat(
               "Risk decision index %d is unavailable. Count=%d.",
               index,
               decision_count);

         return(false);
        }

      const ulong consume_started =
         GetMicrosecondCount();

      if(!m_decision_engine.ConsumeApproval(
            m_decisions[index],
            SafeCurrentTime(),
            error_message))
        {
         RecordPerformance(
            "RiskManagementEngine.Consume",
            consume_started,
            false);

         return(false);
        }

      UpdateSnapshot();

      RecordPerformance(
         "RiskManagementEngine.Consume",
         consume_started,
         true);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Consume latest approved decision.                               |
   //+------------------------------------------------------------------+
   bool ConsumeLatestApproval(
      SFTSRiskEngineDecision &consumed_decision,
      string           &error_message)
     {
      consumed_decision.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Risk Management Engine must be initialized and running.";

         return(false);
        }

      const int decision_count =
         ArraySize(
            m_decisions);

      for(int i =
            decision_count-1;
          i >= 0;
          i--)
        {
         if(!m_decisions[i].IsApproved())
            continue;

         if(!ConsumeDecision(
               i,
               error_message))
            return(false);

         consumed_decision =
            m_decisions[i];

         return(true);
        }

      error_message =
         "No active approved Risk decision is available for consumption.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Reset persistent decisions while retaining configuration.       |
   //+------------------------------------------------------------------+
   virtual bool Reset(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Management Engine is not initialized.";

         return(false);
        }

      ArrayFree(
         m_decisions);

      m_statistics.Reset();

      m_statistics.initialization_time =
         m_initialization_time;

      m_evaluation_cycle =
         0;

      m_last_evaluation_time =
         0;

      m_last_success_time =
         0;

      m_last_failure_time =
         0;

      m_last_error =
         "";

      m_state =
         m_running ?
         FTS_RISK_ENGINE_RUNNING :
         FTS_RISK_ENGINE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down Risk Management Engine.                               |
   //+------------------------------------------------------------------+
   virtual bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized &&
         !m_configured)
         return(true);

      m_running =
         false;

      m_decision_engine.Shutdown();
      m_loss_limit_validator.Shutdown();
      m_exposure_validator.Shutdown();
      m_exposure_provider.Shutdown();
      m_margin_validator.Shutdown();
      m_position_sizer.Shutdown();
      m_budget_calculator.Shutdown();
      m_broker_validator.Shutdown();
      m_broker_constraints_provider.Shutdown();
      m_account_validator.Shutdown();
      m_account_state_provider.Shutdown();

      ArrayFree(
         m_decisions);

      m_statistics.Reset();

      m_runtime_context =
         NULL;

      m_logger =
         NULL;

      m_error_handler =
         NULL;

      m_performance_monitor =
         NULL;

      m_event_bus =
         NULL;

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_evaluation_cycle =
         0;

      m_initialization_time =
         0;

      m_last_evaluation_time =
         0;

      m_last_success_time =
         0;

      m_last_failure_time =
         0;

      m_last_error =
         "";

      m_configured =
         false;

      m_initialized =
         false;

      m_state =
         FTS_RISK_ENGINE_SHUTDOWN;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return decision by persistent index.                            |
   //+------------------------------------------------------------------+
   bool GetDecision(
      const int        index,
      SFTSRiskEngineDecision &decision,
      string           &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Management Engine is not initialized.";

         return(false);
        }

      const int decision_count =
         ArraySize(
            m_decisions);

      if(index < 0 ||
         index >= decision_count)
        {
         error_message =
            StringFormat(
               "Risk decision index %d is unavailable. Count=%d.",
               index,
               decision_count);

         return(false);
        }

      decision =
         m_decisions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest persistent decision.                              |
   //+------------------------------------------------------------------+
   bool GetLatestDecision(
      SFTSRiskEngineDecision &decision,
      string           &error_message)
     {
      decision.Reset();

      error_message =
         "";

      const int latest_index =
         LatestDecisionIndex();

      if(latest_index < 0)
        {
         error_message =
            "No persistent Risk decision is available.";

         return(false);
        }

      decision =
         m_decisions[
            latest_index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest active approved decision.                         |
   //+------------------------------------------------------------------+
   bool GetLatestApprovedDecision(
      SFTSRiskEngineDecision &decision,
      string           &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Management Engine is not initialized.";

         return(false);
        }

      const int decision_count =
         ArraySize(
            m_decisions);

      const datetime current_time =
         SafeCurrentTime();

      for(int i =
            decision_count-1;
          i >= 0;
          i--)
        {
         if(!m_decisions[i].IsApproved())
            continue;

         if(m_decisions[i].expiration_time > 0 &&
            current_time >
               m_decisions[i].expiration_time)
            continue;

         decision =
            m_decisions[i];

         return(true);
        }

      error_message =
         "No active approved Risk decision is available.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return latest vetoed decision.                                  |
   //+------------------------------------------------------------------+
   bool GetLatestVetoedDecision(
      SFTSRiskEngineDecision &decision,
      string           &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Management Engine is not initialized.";

         return(false);
        }

      const int decision_count =
         ArraySize(
            m_decisions);

      for(int i =
            decision_count-1;
          i >= 0;
          i--)
        {
         if(!m_decisions[i].valid ||
            !m_decisions[i].vetoed)
            continue;

         decision =
            m_decisions[i];

         return(true);
        }

      error_message =
         "No vetoed Risk decision is available.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent Risk decision history.                 |
   //+------------------------------------------------------------------+
   bool CopyDecisions(
      SFTSRiskEngineDecision &destination[],
      int               &copied_count,
      string            &error_message)
     {
      ArrayFree(
         destination);

      copied_count =
         0;

      error_message =
         "";

      const int decision_count =
         ArraySize(
            m_decisions);

      if(decision_count <= 0)
        {
         error_message =
            "No persistent Risk decisions are available.";

         return(false);
        }

      if(ArrayResize(
            destination,
            decision_count) !=
         decision_count)
        {
         error_message =
            "Unable to allocate Risk decision destination array.";

         return(false);
        }

      for(int i = 0;
          i < decision_count;
          i++)
        {
         destination[i] =
            m_decisions[i];
        }

      copied_count =
         decision_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Capture latest live account state.                              |
   //+------------------------------------------------------------------+
   bool GetCurrentAccountState(
      SFTSRiskAccountState &account_state,
      string               &error_message)
     {
      account_state.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Management Engine is not initialized.";

         return(false);
        }

      return(
         m_account_state_provider.Capture(
            account_state,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Capture latest live exposure state.                             |
   //+------------------------------------------------------------------+
   bool GetCurrentExposureState(
      SFTSRiskExposureState &exposure_state,
      string                &error_message)
     {
      exposure_state.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Management Engine is not initialized.";

         return(false);
        }

      SFTSRiskAccountState account_state;
      account_state.Reset();

      if(!m_account_state_provider.Capture(
            account_state,
            error_message))
         return(false);

      return(
         m_exposure_provider.Capture(
            account_state,
            exposure_state,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Override restored daily account baselines.                      |
   //+------------------------------------------------------------------+
   bool SetDailyAccountBaselines(
      const datetime trading_day_start,
      const double   daily_start_balance,
      const double   daily_start_equity,
      string        &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Management Engine is not initialized.";

         return(false);
        }

      return(
         m_account_state_provider.SetDailyBaselines(
            trading_day_start,
            daily_start_balance,
            daily_start_equity,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Override restored account peak state.                           |
   //+------------------------------------------------------------------+
   bool SetAccountPeakState(
      const double peak_balance,
      const double peak_equity,
      string      &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Risk Management Engine is not initialized.";

         return(false);
        }

      return(
         m_account_state_provider.SetPeakState(
            peak_balance,
            peak_equity,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return module health.                                           |
   //+------------------------------------------------------------------+
   virtual ENUM_FTS_MODULE_HEALTH HealthCheck(
      string &health_message)
     {
      health_message =
         "";

      UpdateSnapshot();

      if(!m_initialized)
        {
         health_message =
            "Risk Management Engine is not initialized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_snapshot.valid)
        {
         health_message =
            "Risk Management Engine internal state is invalid.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_state ==
         FTS_RISK_ENGINE_FAILED)
        {
         health_message =
            StringFormat(
               "Risk Management Engine failed: %s",
               m_last_error);

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_running)
        {
         health_message =
            "Risk Management Engine is stopped.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(!m_snapshot.has_latest_decision)
        {
         health_message =
            "Risk Management Engine is running but has not evaluated a candidate.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(m_snapshot.latest_vetoed)
        {
         health_message =
            "Risk Management Engine is operational; latest candidate was vetoed.";

         return(
            FTS_MODULE_HEALTH_HEALTHY);
        }

      if(m_snapshot.latest_approved)
        {
         health_message =
            "Risk Management Engine is operational with an active approval.";

         return(
            FTS_MODULE_HEALTH_HEALTHY);
        }

      health_message =
         "Risk Management Engine is operational; latest candidate was rejected.";

      return(
         FTS_MODULE_HEALTH_HEALTHY);
     }

   //+------------------------------------------------------------------+
   //| Return public snapshot.                                         |
   //+------------------------------------------------------------------+
   SFTSRiskEngineSnapshot Snapshot()
     {
      UpdateSnapshot();

      return(m_snapshot);
     }

   //+------------------------------------------------------------------+
   //| Return cumulative statistics.                                   |
   //+------------------------------------------------------------------+
   SFTSRiskStatistics Statistics()
     {
      return(m_statistics);
     }

   //+------------------------------------------------------------------+
   //| Return active configuration.                                    |
   //+------------------------------------------------------------------+
   SFTSRiskEngineConfig Configuration()
     {
      return(m_config);
     }

   //+------------------------------------------------------------------+
   //| Return persistent decision count.                               |
   //+------------------------------------------------------------------+
   int DecisionCount()
     {
      return(
         ArraySize(
            m_decisions));
     }

   //+------------------------------------------------------------------+
   //| Return evaluation cycle.                                        |
   //+------------------------------------------------------------------+
   ulong EvaluationCycle()
     {
      return(m_evaluation_cycle);
     }

   //+------------------------------------------------------------------+
   //| Return lifecycle state.                                         |
   //+------------------------------------------------------------------+
   ENUM_FTS_RISK_ENGINE_STATE State()
     {
      return(m_state);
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
   //| Return internal validity.                                       |
   //+------------------------------------------------------------------+
   bool IsValid()
     {
      UpdateSnapshot();

      return(m_snapshot.valid);
     }

   //+------------------------------------------------------------------+
   //| Return concise Risk Management Engine summary.                  |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      UpdateSnapshot();

      return(
         StringFormat(
            "state=%s symbol=%s timeframe=%s cycle=%I64u decisions=%I64u "
            "latest_decision=%s latest_approved=%s latest_vetoed=%s "
            "latest_volume=%.4f latest_risk_money=%.2f "
            "latest_required_margin=%.2f daily_loss=%.4f%% "
            "drawdown=%.4f%% portfolio_risk=%.4f%% "
            "configured=%s initialized=%s running=%s operational=%s valid=%s "
            "evaluations=%I64u successful=%I64u failed=%I64u "
            "approved=%I64u rejected=%I64u vetoed=%I64u "
            "structural_vetoes=%I64u account_rejections=%I64u "
            "broker_rejections=%I64u sizing_rejections=%I64u "
            "margin_rejections=%I64u loss_limit_vetoes=%I64u "
            "drawdown_vetoes=%I64u exposure_rejections=%I64u "
            "position_limit_rejections=%I64u "
            "average_approved_risk=%.2f average_approved_volume=%.4f "
            "highest_approved_risk=%.2f highest_approved_volume=%.4f "
            "last_error=%s",
            FTSRiskEngineStateToString(
               m_state),
            m_symbol,
            EnumToString(
               m_timeframe),
            m_evaluation_cycle,
            m_snapshot.decision_count,
            FTSRiskDecisionToString(
               m_snapshot.latest_decision),
            m_snapshot.latest_approved ?
               "true" :
               "false",
            m_snapshot.latest_vetoed ?
               "true" :
               "false",
            m_snapshot.latest_approved_volume,
            m_snapshot.latest_risk_money,
            m_snapshot.latest_required_margin,
            m_snapshot.current_daily_loss_percent,
            m_snapshot.current_drawdown_percent,
            m_snapshot.current_portfolio_risk_percent,
            m_configured ?
               "true" :
               "false",
            m_initialized ?
               "true" :
               "false",
            m_running ?
               "true" :
               "false",
            m_snapshot.operational ?
               "true" :
               "false",
            m_snapshot.valid ?
               "true" :
               "false",
            m_statistics.evaluation_attempts,
            m_statistics.successful_evaluations,
            m_statistics.failed_evaluations,
            m_statistics.approved_decisions,
            m_statistics.rejected_decisions,
            m_statistics.vetoed_decisions,
            m_statistics.structural_vetoes,
            m_statistics.account_rejections,
            m_statistics.broker_rejections,
            m_statistics.sizing_rejections,
            m_statistics.margin_rejections,
            m_statistics.loss_limit_vetoes,
            m_statistics.drawdown_vetoes,
            m_statistics.exposure_rejections,
            m_statistics.position_limit_rejections,
            m_statistics.AverageApprovedRiskMoney(),
            m_statistics.AverageApprovedVolume(),
            m_statistics.highest_approved_risk_money,
            m_statistics.highest_approved_volume,
            m_last_error));
     }
  };
  
  //+------------------------------------------------------------------+
//| Persistent Risk Decision history contract.                       |
//+------------------------------------------------------------------+
struct SFTSRiskDecisionHistory
  {
   SFTSRiskEngineDecision decisions[];

   int              copied_count;
   int              approved_count;
   int              active_approval_count;
   int              consumed_approval_count;
   int              rejected_count;
   int              vetoed_count;
   int              critical_veto_count;

   datetime         first_evaluation_time;
   datetime         last_evaluation_time;
   datetime         latest_approval_time;
   datetime         latest_veto_time;

   double           total_approved_risk_money;
   double           total_approved_volume;
   double           average_approved_risk_money;
   double           average_approved_volume;
   double           highest_approved_risk_money;
   double           highest_approved_volume;

   bool             valid;

   string           error_message;

   //+------------------------------------------------------------------+
   //| Reset Risk Decision history.                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(
         decisions);

      copied_count =
         0;

      approved_count =
         0;

      active_approval_count =
         0;

      consumed_approval_count =
         0;

      rejected_count =
         0;

      vetoed_count =
         0;

      critical_veto_count =
         0;

      first_evaluation_time =
         0;

      last_evaluation_time =
         0;

      latest_approval_time =
         0;

      latest_veto_time =
         0;

      total_approved_risk_money =
         0.0;

      total_approved_volume =
         0.0;

      average_approved_risk_money =
         0.0;

      average_approved_volume =
         0.0;

      highest_approved_risk_money =
         0.0;

      highest_approved_volume =
         0.0;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one history index exists.                        |
   //+------------------------------------------------------------------+
   bool HasDecision(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < copied_count &&
         index < ArraySize(
            decisions));
     }
  };

//+------------------------------------------------------------------+
//| Current downstream Risk state contract.                          |
//+------------------------------------------------------------------+
struct SFTSRiskCurrentState
  {
   string                     symbol;
   ENUM_TIMEFRAMES            timeframe;

   ENUM_FTS_RISK_ENGINE_STATE engine_state;

   SFTSRiskEngineDecision           latest_decision;
   SFTSRiskEngineDecision           latest_approval;
   SFTSRiskEngineDecision           latest_veto;

   SFTSRiskAccountState       account_state;
   SFTSRiskExposureState      exposure_state;

   bool                       has_latest_decision;
   bool                       has_active_approval;
   bool                       has_latest_veto;

   bool                       trading_permitted_by_risk;
   bool                       operational;
   bool                       valid;

   string                     error_message;

   //+------------------------------------------------------------------+
   //| Reset current Risk state.                                       |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      engine_state =
         FTS_RISK_ENGINE_UNINITIALIZED;

      latest_decision.Reset();
      latest_approval.Reset();
      latest_veto.Reset();

      account_state.Reset();
      exposure_state.Reset();

      has_latest_decision =
         false;

      has_active_approval =
         false;

      has_latest_veto =
         false;

      trading_permitted_by_risk =
         false;

      operational =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete Risk Management diagnostic report.                      |
//+------------------------------------------------------------------+
struct SFTSRiskDiagnosticReport
  {
   SFTSRiskEngineSnapshot snapshot;
   SFTSRiskStatistics     statistics;
   SFTSRiskEngineConfig   configuration;

   ENUM_FTS_MODULE_HEALTH module_health;

   string                 health_message;
   string                 summary_text;

   bool                   configuration_consistent;
   bool                   statistics_consistent;
   bool                   snapshot_consistent;
   bool                   history_consistent;
   bool                   capital_safety_consistent;

   bool                   operational;
   bool                   valid;

   string                 error_message;

   //+------------------------------------------------------------------+
   //| Reset diagnostic report.                                        |
   //+------------------------------------------------------------------+
   void Reset()
     {
      snapshot.Reset();
      statistics.Reset();
      configuration.SetDefaults();

      module_health =
         FTS_MODULE_HEALTH_UNHEALTHY;

      health_message =
         "";

      summary_text =
         "";

      configuration_consistent =
         false;

      statistics_consistent =
         false;

      snapshot_consistent =
         false;

      history_consistent =
         false;

      capital_safety_consistent =
         false;

      operational =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate Risk Management configuration wrapper.                  |
//+------------------------------------------------------------------+
bool FTSValidateRiskEngineConfiguration(
   SFTSRiskEngineConfig &configuration,
   string               &error_message)
  {
   error_message =
      "";

   return(
      configuration.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate cumulative Risk statistics.                             |
//+------------------------------------------------------------------+
bool FTSValidateRiskStatistics(
   SFTSRiskStatistics &statistics,
   string             &error_message)
  {
   error_message =
      "";

   if(statistics.successful_evaluations+
      statistics.failed_evaluations >
      statistics.evaluation_attempts)
     {
      error_message =
         StringFormat(
            "Risk evaluation accounting is inconsistent: attempts=%I64u successful=%I64u failed=%I64u.",
            statistics.evaluation_attempts,
            statistics.successful_evaluations,
            statistics.failed_evaluations);

      return(false);
     }

   if(statistics.approved_decisions+
      statistics.rejected_decisions+
      statistics.vetoed_decisions >
      statistics.successful_evaluations)
     {
      error_message =
         "Risk final-decision counters exceed successful evaluations.";

      return(false);
     }

   if(statistics.published_approval_events >
      statistics.approved_decisions)
     {
      error_message =
         "Published Risk approval events exceed approved decisions.";

      return(false);
     }

   if(statistics.published_rejection_events >
      statistics.rejected_decisions+
      statistics.vetoed_decisions)
     {
      error_message =
         "Published Risk rejection events exceed rejected and vetoed decisions.";

      return(false);
     }

   if(!MathIsValidNumber(
         statistics.cumulative_approved_risk_money) ||
      !MathIsValidNumber(
         statistics.cumulative_approved_volume) ||
      !MathIsValidNumber(
         statistics.highest_approved_risk_money) ||
      !MathIsValidNumber(
         statistics.highest_approved_volume) ||
      statistics.cumulative_approved_risk_money < 0.0 ||
      statistics.cumulative_approved_volume < 0.0 ||
      statistics.highest_approved_risk_money < 0.0 ||
      statistics.highest_approved_volume < 0.0)
     {
      error_message =
         "Risk approval statistics contain invalid numeric values.";

      return(false);
     }

   if(statistics.approved_decisions == 0)
     {
      if(statistics.cumulative_approved_risk_money != 0.0 ||
         statistics.cumulative_approved_volume != 0.0 ||
         statistics.highest_approved_risk_money != 0.0 ||
         statistics.highest_approved_volume != 0.0)
        {
         error_message =
            "Risk approval values exist without approved decisions.";

         return(false);
        }
     }
   else
     {
      const double average_risk =
         statistics.AverageApprovedRiskMoney();

      const double average_volume =
         statistics.AverageApprovedVolume();

      if(!MathIsValidNumber(
            average_risk) ||
         !MathIsValidNumber(
            average_volume) ||
         average_risk <= 0.0 ||
         average_volume <= 0.0)
        {
         error_message =
            "Risk average approved values are invalid.";

         return(false);
        }

      if(statistics.highest_approved_risk_money+
            FTS_RISK_NUMERIC_EPSILON <
         average_risk)
        {
         error_message =
            "Highest approved Risk is below average approved Risk.";

         return(false);
        }

      if(statistics.highest_approved_volume+
            FTS_RISK_NUMERIC_EPSILON <
         average_volume)
        {
         error_message =
            "Highest approved volume is below average approved volume.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate public Risk Engine snapshot.                            |
//+------------------------------------------------------------------+
bool FTSValidateRiskEngineSnapshot(
   SFTSRiskEngineSnapshot &snapshot,
   string                 &error_message)
  {
   error_message =
      "";

   if(snapshot.decision_count >
      FTS_MAX_RISK_DECISIONS)
     {
      error_message =
         "Risk snapshot decision count exceeds persistent capacity.";

      return(false);
     }

   if(!MathIsValidNumber(
         snapshot.latest_approved_volume) ||
      !MathIsValidNumber(
         snapshot.latest_risk_money) ||
      !MathIsValidNumber(
         snapshot.latest_required_margin) ||
      !MathIsValidNumber(
         snapshot.current_daily_loss_percent) ||
      !MathIsValidNumber(
         snapshot.current_drawdown_percent) ||
      !MathIsValidNumber(
         snapshot.current_portfolio_risk_percent) ||
      snapshot.latest_approved_volume < 0.0 ||
      snapshot.latest_risk_money < 0.0 ||
      snapshot.latest_required_margin < 0.0 ||
      snapshot.current_daily_loss_percent < 0.0 ||
      snapshot.current_drawdown_percent < 0.0 ||
      snapshot.current_portfolio_risk_percent < 0.0)
     {
      error_message =
         "Risk snapshot contains invalid numeric values.";

      return(false);
     }

   if(snapshot.configured)
     {
      if(StringLen(
            snapshot.symbol) == 0)
        {
         error_message =
            "Configured Risk snapshot has an empty symbol.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            snapshot.timeframe))
        {
         error_message =
            "Configured Risk snapshot has an invalid timeframe.";

         return(false);
        }
     }

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running Risk snapshot is not initialized.";

      return(false);
     }

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.running ||
       !snapshot.valid))
     {
      error_message =
         "Operational Risk snapshot must be initialized, running, and valid.";

      return(false);
     }

   if(snapshot.has_latest_decision &&
      snapshot.decision_count == 0)
     {
      error_message =
         "Risk snapshot reports a latest decision while history is empty.";

      return(false);
     }

   if(!snapshot.has_latest_decision &&
      snapshot.decision_count > 0)
     {
      error_message =
         "Risk snapshot contains decisions but no latest-decision flag.";

      return(false);
     }

   if(snapshot.latest_approved &&
      !snapshot.has_latest_decision)
     {
      error_message =
         "Risk snapshot reports approval without a latest decision.";

      return(false);
     }

   if(snapshot.latest_vetoed &&
      !snapshot.has_latest_decision)
     {
      error_message =
         "Risk snapshot reports veto without a latest decision.";

      return(false);
     }

   if(snapshot.latest_approved &&
      snapshot.latest_vetoed)
     {
      error_message =
         "Risk snapshot cannot report simultaneous approval and veto.";

      return(false);
     }

   if(snapshot.latest_approved &&
      snapshot.latest_decision !=
         FTS_RISK_DECISION_APPROVED)
     {
      error_message =
         "Risk snapshot approval flag conflicts with latest decision.";

      return(false);
     }

   if(snapshot.latest_vetoed &&
      snapshot.latest_decision !=
         FTS_RISK_DECISION_VETOED)
     {
      error_message =
         "Risk snapshot veto flag conflicts with latest decision.";

      return(false);
     }

   if(snapshot.has_latest_decision &&
      snapshot.latest_decision_time <= 0)
     {
      error_message =
         "Risk snapshot latest decision time is invalid.";

      return(false);
     }

   if(!snapshot.has_latest_decision)
     {
      if(snapshot.latest_decision !=
            FTS_RISK_DECISION_NONE ||
         snapshot.latest_decision_time != 0 ||
         snapshot.latest_approved_volume != 0.0 ||
         snapshot.latest_risk_money != 0.0 ||
         snapshot.latest_required_margin != 0.0 ||
         snapshot.latest_approved ||
         snapshot.latest_vetoed)
        {
         error_message =
            "Empty Risk snapshot retains latest-decision values.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one historical Risk Decision record.                    |
//+------------------------------------------------------------------+
bool FTSValidateRiskDecisionHistoryRecord(
   SFTSRiskEngineDecision &decision,
   string           &error_message)
  {
   error_message =
      "";

   if(!decision.valid)
     {
      error_message =
         "Historical Risk decision is not marked valid.";

      return(false);
     }

   if(decision.decision_id == 0 ||
      decision.candidate_id == 0)
     {
      error_message =
         "Historical Risk decision identifiers are invalid.";

      return(false);
     }

   if(StringLen(
         decision.symbol) == 0 ||
      !FTSIsValidTimeframe(
         decision.timeframe) ||
      !FTSIsValidEntryDirection(
         decision.entry_direction))
     {
      error_message =
         "Historical Risk decision market context is invalid.";

      return(false);
     }

   if(decision.evaluation_time <= 0 ||
      decision.candidate_time <= 0)
     {
      error_message =
         "Historical Risk decision timestamps are invalid.";

      return(false);
     }

   if(decision.rejection_count !=
         ArraySize(
            decision.rejections) ||
      decision.hard_veto_count < 0 ||
      decision.hard_veto_count >
         decision.rejection_count)
     {
      error_message =
         "Historical Risk decision rejection counters are invalid.";

      return(false);
     }

   for(int i = 0;
       i < decision.rejection_count;
       i++)
     {
      string rejection_error =
         "";

      if(!FTSValidateRiskRejection(
            decision.rejections[i],
            rejection_error))
        {
         error_message =
            StringFormat(
               "Historical Risk rejection %d is invalid: %s",
               i,
               rejection_error);

         return(false);
        }
     }

   if(decision.consumed)
     {
      if(!decision.approved ||
         decision.rejected ||
         decision.vetoed ||
         decision.decision !=
            FTS_RISK_DECISION_APPROVED ||
         decision.state !=
            FTS_RISK_DECISION_STATE_CONSUMED ||
         decision.executable_by_risk)
        {
         error_message =
            "Consumed Risk approval has inconsistent lifecycle state.";

         return(false);
        }

      if(decision.rejection_count != 0 ||
         decision.hard_veto_count != 0)
        {
         error_message =
            "Consumed Risk approval contains rejection or veto records.";

         return(false);
        }

      string size_error =
         "";

      if(!FTSValidateRiskPositionSize(
            decision.position_size,
            size_error))
        {
         error_message =
            StringFormat(
               "Consumed Risk approval position size is invalid: %s",
               size_error);

         return(false);
        }

      string margin_error =
         "";

      if(!FTSValidateRiskMarginResult(
            decision.margin_result,
            margin_error))
        {
         error_message =
            StringFormat(
               "Consumed Risk approval margin result is invalid: %s",
               margin_error);

         return(false);
        }

      string loss_error =
         "";

      if(!FTSValidateRiskLossLimitResult(
            decision.loss_limit_result,
            loss_error))
        {
         error_message =
            StringFormat(
               "Consumed Risk approval loss-limit result is invalid: %s",
               loss_error);

         return(false);
        }

      if(StringLen(
            decision.summary) == 0)
        {
         error_message =
            "Consumed Risk approval summary is empty.";

         return(false);
        }

      return(true);
     }

   return(
      FTSValidateRiskDecision(
         decision,
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate persistent Risk Decision history.                       |
//+------------------------------------------------------------------+
bool FTSValidateRiskDecisionHistory(
   SFTSRiskEngineDecision &decisions[],
   const int         decision_count,
   string           &error_message)
  {
   error_message =
      "";

   if(decision_count < 0 ||
      decision_count >
         ArraySize(
            decisions))
     {
      error_message =
         "Risk Decision history count is invalid.";

      return(false);
     }

   if(decision_count >
      FTS_MAX_RISK_DECISIONS)
     {
      error_message =
         "Risk Decision history exceeds persistent capacity.";

      return(false);
     }

   datetime previous_evaluation_time =
      0;

   for(int i = 0;
       i < decision_count;
       i++)
     {
      string decision_error =
         "";

      if(!FTSValidateRiskDecisionHistoryRecord(
            decisions[i],
            decision_error))
        {
         error_message =
            StringFormat(
               "Persistent Risk Decision %d is invalid: %s",
               i,
               decision_error);

         return(false);
        }

      if(i > 0 &&
         decisions[i].evaluation_time <
            previous_evaluation_time)
        {
         error_message =
            StringFormat(
               "Risk Decision history is not chronological at indexes %d and %d.",
               i-1,
               i);

         return(false);
        }

      for(int previous = 0;
          previous < i;
          previous++)
        {
         if(decisions[previous].decision_id ==
            decisions[i].decision_id)
           {
            error_message =
               StringFormat(
                  "Risk Decision history contains duplicate decision ID %I64u.",
                  decisions[i].decision_id);

            return(false);
           }

         if(FTSRiskIsActiveApproval(
               decisions[previous]) &&
            FTSRiskIsActiveApproval(
               decisions[i]) &&
            decisions[previous].candidate_id ==
               decisions[i].candidate_id)
           {
            error_message =
               StringFormat(
                  "Candidate ID %I64u has multiple active Risk approvals.",
                  decisions[i].candidate_id);

            return(false);
           }
        }

      previous_evaluation_time =
         decisions[i].evaluation_time;
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete Risk history contract.                         |
//+------------------------------------------------------------------+
bool FTSValidateRiskHistoryContract(
   SFTSRiskDecisionHistory &history,
   string                  &error_message)
  {
   error_message =
      "";

   if(!history.valid)
     {
      error_message =
         "Risk history contract is not marked valid.";

      return(false);
     }

   if(history.copied_count <= 0 ||
      history.copied_count >
         ArraySize(
            history.decisions))
     {
      error_message =
         "Risk history copied count is invalid.";

      return(false);
     }

   if(history.approved_count < 0 ||
      history.active_approval_count < 0 ||
      history.consumed_approval_count < 0 ||
      history.rejected_count < 0 ||
      history.vetoed_count < 0 ||
      history.critical_veto_count < 0)
     {
      error_message =
         "Risk history contains a negative counter.";

      return(false);
     }

   if(history.approved_count+
      history.rejected_count+
      history.vetoed_count !=
      history.copied_count)
     {
      error_message =
         "Risk history final-state counts do not equal copied count.";

      return(false);
     }

   if(history.active_approval_count+
      history.consumed_approval_count >
      history.approved_count)
     {
      error_message =
         "Risk history active and consumed approvals exceed total approvals.";

      return(false);
     }

   if(history.critical_veto_count >
      history.vetoed_count)
     {
      error_message =
         "Critical Risk veto count exceeds total veto count.";

      return(false);
     }

   if(history.first_evaluation_time <= 0 ||
      history.last_evaluation_time <= 0 ||
      history.first_evaluation_time >
         history.last_evaluation_time)
     {
      error_message =
         "Risk history evaluation timestamps are invalid.";

      return(false);
     }

   if(history.approved_count > 0 &&
      history.latest_approval_time <= 0)
     {
      error_message =
         "Risk history has approvals but no latest approval time.";

      return(false);
     }

   if(history.vetoed_count > 0 &&
      history.latest_veto_time <= 0)
     {
      error_message =
         "Risk history has vetoes but no latest veto time.";

      return(false);
     }

   if(!MathIsValidNumber(
         history.total_approved_risk_money) ||
      !MathIsValidNumber(
         history.total_approved_volume) ||
      !MathIsValidNumber(
         history.average_approved_risk_money) ||
      !MathIsValidNumber(
         history.average_approved_volume) ||
      !MathIsValidNumber(
         history.highest_approved_risk_money) ||
      !MathIsValidNumber(
         history.highest_approved_volume) ||
      history.total_approved_risk_money < 0.0 ||
      history.total_approved_volume < 0.0 ||
      history.average_approved_risk_money < 0.0 ||
      history.average_approved_volume < 0.0 ||
      history.highest_approved_risk_money < 0.0 ||
      history.highest_approved_volume < 0.0)
     {
      error_message =
         "Risk history approval aggregates are invalid.";

      return(false);
     }

   if(history.approved_count == 0)
     {
      if(history.total_approved_risk_money != 0.0 ||
         history.total_approved_volume != 0.0 ||
         history.average_approved_risk_money != 0.0 ||
         history.average_approved_volume != 0.0 ||
         history.highest_approved_risk_money != 0.0 ||
         history.highest_approved_volume != 0.0)
        {
         error_message =
            "Risk approval aggregates exist without approved decisions.";

         return(false);
        }
     }
   else
     {
      if(history.average_approved_risk_money <= 0.0 ||
         history.average_approved_volume <= 0.0 ||
         history.highest_approved_risk_money+
            FTS_RISK_NUMERIC_EPSILON <
            history.average_approved_risk_money ||
         history.highest_approved_volume+
            FTS_RISK_NUMERIC_EPSILON <
            history.average_approved_volume)
        {
         error_message =
            "Risk approval history averages or maximums are inconsistent.";

         return(false);
        }
     }

   return(
      FTSValidateRiskDecisionHistory(
         history.decisions,
         history.copied_count,
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate capital safety across Risk Decision history.            |
//+------------------------------------------------------------------+
bool FTSValidateRiskCapitalSafety(
   SFTSRiskEngineDecision &decisions[],
   const int         decision_count,
   const datetime    reference_time,
   string           &error_message)
  {
   error_message =
      "";

   if(decision_count < 0 ||
      decision_count >
         ArraySize(
            decisions))
     {
      error_message =
         "Risk capital-safety decision count is invalid.";

      return(false);
     }

   if(reference_time <= 0)
     {
      error_message =
         "Risk capital-safety reference time is invalid.";

      return(false);
     }

   for(int i = 0;
       i < decision_count;
       i++)
     {
      SFTSRiskEngineDecision decision =
         decisions[i];

      if(decision.approved)
        {
         if(decision.rejection_count != 0 ||
            decision.hard_veto_count != 0 ||
            decision.rejected ||
            decision.vetoed ||
            !decision.candidate_valid ||
            !decision.candidate_risk_eligible)
           {
            error_message =
               StringFormat(
                  "Approved Risk Decision %d violates approval-state safety.",
                  i);

            return(false);
           }

         string budget_error =
            "";

         if(!FTSValidateRiskBudget(
               decision.risk_budget,
               budget_error))
           {
            error_message =
               StringFormat(
                  "Approved Risk Decision %d has invalid budget: %s",
                  i,
                  budget_error);

            return(false);
           }

         string size_error =
            "";

         if(!FTSValidateRiskPositionSize(
               decision.position_size,
               size_error))
           {
            error_message =
               StringFormat(
                  "Approved Risk Decision %d has invalid position size: %s",
                  i,
                  size_error);

            return(false);
           }

         string margin_error =
            "";

         if(!FTSValidateRiskMarginResult(
               decision.margin_result,
               margin_error) ||
            !decision.margin_result.sufficient_margin ||
            !decision.margin_result.free_margin_passed ||
            !decision.margin_result.margin_usage_passed)
           {
            error_message =
               StringFormat(
                  "Approved Risk Decision %d has unsafe margin state: %s",
                  i,
                  margin_error);

            return(false);
           }

         string loss_error =
            "";

         if(!FTSValidateRiskLossLimitResult(
               decision.loss_limit_result,
               loss_error) ||
            !decision.loss_limit_result.daily_loss_passed ||
            !decision.loss_limit_result.drawdown_passed ||
            decision.loss_limit_result.hard_veto)
           {
            error_message =
               StringFormat(
                  "Approved Risk Decision %d has unsafe loss-limit state: %s",
                  i,
                  loss_error);

            return(false);
           }

         if(decision.consumed)
           {
            if(decision.executable_by_risk ||
               decision.state !=
                  FTS_RISK_DECISION_STATE_CONSUMED)
              {
               error_message =
                  StringFormat(
                     "Consumed Risk Decision %d remains executable.",
                     i);

               return(false);
              }
           }
         else
           {
            if(!decision.executable_by_risk ||
               decision.state !=
                  FTS_RISK_DECISION_STATE_APPROVED)
              {
               error_message =
                  StringFormat(
                     "Active Risk approval %d is not executable by Risk.",
                     i);

               return(false);
              }

            if(decision.expiration_time > 0 &&
               reference_time >
                  decision.expiration_time)
              {
               error_message =
                  StringFormat(
                     "Active Risk approval %d has expired but remains executable.",
                     i);

               return(false);
              }
           }
        }

      if((decision.rejected ||
          decision.vetoed) &&
         decision.executable_by_risk)
        {
         error_message =
            StringFormat(
               "Rejected or vetoed Risk Decision %d remains executable.",
               i);

         return(false);
        }

      if(decision.vetoed &&
         decision.hard_veto_count < 1)
        {
         error_message =
            StringFormat(
               "Vetoed Risk Decision %d contains no hard veto.",
               i);

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return whether one Risk Decision is currently usable.            |
//+------------------------------------------------------------------+
bool FTSIsUsableRiskApproval(
   SFTSRiskEngineDecision &decision,
   const datetime    reference_time)
  {
   if(reference_time <= 0)
      return(false);

   if(!decision.IsApproved())
      return(false);

   if(decision.expiration_time > 0 &&
      reference_time >
         decision.expiration_time)
      return(false);

   return(true);
  }

//+------------------------------------------------------------------+
//| Non-owning Risk Management query facade.                         |
//+------------------------------------------------------------------+
class CFTSRiskQueryFacade
  {
private:
   CFTSRiskManagementEngine *m_engine;

   bool                      m_initialized;

   //+------------------------------------------------------------------+
   //| Validate facade and engine state.                               |
   //+------------------------------------------------------------------+
   bool ValidateState(
      const bool require_running,
      string    &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Risk Query facade is not initialized.";

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Risk Management Engine is not initialized.";

         return(false);
        }

      if(require_running &&
         !m_engine.IsRunning())
        {
         error_message =
            "Risk Management Engine is not running.";

         return(false);
        }

      if(!m_engine.IsValid())
        {
         error_message =
            "Risk Management Engine is invalid.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskQueryFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize query facade.                                       |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSRiskManagementEngine *engine,
      string                   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Query facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Risk Management Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Risk Management Engine must be initialized before its Query facade.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down query facade.                                        |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(
         m_initialized &&
         m_engine != NULL);
     }

   //+------------------------------------------------------------------+
   //| Return latest persistent Risk Decision.                         |
   //+------------------------------------------------------------------+
   bool GetLatestDecision(
      SFTSRiskEngineDecision &decision,
      string           &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
         return(false);

      return(
         m_engine.GetLatestDecision(
            decision,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest active approval.                                  |
   //+------------------------------------------------------------------+
   bool GetLatestApproval(
      SFTSRiskEngineDecision &decision,
      string           &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      if(!m_engine.GetLatestApprovedDecision(
            decision,
            error_message))
         return(false);

      if(!FTSIsUsableRiskApproval(
            decision,
            FTSRiskSafeCurrentTime()))
        {
         error_message =
            "Latest Risk approval is not currently usable.";

         decision.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest vetoed decision.                                  |
   //+------------------------------------------------------------------+
   bool GetLatestVeto(
      SFTSRiskEngineDecision &decision,
      string           &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
         return(false);

      return(
         m_engine.GetLatestVetoedDecision(
            decision,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build current downstream Risk state.                            |
   //+------------------------------------------------------------------+
   bool GetState(
      SFTSRiskCurrentState &state,
      string               &error_message)
     {
      state.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
        {
         state.error_message =
            error_message;

         return(false);
        }

      const SFTSRiskEngineSnapshot snapshot =
         m_engine.Snapshot();

      state.symbol =
         snapshot.symbol;

      state.timeframe =
         snapshot.timeframe;

      state.engine_state =
         snapshot.state;

      state.operational =
         snapshot.operational;

      string query_error =
         "";

      state.has_latest_decision =
         m_engine.GetLatestDecision(
            state.latest_decision,
            query_error);

      query_error =
         "";

      state.has_active_approval =
         m_engine.GetLatestApprovedDecision(
            state.latest_approval,
            query_error);

      if(state.has_active_approval &&
         !FTSIsUsableRiskApproval(
            state.latest_approval,
            FTSRiskSafeCurrentTime()))
        {
         state.latest_approval.Reset();

         state.has_active_approval =
            false;
        }

      query_error =
         "";

      state.has_latest_veto =
         m_engine.GetLatestVetoedDecision(
            state.latest_veto,
            query_error);

      query_error =
         "";

      if(!m_engine.GetCurrentAccountState(
            state.account_state,
            query_error))
        {
         state.error_message =
            query_error;

         error_message =
            query_error;

         return(false);
        }

      query_error =
         "";

      if(!m_engine.GetCurrentExposureState(
            state.exposure_state,
            query_error))
        {
         state.error_message =
            query_error;

         error_message =
            query_error;

         return(false);
        }

      state.trading_permitted_by_risk =
         state.operational &&
         state.has_active_approval &&
         FTSIsUsableRiskApproval(
            state.latest_approval,
            FTSRiskSafeCurrentTime());

      state.valid =
         snapshot.valid &&
         state.account_state.valid &&
         state.exposure_state.valid;

      if(snapshot.has_latest_decision &&
         !state.has_latest_decision)
        {
         error_message =
            "Risk snapshot reports a latest decision that the engine cannot return.";

         state.valid =
            false;

         state.error_message =
            error_message;

         return(false);
        }

      if(!state.valid)
        {
         error_message =
            "Current Risk state is invalid.";

         state.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy complete Risk Decision history.                            |
   //+------------------------------------------------------------------+
   bool CopyHistory(
      SFTSRiskDecisionHistory &history,
      string                  &error_message)
     {
      history.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.CopyDecisions(
            history.decisions,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateRiskDecisionHistory(
            history.decisions,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      for(int i = 0;
          i < history.copied_count;
          i++)
        {
         SFTSRiskEngineDecision decision =
            history.decisions[i];

         if(decision.approved)
           {
            history.approved_count++;

            history.latest_approval_time =
               decision.evaluation_time;

            history.total_approved_risk_money +=
               decision.position_size.monetary_risk;

            history.total_approved_volume +=
               decision.position_size.normalized_volume;

            if(decision.consumed)
               history.consumed_approval_count++;
            else
            if(FTSRiskIsActiveApproval(
                  decision))
               history.active_approval_count++;

            if(decision.position_size.monetary_risk >
               history.highest_approved_risk_money)
               history.highest_approved_risk_money =
                  decision.position_size.monetary_risk;

            if(decision.position_size.normalized_volume >
               history.highest_approved_volume)
               history.highest_approved_volume =
                  decision.position_size.normalized_volume;
           }

         if(decision.rejected)
            history.rejected_count++;

         if(decision.vetoed)
           {
            history.vetoed_count++;

            history.latest_veto_time =
               decision.evaluation_time;

            if(decision.highest_severity ==
               FTS_RISK_SEVERITY_CRITICAL)
               history.critical_veto_count++;
           }
        }

      history.first_evaluation_time =
         history.decisions[0].evaluation_time;

      history.last_evaluation_time =
         history.decisions[
            history.copied_count-1].evaluation_time;

      if(history.approved_count > 0)
        {
         history.average_approved_risk_money =
            history.total_approved_risk_money/
            (double)history.approved_count;

         history.average_approved_volume =
            history.total_approved_volume/
            (double)history.approved_count;
        }

      history.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateRiskHistoryContract(
            history,
            validation_error))
        {
         history.valid =
            false;

         history.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Non-owning Risk Management diagnostics facade.                   |
//+------------------------------------------------------------------+
class CFTSRiskDiagnosticsFacade
  {
private:
   CFTSRiskManagementEngine *m_engine;

   bool                      m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRiskDiagnosticsFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize diagnostics facade.                                 |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSRiskManagementEngine *engine,
      string                   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Risk Diagnostics facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Risk Management Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Risk Management Engine must be initialized before diagnostics.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down diagnostics facade.                                  |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(
         m_initialized &&
         m_engine != NULL);
     }

   //+------------------------------------------------------------------+
   //| Build complete Risk diagnostic report.                          |
   //+------------------------------------------------------------------+
   bool BuildReport(
      SFTSRiskDiagnosticReport &report,
      string                   &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Risk Diagnostics facade is not initialized.";

         report.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Risk Management Engine is not initialized.";

         report.error_message =
            error_message;

         return(false);
        }

      report.snapshot =
         m_engine.Snapshot();

      report.statistics =
         m_engine.Statistics();

      report.configuration =
         m_engine.Configuration();

      report.module_health =
         m_engine.HealthCheck(
            report.health_message);

      report.summary_text =
         m_engine.SummaryText();

      string validation_error =
         "";

      report.configuration_consistent =
         FTSValidateRiskEngineConfiguration(
            report.configuration,
            validation_error);

      if(!report.configuration_consistent)
        {
         error_message =
            validation_error;

         report.error_message =
            error_message;

         return(false);
        }

      validation_error =
         "";

      report.statistics_consistent =
         FTSValidateRiskStatistics(
            report.statistics,
            validation_error);

      if(!report.statistics_consistent)
        {
         error_message =
            validation_error;

         report.error_message =
            error_message;

         return(false);
        }

      validation_error =
         "";

      report.snapshot_consistent =
         FTSValidateRiskEngineSnapshot(
            report.snapshot,
            validation_error);

      if(!report.snapshot_consistent)
        {
         error_message =
            validation_error;

         report.error_message =
            error_message;

         return(false);
        }

      if(report.snapshot.decision_count > 0)
        {
         SFTSRiskEngineDecision decisions[];

         int decision_count =
            0;

         if(!m_engine.CopyDecisions(
               decisions,
               decision_count,
               validation_error))
           {
            ArrayFree(
               decisions);

            error_message =
               validation_error;

            report.error_message =
               error_message;

            return(false);
           }

         report.history_consistent =
            FTSValidateRiskDecisionHistory(
               decisions,
               decision_count,
               validation_error);

         if(!report.history_consistent)
           {
            ArrayFree(
               decisions);

            error_message =
               validation_error;

            report.error_message =
               error_message;

            return(false);
           }

         validation_error =
            "";

         report.capital_safety_consistent =
            FTSValidateRiskCapitalSafety(
               decisions,
               decision_count,
               FTSRiskSafeCurrentTime(),
               validation_error);

         ArrayFree(
            decisions);

         if(!report.capital_safety_consistent)
           {
            error_message =
               validation_error;

            report.error_message =
               error_message;

            return(false);
           }
        }
      else
        {
         report.history_consistent =
            true;

         report.capital_safety_consistent =
            true;
        }

      report.operational =
         report.snapshot.operational &&
         report.module_health ==
            FTS_MODULE_HEALTH_HEALTHY;

      report.valid =
         report.configuration_consistent &&
         report.statistics_consistent &&
         report.snapshot_consistent &&
         report.history_consistent &&
         report.capital_safety_consistent &&
         report.snapshot.valid &&
         StringLen(
            report.summary_text) > 0;

      if(!report.valid)
        {
         error_message =
            StringFormat(
               "Risk diagnostic report is invalid: configuration=%s statistics=%s snapshot=%s history=%s capital_safety=%s snapshot_valid=%s health=%d.",
               report.configuration_consistent ?
                  "true" :
                  "false",
               report.statistics_consistent ?
                  "true" :
                  "false",
               report.snapshot_consistent ?
                  "true" :
                  "false",
               report.history_consistent ?
                  "true" :
                  "false",
               report.capital_safety_consistent ?
                  "true" :
                  "false",
               report.snapshot.valid ?
                  "true" :
                  "false",
               (int)report.module_health);

         report.error_message =
            error_message;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return readable diagnostic report.                              |
   //+------------------------------------------------------------------+
   string ReportText(
      SFTSRiskDiagnosticReport &report)
     {
      return(
         StringFormat(
            "operational=%s valid=%s health=%d health_message=%s "
            "configuration_consistent=%s statistics_consistent=%s "
            "snapshot_consistent=%s history_consistent=%s "
            "capital_safety_consistent=%s | %s",
            report.operational ?
               "true" :
               "false",
            report.valid ?
               "true" :
               "false",
            (int)report.module_health,
            report.health_message,
            report.configuration_consistent ?
               "true" :
               "false",
            report.statistics_consistent ?
               "true" :
               "false",
            report.snapshot_consistent ?
               "true" :
               "false",
            report.history_consistent ?
               "true" :
               "false",
            report.capital_safety_consistent ?
               "true" :
               "false",
            report.summary_text));
     }
  };

#endif 