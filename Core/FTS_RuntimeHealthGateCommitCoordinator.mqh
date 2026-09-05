//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_RuntimeHealthGateCommitCoordinator.mqh              |
//+------------------------------------------------------------------+
#ifndef FTS_RUNTIME_HEALTH_GATE_COMMIT_COORDINATOR_MQH
#define FTS_RUNTIME_HEALTH_GATE_COMMIT_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_RecoveryGateCommitCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_PortfolioGateCommitCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_LifecycleGateCommitCoordinator.mqh>

#define FTS_RUNTIME_HEALTH_GATE_VERSION_MAJOR                    1
#define FTS_RUNTIME_HEALTH_GATE_VERSION_MINOR                    0
#define FTS_RUNTIME_HEALTH_GATE_VERSION_PATCH                    0

#define FTS_RUNTIME_HEALTH_GATE_SCHEMA_VERSION               26039
#define FTS_RUNTIME_HEALTH_GATE_MAX_TEXT_LENGTH                256

//+------------------------------------------------------------------+
//| Runtime Health Gate state.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_RUNTIME_HEALTH_GATE_STATE
  {
   FTS_RUNTIME_HEALTH_GATE_STATE_CREATED = 0,
   FTS_RUNTIME_HEALTH_GATE_STATE_CONFIGURED,
   FTS_RUNTIME_HEALTH_GATE_STATE_CYCLE_ACTIVE,
   FTS_RUNTIME_HEALTH_GATE_STATE_COMMITTED,
   FTS_RUNTIME_HEALTH_GATE_STATE_INVALIDATED,
   FTS_RUNTIME_HEALTH_GATE_STATE_REJECTED,
   FTS_RUNTIME_HEALTH_GATE_STATE_FAILED
  };

//+------------------------------------------------------------------+
//| Runtime Health Gate issue.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE
  {
   FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE = 0,

   FTS_RUNTIME_HEALTH_GATE_ISSUE_NOT_CONFIGURED,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_POLICY,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_STATE,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_CYCLE,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_STALE_CYCLE,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_DUPLICATE_COMMIT,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_CYCLE_INVALIDATED,

   FTS_RUNTIME_HEALTH_GATE_ISSUE_RECOVERY_NOT_COMMITTED,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_PORTFOLIO_NOT_COMMITTED,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_LIFECYCLE_NOT_COMMITTED,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_UPSTREAM_GATE_CLOSED,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_PORTFOLIO_CYCLE_MISMATCH,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_LIFECYCLE_CYCLE_MISMATCH,

   FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_SNAPSHOT,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_STALE_SNAPSHOT,

   FTS_RUNTIME_HEALTH_GATE_ISSUE_TERMINAL_DISCONNECTED,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_TERMINAL_TRADE_DISABLED,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_MQL_TRADE_DISABLED,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_ACCOUNT_TRADE_DISABLED,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_SYMBOL_TRADE_DISABLED,

   FTS_RUNTIME_HEALTH_GATE_ISSUE_MARKET_DATA_UNSYNCHRONIZED,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_MARKET_DATA_STALE,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_TICK,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_SPREAD,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_CLOSED_BAR_UNAVAILABLE,

   FTS_RUNTIME_HEALTH_GATE_ISSUE_MODULE_INITIALIZATION,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_MODULE_HEALTH,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_MODULE_COUNT_MISMATCH,

   FTS_RUNTIME_HEALTH_GATE_ISSUE_TICK_ROUTING,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_TIMER_ROUTING,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_TRANSACTION_ROUTING,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_EVENT_ROUTING_FAILURE,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_REENTRANCY,

   FTS_RUNTIME_HEALTH_GATE_ISSUE_HEARTBEAT_STALE,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_RUNTIME_NOT_READY,

   FTS_RUNTIME_HEALTH_GATE_ISSUE_PERSISTENCE_UNAVAILABLE,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_PERSISTENCE_READ_FAILURE,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_PERSISTENCE_WRITE_FAILURE,

   FTS_RUNTIME_HEALTH_GATE_ISSUE_BROKER_CONSTRAINTS_UNAVAILABLE,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_VOLUME_CONSTRAINTS,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_STOP_CONSTRAINTS,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_FILLING_MODE_UNAVAILABLE,

   FTS_RUNTIME_HEALTH_GATE_ISSUE_FATAL_ERROR,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_UNRESOLVED_SAFETY_ERROR,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_COMMIT_TIME_INVALID,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_EXPLICIT_INVALIDATION,
   FTS_RUNTIME_HEALTH_GATE_ISSUE_INTERNAL_FAILURE
  };

//+------------------------------------------------------------------+
//| State text.                                                      |
//+------------------------------------------------------------------+
string FTSRuntimeHealthGateStateToString(
   const ENUM_FTS_RUNTIME_HEALTH_GATE_STATE state)
  {
   switch(state)
     {
      case FTS_RUNTIME_HEALTH_GATE_STATE_CREATED:
         return("CREATED");

      case FTS_RUNTIME_HEALTH_GATE_STATE_CONFIGURED:
         return("CONFIGURED");

      case FTS_RUNTIME_HEALTH_GATE_STATE_CYCLE_ACTIVE:
         return("CYCLE_ACTIVE");

      case FTS_RUNTIME_HEALTH_GATE_STATE_COMMITTED:
         return("COMMITTED");

      case FTS_RUNTIME_HEALTH_GATE_STATE_INVALIDATED:
         return("INVALIDATED");

      case FTS_RUNTIME_HEALTH_GATE_STATE_REJECTED:
         return("REJECTED");

      case FTS_RUNTIME_HEALTH_GATE_STATE_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Issue text.                                                      |
//+------------------------------------------------------------------+
string FTSRuntimeHealthGateIssueToString(
   const ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE:
         return("NONE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_NOT_CONFIGURED:
         return("NOT_CONFIGURED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_POLICY:
         return("INVALID_POLICY");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_STATE:
         return("INVALID_STATE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_CYCLE:
         return("INVALID_CYCLE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_STALE_CYCLE:
         return("STALE_CYCLE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_DUPLICATE_COMMIT:
         return("DUPLICATE_COMMIT");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_CYCLE_INVALIDATED:
         return("CYCLE_INVALIDATED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_RECOVERY_NOT_COMMITTED:
         return("RECOVERY_NOT_COMMITTED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_PORTFOLIO_NOT_COMMITTED:
         return("PORTFOLIO_NOT_COMMITTED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_LIFECYCLE_NOT_COMMITTED:
         return("LIFECYCLE_NOT_COMMITTED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_UPSTREAM_GATE_CLOSED:
         return("UPSTREAM_GATE_CLOSED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH:
         return("RECOVERY_CYCLE_MISMATCH");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_PORTFOLIO_CYCLE_MISMATCH:
         return("PORTFOLIO_CYCLE_MISMATCH");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_LIFECYCLE_CYCLE_MISMATCH:
         return("LIFECYCLE_CYCLE_MISMATCH");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_SNAPSHOT:
         return("INVALID_SNAPSHOT");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_STALE_SNAPSHOT:
         return("STALE_SNAPSHOT");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_TERMINAL_DISCONNECTED:
         return("TERMINAL_DISCONNECTED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_TERMINAL_TRADE_DISABLED:
         return("TERMINAL_TRADE_DISABLED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_MQL_TRADE_DISABLED:
         return("MQL_TRADE_DISABLED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_ACCOUNT_TRADE_DISABLED:
         return("ACCOUNT_TRADE_DISABLED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_SYMBOL_TRADE_DISABLED:
         return("SYMBOL_TRADE_DISABLED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_MARKET_DATA_UNSYNCHRONIZED:
         return("MARKET_DATA_UNSYNCHRONIZED");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_MARKET_DATA_STALE:
         return("MARKET_DATA_STALE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_TICK:
         return("INVALID_TICK");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_SPREAD:
         return("INVALID_SPREAD");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_CLOSED_BAR_UNAVAILABLE:
         return("CLOSED_BAR_UNAVAILABLE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_MODULE_INITIALIZATION:
         return("MODULE_INITIALIZATION");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_MODULE_HEALTH:
         return("MODULE_HEALTH");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_MODULE_COUNT_MISMATCH:
         return("MODULE_COUNT_MISMATCH");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_TICK_ROUTING:
         return("TICK_ROUTING");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_TIMER_ROUTING:
         return("TIMER_ROUTING");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_TRANSACTION_ROUTING:
         return("TRANSACTION_ROUTING");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_EVENT_ROUTING_FAILURE:
         return("EVENT_ROUTING_FAILURE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_REENTRANCY:
         return("REENTRANCY");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_HEARTBEAT_STALE:
         return("HEARTBEAT_STALE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_RUNTIME_NOT_READY:
         return("RUNTIME_NOT_READY");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_PERSISTENCE_UNAVAILABLE:
         return("PERSISTENCE_UNAVAILABLE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_PERSISTENCE_READ_FAILURE:
         return("PERSISTENCE_READ_FAILURE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_PERSISTENCE_WRITE_FAILURE:
         return("PERSISTENCE_WRITE_FAILURE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_BROKER_CONSTRAINTS_UNAVAILABLE:
         return("BROKER_CONSTRAINTS_UNAVAILABLE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_VOLUME_CONSTRAINTS:
         return("INVALID_VOLUME_CONSTRAINTS");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_STOP_CONSTRAINTS:
         return("INVALID_STOP_CONSTRAINTS");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_FILLING_MODE_UNAVAILABLE:
         return("FILLING_MODE_UNAVAILABLE");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_FATAL_ERROR:
         return("FATAL_ERROR");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_UNRESOLVED_SAFETY_ERROR:
         return("UNRESOLVED_SAFETY_ERROR");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_COMMIT_TIME_INVALID:
         return("COMMIT_TIME_INVALID");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_EXPLICIT_INVALIDATION:
         return("EXPLICIT_INVALIDATION");

      case FTS_RUNTIME_HEALTH_GATE_ISSUE_INTERNAL_FAILURE:
         return("INTERNAL_FAILURE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Bounded text.                                                    |
//+------------------------------------------------------------------+
string FTSRuntimeHealthTrimText(
   const string value,
   const int maximum_length)
  {
   if(maximum_length<=0)
      return("");

   if(StringLen(value)<=maximum_length)
      return(value);

   return(StringSubstr(value,0,maximum_length));
  }

//+------------------------------------------------------------------+
//| Runtime Health snapshot supplied by Integration adapters.        |
//+------------------------------------------------------------------+
struct SFTSRuntimeHealthSnapshot
  {
   ulong health_cycle_id;
   ulong lifecycle_cycle_id;
   ulong portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong snapshot_id;

   datetime snapshot_time;
   datetime latest_tick_time;
   datetime latest_closed_bar_time;
   datetime runtime_heartbeat_time;
   datetime latest_timer_route_time;
   datetime latest_transaction_route_time;

   double bid;
   double ask;
   double spread_points;

   double volume_minimum;
   double volume_maximum;
   double volume_step;

   int stops_level_points;
   int freeze_level_points;

   int required_module_count;
   int initialized_module_count;
   int healthy_module_count;

   int event_routing_failure_count;
   int unresolved_safety_error_count;
   int fatal_error_count;
   int active_reentrancy_count;

   bool terminal_connected;
   bool terminal_trade_allowed;
   bool mql_trade_allowed;
   bool account_trade_allowed;
   bool symbol_trade_allowed;

   bool market_data_synchronized;
   bool tick_valid;
   bool closed_bar_available;

   bool runtime_initialized;
   bool runtime_ready;
   bool tick_router_operational;
   bool timer_router_operational;
   bool transaction_router_operational;

   bool persistence_available;
   bool persistence_readable;
   bool persistence_writable;

   bool broker_constraints_available;
   bool volume_constraints_valid;
   bool stop_constraints_valid;
   bool filling_mode_available;

   bool snapshot_complete;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      health_cycle_id=0;
      lifecycle_cycle_id=0;
      portfolio_cycle_id=0;
      recovery_cycle_id=0;
      snapshot_id=0;

      snapshot_time=0;
      latest_tick_time=0;
      latest_closed_bar_time=0;
      runtime_heartbeat_time=0;
      latest_timer_route_time=0;
      latest_transaction_route_time=0;

      bid=0.0;
      ask=0.0;
      spread_points=0.0;

      volume_minimum=0.0;
      volume_maximum=0.0;
      volume_step=0.0;

      stops_level_points=0;
      freeze_level_points=0;

      required_module_count=0;
      initialized_module_count=0;
      healthy_module_count=0;

      event_routing_failure_count=0;
      unresolved_safety_error_count=0;
      fatal_error_count=0;
      active_reentrancy_count=0;

      terminal_connected=false;
      terminal_trade_allowed=false;
      mql_trade_allowed=false;
      account_trade_allowed=false;
      symbol_trade_allowed=false;

      market_data_synchronized=false;
      tick_valid=false;
      closed_bar_available=false;

      runtime_initialized=false;
      runtime_ready=false;
      tick_router_operational=false;
      timer_router_operational=false;
      transaction_router_operational=false;

      persistence_available=false;
      persistence_readable=false;
      persistence_writable=false;

      broker_constraints_available=false;
      volume_constraints_valid=false;
      stop_constraints_valid=false;
      filling_mode_available=false;

      snapshot_complete=false;
      valid=false;

      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Runtime Health snapshot is not marked valid.";

         return(false);
        }

      if(health_cycle_id==0 ||
         lifecycle_cycle_id==0 ||
         portfolio_cycle_id==0 ||
         recovery_cycle_id==0 ||
         snapshot_id==0 ||
         snapshot_time<=0)
        {
         validation_error=
            "Runtime Health snapshot has invalid identity.";

         return(false);
        }

      if(!MathIsValidNumber(bid) ||
         !MathIsValidNumber(ask) ||
         !MathIsValidNumber(spread_points) ||
         !MathIsValidNumber(volume_minimum) ||
         !MathIsValidNumber(volume_maximum) ||
         !MathIsValidNumber(volume_step))
        {
         validation_error=
            "Runtime Health snapshot contains invalid numeric values.";

         return(false);
        }

      if(bid<0.0 ||
         ask<0.0 ||
         spread_points<0.0 ||
         volume_minimum<0.0 ||
         volume_maximum<0.0 ||
         volume_step<0.0)
        {
         validation_error=
            "Runtime Health snapshot contains negative numeric values.";

         return(false);
        }

      if(stops_level_points<0 ||
         freeze_level_points<0 ||
         required_module_count<0 ||
         initialized_module_count<0 ||
         healthy_module_count<0 ||
         event_routing_failure_count<0 ||
         unresolved_safety_error_count<0 ||
         fatal_error_count<0 ||
         active_reentrancy_count<0)
        {
         validation_error=
            "Runtime Health snapshot contains negative counters.";

         return(false);
        }

      if(initialized_module_count>required_module_count ||
         healthy_module_count>initialized_module_count)
        {
         validation_error=
            "Runtime module counters are inconsistent.";

         return(false);
        }

      if(StringLen(message)>
            FTS_RUNTIME_HEALTH_GATE_MAX_TEXT_LENGTH ||
         StringLen(error_message)>
            FTS_RUNTIME_HEALTH_GATE_MAX_TEXT_LENGTH)
        {
         validation_error=
            "Runtime Health diagnostic text exceeds supported length.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Runtime Health Gate policy.                                      |
//+------------------------------------------------------------------+
struct SFTSRuntimeHealthGatePolicy
  {
   int maximum_snapshot_age_seconds;
   int maximum_tick_age_seconds;
   int maximum_heartbeat_age_seconds;
   int maximum_timer_route_age_seconds;

   double maximum_spread_points;

   bool require_recovery_gate;
   bool require_portfolio_gate;
   bool require_lifecycle_gate;

   bool require_exact_recovery_cycle;
   bool require_exact_portfolio_cycle;
   bool require_exact_lifecycle_cycle;

   bool require_terminal_connection;
   bool require_terminal_trade_permission;
   bool require_mql_trade_permission;
   bool require_account_trade_permission;
   bool require_symbol_trade_permission;

   bool require_synchronized_market_data;
   bool require_valid_tick;
   bool require_closed_bar;

   bool require_all_modules_initialized;
   bool require_all_modules_healthy;

   bool require_tick_router;
   bool require_timer_router;
   bool require_transaction_router;
   bool reject_event_routing_failures;
   bool reject_reentrancy;

   bool require_runtime_initialized;
   bool require_runtime_ready;
   bool require_current_heartbeat;

   bool require_persistence_available;
   bool require_persistence_readable;
   bool require_persistence_writable;

   bool require_broker_constraints;
   bool require_valid_volume_constraints;
   bool require_valid_stop_constraints;
   bool require_filling_mode;

   bool reject_fatal_errors;
   bool reject_unresolved_safety_errors;

   bool reject_duplicate_commit;
   bool close_downstream_on_new_cycle;
   bool close_downstream_on_invalidation;

   bool valid;

   void Reset()
     {
      maximum_snapshot_age_seconds=30;
      maximum_tick_age_seconds=30;
      maximum_heartbeat_age_seconds=30;
      maximum_timer_route_age_seconds=120;

      maximum_spread_points=100.0;

      require_recovery_gate=true;
      require_portfolio_gate=true;
      require_lifecycle_gate=true;

      require_exact_recovery_cycle=true;
      require_exact_portfolio_cycle=true;
      require_exact_lifecycle_cycle=true;

      require_terminal_connection=true;
      require_terminal_trade_permission=true;
      require_mql_trade_permission=true;
      require_account_trade_permission=true;
      require_symbol_trade_permission=true;

      require_synchronized_market_data=true;
      require_valid_tick=true;
      require_closed_bar=true;

      require_all_modules_initialized=true;
      require_all_modules_healthy=true;

      require_tick_router=true;
      require_timer_router=true;
      require_transaction_router=true;
      reject_event_routing_failures=true;
      reject_reentrancy=true;

      require_runtime_initialized=true;
      require_runtime_ready=true;
      require_current_heartbeat=true;

      require_persistence_available=true;
      require_persistence_readable=true;
      require_persistence_writable=true;

      require_broker_constraints=true;
      require_valid_volume_constraints=true;
      require_valid_stop_constraints=true;
      require_filling_mode=true;

      reject_fatal_errors=true;
      reject_unresolved_safety_errors=true;

      reject_duplicate_commit=true;
      close_downstream_on_new_cycle=true;
      close_downstream_on_invalidation=true;

      valid=false;
     }

   void SetDefaults()
     {
      Reset();
      valid=true;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Runtime Health Gate policy is not marked valid.";

         return(false);
        }

      if(maximum_snapshot_age_seconds<=0 ||
         maximum_snapshot_age_seconds>3600 ||
         maximum_tick_age_seconds<=0 ||
         maximum_tick_age_seconds>3600 ||
         maximum_heartbeat_age_seconds<=0 ||
         maximum_heartbeat_age_seconds>3600 ||
         maximum_timer_route_age_seconds<=0 ||
         maximum_timer_route_age_seconds>86400)
        {
         validation_error=
            "Runtime Health freshness policy is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(maximum_spread_points) ||
         maximum_spread_points<=0.0)
        {
         validation_error=
            "Runtime Health maximum spread is invalid.";

         return(false);
        }

      if(!require_recovery_gate ||
         !require_portfolio_gate ||
         !require_lifecycle_gate ||
         !require_exact_recovery_cycle ||
         !require_exact_portfolio_cycle ||
         !require_exact_lifecycle_cycle ||
         !require_terminal_connection ||
         !require_terminal_trade_permission ||
         !require_mql_trade_permission ||
         !require_account_trade_permission ||
         !require_symbol_trade_permission ||
         !require_synchronized_market_data ||
         !require_valid_tick ||
         !require_closed_bar ||
         !require_all_modules_initialized ||
         !require_all_modules_healthy ||
         !require_tick_router ||
         !require_timer_router ||
         !require_transaction_router ||
         !reject_event_routing_failures ||
         !reject_reentrancy ||
         !require_runtime_initialized ||
         !require_runtime_ready ||
         !require_current_heartbeat ||
         !require_persistence_available ||
         !require_persistence_readable ||
         !require_persistence_writable ||
         !require_broker_constraints ||
         !require_valid_volume_constraints ||
         !require_valid_stop_constraints ||
         !require_filling_mode ||
         !reject_fatal_errors ||
         !reject_unresolved_safety_errors ||
         !reject_duplicate_commit ||
         !close_downstream_on_new_cycle ||
         !close_downstream_on_invalidation)
        {
         validation_error=
            "Runtime Health policy weakens mandatory fail-closed controls.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Runtime Health Gate snapshot.                                    |
//+------------------------------------------------------------------+
struct SFTSRuntimeHealthGateSnapshot
  {
   ulong active_health_cycle_id;
   ulong committed_health_cycle_id;
   ulong lifecycle_cycle_id;
   ulong portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong health_snapshot_id;

   ENUM_FTS_RUNTIME_HEALTH_GATE_STATE state;
   ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE last_issue;

   datetime cycle_start_time;
   datetime health_snapshot_time;
   datetime commit_time;
   datetime invalidation_time;
   datetime snapshot_time;

   bool recovery_gate_open;
   bool portfolio_gate_open;
   bool lifecycle_gate_open;
   bool health_gate_open;
   bool trading_evaluation_eligible;

   bool trading_gate_open;
   bool entry_gate_open;
   bool risk_gate_open;
   bool execution_gate_open;

   bool cycle_active;
   bool completion_committed;
   bool invalidated;
   bool gate_closure_required;
   bool valid;

   string last_message;
   string last_error;

   void Reset()
     {
      active_health_cycle_id=0;
      committed_health_cycle_id=0;
      lifecycle_cycle_id=0;
      portfolio_cycle_id=0;
      recovery_cycle_id=0;
      health_snapshot_id=0;

      state=FTS_RUNTIME_HEALTH_GATE_STATE_CREATED;
      last_issue=FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE;

      cycle_start_time=0;
      health_snapshot_time=0;
      commit_time=0;
      invalidation_time=0;
      snapshot_time=0;

      recovery_gate_open=false;
      portfolio_gate_open=false;
      lifecycle_gate_open=false;
      health_gate_open=false;
      trading_evaluation_eligible=false;

      trading_gate_open=false;
      entry_gate_open=false;
      risk_gate_open=false;
      execution_gate_open=false;

      cycle_active=false;
      completion_committed=false;
      invalidated=false;
      gate_closure_required=true;
      valid=false;

      last_message="";
      last_error="";
     }

   bool HealthGateOpen() const
     {
      return(
         valid &&
         recovery_gate_open &&
         portfolio_gate_open &&
         lifecycle_gate_open &&
         health_gate_open &&
         completion_committed &&
         !invalidated &&
         state==FTS_RUNTIME_HEALTH_GATE_STATE_COMMITTED);
     }

   bool TradingEvaluationEligible() const
     {
      return(
         HealthGateOpen() &&
         trading_evaluation_eligible);
     }

   bool IsCommitted() const
     {
      return(
         HealthGateOpen() &&
         active_health_cycle_id>0 &&
         committed_health_cycle_id==
            active_health_cycle_id);
     }

   bool RequiresGateClosure() const
     {
      if(!valid)
         return(true);

      return(gate_closure_required);
     }

   bool TradingAuthorityDisabled() const
     {
      return(
         !trading_gate_open &&
         !entry_gate_open &&
         !risk_gate_open &&
         !execution_gate_open);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Runtime Health Gate snapshot is not marked valid.";

         return(false);
        }

      if(snapshot_time<=0)
        {
         validation_error=
            "Runtime Health Gate snapshot time is invalid.";

         return(false);
        }

      if(completion_committed)
        {
         if(state!=FTS_RUNTIME_HEALTH_GATE_STATE_COMMITTED ||
            active_health_cycle_id==0 ||
            committed_health_cycle_id!=active_health_cycle_id ||
            lifecycle_cycle_id==0 ||
            portfolio_cycle_id==0 ||
            recovery_cycle_id==0 ||
            health_snapshot_id==0 ||
            health_snapshot_time<=0 ||
            commit_time<=0 ||
            !recovery_gate_open ||
            !portfolio_gate_open ||
            !lifecycle_gate_open ||
            !health_gate_open ||
            !trading_evaluation_eligible ||
            invalidated ||
            gate_closure_required)
           {
            validation_error=
               "Committed Runtime Health Gate snapshot is inconsistent.";

            return(false);
           }
        }
      else
        {
         if(health_gate_open ||
            trading_evaluation_eligible)
           {
            validation_error=
               "Uncommitted Runtime Health snapshot contains authority.";

            return(false);
           }
        }

      if(!TradingAuthorityDisabled())
        {
         validation_error=
            "Runtime Health commit improperly opened trading authority.";

         return(false);
        }

      if(invalidated &&
         state!=FTS_RUNTIME_HEALTH_GATE_STATE_INVALIDATED)
        {
         validation_error=
            "Invalidated Runtime Health snapshot has inconsistent state.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Runtime Health Gate commit result.                               |
//+------------------------------------------------------------------+
struct SFTSRuntimeHealthGateCommitResult
  {
   int schema_version;

   ulong operation_id;
   ulong health_cycle_id;
   ulong lifecycle_cycle_id;
   ulong portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong health_snapshot_id;

   ENUM_FTS_RUNTIME_HEALTH_GATE_STATE state;
   ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE issue;

   datetime operation_time;

   bool accepted;
   bool committed;
   bool health_gate_open;
   bool trading_evaluation_eligible;
   bool trading_authority_enabled;
   bool gate_closure_required;
   bool valid;

   string message;
   string error_message;

   SFTSRuntimeHealthGateSnapshot gate_snapshot;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=
         FTS_RUNTIME_HEALTH_GATE_SCHEMA_VERSION;

      operation_id=0;
      health_cycle_id=0;
      lifecycle_cycle_id=0;
      portfolio_cycle_id=0;
      recovery_cycle_id=0;
      health_snapshot_id=0;

      state=FTS_RUNTIME_HEALTH_GATE_STATE_CREATED;
      issue=FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE;

      operation_time=0;

      accepted=false;
      committed=false;
      health_gate_open=false;
      trading_evaluation_eligible=false;
      trading_authority_enabled=false;
      gate_closure_required=true;
      valid=false;

      message="";
      error_message="";

      gate_snapshot.Reset();
      operation_result.Reset();
     }

   bool IsCommitted() const
     {
      return(
         valid &&
         accepted &&
         committed &&
         health_gate_open &&
         trading_evaluation_eligible &&
         !trading_authority_enabled &&
         !gate_closure_required &&
         state==FTS_RUNTIME_HEALTH_GATE_STATE_COMMITTED &&
         issue==FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE);
     }

   bool RequiresGateClosure() const
     {
      if(!valid)
         return(true);

      return(gate_closure_required);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Runtime Health Gate result is not marked valid.";

         return(false);
        }

      if(schema_version!=
         FTS_RUNTIME_HEALTH_GATE_SCHEMA_VERSION)
        {
         validation_error=
            "Runtime Health Gate result schema is unsupported.";

         return(false);
        }

      if(operation_id==0 ||
         health_cycle_id==0 ||
         lifecycle_cycle_id==0 ||
         portfolio_cycle_id==0 ||
         recovery_cycle_id==0 ||
         operation_time<=0)
        {
         validation_error=
            "Runtime Health Gate result has invalid identity.";

         return(false);
        }

      if(committed)
        {
         if(!accepted ||
            health_snapshot_id==0 ||
            state!=FTS_RUNTIME_HEALTH_GATE_STATE_COMMITTED ||
            issue!=FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE ||
            !health_gate_open ||
            !trading_evaluation_eligible ||
            trading_authority_enabled ||
            gate_closure_required)
           {
            validation_error=
               "Committed Runtime Health Gate result is inconsistent.";

            return(false);
           }
        }
      else
        {
         if(health_gate_open ||
            trading_evaluation_eligible ||
            trading_authority_enabled)
           {
            validation_error=
               "Rejected Runtime Health result contains authority.";

            return(false);
           }
        }

      string snapshot_error="";

      if(!gate_snapshot.Validate(snapshot_error))
        {
         validation_error=
            "Runtime Health Gate snapshot is invalid: "+
            snapshot_error;

         return(false);
        }

      string operation_error="";

      if(!operation_result.Validate(operation_error))
        {
         validation_error=
            "Runtime Health operation result is invalid: "+
            operation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Runtime Health Gate coordinator.                                 |
//+------------------------------------------------------------------+
class CFTSRuntimeHealthGateCommitCoordinator
  {
private:
   SFTSRuntimeHealthGatePolicy m_policy;
   SFTSRuntimeHealthGateSnapshot m_snapshot;

   ulong m_next_operation_id;
   bool m_configured;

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

   void CloseHealthAndDownstream()
     {
      m_snapshot.health_gate_open=false;
      m_snapshot.trading_evaluation_eligible=false;

      m_snapshot.trading_gate_open=false;
      m_snapshot.entry_gate_open=false;
      m_snapshot.risk_gate_open=false;
      m_snapshot.execution_gate_open=false;

      m_snapshot.gate_closure_required=true;
     }

   void CopySnapshot(
      const datetime snapshot_time,
      SFTSRuntimeHealthGateSnapshot &destination)
     {
      m_snapshot.snapshot_time=snapshot_time;
      m_snapshot.valid=true;
      destination=m_snapshot;
     }

   bool BuildOperation(
      const ulong operation_id,
      const ulong health_cycle_id,
      const datetime operation_time,
      const bool success,
      const ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE issue,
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
               operation_id,
               health_cycle_id,
               0,
               health_cycle_id,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               operation_time,
               0,
               message,
               operation_result,
               operation_error))
           {
            error_message=operation_error;
            return(false);
           }

         return(true);
        }

      if(!FTSBuildSafetyRejectionResult(
            operation_id,
            health_cycle_id,
            0,
            health_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,
            0,
            (int)issue,
            "runtime_health_gate",
            message,
            operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

      return(true);
     }

   bool BuildResult(
      const ulong health_cycle_id,
      const ulong lifecycle_cycle_id,
      const ulong portfolio_cycle_id,
      const ulong recovery_cycle_id,
      const ulong health_snapshot_id,
      const datetime operation_time,
      const ENUM_FTS_RUNTIME_HEALTH_GATE_STATE state,
      const ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE issue,
      const bool accepted,
      const bool committed,
      const string message,
      const string detailed_error,
      SFTSRuntimeHealthGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      result.operation_id=NextOperationId();
      result.health_cycle_id=health_cycle_id;
      result.lifecycle_cycle_id=lifecycle_cycle_id;
      result.portfolio_cycle_id=portfolio_cycle_id;
      result.recovery_cycle_id=recovery_cycle_id;
      result.health_snapshot_id=health_snapshot_id;

      result.state=state;
      result.issue=issue;
      result.operation_time=operation_time;

      result.accepted=accepted;
      result.committed=committed;

      result.health_gate_open=
         committed && m_snapshot.health_gate_open;

      result.trading_evaluation_eligible=
         committed &&
         m_snapshot.trading_evaluation_eligible;

      result.trading_authority_enabled=false;
      result.gate_closure_required=!committed;

      result.message=
         FTSRuntimeHealthTrimText(
            message,
            FTS_RUNTIME_HEALTH_GATE_MAX_TEXT_LENGTH);

      result.error_message=
         FTSRuntimeHealthTrimText(
            detailed_error,
            FTS_RUNTIME_HEALTH_GATE_MAX_TEXT_LENGTH);

      CopySnapshot(operation_time,result.gate_snapshot);

      if(!BuildOperation(
            result.operation_id,
            health_cycle_id,
            operation_time,
            committed,
            issue,
            result.message,
            result.operation_result,
            error_message))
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

   bool Reject(
      const ulong health_cycle_id,
      const ulong lifecycle_cycle_id,
      const ulong portfolio_cycle_id,
      const ulong recovery_cycle_id,
      const datetime operation_time,
      const ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE issue,
      const string message,
      SFTSRuntimeHealthGateCommitResult &result,
      string &error_message)
     {
      CloseHealthAndDownstream();

      m_snapshot.state=
         FTS_RUNTIME_HEALTH_GATE_STATE_REJECTED;

      m_snapshot.last_issue=issue;
      m_snapshot.completion_committed=false;
      m_snapshot.committed_health_cycle_id=0;
      m_snapshot.commit_time=0;

      m_snapshot.last_message=
         FTSRuntimeHealthTrimText(
            message,
            FTS_RUNTIME_HEALTH_GATE_MAX_TEXT_LENGTH);

      m_snapshot.last_error=
         FTSRuntimeHealthGateIssueToString(issue);

      return(
         BuildResult(
            health_cycle_id,
            lifecycle_cycle_id,
            portfolio_cycle_id,
            recovery_cycle_id,
            0,
            operation_time,
            FTS_RUNTIME_HEALTH_GATE_STATE_REJECTED,
            issue,
            false,
            false,
            message,
            m_snapshot.last_error,
            result,
            error_message));
     }

   bool ValidateUpstream(
      const SFTSRecoveryGateSnapshot &recovery,
      const SFTSPortfolioGateSnapshot &portfolio,
      const SFTSLifecycleGateSnapshot &lifecycle,
      ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE &issue,
      string &message)
     {
      issue=FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE;
      message="";

      if(!recovery.IsCommitted())
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_RECOVERY_NOT_COMMITTED;

         message="Recovery Gate is not committed.";
         return(false);
        }

      if(!portfolio.IsCommitted())
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_PORTFOLIO_NOT_COMMITTED;

         message="Portfolio Gate is not committed.";
         return(false);
        }

      if(!lifecycle.IsCommitted())
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_LIFECYCLE_NOT_COMMITTED;

         message="Lifecycle Gate is not committed.";
         return(false);
        }

      if(!recovery.RecoveryGateOpen() ||
         !portfolio.PortfolioGateOpen() ||
         !lifecycle.LifecycleGateOpen())
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_UPSTREAM_GATE_CLOSED;

         message="One or more upstream runtime gates are closed.";
         return(false);
        }

      if(portfolio.recovery_cycle_id!=
         recovery.committed_recovery_cycle_id)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH;

         message=
            "Portfolio and Recovery cycle provenance do not match.";

         return(false);
        }

      if(lifecycle.recovery_cycle_id!=
         recovery.committed_recovery_cycle_id)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH;

         message=
            "Lifecycle and Recovery cycle provenance do not match.";

         return(false);
        }

      if(lifecycle.portfolio_cycle_id!=
         portfolio.committed_portfolio_cycle_id)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_PORTFOLIO_CYCLE_MISMATCH;

         message=
            "Lifecycle and Portfolio cycle provenance do not match.";

         return(false);
        }

      return(true);
     }

   bool ValidateHealth(
      const SFTSRuntimeHealthSnapshot &health,
      const SFTSRecoveryGateSnapshot &recovery,
      const SFTSPortfolioGateSnapshot &portfolio,
      const SFTSLifecycleGateSnapshot &lifecycle,
      const datetime commit_time,
      ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE &issue,
      string &message)
     {
      issue=FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE;
      message="";

      string snapshot_error="";

      if(!health.Validate(snapshot_error))
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_SNAPSHOT;

         message=
            "Runtime Health snapshot is invalid: "+
            snapshot_error;

         return(false);
        }

      if(!ValidateUpstream(
            recovery,
            portfolio,
            lifecycle,
            issue,
            message))
         return(false);

      if(health.health_cycle_id!=
         m_snapshot.active_health_cycle_id)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_STALE_CYCLE;

         message=
            "Runtime Health snapshot references another health cycle.";

         return(false);
        }

      if(m_policy.require_exact_recovery_cycle &&
         health.recovery_cycle_id!=
            recovery.committed_recovery_cycle_id)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH;

         message=
            "Runtime Health snapshot references another Recovery cycle.";

         return(false);
        }

      if(m_policy.require_exact_portfolio_cycle &&
         health.portfolio_cycle_id!=
            portfolio.committed_portfolio_cycle_id)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_PORTFOLIO_CYCLE_MISMATCH;

         message=
            "Runtime Health snapshot references another Portfolio cycle.";

         return(false);
        }

      if(m_policy.require_exact_lifecycle_cycle &&
         health.lifecycle_cycle_id!=
            lifecycle.committed_lifecycle_cycle_id)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_LIFECYCLE_CYCLE_MISMATCH;

         message=
            "Runtime Health snapshot references another Lifecycle cycle.";

         return(false);
        }

      if(commit_time<health.snapshot_time)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_COMMIT_TIME_INVALID;

         message=
            "Health commit time precedes the health snapshot.";

         return(false);
        }

      if((long)(commit_time-health.snapshot_time)>
         m_policy.maximum_snapshot_age_seconds)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_STALE_SNAPSHOT;

         message="Runtime Health snapshot is stale.";
         return(false);
        }

      if(!health.snapshot_complete)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_SNAPSHOT;

         message="Runtime Health snapshot is incomplete.";
         return(false);
        }

      if(m_policy.require_terminal_connection &&
         !health.terminal_connected)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_TERMINAL_DISCONNECTED;

         message="Terminal connection is unavailable.";
         return(false);
        }

      if(m_policy.require_terminal_trade_permission &&
         !health.terminal_trade_allowed)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_TERMINAL_TRADE_DISABLED;

         message="Terminal AutoTrading permission is disabled.";
         return(false);
        }

      if(m_policy.require_mql_trade_permission &&
         !health.mql_trade_allowed)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_MQL_TRADE_DISABLED;

         message="MQL program trading permission is disabled.";
         return(false);
        }

      if(m_policy.require_account_trade_permission &&
         !health.account_trade_allowed)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_ACCOUNT_TRADE_DISABLED;

         message="Account trading permission is unavailable.";
         return(false);
        }

      if(m_policy.require_symbol_trade_permission &&
         !health.symbol_trade_allowed)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_SYMBOL_TRADE_DISABLED;

         message="Symbol trading is unavailable.";
         return(false);
        }

      if(m_policy.require_synchronized_market_data &&
         !health.market_data_synchronized)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_MARKET_DATA_UNSYNCHRONIZED;

         message="Market data is not synchronized.";
         return(false);
        }

      if(m_policy.require_valid_tick)
        {
         if(!health.tick_valid ||
            health.latest_tick_time<=0 ||
            health.bid<=0.0 ||
            health.ask<=0.0 ||
            health.ask<health.bid)
           {
            issue=
               FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_TICK;

            message="Current market tick is invalid.";
            return(false);
           }

         if((long)(commit_time-health.latest_tick_time)>
            m_policy.maximum_tick_age_seconds)
           {
            issue=
               FTS_RUNTIME_HEALTH_GATE_ISSUE_MARKET_DATA_STALE;

            message="Current market tick is stale.";
            return(false);
           }
        }

      if(health.spread_points<0.0 ||
         health.spread_points>
            m_policy.maximum_spread_points)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_SPREAD;

         message="Current spread exceeds the Health policy.";
         return(false);
        }

      if(m_policy.require_closed_bar &&
         (!health.closed_bar_available ||
          health.latest_closed_bar_time<=0))
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_CLOSED_BAR_UNAVAILABLE;

         message="No valid committed closed bar is available.";
         return(false);
        }

      if(m_policy.require_all_modules_initialized &&
         health.initialized_module_count!=
            health.required_module_count)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_MODULE_INITIALIZATION;

         message="Not all required modules are initialized.";
         return(false);
        }

      if(m_policy.require_all_modules_healthy &&
         health.healthy_module_count!=
            health.required_module_count)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_MODULE_HEALTH;

         message="Not all required modules are operational.";
         return(false);
        }

      if(health.required_module_count<=0)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_MODULE_COUNT_MISMATCH;

         message="Required module count is invalid.";
         return(false);
        }

      if(m_policy.require_runtime_initialized &&
         !health.runtime_initialized)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_RUNTIME_NOT_READY;

         message="Runtime is not initialized.";
         return(false);
        }

      if(m_policy.require_runtime_ready &&
         !health.runtime_ready)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_RUNTIME_NOT_READY;

         message="Runtime is not ready.";
         return(false);
        }

      if(m_policy.require_tick_router &&
         !health.tick_router_operational)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_TICK_ROUTING;

         message="Tick event routing is not operational.";
         return(false);
        }

      if(m_policy.require_timer_router &&
         !health.timer_router_operational)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_TIMER_ROUTING;

         message="Timer event routing is not operational.";
         return(false);
        }

      if(m_policy.require_transaction_router &&
         !health.transaction_router_operational)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_TRANSACTION_ROUTING;

         message="Trade-transaction routing is not operational.";
         return(false);
        }

      if(m_policy.reject_event_routing_failures &&
         health.event_routing_failure_count>0)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_EVENT_ROUTING_FAILURE;

         message="Runtime event-routing failures are unresolved.";
         return(false);
        }

      if(m_policy.reject_reentrancy &&
         health.active_reentrancy_count>0)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_REENTRANCY;

         message="Runtime event processing is re-entrant.";
         return(false);
        }

      if(m_policy.require_current_heartbeat)
        {
         if(health.runtime_heartbeat_time<=0 ||
            (long)(commit_time-health.runtime_heartbeat_time)>
               m_policy.maximum_heartbeat_age_seconds)
           {
            issue=
               FTS_RUNTIME_HEALTH_GATE_ISSUE_HEARTBEAT_STALE;

            message="Runtime heartbeat is stale.";
            return(false);
           }
        }

      if(health.latest_timer_route_time<=0 ||
         (long)(commit_time-health.latest_timer_route_time)>
            m_policy.maximum_timer_route_age_seconds)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_TIMER_ROUTING;

         message="Timer routing heartbeat is stale.";
         return(false);
        }

      if(m_policy.require_persistence_available &&
         !health.persistence_available)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_PERSISTENCE_UNAVAILABLE;

         message="Persistence storage is unavailable.";
         return(false);
        }

      if(m_policy.require_persistence_readable &&
         !health.persistence_readable)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_PERSISTENCE_READ_FAILURE;

         message="Persistence storage is not readable.";
         return(false);
        }

      if(m_policy.require_persistence_writable &&
         !health.persistence_writable)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_PERSISTENCE_WRITE_FAILURE;

         message="Persistence storage is not writable.";
         return(false);
        }

      if(m_policy.require_broker_constraints &&
         !health.broker_constraints_available)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_BROKER_CONSTRAINTS_UNAVAILABLE;

         message="Broker symbol constraints are unavailable.";
         return(false);
        }

      if(m_policy.require_valid_volume_constraints)
        {
         if(!health.volume_constraints_valid ||
            health.volume_minimum<=0.0 ||
            health.volume_maximum<health.volume_minimum ||
            health.volume_step<=0.0)
           {
            issue=
               FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_VOLUME_CONSTRAINTS;

            message="Broker volume constraints are invalid.";
            return(false);
           }
        }

      if(m_policy.require_valid_stop_constraints &&
         !health.stop_constraints_valid)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_STOP_CONSTRAINTS;

         message="Broker stop constraints are invalid.";
         return(false);
        }

      if(m_policy.require_filling_mode &&
         !health.filling_mode_available)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_FILLING_MODE_UNAVAILABLE;

         message="No supported broker filling mode is available.";
         return(false);
        }

      if(m_policy.reject_fatal_errors &&
         health.fatal_error_count>0)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_FATAL_ERROR;

         message="Runtime contains an unresolved fatal error.";
         return(false);
        }

      if(m_policy.reject_unresolved_safety_errors &&
         health.unresolved_safety_error_count>0)
        {
         issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_UNRESOLVED_SAFETY_ERROR;

         message="Runtime contains unresolved safety errors.";
         return(false);
        }

      return(true);
     }

public:
   CFTSRuntimeHealthGateCommitCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_snapshot.Reset();

      m_next_operation_id=1;
      m_configured=false;
     }

   bool Configure(
      const SFTSRuntimeHealthGatePolicy &policy,
      string &error_message)
     {
      error_message="";

      string policy_error="";

      if(!policy.Validate(policy_error))
        {
         m_snapshot.state=
            FTS_RUNTIME_HEALTH_GATE_STATE_FAILED;

         m_snapshot.last_issue=
            FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_POLICY;

         m_snapshot.last_error=
            FTSRuntimeHealthTrimText(
               policy_error,
               FTS_RUNTIME_HEALTH_GATE_MAX_TEXT_LENGTH);

         CloseHealthAndDownstream();

         error_message=policy_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;

      m_snapshot.Reset();

      m_snapshot.state=
         FTS_RUNTIME_HEALTH_GATE_STATE_CONFIGURED;

      m_snapshot.valid=true;

      return(true);
     }

   bool BeginHealthCycle(
      const ulong health_cycle_id,
      const SFTSRecoveryGateSnapshot &recovery,
      const SFTSPortfolioGateSnapshot &portfolio,
      const SFTSLifecycleGateSnapshot &lifecycle,
      const datetime cycle_start_time,
      SFTSRuntimeHealthGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_health_cycle=
         health_cycle_id==0 ? 1 : health_cycle_id;

      const ulong safe_lifecycle_cycle=
         lifecycle.active_lifecycle_cycle_id==0 ?
         1 : lifecycle.active_lifecycle_cycle_id;

      const ulong safe_portfolio_cycle=
         portfolio.active_portfolio_cycle_id==0 ?
         1 : portfolio.active_portfolio_cycle_id;

      const ulong safe_recovery_cycle=
         recovery.active_recovery_cycle_id==0 ?
         1 : recovery.active_recovery_cycle_id;

      const datetime safe_time=
         cycle_start_time<=0 ? TimeLocal() : cycle_start_time;

      if(!m_configured)
        {
         return(
            Reject(
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_RUNTIME_HEALTH_GATE_ISSUE_NOT_CONFIGURED,
               "Runtime Health Gate coordinator is not configured.",
               result,
               error_message));
        }

      if(health_cycle_id==0 || cycle_start_time<=0)
        {
         return(
            Reject(
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_CYCLE,
               "Runtime Health cycle identity is invalid.",
               result,
               error_message));
        }

      ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE upstream_issue=
         FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE;

      string upstream_message="";

      if(!ValidateUpstream(
            recovery,
            portfolio,
            lifecycle,
            upstream_issue,
            upstream_message))
        {
         return(
            Reject(
               health_cycle_id,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               cycle_start_time,
               upstream_issue,
               upstream_message,
               result,
               error_message));
        }

      if(m_policy.close_downstream_on_new_cycle)
         CloseHealthAndDownstream();

      m_snapshot.active_health_cycle_id=health_cycle_id;
      m_snapshot.committed_health_cycle_id=0;

      m_snapshot.lifecycle_cycle_id=
         lifecycle.committed_lifecycle_cycle_id;

      m_snapshot.portfolio_cycle_id=
         portfolio.committed_portfolio_cycle_id;

      m_snapshot.recovery_cycle_id=
         recovery.committed_recovery_cycle_id;

      m_snapshot.health_snapshot_id=0;

      m_snapshot.state=
         FTS_RUNTIME_HEALTH_GATE_STATE_CYCLE_ACTIVE;

      m_snapshot.last_issue=
         FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE;

      m_snapshot.cycle_start_time=cycle_start_time;
      m_snapshot.health_snapshot_time=0;
      m_snapshot.commit_time=0;
      m_snapshot.invalidation_time=0;

      m_snapshot.recovery_gate_open=true;
      m_snapshot.portfolio_gate_open=true;
      m_snapshot.lifecycle_gate_open=true;

      m_snapshot.cycle_active=true;
      m_snapshot.completion_committed=false;
      m_snapshot.invalidated=false;
      m_snapshot.gate_closure_required=true;

      m_snapshot.last_message=
         "Runtime Health cycle started; Health and trading gates are closed.";

      m_snapshot.last_error="";
      m_snapshot.valid=true;

      return(
         BuildResult(
            health_cycle_id,
            m_snapshot.lifecycle_cycle_id,
            m_snapshot.portfolio_cycle_id,
            m_snapshot.recovery_cycle_id,
            0,
            cycle_start_time,
            FTS_RUNTIME_HEALTH_GATE_STATE_CYCLE_ACTIVE,
            FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE,
            true,
            false,
            m_snapshot.last_message,
            "",
            result,
            error_message));
     }

   bool CommitRuntimeHealth(
      const SFTSRuntimeHealthSnapshot &health,
      const SFTSRecoveryGateSnapshot &recovery,
      const SFTSPortfolioGateSnapshot &portfolio,
      const SFTSLifecycleGateSnapshot &lifecycle,
      const datetime commit_time,
      SFTSRuntimeHealthGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_health_cycle=
         health.health_cycle_id==0 ?
         (m_snapshot.active_health_cycle_id==0 ?
          1 : m_snapshot.active_health_cycle_id) :
         health.health_cycle_id;

      const ulong safe_lifecycle_cycle=
         health.lifecycle_cycle_id==0 ?
         (m_snapshot.lifecycle_cycle_id==0 ?
          1 : m_snapshot.lifecycle_cycle_id) :
         health.lifecycle_cycle_id;

      const ulong safe_portfolio_cycle=
         health.portfolio_cycle_id==0 ?
         (m_snapshot.portfolio_cycle_id==0 ?
          1 : m_snapshot.portfolio_cycle_id) :
         health.portfolio_cycle_id;

      const ulong safe_recovery_cycle=
         health.recovery_cycle_id==0 ?
         (m_snapshot.recovery_cycle_id==0 ?
          1 : m_snapshot.recovery_cycle_id) :
         health.recovery_cycle_id;

      const datetime safe_time=
         commit_time<=0 ? TimeLocal() : commit_time;

      if(!m_configured)
        {
         return(
            Reject(
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_RUNTIME_HEALTH_GATE_ISSUE_NOT_CONFIGURED,
               "Runtime Health Gate coordinator is not configured.",
               result,
               error_message));
        }

      if(!m_snapshot.cycle_active ||
         m_snapshot.active_health_cycle_id==0)
        {
         return(
            Reject(
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_RUNTIME_HEALTH_GATE_ISSUE_INVALID_STATE,
               "No active Runtime Health cycle is available.",
               result,
               error_message));
        }

      if(m_snapshot.invalidated)
        {
         return(
            Reject(
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_RUNTIME_HEALTH_GATE_ISSUE_CYCLE_INVALIDATED,
               "The active Runtime Health cycle was invalidated.",
               result,
               error_message));
        }

      if(m_policy.reject_duplicate_commit &&
         m_snapshot.completion_committed)
        {
         return(
            Reject(
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_RUNTIME_HEALTH_GATE_ISSUE_DUPLICATE_COMMIT,
               "Runtime Health was already committed.",
               result,
               error_message));
        }

      if(commit_time<=0)
        {
         return(
            Reject(
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_RUNTIME_HEALTH_GATE_ISSUE_COMMIT_TIME_INVALID,
               "Runtime Health commit time is invalid.",
               result,
               error_message));
        }

      ENUM_FTS_RUNTIME_HEALTH_GATE_ISSUE validation_issue=
         FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE;

      string validation_message="";

      if(!ValidateHealth(
            health,
            recovery,
            portfolio,
            lifecycle,
            commit_time,
            validation_issue,
            validation_message))
        {
         return(
            Reject(
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               commit_time,
               validation_issue,
               validation_message,
               result,
               error_message));
        }

      CloseHealthAndDownstream();

      m_snapshot.recovery_gate_open=true;
      m_snapshot.portfolio_gate_open=true;
      m_snapshot.lifecycle_gate_open=true;
      m_snapshot.health_gate_open=true;
      m_snapshot.trading_evaluation_eligible=true;

      m_snapshot.committed_health_cycle_id=
         health.health_cycle_id;

      m_snapshot.lifecycle_cycle_id=
         health.lifecycle_cycle_id;

      m_snapshot.portfolio_cycle_id=
         health.portfolio_cycle_id;

      m_snapshot.recovery_cycle_id=
         health.recovery_cycle_id;

      m_snapshot.health_snapshot_id=
         health.snapshot_id;

      m_snapshot.state=
         FTS_RUNTIME_HEALTH_GATE_STATE_COMMITTED;

      m_snapshot.last_issue=
         FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE;

      m_snapshot.health_snapshot_time=
         health.snapshot_time;

      m_snapshot.commit_time=commit_time;
      m_snapshot.invalidation_time=0;

      m_snapshot.cycle_active=true;
      m_snapshot.completion_committed=true;
      m_snapshot.invalidated=false;
      m_snapshot.gate_closure_required=false;

      m_snapshot.last_message=
         "Runtime Health validated and Health Gate committed.";

      m_snapshot.last_error="";
      m_snapshot.valid=true;

      return(
         BuildResult(
            health.health_cycle_id,
            health.lifecycle_cycle_id,
            health.portfolio_cycle_id,
            health.recovery_cycle_id,
            health.snapshot_id,
            commit_time,
            FTS_RUNTIME_HEALTH_GATE_STATE_COMMITTED,
            FTS_RUNTIME_HEALTH_GATE_ISSUE_NONE,
            true,
            true,
            m_snapshot.last_message,
            "",
            result,
            error_message));
     }

   bool InvalidateHealthCommit(
      const ulong health_cycle_id,
      const datetime invalidation_time,
      const string reason,
      SFTSRuntimeHealthGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_lifecycle_cycle=
         m_snapshot.lifecycle_cycle_id==0 ?
         1 : m_snapshot.lifecycle_cycle_id;

      const ulong safe_portfolio_cycle=
         m_snapshot.portfolio_cycle_id==0 ?
         1 : m_snapshot.portfolio_cycle_id;

      const ulong safe_recovery_cycle=
         m_snapshot.recovery_cycle_id==0 ?
         1 : m_snapshot.recovery_cycle_id;

      if(!m_configured)
        {
         return(
            Reject(
               health_cycle_id==0 ? 1 : health_cycle_id,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               invalidation_time<=0 ?
                  TimeLocal() : invalidation_time,
               FTS_RUNTIME_HEALTH_GATE_ISSUE_NOT_CONFIGURED,
               "Runtime Health Gate coordinator is not configured.",
               result,
               error_message));
        }

      if(health_cycle_id==0 ||
         health_cycle_id!=m_snapshot.active_health_cycle_id)
        {
         return(
            Reject(
               health_cycle_id==0 ? 1 : health_cycle_id,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               invalidation_time<=0 ?
                  TimeLocal() : invalidation_time,
               FTS_RUNTIME_HEALTH_GATE_ISSUE_STALE_CYCLE,
               "Health invalidation references a non-active cycle.",
               result,
               error_message));
        }

      if(invalidation_time<=0)
        {
         return(
            Reject(
               health_cycle_id,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               TimeLocal(),
               FTS_RUNTIME_HEALTH_GATE_ISSUE_COMMIT_TIME_INVALID,
               "Health invalidation time is invalid.",
               result,
               error_message));
        }

      if(m_policy.close_downstream_on_invalidation)
         CloseHealthAndDownstream();

      m_snapshot.state=
         FTS_RUNTIME_HEALTH_GATE_STATE_INVALIDATED;

      m_snapshot.last_issue=
         FTS_RUNTIME_HEALTH_GATE_ISSUE_EXPLICIT_INVALIDATION;

      m_snapshot.committed_health_cycle_id=0;
      m_snapshot.health_snapshot_id=0;
      m_snapshot.commit_time=0;
      m_snapshot.invalidation_time=invalidation_time;

      m_snapshot.cycle_active=false;
      m_snapshot.completion_committed=false;
      m_snapshot.invalidated=true;
      m_snapshot.gate_closure_required=true;

      m_snapshot.last_message=
         FTSRuntimeHealthTrimText(
            reason,
            FTS_RUNTIME_HEALTH_GATE_MAX_TEXT_LENGTH);

      if(StringLen(m_snapshot.last_message)==0)
         m_snapshot.last_message=
            "Runtime Health authority was explicitly invalidated.";

      m_snapshot.last_error="EXPLICIT_INVALIDATION";
      m_snapshot.valid=true;

      return(
         BuildResult(
            health_cycle_id,
            safe_lifecycle_cycle,
            safe_portfolio_cycle,
            safe_recovery_cycle,
            0,
            invalidation_time,
            FTS_RUNTIME_HEALTH_GATE_STATE_INVALIDATED,
            FTS_RUNTIME_HEALTH_GATE_ISSUE_EXPLICIT_INVALIDATION,
            true,
            false,
            m_snapshot.last_message,
            m_snapshot.last_error,
            result,
            error_message));
     }

   bool Snapshot(
      const datetime snapshot_time,
      SFTSRuntimeHealthGateSnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();
      error_message="";

      if(!m_configured)
        {
         error_message=
            "Runtime Health Gate coordinator is not configured.";

         return(false);
        }

      if(snapshot_time<=0)
        {
         error_message=
            "Runtime Health Gate snapshot time is invalid.";

         return(false);
        }

      CopySnapshot(snapshot_time,snapshot);

      return(snapshot.Validate(error_message));
     }

   bool HealthGateOpen() const
     {
      return(m_snapshot.HealthGateOpen());
     }

   bool TradingEvaluationEligible() const
     {
      return(m_snapshot.TradingEvaluationEligible());
     }

   bool IsCommitted() const
     {
      return(m_snapshot.IsCommitted());
     }

   bool RequiresGateClosure() const
     {
      return(m_snapshot.RequiresGateClosure());
     }

   ulong ActiveHealthCycleId() const
     {
      return(m_snapshot.active_health_cycle_id);
     }

   ulong CommittedHealthCycleId() const
     {
      return(m_snapshot.committed_health_cycle_id);
     }

   ENUM_FTS_RUNTIME_HEALTH_GATE_STATE State() const
     {
      return(m_snapshot.state);
     }
  };

#endif // FTS_RUNTIME_HEALTH_GATE_COMMIT_COORDINATOR_MQH