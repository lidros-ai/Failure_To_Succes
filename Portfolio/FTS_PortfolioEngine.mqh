//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_PortfolioEngine.mqh                                 |
//+------------------------------------------------------------------+
#ifndef FTS_PORTFOLIO_ENGINE_MQH
#define FTS_PORTFOLIO_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>

#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>

//+------------------------------------------------------------------+
//| Phase 21 Part 1A - Constants, Enums and Utilities                |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Portfolio constants.                                             |
//+------------------------------------------------------------------+
#define FTS_MAX_PORTFOLIO_POSITIONS                  1000
#define FTS_MAX_PORTFOLIO_SYMBOLS                     128
#define FTS_MAX_PORTFOLIO_EVENTS                     4000
#define FTS_MAX_PORTFOLIO_SNAPSHOTS                  2000
#define FTS_MAX_PORTFOLIO_LIMIT_BREACHES               64

#define FTS_DEFAULT_PORTFOLIO_REFRESH_INTERVAL_MS      250
#define FTS_DEFAULT_PORTFOLIO_MAX_POSITIONS             20
#define FTS_DEFAULT_PORTFOLIO_MAX_SYMBOL_POSITIONS       5

#define FTS_DEFAULT_PORTFOLIO_MAX_GROSS_EXPOSURE_PCT  100.0
#define FTS_DEFAULT_PORTFOLIO_MAX_NET_EXPOSURE_PCT     50.0
#define FTS_DEFAULT_PORTFOLIO_MAX_SYMBOL_EXPOSURE_PCT  25.0
#define FTS_DEFAULT_PORTFOLIO_MAX_DIRECTION_EXPOSURE_PCT 70.0
#define FTS_DEFAULT_PORTFOLIO_MAX_MARGIN_USAGE_PCT     35.0
#define FTS_DEFAULT_PORTFOLIO_MAX_DRAWDOWN_PCT         10.0
#define FTS_DEFAULT_PORTFOLIO_MAX_CONCENTRATION_PCT    30.0
#define FTS_DEFAULT_PORTFOLIO_MIN_FREE_MARGIN_LEVEL_PCT 150.0

#define FTS_PORTFOLIO_NUMERIC_EPSILON            0.00000001

//+------------------------------------------------------------------+
//| Portfolio Engine lifecycle state.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_ENGINE_STATE
  {
   FTS_PORTFOLIO_ENGINE_UNINITIALIZED = 0,
   FTS_PORTFOLIO_ENGINE_CONFIGURED,
   FTS_PORTFOLIO_ENGINE_INITIALIZING,
   FTS_PORTFOLIO_ENGINE_INITIALIZED,
   FTS_PORTFOLIO_ENGINE_RUNNING,
   FTS_PORTFOLIO_ENGINE_STOPPED,
   FTS_PORTFOLIO_ENGINE_FAILED,
   FTS_PORTFOLIO_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Portfolio health classification.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_HEALTH
  {
   FTS_PORTFOLIO_HEALTH_UNKNOWN = 0,
   FTS_PORTFOLIO_HEALTH_HEALTHY,
   FTS_PORTFOLIO_HEALTH_WARNING,
   FTS_PORTFOLIO_HEALTH_LIMIT_BREACH,
   FTS_PORTFOLIO_HEALTH_RECONCILIATION_REQUIRED,
   FTS_PORTFOLIO_HEALTH_FAILED,
   FTS_PORTFOLIO_HEALTH_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Portfolio operation.                                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_OPERATION
  {
   FTS_PORTFOLIO_OPERATION_NONE = 0,
   FTS_PORTFOLIO_OPERATION_INITIALIZE,
   FTS_PORTFOLIO_OPERATION_START,
   FTS_PORTFOLIO_OPERATION_STOP,
   FTS_PORTFOLIO_OPERATION_REGISTER,
   FTS_PORTFOLIO_OPERATION_UPDATE,
   FTS_PORTFOLIO_OPERATION_REMOVE,
   FTS_PORTFOLIO_OPERATION_REFRESH,
   FTS_PORTFOLIO_OPERATION_RECONCILE,
   FTS_PORTFOLIO_OPERATION_QUERY,
   FTS_PORTFOLIO_OPERATION_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Portfolio position state.                                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_POSITION_STATE
  {
   FTS_PORTFOLIO_POSITION_NONE = 0,
   FTS_PORTFOLIO_POSITION_REGISTERED,
   FTS_PORTFOLIO_POSITION_ACTIVE,
   FTS_PORTFOLIO_POSITION_CLOSING,
   FTS_PORTFOLIO_POSITION_CLOSED,
   FTS_PORTFOLIO_POSITION_RECONCILIATION_REQUIRED,
   FTS_PORTFOLIO_POSITION_ERROR,
   FTS_PORTFOLIO_POSITION_ARCHIVED
  };

//+------------------------------------------------------------------+
//| Exposure classification.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_EXPOSURE_CLASS
  {
   FTS_PORTFOLIO_EXPOSURE_NONE = 0,
   FTS_PORTFOLIO_EXPOSURE_LOW,
   FTS_PORTFOLIO_EXPOSURE_MODERATE,
   FTS_PORTFOLIO_EXPOSURE_HIGH,
   FTS_PORTFOLIO_EXPOSURE_CRITICAL
  };

//+------------------------------------------------------------------+
//| Margin utilization classification.                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_MARGIN_CLASS
  {
   FTS_PORTFOLIO_MARGIN_UNKNOWN = 0,
   FTS_PORTFOLIO_MARGIN_SAFE,
   FTS_PORTFOLIO_MARGIN_ELEVATED,
   FTS_PORTFOLIO_MARGIN_HIGH,
   FTS_PORTFOLIO_MARGIN_CRITICAL
  };

//+------------------------------------------------------------------+
//| Concentration classification.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_CONCENTRATION_CLASS
  {
   FTS_PORTFOLIO_CONCENTRATION_NONE = 0,
   FTS_PORTFOLIO_CONCENTRATION_DIVERSIFIED,
   FTS_PORTFOLIO_CONCENTRATION_MODERATE,
   FTS_PORTFOLIO_CONCENTRATION_HIGH,
   FTS_PORTFOLIO_CONCENTRATION_CRITICAL
  };

//+------------------------------------------------------------------+
//| Portfolio limit type.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_LIMIT_TYPE
  {
   FTS_PORTFOLIO_LIMIT_NONE = 0,
   FTS_PORTFOLIO_LIMIT_MAX_POSITIONS,
   FTS_PORTFOLIO_LIMIT_MAX_SYMBOL_POSITIONS,
   FTS_PORTFOLIO_LIMIT_GROSS_EXPOSURE,
   FTS_PORTFOLIO_LIMIT_NET_EXPOSURE,
   FTS_PORTFOLIO_LIMIT_SYMBOL_EXPOSURE,
   FTS_PORTFOLIO_LIMIT_DIRECTION_EXPOSURE,
   FTS_PORTFOLIO_LIMIT_MARGIN_USAGE,
   FTS_PORTFOLIO_LIMIT_FREE_MARGIN_LEVEL,
   FTS_PORTFOLIO_LIMIT_DRAWDOWN,
   FTS_PORTFOLIO_LIMIT_CONCENTRATION,
   FTS_PORTFOLIO_LIMIT_RECONCILIATION
  };

//+------------------------------------------------------------------+
//| Portfolio limit evaluation result.                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_LIMIT_RESULT
  {
   FTS_PORTFOLIO_LIMIT_RESULT_NONE = 0,
   FTS_PORTFOLIO_LIMIT_RESULT_WITHIN_LIMIT,
   FTS_PORTFOLIO_LIMIT_RESULT_WARNING,
   FTS_PORTFOLIO_LIMIT_RESULT_BREACHED,
   FTS_PORTFOLIO_LIMIT_RESULT_VETO
  };

//+------------------------------------------------------------------+
//| Portfolio data source.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_DATA_SOURCE
  {
   FTS_PORTFOLIO_DATA_NONE = 0,
   FTS_PORTFOLIO_DATA_POSITION_MANAGEMENT,
   FTS_PORTFOLIO_DATA_TRADE_LIFECYCLE,
   FTS_PORTFOLIO_DATA_BROKER_ACCOUNT,
   FTS_PORTFOLIO_DATA_RECOVERY,
   FTS_PORTFOLIO_DATA_RECONCILIATION
  };

//+------------------------------------------------------------------+
//| Return safe current time.                                        |
//+------------------------------------------------------------------+
datetime FTSPortfolioSafeCurrentTime()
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
//| Return a safe percentage.                                        |
//+------------------------------------------------------------------+
double FTSPortfolioSafePercent(
   const double numerator,
   const double denominator)
  {
   if(!MathIsValidNumber(numerator) ||
      !MathIsValidNumber(denominator) ||
      MathAbs(denominator) <=
         FTS_PORTFOLIO_NUMERIC_EPSILON)
      return(0.0);

   return(
      numerator/
      denominator*
      100.0);
  }

//+------------------------------------------------------------------+
//| Return safe non-negative value.                                  |
//+------------------------------------------------------------------+
double FTSPortfolioNonNegative(
   const double value)
  {
   if(!MathIsValidNumber(value) ||
      value < 0.0)
      return(0.0);

   return(value);
  }

//+------------------------------------------------------------------+
//| Convert engine state to text.                                    |
//+------------------------------------------------------------------+
string FTSPortfolioEngineStateToString(
   const ENUM_FTS_PORTFOLIO_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_PORTFOLIO_ENGINE_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_PORTFOLIO_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_PORTFOLIO_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_PORTFOLIO_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_PORTFOLIO_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_PORTFOLIO_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_PORTFOLIO_ENGINE_FAILED:
         return("FAILED");

      case FTS_PORTFOLIO_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert health state to text.                                    |
//+------------------------------------------------------------------+
string FTSPortfolioHealthToString(
   const ENUM_FTS_PORTFOLIO_HEALTH health)
  {
   switch(health)
     {
      case FTS_PORTFOLIO_HEALTH_UNKNOWN:
         return("UNKNOWN");

      case FTS_PORTFOLIO_HEALTH_HEALTHY:
         return("HEALTHY");

      case FTS_PORTFOLIO_HEALTH_WARNING:
         return("WARNING");

      case FTS_PORTFOLIO_HEALTH_LIMIT_BREACH:
         return("LIMIT_BREACH");

      case FTS_PORTFOLIO_HEALTH_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_PORTFOLIO_HEALTH_FAILED:
         return("FAILED");

      case FTS_PORTFOLIO_HEALTH_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert portfolio position state to text.                        |
//+------------------------------------------------------------------+
string FTSPortfolioPositionStateToString(
   const ENUM_FTS_PORTFOLIO_POSITION_STATE state)
  {
   switch(state)
     {
      case FTS_PORTFOLIO_POSITION_NONE:
         return("NONE");

      case FTS_PORTFOLIO_POSITION_REGISTERED:
         return("REGISTERED");

      case FTS_PORTFOLIO_POSITION_ACTIVE:
         return("ACTIVE");

      case FTS_PORTFOLIO_POSITION_CLOSING:
         return("CLOSING");

      case FTS_PORTFOLIO_POSITION_CLOSED:
         return("CLOSED");

      case FTS_PORTFOLIO_POSITION_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_PORTFOLIO_POSITION_ERROR:
         return("ERROR");

      case FTS_PORTFOLIO_POSITION_ARCHIVED:
         return("ARCHIVED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert exposure classification to text.                         |
//+------------------------------------------------------------------+
string FTSPortfolioExposureClassToString(
   const ENUM_FTS_PORTFOLIO_EXPOSURE_CLASS exposure_class)
  {
   switch(exposure_class)
     {
      case FTS_PORTFOLIO_EXPOSURE_NONE:
         return("NONE");

      case FTS_PORTFOLIO_EXPOSURE_LOW:
         return("LOW");

      case FTS_PORTFOLIO_EXPOSURE_MODERATE:
         return("MODERATE");

      case FTS_PORTFOLIO_EXPOSURE_HIGH:
         return("HIGH");

      case FTS_PORTFOLIO_EXPOSURE_CRITICAL:
         return("CRITICAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert margin class to text.                                    |
//+------------------------------------------------------------------+
string FTSPortfolioMarginClassToString(
   const ENUM_FTS_PORTFOLIO_MARGIN_CLASS margin_class)
  {
   switch(margin_class)
     {
      case FTS_PORTFOLIO_MARGIN_UNKNOWN:
         return("UNKNOWN");

      case FTS_PORTFOLIO_MARGIN_SAFE:
         return("SAFE");

      case FTS_PORTFOLIO_MARGIN_ELEVATED:
         return("ELEVATED");

      case FTS_PORTFOLIO_MARGIN_HIGH:
         return("HIGH");

      case FTS_PORTFOLIO_MARGIN_CRITICAL:
         return("CRITICAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert concentration class to text.                             |
//+------------------------------------------------------------------+
string FTSPortfolioConcentrationClassToString(
   const ENUM_FTS_PORTFOLIO_CONCENTRATION_CLASS concentration_class)
  {
   switch(concentration_class)
     {
      case FTS_PORTFOLIO_CONCENTRATION_NONE:
         return("NONE");

      case FTS_PORTFOLIO_CONCENTRATION_DIVERSIFIED:
         return("DIVERSIFIED");

      case FTS_PORTFOLIO_CONCENTRATION_MODERATE:
         return("MODERATE");

      case FTS_PORTFOLIO_CONCENTRATION_HIGH:
         return("HIGH");

      case FTS_PORTFOLIO_CONCENTRATION_CRITICAL:
         return("CRITICAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert position direction to text.                              |
//+------------------------------------------------------------------+
string FTSPortfolioDirectionToString(
   const ENUM_FTS_POSITION_DIRECTION direction)
  {
   switch(direction)
     {
      case FTS_POSITION_DIRECTION_NONE:
         return("NONE");

      case FTS_POSITION_DIRECTION_BUY:
         return("BUY");

      case FTS_POSITION_DIRECTION_SELL:
         return("SELL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Phase 21 Part 1B - Portfolio Configuration                       |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Complete Portfolio Engine configuration.                         |
//+------------------------------------------------------------------+
struct SFTSPortfolioConfig
  {
   ulong magic_number;

   int   maximum_positions;
   int   maximum_symbol_positions;

   double maximum_gross_exposure_percent;
   double maximum_net_exposure_percent;
   double maximum_symbol_exposure_percent;
   double maximum_direction_exposure_percent;
   double maximum_margin_usage_percent;
   double minimum_free_margin_level_percent;
   double maximum_drawdown_percent;
   double maximum_concentration_percent;

   uint refresh_interval_milliseconds;

   bool enforce_magic_match;
   bool include_manual_positions;
   bool include_pending_orders;
   bool include_closed_positions;
   bool include_recovered_positions;

   bool enforce_position_limit;
   bool enforce_symbol_position_limit;
   bool enforce_gross_exposure_limit;
   bool enforce_net_exposure_limit;
   bool enforce_symbol_exposure_limit;
   bool enforce_direction_exposure_limit;
   bool enforce_margin_limit;
   bool enforce_drawdown_limit;
   bool enforce_concentration_limit;

   bool fail_on_unmanaged_exposure;
   bool fail_on_reconciliation_required;
   bool publish_events;
   bool log_successes;
   bool log_warnings;
   bool log_limit_breaches;

   void SetDefaults()
     {
      magic_number =
         21000001;

      maximum_positions =
         FTS_DEFAULT_PORTFOLIO_MAX_POSITIONS;

      maximum_symbol_positions =
         FTS_DEFAULT_PORTFOLIO_MAX_SYMBOL_POSITIONS;

      maximum_gross_exposure_percent =
         FTS_DEFAULT_PORTFOLIO_MAX_GROSS_EXPOSURE_PCT;

      maximum_net_exposure_percent =
         FTS_DEFAULT_PORTFOLIO_MAX_NET_EXPOSURE_PCT;

      maximum_symbol_exposure_percent =
         FTS_DEFAULT_PORTFOLIO_MAX_SYMBOL_EXPOSURE_PCT;

      maximum_direction_exposure_percent =
         FTS_DEFAULT_PORTFOLIO_MAX_DIRECTION_EXPOSURE_PCT;

      maximum_margin_usage_percent =
         FTS_DEFAULT_PORTFOLIO_MAX_MARGIN_USAGE_PCT;

      minimum_free_margin_level_percent =
         FTS_DEFAULT_PORTFOLIO_MIN_FREE_MARGIN_LEVEL_PCT;

      maximum_drawdown_percent =
         FTS_DEFAULT_PORTFOLIO_MAX_DRAWDOWN_PCT;

      maximum_concentration_percent =
         FTS_DEFAULT_PORTFOLIO_MAX_CONCENTRATION_PCT;

      refresh_interval_milliseconds =
         FTS_DEFAULT_PORTFOLIO_REFRESH_INTERVAL_MS;

      enforce_magic_match =
         true;

      include_manual_positions =
         false;

      include_pending_orders =
         false;

      include_closed_positions =
         false;

      include_recovered_positions =
         true;

      enforce_position_limit =
         true;

      enforce_symbol_position_limit =
         true;

      enforce_gross_exposure_limit =
         true;

      enforce_net_exposure_limit =
         true;

      enforce_symbol_exposure_limit =
         true;

      enforce_direction_exposure_limit =
         true;

      enforce_margin_limit =
         true;

      enforce_drawdown_limit =
         true;

      enforce_concentration_limit =
         true;

      fail_on_unmanaged_exposure =
         true;

      fail_on_reconciliation_required =
         true;

      publish_events =
         true;

      log_successes =
         true;

      log_warnings =
         true;

      log_limit_breaches =
         true;
     }

   bool Validate(
      string &error_message)
     {
      error_message =
         "";

      if(magic_number == 0)
        {
         error_message =
            "Portfolio magic number cannot be zero.";

         return(false);
        }

      if(maximum_positions < 1 ||
         maximum_positions >
            FTS_MAX_PORTFOLIO_POSITIONS)
        {
         error_message =
            StringFormat(
               "Portfolio maximum positions must be between 1 and %d.",
               FTS_MAX_PORTFOLIO_POSITIONS);

         return(false);
        }

      if(maximum_symbol_positions < 1 ||
         maximum_symbol_positions >
            maximum_positions)
        {
         error_message =
            "Maximum symbol positions must be positive and cannot exceed maximum portfolio positions.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_gross_exposure_percent) ||
         maximum_gross_exposure_percent <= 0.0 ||
         maximum_gross_exposure_percent > 10000.0)
        {
         error_message =
            "Maximum gross exposure percentage is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_net_exposure_percent) ||
         maximum_net_exposure_percent < 0.0 ||
         maximum_net_exposure_percent >
            maximum_gross_exposure_percent)
        {
         error_message =
            "Maximum net exposure must be non-negative and cannot exceed maximum gross exposure.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_symbol_exposure_percent) ||
         maximum_symbol_exposure_percent <= 0.0 ||
         maximum_symbol_exposure_percent >
            maximum_gross_exposure_percent)
        {
         error_message =
            "Maximum symbol exposure percentage is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_direction_exposure_percent) ||
         maximum_direction_exposure_percent <= 0.0 ||
         maximum_direction_exposure_percent >
            maximum_gross_exposure_percent)
        {
         error_message =
            "Maximum direction exposure percentage is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_margin_usage_percent) ||
         maximum_margin_usage_percent <= 0.0 ||
         maximum_margin_usage_percent > 100.0)
        {
         error_message =
            "Maximum margin usage percentage must be within (0,100].";

         return(false);
        }

      if(!MathIsValidNumber(
            minimum_free_margin_level_percent) ||
         minimum_free_margin_level_percent <= 0.0)
        {
         error_message =
            "Minimum free-margin level percentage must be positive.";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_drawdown_percent) ||
         maximum_drawdown_percent <= 0.0 ||
         maximum_drawdown_percent > 100.0)
        {
         error_message =
            "Maximum drawdown percentage must be within (0,100].";

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_concentration_percent) ||
         maximum_concentration_percent <= 0.0 ||
         maximum_concentration_percent > 100.0)
        {
         error_message =
            "Maximum concentration percentage must be within (0,100].";

         return(false);
        }

      if(refresh_interval_milliseconds == 0 ||
         refresh_interval_milliseconds > 60000)
        {
         error_message =
            "Portfolio refresh interval must be within 1 and 60000 milliseconds.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Phase 21 Part 1C - Canonical Portfolio Data Contracts            |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Canonical portfolio-position record.                             |
//+------------------------------------------------------------------+
struct SFTSPortfolioPosition
  {
   ulong portfolio_position_id;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong execution_record_id;
   ulong position_ticket;

   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_POSITION_DIRECTION direction;
   ENUM_FTS_PORTFOLIO_POSITION_STATE state;
   ENUM_FTS_PORTFOLIO_DATA_SOURCE source;

   long magic_number;

   double initial_volume;
   double current_volume;
   double closed_volume;

   double entry_price;
   double current_price;
   double stop_loss;
   double take_profit;

   double contract_size;
   double tick_size;
   double tick_value;

   double notional_exposure;
   double signed_notional_exposure;
   double margin_used;

   double floating_profit;
   double realized_profit;
   double swap;
   double commission;
   double net_profit;

   datetime registration_time;
   datetime open_time;
   datetime latest_update_time;
   datetime close_time;

   bool broker_position_present;
   bool managed;
   bool recovered;
   bool active;
   bool closed;
   bool reconciliation_required;
   bool valid;

   string summary;
   string error_message;

   void Reset()
     {
      portfolio_position_id =
         0;

      managed_position_id =
         0;

      lifecycle_id =
         0;

      execution_record_id =
         0;

      position_ticket =
         0;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      direction =
         FTS_POSITION_DIRECTION_NONE;

      state =
         FTS_PORTFOLIO_POSITION_NONE;

      source =
         FTS_PORTFOLIO_DATA_NONE;

      magic_number =
         0;

      initial_volume =
         0.0;

      current_volume =
         0.0;

      closed_volume =
         0.0;

      entry_price =
         0.0;

      current_price =
         0.0;

      stop_loss =
         0.0;

      take_profit =
         0.0;

      contract_size =
         0.0;

      tick_size =
         0.0;

      tick_value =
         0.0;

      notional_exposure =
         0.0;

      signed_notional_exposure =
         0.0;

      margin_used =
         0.0;

      floating_profit =
         0.0;

      realized_profit =
         0.0;

      swap =
         0.0;

      commission =
         0.0;

      net_profit =
         0.0;

      registration_time =
         0;

      open_time =
         0;

      latest_update_time =
         0;

      close_time =
         0;

      broker_position_present =
         false;

      managed =
         false;

      recovered =
         false;

      active =
         false;

      closed =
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
//| Portfolio account state.                                         |
//+------------------------------------------------------------------+
struct SFTSPortfolioAccountState
  {
   long login;
   string currency;
   string server;

   double balance;
   double equity;
   double credit;

   double profit;
   double margin;
   double free_margin;
   double margin_level_percent;

   double peak_balance;
   double peak_equity;

   double balance_drawdown;
   double balance_drawdown_percent;
   double equity_drawdown;
   double equity_drawdown_percent;

   datetime capture_time;

   bool connected;
   bool trade_allowed;
   bool account_values_valid;
   bool valid;

   string error_message;

   void Reset()
     {
      login =
         0;

      currency =
         "";

      server =
         "";

      balance =
         0.0;

      equity =
         0.0;

      credit =
         0.0;

      profit =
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

      balance_drawdown =
         0.0;

      balance_drawdown_percent =
         0.0;

      equity_drawdown =
         0.0;

      equity_drawdown_percent =
         0.0;

      capture_time =
         0;

      connected =
         false;

      trade_allowed =
         false;

      account_values_valid =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Symbol-level exposure record.                                    |
//+------------------------------------------------------------------+
struct SFTSPortfolioSymbolExposure
  {
   int index;

   string symbol;

   int total_positions;
   int buy_positions;
   int sell_positions;

   double buy_volume;
   double sell_volume;
   double gross_volume;
   double net_volume;

   double buy_notional;
   double sell_notional;
   double gross_notional;
   double net_notional;

   double floating_profit;
   double realized_profit;
   double margin_used;

   double exposure_percent;
   double concentration_percent;

   ENUM_FTS_PORTFOLIO_EXPOSURE_CLASS exposure_class;
   ENUM_FTS_PORTFOLIO_CONCENTRATION_CLASS concentration_class;

   datetime latest_update_time;

   bool active;
   bool limit_breached;
   bool valid;

   string error_message;

   void Reset()
     {
      index =
         -1;

      symbol =
         "";

      total_positions =
         0;

      buy_positions =
         0;

      sell_positions =
         0;

      buy_volume =
         0.0;

      sell_volume =
         0.0;

      gross_volume =
         0.0;

      net_volume =
         0.0;

      buy_notional =
         0.0;

      sell_notional =
         0.0;

      gross_notional =
         0.0;

      net_notional =
         0.0;

      floating_profit =
         0.0;

      realized_profit =
         0.0;

      margin_used =
         0.0;

      exposure_percent =
         0.0;

      concentration_percent =
         0.0;

      exposure_class =
         FTS_PORTFOLIO_EXPOSURE_NONE;

      concentration_class =
         FTS_PORTFOLIO_CONCENTRATION_NONE;

      latest_update_time =
         0;

      active =
         false;

      limit_breached =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Direction-level exposure record.                                 |
//+------------------------------------------------------------------+
struct SFTSPortfolioDirectionExposure
  {
   ENUM_FTS_POSITION_DIRECTION direction;

   int position_count;

   double volume;
   double notional_exposure;
   double margin_used;
   double floating_profit;
   double realized_profit;

   double exposure_percent;

   ENUM_FTS_PORTFOLIO_EXPOSURE_CLASS exposure_class;

   datetime latest_update_time;

   bool active;
   bool limit_breached;
   bool valid;

   string error_message;

   void Reset()
     {
      direction =
         FTS_POSITION_DIRECTION_NONE;

      position_count =
         0;

      volume =
         0.0;

      notional_exposure =
         0.0;

      margin_used =
         0.0;

      floating_profit =
         0.0;

      realized_profit =
         0.0;

      exposure_percent =
         0.0;

      exposure_class =
         FTS_PORTFOLIO_EXPOSURE_NONE;

      latest_update_time =
         0;

      active =
         false;

      limit_breached =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Aggregate portfolio exposure.                                    |
//+------------------------------------------------------------------+
struct SFTSPortfolioExposureState
  {
   int total_positions;
   int active_positions;
   int closed_positions;
   int symbol_count;

   double buy_volume;
   double sell_volume;
   double gross_volume;
   double net_volume;

   double buy_notional;
   double sell_notional;
   double gross_notional;
   double net_notional;

   double gross_exposure_percent;
   double net_exposure_percent;

   double largest_symbol_exposure_percent;
   string largest_symbol;

   double total_margin_used;
   double total_floating_profit;
   double total_realized_profit;
   double total_swap;
   double total_commission;
   double total_net_profit;

   ENUM_FTS_PORTFOLIO_EXPOSURE_CLASS gross_exposure_class;
   ENUM_FTS_PORTFOLIO_EXPOSURE_CLASS net_exposure_class;
   ENUM_FTS_PORTFOLIO_CONCENTRATION_CLASS concentration_class;

   datetime calculation_time;

   bool position_limit_breached;
   bool gross_limit_breached;
   bool net_limit_breached;
   bool symbol_limit_breached;
   bool direction_limit_breached;
   bool concentration_limit_breached;
   bool reconciliation_required;
   bool valid;

   string error_message;

   void Reset()
     {
      total_positions =
         0;

      active_positions =
         0;

      closed_positions =
         0;

      symbol_count =
         0;

      buy_volume =
         0.0;

      sell_volume =
         0.0;

      gross_volume =
         0.0;

      net_volume =
         0.0;

      buy_notional =
         0.0;

      sell_notional =
         0.0;

      gross_notional =
         0.0;

      net_notional =
         0.0;

      gross_exposure_percent =
         0.0;

      net_exposure_percent =
         0.0;

      largest_symbol_exposure_percent =
         0.0;

      largest_symbol =
         "";

      total_margin_used =
         0.0;

      total_floating_profit =
         0.0;

      total_realized_profit =
         0.0;

      total_swap =
         0.0;

      total_commission =
         0.0;

      total_net_profit =
         0.0;

      gross_exposure_class =
         FTS_PORTFOLIO_EXPOSURE_NONE;

      net_exposure_class =
         FTS_PORTFOLIO_EXPOSURE_NONE;

      concentration_class =
         FTS_PORTFOLIO_CONCENTRATION_NONE;

      calculation_time =
         0;

      position_limit_breached =
         false;

      gross_limit_breached =
         false;

      net_limit_breached =
         false;

      symbol_limit_breached =
         false;

      direction_limit_breached =
         false;

      concentration_limit_breached =
         false;

      reconciliation_required =
         false;

      valid =
         false;

      error_message =
         "";
     }

   bool HasLimitBreach()
     {
      return(
         position_limit_breached ||
         gross_limit_breached ||
         net_limit_breached ||
         symbol_limit_breached ||
         direction_limit_breached ||
         concentration_limit_breached);
     }
  };

//+------------------------------------------------------------------+
//| Portfolio margin state.                                          |
//+------------------------------------------------------------------+
struct SFTSPortfolioMarginState
  {
   double account_equity;
   double account_margin;
   double account_free_margin;
   double account_margin_level_percent;

   double portfolio_margin;
   double margin_usage_percent;
   double free_margin_percent;

   ENUM_FTS_PORTFOLIO_MARGIN_CLASS margin_class;

   datetime calculation_time;

   bool margin_limit_breached;
   bool free_margin_limit_breached;
   bool valid;

   string error_message;

   void Reset()
     {
      account_equity =
         0.0;

      account_margin =
         0.0;

      account_free_margin =
         0.0;

      account_margin_level_percent =
         0.0;

      portfolio_margin =
         0.0;

      margin_usage_percent =
         0.0;

      free_margin_percent =
         0.0;

      margin_class =
         FTS_PORTFOLIO_MARGIN_UNKNOWN;

      calculation_time =
         0;

      margin_limit_breached =
         false;

      free_margin_limit_breached =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Portfolio limit evaluation record.                               |
//+------------------------------------------------------------------+
struct SFTSPortfolioLimitEvaluation
  {
   ulong evaluation_id;

   ENUM_FTS_PORTFOLIO_LIMIT_TYPE limit_type;
   ENUM_FTS_PORTFOLIO_LIMIT_RESULT result;

   string symbol;
   ENUM_FTS_POSITION_DIRECTION direction;

   double observed_value;
   double warning_value;
   double limit_value;

   datetime evaluation_time;

   bool breached;
   bool veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      evaluation_id =
         0;

      limit_type =
         FTS_PORTFOLIO_LIMIT_NONE;

      result =
         FTS_PORTFOLIO_LIMIT_RESULT_NONE;

      symbol =
         "";

      direction =
         FTS_POSITION_DIRECTION_NONE;

      observed_value =
         0.0;

      warning_value =
         0.0;

      limit_value =
         0.0;

      evaluation_time =
         0;

      breached =
         false;

      veto =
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
//| Portfolio operational statistics.                               |
//+------------------------------------------------------------------+
struct SFTSPortfolioStatistics
  {
   ulong initialization_attempts;
   ulong successful_initializations;
   ulong failed_initializations;

   ulong registration_attempts;
   ulong successful_registrations;
   ulong rejected_registrations;

   ulong update_attempts;
   ulong successful_updates;
   ulong rejected_updates;

   ulong removal_attempts;
   ulong successful_removals;
   ulong rejected_removals;

   ulong refresh_attempts;
   ulong successful_refreshes;
   ulong failed_refreshes;

   ulong reconciliation_requests;
   ulong limit_warnings;
   ulong limit_breaches;
   ulong vetoes;
   ulong unmanaged_exposure_events;
   ulong internal_failures;

   ulong active_position_peak;
   ulong symbol_count_peak;

   double peak_gross_exposure_percent;
   double peak_net_exposure_percent;
   double peak_margin_usage_percent;
   double maximum_equity_drawdown_percent;

   ulong cumulative_refresh_microseconds;
   ulong maximum_refresh_microseconds;

   datetime initialization_time;
   datetime latest_registration_time;
   datetime latest_update_time;
   datetime latest_refresh_time;
   datetime latest_limit_breach_time;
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

      registration_attempts =
         0;

      successful_registrations =
         0;

      rejected_registrations =
         0;

      update_attempts =
         0;

      successful_updates =
         0;

      rejected_updates =
         0;

      removal_attempts =
         0;

      successful_removals =
         0;

      rejected_removals =
         0;

      refresh_attempts =
         0;

      successful_refreshes =
         0;

      failed_refreshes =
         0;

      reconciliation_requests =
         0;

      limit_warnings =
         0;

      limit_breaches =
         0;

      vetoes =
         0;

      unmanaged_exposure_events =
         0;

      internal_failures =
         0;

      active_position_peak =
         0;

      symbol_count_peak =
         0;

      peak_gross_exposure_percent =
         0.0;

      peak_net_exposure_percent =
         0.0;

      peak_margin_usage_percent =
         0.0;

      maximum_equity_drawdown_percent =
         0.0;

      cumulative_refresh_microseconds =
         0;

      maximum_refresh_microseconds =
         0;

      initialization_time =
         0;

      latest_registration_time =
         0;

      latest_update_time =
         0;

      latest_refresh_time =
         0;

      latest_limit_breach_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }

   double AverageRefreshMicroseconds()
     {
      if(refresh_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_refresh_microseconds/
         (double)refresh_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Phase 21 Part 1D - Health, Snapshot and Validation               |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Portfolio health state.                                          |
//+------------------------------------------------------------------+
struct SFTSPortfolioHealth
  {
   ENUM_FTS_PORTFOLIO_HEALTH health;

   bool registry_healthy;
   bool account_state_healthy;
   bool exposure_healthy;
   bool margin_healthy;
   bool statistics_healthy;

   bool unmanaged_exposure_detected;
   bool reconciliation_required;
   bool limit_breached;
   bool capital_safety_veto;
   bool operational;
   bool valid;

   datetime evaluation_time;

   string message;
   string last_error;

   void Reset()
     {
      health =
         FTS_PORTFOLIO_HEALTH_UNKNOWN;

      registry_healthy =
         false;

      account_state_healthy =
         false;

      exposure_healthy =
         false;

      margin_healthy =
         false;

      statistics_healthy =
         false;

      unmanaged_exposure_detected =
         false;

      reconciliation_required =
         false;

      limit_breached =
         false;

      capital_safety_veto =
         false;

      operational =
         false;

      valid =
         false;

      evaluation_time =
         0;

      message =
         "";

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Public Portfolio Engine snapshot.                                |
//+------------------------------------------------------------------+
struct SFTSPortfolioSnapshot
  {
   ENUM_FTS_PORTFOLIO_ENGINE_STATE engine_state;
   ENUM_FTS_PORTFOLIO_HEALTH health;

   SFTSPortfolioAccountState account;
   SFTSPortfolioExposureState exposure;
   SFTSPortfolioMarginState margin;

   int registered_positions;
   int active_positions;
   int closed_positions;
   int symbol_count;

   double gross_exposure_percent;
   double net_exposure_percent;
   double margin_usage_percent;
   double equity_drawdown_percent;

   double floating_profit;
   double realized_profit;
   double net_profit;

   datetime initialization_time;
   datetime latest_refresh_time;
   datetime snapshot_time;

   bool configured;
   bool initialized;
   bool running;
   bool synchronized;
   bool limit_breached;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool operational;
   bool valid;

   string health_message;
   string last_error;

   void Reset()
     {
      engine_state =
         FTS_PORTFOLIO_ENGINE_UNINITIALIZED;

      health =
         FTS_PORTFOLIO_HEALTH_UNKNOWN;

      account.Reset();
      exposure.Reset();
      margin.Reset();

      registered_positions =
         0;

      active_positions =
         0;

      closed_positions =
         0;

      symbol_count =
         0;

      gross_exposure_percent =
         0.0;

      net_exposure_percent =
         0.0;

      margin_usage_percent =
         0.0;

      equity_drawdown_percent =
         0.0;

      floating_profit =
         0.0;

      realized_profit =
         0.0;

      net_profit =
         0.0;

      initialization_time =
         0;

      latest_refresh_time =
         0;

      snapshot_time =
         0;

      configured =
         false;

      initialized =
         false;

      running =
         false;

      synchronized =
         false;

      limit_breached =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         false;

      operational =
         false;

      valid =
         false;

      health_message =
         "";

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate canonical portfolio position.                           |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioPosition(
   SFTSPortfolioPosition &position,
   string                &error_message)
  {
   error_message =
      "";

   if(!position.valid)
     {
      error_message =
         "Portfolio position is not marked valid.";

      return(false);
     }

   if(position.portfolio_position_id == 0 ||
      position.position_ticket == 0 ||
      StringLen(position.symbol) == 0)
     {
      error_message =
         "Portfolio position identity is invalid.";

      return(false);
     }

   if(position.direction !=
         FTS_POSITION_DIRECTION_BUY &&
      position.direction !=
         FTS_POSITION_DIRECTION_SELL)
     {
      error_message =
         "Portfolio position direction is invalid.";

      return(false);
     }

   if(position.state <=
         FTS_PORTFOLIO_POSITION_NONE ||
      position.state >
         FTS_PORTFOLIO_POSITION_ARCHIVED)
     {
      error_message =
         "Portfolio position state is invalid.";

      return(false);
     }

   if(position.source <=
         FTS_PORTFOLIO_DATA_NONE ||
      position.source >
         FTS_PORTFOLIO_DATA_RECONCILIATION)
     {
      error_message =
         "Portfolio position source is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(position.initial_volume) ||
      !MathIsValidNumber(position.current_volume) ||
      !MathIsValidNumber(position.closed_volume) ||
      position.initial_volume <= 0.0 ||
      position.current_volume < 0.0 ||
      position.closed_volume < 0.0)
     {
      error_message =
         "Portfolio position volume values are invalid.";

      return(false);
     }

   if(position.current_volume+
      position.closed_volume >
      position.initial_volume+
      0.0001)
     {
      error_message =
         "Portfolio position volume accounting exceeds initial volume.";

      return(false);
     }

   if(!MathIsValidNumber(position.entry_price) ||
      !MathIsValidNumber(position.current_price) ||
      position.entry_price <= 0.0 ||
      position.current_price <= 0.0)
     {
      error_message =
         "Portfolio position prices are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(position.notional_exposure) ||
      !MathIsValidNumber(position.signed_notional_exposure) ||
      !MathIsValidNumber(position.margin_used) ||
      position.notional_exposure < 0.0 ||
      position.margin_used < 0.0)
     {
      error_message =
         "Portfolio position exposure values are invalid.";

      return(false);
     }

   if(position.active &&
      position.closed)
     {
      error_message =
         "Portfolio position cannot be active and closed simultaneously.";

      return(false);
     }

   if(position.closed &&
      position.current_volume >
         FTS_PORTFOLIO_NUMERIC_EPSILON)
     {
      error_message =
         "Closed portfolio position retains active volume.";

      return(false);
     }

   if(position.active &&
      !position.broker_position_present)
     {
      error_message =
         "Active portfolio position lacks broker confirmation.";

      return(false);
     }

   if(position.reconciliation_required &&
      position.state !=
         FTS_PORTFOLIO_POSITION_RECONCILIATION_REQUIRED)
     {
      error_message =
         "Portfolio position reconciliation flag and state are inconsistent.";

      return(false);
     }

   if(position.registration_time <= 0 ||
      position.latest_update_time <= 0)
     {
      error_message =
         "Portfolio position timestamps are invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate account state.                                          |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioAccountState(
   SFTSPortfolioAccountState &account,
   string                    &error_message)
  {
   error_message =
      "";

   if(!account.valid ||
      !account.account_values_valid)
     {
      error_message =
         "Portfolio account state is not valid.";

      return(false);
     }

   if(account.login <= 0 ||
      StringLen(account.currency) == 0)
     {
      error_message =
         "Portfolio account identity is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(account.balance) ||
      !MathIsValidNumber(account.equity) ||
      !MathIsValidNumber(account.margin) ||
      !MathIsValidNumber(account.free_margin) ||
      !MathIsValidNumber(account.margin_level_percent) ||
      account.balance < 0.0 ||
      account.equity < 0.0 ||
      account.margin < 0.0)
     {
      error_message =
         "Portfolio account monetary values are invalid.";

      return(false);
     }

   if(account.balance_drawdown < 0.0 ||
      account.balance_drawdown_percent < 0.0 ||
      account.equity_drawdown < 0.0 ||
      account.equity_drawdown_percent < 0.0)
     {
      error_message =
         "Portfolio account drawdown cannot be negative.";

      return(false);
     }

   if(account.capture_time <= 0)
     {
      error_message =
         "Portfolio account capture time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate symbol exposure.                                        |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioSymbolExposure(
   SFTSPortfolioSymbolExposure &exposure,
   string                      &error_message)
  {
   error_message =
      "";

   if(!exposure.valid)
     {
      error_message =
         "Portfolio symbol exposure is not marked valid.";

      return(false);
     }

   if(exposure.index < 0 ||
      StringLen(exposure.symbol) == 0)
     {
      error_message =
         "Portfolio symbol exposure identity is invalid.";

      return(false);
     }

   if(exposure.total_positions < 0 ||
      exposure.buy_positions < 0 ||
      exposure.sell_positions < 0 ||
      exposure.buy_positions+
      exposure.sell_positions !=
      exposure.total_positions)
     {
      error_message =
         "Portfolio symbol position counts are inconsistent.";

      return(false);
     }

   if(exposure.buy_volume < 0.0 ||
      exposure.sell_volume < 0.0 ||
      exposure.gross_volume < 0.0 ||
      exposure.exposure_percent < 0.0 ||
      exposure.concentration_percent < 0.0)
     {
      error_message =
         "Portfolio symbol exposure values are invalid.";

      return(false);
     }

   if(MathAbs(
         exposure.gross_volume-
         (exposure.buy_volume+
          exposure.sell_volume)) >
      0.0001)
     {
      error_message =
         "Portfolio symbol gross volume is inconsistent.";

      return(false);
     }

   if(exposure.latest_update_time <= 0)
     {
      error_message =
         "Portfolio symbol exposure update time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate direction exposure.                                     |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioDirectionExposure(
   SFTSPortfolioDirectionExposure &exposure,
   string                         &error_message)
  {
   error_message =
      "";

   if(!exposure.valid)
     {
      error_message =
         "Portfolio direction exposure is not marked valid.";

      return(false);
     }

   if(exposure.direction !=
         FTS_POSITION_DIRECTION_BUY &&
      exposure.direction !=
         FTS_POSITION_DIRECTION_SELL)
     {
      error_message =
         "Portfolio direction exposure direction is invalid.";

      return(false);
     }

   if(exposure.position_count < 0 ||
      exposure.volume < 0.0 ||
      exposure.notional_exposure < 0.0 ||
      exposure.margin_used < 0.0 ||
      exposure.exposure_percent < 0.0)
     {
      error_message =
         "Portfolio direction exposure values are invalid.";

      return(false);
     }

   if(exposure.latest_update_time <= 0)
     {
      error_message =
         "Portfolio direction exposure update time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate aggregate exposure state.                               |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioExposureState(
   SFTSPortfolioExposureState &exposure,
   string                     &error_message)
  {
   error_message =
      "";

   if(!exposure.valid)
     {
      error_message =
         "Portfolio exposure state is not marked valid.";

      return(false);
     }

   if(exposure.total_positions < 0 ||
      exposure.active_positions < 0 ||
      exposure.closed_positions < 0 ||
      exposure.symbol_count < 0 ||
      exposure.active_positions+
      exposure.closed_positions >
      exposure.total_positions)
     {
      error_message =
         "Portfolio exposure counts are inconsistent.";

      return(false);
     }

   if(exposure.buy_volume < 0.0 ||
      exposure.sell_volume < 0.0 ||
      exposure.gross_volume < 0.0 ||
      exposure.buy_notional < 0.0 ||
      exposure.sell_notional < 0.0 ||
      exposure.gross_notional < 0.0 ||
      exposure.gross_exposure_percent < 0.0 ||
      exposure.net_exposure_percent < 0.0)
     {
      error_message =
         "Portfolio aggregate exposure values are invalid.";

      return(false);
     }

   if(MathAbs(
         exposure.gross_volume-
         (exposure.buy_volume+
          exposure.sell_volume)) >
      0.0001)
     {
      error_message =
         "Portfolio gross volume is inconsistent.";

      return(false);
     }

   if(MathAbs(
         exposure.gross_notional-
         (exposure.buy_notional+
          exposure.sell_notional)) >
      0.01)
     {
      error_message =
         "Portfolio gross notional exposure is inconsistent.";

      return(false);
     }

   if(exposure.calculation_time <= 0)
     {
      error_message =
         "Portfolio exposure calculation time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate margin state.                                           |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioMarginState(
   SFTSPortfolioMarginState &margin,
   string                   &error_message)
  {
   error_message =
      "";

   if(!margin.valid)
     {
      error_message =
         "Portfolio margin state is not marked valid.";

      return(false);
     }

   if(!MathIsValidNumber(margin.account_equity) ||
      !MathIsValidNumber(margin.account_margin) ||
      !MathIsValidNumber(margin.account_free_margin) ||
      !MathIsValidNumber(margin.account_margin_level_percent) ||
      !MathIsValidNumber(margin.portfolio_margin) ||
      !MathIsValidNumber(margin.margin_usage_percent) ||
      !MathIsValidNumber(margin.free_margin_percent))
     {
      error_message =
         "Portfolio margin state contains invalid numeric values.";

      return(false);
     }

   if(margin.account_equity < 0.0 ||
      margin.account_margin < 0.0 ||
      margin.portfolio_margin < 0.0 ||
      margin.margin_usage_percent < 0.0)
     {
      error_message =
         "Portfolio margin values cannot be negative.";

      return(false);
     }

   if(margin.calculation_time <= 0)
     {
      error_message =
         "Portfolio margin calculation time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate limit evaluation.                                       |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioLimitEvaluation(
   SFTSPortfolioLimitEvaluation &evaluation,
   string                       &error_message)
  {
   error_message =
      "";

   if(!evaluation.valid)
     {
      error_message =
         "Portfolio limit evaluation is not marked valid.";

      return(false);
     }

   if(evaluation.evaluation_id == 0 ||
      evaluation.limit_type <=
         FTS_PORTFOLIO_LIMIT_NONE ||
      evaluation.limit_type >
         FTS_PORTFOLIO_LIMIT_RECONCILIATION ||
      evaluation.result <=
         FTS_PORTFOLIO_LIMIT_RESULT_NONE ||
      evaluation.result >
         FTS_PORTFOLIO_LIMIT_RESULT_VETO)
     {
      error_message =
         "Portfolio limit evaluation identity is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(evaluation.observed_value) ||
      !MathIsValidNumber(evaluation.warning_value) ||
      !MathIsValidNumber(evaluation.limit_value))
     {
      error_message =
         "Portfolio limit evaluation numeric values are invalid.";

      return(false);
     }

   if(evaluation.evaluation_time <= 0)
     {
      error_message =
         "Portfolio limit evaluation time is invalid.";

      return(false);
     }

   if(evaluation.veto &&
      evaluation.result !=
         FTS_PORTFOLIO_LIMIT_RESULT_VETO)
     {
      error_message =
         "Portfolio veto flag and evaluation result are inconsistent.";

      return(false);
     }

   if(evaluation.breached &&
      evaluation.result !=
         FTS_PORTFOLIO_LIMIT_RESULT_BREACHED &&
      evaluation.result !=
         FTS_PORTFOLIO_LIMIT_RESULT_VETO)
     {
      error_message =
         "Portfolio breach flag and evaluation result are inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Portfolio statistics.                                   |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioStatistics(
   SFTSPortfolioStatistics &statistics,
   string                  &error_message)
  {
   error_message =
      "";

   if(statistics.successful_initializations+
      statistics.failed_initializations >
      statistics.initialization_attempts)
     {
      error_message =
         "Portfolio initialization outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_registrations+
      statistics.rejected_registrations >
      statistics.registration_attempts)
     {
      error_message =
         "Portfolio registration outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_updates+
      statistics.rejected_updates >
      statistics.update_attempts)
     {
      error_message =
         "Portfolio update outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_removals+
      statistics.rejected_removals >
      statistics.removal_attempts)
     {
      error_message =
         "Portfolio removal outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_refreshes+
      statistics.failed_refreshes >
      statistics.refresh_attempts)
     {
      error_message =
         "Portfolio refresh outcomes exceed attempts.";

      return(false);
     }

   if(statistics.peak_gross_exposure_percent < 0.0 ||
      statistics.peak_net_exposure_percent < 0.0 ||
      statistics.peak_margin_usage_percent < 0.0 ||
      statistics.maximum_equity_drawdown_percent < 0.0)
     {
      error_message =
         "Portfolio peak statistics cannot be negative.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Portfolio health.                                       |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioHealth(
   SFTSPortfolioHealth &health,
   string              &error_message)
  {
   error_message =
      "";

   if(!health.valid)
     {
      error_message =
         "Portfolio health is not marked valid.";

      return(false);
     }

   if(health.health <=
         FTS_PORTFOLIO_HEALTH_UNKNOWN ||
      health.health >
         FTS_PORTFOLIO_HEALTH_SHUTDOWN)
     {
      error_message =
         "Portfolio health classification is invalid.";

      return(false);
     }

   if(health.evaluation_time <= 0)
     {
      error_message =
         "Portfolio health evaluation time is invalid.";

      return(false);
     }

   if(health.operational)
     {
      const bool operational_health_class =
         health.health ==
            FTS_PORTFOLIO_HEALTH_HEALTHY ||
         health.health ==
            FTS_PORTFOLIO_HEALTH_WARNING;

      if(!operational_health_class)
        {
         error_message =
            "Operational Portfolio health must be HEALTHY or WARNING.";

         return(false);
        }

      if(!health.registry_healthy ||
         !health.account_state_healthy ||
         !health.exposure_healthy ||
         !health.margin_healthy ||
         !health.statistics_healthy)
        {
         error_message =
            "Operational Portfolio health contains an unhealthy component.";

         return(false);
        }

      if(health.unmanaged_exposure_detected ||
         health.reconciliation_required ||
         health.limit_breached ||
         health.capital_safety_veto)
        {
         error_message =
            "Operational Portfolio health contains a safety-blocking condition.";

         return(false);
        }
     }

   if(health.health ==
         FTS_PORTFOLIO_HEALTH_HEALTHY &&
      (!health.registry_healthy ||
       !health.account_state_healthy ||
       !health.exposure_healthy ||
       !health.margin_healthy ||
       !health.statistics_healthy))
     {
      error_message =
         "HEALTHY Portfolio classification contains an unhealthy component.";

      return(false);
     }

   if(health.health ==
         FTS_PORTFOLIO_HEALTH_LIMIT_BREACH &&
      !health.limit_breached)
     {
      error_message =
         "Portfolio LIMIT_BREACH classification lacks a limit breach.";

      return(false);
     }

   if(health.health ==
         FTS_PORTFOLIO_HEALTH_RECONCILIATION_REQUIRED &&
      !health.reconciliation_required)
     {
      error_message =
         "Portfolio reconciliation classification lacks reconciliation state.";

      return(false);
     }

   if(health.health ==
         FTS_PORTFOLIO_HEALTH_FAILED &&
      health.operational)
     {
      error_message =
         "FAILED Portfolio health cannot be operational.";

      return(false);
     }

   if(health.health ==
         FTS_PORTFOLIO_HEALTH_SHUTDOWN &&
      health.operational)
     {
      error_message =
         "SHUTDOWN Portfolio health cannot be operational.";

      return(false);
     }

   if((health.unmanaged_exposure_detected ||
       health.reconciliation_required ||
       health.limit_breached) &&
      !health.capital_safety_veto)
     {
      error_message =
         "Portfolio safety condition lacks capital-safety veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate public Portfolio snapshot.                              |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioSnapshot(
   SFTSPortfolioSnapshot &snapshot,
   string                &error_message)
  {
   error_message =
      "";

   if(!snapshot.valid)
     {
      error_message =
         "Portfolio snapshot is not marked valid.";

      return(false);
     }

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running Portfolio snapshot is not initialized.";

      return(false);
     }

   if(snapshot.registered_positions < 0 ||
      snapshot.active_positions < 0 ||
      snapshot.closed_positions < 0 ||
      snapshot.symbol_count < 0 ||
      snapshot.active_positions+
      snapshot.closed_positions >
      snapshot.registered_positions)
     {
      error_message =
         "Portfolio snapshot counts are inconsistent.";

      return(false);
     }

   if(snapshot.gross_exposure_percent < 0.0 ||
      snapshot.net_exposure_percent < 0.0 ||
      snapshot.margin_usage_percent < 0.0 ||
      snapshot.equity_drawdown_percent < 0.0)
     {
      error_message =
         "Portfolio snapshot risk percentages cannot be negative.";

      return(false);
     }

   if(snapshot.operational)
     {
      if(!snapshot.configured ||
         !snapshot.initialized ||
         !snapshot.running ||
         !snapshot.synchronized ||
         snapshot.health !=
            FTS_PORTFOLIO_HEALTH_HEALTHY ||
         snapshot.limit_breached ||
         snapshot.reconciliation_required ||
         snapshot.capital_safety_veto)
        {
         error_message =
            "Operational Portfolio snapshot is inconsistent.";

         return(false);
        }
     }

   if((snapshot.limit_breached ||
       snapshot.reconciliation_required) &&
      !snapshot.capital_safety_veto)
     {
      error_message =
         "Portfolio snapshot safety condition lacks capital-safety veto.";

      return(false);
     }

   if(snapshot.snapshot_time <= 0)
     {
      error_message =
         "Portfolio snapshot time is invalid.";

      return(false);
     }

   return(true);
  }
  
  //+------------------------------------------------------------------+
//| Phase 21 Part 2 - Canonical Portfolio Registry                   |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Portfolio Registry operation result.                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_REGISTRY_RESULT
  {
   FTS_PORTFOLIO_REGISTRY_RESULT_NONE = 0,
   FTS_PORTFOLIO_REGISTRY_RESULT_REGISTERED,
   FTS_PORTFOLIO_REGISTRY_RESULT_UPDATED,
   FTS_PORTFOLIO_REGISTRY_RESULT_CLOSED,
   FTS_PORTFOLIO_REGISTRY_RESULT_ARCHIVED,
   FTS_PORTFOLIO_REGISTRY_RESULT_RECONCILIATION_MARKED,
   FTS_PORTFOLIO_REGISTRY_RESULT_DUPLICATE,
   FTS_PORTFOLIO_REGISTRY_RESULT_NOT_FOUND,
   FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_POSITION,
   FTS_PORTFOLIO_REGISTRY_RESULT_IDENTITY_MISMATCH,
   FTS_PORTFOLIO_REGISTRY_RESULT_EXPOSURE_INCREASE,
   FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_STATE,
   FTS_PORTFOLIO_REGISTRY_RESULT_CAPACITY_REACHED,
   FTS_PORTFOLIO_REGISTRY_RESULT_ARCHIVED_IMMUTABLE,
   FTS_PORTFOLIO_REGISTRY_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Portfolio Registry operation result contract.                    |
//+------------------------------------------------------------------+
struct SFTSPortfolioRegistryOperationResult
  {
   ulong operation_id;
   ulong portfolio_position_id;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong position_ticket;

   ENUM_FTS_PORTFOLIO_REGISTRY_RESULT result;

   ENUM_FTS_PORTFOLIO_POSITION_STATE state_before;
   ENUM_FTS_PORTFOLIO_POSITION_STATE state_after;

   double volume_before;
   double volume_after;

   datetime operation_time;

   bool successful;
   bool duplicate;
   bool exposure_reducing;
   bool reconciliation_required;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      operation_id =
         0;

      portfolio_position_id =
         0;

      managed_position_id =
         0;

      lifecycle_id =
         0;

      position_ticket =
         0;

      result =
         FTS_PORTFOLIO_REGISTRY_RESULT_NONE;

      state_before =
         FTS_PORTFOLIO_POSITION_NONE;

      state_after =
         FTS_PORTFOLIO_POSITION_NONE;

      volume_before =
         0.0;

      volume_after =
         0.0;

      operation_time =
         0;

      successful =
         false;

      duplicate =
         false;

      exposure_reducing =
         false;

      reconciliation_required =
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
//| Portfolio Registry statistics.                                   |
//+------------------------------------------------------------------+
struct SFTSPortfolioRegistryStatistics
  {
   ulong registration_attempts;
   ulong successful_registrations;
   ulong rejected_registrations;

   ulong update_attempts;
   ulong successful_updates;
   ulong rejected_updates;

   ulong close_attempts;
   ulong successful_closures;
   ulong rejected_closures;

   ulong archive_attempts;
   ulong successful_archives;
   ulong rejected_archives;

   ulong reconciliation_mark_attempts;
   ulong successful_reconciliation_marks;
   ulong rejected_reconciliation_marks;

   ulong duplicate_portfolio_id_rejections;
   ulong duplicate_managed_id_rejections;
   ulong duplicate_lifecycle_id_rejections;
   ulong duplicate_execution_id_rejections;
   ulong duplicate_ticket_rejections;

   ulong invalid_position_rejections;
   ulong identity_mismatch_rejections;
   ulong exposure_increase_rejections;
   ulong invalid_state_rejections;
   ulong capacity_rejections;
   ulong archived_immutability_rejections;
   ulong internal_failures;

   ulong active_position_peak;
   ulong total_position_peak;
   ulong reconciliation_position_peak;

   datetime initialization_time;
   datetime latest_registration_time;
   datetime latest_update_time;
   datetime latest_close_time;
   datetime latest_archive_time;
   datetime latest_reconciliation_time;
   datetime latest_rejection_time;

   string last_error;

   void Reset()
     {
      registration_attempts =
         0;

      successful_registrations =
         0;

      rejected_registrations =
         0;

      update_attempts =
         0;

      successful_updates =
         0;

      rejected_updates =
         0;

      close_attempts =
         0;

      successful_closures =
         0;

      rejected_closures =
         0;

      archive_attempts =
         0;

      successful_archives =
         0;

      rejected_archives =
         0;

      reconciliation_mark_attempts =
         0;

      successful_reconciliation_marks =
         0;

      rejected_reconciliation_marks =
         0;

      duplicate_portfolio_id_rejections =
         0;

      duplicate_managed_id_rejections =
         0;

      duplicate_lifecycle_id_rejections =
         0;

      duplicate_execution_id_rejections =
         0;

      duplicate_ticket_rejections =
         0;

      invalid_position_rejections =
         0;

      identity_mismatch_rejections =
         0;

      exposure_increase_rejections =
         0;

      invalid_state_rejections =
         0;

      capacity_rejections =
         0;

      archived_immutability_rejections =
         0;

      internal_failures =
         0;

      active_position_peak =
         0;

      total_position_peak =
         0;

      reconciliation_position_peak =
         0;

      initialization_time =
         0;

      latest_registration_time =
         0;

      latest_update_time =
         0;

      latest_close_time =
         0;

      latest_archive_time =
         0;

      latest_reconciliation_time =
         0;

      latest_rejection_time =
         0;

      last_error =
         "";
     }

   double RegistrationSuccessRatePercent()
     {
      if(registration_attempts == 0)
         return(0.0);

      return(
         (double)successful_registrations/
         (double)registration_attempts*
         100.0);
     }

   double UpdateSuccessRatePercent()
     {
      if(update_attempts == 0)
         return(0.0);

      return(
         (double)successful_updates/
         (double)update_attempts*
         100.0);
     }
  };

//+------------------------------------------------------------------+
//| Public Portfolio Registry snapshot.                              |
//+------------------------------------------------------------------+
struct SFTSPortfolioRegistrySnapshot
  {
   int position_count;
   int active_count;
   int closed_count;
   int archived_count;
   int reconciliation_count;

   ulong next_portfolio_position_id;
   ulong next_operation_id;

   datetime initialization_time;
   datetime latest_mutation_time;
   datetime snapshot_time;

   bool initialized;
   bool capacity_available;
   bool identity_integrity_valid;
   bool state_integrity_valid;
   bool operational;
   bool valid;

   string last_error;

   void Reset()
     {
      position_count =
         0;

      active_count =
         0;

      closed_count =
         0;

      archived_count =
         0;

      reconciliation_count =
         0;

      next_portfolio_position_id =
         0;

      next_operation_id =
         0;

      initialization_time =
         0;

      latest_mutation_time =
         0;

      snapshot_time =
         0;

      initialized =
         false;

      capacity_available =
         false;

      identity_integrity_valid =
         false;

      state_integrity_valid =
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
//| Convert Portfolio Registry result to text.                       |
//+------------------------------------------------------------------+
string FTSPortfolioRegistryResultToString(
   const ENUM_FTS_PORTFOLIO_REGISTRY_RESULT result)
  {
   switch(result)
     {
      case FTS_PORTFOLIO_REGISTRY_RESULT_NONE:
         return("NONE");

      case FTS_PORTFOLIO_REGISTRY_RESULT_REGISTERED:
         return("REGISTERED");

      case FTS_PORTFOLIO_REGISTRY_RESULT_UPDATED:
         return("UPDATED");

      case FTS_PORTFOLIO_REGISTRY_RESULT_CLOSED:
         return("CLOSED");

      case FTS_PORTFOLIO_REGISTRY_RESULT_ARCHIVED:
         return("ARCHIVED");

      case FTS_PORTFOLIO_REGISTRY_RESULT_RECONCILIATION_MARKED:
         return("RECONCILIATION_MARKED");

      case FTS_PORTFOLIO_REGISTRY_RESULT_DUPLICATE:
         return("DUPLICATE");

      case FTS_PORTFOLIO_REGISTRY_RESULT_NOT_FOUND:
         return("NOT_FOUND");

      case FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_POSITION:
         return("INVALID_POSITION");

      case FTS_PORTFOLIO_REGISTRY_RESULT_IDENTITY_MISMATCH:
         return("IDENTITY_MISMATCH");

      case FTS_PORTFOLIO_REGISTRY_RESULT_EXPOSURE_INCREASE:
         return("EXPOSURE_INCREASE");

      case FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_STATE:
         return("INVALID_STATE");

      case FTS_PORTFOLIO_REGISTRY_RESULT_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_PORTFOLIO_REGISTRY_RESULT_ARCHIVED_IMMUTABLE:
         return("ARCHIVED_IMMUTABLE");

      case FTS_PORTFOLIO_REGISTRY_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Return whether Portfolio state is active.                        |
//+------------------------------------------------------------------+
bool FTSPortfolioPositionStateIsActive(
   const ENUM_FTS_PORTFOLIO_POSITION_STATE state)
  {
   return(
      state ==
         FTS_PORTFOLIO_POSITION_REGISTERED ||
      state ==
         FTS_PORTFOLIO_POSITION_ACTIVE ||
      state ==
         FTS_PORTFOLIO_POSITION_CLOSING);
  }

//+------------------------------------------------------------------+
//| Return whether Portfolio state is terminal.                      |
//+------------------------------------------------------------------+
bool FTSPortfolioPositionStateIsTerminal(
   const ENUM_FTS_PORTFOLIO_POSITION_STATE state)
  {
   return(
      state ==
         FTS_PORTFOLIO_POSITION_CLOSED ||
      state ==
         FTS_PORTFOLIO_POSITION_ARCHIVED);
  }

//+------------------------------------------------------------------+
//| Validate Portfolio-position state transition.                    |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioPositionTransition(
   const ENUM_FTS_PORTFOLIO_POSITION_STATE current_state,
   const ENUM_FTS_PORTFOLIO_POSITION_STATE requested_state,
   string                                 &error_message)
  {
   error_message =
      "";

   if(current_state <=
         FTS_PORTFOLIO_POSITION_NONE ||
      current_state >
         FTS_PORTFOLIO_POSITION_ARCHIVED ||
      requested_state <=
         FTS_PORTFOLIO_POSITION_NONE ||
      requested_state >
         FTS_PORTFOLIO_POSITION_ARCHIVED)
     {
      error_message =
         "Portfolio position transition contains invalid state.";

      return(false);
     }

   if(current_state ==
      requested_state)
      return(true);

   if(current_state ==
      FTS_PORTFOLIO_POSITION_ARCHIVED)
     {
      error_message =
         "Archived Portfolio position is immutable.";

      return(false);
     }

   if(current_state ==
      FTS_PORTFOLIO_POSITION_CLOSED)
     {
      if(requested_state ==
         FTS_PORTFOLIO_POSITION_ARCHIVED)
         return(true);

      error_message =
         "Closed Portfolio position can transition only to ARCHIVED.";

      return(false);
     }

   if(requested_state ==
      FTS_PORTFOLIO_POSITION_REGISTERED)
     {
      error_message =
         "Existing Portfolio position cannot return to REGISTERED state.";

      return(false);
     }

   if(requested_state ==
      FTS_PORTFOLIO_POSITION_ACTIVE)
     {
      if(current_state ==
            FTS_PORTFOLIO_POSITION_REGISTERED ||
         current_state ==
            FTS_PORTFOLIO_POSITION_RECONCILIATION_REQUIRED ||
         current_state ==
            FTS_PORTFOLIO_POSITION_ERROR)
         return(true);

      error_message =
         "Requested ACTIVE transition is not permitted.";

      return(false);
     }

   if(requested_state ==
      FTS_PORTFOLIO_POSITION_CLOSING)
     {
      if(current_state ==
            FTS_PORTFOLIO_POSITION_REGISTERED ||
         current_state ==
            FTS_PORTFOLIO_POSITION_ACTIVE)
         return(true);

      error_message =
         "Requested CLOSING transition is not permitted.";

      return(false);
     }

   if(requested_state ==
      FTS_PORTFOLIO_POSITION_CLOSED)
     {
      if(current_state !=
         FTS_PORTFOLIO_POSITION_ARCHIVED)
         return(true);
     }

   if(requested_state ==
      FTS_PORTFOLIO_POSITION_RECONCILIATION_REQUIRED)
     {
      if(current_state !=
            FTS_PORTFOLIO_POSITION_CLOSED &&
         current_state !=
            FTS_PORTFOLIO_POSITION_ARCHIVED)
         return(true);

      error_message =
         "Terminal Portfolio position cannot enter reconciliation.";

      return(false);
     }

   if(requested_state ==
      FTS_PORTFOLIO_POSITION_ERROR)
     {
      if(current_state !=
         FTS_PORTFOLIO_POSITION_ARCHIVED)
         return(true);
     }

   if(requested_state ==
      FTS_PORTFOLIO_POSITION_ARCHIVED)
     {
      error_message =
         "Only a closed Portfolio position can be archived.";

      return(false);
     }

   error_message =
      StringFormat(
         "Portfolio transition from %s to %s is not permitted.",
         FTSPortfolioPositionStateToString(
            current_state),
         FTSPortfolioPositionStateToString(
            requested_state));

   return(false);
  }

//+------------------------------------------------------------------+
//| Validate Portfolio Registry operation result.                    |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioRegistryOperationResult(
   SFTSPortfolioRegistryOperationResult &operation_result,
   string                               &error_message)
  {
   error_message =
      "";

   if(!operation_result.valid)
     {
      error_message =
         "Portfolio Registry operation result is not marked valid.";

      return(false);
     }

   if(operation_result.operation_id == 0 ||
      operation_result.operation_time <= 0)
     {
      error_message =
         "Portfolio Registry operation identity is invalid.";

      return(false);
     }

   if(operation_result.result <=
         FTS_PORTFOLIO_REGISTRY_RESULT_NONE ||
      operation_result.result >
         FTS_PORTFOLIO_REGISTRY_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Portfolio Registry operation classification is invalid.";

      return(false);
     }

   if(operation_result.successful)
     {
      if(operation_result.portfolio_position_id == 0 ||
         operation_result.managed_position_id == 0 ||
         operation_result.position_ticket == 0)
        {
         error_message =
            "Successful Portfolio Registry operation lacks position identity.";

         return(false);
        }

      const bool successful_result =
         operation_result.result ==
            FTS_PORTFOLIO_REGISTRY_RESULT_REGISTERED ||
         operation_result.result ==
            FTS_PORTFOLIO_REGISTRY_RESULT_UPDATED ||
         operation_result.result ==
            FTS_PORTFOLIO_REGISTRY_RESULT_CLOSED ||
         operation_result.result ==
            FTS_PORTFOLIO_REGISTRY_RESULT_ARCHIVED ||
         operation_result.result ==
            FTS_PORTFOLIO_REGISTRY_RESULT_RECONCILIATION_MARKED;

      if(!successful_result)
        {
         error_message =
            "Successful Portfolio Registry operation has failure classification.";

         return(false);
        }
     }

   if(operation_result.duplicate &&
      operation_result.result !=
         FTS_PORTFOLIO_REGISTRY_RESULT_DUPLICATE)
     {
      error_message =
         "Portfolio Registry duplicate flag is inconsistent.";

      return(false);
     }

   if(operation_result.volume_after >
      operation_result.volume_before+
      FTS_PORTFOLIO_NUMERIC_EPSILON &&
      operation_result.state_before !=
         FTS_PORTFOLIO_POSITION_NONE)
     {
      error_message =
         "Portfolio Registry result reports an exposure increase.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Portfolio Registry statistics.                          |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioRegistryStatistics(
   SFTSPortfolioRegistryStatistics &statistics,
   string                          &error_message)
  {
   error_message =
      "";

   if(statistics.successful_registrations+
      statistics.rejected_registrations >
      statistics.registration_attempts)
     {
      error_message =
         "Portfolio Registry registration outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_updates+
      statistics.rejected_updates >
      statistics.update_attempts)
     {
      error_message =
         "Portfolio Registry update outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_closures+
      statistics.rejected_closures >
      statistics.close_attempts)
     {
      error_message =
         "Portfolio Registry closure outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_archives+
      statistics.rejected_archives >
      statistics.archive_attempts)
     {
      error_message =
         "Portfolio Registry archive outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_reconciliation_marks+
      statistics.rejected_reconciliation_marks >
      statistics.reconciliation_mark_attempts)
     {
      error_message =
         "Portfolio Registry reconciliation outcomes exceed attempts.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Portfolio Registry snapshot.                            |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioRegistrySnapshot(
   SFTSPortfolioRegistrySnapshot &snapshot,
   string                        &error_message)
  {
   error_message =
      "";

   if(!snapshot.valid)
     {
      error_message =
         "Portfolio Registry snapshot is not marked valid.";

      return(false);
     }

   if(snapshot.position_count < 0 ||
      snapshot.active_count < 0 ||
      snapshot.closed_count < 0 ||
      snapshot.archived_count < 0 ||
      snapshot.reconciliation_count < 0)
     {
      error_message =
         "Portfolio Registry snapshot counts cannot be negative.";

      return(false);
     }

   if(snapshot.active_count+
      snapshot.closed_count+
      snapshot.archived_count >
      snapshot.position_count)
     {
      error_message =
         "Portfolio Registry snapshot state counts exceed position count.";

      return(false);
     }

   if(snapshot.reconciliation_count >
      snapshot.position_count)
     {
      error_message =
         "Portfolio Registry reconciliation count exceeds position count.";

      return(false);
     }

   if(snapshot.initialized)
     {
      if(snapshot.next_portfolio_position_id == 0 ||
         snapshot.next_operation_id == 0 ||
         snapshot.initialization_time <= 0)
        {
         error_message =
            "Initialized Portfolio Registry snapshot lacks runtime identity.";

         return(false);
        }
     }

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.identity_integrity_valid ||
       !snapshot.state_integrity_valid))
     {
      error_message =
         "Operational Portfolio Registry snapshot is inconsistent.";

      return(false);
     }

   if(snapshot.snapshot_time <= 0)
     {
      error_message =
         "Portfolio Registry snapshot time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Canonical Portfolio Registry.                                    |
//+------------------------------------------------------------------+
class CFTSPortfolioRegistry
  {
private:
   SFTSPortfolioPosition           m_positions[];
   SFTSPortfolioRegistryStatistics m_statistics;
   SFTSPortfolioConfig             m_config;

   ulong                           m_next_portfolio_position_id;
   ulong                           m_next_operation_id;

   datetime                        m_initialization_time;
   datetime                        m_latest_mutation_time;

   int                             m_position_count;

   bool                            m_initialized;

   //+------------------------------------------------------------------+
   //| Find array index by Portfolio-position ID.                      |
   //+------------------------------------------------------------------+
   int FindIndexByPortfolioPositionId(
      const ulong portfolio_position_id)
     {
      if(portfolio_position_id == 0)
         return(-1);

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid)
            continue;

         if(m_positions[i].portfolio_position_id ==
            portfolio_position_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find array index by managed-position ID.                        |
   //+------------------------------------------------------------------+
   int FindIndexByManagedPositionId(
      const ulong managed_position_id)
     {
      if(managed_position_id == 0)
         return(-1);

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid)
            continue;

         if(m_positions[i].managed_position_id ==
            managed_position_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find array index by lifecycle ID.                               |
   //+------------------------------------------------------------------+
   int FindIndexByLifecycleId(
      const ulong lifecycle_id)
     {
      if(lifecycle_id == 0)
         return(-1);

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid)
            continue;

         if(m_positions[i].lifecycle_id ==
            lifecycle_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find array index by execution-record ID.                        |
   //+------------------------------------------------------------------+
   int FindIndexByExecutionRecordId(
      const ulong execution_record_id)
     {
      if(execution_record_id == 0)
         return(-1);

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid)
            continue;

         if(m_positions[i].execution_record_id ==
            execution_record_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find array index by broker position ticket.                     |
   //+------------------------------------------------------------------+
   int FindIndexByPositionTicket(
      const ulong position_ticket)
     {
      if(position_ticket == 0)
         return(-1);

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid)
            continue;

         if(m_positions[i].position_ticket ==
            position_ticket)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Return next operation ID.                                       |
   //+------------------------------------------------------------------+
   bool AllocateOperationId(
      ulong  &operation_id,
      string &error_message)
     {
      operation_id =
         0;

      error_message =
         "";

      if(m_next_operation_id == 0)
        {
         error_message =
            "Portfolio Registry operation identifier overflow.";

         return(false);
        }

      operation_id =
         m_next_operation_id;

      m_next_operation_id++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether immutable identities match.                      |
   //+------------------------------------------------------------------+
   bool IdentityMatches(
      SFTSPortfolioPosition &canonical,
      SFTSPortfolioPosition &candidate)
     {
      return(
         canonical.portfolio_position_id ==
            candidate.portfolio_position_id &&
         canonical.managed_position_id ==
            candidate.managed_position_id &&
         canonical.lifecycle_id ==
            candidate.lifecycle_id &&
         canonical.execution_record_id ==
            candidate.execution_record_id &&
         canonical.position_ticket ==
            candidate.position_ticket &&
         canonical.symbol ==
            candidate.symbol &&
         canonical.magic_number ==
            candidate.magic_number &&
         canonical.direction ==
            candidate.direction);
     }

   //+------------------------------------------------------------------+
   //| Build operation result.                                         |
   //+------------------------------------------------------------------+
   void BuildOperationResult(
      const ulong                              operation_id,
      SFTSPortfolioPosition                   &position_before,
      SFTSPortfolioPosition                   &position_after,
      const ENUM_FTS_PORTFOLIO_REGISTRY_RESULT result_code,
      const bool                               successful,
      const bool                               duplicate,
      const string                             message,
      SFTSPortfolioRegistryOperationResult    &operation_result)
     {
      operation_result.Reset();

      operation_result.operation_id =
         operation_id;

      operation_result.portfolio_position_id =
         position_after.portfolio_position_id > 0 ?
         position_after.portfolio_position_id :
         position_before.portfolio_position_id;

      operation_result.managed_position_id =
         position_after.managed_position_id > 0 ?
         position_after.managed_position_id :
         position_before.managed_position_id;

      operation_result.lifecycle_id =
         position_after.lifecycle_id > 0 ?
         position_after.lifecycle_id :
         position_before.lifecycle_id;

      operation_result.position_ticket =
         position_after.position_ticket > 0 ?
         position_after.position_ticket :
         position_before.position_ticket;

      operation_result.result =
         result_code;

      operation_result.state_before =
         position_before.state;

      operation_result.state_after =
         position_after.state;

      operation_result.volume_before =
         position_before.current_volume;

      operation_result.volume_after =
         position_after.current_volume;

      operation_result.operation_time =
         FTSPortfolioSafeCurrentTime();

      operation_result.successful =
         successful;

      operation_result.duplicate =
         duplicate;

      operation_result.exposure_reducing =
         position_after.current_volume+
         FTS_PORTFOLIO_NUMERIC_EPSILON <
         position_before.current_volume;

      operation_result.reconciliation_required =
         position_after.reconciliation_required;

      operation_result.valid =
         true;

      operation_result.message =
         message;

      operation_result.error_message =
         successful ?
         "" :
         message;
     }

   //+------------------------------------------------------------------+
   //| Update Registry peak statistics.                               |
   //+------------------------------------------------------------------+
   void UpdatePeakStatistics()
     {
      const int total_count =
         PositionCount();

      const int active_count =
         ActiveCount();

      const int reconciliation_count =
         ReconciliationCount();

      if((ulong)total_count >
         m_statistics.total_position_peak)
        {
         m_statistics.total_position_peak =
            (ulong)total_count;
        }

      if((ulong)active_count >
         m_statistics.active_position_peak)
        {
         m_statistics.active_position_peak =
            (ulong)active_count;
        }

      if((ulong)reconciliation_count >
         m_statistics.reconciliation_position_peak)
        {
         m_statistics.reconciliation_position_peak =
            (ulong)reconciliation_count;
        }
     }

   //+------------------------------------------------------------------+
   //| Record registration rejection.                                 |
   //+------------------------------------------------------------------+
   bool RejectRegistration(
      const ENUM_FTS_PORTFOLIO_REGISTRY_RESULT result_code,
      const string                             message,
      SFTSPortfolioPosition                   &candidate,
      SFTSPortfolioRegistryOperationResult    &operation_result,
      string                                  &error_message)
     {
      ulong operation_id =
         0;

      string allocation_error =
         "";

      if(!AllocateOperationId(
            operation_id,
            allocation_error))
        {
         m_statistics.internal_failures++;

         error_message =
            allocation_error;

         return(false);
        }

      SFTSPortfolioPosition empty_position;
      empty_position.Reset();

      BuildOperationResult(
         operation_id,
         empty_position,
         candidate,
         result_code,
         false,
         result_code ==
            FTS_PORTFOLIO_REGISTRY_RESULT_DUPLICATE,
         message,
         operation_result);

      m_statistics.rejected_registrations++;

      m_statistics.latest_rejection_time =
         operation_result.operation_time;

      m_statistics.last_error =
         message;

      switch(result_code)
        {
         case FTS_PORTFOLIO_REGISTRY_RESULT_DUPLICATE:
            break;

         case FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_POSITION:
            m_statistics.invalid_position_rejections++;
            break;

         case FTS_PORTFOLIO_REGISTRY_RESULT_CAPACITY_REACHED:
            m_statistics.capacity_rejections++;
            break;

         default:
            m_statistics.internal_failures++;
            break;
        }

      error_message =
         message;

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Validate complete Registry integrity.                           |
   //+------------------------------------------------------------------+
   bool ValidateIntegrity(
      bool   &identity_integrity,
      bool   &state_integrity,
      string &error_message)
     {
      identity_integrity =
         true;

      state_integrity =
         true;

      error_message =
         "";

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         string position_error =
            "";

         if(!FTSValidatePortfolioPosition(
               m_positions[i],
               position_error))
           {
            state_integrity =
               false;

            error_message =
               StringFormat(
                  "Portfolio Registry position %d is invalid: %s",
                  i,
                  position_error);

            return(false);
           }

         for(int j = i+1;
             j < m_position_count;
             j++)
           {
            if(m_positions[i].portfolio_position_id ==
                  m_positions[j].portfolio_position_id ||
               m_positions[i].managed_position_id ==
                  m_positions[j].managed_position_id ||
               (m_positions[i].lifecycle_id > 0 &&
                m_positions[i].lifecycle_id ==
                   m_positions[j].lifecycle_id) ||
               (m_positions[i].execution_record_id > 0 &&
                m_positions[i].execution_record_id ==
                   m_positions[j].execution_record_id) ||
               m_positions[i].position_ticket ==
                  m_positions[j].position_ticket)
              {
               identity_integrity =
                  false;

               error_message =
                  "Portfolio Registry contains duplicate canonical identity.";

               return(false);
              }
           }
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPortfolioRegistry()
     {
      ArrayFree(
         m_positions);

      m_statistics.Reset();

      m_config.SetDefaults();

      m_next_portfolio_position_id =
         1;

      m_next_operation_id =
         1;

      m_initialization_time =
         0;

      m_latest_mutation_time =
         0;

      m_position_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize Registry.                                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSPortfolioConfig &configuration,
      string              &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Portfolio Registry is already initialized.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            StringFormat(
               "Portfolio Registry configuration is invalid: %s",
               configuration_error);

         return(false);
        }

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Portfolio Registry initialization time.";

         return(false);
        }

      ArrayFree(
         m_positions);

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_config =
         configuration;

      m_next_portfolio_position_id =
         1;

      m_next_operation_id =
         1;

      m_initialization_time =
         current_time;

      m_latest_mutation_time =
         current_time;

      m_position_count =
         0;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one Portfolio position.                               |
   //+------------------------------------------------------------------+
   bool RegisterPosition(
      SFTSPortfolioPosition                &candidate,
      SFTSPortfolioPosition                &registered_position,
      SFTSPortfolioRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      registered_position.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      m_statistics.registration_attempts++;

      string candidate_error =
         "";

      SFTSPortfolioPosition normalized_candidate =
         candidate;

      normalized_candidate.portfolio_position_id =
         m_next_portfolio_position_id;

      if(!FTSValidatePortfolioPosition(
            normalized_candidate,
            candidate_error))
        {
         return(
            RejectRegistration(
               FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_POSITION,
               StringFormat(
                  "Portfolio registration candidate is invalid: %s",
                  candidate_error),
               normalized_candidate,
               operation_result,
               error_message));
        }

      if(m_position_count >=
            FTS_MAX_PORTFOLIO_POSITIONS ||
         m_position_count >=
            m_config.maximum_positions)
        {
         return(
            RejectRegistration(
               FTS_PORTFOLIO_REGISTRY_RESULT_CAPACITY_REACHED,
               "Portfolio Registry reached configured position capacity.",
               normalized_candidate,
               operation_result,
               error_message));
        }

      if(normalized_candidate.magic_number !=
            (long)m_config.magic_number &&
         m_config.enforce_magic_match)
        {
         return(
            RejectRegistration(
               FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_POSITION,
               "Portfolio position magic number does not match Registry configuration.",
               normalized_candidate,
               operation_result,
               error_message));
        }

      if(FindIndexByPortfolioPositionId(
            normalized_candidate.portfolio_position_id) >= 0)
        {
         m_statistics.duplicate_portfolio_id_rejections++;

         return(
            RejectRegistration(
               FTS_PORTFOLIO_REGISTRY_RESULT_DUPLICATE,
               "Duplicate Portfolio-position ID was rejected.",
               normalized_candidate,
               operation_result,
               error_message));
        }

      if(FindIndexByManagedPositionId(
            normalized_candidate.managed_position_id) >= 0)
        {
         m_statistics.duplicate_managed_id_rejections++;

         return(
            RejectRegistration(
               FTS_PORTFOLIO_REGISTRY_RESULT_DUPLICATE,
               "Duplicate managed-position ID was rejected.",
               normalized_candidate,
               operation_result,
               error_message));
        }

      if(normalized_candidate.lifecycle_id > 0 &&
         FindIndexByLifecycleId(
            normalized_candidate.lifecycle_id) >= 0)
        {
         m_statistics.duplicate_lifecycle_id_rejections++;

         return(
            RejectRegistration(
               FTS_PORTFOLIO_REGISTRY_RESULT_DUPLICATE,
               "Duplicate lifecycle ID was rejected.",
               normalized_candidate,
               operation_result,
               error_message));
        }

      if(normalized_candidate.execution_record_id > 0 &&
         FindIndexByExecutionRecordId(
            normalized_candidate.execution_record_id) >= 0)
        {
         m_statistics.duplicate_execution_id_rejections++;

         return(
            RejectRegistration(
               FTS_PORTFOLIO_REGISTRY_RESULT_DUPLICATE,
               "Duplicate execution-record ID was rejected.",
               normalized_candidate,
               operation_result,
               error_message));
        }

      if(FindIndexByPositionTicket(
            normalized_candidate.position_ticket) >= 0)
        {
         m_statistics.duplicate_ticket_rejections++;

         return(
            RejectRegistration(
               FTS_PORTFOLIO_REGISTRY_RESULT_DUPLICATE,
               "Duplicate broker position ticket was rejected.",
               normalized_candidate,
               operation_result,
               error_message));
        }

      if(m_next_portfolio_position_id == 0)
        {
         return(
            RejectRegistration(
               FTS_PORTFOLIO_REGISTRY_RESULT_INTERNAL_ERROR,
               "Portfolio-position identifier overflow.",
               normalized_candidate,
               operation_result,
               error_message));
        }

      ulong operation_id =
         0;

      if(!AllocateOperationId(
            operation_id,
            error_message))
        {
         m_statistics.internal_failures++;
         m_statistics.rejected_registrations++;

         return(false);
        }

      const int new_size =
         m_position_count+
         1;

      if(ArrayResize(
            m_positions,
            new_size) !=
         new_size)
        {
         m_statistics.internal_failures++;
         m_statistics.rejected_registrations++;

         error_message =
            "Unable to expand Portfolio Registry storage.";

         return(false);
        }

      normalized_candidate.portfolio_position_id =
         m_next_portfolio_position_id;

      m_positions[m_position_count] =
         normalized_candidate;

      m_position_count =
         new_size;

      m_next_portfolio_position_id++;

      registered_position =
         normalized_candidate;

      SFTSPortfolioPosition empty_position;
      empty_position.Reset();

      BuildOperationResult(
         operation_id,
         empty_position,
         registered_position,
         FTS_PORTFOLIO_REGISTRY_RESULT_REGISTERED,
         true,
         false,
         StringFormat(
            "Portfolio position %I64u registered for ticket %I64u.",
            registered_position.portfolio_position_id,
            registered_position.position_ticket),
         operation_result);

      m_latest_mutation_time =
         operation_result.operation_time;

      m_statistics.successful_registrations++;

      m_statistics.latest_registration_time =
         operation_result.operation_time;

      m_statistics.last_error =
         "";

      UpdatePeakStatistics();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update one canonical Portfolio position.                       |
   //+------------------------------------------------------------------+
   bool UpdatePosition(
      SFTSPortfolioPosition                &candidate,
      SFTSPortfolioPosition                &updated_position,
      SFTSPortfolioRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      updated_position.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      m_statistics.update_attempts++;

      const int index =
         FindIndexByPortfolioPositionId(
            candidate.portfolio_position_id);

      if(index < 0)
        {
         m_statistics.rejected_updates++;
         m_statistics.latest_rejection_time =
            FTSPortfolioSafeCurrentTime();

         error_message =
            "Portfolio position was not found for update.";

         return(false);
        }

      SFTSPortfolioPosition canonical =
         m_positions[index];

      ulong operation_id =
         0;

      if(!AllocateOperationId(
            operation_id,
            error_message))
        {
         m_statistics.internal_failures++;
         m_statistics.rejected_updates++;

         return(false);
        }

      if(canonical.state ==
            FTS_PORTFOLIO_POSITION_ARCHIVED ||
         canonical.state ==
            FTS_PORTFOLIO_POSITION_CLOSED)
        {
         BuildOperationResult(
            operation_id,
            canonical,
            canonical,
            canonical.state ==
               FTS_PORTFOLIO_POSITION_ARCHIVED ?
            FTS_PORTFOLIO_REGISTRY_RESULT_ARCHIVED_IMMUTABLE :
            FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_STATE,
            false,
            false,
            "Terminal Portfolio position cannot be updated.",
            operation_result);

         m_statistics.rejected_updates++;

         if(canonical.state ==
            FTS_PORTFOLIO_POSITION_ARCHIVED)
           {
            m_statistics.archived_immutability_rejections++;
           }
         else
           {
            m_statistics.invalid_state_rejections++;
           }

         m_statistics.latest_rejection_time =
            operation_result.operation_time;

         m_statistics.last_error =
            operation_result.error_message;

         error_message =
            operation_result.error_message;

         return(false);
        }

      string candidate_error =
         "";

      if(!FTSValidatePortfolioPosition(
            candidate,
            candidate_error))
        {
         BuildOperationResult(
            operation_id,
            canonical,
            candidate,
            FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_POSITION,
            false,
            false,
            StringFormat(
               "Portfolio update candidate is invalid: %s",
               candidate_error),
            operation_result);

         m_statistics.rejected_updates++;
         m_statistics.invalid_position_rejections++;

         m_statistics.latest_rejection_time =
            operation_result.operation_time;

         m_statistics.last_error =
            operation_result.error_message;

         error_message =
            operation_result.error_message;

         return(false);
        }

      if(!IdentityMatches(
            canonical,
            candidate))
        {
         BuildOperationResult(
            operation_id,
            canonical,
            candidate,
            FTS_PORTFOLIO_REGISTRY_RESULT_IDENTITY_MISMATCH,
            false,
            false,
            "Portfolio update attempted to mutate immutable identity.",
            operation_result);

         m_statistics.rejected_updates++;
         m_statistics.identity_mismatch_rejections++;

         m_statistics.latest_rejection_time =
            operation_result.operation_time;

         m_statistics.last_error =
            operation_result.error_message;

         error_message =
            operation_result.error_message;

         return(false);
        }

      if(candidate.current_volume >
         canonical.current_volume+
         FTS_PORTFOLIO_NUMERIC_EPSILON)
        {
         BuildOperationResult(
            operation_id,
            canonical,
            candidate,
            FTS_PORTFOLIO_REGISTRY_RESULT_EXPOSURE_INCREASE,
            false,
            false,
            "Portfolio update detected an unexplained exposure increase.",
            operation_result);

         m_statistics.rejected_updates++;
         m_statistics.exposure_increase_rejections++;

         m_statistics.latest_rejection_time =
            operation_result.operation_time;

         m_statistics.last_error =
            operation_result.error_message;

         error_message =
            operation_result.error_message;

         return(false);
        }

      string transition_error =
         "";

      if(!FTSValidatePortfolioPositionTransition(
            canonical.state,
            candidate.state,
            transition_error))
        {
         BuildOperationResult(
            operation_id,
            canonical,
            candidate,
            FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_STATE,
            false,
            false,
            transition_error,
            operation_result);

         m_statistics.rejected_updates++;
         m_statistics.invalid_state_rejections++;

         m_statistics.latest_rejection_time =
            operation_result.operation_time;

         m_statistics.last_error =
            operation_result.error_message;

         error_message =
            operation_result.error_message;

         return(false);
        }

      m_positions[index] =
         candidate;

      updated_position =
         candidate;

      BuildOperationResult(
         operation_id,
         canonical,
         updated_position,
         FTS_PORTFOLIO_REGISTRY_RESULT_UPDATED,
         true,
         false,
         StringFormat(
            "Portfolio position %I64u updated.",
            updated_position.portfolio_position_id),
         operation_result);

      m_latest_mutation_time =
         operation_result.operation_time;

      m_statistics.successful_updates++;

      m_statistics.latest_update_time =
         operation_result.operation_time;

      m_statistics.last_error =
         "";

      UpdatePeakStatistics();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark one position reconciliation-required.                     |
   //+------------------------------------------------------------------+
   bool MarkReconciliationRequired(
      const ulong                            portfolio_position_id,
      const string                           reason,
      SFTSPortfolioPosition                 &updated_position,
      SFTSPortfolioRegistryOperationResult  &operation_result,
      string                                &error_message)
     {
      updated_position.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      m_statistics.reconciliation_mark_attempts++;

      const int index =
         FindIndexByPortfolioPositionId(
            portfolio_position_id);

      if(index < 0)
        {
         m_statistics.rejected_reconciliation_marks++;

         error_message =
            "Portfolio position was not found for reconciliation marking.";

         return(false);
        }

      SFTSPortfolioPosition canonical =
         m_positions[index];

      ulong operation_id =
         0;

      if(!AllocateOperationId(
            operation_id,
            error_message))
        {
         m_statistics.internal_failures++;
         m_statistics.rejected_reconciliation_marks++;

         return(false);
        }

      if(FTSPortfolioPositionStateIsTerminal(
            canonical.state))
        {
         BuildOperationResult(
            operation_id,
            canonical,
            canonical,
            FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_STATE,
            false,
            false,
            "Terminal Portfolio position cannot enter reconciliation.",
            operation_result);

         m_statistics.rejected_reconciliation_marks++;
         m_statistics.invalid_state_rejections++;

         error_message =
            operation_result.error_message;

         return(false);
        }

      SFTSPortfolioPosition candidate =
         canonical;

      candidate.state =
         FTS_PORTFOLIO_POSITION_RECONCILIATION_REQUIRED;

      candidate.reconciliation_required =
         true;

      candidate.active =
         false;

      candidate.latest_update_time =
         FTSPortfolioSafeCurrentTime();

      candidate.summary =
         StringFormat(
            "Portfolio position %I64u requires reconciliation: %s",
            candidate.portfolio_position_id,
            reason);

      string validation_error =
         "";

      if(!FTSValidatePortfolioPosition(
            candidate,
            validation_error))
        {
         BuildOperationResult(
            operation_id,
            canonical,
            candidate,
            FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_POSITION,
            false,
            false,
            StringFormat(
               "Reconciliation candidate validation failed: %s",
               validation_error),
            operation_result);

         m_statistics.rejected_reconciliation_marks++;
         m_statistics.invalid_position_rejections++;

         error_message =
            operation_result.error_message;

         return(false);
        }

      m_positions[index] =
         candidate;

      updated_position =
         candidate;

      BuildOperationResult(
         operation_id,
         canonical,
         updated_position,
         FTS_PORTFOLIO_REGISTRY_RESULT_RECONCILIATION_MARKED,
         true,
         false,
         candidate.summary,
         operation_result);

      m_statistics.successful_reconciliation_marks++;

      m_statistics.latest_reconciliation_time =
         operation_result.operation_time;

      m_statistics.last_error =
         "";

      m_latest_mutation_time =
         operation_result.operation_time;

      UpdatePeakStatistics();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark one Portfolio position closed.                            |
   //+------------------------------------------------------------------+
   bool MarkClosed(
      const ulong                            portfolio_position_id,
      const double                           close_price,
      const double                           realized_profit,
      const double                           swap,
      const double                           commission,
      const datetime                         close_time,
      SFTSPortfolioPosition                 &closed_position,
      SFTSPortfolioRegistryOperationResult  &operation_result,
      string                                &error_message)
     {
      closed_position.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      m_statistics.close_attempts++;

      const int index =
         FindIndexByPortfolioPositionId(
            portfolio_position_id);

      if(index < 0)
        {
         m_statistics.rejected_closures++;

         error_message =
            "Portfolio position was not found for closure.";

         return(false);
        }

      SFTSPortfolioPosition canonical =
         m_positions[index];

      ulong operation_id =
         0;

      if(!AllocateOperationId(
            operation_id,
            error_message))
        {
         m_statistics.internal_failures++;
         m_statistics.rejected_closures++;

         return(false);
        }

      if(FTSPortfolioPositionStateIsTerminal(
            canonical.state))
        {
         BuildOperationResult(
            operation_id,
            canonical,
            canonical,
            FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_STATE,
            false,
            false,
            "Portfolio position is already terminal.",
            operation_result);

         m_statistics.rejected_closures++;
         m_statistics.invalid_state_rejections++;

         error_message =
            operation_result.error_message;

         return(false);
        }

      if(!MathIsValidNumber(close_price) ||
         !MathIsValidNumber(realized_profit) ||
         !MathIsValidNumber(swap) ||
         !MathIsValidNumber(commission) ||
         close_price <= 0.0 ||
         close_time <= 0)
        {
         BuildOperationResult(
            operation_id,
            canonical,
            canonical,
            FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_POSITION,
            false,
            false,
            "Portfolio closure values are invalid.",
            operation_result);

         m_statistics.rejected_closures++;
         m_statistics.invalid_position_rejections++;

         error_message =
            operation_result.error_message;

         return(false);
        }

      SFTSPortfolioPosition candidate =
         canonical;

      candidate.state =
         FTS_PORTFOLIO_POSITION_CLOSED;

      candidate.current_volume =
         0.0;

      candidate.closed_volume =
         candidate.initial_volume;

      candidate.current_price =
         close_price;

      candidate.floating_profit =
         0.0;

      candidate.realized_profit =
         realized_profit;

      candidate.swap =
         swap;

      candidate.commission =
         commission;

      candidate.net_profit =
         realized_profit+
         swap+
         commission;

      candidate.close_time =
         close_time;

      candidate.latest_update_time =
         close_time;

      candidate.broker_position_present =
         false;

      candidate.active =
         false;

      candidate.closed =
         true;

      candidate.reconciliation_required =
         false;

      candidate.summary =
         StringFormat(
            "Portfolio position %I64u closed at %.10f with net result %.2f.",
            candidate.portfolio_position_id,
            close_price,
            candidate.net_profit);

      string validation_error =
         "";

      if(!FTSValidatePortfolioPosition(
            candidate,
            validation_error))
        {
         BuildOperationResult(
            operation_id,
            canonical,
            candidate,
            FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_POSITION,
            false,
            false,
            StringFormat(
               "Closed Portfolio position is invalid: %s",
               validation_error),
            operation_result);

         m_statistics.rejected_closures++;
         m_statistics.invalid_position_rejections++;

         error_message =
            operation_result.error_message;

         return(false);
        }

      m_positions[index] =
         candidate;

      closed_position =
         candidate;

      BuildOperationResult(
         operation_id,
         canonical,
         closed_position,
         FTS_PORTFOLIO_REGISTRY_RESULT_CLOSED,
         true,
         false,
         closed_position.summary,
         operation_result);

      m_statistics.successful_closures++;

      m_statistics.latest_close_time =
         operation_result.operation_time;

      m_statistics.last_error =
         "";

      m_latest_mutation_time =
         operation_result.operation_time;

      UpdatePeakStatistics();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Archive one closed Portfolio position.                         |
   //+------------------------------------------------------------------+
   bool ArchivePosition(
      const ulong                            portfolio_position_id,
      SFTSPortfolioPosition                 &archived_position,
      SFTSPortfolioRegistryOperationResult  &operation_result,
      string                                &error_message)
     {
      archived_position.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      m_statistics.archive_attempts++;

      const int index =
         FindIndexByPortfolioPositionId(
            portfolio_position_id);

      if(index < 0)
        {
         m_statistics.rejected_archives++;

         error_message =
            "Portfolio position was not found for archival.";

         return(false);
        }

      SFTSPortfolioPosition canonical =
         m_positions[index];

      ulong operation_id =
         0;

      if(!AllocateOperationId(
            operation_id,
            error_message))
        {
         m_statistics.internal_failures++;
         m_statistics.rejected_archives++;

         return(false);
        }

      if(canonical.state !=
            FTS_PORTFOLIO_POSITION_CLOSED ||
         !canonical.closed ||
         canonical.active)
        {
         BuildOperationResult(
            operation_id,
            canonical,
            canonical,
            FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_STATE,
            false,
            false,
            "Only a closed inactive Portfolio position can be archived.",
            operation_result);

         m_statistics.rejected_archives++;
         m_statistics.invalid_state_rejections++;

         error_message =
            operation_result.error_message;

         return(false);
        }

      SFTSPortfolioPosition candidate =
         canonical;

      candidate.state =
         FTS_PORTFOLIO_POSITION_ARCHIVED;

      candidate.latest_update_time =
         FTSPortfolioSafeCurrentTime();

      candidate.summary =
         StringFormat(
            "Portfolio position %I64u archived.",
            candidate.portfolio_position_id);

      string validation_error =
         "";

      if(!FTSValidatePortfolioPosition(
            candidate,
            validation_error))
        {
         BuildOperationResult(
            operation_id,
            canonical,
            candidate,
            FTS_PORTFOLIO_REGISTRY_RESULT_INVALID_POSITION,
            false,
            false,
            StringFormat(
               "Archived Portfolio position is invalid: %s",
               validation_error),
            operation_result);

         m_statistics.rejected_archives++;
         m_statistics.invalid_position_rejections++;

         error_message =
            operation_result.error_message;

         return(false);
        }

      m_positions[index] =
         candidate;

      archived_position =
         candidate;

      BuildOperationResult(
         operation_id,
         canonical,
         archived_position,
         FTS_PORTFOLIO_REGISTRY_RESULT_ARCHIVED,
         true,
         false,
         archived_position.summary,
         operation_result);

      m_statistics.successful_archives++;

      m_statistics.latest_archive_time =
         operation_result.operation_time;

      m_statistics.last_error =
         "";

      m_latest_mutation_time =
         operation_result.operation_time;

      UpdatePeakStatistics();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query by Portfolio-position ID.                                |
   //+------------------------------------------------------------------+
   bool GetByPortfolioPositionId(
      const ulong             portfolio_position_id,
      SFTSPortfolioPosition  &position,
      string                 &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByPortfolioPositionId(
            portfolio_position_id);

      if(index < 0)
        {
         error_message =
            "No Portfolio position matches the requested Portfolio-position ID.";

         return(false);
        }

      position =
         m_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query by managed-position ID.                                  |
   //+------------------------------------------------------------------+
   bool GetByManagedPositionId(
      const ulong             managed_position_id,
      SFTSPortfolioPosition  &position,
      string                 &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByManagedPositionId(
            managed_position_id);

      if(index < 0)
        {
         error_message =
            "No Portfolio position matches the requested managed-position ID.";

         return(false);
        }

      position =
         m_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query by lifecycle ID.                                         |
   //+------------------------------------------------------------------+
   bool GetByLifecycleId(
      const ulong             lifecycle_id,
      SFTSPortfolioPosition  &position,
      string                 &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByLifecycleId(
            lifecycle_id);

      if(index < 0)
        {
         error_message =
            "No Portfolio position matches the requested lifecycle ID.";

         return(false);
        }

      position =
         m_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query by execution-record ID.                                  |
   //+------------------------------------------------------------------+
   bool GetByExecutionRecordId(
      const ulong             execution_record_id,
      SFTSPortfolioPosition  &position,
      string                 &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByExecutionRecordId(
            execution_record_id);

      if(index < 0)
        {
         error_message =
            "No Portfolio position matches the requested execution-record ID.";

         return(false);
        }

      position =
         m_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query by broker position ticket.                               |
   //+------------------------------------------------------------------+
   bool GetByPositionTicket(
      const ulong             position_ticket,
      SFTSPortfolioPosition  &position,
      string                 &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByPositionTicket(
            position_ticket);

      if(index < 0)
        {
         error_message =
            "No Portfolio position matches the requested broker ticket.";

         return(false);
        }

      position =
         m_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy every Portfolio position.                                 |
   //+------------------------------------------------------------------+
   bool CopyAll(
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      ArrayFree(
         positions);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      if(m_position_count == 0)
         return(true);

      if(ArrayResize(
            positions,
            m_position_count) !=
         m_position_count)
        {
         error_message =
            "Unable to allocate Portfolio Registry copy.";

         return(false);
        }

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         positions[i] =
            m_positions[i];
        }

      copied_count =
         m_position_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy positions filtered by state properties.                   |
   //+------------------------------------------------------------------+
   bool CopyFiltered(
      const bool             active_only,
      const bool             closed_only,
      const bool             archived_only,
      const bool             reconciliation_only,
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      ArrayFree(
         positions);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         bool matches =
            true;

         if(active_only)
           {
            matches =
               m_positions[i].active &&
               !m_positions[i].closed &&
               m_positions[i].state !=
                  FTS_PORTFOLIO_POSITION_ARCHIVED;
           }

         if(closed_only)
           {
            matches =
               matches &&
               m_positions[i].closed &&
               m_positions[i].state ==
                  FTS_PORTFOLIO_POSITION_CLOSED;
           }

         if(archived_only)
           {
            matches =
               matches &&
               m_positions[i].state ==
                  FTS_PORTFOLIO_POSITION_ARCHIVED;
           }

         if(reconciliation_only)
           {
            matches =
               matches &&
               (m_positions[i].reconciliation_required ||
                m_positions[i].state ==
                   FTS_PORTFOLIO_POSITION_RECONCILIATION_REQUIRED);
           }

         if(!matches)
            continue;

         const int new_size =
            copied_count+
            1;

         if(ArrayResize(
               positions,
               new_size) !=
            new_size)
           {
            ArrayFree(
               positions);

            copied_count =
               0;

            error_message =
               "Unable to expand filtered Portfolio Registry copy.";

            return(false);
           }

         positions[copied_count] =
            m_positions[i];

         copied_count =
            new_size;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy active Portfolio positions.                               |
   //+------------------------------------------------------------------+
   bool CopyActive(
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      return(
         CopyFiltered(
            true,
            false,
            false,
            false,
            positions,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy closed non-archived Portfolio positions.                  |
   //+------------------------------------------------------------------+
   bool CopyClosed(
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      return(
         CopyFiltered(
            false,
            true,
            false,
            false,
            positions,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy archived Portfolio positions.                             |
   //+------------------------------------------------------------------+
   bool CopyArchived(
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      return(
         CopyFiltered(
            false,
            false,
            true,
            false,
            positions,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy reconciliation-required Portfolio positions.             |
   //+------------------------------------------------------------------+
   bool CopyReconciliationRequired(
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      return(
         CopyFiltered(
            false,
            false,
            false,
            true,
            positions,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy Portfolio positions for one symbol.                       |
   //+------------------------------------------------------------------+
   bool CopyBySymbol(
      const string           symbol,
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      ArrayFree(
         positions);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Portfolio Registry symbol filter cannot be empty.";

         return(false);
        }

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(m_positions[i].symbol !=
            symbol)
            continue;

         const int new_size =
            copied_count+
            1;

         if(ArrayResize(
               positions,
               new_size) !=
            new_size)
           {
            ArrayFree(
               positions);

            copied_count =
               0;

            error_message =
               "Unable to expand Portfolio symbol-position copy.";

            return(false);
           }

         positions[copied_count] =
            m_positions[i];

         copied_count =
            new_size;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return Registry statistics.                                    |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSPortfolioRegistryStatistics &statistics,
      string                          &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      string validation_error =
         "";

      if(!FTSValidatePortfolioRegistryStatistics(
            statistics,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build Registry snapshot.                                       |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSPortfolioRegistrySnapshot &snapshot,
      string                        &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Registry is not initialized.";

         return(false);
        }

      bool identity_integrity =
         false;

      bool state_integrity =
         false;

      string integrity_error =
         "";

      const bool integrity_valid =
         ValidateIntegrity(
            identity_integrity,
            state_integrity,
            integrity_error);

      snapshot.position_count =
         PositionCount();

      snapshot.active_count =
         ActiveCount();

      snapshot.closed_count =
         ClosedCount();

      snapshot.archived_count =
         ArchivedCount();

      snapshot.reconciliation_count =
         ReconciliationCount();

      snapshot.next_portfolio_position_id =
         m_next_portfolio_position_id;

      snapshot.next_operation_id =
         m_next_operation_id;

      snapshot.initialization_time =
         m_initialization_time;

      snapshot.latest_mutation_time =
         m_latest_mutation_time;

      snapshot.snapshot_time =
         FTSPortfolioSafeCurrentTime();

      snapshot.initialized =
         true;

      snapshot.capacity_available =
         m_position_count <
            FTS_MAX_PORTFOLIO_POSITIONS &&
         m_position_count <
            m_config.maximum_positions;

      snapshot.identity_integrity_valid =
         identity_integrity;

      snapshot.state_integrity_valid =
         state_integrity;

      snapshot.operational =
         integrity_valid &&
         identity_integrity &&
         state_integrity;

      snapshot.valid =
         true;

      snapshot.last_error =
         integrity_valid ?
         "" :
         integrity_error;

      string validation_error =
         "";

      if(!FTSValidatePortfolioRegistrySnapshot(
            snapshot,
            validation_error))
        {
         snapshot.operational =
            false;

         snapshot.valid =
            false;

         snapshot.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return counts.                                                  |
   //+------------------------------------------------------------------+
   int PositionCount()
     {
      return(m_position_count);
     }

   int ActiveCount()
     {
      int count =
         0;

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(m_positions[i].active &&
            !m_positions[i].closed &&
            m_positions[i].state !=
               FTS_PORTFOLIO_POSITION_ARCHIVED)
           {
            count++;
           }
        }

      return(count);
     }

   int ClosedCount()
     {
      int count =
         0;

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(m_positions[i].state ==
            FTS_PORTFOLIO_POSITION_CLOSED)
           {
            count++;
           }
        }

      return(count);
     }

   int ArchivedCount()
     {
      int count =
         0;

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(m_positions[i].state ==
            FTS_PORTFOLIO_POSITION_ARCHIVED)
           {
            count++;
           }
        }

      return(count);
     }

   int ReconciliationCount()
     {
      int count =
         0;

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(m_positions[i].reconciliation_required ||
            m_positions[i].state ==
               FTS_PORTFOLIO_POSITION_RECONCILIATION_REQUIRED)
           {
            count++;
           }
        }

      return(count);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Shutdown Registry.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ArrayFree(
         m_positions);

      m_statistics.Reset();

      m_config.SetDefaults();

      m_next_portfolio_position_id =
         1;

      m_next_operation_id =
         1;

      m_initialization_time =
         0;

      m_latest_mutation_time =
         0;

      m_position_count =
         0;

      m_initialized =
         false;
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 21 Part 3 - Portfolio Exposure Engine                      |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Exposure build result classification.                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_EXPOSURE_BUILD_RESULT
  {
   FTS_PORTFOLIO_EXPOSURE_BUILD_NONE = 0,
   FTS_PORTFOLIO_EXPOSURE_BUILD_COMPLETED,
   FTS_PORTFOLIO_EXPOSURE_BUILD_EMPTY_PORTFOLIO,
   FTS_PORTFOLIO_EXPOSURE_BUILD_INVALID_EQUITY,
   FTS_PORTFOLIO_EXPOSURE_BUILD_REGISTRY_UNAVAILABLE,
   FTS_PORTFOLIO_EXPOSURE_BUILD_INVALID_POSITION,
   FTS_PORTFOLIO_EXPOSURE_BUILD_SYMBOL_CAPACITY_REACHED,
   FTS_PORTFOLIO_EXPOSURE_BUILD_VALIDATION_FAILED,
   FTS_PORTFOLIO_EXPOSURE_BUILD_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Exposure build operation result.                                 |
//+------------------------------------------------------------------+
struct SFTSPortfolioExposureBuildResult
  {
   ulong build_id;

   ENUM_FTS_PORTFOLIO_EXPOSURE_BUILD_RESULT result;

   int source_position_count;
   int aggregated_position_count;
   int symbol_count;

   double account_equity;
   double gross_notional;
   double net_notional;
   double gross_exposure_percent;
   double net_exposure_percent;
   double largest_symbol_exposure_percent;

   datetime build_time;

   bool completed;
   bool empty_portfolio;
   bool limit_breached;
   bool reconciliation_required;
   bool valid;

   string largest_symbol;
   string message;
   string error_message;

   void Reset()
     {
      build_id =
         0;

      result =
         FTS_PORTFOLIO_EXPOSURE_BUILD_NONE;

      source_position_count =
         0;

      aggregated_position_count =
         0;

      symbol_count =
         0;

      account_equity =
         0.0;

      gross_notional =
         0.0;

      net_notional =
         0.0;

      gross_exposure_percent =
         0.0;

      net_exposure_percent =
         0.0;

      largest_symbol_exposure_percent =
         0.0;

      build_time =
         0;

      completed =
         false;

      empty_portfolio =
         false;

      limit_breached =
         false;

      reconciliation_required =
         false;

      valid =
         false;

      largest_symbol =
         "";

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Exposure Engine statistics.                                      |
//+------------------------------------------------------------------+
struct SFTSPortfolioExposureStatistics
  {
   ulong build_attempts;
   ulong successful_builds;
   ulong empty_portfolio_builds;
   ulong failed_builds;

   ulong invalid_equity_rejections;
   ulong registry_failures;
   ulong invalid_position_rejections;
   ulong symbol_capacity_rejections;
   ulong validation_failures;
   ulong internal_failures;

   ulong gross_limit_breaches;
   ulong net_limit_breaches;
   ulong symbol_limit_breaches;
   ulong direction_limit_breaches;
   ulong concentration_limit_breaches;
   ulong reconciliation_builds;

   ulong maximum_position_count;
   ulong maximum_symbol_count;

   double peak_gross_notional;
   double peak_absolute_net_notional;
   double peak_gross_exposure_percent;
   double peak_net_exposure_percent;
   double peak_symbol_exposure_percent;
   double peak_direction_exposure_percent;
   double peak_concentration_percent;

   ulong cumulative_build_microseconds;
   ulong maximum_build_microseconds;

   datetime initialization_time;
   datetime latest_build_time;
   datetime latest_success_time;
   datetime latest_failure_time;
   datetime latest_limit_breach_time;

   string last_error;

   void Reset()
     {
      build_attempts =
         0;

      successful_builds =
         0;

      empty_portfolio_builds =
         0;

      failed_builds =
         0;

      invalid_equity_rejections =
         0;

      registry_failures =
         0;

      invalid_position_rejections =
         0;

      symbol_capacity_rejections =
         0;

      validation_failures =
         0;

      internal_failures =
         0;

      gross_limit_breaches =
         0;

      net_limit_breaches =
         0;

      symbol_limit_breaches =
         0;

      direction_limit_breaches =
         0;

      concentration_limit_breaches =
         0;

      reconciliation_builds =
         0;

      maximum_position_count =
         0;

      maximum_symbol_count =
         0;

      peak_gross_notional =
         0.0;

      peak_absolute_net_notional =
         0.0;

      peak_gross_exposure_percent =
         0.0;

      peak_net_exposure_percent =
         0.0;

      peak_symbol_exposure_percent =
         0.0;

      peak_direction_exposure_percent =
         0.0;

      peak_concentration_percent =
         0.0;

      cumulative_build_microseconds =
         0;

      maximum_build_microseconds =
         0;

      initialization_time =
         0;

      latest_build_time =
         0;

      latest_success_time =
         0;

      latest_failure_time =
         0;

      latest_limit_breach_time =
         0;

      last_error =
         "";
     }

   double BuildSuccessRatePercent()
     {
      if(build_attempts == 0)
         return(0.0);

      return(
         (double)successful_builds/
         (double)build_attempts*
         100.0);
     }

   double AverageBuildMicroseconds()
     {
      if(build_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_build_microseconds/
         (double)build_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Public Exposure Engine snapshot.                                 |
//+------------------------------------------------------------------+
struct SFTSPortfolioExposureSnapshot
  {
   SFTSPortfolioExposureState exposure;
   SFTSPortfolioDirectionExposure buy_direction;
   SFTSPortfolioDirectionExposure sell_direction;

   int symbol_count;
   int active_position_count;

   double account_equity;
   double signed_net_notional;
   double absolute_net_notional;

   double largest_direction_exposure_percent;
   ENUM_FTS_POSITION_DIRECTION largest_direction;

   datetime initialization_time;
   datetime latest_build_time;
   datetime snapshot_time;

   ulong build_count;

   bool initialized;
   bool exposure_available;
   bool synchronized;
   bool limit_breached;
   bool reconciliation_required;
   bool operational;
   bool valid;

   string last_error;

   void Reset()
     {
      exposure.Reset();
      buy_direction.Reset();
      sell_direction.Reset();

      symbol_count =
         0;

      active_position_count =
         0;

      account_equity =
         0.0;

      signed_net_notional =
         0.0;

      absolute_net_notional =
         0.0;

      largest_direction_exposure_percent =
         0.0;

      largest_direction =
         FTS_POSITION_DIRECTION_NONE;

      initialization_time =
         0;

      latest_build_time =
         0;

      snapshot_time =
         0;

      build_count =
         0;

      initialized =
         false;

      exposure_available =
         false;

      synchronized =
         false;

      limit_breached =
         false;

      reconciliation_required =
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
//| Convert Exposure build result to text.                           |
//+------------------------------------------------------------------+
string FTSPortfolioExposureBuildResultToString(
   const ENUM_FTS_PORTFOLIO_EXPOSURE_BUILD_RESULT result)
  {
   switch(result)
     {
      case FTS_PORTFOLIO_EXPOSURE_BUILD_NONE:
         return("NONE");

      case FTS_PORTFOLIO_EXPOSURE_BUILD_COMPLETED:
         return("COMPLETED");

      case FTS_PORTFOLIO_EXPOSURE_BUILD_EMPTY_PORTFOLIO:
         return("EMPTY_PORTFOLIO");

      case FTS_PORTFOLIO_EXPOSURE_BUILD_INVALID_EQUITY:
         return("INVALID_EQUITY");

      case FTS_PORTFOLIO_EXPOSURE_BUILD_REGISTRY_UNAVAILABLE:
         return("REGISTRY_UNAVAILABLE");

      case FTS_PORTFOLIO_EXPOSURE_BUILD_INVALID_POSITION:
         return("INVALID_POSITION");

      case FTS_PORTFOLIO_EXPOSURE_BUILD_SYMBOL_CAPACITY_REACHED:
         return("SYMBOL_CAPACITY_REACHED");

      case FTS_PORTFOLIO_EXPOSURE_BUILD_VALIDATION_FAILED:
         return("VALIDATION_FAILED");

      case FTS_PORTFOLIO_EXPOSURE_BUILD_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Resolve exposure class from percentage and configured limit.     |
//+------------------------------------------------------------------+
ENUM_FTS_PORTFOLIO_EXPOSURE_CLASS
FTSResolvePortfolioExposureClass(
   const double exposure_percent,
   const double configured_limit_percent)
  {
   if(!MathIsValidNumber(exposure_percent) ||
      exposure_percent <=
         FTS_PORTFOLIO_NUMERIC_EPSILON)
     {
      return(
         FTS_PORTFOLIO_EXPOSURE_NONE);
     }

   if(!MathIsValidNumber(configured_limit_percent) ||
      configured_limit_percent <=
         FTS_PORTFOLIO_NUMERIC_EPSILON)
     {
      return(
         FTS_PORTFOLIO_EXPOSURE_CRITICAL);
     }

   const double utilization_percent =
      FTSPortfolioSafePercent(
         exposure_percent,
         configured_limit_percent);

   if(utilization_percent < 40.0)
      return(FTS_PORTFOLIO_EXPOSURE_LOW);

   if(utilization_percent < 70.0)
      return(FTS_PORTFOLIO_EXPOSURE_MODERATE);

   if(utilization_percent < 100.0)
      return(FTS_PORTFOLIO_EXPOSURE_HIGH);

   return(FTS_PORTFOLIO_EXPOSURE_CRITICAL);
  }

//+------------------------------------------------------------------+
//| Resolve concentration class.                                     |
//+------------------------------------------------------------------+
ENUM_FTS_PORTFOLIO_CONCENTRATION_CLASS
FTSResolvePortfolioConcentrationClass(
   const double concentration_percent,
   const double configured_limit_percent)
  {
   if(!MathIsValidNumber(concentration_percent) ||
      concentration_percent <=
         FTS_PORTFOLIO_NUMERIC_EPSILON)
     {
      return(
         FTS_PORTFOLIO_CONCENTRATION_NONE);
     }

   if(!MathIsValidNumber(configured_limit_percent) ||
      configured_limit_percent <=
         FTS_PORTFOLIO_NUMERIC_EPSILON)
     {
      return(
         FTS_PORTFOLIO_CONCENTRATION_CRITICAL);
     }

   const double utilization_percent =
      FTSPortfolioSafePercent(
         concentration_percent,
         configured_limit_percent);

   if(utilization_percent < 40.0)
      return(
         FTS_PORTFOLIO_CONCENTRATION_DIVERSIFIED);

   if(utilization_percent < 70.0)
      return(
         FTS_PORTFOLIO_CONCENTRATION_MODERATE);

   if(utilization_percent < 100.0)
      return(
         FTS_PORTFOLIO_CONCENTRATION_HIGH);

   return(
      FTS_PORTFOLIO_CONCENTRATION_CRITICAL);
  }

//+------------------------------------------------------------------+
//| Validate Exposure build result.                                  |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioExposureBuildResult(
   SFTSPortfolioExposureBuildResult &result,
   string                           &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Portfolio Exposure build result is not marked valid.";

      return(false);
     }

   if(result.build_id == 0 ||
      result.build_time <= 0)
     {
      error_message =
         "Portfolio Exposure build identity is invalid.";

      return(false);
     }

   if(result.result <=
         FTS_PORTFOLIO_EXPOSURE_BUILD_NONE ||
      result.result >
         FTS_PORTFOLIO_EXPOSURE_BUILD_INTERNAL_ERROR)
     {
      error_message =
         "Portfolio Exposure build classification is invalid.";

      return(false);
     }

   if(result.source_position_count < 0 ||
      result.aggregated_position_count < 0 ||
      result.symbol_count < 0 ||
      result.aggregated_position_count >
         result.source_position_count)
     {
      error_message =
         "Portfolio Exposure build counts are inconsistent.";

      return(false);
     }

   if(!MathIsValidNumber(result.account_equity) ||
      !MathIsValidNumber(result.gross_notional) ||
      !MathIsValidNumber(result.net_notional) ||
      !MathIsValidNumber(result.gross_exposure_percent) ||
      !MathIsValidNumber(result.net_exposure_percent) ||
      !MathIsValidNumber(result.largest_symbol_exposure_percent))
     {
      error_message =
         "Portfolio Exposure build contains invalid numeric values.";

      return(false);
     }

   if(result.completed &&
      result.result !=
         FTS_PORTFOLIO_EXPOSURE_BUILD_COMPLETED &&
      result.result !=
         FTS_PORTFOLIO_EXPOSURE_BUILD_EMPTY_PORTFOLIO)
     {
      error_message =
         "Completed Portfolio Exposure build has failure classification.";

      return(false);
     }

   if(result.empty_portfolio &&
      result.result !=
         FTS_PORTFOLIO_EXPOSURE_BUILD_EMPTY_PORTFOLIO)
     {
      error_message =
         "Empty-portfolio flag is inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Exposure Engine statistics.                             |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioExposureStatistics(
   SFTSPortfolioExposureStatistics &statistics,
   string                          &error_message)
  {
   error_message =
      "";

   if(statistics.successful_builds+
      statistics.failed_builds >
      statistics.build_attempts)
     {
      error_message =
         "Portfolio Exposure build outcomes exceed attempts.";

      return(false);
     }

   if(statistics.empty_portfolio_builds >
      statistics.successful_builds)
     {
      error_message =
         "Empty Portfolio builds exceed successful builds.";

      return(false);
     }

   if(statistics.peak_gross_notional < 0.0 ||
      statistics.peak_absolute_net_notional < 0.0 ||
      statistics.peak_gross_exposure_percent < 0.0 ||
      statistics.peak_net_exposure_percent < 0.0 ||
      statistics.peak_symbol_exposure_percent < 0.0 ||
      statistics.peak_direction_exposure_percent < 0.0 ||
      statistics.peak_concentration_percent < 0.0)
     {
      error_message =
         "Portfolio Exposure peak statistics cannot be negative.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Exposure Engine snapshot.                               |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioExposureSnapshot(
   SFTSPortfolioExposureSnapshot &snapshot,
   string                        &error_message)
  {
   error_message =
      "";

   if(!snapshot.valid)
     {
      error_message =
         "Portfolio Exposure snapshot is not marked valid.";

      return(false);
     }

   if(snapshot.symbol_count < 0 ||
      snapshot.active_position_count < 0)
     {
      error_message =
         "Portfolio Exposure snapshot counts cannot be negative.";

      return(false);
     }

   if(!MathIsValidNumber(snapshot.account_equity) ||
      !MathIsValidNumber(snapshot.signed_net_notional) ||
      !MathIsValidNumber(snapshot.absolute_net_notional) ||
      !MathIsValidNumber(
         snapshot.largest_direction_exposure_percent))
     {
      error_message =
         "Portfolio Exposure snapshot contains invalid numeric values.";

      return(false);
     }

   if(snapshot.absolute_net_notional < 0.0 ||
      snapshot.largest_direction_exposure_percent < 0.0)
     {
      error_message =
         "Portfolio Exposure snapshot risk values cannot be negative.";

      return(false);
     }

   if(snapshot.exposure_available)
     {
      if(snapshot.account_equity <= 0.0 ||
         !snapshot.exposure.valid ||
         !snapshot.buy_direction.valid ||
         !snapshot.sell_direction.valid)
        {
         error_message =
            "Available Portfolio Exposure snapshot lacks valid component data.";

         return(false);
        }
     }

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.exposure_available ||
       !snapshot.synchronized ||
       snapshot.limit_breached ||
       snapshot.reconciliation_required))
     {
      error_message =
         "Operational Portfolio Exposure snapshot is inconsistent.";

      return(false);
     }

   if(snapshot.snapshot_time <= 0)
     {
      error_message =
         "Portfolio Exposure snapshot time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Portfolio Exposure Engine.                                       |
//+------------------------------------------------------------------+
class CFTSPortfolioExposureEngine
  {
private:
   SFTSPortfolioConfig              m_config;

   SFTSPortfolioExposureState       m_exposure;
   SFTSPortfolioDirectionExposure   m_buy_direction;
   SFTSPortfolioDirectionExposure   m_sell_direction;
   SFTSPortfolioSymbolExposure      m_symbol_exposures[];

   SFTSPortfolioExposureStatistics  m_statistics;

   ulong                            m_next_build_id;

   double                           m_account_equity;
   double                           m_signed_net_notional;
   double                           m_absolute_net_notional;

   datetime                         m_initialization_time;
   datetime                         m_latest_build_time;

   int                              m_symbol_count;
   int                              m_active_position_count;

   bool                             m_exposure_available;
   bool                             m_initialized;

   //+------------------------------------------------------------------+
   //| Find symbol exposure index.                                     |
   //+------------------------------------------------------------------+
   int FindSymbolIndex(
      SFTSPortfolioSymbolExposure &symbol_exposures[],
      const int                    symbol_count,
      const string                 symbol)
     {
      if(StringLen(symbol) == 0)
         return(-1);

      for(int i = 0;
          i < symbol_count;
          i++)
        {
         if(symbol_exposures[i].symbol ==
            symbol)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Initialize one directional candidate.                          |
   //+------------------------------------------------------------------+
   void InitializeDirectionCandidate(
      const ENUM_FTS_POSITION_DIRECTION direction,
      const datetime                    calculation_time,
      SFTSPortfolioDirectionExposure   &candidate)
     {
      candidate.Reset();

      candidate.direction =
         direction;

      candidate.latest_update_time =
         calculation_time;

      candidate.active =
         false;

      candidate.limit_breached =
         false;

      candidate.valid =
         true;
     }

   //+------------------------------------------------------------------+
   //| Initialize one symbol candidate.                               |
   //+------------------------------------------------------------------+
   void InitializeSymbolCandidate(
      const int                      index,
      const string                   symbol,
      const datetime                 calculation_time,
      SFTSPortfolioSymbolExposure   &candidate)
     {
      candidate.Reset();

      candidate.index =
         index;

      candidate.symbol =
         symbol;

      candidate.latest_update_time =
         calculation_time;

      candidate.active =
         true;

      candidate.limit_breached =
         false;

      candidate.valid =
         true;
     }

   //+------------------------------------------------------------------+
   //| Return signed notional from direction.                          |
   //+------------------------------------------------------------------+
   double ResolveSignedNotional(
      const ENUM_FTS_POSITION_DIRECTION direction,
      const double                      notional_exposure)
     {
      if(direction ==
         FTS_POSITION_DIRECTION_BUY)
         return(notional_exposure);

      if(direction ==
         FTS_POSITION_DIRECTION_SELL)
         return(-notional_exposure);

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Validate active source position for aggregation.                |
   //+------------------------------------------------------------------+
   bool ValidateSourcePosition(
      SFTSPortfolioPosition &position,
      string                &error_message)
     {
      error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidatePortfolioPosition(
            position,
            validation_error))
        {
         error_message =
            StringFormat(
               "Portfolio Exposure source position is invalid: %s",
               validation_error);

         return(false);
        }

      if(!position.active ||
         position.closed ||
         position.state ==
            FTS_PORTFOLIO_POSITION_CLOSED ||
         position.state ==
            FTS_PORTFOLIO_POSITION_ARCHIVED)
        {
         error_message =
            "Portfolio Exposure source position is not active.";

         return(false);
        }

      if(position.current_volume <=
         FTS_PORTFOLIO_NUMERIC_EPSILON)
        {
         error_message =
            "Active Portfolio Exposure source position has zero volume.";

         return(false);
        }

      if(position.notional_exposure <
         0.0)
        {
         error_message =
            "Portfolio Exposure source has negative notional exposure.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Aggregate one direction.                                       |
   //+------------------------------------------------------------------+
   void AggregateDirection(
      SFTSPortfolioPosition          &position,
      SFTSPortfolioDirectionExposure &direction_candidate)
     {
      direction_candidate.position_count++;

      direction_candidate.volume +=
         position.current_volume;

      direction_candidate.notional_exposure +=
         position.notional_exposure;

      direction_candidate.margin_used +=
         position.margin_used;

      direction_candidate.floating_profit +=
         position.floating_profit;

      direction_candidate.realized_profit +=
         position.realized_profit;

      direction_candidate.active =
         direction_candidate.position_count > 0;
     }

   //+------------------------------------------------------------------+
   //| Aggregate one symbol.                                          |
   //+------------------------------------------------------------------+
   void AggregateSymbol(
      SFTSPortfolioPosition       &position,
      SFTSPortfolioSymbolExposure &symbol_candidate)
     {
      symbol_candidate.total_positions++;

      if(position.direction ==
         FTS_POSITION_DIRECTION_BUY)
        {
         symbol_candidate.buy_positions++;

         symbol_candidate.buy_volume +=
            position.current_volume;

         symbol_candidate.buy_notional +=
            position.notional_exposure;
        }
      else
      if(position.direction ==
         FTS_POSITION_DIRECTION_SELL)
        {
         symbol_candidate.sell_positions++;

         symbol_candidate.sell_volume +=
            position.current_volume;

         symbol_candidate.sell_notional +=
            position.notional_exposure;
        }

      symbol_candidate.gross_volume =
         symbol_candidate.buy_volume+
         symbol_candidate.sell_volume;

      symbol_candidate.net_volume =
         symbol_candidate.buy_volume-
         symbol_candidate.sell_volume;

      symbol_candidate.gross_notional =
         symbol_candidate.buy_notional+
         symbol_candidate.sell_notional;

      symbol_candidate.net_notional =
         symbol_candidate.buy_notional-
         symbol_candidate.sell_notional;

      symbol_candidate.floating_profit +=
         position.floating_profit;

      symbol_candidate.realized_profit +=
         position.realized_profit;

      symbol_candidate.margin_used +=
         position.margin_used;

      symbol_candidate.active =
         symbol_candidate.total_positions > 0;
     }

   //+------------------------------------------------------------------+
   //| Finalize one direction.                                        |
   //+------------------------------------------------------------------+
   void FinalizeDirection(
      const double                       account_equity,
      SFTSPortfolioDirectionExposure    &direction_candidate)
     {
      direction_candidate.exposure_percent =
         FTSPortfolioSafePercent(
            direction_candidate.notional_exposure,
            account_equity);

      direction_candidate.exposure_class =
         FTSResolvePortfolioExposureClass(
            direction_candidate.exposure_percent,
            m_config.maximum_direction_exposure_percent);

      direction_candidate.limit_breached =
         m_config.enforce_direction_exposure_limit &&
         direction_candidate.exposure_percent >
            m_config.maximum_direction_exposure_percent+
            FTS_PORTFOLIO_NUMERIC_EPSILON;

      direction_candidate.valid =
         true;
     }

   //+------------------------------------------------------------------+
   //| Finalize one symbol.                                           |
   //+------------------------------------------------------------------+
   void FinalizeSymbol(
      const double                    account_equity,
      const double                    portfolio_gross_notional,
      SFTSPortfolioSymbolExposure    &symbol_candidate)
     {
      symbol_candidate.exposure_percent =
         FTSPortfolioSafePercent(
            symbol_candidate.gross_notional,
            account_equity);

      symbol_candidate.concentration_percent =
         FTSPortfolioSafePercent(
            symbol_candidate.gross_notional,
            portfolio_gross_notional);

      symbol_candidate.exposure_class =
         FTSResolvePortfolioExposureClass(
            symbol_candidate.exposure_percent,
            m_config.maximum_symbol_exposure_percent);

      symbol_candidate.concentration_class =
         FTSResolvePortfolioConcentrationClass(
            symbol_candidate.concentration_percent,
            m_config.maximum_concentration_percent);

      const bool exposure_breach =
         m_config.enforce_symbol_exposure_limit &&
         symbol_candidate.exposure_percent >
            m_config.maximum_symbol_exposure_percent+
            FTS_PORTFOLIO_NUMERIC_EPSILON;

      const bool concentration_breach =
         m_config.enforce_concentration_limit &&
         symbol_candidate.concentration_percent >
            m_config.maximum_concentration_percent+
            FTS_PORTFOLIO_NUMERIC_EPSILON;

      const bool position_count_breach =
         m_config.enforce_symbol_position_limit &&
         symbol_candidate.total_positions >
            m_config.maximum_symbol_positions;

      symbol_candidate.limit_breached =
         exposure_breach ||
         concentration_breach ||
         position_count_breach;

      symbol_candidate.valid =
         true;
     }

   //+------------------------------------------------------------------+
   //| Update peak statistics.                                        |
   //+------------------------------------------------------------------+
   void UpdatePeakStatistics(
      SFTSPortfolioExposureState      &exposure,
      SFTSPortfolioDirectionExposure  &buy_direction,
      SFTSPortfolioDirectionExposure  &sell_direction,
      SFTSPortfolioSymbolExposure     &symbol_exposures[],
      const int                        symbol_count,
      const double                     absolute_net_notional)
     {
      if((ulong)exposure.active_positions >
         m_statistics.maximum_position_count)
        {
         m_statistics.maximum_position_count =
            (ulong)exposure.active_positions;
        }

      if((ulong)symbol_count >
         m_statistics.maximum_symbol_count)
        {
         m_statistics.maximum_symbol_count =
            (ulong)symbol_count;
        }

      if(exposure.gross_notional >
         m_statistics.peak_gross_notional)
        {
         m_statistics.peak_gross_notional =
            exposure.gross_notional;
        }

      if(absolute_net_notional >
         m_statistics.peak_absolute_net_notional)
        {
         m_statistics.peak_absolute_net_notional =
            absolute_net_notional;
        }

      if(exposure.gross_exposure_percent >
         m_statistics.peak_gross_exposure_percent)
        {
         m_statistics.peak_gross_exposure_percent =
            exposure.gross_exposure_percent;
        }

      if(exposure.net_exposure_percent >
         m_statistics.peak_net_exposure_percent)
        {
         m_statistics.peak_net_exposure_percent =
            exposure.net_exposure_percent;
        }

      const double largest_direction_percent =
         MathMax(
            buy_direction.exposure_percent,
            sell_direction.exposure_percent);

      if(largest_direction_percent >
         m_statistics.peak_direction_exposure_percent)
        {
         m_statistics.peak_direction_exposure_percent =
            largest_direction_percent;
        }

      for(int i = 0;
          i < symbol_count;
          i++)
        {
         if(symbol_exposures[i].exposure_percent >
            m_statistics.peak_symbol_exposure_percent)
           {
            m_statistics.peak_symbol_exposure_percent =
               symbol_exposures[i].exposure_percent;
           }

         if(symbol_exposures[i].concentration_percent >
            m_statistics.peak_concentration_percent)
           {
            m_statistics.peak_concentration_percent =
               symbol_exposures[i].concentration_percent;
           }
        }
     }

   //+------------------------------------------------------------------+
   //| Record build failure.                                          |
   //+------------------------------------------------------------------+
   bool RejectBuild(
      const ulong                               build_id,
      const ENUM_FTS_PORTFOLIO_EXPOSURE_BUILD_RESULT result_code,
      const string                              message,
      const datetime                            build_time,
      SFTSPortfolioExposureBuildResult         &result,
      string                                   &error_message)
     {
      result.Reset();

      result.build_id =
         build_id;

      result.result =
         result_code;

      result.build_time =
         build_time;

      result.completed =
         false;

      result.empty_portfolio =
         false;

      result.valid =
         true;

      result.message =
         message;

      result.error_message =
         message;

      m_statistics.failed_builds++;

      m_statistics.latest_failure_time =
         build_time;

      m_statistics.last_error =
         message;

      switch(result_code)
        {
         case FTS_PORTFOLIO_EXPOSURE_BUILD_INVALID_EQUITY:
            m_statistics.invalid_equity_rejections++;
            break;

         case FTS_PORTFOLIO_EXPOSURE_BUILD_REGISTRY_UNAVAILABLE:
            m_statistics.registry_failures++;
            break;

         case FTS_PORTFOLIO_EXPOSURE_BUILD_INVALID_POSITION:
            m_statistics.invalid_position_rejections++;
            break;

         case FTS_PORTFOLIO_EXPOSURE_BUILD_SYMBOL_CAPACITY_REACHED:
            m_statistics.symbol_capacity_rejections++;
            break;

         case FTS_PORTFOLIO_EXPOSURE_BUILD_VALIDATION_FAILED:
            m_statistics.validation_failures++;
            break;

         default:
            m_statistics.internal_failures++;
            break;
        }

      error_message =
         message;

      return(false);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPortfolioExposureEngine()
     {
      m_config.SetDefaults();

      m_exposure.Reset();
      m_buy_direction.Reset();
      m_sell_direction.Reset();

      ArrayFree(
         m_symbol_exposures);

      m_statistics.Reset();

      m_next_build_id =
         1;

      m_account_equity =
         0.0;

      m_signed_net_notional =
         0.0;

      m_absolute_net_notional =
         0.0;

      m_initialization_time =
         0;

      m_latest_build_time =
         0;

      m_symbol_count =
         0;

      m_active_position_count =
         0;

      m_exposure_available =
         false;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize Exposure Engine.                                    |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSPortfolioConfig &configuration,
      string              &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Portfolio Exposure Engine is already initialized.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            StringFormat(
               "Portfolio Exposure configuration is invalid: %s",
               configuration_error);

         return(false);
        }

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Portfolio Exposure initialization time.";

         return(false);
        }

      m_config =
         configuration;

      m_exposure.Reset();
      m_buy_direction.Reset();
      m_sell_direction.Reset();

      ArrayFree(
         m_symbol_exposures);

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_build_id =
         1;

      m_account_equity =
         0.0;

      m_signed_net_notional =
         0.0;

      m_absolute_net_notional =
         0.0;

      m_initialization_time =
         current_time;

      m_latest_build_time =
         0;

      m_symbol_count =
         0;

      m_active_position_count =
         0;

      m_exposure_available =
         false;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Rebuild exposure from canonical Registry.                      |
   //+------------------------------------------------------------------+
   bool RebuildExposure(
      CFTSPortfolioRegistry             &registry,
      const double                       account_equity,
      SFTSPortfolioExposureBuildResult  &result,
      string                            &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Exposure Engine is not initialized.";

         return(false);
        }

      const datetime build_time =
         FTSPortfolioSafeCurrentTime();

      if(build_time <= 0 ||
         m_next_build_id == 0)
        {
         error_message =
            "Unable to allocate Portfolio Exposure build identity.";

         m_statistics.internal_failures++;

         return(false);
        }

      const ulong build_id =
         m_next_build_id;

      m_next_build_id++;

      m_statistics.build_attempts++;

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      if(!MathIsValidNumber(account_equity) ||
         account_equity <=
            FTS_PORTFOLIO_NUMERIC_EPSILON)
        {
         const ulong elapsed =
            (ulong)GetMicrosecondCount()-
            start_microseconds;

         m_statistics.cumulative_build_microseconds +=
            elapsed;

         if(elapsed >
            m_statistics.maximum_build_microseconds)
           {
            m_statistics.maximum_build_microseconds =
               elapsed;
           }

         return(
            RejectBuild(
               build_id,
               FTS_PORTFOLIO_EXPOSURE_BUILD_INVALID_EQUITY,
               "Portfolio Exposure requires positive authoritative account equity.",
               build_time,
               result,
               error_message));
        }

      if(!registry.IsInitialized())
        {
         const ulong elapsed =
            (ulong)GetMicrosecondCount()-
            start_microseconds;

         m_statistics.cumulative_build_microseconds +=
            elapsed;

         if(elapsed >
            m_statistics.maximum_build_microseconds)
           {
            m_statistics.maximum_build_microseconds =
               elapsed;
           }

         return(
            RejectBuild(
               build_id,
               FTS_PORTFOLIO_EXPOSURE_BUILD_REGISTRY_UNAVAILABLE,
               "Portfolio Registry is not initialized.",
               build_time,
               result,
               error_message));
        }

      SFTSPortfolioPosition active_positions[];
      int active_count =
         0;

      string registry_error =
         "";

      if(!registry.CopyActive(
            active_positions,
            active_count,
            registry_error))
        {
         const ulong elapsed =
            (ulong)GetMicrosecondCount()-
            start_microseconds;

         m_statistics.cumulative_build_microseconds +=
            elapsed;

         if(elapsed >
            m_statistics.maximum_build_microseconds)
           {
            m_statistics.maximum_build_microseconds =
               elapsed;
           }

         return(
            RejectBuild(
               build_id,
               FTS_PORTFOLIO_EXPOSURE_BUILD_REGISTRY_UNAVAILABLE,
               StringFormat(
                  "Unable to copy active Portfolio Registry positions: %s",
                  registry_error),
               build_time,
               result,
               error_message));
        }

      SFTSPortfolioExposureState exposure_candidate;
      exposure_candidate.Reset();

      SFTSPortfolioDirectionExposure buy_candidate;
      InitializeDirectionCandidate(
         FTS_POSITION_DIRECTION_BUY,
         build_time,
         buy_candidate);

      SFTSPortfolioDirectionExposure sell_candidate;
      InitializeDirectionCandidate(
         FTS_POSITION_DIRECTION_SELL,
         build_time,
         sell_candidate);

      SFTSPortfolioSymbolExposure symbol_candidates[];
      ArrayFree(
         symbol_candidates);

      int symbol_count =
         0;

      exposure_candidate.total_positions =
         registry.PositionCount();

      exposure_candidate.active_positions =
         active_count;

      exposure_candidate.closed_positions =
         registry.ClosedCount()+
         registry.ArchivedCount();

      exposure_candidate.calculation_time =
         build_time;

      exposure_candidate.position_limit_breached =
         m_config.enforce_position_limit &&
         active_count >
            m_config.maximum_positions;

      exposure_candidate.reconciliation_required =
         registry.ReconciliationCount() > 0;

      for(int i = 0;
          i < active_count;
          i++)
        {
         string position_error =
            "";

         if(!ValidateSourcePosition(
               active_positions[i],
               position_error))
           {
            ArrayFree(
               active_positions);

            ArrayFree(
               symbol_candidates);

            const ulong elapsed =
               (ulong)GetMicrosecondCount()-
               start_microseconds;

            m_statistics.cumulative_build_microseconds +=
               elapsed;

            if(elapsed >
               m_statistics.maximum_build_microseconds)
              {
               m_statistics.maximum_build_microseconds =
                  elapsed;
              }

            return(
               RejectBuild(
                  build_id,
                  FTS_PORTFOLIO_EXPOSURE_BUILD_INVALID_POSITION,
                  StringFormat(
                     "Portfolio Exposure rejected active position index %d: %s",
                     i,
                     position_error),
                  build_time,
                  result,
                  error_message));
           }

         if(active_positions[i].direction ==
            FTS_POSITION_DIRECTION_BUY)
           {
            AggregateDirection(
               active_positions[i],
               buy_candidate);

            exposure_candidate.buy_volume +=
               active_positions[i].current_volume;

            exposure_candidate.buy_notional +=
               active_positions[i].notional_exposure;
           }
         else
         if(active_positions[i].direction ==
            FTS_POSITION_DIRECTION_SELL)
           {
            AggregateDirection(
               active_positions[i],
               sell_candidate);

            exposure_candidate.sell_volume +=
               active_positions[i].current_volume;

            exposure_candidate.sell_notional +=
               active_positions[i].notional_exposure;
           }

         exposure_candidate.total_margin_used +=
            active_positions[i].margin_used;

         exposure_candidate.total_floating_profit +=
            active_positions[i].floating_profit;

         exposure_candidate.total_realized_profit +=
            active_positions[i].realized_profit;

         exposure_candidate.total_swap +=
            active_positions[i].swap;

         exposure_candidate.total_commission +=
            active_positions[i].commission;

         exposure_candidate.total_net_profit +=
            active_positions[i].net_profit;

         if(active_positions[i].reconciliation_required ||
            active_positions[i].state ==
               FTS_PORTFOLIO_POSITION_RECONCILIATION_REQUIRED)
           {
            exposure_candidate.reconciliation_required =
               true;
           }

         int symbol_index =
            FindSymbolIndex(
               symbol_candidates,
               symbol_count,
               active_positions[i].symbol);

         if(symbol_index < 0)
           {
            if(symbol_count >=
               FTS_MAX_PORTFOLIO_SYMBOLS)
              {
               ArrayFree(
                  active_positions);

               ArrayFree(
                  symbol_candidates);

               const ulong elapsed =
                  (ulong)GetMicrosecondCount()-
                  start_microseconds;

               m_statistics.cumulative_build_microseconds +=
                  elapsed;

               if(elapsed >
                  m_statistics.maximum_build_microseconds)
                 {
                  m_statistics.maximum_build_microseconds =
                     elapsed;
                 }

               return(
                  RejectBuild(
                     build_id,
                     FTS_PORTFOLIO_EXPOSURE_BUILD_SYMBOL_CAPACITY_REACHED,
                     "Portfolio Exposure reached maximum symbol capacity.",
                     build_time,
                     result,
                     error_message));
              }

            const int new_size =
               symbol_count+
               1;

            if(ArrayResize(
                  symbol_candidates,
                  new_size) !=
               new_size)
              {
               ArrayFree(
                  active_positions);

               ArrayFree(
                  symbol_candidates);

               const ulong elapsed =
                  (ulong)GetMicrosecondCount()-
                  start_microseconds;

               m_statistics.cumulative_build_microseconds +=
                  elapsed;

               if(elapsed >
                  m_statistics.maximum_build_microseconds)
                 {
                  m_statistics.maximum_build_microseconds =
                     elapsed;
                 }

               return(
                  RejectBuild(
                     build_id,
                     FTS_PORTFOLIO_EXPOSURE_BUILD_INTERNAL_ERROR,
                     "Unable to expand Portfolio symbol exposure storage.",
                     build_time,
                     result,
                     error_message));
              }

            symbol_index =
               symbol_count;

            InitializeSymbolCandidate(
               symbol_index,
               active_positions[i].symbol,
               build_time,
               symbol_candidates[symbol_index]);

            symbol_count =
               new_size;
           }

         AggregateSymbol(
            active_positions[i],
            symbol_candidates[symbol_index]);
        }

      exposure_candidate.symbol_count =
         symbol_count;

      exposure_candidate.gross_volume =
         exposure_candidate.buy_volume+
         exposure_candidate.sell_volume;

      exposure_candidate.net_volume =
         exposure_candidate.buy_volume-
         exposure_candidate.sell_volume;

      exposure_candidate.gross_notional =
         exposure_candidate.buy_notional+
         exposure_candidate.sell_notional;

      const double signed_net_notional =
         exposure_candidate.buy_notional-
         exposure_candidate.sell_notional;

      const double absolute_net_notional =
         MathAbs(
            signed_net_notional);

      exposure_candidate.net_notional =
         absolute_net_notional;

      exposure_candidate.gross_exposure_percent =
         FTSPortfolioSafePercent(
            exposure_candidate.gross_notional,
            account_equity);

      exposure_candidate.net_exposure_percent =
         FTSPortfolioSafePercent(
            absolute_net_notional,
            account_equity);

      exposure_candidate.gross_exposure_class =
         FTSResolvePortfolioExposureClass(
            exposure_candidate.gross_exposure_percent,
            m_config.maximum_gross_exposure_percent);

      exposure_candidate.net_exposure_class =
         FTSResolvePortfolioExposureClass(
            exposure_candidate.net_exposure_percent,
            m_config.maximum_net_exposure_percent);

      exposure_candidate.gross_limit_breached =
         m_config.enforce_gross_exposure_limit &&
         exposure_candidate.gross_exposure_percent >
            m_config.maximum_gross_exposure_percent+
            FTS_PORTFOLIO_NUMERIC_EPSILON;

      exposure_candidate.net_limit_breached =
         m_config.enforce_net_exposure_limit &&
         exposure_candidate.net_exposure_percent >
            m_config.maximum_net_exposure_percent+
            FTS_PORTFOLIO_NUMERIC_EPSILON;

      FinalizeDirection(
         account_equity,
         buy_candidate);

      FinalizeDirection(
         account_equity,
         sell_candidate);

      exposure_candidate.direction_limit_breached =
         buy_candidate.limit_breached ||
         sell_candidate.limit_breached;

      exposure_candidate.symbol_limit_breached =
         false;

      exposure_candidate.concentration_limit_breached =
         false;

      exposure_candidate.largest_symbol_exposure_percent =
         0.0;

      exposure_candidate.largest_symbol =
         "";

      double largest_concentration_percent =
         0.0;

      for(int i = 0;
          i < symbol_count;
          i++)
        {
         FinalizeSymbol(
            account_equity,
            exposure_candidate.gross_notional,
            symbol_candidates[i]);

         if(symbol_candidates[i].exposure_percent >
            exposure_candidate.largest_symbol_exposure_percent)
           {
            exposure_candidate.largest_symbol_exposure_percent =
               symbol_candidates[i].exposure_percent;

            exposure_candidate.largest_symbol =
               symbol_candidates[i].symbol;
           }

         if(symbol_candidates[i].concentration_percent >
            largest_concentration_percent)
           {
            largest_concentration_percent =
               symbol_candidates[i].concentration_percent;
           }

         const bool symbol_exposure_breached =
            m_config.enforce_symbol_exposure_limit &&
            symbol_candidates[i].exposure_percent >
               m_config.maximum_symbol_exposure_percent+
               FTS_PORTFOLIO_NUMERIC_EPSILON;

         const bool concentration_breached =
            m_config.enforce_concentration_limit &&
            symbol_candidates[i].concentration_percent >
               m_config.maximum_concentration_percent+
               FTS_PORTFOLIO_NUMERIC_EPSILON;

         const bool symbol_position_breached =
            m_config.enforce_symbol_position_limit &&
            symbol_candidates[i].total_positions >
               m_config.maximum_symbol_positions;

         if(symbol_exposure_breached ||
            symbol_position_breached)
           {
            exposure_candidate.symbol_limit_breached =
               true;
           }

         if(concentration_breached)
           {
            exposure_candidate.concentration_limit_breached =
               true;
           }
        }

      exposure_candidate.concentration_class =
         FTSResolvePortfolioConcentrationClass(
            largest_concentration_percent,
            m_config.maximum_concentration_percent);

      exposure_candidate.valid =
         true;

      string exposure_error =
         "";

      if(!FTSValidatePortfolioExposureState(
            exposure_candidate,
            exposure_error))
        {
         ArrayFree(
            active_positions);

         ArrayFree(
            symbol_candidates);

         const ulong elapsed =
            (ulong)GetMicrosecondCount()-
            start_microseconds;

         m_statistics.cumulative_build_microseconds +=
            elapsed;

         if(elapsed >
            m_statistics.maximum_build_microseconds)
           {
            m_statistics.maximum_build_microseconds =
               elapsed;
           }

         return(
            RejectBuild(
               build_id,
               FTS_PORTFOLIO_EXPOSURE_BUILD_VALIDATION_FAILED,
               StringFormat(
                  "Aggregate Portfolio Exposure validation failed: %s",
                  exposure_error),
               build_time,
               result,
               error_message));
        }

      string direction_error =
         "";

      if(!FTSValidatePortfolioDirectionExposure(
            buy_candidate,
            direction_error))
        {
         ArrayFree(
            active_positions);

         ArrayFree(
            symbol_candidates);

         return(
            RejectBuild(
               build_id,
               FTS_PORTFOLIO_EXPOSURE_BUILD_VALIDATION_FAILED,
               StringFormat(
                  "Buy-direction Portfolio Exposure validation failed: %s",
                  direction_error),
               build_time,
               result,
               error_message));
        }

      direction_error =
         "";

      if(!FTSValidatePortfolioDirectionExposure(
            sell_candidate,
            direction_error))
        {
         ArrayFree(
            active_positions);

         ArrayFree(
            symbol_candidates);

         return(
            RejectBuild(
               build_id,
               FTS_PORTFOLIO_EXPOSURE_BUILD_VALIDATION_FAILED,
               StringFormat(
                  "Sell-direction Portfolio Exposure validation failed: %s",
                  direction_error),
               build_time,
               result,
               error_message));
        }

      for(int i = 0;
          i < symbol_count;
          i++)
        {
         string symbol_error =
            "";

         if(!FTSValidatePortfolioSymbolExposure(
               symbol_candidates[i],
               symbol_error))
           {
            ArrayFree(
               active_positions);

            ArrayFree(
               symbol_candidates);

            return(
               RejectBuild(
                  build_id,
                  FTS_PORTFOLIO_EXPOSURE_BUILD_VALIDATION_FAILED,
                  StringFormat(
                     "Symbol Portfolio Exposure validation failed for %s: %s",
                     symbol_candidates[i].symbol,
                     symbol_error),
                  build_time,
                  result,
                  error_message));
           }
        }

      m_exposure =
         exposure_candidate;

      m_buy_direction =
         buy_candidate;

      m_sell_direction =
         sell_candidate;

      ArrayFree(
         m_symbol_exposures);

      if(symbol_count > 0)
        {
         if(ArrayResize(
               m_symbol_exposures,
               symbol_count) !=
            symbol_count)
           {
            ArrayFree(
               active_positions);

            ArrayFree(
               symbol_candidates);

            return(
               RejectBuild(
                  build_id,
                  FTS_PORTFOLIO_EXPOSURE_BUILD_INTERNAL_ERROR,
                  "Unable to commit Portfolio symbol exposure storage.",
                  build_time,
                  result,
                  error_message));
           }

         for(int i = 0;
             i < symbol_count;
             i++)
           {
            m_symbol_exposures[i] =
               symbol_candidates[i];
           }
        }

      m_symbol_count =
         symbol_count;

      m_active_position_count =
         active_count;

      m_account_equity =
         account_equity;

      m_signed_net_notional =
         signed_net_notional;

      m_absolute_net_notional =
         absolute_net_notional;

      m_latest_build_time =
         build_time;

      m_exposure_available =
         true;

      const bool limit_breached =
         m_exposure.HasLimitBreach();

      if(m_exposure.gross_limit_breached)
         m_statistics.gross_limit_breaches++;

      if(m_exposure.net_limit_breached)
         m_statistics.net_limit_breaches++;

      if(m_exposure.symbol_limit_breached)
         m_statistics.symbol_limit_breaches++;

      if(m_exposure.direction_limit_breached)
         m_statistics.direction_limit_breaches++;

      if(m_exposure.concentration_limit_breached)
         m_statistics.concentration_limit_breaches++;

      if(limit_breached)
         m_statistics.latest_limit_breach_time =
            build_time;

      if(m_exposure.reconciliation_required)
         m_statistics.reconciliation_builds++;

      UpdatePeakStatistics(
         m_exposure,
         m_buy_direction,
         m_sell_direction,
         m_symbol_exposures,
         m_symbol_count,
         m_absolute_net_notional);

      const ulong elapsed_microseconds =
         (ulong)GetMicrosecondCount()-
         start_microseconds;

      m_statistics.cumulative_build_microseconds +=
         elapsed_microseconds;

      if(elapsed_microseconds >
         m_statistics.maximum_build_microseconds)
        {
         m_statistics.maximum_build_microseconds =
            elapsed_microseconds;
        }

      m_statistics.successful_builds++;

      if(active_count == 0)
         m_statistics.empty_portfolio_builds++;

      m_statistics.latest_build_time =
         build_time;

      m_statistics.latest_success_time =
         build_time;

      m_statistics.last_error =
         "";

      result.build_id =
         build_id;

      result.result =
         active_count == 0 ?
         FTS_PORTFOLIO_EXPOSURE_BUILD_EMPTY_PORTFOLIO :
         FTS_PORTFOLIO_EXPOSURE_BUILD_COMPLETED;

      result.source_position_count =
         active_count;

      result.aggregated_position_count =
         active_count;

      result.symbol_count =
         symbol_count;

      result.account_equity =
         account_equity;

      result.gross_notional =
         m_exposure.gross_notional;

      result.net_notional =
         m_exposure.net_notional;

      result.gross_exposure_percent =
         m_exposure.gross_exposure_percent;

      result.net_exposure_percent =
         m_exposure.net_exposure_percent;

      result.largest_symbol_exposure_percent =
         m_exposure.largest_symbol_exposure_percent;

      result.build_time =
         build_time;

      result.completed =
         true;

      result.empty_portfolio =
         active_count == 0;

      result.limit_breached =
         limit_breached;

      result.reconciliation_required =
         m_exposure.reconciliation_required;

      result.valid =
         true;

      result.largest_symbol =
         m_exposure.largest_symbol;

      result.message =
         active_count == 0 ?
         "Portfolio Exposure rebuild completed with no active positions." :
         StringFormat(
            "Portfolio Exposure rebuild completed for %d active positions across %d symbols.",
            active_count,
            symbol_count);

      string result_error =
         "";

      if(!FTSValidatePortfolioExposureBuildResult(
            result,
            result_error))
        {
         m_statistics.validation_failures++;
         m_statistics.failed_builds++;

         result.valid =
            false;

         result.error_message =
            result_error;

         m_statistics.last_error =
            result_error;

         error_message =
            result_error;

         ArrayFree(
            active_positions);

         ArrayFree(
            symbol_candidates);

         return(false);
        }

      ArrayFree(
         active_positions);

      ArrayFree(
         symbol_candidates);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return aggregate Portfolio Exposure.                           |
   //+------------------------------------------------------------------+
   bool GetPortfolioExposure(
      SFTSPortfolioExposureState &exposure,
      string                     &error_message)
     {
      exposure.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Exposure Engine is not initialized.";

         return(false);
        }

      if(!m_exposure_available)
        {
         error_message =
            "Portfolio Exposure has not been built.";

         return(false);
        }

      exposure =
         m_exposure;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return one symbol exposure.                                    |
   //+------------------------------------------------------------------+
   bool GetSymbolExposure(
      const string                   symbol,
      SFTSPortfolioSymbolExposure   &exposure,
      string                        &error_message)
     {
      exposure.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Exposure Engine is not initialized.";

         return(false);
        }

      if(!m_exposure_available)
        {
         error_message =
            "Portfolio Exposure has not been built.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Portfolio symbol exposure query cannot use an empty symbol.";

         return(false);
        }

      for(int i = 0;
          i < m_symbol_count;
          i++)
        {
         if(m_symbol_exposures[i].symbol ==
            symbol)
           {
            exposure =
               m_symbol_exposures[i];

            return(true);
           }
        }

      error_message =
         StringFormat(
            "No Portfolio symbol exposure exists for %s.",
            symbol);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return one directional exposure.                              |
   //+------------------------------------------------------------------+
   bool GetDirectionExposure(
      const ENUM_FTS_POSITION_DIRECTION direction,
      SFTSPortfolioDirectionExposure   &exposure,
      string                           &error_message)
     {
      exposure.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Exposure Engine is not initialized.";

         return(false);
        }

      if(!m_exposure_available)
        {
         error_message =
            "Portfolio Exposure has not been built.";

         return(false);
        }

      if(direction ==
         FTS_POSITION_DIRECTION_BUY)
        {
         exposure =
            m_buy_direction;

         return(true);
        }

      if(direction ==
         FTS_POSITION_DIRECTION_SELL)
        {
         exposure =
            m_sell_direction;

         return(true);
        }

      error_message =
         "Portfolio direction exposure query requires BUY or SELL.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Copy all symbol exposures.                                     |
   //+------------------------------------------------------------------+
   bool CopySymbolExposures(
      SFTSPortfolioSymbolExposure &exposures[],
      int                         &copied_count,
      string                      &error_message)
     {
      ArrayFree(
         exposures);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Exposure Engine is not initialized.";

         return(false);
        }

      if(!m_exposure_available)
        {
         error_message =
            "Portfolio Exposure has not been built.";

         return(false);
        }

      if(m_symbol_count == 0)
         return(true);

      if(ArrayResize(
            exposures,
            m_symbol_count) !=
         m_symbol_count)
        {
         error_message =
            "Unable to allocate Portfolio symbol exposure copy.";

         return(false);
        }

      for(int i = 0;
          i < m_symbol_count;
          i++)
        {
         exposures[i] =
            m_symbol_exposures[i];
        }

      copied_count =
         m_symbol_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return Exposure statistics.                                    |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSPortfolioExposureStatistics &statistics,
      string                          &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Exposure Engine is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      string validation_error =
         "";

      if(!FTSValidatePortfolioExposureStatistics(
            statistics,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build public Exposure snapshot.                               |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSPortfolioExposureSnapshot &snapshot,
      string                        &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Exposure Engine is not initialized.";

         return(false);
        }

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Portfolio Exposure snapshot time.";

         return(false);
        }

      snapshot.exposure =
         m_exposure;

      snapshot.buy_direction =
         m_buy_direction;

      snapshot.sell_direction =
         m_sell_direction;

      snapshot.symbol_count =
         m_symbol_count;

      snapshot.active_position_count =
         m_active_position_count;

      snapshot.account_equity =
         m_account_equity;

      snapshot.signed_net_notional =
         m_signed_net_notional;

      snapshot.absolute_net_notional =
         m_absolute_net_notional;

      if(m_buy_direction.exposure_percent >=
         m_sell_direction.exposure_percent)
        {
         snapshot.largest_direction_exposure_percent =
            m_buy_direction.exposure_percent;

         snapshot.largest_direction =
            m_buy_direction.position_count > 0 ?
            FTS_POSITION_DIRECTION_BUY :
            FTS_POSITION_DIRECTION_NONE;
        }
      else
        {
         snapshot.largest_direction_exposure_percent =
            m_sell_direction.exposure_percent;

         snapshot.largest_direction =
            FTS_POSITION_DIRECTION_SELL;
        }

      snapshot.initialization_time =
         m_initialization_time;

      snapshot.latest_build_time =
         m_latest_build_time;

      snapshot.snapshot_time =
         current_time;

      snapshot.build_count =
         m_statistics.successful_builds;

      snapshot.initialized =
         true;

      snapshot.exposure_available =
         m_exposure_available;

      snapshot.synchronized =
         m_exposure_available &&
         m_active_position_count ==
            m_exposure.active_positions &&
         m_symbol_count ==
            m_exposure.symbol_count;

      snapshot.limit_breached =
         m_exposure_available &&
         m_exposure.HasLimitBreach();

      snapshot.reconciliation_required =
         m_exposure_available &&
         m_exposure.reconciliation_required;

      snapshot.operational =
         snapshot.initialized &&
         snapshot.exposure_available &&
         snapshot.synchronized &&
         !snapshot.limit_breached &&
         !snapshot.reconciliation_required;

      snapshot.valid =
         true;

      snapshot.last_error =
         m_statistics.last_error;

      string validation_error =
         "";

      if(!FTSValidatePortfolioExposureSnapshot(
            snapshot,
            validation_error))
        {
         snapshot.operational =
            false;

         snapshot.valid =
            false;

         snapshot.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return scalar exposure values.                                 |
   //+------------------------------------------------------------------+
   double GrossNotional()
     {
      if(!m_exposure_available)
         return(0.0);

      return(m_exposure.gross_notional);
     }

   double NetNotional()
     {
      if(!m_exposure_available)
         return(0.0);

      return(m_exposure.net_notional);
     }

   double SignedNetNotional()
     {
      if(!m_exposure_available)
         return(0.0);

      return(m_signed_net_notional);
     }

   double GrossExposurePercent()
     {
      if(!m_exposure_available)
         return(0.0);

      return(m_exposure.gross_exposure_percent);
     }

   double NetExposurePercent()
     {
      if(!m_exposure_available)
         return(0.0);

      return(m_exposure.net_exposure_percent);
     }

   int SymbolCount()
     {
      return(m_symbol_count);
     }

   int ActivePositionCount()
     {
      return(m_active_position_count);
     }

   bool HasLimitBreach()
     {
      return(
         m_exposure_available &&
         m_exposure.HasLimitBreach());
     }

   bool ReconciliationRequired()
     {
      return(
         m_exposure_available &&
         m_exposure.reconciliation_required);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool IsExposureAvailable()
     {
      return(m_exposure_available);
     }

   //+------------------------------------------------------------------+
   //| Shut down Exposure Engine.                                     |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_config.SetDefaults();

      m_exposure.Reset();
      m_buy_direction.Reset();
      m_sell_direction.Reset();

      ArrayFree(
         m_symbol_exposures);

      m_statistics.Reset();

      m_next_build_id =
         1;

      m_account_equity =
         0.0;

      m_signed_net_notional =
         0.0;

      m_absolute_net_notional =
         0.0;

      m_initialization_time =
         0;

      m_latest_build_time =
         0;

      m_symbol_count =
         0;

      m_active_position_count =
         0;

      m_exposure_available =
         false;

      m_initialized =
         false;
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 21 Part 4 - Account, Equity, Margin and Drawdown Engine     |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Account refresh source.                                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_SOURCE
  {
   FTS_PORTFOLIO_ACCOUNT_REFRESH_NONE = 0,
   FTS_PORTFOLIO_ACCOUNT_REFRESH_BROKER,
   FTS_PORTFOLIO_ACCOUNT_REFRESH_INJECTED
  };

//+------------------------------------------------------------------+
//| Account refresh result classification.                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT
  {
   FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_NONE = 0,
   FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_COMPLETED,
   FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_COMPLETED_WITH_WARNING,
   FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_INVALID_INPUT,
   FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_CONNECTION_UNAVAILABLE,
   FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_ACCOUNT_UNAVAILABLE,
   FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_VALIDATION_FAILED,
   FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Deterministic account input contract.                             |
//+------------------------------------------------------------------+
struct SFTSPortfolioAccountInput
  {
   long login;

   string currency;
   string server;

   double balance;
   double equity;
   double credit;
   double profit;
   double margin;
   double free_margin;
   double margin_level_percent;

   datetime capture_time;

   bool connected;
   bool trade_allowed;
   bool valid;

   string source_description;
   string error_message;

   void Reset()
     {
      login =
         0;

      currency =
         "";

      server =
         "";

      balance =
         0.0;

      equity =
         0.0;

      credit =
         0.0;

      profit =
         0.0;

      margin =
         0.0;

      free_margin =
         0.0;

      margin_level_percent =
         0.0;

      capture_time =
         0;

      connected =
         false;

      trade_allowed =
         false;

      valid =
         false;

      source_description =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Account refresh operation result.                                |
//+------------------------------------------------------------------+
struct SFTSPortfolioAccountRefreshResult
  {
   ulong refresh_id;

   ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_SOURCE source;
   ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT result;

   double balance;
   double equity;
   double margin;
   double free_margin;

   double margin_usage_percent;
   double margin_level_percent;

   double balance_drawdown_percent;
   double equity_drawdown_percent;

   datetime refresh_time;

   bool completed;
   bool connection_available;
   bool trade_allowed;
   bool margin_limit_breached;
   bool free_margin_limit_breached;
   bool drawdown_limit_breached;
   bool capital_safety_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      refresh_id =
         0;

      source =
         FTS_PORTFOLIO_ACCOUNT_REFRESH_NONE;

      result =
         FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_NONE;

      balance =
         0.0;

      equity =
         0.0;

      margin =
         0.0;

      free_margin =
         0.0;

      margin_usage_percent =
         0.0;

      margin_level_percent =
         0.0;

      balance_drawdown_percent =
         0.0;

      equity_drawdown_percent =
         0.0;

      refresh_time =
         0;

      completed =
         false;

      connection_available =
         false;

      trade_allowed =
         false;

      margin_limit_breached =
         false;

      free_margin_limit_breached =
         false;

      drawdown_limit_breached =
         false;

      capital_safety_veto =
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
//| Account Engine statistics.                                       |
//+------------------------------------------------------------------+
struct SFTSPortfolioAccountStatistics
  {
   ulong refresh_attempts;
   ulong successful_refreshes;
   ulong warning_refreshes;
   ulong failed_refreshes;

   ulong broker_refresh_attempts;
   ulong injected_refresh_attempts;

   ulong invalid_input_rejections;
   ulong connection_failures;
   ulong account_data_failures;
   ulong validation_failures;
   ulong internal_failures;

   ulong margin_limit_breaches;
   ulong free_margin_limit_breaches;
   ulong drawdown_limit_breaches;
   ulong trade_disabled_observations;
   ulong disconnected_observations;

   double peak_balance;
   double peak_equity;

   double lowest_equity;
   double lowest_free_margin;
   double lowest_margin_level_percent;

   double maximum_balance_drawdown;
   double maximum_balance_drawdown_percent;

   double maximum_equity_drawdown;
   double maximum_equity_drawdown_percent;

   double peak_margin;
   double peak_margin_usage_percent;

   ulong cumulative_refresh_microseconds;
   ulong maximum_refresh_microseconds;

   datetime initialization_time;
   datetime latest_refresh_time;
   datetime latest_success_time;
   datetime latest_warning_time;
   datetime latest_failure_time;
   datetime latest_margin_breach_time;
   datetime latest_drawdown_breach_time;

   string last_error;

   void Reset()
     {
      refresh_attempts =
         0;

      successful_refreshes =
         0;

      warning_refreshes =
         0;

      failed_refreshes =
         0;

      broker_refresh_attempts =
         0;

      injected_refresh_attempts =
         0;

      invalid_input_rejections =
         0;

      connection_failures =
         0;

      account_data_failures =
         0;

      validation_failures =
         0;

      internal_failures =
         0;

      margin_limit_breaches =
         0;

      free_margin_limit_breaches =
         0;

      drawdown_limit_breaches =
         0;

      trade_disabled_observations =
         0;

      disconnected_observations =
         0;

      peak_balance =
         0.0;

      peak_equity =
         0.0;

      lowest_equity =
         0.0;

      lowest_free_margin =
         0.0;

      lowest_margin_level_percent =
         0.0;

      maximum_balance_drawdown =
         0.0;

      maximum_balance_drawdown_percent =
         0.0;

      maximum_equity_drawdown =
         0.0;

      maximum_equity_drawdown_percent =
         0.0;

      peak_margin =
         0.0;

      peak_margin_usage_percent =
         0.0;

      cumulative_refresh_microseconds =
         0;

      maximum_refresh_microseconds =
         0;

      initialization_time =
         0;

      latest_refresh_time =
         0;

      latest_success_time =
         0;

      latest_warning_time =
         0;

      latest_failure_time =
         0;

      latest_margin_breach_time =
         0;

      latest_drawdown_breach_time =
         0;

      last_error =
         "";
     }

   double RefreshSuccessRatePercent()
     {
      if(refresh_attempts == 0)
         return(0.0);

      return(
         (double)successful_refreshes/
         (double)refresh_attempts*
         100.0);
     }

   double AverageRefreshMicroseconds()
     {
      if(refresh_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_refresh_microseconds/
         (double)refresh_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Public Account Engine snapshot.                                  |
//+------------------------------------------------------------------+
struct SFTSPortfolioAccountSnapshot
  {
   SFTSPortfolioAccountState account;
   SFTSPortfolioMarginState margin;

   ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_SOURCE latest_source;

   ulong successful_refresh_count;

   datetime initialization_time;
   datetime latest_refresh_time;
   datetime snapshot_time;

   bool initialized;
   bool state_available;
   bool connected;
   bool trade_allowed;
   bool margin_limit_breached;
   bool free_margin_limit_breached;
   bool drawdown_limit_breached;
   bool capital_safety_veto;
   bool operational;
   bool valid;

   string last_error;

   void Reset()
     {
      account.Reset();
      margin.Reset();

      latest_source =
         FTS_PORTFOLIO_ACCOUNT_REFRESH_NONE;

      successful_refresh_count =
         0;

      initialization_time =
         0;

      latest_refresh_time =
         0;

      snapshot_time =
         0;

      initialized =
         false;

      state_available =
         false;

      connected =
         false;

      trade_allowed =
         false;

      margin_limit_breached =
         false;

      free_margin_limit_breached =
         false;

      drawdown_limit_breached =
         false;

      capital_safety_veto =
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
//| Convert refresh source to text.                                  |
//+------------------------------------------------------------------+
string FTSPortfolioAccountRefreshSourceToString(
   const ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_SOURCE source)
  {
   switch(source)
     {
      case FTS_PORTFOLIO_ACCOUNT_REFRESH_NONE:
         return("NONE");

      case FTS_PORTFOLIO_ACCOUNT_REFRESH_BROKER:
         return("BROKER");

      case FTS_PORTFOLIO_ACCOUNT_REFRESH_INJECTED:
         return("INJECTED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert refresh result to text.                                  |
//+------------------------------------------------------------------+
string FTSPortfolioAccountRefreshResultToString(
   const ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT result)
  {
   switch(result)
     {
      case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_NONE:
         return("NONE");

      case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_COMPLETED:
         return("COMPLETED");

      case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_COMPLETED_WITH_WARNING:
         return("COMPLETED_WITH_WARNING");

      case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_INVALID_INPUT:
         return("INVALID_INPUT");

      case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_CONNECTION_UNAVAILABLE:
         return("CONNECTION_UNAVAILABLE");

      case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_ACCOUNT_UNAVAILABLE:
         return("ACCOUNT_UNAVAILABLE");

      case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_VALIDATION_FAILED:
         return("VALIDATION_FAILED");

      case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Resolve margin classification.                                   |
//+------------------------------------------------------------------+
ENUM_FTS_PORTFOLIO_MARGIN_CLASS
FTSResolvePortfolioMarginClass(
   const double margin_usage_percent,
   const double configured_limit_percent)
  {
   if(!MathIsValidNumber(margin_usage_percent) ||
      margin_usage_percent <
         FTS_PORTFOLIO_NUMERIC_EPSILON)
     {
      return(
         FTS_PORTFOLIO_MARGIN_SAFE);
     }

   if(!MathIsValidNumber(configured_limit_percent) ||
      configured_limit_percent <=
         FTS_PORTFOLIO_NUMERIC_EPSILON)
     {
      return(
         FTS_PORTFOLIO_MARGIN_CRITICAL);
     }

   const double utilization =
      FTSPortfolioSafePercent(
         margin_usage_percent,
         configured_limit_percent);

   if(utilization < 50.0)
      return(FTS_PORTFOLIO_MARGIN_SAFE);

   if(utilization < 75.0)
      return(FTS_PORTFOLIO_MARGIN_ELEVATED);

   if(utilization < 100.0)
      return(FTS_PORTFOLIO_MARGIN_HIGH);

   return(FTS_PORTFOLIO_MARGIN_CRITICAL);
  }

//+------------------------------------------------------------------+
//| Validate injected account input.                                 |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioAccountInput(
   SFTSPortfolioAccountInput &account_input,
   string                    &error_message)
  {
   error_message =
      "";

   if(!account_input.valid)
     {
      error_message =
         "Portfolio account input is not marked valid.";

      return(false);
     }

   if(account_input.login <= 0 ||
      StringLen(account_input.currency) == 0)
     {
      error_message =
         "Portfolio account input identity is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(account_input.balance) ||
      !MathIsValidNumber(account_input.equity) ||
      !MathIsValidNumber(account_input.credit) ||
      !MathIsValidNumber(account_input.profit) ||
      !MathIsValidNumber(account_input.margin) ||
      !MathIsValidNumber(account_input.free_margin) ||
      !MathIsValidNumber(account_input.margin_level_percent))
     {
      error_message =
         "Portfolio account input contains invalid numeric values.";

      return(false);
     }

   if(account_input.balance < 0.0 ||
      account_input.equity < 0.0 ||
      account_input.credit < 0.0 ||
      account_input.margin < 0.0)
     {
      error_message =
         "Portfolio account input contains structurally negative values.";

      return(false);
     }

   if(account_input.margin_level_percent < 0.0)
     {
      error_message =
         "Portfolio account margin level cannot be negative.";

      return(false);
     }

   if(account_input.capture_time <= 0)
     {
      error_message =
         "Portfolio account input capture time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate account refresh result.                                 |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioAccountRefreshResult(
   SFTSPortfolioAccountRefreshResult &result,
   string                            &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Portfolio Account refresh result is not marked valid.";

      return(false);
     }

   if(result.refresh_id == 0 ||
      result.refresh_time <= 0)
     {
      error_message =
         "Portfolio Account refresh identity is invalid.";

      return(false);
     }

   if(result.source <=
         FTS_PORTFOLIO_ACCOUNT_REFRESH_NONE ||
      result.source >
         FTS_PORTFOLIO_ACCOUNT_REFRESH_INJECTED)
     {
      error_message =
         "Portfolio Account refresh source is invalid.";

      return(false);
     }

   if(result.result <=
         FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_NONE ||
      result.result >
         FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Portfolio Account refresh classification is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(result.balance) ||
      !MathIsValidNumber(result.equity) ||
      !MathIsValidNumber(result.margin) ||
      !MathIsValidNumber(result.free_margin) ||
      !MathIsValidNumber(result.margin_usage_percent) ||
      !MathIsValidNumber(result.margin_level_percent) ||
      !MathIsValidNumber(result.balance_drawdown_percent) ||
      !MathIsValidNumber(result.equity_drawdown_percent))
     {
      error_message =
         "Portfolio Account refresh result contains invalid numeric values.";

      return(false);
     }

   if(result.completed)
     {
      const bool successful_result =
         result.result ==
            FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_COMPLETED ||
         result.result ==
            FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_COMPLETED_WITH_WARNING;

      if(!successful_result)
        {
         error_message =
            "Completed Portfolio Account refresh has failure classification.";

         return(false);
        }
     }

   if((result.margin_limit_breached ||
       result.free_margin_limit_breached ||
       result.drawdown_limit_breached) &&
      !result.capital_safety_veto)
     {
      error_message =
         "Portfolio Account limit breach lacks capital-safety veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Account Engine statistics.                              |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioAccountStatistics(
   SFTSPortfolioAccountStatistics &statistics,
   string                         &error_message)
  {
   error_message =
      "";

   if(statistics.successful_refreshes+
      statistics.failed_refreshes >
      statistics.refresh_attempts)
     {
      error_message =
         "Portfolio Account refresh outcomes exceed attempts.";

      return(false);
     }

   if(statistics.warning_refreshes >
      statistics.successful_refreshes)
     {
      error_message =
         "Portfolio Account warning refreshes exceed successful refreshes.";

      return(false);
     }

   if(statistics.peak_balance < 0.0 ||
      statistics.peak_equity < 0.0 ||
      statistics.lowest_equity < 0.0 ||
      statistics.maximum_balance_drawdown < 0.0 ||
      statistics.maximum_balance_drawdown_percent < 0.0 ||
      statistics.maximum_equity_drawdown < 0.0 ||
      statistics.maximum_equity_drawdown_percent < 0.0 ||
      statistics.peak_margin < 0.0 ||
      statistics.peak_margin_usage_percent < 0.0)
     {
      error_message =
         "Portfolio Account statistical values are invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Account Engine snapshot.                                |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioAccountSnapshot(
   SFTSPortfolioAccountSnapshot &snapshot,
   string                       &error_message)
  {
   error_message =
      "";

   if(!snapshot.valid)
     {
      error_message =
         "Portfolio Account snapshot is not marked valid.";

      return(false);
     }

   if(snapshot.state_available)
     {
      if(!snapshot.initialized ||
         !snapshot.account.valid ||
         !snapshot.margin.valid ||
         snapshot.latest_source ==
            FTS_PORTFOLIO_ACCOUNT_REFRESH_NONE)
        {
         error_message =
            "Available Portfolio Account snapshot lacks valid state.";

         return(false);
        }
     }

   if(snapshot.operational)
     {
      if(!snapshot.initialized ||
         !snapshot.state_available ||
         !snapshot.connected ||
         !snapshot.trade_allowed ||
         snapshot.margin_limit_breached ||
         snapshot.free_margin_limit_breached ||
         snapshot.drawdown_limit_breached ||
         snapshot.capital_safety_veto)
        {
         error_message =
            "Operational Portfolio Account snapshot is inconsistent.";

         return(false);
        }
     }

   if((snapshot.margin_limit_breached ||
       snapshot.free_margin_limit_breached ||
       snapshot.drawdown_limit_breached) &&
      !snapshot.capital_safety_veto)
     {
      error_message =
         "Portfolio Account snapshot breach lacks capital-safety veto.";

      return(false);
     }

   if(snapshot.snapshot_time <= 0)
     {
      error_message =
         "Portfolio Account snapshot time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Portfolio Account, Equity, Margin and Drawdown Engine.           |
//+------------------------------------------------------------------+
class CFTSPortfolioAccountEngine
  {
private:
   SFTSPortfolioConfig             m_config;

   SFTSPortfolioAccountState       m_account;
   SFTSPortfolioMarginState        m_margin;
   SFTSPortfolioAccountStatistics  m_statistics;

   ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_SOURCE m_latest_source;

   ulong                           m_next_refresh_id;

   double                          m_peak_balance;
   double                          m_peak_equity;
   bool                            m_peak_restored;

   datetime                        m_initialization_time;
   datetime                        m_latest_refresh_time;

   bool                            m_state_available;
   bool                            m_initialized;

   //+------------------------------------------------------------------+
   //| Capture broker account values into common input contract.       |
   //+------------------------------------------------------------------+
   bool CaptureBrokerInput(
      SFTSPortfolioAccountInput &account_input,
      string                    &error_message)
     {
      account_input.Reset();

      error_message =
         "";

      const bool connected =
         (bool)TerminalInfoInteger(
            TERMINAL_CONNECTED);

      const long login =
         AccountInfoInteger(
            ACCOUNT_LOGIN);

      const string currency =
         AccountInfoString(
            ACCOUNT_CURRENCY);

      const string server =
         AccountInfoString(
            ACCOUNT_SERVER);

      if(login <= 0 ||
         StringLen(currency) == 0)
        {
         error_message =
            "Broker account identity is unavailable.";

         return(false);
        }

      account_input.login =
         login;

      account_input.currency =
         currency;

      account_input.server =
         server;

      account_input.balance =
         AccountInfoDouble(
            ACCOUNT_BALANCE);

      account_input.equity =
         AccountInfoDouble(
            ACCOUNT_EQUITY);

      account_input.credit =
         AccountInfoDouble(
            ACCOUNT_CREDIT);

      account_input.profit =
         AccountInfoDouble(
            ACCOUNT_PROFIT);

      account_input.margin =
         AccountInfoDouble(
            ACCOUNT_MARGIN);

      account_input.free_margin =
         AccountInfoDouble(
            ACCOUNT_MARGIN_FREE);

      account_input.margin_level_percent =
         AccountInfoDouble(
            ACCOUNT_MARGIN_LEVEL);

      account_input.capture_time =
         FTSPortfolioSafeCurrentTime();

      account_input.connected =
         connected;

      account_input.trade_allowed =
         (bool)AccountInfoInteger(
            ACCOUNT_TRADE_ALLOWED);

      account_input.valid =
         true;

      account_input.source_description =
         "MT5 broker account capture";

      account_input.error_message =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Calculate drawdown without allowing negative output.            |
   //+------------------------------------------------------------------+
   double CalculateDrawdown(
      const double peak_value,
      const double current_value)
     {
      if(!MathIsValidNumber(peak_value) ||
         !MathIsValidNumber(current_value) ||
         peak_value <= current_value)
        {
         return(0.0);
        }

      return(
         peak_value-
         current_value);
     }

   //+------------------------------------------------------------------+
   //| Build account state candidate.                                  |
   //+------------------------------------------------------------------+
   void BuildAccountCandidate(
      SFTSPortfolioAccountInput &account_input,
      const double               peak_balance,
      const double               peak_equity,
      SFTSPortfolioAccountState &candidate)
     {
      candidate.Reset();

      candidate.login =
         account_input.login;

      candidate.currency =
         account_input.currency;

      candidate.server =
         account_input.server;

      candidate.balance =
         account_input.balance;

      candidate.equity =
         account_input.equity;

      candidate.credit =
         account_input.credit;

      candidate.profit =
         account_input.profit;

      candidate.margin =
         account_input.margin;

      candidate.free_margin =
         account_input.free_margin;

      candidate.margin_level_percent =
         account_input.margin_level_percent;

      candidate.peak_balance =
         peak_balance;

      candidate.peak_equity =
         peak_equity;

      candidate.balance_drawdown =
         CalculateDrawdown(
            peak_balance,
            account_input.balance);

      candidate.balance_drawdown_percent =
         FTSPortfolioSafePercent(
            candidate.balance_drawdown,
            peak_balance);

      candidate.equity_drawdown =
         CalculateDrawdown(
            peak_equity,
            account_input.equity);

      candidate.equity_drawdown_percent =
         FTSPortfolioSafePercent(
            candidate.equity_drawdown,
            peak_equity);

      candidate.capture_time =
         account_input.capture_time;

      candidate.connected =
         account_input.connected;

      candidate.trade_allowed =
         account_input.trade_allowed;

      candidate.account_values_valid =
         true;

      candidate.valid =
         true;

      candidate.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Build margin-state candidate.                                   |
   //+------------------------------------------------------------------+
   void BuildMarginCandidate(
      SFTSPortfolioAccountInput &account_input,
      SFTSPortfolioMarginState  &candidate)
     {
      candidate.Reset();

      candidate.account_equity =
         account_input.equity;

      candidate.account_margin =
         account_input.margin;

      candidate.account_free_margin =
         account_input.free_margin;

      candidate.account_margin_level_percent =
         account_input.margin_level_percent;

      candidate.portfolio_margin =
         account_input.margin;

      candidate.margin_usage_percent =
         FTSPortfolioSafePercent(
            account_input.margin,
            account_input.equity);

      candidate.free_margin_percent =
         FTSPortfolioSafePercent(
            account_input.free_margin,
            account_input.equity);

      candidate.margin_class =
         FTSResolvePortfolioMarginClass(
            candidate.margin_usage_percent,
            m_config.maximum_margin_usage_percent);

      candidate.calculation_time =
         account_input.capture_time;

      candidate.margin_limit_breached =
         m_config.enforce_margin_limit &&
         candidate.margin_usage_percent >
            m_config.maximum_margin_usage_percent+
            FTS_PORTFOLIO_NUMERIC_EPSILON;

      candidate.free_margin_limit_breached =
         m_config.enforce_margin_limit &&
         account_input.margin >
            FTS_PORTFOLIO_NUMERIC_EPSILON &&
         account_input.margin_level_percent <
            m_config.minimum_free_margin_level_percent;

      candidate.valid =
         true;

      candidate.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Update statistics after a successful account refresh.           |
   //+------------------------------------------------------------------+
   void UpdateSuccessfulStatistics(
      SFTSPortfolioAccountState &account,
      SFTSPortfolioMarginState  &margin,
      const bool                 warning,
      const datetime             refresh_time)
     {
      m_statistics.successful_refreshes++;

      if(warning)
        {
         m_statistics.warning_refreshes++;

         m_statistics.latest_warning_time =
            refresh_time;
        }

      m_statistics.latest_refresh_time =
         refresh_time;

      m_statistics.latest_success_time =
         refresh_time;

      m_statistics.peak_balance =
         MathMax(
            m_statistics.peak_balance,
            account.peak_balance);

      m_statistics.peak_equity =
         MathMax(
            m_statistics.peak_equity,
            account.peak_equity);

      if(m_statistics.successful_refreshes == 1 ||
         account.equity <
            m_statistics.lowest_equity)
        {
         m_statistics.lowest_equity =
            account.equity;
        }

      if(m_statistics.successful_refreshes == 1 ||
         account.free_margin <
            m_statistics.lowest_free_margin)
        {
         m_statistics.lowest_free_margin =
            account.free_margin;
        }

      if(m_statistics.successful_refreshes == 1 ||
         account.margin_level_percent <
            m_statistics.lowest_margin_level_percent)
        {
         m_statistics.lowest_margin_level_percent =
            account.margin_level_percent;
        }

      if(account.balance_drawdown >
         m_statistics.maximum_balance_drawdown)
        {
         m_statistics.maximum_balance_drawdown =
            account.balance_drawdown;
        }

      if(account.balance_drawdown_percent >
         m_statistics.maximum_balance_drawdown_percent)
        {
         m_statistics.maximum_balance_drawdown_percent =
            account.balance_drawdown_percent;
        }

      if(account.equity_drawdown >
         m_statistics.maximum_equity_drawdown)
        {
         m_statistics.maximum_equity_drawdown =
            account.equity_drawdown;
        }

      if(account.equity_drawdown_percent >
         m_statistics.maximum_equity_drawdown_percent)
        {
         m_statistics.maximum_equity_drawdown_percent =
            account.equity_drawdown_percent;
        }

      if(margin.account_margin >
         m_statistics.peak_margin)
        {
         m_statistics.peak_margin =
            margin.account_margin;
        }

      if(margin.margin_usage_percent >
         m_statistics.peak_margin_usage_percent)
        {
         m_statistics.peak_margin_usage_percent =
            margin.margin_usage_percent;
        }

      if(margin.margin_limit_breached)
        {
         m_statistics.margin_limit_breaches++;

         m_statistics.latest_margin_breach_time =
            refresh_time;
        }

      if(margin.free_margin_limit_breached)
        {
         m_statistics.free_margin_limit_breaches++;

         m_statistics.latest_margin_breach_time =
            refresh_time;
        }

      if(account.equity_drawdown_percent >
         m_config.maximum_drawdown_percent+
         FTS_PORTFOLIO_NUMERIC_EPSILON)
        {
         m_statistics.drawdown_limit_breaches++;

         m_statistics.latest_drawdown_breach_time =
            refresh_time;
        }

      if(!account.trade_allowed)
         m_statistics.trade_disabled_observations++;

      if(!account.connected)
         m_statistics.disconnected_observations++;

      m_statistics.last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Record elapsed refresh processing time.                         |
   //+------------------------------------------------------------------+
   void RecordRefreshLatency(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      const ulong elapsed_microseconds =
         current_microseconds >= start_microseconds ?
         current_microseconds-start_microseconds :
         0;

      m_statistics.cumulative_refresh_microseconds +=
         elapsed_microseconds;

      if(elapsed_microseconds >
         m_statistics.maximum_refresh_microseconds)
        {
         m_statistics.maximum_refresh_microseconds =
            elapsed_microseconds;
        }
     }

   //+------------------------------------------------------------------+
   //| Build one rejected refresh result.                              |
   //+------------------------------------------------------------------+
   bool RejectRefresh(
      const ulong refresh_id,
      const ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_SOURCE source,
      const ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT result_code,
      const string message,
      const datetime refresh_time,
      SFTSPortfolioAccountRefreshResult &result,
      string &error_message)
     {
      result.Reset();

      result.refresh_id =
         refresh_id;

      result.source =
         source;

      result.result =
         result_code;

      result.refresh_time =
         refresh_time;

      result.completed =
         false;

      result.connection_available =
         false;

      result.trade_allowed =
         false;

      result.margin_limit_breached =
         false;

      result.free_margin_limit_breached =
         false;

      result.drawdown_limit_breached =
         false;

      result.capital_safety_veto =
         true;

      result.valid =
         true;

      result.message =
         message;

      result.error_message =
         message;

      m_statistics.failed_refreshes++;

      m_statistics.latest_failure_time =
         refresh_time;

      m_statistics.last_error =
         message;

      switch(result_code)
        {
         case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_INVALID_INPUT:
            m_statistics.invalid_input_rejections++;
            break;

         case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_CONNECTION_UNAVAILABLE:
            m_statistics.connection_failures++;
            break;

         case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_ACCOUNT_UNAVAILABLE:
            m_statistics.account_data_failures++;
            break;

         case FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_VALIDATION_FAILED:
            m_statistics.validation_failures++;
            break;

         default:
            m_statistics.internal_failures++;
            break;
        }

      error_message =
         message;

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Process common account input.                                   |
   //+------------------------------------------------------------------+
   bool ProcessInput(
      SFTSPortfolioAccountInput &account_input,
      const ENUM_FTS_PORTFOLIO_ACCOUNT_REFRESH_SOURCE source,
      SFTSPortfolioAccountRefreshResult &result,
      string &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Account Engine is not initialized.";

         return(false);
        }

      const datetime refresh_time =
         account_input.capture_time > 0 ?
         account_input.capture_time :
         FTSPortfolioSafeCurrentTime();

      if(refresh_time <= 0 ||
         m_next_refresh_id == 0)
        {
         error_message =
            "Unable to allocate Portfolio Account refresh identity.";

         m_statistics.internal_failures++;

         return(false);
        }

      const ulong refresh_id =
         m_next_refresh_id;

      m_next_refresh_id++;

      m_statistics.refresh_attempts++;

      if(source ==
         FTS_PORTFOLIO_ACCOUNT_REFRESH_BROKER)
        {
         m_statistics.broker_refresh_attempts++;
        }
      else
      if(source ==
         FTS_PORTFOLIO_ACCOUNT_REFRESH_INJECTED)
        {
         m_statistics.injected_refresh_attempts++;
        }

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      string input_error =
         "";

      if(!FTSValidatePortfolioAccountInput(
            account_input,
            input_error))
        {
         RecordRefreshLatency(
            start_microseconds);

         return(
            RejectRefresh(
               refresh_id,
               source,
               FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_INVALID_INPUT,
               StringFormat(
                  "Portfolio Account input is invalid: %s",
                  input_error),
               refresh_time,
               result,
               error_message));
        }

      double peak_balance_candidate =
         m_peak_balance;

      double peak_equity_candidate =
         m_peak_equity;

      // REM-P18-001: a peak restored via SetPeakState() (e.g. from a persisted source, after a restart)
      // must not be blindly overwritten by the first post-restart reading -- only a genuinely fresh
      // engine, with no restored peak, seeds the peak from its first observed reading.
      if(!m_state_available &&
         !m_peak_restored)
        {
         peak_balance_candidate =
            account_input.balance;

         peak_equity_candidate =
            account_input.equity;
        }
      else
        {
         if(account_input.balance >
            peak_balance_candidate)
           {
            peak_balance_candidate =
               account_input.balance;
           }

         if(account_input.equity >
            peak_equity_candidate)
           {
            peak_equity_candidate =
               account_input.equity;
           }
        }

      SFTSPortfolioAccountState account_candidate;

      BuildAccountCandidate(
         account_input,
         peak_balance_candidate,
         peak_equity_candidate,
         account_candidate);

      SFTSPortfolioMarginState margin_candidate;

      BuildMarginCandidate(
         account_input,
         margin_candidate);

      string account_error =
         "";

      if(!FTSValidatePortfolioAccountState(
            account_candidate,
            account_error))
        {
         RecordRefreshLatency(
            start_microseconds);

         return(
            RejectRefresh(
               refresh_id,
               source,
               FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_VALIDATION_FAILED,
               StringFormat(
                  "Portfolio Account state validation failed: %s",
                  account_error),
               refresh_time,
               result,
               error_message));
        }

      string margin_error =
         "";

      if(!FTSValidatePortfolioMarginState(
            margin_candidate,
            margin_error))
        {
         RecordRefreshLatency(
            start_microseconds);

         return(
            RejectRefresh(
               refresh_id,
               source,
               FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_VALIDATION_FAILED,
               StringFormat(
                  "Portfolio Margin state validation failed: %s",
                  margin_error),
               refresh_time,
               result,
               error_message));
        }

      const bool drawdown_limit_breached =
         m_config.enforce_drawdown_limit &&
         account_candidate.equity_drawdown_percent >
            m_config.maximum_drawdown_percent+
            FTS_PORTFOLIO_NUMERIC_EPSILON;

      const bool warning =
         !account_input.connected ||
         !account_input.trade_allowed ||
         margin_candidate.margin_limit_breached ||
         margin_candidate.free_margin_limit_breached ||
         drawdown_limit_breached;

      m_account =
         account_candidate;

      m_margin =
         margin_candidate;

      m_peak_balance =
         peak_balance_candidate;

      m_peak_equity =
         peak_equity_candidate;

      m_latest_source =
         source;

      m_latest_refresh_time =
         refresh_time;

      m_state_available =
         true;

      UpdateSuccessfulStatistics(
         m_account,
         m_margin,
         warning,
         refresh_time);

      RecordRefreshLatency(
         start_microseconds);

      result.refresh_id =
         refresh_id;

      result.source =
         source;

      result.result =
         warning ?
         FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_COMPLETED_WITH_WARNING :
         FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_COMPLETED;

      result.balance =
         m_account.balance;

      result.equity =
         m_account.equity;

      result.margin =
         m_account.margin;

      result.free_margin =
         m_account.free_margin;

      result.margin_usage_percent =
         m_margin.margin_usage_percent;

      result.margin_level_percent =
         m_account.margin_level_percent;

      result.balance_drawdown_percent =
         m_account.balance_drawdown_percent;

      result.equity_drawdown_percent =
         m_account.equity_drawdown_percent;

      result.refresh_time =
         refresh_time;

      result.completed =
         true;

      result.connection_available =
         m_account.connected;

      result.trade_allowed =
         m_account.trade_allowed;

      result.margin_limit_breached =
         m_margin.margin_limit_breached;

      result.free_margin_limit_breached =
         m_margin.free_margin_limit_breached;

      result.drawdown_limit_breached =
         drawdown_limit_breached;

      result.capital_safety_veto =
         result.margin_limit_breached ||
         result.free_margin_limit_breached ||
         result.drawdown_limit_breached ||
         !result.connection_available ||
         !result.trade_allowed;

      result.valid =
         true;

      result.message =
         warning ?
         "Portfolio Account refresh completed with one or more safety warnings." :
         "Portfolio Account refresh completed successfully.";

      result.error_message =
         "";

      string result_error =
         "";

      if(!FTSValidatePortfolioAccountRefreshResult(
            result,
            result_error))
        {
         m_statistics.validation_failures++;
         m_statistics.failed_refreshes++;

         result.valid =
            false;

         result.completed =
            false;

         result.capital_safety_veto =
            true;

         result.error_message =
            result_error;

         m_statistics.latest_failure_time =
            refresh_time;

         m_statistics.last_error =
            result_error;

         error_message =
            result_error;

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPortfolioAccountEngine()
     {
      m_config.SetDefaults();

      m_account.Reset();
      m_margin.Reset();
      m_statistics.Reset();

      m_latest_source =
         FTS_PORTFOLIO_ACCOUNT_REFRESH_NONE;

      m_next_refresh_id =
         1;

      m_peak_balance =
         0.0;

      m_peak_equity =
         0.0;

      m_peak_restored =
         false;

      m_initialization_time =
         0;

      m_latest_refresh_time =
         0;

      m_state_available =
         false;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize Account Engine.                                     |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSPortfolioConfig &configuration,
      string              &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Portfolio Account Engine is already initialized.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            StringFormat(
               "Portfolio Account configuration is invalid: %s",
               configuration_error);

         return(false);
        }

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Portfolio Account initialization time.";

         return(false);
        }

      m_config =
         configuration;

      m_account.Reset();
      m_margin.Reset();
      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_latest_source =
         FTS_PORTFOLIO_ACCOUNT_REFRESH_NONE;

      m_next_refresh_id =
         1;

      m_peak_balance =
         0.0;

      m_peak_equity =
         0.0;

      m_peak_restored =
         false;

      m_initialization_time =
         current_time;

      m_latest_refresh_time =
         0;

      m_state_available =
         false;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh from authoritative MT5 account values.                 |
   //+------------------------------------------------------------------+
   bool RefreshFromBroker(
      SFTSPortfolioAccountRefreshResult &result,
      string                            &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Account Engine is not initialized.";

         return(false);
        }

      SFTSPortfolioAccountInput account_input;
      account_input.Reset();

      string capture_error =
         "";

      if(!CaptureBrokerInput(
            account_input,
            capture_error))
        {
         const datetime current_time =
            FTSPortfolioSafeCurrentTime();

         if(m_next_refresh_id == 0)
           {
            error_message =
               "Portfolio Account refresh identifier overflow.";

            return(false);
           }

         const ulong refresh_id =
            m_next_refresh_id;

         m_next_refresh_id++;

         m_statistics.refresh_attempts++;
         m_statistics.broker_refresh_attempts++;

         return(
            RejectRefresh(
               refresh_id,
               FTS_PORTFOLIO_ACCOUNT_REFRESH_BROKER,
               FTS_PORTFOLIO_ACCOUNT_REFRESH_RESULT_ACCOUNT_UNAVAILABLE,
               capture_error,
               current_time,
               result,
               error_message));
        }

      return(
         ProcessInput(
            account_input,
            FTS_PORTFOLIO_ACCOUNT_REFRESH_BROKER,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Refresh from deterministic injected values.                    |
   //+------------------------------------------------------------------+
   bool RefreshInjected(
      SFTSPortfolioAccountInput         &account_input,
      SFTSPortfolioAccountRefreshResult &result,
      string                            &error_message)
     {
      return(
         ProcessInput(
            account_input,
            FTS_PORTFOLIO_ACCOUNT_REFRESH_INJECTED,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return current account state.                                  |
   //+------------------------------------------------------------------+
   bool GetAccountState(
      SFTSPortfolioAccountState &account,
      string                    &error_message)
     {
      account.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Account Engine is not initialized.";

         return(false);
        }

      if(!m_state_available)
        {
         error_message =
            "Portfolio Account state is not available.";

         return(false);
        }

      account =
         m_account;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return current margin state.                                   |
   //+------------------------------------------------------------------+
   bool GetMarginState(
      SFTSPortfolioMarginState &margin,
      string                   &error_message)
     {
      margin.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Account Engine is not initialized.";

         return(false);
        }

      if(!m_state_available)
        {
         error_message =
            "Portfolio Margin state is not available.";

         return(false);
        }

      margin =
         m_margin;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return Account Engine statistics.                              |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSPortfolioAccountStatistics &statistics,
      string                         &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Account Engine is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      string validation_error =
         "";

      if(!FTSValidatePortfolioAccountStatistics(
            statistics,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build public Account Engine snapshot.                          |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSPortfolioAccountSnapshot &snapshot,
      string                       &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Account Engine is not initialized.";

         return(false);
        }

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Portfolio Account snapshot time.";

         return(false);
        }

      snapshot.account =
         m_account;

      snapshot.margin =
         m_margin;

      snapshot.latest_source =
         m_latest_source;

      snapshot.successful_refresh_count =
         m_statistics.successful_refreshes;

      snapshot.initialization_time =
         m_initialization_time;

      snapshot.latest_refresh_time =
         m_latest_refresh_time;

      snapshot.snapshot_time =
         current_time;

      snapshot.initialized =
         true;

      snapshot.state_available =
         m_state_available;

      snapshot.connected =
         m_state_available &&
         m_account.connected;

      snapshot.trade_allowed =
         m_state_available &&
         m_account.trade_allowed;

      snapshot.margin_limit_breached =
         m_state_available &&
         m_margin.margin_limit_breached;

      snapshot.free_margin_limit_breached =
         m_state_available &&
         m_margin.free_margin_limit_breached;

      snapshot.drawdown_limit_breached =
         m_state_available &&
         m_config.enforce_drawdown_limit &&
         m_account.equity_drawdown_percent >
            m_config.maximum_drawdown_percent+
            FTS_PORTFOLIO_NUMERIC_EPSILON;

      snapshot.capital_safety_veto =
         !snapshot.state_available ||
         !snapshot.connected ||
         !snapshot.trade_allowed ||
         snapshot.margin_limit_breached ||
         snapshot.free_margin_limit_breached ||
         snapshot.drawdown_limit_breached;

      snapshot.operational =
         snapshot.initialized &&
         snapshot.state_available &&
         snapshot.connected &&
         snapshot.trade_allowed &&
         !snapshot.margin_limit_breached &&
         !snapshot.free_margin_limit_breached &&
         !snapshot.drawdown_limit_breached &&
         !snapshot.capital_safety_veto;

      snapshot.valid =
         true;

      snapshot.last_error =
         m_statistics.last_error;

      string validation_error =
         "";

      if(!FTSValidatePortfolioAccountSnapshot(
            snapshot,
            validation_error))
        {
         snapshot.operational =
            false;

         snapshot.valid =
            false;

         snapshot.capital_safety_veto =
            true;

         snapshot.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Scalar account queries.                                        |
   //+------------------------------------------------------------------+
   double Balance()
     {
      if(!m_state_available)
         return(0.0);

      return(m_account.balance);
     }

   double Equity()
     {
      if(!m_state_available)
         return(0.0);

      return(m_account.equity);
     }

   double Margin()
     {
      if(!m_state_available)
         return(0.0);

      return(m_account.margin);
     }

   double FreeMargin()
     {
      if(!m_state_available)
         return(0.0);

      return(m_account.free_margin);
     }

   double MarginLevelPercent()
     {
      if(!m_state_available)
         return(0.0);

      return(m_account.margin_level_percent);
     }

   double MarginUsagePercent()
     {
      if(!m_state_available)
         return(0.0);

      return(m_margin.margin_usage_percent);
     }

   double BalanceDrawdownPercent()
     {
      if(!m_state_available)
         return(0.0);

      return(m_account.balance_drawdown_percent);
     }

   double EquityDrawdownPercent()
     {
      if(!m_state_available)
         return(0.0);

      return(m_account.equity_drawdown_percent);
     }

   double PeakBalance()
     {
      return(m_peak_balance);
     }

   double PeakEquity()
     {
      return(m_peak_equity);
     }

   //+------------------------------------------------------------------+
   //| Override peak state for persistence restoration (REM-P18-001).  |
   //| Mirrors CFTSRiskAccountStateProvider::SetPeakState() -- lets a  |
   //| caller that has read a historical peak from a persisted source  |
   //| restore it after Initialize(), so the drawdown-equity veto does |
   //| not silently lose its protective memory across a restart.      |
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
            "Portfolio Account Engine is not initialized.";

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
            "Portfolio peak-state override is invalid.";

         return(false);
        }

      m_peak_balance =
         peak_balance;

      m_peak_equity =
         peak_equity;

      m_peak_restored =
         true;

      return(true);
     }

   bool HasMarginLimitBreach()
     {
      return(
         m_state_available &&
         (m_margin.margin_limit_breached ||
          m_margin.free_margin_limit_breached));
     }

   bool HasDrawdownLimitBreach()
     {
      return(
         m_state_available &&
         m_config.enforce_drawdown_limit &&
         m_account.equity_drawdown_percent >
            m_config.maximum_drawdown_percent+
            FTS_PORTFOLIO_NUMERIC_EPSILON);
     }

   bool CapitalSafetyVeto()
     {
      if(!m_state_available)
         return(true);

      return(
         !m_account.connected ||
         !m_account.trade_allowed ||
         HasMarginLimitBreach() ||
         HasDrawdownLimitBreach());
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool IsStateAvailable()
     {
      return(m_state_available);
     }

   //+------------------------------------------------------------------+
   //| Shut down Account Engine.                                      |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_config.SetDefaults();

      m_account.Reset();
      m_margin.Reset();
      m_statistics.Reset();

      m_latest_source =
         FTS_PORTFOLIO_ACCOUNT_REFRESH_NONE;

      m_next_refresh_id =
         1;

      m_peak_balance =
         0.0;

      m_peak_equity =
         0.0;

      m_peak_restored =
         false;

      m_initialization_time =
         0;

      m_latest_refresh_time =
         0;

      m_state_available =
         false;

      m_initialized =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Phase 21 Part 5 - Portfolio Limit and Safety Coordinator         |
//+------------------------------------------------------------------+

#define FTS_PORTFOLIO_LIMIT_WARNING_UTILIZATION_PERCENT 80.0

//+------------------------------------------------------------------+
//| Aggregate portfolio safety classification.                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_SAFETY_STATUS
  {
   FTS_PORTFOLIO_SAFETY_UNKNOWN = 0,
   FTS_PORTFOLIO_SAFETY_CLEAR,
   FTS_PORTFOLIO_SAFETY_WARNING,
   FTS_PORTFOLIO_SAFETY_BREACHED,
   FTS_PORTFOLIO_SAFETY_VETO,
   FTS_PORTFOLIO_SAFETY_FAILED
  };

//+------------------------------------------------------------------+
//| Limit-coordinator evaluation result.                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_COORDINATOR_RESULT
  {
   FTS_PORTFOLIO_COORDINATOR_RESULT_NONE = 0,
   FTS_PORTFOLIO_COORDINATOR_RESULT_COMPLETED,
   FTS_PORTFOLIO_COORDINATOR_RESULT_COMPLETED_WITH_WARNING,
   FTS_PORTFOLIO_COORDINATOR_RESULT_COMPLETED_WITH_VETO,
   FTS_PORTFOLIO_COORDINATOR_RESULT_ACCOUNT_UNAVAILABLE,
   FTS_PORTFOLIO_COORDINATOR_RESULT_EXPOSURE_UNAVAILABLE,
   FTS_PORTFOLIO_COORDINATOR_RESULT_VALIDATION_FAILED,
   FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Public portfolio safety decision.                                |
//+------------------------------------------------------------------+
struct SFTSPortfolioSafetyDecision
  {
   ulong decision_id;

   ENUM_FTS_PORTFOLIO_SAFETY_STATUS safety_status;
   ENUM_FTS_PORTFOLIO_COORDINATOR_RESULT result;

   int evaluation_count;
   int warning_count;
   int breach_count;
   int veto_count;

   double account_equity;
   double gross_exposure_percent;
   double net_exposure_percent;
   double margin_usage_percent;
   double equity_drawdown_percent;
   double largest_symbol_exposure_percent;
   double largest_direction_exposure_percent;
   double maximum_concentration_percent;

   datetime decision_time;

   bool account_available;
   bool exposure_available;
   bool connected;
   bool trade_allowed;
   bool reconciliation_required;
   bool limit_warning;
   bool limit_breached;
   bool capital_safety_veto;
   bool completed;
   bool valid;

   string primary_reason;
   string message;
   string error_message;

   void Reset()
     {
      decision_id =
         0;

      safety_status =
         FTS_PORTFOLIO_SAFETY_UNKNOWN;

      result =
         FTS_PORTFOLIO_COORDINATOR_RESULT_NONE;

      evaluation_count =
         0;

      warning_count =
         0;

      breach_count =
         0;

      veto_count =
         0;

      account_equity =
         0.0;

      gross_exposure_percent =
         0.0;

      net_exposure_percent =
         0.0;

      margin_usage_percent =
         0.0;

      equity_drawdown_percent =
         0.0;

      largest_symbol_exposure_percent =
         0.0;

      largest_direction_exposure_percent =
         0.0;

      maximum_concentration_percent =
         0.0;

      decision_time =
         0;

      account_available =
         false;

      exposure_available =
         false;

      connected =
         false;

      trade_allowed =
         false;

      reconciliation_required =
         false;

      limit_warning =
         false;

      limit_breached =
         false;

      capital_safety_veto =
         true;

      completed =
         false;

      valid =
         false;

      primary_reason =
         "";

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Portfolio Limit Coordinator statistics.                          |
//+------------------------------------------------------------------+
struct SFTSPortfolioLimitCoordinatorStatistics
  {
   ulong evaluation_attempts;
   ulong successful_evaluations;
   ulong warning_evaluations;
   ulong breached_evaluations;
   ulong veto_evaluations;
   ulong failed_evaluations;

   ulong account_unavailable_failures;
   ulong exposure_unavailable_failures;
   ulong validation_failures;
   ulong internal_failures;

   ulong connection_vetoes;
   ulong trade_permission_vetoes;
   ulong reconciliation_vetoes;

   ulong position_limit_vetoes;
   ulong symbol_position_limit_vetoes;
   ulong gross_exposure_vetoes;
   ulong net_exposure_vetoes;
   ulong symbol_exposure_vetoes;
   ulong direction_exposure_vetoes;
   ulong margin_usage_vetoes;
   ulong free_margin_level_vetoes;
   ulong drawdown_vetoes;
   ulong concentration_vetoes;

   ulong total_limit_records;
   ulong total_warning_records;
   ulong total_breach_records;
   ulong total_veto_records;

   ulong cumulative_evaluation_microseconds;
   ulong maximum_evaluation_microseconds;

   datetime initialization_time;
   datetime latest_evaluation_time;
   datetime latest_warning_time;
   datetime latest_breach_time;
   datetime latest_veto_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      evaluation_attempts =
         0;

      successful_evaluations =
         0;

      warning_evaluations =
         0;

      breached_evaluations =
         0;

      veto_evaluations =
         0;

      failed_evaluations =
         0;

      account_unavailable_failures =
         0;

      exposure_unavailable_failures =
         0;

      validation_failures =
         0;

      internal_failures =
         0;

      connection_vetoes =
         0;

      trade_permission_vetoes =
         0;

      reconciliation_vetoes =
         0;

      position_limit_vetoes =
         0;

      symbol_position_limit_vetoes =
         0;

      gross_exposure_vetoes =
         0;

      net_exposure_vetoes =
         0;

      symbol_exposure_vetoes =
         0;

      direction_exposure_vetoes =
         0;

      margin_usage_vetoes =
         0;

      free_margin_level_vetoes =
         0;

      drawdown_vetoes =
         0;

      concentration_vetoes =
         0;

      total_limit_records =
         0;

      total_warning_records =
         0;

      total_breach_records =
         0;

      total_veto_records =
         0;

      cumulative_evaluation_microseconds =
         0;

      maximum_evaluation_microseconds =
         0;

      initialization_time =
         0;

      latest_evaluation_time =
         0;

      latest_warning_time =
         0;

      latest_breach_time =
         0;

      latest_veto_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }

   double SuccessRatePercent()
     {
      if(evaluation_attempts == 0)
         return(0.0);

      return(
         (double)successful_evaluations/
         (double)evaluation_attempts*
         100.0);
     }

   double AverageEvaluationMicroseconds()
     {
      if(evaluation_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_evaluation_microseconds/
         (double)evaluation_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Public Portfolio Limit Coordinator snapshot.                     |
//+------------------------------------------------------------------+
struct SFTSPortfolioLimitCoordinatorSnapshot
  {
   SFTSPortfolioSafetyDecision decision;

   int evaluation_count;
   int warning_count;
   int breach_count;
   int veto_count;

   datetime initialization_time;
   datetime latest_evaluation_time;
   datetime snapshot_time;

   ulong successful_evaluation_count;

   bool initialized;
   bool decision_available;
   bool account_synchronized;
   bool exposure_synchronized;
   bool capital_safety_veto;
   bool operational;
   bool valid;

   string last_error;

   void Reset()
     {
      decision.Reset();

      evaluation_count =
         0;

      warning_count =
         0;

      breach_count =
         0;

      veto_count =
         0;

      initialization_time =
         0;

      latest_evaluation_time =
         0;

      snapshot_time =
         0;

      successful_evaluation_count =
         0;

      initialized =
         false;

      decision_available =
         false;

      account_synchronized =
         false;

      exposure_synchronized =
         false;

      capital_safety_veto =
         true;

      operational =
         false;

      valid =
         false;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Convert safety status to text.                                   |
//+------------------------------------------------------------------+
string FTSPortfolioSafetyStatusToString(
   const ENUM_FTS_PORTFOLIO_SAFETY_STATUS status)
  {
   switch(status)
     {
      case FTS_PORTFOLIO_SAFETY_UNKNOWN:
         return("UNKNOWN");

      case FTS_PORTFOLIO_SAFETY_CLEAR:
         return("CLEAR");

      case FTS_PORTFOLIO_SAFETY_WARNING:
         return("WARNING");

      case FTS_PORTFOLIO_SAFETY_BREACHED:
         return("BREACHED");

      case FTS_PORTFOLIO_SAFETY_VETO:
         return("VETO");

      case FTS_PORTFOLIO_SAFETY_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert coordinator result to text.                              |
//+------------------------------------------------------------------+
string FTSPortfolioCoordinatorResultToString(
   const ENUM_FTS_PORTFOLIO_COORDINATOR_RESULT result)
  {
   switch(result)
     {
      case FTS_PORTFOLIO_COORDINATOR_RESULT_NONE:
         return("NONE");

      case FTS_PORTFOLIO_COORDINATOR_RESULT_COMPLETED:
         return("COMPLETED");

      case FTS_PORTFOLIO_COORDINATOR_RESULT_COMPLETED_WITH_WARNING:
         return("COMPLETED_WITH_WARNING");

      case FTS_PORTFOLIO_COORDINATOR_RESULT_COMPLETED_WITH_VETO:
         return("COMPLETED_WITH_VETO");

      case FTS_PORTFOLIO_COORDINATOR_RESULT_ACCOUNT_UNAVAILABLE:
         return("ACCOUNT_UNAVAILABLE");

      case FTS_PORTFOLIO_COORDINATOR_RESULT_EXPOSURE_UNAVAILABLE:
         return("EXPOSURE_UNAVAILABLE");

      case FTS_PORTFOLIO_COORDINATOR_RESULT_VALIDATION_FAILED:
         return("VALIDATION_FAILED");

      case FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate portfolio safety decision.                              |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioSafetyDecision(
   SFTSPortfolioSafetyDecision &decision,
   string                      &error_message)
  {
   error_message =
      "";

   if(!decision.valid)
     {
      error_message =
         "Portfolio safety decision is not marked valid.";

      return(false);
     }

   if(decision.decision_id == 0 ||
      decision.decision_time <= 0)
     {
      error_message =
         "Portfolio safety decision identity is invalid.";

      return(false);
     }

   if(decision.safety_status <=
         FTS_PORTFOLIO_SAFETY_UNKNOWN ||
      decision.safety_status >
         FTS_PORTFOLIO_SAFETY_FAILED)
     {
      error_message =
         "Portfolio safety status is invalid.";

      return(false);
     }

   if(decision.result <=
         FTS_PORTFOLIO_COORDINATOR_RESULT_NONE ||
      decision.result >
         FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Portfolio coordinator result is invalid.";

      return(false);
     }

   if(decision.evaluation_count < 0 ||
      decision.warning_count < 0 ||
      decision.breach_count < 0 ||
      decision.veto_count < 0 ||
      decision.warning_count >
         decision.evaluation_count ||
      decision.breach_count >
         decision.evaluation_count ||
      decision.veto_count >
         decision.evaluation_count)
     {
      error_message =
         "Portfolio safety decision counts are inconsistent.";

      return(false);
     }

   if(!MathIsValidNumber(decision.account_equity) ||
      !MathIsValidNumber(decision.gross_exposure_percent) ||
      !MathIsValidNumber(decision.net_exposure_percent) ||
      !MathIsValidNumber(decision.margin_usage_percent) ||
      !MathIsValidNumber(decision.equity_drawdown_percent) ||
      !MathIsValidNumber(
         decision.largest_symbol_exposure_percent) ||
      !MathIsValidNumber(
         decision.largest_direction_exposure_percent) ||
      !MathIsValidNumber(
         decision.maximum_concentration_percent))
     {
      error_message =
         "Portfolio safety decision contains invalid numeric values.";

      return(false);
     }

   if(decision.completed &&
      (!decision.account_available ||
       !decision.exposure_available))
     {
      error_message =
         "Completed Portfolio decision lacks required source state.";

      return(false);
     }

   if(decision.capital_safety_veto &&
      decision.safety_status !=
         FTS_PORTFOLIO_SAFETY_VETO &&
      decision.safety_status !=
         FTS_PORTFOLIO_SAFETY_FAILED)
     {
      error_message =
         "Portfolio capital-safety veto has inconsistent status.";

      return(false);
     }

   if(!decision.capital_safety_veto &&
      (decision.veto_count > 0 ||
       !decision.connected ||
       !decision.trade_allowed ||
       decision.reconciliation_required))
     {
      error_message =
         "Portfolio non-veto decision contains a veto condition.";

      return(false);
     }

   if(decision.limit_breached &&
      decision.breach_count == 0)
     {
      error_message =
         "Portfolio breach flag lacks breach records.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate coordinator statistics.                                 |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioLimitCoordinatorStatistics(
   SFTSPortfolioLimitCoordinatorStatistics &statistics,
   string                                  &error_message)
  {
   error_message =
      "";

   if(statistics.successful_evaluations+
      statistics.failed_evaluations >
      statistics.evaluation_attempts)
     {
      error_message =
         "Portfolio coordinator outcomes exceed attempts.";

      return(false);
     }

   if(statistics.warning_evaluations >
         statistics.successful_evaluations ||
      statistics.breached_evaluations >
         statistics.successful_evaluations ||
      statistics.veto_evaluations >
         statistics.successful_evaluations)
     {
      error_message =
         "Portfolio coordinator classifications exceed successful evaluations.";

      return(false);
     }

   if(statistics.total_warning_records >
         statistics.total_limit_records ||
      statistics.total_breach_records >
         statistics.total_limit_records ||
      statistics.total_veto_records >
         statistics.total_limit_records)
     {
      error_message =
         "Portfolio coordinator record counts are inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate coordinator snapshot.                                   |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioLimitCoordinatorSnapshot(
   SFTSPortfolioLimitCoordinatorSnapshot &snapshot,
   string                                &error_message)
  {
   error_message =
      "";

   if(!snapshot.valid)
     {
      error_message =
         "Portfolio Limit Coordinator snapshot is not marked valid.";

      return(false);
     }

   if(snapshot.decision_available &&
      (!snapshot.initialized ||
       !snapshot.decision.valid))
     {
      error_message =
         "Available Portfolio safety decision is invalid.";

      return(false);
     }

   if(snapshot.operational)
     {
      if(!snapshot.initialized ||
         !snapshot.decision_available ||
         !snapshot.account_synchronized ||
         !snapshot.exposure_synchronized ||
         snapshot.capital_safety_veto)
        {
         error_message =
            "Operational Portfolio Limit Coordinator snapshot is inconsistent.";

         return(false);
        }
     }

   if(snapshot.snapshot_time <= 0)
     {
      error_message =
         "Portfolio Limit Coordinator snapshot time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Portfolio-wide limit and capital-safety coordinator.             |
//+------------------------------------------------------------------+
class CFTSPortfolioLimitCoordinator
  {
private:
   SFTSPortfolioConfig                      m_config;
   SFTSPortfolioSafetyDecision              m_latest_decision;
   SFTSPortfolioLimitEvaluation             m_latest_evaluations[];
   SFTSPortfolioLimitCoordinatorStatistics  m_statistics;

   ulong                                    m_next_decision_id;
   ulong                                    m_next_evaluation_id;

   datetime                                 m_initialization_time;
   datetime                                 m_latest_evaluation_time;

   int                                      m_latest_evaluation_count;

   bool                                     m_decision_available;
   bool                                     m_initialized;

   //+------------------------------------------------------------------+
   //| Record evaluation latency.                                      |
   //+------------------------------------------------------------------+
   void RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      const ulong elapsed_microseconds =
         current_microseconds >= start_microseconds ?
         current_microseconds-start_microseconds :
         0;

      m_statistics.cumulative_evaluation_microseconds +=
         elapsed_microseconds;

      if(elapsed_microseconds >
         m_statistics.maximum_evaluation_microseconds)
        {
         m_statistics.maximum_evaluation_microseconds =
            elapsed_microseconds;
        }
     }

   //+------------------------------------------------------------------+
   //| Resolve warning threshold.                                      |
   //+------------------------------------------------------------------+
   double WarningThreshold(
      const double limit_value)
     {
      if(!MathIsValidNumber(limit_value) ||
         limit_value <=
            FTS_PORTFOLIO_NUMERIC_EPSILON)
         return(0.0);

      return(
         limit_value*
         FTS_PORTFOLIO_LIMIT_WARNING_UTILIZATION_PERCENT/
         100.0);
     }

   //+------------------------------------------------------------------+
   //| Append one limit evaluation.                                    |
   //+------------------------------------------------------------------+
   bool AddEvaluation(
      SFTSPortfolioLimitEvaluation &evaluations[],
      int                          &evaluation_count,
      const ENUM_FTS_PORTFOLIO_LIMIT_TYPE limit_type,
      const string                  symbol,
      const ENUM_FTS_POSITION_DIRECTION direction,
      const double                  observed_value,
      const double                  limit_value,
      const bool                    enabled,
      const bool                    force_veto,
      const string                  message_prefix,
      string                       &error_message)
     {
      error_message =
         "";

      if(m_next_evaluation_id == 0)
        {
         error_message =
            "Portfolio limit evaluation identifier overflow.";

         return(false);
        }

      if(!MathIsValidNumber(observed_value) ||
         !MathIsValidNumber(limit_value))
        {
         error_message =
            "Portfolio limit evaluation contains invalid numeric values.";

         return(false);
        }

      double warning_value =
         WarningThreshold(
            limit_value);

      bool breached =
         false;

      bool warning =
         false;

      if(limit_type ==
         FTS_PORTFOLIO_LIMIT_RECONCILIATION)
        {
         warning_value =
            0.0;

         breached =
            observed_value >
               FTS_PORTFOLIO_NUMERIC_EPSILON;

         warning =
            false;
        }
      else
      if(limit_type ==
         FTS_PORTFOLIO_LIMIT_FREE_MARGIN_LEVEL)
        {
         breached =
            enabled &&
            observed_value <
               limit_value;

         warning =
            enabled &&
            !breached &&
            observed_value <
               limit_value*
               1.20;
        }
      else
        {
         breached =
            enabled &&
            observed_value >
               limit_value+
               FTS_PORTFOLIO_NUMERIC_EPSILON;

         warning =
            enabled &&
            !breached &&
            limit_value >
               FTS_PORTFOLIO_NUMERIC_EPSILON &&
            observed_value >=
               warning_value;
        }

      const bool veto =
         force_veto ||
         (enabled && breached);

      ENUM_FTS_PORTFOLIO_LIMIT_RESULT result_code =
         FTS_PORTFOLIO_LIMIT_RESULT_WITHIN_LIMIT;

      if(veto)
        {
         result_code =
            FTS_PORTFOLIO_LIMIT_RESULT_VETO;
        }
      else
      if(breached)
        {
         result_code =
            FTS_PORTFOLIO_LIMIT_RESULT_BREACHED;
        }
      else
      if(warning)
        {
         result_code =
            FTS_PORTFOLIO_LIMIT_RESULT_WARNING;
        }

      const int new_size =
         evaluation_count+
         1;

      if(ArrayResize(
            evaluations,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Portfolio limit-evaluation storage.";

         return(false);
        }

      SFTSPortfolioLimitEvaluation evaluation;
      evaluation.Reset();

      evaluation.evaluation_id =
         m_next_evaluation_id;

      m_next_evaluation_id++;

      evaluation.limit_type =
         limit_type;

      evaluation.result =
         result_code;

      evaluation.symbol =
         symbol;

      evaluation.direction =
         direction;

      evaluation.observed_value =
         observed_value;

      evaluation.warning_value =
         warning_value;

      evaluation.limit_value =
         limit_value;

      evaluation.evaluation_time =
         FTSPortfolioSafeCurrentTime();

      evaluation.breached =
         breached;

      evaluation.veto =
         veto;

      evaluation.valid =
         true;

      evaluation.message =
         StringFormat(
            "%s Observed=%.6f Warning=%.6f Limit=%.6f Result=%d.",
            message_prefix,
            observed_value,
            warning_value,
            limit_value,
            (int)result_code);

      evaluation.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidatePortfolioLimitEvaluation(
            evaluation,
            validation_error))
        {
         ArrayResize(
            evaluations,
            evaluation_count);

         error_message =
            validation_error;

         return(false);
        }

      evaluations[evaluation_count] =
         evaluation;

      evaluation_count =
         new_size;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Count evaluation classifications.                              |
   //+------------------------------------------------------------------+
   void CountEvaluations(
      SFTSPortfolioLimitEvaluation &evaluations[],
      const int                     evaluation_count,
      int                          &warning_count,
      int                          &breach_count,
      int                          &veto_count)
     {
      warning_count =
         0;

      breach_count =
         0;

      veto_count =
         0;

      for(int i = 0;
          i < evaluation_count;
          i++)
        {
         if(evaluations[i].result ==
            FTS_PORTFOLIO_LIMIT_RESULT_WARNING)
            warning_count++;

         if(evaluations[i].breached)
            breach_count++;

         if(evaluations[i].veto)
            veto_count++;
        }
     }

   //+------------------------------------------------------------------+
   //| Determine first veto or warning reason.                         |
   //+------------------------------------------------------------------+
   string ResolvePrimaryReason(
      SFTSPortfolioLimitEvaluation &evaluations[],
      const int                     evaluation_count,
      const bool                    prefer_veto)
     {
      if(prefer_veto)
        {
         for(int i = 0;
             i < evaluation_count;
             i++)
           {
            if(evaluations[i].veto)
               return(evaluations[i].message);
           }
        }

      for(int i = 0;
          i < evaluation_count;
          i++)
        {
         if(evaluations[i].breached ||
            evaluations[i].result ==
               FTS_PORTFOLIO_LIMIT_RESULT_WARNING)
            return(evaluations[i].message);
        }

      return(
         "All enabled Portfolio limits are within configured boundaries.");
     }

   //+------------------------------------------------------------------+
   //| Record veto causes by limit type.                               |
   //+------------------------------------------------------------------+
   void RecordVetoStatistics(
      SFTSPortfolioLimitEvaluation &evaluations[],
      const int                     evaluation_count)
     {
      for(int i = 0;
          i < evaluation_count;
          i++)
        {
         if(!evaluations[i].veto)
            continue;

         switch(evaluations[i].limit_type)
           {
            case FTS_PORTFOLIO_LIMIT_MAX_POSITIONS:
               m_statistics.position_limit_vetoes++;
               break;

            case FTS_PORTFOLIO_LIMIT_MAX_SYMBOL_POSITIONS:
               m_statistics.symbol_position_limit_vetoes++;
               break;

            case FTS_PORTFOLIO_LIMIT_GROSS_EXPOSURE:
               m_statistics.gross_exposure_vetoes++;
               break;

            case FTS_PORTFOLIO_LIMIT_NET_EXPOSURE:
               m_statistics.net_exposure_vetoes++;
               break;

            case FTS_PORTFOLIO_LIMIT_SYMBOL_EXPOSURE:
               m_statistics.symbol_exposure_vetoes++;
               break;

            case FTS_PORTFOLIO_LIMIT_DIRECTION_EXPOSURE:
               m_statistics.direction_exposure_vetoes++;
               break;

            case FTS_PORTFOLIO_LIMIT_MARGIN_USAGE:
               m_statistics.margin_usage_vetoes++;
               break;

            case FTS_PORTFOLIO_LIMIT_FREE_MARGIN_LEVEL:
               m_statistics.free_margin_level_vetoes++;
               break;

            case FTS_PORTFOLIO_LIMIT_DRAWDOWN:
               m_statistics.drawdown_vetoes++;
               break;

            case FTS_PORTFOLIO_LIMIT_CONCENTRATION:
               m_statistics.concentration_vetoes++;
               break;

            case FTS_PORTFOLIO_LIMIT_RECONCILIATION:
               m_statistics.reconciliation_vetoes++;
               break;

            default:
               break;
           }
        }
     }

   //+------------------------------------------------------------------+
   //| Commit evaluations atomically.                                 |
   //+------------------------------------------------------------------+
   bool CommitEvaluations(
      SFTSPortfolioLimitEvaluation &evaluations[],
      const int                     evaluation_count,
      string                       &error_message)
     {
      error_message =
         "";

      ArrayFree(
         m_latest_evaluations);

      if(evaluation_count == 0)
        {
         m_latest_evaluation_count =
            0;

         return(true);
        }

      if(ArrayResize(
            m_latest_evaluations,
            evaluation_count) !=
         evaluation_count)
        {
         error_message =
            "Unable to commit Portfolio limit evaluations.";

         return(false);
        }

      for(int i = 0;
          i < evaluation_count;
          i++)
        {
         m_latest_evaluations[i] =
            evaluations[i];
        }

      m_latest_evaluation_count =
         evaluation_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return failed evaluation.                                      |
   //+------------------------------------------------------------------+
   bool RejectEvaluation(
      const ulong decision_id,
      const ENUM_FTS_PORTFOLIO_COORDINATOR_RESULT result_code,
      const string message,
      const datetime evaluation_time,
      SFTSPortfolioSafetyDecision &decision,
      string &error_message)
     {
      decision.Reset();

      decision.decision_id =
         decision_id;

      decision.safety_status =
         FTS_PORTFOLIO_SAFETY_FAILED;

      decision.result =
         result_code;

      decision.decision_time =
         evaluation_time;

      decision.capital_safety_veto =
         true;

      decision.completed =
         false;

      decision.valid =
         true;

      decision.primary_reason =
         message;

      decision.message =
         message;

      decision.error_message =
         message;

      m_statistics.failed_evaluations++;

      m_statistics.latest_failure_time =
         evaluation_time;

      m_statistics.last_error =
         message;

      switch(result_code)
        {
         case FTS_PORTFOLIO_COORDINATOR_RESULT_ACCOUNT_UNAVAILABLE:
            m_statistics.account_unavailable_failures++;
            break;

         case FTS_PORTFOLIO_COORDINATOR_RESULT_EXPOSURE_UNAVAILABLE:
            m_statistics.exposure_unavailable_failures++;
            break;

         case FTS_PORTFOLIO_COORDINATOR_RESULT_VALIDATION_FAILED:
            m_statistics.validation_failures++;
            break;

         default:
            m_statistics.internal_failures++;
            break;
        }

      error_message =
         message;

      return(false);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPortfolioLimitCoordinator()
     {
      m_config.SetDefaults();

      m_latest_decision.Reset();

      ArrayFree(
         m_latest_evaluations);

      m_statistics.Reset();

      m_next_decision_id =
         1;

      m_next_evaluation_id =
         1;

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_latest_evaluation_count =
         0;

      m_decision_available =
         false;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize coordinator.                                        |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSPortfolioConfig &configuration,
      string              &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Portfolio Limit Coordinator is already initialized.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            StringFormat(
               "Portfolio Limit Coordinator configuration is invalid: %s",
               configuration_error);

         return(false);
        }

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Portfolio Limit Coordinator initialization time.";

         return(false);
        }

      m_config =
         configuration;

      m_latest_decision.Reset();

      ArrayFree(
         m_latest_evaluations);

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_decision_id =
         1;

      m_next_evaluation_id =
         1;

      m_initialization_time =
         current_time;

      m_latest_evaluation_time =
         0;

      m_latest_evaluation_count =
         0;

      m_decision_available =
         false;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate complete Portfolio safety.                            |
   //+------------------------------------------------------------------+
   bool Evaluate(
      CFTSPortfolioAccountEngine          &account_engine,
      CFTSPortfolioExposureEngine         &exposure_engine,
      SFTSPortfolioSafetyDecision         &decision,
      string                              &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Limit Coordinator is not initialized.";

         return(false);
        }

      const datetime evaluation_time =
         FTSPortfolioSafeCurrentTime();

      if(evaluation_time <= 0 ||
         m_next_decision_id == 0)
        {
         error_message =
            "Unable to allocate Portfolio safety decision identity.";

         m_statistics.internal_failures++;

         return(false);
        }

      const ulong decision_id =
         m_next_decision_id;

      m_next_decision_id++;

      m_statistics.evaluation_attempts++;

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      if(!account_engine.IsInitialized() ||
         !account_engine.IsStateAvailable())
        {
         RecordLatency(
            start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_ACCOUNT_UNAVAILABLE,
               "Portfolio account state is unavailable. Capital-safety veto applied.",
               evaluation_time,
               decision,
               error_message));
        }

      if(!exposure_engine.IsInitialized() ||
         !exposure_engine.IsExposureAvailable())
        {
         RecordLatency(
            start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_EXPOSURE_UNAVAILABLE,
               "Portfolio exposure state is unavailable. Capital-safety veto applied.",
               evaluation_time,
               decision,
               error_message));
        }

      SFTSPortfolioAccountSnapshot account_snapshot;
      account_snapshot.Reset();

      string account_error =
         "";

      if(!account_engine.GetSnapshot(
            account_snapshot,
            account_error))
        {
         RecordLatency(
            start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_ACCOUNT_UNAVAILABLE,
               StringFormat(
                  "Portfolio account snapshot is unavailable: %s",
                  account_error),
               evaluation_time,
               decision,
               error_message));
        }

      SFTSPortfolioExposureSnapshot exposure_snapshot;
      exposure_snapshot.Reset();

      string exposure_error =
         "";

      if(!exposure_engine.GetSnapshot(
            exposure_snapshot,
            exposure_error))
        {
         RecordLatency(
            start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_EXPOSURE_UNAVAILABLE,
               StringFormat(
                  "Portfolio exposure snapshot is unavailable: %s",
                  exposure_error),
               evaluation_time,
               decision,
               error_message));
        }

      SFTSPortfolioSymbolExposure symbol_exposures[];
      int symbol_count =
         0;

      string symbol_copy_error =
         "";

      if(!exposure_engine.CopySymbolExposures(
            symbol_exposures,
            symbol_count,
            symbol_copy_error))
        {
         RecordLatency(
            start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_EXPOSURE_UNAVAILABLE,
               StringFormat(
                  "Portfolio symbol exposures are unavailable: %s",
                  symbol_copy_error),
               evaluation_time,
               decision,
               error_message));
        }

      SFTSPortfolioLimitEvaluation evaluations[];
      ArrayFree(
         evaluations);

      int evaluation_count =
         0;

      string evaluation_error =
         "";

      if(!AddEvaluation(
            evaluations,
            evaluation_count,
            FTS_PORTFOLIO_LIMIT_MAX_POSITIONS,
            "",
            FTS_POSITION_DIRECTION_NONE,
            (double)exposure_snapshot.active_position_count,
            (double)m_config.maximum_positions,
            m_config.enforce_position_limit,
            false,
            "Maximum active-position limit.",
            evaluation_error))
        {
         ArrayFree(symbol_exposures);
         ArrayFree(evaluations);

         RecordLatency(start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
               evaluation_error,
               evaluation_time,
               decision,
               error_message));
        }

      if(!AddEvaluation(
            evaluations,
            evaluation_count,
            FTS_PORTFOLIO_LIMIT_GROSS_EXPOSURE,
            "",
            FTS_POSITION_DIRECTION_NONE,
            exposure_snapshot.exposure.gross_exposure_percent,
            m_config.maximum_gross_exposure_percent,
            m_config.enforce_gross_exposure_limit,
            false,
            "Maximum gross-exposure limit.",
            evaluation_error))
        {
         ArrayFree(symbol_exposures);
         ArrayFree(evaluations);

         RecordLatency(start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
               evaluation_error,
               evaluation_time,
               decision,
               error_message));
        }

      if(!AddEvaluation(
            evaluations,
            evaluation_count,
            FTS_PORTFOLIO_LIMIT_NET_EXPOSURE,
            "",
            FTS_POSITION_DIRECTION_NONE,
            exposure_snapshot.exposure.net_exposure_percent,
            m_config.maximum_net_exposure_percent,
            m_config.enforce_net_exposure_limit,
            false,
            "Maximum net-exposure limit.",
            evaluation_error))
        {
         ArrayFree(symbol_exposures);
         ArrayFree(evaluations);

         RecordLatency(start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
               evaluation_error,
               evaluation_time,
               decision,
               error_message));
        }

      if(!AddEvaluation(
            evaluations,
            evaluation_count,
            FTS_PORTFOLIO_LIMIT_DIRECTION_EXPOSURE,
            "",
            FTS_POSITION_DIRECTION_BUY,
            exposure_snapshot.buy_direction.exposure_percent,
            m_config.maximum_direction_exposure_percent,
            m_config.enforce_direction_exposure_limit,
            false,
            "Maximum BUY-direction exposure limit.",
            evaluation_error))
        {
         ArrayFree(symbol_exposures);
         ArrayFree(evaluations);

         RecordLatency(start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
               evaluation_error,
               evaluation_time,
               decision,
               error_message));
        }

      if(!AddEvaluation(
            evaluations,
            evaluation_count,
            FTS_PORTFOLIO_LIMIT_DIRECTION_EXPOSURE,
            "",
            FTS_POSITION_DIRECTION_SELL,
            exposure_snapshot.sell_direction.exposure_percent,
            m_config.maximum_direction_exposure_percent,
            m_config.enforce_direction_exposure_limit,
            false,
            "Maximum SELL-direction exposure limit.",
            evaluation_error))
        {
         ArrayFree(symbol_exposures);
         ArrayFree(evaluations);

         RecordLatency(start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
               evaluation_error,
               evaluation_time,
               decision,
               error_message));
        }

      if(!AddEvaluation(
            evaluations,
            evaluation_count,
            FTS_PORTFOLIO_LIMIT_MARGIN_USAGE,
            "",
            FTS_POSITION_DIRECTION_NONE,
            account_snapshot.margin.margin_usage_percent,
            m_config.maximum_margin_usage_percent,
            m_config.enforce_margin_limit,
            false,
            "Maximum account margin-usage limit.",
            evaluation_error))
        {
         ArrayFree(symbol_exposures);
         ArrayFree(evaluations);

         RecordLatency(start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
               evaluation_error,
               evaluation_time,
               decision,
               error_message));
        }

      if(!AddEvaluation(
            evaluations,
            evaluation_count,
            FTS_PORTFOLIO_LIMIT_FREE_MARGIN_LEVEL,
            "",
            FTS_POSITION_DIRECTION_NONE,
            account_snapshot.margin.account_margin_level_percent,
            m_config.minimum_free_margin_level_percent,
            m_config.enforce_margin_limit &&
            account_snapshot.margin.account_margin >
               FTS_PORTFOLIO_NUMERIC_EPSILON,
            false,
            "Minimum account margin-level limit.",
            evaluation_error))
        {
         ArrayFree(symbol_exposures);
         ArrayFree(evaluations);

         RecordLatency(start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
               evaluation_error,
               evaluation_time,
               decision,
               error_message));
        }

      if(!AddEvaluation(
            evaluations,
            evaluation_count,
            FTS_PORTFOLIO_LIMIT_DRAWDOWN,
            "",
            FTS_POSITION_DIRECTION_NONE,
            account_snapshot.account.equity_drawdown_percent,
            m_config.maximum_drawdown_percent,
            m_config.enforce_drawdown_limit,
            false,
            "Maximum equity-drawdown limit.",
            evaluation_error))
        {
         ArrayFree(symbol_exposures);
         ArrayFree(evaluations);

         RecordLatency(start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
               evaluation_error,
               evaluation_time,
               decision,
               error_message));
        }

      double maximum_concentration_percent =
         0.0;

      for(int i = 0;
          i < symbol_count;
          i++)
        {
         if(symbol_exposures[i].concentration_percent >
            maximum_concentration_percent)
           {
            maximum_concentration_percent =
               symbol_exposures[i].concentration_percent;
           }

         if(!AddEvaluation(
               evaluations,
               evaluation_count,
               FTS_PORTFOLIO_LIMIT_MAX_SYMBOL_POSITIONS,
               symbol_exposures[i].symbol,
               FTS_POSITION_DIRECTION_NONE,
               (double)symbol_exposures[i].total_positions,
               (double)m_config.maximum_symbol_positions,
               m_config.enforce_symbol_position_limit,
               false,
               StringFormat(
                  "Maximum position count for symbol %s.",
                  symbol_exposures[i].symbol),
               evaluation_error))
           {
            ArrayFree(symbol_exposures);
            ArrayFree(evaluations);

            RecordLatency(start_microseconds);

            return(
               RejectEvaluation(
                  decision_id,
                  FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
                  evaluation_error,
                  evaluation_time,
                  decision,
                  error_message));
           }

         if(!AddEvaluation(
               evaluations,
               evaluation_count,
               FTS_PORTFOLIO_LIMIT_SYMBOL_EXPOSURE,
               symbol_exposures[i].symbol,
               FTS_POSITION_DIRECTION_NONE,
               symbol_exposures[i].exposure_percent,
               m_config.maximum_symbol_exposure_percent,
               m_config.enforce_symbol_exposure_limit,
               false,
               StringFormat(
                  "Maximum exposure for symbol %s.",
                  symbol_exposures[i].symbol),
               evaluation_error))
           {
            ArrayFree(symbol_exposures);
            ArrayFree(evaluations);

            RecordLatency(start_microseconds);

            return(
               RejectEvaluation(
                  decision_id,
                  FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
                  evaluation_error,
                  evaluation_time,
                  decision,
                  error_message));
           }

         if(!AddEvaluation(
               evaluations,
               evaluation_count,
               FTS_PORTFOLIO_LIMIT_CONCENTRATION,
               symbol_exposures[i].symbol,
               FTS_POSITION_DIRECTION_NONE,
               symbol_exposures[i].concentration_percent,
               m_config.maximum_concentration_percent,
               m_config.enforce_concentration_limit,
               false,
               StringFormat(
                  "Maximum concentration for symbol %s.",
                  symbol_exposures[i].symbol),
               evaluation_error))
           {
            ArrayFree(symbol_exposures);
            ArrayFree(evaluations);

            RecordLatency(start_microseconds);

            return(
               RejectEvaluation(
                  decision_id,
                  FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
                  evaluation_error,
                  evaluation_time,
                  decision,
                  error_message));
           }
        }

      if(!AddEvaluation(
            evaluations,
            evaluation_count,
            FTS_PORTFOLIO_LIMIT_RECONCILIATION,
            "",
            FTS_POSITION_DIRECTION_NONE,
            exposure_snapshot.reconciliation_required ? 1.0 : 0.0,
            0.0,
            m_config.fail_on_reconciliation_required,
            exposure_snapshot.reconciliation_required &&
            m_config.fail_on_reconciliation_required,
            "Portfolio reconciliation state.",
            evaluation_error))
        {
         ArrayFree(symbol_exposures);
         ArrayFree(evaluations);

         RecordLatency(start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
               evaluation_error,
               evaluation_time,
               decision,
               error_message));
        }

      int warning_count =
         0;

      int breach_count =
         0;

      int veto_count =
         0;

      CountEvaluations(
         evaluations,
         evaluation_count,
         warning_count,
         breach_count,
         veto_count);

      if(!account_snapshot.connected)
        {
         veto_count++;

         m_statistics.connection_vetoes++;
        }

      if(!account_snapshot.trade_allowed)
        {
         veto_count++;

         m_statistics.trade_permission_vetoes++;
        }
        
       const bool capital_safety_veto =
         ((veto_count > 0) ||
          account_snapshot.capital_safety_veto ||
          (exposure_snapshot.reconciliation_required &&
           m_config.fail_on_reconciliation_required));

      const bool limit_breached =
         breach_count > 0;

      const bool limit_warning =
         warning_count > 0;

      decision.decision_id =
         decision_id;

      decision.safety_status =
         capital_safety_veto ?
         FTS_PORTFOLIO_SAFETY_VETO :
         limit_breached ?
         FTS_PORTFOLIO_SAFETY_BREACHED :
         limit_warning ?
         FTS_PORTFOLIO_SAFETY_WARNING :
         FTS_PORTFOLIO_SAFETY_CLEAR;

      decision.result =
         capital_safety_veto ?
         FTS_PORTFOLIO_COORDINATOR_RESULT_COMPLETED_WITH_VETO :
         limit_warning || limit_breached ?
         FTS_PORTFOLIO_COORDINATOR_RESULT_COMPLETED_WITH_WARNING :
         FTS_PORTFOLIO_COORDINATOR_RESULT_COMPLETED;

      decision.evaluation_count =
         evaluation_count;

      decision.warning_count =
         warning_count;

      decision.breach_count =
         breach_count;

      decision.veto_count =
         veto_count;

      decision.account_equity =
         account_snapshot.account.equity;

      decision.gross_exposure_percent =
         exposure_snapshot.exposure.gross_exposure_percent;

      decision.net_exposure_percent =
         exposure_snapshot.exposure.net_exposure_percent;

      decision.margin_usage_percent =
         account_snapshot.margin.margin_usage_percent;

      decision.equity_drawdown_percent =
         account_snapshot.account.equity_drawdown_percent;

      decision.largest_symbol_exposure_percent =
         exposure_snapshot.exposure.largest_symbol_exposure_percent;

      decision.largest_direction_exposure_percent =
         exposure_snapshot.largest_direction_exposure_percent;

      decision.maximum_concentration_percent =
         maximum_concentration_percent;

      decision.decision_time =
         evaluation_time;

      decision.account_available =
         account_snapshot.state_available;

      decision.exposure_available =
         exposure_snapshot.exposure_available;

      decision.connected =
         account_snapshot.connected;

      decision.trade_allowed =
         account_snapshot.trade_allowed;

      decision.reconciliation_required =
         exposure_snapshot.reconciliation_required;

      decision.limit_warning =
         limit_warning;

      decision.limit_breached =
         limit_breached;

      decision.capital_safety_veto =
         capital_safety_veto;

      decision.completed =
         true;

      decision.valid =
         true;

      if(!decision.connected)
        {
         decision.primary_reason =
            "Portfolio account is disconnected.";
        }
      else
      if(!decision.trade_allowed)
        {
         decision.primary_reason =
            "Portfolio account trading permission is disabled.";
        }
      else
        {
         decision.primary_reason =
            ResolvePrimaryReason(
               evaluations,
               evaluation_count,
               capital_safety_veto);
        }

      decision.message =
         capital_safety_veto ?
         StringFormat(
            "Portfolio capital-safety veto applied. Evaluations=%d Breaches=%d Vetoes=%d.",
            evaluation_count,
            breach_count,
            veto_count) :
         limit_warning || limit_breached ?
         StringFormat(
            "Portfolio evaluation completed with warnings. Evaluations=%d Warnings=%d Breaches=%d.",
            evaluation_count,
            warning_count,
            breach_count) :
         StringFormat(
            "Portfolio evaluation completed successfully. Evaluations=%d.",
            evaluation_count);

      decision.error_message =
         "";

      string decision_error =
         "";

      if(!FTSValidatePortfolioSafetyDecision(
            decision,
            decision_error))
        {
         ArrayFree(symbol_exposures);
         ArrayFree(evaluations);

         RecordLatency(start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_VALIDATION_FAILED,
               decision_error,
               evaluation_time,
               decision,
               error_message));
        }

      string commit_error =
         "";

      if(!CommitEvaluations(
            evaluations,
            evaluation_count,
            commit_error))
        {
         ArrayFree(symbol_exposures);
         ArrayFree(evaluations);

         RecordLatency(start_microseconds);

         return(
            RejectEvaluation(
               decision_id,
               FTS_PORTFOLIO_COORDINATOR_RESULT_INTERNAL_ERROR,
               commit_error,
               evaluation_time,
               decision,
               error_message));
        }

      m_latest_decision =
         decision;

      m_latest_evaluation_time =
         evaluation_time;

      m_decision_available =
         true;

      m_statistics.successful_evaluations++;

      m_statistics.latest_evaluation_time =
         evaluation_time;

      if(limit_warning)
        {
         m_statistics.warning_evaluations++;

         m_statistics.latest_warning_time =
            evaluation_time;
        }

      if(limit_breached)
        {
         m_statistics.breached_evaluations++;

         m_statistics.latest_breach_time =
            evaluation_time;
        }

      if(capital_safety_veto)
        {
         m_statistics.veto_evaluations++;

         m_statistics.latest_veto_time =
            evaluation_time;
        }

      m_statistics.total_limit_records +=
         (ulong)evaluation_count;

      m_statistics.total_warning_records +=
         (ulong)warning_count;

      m_statistics.total_breach_records +=
         (ulong)breach_count;

      m_statistics.total_veto_records +=
         (ulong)veto_count;

      RecordVetoStatistics(
         evaluations,
         evaluation_count);

      m_statistics.last_error =
         "";

      RecordLatency(
         start_microseconds);

      ArrayFree(
         symbol_exposures);

      ArrayFree(
         evaluations);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest safety decision.                                 |
   //+------------------------------------------------------------------+
   bool GetLatestDecision(
      SFTSPortfolioSafetyDecision &decision,
      string                      &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Limit Coordinator is not initialized.";

         return(false);
        }

      if(!m_decision_available)
        {
         error_message =
            "Portfolio safety decision is not available.";

         return(false);
        }

      decision =
         m_latest_decision;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy latest immutable evaluations.                             |
   //+------------------------------------------------------------------+
   bool CopyLatestEvaluations(
      SFTSPortfolioLimitEvaluation &evaluations[],
      int                          &copied_count,
      string                       &error_message)
     {
      ArrayFree(
         evaluations);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Limit Coordinator is not initialized.";

         return(false);
        }

      if(!m_decision_available)
        {
         error_message =
            "Portfolio limit evaluations are not available.";

         return(false);
        }

      if(m_latest_evaluation_count == 0)
         return(true);

      if(ArrayResize(
            evaluations,
            m_latest_evaluation_count) !=
         m_latest_evaluation_count)
        {
         error_message =
            "Unable to allocate Portfolio limit-evaluation copy.";

         return(false);
        }

      for(int i = 0;
          i < m_latest_evaluation_count;
          i++)
        {
         evaluations[i] =
            m_latest_evaluations[i];
        }

      copied_count =
         m_latest_evaluation_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return coordinator statistics.                                |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSPortfolioLimitCoordinatorStatistics &statistics,
      string                                  &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Limit Coordinator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      string validation_error =
         "";

      if(!FTSValidatePortfolioLimitCoordinatorStatistics(
            statistics,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build coordinator snapshot.                                    |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSPortfolioLimitCoordinatorSnapshot &snapshot,
      string                                &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Limit Coordinator is not initialized.";

         return(false);
        }

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Portfolio Limit Coordinator snapshot time.";

         return(false);
        }

      snapshot.decision =
         m_latest_decision;

      snapshot.evaluation_count =
         m_decision_available ?
         m_latest_decision.evaluation_count :
         0;

      snapshot.warning_count =
         m_decision_available ?
         m_latest_decision.warning_count :
         0;

      snapshot.breach_count =
         m_decision_available ?
         m_latest_decision.breach_count :
         0;

      snapshot.veto_count =
         m_decision_available ?
         m_latest_decision.veto_count :
         0;

      snapshot.initialization_time =
         m_initialization_time;

      snapshot.latest_evaluation_time =
         m_latest_evaluation_time;

      snapshot.snapshot_time =
         current_time;

      snapshot.successful_evaluation_count =
         m_statistics.successful_evaluations;

      snapshot.initialized =
         true;

      snapshot.decision_available =
         m_decision_available;

      snapshot.account_synchronized =
         m_decision_available &&
         m_latest_decision.account_available;

      snapshot.exposure_synchronized =
         m_decision_available &&
         m_latest_decision.exposure_available;

      snapshot.capital_safety_veto =
         !m_decision_available ||
         m_latest_decision.capital_safety_veto;

      snapshot.operational =
         snapshot.initialized &&
         snapshot.decision_available &&
         snapshot.account_synchronized &&
         snapshot.exposure_synchronized &&
         !snapshot.capital_safety_veto;

      snapshot.valid =
         true;

      snapshot.last_error =
         m_statistics.last_error;

      string validation_error =
         "";

      if(!FTSValidatePortfolioLimitCoordinatorSnapshot(
            snapshot,
            validation_error))
        {
         snapshot.operational =
            false;

         snapshot.capital_safety_veto =
            true;

         snapshot.valid =
            false;

         snapshot.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Scalar status queries.                                         |
   //+------------------------------------------------------------------+
   bool CapitalSafetyVeto()
     {
      if(!m_initialized ||
         !m_decision_available)
         return(true);

      return(
         m_latest_decision.capital_safety_veto);
     }

   bool HasWarning()
     {
      return(
         m_decision_available &&
         m_latest_decision.limit_warning);
     }

   bool HasBreach()
     {
      return(
         m_decision_available &&
         m_latest_decision.limit_breached);
     }

   bool ReconciliationRequired()
     {
      return(
         m_decision_available &&
         m_latest_decision.reconciliation_required);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool HasDecision()
     {
      return(m_decision_available);
     }

   //+------------------------------------------------------------------+
   //| Shutdown coordinator.                                          |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_config.SetDefaults();

      m_latest_decision.Reset();

      ArrayFree(
         m_latest_evaluations);

      m_statistics.Reset();

      m_next_decision_id =
         1;

      m_next_evaluation_id =
         1;

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_latest_evaluation_count =
         0;

      m_decision_available =
         false;

      m_initialized =
         false;
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 21 Part 6 - Final Top-Level Portfolio Engine               |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Top-level Portfolio refresh result.                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_REFRESH_RESULT
  {
   FTS_PORTFOLIO_REFRESH_RESULT_NONE = 0,
   FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED,
   FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED_WITH_WARNING,
   FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED_WITH_VETO,
   FTS_PORTFOLIO_REFRESH_RESULT_THROTTLED,
   FTS_PORTFOLIO_REFRESH_RESULT_ACCOUNT_FAILED,
   FTS_PORTFOLIO_REFRESH_RESULT_EXPOSURE_FAILED,
   FTS_PORTFOLIO_REFRESH_RESULT_LIMIT_EVALUATION_FAILED,
   FTS_PORTFOLIO_REFRESH_RESULT_HEALTH_FAILED,
   FTS_PORTFOLIO_REFRESH_RESULT_ENGINE_NOT_RUNNING,
   FTS_PORTFOLIO_REFRESH_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Top-level Portfolio refresh contract.                            |
//+------------------------------------------------------------------+
struct SFTSPortfolioRefreshResult
  {
   ulong refresh_id;

   ENUM_FTS_PORTFOLIO_REFRESH_RESULT result;

   SFTSPortfolioAccountRefreshResult account_result;
   SFTSPortfolioExposureBuildResult exposure_result;
   SFTSPortfolioSafetyDecision safety_decision;

   datetime refresh_time;

   ulong elapsed_microseconds;

   bool account_refreshed;
   bool exposure_rebuilt;
   bool safety_evaluated;
   bool health_evaluated;
   bool throttled;
   bool completed;
   bool capital_safety_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      refresh_id =
         0;

      result =
         FTS_PORTFOLIO_REFRESH_RESULT_NONE;

      account_result.Reset();
      exposure_result.Reset();
      safety_decision.Reset();

      refresh_time =
         0;

      elapsed_microseconds =
         0;

      account_refreshed =
         false;

      exposure_rebuilt =
         false;

      safety_evaluated =
         false;

      health_evaluated =
         false;

      throttled =
         false;

      completed =
         false;

      capital_safety_veto =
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
//| Convert top-level refresh result to text.                        |
//+------------------------------------------------------------------+
string FTSPortfolioRefreshResultToString(
   const ENUM_FTS_PORTFOLIO_REFRESH_RESULT result)
  {
   switch(result)
     {
      case FTS_PORTFOLIO_REFRESH_RESULT_NONE:
         return("NONE");

      case FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED:
         return("COMPLETED");

      case FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED_WITH_WARNING:
         return("COMPLETED_WITH_WARNING");

      case FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED_WITH_VETO:
         return("COMPLETED_WITH_VETO");

      case FTS_PORTFOLIO_REFRESH_RESULT_THROTTLED:
         return("THROTTLED");

      case FTS_PORTFOLIO_REFRESH_RESULT_ACCOUNT_FAILED:
         return("ACCOUNT_FAILED");

      case FTS_PORTFOLIO_REFRESH_RESULT_EXPOSURE_FAILED:
         return("EXPOSURE_FAILED");

      case FTS_PORTFOLIO_REFRESH_RESULT_LIMIT_EVALUATION_FAILED:
         return("LIMIT_EVALUATION_FAILED");

      case FTS_PORTFOLIO_REFRESH_RESULT_HEALTH_FAILED:
         return("HEALTH_FAILED");

      case FTS_PORTFOLIO_REFRESH_RESULT_ENGINE_NOT_RUNNING:
         return("ENGINE_NOT_RUNNING");

      case FTS_PORTFOLIO_REFRESH_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate top-level Portfolio refresh result.                     |
//+------------------------------------------------------------------+
bool FTSValidatePortfolioRefreshResult(
   SFTSPortfolioRefreshResult &refresh_result,
   string                     &error_message)
  {
   error_message =
      "";

   if(!refresh_result.valid)
     {
      error_message =
         "Portfolio refresh result is not marked valid.";

      return(false);
     }

   if(refresh_result.refresh_id == 0 ||
      refresh_result.refresh_time <= 0)
     {
      error_message =
         "Portfolio refresh identity is invalid.";

      return(false);
     }

   if(refresh_result.result <=
         FTS_PORTFOLIO_REFRESH_RESULT_NONE ||
      refresh_result.result >
         FTS_PORTFOLIO_REFRESH_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Portfolio refresh classification is invalid.";

      return(false);
     }

   if(refresh_result.completed)
     {
      const bool completed_result =
         refresh_result.result ==
            FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED ||
         refresh_result.result ==
            FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED_WITH_WARNING ||
         refresh_result.result ==
            FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED_WITH_VETO;

      if(!completed_result)
        {
         error_message =
            "Completed Portfolio refresh has failure classification.";

         return(false);
        }

      if(!refresh_result.account_refreshed ||
         !refresh_result.exposure_rebuilt ||
         !refresh_result.safety_evaluated ||
         !refresh_result.health_evaluated)
        {
         error_message =
            "Completed Portfolio refresh lacks completed components.";

         return(false);
        }
     }

   if(refresh_result.throttled &&
      refresh_result.result !=
         FTS_PORTFOLIO_REFRESH_RESULT_THROTTLED)
     {
      error_message =
         "Portfolio refresh throttling flag is inconsistent.";

      return(false);
     }

   if(refresh_result.result ==
         FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED_WITH_VETO &&
      !refresh_result.capital_safety_veto)
     {
      error_message =
         "Portfolio veto refresh lacks capital-safety veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Final top-level Portfolio Engine.                                |
//+------------------------------------------------------------------+
class CFTSPortfolioEngine
  {
private:
   CFTSPortfolioRegistry          m_registry;
   CFTSPortfolioAccountEngine     m_account_engine;
   CFTSPortfolioExposureEngine    m_exposure_engine;
   CFTSPortfolioLimitCoordinator  m_limit_coordinator;

   SFTSPortfolioConfig            m_config;
   SFTSPortfolioStatistics        m_statistics;
   SFTSPortfolioHealth            m_health;

   ENUM_FTS_PORTFOLIO_ENGINE_STATE m_state;

   ulong                          m_next_refresh_id;

   datetime                       m_configuration_time;
   datetime                       m_initialization_time;
   datetime                       m_start_time;
   datetime                       m_stop_time;
   datetime                       m_latest_refresh_time;

   ulong                          m_latest_refresh_tick_ms;

   bool                           m_configured;
   bool                           m_initialized;
   bool                           m_running;

   //+------------------------------------------------------------------+
   //| Return current microsecond count.                               |
   //+------------------------------------------------------------------+
   ulong CurrentMicroseconds()
     {
      return(
         (ulong)GetMicrosecondCount());
     }

   //+------------------------------------------------------------------+
   //| Return current millisecond count.                               |
   //+------------------------------------------------------------------+
   ulong CurrentMilliseconds()
     {
      return(
         (ulong)GetTickCount64());
     }

   //+------------------------------------------------------------------+
   //| Record latest engine error.                                     |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      m_statistics.internal_failures++;

      m_statistics.latest_failure_time =
         FTSPortfolioSafeCurrentTime();

      m_statistics.last_error =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Clear latest engine error.                                      |
   //+------------------------------------------------------------------+
   void RecordSuccess()
     {
      m_statistics.last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether runtime mutation is allowed.                     |
   //+------------------------------------------------------------------+
   bool RuntimeMutationAllowed(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Engine is not initialized.";

         return(false);
        }

      if(!m_running)
        {
         error_message =
            "Portfolio Engine is not running.";

         return(false);
        }

      if(m_state ==
            FTS_PORTFOLIO_ENGINE_FAILED ||
         m_state ==
            FTS_PORTFOLIO_ENGINE_SHUTDOWN)
        {
         error_message =
            "Portfolio Engine is in a terminal non-operational state.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether queries are allowed.                             |
   //+------------------------------------------------------------------+
   bool QueryAllowed(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Portfolio Engine is not initialized.";

         return(false);
        }

      if(m_state ==
         FTS_PORTFOLIO_ENGINE_SHUTDOWN)
        {
         error_message =
            "Portfolio Engine is shut down.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Record refresh duration.                                        |
   //+------------------------------------------------------------------+
   void RecordRefreshLatency(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         CurrentMicroseconds();

      const ulong elapsed_microseconds =
         current_microseconds >= start_microseconds ?
         current_microseconds-start_microseconds :
         0;

      m_statistics.cumulative_refresh_microseconds +=
         elapsed_microseconds;

      if(elapsed_microseconds >
         m_statistics.maximum_refresh_microseconds)
        {
         m_statistics.maximum_refresh_microseconds =
            elapsed_microseconds;
        }
     }

   //+------------------------------------------------------------------+
   //| Update top-level peak statistics.                               |
   //+------------------------------------------------------------------+
   void UpdatePeakStatistics()
     {
      const int active_positions =
         m_registry.ActiveCount();

      const int symbol_count =
         m_exposure_engine.SymbolCount();

      if((ulong)active_positions >
         m_statistics.active_position_peak)
        {
         m_statistics.active_position_peak =
            (ulong)active_positions;
        }

      if((ulong)symbol_count >
         m_statistics.symbol_count_peak)
        {
         m_statistics.symbol_count_peak =
            (ulong)symbol_count;
        }

      const double gross_exposure =
         m_exposure_engine.GrossExposurePercent();

      const double net_exposure =
         m_exposure_engine.NetExposurePercent();

      const double margin_usage =
         m_account_engine.MarginUsagePercent();

      const double equity_drawdown =
         m_account_engine.EquityDrawdownPercent();

      if(gross_exposure >
         m_statistics.peak_gross_exposure_percent)
        {
         m_statistics.peak_gross_exposure_percent =
            gross_exposure;
        }

      if(net_exposure >
         m_statistics.peak_net_exposure_percent)
        {
         m_statistics.peak_net_exposure_percent =
            net_exposure;
        }

      if(margin_usage >
         m_statistics.peak_margin_usage_percent)
        {
         m_statistics.peak_margin_usage_percent =
            margin_usage;
        }

      if(equity_drawdown >
         m_statistics.maximum_equity_drawdown_percent)
        {
         m_statistics.maximum_equity_drawdown_percent =
            equity_drawdown;
        }
     }

   //+------------------------------------------------------------------+
   //| Evaluate complete Portfolio health.                             |
   //+------------------------------------------------------------------+
   bool EvaluateHealth(
      string &error_message)
     {
      m_health.Reset();

      error_message =
         "";

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Portfolio health-evaluation time.";

         return(false);
        }

      m_health.evaluation_time =
         current_time;

      m_health.registry_healthy =
         m_registry.IsInitialized();

      m_health.account_state_healthy =
         m_account_engine.IsInitialized() &&
         m_account_engine.IsStateAvailable();

      m_health.exposure_healthy =
         m_exposure_engine.IsInitialized() &&
         m_exposure_engine.IsExposureAvailable();

      m_health.margin_healthy =
         m_health.account_state_healthy;

      string statistics_error =
         "";

      m_health.statistics_healthy =
         FTSValidatePortfolioStatistics(
            m_statistics,
            statistics_error);

      m_health.unmanaged_exposure_detected =
         false;

      m_health.reconciliation_required =
         m_registry.ReconciliationCount() > 0 ||
         m_exposure_engine.ReconciliationRequired() ||
         m_limit_coordinator.ReconciliationRequired();

      m_health.limit_breached =
         m_exposure_engine.HasLimitBreach() ||
         m_account_engine.HasMarginLimitBreach() ||
         m_account_engine.HasDrawdownLimitBreach() ||
         m_limit_coordinator.HasBreach();

      const bool component_failure =
         !m_health.registry_healthy ||
         !m_health.account_state_healthy ||
         !m_health.exposure_healthy ||
         !m_health.margin_healthy ||
         !m_health.statistics_healthy ||
         !m_limit_coordinator.IsInitialized() ||
         !m_limit_coordinator.HasDecision();

      m_health.capital_safety_veto =
         component_failure ||
         m_account_engine.CapitalSafetyVeto() ||
         m_limit_coordinator.CapitalSafetyVeto() ||
         (m_config.fail_on_reconciliation_required &&
          m_health.reconciliation_required) ||
         (m_config.fail_on_unmanaged_exposure &&
          m_health.unmanaged_exposure_detected);

      if(m_state ==
         FTS_PORTFOLIO_ENGINE_SHUTDOWN)
        {
         m_health.health =
            FTS_PORTFOLIO_HEALTH_SHUTDOWN;

         m_health.operational =
            false;

         m_health.message =
            "Portfolio Engine is shut down.";
        }
      else
      if(component_failure)
        {
         m_health.health =
            FTS_PORTFOLIO_HEALTH_FAILED;

         m_health.operational =
            false;

         m_health.message =
            "One or more Portfolio Engine components are unavailable.";
        }
      else
      if(m_health.reconciliation_required)
        {
         m_health.health =
            FTS_PORTFOLIO_HEALTH_RECONCILIATION_REQUIRED;

         m_health.operational =
            false;

         m_health.message =
            "Portfolio reconciliation is required.";
        }
      else
      if(m_health.limit_breached)
        {
         m_health.health =
            FTS_PORTFOLIO_HEALTH_LIMIT_BREACH;

         m_health.operational =
            false;

         m_health.message =
            "One or more Portfolio limits are breached.";
        }
      else
      if(m_limit_coordinator.HasWarning())
        {
         m_health.health =
            FTS_PORTFOLIO_HEALTH_WARNING;

         m_health.operational =
            m_running &&
            !m_health.capital_safety_veto;

         m_health.message =
            "Portfolio Engine is operational with warnings.";
        }
      else
        {
         m_health.health =
            FTS_PORTFOLIO_HEALTH_HEALTHY;

         m_health.operational =
            m_running &&
            !m_health.capital_safety_veto;

         m_health.message =
            m_running ?
            "Portfolio Engine is healthy and operational." :
            "Portfolio Engine is healthy and stopped.";
        }

      m_health.last_error =
         component_failure ?
         statistics_error :
         "";

      m_health.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidatePortfolioHealth(
            m_health,
            validation_error))
        {
         m_health.health =
            FTS_PORTFOLIO_HEALTH_FAILED;

         m_health.operational =
            false;

         m_health.capital_safety_veto =
            true;

         m_health.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Apply health state to engine lifecycle.                         |
   //+------------------------------------------------------------------+
   void ApplyHealthState()
     {
      if(!m_initialized)
         return;

      if(m_health.health ==
         FTS_PORTFOLIO_HEALTH_FAILED)
        {
         m_state =
            FTS_PORTFOLIO_ENGINE_FAILED;

         m_running =
            false;

         return;
        }

      m_state =
         m_running ?
         FTS_PORTFOLIO_ENGINE_RUNNING :
         FTS_PORTFOLIO_ENGINE_STOPPED;
     }

   //+------------------------------------------------------------------+
   //| Rebuild exposure and safety using current account state.        |
   //+------------------------------------------------------------------+
   bool RebuildPortfolioState(
      SFTSPortfolioExposureBuildResult &exposure_result,
      SFTSPortfolioSafetyDecision      &safety_decision,
      string                           &error_message)
     {
      exposure_result.Reset();
      safety_decision.Reset();

      error_message =
         "";

      if(!m_account_engine.IsStateAvailable())
        {
         error_message =
            "Portfolio account state is unavailable for exposure rebuilding.";

         return(false);
        }

      const double account_equity =
         m_account_engine.Equity();

      if(!m_exposure_engine.RebuildExposure(
            m_registry,
            account_equity,
            exposure_result,
            error_message))
        {
         return(false);
        }

      if(!m_limit_coordinator.Evaluate(
            m_account_engine,
            m_exposure_engine,
            safety_decision,
            error_message))
        {
         return(false);
        }

      string health_error =
         "";

      if(!EvaluateHealth(
            health_error))
        {
         error_message =
            health_error;

         ApplyHealthState();

         return(false);
        }

      ApplyHealthState();

      UpdatePeakStatistics();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build one failed refresh contract.                              |
   //+------------------------------------------------------------------+
   bool RejectRefresh(
      const ulong                        refresh_id,
      const ENUM_FTS_PORTFOLIO_REFRESH_RESULT result_code,
      const string                       message,
      const datetime                     refresh_time,
      const ulong                        start_microseconds,
      SFTSPortfolioRefreshResult        &refresh_result,
      string                            &error_message)
     {
      RecordRefreshLatency(
         start_microseconds);

      refresh_result.result =
         result_code;

      refresh_result.refresh_id =
         refresh_id;

      refresh_result.refresh_time =
         refresh_time;

      refresh_result.elapsed_microseconds =
         CurrentMicroseconds() >= start_microseconds ?
         CurrentMicroseconds()-start_microseconds :
         0;

      refresh_result.completed =
         false;

      refresh_result.capital_safety_veto =
         true;

      refresh_result.valid =
         true;

      refresh_result.message =
         message;

      refresh_result.error_message =
         message;

      m_statistics.failed_refreshes++;

      RecordFailure(
         message);

      error_message =
         message;

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Process successful account refresh into complete Portfolio.     |
   //+------------------------------------------------------------------+
   bool CompleteRefresh(
      const ulong                         refresh_id,
      const datetime                      refresh_time,
      const ulong                         start_microseconds,
      SFTSPortfolioAccountRefreshResult  &account_result,
      SFTSPortfolioRefreshResult         &refresh_result,
      string                             &error_message)
     {
      refresh_result.account_result =
         account_result;

      refresh_result.account_refreshed =
         true;

      SFTSPortfolioExposureBuildResult exposure_result;
      exposure_result.Reset();

      SFTSPortfolioSafetyDecision safety_decision;
      safety_decision.Reset();

      string rebuild_error =
         "";

      if(!RebuildPortfolioState(
            exposure_result,
            safety_decision,
            rebuild_error))
        {
         refresh_result.exposure_result =
            exposure_result;

         refresh_result.safety_decision =
            safety_decision;

         refresh_result.exposure_rebuilt =
            exposure_result.completed;

         refresh_result.safety_evaluated =
            safety_decision.completed;

         const ENUM_FTS_PORTFOLIO_REFRESH_RESULT failure_result =
            !exposure_result.completed ?
            FTS_PORTFOLIO_REFRESH_RESULT_EXPOSURE_FAILED :
            !safety_decision.completed ?
            FTS_PORTFOLIO_REFRESH_RESULT_LIMIT_EVALUATION_FAILED :
            FTS_PORTFOLIO_REFRESH_RESULT_HEALTH_FAILED;

         return(
            RejectRefresh(
               refresh_id,
               failure_result,
               rebuild_error,
               refresh_time,
               start_microseconds,
               refresh_result,
               error_message));
        }

      refresh_result.exposure_result =
         exposure_result;

      refresh_result.safety_decision =
         safety_decision;

      refresh_result.exposure_rebuilt =
         true;

      refresh_result.safety_evaluated =
         true;

      refresh_result.health_evaluated =
         true;

      refresh_result.refresh_id =
         refresh_id;

      refresh_result.refresh_time =
         refresh_time;

      refresh_result.elapsed_microseconds =
         CurrentMicroseconds() >= start_microseconds ?
         CurrentMicroseconds()-start_microseconds :
         0;

      refresh_result.capital_safety_veto =
         safety_decision.capital_safety_veto ||
         m_health.capital_safety_veto;

      refresh_result.result =
         refresh_result.capital_safety_veto ?
         FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED_WITH_VETO :
         safety_decision.limit_warning ||
         m_health.health ==
            FTS_PORTFOLIO_HEALTH_WARNING ?
         FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED_WITH_WARNING :
         FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED;

      refresh_result.completed =
         true;

      refresh_result.valid =
         true;

      refresh_result.message =
         refresh_result.capital_safety_veto ?
         "Portfolio refresh completed with capital-safety veto." :
         refresh_result.result ==
            FTS_PORTFOLIO_REFRESH_RESULT_COMPLETED_WITH_WARNING ?
         "Portfolio refresh completed with warnings." :
         "Portfolio refresh completed successfully.";

      refresh_result.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidatePortfolioRefreshResult(
            refresh_result,
            validation_error))
        {
         return(
            RejectRefresh(
               refresh_id,
               FTS_PORTFOLIO_REFRESH_RESULT_INTERNAL_ERROR,
               validation_error,
               refresh_time,
               start_microseconds,
               refresh_result,
               error_message));
        }

      RecordRefreshLatency(
         start_microseconds);

      m_statistics.successful_refreshes++;

      m_statistics.latest_refresh_time =
         refresh_time;

      m_latest_refresh_time =
         refresh_time;

      m_latest_refresh_tick_ms =
         CurrentMilliseconds();

      if(refresh_result.capital_safety_veto)
        {
         m_statistics.vetoes++;

         m_statistics.limit_breaches++;

         m_statistics.latest_limit_breach_time =
            refresh_time;
        }
      else
      if(safety_decision.limit_warning)
        {
         m_statistics.limit_warnings++;
        }

      if(safety_decision.reconciliation_required)
        {
         m_statistics.reconciliation_requests++;
        }

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Rebuild after Registry mutation.                                |
   //+------------------------------------------------------------------+
   bool RebuildAfterMutation(
      string &error_message)
     {
      error_message =
         "";

      if(!m_account_engine.IsStateAvailable())
        {
         error_message =
            "Portfolio mutation succeeded, but account state is unavailable. Portfolio veto remains active.";

         RecordFailure(
            error_message);

         return(false);
        }

      SFTSPortfolioExposureBuildResult exposure_result;
      exposure_result.Reset();

      SFTSPortfolioSafetyDecision safety_decision;
      safety_decision.Reset();

      if(!RebuildPortfolioState(
            exposure_result,
            safety_decision,
            error_message))
        {
         RecordFailure(
            error_message);

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPortfolioEngine()
     {
      m_config.SetDefaults();

      m_statistics.Reset();
      m_health.Reset();

      m_state =
         FTS_PORTFOLIO_ENGINE_UNINITIALIZED;

      m_next_refresh_id =
         1;

      m_configuration_time =
         0;

      m_initialization_time =
         0;

      m_start_time =
         0;

      m_stop_time =
         0;

      m_latest_refresh_time =
         0;

      m_latest_refresh_tick_ms =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;
     }

   //+------------------------------------------------------------------+
   //| Configure Portfolio Engine.                                    |
   //+------------------------------------------------------------------+
   bool Configure(
      SFTSPortfolioConfig &configuration,
      string              &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Initialized Portfolio Engine cannot be reconfigured.";

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Portfolio configuration time.";

         return(false);
        }

      m_config =
         configuration;

      m_configuration_time =
         current_time;

      m_configured =
         true;

      m_state =
         FTS_PORTFOLIO_ENGINE_CONFIGURED;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize Portfolio Engine.                                   |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSPortfolioConfig &configuration,
      string              &error_message)
     {
      error_message =
         "";

      m_statistics.initialization_attempts++;

      if(m_initialized)
        {
         error_message =
            "Portfolio Engine is already initialized.";

         m_statistics.failed_initializations++;

         return(false);
        }

      m_state =
         FTS_PORTFOLIO_ENGINE_INITIALIZING;

      if(!m_configured)
        {
         if(!Configure(
               configuration,
               error_message))
           {
            m_statistics.failed_initializations++;

            m_state =
               FTS_PORTFOLIO_ENGINE_FAILED;

            return(false);
           }
        }
      else
        {
         string validation_error =
            "";

         if(!configuration.Validate(
               validation_error))
           {
            error_message =
               validation_error;

            m_statistics.failed_initializations++;

            m_state =
               FTS_PORTFOLIO_ENGINE_FAILED;

            return(false);
           }

         m_config =
            configuration;
        }

      string component_error =
         "";

      if(!m_registry.Initialize(
            m_config,
            component_error))
        {
         error_message =
            component_error;

         m_statistics.failed_initializations++;

         m_state =
            FTS_PORTFOLIO_ENGINE_FAILED;

         return(false);
        }

      if(!m_account_engine.Initialize(
            m_config,
            component_error))
        {
         m_registry.Shutdown();

         error_message =
            component_error;

         m_statistics.failed_initializations++;

         m_state =
            FTS_PORTFOLIO_ENGINE_FAILED;

         return(false);
        }

      if(!m_exposure_engine.Initialize(
            m_config,
            component_error))
        {
         m_account_engine.Shutdown();
         m_registry.Shutdown();

         error_message =
            component_error;

         m_statistics.failed_initializations++;

         m_state =
            FTS_PORTFOLIO_ENGINE_FAILED;

         return(false);
        }

      if(!m_limit_coordinator.Initialize(
            m_config,
            component_error))
        {
         m_exposure_engine.Shutdown();
         m_account_engine.Shutdown();
         m_registry.Shutdown();

         error_message =
            component_error;

         m_statistics.failed_initializations++;

         m_state =
            FTS_PORTFOLIO_ENGINE_FAILED;

         return(false);
        }

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         m_limit_coordinator.Shutdown();
         m_exposure_engine.Shutdown();
         m_account_engine.Shutdown();
         m_registry.Shutdown();

         error_message =
            "Unable to resolve Portfolio initialization time.";

         m_statistics.failed_initializations++;

         m_state =
            FTS_PORTFOLIO_ENGINE_FAILED;

         return(false);
        }

      m_statistics.Reset();

      m_statistics.initialization_attempts =
         1;

      m_statistics.successful_initializations =
         1;

      m_statistics.initialization_time =
         current_time;

      m_health.Reset();

      m_next_refresh_id =
         1;

      m_initialization_time =
         current_time;

      m_start_time =
         0;

      m_stop_time =
         0;

      m_latest_refresh_time =
         0;

      m_latest_refresh_tick_ms =
         0;

      m_initialized =
         true;

      m_running =
         false;

      m_state =
         FTS_PORTFOLIO_ENGINE_INITIALIZED;

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize with default configuration.                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      SFTSPortfolioConfig configuration;
      configuration.SetDefaults();

      return(
         Initialize(
            configuration,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Start Portfolio Engine.                                        |
   //+------------------------------------------------------------------+
   bool Start(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Uninitialized Portfolio Engine cannot start.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Portfolio Engine is already running.";

         return(false);
        }

      if(m_state ==
            FTS_PORTFOLIO_ENGINE_FAILED ||
         m_state ==
            FTS_PORTFOLIO_ENGINE_SHUTDOWN)
        {
         error_message =
            "Portfolio Engine cannot start from its current state.";

         return(false);
        }

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Portfolio start time.";

         return(false);
        }

      m_running =
         true;

      m_start_time =
         current_time;

      m_state =
         FTS_PORTFOLIO_ENGINE_RUNNING;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop Portfolio Engine.                                         |
   //+------------------------------------------------------------------+
   bool Stop(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Uninitialized Portfolio Engine cannot stop.";

         return(false);
        }

      if(!m_running)
        {
         if(m_state ==
            FTS_PORTFOLIO_ENGINE_STOPPED)
            return(true);

         error_message =
            "Portfolio Engine is not running.";

         return(false);
        }

      m_running =
         false;

      m_stop_time =
         FTSPortfolioSafeCurrentTime();

      m_state =
         FTS_PORTFOLIO_ENGINE_STOPPED;

      string health_error =
         "";

      if(m_account_engine.IsStateAvailable() &&
         m_exposure_engine.IsExposureAvailable() &&
         m_limit_coordinator.HasDecision())
        {
         EvaluateHealth(
            health_error);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Restart stopped Portfolio Engine.                              |
   //+------------------------------------------------------------------+
   bool Restart(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Uninitialized Portfolio Engine cannot restart.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Running Portfolio Engine does not require restart.";

         return(false);
        }

      if(m_state !=
         FTS_PORTFOLIO_ENGINE_STOPPED)
        {
         error_message =
            "Portfolio Engine can restart only from STOPPED state.";

         return(false);
        }

      return(
         Start(
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Refresh from authoritative broker account state.               |
   //+------------------------------------------------------------------+
   bool RefreshFromBroker(
      SFTSPortfolioRefreshResult &refresh_result,
      string                     &error_message,
      const bool                  enforce_throttle = true)
     {
      refresh_result.Reset();

      error_message =
         "";

      if(!RuntimeMutationAllowed(
            error_message))
        {
         return(false);
        }

      const datetime refresh_time =
         FTSPortfolioSafeCurrentTime();

      if(refresh_time <= 0 ||
         m_next_refresh_id == 0)
        {
         error_message =
            "Unable to allocate Portfolio refresh identity.";

         return(false);
        }

      const ulong refresh_id =
         m_next_refresh_id;

      m_next_refresh_id++;

      m_statistics.refresh_attempts++;

      const ulong start_microseconds =
         CurrentMicroseconds();

      const ulong current_tick_ms =
         CurrentMilliseconds();

      if(enforce_throttle &&
         m_latest_refresh_tick_ms > 0 &&
         current_tick_ms >=
            m_latest_refresh_tick_ms &&
         current_tick_ms-
            m_latest_refresh_tick_ms <
            (ulong)m_config.refresh_interval_milliseconds)
        {
         refresh_result.refresh_id =
            refresh_id;

         refresh_result.result =
            FTS_PORTFOLIO_REFRESH_RESULT_THROTTLED;

         refresh_result.refresh_time =
            refresh_time;

         refresh_result.throttled =
            true;

         refresh_result.completed =
            false;

         refresh_result.capital_safety_veto =
            CapitalSafetyVeto();

         refresh_result.valid =
            true;

         refresh_result.message =
            "Portfolio refresh was throttled.";

         return(false);
        }

      SFTSPortfolioAccountRefreshResult account_result;
      account_result.Reset();

      string account_error =
         "";

      if(!m_account_engine.RefreshFromBroker(
            account_result,
            account_error))
        {
         refresh_result.account_result =
            account_result;

         return(
            RejectRefresh(
               refresh_id,
               FTS_PORTFOLIO_REFRESH_RESULT_ACCOUNT_FAILED,
               account_error,
               refresh_time,
               start_microseconds,
               refresh_result,
               error_message));
        }

      return(
         CompleteRefresh(
            refresh_id,
            refresh_time,
            start_microseconds,
            account_result,
            refresh_result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Refresh from deterministic injected account state.             |
   //+------------------------------------------------------------------+
   bool RefreshInjected(
      SFTSPortfolioAccountInput  &account_input,
      SFTSPortfolioRefreshResult &refresh_result,
      string                     &error_message,
      const bool                  enforce_throttle = false)
     {
      refresh_result.Reset();

      error_message =
         "";

      if(!RuntimeMutationAllowed(
            error_message))
        {
         return(false);
        }

      const datetime refresh_time =
         account_input.capture_time > 0 ?
         account_input.capture_time :
         FTSPortfolioSafeCurrentTime();

      if(refresh_time <= 0 ||
         m_next_refresh_id == 0)
        {
         error_message =
            "Unable to allocate injected Portfolio refresh identity.";

         return(false);
        }

      const ulong refresh_id =
         m_next_refresh_id;

      m_next_refresh_id++;

      m_statistics.refresh_attempts++;

      const ulong start_microseconds =
         CurrentMicroseconds();

      const ulong current_tick_ms =
         CurrentMilliseconds();

      if(enforce_throttle &&
         m_latest_refresh_tick_ms > 0 &&
         current_tick_ms >=
            m_latest_refresh_tick_ms &&
         current_tick_ms-
            m_latest_refresh_tick_ms <
            (ulong)m_config.refresh_interval_milliseconds)
        {
         refresh_result.refresh_id =
            refresh_id;

         refresh_result.result =
            FTS_PORTFOLIO_REFRESH_RESULT_THROTTLED;

         refresh_result.refresh_time =
            refresh_time;

         refresh_result.throttled =
            true;

         refresh_result.completed =
            false;

         refresh_result.capital_safety_veto =
            CapitalSafetyVeto();

         refresh_result.valid =
            true;

         refresh_result.message =
            "Injected Portfolio refresh was throttled.";

         return(false);
        }

      SFTSPortfolioAccountRefreshResult account_result;
      account_result.Reset();

      string account_error =
         "";

      if(!m_account_engine.RefreshInjected(
            account_input,
            account_result,
            account_error))
        {
         refresh_result.account_result =
            account_result;

         return(
            RejectRefresh(
               refresh_id,
               FTS_PORTFOLIO_REFRESH_RESULT_ACCOUNT_FAILED,
               account_error,
               refresh_time,
               start_microseconds,
               refresh_result,
               error_message));
        }

      return(
         CompleteRefresh(
            refresh_id,
            refresh_time,
            start_microseconds,
            account_result,
            refresh_result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Register canonical Portfolio position.                         |
   //+------------------------------------------------------------------+
   bool RegisterPosition(
      SFTSPortfolioPosition                &candidate,
      SFTSPortfolioPosition                &registered_position,
      SFTSPortfolioRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      registered_position.Reset();
      operation_result.Reset();

      error_message =
         "";

      m_statistics.registration_attempts++;

      if(!RuntimeMutationAllowed(
            error_message))
        {
         m_statistics.rejected_registrations++;

         return(false);
        }

      if(!m_registry.RegisterPosition(
            candidate,
            registered_position,
            operation_result,
            error_message))
        {
         m_statistics.rejected_registrations++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.successful_registrations++;

      m_statistics.latest_registration_time =
         FTSPortfolioSafeCurrentTime();

      if(!RebuildAfterMutation(
            error_message))
        {
         return(false);
        }

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update canonical Portfolio position.                           |
   //+------------------------------------------------------------------+
   bool UpdatePosition(
      SFTSPortfolioPosition                &candidate,
      SFTSPortfolioPosition                &updated_position,
      SFTSPortfolioRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      updated_position.Reset();
      operation_result.Reset();

      error_message =
         "";

      m_statistics.update_attempts++;

      if(!RuntimeMutationAllowed(
            error_message))
        {
         m_statistics.rejected_updates++;

         return(false);
        }

      if(!m_registry.UpdatePosition(
            candidate,
            updated_position,
            operation_result,
            error_message))
        {
         m_statistics.rejected_updates++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.successful_updates++;

      m_statistics.latest_update_time =
         FTSPortfolioSafeCurrentTime();

      if(!RebuildAfterMutation(
            error_message))
        {
         return(false);
        }

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark Portfolio position reconciliation-required.               |
   //+------------------------------------------------------------------+
   bool MarkReconciliationRequired(
      const ulong                           portfolio_position_id,
      const string                          reason,
      SFTSPortfolioPosition                &updated_position,
      SFTSPortfolioRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      updated_position.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeMutationAllowed(
            error_message))
        {
         return(false);
        }

      if(!m_registry.MarkReconciliationRequired(
            portfolio_position_id,
            reason,
            updated_position,
            operation_result,
            error_message))
        {
         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.reconciliation_requests++;

      if(!RebuildAfterMutation(
            error_message))
        {
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark Portfolio position closed.                                |
   //+------------------------------------------------------------------+
   bool MarkPositionClosed(
      const ulong                           portfolio_position_id,
      const double                          close_price,
      const double                          realized_profit,
      const double                          swap,
      const double                          commission,
      const datetime                        close_time,
      SFTSPortfolioPosition                &closed_position,
      SFTSPortfolioRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      closed_position.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeMutationAllowed(
            error_message))
        {
         return(false);
        }

      if(!m_registry.MarkClosed(
            portfolio_position_id,
            close_price,
            realized_profit,
            swap,
            commission,
            close_time,
            closed_position,
            operation_result,
            error_message))
        {
         RecordFailure(
            error_message);

         return(false);
        }

      if(!RebuildAfterMutation(
            error_message))
        {
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Archive closed Portfolio position.                             |
   //+------------------------------------------------------------------+
   bool ArchivePosition(
      const ulong                           portfolio_position_id,
      SFTSPortfolioPosition                &archived_position,
      SFTSPortfolioRegistryOperationResult &operation_result,
      string                               &error_message)
     {
      archived_position.Reset();
      operation_result.Reset();

      error_message =
         "";

      if(!RuntimeMutationAllowed(
            error_message))
        {
         return(false);
        }

      if(!m_registry.ArchivePosition(
            portfolio_position_id,
            archived_position,
            operation_result,
            error_message))
        {
         RecordFailure(
            error_message);

         return(false);
        }

      if(!RebuildAfterMutation(
            error_message))
        {
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Registry position queries.                                     |
   //+------------------------------------------------------------------+
   bool GetPortfolioPosition(
      const ulong            portfolio_position_id,
      SFTSPortfolioPosition &position,
      string                &error_message)
     {
      position.Reset();

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.GetByPortfolioPositionId(
            portfolio_position_id,
            position,
            error_message));
     }

   bool GetPositionByManagedPositionId(
      const ulong            managed_position_id,
      SFTSPortfolioPosition &position,
      string                &error_message)
     {
      position.Reset();

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.GetByManagedPositionId(
            managed_position_id,
            position,
            error_message));
     }

   bool GetPositionByLifecycleId(
      const ulong            lifecycle_id,
      SFTSPortfolioPosition &position,
      string                &error_message)
     {
      position.Reset();

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.GetByLifecycleId(
            lifecycle_id,
            position,
            error_message));
     }

   bool GetPositionByExecutionRecordId(
      const ulong            execution_record_id,
      SFTSPortfolioPosition &position,
      string                &error_message)
     {
      position.Reset();

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.GetByExecutionRecordId(
            execution_record_id,
            position,
            error_message));
     }

   bool GetPositionByTicket(
      const ulong            position_ticket,
      SFTSPortfolioPosition &position,
      string                &error_message)
     {
      position.Reset();

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.GetByPositionTicket(
            position_ticket,
            position,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Registry copy queries.                                         |
   //+------------------------------------------------------------------+
   bool CopyAllPositions(
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.CopyAll(
            positions,
            copied_count,
            error_message));
     }

   bool CopyActivePositions(
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.CopyActive(
            positions,
            copied_count,
            error_message));
     }

   bool CopyClosedPositions(
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.CopyClosed(
            positions,
            copied_count,
            error_message));
     }

   bool CopyArchivedPositions(
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.CopyArchived(
            positions,
            copied_count,
            error_message));
     }

   bool CopyReconciliationPositions(
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.CopyReconciliationRequired(
            positions,
            copied_count,
            error_message));
     }

   bool CopyPositionsBySymbol(
      const string           symbol,
      SFTSPortfolioPosition &positions[],
      int                   &copied_count,
      string                &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.CopyBySymbol(
            symbol,
            positions,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Account and exposure queries.                                  |
   //+------------------------------------------------------------------+
   bool GetAccountState(
      SFTSPortfolioAccountState &account,
      string                    &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_account_engine.GetAccountState(
            account,
            error_message));
     }

   bool GetMarginState(
      SFTSPortfolioMarginState &margin,
      string                   &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_account_engine.GetMarginState(
            margin,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Override restored account peak state (REM-P18-001). A caller    |
   //| that has read a historical peak balance/equity from a persisted |
   //| source (e.g. during startup reconciliation) calls this after    |
   //| Initialize() to restore it, so the drawdown-equity veto's       |
   //| protective memory survives an EA/terminal restart.              |
   //+------------------------------------------------------------------+
   bool SetAccountPeakState(
      const double peak_balance,
      const double peak_equity,
      string      &error_message)
     {
      if(!m_initialized)
        {
         error_message =
            "Portfolio Engine is not initialized.";

         return(false);
        }

      return(
         m_account_engine.SetPeakState(
            peak_balance,
            peak_equity,
            error_message));
     }

   bool GetExposureState(
      SFTSPortfolioExposureState &exposure,
      string                     &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_exposure_engine.GetPortfolioExposure(
            exposure,
            error_message));
     }

   bool GetSymbolExposure(
      const string                  symbol,
      SFTSPortfolioSymbolExposure  &exposure,
      string                       &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_exposure_engine.GetSymbolExposure(
            symbol,
            exposure,
            error_message));
     }

   bool GetDirectionExposure(
      const ENUM_FTS_POSITION_DIRECTION direction,
      SFTSPortfolioDirectionExposure   &exposure,
      string                           &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_exposure_engine.GetDirectionExposure(
            direction,
            exposure,
            error_message));
     }

   bool CopySymbolExposures(
      SFTSPortfolioSymbolExposure &exposures[],
      int                         &copied_count,
      string                      &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_exposure_engine.CopySymbolExposures(
            exposures,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Safety queries.                                                 |
   //+------------------------------------------------------------------+
   bool GetLatestSafetyDecision(
      SFTSPortfolioSafetyDecision &decision,
      string                      &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_limit_coordinator.GetLatestDecision(
            decision,
            error_message));
     }

   bool CopyLatestLimitEvaluations(
      SFTSPortfolioLimitEvaluation &evaluations[],
      int                          &copied_count,
      string                       &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_limit_coordinator.CopyLatestEvaluations(
            evaluations,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return current Portfolio health.                               |
   //+------------------------------------------------------------------+
   bool GetHealth(
      SFTSPortfolioHealth &health,
      string              &error_message)
     {
      health.Reset();

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      if(!EvaluateHealth(
            error_message))
        {
         ApplyHealthState();

         return(false);
        }

      ApplyHealthState();

      health =
         m_health;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return component statistics.                                   |
   //+------------------------------------------------------------------+
   bool GetEngineStatistics(
      SFTSPortfolioStatistics &statistics,
      string                  &error_message)
     {
      statistics.Reset();

      if(!QueryAllowed(
            error_message))
         return(false);

      statistics =
         m_statistics;

      return(
         FTSValidatePortfolioStatistics(
            statistics,
            error_message));
     }

   bool GetRegistryStatistics(
      SFTSPortfolioRegistryStatistics &statistics,
      string                          &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_registry.GetStatistics(
            statistics,
            error_message));
     }

   bool GetExposureStatistics(
      SFTSPortfolioExposureStatistics &statistics,
      string                          &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_exposure_engine.GetStatistics(
            statistics,
            error_message));
     }

   bool GetAccountStatistics(
      SFTSPortfolioAccountStatistics &statistics,
      string                         &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_account_engine.GetStatistics(
            statistics,
            error_message));
     }

   bool GetLimitStatistics(
      SFTSPortfolioLimitCoordinatorStatistics &statistics,
      string                                  &error_message)
     {
      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_limit_coordinator.GetStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build complete Portfolio snapshot.                             |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSPortfolioSnapshot &snapshot,
      string                &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      SFTSPortfolioAccountState account;
      account.Reset();

      SFTSPortfolioMarginState margin;
      margin.Reset();

      SFTSPortfolioExposureState exposure;
      exposure.Reset();

      if(!m_account_engine.GetAccountState(
            account,
            error_message))
         return(false);

      if(!m_account_engine.GetMarginState(
            margin,
            error_message))
         return(false);

      if(!m_exposure_engine.GetPortfolioExposure(
            exposure,
            error_message))
         return(false);

      if(!EvaluateHealth(
            error_message))
        {
         ApplyHealthState();

         return(false);
        }

      ApplyHealthState();

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Portfolio snapshot time.";

         return(false);
        }

      snapshot.engine_state =
         m_state;

      snapshot.health =
         m_health.health;

      snapshot.account =
         account;

      snapshot.exposure =
         exposure;

      snapshot.margin =
         margin;

      snapshot.registered_positions =
         m_registry.PositionCount();

      snapshot.active_positions =
         m_registry.ActiveCount();

      snapshot.closed_positions =
         m_registry.ClosedCount()+
         m_registry.ArchivedCount();

      snapshot.symbol_count =
         m_exposure_engine.SymbolCount();

      snapshot.gross_exposure_percent =
         exposure.gross_exposure_percent;

      snapshot.net_exposure_percent =
         exposure.net_exposure_percent;

      snapshot.margin_usage_percent =
         margin.margin_usage_percent;

      snapshot.equity_drawdown_percent =
         account.equity_drawdown_percent;

      snapshot.floating_profit =
         exposure.total_floating_profit;

      snapshot.realized_profit =
         exposure.total_realized_profit;

      snapshot.net_profit =
         exposure.total_net_profit;

      snapshot.initialization_time =
         m_initialization_time;

      snapshot.latest_refresh_time =
         m_latest_refresh_time;

      snapshot.snapshot_time =
         current_time;

      snapshot.configured =
         m_configured;

      snapshot.initialized =
         m_initialized;

      snapshot.running =
         m_running;

      snapshot.synchronized =
         m_account_engine.IsStateAvailable() &&
         m_exposure_engine.IsExposureAvailable() &&
         m_limit_coordinator.HasDecision() &&
         exposure.active_positions ==
            m_registry.ActiveCount() &&
         exposure.symbol_count ==
            m_exposure_engine.SymbolCount();

      snapshot.limit_breached =
         m_health.limit_breached;

      snapshot.reconciliation_required =
         m_health.reconciliation_required;

      snapshot.capital_safety_veto =
         m_health.capital_safety_veto;

      snapshot.operational =
         IsOperational();

      snapshot.valid =
         true;

      snapshot.health_message =
         m_health.message;

      snapshot.last_error =
         StringLen(m_health.last_error) > 0 ?
         m_health.last_error :
         m_statistics.last_error;

      string validation_error =
         "";

      if(!FTSValidatePortfolioSnapshot(
            snapshot,
            validation_error))
        {
         snapshot.operational =
            false;

         snapshot.capital_safety_veto =
            true;

         snapshot.valid =
            false;

         snapshot.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Scalar status queries.                                         |
   //+------------------------------------------------------------------+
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
      return(m_running);
     }

   bool IsOperational()
     {
      return(
         m_initialized &&
         m_running &&
         m_state ==
            FTS_PORTFOLIO_ENGINE_RUNNING &&
         m_health.valid &&
         m_health.operational &&
         m_health.health ==
            FTS_PORTFOLIO_HEALTH_HEALTHY &&
         !m_health.capital_safety_veto &&
         !m_health.reconciliation_required &&
         !m_health.limit_breached);
     }

   bool CapitalSafetyVeto()
     {
      if(!m_initialized ||
         !m_account_engine.IsStateAvailable() ||
         !m_exposure_engine.IsExposureAvailable() ||
         !m_limit_coordinator.HasDecision())
         return(true);

      return(
         m_health.capital_safety_veto ||
         m_account_engine.CapitalSafetyVeto() ||
         m_limit_coordinator.CapitalSafetyVeto());
     }

   ENUM_FTS_PORTFOLIO_ENGINE_STATE State()
     {
      return(m_state);
     }

   ENUM_FTS_PORTFOLIO_HEALTH HealthState()
     {
      return(m_health.health);
     }

   int PositionCount()
     {
      return(
         m_initialized ?
         m_registry.PositionCount() :
         0);
     }

   int ActiveCount()
     {
      return(
         m_initialized ?
         m_registry.ActiveCount() :
         0);
     }

   int ClosedCount()
     {
      return(
         m_initialized ?
         m_registry.ClosedCount() :
         0);
     }

   int ArchivedCount()
     {
      return(
         m_initialized ?
         m_registry.ArchivedCount() :
         0);
     }

   int ReconciliationCount()
     {
      return(
         m_initialized ?
         m_registry.ReconciliationCount() :
         0);
     }

   int SymbolCount()
     {
      return(
         m_initialized ?
         m_exposure_engine.SymbolCount() :
         0);
     }

   double Balance()
     {
      return(
         m_account_engine.Balance());
     }

   double Equity()
     {
      return(
         m_account_engine.Equity());
     }

   double GrossExposurePercent()
     {
      return(
         m_exposure_engine.GrossExposurePercent());
     }

   double NetExposurePercent()
     {
      return(
         m_exposure_engine.NetExposurePercent());
     }

   double MarginUsagePercent()
     {
      return(
         m_account_engine.MarginUsagePercent());
     }

   double EquityDrawdownPercent()
     {
      return(
         m_account_engine.EquityDrawdownPercent());
     }

   //+------------------------------------------------------------------+
   //| Reset stopped Portfolio Engine.                                |
   //+------------------------------------------------------------------+
   bool Reset(
      string &error_message)
     {
      error_message =
         "";

      if(m_running)
        {
         error_message =
            "Running Portfolio Engine cannot be reset.";

         return(false);
        }

      m_limit_coordinator.Shutdown();
      m_exposure_engine.Shutdown();
      m_account_engine.Shutdown();
      m_registry.Shutdown();

      m_config.SetDefaults();

      m_statistics.Reset();
      m_health.Reset();

      m_state =
         FTS_PORTFOLIO_ENGINE_UNINITIALIZED;

      m_next_refresh_id =
         1;

      m_configuration_time =
         0;

      m_initialization_time =
         0;

      m_start_time =
         0;

      m_stop_time =
         0;

      m_latest_refresh_time =
         0;

      m_latest_refresh_tick_ms =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shutdown Portfolio Engine safely and idempotently.             |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(m_state ==
            FTS_PORTFOLIO_ENGINE_SHUTDOWN &&
         !m_initialized &&
         !m_running)
        {
         return(true);
        }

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

      m_limit_coordinator.Shutdown();
      m_exposure_engine.Shutdown();
      m_account_engine.Shutdown();
      m_registry.Shutdown();

      const datetime current_time =
         FTSPortfolioSafeCurrentTime();

      m_health.Reset();

      m_health.health =
         FTS_PORTFOLIO_HEALTH_SHUTDOWN;

      m_health.registry_healthy =
         false;

      m_health.account_state_healthy =
         false;

      m_health.exposure_healthy =
         false;

      m_health.margin_healthy =
         false;

      m_health.statistics_healthy =
         true;

      m_health.unmanaged_exposure_detected =
         false;

      m_health.reconciliation_required =
         false;

      m_health.limit_breached =
         false;

      m_health.capital_safety_veto =
         true;

      m_health.operational =
         false;

      m_health.valid =
         true;

      m_health.evaluation_time =
         current_time;

      m_health.message =
         "Portfolio Engine is shut down.";

      m_health.last_error =
         "";

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_state =
         FTS_PORTFOLIO_ENGINE_SHUTDOWN;

      m_next_refresh_id =
         1;

      m_initialization_time =
         0;

      m_start_time =
         0;

      m_stop_time =
         current_time;

      m_latest_refresh_time =
         0;

      m_latest_refresh_tick_ms =
         0;

      return(true);
     }
  };

#endif
//+------------------------------------------------------------------+