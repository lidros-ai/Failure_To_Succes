//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_TradingAuthorityGateCommitCoordinator.mqh           |
//+------------------------------------------------------------------+
#ifndef FTS_TRADING_AUTHORITY_GATE_COMMIT_COORDINATOR_MQH
#define FTS_TRADING_AUTHORITY_GATE_COMMIT_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_RecoveryGateCommitCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_PortfolioGateCommitCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_LifecycleGateCommitCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeHealthGateCommitCoordinator.mqh>

//+------------------------------------------------------------------+
//| Version and limits.                                              |
//+------------------------------------------------------------------+
#define FTS_TRADING_AUTHORITY_GATE_VERSION_MAJOR                 1
#define FTS_TRADING_AUTHORITY_GATE_VERSION_MINOR                 0
#define FTS_TRADING_AUTHORITY_GATE_VERSION_PATCH                 0

#define FTS_TRADING_AUTHORITY_GATE_SCHEMA_VERSION            26040
#define FTS_TRADING_AUTHORITY_GATE_MAX_TEXT_LENGTH             256

//+------------------------------------------------------------------+
//| Trading Authority Gate state.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADING_AUTHORITY_GATE_STATE
  {
   FTS_TRADING_AUTHORITY_GATE_STATE_CREATED = 0,
   FTS_TRADING_AUTHORITY_GATE_STATE_CONFIGURED,
   FTS_TRADING_AUTHORITY_GATE_STATE_CYCLE_ACTIVE,
   FTS_TRADING_AUTHORITY_GATE_STATE_COMMITTED,
   FTS_TRADING_AUTHORITY_GATE_STATE_INVALIDATED,
   FTS_TRADING_AUTHORITY_GATE_STATE_REJECTED,
   FTS_TRADING_AUTHORITY_GATE_STATE_FAILED
  };

//+------------------------------------------------------------------+
//| Typed Trading Authority issue.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE
  {
   FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE = 0,

   FTS_TRADING_AUTHORITY_GATE_ISSUE_NOT_CONFIGURED,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_POLICY,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_STATE,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_CYCLE,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_STALE_CYCLE,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_DUPLICATE_COMMIT,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_CYCLE_INVALIDATED,

   FTS_TRADING_AUTHORITY_GATE_ISSUE_RECOVERY_NOT_COMMITTED,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_PORTFOLIO_NOT_COMMITTED,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_LIFECYCLE_NOT_COMMITTED,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_HEALTH_NOT_COMMITTED,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_UPSTREAM_GATE_CLOSED,

   FTS_TRADING_AUTHORITY_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_PORTFOLIO_CYCLE_MISMATCH,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_LIFECYCLE_CYCLE_MISMATCH,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_HEALTH_CYCLE_MISMATCH,

   FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_SNAPSHOT,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_STALE_SNAPSHOT,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_INCOMPLETE_SNAPSHOT,

   FTS_TRADING_AUTHORITY_GATE_ISSUE_EA_DISABLED,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_EMERGENCY_STOP,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_MANUAL_PAUSE,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_SHUTDOWN_ACTIVE,

   FTS_TRADING_AUTHORITY_GATE_ISSUE_SESSION_BLOCKED,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_DAY_BLOCKED,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_NEWS_LOCKOUT,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_ROLLOVER_LOCKOUT,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_COOLDOWN_ACTIVE,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_SPREAD_BLOCKED,

   FTS_TRADING_AUTHORITY_GATE_ISSUE_DAILY_TRADE_LIMIT,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_DAILY_LOSS_LIMIT,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_CONSECUTIVE_LOSS_LIMIT,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_OPEN_POSITION_LIMIT,

   FTS_TRADING_AUTHORITY_GATE_ISSUE_ANALYSIS_UNAVAILABLE,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_CONFIGURATION_INVALID,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_UPSTREAM_REEVALUATION,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_RUNTIME_LOCKED,

   FTS_TRADING_AUTHORITY_GATE_ISSUE_COMMIT_TIME_INVALID,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_EXPLICIT_INVALIDATION,
   FTS_TRADING_AUTHORITY_GATE_ISSUE_INTERNAL_FAILURE
  };

//+------------------------------------------------------------------+
//| State text helper.                                               |
//+------------------------------------------------------------------+
string FTSTradingAuthorityGateStateToString(
   const ENUM_FTS_TRADING_AUTHORITY_GATE_STATE state)
  {
   switch(state)
     {
      case FTS_TRADING_AUTHORITY_GATE_STATE_CREATED:
         return("CREATED");

      case FTS_TRADING_AUTHORITY_GATE_STATE_CONFIGURED:
         return("CONFIGURED");

      case FTS_TRADING_AUTHORITY_GATE_STATE_CYCLE_ACTIVE:
         return("CYCLE_ACTIVE");

      case FTS_TRADING_AUTHORITY_GATE_STATE_COMMITTED:
         return("COMMITTED");

      case FTS_TRADING_AUTHORITY_GATE_STATE_INVALIDATED:
         return("INVALIDATED");

      case FTS_TRADING_AUTHORITY_GATE_STATE_REJECTED:
         return("REJECTED");

      case FTS_TRADING_AUTHORITY_GATE_STATE_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Issue text helper.                                               |
//+------------------------------------------------------------------+
string FTSTradingAuthorityGateIssueToString(
   const ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE:
         return("NONE");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_NOT_CONFIGURED:
         return("NOT_CONFIGURED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_POLICY:
         return("INVALID_POLICY");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_STATE:
         return("INVALID_STATE");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_CYCLE:
         return("INVALID_CYCLE");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_STALE_CYCLE:
         return("STALE_CYCLE");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_DUPLICATE_COMMIT:
         return("DUPLICATE_COMMIT");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_CYCLE_INVALIDATED:
         return("CYCLE_INVALIDATED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_RECOVERY_NOT_COMMITTED:
         return("RECOVERY_NOT_COMMITTED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_PORTFOLIO_NOT_COMMITTED:
         return("PORTFOLIO_NOT_COMMITTED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_LIFECYCLE_NOT_COMMITTED:
         return("LIFECYCLE_NOT_COMMITTED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_HEALTH_NOT_COMMITTED:
         return("HEALTH_NOT_COMMITTED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_UPSTREAM_GATE_CLOSED:
         return("UPSTREAM_GATE_CLOSED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH:
         return("RECOVERY_CYCLE_MISMATCH");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_PORTFOLIO_CYCLE_MISMATCH:
         return("PORTFOLIO_CYCLE_MISMATCH");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_LIFECYCLE_CYCLE_MISMATCH:
         return("LIFECYCLE_CYCLE_MISMATCH");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_HEALTH_CYCLE_MISMATCH:
         return("HEALTH_CYCLE_MISMATCH");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_SNAPSHOT:
         return("INVALID_SNAPSHOT");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_STALE_SNAPSHOT:
         return("STALE_SNAPSHOT");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_INCOMPLETE_SNAPSHOT:
         return("INCOMPLETE_SNAPSHOT");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_EA_DISABLED:
         return("EA_DISABLED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_EMERGENCY_STOP:
         return("EMERGENCY_STOP");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_MANUAL_PAUSE:
         return("MANUAL_PAUSE");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_SHUTDOWN_ACTIVE:
         return("SHUTDOWN_ACTIVE");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_SESSION_BLOCKED:
         return("SESSION_BLOCKED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_DAY_BLOCKED:
         return("DAY_BLOCKED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_NEWS_LOCKOUT:
         return("NEWS_LOCKOUT");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_ROLLOVER_LOCKOUT:
         return("ROLLOVER_LOCKOUT");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_COOLDOWN_ACTIVE:
         return("COOLDOWN_ACTIVE");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_SPREAD_BLOCKED:
         return("SPREAD_BLOCKED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_DAILY_TRADE_LIMIT:
         return("DAILY_TRADE_LIMIT");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_DAILY_LOSS_LIMIT:
         return("DAILY_LOSS_LIMIT");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_CONSECUTIVE_LOSS_LIMIT:
         return("CONSECUTIVE_LOSS_LIMIT");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_OPEN_POSITION_LIMIT:
         return("OPEN_POSITION_LIMIT");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_ANALYSIS_UNAVAILABLE:
         return("ANALYSIS_UNAVAILABLE");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_CONFIGURATION_INVALID:
         return("CONFIGURATION_INVALID");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_UPSTREAM_REEVALUATION:
         return("UPSTREAM_REEVALUATION");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_RUNTIME_LOCKED:
         return("RUNTIME_LOCKED");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_COMMIT_TIME_INVALID:
         return("COMMIT_TIME_INVALID");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_EXPLICIT_INVALIDATION:
         return("EXPLICIT_INVALIDATION");

      case FTS_TRADING_AUTHORITY_GATE_ISSUE_INTERNAL_FAILURE:
         return("INTERNAL_FAILURE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Bounded diagnostic text.                                         |
//+------------------------------------------------------------------+
string FTSTradingAuthorityTrimText(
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
//| Trading-policy snapshot.                                         |
//+------------------------------------------------------------------+
struct SFTSTradingAuthorityPolicySnapshot
  {
   ulong authority_cycle_id;
   ulong health_cycle_id;
   ulong lifecycle_cycle_id;
   ulong portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong snapshot_id;

   datetime snapshot_time;
   datetime last_trade_time;
   datetime cooldown_end_time;

   int trades_today;
   int consecutive_losses;
   int strategy_open_position_count;

   double current_spread_points;
   double daily_realized_loss;
   double daily_total_loss;

   bool ea_enabled;
   bool configuration_valid;
   bool emergency_stop_active;
   bool manual_pause_active;
   bool shutdown_active;

   bool session_allows_entries;
   bool day_allows_entries;
   bool news_lockout_active;
   bool rollover_lockout_active;
   bool cooldown_active;
   bool spread_allows_entries;

   bool daily_trade_limit_available;
   bool daily_loss_limit_available;
   bool consecutive_loss_limit_available;
   bool open_position_capacity_available;

   bool committed_analysis_available;
   bool upstream_reevaluation_active;
   bool runtime_processing_locked;

   bool snapshot_complete;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      authority_cycle_id=0;
      health_cycle_id=0;
      lifecycle_cycle_id=0;
      portfolio_cycle_id=0;
      recovery_cycle_id=0;
      snapshot_id=0;

      snapshot_time=0;
      last_trade_time=0;
      cooldown_end_time=0;

      trades_today=0;
      consecutive_losses=0;
      strategy_open_position_count=0;

      current_spread_points=0.0;
      daily_realized_loss=0.0;
      daily_total_loss=0.0;

      ea_enabled=false;
      configuration_valid=false;
      emergency_stop_active=true;
      manual_pause_active=true;
      shutdown_active=true;

      session_allows_entries=false;
      day_allows_entries=false;
      news_lockout_active=true;
      rollover_lockout_active=true;
      cooldown_active=true;
      spread_allows_entries=false;

      daily_trade_limit_available=false;
      daily_loss_limit_available=false;
      consecutive_loss_limit_available=false;
      open_position_capacity_available=false;

      committed_analysis_available=false;
      upstream_reevaluation_active=true;
      runtime_processing_locked=true;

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
            "Trading Authority policy snapshot is not marked valid.";

         return(false);
        }

      if(authority_cycle_id==0 ||
         health_cycle_id==0 ||
         lifecycle_cycle_id==0 ||
         portfolio_cycle_id==0 ||
         recovery_cycle_id==0 ||
         snapshot_id==0 ||
         snapshot_time<=0)
        {
         validation_error=
            "Trading Authority snapshot has invalid identity.";

         return(false);
        }

      if(trades_today<0 ||
         consecutive_losses<0 ||
         strategy_open_position_count<0)
        {
         validation_error=
            "Trading Authority snapshot contains negative counters.";

         return(false);
        }

      if(!MathIsValidNumber(current_spread_points) ||
         !MathIsValidNumber(daily_realized_loss) ||
         !MathIsValidNumber(daily_total_loss) ||
         current_spread_points<0.0)
        {
         validation_error=
            "Trading Authority snapshot contains invalid numeric values.";

         return(false);
        }

      if(cooldown_active &&
         cooldown_end_time<=snapshot_time)
        {
         validation_error=
            "Active cooldown has an invalid expiration time.";

         return(false);
        }

      if(StringLen(message)>
            FTS_TRADING_AUTHORITY_GATE_MAX_TEXT_LENGTH ||
         StringLen(error_message)>
            FTS_TRADING_AUTHORITY_GATE_MAX_TEXT_LENGTH)
        {
         validation_error=
            "Trading Authority diagnostic text exceeds supported length.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Gate policy.                                                     |
//+------------------------------------------------------------------+
struct SFTSTradingAuthorityGatePolicy
  {
   int maximum_snapshot_age_seconds;

   bool require_recovery_gate;
   bool require_portfolio_gate;
   bool require_lifecycle_gate;
   bool require_health_gate;

   bool require_exact_recovery_cycle;
   bool require_exact_portfolio_cycle;
   bool require_exact_lifecycle_cycle;
   bool require_exact_health_cycle;

   bool require_ea_enabled;
   bool require_valid_configuration;
   bool reject_emergency_stop;
   bool reject_manual_pause;
   bool reject_shutdown;

   bool require_session_permission;
   bool require_day_permission;
   bool reject_news_lockout;
   bool reject_rollover_lockout;
   bool reject_cooldown;
   bool require_spread_permission;

   bool require_daily_trade_capacity;
   bool require_daily_loss_capacity;
   bool require_consecutive_loss_capacity;
   bool require_open_position_capacity;

   bool require_committed_analysis;
   bool reject_upstream_reevaluation;
   bool reject_runtime_processing_lock;

   bool reject_duplicate_commit;
   bool close_downstream_on_new_cycle;
   bool close_downstream_on_invalidation;

   bool valid;

   void Reset()
     {
      maximum_snapshot_age_seconds=30;

      require_recovery_gate=true;
      require_portfolio_gate=true;
      require_lifecycle_gate=true;
      require_health_gate=true;

      require_exact_recovery_cycle=true;
      require_exact_portfolio_cycle=true;
      require_exact_lifecycle_cycle=true;
      require_exact_health_cycle=true;

      require_ea_enabled=true;
      require_valid_configuration=true;
      reject_emergency_stop=true;
      reject_manual_pause=true;
      reject_shutdown=true;

      require_session_permission=true;
      require_day_permission=true;
      reject_news_lockout=true;
      reject_rollover_lockout=true;
      reject_cooldown=true;
      require_spread_permission=true;

      require_daily_trade_capacity=true;
      require_daily_loss_capacity=true;
      require_consecutive_loss_capacity=true;
      require_open_position_capacity=true;

      require_committed_analysis=true;
      reject_upstream_reevaluation=true;
      reject_runtime_processing_lock=true;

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
            "Trading Authority Gate policy is not marked valid.";

         return(false);
        }

      if(maximum_snapshot_age_seconds<=0 ||
         maximum_snapshot_age_seconds>3600)
        {
         validation_error=
            "Trading Authority snapshot maximum age is invalid.";

         return(false);
        }

      if(!require_recovery_gate ||
         !require_portfolio_gate ||
         !require_lifecycle_gate ||
         !require_health_gate ||
         !require_exact_recovery_cycle ||
         !require_exact_portfolio_cycle ||
         !require_exact_lifecycle_cycle ||
         !require_exact_health_cycle ||
         !require_ea_enabled ||
         !require_valid_configuration ||
         !reject_emergency_stop ||
         !reject_manual_pause ||
         !reject_shutdown ||
         !require_session_permission ||
         !require_day_permission ||
         !reject_news_lockout ||
         !reject_rollover_lockout ||
         !reject_cooldown ||
         !require_spread_permission ||
         !require_daily_trade_capacity ||
         !require_daily_loss_capacity ||
         !require_consecutive_loss_capacity ||
         !require_open_position_capacity ||
         !require_committed_analysis ||
         !reject_upstream_reevaluation ||
         !reject_runtime_processing_lock ||
         !reject_duplicate_commit ||
         !close_downstream_on_new_cycle ||
         !close_downstream_on_invalidation)
        {
         validation_error=
            "Trading Authority policy weakens mandatory fail-closed controls.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Committed gate snapshot.                                         |
//+------------------------------------------------------------------+
struct SFTSTradingAuthorityGateSnapshot
  {
   ulong active_authority_cycle_id;
   ulong committed_authority_cycle_id;

   ulong health_cycle_id;
   ulong lifecycle_cycle_id;
   ulong portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong policy_snapshot_id;

   ENUM_FTS_TRADING_AUTHORITY_GATE_STATE state;
   ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE last_issue;

   datetime cycle_start_time;
   datetime policy_snapshot_time;
   datetime commit_time;
   datetime invalidation_time;
   datetime snapshot_time;

   bool recovery_gate_open;
   bool portfolio_gate_open;
   bool lifecycle_gate_open;
   bool health_gate_open;
   bool trading_gate_open;

   bool entry_evaluation_eligible;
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
      active_authority_cycle_id=0;
      committed_authority_cycle_id=0;

      health_cycle_id=0;
      lifecycle_cycle_id=0;
      portfolio_cycle_id=0;
      recovery_cycle_id=0;
      policy_snapshot_id=0;

      state=FTS_TRADING_AUTHORITY_GATE_STATE_CREATED;
      last_issue=FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE;

      cycle_start_time=0;
      policy_snapshot_time=0;
      commit_time=0;
      invalidation_time=0;
      snapshot_time=0;

      recovery_gate_open=false;
      portfolio_gate_open=false;
      lifecycle_gate_open=false;
      health_gate_open=false;
      trading_gate_open=false;

      entry_evaluation_eligible=false;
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

   bool TradingGateOpen() const
     {
      return(
         valid &&
         recovery_gate_open &&
         portfolio_gate_open &&
         lifecycle_gate_open &&
         health_gate_open &&
         trading_gate_open &&
         completion_committed &&
         !invalidated &&
         state==
            FTS_TRADING_AUTHORITY_GATE_STATE_COMMITTED);
     }

   bool EntryEvaluationEligible() const
     {
      return(
         TradingGateOpen() &&
         entry_evaluation_eligible);
     }

   bool IsCommitted() const
     {
      return(
         TradingGateOpen() &&
         active_authority_cycle_id>0 &&
         committed_authority_cycle_id==
            active_authority_cycle_id);
     }

   bool RequiresGateClosure() const
     {
      if(!valid)
         return(true);

      return(gate_closure_required);
     }

   bool DownstreamExecutionAuthorityDisabled() const
     {
      return(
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
            "Trading Authority Gate snapshot is not marked valid.";

         return(false);
        }

      if(snapshot_time<=0)
        {
         validation_error=
            "Trading Authority Gate snapshot time is invalid.";

         return(false);
        }

      if(completion_committed)
        {
         if(state!=
               FTS_TRADING_AUTHORITY_GATE_STATE_COMMITTED ||
            active_authority_cycle_id==0 ||
            committed_authority_cycle_id!=
               active_authority_cycle_id ||
            health_cycle_id==0 ||
            lifecycle_cycle_id==0 ||
            portfolio_cycle_id==0 ||
            recovery_cycle_id==0 ||
            policy_snapshot_id==0 ||
            policy_snapshot_time<=0 ||
            commit_time<=0 ||
            !recovery_gate_open ||
            !portfolio_gate_open ||
            !lifecycle_gate_open ||
            !health_gate_open ||
            !trading_gate_open ||
            !entry_evaluation_eligible ||
            invalidated ||
            gate_closure_required)
           {
            validation_error=
               "Committed Trading Authority snapshot is inconsistent.";

            return(false);
           }
        }
      else
        {
         if(trading_gate_open ||
            entry_evaluation_eligible)
           {
            validation_error=
               "Uncommitted Trading Authority snapshot contains authority.";

            return(false);
           }
        }

      if(!DownstreamExecutionAuthorityDisabled())
        {
         validation_error=
            "Trading Authority commit improperly opens Entry, Risk, or Execution.";

         return(false);
        }

      if(invalidated &&
         state!=
            FTS_TRADING_AUTHORITY_GATE_STATE_INVALIDATED)
        {
         validation_error=
            "Invalidated Trading Authority snapshot has inconsistent state.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Commit result.                                                   |
//+------------------------------------------------------------------+
struct SFTSTradingAuthorityGateCommitResult
  {
   int schema_version;

   ulong operation_id;
   ulong authority_cycle_id;
   ulong health_cycle_id;
   ulong lifecycle_cycle_id;
   ulong portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong policy_snapshot_id;

   ENUM_FTS_TRADING_AUTHORITY_GATE_STATE state;
   ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE issue;

   datetime operation_time;

   bool accepted;
   bool committed;
   bool trading_gate_open;
   bool entry_evaluation_eligible;
   bool entry_authority_enabled;
   bool risk_authority_enabled;
   bool execution_authority_enabled;
   bool gate_closure_required;
   bool valid;

   string message;
   string error_message;

   SFTSTradingAuthorityGateSnapshot gate_snapshot;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=
         FTS_TRADING_AUTHORITY_GATE_SCHEMA_VERSION;

      operation_id=0;
      authority_cycle_id=0;
      health_cycle_id=0;
      lifecycle_cycle_id=0;
      portfolio_cycle_id=0;
      recovery_cycle_id=0;
      policy_snapshot_id=0;

      state=FTS_TRADING_AUTHORITY_GATE_STATE_CREATED;
      issue=FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE;

      operation_time=0;

      accepted=false;
      committed=false;
      trading_gate_open=false;
      entry_evaluation_eligible=false;
      entry_authority_enabled=false;
      risk_authority_enabled=false;
      execution_authority_enabled=false;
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
         trading_gate_open &&
         entry_evaluation_eligible &&
         !entry_authority_enabled &&
         !risk_authority_enabled &&
         !execution_authority_enabled &&
         !gate_closure_required &&
         state==
            FTS_TRADING_AUTHORITY_GATE_STATE_COMMITTED &&
         issue==
            FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE);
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
            "Trading Authority Gate result is not marked valid.";

         return(false);
        }

      if(schema_version!=
         FTS_TRADING_AUTHORITY_GATE_SCHEMA_VERSION)
        {
         validation_error=
            "Trading Authority Gate schema is unsupported.";

         return(false);
        }

      if(operation_id==0 ||
         authority_cycle_id==0 ||
         health_cycle_id==0 ||
         lifecycle_cycle_id==0 ||
         portfolio_cycle_id==0 ||
         recovery_cycle_id==0 ||
         operation_time<=0)
        {
         validation_error=
            "Trading Authority Gate result has invalid identity.";

         return(false);
        }

      if(committed)
        {
         if(!accepted ||
            policy_snapshot_id==0 ||
            state!=
               FTS_TRADING_AUTHORITY_GATE_STATE_COMMITTED ||
            issue!=
               FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE ||
            !trading_gate_open ||
            !entry_evaluation_eligible ||
            entry_authority_enabled ||
            risk_authority_enabled ||
            execution_authority_enabled ||
            gate_closure_required)
           {
            validation_error=
               "Committed Trading Authority result is inconsistent.";

            return(false);
           }
        }
      else
        {
         if(trading_gate_open ||
            entry_evaluation_eligible ||
            entry_authority_enabled ||
            risk_authority_enabled ||
            execution_authority_enabled)
           {
            validation_error=
               "Rejected Trading Authority result contains authority.";

            return(false);
           }
        }

      string snapshot_error="";

      if(!gate_snapshot.Validate(snapshot_error))
        {
         validation_error=
            "Trading Authority snapshot is invalid: "+
            snapshot_error;

         return(false);
        }

      string operation_error="";

      if(!operation_result.Validate(operation_error))
        {
         validation_error=
            "Trading Authority operation result is invalid: "+
            operation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Final Trading Authority Gate coordinator.                        |
//+------------------------------------------------------------------+
class CFTSTradingAuthorityGateCommitCoordinator
  {
private:
   SFTSTradingAuthorityGatePolicy m_policy;
   SFTSTradingAuthorityGateSnapshot m_snapshot;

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

   void CloseTradingAndDownstream()
     {
      m_snapshot.trading_gate_open=false;
      m_snapshot.entry_evaluation_eligible=false;

      m_snapshot.entry_gate_open=false;
      m_snapshot.risk_gate_open=false;
      m_snapshot.execution_gate_open=false;

      m_snapshot.gate_closure_required=true;
     }

   void CopySnapshot(
      const datetime snapshot_time,
      SFTSTradingAuthorityGateSnapshot &destination)
     {
      m_snapshot.snapshot_time=snapshot_time;
      m_snapshot.valid=true;

      destination=m_snapshot;
     }

   bool BuildOperation(
      const ulong operation_id,
      const ulong authority_cycle_id,
      const datetime operation_time,
      const bool success,
      const ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE issue,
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
               authority_cycle_id,
               0,
               authority_cycle_id,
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
            authority_cycle_id,
            0,
            authority_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,
            0,
            (int)issue,
            "trading_authority_gate",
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
      const ulong authority_cycle_id,
      const ulong health_cycle_id,
      const ulong lifecycle_cycle_id,
      const ulong portfolio_cycle_id,
      const ulong recovery_cycle_id,
      const ulong policy_snapshot_id,
      const datetime operation_time,
      const ENUM_FTS_TRADING_AUTHORITY_GATE_STATE state,
      const ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE issue,
      const bool accepted,
      const bool committed,
      const string message,
      const string detailed_error,
      SFTSTradingAuthorityGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      result.operation_id=NextOperationId();

      result.authority_cycle_id=authority_cycle_id;
      result.health_cycle_id=health_cycle_id;
      result.lifecycle_cycle_id=lifecycle_cycle_id;
      result.portfolio_cycle_id=portfolio_cycle_id;
      result.recovery_cycle_id=recovery_cycle_id;
      result.policy_snapshot_id=policy_snapshot_id;

      result.state=state;
      result.issue=issue;
      result.operation_time=operation_time;

      result.accepted=accepted;
      result.committed=committed;

      result.trading_gate_open=
         committed && m_snapshot.trading_gate_open;

      result.entry_evaluation_eligible=
         committed &&
         m_snapshot.entry_evaluation_eligible;

      result.entry_authority_enabled=false;
      result.risk_authority_enabled=false;
      result.execution_authority_enabled=false;
      result.gate_closure_required=!committed;

      result.message=
         FTSTradingAuthorityTrimText(
            message,
            FTS_TRADING_AUTHORITY_GATE_MAX_TEXT_LENGTH);

      result.error_message=
         FTSTradingAuthorityTrimText(
            detailed_error,
            FTS_TRADING_AUTHORITY_GATE_MAX_TEXT_LENGTH);

      CopySnapshot(operation_time,result.gate_snapshot);

      if(!BuildOperation(
            result.operation_id,
            authority_cycle_id,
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
      const ulong authority_cycle_id,
      const ulong health_cycle_id,
      const ulong lifecycle_cycle_id,
      const ulong portfolio_cycle_id,
      const ulong recovery_cycle_id,
      const datetime operation_time,
      const ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE issue,
      const string message,
      SFTSTradingAuthorityGateCommitResult &result,
      string &error_message)
     {
      CloseTradingAndDownstream();

      m_snapshot.state=
         FTS_TRADING_AUTHORITY_GATE_STATE_REJECTED;

      m_snapshot.last_issue=issue;
      m_snapshot.completion_committed=false;
      m_snapshot.committed_authority_cycle_id=0;
      m_snapshot.policy_snapshot_id=0;
      m_snapshot.commit_time=0;

      m_snapshot.last_message=
         FTSTradingAuthorityTrimText(
            message,
            FTS_TRADING_AUTHORITY_GATE_MAX_TEXT_LENGTH);

      m_snapshot.last_error=
         FTSTradingAuthorityGateIssueToString(issue);

      return(
         BuildResult(
            authority_cycle_id,
            health_cycle_id,
            lifecycle_cycle_id,
            portfolio_cycle_id,
            recovery_cycle_id,
            0,
            operation_time,
            FTS_TRADING_AUTHORITY_GATE_STATE_REJECTED,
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
      const SFTSRuntimeHealthGateSnapshot &health,
      ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE &issue,
      string &message)
     {
      issue=FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE;
      message="";

      if(!recovery.IsCommitted())
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_RECOVERY_NOT_COMMITTED;

         message="Recovery Gate is not committed.";
         return(false);
        }

      if(!portfolio.IsCommitted())
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_PORTFOLIO_NOT_COMMITTED;

         message="Portfolio Gate is not committed.";
         return(false);
        }

      if(!lifecycle.IsCommitted())
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_LIFECYCLE_NOT_COMMITTED;

         message="Lifecycle Gate is not committed.";
         return(false);
        }

      if(!health.IsCommitted())
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_HEALTH_NOT_COMMITTED;

         message="Runtime Health Gate is not committed.";
         return(false);
        }

      if(!recovery.RecoveryGateOpen() ||
         !portfolio.PortfolioGateOpen() ||
         !lifecycle.LifecycleGateOpen() ||
         !health.HealthGateOpen())
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_UPSTREAM_GATE_CLOSED;

         message="One or more mandatory upstream gates are closed.";
         return(false);
        }

      if(portfolio.recovery_cycle_id!=
         recovery.committed_recovery_cycle_id ||
         lifecycle.recovery_cycle_id!=
         recovery.committed_recovery_cycle_id ||
         health.recovery_cycle_id!=
         recovery.committed_recovery_cycle_id)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH;

         message="Recovery cycle provenance is inconsistent.";
         return(false);
        }

      if(lifecycle.portfolio_cycle_id!=
            portfolio.committed_portfolio_cycle_id ||
         health.portfolio_cycle_id!=
            portfolio.committed_portfolio_cycle_id)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_PORTFOLIO_CYCLE_MISMATCH;

         message="Portfolio cycle provenance is inconsistent.";
         return(false);
        }

      if(health.lifecycle_cycle_id!=
         lifecycle.committed_lifecycle_cycle_id)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_LIFECYCLE_CYCLE_MISMATCH;

         message="Lifecycle cycle provenance is inconsistent.";
         return(false);
        }

      return(true);
     }

   bool ValidateAuthority(
      const SFTSTradingAuthorityPolicySnapshot &authority,
      const SFTSRecoveryGateSnapshot &recovery,
      const SFTSPortfolioGateSnapshot &portfolio,
      const SFTSLifecycleGateSnapshot &lifecycle,
      const SFTSRuntimeHealthGateSnapshot &health,
      const datetime commit_time,
      ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE &issue,
      string &message)
     {
      issue=FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE;
      message="";

      string snapshot_error="";

      if(!authority.Validate(snapshot_error))
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_SNAPSHOT;

         message=
            "Trading Authority policy snapshot is invalid: "+
            snapshot_error;

         return(false);
        }

      if(!ValidateUpstream(
            recovery,
            portfolio,
            lifecycle,
            health,
            issue,
            message))
         return(false);

      if(authority.authority_cycle_id!=
         m_snapshot.active_authority_cycle_id)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_STALE_CYCLE;

         message=
            "Trading Authority snapshot references another authority cycle.";

         return(false);
        }

      if(m_policy.require_exact_recovery_cycle &&
         authority.recovery_cycle_id!=
            recovery.committed_recovery_cycle_id)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH;

         message=
            "Trading Authority references another Recovery cycle.";

         return(false);
        }

      if(m_policy.require_exact_portfolio_cycle &&
         authority.portfolio_cycle_id!=
            portfolio.committed_portfolio_cycle_id)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_PORTFOLIO_CYCLE_MISMATCH;

         message=
            "Trading Authority references another Portfolio cycle.";

         return(false);
        }

      if(m_policy.require_exact_lifecycle_cycle &&
         authority.lifecycle_cycle_id!=
            lifecycle.committed_lifecycle_cycle_id)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_LIFECYCLE_CYCLE_MISMATCH;

         message=
            "Trading Authority references another Lifecycle cycle.";

         return(false);
        }

      if(m_policy.require_exact_health_cycle &&
         authority.health_cycle_id!=
            health.committed_health_cycle_id)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_HEALTH_CYCLE_MISMATCH;

         message=
            "Trading Authority references another Health cycle.";

         return(false);
        }

      if(commit_time<authority.snapshot_time)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_COMMIT_TIME_INVALID;

         message=
            "Authority commit time precedes the policy snapshot.";

         return(false);
        }

      if((long)(commit_time-authority.snapshot_time)>
         m_policy.maximum_snapshot_age_seconds)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_STALE_SNAPSHOT;

         message="Trading Authority policy snapshot is stale.";
         return(false);
        }

      if(!authority.snapshot_complete)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_INCOMPLETE_SNAPSHOT;

         message="Trading Authority policy snapshot is incomplete.";
         return(false);
        }

      if(m_policy.require_ea_enabled &&
         !authority.ea_enabled)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_EA_DISABLED;

         message="EA trading is disabled by effective configuration.";
         return(false);
        }

      if(m_policy.require_valid_configuration &&
         !authority.configuration_valid)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_CONFIGURATION_INVALID;

         message="Effective trading configuration is invalid.";
         return(false);
        }

      if(m_policy.reject_emergency_stop &&
         authority.emergency_stop_active)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_EMERGENCY_STOP;

         message="Emergency stop is active.";
         return(false);
        }

      if(m_policy.reject_manual_pause &&
         authority.manual_pause_active)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_MANUAL_PAUSE;

         message="Trading is manually paused.";
         return(false);
        }

      if(m_policy.reject_shutdown &&
         authority.shutdown_active)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_SHUTDOWN_ACTIVE;

         message="Runtime shutdown is active.";
         return(false);
        }

      if(m_policy.require_session_permission &&
         !authority.session_allows_entries)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_SESSION_BLOCKED;

         message="Current session policy blocks new entries.";
         return(false);
        }

      if(m_policy.require_day_permission &&
         !authority.day_allows_entries)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_DAY_BLOCKED;

         message="Current trading-day policy blocks new entries.";
         return(false);
        }

      if(m_policy.reject_news_lockout &&
         authority.news_lockout_active)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_NEWS_LOCKOUT;

         message="News lockout is active.";
         return(false);
        }

      if(m_policy.reject_rollover_lockout &&
         authority.rollover_lockout_active)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_ROLLOVER_LOCKOUT;

         message="Rollover lockout is active.";
         return(false);
        }

      if(m_policy.reject_cooldown &&
         authority.cooldown_active)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_COOLDOWN_ACTIVE;

         message="Post-trade cooldown remains active.";
         return(false);
        }

      if(m_policy.require_spread_permission &&
         !authority.spread_allows_entries)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_SPREAD_BLOCKED;

         message="Current spread blocks new entries.";
         return(false);
        }

      if(m_policy.require_daily_trade_capacity &&
         !authority.daily_trade_limit_available)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_DAILY_TRADE_LIMIT;

         message="Daily trade-count capacity is exhausted.";
         return(false);
        }

      if(m_policy.require_daily_loss_capacity &&
         !authority.daily_loss_limit_available)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_DAILY_LOSS_LIMIT;

         message="Daily loss capacity is exhausted.";
         return(false);
        }

      if(m_policy.require_consecutive_loss_capacity &&
         !authority.consecutive_loss_limit_available)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_CONSECUTIVE_LOSS_LIMIT;

         message="Consecutive-loss limit blocks new entries.";
         return(false);
        }

      if(m_policy.require_open_position_capacity &&
         !authority.open_position_capacity_available)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_OPEN_POSITION_LIMIT;

         message="Open-position capacity is exhausted.";
         return(false);
        }

      if(m_policy.require_committed_analysis &&
         !authority.committed_analysis_available)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_ANALYSIS_UNAVAILABLE;

         message="No committed closed-bar analysis is available.";
         return(false);
        }

      if(m_policy.reject_upstream_reevaluation &&
         authority.upstream_reevaluation_active)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_UPSTREAM_REEVALUATION;

         message="An upstream safety gate is being reevaluated.";
         return(false);
        }

      if(m_policy.reject_runtime_processing_lock &&
         authority.runtime_processing_locked)
        {
         issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_RUNTIME_LOCKED;

         message="Runtime processing is locked.";
         return(false);
        }

      return(true);
     }

public:
   CFTSTradingAuthorityGateCommitCoordinator()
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
      const SFTSTradingAuthorityGatePolicy &policy,
      string &error_message)
     {
      error_message="";

      string policy_error="";

      if(!policy.Validate(policy_error))
        {
         m_snapshot.state=
            FTS_TRADING_AUTHORITY_GATE_STATE_FAILED;

         m_snapshot.last_issue=
            FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_POLICY;

         m_snapshot.last_error=
            FTSTradingAuthorityTrimText(
               policy_error,
               FTS_TRADING_AUTHORITY_GATE_MAX_TEXT_LENGTH);

         CloseTradingAndDownstream();

         error_message=policy_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;

      m_snapshot.Reset();

      m_snapshot.state=
         FTS_TRADING_AUTHORITY_GATE_STATE_CONFIGURED;

      m_snapshot.valid=true;

      return(true);
     }

   bool BeginAuthorityCycle(
      const ulong authority_cycle_id,
      const SFTSRecoveryGateSnapshot &recovery,
      const SFTSPortfolioGateSnapshot &portfolio,
      const SFTSLifecycleGateSnapshot &lifecycle,
      const SFTSRuntimeHealthGateSnapshot &health,
      const datetime cycle_start_time,
      SFTSTradingAuthorityGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_authority_cycle=
         authority_cycle_id==0 ? 1 : authority_cycle_id;

      const ulong safe_health_cycle=
         health.active_health_cycle_id==0 ?
         1 : health.active_health_cycle_id;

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
         cycle_start_time<=0 ?
         TimeLocal() :
         cycle_start_time;

      if(!m_configured)
        {
         return(
            Reject(
               safe_authority_cycle,
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_TRADING_AUTHORITY_GATE_ISSUE_NOT_CONFIGURED,
               "Trading Authority coordinator is not configured.",
               result,
               error_message));
        }

      if(authority_cycle_id==0 ||
         cycle_start_time<=0)
        {
         return(
            Reject(
               safe_authority_cycle,
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_CYCLE,
               "Trading Authority cycle identity is invalid.",
               result,
               error_message));
        }

      ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE upstream_issue=
         FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE;

      string upstream_message="";

      if(!ValidateUpstream(
            recovery,
            portfolio,
            lifecycle,
            health,
            upstream_issue,
            upstream_message))
        {
         return(
            Reject(
               authority_cycle_id,
               safe_health_cycle,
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
         CloseTradingAndDownstream();

      m_snapshot.active_authority_cycle_id=
         authority_cycle_id;

      m_snapshot.committed_authority_cycle_id=0;

      m_snapshot.health_cycle_id=
         health.committed_health_cycle_id;

      m_snapshot.lifecycle_cycle_id=
         lifecycle.committed_lifecycle_cycle_id;

      m_snapshot.portfolio_cycle_id=
         portfolio.committed_portfolio_cycle_id;

      m_snapshot.recovery_cycle_id=
         recovery.committed_recovery_cycle_id;

      m_snapshot.policy_snapshot_id=0;

      m_snapshot.state=
         FTS_TRADING_AUTHORITY_GATE_STATE_CYCLE_ACTIVE;

      m_snapshot.last_issue=
         FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE;

      m_snapshot.cycle_start_time=cycle_start_time;
      m_snapshot.policy_snapshot_time=0;
      m_snapshot.commit_time=0;
      m_snapshot.invalidation_time=0;

      m_snapshot.recovery_gate_open=true;
      m_snapshot.portfolio_gate_open=true;
      m_snapshot.lifecycle_gate_open=true;
      m_snapshot.health_gate_open=true;

      m_snapshot.cycle_active=true;
      m_snapshot.completion_committed=false;
      m_snapshot.invalidated=false;
      m_snapshot.gate_closure_required=true;

      m_snapshot.last_message=
         "Trading Authority cycle started; Trading and downstream gates are closed.";

      m_snapshot.last_error="";
      m_snapshot.valid=true;

      return(
         BuildResult(
            authority_cycle_id,
            m_snapshot.health_cycle_id,
            m_snapshot.lifecycle_cycle_id,
            m_snapshot.portfolio_cycle_id,
            m_snapshot.recovery_cycle_id,
            0,
            cycle_start_time,
            FTS_TRADING_AUTHORITY_GATE_STATE_CYCLE_ACTIVE,
            FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE,
            true,
            false,
            m_snapshot.last_message,
            "",
            result,
            error_message));
     }

   bool CommitTradingAuthority(
      const SFTSTradingAuthorityPolicySnapshot &authority,
      const SFTSRecoveryGateSnapshot &recovery,
      const SFTSPortfolioGateSnapshot &portfolio,
      const SFTSLifecycleGateSnapshot &lifecycle,
      const SFTSRuntimeHealthGateSnapshot &health,
      const datetime commit_time,
      SFTSTradingAuthorityGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_authority_cycle=
         authority.authority_cycle_id==0 ?
         (m_snapshot.active_authority_cycle_id==0 ?
          1 :
          m_snapshot.active_authority_cycle_id) :
         authority.authority_cycle_id;

      const ulong safe_health_cycle=
         authority.health_cycle_id==0 ?
         (m_snapshot.health_cycle_id==0 ?
          1 :
          m_snapshot.health_cycle_id) :
         authority.health_cycle_id;

      const ulong safe_lifecycle_cycle=
         authority.lifecycle_cycle_id==0 ?
         (m_snapshot.lifecycle_cycle_id==0 ?
          1 :
          m_snapshot.lifecycle_cycle_id) :
         authority.lifecycle_cycle_id;

      const ulong safe_portfolio_cycle=
         authority.portfolio_cycle_id==0 ?
         (m_snapshot.portfolio_cycle_id==0 ?
          1 :
          m_snapshot.portfolio_cycle_id) :
         authority.portfolio_cycle_id;

      const ulong safe_recovery_cycle=
         authority.recovery_cycle_id==0 ?
         (m_snapshot.recovery_cycle_id==0 ?
          1 :
          m_snapshot.recovery_cycle_id) :
         authority.recovery_cycle_id;

      const datetime safe_time=
         commit_time<=0 ?
         TimeLocal() :
         commit_time;

      if(!m_configured)
        {
         return(
            Reject(
               safe_authority_cycle,
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_TRADING_AUTHORITY_GATE_ISSUE_NOT_CONFIGURED,
               "Trading Authority coordinator is not configured.",
               result,
               error_message));
        }

      if(!m_snapshot.cycle_active ||
         m_snapshot.active_authority_cycle_id==0)
        {
         return(
            Reject(
               safe_authority_cycle,
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_TRADING_AUTHORITY_GATE_ISSUE_INVALID_STATE,
               "No active Trading Authority cycle is available.",
               result,
               error_message));
        }

      if(m_snapshot.invalidated)
        {
         return(
            Reject(
               safe_authority_cycle,
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_TRADING_AUTHORITY_GATE_ISSUE_CYCLE_INVALIDATED,
               "The active Trading Authority cycle was invalidated.",
               result,
               error_message));
        }

      if(m_policy.reject_duplicate_commit &&
         m_snapshot.completion_committed)
        {
         return(
            Reject(
               safe_authority_cycle,
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_TRADING_AUTHORITY_GATE_ISSUE_DUPLICATE_COMMIT,
               "Trading Authority was already committed.",
               result,
               error_message));
        }

      if(commit_time<=0)
        {
         return(
            Reject(
               safe_authority_cycle,
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_TRADING_AUTHORITY_GATE_ISSUE_COMMIT_TIME_INVALID,
               "Trading Authority commit time is invalid.",
               result,
               error_message));
        }

      ENUM_FTS_TRADING_AUTHORITY_GATE_ISSUE validation_issue=
         FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE;

      string validation_message="";

      if(!ValidateAuthority(
            authority,
            recovery,
            portfolio,
            lifecycle,
            health,
            commit_time,
            validation_issue,
            validation_message))
        {
         return(
            Reject(
               safe_authority_cycle,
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

      CloseTradingAndDownstream();

      m_snapshot.recovery_gate_open=true;
      m_snapshot.portfolio_gate_open=true;
      m_snapshot.lifecycle_gate_open=true;
      m_snapshot.health_gate_open=true;

      m_snapshot.trading_gate_open=true;
      m_snapshot.entry_evaluation_eligible=true;

      m_snapshot.entry_gate_open=false;
      m_snapshot.risk_gate_open=false;
      m_snapshot.execution_gate_open=false;

      m_snapshot.committed_authority_cycle_id=
         authority.authority_cycle_id;

      m_snapshot.health_cycle_id=
         authority.health_cycle_id;

      m_snapshot.lifecycle_cycle_id=
         authority.lifecycle_cycle_id;

      m_snapshot.portfolio_cycle_id=
         authority.portfolio_cycle_id;

      m_snapshot.recovery_cycle_id=
         authority.recovery_cycle_id;

      m_snapshot.policy_snapshot_id=
         authority.snapshot_id;

      m_snapshot.state=
         FTS_TRADING_AUTHORITY_GATE_STATE_COMMITTED;

      m_snapshot.last_issue=
         FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE;

      m_snapshot.policy_snapshot_time=
         authority.snapshot_time;

      m_snapshot.commit_time=commit_time;
      m_snapshot.invalidation_time=0;

      m_snapshot.cycle_active=true;
      m_snapshot.completion_committed=true;
      m_snapshot.invalidated=false;
      m_snapshot.gate_closure_required=false;

      m_snapshot.last_message=
         "Trading Authority validated and Trading Gate committed.";

      m_snapshot.last_error="";
      m_snapshot.valid=true;

      return(
         BuildResult(
            authority.authority_cycle_id,
            authority.health_cycle_id,
            authority.lifecycle_cycle_id,
            authority.portfolio_cycle_id,
            authority.recovery_cycle_id,
            authority.snapshot_id,
            commit_time,
            FTS_TRADING_AUTHORITY_GATE_STATE_COMMITTED,
            FTS_TRADING_AUTHORITY_GATE_ISSUE_NONE,
            true,
            true,
            m_snapshot.last_message,
            "",
            result,
            error_message));
     }

   bool InvalidateTradingAuthority(
      const ulong authority_cycle_id,
      const datetime invalidation_time,
      const string reason,
      SFTSTradingAuthorityGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_health_cycle=
         m_snapshot.health_cycle_id==0 ?
         1 :
         m_snapshot.health_cycle_id;

      const ulong safe_lifecycle_cycle=
         m_snapshot.lifecycle_cycle_id==0 ?
         1 :
         m_snapshot.lifecycle_cycle_id;

      const ulong safe_portfolio_cycle=
         m_snapshot.portfolio_cycle_id==0 ?
         1 :
         m_snapshot.portfolio_cycle_id;

      const ulong safe_recovery_cycle=
         m_snapshot.recovery_cycle_id==0 ?
         1 :
         m_snapshot.recovery_cycle_id;

      if(!m_configured)
        {
         return(
            Reject(
               authority_cycle_id==0 ?
                  1 :
                  authority_cycle_id,
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               invalidation_time<=0 ?
                  TimeLocal() :
                  invalidation_time,
               FTS_TRADING_AUTHORITY_GATE_ISSUE_NOT_CONFIGURED,
               "Trading Authority coordinator is not configured.",
               result,
               error_message));
        }

      if(authority_cycle_id==0 ||
         authority_cycle_id!=
            m_snapshot.active_authority_cycle_id)
        {
         return(
            Reject(
               authority_cycle_id==0 ?
                  1 :
                  authority_cycle_id,
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               invalidation_time<=0 ?
                  TimeLocal() :
                  invalidation_time,
               FTS_TRADING_AUTHORITY_GATE_ISSUE_STALE_CYCLE,
               "Trading Authority invalidation references a non-active cycle.",
               result,
               error_message));
        }

      if(invalidation_time<=0)
        {
         return(
            Reject(
               authority_cycle_id,
               safe_health_cycle,
               safe_lifecycle_cycle,
               safe_portfolio_cycle,
               safe_recovery_cycle,
               TimeLocal(),
               FTS_TRADING_AUTHORITY_GATE_ISSUE_COMMIT_TIME_INVALID,
               "Trading Authority invalidation time is invalid.",
               result,
               error_message));
        }

      if(m_policy.close_downstream_on_invalidation)
         CloseTradingAndDownstream();

      m_snapshot.state=
         FTS_TRADING_AUTHORITY_GATE_STATE_INVALIDATED;

      m_snapshot.last_issue=
         FTS_TRADING_AUTHORITY_GATE_ISSUE_EXPLICIT_INVALIDATION;

      m_snapshot.committed_authority_cycle_id=0;
      m_snapshot.policy_snapshot_id=0;
      m_snapshot.commit_time=0;
      m_snapshot.invalidation_time=invalidation_time;

      m_snapshot.cycle_active=false;
      m_snapshot.completion_committed=false;
      m_snapshot.invalidated=true;
      m_snapshot.gate_closure_required=true;

      m_snapshot.last_message=
         FTSTradingAuthorityTrimText(
            reason,
            FTS_TRADING_AUTHORITY_GATE_MAX_TEXT_LENGTH);

      if(StringLen(m_snapshot.last_message)==0)
         m_snapshot.last_message=
            "Trading Authority was explicitly invalidated.";

      m_snapshot.last_error="EXPLICIT_INVALIDATION";
      m_snapshot.valid=true;

      return(
         BuildResult(
            authority_cycle_id,
            safe_health_cycle,
            safe_lifecycle_cycle,
            safe_portfolio_cycle,
            safe_recovery_cycle,
            0,
            invalidation_time,
            FTS_TRADING_AUTHORITY_GATE_STATE_INVALIDATED,
            FTS_TRADING_AUTHORITY_GATE_ISSUE_EXPLICIT_INVALIDATION,
            true,
            false,
            m_snapshot.last_message,
            m_snapshot.last_error,
            result,
            error_message));
     }

   bool Snapshot(
      const datetime snapshot_time,
      SFTSTradingAuthorityGateSnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();
      error_message="";

      if(!m_configured)
        {
         error_message=
            "Trading Authority coordinator is not configured.";

         return(false);
        }

      if(snapshot_time<=0)
        {
         error_message=
            "Trading Authority snapshot time is invalid.";

         return(false);
        }

      CopySnapshot(snapshot_time,snapshot);

      return(snapshot.Validate(error_message));
     }

   bool TradingGateOpen() const
     {
      return(m_snapshot.TradingGateOpen());
     }

   bool EntryEvaluationEligible() const
     {
      return(m_snapshot.EntryEvaluationEligible());
     }

   bool IsCommitted() const
     {
      return(m_snapshot.IsCommitted());
     }

   bool RequiresGateClosure() const
     {
      return(m_snapshot.RequiresGateClosure());
     }

   ulong ActiveAuthorityCycleId() const
     {
      return(m_snapshot.active_authority_cycle_id);
     }

   ulong CommittedAuthorityCycleId() const
     {
      return(m_snapshot.committed_authority_cycle_id);
     }

   ENUM_FTS_TRADING_AUTHORITY_GATE_STATE State() const
     {
      return(m_snapshot.state);
     }
  };

#endif // FTS_TRADING_AUTHORITY_GATE_COMMIT_COORDINATOR_MQH