//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_SystemIntegrationEngine.mqh                         |
//| Phase:   26 - System Integration                                 |
//+------------------------------------------------------------------+
#ifndef FTS_SYSTEM_INTEGRATION_ENGINE_MQH
#define FTS_SYSTEM_INTEGRATION_ENGINE_MQH
//+------------------------------------------------------------------+
//| Core infrastructure.                                             |
//+------------------------------------------------------------------+
#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>
#include <Failure_To_Success/Core/FTS_EffectivePolicy.mqh>
#include <Failure_To_Success/Core/FTS_SnapshotCurrency.mqh>
#include <Failure_To_Success/Core/FTS_ExecutionPlanIntegrity.mqh>
#include <Failure_To_Success/Core/FTS_ConfirmationEntrySchedulingCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_TradingAuthorityGateCommitCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_EntryCandidateRiskAdapter.mqh>
#include <Failure_To_Success/Core/FTS_RiskDecisionApprovedPlanAdapter.mqh>
#include <Failure_To_Success/Core/FTS_ApprovedPlanExecutionRequestAdapter.mqh>
#include <Failure_To_Success/Core/FTS_BrokerConstraintExecutionIntentAdapter.mqh>
#include <Failure_To_Success/Core/FTS_ExecutionOwnershipConsumptionCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_DurablePersistenceFoundation.mqh>
#include <Failure_To_Success/Core/FTS_CapitalStatePersistence.mqh>
#include <Failure_To_Success/Core/FTS_VisualizationSnapshotCoordinator.mqh>
#include <Failure_To_Success/Config/FTS_Configuration.mqh>

//+------------------------------------------------------------------+
//| Market-analysis engines.                                         |
//+------------------------------------------------------------------+
#include <Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh>
#include <Failure_To_Success/TimeframeEngine/FTS_TimeframeEngine.mqh>
#include <Failure_To_Success/IndicatorEngine/FTS_IndicatorEngine.mqh>
#include <Failure_To_Success/MarketStructure/FTS_MarketStructureEngine.mqh>
#include <Failure_To_Success/Liquidity/FTS_LiquidityEngine.mqh>
#include <Failure_To_Success/OrderBlock/FTS_OrderBlockEngine.mqh>
#include <Failure_To_Success/FairValueGap/FTS_FairValueGapEngine.mqh>
#include <Failure_To_Success/MarketContext/FTS_MarketContextEngine.mqh>
#include <Failure_To_Success/Confirmation/FTS_ConfirmationEngine.mqh>

//+------------------------------------------------------------------+
//| Trading, lifecycle, portfolio, and recovery engines.             |
//+------------------------------------------------------------------+
#include <Failure_To_Success/Entry/FTS_EntryEngine.mqh>
#include <Failure_To_Success/Risk/FTS_RiskManagementEngine.mqh>
#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>
#include <Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh>
#include <Failure_To_Success/Portfolio/FTS_PortfolioEngine.mqh>
#include <Failure_To_Success/Recovery/FTS_RecoveryEngine.mqh>

//+------------------------------------------------------------------+
//| Analysis and offline optimization engines.                       |
//+------------------------------------------------------------------+
#include <Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh>
#include <Failure_To_Success/Optimization/FTS_OptimizationEngine.mqh>
#include <Failure_To_Success/Visualization/FTS_VisualizationEngine.mqh>

// AI Preparation is intentionally excluded from Failure_To_Success v1.0.
// Do not include FTS_AIPreparationEngine.mqh in this runtime module.

//+------------------------------------------------------------------+
//| Integration constants.                                           |
//+------------------------------------------------------------------+
#define FTS_INTEGRATION_VERSION_MAJOR              1
#define FTS_INTEGRATION_VERSION_MINOR              0
#define FTS_INTEGRATION_VERSION_PATCH              0

#define FTS_INTEGRATION_DEFAULT_TIMER_SECONDS       1
#define FTS_INTEGRATION_MIN_TIMER_SECONDS           1
#define FTS_INTEGRATION_MAX_TIMER_SECONDS           3600

// Discovery Item D9 (docs/institutional-roadmap/00-MASTER-ROADMAP.md): shared throttle interval for
// the recurring initial-closed-bar-synchronization-retry log (see ProcessTimer()). Kept as its own
// constant, matching Failure_To_Success.mq5's identically-named/valued constant for the sibling
// "Timer dashboard refresh failed" throttle -- not shared via #include since this header is included
// before that constant is declared in the root .mq5.
#define FTS_DASHBOARD_FAILURE_LOG_THROTTLE_SECONDS  60

#define FTS_INTEGRATION_DEFAULT_RECOVERY_INTERVAL   5
#define FTS_INTEGRATION_DEFAULT_HEALTH_INTERVAL     5
#define FTS_INTEGRATION_DEFAULT_PORTFOLIO_INTERVAL  5
#define FTS_INTEGRATION_DEFAULT_ANALYTICS_INTERVAL  30

#define FTS_INTEGRATION_MAX_RECENT_EVENT_KEYS       256
#define FTS_INTEGRATION_MAX_ERROR_LENGTH            1024
#define FTS_INTEGRATION_HEALTH_CACHE_MAX_AGE_SECONDS 10
#define FTS_INTEGRATION_HEALTH_HEARTBEAT_SECONDS      300

//+------------------------------------------------------------------+
//| Top-level integration lifecycle.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_INTEGRATION_STATE
  {
   FTS_INTEGRATION_STATE_CREATED = 0,
   FTS_INTEGRATION_STATE_CONFIGURED,
   FTS_INTEGRATION_STATE_INITIALIZING,
   FTS_INTEGRATION_STATE_RECOVERING,
   FTS_INTEGRATION_STATE_READY,
   FTS_INTEGRATION_STATE_RUNNING,
   FTS_INTEGRATION_STATE_DEGRADED,
   FTS_INTEGRATION_STATE_STOPPING,
   FTS_INTEGRATION_STATE_STOPPED,
   FTS_INTEGRATION_STATE_FAILED,
   FTS_INTEGRATION_STATE_SHUTTING_DOWN,
   FTS_INTEGRATION_STATE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Integration operation result.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_INTEGRATION_RESULT
  {
   FTS_INTEGRATION_RESULT_NONE = 0,
   FTS_INTEGRATION_RESULT_COMPLETED,
   FTS_INTEGRATION_RESULT_COMPLETED_WITH_WARNING,
   FTS_INTEGRATION_RESULT_PARTIAL,
   FTS_INTEGRATION_RESULT_REJECTED,
   FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,
   FTS_INTEGRATION_RESULT_NOT_CONFIGURED,
   FTS_INTEGRATION_RESULT_NOT_INITIALIZED,
   FTS_INTEGRATION_RESULT_NOT_RUNNING,
   FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
   FTS_INTEGRATION_RESULT_RECOVERY_GATE_CLOSED,
   FTS_INTEGRATION_RESULT_HEALTH_GATE_CLOSED,
   FTS_INTEGRATION_RESULT_DUPLICATE_EVENT,
   FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
   FTS_INTEGRATION_RESULT_SHUTDOWN_FAILURE
  };

//+------------------------------------------------------------------+
//| Integration health classification.                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_INTEGRATION_HEALTH
  {
   FTS_INTEGRATION_HEALTH_UNKNOWN = 0,
   FTS_INTEGRATION_HEALTH_HEALTHY,
   FTS_INTEGRATION_HEALTH_DEGRADED,
   FTS_INTEGRATION_HEALTH_UNHEALTHY,
   FTS_INTEGRATION_HEALTH_NOT_REQUIRED
  };

//+------------------------------------------------------------------+
//| Engine slot identity.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_INTEGRATION_ENGINE_SLOT
  {
   FTS_INTEGRATION_ENGINE_NONE = 0,

   FTS_INTEGRATION_ENGINE_RUNTIME_CONTEXT,
   FTS_INTEGRATION_ENGINE_MARKET_DATA,
   FTS_INTEGRATION_ENGINE_TIMEFRAME,
   FTS_INTEGRATION_ENGINE_INDICATOR,
   FTS_INTEGRATION_ENGINE_MARKET_STRUCTURE,
   FTS_INTEGRATION_ENGINE_LIQUIDITY,
   FTS_INTEGRATION_ENGINE_ORDER_BLOCK,
   FTS_INTEGRATION_ENGINE_CONFIRMATION,
   FTS_INTEGRATION_ENGINE_ENTRY,
   FTS_INTEGRATION_ENGINE_RISK,
   FTS_INTEGRATION_ENGINE_EXECUTION,
   FTS_INTEGRATION_ENGINE_POSITION_MANAGEMENT,
   FTS_INTEGRATION_ENGINE_TRADE_LIFECYCLE,
   FTS_INTEGRATION_ENGINE_PORTFOLIO,
   FTS_INTEGRATION_ENGINE_RECOVERY,
   FTS_INTEGRATION_ENGINE_ANALYTICS,
   FTS_INTEGRATION_ENGINE_OPTIMIZATION
  };


//+------------------------------------------------------------------+
//| Integration initialization dependency nodes.                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_INTEGRATION_DEPENDENCY_NODE
  {
   FTS_DEPENDENCY_NODE_NONE=0,
   FTS_DEPENDENCY_NODE_RUNTIME_CONTEXT,
   FTS_DEPENDENCY_NODE_SCHEDULER,
   FTS_DEPENDENCY_NODE_MARKET_ANALYSIS,
   FTS_DEPENDENCY_NODE_ENTRY,
   FTS_DEPENDENCY_NODE_RISK,
   FTS_DEPENDENCY_NODE_EXECUTION,
   FTS_DEPENDENCY_NODE_DOWNSTREAM,
   FTS_DEPENDENCY_NODE_RUNTIME_EVENTS,
   FTS_DEPENDENCY_NODE_VISUALIZATION,
   FTS_DEPENDENCY_NODE_COUNT
  };

//+------------------------------------------------------------------+
//| One deterministic initialization dependency record.              |
//+------------------------------------------------------------------+
struct SFTSIntegrationDependencyRecord
  {
   ENUM_FTS_INTEGRATION_DEPENDENCY_NODE node;
   string name;

   ENUM_FTS_INTEGRATION_DEPENDENCY_NODE dependencies[4];
   int dependency_count;

   bool required;
   bool configured;
   bool initialized;
   bool running;
   bool healthy;
   bool failed;

   datetime latest_transition_time;
   string error_message;

   void Reset()
     {
      node=FTS_DEPENDENCY_NODE_NONE;
      name="";

      for(int index=0;index<4;index++)
         dependencies[index]=FTS_DEPENDENCY_NODE_NONE;

      dependency_count=0;
      required=true;
      configured=false;
      initialized=false;
      running=false;
      healthy=false;
      failed=false;
      latest_transition_time=0;
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(node<=FTS_DEPENDENCY_NODE_NONE ||
         node>=FTS_DEPENDENCY_NODE_COUNT ||
         StringLen(name)==0 ||
         dependency_count<0 ||
         dependency_count>4)
        {
         validation_error=
            "Integration dependency record identity is invalid.";
         return(false);
        }

      for(int index=0;index<dependency_count;index++)
        {
         if(dependencies[index]<=FTS_DEPENDENCY_NODE_NONE ||
            dependencies[index]>=FTS_DEPENDENCY_NODE_COUNT ||
            dependencies[index]==node)
           {
            validation_error=
               "Integration dependency edge is invalid.";
            return(false);
           }
        }

      if(initialized && !configured)
        {
         validation_error=
            "Initialized dependency node is not configured.";
         return(false);
        }

      if(running && !initialized)
        {
         validation_error=
            "Running dependency node is not initialized.";
         return(false);
        }

      if(healthy && failed)
        {
         validation_error=
            "Dependency node cannot be healthy and failed simultaneously.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Dependency-manager audit.                                        |
//+------------------------------------------------------------------+
struct SFTSIntegrationDependencyAudit
  {
   int total_nodes;
   int required_nodes;
   int configured_nodes;
   int initialized_nodes;
   int healthy_nodes;
   int failed_nodes;

   bool graph_built;
   bool graph_valid;
   bool initialization_order_valid;
   bool all_required_initialized;
   bool valid;

   datetime audit_time;
   string message;
   string error_message;

   void Reset()
     {
      total_nodes=0;
      required_nodes=0;
      configured_nodes=0;
      initialized_nodes=0;
      healthy_nodes=0;
      failed_nodes=0;
      graph_built=false;
      graph_valid=false;
      initialization_order_valid=false;
      all_required_initialized=false;
      valid=false;
      audit_time=0;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Integration event origin.                                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_INTEGRATION_EVENT_SOURCE
  {
   FTS_INTEGRATION_EVENT_SOURCE_NONE = 0,
   FTS_INTEGRATION_EVENT_SOURCE_INIT,
   FTS_INTEGRATION_EVENT_SOURCE_TICK,
   FTS_INTEGRATION_EVENT_SOURCE_NEW_BAR,
   FTS_INTEGRATION_EVENT_SOURCE_TIMER,
   FTS_INTEGRATION_EVENT_SOURCE_TRADE_TRANSACTION,
   FTS_INTEGRATION_EVENT_SOURCE_RECOVERY,
   FTS_INTEGRATION_EVENT_SOURCE_HEALTH,
   FTS_INTEGRATION_EVENT_SOURCE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Convert integration state to text.                               |
//+------------------------------------------------------------------+
string FTSIntegrationStateToString(
   const ENUM_FTS_INTEGRATION_STATE state)
  {
   switch(state)
     {
      case FTS_INTEGRATION_STATE_CREATED:
         return("CREATED");

      case FTS_INTEGRATION_STATE_CONFIGURED:
         return("CONFIGURED");

      case FTS_INTEGRATION_STATE_INITIALIZING:
         return("INITIALIZING");

      case FTS_INTEGRATION_STATE_RECOVERING:
         return("RECOVERING");

      case FTS_INTEGRATION_STATE_READY:
         return("READY");

      case FTS_INTEGRATION_STATE_RUNNING:
         return("RUNNING");

      case FTS_INTEGRATION_STATE_DEGRADED:
         return("DEGRADED");

      case FTS_INTEGRATION_STATE_STOPPING:
         return("STOPPING");

      case FTS_INTEGRATION_STATE_STOPPED:
         return("STOPPED");

      case FTS_INTEGRATION_STATE_FAILED:
         return("FAILED");

      case FTS_INTEGRATION_STATE_SHUTTING_DOWN:
         return("SHUTTING_DOWN");

      case FTS_INTEGRATION_STATE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert integration result to text.                              |
//+------------------------------------------------------------------+
string FTSIntegrationResultToString(
   const ENUM_FTS_INTEGRATION_RESULT result)
  {
   switch(result)
     {
      case FTS_INTEGRATION_RESULT_NONE:
         return("NONE");

      case FTS_INTEGRATION_RESULT_COMPLETED:
         return("COMPLETED");

      case FTS_INTEGRATION_RESULT_COMPLETED_WITH_WARNING:
         return("COMPLETED_WITH_WARNING");

      case FTS_INTEGRATION_RESULT_PARTIAL:
         return("PARTIAL");

      case FTS_INTEGRATION_RESULT_REJECTED:
         return("REJECTED");

      case FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION:
         return("INVALID_CONFIGURATION");

      case FTS_INTEGRATION_RESULT_NOT_CONFIGURED:
         return("NOT_CONFIGURED");

      case FTS_INTEGRATION_RESULT_NOT_INITIALIZED:
         return("NOT_INITIALIZED");

      case FTS_INTEGRATION_RESULT_NOT_RUNNING:
         return("NOT_RUNNING");

      case FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE:
         return("DEPENDENCY_FAILURE");

      case FTS_INTEGRATION_RESULT_RECOVERY_GATE_CLOSED:
         return("RECOVERY_GATE_CLOSED");

      case FTS_INTEGRATION_RESULT_HEALTH_GATE_CLOSED:
         return("HEALTH_GATE_CLOSED");

      case FTS_INTEGRATION_RESULT_DUPLICATE_EVENT:
         return("DUPLICATE_EVENT");

      case FTS_INTEGRATION_RESULT_RUNTIME_FAILURE:
         return("RUNTIME_FAILURE");

      case FTS_INTEGRATION_RESULT_SHUTDOWN_FAILURE:
         return("SHUTDOWN_FAILURE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Return a usable current time.                                    |
//+------------------------------------------------------------------+
datetime FTSIntegrationSafeCurrentTime()
  {
   datetime current_time=TimeCurrent();

   if(current_time<=0)
      current_time=TimeLocal();

   return(current_time);
  }

//+------------------------------------------------------------------+
//| Safe elapsed microseconds.                                       |
//+------------------------------------------------------------------+
ulong FTSIntegrationElapsedMicroseconds(
   const ulong start_microseconds)
  {
   const ulong current_microseconds=(ulong)GetMicrosecondCount();

   if(current_microseconds<start_microseconds)
      return(0);

   return(current_microseconds-start_microseconds);
  }

//+------------------------------------------------------------------+
//| Integration configuration.                                       |
//+------------------------------------------------------------------+
struct SFTSSystemIntegrationConfig
  {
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

   bool enable_scheduled_confirmation;
   bool enable_scheduled_entry;
   int scheduling_permit_ttl_seconds;

   bool enable_ai_runtime;

   bool disable_entries_on_degraded_health;
   bool allow_existing_position_management_when_gated;
   bool fail_initialization_on_optional_module_failure;

   ulong strategy_id;
   long magic_number;

   int maximum_recent_event_keys;

   string persistence_directory_name;
   string persistence_file_prefix;
   bool persistence_use_common_files;
   bool persistence_flush_after_write;
   bool persistence_allow_overwrite;
   bool persistence_delete_closed_records;
   bool broker_snapshot_require_exact_ticket;
   bool broker_snapshot_allow_unique_fallback;

   // Phase 27.5.1: authoritative Order Block visualization diagnostics.
   bool visualization_order_block_diagnostic_mode;
   bool visualization_show_historical_order_blocks;
   bool visualization_show_mitigated_order_blocks;
   int visualization_recent_order_block_limit;
   int visualization_order_block_opacity_percent;
   int visualization_mitigated_order_block_opacity_percent;
   color visualization_bullish_order_block_color;
   color visualization_bearish_order_block_color;

   // Inputs Interface Program: operator-facing visualization controls that map 1:1 to an existing
   // SFTSVisualizationConfig capability. Defaults mirror the visualization engine's own Reset()
   // defaults so an operator who changes nothing sees identical rendering to before this wiring.
   ENUM_BASE_CORNER visualization_dashboard_corner;
   int    visualization_dashboard_x;
   int    visualization_dashboard_y;
   string visualization_dashboard_font_name;
   int    visualization_dashboard_font_size;
   int    visualization_dashboard_padding;
   int    visualization_dashboard_row_gap;
   int    visualization_dashboard_section_gap;
   int    visualization_line_width;

   bool visualization_show_historical_structure;
   bool visualization_show_raw_swing_labels;
   int  visualization_recent_structure_marker_limit;
   int  visualization_recent_structure_break_limit;

   bool visualization_show_historical_liquidity;
   bool visualization_show_swept_liquidity;
   bool visualization_show_expired_liquidity;
   int  visualization_recent_liquidity_zone_limit;
   int  visualization_liquidity_opacity_percent;

   bool visualization_show_historical_fair_value_gaps;
   bool visualization_show_mitigated_fair_value_gaps;
   int  visualization_recent_fair_value_gap_limit;
   int  visualization_fair_value_gap_opacity_percent;
   int  visualization_mitigated_fair_value_gap_opacity_percent;

   color visualization_bullish_fvg_color;
   color visualization_bearish_fvg_color;
   color visualization_liquidity_buy_side_color;
   color visualization_liquidity_sell_side_color;
   color visualization_entry_line_color;
   color visualization_stop_loss_line_color;
   color visualization_take_profit_1_color;
   color visualization_take_profit_2_color;
   color visualization_take_profit_3_color;

   int visualization_risk_zone_opacity_percent;
   int visualization_reward_zone_opacity_percent;

   bool visualization_show_pending_trade_plans;
   bool visualization_show_vetoed_trade_plans;
   bool visualization_show_trade_plan_metrics;
   int  visualization_trade_plan_extension_bars;
   int  visualization_trade_plan_label_offset_points;

   // Discovery Item D6 (Authoritative Configuration Wiring Gap): the operator-facing Risk/Signal
   // policy values, built and validated by CFTSConfiguration in the root EA's
   // FTSRootBuildConfiguration(). operator_policy_provided distinguishes a caller that deliberately
   // supplied these (the root EA) from one that did not (e.g. a test harness constructing this struct
   // directly) -- when false, every consuming Initialize*Subsystem()/Configure*() call leaves its
   // engine's own SetDefaults() value untouched, exactly matching pre-D6 behavior.
   SFTSRiskPolicyConfig   operator_risk_policy;
   SFTSSignalPolicyConfig operator_signal_policy;
   bool                   operator_policy_provided;

   bool valid;

   string configuration_name;
   string error_message;

   void Reset()
     {
      symbol="";
      chart_timeframe=PERIOD_CURRENT;

      timer_interval_seconds=
         FTS_INTEGRATION_DEFAULT_TIMER_SECONDS;

      recovery_interval_seconds=
         FTS_INTEGRATION_DEFAULT_RECOVERY_INTERVAL;

      health_check_interval_seconds=
         FTS_INTEGRATION_DEFAULT_HEALTH_INTERVAL;

      portfolio_reconciliation_interval_seconds=
         FTS_INTEGRATION_DEFAULT_PORTFOLIO_INTERVAL;

      analytics_maintenance_interval_seconds=
         FTS_INTEGRATION_DEFAULT_ANALYTICS_INTERVAL;

      process_analysis_on_closed_bar=true;
      process_position_management_on_tick=true;
      process_emergency_risk_on_tick=true;
      process_trade_transactions=true;
      enable_timer_maintenance=true;

      require_symbol_synchronization=true;
      require_terminal_connection=true;
      require_terminal_trade_permission=false;
      require_mql_trade_permission=false;

      require_recovery_before_entries=true;
      require_portfolio_synchronization=true;
      require_lifecycle_synchronization=true;
      require_critical_health_gate=true;

      enable_analytics=true;
      enable_offline_optimization=false;

      enable_scheduled_confirmation=true;
      enable_scheduled_entry=true;
      scheduling_permit_ttl_seconds=
         FTS_SCHEDULER_DEFAULT_TTL_SECONDS;

      enable_ai_runtime=false;

      disable_entries_on_degraded_health=true;
      allow_existing_position_management_when_gated=true;
      fail_initialization_on_optional_module_failure=false;

      strategy_id=26000001;
      magic_number=26000001;

      maximum_recent_event_keys=
         FTS_INTEGRATION_MAX_RECENT_EVENT_KEYS;

      persistence_directory_name="Failure_To_Success\\TradePlans";
      persistence_file_prefix="FTS_TradePlan_";
      persistence_use_common_files=true;
      persistence_flush_after_write=true;
      persistence_allow_overwrite=true;
      persistence_delete_closed_records=false;
      broker_snapshot_require_exact_ticket=false;
      broker_snapshot_allow_unique_fallback=true;

      visualization_order_block_diagnostic_mode=false;
      visualization_show_historical_order_blocks=false;
      visualization_show_mitigated_order_blocks=true;
      visualization_recent_order_block_limit=6;
      visualization_order_block_opacity_percent=34;
      visualization_mitigated_order_block_opacity_percent=16;
      visualization_bullish_order_block_color=C'32,120,52';
      visualization_bearish_order_block_color=C'160,52,52';

      visualization_dashboard_corner=CORNER_LEFT_UPPER;
      visualization_dashboard_x=8;
      visualization_dashboard_y=18;
      visualization_dashboard_font_name="Consolas";
      visualization_dashboard_font_size=9;
      visualization_dashboard_padding=8;
      visualization_dashboard_row_gap=3;
      visualization_dashboard_section_gap=3;
      visualization_line_width=1;

      visualization_show_historical_structure=false;
      visualization_show_raw_swing_labels=false;
      visualization_recent_structure_marker_limit=24;
      visualization_recent_structure_break_limit=8;

      visualization_show_historical_liquidity=false;
      visualization_show_swept_liquidity=false;
      visualization_show_expired_liquidity=false;
      visualization_recent_liquidity_zone_limit=8;
      visualization_liquidity_opacity_percent=24;

      visualization_show_historical_fair_value_gaps=false;
      visualization_show_mitigated_fair_value_gaps=true;
      visualization_recent_fair_value_gap_limit=6;
      visualization_fair_value_gap_opacity_percent=28;
      visualization_mitigated_fair_value_gap_opacity_percent=14;

      visualization_bullish_fvg_color=C'70,105,155';
      visualization_bearish_fvg_color=C'120,86,96';
      visualization_liquidity_buy_side_color=C'30,110,60';
      visualization_liquidity_sell_side_color=C'150,45,45';
      visualization_entry_line_color=clrDeepSkyBlue;
      visualization_stop_loss_line_color=clrTomato;
      visualization_take_profit_1_color=clrLimeGreen;
      visualization_take_profit_2_color=clrLimeGreen;
      visualization_take_profit_3_color=clrLimeGreen;

      visualization_risk_zone_opacity_percent=28;
      visualization_reward_zone_opacity_percent=24;

      visualization_show_pending_trade_plans=true;
      visualization_show_vetoed_trade_plans=true;
      visualization_show_trade_plan_metrics=true;
      visualization_trade_plan_extension_bars=12;
      visualization_trade_plan_label_offset_points=8;

      operator_risk_policy.SetDefaults();
      operator_signal_policy.SetDefaults();
      operator_policy_provided=false;

      valid=false;

      configuration_name="";
      error_message="";
     }

   void SetDefaults(
      const string configured_symbol,
      const ENUM_TIMEFRAMES configured_timeframe)
     {
      Reset();

      symbol=configured_symbol;
      chart_timeframe=configured_timeframe;

      configuration_name=
         "Failure_To_Success_System_Integration_Default";

      valid=true;
     }

   bool Validate(
      string &validation_error)
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "System Integration configuration is not marked valid.";

         return(false);
        }

      if(StringLen(symbol)==0)
        {
         validation_error=
            "System Integration symbol is required.";

         return(false);
        }

      if(chart_timeframe==PERIOD_CURRENT)
        {
         validation_error=
            "System Integration chart timeframe must be explicit.";

         return(false);
        }

      if(timer_interval_seconds<
            FTS_INTEGRATION_MIN_TIMER_SECONDS ||
         timer_interval_seconds>
            FTS_INTEGRATION_MAX_TIMER_SECONDS)
        {
         validation_error=
            "System Integration timer interval is outside supported bounds.";

         return(false);
        }

      if(recovery_interval_seconds<=0 ||
         health_check_interval_seconds<=0 ||
         portfolio_reconciliation_interval_seconds<=0 ||
         analytics_maintenance_interval_seconds<=0)
        {
         validation_error=
            "System Integration maintenance intervals must be positive.";

         return(false);
        }

      if(strategy_id==0)
        {
         validation_error=
            "System Integration strategy ID must be positive.";

         return(false);
        }

      if(magic_number<=0)
        {
         validation_error=
            "System Integration magic number must be positive.";

         return(false);
        }

      if(maximum_recent_event_keys<=0 ||
         maximum_recent_event_keys>
            FTS_INTEGRATION_MAX_RECENT_EVENT_KEYS)
        {
         validation_error=
            "System Integration recent-event capacity is invalid.";

         return(false);
        }

      if(!enable_scheduled_confirmation ||
         !enable_scheduled_entry)
        {
         validation_error=
            "Part 6H requires scheduled Confirmation and Entry.";

         return(false);
        }

      if(scheduling_permit_ttl_seconds<1 ||
         scheduling_permit_ttl_seconds>
            FTS_SCHEDULER_MAX_TTL_SECONDS)
        {
         validation_error=
            "Confirmation/Entry scheduling permit TTL is invalid.";

         return(false);
        }

      if(enable_ai_runtime)
        {
         validation_error=
            "AI runtime integration is prohibited in Failure_To_Success v1.0.";

         return(false);
        }

      if(!require_recovery_before_entries)
        {
         validation_error=
            "Recovery-before-entry gating cannot be disabled.";

         return(false);
        }

      if(!require_critical_health_gate)
        {
         validation_error=
            "Critical system health gating cannot be disabled.";

         return(false);
        }

      if(!process_trade_transactions)
        {
         validation_error=
            "Trade-transaction routing cannot be disabled.";

         return(false);
        }

      if(visualization_recent_order_block_limit<1 ||
         visualization_recent_order_block_limit>32 ||
         visualization_order_block_opacity_percent<0 ||
         visualization_order_block_opacity_percent>100 ||
         visualization_mitigated_order_block_opacity_percent<0 ||
         visualization_mitigated_order_block_opacity_percent>100)
        {
         validation_error=
            "Order Block visualization diagnostic configuration is invalid.";
         return(false);
        }

      if(StringLen(configuration_name)==0)
        {
         validation_error=
            "System Integration configuration name is required.";

         return(false);
        }

      if(StringLen(persistence_directory_name)==0 ||
         StringLen(persistence_file_prefix)==0 ||
         !persistence_flush_after_write)
        {
         validation_error=
            "Durable persistence requires a directory, file prefix, and flush-after-write.";
         return(false);
        }

      if(!broker_snapshot_require_exact_ticket &&
         !broker_snapshot_allow_unique_fallback)
        {
         validation_error=
            "Broker snapshot authority has no permitted resolution route.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| One integration operation result.                                |
//+------------------------------------------------------------------+
struct SFTSSystemIntegrationOperationResult
  {
   ulong operation_id;

   ENUM_FTS_INTEGRATION_RESULT result;
   ENUM_FTS_INTEGRATION_EVENT_SOURCE source;

   datetime operation_time;

   ulong elapsed_microseconds;

   bool completed;
   bool successful;
   bool warning;

   bool trading_gate_open;
   bool recovery_gate_open;
   bool health_gate_open;

   bool duplicate_suppressed;
   bool capital_safety_veto;

   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      operation_id=0;

      result=FTS_INTEGRATION_RESULT_NONE;
      source=FTS_INTEGRATION_EVENT_SOURCE_NONE;

      operation_time=0;

      elapsed_microseconds=0;

      completed=false;
      successful=false;
      warning=false;

      trading_gate_open=false;
      recovery_gate_open=false;
      health_gate_open=false;

      duplicate_suppressed=false;
      capital_safety_veto=false;

      valid=false;

      message="";
      error_message="";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "System Integration operation result is not marked valid.";

         return(false);
        }

      if(operation_id==0 ||
         operation_time<=0)
        {
         validation_error=
            "System Integration operation identity is invalid.";

         return(false);
        }

      if(result<=FTS_INTEGRATION_RESULT_NONE ||
         result>FTS_INTEGRATION_RESULT_SHUTDOWN_FAILURE)
        {
         validation_error=
            "System Integration operation result code is invalid.";

         return(false);
        }

      if(source<=FTS_INTEGRATION_EVENT_SOURCE_NONE ||
         source>FTS_INTEGRATION_EVENT_SOURCE_SHUTDOWN)
        {
         validation_error=
            "System Integration operation source is invalid.";

         return(false);
        }

      if(successful && !completed)
        {
         validation_error=
            "Successful System Integration operation is incomplete.";

         return(false);
        }

      if(trading_gate_open &&
         (!recovery_gate_open || !health_gate_open))
        {
         validation_error=
            "Trading gate cannot open while Recovery or Health gate is closed.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Per-engine readiness record.                                     |
//+------------------------------------------------------------------+
struct SFTSIntegrationEngineReadiness
  {
   ENUM_FTS_INTEGRATION_ENGINE_SLOT slot;

   string engine_name;

   bool required;
   bool configured;
   bool initialized;
   bool running;
   bool healthy;
   bool synchronized;
   bool operational;

   ENUM_FTS_INTEGRATION_HEALTH health;

   datetime evaluation_time;
   datetime last_success_time;
   datetime last_failure_time;

   string message;
   string error_message;

   void Reset()
     {
      slot=FTS_INTEGRATION_ENGINE_NONE;

      engine_name="";

      required=false;
      configured=false;
      initialized=false;
      running=false;
      healthy=false;
      synchronized=false;
      operational=false;

      health=FTS_INTEGRATION_HEALTH_UNKNOWN;

      evaluation_time=0;
      last_success_time=0;
      last_failure_time=0;

      message="";
      error_message="";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error="";

      if(slot<=FTS_INTEGRATION_ENGINE_NONE ||
         slot>FTS_INTEGRATION_ENGINE_OPTIMIZATION)
        {
         validation_error=
            "Integration readiness slot is invalid.";

         return(false);
        }

      if(StringLen(engine_name)==0 ||
         evaluation_time<=0)
        {
         validation_error=
            "Integration readiness identity is invalid.";

         return(false);
        }

      if(operational &&
         (!configured ||
          !initialized ||
          !running ||
          !healthy))
        {
         validation_error=
            "Operational integration engine has inconsistent readiness state.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Top-level integration health.                                    |
//+------------------------------------------------------------------+
struct SFTSSystemIntegrationHealth
  {
   ENUM_FTS_INTEGRATION_STATE state;
   ENUM_FTS_INTEGRATION_RESULT latest_result;
   ENUM_FTS_INTEGRATION_HEALTH health;

   datetime evaluation_time;
   datetime configuration_time;
   datetime initialization_time;
   datetime latest_start_time;
   datetime latest_stop_time;
   datetime latest_tick_time;
   datetime latest_new_bar_time;
   datetime latest_timer_time;
   datetime latest_trade_transaction_time;
   datetime latest_recovery_time;
   datetime latest_failure_time;
   datetime latest_shutdown_time;

   int required_engine_count;
   int configured_engine_count;
   int initialized_engine_count;
   int running_engine_count;
   int healthy_engine_count;
   int degraded_engine_count;
   int unhealthy_engine_count;

   int optional_engine_count;
   int optional_healthy_engine_count;
   int optional_degraded_engine_count;
   int optional_unhealthy_engine_count;
   int optional_not_required_engine_count;

   string first_required_unhealthy_engine;
   string first_required_unhealthy_error;
   string first_optional_unhealthy_engine;
   string first_optional_unhealthy_error;
   string engine_health_summary;

   bool configured;
   bool initialized;
   bool running;

   bool terminal_connected;
   bool symbol_synchronized;
   bool terminal_trade_allowed;
   bool mql_trade_allowed;

   bool recovery_gate_open;
   bool portfolio_gate_open;
   bool lifecycle_gate_open;
   bool health_gate_open;
   bool trading_gate_open;

   bool entries_enabled;
   bool execution_enabled;
   bool position_management_enabled;

   bool scheduling_coordinator_operational;
   bool confirmation_scheduler_bound;
   bool entry_scheduler_bound;
   ENUM_FTS_SCHEDULE_PERMIT_STATE latest_confirmation_permit_state;
   ENUM_FTS_SCHEDULE_PERMIT_STATE latest_entry_permit_state;
   ulong latest_scheduled_cycle_id;

   bool ai_runtime_enabled;
   bool analytics_enabled;
   bool optimization_runtime_enabled;

   bool operational;
   bool valid;

   string message;
   string last_error;

   void Reset()
     {
      state=FTS_INTEGRATION_STATE_CREATED;
      latest_result=FTS_INTEGRATION_RESULT_NONE;
      health=FTS_INTEGRATION_HEALTH_UNKNOWN;

      evaluation_time=0;
      configuration_time=0;
      initialization_time=0;
      latest_start_time=0;
      latest_stop_time=0;
      latest_tick_time=0;
      latest_new_bar_time=0;
      latest_timer_time=0;
      latest_trade_transaction_time=0;
      latest_recovery_time=0;
      latest_failure_time=0;
      latest_shutdown_time=0;

      required_engine_count=0;
      configured_engine_count=0;
      initialized_engine_count=0;
      running_engine_count=0;
      healthy_engine_count=0;
      degraded_engine_count=0;
      unhealthy_engine_count=0;

      optional_engine_count=0;
      optional_healthy_engine_count=0;
      optional_degraded_engine_count=0;
      optional_unhealthy_engine_count=0;
      optional_not_required_engine_count=0;

      first_required_unhealthy_engine="";
      first_required_unhealthy_error="";
      first_optional_unhealthy_engine="";
      first_optional_unhealthy_error="";
      engine_health_summary="";

      configured=false;
      initialized=false;
      running=false;

      terminal_connected=false;
      symbol_synchronized=false;
      terminal_trade_allowed=false;
      mql_trade_allowed=false;

      recovery_gate_open=false;
      portfolio_gate_open=false;
      lifecycle_gate_open=false;
      health_gate_open=false;
      trading_gate_open=false;

      entries_enabled=false;
      execution_enabled=false;
      position_management_enabled=false;

      scheduling_coordinator_operational=false;
      confirmation_scheduler_bound=false;
      entry_scheduler_bound=false;
      latest_confirmation_permit_state=
         FTS_SCHEDULE_PERMIT_NONE;
      latest_entry_permit_state=
         FTS_SCHEDULE_PERMIT_NONE;
      latest_scheduled_cycle_id=0;

      ai_runtime_enabled=false;
      analytics_enabled=false;
      optimization_runtime_enabled=false;

      operational=false;
      valid=false;

      message="";
      last_error="";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "System Integration health is not marked valid.";

         return(false);
        }

      if(evaluation_time<=0)
        {
         validation_error=
            "System Integration health evaluation time is invalid.";

         return(false);
        }

      if(required_engine_count<0 ||
         configured_engine_count<0 ||
         initialized_engine_count<0 ||
         running_engine_count<0 ||
         healthy_engine_count<0 ||
         degraded_engine_count<0 ||
         unhealthy_engine_count<0 ||
         optional_engine_count<0 ||
         optional_healthy_engine_count<0 ||
         optional_degraded_engine_count<0 ||
         optional_unhealthy_engine_count<0 ||
         optional_not_required_engine_count<0)
        {
         validation_error=
            "System Integration health contains negative counts.";

         return(false);
        }

      if((confirmation_scheduler_bound ||
          entry_scheduler_bound) &&
         !scheduling_coordinator_operational)
        {
         validation_error=
            "Scheduler bindings exist while the scheduler is not operational.";

         return(false);
        }

      if(ai_runtime_enabled)
        {
         validation_error=
            "AI runtime must remain disabled in Failure_To_Success v1.0.";

         return(false);
        }

      if(trading_gate_open &&
         (!recovery_gate_open ||
          !portfolio_gate_open ||
          !lifecycle_gate_open ||
          !health_gate_open))
        {
         validation_error=
            "System Integration trading gate is inconsistent.";

         return(false);
        }

      if(entries_enabled && !trading_gate_open)
        {
         validation_error=
            "Entries cannot be enabled while the trading gate is closed.";

         return(false);
        }

      if(execution_enabled && !trading_gate_open)
        {
         validation_error=
            "Execution cannot be enabled while the trading gate is closed.";

         return(false);
        }

      if(operational &&
         (!configured ||
          !initialized ||
          !running ||
          !health_gate_open))
        {
         validation_error=
            "Operational System Integration health is inconsistent.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Integration statistics.                                         |
//+------------------------------------------------------------------+
struct SFTSSystemIntegrationStatistics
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

   ulong tick_events;
   ulong new_bar_events;
   ulong timer_events;
   ulong trade_transaction_events;

   ulong duplicate_events_suppressed;

   ulong recovery_gate_closures;
   ulong health_gate_closures;
   ulong capital_safety_vetoes;

   ulong scheduling_configuration_attempts;
   ulong scheduling_initialization_attempts;
   ulong scheduling_start_attempts;
   ulong scheduling_failures;

   ulong shutdown_attempts;
   ulong successful_shutdowns;
   ulong failed_shutdowns;

   ulong cumulative_tick_microseconds;
   ulong maximum_tick_microseconds;

   ulong cumulative_new_bar_microseconds;
   ulong maximum_new_bar_microseconds;

   ulong cumulative_timer_microseconds;
   ulong maximum_timer_microseconds;

   datetime latest_configuration_time;
   datetime latest_initialization_time;
   datetime latest_start_time;
   datetime latest_stop_time;
   datetime latest_tick_time;
   datetime latest_new_bar_time;
   datetime latest_timer_time;
   datetime latest_trade_transaction_time;
   datetime latest_failure_time;
   datetime latest_shutdown_time;

   string last_error;

   void Reset()
     {
      configuration_attempts=0;
      successful_configurations=0;
      failed_configurations=0;

      initialization_attempts=0;
      successful_initializations=0;
      failed_initializations=0;

      start_attempts=0;
      successful_starts=0;
      failed_starts=0;

      stop_attempts=0;
      successful_stops=0;
      failed_stops=0;

      tick_events=0;
      new_bar_events=0;
      timer_events=0;
      trade_transaction_events=0;

      duplicate_events_suppressed=0;

      recovery_gate_closures=0;
      health_gate_closures=0;
      capital_safety_vetoes=0;

      scheduling_configuration_attempts=0;
      scheduling_initialization_attempts=0;
      scheduling_start_attempts=0;
      scheduling_failures=0;

      shutdown_attempts=0;
      successful_shutdowns=0;
      failed_shutdowns=0;

      cumulative_tick_microseconds=0;
      maximum_tick_microseconds=0;

      cumulative_new_bar_microseconds=0;
      maximum_new_bar_microseconds=0;

      cumulative_timer_microseconds=0;
      maximum_timer_microseconds=0;

      latest_configuration_time=0;
      latest_initialization_time=0;
      latest_start_time=0;
      latest_stop_time=0;
      latest_tick_time=0;
      latest_new_bar_time=0;
      latest_timer_time=0;
      latest_trade_transaction_time=0;
      latest_failure_time=0;
      latest_shutdown_time=0;

      last_error="";
     }

   bool Validate(
      string &validation_error)
     {
      validation_error="";

      if(successful_configurations+
            failed_configurations>
         configuration_attempts)
        {
         validation_error=
            "Integration configuration outcomes exceed attempts.";

         return(false);
        }

      if(successful_initializations+
            failed_initializations>
         initialization_attempts)
        {
         validation_error=
            "Integration initialization outcomes exceed attempts.";

         return(false);
        }

      if(successful_starts+
            failed_starts>
         start_attempts)
        {
         validation_error=
            "Integration start outcomes exceed attempts.";

         return(false);
        }

      if(successful_stops+
            failed_stops>
         stop_attempts)
        {
         validation_error=
            "Integration stop outcomes exceed attempts.";

         return(false);
        }

      if(successful_shutdowns+
            failed_shutdowns>
         shutdown_attempts)
        {
         validation_error=
            "Integration shutdown outcomes exceed attempts.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Validation wrappers.                                             |
//+------------------------------------------------------------------+
bool FTSValidateSystemIntegrationConfig(
   SFTSSystemIntegrationConfig &configuration,
   string                      &error_message)
  {
   return(configuration.Validate(error_message));
  }

bool FTSValidateSystemIntegrationOperationResult(
   SFTSSystemIntegrationOperationResult &operation_result,
   string                               &error_message)
  {
   return(operation_result.Validate(error_message));
  }

bool FTSValidateIntegrationEngineReadiness(
   SFTSIntegrationEngineReadiness &readiness,
   string                         &error_message)
  {
   return(readiness.Validate(error_message));
  }

bool FTSValidateSystemIntegrationHealth(
   SFTSSystemIntegrationHealth &health,
   string                      &error_message)
  {
   return(health.Validate(error_message));
  }

bool FTSValidateSystemIntegrationStatistics(
   SFTSSystemIntegrationStatistics &statistics,
   string                          &error_message)
  {
   return(statistics.Validate(error_message));
  }

//+------------------------------------------------------------------+
//| Phase 26 Part 4B2 - Downstream Lifecycle Coordinator             |
//|                                                                  |
//| Responsibilities:                                                 |
//| - Configure and initialize Position Management                    |
//| - Configure and initialize Trade Lifecycle                        |
//| - Configure and initialize Portfolio                              |
//| - Configure and initialize Recovery                               |
//| - Configure and initialize optional Analytics                     |
//| - Roll back initialized components in reverse dependency order    |
//|                                                                  |
//| This coordinator does not start runtime processing and does not   |
//| open any trading or capital-safety gate.                          |
//+------------------------------------------------------------------+
class CFTSDownstreamLifecycleCoordinator
  {
private:
   CFTSPositionManagementEngine *m_position_engine;
   CFTSTradeLifecycleEngine     *m_lifecycle_engine;
   CFTSPortfolioEngine          *m_portfolio_engine;
   CFTSRecoveryEngine           *m_recovery_engine;
   CFTSAnalyticsEngine          *m_analytics_engine;

   string          m_symbol;
   ENUM_TIMEFRAMES m_timeframe;
   ulong           m_magic_number;

   bool m_analytics_required;

   bool m_position_initialized;
   bool m_lifecycle_initialized;
   bool m_portfolio_initialized;
   bool m_recovery_initialized;
   bool m_analytics_initialized;

   bool m_initialized;

   string m_last_error;

   //+------------------------------------------------------------------+
   //| Append one rollback error without overwriting prior failures.   |
   //+------------------------------------------------------------------+
   void AppendError(
      string       &aggregate_error,
      const string  component_name,
      const string  component_error)
     {
      if(StringLen(component_error)==0)
         return;

      if(StringLen(aggregate_error)>0)
         aggregate_error+=" ";

      aggregate_error+=
         component_name+
         ": "+
         component_error;
     }

   //+------------------------------------------------------------------+
   //| Reset all internal ownership references and state flags.        |
   //+------------------------------------------------------------------+
   void ResetState()
     {
      m_position_engine=NULL;
      m_lifecycle_engine=NULL;
      m_portfolio_engine=NULL;
      m_recovery_engine=NULL;
      m_analytics_engine=NULL;

      m_symbol="";
      m_timeframe=PERIOD_CURRENT;
      m_magic_number=0;

      m_analytics_required=false;

      m_position_initialized=false;
      m_lifecycle_initialized=false;
      m_portfolio_initialized=false;
      m_recovery_initialized=false;
      m_analytics_initialized=false;

      m_initialized=false;

      m_last_error="";
     }

   //+------------------------------------------------------------------+
   //| Validate all injected downstream dependencies.                  |
   //+------------------------------------------------------------------+
   bool ValidateDependencies(
      string &error_message)
     {
      error_message="";

      if(m_position_engine==NULL)
        {
         error_message=
            "Position Management Engine pointer is null.";

         return(false);
        }

      if(m_lifecycle_engine==NULL)
        {
         error_message=
            "Trade Lifecycle Engine pointer is null.";

         return(false);
        }

      if(m_portfolio_engine==NULL)
        {
         error_message=
            "Portfolio Engine pointer is null.";

         return(false);
        }

      if(m_recovery_engine==NULL)
        {
         error_message=
            "Recovery Engine pointer is null.";

         return(false);
        }

      if(m_analytics_required &&
         m_analytics_engine==NULL)
        {
         error_message=
            "Analytics Engine pointer is null while Analytics is required.";

         return(false);
        }

      if(StringLen(m_symbol)==0)
        {
         error_message=
            "Downstream lifecycle symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe=
         FTSResolveTimeframe(
            m_timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message=
            "Downstream lifecycle timeframe is invalid.";

         return(false);
        }

      if(m_magic_number==0)
        {
         error_message=
            "Downstream lifecycle magic number cannot be zero.";

         return(false);
        }

      m_timeframe=
         resolved_timeframe;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize Position Management.                                |
   //+------------------------------------------------------------------+
   bool InitializePositionManagement(
      string &error_message)
     {
      error_message="";

      SFTSPositionManagementConfig configuration;
      configuration.SetDefaults();

      configuration.magic_number=
         m_magic_number;

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Position Management configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_position_engine.Initialize(
            m_symbol,
            m_timeframe,
            configuration,
            error_message))
        {
         error_message=
            "Position Management initialization failed: "+
            error_message;

         return(false);
        }

      if(!m_position_engine.IsInitialized())
        {
         error_message=
            "Position Management Engine did not reach initialized state.";

         return(false);
        }

      m_position_initialized=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize Trade Lifecycle.                                    |
   //+------------------------------------------------------------------+
   bool InitializeTradeLifecycle(
      string &error_message)
     {
      error_message="";

      SFTSTradeLifecycleEngineConfig configuration;
      configuration.SetDefaults();

      configuration.lifecycle.magic_number=
         m_magic_number;

      configuration.auto_start=false;

      configuration.require_running_for_registration=true;
      configuration.require_running_for_observation=true;
      configuration.require_running_for_transactions=true;

      configuration.fail_on_analytics_desynchronization=true;
      configuration.fail_on_reconciliation_warning=true;

      configuration.allow_queries_while_stopped=true;

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Trade Lifecycle configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_lifecycle_engine.Configure(
            configuration,
            error_message))
        {
         error_message=
            "Trade Lifecycle configuration failed: "+
            error_message;

         return(false);
        }

      if(!m_lifecycle_engine.Initialize(
            m_symbol,
            m_timeframe,
            configuration,
            error_message))
        {
         error_message=
            "Trade Lifecycle initialization failed: "+
            error_message;

         return(false);
        }

      if(!m_lifecycle_engine.IsInitialized())
        {
         error_message=
            "Trade Lifecycle Engine did not reach initialized state.";

         return(false);
        }

      m_lifecycle_initialized=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize Portfolio.                                          |
   //+------------------------------------------------------------------+
   bool InitializePortfolio(
      string &error_message)
     {
      error_message="";

      SFTSPortfolioConfig configuration;
      configuration.SetDefaults();

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Portfolio configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_portfolio_engine.Configure(
            configuration,
            error_message))
        {
         error_message=
            "Portfolio configuration failed: "+
            error_message;

         return(false);
        }

      if(!m_portfolio_engine.Initialize(
            configuration,
            error_message))
        {
         error_message=
            "Portfolio initialization failed: "+
            error_message;

         return(false);
        }

      if(!m_portfolio_engine.IsInitialized())
        {
         error_message=
            "Portfolio Engine did not reach initialized state.";

         return(false);
        }

      m_portfolio_initialized=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize Recovery.                                           |
   //+------------------------------------------------------------------+
   bool InitializeRecovery(
      string &error_message)
     {
      error_message="";

      SFTSRecoveryConfig configuration;
      configuration.SetDefaults();

      configuration.magic_number=
         m_magic_number;

      configuration.recovery_mode=
         FTS_RECOVERY_MODE_RECONCILE_AND_RECONSTRUCT;

      configuration.recover_position_management_state=true;
      configuration.recover_lifecycle_state=true;
      configuration.recover_portfolio_state=true;

      configuration.fail_on_unknown_fts_position=true;
      configuration.fail_on_missing_fts_position=true;
      configuration.fail_on_duplicate_ticket=true;
      configuration.fail_on_duplicate_internal_id=true;
      configuration.fail_on_symbol_mismatch=true;
      configuration.fail_on_direction_mismatch=true;
      configuration.fail_on_magic_mismatch=true;
      configuration.fail_on_volume_mismatch=true;
      configuration.fail_on_invalid_component_state=true;

      configuration.require_terminal_connection=true;

      configuration.require_trade_permission=false;

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Recovery configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_recovery_engine.Configure(
            configuration,
            error_message))
        {
         error_message=
            "Recovery configuration failed: "+
            error_message;

         return(false);
        }

      if(!m_recovery_engine.Initialize(
            error_message))
        {
         error_message=
            "Recovery initialization failed: "+
            error_message;

         return(false);
        }

      if(!m_recovery_engine.IsInitialized())
        {
         error_message=
            "Recovery Engine did not reach initialized state.";

         return(false);
        }

      m_recovery_initialized=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize optional Analytics.                                 |
   //+------------------------------------------------------------------+
   bool InitializeAnalytics(
      string &error_message)
     {
      error_message="";

      if(!m_analytics_required)
         return(true);

      if(m_analytics_engine==NULL)
        {
         error_message=
            "Analytics Engine pointer is null.";

         return(false);
        }

      SFTSAnalyticsConfig configuration;
      configuration.SetDefaults();

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Analytics configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_analytics_engine.Configure(
            configuration,
            error_message))
        {
         error_message=
            "Analytics configuration failed: "+
            error_message;

         return(false);
        }

      if(!m_analytics_engine.Initialize(
            error_message))
        {
         error_message=
            "Analytics initialization failed: "+
            error_message;

         return(false);
        }

      if(!m_analytics_engine.IsInitialized())
        {
         error_message=
            "Analytics Engine did not reach initialized state.";

         return(false);
        }

      m_analytics_initialized=true;

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSDownstreamLifecycleCoordinator()
     {
      ResetState();
     }

   //+------------------------------------------------------------------+
   //| Initialize all downstream engines transactionally.             |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSPositionManagementEngine *position_engine,
      CFTSTradeLifecycleEngine     *lifecycle_engine,
      CFTSPortfolioEngine          *portfolio_engine,
      CFTSRecoveryEngine           *recovery_engine,
      CFTSAnalyticsEngine          *analytics_engine,
      const string                  symbol,
      const ENUM_TIMEFRAMES         timeframe,
      const ulong                   magic_number,
      const bool                    enable_analytics,
      string                       &error_message)
     {
      error_message="";

      if(m_initialized)
        {
         error_message=
            "Downstream Lifecycle Coordinator is already initialized.";

         return(false);
        }

      m_position_engine=
         position_engine;

      m_lifecycle_engine=
         lifecycle_engine;

      m_portfolio_engine=
         portfolio_engine;

      m_recovery_engine=
         recovery_engine;

      m_analytics_engine=
         analytics_engine;

      m_symbol=
         symbol;

      m_timeframe=
         timeframe;

      m_magic_number=
         magic_number;

      m_analytics_required=
         enable_analytics;

      if(!ValidateDependencies(
            error_message))
        {
         m_last_error=
            error_message;

         return(false);
        }

      if(!InitializePositionManagement(
            error_message))
        {
         m_last_error=
            error_message;

         string rollback_error="";

         Shutdown(
            rollback_error);

         if(StringLen(rollback_error)>0)
            error_message+=
               " Rollback: "+
               rollback_error;

         return(false);
        }

      if(!InitializeTradeLifecycle(
            error_message))
        {
         m_last_error=
            error_message;

         string rollback_error="";

         Shutdown(
            rollback_error);

         if(StringLen(rollback_error)>0)
            error_message+=
               " Rollback: "+
               rollback_error;

         return(false);
        }

      if(!InitializePortfolio(
            error_message))
        {
         m_last_error=
            error_message;

         string rollback_error="";

         Shutdown(
            rollback_error);

         if(StringLen(rollback_error)>0)
            error_message+=
               " Rollback: "+
               rollback_error;

         return(false);
        }

      if(!InitializeRecovery(
            error_message))
        {
         m_last_error=
            error_message;

         string rollback_error="";

         Shutdown(
            rollback_error);

         if(StringLen(rollback_error)>0)
            error_message+=
               " Rollback: "+
               rollback_error;

         return(false);
        }

      if(!InitializeAnalytics(
            error_message))
        {
         m_last_error=
            error_message;

         string rollback_error="";

         Shutdown(
            rollback_error);

         if(StringLen(rollback_error)>0)
            error_message+=
               " Rollback: "+
               rollback_error;

         return(false);
        }

      m_initialized=
         m_position_initialized &&
         m_lifecycle_initialized &&
         m_portfolio_initialized &&
         m_recovery_initialized &&
         (!m_analytics_required ||
          m_analytics_initialized);

      if(!m_initialized)
        {
         error_message=
            "Downstream Lifecycle Coordinator initialization is incomplete.";

         m_last_error=
            error_message;

         string rollback_error="";

         Shutdown(
            rollback_error);

         if(StringLen(rollback_error)>0)
            error_message+=
               " Rollback: "+
               rollback_error;

         return(false);
        }

      m_last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down initialized engines in reverse dependency order.      |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message="";

      bool successful=true;


      string component_error="";

      if(m_analytics_engine!=NULL &&
         m_analytics_initialized)
        {
         component_error="";

         if(!m_analytics_engine.Shutdown(
               component_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Analytics shutdown",
               component_error);
           }

         m_analytics_initialized=false;
        }

      if(m_recovery_engine!=NULL &&
         m_recovery_initialized)
        {
         component_error="";

         if(!m_recovery_engine.Shutdown(
               component_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Recovery shutdown",
               component_error);
           }

         m_recovery_initialized=false;
        }

      if(m_portfolio_engine!=NULL &&
         m_portfolio_initialized)
        {
         component_error="";

         if(!m_portfolio_engine.Shutdown(
               component_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Portfolio shutdown",
               component_error);
           }

         m_portfolio_initialized=false;
        }

      if(m_lifecycle_engine!=NULL &&
         m_lifecycle_initialized)
        {
         component_error="";

         if(!m_lifecycle_engine.Shutdown(
               component_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Trade Lifecycle shutdown",
               component_error);
           }

         m_lifecycle_initialized=false;
        }

      if(m_position_engine!=NULL &&
         m_position_initialized)
        {
         component_error="";

         if(!m_position_engine.Shutdown(
               component_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Position Management shutdown",
               component_error);
           }

         m_position_initialized=false;
        }

      m_initialized=false;

      if(!successful)
         m_last_error=
            error_message;
      else
         m_last_error="";

      return(successful);
     }

   //+------------------------------------------------------------------+
   //| Reset coordinator references after complete shutdown.           |
   //+------------------------------------------------------------------+
   bool Reset(
      string &error_message)
     {
      error_message="";

      if(m_initialized ||
         m_position_initialized ||
         m_lifecycle_initialized ||
         m_portfolio_initialized ||
         m_recovery_initialized ||
         m_analytics_initialized)
        {
         error_message=
            "Downstream Lifecycle Coordinator must be shut down before reset.";

         return(false);
        }

      ResetState();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialization-state queries.                                  |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool PositionInitialized()
     {
      return(m_position_initialized);
     }

   bool LifecycleInitialized()
     {
      return(m_lifecycle_initialized);
     }

   bool PortfolioInitialized()
     {
      return(m_portfolio_initialized);
     }

   bool RecoveryInitialized()
     {
      return(m_recovery_initialized);
     }

   bool AnalyticsInitialized()
     {
      return(
         !m_analytics_required ||
         m_analytics_initialized);
     }

   bool AnalyticsRequired()
     {
      return(m_analytics_required);
     }

   string LastError()
     {
      return(m_last_error);
     }
  };
  
  
//+------------------------------------------------------------------+
//| Phase 26 Part 4C - Runtime Event and Safety Coordinator          |
//+------------------------------------------------------------------+
class CFTSRuntimeEventCoordinator
  {
private:
   CFTSRuntimeContext                 *m_runtime_context;

   CFTSExecutionLifecycleCoordinator *m_execution_coordinator;
   CFTSTradeExecutionEngine          *m_execution_engine;
   CFTSPositionManagementEngine      *m_position_engine;
   CFTSTradeLifecycleEngine          *m_lifecycle_engine;
   CFTSPortfolioEngine               *m_portfolio_engine;
   CFTSRecoveryEngine                *m_recovery_engine;
   CFTSAnalyticsEngine               *m_analytics_engine;

   // Program 14: binding-token source for Position-action authorizations,
   // mirroring CFTSExecutionOwnershipConsumptionCoordinator's own token
   // issuance for Entry-originated executions.
   ulong m_next_position_action_binding_token;

   bool m_analytics_enabled;
   bool m_position_management_enabled;

   bool m_initialized;

   bool m_market_analysis_gate_open;
   bool m_recovery_gate_open;
   bool m_portfolio_gate_open;
   bool m_lifecycle_gate_open;
   bool m_health_gate_open;

   bool m_expected_recovery_state_loaded;

   // Part 6F - last known-good downstream health snapshots.
   SFTSTradeLifecycleEngineSnapshot m_cached_lifecycle_snapshot;
   SFTSPortfolioSnapshot            m_cached_portfolio_snapshot;
   SFTSRecoverySnapshot             m_cached_recovery_snapshot;

   bool m_lifecycle_cache_valid;
   bool m_portfolio_cache_valid;
   bool m_recovery_cache_valid;

   datetime m_lifecycle_cache_time;
   datetime m_portfolio_cache_time;
   datetime m_recovery_cache_time;

   datetime m_last_processed_bar_time;

   ulong m_last_transaction_key;

   ulong m_tick_count;
   ulong m_new_bar_count;
   ulong m_timer_count;
   ulong m_transaction_count;
   ulong m_duplicate_bar_count;
   ulong m_duplicate_transaction_count;
   ulong m_failed_operation_count;

   string m_last_error;

   //+------------------------------------------------------------------+
   //| Append one component error.                                     |
   //+------------------------------------------------------------------+
   void AppendError(
      string       &aggregate_error,
      const string  component,
      const string  component_error)
     {
      if(StringLen(component_error)==0)
         return;

      if(StringLen(aggregate_error)>0)
         aggregate_error+=" ";

      aggregate_error+=
         component+
         ": "+
         component_error;
     }

   //+------------------------------------------------------------------+
   //| Close every gate.                                               |
   //+------------------------------------------------------------------+
   void CloseGates()
     {
      m_market_analysis_gate_open=false;
      m_recovery_gate_open=false;
      m_portfolio_gate_open=false;
      m_lifecycle_gate_open=false;
      m_health_gate_open=false;
     }

   //+------------------------------------------------------------------+
   //| Record one runtime failure.                                     |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      m_failed_operation_count++;

      m_last_error=
         error_message;

      CloseGates();
     }

   //+------------------------------------------------------------------+
   //| Validate injected dependencies.                                 |
   //+------------------------------------------------------------------+
   bool ValidateDependencies(
      string &error_message)
     {
      error_message="";

      if(m_runtime_context==NULL)
        {
         error_message=
            "Runtime Event Coordinator Runtime Context is null.";

         return(false);
        }

      if(m_execution_coordinator==NULL)
        {
         error_message=
            "Runtime Event Coordinator Execution Coordinator is null.";

         return(false);
        }

      if(m_execution_engine==NULL)
        {
         error_message=
            "Runtime Event Coordinator Trade Execution Engine is null.";

         return(false);
        }

      if(m_position_engine==NULL)
        {
         error_message=
            "Runtime Event Coordinator Position Management Engine is null.";

         return(false);
        }

      if(m_lifecycle_engine==NULL)
        {
         error_message=
            "Runtime Event Coordinator Trade Lifecycle Engine is null.";

         return(false);
        }

      if(m_portfolio_engine==NULL)
        {
         error_message=
            "Runtime Event Coordinator Portfolio Engine is null.";

         return(false);
        }

      if(m_recovery_engine==NULL)
        {
         error_message=
            "Runtime Event Coordinator Recovery Engine is null.";

         return(false);
        }

      if(m_analytics_enabled &&
         m_analytics_engine==NULL)
        {
         error_message=
            "Runtime Event Coordinator Analytics Engine is null.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build a deterministic broker transaction key.                   |
   //+------------------------------------------------------------------+
   ulong BuildTransactionKey(
      const MqlTradeTransaction &transaction,
      const MqlTradeRequest     &request,
      const MqlTradeResult      &result)
     {
      ulong key=1469598103934665603;

      key^=(ulong)transaction.type;
      key*=1099511628211;

      key^=(ulong)transaction.order;
      key*=1099511628211;

      key^=(ulong)transaction.deal;
      key*=1099511628211;

      key^=(ulong)transaction.position;
      key*=1099511628211;

      key^=(ulong)request.action;
      key*=1099511628211;

      key^=(ulong)request.order;
      key*=1099511628211;

      key^=(ulong)request.position;
      key*=1099511628211;

      key^=(ulong)result.retcode;
      key*=1099511628211;

      key^=(ulong)result.order;
      key*=1099511628211;

      key^=(ulong)result.deal;
      key*=1099511628211;

      return(key);
     }

   //+------------------------------------------------------------------+
   //| Return whether a cached snapshot is still fresh.               |
   //+------------------------------------------------------------------+
   bool CacheFresh(
      const bool cache_valid,
      const datetime cache_time)
     {
      if(!cache_valid ||
         cache_time<=0)
         return(false);

      const datetime current_time=
         FTSIntegrationSafeCurrentTime();

      if(current_time<=0 ||
         current_time<cache_time)
         return(false);

      return(
         (current_time-cache_time)<=
         FTS_INTEGRATION_HEALTH_CACHE_MAX_AGE_SECONDS);
     }

   //+------------------------------------------------------------------+
   //| Detect an expected transient Lifecycle snapshot throttle.       |
   //+------------------------------------------------------------------+
   bool IsLifecycleThrottle(
      const string error_message)
     {
      return(
         StringFind(
            error_message,
            "snapshot request was throttled")>=0);
     }

   //+------------------------------------------------------------------+
   //| Refresh Position Management readiness.                          |
   //+------------------------------------------------------------------+
   bool EvaluatePositionHealth(
      bool   &healthy,
      string &error_message)
     {
      healthy=false;
      error_message="";

      SFTSPositionManagementSnapshot snapshot;
      snapshot.Reset();

      if(!m_position_engine.GetSnapshot(
            snapshot,
            error_message))
         return(false);

      healthy=
         snapshot.valid &&
         snapshot.initialized &&
         snapshot.running &&
         snapshot.operational &&
         !snapshot.recovery_required &&
         !snapshot.capital_safety_warning &&
         !m_position_engine.HasSafetyVeto() &&
         !m_position_engine.ReconciliationRequired();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Program 14: drive one management cycle for every active managed |
   //| position, routing any selected broker action through            |
   //| Execution/FTS_TradeExecutionEngine.mqh::ExecuteAuthorizedPosition|
   //| Action() instead of Position calling OrderCheck()/OrderSend()    |
   //| itself. Mirrors CFTSExecutionRuntimeCoordinator's own Entry/Risk-|
   //| to-Execution wiring pattern (build intent -> bind authorization  |
   //| -> call Execution -> commit outcome back onto the owning engine).|
   //+------------------------------------------------------------------+
   bool ManageAllPositionsViaExecution(
      SFTSPositionManagementCycleResult &cycle_results[],
      int                               &cycle_count,
      string                            &error_message)
     {
      ArrayFree(
         cycle_results);

      cycle_count=0;
      error_message="";

      SFTSManagedPosition active_positions[];
      int active_count=0;

      if(!m_position_engine.CopyActivePositions(
            active_positions,
            active_count,
            error_message))
         return(false);

      if(active_count<=0)
         return(true);

      if(ArrayResize(cycle_results,active_count)!=active_count)
        {
         error_message=
            "Unable to allocate all-position management results.";

         return(false);
        }

      bool all_successful=true;

      for(int i=0;i<active_count;i++)
        {
         const ulong ticket=
            active_positions[i].position_ticket;

         SFTSPositionManagementCycleResult select_result;
         select_result.Reset();

         string select_error="";

         if(!m_position_engine.SelectPendingAction(
               ticket,
               select_result,
               select_error))
           {
            // No action selected (no-action cycle, rejected pre-check, or
            // a transient refresh failure) -- still a valid, terminal
            // cycle outcome for this ticket; nothing to execute.
            cycle_results[cycle_count]=select_result;
            cycle_count++;

            if(!select_result.successful)
              {
               all_successful=false;

               if(StringLen(error_message)==0)
                  error_message=select_error;
              }

            if(m_position_engine.HasSafetyVeto() ||
               m_position_engine.ReconciliationRequired())
               break;

            continue;
           }

         if(!select_result.action_selected)
           {
            // No-action cycle completed successfully.
            cycle_results[cycle_count]=select_result;
            cycle_count++;
            continue;
           }

         SFTSExecutionPositionActionIntent execution_intent;
         execution_intent.Reset();

         execution_intent.intent_id=
            select_result.intent.action_id;

         execution_intent.managed_position_id=
            select_result.intent.managed_position_id;

         execution_intent.position_action_id=
            select_result.intent.action_id;

         execution_intent.position_ticket=
            select_result.intent.position_ticket;

         execution_intent.symbol=
            select_result.intent.symbol;

         const bool is_close=
            select_result.intent.action_type==FTS_POSITION_ACTION_PARTIAL_CLOSE ||
            select_result.intent.action_type==FTS_POSITION_ACTION_FULL_CLOSE;

         execution_intent.action_kind=
            is_close?
            FTS_EXECUTION_POSITION_ACTION_CLOSE:
            FTS_EXECUTION_POSITION_ACTION_MODIFY;

         execution_intent.requested_close_volume=
            select_result.intent.requested_close_volume;

         execution_intent.requested_stop_loss=
            select_result.intent.requested_stop_loss;

         execution_intent.requested_take_profit=
            select_result.intent.requested_take_profit;

         execution_intent.creation_time=
            select_result.intent.creation_time;

         execution_intent.expiration_time=
            select_result.intent.expiration_time;

         execution_intent.reduces_exposure=
            select_result.intent.reduces_exposure;

         execution_intent.improves_protection=
            select_result.intent.improves_protection;

         execution_intent.executable=
            select_result.intent.executable;

         execution_intent.valid=
            select_result.intent.valid;

         SFTSExecutionPositionActionAuthorization authorization;
         authorization.Reset();

         authorization.binding_token=
            m_next_position_action_binding_token;

         m_next_position_action_binding_token++;

         authorization.ownership_cycle_id=
            select_result.cycle_id;

         authorization.managed_position_id=
            execution_intent.managed_position_id;

         authorization.position_action_id=
            execution_intent.position_action_id;

         authorization.binding_time=
            FTSIntegrationSafeCurrentTime();

         authorization.bound=true;
         authorization.consumed=false;
         authorization.rolled_back=false;
         authorization.valid=true;

         SFTSExecutionPositionActionRecord execution_record;
         execution_record.Reset();

         string execution_error="";

         m_execution_engine.ExecuteAuthorizedPositionAction(
            execution_intent,
            authorization,
            execution_record,
            execution_error);

         SFTSPositionManagementCycleResult commit_result;
         commit_result.Reset();

         string commit_error="";

         const bool committed=
            m_position_engine.CommitActionOutcome(
               execution_record,
               commit_result,
               commit_error);

         cycle_results[cycle_count]=commit_result;
         cycle_count++;

         if(!committed)
           {
            all_successful=false;

            if(StringLen(error_message)==0)
              {
               error_message=
                  StringLen(commit_error)>0?
                  commit_error:
                  execution_error;
              }
           }

         if(m_position_engine.HasSafetyVeto() ||
            m_position_engine.ReconciliationRequired())
            break;
        }

      if(cycle_count<ArraySize(cycle_results))
         ArrayResize(cycle_results,cycle_count);

      return(all_successful);
     }

   //+------------------------------------------------------------------+
   //| Refresh Trade Lifecycle gate.                                   |
   //+------------------------------------------------------------------+
   bool EvaluateLifecycleGate(
      string &error_message)
     {
      error_message="";

      SFTSTradeLifecycleEngineSnapshot snapshot;
      snapshot.Reset();

      string snapshot_error="";

      if(m_lifecycle_engine.GetSnapshot(
            snapshot,
            snapshot_error))
        {
         m_cached_lifecycle_snapshot=
            snapshot;

         m_lifecycle_cache_valid=
            snapshot.valid;

         m_lifecycle_cache_time=
            FTSIntegrationSafeCurrentTime();
        }
      else
        {
         const bool use_cached_snapshot=
            IsLifecycleThrottle(
               snapshot_error) &&
            CacheFresh(
               m_lifecycle_cache_valid,
               m_lifecycle_cache_time);

         if(!use_cached_snapshot)
           {
            error_message=
               snapshot_error;

            m_lifecycle_gate_open=false;

            return(false);
           }

         snapshot=
            m_cached_lifecycle_snapshot;
        }

      m_lifecycle_gate_open=
         snapshot.valid &&
         snapshot.initialized &&
         snapshot.running &&
         snapshot.operational &&
         snapshot.analytics_synchronized &&
         !snapshot.reconciliation_required &&
         !snapshot.capital_safety_warning &&
         m_lifecycle_engine.IsOperational();

      if(!m_lifecycle_gate_open)
        {
         error_message=
            "Trade Lifecycle cached/current snapshot is not operational.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh Portfolio gate.                                         |
   //+------------------------------------------------------------------+
   bool EvaluatePortfolioGate(
      string &error_message)
     {
      error_message="";

      SFTSPortfolioSnapshot snapshot;
      snapshot.Reset();

      string snapshot_error="";

      if(m_portfolio_engine.GetSnapshot(
            snapshot,
            snapshot_error))
        {
         m_cached_portfolio_snapshot=
            snapshot;

         m_portfolio_cache_valid=
            snapshot.valid;

         m_portfolio_cache_time=
            FTSIntegrationSafeCurrentTime();
        }
      else
        {
         if(!CacheFresh(
               m_portfolio_cache_valid,
               m_portfolio_cache_time))
           {
            error_message=
               snapshot_error;

            m_portfolio_gate_open=false;

            return(false);
           }

         snapshot=
            m_cached_portfolio_snapshot;
        }

      m_portfolio_gate_open=
         snapshot.valid &&
         snapshot.initialized &&
         snapshot.running &&
         snapshot.synchronized &&
         snapshot.operational &&
         !snapshot.limit_breached &&
         !snapshot.reconciliation_required &&
         !snapshot.capital_safety_veto &&
         !m_portfolio_engine.CapitalSafetyVeto() &&
         m_portfolio_engine.ReconciliationCount()==0;

      if(!m_portfolio_gate_open)
        {
         error_message=
            "Portfolio cached/current snapshot is not operational.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh Recovery gate.                                          |
   //+------------------------------------------------------------------+
   bool EvaluateRecoveryGate(
      string &error_message)
     {
      error_message="";

      SFTSRecoverySnapshot snapshot;
      snapshot.Reset();

      if(!m_recovery_engine.GetSnapshot(
            snapshot,
            error_message))
        {
         m_recovery_gate_open=false;
         return(false);
        }

      m_cached_recovery_snapshot=snapshot;
      m_recovery_cache_valid=snapshot.valid;
      m_recovery_cache_time=FTSIntegrationSafeCurrentTime();

      m_recovery_gate_open=
         m_expected_recovery_state_loaded &&
         snapshot.valid &&
         snapshot.configured &&
         snapshot.initialized &&
         snapshot.running &&
         snapshot.scan_complete &&
         snapshot.analysis_complete &&
         snapshot.synchronized &&
         snapshot.operational &&
         snapshot.reconciliation_count==0 &&
         snapshot.unresolved_count==0 &&
         snapshot.duplicate_count==0 &&
         snapshot.unknown_position_count==0 &&
         snapshot.missing_position_count==0 &&
         !snapshot.reconciliation_required &&
         !snapshot.capital_safety_veto &&
         !m_recovery_engine.CapitalSafetyVeto() &&
         !m_recovery_engine.ReconciliationRequired() &&
         m_recovery_engine.IsOperational();

      if(!m_recovery_gate_open)
        {
         error_message=
            "Published Recovery snapshot is not operational.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate aggregate health gate.                                 |
   //+------------------------------------------------------------------+
   bool EvaluateHealthGate(
      string &error_message)
     {
      error_message="";

      bool position_healthy=false;

      string position_error="";
      string lifecycle_error="";
      string portfolio_error="";
      string recovery_error="";

      const bool position_evaluated=
         EvaluatePositionHealth(
            position_healthy,
            position_error);

      const bool lifecycle_evaluated=
         EvaluateLifecycleGate(
            lifecycle_error);

      const bool portfolio_evaluated=
         EvaluatePortfolioGate(
            portfolio_error);

      const bool recovery_evaluated=
         EvaluateRecoveryGate(
            recovery_error);

      m_health_gate_open=
         position_evaluated &&
         lifecycle_evaluated &&
         portfolio_evaluated &&
         recovery_evaluated &&
         position_healthy &&
         m_lifecycle_gate_open &&
         m_portfolio_gate_open &&
         m_recovery_gate_open;

      AppendError(
         error_message,
         "Position health",
         position_error);

      AppendError(
         error_message,
         "Lifecycle health",
         lifecycle_error);

      AppendError(
         error_message,
         "Portfolio health",
         portfolio_error);

      AppendError(
         error_message,
         "Recovery health",
         recovery_error);

      return(m_health_gate_open);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRuntimeEventCoordinator()
     {
      m_runtime_context=NULL;

      m_execution_coordinator=NULL;
      m_execution_engine=NULL;
      m_position_engine=NULL;
      m_lifecycle_engine=NULL;
      m_portfolio_engine=NULL;
      m_recovery_engine=NULL;
      m_analytics_engine=NULL;

      m_next_position_action_binding_token=1;

      m_analytics_enabled=false;
      m_position_management_enabled=true;

      m_initialized=false;

      m_recovery_gate_open=false;
      m_portfolio_gate_open=false;
      m_lifecycle_gate_open=false;
      m_health_gate_open=false;

      m_expected_recovery_state_loaded=false;

      m_cached_lifecycle_snapshot.Reset();
      m_cached_portfolio_snapshot.Reset();
      m_cached_recovery_snapshot.Reset();

      m_lifecycle_cache_valid=false;
      m_portfolio_cache_valid=false;
      m_recovery_cache_valid=false;

      m_lifecycle_cache_time=0;
      m_portfolio_cache_time=0;
      m_recovery_cache_time=0;

      m_last_processed_bar_time=0;
      m_last_transaction_key=0;

      m_tick_count=0;
      m_new_bar_count=0;
      m_timer_count=0;
      m_transaction_count=0;
      m_duplicate_bar_count=0;
      m_duplicate_transaction_count=0;
      m_failed_operation_count=0;

      m_last_error="";
     }

   //+------------------------------------------------------------------+
   //| Initialize runtime coordinator.                                 |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSRuntimeContext                 *runtime_context,
      CFTSExecutionLifecycleCoordinator *execution_coordinator,
      CFTSTradeExecutionEngine          *execution_engine,
      CFTSPositionManagementEngine      *position_engine,
      CFTSTradeLifecycleEngine          *lifecycle_engine,
      CFTSPortfolioEngine               *portfolio_engine,
      CFTSRecoveryEngine                *recovery_engine,
      CFTSAnalyticsEngine               *analytics_engine,
      const bool                         analytics_enabled,
      const bool                         position_management_enabled,
      string                            &error_message)
     {
      error_message="";

      if(m_initialized)
        {
         error_message=
            "Runtime Event Coordinator is already initialized.";

         return(false);
        }

      m_runtime_context=
         runtime_context;

      m_execution_coordinator=
         execution_coordinator;

      m_execution_engine=
         execution_engine;

      m_position_engine=
         position_engine;

      m_lifecycle_engine=
         lifecycle_engine;

      m_portfolio_engine=
         portfolio_engine;

      m_recovery_engine=
         recovery_engine;

      m_analytics_engine=
         analytics_engine;

      m_analytics_enabled=
         analytics_enabled;

      m_position_management_enabled=
         position_management_enabled;

      if(!ValidateDependencies(
            error_message))
        {
         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_runtime_context.IsInitialized() ||
         !m_position_engine.IsInitialized() ||
         !m_lifecycle_engine.IsInitialized() ||
         !m_portfolio_engine.IsInitialized() ||
         !m_recovery_engine.IsInitialized())
        {
         error_message=
            "Runtime Event Coordinator dependencies are not initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      if(m_analytics_enabled &&
         !m_analytics_engine.IsInitialized())
        {
         error_message=
            "Runtime Event Coordinator Analytics Engine is not initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      m_initialized=true;
      m_last_error="";

      CloseGates();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Load canonical expected state into Recovery.                    |
   //+------------------------------------------------------------------+
   bool LoadExpectedRecoveryState(
      SFTSRecoveryExpectedPosition          &expected_positions[],
      const int                              expected_position_count,
      SFTSRecoveryRegistryOperationResult   &operation_result,
      string                                &error_message)
     {
      operation_result.Reset();
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Runtime Event Coordinator is not initialized.";

         return(false);
        }

      if(!m_recovery_engine.LoadExpectedPositions(
            expected_positions,
            expected_position_count,
            operation_result,
            error_message))
        {
         m_expected_recovery_state_loaded=false;

         RecordFailure(
            error_message);

         return(false);
        }

      m_expected_recovery_state_loaded=true;

      CloseGates();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Run startup Recovery.                                           |
   //+------------------------------------------------------------------+
   bool RunStartupRecovery(
      SFTSRecoveryRunResult &run_result,
      string                &error_message)
     {
      run_result.Reset();
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Runtime Event Coordinator is not initialized.";

         return(false);
        }

      if(!m_expected_recovery_state_loaded)
        {
         error_message=
            "Expected Recovery state has not been loaded.";

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_recovery_engine.RecoverFromBroker(
            FTS_RECOVERY_TRIGGER_EA_INITIALIZATION,
            1,
            run_result,
            error_message,
            false))
        {
         RecordFailure(
            error_message);

         return(false);
        }

      string gate_error="";

      if(!EvaluateHealthGate(
            gate_error))
        {
         error_message=
            "Startup Recovery completed but safety gates remain closed.";

         AppendError(
            error_message,
            "Gate evaluation",
            gate_error);

         RecordFailure(
            error_message);

         return(false);
        }

      m_last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Process one MT5 tick.                                           |
   //+------------------------------------------------------------------+
   bool ProcessTick(
      bool     &new_bar,
      datetime &closed_bar_time,
      SFTSPositionManagementCycleResult &position_results[],
      int      &position_result_count,
      string   &error_message)
     {
      new_bar=false;
      closed_bar_time=0;

      ArrayFree(
         position_results);

      position_result_count=0;
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Runtime Event Coordinator is not initialized.";

         return(false);
        }

      if(!m_runtime_context.IsRunning())
        {
         error_message=
            "Runtime Context is not running.";

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_runtime_context.Refresh(
            error_message))
        {
         RecordFailure(
            error_message);

         return(false);
        }

      const SFTSRuntimeContextSnapshot snapshot=
         m_runtime_context.Snapshot();

      if(!snapshot.valid ||
         !snapshot.symbol.tick_valid)
        {
         error_message=
            "Runtime Context returned an invalid tick snapshot.";

         RecordFailure(
            error_message);

         return(false);
        }

      m_tick_count++;

      if(m_position_management_enabled &&
         m_position_engine.IsRunning())
        {
         string position_error="";

         if(!ManageAllPositionsViaExecution(
               position_results,
               position_result_count,
               position_error))
           {
            error_message=
               position_error;

            RecordFailure(
               error_message);

            return(false);
           }

         if(m_position_engine.HasSafetyVeto() ||
            m_position_engine.ReconciliationRequired())
           {
            error_message=
               "Position Management raised a capital-safety or reconciliation veto.";

            RecordFailure(
               error_message);

            return(false);
           }
        }

      if(snapshot.symbol.new_bar)
        {
         const datetime candidate_bar_time=
            snapshot.symbol.previous_bar_time;

         if(candidate_bar_time>0 &&
            candidate_bar_time!=m_last_processed_bar_time)
           {
            m_last_processed_bar_time=
               candidate_bar_time;

            new_bar=true;
            closed_bar_time=
               candidate_bar_time;

            m_new_bar_count++;
           }
         else
         if(candidate_bar_time>0)
           {
            m_duplicate_bar_count++;
           }
        }

      m_last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Process one MT5 trade transaction through all state engines.    |
   //+------------------------------------------------------------------+
   bool ProcessTradeTransaction(
      const MqlTradeTransaction &transaction,
      const MqlTradeRequest     &request,
      const MqlTradeResult      &result,
      SFTSPositionTransactionEvent       &position_event,
      SFTSTradeLifecycleIntegratedResult &lifecycle_result,
      SFTSPortfolioRefreshResult         &portfolio_result,
      string                             &error_message)
     {
      position_event.Reset();
      lifecycle_result.Reset();
      portfolio_result.Reset();

      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Runtime Event Coordinator is not initialized.";

         return(false);
        }

      const ulong transaction_key=
         BuildTransactionKey(
            transaction,
            request,
            result);

      if(transaction_key!=0 &&
         transaction_key==m_last_transaction_key)
        {
         m_duplicate_transaction_count++;

         return(true);
        }

      m_last_transaction_key=
         transaction_key;

      string execution_error="";
      string position_error="";
      string lifecycle_error="";
      string portfolio_error="";

      if(!m_execution_coordinator.ProcessTradeTransaction(
            transaction,
            request,
            result,
            execution_error))
        {
         error_message=
            execution_error;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_position_engine.ProcessTradeTransaction(
            transaction,
            request,
            result,
            position_event,
            position_error))
        {
         error_message=
            position_error;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_lifecycle_engine.ProcessTradeTransaction(
            transaction,
            request,
            result,
            lifecycle_result,
            lifecycle_error))
        {
         error_message=
            lifecycle_error;

         RecordFailure(
            error_message);

         return(false);
        }

      // Root-cause fix (Amendment 36/37 follow-up), transaction-driven path: a pending
      // LIMIT order that fills LATER (via OnTradeTransaction, not the same tick that
      // placed it) creates its managed position here, not through ProcessManagedPosition.
      // Recovery's expected-positions registry must be kept in sync here too, or every
      // reconciliation pass permanently flags this position as unexpected -- retrying
      // never helps, since it only re-compares against the same frozen startup snapshot.
      // volume_before<=0 && volume_after>0 identifies a flat->open transition (a brand
      // new position), so repeated partial-close/modify events on the same position don't
      // re-register it. Best-effort: must not block the primary transaction-routing flow.
      if(position_event.valid &&
         !position_event.ignored &&
         position_event.volume_before<=0.0 &&
         position_event.volume_after>0.0 &&
         position_event.managed_position_id!=0)
        {
         SFTSRecoveryExpectedPosition expected_position;
         expected_position.Reset();

         const datetime recovery_registration_time=
            FTSIntegrationSafeCurrentTime();

         expected_position.expected_id=
            position_event.managed_position_id;
         expected_position.managed_position_id=
            position_event.managed_position_id;
         expected_position.position_ticket=
            position_event.position_ticket;
         expected_position.symbol=
            position_event.symbol;
         expected_position.direction=
            position_event.direction;
         expected_position.magic_number=
            position_event.magic_number;
         expected_position.source=
            FTS_RECOVERY_DATA_TRADE_LIFECYCLE;
         expected_position.initial_volume=
            position_event.volume_after;
         expected_position.expected_volume=
            position_event.volume_after;
         expected_position.entry_price=
            position_event.transaction_price;
         expected_position.stop_loss=
            position_event.stop_loss_after;
         expected_position.take_profit=
            position_event.take_profit_after;
         expected_position.open_time=
            position_event.event_time;
         expected_position.capture_time=
            recovery_registration_time;
         expected_position.latest_update_time=
            recovery_registration_time;
         expected_position.expected_active=
            true;
         expected_position.broker_confirmation_expected=
            true;
         expected_position.valid=
            true;

         SFTSRecoveryRegistryOperationResult recovery_registration_result;
         recovery_registration_result.Reset();
         string recovery_registration_error="";

         if(m_recovery_engine!=NULL &&
            !m_recovery_engine.RegisterExpectedPosition(
               expected_position,
               recovery_registration_result,
               recovery_registration_error))
           {
            m_last_error=
               "Recovery expected-position registration failed (non-fatal): "+
               recovery_registration_error;
           }

         // Root-cause fix (Amendment 39), transaction-driven path: the Trade Lifecycle
         // engine's own DEAL_ENTRY_IN handler deliberately skips registering a lifecycle
         // for this fill (its comment says registration "remains execution-driven",
         // i.e. deferred to ProcessManagedPosition on the tick that placed the order).
         // But ProcessManagedPosition only runs inside if(risk_result.approved) on a
         // FRESH risk-approved candidate -- a pending LIMIT order filling later via
         // OnTradeTransaction has no such tick, so no lifecycle is ever registered.
         // When the position later closes, GetByPositionTicket() finds nothing, the
         // close is archived as UNKNOWN_LIFECYCLE with reconciliation_required=true,
         // and that archived record is immutable: CurrentReconciliationRequired() scans
         // it forever, permanently gating trading. Fix mirrors the Recovery fix above --
         // fetch the managed position Position Management just finished updating and
         // register it with the Lifecycle engine here too. RegisterManagedPosition()
         // already tolerates duplicate registration (see result.registration_result.
         // duplicate / m_last_managed_position_id suppression in ProcessManagedPosition),
         // so this is safe even for market fills where both paths register the same
         // position. Best-effort: must not block the primary transaction-routing flow.
         SFTSManagedPosition lifecycle_backfill_managed_position;
         lifecycle_backfill_managed_position.Reset();

         string lifecycle_backfill_fetch_error="";

         if(m_position_engine.GetManagedPositionByTicket(
               position_event.position_ticket,
               lifecycle_backfill_managed_position,
               lifecycle_backfill_fetch_error))
           {
            SFTSTradeLifecycle lifecycle_backfill_lifecycle;
            lifecycle_backfill_lifecycle.Reset();

            SFTSTradeLifecycleRegistrationResult lifecycle_backfill_registration_result;
            lifecycle_backfill_registration_result.Reset();

            string lifecycle_backfill_registration_error="";

            if(!m_lifecycle_engine.RegisterManagedPosition(
                  lifecycle_backfill_managed_position,
                  lifecycle_backfill_lifecycle,
                  lifecycle_backfill_registration_result,
                  lifecycle_backfill_registration_error))
              {
               m_last_error=
                  "Trade Lifecycle backfill registration failed (non-fatal): "+
                  lifecycle_backfill_registration_error;
              }
           }
         else
           {
            m_last_error=
               "Trade Lifecycle backfill managed-position lookup failed (non-fatal): "+
               lifecycle_backfill_fetch_error;
           }
        }

      if(!m_portfolio_engine.RefreshFromBroker(
            portfolio_result,
            portfolio_error,
            false))
        {
         error_message=
            portfolio_error;

         RecordFailure(
            error_message);

         return(false);
        }

      m_transaction_count++;

      string gate_error="";

      EvaluateHealthGate(
         gate_error);

      if(StringLen(gate_error)>0)
         m_last_error=
            gate_error;
      else
         m_last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Process timer maintenance.                                      |
   //+------------------------------------------------------------------+
   bool ProcessTimer(
      SFTSPortfolioRefreshResult        &portfolio_result,
      SFTSRecoveryRunResult             &recovery_result,
      SFTSAnalyticsCalculationResponse  &analytics_result,
      string                            &error_message)
     {
      portfolio_result.Reset();
      recovery_result.Reset();
      analytics_result.Reset();

      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Runtime Event Coordinator is not initialized.";

         return(false);
        }

      m_timer_count++;

      string portfolio_error="";

      const bool portfolio_refreshed=
         m_portfolio_engine.RefreshFromBroker(
            portfolio_result,
            portfolio_error,
            true);

      if(!portfolio_refreshed &&
         !portfolio_result.throttled)
        {
         AppendError(
            error_message,
            "Portfolio timer refresh",
            portfolio_error);
        }

      if(m_expected_recovery_state_loaded)
        {
         string recovery_error="";

         const bool recovery_completed=
            m_recovery_engine.RecoverFromBroker(
               FTS_RECOVERY_TRIGGER_TIMER,
               1,
               recovery_result,
               recovery_error,
               true);

         if(!recovery_completed &&
            !recovery_result.throttled)
           {
            AppendError(
               error_message,
               "Periodic Recovery",
               recovery_error);
           }
        }

      // Root-cause fix (Amendment 36/37 follow-up), third layer: Position Management's
      // own SelectPendingAction() unconditionally locks out ALL further position
      // management the instant ANY exposure increase occurs (m_safety_veto/
      // m_reconciliation_required set unconditionally on exposure_increased -- see
      // ProcessTradeTransaction), and never re-checks broker state on its own, since
      // SelectPendingAction's own early guard refuses to even attempt anything once
      // vetoed. Reconcile() is the designed clearing mechanism -- it freshly compares
      // managed positions against live broker state and clears both flags when they
      // genuinely match -- but was never wired into the live timer loop, exactly like
      // RefreshActiveCandidates (entry) and RegisterExpectedPosition (Recovery) before
      // it. Gated on HasSafetyVeto()/ReconciliationRequired(): Reconcile() is far more
      // expensive than the guard checks (broker-position matching), and calling it
      // unconditionally every timer tick (regardless of whether anything needs
      // clearing) made a full backtest run unacceptably slow. Only run it when there is
      // actually something to clear.
      if(m_position_engine!=NULL &&
         (m_position_engine.HasSafetyVeto() ||
          m_position_engine.ReconciliationRequired()))
        {
         SFTSPositionReconciliationReport position_reconciliation_report;
         position_reconciliation_report.Reset();
         string position_reconciliation_error="";

         if(!m_position_engine.Reconcile(
               position_reconciliation_report,
               position_reconciliation_error))
           {
            AppendError(
               error_message,
               "Periodic Position Reconciliation",
               position_reconciliation_error);
           }
        }

      if(m_analytics_enabled &&
         m_analytics_engine.IsRunning() &&
         m_analytics_engine.CalculationDue())
        {
         string analytics_error="";

         if(!m_analytics_engine.OnTimer(
               analytics_result,
               analytics_error))
           {
            AppendError(
               error_message,
               "Analytics timer",
               analytics_error);
           }
        }

      string gate_error="";

      EvaluateHealthGate(
         gate_error);

      AppendError(
         error_message,
         "Safety gate evaluation",
         gate_error);

      if(StringLen(error_message)>0)
        {
         RecordFailure(
            error_message);

         return(false);
        }

      m_last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Re-evaluate all runtime gates.                                  |
   //+------------------------------------------------------------------+
   bool EvaluateGates(
      bool   &recovery_gate_open,
      bool   &portfolio_gate_open,
      bool   &lifecycle_gate_open,
      bool   &health_gate_open,
      string &error_message)
     {
      recovery_gate_open=false;
      portfolio_gate_open=false;
      lifecycle_gate_open=false;
      health_gate_open=false;

      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Runtime Event Coordinator is not initialized.";

         return(false);
        }

      const bool evaluated=
         EvaluateHealthGate(
            error_message);

      recovery_gate_open=
         m_recovery_gate_open;

      portfolio_gate_open=
         m_portfolio_gate_open;

      lifecycle_gate_open=
         m_lifecycle_gate_open;

      health_gate_open=
         m_health_gate_open;

      if(!evaluated &&
         StringLen(error_message)==0)
        {
         error_message=
            StringFormat(
               "Runtime gate evaluation failed. Recovery=%s Portfolio=%s "
               "Lifecycle=%s Health=%s.",
               m_recovery_gate_open ? "open" : "closed",
               m_portfolio_gate_open ? "open" : "closed",
               m_lifecycle_gate_open ? "open" : "closed",
               m_health_gate_open ? "open" : "closed");
        }

      return(evaluated);
     }

   //+------------------------------------------------------------------+
   //| Shutdown coordinator state.                                     |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      CloseGates();

      m_runtime_context=NULL;

      m_execution_coordinator=NULL;
      m_execution_engine=NULL;
      m_position_engine=NULL;
      m_lifecycle_engine=NULL;
      m_portfolio_engine=NULL;
      m_recovery_engine=NULL;
      m_analytics_engine=NULL;

      m_next_position_action_binding_token=1;

      m_initialized=false;
      m_expected_recovery_state_loaded=false;

      m_cached_lifecycle_snapshot.Reset();
      m_cached_portfolio_snapshot.Reset();
      m_cached_recovery_snapshot.Reset();

      m_lifecycle_cache_valid=false;
      m_portfolio_cache_valid=false;
      m_recovery_cache_valid=false;

      m_lifecycle_cache_time=0;
      m_portfolio_cache_time=0;
      m_recovery_cache_time=0;

      m_last_processed_bar_time=0;
      m_last_transaction_key=0;

      m_last_error="";
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool ExpectedRecoveryStateLoaded()
     {
      return(m_expected_recovery_state_loaded);
     }

   bool RecoveryGateOpen()
     {
      return(m_recovery_gate_open);
     }

   bool PortfolioGateOpen()
     {
      return(m_portfolio_gate_open);
     }

   bool LifecycleGateOpen()
     {
      return(m_lifecycle_gate_open);
     }

   bool HealthGateOpen()
     {
      return(m_health_gate_open);
     }

   ulong TickCount()
     {
      return(m_tick_count);
     }

   ulong NewBarCount()
     {
      return(m_new_bar_count);
     }

   ulong TimerCount()
     {
      return(m_timer_count);
     }

   ulong TransactionCount()
     {
      return(m_transaction_count);
     }

   ulong DuplicateBarCount()
     {
      return(m_duplicate_bar_count);
     }

   ulong DuplicateTransactionCount()
     {
      return(m_duplicate_transaction_count);
     }

   ulong FailedOperationCount()
     {
      return(m_failed_operation_count);
     }

   string LastError()
     {
      return(m_last_error);
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 26 Part 6A Part 1                                          |
//| Market Analysis Lifecycle Coordinator                            |
//|                                                                  |
//| Responsibilities:                                                |
//| - Configure analytical engines, including FVG, in order          |
//| - Initialize analytical engines transactionally                  |
//| - Start analytical engines in dependency order                   |
//| - Stop and shut down in reverse dependency order                 |
//| - Expose one canonical analytical readiness state                |
//|                                                                  |
//| This class does not generate entries or execute trades.          |
//+------------------------------------------------------------------+
class CFTSMarketAnalysisLifecycleCoordinator
  {
private:
   // Externally owned engine references.
   CFTSRuntimeContext          *m_runtime_context;
   CFTSMarketDataEngine        *m_market_data_engine;
   CFTSTimeframeEngine         *m_timeframe_engine;
   CFTSIndicatorEngine         *m_indicator_engine;
   CFTSMarketStructureEngine   *m_structure_engine;
   CFTSLiquidityEngine         *m_liquidity_engine;
   CFTSOrderBlockEngine        *m_order_block_engine;
   CFTSFairValueGapEngine      *m_fair_value_gap_engine;
   CFTSMarketContextEngine     *m_market_context_engine;
   CFTSConfirmationEngine      *m_confirmation_engine;

   // Shared infrastructure references.
   CFTSLogger                  *m_logger;
   CFTSErrorHandler            *m_error_handler;
   CFTSPerformanceMonitor      *m_performance_monitor;
   CFTSEventBus                *m_event_bus;

   // Canonical analytical identity.
   string                       m_symbol;
   ENUM_TIMEFRAMES              m_timeframe;
   bool                         m_order_block_diagnostic_mode;

   // Discovery Item D6: the operator-validated Signal policy, threaded in from
   // CFTSSystemIntegrationEngine's own m_config (this coordinator has no access to that struct
   // directly -- see ConfigureConfirmation()).
   SFTSSignalPolicyConfig       m_operator_signal_policy;
   bool                         m_operator_policy_provided;

   // Lifecycle flags.
   bool m_market_data_configured;
   bool m_timeframe_configured;
   bool m_indicator_configured;
   bool m_structure_configured;
   bool m_liquidity_configured;
   bool m_order_block_configured;
   bool m_fair_value_gap_configured;
   bool m_market_context_configured;
   bool m_confirmation_configured;

   bool m_market_data_initialized;
   bool m_timeframe_initialized;
   bool m_indicator_initialized;
   bool m_structure_initialized;
   bool m_liquidity_initialized;
   bool m_order_block_initialized;
   bool m_fair_value_gap_initialized;
   bool m_market_context_initialized;
   bool m_confirmation_initialized;

   bool m_market_data_running;
   bool m_timeframe_running;
   bool m_indicator_running;
   bool m_structure_running;
   bool m_liquidity_running;
   bool m_order_block_running;
   bool m_fair_value_gap_running;
   bool m_market_context_running;
   bool m_confirmation_running;

   bool m_configured;
   bool m_initialized;
   bool m_running;
   bool m_operational;

   datetime m_configuration_time;
   datetime m_initialization_time;
   datetime m_start_time;
   datetime m_stop_time;
   datetime m_shutdown_time;
   datetime m_last_failure_time;

   string m_last_error;

   //+------------------------------------------------------------------+
   //| Return safe current time.                                       |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time=
         TimeCurrent();

      if(current_time<=0)
         current_time=
            TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Append one component error.                                     |
   //+------------------------------------------------------------------+
   void AppendError(
      string       &aggregate_error,
      const string  component_name,
      const string  component_error)
     {
      if(StringLen(component_error)==0)
         return;

      if(StringLen(aggregate_error)>0)
         aggregate_error+=" ";

      aggregate_error+=
         component_name+
         ": "+
         component_error;
     }

   //+------------------------------------------------------------------+
   //| Record one coordinator failure.                                 |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      m_last_error=
         error_message;

      m_last_failure_time=
         SafeCurrentTime();

      m_operational=false;
     }

   //+------------------------------------------------------------------+
   //| Reset all lifecycle flags and references.                       |
   //+------------------------------------------------------------------+
   void ResetState()
     {
      m_runtime_context=NULL;
      m_market_data_engine=NULL;
      m_timeframe_engine=NULL;
      m_indicator_engine=NULL;
      m_structure_engine=NULL;
      m_liquidity_engine=NULL;
      m_order_block_engine=NULL;
      m_fair_value_gap_engine=NULL;
      m_market_context_engine=NULL;
      m_confirmation_engine=NULL;

      m_logger=NULL;
      m_error_handler=NULL;
      m_performance_monitor=NULL;
      m_event_bus=NULL;

      m_symbol="";
      m_timeframe=PERIOD_CURRENT;
      m_order_block_diagnostic_mode=false;

      m_operator_signal_policy.SetDefaults();
      m_operator_policy_provided=false;

      m_market_data_configured=false;
      m_timeframe_configured=false;
      m_indicator_configured=false;
      m_structure_configured=false;
      m_liquidity_configured=false;
      m_order_block_configured=false;
      m_fair_value_gap_configured=false;
      m_market_context_configured=false;
      m_confirmation_configured=false;

      m_market_data_initialized=false;
      m_timeframe_initialized=false;
      m_indicator_initialized=false;
      m_structure_initialized=false;
      m_liquidity_initialized=false;
      m_order_block_initialized=false;
      m_fair_value_gap_initialized=false;
      m_market_context_initialized=false;
      m_confirmation_initialized=false;

      m_market_data_running=false;
      m_timeframe_running=false;
      m_indicator_running=false;
      m_structure_running=false;
      m_liquidity_running=false;
      m_order_block_running=false;
      m_fair_value_gap_running=false;
      m_market_context_running=false;
      m_confirmation_running=false;

      m_configured=false;
      m_initialized=false;
      m_running=false;
      m_operational=false;

      m_configuration_time=0;
      m_initialization_time=0;
      m_start_time=0;
      m_stop_time=0;
      m_shutdown_time=0;
      m_last_failure_time=0;

      m_last_error="";
     }

   //+------------------------------------------------------------------+
   //| Validate dependency references and identity.                    |
   //+------------------------------------------------------------------+
   bool ValidateDependencies(
      string &error_message)
     {
      error_message="";


      if(m_runtime_context==NULL)
        {
         error_message=
            "Runtime Context dependency is null.";

         return(false);
        }

      if(m_market_data_engine==NULL)
        {
         error_message=
            "Market Data Engine dependency is null.";

         return(false);
        }

      if(m_timeframe_engine==NULL)
        {
         error_message=
            "Timeframe Engine dependency is null.";

         return(false);
        }

      if(m_indicator_engine==NULL)
        {
         error_message=
            "Indicator Engine dependency is null.";

         return(false);
        }

      if(m_structure_engine==NULL)
        {
         error_message=
            "Market Structure Engine dependency is null.";

         return(false);
        }

      if(m_liquidity_engine==NULL)
        {
         error_message=
            "Liquidity Engine dependency is null.";

         return(false);
        }

      if(m_order_block_engine==NULL)
        {
         error_message=
            "Order Block Engine dependency is null.";

         return(false);
        }

      if(m_fair_value_gap_engine==NULL)
        {
         error_message=
            "Fair Value Gap Engine dependency is null.";

         return(false);
        }

      if(m_confirmation_engine==NULL)
        {
         error_message=
            "Confirmation Engine dependency is null.";

         return(false);
        }

      if(m_logger==NULL)
        {
         error_message=
            "Logger dependency is null.";

         return(false);
        }

      if(m_error_handler==NULL)
        {
         error_message=
            "Error Handler dependency is null.";

         return(false);
        }

      if(m_performance_monitor==NULL)
        {
         error_message=
            "Performance Monitor dependency is null.";

         return(false);
        }

      if(m_event_bus==NULL)
        {
         error_message=
            "Event Bus dependency is null.";

         return(false);
        }

      if(StringLen(m_symbol)==0)
        {
         error_message=
            "Market Analysis symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe=
         FTSResolveTimeframe(
            m_timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message=
            "Market Analysis timeframe is invalid.";

         return(false);
        }

      if(!m_runtime_context.IsInitialized())
        {
         error_message=
            "Runtime Context must be initialized before Market Analysis.";

         return(false);
        }

      m_timeframe=
         resolved_timeframe;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure Market Data Engine.                                   |
   //+------------------------------------------------------------------+
   bool ConfigureMarketData(
      string &error_message)
     {
      error_message="";

      SFTSMarketDataConfig configuration;
      configuration.SetDefaults();

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Market Data configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_market_data_engine.Configure(
            configuration,
            m_runtime_context,
            m_logger,
            m_error_handler,
            m_performance_monitor,
            m_event_bus,
            error_message))
        {
         error_message=
            "Market Data configuration failed: "+
            error_message;

         return(false);
        }

      m_market_data_configured=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure Timeframe Engine.                                     |
   //+------------------------------------------------------------------+
   bool ConfigureTimeframe(
      string &error_message)
     {
      error_message="";

      SFTSTimeframeEngineConfig configuration;
      configuration.SetDefaults();

      // The Timeframe Engine base cache must match the explicit runtime
      // timeframe selected by the Integration Engine, not an implicit chart
      // default that could diverge during reuse or testing.
      configuration.symbol =
         m_symbol;

      configuration.base_timeframe =
         m_timeframe;

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Timeframe configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_timeframe_engine.Configure(
            configuration,
            m_runtime_context,
            m_market_data_engine,
            m_logger,
            m_error_handler,
            m_performance_monitor,
            m_event_bus,
            error_message))
        {
         error_message=
            "Timeframe configuration failed: "+
            error_message;

         return(false);
        }

      m_timeframe_configured=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure Indicator Engine.                                     |
   //+------------------------------------------------------------------+
   bool ConfigureIndicator(
      string &error_message)
     {
      error_message="";

      SFTSIndicatorEngineConfig configuration;
      configuration.SetDefaults();

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Indicator configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_indicator_engine.Configure(
            configuration,
            m_runtime_context,
            m_market_data_engine,
            m_logger,
            m_error_handler,
            m_performance_monitor,
            m_event_bus,
            error_message))
        {
         error_message=
            "Indicator configuration failed: "+
            error_message;

         return(false);
        }

      m_indicator_configured=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure Market Structure Engine.                              |
   //+------------------------------------------------------------------+
   bool ConfigureStructure(
      string &error_message)
     {
      error_message="";

      SFTSMarketStructureConfig configuration;
      configuration.SetDefaults();

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Market Structure configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_structure_engine.Configure(
            m_symbol,
            m_timeframe,
            configuration,
            m_runtime_context,
            m_market_data_engine,
            m_indicator_engine,
            m_timeframe_engine,
            m_logger,
            m_error_handler,
            m_performance_monitor,
            m_event_bus,
            error_message))
        {
         error_message=
            "Market Structure configuration failed: "+
            error_message;

         return(false);
        }

      m_structure_configured=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure Liquidity Engine.                                     |
   //+------------------------------------------------------------------+
   bool ConfigureLiquidity(
      string &error_message)
     {
      error_message="";

      SFTSLiquidityEngineConfig configuration;
      configuration.SetDefaults();

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Liquidity configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_liquidity_engine.Configure(
            m_symbol,
            m_timeframe,
            configuration,
            m_runtime_context,
            m_market_data_engine,
            m_indicator_engine,
            m_timeframe_engine,
            m_structure_engine,
            m_logger,
            m_error_handler,
            m_performance_monitor,
            m_event_bus,
            error_message))
        {
         error_message=
            "Liquidity configuration failed: "+
            error_message;

         return(false);
        }

      m_liquidity_configured=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure Order Block Engine.                                   |
   //+------------------------------------------------------------------+
   bool ConfigureOrderBlock(
      string &error_message)
     {
      error_message="";

      SFTSOrderBlockEngineConfig configuration;
      configuration.SetDefaults();

      // Phase 27.5.6B: production-safe diagnostic control.
      // Detailed Order Block reconstruction and lifecycle logs are emitted
      // only when the root diagnostic mode is explicitly enabled.
      configuration.log_candidates=m_order_block_diagnostic_mode;
      configuration.log_confirmations=m_order_block_diagnostic_mode;
      configuration.log_mitigation=m_order_block_diagnostic_mode;
      configuration.log_invalidations=m_order_block_diagnostic_mode;

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Order Block configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_order_block_engine.Configure(
            m_symbol,
            m_timeframe,
            configuration,
            m_runtime_context,
            m_market_data_engine,
            m_indicator_engine,
            m_timeframe_engine,
            m_structure_engine,
            m_liquidity_engine,
            m_logger,
            m_error_handler,
            m_performance_monitor,
            m_event_bus,
            error_message))
        {
         error_message=
            "Order Block configuration failed: "+
            error_message;

         return(false);
        }

      m_order_block_configured=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure Fair Value Gap Engine.                                |
   //+------------------------------------------------------------------+
   bool ConfigureFairValueGap(
      string &error_message)
     {
      error_message="";

      SFTSFairValueGapConfig configuration;
      configuration.SetDefaults();
      configuration.symbol=m_symbol;
      configuration.timeframe=m_timeframe;

      string validation_error="";

      if(!configuration.Validate(validation_error))
        {
         error_message=
            "Fair Value Gap configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_fair_value_gap_engine.Configure(
            configuration,
            m_event_bus,
            error_message))
        {
         error_message=
            "Fair Value Gap configuration failed: "+
            error_message;

         return(false);
        }

      m_fair_value_gap_configured=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure Market Context Engine (Phase 06, core-foundation-      |
   //| contracts activation).                                          |
   //+------------------------------------------------------------------+
   bool ConfigureMarketContext(
      string &error_message)
     {
      error_message="";

      SFTSMarketContextConfig configuration;
      configuration.SetDefaults();
      configuration.symbol=m_symbol;
      configuration.timeframe=m_timeframe;

      string validation_error="";

      if(!configuration.Validate(validation_error))
        {
         error_message=
            "Market Context configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_market_context_engine.Configure(
            configuration,
            m_event_bus,
            error_message))
        {
         error_message=
            "Market Context configuration failed: "+
            error_message;

         return(false);
        }

      m_market_context_configured=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure Confirmation Engine.                                  |
   //+------------------------------------------------------------------+
   bool ConfigureConfirmation(
      string &error_message)
     {
      error_message="";

      SFTSConfirmationEngineConfig configuration;
      configuration.SetDefaults();

      // Discovery Item D6: require_structure/require_liquidity are the two Confirmation fields with a
      // verified, same-concept counterpart in CFTSConfiguration (SignalPolicy.require_market_structure/
      // require_liquidity_event). Confirmation's own weighting/threshold/veto fields have no verified
      // CFTSConfiguration counterpart and keep their SetDefaults() values -- see
      // 00-MASTER-ROADMAP.md, Discovery Item D6, for the full field-mapping record.
      if(m_operator_policy_provided)
        {
         configuration.require_structure=
            m_operator_signal_policy.require_market_structure;
         configuration.require_liquidity=
            m_operator_signal_policy.require_liquidity_event;
        }

      string validation_error="";

      if(!configuration.Validate(
            validation_error))
        {
         error_message=
            "Confirmation configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_confirmation_engine.Configure(
            m_symbol,
            m_timeframe,
            configuration,
            FTS_CONFIRMATION_ORDER_BLOCK_SELECT_STRONGEST,
            m_runtime_context,
            m_timeframe_engine,
            m_structure_engine,
            m_liquidity_engine,
            m_order_block_engine,
            m_logger,
            m_error_handler,
            m_performance_monitor,
            m_event_bus,
            error_message))
        {
         error_message=
            "Confirmation configuration failed: "+
            error_message;

         return(false);
        }

      m_confirmation_configured=true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure all engines transactionally.                          |
   //+------------------------------------------------------------------+
   bool ConfigureAll(
      string &error_message)
     {
      error_message="";

      if(!ConfigureMarketData(
            error_message))
         return(false);

      if(!ConfigureTimeframe(
            error_message))
         return(false);

      if(!ConfigureIndicator(
            error_message))
         return(false);

      if(!ConfigureStructure(
            error_message))
         return(false);

      if(!ConfigureLiquidity(
            error_message))
         return(false);

      if(!ConfigureOrderBlock(
            error_message))
         return(false);

      if(!ConfigureFairValueGap(
            error_message))
         return(false);

      if(!ConfigureMarketContext(
            error_message))
         return(false);

      if(!ConfigureConfirmation(
            error_message))
         return(false);

      m_configured=
         m_market_data_configured &&
         m_timeframe_configured &&
         m_indicator_configured &&
         m_structure_configured &&
         m_liquidity_configured &&
         m_order_block_configured &&
         m_fair_value_gap_configured &&
         m_market_context_configured &&
         m_confirmation_configured;

      if(!m_configured)
        {
         error_message=
            "Market Analysis configuration is incomplete.";

         return(false);
        }

      m_configuration_time=
         SafeCurrentTime();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register every timeframe required by Confirmation alignment.    |
   //|                                                                  |
   //| Registration occurs after Timeframe initialization and before    |
   //| Timeframe startup/warmup so all required caches participate in   |
   //| the same deterministic startup cycle.                            |
   //+------------------------------------------------------------------+
   bool RegisterConfirmationTimeframeDependencies(
      string &error_message)
     {
      error_message="";

      if(!m_timeframe_engine.IsInitialized())
        {
         error_message=
            "Timeframe Engine must be initialized before registering "
            "Confirmation timeframe dependencies.";

         return(false);
        }

      SFTSConfirmationEngineConfig confirmation_configuration;
      confirmation_configuration.SetDefaults();

      string validation_error="";

      if(!confirmation_configuration.Validate(
            validation_error))
        {
         error_message=
            "Confirmation timeframe dependency configuration is invalid: "+
            validation_error;

         return(false);
        }

      for(int index=0;
          index<confirmation_configuration.alignment_timeframe_count;
          index++)
        {
         const ENUM_TIMEFRAMES required_timeframe=
            confirmation_configuration.alignment_timeframes[index];

         if(required_timeframe==PERIOD_CURRENT)
           {
            error_message=
               StringFormat(
                  "Confirmation alignment timeframe %d is not explicit.",
                  index);

            return(false);
           }

         int context_index=
            FTS_TIMEFRAME_INVALID_INDEX;

         string registration_error="";

         if(!m_timeframe_engine.RegisterTimeframe(
               required_timeframe,
               confirmation_configuration.alignment_required[index],
               false,
               context_index,
               registration_error))
           {
            error_message=
               StringFormat(
                  "Unable to register Confirmation timeframe %s: %s",
                  EnumToString(required_timeframe),
                  registration_error);

            return(false);
           }

         PrintFormat(
            "[Failure_To_Success] Confirmation timeframe dependency registered | "
            "timeframe=%s | required=%s | context_index=%d",
            EnumToString(required_timeframe),
            confirmation_configuration.alignment_required[index] ?
               "true" :
               "false",
            context_index);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize all engines transactionally.                         |
   //+------------------------------------------------------------------+
   bool InitializeAll(
      string &error_message)
     {
      error_message="";

      if(!m_market_data_engine.Initialize(
            error_message))
        {
         error_message=
            "Market Data initialization failed: "+
            error_message;

         return(false);
        }

      m_market_data_initialized=
         m_market_data_engine.IsInitialized();

      if(!m_market_data_initialized)
        {
         error_message=
            "Market Data Engine did not reach initialized state.";

         return(false);
        }

      if(!m_timeframe_engine.Initialize(
            error_message))
        {
         error_message=
            "Timeframe initialization failed: "+
            error_message;

         return(false);
        }

      m_timeframe_initialized=
         m_timeframe_engine.IsInitialized();

      if(!m_timeframe_initialized)
        {
         error_message=
            "Timeframe Engine did not reach initialized state.";

         return(false);
        }

      if(!RegisterConfirmationTimeframeDependencies(
            error_message))
        {
         error_message=
            "Confirmation timeframe dependency registration failed: "+
            error_message;

         return(false);
        }

      // Market Structure initialization requires the Timeframe Engine
      // to be running, not merely initialized. Start it only after all
      // Confirmation-required timeframes have been registered so startup
      // warmup refreshes every dependency cache.
      if(!m_timeframe_engine.IsRunning())
        {
         string timeframe_start_error="";

         if(!m_timeframe_engine.Start(
               timeframe_start_error))
           {
            error_message=
               "Timeframe start-before-structure failed: "+
               timeframe_start_error;

            return(false);
           }
        }

      m_timeframe_running=
         m_timeframe_engine.IsRunning();

      if(!m_timeframe_running)
        {
         error_message=
            "Timeframe Engine did not reach running state before Market Structure initialization.";

         return(false);
        }

      if(!m_indicator_engine.Initialize(
            error_message))
        {
         error_message=
            "Indicator initialization failed: "+
            error_message;

         return(false);
        }

      m_indicator_initialized=
         m_indicator_engine.IsInitialized();

      if(!m_indicator_initialized)
        {
         error_message=
            "Indicator Engine did not reach initialized state.";

         return(false);
        }

      if(!m_structure_engine.Initialize(
            error_message))
        {
         error_message=
            "Market Structure initialization failed: "+
            error_message;

         return(false);
        }

      m_structure_initialized=
         m_structure_engine.IsInitialized();

      if(!m_structure_initialized)
        {
         error_message=
            "Market Structure Engine did not reach initialized state.";

         return(false);
        }

      // Liquidity initialization requires Market Structure to be both
      // initialized and running.
      if(!m_structure_engine.IsRunning())
        {
         string structure_start_error="";

         if(!m_structure_engine.Start(
               structure_start_error))
           {
            error_message=
               "Market Structure start-before-liquidity failed: "+
               structure_start_error;

            return(false);
           }
        }

      m_structure_running=
         m_structure_engine.IsRunning();

      if(!m_structure_running)
        {
         error_message=
            "Market Structure Engine did not reach running state before Liquidity initialization.";

         return(false);
        }

      if(!m_liquidity_engine.Initialize(
            error_message))
        {
         error_message=
            "Liquidity initialization failed: "+
            error_message;

         return(false);
        }

      m_liquidity_initialized=
         m_liquidity_engine.IsInitialized();

      if(!m_liquidity_initialized)
        {
         error_message=
            "Liquidity Engine did not reach initialized state.";

         return(false);
        }

      // Order Block initialization requires Liquidity to be operational.
      if(!m_liquidity_engine.IsRunning())
        {
         string liquidity_start_error="";

         if(!m_liquidity_engine.Start(
               liquidity_start_error))
           {
            error_message=
               "Liquidity start-before-order-block failed: "+
               liquidity_start_error;

            return(false);
           }
        }

      m_liquidity_running=
         m_liquidity_engine.IsRunning();

      if(!m_liquidity_running)
        {
         error_message=
            "Liquidity Engine did not reach running state before Order Block initialization.";

         return(false);
        }

      if(!m_order_block_engine.Initialize(
            error_message))
        {
         error_message=
            "Order Block initialization failed: "+
            error_message;

         return(false);
        }

      m_order_block_initialized=
         m_order_block_engine.IsInitialized();

      if(!m_order_block_initialized)
        {
         error_message=
            "Order Block Engine did not reach initialized state.";

         return(false);
        }

      // Confirmation initialization consumes live upstream analytical
      // state, so Order Block must already be operational.
      if(!m_order_block_engine.IsRunning())
        {
         string order_block_start_error="";

         if(!m_order_block_engine.Start(
               order_block_start_error))
           {
            error_message=
               "Order Block start-before-confirmation failed: "+
               order_block_start_error;

            return(false);
           }
        }

      m_order_block_running=
         m_order_block_engine.IsRunning();

      if(!m_order_block_running)
        {
         error_message=
            "Order Block Engine did not reach running state before Fair Value Gap initialization.";

         return(false);
        }

      if(!m_fair_value_gap_engine.Initialize(
            error_message))
        {
         error_message=
            "Fair Value Gap initialization failed: "+
            error_message;

         return(false);
        }

      m_fair_value_gap_initialized=
         m_fair_value_gap_engine.State()==FTS_FVG_ENGINE_INITIALIZED;

      if(!m_fair_value_gap_initialized)
        {
         error_message=
            "Fair Value Gap Engine did not reach initialized state.";

         return(false);
        }

      if(!m_fair_value_gap_engine.Start(
            error_message))
        {
         error_message=
            "Fair Value Gap start-before-confirmation failed: "+
            error_message;

         return(false);
        }

      m_fair_value_gap_running=
         m_fair_value_gap_engine.IsRunning();

      if(!m_fair_value_gap_running)
        {
         error_message=
            "Fair Value Gap Engine did not reach running state before Confirmation initialization.";

         return(false);
        }

      // FVG historical warm-up is intentionally deferred until the
      // first authoritative closed-bar runtime cycle. WarmUp() requires
      // committed Market Structure and Liquidity provenance and therefore
      // must not execute during lifecycle initialization, before those
      // upstream snapshots exist.

      if(!m_market_context_engine.Initialize(
            error_message))
        {
         error_message=
            "Market Context initialization failed: "+
            error_message;

         return(false);
        }

      m_market_context_initialized=
         m_market_context_engine.State()==FTS_MARKET_CONTEXT_INITIALIZED;

      if(!m_market_context_initialized)
        {
         error_message=
            "Market Context Engine did not reach initialized state.";

         return(false);
        }

      if(!m_market_context_engine.Start(
            error_message))
        {
         error_message=
            "Market Context start-before-confirmation failed: "+
            error_message;

         return(false);
        }

      m_market_context_running=
         m_market_context_engine.IsRunning();

      if(!m_market_context_running)
        {
         error_message=
            "Market Context Engine did not reach running state before Confirmation initialization.";

         return(false);
        }

      // Market Context's dealing range is bound and refreshed per closed-bar
      // cycle by the Runtime Coordinator (mirroring FVG); no bind happens
      // here, since a committed Market Structure range does not exist yet
      // during lifecycle initialization.

      if(!m_confirmation_engine.Initialize(
            error_message))
        {
         error_message=
            "Confirmation initialization failed: "+
            error_message;

         return(false);
        }

      m_confirmation_initialized=
         m_confirmation_engine.IsInitialized();

      if(!m_confirmation_initialized)
        {
         error_message=
            "Confirmation Engine did not reach initialized state.";

         return(false);
        }

      // Entry Engine initialization requires the Confirmation Engine to
      // be initialized, running, and valid. Activate Confirmation before
      // returning control to the System Integration Engine.
      if(!m_confirmation_engine.IsRunning())
        {
         string confirmation_start_error="";

         if(!m_confirmation_engine.Start(
               confirmation_start_error))
           {
            error_message=
               "Confirmation start-before-entry failed: "+
               confirmation_start_error;

            return(false);
           }
        }

      m_confirmation_running=
         m_confirmation_engine.IsRunning();

      if(!m_confirmation_running ||
         !m_confirmation_engine.IsValid())
        {
         error_message=
            "Confirmation Engine did not reach a running and valid state before Entry initialization.";

         return(false);
        }

      m_initialized=
         m_market_data_initialized &&
         m_timeframe_initialized &&
         m_indicator_initialized &&
         m_structure_initialized &&
         m_liquidity_initialized &&
         m_order_block_initialized &&
         m_fair_value_gap_initialized &&
         m_market_context_initialized &&
         m_confirmation_initialized;

      if(!m_initialized)
        {
         error_message=
            "Market Analysis initialization is incomplete.";

         return(false);
        }

      m_initialization_time=
         SafeCurrentTime();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Recalculate lifecycle state from owned engines.                 |
   //+------------------------------------------------------------------+
   void UpdateOperationalState()
     {
      m_market_data_running=
         m_market_data_engine!=NULL &&
         m_market_data_engine.IsRunning();

      m_timeframe_running=
         m_timeframe_engine!=NULL &&
         m_timeframe_engine.IsRunning();

      m_indicator_running=
         m_indicator_engine!=NULL &&
         m_indicator_engine.IsRunning();

      m_structure_running=
         m_structure_engine!=NULL &&
         m_structure_engine.IsRunning();

      m_liquidity_running=
         m_liquidity_engine!=NULL &&
         m_liquidity_engine.IsRunning();

      m_order_block_running=
         m_order_block_engine!=NULL &&
         m_order_block_engine.IsRunning();

      m_fair_value_gap_running=
         m_fair_value_gap_engine!=NULL &&
         m_fair_value_gap_engine.IsRunning();

      m_market_context_running=
         m_market_context_engine!=NULL &&
         m_market_context_engine.IsRunning();

      m_confirmation_running=
         m_confirmation_engine!=NULL &&
         m_confirmation_engine.IsRunning();

      m_running=
         m_market_data_running &&
         m_timeframe_running &&
         m_indicator_running &&
         m_structure_running &&
         m_liquidity_running &&
         m_order_block_running &&
         m_fair_value_gap_running &&
         m_market_context_running &&
         m_confirmation_running;

      m_operational=
         m_configured &&
         m_initialized &&
         m_running;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSMarketAnalysisLifecycleCoordinator()
     {
      ResetState();
     }

   //+------------------------------------------------------------------+
   //| Configure and initialize every analytical engine.              |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                  symbol,
      const ENUM_TIMEFRAMES         timeframe,
      const bool                    order_block_diagnostic_mode,
      CFTSRuntimeContext           *runtime_context,
      CFTSMarketDataEngine         *market_data_engine,
      CFTSTimeframeEngine          *timeframe_engine,
      CFTSIndicatorEngine          *indicator_engine,
      CFTSMarketStructureEngine    *structure_engine,
      CFTSLiquidityEngine          *liquidity_engine,
      CFTSOrderBlockEngine         *order_block_engine,
      CFTSFairValueGapEngine       *fair_value_gap_engine,
      CFTSMarketContextEngine      *market_context_engine,
      CFTSConfirmationEngine       *confirmation_engine,
      CFTSLogger                   *logger,
      CFTSErrorHandler             *error_handler,
      CFTSPerformanceMonitor       *performance_monitor,
      CFTSEventBus                 *event_bus,
      const SFTSSignalPolicyConfig &operator_signal_policy,
      const bool                    operator_policy_provided,
      string                       &error_message)
     {
      error_message="";

      if(m_initialized ||
         m_running)
        {
         error_message=
            "Market Analysis Lifecycle Coordinator is already active.";

         return(false);
        }

      m_symbol=
         symbol;

      m_timeframe=
         timeframe;

      m_order_block_diagnostic_mode=
         order_block_diagnostic_mode;

      // Discovery Item D6.
      m_operator_signal_policy=
         operator_signal_policy;

      m_operator_policy_provided=
         operator_policy_provided;

      m_runtime_context=
         runtime_context;

      m_market_data_engine=
         market_data_engine;

      m_timeframe_engine=
         timeframe_engine;

      m_indicator_engine=
         indicator_engine;

      m_structure_engine=
         structure_engine;

      m_liquidity_engine=
         liquidity_engine;

      m_order_block_engine=
         order_block_engine;

      m_fair_value_gap_engine=
         fair_value_gap_engine;

      m_market_context_engine=
         market_context_engine;

      m_confirmation_engine=
         confirmation_engine;

      m_logger=
         logger;

      m_error_handler=
         error_handler;

      m_performance_monitor=
         performance_monitor;

      m_event_bus=
         event_bus;

      if(!ValidateDependencies(
            error_message))
        {
         RecordFailure(
            error_message);

         return(false);
        }

      if(!ConfigureAll(
            error_message))
        {
         RecordFailure(
            error_message);

         string rollback_error="";

         Shutdown(
            rollback_error);

         AppendError(
            error_message,
            "Rollback",
            rollback_error);

         return(false);
        }

      if(!InitializeAll(
            error_message))
        {
         RecordFailure(
            error_message);

         string rollback_error="";

         Shutdown(
            rollback_error);

         AppendError(
            error_message,
            "Rollback",
            rollback_error);

         return(false);
        }

      UpdateOperationalState();

      m_last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start every analytical engine in dependency order.             |
   //+------------------------------------------------------------------+
   bool Start(
      string &error_message)
     {
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Market Analysis Lifecycle Coordinator is not initialized.";

         RecordFailure(
            error_message);

         return(false);
        }

      if(m_running)
         return(true);

      string local_error="";

      if(!m_market_data_engine.IsRunning())
        {
         if(!m_market_data_engine.Start(
               local_error))
           {
            error_message=
               "Market Data start failed: "+
               local_error;

            RecordFailure(
               error_message);

            return(false);
           }
        }

      m_market_data_running=
         m_market_data_engine.IsRunning();

      local_error="";

      if(!m_timeframe_engine.IsRunning())
        {
         if(!m_timeframe_engine.Start(
               local_error))
           {
            error_message=
               "Timeframe start failed: "+
               local_error;

            Stop(
               local_error);

            RecordFailure(
               error_message);

            return(false);
           }
        }

      m_timeframe_running=
         m_timeframe_engine.IsRunning();

      if(!m_timeframe_running)
        {
         error_message=
            "Timeframe Engine did not reach running state.";

         Stop(
            local_error);

         RecordFailure(
            error_message);

         return(false);
        }

      local_error="";

      if(!m_indicator_engine.IsRunning())
        {
         if(!m_indicator_engine.Start(
               local_error))
           {
            error_message=
               "Indicator start failed: "+
               local_error;

            Stop(
               local_error);

            RecordFailure(
               error_message);

            return(false);
           }
        }

      m_indicator_running=
         m_indicator_engine.IsRunning();

      local_error="";

      if(!m_structure_engine.IsRunning())
        {
         if(!m_structure_engine.Start(
               local_error))
           {
            error_message=
               "Market Structure start failed: "+
               local_error;

            Stop(
               local_error);

            RecordFailure(
               error_message);

            return(false);
           }
        }

      m_structure_running=
         m_structure_engine.IsRunning();

      local_error="";

      if(!m_liquidity_engine.IsRunning())
        {
         if(!m_liquidity_engine.Start(
               local_error))
           {
            error_message=
               "Liquidity start failed: "+
               local_error;

            Stop(
               local_error);

            RecordFailure(
               error_message);

            return(false);
           }
        }

      m_liquidity_running=
         m_liquidity_engine.IsRunning();

      local_error="";

      if(!m_order_block_engine.IsRunning())
        {
         if(!m_order_block_engine.Start(
               local_error))
           {
            error_message=
               "Order Block start failed: "+
               local_error;

            Stop(
               local_error);

            RecordFailure(
               error_message);

            return(false);
           }
        }

      m_order_block_running=
         m_order_block_engine.IsRunning();

      local_error="";

      if(!m_fair_value_gap_engine.IsRunning())
        {
         if(!m_fair_value_gap_engine.Start(
               local_error))
           {
            error_message=
               "Fair Value Gap start failed: "+
               local_error;

            Stop(local_error);

            RecordFailure(error_message);

            return(false);
           }
        }

      m_fair_value_gap_running=
         m_fair_value_gap_engine.IsRunning();

      if(!m_fair_value_gap_running)
        {
         error_message=
            "Fair Value Gap Engine did not reach running state.";

         Stop(local_error);
         RecordFailure(error_message);
         return(false);
        }

      local_error="";

      if(!m_confirmation_engine.IsRunning())
        {
         if(!m_confirmation_engine.Start(
               local_error))
           {
            error_message=
               "Confirmation start failed: "+
               local_error;

            Stop(
               local_error);

            RecordFailure(
               error_message);

            return(false);
           }
        }

      m_confirmation_running=
         m_confirmation_engine.IsRunning();

      UpdateOperationalState();

      if(!m_running ||
         !m_operational)
        {
         error_message=
            "Market Analysis lifecycle did not reach operational state.";

         string stop_error="";

         Stop(
            stop_error);

         AppendError(
            error_message,
            "Rollback",
            stop_error);

         RecordFailure(
            error_message);

         return(false);
        }

      m_start_time=
         SafeCurrentTime();

      m_last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop analytical engines in reverse dependency order.           |
   //+------------------------------------------------------------------+
   bool Stop(
      string &error_message)
     {
      error_message="";

      bool successful=true;

      string local_error="";

      if(m_confirmation_engine!=NULL &&
         m_confirmation_engine.IsRunning())
        {
         if(!m_confirmation_engine.Stop(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Confirmation stop",
               local_error);
           }
        }

      m_confirmation_running=false;

      local_error="";

      if(m_fair_value_gap_engine!=NULL &&
         m_fair_value_gap_engine.IsRunning())
        {
         if(!m_fair_value_gap_engine.Stop(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Fair Value Gap stop",
               local_error);
           }
        }

      m_fair_value_gap_running=false;

      local_error="";

      if(m_market_context_engine!=NULL &&
         m_market_context_engine.IsRunning())
        {
         if(!m_market_context_engine.Stop(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Market Context stop",
               local_error);
           }
        }

      m_market_context_running=false;

      local_error="";

      if(m_order_block_engine!=NULL &&
         m_order_block_engine.IsRunning())
        {
         if(!m_order_block_engine.Stop(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Order Block stop",
               local_error);
           }
        }

      m_order_block_running=false;

      local_error="";

      if(m_liquidity_engine!=NULL &&
         m_liquidity_engine.IsRunning())
        {
         if(!m_liquidity_engine.Stop(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Liquidity stop",
               local_error);
           }
        }

      m_liquidity_running=false;

      local_error="";

      if(m_structure_engine!=NULL &&
         m_structure_engine.IsRunning())
        {
         if(!m_structure_engine.Stop(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Market Structure stop",
               local_error);
           }
        }

      m_structure_running=false;

      local_error="";

      if(m_indicator_engine!=NULL &&
         m_indicator_engine.IsRunning())
        {
         if(!m_indicator_engine.Stop(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Indicator stop",
               local_error);
           }
        }

      m_indicator_running=false;

      local_error="";

      if(m_timeframe_engine!=NULL &&
         m_timeframe_engine.IsRunning())
        {
         if(!m_timeframe_engine.Stop(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Timeframe stop",
               local_error);
           }
        }

      m_timeframe_running=false;

      local_error="";

      if(m_market_data_engine!=NULL &&
         m_market_data_engine.IsRunning())
        {
         if(!m_market_data_engine.Stop(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Market Data stop",
               local_error);
           }
        }

      m_market_data_running=false;

      m_running=false;
      m_operational=false;

      m_stop_time=
         SafeCurrentTime();

      if(!successful)
         RecordFailure(
            error_message);
      else
         m_last_error="";

      return(successful);
     }

   //+------------------------------------------------------------------+
   //| Shut down analytical engines in reverse dependency order.       |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message="";

      bool successful=true;

      if(m_running)
        {
         string stop_error="";

         if(!Stop(
               stop_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Market Analysis stop",
               stop_error);
           }
        }

      string local_error="";

      if(m_confirmation_engine!=NULL &&
         m_confirmation_initialized)
        {
         if(!m_confirmation_engine.Shutdown(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Confirmation shutdown",
               local_error);
           }
        }

      m_confirmation_initialized=false;
      m_confirmation_configured=false;

      local_error="";

      if(m_fair_value_gap_engine!=NULL &&
         m_fair_value_gap_initialized)
        {
         m_fair_value_gap_engine.Shutdown();
        }

      m_fair_value_gap_initialized=false;
      m_fair_value_gap_configured=false;

      local_error="";

      if(m_market_context_engine!=NULL &&
         m_market_context_initialized)
        {
         m_market_context_engine.Shutdown();
        }

      m_market_context_initialized=false;
      m_market_context_configured=false;

      local_error="";

      if(m_order_block_engine!=NULL &&
         m_order_block_initialized)
        {
         if(!m_order_block_engine.Shutdown(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Order Block shutdown",
               local_error);
           }
        }

      m_order_block_initialized=false;
      m_order_block_configured=false;

      local_error="";

      if(m_liquidity_engine!=NULL &&
         m_liquidity_initialized)
        {
         if(!m_liquidity_engine.Shutdown(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Liquidity shutdown",
               local_error);
           }
        }

      m_liquidity_initialized=false;
      m_liquidity_configured=false;

      local_error="";

      if(m_structure_engine!=NULL &&
         m_structure_initialized)
        {
         if(!m_structure_engine.Shutdown(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Market Structure shutdown",
               local_error);
           }
        }

      m_structure_initialized=false;
      m_structure_configured=false;

      local_error="";

      if(m_indicator_engine!=NULL &&
         m_indicator_initialized)
        {
         if(!m_indicator_engine.Shutdown(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Indicator shutdown",
               local_error);
           }
        }

      m_indicator_initialized=false;
      m_indicator_configured=false;

      local_error="";

      if(m_timeframe_engine!=NULL &&
         m_timeframe_initialized)
        {
         if(!m_timeframe_engine.Shutdown(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Timeframe shutdown",
               local_error);
           }
        }

      m_timeframe_initialized=false;
      m_timeframe_configured=false;

      local_error="";

      if(m_market_data_engine!=NULL &&
         m_market_data_initialized)
        {
         if(!m_market_data_engine.Shutdown(
               local_error))
           {
            successful=false;

            AppendError(
               error_message,
               "Market Data shutdown",
               local_error);
           }
        }

      m_market_data_initialized=false;
      m_market_data_configured=false;

      m_configured=false;
      m_initialized=false;
      m_running=false;
      m_operational=false;

      m_shutdown_time=
         SafeCurrentTime();

      if(!successful)
        {
         RecordFailure(
            error_message);

         return(false);
        }

      m_last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset references after complete shutdown.                       |
   //+------------------------------------------------------------------+
   bool Reset(
      string &error_message)
     {
      error_message="";

      if(m_configured ||
         m_initialized ||
         m_running)
        {
         error_message=
            "Market Analysis Lifecycle Coordinator must be shut down before reset.";

         return(false);
        }

      ResetState();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Re-evaluate current analytical lifecycle state.                 |
   //+------------------------------------------------------------------+
   bool RefreshOperationalState(
      string &error_message)
     {
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Market Analysis Lifecycle Coordinator is not initialized.";

         m_operational=false;

         return(false);
        }

      UpdateOperationalState();

      if(!m_operational)
        {
         error_message=
            "One or more Market Analysis engines are not operational.";

         RecordFailure(
            error_message);

         return(false);
        }

      m_last_error="";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Lifecycle state accessors.                                      |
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
      UpdateOperationalState();

      return(m_operational);
     }

   bool MarketDataOperational()
     {
      return(
         m_market_data_engine!=NULL &&
         m_market_data_engine.IsInitialized() &&
         m_market_data_engine.IsRunning());
     }

   bool TimeframeOperational()
     {
      return(
         m_timeframe_engine!=NULL &&
         m_timeframe_engine.IsInitialized() &&
         m_timeframe_engine.IsRunning());
     }

   bool IndicatorOperational()
     {
      return(
         m_indicator_engine!=NULL &&
         m_indicator_engine.IsInitialized() &&
         m_indicator_engine.IsRunning());
     }

   bool StructureOperational()
     {
      return(
         m_structure_engine!=NULL &&
         m_structure_engine.IsInitialized() &&
         m_structure_engine.IsRunning());
     }

   bool LiquidityOperational()
     {
      return(
         m_liquidity_engine!=NULL &&
         m_liquidity_engine.IsInitialized() &&
         m_liquidity_engine.IsRunning());
     }

   bool OrderBlockOperational()
     {
      return(
         m_order_block_engine!=NULL &&
         m_order_block_engine.IsInitialized() &&
         m_order_block_engine.IsRunning());
     }

   bool FairValueGapOperational()
     {
      return(
         m_fair_value_gap_engine!=NULL &&
         m_fair_value_gap_engine.IsRunning());
     }

   bool ConfirmationOperational()
     {
      return(
         m_confirmation_engine!=NULL &&
         m_confirmation_engine.IsInitialized() &&
         m_confirmation_engine.IsRunning());
     }

   string Symbol()
     {
      return(m_symbol);
     }

   ENUM_TIMEFRAMES Timeframe()
     {
      return(m_timeframe);
     }

   datetime ConfigurationTime()
     {
      return(m_configuration_time);
     }

   datetime InitializationTime()
     {
      return(m_initialization_time);
     }

   datetime StartTime()
     {
      return(m_start_time);
     }

   datetime StopTime()
     {
      return(m_stop_time);
     }

   datetime ShutdownTime()
     {
      return(m_shutdown_time);
     }

   datetime LastFailureTime()
     {
      return(m_last_failure_time);
     }

   string LastError()
     {
      return(m_last_error);
     }
  };
//+------------------------------------------------------------------+
//| Phase 26 Part 4B2 - Final System Integration Lifecycle Wiring    |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Ordered closed-bar market-analysis stage.                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_MARKET_ANALYSIS_PIPELINE_STAGE
  {
   FTS_MARKET_ANALYSIS_STAGE_NONE=0,
   FTS_MARKET_ANALYSIS_STAGE_MARKET_DATA,
   FTS_MARKET_ANALYSIS_STAGE_TIMEFRAME,
   FTS_MARKET_ANALYSIS_STAGE_INDICATORS,
   FTS_MARKET_ANALYSIS_STAGE_MARKET_STRUCTURE,
   FTS_MARKET_ANALYSIS_STAGE_LIQUIDITY,
   FTS_MARKET_ANALYSIS_STAGE_ORDER_BLOCKS,
   FTS_MARKET_ANALYSIS_STAGE_CONFIRMATION_INPUTS,
   FTS_MARKET_ANALYSIS_STAGE_CONFIRMATION,
   FTS_MARKET_ANALYSIS_STAGE_COMMIT,
   FTS_MARKET_ANALYSIS_STAGE_COUNT
  };

//+------------------------------------------------------------------+
//| One stage receipt within a closed-bar analysis cycle.            |
//+------------------------------------------------------------------+
struct SFTSMarketAnalysisStageReceipt
  {
   ENUM_FTS_MARKET_ANALYSIS_PIPELINE_STAGE stage;
   ulong cycle_id;
   datetime closed_bar_time;
   datetime started_time;
   datetime completed_time;
   ulong elapsed_microseconds;

   bool started;
   bool completed;
   bool dependency_complete;
   bool output_valid;
   bool output_fresh;
   bool committed;
   bool successful;

   string output_fingerprint;
   string message;
   string error_message;
   bool valid;

   void Reset()
     {
      stage=FTS_MARKET_ANALYSIS_STAGE_NONE;
      cycle_id=0;
      closed_bar_time=0;
      started_time=0;
      completed_time=0;
      elapsed_microseconds=0;
      started=false;
      completed=false;
      dependency_complete=false;
      output_valid=false;
      output_fresh=false;
      committed=false;
      successful=false;
      output_fingerprint="";
      message="";
      error_message="";
      valid=false;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         stage<=FTS_MARKET_ANALYSIS_STAGE_NONE ||
         stage>=FTS_MARKET_ANALYSIS_STAGE_COUNT ||
         cycle_id==0 ||
         closed_bar_time<=0 ||
         !started ||
         started_time<=0)
        {
         validation_error="Market-analysis stage receipt identity is invalid.";
         return(false);
        }

      if(completed &&
         (completed_time<started_time ||
          !dependency_complete ||
          !output_valid ||
          !output_fresh ||
          StringLen(output_fingerprint)==0))
        {
         validation_error="Completed market-analysis stage receipt is incomplete.";
         return(false);
        }

      if(committed && (!completed || !successful))
        {
         validation_error="Committed market-analysis stage is not successfully completed.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Complete ordered pipeline audit for one closed bar.              |
//+------------------------------------------------------------------+
struct SFTSMarketAnalysisPipelineAudit
  {
   ulong cycle_id;
   datetime closed_bar_time;
   datetime analysis_reference_time;
   datetime started_time;
   datetime completed_time;

   SFTSMarketAnalysisStageReceipt
      stages[FTS_MARKET_ANALYSIS_STAGE_COUNT];

   int completed_stage_count;
   ENUM_FTS_MARKET_ANALYSIS_PIPELINE_STAGE last_completed_stage;

   bool ordering_valid;
   bool freshness_valid;
   bool all_required_stages_complete;
   bool committed;
   bool successful;
   bool valid;

   string cycle_fingerprint;
   string commit_fingerprint;
   string message;
   string error_message;

   void Reset()
     {
      cycle_id=0;
      closed_bar_time=0;
      analysis_reference_time=0;
      started_time=0;
      completed_time=0;

      for(int index=0;
          index<(int)FTS_MARKET_ANALYSIS_STAGE_COUNT;
          index++)
         stages[index].Reset();

      completed_stage_count=0;
      last_completed_stage=FTS_MARKET_ANALYSIS_STAGE_NONE;
      ordering_valid=false;
      freshness_valid=false;
      all_required_stages_complete=false;
      committed=false;
      successful=false;
      valid=false;
      cycle_fingerprint="";
      commit_fingerprint="";
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         cycle_id==0 ||
         closed_bar_time<=0 ||
         analysis_reference_time<closed_bar_time ||
         started_time<=0 ||
         completed_time<started_time ||
         StringLen(cycle_fingerprint)==0)
        {
         validation_error="Market-analysis pipeline audit identity is invalid.";
         return(false);
        }

      if(successful &&
         (!ordering_valid ||
          !freshness_valid ||
          !all_required_stages_complete ||
          !committed ||
          StringLen(commit_fingerprint)==0))
        {
         validation_error="Successful market-analysis pipeline audit is incomplete.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Closed-bar Market Analysis cycle result.                         |
//+------------------------------------------------------------------+
struct SFTSMarketAnalysisCycleResult
  {
   ulong                    cycle_id;
   datetime                 requested_closed_bar_time;
   datetime                 processed_time;
   ulong                    elapsed_microseconds;
   ENUM_FTS_MARKET_TREND    primary_trend;
   SFTSConfirmationResult   confirmation;
   SFTSConfirmationSchedulePermit confirmation_schedule_permit;
   SFTSConfirmationScheduledEvaluationAudit confirmation_schedule_audit;
   SFTSMarketAnalysisPipelineAudit pipeline_audit;
   datetime                 analysis_reference_time;
   string                   cycle_fingerprint;
   string                   commit_fingerprint;
   bool                     upstream_analysis_committed;
   bool                     market_data_refreshed;
   bool                     timeframes_refreshed;
   bool                     indicators_refreshed;
   bool                     structure_refreshed;
   bool                     liquidity_refreshed;
   bool                     order_blocks_refreshed;
   bool                     confirmation_evaluated;
   bool                     duplicate_suppressed;
   bool                     successful;
   bool                     valid;
   string                   failed_stage;
   string                   error_message;

   void Reset()
     {
      cycle_id=0;
      requested_closed_bar_time=0;
      processed_time=0;
      elapsed_microseconds=0;
      primary_trend=FTS_TREND_UNKNOWN;
      confirmation.Reset();
      confirmation_schedule_permit.Reset();
      confirmation_schedule_audit.Reset();
      pipeline_audit.Reset();
      analysis_reference_time=0;
      cycle_fingerprint="";
      commit_fingerprint="";
      upstream_analysis_committed=false;
      market_data_refreshed=false;
      timeframes_refreshed=false;
      indicators_refreshed=false;
      structure_refreshed=false;
      liquidity_refreshed=false;
      order_blocks_refreshed=false;
      confirmation_evaluated=false;
      duplicate_suppressed=false;
      successful=false;
      valid=false;
      failed_stage="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Closed-Bar Market Analysis Runtime Coordinator.                  |
//+------------------------------------------------------------------+
class CFTSMarketAnalysisRuntimeCoordinator
  {
private:
   CFTSMarketAnalysisLifecycleCoordinator *m_lifecycle;
   CFTSMarketDataEngine                   *m_market_data;
   CFTSTimeframeEngine                    *m_timeframes;
   CFTSIndicatorEngine                    *m_indicators;
   CFTSMarketStructureEngine              *m_structure;
   CFTSLiquidityEngine                    *m_liquidity;
   CFTSOrderBlockEngine                   *m_order_blocks;
   CFTSFairValueGapEngine                 *m_fair_value_gap_engine;
   CFTSMarketContextEngine                *m_market_context;
   CFTSConfirmationEngine                 *m_confirmation;
   CFTSConfirmationEntrySchedulingCoordinator *m_scheduler;
   CFTSEventBus                            *m_event_bus;
   string                                  m_symbol;
   ENUM_TIMEFRAMES                         m_primary_timeframe;
   ulong                                   m_next_cycle_id;
   datetime                                m_last_processed_closed_bar_time;
   SFTSMarketAnalysisCycleResult           m_latest_result;
   SFTSMarketAnalysisPipelineAudit         m_latest_pipeline_audit;
   bool                                    m_configured;
   string                                  m_last_error;

   ulong Elapsed(const ulong started)
     {
      const ulong now=(ulong)GetMicrosecondCount();
      return(now>=started ? now-started : 0);
     }

   string BuildPipelineFingerprint(
      const ulong cycle_id,
      const datetime closed_bar_time,
      const string symbol,
      const ENUM_TIMEFRAMES timeframe) const
     {
      return(
         StringFormat(
            "ANALYSIS|%I64u|%I64d|%s|%d",
            cycle_id,
            (long)closed_bar_time,
            symbol,
            (int)timeframe));
     }

   string BuildStageFingerprint(
      const ENUM_FTS_MARKET_ANALYSIS_PIPELINE_STAGE stage,
      const ulong cycle_id,
      const datetime closed_bar_time,
      const string dependency_fingerprint) const
     {
      return(
         StringFormat(
            "STAGE|%d|%I64u|%I64d|%s",
            (int)stage,
            cycle_id,
            (long)closed_bar_time,
            dependency_fingerprint));
     }

   bool StartPipelineStage(
      const ENUM_FTS_MARKET_ANALYSIS_PIPELINE_STAGE stage,
      SFTSMarketAnalysisPipelineAudit &audit,
      string &error_message)
     {
      error_message="";

      if(stage<=FTS_MARKET_ANALYSIS_STAGE_NONE ||
         stage>=FTS_MARKET_ANALYSIS_STAGE_COUNT)
        {
         error_message="Market-analysis pipeline stage is invalid.";
         return(false);
        }

      const int stage_index=(int)stage;

      if(stage_index>1)
        {
         const SFTSMarketAnalysisStageReceipt predecessor=
            audit.stages[stage_index-1];

         if(!predecessor.valid ||
            !predecessor.completed ||
            !predecessor.successful ||
            !predecessor.committed)
           {
            error_message=
               StringFormat(
                  "Market-analysis stage %d cannot start before stage %d commits.",
                  stage_index,
                  stage_index-1);
            return(false);
           }
        }

      SFTSMarketAnalysisStageReceipt receipt;
      receipt.Reset();
      receipt.stage=stage;
      receipt.cycle_id=audit.cycle_id;
      receipt.closed_bar_time=audit.closed_bar_time;
      receipt.started_time=FTSIntegrationSafeCurrentTime();
      receipt.started=true;
      receipt.dependency_complete=true;
      receipt.valid=true;

      audit.stages[stage_index]=receipt;
      return(true);
     }

   bool CompletePipelineStage(
      const ENUM_FTS_MARKET_ANALYSIS_PIPELINE_STAGE stage,
      const string dependency_fingerprint,
      const string message,
      SFTSMarketAnalysisPipelineAudit &audit,
      string &error_message)
     {
      error_message="";

      const int stage_index=(int)stage;

      if(stage_index<=0 ||
         stage_index>=(int)FTS_MARKET_ANALYSIS_STAGE_COUNT)
        {
         error_message="Market-analysis stage completion identity is invalid.";
         return(false);
        }

      SFTSMarketAnalysisStageReceipt receipt=
         audit.stages[stage_index];

      if(!receipt.valid ||
         !receipt.started)
        {
         error_message="Market-analysis stage was not started.";
         return(false);
        }

      receipt.completed_time=FTSIntegrationSafeCurrentTime();
      receipt.elapsed_microseconds=
         receipt.completed_time>=receipt.started_time ?
         (ulong)(receipt.completed_time-receipt.started_time)*1000000 :
         0;

      receipt.output_valid=true;
      receipt.output_fresh=
         audit.analysis_reference_time>=audit.closed_bar_time;
      receipt.output_fingerprint=
         BuildStageFingerprint(
            stage,
            audit.cycle_id,
            audit.closed_bar_time,
            dependency_fingerprint);
      receipt.completed=true;
      receipt.committed=true;
      receipt.successful=true;
      receipt.message=message;
      receipt.error_message="";
      receipt.valid=true;

      string receipt_error="";
      if(!receipt.Validate(receipt_error))
        {
         error_message=receipt_error;
         return(false);
        }

      audit.stages[stage_index]=receipt;
      audit.completed_stage_count++;
      audit.last_completed_stage=stage;
      return(true);
     }

   bool FinalizePipelineAudit(
      SFTSMarketAnalysisPipelineAudit &audit,
      string &error_message)
     {
      error_message="";

      const int required_stage_count=
         (int)FTS_MARKET_ANALYSIS_STAGE_COMMIT;

      audit.ordering_valid=true;
      audit.freshness_valid=true;

      for(int stage_index=1;
          stage_index<=required_stage_count;
          stage_index++)
        {
         const SFTSMarketAnalysisStageReceipt receipt=
            audit.stages[stage_index];

         if(!receipt.valid ||
            !receipt.completed ||
            !receipt.successful ||
            !receipt.committed)
           {
            audit.ordering_valid=false;
            error_message=
               StringFormat(
                  "Required market-analysis stage %d is incomplete.",
                  stage_index);
            return(false);
           }

         if(!receipt.output_fresh)
            audit.freshness_valid=false;
        }

      audit.all_required_stages_complete=
         audit.completed_stage_count==required_stage_count;

      audit.completed_time=FTSIntegrationSafeCurrentTime();
      audit.commit_fingerprint=
         StringFormat(
            "COMMIT|%s|%d|%I64d",
            audit.cycle_fingerprint,
            audit.completed_stage_count,
            (long)audit.completed_time);

      audit.committed=
         audit.ordering_valid &&
         audit.freshness_valid &&
         audit.all_required_stages_complete;

      audit.successful=audit.committed;
      audit.valid=true;
      audit.message=
         audit.committed ?
         "Closed-bar market-analysis pipeline committed." :
         "Closed-bar market-analysis pipeline did not commit.";

      string validation_error="";
      if(!audit.Validate(validation_error))
        {
         error_message=validation_error;
         audit.error_message=error_message;
         audit.successful=false;
         return(false);
        }

      return(true);
     }

   bool Fail(const string stage,const string message,const ulong started,
             SFTSMarketAnalysisCycleResult &result,string &error_message)
     {
      result.failed_stage=stage;
      result.error_message=message;
      result.processed_time=FTSIntegrationSafeCurrentTime();
      result.elapsed_microseconds=Elapsed(started);
      result.successful=false;
      result.valid=true;
      error_message=stage+": "+message;
      m_last_error=error_message;
      m_latest_result=result;

      PrintFormat(
         "[Failure_To_Success] Closed-bar analysis FAILED | "
         "cycle=%I64u | bar=%s | stage=%s | error=%s | "
         "market_data=%s | timeframe=%s | indicator=%s | "
         "structure=%s | liquidity=%s | order_block=%s | "
         "confirmation=%s | elapsed_us=%I64u",
         result.cycle_id,
         result.requested_closed_bar_time>0 ?
            TimeToString(
               result.requested_closed_bar_time,
               TIME_DATE|TIME_MINUTES|TIME_SECONDS) :
            "not-set",
         stage,
         message,
         result.market_data_refreshed ? "PASS" : "PENDING",
         result.timeframes_refreshed ? "PASS" : "PENDING",
         result.indicators_refreshed ? "PASS" : "PENDING",
         result.structure_refreshed ? "PASS" : "PENDING",
         result.liquidity_refreshed ? "PASS" : "PENDING",
         result.order_blocks_refreshed ? "PASS" : "PENDING",
         result.confirmation_evaluated ? "PASS" : "PENDING",
         result.elapsed_microseconds);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Select the two newest completed bars available as of a fixed    |
   //| analysis reference time.                                        |
   //|                                                                  |
   //| This prevents lower-timeframe caches refreshed at current time  |
   //| from leaking bars that completed after the H1 decision boundary. |
   //+------------------------------------------------------------------+
   bool ResolveAlignedClosedBars(
      const ENUM_TIMEFRAMES timeframe,
      const datetime        reference_time,
      SFTSTimeframeBar     &latest,
      SFTSTimeframeBar     &previous,
      string               &error_message)
     {
      latest.Reset();
      previous.Reset();
      error_message="";

      if(reference_time<=0)
        {
         error_message="Alignment reference time is invalid.";
         return(false);
        }

      const SFTSTimeframeEngineConfig timeframe_configuration=
         m_timeframes.Configuration();

      const int maximum_shift=
         MathMax(
            2,
            timeframe_configuration.default_history_bars-1);

      bool latest_found=false;

      for(int shift=1;
          shift<=maximum_shift;
          shift++)
        {
         SFTSTimeframeBar candidate;
         candidate.Reset();

         string local_error="";

         if(!m_timeframes.GetBar(
               timeframe,
               shift,
               true,
               true,
               candidate,
               local_error))
           {
            error_message=
               StringFormat(
                  "Unable to read %s closed bar at shift %d: %s",
                  EnumToString(timeframe),
                  shift,
                  local_error);

            return(false);
           }

         if(!candidate.valid ||
            candidate.close_time<=0)
           {
            error_message=
               StringFormat(
                  "Invalid %s closed bar at shift %d.",
                  EnumToString(timeframe),
                  shift);

            return(false);
           }

         if(candidate.close_time>reference_time)
            continue;

         if(!latest_found)
           {
            latest=candidate;
            latest_found=true;
            continue;
           }

         previous=candidate;

         PrintFormat(
            "[Failure_To_Success] Confirmation as-of bars selected | "
            "timeframe=%s | reference=%s | latest_close=%s | "
            "previous_close=%s",
            EnumToString(timeframe),
            TimeToString(reference_time,TIME_DATE|TIME_MINUTES|TIME_SECONDS),
            TimeToString(latest.close_time,TIME_DATE|TIME_MINUTES|TIME_SECONDS),
            TimeToString(previous.close_time,TIME_DATE|TIME_MINUTES|TIME_SECONDS));

         return(true);
        }

      error_message=
         StringFormat(
            "Unable to find two completed %s bars at or before reference %s.",
            EnumToString(timeframe),
            TimeToString(reference_time,TIME_DATE|TIME_MINUTES|TIME_SECONDS));

      return(false);
     }

   bool BuildAlignmentInputs(
      const datetime reference_time,
      ENUM_FTS_MARKET_TREND &trends[],
      datetime &evidence_times[],
      string &error_message)
     {
      error_message="";

      if(reference_time<=0)
        {
         error_message="Confirmation alignment reference time is invalid.";
         return(false);
        }

      SFTSConfirmationEngineConfig cfg=m_confirmation.Configuration();
      const int count=cfg.alignment_timeframe_count;

      if(count<=0)
        {
         error_message="Confirmation alignment timeframe configuration is empty.";
         return(false);
        }

      if(ArrayResize(trends,count)!=count ||
         ArrayResize(evidence_times,count)!=count)
        {
         error_message="Unable to allocate Confirmation alignment arrays.";
         return(false);
        }

      for(int i=0;i<count;i++)
        {
         const ENUM_TIMEFRAMES tf=
            FTSResolveTimeframe(cfg.alignment_timeframes[i]);

         SFTSTimeframeBar latest;
         SFTSTimeframeBar previous;
         latest.Reset();
         previous.Reset();

         string local_error="";

         if(!ResolveAlignedClosedBars(
               tf,
               reference_time,
               latest,
               previous,
               local_error))
           {
            error_message=
               StringFormat(
                  "Unable to synchronize %s Confirmation evidence: %s",
                  EnumToString(tf),
                  local_error);

            return(false);
           }

         if(tf==m_primary_timeframe)
            trends[i]=m_structure.Trend();
         else if(latest.close>previous.close)
            trends[i]=FTS_TREND_BULLISH;
         else if(latest.close<previous.close)
            trends[i]=FTS_TREND_BEARISH;
         else
            trends[i]=FTS_TREND_RANGE;

         evidence_times[i]=latest.close_time;

         if(evidence_times[i]>reference_time)
           {
            error_message=
               StringFormat(
                  "Internal synchronization error: %s evidence %s exceeds "
                  "reference %s.",
                  EnumToString(tf),
                  TimeToString(evidence_times[i],TIME_DATE|TIME_MINUTES|TIME_SECONDS),
                  TimeToString(reference_time,TIME_DATE|TIME_MINUTES|TIME_SECONDS));

            return(false);
           }
        }

      return(true);
     }

public:
   CFTSMarketAnalysisRuntimeCoordinator()
     {
      m_lifecycle=NULL;
      m_market_data=NULL;
      m_timeframes=NULL;
      m_indicators=NULL;
      m_structure=NULL;
      m_liquidity=NULL;
      m_order_blocks=NULL;
      m_fair_value_gap_engine=NULL;
      m_confirmation=NULL;
      m_scheduler=NULL;
      m_event_bus=NULL;
      m_symbol="";
      m_primary_timeframe=PERIOD_CURRENT;
      m_next_cycle_id=1;
      m_last_processed_closed_bar_time=0;
      m_latest_result.Reset();
      m_latest_pipeline_audit.Reset();
      m_configured=false;
      m_last_error="";
     }

   bool Configure(const string symbol,const ENUM_TIMEFRAMES primary_timeframe,
                  CFTSMarketAnalysisLifecycleCoordinator *lifecycle,
                  CFTSMarketDataEngine *market_data,
                  CFTSTimeframeEngine *timeframes,
                  CFTSIndicatorEngine *indicators,
                  CFTSMarketStructureEngine *structure,
                  CFTSLiquidityEngine *liquidity,
                  CFTSOrderBlockEngine *order_blocks,
                  CFTSFairValueGapEngine *fair_value_gap_engine,
                  CFTSMarketContextEngine *market_context,
                  CFTSConfirmationEngine *confirmation,
                  CFTSConfirmationEntrySchedulingCoordinator *scheduler,
                  CFTSEventBus *event_bus,
                  string &error_message)
     {
      error_message="";
      if(lifecycle==NULL || market_data==NULL || timeframes==NULL || indicators==NULL ||
         structure==NULL || liquidity==NULL || order_blocks==NULL ||
         fair_value_gap_engine==NULL || market_context==NULL || confirmation==NULL ||
         scheduler==NULL || event_bus==NULL)
        {
         error_message="Market Analysis Runtime Coordinator received a null dependency.";
         return(false);
        }
      m_symbol=symbol;
      m_primary_timeframe=FTSResolveTimeframe(primary_timeframe);
      m_lifecycle=lifecycle;
      m_market_data=market_data;
      m_timeframes=timeframes;
      m_indicators=indicators;
      m_structure=structure;
      m_liquidity=liquidity;
      m_order_blocks=order_blocks;
      m_fair_value_gap_engine=fair_value_gap_engine;
      m_market_context=market_context;
      m_confirmation=confirmation;
      m_scheduler=scheduler;
      m_event_bus=event_bus;
      m_last_processed_closed_bar_time=0;
      m_latest_result.Reset();
      m_latest_pipeline_audit.Reset();
      m_last_error="";

      // The runtime coordinator is configured during Integration Initialize(),
      // while the scheduling coordinator intentionally reaches RUNNING state
      // later during Integration Start(). Requiring IsRunning() here creates
      // an impossible initialization-order dependency.
      m_configured=true;
      return(true);
      

        }

   bool ProcessClosedBar(
      const datetime closed_bar_time,
      SFTSMarketAnalysisCycleResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong started=(ulong)GetMicrosecondCount();

      result.cycle_id=m_next_cycle_id++;
      result.requested_closed_bar_time=closed_bar_time;
      result.analysis_reference_time=
         FTSIntegrationSafeCurrentTime();

      result.cycle_fingerprint=
         BuildPipelineFingerprint(
            result.cycle_id,
            closed_bar_time,
            m_symbol,
            m_primary_timeframe);

      result.pipeline_audit.Reset();
      result.pipeline_audit.cycle_id=result.cycle_id;
      result.pipeline_audit.closed_bar_time=closed_bar_time;
      result.pipeline_audit.analysis_reference_time=
         result.analysis_reference_time;
      result.pipeline_audit.started_time=
         result.analysis_reference_time;
      result.pipeline_audit.cycle_fingerprint=
         result.cycle_fingerprint;

      if(!m_configured)
         return(
            Fail(
               "Coordinator",
               "Market Analysis Runtime Coordinator is not configured.",
               started,
               result,
               error_message));

      if(closed_bar_time<=0 ||
         result.analysis_reference_time<closed_bar_time)
         return(
            Fail(
               "ClosedBar",
               "Closed-bar identity is invalid or newer than the analysis reference.",
               started,
               result,
               error_message));

      if(m_last_processed_closed_bar_time>0 &&
         closed_bar_time<=m_last_processed_closed_bar_time)
        {
         result.duplicate_suppressed=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.pipeline_audit.message=
            "Duplicate closed-bar analysis cycle suppressed.";
         result.pipeline_audit.valid=true;
         m_latest_result=result;
         return(true);
        }

      string local_error="";

      if(!m_lifecycle.IsOperational())
         return(
            Fail(
               "Lifecycle",
               "Market Analysis lifecycle is not operational.",
               started,
               result,
               error_message));

      if(!StartPipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_MARKET_DATA,
            result.pipeline_audit,
            local_error))
         return(Fail("MarketDataStart",local_error,started,result,error_message));

      if(!m_market_data.Refresh(local_error))
         return(Fail("MarketData",local_error,started,result,error_message));

      result.market_data_refreshed=true;

      // Program 4, Phase 07: prove -- not just assume -- that Market Data's own refreshed closed-bar
      // state agrees with the canonical closed_bar_time this cycle was invoked with, before trusting it
      // as the foundation every later stage (Timeframe, Indicators, Structure, ...) builds on.
      const SFTSMarketDataSnapshot market_data_snapshot=m_market_data.Snapshot();

      if(!market_data_snapshot.valid ||
         market_data_snapshot.last_closed_bar_time!=closed_bar_time)
        {
         local_error=StringFormat(
            "Market Data's refreshed closed-bar time (%s) does not match the cycle's canonical closed-bar time (%s).",
            TimeToString(market_data_snapshot.last_closed_bar_time,TIME_DATE|TIME_SECONDS),
            TimeToString(closed_bar_time,TIME_DATE|TIME_SECONDS));
         return(Fail("MarketDataSynchronization",local_error,started,result,error_message));
        }

      if(!CompletePipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_MARKET_DATA,
            result.cycle_fingerprint,
            "Market Data refreshed.",
            result.pipeline_audit,
            local_error))
         return(Fail("MarketDataCommit",local_error,started,result,error_message));

      if(!StartPipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_TIMEFRAME,
            result.pipeline_audit,
            local_error))
         return(Fail("TimeframeStart",local_error,started,result,error_message));

      if(!m_timeframes.RefreshFromMarketState(local_error))
         return(Fail("Timeframe",local_error,started,result,error_message));

      result.timeframes_refreshed=true;

      if(!CompletePipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_TIMEFRAME,
            result.pipeline_audit.stages[
               (int)FTS_MARKET_ANALYSIS_STAGE_MARKET_DATA].
               output_fingerprint,
            "Timeframe caches refreshed.",
            result.pipeline_audit,
            local_error))
         return(Fail("TimeframeCommit",local_error,started,result,error_message));

      if(!StartPipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_INDICATORS,
            result.pipeline_audit,
            local_error))
         return(Fail("IndicatorStart",local_error,started,result,error_message));

      if(!m_indicators.RefreshFromMarketState(local_error))
         return(Fail("Indicator",local_error,started,result,error_message));

      result.indicators_refreshed=true;

      if(!CompletePipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_INDICATORS,
            result.pipeline_audit.stages[
               (int)FTS_MARKET_ANALYSIS_STAGE_TIMEFRAME].
               output_fingerprint,
            "Indicators refreshed.",
            result.pipeline_audit,
            local_error))
         return(Fail("IndicatorCommit",local_error,started,result,error_message));

      if(!StartPipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_MARKET_STRUCTURE,
            result.pipeline_audit,
            local_error))
         return(Fail("StructureStart",local_error,started,result,error_message));

      const ulong structure_snapshot_generation=
         result.cycle_id;

      if(!m_structure.BindClosedBarCycle(
            result.cycle_id,
            structure_snapshot_generation,
            local_error))
        {
         return(
            Fail(
               "MarketStructureBind",
               local_error,
               started,
               result,
               error_message));
        }

      if(!m_structure.Refresh(local_error))
        {
         m_structure.RejectPendingStructureEvents(
            result.cycle_id);

         return(
            Fail(
               "MarketStructure",
               local_error,
               started,
               result,
               error_message));
        }

      int committed_structure_event_count=0;
      ulong latest_structure_event_id=0;
      string latest_structure_fingerprint="";

      if(!m_structure.CommitPendingStructureEvents(
            result.cycle_id,
            structure_snapshot_generation,
            FTSIntegrationSafeCurrentTime(),
            committed_structure_event_count,
            latest_structure_event_id,
            latest_structure_fingerprint,
            local_error))
        {
         m_structure.RejectPendingStructureEvents(
            result.cycle_id);

         return(
            Fail(
               "MarketStructureCommit",
               local_error,
               started,
               result,
               error_message));
        }

      result.structure_refreshed=true;
      result.primary_trend=m_structure.Trend();

      PrintFormat(
         "[Failure_To_Success] Market Structure closed-bar cycle committed | "
         "cycle=%I64u | generation=%I64u | events=%d | "
         "latest_event=%I64u | fingerprint=%s",
         result.cycle_id,
         structure_snapshot_generation,
         committed_structure_event_count,
         latest_structure_event_id,
         latest_structure_fingerprint);

      if(!CompletePipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_MARKET_STRUCTURE,
            result.pipeline_audit.stages[
               (int)FTS_MARKET_ANALYSIS_STAGE_INDICATORS].
               output_fingerprint,
            "Market Structure refreshed.",
            result.pipeline_audit,
            local_error))
         return(Fail("StructureCommit",local_error,started,result,error_message));

      if(!StartPipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_LIQUIDITY,
            result.pipeline_audit,
            local_error))
         return(Fail("LiquidityStart",local_error,started,result,error_message));

      const ulong liquidity_snapshot_generation=
         result.cycle_id;

      if(!m_liquidity.BindClosedBarCycle(
            result.cycle_id,
            liquidity_snapshot_generation,
            closed_bar_time,
            local_error))
        {
         return(
            Fail(
               "LiquidityBind",
               local_error,
               started,
               result,
               error_message));
        }

      if(!m_liquidity.Refresh(local_error))
        {
         m_liquidity.RejectPendingLiquidityEvents(
            result.cycle_id);

         return(
            Fail(
               "Liquidity",
               local_error,
               started,
               result,
               error_message));
        }

      SFTSCommittedLiquiditySnapshot committed_liquidity_snapshot;
      committed_liquidity_snapshot.Reset();

      if(!m_liquidity.CommitPendingLiquidityEvents(
            result.cycle_id,
            liquidity_snapshot_generation,
            FTSIntegrationSafeCurrentTime(),
            committed_liquidity_snapshot,
            local_error))
        {
         m_liquidity.RejectPendingLiquidityEvents(
            result.cycle_id);

         return(
            Fail(
               "LiquidityCommit",
               local_error,
               started,
               result,
               error_message));
        }

      result.liquidity_refreshed=true;

      PrintFormat(
         "[Failure_To_Success] Liquidity closed-bar cycle committed | "
         "cycle=%I64u | generation=%I64u | active_pools=%d | "
         "events=%d | invalidations=%d | latest_event=%I64u | "
         "fingerprint=%s",
         result.cycle_id,
         liquidity_snapshot_generation,
         committed_liquidity_snapshot.active_pool_count,
         committed_liquidity_snapshot.committed_event_count,
         committed_liquidity_snapshot.invalidation_event_count,
         committed_liquidity_snapshot.latest_event_id,
         committed_liquidity_snapshot.latest_event_fingerprint);

      const string liquidity_output_fingerprint=
         StringLen(
            committed_liquidity_snapshot.latest_event_fingerprint)>0 ?
         committed_liquidity_snapshot.latest_event_fingerprint :
         result.pipeline_audit.stages[
            (int)FTS_MARKET_ANALYSIS_STAGE_MARKET_STRUCTURE].
            output_fingerprint;

      if(!CompletePipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_LIQUIDITY,
            liquidity_output_fingerprint,
            "Liquidity refreshed and committed.",
            result.pipeline_audit,
            local_error))
        {
         return(
            Fail(
               "LiquidityPipelineCommit",
               local_error,
               started,
               result,
               error_message));
        }

      if(!StartPipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_ORDER_BLOCKS,
            result.pipeline_audit,
            local_error))
         return(Fail("OrderBlockStart",local_error,started,result,error_message));

      const ulong order_block_snapshot_generation=
         result.cycle_id;

      const string committed_structure_fingerprint=
         result.pipeline_audit.stages[
            (int)FTS_MARKET_ANALYSIS_STAGE_MARKET_STRUCTURE].
            output_fingerprint;

      const string committed_liquidity_fingerprint=
         result.pipeline_audit.stages[
            (int)FTS_MARKET_ANALYSIS_STAGE_LIQUIDITY].
            output_fingerprint;

      // A closed bar may legitimately create no BOS/CHoCH event. In that
      // case the Integration cycle itself is the immutable Structure
      // snapshot identity, while the committed pipeline fingerprint proves
      // the exact upstream snapshot consumed by Order Blocks.
      const ulong committed_structure_provenance_id=
         latest_structure_event_id>0 ?
            latest_structure_event_id :
            result.cycle_id;

      if(StringLen(committed_structure_fingerprint)==0)
        {
         local_error=
            "Committed Market Structure provenance fingerprint is empty.";

         return(
            Fail(
               "OrderBlockProvenance",
               local_error,
               started,
               result,
               error_message));
        }

      if(StringLen(committed_liquidity_fingerprint)==0)
        {
         local_error=
            "Committed Liquidity provenance fingerprint is empty.";

         return(
            Fail(
               "OrderBlockProvenance",
               local_error,
               started,
               result,
               error_message));
        }

      if(!m_order_blocks.BindClosedBarCycle(
            result.cycle_id,
            order_block_snapshot_generation,
            closed_bar_time,
            committed_structure_provenance_id,
            committed_structure_fingerprint,
            committed_liquidity_snapshot.latest_event_id,
            committed_liquidity_fingerprint,
            local_error))
        {
         return(
            Fail(
               "OrderBlockBind",
               local_error,
               started,
               result,
               error_message));
        }

      if(!m_order_blocks.Refresh(local_error))
        {
         m_order_blocks.RejectPendingOrderBlockEvents(
            result.cycle_id);

         return(
            Fail(
               "OrderBlock",
               local_error,
               started,
               result,
               error_message));
        }

      SFTSCommittedOrderBlockSnapshot committed_order_block_snapshot;
      committed_order_block_snapshot.Reset();

      if(!m_order_blocks.CommitPendingOrderBlockEvents(
            result.cycle_id,
            order_block_snapshot_generation,
            FTSIntegrationSafeCurrentTime(),
            committed_order_block_snapshot,
            local_error))
        {
         m_order_blocks.RejectPendingOrderBlockEvents(
            result.cycle_id);

         return(
            Fail(
               "OrderBlockCommit",
               local_error,
               started,
               result,
               error_message));
        }

      result.order_blocks_refreshed=true;

      PrintFormat(
         "[Failure_To_Success] Order Block closed-bar cycle committed | "
         "cycle=%I64u | generation=%I64u | active=%d | bullish=%d | "
         "bearish=%d | mitigated=%d | invalidated=%d | consumed=%d | "
         "events=%d | latest_event=%I64u | fingerprint=%s | "
         "structure_provenance=%I64u | liquidity_provenance=%I64u",
         result.cycle_id,
         order_block_snapshot_generation,
         committed_order_block_snapshot.active_count,
         committed_order_block_snapshot.bullish_count,
         committed_order_block_snapshot.bearish_count,
         committed_order_block_snapshot.mitigated_count,
         committed_order_block_snapshot.invalidated_count,
         committed_order_block_snapshot.consumed_count,
         committed_order_block_snapshot.event_count,
         committed_order_block_snapshot.latest_event_id,
         committed_order_block_snapshot.latest_event_fingerprint,
         committed_structure_provenance_id,
         committed_liquidity_snapshot.latest_event_id);

      const string order_block_output_fingerprint=
         StringLen(
            committed_order_block_snapshot.latest_event_fingerprint)>0 ?
         committed_order_block_snapshot.latest_event_fingerprint :
         committed_liquidity_fingerprint;

      if(!CompletePipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_ORDER_BLOCKS,
            order_block_output_fingerprint,
            "Order Blocks refreshed and committed.",
            result.pipeline_audit,
            local_error))
        {
         return(
            Fail(
               "OrderBlockPipelineCommit",
               local_error,
               started,
               result,
               error_message));
        }

      // Phase 27.6.1 / Correction Pass #3:
      // bind the exact committed Structure and Liquidity authority before
      // FVG is permitted to mutate, audit, or publish analytical state.
      const ulong fvg_snapshot_generation=
         result.cycle_id;

      // A closed-bar cycle may legitimately produce no new Liquidity event.
      // In that case the immutable integration-cycle identity represents the
      // committed Liquidity snapshot, while the pipeline fingerprint proves
      // the exact committed upstream state consumed by FVG.
      const ulong committed_liquidity_provenance_id=
         committed_liquidity_snapshot.latest_event_id>0 ?
            committed_liquidity_snapshot.latest_event_id :
            result.cycle_id;

      if(!m_fair_value_gap_engine.BindClosedBarCycle(
            result.cycle_id,
            fvg_snapshot_generation,
            closed_bar_time,
            committed_structure_provenance_id,
            committed_structure_fingerprint,
            committed_liquidity_provenance_id,
            committed_liquidity_fingerprint,
            local_error))
        {
         return(Fail(
            "FairValueGapBind",
            local_error,
            started,
            result,
            error_message));
        }

      // The first authoritative runtime cycle reconstructs historical FVG
      // state under committed provenance. Later cycles perform incremental
      // confirmed-bar refreshes. This preserves historical warm-up without
      // fabricating startup provenance.
      if(!m_fair_value_gap_engine.HasPublishedSnapshot())
        {
         if(!m_fair_value_gap_engine.WarmUp(local_error))
           {
            return(Fail(
               "FairValueGapWarmUp",
               local_error,
               started,
               result,
               error_message));
           }
        }
      else
        {
         if(!m_fair_value_gap_engine.Refresh(local_error))
           {
            return(Fail(
               "FairValueGapRefresh",
               local_error,
               started,
               result,
               error_message));
           }
        }

      SFTSFairValueGapSnapshot committed_fvg_snapshot;
      committed_fvg_snapshot.Reset();

      if(!m_fair_value_gap_engine.GetSnapshot(
            committed_fvg_snapshot,
            local_error))
        {
         return(Fail(
            "FairValueGapSnapshot",
            local_error,
            started,
            result,
            error_message));
        }

      string committed_fvg_validation_error="";
      if(!committed_fvg_snapshot.Validate(
            committed_fvg_validation_error))
        {
         return(Fail(
            "FairValueGapSnapshotValidation",
            committed_fvg_validation_error,
            started,
            result,
            error_message));
        }

      if(committed_fvg_snapshot.symbol!=m_symbol ||
         committed_fvg_snapshot.timeframe!=m_primary_timeframe ||
         committed_fvg_snapshot.closed_bar_time!=closed_bar_time)
        {
         return(Fail(
            "FairValueGapSnapshotCurrency",
            "FVG snapshot symbol, timeframe, or closed-bar time is stale.",
            started,
            result,
            error_message));
        }

      // Phase 27.6.3A: publish a bounded, deterministic FVG runtime
      // qualification trace before Confirmation consumes the snapshot.
      PrintFormat(
         "[Failure_To_Success] Fair Value Gap closed-bar cycle committed | "
         "cycle=%I64u | snapshot=%I64u | generation=%I64u | total=%d | "
         "active=%d | bullish_active=%d | bearish_active=%d | "
         "partial=%d | filled=%d | invalidated=%d | expired=%d | "
         "latest_fvg=%I64u | latest_fingerprint=%s | fingerprint=%s",
         result.cycle_id,
         committed_fvg_snapshot.snapshot_id,
         committed_fvg_snapshot.snapshot_generation,
         committed_fvg_snapshot.total_count,
         committed_fvg_snapshot.active_count,
         committed_fvg_snapshot.bullish_active_count,
         committed_fvg_snapshot.bearish_active_count,
         committed_fvg_snapshot.partially_filled_count,
         committed_fvg_snapshot.filled_count,
         committed_fvg_snapshot.invalidated_count,
         committed_fvg_snapshot.expired_count,
         committed_fvg_snapshot.latest_fvg_id,
         committed_fvg_snapshot.latest_fingerprint,
         committed_fvg_snapshot.snapshot_fingerprint);

      SFTSFairValueGap selected_fvg;
      selected_fvg.Reset();
      bool selected_fvg_available=false;

      const int fvg_zone_count=m_fair_value_gap_engine.ZoneCount();
      for(int fvg_index=0;fvg_index<fvg_zone_count;fvg_index++)
        {
         SFTSFairValueGap inspected_fvg;
         inspected_fvg.Reset();
         string fvg_zone_error="";

         if(!m_fair_value_gap_engine.GetZone(
               fvg_index,
               inspected_fvg,
               fvg_zone_error))
           {
            PrintFormat(
               "[Failure_To_Success] FVG Runtime Qualification | "
               "cycle=%I64u | index=%d | result=READ_FAILED | error=%s",
               result.cycle_id,
               fvg_index,
               fvg_zone_error);
            continue;
           }

         // Keep the Experts log bounded: emit only the newest 32 zones,
         // while still scanning every zone for deterministic selection.
         if(fvg_index>=MathMax(0,fvg_zone_count-32))
           {
            PrintFormat(
               "[Failure_To_Success] FVG Runtime Qualification | "
               "cycle=%I64u | index=%d | id=%I64u | direction=%s | state=%s | "
               "active=%s | actionable=%s | terminal=%s | valid=%s | "
               "creation=%s | last_update=%s | low=%.10f | high=%.10f | "
               "remaining_low=%.10f | remaining_high=%.10f | fill=%.4f | "
               "age_bars=%d | fingerprint=%s | terminal_reason=%s",
               result.cycle_id,
               fvg_index,
               inspected_fvg.fvg_id,
               FTSFVGDirectionToString(inspected_fvg.direction),
               FTSFVGStateToString(inspected_fvg.state),
               inspected_fvg.active ? "true" : "false",
               inspected_fvg.IsActionable() ? "true" : "false",
               inspected_fvg.IsTerminal() ? "true" : "false",
               inspected_fvg.valid ? "true" : "false",
               TimeToString(inspected_fvg.creation_time,TIME_DATE|TIME_MINUTES),
               TimeToString(inspected_fvg.last_update_time,TIME_DATE|TIME_MINUTES),
               inspected_fvg.zone_low,
               inspected_fvg.zone_high,
               inspected_fvg.remaining_low,
               inspected_fvg.remaining_high,
               inspected_fvg.fill_percent,
               inspected_fvg.age_bars,
               inspected_fvg.fingerprint,
               inspected_fvg.terminal_reason);
           }

         // Deterministic selection policy for this qualification pass:
         // select the newest actionable FVG by monotonically increasing ID.
         if(inspected_fvg.IsActionable() &&
            (!selected_fvg_available ||
             inspected_fvg.fvg_id>selected_fvg.fvg_id))
           {
            selected_fvg=inspected_fvg;
            selected_fvg_available=true;
           }
        }

      if(committed_fvg_snapshot.active_count>0 &&
         !selected_fvg_available)
        {
         return(Fail(
            "FairValueGapRuntimeQualification",
            "FVG snapshot reports active zones, but no actionable zone can be selected.",
            started,
            result,
            error_message));
        }

      if(selected_fvg_available)
        {
         PrintFormat(
            "[Failure_To_Success] FVG Runtime Qualification | "
            "cycle=%I64u | result=SELECTED | id=%I64u | direction=%s | "
            "state=%s | active=%s | partially_filled=%s | invalidated=%s | "
            "fingerprint=%s",
            result.cycle_id,
            selected_fvg.fvg_id,
            FTSFVGDirectionToString(selected_fvg.direction),
            FTSFVGStateToString(selected_fvg.state),
            selected_fvg.active ? "true" : "false",
            selected_fvg.partially_filled ? "true" : "false",
            selected_fvg.invalidated ? "true" : "false",
            selected_fvg.fingerprint);
        }
      else
        {
         PrintFormat(
            "[Failure_To_Success] FVG Runtime Qualification | "
            "cycle=%I64u | result=NO_ACTIONABLE_FVG | total=%d | active=%d",
            result.cycle_id,
            committed_fvg_snapshot.total_count,
            committed_fvg_snapshot.active_count);
        }

      // Phase 06 (core-foundation-contracts): Market Context dealing range,
      // sourced from Market Structure's committed swing-level protected
      // high/low — confirmed structural anchors, not arbitrary chart
      // extremes. Market Context is supplementary premium/discount
      // evidence, not a mandatory gate: a failure here is logged but does
      // not veto the cycle, matching the tolerance already applied to
      // Previous-Period-Levels in TimeframeEngine.
      if(m_market_context!=NULL)
        {
         string context_error="";

         if(!m_market_context.BindClosedBarCycle(
               result.cycle_id,
               result.cycle_id,
               closed_bar_time,
               context_error))
           {
            PrintFormat(
               "[Failure_To_Success] Market Context bind-cycle skipped | "
               "cycle=%I64u | reason=%s",
               result.cycle_id,
               context_error);
           }
         else
           {
            SFTSProtectedPivot swing_high_pivot;
            swing_high_pivot.Reset();
            SFTSProtectedPivot swing_low_pivot;
            swing_low_pivot.Reset();

            string high_error="",low_error="";
            const bool has_swing_high=
               m_structure.GetProtectedHigh(
                  FTS_PIVOT_OWNER_SWING,swing_high_pivot,high_error);
            const bool has_swing_low=
               m_structure.GetProtectedLow(
                  FTS_PIVOT_OWNER_SWING,swing_low_pivot,low_error);

            if(has_swing_high && has_swing_low &&
               swing_high_pivot.point.price>swing_low_pivot.point.price)
              {
               const ENUM_FTS_DEALING_RANGE_DIRECTION range_direction=
                  result.primary_trend==FTS_TREND_BULLISH ?
                     FTS_DEALING_RANGE_BULLISH :
                  result.primary_trend==FTS_TREND_BEARISH ?
                     FTS_DEALING_RANGE_BEARISH :
                     FTS_DEALING_RANGE_NEUTRAL;

               if(!m_market_context.BindCommittedDealingRange(
                     swing_low_pivot.point.time,
                     swing_high_pivot.point.time,
                     swing_low_pivot.point.price,
                     swing_high_pivot.point.price,
                     range_direction,
                     committed_structure_provenance_id,
                     committed_structure_fingerprint,
                     closed_bar_time,
                     context_error))
                 {
                  PrintFormat(
                     "[Failure_To_Success] Market Context dealing-range bind failed | "
                     "cycle=%I64u | reason=%s",
                     result.cycle_id,
                     context_error);
                 }
              }

            const double context_reference_price=
               SymbolInfoDouble(m_symbol,SYMBOL_BID);

            if(context_reference_price>0.0 &&
               !m_market_context.Refresh(
                  context_reference_price,
                  closed_bar_time,
                  context_error))
              {
               PrintFormat(
                  "[Failure_To_Success] Market Context refresh failed | "
                  "cycle=%I64u | reason=%s",
                  result.cycle_id,
                  context_error);
              }
           }
        }

      if(!StartPipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_CONFIRMATION_INPUTS,
            result.pipeline_audit,
            local_error))
         return(Fail("ConfirmationInputsStart",local_error,started,result,error_message));

      ENUM_FTS_MARKET_TREND trends[];
      datetime evidence_times[];

      if(!BuildAlignmentInputs(
            closed_bar_time,
            trends,
            evidence_times,
            local_error))
        {
         ArrayFree(trends);
         ArrayFree(evidence_times);

         return(
            Fail(
               "ConfirmationInputs",
               local_error,
               started,
               result,
               error_message));
        }

      if(!CompletePipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_CONFIRMATION_INPUTS,
            result.pipeline_audit.stages[
               (int)FTS_MARKET_ANALYSIS_STAGE_ORDER_BLOCKS].
               output_fingerprint,
            "Closed-bar Confirmation inputs synchronized.",
            result.pipeline_audit,
            local_error))
        {
         ArrayFree(trends);
         ArrayFree(evidence_times);

         return(
            Fail(
               "ConfirmationInputsCommit",
               local_error,
               started,
               result,
               error_message));
        }

      if(!StartPipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_CONFIRMATION,
            result.pipeline_audit,
            local_error))
        {
         ArrayFree(trends);
         ArrayFree(evidence_times);

         return(
            Fail(
               "ConfirmationStart",
               local_error,
               started,
               result,
               error_message));
        }

      // Build, publish, and bind the immutable Part 6G context before
      // Confirmation evaluation. Optional context domains remain explicitly
      // unavailable until their authoritative committed snapshots are wired.
      SFTSConfirmationContextEvidence confirmation_context;
      confirmation_context.Reset();
      confirmation_context.analysis_cycle_id=result.cycle_id;
      confirmation_context.snapshot_generation=result.cycle_id;
      confirmation_context.closed_bar_time=closed_bar_time;
      confirmation_context.evidence_time=closed_bar_time;
      confirmation_context.symbol=m_symbol;
      confirmation_context.timeframe=m_primary_timeframe;
      confirmation_context.fvg_snapshot_id=
         committed_fvg_snapshot.snapshot_id;
      confirmation_context.fvg_snapshot_generation=
         committed_fvg_snapshot.snapshot_generation;
      confirmation_context.fvg_snapshot_fingerprint=
         committed_fvg_snapshot.snapshot_fingerprint;
      confirmation_context.fvg_generated_time=
         committed_fvg_snapshot.generated_time;
      confirmation_context.fvg_snapshot_committed=
         committed_fvg_snapshot.committed;
      confirmation_context.fvg_snapshot_current=
         committed_fvg_snapshot.current;
      confirmation_context.fvg_snapshot_valid=
         committed_fvg_snapshot.valid;
      confirmation_context.bullish_fvg_count=
         committed_fvg_snapshot.bullish_active_count;
      confirmation_context.bearish_fvg_count=
         committed_fvg_snapshot.bearish_active_count;
      confirmation_context.active_fvg_count=
         committed_fvg_snapshot.active_count;

      if(selected_fvg_available)
        {
         confirmation_context.selected_fvg_id=selected_fvg.fvg_id;
         confirmation_context.selected_fvg_fingerprint=
            selected_fvg.fingerprint;
         confirmation_context.selected_fvg_direction=
            selected_fvg.direction;
         confirmation_context.selected_fvg_state=
            selected_fvg.state;
         confirmation_context.selected_fvg_active=
            selected_fvg.active && selected_fvg.IsActionable();
         confirmation_context.selected_fvg_partially_filled=
            selected_fvg.partially_filled;
         confirmation_context.selected_fvg_invalidated=
            selected_fvg.invalidated || selected_fvg.IsTerminal();
        }

      confirmation_context.context_fingerprint=
         StringFormat(
            "CTX6G|%I64u|%I64d|%s|%d|%s|%s|%s|%s",
            result.cycle_id,
            (long)closed_bar_time,
            m_symbol,
            (int)m_primary_timeframe,
            committed_structure_fingerprint,
            committed_liquidity_fingerprint,
            order_block_output_fingerprint,
            committed_fvg_snapshot.snapshot_fingerprint);
      confirmation_context.committed=true;
      confirmation_context.current=true;
      confirmation_context.valid=true;
      confirmation_context.summary=
         "Committed Part 6G context built from synchronized closed-bar upstream snapshots.";

      string context_validation_error="";
      if(!confirmation_context.Validate(context_validation_error))
        {
         ArrayFree(trends);
         ArrayFree(evidence_times);

         return(
            Fail(
               "ConfirmationContextValidation",
               context_validation_error,
               started,
               result,
               error_message));
        }

      if(m_event_bus==NULL || !m_event_bus.IsInitialized())
        {
         ArrayFree(trends);
         ArrayFree(evidence_times);

         return(
            Fail(
               "ConfirmationContextPublication",
               "Event Bus is unavailable for committed Part 6G context publication.",
               started,
               result,
               error_message));
        }

      SFTSEvent context_event;
      context_event.Reset();
      context_event.source="SystemIntegration.MarketAnalysis";
      context_event.symbol=m_symbol;
      context_event.timeframe=m_primary_timeframe;
      context_event.timestamp=FTSIntegrationSafeCurrentTime();
      context_event.integer_value_1=(long)result.cycle_id;
      context_event.datetime_value_1=closed_bar_time;
      context_event.bool_value_1=true;

      bool duplicate_context_publication=false;
      if(!m_event_bus.PublishCommittedContextEvent(
            confirmation_context.context_fingerprint,
            FTS_EVENT_CONTEXT_RANGE_COMMITTED,
            context_event,
            duplicate_context_publication,
            local_error))
        {
         ArrayFree(trends);
         ArrayFree(evidence_times);

         return(
            Fail(
               "ConfirmationContextPublication",
               local_error,
               started,
               result,
               error_message));
        }

      if(!m_confirmation.BindCommittedContext(
            confirmation_context,
            local_error))
        {
         ArrayFree(trends);
         ArrayFree(evidence_times);

         return(
            Fail(
               "ConfirmationContextBinding",
               local_error,
               started,
               result,
               error_message));
        }

      PrintFormat(
         "[Failure_To_Success] Part 6G Confirmation context committed and bound | "
         "cycle=%I64u | bar=%s | fingerprint=%s | duplicate=%s",
         result.cycle_id,
         TimeToString(closed_bar_time,TIME_DATE|TIME_MINUTES|TIME_SECONDS),
         confirmation_context.context_fingerprint,
         duplicate_context_publication ? "true" : "false");

      // Part 6H-D: construct one immutable upstream commit and issue exactly
      // one Confirmation permit before evaluation. Reservation and terminal
      // consumption are owned atomically by ConfirmationEngine::EvaluateScheduled().
      SFTSConfirmationUpstreamCommit confirmation_upstream;
      confirmation_upstream.Reset();

      confirmation_upstream.cycle.analysis_cycle_id=result.cycle_id;
      confirmation_upstream.cycle.snapshot_generation=
         confirmation_context.snapshot_generation;
      confirmation_upstream.cycle.symbol=m_symbol;
      confirmation_upstream.cycle.timeframe=m_primary_timeframe;
      confirmation_upstream.cycle.closed_bar_time=closed_bar_time;
      confirmation_upstream.cycle.closed_bar_confirmed=true;
      confirmation_upstream.cycle.immutable=true;
      confirmation_upstream.cycle.valid=true;
      confirmation_upstream.cycle.fingerprint=
         FTSBuildSchedulingCycleFingerprint(
            confirmation_upstream.cycle.analysis_cycle_id,
            confirmation_upstream.cycle.snapshot_generation,
            confirmation_upstream.cycle.symbol,
            confirmation_upstream.cycle.timeframe,
            confirmation_upstream.cycle.closed_bar_time);

      confirmation_upstream.market_data_committed=true;
      confirmation_upstream.timeframe_committed=true;
      confirmation_upstream.indicators_committed=true;
      confirmation_upstream.structure_committed=true;
      confirmation_upstream.liquidity_committed=true;
      confirmation_upstream.order_blocks_committed=true;
      confirmation_upstream.context_committed=true;
      confirmation_upstream.upstream_commit_fingerprint=
         result.pipeline_audit.stages[
            (int)FTS_MARKET_ANALYSIS_STAGE_CONFIRMATION_INPUTS].
            output_fingerprint;
      confirmation_upstream.context_fingerprint=
         confirmation_context.context_fingerprint;
      confirmation_upstream.order_block_fingerprint=
         result.pipeline_audit.stages[
            (int)FTS_MARKET_ANALYSIS_STAGE_ORDER_BLOCKS].
            output_fingerprint;
      confirmation_upstream.fvg_snapshot_fingerprint=
         committed_fvg_snapshot.snapshot_fingerprint;
      confirmation_upstream.valid=true;

      string upstream_validation_error="";
      if(!confirmation_upstream.Validate(
            true,
            true,
            upstream_validation_error))
        {
         m_confirmation.ClearCommittedContext();
         ArrayFree(trends);
         ArrayFree(evidence_times);

         return(
            Fail(
               "ConfirmationSchedulingUpstream",
               "Confirmation scheduling rejected invalid upstream provenance: "+
               upstream_validation_error,
               started,
               result,
               error_message));
        }

      const datetime confirmation_issue_time=
         MathMax(
            FTSIntegrationSafeCurrentTime(),
            closed_bar_time);

      SFTSSchedulingResult issue_result;
      issue_result.Reset();
      result.confirmation_schedule_permit.Reset();

      if(!m_scheduler.IssueConfirmationPermit(
            confirmation_upstream,
            confirmation_issue_time,
            result.confirmation_schedule_permit,
            issue_result,
            local_error) ||
         !issue_result.valid ||
         !issue_result.successful ||
         issue_result.decision!=FTS_SCHEDULE_DECISION_PERMIT_ISSUED ||
         result.confirmation_schedule_permit.state!=FTS_SCHEDULE_PERMIT_ISSUED)
        {
         m_confirmation.ClearCommittedContext();
         ArrayFree(trends);
         ArrayFree(evidence_times);

         const string issue_message=
            StringLen(local_error)>0 ?
            local_error :
            (StringLen(issue_result.message)>0 ?
             issue_result.message :
             "Confirmation permit issuance failed without diagnostic detail.");

         return(
            Fail(
               "ConfirmationPermitIssue",
               issue_message,
               started,
               result,
               error_message));
        }

      const int timeframe_input_count=ArraySize(trends);
      SFTSConfirmationTimeframeInput timeframe_inputs[];

      if(ArrayResize(timeframe_inputs,timeframe_input_count)!=timeframe_input_count)
        {
         m_confirmation.ClearCommittedContext();
         ArrayFree(trends);
         ArrayFree(evidence_times);

         return(
            Fail(
               "ConfirmationInputAllocation",
               "Unable to allocate scheduled Confirmation timeframe inputs.",
               started,
               result,
               error_message));
        }

      SFTSConfirmationEngineConfig confirmation_cfg=
         m_confirmation.Configuration();

      for(int input_index=0;
          input_index<timeframe_input_count;
          input_index++)
        {
         timeframe_inputs[input_index].Reset();
         timeframe_inputs[input_index].symbol=m_symbol;
         timeframe_inputs[input_index].timeframe=
            FTSResolveTimeframe(
               confirmation_cfg.alignment_timeframes[input_index]);
         timeframe_inputs[input_index].trend=trends[input_index];
         timeframe_inputs[input_index].evidence_time=
            evidence_times[input_index];
         timeframe_inputs[input_index].available=
            trends[input_index]!=FTS_TREND_UNKNOWN &&
            evidence_times[input_index]>0;
         timeframe_inputs[input_index].valid=true;
        }

      const datetime confirmation_reservation_time=
         confirmation_issue_time;
      const datetime confirmation_consumption_time=
         confirmation_reservation_time;

      result.confirmation_schedule_audit.Reset();

      if(!m_confirmation.EvaluateScheduled(
            result.confirmation_schedule_permit,
            confirmation_reservation_time,
            confirmation_consumption_time,
            timeframe_inputs,
            timeframe_input_count,
            result.confirmation,
            result.confirmation_schedule_audit,
            local_error))
        {
         m_confirmation.ClearCommittedContext();
         ArrayFree(timeframe_inputs);
         ArrayFree(trends);
         ArrayFree(evidence_times);

         const string evaluation_message=
            StringLen(local_error)>0 ?
            local_error :
            (StringLen(result.confirmation_schedule_audit.error_message)>0 ?
             result.confirmation_schedule_audit.error_message :
             "Confirmation scheduled evaluation failed without diagnostic detail.");

         return(
            Fail(
               "Confirmation",
               evaluation_message,
               started,
               result,
               error_message));
        }

      string schedule_audit_error="";
      if(!result.confirmation_schedule_audit.Validate(
            schedule_audit_error))
        {
         ArrayFree(timeframe_inputs);
         ArrayFree(trends);
         ArrayFree(evidence_times);

         return(
            Fail(
               "ConfirmationScheduleAudit",
               schedule_audit_error,
               started,
               result,
               error_message));
        }

      ArrayFree(timeframe_inputs);
      ArrayFree(trends);
      ArrayFree(evidence_times);

      result.confirmation_evaluated=true;

      // Gate-12 fix: EvaluateScheduled() consumes the confirmation permit but takes it as
      // const&, so result.confirmation_schedule_permit keeps its ISSUED state while the true
      // terminal state lives in the schedule audit (final_permit_state, set to CONSUMED by
      // ConsumeConfirmationPermit). Propagate the audited final state onto the permit snapshot
      // so it reflects reality -- symmetric with the entry permit, whose snapshot IS advanced
      // to CONSUMED. Without this the downstream execution permit-provenance check
      // (Integration ~:21873, requires confirmation permit == CONSUMED) sees ISSUED and blocks
      // every Risk-approved trade from reaching OrderSend.
      result.confirmation_schedule_permit.state=
         result.confirmation_schedule_audit.final_permit_state;

      if(!CompletePipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_CONFIRMATION,
            result.pipeline_audit.stages[
               (int)FTS_MARKET_ANALYSIS_STAGE_CONFIRMATION_INPUTS].
               output_fingerprint,
            "Confirmation evaluated from synchronized closed-bar inputs.",
            result.pipeline_audit,
            local_error))
         return(Fail("ConfirmationCommit",local_error,started,result,error_message));

      if(!StartPipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_COMMIT,
            result.pipeline_audit,
            local_error))
         return(Fail("PipelineCommitStart",local_error,started,result,error_message));

      if(!CompletePipelineStage(
            FTS_MARKET_ANALYSIS_STAGE_COMMIT,
            result.pipeline_audit.stages[
               (int)FTS_MARKET_ANALYSIS_STAGE_CONFIRMATION].
               output_fingerprint,
            "Complete market-analysis cycle committed.",
            result.pipeline_audit,
            local_error))
         return(Fail("PipelineCommit",local_error,started,result,error_message));

      if(!FinalizePipelineAudit(
            result.pipeline_audit,
            local_error))
         return(Fail("PipelineAudit",local_error,started,result,error_message));

      result.upstream_analysis_committed=
         result.pipeline_audit.committed;

      result.commit_fingerprint=
         result.pipeline_audit.commit_fingerprint;

      result.processed_time=FTSIntegrationSafeCurrentTime();
      result.elapsed_microseconds=Elapsed(started);
      result.successful=
         result.upstream_analysis_committed;
      result.valid=true;

      m_last_processed_closed_bar_time=
         closed_bar_time;

      m_last_error="";
      m_latest_pipeline_audit=
         result.pipeline_audit;
      m_latest_result=result;

      PrintFormat(
         "[Failure_To_Success] Closed-bar analysis COMMITTED | "
         "cycle=%I64u | bar=%s | trend=%d | confirmation_id=%I64u | "
         "stages=%d | commit=%s | elapsed_us=%I64u",
         result.cycle_id,
         TimeToString(
            closed_bar_time,
            TIME_DATE|TIME_MINUTES|TIME_SECONDS),
         (int)result.primary_trend,
         result.confirmation.confirmation_id,
         result.pipeline_audit.completed_stage_count,
         result.commit_fingerprint,
         result.elapsed_microseconds);

      return(true);
     }

   bool IsConfigured(){ return(m_configured); }
   datetime LastProcessedClosedBarTime(){ return(m_last_processed_closed_bar_time); }
   SFTSMarketAnalysisCycleResult LatestResult(){ return(m_latest_result); }
   SFTSMarketAnalysisPipelineAudit LatestPipelineAudit(){ return(m_latest_pipeline_audit); }
   string LastError(){ return(m_last_error); }
  };


//+------------------------------------------------------------------+
//| Phase 26 - Part 6B Part 1                                        |
//| Entry runtime result and coordinator                              |
//+------------------------------------------------------------------+
struct SFTSEntryRuntimeResult
  {
   ulong              confirmation_id;
   ulong              candidate_id;
   datetime           processed_time;
   ulong              elapsed_microseconds;
   SFTSEntryCandidate candidate;
   bool               confirmation_actionable;
   bool               candidate_generated;
   bool               risk_eligible;
   bool               no_actionable_setup;
   bool               duplicate_suppressed;
   bool               successful;
   bool               valid;
   string             message;
   string             error_message;

   void Reset()
     {
      confirmation_id=0;
      candidate_id=0;
      processed_time=0;
      elapsed_microseconds=0;
      candidate.Reset();
      confirmation_actionable=false;
      candidate_generated=false;
      risk_eligible=false;
      no_actionable_setup=false;
      duplicate_suppressed=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

class CFTSEntryRuntimeCoordinator
  {
private:
   CFTSEntryEngine      *m_entry_engine;
   bool                  m_configured;
   ulong                 m_last_confirmation_id;
   SFTSEntryRuntimeResult m_latest_result;
   string                m_last_error;

   ulong Elapsed(const ulong started)
     {
      const ulong current=(ulong)GetMicrosecondCount();
      return(current>=started ? current-started : 0);
     }

   //+------------------------------------------------------------------+
   //| Return whether an Entry evaluation failure is a valid strategy  |
   //| no-action outcome rather than an engine/runtime failure.        |
   //+------------------------------------------------------------------+
   bool IsNormalEntryRejection(
      const string evaluation_error)
     {
      if(StringLen(evaluation_error)==0)
         return(false);

      return(
         StringFind(evaluation_error,"exceeds maximum")>=0 ||
         StringFind(evaluation_error,"below minimum")>=0 ||
         StringFind(evaluation_error,"outside permitted")>=0 ||
         StringFind(evaluation_error,"no valid entry")>=0 ||
         StringFind(evaluation_error,"No valid entry")>=0 ||
         StringFind(evaluation_error,"spread exceeds")>=0 ||
         StringFind(evaluation_error,"Spread exceeds")>=0 ||
         StringFind(evaluation_error,"insufficient displacement")>=0 ||
         StringFind(evaluation_error,"Insufficient displacement")>=0 ||
         StringFind(evaluation_error,"invalid order block")>=0 ||
         StringFind(evaluation_error,"Invalid Order Block")>=0);
     }

public:
   CFTSEntryRuntimeCoordinator()
     {
      m_entry_engine=NULL;
      m_configured=false;
      m_last_confirmation_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }

   bool Configure(CFTSEntryEngine *entry_engine,string &error_message)
     {
      error_message="";
      if(entry_engine==NULL)
        {
         error_message="Entry Runtime Coordinator received a null Entry Engine pointer.";
         return(false);
        }
      m_entry_engine=entry_engine;
      m_configured=true;
      m_last_confirmation_id=0;
      m_latest_result.Reset();
      m_last_error="";
      return(true);
     }

   bool ProcessConfirmation(SFTSConfirmationResult &confirmation,
                            SFTSEntryRuntimeResult &result,
                            string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong started=(ulong)GetMicrosecondCount();

      if(!m_configured || m_entry_engine==NULL)
        {
         error_message="Entry Runtime Coordinator is not configured.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(!m_entry_engine.IsInitialized() || !m_entry_engine.IsRunning())
        {
         error_message="Entry Engine must be initialized and running before evaluation.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.confirmation_id=confirmation.confirmation_id;
      result.confirmation_actionable=
         confirmation.valid &&
         confirmation.confirmation_valid &&
         confirmation.threshold_passed &&
         !confirmation.structural_veto &&
         (confirmation.buy_confirmed || confirmation.sell_confirmed);

      if(confirmation.confirmation_id>0 &&
         confirmation.confirmation_id==m_last_confirmation_id)
        {
         result.duplicate_suppressed=true;
         result.no_actionable_setup=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message="Duplicate Confirmation result suppressed.";
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      if(!result.confirmation_actionable)
        {
         result.no_actionable_setup=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message="Confirmation cycle completed without an actionable setup.";
         m_last_confirmation_id=confirmation.confirmation_id;
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      SFTSEntryCandidate candidate;
      candidate.Reset();
      string local_error="";

      if(!m_entry_engine.Evaluate(confirmation,candidate,local_error))
        {
         if(IsNormalEntryRejection(local_error))
           {
            result.candidate.Reset();
            result.candidate_id=0;
            result.candidate_generated=false;
            result.risk_eligible=false;
            result.no_actionable_setup=true;
            result.successful=true;
            result.valid=true;
            result.processed_time=FTSIntegrationSafeCurrentTime();
            result.elapsed_microseconds=Elapsed(started);
            result.message=
               "Entry evaluation completed without an actionable setup: "+
               local_error;
            result.error_message="";

            m_last_confirmation_id=confirmation.confirmation_id;
            m_last_error="";
            m_latest_result=result;
            return(true);
           }

         error_message="Entry Engine evaluation failed: "+local_error;
         result.error_message=error_message;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.candidate=candidate;
      result.candidate_id=candidate.candidate_id;
      result.candidate_generated=candidate.valid;
      result.risk_eligible=candidate.IsRiskEligible();
      result.no_actionable_setup=!result.risk_eligible;
      result.successful=true;
      result.valid=true;
      result.processed_time=FTSIntegrationSafeCurrentTime();
      result.elapsed_microseconds=Elapsed(started);
      result.message=result.risk_eligible ?
                     "Risk-eligible Entry Candidate generated." :
                     "Entry evaluation completed without a risk-eligible candidate.";

      m_last_confirmation_id=confirmation.confirmation_id;
      m_last_error="";
      m_latest_result=result;
      return(true);
     }

   bool IsConfigured(){ return(m_configured); }
   SFTSEntryRuntimeResult LatestResult(){ return(m_latest_result); }
   string LastError(){ return(m_last_error); }
  };

//+------------------------------------------------------------------+
//| Phase 27 - Part 3B.3C                                            |
//| Authoritative Risk-request runtime result.                        |
//+------------------------------------------------------------------+
struct SFTSRiskRuntimeResult
  {
   ulong                       candidate_id;
   ulong                       decision_id;
   datetime                    processed_time;
   ulong                       elapsed_microseconds;
   SFTSRiskEvaluationRequest   risk_request;
   SFTSRiskEngineDecision            decision;
   SFTSApprovedTradePlan       approved_plan;
   bool                        candidate_received;
   bool                        candidate_risk_eligible;
   bool                        risk_request_built;
   bool                        decision_generated;
   bool                        approved_plan_built;
   bool                        approved;
   bool                        rejected;
   bool                        vetoed;
   bool                        duplicate_suppressed;
   bool                        no_risk_evaluation_required;
   bool                        successful;
   bool                        valid;
   string                      message;
   string                      error_message;

   void Reset()
     {
      candidate_id=0;
      decision_id=0;
      processed_time=0;
      elapsed_microseconds=0;
      risk_request.Reset();
      decision.Reset();
      approved_plan.Reset();
      candidate_received=false;
      candidate_risk_eligible=false;
      risk_request_built=false;
      decision_generated=false;
      approved_plan_built=false;
      approved=false;
      rejected=false;
      vetoed=false;
      duplicate_suppressed=false;
      no_risk_evaluation_required=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Risk runtime coordinator.                                        |
//| The immutable request is the only production Risk admission.     |
//+------------------------------------------------------------------+
class CFTSRiskRuntimeCoordinator
  {
private:
   CFTSRiskManagementEngine              *m_risk_engine;
   CFTSEntryCandidateRiskAdapter          m_entry_risk_adapter;
   CFTSRiskDecisionApprovedPlanAdapter    m_risk_plan_adapter;
   bool                                   m_configured;
   ulong                                  m_last_candidate_id;
   SFTSRiskRuntimeResult                  m_latest_result;
   string                                 m_last_error;

   ulong Elapsed(const ulong started)
     {
      return(FTSIntegrationElapsedMicroseconds(started));
     }

   ENUM_FTS_RISK_REQUEST_DIRECTION ResolveDirection(SFTSEntryCandidate &candidate)
     {
      if(candidate.IsBuy())
         return(FTS_RISK_REQUEST_DIRECTION_BUY);
      if(candidate.IsSell())
         return(FTS_RISK_REQUEST_DIRECTION_SELL);
      return(FTS_RISK_REQUEST_DIRECTION_NONE);
     }

   ENUM_FTS_RISK_REQUEST_ORDER_STYLE ResolveOrderStyle(const ENUM_FTS_ENTRY_ORDER_STYLE style)
     {
      if(style==FTS_ENTRY_ORDER_STYLE_MARKET)
         return(FTS_RISK_REQUEST_ORDER_STYLE_MARKET);
      if(style==FTS_ENTRY_ORDER_STYLE_LIMIT)
         return(FTS_RISK_REQUEST_ORDER_STYLE_LIMIT);
      if(style==FTS_ENTRY_ORDER_STYLE_STOP)
         return(FTS_RISK_REQUEST_ORDER_STYLE_STOP);
      return(FTS_RISK_REQUEST_ORDER_STYLE_NONE);
     }

   bool BuildAuthoritySnapshot(const ulong cycle_id,
                               const datetime operation_time,
                               const bool recovery_gate_open,
                               const bool portfolio_gate_open,
                               const bool lifecycle_gate_open,
                               const bool health_gate_open,
                               const bool trading_gate_open,
                               SFTSTradingAuthorityGateSnapshot &snapshot,
                               string &error_message)
     {
      snapshot.Reset();
      error_message="";
      if(cycle_id==0 || operation_time<=0 ||
         !recovery_gate_open || !portfolio_gate_open ||
         !lifecycle_gate_open || !health_gate_open ||
         !trading_gate_open)
        {
         error_message="Trading Authority snapshot cannot be committed while a mandatory gate is closed.";
         return(false);
        }

      snapshot.active_authority_cycle_id=cycle_id;
      snapshot.committed_authority_cycle_id=cycle_id;
      snapshot.health_cycle_id=cycle_id;
      snapshot.lifecycle_cycle_id=cycle_id;
      snapshot.portfolio_cycle_id=cycle_id;
      snapshot.recovery_cycle_id=cycle_id;
      snapshot.policy_snapshot_id=cycle_id;
      snapshot.state=FTS_TRADING_AUTHORITY_GATE_STATE_COMMITTED;
      snapshot.last_issue=FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE;
      snapshot.cycle_start_time=operation_time;
      snapshot.policy_snapshot_time=operation_time;
      snapshot.commit_time=operation_time;
      snapshot.snapshot_time=operation_time;
      snapshot.recovery_gate_open=true;
      snapshot.portfolio_gate_open=true;
      snapshot.lifecycle_gate_open=true;
      snapshot.health_gate_open=true;
      snapshot.trading_gate_open=true;
      snapshot.entry_evaluation_eligible=true;
      // The gate-commit contract deliberately does not itself open the
      // downstream Entry/Risk/Execution authorities.
      snapshot.entry_gate_open=false;
      snapshot.risk_gate_open=false;
      snapshot.execution_gate_open=false;
      snapshot.cycle_active=true;
      snapshot.completion_committed=true;
      snapshot.invalidated=false;
      snapshot.gate_closure_required=false;
      snapshot.valid=true;
      snapshot.last_message="Trading Authority committed for immutable Risk adaptation.";

      string validation_error="";
      if(!snapshot.Validate(validation_error))
        {
         error_message="Trading Authority snapshot validation failed: "+validation_error;
         return(false);
        }
      return(true);
     }

   bool BuildCandidateInput(SFTSEntryCandidate &candidate,
                            const SFTSTradingAuthorityGateSnapshot &authority,
                            const datetime operation_time,
                            SFTSEntryCandidateRiskInput &risk_input,
                            string &error_message)
     {
      risk_input.Reset();
      error_message="";

      if(!candidate.IsRiskEligible())
        {
         error_message="Entry Candidate is not Risk eligible.";
         return(false);
        }

      risk_input.analysis_cycle_id=candidate.confirmation.context_analysis_cycle_id;
      risk_input.confirmation_id=candidate.confirmation.confirmation_id;
      risk_input.candidate_id=candidate.candidate_id;
      risk_input.trading_authority_cycle_id=authority.committed_authority_cycle_id;
      risk_input.symbol=candidate.symbol;
      risk_input.timeframe=candidate.timeframe;
      risk_input.direction=ResolveDirection(candidate);
      risk_input.order_style=ResolveOrderStyle(candidate.order_style);
      risk_input.entry_price=candidate.entry_price.calculated_price;
      risk_input.stop_loss_price=candidate.stop_loss.calculated_price;
      risk_input.candidate_score=candidate.quality_result.final_score;
      risk_input.minimum_required_score=candidate.confirmation.confirmation_threshold;
      risk_input.target_count=candidate.take_profit.valid_target_count;
      if(risk_input.target_count<=0)
         risk_input.target_count=candidate.take_profit.enabled_target_count;
      if(risk_input.target_count>FTS_ENTRY_RISK_ADAPTER_MAX_TARGETS)
         risk_input.target_count=FTS_ENTRY_RISK_ADAPTER_MAX_TARGETS;

      for(int i=0;i<risk_input.target_count;i++)
        {
         risk_input.targets[i].Reset();
         risk_input.targets[i].target_number=i+1;
         risk_input.targets[i].price=candidate.take_profit.targets[i].target_price;
         risk_input.targets[i].allocation_percent=candidate.take_profit.targets[i].close_percentage;
         risk_input.targets[i].final_target=(i==risk_input.target_count-1);
         // Gate-7 fix: SFTSEntryCandidateTarget::Validate() (Core/FTS_EntryCandidateRiskAdapter.mqh
         // :268) rejects any target with enabled==false, but this mapping only set `valid` (folding the
         // source enabled flag into it) and left the target's own `enabled` field at its Reset() default
         // of false -- so every target failed validation (issue=TARGET_INVALID) and no authoritative
         // Risk request could ever be built. Carry the source enabled flag across.
         risk_input.targets[i].enabled=candidate.take_profit.targets[i].enabled;
         risk_input.targets[i].valid=candidate.take_profit.targets[i].valid &&
                                candidate.take_profit.targets[i].enabled;
         risk_input.targets[i].label=StringFormat("TP%d",i+1);
        }

      risk_input.analysis_commit_time=candidate.confirmation.context_closed_bar_time;
      risk_input.confirmation_time=candidate.confirmation.confirmation_time;
      risk_input.candidate_created_time=candidate.creation_time;
      risk_input.candidate_expiration_time=candidate.expiration_time;
      risk_input.analysis_fingerprint=StringFormat("ANALYSIS|%I64u|%s|%s",
                                              risk_input.analysis_cycle_id,
                                              candidate.confirmation.context_fingerprint,
                                              candidate.confirmation.order_block_event_fingerprint);
      risk_input.configuration_fingerprint=StringFormat("FTS|%s|%d",
                                                   candidate.symbol,
                                                   (int)candidate.timeframe);
      risk_input.candidate_fingerprint=StringFormat("CANDIDATE|%I64u|%I64u|%.10f|%.10f|%I64d",
                                              candidate.candidate_id,
                                              risk_input.analysis_cycle_id,
                                              risk_input.entry_price,
                                              risk_input.stop_loss_price,
                                              (long)candidate.creation_time);
      risk_input.analysis_committed=candidate.confirmation.context_committed &&
                               candidate.confirmation.order_block_committed;
      risk_input.confirmation_valid=candidate.confirmation.confirmation_valid;
      risk_input.candidate_valid=candidate.valid;
      risk_input.risk_eligible=candidate.IsRiskEligible();
      risk_input.cancelled=candidate.rejected || candidate.expired;
      risk_input.consumed=candidate.risk_engine_approved;
      risk_input.valid=true;
      risk_input.message="Entry Candidate normalized for immutable Risk adaptation.";

      string validation_error="";
      if(!risk_input.Validate(validation_error))
        {
         error_message="Entry Candidate Risk input validation failed: "+validation_error;
         return(false);
        }
      return(true);
     }

public:
   CFTSRiskRuntimeCoordinator()
     {
      m_risk_engine=NULL;
      m_configured=false;
      m_last_candidate_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }

   bool Configure(CFTSRiskManagementEngine *risk_engine,
                  string &error_message)
     {
      error_message="";
      if(risk_engine==NULL)
        {
         error_message="Risk Runtime Coordinator received a null Risk Management Engine pointer.";
         return(false);
        }

      SFTSEntryRiskAdapterPolicy entry_policy;
      entry_policy.SetDefaults();
      if(!m_entry_risk_adapter.Configure(entry_policy,error_message))
         return(false);

      SFTSRiskPlanAdapterPolicy plan_policy;
      plan_policy.SetDefaults();
      if(!m_risk_plan_adapter.Configure(plan_policy,error_message))
         return(false);

      m_risk_engine=risk_engine;
      m_configured=true;
      m_last_candidate_id=0;
      m_latest_result.Reset();
      m_last_error="";
      return(true);
     }

   bool ProcessCandidate(SFTSEntryCandidate &candidate,
                         const ulong analysis_cycle_id,
                         const bool recovery_gate_open,
                         const bool portfolio_gate_open,
                         const bool lifecycle_gate_open,
                         const bool health_gate_open,
                         const bool trading_gate_open,
                         SFTSRiskRuntimeResult &result,
                         string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong started=(ulong)GetMicrosecondCount();
      const datetime operation_time=FTSIntegrationSafeCurrentTime();

      if(!m_configured || m_risk_engine==NULL)
        {
         error_message="Risk Runtime Coordinator is not configured.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(!m_risk_engine.IsInitialized() || !m_risk_engine.IsRunning() || !m_risk_engine.IsValid())
        {
         error_message="Risk Management Engine must be initialized, running, and valid before evaluation.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.candidate_id=candidate.candidate_id;
      result.candidate_received=candidate.valid;
      result.candidate_risk_eligible=candidate.IsRiskEligible();

      if(candidate.candidate_id>0 && candidate.candidate_id==m_last_candidate_id)
        {
         result.duplicate_suppressed=true;
         result.no_risk_evaluation_required=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=operation_time;
         result.elapsed_microseconds=Elapsed(started);
         result.message="Duplicate Entry Candidate suppressed before immutable Risk adaptation.";
         m_latest_result=result;
         return(true);
        }

      if(!result.candidate_received || !result.candidate_risk_eligible)
        {
         result.no_risk_evaluation_required=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=operation_time;
         result.elapsed_microseconds=Elapsed(started);
         result.message="No immutable Risk evaluation required.";
         m_last_candidate_id=candidate.candidate_id;
         m_latest_result=result;
         return(true);
        }

      const ulong cycle_id=(analysis_cycle_id>0 ? analysis_cycle_id :
                            candidate.confirmation.context_analysis_cycle_id);
      SFTSTradingAuthorityGateSnapshot authority;
      authority.Reset();
      string local_error="";
      if(!BuildAuthoritySnapshot(cycle_id,operation_time,
                                 recovery_gate_open,portfolio_gate_open,
                                 lifecycle_gate_open,health_gate_open,
                                 trading_gate_open,authority,local_error))
        {
         error_message=local_error;
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      SFTSEntryCandidateRiskInput risk_input;
      risk_input.Reset();
      if(!BuildCandidateInput(candidate,authority,operation_time,risk_input,local_error))
        {
         error_message=local_error;
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      SFTSEntryRiskAdapterResult cycle_result;
      cycle_result.Reset();
      if(!m_entry_risk_adapter.BeginCycle(cycle_id,authority,operation_time,cycle_result,local_error))
        {
         error_message="Entry-to-Risk cycle start failed: "+local_error;
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      SFTSEntryRiskAdapterResult request_result;
      request_result.Reset();
      if(!m_entry_risk_adapter.BuildRiskRequest(risk_input,authority,operation_time,
                                                request_result,local_error))
        {
         error_message="Immutable Risk request build failed: "+local_error;
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.risk_request=request_result.request;
      result.risk_request_built=request_result.IsBuilt();
      if(!result.risk_request_built)
        {
         error_message="Entry-to-Risk adapter returned no authoritative request.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      SFTSRiskEngineDecision decision;
      decision.Reset();
      if(!m_risk_engine.Evaluate(result.risk_request,candidate,decision,local_error))
        {
         error_message="Authoritative Risk Management evaluation failed: "+local_error;
         result.error_message=error_message;
         result.processed_time=operation_time;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.decision=decision;
      result.decision_id=decision.decision_id;
      result.decision_generated=decision.valid;
      result.approved=decision.IsApproved();
      result.rejected=decision.valid && decision.rejected;
      result.vetoed=decision.valid && decision.vetoed;

      if(!decision.valid)
        {
         error_message="Risk Management Engine returned an invalid authoritative decision.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(result.approved)
        {
         SFTSRiskPlanAdapterResult plan_cycle_result;
         plan_cycle_result.Reset();
         if(!m_risk_plan_adapter.BeginCycle(cycle_id,operation_time,plan_cycle_result,local_error))
           {
            error_message="Risk-to-Plan cycle start failed: "+local_error;
            result.error_message=error_message;
            result.elapsed_microseconds=Elapsed(started);
            m_last_error=error_message;
            m_latest_result=result;
            return(false);
           }

         SFTSRiskPlanAdapterResult plan_result;
         plan_result.Reset();
         if(!m_risk_plan_adapter.BuildApprovedTradePlan(result.risk_request,
                                                        result.decision,
                                                        operation_time,
                                                        plan_result,
                                                        local_error))
           {
            error_message="Approved Trade Plan build failed: "+local_error;
            result.error_message=error_message;
            result.elapsed_microseconds=Elapsed(started);
            m_last_error=error_message;
            m_latest_result=result;
            return(false);
           }
         result.approved_plan=plan_result.approved_plan;
         result.approved_plan_built=plan_result.IsBuilt();
         result.decision=plan_result.approved_plan.risk_decision_id==decision.decision_id ? result.decision : decision;
         if(!result.approved_plan_built)
           {
            error_message=StringFormat("Risk-to-Plan adapter returned no immutable Approved Trade Plan. issue=%d message=%s",
                                       (int)plan_result.issue,plan_result.message);
            result.error_message=error_message;
            result.elapsed_microseconds=Elapsed(started);
            m_last_error=error_message;
            m_latest_result=result;
            return(false);
           }
        }

      result.successful=true;
      result.valid=true;
      result.processed_time=operation_time;
      result.elapsed_microseconds=Elapsed(started);
      result.message=result.approved ?
                     "Risk approved and immutable Approved Trade Plan created." :
                     (result.vetoed ? "Risk applied a hard capital-safety veto." :
                                      "Risk rejected the immutable request.");
      m_last_candidate_id=candidate.candidate_id;
      m_last_error="";
      m_latest_result=result;
      return(true);
     }

   bool IsConfigured(){ return(m_configured); }
   SFTSRiskRuntimeResult LatestResult(){ return(m_latest_result); }
   string LastError(){ return(m_last_error); }
   void Reset()
     {
      m_risk_engine=NULL;
      m_entry_risk_adapter.Reset();
      m_risk_plan_adapter.Reset();
      m_configured=false;
      m_last_candidate_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }
  };


//+------------------------------------------------------------------+
//| Phase 27 - Part 3B.3C                                            |
//| Authoritative immutable execution runtime result.                 |
//+------------------------------------------------------------------+
struct SFTSExecutionRuntimeResult
  {
   ulong                                  candidate_id;
   ulong                                  risk_decision_id;
   datetime                               processed_time;
   ulong                                  elapsed_microseconds;
   SFTSApprovedPlanExecutionRequest       execution_request;
   SFTSExecutionIntent                    execution_intent;
   SFTSExecutionOwnershipReceipt          ownership_receipt;
   SFTSApprovedTradePlan                  approved_plan;
   SFTSExecutionRecord                    execution_record;
   bool                                   candidate_received;
   bool                                   risk_decision_received;
   bool                                   risk_approved;
   bool                                   execution_request_built;
   bool                                   execution_intent_built;
   bool                                   ownership_bound;
   bool                                   execution_attempted;
   bool                                   order_accepted;
   bool                                   filled;
   bool                                   pending_placed;
   bool                                   partially_filled;
   bool                                   broker_rejected;
   bool                                   duplicate_suppressed;
   bool                                   no_execution_required;
   bool                                   risk_approval_consumed;
   bool                                   ownership_rolled_back;
   bool                                   successful;
   bool                                   valid;
   string                                 message;
   string                                 error_message;

   void Reset()
     {
      candidate_id=0;
      risk_decision_id=0;
      processed_time=0;
      elapsed_microseconds=0;
      execution_request.Reset();
      execution_intent.Reset();
      ownership_receipt.Reset();
      approved_plan.Reset();
      execution_record.Reset();
      candidate_received=false;
      risk_decision_received=false;
      risk_approved=false;
      execution_request_built=false;
      execution_intent_built=false;
      ownership_bound=false;
      execution_attempted=false;
      order_accepted=false;
      filled=false;
      pending_placed=false;
      partially_filled=false;
      broker_rejected=false;
      duplicate_suppressed=false;
      no_execution_required=false;
      risk_approval_consumed=false;
      ownership_rolled_back=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

class CFTSExecutionRuntimeCoordinator
  {
private:
   CFTSTradeExecutionEngine                    *m_execution_engine;
   CFTSApprovedPlanExecutionRequestAdapter      m_plan_request_adapter;
   CFTSBrokerConstraintExecutionIntentAdapter   m_broker_intent_adapter;
   CFTSExecutionOwnershipConsumptionCoordinator m_ownership_coordinator;
   bool                                         m_configured;
   ulong                                        m_last_risk_decision_id;
   SFTSExecutionRuntimeResult                   m_latest_result;
   string                                       m_last_error;

   ulong Elapsed(const ulong started)
     {
      return(FTSIntegrationElapsedMicroseconds(started));
     }

   void BuildIntegrityInput(const SFTSApprovedTradePlan &plan,
                            const datetime operation_time,
                            SFTSExecutionPlanIntegrityInput &integrity_input)
     {
      integrity_input.Reset();
      integrity_input.current_plan.analysis_cycle_id=plan.analysis_cycle_id;
      integrity_input.current_plan.confirmation_id=plan.confirmation_id;
      integrity_input.current_plan.candidate_id=plan.candidate_id;
      integrity_input.current_plan.risk_decision_id=plan.risk_decision_id;
      integrity_input.current_plan.symbol=plan.symbol;
      integrity_input.current_plan.timeframe=plan.timeframe;
      integrity_input.current_plan.direction=plan.direction;
      integrity_input.current_plan.order_style=plan.order_style;
      integrity_input.current_plan.entry_price=plan.entry_price;
      integrity_input.current_plan.stop_loss_price=plan.stop_loss_price;
      for(int i=0;i<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;i++)
        {
         integrity_input.current_plan.target_prices[i]=plan.targets[i].price;
         integrity_input.current_plan.target_allocations[i]=plan.targets[i].allocation_percent;
        }
      integrity_input.current_plan.volume=plan.approved_volume;
      integrity_input.current_plan.expiration_time=plan.candidate_expiration_time;
      integrity_input.current_plan.configuration_fingerprint=plan.configuration_fingerprint;
      integrity_input.evaluation_time=operation_time;
      integrity_input.entry_gate_open=true;
      integrity_input.risk_gate_open=true;
      integrity_input.execution_gate_open=true;
      integrity_input.trading_gate_open=true;
      integrity_input.broker_constraints_current=true;
      integrity_input.candidate_still_valid=true;
      integrity_input.risk_decision_still_approved=true;
      integrity_input.valid=true;
     }

   void BuildAuthorization(const SFTSExecutionOwnershipReceipt &receipt,
                           SFTSExecutionAuthorization &authorization)
     {
      authorization.Reset();
      authorization.binding_token=receipt.binding_token;
      authorization.ownership_cycle_id=receipt.ownership_cycle_id;
      authorization.approved_plan_id=receipt.approved_plan_id;
      authorization.execution_request_id=receipt.execution_request_id;
      authorization.intent_id=receipt.intent_id;
      authorization.candidate_id=receipt.candidate_id;
      authorization.risk_decision_id=receipt.risk_decision_id;
      authorization.binding_time=receipt.binding_time;
      authorization.approved_plan_fingerprint=receipt.approved_plan_fingerprint;
      authorization.bound=receipt.bound;
      authorization.consumed=receipt.consumed;
      authorization.rolled_back=receipt.rolled_back;
      authorization.valid=receipt.valid;
     }

public:
   CFTSExecutionRuntimeCoordinator()
     {
      m_execution_engine=NULL;
      m_configured=false;
      m_last_risk_decision_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }

   bool Configure(CFTSTradeExecutionEngine *execution_engine,
                  string &error_message)
     {
      error_message="";
      if(execution_engine==NULL)
        {
         error_message="Execution Runtime Coordinator received a null Trade Execution Engine pointer.";
         return(false);
        }

      SFTSApprovedPlanExecutionAdapterPolicy request_policy;
      request_policy.SetDefaults();
      if(!m_plan_request_adapter.Configure(request_policy,error_message))
         return(false);

      SFTSBrokerIntentAdapterPolicy intent_policy;
      intent_policy.SetDefaults();
      if(!m_broker_intent_adapter.Configure(intent_policy,error_message))
         return(false);

      SFTSExecutionOwnershipPolicy ownership_policy;
      ownership_policy.SetDefaults();
      if(!m_ownership_coordinator.Configure(ownership_policy,error_message))
         return(false);

      m_execution_engine=execution_engine;
      m_configured=true;
      m_last_risk_decision_id=0;
      m_latest_result.Reset();
      m_last_error="";
      return(true);
     }

   bool ProcessApprovedPlan(SFTSApprovedTradePlan &approved_plan,
                            const bool execution_authority_open,
                            SFTSExecutionRuntimeResult &result,
                            string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong started=(ulong)GetMicrosecondCount();
      const datetime operation_time=FTSIntegrationSafeCurrentTime();

      if(!m_configured || m_execution_engine==NULL)
        {
         error_message="Execution Runtime Coordinator is not configured.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(!m_execution_engine.IsOperational())
        {
         error_message="Trade Execution Engine is not operational.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.approved_plan=approved_plan;
      result.candidate_id=approved_plan.candidate_id;
      result.risk_decision_id=approved_plan.risk_decision_id;
      result.candidate_received=approved_plan.candidate_id>0;
      result.risk_decision_received=approved_plan.risk_decision_id>0;
      result.risk_approved=approved_plan.IsExecutable(operation_time);

      if(approved_plan.risk_decision_id>0 &&
         approved_plan.risk_decision_id==m_last_risk_decision_id)
        {
         result.duplicate_suppressed=true;
         result.no_execution_required=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=operation_time;
         result.elapsed_microseconds=Elapsed(started);
         result.message="Duplicate immutable Approved Trade Plan suppressed.";
         m_latest_result=result;
         return(true);
        }

      if(!execution_authority_open || !approved_plan.IsExecutable(operation_time))
        {
         result.no_execution_required=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=operation_time;
         result.elapsed_microseconds=Elapsed(started);
         result.message=!execution_authority_open ?
                        "Execution authority is closed; no execution attempted." :
                        "Approved Trade Plan is not executable by Risk.";
         m_last_risk_decision_id=approved_plan.risk_decision_id;
         m_latest_result=result;
         return(true);
        }

      // Production tracks one standing pending candidate. Consult broker state
      // before ownership binding, including after a coordinator restart.
      if(approved_plan.order_style!=FTS_APPROVED_ORDER_STYLE_MARKET)
        {
         ulong standing_ticket=0; string admission_error="";
         CFTSApprovedTradePlanValidator admission_validator;
         if(!admission_validator.VerifyFingerprint(approved_plan,admission_error))
           { error_message=admission_error; result.error_message=error_message; return(false); }
         if(!m_execution_engine.FindStandingPendingOrder(approved_plan.symbol,approved_plan.timeframe,standing_ticket,admission_error))
           { error_message=admission_error; result.error_message=error_message; return(false); }
         if(standing_ticket>0)
           {
            result.no_execution_required=true; result.successful=true; result.valid=true;
            result.processed_time=operation_time; result.elapsed_microseconds=Elapsed(started);
            result.message=StringFormat("Approved pending plan deferred while standing order %I64u remains active.",standing_ticket);
            PrintFormat("[Failure_To_Success] Execution deferred | reason=STANDING_PENDING_ORDER ticket=%I64u candidate=%I64u risk_decision=%I64u ownership_bound=false",
                        standing_ticket,approved_plan.candidate_id,approved_plan.risk_decision_id);
            m_last_error="";
            m_latest_result=result;
            return(true);
           }
        }

      const ulong cycle_id=(approved_plan.analysis_cycle_id>0 ?
                            approved_plan.analysis_cycle_id :
                            approved_plan.approved_plan_id);
      string local_error="";

      SFTSApprovedPlanExecutionAdapterResult request_cycle;
      request_cycle.Reset();
      if(!m_plan_request_adapter.BeginCycle(cycle_id,operation_time,request_cycle,local_error))
        {
         error_message="Execution-request cycle start failed: "+local_error;
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      SFTSExecutionPlanIntegrityInput integrity_input;
      BuildIntegrityInput(approved_plan,operation_time,integrity_input);

      SFTSApprovedPlanExecutionAdapterResult request_result;
      request_result.Reset();
      if(!m_plan_request_adapter.BuildExecutionRequest(approved_plan,
                                                       integrity_input,
                                                       operation_time,
                                                       request_result,
                                                       local_error))
        {
         error_message="Immutable Execution Request build failed: "+local_error;
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }
      result.execution_request=request_result.execution_request;
      result.execution_request_built=request_result.IsBuilt();

      SFTSBrokerExecutionConstraints constraints;
      constraints.Reset();
      if(!m_execution_engine.CaptureBrokerConstraints(constraints,local_error))
        {
         error_message="Broker constraint capture failed: "+local_error;
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      SFTSBrokerIntentAdapterResult intent_cycle;
      intent_cycle.Reset();
      if(!m_broker_intent_adapter.BeginCycle(cycle_id,operation_time,intent_cycle,local_error))
        {
         error_message="Broker Intent cycle start failed: "+local_error;
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      SFTSBrokerIntentAdapterResult intent_result;
      intent_result.Reset();
      if(!m_broker_intent_adapter.BuildExecutionIntent(result.execution_request,
                                                       constraints,
                                                       operation_time,
                                                       intent_result,
                                                       local_error))
        {
         error_message="Broker Intent build failed: "+local_error;
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }
      result.execution_intent=intent_result.intent;
      result.execution_intent_built=intent_result.IsBuilt();

      SFTSExecutionOwnershipResult ownership_cycle;
      ownership_cycle.Reset();
      if(!m_ownership_coordinator.BeginCycle(cycle_id,operation_time,ownership_cycle,local_error))
        {
         error_message="Execution ownership cycle start failed: "+local_error;
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      SFTSExecutionOwnershipResult bind_result;
      bind_result.Reset();
      if(!m_ownership_coordinator.BindExecutionIntent(approved_plan,
                                                      result.execution_request,
                                                      result.execution_intent,
                                                      operation_time,
                                                      bind_result,
                                                      local_error))
        {
         error_message="Execution ownership binding failed: "+local_error;
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }
      result.ownership_receipt=bind_result.receipt;
      result.ownership_bound=bind_result.IsBound();
      result.approved_plan=approved_plan;

      SFTSExecutionAuthorization authorization;
      BuildAuthorization(result.ownership_receipt,authorization);
      result.execution_attempted=true;
      SFTSExecutionRecord execution_record;
      execution_record.Reset();
      const bool executed=m_execution_engine.ExecuteAuthorizedIntent(result.execution_intent,
                                                                      authorization,
                                                                      execution_record,
                                                                      local_error);
      result.execution_record=execution_record;

      if(execution_record.valid && execution_record.execution_result.valid &&
         execution_record.execution_result.successful)
        {
         SFTSExecutionOwnershipResult consume_result;
         consume_result.Reset();
         if(!m_ownership_coordinator.CommitConsumption(approved_plan,
                                                       result.ownership_receipt.binding_token,
                                                       execution_record,
                                                       FTSIntegrationSafeCurrentTime(),
                                                       consume_result,
                                                       local_error))
           {
            error_message="Execution succeeded but ownership consumption commit failed: "+local_error;
            result.error_message=error_message;
            result.elapsed_microseconds=Elapsed(started);
            m_last_error=error_message;
            m_latest_result=result;
            return(false);
           }
         result.ownership_receipt=consume_result.receipt;
         result.risk_approval_consumed=consume_result.IsConsumed();
         result.approved_plan=approved_plan;
        }
      else
        {
         SFTSExecutionOwnershipResult rollback_result;
         rollback_result.Reset();
         string rollback_error="";
         if(!m_ownership_coordinator.RollbackBinding(approved_plan,
                                                     result.ownership_receipt.binding_token,
                                                     FTSIntegrationSafeCurrentTime(),
                                                     "No successful broker operation was proven.",
                                                     rollback_result,
                                                     rollback_error))
           {
            error_message="Execution failed and ownership rollback failed: "+rollback_error;
            result.error_message=error_message;
            result.elapsed_microseconds=Elapsed(started);
            m_last_error=error_message;
            m_latest_result=result;
            return(false);
           }
         result.ownership_receipt=rollback_result.receipt;
         result.ownership_rolled_back=rollback_result.rollback_completed;
         result.approved_plan=approved_plan;
        }

      result.valid=execution_record.valid;
      if(execution_record.valid)
        {
         result.order_accepted=execution_record.execution_result.broker_accepted;
         result.filled=execution_record.execution_result.filled;
         result.pending_placed=execution_record.execution_result.pending_placed;
         result.partially_filled=execution_record.execution_result.partially_filled;
         result.broker_rejected=!execution_record.execution_result.successful;
         result.successful=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message=executed ?
                        "Authoritative immutable execution completed and ownership consumed." :
                        "Authoritative execution attempt completed without broker acceptance; ownership rolled back.";
         result.error_message=executed ? "" : local_error;
         m_last_risk_decision_id=approved_plan.risk_decision_id;
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      error_message="Trade Execution Engine failed without producing a valid audit record: "+local_error;
      result.error_message=error_message;
      result.processed_time=FTSIntegrationSafeCurrentTime();
      result.elapsed_microseconds=Elapsed(started);
      m_last_error=error_message;
      m_latest_result=result;
      return(false);
     }

   bool IsConfigured(){ return(m_configured); }
   SFTSExecutionRuntimeResult LatestResult(){ return(m_latest_result); }
   string LastError(){ return(m_last_error); }
   void Reset()
     {
      m_execution_engine=NULL;
      m_plan_request_adapter.Reset();
      m_broker_intent_adapter.Reset();
      m_ownership_coordinator.Reset();
      m_configured=false;
      m_last_risk_decision_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }
  };


//+------------------------------------------------------------------+
//| Phase 26 - Part 6C Part 1                                        |
//| Position Management runtime result.                              |
//+------------------------------------------------------------------+
struct SFTSPositionManagementRuntimeResult
  {
   ulong               execution_record_id;
   ulong               execution_id;
   ulong               position_ticket;
   datetime            processed_time;
   ulong               elapsed_microseconds;
   SFTSManagedPosition managed_position;
   bool                execution_received;
   bool                live_position_created;
   bool                pending_order_only;
   bool                registration_attempted;
   bool                position_registered;
   bool                duplicate_suppressed;
   bool                reconciliation_required;
   bool                safety_veto_active;
   bool                no_registration_required;
   bool                successful;
   bool                valid;
   string              message;
   string              error_message;

   void Reset()
     {
      execution_record_id=0;
      execution_id=0;
      position_ticket=0;
      processed_time=0;
      elapsed_microseconds=0;
      managed_position.Reset();
      execution_received=false;
      live_position_created=false;
      pending_order_only=false;
      registration_attempted=false;
      position_registered=false;
      duplicate_suppressed=false;
      reconciliation_required=false;
      safety_veto_active=false;
      no_registration_required=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Position Management runtime coordinator.                         |
//| Registers only executions that created a live broker position.   |
//+------------------------------------------------------------------+
class CFTSPositionManagementRuntimeCoordinator
  {
private:
   CFTSPositionManagementEngine       *m_position_engine;
   bool                                m_configured;
   ulong                               m_last_execution_record_id;
   SFTSPositionManagementRuntimeResult m_latest_result;
   string                              m_last_error;

   ulong Elapsed(const ulong started)
     {
      return(FTSIntegrationElapsedMicroseconds(started));
     }

public:
   CFTSPositionManagementRuntimeCoordinator()
     {
      m_position_engine=NULL;
      m_configured=false;
      m_last_execution_record_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }

   bool Configure(CFTSPositionManagementEngine *position_engine,
                  string &error_message)
     {
      error_message="";

      if(position_engine==NULL)
        {
         error_message="Position Management Runtime Coordinator received a null Position Management Engine pointer.";
         return(false);
        }

      if(!position_engine.IsInitialized())
        {
         error_message="Position Management Engine must be initialized before configuring its runtime coordinator.";
         return(false);
        }

      m_position_engine=position_engine;
      m_configured=true;
      m_last_execution_record_id=0;
      m_latest_result.Reset();
      m_last_error="";
      return(true);
     }

   bool ProcessExecution(SFTSExecutionRecord &execution_record,
                         SFTSPositionManagementRuntimeResult &result,
                         string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong started=(ulong)GetMicrosecondCount();

      if(!m_configured || m_position_engine==NULL)
        {
         error_message="Position Management Runtime Coordinator is not configured.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(!m_position_engine.IsInitialized() || !m_position_engine.IsRunning())
        {
         error_message="Position Management Engine is not operational.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.execution_record_id=execution_record.record_id;
      result.execution_id=execution_record.execution_result.execution_id;
      result.position_ticket=execution_record.execution_result.position_ticket;
      result.execution_received=execution_record.valid;

      if(!execution_record.valid)
        {
         result.no_registration_required=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message="No valid Execution Record exists; Position registration was not required.";
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      if(execution_record.record_id>0 &&
         execution_record.record_id==m_last_execution_record_id)
        {
         result.duplicate_suppressed=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message="Duplicate Execution Record suppressed before Position registration.";
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      result.pending_order_only=
         execution_record.execution_result.pending_placed &&
         execution_record.execution_result.position_ticket==0;

      result.live_position_created=
         execution_record.execution_result.position_ticket>0 &&
         (execution_record.execution_result.filled ||
          execution_record.execution_result.partially_filled);

      if(!result.live_position_created)
        {
         result.no_registration_required=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message=result.pending_order_only ?
                        "Pending order placed; live Position registration will occur after a broker position transaction." :
                        "Execution did not create a live broker position; no Position registration required.";
         m_last_execution_record_id=execution_record.record_id;
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      result.registration_attempted=true;
      SFTSManagedPosition managed_position;
      managed_position.Reset();
      string local_error="";

      if(!m_position_engine.RegisterExecution(execution_record,
                                               managed_position,
                                               local_error))
        {
         result.managed_position=managed_position;
         result.reconciliation_required=m_position_engine.ReconciliationRequired();
         result.safety_veto_active=m_position_engine.HasSafetyVeto();
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.valid=true;
         result.successful=false;
         result.error_message=local_error;
         error_message="Broker execution created live exposure, but Position Management registration failed: "+local_error;
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.managed_position=managed_position;
      result.position_registered=managed_position.valid;
      result.reconciliation_required=m_position_engine.ReconciliationRequired();
      result.safety_veto_active=m_position_engine.HasSafetyVeto();
      result.processed_time=FTSIntegrationSafeCurrentTime();
      result.elapsed_microseconds=Elapsed(started);
      result.valid=managed_position.valid;
      result.successful=managed_position.valid &&
                        !result.reconciliation_required &&
                        !result.safety_veto_active;

      if(!result.successful)
        {
         error_message="Position registration completed without a fully safe managed-position state.";
         result.error_message=error_message;
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.message="Execution was registered successfully with Position Management.";
      m_last_execution_record_id=execution_record.record_id;
      m_last_error="";
      m_latest_result=result;
      return(true);
     }

   bool IsConfigured(){ return(m_configured); }
   SFTSPositionManagementRuntimeResult LatestResult(){ return(m_latest_result); }
   string LastError(){ return(m_last_error); }

   void Reset()
     {
      m_position_engine=NULL;
      m_configured=false;
      m_last_execution_record_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }
  };


//+------------------------------------------------------------------+
//| Phase 26 - Part 6C Part 3                                        |
//| Portfolio runtime synchronization result.                         |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| Trade Lifecycle runtime result.                                  |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleRuntimeResult
  {
   ulong                                managed_position_id;
   ulong                                lifecycle_id;
   ulong                                position_ticket;
   ulong                                execution_record_id;
   ulong                                execution_id;
   datetime                             processed_time;
   ulong                                elapsed_microseconds;
   SFTSTradeLifecycle                   lifecycle;
   SFTSTradeLifecycleRegistrationResult registration_result;
   bool                                 position_received;
   bool                                 registration_required;
   bool                                 registration_attempted;
   bool                                 lifecycle_registered;
   bool                                 lifecycle_active;
   bool                                 lifecycle_closed;
   bool                                 duplicate_suppressed;
   bool                                 reconciliation_required;
   bool                                 capital_safety_warning;
   bool                                 no_registration_required;
   bool                                 successful;
   bool                                 valid;
   string                               message;
   string                               error_message;

   void Reset()
     {
      managed_position_id=0;
      lifecycle_id=0;
      position_ticket=0;
      execution_record_id=0;
      execution_id=0;
      processed_time=0;
      elapsed_microseconds=0;
      lifecycle.Reset();
      registration_result.Reset();
      position_received=false;
      registration_required=false;
      registration_attempted=false;
      lifecycle_registered=false;
      lifecycle_active=false;
      lifecycle_closed=false;
      duplicate_suppressed=false;
      reconciliation_required=false;
      capital_safety_warning=false;
      no_registration_required=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Trade Lifecycle runtime coordinator.                             |
//| Registers managed positions without duplicating lifecycle logic. |
//+------------------------------------------------------------------+
class CFTSTradeLifecycleRuntimeCoordinator
  {
private:
   CFTSTradeLifecycleEngine        *m_lifecycle_engine;
   bool                             m_configured;
   ulong                            m_last_managed_position_id;
   SFTSTradeLifecycleRuntimeResult  m_latest_result;
   string                           m_last_error;

   ulong Elapsed(const ulong started)
     {
      return(FTSIntegrationElapsedMicroseconds(started));
     }

public:
   CFTSTradeLifecycleRuntimeCoordinator()
     {
      m_lifecycle_engine=NULL;
      m_configured=false;
      m_last_managed_position_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }

   bool Configure(CFTSTradeLifecycleEngine *lifecycle_engine,
                  string &error_message)
     {
      error_message="";

      if(lifecycle_engine==NULL)
        {
         error_message="Trade Lifecycle Runtime Coordinator received a null Trade Lifecycle Engine pointer.";
         return(false);
        }

      if(!lifecycle_engine.IsInitialized())
        {
         error_message="Trade Lifecycle Engine must be initialized before configuring its runtime coordinator.";
         return(false);
        }

      m_lifecycle_engine=lifecycle_engine;
      m_configured=true;
      m_last_managed_position_id=0;
      m_latest_result.Reset();
      m_last_error="";
      return(true);
     }

   bool ProcessManagedPosition(SFTSPositionManagementRuntimeResult &position_result,
                               SFTSTradeLifecycleRuntimeResult &result,
                               string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong started=(ulong)GetMicrosecondCount();

      result.position_received=position_result.valid;
      result.managed_position_id=position_result.managed_position.managed_position_id;
      result.position_ticket=position_result.managed_position.position_ticket;
      result.execution_record_id=position_result.execution_record_id;
      result.execution_id=position_result.execution_id;

      if(!m_configured || m_lifecycle_engine==NULL)
        {
         error_message="Trade Lifecycle Runtime Coordinator is not configured.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(!m_lifecycle_engine.IsInitialized() || !m_lifecycle_engine.IsRunning())
        {
         error_message="Trade Lifecycle Engine is not operational.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(!position_result.valid || !position_result.successful)
        {
         error_message="Trade Lifecycle received an invalid Position Management runtime result.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(position_result.no_registration_required ||
         !position_result.position_registered)
        {
         result.no_registration_required=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message="No Trade Lifecycle registration was required for this Position Management result.";
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      if(result.managed_position_id==0 ||
         !position_result.managed_position.valid)
        {
         error_message="Trade Lifecycle registration requires a valid managed position identity.";
         result.error_message=error_message;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.registration_required=true;

      if(m_last_managed_position_id>0 &&
         result.managed_position_id==m_last_managed_position_id)
        {
         result.duplicate_suppressed=true;
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message="Duplicate managed-position lifecycle registration was suppressed.";
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      result.registration_attempted=true;

      SFTSManagedPosition managed_position=position_result.managed_position;

      const bool lifecycle_registration_ok=
         m_lifecycle_engine.RegisterManagedPosition(
            managed_position,
            result.lifecycle,
            result.registration_result,
            error_message);

      if(!lifecycle_registration_ok)
        {
         result.registration_result.error_message=error_message;
         result.error_message=error_message;
         result.reconciliation_required=result.lifecycle.reconciliation_required;
         result.capital_safety_warning=result.registration_result.hard_veto;
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.lifecycle_id=result.lifecycle.lifecycle_id;
      result.lifecycle_registered=
         result.registration_result.valid &&
         (result.registration_result.accepted || result.registration_result.duplicate) &&
         result.lifecycle.valid &&
         result.lifecycle.lifecycle_id>0;
      result.duplicate_suppressed=result.registration_result.duplicate;
      result.lifecycle_active=result.lifecycle.active;
      result.lifecycle_closed=result.lifecycle.closed;
      result.reconciliation_required=result.lifecycle.reconciliation_required;
      result.capital_safety_warning=result.registration_result.hard_veto;
      result.processed_time=FTSIntegrationSafeCurrentTime();
      result.elapsed_microseconds=Elapsed(started);
      result.successful=result.lifecycle_registered;
      result.valid=result.lifecycle_registered;

      if(!result.lifecycle_registered)
        {
         error_message="Trade Lifecycle Engine returned an invalid registration result.";
         result.error_message=error_message;
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      m_last_managed_position_id=result.managed_position_id;
      result.message=result.duplicate_suppressed ?
                     "Trade Lifecycle already existed for the managed position." :
                     "Trade Lifecycle registered successfully for the managed position.";
      m_last_error="";
      m_latest_result=result;
      return(true);
     }

   bool IsConfigured(){ return(m_configured); }
   SFTSTradeLifecycleRuntimeResult LatestResult(){ return(m_latest_result); }
   string LastError(){ return(m_last_error); }

   void Reset()
     {
      m_lifecycle_engine=NULL;
      m_configured=false;
      m_last_managed_position_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }
  };

struct SFTSPortfolioRuntimeResult
  {
   ulong                      managed_position_id;
   ulong                      position_ticket;
   ulong                      portfolio_refresh_id;
   datetime                   processed_time;
   ulong                      elapsed_microseconds;
   SFTSPortfolioRefreshResult refresh_result;
   bool                       position_result_received;
   bool                       refresh_required;
   bool                       refresh_attempted;
   bool                       portfolio_synchronized;
   bool                       refresh_throttled;
   bool                       capital_safety_veto;
   bool                       no_refresh_required;
   bool                       successful;
   bool                       valid;
   string                     message;
   string                     error_message;

   void Reset()
     {
      managed_position_id=0;
      position_ticket=0;
      portfolio_refresh_id=0;
      processed_time=0;
      elapsed_microseconds=0;
      refresh_result.Reset();
      position_result_received=false;
      refresh_required=false;
      refresh_attempted=false;
      portfolio_synchronized=false;
      refresh_throttled=false;
      capital_safety_veto=true;
      no_refresh_required=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Portfolio Runtime Coordinator.                                    |
//| Rebuilds Portfolio from authoritative broker/account state after  |
//| Position Management has processed a live execution.               |
//+------------------------------------------------------------------+
class CFTSPortfolioRuntimeCoordinator
  {
private:
   CFTSPortfolioEngine       *m_portfolio_engine;
   bool                       m_configured;
   ulong                      m_last_managed_position_id;
   SFTSPortfolioRuntimeResult m_latest_result;
   string                     m_last_error;

   ulong Elapsed(const ulong started)
     {
      return(FTSIntegrationElapsedMicroseconds(started));
     }

public:
   CFTSPortfolioRuntimeCoordinator()
     {
      m_portfolio_engine=NULL;
      m_configured=false;
      m_last_managed_position_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }

   bool Configure(CFTSPortfolioEngine *portfolio_engine,
                  string &error_message)
     {
      error_message="";

      if(portfolio_engine==NULL)
        {
         error_message="Portfolio Runtime Coordinator received a null Portfolio Engine pointer.";
         return(false);
        }

      if(!portfolio_engine.IsInitialized())
        {
         error_message="Portfolio Engine must be initialized before configuring its runtime coordinator.";
         return(false);
        }

      m_portfolio_engine=portfolio_engine;
      m_configured=true;
      m_last_managed_position_id=0;
      m_latest_result.Reset();
      m_last_error="";
      return(true);
     }

   bool ProcessPositionResult(SFTSPositionManagementRuntimeResult &position_result,
                              SFTSPortfolioRuntimeResult &result,
                              string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong started=(ulong)GetMicrosecondCount();

      if(!m_configured || m_portfolio_engine==NULL)
        {
         error_message="Portfolio Runtime Coordinator is not configured.";
         result.error_message=error_message;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(!m_portfolio_engine.IsInitialized() || !m_portfolio_engine.IsRunning())
        {
         error_message="Portfolio Engine is not operational.";
         result.error_message=error_message;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.position_result_received=position_result.valid;
      result.managed_position_id=position_result.managed_position.managed_position_id;
      result.position_ticket=position_result.managed_position.position_ticket;

      if(!position_result.valid ||
         position_result.no_registration_required ||
         !position_result.position_registered)
        {
         result.no_refresh_required=true;
         result.capital_safety_veto=m_portfolio_engine.CapitalSafetyVeto();
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message="No newly registered live position required an immediate Portfolio refresh.";
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      if(result.managed_position_id>0 &&
         result.managed_position_id==m_last_managed_position_id)
        {
         result.no_refresh_required=true;
         result.capital_safety_veto=m_portfolio_engine.CapitalSafetyVeto();
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message="Duplicate managed-position Portfolio synchronization was suppressed.";
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      result.refresh_required=true;
      result.refresh_attempted=true;
      string local_error="";
      SFTSPortfolioRefreshResult refresh_result;
      refresh_result.Reset();

      const bool refresh_call_succeeded=
         m_portfolio_engine.RefreshFromBroker(refresh_result,
                                               local_error,
                                               false);

      result.refresh_result=refresh_result;
      result.portfolio_refresh_id=refresh_result.refresh_id;
      result.refresh_throttled=refresh_result.throttled;
      result.capital_safety_veto=refresh_result.capital_safety_veto ||
                                 m_portfolio_engine.CapitalSafetyVeto();
      result.portfolio_synchronized=refresh_call_succeeded &&
                                    refresh_result.valid &&
                                    refresh_result.completed;
      result.processed_time=FTSIntegrationSafeCurrentTime();
      result.elapsed_microseconds=Elapsed(started);
      result.valid=refresh_result.valid;

      if(!refresh_call_succeeded ||
         !refresh_result.valid ||
         !refresh_result.completed)
        {
         error_message="Portfolio synchronization failed after Position Management registration";

         if(StringLen(local_error)>0)
            error_message+=": "+local_error;
         else if(StringLen(refresh_result.error_message)>0)
            error_message+=": "+refresh_result.error_message;
         else
            error_message+=".";

         result.successful=false;
         result.error_message=error_message;
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.successful=true;
      result.message=result.capital_safety_veto ?
                     "Portfolio synchronized successfully with an active capital-safety veto." :
                     "Portfolio synchronized successfully from authoritative broker state.";

      m_last_managed_position_id=result.managed_position_id;
      m_last_error="";
      m_latest_result=result;
      return(true);
     }

   bool IsConfigured(){ return(m_configured); }
   SFTSPortfolioRuntimeResult LatestResult(){ return(m_latest_result); }
   string LastError(){ return(m_last_error); }

   void Reset()
     {
      m_portfolio_engine=NULL;
      m_configured=false;
      m_last_managed_position_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }
  };


//+------------------------------------------------------------------+
//| Phase 26 Part 6D Part 1 - Recovery runtime result.                |
//+------------------------------------------------------------------+
struct SFTSRecoveryRuntimeResult
  {
   ulong                    portfolio_refresh_id;
   ulong                    recovery_run_id;
   ENUM_FTS_RECOVERY_TRIGGER trigger;
   datetime                 processed_time;
   ulong                    elapsed_microseconds;
   SFTSRecoveryRunResult     run_result;
   bool                     portfolio_result_received;
   bool                     recovery_required;
   bool                     recovery_attempted;
   bool                     throttled;
   bool                     synchronized;
   bool                     reconciliation_required;
   bool                     capital_safety_veto;
   bool                     no_recovery_required;
   bool                     successful;
   bool                     valid;
   string                   message;
   string                   error_message;

   void Reset()
     {
      portfolio_refresh_id=0;
      recovery_run_id=0;
      trigger=FTS_RECOVERY_TRIGGER_NONE;
      processed_time=0;
      elapsed_microseconds=0;
      run_result.Reset();
      portfolio_result_received=false;
      recovery_required=false;
      recovery_attempted=false;
      throttled=false;
      synchronized=false;
      reconciliation_required=true;
      capital_safety_veto=true;
      no_recovery_required=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Recovery Runtime Coordinator.                                    |
//| Runs broker-authoritative reconciliation after Portfolio refresh.|
//+------------------------------------------------------------------+
class CFTSRecoveryRuntimeCoordinator
  {
private:
   CFTSRecoveryEngine       *m_recovery_engine;
   bool                      m_configured;
   ulong                     m_last_portfolio_refresh_id;
   int                       m_attempt_number;
   SFTSRecoveryRuntimeResult m_latest_result;
   string                    m_last_error;

   ulong Elapsed(const ulong started)
     {
      return(FTSIntegrationElapsedMicroseconds(started));
     }

public:
   CFTSRecoveryRuntimeCoordinator()
     {
      m_recovery_engine=NULL;
      m_configured=false;
      m_last_portfolio_refresh_id=0;
      m_attempt_number=0;
      m_latest_result.Reset();
      m_last_error="";
     }

   bool Configure(CFTSRecoveryEngine *recovery_engine,
                  string &error_message)
     {
      error_message="";

      if(recovery_engine==NULL)
        {
         error_message="Recovery Runtime Coordinator received a null Recovery Engine pointer.";
         return(false);
        }

      if(!recovery_engine.IsInitialized())
        {
         error_message="Recovery Engine must be initialized before configuring its runtime coordinator.";
         return(false);
        }

      m_recovery_engine=recovery_engine;
      m_configured=true;
      m_last_portfolio_refresh_id=0;
      m_attempt_number=0;
      m_latest_result.Reset();
      m_last_error="";
      return(true);
     }

   bool ProcessPortfolioResult(SFTSPortfolioRuntimeResult &portfolio_result,
                               SFTSRecoveryRuntimeResult &result,
                               string &error_message,
                               const ENUM_FTS_RECOVERY_TRIGGER trigger=FTS_RECOVERY_TRIGGER_STATE_MISMATCH,
                               const bool enforce_throttle=false)
     {
      result.Reset();
      error_message="";
      const ulong started=(ulong)GetMicrosecondCount();

      if(!m_configured || m_recovery_engine==NULL)
        {
         error_message="Recovery Runtime Coordinator is not configured.";
         result.error_message=error_message;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(!m_recovery_engine.IsInitialized() || !m_recovery_engine.IsRunning())
        {
         error_message="Recovery Engine is not operational.";
         result.error_message=error_message;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.portfolio_result_received=portfolio_result.valid;
      result.portfolio_refresh_id=portfolio_result.portfolio_refresh_id;
      result.trigger=trigger;

      if(!portfolio_result.valid)
        {
         error_message="Recovery cannot process an invalid Portfolio runtime result.";
         result.error_message=error_message;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(portfolio_result.no_refresh_required &&
         !portfolio_result.capital_safety_veto &&
         !m_recovery_engine.ReconciliationRequired() &&
         !m_recovery_engine.CapitalSafetyVeto())
        {
         result.no_recovery_required=true;
         result.synchronized=true;
         result.reconciliation_required=false;
         result.capital_safety_veto=false;
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message="No Portfolio change or Recovery safety state required reconciliation.";
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      if(result.portfolio_refresh_id>0 &&
         result.portfolio_refresh_id==m_last_portfolio_refresh_id &&
         !portfolio_result.capital_safety_veto &&
         !m_recovery_engine.ReconciliationRequired() &&
         !m_recovery_engine.CapitalSafetyVeto())
        {
         result.no_recovery_required=true;
         result.synchronized=true;
         result.reconciliation_required=false;
         result.capital_safety_veto=false;
         result.successful=true;
         result.valid=true;
         result.processed_time=FTSIntegrationSafeCurrentTime();
         result.elapsed_microseconds=Elapsed(started);
         result.message="Duplicate Portfolio-triggered Recovery run was suppressed.";
         m_last_error="";
         m_latest_result=result;
         return(true);
        }

      result.recovery_required=true;
      result.recovery_attempted=true;
      m_attempt_number++;

      string local_error="";
      SFTSRecoveryRunResult run_result;
      run_result.Reset();

      const bool recovery_call_succeeded=
         m_recovery_engine.RecoverFromBroker(trigger,
                                              m_attempt_number,
                                              run_result,
                                              local_error,
                                              enforce_throttle);

      result.run_result=run_result;
      result.recovery_run_id=run_result.recovery_run_id;
      result.throttled=run_result.throttled;
      result.synchronized=run_result.synchronized;
      result.reconciliation_required=run_result.reconciliation_required ||
                                     m_recovery_engine.ReconciliationRequired();
      result.capital_safety_veto=run_result.capital_safety_veto ||
                                 m_recovery_engine.CapitalSafetyVeto();
      result.processed_time=FTSIntegrationSafeCurrentTime();
      result.elapsed_microseconds=Elapsed(started);
      result.valid=run_result.valid;

      if(!recovery_call_succeeded)
        {
         if(run_result.throttled &&
            !result.reconciliation_required &&
            !result.capital_safety_veto &&
            m_recovery_engine.IsOperational())
           {
            result.successful=true;
            result.valid=true;
            result.message="Recovery run was safely throttled while the existing Recovery state remained operational.";
            m_last_error="";
            m_latest_result=result;
            return(true);
           }

         error_message="Recovery reconciliation failed after Portfolio synchronization";

         if(StringLen(local_error)>0)
            error_message+=": "+local_error;
         else if(StringLen(run_result.error_message)>0)
            error_message+=": "+run_result.error_message;
         else
            error_message+=".";

         result.successful=false;
         result.error_message=error_message;
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(!run_result.valid || !run_result.completed)
        {
         error_message="Recovery returned an incomplete or invalid run result.";
         result.successful=false;
         result.error_message=error_message;
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.successful=true;
      result.message=(result.reconciliation_required || result.capital_safety_veto) ?
                     "Recovery completed but unresolved reconciliation or a capital-safety veto remains active." :
                     "Recovery completed and broker/runtime state is synchronized.";

      if(result.portfolio_refresh_id>0)
         m_last_portfolio_refresh_id=result.portfolio_refresh_id;

      m_last_error="";
      m_latest_result=result;
      return(true);
     }

   bool IsConfigured(){ return(m_configured); }
   SFTSRecoveryRuntimeResult LatestResult(){ return(m_latest_result); }
   string LastError(){ return(m_last_error); }

   void Reset()
     {
      m_recovery_engine=NULL;
      m_configured=false;
      m_last_portfolio_refresh_id=0;
      m_attempt_number=0;
      m_latest_result.Reset();
      m_last_error="";
     }
  };


//+------------------------------------------------------------------+
//| Phase 26 Part 6D Part 2 - Analytics runtime result.               |
//+------------------------------------------------------------------+
struct SFTSAnalyticsRuntimeResult
  {
   ulong recovery_run_id;
   ulong analytics_sample_id;
   SFTSAnalyticsRecoverySample recovery_sample;
   SFTSAnalyticsRegistryOperationResult registry_result;
   datetime processed_time;
   ulong elapsed_microseconds;
   bool analytics_enabled;
   bool sample_required;
   bool sample_attempted;
   bool sample_recorded;
   bool duplicate_suppressed;
   bool successful;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      recovery_run_id=0;
      analytics_sample_id=0;
      recovery_sample.Reset();
      registry_result.Reset();
      processed_time=0;
      elapsed_microseconds=0;
      analytics_enabled=false;
      sample_required=false;
      sample_attempted=false;
      sample_recorded=false;
      duplicate_suppressed=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }
  };

//+------------------------------------------------------------------+
//| Phase 26 Part 6D Part 2 - Analytics Runtime Coordinator.          |
//| Records canonical Recovery telemetry after downstream sync.       |
//+------------------------------------------------------------------+
class CFTSAnalyticsRuntimeCoordinator
  {
private:
   CFTSAnalyticsEngine *m_analytics_engine;
   bool m_enabled;
   bool m_configured;
   ulong m_last_recovery_run_id;
   SFTSAnalyticsRuntimeResult m_latest_result;
   string m_last_error;

   ENUM_FTS_ANALYTICS_RECOVERY_OUTCOME ResolveOutcome(
      SFTSRecoveryRunResult &run_result)
     {
      if(!run_result.valid || !run_result.completed || !run_result.operational)
         return(FTS_ANALYTICS_RECOVERY_OUTCOME_FAILED);
      if(run_result.capital_safety_veto)
         return(FTS_ANALYTICS_RECOVERY_OUTCOME_VETOED);
      if(run_result.reconciliation_required)
         return(FTS_ANALYTICS_RECOVERY_OUTCOME_RECONCILIATION_REQUIRED);
      if(!run_result.synchronized || !run_result.successful)
         return(FTS_ANALYTICS_RECOVERY_OUTCOME_WARNING);
      return(FTS_ANALYTICS_RECOVERY_OUTCOME_HEALTHY);
     }

   void BuildRecoverySample(
      SFTSRecoveryRunResult &run_result,
      SFTSAnalyticsRecoverySample &sample)
     {
      sample.Reset();
      sample.sample_id=run_result.recovery_run_id;
      if(sample.sample_id==0)
         sample.sample_id=(ulong)GetMicrosecondCount();
      sample.recovery_run_id=run_result.recovery_run_id;
      sample.source=FTS_ANALYTICS_SOURCE_RECOVERY;
      sample.outcome=ResolveOutcome(run_result);
      sample.broker_position_count=run_result.broker_position_count;
      sample.expected_position_count=run_result.expected_position_count;
      sample.unresolved_count=run_result.reconciliation_required ?
                              MathMax(1,run_result.recovery_item_count) : 0;
      sample.safety_finding_count=run_result.safety_finding_count;
      sample.total_latency_microseconds=run_result.elapsed_microseconds;
      sample.start_time=run_result.start_time;
      sample.completion_time=run_result.completion_time;
      sample.sample_time=run_result.completion_time>0 ?
                         run_result.completion_time : FTSIntegrationSafeCurrentTime();
      sample.synchronized=run_result.synchronized;
      sample.reconciliation_required=run_result.reconciliation_required;
      sample.capital_safety_veto=run_result.capital_safety_veto;
      sample.operational=run_result.operational;
      sample.successful=run_result.successful;
      sample.valid=run_result.valid && sample.sample_time>0 && sample.sample_id>0;
      sample.message=run_result.message;
      sample.error_message=run_result.error_message;
     }

public:
   CFTSAnalyticsRuntimeCoordinator()
     {
      m_analytics_engine=NULL;
      m_enabled=false;
      m_configured=false;
      m_last_recovery_run_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }

   bool Configure(CFTSAnalyticsEngine *analytics_engine,
                  const bool enabled,
                  string &error_message)
     {
      error_message="";
      if(m_configured)
        {
         error_message="Analytics Runtime Coordinator is already configured.";
         return(false);
        }
      if(enabled && analytics_engine==NULL)
        {
         error_message="Analytics Engine pointer is null while Analytics is enabled.";
         return(false);
        }
      m_analytics_engine=analytics_engine;
      m_enabled=enabled;
      m_configured=true;
      m_last_error="";
      return(true);
     }

   bool ProcessRecoveryResult(SFTSRecoveryRuntimeResult &recovery_result,
                              SFTSAnalyticsRuntimeResult &result,
                              string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong start_microseconds=(ulong)GetMicrosecondCount();
      result.analytics_enabled=m_enabled;
      result.processed_time=FTSIntegrationSafeCurrentTime();

      if(!m_configured)
        {
         error_message="Analytics Runtime Coordinator is not configured.";
         result.error_message=error_message;
         result.elapsed_microseconds=FTSIntegrationElapsedMicroseconds(start_microseconds);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(!m_enabled)
        {
         result.valid=true;
         result.successful=true;
         result.message="Analytics is disabled by configuration; no sample was required.";
         result.elapsed_microseconds=FTSIntegrationElapsedMicroseconds(start_microseconds);
         m_latest_result=result;
         m_last_error="";
         return(true);
        }

      if(m_analytics_engine==NULL ||
         !m_analytics_engine.IsInitialized() ||
         !m_analytics_engine.IsRunning() ||
         !m_analytics_engine.IsOperational())
        {
         error_message="Analytics Engine is not operational.";
         result.error_message=error_message;
         result.elapsed_microseconds=FTSIntegrationElapsedMicroseconds(start_microseconds);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      if(!recovery_result.recovery_attempted ||
         !recovery_result.run_result.valid)
        {
         result.valid=true;
         result.successful=true;
         result.message="No completed Recovery run was available for Analytics collection.";
         result.elapsed_microseconds=FTSIntegrationElapsedMicroseconds(start_microseconds);
         m_latest_result=result;
         m_last_error="";
         return(true);
        }

      result.recovery_run_id=recovery_result.run_result.recovery_run_id;
      result.sample_required=true;

      if(result.recovery_run_id>0 &&
         result.recovery_run_id==m_last_recovery_run_id)
        {
         result.duplicate_suppressed=true;
         result.valid=true;
         result.successful=true;
         result.message="Duplicate Recovery Analytics sample was suppressed.";
         result.elapsed_microseconds=FTSIntegrationElapsedMicroseconds(start_microseconds);
         m_latest_result=result;
         m_last_error="";
         return(true);
        }

      BuildRecoverySample(recovery_result.run_result,result.recovery_sample);
      result.analytics_sample_id=result.recovery_sample.sample_id;
      if(!result.recovery_sample.valid)
        {
         error_message="Recovery Analytics sample is invalid.";
         result.error_message=error_message;
         result.elapsed_microseconds=FTSIntegrationElapsedMicroseconds(start_microseconds);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.sample_attempted=true;
      if(!m_analytics_engine.AddRecoverySample(
            result.recovery_sample,
            result.registry_result,
            error_message))
        {
         result.error_message=error_message;
         result.elapsed_microseconds=FTSIntegrationElapsedMicroseconds(start_microseconds);
         m_last_error=error_message;
         m_latest_result=result;
         return(false);
        }

      result.sample_recorded=true;
      result.valid=true;
      result.successful=true;
      result.message="Recovery telemetry was recorded by Analytics.";
      result.elapsed_microseconds=FTSIntegrationElapsedMicroseconds(start_microseconds);
      if(result.recovery_run_id>0)
         m_last_recovery_run_id=result.recovery_run_id;
      m_latest_result=result;
      m_last_error="";
      return(true);
     }

   bool IsConfigured(){ return(m_configured); }
   bool IsEnabled(){ return(m_enabled); }
   SFTSAnalyticsRuntimeResult LatestResult(){ return(m_latest_result); }
   string LastError(){ return(m_last_error); }

   void Reset()
     {
      m_analytics_engine=NULL;
      m_enabled=false;
      m_configured=false;
      m_last_recovery_run_id=0;
      m_latest_result.Reset();
      m_last_error="";
     }
  };

enum ENUM_FTS_RUNTIME_ROUTE
  {
   FTS_RUNTIME_ROUTE_NONE=0,
   FTS_RUNTIME_ROUTE_TICK,
   FTS_RUNTIME_ROUTE_CLOSED_BAR,
   FTS_RUNTIME_ROUTE_TIMER,
   FTS_RUNTIME_ROUTE_TRADE_TRANSACTION,
   FTS_RUNTIME_ROUTE_HEALTH,
   FTS_RUNTIME_ROUTE_RECOVERY,
   FTS_RUNTIME_ROUTE_SHUTDOWN
  };

struct SFTSRuntimeRouteAudit
  {
   ulong route_id;
   ENUM_FTS_RUNTIME_ROUTE route;
   ENUM_FTS_INTEGRATION_EVENT_SOURCE source;
   datetime accepted_time;
   datetime completed_time;
   bool scheduler_required;
   bool scheduler_operational;
   bool accepted;
   bool duplicate_suppressed;
   bool completed;
   bool successful;
   bool failed_closed;
   ulong scheduled_cycle_id;
   string event_key;
   string message;
   string error_message;
   bool valid;

   void Reset()
     {
      route_id=0;
      route=FTS_RUNTIME_ROUTE_NONE;
      source=FTS_INTEGRATION_EVENT_SOURCE_NONE;
      accepted_time=0;
      completed_time=0;
      scheduler_required=false;
      scheduler_operational=false;
      accepted=false;
      duplicate_suppressed=false;
      completed=false;
      successful=false;
      failed_closed=false;
      scheduled_cycle_id=0;
      event_key="";
      message="";
      error_message="";
      valid=false;
     }
  };

struct SFTSRuntimeRouteStatistics
  {
   ulong accepted_routes;
   ulong completed_routes;
   ulong failed_routes;
   ulong duplicate_routes;
   ulong scheduler_rejections;
   ulong tick_routes;
   ulong closed_bar_routes;
   ulong timer_routes;
   ulong transaction_routes;

   void Reset()
     {
      accepted_routes=0;
      completed_routes=0;
      failed_routes=0;
      duplicate_routes=0;
      scheduler_rejections=0;
      tick_routes=0;
      closed_bar_routes=0;
      timer_routes=0;
      transaction_routes=0;
     }
  };

//+------------------------------------------------------------------+
//| Downstream state-reconciliation audit.                           |
//+------------------------------------------------------------------+
struct SFTSDownstreamStateAudit
  {
   ulong audit_id;
   ulong transaction_deal;
   ulong transaction_order;
   ulong transaction_position;
   datetime started_time;
   datetime completed_time;

   bool position_management_processed;
   bool lifecycle_processed;
   bool portfolio_reconciled;
   bool recovery_evaluated;
   bool recovery_completed;
   bool analytics_processed;

   bool recovery_gate_open;
   bool portfolio_gate_open;
   bool lifecycle_gate_open;
   bool health_gate_open;
   bool trading_gate_open;

   bool broker_transaction_route;
   bool timer_maintenance_route;
   bool tick_position_route;

   int managed_position_count;
   bool failed_closed;
   bool successful;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      audit_id=0;
      transaction_deal=0;
      transaction_order=0;
      transaction_position=0;
      started_time=0;
      completed_time=0;

      position_management_processed=false;
      lifecycle_processed=false;
      portfolio_reconciled=false;
      recovery_evaluated=false;
      recovery_completed=false;
      analytics_processed=false;

      recovery_gate_open=false;
      portfolio_gate_open=false;
      lifecycle_gate_open=false;
      health_gate_open=false;
      trading_gate_open=false;

      broker_transaction_route=false;
      timer_maintenance_route=false;
      tick_position_route=false;

      managed_position_count=0;
      failed_closed=false;
      successful=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         audit_id==0 ||
         started_time<=0 ||
         completed_time<started_time)
        {
         validation_error="Downstream audit identity is invalid.";
         return(false);
        }

      if(broker_transaction_route &&
         (!position_management_processed ||
          !lifecycle_processed ||
          !portfolio_reconciled))
        {
         validation_error=
            "Broker transaction did not complete the downstream ownership chain.";
         return(false);
        }

      if(successful && failed_closed)
        {
         validation_error=
            "Successful downstream audit is marked failed closed.";
         return(false);
        }

      if(trading_gate_open &&
         (!recovery_gate_open ||
          !portfolio_gate_open ||
          !lifecycle_gate_open ||
          !health_gate_open))
        {
         validation_error=
            "Trading gate opened while a required downstream gate remained closed.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Consolidated Integration diagnostics and performance snapshot.   |
//+------------------------------------------------------------------+
struct SFTSIntegrationDiagnosticsSnapshot
  {
   datetime snapshot_time;
   ENUM_FTS_INTEGRATION_STATE state;
   ENUM_FTS_INTEGRATION_RESULT latest_result;

   bool configured;
   bool initialized;
   bool running;
   bool operational;

   bool scheduler_operational;
   bool visualization_operational;

   bool market_analysis_gate_open;
   bool entry_gate_open;
   bool risk_gate_open;
   bool execution_gate_open;
   bool recovery_gate_open;
   bool portfolio_gate_open;
   bool lifecycle_gate_open;
   bool health_gate_open;
   bool trading_gate_open;

   ulong tick_events;
   ulong new_bar_events;
   ulong timer_events;
   ulong trade_transaction_events;
   ulong duplicate_events_suppressed;
   ulong capital_safety_vetoes;
   ulong scheduling_failures;
   ulong downstream_failures;

   double average_tick_microseconds;
   double average_new_bar_microseconds;
   double average_timer_microseconds;

   ulong maximum_tick_microseconds;
   ulong maximum_new_bar_microseconds;
   ulong maximum_timer_microseconds;

   ulong latest_analysis_cycle_id;
   ulong latest_scheduled_cycle_id;

   ENUM_FTS_SCHEDULE_PERMIT_STATE latest_confirmation_permit_state;
   ENUM_FTS_SCHEDULE_PERMIT_STATE latest_entry_permit_state;

   bool latest_runtime_route_valid;
   bool latest_downstream_audit_valid;

   string last_error;
   string visualization_error;
   string scheduler_error;
   string downstream_error;

   bool valid;

   void Reset()
     {
      snapshot_time=0;
      state=FTS_INTEGRATION_STATE_CREATED;
      latest_result=FTS_INTEGRATION_RESULT_NONE;
      configured=false;
      initialized=false;
      running=false;
      operational=false;
      scheduler_operational=false;
      visualization_operational=false;

      market_analysis_gate_open=false;
      entry_gate_open=false;
      risk_gate_open=false;
      execution_gate_open=false;
      recovery_gate_open=false;
      portfolio_gate_open=false;
      lifecycle_gate_open=false;
      health_gate_open=false;
      trading_gate_open=false;

      tick_events=0;
      new_bar_events=0;
      timer_events=0;
      trade_transaction_events=0;
      duplicate_events_suppressed=0;
      capital_safety_vetoes=0;
      scheduling_failures=0;
      downstream_failures=0;

      average_tick_microseconds=0.0;
      average_new_bar_microseconds=0.0;
      average_timer_microseconds=0.0;

      maximum_tick_microseconds=0;
      maximum_new_bar_microseconds=0;
      maximum_timer_microseconds=0;

      latest_analysis_cycle_id=0;
      latest_scheduled_cycle_id=0;
      latest_confirmation_permit_state=FTS_SCHEDULE_PERMIT_NONE;
      latest_entry_permit_state=FTS_SCHEDULE_PERMIT_NONE;

      latest_runtime_route_valid=false;
      latest_downstream_audit_valid=false;

      last_error="";
      visualization_error="";
      scheduler_error="";
      downstream_error="";
      valid=false;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || snapshot_time<=0)
        {
         validation_error="Diagnostics snapshot identity is invalid.";
         return(false);
        }

      if(trading_gate_open &&
         (!recovery_gate_open ||
          !portfolio_gate_open ||
          !lifecycle_gate_open ||
          !health_gate_open ||
          !risk_gate_open ||
          !execution_gate_open))
        {
         validation_error=
            "Diagnostics snapshot reports an unsafe trading-gate state.";
         return(false);
        }

      if(running && !initialized)
        {
         validation_error=
            "Diagnostics snapshot reports running without initialization.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Final cumulative Phase 26 integration validation.                |
//+------------------------------------------------------------------+
struct SFTSFinalIntegrationValidation
  {
   datetime validation_time;

   bool configuration_valid;
   bool dependency_graph_valid;
   bool initialization_valid;
   bool scheduler_valid;
   bool runtime_routing_valid;
   bool market_analysis_valid;
   bool downstream_valid;
   bool visualization_valid;
   bool performance_valid;
   bool shutdown_state_valid;
   bool capital_safety_valid;

   bool ready_for_runtime;
   bool ready_for_trading;
   bool successful;
   bool valid;

   int checks_passed;
   int checks_failed;

   string message;
   string error_message;

   void Reset()
     {
      validation_time=0;

      configuration_valid=false;
      dependency_graph_valid=false;
      initialization_valid=false;
      scheduler_valid=false;
      runtime_routing_valid=false;
      market_analysis_valid=false;
      downstream_valid=false;
      visualization_valid=false;
      performance_valid=false;
      shutdown_state_valid=false;
      capital_safety_valid=false;

      ready_for_runtime=false;
      ready_for_trading=false;
      successful=false;
      valid=false;

      checks_passed=0;
      checks_failed=0;

      message="";
      error_message="";
     }

   void RegisterCheck(const bool passed)
     {
      if(passed)
         checks_passed++;
      else
         checks_failed++;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         validation_time<=0 ||
         checks_passed+checks_failed<=0)
        {
         validation_error=
            "Final Integration validation identity is invalid.";
         return(false);
        }

      if(successful &&
         (checks_failed!=0 ||
          !configuration_valid ||
          !dependency_graph_valid ||
          !initialization_valid ||
          !scheduler_valid ||
          !capital_safety_valid))
        {
         validation_error=
            "Successful final validation contains failed mandatory checks.";
         return(false);
        }

      if(ready_for_trading &&
         (!ready_for_runtime ||
          !scheduler_valid ||
          !market_analysis_valid ||
          !downstream_valid ||
          !capital_safety_valid))
        {
         validation_error=
            "Trading readiness is inconsistent with mandatory runtime checks.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Phase 27.6.3 - end-to-end FVG snapshot provenance validation.   |
//+------------------------------------------------------------------+
struct SFTSFVGProvenanceValidationSnapshot
  {
   ulong cycle_id;
   ulong confirmation_id;
   ulong entry_candidate_id;
   string authoritative_fingerprint;
   string confirmation_context_fingerprint;
   string confirmation_permit_fingerprint;
   string confirmation_audit_fingerprint;
   string entry_permit_fingerprint;
   string entry_evidence_fingerprint;
   bool confirmation_context_valid;
   bool confirmation_permit_valid;
   bool confirmation_audit_valid;
   bool entry_permit_required;
   bool entry_permit_valid;
   bool entry_evidence_required;
   bool entry_evidence_valid;
   bool fingerprints_match;
   bool successful;
   bool valid;
   string message;

   void Reset()
     {
      cycle_id=0;
      confirmation_id=0;
      entry_candidate_id=0;
      authoritative_fingerprint="";
      confirmation_context_fingerprint="";
      confirmation_permit_fingerprint="";
      confirmation_audit_fingerprint="";
      entry_permit_fingerprint="";
      entry_evidence_fingerprint="";
      confirmation_context_valid=false;
      confirmation_permit_valid=false;
      confirmation_audit_valid=false;
      entry_permit_required=false;
      entry_permit_valid=false;
      entry_evidence_required=false;
      entry_evidence_valid=false;
      fingerprints_match=false;
      successful=false;
      valid=false;
      message="";
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid || cycle_id==0 || confirmation_id==0 ||
         StringLen(authoritative_fingerprint)==0 ||
         !confirmation_context_valid ||
         !confirmation_permit_valid ||
         !confirmation_audit_valid)
        {
         error_message="Core FVG provenance validation state is incomplete.";
         return(false);
        }

      if(entry_permit_required && !entry_permit_valid)
        {
         error_message="Required Entry scheduling permit lacks valid FVG provenance.";
         return(false);
        }

      if(entry_evidence_required && !entry_evidence_valid)
        {
         error_message="Required Entry evidence lacks valid FVG provenance.";
         return(false);
        }

      if(!fingerprints_match || !successful)
        {
         error_message="FVG snapshot fingerprints do not match end to end.";
         return(false);
        }

      return(true);
     }
  };

class CFTSSystemIntegrationEngine
  {
private:
   // Core infrastructure.
   CFTSLogger                     m_logger;
   CFTSErrorHandler               m_error_handler;
   CFTSPerformanceMonitor         m_performance_monitor;
   CFTSEventBus                   m_event_bus;
   CFTSModuleManager              m_module_manager;
   CFTSRuntimeContext             m_runtime_context;

   // Part 6H single-use scheduling authority.
   CFTSConfirmationEntrySchedulingCoordinator
      m_confirmation_entry_scheduler;

   SFTSConfirmationSchedulePermit
      m_latest_confirmation_schedule_permit;

   SFTSEntrySchedulePermit
      m_latest_entry_schedule_permit;

   SFTSConfirmationScheduledEvaluationAudit
      m_latest_confirmation_schedule_audit;

   SFTSEntryScheduledEvaluationAudit
      m_latest_entry_schedule_audit;

   bool m_scheduler_configured;
   bool m_scheduler_initialized;
   bool m_scheduler_running;
   bool m_confirmation_scheduler_bound;
   bool m_entry_scheduler_bound;
   ulong m_latest_scheduled_cycle_id;
   string m_scheduler_last_error;

   // Part 6H-F.2 deterministic dependency registry.
   SFTSIntegrationDependencyRecord
      m_dependency_records[FTS_DEPENDENCY_NODE_COUNT];

   SFTSIntegrationDependencyAudit
      m_latest_dependency_audit;

   bool m_dependency_graph_built;
   bool m_dependency_graph_valid;
   string m_dependency_last_error;


   SFTSRuntimeRouteAudit m_active_runtime_route;
   SFTSRuntimeRouteAudit m_latest_runtime_route;
   SFTSRuntimeRouteStatistics m_runtime_route_statistics;
   ulong m_next_runtime_route_id;
   ulong m_last_runtime_event_key;
   bool m_runtime_route_active;
   string m_runtime_route_last_error;

   SFTSDownstreamStateAudit m_latest_downstream_audit;
   ulong m_next_downstream_audit_id;
   ulong m_downstream_failures;
   string m_downstream_last_error;

   SFTSIntegrationDiagnosticsSnapshot m_latest_diagnostics_snapshot;
   bool m_shutdown_in_progress;
   bool m_shutdown_completed;
   string m_shutdown_last_error;

   SFTSFinalIntegrationValidation m_latest_final_validation;
   // Market-analysis engines.
   CFTSMarketDataEngine           m_market_data_engine;
   CFTSTimeframeEngine            m_timeframe_engine;
   CFTSIndicatorEngine            m_indicator_engine;
   CFTSMarketStructureEngine      m_market_structure_engine;
   CFTSLiquidityEngine            m_liquidity_engine;
   CFTSOrderBlockEngine           m_order_block_engine;
   CFTSFairValueGapEngine         m_fair_value_gap_engine;
   CFTSMarketContextEngine        m_market_context_engine;
   CFTSConfirmationEngine         m_confirmation_engine;

   // Trading engines.
   CFTSEntryEngine                m_entry_engine;
   CFTSRiskManagementEngine       m_risk_engine;
   CFTSTradeExecutionEngine       m_execution_engine;
   CFTSBrokerPositionSnapshotAuthority m_broker_position_snapshot_authority;
   CFTSDurablePersistenceFoundation m_durable_persistence_foundation;

   CFTSCapitalStatePersistence     m_capital_state_persistence;

   CFTSExecutionLifecycleCoordinator
      m_execution_lifecycle_coordinator;

   // Downstream trade-state engines.
   CFTSPositionManagementEngine   m_position_management_engine;
   CFTSTradeLifecycleEngine       m_trade_lifecycle_engine;
   CFTSPortfolioEngine            m_portfolio_engine;
   CFTSRecoveryEngine             m_recovery_engine;
   CFTSAnalyticsEngine            m_analytics_engine;

   // Offline-only engine.
   CFTSOptimizationEngine         m_optimization_engine;

   // Read-only trader-facing visualization engine.
   CFTSVisualizationEngine        m_visualization_engine;
   CFTSVisualizationSnapshotCoordinator m_visualization_snapshot_coordinator;

   SFTSVisualizationDashboardResult
      m_latest_visualization_dashboard_result;

   SFTSVisualizationTradePlanResult
      m_latest_visualization_trade_plan_result;

   SFTSVisualizationPositionResult
      m_latest_visualization_position_result;

   SFTSVisualizationPositionSnapshot
      m_latest_visualization_position_snapshot;
      
   SFTSEffectivePolicySnapshot m_effective_policy;
   CFTSEffectivePolicyBuilder  m_effective_policy_builder;

   ulong m_last_visualized_position_id;
   ulong m_last_visualized_lifecycle_id;
   datetime m_last_visualized_position_update_time;
   double m_last_visualized_position_volume;
   double m_last_visualized_position_stop_loss;
   int m_last_visualized_partial_close_count;
   bool m_last_visualized_position_closed;

   SFTSVisualizationMarketAnalysisResult
      m_latest_visualization_market_analysis_result;

   bool m_visualization_configured;
   bool m_visualization_initialized;
   bool m_visualization_running;
   bool m_visualization_operational;

   string m_visualization_last_error;

   // Downstream initialization coordinator from Part 1.
   CFTSDownstreamLifecycleCoordinator
      m_downstream_lifecycle_coordinator;

   CFTSRuntimeEventCoordinator
      m_runtime_event_coordinator;

   // Phase 26 Part 6A - analytical lifecycle coordinator.
   CFTSMarketAnalysisLifecycleCoordinator
      m_market_analysis_lifecycle_coordinator;

   CFTSMarketAnalysisRuntimeCoordinator
      m_market_analysis_runtime_coordinator;

   SFTSMarketAnalysisCycleResult
      m_latest_market_analysis_cycle;

   // Phase 26 Correction Pass #2: authoritative startup market-sync state.
   datetime m_initial_sync_last_attempted_bar;
   bool     m_initial_sync_retryable_failure;
   bool     m_initial_sync_terminal_failure;
   string   m_initial_sync_last_error;

   // Discovery Item D9 (docs/institutional-roadmap/00-MASTER-ROADMAP.md): throttle for the recurring
   // "Initial closed-bar synchronization retry" log -- without this it re-logs every timer tick for
   // as long as the underlying visualization failure persists (the runaway per-tick logging D9
   // identified), since retry_allowed stays true on every tick for a retryable failure.
   datetime m_initial_sync_retry_last_logged;

   CFTSEntryRuntimeCoordinator
      m_entry_runtime_coordinator;

   SFTSEntryRuntimeResult
      m_latest_entry_runtime_result;

   CFTSRiskRuntimeCoordinator
      m_risk_runtime_coordinator;

   SFTSRiskRuntimeResult
      m_latest_risk_runtime_result;

   CFTSExecutionRuntimeCoordinator
      m_execution_runtime_coordinator;

   SFTSExecutionRuntimeResult
      m_latest_execution_runtime_result;

   // VIS-C1-005: persisted read-only projection snapshot of the standing pending order. The per-cycle
   // runtime results (entry candidate, risk decision, execution runtime result) are all overwritten
   // every cycle, so none of them persists the live pending order. This snapshot is captured once at
   // order placement (gated on pending_placed) and is NOT touched by later no-op cycles, letting the
   // dashboard project the pending order authoritatively until it is superseded/filled. No trading
   // calculation is performed against these fields -- projection only.
   bool                     m_active_pending_valid;
   ulong                    m_active_pending_candidate_id;
   ENUM_FTS_ENTRY_DIRECTION m_active_pending_direction;
   double                   m_active_pending_entry;
   double                   m_active_pending_stop_loss;
   double                   m_active_pending_take_profit;
   double                   m_active_pending_volume;
   double                   m_pending_dashboard_risk_percent;

   // Amendment 40 (ENTRY-ORDER-LIFECYCLE-GAP.md §1-2/§3.5): the broker order ticket for the
   // standing pending order, captured alongside the projection fields above. Unlike those fields
   // this one IS consumed by a trading path -- RefreshStandingCandidates() needs it to know which
   // broker order to cancel when the candidate it belongs to internally expires.
   ulong                    m_active_pending_order_ticket;

   // PGM-26 Phase 06 (F-009): cancel retry-exhaustion escalation telemetry.
   // Counted so the surfaced condition is auditable; log throttled to one line
   // per window while the flagged state persists across cycles.
   ulong                    m_cancel_escalation_count;
   datetime                 m_cancel_escalation_last_log_time;

   CFTSPositionManagementRuntimeCoordinator
      m_position_runtime_coordinator;

   SFTSPositionManagementRuntimeResult
      m_latest_position_runtime_result;

   CFTSTradeLifecycleRuntimeCoordinator
      m_trade_lifecycle_runtime_coordinator;

   SFTSTradeLifecycleRuntimeResult
      m_latest_trade_lifecycle_runtime_result;

   CFTSPortfolioRuntimeCoordinator
      m_portfolio_runtime_coordinator;

   SFTSPortfolioRuntimeResult
      m_latest_portfolio_runtime_result;

   CFTSRecoveryRuntimeCoordinator
      m_recovery_runtime_coordinator;

   SFTSRecoveryRuntimeResult
      m_latest_recovery_runtime_result;

   CFTSAnalyticsRuntimeCoordinator
      m_analytics_runtime_coordinator;

   SFTSAnalyticsRuntimeResult
      m_latest_analytics_runtime_result;

   bool m_entry_gate_open;
   bool m_risk_gate_open;
   bool m_execution_gate_open;

   // Integration state.
   SFTSSystemIntegrationConfig
      m_config;

   SFTSSystemIntegrationHealth
      m_health;

   string m_last_health_log_fingerprint;
   datetime m_last_health_log_time;
   datetime m_last_health_heartbeat_time;
   bool m_health_log_initialized;

   SFTSSystemIntegrationStatistics
      m_statistics;

   SFTSIntegrationEngineReadiness
      m_readiness[];

   ENUM_FTS_INTEGRATION_STATE
      m_state;

   ENUM_FTS_INTEGRATION_RESULT
      m_latest_result;

   ulong m_next_operation_id;

   datetime m_configuration_time;
   datetime m_initialization_time;
   datetime m_latest_start_time;
   datetime m_latest_stop_time;
   datetime m_latest_failure_time;
   datetime m_latest_shutdown_time;

   bool m_configured;
   bool m_initialized;
   bool m_running;

   bool m_market_analysis_gate_open;
   bool m_recovery_gate_open;
   bool m_portfolio_gate_open;
   bool m_lifecycle_gate_open;
   bool m_health_gate_open;
   bool m_trading_gate_open;

   bool m_entries_enabled;
   bool m_execution_enabled;
   bool m_position_management_enabled;

   bool m_management_only_mode;
   string m_management_only_reason;

   string m_last_error;

   //+------------------------------------------------------------------+
   //| Map Integration health to Visualization health.                |
   //+------------------------------------------------------------------+
   ENUM_FTS_VISUALIZATION_HEALTH MapVisualizationHealth(
      const ENUM_FTS_INTEGRATION_HEALTH health)
     {
      if(health==FTS_INTEGRATION_HEALTH_HEALTHY)
         return(FTS_VISUALIZATION_HEALTH_HEALTHY);

      if(health==FTS_INTEGRATION_HEALTH_DEGRADED)
         return(FTS_VISUALIZATION_HEALTH_DEGRADED);

      if(health==FTS_INTEGRATION_HEALTH_UNHEALTHY)
         return(FTS_VISUALIZATION_HEALTH_UNHEALTHY);

      return(FTS_VISUALIZATION_HEALTH_UNKNOWN);
     }

   //+------------------------------------------------------------------+
   //| Build current Confirmation dashboard status.                  |
   //+------------------------------------------------------------------+
   string VisualizationConfirmationStatus()
     {
      if(!m_latest_market_analysis_cycle.valid ||
         !m_latest_market_analysis_cycle.confirmation_evaluated ||
         !m_latest_market_analysis_cycle.confirmation.valid)
         return("WAITING");

      SFTSConfirmationResult confirmation=
         m_latest_market_analysis_cycle.confirmation;

      if(confirmation.structural_veto)
         return("STRUCTURAL VETO");

      if(confirmation.buy_confirmed)
         return("BUY CONFIRMED");

      if(confirmation.sell_confirmed)
         return("SELL CONFIRMED");

      if(confirmation.threshold_passed)
         return("THRESHOLD PASSED");

      return("NO CONFIRMATION");
     }

   //+------------------------------------------------------------------+
   //| Build current Entry dashboard status.                         |
   //+------------------------------------------------------------------+
   string VisualizationEntryStatus()
     {
      if(!m_latest_entry_runtime_result.valid)
         return("WAITING");

      if(m_latest_entry_runtime_result.duplicate_suppressed)
         return("DUPLICATE SUPPRESSED");

      if(m_latest_entry_runtime_result.no_actionable_setup)
         return("NO SETUP");

      if(m_latest_entry_runtime_result.candidate_generated &&
         m_latest_entry_runtime_result.candidate.valid)
        {
         if(m_latest_entry_runtime_result.candidate.expired)
            return("EXPIRED");

         if(m_latest_entry_runtime_result.candidate.rejected)
            return("REJECTED");

         return("CANDIDATE ACTIVE");
        }

      return("WAITING");
     }

   //+------------------------------------------------------------------+
   //| Build current Risk dashboard status.                          |
   //+------------------------------------------------------------------+
   string VisualizationRiskStatus()
     {
      if(!m_latest_risk_runtime_result.valid)
         return("WAITING");

      if(m_latest_risk_runtime_result.approved)
         return("APPROVED");

      if(m_latest_risk_runtime_result.vetoed)
         return("VETOED");

      if(m_latest_risk_runtime_result.rejected)
         return("REJECTED");

      if(m_latest_risk_runtime_result.no_risk_evaluation_required)
         return("NOT REQUIRED");

      return("PENDING");
     }

   //+------------------------------------------------------------------+
   //| Build current execution dashboard status.                     |
   //+------------------------------------------------------------------+
   string VisualizationExecutionStatus()
     {
      if(!m_latest_execution_runtime_result.valid)
         return("WAITING");

      if(m_latest_execution_runtime_result.filled)
         return("FILLED");

      if(m_latest_execution_runtime_result.partially_filled)
         return("PARTIAL FILL");

      if(m_latest_execution_runtime_result.pending_placed)
         return("PENDING PLACED");

      if(m_latest_execution_runtime_result.order_accepted)
         return("ACCEPTED");

      if(m_latest_execution_runtime_result.broker_rejected)
         return("BROKER REJECTED");

      if(m_latest_execution_runtime_result.duplicate_suppressed)
         return("DUPLICATE SUPPRESSED");

      if(m_latest_execution_runtime_result.no_execution_required)
         return("NOT REQUIRED");

      return("PENDING");
     }

   //+------------------------------------------------------------------+
   //| Populate one dashboard target from the candidate target array.  |
   //+------------------------------------------------------------------+
   double VisualizationTargetPrice(
      SFTSEntryCandidate &candidate,
      const int target_index)
     {
      if(target_index<0 ||
         target_index>=FTS_VISUALIZATION_MAX_TAKE_PROFITS ||
         !candidate.take_profit.valid)
         return(0.0);

      SFTSEntryTakeProfitTarget target=
         candidate.take_profit.targets[target_index];

      if(!target.enabled ||
         !target.valid ||
         !MathIsValidNumber(target.target_price) ||
         target.target_price<=0.0)
         return(0.0);

      return(target.target_price);
     }

   //+------------------------------------------------------------------+
   //| Resolve a display R-multiple from authoritative candidate data. |
   //+------------------------------------------------------------------+
   double VisualizationRMultiple(
      SFTSEntryCandidate &candidate)
     {
      if(!candidate.entry_price.valid ||
         !candidate.stop_loss.valid ||
         !MathIsValidNumber(candidate.entry_price.calculated_price) ||
         !MathIsValidNumber(candidate.stop_loss.calculated_price))
         return(0.0);

      const double entry_price=
         candidate.entry_price.calculated_price;

      const double stop_price=
         candidate.stop_loss.calculated_price;

      const double risk_distance=
         MathAbs(
            entry_price-
            stop_price);

      if(risk_distance<=0.0)
         return(0.0);

      // Prefer the authoritative target contract's risk/reward ratio.
      if(candidate.take_profit.valid)
        {
         for(int index=0;
             index<FTS_VISUALIZATION_MAX_TAKE_PROFITS;
             index++)
           {
            SFTSEntryTakeProfitTarget target=
               candidate.take_profit.targets[index];

            if(!target.enabled ||
               !target.valid)
               continue;

            if(MathIsValidNumber(target.risk_reward_ratio) &&
               target.risk_reward_ratio>0.0)
               return(target.risk_reward_ratio);

            if(MathIsValidNumber(target.target_price) &&
               target.target_price>0.0)
              {
               const double reward_distance=
                  MathAbs(
                     target.target_price-
                     entry_price);

               if(reward_distance>0.0)
                  return(
                     reward_distance/
                     risk_distance);
              }
           }
        }

      return(0.0);
     }

   //+------------------------------------------------------------------+
   //| Resolve approved position volume from the latest Risk decision. |
   //+------------------------------------------------------------------+
   double VisualizationApprovedVolume(
      const ulong candidate_id)
     {
      if(!m_latest_risk_runtime_result.valid ||
         !m_latest_risk_runtime_result.successful ||
         !m_latest_risk_runtime_result.decision_generated ||
         !m_latest_risk_runtime_result.decision.valid ||
         m_latest_risk_runtime_result.decision.candidate_id!=candidate_id ||
         !m_latest_risk_runtime_result.decision.position_size.valid)
         return(0.0);

      const double volume=
         m_latest_risk_runtime_result.decision.position_size.normalized_volume;

      if(!MathIsValidNumber(volume) ||
         volume<=0.0)
         return(0.0);

      return(volume);
     }

   //+------------------------------------------------------------------+
   //| Resolve approved risk percentage from the latest Risk decision. |
   //+------------------------------------------------------------------+
   double VisualizationApprovedRiskPercent(
      const ulong candidate_id)
     {
      if(!m_latest_risk_runtime_result.valid ||
         !m_latest_risk_runtime_result.successful ||
         !m_latest_risk_runtime_result.decision_generated ||
         !m_latest_risk_runtime_result.decision.valid ||
         m_latest_risk_runtime_result.decision.candidate_id!=candidate_id ||
         !m_latest_risk_runtime_result.decision.risk_budget.valid)
         return(0.0);

      const double risk_percent=
         m_latest_risk_runtime_result.decision.risk_budget.approved_risk_percent;

      if(!MathIsValidNumber(risk_percent) ||
         risk_percent<=0.0)
         return(0.0);

      return(
         MathMin(
            100.0,
            risk_percent));
     }

   //+------------------------------------------------------------------+
   //| Build the dashboard adapter from authoritative runtime state.   |
   //+------------------------------------------------------------------+
   bool BuildVisualizationRuntimeStatus(
      SFTSVisualizationRuntimeStatus &status,
      string &error_message)
     {
      status.Reset();
      error_message="";

      SFTSSystemIntegrationHealth health;
      health.Reset();

      if(!GetHealth(health,error_message))
         return(false);

      status.symbol=m_config.symbol;
      status.timeframe=m_config.chart_timeframe;
      status.system_state=FTSIntegrationStateToString(health.state);
      status.health=MapVisualizationHealth(health.health);
      status.evaluation_time=
         health.evaluation_time>0 ?
         health.evaluation_time :
         FTSIntegrationSafeCurrentTime();

      status.required_engine_count=health.required_engine_count;
      status.healthy_engine_count=health.healthy_engine_count;
      status.degraded_engine_count=health.degraded_engine_count;
      status.unhealthy_engine_count=health.unhealthy_engine_count;

      status.optional_engine_count=
         health.optional_engine_count;

      status.optional_unhealthy_engine_count=
         health.optional_unhealthy_engine_count;

      status.optional_not_required_engine_count=
         health.optional_not_required_engine_count;

      status.engine_health_alert=
         health.unhealthy_engine_count>0 ?
         health.first_required_unhealthy_engine :
         health.degraded_engine_count>0 ?
         "REQUIRED DEGRADED" :
         health.optional_unhealthy_engine_count>0 ?
         health.first_optional_unhealthy_engine :
         health.optional_degraded_engine_count>0 ?
         "OPTIONAL DEGRADED" :
         "ALL REQUIRED HEALTHY";

      status.engine_health_detail=
         health.engine_health_summary;

      status.configured=health.configured;
      status.initialized=health.initialized;
      status.running=health.running;
      status.operational=health.operational;

      status.terminal_connected=health.terminal_connected;
      status.symbol_synchronized=health.symbol_synchronized;
      status.terminal_trade_allowed=health.terminal_trade_allowed;
      status.mql_trade_allowed=health.mql_trade_allowed;

      status.market_analysis_gate_open=m_market_analysis_gate_open;
      status.entry_gate_open=m_entry_gate_open;
      status.risk_gate_open=m_risk_gate_open;
      status.execution_gate_open=m_execution_gate_open;
      status.recovery_gate_open=m_recovery_gate_open;
      status.portfolio_gate_open=m_portfolio_gate_open;
      status.lifecycle_gate_open=m_lifecycle_gate_open;
      status.health_gate_open=m_health_gate_open;
      status.trading_gate_open=m_trading_gate_open;

      status.entries_enabled=m_entries_enabled;
      status.execution_enabled=m_execution_enabled;
      status.position_management_enabled=m_position_management_enabled;

      status.analytics_enabled=m_config.enable_analytics;
      status.ai_runtime_enabled=false;

      MqlTick tick;
      ZeroMemory(tick);

      if(SymbolInfoTick(m_config.symbol,tick))
        {
         const double point=SymbolInfoDouble(m_config.symbol,SYMBOL_POINT);

         if(point>0.0 &&
            MathIsValidNumber(point) &&
            tick.ask>=tick.bid)
            status.current_spread_points=(tick.ask-tick.bid)/point;
        }

      status.market_snapshot_available=
         m_latest_visualization_market_analysis_result.valid &&
         m_latest_visualization_market_analysis_result.successful;

      status.market_bias=
         MapVisualizationTrend(
            m_latest_market_analysis_cycle.primary_trend);

      status.structure_marker_count=
         m_latest_visualization_market_analysis_result.structure_markers_rendered;

      status.liquidity_level_count=
         m_latest_visualization_market_analysis_result.liquidity_levels_rendered;

      status.order_block_count=
         m_latest_visualization_market_analysis_result.order_blocks_rendered;

      status.confirmation_status=
         VisualizationConfirmationStatus();

      status.entry_status=
         VisualizationEntryStatus();

      status.risk_status=
         VisualizationRiskStatus();

      status.execution_status=
         VisualizationExecutionStatus();

      status.active_candidate_id=0;
      status.displayed_direction=
         FTS_VISUALIZATION_DIRECTION_NONE;

      status.displayed_entry_price=0.0;
      status.displayed_stop_loss_price=0.0;
      status.displayed_take_profit_price=0.0;
      status.displayed_take_profit_2_price=0.0;
      status.displayed_take_profit_3_price=0.0;

      status.displayed_position_volume=0.0;
      status.displayed_risk_percent=0.0;
      status.displayed_r_multiple=0.0;

      if(m_latest_entry_runtime_result.valid &&
         m_latest_entry_runtime_result.candidate_generated &&
         m_latest_entry_runtime_result.candidate.valid)
        {
         SFTSEntryCandidate candidate=
            m_latest_entry_runtime_result.candidate;

         status.active_candidate_id=
            candidate.candidate_id;

         status.displayed_direction=
            MapVisualizationTradeDirection(
               candidate.direction);

         if(candidate.entry_price.valid &&
            MathIsValidNumber(candidate.entry_price.calculated_price) &&
            candidate.entry_price.calculated_price>0.0)
            status.displayed_entry_price=
               candidate.entry_price.calculated_price;

         if(candidate.stop_loss.valid &&
            MathIsValidNumber(candidate.stop_loss.calculated_price) &&
            candidate.stop_loss.calculated_price>0.0)
            status.displayed_stop_loss_price=
               candidate.stop_loss.calculated_price;

         status.displayed_take_profit_price=
            VisualizationTargetPrice(
               candidate,
               0);

         status.displayed_take_profit_2_price=
            VisualizationTargetPrice(
               candidate,
               1);

         status.displayed_take_profit_3_price=
            VisualizationTargetPrice(
               candidate,
               2);

         status.displayed_position_volume=
            VisualizationApprovedVolume(
               candidate.candidate_id);

         status.displayed_risk_percent=
            VisualizationApprovedRiskPercent(
               candidate.candidate_id);

         // VIS-C1-001: the approved-plan risk % is authoritative for the active candidate (a
         // risk-approved pending plan), so mark it available for the dashboard to display. Projection
         // only -- reads the already-computed value; no risk calculation is performed here.
         // (position_volume_available / floating_profit_available intentionally left to the open-position
         // path -- an unfilled pending LIMIT has no position to display.)
         status.risk_percent_available=
            (status.displayed_risk_percent>0.0);

         status.displayed_r_multiple=
            VisualizationRMultiple(
               candidate);
        }

      // VIS-C1-005: while a broker order placed on a PRIOR cycle is still pending, project THAT
      // standing order authoritatively. The per-cycle entry candidate above can reflect a later,
      // un-actioned candidate that would otherwise mask the live pending order and blank the
      // dashboard TRADE/RISK cards. Sourced read-only from the Execution committed record's intent
      // (entry/SL/TP/direction/volume/candidate_id) -- no trading calculation is performed here.
      // (An open position, when reached, is handled by the executed-position snapshot path and takes
      // over from this pending projection.)
      if(m_active_pending_valid &&
         m_active_pending_volume>0.0)
        {
         status.active_candidate_id=m_active_pending_candidate_id;
         status.displayed_direction=
            MapVisualizationTradeDirection(m_active_pending_direction);
         status.displayed_entry_price=m_active_pending_entry;
         status.displayed_stop_loss_price=m_active_pending_stop_loss;
         status.displayed_take_profit_price=m_active_pending_take_profit;

         // VIS-C1-006: keep the footer entry/risk status strings consistent with the TRADE/RISK cards
         // while an order is standing. The per-cycle helpers reset to NO SETUP / NOT REQUIRED once the
         // actionable cycle passes; the standing pending order is a still-active, risk-approved plan
         // (execution_status already reads PENDING PLACED). Projection-only.
         status.entry_status="CANDIDATE ACTIVE";
         status.risk_status="APPROVED";
         status.displayed_position_volume=m_active_pending_volume;

         const double pending_risk_distance=
            MathAbs(m_active_pending_stop_loss-m_active_pending_entry);
         const double pending_reward_distance=
            MathAbs(m_active_pending_entry-m_active_pending_take_profit);
         if(pending_risk_distance>0.0 &&
            MathIsValidNumber(pending_reward_distance/pending_risk_distance))
            status.displayed_r_multiple=
               pending_reward_distance/pending_risk_distance;

         // Risk % from the approved risk decision while it still matches this pending order; if a
         // later cycle has reset the risk runtime result, fall back to the value captured at placement
         // so the pending order's risk stays displayed for the whole pending window (VIS-C1-005).
         double pending_risk_percent=
            VisualizationApprovedRiskPercent(m_active_pending_candidate_id);
         if(pending_risk_percent<=0.0)
            pending_risk_percent=m_pending_dashboard_risk_percent;
         if(pending_risk_percent>0.0)
           {
            status.displayed_risk_percent=pending_risk_percent;
            status.risk_percent_available=true;
           }
        }

      if(status.active_candidate_id>0)
        {
         PrintFormat(
            "[Failure_To_Success] Visualization trade metrics populated | "
            "candidate_id=%I64u | direction=%s | entry=%.*f | sl=%.*f | "
            "tp1=%.*f | tp2=%.*f | tp3=%.*f | volume=%.2f | "
            "risk_percent=%.2f | r_multiple=%.2f",
            status.active_candidate_id,
            status.displayed_direction==
               FTS_VISUALIZATION_DIRECTION_BUY ?
               "BUY" :
               status.displayed_direction==
                  FTS_VISUALIZATION_DIRECTION_SELL ?
                  "SELL" :
                  "NONE",
            (int)SymbolInfoInteger(status.symbol,SYMBOL_DIGITS),
            status.displayed_entry_price,
            (int)SymbolInfoInteger(status.symbol,SYMBOL_DIGITS),
            status.displayed_stop_loss_price,
            (int)SymbolInfoInteger(status.symbol,SYMBOL_DIGITS),
            status.displayed_take_profit_price,
            (int)SymbolInfoInteger(status.symbol,SYMBOL_DIGITS),
            status.displayed_take_profit_2_price,
            (int)SymbolInfoInteger(status.symbol,SYMBOL_DIGITS),
            status.displayed_take_profit_3_price,
            status.displayed_position_volume,
            status.displayed_risk_percent,
            status.displayed_r_multiple);
        }

      status.message=health.message;
      status.last_error=health.last_error;
      status.valid=true;

      string validation_error="";

      if(!status.Validate(validation_error))
        {
         error_message=
            "Visualization runtime status validation failed: "+
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Synchronize Entry, Risk, and trade-plan state from one valid    |
   //| initial closed-bar Confirmation result.                         |
   //|                                                                  |
   //| This startup validation path deliberately stops before broker   |
   //| execution. Attaching or restarting the EA must not independently |
   //| submit an order from historical startup synchronization.        |
   //+------------------------------------------------------------------+
   bool SynchronizeInitialEntryRiskTradePlan(
      SFTSMarketAnalysisCycleResult &cycle,
      string                        &error_message)
     {
      error_message="";

      if(!cycle.valid ||
         !cycle.successful ||
         !cycle.confirmation_evaluated ||
         !cycle.confirmation.valid)
        {
         error_message=
            "Initial Entry/Risk synchronization requires a valid "
            "closed-bar Confirmation result.";

         return(false);
        }

      SFTSEntryRuntimeResult entry_result;
      entry_result.Reset();

      string entry_error="";

      if(!m_entry_runtime_coordinator.ProcessConfirmation(
            cycle.confirmation,
            entry_result,
            entry_error))
        {
         m_latest_entry_runtime_result=entry_result;
         m_entry_gate_open=false;
         RecalculateTradingGate();

         error_message=
            "Initial Entry Candidate processing failed: "+
            entry_error;

         SetReadiness(
            FTS_INTEGRATION_ENGINE_ENTRY,
            true,
            m_entry_engine.IsInitialized(),
            m_entry_engine.IsRunning(),
            false,
            false,
            "Initial Entry Candidate processing failed.",
            error_message);

         return(false);
        }

      m_latest_entry_runtime_result=entry_result;

      m_entry_gate_open=
         m_entry_engine.IsInitialized() &&
         m_entry_engine.IsRunning() &&
         m_entry_engine.IsValid();

      SetReadiness(
         FTS_INTEGRATION_ENGINE_ENTRY,
         true,
         m_entry_engine.IsInitialized(),
         m_entry_engine.IsRunning(),
         m_entry_gate_open,
         m_entry_gate_open,
         entry_result.message,
         m_entry_gate_open ? "" :
            "Entry Engine became non-operational during startup validation.");

      if(!m_entry_gate_open)
        {
         RecalculateTradingGate();
         error_message=
            "Entry Engine is not operational after initial candidate processing.";
         return(false);
        }

      SFTSRiskRuntimeResult risk_result;
      risk_result.Reset();

      string risk_error="";

      if(!m_risk_runtime_coordinator.ProcessCandidate(
            entry_result.candidate,
            cycle.cycle_id,
            m_recovery_gate_open,
            m_portfolio_gate_open,
            m_lifecycle_gate_open,
            m_health_gate_open,
            m_trading_gate_open,
            risk_result,
            risk_error))
        {
         m_latest_risk_runtime_result=risk_result;
         m_risk_gate_open=false;
         RecalculateTradingGate();

         error_message=
            "Initial Risk evaluation failed: "+
            risk_error;

         SetReadiness(
            FTS_INTEGRATION_ENGINE_RISK,
            true,
            m_risk_engine.IsInitialized(),
            m_risk_engine.IsRunning(),
            false,
            false,
            "Initial Risk evaluation failed.",
            error_message);

         return(false);
        }

      m_latest_risk_runtime_result=risk_result;

      m_risk_gate_open=
         m_risk_engine.IsInitialized() &&
         m_risk_engine.IsRunning() &&
         m_risk_engine.IsValid();

      SetReadiness(
         FTS_INTEGRATION_ENGINE_RISK,
         true,
         m_risk_engine.IsInitialized(),
         m_risk_engine.IsRunning(),
         m_risk_gate_open,
         m_risk_gate_open,
         risk_result.message,
         m_risk_gate_open ? "" :
            "Risk Management Engine became non-operational during startup validation.");

      if(risk_result.vetoed ||
         risk_result.rejected)
         m_statistics.capital_safety_vetoes++;

      RecalculateTradingGate();

      string trade_plan_error="";

      if(!RenderLiveTradePlan(
            entry_result,
            risk_result,
            trade_plan_error))
        {
         error_message=
            "Initial Entry/Risk state was calculated but the trade plan "
            "could not be synchronized: "+
            trade_plan_error;

         return(false);
        }

      PrintFormat(
         "[Failure_To_Success] Initial Entry/Risk validation completed | "
         "confirmation_id=%I64u | candidate_generated=%s | "
         "candidate_id=%I64u | actionable=%s | risk_evaluated=%s | "
         "risk_approved=%s | risk_vetoed=%s | risk_rejected=%s | "
         "execution_attempted=false | entry_status=%s | risk_status=%s",
         cycle.confirmation.confirmation_id,
         entry_result.candidate_generated ? "true" : "false",
         entry_result.candidate.candidate_id,
         entry_result.risk_eligible ? "true" : "false",
         risk_result.decision_generated ? "true" : "false",
         risk_result.approved ? "true" : "false",
         risk_result.vetoed ? "true" : "false",
         risk_result.rejected ? "true" : "false",
         VisualizationEntryStatus(),
         VisualizationRiskStatus());

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Classify startup synchronization failures.                      |
   //| Retry only transient MT5/history/indicator warm-up conditions. |
   //+------------------------------------------------------------------+
   bool IsRetryableInitialSynchronizationFailure(const string error_text)
     {
      if(StringLen(error_text)<=0)
         return(false);

      string normalized=error_text;
      StringToLower(normalized);

      return(
         StringFind(normalized,"not ready")>=0 ||
         StringFind(normalized,"barscalculated")>=0 ||
         StringFind(normalized,"history may still be synchronizing")>=0 ||
         StringFind(normalized,"history is not ready")>=0 ||
         StringFind(normalized,"history download")>=0 ||
         StringFind(normalized,"cache warm")>=0 ||
         StringFind(normalized,"cache is not ready")>=0 ||
         StringFind(normalized,"series is not synchronized")>=0 ||
         StringFind(normalized,"latest completed bar is unavailable")>=0 ||
         StringFind(normalized,"insufficient bars")>=0);
     }

   //+------------------------------------------------------------------+
   //| Confirm that the latest authoritative market cycle can grant    |
   //| trading authority. Lifecycle health alone is never sufficient. |
   //+------------------------------------------------------------------+
   bool HasAuthoritativeMarketSynchronization() const
     {
      return(
         m_latest_market_analysis_cycle.valid &&
         m_latest_market_analysis_cycle.successful &&
         m_latest_market_analysis_cycle.requested_closed_bar_time>0 &&
         m_latest_market_analysis_cycle.upstream_analysis_committed &&
         m_latest_market_analysis_cycle.pipeline_audit.valid &&
         m_latest_market_analysis_cycle.pipeline_audit.committed);
     }

   //+------------------------------------------------------------------+
   //| Build the first live market snapshot and validate its Entry,   |
   //| Risk, trade-plan, and dashboard state. Startup synchronization  |
   //| never submits an execution request.                             |
   //+------------------------------------------------------------------+
   bool SynchronizeInitialClosedBarVisualization(
      string &error_message)
     {
      error_message="";

      if(!m_initialized || !m_running)
        {
         error_message="Initial closed-bar visualization synchronization requires a running Integration Engine.";
         return(false);
        }

      if(!m_visualization_operational ||
         !m_visualization_engine.AttemptRecovery())
        {
         error_message="Visualization Engine is not operational.";
         return(false);
        }

      ENUM_TIMEFRAMES timeframe=m_config.chart_timeframe;
      if(timeframe==PERIOD_CURRENT)
         timeframe=(ENUM_TIMEFRAMES)Period();

      if(timeframe==PERIOD_CURRENT)
        {
         error_message="Unable to resolve the startup visualization timeframe.";
         return(false);
        }

      const datetime latest_closed_bar_time=
         iTime(m_config.symbol,timeframe,1);

      if(latest_closed_bar_time<=0)
        {
         error_message=StringFormat(
            "Latest completed bar is unavailable for %s %s. History may still be synchronizing.",
            m_config.symbol,
            EnumToString(timeframe));
         m_initial_sync_retryable_failure=true;
         m_initial_sync_terminal_failure=false;
         m_initial_sync_last_error=error_message;
         return(false);
        }

      // Idempotency: never re-run a completed or deterministic-failure
      // pipeline for the same closed bar. A transient warm-up failure may
      // retry because its external dependency can become ready.
      if(HasAuthoritativeMarketSynchronization() &&
         m_latest_market_analysis_cycle.requested_closed_bar_time==latest_closed_bar_time)
         return(true);

      if(m_initial_sync_last_attempted_bar==latest_closed_bar_time &&
         m_initial_sync_terminal_failure)
        {
         error_message=m_initial_sync_last_error;
         return(false);
        }

      SFTSMarketAnalysisCycleResult cycle;
      cycle.Reset();
      string analysis_error="";

      m_initial_sync_last_attempted_bar=latest_closed_bar_time;

      if(!m_market_analysis_runtime_coordinator.ProcessClosedBar(
            latest_closed_bar_time,
            cycle,
            analysis_error))
        {
         m_latest_market_analysis_cycle=cycle;
         m_market_analysis_gate_open=false;

         error_message=
            "Initial completed-bar analysis failed: "+analysis_error;

         m_initial_sync_retryable_failure=
            IsRetryableInitialSynchronizationFailure(analysis_error);
         m_initial_sync_terminal_failure=
            !m_initial_sync_retryable_failure;
         m_initial_sync_last_error=error_message;

         RecalculateTradingGate();
         return(false);
        }

      m_initial_sync_retryable_failure=false;
      m_initial_sync_terminal_failure=false;
      m_initial_sync_last_error="";
      m_latest_market_analysis_cycle=cycle;
      m_market_analysis_gate_open=
         cycle.successful &&
         cycle.valid &&
         cycle.upstream_analysis_committed &&
         cycle.pipeline_audit.valid &&
         cycle.pipeline_audit.committed &&
         m_market_analysis_lifecycle_coordinator.IsOperational();

      RecalculateTradingGate();

      string render_error="";
      if(!RenderLiveMarketAnalysis(cycle,render_error))
        {
         error_message=
            "Initial market-analysis snapshot was calculated but could not be rendered: "+
            render_error;
         return(false);
        }

      string decision_sync_error="";

      if(!SynchronizeInitialEntryRiskTradePlan(
            cycle,
            decision_sync_error))
        {
         error_message=
            "Initial market snapshot was rendered but Entry/Risk "
            "synchronization failed: "+
            decision_sync_error;

         return(false);
        }

      string dashboard_error="";

      if(!RefreshVisualizationDashboard(
            dashboard_error))
        {
         error_message=
            "Initial market, Entry, and Risk state were synchronized but "
            "the dashboard refresh failed: "+
            dashboard_error;

         return(false);
        }

      PrintFormat(
         "[Failure_To_Success] Initial dashboard synchronization completed | "
         "confirmation=%s | entry=%s | risk=%s | execution=%s | "
         "candidate_id=%I64u | trade_plan_candidate=%I64u",
         VisualizationConfirmationStatus(),
         VisualizationEntryStatus(),
         VisualizationRiskStatus(),
         VisualizationExecutionStatus(),
         m_latest_entry_runtime_result.candidate.candidate_id,
         m_latest_visualization_trade_plan_result.candidate_id);

      m_visualization_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure Visualization.                                       |
   //+------------------------------------------------------------------+
   bool ConfigureVisualization(
      string &error_message)
     {
      error_message="";

      SFTSVisualizationConfig configuration;
      configuration.SetDefaults(ChartID(),0);

      configuration.object_prefix="FTS_VIS";
      configuration.configuration_name=
         "Failure_To_Success_Runtime_Visualization";
      // Dashboard geometry: corner/x/y are operator-wired; width/height stay fixed
      // (deferred -- their input bounds conflict with the engine's own clamp bounds).
      configuration.dashboard_corner=m_config.visualization_dashboard_corner;
      configuration.dashboard_x=m_config.visualization_dashboard_x;
      configuration.dashboard_y=m_config.visualization_dashboard_y;
      configuration.dashboard_width=300;
      configuration.dashboard_height=455;
      configuration.dashboard_padding=m_config.visualization_dashboard_padding;
      configuration.dashboard_row_gap=m_config.visualization_dashboard_row_gap;
      configuration.dashboard_section_gap=m_config.visualization_dashboard_section_gap;
      configuration.font_name=m_config.visualization_dashboard_font_name;
      configuration.font_size=m_config.visualization_dashboard_font_size;
      configuration.default_line_width=m_config.visualization_line_width;
      configuration.delete_objects_on_stop=false;
      configuration.delete_objects_on_shutdown=true;
      configuration.redraw_after_update=true;
      configuration.selectable_objects=false;
      configuration.hidden_objects=true;
      configuration.background_objects=false;
      configuration.order_block_diagnostic_mode=
         m_config.visualization_order_block_diagnostic_mode;
      configuration.show_historical_order_blocks=
         m_config.visualization_show_historical_order_blocks;
      configuration.show_mitigated_order_blocks=
         m_config.visualization_show_mitigated_order_blocks;
      configuration.recent_order_block_limit=
         m_config.visualization_recent_order_block_limit;
      configuration.order_block_opacity_percent=
         m_config.visualization_order_block_opacity_percent;
      configuration.mitigated_order_block_opacity_percent=
         m_config.visualization_mitigated_order_block_opacity_percent;
      configuration.bullish_order_block_color=
         m_config.visualization_bullish_order_block_color;
      configuration.bearish_order_block_color=
         m_config.visualization_bearish_order_block_color;

      // Structure display.
      configuration.show_historical_structure=
         m_config.visualization_show_historical_structure;
      configuration.show_raw_swing_labels=
         m_config.visualization_show_raw_swing_labels;
      configuration.recent_structure_marker_limit=
         m_config.visualization_recent_structure_marker_limit;
      configuration.recent_structure_break_limit=
         m_config.visualization_recent_structure_break_limit;

      // Liquidity display.
      configuration.show_historical_liquidity=
         m_config.visualization_show_historical_liquidity;
      configuration.show_swept_liquidity=
         m_config.visualization_show_swept_liquidity;
      configuration.show_expired_liquidity=
         m_config.visualization_show_expired_liquidity;
      configuration.recent_liquidity_zone_limit=
         m_config.visualization_recent_liquidity_zone_limit;
      configuration.liquidity_opacity_percent=
         m_config.visualization_liquidity_opacity_percent;

      // Fair Value Gap display.
      configuration.show_historical_fair_value_gaps=
         m_config.visualization_show_historical_fair_value_gaps;
      configuration.show_mitigated_fair_value_gaps=
         m_config.visualization_show_mitigated_fair_value_gaps;
      configuration.recent_fair_value_gap_limit=
         m_config.visualization_recent_fair_value_gap_limit;
      configuration.fair_value_gap_opacity_percent=
         m_config.visualization_fair_value_gap_opacity_percent;
      configuration.mitigated_fair_value_gap_opacity_percent=
         m_config.visualization_mitigated_fair_value_gap_opacity_percent;

      // Zone / trade-plan palette.
      configuration.bullish_fvg_color=
         m_config.visualization_bullish_fvg_color;
      configuration.bearish_fvg_color=
         m_config.visualization_bearish_fvg_color;
      configuration.liquidity_buy_side_color=
         m_config.visualization_liquidity_buy_side_color;
      configuration.liquidity_sell_side_color=
         m_config.visualization_liquidity_sell_side_color;
      configuration.entry_line_color=
         m_config.visualization_entry_line_color;
      configuration.stop_loss_line_color=
         m_config.visualization_stop_loss_line_color;
      configuration.take_profit_1_color=
         m_config.visualization_take_profit_1_color;
      configuration.take_profit_2_color=
         m_config.visualization_take_profit_2_color;
      configuration.take_profit_3_color=
         m_config.visualization_take_profit_3_color;

      // Zone opacity.
      configuration.risk_zone_opacity_percent=
         m_config.visualization_risk_zone_opacity_percent;
      configuration.reward_zone_opacity_percent=
         m_config.visualization_reward_zone_opacity_percent;

      // Trade-plan display.
      configuration.show_pending_trade_plans=
         m_config.visualization_show_pending_trade_plans;
      configuration.show_vetoed_trade_plans=
         m_config.visualization_show_vetoed_trade_plans;
      configuration.show_trade_plan_metrics=
         m_config.visualization_show_trade_plan_metrics;
      configuration.trade_plan_extension_bars=
         m_config.visualization_trade_plan_extension_bars;
      configuration.trade_plan_label_offset_points=
         m_config.visualization_trade_plan_label_offset_points;

      configuration.valid=true;

      if(!m_visualization_engine.Configure(configuration,error_message))
        {
         m_visualization_configured=false;
         m_visualization_last_error=error_message;
         return(false);
        }

      m_visualization_configured=true;
      m_visualization_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize Visualization.                                      |
   //+------------------------------------------------------------------+
   bool InitializeVisualization(
      string &error_message)
     {
      error_message="";

      if(!m_visualization_configured)
        {
         error_message="Visualization Engine is not configured.";
         return(false);
        }

      if(!m_visualization_engine.Initialize(error_message))
        {
         m_visualization_initialized=false;
         m_visualization_last_error=error_message;
         return(false);
        }

      if(!m_visualization_snapshot_coordinator.Initialize(error_message))
        {
         string renderer_shutdown_error="";
         m_visualization_engine.Shutdown(renderer_shutdown_error);
         m_visualization_initialized=false;
         m_visualization_last_error=error_message;
         return(false);
        }

      m_visualization_initialized=true;
      m_visualization_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start Visualization. The initial synchronization publishes the |
   //| first committed snapshot before drawing provenance-bound UI.    |
   //+------------------------------------------------------------------+
   bool StartVisualization(
      string &error_message)
     {
      error_message="";

      if(!m_visualization_initialized)
        {
         error_message="Visualization Engine is not initialized.";
         return(false);
        }

      if(!m_visualization_engine.Start(error_message))
        {
         m_visualization_running=false;
         m_visualization_operational=false;
         m_visualization_last_error=error_message;
         return(false);
        }

      m_visualization_running=true;
      m_visualization_operational=
         m_visualization_engine.IsOperational();

      // Dashboard rendering requires provenance from a coordinator-
      // committed market snapshot. No snapshot exists on first startup;
      // SynchronizeInitialClosedBarVisualization() runs immediately after
      // this method, publishes that snapshot, and refreshes the dashboard.
      // Treat renderer startup itself as successful here so the required
      // publication can occur.
      m_visualization_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop Visualization.                                            |
   //+------------------------------------------------------------------+
   bool StopVisualization(
      string &error_message)
     {
      error_message="";

      if(!m_visualization_initialized)
         return(true);

      if(!m_visualization_engine.Stop(error_message))
        {
         m_visualization_last_error=error_message;
         return(false);
        }

      m_visualization_snapshot_coordinator.Stop();

      m_visualization_running=false;
      m_visualization_operational=false;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shutdown Visualization.                                        |
   //+------------------------------------------------------------------+
   bool ShutdownVisualization(
      string &error_message)
     {
      error_message="";

      if(!m_visualization_configured &&
         !m_visualization_initialized)
         return(true);

      if(!m_visualization_engine.Shutdown(error_message))
        {
         m_visualization_last_error=error_message;
         return(false);
        }

      m_visualization_snapshot_coordinator.Stop();

      m_visualization_configured=false;
      m_visualization_initialized=false;
      m_visualization_running=false;
      m_visualization_operational=false;
      m_visualization_last_error="";

      m_latest_visualization_dashboard_result.Reset();
      m_latest_visualization_trade_plan_result.Reset();
      ResetPositionVisualizationState();
      m_latest_visualization_market_analysis_result.Reset();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append one component error.                                     |
   //+------------------------------------------------------------------+
   void AppendComponentError(
      string       &aggregate_error,
      const string  component_name,
      const string  component_error)
     {
      if(StringLen(component_error)==0)
         return;

      if(StringLen(aggregate_error)>0)
         aggregate_error+=" ";

      aggregate_error+=
         component_name+
         ": "+
         component_error;
     }

   bool RuntimeRouteRequiresScheduler(
      const ENUM_FTS_RUNTIME_ROUTE route) const
     {
      return(route==FTS_RUNTIME_ROUTE_CLOSED_BAR ||
             route==FTS_RUNTIME_ROUTE_TRADE_TRANSACTION);
     }

   ulong BuildRuntimeEventKey(
      const ENUM_FTS_RUNTIME_ROUTE route,
      const datetime event_time,
      const ulong primary_identity,
      const ulong secondary_identity) const
     {
      ulong key=1469598103934665603;
      key^=(ulong)route; key*=1099511628211;
      key^=(ulong)event_time; key*=1099511628211;
      key^=primary_identity; key*=1099511628211;
      key^=secondary_identity; key*=1099511628211;
      return(key);
     }

   bool BeginRuntimeRoute(
      const ENUM_FTS_RUNTIME_ROUTE route,
      const ENUM_FTS_INTEGRATION_EVENT_SOURCE source,
      const datetime event_time,
      const ulong primary_identity,
      const ulong secondary_identity,
      const string event_key_text,
      string &error_message)
     {
      error_message="";

      if(m_runtime_route_active)
        {
         error_message="A prior Integration runtime route is still active.";
         return(false);
        }

      const bool scheduler_required=RuntimeRouteRequiresScheduler(route);
      const bool scheduler_operational=
         m_scheduler_configured &&
         m_scheduler_initialized &&
         m_scheduler_running &&
         m_confirmation_entry_scheduler.IsRunning();

      if(scheduler_required && !scheduler_operational)
        {
         m_runtime_route_statistics.scheduler_rejections++;
         error_message=
            "Scheduler-required runtime event rejected because the "
            "Confirmation/Entry scheduler is not operational.";
         return(false);
        }

      const ulong event_key=
         BuildRuntimeEventKey(route,event_time,primary_identity,secondary_identity);

      if(event_key!=0 && event_key==m_last_runtime_event_key)
        {
         m_runtime_route_statistics.duplicate_routes++;
         m_latest_runtime_route.Reset();
         m_latest_runtime_route.route_id=m_next_runtime_route_id++;
         m_latest_runtime_route.route=route;
         m_latest_runtime_route.source=source;
         m_latest_runtime_route.accepted_time=FTSIntegrationSafeCurrentTime();
         m_latest_runtime_route.completed_time=m_latest_runtime_route.accepted_time;
         m_latest_runtime_route.scheduler_required=scheduler_required;
         m_latest_runtime_route.scheduler_operational=scheduler_operational;
         m_latest_runtime_route.accepted=true;
         m_latest_runtime_route.duplicate_suppressed=true;
         m_latest_runtime_route.completed=true;
         m_latest_runtime_route.successful=true;
         m_latest_runtime_route.event_key=event_key_text;
         m_latest_runtime_route.message="Duplicate runtime event route suppressed.";
         m_latest_runtime_route.valid=true;
         return(true);
        }

      m_active_runtime_route.Reset();
      m_active_runtime_route.route_id=m_next_runtime_route_id++;
      m_active_runtime_route.route=route;
      m_active_runtime_route.source=source;
      m_active_runtime_route.accepted_time=FTSIntegrationSafeCurrentTime();
      m_active_runtime_route.scheduler_required=scheduler_required;
      m_active_runtime_route.scheduler_operational=scheduler_operational;
      m_active_runtime_route.accepted=true;
      m_active_runtime_route.event_key=event_key_text;
      m_active_runtime_route.valid=true;
      m_last_runtime_event_key=event_key;
      m_runtime_route_active=true;
      m_runtime_route_statistics.accepted_routes++;

      if(route==FTS_RUNTIME_ROUTE_TICK) m_runtime_route_statistics.tick_routes++;
      else if(route==FTS_RUNTIME_ROUTE_CLOSED_BAR) m_runtime_route_statistics.closed_bar_routes++;
      else if(route==FTS_RUNTIME_ROUTE_TIMER) m_runtime_route_statistics.timer_routes++;
      else if(route==FTS_RUNTIME_ROUTE_TRADE_TRANSACTION) m_runtime_route_statistics.transaction_routes++;

      return(true);
     }

   void CompleteRuntimeRoute(const string message,const ulong scheduled_cycle_id=0)
     {
      if(!m_runtime_route_active) return;
      m_active_runtime_route.completed_time=FTSIntegrationSafeCurrentTime();
      m_active_runtime_route.completed=true;
      m_active_runtime_route.successful=true;
      m_active_runtime_route.failed_closed=false;
      m_active_runtime_route.scheduled_cycle_id=scheduled_cycle_id;
      m_active_runtime_route.message=message;
      m_active_runtime_route.valid=true;
      m_latest_runtime_route=m_active_runtime_route;
      m_runtime_route_statistics.completed_routes++;
      m_active_runtime_route.Reset();
      m_runtime_route_active=false;
     }

   void FailRuntimeRoute(const string error_message)
     {
      if(!m_runtime_route_active) return;
      m_active_runtime_route.completed_time=FTSIntegrationSafeCurrentTime();
      m_active_runtime_route.completed=true;
      m_active_runtime_route.successful=false;
      m_active_runtime_route.failed_closed=true;
      m_active_runtime_route.message="Runtime route failed closed.";
      m_active_runtime_route.error_message=error_message;
      m_active_runtime_route.valid=true;
      m_latest_runtime_route=m_active_runtime_route;
      m_runtime_route_statistics.failed_routes++;
      m_active_runtime_route.Reset();
      m_runtime_route_active=false;
     }

   void BeginDownstreamAudit(
      const bool broker_transaction_route,
      const bool timer_maintenance_route,
      const bool tick_position_route,
      const ulong deal,
      const ulong order,
      const ulong position)
     {
      m_latest_downstream_audit.Reset();
      m_latest_downstream_audit.audit_id=
         m_next_downstream_audit_id++;

      if(m_next_downstream_audit_id==0)
         m_next_downstream_audit_id=1;

      m_latest_downstream_audit.transaction_deal=deal;
      m_latest_downstream_audit.transaction_order=order;
      m_latest_downstream_audit.transaction_position=position;
      m_latest_downstream_audit.started_time=
         FTSIntegrationSafeCurrentTime();
      m_latest_downstream_audit.broker_transaction_route=
         broker_transaction_route;
      m_latest_downstream_audit.timer_maintenance_route=
         timer_maintenance_route;
      m_latest_downstream_audit.tick_position_route=
         tick_position_route;
      m_latest_downstream_audit.valid=true;
      m_downstream_last_error="";
     }

   void CaptureDownstreamGateState()
     {
      m_latest_downstream_audit.recovery_gate_open=
         m_recovery_gate_open;
      m_latest_downstream_audit.portfolio_gate_open=
         m_portfolio_gate_open;
      m_latest_downstream_audit.lifecycle_gate_open=
         m_lifecycle_gate_open;
      m_latest_downstream_audit.health_gate_open=
         m_health_gate_open;
      m_latest_downstream_audit.trading_gate_open=
         m_trading_gate_open;
     }

   bool CompleteDownstreamAudit(
      const string message,
      string &error_message)
     {
      error_message="";
      m_latest_downstream_audit.completed_time=
         FTSIntegrationSafeCurrentTime();
      m_latest_downstream_audit.failed_closed=false;
      m_latest_downstream_audit.successful=true;
      m_latest_downstream_audit.message=message;
      m_latest_downstream_audit.error_message="";
      m_latest_downstream_audit.valid=true;

      CaptureDownstreamGateState();

      string validation_error="";
      if(!m_latest_downstream_audit.Validate(validation_error))
        {
         m_latest_downstream_audit.successful=false;
         m_latest_downstream_audit.failed_closed=true;
         m_latest_downstream_audit.error_message=validation_error;
         m_downstream_failures++;
         m_downstream_last_error=validation_error;
         error_message=validation_error;
         return(false);
        }

      m_downstream_last_error="";
      return(true);
     }

   void FailDownstreamAudit(const string error_message)
     {
      if(!m_latest_downstream_audit.valid)
         return;

      m_latest_downstream_audit.completed_time=
         FTSIntegrationSafeCurrentTime();
      m_latest_downstream_audit.successful=false;
      m_latest_downstream_audit.failed_closed=true;
      m_latest_downstream_audit.error_message=error_message;
      m_latest_downstream_audit.message=
         "Downstream state reconciliation failed closed.";

      CaptureDownstreamGateState();

      m_downstream_failures++;
      m_downstream_last_error=error_message;
     }

   double SafeAverageMicroseconds(
      const ulong cumulative_value,
      const ulong sample_count) const
     {
      if(sample_count==0)
         return(0.0);

      return((double)cumulative_value/(double)sample_count);
     }

   bool BuildDiagnosticsSnapshot(
      SFTSIntegrationDiagnosticsSnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();
      error_message="";

      snapshot.snapshot_time=FTSIntegrationSafeCurrentTime();
      snapshot.state=m_state;
      snapshot.latest_result=m_latest_result;

      snapshot.configured=m_configured;
      snapshot.initialized=m_initialized;
      snapshot.running=m_running;
      snapshot.operational=
         m_initialized &&
         m_running &&
         m_health_gate_open;

      snapshot.scheduler_operational=
         m_scheduler_configured &&
         m_scheduler_initialized &&
         m_scheduler_running &&
         m_confirmation_entry_scheduler.IsRunning();

      snapshot.visualization_operational=
         m_visualization_operational &&
         m_visualization_engine.IsOperational();

      snapshot.market_analysis_gate_open=m_market_analysis_gate_open;
      snapshot.entry_gate_open=m_entry_gate_open;
      snapshot.risk_gate_open=m_risk_gate_open;
      snapshot.execution_gate_open=m_execution_gate_open;
      snapshot.recovery_gate_open=m_recovery_gate_open;
      snapshot.portfolio_gate_open=m_portfolio_gate_open;
      snapshot.lifecycle_gate_open=m_lifecycle_gate_open;
      snapshot.health_gate_open=m_health_gate_open;
      snapshot.trading_gate_open=m_trading_gate_open;

      snapshot.tick_events=m_statistics.tick_events;
      snapshot.new_bar_events=m_statistics.new_bar_events;
      snapshot.timer_events=m_statistics.timer_events;
      snapshot.trade_transaction_events=
         m_statistics.trade_transaction_events;
      snapshot.duplicate_events_suppressed=
         m_statistics.duplicate_events_suppressed;
      snapshot.capital_safety_vetoes=
         m_statistics.capital_safety_vetoes;
      snapshot.scheduling_failures=
         m_statistics.scheduling_failures;
      snapshot.downstream_failures=
         m_downstream_failures;

      snapshot.average_tick_microseconds=
         SafeAverageMicroseconds(
            m_statistics.cumulative_tick_microseconds,
            m_statistics.tick_events);

      snapshot.average_new_bar_microseconds=
         SafeAverageMicroseconds(
            m_statistics.cumulative_new_bar_microseconds,
            m_statistics.new_bar_events);

      snapshot.average_timer_microseconds=
         SafeAverageMicroseconds(
            m_statistics.cumulative_timer_microseconds,
            m_statistics.timer_events);

      snapshot.maximum_tick_microseconds=
         m_statistics.maximum_tick_microseconds;
      snapshot.maximum_new_bar_microseconds=
         m_statistics.maximum_new_bar_microseconds;
      snapshot.maximum_timer_microseconds=
         m_statistics.maximum_timer_microseconds;

      snapshot.latest_analysis_cycle_id=
         m_latest_market_analysis_cycle.cycle_id;
      snapshot.latest_scheduled_cycle_id=
         m_latest_scheduled_cycle_id;

      snapshot.latest_confirmation_permit_state=
         m_latest_confirmation_schedule_permit.valid ?
         m_latest_confirmation_schedule_permit.state :
         FTS_SCHEDULE_PERMIT_NONE;

      snapshot.latest_entry_permit_state=
         m_latest_entry_schedule_permit.valid ?
         m_latest_entry_schedule_permit.state :
         FTS_SCHEDULE_PERMIT_NONE;

      snapshot.latest_runtime_route_valid=
         m_latest_runtime_route.valid;
      snapshot.latest_downstream_audit_valid=
         m_latest_downstream_audit.valid;

      snapshot.last_error=m_last_error;
      snapshot.visualization_error=m_visualization_last_error;
      snapshot.scheduler_error=m_scheduler_last_error;
      snapshot.downstream_error=m_downstream_last_error;
      snapshot.valid=true;

      string validation_error="";
      if(!snapshot.Validate(validation_error))
        {
         error_message=validation_error;
         snapshot.valid=false;
         return(false);
        }

      m_latest_diagnostics_snapshot=snapshot;
      return(true);
     }

   void ResetObservabilityState()
     {
      m_latest_runtime_route.Reset();
      m_runtime_route_statistics.Reset();
      m_latest_downstream_audit.Reset();
      m_latest_diagnostics_snapshot.Reset();
      m_latest_final_validation.Reset();
      m_runtime_route_active=false;
      m_runtime_route_last_error="";
      m_downstream_last_error="";
      m_visualization_last_error="";
      m_management_only_mode=false;
      m_management_only_reason="";
     }







   //+------------------------------------------------------------------+
   //| Build the final cumulative Phase 26 validation report.         |
   //+------------------------------------------------------------------+
   bool BuildFinalIntegrationValidation(
      SFTSFinalIntegrationValidation &report,
      string &error_message)
     {
      report.Reset();
      error_message="";

      report.validation_time=
         FTSIntegrationSafeCurrentTime();

      string configuration_error="";
      report.configuration_valid=
         m_configured &&
         m_config.Validate(configuration_error);
      report.RegisterCheck(report.configuration_valid);

      report.dependency_graph_valid=
         m_dependency_graph_built &&
         m_dependency_graph_valid;
      report.RegisterCheck(report.dependency_graph_valid);

      report.initialization_valid=
         !m_initialized ||
         (m_configured &&
          m_state!=FTS_INTEGRATION_STATE_FAILED);
      report.RegisterCheck(report.initialization_valid);

      report.scheduler_valid=
         !m_initialized ||
         (m_scheduler_configured &&
          m_scheduler_initialized &&
          (!m_running ||
           (m_scheduler_running &&
            m_confirmation_entry_scheduler.IsRunning())));
      report.RegisterCheck(report.scheduler_valid);

      report.runtime_routing_valid=
         !m_runtime_route_active;
      report.RegisterCheck(report.runtime_routing_valid);

      report.market_analysis_valid=
         !m_running ||
         (m_market_analysis_lifecycle_coordinator.IsOperational() &&
          (!m_market_analysis_gate_open ||
           (m_latest_market_analysis_cycle.valid &&
            m_latest_market_analysis_cycle.upstream_analysis_committed)));
      report.RegisterCheck(report.market_analysis_valid);

      report.downstream_valid=
         !m_running ||
         (m_position_management_engine.IsRunning() &&
          m_trade_lifecycle_engine.IsRunning() &&
          m_portfolio_engine.IsRunning() &&
          m_recovery_engine.IsRunning());
      report.RegisterCheck(report.downstream_valid);

      report.visualization_valid=
         !m_visualization_configured ||
         !m_running ||
         (m_visualization_operational &&
          m_visualization_engine.IsOperational());
      report.RegisterCheck(report.visualization_valid);

      report.performance_valid=true;
      report.RegisterCheck(report.performance_valid);

      report.shutdown_state_valid=
         !(m_shutdown_in_progress &&
           m_shutdown_completed);
      report.RegisterCheck(report.shutdown_state_valid);

      report.capital_safety_valid=
         !m_trading_gate_open ||
         (m_recovery_gate_open &&
          m_portfolio_gate_open &&
          m_lifecycle_gate_open &&
          m_health_gate_open &&
          m_risk_gate_open &&
          m_execution_gate_open &&
          m_entries_enabled &&
          m_execution_enabled);
      report.RegisterCheck(report.capital_safety_valid);

      report.ready_for_runtime=
         report.configuration_valid &&
         report.dependency_graph_valid &&
         report.initialization_valid &&
         report.scheduler_valid &&
         report.runtime_routing_valid &&
         report.downstream_valid &&
         report.shutdown_state_valid &&
         report.capital_safety_valid;

      report.ready_for_trading=
         report.ready_for_runtime &&
         m_running &&
         report.market_analysis_valid &&
         report.visualization_valid &&
         m_trading_gate_open;

      report.successful=
         report.checks_failed==0;
      report.valid=true;

      report.message=
         StringFormat(
            "Final Integration validation: passed=%d failed=%d runtime_ready=%s trading_ready=%s.",
            report.checks_passed,
            report.checks_failed,
            report.ready_for_runtime ? "true" : "false",
            report.ready_for_trading ? "true" : "false");

      if(!report.configuration_valid &&
         StringLen(configuration_error)>0)
         report.error_message=configuration_error;

      string report_error="";
      if(!report.Validate(report_error))
        {
         report.successful=false;
         report.error_message=report_error;
         error_message=report_error;
         return(false);
        }

      m_latest_final_validation=report;

      if(!report.successful)
        {
         error_message=
            StringLen(report.error_message)>0 ?
            report.error_message :
            report.message;
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Record one integration failure.                                |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const ENUM_FTS_INTEGRATION_RESULT result,
      const string error_message)
     {
      m_latest_result=
         result;

      m_last_error=
         StringSubstr(
            error_message,
            0,
            FTS_INTEGRATION_MAX_ERROR_LENGTH);

      m_latest_failure_time=
         FTSIntegrationSafeCurrentTime();

      m_statistics.latest_failure_time=
         m_latest_failure_time;

      m_statistics.last_error=
         m_last_error;

      FailRuntimeRoute(m_last_error);

      if(m_latest_downstream_audit.valid &&
         m_latest_downstream_audit.completed_time<=0)
         FailDownstreamAudit(m_last_error);
     }

   //+------------------------------------------------------------------+
   //| Allocate operation identifier.                                 |
   //+------------------------------------------------------------------+
   bool ResolveOperationId(
      ulong  &operation_id,
      string &error_message)
     {
      operation_id=0;
      error_message="";

      if(m_next_operation_id==0)
        {
         error_message=
            "System Integration operation identifier overflow.";

         return(false);
        }

      operation_id=
         m_next_operation_id;

      m_next_operation_id++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Close all capital-sensitive gates.                             |
   //+------------------------------------------------------------------+
   void CloseRuntimeGates()
     {
      m_market_analysis_gate_open=false;
      m_entry_gate_open=false;
      m_risk_gate_open=false;
      m_execution_gate_open=false;
      m_recovery_gate_open=false;
      m_portfolio_gate_open=false;
      m_lifecycle_gate_open=false;
      m_health_gate_open=false;
      m_trading_gate_open=false;

      m_entries_enabled=false;
      m_execution_enabled=false;

      m_position_management_enabled=
         m_config.allow_existing_position_management_when_gated &&
         m_position_management_engine.IsRunning();
     }

   //+------------------------------------------------------------------+
   //| Apply management-only authority after a complete Portfolio     |
   //| refresh returns a genuine capital-safety veto.                 |
   //+------------------------------------------------------------------+
   void ApplyManagementOnlyGates(const string reason)
     {
      m_management_only_mode=true;
      m_management_only_reason=reason;

      m_market_analysis_gate_open=false;
      m_entry_gate_open=false;
      m_risk_gate_open=false;
      m_execution_gate_open=false;

      m_recovery_gate_open=m_recovery_engine.IsRunning();
      m_portfolio_gate_open=m_portfolio_engine.IsRunning();
      m_lifecycle_gate_open=m_trade_lifecycle_engine.IsRunning();

      m_health_gate_open=false;
      m_trading_gate_open=false;
      m_entries_enabled=false;
      m_execution_enabled=false;

      m_position_management_enabled=
         m_config.allow_existing_position_management_when_gated &&
         m_position_management_engine.IsRunning();
     }

   //+------------------------------------------------------------------+
   //| Amendment 40 (ENTRY-ORDER-LIFECYCLE-GAP.md §1-2/§3.5): re-check the standing candidate for
   //| age/OB-invalidation/price-moved-away every closed-bar cycle, independent of whether this
   //| cycle's own confirmation was actionable. CFTSEntryEngine::Evaluate() -- and therefore its
   //| internal expiration re-check -- was previously reachable only from ProcessConfirmation() on
   //| an actionable confirmation, so a standing pending candidate was never re-examined once a
   //| confirmation cluster went quiet (the M15 norm). If the standing candidate genuinely
   //| transitions to expired here, its resting broker order is actively cancelled -- wiring the
   //| refresh alone, without cancellation, would let duplicate detection (which reads
   //| m_candidates[]) treat the zone as free while the original order is still live at the broker,
   //| risking a stacked second pending order in the same zone/direction.
   //|
   //| RefreshActiveCandidates() takes a single flat order_block_still_valid bool applied to the
   //| whole refresh pass, not resolved per-candidate -- consistent with this codebase's existing
   //| single-standing-pending-order design (VIS-C1-005's m_active_pending_* projection is likewise
   //| singular), so this resolves validity for the one tracked standing candidate's order block
   //| only. Best-effort throughout: failures here are logged to m_last_error but never abort the
   //| main tick cycle.
   //+------------------------------------------------------------------+
   void RefreshStandingCandidates()
     {
      bool order_block_still_valid=true;

      if(m_active_pending_valid)
        {
         SFTSEntryCandidate active_candidate;
         active_candidate.Reset();

         bool found=false;
         string candidate_error="";

         const int candidate_count=m_entry_engine.CandidateCount();

         for(int i=0;i<candidate_count;i++)
           {
            SFTSEntryCandidate candidate;
            candidate.Reset();

            if(!m_entry_engine.GetCandidate(i,candidate,candidate_error))
               continue;

            if(candidate.candidate_id==m_active_pending_candidate_id)
              {
               active_candidate=candidate;
               found=true;
               break;
              }
           }

         if(found &&
            active_candidate.confirmation.order_block_id!=0)
           {
            order_block_still_valid=false;

            const int block_count=m_order_block_engine.BlockCount();

            for(int i=0;i<block_count;i++)
              {
               SFTSOrderBlock block;
               block.Reset();
               string block_error="";

               if(!m_order_block_engine.GetBlock(i,block,block_error))
                  continue;

               if(block.order_block_id!=active_candidate.confirmation.order_block_id)
                  continue;

               order_block_still_valid=
                  block.valid &&
                  block.active &&
                  !block.invalidated &&
                  !block.fully_mitigated &&
                  !block.archived &&
                  !block.expired;

               break;
              }
           }
        }

      int refreshed_count=0;
      int expired_count=0;
      string refresh_error="";

      if(!m_entry_engine.RefreshActiveCandidates(
            order_block_still_valid,
            refreshed_count,
            expired_count,
            refresh_error))
        {
         m_last_error=
            "Standing candidate refresh failed (non-fatal): "+refresh_error;
         return;
        }

      if(expired_count<=0 ||
         !m_active_pending_valid ||
         m_active_pending_order_ticket==0)
         return;

      SFTSEntryCandidate refreshed_candidate;
      refreshed_candidate.Reset();

      bool refreshed_found=false;
      string lookup_error="";

      const int refreshed_candidate_count=m_entry_engine.CandidateCount();

      for(int i=0;i<refreshed_candidate_count;i++)
        {
         SFTSEntryCandidate candidate;
         candidate.Reset();

         if(!m_entry_engine.GetCandidate(i,candidate,lookup_error))
            continue;

         if(candidate.candidate_id==m_active_pending_candidate_id)
           {
            refreshed_candidate=candidate;
            refreshed_found=true;
            break;
           }
        }

      if(!refreshed_found ||
         !refreshed_candidate.expired)
         return;

      SFTSExecutionCancelIntent cancel_intent;
      cancel_intent.Reset();

      cancel_intent.intent_id=
         (ulong)FTSIntegrationSafeCurrentTime()*1000+(m_active_pending_candidate_id%1000);
      cancel_intent.candidate_id=m_active_pending_candidate_id;
      cancel_intent.order_ticket=m_active_pending_order_ticket;
      cancel_intent.symbol=m_config.symbol;
      cancel_intent.creation_time=FTSIntegrationSafeCurrentTime();
      cancel_intent.expiration_time=0;
      cancel_intent.valid=true;

      SFTSExecutionCancelResult cancel_result;
      cancel_result.Reset();
      string cancel_error="";

      if(!m_execution_engine.CancelPendingOrder(
            cancel_intent,
            cancel_result,
            cancel_error))
         {
          m_last_error=
             "Standing candidate cancellation failed (non-fatal, order may still be resting at "+
             "broker): "+cancel_error;

          // PGM-26 Phase 06 (F-009): retry exhaustion with the order possibly
          // still resting at the broker must not stay silent divergence. Raise
          // the Position engine's reconciliation flag (fail-closed latch that
          // blocks further management actions), emit a counted, throttled
          // warning naming the ticket, and KEEP the m_active_pending_*
          // projection pinned (early return below) until a later cycle's
          // OrderSelect race check observes the order gone/filled and clears
          // state via the normal already_resolved path.
          if(cancel_result.escalation_required)
            {
             m_cancel_escalation_count++;

             if(m_position_management_engine.IsInitialized())
               {
                string escalation_error="";

                m_position_management_engine.MarkReconciliationRequired(
                   StringFormat(
                      "Pending order %I64u cancellation exhausted %u attempt(s); broker state must be reconciled.",
                      cancel_result.order_ticket,
                      cancel_result.attempts),
                   escalation_error);
               }

             const datetime now_time=FTSIntegrationSafeCurrentTime();

             if(m_cancel_escalation_last_log_time==0 ||
                now_time-m_cancel_escalation_last_log_time>=60)
               {
                m_cancel_escalation_last_log_time=now_time;

                PrintFormat(
                   "[Failure_To_Success] CANCEL ESCALATION | ticket=%I64u | attempts=%u | retcode=%u | "
                   "reconciliation_required=true | projection_pinned=true | escalations=%I64u",
                   cancel_result.order_ticket,
                   cancel_result.attempts,
                   cancel_result.broker_retcode,
                   m_cancel_escalation_count);
               }
            }

          return;
         }

      m_active_pending_valid=false;
      m_active_pending_candidate_id=0;
      m_active_pending_direction=FTS_ENTRY_DIRECTION_NONE;
      m_active_pending_entry=0.0;
      m_active_pending_stop_loss=0.0;
      m_active_pending_take_profit=0.0;
      m_active_pending_volume=0.0;
      m_active_pending_order_ticket=0;
      m_pending_dashboard_risk_percent=0.0;
     }

   //+------------------------------------------------------------------+
   //| Recalculate final trading permission.                           |
   //+------------------------------------------------------------------+
   void RecalculateTradingGate()
     {
      if(m_management_only_mode)
        {
         ApplyManagementOnlyGates(m_management_only_reason);
         return;
        }

      m_trading_gate_open=
         m_initialized &&
         m_running &&
         m_market_analysis_gate_open &&
         m_entry_gate_open &&
         m_risk_gate_open &&
         m_execution_gate_open &&
         m_recovery_gate_open &&
         m_portfolio_gate_open &&
         m_lifecycle_gate_open &&
         m_health_gate_open;

      m_entries_enabled=
         m_trading_gate_open;

      m_execution_enabled=
         m_trading_gate_open &&
         m_execution_gate_open;

      m_position_management_enabled=
         m_position_management_engine.IsRunning() &&
         (m_trading_gate_open ||
          m_config.allow_existing_position_management_when_gated);
     }

   //+------------------------------------------------------------------+
   //| Build one public operation result.                              |
   //+------------------------------------------------------------------+
   void BuildOperationResult(
      const ulong operation_id,
      const ENUM_FTS_INTEGRATION_RESULT result,
      const ENUM_FTS_INTEGRATION_EVENT_SOURCE source,
      const bool successful,
      const bool warning,
      const string message,
      const string error_message,
      const ulong elapsed_microseconds,
      SFTSSystemIntegrationOperationResult &operation_result)
     {
      operation_result.Reset();

      operation_result.operation_id=
         operation_id;

      operation_result.result=
         result;

      operation_result.source=
         source;

      operation_result.operation_time=
         FTSIntegrationSafeCurrentTime();

      operation_result.elapsed_microseconds=
         elapsed_microseconds;

      operation_result.completed=true;
      operation_result.successful=successful;
      operation_result.warning=warning;

      operation_result.trading_gate_open=
         m_trading_gate_open;

      operation_result.recovery_gate_open=
         m_recovery_gate_open;

      operation_result.health_gate_open=
         m_health_gate_open;

      operation_result.duplicate_suppressed=
         result==
         FTS_INTEGRATION_RESULT_DUPLICATE_EVENT;

      operation_result.capital_safety_veto=
         result==
            FTS_INTEGRATION_RESULT_RECOVERY_GATE_CLOSED ||
         result==
            FTS_INTEGRATION_RESULT_HEALTH_GATE_CLOSED ||
         !m_trading_gate_open;

      operation_result.valid=true;
      operation_result.message=message;
      operation_result.error_message=error_message;
     }

   //+------------------------------------------------------------------+
   //| Build readiness registry.                                       |
   //+------------------------------------------------------------------+
   bool BuildReadinessRegistry(
      string &error_message)
     {
      error_message="";

      const int engine_count=
         (int)FTS_INTEGRATION_ENGINE_OPTIMIZATION;

      if(ArrayResize(
            m_readiness,
            engine_count)!=
         engine_count)
        {
         error_message=
            "Unable to allocate System Integration readiness registry.";

         return(false);
        }

      for(int index=0;
          index<engine_count;
          index++)
        {
         m_readiness[index].Reset();

         m_readiness[index].slot=
            (ENUM_FTS_INTEGRATION_ENGINE_SLOT)(index+1);

         m_readiness[index].required=true;
         m_readiness[index].evaluation_time=
            FTSIntegrationSafeCurrentTime();

         m_readiness[index].health=
            FTS_INTEGRATION_HEALTH_UNKNOWN;

         m_readiness[index].message=
            "Engine lifecycle wiring is pending.";
        }

      m_readiness[0].engine_name="RuntimeContext";
      m_readiness[1].engine_name="MarketDataEngine";
      m_readiness[2].engine_name="TimeframeEngine";
      m_readiness[3].engine_name="IndicatorEngine";
      m_readiness[4].engine_name="MarketStructureEngine";
      m_readiness[5].engine_name="LiquidityEngine";
      m_readiness[6].engine_name="OrderBlockEngine";
      m_readiness[7].engine_name="ConfirmationEngine";
      m_readiness[8].engine_name="EntryEngine";
      m_readiness[9].engine_name="RiskManagementEngine";
      m_readiness[10].engine_name="TradeExecutionEngine";
      m_readiness[11].engine_name="PositionManagementEngine";
      m_readiness[12].engine_name="TradeLifecycleEngine";
      m_readiness[13].engine_name="PortfolioEngine";
      m_readiness[14].engine_name="RecoveryEngine";
      m_readiness[15].engine_name="AnalyticsEngine";
      m_readiness[16].engine_name="OptimizationEngine";

      m_readiness[15].required=
         m_config.enable_analytics;

      m_readiness[16].required=false;
      m_readiness[16].health=
         FTS_INTEGRATION_HEALTH_NOT_REQUIRED;
      m_readiness[16].message=
         "Optional Optimization Engine is not required for FTS v1.0 runtime.";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve readiness array index.                                  |
   //+------------------------------------------------------------------+
   int ReadinessIndex(
      const ENUM_FTS_INTEGRATION_ENGINE_SLOT slot)
     {
      const int index=
         (int)slot-1;

      if(index<0 ||
         index>=ArraySize(m_readiness))
         return(-1);

      return(index);
     }

   //+------------------------------------------------------------------+
   //| Update one readiness record.                                    |
   //+------------------------------------------------------------------+
   bool SetReadiness(
      const ENUM_FTS_INTEGRATION_ENGINE_SLOT slot,
      const bool configured,
      const bool initialized,
      const bool running,
      const bool healthy,
      const bool synchronized,
      const string message,
      const string readiness_error)
     {
      const int index=
         ReadinessIndex(slot);

      if(index<0)
         return(false);

      m_readiness[index].configured=
         configured;

      m_readiness[index].initialized=
         initialized;

      m_readiness[index].running=
         running;

      m_readiness[index].healthy=
         healthy;

      m_readiness[index].synchronized=
         synchronized;

      m_readiness[index].operational=
         configured &&
         initialized &&
         running &&
         healthy &&
         (!m_readiness[index].required ||
          synchronized);

      if(!m_readiness[index].required &&
         !configured &&
         !initialized &&
         !running)
         m_readiness[index].health=
            FTS_INTEGRATION_HEALTH_NOT_REQUIRED;
      else
      if(!healthy)
         m_readiness[index].health=
            FTS_INTEGRATION_HEALTH_UNHEALTHY;
      else
      if(m_readiness[index].required &&
         !synchronized)
         m_readiness[index].health=
            FTS_INTEGRATION_HEALTH_DEGRADED;
      else
         m_readiness[index].health=
            FTS_INTEGRATION_HEALTH_HEALTHY;

      m_readiness[index].evaluation_time=
         FTSIntegrationSafeCurrentTime();

      if(m_readiness[index].operational)
         m_readiness[index].last_success_time=
            m_readiness[index].evaluation_time;

      if(!healthy ||
         StringLen(readiness_error)>0)
         m_readiness[index].last_failure_time=
            m_readiness[index].evaluation_time;

      m_readiness[index].message=
         message;

      m_readiness[index].error_message=
         readiness_error;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate terminal prerequisites.                                |
   //+------------------------------------------------------------------+
   bool ValidateRuntimePrerequisites(
      string &error_message)
     {
      error_message="";

      if(m_config.require_terminal_connection &&
         !(bool)TerminalInfoInteger(TERMINAL_CONNECTED) &&
         !(bool)MQLInfoInteger(MQL_TESTER))
        {
         error_message=
            "Terminal connection is required.";

         return(false);
        }

      if(m_config.require_symbol_synchronization &&
         !SymbolIsSynchronized(m_config.symbol))
        {
         error_message=
            "Configured symbol is not synchronized.";

         return(false);
        }

      if(m_config.require_terminal_trade_permission &&
         !(bool)TerminalInfoInteger(TERMINAL_TRADE_ALLOWED))
        {
         error_message=
            "Terminal automated-trading permission is unavailable.";

         return(false);
        }

      if(m_config.require_mql_trade_permission &&
         !(bool)MQLInfoInteger(MQL_TRADE_ALLOWED))
        {
         error_message=
            "MQL automated-trading permission is unavailable.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure Runtime Context.                                      |
   //+------------------------------------------------------------------+
   bool ConfigureRuntimeContext(
      string &error_message)
     {
      error_message="";

      SFTSRuntimeContextConfig configuration;
      configuration.SetDefaults();

      configuration.symbol=
         m_config.symbol;

      configuration.timeframe=
         m_config.chart_timeframe;

      configuration.require_terminal_connection=
         m_config.require_terminal_connection;

      configuration.require_symbol_synchronization=
         m_config.require_symbol_synchronization;

      configuration.require_valid_tick=true;

      configuration.require_trade_permission=
         m_config.require_terminal_trade_permission ||
         m_config.require_mql_trade_permission;

      configuration.refresh_symbol_properties_every_cycle=false;
      configuration.refresh_account_every_cycle=true;
      configuration.refresh_exposure_every_cycle=true;

      configuration.publish_tick_events=false;
      configuration.publish_new_bar_events=false;
      configuration.publish_health_warnings=true;

      configuration.minimum_required_bars=10;
      configuration.stale_tick_seconds=60;

      if(!configuration.Validate(error_message))
         return(false);

      if(!m_runtime_context.Configure(
            configuration,
            GetPointer(m_logger),
            GetPointer(m_error_handler),
            GetPointer(m_performance_monitor),
            GetPointer(m_event_bus),
            error_message))
         return(false);

      SetReadiness(
         FTS_INTEGRATION_ENGINE_RUNTIME_CONTEXT,
         true,
         false,
         false,
         false,
         false,
         "Runtime Context configured.",
         "");

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Roll back Runtime Context.                                      |
   //+------------------------------------------------------------------+
   bool RollbackRuntimeContext(
      string &error_message)
     {
      error_message="";

      bool successful=true;
      string local_error="";

      if(m_runtime_context.IsRunning())
        {
         if(!m_runtime_context.Stop(local_error))
           {
            successful=false;

            AppendComponentError(
               error_message,
               "Runtime Context stop",
               local_error);
           }
        }

      local_error="";

      if(m_runtime_context.IsInitialized())
        {
         if(!m_runtime_context.Shutdown(local_error))
           {
            successful=false;

            AppendComponentError(
               error_message,
               "Runtime Context shutdown",
               local_error);
           }
        }

      SetReadiness(
         FTS_INTEGRATION_ENGINE_RUNTIME_CONTEXT,
         false,
         false,
         false,
         false,
         false,
         "Runtime Context rolled back.",
         successful ? "" : error_message);

      return(successful);
     }

   //+------------------------------------------------------------------+
   //| Initialize the complete Market Analysis subsystem.             |
   //+------------------------------------------------------------------+
   //+------------------------------------------------------------------+
   //| Initialize one dependency record.                              |
   //+------------------------------------------------------------------+
   void ConfigureDependencyRecord(
      const ENUM_FTS_INTEGRATION_DEPENDENCY_NODE node,
      const string name,
      const bool required,
      const ENUM_FTS_INTEGRATION_DEPENDENCY_NODE dependency_1,
      const ENUM_FTS_INTEGRATION_DEPENDENCY_NODE dependency_2,
      const ENUM_FTS_INTEGRATION_DEPENDENCY_NODE dependency_3,
      const ENUM_FTS_INTEGRATION_DEPENDENCY_NODE dependency_4)
     {
      m_dependency_records[(int)node].Reset();
      m_dependency_records[(int)node].node=node;
      m_dependency_records[(int)node].name=name;
      m_dependency_records[(int)node].required=required;

      const ENUM_FTS_INTEGRATION_DEPENDENCY_NODE dependencies[4]=
        {
         dependency_1,
         dependency_2,
         dependency_3,
         dependency_4
        };

      int count=0;

      for(int index=0;index<4;index++)
        {
         if(dependencies[index]==FTS_DEPENDENCY_NODE_NONE)
            continue;

         m_dependency_records[(int)node].dependencies[count]=
            dependencies[index];
         count++;
        }

      m_dependency_records[(int)node].dependency_count=count;
      m_dependency_records[(int)node].configured=true;
      m_dependency_records[(int)node].latest_transition_time=
         FTSIntegrationSafeCurrentTime();
     }

   //+------------------------------------------------------------------+
   //| Build the canonical subsystem initialization graph.             |
   //+------------------------------------------------------------------+
   bool BuildDependencyGraph(
      string &error_message)
     {
      error_message="";

      for(int index=0;
          index<(int)FTS_DEPENDENCY_NODE_COUNT;
          index++)
         m_dependency_records[index].Reset();

      ConfigureDependencyRecord(
         FTS_DEPENDENCY_NODE_RUNTIME_CONTEXT,
         "Runtime Context",
         true,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE);

      ConfigureDependencyRecord(
         FTS_DEPENDENCY_NODE_SCHEDULER,
         "Confirmation/Entry Scheduler",
         true,
         FTS_DEPENDENCY_NODE_RUNTIME_CONTEXT,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE);

      ConfigureDependencyRecord(
         FTS_DEPENDENCY_NODE_MARKET_ANALYSIS,
         "Market Analysis",
         true,
         FTS_DEPENDENCY_NODE_RUNTIME_CONTEXT,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE);

      ConfigureDependencyRecord(
         FTS_DEPENDENCY_NODE_ENTRY,
         "Entry",
         true,
         FTS_DEPENDENCY_NODE_MARKET_ANALYSIS,
         FTS_DEPENDENCY_NODE_SCHEDULER,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE);

      ConfigureDependencyRecord(
         FTS_DEPENDENCY_NODE_RISK,
         "Risk Management",
         true,
         FTS_DEPENDENCY_NODE_ENTRY,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE);

      ConfigureDependencyRecord(
         FTS_DEPENDENCY_NODE_EXECUTION,
         "Trade Execution",
         true,
         FTS_DEPENDENCY_NODE_RISK,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE);

      ConfigureDependencyRecord(
         FTS_DEPENDENCY_NODE_DOWNSTREAM,
         "Position/Lifecycle/Portfolio/Recovery/Analytics",
         true,
         FTS_DEPENDENCY_NODE_EXECUTION,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE);

      ConfigureDependencyRecord(
         FTS_DEPENDENCY_NODE_RUNTIME_EVENTS,
         "Runtime Event Coordinator",
         true,
         FTS_DEPENDENCY_NODE_DOWNSTREAM,
         FTS_DEPENDENCY_NODE_MARKET_ANALYSIS,
         FTS_DEPENDENCY_NODE_ENTRY,
         FTS_DEPENDENCY_NODE_EXECUTION);

      ConfigureDependencyRecord(
         FTS_DEPENDENCY_NODE_VISUALIZATION,
         "Visualization",
         true,
         FTS_DEPENDENCY_NODE_RUNTIME_EVENTS,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE,
         FTS_DEPENDENCY_NODE_NONE);

      m_dependency_graph_built=true;

      if(!ValidateDependencyGraph(error_message))
        {
         m_dependency_graph_valid=false;
         m_dependency_last_error=error_message;
         return(false);
        }

      m_dependency_graph_valid=true;
      m_dependency_last_error="";

      m_active_runtime_route.Reset();
      m_latest_runtime_route.Reset();
      m_runtime_route_statistics.Reset();
      m_next_runtime_route_id=1;
      m_last_runtime_event_key=0;
      m_runtime_route_active=false;
      m_runtime_route_last_error="";

      m_latest_downstream_audit.Reset();
      m_next_downstream_audit_id=1;
      m_downstream_failures=0;
      m_downstream_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Validate graph identity, order, and absence of forward edges.   |
   //+------------------------------------------------------------------+
   bool ValidateDependencyGraph(
      string &error_message)
     {
      error_message="";

      if(!m_dependency_graph_built)
        {
         error_message="Integration dependency graph has not been built.";
         return(false);
        }

      for(int node_index=1;
          node_index<(int)FTS_DEPENDENCY_NODE_COUNT;
          node_index++)
        {
         string record_error="";

         if(!m_dependency_records[node_index].Validate(
               record_error))
           {
            error_message=
               StringFormat(
                  "Dependency record %d is invalid: %s",
                  node_index,
                  record_error);
            return(false);
           }

         for(int dependency_index=0;
             dependency_index<
                m_dependency_records[node_index].dependency_count;
             dependency_index++)
           {
            const int dependency_node=
               (int)m_dependency_records[node_index].
                  dependencies[dependency_index];

            if(dependency_node>=node_index)
              {
               error_message=
                  StringFormat(
                     "Dependency graph contains a forward or cyclic edge: %s -> %s.",
                     m_dependency_records[node_index].name,
                     m_dependency_records[dependency_node].name);
               return(false);
              }
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Set one dependency node lifecycle state.                        |
   //+------------------------------------------------------------------+
   void SetDependencyNodeState(
      const ENUM_FTS_INTEGRATION_DEPENDENCY_NODE node,
      const bool initialized,
      const bool running,
      const bool healthy,
      const bool failed,
      const string error_message)
     {
      if(node<=FTS_DEPENDENCY_NODE_NONE ||
         node>=FTS_DEPENDENCY_NODE_COUNT)
         return;

      SFTSIntegrationDependencyRecord record=
         m_dependency_records[(int)node];

      record.initialized=initialized;
      record.running=running;
      record.healthy=healthy;
      record.failed=failed;
      record.error_message=error_message;
      record.latest_transition_time=
         FTSIntegrationSafeCurrentTime();

      m_dependency_records[(int)node]=record;
     }

   //+------------------------------------------------------------------+
   //| Validate all predecessors before initializing a subsystem.      |
   //+------------------------------------------------------------------+
   bool ValidateDependenciesForNode(
      const ENUM_FTS_INTEGRATION_DEPENDENCY_NODE node,
      string &error_message)
     {
      error_message="";

      if(!m_dependency_graph_built ||
         !m_dependency_graph_valid)
        {
         error_message=
            "Integration dependency graph is unavailable or invalid.";
         return(false);
        }

      if(node<=FTS_DEPENDENCY_NODE_NONE ||
         node>=FTS_DEPENDENCY_NODE_COUNT)
        {
         error_message="Requested dependency node is invalid.";
         return(false);
        }

      const SFTSIntegrationDependencyRecord record=
         m_dependency_records[(int)node];

      for(int index=0;index<record.dependency_count;index++)
        {
         const ENUM_FTS_INTEGRATION_DEPENDENCY_NODE dependency=
            record.dependencies[index];

         const SFTSIntegrationDependencyRecord predecessor=
            m_dependency_records[(int)dependency];

         if(!predecessor.initialized ||
            predecessor.failed ||
            !predecessor.healthy)
           {
            error_message=
               StringFormat(
                  "%s initialization blocked: dependency %s is not initialized and healthy.",
                  record.name,
                  predecessor.name);
            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Create a current dependency-manager audit.                      |
   //+------------------------------------------------------------------+
   bool BuildDependencyAudit(
      SFTSIntegrationDependencyAudit &audit,
      string &error_message)
     {
      audit.Reset();
      error_message="";

      audit.graph_built=m_dependency_graph_built;
      audit.graph_valid=m_dependency_graph_valid;
      audit.initialization_order_valid=m_dependency_graph_valid;
      audit.audit_time=FTSIntegrationSafeCurrentTime();

      for(int index=1;
          index<(int)FTS_DEPENDENCY_NODE_COUNT;
          index++)
        {
         audit.total_nodes++;

         const SFTSIntegrationDependencyRecord record=
            m_dependency_records[index];

         if(record.required)
            audit.required_nodes++;

         if(record.configured)
            audit.configured_nodes++;

         if(record.initialized)
            audit.initialized_nodes++;

         if(record.healthy)
            audit.healthy_nodes++;

         if(record.failed)
            audit.failed_nodes++;
        }

      audit.all_required_initialized=
         audit.required_nodes>0 &&
         audit.initialized_nodes==audit.required_nodes &&
         audit.failed_nodes==0;

      audit.valid=
         audit.graph_built &&
         audit.graph_valid &&
         audit.initialization_order_valid;

      audit.message=
         StringFormat(
            "Dependency audit: total=%d required=%d configured=%d initialized=%d healthy=%d failed=%d.",
            audit.total_nodes,
            audit.required_nodes,
            audit.configured_nodes,
            audit.initialized_nodes,
            audit.healthy_nodes,
            audit.failed_nodes);

      if(!audit.valid)
        {
         error_message=
            "Dependency audit reports an invalid graph.";
         audit.error_message=error_message;
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Fail and reset scheduler/dependency initialization state.       |
   //+------------------------------------------------------------------+
   void RollbackDependencyManagerAfterInitializationFailure(
      const ENUM_FTS_INTEGRATION_DEPENDENCY_NODE failed_node,
      const string failure_message)
     {
      SetDependencyNodeState(
         failed_node,
         false,
         false,
         false,
         true,
         failure_message);

      if(m_scheduler_initialized ||
         m_scheduler_configured)
        {
         m_confirmation_entry_scheduler.Shutdown();
         m_scheduler_configured=false;
         m_scheduler_initialized=false;
         m_scheduler_running=false;
         m_confirmation_scheduler_bound=false;
         m_entry_scheduler_bound=false;
        }

      m_scheduler_last_error=failure_message;
      m_dependency_last_error=failure_message;

      string audit_error="";
      BuildDependencyAudit(
         m_latest_dependency_audit,
         audit_error);
     }

   //+------------------------------------------------------------------+
   //| Configure Part 6H scheduling.                                  |
   //+------------------------------------------------------------------+
   bool ConfigureSchedulingSubsystem(
      string &error_message)
     {
      error_message="";
      m_statistics.scheduling_configuration_attempts++;

      SFTSConfirmationEntrySchedulerConfig configuration;
      configuration.SetDefaults();

      configuration.symbol=m_config.symbol;
      configuration.timeframe=m_config.chart_timeframe;
      configuration.permit_ttl_seconds=
         m_config.scheduling_permit_ttl_seconds;
      configuration.require_context_commit=true;
      configuration.require_order_block_commit=true;
      configuration.require_actionable_confirmation=true;
      configuration.reject_structural_veto=true;
      configuration.retain_terminal_permits=true;

      string validation_error="";
      if(!configuration.Validate(validation_error))
        {
         error_message=
            "Scheduling configuration is invalid: "+
            validation_error;
         m_statistics.scheduling_failures++;
         m_scheduler_last_error=error_message;
         return(false);
        }

      if(!m_confirmation_entry_scheduler.Configure(
            configuration,
            error_message))
        {
         error_message=
            "Scheduling Coordinator configuration failed: "+
            error_message;
         m_statistics.scheduling_failures++;
         m_scheduler_last_error=error_message;
         return(false);
        }

      m_scheduler_configured=true;
      m_scheduler_initialized=false;
      m_scheduler_running=false;
      m_confirmation_scheduler_bound=false;
      m_entry_scheduler_bound=false;
      m_scheduler_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize Part 6H scheduling.                                 |
   //+------------------------------------------------------------------+
   bool InitializeSchedulingSubsystem(
      string &error_message)
     {
      error_message="";
      m_statistics.scheduling_initialization_attempts++;

      if(!m_scheduler_configured)
        {
         error_message="Scheduling Coordinator is not configured.";
         m_statistics.scheduling_failures++;
         m_scheduler_last_error=error_message;
         return(false);
        }

      if(!m_confirmation_entry_scheduler.Initialize(
            error_message))
        {
         error_message=
            "Scheduling Coordinator initialization failed: "+
            error_message;
         m_statistics.scheduling_failures++;
         m_scheduler_last_error=error_message;
         return(false);
        }

      m_scheduler_initialized=true;
      m_scheduler_running=false;
      m_scheduler_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start and bind Part 6H scheduling.                             |
   //+------------------------------------------------------------------+
   bool StartSchedulingSubsystem(
      string &error_message)
     {
      error_message="";
      m_statistics.scheduling_start_attempts++;

      if(!m_scheduler_initialized)
        {
         error_message="Scheduling Coordinator is not initialized.";
         m_statistics.scheduling_failures++;
         m_scheduler_last_error=error_message;
         return(false);
        }

      if(!m_confirmation_entry_scheduler.Start(
            error_message))
        {
         error_message=
            "Scheduling Coordinator start failed: "+
            error_message;
         m_statistics.scheduling_failures++;
         m_scheduler_last_error=error_message;
         return(false);
        }

      m_scheduler_running=
         m_confirmation_entry_scheduler.IsRunning();

      if(!m_scheduler_running)
        {
         error_message=
            "Scheduling Coordinator did not reach RUNNING state.";
         m_statistics.scheduling_failures++;
         m_scheduler_last_error=error_message;
         return(false);
        }

      string confirmation_error="";
      if(!m_confirmation_engine.BindSchedulingCoordinator(
            &m_confirmation_entry_scheduler,
            confirmation_error))
        {
         error_message=
            "Confirmation scheduling binding failed: "+
            confirmation_error;
         m_statistics.scheduling_failures++;
         m_scheduler_last_error=error_message;
         return(false);
        }

      m_confirmation_scheduler_bound=true;

      string entry_error="";
      if(!m_entry_engine.BindSchedulingCoordinator(
            &m_confirmation_entry_scheduler,
            entry_error))
        {
         error_message=
            "Entry scheduling binding failed: "+
            entry_error;
         m_statistics.scheduling_failures++;
         m_scheduler_last_error=error_message;
         return(false);
        }

      m_entry_scheduler_bound=true;
      m_scheduler_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop the running Confirmation/Entry scheduler.                 |
   //+------------------------------------------------------------------+
   bool StopSchedulingSubsystem(
      string &error_message)
     {
      error_message="";

      if(!m_scheduler_running)
         return(true);

      if(!m_confirmation_entry_scheduler.Stop(
            error_message))
        {
         m_scheduler_last_error=
            "Scheduling Coordinator stop failed: "+
            error_message;
         m_statistics.scheduling_failures++;
         return(false);
        }

      m_scheduler_running=false;
      m_confirmation_scheduler_bound=false;
      m_entry_scheduler_bound=false;
      m_scheduler_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset retained scheduling state.                               |
   //+------------------------------------------------------------------+
   void ResetSchedulingState()
     {
      m_latest_confirmation_schedule_permit.Reset();
      m_latest_entry_schedule_permit.Reset();
      m_latest_confirmation_schedule_audit.Reset();
      m_latest_entry_schedule_audit.Reset();

      m_scheduler_configured=false;
      m_scheduler_initialized=false;
      m_scheduler_running=false;
      m_confirmation_scheduler_bound=false;
      m_entry_scheduler_bound=false;
      m_latest_scheduled_cycle_id=0;
      m_scheduler_last_error="";
     }

   bool InitializeMarketAnalysisSubsystem(
      string &error_message)
     {
      error_message="";

      if(!m_market_analysis_lifecycle_coordinator.Initialize(
            m_config.symbol,
            m_config.chart_timeframe,
            m_config.visualization_order_block_diagnostic_mode,
            GetPointer(m_runtime_context),
            GetPointer(m_market_data_engine),
            GetPointer(m_timeframe_engine),
            GetPointer(m_indicator_engine),
            GetPointer(m_market_structure_engine),
            GetPointer(m_liquidity_engine),
            GetPointer(m_order_block_engine),
            GetPointer(m_fair_value_gap_engine),
            GetPointer(m_market_context_engine),
            GetPointer(m_confirmation_engine),
            GetPointer(m_logger),
            GetPointer(m_error_handler),
            GetPointer(m_performance_monitor),
            GetPointer(m_event_bus),
            m_config.operator_signal_policy,
            m_config.operator_policy_provided,
            error_message))
        {
         return(false);
        }

      if(!m_market_analysis_runtime_coordinator.Configure(
            m_config.symbol,
            m_config.chart_timeframe,
            GetPointer(m_market_analysis_lifecycle_coordinator),
            GetPointer(m_market_data_engine),
            GetPointer(m_timeframe_engine),
            GetPointer(m_indicator_engine),
            GetPointer(m_market_structure_engine),
            GetPointer(m_liquidity_engine),
            GetPointer(m_order_block_engine),
            GetPointer(m_fair_value_gap_engine),
            GetPointer(m_market_context_engine),
            GetPointer(m_confirmation_engine),
            GetPointer(m_confirmation_entry_scheduler),
            GetPointer(m_event_bus),
            error_message))
        {
         string rollback_error="";
         m_market_analysis_lifecycle_coordinator.Shutdown(rollback_error);
         AppendComponentError(error_message,"Market Analysis lifecycle rollback",rollback_error);
         return(false);
        }

      const bool initialized=
         m_market_analysis_lifecycle_coordinator.IsInitialized();

      SetReadiness(FTS_INTEGRATION_ENGINE_MARKET_DATA,
                   true,initialized,false,initialized,false,
                   "Market Data initialized; startup pending.",
                   initialized ? "" : "Market Data initialization failed.");

      SetReadiness(FTS_INTEGRATION_ENGINE_TIMEFRAME,
                   true,initialized,false,initialized,false,
                   "Timeframe Engine initialized; startup pending.",
                   initialized ? "" : "Timeframe initialization failed.");

      SetReadiness(FTS_INTEGRATION_ENGINE_INDICATOR,
                   true,initialized,false,initialized,false,
                   "Indicator Engine initialized; startup pending.",
                   initialized ? "" : "Indicator initialization failed.");

      SetReadiness(FTS_INTEGRATION_ENGINE_MARKET_STRUCTURE,
                   true,initialized,false,initialized,false,
                   "Market Structure initialized; startup pending.",
                   initialized ? "" : "Market Structure initialization failed.");

      SetReadiness(FTS_INTEGRATION_ENGINE_LIQUIDITY,
                   true,initialized,false,initialized,false,
                   "Liquidity Engine initialized; startup pending.",
                   initialized ? "" : "Liquidity initialization failed.");

      SetReadiness(FTS_INTEGRATION_ENGINE_ORDER_BLOCK,
                   true,initialized,false,initialized,false,
                   "Order Block Engine initialized; startup pending.",
                   initialized ? "" : "Order Block initialization failed.");

      SetReadiness(FTS_INTEGRATION_ENGINE_CONFIRMATION,
                   true,initialized,false,initialized,false,
                   "Confirmation Engine initialized; startup pending.",
                   initialized ? "" : "Confirmation initialization failed.");

      return(initialized);
     }

   //+------------------------------------------------------------------+
   //| Roll back the complete Market Analysis subsystem.               |
   //+------------------------------------------------------------------+
   bool RollbackMarketAnalysisSubsystem(
      string &error_message)
     {
      error_message="";

      bool successful=true;

      if(m_market_analysis_lifecycle_coordinator.IsRunning() ||
         m_market_analysis_lifecycle_coordinator.IsInitialized() ||
         m_market_analysis_lifecycle_coordinator.IsConfigured())
        {
         if(!m_market_analysis_lifecycle_coordinator.Shutdown(
               error_message))
            successful=false;
        }

      SetReadiness(FTS_INTEGRATION_ENGINE_MARKET_DATA,false,false,false,false,false,
                   "Market Data shut down.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_TIMEFRAME,false,false,false,false,false,
                   "Timeframe Engine shut down.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_INDICATOR,false,false,false,false,false,
                   "Indicator Engine shut down.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_MARKET_STRUCTURE,false,false,false,false,false,
                   "Market Structure shut down.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_LIQUIDITY,false,false,false,false,false,
                   "Liquidity Engine shut down.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_ORDER_BLOCK,false,false,false,false,false,
                   "Order Block Engine shut down.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_CONFIRMATION,false,false,false,false,false,
                   "Confirmation Engine shut down.",successful ? "" : error_message);

      m_market_analysis_gate_open=false;

      return(successful);
     }

   //+------------------------------------------------------------------+
   //| Start the complete Market Analysis subsystem.                   |
   //+------------------------------------------------------------------+
   bool StartMarketAnalysisSubsystem(
      string &error_message)
     {
      error_message="";

      if(!m_market_analysis_lifecycle_coordinator.Start(
            error_message))
        {
         m_market_analysis_gate_open=false;
         return(false);
        }

      const bool operational=
         m_market_analysis_lifecycle_coordinator.IsOperational();

      SetReadiness(FTS_INTEGRATION_ENGINE_MARKET_DATA,true,true,
                   m_market_analysis_lifecycle_coordinator.MarketDataOperational(),
                   m_market_analysis_lifecycle_coordinator.MarketDataOperational(),
                   m_market_analysis_lifecycle_coordinator.MarketDataOperational(),
                   "Market Data running.",
                   m_market_analysis_lifecycle_coordinator.MarketDataOperational() ? "" : "Market Data is not operational.");
      SetReadiness(FTS_INTEGRATION_ENGINE_TIMEFRAME,true,true,
                   m_market_analysis_lifecycle_coordinator.TimeframeOperational(),
                   m_market_analysis_lifecycle_coordinator.TimeframeOperational(),
                   m_market_analysis_lifecycle_coordinator.TimeframeOperational(),
                   "Timeframe Engine running.",
                   m_market_analysis_lifecycle_coordinator.TimeframeOperational() ? "" : "Timeframe Engine is not operational.");
      SetReadiness(FTS_INTEGRATION_ENGINE_INDICATOR,true,true,
                   m_market_analysis_lifecycle_coordinator.IndicatorOperational(),
                   m_market_analysis_lifecycle_coordinator.IndicatorOperational(),
                   m_market_analysis_lifecycle_coordinator.IndicatorOperational(),
                   "Indicator Engine running.",
                   m_market_analysis_lifecycle_coordinator.IndicatorOperational() ? "" : "Indicator Engine is not operational.");
      SetReadiness(FTS_INTEGRATION_ENGINE_MARKET_STRUCTURE,true,true,
                   m_market_analysis_lifecycle_coordinator.StructureOperational(),
                   m_market_analysis_lifecycle_coordinator.StructureOperational(),
                   m_market_analysis_lifecycle_coordinator.StructureOperational(),
                   "Market Structure running.",
                   m_market_analysis_lifecycle_coordinator.StructureOperational() ? "" : "Market Structure is not operational.");
      SetReadiness(FTS_INTEGRATION_ENGINE_LIQUIDITY,true,true,
                   m_market_analysis_lifecycle_coordinator.LiquidityOperational(),
                   m_market_analysis_lifecycle_coordinator.LiquidityOperational(),
                   m_market_analysis_lifecycle_coordinator.LiquidityOperational(),
                   "Liquidity Engine running.",
                   m_market_analysis_lifecycle_coordinator.LiquidityOperational() ? "" : "Liquidity Engine is not operational.");
      SetReadiness(FTS_INTEGRATION_ENGINE_ORDER_BLOCK,true,true,
                   m_market_analysis_lifecycle_coordinator.OrderBlockOperational(),
                   m_market_analysis_lifecycle_coordinator.OrderBlockOperational(),
                   m_market_analysis_lifecycle_coordinator.OrderBlockOperational(),
                   "Order Block Engine running.",
                   m_market_analysis_lifecycle_coordinator.OrderBlockOperational() ? "" : "Order Block Engine is not operational.");
      SetReadiness(FTS_INTEGRATION_ENGINE_CONFIRMATION,true,true,
                   m_market_analysis_lifecycle_coordinator.ConfirmationOperational(),
                   m_market_analysis_lifecycle_coordinator.ConfirmationOperational(),
                   m_market_analysis_lifecycle_coordinator.ConfirmationOperational(),
                   "Confirmation Engine running.",
                   m_market_analysis_lifecycle_coordinator.ConfirmationOperational() ? "" : "Confirmation Engine is not operational.");

      // Engine startup authority is not trading authority. The market-analysis
      // gate opens only after a complete closed-bar pipeline, including
      // committed Part 6G context binding and Confirmation, succeeds.
      m_market_analysis_gate_open=false;

      if(!operational)
        {
         error_message=
            "Market Analysis subsystem started but did not become operational.";
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop the complete Market Analysis subsystem.                    |
   //+------------------------------------------------------------------+
   bool StopMarketAnalysisSubsystem(
      string &error_message)
     {
      error_message="";

      bool successful=true;

      if(m_market_analysis_lifecycle_coordinator.IsRunning())
        {
         if(!m_market_analysis_lifecycle_coordinator.Stop(
               error_message))
            successful=false;
        }

      m_market_analysis_gate_open=false;

      SetReadiness(FTS_INTEGRATION_ENGINE_MARKET_DATA,true,
                   m_market_data_engine.IsInitialized(),false,successful,false,
                   "Market Data stopped.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_TIMEFRAME,true,
                   m_timeframe_engine.IsInitialized(),false,successful,false,
                   "Timeframe Engine stopped.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_INDICATOR,true,
                   m_indicator_engine.IsInitialized(),false,successful,false,
                   "Indicator Engine stopped.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_MARKET_STRUCTURE,true,
                   m_market_structure_engine.IsInitialized(),false,successful,false,
                   "Market Structure stopped.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_LIQUIDITY,true,
                   m_liquidity_engine.IsInitialized(),false,successful,false,
                   "Liquidity Engine stopped.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_ORDER_BLOCK,true,
                   m_order_block_engine.IsInitialized(),false,successful,false,
                   "Order Block Engine stopped.",successful ? "" : error_message);
      SetReadiness(FTS_INTEGRATION_ENGINE_CONFIRMATION,true,
                   m_confirmation_engine.IsInitialized(),false,successful,false,
                   "Confirmation Engine stopped.",successful ? "" : error_message);

      return(successful);
     }

   //+------------------------------------------------------------------+
   //| Initialize Entry subsystem.                                     |
   //+------------------------------------------------------------------+
   bool InitializeEntrySubsystem(string &error_message)
     {
      error_message="";
      SFTSEntryEngineConfig configuration;
      configuration.SetDefaults();

      // Discovery Item D6: minimum_risk_reward is the one Entry field with a verified, same-name,
      // same-concept counterpart in CFTSConfiguration (SignalPolicy.minimum_reward_risk_ratio). Every
      // other Entry field (order/stop/take-profit mechanics, scoring) has no verified CFTSConfiguration
      // counterpart and keeps its SetDefaults() value -- see 00-MASTER-ROADMAP.md, Discovery Item D6.
      if(m_config.operator_policy_provided)
        {
         configuration.minimum_risk_reward=
            m_config.operator_signal_policy.minimum_reward_risk_ratio;

         // Operator-tunable entry-distance cap (InpEntryMaximumDistancePoints -> SignalPolicy ->
         // here). Guarded to a sane floor so a mis-set 0/negative can never disable the safety cap.
         if(m_config.operator_signal_policy.maximum_entry_distance_points>=1)
            configuration.maximum_entry_distance_points=
               m_config.operator_signal_policy.maximum_entry_distance_points;

         // Timeframe-robust cap: effective max distance = multiple x ATR(runtime TF).
         // >=0 accepted (0 disables ATR scaling and falls back to the points cap above);
         // negatives are rejected upstream by SignalPolicy validation.
         if(m_config.operator_signal_policy.maximum_entry_distance_atr_multiple>=0.0)
            configuration.maximum_entry_distance_atr_multiple=
               m_config.operator_signal_policy.maximum_entry_distance_atr_multiple;
        }

      if(!m_entry_engine.Configure(m_config.symbol,
                                   m_config.chart_timeframe,
                                   configuration,
                                   GetPointer(m_runtime_context),
                                   GetPointer(m_confirmation_engine),
                                   GetPointer(m_logger),
                                   GetPointer(m_error_handler),
                                   GetPointer(m_performance_monitor),
                                   GetPointer(m_event_bus),
                                   error_message))
         return(false);

      if(!m_entry_engine.Initialize(error_message))
        {
         string rollback_error="";
         m_entry_engine.Shutdown(rollback_error);
         AppendComponentError(error_message,"Entry rollback",rollback_error);
         return(false);
        }

      if(!m_entry_runtime_coordinator.Configure(GetPointer(m_entry_engine),error_message))
        {
         string rollback_error="";
         m_entry_engine.Shutdown(rollback_error);
         AppendComponentError(error_message,"Entry rollback",rollback_error);
         return(false);
        }

      const bool valid=m_entry_engine.IsInitialized() && m_entry_engine.IsValid();
      SetReadiness(FTS_INTEGRATION_ENGINE_ENTRY,true,true,false,valid,false,
                   "Entry Engine initialized; startup pending.",
                   valid ? "" : "Entry Engine did not reach a valid initialized state.");
      return(valid);
     }

   bool StartEntrySubsystem(string &error_message)
     {
      error_message="";
      if(!m_entry_engine.Start(error_message))
        {
         m_entry_gate_open=false;
         return(false);
        }
      const bool operational=m_entry_engine.IsInitialized() &&
                             m_entry_engine.IsRunning() &&
                             m_entry_engine.IsValid() &&
                             m_entry_runtime_coordinator.IsConfigured();
      m_entry_gate_open=operational;
      SetReadiness(FTS_INTEGRATION_ENGINE_ENTRY,true,true,true,operational,operational,
                   "Entry Engine running.",
                   operational ? "" : "Entry Engine is not operational.");
      return(operational);
     }

   bool StopEntrySubsystem(string &error_message)
     {
      error_message="";
      m_entry_gate_open=false;
      bool successful=true;
      if(m_entry_engine.IsRunning() && !m_entry_engine.Stop(error_message))
         successful=false;
      SetReadiness(FTS_INTEGRATION_ENGINE_ENTRY,true,m_entry_engine.IsInitialized(),false,
                   m_entry_engine.IsInitialized(),false,
                   "Entry Engine stopped.",successful ? "" : error_message);
      return(successful);
     }

   bool RollbackEntrySubsystem(string &error_message)
     {
      error_message="";
      m_entry_gate_open=false;
      bool successful=true;
      string local_error="";
      if(m_entry_engine.IsRunning() && !m_entry_engine.Stop(local_error))
        {
         successful=false;
         AppendComponentError(error_message,"Entry stop",local_error);
        }
      local_error="";
      if(m_entry_engine.IsInitialized() && !m_entry_engine.Shutdown(local_error))
        {
         successful=false;
         AppendComponentError(error_message,"Entry shutdown",local_error);
        }
      SetReadiness(FTS_INTEGRATION_ENGINE_ENTRY,false,false,false,false,false,
                   "Entry Engine shut down.",successful ? "" : error_message);
      return(successful);
     }

   //+------------------------------------------------------------------+
   //| Initialize Risk Management subsystem.                           |
   //+------------------------------------------------------------------+
   bool InitializeRiskSubsystem(string &error_message)
     {
      error_message="";
      SFTSRiskEngineConfig configuration;
      configuration.SetDefaults();

      // Discovery Item D6: route the operator-validated Risk policy fields that have a verified,
      // same-concept counterpart in this engine's own config. Every other field here (position
      // sizing, portfolio/margin limits, per-category enforcement flags, logging) has no
      // CFTSConfiguration equivalent and keeps its SetDefaults() value -- see
      // 00-MASTER-ROADMAP.md, Discovery Item D6, for the full field-mapping record.
      if(m_config.operator_policy_provided)
        {
         configuration.risk_per_trade_percent=
            m_config.operator_risk_policy.risk_per_trade_percent;
         configuration.maximum_daily_loss_percent=
            m_config.operator_risk_policy.maximum_daily_loss_percent;
         configuration.maximum_drawdown_percent=
            m_config.operator_risk_policy.maximum_total_drawdown_percent;
         configuration.maximum_open_positions=
            m_config.operator_risk_policy.maximum_open_positions;
         configuration.maximum_symbol_positions=
            m_config.operator_risk_policy.maximum_positions_per_symbol;
         configuration.minimum_stop_distance_points=
            (int)MathRound(m_config.operator_risk_policy.minimum_stop_distance_points);
         configuration.maximum_stop_distance_points=
            (int)MathRound(m_config.operator_risk_policy.maximum_stop_distance_points);
         configuration.minimum_risk_reward=
            m_config.operator_signal_policy.minimum_reward_risk_ratio;
        }

      if(!m_risk_engine.Configure(m_config.symbol,
                                  m_config.chart_timeframe,
                                  configuration,
                                  GetPointer(m_runtime_context),
                                  GetPointer(m_logger),
                                  GetPointer(m_error_handler),
                                  GetPointer(m_performance_monitor),
                                  GetPointer(m_event_bus),
                                  error_message))
         return(false);

      if(!m_risk_engine.Initialize(error_message))
        {
         string rollback_error="";
         m_risk_engine.Shutdown(rollback_error);
         AppendComponentError(error_message,"Risk rollback",rollback_error);
         return(false);
        }

      if(!m_risk_runtime_coordinator.Configure(GetPointer(m_risk_engine),error_message))
        {
         string rollback_error="";
         m_risk_engine.Shutdown(rollback_error);
         AppendComponentError(error_message,"Risk rollback",rollback_error);
         return(false);
        }

      const bool valid=m_risk_engine.IsInitialized() && m_risk_engine.IsValid();
      SetReadiness(FTS_INTEGRATION_ENGINE_RISK,true,true,false,valid,false,
                   "Risk Management Engine initialized; startup pending.",
                   valid ? "" : "Risk Management Engine did not reach a valid initialized state.");
      return(valid);
     }

   bool StartRiskSubsystem(string &error_message)
     {
      error_message="";
      if(!m_risk_engine.Start(error_message))
        {
         m_risk_gate_open=false;
         return(false);
        }

      const bool operational=m_risk_engine.IsInitialized() &&
                             m_risk_engine.IsRunning() &&
                             m_risk_engine.IsValid() &&
                             m_risk_runtime_coordinator.IsConfigured();
      m_risk_gate_open=operational;
      SetReadiness(FTS_INTEGRATION_ENGINE_RISK,true,true,true,operational,operational,
                   "Risk Management Engine running.",
                   operational ? "" : "Risk Management Engine is not operational.");
      return(operational);
     }

   bool StopRiskSubsystem(string &error_message)
     {
      error_message="";
      m_risk_gate_open=false;
      bool successful=true;
      if(m_risk_engine.IsRunning() && !m_risk_engine.Stop(error_message))
         successful=false;
      SetReadiness(FTS_INTEGRATION_ENGINE_RISK,true,m_risk_engine.IsInitialized(),false,
                   m_risk_engine.IsInitialized() && m_risk_engine.IsValid(),false,
                   "Risk Management Engine stopped.",successful ? "" : error_message);
      return(successful);
     }

   bool RollbackRiskSubsystem(string &error_message)
     {
      error_message="";
      m_risk_gate_open=false;
      bool successful=true;
      string local_error="";

      if(m_risk_engine.IsRunning() && !m_risk_engine.Stop(local_error))
        {
         successful=false;
         AppendComponentError(error_message,"Risk stop",local_error);
        }

      local_error="";
      if(m_risk_engine.IsInitialized() && !m_risk_engine.Shutdown(local_error))
        {
         successful=false;
         AppendComponentError(error_message,"Risk shutdown",local_error);
        }

      m_risk_runtime_coordinator.Reset();
      m_latest_risk_runtime_result.Reset();
      m_latest_execution_runtime_result.Reset();
      m_active_pending_valid=false;
      m_active_pending_candidate_id=0;
      m_active_pending_direction=FTS_ENTRY_DIRECTION_NONE;
      m_active_pending_entry=0.0;
      m_active_pending_stop_loss=0.0;
      m_active_pending_take_profit=0.0;
      m_active_pending_volume=0.0;
      m_active_pending_order_ticket=0;
      m_pending_dashboard_risk_percent=0.0;
      SetReadiness(FTS_INTEGRATION_ENGINE_RISK,false,false,false,false,false,
                   "Risk Management Engine shut down.",successful ? "" : error_message);
      return(successful);
     }

   //+------------------------------------------------------------------+
   //| Initialize Execution subsystem.                                |
   //+------------------------------------------------------------------+
   bool InitializeExecutionSubsystem(
      string &error_message)
     {
      error_message="";

      SFTSTradeExecutionConfig configuration;
      configuration.SetDefaults();

      configuration.magic_number=
         (ulong)m_config.magic_number;

      configuration.require_risk_approval=true;
      configuration.require_unconsumed_risk_decision=true;
      configuration.enforce_candidate_identity=true;
      configuration.enforce_symbol_match=true;
      configuration.enforce_timeframe_match=true;
      configuration.enforce_direction_match=true;
      configuration.enforce_broker_volume_limits=true;
      configuration.enforce_broker_stop_level=true;
      configuration.normalize_prices=true;
      configuration.normalize_volume=true;
      configuration.run_order_check=true;
      configuration.reject_duplicate_execution=true;
      configuration.attach_stop_loss=true;
      configuration.attach_first_take_profit=true;
      configuration.publish_events=true;
      configuration.log_successes=true;
      configuration.log_rejections=true;
      configuration.log_retries=true;

      string validation_error="";

      if(!configuration.Validate(validation_error))
        {
         error_message=
            "Trade Execution configuration is invalid: "+
            validation_error;

         return(false);
        }

      if(!m_execution_engine.Configure(
            m_config.symbol,
            m_config.chart_timeframe,
            configuration,
            error_message))
         return(false);

      SetReadiness(
         FTS_INTEGRATION_ENGINE_EXECUTION,
         true,
         false,
         false,
         false,
         false,
         "Trade Execution Engine configured.",
         "");

      if(!m_execution_engine.Initialize(error_message))
         return(false);

      if(!m_execution_lifecycle_coordinator.Initialize(
            m_config.symbol,
            (ulong)m_config.magic_number,
            m_execution_engine,
            error_message))
        {
         string shutdown_error="";

         m_execution_engine.Shutdown(shutdown_error);

         AppendComponentError(
            error_message,
            "Execution rollback",
            shutdown_error);

         return(false);
        }

      if(!m_execution_runtime_coordinator.Configure(
            GetPointer(m_execution_engine),
            error_message))
        {
         m_execution_lifecycle_coordinator.Shutdown();
         string shutdown_error="";
         m_execution_engine.Shutdown(shutdown_error);
         AppendComponentError(error_message,"Execution runtime rollback",shutdown_error);
         return(false);
        }

      const bool initialized=
         m_execution_engine.IsInitialized() &&
         m_execution_lifecycle_coordinator.IsInitialized() &&
         m_execution_runtime_coordinator.IsConfigured();

      SetReadiness(
         FTS_INTEGRATION_ENGINE_EXECUTION,
         true,
         initialized,
         false,
         initialized,
         initialized,
         initialized ?
            "Execution subsystem initialized." :
            "Execution subsystem initialization is incomplete.",
         initialized ?
            "" :
            "Execution Engine or Lifecycle Coordinator is unavailable.");

      return(initialized);
     }

   //+------------------------------------------------------------------+
   //| Roll back Execution subsystem.                                 |
   //+------------------------------------------------------------------+
   bool RollbackExecutionSubsystem(
      string &error_message)
     {
      error_message="";

      bool successful=true;

      if(m_execution_lifecycle_coordinator.IsInitialized())
         m_execution_lifecycle_coordinator.Shutdown();

      m_execution_runtime_coordinator.Reset();
      m_execution_gate_open=false;

      string local_error="";

      if(m_execution_engine.IsRunning())
        {
         if(!m_execution_engine.Stop(local_error))
           {
            successful=false;

            AppendComponentError(
               error_message,
               "Trade Execution stop",
               local_error);
           }
        }

      local_error="";

      if(m_execution_engine.IsInitialized() ||
         m_execution_engine.IsConfigured())
        {
         if(!m_execution_engine.Shutdown(local_error))
           {
            successful=false;

            AppendComponentError(
               error_message,
               "Trade Execution shutdown",
               local_error);
           }
        }

      SetReadiness(
         FTS_INTEGRATION_ENGINE_EXECUTION,
         false,
         false,
         false,
         false,
         false,
         "Execution subsystem rolled back.",
         successful ? "" : error_message);

      return(successful);
     }

   //+------------------------------------------------------------------+
   //| Initialize downstream engines through Part 1 coordinator.       |
   //+------------------------------------------------------------------+
   bool InitializeDownstreamSubsystems(
      string &error_message)
     {
      error_message="";

      if(!m_downstream_lifecycle_coordinator.Initialize(
            GetPointer(m_position_management_engine),
            GetPointer(m_trade_lifecycle_engine),
            GetPointer(m_portfolio_engine),
            GetPointer(m_recovery_engine),
            GetPointer(m_analytics_engine),
            m_config.symbol,
            m_config.chart_timeframe,
            (ulong)m_config.magic_number,
            m_config.enable_analytics,
            error_message))
         return(false);

      if(!m_position_runtime_coordinator.Configure(
            GetPointer(m_position_management_engine),
            error_message))
        {
         string rollback_error="";
         m_downstream_lifecycle_coordinator.Shutdown(rollback_error);
         AppendComponentError(error_message,"Position runtime rollback",rollback_error);
         return(false);
        }

      if(!m_trade_lifecycle_runtime_coordinator.Configure(
            GetPointer(m_trade_lifecycle_engine),
            error_message))
        {
         m_position_runtime_coordinator.Reset();
         string rollback_error="";
         m_downstream_lifecycle_coordinator.Shutdown(rollback_error);
         AppendComponentError(error_message,"Trade Lifecycle runtime rollback",rollback_error);
         return(false);
        }

      if(!m_portfolio_runtime_coordinator.Configure(
            GetPointer(m_portfolio_engine),
            error_message))
        {
         m_position_runtime_coordinator.Reset();
         m_trade_lifecycle_runtime_coordinator.Reset();
         m_portfolio_runtime_coordinator.Reset();
      m_recovery_runtime_coordinator.Reset();
      m_analytics_runtime_coordinator.Reset();
         string rollback_error="";
         m_downstream_lifecycle_coordinator.Shutdown(rollback_error);
         AppendComponentError(error_message,"Portfolio runtime rollback",rollback_error);
         return(false);
        }

      if(!m_recovery_runtime_coordinator.Configure(
            GetPointer(m_recovery_engine),
            error_message))
        {
         m_position_runtime_coordinator.Reset();
         m_trade_lifecycle_runtime_coordinator.Reset();
         m_portfolio_runtime_coordinator.Reset();
         m_recovery_runtime_coordinator.Reset();
      m_analytics_runtime_coordinator.Reset();
         string rollback_error="";
         m_downstream_lifecycle_coordinator.Shutdown(rollback_error);
         AppendComponentError(error_message,"Recovery runtime rollback",rollback_error);
         return(false);
        }

      if(!m_analytics_runtime_coordinator.Configure(
            GetPointer(m_analytics_engine),
            m_config.enable_analytics,
            error_message))
        {
         m_position_runtime_coordinator.Reset();
         m_trade_lifecycle_runtime_coordinator.Reset();
         m_portfolio_runtime_coordinator.Reset();
         m_recovery_runtime_coordinator.Reset();
         m_analytics_runtime_coordinator.Reset();
         string rollback_error="";
         m_downstream_lifecycle_coordinator.Shutdown(rollback_error);
         AppendComponentError(error_message,"Analytics runtime rollback",rollback_error);
         return(false);
        }

      SetReadiness(
         FTS_INTEGRATION_ENGINE_POSITION_MANAGEMENT,
         true,
         m_downstream_lifecycle_coordinator.PositionInitialized(),
         false,
         m_downstream_lifecycle_coordinator.PositionInitialized(),
         false,
         "Position Management initialized.",
         "");

      SetReadiness(
         FTS_INTEGRATION_ENGINE_TRADE_LIFECYCLE,
         true,
         m_downstream_lifecycle_coordinator.LifecycleInitialized(),
         false,
         m_downstream_lifecycle_coordinator.LifecycleInitialized(),
         false,
         "Trade Lifecycle initialized.",
         "");

      SetReadiness(
         FTS_INTEGRATION_ENGINE_PORTFOLIO,
         true,
         m_downstream_lifecycle_coordinator.PortfolioInitialized(),
         false,
         m_downstream_lifecycle_coordinator.PortfolioInitialized(),
         false,
         "Portfolio initialized.",
         "");

      SetReadiness(
         FTS_INTEGRATION_ENGINE_RECOVERY,
         true,
         m_downstream_lifecycle_coordinator.RecoveryInitialized(),
         false,
         m_downstream_lifecycle_coordinator.RecoveryInitialized(),
         false,
         "Recovery initialized.",
         "");

      SetReadiness(
         FTS_INTEGRATION_ENGINE_ANALYTICS,
         m_config.enable_analytics,
         m_downstream_lifecycle_coordinator.AnalyticsInitialized(),
         false,
         m_downstream_lifecycle_coordinator.AnalyticsInitialized(),
         !m_config.enable_analytics,
         m_config.enable_analytics ?
            "Analytics initialized." :
            "Analytics disabled by configuration.",
         "");

      return(
         m_downstream_lifecycle_coordinator.IsInitialized());
     }

   //+------------------------------------------------------------------+
   //| Shut down downstream engines.                                   |
   //+------------------------------------------------------------------+
   bool RollbackDownstreamSubsystems(
      string &error_message)
     {
      error_message="";

      m_position_runtime_coordinator.Reset();
      m_trade_lifecycle_runtime_coordinator.Reset();
      m_portfolio_runtime_coordinator.Reset();
      m_recovery_runtime_coordinator.Reset();
      m_analytics_runtime_coordinator.Reset();
      m_latest_position_runtime_result.Reset();

      const bool successful=
         m_downstream_lifecycle_coordinator.Shutdown(
            error_message);

      SetReadiness(
         FTS_INTEGRATION_ENGINE_POSITION_MANAGEMENT,
         false,false,false,false,false,
         "Position Management shut down.",
         successful ? "" : error_message);

      SetReadiness(
         FTS_INTEGRATION_ENGINE_TRADE_LIFECYCLE,
         false,false,false,false,false,
         "Trade Lifecycle shut down.",
         successful ? "" : error_message);

      SetReadiness(
         FTS_INTEGRATION_ENGINE_PORTFOLIO,
         false,false,false,false,false,
         "Portfolio shut down.",
         successful ? "" : error_message);

      SetReadiness(
         FTS_INTEGRATION_ENGINE_RECOVERY,
         false,false,false,false,false,
         "Recovery shut down.",
         successful ? "" : error_message);

      SetReadiness(
         FTS_INTEGRATION_ENGINE_ANALYTICS,
         false,false,false,false,false,
         "Analytics shut down.",
         successful ? "" : error_message);

      return(successful);
     }

   //+------------------------------------------------------------------+
   //| Start downstream engines in dependency order.                  |
   //+------------------------------------------------------------------+
   bool StartDownstreamSubsystems(
      string &error_message)
     {
      error_message="";

      string local_error="";

      if(!m_position_management_engine.Start(local_error))
        {
         error_message=
            "Position Management start failed: "+
            local_error;

         return(false);
        }

      SetReadiness(
         FTS_INTEGRATION_ENGINE_POSITION_MANAGEMENT,
         true,true,true,
         true,
         false,
         "Position Management running; synchronization pending.",
         "");

      local_error="";

      if(!m_trade_lifecycle_engine.Start(local_error))
        {
         error_message=
            "Trade Lifecycle start failed: "+
            local_error;

         return(false);
        }

      SetReadiness(
         FTS_INTEGRATION_ENGINE_TRADE_LIFECYCLE,
         true,true,true,
         true,
         false,
         "Trade Lifecycle running; synchronization pending.",
         "");

      local_error="";

      if(!m_portfolio_engine.Start(local_error))
        {
         error_message=
            "Portfolio start failed: "+
            local_error;

         return(false);
        }

      SetReadiness(
         FTS_INTEGRATION_ENGINE_PORTFOLIO,
         true,true,true,
         true,
         false,
         "Portfolio running; synchronization pending.",
         "");

      local_error="";

      if(!m_recovery_engine.Start(local_error))
        {
         error_message=
            "Recovery start failed: "+
            local_error;

         return(false);
        }

      SetReadiness(
         FTS_INTEGRATION_ENGINE_RECOVERY,
         true,true,true,
         true,
         false,
         "Recovery running; startup recovery pending.",
         "");

      if(m_config.enable_analytics)
        {
         local_error="";

         if(!m_analytics_engine.Start(local_error))
           {
            if(m_config.fail_initialization_on_optional_module_failure)
              {
               error_message=
                  "Analytics start failed: "+
                  local_error;

               return(false);
              }

            SetReadiness(
               FTS_INTEGRATION_ENGINE_ANALYTICS,
               true,true,false,
               false,
               false,
               "Analytics failed to start; trading remains gated.",
               local_error);
           }
         else
           {
            SetReadiness(
               FTS_INTEGRATION_ENGINE_ANALYTICS,
               true,true,true,
               true,
               true,
               "Analytics running.",
               "");
           }
        }

      const bool downstream_running=
         m_position_management_engine.IsRunning() &&
         m_trade_lifecycle_engine.IsRunning() &&
         m_portfolio_engine.IsRunning() &&
         m_recovery_engine.IsRunning();

      if(!downstream_running)
        {
         error_message=
            "Required downstream engines did not all reach RUNNING state.";
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop downstream engines in reverse order.                       |
   //+------------------------------------------------------------------+
   bool StopDownstreamSubsystems(
      string &error_message)
     {
      error_message="";

      bool successful=true;
      string local_error="";

      if(m_config.enable_analytics &&
         m_analytics_engine.IsRunning())
        {
         if(!m_analytics_engine.Stop(local_error))
           {
            successful=false;

            AppendComponentError(
               error_message,
               "Analytics stop",
               local_error);
           }
        }

      local_error="";

      if(m_recovery_engine.IsRunning())
        {
         if(!m_recovery_engine.Stop(local_error))
           {
            successful=false;

            AppendComponentError(
               error_message,
               "Recovery stop",
               local_error);
           }
        }

      local_error="";

      if(m_portfolio_engine.IsRunning())
        {
         if(!m_portfolio_engine.Stop(local_error))
           {
            successful=false;

            AppendComponentError(
               error_message,
               "Portfolio stop",
               local_error);
           }
        }

      local_error="";

      if(m_trade_lifecycle_engine.IsRunning())
        {
         if(!m_trade_lifecycle_engine.Stop(local_error))
           {
            successful=false;

            AppendComponentError(
               error_message,
               "Trade Lifecycle stop",
               local_error);
           }
        }

      local_error="";

      if(m_position_management_engine.IsRunning())
        {
         if(!m_position_management_engine.Stop(local_error))
           {
            successful=false;

            AppendComponentError(
               error_message,
               "Position Management stop",
               local_error);
           }
        }

      SetReadiness(
         FTS_INTEGRATION_ENGINE_ANALYTICS,
         m_config.enable_analytics,
         m_analytics_engine.IsInitialized(),
         false,
         successful,
         false,
         "Analytics stopped.",
         successful ? "" : error_message);

      SetReadiness(
         FTS_INTEGRATION_ENGINE_RECOVERY,
         true,
         m_recovery_engine.IsInitialized(),
         false,
         successful,
         false,
         "Recovery stopped.",
         successful ? "" : error_message);

      SetReadiness(
         FTS_INTEGRATION_ENGINE_PORTFOLIO,
         true,
         m_portfolio_engine.IsInitialized(),
         false,
         successful,
         false,
         "Portfolio stopped.",
         successful ? "" : error_message);

      SetReadiness(
         FTS_INTEGRATION_ENGINE_TRADE_LIFECYCLE,
         true,
         m_trade_lifecycle_engine.IsInitialized(),
         false,
         successful,
         false,
         "Trade Lifecycle stopped.",
         successful ? "" : error_message);

      SetReadiness(
         FTS_INTEGRATION_ENGINE_POSITION_MANAGEMENT,
         true,
         m_position_management_engine.IsInitialized(),
         false,
         successful,
         false,
         "Position Management stopped.",
         successful ? "" : error_message);

      return(successful);
     }
     
//+------------------------------------------------------------------+
//| Initialize the runtime event coordinator.                         |
//+------------------------------------------------------------------+
bool InitializeRuntimeEventCoordinator(
   string &error_message)
  {
   error_message="";

   if(m_runtime_event_coordinator.IsInitialized())
      return(true);

   if(!m_runtime_event_coordinator.Initialize(
         GetPointer(m_runtime_context),
         GetPointer(m_execution_lifecycle_coordinator),
         GetPointer(m_execution_engine),
         GetPointer(m_position_management_engine),
         GetPointer(m_trade_lifecycle_engine),
         GetPointer(m_portfolio_engine),
         GetPointer(m_recovery_engine),
         GetPointer(m_analytics_engine),
         m_config.enable_analytics,
         m_config.process_position_management_on_tick,
         error_message))
     {
      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Load an empty expected-state registry for a clean first startup.   |
//|                                                                  |
//| If broker-side FTS positions already exist, Recovery will detect  |
//| them as unknown and the gates will remain closed.                 |
//+------------------------------------------------------------------+
bool LoadInitialRecoveryExpectedState(
   string &error_message)
  {
   error_message="";

   if(!m_runtime_event_coordinator.IsInitialized())
     {
      error_message=
         "Runtime Event Coordinator is not initialized.";

      return(false);
     }

   if(m_runtime_event_coordinator.ExpectedRecoveryStateLoaded())
      return(true);

   SFTSRecoveryExpectedPosition expected_positions[];
   ArrayFree(expected_positions);

   SFTSRecoveryRegistryOperationResult operation_result;
   operation_result.Reset();

   if(!m_runtime_event_coordinator.LoadExpectedRecoveryState(
         expected_positions,
         0,
         operation_result,
         error_message))
     {
      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Copy runtime coordinator gates into the integration engine.       |
//+------------------------------------------------------------------+
bool SynchronizeRuntimeGates(
   string &error_message)
  {
   error_message="";

   if(!m_runtime_event_coordinator.IsInitialized())
     {
      error_message=
         "Runtime Event Coordinator is not initialized.";

      CloseRuntimeGates();

      return(false);
     }

   string market_analysis_error="";

   const bool market_lifecycle_operational=
      m_market_analysis_lifecycle_coordinator.RefreshOperationalState(
         market_analysis_error);

   // Lifecycle readiness is necessary but not sufficient. Trading remains
   // fail-closed until one complete authoritative closed-bar pipeline has
   // committed successfully.
   m_market_analysis_gate_open=
      market_lifecycle_operational &&
      HasAuthoritativeMarketSynchronization();

   // Reopen Entry and Risk readiness after the deliberate startup
   // CloseRuntimeGates() call. These gates represent subsystem
   // operational readiness, not the existence of a current signal.
   m_entry_gate_open=
      m_entry_engine.IsInitialized() &&
      m_entry_engine.IsRunning() &&
      m_entry_engine.IsValid() &&
      m_entry_runtime_coordinator.IsConfigured();

   m_risk_gate_open=
      m_risk_engine.IsInitialized() &&
      m_risk_engine.IsRunning() &&
      m_risk_engine.IsValid() &&
      m_risk_runtime_coordinator.IsConfigured();

   m_execution_gate_open=
      m_execution_engine.IsOperational() &&
      m_execution_lifecycle_coordinator.IsInitialized() &&
      m_execution_runtime_coordinator.IsConfigured();

   bool recovery_gate=false;
   bool portfolio_gate=false;
   bool lifecycle_gate=false;
   bool health_gate=false;

   if(!m_runtime_event_coordinator.EvaluateGates(
         recovery_gate,
         portfolio_gate,
         lifecycle_gate,
         health_gate,
         error_message))
     {
      CloseRuntimeGates();

      return(false);
     }

   m_recovery_gate_open=
      recovery_gate;

   m_portfolio_gate_open=
      portfolio_gate;

   m_lifecycle_gate_open=
      lifecycle_gate;

   m_health_gate_open=
      health_gate;

   RecalculateTradingGate();

   SetReadiness(FTS_INTEGRATION_ENGINE_MARKET_DATA,true,
      m_market_data_engine.IsInitialized(),m_market_data_engine.IsRunning(),
      m_market_analysis_lifecycle_coordinator.MarketDataOperational(),
      m_market_analysis_gate_open,
      m_market_analysis_lifecycle_coordinator.MarketDataOperational() ? "Market Data is operational." : "Market Data readiness failed.",
      m_market_analysis_lifecycle_coordinator.MarketDataOperational() ? "" : market_analysis_error);

   SetReadiness(FTS_INTEGRATION_ENGINE_TIMEFRAME,true,
      m_timeframe_engine.IsInitialized(),m_timeframe_engine.IsRunning(),
      m_market_analysis_lifecycle_coordinator.TimeframeOperational(),
      m_market_analysis_gate_open,
      m_market_analysis_lifecycle_coordinator.TimeframeOperational() ? "Timeframe Engine is operational." : "Timeframe readiness failed.",
      m_market_analysis_lifecycle_coordinator.TimeframeOperational() ? "" : market_analysis_error);

   SetReadiness(FTS_INTEGRATION_ENGINE_INDICATOR,true,
      m_indicator_engine.IsInitialized(),m_indicator_engine.IsRunning(),
      m_market_analysis_lifecycle_coordinator.IndicatorOperational(),
      m_market_analysis_gate_open,
      m_market_analysis_lifecycle_coordinator.IndicatorOperational() ? "Indicator Engine is operational." : "Indicator readiness failed.",
      m_market_analysis_lifecycle_coordinator.IndicatorOperational() ? "" : market_analysis_error);

   SetReadiness(FTS_INTEGRATION_ENGINE_MARKET_STRUCTURE,true,
      m_market_structure_engine.IsInitialized(),m_market_structure_engine.IsRunning(),
      m_market_analysis_lifecycle_coordinator.StructureOperational(),
      m_market_analysis_gate_open,
      m_market_analysis_lifecycle_coordinator.StructureOperational() ? "Market Structure is operational." : "Market Structure readiness failed.",
      m_market_analysis_lifecycle_coordinator.StructureOperational() ? "" : market_analysis_error);

   SetReadiness(FTS_INTEGRATION_ENGINE_LIQUIDITY,true,
      m_liquidity_engine.IsInitialized(),m_liquidity_engine.IsRunning(),
      m_market_analysis_lifecycle_coordinator.LiquidityOperational(),
      m_market_analysis_gate_open,
      m_market_analysis_lifecycle_coordinator.LiquidityOperational() ? "Liquidity Engine is operational." : "Liquidity readiness failed.",
      m_market_analysis_lifecycle_coordinator.LiquidityOperational() ? "" : market_analysis_error);

   SetReadiness(FTS_INTEGRATION_ENGINE_ORDER_BLOCK,true,
      m_order_block_engine.IsInitialized(),m_order_block_engine.IsRunning(),
      m_market_analysis_lifecycle_coordinator.OrderBlockOperational(),
      m_market_analysis_gate_open,
      m_market_analysis_lifecycle_coordinator.OrderBlockOperational() ? "Order Block Engine is operational." : "Order Block readiness failed.",
      m_market_analysis_lifecycle_coordinator.OrderBlockOperational() ? "" : market_analysis_error);

   SetReadiness(FTS_INTEGRATION_ENGINE_CONFIRMATION,true,
      m_confirmation_engine.IsInitialized(),m_confirmation_engine.IsRunning(),
      m_market_analysis_lifecycle_coordinator.ConfirmationOperational(),
      m_market_analysis_gate_open,
      m_market_analysis_lifecycle_coordinator.ConfirmationOperational() ? "Confirmation Engine is operational." : "Confirmation readiness failed.",
      m_market_analysis_lifecycle_coordinator.ConfirmationOperational() ? "" : market_analysis_error);

   SetReadiness(
      FTS_INTEGRATION_ENGINE_POSITION_MANAGEMENT,
      true,
      m_position_management_engine.IsInitialized(),
      m_position_management_engine.IsRunning(),
      !m_position_management_engine.HasSafetyVeto(),
      !m_position_management_engine.ReconciliationRequired(),
      m_position_management_engine.HasSafetyVeto() ?
         "Position Management safety veto is active." :
         "Position Management is operational.",
      m_position_management_engine.HasSafetyVeto() ?
         "Position Management capital-safety veto is active." :
         "");

   SetReadiness(
      FTS_INTEGRATION_ENGINE_TRADE_LIFECYCLE,
      true,
      m_trade_lifecycle_engine.IsInitialized(),
      m_trade_lifecycle_engine.IsRunning(),
      m_trade_lifecycle_engine.IsOperational(),
      m_lifecycle_gate_open,
      m_lifecycle_gate_open ?
         "Trade Lifecycle is synchronized." :
         "Trade Lifecycle synchronization is incomplete.",
      m_lifecycle_gate_open ?
         "" :
         "Trade Lifecycle gate is closed.");

   SetReadiness(
      FTS_INTEGRATION_ENGINE_PORTFOLIO,
      true,
      m_portfolio_engine.IsInitialized(),
      m_portfolio_engine.IsRunning(),
      m_portfolio_engine.IsOperational() &&
      !m_portfolio_engine.CapitalSafetyVeto(),
      m_portfolio_gate_open,
      m_portfolio_gate_open ?
         "Portfolio is synchronized." :
         "Portfolio synchronization is incomplete.",
      m_portfolio_gate_open ?
         "" :
         "Portfolio gate is closed.");

   SetReadiness(
      FTS_INTEGRATION_ENGINE_RECOVERY,
      true,
      m_recovery_engine.IsInitialized(),
      m_recovery_engine.IsRunning(),
      m_recovery_engine.IsOperational() &&
      !m_recovery_engine.CapitalSafetyVeto(),
      m_recovery_gate_open,
      m_recovery_gate_open ?
         "Recovery is synchronized." :
         "Recovery synchronization is incomplete.",
      m_recovery_gate_open ?
         "" :
         "Recovery gate is closed.");

   if(m_config.enable_analytics)
     {
      const bool analytics_operational=
         m_analytics_engine.IsInitialized() &&
         m_analytics_engine.IsRunning() &&
         m_analytics_engine.IsOperational();

      SetReadiness(
         FTS_INTEGRATION_ENGINE_ANALYTICS,
         false,
         m_analytics_engine.IsInitialized(),
         m_analytics_engine.IsRunning(),
         analytics_operational,
         analytics_operational,
         analytics_operational ?
            "Analytics is operational." :
            "Analytics is not operational.",
         analytics_operational ?
            "" :
            "Analytics readiness check failed.");
     }
   else
     {
      SetReadiness(
         FTS_INTEGRATION_ENGINE_ANALYTICS,
         false,
         false,
         false,
         true,
         true,
         "Analytics is disabled by configuration.",
         "");
     }

   if(!m_recovery_gate_open)
      m_statistics.recovery_gate_closures++;

   if(!m_health_gate_open)
      m_statistics.health_gate_closures++;

   if(!m_trading_gate_open)
     {
      m_latest_result=
         !m_recovery_gate_open ?
         FTS_INTEGRATION_RESULT_RECOVERY_GATE_CLOSED :
         FTS_INTEGRATION_RESULT_HEALTH_GATE_CLOSED;

      // A closed trading gate is a valid fail-closed runtime state. Keep
      // timer maintenance alive and preserve the market-sync veto reason.
      if(!m_market_analysis_gate_open &&
         StringLen(m_initial_sync_last_error)>0)
        {
         m_last_error=m_initial_sync_last_error;
         m_statistics.last_error=m_initial_sync_last_error;
        }
     }
   else
     {
      m_latest_result=
         FTS_INTEGRATION_RESULT_COMPLETED;

      m_state=
         FTS_INTEGRATION_STATE_RUNNING;

      m_last_error="";
      m_statistics.last_error="";
     }

   // Gate synchronization itself succeeded even when trading authority is
   // intentionally closed. Callers must not treat a safety veto as a timer
   // route failure.
   return(true);
  }

//+------------------------------------------------------------------+
//| Execute startup Recovery and open gates only after verification.  |
//+------------------------------------------------------------------+
bool CompleteStartupRecovery(
   string &error_message)
  {
   error_message="";

   // PGM-26 Phase 03 (F-003): account margin-mode gate. v1.0 supports
   // hedging accounts only — netting reversals produce DEAL_ENTRY_INOUT
   // events the lifecycle ledger cannot represent (permanent ratchet).
   // Hard refusal, no operator override (deterministic safety boundary).
   const ENUM_ACCOUNT_MARGIN_MODE startup_margin_mode=
      (ENUM_ACCOUNT_MARGIN_MODE)AccountInfoInteger(ACCOUNT_MARGIN_MODE);

   if(startup_margin_mode!=ACCOUNT_MARGIN_MODE_RETAIL_HEDGING)
     {
      error_message=
         StringFormat(
            "Startup refused: account margin mode %d is not supported. "
            "Failure_To_Success v1.0 requires a HEDGING account; netting "
            "reversals would permanently halt the strategy via "
            "DEAL_ENTRY_INOUT reconciliation ratchets.",
            (int)startup_margin_mode);

      PrintFormat(
         "[Failure_To_Success] MARGIN-MODE REFUSAL | mode=%d | %s",
         (int)startup_margin_mode,
         error_message);

      CloseRuntimeGates();

      return(false);
     }

   // PGM-26 Phase 02 (F-002): classify unresolved outbox intents left by a
   // previous crash. Any unresolved record means a send may have reached the
   // broker without local resolution: fail startup closed with an explicit
   // incident until reconciled (duplicate-reentry window stays shut).
   // Auto-adoption of live pendings (F-005 provenance backfill) is scoped as
   // the Phase 02 follow-up enhancement.
   {
      SFTSExecutionOutboxRecord unresolved_outbox[];
      string outbox_scan_error="";

      if(m_execution_engine.DiscoverUnresolvedOutbox(
            unresolved_outbox,outbox_scan_error))
        {
         const int unresolved_count=ArraySize(unresolved_outbox);

         if(unresolved_count>0)
           {
            error_message=
               StringFormat(
                  "Startup aborted: %d unresolved execution-outbox intent(s) from a prior session "
                  "(crash window). Broker state must be reconciled before trading may open. "
                  "First record: id=%I64u kind=%d symbol=%s fingerprint=%s.",
                  unresolved_count,
                  unresolved_outbox[0].record_id,
                  unresolved_outbox[0].kind,
                  unresolved_outbox[0].symbol,
                  unresolved_outbox[0].request_fingerprint);

            PrintFormat(
               "[Failure_To_Success] OUTBOX INCIDENT | %s",
               error_message);

            CloseRuntimeGates();

            return(false);
           }
        }
      else
        {
         PrintFormat(
            "[Failure_To_Success] Outbox scan unavailable | %s",
            outbox_scan_error);
        }
     }

   if(!LoadInitialRecoveryExpectedState(
         error_message))
     {
      CloseRuntimeGates();

      return(false);
     }

   SFTSRecoveryRunResult recovery_result;
   recovery_result.Reset();

   string recovery_error="";

   const bool recovery_completed=
      m_recovery_engine.RecoverFromBroker(
         FTS_RECOVERY_TRIGGER_EA_INITIALIZATION,
         1,
         recovery_result,
         recovery_error,
         false);

   if(!recovery_completed)
     {
      error_message=
         recovery_error;

      if(StringLen(error_message)==0)
        {
         error_message=
            recovery_result.error_message;
        }

      if(StringLen(error_message)==0)
        {
         error_message=
            StringFormat(
               "Startup Recovery failed. Result=%d Stage=%d Valid=%s Completed=%s "
               "Synchronized=%s Reconciliation=%s Veto=%s Operational=%s.",
               (int)recovery_result.result,
               (int)recovery_result.stage,
               recovery_result.valid ? "true" : "false",
               recovery_result.completed ? "true" : "false",
               recovery_result.synchronized ? "true" : "false",
               recovery_result.reconciliation_required ? "true" : "false",
               recovery_result.capital_safety_veto ? "true" : "false",
               recovery_result.operational ? "true" : "false");
        }

      CloseRuntimeGates();

      return(false);
     }

   if(!recovery_result.valid ||
      !recovery_result.completed ||
      recovery_result.reconciliation_required ||
      recovery_result.capital_safety_veto)
     {
      error_message=
         recovery_result.error_message;

      if(StringLen(error_message)==0)
        {
         error_message=
            "Startup Recovery completed with an unresolved "
            "reconciliation or capital-safety veto.";
        }

      CloseRuntimeGates();

      return(false);
     }

   m_health.latest_recovery_time=
      FTSIntegrationSafeCurrentTime();

   // PGM-26 Phase 01 (finding F-001): restore durable capital state so
   // drawdown and daily-loss limits bind from the very first post-restart
   // evaluation. Runs AFTER broker recovery succeeds and BEFORE the startup
   // Portfolio refresh, so the refresh's own peak ratchet can only raise --
   // never regress -- restored values, and any capital-safety veto below is
   // evaluated against true historical limits instead of restart-moment
   // bootstraps. Peaks are clamped up to current values to respect a new
   // high-water mark made while the EA was down. A valid persisted state
   // that fails to restore closes all gates (fail-closed startup).
   if(m_capital_state_persistence.IsConfigured())
     {
      SFTSCapitalStateRecord persisted_capital;
      persisted_capital.Reset();

      string capital_load_error="";

      if(m_capital_state_persistence.Load(
            persisted_capital,capital_load_error))
        {
         const long current_login=
            AccountInfoInteger(ACCOUNT_LOGIN);

         if(persisted_capital.account_login!=current_login)
           {
            PrintFormat(
               "[Failure_To_Success] Capital-state restore skipped | reason=login_mismatch | persisted=%I64d | current=%I64d.",
               persisted_capital.account_login,current_login);
           }
         else
           {
            SFTSRiskAccountState current_risk_state;
            current_risk_state.Reset();

            string risk_state_error="";

            if(!m_risk_engine.GetCurrentAccountState(
                  current_risk_state,risk_state_error))
              {
               error_message=
                  "Capital-state restore could not capture the current Risk account state: "+
                  risk_state_error;

               CloseRuntimeGates();

               return(false);
              }

            const double current_balance=
               AccountInfoDouble(ACCOUNT_BALANCE);

            const double current_equity=
               AccountInfoDouble(ACCOUNT_EQUITY);

            const double restored_peak_balance=
               MathMax(persisted_capital.peak_balance,current_balance);

            const double restored_peak_equity=
               MathMax(persisted_capital.peak_equity,current_equity);

            const bool same_trading_day=
               (persisted_capital.trading_day_start>0 &&
                persisted_capital.trading_day_start==
                   current_risk_state.trading_day_start);

            string restore_error="";

            bool restore_ok=true;

            if(same_trading_day)
              {
               if(!m_risk_engine.SetDailyAccountBaselines(
                     persisted_capital.trading_day_start,
                     persisted_capital.daily_start_balance,
                     persisted_capital.daily_start_equity,
                     restore_error))
                  restore_ok=false;
              }

            if(restore_ok &&
               !m_risk_engine.SetAccountPeakState(
                  restored_peak_balance,
                  restored_peak_equity,
                  restore_error))
               restore_ok=false;

            if(restore_ok &&
               !m_portfolio_engine.SetAccountPeakState(
                  restored_peak_balance,
                  restored_peak_equity,
                  restore_error))
               restore_ok=false;

            if(!restore_ok)
              {
               error_message=
                  "Capital-state restore failed: "+restore_error;

               CloseRuntimeGates();

               return(false);
              }

            PrintFormat(
               "[Failure_To_Success] Capital-state restored | day_baselines_restored=%s | "
               "daily_start=%.2f/%.2f | peaks=%.2f/%.2f | persisted_day=%s | current_day=%s.",
               same_trading_day ? "true" : "false",
               same_trading_day ?
                  persisted_capital.daily_start_balance : current_balance,
               same_trading_day ?
                  persisted_capital.daily_start_equity : current_equity,
               restored_peak_balance,
               restored_peak_equity,
               TimeToString(persisted_capital.trading_day_start),
               TimeToString(current_risk_state.trading_day_start));
           }
        }
      else
        {
         if(!m_capital_state_persistence.TesterSuppressed())
           {
            PrintFormat(
               "[Failure_To_Success] Capital-state restore unavailable | %s.",
               capital_load_error);
           }
        }
     }

   // Perform exactly one authoritative startup Portfolio refresh.
   //
   // Previous code called RefreshFromBroker() twice back-to-back. The
   // second call could be classified as throttled/no-refresh-required and
   // retain its fail-closed default veto, even though the first refresh had
   // already rebuilt Account, Exposure, Safety, and Health successfully.
   SFTSPortfolioRefreshResult startup_portfolio_result;
   startup_portfolio_result.Reset();

   string startup_portfolio_error="";

   if(!m_portfolio_engine.RefreshFromBroker(
         startup_portfolio_result,
         startup_portfolio_error,
         false))
     {
      error_message=
         startup_portfolio_error;

      if(StringLen(error_message)==0)
         error_message=
            startup_portfolio_result.error_message;

      if(StringLen(error_message)==0)
        {
         error_message=
            StringFormat(
               "Startup Portfolio refresh API failed. Result=%d Valid=%s "
               "Completed=%s Account=%s Exposure=%s Safety=%s "
               "Health=%s Veto=%s.",
               (int)startup_portfolio_result.result,
               startup_portfolio_result.valid ? "true" : "false",
               startup_portfolio_result.completed ? "true" : "false",
               startup_portfolio_result.account_refreshed ? "true" : "false",
               startup_portfolio_result.exposure_rebuilt ? "true" : "false",
               startup_portfolio_result.safety_evaluated ? "true" : "false",
               startup_portfolio_result.health_evaluated ? "true" : "false",
               startup_portfolio_result.capital_safety_veto ? "true" : "false");
        }

      CloseRuntimeGates();
      return(false);
     }

   const bool startup_portfolio_stages_complete=
      startup_portfolio_result.valid &&
      startup_portfolio_result.completed &&
      startup_portfolio_result.account_refreshed &&
      startup_portfolio_result.exposure_rebuilt &&
      startup_portfolio_result.safety_evaluated &&
      startup_portfolio_result.health_evaluated;

   if(!startup_portfolio_stages_complete ||
      startup_portfolio_result.capital_safety_veto)
     {
      error_message=
         startup_portfolio_result.error_message;

      if(StringLen(error_message)==0)
        {
         error_message=
            StringFormat(
               "Startup Portfolio veto or incomplete refresh. "
               "Result=%d Valid=%s Completed=%s Account=%s Exposure=%s "
               "Safety=%s Health=%s Veto=%s. "
               "The refresh result is rejected before Portfolio Gate open.",
               (int)startup_portfolio_result.result,
               startup_portfolio_result.valid ? "true" : "false",
               startup_portfolio_result.completed ? "true" : "false",
               startup_portfolio_result.account_refreshed ? "true" : "false",
               startup_portfolio_result.exposure_rebuilt ? "true" : "false",
               startup_portfolio_result.safety_evaluated ? "true" : "false",
               startup_portfolio_result.health_evaluated ? "true" : "false",
               startup_portfolio_result.capital_safety_veto ? "true" : "false");
        }

      const SFTSPortfolioAccountRefreshResult startup_account=
         startup_portfolio_result.account_result;

      const SFTSPortfolioSafetyDecision startup_safety=
         startup_portfolio_result.safety_decision;

      SFTSPortfolioSnapshot startup_snapshot;
      startup_snapshot.Reset();

      string startup_snapshot_error="";

      const bool startup_snapshot_available=
         m_portfolio_engine.GetSnapshot(
            startup_snapshot,
            startup_snapshot_error);

      const bool account_veto=
         startup_account.capital_safety_veto;

      const bool safety_veto=
         startup_safety.capital_safety_veto;

      const bool health_veto=
         startup_snapshot_available &&
         startup_snapshot.capital_safety_veto;

      string veto_source="UNATTRIBUTED";

      if(!startup_account.connection_available ||
         !startup_safety.connected)
         veto_source="CONNECTION";

      else
      if(!startup_account.trade_allowed ||
         !startup_safety.trade_allowed)
         veto_source="TRADE_PERMISSION";

      else
      if(startup_account.margin_limit_breached)
         veto_source="MARGIN_USAGE_LIMIT";

      else
      if(startup_account.free_margin_limit_breached)
         veto_source="FREE_MARGIN_LIMIT";

      else
      if(startup_account.drawdown_limit_breached)
         veto_source="DRAWDOWN_LIMIT";

      else
      if(startup_safety.reconciliation_required ||
         (startup_snapshot_available &&
          startup_snapshot.reconciliation_required))
         veto_source="RECONCILIATION_REQUIRED";

      else
      if(startup_safety.veto_count>0 ||
         startup_safety.limit_breached)
         veto_source="PORTFOLIO_LIMIT";

      else
      if(health_veto)
         veto_source="PORTFOLIO_HEALTH";

      else
      if(account_veto)
         veto_source="ACCOUNT_STATE";

      else
      if(safety_veto)
         veto_source="SAFETY_COORDINATOR";

      PrintFormat(
         "[Failure_To_Success] Startup Portfolio rejected | "
         "source=%s | result=%s | valid=%s | completed=%s | "
         "aggregate_veto=%s | account_veto=%s | safety_veto=%s | "
         "health_veto=%s | snapshot=%s | "
         "connected=%s | trade_allowed=%s | "
         "margin_breach=%s | free_margin_breach=%s | "
         "drawdown_breach=%s | reconciliation=%s | "
         "limit_warning=%s | limit_breached=%s | "
         "evaluations=%d | warnings=%d | breaches=%d | vetoes=%d | "
         "equity=%.2f | margin_usage=%.4f | margin_level=%.4f | "
         "equity_drawdown=%.4f | gross_exposure=%.4f | "
         "net_exposure=%.4f | concentration=%.4f | "
         "primary_reason=%s | refresh_message=%s | "
         "account_message=%s | safety_message=%s | "
         "snapshot_health=%s | snapshot_error=%s | refresh_error=%s",
         veto_source,
         FTSPortfolioRefreshResultToString(
            startup_portfolio_result.result),
         startup_portfolio_result.valid ? "true" : "false",
         startup_portfolio_result.completed ? "true" : "false",
         startup_portfolio_result.capital_safety_veto ? "true" : "false",
         account_veto ? "true" : "false",
         safety_veto ? "true" : "false",
         health_veto ? "true" : "false",
         startup_snapshot_available ? "available" : "unavailable",
         startup_account.connection_available ? "true" : "false",
         startup_account.trade_allowed ? "true" : "false",
         startup_account.margin_limit_breached ? "true" : "false",
         startup_account.free_margin_limit_breached ? "true" : "false",
         startup_account.drawdown_limit_breached ? "true" : "false",
         startup_safety.reconciliation_required ? "true" : "false",
         startup_safety.limit_warning ? "true" : "false",
         startup_safety.limit_breached ? "true" : "false",
         startup_safety.evaluation_count,
         startup_safety.warning_count,
         startup_safety.breach_count,
         startup_safety.veto_count,
         startup_safety.account_equity,
         startup_safety.margin_usage_percent,
         startup_account.margin_level_percent,
         startup_safety.equity_drawdown_percent,
         startup_safety.gross_exposure_percent,
         startup_safety.net_exposure_percent,
         startup_safety.maximum_concentration_percent,
         startup_safety.primary_reason,
         startup_portfolio_result.message,
         startup_account.message,
         startup_safety.message,
         startup_snapshot_available ?
            startup_snapshot.health_message :
            "snapshot-unavailable",
         startup_snapshot_error,
         startup_portfolio_result.error_message);

      const bool management_only_allowed=
         m_config.allow_existing_position_management_when_gated &&
         startup_portfolio_stages_complete &&
         startup_snapshot_available &&
         startup_snapshot.valid &&
         startup_snapshot.running &&
         startup_snapshot.synchronized &&
         !startup_safety.reconciliation_required &&
         !startup_snapshot.reconciliation_required &&
         startup_account.connection_available &&
         startup_account.trade_allowed &&
         m_position_management_engine.IsRunning() &&
         m_trade_lifecycle_engine.IsRunning() &&
         m_portfolio_engine.IsRunning() &&
         m_recovery_engine.IsRunning();

      if(!management_only_allowed)
        {
         CloseRuntimeGates();
         return(false);
        }

      const string management_reason=
         StringFormat(
            "Portfolio capital-safety veto: source=%s; %s",
            veto_source,
            startup_safety.primary_reason);

      ApplyManagementOnlyGates(management_reason);
      m_health.latest_recovery_time=FTSIntegrationSafeCurrentTime();

      PrintFormat(
         "[Failure_To_Success] Management-only startup accepted | "
         "reason=%s | recovery_gate=%s | portfolio_gate=%s | "
         "lifecycle_gate=%s | position_management=%s | "
         "trading_gate=closed | entries=disabled | execution=disabled",
         management_reason,
         m_recovery_gate_open ? "open" : "closed",
         m_portfolio_gate_open ? "open" : "closed",
         m_lifecycle_gate_open ? "open" : "closed",
         m_position_management_enabled ? "enabled" : "disabled");

      error_message=management_reason;
      return(true);
     }

   m_management_only_mode=false;
   m_management_only_reason="";

   PrintFormat(
      "[Failure_To_Success] Startup Portfolio refresh accepted | "
      "result=%s | connected=%s | trade_allowed=%s | "
      "margin_breach=%s | free_margin_breach=%s | "
      "drawdown_breach=%s | reconciliation=%s | "
      "warnings=%d | breaches=%d | vetoes=%d | "
      "equity=%.2f | margin_usage=%.4f | margin_level=%.4f | "
      "equity_drawdown=%.4f | gross_exposure=%.4f | "
      "net_exposure=%.4f | primary_reason=%s | message=%s",
      FTSPortfolioRefreshResultToString(
         startup_portfolio_result.result),
      startup_portfolio_result.account_result.connection_available ?
         "true" : "false",
      startup_portfolio_result.account_result.trade_allowed ?
         "true" : "false",
      startup_portfolio_result.account_result.margin_limit_breached ?
         "true" : "false",
      startup_portfolio_result.account_result.free_margin_limit_breached ?
         "true" : "false",
      startup_portfolio_result.account_result.drawdown_limit_breached ?
         "true" : "false",
      startup_portfolio_result.safety_decision.reconciliation_required ?
         "true" : "false",
      startup_portfolio_result.safety_decision.warning_count,
      startup_portfolio_result.safety_decision.breach_count,
      startup_portfolio_result.safety_decision.veto_count,
      startup_portfolio_result.safety_decision.account_equity,
      startup_portfolio_result.safety_decision.margin_usage_percent,
      startup_portfolio_result.account_result.margin_level_percent,
      startup_portfolio_result.safety_decision.equity_drawdown_percent,
      startup_portfolio_result.safety_decision.gross_exposure_percent,
      startup_portfolio_result.safety_decision.net_exposure_percent,
      startup_portfolio_result.safety_decision.primary_reason,
      startup_portfolio_result.message);

   // Synchronization and reconciliation are Portfolio Engine snapshot
   // states, not fields of SFTSPortfolioRefreshResult.
   SFTSPortfolioSnapshot startup_portfolio_snapshot;
   startup_portfolio_snapshot.Reset();

   string startup_portfolio_snapshot_error="";

   if(!m_portfolio_engine.GetSnapshot(
         startup_portfolio_snapshot,
         startup_portfolio_snapshot_error))
     {
      error_message=
         startup_portfolio_snapshot_error;

      if(StringLen(error_message)==0)
         error_message=
            "Startup Portfolio snapshot could not be obtained.";

      CloseRuntimeGates();

      return(false);
     }

   if(!startup_portfolio_snapshot.valid ||
      !startup_portfolio_snapshot.running ||
      !startup_portfolio_snapshot.synchronized ||
      !startup_portfolio_snapshot.operational ||
      startup_portfolio_snapshot.limit_breached ||
      startup_portfolio_snapshot.reconciliation_required ||
      startup_portfolio_snapshot.capital_safety_veto)
     {
      error_message=
         startup_portfolio_snapshot.last_error;

      if(StringLen(error_message)==0)
        {
         error_message=
            StringFormat(
               "Startup Portfolio snapshot is not safe. Valid=%s Running=%s "
               "Synchronized=%s Operational=%s LimitBreached=%s "
               "Reconciliation=%s Veto=%s.",
               startup_portfolio_snapshot.valid ? "true" : "false",
               startup_portfolio_snapshot.running ? "true" : "false",
               startup_portfolio_snapshot.synchronized ? "true" : "false",
               startup_portfolio_snapshot.operational ? "true" : "false",
               startup_portfolio_snapshot.limit_breached ? "true" : "false",
               startup_portfolio_snapshot.reconciliation_required ? "true" : "false",
               startup_portfolio_snapshot.capital_safety_veto ? "true" : "false");
        }

      CloseRuntimeGates();

      return(false);
     }

   string synchronization_error="";

   if(!SynchronizeRuntimeGates(
         synchronization_error))
     {
      error_message=
         synchronization_error;

      if(StringLen(error_message)==0)
        {
         SFTSPositionManagementSnapshot position_snapshot;
         position_snapshot.Reset();

         SFTSTradeLifecycleEngineSnapshot lifecycle_snapshot;
         lifecycle_snapshot.Reset();

         SFTSPortfolioSnapshot portfolio_snapshot;
         portfolio_snapshot.Reset();

         SFTSRecoverySnapshot recovery_snapshot;
         recovery_snapshot.Reset();

         string position_snapshot_error="";
         string lifecycle_snapshot_error="";
         string portfolio_snapshot_error="";
         string recovery_snapshot_error="";

         const bool position_snapshot_ok=
            m_position_management_engine.GetSnapshot(
               position_snapshot,
               position_snapshot_error);

         const bool lifecycle_snapshot_ok=
            m_trade_lifecycle_engine.GetSnapshot(
               lifecycle_snapshot,
               lifecycle_snapshot_error);

         const bool portfolio_snapshot_ok=
            m_portfolio_engine.GetSnapshot(
               portfolio_snapshot,
               portfolio_snapshot_error);

         const bool recovery_snapshot_ok=
            m_recovery_engine.GetSnapshot(
               recovery_snapshot,
               recovery_snapshot_error);

         error_message=
            StringFormat(
               "Startup gate synchronization failed. Gates: Recovery=%s "
               "Portfolio=%s Lifecycle=%s Health=%s. "
               "Position[ok=%s running=%s operational=%s recovery=%s warning=%s] "
               "Lifecycle[ok=%s running=%s operational=%s analytics=%s "
               "reconciliation=%s warning=%s] "
               "Portfolio[ok=%s running=%s synchronized=%s operational=%s "
               "reconciliation=%s veto=%s] "
               "Recovery[ok=%s state=%d health=%d result=%d running=%s "
               "scan=%s analysis=%s reconstruction=%s synchronized=%s "
               "reconciliation=%s veto=%s operational=%s].",
               m_recovery_gate_open ? "open" : "closed",
               m_portfolio_gate_open ? "open" : "closed",
               m_lifecycle_gate_open ? "open" : "closed",
               m_health_gate_open ? "open" : "closed",
               position_snapshot_ok ? "true" : "false",
               position_snapshot.running ? "true" : "false",
               position_snapshot.operational ? "true" : "false",
               position_snapshot.recovery_required ? "true" : "false",
               position_snapshot.capital_safety_warning ? "true" : "false",
               lifecycle_snapshot_ok ? "true" : "false",
               lifecycle_snapshot.running ? "true" : "false",
               lifecycle_snapshot.operational ? "true" : "false",
               lifecycle_snapshot.analytics_synchronized ? "true" : "false",
               lifecycle_snapshot.reconciliation_required ? "true" : "false",
               lifecycle_snapshot.capital_safety_warning ? "true" : "false",
               portfolio_snapshot_ok ? "true" : "false",
               portfolio_snapshot.running ? "true" : "false",
               portfolio_snapshot.synchronized ? "true" : "false",
               portfolio_snapshot.operational ? "true" : "false",
               portfolio_snapshot.reconciliation_required ? "true" : "false",
               portfolio_snapshot.capital_safety_veto ? "true" : "false",
               recovery_snapshot_ok ? "true" : "false",
               (int)recovery_snapshot.engine_state,
               (int)recovery_snapshot.health,
               (int)recovery_snapshot.latest_result,
               recovery_snapshot.running ? "true" : "false",
               recovery_snapshot.scan_complete ? "true" : "false",
               recovery_snapshot.analysis_complete ? "true" : "false",
               recovery_snapshot.reconstruction_complete ? "true" : "false",
               recovery_snapshot.synchronized ? "true" : "false",
               recovery_snapshot.reconciliation_required ? "true" : "false",
               recovery_snapshot.capital_safety_veto ? "true" : "false",
               recovery_snapshot.operational ? "true" : "false");
        }

      CloseRuntimeGates();

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Phase 26 Part 6J Part 1                                          |
//| Market-analysis live visualization adapter helpers.              |
//+------------------------------------------------------------------+
ENUM_FTS_VISUALIZATION_ANALYSIS_DIRECTION
MapVisualizationTrend(
   const ENUM_FTS_MARKET_TREND trend)
  {
   if(trend==FTS_TREND_BULLISH)
      return(FTS_VISUALIZATION_ANALYSIS_BULLISH);

   if(trend==FTS_TREND_BEARISH)
      return(FTS_VISUALIZATION_ANALYSIS_BEARISH);

   if(trend==FTS_TREND_RANGE)
      return(FTS_VISUALIZATION_ANALYSIS_NEUTRAL);

   return(FTS_VISUALIZATION_ANALYSIS_NONE);
  }

//+------------------------------------------------------------------+
//| Build deterministic visual identity for a swing.                 |
//+------------------------------------------------------------------+
ulong VisualizationSwingId(
   SFTSSwingPoint &swing)
  {
   ulong value=(ulong)swing.time;

   value=value*10+
      (ulong)swing.type;

   if(value==0)
      value=1;

   return(value);
  }

//+------------------------------------------------------------------+
//| Build deterministic visual identity for a structural break.      |
//+------------------------------------------------------------------+
ulong VisualizationBreakId(
   SFTSStructureBreakEvent &event)
  {
   ulong value=(ulong)event.break_time;

   value=value*100+
      (ulong)event.break_type*10+
      (ulong)event.direction;

   if(value==0)
      value=1;

   return(value);
  }

//+------------------------------------------------------------------+
//| Map Liquidity source/side into Visualization type.               |
//+------------------------------------------------------------------+
ENUM_FTS_VISUALIZATION_LIQUIDITY_TYPE
MapVisualizationLiquidityType(
   SFTSLiquidityPool &pool)
  {
   if(pool.source_type==FTS_LIQUIDITY_SOURCE_EQUAL_HIGH)
      return(FTS_VISUALIZATION_LIQUIDITY_EQUAL_HIGH);

   if(pool.source_type==FTS_LIQUIDITY_SOURCE_EQUAL_LOW)
      return(FTS_VISUALIZATION_LIQUIDITY_EQUAL_LOW);

   if(pool.side==FTS_LIQUIDITY_BUY_SIDE)
      return(FTS_VISUALIZATION_LIQUIDITY_BUY_SIDE);

   if(pool.side==FTS_LIQUIDITY_SELL_SIDE)
      return(FTS_VISUALIZATION_LIQUIDITY_SELL_SIDE);

   return(FTS_VISUALIZATION_LIQUIDITY_NONE);
  }

//+------------------------------------------------------------------+
//| Return whether a "no persistent history" response is benign.     |
//+------------------------------------------------------------------+
bool IsEmptyVisualizationHistory(
   const string error_message)
  {
   return(
      StringFind(error_message,"No persistent")>=0 ||
      StringFind(error_message,"No confirmed")>=0 ||
      StringFind(error_message,"No active")>=0);
  }

//+------------------------------------------------------------------+
//| Build one synchronized market-analysis Visualization snapshot.   |
//+------------------------------------------------------------------+
bool BuildVisualizationMarketAnalysis(
   const SFTSMarketAnalysisCycleResult &cycle,
   SFTSVisualizationMarketAnalysis     &analysis,
   string                              &error_message)
  {
   analysis.Reset();
   error_message="";

   if(!cycle.valid ||
      !cycle.successful ||
      cycle.cycle_id==0 ||
      cycle.requested_closed_bar_time<=0)
     {
      error_message=
         "Cannot build Visualization analysis from an invalid or unsuccessful closed-bar cycle.";

      return(false);
     }

   if(!m_market_structure_engine.IsInitialized() ||
      !m_market_structure_engine.IsRunning() ||
      !m_market_structure_engine.IsValid() ||
      !m_liquidity_engine.IsInitialized() ||
      !m_liquidity_engine.IsRunning() ||
      !m_liquidity_engine.IsValid() ||
      !m_order_block_engine.IsInitialized() ||
      !m_order_block_engine.IsRunning() ||
      !m_order_block_engine.IsValid())
     {
      error_message=
         "Market Structure, Liquidity, and Order Block engines must be operational before Visualization mapping.";

      return(false);
     }

   analysis.analysis_id=cycle.cycle_id;
   analysis.symbol=m_config.symbol;
   analysis.timeframe=m_config.chart_timeframe;
   analysis.closed_bar_time=cycle.requested_closed_bar_time;
   analysis.bias=MapVisualizationTrend(cycle.primary_trend);

   // ---------------------------------------------------------------
   // Market Structure: confirmed BOS/CHOCH first, swings second.
   //
   // Break events are visualization-critical and must never be
   // displaced by raw swing history in the bounded marker array.
   // ---------------------------------------------------------------
   SFTSStructureBreakEvent breaks[];
   int break_count=0;
   string break_error="";

   const bool breaks_copied=
      m_market_structure_engine.CopyBreaks(
         breaks,
         break_count,
         break_error);

   if(!breaks_copied &&
      !IsEmptyVisualizationHistory(break_error))
     {
      ArrayFree(breaks);

      error_message=
         "Market Structure break-history copy failed: "+
         break_error;

      return(false);
     }

   const int break_capacity=
      MathMin(
         FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS,
         MathMax(
            1,
            FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS*3/4));

   const int break_start=
      MathMax(
         0,
         break_count-break_capacity);

   for(int i=break_start;
       i<break_count &&
       analysis.structure_marker_count<
          FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS;
       i++)
     {
      SFTSStructureBreakEvent event=breaks[i];

      if(!event.valid ||
         !event.confirmed ||
         event.break_time<=0 ||
         !MathIsValidNumber(event.broken_level) ||
         event.broken_level<=0.0)
         continue;

      if(event.symbol!=m_config.symbol ||
         event.timeframe!=m_config.chart_timeframe)
         continue;

      if(event.break_type!=FTS_BREAK_BOS &&
         event.break_type!=FTS_BREAK_CHOCH)
         continue;

      SFTSVisualizationStructureMarker marker;
      marker.Reset();

      marker.marker_id=VisualizationBreakId(event);

      // Phase 19 Part 8B: bind every BOS/CHOCH visualization marker
      // to the authoritative committed closed-bar analysis cycle.
      // The structure-event fingerprint is deterministic for the
      // symbol, timeframe, broken swing, break time, type and direction.
      marker.analysis_cycle_id=cycle.cycle_id;
      marker.snapshot_generation=0; // Bound transactionally by the Visualization Snapshot Coordinator.
      marker.event_fingerprint=
         FTSBuildStructureEventFingerprint(
            m_config.symbol,
            m_config.chart_timeframe,
            event);
      marker.committed=
         cycle.upstream_analysis_committed &&
         cycle.pipeline_audit.committed;

      marker.structure_type=
         event.break_type==FTS_BREAK_BOS ?
         FTS_VISUALIZATION_STRUCTURE_BOS :
         FTS_VISUALIZATION_STRUCTURE_CHOCH;

      marker.direction=
         event.direction==FTS_BREAK_DIRECTION_BULLISH ?
         FTS_VISUALIZATION_ANALYSIS_BULLISH :
         (event.direction==FTS_BREAK_DIRECTION_BEARISH ?
          FTS_VISUALIZATION_ANALYSIS_BEARISH :
          FTS_VISUALIZATION_ANALYSIS_NEUTRAL);

      marker.segment_start_time=
         event.broken_swing.valid &&
         event.broken_swing.time>0 &&
         event.broken_swing.time<=event.break_time ?
         event.broken_swing.time :
         0;

      marker.event_time=event.break_time;
      marker.price=event.broken_level;
      marker.confirmed=true;
      marker.active=true;

      if(marker.analysis_cycle_id==0 ||
         StringLen(marker.event_fingerprint)==0 ||
         !marker.committed)
         continue;

      marker.valid=true;

      marker.label=
         event.break_type==FTS_BREAK_BOS ?
         "BOS" :
         "CHOCH";

      analysis.structure_markers[
         analysis.structure_marker_count]=marker;

      analysis.structure_marker_count++;
     }

   ArrayFree(breaks);

   // Use remaining capacity for swings. Raw SH/SL labels remain subject
   // to Visualization configuration and are hidden by default.
   SFTSSwingPoint swings[];
   int swing_count=0;
   string swing_error="";

   const bool swings_copied=
      m_market_structure_engine.CopySwings(
         swings,
         swing_count,
         swing_error);

   if(!swings_copied &&
      !IsEmptyVisualizationHistory(swing_error))
     {
      ArrayFree(swings);

      error_message=
         "Market Structure swing-history copy failed: "+
         swing_error;

      return(false);
     }

   const int remaining_swing_slots=
      FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS-
      analysis.structure_marker_count;

   const int swing_start=
      MathMax(
         0,
         swing_count-remaining_swing_slots);

   for(int i=swing_start;
       i<swing_count &&
       analysis.structure_marker_count<
          FTS_VISUALIZATION_MAX_STRUCTURE_MARKERS;
       i++)
     {
      SFTSSwingPoint swing=swings[i];

      if(!swing.valid ||
         !swing.confirmed ||
         swing.time<=0 ||
         !MathIsValidNumber(swing.price) ||
         swing.price<=0.0)
         continue;

      if(swing.timeframe!=m_config.chart_timeframe)
         continue;

      SFTSVisualizationStructureMarker marker;
      marker.Reset();

      marker.marker_id=VisualizationSwingId(swing);

      marker.structure_type=
         swing.type==FTS_SWING_HIGH ?
         FTS_VISUALIZATION_STRUCTURE_SWING_HIGH :
         (swing.type==FTS_SWING_LOW ?
          FTS_VISUALIZATION_STRUCTURE_SWING_LOW :
          FTS_VISUALIZATION_STRUCTURE_NONE);

      if(marker.structure_type==
         FTS_VISUALIZATION_STRUCTURE_NONE)
         continue;

      marker.direction=
         swing.type==FTS_SWING_HIGH ?
         FTS_VISUALIZATION_ANALYSIS_BEARISH :
         FTS_VISUALIZATION_ANALYSIS_BULLISH;

      marker.segment_start_time=0;
      marker.event_time=swing.time;
      marker.price=swing.price;
      marker.analysis_cycle_id=cycle.cycle_id;
      marker.snapshot_generation=0;
      marker.event_fingerprint=
         StringFormat("SWING|%I64u|%I64d|%.8f",marker.marker_id,(long)swing.time,swing.price);
      marker.committed=cycle.upstream_analysis_committed && cycle.pipeline_audit.committed;
      marker.confirmed=swing.confirmed;
      marker.active=true;
      marker.valid=true;

      marker.label=
         swing.type==FTS_SWING_HIGH ?
         "SH" :
         "SL";

      analysis.structure_markers[
         analysis.structure_marker_count]=marker;

      analysis.structure_marker_count++;
     }

   ArrayFree(swings);

   // ---------------------------------------------------------------
   // Liquidity: newest targetable or recently swept pools.
   // ---------------------------------------------------------------
   SFTSLiquidityPool pools[];
   int pool_count=0;
   string pool_error="";

   const bool pools_copied=
      m_liquidity_engine.CopyPools(
         pools,
         pool_count,
         pool_error);

   if(!pools_copied &&
      !IsEmptyVisualizationHistory(pool_error))
     {
      ArrayFree(pools);

      error_message=
         "Liquidity pool-history copy failed: "+
         pool_error;

      return(false);
     }

   const int pool_start=
      MathMax(
         0,
         pool_count-
         FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS);

   for(int i=pool_start;
       i<pool_count &&
       analysis.liquidity_level_count<
          FTS_VISUALIZATION_MAX_LIQUIDITY_LEVELS;
       i++)
     {
      SFTSLiquidityPool pool=pools[i];

      if(!pool.valid ||
         pool.pool_id==0 ||
         pool.symbol!=m_config.symbol ||
         pool.timeframe!=m_config.chart_timeframe ||
         !MathIsValidNumber(pool.level) ||
         pool.level<=0.0)
         continue;

      if(!pool.active &&
         !pool.swept)
         continue;

      const ENUM_FTS_VISUALIZATION_LIQUIDITY_TYPE visual_type=
         MapVisualizationLiquidityType(pool);

      if(visual_type==
         FTS_VISUALIZATION_LIQUIDITY_NONE)
         continue;

      SFTSVisualizationLiquidityLevel level;
      level.Reset();

      level.liquidity_id=pool.pool_id;

      // Phase 19 Part 8C: bind each visualization Liquidity level to
      // the authoritative committed closed-bar snapshot that exported
      // the pool. SFTSLiquidityPool is the persistent pool contract and
      // does not retain the transient committed-event record ID, so the
      // immutable pool identity is used as the visualization provenance
      // identity for the committed pool-state event.
      level.liquidity_event_id=pool.pool_id;
      level.analysis_cycle_id=cycle.cycle_id;
      level.snapshot_generation=0; // Bound transactionally by the Visualization Snapshot Coordinator.
      level.event_fingerprint=
         FTSBuildLiquidityEventFingerprint(
            pool.symbol,
            pool.timeframe,
            pool.pool_id,
            pool.swept ?
               FTS_LIQUIDITY_EVENT_SWEEP :
               FTS_LIQUIDITY_EVENT_TOUCH,
            pool.creation_time,
            pool.sweep_time>0 ?
               pool.sweep_time :
               cycle.requested_closed_bar_time,
            pool.level,
            pool.zone_low,
            pool.zone_high);
      level.committed=
         cycle.upstream_analysis_committed &&
         cycle.pipeline_audit.committed;

      level.liquidity_type=visual_type;
      level.price=pool.level;
      level.detection_time=pool.creation_time;
      level.expiration_time=pool.expiry_time;
      level.touch_count=pool.touch_count;
      level.strength=MathMax(0.0,pool.score);
      level.swept=pool.swept;
      level.consumed=pool.consumed;
      level.invalidated=pool.invalidated;
      level.active=
         pool.active &&
         !pool.consumed &&
         !pool.invalidated;

      if(level.liquidity_event_id==0 ||
         level.analysis_cycle_id==0 ||
         StringLen(level.event_fingerprint)==0 ||
         !level.committed)
         continue;

      level.valid=true;

      if(pool.equal_level_pool)
         level.label=
            pool.side==FTS_LIQUIDITY_BUY_SIDE ?
            "Equal High Liquidity" :
            "Equal Low Liquidity";
      else
         level.label=
            pool.side==FTS_LIQUIDITY_BUY_SIDE ?
            "Buy-Side Liquidity" :
            "Sell-Side Liquidity";

      analysis.liquidity_levels[
         analysis.liquidity_level_count]=level;

      analysis.liquidity_level_count++;
     }

   ArrayFree(pools);

   // ---------------------------------------------------------------
   // Order Blocks: newest active or partially mitigated zones.
   // ---------------------------------------------------------------
   SFTSOrderBlock blocks[];
   int block_count=0;
   string block_error="";

   const bool blocks_copied=
      m_order_block_engine.CopyBlocks(
         blocks,
         block_count,
         block_error);

   if(!blocks_copied &&
      !IsEmptyVisualizationHistory(block_error))
     {
      ArrayFree(blocks);

      error_message=
         "Order Block history copy failed: "+
         block_error;

      return(false);
     }

   const int block_start=
      MathMax(
         0,
         block_count-
         FTS_VISUALIZATION_MAX_ORDER_BLOCK_ZONES);

   const int timeframe_seconds=
      MathMax(
         60,
         PeriodSeconds(m_config.chart_timeframe));

   ulong best_active_bullish_id=0;
   ulong best_active_bearish_id=0;
   double best_active_bullish_score=-1.0;
   double best_active_bearish_score=-1.0;

   for(int i=block_start;
       i<block_count &&
       analysis.order_block_count<
          FTS_VISUALIZATION_MAX_ORDER_BLOCK_ZONES;
       i++)
     {
      SFTSOrderBlock block=blocks[i];

      if(!block.valid ||
         block.order_block_id==0 ||
         block.symbol!=m_config.symbol ||
         block.timeframe!=m_config.chart_timeframe ||
         !MathIsValidNumber(block.zone_high) ||
         !MathIsValidNumber(block.zone_low) ||
         block.zone_high<=block.zone_low ||
         block.zone_low<=0.0)
         continue;

      const bool terminal_block=
         block.invalidated ||
         block.archived ||
         block.expired ||
         block.fully_mitigated;

      const bool diagnostic_visible=
         m_config.visualization_order_block_diagnostic_mode;

      const bool normal_visible=
         block.active &&
         !terminal_block &&
         (!block.mitigated ||
          m_config.visualization_show_mitigated_order_blocks);

      if(!diagnostic_visible && !normal_visible)
         continue;

      if(block.direction!=FTS_ORDER_BLOCK_BULLISH &&
         block.direction!=FTS_ORDER_BLOCK_BEARISH)
         continue;

      SFTSVisualizationOrderBlockZone zone;
      zone.Reset();

      zone.order_block_id=block.order_block_id;

      // Phase 19 Part 8D: bind the persistent Order Block zone to the
      // immutable committed closed-bar lifecycle snapshot consumed by
      // Visualization. The persistent SFTSOrderBlock contract does not
      // retain its transient committed lifecycle-event record ID, so its
      // stable Order Block identity is used as the visualization event
      // identity while the deterministic lifecycle fingerprint preserves
      // the exact committed state and upstream provenance.
      zone.order_block_event_id=block.order_block_id;
      zone.analysis_cycle_id=cycle.cycle_id;
      zone.snapshot_generation=0; // Bound transactionally by the Visualization Snapshot Coordinator.

      zone.source_structure_event_id=
         cycle.cycle_id;

      zone.source_liquidity_event_id=
         block.liquidity_reference.liquidity_event_id>0 ?
            block.liquidity_reference.liquidity_event_id :
            block.liquidity_reference.liquidity_pool_id;

      const datetime order_block_origin_time=
         block.origin.candle_time>0 ?
            block.origin.candle_time :
            block.candidate_time;

      const datetime order_block_event_time=
         block.last_update_time>0 ?
            block.last_update_time :
            (block.activation_time>0 ?
             block.activation_time :
             block.confirmation_time);

      const string order_block_structure_fingerprint=
         StringFormat(
            "VIS_OB_STRUCTURE|%I64u|%I64d|%s|%d",
            zone.source_structure_event_id,
            (long)block.structure_reference.break_time,
            block.symbol,
            (int)block.timeframe);

      const string order_block_liquidity_fingerprint=
         StringFormat(
            "VIS_OB_LIQUIDITY|%I64u|%I64d|%s|%d",
            zone.source_liquidity_event_id,
            (long)block.liquidity_reference.event_time,
            block.symbol,
            (int)block.timeframe);

      ENUM_FTS_ORDER_BLOCK_EVENT_TYPE visualization_event_type=
         FTS_ORDER_BLOCK_EVENT_ACTIVATED;

      if(block.invalidated)
         visualization_event_type=FTS_ORDER_BLOCK_EVENT_INVALIDATED;
      else if(block.expired)
         visualization_event_type=FTS_ORDER_BLOCK_EVENT_EXPIRED;
      else if(block.archived)
         visualization_event_type=FTS_ORDER_BLOCK_EVENT_ARCHIVED;
      else if(block.fully_mitigated)
         visualization_event_type=FTS_ORDER_BLOCK_EVENT_FULL_MITIGATION;
      else if(block.mitigated)
         visualization_event_type=FTS_ORDER_BLOCK_EVENT_PARTIAL_MITIGATION;

      zone.event_fingerprint=
         FTSBuildOrderBlockLifecycleFingerprint(
            block.symbol,
            block.timeframe,
            block.order_block_id,
            visualization_event_type,
            order_block_origin_time,
            order_block_event_time,
            block.zone_low,
            block.zone_high,
            order_block_structure_fingerprint,
            order_block_liquidity_fingerprint);

      zone.committed=
         cycle.upstream_analysis_committed &&
         cycle.pipeline_audit.committed;

      zone.order_block_type=
         block.direction==FTS_ORDER_BLOCK_BULLISH ?
         FTS_VISUALIZATION_ORDER_BLOCK_BULLISH :
         FTS_VISUALIZATION_ORDER_BLOCK_BEARISH;

      const bool executable_geometry_valid=
         block.execution_refined &&
         block.execution_start_time>0 &&
         block.execution_end_time>=block.execution_start_time &&
         block.execution_low>0.0 &&
         block.execution_high>block.execution_low;

      zone.reconstructed_base=
         executable_geometry_valid ||
         (block.base_reconstructed &&
          block.base_start_time>0 &&
          block.base_end_time>=block.base_start_time);

      zone.start_time=
         executable_geometry_valid ?
         block.execution_start_time :
         (zone.reconstructed_base ?
          block.base_start_time :
          (block.origin.candle_time>0 ?
           block.origin.candle_time :
           (block.activation_time>0 ? block.activation_time : block.candidate_time)));

      zone.base_end_time=
         executable_geometry_valid ?
         block.execution_end_time :
         (zone.reconstructed_base ? block.base_end_time : zone.start_time);

      if(zone.start_time<=0 || zone.base_end_time<zone.start_time)
         continue;

      datetime lifecycle_end_time=0;

      if(block.archival_time>0)
         lifecycle_end_time=block.archival_time;
      else if(block.expiry_time>0)
         lifecycle_end_time=block.expiry_time;
      else if(block.invalidation_time>0)
         lifecycle_end_time=block.invalidation_time;
      else if(block.full_mitigation_time>0)
         lifecycle_end_time=block.full_mitigation_time;

      if(block.active &&
         !block.invalidated &&
         !block.expired &&
         !block.archived &&
         !block.fully_mitigated)
        {
         zone.end_time=
            MathMax(
               cycle.requested_closed_bar_time+
                  timeframe_seconds*20,
               zone.base_end_time+
                  timeframe_seconds);
        }
      else
        {
         zone.end_time=
            MathMax(
               lifecycle_end_time>0 ?
               lifecycle_end_time :
               cycle.requested_closed_bar_time,
               zone.base_end_time+
                  timeframe_seconds);
        }

      zone.upper_price=block.zone_high;
      zone.lower_price=block.zone_low;
      zone.strength=MathMax(0.0,block.score);
      zone.mitigated=block.mitigated;
      zone.invalidated=block.invalidated;
      zone.consumed=
         block.fully_mitigated ||
         block.archived ||
         block.expired;

      zone.active=
         block.active &&
         !zone.invalidated &&
         !zone.consumed;

      if(zone.order_block_event_id==0 ||
         zone.analysis_cycle_id==0 ||
         zone.source_structure_event_id==0 ||
         StringLen(zone.event_fingerprint)==0 ||
         !zone.committed)
         continue;

      zone.valid=true;

      string lifecycle_state=
         FTSOrderBlockStateToString(block.state);

      zone.label=
         StringFormat(
            "%s Order Block | %s | ID=%I64u",
            block.direction==FTS_ORDER_BLOCK_BULLISH ?
               "Bullish" :
               "Bearish",
            lifecycle_state,
            block.order_block_id);

      analysis.order_blocks[
         analysis.order_block_count]=zone;

      if(zone.active && block.IsTargetable())
        {
         if(block.direction==FTS_ORDER_BLOCK_BULLISH &&
            block.score>best_active_bullish_score)
           {
            best_active_bullish_score=block.score;
            best_active_bullish_id=block.order_block_id;
           }
         else if(block.direction==FTS_ORDER_BLOCK_BEARISH &&
                 block.score>best_active_bearish_score)
           {
            best_active_bearish_score=block.score;
            best_active_bearish_id=block.order_block_id;
           }
        }

      analysis.order_block_count++;
     }

   if(m_config.visualization_order_block_diagnostic_mode)
     {
      int active_count=0;
      int mitigated_count=0;
      int invalidated_count=0;
      int consumed_count=0;

      for(int diagnostic_index=0;
          diagnostic_index<analysis.order_block_count;
          diagnostic_index++)
        {
         SFTSVisualizationOrderBlockZone diagnostic_zone=
            analysis.order_blocks[diagnostic_index];

         if(diagnostic_zone.active) active_count++;
         if(diagnostic_zone.mitigated) mitigated_count++;
         if(diagnostic_zone.invalidated) invalidated_count++;
         if(diagnostic_zone.consumed) consumed_count++;
        }

      PrintFormat(
         "[Failure_To_Success] OB diagnostic publication | symbol=%s | timeframe=%s | source_blocks=%d | published=%d | active=%d | mitigated=%d | invalidated=%d | consumed=%d | best_active_bullish_id=%I64u | best_active_bullish_score=%.2f | best_active_bearish_id=%I64u | best_active_bearish_score=%.2f",
         m_config.symbol,
         EnumToString(m_config.chart_timeframe),
         block_count,
         analysis.order_block_count,
         active_count,
         mitigated_count,
         invalidated_count,
         consumed_count,
         best_active_bullish_id,
         MathMax(0.0,best_active_bullish_score),
         best_active_bearish_id,
         MathMax(0.0,best_active_bearish_score));
     }

   ArrayFree(blocks);

   analysis.analysis_complete=true;
   analysis.valid=true;

   analysis.message=
      StringFormat(
         "Live market analysis mapped: Structure=%d Liquidity=%d OrderBlocks=%d.",
         analysis.structure_marker_count,
         analysis.liquidity_level_count,
         analysis.order_block_count);

   // Full transport validation occurs after the coordinator binds its own
   // snapshot generation to every record, immediately before commit.
   return(true);
  }

//+------------------------------------------------------------------+
//| Initialize one immutable committed Visualization render context. |
//+------------------------------------------------------------------+
bool InitializeVisualizationRenderContext(
   const ulong analysis_cycle_id,
   const ulong snapshot_generation,
   const datetime closed_bar_time,
   SFTSVisualizationRendererRequest &context,
   string &error_message)
  {
   context.Reset();
   error_message="";

   if(analysis_cycle_id==0 ||
      snapshot_generation==0 ||
      closed_bar_time<=0 ||
      StringLen(m_config.symbol)==0 ||
      m_config.chart_timeframe==PERIOD_CURRENT)
     {
      error_message=
         "Visualization render-context provenance is incomplete.";
      return(false);
     }

   datetime publication_time=FTSIntegrationSafeCurrentTime();
   if(publication_time<closed_bar_time)
      publication_time=closed_bar_time;

   context.context_id=analysis_cycle_id;
   context.analysis_cycle_id=analysis_cycle_id;
   context.snapshot_generation=snapshot_generation;
   context.symbol=m_config.symbol;
   context.timeframe=m_config.chart_timeframe;
   context.closed_bar_time=closed_bar_time;
   context.publication_time=publication_time;
   context.context_fingerprint=
      StringFormat(
         "FTS_VIS_RENDER|%s|%d|%I64u|%I64u|%I64d",
         context.symbol,
         (int)context.timeframe,
         context.analysis_cycle_id,
         context.snapshot_generation,
         (long)context.closed_bar_time);
   context.snapshot_committed=true;
   context.valid=true;

   return(true);
  }

//+------------------------------------------------------------------+
//| Resolve committed provenance for non-analysis render operations.  |
//+------------------------------------------------------------------+
bool ResolveVisualizationRenderProvenance(
   ulong &analysis_cycle_id,
   ulong &snapshot_generation,
   datetime &closed_bar_time,
   string &error_message)
  {
   analysis_cycle_id=0;
   snapshot_generation=0;
   closed_bar_time=0;
   error_message="";

   SFTSVisualizationRenderContext committed_context;
   committed_context.Reset();
   if(!m_visualization_snapshot_coordinator.GetLatestRenderContext(
         committed_context,error_message))
     {
      error_message="No coordinator-committed Visualization provenance is available: "+error_message;
      return(false);
     }

   analysis_cycle_id=committed_context.provenance.analysis_cycle_id;
   snapshot_generation=committed_context.provenance.snapshot_generation;
   closed_bar_time=committed_context.provenance.closed_bar_time;
   return(true);
  }

//+------------------------------------------------------------------+
//| Render one committed Market Analysis payload.                     |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| Build the Part 6G visualization bundle (FVG zones, MarketContext,  |
//| and Previous-Period-Levels) from their committed engine snapshots. |
//| Phase 06 Part C (core-foundation-contracts): all three sources are |
//| now real engines (Phase 01 FVG EventBus wiring, Phase 05 Previous- |
//| Levels activation, Phase 06 Parts A/B MarketContext activation) — |
//| this was not possible before those phases, since MarketContext and |
//| Previous-Levels did not exist as running engines. SFTSVisualization-|
//| Part6GContext.Validate() requires all three *_committed flags, so  |
//| this is correctly all-or-nothing: if either supplementary source   |
//| is not yet available, Part 6G simply does not render that cycle —  |
//| it never fails the market-analysis render itself.                  |
//+------------------------------------------------------------------+
bool BuildVisualizationPart6GContext(
   const ulong analysis_cycle_id,
   const ulong snapshot_generation,
   const datetime closed_bar_time,
   SFTSVisualizationPart6GContext &context,
   string &error_message)
  {
   context.Reset();
   error_message="";

   SFTSFairValueGapSnapshot fvg_snapshot;
   fvg_snapshot.Reset();
   if(!m_fair_value_gap_engine.GetSnapshot(fvg_snapshot,error_message))
      return(false);

   SFTSMarketContextSnapshot market_context_snapshot;
   market_context_snapshot.Reset();
   string market_context_error="";
   const bool market_context_available=
      m_market_context_engine.GetSnapshot(
         market_context_snapshot,market_context_error);

   SFTSPreviousPeriodLevelsSnapshot previous_levels_snapshot;
   previous_levels_snapshot.Reset();
   string previous_levels_error="";
   const bool previous_levels_available=
      m_timeframe_engine.GetPreviousPeriodLevelsSnapshot(
         previous_levels_snapshot,previous_levels_error);

   if(!market_context_available || !previous_levels_available)
     {
      error_message=
         StringFormat(
            "Part 6G context is not yet available: market_context=%s (%s) previous_levels=%s (%s).",
            market_context_available ? "ready" : "unavailable",
            market_context_error,
            previous_levels_available ? "ready" : "unavailable",
            previous_levels_error);
      return(false);
     }

   context.analysis_cycle_id=analysis_cycle_id;
   context.snapshot_generation=snapshot_generation;
   context.symbol=m_config.symbol;
   context.timeframe=m_config.chart_timeframe;
   context.closed_bar_time=closed_bar_time;

   // VIS-C1-008 (layer 2): copy the NEWEST FTS_VISUALIZATION_MAX_FVG_ZONES zones, not the oldest.
   // GetZone() is oldest-first and there are far more zones than the cap, so starting at index 0
   // filled the render buffer with the oldest (all-terminal) FVGs and never reached the active ones.
   // This mirrors the Integration FVG runtime-qualification enumeration, which also takes the newest
   // window (fvg_index >= count-32). Projection-only; no FVG calculation is changed.
   const int zone_count=m_fair_value_gap_engine.ZoneCount();
   const int fvg_start_index=MathMax(0,zone_count-FTS_VISUALIZATION_MAX_FVG_ZONES);
   for(int index=fvg_start_index;
       index<zone_count && context.zone_count<FTS_VISUALIZATION_MAX_FVG_ZONES;
       index++)
     {
      SFTSFairValueGap zone;
      zone.Reset();
      string zone_error="";
      if(!m_fair_value_gap_engine.GetZone(index,zone,zone_error))
         continue;

      context.zones[context.zone_count]=zone;
      context.zone_count++;
     }

   context.market_context=market_context_snapshot;
   context.previous_levels=previous_levels_snapshot;

   context.fvg_snapshot_committed=true;
   context.market_context_committed=true;
   context.previous_levels_committed=true;

   context.context_fingerprint=
      StringFormat(
         "P6G|%s|%d|%I64u|%I64u|%I64d|%s|%s",
         context.symbol,
         (int)context.timeframe,
         context.analysis_cycle_id,
         context.snapshot_generation,
         (long)context.closed_bar_time,
         fvg_snapshot.snapshot_fingerprint,
         market_context_snapshot.range_fingerprint);

   context.valid=true;

   string validation_error="";
   if(!context.Validate(validation_error))
     {
      error_message="Part 6G context failed validation: "+validation_error;
      context.Reset();
      return(false);
     }

   return(true);
  }

bool RenderCommittedVisualizationMarketAnalysis(
   SFTSVisualizationMarketAnalysis &analysis,
   SFTSVisualizationMarketAnalysisResult &result,
   string &error_message)
  {
   result.Reset();
   error_message="";

   SFTSVisualizationSnapshotProvenance provenance;
   provenance.Reset();
   provenance.analysis_cycle_id=analysis.analysis_id;
   provenance.symbol=analysis.symbol;
   provenance.timeframe=analysis.timeframe;
   provenance.closed_bar_time=analysis.closed_bar_time;
   provenance.market_structure_fingerprint=
      StringFormat("MS|%I64u|%d",analysis.analysis_id,analysis.structure_marker_count);
   provenance.liquidity_fingerprint=
      StringFormat("LQ|%I64u|%d",analysis.analysis_id,analysis.liquidity_level_count);
   provenance.order_block_fingerprint=
      StringFormat("OB|%I64u|%d",analysis.analysis_id,analysis.order_block_count);
   provenance.fvg_snapshot_fingerprint=
      StringFormat("FVG|%I64u|%d",analysis.analysis_id,analysis.fair_value_gap_count);
   for(int index=0;index<analysis.structure_marker_count;index++)
      provenance.market_structure_fingerprint+=
         "|"+analysis.structure_markers[index].event_fingerprint;
   for(int index=0;index<analysis.liquidity_level_count;index++)
      provenance.liquidity_fingerprint+=
         "|"+analysis.liquidity_levels[index].event_fingerprint;
   for(int index=0;index<analysis.order_block_count;index++)
      provenance.order_block_fingerprint+=
         "|"+analysis.order_blocks[index].event_fingerprint;
   for(int index=0;index<analysis.fair_value_gap_count;index++)
      provenance.fvg_snapshot_fingerprint+=
         "|"+analysis.fair_value_gaps[index].event_fingerprint;
   provenance.market_structure_committed=true;
   provenance.liquidity_committed=true;
   provenance.order_block_committed=true;
   provenance.fvg_committed=true;
   provenance.valid=true;

   SFTSVisualizationSnapshotPublicationResult publication_result;
   publication_result.Reset();
   if(!m_visualization_snapshot_coordinator.Publish(
         analysis,provenance,publication_result))
     {
      error_message=publication_result.error_message;
      return(false);
     }

   SFTSVisualizationRenderContext committed_context;
   committed_context.Reset();
   if(!m_visualization_snapshot_coordinator.GetLatestRenderContext(
         committed_context,error_message))
      return(false);

   SFTSVisualizationRendererRequest context;
   context.Reset();
   context.context_id=committed_context.publication_id;
   context.analysis_cycle_id=committed_context.provenance.analysis_cycle_id;
   context.snapshot_generation=committed_context.provenance.snapshot_generation;
   context.symbol=committed_context.provenance.symbol;
   context.timeframe=committed_context.provenance.timeframe;
   context.closed_bar_time=committed_context.provenance.closed_bar_time;
   context.publication_time=committed_context.publication_time;
   context.context_fingerprint=committed_context.context_fingerprint;
   context.snapshot_committed=committed_context.committed;
   context.market_analysis=committed_context.market_analysis;
   context.market_analysis_available=true;
   context.valid=committed_context.valid;

   SFTSVisualizationPart6GContext part6g_context;
   part6g_context.Reset();
   string part6g_error="";
   if(BuildVisualizationPart6GContext(
         context.analysis_cycle_id,
         context.snapshot_generation,
         context.closed_bar_time,
         part6g_context,
         part6g_error))
     {
      context.part6g_context=part6g_context;
      context.part6g_available=true;
     }

   SFTSVisualizationRenderResult render_result;
   render_result.Reset();

   if(!m_visualization_engine.Render(
         context,
         render_result,
         error_message))
     {
      result=render_result.market_analysis_result;
      return(false);
     }

   result=render_result.market_analysis_result;
   return(render_result.market_analysis_processed &&
          result.valid &&
          result.successful);
  }

//+------------------------------------------------------------------+
//| Render one committed Trade Plan payload.                          |
//+------------------------------------------------------------------+
bool RenderCommittedVisualizationTradePlan(
   SFTSVisualizationTradePlan &plan,
   SFTSVisualizationTradePlanResult &result,
   string &error_message)
  {
   result.Reset();
   error_message="";

   SFTSVisualizationRenderContext latest_context;
   latest_context.Reset();
   if(!m_visualization_snapshot_coordinator.GetLatestRenderContext(
         latest_context,error_message))
      return(false);

   SFTSVisualizationSnapshotProvenance provenance=latest_context.provenance;
   provenance.snapshot_generation=0;
   provenance.approved_trade_plan_required=true;
   provenance.approved_trade_plan_committed=true;
   provenance.approved_trade_plan_fingerprint=
      StringFormat(
         "ATP|%I64u|%I64u|%.8f|%.8f|%.8f|%.8f",
         plan.candidate_id,
         plan.risk_decision_id,
         plan.entry_price,
         plan.stop_loss_price,
         plan.approved_volume,
         plan.risk_percent);

   SFTSVisualizationSnapshotPublicationResult publication_result;
   publication_result.Reset();
   if(!m_visualization_snapshot_coordinator.Publish(
         latest_context.market_analysis,
         plan,
         true,
         provenance,
         publication_result))
     {
      error_message=publication_result.error_message;
      return(false);
     }

   SFTSVisualizationRenderContext committed_context;
   committed_context.Reset();
   if(!m_visualization_snapshot_coordinator.GetLatestRenderContext(
         committed_context,error_message))
      return(false);

   SFTSVisualizationRendererRequest context;
   context.Reset();
   context.context_id=committed_context.publication_id;
   context.analysis_cycle_id=committed_context.provenance.analysis_cycle_id;
   context.snapshot_generation=committed_context.provenance.snapshot_generation;
   context.symbol=committed_context.provenance.symbol;
   context.timeframe=committed_context.provenance.timeframe;
   context.closed_bar_time=committed_context.provenance.closed_bar_time;
   context.publication_time=committed_context.publication_time;
   context.context_fingerprint=committed_context.context_fingerprint;
   context.snapshot_committed=committed_context.committed;
   context.trade_plan=committed_context.trade_plan;
   context.trade_plan_available=committed_context.trade_plan_available;
   context.valid=committed_context.valid;

   SFTSVisualizationRenderResult render_result;
   render_result.Reset();

   if(!m_visualization_engine.Render(
         context,
         render_result,
         error_message))
     {
      result=render_result.trade_plan_result;
      return(false);
     }

   result=render_result.trade_plan_result;
   return(render_result.trade_plan_processed &&
          result.valid &&
          result.successful);
  }

//+------------------------------------------------------------------+
//| Clear Trade Plan objects through the committed context API.       |
//+------------------------------------------------------------------+
bool ClearCommittedVisualizationTradePlan(
   string &error_message)
  {
   error_message="";

   ulong cycle_id=0;
   ulong generation=0;
   datetime closed_bar_time=0;
   if(!ResolveVisualizationRenderProvenance(
         cycle_id,
         generation,
         closed_bar_time,
         error_message))
      return(false);

   SFTSVisualizationRendererRequest context;
   if(!InitializeVisualizationRenderContext(
         cycle_id,
         generation,
         closed_bar_time,
         context,
         error_message))
      return(false);

   context.clear_trade_plan=true;

   SFTSVisualizationRenderResult render_result;
   render_result.Reset();

   if(!m_visualization_engine.Render(
         context,
         render_result,
         error_message))
      return(false);

   return(render_result.trade_plan_cleared);
  }

//+------------------------------------------------------------------+
//| Render one committed Position Lifecycle payload.                  |
//+------------------------------------------------------------------+
bool RenderCommittedVisualizationPosition(
   SFTSVisualizationPositionSnapshot &snapshot,
   SFTSVisualizationPositionResult &result,
   string &error_message)
  {
   result.Reset();
   error_message="";

   ulong cycle_id=0;
   ulong generation=0;
   datetime closed_bar_time=0;
   if(!ResolveVisualizationRenderProvenance(
         cycle_id,
         generation,
         closed_bar_time,
         error_message))
      return(false);

   SFTSVisualizationRendererRequest context;
   if(!InitializeVisualizationRenderContext(
         cycle_id,
         generation,
         closed_bar_time,
         context,
         error_message))
      return(false);

   context.position_snapshot=snapshot;
   context.position_available=true;

   SFTSVisualizationRenderResult render_result;
   render_result.Reset();

   if(!m_visualization_engine.Render(
         context,
         render_result,
         error_message))
     {
      result=render_result.position_result;
      return(false);
     }

   result=render_result.position_result;
   return(render_result.position_processed &&
          result.valid &&
          result.successful);
  }

//+------------------------------------------------------------------+
//| Render one committed Runtime Dashboard payload.                   |
//+------------------------------------------------------------------+
bool RenderCommittedVisualizationDashboard(
   SFTSVisualizationRuntimeStatus &status,
   SFTSVisualizationDashboardResult &result,
   string &error_message)
  {
   result.Reset();
   error_message="";

   ulong cycle_id=0;
   ulong generation=0;
   datetime closed_bar_time=0;
   if(!ResolveVisualizationRenderProvenance(
         cycle_id,
         generation,
         closed_bar_time,
         error_message))
      return(false);

   SFTSVisualizationRendererRequest context;
   if(!InitializeVisualizationRenderContext(
         cycle_id,
         generation,
         closed_bar_time,
         context,
         error_message))
      return(false);

   context.runtime_status=status;
   context.dashboard_available=true;

   SFTSVisualizationRenderResult render_result;
   render_result.Reset();

   if(!m_visualization_engine.Render(
         context,
         render_result,
         error_message))
     {
      result=render_result.dashboard_result;
      return(false);
     }

   result=render_result.dashboard_result;
   return(render_result.dashboard_processed &&
          result.valid &&
          result.successful);
  }

//+------------------------------------------------------------------+
//| Build and render current closed-bar Market Analysis.             |
//+------------------------------------------------------------------+
bool RenderLiveMarketAnalysis(
   const SFTSMarketAnalysisCycleResult &cycle,
   string                              &error_message)
  {
   error_message="";

   if(!m_visualization_running ||
      !m_visualization_engine.AttemptRecovery())
     {
      error_message=
         "Visualization Engine is not operational.";

      return(false);
     }

   SFTSVisualizationMarketAnalysis analysis;
   analysis.Reset();

   if(!BuildVisualizationMarketAnalysis(
         cycle,
         analysis,
         error_message))
      return(false);

   SFTSVisualizationMarketAnalysisResult result;
   result.Reset();

   if(!RenderCommittedVisualizationMarketAnalysis(
         analysis,
         result,
         error_message))
     {
      m_latest_visualization_market_analysis_result=
         result;

      m_visualization_last_error=
         error_message;

      return(false);
     }

   m_latest_visualization_market_analysis_result=
      result;

   m_visualization_operational=
      m_visualization_engine.IsOperational();

   m_visualization_last_error="";

   return(true);
  }

//+------------------------------------------------------------------+
//| Phase 26 Part 6J Part 2                                          |
//| Entry and Risk live trade-plan visualization adapter.            |
//+------------------------------------------------------------------+
ENUM_FTS_VISUALIZATION_TRADE_DIRECTION
MapVisualizationTradeDirection(
   const ENUM_FTS_ENTRY_DIRECTION direction)
  {
   if(direction==FTS_ENTRY_BUY)
      return(FTS_VISUALIZATION_DIRECTION_BUY);

   if(direction==FTS_ENTRY_SELL)
      return(FTS_VISUALIZATION_DIRECTION_SELL);

   return(FTS_VISUALIZATION_DIRECTION_NONE);
  }

//+------------------------------------------------------------------+
//| Build one validated Visualization trade plan.                    |
//+------------------------------------------------------------------+
bool BuildVisualizationTradePlan(
   SFTSEntryRuntimeResult     &entry_result,
   SFTSRiskRuntimeResult      &risk_result,
   SFTSVisualizationTradePlan &plan,
   string                     &error_message)
  {
   plan.Reset();
   error_message="";

   SFTSEntryCandidate candidate=
      entry_result.candidate;

   SFTSRiskEngineDecision decision=
      risk_result.decision;

   if(!entry_result.valid ||
      !entry_result.successful)
     {
      error_message=
         "Entry runtime result is invalid or unsuccessful.";

      return(false);
     }

   if(!candidate.valid ||
      candidate.candidate_id==0)
     {
      error_message=
         "No valid Entry Candidate exists for trade-plan visualization.";

      return(false);
     }

   if(candidate.symbol!=m_config.symbol ||
      candidate.timeframe!=m_config.chart_timeframe)
     {
      error_message=
         "Entry Candidate identity does not match Integration symbol/timeframe.";

      return(false);
     }

   const ENUM_FTS_VISUALIZATION_TRADE_DIRECTION visual_direction=
      MapVisualizationTradeDirection(
         candidate.direction);

   if(visual_direction==
      FTS_VISUALIZATION_DIRECTION_NONE)
     {
      error_message=
         "Entry Candidate direction cannot be visualized.";

      return(false);
     }

   if(!candidate.entry_price.valid ||
      !candidate.stop_loss.valid ||
      !candidate.take_profit.valid ||
      !candidate.quality_result.valid)
     {
      error_message=
         "Entry Candidate price, Stop Loss, Take Profit, or quality contract is invalid.";

      return(false);
     }

   plan.candidate_id=
      candidate.candidate_id;

   plan.risk_decision_id=
      decision.valid ?
      decision.decision_id :
      0;

   plan.symbol=
      candidate.symbol;

   plan.timeframe=
      candidate.timeframe;

   plan.direction=
      visual_direction;

   plan.creation_time=
      candidate.creation_time;

   plan.expiration_time=
      candidate.expiration_time;

   plan.entry_price=
      candidate.entry_price.calculated_price;

   plan.stop_loss_price=
      candidate.stop_loss.calculated_price;

   plan.approved_volume=
      decision.valid &&
      decision.position_size.valid ?
      MathMax(
         0.0,
         decision.position_size.normalized_volume) :
      0.0;

   plan.risk_percent=
      decision.valid &&
      decision.risk_budget.valid ?
      MathMax(
         0.0,
         decision.risk_budget.approved_risk_percent) :
      0.0;

   plan.quality_score=
      MathMax(
         0.0,
         MathMin(
            100.0,
            candidate.quality_result.final_score));

   plan.enabled_take_profit_count=0;

   for(int index=0;
       index<FTS_VISUALIZATION_MAX_TAKE_PROFITS;
       index++)
     {
      SFTSEntryTakeProfitTarget source_target=
         candidate.take_profit.targets[index];

      SFTSVisualizationTakeProfit target;
      target.Reset();

      target.target_index=index+1;
      target.target_price=source_target.target_price;
      target.risk_reward_ratio=source_target.risk_reward_ratio;
      target.close_percentage=source_target.close_percentage;
      target.enabled=source_target.enabled;
      target.valid=source_target.valid;
      target.label=StringFormat("TP%d",index+1);

      plan.take_profits[index]=target;

      if(target.enabled)
         plan.enabled_take_profit_count++;
     }

   plan.candidate_valid=
      candidate.valid;

   plan.candidate_active=
      candidate.active &&
      candidate.state==FTS_ENTRY_CANDIDATE_ACTIVE &&
      !candidate.rejected &&
      !candidate.expired &&
      !candidate.duplicate &&
      candidate.hard_veto_count==0;

   plan.risk_evaluated=
      risk_result.valid &&
      risk_result.successful &&
      risk_result.decision_generated &&
      decision.valid &&
      decision.candidate_id==
         candidate.candidate_id;

   plan.risk_approved=
      plan.risk_evaluated &&
      risk_result.approved &&
      decision.IsApproved();

   plan.risk_vetoed=
      plan.risk_evaluated &&
      (risk_result.vetoed ||
       risk_result.rejected ||
       decision.vetoed ||
       decision.rejected);

   plan.consumed=
      decision.valid &&
      decision.consumed;

   plan.expired=
      candidate.expired ||
      candidate.state==FTS_ENTRY_CANDIDATE_EXPIRED;

   // The Entry contract has no dedicated cancelled flag.
   plan.cancelled=
      candidate.rejected ||
      candidate.duplicate ||
      candidate.hard_veto_count>0;

   plan.display_pending_plan=true;
   plan.valid=true;

   if(plan.risk_vetoed)
     {
      plan.status_text=
         risk_result.vetoed ?
         "RISK VETOED" :
         "RISK REJECTED";

      plan.veto_reason=
         StringLen(decision.summary)>0 ?
         decision.summary :
         risk_result.message;
     }
   else
   if(plan.risk_approved)
     {
      plan.status_text=
         plan.consumed ?
         "RISK APPROVAL CONSUMED" :
         "RISK APPROVED";
     }
   else
     {
      plan.status_text=
         "PENDING RISK";
     }

   plan.error_message=
      StringLen(risk_result.error_message)>0 ?
      risk_result.error_message :
      entry_result.error_message;

   string validation_error="";

   if(!plan.Validate(validation_error))
     {
      plan.error_message=validation_error;

      error_message=
         "Visualization trade-plan validation failed: "+
         validation_error;

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Map Position direction to Visualization direction.               |
//+------------------------------------------------------------------+
ENUM_FTS_VISUALIZATION_TRADE_DIRECTION
MapPositionVisualizationDirection(
   const ENUM_FTS_POSITION_DIRECTION direction)
  {
   if(direction==FTS_POSITION_DIRECTION_BUY)
      return(FTS_VISUALIZATION_DIRECTION_BUY);

   if(direction==FTS_POSITION_DIRECTION_SELL)
      return(FTS_VISUALIZATION_DIRECTION_SELL);

   return(FTS_VISUALIZATION_DIRECTION_NONE);
  }

//+------------------------------------------------------------------+
//| Populate completed partial-close records from managed position.  |
//+------------------------------------------------------------------+
bool PopulatePositionVisualizationPartials(
   SFTSManagedPosition                  &position,
   SFTSVisualizationPositionSnapshot   &snapshot,
   string                              &error_message)
  {
   error_message="";
   snapshot.partial_close_count=0;

   for(int index=0;
       index<FTS_MAX_POSITION_PARTIAL_EXITS &&
       snapshot.partial_close_count<
          FTS_VISUALIZATION_MAX_PARTIAL_CLOSES;
       index++)
     {
      SFTSPositionPartialExitRuntime partial=
         position.partial_exits[index];

      if(!partial.valid ||
         !partial.applied ||
         partial.executed_close_volume<=0.0 ||
         partial.completion_time<=0)
         continue;

      SFTSVisualizationPartialCloseRecord record;
      record.Reset();

      record.event_id=
         (position.managed_position_id*10)+(ulong)(index+1);

      record.execution_time=
         partial.completion_time;

      record.execution_price=
         position.current_price>0.0 ?
         position.current_price :
         position.initial_entry_price;

      record.closed_volume=
         partial.executed_close_volume;

      record.remaining_volume=
         MathMax(
            0.0,
            position.initial_volume-
            position.realized_closed_volume);

      record.realized_profit=0.0;
      record.reason=StringFormat("PARTIAL_TARGET_%d",index+1);
      record.valid=true;

      string record_error="";
      if(!record.Validate(record_error))
        {
         error_message=
            "Partial-close visualization record is invalid: "+
            record_error;
         return(false);
        }

      snapshot.partial_closes[
         snapshot.partial_close_count]=record;

      snapshot.partial_close_count++;
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Build authoritative executed-position visualization snapshot.    |
//+------------------------------------------------------------------+
bool BuildPositionVisualizationSnapshot(
   SFTSPositionManagementRuntimeResult &position_result,
   SFTSTradeLifecycleRuntimeResult     &lifecycle_result,
   SFTSVisualizationPositionSnapshot  &snapshot,
   string                             &error_message)
  {
   snapshot.Reset();
   error_message="";

   if(!position_result.valid ||
      !position_result.position_registered ||
      !position_result.managed_position.valid)
     {
      error_message=
         "No authoritative registered managed position is available.";
      return(false);
     }

   SFTSManagedPosition position=
      position_result.managed_position;

   SFTSTradeLifecycle lifecycle;
   lifecycle.Reset();

   if(lifecycle_result.valid &&
      lifecycle_result.lifecycle.valid &&
      lifecycle_result.lifecycle.managed_position_id==
         position.managed_position_id)
      lifecycle=lifecycle_result.lifecycle;

   const ENUM_FTS_VISUALIZATION_TRADE_DIRECTION direction=
      MapPositionVisualizationDirection(position.direction);

   if(direction==FTS_VISUALIZATION_DIRECTION_NONE)
     {
      error_message=
         "Managed-position direction cannot be visualized.";
      return(false);
     }

   snapshot.position_id=position.position_ticket;
   snapshot.lifecycle_id=
      lifecycle.valid ?
      lifecycle.lifecycle_id :
      position.managed_position_id;

   snapshot.candidate_id=position.candidate_id;
   snapshot.symbol=position.symbol;
   snapshot.timeframe=position.timeframe;
   snapshot.direction=direction;

   snapshot.update_time=
      lifecycle.valid &&
      lifecycle.latest_transition_time>0 ?
      lifecycle.latest_transition_time :
      position.last_refresh_time;

   snapshot.open_time=
      position.broker_open_time>0 ?
      position.broker_open_time :
      position.registration_time;

   snapshot.open_price=position.initial_entry_price;
   snapshot.initial_volume=position.initial_volume;
   snapshot.current_volume=position.current_volume;
   snapshot.current_stop_loss=position.current_stop_loss;

   snapshot.take_profit_1=position.current_take_profit;
   snapshot.take_profit_2=0.0;
   snapshot.take_profit_3=0.0;

   if(m_latest_entry_runtime_result.valid &&
      m_latest_entry_runtime_result.candidate.valid &&
      m_latest_entry_runtime_result.candidate.candidate_id==
         position.candidate_id)
     {
      SFTSEntryCandidate candidate=
         m_latest_entry_runtime_result.candidate;

      for(int index=0;
          index<FTS_VISUALIZATION_MAX_TAKE_PROFITS;
          index++)
        {
         SFTSEntryTakeProfitTarget target=
            candidate.take_profit.targets[index];

         if(!target.valid ||
            !target.enabled ||
            target.target_price<=0.0)
            continue;

         if(index==0)
            snapshot.take_profit_1=target.target_price;
         else if(index==1)
            snapshot.take_profit_2=target.target_price;
         else if(index==2)
            snapshot.take_profit_3=target.target_price;
        }
     }

   snapshot.break_even_active=
      position.break_even_state==FTS_BREAK_EVEN_APPLIED ||
      position.state==FTS_MANAGED_POSITION_BREAK_EVEN;

   snapshot.trailing_stop_active=
      position.trailing_state==FTS_TRAILING_ACTIVE ||
      position.trailing_state==FTS_TRAILING_REQUESTED ||
      position.trailing_state==FTS_TRAILING_APPLIED ||
      position.state==FTS_MANAGED_POSITION_TRAILING;

   snapshot.trailing_stop_price=
      snapshot.trailing_stop_active ?
      position.current_stop_loss :
      0.0;

   snapshot.floating_profit=position.current_profit_price;
   snapshot.recovered=
      position.recovered ||
      (lifecycle.valid && lifecycle.recovered);

   snapshot.active=
      lifecycle.valid ?
      lifecycle.active :
      position.active;

   snapshot.closed=
      lifecycle.valid ?
      lifecycle.closed :
      position.closed;

   snapshot.close_time=
      snapshot.closed ?
      (lifecycle.valid && lifecycle.close_time>0 ?
       lifecycle.close_time :
       position.close_time) :
      0;

   snapshot.close_price=
      snapshot.closed ?
      (lifecycle.valid && lifecycle.close_price>0.0 ?
       lifecycle.close_price :
       position.current_price) :
      0.0;

   snapshot.realized_profit=
      lifecycle.valid ?
      lifecycle.realized_profit+
      lifecycle.realized_swap+
      lifecycle.realized_commission :
      0.0;

   snapshot.lifecycle_state=
      lifecycle.valid ?
      FTSTradeLifecycleStateToString(lifecycle.state) :
      FTSManagedPositionStateToString(position.state);

   snapshot.close_reason=
      lifecycle.valid ?
      FTSTradeLifecycleCloseClassToString(lifecycle.close_class) :
      "";

   snapshot.message=
      lifecycle.valid ?
      lifecycle.summary :
      position.summary;

   if(!PopulatePositionVisualizationPartials(
         position,
         snapshot,
         error_message))
      return(false);

   snapshot.valid=true;

   string validation_error="";
   if(!snapshot.Validate(validation_error))
     {
      snapshot.valid=false;
      error_message=
         "Executed-position visualization snapshot validation failed: "+
         validation_error;
      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Determine whether authoritative position state changed.          |
//+------------------------------------------------------------------+
bool PositionVisualizationStateChanged(
   SFTSVisualizationPositionSnapshot &snapshot)
  {
   if(snapshot.position_id!=m_last_visualized_position_id ||
      snapshot.lifecycle_id!=m_last_visualized_lifecycle_id ||
      snapshot.update_time!=m_last_visualized_position_update_time ||
      MathAbs(snapshot.current_volume-
              m_last_visualized_position_volume)>0.00000001 ||
      MathAbs(snapshot.current_stop_loss-
              m_last_visualized_position_stop_loss)>0.00000001 ||
      snapshot.partial_close_count!=
         m_last_visualized_partial_close_count ||
      snapshot.closed!=m_last_visualized_position_closed)
      return(true);

   return(false);
  }

//+------------------------------------------------------------------+
//| Render latest authoritative executed-position lifecycle state.   |
//+------------------------------------------------------------------+
bool SynchronizePositionVisualization(
   const string source,
   string      &error_message)
  {
   error_message="";

   if(!m_visualization_running ||
      !m_visualization_engine.AttemptRecovery())
      return(true);

   SFTSVisualizationPositionSnapshot snapshot;
   snapshot.Reset();

   if(!BuildPositionVisualizationSnapshot(
         m_latest_position_runtime_result,
         m_latest_trade_lifecycle_runtime_result,
         snapshot,
         error_message))
     {
      // No registered position is a normal no-op state.
      if(!m_latest_position_runtime_result.position_registered)
        {
         error_message="";
         return(true);
        }

      return(false);
     }

   if(!PositionVisualizationStateChanged(snapshot))
      return(true);

   SFTSVisualizationPositionResult result;
   result.Reset();

   if(!RenderCommittedVisualizationPosition(
         snapshot,
         result,
         error_message))
     {
      m_latest_visualization_position_result=result;
      m_visualization_last_error=
         StringFormat(
            "%s position visualization failed: %s",
            source,
            error_message);
      return(false);
     }

   m_latest_visualization_position_snapshot=snapshot;
   m_latest_visualization_position_result=result;

   m_last_visualized_position_id=snapshot.position_id;
   m_last_visualized_lifecycle_id=snapshot.lifecycle_id;
   m_last_visualized_position_update_time=snapshot.update_time;
   m_last_visualized_position_volume=snapshot.current_volume;
   m_last_visualized_position_stop_loss=snapshot.current_stop_loss;
   m_last_visualized_partial_close_count=
      snapshot.partial_close_count;
   m_last_visualized_position_closed=snapshot.closed;

   m_visualization_operational=
      m_visualization_engine.IsOperational();
   m_visualization_last_error="";

   return(true);
  }

//+------------------------------------------------------------------+
//| Reset position visualization synchronization state.              |
//+------------------------------------------------------------------+
void ResetPositionVisualizationState()
  {
   m_latest_visualization_position_result.Reset();
   m_latest_visualization_position_snapshot.Reset();
   m_last_visualized_position_id=0;
   m_last_visualized_lifecycle_id=0;
   m_last_visualized_position_update_time=0;
   m_last_visualized_position_volume=0.0;
   m_last_visualized_position_stop_loss=0.0;
   m_last_visualized_partial_close_count=0;
   m_last_visualized_position_closed=false;
  }

//+------------------------------------------------------------------+
//| Clear any displayed trade plan when no setup remains.            |
//+------------------------------------------------------------------+
bool ClearLiveTradePlan(
   string &error_message)
  {
   error_message="";

   if(!m_visualization_running ||
      !m_visualization_engine.AttemptRecovery())
     {
      error_message=
         "Visualization Engine is not operational.";

      return(false);
     }

   if(!ClearCommittedVisualizationTradePlan(error_message))
     {
      m_visualization_last_error=error_message;
      return(false);
     }

   m_latest_visualization_trade_plan_result.Reset();
   m_visualization_last_error="";

   return(true);
  }

//+------------------------------------------------------------------+
//| Build and render current Entry/Risk trade plan.                  |
//+------------------------------------------------------------------+
bool RenderLiveTradePlan(
   SFTSEntryRuntimeResult &entry_result,
   SFTSRiskRuntimeResult  &risk_result,
   string                 &error_message)
  {
   error_message="";

   if(!m_visualization_running ||
      !m_visualization_engine.AttemptRecovery())
     {
      error_message=
         "Visualization Engine is not operational.";

      return(false);
     }

   if(!entry_result.candidate_generated ||
      !entry_result.candidate.valid ||
      entry_result.no_actionable_setup)
     {
      return(ClearLiveTradePlan(error_message));
     }

   SFTSVisualizationTradePlan plan;
   plan.Reset();

   if(!BuildVisualizationTradePlan(
         entry_result,
         risk_result,
         plan,
         error_message))
      return(false);

   SFTSVisualizationTradePlanResult result;
   result.Reset();

   if(!RenderCommittedVisualizationTradePlan(
         plan,
         result,
         error_message))
     {
      m_latest_visualization_trade_plan_result=result;
      m_visualization_last_error=error_message;
      return(false);
     }

   m_latest_visualization_trade_plan_result=result;
   m_visualization_operational=
      m_visualization_engine.IsOperational();
   m_visualization_last_error="";

   return(true);
  }

//+------------------------------------------------------------------+
//| Phase 26 Part 6J Part 3                                          |
//| Automatic Visualization orchestration and trade-state cleanup.   |
//+------------------------------------------------------------------+
bool HasLiveExposureForVisualizationSymbol()
  {
   for(int index=PositionsTotal()-1;
       index>=0;
       index--)
     {
      const ulong ticket=PositionGetTicket(index);

      if(ticket==0 ||
         !PositionSelectByTicket(ticket))
         continue;

      if(PositionGetString(POSITION_SYMBOL)==m_config.symbol)
         return(true);
     }

   for(int index=OrdersTotal()-1;
       index>=0;
       index--)
     {
      const ulong ticket=OrderGetTicket(index);

      if(ticket==0 ||
         !OrderSelect(ticket))
         continue;

      if(OrderGetString(ORDER_SYMBOL)==m_config.symbol)
         return(true);
     }

   return(false);
  }

//+------------------------------------------------------------------+
//| Check whether the cached Entry Candidate is terminal.             |
//+------------------------------------------------------------------+
bool LatestEntryCandidateIsTerminal()
  {
   if(!m_latest_entry_runtime_result.valid ||
      !m_latest_entry_runtime_result.candidate_generated ||
      !m_latest_entry_runtime_result.candidate.valid)
      return(true);

   SFTSEntryCandidate candidate=
      m_latest_entry_runtime_result.candidate;

   const datetime current_time=
      FTSIntegrationSafeCurrentTime();

   if(candidate.expired ||
      candidate.rejected ||
      candidate.duplicate ||
      candidate.hard_veto_count>0)
      return(true);

   if(candidate.expiration_time>0 &&
      current_time>=candidate.expiration_time)
      return(true);

   return(false);
  }

//+------------------------------------------------------------------+
//| Clear displayed plan only when no live exposure remains.          |
//+------------------------------------------------------------------+
bool CleanupTerminalTradePlan(
   const string reason,
   string      &error_message)
  {
   error_message="";

   if(!m_visualization_running ||
      !m_visualization_engine.AttemptRecovery())
      return(true);

   if(HasLiveExposureForVisualizationSymbol())
      return(true);

   if(m_latest_visualization_trade_plan_result.candidate_id==0)
      return(true);

   if(!ClearCommittedVisualizationTradePlan(error_message))
     {
      m_visualization_last_error=error_message;
      return(false);
     }

   m_latest_visualization_trade_plan_result.Reset();

   if(StringLen(reason)>0)
      m_latest_visualization_trade_plan_result.message=
         "Trade-plan visualization cleared: "+reason;

   m_visualization_last_error="";
   return(true);
  }

//+------------------------------------------------------------------+
//| Reflect execution state in the active trade-plan visualization.   |
//+------------------------------------------------------------------+
bool SynchronizeTradePlanAfterExecution(
   SFTSEntryRuntimeResult     &entry_result,
   SFTSRiskRuntimeResult      &risk_result,
   SFTSExecutionRuntimeResult &execution_result,
   string                     &error_message)
  {
   error_message="";

   if(!m_visualization_running ||
      !m_visualization_engine.AttemptRecovery())
     {
      error_message="Visualization Engine is not operational.";
      return(false);
     }

   if(execution_result.broker_rejected ||
      execution_result.duplicate_suppressed)
     {
      return(
         CleanupTerminalTradePlan(
            execution_result.broker_rejected ?
            "broker rejected the execution request" :
            "duplicate execution was suppressed",
            error_message));
     }

   if(!entry_result.candidate_generated ||
      !entry_result.candidate.valid)
     {
      return(
         CleanupTerminalTradePlan(
            "no valid Entry Candidate remains",
            error_message));
     }

   SFTSVisualizationTradePlan plan;
   plan.Reset();

   if(!BuildVisualizationTradePlan(
         entry_result,
         risk_result,
         plan,
         error_message))
      return(false);

   if(execution_result.filled)
      plan.status_text="ORDER FILLED";
   else if(execution_result.partially_filled)
      plan.status_text="ORDER PARTIALLY FILLED";
   else if(execution_result.pending_placed)
      plan.status_text="PENDING ORDER PLACED";
   else if(execution_result.order_accepted)
      plan.status_text="ORDER ACCEPTED";
   else if(execution_result.no_execution_required)
      plan.status_text="NO EXECUTION REQUIRED";

   SFTSVisualizationTradePlanResult result;
   result.Reset();

   if(!RenderCommittedVisualizationTradePlan(
         plan,
         result,
         error_message))
     {
      m_latest_visualization_trade_plan_result=result;
      m_visualization_last_error=error_message;
      return(false);
     }

   m_latest_visualization_trade_plan_result=result;
   m_visualization_operational=
      m_visualization_engine.IsOperational();
   m_visualization_last_error="";

   return(true);
  }

//+------------------------------------------------------------------+
//| Timer maintenance for expired/terminal trade-plan visualization.  |
//+------------------------------------------------------------------+
bool ProcessVisualizationTradePlanMaintenance(
   string &error_message)
  {
   error_message="";

   if(!m_visualization_running ||
      !m_visualization_engine.AttemptRecovery())
      return(true);

   if(m_latest_visualization_trade_plan_result.candidate_id==0)
      return(true);

   if(HasLiveExposureForVisualizationSymbol())
      return(true);

   if(!LatestEntryCandidateIsTerminal())
      return(true);

   return(
      CleanupTerminalTradePlan(
         "candidate expired or entered a terminal state",
         error_message));
  }

//+------------------------------------------------------------------+
//| Record tick-processing latency.                                   |
//+------------------------------------------------------------------+
void RecordTickLatency(
   const ulong start_microseconds)
  {
   const ulong elapsed=
      FTSIntegrationElapsedMicroseconds(
         start_microseconds);

   m_statistics.cumulative_tick_microseconds+=
      elapsed;

   if(elapsed>
      m_statistics.maximum_tick_microseconds)
     {
      m_statistics.maximum_tick_microseconds=
         elapsed;
     }
  }

//+------------------------------------------------------------------+
//| Record timer-processing latency.                                  |
//+------------------------------------------------------------------+
void RecordTimerLatency(
   const ulong start_microseconds)
  {
   const ulong elapsed=
      FTSIntegrationElapsedMicroseconds(
         start_microseconds);

   m_statistics.cumulative_timer_microseconds+=
      elapsed;

   if(elapsed>
      m_statistics.maximum_timer_microseconds)
     {
      m_statistics.maximum_timer_microseconds=
         elapsed;
     }
  }

//+------------------------------------------------------------------+
//| Record closed-bar-processing latency.                             |
//+------------------------------------------------------------------+
void RecordNewBarLatency(
   const ulong start_microseconds)
  {
   const ulong elapsed=
      FTSIntegrationElapsedMicroseconds(
         start_microseconds);

   m_statistics.cumulative_new_bar_microseconds+=
      elapsed;

   if(elapsed>
      m_statistics.maximum_new_bar_microseconds)
     {
      m_statistics.maximum_new_bar_microseconds=
         elapsed;
     }
  }


//+------------------------------------------------------------------+
//| Register all durable pending records discovered at startup.      |
//+------------------------------------------------------------------+
bool RegisterDiscoveredPartialCommits(string &error_message)
  {
   error_message="";
   SFTSDurablePartialCommitRecord records[];
   if(!m_durable_persistence_foundation.DiscoverPartialCommits(records,error_message))
      return(false);

   for(int i=0;i<ArraySize(records);i++)
     {
      string registration_error="";
      if(!m_recovery_engine.RegisterPendingPartialCommit(records[i],registration_error))
        {
         error_message=StringFormat(
            "Startup partial-commit registration failed for record %I64u: %s",
            records[i].record_id,registration_error);
         return(false);
        }

      ENUM_FTS_POST_EXECUTION_STAGE resume_stage=FTS_POST_EXEC_STAGE_NONE;
      string resume_error="";
      if(!m_recovery_engine.ResumePendingPartialCommit(
            records[i].record_id,resume_stage,resume_error))
         continue;

      if(resume_stage==FTS_POST_EXEC_STAGE_LIFECYCLE)
        {
         SFTSManagedPosition managed_position;
         managed_position.Reset();
         string position_error="";
         if(!m_position_management_engine.GetManagedPositionByTicket(
               records[i].position_ticket,managed_position,position_error))
            continue;

         SFTSTradeLifecycle lifecycle;
         lifecycle.Reset();
         SFTSTradeLifecycleRegistrationResult lifecycle_result;
         lifecycle_result.Reset();
         string lifecycle_error="";
         const bool lifecycle_call_success=
            m_trade_lifecycle_engine.RegisterManagedPosition(
               managed_position,lifecycle,lifecycle_result,lifecycle_error);
         const bool lifecycle_commit_proven=
            lifecycle_call_success ||
            (lifecycle_result.valid && lifecycle_result.accepted &&
             lifecycle.lifecycle_id>0);
         if(!lifecycle_commit_proven)
            continue;

         string recovery_complete_error="";
         if(!m_recovery_engine.CompletePendingPartialCommit(
               records[i].record_id,recovery_complete_error))
           {
            error_message=StringFormat(
               "Lifecycle recovery committed but Recovery completion failed for record %I64u: %s",
               records[i].record_id,recovery_complete_error);
            return(false);
           }

         string durable_complete_error="";
         if(!m_durable_persistence_foundation.CompletePartialCommit(
               records[i].record_id,
               "Restart recovery completed Lifecycle registration without repeating broker execution or Position registration.",
               durable_complete_error))
           {
            error_message=StringFormat(
               "Lifecycle recovery committed but durable completion archival failed for record %I64u: %s",
               records[i].record_id,durable_complete_error);
            return(false);
           }
        }
     }

   if(m_recovery_engine.PendingPartialCommitCount()>0)
     {
      m_recovery_gate_open=false;
      m_health_gate_open=false;
      m_entries_enabled=false;
      m_execution_enabled=false;
      m_trading_gate_open=false;
     }
   return(true);
  }

//+------------------------------------------------------------------+
//| Persist a Position-committed/Lifecycle-pending transaction.      |
//+------------------------------------------------------------------+
bool PersistLifecyclePartialCommit(
   const SFTSExecutionRecord &execution_record,
   const SFTSApprovedTradePlan &approved_plan,
   const SFTSManagedPosition &managed_position,
   const string failure_message,
   SFTSDurablePartialCommitRecord &durable_record,
   string &error_message)
  {
   durable_record.Reset();
   error_message="";

   SFTSPostExecutionPartialCommit partial_commit;
   partial_commit.Reset();
   partial_commit.partial_commit_id=
      execution_record.record_id>0 ? execution_record.record_id :
      execution_record.execution_result.execution_id;
   partial_commit.cycle_id=approved_plan.analysis_cycle_id;
   partial_commit.execution_record_id=execution_record.record_id;
   partial_commit.execution_id=execution_record.execution_result.execution_id;
   partial_commit.approved_plan_id=approved_plan.approved_plan_id;
   partial_commit.managed_position_id=managed_position.managed_position_id;
   partial_commit.lifecycle_id=0;
   partial_commit.position_ticket=managed_position.position_ticket;
   partial_commit.next_required_stage=FTS_POST_EXEC_STAGE_LIFECYCLE;
   partial_commit.created_time=FTSIntegrationSafeCurrentTime();
   partial_commit.updated_time=partial_commit.created_time;
   partial_commit.resume_attempts=0;
   partial_commit.position_committed=true;
   partial_commit.lifecycle_committed=false;
   partial_commit.persistence_package_ready=false;
   partial_commit.reconciliation_required=true;
   partial_commit.completed=false;
   partial_commit.valid=true;
   partial_commit.last_error=failure_message;
   partial_commit.managed_position=managed_position;
   partial_commit.approved_plan=approved_plan;
   partial_commit.contract_fingerprint=partial_commit.BuildFingerprint();

   string validation_error="";
   if(!partial_commit.Validate(validation_error))
     {
      error_message="Lifecycle partial-commit contract is invalid: "+validation_error;
      return(false);
     }

   if(!m_durable_persistence_foundation.SavePartialCommit(
         partial_commit,durable_record,error_message))
      return(false);

   string recovery_error="";
   if(!m_recovery_engine.RegisterPendingPartialCommit(
         durable_record,recovery_error))
     {
      error_message="Partial-commit was persisted but Recovery registration failed: "+recovery_error;
      return(false);
     }

   return(true);
  }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSSystemIntegrationEngine()
     {
      m_config.Reset();
      m_health.Reset();
      ResetHealthDiagnosticState();
      m_statistics.Reset();

      ArrayFree(m_readiness);

      m_state=
         FTS_INTEGRATION_STATE_CREATED;

      m_latest_result=
         FTS_INTEGRATION_RESULT_NONE;

      m_next_operation_id=1;

      m_configuration_time=0;
      m_initialization_time=0;
      m_latest_start_time=0;
      m_latest_stop_time=0;
      m_latest_failure_time=0;
      m_latest_shutdown_time=0;

      m_configured=false;
      m_initialized=false;
      m_running=false;

      m_latest_market_analysis_cycle.Reset();
      m_initial_sync_last_attempted_bar=0;
      m_initial_sync_retryable_failure=false;
      m_initial_sync_terminal_failure=false;
      m_initial_sync_last_error="";
      m_initial_sync_retry_last_logged=0;

      m_latest_confirmation_schedule_permit.Reset();
      m_latest_entry_schedule_permit.Reset();
      m_latest_confirmation_schedule_audit.Reset();
      m_latest_entry_schedule_audit.Reset();

      m_scheduler_configured=false;
      m_scheduler_initialized=false;
      m_scheduler_running=false;
      m_confirmation_scheduler_bound=false;
      m_entry_scheduler_bound=false;
      m_latest_scheduled_cycle_id=0;
      m_scheduler_last_error="";

      for(int dependency_index=0;
          dependency_index<(int)FTS_DEPENDENCY_NODE_COUNT;
          dependency_index++)
         m_dependency_records[dependency_index].Reset();

      m_latest_dependency_audit.Reset();
      m_dependency_graph_built=false;
      m_dependency_graph_valid=false;
      m_dependency_last_error="";

      m_latest_entry_runtime_result.Reset();
      m_latest_risk_runtime_result.Reset();
      m_latest_execution_runtime_result.Reset();
      m_active_pending_valid=false;
      m_active_pending_candidate_id=0;
      m_active_pending_direction=FTS_ENTRY_DIRECTION_NONE;
      m_active_pending_entry=0.0;
      m_active_pending_stop_loss=0.0;
      m_active_pending_take_profit=0.0;
      m_active_pending_volume=0.0;
      m_active_pending_order_ticket=0;
      m_pending_dashboard_risk_percent=0.0;
      m_cancel_escalation_count=0;
      m_cancel_escalation_last_log_time=0;
      m_latest_position_runtime_result.Reset();

      m_latest_visualization_dashboard_result.Reset();
      m_latest_visualization_trade_plan_result.Reset();
      ResetPositionVisualizationState();
      m_latest_visualization_market_analysis_result.Reset();

      m_visualization_configured=false;
      m_visualization_initialized=false;
      m_visualization_running=false;
      m_visualization_operational=false;
      m_visualization_last_error="";

      m_market_analysis_gate_open=false;
      m_entry_gate_open=false;
      m_risk_gate_open=false;
      m_execution_gate_open=false;
      m_recovery_gate_open=false;
      m_portfolio_gate_open=false;
      m_lifecycle_gate_open=false;
      m_health_gate_open=false;
      m_trading_gate_open=false;

      m_entries_enabled=false;
      m_execution_enabled=false;
      m_position_management_enabled=false;

      m_management_only_mode=false;
      m_management_only_reason="";

      m_last_error="";


      ResetSchedulingState();
      ResetObservabilityState();

      m_shutdown_in_progress=false;
      m_shutdown_completed=false;
      m_shutdown_last_error="";
      m_latest_final_validation.Reset();

      // Reset effective policy snapshot.
      m_effective_policy.Reset();
     }

   //+------------------------------------------------------------------+
   //| Configure Integration Engine.                                   |
   //+------------------------------------------------------------------+
   bool Configure(
      SFTSSystemIntegrationConfig &configuration,
      SFTSSystemIntegrationOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();
      error_message="";

      const ulong start_microseconds=
         (ulong)GetMicrosecondCount();

      m_statistics.configuration_attempts++;

      ulong operation_id=0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_configurations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
            error_message);

         return(false);
        }

      if(m_initialized ||
         m_running)
        {
         error_message=
            "System Integration Engine cannot be reconfigured after initialization.";

         m_statistics.failed_configurations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_REJECTED,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_REJECTED,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "System Integration configuration rejected.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      string validation_error="";

      if(!configuration.Validate(validation_error))
        {
         error_message=
            validation_error;

         m_statistics.failed_configurations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "System Integration configuration rejected.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      m_config=
         configuration;

      if(!BuildDependencyGraph(error_message))
        {
         m_statistics.failed_configurations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "Integration dependency graph configuration failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      if(!ConfigureSchedulingSubsystem(error_message))
        {
         m_statistics.failed_configurations++;
         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);
         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "Scheduling subsystem configuration failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);
         return(false);
        }

      m_configuration_time=
         FTSIntegrationSafeCurrentTime();

      // Build effective policy snapshot from validated configuration.
      string policy_error="";
      if(!m_effective_policy_builder.Build(
            m_config.configuration_name,
            m_config.symbol,
            m_config.chart_timeframe,
            m_config.timer_interval_seconds,
            m_config.recovery_interval_seconds,
            m_config.health_check_interval_seconds,
            m_config.portfolio_reconciliation_interval_seconds,
            m_config.analytics_maintenance_interval_seconds,
            m_config.process_analysis_on_closed_bar,
            m_config.process_position_management_on_tick,
            m_config.process_emergency_risk_on_tick,
            m_config.process_trade_transactions,
            m_config.enable_timer_maintenance,
            m_config.require_symbol_synchronization,
            m_config.require_terminal_connection,
            m_config.require_terminal_trade_permission,
            m_config.require_mql_trade_permission,
            m_config.require_recovery_before_entries,
            m_config.require_portfolio_synchronization,
            m_config.require_lifecycle_synchronization,
            m_config.require_critical_health_gate,
            m_config.enable_analytics,
            m_config.enable_offline_optimization,
            m_config.enable_ai_runtime,
            m_config.disable_entries_on_degraded_health,
            m_config.allow_existing_position_management_when_gated,
            m_config.fail_initialization_on_optional_module_failure,
            m_config.strategy_id,
            m_config.magic_number,
            m_config.maximum_recent_event_keys,
            m_effective_policy,
            policy_error))
        {
         error_message=
            "Effective policy snapshot construction failed: "+
            policy_error;

         CloseRuntimeGates();

         m_statistics.failed_configurations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "System Integration configuration failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      SFTSTradePlanPersistenceConfig persistence_configuration;
      persistence_configuration.Reset();
      persistence_configuration.directory_name=m_config.persistence_directory_name;
      persistence_configuration.file_prefix=m_config.persistence_file_prefix;
      persistence_configuration.use_common_files=m_config.persistence_use_common_files;
      persistence_configuration.flush_after_write=m_config.persistence_flush_after_write;
      persistence_configuration.allow_overwrite=m_config.persistence_allow_overwrite;
      persistence_configuration.delete_closed_records=m_config.persistence_delete_closed_records;
      persistence_configuration.valid=true;

      string persistence_error="";
      if(!m_durable_persistence_foundation.Configure(
            persistence_configuration,persistence_error))
        {
         error_message="Durable persistence foundation configuration failed: "+persistence_error;
         m_statistics.failed_configurations++;
         RecordFailure(FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,error_message);
         BuildOperationResult(operation_id,FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,false,false,
            "System Integration configuration failed.",error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),operation_result);
         return(false);
        }

      SFTSDurablePartialCommitStoreConfig partial_commit_configuration;
      partial_commit_configuration.SetDefaults();
      partial_commit_configuration.directory_name=
         m_config.persistence_directory_name+"\\Recovery";
      partial_commit_configuration.file_prefix="FTS_PartialCommit_";
      partial_commit_configuration.use_common_files=
         m_config.persistence_use_common_files;
      partial_commit_configuration.flush_after_write=true;
      partial_commit_configuration.valid=true;

      string partial_commit_configuration_error="";
      if(!m_durable_persistence_foundation.ConfigurePartialCommitStore(
            partial_commit_configuration,partial_commit_configuration_error))
        {
         error_message=
            "Durable partial-commit store configuration failed: "+
            partial_commit_configuration_error;
         m_statistics.failed_configurations++;
         RecordFailure(FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,error_message);
         BuildOperationResult(operation_id,FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,false,false,
            "System Integration configuration failed.",error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),operation_result);
         return(false);
        }

      SFTSCapitalStateConfig capital_state_configuration;
      capital_state_configuration.SetDefaults();
      capital_state_configuration.directory_name=
         m_config.persistence_directory_name+"\\Capital";
      capital_state_configuration.file_name="FTS_CapitalState.csv";
      capital_state_configuration.sampling_cadence_seconds=300;
      capital_state_configuration.flush_after_write=true;
      capital_state_configuration.valid=true;

      string capital_state_configuration_error="";
      if(!m_capital_state_persistence.Configure(
            capital_state_configuration,capital_state_configuration_error))
        {
         error_message=
            "Capital-state persistence configuration failed: "+
            capital_state_configuration_error;
         m_statistics.failed_configurations++;
         RecordFailure(FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,error_message);
         BuildOperationResult(operation_id,FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,false,false,
            "System Integration configuration failed.",error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),operation_result);
         return(false);
        }

      SFTSBrokerPositionSnapshotAuthorityConfig snapshot_configuration;
      snapshot_configuration.Reset();
      snapshot_configuration.symbol=m_config.symbol;
      snapshot_configuration.magic_number=m_config.magic_number;
      snapshot_configuration.require_exact_ticket=m_config.broker_snapshot_require_exact_ticket;
      snapshot_configuration.allow_unique_identity_fallback=
         m_config.broker_snapshot_allow_unique_fallback;
      snapshot_configuration.reject_ambiguous_fallback=true;
      snapshot_configuration.valid=true;

      string snapshot_error="";
      if(!m_broker_position_snapshot_authority.Configure(
            snapshot_configuration,snapshot_error))
        {
         error_message="Broker-position snapshot authority configuration failed: "+snapshot_error;
         m_statistics.failed_configurations++;
         RecordFailure(FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,error_message);
         BuildOperationResult(operation_id,FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,false,false,
            "System Integration configuration failed.",error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),operation_result);
         return(false);
        }

      string visualization_configuration_error="";

      if(!ConfigureVisualization(visualization_configuration_error))
        {
         error_message=
            "Visualization configuration failed: "+
            visualization_configuration_error;

         m_statistics.failed_configurations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_INVALID_CONFIGURATION,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "System Integration configuration failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      m_configured=true;
      m_initialized=false;
      m_running=false;

      m_state=
         FTS_INTEGRATION_STATE_CONFIGURED;

      m_latest_result=
         FTS_INTEGRATION_RESULT_COMPLETED;

      CloseRuntimeGates();

      m_statistics.successful_configurations++;

      m_statistics.latest_configuration_time=
         m_configuration_time;

      m_statistics.last_error="";
      m_last_error="";

      BuildOperationResult(
         operation_id,
         FTS_INTEGRATION_RESULT_COMPLETED,
         FTS_INTEGRATION_EVENT_SOURCE_INIT,
         true,
         false,
         "System Integration Engine configured.",
         "",
         FTSIntegrationElapsedMicroseconds(start_microseconds),
         operation_result);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize all verified runtime engines transactionally.        |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSSystemIntegrationOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();
      error_message="";

      const ulong start_microseconds=
         (ulong)GetMicrosecondCount();

      m_statistics.initialization_attempts++;

      ulong operation_id=0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_initializations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
            error_message);

         return(false);
        }

      if(!m_configured)
        {
         error_message=
            "System Integration Engine is not configured.";

         m_statistics.failed_initializations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_NOT_CONFIGURED,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_NOT_CONFIGURED,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "System Integration initialization rejected.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      if(m_initialized)
        {
         error_message=
            "System Integration Engine is already initialized.";

         m_statistics.failed_initializations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_REJECTED,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_REJECTED,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "System Integration initialization rejected.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      m_state=
         FTS_INTEGRATION_STATE_INITIALIZING;

      CloseRuntimeGates();

      SFTSEventBusConfig event_bus_configuration;
      event_bus_configuration.SetDefaults();

      if(!BuildReadinessRegistry(error_message) ||
         !ValidateRuntimePrerequisites(error_message) ||
         !m_event_bus.Initialize(
            event_bus_configuration,
            GetPointer(m_logger),
            GetPointer(m_error_handler),
            GetPointer(m_performance_monitor),
            error_message) ||
         !ConfigureRuntimeContext(error_message) ||
         !m_runtime_context.Initialize(error_message))
        {
         m_state=
            FTS_INTEGRATION_STATE_FAILED;

         m_statistics.failed_initializations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "Runtime Context initialization failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      const bool runtime_valid=
         m_runtime_context.IsValid();

      SetReadiness(
         FTS_INTEGRATION_ENGINE_RUNTIME_CONTEXT,
         true,true,false,
         runtime_valid,
         runtime_valid,
         "Runtime Context initialized.",
         runtime_valid ? "" : "Runtime Context snapshot is invalid.");

      SetDependencyNodeState(
         FTS_DEPENDENCY_NODE_RUNTIME_CONTEXT,
         runtime_valid,
         false,
         runtime_valid,
         !runtime_valid,
         runtime_valid ? "" : "Runtime Context snapshot is invalid.");

      if(!runtime_valid)
        {
         string rollback_error="";

         RollbackRuntimeContext(rollback_error);

         error_message=
            "Runtime Context did not produce a valid snapshot.";

         AppendComponentError(
            error_message,
            "Rollback",
            rollback_error);

         m_state=
            FTS_INTEGRATION_STATE_FAILED;

         m_statistics.failed_initializations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "Runtime Context validation failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      if(!ValidateDependenciesForNode(
            FTS_DEPENDENCY_NODE_SCHEDULER,
            error_message))
        {
         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_SCHEDULER,
            error_message);

         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "Scheduling dependency validation failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      if(!InitializeSchedulingSubsystem(error_message))
        {
         m_statistics.failed_initializations++;
         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);
         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "Scheduling subsystem initialization failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_SCHEDULER,
            error_message);

         return(false);
        }

      SetDependencyNodeState(
         FTS_DEPENDENCY_NODE_SCHEDULER,
         true,
         false,
         true,
         false,
         "");

      if(!ValidateDependenciesForNode(
            FTS_DEPENDENCY_NODE_MARKET_ANALYSIS,
            error_message))
        {
         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_MARKET_ANALYSIS,
            error_message);

         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);

         return(false);
        }

      if(!InitializeMarketAnalysisSubsystem(error_message))
        {
         string market_rollback="";
         string runtime_rollback="";

         RollbackMarketAnalysisSubsystem(market_rollback);
         RollbackRuntimeContext(runtime_rollback);

         AppendComponentError(error_message,"Market Analysis rollback",market_rollback);
         AppendComponentError(error_message,"Runtime rollback",runtime_rollback);

         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;

         RecordFailure(FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,error_message);

         BuildOperationResult(operation_id,FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
                              FTS_INTEGRATION_EVENT_SOURCE_INIT,false,false,
                              "Market Analysis subsystem initialization failed.",
                              error_message,
                              FTSIntegrationElapsedMicroseconds(start_microseconds),
                              operation_result);
         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_MARKET_ANALYSIS,
            error_message);

         return(false);
        }

      SetDependencyNodeState(
         FTS_DEPENDENCY_NODE_MARKET_ANALYSIS,
         true,
         false,
         true,
         false,
         "");

      if(!ValidateDependenciesForNode(
            FTS_DEPENDENCY_NODE_ENTRY,
            error_message))
        {
         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_ENTRY,
            error_message);

         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;
         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);
         return(false);
        }

      if(!InitializeEntrySubsystem(error_message))
        {
         string entry_rollback="";
         string market_rollback="";
         string runtime_rollback="";
         RollbackEntrySubsystem(entry_rollback);
         RollbackMarketAnalysisSubsystem(market_rollback);
         RollbackRuntimeContext(runtime_rollback);
         AppendComponentError(error_message,"Entry rollback",entry_rollback);
         AppendComponentError(error_message,"Market Analysis rollback",market_rollback);
         AppendComponentError(error_message,"Runtime rollback",runtime_rollback);
         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;
         RecordFailure(FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,error_message);
         BuildOperationResult(operation_id,FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
                              FTS_INTEGRATION_EVENT_SOURCE_INIT,false,false,
                              "Entry subsystem initialization failed.",error_message,
                              FTSIntegrationElapsedMicroseconds(start_microseconds),operation_result);
         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_ENTRY,
            error_message);

         return(false);
        }

      SetDependencyNodeState(
         FTS_DEPENDENCY_NODE_ENTRY,
         true,
         false,
         true,
         false,
         "");

      if(!ValidateDependenciesForNode(
            FTS_DEPENDENCY_NODE_RISK,
            error_message))
        {
         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_RISK,
            error_message);

         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;
         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);
         return(false);
        }

      if(!InitializeRiskSubsystem(error_message))
        {
         string risk_rollback="";
         string entry_rollback="";
         string market_rollback="";
         string runtime_rollback="";
         RollbackRiskSubsystem(risk_rollback);
         RollbackEntrySubsystem(entry_rollback);
         RollbackMarketAnalysisSubsystem(market_rollback);
         RollbackRuntimeContext(runtime_rollback);
         AppendComponentError(error_message,"Risk rollback",risk_rollback);
         AppendComponentError(error_message,"Entry rollback",entry_rollback);
         AppendComponentError(error_message,"Market Analysis rollback",market_rollback);
         AppendComponentError(error_message,"Runtime rollback",runtime_rollback);
         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;
         RecordFailure(FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,error_message);
         BuildOperationResult(operation_id,FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
                              FTS_INTEGRATION_EVENT_SOURCE_INIT,false,false,
                              "Risk Management subsystem initialization failed.",error_message,
                              FTSIntegrationElapsedMicroseconds(start_microseconds),operation_result);
         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_RISK,
            error_message);

         return(false);
        }

      SetDependencyNodeState(
         FTS_DEPENDENCY_NODE_RISK,
         true,
         false,
         true,
         false,
         "");

      if(!ValidateDependenciesForNode(
            FTS_DEPENDENCY_NODE_EXECUTION,
            error_message))
        {
         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_EXECUTION,
            error_message);

         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;
         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);
         return(false);
        }

      if(!InitializeExecutionSubsystem(error_message))
        {
         string execution_rollback="";
         string risk_rollback="";
         string entry_rollback="";
         string market_rollback="";
         string runtime_rollback="";

         RollbackExecutionSubsystem(execution_rollback);
         RollbackRiskSubsystem(risk_rollback);
         RollbackEntrySubsystem(entry_rollback);
         RollbackMarketAnalysisSubsystem(market_rollback);
         RollbackRuntimeContext(runtime_rollback);

         AppendComponentError(
            error_message,
            "Execution rollback",
            execution_rollback);

         AppendComponentError(
            error_message,
            "Risk rollback",
            risk_rollback);

         AppendComponentError(
            error_message,
            "Entry rollback",
            entry_rollback);

         AppendComponentError(
            error_message,
            "Market Analysis rollback",
            market_rollback);

         AppendComponentError(
            error_message,
            "Runtime rollback",
            runtime_rollback);

         m_state=
            FTS_INTEGRATION_STATE_FAILED;

         m_statistics.failed_initializations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "Execution subsystem initialization failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_EXECUTION,
            error_message);

         return(false);
        }

      SetDependencyNodeState(
         FTS_DEPENDENCY_NODE_EXECUTION,
         true,
         false,
         true,
         false,
         "");

      if(!ValidateDependenciesForNode(
            FTS_DEPENDENCY_NODE_DOWNSTREAM,
            error_message))
        {
         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_DOWNSTREAM,
            error_message);

         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;
         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);
         return(false);
        }

      if(!InitializeDownstreamSubsystems(error_message))
        {
         string downstream_rollback="";
         string execution_rollback="";
         string risk_rollback="";
         string entry_rollback="";
         string market_rollback="";
         string runtime_rollback="";

         RollbackDownstreamSubsystems(downstream_rollback);
         RollbackExecutionSubsystem(execution_rollback);
         RollbackRiskSubsystem(risk_rollback);
         RollbackEntrySubsystem(entry_rollback);
         RollbackMarketAnalysisSubsystem(market_rollback);
         RollbackRuntimeContext(runtime_rollback);

         AppendComponentError(
            error_message,
            "Downstream rollback",
            downstream_rollback);

         AppendComponentError(
            error_message,
            "Execution rollback",
            execution_rollback);

         AppendComponentError(
            error_message,
            "Risk rollback",
            risk_rollback);

         AppendComponentError(
            error_message,
            "Entry rollback",
            entry_rollback);

         AppendComponentError(
            error_message,
            "Market Analysis rollback",
            market_rollback);

         AppendComponentError(
            error_message,
            "Runtime rollback",
            runtime_rollback);

         m_state=
            FTS_INTEGRATION_STATE_FAILED;

         m_statistics.failed_initializations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "Downstream subsystem initialization failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_DOWNSTREAM,
            error_message);

         return(false);
        }

      string partial_commit_discovery_error="";
      if(!RegisterDiscoveredPartialCommits(partial_commit_discovery_error))
        {
         error_message=
            "Durable partial-commit restart discovery failed: "+
            partial_commit_discovery_error;
         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;
         RecordFailure(FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,error_message);
         return(false);
        }
        
      SetDependencyNodeState(
         FTS_DEPENDENCY_NODE_DOWNSTREAM,
         true,
         false,
         true,
         false,
         "");

      if(!ValidateDependenciesForNode(
            FTS_DEPENDENCY_NODE_RUNTIME_EVENTS,
            error_message))
        {
         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_RUNTIME_EVENTS,
            error_message);

         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;
         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);
         return(false);
        }

      if(!InitializeRuntimeEventCoordinator(
            error_message))
        {
   string downstream_rollback="";
   string execution_rollback="";
   string risk_rollback="";
   string entry_rollback="";
   string market_rollback="";
   string runtime_rollback="";

   m_runtime_event_coordinator.Shutdown();

   RollbackDownstreamSubsystems(
      downstream_rollback);

   RollbackExecutionSubsystem(
      execution_rollback);

   RollbackRiskSubsystem(
      risk_rollback);

   RollbackEntrySubsystem(
      entry_rollback);

   RollbackMarketAnalysisSubsystem(
      market_rollback);

   RollbackRuntimeContext(
      runtime_rollback);

   AppendComponentError(
      error_message,
      "Downstream rollback",
      downstream_rollback);

   AppendComponentError(
      error_message,
      "Execution rollback",
      execution_rollback);

   AppendComponentError(
      error_message,
      "Risk rollback",
      risk_rollback);

   AppendComponentError(
      error_message,
      "Entry rollback",
      entry_rollback);

   AppendComponentError(
      error_message,
      "Market Analysis rollback",
      market_rollback);

   AppendComponentError(
      error_message,
      "Runtime rollback",
      runtime_rollback);

   m_state=
      FTS_INTEGRATION_STATE_FAILED;

   m_statistics.failed_initializations++;

   RecordFailure(
      FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
      error_message);

   BuildOperationResult(
      operation_id,
      FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
      FTS_INTEGRATION_EVENT_SOURCE_INIT,
      false,
      false,
      "Runtime Event Coordinator initialization failed.",
      error_message,
      FTSIntegrationElapsedMicroseconds(
         start_microseconds),
      operation_result);

         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_RUNTIME_EVENTS,
            error_message);

         return(false);
        }

      SetDependencyNodeState(
         FTS_DEPENDENCY_NODE_RUNTIME_EVENTS,
         true,
         false,
         true,
         false,
         "");

      if(!ValidateDependenciesForNode(
            FTS_DEPENDENCY_NODE_VISUALIZATION,
            error_message))
        {
         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_VISUALIZATION,
            error_message);

         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;
         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);
         return(false);
        }

      m_initialization_time=
         FTSIntegrationSafeCurrentTime();

      string visualization_initialization_error="";

      if(!InitializeVisualization(visualization_initialization_error))
        {
         error_message=
            "Visualization initialization failed: "+
            visualization_initialization_error;

         m_statistics.failed_initializations++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "System Integration initialization failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_VISUALIZATION,
            error_message);

         return(false);
        }

      SetDependencyNodeState(
         FTS_DEPENDENCY_NODE_VISUALIZATION,
         true,
         false,
         true,
         false,
         "");

      string dependency_audit_error="";
      if(!BuildDependencyAudit(
            m_latest_dependency_audit,
            dependency_audit_error) ||
         !m_latest_dependency_audit.all_required_initialized)
        {
         error_message=
            StringLen(dependency_audit_error)>0 ?
            dependency_audit_error :
            "Not all required dependency nodes initialized.";

         RollbackDependencyManagerAfterInitializationFailure(
            FTS_DEPENDENCY_NODE_VISUALIZATION,
            error_message);

         m_state=FTS_INTEGRATION_STATE_FAILED;
         m_statistics.failed_initializations++;
         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);
         return(false);
        }

      m_initialized=true;
      m_running=false;

      m_state=
         FTS_INTEGRATION_STATE_READY;

      m_latest_result=
         FTS_INTEGRATION_RESULT_COMPLETED_WITH_WARNING;

      CloseRuntimeGates();

      m_statistics.successful_initializations++;

      m_statistics.latest_initialization_time=
         m_initialization_time;

      m_statistics.last_error="";
      m_last_error="";

      BuildOperationResult(
         operation_id,
         FTS_INTEGRATION_RESULT_COMPLETED_WITH_WARNING,
         FTS_INTEGRATION_EVENT_SOURCE_INIT,
         true,
         true,
         "Core, Market Analysis, Entry, Risk Management, Execution, Position Management, Trade Lifecycle, Portfolio, Recovery, and Analytics initialized. Trading remains gated.",
         "",
         FTSIntegrationElapsedMicroseconds(start_microseconds),
         operation_result);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return the latest dependency-manager audit.                    |
   //+------------------------------------------------------------------+
   bool GetDependencyAudit(
      SFTSIntegrationDependencyAudit &audit,
      string &error_message)
     {
      return(
         BuildDependencyAudit(
            audit,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return one dependency record.                                  |
   //+------------------------------------------------------------------+
   bool GetDependencyRecord(
      const ENUM_FTS_INTEGRATION_DEPENDENCY_NODE node,
      SFTSIntegrationDependencyRecord &record,
      string &error_message)
     {
      record.Reset();
      error_message="";

      if(node<=FTS_DEPENDENCY_NODE_NONE ||
         node>=FTS_DEPENDENCY_NODE_COUNT)
        {
         error_message="Dependency node is invalid.";
         return(false);
        }

      record=m_dependency_records[(int)node];
      return(true);
     }

   bool GetLatestRuntimeRouteAudit(
      SFTSRuntimeRouteAudit &audit,
      string &error_message)
     {
      audit.Reset();
      error_message="";
      if(!m_latest_runtime_route.valid)
        {
         error_message="No completed runtime-route audit is available.";
         return(false);
        }
      audit=m_latest_runtime_route;
      return(true);
     }

   SFTSRuntimeRouteStatistics RuntimeRouteStatistics()
     {
      return(m_runtime_route_statistics);
     }



   //+------------------------------------------------------------------+
   //| Build an immutable end-to-end FVG provenance validation view. |
   //+------------------------------------------------------------------+
   bool GetLatestFVGProvenanceValidation(
      SFTSFVGProvenanceValidationSnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();
      error_message="";

      if(!m_latest_market_analysis_cycle.valid ||
         m_latest_market_analysis_cycle.cycle_id==0 ||
         !m_latest_market_analysis_cycle.confirmation.valid)
        {
         error_message="No committed Market Analysis confirmation is available for FVG provenance validation.";
         return(false);
        }

      const SFTSConfirmationResult confirmation=
         m_latest_market_analysis_cycle.confirmation;

      snapshot.cycle_id=m_latest_market_analysis_cycle.cycle_id;
      snapshot.confirmation_id=confirmation.confirmation_id;
      snapshot.confirmation_context_fingerprint=
         confirmation.context_evidence.fvg_snapshot_fingerprint;
      snapshot.confirmation_permit_fingerprint=
         m_latest_market_analysis_cycle.confirmation_schedule_permit.fvg_snapshot_fingerprint;
      snapshot.confirmation_audit_fingerprint=
         m_latest_market_analysis_cycle.confirmation_schedule_audit.fvg_snapshot_fingerprint;
      snapshot.authoritative_fingerprint=
         snapshot.confirmation_context_fingerprint;

      snapshot.confirmation_context_valid=
         confirmation.context_evidence.fvg_snapshot_valid &&
         confirmation.context_evidence.fvg_snapshot_committed &&
         confirmation.context_evidence.fvg_snapshot_current &&
         confirmation.context_evidence.fvg_snapshot_id>0 &&
         confirmation.context_evidence.fvg_snapshot_generation>0 &&
         StringLen(snapshot.confirmation_context_fingerprint)>0;

      snapshot.confirmation_permit_valid=
         m_latest_market_analysis_cycle.confirmation_schedule_permit.valid &&
         StringLen(snapshot.confirmation_permit_fingerprint)>0;

      snapshot.confirmation_audit_valid=
         m_latest_market_analysis_cycle.confirmation_schedule_audit.valid &&
         StringLen(snapshot.confirmation_audit_fingerprint)>0;

      const bool confirmation_actionable=
         confirmation.confirmation_valid &&
         confirmation.threshold_passed &&
         !confirmation.structural_veto &&
         (confirmation.buy_confirmed || confirmation.sell_confirmed);

      snapshot.entry_permit_required=confirmation_actionable;
      snapshot.entry_permit_fingerprint=
         m_latest_entry_schedule_permit.valid ?
         m_latest_entry_schedule_permit.fvg_snapshot_fingerprint : "";
      snapshot.entry_permit_valid=
         !snapshot.entry_permit_required ||
         (m_latest_entry_schedule_permit.valid &&
          m_latest_entry_schedule_permit.state==FTS_SCHEDULE_PERMIT_CONSUMED &&
          StringLen(snapshot.entry_permit_fingerprint)>0);

      snapshot.entry_evidence_required=
         m_latest_entry_runtime_result.valid &&
         m_latest_entry_runtime_result.candidate_generated;
      snapshot.entry_candidate_id=
         snapshot.entry_evidence_required ?
         m_latest_entry_runtime_result.candidate.candidate_id : 0;
      snapshot.entry_evidence_fingerprint=
         snapshot.entry_evidence_required ?
         m_latest_entry_runtime_result.candidate.confirmation.fvg_snapshot_fingerprint : "";
      snapshot.entry_evidence_valid=
         !snapshot.entry_evidence_required ||
         (m_latest_entry_runtime_result.candidate.confirmation.fvg_snapshot_valid &&
          m_latest_entry_runtime_result.candidate.confirmation.fvg_snapshot_committed &&
          m_latest_entry_runtime_result.candidate.confirmation.fvg_snapshot_current &&
          StringLen(snapshot.entry_evidence_fingerprint)>0);

      snapshot.fingerprints_match=
         snapshot.confirmation_context_valid &&
         snapshot.confirmation_permit_valid &&
         snapshot.confirmation_audit_valid &&
         snapshot.authoritative_fingerprint==snapshot.confirmation_permit_fingerprint &&
         snapshot.authoritative_fingerprint==snapshot.confirmation_audit_fingerprint &&
         (!snapshot.entry_permit_required ||
          snapshot.authoritative_fingerprint==snapshot.entry_permit_fingerprint) &&
         (!snapshot.entry_evidence_required ||
          snapshot.authoritative_fingerprint==snapshot.entry_evidence_fingerprint);

      snapshot.successful=
         snapshot.fingerprints_match &&
         snapshot.entry_permit_valid &&
         snapshot.entry_evidence_valid;
      snapshot.valid=true;
      snapshot.message=
         snapshot.successful ?
         StringFormat(
            "FVG provenance PASS | cycle=%I64u confirmation=%I64u candidate=%I64u fingerprint=%s",
            snapshot.cycle_id,
            snapshot.confirmation_id,
            snapshot.entry_candidate_id,
            snapshot.authoritative_fingerprint) :
         StringFormat(
            "FVG provenance FAIL | cycle=%I64u context=%s confirmation_permit=%s confirmation_audit=%s entry_permit=%s entry_evidence=%s",
            snapshot.cycle_id,
            snapshot.confirmation_context_fingerprint,
            snapshot.confirmation_permit_fingerprint,
            snapshot.confirmation_audit_fingerprint,
            snapshot.entry_permit_fingerprint,
            snapshot.entry_evidence_fingerprint);

      if(!snapshot.successful)
        {
         error_message=snapshot.message;
         return(false);
        }

      return(true);
     }

   bool GetLatestSchedulingPermits(
      SFTSConfirmationSchedulePermit &confirmation_permit,
      SFTSEntrySchedulePermit &entry_permit,
      string &error_message)
     {
      confirmation_permit.Reset();
      entry_permit.Reset();
      error_message="";

      if(!m_latest_confirmation_schedule_permit.valid)
        {
         error_message=
            "No Confirmation scheduling permit is available.";
         return(false);
        }

      confirmation_permit=
         m_latest_confirmation_schedule_permit;

      if(m_latest_entry_schedule_permit.valid)
         entry_permit=
            m_latest_entry_schedule_permit;

      return(true);
     }

   bool GetLatestDownstreamAudit(
      SFTSDownstreamStateAudit &audit,
      string &error_message)
     {
      audit.Reset();
      error_message="";

      if(!m_latest_downstream_audit.valid)
        {
         error_message="No downstream state audit is available.";
         return(false);
        }

      audit=m_latest_downstream_audit;
      return(true);
     }

   bool GetDiagnosticsSnapshot(
      SFTSIntegrationDiagnosticsSnapshot &snapshot,
      string &error_message)
     {
      return(BuildDiagnosticsSnapshot(snapshot,error_message));
     }

   bool GetLatestDiagnosticsSnapshot(
      SFTSIntegrationDiagnosticsSnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();
      error_message="";

      if(!m_latest_diagnostics_snapshot.valid)
         return(BuildDiagnosticsSnapshot(snapshot,error_message));

      snapshot=m_latest_diagnostics_snapshot;
      return(true);
     }





   //+------------------------------------------------------------------+
   //| Build a fresh final Phase 26 validation report.                |
   //+------------------------------------------------------------------+
   bool ValidateFinalIntegration(
      SFTSFinalIntegrationValidation &report,
      string &error_message)
     {
      return(
         BuildFinalIntegrationValidation(
            report,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return the latest final validation report.                     |
   //+------------------------------------------------------------------+
   bool GetLatestFinalIntegrationValidation(
      SFTSFinalIntegrationValidation &report,
      string &error_message)
     {
      report.Reset();
      error_message="";

      if(!m_latest_final_validation.valid)
         return(
            BuildFinalIntegrationValidation(
               report,
               error_message));

      report=m_latest_final_validation;
      return(true);
     }

   bool ManagementOnlyMode() const
     {
      return(m_management_only_mode);
     }

   string ManagementOnlyReason() const
     {
      return(m_management_only_reason);
     }

   //+------------------------------------------------------------------+
   //| Start all initialized engines.                                  |
   //+------------------------------------------------------------------+
   bool Start(
      SFTSSystemIntegrationOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();
      error_message="";

      const ulong start_microseconds=
         (ulong)GetMicrosecondCount();

      m_statistics.start_attempts++;

      ulong operation_id=0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_starts++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
            error_message);

         return(false);
        }

      if(!m_initialized)
        {
         error_message=
            "System Integration Engine is not initialized.";

         m_statistics.failed_starts++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_NOT_INITIALIZED,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_NOT_INITIALIZED,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "System Integration start rejected.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      if(m_running)
        {
         error_message=
            "System Integration Engine is already running.";

         m_statistics.failed_starts++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_REJECTED,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_REJECTED,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "System Integration start rejected.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      if(!m_runtime_context.Start(error_message))
        {
         m_statistics.failed_starts++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);

         return(false);
        }

      if(!StartMarketAnalysisSubsystem(error_message))
        {
         string market_stop_error="";
         string runtime_stop_error="";

         StopMarketAnalysisSubsystem(market_stop_error);
         if(m_runtime_context.IsRunning())
            m_runtime_context.Stop(runtime_stop_error);

         AppendComponentError(error_message,"Market Analysis rollback",market_stop_error);
         AppendComponentError(error_message,"Runtime rollback",runtime_stop_error);

         m_statistics.failed_starts++;
         RecordFailure(FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,error_message);
         return(false);
        }

      if(!StartEntrySubsystem(error_message))
        {
         string entry_stop_error="";
         string market_stop_error="";
         string runtime_stop_error="";
         StopEntrySubsystem(entry_stop_error);
         StopMarketAnalysisSubsystem(market_stop_error);
         if(m_runtime_context.IsRunning()) m_runtime_context.Stop(runtime_stop_error);
         AppendComponentError(error_message,"Entry rollback",entry_stop_error);
         AppendComponentError(error_message,"Market Analysis rollback",market_stop_error);
         AppendComponentError(error_message,"Runtime rollback",runtime_stop_error);
         m_statistics.failed_starts++;
         RecordFailure(FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,error_message);
         return(false);
        }

      if(!StartSchedulingSubsystem(error_message))
        {
         m_statistics.failed_starts++;
         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);
         return(false);
        }

      if(!StartRiskSubsystem(error_message))
        {
         string risk_stop_error="";
         string entry_stop_error="";
         string market_stop_error="";
         string runtime_stop_error="";
         StopRiskSubsystem(risk_stop_error);
         StopEntrySubsystem(entry_stop_error);
         StopMarketAnalysisSubsystem(market_stop_error);
         if(m_runtime_context.IsRunning()) m_runtime_context.Stop(runtime_stop_error);
         AppendComponentError(error_message,"Risk rollback",risk_stop_error);
         AppendComponentError(error_message,"Entry rollback",entry_stop_error);
         AppendComponentError(error_message,"Market Analysis rollback",market_stop_error);
         AppendComponentError(error_message,"Runtime rollback",runtime_stop_error);
         m_statistics.failed_starts++;
         RecordFailure(FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,error_message);
         return(false);
        }

      if(!m_execution_engine.Start(error_message))
        {
         string risk_stop_error="";
         string entry_stop_error="";
         string market_stop_error="";
         string runtime_stop_error="";

         StopRiskSubsystem(risk_stop_error);
         StopEntrySubsystem(entry_stop_error);
         StopMarketAnalysisSubsystem(market_stop_error);
         m_runtime_context.Stop(runtime_stop_error);

         AppendComponentError(
            error_message,
            "Risk rollback",
            risk_stop_error);

         AppendComponentError(
            error_message,
            "Entry rollback",
            entry_stop_error);

         AppendComponentError(
            error_message,
            "Market Analysis rollback",
            market_stop_error);

         AppendComponentError(
            error_message,
            "Runtime rollback",
            runtime_stop_error);

         m_statistics.failed_starts++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);

         return(false);
        }

      if(!StartDownstreamSubsystems(error_message))
        {
         string downstream_stop_error="";
         string execution_stop_error="";
         string risk_stop_error="";
         string entry_stop_error="";
         string market_stop_error="";
         string runtime_stop_error="";

         StopDownstreamSubsystems(downstream_stop_error);

         if(m_execution_engine.IsRunning())
            m_execution_engine.Stop(execution_stop_error);

         StopRiskSubsystem(risk_stop_error);
         StopEntrySubsystem(entry_stop_error);
         StopMarketAnalysisSubsystem(market_stop_error);

         if(m_runtime_context.IsRunning())
            m_runtime_context.Stop(runtime_stop_error);

         AppendComponentError(
            error_message,
            "Downstream rollback",
            downstream_stop_error);

         AppendComponentError(
            error_message,
            "Execution rollback",
            execution_stop_error);

         AppendComponentError(
            error_message,
            "Risk rollback",
            risk_stop_error);

         AppendComponentError(
            error_message,
            "Entry rollback",
            entry_stop_error);

         AppendComponentError(
            error_message,
            "Market Analysis rollback",
            market_stop_error);

         AppendComponentError(
            error_message,
            "Runtime rollback",
            runtime_stop_error);

         m_statistics.failed_starts++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_DEPENDENCY_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "Downstream runtime startup failed.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      m_running=true;

      m_latest_start_time=
         FTSIntegrationSafeCurrentTime();

      m_state=
         FTS_INTEGRATION_STATE_RECOVERING;

      SetReadiness(
         FTS_INTEGRATION_ENGINE_RUNTIME_CONTEXT,
         true,true,true,
         m_runtime_context.IsValid(),
         m_runtime_context.IsValid(),
         "Runtime Context running.",
         "");

      const bool execution_operational=
         m_execution_engine.IsOperational() &&
         m_execution_lifecycle_coordinator.IsInitialized();

      SetReadiness(
         FTS_INTEGRATION_ENGINE_EXECUTION,
         true,true,true,
         execution_operational,
         execution_operational,
         "Execution subsystem running.",
         execution_operational ?
            "" :
            "Execution subsystem is not operational.");

CloseRuntimeGates();

m_state=
   FTS_INTEGRATION_STATE_RECOVERING;

string recovery_error="";

if(!CompleteStartupRecovery(
      recovery_error))
  {
   error_message=
      recovery_error;

   CloseRuntimeGates();

   m_state=
      FTS_INTEGRATION_STATE_DEGRADED;

   m_statistics.capital_safety_vetoes++;

   RecordFailure(
      FTS_INTEGRATION_RESULT_RECOVERY_GATE_CLOSED,
      error_message);

   string downstream_stop_error="";
   string execution_stop_error="";
   string market_stop_error="";
   string runtime_stop_error="";

   StopDownstreamSubsystems(
      downstream_stop_error);

   if(m_execution_engine.IsRunning())
      m_execution_engine.Stop(
         execution_stop_error);

   StopMarketAnalysisSubsystem(
      market_stop_error);

   if(m_runtime_context.IsRunning())
      m_runtime_context.Stop(
         runtime_stop_error);

   AppendComponentError(
      error_message,
      "Downstream rollback",
      downstream_stop_error);

   AppendComponentError(
      error_message,
      "Execution rollback",
      execution_stop_error);

   AppendComponentError(
      error_message,
      "Market Analysis rollback",
      market_stop_error);

   AppendComponentError(
      error_message,
      "Runtime rollback",
      runtime_stop_error);

   m_running=false;

   BuildOperationResult(
      operation_id,
      FTS_INTEGRATION_RESULT_RECOVERY_GATE_CLOSED,
      FTS_INTEGRATION_EVENT_SOURCE_RECOVERY,
      false,
      true,
      "Startup Recovery failed; runtime engines were rolled back and trading remains disabled.",
      error_message,
      FTSIntegrationElapsedMicroseconds(
         start_microseconds),
      operation_result);

   return(false);
  }

m_state=
   FTS_INTEGRATION_STATE_RUNNING;

m_latest_result=
   m_management_only_mode ?
      FTS_INTEGRATION_RESULT_COMPLETED_WITH_WARNING :
      FTS_INTEGRATION_RESULT_COMPLETED;

      string visualization_start_error="";

      if(!StartVisualization(visualization_start_error))
        {
         error_message=
            "Visualization startup failed: "+
            visualization_start_error;

         string rollback_error="";
         SFTSSystemIntegrationOperationResult rollback_result;
         rollback_result.Reset();

         Stop(rollback_result,rollback_error);

         RecordFailure(
            FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            false,
            false,
            "Visualization startup failed; runtime was rolled back.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      // Phase 27 Part 1B.1: do not wait for the next H1/H4/etc. rollover
      // before showing real completed-bar Market Structure, Liquidity,
      // Order Block, and Confirmation data. This startup pass is strictly
      // visualization synchronization and does not route Entry/Risk/Execution.
      string initial_visualization_error="";
      if(!SynchronizeInitialClosedBarVisualization(
            initial_visualization_error))
        {
         // History or one analytical dependency can still be synchronizing
         // immediately after attachment. Keep the EA running fail-closed and
         // retry from ProcessTimer(). Never invent market or trade-plan data.
         m_visualization_last_error=initial_visualization_error;

         PrintFormat(
            "[Failure_To_Success] Initial closed-bar synchronization pending | "
            "symbol=%s | timeframe=%s | market_gate=%s | error=%s",
            m_config.symbol,
            EnumToString(m_config.chart_timeframe),
            m_market_analysis_gate_open ? "open" : "closed",
            initial_visualization_error);
        }
      else
        {
         PrintFormat(
            "[Failure_To_Success] Initial closed-bar synchronization completed | "
            "symbol=%s | timeframe=%s | closed_bar=%s | market_gate=%s",
            m_config.symbol,
            EnumToString(m_config.chart_timeframe),
            TimeToString(
               m_latest_market_analysis_cycle.requested_closed_bar_time,
               TIME_DATE|TIME_MINUTES),
            m_market_analysis_gate_open ? "open" : "closed");
        }

      m_statistics.successful_starts++;
      m_statistics.latest_start_time=
         m_latest_start_time;

      if(m_management_only_mode)
        {
         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_COMPLETED_WITH_WARNING,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            true,
            true,
            "Runtime started in management-only mode. Existing-position "
            "management, Recovery, Portfolio, Lifecycle, visualization, and "
            "monitoring remain active; new Entries and Execution are disabled.",
            m_management_only_reason,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);
        }
      else
        {
         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_COMPLETED,
            FTS_INTEGRATION_EVENT_SOURCE_INIT,
            true,
            false,
            "All runtime engines, including Market Analysis, started; startup Recovery completed, "
            "and all mandatory safety gates opened.",
            "",
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);
        }

      return(true);
     }
     
//+------------------------------------------------------------------+
//| Process one MT5 timer-maintenance cycle.                           |
//+------------------------------------------------------------------+
bool ProcessTimer(
   SFTSPortfolioRefreshResult       &portfolio_result,
   SFTSRecoveryRunResult            &recovery_result,
   SFTSAnalyticsCalculationResponse &analytics_result,
   string                           &error_message)
  {
   portfolio_result.Reset();
   recovery_result.Reset();
   analytics_result.Reset();

   error_message="";

   const ulong start_microseconds=
      (ulong)GetMicrosecondCount();

   if(!m_initialized ||
      !m_running)
     {
      error_message=
         "System Integration Engine is not running.";

      RecordFailure(
         FTS_INTEGRATION_RESULT_NOT_RUNNING,
         error_message);

      return(false);
     }

   string route_error="";
   if(!BeginRuntimeRoute(
         FTS_RUNTIME_ROUTE_TIMER,
         FTS_INTEGRATION_EVENT_SOURCE_TIMER,
         FTSIntegrationSafeCurrentTime(),
         m_statistics.timer_events+1,
         0,
         "OnTimer",
         route_error))
     {
      error_message=route_error;
      RecordFailure(
         FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
         error_message);
      RecordTimerLatency(start_microseconds);
      return(false);
     }

   if(!m_runtime_route_active)
     {
      RecordTimerLatency(start_microseconds);
      return(true);
     }

   BeginDownstreamAudit(
      false,true,false,0,0,0);

   // PGM-26 Phase 01 (finding F-001): throttled durable capital-state
   // sampling. The persistence unit enforces the 300 s cadence internally;
   // a failed periodic save is surfaced loudly but is non-fatal to the
   // route -- its worst case degrades to pre-fix behavior, never an unsafe
   // direction (restore remains fail-closed at startup).
   if(m_capital_state_persistence.IsConfigured() &&
      m_capital_state_persistence.SampleDue(
         FTSIntegrationSafeCurrentTime()))
     {
      SFTSRiskAccountState sampled_account_state;
      sampled_account_state.Reset();

      string sampled_state_error="";

      if(m_risk_engine.GetCurrentAccountState(
            sampled_account_state,sampled_state_error))
        {
         string capital_sample_error="";

         if(!m_capital_state_persistence.CaptureAndPersist(
               AccountInfoInteger(ACCOUNT_LOGIN),
               sampled_account_state.currency,
               sampled_account_state.trading_day_start,
               sampled_account_state.daily_start_balance,
               sampled_account_state.daily_start_equity,
               MathMax(sampled_account_state.peak_balance,
                       AccountInfoDouble(ACCOUNT_BALANCE)),
               MathMax(sampled_account_state.peak_equity,
                       AccountInfoDouble(ACCOUNT_EQUITY)),
               false,
               capital_sample_error) &&
            StringLen(capital_sample_error)>0)
           {
            PrintFormat(
               "[Failure_To_Success] Capital-state persist failed | %s",
               capital_sample_error);
           }
        }
     }



   if(!m_runtime_event_coordinator.ProcessTimer(
         portfolio_result,
         recovery_result,
         analytics_result,
         error_message))
     {
      CloseRuntimeGates();

      m_statistics.capital_safety_vetoes++;

      RecordFailure(
         FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
         error_message);

      RecordTimerLatency(
         start_microseconds);

      FailRuntimeRoute(error_message);
      return(false);
     }

   m_latest_downstream_audit.portfolio_reconciled=true;
   m_latest_downstream_audit.recovery_evaluated=
      recovery_result.valid;
   m_latest_downstream_audit.recovery_completed=
      recovery_result.valid &&
      recovery_result.completed;
   m_latest_downstream_audit.analytics_processed=
      m_config.enable_analytics;

   string timer_downstream_error="";
   if(!CompleteDownstreamAudit(
         "Timer portfolio, Recovery, and Analytics maintenance completed.",
         timer_downstream_error))
     {
      error_message=timer_downstream_error;
      CloseRuntimeGates();
      RecordFailure(
         FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
         error_message);
      RecordTimerLatency(start_microseconds);
      FailRuntimeRoute(error_message);
      return(false);
     }



   m_statistics.timer_events++;
   m_statistics.latest_timer_time=
      FTSIntegrationSafeCurrentTime();

   if(recovery_result.valid &&
      recovery_result.completed)
     {
      m_health.latest_recovery_time=
         FTSIntegrationSafeCurrentTime();
     }

   // Retry startup synchronization only for transient dependency warm-up.
   // Deterministic analytical rejection remains fail-closed until a new
   // completed bar appears; the same bar is never recommitted every second.
   if(!HasAuthoritativeMarketSynchronization())
     {
      ENUM_TIMEFRAMES retry_timeframe=m_config.chart_timeframe;
      if(retry_timeframe==PERIOD_CURRENT)
         retry_timeframe=(ENUM_TIMEFRAMES)Period();

      const datetime current_closed_bar=
         retry_timeframe==PERIOD_CURRENT ? 0 :
         iTime(m_config.symbol,retry_timeframe,1);

      const bool new_closed_bar_available=
         current_closed_bar>0 &&
         current_closed_bar!=m_initial_sync_last_attempted_bar;

      const bool retry_allowed=
         m_initial_sync_last_attempted_bar<=0 ||
         m_initial_sync_retryable_failure ||
         new_closed_bar_available;

      if(retry_allowed)
        {
         string initial_visualization_retry_error="";

         if(!SynchronizeInitialClosedBarVisualization(
               initial_visualization_retry_error))
           {
            m_visualization_last_error=
               initial_visualization_retry_error;

            // Discovery Item D9: throttle -- retry_allowed stays true every tick for a retryable
            // failure, so without this the log below repeats once per timer tick for as long as the
            // underlying failure persists.
            const datetime retry_log_now=TimeCurrent();

            if(m_initial_sync_retry_last_logged<=0 ||
               (retry_log_now-m_initial_sync_retry_last_logged)>=
                  FTS_DASHBOARD_FAILURE_LOG_THROTTLE_SECONDS)
              {
               PrintFormat(
                  "[Failure_To_Success] Initial closed-bar synchronization retry %s | "
                  "timer_event=%I64u | symbol=%s | timeframe=%s | closed_bar=%s | error=%s",
                  m_initial_sync_retryable_failure ? "pending" : "suspended",
                  m_statistics.timer_events+1,
                  m_config.symbol,
                  EnumToString(retry_timeframe),
                  current_closed_bar>0 ?
                     TimeToString(current_closed_bar,TIME_DATE|TIME_MINUTES) :
                     "unavailable",
                  initial_visualization_retry_error);

               m_initial_sync_retry_last_logged=retry_log_now;
              }
           }
         else
           {
            PrintFormat(
               "[Failure_To_Success] Initial closed-bar synchronization retry completed | "
               "closed_bar=%s | market_gate=%s",
               TimeToString(
                  m_latest_market_analysis_cycle.requested_closed_bar_time,
                  TIME_DATE|TIME_MINUTES),
               m_market_analysis_gate_open ? "open" : "closed");
           }
        }
     }

   string gate_error="";

   if(!SynchronizeRuntimeGates(
         gate_error))
     {
      error_message=
         gate_error;

      CloseRuntimeGates();

      RecordFailure(
         FTS_INTEGRATION_RESULT_HEALTH_GATE_CLOSED,
         error_message);

      RecordTimerLatency(
         start_microseconds);

      FailRuntimeRoute(error_message);
      return(false);
     }

   string visualization_maintenance_error="";

   if(!ProcessVisualizationTradePlanMaintenance(
         visualization_maintenance_error))
     {
      m_visualization_last_error=
         visualization_maintenance_error;
     }

   m_state=
      FTS_INTEGRATION_STATE_RUNNING;

   m_latest_result=
      FTS_INTEGRATION_RESULT_COMPLETED;


   CompleteRuntimeRoute("Timer maintenance route completed.");
   RecordTimerLatency(
      start_microseconds);

   return(true);
  }
     
//+------------------------------------------------------------------+
//| Process one MT5 tick through Runtime Context and Position Manager. |
//+------------------------------------------------------------------+
bool ProcessTick(
   bool     &new_bar,
   datetime &closed_bar_time,
   SFTSPositionManagementCycleResult &position_results[],
   int      &position_result_count,
   string   &error_message)
  {
   new_bar=false;
   closed_bar_time=0;

   ArrayFree(position_results);

   position_result_count=0;
   error_message="";

   const ulong start_microseconds=
      (ulong)GetMicrosecondCount();

   if(!m_initialized ||
      !m_running)
     {
      error_message=
         "System Integration Engine is not running.";

      RecordFailure(
         FTS_INTEGRATION_RESULT_NOT_RUNNING,
         error_message);

      return(false);
     }

   string route_error="";
   if(!BeginRuntimeRoute(
         FTS_RUNTIME_ROUTE_TICK,
         FTS_INTEGRATION_EVENT_SOURCE_TICK,
         FTSIntegrationSafeCurrentTime(),
         m_statistics.tick_events+1,
         0,
         "OnTick",
         route_error))
     {
      error_message=route_error;
      CloseRuntimeGates();
      RecordFailure(FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,error_message);
      RecordTickLatency(start_microseconds);
      return(false);
     }

   if(!m_runtime_route_active)
     {
      RecordTickLatency(start_microseconds);
      return(true);
     }

   BeginDownstreamAudit(
      false,false,true,0,0,0);





   if(!m_runtime_event_coordinator.ProcessTick(
         new_bar,
         closed_bar_time,
         position_results,
         position_result_count,
         error_message))
     {
      CloseRuntimeGates();

      m_statistics.capital_safety_vetoes++;

      RecordFailure(
         FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
         error_message);

      RecordTickLatency(
         start_microseconds);

      FailRuntimeRoute(error_message);
      return(false);
     }

   m_latest_downstream_audit.position_management_processed=
      m_config.process_position_management_on_tick;
   m_latest_downstream_audit.managed_position_count=
      position_result_count;

   string tick_downstream_error="";
   if(!CompleteDownstreamAudit(
         "Tick position-management route completed.",
         tick_downstream_error))
     {
      error_message=tick_downstream_error;
      CloseRuntimeGates();
      RecordFailure(
         FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
         error_message);
      RecordTickLatency(start_microseconds);
      FailRuntimeRoute(error_message);
      return(false);
     }



   m_statistics.tick_events++;
   m_statistics.latest_tick_time=
      FTSIntegrationSafeCurrentTime();

   if(new_bar)
     {
      CompleteRuntimeRoute("Tick route completed and emitted one closed-bar event.");

      string closed_bar_route_error="";
      if(!BeginRuntimeRoute(
            FTS_RUNTIME_ROUTE_CLOSED_BAR,
            FTS_INTEGRATION_EVENT_SOURCE_NEW_BAR,
            closed_bar_time,
            (ulong)closed_bar_time,
            0,
            StringFormat("ClosedBar|%I64d",(long)closed_bar_time),
            closed_bar_route_error))
        {
         error_message=closed_bar_route_error;
         CloseRuntimeGates();
         RecordFailure(FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,error_message);
         RecordTickLatency(start_microseconds);
         FailRuntimeRoute(error_message);
         return(false);
        }

      if(!m_runtime_route_active)
        {
         RecordTickLatency(start_microseconds);
         return(true);
        }

      const ulong new_bar_start=
         (ulong)GetMicrosecondCount();

      m_statistics.new_bar_events++;
      m_statistics.latest_new_bar_time=
         closed_bar_time;

      string market_analysis_error="";
      SFTSMarketAnalysisCycleResult market_analysis_result;
      market_analysis_result.Reset();

      if(!m_market_analysis_runtime_coordinator.ProcessClosedBar(
            closed_bar_time,
            market_analysis_result,
            market_analysis_error))
        {
         m_latest_market_analysis_cycle=market_analysis_result;
         m_market_analysis_gate_open=false;
         RecalculateTradingGate();
         error_message=market_analysis_error;
         m_statistics.capital_safety_vetoes++;
         RecordFailure(
            FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
            error_message);
         RecordNewBarLatency(new_bar_start);
         RecordTickLatency(start_microseconds);
         FailRuntimeRoute(error_message);
         return(false);
        }

      m_latest_market_analysis_cycle=market_analysis_result;
      m_market_analysis_gate_open=
         market_analysis_result.successful &&
         market_analysis_result.valid &&
         m_market_analysis_lifecycle_coordinator.IsOperational();

      // Gate-6 fix: the composite trading gate must be recomputed here, right
      // after a successful closed-bar commit opens the market-analysis gate.
      // SynchronizeRuntimeGates() (called earlier this tick, before ProcessClosedBar)
      // last recalculated m_trading_gate_open while the market-analysis gate still
      // reflected the PREVIOUS (usually stale-structure-failed) cycle, leaving it
      // closed. Without recomputing it here, the downstream entry/Risk trading-
      // authority check (BuildAuthoritySnapshot, which reads m_trading_gate_open)
      // sees a stale-closed gate on every actionable setup and vetoes the trade --
      // the reason no trade could ever fire. RecalculateTradingGate() only ANDs the
      // gates, so any other genuinely-closed mandatory gate still keeps trading shut.
      RecalculateTradingGate();

      // Part 6J Part 1: map current engine histories into chart objects.
      // Visualization errors are isolated from trade authorization.
      string visualization_analysis_error="";

      if(!RenderLiveMarketAnalysis(
            market_analysis_result,
            visualization_analysis_error))
        {
         m_visualization_last_error=
            visualization_analysis_error;
        }

      // Confirmation scheduling is owned inside the closed-bar runtime
      // coordinator. The outer Integration Engine only retains the terminal
      // permit and cycle identity for health reporting and downstream entry.
      m_latest_confirmation_schedule_permit=
         market_analysis_result.confirmation_schedule_permit;
      m_latest_scheduled_cycle_id=
         market_analysis_result.cycle_id;

      SFTSEntryRuntimeResult entry_result;
      entry_result.Reset();
      string entry_error="";

      const bool scheduled_confirmation_actionable=
         market_analysis_result.confirmation.valid &&
         market_analysis_result.confirmation.confirmation_valid &&
         market_analysis_result.confirmation.threshold_passed &&
         !market_analysis_result.confirmation.structural_veto &&
         (market_analysis_result.confirmation.buy_confirmed ||
          market_analysis_result.confirmation.sell_confirmed);

      SFTSEntrySchedulePermit reserved_entry_permit;
      reserved_entry_permit.Reset();

      datetime entry_consumption_time=0;
      bool entry_permit_required=false;
      string scheduling_error="";

      if(scheduled_confirmation_actionable)
        {
         SFTSCommittedConfirmationScheduleInput entry_schedule_input;
         entry_schedule_input.Reset();

         entry_schedule_input.cycle=market_analysis_result.confirmation_schedule_permit.cycle;
         entry_schedule_input.confirmation_id=
            market_analysis_result.confirmation.confirmation_id;
         entry_schedule_input.confirmation_time=
            market_analysis_result.confirmation_schedule_audit.consumption_time;
         entry_schedule_input.confirmation_fingerprint=
            StringFormat(
               "CONFIRMATION|%I64u|%s",
               market_analysis_result.confirmation.confirmation_id,
               market_analysis_result.commit_fingerprint);
         entry_schedule_input.context_fingerprint=
            market_analysis_result.confirmation_schedule_permit.context_fingerprint;
         entry_schedule_input.order_block_fingerprint=
            market_analysis_result.confirmation_schedule_permit.order_block_fingerprint;
         entry_schedule_input.fvg_snapshot_fingerprint=
            market_analysis_result.confirmation_schedule_permit.fvg_snapshot_fingerprint;
         entry_schedule_input.confirmation_committed=true;
         entry_schedule_input.confirmation_actionable=true;
         entry_schedule_input.structural_veto_present=
            market_analysis_result.confirmation.structural_veto;
         entry_schedule_input.valid=true;

         const datetime entry_issue_time=
            market_analysis_result.confirmation_schedule_audit.consumption_time+1;
         const datetime entry_reservation_time=
            entry_issue_time+1;
         entry_consumption_time=
            entry_reservation_time+1;

         SFTSSchedulingResult entry_issue_result;
         entry_issue_result.Reset();

         if(!m_confirmation_entry_scheduler.IssueEntryPermit(
               entry_schedule_input,
               entry_issue_time,
               m_latest_entry_schedule_permit,
               entry_issue_result,
               scheduling_error) ||
            !entry_issue_result.valid ||
            !entry_issue_result.successful ||
            entry_issue_result.decision!=
               FTS_SCHEDULE_DECISION_PERMIT_ISSUED)
           {
            error_message=
               "Entry permit issuance failed: "+
               (StringLen(scheduling_error)>0 ?
                scheduling_error :
                entry_issue_result.message);
            m_statistics.capital_safety_vetoes++;
            RecordFailure(
               FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
               error_message);
            RecordNewBarLatency(new_bar_start);
            RecordTickLatency(start_microseconds);
            FailRuntimeRoute(error_message);
            return(false);
           }

         SFTSSchedulingResult entry_reservation_result;
         entry_reservation_result.Reset();

         if(!m_confirmation_entry_scheduler.ReserveEntryPermit(
               m_latest_entry_schedule_permit.permit_id,
               entry_reservation_time,
               reserved_entry_permit,
               entry_reservation_result,
               scheduling_error) ||
            !entry_reservation_result.valid ||
            !entry_reservation_result.successful ||
            reserved_entry_permit.state!=
               FTS_SCHEDULE_PERMIT_RESERVED)
           {
            error_message=
               "Entry permit reservation failed: "+
               (StringLen(scheduling_error)>0 ?
                scheduling_error :
                entry_reservation_result.message);
            m_statistics.capital_safety_vetoes++;
            RecordFailure(
               FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
               error_message);
            RecordNewBarLatency(new_bar_start);
            RecordTickLatency(start_microseconds);
            FailRuntimeRoute(error_message);
            return(false);
           }

         entry_permit_required=true;
        }

      if(!m_entry_runtime_coordinator.ProcessConfirmation(
            market_analysis_result.confirmation,
            entry_result,
            entry_error))
        {
         m_latest_entry_runtime_result=entry_result;
         m_entry_gate_open=false;
         RecalculateTradingGate();
         error_message=entry_error;
         m_statistics.capital_safety_vetoes++;
         RecordFailure(FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,error_message);
         RecordNewBarLatency(new_bar_start);
         RecordTickLatency(start_microseconds);
         FailRuntimeRoute(error_message);
         return(false);
        }

      if(entry_permit_required)
        {
         SFTSEntrySchedulePermit consumed_entry_permit;
         consumed_entry_permit.Reset();

         SFTSSchedulingResult entry_consumption_result;
         entry_consumption_result.Reset();

         const bool entry_evaluation_committed=
            entry_result.valid &&
            entry_result.successful;

         if(!m_confirmation_entry_scheduler.ConsumeEntryPermit(
               m_latest_entry_schedule_permit.permit_id,
               entry_consumption_time,
               entry_evaluation_committed,
               consumed_entry_permit,
               entry_consumption_result,
               scheduling_error) ||
            !entry_consumption_result.valid ||
            !entry_consumption_result.successful ||
            consumed_entry_permit.state!=
               FTS_SCHEDULE_PERMIT_CONSUMED)
           {
            error_message=
               "Entry permit consumption failed: "+
               (StringLen(scheduling_error)>0 ?
                scheduling_error :
                entry_consumption_result.message);
            m_entry_gate_open=false;
            RecalculateTradingGate();
            m_statistics.capital_safety_vetoes++;
            RecordFailure(
               FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
               error_message);
            RecordNewBarLatency(new_bar_start);
            RecordTickLatency(start_microseconds);
            FailRuntimeRoute(error_message);
            return(false);
           }

         m_latest_entry_schedule_permit=
            consumed_entry_permit;
        }

      m_latest_entry_runtime_result=entry_result;
      m_entry_gate_open=m_entry_engine.IsInitialized() &&
                        m_entry_engine.IsRunning() &&
                        m_entry_engine.IsValid();

      SetReadiness(FTS_INTEGRATION_ENGINE_ENTRY,true,true,true,
                   m_entry_gate_open,m_entry_gate_open,
                   entry_result.message,
                   m_entry_gate_open ? "" : "Entry Engine became non-operational.");

      SFTSRiskRuntimeResult risk_result;
      risk_result.Reset();
      string risk_error="";

      if(!m_risk_runtime_coordinator.ProcessCandidate(
            entry_result.candidate,
            market_analysis_result.cycle_id,
            m_recovery_gate_open,
            m_portfolio_gate_open,
            m_lifecycle_gate_open,
            m_health_gate_open,
            m_trading_gate_open,
            risk_result,
            risk_error))
        {
         m_latest_risk_runtime_result=risk_result;
         m_risk_gate_open=false;
         RecalculateTradingGate();
         error_message=risk_error;
         m_statistics.capital_safety_vetoes++;
         RecordFailure(FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,error_message);
         SetReadiness(FTS_INTEGRATION_ENGINE_RISK,true,true,
                      m_risk_engine.IsRunning(),false,false,
                      "Risk evaluation failed.",error_message);
         RecordNewBarLatency(new_bar_start);
         RecordTickLatency(start_microseconds);
         FailRuntimeRoute(error_message);
         return(false);
        }

      m_latest_risk_runtime_result=risk_result;
      m_risk_gate_open=m_risk_engine.IsInitialized() &&
                       m_risk_engine.IsRunning() &&
                       m_risk_engine.IsValid();

      SetReadiness(FTS_INTEGRATION_ENGINE_RISK,true,true,true,
                   m_risk_gate_open,m_risk_gate_open,
                   risk_result.message,
                   m_risk_gate_open ? "" : "Risk Management Engine became non-operational.");

      if(risk_result.vetoed || risk_result.rejected)
         m_statistics.capital_safety_vetoes++;

      // Part 6J Part 2: render the current Entry/Risk plan.
      // Visualization remains isolated from trading authorization.
      string visualization_trade_plan_error="";

      if(!RenderLiveTradePlan(
            entry_result,
            risk_result,
            visualization_trade_plan_error))
        {
         m_visualization_last_error=
            visualization_trade_plan_error;
        }

      m_execution_gate_open=
         m_execution_engine.IsOperational() &&
         m_execution_lifecycle_coordinator.IsInitialized() &&
         m_execution_runtime_coordinator.IsConfigured();

      RecalculateTradingGate();

      SFTSExecutionRuntimeResult execution_result;
      execution_result.Reset();
      string execution_error="";

      if(risk_result.approved)
        {
         if(!entry_permit_required ||
            m_latest_confirmation_schedule_permit.state!=
               FTS_SCHEDULE_PERMIT_CONSUMED ||
            m_latest_entry_schedule_permit.state!=
               FTS_SCHEDULE_PERMIT_CONSUMED)
           {
            error_message=
               "Execution blocked because Confirmation or Entry permit provenance is incomplete.";
            m_statistics.capital_safety_vetoes++;
            RecordFailure(
               FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
               error_message);
            RecordNewBarLatency(new_bar_start);
            RecordTickLatency(start_microseconds);
            FailRuntimeRoute(error_message);
            return(false);
           }

         if(!m_execution_enabled)
           {
            error_message="Risk approved a candidate while the final Trading/Execution gate was closed.";
            m_statistics.capital_safety_vetoes++;
            RecordFailure(FTS_INTEGRATION_RESULT_HEALTH_GATE_CLOSED,error_message);
            RecordNewBarLatency(new_bar_start);
            RecordTickLatency(start_microseconds);
            FailRuntimeRoute(error_message);
            return(false);
           }

         if(!m_execution_runtime_coordinator.ProcessApprovedPlan(
               risk_result.approved_plan,
               m_execution_enabled,
               execution_result,
               execution_error))
           {
            m_latest_execution_runtime_result=execution_result;
            m_execution_gate_open=false;
            RecalculateTradingGate();
            error_message=execution_error;
            m_statistics.capital_safety_vetoes++;
            RecordFailure(FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,error_message);
            SetReadiness(FTS_INTEGRATION_ENGINE_EXECUTION,true,true,
                         m_execution_engine.IsRunning(),false,false,
                         "Trade Execution runtime failure.",error_message);
            RecordNewBarLatency(new_bar_start);
            RecordTickLatency(start_microseconds);
            FailRuntimeRoute(error_message);
            return(false);
           }
        }
      else
        {
         m_execution_runtime_coordinator.ProcessApprovedPlan(
            risk_result.approved_plan,
            false,
            execution_result,
            execution_error);
        }

      m_latest_execution_runtime_result=execution_result;

      // VIS-C1-005: capture the standing pending order ONCE, only when this cycle actually placed a
      // pending order. Gating on pending_placed is essential -- later cycles overwrite
      // m_latest_execution_runtime_result with no-op executions, so an ungated capture would be wiped.
      // The direction/entry/SL/TP/volume fields are a read-only projection snapshot only. The order
      // ticket (Amendment 40) is the one field here that IS consumed by a trading path --
      // RefreshStandingCandidates() needs it to know which broker order to cancel if this candidate
      // later expires with no fresh confirmation ever arriving to re-examine it.
      if(execution_result.pending_placed &&
         execution_result.execution_intent.approved_volume>0.0)
        {
         m_active_pending_valid=true;
         m_active_pending_candidate_id=execution_result.execution_intent.candidate_id;
         m_active_pending_direction=execution_result.execution_intent.direction;
         m_active_pending_entry=execution_result.execution_intent.requested_entry_price;
         m_active_pending_stop_loss=execution_result.execution_intent.stop_loss_price;
         m_active_pending_take_profit=execution_result.execution_intent.take_profit_price;
         m_active_pending_volume=execution_result.execution_intent.approved_volume;
         m_active_pending_order_ticket=execution_result.execution_record.execution_result.order_ticket;
         m_pending_dashboard_risk_percent=
            VisualizationApprovedRiskPercent(execution_result.execution_intent.candidate_id);
        }

      // Amendment 40 (ENTRY-ORDER-LIFECYCLE-GAP.md §1-2/§3.5): re-check the standing candidate for
      // age/OB-invalidation/price-moved-away every closed-bar cycle, independent of whether this
      // cycle's own confirmation was actionable, and cancel its resting broker order if it
      // genuinely expires. Best-effort, non-fatal -- see RefreshStandingCandidates() below.
      RefreshStandingCandidates();

      string visualization_execution_error="";

      if(!SynchronizeTradePlanAfterExecution(
            entry_result,
            risk_result,
            execution_result,
            visualization_execution_error))
        {
         m_visualization_last_error=
            visualization_execution_error;
        }

      m_execution_gate_open=m_execution_engine.IsOperational() &&
                            m_execution_lifecycle_coordinator.IsInitialized() &&
                            m_execution_runtime_coordinator.IsConfigured();

      SetReadiness(FTS_INTEGRATION_ENGINE_EXECUTION,true,true,
                   m_execution_engine.IsRunning(),
                   m_execution_gate_open,
                   m_execution_gate_open,
                   execution_result.message,
                   m_execution_gate_open ? "" : "Trade Execution subsystem became non-operational.");

      RecalculateTradingGate();

      SFTSPositionManagementRuntimeResult position_runtime_result;
      position_runtime_result.Reset();
      string position_runtime_error="";

      if(!m_position_runtime_coordinator.ProcessExecution(
            execution_result.execution_record,
            position_runtime_result,
            position_runtime_error))
        {
         m_latest_position_runtime_result=position_runtime_result;
         m_position_management_enabled=false;
         m_health_gate_open=false;
         m_entries_enabled=false;
         m_execution_enabled=false;
         m_trading_gate_open=false;
         error_message=position_runtime_error;
         m_statistics.capital_safety_vetoes++;
         RecordFailure(FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,error_message);
         SetReadiness(FTS_INTEGRATION_ENGINE_POSITION_MANAGEMENT,true,true,
                      m_position_management_engine.IsRunning(),false,false,
                      "Position registration/reconciliation failure after broker execution.",
                      error_message);
         RecordNewBarLatency(new_bar_start);
         RecordTickLatency(start_microseconds);
         FailRuntimeRoute(error_message);
         return(false);
        }

      m_latest_position_runtime_result=position_runtime_result;
      m_position_management_enabled=
         m_position_management_engine.IsRunning() &&
         !m_position_management_engine.HasSafetyVeto() &&
         !m_position_management_engine.ReconciliationRequired() &&
         m_position_runtime_coordinator.IsConfigured();

      SetReadiness(FTS_INTEGRATION_ENGINE_POSITION_MANAGEMENT,true,true,
                   m_position_management_engine.IsRunning(),
                   !m_position_management_engine.HasSafetyVeto(),
                   m_position_management_enabled,
                   position_runtime_result.message,
                   m_position_management_enabled ? "" :
                   "Position Management is blocked by safety veto or reconciliation state.");

      SFTSTradeLifecycleRuntimeResult lifecycle_runtime_result;
      lifecycle_runtime_result.Reset();
      string lifecycle_runtime_error="";

      if(!m_trade_lifecycle_runtime_coordinator.ProcessManagedPosition(
            position_runtime_result,
            lifecycle_runtime_result,
            lifecycle_runtime_error))
        {
         SFTSDurablePartialCommitRecord durable_partial_commit;
         durable_partial_commit.Reset();
         string durable_partial_commit_error="";
         if(position_runtime_result.position_registered &&
            position_runtime_result.managed_position.valid &&
            risk_result.approved_plan.valid)
           {
            if(!PersistLifecyclePartialCommit(
                  execution_result.execution_record,
                  risk_result.approved_plan,
                  position_runtime_result.managed_position,
                  lifecycle_runtime_error,
                  durable_partial_commit,
                  durable_partial_commit_error))
              {
               lifecycle_runtime_error+=
                  " | Durable partial-commit persistence failed: "+
                  durable_partial_commit_error;
              }
           }

         m_latest_trade_lifecycle_runtime_result=lifecycle_runtime_result;
         m_lifecycle_gate_open=false;
         m_health_gate_open=false;
         m_entries_enabled=false;
         m_execution_enabled=false;
         m_trading_gate_open=false;
         error_message=lifecycle_runtime_error;
         m_statistics.capital_safety_vetoes++;
         RecordFailure(FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,error_message);
         SetReadiness(FTS_INTEGRATION_ENGINE_TRADE_LIFECYCLE,true,true,
                      m_trade_lifecycle_engine.IsRunning(),false,false,
                      "Trade Lifecycle registration/reconciliation failure after Position Management.",
                      error_message);
         RecordNewBarLatency(new_bar_start);
         RecordTickLatency(start_microseconds);
         FailRuntimeRoute(error_message);
         return(false);
        }

      m_latest_trade_lifecycle_runtime_result=lifecycle_runtime_result;

      // Root-cause fix (Amendment 36/37 follow-up): keep Recovery's expected-positions
      // registry in sync with live trading activity. Previously this registry was only
      // ever populated once at startup, so a position the EA placed live had no
      // "expected" counterpart -- every reconciliation pass would flag it as an
      // inconsistency permanently (retrying only re-compared against the same frozen
      // set), cascading into a permanent Lifecycle/Recovery gate closure and halting
      // all further trading after the first fill. Best-effort: a failure here must not
      // block the primary trade-lifecycle flow (mirrors the visualization-sync pattern
      // immediately below).
      if(lifecycle_runtime_result.lifecycle_registered &&
         position_runtime_result.position_registered &&
         position_runtime_result.managed_position.valid)
        {
         SFTSRecoveryExpectedPosition expected_position;
         expected_position.Reset();

         const datetime recovery_registration_time=
            FTSIntegrationSafeCurrentTime();

         expected_position.expected_id=
            position_runtime_result.managed_position.managed_position_id;
         expected_position.managed_position_id=
            position_runtime_result.managed_position.managed_position_id;
         expected_position.lifecycle_id=
            lifecycle_runtime_result.lifecycle_id;
         expected_position.execution_record_id=
            position_runtime_result.execution_record_id;
         expected_position.position_ticket=
            position_runtime_result.managed_position.position_ticket;
         expected_position.symbol=
            position_runtime_result.managed_position.symbol;
         expected_position.direction=
            position_runtime_result.managed_position.direction;
         expected_position.source=
            FTS_RECOVERY_DATA_TRADE_LIFECYCLE;
         expected_position.initial_volume=
            position_runtime_result.managed_position.initial_volume;
         expected_position.expected_volume=
            position_runtime_result.managed_position.current_volume;
         expected_position.entry_price=
            position_runtime_result.managed_position.initial_entry_price;
         expected_position.stop_loss=
            position_runtime_result.managed_position.initial_stop_loss;
         expected_position.take_profit=
            position_runtime_result.managed_position.current_take_profit;
         expected_position.open_time=
            position_runtime_result.managed_position.broker_open_time;
         expected_position.capture_time=
            recovery_registration_time;
         expected_position.latest_update_time=
            recovery_registration_time;
         expected_position.expected_active=
            true;
         expected_position.broker_confirmation_expected=
            true;
         expected_position.valid=
            true;

         SFTSRecoveryRegistryOperationResult recovery_registration_result;
         recovery_registration_result.Reset();
         string recovery_registration_error="";

         if(!m_recovery_engine.RegisterExpectedPosition(
               expected_position,
               recovery_registration_result,
               recovery_registration_error))
           {
            m_last_error=
               "Recovery expected-position registration failed (non-fatal): "+
               recovery_registration_error;
           }
        }

      string position_visualization_error="";
      if(!SynchronizePositionVisualization(
            "closed-bar execution lifecycle",
            position_visualization_error))
        {
         m_visualization_last_error=
            position_visualization_error;
        }

      m_lifecycle_gate_open=
         m_trade_lifecycle_engine.IsRunning() &&
         m_trade_lifecycle_engine.IsOperational() &&
         !lifecycle_runtime_result.reconciliation_required &&
         !lifecycle_runtime_result.capital_safety_warning &&
         m_trade_lifecycle_runtime_coordinator.IsConfigured();

      SetReadiness(FTS_INTEGRATION_ENGINE_TRADE_LIFECYCLE,true,true,
                   m_trade_lifecycle_engine.IsRunning(),
                   !lifecycle_runtime_result.reconciliation_required &&
                   !lifecycle_runtime_result.capital_safety_warning,
                   m_lifecycle_gate_open,
                   lifecycle_runtime_result.message,
                   m_lifecycle_gate_open ? "" :
                   "Trade Lifecycle is blocked by reconciliation or capital-safety state.");

      if(lifecycle_runtime_result.reconciliation_required ||
         lifecycle_runtime_result.capital_safety_warning)
         m_statistics.capital_safety_vetoes++;

      RecalculateTradingGate();

      SFTSPortfolioRuntimeResult portfolio_runtime_result;
      portfolio_runtime_result.Reset();
      string portfolio_runtime_error="";

      if(!m_portfolio_runtime_coordinator.ProcessPositionResult(
            position_runtime_result,
            portfolio_runtime_result,
            portfolio_runtime_error))
        {
         m_latest_portfolio_runtime_result=portfolio_runtime_result;
         m_portfolio_gate_open=false;
         m_health_gate_open=false;
         m_entries_enabled=false;
         m_execution_enabled=false;
         m_trading_gate_open=false;
         error_message=portfolio_runtime_error;
         m_statistics.capital_safety_vetoes++;
         RecordFailure(FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,error_message);
         SetReadiness(FTS_INTEGRATION_ENGINE_PORTFOLIO,true,true,
                      m_portfolio_engine.IsRunning(),false,false,
                      "Portfolio synchronization failure after Position Management.",
                      error_message);
         RecordNewBarLatency(new_bar_start);
         RecordTickLatency(start_microseconds);
         FailRuntimeRoute(error_message);
         return(false);
        }

      m_latest_portfolio_runtime_result=portfolio_runtime_result;
      m_portfolio_gate_open=
         m_portfolio_engine.IsRunning() &&
         m_portfolio_engine.IsOperational() &&
         !portfolio_runtime_result.capital_safety_veto &&
         !m_portfolio_engine.CapitalSafetyVeto() &&
         m_portfolio_runtime_coordinator.IsConfigured();

      SetReadiness(FTS_INTEGRATION_ENGINE_PORTFOLIO,true,true,
                   m_portfolio_engine.IsRunning(),
                   !portfolio_runtime_result.capital_safety_veto,
                   m_portfolio_gate_open,
                   portfolio_runtime_result.message,
                   m_portfolio_gate_open ? "" :
                   "Portfolio is synchronized but trading is blocked by Portfolio safety state.");

      if(portfolio_runtime_result.capital_safety_veto)
         m_statistics.capital_safety_vetoes++;

      SFTSRecoveryRuntimeResult recovery_runtime_result;
      recovery_runtime_result.Reset();
      string recovery_runtime_error="";

      if(!m_recovery_runtime_coordinator.ProcessPortfolioResult(
            portfolio_runtime_result,
            recovery_runtime_result,
            recovery_runtime_error,
            FTS_RECOVERY_TRIGGER_STATE_MISMATCH,
            false))
        {
         m_latest_recovery_runtime_result=recovery_runtime_result;
         m_recovery_gate_open=false;
         m_health_gate_open=false;
         m_entries_enabled=false;
         m_execution_enabled=false;
         m_trading_gate_open=false;
         error_message=recovery_runtime_error;
         m_statistics.capital_safety_vetoes++;
         RecordFailure(FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,error_message);
         SetReadiness(FTS_INTEGRATION_ENGINE_RECOVERY,true,true,
                      m_recovery_engine.IsRunning(),false,false,
                      "Recovery reconciliation failed after Portfolio synchronization.",
                      error_message);
         RecordNewBarLatency(new_bar_start);
         RecordTickLatency(start_microseconds);
         FailRuntimeRoute(error_message);
         return(false);
        }

      m_latest_recovery_runtime_result=recovery_runtime_result;
      m_recovery_gate_open=
         m_recovery_engine.IsRunning() &&
         m_recovery_engine.IsOperational() &&
         !recovery_runtime_result.reconciliation_required &&
         !recovery_runtime_result.capital_safety_veto &&
         !m_recovery_engine.ReconciliationRequired() &&
         !m_recovery_engine.CapitalSafetyVeto() &&
         m_recovery_runtime_coordinator.IsConfigured();

      SetReadiness(FTS_INTEGRATION_ENGINE_RECOVERY,true,true,
                   m_recovery_engine.IsRunning(),
                   !recovery_runtime_result.reconciliation_required &&
                   !recovery_runtime_result.capital_safety_veto,
                   m_recovery_gate_open,
                   recovery_runtime_result.message,
                   m_recovery_gate_open ? "" :
                   "Recovery completed but synchronization or capital-safety constraints remain unresolved.");

      if(recovery_runtime_result.reconciliation_required ||
         recovery_runtime_result.capital_safety_veto)
         m_statistics.capital_safety_vetoes++;

      SFTSAnalyticsRuntimeResult analytics_runtime_result;
      analytics_runtime_result.Reset();
      string analytics_runtime_error="";

      if(!m_analytics_runtime_coordinator.ProcessRecoveryResult(
            recovery_runtime_result,
            analytics_runtime_result,
            analytics_runtime_error))
        {
         m_latest_analytics_runtime_result=analytics_runtime_result;
         m_health_gate_open=false;
         m_entries_enabled=false;
         m_execution_enabled=false;
         m_trading_gate_open=false;
         error_message=analytics_runtime_error;
         RecordFailure(FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,error_message);
         SetReadiness(FTS_INTEGRATION_ENGINE_ANALYTICS,
                      false,
                      m_analytics_engine.IsInitialized(),
                      m_analytics_engine.IsRunning(),
                      false,false,
                      "Analytics runtime collection failed after Recovery.",
                      error_message);
         RecordNewBarLatency(new_bar_start);
         RecordTickLatency(start_microseconds);
         FailRuntimeRoute(error_message);
         return(false);
        }

      m_latest_analytics_runtime_result=analytics_runtime_result;
      const bool analytics_operational=
         !m_config.enable_analytics ||
         (m_analytics_engine.IsInitialized() &&
          m_analytics_engine.IsRunning() &&
          m_analytics_engine.IsOperational() &&
          m_analytics_runtime_coordinator.IsConfigured());

      SetReadiness(FTS_INTEGRATION_ENGINE_ANALYTICS,
                   false,
                   !m_config.enable_analytics || m_analytics_engine.IsInitialized(),
                   !m_config.enable_analytics || m_analytics_engine.IsRunning(),
                   analytics_operational,
                   analytics_operational,
                   analytics_runtime_result.message,
                   analytics_operational ? "" :
                   "Analytics Engine or runtime coordinator is not operational.");

      RecalculateTradingGate();

      RecordNewBarLatency(
         new_bar_start);
     }

   string gate_error="";

   if(!SynchronizeRuntimeGates(
         gate_error))
     {
      error_message=
         gate_error;

      CloseRuntimeGates();

      m_statistics.capital_safety_vetoes++;

      RecordFailure(
         FTS_INTEGRATION_RESULT_HEALTH_GATE_CLOSED,
         error_message);

      RecordTickLatency(
         start_microseconds);

      FailRuntimeRoute(error_message);
      return(false);
     }

   m_state=
      FTS_INTEGRATION_STATE_RUNNING;

   m_latest_result=
      FTS_INTEGRATION_RESULT_COMPLETED;

   if(m_runtime_route_active)
     {
      CompleteRuntimeRoute(
         new_bar ? "Closed-bar runtime route completed." :
                   "Tick runtime route completed without a new closed bar.",
         new_bar ? m_latest_market_analysis_cycle.cycle_id : 0);
     }

   RecordTickLatency(
      start_microseconds);

   return(true);
  }
     
//+------------------------------------------------------------------+
//| Load canonical expected positions before startup Recovery.        |
//|                                                                  |
//| Call after Initialize() and before Start() when restoring active  |
//| positions from persistent internal state.                         |
//+------------------------------------------------------------------+
bool LoadExpectedRecoveryState(
   SFTSRecoveryExpectedPosition        &expected_positions[],
   const int                            expected_position_count,
   SFTSRecoveryRegistryOperationResult &operation_result,
   string                              &error_message)
  {
   operation_result.Reset();
   error_message="";

   if(!m_initialized)
     {
      error_message=
         "System Integration Engine is not initialized.";

      return(false);
     }

   if(m_running)
     {
      error_message=
         "Expected Recovery state cannot be replaced while "
         "the Integration Engine is running.";

      return(false);
     }

   if(!m_runtime_event_coordinator.IsInitialized())
     {
      error_message=
         "Runtime Event Coordinator is not initialized.";

      return(false);
     }

   if(!m_runtime_event_coordinator.LoadExpectedRecoveryState(
         expected_positions,
         expected_position_count,
         operation_result,
         error_message))
     {
      CloseRuntimeGates();

      RecordFailure(
         FTS_INTEGRATION_RESULT_RECOVERY_GATE_CLOSED,
         error_message);

      return(false);
     }

   return(true);
  }

   //+------------------------------------------------------------------+
   //| Stop all engines in reverse order.                              |
   //+------------------------------------------------------------------+
   bool Stop(
      SFTSSystemIntegrationOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();
      error_message="";

      const ulong start_microseconds=
         (ulong)GetMicrosecondCount();

      m_statistics.stop_attempts++;

      ulong operation_id=0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_stops++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
            error_message);

         return(false);
        }

      if(!m_initialized)
        {
         error_message=
            "System Integration Engine is not initialized.";

         m_statistics.failed_stops++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_NOT_INITIALIZED,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_NOT_INITIALIZED,
            FTS_INTEGRATION_EVENT_SOURCE_SHUTDOWN,
            false,
            false,
            "System Integration stop rejected.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      m_state=
         FTS_INTEGRATION_STATE_STOPPING;

      CloseRuntimeGates();

      // PGM-26 Phase 01 (finding F-001): final forced persist while every
      // engine is still queryable and trading authority is already closed.
      // A failed stop-persist is loud but non-fatal to shutdown: periodic
      // sampling bounds the loss window at the configured cadence.
      if(m_capital_state_persistence.IsConfigured())
        {
         SFTSRiskAccountState final_account_state;
         final_account_state.Reset();

         string final_state_error="";

         if(m_risk_engine.GetCurrentAccountState(
               final_account_state,final_state_error))
           {
            string capital_stop_error="";

            if(!m_capital_state_persistence.CaptureAndPersist(
                  AccountInfoInteger(ACCOUNT_LOGIN),
                  final_account_state.currency,
                  final_account_state.trading_day_start,
                  final_account_state.daily_start_balance,
                  final_account_state.daily_start_equity,
                  MathMax(final_account_state.peak_balance,
                          AccountInfoDouble(ACCOUNT_BALANCE)),
                  MathMax(final_account_state.peak_equity,
                          AccountInfoDouble(ACCOUNT_EQUITY)),
                  true,
                  capital_stop_error))
              {
               PrintFormat(
                  "[Failure_To_Success] Capital-state stop-persist FAILED | %s",
                  capital_stop_error);
              }
           }
        }

      bool successful=true;

      string visualization_stop_error="";

      if(!StopVisualization(visualization_stop_error))
         successful=false;

      string downstream_error="";
      string execution_error="";
      string risk_error="";
      string scheduling_error="";
      string entry_error="";
      string market_analysis_error="";
      string runtime_error="";

      if(!StopDownstreamSubsystems(downstream_error))
         successful=false;

      if(m_execution_engine.IsRunning() &&
         !m_execution_engine.Stop(execution_error))
         successful=false;

      if(!StopRiskSubsystem(risk_error))
         successful=false;

      if(!StopSchedulingSubsystem(scheduling_error))
         successful=false;

      if(!StopEntrySubsystem(entry_error))
         successful=false;

      if(!StopMarketAnalysisSubsystem(market_analysis_error))
         successful=false;

      if(m_runtime_context.IsRunning() &&
         !m_runtime_context.Stop(runtime_error))
         successful=false;

      AppendComponentError(
         error_message,
         "Visualization stop",
         visualization_stop_error);

      AppendComponentError(
         error_message,
         "Downstream stop",
         downstream_error);

      AppendComponentError(
         error_message,
         "Execution stop",
         execution_error);

      AppendComponentError(
         error_message,
         "Risk stop",
         risk_error);

      AppendComponentError(
         error_message,
         "Scheduling stop",
         scheduling_error);

      AppendComponentError(
         error_message,
         "Entry stop",
         entry_error);

      AppendComponentError(
         error_message,
         "Market Analysis stop",
         market_analysis_error);

      AppendComponentError(
         error_message,
         "Runtime stop",
         runtime_error);

      if(!successful)
        {
         m_state=
            FTS_INTEGRATION_STATE_DEGRADED;

         m_statistics.failed_stops++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_SHUTDOWN,
            false,
            false,
            "System Integration stop completed with failures.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      m_running=false;

      m_latest_stop_time=
         FTSIntegrationSafeCurrentTime();

      m_state=
         FTS_INTEGRATION_STATE_STOPPED;

      SetReadiness(
         FTS_INTEGRATION_ENGINE_EXECUTION,
         true,
         m_execution_engine.IsInitialized(),
         false,
         m_execution_engine.IsInitialized(),
         m_execution_lifecycle_coordinator.IsInitialized(),
         "Execution subsystem stopped.",
         "");

      SetReadiness(
         FTS_INTEGRATION_ENGINE_RUNTIME_CONTEXT,
         true,
         m_runtime_context.IsInitialized(),
         false,
         m_runtime_context.IsValid(),
         m_runtime_context.IsValid(),
         "Runtime Context stopped.",
         "");

      m_latest_result=
         FTS_INTEGRATION_RESULT_COMPLETED;

      m_statistics.successful_stops++;
      m_statistics.latest_stop_time=
         m_latest_stop_time;

      BuildOperationResult(
         operation_id,
         FTS_INTEGRATION_RESULT_COMPLETED,
         FTS_INTEGRATION_EVENT_SOURCE_SHUTDOWN,
         true,
         false,
         "System Integration runtime stopped.",
         "",
         FTSIntegrationElapsedMicroseconds(start_microseconds),
         operation_result);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down all owned engines.                                    |
   //+------------------------------------------------------------------+
   bool Shutdown(
      SFTSSystemIntegrationOperationResult &operation_result,
      string &error_message)
     {
      operation_result.Reset();
      error_message="";

      const ulong start_microseconds=
         (ulong)GetMicrosecondCount();

      m_statistics.shutdown_attempts++;

      ulong operation_id=0;

      if(!ResolveOperationId(
            operation_id,
            error_message))
        {
         m_statistics.failed_shutdowns++;


         m_shutdown_last_error=error_message;
         m_shutdown_in_progress=false;
         m_shutdown_completed=false;
         RecordFailure(
            FTS_INTEGRATION_RESULT_SHUTDOWN_FAILURE,
            error_message);

         return(false);
        }

      m_state=
         FTS_INTEGRATION_STATE_SHUTTING_DOWN;

      CloseRuntimeGates();

      m_shutdown_in_progress=true;
      m_shutdown_completed=false;
      m_shutdown_last_error="";

      if(m_runtime_event_coordinator.IsInitialized())
         m_runtime_event_coordinator.Shutdown();

      bool successful=true;

      string visualization_shutdown_error="";

      if(!ShutdownVisualization(visualization_shutdown_error))
         successful=false;

      string downstream_error="";
      string execution_error="";
      string market_analysis_error="";
      string runtime_error="";

      AppendComponentError(
         error_message,
         "Visualization shutdown",
         visualization_shutdown_error);

      if(m_running)
        {
         string stop_error="";
         SFTSSystemIntegrationOperationResult stop_result;
         stop_result.Reset();

         if(!Stop(stop_result,stop_error))
           {
            successful=false;

            AppendComponentError(
               error_message,
               "Runtime stop",
               stop_error);
           }
        }

      string scheduling_shutdown_error="";

      if(m_scheduler_running)
        {
         if(!StopSchedulingSubsystem(
               scheduling_shutdown_error))
            successful=false;
        }

      if(m_scheduler_initialized ||
         m_scheduler_configured)
        {
         m_confirmation_entry_scheduler.Shutdown();
         ResetSchedulingState();
        }

      AppendComponentError(
         error_message,
         "Scheduling shutdown",
         scheduling_shutdown_error);

      // Reset every downstream runtime coordinator before shutting down
      // the engines they reference. These coordinators retain non-owned
      // engine pointers and configured-state flags across MT5 chart
      // symbol/timeframe restarts unless explicitly cleared.
      m_position_runtime_coordinator.Reset();
      m_trade_lifecycle_runtime_coordinator.Reset();
      m_portfolio_runtime_coordinator.Reset();
      m_recovery_runtime_coordinator.Reset();
      m_analytics_runtime_coordinator.Reset();
      m_latest_position_runtime_result.Reset();

      if(!m_downstream_lifecycle_coordinator.Shutdown(
            downstream_error))
         successful=false;

      AppendComponentError(
         error_message,
         "Downstream shutdown",
         downstream_error);

      if(m_position_runtime_coordinator.IsConfigured() ||
         m_trade_lifecycle_runtime_coordinator.IsConfigured() ||
         m_portfolio_runtime_coordinator.IsConfigured() ||
         m_recovery_runtime_coordinator.IsConfigured() ||
         m_analytics_runtime_coordinator.IsConfigured())
        {
         successful=false;

         AppendComponentError(
            error_message,
            "Downstream runtime coordinator reset",
            "One or more downstream runtime coordinators remained configured after reset.");
        }

      if(m_execution_lifecycle_coordinator.IsInitialized())
         m_execution_lifecycle_coordinator.Shutdown();

      execution_error="";

      if(m_execution_engine.IsRunning())
        {
         if(!m_execution_engine.Stop(execution_error))
           successful=false;
        }

      AppendComponentError(
         error_message,
         "Execution stop",
         execution_error);

      execution_error="";

      if(m_execution_engine.IsInitialized() ||
         m_execution_engine.IsConfigured())
        {
         if(!m_execution_engine.Shutdown(execution_error))
            successful=false;
        }

      AppendComponentError(
         error_message,
         "Execution shutdown",
         execution_error);

      string risk_shutdown_error="";

      if(!RollbackRiskSubsystem(risk_shutdown_error))
         successful=false;

      AppendComponentError(
         error_message,
         "Risk shutdown",
         risk_shutdown_error);

      string entry_shutdown_error="";

      if(!RollbackEntrySubsystem(entry_shutdown_error))
         successful=false;

      AppendComponentError(
         error_message,
         "Entry shutdown",
         entry_shutdown_error);

      market_analysis_error="";

      if(!RollbackMarketAnalysisSubsystem(market_analysis_error))
         successful=false;

      AppendComponentError(
         error_message,
         "Market Analysis shutdown",
         market_analysis_error);

      runtime_error="";

      if(m_runtime_context.IsRunning())
        {
         if(!m_runtime_context.Stop(runtime_error))
            successful=false;
        }

      AppendComponentError(
         error_message,
         "Runtime stop",
         runtime_error);

      runtime_error="";

      // Runtime Context is the final Event Bus client. Shut it down
      // unconditionally so partial initialization and parameter-change
      // restarts release its Event Bus reference deterministically.
      if(!m_runtime_context.Shutdown(runtime_error))
         successful=false;

      AppendComponentError(
         error_message,
         "Runtime shutdown",
         runtime_error);

      // The Event Bus must remain alive until every publisher and
      // subscriber has stopped and released its dependency reference.
      // It is therefore shut down only after Visualization, scheduling,
      // downstream, execution, Risk, Entry, Market Analysis, and Runtime
      // Context teardown have all been attempted.
      m_event_bus.Shutdown();

      if(m_event_bus.IsInitialized())
        {
         successful=false;

         AppendComponentError(
            error_message,
            "Event Bus shutdown",
            "Event Bus remained initialized after Shutdown().");
        }

      if(!successful)
        {
         m_state=
            FTS_INTEGRATION_STATE_FAILED;

         m_statistics.failed_shutdowns++;

         RecordFailure(
            FTS_INTEGRATION_RESULT_SHUTDOWN_FAILURE,
            error_message);

         BuildOperationResult(
            operation_id,
            FTS_INTEGRATION_RESULT_SHUTDOWN_FAILURE,
            FTS_INTEGRATION_EVENT_SOURCE_SHUTDOWN,
            false,
            false,
            "System Integration shutdown completed with failures.",
            error_message,
            FTSIntegrationElapsedMicroseconds(start_microseconds),
            operation_result);

         return(false);
        }

      m_running=false;
      m_initialized=false;

      m_latest_shutdown_time=
         FTSIntegrationSafeCurrentTime();

      m_state=
         FTS_INTEGRATION_STATE_SHUTDOWN;

      m_latest_result=
         FTS_INTEGRATION_RESULT_COMPLETED;

      ArrayFree(m_readiness);

      m_statistics.successful_shutdowns++;

      m_statistics.latest_shutdown_time=
         m_latest_shutdown_time;


      m_shutdown_in_progress=false;
      m_shutdown_completed=true;
      m_shutdown_last_error="";

      ResetObservabilityState();
      BuildOperationResult(
         operation_id,
         FTS_INTEGRATION_RESULT_COMPLETED,
         FTS_INTEGRATION_EVENT_SOURCE_SHUTDOWN,
         true,
         false,
         "System Integration Engine shut down.",
         "",
         FTSIntegrationElapsedMicroseconds(start_microseconds),
         operation_result);

      return(true);
     }

   //+------------------------------------------------------------------+
//| Process one broker transaction through the full state pipeline.   |
//+------------------------------------------------------------------+
bool ProcessTradeTransaction(
   const MqlTradeTransaction &transaction,
   const MqlTradeRequest     &request,
   const MqlTradeResult      &result,
   SFTSPositionTransactionEvent       &position_event,
   SFTSTradeLifecycleIntegratedResult &lifecycle_result,
   SFTSPortfolioRefreshResult         &portfolio_result,
   string                             &error_message)
  {
   position_event.Reset();
   lifecycle_result.Reset();
   portfolio_result.Reset();

   error_message="";

   if(!m_initialized ||
      !m_running)
     {
      error_message=
         "System Integration Engine is not running.";

      RecordFailure(
         FTS_INTEGRATION_RESULT_NOT_RUNNING,
         error_message);

      return(false);
     }

   string route_error="";

   if(!BeginRuntimeRoute(
         FTS_RUNTIME_ROUTE_TRADE_TRANSACTION,
         FTS_INTEGRATION_EVENT_SOURCE_TRADE_TRANSACTION,
         FTSIntegrationSafeCurrentTime(),
         (ulong)transaction.deal,
         (ulong)transaction.order,
         StringFormat(
            "TradeTransaction|deal=%I64u|order=%I64u|position=%I64u",
            transaction.deal,
            transaction.order,
            transaction.position),
         route_error))
     {
      error_message=route_error;
      CloseRuntimeGates();

      RecordFailure(
         FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
         error_message);

      return(false);
     }

   if(!m_runtime_route_active)
      return(true);

   BeginDownstreamAudit(
      true,
      false,
      false,
      (ulong)transaction.deal,
      (ulong)transaction.order,
      (ulong)transaction.position);



   if(!m_runtime_event_coordinator.ProcessTradeTransaction(
         transaction,
         request,
         result,
         position_event,
         lifecycle_result,
         portfolio_result,
         error_message))
     {
      CloseRuntimeGates();

      m_statistics.capital_safety_vetoes++;

      RecordFailure(
         FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
         error_message);

      FailRuntimeRoute(error_message);
      return(false);
     }

   m_latest_downstream_audit.position_management_processed=true;
   m_latest_downstream_audit.lifecycle_processed=true;
   m_latest_downstream_audit.portfolio_reconciled=true;

   string transaction_downstream_error="";
   if(!CompleteDownstreamAudit(
         "Broker transaction propagated through Position Management, "
         "Trade Lifecycle, and Portfolio reconciliation.",
         transaction_downstream_error))
     {
      error_message=transaction_downstream_error;
      CloseRuntimeGates();
      RecordFailure(
         FTS_INTEGRATION_RESULT_RUNTIME_FAILURE,
         error_message);
      FailRuntimeRoute(error_message);
      return(false);
     }



   m_statistics.trade_transaction_events++;

   m_statistics.latest_trade_transaction_time=
      FTSIntegrationSafeCurrentTime();

   string gate_error="";

   if(!SynchronizeRuntimeGates(
         gate_error))
     {
      error_message=
         gate_error;

      CloseRuntimeGates();

      RecordFailure(
         FTS_INTEGRATION_RESULT_HEALTH_GATE_CLOSED,
         error_message);

      FailRuntimeRoute(error_message);
      return(false);
     }

   string visualization_transaction_error="";

   if(!HasLiveExposureForVisualizationSymbol())
     {
      if(!CleanupTerminalTradePlan(
            "broker transaction left no open position or pending order",
            visualization_transaction_error))
        {
         m_visualization_last_error=
            visualization_transaction_error;
        }
     }

   string visualization_dashboard_error="";

   if(m_visualization_running)
     {
      if(!RefreshVisualizationDashboard(
            visualization_dashboard_error))
        {
         m_visualization_last_error=
            visualization_dashboard_error;
        }
     }

   m_state=
      FTS_INTEGRATION_STATE_RUNNING;

   m_latest_result=
      FTS_INTEGRATION_RESULT_COMPLETED;

   CompleteRuntimeRoute("Trade-transaction route completed.");

   return(true);
  }

//+------------------------------------------------------------------+
//| Backward-compatible execution-only transaction facade.            |
//+------------------------------------------------------------------+
bool ProcessExecutionTradeTransaction(
   const MqlTradeTransaction &transaction,
   const MqlTradeRequest     &request,
   const MqlTradeResult      &result,
   string                    &error_message)
  {
   SFTSPositionTransactionEvent position_event;
   position_event.Reset();

   SFTSTradeLifecycleIntegratedResult lifecycle_result;
   lifecycle_result.Reset();

   SFTSPortfolioRefreshResult portfolio_result;
   portfolio_result.Reset();

   return(
      ProcessTradeTransaction(
         transaction,
         request,
         result,
         position_event,
         lifecycle_result,
         portfolio_result,
         error_message));
  }

   //+------------------------------------------------------------------+
   //| Return one readiness record.                                    |
   //+------------------------------------------------------------------+
   bool GetReadiness(
      const ENUM_FTS_INTEGRATION_ENGINE_SLOT slot,
      SFTSIntegrationEngineReadiness &readiness,
      string &error_message)
     {
      readiness.Reset();
      error_message="";

      const int index=
         ReadinessIndex(slot);

      if(index<0)
        {
         error_message=
            "Requested readiness slot is unavailable.";

         return(false);
        }

      readiness=
         m_readiness[index];

      return(readiness.Validate(error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy readiness registry.                                        |
   //+------------------------------------------------------------------+
   bool CopyReadiness(
      SFTSIntegrationEngineReadiness &readiness[],
      int &copied_count,
      string &error_message)
     {
      ArrayFree(readiness);

      copied_count=0;
      error_message="";

      const int count=
         ArraySize(m_readiness);

      if(count==0)
         return(true);

      if(ArrayResize(readiness,count)!=count)
        {
         error_message=
            "Unable to allocate readiness copy.";

         return(false);
        }

      for(int index=0;
          index<count;
          index++)
         readiness[index]=m_readiness[index];

      copied_count=count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build deterministic fingerprint for health-change detection.   |
   //+------------------------------------------------------------------+
   string BuildHealthLogFingerprint(
      SFTSSystemIntegrationHealth &health)
     {
      return(StringFormat(
         "state=%d health=%d required=%d/%d/%d/%d optional=%d/%d/%d/%d/%d gates=%s%s%s%s%s permissions=%s%s%s alert=%s error=%s",
         (int)health.state,
         (int)health.health,
         health.required_engine_count,
         health.healthy_engine_count,
         health.degraded_engine_count,
         health.unhealthy_engine_count,
         health.optional_engine_count,
         health.optional_healthy_engine_count,
         health.optional_degraded_engine_count,
         health.optional_unhealthy_engine_count,
         health.optional_not_required_engine_count,
         health.recovery_gate_open ? "1" : "0",
         health.portfolio_gate_open ? "1" : "0",
         health.lifecycle_gate_open ? "1" : "0",
         health.health_gate_open ? "1" : "0",
         health.trading_gate_open ? "1" : "0",
         health.entries_enabled ? "1" : "0",
         health.execution_enabled ? "1" : "0",
         health.position_management_enabled ? "1" : "0",
         StringLen(health.first_required_unhealthy_engine)>0 ?
            health.first_required_unhealthy_engine :
         StringLen(health.first_optional_unhealthy_engine)>0 ?
            health.first_optional_unhealthy_engine :
            "NONE",
         health.last_error));
     }

   //+------------------------------------------------------------------+
   //| Emit health diagnostics on change or low-frequency heartbeat.   |
   //+------------------------------------------------------------------+
   void EmitHealthDiagnostics(
      SFTSSystemIntegrationHealth &health,
      const int readiness_count)
     {
      const datetime current_time=FTSIntegrationSafeCurrentTime();
      const string fingerprint=BuildHealthLogFingerprint(health);

      const bool fingerprint_changed=
         !m_health_log_initialized ||
         fingerprint!=m_last_health_log_fingerprint;

      const bool heartbeat_due=
         m_last_health_heartbeat_time<=0 ||
         current_time<=0 ||
         current_time-m_last_health_heartbeat_time>=
            FTS_INTEGRATION_HEALTH_HEARTBEAT_SECONDS;

      if(!fingerprint_changed && !heartbeat_due)
         return;

      PrintFormat(
         "[Failure_To_Success] Engine Health Detail | reason=%s | %s",
         fingerprint_changed ? "STATE_CHANGE" : "HEARTBEAT",
         health.engine_health_summary);

      // Detailed items are emitted only for actual state changes.
      if(fingerprint_changed)
        {
         for(int diagnostic_index=0;
             diagnostic_index<readiness_count;
             diagnostic_index++)
           {
            SFTSIntegrationEngineReadiness diagnostic_readiness=
               m_readiness[diagnostic_index];

            if(diagnostic_readiness.required &&
               diagnostic_readiness.health==
                  FTS_INTEGRATION_HEALTH_HEALTHY)
               continue;

            if(!diagnostic_readiness.required &&
               diagnostic_readiness.health==
                  FTS_INTEGRATION_HEALTH_NOT_REQUIRED)
               continue;

            PrintFormat(
               "[Failure_To_Success] Engine Health Item | %s",
               BuildEngineHealthDiagnostic(diagnostic_readiness));
           }
        }

      m_last_health_log_fingerprint=fingerprint;
      m_last_health_log_time=current_time;
      m_last_health_heartbeat_time=current_time;
      m_health_log_initialized=true;
     }

   //+------------------------------------------------------------------+
   //| Reset diagnostic deduplication state.                           |
   //+------------------------------------------------------------------+
   void ResetHealthDiagnosticState()
     {
      m_last_health_log_fingerprint="";
      m_last_health_log_time=0;
      m_last_health_heartbeat_time=0;
      m_health_log_initialized=false;
     }

   //+------------------------------------------------------------------+
   //| Convert Integration health to diagnostic text.                 |
   //+------------------------------------------------------------------+
   string IntegrationHealthText(
      const ENUM_FTS_INTEGRATION_HEALTH health)
     {
      if(health==FTS_INTEGRATION_HEALTH_HEALTHY)
         return("HEALTHY");

      if(health==FTS_INTEGRATION_HEALTH_DEGRADED)
         return("DEGRADED");

      if(health==FTS_INTEGRATION_HEALTH_UNHEALTHY)
         return("UNHEALTHY");

      if(health==FTS_INTEGRATION_HEALTH_NOT_REQUIRED)
         return("NOT_REQUIRED");

      return("UNKNOWN");
     }

   //+------------------------------------------------------------------+
   //| Build one deterministic engine-health diagnostic line.         |
   //+------------------------------------------------------------------+
   string BuildEngineHealthDiagnostic(
      SFTSIntegrationEngineReadiness &readiness)
     {
      string diagnostic=StringFormat(
         "%s=%s required=%s configured=%s initialized=%s running=%s synchronized=%s operational=%s",
         readiness.engine_name,
         IntegrationHealthText(readiness.health),
         readiness.required ? "true" : "false",
         readiness.configured ? "true" : "false",
         readiness.initialized ? "true" : "false",
         readiness.running ? "true" : "false",
         readiness.synchronized ? "true" : "false",
         readiness.operational ? "true" : "false");

      if(StringLen(readiness.error_message)>0)
        {
         diagnostic+=" error=";
         diagnostic+=readiness.error_message;
        }
      else if(StringLen(readiness.message)>0)
        {
         diagnostic+=" message=";
         diagnostic+=readiness.message;
        }

      return(diagnostic);
     }

   //+------------------------------------------------------------------+
   //| Return aggregate Integration health.                            |
   //+------------------------------------------------------------------+
   bool GetHealth(
      SFTSSystemIntegrationHealth &health,
      string &error_message)
     {
      health.Reset();
      error_message="";

      health.state=m_state;
      health.latest_result=m_latest_result;
      health.evaluation_time=FTSIntegrationSafeCurrentTime();

      health.configuration_time=m_configuration_time;
      health.initialization_time=m_initialization_time;
      health.latest_start_time=m_latest_start_time;
      health.latest_stop_time=m_latest_stop_time;
      health.latest_tick_time=m_statistics.latest_tick_time;
      health.latest_new_bar_time=m_statistics.latest_new_bar_time;
      health.latest_timer_time=m_statistics.latest_timer_time;
      health.latest_trade_transaction_time=
         m_statistics.latest_trade_transaction_time;
      health.latest_recovery_time=m_health.latest_recovery_time;
      health.latest_failure_time=m_latest_failure_time;
      health.latest_shutdown_time=m_latest_shutdown_time;

      health.configured=m_configured;
      health.initialized=m_initialized;
      health.running=m_running;

      health.terminal_connected=
         (bool)TerminalInfoInteger(TERMINAL_CONNECTED);

      health.symbol_synchronized=
         StringLen(m_config.symbol)>0 &&
         SymbolIsSynchronized(m_config.symbol);

      health.terminal_trade_allowed=
         (bool)TerminalInfoInteger(TERMINAL_TRADE_ALLOWED);

      health.mql_trade_allowed=
         (bool)MQLInfoInteger(MQL_TRADE_ALLOWED);

      health.recovery_gate_open=m_recovery_gate_open;
      health.portfolio_gate_open=m_portfolio_gate_open;
      health.lifecycle_gate_open=m_lifecycle_gate_open;
      health.health_gate_open=m_health_gate_open;
      health.trading_gate_open=m_trading_gate_open;

      health.entries_enabled=m_entries_enabled;
      health.execution_enabled=m_execution_enabled;

      health.position_management_enabled=
         m_position_management_enabled;

      health.scheduling_coordinator_operational=
         m_scheduler_configured &&
         m_scheduler_initialized &&
         m_scheduler_running &&
         m_confirmation_entry_scheduler.IsRunning();

      health.confirmation_scheduler_bound=
         m_confirmation_scheduler_bound;

      health.entry_scheduler_bound=
         m_entry_scheduler_bound;

      health.latest_confirmation_permit_state=
         m_latest_confirmation_schedule_permit.valid ?
         m_latest_confirmation_schedule_permit.state :
         FTS_SCHEDULE_PERMIT_NONE;

      health.latest_entry_permit_state=
         m_latest_entry_schedule_permit.valid ?
         m_latest_entry_schedule_permit.state :
         FTS_SCHEDULE_PERMIT_NONE;

      health.latest_scheduled_cycle_id=
         m_latest_scheduled_cycle_id;

      health.ai_runtime_enabled=false;

      health.analytics_enabled=
         m_config.enable_analytics;

      health.optimization_runtime_enabled=false;

      const int readiness_count=
         ArraySize(m_readiness);

      string required_issue_summary="";
      string optional_issue_summary="";

      for(int index=0;
          index<readiness_count;
          index++)
        {
         SFTSIntegrationEngineReadiness readiness=
            m_readiness[index];

         if(readiness.required)
           {
            health.required_engine_count++;

            if(readiness.configured)
               health.configured_engine_count++;

            if(readiness.initialized)
               health.initialized_engine_count++;

            if(readiness.running)
               health.running_engine_count++;

            if(readiness.health==
               FTS_INTEGRATION_HEALTH_HEALTHY)
               health.healthy_engine_count++;
            else if(readiness.health==
               FTS_INTEGRATION_HEALTH_DEGRADED)
              {
               health.degraded_engine_count++;

               if(StringLen(required_issue_summary)==0)
                  required_issue_summary=
                     BuildEngineHealthDiagnostic(readiness);
              }
            else
              {
               health.unhealthy_engine_count++;

               if(StringLen(health.first_required_unhealthy_engine)==0)
                 {
                  health.first_required_unhealthy_engine=
                     readiness.engine_name;

                  health.first_required_unhealthy_error=
                     StringLen(readiness.error_message)>0 ?
                     readiness.error_message :
                     readiness.message;
                 }

               if(StringLen(required_issue_summary)==0)
                  required_issue_summary=
                     BuildEngineHealthDiagnostic(readiness);
              }
           }
         else
           {
            health.optional_engine_count++;

            const bool optional_not_required=
               readiness.health==
                  FTS_INTEGRATION_HEALTH_NOT_REQUIRED ||
               (readiness.health==
                   FTS_INTEGRATION_HEALTH_UNKNOWN &&
                !readiness.configured &&
                !readiness.initialized &&
                !readiness.running);

            if(optional_not_required)
               health.optional_not_required_engine_count++;
            else if(readiness.health==
               FTS_INTEGRATION_HEALTH_HEALTHY)
               health.optional_healthy_engine_count++;
            else if(readiness.health==
               FTS_INTEGRATION_HEALTH_DEGRADED)
              {
               health.optional_degraded_engine_count++;

               if(StringLen(optional_issue_summary)==0)
                  optional_issue_summary=
                     BuildEngineHealthDiagnostic(readiness);
              }
            else
              {
               health.optional_unhealthy_engine_count++;

               if(StringLen(health.first_optional_unhealthy_engine)==0)
                 {
                  health.first_optional_unhealthy_engine=
                     readiness.engine_name;

                  health.first_optional_unhealthy_error=
                     StringLen(readiness.error_message)>0 ?
                     readiness.error_message :
                     readiness.message;
                 }

               if(StringLen(optional_issue_summary)==0)
                  optional_issue_summary=
                     BuildEngineHealthDiagnostic(readiness);
              }
           }
        }

      health.engine_health_summary=StringFormat(
         "required=%d healthy=%d degraded=%d unhealthy=%d | optional=%d healthy=%d degraded=%d unhealthy=%d not_required=%d",
         health.required_engine_count,
         health.healthy_engine_count,
         health.degraded_engine_count,
         health.unhealthy_engine_count,
         health.optional_engine_count,
         health.optional_healthy_engine_count,
         health.optional_degraded_engine_count,
         health.optional_unhealthy_engine_count,
         health.optional_not_required_engine_count);

      if(StringLen(required_issue_summary)>0)
        {
         health.engine_health_summary+=" | required_issue=";
         health.engine_health_summary+=required_issue_summary;
        }

      if(StringLen(optional_issue_summary)>0)
        {
         health.engine_health_summary+=" | optional_issue=";
         health.engine_health_summary+=optional_issue_summary;
        }

      if(health.unhealthy_engine_count>0 ||
         m_state==FTS_INTEGRATION_STATE_FAILED)
         health.health=
            FTS_INTEGRATION_HEALTH_UNHEALTHY;
      else
      if(health.degraded_engine_count>0 ||
         m_state==FTS_INTEGRATION_STATE_DEGRADED ||
         m_state==FTS_INTEGRATION_STATE_RECOVERING)
         health.health=
            FTS_INTEGRATION_HEALTH_DEGRADED;
      else
      if(m_configured)
         health.health=
            FTS_INTEGRATION_HEALTH_HEALTHY;
      else
         health.health=
            FTS_INTEGRATION_HEALTH_UNKNOWN;

      health.operational=
         m_initialized &&
         m_running &&
         m_health_gate_open &&
         m_trading_gate_open;

      health.valid=true;

      health.message=
         m_trading_gate_open ?
            "System Integration Engine is operational." :
         m_running ?
            "System Integration Engine is running with trading gated." :
         m_initialized ?
            "System Integration Engine is initialized." :
         m_configured ?
            "System Integration Engine is configured." :
            "System Integration Engine is not configured.";

      health.last_error=
         m_last_error;

      if(health.unhealthy_engine_count>0 ||
         health.degraded_engine_count>0)
        {
         health.message+=" Required engine issue: ";
         health.message+=
            StringLen(health.first_required_unhealthy_engine)>0 ?
            health.first_required_unhealthy_engine :
            required_issue_summary;
        }
      else if(health.optional_unhealthy_engine_count>0 ||
              health.optional_degraded_engine_count>0)
        {
         health.message+=" Optional engine issue: ";
         health.message+=
            StringLen(health.first_optional_unhealthy_engine)>0 ?
            health.first_optional_unhealthy_engine :
            optional_issue_summary;
        }

      EmitHealthDiagnostics(health,readiness_count);

      if(!health.Validate(error_message))
         return(false);

      m_health=health;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return statistics.                                              |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSSystemIntegrationStatistics &statistics,
      string &error_message)
     {
      statistics.Reset();
      error_message="";

      statistics=
         m_statistics;

      return(statistics.Validate(error_message));
     }
     
   //+------------------------------------------------------------------+
   //| Reset uninitialized Integration Engine.                         |
   //+------------------------------------------------------------------+
   bool ResetFoundation(
      string &error_message)
     {
      error_message="";

      if(m_initialized ||
         m_running)
        {
         error_message=
            "Initialized or running Integration Engine cannot reset.";

         return(false);
        }
        
        if(m_runtime_event_coordinator.IsInitialized())
  {
   error_message=
      "Runtime Event Coordinator must be shut down before reset.";

   return(false);
  }

      string coordinator_error="";

      if(!m_downstream_lifecycle_coordinator.Reset(
            coordinator_error))
        {
         error_message=
            coordinator_error;

         return(false);
        }

      m_config.Reset();
      m_health.Reset();
      ResetHealthDiagnosticState();
      m_statistics.Reset();
      m_effective_policy.Reset();

      ArrayFree(m_readiness);

      m_state=
         FTS_INTEGRATION_STATE_CREATED;

      m_latest_result=
         FTS_INTEGRATION_RESULT_NONE;

      m_next_operation_id=1;

      m_configuration_time=0;
      m_initialization_time=0;
      m_latest_start_time=0;
      m_latest_stop_time=0;
      m_latest_failure_time=0;
      m_latest_shutdown_time=0;

      m_configured=false;
      m_initialized=false;
      m_running=false;

      CloseRuntimeGates();

      m_position_management_enabled=false;
      m_last_error="";

      return(true);
     }

   ENUM_FTS_INTEGRATION_STATE State()
     {
      return(m_state);
     }

   ENUM_FTS_INTEGRATION_RESULT LatestResult()
     {
      return(m_latest_result);
     }

   //+------------------------------------------------------------------+
   //| Refresh runtime dashboard.                                     |
   //+------------------------------------------------------------------+
   bool RefreshVisualizationDashboard(
      string &error_message)
     {
      error_message="";

      if(!m_visualization_running ||
         !m_visualization_engine.AttemptRecovery())
        {
         error_message="Visualization Engine is not operational.";
         m_visualization_operational=false;
         m_visualization_last_error=error_message;
         return(false);
        }

      SFTSVisualizationRuntimeStatus status;
      status.Reset();

      if(!BuildVisualizationRuntimeStatus(status,error_message))
        {
         m_visualization_last_error=error_message;
         return(false);
        }

      SFTSVisualizationDashboardResult result;
      result.Reset();

      if(!RenderCommittedVisualizationDashboard(
            status,
            result,
            error_message))
        {
         m_latest_visualization_dashboard_result=result;
         m_visualization_operational=false;
         m_visualization_last_error=error_message;
         return(false);
        }

      m_latest_visualization_dashboard_result=result;
      m_visualization_operational=
         m_visualization_engine.IsOperational();
      m_visualization_last_error="";

      SFTSIntegrationDiagnosticsSnapshot diagnostics;
      diagnostics.Reset();
      string diagnostics_error="";

      if(!BuildDiagnosticsSnapshot(
            diagnostics,
            diagnostics_error))
        {
         m_visualization_last_error=diagnostics_error;
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Render validated Entry/Risk adapter.                            |
   //+------------------------------------------------------------------+
   bool RenderVisualizationTradePlan(
      SFTSVisualizationTradePlan &plan,
      SFTSVisualizationTradePlanResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_visualization_running ||
         !m_visualization_engine.AttemptRecovery())
        {
         error_message="Visualization Engine is not operational.";
         return(false);
        }

      if(!RenderCommittedVisualizationTradePlan(
            plan,
            result,
            error_message))
        {
         m_latest_visualization_trade_plan_result=result;
         m_visualization_last_error=error_message;
         return(false);
        }

      m_latest_visualization_trade_plan_result=result;
      m_visualization_operational=
         m_visualization_engine.IsOperational();
      m_visualization_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Render validated Market Analysis adapter.                      |
   //+------------------------------------------------------------------+
   bool RenderVisualizationMarketAnalysis(
      SFTSVisualizationMarketAnalysis &analysis,
      SFTSVisualizationMarketAnalysisResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_visualization_running ||
         !m_visualization_engine.AttemptRecovery())
        {
         error_message="Visualization Engine is not operational.";
         return(false);
        }

      if(!RenderCommittedVisualizationMarketAnalysis(
            analysis,
            result,
            error_message))
        {
         m_latest_visualization_market_analysis_result=result;
         m_visualization_last_error=error_message;
         return(false);
        }

      m_latest_visualization_market_analysis_result=result;
      m_visualization_operational=
         m_visualization_engine.IsOperational();
      m_visualization_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Route chart events to Visualization.                            |
   //+------------------------------------------------------------------+
   bool ProcessChartEvent(
      const int id,
      const long &lparam,
      const double &dparam,
      const string &sparam,
      string &error_message)
     {
      error_message="";

      if(!m_visualization_initialized)
        {
         error_message="Visualization Engine is not initialized.";
         return(false);
        }

      if(!m_visualization_engine.ProcessChartEvent(
            id,
            lparam,
            dparam,
            sparam,
            error_message))
        {
         m_visualization_last_error=error_message;
         return(false);
        }

      if(id==CHARTEVENT_CHART_CHANGE &&
         m_visualization_running)
         return(RefreshVisualizationDashboard(error_message));

      return(true);
     }

   bool VisualizationOperational()
     {
      return(
         m_visualization_operational &&
         m_visualization_engine.IsOperational());
     }

   string VisualizationLastError()
     {
      return(m_visualization_last_error);
     }

   SFTSVisualizationDashboardResult LatestVisualizationDashboardResult()
     {
      return(m_latest_visualization_dashboard_result);
     }

   SFTSVisualizationTradePlanResult LatestVisualizationTradePlanResult()
     {
      return(m_latest_visualization_trade_plan_result);
     }

   SFTSVisualizationMarketAnalysisResult LatestVisualizationMarketAnalysisResult()
     {
      return(m_latest_visualization_market_analysis_result);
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
      return(m_running);
     }

   //+------------------------------------------------------------------+
   //| Verify that shared infrastructure can be safely reinitialized.  |
   //| This is a read-only root lifecycle contract; it grants no       |
   //| trading or event-publication authority.                         |
   //+------------------------------------------------------------------+
   bool SharedInfrastructureReleased()
     {
      return(
         !m_runtime_context.IsInitialized() &&
         !m_runtime_context.IsRunning() &&
         !m_event_bus.IsInitialized());
     }

   bool RecoveryGateOpen()
     {
      return(m_recovery_gate_open);
     }

   bool PortfolioGateOpen()
     {
      return(m_portfolio_gate_open);
     }

   bool LifecycleGateOpen()
     {
      return(m_lifecycle_gate_open);
     }

   bool HealthGateOpen()
     {
      return(m_health_gate_open);
     }

   bool TradingGateOpen()
     {
      return(m_trading_gate_open);
     }

   bool EntriesEnabled()
     {
      return(m_entries_enabled);
     }

   bool RiskGateOpen()
     {
      return(m_risk_gate_open);
     }

   SFTSRiskRuntimeResult LatestRiskRuntimeResult()
     {
      return(m_latest_risk_runtime_result);
     }

   bool ExecutionGateOpen()
     {
      return(m_execution_gate_open);
     }

   SFTSExecutionRuntimeResult LatestExecutionRuntimeResult()
     {
      return(m_latest_execution_runtime_result);
     }

   SFTSPositionManagementRuntimeResult LatestPositionManagementRuntimeResult()
     {
      return(m_latest_position_runtime_result);
     }

   SFTSPortfolioRuntimeResult LatestPortfolioRuntimeResult()
     {
      return(m_latest_portfolio_runtime_result);
     }


   SFTSRecoveryRuntimeResult LatestRecoveryRuntimeResult()
     {
      return(m_latest_recovery_runtime_result);
     }

   bool ExecutionEnabled()
     {
      return(m_execution_enabled);
     }

   bool PositionManagementEnabled()
     {
      return(m_position_management_enabled);
     }

   bool AIRuntimeEnabled()
     {
      return(false);
     }

   string LastError()
     {
      return(m_last_error);
     }

   string Version()
     {
      return(
         StringFormat(
            "%d.%d.%d",
            FTS_INTEGRATION_VERSION_MAJOR,
            FTS_INTEGRATION_VERSION_MINOR,
            FTS_INTEGRATION_VERSION_PATCH));
     }

   //+------------------------------------------------------------------+
   //| Retrieve effective policy snapshot.                             |
   //+------------------------------------------------------------------+
   bool GetEffectivePolicy(
      SFTSEffectivePolicySnapshot &snapshot,
      string                      &error_message)
     {
      snapshot.Reset();
      error_message="";

      if(!m_effective_policy.valid)
        {
         error_message=
            "Effective policy snapshot is not available.";
         return(false);
        }

      snapshot=m_effective_policy;
      return(true);
     }
  };
#endif
