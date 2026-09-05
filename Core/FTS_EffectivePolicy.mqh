//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_EffectivePolicy.mqh                                 |
//| Phase:   27 - End-to-End Validation                              |
//| Part:    3B.1 - Effective Policy Contract Correction             |
//| Purpose: Build and validate one immutable runtime policy.        |
//+------------------------------------------------------------------+
#ifndef FTS_EFFECTIVE_POLICY_MQH
#define FTS_EFFECTIVE_POLICY_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>

#define FTS_EFFECTIVE_POLICY_VERSION_MAJOR 1
#define FTS_EFFECTIVE_POLICY_VERSION_MINOR 0
#define FTS_EFFECTIVE_POLICY_VERSION_PATCH 0

//+------------------------------------------------------------------+
//| Return a usable current time without integration-layer coupling. |
//+------------------------------------------------------------------+
datetime FTSEffectivePolicySafeCurrentTime()
  {
   datetime current_time=TimeCurrent();

   if(current_time<=0)
      current_time=TimeTradeServer();

   if(current_time<=0)
      current_time=TimeLocal();

   return(current_time);
  }

//+------------------------------------------------------------------+
//| Immutable effective runtime policy snapshot.                     |
//+------------------------------------------------------------------+
struct SFTSEffectivePolicySnapshot
  {
   string configuration_name;
   string symbol;
   ENUM_TIMEFRAMES chart_timeframe;

   int timer_interval_seconds;
   int recovery_interval_seconds;
   int health_check_interval_seconds;
   int portfolio_reconciliation_interval_seconds;
   int analytics_maintenance_interval_seconds;

   bool process_analysis_on_closed_bar;
   bool process_position_management_on_tick;
   bool process_emergency_risk_on_tick;
   bool process_trade_transactions;
   bool enable_timer_maintenance;

   bool require_symbol_synchronization;
   bool require_terminal_connection;
   bool require_terminal_trade_permission;
   bool require_mql_trade_permission;

   bool require_recovery_before_entries;
   bool require_portfolio_synchronization;
   bool require_lifecycle_synchronization;
   bool require_critical_health_gate;

   bool enable_analytics;
   bool enable_offline_optimization;
   bool enable_ai_runtime;

   bool disable_entries_on_degraded_health;
   bool allow_existing_position_management_when_gated;
   bool fail_initialization_on_optional_module_failure;

   ulong strategy_id;
   long magic_number;
   int maximum_recent_event_keys;

   datetime generated_time;
   bool valid;
   string error_message;

   void Reset()
     {
      configuration_name="";
      symbol="";
      chart_timeframe=PERIOD_CURRENT;

      timer_interval_seconds=0;
      recovery_interval_seconds=0;
      health_check_interval_seconds=0;
      portfolio_reconciliation_interval_seconds=0;
      analytics_maintenance_interval_seconds=0;

      process_analysis_on_closed_bar=false;
      process_position_management_on_tick=false;
      process_emergency_risk_on_tick=false;
      process_trade_transactions=false;
      enable_timer_maintenance=false;

      require_symbol_synchronization=false;
      require_terminal_connection=false;
      require_terminal_trade_permission=false;
      require_mql_trade_permission=false;

      require_recovery_before_entries=false;
      require_portfolio_synchronization=false;
      require_lifecycle_synchronization=false;
      require_critical_health_gate=false;

      enable_analytics=false;
      enable_offline_optimization=false;
      enable_ai_runtime=false;

      disable_entries_on_degraded_health=false;
      allow_existing_position_management_when_gated=false;
      fail_initialization_on_optional_module_failure=false;

      strategy_id=0;
      magic_number=0;
      maximum_recent_event_keys=0;

      generated_time=0;
      valid=false;
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Effective policy snapshot is not marked valid.";
         return(false);
        }

      if(StringLen(configuration_name)==0 ||
         StringLen(symbol)==0 ||
         chart_timeframe==PERIOD_CURRENT)
        {
         validation_error="Effective policy identity is invalid.";
         return(false);
        }

      if(timer_interval_seconds<=0 ||
         recovery_interval_seconds<=0 ||
         health_check_interval_seconds<=0 ||
         portfolio_reconciliation_interval_seconds<=0 ||
         analytics_maintenance_interval_seconds<=0)
        {
         validation_error="Effective policy intervals must be positive.";
         return(false);
        }

      if(strategy_id==0 ||
         magic_number<=0 ||
         maximum_recent_event_keys<=0)
        {
         validation_error="Effective policy strategy identity is invalid.";
         return(false);
        }

      if(enable_ai_runtime)
        {
         validation_error="AI runtime is prohibited in Failure_To_Success v1.0.";
         return(false);
        }

      if(!require_recovery_before_entries ||
         !require_critical_health_gate ||
         !process_trade_transactions)
        {
         validation_error="Effective policy disables a mandatory safety control.";
         return(false);
        }

      if(generated_time<=0)
        {
         validation_error="Effective policy generation time is invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Builds one validated immutable effective policy snapshot.        |
//+------------------------------------------------------------------+
class CFTSEffectivePolicyBuilder
  {
public:
   bool Build(
      const string configuration_name,
      const string symbol,
      const ENUM_TIMEFRAMES chart_timeframe,
      const int timer_interval_seconds,
      const int recovery_interval_seconds,
      const int health_check_interval_seconds,
      const int portfolio_reconciliation_interval_seconds,
      const int analytics_maintenance_interval_seconds,
      const bool process_analysis_on_closed_bar,
      const bool process_position_management_on_tick,
      const bool process_emergency_risk_on_tick,
      const bool process_trade_transactions,
      const bool enable_timer_maintenance,
      const bool require_symbol_synchronization,
      const bool require_terminal_connection,
      const bool require_terminal_trade_permission,
      const bool require_mql_trade_permission,
      const bool require_recovery_before_entries,
      const bool require_portfolio_synchronization,
      const bool require_lifecycle_synchronization,
      const bool require_critical_health_gate,
      const bool enable_analytics,
      const bool enable_offline_optimization,
      const bool enable_ai_runtime,
      const bool disable_entries_on_degraded_health,
      const bool allow_existing_position_management_when_gated,
      const bool fail_initialization_on_optional_module_failure,
      const ulong strategy_id,
      const long magic_number,
      const int maximum_recent_event_keys,
      SFTSEffectivePolicySnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();
      error_message="";

      snapshot.configuration_name=configuration_name;
      snapshot.symbol=symbol;
      snapshot.chart_timeframe=chart_timeframe;

      snapshot.timer_interval_seconds=timer_interval_seconds;
      snapshot.recovery_interval_seconds=recovery_interval_seconds;
      snapshot.health_check_interval_seconds=health_check_interval_seconds;
      snapshot.portfolio_reconciliation_interval_seconds=
         portfolio_reconciliation_interval_seconds;
      snapshot.analytics_maintenance_interval_seconds=
         analytics_maintenance_interval_seconds;

      snapshot.process_analysis_on_closed_bar=
         process_analysis_on_closed_bar;
      snapshot.process_position_management_on_tick=
         process_position_management_on_tick;
      snapshot.process_emergency_risk_on_tick=
         process_emergency_risk_on_tick;
      snapshot.process_trade_transactions=
         process_trade_transactions;
      snapshot.enable_timer_maintenance=
         enable_timer_maintenance;

      snapshot.require_symbol_synchronization=
         require_symbol_synchronization;
      snapshot.require_terminal_connection=
         require_terminal_connection;
      snapshot.require_terminal_trade_permission=
         require_terminal_trade_permission;
      snapshot.require_mql_trade_permission=
         require_mql_trade_permission;

      snapshot.require_recovery_before_entries=
         require_recovery_before_entries;
      snapshot.require_portfolio_synchronization=
         require_portfolio_synchronization;
      snapshot.require_lifecycle_synchronization=
         require_lifecycle_synchronization;
      snapshot.require_critical_health_gate=
         require_critical_health_gate;

      snapshot.enable_analytics=enable_analytics;
      snapshot.enable_offline_optimization=
         enable_offline_optimization;
      snapshot.enable_ai_runtime=enable_ai_runtime;

      snapshot.disable_entries_on_degraded_health=
         disable_entries_on_degraded_health;
      snapshot.allow_existing_position_management_when_gated=
         allow_existing_position_management_when_gated;
      snapshot.fail_initialization_on_optional_module_failure=
         fail_initialization_on_optional_module_failure;

      snapshot.strategy_id=strategy_id;
      snapshot.magic_number=magic_number;
      snapshot.maximum_recent_event_keys=
         maximum_recent_event_keys;

      snapshot.generated_time=
         FTSEffectivePolicySafeCurrentTime();
      snapshot.valid=true;

      string validation_error="";

      if(!snapshot.Validate(validation_error))
        {
         snapshot.valid=false;
         snapshot.error_message=validation_error;
         error_message=validation_error;
         return(false);
        }

      return(true);
     }
  };

#endif // FTS_EFFECTIVE_POLICY_MQH
