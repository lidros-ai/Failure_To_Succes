//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_PortfolioGateCommitCoordinator.mqh                  |
//+------------------------------------------------------------------+
#ifndef FTS_PORTFOLIO_GATE_COMMIT_COORDINATOR_MQH
#define FTS_PORTFOLIO_GATE_COMMIT_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_RecoveryGateCommitCoordinator.mqh>

//+------------------------------------------------------------------+
//| Version and limits.                                              |
//+------------------------------------------------------------------+
#define FTS_PORTFOLIO_GATE_VERSION_MAJOR                    1
#define FTS_PORTFOLIO_GATE_VERSION_MINOR                    0
#define FTS_PORTFOLIO_GATE_VERSION_PATCH                    0

#define FTS_PORTFOLIO_GATE_SCHEMA_VERSION               26037
#define FTS_PORTFOLIO_GATE_MAX_TEXT_LENGTH                256

//+------------------------------------------------------------------+
//| Portfolio Gate state.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_GATE_STATE
  {
   FTS_PORTFOLIO_GATE_STATE_CREATED = 0,
   FTS_PORTFOLIO_GATE_STATE_CONFIGURED,
   FTS_PORTFOLIO_GATE_STATE_CYCLE_ACTIVE,
   FTS_PORTFOLIO_GATE_STATE_COMMITTED,
   FTS_PORTFOLIO_GATE_STATE_INVALIDATED,
   FTS_PORTFOLIO_GATE_STATE_REJECTED,
   FTS_PORTFOLIO_GATE_STATE_FAILED
  };

//+------------------------------------------------------------------+
//| Typed Portfolio Gate issue.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_PORTFOLIO_GATE_ISSUE
  {
   FTS_PORTFOLIO_GATE_ISSUE_NONE = 0,

   FTS_PORTFOLIO_GATE_ISSUE_NOT_CONFIGURED,
   FTS_PORTFOLIO_GATE_ISSUE_INVALID_POLICY,
   FTS_PORTFOLIO_GATE_ISSUE_INVALID_STATE,
   FTS_PORTFOLIO_GATE_ISSUE_INVALID_CYCLE,
   FTS_PORTFOLIO_GATE_ISSUE_STALE_CYCLE,
   FTS_PORTFOLIO_GATE_ISSUE_DUPLICATE_COMMIT,
   FTS_PORTFOLIO_GATE_ISSUE_CYCLE_INVALIDATED,

   FTS_PORTFOLIO_GATE_ISSUE_RECOVERY_NOT_COMMITTED,
   FTS_PORTFOLIO_GATE_ISSUE_RECOVERY_GATE_CLOSED,
   FTS_PORTFOLIO_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH,

   FTS_PORTFOLIO_GATE_ISSUE_INVALID_EXPOSURE_SNAPSHOT,
   FTS_PORTFOLIO_GATE_ISSUE_STALE_EXPOSURE_SNAPSHOT,
   FTS_PORTFOLIO_GATE_ISSUE_ACCOUNT_UNAVAILABLE,
   FTS_PORTFOLIO_GATE_ISSUE_INVENTORY_INCOMPLETE,
   FTS_PORTFOLIO_GATE_ISSUE_INVENTORY_UNSYNCHRONIZED,

   FTS_PORTFOLIO_GATE_ISSUE_POSITION_COUNT_LIMIT,
   FTS_PORTFOLIO_GATE_ISSUE_SYMBOL_POSITION_LIMIT,
   FTS_PORTFOLIO_GATE_ISSUE_UNPROTECTED_POSITION,
   FTS_PORTFOLIO_GATE_ISSUE_UNRESOLVED_POSITION,
   FTS_PORTFOLIO_GATE_ISSUE_OWNERSHIP_AMBIGUITY,

   FTS_PORTFOLIO_GATE_ISSUE_STRATEGY_RISK_LIMIT,
   FTS_PORTFOLIO_GATE_ISSUE_ACCOUNT_RISK_LIMIT,
   FTS_PORTFOLIO_GATE_ISSUE_SYMBOL_CONCENTRATION,
   FTS_PORTFOLIO_GATE_ISSUE_DIRECTIONAL_CONCENTRATION,

   FTS_PORTFOLIO_GATE_ISSUE_FREE_MARGIN_LIMIT,
   FTS_PORTFOLIO_GATE_ISSUE_MARGIN_LEVEL_LIMIT,
   FTS_PORTFOLIO_GATE_ISSUE_MARGIN_USAGE_LIMIT,

   FTS_PORTFOLIO_GATE_ISSUE_DAILY_REALIZED_LOSS_LIMIT,
   FTS_PORTFOLIO_GATE_ISSUE_DAILY_TOTAL_LOSS_LIMIT,

   FTS_PORTFOLIO_GATE_ISSUE_EXPOSURE_RECONCILIATION,
   FTS_PORTFOLIO_GATE_ISSUE_COMMIT_TIME_INVALID,
   FTS_PORTFOLIO_GATE_ISSUE_EXPLICIT_INVALIDATION,
   FTS_PORTFOLIO_GATE_ISSUE_INTERNAL_FAILURE
  };

//+------------------------------------------------------------------+
//| State to text.                                                   |
//+------------------------------------------------------------------+
string FTSPortfolioGateStateToString(
   const ENUM_FTS_PORTFOLIO_GATE_STATE state)
  {
   switch(state)
     {
      case FTS_PORTFOLIO_GATE_STATE_CREATED:
         return("CREATED");

      case FTS_PORTFOLIO_GATE_STATE_CONFIGURED:
         return("CONFIGURED");

      case FTS_PORTFOLIO_GATE_STATE_CYCLE_ACTIVE:
         return("CYCLE_ACTIVE");

      case FTS_PORTFOLIO_GATE_STATE_COMMITTED:
         return("COMMITTED");

      case FTS_PORTFOLIO_GATE_STATE_INVALIDATED:
         return("INVALIDATED");

      case FTS_PORTFOLIO_GATE_STATE_REJECTED:
         return("REJECTED");

      case FTS_PORTFOLIO_GATE_STATE_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Issue to text.                                                   |
//+------------------------------------------------------------------+
string FTSPortfolioGateIssueToString(
   const ENUM_FTS_PORTFOLIO_GATE_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_PORTFOLIO_GATE_ISSUE_NONE:
         return("NONE");

      case FTS_PORTFOLIO_GATE_ISSUE_NOT_CONFIGURED:
         return("NOT_CONFIGURED");

      case FTS_PORTFOLIO_GATE_ISSUE_INVALID_POLICY:
         return("INVALID_POLICY");

      case FTS_PORTFOLIO_GATE_ISSUE_INVALID_STATE:
         return("INVALID_STATE");

      case FTS_PORTFOLIO_GATE_ISSUE_INVALID_CYCLE:
         return("INVALID_CYCLE");

      case FTS_PORTFOLIO_GATE_ISSUE_STALE_CYCLE:
         return("STALE_CYCLE");

      case FTS_PORTFOLIO_GATE_ISSUE_DUPLICATE_COMMIT:
         return("DUPLICATE_COMMIT");

      case FTS_PORTFOLIO_GATE_ISSUE_CYCLE_INVALIDATED:
         return("CYCLE_INVALIDATED");

      case FTS_PORTFOLIO_GATE_ISSUE_RECOVERY_NOT_COMMITTED:
         return("RECOVERY_NOT_COMMITTED");

      case FTS_PORTFOLIO_GATE_ISSUE_RECOVERY_GATE_CLOSED:
         return("RECOVERY_GATE_CLOSED");

      case FTS_PORTFOLIO_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH:
         return("RECOVERY_CYCLE_MISMATCH");

      case FTS_PORTFOLIO_GATE_ISSUE_INVALID_EXPOSURE_SNAPSHOT:
         return("INVALID_EXPOSURE_SNAPSHOT");

      case FTS_PORTFOLIO_GATE_ISSUE_STALE_EXPOSURE_SNAPSHOT:
         return("STALE_EXPOSURE_SNAPSHOT");

      case FTS_PORTFOLIO_GATE_ISSUE_ACCOUNT_UNAVAILABLE:
         return("ACCOUNT_UNAVAILABLE");

      case FTS_PORTFOLIO_GATE_ISSUE_INVENTORY_INCOMPLETE:
         return("INVENTORY_INCOMPLETE");

      case FTS_PORTFOLIO_GATE_ISSUE_INVENTORY_UNSYNCHRONIZED:
         return("INVENTORY_UNSYNCHRONIZED");

      case FTS_PORTFOLIO_GATE_ISSUE_POSITION_COUNT_LIMIT:
         return("POSITION_COUNT_LIMIT");

      case FTS_PORTFOLIO_GATE_ISSUE_SYMBOL_POSITION_LIMIT:
         return("SYMBOL_POSITION_LIMIT");

      case FTS_PORTFOLIO_GATE_ISSUE_UNPROTECTED_POSITION:
         return("UNPROTECTED_POSITION");

      case FTS_PORTFOLIO_GATE_ISSUE_UNRESOLVED_POSITION:
         return("UNRESOLVED_POSITION");

      case FTS_PORTFOLIO_GATE_ISSUE_OWNERSHIP_AMBIGUITY:
         return("OWNERSHIP_AMBIGUITY");

      case FTS_PORTFOLIO_GATE_ISSUE_STRATEGY_RISK_LIMIT:
         return("STRATEGY_RISK_LIMIT");

      case FTS_PORTFOLIO_GATE_ISSUE_ACCOUNT_RISK_LIMIT:
         return("ACCOUNT_RISK_LIMIT");

      case FTS_PORTFOLIO_GATE_ISSUE_SYMBOL_CONCENTRATION:
         return("SYMBOL_CONCENTRATION");

      case FTS_PORTFOLIO_GATE_ISSUE_DIRECTIONAL_CONCENTRATION:
         return("DIRECTIONAL_CONCENTRATION");

      case FTS_PORTFOLIO_GATE_ISSUE_FREE_MARGIN_LIMIT:
         return("FREE_MARGIN_LIMIT");

      case FTS_PORTFOLIO_GATE_ISSUE_MARGIN_LEVEL_LIMIT:
         return("MARGIN_LEVEL_LIMIT");

      case FTS_PORTFOLIO_GATE_ISSUE_MARGIN_USAGE_LIMIT:
         return("MARGIN_USAGE_LIMIT");

      case FTS_PORTFOLIO_GATE_ISSUE_DAILY_REALIZED_LOSS_LIMIT:
         return("DAILY_REALIZED_LOSS_LIMIT");

      case FTS_PORTFOLIO_GATE_ISSUE_DAILY_TOTAL_LOSS_LIMIT:
         return("DAILY_TOTAL_LOSS_LIMIT");

      case FTS_PORTFOLIO_GATE_ISSUE_EXPOSURE_RECONCILIATION:
         return("EXPOSURE_RECONCILIATION");

      case FTS_PORTFOLIO_GATE_ISSUE_COMMIT_TIME_INVALID:
         return("COMMIT_TIME_INVALID");

      case FTS_PORTFOLIO_GATE_ISSUE_EXPLICIT_INVALIDATION:
         return("EXPLICIT_INVALIDATION");

      case FTS_PORTFOLIO_GATE_ISSUE_INTERNAL_FAILURE:
         return("INTERNAL_FAILURE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Bounded text.                                                    |
//+------------------------------------------------------------------+
string FTSPortfolioGateTrimText(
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
//| Numeric helper.                                                  |
//+------------------------------------------------------------------+
bool FTSPortfolioFiniteNonNegative(const double value)
  {
   return(MathIsValidNumber(value) && value>=0.0);
  }

//+------------------------------------------------------------------+
//| Portfolio exposure snapshot supplied by Portfolio adapter.       |
//+------------------------------------------------------------------+
struct SFTSPortfolioGateExposureSnapshot
  {
   ulong portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong snapshot_id;

   datetime snapshot_time;

   double account_balance;
   double account_equity;
   double account_margin;
   double account_free_margin;
   double account_margin_level_percent;

   double strategy_open_risk_money;
   double strategy_open_risk_percent;

   double account_open_risk_money;
   double account_open_risk_percent;

   double largest_symbol_risk_percent;
   double largest_direction_risk_percent;
   double margin_usage_percent;

   double daily_realized_profit_loss;
   double daily_floating_profit_loss;
   double daily_total_profit_loss;

   int account_position_count;
   int strategy_position_count;
   int maximum_positions_on_one_symbol;

   int persisted_active_record_count;
   int reconciled_strategy_position_count;

   int unprotected_position_count;
   int unresolved_position_count;
   int ownership_ambiguous_position_count;

   bool account_state_available;
   bool inventory_complete;
   bool inventory_synchronized;
   bool recovery_exposure_reconciled;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      portfolio_cycle_id=0;
      recovery_cycle_id=0;
      snapshot_id=0;

      snapshot_time=0;

      account_balance=0.0;
      account_equity=0.0;
      account_margin=0.0;
      account_free_margin=0.0;
      account_margin_level_percent=0.0;

      strategy_open_risk_money=0.0;
      strategy_open_risk_percent=0.0;

      account_open_risk_money=0.0;
      account_open_risk_percent=0.0;

      largest_symbol_risk_percent=0.0;
      largest_direction_risk_percent=0.0;
      margin_usage_percent=0.0;

      daily_realized_profit_loss=0.0;
      daily_floating_profit_loss=0.0;
      daily_total_profit_loss=0.0;

      account_position_count=0;
      strategy_position_count=0;
      maximum_positions_on_one_symbol=0;

      persisted_active_record_count=0;
      reconciled_strategy_position_count=0;

      unprotected_position_count=0;
      unresolved_position_count=0;
      ownership_ambiguous_position_count=0;

      account_state_available=false;
      inventory_complete=false;
      inventory_synchronized=false;
      recovery_exposure_reconciled=false;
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
            "Portfolio exposure snapshot is not marked valid.";

         return(false);
        }

      if(portfolio_cycle_id==0 ||
         recovery_cycle_id==0 ||
         snapshot_id==0 ||
         snapshot_time<=0)
        {
         validation_error=
            "Portfolio exposure snapshot has invalid identity.";

         return(false);
        }

      if(!FTSPortfolioFiniteNonNegative(account_balance) ||
         !FTSPortfolioFiniteNonNegative(account_equity) ||
         !FTSPortfolioFiniteNonNegative(account_margin) ||
         !FTSPortfolioFiniteNonNegative(account_free_margin) ||
         !FTSPortfolioFiniteNonNegative(
            account_margin_level_percent))
        {
         validation_error=
            "Portfolio account values contain invalid numbers.";

         return(false);
        }

      if(!FTSPortfolioFiniteNonNegative(strategy_open_risk_money) ||
         !FTSPortfolioFiniteNonNegative(strategy_open_risk_percent) ||
         !FTSPortfolioFiniteNonNegative(account_open_risk_money) ||
         !FTSPortfolioFiniteNonNegative(account_open_risk_percent) ||
         !FTSPortfolioFiniteNonNegative(
            largest_symbol_risk_percent) ||
         !FTSPortfolioFiniteNonNegative(
            largest_direction_risk_percent) ||
         !FTSPortfolioFiniteNonNegative(margin_usage_percent))
        {
         validation_error=
            "Portfolio exposure values contain invalid numbers.";

         return(false);
        }

      if(!MathIsValidNumber(daily_realized_profit_loss) ||
         !MathIsValidNumber(daily_floating_profit_loss) ||
         !MathIsValidNumber(daily_total_profit_loss))
        {
         validation_error=
            "Portfolio daily profit/loss values are invalid.";

         return(false);
        }

      if(account_position_count<0 ||
         strategy_position_count<0 ||
         maximum_positions_on_one_symbol<0 ||
         persisted_active_record_count<0 ||
         reconciled_strategy_position_count<0 ||
         unprotected_position_count<0 ||
         unresolved_position_count<0 ||
         ownership_ambiguous_position_count<0)
        {
         validation_error=
            "Portfolio exposure snapshot contains negative counters.";

         return(false);
        }

      if(strategy_position_count>account_position_count)
        {
         validation_error=
            "Strategy position count exceeds account position count.";

         return(false);
        }

      if(reconciled_strategy_position_count>
         strategy_position_count)
        {
         validation_error=
            "Reconciled position count exceeds strategy position count.";

         return(false);
        }

      if(StringLen(message)>FTS_PORTFOLIO_GATE_MAX_TEXT_LENGTH ||
         StringLen(error_message)>FTS_PORTFOLIO_GATE_MAX_TEXT_LENGTH)
        {
         validation_error=
            "Portfolio snapshot diagnostic text is too long.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Portfolio Gate policy.                                           |
//+------------------------------------------------------------------+
struct SFTSPortfolioGatePolicy
  {
   int maximum_snapshot_age_seconds;

   int maximum_strategy_positions;
   int maximum_account_positions;
   int maximum_positions_per_symbol;

   double maximum_strategy_risk_percent;
   double maximum_account_risk_percent;
   double maximum_symbol_risk_percent;
   double maximum_direction_risk_percent;

   double minimum_free_margin;
   double minimum_margin_level_percent;
   double maximum_margin_usage_percent;

   double maximum_daily_realized_loss;
   double maximum_daily_total_loss;

   bool require_account_state;
   bool require_complete_inventory;
   bool require_synchronized_inventory;
   bool require_recovery_exposure_reconciliation;

   bool reject_unprotected_positions;
   bool reject_unresolved_positions;
   bool reject_ownership_ambiguity;

   bool require_exact_recovery_cycle;
   bool reject_duplicate_commit;
   bool close_downstream_on_new_cycle;
   bool close_downstream_on_invalidation;

   bool valid;

   void Reset()
     {
      maximum_snapshot_age_seconds=60;

      maximum_strategy_positions=10;
      maximum_account_positions=50;
      maximum_positions_per_symbol=2;

      maximum_strategy_risk_percent=5.0;
      maximum_account_risk_percent=10.0;
      maximum_symbol_risk_percent=2.0;
      maximum_direction_risk_percent=4.0;

      minimum_free_margin=0.0;
      minimum_margin_level_percent=150.0;
      maximum_margin_usage_percent=50.0;

      maximum_daily_realized_loss=5.0;
      maximum_daily_total_loss=7.5;

      require_account_state=true;
      require_complete_inventory=true;
      require_synchronized_inventory=true;
      require_recovery_exposure_reconciliation=true;

      reject_unprotected_positions=true;
      reject_unresolved_positions=true;
      reject_ownership_ambiguity=true;

      require_exact_recovery_cycle=true;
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
            "Portfolio Gate policy is not marked valid.";

         return(false);
        }

      if(maximum_snapshot_age_seconds<=0 ||
         maximum_snapshot_age_seconds>3600)
        {
         validation_error=
            "Portfolio snapshot maximum age is invalid.";

         return(false);
        }

      if(maximum_strategy_positions<0 ||
         maximum_account_positions<0 ||
         maximum_positions_per_symbol<0)
        {
         validation_error=
            "Portfolio position limits are invalid.";

         return(false);
        }

      if(!MathIsValidNumber(maximum_strategy_risk_percent) ||
         maximum_strategy_risk_percent<=0.0 ||
         maximum_strategy_risk_percent>100.0 ||
         !MathIsValidNumber(maximum_account_risk_percent) ||
         maximum_account_risk_percent<=0.0 ||
         maximum_account_risk_percent>100.0 ||
         !MathIsValidNumber(maximum_symbol_risk_percent) ||
         maximum_symbol_risk_percent<=0.0 ||
         maximum_symbol_risk_percent>100.0 ||
         !MathIsValidNumber(maximum_direction_risk_percent) ||
         maximum_direction_risk_percent<=0.0 ||
         maximum_direction_risk_percent>100.0)
        {
         validation_error=
            "Portfolio risk-percentage limits are invalid.";

         return(false);
        }

      if(!FTSPortfolioFiniteNonNegative(minimum_free_margin) ||
         !MathIsValidNumber(minimum_margin_level_percent) ||
         minimum_margin_level_percent<=0.0 ||
         !MathIsValidNumber(maximum_margin_usage_percent) ||
         maximum_margin_usage_percent<=0.0 ||
         maximum_margin_usage_percent>100.0)
        {
         validation_error=
            "Portfolio margin limits are invalid.";

         return(false);
        }

      if(!MathIsValidNumber(maximum_daily_realized_loss) ||
         maximum_daily_realized_loss<=0.0 ||
         !MathIsValidNumber(maximum_daily_total_loss) ||
         maximum_daily_total_loss<=0.0)
        {
         validation_error=
            "Portfolio daily-loss limits are invalid.";

         return(false);
        }

      if(!require_account_state ||
         !require_complete_inventory ||
         !require_synchronized_inventory ||
         !require_recovery_exposure_reconciliation ||
         !reject_unprotected_positions ||
         !reject_unresolved_positions ||
         !reject_ownership_ambiguity ||
         !require_exact_recovery_cycle ||
         !reject_duplicate_commit ||
         !close_downstream_on_new_cycle ||
         !close_downstream_on_invalidation)
        {
         validation_error=
            "Portfolio policy weakens mandatory fail-closed controls.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Portfolio Gate runtime snapshot.                                 |
//+------------------------------------------------------------------+
struct SFTSPortfolioGateSnapshot
  {
   ulong active_portfolio_cycle_id;
   ulong committed_portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong exposure_snapshot_id;

   ENUM_FTS_PORTFOLIO_GATE_STATE state;
   ENUM_FTS_PORTFOLIO_GATE_ISSUE last_issue;

   datetime cycle_start_time;
   datetime exposure_snapshot_time;
   datetime commit_time;
   datetime invalidation_time;
   datetime snapshot_time;

   bool recovery_gate_open;
   bool portfolio_gate_open;
   bool lifecycle_evaluation_eligible;

   bool lifecycle_gate_open;
   bool health_gate_open;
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
      active_portfolio_cycle_id=0;
      committed_portfolio_cycle_id=0;
      recovery_cycle_id=0;
      exposure_snapshot_id=0;

      state=FTS_PORTFOLIO_GATE_STATE_CREATED;
      last_issue=FTS_PORTFOLIO_GATE_ISSUE_NONE;

      cycle_start_time=0;
      exposure_snapshot_time=0;
      commit_time=0;
      invalidation_time=0;
      snapshot_time=0;

      recovery_gate_open=false;
      portfolio_gate_open=false;
      lifecycle_evaluation_eligible=false;

      lifecycle_gate_open=false;
      health_gate_open=false;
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

   bool PortfolioGateOpen() const
     {
      return(
         valid &&
         recovery_gate_open &&
         portfolio_gate_open &&
         completion_committed &&
         !invalidated &&
         state==FTS_PORTFOLIO_GATE_STATE_COMMITTED);
     }

   bool LifecycleEvaluationEligible() const
     {
      return(
         PortfolioGateOpen() &&
         lifecycle_evaluation_eligible);
     }

   bool IsCommitted() const
     {
      return(
         PortfolioGateOpen() &&
         committed_portfolio_cycle_id==
            active_portfolio_cycle_id);
     }

   bool RequiresGateClosure() const
     {
      if(!valid)
         return(true);

      return(gate_closure_required);
     }

   bool DownstreamTradingAuthorityDisabled() const
     {
      return(
         !lifecycle_gate_open &&
         !health_gate_open &&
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
            "Portfolio Gate snapshot is not marked valid.";

         return(false);
        }

      if(snapshot_time<=0)
        {
         validation_error=
            "Portfolio Gate snapshot time is invalid.";

         return(false);
        }

      if(completion_committed)
        {
         if(state!=FTS_PORTFOLIO_GATE_STATE_COMMITTED ||
            active_portfolio_cycle_id==0 ||
            committed_portfolio_cycle_id!=
               active_portfolio_cycle_id ||
            recovery_cycle_id==0 ||
            exposure_snapshot_id==0 ||
            exposure_snapshot_time<=0 ||
            commit_time<=0 ||
            !recovery_gate_open ||
            !portfolio_gate_open ||
            !lifecycle_evaluation_eligible ||
            invalidated ||
            gate_closure_required)
           {
            validation_error=
               "Committed Portfolio Gate snapshot is inconsistent.";

            return(false);
           }
        }
      else
        {
         if(portfolio_gate_open ||
            lifecycle_evaluation_eligible)
           {
            validation_error=
               "Uncommitted Portfolio snapshot contains authority.";

            return(false);
           }
        }

      if(!DownstreamTradingAuthorityDisabled())
        {
         validation_error=
            "Portfolio snapshot improperly opens downstream gates.";

         return(false);
        }

      if(invalidated &&
         state!=FTS_PORTFOLIO_GATE_STATE_INVALIDATED)
        {
         validation_error=
            "Invalidated Portfolio snapshot has inconsistent state.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Portfolio Gate commit result.                                    |
//+------------------------------------------------------------------+
struct SFTSPortfolioGateCommitResult
  {
   int schema_version;

   ulong operation_id;
   ulong portfolio_cycle_id;
   ulong recovery_cycle_id;
   ulong exposure_snapshot_id;

   ENUM_FTS_PORTFOLIO_GATE_STATE state;
   ENUM_FTS_PORTFOLIO_GATE_ISSUE issue;

   datetime operation_time;

   bool accepted;
   bool committed;
   bool portfolio_gate_open;
   bool lifecycle_evaluation_eligible;
   bool trading_authority_enabled;
   bool gate_closure_required;
   bool valid;

   string message;
   string error_message;

   SFTSPortfolioGateSnapshot gate_snapshot;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_PORTFOLIO_GATE_SCHEMA_VERSION;

      operation_id=0;
      portfolio_cycle_id=0;
      recovery_cycle_id=0;
      exposure_snapshot_id=0;

      state=FTS_PORTFOLIO_GATE_STATE_CREATED;
      issue=FTS_PORTFOLIO_GATE_ISSUE_NONE;

      operation_time=0;

      accepted=false;
      committed=false;
      portfolio_gate_open=false;
      lifecycle_evaluation_eligible=false;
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
         portfolio_gate_open &&
         lifecycle_evaluation_eligible &&
         !trading_authority_enabled &&
         !gate_closure_required &&
         state==FTS_PORTFOLIO_GATE_STATE_COMMITTED &&
         issue==FTS_PORTFOLIO_GATE_ISSUE_NONE);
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
            "Portfolio Gate result is not marked valid.";

         return(false);
        }

      if(schema_version!=FTS_PORTFOLIO_GATE_SCHEMA_VERSION)
        {
         validation_error=
            "Portfolio Gate result schema is unsupported.";

         return(false);
        }

      if(operation_id==0 ||
         portfolio_cycle_id==0 ||
         recovery_cycle_id==0 ||
         operation_time<=0)
        {
         validation_error=
            "Portfolio Gate result has invalid identity.";

         return(false);
        }

      if(committed)
        {
         if(!accepted ||
            exposure_snapshot_id==0 ||
            state!=FTS_PORTFOLIO_GATE_STATE_COMMITTED ||
            issue!=FTS_PORTFOLIO_GATE_ISSUE_NONE ||
            !portfolio_gate_open ||
            !lifecycle_evaluation_eligible ||
            trading_authority_enabled ||
            gate_closure_required)
           {
            validation_error=
               "Committed Portfolio Gate result is inconsistent.";

            return(false);
           }
        }
      else
        {
         if(portfolio_gate_open ||
            lifecycle_evaluation_eligible ||
            trading_authority_enabled)
           {
            validation_error=
               "Rejected Portfolio result contains authority.";

            return(false);
           }
        }

      string snapshot_error="";

      if(!gate_snapshot.Validate(snapshot_error))
        {
         validation_error=
            "Portfolio Gate snapshot is invalid: "+
            snapshot_error;

         return(false);
        }

      string operation_error="";

      if(!operation_result.Validate(operation_error))
        {
         validation_error=
            "Portfolio Gate operation result is invalid: "+
            operation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Portfolio Gate coordinator.                                      |
//+------------------------------------------------------------------+
class CFTSPortfolioGateCommitCoordinator
  {
private:
   SFTSPortfolioGatePolicy m_policy;
   SFTSPortfolioGateSnapshot m_snapshot;

   ulong m_next_operation_id;
   bool m_configured;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0)
         m_next_operation_id=1;

      const ulong result=m_next_operation_id;

      m_next_operation_id++;

      if(m_next_operation_id==0)
         m_next_operation_id=1;

      return(result);
     }

   void ClosePortfolioAndDownstream()
     {
      m_snapshot.portfolio_gate_open=false;
      m_snapshot.lifecycle_evaluation_eligible=false;

      m_snapshot.lifecycle_gate_open=false;
      m_snapshot.health_gate_open=false;
      m_snapshot.trading_gate_open=false;
      m_snapshot.entry_gate_open=false;
      m_snapshot.risk_gate_open=false;
      m_snapshot.execution_gate_open=false;

      m_snapshot.gate_closure_required=true;
     }

   void CopySnapshot(
      const datetime snapshot_time,
      SFTSPortfolioGateSnapshot &destination)
     {
      m_snapshot.snapshot_time=snapshot_time;
      m_snapshot.valid=true;
      destination=m_snapshot;
     }

   bool BuildOperation(
      const ulong operation_id,
      const ulong portfolio_cycle_id,
      const datetime operation_time,
      const bool success,
      const ENUM_FTS_PORTFOLIO_GATE_ISSUE issue,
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
               portfolio_cycle_id,
               0,
               portfolio_cycle_id,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               FTS_OPERATION_COMPONENT_PORTFOLIO,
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
            portfolio_cycle_id,
            0,
            portfolio_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_PORTFOLIO,
            operation_time,
            0,
            (int)issue,
            "portfolio_gate_commit",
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
      const ulong portfolio_cycle_id,
      const ulong recovery_cycle_id,
      const ulong exposure_snapshot_id,
      const datetime operation_time,
      const ENUM_FTS_PORTFOLIO_GATE_STATE state,
      const ENUM_FTS_PORTFOLIO_GATE_ISSUE issue,
      const bool accepted,
      const bool committed,
      const string message,
      const string detailed_error,
      SFTSPortfolioGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      result.operation_id=NextOperationId();
      result.portfolio_cycle_id=portfolio_cycle_id;
      result.recovery_cycle_id=recovery_cycle_id;
      result.exposure_snapshot_id=exposure_snapshot_id;

      result.state=state;
      result.issue=issue;
      result.operation_time=operation_time;

      result.accepted=accepted;
      result.committed=committed;
      result.portfolio_gate_open=
         committed && m_snapshot.portfolio_gate_open;

      result.lifecycle_evaluation_eligible=
         committed &&
         m_snapshot.lifecycle_evaluation_eligible;

      result.trading_authority_enabled=false;
      result.gate_closure_required=!committed;

      result.message=
         FTSPortfolioGateTrimText(
            message,
            FTS_PORTFOLIO_GATE_MAX_TEXT_LENGTH);

      result.error_message=
         FTSPortfolioGateTrimText(
            detailed_error,
            FTS_PORTFOLIO_GATE_MAX_TEXT_LENGTH);

      CopySnapshot(operation_time,result.gate_snapshot);

      if(!BuildOperation(
            result.operation_id,
            portfolio_cycle_id,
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
      const ulong portfolio_cycle_id,
      const ulong recovery_cycle_id,
      const datetime operation_time,
      const ENUM_FTS_PORTFOLIO_GATE_ISSUE issue,
      const string message,
      SFTSPortfolioGateCommitResult &result,
      string &error_message)
     {
      ClosePortfolioAndDownstream();

      m_snapshot.state=FTS_PORTFOLIO_GATE_STATE_REJECTED;
      m_snapshot.last_issue=issue;
      m_snapshot.completion_committed=false;
      m_snapshot.committed_portfolio_cycle_id=0;
      m_snapshot.commit_time=0;

      m_snapshot.last_message=
         FTSPortfolioGateTrimText(
            message,
            FTS_PORTFOLIO_GATE_MAX_TEXT_LENGTH);

      m_snapshot.last_error=
         FTSPortfolioGateIssueToString(issue);

      return(
         BuildResult(
            portfolio_cycle_id,
            recovery_cycle_id,
            0,
            operation_time,
            FTS_PORTFOLIO_GATE_STATE_REJECTED,
            issue,
            false,
            false,
            message,
            m_snapshot.last_error,
            result,
            error_message));
     }

   bool ValidateExposure(
      const SFTSPortfolioGateExposureSnapshot &exposure,
      const SFTSRecoveryGateSnapshot &recovery_snapshot,
      const datetime commit_time,
      ENUM_FTS_PORTFOLIO_GATE_ISSUE &issue,
      string &message)
     {
      issue=FTS_PORTFOLIO_GATE_ISSUE_NONE;
      message="";

      string exposure_error="";

      if(!exposure.Validate(exposure_error))
        {
         issue=FTS_PORTFOLIO_GATE_ISSUE_INVALID_EXPOSURE_SNAPSHOT;
         message=
            "Portfolio exposure snapshot is invalid: "+
            exposure_error;

         return(false);
        }

      if(!recovery_snapshot.IsCommitted())
        {
         issue=FTS_PORTFOLIO_GATE_ISSUE_RECOVERY_NOT_COMMITTED;
         message="Recovery completion is not committed.";
         return(false);
        }

      if(!recovery_snapshot.RecoveryGateOpen())
        {
         issue=FTS_PORTFOLIO_GATE_ISSUE_RECOVERY_GATE_CLOSED;
         message="Recovery Gate is closed.";
         return(false);
        }

      if(m_policy.require_exact_recovery_cycle &&
         exposure.recovery_cycle_id!=
            recovery_snapshot.committed_recovery_cycle_id)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_RECOVERY_CYCLE_MISMATCH;

         message=
            "Portfolio exposure references a different Recovery cycle.";

         return(false);
        }

      if(exposure.portfolio_cycle_id!=
         m_snapshot.active_portfolio_cycle_id)
        {
         issue=FTS_PORTFOLIO_GATE_ISSUE_STALE_CYCLE;
         message=
            "Exposure snapshot does not match the active Portfolio cycle.";

         return(false);
        }

      if(commit_time<exposure.snapshot_time)
        {
         issue=FTS_PORTFOLIO_GATE_ISSUE_COMMIT_TIME_INVALID;
         message=
            "Portfolio commit time precedes exposure snapshot.";

         return(false);
        }

      if((long)(commit_time-exposure.snapshot_time)>
         m_policy.maximum_snapshot_age_seconds)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_STALE_EXPOSURE_SNAPSHOT;

         message="Portfolio exposure snapshot is stale.";
         return(false);
        }

      if(m_policy.require_account_state &&
         !exposure.account_state_available)
        {
         issue=FTS_PORTFOLIO_GATE_ISSUE_ACCOUNT_UNAVAILABLE;
         message="Current account state is unavailable.";
         return(false);
        }

      if(m_policy.require_complete_inventory &&
         !exposure.inventory_complete)
        {
         issue=FTS_PORTFOLIO_GATE_ISSUE_INVENTORY_INCOMPLETE;
         message="Portfolio inventory is incomplete.";
         return(false);
        }

      if(m_policy.require_synchronized_inventory &&
         !exposure.inventory_synchronized)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_INVENTORY_UNSYNCHRONIZED;

         message="Portfolio inventory is not synchronized.";
         return(false);
        }

      if(m_policy.require_recovery_exposure_reconciliation &&
         !exposure.recovery_exposure_reconciled)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_EXPOSURE_RECONCILIATION;

         message=
            "Portfolio exposure does not reconcile with Recovery.";

         return(false);
        }

      if(exposure.persisted_active_record_count!=
         exposure.reconciled_strategy_position_count ||
         exposure.reconciled_strategy_position_count!=
         exposure.strategy_position_count)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_EXPOSURE_RECONCILIATION;

         message=
            "Persisted and broker strategy exposures do not reconcile.";

         return(false);
        }

      if(m_policy.reject_unprotected_positions &&
         exposure.unprotected_position_count>0)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_UNPROTECTED_POSITION;

         message=
            "One or more active positions lack protective Stop-Loss.";

         return(false);
        }

      if(m_policy.reject_unresolved_positions &&
         exposure.unresolved_position_count>0)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_UNRESOLVED_POSITION;

         message="Portfolio contains unresolved positions.";
         return(false);
        }

      if(m_policy.reject_ownership_ambiguity &&
         exposure.ownership_ambiguous_position_count>0)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_OWNERSHIP_AMBIGUITY;

         message=
            "Portfolio contains ownership-ambiguous positions.";

         return(false);
        }

      if(exposure.strategy_position_count>
         m_policy.maximum_strategy_positions ||
         exposure.account_position_count>
         m_policy.maximum_account_positions)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_POSITION_COUNT_LIMIT;

         message="Portfolio position-count limit was exceeded.";
         return(false);
        }

      if(exposure.maximum_positions_on_one_symbol>
         m_policy.maximum_positions_per_symbol)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_SYMBOL_POSITION_LIMIT;

         message=
            "Per-symbol position-count limit was exceeded.";

         return(false);
        }

      if(exposure.strategy_open_risk_percent>
         m_policy.maximum_strategy_risk_percent)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_STRATEGY_RISK_LIMIT;

         message=
            "Aggregate strategy Risk exceeds Portfolio policy.";

         return(false);
        }

      if(exposure.account_open_risk_percent>
         m_policy.maximum_account_risk_percent)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_ACCOUNT_RISK_LIMIT;

         message=
            "Aggregate account Risk exceeds Portfolio policy.";

         return(false);
        }

      if(exposure.largest_symbol_risk_percent>
         m_policy.maximum_symbol_risk_percent)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_SYMBOL_CONCENTRATION;

         message="Per-symbol Risk concentration is excessive.";
         return(false);
        }

      if(exposure.largest_direction_risk_percent>
         m_policy.maximum_direction_risk_percent)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_DIRECTIONAL_CONCENTRATION;

         message="Directional Risk concentration is excessive.";
         return(false);
        }

      if(exposure.account_free_margin<
         m_policy.minimum_free_margin)
        {
         issue=FTS_PORTFOLIO_GATE_ISSUE_FREE_MARGIN_LIMIT;
         message="Account free margin is below policy.";
         return(false);
        }

      if(exposure.account_margin>0.0 &&
         exposure.account_margin_level_percent<
            m_policy.minimum_margin_level_percent)
        {
         issue=FTS_PORTFOLIO_GATE_ISSUE_MARGIN_LEVEL_LIMIT;
         message="Account margin level is below policy.";
         return(false);
        }

      if(exposure.margin_usage_percent>
         m_policy.maximum_margin_usage_percent)
        {
         issue=FTS_PORTFOLIO_GATE_ISSUE_MARGIN_USAGE_LIMIT;
         message="Account margin usage exceeds policy.";
         return(false);
        }

      const double realized_loss=
         exposure.daily_realized_profit_loss<0.0 ?
         -exposure.daily_realized_profit_loss : 0.0;

      const double total_loss=
         exposure.daily_total_profit_loss<0.0 ?
         -exposure.daily_total_profit_loss : 0.0;

      if(realized_loss>
         m_policy.maximum_daily_realized_loss)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_DAILY_REALIZED_LOSS_LIMIT;

         message="Daily realized loss exceeds policy.";
         return(false);
        }

      if(total_loss>
         m_policy.maximum_daily_total_loss)
        {
         issue=
            FTS_PORTFOLIO_GATE_ISSUE_DAILY_TOTAL_LOSS_LIMIT;

         message=
            "Combined daily realized and floating loss exceeds policy.";

         return(false);
        }

      return(true);
     }

public:
   CFTSPortfolioGateCommitCoordinator()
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
      const SFTSPortfolioGatePolicy &policy,
      string &error_message)
     {
      error_message="";

      string policy_error="";

      if(!policy.Validate(policy_error))
        {
         m_snapshot.state=FTS_PORTFOLIO_GATE_STATE_FAILED;
         m_snapshot.last_issue=
            FTS_PORTFOLIO_GATE_ISSUE_INVALID_POLICY;

         m_snapshot.last_error=
            FTSPortfolioGateTrimText(
               policy_error,
               FTS_PORTFOLIO_GATE_MAX_TEXT_LENGTH);

         ClosePortfolioAndDownstream();

         error_message=policy_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;

      m_snapshot.Reset();
      m_snapshot.state=FTS_PORTFOLIO_GATE_STATE_CONFIGURED;
      m_snapshot.valid=true;

      return(true);
     }

   bool BeginPortfolioCycle(
      const ulong portfolio_cycle_id,
      const SFTSRecoveryGateSnapshot &recovery_snapshot,
      const datetime cycle_start_time,
      SFTSPortfolioGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_cycle=
         portfolio_cycle_id==0 ? 1 : portfolio_cycle_id;

      const ulong recovery_cycle=
         recovery_snapshot.active_recovery_cycle_id==0 ?
         1 : recovery_snapshot.active_recovery_cycle_id;

      const datetime safe_time=
         cycle_start_time<=0 ? TimeLocal() : cycle_start_time;

      if(!m_configured)
        {
         return(
            Reject(
               safe_cycle,
               recovery_cycle,
               safe_time,
               FTS_PORTFOLIO_GATE_ISSUE_NOT_CONFIGURED,
               "Portfolio Gate coordinator is not configured.",
               result,
               error_message));
        }

      if(portfolio_cycle_id==0 || cycle_start_time<=0)
        {
         return(
            Reject(
               safe_cycle,
               recovery_cycle,
               safe_time,
               FTS_PORTFOLIO_GATE_ISSUE_INVALID_CYCLE,
               "Portfolio cycle identity is invalid.",
               result,
               error_message));
        }

      if(!recovery_snapshot.IsCommitted() ||
         !recovery_snapshot.RecoveryGateOpen())
        {
         return(
            Reject(
               portfolio_cycle_id,
               recovery_cycle,
               cycle_start_time,
               FTS_PORTFOLIO_GATE_ISSUE_RECOVERY_NOT_COMMITTED,
               "Portfolio cycle cannot begin before Recovery commit.",
               result,
               error_message));
        }

      if(m_policy.close_downstream_on_new_cycle)
         ClosePortfolioAndDownstream();

      m_snapshot.active_portfolio_cycle_id=
         portfolio_cycle_id;

      m_snapshot.committed_portfolio_cycle_id=0;

      m_snapshot.recovery_cycle_id=
         recovery_snapshot.committed_recovery_cycle_id;

      m_snapshot.exposure_snapshot_id=0;

      m_snapshot.state=
         FTS_PORTFOLIO_GATE_STATE_CYCLE_ACTIVE;

      m_snapshot.last_issue=
         FTS_PORTFOLIO_GATE_ISSUE_NONE;

      m_snapshot.cycle_start_time=cycle_start_time;
      m_snapshot.exposure_snapshot_time=0;
      m_snapshot.commit_time=0;
      m_snapshot.invalidation_time=0;

      m_snapshot.recovery_gate_open=true;
      m_snapshot.cycle_active=true;
      m_snapshot.completion_committed=false;
      m_snapshot.invalidated=false;
      m_snapshot.gate_closure_required=true;

      m_snapshot.last_message=
         "Portfolio cycle started; Portfolio and downstream gates are closed.";

      m_snapshot.last_error="";
      m_snapshot.valid=true;

      return(
         BuildResult(
            portfolio_cycle_id,
            m_snapshot.recovery_cycle_id,
            0,
            cycle_start_time,
            FTS_PORTFOLIO_GATE_STATE_CYCLE_ACTIVE,
            FTS_PORTFOLIO_GATE_ISSUE_NONE,
            true,
            false,
            m_snapshot.last_message,
            "",
            result,
            error_message));
     }

   bool CommitPortfolioExposure(
      const SFTSPortfolioGateExposureSnapshot &exposure,
      const SFTSRecoveryGateSnapshot &recovery_snapshot,
      const datetime commit_time,
      SFTSPortfolioGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong safe_portfolio_cycle=
         exposure.portfolio_cycle_id==0 ?
         (m_snapshot.active_portfolio_cycle_id==0 ?
          1 : m_snapshot.active_portfolio_cycle_id) :
         exposure.portfolio_cycle_id;

      const ulong safe_recovery_cycle=
         exposure.recovery_cycle_id==0 ?
         (m_snapshot.recovery_cycle_id==0 ?
          1 : m_snapshot.recovery_cycle_id) :
         exposure.recovery_cycle_id;

      const datetime safe_time=
         commit_time<=0 ? TimeLocal() : commit_time;

      if(!m_configured)
        {
         return(
            Reject(
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_PORTFOLIO_GATE_ISSUE_NOT_CONFIGURED,
               "Portfolio Gate coordinator is not configured.",
               result,
               error_message));
        }

      if(!m_snapshot.cycle_active ||
         m_snapshot.active_portfolio_cycle_id==0)
        {
         return(
            Reject(
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_PORTFOLIO_GATE_ISSUE_INVALID_STATE,
               "No active Portfolio cycle is available.",
               result,
               error_message));
        }

      if(m_snapshot.invalidated)
        {
         return(
            Reject(
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_PORTFOLIO_GATE_ISSUE_CYCLE_INVALIDATED,
               "The active Portfolio cycle was invalidated.",
               result,
               error_message));
        }

      if(m_policy.reject_duplicate_commit &&
         m_snapshot.completion_committed)
        {
         return(
            Reject(
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_PORTFOLIO_GATE_ISSUE_DUPLICATE_COMMIT,
               "Portfolio exposure was already committed.",
               result,
               error_message));
        }

      if(commit_time<=0)
        {
         return(
            Reject(
               safe_portfolio_cycle,
               safe_recovery_cycle,
               safe_time,
               FTS_PORTFOLIO_GATE_ISSUE_COMMIT_TIME_INVALID,
               "Portfolio commit time is invalid.",
               result,
               error_message));
        }

      ENUM_FTS_PORTFOLIO_GATE_ISSUE validation_issue=
         FTS_PORTFOLIO_GATE_ISSUE_NONE;

      string validation_message="";

      if(!ValidateExposure(
            exposure,
            recovery_snapshot,
            commit_time,
            validation_issue,
            validation_message))
        {
         return(
            Reject(
               safe_portfolio_cycle,
               safe_recovery_cycle,
               commit_time,
               validation_issue,
               validation_message,
               result,
               error_message));
        }

      ClosePortfolioAndDownstream();

      m_snapshot.recovery_gate_open=true;
      m_snapshot.portfolio_gate_open=true;
      m_snapshot.lifecycle_evaluation_eligible=true;

      m_snapshot.committed_portfolio_cycle_id=
         exposure.portfolio_cycle_id;

      m_snapshot.recovery_cycle_id=
         exposure.recovery_cycle_id;

      m_snapshot.exposure_snapshot_id=
         exposure.snapshot_id;

      m_snapshot.state=
         FTS_PORTFOLIO_GATE_STATE_COMMITTED;

      m_snapshot.last_issue=
         FTS_PORTFOLIO_GATE_ISSUE_NONE;

      m_snapshot.exposure_snapshot_time=
         exposure.snapshot_time;

      m_snapshot.commit_time=commit_time;
      m_snapshot.invalidation_time=0;

      m_snapshot.cycle_active=true;
      m_snapshot.completion_committed=true;
      m_snapshot.invalidated=false;
      m_snapshot.gate_closure_required=false;

      m_snapshot.last_message=
         "Portfolio exposure reconciled and Portfolio Gate committed.";

      m_snapshot.last_error="";
      m_snapshot.valid=true;

      return(
         BuildResult(
            exposure.portfolio_cycle_id,
            exposure.recovery_cycle_id,
            exposure.snapshot_id,
            commit_time,
            FTS_PORTFOLIO_GATE_STATE_COMMITTED,
            FTS_PORTFOLIO_GATE_ISSUE_NONE,
            true,
            true,
            m_snapshot.last_message,
            "",
            result,
            error_message));
     }

   bool InvalidatePortfolioCommit(
      const ulong portfolio_cycle_id,
      const datetime invalidation_time,
      const string reason,
      SFTSPortfolioGateCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      const ulong recovery_cycle=
         m_snapshot.recovery_cycle_id==0 ?
         1 : m_snapshot.recovery_cycle_id;

      if(!m_configured)
        {
         return(
            Reject(
               portfolio_cycle_id==0 ? 1 : portfolio_cycle_id,
               recovery_cycle,
               invalidation_time<=0 ? TimeLocal() : invalidation_time,
               FTS_PORTFOLIO_GATE_ISSUE_NOT_CONFIGURED,
               "Portfolio Gate coordinator is not configured.",
               result,
               error_message));
        }

      if(portfolio_cycle_id==0 ||
         portfolio_cycle_id!=
            m_snapshot.active_portfolio_cycle_id)
        {
         return(
            Reject(
               portfolio_cycle_id==0 ? 1 : portfolio_cycle_id,
               recovery_cycle,
               invalidation_time<=0 ? TimeLocal() : invalidation_time,
               FTS_PORTFOLIO_GATE_ISSUE_STALE_CYCLE,
               "Portfolio invalidation references a non-active cycle.",
               result,
               error_message));
        }

      if(invalidation_time<=0)
        {
         return(
            Reject(
               portfolio_cycle_id,
               recovery_cycle,
               TimeLocal(),
               FTS_PORTFOLIO_GATE_ISSUE_COMMIT_TIME_INVALID,
               "Portfolio invalidation time is invalid.",
               result,
               error_message));
        }

      if(m_policy.close_downstream_on_invalidation)
         ClosePortfolioAndDownstream();

      m_snapshot.state=
         FTS_PORTFOLIO_GATE_STATE_INVALIDATED;

      m_snapshot.last_issue=
         FTS_PORTFOLIO_GATE_ISSUE_EXPLICIT_INVALIDATION;

      m_snapshot.committed_portfolio_cycle_id=0;
      m_snapshot.exposure_snapshot_id=0;
      m_snapshot.commit_time=0;
      m_snapshot.invalidation_time=invalidation_time;

      m_snapshot.cycle_active=false;
      m_snapshot.completion_committed=false;
      m_snapshot.invalidated=true;
      m_snapshot.gate_closure_required=true;

      m_snapshot.last_message=
         FTSPortfolioGateTrimText(
            reason,
            FTS_PORTFOLIO_GATE_MAX_TEXT_LENGTH);

      if(StringLen(m_snapshot.last_message)==0)
         m_snapshot.last_message=
            "Portfolio authority was explicitly invalidated.";

      m_snapshot.last_error="EXPLICIT_INVALIDATION";
      m_snapshot.valid=true;

      return(
         BuildResult(
            portfolio_cycle_id,
            recovery_cycle,
            0,
            invalidation_time,
            FTS_PORTFOLIO_GATE_STATE_INVALIDATED,
            FTS_PORTFOLIO_GATE_ISSUE_EXPLICIT_INVALIDATION,
            true,
            false,
            m_snapshot.last_message,
            m_snapshot.last_error,
            result,
            error_message));
     }

   bool Snapshot(
      const datetime snapshot_time,
      SFTSPortfolioGateSnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();
      error_message="";

      if(!m_configured)
        {
         error_message=
            "Portfolio Gate coordinator is not configured.";

         return(false);
        }

      if(snapshot_time<=0)
        {
         error_message=
            "Portfolio Gate snapshot time is invalid.";

         return(false);
        }

      CopySnapshot(snapshot_time,snapshot);

      return(snapshot.Validate(error_message));
     }

   bool PortfolioGateOpen() const
     {
      return(m_snapshot.PortfolioGateOpen());
     }

   bool LifecycleEvaluationEligible() const
     {
      return(m_snapshot.LifecycleEvaluationEligible());
     }

   bool IsCommitted() const
     {
      return(m_snapshot.IsCommitted());
     }

   bool RequiresGateClosure() const
     {
      return(m_snapshot.RequiresGateClosure());
     }

   ulong ActivePortfolioCycleId() const
     {
      return(m_snapshot.active_portfolio_cycle_id);
     }

   ulong CommittedPortfolioCycleId() const
     {
      return(m_snapshot.committed_portfolio_cycle_id);
     }

   ENUM_FTS_PORTFOLIO_GATE_STATE State() const
     {
      return(m_snapshot.state);
     }
  };

#endif // FTS_PORTFOLIO_GATE_COMMIT_COORDINATOR_MQH