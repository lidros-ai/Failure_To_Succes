//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_AnalyticsEngine.mqh                                 |
//+------------------------------------------------------------------+
#ifndef FTS_ANALYTICS_ENGINE_MQH
#define FTS_ANALYTICS_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>

//+------------------------------------------------------------------+
//| Analytics hard limits.                                           |
//+------------------------------------------------------------------+
#define FTS_ANALYTICS_MAX_TRADE_SAMPLES       10000
#define FTS_ANALYTICS_MAX_EQUITY_SAMPLES      20000
#define FTS_ANALYTICS_MAX_EXECUTION_SAMPLES   10000
#define FTS_ANALYTICS_MAX_RISK_SAMPLES        10000
#define FTS_ANALYTICS_MAX_RECOVERY_SAMPLES     5000

#define FTS_ANALYTICS_MIN_SAMPLE_CAPACITY         1
#define FTS_ANALYTICS_MAX_SAMPLE_CAPACITY     50000

#define FTS_ANALYTICS_NUMERIC_EPSILON 0.000000000001

//+------------------------------------------------------------------+
//| Analytics Engine lifecycle state.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_ENGINE_STATE
  {
   FTS_ANALYTICS_ENGINE_UNINITIALIZED = 0,
   FTS_ANALYTICS_ENGINE_CONFIGURED,
   FTS_ANALYTICS_ENGINE_INITIALIZING,
   FTS_ANALYTICS_ENGINE_INITIALIZED,
   FTS_ANALYTICS_ENGINE_RUNNING,
   FTS_ANALYTICS_ENGINE_STOPPED,
   FTS_ANALYTICS_ENGINE_CALCULATING,
   FTS_ANALYTICS_ENGINE_READY,
   FTS_ANALYTICS_ENGINE_FAILED,
   FTS_ANALYTICS_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Analytics operation result.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_RESULT
  {
   FTS_ANALYTICS_RESULT_NONE = 0,
   FTS_ANALYTICS_RESULT_COMPLETED,
   FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING,
   FTS_ANALYTICS_RESULT_EMPTY_DATASET,
   FTS_ANALYTICS_RESULT_PARTIAL_DATA,
   FTS_ANALYTICS_RESULT_NOT_INITIALIZED,
   FTS_ANALYTICS_RESULT_NOT_RUNNING,
   FTS_ANALYTICS_RESULT_INVALID_INPUT,
   FTS_ANALYTICS_RESULT_CAPACITY_REACHED,
   FTS_ANALYTICS_RESULT_VALIDATION_FAILED,
   FTS_ANALYTICS_RESULT_COMPONENT_UNAVAILABLE,
   FTS_ANALYTICS_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Analytics data source.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_SOURCE
  {
   FTS_ANALYTICS_SOURCE_NONE = 0,
   FTS_ANALYTICS_SOURCE_TRADE_EXECUTION,
   FTS_ANALYTICS_SOURCE_POSITION_MANAGEMENT,
   FTS_ANALYTICS_SOURCE_TRADE_LIFECYCLE,
   FTS_ANALYTICS_SOURCE_PORTFOLIO,
   FTS_ANALYTICS_SOURCE_RISK_MANAGEMENT,
   FTS_ANALYTICS_SOURCE_RECOVERY,
   FTS_ANALYTICS_SOURCE_ACCOUNT,
   FTS_ANALYTICS_SOURCE_STRATEGY_TESTER,
   FTS_ANALYTICS_SOURCE_INJECTED_TEST
  };

//+------------------------------------------------------------------+
//| Analytics measurement period.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_PERIOD
  {
   FTS_ANALYTICS_PERIOD_NONE = 0,
   FTS_ANALYTICS_PERIOD_CURRENT_SESSION,
   FTS_ANALYTICS_PERIOD_DAILY,
   FTS_ANALYTICS_PERIOD_WEEKLY,
   FTS_ANALYTICS_PERIOD_MONTHLY,
   FTS_ANALYTICS_PERIOD_QUARTERLY,
   FTS_ANALYTICS_PERIOD_YEARLY,
   FTS_ANALYTICS_PERIOD_ALL_TIME,
   FTS_ANALYTICS_PERIOD_CUSTOM
  };

//+------------------------------------------------------------------+
//| Closed-trade outcome.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_TRADE_OUTCOME
  {
   FTS_ANALYTICS_TRADE_OUTCOME_NONE = 0,
   FTS_ANALYTICS_TRADE_OUTCOME_WIN,
   FTS_ANALYTICS_TRADE_OUTCOME_LOSS,
   FTS_ANALYTICS_TRADE_OUTCOME_BREAK_EVEN,
   FTS_ANALYTICS_TRADE_OUTCOME_CANCELLED,
   FTS_ANALYTICS_TRADE_OUTCOME_REJECTED,
   FTS_ANALYTICS_TRADE_OUTCOME_OPEN
  };

//+------------------------------------------------------------------+
//| Position direction used by Analytics.                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_DIRECTION
  {
   FTS_ANALYTICS_DIRECTION_NONE = 0,
   FTS_ANALYTICS_DIRECTION_BUY,
   FTS_ANALYTICS_DIRECTION_SELL
  };

//+------------------------------------------------------------------+
//| Execution outcome classification.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_EXECUTION_OUTCOME
  {
   FTS_ANALYTICS_EXECUTION_OUTCOME_NONE = 0,
   FTS_ANALYTICS_EXECUTION_OUTCOME_FILLED,
   FTS_ANALYTICS_EXECUTION_OUTCOME_PARTIALLY_FILLED,
   FTS_ANALYTICS_EXECUTION_OUTCOME_REJECTED,
   FTS_ANALYTICS_EXECUTION_OUTCOME_CANCELLED,
   FTS_ANALYTICS_EXECUTION_OUTCOME_RETRIED,
   FTS_ANALYTICS_EXECUTION_OUTCOME_FAILED
  };

//+------------------------------------------------------------------+
//| Recovery outcome classification.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_RECOVERY_OUTCOME
  {
   FTS_ANALYTICS_RECOVERY_OUTCOME_NONE = 0,
   FTS_ANALYTICS_RECOVERY_OUTCOME_HEALTHY,
   FTS_ANALYTICS_RECOVERY_OUTCOME_WARNING,
   FTS_ANALYTICS_RECOVERY_OUTCOME_RECONCILIATION_REQUIRED,
   FTS_ANALYTICS_RECOVERY_OUTCOME_VETOED,
   FTS_ANALYTICS_RECOVERY_OUTCOME_FAILED
  };

//+------------------------------------------------------------------+
//| Analytics health state.                                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_HEALTH_STATE
  {
   FTS_ANALYTICS_HEALTH_UNKNOWN = 0,
   FTS_ANALYTICS_HEALTH_HEALTHY,
   FTS_ANALYTICS_HEALTH_WARNING,
   FTS_ANALYTICS_HEALTH_DEGRADED,
   FTS_ANALYTICS_HEALTH_STALE,
   FTS_ANALYTICS_HEALTH_FAILED
  };

//+------------------------------------------------------------------+
//| Analytics configuration.                                         |
//+------------------------------------------------------------------+
struct SFTSAnalyticsConfig
  {
   int maximum_trade_samples;
   int maximum_equity_samples;
   int maximum_execution_samples;
   int maximum_risk_samples;
   int maximum_recovery_samples;

   uint collection_interval_milliseconds;
   uint calculation_interval_milliseconds;
   uint stale_data_threshold_seconds;

   ENUM_FTS_ANALYTICS_PERIOD default_period;

   bool collect_trade_metrics;
   bool collect_equity_metrics;
   bool collect_execution_metrics;
   bool collect_risk_metrics;
   bool collect_recovery_metrics;

   bool calculate_expectancy;
   bool calculate_profit_factor;
   bool calculate_drawdown;
   bool calculate_streaks;
   bool calculate_latency;
   bool calculate_exposure;
   bool calculate_recovery_metrics;

   bool include_open_positions_in_floating_pnl;
   bool include_commission_in_net_profit;
   bool include_swap_in_net_profit;

   bool retain_samples_after_calculation;
   bool allow_injected_test_samples;
   bool publish_events;

   bool log_successes;
   bool log_warnings;
   bool log_failures;

   void SetDefaults()
     {
      maximum_trade_samples =
         5000;

      maximum_equity_samples =
         10000;

      maximum_execution_samples =
         5000;

      maximum_risk_samples =
         5000;

      maximum_recovery_samples =
         2500;

      collection_interval_milliseconds =
         1000;

      calculation_interval_milliseconds =
         5000;

      stale_data_threshold_seconds =
         60;

      default_period =
         FTS_ANALYTICS_PERIOD_ALL_TIME;

      collect_trade_metrics =
         true;

      collect_equity_metrics =
         true;

      collect_execution_metrics =
         true;

      collect_risk_metrics =
         true;

      collect_recovery_metrics =
         true;

      calculate_expectancy =
         true;

      calculate_profit_factor =
         true;

      calculate_drawdown =
         true;

      calculate_streaks =
         true;

      calculate_latency =
         true;

      calculate_exposure =
         true;

      calculate_recovery_metrics =
         true;

      include_open_positions_in_floating_pnl =
         true;

      include_commission_in_net_profit =
         true;

      include_swap_in_net_profit =
         true;

      retain_samples_after_calculation =
         true;

      allow_injected_test_samples =
         true;

      publish_events =
         false;

      log_successes =
         false;

      log_warnings =
         true;

      log_failures =
         true;
     }

   bool Validate(
      string &error_message)
     {
      error_message =
         "";

      if(maximum_trade_samples <
            FTS_ANALYTICS_MIN_SAMPLE_CAPACITY ||
         maximum_trade_samples >
            FTS_ANALYTICS_MAX_SAMPLE_CAPACITY)
        {
         error_message =
            "Analytics trade-sample capacity is outside the supported range.";

         return(false);
        }

      if(maximum_equity_samples <
            FTS_ANALYTICS_MIN_SAMPLE_CAPACITY ||
         maximum_equity_samples >
            FTS_ANALYTICS_MAX_SAMPLE_CAPACITY)
        {
         error_message =
            "Analytics equity-sample capacity is outside the supported range.";

         return(false);
        }

      if(maximum_execution_samples <
            FTS_ANALYTICS_MIN_SAMPLE_CAPACITY ||
         maximum_execution_samples >
            FTS_ANALYTICS_MAX_SAMPLE_CAPACITY)
        {
         error_message =
            "Analytics execution-sample capacity is outside the supported range.";

         return(false);
        }

      if(maximum_risk_samples <
            FTS_ANALYTICS_MIN_SAMPLE_CAPACITY ||
         maximum_risk_samples >
            FTS_ANALYTICS_MAX_SAMPLE_CAPACITY)
        {
         error_message =
            "Analytics risk-sample capacity is outside the supported range.";

         return(false);
        }

      if(maximum_recovery_samples <
            FTS_ANALYTICS_MIN_SAMPLE_CAPACITY ||
         maximum_recovery_samples >
            FTS_ANALYTICS_MAX_SAMPLE_CAPACITY)
        {
         error_message =
            "Analytics Recovery-sample capacity is outside the supported range.";

         return(false);
        }

      if(collection_interval_milliseconds == 0)
        {
         error_message =
            "Analytics collection interval must be greater than zero.";

         return(false);
        }

      if(calculation_interval_milliseconds == 0)
        {
         error_message =
            "Analytics calculation interval must be greater than zero.";

         return(false);
        }

      if(stale_data_threshold_seconds == 0)
        {
         error_message =
            "Analytics stale-data threshold must be greater than zero.";

         return(false);
        }

      if(default_period <=
            FTS_ANALYTICS_PERIOD_NONE ||
         default_period >
            FTS_ANALYTICS_PERIOD_CUSTOM)
        {
         error_message =
            "Analytics default period is invalid.";

         return(false);
        }

      if(!collect_trade_metrics &&
         !collect_equity_metrics &&
         !collect_execution_metrics &&
         !collect_risk_metrics &&
         !collect_recovery_metrics)
        {
         error_message =
            "Analytics configuration must enable at least one metric collector.";

         return(false);
        }

      if(calculate_expectancy &&
         !collect_trade_metrics)
        {
         error_message =
            "Expectancy calculation requires trade metrics.";

         return(false);
        }

      if(calculate_profit_factor &&
         !collect_trade_metrics)
        {
         error_message =
            "Profit-factor calculation requires trade metrics.";

         return(false);
        }

      if(calculate_streaks &&
         !collect_trade_metrics)
        {
         error_message =
            "Streak calculation requires trade metrics.";

         return(false);
        }

      if(calculate_drawdown &&
         !collect_equity_metrics)
        {
         error_message =
            "Drawdown calculation requires equity metrics.";

         return(false);
        }

      if(calculate_latency &&
         !collect_execution_metrics)
        {
         error_message =
            "Latency calculation requires execution metrics.";

         return(false);
        }

      if(calculate_exposure &&
         !collect_risk_metrics)
        {
         error_message =
            "Exposure calculation requires risk metrics.";

         return(false);
        }

      if(calculate_recovery_metrics &&
         !collect_recovery_metrics)
        {
         error_message =
            "Recovery calculation requires Recovery metrics collection.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Canonical closed/open trade sample.                              |
//+------------------------------------------------------------------+
struct SFTSAnalyticsTradeSample
  {
   ulong sample_id;
   ulong position_ticket;
   ulong order_ticket;
   ulong deal_ticket;
   ulong lifecycle_id;
   ulong portfolio_position_id;

   string symbol;

   ENUM_FTS_ANALYTICS_SOURCE source;
   ENUM_FTS_ANALYTICS_DIRECTION direction;
   ENUM_FTS_ANALYTICS_TRADE_OUTCOME outcome;

   double initial_volume;
   double closed_volume;

   double entry_price;
   double exit_price;

   double gross_profit;
   double commission;
   double swap;
   double net_profit;

   double initial_risk_amount;
   double realized_r_multiple;

   double maximum_favorable_excursion;
   double maximum_adverse_excursion;

   datetime open_time;
   datetime close_time;
   datetime sample_time;

   ulong holding_time_seconds;

   bool closed;
   bool partial_close;
   bool break_even_applied;
   bool trailing_stop_applied;
   bool recovered_position;
   bool valid;

   string comment;
   string error_message;

   void Reset()
     {
      sample_id =
         0;

      position_ticket =
         0;

      order_ticket =
         0;

      deal_ticket =
         0;

      lifecycle_id =
         0;

      portfolio_position_id =
         0;

      symbol =
         "";

      source =
         FTS_ANALYTICS_SOURCE_NONE;

      direction =
         FTS_ANALYTICS_DIRECTION_NONE;

      outcome =
         FTS_ANALYTICS_TRADE_OUTCOME_NONE;

      initial_volume =
         0.0;

      closed_volume =
         0.0;

      entry_price =
         0.0;

      exit_price =
         0.0;

      gross_profit =
         0.0;

      commission =
         0.0;

      swap =
         0.0;

      net_profit =
         0.0;

      initial_risk_amount =
         0.0;

      realized_r_multiple =
         0.0;

      maximum_favorable_excursion =
         0.0;

      maximum_adverse_excursion =
         0.0;

      open_time =
         0;

      close_time =
         0;

      sample_time =
         0;

      holding_time_seconds =
         0;

      closed =
         false;

      partial_close =
         false;

      break_even_applied =
         false;

      trailing_stop_applied =
         false;

      recovered_position =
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
//| Account equity sample.                                           |
//+------------------------------------------------------------------+
struct SFTSAnalyticsEquitySample
  {
   ulong sample_id;

   ENUM_FTS_ANALYTICS_SOURCE source;

   double balance;
   double equity;
   double credit;
   double floating_profit;
   double realized_daily_profit;

   double margin;
   double free_margin;
   double margin_level_percent;

   double peak_balance;
   double peak_equity;

   double balance_drawdown_amount;
   double balance_drawdown_percent;

   double equity_drawdown_amount;
   double equity_drawdown_percent;

   datetime sample_time;

   bool connected;
   bool account_state_valid;
   bool valid;

   string currency;
   string error_message;

   void Reset()
     {
      sample_id =
         0;

      source =
         FTS_ANALYTICS_SOURCE_NONE;

      balance =
         0.0;

      equity =
         0.0;

      credit =
         0.0;

      floating_profit =
         0.0;

      realized_daily_profit =
         0.0;

      margin =
         0.0;

      free_margin =
         0.0;

      margin_level_percent =
         0.0;

      peak_balance =
         0.0;

      peak_equity =
         0.0;

      balance_drawdown_amount =
         0.0;

      balance_drawdown_percent =
         0.0;

      equity_drawdown_amount =
         0.0;

      equity_drawdown_percent =
         0.0;

      sample_time =
         0;

      connected =
         false;

      account_state_valid =
         false;

      valid =
         false;

      currency =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Trade-execution sample.                                          |
//+------------------------------------------------------------------+
struct SFTSAnalyticsExecutionSample
  {
   ulong sample_id;
   ulong request_id;
   ulong order_ticket;
   ulong deal_ticket;
   ulong position_ticket;

   string symbol;

   ENUM_FTS_ANALYTICS_SOURCE source;
   ENUM_FTS_ANALYTICS_EXECUTION_OUTCOME outcome;

   double requested_volume;
   double filled_volume;

   double requested_price;
   double fill_price;
   double slippage_points;

   int retry_count;
   int broker_retcode;

   ulong validation_latency_microseconds;
   ulong order_check_latency_microseconds;
   ulong order_send_latency_microseconds;
   ulong total_latency_microseconds;

   datetime request_time;
   datetime completion_time;
   datetime sample_time;

   bool order_check_passed;
   bool broker_accepted;
   bool completed;
   bool successful;
   bool valid;

   string broker_message;
   string error_message;

   void Reset()
     {
      sample_id =
         0;

      request_id =
         0;

      order_ticket =
         0;

      deal_ticket =
         0;

      position_ticket =
         0;

      symbol =
         "";

      source =
         FTS_ANALYTICS_SOURCE_NONE;

      outcome =
         FTS_ANALYTICS_EXECUTION_OUTCOME_NONE;

      requested_volume =
         0.0;

      filled_volume =
         0.0;

      requested_price =
         0.0;

      fill_price =
         0.0;

      slippage_points =
         0.0;

      retry_count =
         0;

      broker_retcode =
         0;

      validation_latency_microseconds =
         0;

      order_check_latency_microseconds =
         0;

      order_send_latency_microseconds =
         0;

      total_latency_microseconds =
         0;

      request_time =
         0;

      completion_time =
         0;

      sample_time =
         0;

      order_check_passed =
         false;

      broker_accepted =
         false;

      completed =
         false;

      successful =
         false;

      valid =
         false;

      broker_message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Risk and exposure sample.                                        |
//+------------------------------------------------------------------+
struct SFTSAnalyticsRiskSample
  {
   ulong sample_id;

   ENUM_FTS_ANALYTICS_SOURCE source;

   double account_balance;
   double account_equity;

   double open_risk_amount;
   double open_risk_percent;

   double gross_exposure_amount;
   double net_exposure_amount;

   double margin_used;
   double free_margin;
   double margin_level_percent;

   double daily_loss_amount;
   double daily_loss_percent;

   double current_drawdown_amount;
   double current_drawdown_percent;

   double maximum_allowed_risk_percent;
   double maximum_allowed_daily_loss_percent;
   double maximum_allowed_drawdown_percent;

   int open_position_count;
   int pending_order_count;
   int symbol_exposure_count;

   datetime sample_time;

   bool risk_veto_active;
   bool daily_loss_limit_reached;
   bool drawdown_limit_reached;
   bool exposure_limit_reached;
   bool valid;

   string veto_reason;
   string error_message;

   void Reset()
     {
      sample_id =
         0;

      source =
         FTS_ANALYTICS_SOURCE_NONE;

      account_balance =
         0.0;

      account_equity =
         0.0;

      open_risk_amount =
         0.0;

      open_risk_percent =
         0.0;

      gross_exposure_amount =
         0.0;

      net_exposure_amount =
         0.0;

      margin_used =
         0.0;

      free_margin =
         0.0;

      margin_level_percent =
         0.0;

      daily_loss_amount =
         0.0;

      daily_loss_percent =
         0.0;

      current_drawdown_amount =
         0.0;

      current_drawdown_percent =
         0.0;

      maximum_allowed_risk_percent =
         0.0;

      maximum_allowed_daily_loss_percent =
         0.0;

      maximum_allowed_drawdown_percent =
         0.0;

      open_position_count =
         0;

      pending_order_count =
         0;

      symbol_exposure_count =
         0;

      sample_time =
         0;

      risk_veto_active =
         false;

      daily_loss_limit_reached =
         false;

      drawdown_limit_reached =
         false;

      exposure_limit_reached =
         false;

      valid =
         false;

      veto_reason =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Recovery Engine analytics sample.                               |
//+------------------------------------------------------------------+
struct SFTSAnalyticsRecoverySample
  {
   ulong sample_id;
   ulong recovery_run_id;

   ENUM_FTS_ANALYTICS_SOURCE source;
   ENUM_FTS_ANALYTICS_RECOVERY_OUTCOME outcome;

   int broker_position_count;
   int expected_position_count;
   int mapped_position_count;
   int exact_match_count;
   int reconstructed_position_count;
   int updated_position_count;
   int duplicate_count;
   int missing_position_count;
   int unknown_position_count;
   int unresolved_count;
   int safety_finding_count;

   ulong discovery_latency_microseconds;
   ulong mapping_latency_microseconds;
   ulong decision_latency_microseconds;
   ulong reconstruction_latency_microseconds;
   ulong execution_latency_microseconds;
   ulong safety_latency_microseconds;
   ulong total_latency_microseconds;

   datetime start_time;
   datetime completion_time;
   datetime sample_time;

   bool synchronized;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool operational;
   bool successful;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      sample_id =
         0;

      recovery_run_id =
         0;

      source =
         FTS_ANALYTICS_SOURCE_NONE;

      outcome =
         FTS_ANALYTICS_RECOVERY_OUTCOME_NONE;

      broker_position_count =
         0;

      expected_position_count =
         0;

      mapped_position_count =
         0;

      exact_match_count =
         0;

      reconstructed_position_count =
         0;

      updated_position_count =
         0;

      duplicate_count =
         0;

      missing_position_count =
         0;

      unknown_position_count =
         0;

      unresolved_count =
         0;

      safety_finding_count =
         0;

      discovery_latency_microseconds =
         0;

      mapping_latency_microseconds =
         0;

      decision_latency_microseconds =
         0;

      reconstruction_latency_microseconds =
         0;

      execution_latency_microseconds =
         0;

      safety_latency_microseconds =
         0;

      total_latency_microseconds =
         0;

      start_time =
         0;

      completion_time =
         0;

      sample_time =
         0;

      synchronized =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      operational =
         false;

      successful =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Performance aggregate.                                           |
//+------------------------------------------------------------------+
struct SFTSAnalyticsPerformanceAggregate
  {
   ENUM_FTS_ANALYTICS_PERIOD period;

   datetime period_start;
   datetime period_end;
   datetime calculation_time;

   int total_trades;
   int winning_trades;
   int losing_trades;
   int break_even_trades;
   int open_trades;

   int current_win_streak;
   int current_loss_streak;
   int maximum_win_streak;
   int maximum_loss_streak;

   double gross_profit;
   double gross_loss;
   double net_profit;

   double total_commission;
   double total_swap;

   double average_trade;
   double average_win;
   double average_loss;

   double largest_win;
   double largest_loss;

   double win_rate_percent;
   double loss_rate_percent;
   double break_even_rate_percent;

   double profit_factor;
   double expectancy_amount;
   double expectancy_r_multiple;

   double average_r_multiple;
   double maximum_r_multiple;
   double minimum_r_multiple;

   double average_holding_time_seconds;
   double maximum_holding_time_seconds;
   double minimum_holding_time_seconds;

   double average_mfe;
   double average_mae;

   bool dataset_empty;
   bool complete;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      period =
         FTS_ANALYTICS_PERIOD_NONE;

      period_start =
         0;

      period_end =
         0;

      calculation_time =
         0;

      total_trades =
         0;

      winning_trades =
         0;

      losing_trades =
         0;

      break_even_trades =
         0;

      open_trades =
         0;

      current_win_streak =
         0;

      current_loss_streak =
         0;

      maximum_win_streak =
         0;

      maximum_loss_streak =
         0;

      gross_profit =
         0.0;

      gross_loss =
         0.0;

      net_profit =
         0.0;

      total_commission =
         0.0;

      total_swap =
         0.0;

      average_trade =
         0.0;

      average_win =
         0.0;

      average_loss =
         0.0;

      largest_win =
         0.0;

      largest_loss =
         0.0;

      win_rate_percent =
         0.0;

      loss_rate_percent =
         0.0;

      break_even_rate_percent =
         0.0;

      profit_factor =
         0.0;

      expectancy_amount =
         0.0;

      expectancy_r_multiple =
         0.0;

      average_r_multiple =
         0.0;

      maximum_r_multiple =
         0.0;

      minimum_r_multiple =
         0.0;

      average_holding_time_seconds =
         0.0;

      maximum_holding_time_seconds =
         0.0;

      minimum_holding_time_seconds =
         0.0;

      average_mfe =
         0.0;

      average_mae =
         0.0;

      dataset_empty =
         true;

      complete =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Execution aggregate.                                             |
//+------------------------------------------------------------------+
struct SFTSAnalyticsExecutionAggregate
  {
   ENUM_FTS_ANALYTICS_PERIOD period;

   datetime period_start;
   datetime period_end;
   datetime calculation_time;

   int total_requests;
   int filled_requests;
   int partially_filled_requests;
   int rejected_requests;
   int cancelled_requests;
   int failed_requests;
   int retried_requests;

   int total_retry_count;
   int maximum_retry_count;

   double requested_volume;
   double filled_volume;
   double fill_ratio_percent;

   double average_slippage_points;
   double maximum_slippage_points;
   double minimum_slippage_points;

   double average_validation_latency_microseconds;
   double average_order_check_latency_microseconds;
   double average_order_send_latency_microseconds;
   double average_total_latency_microseconds;

   ulong maximum_total_latency_microseconds;
   ulong minimum_total_latency_microseconds;

   double fill_rate_percent;
   double rejection_rate_percent;
   double failure_rate_percent;
   double retry_rate_percent;

   bool dataset_empty;
   bool complete;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      period =
         FTS_ANALYTICS_PERIOD_NONE;

      period_start =
         0;

      period_end =
         0;

      calculation_time =
         0;

      total_requests =
         0;

      filled_requests =
         0;

      partially_filled_requests =
         0;

      rejected_requests =
         0;

      cancelled_requests =
         0;

      failed_requests =
         0;

      retried_requests =
         0;

      total_retry_count =
         0;

      maximum_retry_count =
         0;

      requested_volume =
         0.0;

      filled_volume =
         0.0;

      fill_ratio_percent =
         0.0;

      average_slippage_points =
         0.0;

      maximum_slippage_points =
         0.0;

      minimum_slippage_points =
         0.0;

      average_validation_latency_microseconds =
         0.0;

      average_order_check_latency_microseconds =
         0.0;

      average_order_send_latency_microseconds =
         0.0;

      average_total_latency_microseconds =
         0.0;

      maximum_total_latency_microseconds =
         0;

      minimum_total_latency_microseconds =
         0;

      fill_rate_percent =
         0.0;

      rejection_rate_percent =
         0.0;

      failure_rate_percent =
         0.0;

      retry_rate_percent =
         0.0;

      dataset_empty =
         true;

      complete =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Risk aggregate.                                                  |
//+------------------------------------------------------------------+
struct SFTSAnalyticsRiskAggregate
  {
   ENUM_FTS_ANALYTICS_PERIOD period;

   datetime period_start;
   datetime period_end;
   datetime calculation_time;

   int sample_count;
   int veto_sample_count;
   int daily_loss_limit_count;
   int drawdown_limit_count;
   int exposure_limit_count;

   double average_open_risk_amount;
   double maximum_open_risk_amount;

   double average_open_risk_percent;
   double maximum_open_risk_percent;

   double average_gross_exposure_amount;
   double maximum_gross_exposure_amount;

   double average_net_exposure_amount;
   double maximum_net_exposure_amount;

   double average_margin_used;
   double maximum_margin_used;

   double minimum_free_margin;
   double minimum_margin_level_percent;

   double maximum_daily_loss_amount;
   double maximum_daily_loss_percent;

   double maximum_drawdown_amount;
   double maximum_drawdown_percent;

   double veto_rate_percent;

   bool dataset_empty;
   bool capital_safety_veto_observed;
   bool complete;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      period =
         FTS_ANALYTICS_PERIOD_NONE;

      period_start =
         0;

      period_end =
         0;

      calculation_time =
         0;

      sample_count =
         0;

      veto_sample_count =
         0;

      daily_loss_limit_count =
         0;

      drawdown_limit_count =
         0;

      exposure_limit_count =
         0;

      average_open_risk_amount =
         0.0;

      maximum_open_risk_amount =
         0.0;

      average_open_risk_percent =
         0.0;

      maximum_open_risk_percent =
         0.0;

      average_gross_exposure_amount =
         0.0;

      maximum_gross_exposure_amount =
         0.0;

      average_net_exposure_amount =
         0.0;

      maximum_net_exposure_amount =
         0.0;

      average_margin_used =
         0.0;

      maximum_margin_used =
         0.0;

      minimum_free_margin =
         0.0;

      minimum_margin_level_percent =
         0.0;

      maximum_daily_loss_amount =
         0.0;

      maximum_daily_loss_percent =
         0.0;

      maximum_drawdown_amount =
         0.0;

      maximum_drawdown_percent =
         0.0;

      veto_rate_percent =
         0.0;

      dataset_empty =
         true;

      capital_safety_veto_observed =
         false;

      complete =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Recovery aggregate.                                              |
//+------------------------------------------------------------------+
struct SFTSAnalyticsRecoveryAggregate
  {
   ENUM_FTS_ANALYTICS_PERIOD period;

   datetime period_start;
   datetime period_end;
   datetime calculation_time;

   int total_recovery_runs;
   int healthy_runs;
   int warning_runs;
   int reconciliation_runs;
   int vetoed_runs;
   int failed_runs;

   int total_broker_positions;
   int total_expected_positions;
   int total_exact_matches;
   int total_reconstructed_positions;
   int total_updated_positions;
   int total_duplicates;
   int total_missing_positions;
   int total_unknown_positions;
   int total_unresolved_items;
   int total_safety_findings;

   double healthy_rate_percent;
   double reconciliation_rate_percent;
   double veto_rate_percent;
   double failure_rate_percent;

   double average_total_latency_microseconds;
   ulong maximum_total_latency_microseconds;
   ulong minimum_total_latency_microseconds;

   bool dataset_empty;
   bool reconciliation_observed;
   bool capital_safety_veto_observed;
   bool complete;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      period =
         FTS_ANALYTICS_PERIOD_NONE;

      period_start =
         0;

      period_end =
         0;

      calculation_time =
         0;

      total_recovery_runs =
         0;

      healthy_runs =
         0;

      warning_runs =
         0;

      reconciliation_runs =
         0;

      vetoed_runs =
         0;

      failed_runs =
         0;

      total_broker_positions =
         0;

      total_expected_positions =
         0;

      total_exact_matches =
         0;

      total_reconstructed_positions =
         0;

      total_updated_positions =
         0;

      total_duplicates =
         0;

      total_missing_positions =
         0;

      total_unknown_positions =
         0;

      total_unresolved_items =
         0;

      total_safety_findings =
         0;

      healthy_rate_percent =
         0.0;

      reconciliation_rate_percent =
         0.0;

      veto_rate_percent =
         0.0;

      failure_rate_percent =
         0.0;

      average_total_latency_microseconds =
         0.0;

      maximum_total_latency_microseconds =
         0;

      minimum_total_latency_microseconds =
         0;

      dataset_empty =
         true;

      reconciliation_observed =
         false;

      capital_safety_veto_observed =
         false;

      complete =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Analytics health model.                                          |
//+------------------------------------------------------------------+
struct SFTSAnalyticsHealth
  {
   ENUM_FTS_ANALYTICS_HEALTH_STATE health_state;

   datetime latest_trade_sample_time;
   datetime latest_equity_sample_time;
   datetime latest_execution_sample_time;
   datetime latest_risk_sample_time;
   datetime latest_recovery_sample_time;
   datetime evaluation_time;

   bool trade_data_available;
   bool equity_data_available;
   bool execution_data_available;
   bool risk_data_available;
   bool recovery_data_available;

   bool trade_data_stale;
   bool equity_data_stale;
   bool execution_data_stale;
   bool risk_data_stale;
   bool recovery_data_stale;

   bool partial_data;
   bool calculation_available;
   bool operational;
   bool valid;

   string message;
   string last_error;

   void Reset()
     {
      health_state =
         FTS_ANALYTICS_HEALTH_UNKNOWN;

      latest_trade_sample_time =
         0;

      latest_equity_sample_time =
         0;

      latest_execution_sample_time =
         0;

      latest_risk_sample_time =
         0;

      latest_recovery_sample_time =
         0;

      evaluation_time =
         0;

      trade_data_available =
         false;

      equity_data_available =
         false;

      execution_data_available =
         false;

      risk_data_available =
         false;

      recovery_data_available =
         false;

      trade_data_stale =
         false;

      equity_data_stale =
         false;

      execution_data_stale =
         false;

      risk_data_stale =
         false;

      recovery_data_stale =
         false;

      partial_data =
         false;

      calculation_available =
         false;

      operational =
         false;

      valid =
         false;

      message =
         "";

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Public Analytics snapshot.                                       |
//+------------------------------------------------------------------+
struct SFTSAnalyticsSnapshot
  {
   ENUM_FTS_ANALYTICS_ENGINE_STATE engine_state;
   ENUM_FTS_ANALYTICS_RESULT latest_result;
   ENUM_FTS_ANALYTICS_PERIOD period;

   SFTSAnalyticsPerformanceAggregate performance;
   SFTSAnalyticsExecutionAggregate execution;
   SFTSAnalyticsRiskAggregate risk;
   SFTSAnalyticsRecoveryAggregate recovery;
   SFTSAnalyticsHealth health;

   int trade_sample_count;
   int equity_sample_count;
   int execution_sample_count;
   int risk_sample_count;
   int recovery_sample_count;

   datetime configuration_time;
   datetime initialization_time;
   datetime latest_collection_time;
   datetime latest_calculation_time;
   datetime snapshot_time;

   bool configured;
   bool initialized;
   bool running;
   bool calculation_available;
   bool partial_data;
   bool operational;
   bool valid;

   string message;
   string last_error;

   void Reset()
     {
      engine_state =
         FTS_ANALYTICS_ENGINE_UNINITIALIZED;

      latest_result =
         FTS_ANALYTICS_RESULT_NONE;

      period =
         FTS_ANALYTICS_PERIOD_NONE;

      performance.Reset();
      execution.Reset();
      risk.Reset();
      recovery.Reset();
      health.Reset();

      trade_sample_count =
         0;

      equity_sample_count =
         0;

      execution_sample_count =
         0;

      risk_sample_count =
         0;

      recovery_sample_count =
         0;

      configuration_time =
         0;

      initialization_time =
         0;

      latest_collection_time =
         0;

      latest_calculation_time =
         0;

      snapshot_time =
         0;

      configured =
         false;

      initialized =
         false;

      running =
         false;

      calculation_available =
         false;

      partial_data =
         false;

      operational =
         false;

      valid =
         false;

      message =
         "";

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Analytics Engine operational statistics.                         |
//+------------------------------------------------------------------+
struct SFTSAnalyticsEngineStatistics
  {
   ulong configuration_attempts;
   ulong successful_configurations;
   ulong failed_configurations;

   ulong initialization_attempts;
   ulong successful_initializations;
   ulong failed_initializations;

   ulong start_attempts;
   ulong successful_starts;
   ulong failed_starts;

   ulong stop_attempts;
   ulong successful_stops;
   ulong failed_stops;

   ulong calculation_attempts;
   ulong successful_calculations;
   ulong warning_calculations;
   ulong empty_calculations;
   ulong failed_calculations;

   ulong trade_samples_received;
   ulong trade_samples_accepted;
   ulong trade_samples_rejected;

   ulong equity_samples_received;
   ulong equity_samples_accepted;
   ulong equity_samples_rejected;

   ulong execution_samples_received;
   ulong execution_samples_accepted;
   ulong execution_samples_rejected;

   ulong risk_samples_received;
   ulong risk_samples_accepted;
   ulong risk_samples_rejected;

   ulong recovery_samples_received;
   ulong recovery_samples_accepted;
   ulong recovery_samples_rejected;

   ulong capacity_rejections;
   ulong validation_failures;
   ulong internal_failures;

   ulong cumulative_calculation_microseconds;
   ulong maximum_calculation_microseconds;

   datetime configuration_time;
   datetime initialization_time;
   datetime latest_start_time;
   datetime latest_stop_time;
   datetime latest_sample_time;
   datetime latest_calculation_time;
   datetime latest_failure_time;
   datetime latest_shutdown_time;

   string last_error;

   void Reset()
     {
      configuration_attempts =
         0;

      successful_configurations =
         0;

      failed_configurations =
         0;

      initialization_attempts =
         0;

      successful_initializations =
         0;

      failed_initializations =
         0;

      start_attempts =
         0;

      successful_starts =
         0;

      failed_starts =
         0;

      stop_attempts =
         0;

      successful_stops =
         0;

      failed_stops =
         0;

      calculation_attempts =
         0;

      successful_calculations =
         0;

      warning_calculations =
         0;

      empty_calculations =
         0;

      failed_calculations =
         0;

      trade_samples_received =
         0;

      trade_samples_accepted =
         0;

      trade_samples_rejected =
         0;

      equity_samples_received =
         0;

      equity_samples_accepted =
         0;

      equity_samples_rejected =
         0;

      execution_samples_received =
         0;

      execution_samples_accepted =
         0;

      execution_samples_rejected =
         0;

      risk_samples_received =
         0;

      risk_samples_accepted =
         0;

      risk_samples_rejected =
         0;

      recovery_samples_received =
         0;

      recovery_samples_accepted =
         0;

      recovery_samples_rejected =
         0;

      capacity_rejections =
         0;

      validation_failures =
         0;

      internal_failures =
         0;

      cumulative_calculation_microseconds =
         0;

      maximum_calculation_microseconds =
         0;

      configuration_time =
         0;

      initialization_time =
         0;

      latest_start_time =
         0;

      latest_stop_time =
         0;

      latest_sample_time =
         0;

      latest_calculation_time =
         0;

      latest_failure_time =
         0;

      latest_shutdown_time =
         0;

      last_error =
         "";
     }

   double CalculationSuccessRatePercent()
     {
      if(calculation_attempts == 0)
         return(0.0);

      return(
         (double)successful_calculations/
         (double)calculation_attempts*
         100.0);
     }

   double AverageCalculationMicroseconds()
     {
      if(calculation_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_calculation_microseconds/
         (double)calculation_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Return safe current timestamp.                                   |
//+------------------------------------------------------------------+
datetime FTSAnalyticsSafeCurrentTime()
  {
   datetime current_time =
      TimeCurrent();

   if(current_time <= 0)
      current_time =
         TimeLocal();

   return(current_time);
  }

//+------------------------------------------------------------------+
//| Safe division.                                                   |
//+------------------------------------------------------------------+
double FTSAnalyticsSafeDivide(
   const double numerator,
   const double denominator)
  {
   if(!MathIsValidNumber(numerator) ||
      !MathIsValidNumber(denominator))
      return(0.0);

   if(MathAbs(denominator) <=
      FTS_ANALYTICS_NUMERIC_EPSILON)
      return(0.0);

   return(
      numerator/
      denominator);
  }

//+------------------------------------------------------------------+
//| Safe percentage calculation.                                    |
//+------------------------------------------------------------------+
double FTSAnalyticsSafePercent(
   const double numerator,
   const double denominator)
  {
   return(
      FTSAnalyticsSafeDivide(
         numerator,
         denominator)*
      100.0);
  }

//+------------------------------------------------------------------+
//| Validate percentage range.                                      |
//+------------------------------------------------------------------+
bool FTSAnalyticsIsValidPercent(
   const double value)
  {
   return(
      MathIsValidNumber(value) &&
      value >= 0.0 &&
      value <= 100.0+
         FTS_ANALYTICS_NUMERIC_EPSILON);
  }

//+------------------------------------------------------------------+
//| Validate finite number.                                         |
//+------------------------------------------------------------------+
bool FTSAnalyticsIsFinite(
   const double value)
  {
   return(
      MathIsValidNumber(value));
  }

//+------------------------------------------------------------------+
//| Convert Engine state to text.                                    |
//+------------------------------------------------------------------+
string FTSAnalyticsEngineStateToString(
   const ENUM_FTS_ANALYTICS_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_ANALYTICS_ENGINE_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_ANALYTICS_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_ANALYTICS_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_ANALYTICS_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_ANALYTICS_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_ANALYTICS_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_ANALYTICS_ENGINE_CALCULATING:
         return("CALCULATING");

      case FTS_ANALYTICS_ENGINE_READY:
         return("READY");

      case FTS_ANALYTICS_ENGINE_FAILED:
         return("FAILED");

      case FTS_ANALYTICS_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Analytics result to text.                                |
//+------------------------------------------------------------------+
string FTSAnalyticsResultToString(
   const ENUM_FTS_ANALYTICS_RESULT result)
  {
   switch(result)
     {
      case FTS_ANALYTICS_RESULT_NONE:
         return("NONE");

      case FTS_ANALYTICS_RESULT_COMPLETED:
         return("COMPLETED");

      case FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING:
         return("COMPLETED_WITH_WARNING");

      case FTS_ANALYTICS_RESULT_EMPTY_DATASET:
         return("EMPTY_DATASET");

      case FTS_ANALYTICS_RESULT_PARTIAL_DATA:
         return("PARTIAL_DATA");

      case FTS_ANALYTICS_RESULT_NOT_INITIALIZED:
         return("NOT_INITIALIZED");

      case FTS_ANALYTICS_RESULT_NOT_RUNNING:
         return("NOT_RUNNING");

      case FTS_ANALYTICS_RESULT_INVALID_INPUT:
         return("INVALID_INPUT");

      case FTS_ANALYTICS_RESULT_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_ANALYTICS_RESULT_VALIDATION_FAILED:
         return("VALIDATION_FAILED");

      case FTS_ANALYTICS_RESULT_COMPONENT_UNAVAILABLE:
         return("COMPONENT_UNAVAILABLE");

      case FTS_ANALYTICS_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert source to text.                                          |
//+------------------------------------------------------------------+
string FTSAnalyticsSourceToString(
   const ENUM_FTS_ANALYTICS_SOURCE source)
  {
   switch(source)
     {
      case FTS_ANALYTICS_SOURCE_NONE:
         return("NONE");

      case FTS_ANALYTICS_SOURCE_TRADE_EXECUTION:
         return("TRADE_EXECUTION");

      case FTS_ANALYTICS_SOURCE_POSITION_MANAGEMENT:
         return("POSITION_MANAGEMENT");

      case FTS_ANALYTICS_SOURCE_TRADE_LIFECYCLE:
         return("TRADE_LIFECYCLE");

      case FTS_ANALYTICS_SOURCE_PORTFOLIO:
         return("PORTFOLIO");

      case FTS_ANALYTICS_SOURCE_RISK_MANAGEMENT:
         return("RISK_MANAGEMENT");

      case FTS_ANALYTICS_SOURCE_RECOVERY:
         return("RECOVERY");

      case FTS_ANALYTICS_SOURCE_ACCOUNT:
         return("ACCOUNT");

      case FTS_ANALYTICS_SOURCE_STRATEGY_TESTER:
         return("STRATEGY_TESTER");

      case FTS_ANALYTICS_SOURCE_INJECTED_TEST:
         return("INJECTED_TEST");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert period to text.                                          |
//+------------------------------------------------------------------+
string FTSAnalyticsPeriodToString(
   const ENUM_FTS_ANALYTICS_PERIOD period)
  {
   switch(period)
     {
      case FTS_ANALYTICS_PERIOD_NONE:
         return("NONE");

      case FTS_ANALYTICS_PERIOD_CURRENT_SESSION:
         return("CURRENT_SESSION");

      case FTS_ANALYTICS_PERIOD_DAILY:
         return("DAILY");

      case FTS_ANALYTICS_PERIOD_WEEKLY:
         return("WEEKLY");

      case FTS_ANALYTICS_PERIOD_MONTHLY:
         return("MONTHLY");

      case FTS_ANALYTICS_PERIOD_QUARTERLY:
         return("QUARTERLY");

      case FTS_ANALYTICS_PERIOD_YEARLY:
         return("YEARLY");

      case FTS_ANALYTICS_PERIOD_ALL_TIME:
         return("ALL_TIME");

      case FTS_ANALYTICS_PERIOD_CUSTOM:
         return("CUSTOM");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert trade outcome to text.                                   |
//+------------------------------------------------------------------+
string FTSAnalyticsTradeOutcomeToString(
   const ENUM_FTS_ANALYTICS_TRADE_OUTCOME outcome)
  {
   switch(outcome)
     {
      case FTS_ANALYTICS_TRADE_OUTCOME_NONE:
         return("NONE");

      case FTS_ANALYTICS_TRADE_OUTCOME_WIN:
         return("WIN");

      case FTS_ANALYTICS_TRADE_OUTCOME_LOSS:
         return("LOSS");

      case FTS_ANALYTICS_TRADE_OUTCOME_BREAK_EVEN:
         return("BREAK_EVEN");

      case FTS_ANALYTICS_TRADE_OUTCOME_CANCELLED:
         return("CANCELLED");

      case FTS_ANALYTICS_TRADE_OUTCOME_REJECTED:
         return("REJECTED");

      case FTS_ANALYTICS_TRADE_OUTCOME_OPEN:
         return("OPEN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Analytics health to text.                                |
//+------------------------------------------------------------------+
string FTSAnalyticsHealthStateToString(
   const ENUM_FTS_ANALYTICS_HEALTH_STATE state)
  {
   switch(state)
     {
      case FTS_ANALYTICS_HEALTH_UNKNOWN:
         return("UNKNOWN");

      case FTS_ANALYTICS_HEALTH_HEALTHY:
         return("HEALTHY");

      case FTS_ANALYTICS_HEALTH_WARNING:
         return("WARNING");

      case FTS_ANALYTICS_HEALTH_DEGRADED:
         return("DEGRADED");

      case FTS_ANALYTICS_HEALTH_STALE:
         return("STALE");

      case FTS_ANALYTICS_HEALTH_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate Analytics configuration.                               |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsConfig(
   SFTSAnalyticsConfig &configuration,
   string              &error_message)
  {
   return(
      configuration.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate trade sample.                                           |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsTradeSample(
   SFTSAnalyticsTradeSample &sample,
   string                   &error_message)
  {
   error_message =
      "";

   if(!sample.valid)
     {
      error_message =
         "Analytics trade sample is not marked valid.";

      return(false);
     }

   if(sample.sample_id == 0 ||
      sample.position_ticket == 0 ||
      StringLen(sample.symbol) == 0 ||
      sample.sample_time <= 0)
     {
      error_message =
         "Analytics trade-sample identity is invalid.";

      return(false);
     }

   if(sample.source <=
         FTS_ANALYTICS_SOURCE_NONE ||
      sample.source >
         FTS_ANALYTICS_SOURCE_INJECTED_TEST)
     {
      error_message =
         "Analytics trade-sample source is invalid.";

      return(false);
     }

   if(sample.direction <=
         FTS_ANALYTICS_DIRECTION_NONE ||
      sample.direction >
         FTS_ANALYTICS_DIRECTION_SELL)
     {
      error_message =
         "Analytics trade direction is invalid.";

      return(false);
     }

   if(sample.outcome <=
         FTS_ANALYTICS_TRADE_OUTCOME_NONE ||
      sample.outcome >
         FTS_ANALYTICS_TRADE_OUTCOME_OPEN)
     {
      error_message =
         "Analytics trade outcome is invalid.";

      return(false);
     }

   if(!FTSAnalyticsIsFinite(sample.initial_volume) ||
      !FTSAnalyticsIsFinite(sample.closed_volume) ||
      !FTSAnalyticsIsFinite(sample.entry_price) ||
      !FTSAnalyticsIsFinite(sample.exit_price) ||
      !FTSAnalyticsIsFinite(sample.gross_profit) ||
      !FTSAnalyticsIsFinite(sample.commission) ||
      !FTSAnalyticsIsFinite(sample.swap) ||
      !FTSAnalyticsIsFinite(sample.net_profit) ||
      !FTSAnalyticsIsFinite(sample.initial_risk_amount) ||
      !FTSAnalyticsIsFinite(sample.realized_r_multiple) ||
      !FTSAnalyticsIsFinite(sample.maximum_favorable_excursion) ||
      !FTSAnalyticsIsFinite(sample.maximum_adverse_excursion))
     {
      error_message =
         "Analytics trade sample contains an invalid numeric value.";

      return(false);
     }

   if(sample.initial_volume <= 0.0 ||
      sample.closed_volume < 0.0 ||
      sample.closed_volume >
         sample.initial_volume+
         FTS_ANALYTICS_NUMERIC_EPSILON)
     {
      error_message =
         "Analytics trade-sample volume is invalid.";

      return(false);
     }

   if(sample.entry_price <= 0.0)
     {
      error_message =
         "Analytics trade entry price must be positive.";

      return(false);
     }

   if(sample.closed)
     {
      if(sample.close_time <= 0 ||
         sample.close_time <
            sample.open_time ||
         sample.exit_price <= 0.0 ||
         sample.outcome ==
            FTS_ANALYTICS_TRADE_OUTCOME_OPEN)
        {
         error_message =
            "Closed Analytics trade sample has inconsistent close state.";

         return(false);
        }
     }
   else
     {
      if(sample.outcome !=
         FTS_ANALYTICS_TRADE_OUTCOME_OPEN)
        {
         error_message =
            "Open Analytics trade sample must use OPEN outcome.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate equity sample.                                          |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsEquitySample(
   SFTSAnalyticsEquitySample &sample,
   string                    &error_message)
  {
   error_message =
      "";

   if(!sample.valid)
     {
      error_message =
         "Analytics equity sample is not marked valid.";

      return(false);
     }

   if(sample.sample_id == 0 ||
      sample.sample_time <= 0)
     {
      error_message =
         "Analytics equity-sample identity is invalid.";

      return(false);
     }

   if(sample.source <=
         FTS_ANALYTICS_SOURCE_NONE ||
      sample.source >
         FTS_ANALYTICS_SOURCE_INJECTED_TEST)
     {
      error_message =
         "Analytics equity-sample source is invalid.";

      return(false);
     }

   if(!FTSAnalyticsIsFinite(sample.balance) ||
      !FTSAnalyticsIsFinite(sample.equity) ||
      !FTSAnalyticsIsFinite(sample.credit) ||
      !FTSAnalyticsIsFinite(sample.floating_profit) ||
      !FTSAnalyticsIsFinite(sample.realized_daily_profit) ||
      !FTSAnalyticsIsFinite(sample.margin) ||
      !FTSAnalyticsIsFinite(sample.free_margin) ||
      !FTSAnalyticsIsFinite(sample.margin_level_percent) ||
      !FTSAnalyticsIsFinite(sample.peak_balance) ||
      !FTSAnalyticsIsFinite(sample.peak_equity) ||
      !FTSAnalyticsIsFinite(sample.balance_drawdown_amount) ||
      !FTSAnalyticsIsFinite(sample.balance_drawdown_percent) ||
      !FTSAnalyticsIsFinite(sample.equity_drawdown_amount) ||
      !FTSAnalyticsIsFinite(sample.equity_drawdown_percent))
     {
      error_message =
         "Analytics equity sample contains an invalid numeric value.";

      return(false);
     }

   if(sample.balance < 0.0 ||
      sample.equity < 0.0 ||
      sample.margin < 0.0 ||
      sample.peak_balance < 0.0 ||
      sample.peak_equity < 0.0 ||
      sample.balance_drawdown_amount < 0.0 ||
      sample.equity_drawdown_amount < 0.0)
     {
      error_message =
         "Analytics equity sample contains a negative magnitude.";

      return(false);
     }

   if(!FTSAnalyticsIsValidPercent(
         sample.balance_drawdown_percent) ||
      !FTSAnalyticsIsValidPercent(
         sample.equity_drawdown_percent))
     {
      error_message =
         "Analytics drawdown percentage is outside 0-100.";

      return(false);
     }

   if(sample.account_state_valid &&
      StringLen(sample.currency) == 0)
     {
      error_message =
         "Valid Analytics account sample requires an account currency.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate execution sample.                                       |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsExecutionSample(
   SFTSAnalyticsExecutionSample &sample,
   string                       &error_message)
  {
   error_message =
      "";

   if(!sample.valid)
     {
      error_message =
         "Analytics execution sample is not marked valid.";

      return(false);
     }

   if(sample.sample_id == 0 ||
      sample.request_id == 0 ||
      StringLen(sample.symbol) == 0 ||
      sample.request_time <= 0 ||
      sample.sample_time <= 0)
     {
      error_message =
         "Analytics execution-sample identity is invalid.";

      return(false);
     }

   if(sample.source <=
         FTS_ANALYTICS_SOURCE_NONE ||
      sample.source >
         FTS_ANALYTICS_SOURCE_INJECTED_TEST)
     {
      error_message =
         "Analytics execution-sample source is invalid.";

      return(false);
     }

   if(sample.outcome <=
         FTS_ANALYTICS_EXECUTION_OUTCOME_NONE ||
      sample.outcome >
         FTS_ANALYTICS_EXECUTION_OUTCOME_FAILED)
     {
      error_message =
         "Analytics execution outcome is invalid.";

      return(false);
     }

   if(!FTSAnalyticsIsFinite(sample.requested_volume) ||
      !FTSAnalyticsIsFinite(sample.filled_volume) ||
      !FTSAnalyticsIsFinite(sample.requested_price) ||
      !FTSAnalyticsIsFinite(sample.fill_price) ||
      !FTSAnalyticsIsFinite(sample.slippage_points))
     {
      error_message =
         "Analytics execution sample contains an invalid numeric value.";

      return(false);
     }

   if(sample.requested_volume <= 0.0 ||
      sample.filled_volume < 0.0 ||
      sample.filled_volume >
         sample.requested_volume+
         FTS_ANALYTICS_NUMERIC_EPSILON ||
      sample.retry_count < 0)
     {
      error_message =
         "Analytics execution volume or retry count is invalid.";

      return(false);
     }

   if(sample.completed &&
      sample.completion_time <= 0)
     {
      error_message =
         "Completed Analytics execution sample lacks completion time.";

      return(false);
     }

   if(sample.successful &&
      !sample.completed)
     {
      error_message =
         "Successful Analytics execution sample is not completed.";

      return(false);
     }

   if(sample.successful &&
      sample.outcome !=
         FTS_ANALYTICS_EXECUTION_OUTCOME_FILLED &&
      sample.outcome !=
         FTS_ANALYTICS_EXECUTION_OUTCOME_PARTIALLY_FILLED)
     {
      error_message =
         "Successful Analytics execution sample has failure outcome.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate risk sample.                                            |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsRiskSample(
   SFTSAnalyticsRiskSample &sample,
   string                  &error_message)
  {
   error_message =
      "";

   if(!sample.valid)
     {
      error_message =
         "Analytics risk sample is not marked valid.";

      return(false);
     }

   if(sample.sample_id == 0 ||
      sample.sample_time <= 0)
     {
      error_message =
         "Analytics risk-sample identity is invalid.";

      return(false);
     }

   if(sample.source <=
         FTS_ANALYTICS_SOURCE_NONE ||
      sample.source >
         FTS_ANALYTICS_SOURCE_INJECTED_TEST)
     {
      error_message =
         "Analytics risk-sample source is invalid.";

      return(false);
     }

   if(sample.open_position_count < 0 ||
      sample.pending_order_count < 0 ||
      sample.symbol_exposure_count < 0)
     {
      error_message =
         "Analytics risk counters cannot be negative.";

      return(false);
     }

   if(!FTSAnalyticsIsValidPercent(sample.open_risk_percent) ||
      !FTSAnalyticsIsValidPercent(sample.daily_loss_percent) ||
      !FTSAnalyticsIsValidPercent(sample.current_drawdown_percent) ||
      !FTSAnalyticsIsValidPercent(sample.maximum_allowed_risk_percent) ||
      !FTSAnalyticsIsValidPercent(sample.maximum_allowed_daily_loss_percent) ||
      !FTSAnalyticsIsValidPercent(sample.maximum_allowed_drawdown_percent))
     {
      error_message =
         "Analytics risk percentage is outside 0-100.";

      return(false);
     }

   if(sample.account_balance < 0.0 ||
      sample.account_equity < 0.0 ||
      sample.open_risk_amount < 0.0 ||
      sample.gross_exposure_amount < 0.0 ||
      sample.margin_used < 0.0 ||
      sample.daily_loss_amount < 0.0 ||
      sample.current_drawdown_amount < 0.0)
     {
      error_message =
         "Analytics risk sample contains a negative magnitude.";

      return(false);
     }

   if(sample.risk_veto_active &&
      StringLen(sample.veto_reason) == 0)
     {
      error_message =
         "Analytics risk veto requires a reason.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Recovery sample.                                        |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsRecoverySample(
   SFTSAnalyticsRecoverySample &sample,
   string                      &error_message)
  {
   error_message =
      "";

   if(!sample.valid)
     {
      error_message =
         "Analytics Recovery sample is not marked valid.";

      return(false);
     }

   if(sample.sample_id == 0 ||
      sample.recovery_run_id == 0 ||
      sample.start_time <= 0 ||
      sample.sample_time <= 0)
     {
      error_message =
         "Analytics Recovery-sample identity is invalid.";

      return(false);
     }

   if(sample.source <=
         FTS_ANALYTICS_SOURCE_NONE ||
      sample.source >
         FTS_ANALYTICS_SOURCE_INJECTED_TEST)
     {
      error_message =
         "Analytics Recovery-sample source is invalid.";

      return(false);
     }

   if(sample.outcome <=
         FTS_ANALYTICS_RECOVERY_OUTCOME_NONE ||
      sample.outcome >
         FTS_ANALYTICS_RECOVERY_OUTCOME_FAILED)
     {
      error_message =
         "Analytics Recovery outcome is invalid.";

      return(false);
     }

   if(sample.broker_position_count < 0 ||
      sample.expected_position_count < 0 ||
      sample.mapped_position_count < 0 ||
      sample.exact_match_count < 0 ||
      sample.reconstructed_position_count < 0 ||
      sample.updated_position_count < 0 ||
      sample.duplicate_count < 0 ||
      sample.missing_position_count < 0 ||
      sample.unknown_position_count < 0 ||
      sample.unresolved_count < 0 ||
      sample.safety_finding_count < 0)
     {
      error_message =
         "Analytics Recovery counters cannot be negative.";

      return(false);
     }

   if(sample.successful &&
      sample.completion_time <= 0)
     {
      error_message =
         "Successful Analytics Recovery sample lacks completion time.";

      return(false);
     }

   if(sample.operational &&
      (!sample.synchronized ||
       sample.reconciliation_required ||
       sample.capital_safety_veto))
     {
      error_message =
         "Operational Analytics Recovery sample contains an unsafe state.";

      return(false);
     }

   if(sample.reconciliation_required &&
      !sample.capital_safety_veto)
     {
      error_message =
         "Analytics Recovery reconciliation lacks capital-safety veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate performance aggregate.                                  |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsPerformanceAggregate(
   SFTSAnalyticsPerformanceAggregate &aggregate,
   string                            &error_message)
  {
   error_message =
      "";

   if(!aggregate.valid)
     {
      error_message =
         "Analytics performance aggregate is not marked valid.";

      return(false);
     }

   if(aggregate.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      aggregate.period >
         FTS_ANALYTICS_PERIOD_CUSTOM ||
      aggregate.calculation_time <= 0)
     {
      error_message =
         "Analytics performance aggregate identity is invalid.";

      return(false);
     }

   if(aggregate.total_trades < 0 ||
      aggregate.winning_trades < 0 ||
      aggregate.losing_trades < 0 ||
      aggregate.break_even_trades < 0 ||
      aggregate.open_trades < 0 ||
      aggregate.current_win_streak < 0 ||
      aggregate.current_loss_streak < 0 ||
      aggregate.maximum_win_streak < 0 ||
      aggregate.maximum_loss_streak < 0)
     {
      error_message =
         "Analytics performance counters cannot be negative.";

      return(false);
     }

   if(aggregate.winning_trades+
      aggregate.losing_trades+
      aggregate.break_even_trades+
      aggregate.open_trades >
      aggregate.total_trades)
     {
      error_message =
         "Analytics performance classifications exceed total trades.";

      return(false);
     }

   if(!FTSAnalyticsIsValidPercent(aggregate.win_rate_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.loss_rate_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.break_even_rate_percent))
     {
      error_message =
         "Analytics performance rate is outside 0-100.";

      return(false);
     }

   if(aggregate.dataset_empty &&
      aggregate.total_trades != 0)
     {
      error_message =
         "Empty Analytics performance dataset contains trades.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate execution aggregate.                                    |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsExecutionAggregate(
   SFTSAnalyticsExecutionAggregate &aggregate,
   string                          &error_message)
  {
   error_message =
      "";

   if(!aggregate.valid)
     {
      error_message =
         "Analytics execution aggregate is not marked valid.";

      return(false);
     }

   if(aggregate.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      aggregate.period >
         FTS_ANALYTICS_PERIOD_CUSTOM ||
      aggregate.calculation_time <= 0)
     {
      error_message =
         "Analytics execution aggregate identity is invalid.";

      return(false);
     }

   if(aggregate.total_requests < 0 ||
      aggregate.filled_requests < 0 ||
      aggregate.partially_filled_requests < 0 ||
      aggregate.rejected_requests < 0 ||
      aggregate.cancelled_requests < 0 ||
      aggregate.failed_requests < 0 ||
      aggregate.retried_requests < 0 ||
      aggregate.total_retry_count < 0 ||
      aggregate.maximum_retry_count < 0)
     {
      error_message =
         "Analytics execution counters cannot be negative.";

      return(false);
     }

   if(aggregate.filled_requests+
      aggregate.partially_filled_requests+
      aggregate.rejected_requests+
      aggregate.cancelled_requests+
      aggregate.failed_requests >
      aggregate.total_requests)
     {
      error_message =
         "Analytics execution classifications exceed total requests.";

      return(false);
     }

   if(!FTSAnalyticsIsValidPercent(aggregate.fill_ratio_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.fill_rate_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.rejection_rate_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.failure_rate_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.retry_rate_percent))
     {
      error_message =
         "Analytics execution rate is outside 0-100.";

      return(false);
     }

   if(aggregate.requested_volume < 0.0 ||
      aggregate.filled_volume < 0.0 ||
      aggregate.filled_volume >
         aggregate.requested_volume+
         FTS_ANALYTICS_NUMERIC_EPSILON)
     {
      error_message =
         "Analytics execution aggregate volume is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate risk aggregate.                                         |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsRiskAggregate(
   SFTSAnalyticsRiskAggregate &aggregate,
   string                     &error_message)
  {
   error_message =
      "";

   if(!aggregate.valid)
     {
      error_message =
         "Analytics risk aggregate is not marked valid.";

      return(false);
     }

   if(aggregate.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      aggregate.period >
         FTS_ANALYTICS_PERIOD_CUSTOM ||
      aggregate.calculation_time <= 0)
     {
      error_message =
         "Analytics risk aggregate identity is invalid.";

      return(false);
     }

   if(aggregate.sample_count < 0 ||
      aggregate.veto_sample_count < 0 ||
      aggregate.daily_loss_limit_count < 0 ||
      aggregate.drawdown_limit_count < 0 ||
      aggregate.exposure_limit_count < 0)
     {
      error_message =
         "Analytics risk aggregate counters cannot be negative.";

      return(false);
     }

   if(aggregate.veto_sample_count >
      aggregate.sample_count)
     {
      error_message =
         "Analytics veto samples exceed total risk samples.";

      return(false);
     }

   if(!FTSAnalyticsIsValidPercent(aggregate.maximum_open_risk_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.maximum_daily_loss_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.maximum_drawdown_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.veto_rate_percent))
     {
      error_message =
         "Analytics risk aggregate percentage is outside 0-100.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Recovery aggregate.                                     |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsRecoveryAggregate(
   SFTSAnalyticsRecoveryAggregate &aggregate,
   string                         &error_message)
  {
   error_message =
      "";

   if(!aggregate.valid)
     {
      error_message =
         "Analytics Recovery aggregate is not marked valid.";

      return(false);
     }

   if(aggregate.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      aggregate.period >
         FTS_ANALYTICS_PERIOD_CUSTOM ||
      aggregate.calculation_time <= 0)
     {
      error_message =
         "Analytics Recovery aggregate identity is invalid.";

      return(false);
     }

   if(aggregate.total_recovery_runs < 0 ||
      aggregate.healthy_runs < 0 ||
      aggregate.warning_runs < 0 ||
      aggregate.reconciliation_runs < 0 ||
      aggregate.vetoed_runs < 0 ||
      aggregate.failed_runs < 0)
     {
      error_message =
         "Analytics Recovery aggregate counters cannot be negative.";

      return(false);
     }

   if(aggregate.healthy_runs+
      aggregate.warning_runs+
      aggregate.reconciliation_runs+
      aggregate.vetoed_runs+
      aggregate.failed_runs >
      aggregate.total_recovery_runs)
     {
      error_message =
         "Analytics Recovery classifications exceed total runs.";

      return(false);
     }

   if(!FTSAnalyticsIsValidPercent(aggregate.healthy_rate_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.reconciliation_rate_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.veto_rate_percent) ||
      !FTSAnalyticsIsValidPercent(aggregate.failure_rate_percent))
     {
      error_message =
         "Analytics Recovery rate is outside 0-100.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Analytics health.                                       |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsHealth(
   SFTSAnalyticsHealth &health,
   string              &error_message)
  {
   error_message =
      "";

   if(!health.valid)
     {
      error_message =
         "Analytics health is not marked valid.";

      return(false);
     }

   if(health.health_state <=
         FTS_ANALYTICS_HEALTH_UNKNOWN ||
      health.health_state >
         FTS_ANALYTICS_HEALTH_FAILED ||
      health.evaluation_time <= 0)
     {
      error_message =
         "Analytics health classification or timestamp is invalid.";

      return(false);
     }

   if(health.operational &&
      (!health.calculation_available ||
       health.health_state ==
          FTS_ANALYTICS_HEALTH_FAILED ||
       health.health_state ==
          FTS_ANALYTICS_HEALTH_STALE))
     {
      error_message =
         "Operational Analytics health contains an invalid state.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Analytics snapshot.                                     |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsSnapshot(
   SFTSAnalyticsSnapshot &snapshot,
   string                &error_message)
  {
   error_message =
      "";

   if(!snapshot.valid)
     {
      error_message =
         "Analytics snapshot is not marked valid.";

      return(false);
     }

   if(snapshot.engine_state <
         FTS_ANALYTICS_ENGINE_UNINITIALIZED ||
      snapshot.engine_state >
         FTS_ANALYTICS_ENGINE_SHUTDOWN ||
      snapshot.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      snapshot.period >
         FTS_ANALYTICS_PERIOD_CUSTOM ||
      snapshot.snapshot_time <= 0)
     {
      error_message =
         "Analytics snapshot identity is invalid.";

      return(false);
     }

   if(snapshot.trade_sample_count < 0 ||
      snapshot.equity_sample_count < 0 ||
      snapshot.execution_sample_count < 0 ||
      snapshot.risk_sample_count < 0 ||
      snapshot.recovery_sample_count < 0)
     {
      error_message =
         "Analytics snapshot counters cannot be negative.";

      return(false);
     }

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running Analytics snapshot is not initialized.";

      return(false);
     }

   if(snapshot.operational &&
      (!snapshot.running ||
       !snapshot.calculation_available ||
       !snapshot.health.operational))
     {
      error_message =
         "Operational Analytics snapshot is inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Analytics Engine statistics.                           |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsEngineStatistics(
   SFTSAnalyticsEngineStatistics &statistics,
   string                        &error_message)
  {
   error_message =
      "";

   if(statistics.successful_configurations+
      statistics.failed_configurations >
      statistics.configuration_attempts)
     {
      error_message =
         "Analytics configuration outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_initializations+
      statistics.failed_initializations >
      statistics.initialization_attempts)
     {
      error_message =
         "Analytics initialization outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_starts+
      statistics.failed_starts >
      statistics.start_attempts)
     {
      error_message =
         "Analytics start outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_stops+
      statistics.failed_stops >
      statistics.stop_attempts)
     {
      error_message =
         "Analytics stop outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_calculations+
      statistics.failed_calculations >
      statistics.calculation_attempts)
     {
      error_message =
         "Analytics calculation outcomes exceed attempts.";

      return(false);
     }

   if(statistics.warning_calculations >
         statistics.successful_calculations ||
      statistics.empty_calculations >
         statistics.successful_calculations)
     {
      error_message =
         "Analytics calculation sub-classifications exceed successful calculations.";

      return(false);
     }

   if(statistics.trade_samples_accepted+
      statistics.trade_samples_rejected >
      statistics.trade_samples_received)
     {
      error_message =
         "Analytics trade-sample outcomes exceed received samples.";

      return(false);
     }

   if(statistics.equity_samples_accepted+
      statistics.equity_samples_rejected >
      statistics.equity_samples_received)
     {
      error_message =
         "Analytics equity-sample outcomes exceed received samples.";

      return(false);
     }

   if(statistics.execution_samples_accepted+
      statistics.execution_samples_rejected >
      statistics.execution_samples_received)
     {
      error_message =
         "Analytics execution-sample outcomes exceed received samples.";

      return(false);
     }

   if(statistics.risk_samples_accepted+
      statistics.risk_samples_rejected >
      statistics.risk_samples_received)
     {
      error_message =
         "Analytics risk-sample outcomes exceed received samples.";

      return(false);
     }

   if(statistics.recovery_samples_accepted+
      statistics.recovery_samples_rejected >
      statistics.recovery_samples_received)
     {
      error_message =
         "Analytics Recovery-sample outcomes exceed received samples.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Phase 23 Part 2 - Bounded Analytics Sample Collection            |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Sample-registry operation result.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_REGISTRY_RESULT
  {
   FTS_ANALYTICS_REGISTRY_RESULT_NONE = 0,
   FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED,
   FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED_EMPTY,
   FTS_ANALYTICS_REGISTRY_RESULT_DUPLICATE_SAMPLE_ID,
   FTS_ANALYTICS_REGISTRY_RESULT_DUPLICATE_SOURCE_IDENTITY,
   FTS_ANALYTICS_REGISTRY_RESULT_CAPACITY_REACHED,
   FTS_ANALYTICS_REGISTRY_RESULT_INVALID_SAMPLE,
   FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT,
   FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED,
   FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Sample type handled by a registry.                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_SAMPLE_TYPE
  {
   FTS_ANALYTICS_SAMPLE_TYPE_NONE = 0,
   FTS_ANALYTICS_SAMPLE_TYPE_TRADE,
   FTS_ANALYTICS_SAMPLE_TYPE_EQUITY,
   FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION,
   FTS_ANALYTICS_SAMPLE_TYPE_RISK,
   FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY
  };

//+------------------------------------------------------------------+
//| Registry operation response.                                     |
//+------------------------------------------------------------------+
struct SFTSAnalyticsRegistryOperationResult
  {
   ulong operation_id;

   ENUM_FTS_ANALYTICS_SAMPLE_TYPE sample_type;
   ENUM_FTS_ANALYTICS_REGISTRY_RESULT result;

   int requested_count;
   int accepted_count;
   int rejected_count;
   int registry_count;

   datetime operation_time;

   ulong elapsed_microseconds;

   bool completed;
   bool atomic;
   bool duplicate_detected;
   bool capacity_reached;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      operation_id =
         0;

      sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_NONE;

      result =
         FTS_ANALYTICS_REGISTRY_RESULT_NONE;

      requested_count =
         0;

      accepted_count =
         0;

      rejected_count =
         0;

      registry_count =
         0;

      operation_time =
         0;

      elapsed_microseconds =
         0;

      completed =
         false;

      atomic =
         true;

      duplicate_detected =
         false;

      capacity_reached =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Statistics shared by each typed registry.                        |
//+------------------------------------------------------------------+
struct SFTSAnalyticsSampleRegistryStatistics
  {
   ENUM_FTS_ANALYTICS_SAMPLE_TYPE sample_type;

   ulong add_attempts;
   ulong successful_adds;
   ulong failed_adds;

   ulong batch_attempts;
   ulong successful_batches;
   ulong failed_batches;

   ulong samples_received;
   ulong samples_accepted;
   ulong samples_rejected;

   ulong duplicate_sample_id_rejections;
   ulong duplicate_source_identity_rejections;
   ulong capacity_rejections;
   ulong validation_rejections;
   ulong allocation_failures;

   ulong copy_requests;
   ulong successful_copies;
   ulong failed_copies;

   ulong lookup_requests;
   ulong successful_lookups;
   ulong failed_lookups;

   ulong clear_operations;

   ulong peak_sample_count;

   ulong cumulative_operation_microseconds;
   ulong maximum_operation_microseconds;

   datetime initialization_time;
   datetime first_sample_time;
   datetime latest_sample_time;
   datetime latest_operation_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_NONE;

      add_attempts =
         0;

      successful_adds =
         0;

      failed_adds =
         0;

      batch_attempts =
         0;

      successful_batches =
         0;

      failed_batches =
         0;

      samples_received =
         0;

      samples_accepted =
         0;

      samples_rejected =
         0;

      duplicate_sample_id_rejections =
         0;

      duplicate_source_identity_rejections =
         0;

      capacity_rejections =
         0;

      validation_rejections =
         0;

      allocation_failures =
         0;

      copy_requests =
         0;

      successful_copies =
         0;

      failed_copies =
         0;

      lookup_requests =
         0;

      successful_lookups =
         0;

      failed_lookups =
         0;

      clear_operations =
         0;

      peak_sample_count =
         0;

      cumulative_operation_microseconds =
         0;

      maximum_operation_microseconds =
         0;

      initialization_time =
         0;

      first_sample_time =
         0;

      latest_sample_time =
         0;

      latest_operation_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }

   double AcceptanceRatePercent()
     {
      if(samples_received == 0)
         return(0.0);

      return(
         (double)samples_accepted/
         (double)samples_received*
         100.0);
     }
  };

//+------------------------------------------------------------------+
//| Central collector statistics.                                    |
//+------------------------------------------------------------------+
struct SFTSAnalyticsCollectionStatistics
  {
   ulong initialization_attempts;
   ulong successful_initializations;
   ulong failed_initializations;

   ulong trade_samples_received;
   ulong trade_samples_accepted;
   ulong trade_samples_rejected;

   ulong equity_samples_received;
   ulong equity_samples_accepted;
   ulong equity_samples_rejected;

   ulong execution_samples_received;
   ulong execution_samples_accepted;
   ulong execution_samples_rejected;

   ulong risk_samples_received;
   ulong risk_samples_accepted;
   ulong risk_samples_rejected;

   ulong recovery_samples_received;
   ulong recovery_samples_accepted;
   ulong recovery_samples_rejected;

   ulong total_samples_received;
   ulong total_samples_accepted;
   ulong total_samples_rejected;

   ulong duplicate_rejections;
   ulong capacity_rejections;
   ulong validation_rejections;
   ulong internal_failures;

   ulong clear_operations;
   ulong shutdown_operations;

   datetime initialization_time;
   datetime first_sample_time;
   datetime latest_sample_time;
   datetime latest_failure_time;
   datetime latest_shutdown_time;

   string last_error;

   void Reset()
     {
      initialization_attempts =
         0;

      successful_initializations =
         0;

      failed_initializations =
         0;

      trade_samples_received =
         0;

      trade_samples_accepted =
         0;

      trade_samples_rejected =
         0;

      equity_samples_received =
         0;

      equity_samples_accepted =
         0;

      equity_samples_rejected =
         0;

      execution_samples_received =
         0;

      execution_samples_accepted =
         0;

      execution_samples_rejected =
         0;

      risk_samples_received =
         0;

      risk_samples_accepted =
         0;

      risk_samples_rejected =
         0;

      recovery_samples_received =
         0;

      recovery_samples_accepted =
         0;

      recovery_samples_rejected =
         0;

      total_samples_received =
         0;

      total_samples_accepted =
         0;

      total_samples_rejected =
         0;

      duplicate_rejections =
         0;

      capacity_rejections =
         0;

      validation_rejections =
         0;

      internal_failures =
         0;

      clear_operations =
         0;

      shutdown_operations =
         0;

      initialization_time =
         0;

      first_sample_time =
         0;

      latest_sample_time =
         0;

      latest_failure_time =
         0;

      latest_shutdown_time =
         0;

      last_error =
         "";
     }

   double AcceptanceRatePercent()
     {
      if(total_samples_received == 0)
         return(0.0);

      return(
         (double)total_samples_accepted/
         (double)total_samples_received*
         100.0);
     }
  };

//+------------------------------------------------------------------+
//| Collection health state.                                         |
//+------------------------------------------------------------------+
struct SFTSAnalyticsCollectionHealth
  {
   datetime evaluation_time;

   datetime latest_trade_sample_time;
   datetime latest_equity_sample_time;
   datetime latest_execution_sample_time;
   datetime latest_risk_sample_time;
   datetime latest_recovery_sample_time;

   int trade_sample_count;
   int equity_sample_count;
   int execution_sample_count;
   int risk_sample_count;
   int recovery_sample_count;

   bool trade_collection_enabled;
   bool equity_collection_enabled;
   bool execution_collection_enabled;
   bool risk_collection_enabled;
   bool recovery_collection_enabled;

   bool trade_data_available;
   bool equity_data_available;
   bool execution_data_available;
   bool risk_data_available;
   bool recovery_data_available;

   bool partial_data;
   bool any_data_available;
   bool initialized;
   bool operational;
   bool valid;

   string message;
   string last_error;

   void Reset()
     {
      evaluation_time =
         0;

      latest_trade_sample_time =
         0;

      latest_equity_sample_time =
         0;

      latest_execution_sample_time =
         0;

      latest_risk_sample_time =
         0;

      latest_recovery_sample_time =
         0;

      trade_sample_count =
         0;

      equity_sample_count =
         0;

      execution_sample_count =
         0;

      risk_sample_count =
         0;

      recovery_sample_count =
         0;

      trade_collection_enabled =
         false;

      equity_collection_enabled =
         false;

      execution_collection_enabled =
         false;

      risk_collection_enabled =
         false;

      recovery_collection_enabled =
         false;

      trade_data_available =
         false;

      equity_data_available =
         false;

      execution_data_available =
         false;

      risk_data_available =
         false;

      recovery_data_available =
         false;

      partial_data =
         false;

      any_data_available =
         false;

      initialized =
         false;

      operational =
         false;

      valid =
         false;

      message =
         "";

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Convert registry result to text.                                 |
//+------------------------------------------------------------------+
string FTSAnalyticsRegistryResultToString(
   const ENUM_FTS_ANALYTICS_REGISTRY_RESULT result)
  {
   switch(result)
     {
      case FTS_ANALYTICS_REGISTRY_RESULT_NONE:
         return("NONE");

      case FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED:
         return("COMPLETED");

      case FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED_EMPTY:
         return("COMPLETED_EMPTY");

      case FTS_ANALYTICS_REGISTRY_RESULT_DUPLICATE_SAMPLE_ID:
         return("DUPLICATE_SAMPLE_ID");

      case FTS_ANALYTICS_REGISTRY_RESULT_DUPLICATE_SOURCE_IDENTITY:
         return("DUPLICATE_SOURCE_IDENTITY");

      case FTS_ANALYTICS_REGISTRY_RESULT_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_ANALYTICS_REGISTRY_RESULT_INVALID_SAMPLE:
         return("INVALID_SAMPLE");

      case FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT:
         return("INVALID_COUNT");

      case FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED:
         return("NOT_INITIALIZED");

      case FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert sample type to text.                                     |
//+------------------------------------------------------------------+
string FTSAnalyticsSampleTypeToString(
   const ENUM_FTS_ANALYTICS_SAMPLE_TYPE sample_type)
  {
   switch(sample_type)
     {
      case FTS_ANALYTICS_SAMPLE_TYPE_NONE:
         return("NONE");

      case FTS_ANALYTICS_SAMPLE_TYPE_TRADE:
         return("TRADE");

      case FTS_ANALYTICS_SAMPLE_TYPE_EQUITY:
         return("EQUITY");

      case FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION:
         return("EXECUTION");

      case FTS_ANALYTICS_SAMPLE_TYPE_RISK:
         return("RISK");

      case FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY:
         return("RECOVERY");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate registry operation result.                              |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsRegistryOperationResult(
   SFTSAnalyticsRegistryOperationResult &operation_result,
   string                               &error_message)
  {
   error_message =
      "";

   if(!operation_result.valid)
     {
      error_message =
         "Analytics registry operation result is not marked valid.";

      return(false);
     }

   if(operation_result.operation_id == 0 ||
      operation_result.operation_time <= 0)
     {
      error_message =
         "Analytics registry operation identity is invalid.";

      return(false);
     }

   if(operation_result.sample_type <=
         FTS_ANALYTICS_SAMPLE_TYPE_NONE ||
      operation_result.sample_type >
         FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY)
     {
      error_message =
         "Analytics registry sample type is invalid.";

      return(false);
     }

   if(operation_result.result <=
         FTS_ANALYTICS_REGISTRY_RESULT_NONE ||
      operation_result.result >
         FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Analytics registry operation classification is invalid.";

      return(false);
     }

   if(operation_result.requested_count < 0 ||
      operation_result.accepted_count < 0 ||
      operation_result.rejected_count < 0 ||
      operation_result.registry_count < 0)
     {
      error_message =
         "Analytics registry operation counts cannot be negative.";

      return(false);
     }

   if(operation_result.accepted_count+
      operation_result.rejected_count >
      operation_result.requested_count)
     {
      error_message =
         "Analytics registry outcomes exceed requested samples.";

      return(false);
     }

   if(operation_result.completed &&
      operation_result.accepted_count !=
         operation_result.requested_count)
     {
      error_message =
         "Completed Analytics registry operation did not accept all requested samples.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate registry statistics.                                    |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsSampleRegistryStatistics(
   SFTSAnalyticsSampleRegistryStatistics &statistics,
   string                                &error_message)
  {
   error_message =
      "";

   if(statistics.sample_type <=
         FTS_ANALYTICS_SAMPLE_TYPE_NONE ||
      statistics.sample_type >
         FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY)
     {
      error_message =
         "Analytics sample-registry statistics type is invalid.";

      return(false);
     }

   if(statistics.successful_adds+
      statistics.failed_adds >
      statistics.add_attempts)
     {
      error_message =
         "Analytics sample add outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_batches+
      statistics.failed_batches >
      statistics.batch_attempts)
     {
      error_message =
         "Analytics sample batch outcomes exceed attempts.";

      return(false);
     }

   if(statistics.samples_accepted+
      statistics.samples_rejected >
      statistics.samples_received)
     {
      error_message =
         "Analytics sample outcomes exceed received count.";

      return(false);
     }

   if(statistics.successful_copies+
      statistics.failed_copies >
      statistics.copy_requests)
     {
      error_message =
         "Analytics registry copy outcomes exceed requests.";

      return(false);
     }

   if(statistics.successful_lookups+
      statistics.failed_lookups >
      statistics.lookup_requests)
     {
      error_message =
         "Analytics registry lookup outcomes exceed requests.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate central collection statistics.                          |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsCollectionStatistics(
   SFTSAnalyticsCollectionStatistics &statistics,
   string                            &error_message)
  {
   error_message =
      "";

   if(statistics.successful_initializations+
      statistics.failed_initializations >
      statistics.initialization_attempts)
     {
      error_message =
         "Analytics collector initialization outcomes exceed attempts.";

      return(false);
     }

   if(statistics.trade_samples_accepted+
      statistics.trade_samples_rejected >
      statistics.trade_samples_received)
     {
      error_message =
         "Trade collection outcomes exceed received samples.";

      return(false);
     }

   if(statistics.equity_samples_accepted+
      statistics.equity_samples_rejected >
      statistics.equity_samples_received)
     {
      error_message =
         "Equity collection outcomes exceed received samples.";

      return(false);
     }

   if(statistics.execution_samples_accepted+
      statistics.execution_samples_rejected >
      statistics.execution_samples_received)
     {
      error_message =
         "Execution collection outcomes exceed received samples.";

      return(false);
     }

   if(statistics.risk_samples_accepted+
      statistics.risk_samples_rejected >
      statistics.risk_samples_received)
     {
      error_message =
         "Risk collection outcomes exceed received samples.";

      return(false);
     }

   if(statistics.recovery_samples_accepted+
      statistics.recovery_samples_rejected >
      statistics.recovery_samples_received)
     {
      error_message =
         "Recovery collection outcomes exceed received samples.";

      return(false);
     }

   if(statistics.total_samples_accepted+
      statistics.total_samples_rejected >
      statistics.total_samples_received)
     {
      error_message =
         "Total Analytics collection outcomes exceed received samples.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate collection health.                                      |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsCollectionHealth(
   SFTSAnalyticsCollectionHealth &health,
   string                        &error_message)
  {
   error_message =
      "";

   if(!health.valid)
     {
      error_message =
         "Analytics collection health is not marked valid.";

      return(false);
     }

   if(health.evaluation_time <= 0)
     {
      error_message =
         "Analytics collection health lacks evaluation time.";

      return(false);
     }

   if(health.trade_sample_count < 0 ||
      health.equity_sample_count < 0 ||
      health.execution_sample_count < 0 ||
      health.risk_sample_count < 0 ||
      health.recovery_sample_count < 0)
     {
      error_message =
         "Analytics collection health counts cannot be negative.";

      return(false);
     }

   if(health.operational &&
      !health.initialized)
     {
      error_message =
         "Operational Analytics collector is not initialized.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Trade sample registry.                                           |
//+------------------------------------------------------------------+
class CFTSAnalyticsTradeSampleRegistry
  {
private:
   SFTSAnalyticsTradeSample             m_samples[];
   SFTSAnalyticsSampleRegistryStatistics m_statistics;

   int                                  m_capacity;
   int                                  m_count;

   ulong                                m_next_operation_id;

   bool                                 m_initialized;

   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current >= start_microseconds ?
         current-start_microseconds :
         0;

      m_statistics.cumulative_operation_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_operation_microseconds)
         m_statistics.maximum_operation_microseconds =
            elapsed;

      return(elapsed);
     }

   int FindSampleIndex(
      const ulong sample_id)
     {
      for(int index = 0;
          index < m_count;
          index++)
        {
         if(m_samples[index].sample_id ==
            sample_id)
            return(index);
        }

      return(-1);
     }

   bool SourceIdentityExists(
      SFTSAnalyticsTradeSample &sample)
     {
      for(int index = 0;
          index < m_count;
          index++)
        {
         if(sample.deal_ticket > 0 &&
            m_samples[index].deal_ticket ==
               sample.deal_ticket)
            return(true);

         if(sample.deal_ticket == 0 &&
            sample.lifecycle_id > 0 &&
            m_samples[index].lifecycle_id ==
               sample.lifecycle_id &&
            m_samples[index].outcome ==
               sample.outcome &&
            m_samples[index].close_time ==
               sample.close_time)
            return(true);
        }

      return(false);
     }

   int ResolveInsertionIndex(
      SFTSAnalyticsTradeSample &samples[],
      const int                 count,
      const datetime            sample_time,
      const ulong               sample_id)
     {
      for(int index = 0;
          index < count;
          index++)
        {
         if(sample_time <
            samples[index].sample_time)
            return(index);

         if(sample_time ==
               samples[index].sample_time &&
            sample_id <
               samples[index].sample_id)
            return(index);
        }

      return(count);
     }

   bool InsertIntoArray(
      SFTSAnalyticsTradeSample &samples[],
      int                      &count,
      SFTSAnalyticsTradeSample &sample,
      string                   &error_message)
     {
      error_message =
         "";

      const int insertion_index =
         ResolveInsertionIndex(
            samples,
            count,
            sample.sample_time,
            sample.sample_id);

      const int new_count =
         count+
         1;

      if(ArrayResize(
            samples,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand Analytics trade-sample storage.";

         return(false);
        }

      for(int index = new_count-1;
          index > insertion_index;
          index--)
        {
         samples[index] =
            samples[index-1];
        }

      samples[insertion_index] =
         sample;

      count =
         new_count;

      return(true);
     }

   void UpdateLatestTimes(
      SFTSAnalyticsTradeSample &sample)
     {
      if(m_statistics.first_sample_time <= 0 ||
         sample.sample_time <
            m_statistics.first_sample_time)
         m_statistics.first_sample_time =
            sample.sample_time;

      if(sample.sample_time >
         m_statistics.latest_sample_time)
         m_statistics.latest_sample_time =
            sample.sample_time;
     }

public:
   CFTSAnalyticsTradeSampleRegistry()
     {
      ArrayFree(
         m_samples);

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

      m_capacity =
         0;

      m_count =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         false;
     }

   bool Initialize(
      const int capacity,
      string   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Analytics Trade Sample Registry is already initialized.";

         return(false);
        }

      if(capacity <
            FTS_ANALYTICS_MIN_SAMPLE_CAPACITY ||
         capacity >
            FTS_ANALYTICS_MAX_TRADE_SAMPLES)
        {
         error_message =
            "Analytics trade registry capacity is invalid.";

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Analytics trade registry initialization time.";

         return(false);
        }

      ArrayFree(
         m_samples);

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

      m_statistics.initialization_time =
         current_time;

      m_capacity =
         capacity;

      m_count =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   bool AddSample(
      SFTSAnalyticsTradeSample             &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.add_attempts++;
      m_statistics.samples_received++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Trade Sample Registry is not initialized.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;

         return(false);
        }

      if(m_next_operation_id == 0)
        {
         error_message =
            "Analytics trade registry operation identifier overflow.";

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;

         return(false);
        }

      const ulong operation_id =
         m_next_operation_id++;

      string validation_error =
         "";

      if(!FTSValidateAnalyticsTradeSample(
            sample,
            validation_error))
        {
         operation_result.operation_id =
            operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INVALID_SAMPLE;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         operation_result.valid =
            true;

         operation_result.error_message =
            validation_error;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.validation_rejections++;
         m_statistics.latest_failure_time =
            operation_result.operation_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      if(FindSampleIndex(
            sample.sample_id) >= 0)
        {
         error_message =
            "Duplicate Analytics trade sample ID.";

         operation_result.operation_id =
            operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_DUPLICATE_SAMPLE_ID;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         operation_result.duplicate_detected =
            true;

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.duplicate_sample_id_rejections++;
         m_statistics.latest_failure_time =
            operation_result.operation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(SourceIdentityExists(
            sample))
        {
         error_message =
            "Duplicate Analytics trade source identity.";

         operation_result.operation_id =
            operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_DUPLICATE_SOURCE_IDENTITY;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         operation_result.duplicate_detected =
            true;

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.duplicate_source_identity_rejections++;
         m_statistics.latest_failure_time =
            operation_result.operation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_count >= m_capacity)
        {
         error_message =
            "Analytics trade sample capacity reached.";

         operation_result.operation_id =
            operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_CAPACITY_REACHED;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         operation_result.capacity_reached =
            true;

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.capacity_rejections++;
         m_statistics.latest_failure_time =
            operation_result.operation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(!InsertIntoArray(
            m_samples,
            m_count,
            sample,
            error_message))
        {
         operation_result.operation_id =
            operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.allocation_failures++;
         m_statistics.latest_failure_time =
            operation_result.operation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      UpdateLatestTimes(
         sample);

      const datetime operation_time =
         FTSAnalyticsSafeCurrentTime();

      operation_result.operation_id =
         operation_id;

      operation_result.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

      operation_result.result =
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED;

      operation_result.requested_count =
         1;

      operation_result.accepted_count =
         1;

      operation_result.registry_count =
         m_count;

      operation_result.operation_time =
         operation_time;

      operation_result.elapsed_microseconds =
         RecordLatency(
            start_microseconds);

      operation_result.completed =
         true;

      operation_result.atomic =
         true;

      operation_result.valid =
         true;

      operation_result.message =
         "Analytics trade sample accepted.";

      m_statistics.successful_adds++;
      m_statistics.samples_accepted++;

      if((ulong)m_count >
         m_statistics.peak_sample_count)
         m_statistics.peak_sample_count =
            (ulong)m_count;

      m_statistics.latest_operation_time =
         operation_time;

      m_statistics.last_error =
         "";

      return(true);
     }

   bool AddSamples(
      SFTSAnalyticsTradeSample             &samples[],
      const int                             sample_count,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.batch_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Trade Sample Registry is not initialized.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED;

         operation_result.requested_count =
            sample_count;

         operation_result.rejected_count =
            sample_count;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_batches++;

         return(false);
        }

      if(sample_count < 0 ||
         sample_count >
            ArraySize(samples))
        {
         error_message =
            "Analytics trade batch count is invalid.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT;

         operation_result.requested_count =
            (int)MathMax(0,sample_count);

         operation_result.rejected_count =
            (int)MathMax(0,sample_count);

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_batches++;

         return(false);
        }

      if(m_next_operation_id == 0)
        {
         error_message =
            "Analytics trade batch operation identifier overflow.";

         m_statistics.failed_batches++;

         return(false);
        }

      const ulong operation_id =
         m_next_operation_id++;

      m_statistics.samples_received +=
         (ulong)sample_count;

      if(sample_count == 0)
        {
         operation_result.operation_id =
            operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED_EMPTY;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.registry_count =
            m_count;

         operation_result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         operation_result.completed =
            true;

         operation_result.atomic =
            true;

         operation_result.valid =
            true;

         operation_result.message =
            "Empty Analytics trade batch accepted.";

         m_statistics.successful_batches++;
         m_statistics.latest_operation_time =
            operation_result.operation_time;

         return(true);
        }

      if(m_count+sample_count >
         m_capacity)
        {
         error_message =
            "Analytics trade batch exceeds registry capacity.";

         operation_result.operation_id =
            operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_CAPACITY_REACHED;

         operation_result.requested_count =
            sample_count;

         operation_result.rejected_count =
            sample_count;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         operation_result.capacity_reached =
            true;

         operation_result.atomic =
            true;

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_batches++;
         m_statistics.samples_rejected +=
            (ulong)sample_count;
         m_statistics.capacity_rejections++;
         m_statistics.latest_failure_time =
            operation_result.operation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      for(int first = 0;
          first < sample_count;
          first++)
        {
         string validation_error =
            "";

         if(!FTSValidateAnalyticsTradeSample(
               samples[first],
               validation_error))
           {
            error_message =
               validation_error;

            m_statistics.failed_batches++;
            m_statistics.samples_rejected +=
               (ulong)sample_count;
            m_statistics.validation_rejections++;
            m_statistics.latest_failure_time =
               FTSAnalyticsSafeCurrentTime();
            m_statistics.last_error =
               error_message;

            return(false);
           }

         if(FindSampleIndex(
               samples[first].sample_id) >= 0 ||
            SourceIdentityExists(
               samples[first]))
           {
            error_message =
               "Analytics trade batch contains a sample already stored.";

            m_statistics.failed_batches++;
            m_statistics.samples_rejected +=
               (ulong)sample_count;
            m_statistics.duplicate_sample_id_rejections++;
            m_statistics.latest_failure_time =
               FTSAnalyticsSafeCurrentTime();
            m_statistics.last_error =
               error_message;

            return(false);
           }

         for(int second = first+1;
             second < sample_count;
             second++)
           {
            if(samples[first].sample_id ==
               samples[second].sample_id)
              {
               error_message =
                  "Analytics trade batch contains duplicate sample IDs.";

               m_statistics.failed_batches++;
               m_statistics.samples_rejected +=
                  (ulong)sample_count;
               m_statistics.duplicate_sample_id_rejections++;
               m_statistics.latest_failure_time =
                  FTSAnalyticsSafeCurrentTime();
               m_statistics.last_error =
                  error_message;

               return(false);
              }

            if(samples[first].deal_ticket > 0 &&
               samples[first].deal_ticket ==
                  samples[second].deal_ticket)
              {
               error_message =
                  "Analytics trade batch contains duplicate deal identities.";

               m_statistics.failed_batches++;
               m_statistics.samples_rejected +=
                  (ulong)sample_count;
               m_statistics.duplicate_source_identity_rejections++;
               m_statistics.latest_failure_time =
                  FTSAnalyticsSafeCurrentTime();
               m_statistics.last_error =
                  error_message;

               return(false);
              }
           }
        }

      SFTSAnalyticsTradeSample candidate[];
      ArrayFree(
         candidate);

      int candidate_count =
         m_count;

      if(candidate_count > 0)
        {
         if(ArrayResize(
               candidate,
               candidate_count) !=
            candidate_count)
           {
            error_message =
               "Unable to allocate Analytics trade batch candidate.";

            operation_result.operation_id =
               operation_id;

            operation_result.sample_type =
               FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

            operation_result.result =
               FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR;

            operation_result.requested_count =
               sample_count;

            operation_result.rejected_count =
               sample_count;

            operation_result.registry_count =
               m_count;

            operation_result.operation_time =
               FTSAnalyticsSafeCurrentTime();

            operation_result.elapsed_microseconds =
               RecordLatency(
                  start_microseconds);

            operation_result.valid =
               true;

            operation_result.error_message =
               error_message;

            m_statistics.failed_batches++;
            m_statistics.samples_rejected +=
               (ulong)sample_count;
            m_statistics.allocation_failures++;
            m_statistics.latest_failure_time =
               operation_result.operation_time;
            m_statistics.last_error =
               error_message;

            return(false);
           }

         for(int index = 0;
             index < candidate_count;
             index++)
            candidate[index] =
               m_samples[index];
        }

      for(int index = 0;
          index < sample_count;
          index++)
        {
         if(!InsertIntoArray(
               candidate,
               candidate_count,
               samples[index],
               error_message))
           {
            ArrayFree(
               candidate);

            operation_result.operation_id =
               operation_id;

            operation_result.sample_type =
               FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

            operation_result.result =
               FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR;

            operation_result.requested_count =
               sample_count;

            operation_result.rejected_count =
               sample_count;

            operation_result.registry_count =
               m_count;

            operation_result.operation_time =
               FTSAnalyticsSafeCurrentTime();

            operation_result.elapsed_microseconds =
               RecordLatency(
                  start_microseconds);

            operation_result.valid =
               true;

            operation_result.error_message =
               error_message;

            m_statistics.failed_batches++;
            m_statistics.samples_rejected +=
               (ulong)sample_count;
            m_statistics.allocation_failures++;
            m_statistics.latest_failure_time =
               operation_result.operation_time;
            m_statistics.last_error =
               error_message;

            return(false);
           }
        }

      ArrayFree(
         m_samples);

      if(candidate_count > 0)
        {
         if(ArrayResize(
               m_samples,
               candidate_count) !=
            candidate_count)
           {
            ArrayFree(
               candidate);

            error_message =
               "Unable to commit Analytics trade batch.";

            operation_result.operation_id =
               operation_id;

            operation_result.sample_type =
               FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

            operation_result.result =
               FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR;

            operation_result.requested_count =
               sample_count;

            operation_result.rejected_count =
               sample_count;

            operation_result.registry_count =
               m_count;

            operation_result.operation_time =
               FTSAnalyticsSafeCurrentTime();

            operation_result.elapsed_microseconds =
               RecordLatency(
                  start_microseconds);

            operation_result.valid =
               true;

            operation_result.error_message =
               error_message;

            m_statistics.failed_batches++;
            m_statistics.samples_rejected +=
               (ulong)sample_count;
            m_statistics.allocation_failures++;
            m_statistics.latest_failure_time =
               operation_result.operation_time;
            m_statistics.last_error =
               error_message;

            return(false);
           }

         for(int index = 0;
             index < candidate_count;
             index++)
            m_samples[index] =
               candidate[index];
        }

      m_count =
         candidate_count;

      for(int index = 0;
          index < sample_count;
          index++)
         UpdateLatestTimes(
            samples[index]);

      ArrayFree(
         candidate);

      operation_result.operation_id =
         operation_id;

      operation_result.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_TRADE;

      operation_result.result =
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED;

      operation_result.requested_count =
         sample_count;

      operation_result.accepted_count =
         sample_count;

      operation_result.registry_count =
         m_count;

      operation_result.operation_time =
         FTSAnalyticsSafeCurrentTime();

      operation_result.elapsed_microseconds =
         RecordLatency(
            start_microseconds);

      operation_result.completed =
         true;

      operation_result.atomic =
         true;

      operation_result.valid =
         true;

      operation_result.message =
         "Analytics trade batch accepted atomically.";

      m_statistics.successful_batches++;
      m_statistics.samples_accepted +=
         (ulong)sample_count;

      if((ulong)m_count >
         m_statistics.peak_sample_count)
         m_statistics.peak_sample_count =
            (ulong)m_count;

      m_statistics.latest_operation_time =
         operation_result.operation_time;

      m_statistics.last_error =
         "";

      return(true);
     }

   bool CopySamples(
      SFTSAnalyticsTradeSample &samples[],
      int                      &copied_count,
      string                   &error_message)
     {
      ArrayFree(
         samples);

      copied_count =
         0;

      error_message =
         "";

      m_statistics.copy_requests++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Trade Sample Registry is not initialized.";

         m_statistics.failed_copies++;

         return(false);
        }

      if(m_count == 0)
        {
         m_statistics.successful_copies++;

         return(true);
        }

      if(ArrayResize(
            samples,
            m_count) !=
         m_count)
        {
         error_message =
            "Unable to allocate Analytics trade-sample copy.";

         m_statistics.failed_copies++;
         m_statistics.allocation_failures++;

         return(false);
        }

      for(int index = 0;
          index < m_count;
          index++)
         samples[index] =
            m_samples[index];

      copied_count =
         m_count;

      m_statistics.successful_copies++;

      return(true);
     }

   bool GetSampleById(
      const ulong                sample_id,
      SFTSAnalyticsTradeSample  &sample,
      string                    &error_message)
     {
      sample.Reset();

      error_message =
         "";

      m_statistics.lookup_requests++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Trade Sample Registry is not initialized.";

         m_statistics.failed_lookups++;

         return(false);
        }

      const int index =
         FindSampleIndex(
            sample_id);

      if(index < 0)
        {
         error_message =
            "Analytics trade sample ID was not found.";

         m_statistics.failed_lookups++;

         return(false);
        }

      sample =
         m_samples[index];

      m_statistics.successful_lookups++;

      return(true);
     }

   bool GetLatestSample(
      SFTSAnalyticsTradeSample &sample,
      string                   &error_message)
     {
      sample.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_count == 0)
        {
         error_message =
            "Latest Analytics trade sample is unavailable.";

         return(false);
        }

      sample =
         m_samples[m_count-1];

      return(true);
     }

   bool GetStatistics(
      SFTSAnalyticsSampleRegistryStatistics &statistics,
      string                                &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Trade Sample Registry is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateAnalyticsSampleRegistryStatistics(
            statistics,
            error_message));
     }

   int Count()
     {
      return(m_count);
     }

   bool HasSamples()
     {
      return(
         m_initialized &&
         m_count > 0);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   void Clear()
     {
      ArrayFree(
         m_samples);

      m_count =
         0;

      m_statistics.clear_operations++;

      m_statistics.first_sample_time =
         0;

      m_statistics.latest_sample_time =
         0;
     }

   void Shutdown()
     {
      Clear();

      m_capacity =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         false;

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_TRADE;
     }
  };

//+------------------------------------------------------------------+
//| Equity sample registry.                                          |
//+------------------------------------------------------------------+
class CFTSAnalyticsEquitySampleRegistry
  {
private:
   SFTSAnalyticsEquitySample             m_samples[];
   SFTSAnalyticsSampleRegistryStatistics m_statistics;

   int                                   m_capacity;
   int                                   m_count;

   ulong                                 m_next_operation_id;

   bool                                  m_initialized;

   int FindSampleIndex(
      const ulong sample_id)
     {
      for(int index = 0;
          index < m_count;
          index++)
        {
         if(m_samples[index].sample_id ==
            sample_id)
            return(index);
        }

      return(-1);
     }

   int ResolveInsertionIndex(
      SFTSAnalyticsEquitySample &samples[],
      const int                  count,
      const datetime             sample_time,
      const ulong                sample_id)
     {
      for(int index = 0;
          index < count;
          index++)
        {
         if(sample_time <
            samples[index].sample_time)
            return(index);

         if(sample_time ==
               samples[index].sample_time &&
            sample_id <
               samples[index].sample_id)
            return(index);
        }

      return(count);
     }

   bool InsertIntoArray(
      SFTSAnalyticsEquitySample &samples[],
      int                       &count,
      SFTSAnalyticsEquitySample &sample,
      string                    &error_message)
     {
      error_message =
         "";

      const int insertion_index =
         ResolveInsertionIndex(
            samples,
            count,
            sample.sample_time,
            sample.sample_id);

      const int new_count =
         count+
         1;

      if(ArrayResize(
            samples,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand Analytics equity-sample storage.";

         return(false);
        }

      for(int index = new_count-1;
          index > insertion_index;
          index--)
         samples[index] =
            samples[index-1];

      samples[insertion_index] =
         sample;

      count =
         new_count;

      return(true);
     }

   void UpdateTimes(
      SFTSAnalyticsEquitySample &sample)
     {
      if(m_statistics.first_sample_time <= 0 ||
         sample.sample_time <
            m_statistics.first_sample_time)
         m_statistics.first_sample_time =
            sample.sample_time;

      if(sample.sample_time >
         m_statistics.latest_sample_time)
         m_statistics.latest_sample_time =
            sample.sample_time;
     }

public:
   CFTSAnalyticsEquitySampleRegistry()
     {
      ArrayFree(m_samples);

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

      m_capacity =
         0;

      m_count =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         false;
     }

   bool Initialize(
      const int capacity,
      string   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Analytics Equity Sample Registry is already initialized.";

         return(false);
        }

      if(capacity <
            FTS_ANALYTICS_MIN_SAMPLE_CAPACITY ||
         capacity >
            FTS_ANALYTICS_MAX_EQUITY_SAMPLES)
        {
         error_message =
            "Analytics equity registry capacity is invalid.";

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Analytics equity registry initialization time.";

         return(false);
        }

      ArrayFree(m_samples);

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

      m_statistics.initialization_time =
         current_time;

      m_capacity =
         capacity;

      m_count =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   bool AddSample(
      SFTSAnalyticsEquitySample            &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.add_attempts++;
      m_statistics.samples_received++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Equity Sample Registry is not initialized.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;

         return(false);
        }

      const ulong operation_id =
         m_next_operation_id++;

      string validation_error =
         "";

      if(!FTSValidateAnalyticsEquitySample(
            sample,
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.validation_rejections++;
         m_statistics.latest_failure_time =
            FTSAnalyticsSafeCurrentTime();
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(FindSampleIndex(
            sample.sample_id) >= 0)
        {
         error_message =
            "Duplicate Analytics equity sample ID.";

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.duplicate_sample_id_rejections++;
         m_statistics.latest_failure_time =
            FTSAnalyticsSafeCurrentTime();
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_count >= m_capacity)
        {
         error_message =
            "Analytics equity sample capacity reached.";

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.capacity_rejections++;
         m_statistics.latest_failure_time =
            FTSAnalyticsSafeCurrentTime();
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(!InsertIntoArray(
            m_samples,
            m_count,
            sample,
            error_message))
        {
         operation_result.operation_id =
            operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.allocation_failures++;
         m_statistics.latest_failure_time =
            operation_result.operation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      UpdateTimes(
         sample);

      operation_result.operation_id =
         operation_id;

      operation_result.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

      operation_result.result =
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED;

      operation_result.requested_count =
         1;

      operation_result.accepted_count =
         1;

      operation_result.registry_count =
         m_count;

      operation_result.operation_time =
         FTSAnalyticsSafeCurrentTime();

      operation_result.completed =
         true;

      operation_result.atomic =
         true;

      operation_result.valid =
         true;

      operation_result.message =
         "Analytics equity sample accepted.";

      m_statistics.successful_adds++;
      m_statistics.samples_accepted++;

      if((ulong)m_count >
         m_statistics.peak_sample_count)
         m_statistics.peak_sample_count =
            (ulong)m_count;

      m_statistics.latest_operation_time =
         operation_result.operation_time;

      m_statistics.last_error =
         "";

      return(true);
     }

   bool AddSamples(
      SFTSAnalyticsEquitySample            &samples[],
      const int                             sample_count,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.batch_attempts++;
      m_statistics.samples_received +=
         (ulong)MathMax(
            0,
            sample_count);

      if(!m_initialized)
        {
         error_message =
            "Analytics Equity Sample Registry is not initialized.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED;

         operation_result.requested_count =
            sample_count;

         operation_result.rejected_count =
            sample_count;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_batches++;

         return(false);
        }

      if(sample_count < 0 ||
         sample_count >
            ArraySize(samples))
        {
         error_message =
            "Analytics equity batch count is invalid.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT;

         operation_result.requested_count =
            (int)MathMax(0,sample_count);

         operation_result.rejected_count =
            (int)MathMax(0,sample_count);

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_batches++;

         return(false);
        }

      if(sample_count == 0)
        {
         operation_result.operation_id =
            m_next_operation_id++;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED_EMPTY;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.registry_count =
            m_count;

         operation_result.completed =
            true;

         operation_result.atomic =
            true;

         operation_result.valid =
            true;

         operation_result.message =
            "Empty Analytics equity batch accepted.";

         m_statistics.successful_batches++;

         return(true);
        }

      if(m_count+sample_count >
         m_capacity)
        {
         error_message =
            "Analytics equity batch exceeds capacity.";

         m_statistics.failed_batches++;
         m_statistics.samples_rejected +=
            (ulong)sample_count;
         m_statistics.capacity_rejections++;

         return(false);
        }

      for(int first = 0;
          first < sample_count;
          first++)
        {
         string validation_error =
            "";

         if(!FTSValidateAnalyticsEquitySample(
               samples[first],
               validation_error))
           {
            error_message =
               validation_error;

            m_statistics.failed_batches++;
            m_statistics.samples_rejected +=
               (ulong)sample_count;
            m_statistics.validation_rejections++;

            return(false);
           }

         if(FindSampleIndex(
               samples[first].sample_id) >= 0)
           {
            error_message =
               "Analytics equity batch contains an existing sample ID.";

            m_statistics.failed_batches++;
            m_statistics.samples_rejected +=
               (ulong)sample_count;
            m_statistics.duplicate_sample_id_rejections++;

            return(false);
           }

         for(int second = first+1;
             second < sample_count;
             second++)
           {
            if(samples[first].sample_id ==
               samples[second].sample_id)
              {
               error_message =
                  "Analytics equity batch contains duplicate sample IDs.";

               m_statistics.failed_batches++;
               m_statistics.samples_rejected +=
                  (ulong)sample_count;
               m_statistics.duplicate_sample_id_rejections++;

               return(false);
              }
           }
        }

      SFTSAnalyticsEquitySample candidate[];
      ArrayFree(candidate);

      int candidate_count =
         m_count;

      if(candidate_count > 0)
        {
         if(ArrayResize(
               candidate,
               candidate_count) !=
            candidate_count)
           {
            error_message =
               "Unable to allocate Analytics equity batch candidate.";

            operation_result.operation_id =
               m_next_operation_id++;

            operation_result.sample_type =
               FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

            operation_result.result =
               FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR;

            operation_result.requested_count =
               sample_count;

            operation_result.rejected_count =
               sample_count;

            operation_result.registry_count =
               m_count;

            operation_result.operation_time =
               FTSAnalyticsSafeCurrentTime();

            operation_result.valid =
               true;

            operation_result.error_message =
               error_message;

            m_statistics.failed_batches++;
            m_statistics.samples_rejected +=
               (ulong)sample_count;
            m_statistics.allocation_failures++;

            return(false);
           }

         for(int index = 0;
             index < candidate_count;
             index++)
            candidate[index] =
               m_samples[index];
        }

      for(int index = 0;
          index < sample_count;
          index++)
        {
         if(!InsertIntoArray(
               candidate,
               candidate_count,
               samples[index],
               error_message))
           {
            ArrayFree(candidate);

            operation_result.operation_id =
               m_next_operation_id++;

            operation_result.sample_type =
               FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

            operation_result.result =
               FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR;

            operation_result.requested_count =
               sample_count;

            operation_result.rejected_count =
               sample_count;

            operation_result.registry_count =
               m_count;

            operation_result.operation_time =
               FTSAnalyticsSafeCurrentTime();

            operation_result.valid =
               true;

            operation_result.error_message =
               error_message;

            m_statistics.failed_batches++;
            m_statistics.samples_rejected +=
               (ulong)sample_count;
            m_statistics.allocation_failures++;

            return(false);
           }
        }

      ArrayFree(m_samples);

      if(ArrayResize(
            m_samples,
            candidate_count) !=
         candidate_count)
        {
         ArrayFree(candidate);

         error_message =
            "Unable to commit Analytics equity batch.";

         operation_result.operation_id =
            m_next_operation_id++;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR;

         operation_result.requested_count =
            sample_count;

         operation_result.rejected_count =
            sample_count;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_batches++;
         m_statistics.samples_rejected +=
            (ulong)sample_count;
         m_statistics.allocation_failures++;

         return(false);
        }

      for(int index = 0;
          index < candidate_count;
          index++)
         m_samples[index] =
            candidate[index];

      m_count =
         candidate_count;

      for(int index = 0;
          index < sample_count;
          index++)
         UpdateTimes(
            samples[index]);

      ArrayFree(candidate);

      operation_result.operation_id =
         m_next_operation_id++;

      operation_result.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;

      operation_result.result =
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED;

      operation_result.requested_count =
         sample_count;

      operation_result.accepted_count =
         sample_count;

      operation_result.registry_count =
         m_count;

      operation_result.operation_time =
         FTSAnalyticsSafeCurrentTime();

      operation_result.completed =
         true;

      operation_result.atomic =
         true;

      operation_result.valid =
         true;

      operation_result.message =
         "Analytics equity batch accepted atomically.";

      m_statistics.successful_batches++;
      m_statistics.samples_accepted +=
         (ulong)sample_count;

      if((ulong)m_count >
         m_statistics.peak_sample_count)
         m_statistics.peak_sample_count =
            (ulong)m_count;

      return(true);
     }

   bool CopySamples(
      SFTSAnalyticsEquitySample &samples[],
      int                       &copied_count,
      string                    &error_message)
     {
      ArrayFree(samples);

      copied_count =
         0;

      error_message =
         "";

      m_statistics.copy_requests++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Equity Sample Registry is not initialized.";

         m_statistics.failed_copies++;

         return(false);
        }

      if(m_count == 0)
        {
         m_statistics.successful_copies++;

         return(true);
        }

      if(ArrayResize(
            samples,
            m_count) !=
         m_count)
        {
         error_message =
            "Unable to allocate Analytics equity-sample copy.";

         m_statistics.failed_copies++;
         m_statistics.allocation_failures++;

         return(false);
        }

      for(int index = 0;
          index < m_count;
          index++)
         samples[index] =
            m_samples[index];

      copied_count =
         m_count;

      m_statistics.successful_copies++;

      return(true);
     }

   bool GetSampleById(
      const ulong                 sample_id,
      SFTSAnalyticsEquitySample  &sample,
      string                     &error_message)
     {
      sample.Reset();

      error_message =
         "";

      m_statistics.lookup_requests++;

      const int index =
         FindSampleIndex(
            sample_id);

      if(!m_initialized ||
         index < 0)
        {
         error_message =
            "Analytics equity sample ID was not found.";

         m_statistics.failed_lookups++;

         return(false);
        }

      sample =
         m_samples[index];

      m_statistics.successful_lookups++;

      return(true);
     }

   bool GetLatestSample(
      SFTSAnalyticsEquitySample &sample,
      string                    &error_message)
     {
      sample.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_count == 0)
        {
         error_message =
            "Latest Analytics equity sample is unavailable.";

         return(false);
        }

      sample =
         m_samples[m_count-1];

      return(true);
     }

   bool GetStatistics(
      SFTSAnalyticsSampleRegistryStatistics &statistics,
      string                                &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Equity Sample Registry is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateAnalyticsSampleRegistryStatistics(
            statistics,
            error_message));
     }

   int Count()
     {
      return(m_count);
     }

   bool HasSamples()
     {
      return(
         m_initialized &&
         m_count > 0);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   void Clear()
     {
      ArrayFree(m_samples);

      m_count =
         0;

      m_statistics.clear_operations++;
      m_statistics.first_sample_time =
         0;
      m_statistics.latest_sample_time =
         0;
     }

   void Shutdown()
     {
      Clear();

      m_capacity =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         false;

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_EQUITY;
     }
  };

//+------------------------------------------------------------------+
//| Execution sample registry.                                       |
//+------------------------------------------------------------------+
class CFTSAnalyticsExecutionSampleRegistry
  {
private:
   SFTSAnalyticsExecutionSample          m_samples[];
   SFTSAnalyticsSampleRegistryStatistics m_statistics;

   int                                   m_capacity;
   int                                   m_count;

   ulong                                 m_next_operation_id;

   bool                                  m_initialized;

   int FindSampleIndex(
      const ulong sample_id)
     {
      for(int index = 0;
          index < m_count;
          index++)
        {
         if(m_samples[index].sample_id ==
            sample_id)
            return(index);
        }

      return(-1);
     }

   bool SourceIdentityExists(
      SFTSAnalyticsExecutionSample &sample)
     {
      for(int index = 0;
          index < m_count;
          index++)
        {
         if(m_samples[index].request_id ==
            sample.request_id)
            return(true);
        }

      return(false);
     }

   bool InsertChronologically(
      SFTSAnalyticsExecutionSample &sample,
      string                       &error_message)
     {
      error_message =
         "";

      int insertion_index =
         m_count;

      for(int index = 0;
          index < m_count;
          index++)
        {
         if(sample.sample_time <
               m_samples[index].sample_time ||
            (sample.sample_time ==
                m_samples[index].sample_time &&
             sample.sample_id <
                m_samples[index].sample_id))
           {
            insertion_index =
               index;

            break;
           }
        }

      const int new_count =
         m_count+
         1;

      if(ArrayResize(
            m_samples,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand Analytics execution storage.";

         return(false);
        }

      for(int index = new_count-1;
          index > insertion_index;
          index--)
         m_samples[index] =
            m_samples[index-1];

      m_samples[insertion_index] =
         sample;

      m_count =
         new_count;

      return(true);
     }

public:
   CFTSAnalyticsExecutionSampleRegistry()
     {
      ArrayFree(m_samples);

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION;

      m_capacity =
         0;

      m_count =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         false;
     }

   bool Initialize(
      const int capacity,
      string   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Analytics Execution Sample Registry is already initialized.";

         return(false);
        }

      if(capacity <
            FTS_ANALYTICS_MIN_SAMPLE_CAPACITY ||
         capacity >
            FTS_ANALYTICS_MAX_EXECUTION_SAMPLES)
        {
         error_message =
            "Analytics execution registry capacity is invalid.";

         return(false);
        }

      ArrayFree(m_samples);

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION;

      m_statistics.initialization_time =
         FTSAnalyticsSafeCurrentTime();

      m_capacity =
         capacity;

      m_count =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   bool AddSample(
      SFTSAnalyticsExecutionSample         &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.add_attempts++;
      m_statistics.samples_received++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Execution Sample Registry is not initialized.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateAnalyticsExecutionSample(
            sample,
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.validation_rejections++;

         return(false);
        }

      if(FindSampleIndex(
            sample.sample_id) >= 0)
        {
         error_message =
            "Duplicate Analytics execution sample ID.";

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.duplicate_sample_id_rejections++;

         return(false);
        }

      if(SourceIdentityExists(
            sample))
        {
         error_message =
            "Duplicate Analytics execution request identity.";

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.duplicate_source_identity_rejections++;

         return(false);
        }

      if(m_count >= m_capacity)
        {
         error_message =
            "Analytics execution sample capacity reached.";

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.capacity_rejections++;

         return(false);
        }

      if(!InsertChronologically(
            sample,
            error_message))
        {
         operation_result.operation_id =
            m_next_operation_id++;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.allocation_failures++;

         return(false);
        }

      operation_result.operation_id =
         m_next_operation_id++;

      operation_result.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION;

      operation_result.result =
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED;

      operation_result.requested_count =
         1;

      operation_result.accepted_count =
         1;

      operation_result.registry_count =
         m_count;

      operation_result.operation_time =
         FTSAnalyticsSafeCurrentTime();

      operation_result.completed =
         true;

      operation_result.atomic =
         true;

      operation_result.valid =
         true;

      operation_result.message =
         "Analytics execution sample accepted.";

      m_statistics.successful_adds++;
      m_statistics.samples_accepted++;

      if(m_statistics.first_sample_time <= 0 ||
         sample.sample_time <
            m_statistics.first_sample_time)
         m_statistics.first_sample_time =
            sample.sample_time;

      if(sample.sample_time >
         m_statistics.latest_sample_time)
         m_statistics.latest_sample_time =
            sample.sample_time;

      if((ulong)m_count >
         m_statistics.peak_sample_count)
         m_statistics.peak_sample_count =
            (ulong)m_count;

      return(true);
     }

   bool AddSamples(
      SFTSAnalyticsExecutionSample         &samples[],
      const int                             sample_count,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.batch_attempts++;

      if(sample_count < 0 ||
         sample_count >
            ArraySize(samples))
        {
         error_message =
            "Analytics execution batch count is invalid.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT;

         operation_result.requested_count =
            (int)MathMax(0,sample_count);

         operation_result.rejected_count =
            (int)MathMax(0,sample_count);

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_batches++;

         return(false);
        }

      for(int index = 0;
          index < sample_count;
          index++)
        {
         SFTSAnalyticsRegistryOperationResult single_result;
         single_result.Reset();

         string single_error =
            "";

         if(!AddSample(
               samples[index],
               single_result,
               single_error))
           {
            error_message =
               "Analytics execution batch failed. Use single insertion only until atomic execution batch storage is introduced.";

            m_statistics.failed_batches++;

            return(false);
           }
        }

      operation_result.operation_id =
         m_next_operation_id++;

      operation_result.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION;

      operation_result.result =
         sample_count == 0 ?
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED_EMPTY :
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED;

      operation_result.requested_count =
         sample_count;

      operation_result.accepted_count =
         sample_count;

      operation_result.registry_count =
         m_count;

      operation_result.operation_time =
         FTSAnalyticsSafeCurrentTime();

      operation_result.completed =
         true;

      operation_result.atomic =
         false;

      operation_result.valid =
         true;

      operation_result.message =
         "Analytics execution samples accepted.";

      m_statistics.successful_batches++;

      return(true);
     }

   bool CopySamples(
      SFTSAnalyticsExecutionSample &samples[],
      int                          &copied_count,
      string                       &error_message)
     {
      ArrayFree(samples);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Execution Sample Registry is not initialized.";

         return(false);
        }

      if(ArrayResize(
            samples,
            m_count) !=
         m_count)
        {
         error_message =
            "Unable to allocate Analytics execution-sample copy.";

         return(false);
        }

      for(int index = 0;
          index < m_count;
          index++)
         samples[index] =
            m_samples[index];

      copied_count =
         m_count;

      return(true);
     }

   bool GetSampleById(
      const ulong                    sample_id,
      SFTSAnalyticsExecutionSample  &sample,
      string                        &error_message)
     {
      sample.Reset();

      error_message =
         "";

      const int index =
         FindSampleIndex(
            sample_id);

      if(!m_initialized ||
         index < 0)
        {
         error_message =
            "Analytics execution sample ID was not found.";

         return(false);
        }

      sample =
         m_samples[index];

      return(true);
     }

   bool GetLatestSample(
      SFTSAnalyticsExecutionSample &sample,
      string                       &error_message)
     {
      sample.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_count == 0)
        {
         error_message =
            "Latest Analytics execution sample is unavailable.";

         return(false);
        }

      sample =
         m_samples[m_count-1];

      return(true);
     }

   bool GetStatistics(
      SFTSAnalyticsSampleRegistryStatistics &statistics,
      string                                &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Execution Sample Registry is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateAnalyticsSampleRegistryStatistics(
            statistics,
            error_message));
     }

   int Count()
     {
      return(m_count);
     }

   bool HasSamples()
     {
      return(
         m_initialized &&
         m_count > 0);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   void Clear()
     {
      ArrayFree(m_samples);

      m_count =
         0;

      m_statistics.clear_operations++;
      m_statistics.first_sample_time =
         0;
      m_statistics.latest_sample_time =
         0;
     }

   void Shutdown()
     {
      Clear();

      m_capacity =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         false;

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION;
     }
  };

//+------------------------------------------------------------------+
//| Risk sample registry.                                            |
//+------------------------------------------------------------------+
class CFTSAnalyticsRiskSampleRegistry
  {
private:
   SFTSAnalyticsRiskSample               m_samples[];
   SFTSAnalyticsSampleRegistryStatistics m_statistics;

   int                                   m_capacity;
   int                                   m_count;

   ulong                                 m_next_operation_id;

   bool                                  m_initialized;

   int FindSampleIndex(
      const ulong sample_id)
     {
      for(int index = 0;
          index < m_count;
          index++)
        {
         if(m_samples[index].sample_id ==
            sample_id)
            return(index);
        }

      return(-1);
     }

public:
   CFTSAnalyticsRiskSampleRegistry()
     {
      ArrayFree(m_samples);

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_RISK;

      m_capacity =
         0;

      m_count =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         false;
     }

   bool Initialize(
      const int capacity,
      string   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Analytics Risk Sample Registry is already initialized.";

         return(false);
        }

      if(capacity <
            FTS_ANALYTICS_MIN_SAMPLE_CAPACITY ||
         capacity >
            FTS_ANALYTICS_MAX_RISK_SAMPLES)
        {
         error_message =
            "Analytics risk registry capacity is invalid.";

         return(false);
        }

      ArrayFree(m_samples);

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_RISK;

      m_statistics.initialization_time =
         FTSAnalyticsSafeCurrentTime();

      m_capacity =
         capacity;

      m_count =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   bool AddSample(
      SFTSAnalyticsRiskSample              &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.add_attempts++;
      m_statistics.samples_received++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Risk Sample Registry is not initialized.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_RISK;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateAnalyticsRiskSample(
            sample,
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.validation_rejections++;

         return(false);
        }

      if(FindSampleIndex(
            sample.sample_id) >= 0)
        {
         error_message =
            "Duplicate Analytics risk sample ID.";

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.duplicate_sample_id_rejections++;

         return(false);
        }

      if(m_count >= m_capacity)
        {
         error_message =
            "Analytics risk sample capacity reached.";

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.capacity_rejections++;

         return(false);
        }

      int insertion_index =
         m_count;

      for(int index = 0;
          index < m_count;
          index++)
        {
         if(sample.sample_time <
               m_samples[index].sample_time ||
            (sample.sample_time ==
                m_samples[index].sample_time &&
             sample.sample_id <
                m_samples[index].sample_id))
           {
            insertion_index =
               index;

            break;
           }
        }

      const int new_count =
         m_count+
         1;

      if(ArrayResize(
            m_samples,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand Analytics risk-sample storage.";

         operation_result.operation_id =
            m_next_operation_id++;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_RISK;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.allocation_failures++;

         return(false);
        }

      for(int index = new_count-1;
          index > insertion_index;
          index--)
         m_samples[index] =
            m_samples[index-1];

      m_samples[insertion_index] =
         sample;

      m_count =
         new_count;

      operation_result.operation_id =
         m_next_operation_id++;

      operation_result.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_RISK;

      operation_result.result =
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED;

      operation_result.requested_count =
         1;

      operation_result.accepted_count =
         1;

      operation_result.registry_count =
         m_count;

      operation_result.operation_time =
         FTSAnalyticsSafeCurrentTime();

      operation_result.completed =
         true;

      operation_result.atomic =
         true;

      operation_result.valid =
         true;

      operation_result.message =
         "Analytics risk sample accepted.";

      m_statistics.successful_adds++;
      m_statistics.samples_accepted++;

      if(m_statistics.first_sample_time <= 0 ||
         sample.sample_time <
            m_statistics.first_sample_time)
         m_statistics.first_sample_time =
            sample.sample_time;

      if(sample.sample_time >
         m_statistics.latest_sample_time)
         m_statistics.latest_sample_time =
            sample.sample_time;

      if((ulong)m_count >
         m_statistics.peak_sample_count)
         m_statistics.peak_sample_count =
            (ulong)m_count;

      return(true);
     }

   bool AddSamples(
      SFTSAnalyticsRiskSample              &samples[],
      const int                             sample_count,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.batch_attempts++;

      if(sample_count < 0 ||
         sample_count >
            ArraySize(samples))
        {
         error_message =
            "Analytics risk batch count is invalid.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_RISK;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT;

         operation_result.requested_count =
            (int)MathMax(0,sample_count);

         operation_result.rejected_count =
            (int)MathMax(0,sample_count);

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_batches++;

         return(false);
        }

      for(int index = 0;
          index < sample_count;
          index++)
        {
         SFTSAnalyticsRegistryOperationResult single_result;
         single_result.Reset();

         string single_error =
            "";

         if(!AddSample(
               samples[index],
               single_result,
               single_error))
           {
            error_message =
               single_error;

            m_statistics.failed_batches++;

            return(false);
           }
        }

      operation_result.operation_id =
         m_next_operation_id++;

      operation_result.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_RISK;

      operation_result.result =
         sample_count == 0 ?
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED_EMPTY :
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED;

      operation_result.requested_count =
         sample_count;

      operation_result.accepted_count =
         sample_count;

      operation_result.registry_count =
         m_count;

      operation_result.operation_time =
         FTSAnalyticsSafeCurrentTime();

      operation_result.completed =
         true;

      operation_result.atomic =
         false;

      operation_result.valid =
         true;

      m_statistics.successful_batches++;

      return(true);
     }

   bool CopySamples(
      SFTSAnalyticsRiskSample &samples[],
      int                     &copied_count,
      string                  &error_message)
     {
      ArrayFree(samples);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Risk Sample Registry is not initialized.";

         return(false);
        }

      if(ArrayResize(
            samples,
            m_count) !=
         m_count)
        {
         error_message =
            "Unable to allocate Analytics risk-sample copy.";

         return(false);
        }

      for(int index = 0;
          index < m_count;
          index++)
         samples[index] =
            m_samples[index];

      copied_count =
         m_count;

      return(true);
     }

   bool GetSampleById(
      const ulong               sample_id,
      SFTSAnalyticsRiskSample  &sample,
      string                   &error_message)
     {
      sample.Reset();

      error_message =
         "";

      const int index =
         FindSampleIndex(
            sample_id);

      if(!m_initialized ||
         index < 0)
        {
         error_message =
            "Analytics risk sample ID was not found.";

         return(false);
        }

      sample =
         m_samples[index];

      return(true);
     }

   bool GetLatestSample(
      SFTSAnalyticsRiskSample &sample,
      string                  &error_message)
     {
      sample.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_count == 0)
        {
         error_message =
            "Latest Analytics risk sample is unavailable.";

         return(false);
        }

      sample =
         m_samples[m_count-1];

      return(true);
     }

   bool GetStatistics(
      SFTSAnalyticsSampleRegistryStatistics &statistics,
      string                                &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Risk Sample Registry is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateAnalyticsSampleRegistryStatistics(
            statistics,
            error_message));
     }

   int Count()
     {
      return(m_count);
     }

   bool HasSamples()
     {
      return(
         m_initialized &&
         m_count > 0);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   void Clear()
     {
      ArrayFree(m_samples);

      m_count =
         0;

      m_statistics.clear_operations++;
      m_statistics.first_sample_time =
         0;
      m_statistics.latest_sample_time =
         0;
     }

   void Shutdown()
     {
      Clear();

      m_capacity =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         false;

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_RISK;
     }
  };

//+------------------------------------------------------------------+
//| Recovery sample registry.                                        |
//+------------------------------------------------------------------+
class CFTSAnalyticsRecoverySampleRegistry
  {
private:
   SFTSAnalyticsRecoverySample           m_samples[];
   SFTSAnalyticsSampleRegistryStatistics m_statistics;

   int                                   m_capacity;
   int                                   m_count;

   ulong                                 m_next_operation_id;

   bool                                  m_initialized;

   int FindSampleIndex(
      const ulong sample_id)
     {
      for(int index = 0;
          index < m_count;
          index++)
        {
         if(m_samples[index].sample_id ==
            sample_id)
            return(index);
        }

      return(-1);
     }

   bool RunIdentityExists(
      const ulong recovery_run_id)
     {
      for(int index = 0;
          index < m_count;
          index++)
        {
         if(m_samples[index].recovery_run_id ==
            recovery_run_id)
            return(true);
        }

      return(false);
     }

public:
   CFTSAnalyticsRecoverySampleRegistry()
     {
      ArrayFree(m_samples);

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY;

      m_capacity =
         0;

      m_count =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         false;
     }

   bool Initialize(
      const int capacity,
      string   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Analytics Recovery Sample Registry is already initialized.";

         return(false);
        }

      if(capacity <
            FTS_ANALYTICS_MIN_SAMPLE_CAPACITY ||
         capacity >
            FTS_ANALYTICS_MAX_RECOVERY_SAMPLES)
        {
         error_message =
            "Analytics Recovery registry capacity is invalid.";

         return(false);
        }

      ArrayFree(m_samples);

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY;

      m_statistics.initialization_time =
         FTSAnalyticsSafeCurrentTime();

      m_capacity =
         capacity;

      m_count =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   bool AddSample(
      SFTSAnalyticsRecoverySample          &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.add_attempts++;
      m_statistics.samples_received++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Recovery Sample Registry is not initialized.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_NOT_INITIALIZED;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateAnalyticsRecoverySample(
            sample,
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.validation_rejections++;

         return(false);
        }

      if(FindSampleIndex(
            sample.sample_id) >= 0)
        {
         error_message =
            "Duplicate Analytics Recovery sample ID.";

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.duplicate_sample_id_rejections++;

         return(false);
        }

      if(RunIdentityExists(
            sample.recovery_run_id))
        {
         error_message =
            "Duplicate Analytics Recovery run identity.";

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.duplicate_source_identity_rejections++;

         return(false);
        }

      if(m_count >= m_capacity)
        {
         error_message =
            "Analytics Recovery sample capacity reached.";

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.capacity_rejections++;

         return(false);
        }

      int insertion_index =
         m_count;

      for(int index = 0;
          index < m_count;
          index++)
        {
         if(sample.sample_time <
               m_samples[index].sample_time ||
            (sample.sample_time ==
                m_samples[index].sample_time &&
             sample.sample_id <
                m_samples[index].sample_id))
           {
            insertion_index =
               index;

            break;
           }
        }

      const int new_count =
         m_count+
         1;

      if(ArrayResize(
            m_samples,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand Analytics Recovery-sample storage.";

         operation_result.operation_id =
            m_next_operation_id++;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INTERNAL_ERROR;

         operation_result.requested_count =
            1;

         operation_result.rejected_count =
            1;

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_adds++;
         m_statistics.samples_rejected++;
         m_statistics.allocation_failures++;

         return(false);
        }

      for(int index = new_count-1;
          index > insertion_index;
          index--)
         m_samples[index] =
            m_samples[index-1];

      m_samples[insertion_index] =
         sample;

      m_count =
         new_count;

      operation_result.operation_id =
         m_next_operation_id++;

      operation_result.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY;

      operation_result.result =
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED;

      operation_result.requested_count =
         1;

      operation_result.accepted_count =
         1;

      operation_result.registry_count =
         m_count;

      operation_result.operation_time =
         FTSAnalyticsSafeCurrentTime();

      operation_result.completed =
         true;

      operation_result.atomic =
         true;

      operation_result.valid =
         true;

      operation_result.message =
         "Analytics Recovery sample accepted.";

      m_statistics.successful_adds++;
      m_statistics.samples_accepted++;

      if(m_statistics.first_sample_time <= 0 ||
         sample.sample_time <
            m_statistics.first_sample_time)
         m_statistics.first_sample_time =
            sample.sample_time;

      if(sample.sample_time >
         m_statistics.latest_sample_time)
         m_statistics.latest_sample_time =
            sample.sample_time;

      if((ulong)m_count >
         m_statistics.peak_sample_count)
         m_statistics.peak_sample_count =
            (ulong)m_count;

      return(true);
     }

   bool AddSamples(
      SFTSAnalyticsRecoverySample          &samples[],
      const int                             sample_count,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.batch_attempts++;

      if(sample_count < 0 ||
         sample_count >
            ArraySize(samples))
        {
         error_message =
            "Analytics Recovery batch count is invalid.";

         operation_result.operation_id =
            (m_next_operation_id == 0) ?
            1 :
            m_next_operation_id;

         operation_result.sample_type =
            FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY;

         operation_result.result =
            FTS_ANALYTICS_REGISTRY_RESULT_INVALID_COUNT;

         operation_result.requested_count =
            (int)MathMax(0,sample_count);

         operation_result.rejected_count =
            (int)MathMax(0,sample_count);

         operation_result.registry_count =
            m_count;

         operation_result.operation_time =
            FTSAnalyticsSafeCurrentTime();

         operation_result.valid =
            true;

         operation_result.error_message =
            error_message;

         m_statistics.failed_batches++;

         return(false);
        }

      for(int index = 0;
          index < sample_count;
          index++)
        {
         SFTSAnalyticsRegistryOperationResult single_result;
         single_result.Reset();

         string single_error =
            "";

         if(!AddSample(
               samples[index],
               single_result,
               single_error))
           {
            error_message =
               single_error;

            m_statistics.failed_batches++;

            return(false);
           }
        }

      operation_result.operation_id =
         m_next_operation_id++;

      operation_result.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY;

      operation_result.result =
         sample_count == 0 ?
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED_EMPTY :
         FTS_ANALYTICS_REGISTRY_RESULT_COMPLETED;

      operation_result.requested_count =
         sample_count;

      operation_result.accepted_count =
         sample_count;

      operation_result.registry_count =
         m_count;

      operation_result.operation_time =
         FTSAnalyticsSafeCurrentTime();

      operation_result.completed =
         true;

      operation_result.atomic =
         false;

      operation_result.valid =
         true;

      m_statistics.successful_batches++;

      return(true);
     }

   bool CopySamples(
      SFTSAnalyticsRecoverySample &samples[],
      int                         &copied_count,
      string                      &error_message)
     {
      ArrayFree(samples);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Recovery Sample Registry is not initialized.";

         return(false);
        }

      if(ArrayResize(
            samples,
            m_count) !=
         m_count)
        {
         error_message =
            "Unable to allocate Analytics Recovery-sample copy.";

         return(false);
        }

      for(int index = 0;
          index < m_count;
          index++)
         samples[index] =
            m_samples[index];

      copied_count =
         m_count;

      return(true);
     }

   bool GetSampleById(
      const ulong                   sample_id,
      SFTSAnalyticsRecoverySample  &sample,
      string                       &error_message)
     {
      sample.Reset();

      error_message =
         "";

      const int index =
         FindSampleIndex(
            sample_id);

      if(!m_initialized ||
         index < 0)
        {
         error_message =
            "Analytics Recovery sample ID was not found.";

         return(false);
        }

      sample =
         m_samples[index];

      return(true);
     }

   bool GetLatestSample(
      SFTSAnalyticsRecoverySample &sample,
      string                      &error_message)
     {
      sample.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_count == 0)
        {
         error_message =
            "Latest Analytics Recovery sample is unavailable.";

         return(false);
        }

      sample =
         m_samples[m_count-1];

      return(true);
     }

   bool GetStatistics(
      SFTSAnalyticsSampleRegistryStatistics &statistics,
      string                                &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Recovery Sample Registry is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateAnalyticsSampleRegistryStatistics(
            statistics,
            error_message));
     }

   int Count()
     {
      return(m_count);
     }

   bool HasSamples()
     {
      return(
         m_initialized &&
         m_count > 0);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   void Clear()
     {
      ArrayFree(m_samples);

      m_count =
         0;

      m_statistics.clear_operations++;
      m_statistics.first_sample_time =
         0;
      m_statistics.latest_sample_time =
         0;
     }

   void Shutdown()
     {
      Clear();

      m_capacity =
         0;

      m_next_operation_id =
         1;

      m_initialized =
         false;

      m_statistics.Reset();

      m_statistics.sample_type =
         FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY;
     }
  };

//+------------------------------------------------------------------+
//| Central Analytics sample collector.                              |
//+------------------------------------------------------------------+
class CFTSAnalyticsSampleCollector
  {
private:
   SFTSAnalyticsConfig                      m_config;

   CFTSAnalyticsTradeSampleRegistry         m_trade_registry;
   CFTSAnalyticsEquitySampleRegistry        m_equity_registry;
   CFTSAnalyticsExecutionSampleRegistry     m_execution_registry;
   CFTSAnalyticsRiskSampleRegistry          m_risk_registry;
   CFTSAnalyticsRecoverySampleRegistry      m_recovery_registry;

   SFTSAnalyticsCollectionStatistics        m_statistics;

   datetime                                 m_initialization_time;

   bool                                     m_initialized;

   void RecordAcceptedSample(
      const ENUM_FTS_ANALYTICS_SAMPLE_TYPE sample_type,
      const int                            received_count,
      const int                            accepted_count)
     {
      m_statistics.total_samples_received +=
         (ulong)received_count;

      m_statistics.total_samples_accepted +=
         (ulong)accepted_count;

      switch(sample_type)
        {
         case FTS_ANALYTICS_SAMPLE_TYPE_TRADE:
            m_statistics.trade_samples_received +=
               (ulong)received_count;

            m_statistics.trade_samples_accepted +=
               (ulong)accepted_count;
            break;

         case FTS_ANALYTICS_SAMPLE_TYPE_EQUITY:
            m_statistics.equity_samples_received +=
               (ulong)received_count;

            m_statistics.equity_samples_accepted +=
               (ulong)accepted_count;
            break;

         case FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION:
            m_statistics.execution_samples_received +=
               (ulong)received_count;

            m_statistics.execution_samples_accepted +=
               (ulong)accepted_count;
            break;

         case FTS_ANALYTICS_SAMPLE_TYPE_RISK:
            m_statistics.risk_samples_received +=
               (ulong)received_count;

            m_statistics.risk_samples_accepted +=
               (ulong)accepted_count;
            break;

         case FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY:
            m_statistics.recovery_samples_received +=
               (ulong)received_count;

            m_statistics.recovery_samples_accepted +=
               (ulong)accepted_count;
            break;

         default:
            break;
        }
     }

   void RecordRejectedSample(
      const ENUM_FTS_ANALYTICS_SAMPLE_TYPE sample_type,
      const int                            rejected_count,
      const string                         error_message)
     {
      m_statistics.total_samples_received +=
         (ulong)rejected_count;

      m_statistics.total_samples_rejected +=
         (ulong)rejected_count;

      switch(sample_type)
        {
         case FTS_ANALYTICS_SAMPLE_TYPE_TRADE:
            m_statistics.trade_samples_received +=
               (ulong)rejected_count;

            m_statistics.trade_samples_rejected +=
               (ulong)rejected_count;
            break;

         case FTS_ANALYTICS_SAMPLE_TYPE_EQUITY:
            m_statistics.equity_samples_received +=
               (ulong)rejected_count;

            m_statistics.equity_samples_rejected +=
               (ulong)rejected_count;
            break;

         case FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION:
            m_statistics.execution_samples_received +=
               (ulong)rejected_count;

            m_statistics.execution_samples_rejected +=
               (ulong)rejected_count;
            break;

         case FTS_ANALYTICS_SAMPLE_TYPE_RISK:
            m_statistics.risk_samples_received +=
               (ulong)rejected_count;

            m_statistics.risk_samples_rejected +=
               (ulong)rejected_count;
            break;

         case FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY:
            m_statistics.recovery_samples_received +=
               (ulong)rejected_count;

            m_statistics.recovery_samples_rejected +=
               (ulong)rejected_count;
            break;

         default:
            break;
        }

      m_statistics.latest_failure_time =
         FTSAnalyticsSafeCurrentTime();

      m_statistics.last_error =
         error_message;
     }

   void UpdateGlobalSampleTimes(
      const datetime sample_time)
     {
      if(sample_time <= 0)
         return;

      if(m_statistics.first_sample_time <= 0 ||
         sample_time <
            m_statistics.first_sample_time)
         m_statistics.first_sample_time =
            sample_time;

      if(sample_time >
         m_statistics.latest_sample_time)
         m_statistics.latest_sample_time =
            sample_time;
     }

public:
   CFTSAnalyticsSampleCollector()
     {
      m_config.SetDefaults();

      m_statistics.Reset();

      m_initialization_time =
         0;

      m_initialized =
         false;
     }

   bool Initialize(
      SFTSAnalyticsConfig &configuration,
      string              &error_message)
     {
      error_message =
         "";

      m_statistics.initialization_attempts++;

      if(m_initialized)
        {
         error_message =
            "Analytics Sample Collector is already initialized.";

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Analytics Sample Collector initialization time.";

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(!m_trade_registry.Initialize(
            configuration.maximum_trade_samples,
            error_message))
         return(false);

      if(!m_equity_registry.Initialize(
            configuration.maximum_equity_samples,
            error_message))
        {
         m_trade_registry.Shutdown();

         return(false);
        }

      if(!m_execution_registry.Initialize(
            configuration.maximum_execution_samples,
            error_message))
        {
         m_equity_registry.Shutdown();
         m_trade_registry.Shutdown();

         return(false);
        }

      if(!m_risk_registry.Initialize(
            configuration.maximum_risk_samples,
            error_message))
        {
         m_execution_registry.Shutdown();
         m_equity_registry.Shutdown();
         m_trade_registry.Shutdown();

         return(false);
        }

      if(!m_recovery_registry.Initialize(
            configuration.maximum_recovery_samples,
            error_message))
        {
         m_risk_registry.Shutdown();
         m_execution_registry.Shutdown();
         m_equity_registry.Shutdown();
         m_trade_registry.Shutdown();

         return(false);
        }

      m_config =
         configuration;

      m_statistics.Reset();

      m_statistics.initialization_attempts =
         1;

      m_statistics.successful_initializations =
         1;

      m_statistics.initialization_time =
         current_time;

      m_initialization_time =
         current_time;

      m_initialized =
         true;

      return(true);
     }

   bool AddTradeSample(
      SFTSAnalyticsTradeSample             &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      if(!m_initialized ||
         !m_config.collect_trade_metrics)
        {
         error_message =
            "Analytics trade collection is unavailable.";

         RecordRejectedSample(
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE,
            1,
            error_message);

         return(false);
        }

      if(!m_trade_registry.AddSample(
            sample,
            operation_result,
            error_message))
        {
         RecordRejectedSample(
            FTS_ANALYTICS_SAMPLE_TYPE_TRADE,
            1,
            error_message);

         return(false);
        }

      RecordAcceptedSample(
         FTS_ANALYTICS_SAMPLE_TYPE_TRADE,
         1,
         1);

      UpdateGlobalSampleTimes(
         sample.sample_time);

      m_statistics.last_error =
         "";

      return(true);
     }

   bool AddEquitySample(
      SFTSAnalyticsEquitySample            &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      if(!m_initialized ||
         !m_config.collect_equity_metrics)
        {
         error_message =
            "Analytics equity collection is unavailable.";

         RecordRejectedSample(
            FTS_ANALYTICS_SAMPLE_TYPE_EQUITY,
            1,
            error_message);

         return(false);
        }

      if(!m_equity_registry.AddSample(
            sample,
            operation_result,
            error_message))
        {
         RecordRejectedSample(
            FTS_ANALYTICS_SAMPLE_TYPE_EQUITY,
            1,
            error_message);

         return(false);
        }

      RecordAcceptedSample(
         FTS_ANALYTICS_SAMPLE_TYPE_EQUITY,
         1,
         1);

      UpdateGlobalSampleTimes(
         sample.sample_time);

      m_statistics.last_error =
         "";

      return(true);
     }

   bool AddExecutionSample(
      SFTSAnalyticsExecutionSample         &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      if(!m_initialized ||
         !m_config.collect_execution_metrics)
        {
         error_message =
            "Analytics execution collection is unavailable.";

         RecordRejectedSample(
            FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION,
            1,
            error_message);

         return(false);
        }

      if(!m_execution_registry.AddSample(
            sample,
            operation_result,
            error_message))
        {
         RecordRejectedSample(
            FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION,
            1,
            error_message);

         return(false);
        }

      RecordAcceptedSample(
         FTS_ANALYTICS_SAMPLE_TYPE_EXECUTION,
         1,
         1);

      UpdateGlobalSampleTimes(
         sample.sample_time);

      m_statistics.last_error =
         "";

      return(true);
     }

   bool AddRiskSample(
      SFTSAnalyticsRiskSample              &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      if(!m_initialized ||
         !m_config.collect_risk_metrics)
        {
         error_message =
            "Analytics risk collection is unavailable.";

         RecordRejectedSample(
            FTS_ANALYTICS_SAMPLE_TYPE_RISK,
            1,
            error_message);

         return(false);
        }

      if(!m_risk_registry.AddSample(
            sample,
            operation_result,
            error_message))
        {
         RecordRejectedSample(
            FTS_ANALYTICS_SAMPLE_TYPE_RISK,
            1,
            error_message);

         return(false);
        }

      RecordAcceptedSample(
         FTS_ANALYTICS_SAMPLE_TYPE_RISK,
         1,
         1);

      UpdateGlobalSampleTimes(
         sample.sample_time);

      m_statistics.last_error =
         "";

      return(true);
     }

   bool AddRecoverySample(
      SFTSAnalyticsRecoverySample          &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      if(!m_initialized ||
         !m_config.collect_recovery_metrics)
        {
         error_message =
            "Analytics Recovery collection is unavailable.";

         RecordRejectedSample(
            FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY,
            1,
            error_message);

         return(false);
        }

      if(!m_recovery_registry.AddSample(
            sample,
            operation_result,
            error_message))
        {
         RecordRejectedSample(
            FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY,
            1,
            error_message);

         return(false);
        }

      RecordAcceptedSample(
         FTS_ANALYTICS_SAMPLE_TYPE_RECOVERY,
         1,
         1);

      UpdateGlobalSampleTimes(
         sample.sample_time);

      m_statistics.last_error =
         "";

      return(true);
     }

   bool CopyTradeSamples(
      SFTSAnalyticsTradeSample &samples[],
      int                      &copied_count,
      string                   &error_message)
     {
      return(
         m_trade_registry.CopySamples(
            samples,
            copied_count,
            error_message));
     }

   bool CopyEquitySamples(
      SFTSAnalyticsEquitySample &samples[],
      int                       &copied_count,
      string                    &error_message)
     {
      return(
         m_equity_registry.CopySamples(
            samples,
            copied_count,
            error_message));
     }

   bool CopyExecutionSamples(
      SFTSAnalyticsExecutionSample &samples[],
      int                          &copied_count,
      string                       &error_message)
     {
      return(
         m_execution_registry.CopySamples(
            samples,
            copied_count,
            error_message));
     }

   bool CopyRiskSamples(
      SFTSAnalyticsRiskSample &samples[],
      int                     &copied_count,
      string                  &error_message)
     {
      return(
         m_risk_registry.CopySamples(
            samples,
            copied_count,
            error_message));
     }

   bool CopyRecoverySamples(
      SFTSAnalyticsRecoverySample &samples[],
      int                         &copied_count,
      string                      &error_message)
     {
      return(
         m_recovery_registry.CopySamples(
            samples,
            copied_count,
            error_message));
     }

   bool GetLatestTradeSample(
      SFTSAnalyticsTradeSample &sample,
      string                   &error_message)
     {
      return(
         m_trade_registry.GetLatestSample(
            sample,
            error_message));
     }

   bool GetLatestEquitySample(
      SFTSAnalyticsEquitySample &sample,
      string                    &error_message)
     {
      return(
         m_equity_registry.GetLatestSample(
            sample,
            error_message));
     }

   bool GetLatestExecutionSample(
      SFTSAnalyticsExecutionSample &sample,
      string                       &error_message)
     {
      return(
         m_execution_registry.GetLatestSample(
            sample,
            error_message));
     }

   bool GetLatestRiskSample(
      SFTSAnalyticsRiskSample &sample,
      string                  &error_message)
     {
      return(
         m_risk_registry.GetLatestSample(
            sample,
            error_message));
     }

   bool GetLatestRecoverySample(
      SFTSAnalyticsRecoverySample &sample,
      string                      &error_message)
     {
      return(
         m_recovery_registry.GetLatestSample(
            sample,
            error_message));
     }

   bool GetHealthState(
      SFTSAnalyticsCollectionHealth &health,
      string                        &error_message)
     {
      health.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Sample Collector is not initialized.";

         return(false);
        }

      health.evaluation_time =
         FTSAnalyticsSafeCurrentTime();

      health.trade_sample_count =
         m_trade_registry.Count();

      health.equity_sample_count =
         m_equity_registry.Count();

      health.execution_sample_count =
         m_execution_registry.Count();

      health.risk_sample_count =
         m_risk_registry.Count();

      health.recovery_sample_count =
         m_recovery_registry.Count();

      health.trade_collection_enabled =
         m_config.collect_trade_metrics;

      health.equity_collection_enabled =
         m_config.collect_equity_metrics;

      health.execution_collection_enabled =
         m_config.collect_execution_metrics;

      health.risk_collection_enabled =
         m_config.collect_risk_metrics;

      health.recovery_collection_enabled =
         m_config.collect_recovery_metrics;

      health.trade_data_available =
         health.trade_sample_count > 0;

      health.equity_data_available =
         health.equity_sample_count > 0;

      health.execution_data_available =
         health.execution_sample_count > 0;

      health.risk_data_available =
         health.risk_sample_count > 0;

      health.recovery_data_available =
         health.recovery_sample_count > 0;

      SFTSAnalyticsTradeSample latest_trade;
      latest_trade.Reset();

      SFTSAnalyticsEquitySample latest_equity;
      latest_equity.Reset();

      SFTSAnalyticsExecutionSample latest_execution;
      latest_execution.Reset();

      SFTSAnalyticsRiskSample latest_risk;
      latest_risk.Reset();

      SFTSAnalyticsRecoverySample latest_recovery;
      latest_recovery.Reset();

      string ignored_error =
         "";

      if(m_trade_registry.GetLatestSample(
            latest_trade,
            ignored_error))
         health.latest_trade_sample_time =
            latest_trade.sample_time;

      ignored_error =
         "";

      if(m_equity_registry.GetLatestSample(
            latest_equity,
            ignored_error))
         health.latest_equity_sample_time =
            latest_equity.sample_time;

      ignored_error =
         "";

      if(m_execution_registry.GetLatestSample(
            latest_execution,
            ignored_error))
         health.latest_execution_sample_time =
            latest_execution.sample_time;

      ignored_error =
         "";

      if(m_risk_registry.GetLatestSample(
            latest_risk,
            ignored_error))
         health.latest_risk_sample_time =
            latest_risk.sample_time;

      ignored_error =
         "";

      if(m_recovery_registry.GetLatestSample(
            latest_recovery,
            ignored_error))
         health.latest_recovery_sample_time =
            latest_recovery.sample_time;

      const int enabled_count =
         (m_config.collect_trade_metrics ? 1 : 0)+
         (m_config.collect_equity_metrics ? 1 : 0)+
         (m_config.collect_execution_metrics ? 1 : 0)+
         (m_config.collect_risk_metrics ? 1 : 0)+
         (m_config.collect_recovery_metrics ? 1 : 0);

      const int available_count =
         (m_config.collect_trade_metrics &&
          health.trade_data_available ? 1 : 0)+
         (m_config.collect_equity_metrics &&
          health.equity_data_available ? 1 : 0)+
         (m_config.collect_execution_metrics &&
          health.execution_data_available ? 1 : 0)+
         (m_config.collect_risk_metrics &&
          health.risk_data_available ? 1 : 0)+
         (m_config.collect_recovery_metrics &&
          health.recovery_data_available ? 1 : 0);

      health.any_data_available =
         available_count > 0;

      health.partial_data =
         available_count > 0 &&
         available_count < enabled_count;

      health.initialized =
         true;

      health.operational =
         true;

      health.valid =
         true;

      if(available_count == 0)
        {
         health.message =
            "Analytics collector is operational with an empty dataset.";
        }
      else
      if(health.partial_data)
        {
         health.message =
            "Analytics collector is operational with partial data.";
        }
      else
        {
         health.message =
            "Analytics collector is operational with all enabled data categories.";
        }

      health.last_error =
         m_statistics.last_error;

      return(
         FTSValidateAnalyticsCollectionHealth(
            health,
            error_message));
     }

   bool GetStatistics(
      SFTSAnalyticsCollectionStatistics &statistics,
      string                            &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Sample Collector is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateAnalyticsCollectionStatistics(
            statistics,
            error_message));
     }

   int TradeSampleCount()
     {
      return(m_trade_registry.Count());
     }

   int EquitySampleCount()
     {
      return(m_equity_registry.Count());
     }

   int ExecutionSampleCount()
     {
      return(m_execution_registry.Count());
     }

   int RiskSampleCount()
     {
      return(m_risk_registry.Count());
     }

   int RecoverySampleCount()
     {
      return(m_recovery_registry.Count());
     }

   bool HasAnySamples()
     {
      return(
         TradeSampleCount() > 0 ||
         EquitySampleCount() > 0 ||
         ExecutionSampleCount() > 0 ||
         RiskSampleCount() > 0 ||
         RecoverySampleCount() > 0);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   void Clear()
     {
      m_trade_registry.Clear();
      m_equity_registry.Clear();
      m_execution_registry.Clear();
      m_risk_registry.Clear();
      m_recovery_registry.Clear();

      m_statistics.clear_operations++;

      m_statistics.first_sample_time =
         0;

      m_statistics.latest_sample_time =
         0;
     }

   void Shutdown()
     {
      m_trade_registry.Shutdown();
      m_equity_registry.Shutdown();
      m_execution_registry.Shutdown();
      m_risk_registry.Shutdown();
      m_recovery_registry.Shutdown();

      m_config.SetDefaults();

      m_statistics.shutdown_operations++;

      m_statistics.latest_shutdown_time =
         FTSAnalyticsSafeCurrentTime();

      m_initialization_time =
         0;

      m_initialized =
         false;
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 23 Part 3 - Performance and Drawdown Analytics             |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Analytics period window.                                         |
//+------------------------------------------------------------------+
struct SFTSAnalyticsPeriodWindow
  {
   ENUM_FTS_ANALYTICS_PERIOD period;

   datetime start_time;
   datetime end_time;
   datetime resolution_time;

   bool custom;
   bool inclusive_start;
   bool inclusive_end;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      period =
         FTS_ANALYTICS_PERIOD_NONE;

      start_time =
         0;

      end_time =
         0;

      resolution_time =
         0;

      custom =
         false;

      inclusive_start =
         true;

      inclusive_end =
         true;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Equity and balance drawdown aggregate.                           |
//+------------------------------------------------------------------+
struct SFTSAnalyticsDrawdownAggregate
  {
   ENUM_FTS_ANALYTICS_PERIOD period;

   datetime period_start;
   datetime period_end;
   datetime calculation_time;

   int equity_sample_count;

   double starting_balance;
   double ending_balance;

   double starting_equity;
   double ending_equity;

   double maximum_balance_peak;
   double maximum_equity_peak;

   double maximum_balance_drawdown_amount;
   double maximum_balance_drawdown_percent;

   double maximum_equity_drawdown_amount;
   double maximum_equity_drawdown_percent;

   datetime balance_peak_time;
   datetime balance_trough_time;

   datetime equity_peak_time;
   datetime equity_trough_time;

   double current_balance_drawdown_amount;
   double current_balance_drawdown_percent;

   double current_equity_drawdown_amount;
   double current_equity_drawdown_percent;

   bool dataset_empty;
   bool complete;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      period =
         FTS_ANALYTICS_PERIOD_NONE;

      period_start =
         0;

      period_end =
         0;

      calculation_time =
         0;

      equity_sample_count =
         0;

      starting_balance =
         0.0;

      ending_balance =
         0.0;

      starting_equity =
         0.0;

      ending_equity =
         0.0;

      maximum_balance_peak =
         0.0;

      maximum_equity_peak =
         0.0;

      maximum_balance_drawdown_amount =
         0.0;

      maximum_balance_drawdown_percent =
         0.0;

      maximum_equity_drawdown_amount =
         0.0;

      maximum_equity_drawdown_percent =
         0.0;

      balance_peak_time =
         0;

      balance_trough_time =
         0;

      equity_peak_time =
         0;

      equity_trough_time =
         0;

      current_balance_drawdown_amount =
         0.0;

      current_balance_drawdown_percent =
         0.0;

      current_equity_drawdown_amount =
         0.0;

      current_equity_drawdown_percent =
         0.0;

      dataset_empty =
         true;

      complete =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Performance calculation result.                                 |
//+------------------------------------------------------------------+
struct SFTSAnalyticsPerformanceCalculationResult
  {
   ulong calculation_id;

   ENUM_FTS_ANALYTICS_RESULT result;
   ENUM_FTS_ANALYTICS_PERIOD period;

   SFTSAnalyticsPeriodWindow period_window;
   SFTSAnalyticsPerformanceAggregate performance;
   SFTSAnalyticsDrawdownAggregate drawdown;

   int available_trade_sample_count;
   int selected_trade_sample_count;

   int available_equity_sample_count;
   int selected_equity_sample_count;

   datetime calculation_time;

   ulong elapsed_microseconds;

   bool performance_calculated;
   bool drawdown_calculated;
   bool empty_dataset;
   bool partial_data;
   bool completed;
   bool successful;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      calculation_id =
         0;

      result =
         FTS_ANALYTICS_RESULT_NONE;

      period =
         FTS_ANALYTICS_PERIOD_NONE;

      period_window.Reset();
      performance.Reset();
      drawdown.Reset();

      available_trade_sample_count =
         0;

      selected_trade_sample_count =
         0;

      available_equity_sample_count =
         0;

      selected_equity_sample_count =
         0;

      calculation_time =
         0;

      elapsed_microseconds =
         0;

      performance_calculated =
         false;

      drawdown_calculated =
         false;

      empty_dataset =
         true;

      partial_data =
         false;

      completed =
         false;

      successful =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Performance calculator statistics.                              |
//+------------------------------------------------------------------+
struct SFTSAnalyticsPerformanceCalculatorStatistics
  {
   ulong initialization_attempts;
   ulong successful_initializations;
   ulong failed_initializations;

   ulong calculation_attempts;
   ulong successful_calculations;
   ulong warning_calculations;
   ulong empty_calculations;
   ulong failed_calculations;

   ulong all_time_calculations;
   ulong session_calculations;
   ulong daily_calculations;
   ulong weekly_calculations;
   ulong monthly_calculations;
   ulong quarterly_calculations;
   ulong yearly_calculations;
   ulong custom_calculations;

   ulong trade_samples_scanned;
   ulong trade_samples_selected;

   ulong equity_samples_scanned;
   ulong equity_samples_selected;

   ulong performance_validations;
   ulong drawdown_validations;
   ulong validation_failures;
   ulong copy_failures;
   ulong internal_failures;

   ulong cumulative_calculation_microseconds;
   ulong maximum_calculation_microseconds;

   datetime initialization_time;
   datetime latest_calculation_time;
   datetime latest_success_time;
   datetime latest_warning_time;
   datetime latest_empty_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      initialization_attempts =
         0;

      successful_initializations =
         0;

      failed_initializations =
         0;

      calculation_attempts =
         0;

      successful_calculations =
         0;

      warning_calculations =
         0;

      empty_calculations =
         0;

      failed_calculations =
         0;

      all_time_calculations =
         0;

      session_calculations =
         0;

      daily_calculations =
         0;

      weekly_calculations =
         0;

      monthly_calculations =
         0;

      quarterly_calculations =
         0;

      yearly_calculations =
         0;

      custom_calculations =
         0;

      trade_samples_scanned =
         0;

      trade_samples_selected =
         0;

      equity_samples_scanned =
         0;

      equity_samples_selected =
         0;

      performance_validations =
         0;

      drawdown_validations =
         0;

      validation_failures =
         0;

      copy_failures =
         0;

      internal_failures =
         0;

      cumulative_calculation_microseconds =
         0;

      maximum_calculation_microseconds =
         0;

      initialization_time =
         0;

      latest_calculation_time =
         0;

      latest_success_time =
         0;

      latest_warning_time =
         0;

      latest_empty_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }

   double CalculationSuccessRatePercent()
     {
      if(calculation_attempts == 0)
         return(0.0);

      return(
         (double)successful_calculations/
         (double)calculation_attempts*
         100.0);
     }

   double AverageCalculationMicroseconds()
     {
      if(calculation_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_calculation_microseconds/
         (double)calculation_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Return midnight for supplied timestamp.                          |
//+------------------------------------------------------------------+
datetime FTSAnalyticsStartOfDay(
   const datetime value)
  {
   MqlDateTime date_value;
   ZeroMemory(
      date_value);

   if(!TimeToStruct(
         value,
         date_value))
      return(0);

   date_value.hour =
      0;

   date_value.min =
      0;

   date_value.sec =
      0;

   return(
      StructToTime(
         date_value));
  }

//+------------------------------------------------------------------+
//| Return first day of current month.                               |
//+------------------------------------------------------------------+
datetime FTSAnalyticsStartOfMonth(
   const datetime value)
  {
   MqlDateTime date_value;
   ZeroMemory(
      date_value);

   if(!TimeToStruct(
         value,
         date_value))
      return(0);

   date_value.day =
      1;

   date_value.hour =
      0;

   date_value.min =
      0;

   date_value.sec =
      0;

   return(
      StructToTime(
         date_value));
  }

//+------------------------------------------------------------------+
//| Return first day of current quarter.                             |
//+------------------------------------------------------------------+
datetime FTSAnalyticsStartOfQuarter(
   const datetime value)
  {
   MqlDateTime date_value;
   ZeroMemory(
      date_value);

   if(!TimeToStruct(
         value,
         date_value))
      return(0);

   const int quarter_start_month =
      ((date_value.mon-1)/3)*3+
      1;

   date_value.mon =
      quarter_start_month;

   date_value.day =
      1;

   date_value.hour =
      0;

   date_value.min =
      0;

   date_value.sec =
      0;

   return(
      StructToTime(
         date_value));
  }

//+------------------------------------------------------------------+
//| Return first day of current year.                                |
//+------------------------------------------------------------------+
datetime FTSAnalyticsStartOfYear(
   const datetime value)
  {
   MqlDateTime date_value;
   ZeroMemory(
      date_value);

   if(!TimeToStruct(
         value,
         date_value))
      return(0);

   date_value.mon =
      1;

   date_value.day =
      1;

   date_value.hour =
      0;

   date_value.min =
      0;

   date_value.sec =
      0;

   return(
      StructToTime(
         date_value));
  }

//+------------------------------------------------------------------+
//| Return Monday at 00:00 for current week.                         |
//+------------------------------------------------------------------+
datetime FTSAnalyticsStartOfWeek(
   const datetime value)
  {
   const datetime start_of_day =
      FTSAnalyticsStartOfDay(
         value);

   if(start_of_day <= 0)
      return(0);

   MqlDateTime date_value;
   ZeroMemory(
      date_value);

   if(!TimeToStruct(
         value,
         date_value))
      return(0);

   const int days_since_monday =
      date_value.day_of_week == 0 ?
      6 :
      date_value.day_of_week-1;

   return(
      start_of_day-
      (datetime)(days_since_monday*
                 86400));
  }

//+------------------------------------------------------------------+
//| Validate Analytics period window.                               |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsPeriodWindow(
   SFTSAnalyticsPeriodWindow &window,
   string                    &error_message)
  {
   error_message =
      "";

   if(!window.valid)
     {
      error_message =
         "Analytics period window is not marked valid.";

      return(false);
     }

   if(window.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      window.period >
         FTS_ANALYTICS_PERIOD_CUSTOM)
     {
      error_message =
         "Analytics period-window classification is invalid.";

      return(false);
     }

   if(window.resolution_time <= 0 ||
      window.end_time <= 0)
     {
      error_message =
         "Analytics period window has an invalid timestamp.";

      return(false);
     }

   if(window.start_time < 0 ||
      window.start_time >
         window.end_time)
     {
      error_message =
         "Analytics period window start exceeds end.";

      return(false);
     }

   if(window.period ==
         FTS_ANALYTICS_PERIOD_CUSTOM &&
      !window.custom)
     {
      error_message =
         "Custom Analytics period window is not marked custom.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Resolve requested Analytics period.                              |
//+------------------------------------------------------------------+
bool FTSResolveAnalyticsPeriodWindow(
   const ENUM_FTS_ANALYTICS_PERIOD period,
   const datetime custom_start_time,
   const datetime custom_end_time,
   SFTSAnalyticsPeriodWindow &window,
   string                     &error_message)
  {
   window.Reset();

   error_message =
      "";

   if(period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      period >
         FTS_ANALYTICS_PERIOD_CUSTOM)
     {
      error_message =
         "Requested Analytics period is invalid.";

      return(false);
     }

   const datetime current_time =
      FTSAnalyticsSafeCurrentTime();

   if(current_time <= 0)
     {
      error_message =
         "Unable to resolve Analytics period using current time.";

      return(false);
     }

   window.period =
      period;

   window.end_time =
      current_time;

   window.resolution_time =
      current_time;

   window.inclusive_start =
      true;

   window.inclusive_end =
      true;

   window.custom =
      false;

   switch(period)
     {
      case FTS_ANALYTICS_PERIOD_CURRENT_SESSION:
      case FTS_ANALYTICS_PERIOD_DAILY:
         window.start_time =
            FTSAnalyticsStartOfDay(
               current_time);
         break;

      case FTS_ANALYTICS_PERIOD_WEEKLY:
         window.start_time =
            FTSAnalyticsStartOfWeek(
               current_time);
         break;

      case FTS_ANALYTICS_PERIOD_MONTHLY:
         window.start_time =
            FTSAnalyticsStartOfMonth(
               current_time);
         break;

      case FTS_ANALYTICS_PERIOD_QUARTERLY:
         window.start_time =
            FTSAnalyticsStartOfQuarter(
               current_time);
         break;

      case FTS_ANALYTICS_PERIOD_YEARLY:
         window.start_time =
            FTSAnalyticsStartOfYear(
               current_time);
         break;

      case FTS_ANALYTICS_PERIOD_ALL_TIME:
         window.start_time =
            0;
         break;

      case FTS_ANALYTICS_PERIOD_CUSTOM:
         if(custom_start_time <= 0 ||
            custom_end_time <= 0 ||
            custom_start_time >
               custom_end_time)
           {
            error_message =
               "Custom Analytics period range is invalid.";

            return(false);
           }

         window.start_time =
            custom_start_time;

         window.end_time =
            custom_end_time;

         window.custom =
            true;
         break;

      default:
         error_message =
            "Unsupported Analytics period.";

         return(false);
     }

   window.valid =
      true;

   window.message =
      StringFormat(
         "Analytics period resolved: %s.",
         FTSAnalyticsPeriodToString(
            period));

   return(
      FTSValidateAnalyticsPeriodWindow(
         window,
         error_message));
  }

//+------------------------------------------------------------------+
//| Check timestamp membership in period window.                     |
//+------------------------------------------------------------------+
bool FTSAnalyticsTimestampInWindow(
   const datetime timestamp,
   SFTSAnalyticsPeriodWindow &window)
  {
   if(timestamp <= 0 ||
      !window.valid)
      return(false);

   const bool start_valid =
      window.start_time <= 0 ||
      (window.inclusive_start ?
         timestamp >= window.start_time :
         timestamp > window.start_time);

   const bool end_valid =
      window.inclusive_end ?
      timestamp <= window.end_time :
      timestamp < window.end_time;

   return(
      start_valid &&
      end_valid);
  }

//+------------------------------------------------------------------+
//| Validate drawdown aggregate.                                     |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsDrawdownAggregate(
   SFTSAnalyticsDrawdownAggregate &aggregate,
   string                         &error_message)
  {
   error_message =
      "";

   if(!aggregate.valid)
     {
      error_message =
         "Analytics drawdown aggregate is not marked valid.";

      return(false);
     }

   if(aggregate.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      aggregate.period >
         FTS_ANALYTICS_PERIOD_CUSTOM ||
      aggregate.calculation_time <= 0)
     {
      error_message =
         "Analytics drawdown aggregate identity is invalid.";

      return(false);
     }

   if(aggregate.equity_sample_count < 0)
     {
      error_message =
         "Analytics drawdown sample count cannot be negative.";

      return(false);
     }

   if(!FTSAnalyticsIsFinite(
         aggregate.starting_balance) ||
      !FTSAnalyticsIsFinite(
         aggregate.ending_balance) ||
      !FTSAnalyticsIsFinite(
         aggregate.starting_equity) ||
      !FTSAnalyticsIsFinite(
         aggregate.ending_equity) ||
      !FTSAnalyticsIsFinite(
         aggregate.maximum_balance_peak) ||
      !FTSAnalyticsIsFinite(
         aggregate.maximum_equity_peak) ||
      !FTSAnalyticsIsFinite(
         aggregate.maximum_balance_drawdown_amount) ||
      !FTSAnalyticsIsFinite(
         aggregate.maximum_equity_drawdown_amount) ||
      !FTSAnalyticsIsFinite(
         aggregate.current_balance_drawdown_amount) ||
      !FTSAnalyticsIsFinite(
         aggregate.current_equity_drawdown_amount))
     {
      error_message =
         "Analytics drawdown aggregate contains an invalid number.";

      return(false);
     }

   if(aggregate.starting_balance < 0.0 ||
      aggregate.ending_balance < 0.0 ||
      aggregate.starting_equity < 0.0 ||
      aggregate.ending_equity < 0.0 ||
      aggregate.maximum_balance_peak < 0.0 ||
      aggregate.maximum_equity_peak < 0.0 ||
      aggregate.maximum_balance_drawdown_amount < 0.0 ||
      aggregate.maximum_equity_drawdown_amount < 0.0 ||
      aggregate.current_balance_drawdown_amount < 0.0 ||
      aggregate.current_equity_drawdown_amount < 0.0)
     {
      error_message =
         "Analytics drawdown aggregate contains a negative magnitude.";

      return(false);
     }

   if(!FTSAnalyticsIsValidPercent(
         aggregate.maximum_balance_drawdown_percent) ||
      !FTSAnalyticsIsValidPercent(
         aggregate.maximum_equity_drawdown_percent) ||
      !FTSAnalyticsIsValidPercent(
         aggregate.current_balance_drawdown_percent) ||
      !FTSAnalyticsIsValidPercent(
         aggregate.current_equity_drawdown_percent))
     {
      error_message =
         "Analytics drawdown percentage is outside 0-100.";

      return(false);
     }

   if(aggregate.dataset_empty &&
      aggregate.equity_sample_count != 0)
     {
      error_message =
         "Empty Analytics drawdown aggregate contains samples.";

      return(false);
     }

   if(!aggregate.dataset_empty &&
      aggregate.equity_sample_count == 0)
     {
      error_message =
         "Non-empty Analytics drawdown aggregate has no samples.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete performance calculation result.                |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsPerformanceCalculationResult(
   SFTSAnalyticsPerformanceCalculationResult &result,
   string                                    &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Analytics performance calculation result is not marked valid.";

      return(false);
     }

   if(result.calculation_id == 0 ||
      result.calculation_time <= 0)
     {
      error_message =
         "Analytics performance calculation identity is invalid.";

      return(false);
     }

   if(result.result <=
         FTS_ANALYTICS_RESULT_NONE ||
      result.result >
         FTS_ANALYTICS_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Analytics performance result classification is invalid.";

      return(false);
     }

   if(result.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      result.period >
         FTS_ANALYTICS_PERIOD_CUSTOM)
     {
      error_message =
         "Analytics performance calculation period is invalid.";

      return(false);
     }

   if(result.available_trade_sample_count < 0 ||
      result.selected_trade_sample_count < 0 ||
      result.available_equity_sample_count < 0 ||
      result.selected_equity_sample_count < 0)
     {
      error_message =
         "Analytics performance calculation contains a negative count.";

      return(false);
     }

   if(result.selected_trade_sample_count >
         result.available_trade_sample_count ||
      result.selected_equity_sample_count >
         result.available_equity_sample_count)
     {
      error_message =
         "Selected Analytics samples exceed available samples.";

      return(false);
     }

   if(result.successful &&
      !result.completed)
     {
      error_message =
         "Successful Analytics performance calculation is incomplete.";

      return(false);
     }

   if(result.performance_calculated &&
      !result.performance.valid)
     {
      error_message =
         "Analytics performance result lacks a valid performance aggregate.";

      return(false);
     }

   if(result.drawdown_calculated &&
      !result.drawdown.valid)
     {
      error_message =
         "Analytics performance result lacks a valid drawdown aggregate.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate calculator statistics.                                  |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsPerformanceCalculatorStatistics(
   SFTSAnalyticsPerformanceCalculatorStatistics &statistics,
   string                                       &error_message)
  {
   error_message =
      "";

   if(statistics.successful_initializations+
      statistics.failed_initializations >
      statistics.initialization_attempts)
     {
      error_message =
         "Analytics performance initialization outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_calculations+
      statistics.failed_calculations >
      statistics.calculation_attempts)
     {
      error_message =
         "Analytics performance calculation outcomes exceed attempts.";

      return(false);
     }

   if(statistics.warning_calculations >
         statistics.successful_calculations ||
      statistics.empty_calculations >
         statistics.successful_calculations)
     {
      error_message =
         "Analytics performance sub-classifications exceed successful calculations.";

      return(false);
     }

   if(statistics.trade_samples_selected >
         statistics.trade_samples_scanned ||
      statistics.equity_samples_selected >
         statistics.equity_samples_scanned)
     {
      error_message =
         "Analytics selected samples exceed scanned samples.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Institutional Analytics performance calculator.                  |
//+------------------------------------------------------------------+
class CFTSAnalyticsPerformanceCalculator
  {
private:
   SFTSAnalyticsConfig m_config;

   SFTSAnalyticsPerformanceCalculationResult m_latest_result;
   SFTSAnalyticsPerformanceAggregate m_latest_performance;
   SFTSAnalyticsDrawdownAggregate m_latest_drawdown;

   SFTSAnalyticsPerformanceCalculatorStatistics m_statistics;

   ulong m_next_calculation_id;

   datetime m_initialization_time;
   datetime m_latest_calculation_time;

   bool m_initialized;
   bool m_calculation_available;

   //+------------------------------------------------------------------+
   //| Record calculation latency.                                     |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current_microseconds >=
            start_microseconds ?
         current_microseconds-
            start_microseconds :
         0;

      m_statistics.cumulative_calculation_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_calculation_microseconds)
        {
         m_statistics.maximum_calculation_microseconds =
            elapsed;
        }

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Record requested period.                                        |
   //+------------------------------------------------------------------+
   void RecordPeriod(
      const ENUM_FTS_ANALYTICS_PERIOD period)
     {
      switch(period)
        {
         case FTS_ANALYTICS_PERIOD_CURRENT_SESSION:
            m_statistics.session_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_DAILY:
            m_statistics.daily_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_WEEKLY:
            m_statistics.weekly_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_MONTHLY:
            m_statistics.monthly_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_QUARTERLY:
            m_statistics.quarterly_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_YEARLY:
            m_statistics.yearly_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_ALL_TIME:
            m_statistics.all_time_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_CUSTOM:
            m_statistics.custom_calculations++;
            break;

         default:
            break;
        }
     }

   //+------------------------------------------------------------------+
   //| Build empty performance aggregate.                              |
   //+------------------------------------------------------------------+
   void BuildEmptyPerformance(
      SFTSAnalyticsPeriodWindow &window,
      const datetime calculation_time,
      SFTSAnalyticsPerformanceAggregate &aggregate)
     {
      aggregate.Reset();

      aggregate.period =
         window.period;

      aggregate.period_start =
         window.start_time;

      aggregate.period_end =
         window.end_time;

      aggregate.calculation_time =
         calculation_time;

      aggregate.dataset_empty =
         true;

      aggregate.complete =
         true;

      aggregate.valid =
         true;

      aggregate.message =
         "No Analytics trade samples were available for the selected period.";

      aggregate.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Build performance aggregate from selected trades.               |
   //+------------------------------------------------------------------+
   bool CalculatePerformance(
      SFTSAnalyticsTradeSample &samples[],
      const int sample_count,
      SFTSAnalyticsPeriodWindow &window,
      const datetime calculation_time,
      SFTSAnalyticsPerformanceAggregate &aggregate,
      int &selected_count,
      string &error_message)
     {
      aggregate.Reset();

      selected_count =
         0;

      error_message =
         "";

      aggregate.period =
         window.period;

      aggregate.period_start =
         window.start_time;

      aggregate.period_end =
         window.end_time;

      aggregate.calculation_time =
         calculation_time;

      int realized_trade_count =
         0;

      int r_multiple_count =
         0;

      int holding_time_count =
         0;

      int excursion_count =
         0;

      double total_realized_r =
         0.0;

      double total_holding_seconds =
         0.0;

      double total_mfe =
         0.0;

      double total_mae =
         0.0;

      bool first_win =
         true;

      bool first_loss =
         true;

      bool first_r =
         true;

      bool first_holding =
         true;

      int running_win_streak =
         0;

      int running_loss_streak =
         0;

      for(int index = 0;
          index < sample_count;
          index++)
        {
         if(!FTSAnalyticsTimestampInWindow(
               samples[index].sample_time,
               window))
            continue;

         selected_count++;

         const ENUM_FTS_ANALYTICS_TRADE_OUTCOME outcome =
            samples[index].outcome;

         if(outcome ==
            FTS_ANALYTICS_TRADE_OUTCOME_CANCELLED ||
            outcome ==
            FTS_ANALYTICS_TRADE_OUTCOME_REJECTED)
            continue;

         aggregate.total_trades++;

         if(!samples[index].closed ||
            outcome ==
               FTS_ANALYTICS_TRADE_OUTCOME_OPEN)
           {
            aggregate.open_trades++;

            continue;
           }

         realized_trade_count++;

         aggregate.gross_profit +=
            samples[index].gross_profit > 0.0 ?
            samples[index].gross_profit :
            0.0;

         aggregate.gross_loss +=
            samples[index].gross_profit < 0.0 ?
            samples[index].gross_profit :
            0.0;

         aggregate.total_commission +=
            samples[index].commission;

         aggregate.total_swap +=
            samples[index].swap;

         double effective_net_profit =
            samples[index].gross_profit;

         if(m_config.include_commission_in_net_profit)
            effective_net_profit +=
               samples[index].commission;

         if(m_config.include_swap_in_net_profit)
            effective_net_profit +=
               samples[index].swap;

         aggregate.net_profit +=
            effective_net_profit;

         if(outcome ==
            FTS_ANALYTICS_TRADE_OUTCOME_WIN)
           {
            aggregate.winning_trades++;

            if(first_win)
              {
               aggregate.largest_win =
                  effective_net_profit;

               first_win =
                  false;
              }
            else
            if(effective_net_profit >
               aggregate.largest_win)
              {
               aggregate.largest_win =
                  effective_net_profit;
              }

            running_win_streak++;

            running_loss_streak =
               0;

            if(running_win_streak >
               aggregate.maximum_win_streak)
              {
               aggregate.maximum_win_streak =
                  running_win_streak;
              }
           }
         else
         if(outcome ==
            FTS_ANALYTICS_TRADE_OUTCOME_LOSS)
           {
            aggregate.losing_trades++;

            if(first_loss)
              {
               aggregate.largest_loss =
                  effective_net_profit;

               first_loss =
                  false;
              }
            else
            if(effective_net_profit <
               aggregate.largest_loss)
              {
               aggregate.largest_loss =
                  effective_net_profit;
              }

            running_loss_streak++;

            running_win_streak =
               0;

            if(running_loss_streak >
               aggregate.maximum_loss_streak)
              {
               aggregate.maximum_loss_streak =
                  running_loss_streak;
              }
           }
         else
         if(outcome ==
            FTS_ANALYTICS_TRADE_OUTCOME_BREAK_EVEN)
           {
            aggregate.break_even_trades++;

            running_win_streak =
               0;

            running_loss_streak =
               0;
           }

         if(MathIsValidNumber(
               samples[index].realized_r_multiple))
           {
            total_realized_r +=
               samples[index].realized_r_multiple;

            r_multiple_count++;

            if(first_r)
              {
               aggregate.maximum_r_multiple =
                  samples[index].realized_r_multiple;

               aggregate.minimum_r_multiple =
                  samples[index].realized_r_multiple;

               first_r =
                  false;
              }
            else
              {
               if(samples[index].realized_r_multiple >
                  aggregate.maximum_r_multiple)
                  aggregate.maximum_r_multiple =
                     samples[index].realized_r_multiple;

               if(samples[index].realized_r_multiple <
                  aggregate.minimum_r_multiple)
                  aggregate.minimum_r_multiple =
                     samples[index].realized_r_multiple;
              }
           }

         total_holding_seconds +=
            (double)samples[index].holding_time_seconds;

         holding_time_count++;

         if(first_holding)
           {
            aggregate.maximum_holding_time_seconds =
               (double)samples[index].holding_time_seconds;

            aggregate.minimum_holding_time_seconds =
               (double)samples[index].holding_time_seconds;

            first_holding =
               false;
           }
         else
           {
            if((double)samples[index].holding_time_seconds >
               aggregate.maximum_holding_time_seconds)
               aggregate.maximum_holding_time_seconds =
                  (double)samples[index].holding_time_seconds;

            if((double)samples[index].holding_time_seconds <
               aggregate.minimum_holding_time_seconds)
               aggregate.minimum_holding_time_seconds =
                  (double)samples[index].holding_time_seconds;
           }

         if(MathIsValidNumber(
               samples[index].maximum_favorable_excursion) &&
            MathIsValidNumber(
               samples[index].maximum_adverse_excursion))
           {
            total_mfe +=
               samples[index].maximum_favorable_excursion;

            total_mae +=
               samples[index].maximum_adverse_excursion;

            excursion_count++;
           }
        }

      aggregate.current_win_streak =
         running_win_streak;

      aggregate.current_loss_streak =
         running_loss_streak;

      if(aggregate.total_trades == 0)
        {
         BuildEmptyPerformance(
            window,
            calculation_time,
            aggregate);

         return(true);
        }

      aggregate.dataset_empty =
         false;

      aggregate.win_rate_percent =
         FTSAnalyticsSafePercent(
            (double)aggregate.winning_trades,
            (double)realized_trade_count);

      aggregate.loss_rate_percent =
         FTSAnalyticsSafePercent(
            (double)aggregate.losing_trades,
            (double)realized_trade_count);

      aggregate.break_even_rate_percent =
         FTSAnalyticsSafePercent(
            (double)aggregate.break_even_trades,
            (double)realized_trade_count);

      aggregate.average_trade =
         FTSAnalyticsSafeDivide(
            aggregate.net_profit,
            (double)realized_trade_count);

      double total_winning_profit =
         0.0;

      double total_losing_profit =
         0.0;

      for(int index = 0;
          index < sample_count;
          index++)
        {
         if(!FTSAnalyticsTimestampInWindow(
               samples[index].sample_time,
               window) ||
            !samples[index].closed)
            continue;

         double effective_net_profit =
            samples[index].gross_profit;

         if(m_config.include_commission_in_net_profit)
            effective_net_profit +=
               samples[index].commission;

         if(m_config.include_swap_in_net_profit)
            effective_net_profit +=
               samples[index].swap;

         if(samples[index].outcome ==
            FTS_ANALYTICS_TRADE_OUTCOME_WIN)
            total_winning_profit +=
               effective_net_profit;
         else
         if(samples[index].outcome ==
            FTS_ANALYTICS_TRADE_OUTCOME_LOSS)
            total_losing_profit +=
               effective_net_profit;
        }

      aggregate.average_win =
         FTSAnalyticsSafeDivide(
            total_winning_profit,
            (double)aggregate.winning_trades);

      aggregate.average_loss =
         FTSAnalyticsSafeDivide(
            total_losing_profit,
            (double)aggregate.losing_trades);

      if(m_config.calculate_profit_factor)
        {
         aggregate.profit_factor =
            FTSAnalyticsSafeDivide(
               aggregate.gross_profit,
               MathAbs(
                  aggregate.gross_loss));
        }

      if(m_config.calculate_expectancy)
        {
         aggregate.expectancy_amount =
            aggregate.average_trade;

         aggregate.expectancy_r_multiple =
            FTSAnalyticsSafeDivide(
               total_realized_r,
               (double)r_multiple_count);
        }

      aggregate.average_r_multiple =
         FTSAnalyticsSafeDivide(
            total_realized_r,
            (double)r_multiple_count);

      aggregate.average_holding_time_seconds =
         FTSAnalyticsSafeDivide(
            total_holding_seconds,
            (double)holding_time_count);

      aggregate.average_mfe =
         FTSAnalyticsSafeDivide(
            total_mfe,
            (double)excursion_count);

      aggregate.average_mae =
         FTSAnalyticsSafeDivide(
            total_mae,
            (double)excursion_count);

      aggregate.complete =
         true;

      aggregate.valid =
         true;

      aggregate.message =
         StringFormat(
            "Performance calculated from %d selected trade samples.",
            selected_count);

      aggregate.error_message =
         "";

      return(
         FTSValidateAnalyticsPerformanceAggregate(
            aggregate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build empty drawdown aggregate.                                 |
   //+------------------------------------------------------------------+
   void BuildEmptyDrawdown(
      SFTSAnalyticsPeriodWindow &window,
      const datetime calculation_time,
      SFTSAnalyticsDrawdownAggregate &aggregate)
     {
      aggregate.Reset();

      aggregate.period =
         window.period;

      aggregate.period_start =
         window.start_time;

      aggregate.period_end =
         window.end_time;

      aggregate.calculation_time =
         calculation_time;

      aggregate.dataset_empty =
         true;

      aggregate.complete =
         true;

      aggregate.valid =
         true;

      aggregate.message =
         "No Analytics equity samples were available for the selected period.";

      aggregate.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Calculate observed balance and equity drawdown.                 |
   //+------------------------------------------------------------------+
   bool CalculateDrawdown(
      SFTSAnalyticsEquitySample &samples[],
      const int sample_count,
      SFTSAnalyticsPeriodWindow &window,
      const datetime calculation_time,
      SFTSAnalyticsDrawdownAggregate &aggregate,
      int &selected_count,
      string &error_message)
     {
      aggregate.Reset();

      selected_count =
         0;

      error_message =
         "";

      aggregate.period =
         window.period;

      aggregate.period_start =
         window.start_time;

      aggregate.period_end =
         window.end_time;

      aggregate.calculation_time =
         calculation_time;

      double running_balance_peak =
         0.0;

      double running_equity_peak =
         0.0;

      datetime running_balance_peak_time =
         0;

      datetime running_equity_peak_time =
         0;

      bool first_sample =
         true;

      for(int index = 0;
          index < sample_count;
          index++)
        {
         if(!FTSAnalyticsTimestampInWindow(
               samples[index].sample_time,
               window))
            continue;

         selected_count++;

         const double balance =
            samples[index].balance;

         const double equity =
            samples[index].equity;

         if(first_sample)
           {
            aggregate.starting_balance =
               balance;

            aggregate.starting_equity =
               equity;

            running_balance_peak =
               balance;

            running_equity_peak =
               equity;

            running_balance_peak_time =
               samples[index].sample_time;

            running_equity_peak_time =
               samples[index].sample_time;

            aggregate.maximum_balance_peak =
               balance;

            aggregate.maximum_equity_peak =
               equity;

            first_sample =
               false;
           }

         aggregate.ending_balance =
            balance;

         aggregate.ending_equity =
            equity;

         if(balance >
            running_balance_peak)
           {
            running_balance_peak =
               balance;

            running_balance_peak_time =
               samples[index].sample_time;
           }

         if(equity >
            running_equity_peak)
           {
            running_equity_peak =
               equity;

            running_equity_peak_time =
               samples[index].sample_time;
           }

         if(running_balance_peak >
            aggregate.maximum_balance_peak)
            aggregate.maximum_balance_peak =
               running_balance_peak;

         if(running_equity_peak >
            aggregate.maximum_equity_peak)
            aggregate.maximum_equity_peak =
               running_equity_peak;

         const double balance_drawdown_amount =
            MathMax(
               0.0,
               running_balance_peak-
               balance);

         const double balance_drawdown_percent =
            FTSAnalyticsSafePercent(
               balance_drawdown_amount,
               running_balance_peak);

         const double equity_drawdown_amount =
            MathMax(
               0.0,
               running_equity_peak-
               equity);

         const double equity_drawdown_percent =
            FTSAnalyticsSafePercent(
               equity_drawdown_amount,
               running_equity_peak);

         if(balance_drawdown_amount >
            aggregate.maximum_balance_drawdown_amount)
           {
            aggregate.maximum_balance_drawdown_amount =
               balance_drawdown_amount;

            aggregate.maximum_balance_drawdown_percent =
               balance_drawdown_percent;

            aggregate.balance_peak_time =
               running_balance_peak_time;

            aggregate.balance_trough_time =
               samples[index].sample_time;
           }
         else
         if(balance_drawdown_amount ==
               aggregate.maximum_balance_drawdown_amount &&
            balance_drawdown_percent >
               aggregate.maximum_balance_drawdown_percent)
           {
            aggregate.maximum_balance_drawdown_percent =
               balance_drawdown_percent;

            aggregate.balance_peak_time =
               running_balance_peak_time;

            aggregate.balance_trough_time =
               samples[index].sample_time;
           }

         if(equity_drawdown_amount >
            aggregate.maximum_equity_drawdown_amount)
           {
            aggregate.maximum_equity_drawdown_amount =
               equity_drawdown_amount;

            aggregate.maximum_equity_drawdown_percent =
               equity_drawdown_percent;

            aggregate.equity_peak_time =
               running_equity_peak_time;

            aggregate.equity_trough_time =
               samples[index].sample_time;
           }
         else
         if(equity_drawdown_amount ==
               aggregate.maximum_equity_drawdown_amount &&
            equity_drawdown_percent >
               aggregate.maximum_equity_drawdown_percent)
           {
            aggregate.maximum_equity_drawdown_percent =
               equity_drawdown_percent;

            aggregate.equity_peak_time =
               running_equity_peak_time;

            aggregate.equity_trough_time =
               samples[index].sample_time;
           }

         aggregate.current_balance_drawdown_amount =
            balance_drawdown_amount;

         aggregate.current_balance_drawdown_percent =
            balance_drawdown_percent;

         aggregate.current_equity_drawdown_amount =
            equity_drawdown_amount;

         aggregate.current_equity_drawdown_percent =
            equity_drawdown_percent;
        }

      if(selected_count == 0)
        {
         BuildEmptyDrawdown(
            window,
            calculation_time,
            aggregate);

         return(true);
        }

      aggregate.equity_sample_count =
         selected_count;

      aggregate.dataset_empty =
         false;

      aggregate.complete =
         true;

      aggregate.valid =
         true;

      aggregate.message =
         StringFormat(
            "Drawdown calculated from %d selected equity samples.",
            selected_count);

      aggregate.error_message =
         "";

      return(
         FTSValidateAnalyticsDrawdownAggregate(
            aggregate,
            error_message));
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSAnalyticsPerformanceCalculator()
     {
      m_config.SetDefaults();

      m_latest_result.Reset();
      m_latest_performance.Reset();
      m_latest_drawdown.Reset();

      m_statistics.Reset();

      m_next_calculation_id =
         1;

      m_initialization_time =
         0;

      m_latest_calculation_time =
         0;

      m_initialized =
         false;

      m_calculation_available =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize calculator.                                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSAnalyticsConfig &configuration,
      string              &error_message)
     {
      error_message =
         "";

      m_statistics.initialization_attempts++;

      if(m_initialized)
        {
         error_message =
            "Analytics Performance Calculator is already initialized.";

         m_statistics.failed_initializations++;

         m_statistics.last_error =
            error_message;

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_initializations++;

         m_statistics.last_error =
            error_message;

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Analytics Performance Calculator initialization time.";

         m_statistics.failed_initializations++;

         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_config =
         configuration;

      m_latest_result.Reset();
      m_latest_performance.Reset();
      m_latest_drawdown.Reset();

      m_statistics.Reset();

      m_statistics.initialization_attempts =
         1;

      m_statistics.successful_initializations =
         1;

      m_statistics.initialization_time =
         current_time;

      m_next_calculation_id =
         1;

      m_initialization_time =
         current_time;

      m_latest_calculation_time =
         0;

      m_initialized =
         true;

      m_calculation_available =
         false;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Calculate selected period.                                      |
   //+------------------------------------------------------------------+
   bool Calculate(
      CFTSAnalyticsSampleCollector &collector,
      const ENUM_FTS_ANALYTICS_PERIOD period,
      SFTSAnalyticsPerformanceCalculationResult &result,
      string &error_message)
     {
      return(
         CalculateCustom(
            collector,
            period,
            0,
            0,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Calculate selected or custom period.                            |
   //+------------------------------------------------------------------+
   bool CalculateCustom(
      CFTSAnalyticsSampleCollector &collector,
      const ENUM_FTS_ANALYTICS_PERIOD period,
      const datetime custom_start_time,
      const datetime custom_end_time,
      SFTSAnalyticsPerformanceCalculationResult &result,
      string &error_message)
     {
      result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.calculation_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Performance Calculator is not initialized.";

         m_statistics.failed_calculations++;

         m_statistics.latest_failure_time =
            FTSAnalyticsSafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(!collector.IsInitialized())
        {
         error_message =
            "Analytics Sample Collector is not initialized.";

         m_statistics.failed_calculations++;

         m_statistics.latest_failure_time =
            FTSAnalyticsSafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_next_calculation_id == 0)
        {
         error_message =
            "Analytics performance calculation identifier overflow.";

         m_statistics.failed_calculations++;

         m_statistics.internal_failures++;

         m_statistics.last_error =
            error_message;

         return(false);
        }

      const ulong calculation_id =
         m_next_calculation_id;

      m_next_calculation_id++;

      const datetime calculation_time =
         FTSAnalyticsSafeCurrentTime();

      SFTSAnalyticsPeriodWindow window;
      window.Reset();

      if(!FTSResolveAnalyticsPeriodWindow(
            period,
            custom_start_time,
            custom_end_time,
            window,
            error_message))
        {
         m_statistics.failed_calculations++;

         m_statistics.validation_failures++;

         m_statistics.latest_failure_time =
            calculation_time;

         m_statistics.last_error =
            error_message;

         return(false);
        }

      RecordPeriod(
         period);

      SFTSAnalyticsTradeSample trade_samples[];
      SFTSAnalyticsEquitySample equity_samples[];

      int trade_count =
         0;

      int equity_count =
         0;

      string copy_error =
         "";

      if(m_config.collect_trade_metrics)
        {
         if(!collector.CopyTradeSamples(
               trade_samples,
               trade_count,
               copy_error))
           {
            error_message =
               copy_error;

            m_statistics.failed_calculations++;

            m_statistics.copy_failures++;

            m_statistics.latest_failure_time =
               calculation_time;

            m_statistics.last_error =
               error_message;

            return(false);
           }
        }

      if(m_config.collect_equity_metrics)
        {
         if(!collector.CopyEquitySamples(
               equity_samples,
               equity_count,
               copy_error))
           {
            ArrayFree(
               trade_samples);

            error_message =
               copy_error;

            m_statistics.failed_calculations++;

            m_statistics.copy_failures++;

            m_statistics.latest_failure_time =
               calculation_time;

            m_statistics.last_error =
               error_message;

            return(false);
           }
        }

      m_statistics.trade_samples_scanned +=
         (ulong)trade_count;

      m_statistics.equity_samples_scanned +=
         (ulong)equity_count;

      SFTSAnalyticsPerformanceAggregate performance;
      performance.Reset();

      SFTSAnalyticsDrawdownAggregate drawdown;
      drawdown.Reset();

      int selected_trade_count =
         0;

      int selected_equity_count =
         0;

      string calculation_error =
         "";

      if(!CalculatePerformance(
            trade_samples,
            trade_count,
            window,
            calculation_time,
            performance,
            selected_trade_count,
            calculation_error))
        {
         ArrayFree(
            trade_samples);

         ArrayFree(
            equity_samples);

         error_message =
            calculation_error;

         m_statistics.failed_calculations++;

         m_statistics.validation_failures++;

         m_statistics.latest_failure_time =
            calculation_time;

         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_statistics.performance_validations++;

      if(!CalculateDrawdown(
            equity_samples,
            equity_count,
            window,
            calculation_time,
            drawdown,
            selected_equity_count,
            calculation_error))
        {
         ArrayFree(
            trade_samples);

         ArrayFree(
            equity_samples);

         error_message =
            calculation_error;

         m_statistics.failed_calculations++;

         m_statistics.validation_failures++;

         m_statistics.latest_failure_time =
            calculation_time;

         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_statistics.drawdown_validations++;

      m_statistics.trade_samples_selected +=
         (ulong)selected_trade_count;

      m_statistics.equity_samples_selected +=
         (ulong)selected_equity_count;

      result.calculation_id =
         calculation_id;

      result.period =
         period;

      result.period_window =
         window;

      result.performance =
         performance;

      result.drawdown =
         drawdown;

      result.available_trade_sample_count =
         trade_count;

      result.selected_trade_sample_count =
         selected_trade_count;

      result.available_equity_sample_count =
         equity_count;

      result.selected_equity_sample_count =
         selected_equity_count;

      result.calculation_time =
         calculation_time;

      result.elapsed_microseconds =
         RecordLatency(
            start_microseconds);

      result.performance_calculated =
         true;

      result.drawdown_calculated =
         true;

      result.empty_dataset =
         performance.dataset_empty &&
         drawdown.dataset_empty;

      result.partial_data =
         performance.dataset_empty !=
         drawdown.dataset_empty;

      result.completed =
         true;

      result.successful =
         true;

      result.valid =
         true;

      if(result.empty_dataset)
        {
         result.result =
            FTS_ANALYTICS_RESULT_EMPTY_DATASET;

         result.message =
            "Performance calculation completed with an empty dataset.";

         m_statistics.empty_calculations++;

         m_statistics.latest_empty_time =
            calculation_time;
        }
      else
      if(result.partial_data)
        {
         result.result =
            FTS_ANALYTICS_RESULT_PARTIAL_DATA;

         result.message =
            "Performance calculation completed with partial Analytics data.";

         m_statistics.warning_calculations++;

         m_statistics.latest_warning_time =
            calculation_time;
        }
      else
        {
         result.result =
            FTS_ANALYTICS_RESULT_COMPLETED;

         result.message =
            "Performance and drawdown calculations completed.";
        }

      result.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateAnalyticsPerformanceCalculationResult(
            result,
            validation_error))
        {
         result.valid =
            false;

         result.successful =
            false;

         result.completed =
            false;

         result.result =
            FTS_ANALYTICS_RESULT_VALIDATION_FAILED;

         result.error_message =
            validation_error;

         m_statistics.failed_calculations++;

         m_statistics.validation_failures++;

         m_statistics.latest_failure_time =
            calculation_time;

         m_statistics.last_error =
            validation_error;

         ArrayFree(
            trade_samples);

         ArrayFree(
            equity_samples);

         error_message =
            validation_error;

         return(false);
        }

      m_latest_result =
         result;

      m_latest_performance =
         performance;

      m_latest_drawdown =
         drawdown;

      m_latest_calculation_time =
         calculation_time;

      m_calculation_available =
         true;

      m_statistics.successful_calculations++;

      m_statistics.latest_calculation_time =
         calculation_time;

      m_statistics.latest_success_time =
         calculation_time;

      m_statistics.last_error =
         "";

      ArrayFree(
         trade_samples);

      ArrayFree(
         equity_samples);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest performance aggregate.                            |
   //+------------------------------------------------------------------+
   bool GetLatestPerformance(
      SFTSAnalyticsPerformanceAggregate &aggregate,
      string                            &error_message)
     {
      aggregate.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_calculation_available ||
         !m_latest_performance.valid)
        {
         error_message =
            "Latest Analytics performance aggregate is unavailable.";

         return(false);
        }

      aggregate =
         m_latest_performance;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest drawdown aggregate.                               |
   //+------------------------------------------------------------------+
   bool GetLatestDrawdown(
      SFTSAnalyticsDrawdownAggregate &aggregate,
      string                         &error_message)
     {
      aggregate.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_calculation_available ||
         !m_latest_drawdown.valid)
        {
         error_message =
            "Latest Analytics drawdown aggregate is unavailable.";

         return(false);
        }

      aggregate =
         m_latest_drawdown;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest complete result.                                  |
   //+------------------------------------------------------------------+
   bool GetLatestResult(
      SFTSAnalyticsPerformanceCalculationResult &result,
      string                                    &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_calculation_available ||
         !m_latest_result.valid)
        {
         error_message =
            "Latest Analytics performance calculation is unavailable.";

         return(false);
        }

      result =
         m_latest_result;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return calculator statistics.                                   |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSAnalyticsPerformanceCalculatorStatistics &statistics,
      string                                       &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Performance Calculator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateAnalyticsPerformanceCalculatorStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query initialization state.                                     |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Query calculation availability.                                 |
   //+------------------------------------------------------------------+
   bool HasCalculation()
     {
      return(
         m_initialized &&
         m_calculation_available);
     }

   //+------------------------------------------------------------------+
   //| Clear calculated aggregates.                                    |
   //+------------------------------------------------------------------+
   void Clear()
     {
      m_latest_result.Reset();

      m_latest_performance.Reset();

      m_latest_drawdown.Reset();

      m_latest_calculation_time =
         0;

      m_calculation_available =
         false;
     }

   //+------------------------------------------------------------------+
   //| Shutdown calculator.                                            |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      Clear();

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_calculation_id =
         1;

      m_initialization_time =
         0;

      m_initialized =
         false;
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 23 Part 4 - Execution, Risk, and Recovery Analytics        |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Operational Analytics calculation result.                        |
//+------------------------------------------------------------------+
struct SFTSAnalyticsOperationalCalculationResult
  {
   ulong calculation_id;

   ENUM_FTS_ANALYTICS_RESULT result;
   ENUM_FTS_ANALYTICS_PERIOD period;

   SFTSAnalyticsPeriodWindow period_window;

   SFTSAnalyticsExecutionAggregate execution;
   SFTSAnalyticsRiskAggregate risk;
   SFTSAnalyticsRecoveryAggregate recovery;

   int available_execution_sample_count;
   int selected_execution_sample_count;

   int available_risk_sample_count;
   int selected_risk_sample_count;

   int available_recovery_sample_count;
   int selected_recovery_sample_count;

   datetime calculation_time;

   ulong elapsed_microseconds;

   bool execution_calculated;
   bool risk_calculated;
   bool recovery_calculated;

   bool empty_dataset;
   bool partial_data;

   bool capital_safety_veto_observed;
   bool reconciliation_observed;

   bool completed;
   bool successful;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      calculation_id =
         0;

      result =
         FTS_ANALYTICS_RESULT_NONE;

      period =
         FTS_ANALYTICS_PERIOD_NONE;

      period_window.Reset();

      execution.Reset();
      risk.Reset();
      recovery.Reset();

      available_execution_sample_count =
         0;

      selected_execution_sample_count =
         0;

      available_risk_sample_count =
         0;

      selected_risk_sample_count =
         0;

      available_recovery_sample_count =
         0;

      selected_recovery_sample_count =
         0;

      calculation_time =
         0;

      elapsed_microseconds =
         0;

      execution_calculated =
         false;

      risk_calculated =
         false;

      recovery_calculated =
         false;

      empty_dataset =
         true;

      partial_data =
         false;

      capital_safety_veto_observed =
         false;

      reconciliation_observed =
         false;

      completed =
         false;

      successful =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Operational Analytics calculator statistics.                     |
//+------------------------------------------------------------------+
struct SFTSAnalyticsOperationalCalculatorStatistics
  {
   ulong initialization_attempts;
   ulong successful_initializations;
   ulong failed_initializations;

   ulong calculation_attempts;
   ulong successful_calculations;
   ulong warning_calculations;
   ulong partial_calculations;
   ulong empty_calculations;
   ulong failed_calculations;

   ulong all_time_calculations;
   ulong session_calculations;
   ulong daily_calculations;
   ulong weekly_calculations;
   ulong monthly_calculations;
   ulong quarterly_calculations;
   ulong yearly_calculations;
   ulong custom_calculations;

   ulong execution_samples_scanned;
   ulong execution_samples_selected;

   ulong risk_samples_scanned;
   ulong risk_samples_selected;

   ulong recovery_samples_scanned;
   ulong recovery_samples_selected;

   ulong execution_validations;
   ulong risk_validations;
   ulong recovery_validations;

   ulong capital_safety_veto_observations;
   ulong reconciliation_observations;

   ulong validation_failures;
   ulong copy_failures;
   ulong internal_failures;

   ulong cumulative_calculation_microseconds;
   ulong maximum_calculation_microseconds;

   datetime initialization_time;
   datetime latest_calculation_time;
   datetime latest_success_time;
   datetime latest_warning_time;
   datetime latest_partial_time;
   datetime latest_empty_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      initialization_attempts =
         0;

      successful_initializations =
         0;

      failed_initializations =
         0;

      calculation_attempts =
         0;

      successful_calculations =
         0;

      warning_calculations =
         0;

      partial_calculations =
         0;

      empty_calculations =
         0;

      failed_calculations =
         0;

      all_time_calculations =
         0;

      session_calculations =
         0;

      daily_calculations =
         0;

      weekly_calculations =
         0;

      monthly_calculations =
         0;

      quarterly_calculations =
         0;

      yearly_calculations =
         0;

      custom_calculations =
         0;

      execution_samples_scanned =
         0;

      execution_samples_selected =
         0;

      risk_samples_scanned =
         0;

      risk_samples_selected =
         0;

      recovery_samples_scanned =
         0;

      recovery_samples_selected =
         0;

      execution_validations =
         0;

      risk_validations =
         0;

      recovery_validations =
         0;

      capital_safety_veto_observations =
         0;

      reconciliation_observations =
         0;

      validation_failures =
         0;

      copy_failures =
         0;

      internal_failures =
         0;

      cumulative_calculation_microseconds =
         0;

      maximum_calculation_microseconds =
         0;

      initialization_time =
         0;

      latest_calculation_time =
         0;

      latest_success_time =
         0;

      latest_warning_time =
         0;

      latest_partial_time =
         0;

      latest_empty_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }

   double CalculationSuccessRatePercent()
     {
      if(calculation_attempts == 0)
         return(0.0);

      return(
         (double)successful_calculations/
         (double)calculation_attempts*
         100.0);
     }

   double AverageCalculationMicroseconds()
     {
      if(calculation_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_calculation_microseconds/
         (double)calculation_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Validate operational calculation result.                         |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsOperationalCalculationResult(
   SFTSAnalyticsOperationalCalculationResult &result,
   string                                    &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Analytics operational calculation result is not marked valid.";

      return(false);
     }

   if(result.calculation_id == 0 ||
      result.calculation_time <= 0)
     {
      error_message =
         "Analytics operational calculation identity is invalid.";

      return(false);
     }

   if(result.result <=
         FTS_ANALYTICS_RESULT_NONE ||
      result.result >
         FTS_ANALYTICS_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Analytics operational result classification is invalid.";

      return(false);
     }

   if(result.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      result.period >
         FTS_ANALYTICS_PERIOD_CUSTOM)
     {
      error_message =
         "Analytics operational period is invalid.";

      return(false);
     }

   if(result.available_execution_sample_count < 0 ||
      result.selected_execution_sample_count < 0 ||
      result.available_risk_sample_count < 0 ||
      result.selected_risk_sample_count < 0 ||
      result.available_recovery_sample_count < 0 ||
      result.selected_recovery_sample_count < 0)
     {
      error_message =
         "Analytics operational calculation contains a negative count.";

      return(false);
     }

   if(result.selected_execution_sample_count >
         result.available_execution_sample_count ||
      result.selected_risk_sample_count >
         result.available_risk_sample_count ||
      result.selected_recovery_sample_count >
         result.available_recovery_sample_count)
     {
      error_message =
         "Selected operational samples exceed available samples.";

      return(false);
     }

   if(result.successful &&
      !result.completed)
     {
      error_message =
         "Successful Analytics operational calculation is incomplete.";

      return(false);
     }

   if(result.execution_calculated &&
      !result.execution.valid)
     {
      error_message =
         "Analytics operational result lacks valid execution aggregate.";

      return(false);
     }

   if(result.risk_calculated &&
      !result.risk.valid)
     {
      error_message =
         "Analytics operational result lacks valid risk aggregate.";

      return(false);
     }

   if(result.recovery_calculated &&
      !result.recovery.valid)
     {
      error_message =
         "Analytics operational result lacks valid Recovery aggregate.";

      return(false);
     }

   if(result.capital_safety_veto_observed &&
      !result.risk.capital_safety_veto_observed &&
      !result.recovery.capital_safety_veto_observed)
     {
      error_message =
         "Operational result reports a veto absent from component aggregates.";

      return(false);
     }

   if(result.reconciliation_observed &&
      !result.recovery.reconciliation_observed)
     {
      error_message =
         "Operational result reports reconciliation absent from Recovery aggregate.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate operational calculator statistics.                      |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsOperationalCalculatorStatistics(
   SFTSAnalyticsOperationalCalculatorStatistics &statistics,
   string                                       &error_message)
  {
   error_message =
      "";

   if(statistics.successful_initializations+
      statistics.failed_initializations >
      statistics.initialization_attempts)
     {
      error_message =
         "Operational Analytics initialization outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_calculations+
      statistics.failed_calculations >
      statistics.calculation_attempts)
     {
      error_message =
         "Operational Analytics calculation outcomes exceed attempts.";

      return(false);
     }

   if(statistics.warning_calculations >
         statistics.successful_calculations ||
      statistics.partial_calculations >
         statistics.successful_calculations ||
      statistics.empty_calculations >
         statistics.successful_calculations)
     {
      error_message =
         "Operational Analytics sub-classifications exceed successful calculations.";

      return(false);
     }

   if(statistics.execution_samples_selected >
         statistics.execution_samples_scanned ||
      statistics.risk_samples_selected >
         statistics.risk_samples_scanned ||
      statistics.recovery_samples_selected >
         statistics.recovery_samples_scanned)
     {
      error_message =
         "Operational Analytics selected samples exceed scanned samples.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Execution, Risk, and Recovery calculator.                        |
//+------------------------------------------------------------------+
class CFTSAnalyticsOperationalCalculator
  {
private:
   SFTSAnalyticsConfig m_config;

   SFTSAnalyticsOperationalCalculationResult m_latest_result;

   SFTSAnalyticsExecutionAggregate m_latest_execution;
   SFTSAnalyticsRiskAggregate m_latest_risk;
   SFTSAnalyticsRecoveryAggregate m_latest_recovery;

   SFTSAnalyticsOperationalCalculatorStatistics m_statistics;

   ulong m_next_calculation_id;

   datetime m_initialization_time;
   datetime m_latest_calculation_time;

   bool m_initialized;
   bool m_calculation_available;

   //+------------------------------------------------------------------+
   //| Record calculation latency.                                     |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current_microseconds >=
            start_microseconds ?
         current_microseconds-
            start_microseconds :
         0;

      m_statistics.cumulative_calculation_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_calculation_microseconds)
         m_statistics.maximum_calculation_microseconds =
            elapsed;

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Record period classification.                                   |
   //+------------------------------------------------------------------+
   void RecordPeriod(
      const ENUM_FTS_ANALYTICS_PERIOD period)
     {
      switch(period)
        {
         case FTS_ANALYTICS_PERIOD_CURRENT_SESSION:
            m_statistics.session_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_DAILY:
            m_statistics.daily_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_WEEKLY:
            m_statistics.weekly_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_MONTHLY:
            m_statistics.monthly_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_QUARTERLY:
            m_statistics.quarterly_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_YEARLY:
            m_statistics.yearly_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_ALL_TIME:
            m_statistics.all_time_calculations++;
            break;

         case FTS_ANALYTICS_PERIOD_CUSTOM:
            m_statistics.custom_calculations++;
            break;

         default:
            break;
        }
     }

   //+------------------------------------------------------------------+
   //| Build empty execution aggregate.                                |
   //+------------------------------------------------------------------+
   void BuildEmptyExecutionAggregate(
      SFTSAnalyticsPeriodWindow &window,
      const datetime calculation_time,
      SFTSAnalyticsExecutionAggregate &aggregate)
     {
      aggregate.Reset();

      aggregate.period =
         window.period;

      aggregate.period_start =
         window.start_time;

      aggregate.period_end =
         window.end_time;

      aggregate.calculation_time =
         calculation_time;

      aggregate.dataset_empty =
         true;

      aggregate.complete =
         true;

      aggregate.valid =
         true;

      aggregate.message =
         "No execution samples were available for the selected period.";

      aggregate.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Calculate execution metrics.                                    |
   //+------------------------------------------------------------------+
   bool CalculateExecution(
      SFTSAnalyticsExecutionSample &samples[],
      const int sample_count,
      SFTSAnalyticsPeriodWindow &window,
      const datetime calculation_time,
      SFTSAnalyticsExecutionAggregate &aggregate,
      int &selected_count,
      string &error_message)
     {
      aggregate.Reset();

      selected_count =
         0;

      error_message =
         "";

      aggregate.period =
         window.period;

      aggregate.period_start =
         window.start_time;

      aggregate.period_end =
         window.end_time;

      aggregate.calculation_time =
         calculation_time;

      double total_slippage_points =
         0.0;

      double total_validation_latency =
         0.0;

      double total_order_check_latency =
         0.0;

      double total_order_send_latency =
         0.0;

      double total_latency =
         0.0;

      bool first_slippage =
         true;

      bool first_latency =
         true;

      for(int index = 0;
          index < sample_count;
          index++)
        {
         if(!FTSAnalyticsTimestampInWindow(
               samples[index].sample_time,
               window))
            continue;

         selected_count++;

         aggregate.total_requests++;

         aggregate.requested_volume +=
            samples[index].requested_volume;

         aggregate.filled_volume +=
            samples[index].filled_volume;

         aggregate.total_retry_count +=
            samples[index].retry_count;

         if(samples[index].retry_count >
            aggregate.maximum_retry_count)
            aggregate.maximum_retry_count =
               samples[index].retry_count;

         if(samples[index].retry_count > 0 ||
            samples[index].outcome ==
               FTS_ANALYTICS_EXECUTION_OUTCOME_RETRIED)
            aggregate.retried_requests++;

         switch(samples[index].outcome)
           {
            case FTS_ANALYTICS_EXECUTION_OUTCOME_FILLED:
               aggregate.filled_requests++;
               break;

            case FTS_ANALYTICS_EXECUTION_OUTCOME_PARTIALLY_FILLED:
               aggregate.partially_filled_requests++;
               break;

            case FTS_ANALYTICS_EXECUTION_OUTCOME_REJECTED:
               aggregate.rejected_requests++;
               break;

            case FTS_ANALYTICS_EXECUTION_OUTCOME_CANCELLED:
               aggregate.cancelled_requests++;
               break;

            case FTS_ANALYTICS_EXECUTION_OUTCOME_FAILED:
               aggregate.failed_requests++;
               break;

            case FTS_ANALYTICS_EXECUTION_OUTCOME_RETRIED:
               break;

            default:
               break;
           }

         total_slippage_points +=
            samples[index].slippage_points;

         if(first_slippage)
           {
            aggregate.maximum_slippage_points =
               samples[index].slippage_points;

            aggregate.minimum_slippage_points =
               samples[index].slippage_points;

            first_slippage =
               false;
           }
         else
           {
            if(samples[index].slippage_points >
               aggregate.maximum_slippage_points)
               aggregate.maximum_slippage_points =
                  samples[index].slippage_points;

            if(samples[index].slippage_points <
               aggregate.minimum_slippage_points)
               aggregate.minimum_slippage_points =
                  samples[index].slippage_points;
           }

         total_validation_latency +=
            (double)samples[index].validation_latency_microseconds;

         total_order_check_latency +=
            (double)samples[index].order_check_latency_microseconds;

         total_order_send_latency +=
            (double)samples[index].order_send_latency_microseconds;

         total_latency +=
            (double)samples[index].total_latency_microseconds;

         if(first_latency)
           {
            aggregate.maximum_total_latency_microseconds =
               samples[index].total_latency_microseconds;

            aggregate.minimum_total_latency_microseconds =
               samples[index].total_latency_microseconds;

            first_latency =
               false;
           }
         else
           {
            if(samples[index].total_latency_microseconds >
               aggregate.maximum_total_latency_microseconds)
               aggregate.maximum_total_latency_microseconds =
                  samples[index].total_latency_microseconds;

            if(samples[index].total_latency_microseconds <
               aggregate.minimum_total_latency_microseconds)
               aggregate.minimum_total_latency_microseconds =
                  samples[index].total_latency_microseconds;
           }
        }

      if(selected_count == 0)
        {
         BuildEmptyExecutionAggregate(
            window,
            calculation_time,
            aggregate);

         return(true);
        }

      aggregate.fill_ratio_percent =
         FTSAnalyticsSafePercent(
            aggregate.filled_volume,
            aggregate.requested_volume);

      aggregate.fill_rate_percent =
         FTSAnalyticsSafePercent(
            (double)(aggregate.filled_requests+
                     aggregate.partially_filled_requests),
            (double)aggregate.total_requests);

      aggregate.rejection_rate_percent =
         FTSAnalyticsSafePercent(
            (double)aggregate.rejected_requests,
            (double)aggregate.total_requests);

      aggregate.failure_rate_percent =
         FTSAnalyticsSafePercent(
            (double)aggregate.failed_requests,
            (double)aggregate.total_requests);

      aggregate.retry_rate_percent =
         FTSAnalyticsSafePercent(
            (double)aggregate.retried_requests,
            (double)aggregate.total_requests);

      aggregate.average_slippage_points =
         FTSAnalyticsSafeDivide(
            total_slippage_points,
            (double)selected_count);

      aggregate.average_validation_latency_microseconds =
         FTSAnalyticsSafeDivide(
            total_validation_latency,
            (double)selected_count);

      aggregate.average_order_check_latency_microseconds =
         FTSAnalyticsSafeDivide(
            total_order_check_latency,
            (double)selected_count);

      aggregate.average_order_send_latency_microseconds =
         FTSAnalyticsSafeDivide(
            total_order_send_latency,
            (double)selected_count);

      aggregate.average_total_latency_microseconds =
         FTSAnalyticsSafeDivide(
            total_latency,
            (double)selected_count);

      aggregate.dataset_empty =
         false;

      aggregate.complete =
         true;

      aggregate.valid =
         true;

      aggregate.message =
         StringFormat(
            "Execution Analytics calculated from %d samples.",
            selected_count);

      aggregate.error_message =
         "";

      return(
         FTSValidateAnalyticsExecutionAggregate(
            aggregate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build empty risk aggregate.                                     |
   //+------------------------------------------------------------------+
   void BuildEmptyRiskAggregate(
      SFTSAnalyticsPeriodWindow &window,
      const datetime calculation_time,
      SFTSAnalyticsRiskAggregate &aggregate)
     {
      aggregate.Reset();

      aggregate.period =
         window.period;

      aggregate.period_start =
         window.start_time;

      aggregate.period_end =
         window.end_time;

      aggregate.calculation_time =
         calculation_time;

      aggregate.dataset_empty =
         true;

      aggregate.complete =
         true;

      aggregate.valid =
         true;

      aggregate.message =
         "No risk samples were available for the selected period.";

      aggregate.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Calculate risk and exposure metrics.                            |
   //+------------------------------------------------------------------+
   bool CalculateRisk(
      SFTSAnalyticsRiskSample &samples[],
      const int sample_count,
      SFTSAnalyticsPeriodWindow &window,
      const datetime calculation_time,
      SFTSAnalyticsRiskAggregate &aggregate,
      int &selected_count,
      string &error_message)
     {
      aggregate.Reset();

      selected_count =
         0;

      error_message =
         "";

      aggregate.period =
         window.period;

      aggregate.period_start =
         window.start_time;

      aggregate.period_end =
         window.end_time;

      aggregate.calculation_time =
         calculation_time;

      double total_open_risk_amount =
         0.0;

      double total_open_risk_percent =
         0.0;

      double total_gross_exposure =
         0.0;

      double total_net_exposure =
         0.0;

      double total_margin_used =
         0.0;

      bool first_sample =
         true;

      for(int index = 0;
          index < sample_count;
          index++)
        {
         if(!FTSAnalyticsTimestampInWindow(
               samples[index].sample_time,
               window))
            continue;

         selected_count++;

         aggregate.sample_count++;

         total_open_risk_amount +=
            samples[index].open_risk_amount;

         total_open_risk_percent +=
            samples[index].open_risk_percent;

         total_gross_exposure +=
            samples[index].gross_exposure_amount;

         total_net_exposure +=
            MathAbs(
               samples[index].net_exposure_amount);

         total_margin_used +=
            samples[index].margin_used;

         if(samples[index].open_risk_amount >
            aggregate.maximum_open_risk_amount)
            aggregate.maximum_open_risk_amount =
               samples[index].open_risk_amount;

         if(samples[index].open_risk_percent >
            aggregate.maximum_open_risk_percent)
            aggregate.maximum_open_risk_percent =
               samples[index].open_risk_percent;

         if(samples[index].gross_exposure_amount >
            aggregate.maximum_gross_exposure_amount)
            aggregate.maximum_gross_exposure_amount =
               samples[index].gross_exposure_amount;

         if(MathAbs(samples[index].net_exposure_amount) >
            aggregate.maximum_net_exposure_amount)
            aggregate.maximum_net_exposure_amount =
               MathAbs(
                  samples[index].net_exposure_amount);

         if(samples[index].margin_used >
            aggregate.maximum_margin_used)
            aggregate.maximum_margin_used =
               samples[index].margin_used;

         if(samples[index].daily_loss_amount >
            aggregate.maximum_daily_loss_amount)
            aggregate.maximum_daily_loss_amount =
               samples[index].daily_loss_amount;

         if(samples[index].daily_loss_percent >
            aggregate.maximum_daily_loss_percent)
            aggregate.maximum_daily_loss_percent =
               samples[index].daily_loss_percent;

         if(samples[index].current_drawdown_amount >
            aggregate.maximum_drawdown_amount)
            aggregate.maximum_drawdown_amount =
               samples[index].current_drawdown_amount;

         if(samples[index].current_drawdown_percent >
            aggregate.maximum_drawdown_percent)
            aggregate.maximum_drawdown_percent =
               samples[index].current_drawdown_percent;

         if(first_sample)
           {
            aggregate.minimum_free_margin =
               samples[index].free_margin;

            aggregate.minimum_margin_level_percent =
               samples[index].margin_level_percent;

            first_sample =
               false;
           }
         else
           {
            if(samples[index].free_margin <
               aggregate.minimum_free_margin)
               aggregate.minimum_free_margin =
                  samples[index].free_margin;

            if(samples[index].margin_level_percent <
               aggregate.minimum_margin_level_percent)
               aggregate.minimum_margin_level_percent =
                  samples[index].margin_level_percent;
           }

         if(samples[index].risk_veto_active)
           {
            aggregate.veto_sample_count++;

            aggregate.capital_safety_veto_observed =
               true;
           }

         if(samples[index].daily_loss_limit_reached)
            aggregate.daily_loss_limit_count++;

         if(samples[index].drawdown_limit_reached)
            aggregate.drawdown_limit_count++;

         if(samples[index].exposure_limit_reached)
            aggregate.exposure_limit_count++;
        }

      if(selected_count == 0)
        {
         BuildEmptyRiskAggregate(
            window,
            calculation_time,
            aggregate);

         return(true);
        }

      aggregate.average_open_risk_amount =
         FTSAnalyticsSafeDivide(
            total_open_risk_amount,
            (double)selected_count);

      aggregate.average_open_risk_percent =
         FTSAnalyticsSafeDivide(
            total_open_risk_percent,
            (double)selected_count);

      aggregate.average_gross_exposure_amount =
         FTSAnalyticsSafeDivide(
            total_gross_exposure,
            (double)selected_count);

      aggregate.average_net_exposure_amount =
         FTSAnalyticsSafeDivide(
            total_net_exposure,
            (double)selected_count);

      aggregate.average_margin_used =
         FTSAnalyticsSafeDivide(
            total_margin_used,
            (double)selected_count);

      aggregate.veto_rate_percent =
         FTSAnalyticsSafePercent(
            (double)aggregate.veto_sample_count,
            (double)aggregate.sample_count);

      aggregate.dataset_empty =
         false;

      aggregate.complete =
         true;

      aggregate.valid =
         true;

      aggregate.message =
         StringFormat(
            "Risk Analytics calculated from %d samples.",
            selected_count);

      aggregate.error_message =
         "";

      return(
         FTSValidateAnalyticsRiskAggregate(
            aggregate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build empty Recovery aggregate.                                 |
   //+------------------------------------------------------------------+
   void BuildEmptyRecoveryAggregate(
      SFTSAnalyticsPeriodWindow &window,
      const datetime calculation_time,
      SFTSAnalyticsRecoveryAggregate &aggregate)
     {
      aggregate.Reset();

      aggregate.period =
         window.period;

      aggregate.period_start =
         window.start_time;

      aggregate.period_end =
         window.end_time;

      aggregate.calculation_time =
         calculation_time;

      aggregate.dataset_empty =
         true;

      aggregate.complete =
         true;

      aggregate.valid =
         true;

      aggregate.message =
         "No Recovery samples were available for the selected period.";

      aggregate.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Calculate Recovery reliability metrics.                         |
   //+------------------------------------------------------------------+
   bool CalculateRecovery(
      SFTSAnalyticsRecoverySample &samples[],
      const int sample_count,
      SFTSAnalyticsPeriodWindow &window,
      const datetime calculation_time,
      SFTSAnalyticsRecoveryAggregate &aggregate,
      int &selected_count,
      string &error_message)
     {
      aggregate.Reset();

      selected_count =
         0;

      error_message =
         "";

      aggregate.period =
         window.period;

      aggregate.period_start =
         window.start_time;

      aggregate.period_end =
         window.end_time;

      aggregate.calculation_time =
         calculation_time;

      double total_latency =
         0.0;

      bool first_latency =
         true;

      for(int index = 0;
          index < sample_count;
          index++)
        {
         if(!FTSAnalyticsTimestampInWindow(
               samples[index].sample_time,
               window))
            continue;

         selected_count++;

         aggregate.total_recovery_runs++;

         switch(samples[index].outcome)
           {
            case FTS_ANALYTICS_RECOVERY_OUTCOME_HEALTHY:
               aggregate.healthy_runs++;
               break;

            case FTS_ANALYTICS_RECOVERY_OUTCOME_WARNING:
               aggregate.warning_runs++;
               break;

            case FTS_ANALYTICS_RECOVERY_OUTCOME_RECONCILIATION_REQUIRED:
               aggregate.reconciliation_runs++;
               break;

            case FTS_ANALYTICS_RECOVERY_OUTCOME_VETOED:
               aggregate.vetoed_runs++;
               break;

            case FTS_ANALYTICS_RECOVERY_OUTCOME_FAILED:
               aggregate.failed_runs++;
               break;

            default:
               break;
           }

         aggregate.total_broker_positions +=
            samples[index].broker_position_count;

         aggregate.total_expected_positions +=
            samples[index].expected_position_count;

         aggregate.total_exact_matches +=
            samples[index].exact_match_count;

         aggregate.total_reconstructed_positions +=
            samples[index].reconstructed_position_count;

         aggregate.total_updated_positions +=
            samples[index].updated_position_count;

         aggregate.total_duplicates +=
            samples[index].duplicate_count;

         aggregate.total_missing_positions +=
            samples[index].missing_position_count;

         aggregate.total_unknown_positions +=
            samples[index].unknown_position_count;

         aggregate.total_unresolved_items +=
            samples[index].unresolved_count;

         aggregate.total_safety_findings +=
            samples[index].safety_finding_count;

         total_latency +=
            (double)samples[index].total_latency_microseconds;

         if(first_latency)
           {
            aggregate.maximum_total_latency_microseconds =
               samples[index].total_latency_microseconds;

            aggregate.minimum_total_latency_microseconds =
               samples[index].total_latency_microseconds;

            first_latency =
               false;
           }
         else
           {
            if(samples[index].total_latency_microseconds >
               aggregate.maximum_total_latency_microseconds)
               aggregate.maximum_total_latency_microseconds =
                  samples[index].total_latency_microseconds;

            if(samples[index].total_latency_microseconds <
               aggregate.minimum_total_latency_microseconds)
               aggregate.minimum_total_latency_microseconds =
                  samples[index].total_latency_microseconds;
           }

         if(samples[index].reconciliation_required)
            aggregate.reconciliation_observed =
               true;

         if(samples[index].capital_safety_veto)
            aggregate.capital_safety_veto_observed =
               true;
        }

      if(selected_count == 0)
        {
         BuildEmptyRecoveryAggregate(
            window,
            calculation_time,
            aggregate);

         return(true);
        }

      aggregate.healthy_rate_percent =
         FTSAnalyticsSafePercent(
            (double)aggregate.healthy_runs,
            (double)aggregate.total_recovery_runs);

      aggregate.reconciliation_rate_percent =
         FTSAnalyticsSafePercent(
            (double)aggregate.reconciliation_runs,
            (double)aggregate.total_recovery_runs);

      aggregate.veto_rate_percent =
         FTSAnalyticsSafePercent(
            (double)aggregate.vetoed_runs,
            (double)aggregate.total_recovery_runs);

      aggregate.failure_rate_percent =
         FTSAnalyticsSafePercent(
            (double)aggregate.failed_runs,
            (double)aggregate.total_recovery_runs);

      aggregate.average_total_latency_microseconds =
         FTSAnalyticsSafeDivide(
            total_latency,
            (double)aggregate.total_recovery_runs);

      aggregate.dataset_empty =
         false;

      aggregate.complete =
         true;

      aggregate.valid =
         true;

      aggregate.message =
         StringFormat(
            "Recovery Analytics calculated from %d runs.",
            selected_count);

      aggregate.error_message =
         "";

      return(
         FTSValidateAnalyticsRecoveryAggregate(
            aggregate,
            error_message));
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSAnalyticsOperationalCalculator()
     {
      m_config.SetDefaults();

      m_latest_result.Reset();

      m_latest_execution.Reset();
      m_latest_risk.Reset();
      m_latest_recovery.Reset();

      m_statistics.Reset();

      m_next_calculation_id =
         1;

      m_initialization_time =
         0;

      m_latest_calculation_time =
         0;

      m_initialized =
         false;

      m_calculation_available =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize calculator.                                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSAnalyticsConfig &configuration,
      string              &error_message)
     {
      error_message =
         "";

      m_statistics.initialization_attempts++;

      if(m_initialized)
        {
         error_message =
            "Analytics Operational Calculator is already initialized.";

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Operational Calculator initialization time.";

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_config =
         configuration;

      m_latest_result.Reset();

      m_latest_execution.Reset();
      m_latest_risk.Reset();
      m_latest_recovery.Reset();

      m_statistics.Reset();

      m_statistics.initialization_attempts =
         1;

      m_statistics.successful_initializations =
         1;

      m_statistics.initialization_time =
         current_time;

      m_next_calculation_id =
         1;

      m_initialization_time =
         current_time;

      m_latest_calculation_time =
         0;

      m_initialized =
         true;

      m_calculation_available =
         false;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Calculate predefined period.                                    |
   //+------------------------------------------------------------------+
   bool Calculate(
      CFTSAnalyticsSampleCollector &collector,
      const ENUM_FTS_ANALYTICS_PERIOD period,
      SFTSAnalyticsOperationalCalculationResult &result,
      string &error_message)
     {
      return(
         CalculateCustom(
            collector,
            period,
            0,
            0,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Calculate predefined or custom period.                          |
   //+------------------------------------------------------------------+
   bool CalculateCustom(
      CFTSAnalyticsSampleCollector &collector,
      const ENUM_FTS_ANALYTICS_PERIOD period,
      const datetime custom_start_time,
      const datetime custom_end_time,
      SFTSAnalyticsOperationalCalculationResult &result,
      string &error_message)
     {
      result.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.calculation_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Operational Calculator is not initialized.";

         m_statistics.failed_calculations++;
         m_statistics.latest_failure_time =
            FTSAnalyticsSafeCurrentTime();
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(!collector.IsInitialized())
        {
         error_message =
            "Analytics Sample Collector is not initialized.";

         m_statistics.failed_calculations++;
         m_statistics.latest_failure_time =
            FTSAnalyticsSafeCurrentTime();
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_next_calculation_id == 0)
        {
         error_message =
            "Operational Analytics calculation identifier overflow.";

         m_statistics.failed_calculations++;
         m_statistics.internal_failures++;
         m_statistics.latest_failure_time =
            FTSAnalyticsSafeCurrentTime();
         m_statistics.last_error =
            error_message;

         return(false);
        }

      const ulong calculation_id =
         m_next_calculation_id;

      m_next_calculation_id++;

      const datetime calculation_time =
         FTSAnalyticsSafeCurrentTime();

      SFTSAnalyticsPeriodWindow window;
      window.Reset();

      if(!FTSResolveAnalyticsPeriodWindow(
            period,
            custom_start_time,
            custom_end_time,
            window,
            error_message))
        {
         m_statistics.failed_calculations++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            calculation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      RecordPeriod(
         period);

      SFTSAnalyticsExecutionSample execution_samples[];
      SFTSAnalyticsRiskSample risk_samples[];
      SFTSAnalyticsRecoverySample recovery_samples[];

      int execution_count =
         0;

      int risk_count =
         0;

      int recovery_count =
         0;

      string copy_error =
         "";

      if(m_config.collect_execution_metrics)
        {
         if(!collector.CopyExecutionSamples(
               execution_samples,
               execution_count,
               copy_error))
           {
            error_message =
               copy_error;

            m_statistics.failed_calculations++;
            m_statistics.copy_failures++;
            m_statistics.latest_failure_time =
               calculation_time;
            m_statistics.last_error =
               error_message;

            return(false);
           }
        }

      if(m_config.collect_risk_metrics)
        {
         if(!collector.CopyRiskSamples(
               risk_samples,
               risk_count,
               copy_error))
           {
            ArrayFree(
               execution_samples);

            error_message =
               copy_error;

            m_statistics.failed_calculations++;
            m_statistics.copy_failures++;
            m_statistics.latest_failure_time =
               calculation_time;
            m_statistics.last_error =
               error_message;

            return(false);
           }
        }

      if(m_config.collect_recovery_metrics)
        {
         if(!collector.CopyRecoverySamples(
               recovery_samples,
               recovery_count,
               copy_error))
           {
            ArrayFree(
               execution_samples);

            ArrayFree(
               risk_samples);

            error_message =
               copy_error;

            m_statistics.failed_calculations++;
            m_statistics.copy_failures++;
            m_statistics.latest_failure_time =
               calculation_time;
            m_statistics.last_error =
               error_message;

            return(false);
           }
        }

      m_statistics.execution_samples_scanned +=
         (ulong)execution_count;

      m_statistics.risk_samples_scanned +=
         (ulong)risk_count;

      m_statistics.recovery_samples_scanned +=
         (ulong)recovery_count;

      SFTSAnalyticsExecutionAggregate execution_aggregate;
      execution_aggregate.Reset();

      SFTSAnalyticsRiskAggregate risk_aggregate;
      risk_aggregate.Reset();

      SFTSAnalyticsRecoveryAggregate recovery_aggregate;
      recovery_aggregate.Reset();

      int selected_execution_count =
         0;

      int selected_risk_count =
         0;

      int selected_recovery_count =
         0;

      string calculation_error =
         "";

      if(!CalculateExecution(
            execution_samples,
            execution_count,
            window,
            calculation_time,
            execution_aggregate,
            selected_execution_count,
            calculation_error))
        {
         ArrayFree(
            execution_samples);

         ArrayFree(
            risk_samples);

         ArrayFree(
            recovery_samples);

         error_message =
            calculation_error;

         m_statistics.failed_calculations++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            calculation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_statistics.execution_validations++;

      if(!CalculateRisk(
            risk_samples,
            risk_count,
            window,
            calculation_time,
            risk_aggregate,
            selected_risk_count,
            calculation_error))
        {
         ArrayFree(
            execution_samples);

         ArrayFree(
            risk_samples);

         ArrayFree(
            recovery_samples);

         error_message =
            calculation_error;

         m_statistics.failed_calculations++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            calculation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_statistics.risk_validations++;

      if(!CalculateRecovery(
            recovery_samples,
            recovery_count,
            window,
            calculation_time,
            recovery_aggregate,
            selected_recovery_count,
            calculation_error))
        {
         ArrayFree(
            execution_samples);

         ArrayFree(
            risk_samples);

         ArrayFree(
            recovery_samples);

         error_message =
            calculation_error;

         m_statistics.failed_calculations++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            calculation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_statistics.recovery_validations++;

      m_statistics.execution_samples_selected +=
         (ulong)selected_execution_count;

      m_statistics.risk_samples_selected +=
         (ulong)selected_risk_count;

      m_statistics.recovery_samples_selected +=
         (ulong)selected_recovery_count;

      result.calculation_id =
         calculation_id;

      result.period =
         period;

      result.period_window =
         window;

      result.execution =
         execution_aggregate;

      result.risk =
         risk_aggregate;

      result.recovery =
         recovery_aggregate;

      result.available_execution_sample_count =
         execution_count;

      result.selected_execution_sample_count =
         selected_execution_count;

      result.available_risk_sample_count =
         risk_count;

      result.selected_risk_sample_count =
         selected_risk_count;

      result.available_recovery_sample_count =
         recovery_count;

      result.selected_recovery_sample_count =
         selected_recovery_count;

      result.calculation_time =
         calculation_time;

      result.elapsed_microseconds =
         RecordLatency(
            start_microseconds);

      result.execution_calculated =
         true;

      result.risk_calculated =
         true;

      result.recovery_calculated =
         true;

      const int populated_category_count =
         (execution_aggregate.dataset_empty ? 0 : 1)+
         (risk_aggregate.dataset_empty ? 0 : 1)+
         (recovery_aggregate.dataset_empty ? 0 : 1);

      const int enabled_category_count =
         (m_config.collect_execution_metrics ? 1 : 0)+
         (m_config.collect_risk_metrics ? 1 : 0)+
         (m_config.collect_recovery_metrics ? 1 : 0);

      result.empty_dataset =
         populated_category_count == 0;

      result.partial_data =
         populated_category_count > 0 &&
         populated_category_count <
            enabled_category_count;

      result.capital_safety_veto_observed =
         risk_aggregate.capital_safety_veto_observed ||
         recovery_aggregate.capital_safety_veto_observed;

      result.reconciliation_observed =
         recovery_aggregate.reconciliation_observed;

      result.completed =
         true;

      result.successful =
         true;

      result.valid =
         true;

      if(result.empty_dataset)
        {
         result.result =
            FTS_ANALYTICS_RESULT_EMPTY_DATASET;

         result.message =
            "Operational Analytics completed with an empty dataset.";

         m_statistics.empty_calculations++;
         m_statistics.latest_empty_time =
            calculation_time;
        }
      else
      if(result.partial_data)
        {
         result.result =
            FTS_ANALYTICS_RESULT_PARTIAL_DATA;

         result.message =
            "Operational Analytics completed with partial data.";

         m_statistics.warning_calculations++;
         m_statistics.partial_calculations++;

         m_statistics.latest_warning_time =
            calculation_time;

         m_statistics.latest_partial_time =
            calculation_time;
        }
      else
      if(result.capital_safety_veto_observed ||
         result.reconciliation_observed)
        {
         result.result =
            FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING;

         result.message =
            "Operational Analytics completed with safety observations.";

         m_statistics.warning_calculations++;
         m_statistics.latest_warning_time =
            calculation_time;
        }
      else
        {
         result.result =
            FTS_ANALYTICS_RESULT_COMPLETED;

         result.message =
            "Execution, Risk, and Recovery Analytics completed.";
        }

      result.error_message =
         "";

      if(result.capital_safety_veto_observed)
         m_statistics.capital_safety_veto_observations++;

      if(result.reconciliation_observed)
         m_statistics.reconciliation_observations++;

      string validation_error =
         "";

      if(!FTSValidateAnalyticsOperationalCalculationResult(
            result,
            validation_error))
        {
         result.valid =
            false;

         result.successful =
            false;

         result.completed =
            false;

         result.result =
            FTS_ANALYTICS_RESULT_VALIDATION_FAILED;

         result.error_message =
            validation_error;

         m_statistics.failed_calculations++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            calculation_time;
         m_statistics.last_error =
            validation_error;

         ArrayFree(
            execution_samples);

         ArrayFree(
            risk_samples);

         ArrayFree(
            recovery_samples);

         error_message =
            validation_error;

         return(false);
        }

      m_latest_result =
         result;

      m_latest_execution =
         execution_aggregate;

      m_latest_risk =
         risk_aggregate;

      m_latest_recovery =
         recovery_aggregate;

      m_latest_calculation_time =
         calculation_time;

      m_calculation_available =
         true;

      m_statistics.successful_calculations++;

      m_statistics.latest_calculation_time =
         calculation_time;

      m_statistics.latest_success_time =
         calculation_time;

      m_statistics.last_error =
         "";

      ArrayFree(
         execution_samples);

      ArrayFree(
         risk_samples);

      ArrayFree(
         recovery_samples);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest execution aggregate.                              |
   //+------------------------------------------------------------------+
   bool GetLatestExecutionAggregate(
      SFTSAnalyticsExecutionAggregate &aggregate,
      string                          &error_message)
     {
      aggregate.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_calculation_available ||
         !m_latest_execution.valid)
        {
         error_message =
            "Latest execution Analytics aggregate is unavailable.";

         return(false);
        }

      aggregate =
         m_latest_execution;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest risk aggregate.                                   |
   //+------------------------------------------------------------------+
   bool GetLatestRiskAggregate(
      SFTSAnalyticsRiskAggregate &aggregate,
      string                     &error_message)
     {
      aggregate.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_calculation_available ||
         !m_latest_risk.valid)
        {
         error_message =
            "Latest risk Analytics aggregate is unavailable.";

         return(false);
        }

      aggregate =
         m_latest_risk;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest Recovery aggregate.                               |
   //+------------------------------------------------------------------+
   bool GetLatestRecoveryAggregate(
      SFTSAnalyticsRecoveryAggregate &aggregate,
      string                         &error_message)
     {
      aggregate.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_calculation_available ||
         !m_latest_recovery.valid)
        {
         error_message =
            "Latest Recovery Analytics aggregate is unavailable.";

         return(false);
        }

      aggregate =
         m_latest_recovery;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest complete result.                                  |
   //+------------------------------------------------------------------+
   bool GetLatestResult(
      SFTSAnalyticsOperationalCalculationResult &result,
      string                                    &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_calculation_available ||
         !m_latest_result.valid)
        {
         error_message =
            "Latest operational Analytics result is unavailable.";

         return(false);
        }

      result =
         m_latest_result;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return calculator statistics.                                   |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSAnalyticsOperationalCalculatorStatistics &statistics,
      string                                       &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Operational Calculator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateAnalyticsOperationalCalculatorStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query initialization state.                                     |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Query calculation availability.                                 |
   //+------------------------------------------------------------------+
   bool HasCalculation()
     {
      return(
         m_initialized &&
         m_calculation_available);
     }

   //+------------------------------------------------------------------+
   //| Clear calculated aggregates.                                    |
   //+------------------------------------------------------------------+
   void Clear()
     {
      m_latest_result.Reset();

      m_latest_execution.Reset();
      m_latest_risk.Reset();
      m_latest_recovery.Reset();

      m_latest_calculation_time =
         0;

      m_calculation_available =
         false;
     }

   //+------------------------------------------------------------------+
   //| Shutdown calculator.                                            |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      Clear();

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_calculation_id =
         1;

      m_initialization_time =
         0;

      m_initialized =
         false;
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 23 Part 5 - Reporting, Snapshots, and Serialization        |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Report output classification.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_REPORT_FORMAT
  {
   FTS_ANALYTICS_REPORT_FORMAT_NONE = 0,
   FTS_ANALYTICS_REPORT_FORMAT_HUMAN_READABLE,
   FTS_ANALYTICS_REPORT_FORMAT_COMPACT,
   FTS_ANALYTICS_REPORT_FORMAT_CSV
  };

//+------------------------------------------------------------------+
//| Dashboard section.                                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_DASHBOARD_SECTION
  {
   FTS_ANALYTICS_DASHBOARD_SECTION_NONE = 0,
   FTS_ANALYTICS_DASHBOARD_SECTION_SYSTEM,
   FTS_ANALYTICS_DASHBOARD_SECTION_PERFORMANCE,
   FTS_ANALYTICS_DASHBOARD_SECTION_DRAWDOWN,
   FTS_ANALYTICS_DASHBOARD_SECTION_EXECUTION,
   FTS_ANALYTICS_DASHBOARD_SECTION_RISK,
   FTS_ANALYTICS_DASHBOARD_SECTION_RECOVERY
  };

//+------------------------------------------------------------------+
//| Dashboard metric severity.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_METRIC_SEVERITY
  {
   FTS_ANALYTICS_METRIC_SEVERITY_NONE = 0,
   FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION,
   FTS_ANALYTICS_METRIC_SEVERITY_HEALTHY,
   FTS_ANALYTICS_METRIC_SEVERITY_WARNING,
   FTS_ANALYTICS_METRIC_SEVERITY_CRITICAL
  };

//+------------------------------------------------------------------+
//| Dashboard value type.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_ANALYTICS_VALUE_TYPE
  {
   FTS_ANALYTICS_VALUE_TYPE_NONE = 0,
   FTS_ANALYTICS_VALUE_TYPE_INTEGER,
   FTS_ANALYTICS_VALUE_TYPE_NUMBER,
   FTS_ANALYTICS_VALUE_TYPE_CURRENCY,
   FTS_ANALYTICS_VALUE_TYPE_PERCENT,
   FTS_ANALYTICS_VALUE_TYPE_DURATION_SECONDS,
   FTS_ANALYTICS_VALUE_TYPE_DURATION_MICROSECONDS,
   FTS_ANALYTICS_VALUE_TYPE_BOOLEAN,
   FTS_ANALYTICS_VALUE_TYPE_TEXT
  };

//+------------------------------------------------------------------+
//| One presentation-neutral dashboard metric.                       |
//+------------------------------------------------------------------+
struct SFTSAnalyticsDashboardRow
  {
   ulong row_id;

   ENUM_FTS_ANALYTICS_DASHBOARD_SECTION section;
   ENUM_FTS_ANALYTICS_METRIC_SEVERITY severity;
   ENUM_FTS_ANALYTICS_VALUE_TYPE value_type;

   int display_order;

   string metric_key;
   string label;
   string formatted_value;
   string unit;
   string description;

   double numeric_value;
   long integer_value;

   bool boolean_value;
   bool available;
   bool valid;

   void Reset()
     {
      row_id =
         0;

      section =
         FTS_ANALYTICS_DASHBOARD_SECTION_NONE;

      severity =
         FTS_ANALYTICS_METRIC_SEVERITY_NONE;

      value_type =
         FTS_ANALYTICS_VALUE_TYPE_NONE;

      display_order =
         0;

      metric_key =
         "";

      label =
         "";

      formatted_value =
         "";

      unit =
         "";

      description =
         "";

      numeric_value =
         0.0;

      integer_value =
         0;

      boolean_value =
         false;

      available =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Complete immutable Analytics report.                             |
//+------------------------------------------------------------------+
struct SFTSAnalyticsReport
  {
   ulong report_id;

   ENUM_FTS_ANALYTICS_RESULT result;
   ENUM_FTS_ANALYTICS_PERIOD period;

   SFTSAnalyticsSnapshot snapshot;
   SFTSAnalyticsDrawdownAggregate drawdown;

   datetime period_start;
   datetime period_end;
   datetime report_time;

   int dashboard_row_count;

   bool performance_available;
   bool drawdown_available;
   bool execution_available;
   bool risk_available;
   bool recovery_available;

   bool empty_dataset;
   bool partial_data;
   bool stale_data;

   bool capital_safety_veto_observed;
   bool reconciliation_observed;

   bool operational;
   bool successful;
   bool valid;

   string human_summary;
   string compact_summary;
   string csv_header;
   string csv_record;

   string message;
   string error_message;

   void Reset()
     {
      report_id =
         0;

      result =
         FTS_ANALYTICS_RESULT_NONE;

      period =
         FTS_ANALYTICS_PERIOD_NONE;

      snapshot.Reset();
      drawdown.Reset();

      period_start =
         0;

      period_end =
         0;

      report_time =
         0;

      dashboard_row_count =
         0;

      performance_available =
         false;

      drawdown_available =
         false;

      execution_available =
         false;

      risk_available =
         false;

      recovery_available =
         false;

      empty_dataset =
         true;

      partial_data =
         false;

      stale_data =
         false;

      capital_safety_veto_observed =
         false;

      reconciliation_observed =
         false;

      operational =
         false;

      successful =
         false;

      valid =
         false;

      human_summary =
         "";

      compact_summary =
         "";

      csv_header =
         "";

      csv_record =
         "";

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Reporting coordinator statistics.                                |
//+------------------------------------------------------------------+
struct SFTSAnalyticsReportingStatistics
  {
   ulong initialization_attempts;
   ulong successful_initializations;
   ulong failed_initializations;

   ulong report_attempts;
   ulong successful_reports;
   ulong partial_reports;
   ulong empty_reports;
   ulong warning_reports;
   ulong failed_reports;

   ulong dashboard_rows_created;

   ulong human_summaries_created;
   ulong compact_summaries_created;
   ulong csv_records_created;

   ulong performance_results_consumed;
   ulong operational_results_consumed;
   ulong collection_health_evaluations;

   ulong stale_data_observations;
   ulong capital_safety_veto_observations;
   ulong reconciliation_observations;

   ulong validation_failures;
   ulong source_query_failures;
   ulong allocation_failures;
   ulong internal_failures;

   ulong cumulative_report_microseconds;
   ulong maximum_report_microseconds;

   datetime initialization_time;
   datetime latest_report_time;
   datetime latest_success_time;
   datetime latest_partial_time;
   datetime latest_warning_time;
   datetime latest_empty_time;
   datetime latest_failure_time;
   datetime latest_shutdown_time;

   string last_error;

   void Reset()
     {
      initialization_attempts =
         0;

      successful_initializations =
         0;

      failed_initializations =
         0;

      report_attempts =
         0;

      successful_reports =
         0;

      partial_reports =
         0;

      empty_reports =
         0;

      warning_reports =
         0;

      failed_reports =
         0;

      dashboard_rows_created =
         0;

      human_summaries_created =
         0;

      compact_summaries_created =
         0;

      csv_records_created =
         0;

      performance_results_consumed =
         0;

      operational_results_consumed =
         0;

      collection_health_evaluations =
         0;

      stale_data_observations =
         0;

      capital_safety_veto_observations =
         0;

      reconciliation_observations =
         0;

      validation_failures =
         0;

      source_query_failures =
         0;

      allocation_failures =
         0;

      internal_failures =
         0;

      cumulative_report_microseconds =
         0;

      maximum_report_microseconds =
         0;

      initialization_time =
         0;

      latest_report_time =
         0;

      latest_success_time =
         0;

      latest_partial_time =
         0;

      latest_warning_time =
         0;

      latest_empty_time =
         0;

      latest_failure_time =
         0;

      latest_shutdown_time =
         0;

      last_error =
         "";
     }

   double ReportSuccessRatePercent()
     {
      if(report_attempts == 0)
         return(0.0);

      return(
         (double)successful_reports/
         (double)report_attempts*
         100.0);
     }

   double AverageReportMicroseconds()
     {
      if(report_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_report_microseconds/
         (double)report_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Convert report format to text.                                   |
//+------------------------------------------------------------------+
string FTSAnalyticsReportFormatToString(
   const ENUM_FTS_ANALYTICS_REPORT_FORMAT format)
  {
   switch(format)
     {
      case FTS_ANALYTICS_REPORT_FORMAT_NONE:
         return("NONE");

      case FTS_ANALYTICS_REPORT_FORMAT_HUMAN_READABLE:
         return("HUMAN_READABLE");

      case FTS_ANALYTICS_REPORT_FORMAT_COMPACT:
         return("COMPACT");

      case FTS_ANALYTICS_REPORT_FORMAT_CSV:
         return("CSV");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert dashboard section to text.                               |
//+------------------------------------------------------------------+
string FTSAnalyticsDashboardSectionToString(
   const ENUM_FTS_ANALYTICS_DASHBOARD_SECTION section)
  {
   switch(section)
     {
      case FTS_ANALYTICS_DASHBOARD_SECTION_NONE:
         return("NONE");

      case FTS_ANALYTICS_DASHBOARD_SECTION_SYSTEM:
         return("SYSTEM");

      case FTS_ANALYTICS_DASHBOARD_SECTION_PERFORMANCE:
         return("PERFORMANCE");

      case FTS_ANALYTICS_DASHBOARD_SECTION_DRAWDOWN:
         return("DRAWDOWN");

      case FTS_ANALYTICS_DASHBOARD_SECTION_EXECUTION:
         return("EXECUTION");

      case FTS_ANALYTICS_DASHBOARD_SECTION_RISK:
         return("RISK");

      case FTS_ANALYTICS_DASHBOARD_SECTION_RECOVERY:
         return("RECOVERY");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert metric severity to text.                                 |
//+------------------------------------------------------------------+
string FTSAnalyticsMetricSeverityToString(
   const ENUM_FTS_ANALYTICS_METRIC_SEVERITY severity)
  {
   switch(severity)
     {
      case FTS_ANALYTICS_METRIC_SEVERITY_NONE:
         return("NONE");

      case FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION:
         return("INFORMATION");

      case FTS_ANALYTICS_METRIC_SEVERITY_HEALTHY:
         return("HEALTHY");

      case FTS_ANALYTICS_METRIC_SEVERITY_WARNING:
         return("WARNING");

      case FTS_ANALYTICS_METRIC_SEVERITY_CRITICAL:
         return("CRITICAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Boolean to stable text.                                  |
//+------------------------------------------------------------------+
string FTSAnalyticsBooleanToString(
   const bool value)
  {
   return(
      value ?
      "true" :
      "false");
  }

//+------------------------------------------------------------------+
//| Format finite number.                                            |
//+------------------------------------------------------------------+
string FTSAnalyticsFormatNumber(
   const double value,
   const int digits = 2)
  {
   if(!MathIsValidNumber(value))
      return("N/A");

   return(
      DoubleToString(
         value,
         MathMax(
            0,
            digits)));
  }

//+------------------------------------------------------------------+
//| Format percentage.                                               |
//+------------------------------------------------------------------+
string FTSAnalyticsFormatPercent(
   const double value,
   const int digits = 2)
  {
   if(!MathIsValidNumber(value))
      return("N/A");

   return(
      DoubleToString(
         value,
         MathMax(
            0,
            digits))+
      "%");
  }

//+------------------------------------------------------------------+
//| Format seconds as stable duration.                               |
//+------------------------------------------------------------------+
string FTSAnalyticsFormatDuration(
   const double total_seconds)
  {
   if(!MathIsValidNumber(total_seconds) ||
      total_seconds < 0.0)
      return("N/A");

   const long rounded_seconds =
      (long)MathRound(
         total_seconds);

   const long days =
      rounded_seconds/
      86400;

   const long remaining_after_days =
      rounded_seconds%
      86400;

   const long hours =
      remaining_after_days/
      3600;

   const long remaining_after_hours =
      remaining_after_days%
      3600;

   const long minutes =
      remaining_after_hours/
      60;

   const long seconds =
      remaining_after_hours%
      60;

   if(days > 0)
      return(
         StringFormat(
            "%I64dd %02I64d:%02I64d:%02I64d",
            days,
            hours,
            minutes,
            seconds));

   return(
      StringFormat(
         "%02I64d:%02I64d:%02I64d",
         hours,
         minutes,
         seconds));
  }

//+------------------------------------------------------------------+
//| Escape CSV field.                                                |
//+------------------------------------------------------------------+
string FTSAnalyticsCsvEscape(
   const string value)
  {
   string escaped =
      value;

   StringReplace(
      escaped,
      "\"",
      "\"\"");

   const bool requires_quotes =
      StringFind(
         escaped,
         ",") >= 0 ||
      StringFind(
         escaped,
         "\"") >= 0 ||
      StringFind(
         escaped,
         "\n") >= 0 ||
      StringFind(
         escaped,
         "\r") >= 0;

   if(requires_quotes)
      return(
         "\""+
         escaped+
         "\"");

   return(escaped);
  }

//+------------------------------------------------------------------+
//| Validate dashboard row.                                         |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsDashboardRow(
   SFTSAnalyticsDashboardRow &row,
   string                    &error_message)
  {
   error_message =
      "";

   if(!row.valid)
     {
      error_message =
         "Analytics dashboard row is not marked valid.";

      return(false);
     }

   if(row.row_id == 0)
     {
      error_message =
         "Analytics dashboard row ID is invalid.";

      return(false);
     }

   if(row.section <=
         FTS_ANALYTICS_DASHBOARD_SECTION_NONE ||
      row.section >
         FTS_ANALYTICS_DASHBOARD_SECTION_RECOVERY)
     {
      error_message =
         "Analytics dashboard section is invalid.";

      return(false);
     }

   if(row.severity <=
         FTS_ANALYTICS_METRIC_SEVERITY_NONE ||
      row.severity >
         FTS_ANALYTICS_METRIC_SEVERITY_CRITICAL)
     {
      error_message =
         "Analytics dashboard severity is invalid.";

      return(false);
     }

   if(row.value_type <=
         FTS_ANALYTICS_VALUE_TYPE_NONE ||
      row.value_type >
         FTS_ANALYTICS_VALUE_TYPE_TEXT)
     {
      error_message =
         "Analytics dashboard value type is invalid.";

      return(false);
     }

   if(row.display_order < 0 ||
      StringLen(row.metric_key) == 0 ||
      StringLen(row.label) == 0)
     {
      error_message =
         "Analytics dashboard row metadata is invalid.";

      return(false);
     }

   if(row.available &&
      StringLen(row.formatted_value) == 0)
     {
      error_message =
         "Available Analytics dashboard row lacks formatted value.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete Analytics report.                              |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsReport(
   SFTSAnalyticsReport &report,
   string              &error_message)
  {
   error_message =
      "";

   if(!report.valid)
     {
      error_message =
         "Analytics report is not marked valid.";

      return(false);
     }

   if(report.report_id == 0 ||
      report.report_time <= 0)
     {
      error_message =
         "Analytics report identity is invalid.";

      return(false);
     }

   if(report.result <=
         FTS_ANALYTICS_RESULT_NONE ||
      report.result >
         FTS_ANALYTICS_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Analytics report result is invalid.";

      return(false);
     }

   if(report.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      report.period >
         FTS_ANALYTICS_PERIOD_CUSTOM)
     {
      error_message =
         "Analytics report period is invalid.";

      return(false);
     }

   if(report.period_start < 0 ||
      report.period_end <= 0 ||
      report.period_start >
         report.period_end)
     {
      error_message =
         "Analytics report period window is invalid.";

      return(false);
     }

   if(report.dashboard_row_count < 0)
     {
      error_message =
         "Analytics report dashboard-row count cannot be negative.";

      return(false);
     }

   if(report.successful &&
      !report.snapshot.valid)
     {
      error_message =
         "Successful Analytics report lacks a valid snapshot.";

      return(false);
     }

   if(report.operational &&
      (!report.successful ||
       report.stale_data ||
       !report.snapshot.operational))
     {
      error_message =
         "Operational Analytics report contains an unsafe state.";

      return(false);
     }

   if(report.capital_safety_veto_observed &&
      report.operational)
     {
      error_message =
         "Analytics report cannot be operational while a safety veto is observed.";

      return(false);
     }

   if(report.reconciliation_observed &&
      report.operational)
     {
      error_message =
         "Analytics report cannot be operational while reconciliation is observed.";

      return(false);
     }

   if(StringLen(report.human_summary) == 0 ||
      StringLen(report.compact_summary) == 0 ||
      StringLen(report.csv_header) == 0 ||
      StringLen(report.csv_record) == 0)
     {
      error_message =
         "Analytics report serialization is incomplete.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate reporting statistics.                                  |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsReportingStatistics(
   SFTSAnalyticsReportingStatistics &statistics,
   string                           &error_message)
  {
   error_message =
      "";

   if(statistics.successful_initializations+
      statistics.failed_initializations >
      statistics.initialization_attempts)
     {
      error_message =
         "Analytics Reporting initialization outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_reports+
      statistics.failed_reports >
      statistics.report_attempts)
     {
      error_message =
         "Analytics Reporting outcomes exceed attempts.";

      return(false);
     }

   if(statistics.partial_reports >
         statistics.successful_reports ||
      statistics.empty_reports >
         statistics.successful_reports ||
      statistics.warning_reports >
         statistics.successful_reports)
     {
      error_message =
         "Analytics Reporting classifications exceed successful reports.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Analytics Reporting Coordinator.                                 |
//+------------------------------------------------------------------+
class CFTSAnalyticsReportingCoordinator
  {
private:
   SFTSAnalyticsConfig m_config;

   SFTSAnalyticsReport m_latest_report;
   SFTSAnalyticsDashboardRow m_dashboard_rows[];

   SFTSAnalyticsReportingStatistics m_statistics;

   ulong m_next_report_id;
   ulong m_next_row_id;

   datetime m_initialization_time;
   datetime m_latest_report_time;

   bool m_initialized;
   bool m_report_available;

   //+------------------------------------------------------------------+
   //| Record report latency.                                          |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current_microseconds >=
            start_microseconds ?
         current_microseconds-
            start_microseconds :
         0;

      m_statistics.cumulative_report_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_report_microseconds)
        {
         m_statistics.maximum_report_microseconds =
            elapsed;
        }

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Determine whether timestamp is stale.                           |
   //+------------------------------------------------------------------+
   bool IsTimestampStale(
      const datetime timestamp,
      const datetime current_time)
     {
      if(timestamp <= 0 ||
         current_time <= 0)
         return(true);

      if(current_time <
         timestamp)
         return(false);

      return(
         current_time-
         timestamp >
         (datetime)m_config.stale_data_threshold_seconds);
     }

   //+------------------------------------------------------------------+
   //| Append one dashboard row.                                       |
   //+------------------------------------------------------------------+
   bool AppendRow(
      const ENUM_FTS_ANALYTICS_DASHBOARD_SECTION section,
      const ENUM_FTS_ANALYTICS_METRIC_SEVERITY severity,
      const ENUM_FTS_ANALYTICS_VALUE_TYPE value_type,
      const int display_order,
      const string metric_key,
      const string label,
      const string formatted_value,
      const string unit,
      const string description,
      const double numeric_value,
      const long integer_value,
      const bool boolean_value,
      const bool available,
      string &error_message)
     {
      error_message =
         "";

      if(m_next_row_id == 0)
        {
         error_message =
            "Analytics dashboard row identifier overflow.";

         return(false);
        }

      SFTSAnalyticsDashboardRow row;
      row.Reset();

      row.row_id =
         m_next_row_id;

      m_next_row_id++;

      row.section =
         section;

      row.severity =
         severity;

      row.value_type =
         value_type;

      row.display_order =
         display_order;

      row.metric_key =
         metric_key;

      row.label =
         label;

      row.formatted_value =
         available ?
         formatted_value :
         "N/A";

      row.unit =
         unit;

      row.description =
         description;

      row.numeric_value =
         numeric_value;

      row.integer_value =
         integer_value;

      row.boolean_value =
         boolean_value;

      row.available =
         available;

      row.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateAnalyticsDashboardRow(
            row,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      const int old_count =
         ArraySize(
            m_dashboard_rows);

      const int new_count =
         old_count+
         1;

      if(ArrayResize(
            m_dashboard_rows,
            new_count) !=
         new_count)
        {
         error_message =
            "Unable to expand Analytics dashboard-row storage.";

         return(false);
        }

      m_dashboard_rows[old_count] =
         row;

      m_statistics.dashboard_rows_created++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build Analytics health model.                                   |
   //+------------------------------------------------------------------+
   void BuildHealth(
      SFTSAnalyticsCollectionHealth &collection_health,
      const bool performance_available,
      const bool operational_available,
      const bool safety_veto_observed,
      const bool reconciliation_observed,
      const datetime current_time,
      SFTSAnalyticsHealth &health)
     {
      health.Reset();

      health.latest_trade_sample_time =
         collection_health.latest_trade_sample_time;

      health.latest_equity_sample_time =
         collection_health.latest_equity_sample_time;

      health.latest_execution_sample_time =
         collection_health.latest_execution_sample_time;

      health.latest_risk_sample_time =
         collection_health.latest_risk_sample_time;

      health.latest_recovery_sample_time =
         collection_health.latest_recovery_sample_time;

      health.evaluation_time =
         current_time;

      health.trade_data_available =
         collection_health.trade_data_available;

      health.equity_data_available =
         collection_health.equity_data_available;

      health.execution_data_available =
         collection_health.execution_data_available;

      health.risk_data_available =
         collection_health.risk_data_available;

      health.recovery_data_available =
         collection_health.recovery_data_available;

      health.trade_data_stale =
         collection_health.trade_collection_enabled &&
         collection_health.trade_data_available &&
         IsTimestampStale(
            collection_health.latest_trade_sample_time,
            current_time);

      health.equity_data_stale =
         collection_health.equity_collection_enabled &&
         collection_health.equity_data_available &&
         IsTimestampStale(
            collection_health.latest_equity_sample_time,
            current_time);

      health.execution_data_stale =
         collection_health.execution_collection_enabled &&
         collection_health.execution_data_available &&
         IsTimestampStale(
            collection_health.latest_execution_sample_time,
            current_time);

      health.risk_data_stale =
         collection_health.risk_collection_enabled &&
         collection_health.risk_data_available &&
         IsTimestampStale(
            collection_health.latest_risk_sample_time,
            current_time);

      health.recovery_data_stale =
         collection_health.recovery_collection_enabled &&
         collection_health.recovery_data_available &&
         IsTimestampStale(
            collection_health.latest_recovery_sample_time,
            current_time);

      const bool stale_observed =
         health.trade_data_stale ||
         health.equity_data_stale ||
         health.execution_data_stale ||
         health.risk_data_stale ||
         health.recovery_data_stale;

      health.partial_data =
         collection_health.partial_data ||
         !performance_available ||
         !operational_available;

      health.calculation_available =
         performance_available ||
         operational_available;

      if(safety_veto_observed ||
         reconciliation_observed)
        {
         health.health_state =
            FTS_ANALYTICS_HEALTH_DEGRADED;

         health.operational =
            false;

         health.message =
            "Analytics health is degraded by a capital-safety or reconciliation observation.";
        }
      else
      if(stale_observed)
        {
         health.health_state =
            FTS_ANALYTICS_HEALTH_STALE;

         health.operational =
            false;

         health.message =
            "Analytics health is stale because one or more enabled data sources are outdated.";
        }
      else
      if(!health.calculation_available)
        {
         health.health_state =
            FTS_ANALYTICS_HEALTH_WARNING;

         health.operational =
            false;

         health.message =
            "Analytics calculations are not yet available.";
        }
      else
      if(health.partial_data)
        {
         health.health_state =
            FTS_ANALYTICS_HEALTH_WARNING;

         health.operational =
            true;

         health.message =
            "Analytics is operational with partial data.";
        }
      else
        {
         health.health_state =
            FTS_ANALYTICS_HEALTH_HEALTHY;

         health.operational =
            true;

         health.message =
            "Analytics health is healthy.";
        }

      health.valid =
         true;

      health.last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Build unified snapshot.                                         |
   //+------------------------------------------------------------------+
   void BuildSnapshot(
      CFTSAnalyticsSampleCollector &collector,
      SFTSAnalyticsCollectionHealth &collection_health,
      SFTSAnalyticsPerformanceCalculationResult &performance_result,
      const bool performance_available,
      SFTSAnalyticsOperationalCalculationResult &operational_result,
      const bool operational_available,
      const datetime current_time,
      SFTSAnalyticsSnapshot &snapshot)
     {
      snapshot.Reset();

      snapshot.engine_state =
         FTS_ANALYTICS_ENGINE_READY;

      snapshot.period =
         performance_available ?
         performance_result.period :
         operational_result.period;

      if(performance_available)
         snapshot.performance =
            performance_result.performance;

      if(operational_available)
        {
         snapshot.execution =
            operational_result.execution;

         snapshot.risk =
            operational_result.risk;

         snapshot.recovery =
            operational_result.recovery;
        }

      const bool safety_veto_observed =
         operational_available &&
         operational_result.capital_safety_veto_observed;

      const bool reconciliation_observed =
         operational_available &&
         operational_result.reconciliation_observed;

      BuildHealth(
         collection_health,
         performance_available,
         operational_available,
         safety_veto_observed,
         reconciliation_observed,
         current_time,
         snapshot.health);

      snapshot.trade_sample_count =
         collector.TradeSampleCount();

      snapshot.equity_sample_count =
         collector.EquitySampleCount();

      snapshot.execution_sample_count =
         collector.ExecutionSampleCount();

      snapshot.risk_sample_count =
         collector.RiskSampleCount();

      snapshot.recovery_sample_count =
         collector.RecoverySampleCount();

      snapshot.latest_collection_time =
         0;

      if(collection_health.latest_trade_sample_time >
         snapshot.latest_collection_time)
         snapshot.latest_collection_time =
            collection_health.latest_trade_sample_time;

      if(collection_health.latest_equity_sample_time >
         snapshot.latest_collection_time)
         snapshot.latest_collection_time =
            collection_health.latest_equity_sample_time;

      if(collection_health.latest_execution_sample_time >
         snapshot.latest_collection_time)
         snapshot.latest_collection_time =
            collection_health.latest_execution_sample_time;

      if(collection_health.latest_risk_sample_time >
         snapshot.latest_collection_time)
         snapshot.latest_collection_time =
            collection_health.latest_risk_sample_time;

      if(collection_health.latest_recovery_sample_time >
         snapshot.latest_collection_time)
         snapshot.latest_collection_time =
            collection_health.latest_recovery_sample_time;

      snapshot.latest_calculation_time =
         0;

      if(performance_available &&
         performance_result.calculation_time >
            snapshot.latest_calculation_time)
         snapshot.latest_calculation_time =
            performance_result.calculation_time;

      if(operational_available &&
         operational_result.calculation_time >
            snapshot.latest_calculation_time)
         snapshot.latest_calculation_time =
            operational_result.calculation_time;

      snapshot.snapshot_time =
         current_time;

      snapshot.configured =
         true;

      snapshot.initialized =
         true;

      snapshot.running =
         true;

      snapshot.calculation_available =
         performance_available ||
         operational_available;

      snapshot.partial_data =
         snapshot.health.partial_data;

      snapshot.operational =
         snapshot.health.operational &&
         !safety_veto_observed &&
         !reconciliation_observed;

      snapshot.valid =
         true;

      if(!snapshot.calculation_available)
        {
         snapshot.latest_result =
            FTS_ANALYTICS_RESULT_EMPTY_DATASET;

         snapshot.message =
            "Analytics snapshot contains no calculated aggregates.";
        }
      else
      if(snapshot.partial_data)
        {
         snapshot.latest_result =
            FTS_ANALYTICS_RESULT_PARTIAL_DATA;

         snapshot.message =
            "Analytics snapshot contains partial calculated data.";
        }
      else
      if(safety_veto_observed ||
         reconciliation_observed)
        {
         snapshot.latest_result =
            FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING;

         snapshot.message =
            "Analytics snapshot contains safety observations.";
        }
      else
        {
         snapshot.latest_result =
            FTS_ANALYTICS_RESULT_COMPLETED;

         snapshot.message =
            "Analytics snapshot is complete.";
        }

      snapshot.last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Build dashboard rows.                                           |
   //+------------------------------------------------------------------+
   bool BuildDashboardRows(
      SFTSAnalyticsReport &report,
      string              &error_message)
     {
      ArrayFree(
         m_dashboard_rows);

      m_next_row_id =
         1;

      error_message =
         "";

      ENUM_FTS_ANALYTICS_METRIC_SEVERITY system_severity =
         FTS_ANALYTICS_METRIC_SEVERITY_HEALTHY;

      if(report.capital_safety_veto_observed ||
         report.reconciliation_observed)
         system_severity =
            FTS_ANALYTICS_METRIC_SEVERITY_CRITICAL;
      else
      if(report.stale_data ||
         report.partial_data)
         system_severity =
            FTS_ANALYTICS_METRIC_SEVERITY_WARNING;

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_SYSTEM,
            system_severity,
            FTS_ANALYTICS_VALUE_TYPE_TEXT,
            10,
            "analytics_health",
            "Analytics Health",
            FTSAnalyticsHealthStateToString(
               report.snapshot.health.health_state),
            "",
            "Overall Analytics data and calculation health.",
            0.0,
            0,
            false,
            true,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_SYSTEM,
            report.capital_safety_veto_observed ?
               FTS_ANALYTICS_METRIC_SEVERITY_CRITICAL :
               FTS_ANALYTICS_METRIC_SEVERITY_HEALTHY,
            FTS_ANALYTICS_VALUE_TYPE_BOOLEAN,
            20,
            "capital_safety_veto",
            "Capital Safety Veto Observed",
            FTSAnalyticsBooleanToString(
               report.capital_safety_veto_observed),
            "",
            "Whether a Risk or Recovery veto was observed in the selected period.",
            0.0,
            0,
            report.capital_safety_veto_observed,
            true,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_SYSTEM,
            report.reconciliation_observed ?
               FTS_ANALYTICS_METRIC_SEVERITY_CRITICAL :
               FTS_ANALYTICS_METRIC_SEVERITY_HEALTHY,
            FTS_ANALYTICS_VALUE_TYPE_BOOLEAN,
            30,
            "reconciliation_observed",
            "Reconciliation Observed",
            FTSAnalyticsBooleanToString(
               report.reconciliation_observed),
            "",
            "Whether Recovery reconciliation was required.",
            0.0,
            0,
            report.reconciliation_observed,
            true,
            error_message))
         return(false);

      const SFTSAnalyticsPerformanceAggregate performance =
         report.snapshot.performance;

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_PERFORMANCE,
            FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION,
            FTS_ANALYTICS_VALUE_TYPE_INTEGER,
            100,
            "total_trades",
            "Total Trades",
            IntegerToString(
               performance.total_trades),
            "",
            "Total eligible trades in the selected period.",
            0.0,
            performance.total_trades,
            false,
            report.performance_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_PERFORMANCE,
            FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION,
            FTS_ANALYTICS_VALUE_TYPE_PERCENT,
            110,
            "win_rate_percent",
            "Win Rate",
            FTSAnalyticsFormatPercent(
               performance.win_rate_percent),
            "%",
            "Winning trades divided by realized trades.",
            performance.win_rate_percent,
            0,
            false,
            report.performance_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_PERFORMANCE,
            performance.net_profit >= 0.0 ?
               FTS_ANALYTICS_METRIC_SEVERITY_HEALTHY :
               FTS_ANALYTICS_METRIC_SEVERITY_WARNING,
            FTS_ANALYTICS_VALUE_TYPE_CURRENCY,
            120,
            "net_profit",
            "Net Profit",
            FTSAnalyticsFormatNumber(
               performance.net_profit),
            "account_currency",
            "Observed net realized profit in account currency.",
            performance.net_profit,
            0,
            false,
            report.performance_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_PERFORMANCE,
            FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION,
            FTS_ANALYTICS_VALUE_TYPE_NUMBER,
            130,
            "profit_factor",
            "Profit Factor",
            FTSAnalyticsFormatNumber(
               performance.profit_factor),
            "",
            "Gross profit divided by absolute gross loss.",
            performance.profit_factor,
            0,
            false,
            report.performance_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_PERFORMANCE,
            FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION,
            FTS_ANALYTICS_VALUE_TYPE_CURRENCY,
            140,
            "expectancy_amount",
            "Expectancy",
            FTSAnalyticsFormatNumber(
               performance.expectancy_amount),
            "account_currency",
            "Observed average realized economic result per trade.",
            performance.expectancy_amount,
            0,
            false,
            report.performance_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_DRAWDOWN,
            report.drawdown.maximum_equity_drawdown_percent > 0.0 ?
               FTS_ANALYTICS_METRIC_SEVERITY_WARNING :
               FTS_ANALYTICS_METRIC_SEVERITY_HEALTHY,
            FTS_ANALYTICS_VALUE_TYPE_PERCENT,
            200,
            "maximum_equity_drawdown_percent",
            "Maximum Equity Drawdown",
            FTSAnalyticsFormatPercent(
               report.drawdown.maximum_equity_drawdown_percent),
            "%",
            "Maximum observed peak-to-trough equity decline.",
            report.drawdown.maximum_equity_drawdown_percent,
            0,
            false,
            report.drawdown_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_DRAWDOWN,
            FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION,
            FTS_ANALYTICS_VALUE_TYPE_CURRENCY,
            210,
            "maximum_equity_drawdown_amount",
            "Maximum Equity Drawdown Amount",
            FTSAnalyticsFormatNumber(
               report.drawdown.maximum_equity_drawdown_amount),
            "account_currency",
            "Maximum observed equity drawdown magnitude.",
            report.drawdown.maximum_equity_drawdown_amount,
            0,
            false,
            report.drawdown_available,
            error_message))
         return(false);

      const SFTSAnalyticsExecutionAggregate execution =
         report.snapshot.execution;

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_EXECUTION,
            FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION,
            FTS_ANALYTICS_VALUE_TYPE_PERCENT,
            300,
            "execution_fill_rate",
            "Execution Fill Rate",
            FTSAnalyticsFormatPercent(
               execution.fill_rate_percent),
            "%",
            "Filled or partially filled requests divided by total requests.",
            execution.fill_rate_percent,
            0,
            false,
            report.execution_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_EXECUTION,
            execution.rejection_rate_percent > 0.0 ?
               FTS_ANALYTICS_METRIC_SEVERITY_WARNING :
               FTS_ANALYTICS_METRIC_SEVERITY_HEALTHY,
            FTS_ANALYTICS_VALUE_TYPE_PERCENT,
            310,
            "execution_rejection_rate",
            "Execution Rejection Rate",
            FTSAnalyticsFormatPercent(
               execution.rejection_rate_percent),
            "%",
            "Rejected requests divided by total requests.",
            execution.rejection_rate_percent,
            0,
            false,
            report.execution_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_EXECUTION,
            FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION,
            FTS_ANALYTICS_VALUE_TYPE_DURATION_MICROSECONDS,
            320,
            "execution_average_latency",
            "Average Execution Latency",
            FTSAnalyticsFormatNumber(
               execution.average_total_latency_microseconds),
            "microseconds",
            "Average total execution-processing latency.",
            execution.average_total_latency_microseconds,
            0,
            false,
            report.execution_available,
            error_message))
         return(false);

      const SFTSAnalyticsRiskAggregate risk =
         report.snapshot.risk;

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_RISK,
            risk.capital_safety_veto_observed ?
               FTS_ANALYTICS_METRIC_SEVERITY_CRITICAL :
               FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION,
            FTS_ANALYTICS_VALUE_TYPE_PERCENT,
            400,
            "maximum_open_risk_percent",
            "Maximum Open Risk",
            FTSAnalyticsFormatPercent(
               risk.maximum_open_risk_percent),
            "%",
            "Maximum observed open-risk percentage.",
            risk.maximum_open_risk_percent,
            0,
            false,
            report.risk_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_RISK,
            risk.maximum_drawdown_percent > 0.0 ?
               FTS_ANALYTICS_METRIC_SEVERITY_WARNING :
               FTS_ANALYTICS_METRIC_SEVERITY_HEALTHY,
            FTS_ANALYTICS_VALUE_TYPE_PERCENT,
            410,
            "risk_maximum_drawdown_percent",
            "Risk Engine Maximum Drawdown",
            FTSAnalyticsFormatPercent(
               risk.maximum_drawdown_percent),
            "%",
            "Maximum drawdown percentage observed by the Risk Engine.",
            risk.maximum_drawdown_percent,
            0,
            false,
            report.risk_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_RISK,
            risk.veto_sample_count > 0 ?
               FTS_ANALYTICS_METRIC_SEVERITY_CRITICAL :
               FTS_ANALYTICS_METRIC_SEVERITY_HEALTHY,
            FTS_ANALYTICS_VALUE_TYPE_INTEGER,
            420,
            "risk_veto_samples",
            "Risk Veto Samples",
            IntegerToString(
               risk.veto_sample_count),
            "",
            "Number of risk samples with active capital-safety veto.",
            0.0,
            risk.veto_sample_count,
            false,
            report.risk_available,
            error_message))
         return(false);

      const SFTSAnalyticsRecoveryAggregate recovery =
         report.snapshot.recovery;

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_RECOVERY,
            FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION,
            FTS_ANALYTICS_VALUE_TYPE_INTEGER,
            500,
            "recovery_total_runs",
            "Recovery Runs",
            IntegerToString(
               recovery.total_recovery_runs),
            "",
            "Total Recovery runs in the selected period.",
            0.0,
            recovery.total_recovery_runs,
            false,
            report.recovery_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_RECOVERY,
            recovery.reconciliation_observed ?
               FTS_ANALYTICS_METRIC_SEVERITY_CRITICAL :
               FTS_ANALYTICS_METRIC_SEVERITY_INFORMATION,
            FTS_ANALYTICS_VALUE_TYPE_PERCENT,
            510,
            "recovery_reconciliation_rate",
            "Recovery Reconciliation Rate",
            FTSAnalyticsFormatPercent(
               recovery.reconciliation_rate_percent),
            "%",
            "Recovery runs requiring reconciliation divided by total runs.",
            recovery.reconciliation_rate_percent,
            0,
            false,
            report.recovery_available,
            error_message))
         return(false);

      if(!AppendRow(
            FTS_ANALYTICS_DASHBOARD_SECTION_RECOVERY,
            recovery.capital_safety_veto_observed ?
               FTS_ANALYTICS_METRIC_SEVERITY_CRITICAL :
               FTS_ANALYTICS_METRIC_SEVERITY_HEALTHY,
            FTS_ANALYTICS_VALUE_TYPE_PERCENT,
            520,
            "recovery_veto_rate",
            "Recovery Veto Rate",
            FTSAnalyticsFormatPercent(
               recovery.veto_rate_percent),
            "%",
            "Vetoed Recovery runs divided by total Recovery runs.",
            recovery.veto_rate_percent,
            0,
            false,
            report.recovery_available,
            error_message))
         return(false);

      report.dashboard_row_count =
         ArraySize(
            m_dashboard_rows);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build human-readable summary.                                   |
   //+------------------------------------------------------------------+
   string BuildHumanSummary(
      SFTSAnalyticsReport &report)
     {
      string summary =
         "";

      summary +=
         "Failure_To_Success Analytics Report\n";

      summary +=
         "Period: "+
         FTSAnalyticsPeriodToString(
            report.period)+
         "\n";

      summary +=
         "Health: "+
         FTSAnalyticsHealthStateToString(
            report.snapshot.health.health_state)+
         "\n";

      summary +=
         "Operational: "+
         FTSAnalyticsBooleanToString(
            report.operational)+
         "\n";

      summary +=
         "Partial Data: "+
         FTSAnalyticsBooleanToString(
            report.partial_data)+
         "\n";

      summary +=
         "Stale Data: "+
         FTSAnalyticsBooleanToString(
            report.stale_data)+
         "\n";

      summary +=
         "Capital Safety Veto Observed: "+
         FTSAnalyticsBooleanToString(
            report.capital_safety_veto_observed)+
         "\n";

      summary +=
         "Reconciliation Observed: "+
         FTSAnalyticsBooleanToString(
            report.reconciliation_observed)+
         "\n";

      if(report.performance_available)
        {
         summary +=
            "\nPerformance\n";

         summary +=
            "Total Trades: "+
            IntegerToString(
               report.snapshot.performance.total_trades)+
            "\n";

         summary +=
            "Winning Trades: "+
            IntegerToString(
               report.snapshot.performance.winning_trades)+
            "\n";

         summary +=
            "Losing Trades: "+
            IntegerToString(
               report.snapshot.performance.losing_trades)+
            "\n";

         summary +=
            "Win Rate: "+
            FTSAnalyticsFormatPercent(
               report.snapshot.performance.win_rate_percent)+
            "\n";

         summary +=
            "Net Profit: "+
            FTSAnalyticsFormatNumber(
               report.snapshot.performance.net_profit)+
            "\n";

         summary +=
            "Profit Factor: "+
            FTSAnalyticsFormatNumber(
               report.snapshot.performance.profit_factor)+
            "\n";

         summary +=
            "Expectancy: "+
            FTSAnalyticsFormatNumber(
               report.snapshot.performance.expectancy_amount)+
            "\n";

         summary +=
            "Average Holding Time: "+
            FTSAnalyticsFormatDuration(
               report.snapshot.performance.average_holding_time_seconds)+
            "\n";
        }

      if(report.drawdown_available)
        {
         summary +=
            "\nDrawdown\n";

         summary +=
            "Maximum Equity Drawdown: "+
            FTSAnalyticsFormatNumber(
               report.drawdown.maximum_equity_drawdown_amount)+
            " ("+
            FTSAnalyticsFormatPercent(
               report.drawdown.maximum_equity_drawdown_percent)+
            ")\n";

         summary +=
            "Current Equity Drawdown: "+
            FTSAnalyticsFormatNumber(
               report.drawdown.current_equity_drawdown_amount)+
            " ("+
            FTSAnalyticsFormatPercent(
               report.drawdown.current_equity_drawdown_percent)+
            ")\n";
        }

      if(report.execution_available)
        {
         summary +=
            "\nExecution\n";

         summary +=
            "Requests: "+
            IntegerToString(
               report.snapshot.execution.total_requests)+
            "\n";

         summary +=
            "Fill Rate: "+
            FTSAnalyticsFormatPercent(
               report.snapshot.execution.fill_rate_percent)+
            "\n";

         summary +=
            "Rejection Rate: "+
            FTSAnalyticsFormatPercent(
               report.snapshot.execution.rejection_rate_percent)+
            "\n";

         summary +=
            "Average Slippage: "+
            FTSAnalyticsFormatNumber(
               report.snapshot.execution.average_slippage_points)+
            " points\n";

         summary +=
            "Average Latency: "+
            FTSAnalyticsFormatNumber(
               report.snapshot.execution.average_total_latency_microseconds)+
            " microseconds\n";
        }

      if(report.risk_available)
        {
         summary +=
            "\nRisk\n";

         summary +=
            "Maximum Open Risk: "+
            FTSAnalyticsFormatPercent(
               report.snapshot.risk.maximum_open_risk_percent)+
            "\n";

         summary +=
            "Maximum Drawdown: "+
            FTSAnalyticsFormatPercent(
               report.snapshot.risk.maximum_drawdown_percent)+
            "\n";

         summary +=
            "Veto Samples: "+
            IntegerToString(
               report.snapshot.risk.veto_sample_count)+
            "\n";
        }

      if(report.recovery_available)
        {
         summary +=
            "\nRecovery\n";

         summary +=
            "Total Runs: "+
            IntegerToString(
               report.snapshot.recovery.total_recovery_runs)+
            "\n";

         summary +=
            "Healthy Rate: "+
            FTSAnalyticsFormatPercent(
               report.snapshot.recovery.healthy_rate_percent)+
            "\n";

         summary +=
            "Reconciliation Rate: "+
            FTSAnalyticsFormatPercent(
               report.snapshot.recovery.reconciliation_rate_percent)+
            "\n";

         summary +=
            "Veto Rate: "+
            FTSAnalyticsFormatPercent(
               report.snapshot.recovery.veto_rate_percent)+
            "\n";
        }

      return(summary);
     }

   //+------------------------------------------------------------------+
   //| Build compact summary.                                          |
   //+------------------------------------------------------------------+
   string BuildCompactSummary(
      SFTSAnalyticsReport &report)
     {
      return(
         StringFormat(
            "Period=%s Health=%s Operational=%s Trades=%d WinRate=%.2f%% NetProfit=%.2f MaxEquityDD=%.2f%% FillRate=%.2f%% RiskVeto=%s Reconciliation=%s",
            FTSAnalyticsPeriodToString(
               report.period),
            FTSAnalyticsHealthStateToString(
               report.snapshot.health.health_state),
            FTSAnalyticsBooleanToString(
               report.operational),
            report.snapshot.performance.total_trades,
            report.snapshot.performance.win_rate_percent,
            report.snapshot.performance.net_profit,
            report.drawdown.maximum_equity_drawdown_percent,
            report.snapshot.execution.fill_rate_percent,
            FTSAnalyticsBooleanToString(
               report.capital_safety_veto_observed),
            FTSAnalyticsBooleanToString(
               report.reconciliation_observed)));
     }

   //+------------------------------------------------------------------+
   //| Build CSV header.                                               |
   //+------------------------------------------------------------------+
   string BuildCsvHeader()
     {
      return(
         "report_id,report_time,period,health,operational,partial_data,stale_data,"
         "capital_safety_veto,reconciliation,total_trades,winning_trades,"
         "losing_trades,break_even_trades,win_rate_percent,net_profit,"
         "profit_factor,expectancy_amount,maximum_equity_drawdown_amount,"
         "maximum_equity_drawdown_percent,total_execution_requests,"
         "execution_fill_rate_percent,execution_rejection_rate_percent,"
         "average_execution_latency_microseconds,maximum_open_risk_percent,"
         "maximum_risk_drawdown_percent,risk_veto_samples,total_recovery_runs,"
         "recovery_healthy_rate_percent,recovery_reconciliation_rate_percent,"
         "recovery_veto_rate_percent,recovery_failure_rate_percent");
     }

   //+------------------------------------------------------------------+
   //| Build CSV record.                                               |
   //+------------------------------------------------------------------+
   string BuildCsvRecord(
      SFTSAnalyticsReport &report)
     {
      string record =
         "";

      record +=
         StringFormat(
            "%I64u,",
            report.report_id);

      record +=
         FTSAnalyticsCsvEscape(
            TimeToString(
               report.report_time,
               TIME_DATE|
               TIME_SECONDS))+
         ",";

      record +=
         FTSAnalyticsCsvEscape(
            FTSAnalyticsPeriodToString(
               report.period))+
         ",";

      record +=
         FTSAnalyticsCsvEscape(
            FTSAnalyticsHealthStateToString(
               report.snapshot.health.health_state))+
         ",";

      record +=
         FTSAnalyticsBooleanToString(
            report.operational)+
         ",";

      record +=
         FTSAnalyticsBooleanToString(
            report.partial_data)+
         ",";

      record +=
         FTSAnalyticsBooleanToString(
            report.stale_data)+
         ",";

      record +=
         FTSAnalyticsBooleanToString(
            report.capital_safety_veto_observed)+
         ",";

      record +=
         FTSAnalyticsBooleanToString(
            report.reconciliation_observed)+
         ",";

      record +=
         IntegerToString(
            report.snapshot.performance.total_trades)+
         ",";

      record +=
         IntegerToString(
            report.snapshot.performance.winning_trades)+
         ",";

      record +=
         IntegerToString(
            report.snapshot.performance.losing_trades)+
         ",";

      record +=
         IntegerToString(
            report.snapshot.performance.break_even_trades)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.performance.win_rate_percent,
            6)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.performance.net_profit,
            8)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.performance.profit_factor,
            8)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.performance.expectancy_amount,
            8)+
         ",";

      record +=
         DoubleToString(
            report.drawdown.maximum_equity_drawdown_amount,
            8)+
         ",";

      record +=
         DoubleToString(
            report.drawdown.maximum_equity_drawdown_percent,
            8)+
         ",";

      record +=
         IntegerToString(
            report.snapshot.execution.total_requests)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.execution.fill_rate_percent,
            8)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.execution.rejection_rate_percent,
            8)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.execution.average_total_latency_microseconds,
            4)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.risk.maximum_open_risk_percent,
            8)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.risk.maximum_drawdown_percent,
            8)+
         ",";

      record +=
         IntegerToString(
            report.snapshot.risk.veto_sample_count)+
         ",";

      record +=
         IntegerToString(
            report.snapshot.recovery.total_recovery_runs)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.recovery.healthy_rate_percent,
            8)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.recovery.reconciliation_rate_percent,
            8)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.recovery.veto_rate_percent,
            8)+
         ",";

      record +=
         DoubleToString(
            report.snapshot.recovery.failure_rate_percent,
            8);

      return(record);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSAnalyticsReportingCoordinator()
     {
      m_config.SetDefaults();

      m_latest_report.Reset();

      ArrayFree(
         m_dashboard_rows);

      m_statistics.Reset();

      m_next_report_id =
         1;

      m_next_row_id =
         1;

      m_initialization_time =
         0;

      m_latest_report_time =
         0;

      m_initialized =
         false;

      m_report_available =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize Reporting Coordinator.                               |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSAnalyticsConfig &configuration,
      string              &error_message)
     {
      error_message =
         "";

      m_statistics.initialization_attempts++;

      if(m_initialized)
        {
         error_message =
            "Analytics Reporting Coordinator is already initialized.";

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Analytics Reporting initialization time.";

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_config =
         configuration;

      m_latest_report.Reset();

      ArrayFree(
         m_dashboard_rows);

      m_statistics.Reset();

      m_statistics.initialization_attempts =
         1;

      m_statistics.successful_initializations =
         1;

      m_statistics.initialization_time =
         current_time;

      m_next_report_id =
         1;

      m_next_row_id =
         1;

      m_initialization_time =
         current_time;

      m_latest_report_time =
         0;

      m_initialized =
         true;

      m_report_available =
         false;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build unified report.                                           |
   //+------------------------------------------------------------------+
   bool BuildReport(
      CFTSAnalyticsSampleCollector &collector,
      CFTSAnalyticsPerformanceCalculator &performance_calculator,
      CFTSAnalyticsOperationalCalculator &operational_calculator,
      SFTSAnalyticsReport &report,
      string &error_message)
     {
      report.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.report_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Reporting Coordinator is not initialized.";

         m_statistics.failed_reports++;
         m_statistics.latest_failure_time =
            FTSAnalyticsSafeCurrentTime();
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(!collector.IsInitialized())
        {
         error_message =
            "Analytics Sample Collector is not initialized.";

         m_statistics.failed_reports++;
         m_statistics.source_query_failures++;
         m_statistics.latest_failure_time =
            FTSAnalyticsSafeCurrentTime();
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_next_report_id == 0)
        {
         error_message =
            "Analytics report identifier overflow.";

         m_statistics.failed_reports++;
         m_statistics.internal_failures++;
         m_statistics.latest_failure_time =
            FTSAnalyticsSafeCurrentTime();
         m_statistics.last_error =
            error_message;

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Analytics report time.";

         m_statistics.failed_reports++;
         m_statistics.internal_failures++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      SFTSAnalyticsCollectionHealth collection_health;
      collection_health.Reset();

      string query_error =
         "";

      if(!collector.GetHealthState(
            collection_health,
            query_error))
        {
         error_message =
            query_error;

         m_statistics.failed_reports++;
         m_statistics.source_query_failures++;
         m_statistics.latest_failure_time =
            current_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_statistics.collection_health_evaluations++;

      SFTSAnalyticsPerformanceCalculationResult performance_result;
      performance_result.Reset();

      SFTSAnalyticsOperationalCalculationResult operational_result;
      operational_result.Reset();

      const bool performance_available =
         performance_calculator.GetLatestResult(
            performance_result,
            query_error);

      query_error =
         "";

      const bool operational_available =
         operational_calculator.GetLatestResult(
            operational_result,
            query_error);

      if(performance_available)
         m_statistics.performance_results_consumed++;

      if(operational_available)
         m_statistics.operational_results_consumed++;

      if(performance_available &&
         operational_available &&
         performance_result.period !=
            operational_result.period)
        {
         error_message =
            "Analytics calculators contain results for different measurement periods.";

         m_statistics.failed_reports++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            current_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      report.report_id =
         m_next_report_id;

      m_next_report_id++;

      report.period =
         performance_available ?
         performance_result.period :
         operational_available ?
         operational_result.period :
         m_config.default_period;

      report.period_start =
         performance_available ?
         performance_result.period_window.start_time :
         operational_available ?
         operational_result.period_window.start_time :
         0;

      report.period_end =
         performance_available ?
         performance_result.period_window.end_time :
         operational_available ?
         operational_result.period_window.end_time :
         current_time;

      report.report_time =
         current_time;

      report.performance_available =
         performance_available &&
         performance_result.performance_calculated;

      report.drawdown_available =
         performance_available &&
         performance_result.drawdown_calculated;

      report.execution_available =
         operational_available &&
         operational_result.execution_calculated;

      report.risk_available =
         operational_available &&
         operational_result.risk_calculated;

      report.recovery_available =
         operational_available &&
         operational_result.recovery_calculated;

      if(report.drawdown_available)
         report.drawdown =
            performance_result.drawdown;
      else
        {
         report.drawdown.Reset();

         report.drawdown.period =
            report.period;

         report.drawdown.period_start =
            report.period_start;

         report.drawdown.period_end =
            report.period_end;

         report.drawdown.calculation_time =
            current_time;

         report.drawdown.dataset_empty =
            true;

         report.drawdown.complete =
            true;

         report.drawdown.valid =
            true;

         report.drawdown.message =
            "Drawdown data is unavailable.";
        }

      BuildSnapshot(
         collector,
         collection_health,
         performance_result,
         performance_available,
         operational_result,
         operational_available,
         current_time,
         report.snapshot);

      report.capital_safety_veto_observed =
         operational_available &&
         operational_result.capital_safety_veto_observed;

      report.reconciliation_observed =
         operational_available &&
         operational_result.reconciliation_observed;

      report.stale_data =
         report.snapshot.health.trade_data_stale ||
         report.snapshot.health.equity_data_stale ||
         report.snapshot.health.execution_data_stale ||
         report.snapshot.health.risk_data_stale ||
         report.snapshot.health.recovery_data_stale;

      report.empty_dataset =
         (!performance_available ||
          performance_result.empty_dataset) &&
         (!operational_available ||
          operational_result.empty_dataset);

      report.partial_data =
         !performance_available ||
         !operational_available ||
         (performance_available &&
          performance_result.partial_data) ||
         (operational_available &&
          operational_result.partial_data);

      report.operational =
         report.snapshot.operational &&
         !report.stale_data &&
         !report.capital_safety_veto_observed &&
         !report.reconciliation_observed;

      report.successful =
         true;

      report.valid =
         true;

      if(!BuildDashboardRows(
            report,
            error_message))
        {
         report.valid =
            false;

         report.successful =
            false;

         report.result =
            FTS_ANALYTICS_RESULT_INTERNAL_ERROR;

         report.error_message =
            error_message;

         m_statistics.failed_reports++;
         m_statistics.allocation_failures++;
         m_statistics.latest_failure_time =
            current_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      report.human_summary =
         BuildHumanSummary(
            report);

      report.compact_summary =
         BuildCompactSummary(
            report);

      report.csv_header =
         BuildCsvHeader();

      report.csv_record =
         BuildCsvRecord(
            report);

      m_statistics.human_summaries_created++;
      m_statistics.compact_summaries_created++;
      m_statistics.csv_records_created++;

      if(report.empty_dataset)
        {
         report.result =
            FTS_ANALYTICS_RESULT_EMPTY_DATASET;

         report.message =
            "Analytics report completed with an empty dataset.";

         m_statistics.empty_reports++;
         m_statistics.latest_empty_time =
            current_time;
        }
      else
      if(report.partial_data)
        {
         report.result =
            FTS_ANALYTICS_RESULT_PARTIAL_DATA;

         report.message =
            "Analytics report completed with partial data.";

         m_statistics.partial_reports++;
         m_statistics.warning_reports++;
         m_statistics.latest_partial_time =
            current_time;
         m_statistics.latest_warning_time =
            current_time;
        }
      else
      if(report.stale_data ||
         report.capital_safety_veto_observed ||
         report.reconciliation_observed)
        {
         report.result =
            FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING;

         report.message =
            "Analytics report completed with safety or staleness observations.";

         m_statistics.warning_reports++;
         m_statistics.latest_warning_time =
            current_time;
        }
      else
        {
         report.result =
            FTS_ANALYTICS_RESULT_COMPLETED;

         report.message =
            "Analytics report completed successfully.";
        }

      report.error_message =
         "";

      if(report.stale_data)
         m_statistics.stale_data_observations++;

      if(report.capital_safety_veto_observed)
         m_statistics.capital_safety_veto_observations++;

      if(report.reconciliation_observed)
         m_statistics.reconciliation_observations++;

      string validation_error =
         "";

      if(!FTSValidateAnalyticsSnapshot(
            report.snapshot,
            validation_error))
        {
         report.valid =
            false;

         report.successful =
            false;

         report.result =
            FTS_ANALYTICS_RESULT_VALIDATION_FAILED;

         report.error_message =
            validation_error;

         m_statistics.failed_reports++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            current_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      if(!FTSValidateAnalyticsDrawdownAggregate(
            report.drawdown,
            validation_error))
        {
         report.valid =
            false;

         report.successful =
            false;

         report.result =
            FTS_ANALYTICS_RESULT_VALIDATION_FAILED;

         report.error_message =
            validation_error;

         m_statistics.failed_reports++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            current_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      if(!FTSValidateAnalyticsReport(
            report,
            validation_error))
        {
         report.valid =
            false;

         report.successful =
            false;

         report.result =
            FTS_ANALYTICS_RESULT_VALIDATION_FAILED;

         report.error_message =
            validation_error;

         m_statistics.failed_reports++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            current_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      if(elapsed == 0)
        {
         // A zero measured duration is valid on very fast local runs.
        }

      m_latest_report =
         report;

      m_latest_report_time =
         current_time;

      m_report_available =
         true;

      m_statistics.successful_reports++;
      m_statistics.latest_report_time =
         current_time;
      m_statistics.latest_success_time =
         current_time;
      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest complete report.                                  |
   //+------------------------------------------------------------------+
   bool GetLatestReport(
      SFTSAnalyticsReport &report,
      string              &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_report_available ||
         !m_latest_report.valid)
        {
         error_message =
            "Latest Analytics report is unavailable.";

         return(false);
        }

      report =
         m_latest_report;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest unified snapshot.                                 |
   //+------------------------------------------------------------------+
   bool GetLatestSnapshot(
      SFTSAnalyticsSnapshot &snapshot,
      string                &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_report_available ||
         !m_latest_report.snapshot.valid)
        {
         error_message =
            "Latest Analytics snapshot is unavailable.";

         return(false);
        }

      snapshot =
         m_latest_report.snapshot;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest drawdown aggregate.                               |
   //+------------------------------------------------------------------+
   bool GetLatestDrawdown(
      SFTSAnalyticsDrawdownAggregate &drawdown,
      string                         &error_message)
     {
      drawdown.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_report_available ||
         !m_latest_report.drawdown.valid)
        {
         error_message =
            "Latest Analytics drawdown report is unavailable.";

         return(false);
        }

      drawdown =
         m_latest_report.drawdown;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy dashboard rows.                                            |
   //+------------------------------------------------------------------+
   bool CopyDashboardRows(
      SFTSAnalyticsDashboardRow &rows[],
      int                       &copied_count,
      string                    &error_message)
     {
      ArrayFree(
         rows);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized ||
         !m_report_available)
        {
         error_message =
            "Analytics dashboard rows are unavailable.";

         return(false);
        }

      const int row_count =
         ArraySize(
            m_dashboard_rows);

      if(row_count == 0)
         return(true);

      if(ArrayResize(
            rows,
            row_count) !=
         row_count)
        {
         error_message =
            "Unable to allocate Analytics dashboard-row copy.";

         return(false);
        }

      for(int index = 0;
          index < row_count;
          index++)
         rows[index] =
            m_dashboard_rows[index];

      copied_count =
         row_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest human-readable summary.                           |
   //+------------------------------------------------------------------+
   bool GetHumanSummary(
      string &summary,
      string &error_message)
     {
      summary =
         "";

      error_message =
         "";

      if(!m_initialized ||
         !m_report_available)
        {
         error_message =
            "Analytics human-readable summary is unavailable.";

         return(false);
        }

      summary =
         m_latest_report.human_summary;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest compact summary.                                  |
   //+------------------------------------------------------------------+
   bool GetCompactSummary(
      string &summary,
      string &error_message)
     {
      summary =
         "";

      error_message =
         "";

      if(!m_initialized ||
         !m_report_available)
        {
         error_message =
            "Analytics compact summary is unavailable.";

         return(false);
        }

      summary =
         m_latest_report.compact_summary;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return stable CSV header.                                       |
   //+------------------------------------------------------------------+
   bool GetCsvHeader(
      string &header,
      string &error_message)
     {
      header =
         "";

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Reporting Coordinator is not initialized.";

         return(false);
        }

      header =
         BuildCsvHeader();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest CSV record.                                       |
   //+------------------------------------------------------------------+
   bool GetCsvRecord(
      string &record,
      string &error_message)
     {
      record =
         "";

      error_message =
         "";

      if(!m_initialized ||
         !m_report_available)
        {
         error_message =
            "Analytics CSV record is unavailable.";

         return(false);
        }

      record =
         m_latest_report.csv_record;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return Reporting statistics.                                    |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSAnalyticsReportingStatistics &statistics,
      string                           &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Reporting Coordinator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateAnalyticsReportingStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Report availability query.                                      |
   //+------------------------------------------------------------------+
   bool HasReport()
     {
      return(
         m_initialized &&
         m_report_available);
     }

   //+------------------------------------------------------------------+
   //| Initialization query.                                          |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Clear latest reporting state.                                   |
   //+------------------------------------------------------------------+
   void Clear()
     {
      m_latest_report.Reset();

      ArrayFree(
         m_dashboard_rows);

      m_next_row_id =
         1;

      m_latest_report_time =
         0;

      m_report_available =
         false;
     }

   //+------------------------------------------------------------------+
   //| Shutdown Reporting Coordinator.                                 |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      Clear();

      m_config.SetDefaults();

      m_statistics.latest_shutdown_time =
         FTSAnalyticsSafeCurrentTime();

      m_statistics.Reset();

      m_next_report_id =
         1;

      m_next_row_id =
         1;

      m_initialization_time =
         0;

      m_initialized =
         false;
     }
  };
  
  //+------------------------------------------------------------------+
//| Phase 23 Part 6 - Top-Level Analytics Engine                     |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Top-level Analytics calculation request.                         |
//+------------------------------------------------------------------+
struct SFTSAnalyticsCalculationRequest
  {
   ulong request_id;

   ENUM_FTS_ANALYTICS_PERIOD period;

   datetime custom_start_time;
   datetime custom_end_time;
   datetime request_time;

   bool custom_period;
   bool enforce_throttle;
   bool timer_request;
   bool valid;

   string reason;
   string error_message;

   void Reset()
     {
      request_id =
         0;

      period =
         FTS_ANALYTICS_PERIOD_NONE;

      custom_start_time =
         0;

      custom_end_time =
         0;

      request_time =
         0;

      custom_period =
         false;

      enforce_throttle =
         false;

      timer_request =
         false;

      valid =
         false;

      reason =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Top-level Analytics calculation response.                        |
//+------------------------------------------------------------------+
struct SFTSAnalyticsCalculationResponse
  {
   ulong request_id;
   ulong calculation_sequence;

   ENUM_FTS_ANALYTICS_RESULT result;
   ENUM_FTS_ANALYTICS_PERIOD period;

   SFTSAnalyticsPerformanceCalculationResult performance_result;
   SFTSAnalyticsOperationalCalculationResult operational_result;
   SFTSAnalyticsReport report;

   datetime start_time;
   datetime completion_time;

   ulong elapsed_microseconds;

   bool performance_completed;
   bool operational_completed;
   bool reporting_completed;

   bool throttled;
   bool empty_dataset;
   bool partial_data;

   bool capital_safety_veto_observed;
   bool reconciliation_observed;

   bool operational;
   bool completed;
   bool successful;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      request_id =
         0;

      calculation_sequence =
         0;

      result =
         FTS_ANALYTICS_RESULT_NONE;

      period =
         FTS_ANALYTICS_PERIOD_NONE;

      performance_result.Reset();
      operational_result.Reset();
      report.Reset();

      start_time =
         0;

      completion_time =
         0;

      elapsed_microseconds =
         0;

      performance_completed =
         false;

      operational_completed =
         false;

      reporting_completed =
         false;

      throttled =
         false;

      empty_dataset =
         true;

      partial_data =
         false;

      capital_safety_veto_observed =
         false;

      reconciliation_observed =
         false;

      operational =
         false;

      completed =
         false;

      successful =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Top-level Analytics runtime health.                              |
//+------------------------------------------------------------------+
struct SFTSAnalyticsEngineHealth
  {
   ENUM_FTS_ANALYTICS_ENGINE_STATE engine_state;
   ENUM_FTS_ANALYTICS_RESULT latest_result;
   ENUM_FTS_ANALYTICS_HEALTH_STATE analytics_health;

   datetime evaluation_time;
   datetime initialization_time;
   datetime latest_start_time;
   datetime latest_stop_time;
   datetime latest_sample_time;
   datetime latest_calculation_time;
   datetime latest_report_time;

   int trade_sample_count;
   int equity_sample_count;
   int execution_sample_count;
   int risk_sample_count;
   int recovery_sample_count;

   bool configured;
   bool initialized;
   bool running;

   bool collector_initialized;
   bool performance_calculator_initialized;
   bool operational_calculator_initialized;
   bool reporting_coordinator_initialized;

   bool samples_available;
   bool calculation_available;
   bool report_available;

   bool calculation_due;
   bool partial_data;
   bool stale_data;

   bool capital_safety_veto_observed;
   bool reconciliation_observed;

   bool operational;
   bool valid;

   string message;
   string last_error;

   void Reset()
     {
      engine_state =
         FTS_ANALYTICS_ENGINE_UNINITIALIZED;

      latest_result =
         FTS_ANALYTICS_RESULT_NONE;

      analytics_health =
         FTS_ANALYTICS_HEALTH_UNKNOWN;

      evaluation_time =
         0;

      initialization_time =
         0;

      latest_start_time =
         0;

      latest_stop_time =
         0;

      latest_sample_time =
         0;

      latest_calculation_time =
         0;

      latest_report_time =
         0;

      trade_sample_count =
         0;

      equity_sample_count =
         0;

      execution_sample_count =
         0;

      risk_sample_count =
         0;

      recovery_sample_count =
         0;

      configured =
         false;

      initialized =
         false;

      running =
         false;

      collector_initialized =
         false;

      performance_calculator_initialized =
         false;

      operational_calculator_initialized =
         false;

      reporting_coordinator_initialized =
         false;

      samples_available =
         false;

      calculation_available =
         false;

      report_available =
         false;

      calculation_due =
         false;

      partial_data =
         false;

      stale_data =
         false;

      capital_safety_veto_observed =
         false;

      reconciliation_observed =
         false;

      operational =
         false;

      valid =
         false;

      message =
         "";

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate top-level calculation request.                          |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsCalculationRequest(
   SFTSAnalyticsCalculationRequest &request,
   string                          &error_message)
  {
   error_message =
      "";

   if(!request.valid)
     {
      error_message =
         "Analytics calculation request is not marked valid.";

      return(false);
     }

   if(request.request_id == 0 ||
      request.request_time <= 0)
     {
      error_message =
         "Analytics calculation request identity is invalid.";

      return(false);
     }

   if(request.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      request.period >
         FTS_ANALYTICS_PERIOD_CUSTOM)
     {
      error_message =
         "Analytics calculation request period is invalid.";

      return(false);
     }

   if(request.custom_period)
     {
      if(request.period !=
            FTS_ANALYTICS_PERIOD_CUSTOM ||
         request.custom_start_time <= 0 ||
         request.custom_end_time <= 0 ||
         request.custom_start_time >
            request.custom_end_time)
        {
         error_message =
            "Analytics custom calculation request is invalid.";

         return(false);
        }
     }
   else
     {
      if(request.period ==
         FTS_ANALYTICS_PERIOD_CUSTOM)
        {
         error_message =
            "Analytics custom period lacks custom-period state.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate top-level calculation response.                         |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsCalculationResponse(
   SFTSAnalyticsCalculationResponse &response,
   string                           &error_message)
  {
   error_message =
      "";

   if(!response.valid)
     {
      error_message =
         "Analytics calculation response is not marked valid.";

      return(false);
     }

   if(response.request_id == 0 ||
      response.calculation_sequence == 0 ||
      response.start_time <= 0 ||
      response.completion_time <= 0 ||
      response.completion_time <
         response.start_time)
     {
      error_message =
         "Analytics calculation response identity is invalid.";

      return(false);
     }

   if(response.result <=
         FTS_ANALYTICS_RESULT_NONE ||
      response.result >
         FTS_ANALYTICS_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Analytics calculation response result is invalid.";

      return(false);
     }

   if(response.period <=
         FTS_ANALYTICS_PERIOD_NONE ||
      response.period >
         FTS_ANALYTICS_PERIOD_CUSTOM)
     {
      error_message =
         "Analytics calculation response period is invalid.";

      return(false);
     }

   if(response.throttled)
     {
      if(response.performance_completed ||
         response.operational_completed ||
         response.reporting_completed)
        {
         error_message =
            "Throttled Analytics response contains completed calculations.";

         return(false);
        }

      return(true);
     }

   if(response.successful &&
      (!response.completed ||
       !response.performance_completed ||
       !response.operational_completed ||
       !response.reporting_completed))
     {
      error_message =
         "Successful Analytics response is incomplete.";

      return(false);
     }

   if(response.reporting_completed &&
      !response.report.valid)
     {
      error_message =
         "Analytics response contains an invalid report.";

      return(false);
     }

   if(response.operational &&
      (response.capital_safety_veto_observed ||
       response.reconciliation_observed))
     {
      error_message =
         "Operational Analytics response contains a safety veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate top-level Analytics health.                             |
//+------------------------------------------------------------------+
bool FTSValidateAnalyticsEngineHealth(
   SFTSAnalyticsEngineHealth &health,
   string                    &error_message)
  {
   error_message =
      "";

   if(!health.valid)
     {
      error_message =
         "Analytics Engine health is not marked valid.";

      return(false);
     }

   if(health.engine_state <
         FTS_ANALYTICS_ENGINE_UNINITIALIZED ||
      health.engine_state >
         FTS_ANALYTICS_ENGINE_SHUTDOWN ||
      health.evaluation_time <= 0)
     {
      error_message =
         "Analytics Engine health identity is invalid.";

      return(false);
     }

   if(health.trade_sample_count < 0 ||
      health.equity_sample_count < 0 ||
      health.execution_sample_count < 0 ||
      health.risk_sample_count < 0 ||
      health.recovery_sample_count < 0)
     {
      error_message =
         "Analytics Engine health contains negative sample counts.";

      return(false);
     }

   if(health.running &&
      (!health.initialized ||
       !health.collector_initialized ||
       !health.performance_calculator_initialized ||
       !health.operational_calculator_initialized ||
       !health.reporting_coordinator_initialized))
     {
      error_message =
         "Running Analytics Engine has an unavailable component.";

      return(false);
     }

   if(health.operational &&
      (!health.running ||
       !health.report_available ||
       health.stale_data ||
       health.capital_safety_veto_observed ||
       health.reconciliation_observed))
     {
      error_message =
         "Operational Analytics Engine health is inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Top-level institutional Analytics Engine.                        |
//+------------------------------------------------------------------+
class CFTSAnalyticsEngine
  {
private:
   SFTSAnalyticsConfig m_config;

   CFTSAnalyticsSampleCollector m_collector;
   CFTSAnalyticsPerformanceCalculator m_performance_calculator;
   CFTSAnalyticsOperationalCalculator m_operational_calculator;
   CFTSAnalyticsReportingCoordinator m_reporting_coordinator;

   SFTSAnalyticsCalculationResponse m_latest_calculation_response;
   SFTSAnalyticsReport m_latest_report;
   SFTSAnalyticsSnapshot m_latest_snapshot;
   SFTSAnalyticsEngineStatistics m_statistics;

   ENUM_FTS_ANALYTICS_ENGINE_STATE m_state;
   ENUM_FTS_ANALYTICS_RESULT m_latest_result;

   ulong m_next_request_id;
   ulong m_next_calculation_sequence;

   ulong m_latest_calculation_tick_milliseconds;

   datetime m_configuration_time;
   datetime m_initialization_time;
   datetime m_latest_start_time;
   datetime m_latest_stop_time;
   datetime m_latest_sample_time;
   datetime m_latest_calculation_time;
   datetime m_latest_report_time;
   datetime m_latest_failure_time;
   datetime m_latest_shutdown_time;

   bool m_configured;
   bool m_initialized;
   bool m_running;
   bool m_calculation_available;
   bool m_report_available;

   string m_last_error;

   //+------------------------------------------------------------------+
   //| Return monotonic millisecond counter.                            |
   //+------------------------------------------------------------------+
   ulong CurrentTickMilliseconds()
     {
      return(
         (ulong)GetTickCount64());
     }

   //+------------------------------------------------------------------+
   //| Record top-level failure.                                       |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      m_last_error =
         error_message;

      m_latest_failure_time =
         FTSAnalyticsSafeCurrentTime();

      m_statistics.latest_failure_time =
         m_latest_failure_time;

      m_statistics.last_error =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Record latest accepted sample time.                              |
   //+------------------------------------------------------------------+
   void RecordSampleTime(
      const datetime sample_time)
     {
      if(sample_time >
         m_latest_sample_time)
         m_latest_sample_time =
            sample_time;

      if(sample_time >
         m_statistics.latest_sample_time)
         m_statistics.latest_sample_time =
            sample_time;
     }

   //+------------------------------------------------------------------+
   //| Determine whether Engine is in an active runtime state.         |
   //+------------------------------------------------------------------+
   bool RuntimeActive()
     {
      return(
         m_running &&
         (m_state ==
            FTS_ANALYTICS_ENGINE_RUNNING ||
          m_state ==
            FTS_ANALYTICS_ENGINE_READY));
     }

   //+------------------------------------------------------------------+
   //| Calculate elapsed microseconds.                                 |
   //+------------------------------------------------------------------+
   ulong ResolveElapsedMicroseconds(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      if(current_microseconds <
         start_microseconds)
         return(0);

      return(
         current_microseconds-
         start_microseconds);
     }

   //+------------------------------------------------------------------+
   //| Build calculation request.                                      |
   //+------------------------------------------------------------------+
   bool BuildCalculationRequest(
      const ENUM_FTS_ANALYTICS_PERIOD period,
      const datetime custom_start_time,
      const datetime custom_end_time,
      const bool enforce_throttle,
      const bool timer_request,
      const string reason,
      SFTSAnalyticsCalculationRequest &request,
      string &error_message)
     {
      request.Reset();

      error_message =
         "";

      if(m_next_request_id == 0)
        {
         error_message =
            "Analytics calculation request identifier overflow.";

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Analytics calculation request time.";

         return(false);
        }

      request.request_id =
         m_next_request_id;

      m_next_request_id++;

      request.period =
         period;

      request.custom_start_time =
         custom_start_time;

      request.custom_end_time =
         custom_end_time;

      request.request_time =
         current_time;

      request.custom_period =
         period ==
         FTS_ANALYTICS_PERIOD_CUSTOM;

      request.enforce_throttle =
         enforce_throttle;

      request.timer_request =
         timer_request;

      request.valid =
         true;

      request.reason =
         reason;

      request.error_message =
         "";

      return(
         FTSValidateAnalyticsCalculationRequest(
            request,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Produce throttled no-work response.                              |
   //+------------------------------------------------------------------+
   bool BuildThrottledResponse(
      SFTSAnalyticsCalculationRequest &request,
      const ulong start_microseconds,
      SFTSAnalyticsCalculationResponse &response,
      string &error_message)
     {
      response.Reset();

      error_message =
         "";

      if(m_next_calculation_sequence == 0)
        {
         error_message =
            "Analytics calculation sequence overflow.";

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      response.request_id =
         request.request_id;

      response.calculation_sequence =
         m_next_calculation_sequence;

      m_next_calculation_sequence++;

      response.result =
         FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING;

      response.period =
         request.period;

      response.start_time =
         request.request_time;

      response.completion_time =
         current_time;

      response.elapsed_microseconds =
         ResolveElapsedMicroseconds(
            start_microseconds);

      response.throttled =
         true;

      response.empty_dataset =
         !m_collector.HasAnySamples();

      response.partial_data =
         false;

      response.operational =
         IsOperational();

      response.completed =
         true;

      response.successful =
         true;

      response.valid =
         true;

      response.message =
         "Analytics calculation was throttled because the configured interval has not elapsed.";

      response.error_message =
         "";

      return(
         FTSValidateAnalyticsCalculationResponse(
            response,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Execute complete Analytics pipeline.                            |
   //+------------------------------------------------------------------+
   bool ExecuteCalculation(
      SFTSAnalyticsCalculationRequest &request,
      SFTSAnalyticsCalculationResponse &response,
      string &error_message)
     {
      response.Reset();

      error_message =
         "";

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.calculation_attempts++;

      if(!RuntimeActive())
        {
         error_message =
            "Analytics Engine is not running.";

         m_latest_result =
            FTS_ANALYTICS_RESULT_NOT_RUNNING;

         m_statistics.failed_calculations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(request.enforce_throttle &&
         !CalculationDue())
        {
         if(!BuildThrottledResponse(
               request,
               start_microseconds,
               response,
               error_message))
           {
            m_statistics.failed_calculations++;

            RecordFailure(
               error_message);

            return(false);
           }

         return(false);
        }

      if(m_next_calculation_sequence == 0)
        {
         error_message =
            "Analytics calculation sequence identifier overflow.";

         m_latest_result =
            FTS_ANALYTICS_RESULT_INTERNAL_ERROR;

         m_statistics.failed_calculations++;
         m_statistics.internal_failures++;

         RecordFailure(
            error_message);

         return(false);
        }

      const ulong calculation_sequence =
         m_next_calculation_sequence;

      m_next_calculation_sequence++;

      const datetime start_time =
         FTSAnalyticsSafeCurrentTime();

      m_state =
         FTS_ANALYTICS_ENGINE_CALCULATING;

      SFTSAnalyticsPerformanceCalculationResult performance_result;
      performance_result.Reset();

      SFTSAnalyticsOperationalCalculationResult operational_result;
      operational_result.Reset();

      SFTSAnalyticsReport report;
      report.Reset();

      string component_error =
         "";

      bool performance_success =
         false;

      if(request.period ==
         FTS_ANALYTICS_PERIOD_CUSTOM)
        {
         performance_success =
            m_performance_calculator.CalculateCustom(
               m_collector,
               request.period,
               request.custom_start_time,
               request.custom_end_time,
               performance_result,
               component_error);
        }
      else
        {
         performance_success =
            m_performance_calculator.Calculate(
               m_collector,
               request.period,
               performance_result,
               component_error);
        }

      if(!performance_success)
        {
         m_state =
            FTS_ANALYTICS_ENGINE_FAILED;

         m_latest_result =
            FTS_ANALYTICS_RESULT_INTERNAL_ERROR;

         m_statistics.failed_calculations++;

         error_message =
            "Analytics performance calculation failed: "+
            component_error;

         RecordFailure(
            error_message);

         return(false);
        }

      component_error =
         "";

      bool operational_success =
         false;

      if(request.period ==
         FTS_ANALYTICS_PERIOD_CUSTOM)
        {
         operational_success =
            m_operational_calculator.CalculateCustom(
               m_collector,
               request.period,
               request.custom_start_time,
               request.custom_end_time,
               operational_result,
               component_error);
        }
      else
        {
         operational_success =
            m_operational_calculator.Calculate(
               m_collector,
               request.period,
               operational_result,
               component_error);
        }

      if(!operational_success)
        {
         m_state =
            FTS_ANALYTICS_ENGINE_FAILED;

         m_latest_result =
            FTS_ANALYTICS_RESULT_INTERNAL_ERROR;

         m_statistics.failed_calculations++;

         error_message =
            "Analytics operational calculation failed: "+
            component_error;

         RecordFailure(
            error_message);

         return(false);
        }

      component_error =
         "";

      if(!m_reporting_coordinator.BuildReport(
            m_collector,
            m_performance_calculator,
            m_operational_calculator,
            report,
            component_error))
        {
         m_state =
            FTS_ANALYTICS_ENGINE_FAILED;

         m_latest_result =
            FTS_ANALYTICS_RESULT_INTERNAL_ERROR;

         m_statistics.failed_calculations++;

         error_message =
            "Analytics report construction failed: "+
            component_error;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime completion_time =
         FTSAnalyticsSafeCurrentTime();

      const ulong elapsed_microseconds =
         ResolveElapsedMicroseconds(
            start_microseconds);

      response.request_id =
         request.request_id;

      response.calculation_sequence =
         calculation_sequence;

      response.result =
         report.result;

      response.period =
         request.period;

      response.performance_result =
         performance_result;

      response.operational_result =
         operational_result;

      response.report =
         report;

      response.start_time =
         start_time;

      response.completion_time =
         completion_time;

      response.elapsed_microseconds =
         elapsed_microseconds;

      response.performance_completed =
         true;

      response.operational_completed =
         true;

      response.reporting_completed =
         true;

      response.throttled =
         false;

      response.empty_dataset =
         report.empty_dataset;

      response.partial_data =
         report.partial_data;

      response.capital_safety_veto_observed =
         report.capital_safety_veto_observed;

      response.reconciliation_observed =
         report.reconciliation_observed;

      response.operational =
         report.operational;

      response.completed =
         true;

      response.successful =
         true;

      response.valid =
         true;

      response.message =
         report.message;

      response.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateAnalyticsCalculationResponse(
            response,
            validation_error))
        {
         m_state =
            FTS_ANALYTICS_ENGINE_FAILED;

         m_latest_result =
            FTS_ANALYTICS_RESULT_VALIDATION_FAILED;

         m_statistics.failed_calculations++;
         m_statistics.validation_failures++;

         error_message =
            validation_error;

         RecordFailure(
            error_message);

         return(false);
        }

      m_latest_calculation_response =
         response;

      m_latest_report =
         report;

      m_latest_snapshot =
         report.snapshot;

      m_latest_result =
         report.result;

      m_latest_calculation_time =
         completion_time;

      m_latest_report_time =
         report.report_time;

      m_latest_calculation_tick_milliseconds =
         CurrentTickMilliseconds();

      m_calculation_available =
         true;

      m_report_available =
         true;

      m_state =
         FTS_ANALYTICS_ENGINE_READY;

      m_statistics.successful_calculations++;

      if(report.result ==
         FTS_ANALYTICS_RESULT_COMPLETED_WITH_WARNING ||
         report.result ==
         FTS_ANALYTICS_RESULT_PARTIAL_DATA)
         m_statistics.warning_calculations++;

      if(report.result ==
         FTS_ANALYTICS_RESULT_EMPTY_DATASET)
         m_statistics.empty_calculations++;

      m_statistics.cumulative_calculation_microseconds +=
         elapsed_microseconds;

      if(elapsed_microseconds >
         m_statistics.maximum_calculation_microseconds)
        {
         m_statistics.maximum_calculation_microseconds =
            elapsed_microseconds;
        }

      m_statistics.latest_calculation_time =
         completion_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      error_message =
         "";

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSAnalyticsEngine()
     {
      m_config.SetDefaults();

      m_latest_calculation_response.Reset();
      m_latest_report.Reset();
      m_latest_snapshot.Reset();
      m_statistics.Reset();

      m_state =
         FTS_ANALYTICS_ENGINE_UNINITIALIZED;

      m_latest_result =
         FTS_ANALYTICS_RESULT_NONE;

      m_next_request_id =
         1;

      m_next_calculation_sequence =
         1;

      m_latest_calculation_tick_milliseconds =
         0;

      m_configuration_time =
         0;

      m_initialization_time =
         0;

      m_latest_start_time =
         0;

      m_latest_stop_time =
         0;

      m_latest_sample_time =
         0;

      m_latest_calculation_time =
         0;

      m_latest_report_time =
         0;

      m_latest_failure_time =
         0;

      m_latest_shutdown_time =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_calculation_available =
         false;

      m_report_available =
         false;

      m_last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Configure top-level Engine.                                     |
   //+------------------------------------------------------------------+
   bool Configure(
      SFTSAnalyticsConfig &configuration,
      string              &error_message)
     {
      error_message =
         "";

      m_statistics.configuration_attempts++;

      if(m_initialized ||
         m_running)
        {
         error_message =
            "Analytics Engine cannot be configured after initialization.";

         m_statistics.failed_configurations++;

         RecordFailure(
            error_message);

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_configurations++;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Analytics configuration time.";

         m_statistics.failed_configurations++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_config =
         configuration;

      m_configuration_time =
         current_time;

      m_state =
         FTS_ANALYTICS_ENGINE_CONFIGURED;

      m_configured =
         true;

      m_latest_result =
         FTS_ANALYTICS_RESULT_NONE;

      m_statistics.successful_configurations++;

      m_statistics.configuration_time =
         current_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize all Analytics components transactionally.            |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      m_statistics.initialization_attempts++;

      if(!m_configured)
        {
         error_message =
            "Analytics Engine is not configured.";

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(m_initialized)
        {
         error_message =
            "Analytics Engine is already initialized.";

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Analytics initialization time.";

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_state =
         FTS_ANALYTICS_ENGINE_INITIALIZING;

      string component_error =
         "";

      if(!m_collector.Initialize(
            m_config,
            component_error))
        {
         m_state =
            FTS_ANALYTICS_ENGINE_FAILED;

         error_message =
            "Analytics Sample Collector initialization failed: "+
            component_error;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_performance_calculator.Initialize(
            m_config,
            component_error))
        {
         m_collector.Shutdown();

         m_state =
            FTS_ANALYTICS_ENGINE_FAILED;

         error_message =
            "Analytics Performance Calculator initialization failed: "+
            component_error;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_operational_calculator.Initialize(
            m_config,
            component_error))
        {
         m_performance_calculator.Shutdown();
         m_collector.Shutdown();

         m_state =
            FTS_ANALYTICS_ENGINE_FAILED;

         error_message =
            "Analytics Operational Calculator initialization failed: "+
            component_error;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_reporting_coordinator.Initialize(
            m_config,
            component_error))
        {
         m_operational_calculator.Shutdown();
         m_performance_calculator.Shutdown();
         m_collector.Shutdown();

         m_state =
            FTS_ANALYTICS_ENGINE_FAILED;

         error_message =
            "Analytics Reporting Coordinator initialization failed: "+
            component_error;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_latest_calculation_response.Reset();
      m_latest_report.Reset();
      m_latest_snapshot.Reset();

      m_initialization_time =
         current_time;

      m_latest_calculation_tick_milliseconds =
         0;

      m_initialized =
         true;

      m_running =
         false;

      m_calculation_available =
         false;

      m_report_available =
         false;

      m_state =
         FTS_ANALYTICS_ENGINE_INITIALIZED;

      m_latest_result =
         FTS_ANALYTICS_RESULT_NONE;

      m_statistics.successful_initializations++;

      m_statistics.initialization_time =
         current_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start Analytics runtime.                                        |
   //+------------------------------------------------------------------+
   bool Start(
      string &error_message)
     {
      error_message =
         "";

      m_statistics.start_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Engine is not initialized.";

         m_statistics.failed_starts++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Analytics Engine is already running.";

         m_statistics.failed_starts++;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      m_running =
         true;

      m_state =
         m_report_available ?
         FTS_ANALYTICS_ENGINE_READY :
         FTS_ANALYTICS_ENGINE_RUNNING;

      m_latest_start_time =
         current_time;

      m_statistics.successful_starts++;

      m_statistics.latest_start_time =
         current_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop Analytics runtime.                                         |
   //+------------------------------------------------------------------+
   bool Stop(
      string &error_message)
     {
      error_message =
         "";

      m_statistics.stop_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Analytics Engine is not initialized.";

         m_statistics.failed_stops++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_running)
        {
         error_message =
            "Analytics Engine is already stopped.";

         m_statistics.failed_stops++;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      m_running =
         false;

      m_state =
         FTS_ANALYTICS_ENGINE_STOPPED;

      m_latest_stop_time =
         current_time;

      m_statistics.successful_stops++;

      m_statistics.latest_stop_time =
         current_time;

      m_statistics.last_error =
         "";

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Restart stopped Analytics runtime.                              |
   //+------------------------------------------------------------------+
   bool Restart(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         if(!Stop(
               error_message))
            return(false);
        }

      return(
         Start(
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Add canonical trade sample.                                     |
   //+------------------------------------------------------------------+
   bool AddTradeSample(
      SFTSAnalyticsTradeSample &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.trade_samples_received++;

      if(!RuntimeActive())
        {
         error_message =
            "Analytics Engine is not running.";

         m_statistics.trade_samples_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_collector.AddTradeSample(
            sample,
            operation_result,
            error_message))
        {
         m_statistics.trade_samples_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.trade_samples_accepted++;

      RecordSampleTime(
         sample.sample_time);

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Add canonical equity sample.                                    |
   //+------------------------------------------------------------------+
   bool AddEquitySample(
      SFTSAnalyticsEquitySample &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.equity_samples_received++;

      if(!RuntimeActive())
        {
         error_message =
            "Analytics Engine is not running.";

         m_statistics.equity_samples_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_collector.AddEquitySample(
            sample,
            operation_result,
            error_message))
        {
         m_statistics.equity_samples_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.equity_samples_accepted++;

      RecordSampleTime(
         sample.sample_time);

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Add canonical execution sample.                                 |
   //+------------------------------------------------------------------+
   bool AddExecutionSample(
      SFTSAnalyticsExecutionSample &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.execution_samples_received++;

      if(!RuntimeActive())
        {
         error_message =
            "Analytics Engine is not running.";

         m_statistics.execution_samples_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_collector.AddExecutionSample(
            sample,
            operation_result,
            error_message))
        {
         m_statistics.execution_samples_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.execution_samples_accepted++;

      RecordSampleTime(
         sample.sample_time);

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Add canonical risk sample.                                      |
   //+------------------------------------------------------------------+
   bool AddRiskSample(
      SFTSAnalyticsRiskSample &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.risk_samples_received++;

      if(!RuntimeActive())
        {
         error_message =
            "Analytics Engine is not running.";

         m_statistics.risk_samples_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_collector.AddRiskSample(
            sample,
            operation_result,
            error_message))
        {
         m_statistics.risk_samples_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.risk_samples_accepted++;

      RecordSampleTime(
         sample.sample_time);

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Add canonical Recovery sample.                                  |
   //+------------------------------------------------------------------+
   bool AddRecoverySample(
      SFTSAnalyticsRecoverySample &sample,
      SFTSAnalyticsRegistryOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.recovery_samples_received++;

      if(!RuntimeActive())
        {
         error_message =
            "Analytics Engine is not running.";

         m_statistics.recovery_samples_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_collector.AddRecoverySample(
            sample,
            operation_result,
            error_message))
        {
         m_statistics.recovery_samples_rejected++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.recovery_samples_accepted++;

      RecordSampleTime(
         sample.sample_time);

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Run default-period calculation without throttling.              |
   //+------------------------------------------------------------------+
   bool Calculate(
      SFTSAnalyticsCalculationResponse &response,
      string                           &error_message)
     {
      return(
         CalculatePeriod(
            m_config.default_period,
            false,
            false,
            "Manual default-period Analytics calculation.",
            response,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Run named period calculation.                                   |
   //+------------------------------------------------------------------+
   bool CalculatePeriod(
      const ENUM_FTS_ANALYTICS_PERIOD period,
      const bool enforce_throttle,
      const bool timer_request,
      const string reason,
      SFTSAnalyticsCalculationResponse &response,
      string &error_message)
     {
      response.Reset();

      error_message =
         "";

      SFTSAnalyticsCalculationRequest request;
      request.Reset();

      if(!BuildCalculationRequest(
            period,
            0,
            0,
            enforce_throttle,
            timer_request,
            reason,
            request,
            error_message))
        {
         RecordFailure(
            error_message);

         return(false);
        }

      return(
         ExecuteCalculation(
            request,
            response,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Run custom-period calculation.                                  |
   //+------------------------------------------------------------------+
   bool CalculateCustom(
      const datetime custom_start_time,
      const datetime custom_end_time,
      const bool enforce_throttle,
      SFTSAnalyticsCalculationResponse &response,
      string &error_message)
     {
      response.Reset();

      error_message =
         "";

      SFTSAnalyticsCalculationRequest request;
      request.Reset();

      if(!BuildCalculationRequest(
            FTS_ANALYTICS_PERIOD_CUSTOM,
            custom_start_time,
            custom_end_time,
            enforce_throttle,
            false,
            "Manual custom-period Analytics calculation.",
            request,
            error_message))
        {
         RecordFailure(
            error_message);

         return(false);
        }

      return(
         ExecuteCalculation(
            request,
            response,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Timer-facing calculation method.                                |
   //+------------------------------------------------------------------+
   bool OnTimer(
      SFTSAnalyticsCalculationResponse &response,
      string                           &error_message)
     {
      return(
         CalculatePeriod(
            m_config.default_period,
            true,
            true,
            "Timer Analytics calculation.",
            response,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Determine whether a new calculation is due.                     |
   //+------------------------------------------------------------------+
   bool CalculationDue()
     {
      if(!RuntimeActive())
         return(false);

      if(m_latest_calculation_tick_milliseconds == 0)
         return(true);

      const ulong current_tick =
         CurrentTickMilliseconds();

      if(current_tick <
         m_latest_calculation_tick_milliseconds)
         return(true);

      const ulong elapsed =
         current_tick-
         m_latest_calculation_tick_milliseconds;

      return(
         elapsed >=
         (ulong)m_config.calculation_interval_milliseconds);
     }

   //+------------------------------------------------------------------+
   //| Return latest calculation response.                             |
   //+------------------------------------------------------------------+
   bool GetLatestCalculationResponse(
      SFTSAnalyticsCalculationResponse &response,
      string                           &error_message)
     {
      response.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_calculation_available ||
         !m_latest_calculation_response.valid)
        {
         error_message =
            "Latest Analytics calculation response is unavailable.";

         return(false);
        }

      response =
         m_latest_calculation_response;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest report.                                           |
   //+------------------------------------------------------------------+
   bool GetLatestReport(
      SFTSAnalyticsReport &report,
      string              &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_report_available ||
         !m_latest_report.valid)
        {
         error_message =
            "Latest Analytics report is unavailable.";

         return(false);
        }

      report =
         m_latest_report;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest snapshot with current top-level lifecycle state.   |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSAnalyticsSnapshot &snapshot,
      string                &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_report_available ||
         !m_latest_snapshot.valid)
        {
         error_message =
            "Latest Analytics snapshot is unavailable.";

         return(false);
        }

      snapshot =
         m_latest_snapshot;

      snapshot.engine_state =
         m_state;

      snapshot.configured =
         m_configured;

      snapshot.initialized =
         m_initialized;

      snapshot.running =
         m_running;

      snapshot.configuration_time =
         m_configuration_time;

      snapshot.initialization_time =
         m_initialization_time;

      snapshot.latest_calculation_time =
         m_latest_calculation_time;

      snapshot.snapshot_time =
         FTSAnalyticsSafeCurrentTime();

      snapshot.operational =
         m_running &&
         m_latest_report.operational &&
         !m_latest_report.stale_data &&
         !m_latest_report.capital_safety_veto_observed &&
         !m_latest_report.reconciliation_observed;

      snapshot.valid =
         true;

      return(
         FTSValidateAnalyticsSnapshot(
            snapshot,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return top-level health.                                        |
   //+------------------------------------------------------------------+
   bool GetHealth(
      SFTSAnalyticsEngineHealth &health,
      string                    &error_message)
     {
      health.Reset();

      error_message =
         "";

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      health.engine_state =
         m_state;

      health.latest_result =
         m_latest_result;

      health.evaluation_time =
         current_time;

      health.initialization_time =
         m_initialization_time;

      health.latest_start_time =
         m_latest_start_time;

      health.latest_stop_time =
         m_latest_stop_time;

      health.latest_sample_time =
         m_latest_sample_time;

      health.latest_calculation_time =
         m_latest_calculation_time;

      health.latest_report_time =
         m_latest_report_time;

      health.trade_sample_count =
         m_collector.TradeSampleCount();

      health.equity_sample_count =
         m_collector.EquitySampleCount();

      health.execution_sample_count =
         m_collector.ExecutionSampleCount();

      health.risk_sample_count =
         m_collector.RiskSampleCount();

      health.recovery_sample_count =
         m_collector.RecoverySampleCount();

      health.configured =
         m_configured;

      health.initialized =
         m_initialized;

      health.running =
         m_running;

      health.collector_initialized =
         m_collector.IsInitialized();

      health.performance_calculator_initialized =
         m_performance_calculator.IsInitialized();

      health.operational_calculator_initialized =
         m_operational_calculator.IsInitialized();

      health.reporting_coordinator_initialized =
         m_reporting_coordinator.IsInitialized();

      health.samples_available =
         m_collector.HasAnySamples();

      health.calculation_available =
         m_calculation_available;

      health.report_available =
         m_report_available;

      health.calculation_due =
         CalculationDue();

      if(m_report_available)
        {
         health.analytics_health =
            m_latest_report.snapshot.health.health_state;

         health.partial_data =
            m_latest_report.partial_data;

         health.stale_data =
            m_latest_report.stale_data;

         health.capital_safety_veto_observed =
            m_latest_report.capital_safety_veto_observed;

         health.reconciliation_observed =
            m_latest_report.reconciliation_observed;

         health.operational =
            IsOperational();

         health.message =
            m_latest_report.message;
        }
      else
        {
         health.analytics_health =
            m_initialized ?
            FTS_ANALYTICS_HEALTH_WARNING :
            FTS_ANALYTICS_HEALTH_UNKNOWN;

         health.partial_data =
            false;

         health.stale_data =
            false;

         health.capital_safety_veto_observed =
            false;

         health.reconciliation_observed =
            false;

         health.operational =
            false;

         health.message =
            m_initialized ?
            "Analytics Engine is initialized without a published report." :
            "Analytics Engine is not initialized.";
        }

      health.valid =
         true;

      health.last_error =
         m_last_error;

      return(
         FTSValidateAnalyticsEngineHealth(
            health,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Latest performance aggregate.                                   |
   //+------------------------------------------------------------------+
   bool GetLatestPerformance(
      SFTSAnalyticsPerformanceAggregate &aggregate,
      string                            &error_message)
     {
      return(
         m_performance_calculator.GetLatestPerformance(
            aggregate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Latest drawdown aggregate.                                      |
   //+------------------------------------------------------------------+
   bool GetLatestDrawdown(
      SFTSAnalyticsDrawdownAggregate &aggregate,
      string                         &error_message)
     {
      return(
         m_performance_calculator.GetLatestDrawdown(
            aggregate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Latest execution aggregate.                                     |
   //+------------------------------------------------------------------+
   bool GetLatestExecutionAggregate(
      SFTSAnalyticsExecutionAggregate &aggregate,
      string                          &error_message)
     {
      return(
         m_operational_calculator.GetLatestExecutionAggregate(
            aggregate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Latest risk aggregate.                                          |
   //+------------------------------------------------------------------+
   bool GetLatestRiskAggregate(
      SFTSAnalyticsRiskAggregate &aggregate,
      string                     &error_message)
     {
      return(
         m_operational_calculator.GetLatestRiskAggregate(
            aggregate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Latest Recovery aggregate.                                      |
   //+------------------------------------------------------------------+
   bool GetLatestRecoveryAggregate(
      SFTSAnalyticsRecoveryAggregate &aggregate,
      string                         &error_message)
     {
      return(
         m_operational_calculator.GetLatestRecoveryAggregate(
            aggregate,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy dashboard rows.                                            |
   //+------------------------------------------------------------------+
   bool CopyDashboardRows(
      SFTSAnalyticsDashboardRow &rows[],
      int                       &copied_count,
      string                    &error_message)
     {
      return(
         m_reporting_coordinator.CopyDashboardRows(
            rows,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy canonical trade samples.                                   |
   //+------------------------------------------------------------------+
   bool CopyTradeSamples(
      SFTSAnalyticsTradeSample &samples[],
      int                      &copied_count,
      string                   &error_message)
     {
      return(
         m_collector.CopyTradeSamples(
            samples,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy canonical equity samples.                                  |
   //+------------------------------------------------------------------+
   bool CopyEquitySamples(
      SFTSAnalyticsEquitySample &samples[],
      int                       &copied_count,
      string                    &error_message)
     {
      return(
         m_collector.CopyEquitySamples(
            samples,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy canonical execution samples.                               |
   //+------------------------------------------------------------------+
   bool CopyExecutionSamples(
      SFTSAnalyticsExecutionSample &samples[],
      int                          &copied_count,
      string                       &error_message)
     {
      return(
         m_collector.CopyExecutionSamples(
            samples,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy canonical risk samples.                                    |
   //+------------------------------------------------------------------+
   bool CopyRiskSamples(
      SFTSAnalyticsRiskSample &samples[],
      int                     &copied_count,
      string                  &error_message)
     {
      return(
         m_collector.CopyRiskSamples(
            samples,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy canonical Recovery samples.                                |
   //+------------------------------------------------------------------+
   bool CopyRecoverySamples(
      SFTSAnalyticsRecoverySample &samples[],
      int                         &copied_count,
      string                      &error_message)
     {
      return(
         m_collector.CopyRecoverySamples(
            samples,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest trade sample.                                     |
   //+------------------------------------------------------------------+
   bool GetLatestTradeSample(
      SFTSAnalyticsTradeSample &sample,
      string                   &error_message)
     {
      return(
         m_collector.GetLatestTradeSample(
            sample,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest equity sample.                                    |
   //+------------------------------------------------------------------+
   bool GetLatestEquitySample(
      SFTSAnalyticsEquitySample &sample,
      string                    &error_message)
     {
      return(
         m_collector.GetLatestEquitySample(
            sample,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest execution sample.                                 |
   //+------------------------------------------------------------------+
   bool GetLatestExecutionSample(
      SFTSAnalyticsExecutionSample &sample,
      string                       &error_message)
     {
      return(
         m_collector.GetLatestExecutionSample(
            sample,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest risk sample.                                      |
   //+------------------------------------------------------------------+
   bool GetLatestRiskSample(
      SFTSAnalyticsRiskSample &sample,
      string                  &error_message)
     {
      return(
         m_collector.GetLatestRiskSample(
            sample,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest Recovery sample.                                  |
   //+------------------------------------------------------------------+
   bool GetLatestRecoverySample(
      SFTSAnalyticsRecoverySample &sample,
      string                      &error_message)
     {
      return(
         m_collector.GetLatestRecoverySample(
            sample,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Human-readable report.                                         |
   //+------------------------------------------------------------------+
   bool GetHumanSummary(
      string &summary,
      string &error_message)
     {
      return(
         m_reporting_coordinator.GetHumanSummary(
            summary,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Compact report.                                                 |
   //+------------------------------------------------------------------+
   bool GetCompactSummary(
      string &summary,
      string &error_message)
     {
      return(
         m_reporting_coordinator.GetCompactSummary(
            summary,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| CSV header.                                                     |
   //+------------------------------------------------------------------+
   bool GetCsvHeader(
      string &header,
      string &error_message)
     {
      return(
         m_reporting_coordinator.GetCsvHeader(
            header,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| CSV record.                                                     |
   //+------------------------------------------------------------------+
   bool GetCsvRecord(
      string &record,
      string &error_message)
     {
      return(
         m_reporting_coordinator.GetCsvRecord(
            record,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Top-level statistics.                                          |
   //+------------------------------------------------------------------+
   bool GetEngineStatistics(
      SFTSAnalyticsEngineStatistics &statistics,
      string                        &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Engine is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateAnalyticsEngineStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Collection statistics.                                         |
   //+------------------------------------------------------------------+
   bool GetCollectionStatistics(
      SFTSAnalyticsCollectionStatistics &statistics,
      string                            &error_message)
     {
      return(
         m_collector.GetStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Performance-calculator statistics.                              |
   //+------------------------------------------------------------------+
   bool GetPerformanceStatistics(
      SFTSAnalyticsPerformanceCalculatorStatistics &statistics,
      string                                       &error_message)
     {
      return(
         m_performance_calculator.GetStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Operational-calculator statistics.                              |
   //+------------------------------------------------------------------+
   bool GetOperationalStatistics(
      SFTSAnalyticsOperationalCalculatorStatistics &statistics,
      string                                       &error_message)
     {
      return(
         m_operational_calculator.GetStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Reporting statistics.                                          |
   //+------------------------------------------------------------------+
   bool GetReportingStatistics(
      SFTSAnalyticsReportingStatistics &statistics,
      string                           &error_message)
     {
      return(
         m_reporting_coordinator.GetStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Clear canonical sample storage only.                            |
   //+------------------------------------------------------------------+
   bool ClearCollectionState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Engine is not initialized.";

         return(false);
        }

      m_collector.Clear();

      m_latest_sample_time =
         0;

      m_statistics.latest_sample_time =
         0;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear calculated and reporting state only.                      |
   //+------------------------------------------------------------------+
   bool ClearCalculationState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Engine is not initialized.";

         return(false);
        }

      m_performance_calculator.Clear();
      m_operational_calculator.Clear();
      m_reporting_coordinator.Clear();

      m_latest_calculation_response.Reset();
      m_latest_report.Reset();
      m_latest_snapshot.Reset();

      m_latest_calculation_tick_milliseconds =
         0;

      m_latest_calculation_time =
         0;

      m_latest_report_time =
         0;

      m_calculation_available =
         false;

      m_report_available =
         false;

      m_latest_result =
         FTS_ANALYTICS_RESULT_NONE;

      m_state =
         m_running ?
         FTS_ANALYTICS_ENGINE_RUNNING :
         FTS_ANALYTICS_ENGINE_STOPPED;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear all Analytics-owned runtime data.                         |
   //+------------------------------------------------------------------+
   bool ClearAnalyticsState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Analytics Engine is not initialized.";

         return(false);
        }

      m_collector.Clear();

      m_performance_calculator.Clear();
      m_operational_calculator.Clear();
      m_reporting_coordinator.Clear();

      m_latest_calculation_response.Reset();
      m_latest_report.Reset();
      m_latest_snapshot.Reset();

      m_latest_calculation_tick_milliseconds =
         0;

      m_latest_sample_time =
         0;

      m_latest_calculation_time =
         0;

      m_latest_report_time =
         0;

      m_calculation_available =
         false;

      m_report_available =
         false;

      m_latest_result =
         FTS_ANALYTICS_RESULT_NONE;

      m_state =
         m_running ?
         FTS_ANALYTICS_ENGINE_RUNNING :
         FTS_ANALYTICS_ENGINE_STOPPED;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset Engine to unconfigured state.                             |
   //+------------------------------------------------------------------+
   bool Reset(
      string &error_message)
     {
      error_message =
         "";

      if(m_running)
        {
         error_message =
            "Running Analytics Engine cannot be reset.";

         return(false);
        }

      m_reporting_coordinator.Shutdown();
      m_operational_calculator.Shutdown();
      m_performance_calculator.Shutdown();
      m_collector.Shutdown();

      m_config.SetDefaults();

      m_latest_calculation_response.Reset();
      m_latest_report.Reset();
      m_latest_snapshot.Reset();
      m_statistics.Reset();

      m_state =
         FTS_ANALYTICS_ENGINE_UNINITIALIZED;

      m_latest_result =
         FTS_ANALYTICS_RESULT_NONE;

      m_next_request_id =
         1;

      m_next_calculation_sequence =
         1;

      m_latest_calculation_tick_milliseconds =
         0;

      m_configuration_time =
         0;

      m_initialization_time =
         0;

      m_latest_start_time =
         0;

      m_latest_stop_time =
         0;

      m_latest_sample_time =
         0;

      m_latest_calculation_time =
         0;

      m_latest_report_time =
         0;

      m_latest_failure_time =
         0;

      m_latest_shutdown_time =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_calculation_available =
         false;

      m_report_available =
         false;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shutdown top-level Engine.                                      |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(m_running)
        {
         string stop_error =
            "";

         if(!Stop(
               stop_error))
           {
            error_message =
               stop_error;

            return(false);
           }
        }

      m_reporting_coordinator.Shutdown();
      m_operational_calculator.Shutdown();
      m_performance_calculator.Shutdown();
      m_collector.Shutdown();

      const datetime current_time =
         FTSAnalyticsSafeCurrentTime();

      m_latest_calculation_response.Reset();
      m_latest_report.Reset();
      m_latest_snapshot.Reset();

      m_state =
         FTS_ANALYTICS_ENGINE_SHUTDOWN;

      m_latest_result =
         FTS_ANALYTICS_RESULT_NONE;

      m_latest_calculation_tick_milliseconds =
         0;

      m_latest_shutdown_time =
         current_time;

      m_statistics.latest_shutdown_time =
         current_time;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_calculation_available =
         false;

      m_report_available =
         false;

      m_last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Lifecycle and availability queries.                             |
   //+------------------------------------------------------------------+
   ENUM_FTS_ANALYTICS_ENGINE_STATE State()
     {
      return(m_state);
     }

   ENUM_FTS_ANALYTICS_RESULT LatestResult()
     {
      return(m_latest_result);
     }

   bool IsConfigured()
     {
      return(m_configured);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool IsRunning()
     {
      return(RuntimeActive());
     }

   bool HasSamples()
     {
      return(
         m_initialized &&
         m_collector.HasAnySamples());
     }

   bool HasCalculation()
     {
      return(
         m_initialized &&
         m_calculation_available);
     }

   bool HasReport()
     {
      return(
         m_initialized &&
         m_report_available);
     }

   bool IsOperational()
     {
      if(!RuntimeActive() ||
         !m_report_available ||
         !m_latest_report.valid)
         return(false);

      if(m_latest_report.stale_data ||
         m_latest_report.capital_safety_veto_observed ||
         m_latest_report.reconciliation_observed)
         return(false);

      return(
         m_latest_report.operational);
     }

   int TradeSampleCount()
     {
      return(m_collector.TradeSampleCount());
     }

   int EquitySampleCount()
     {
      return(m_collector.EquitySampleCount());
     }

   int ExecutionSampleCount()
     {
      return(m_collector.ExecutionSampleCount());
     }

   int RiskSampleCount()
     {
      return(m_collector.RiskSampleCount());
     }

   int RecoverySampleCount()
     {
      return(m_collector.RecoverySampleCount());
     }
  };
#endif
//+------------------------------------------------------------------+