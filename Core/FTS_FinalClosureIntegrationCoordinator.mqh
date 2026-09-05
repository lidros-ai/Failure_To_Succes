//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_FinalClosureIntegrationCoordinator.mqh              |
//+------------------------------------------------------------------+
#ifndef FTS_FINAL_CLOSURE_INTEGRATION_COORDINATOR_MQH
#define FTS_FINAL_CLOSURE_INTEGRATION_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_TradePlanPersistence.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>
#include <Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh>
#include <Failure_To_Success/Portfolio/FTS_PortfolioEngine.mqh>
#include <Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh>

#define FTS_FINAL_CLOSE_SCHEMA_VERSION 26056
#define FTS_FINAL_CLOSE_VOLUME_EPSILON 0.00000001
#define FTS_FINAL_CLOSE_PRICE_EPSILON  0.00000001

enum ENUM_FTS_FINAL_CLOSE_STATE
  {
   FTS_FINAL_CLOSE_STATE_CREATED=0,
   FTS_FINAL_CLOSE_STATE_CONFIGURED,
   FTS_FINAL_CLOSE_STATE_CYCLE_ACTIVE,
   FTS_FINAL_CLOSE_STATE_VALIDATED,
   FTS_FINAL_CLOSE_STATE_PERSISTED,
   FTS_FINAL_CLOSE_STATE_LIFECYCLE_DONE,
   FTS_FINAL_CLOSE_STATE_PORTFOLIO_DONE,
   FTS_FINAL_CLOSE_STATE_RECOVERY_READY,
   FTS_FINAL_CLOSE_STATE_ANALYTICS_DONE,
   FTS_FINAL_CLOSE_STATE_COMPLETE,
   FTS_FINAL_CLOSE_STATE_PARTIAL_COMMIT,
   FTS_FINAL_CLOSE_STATE_INVALIDATED,
   FTS_FINAL_CLOSE_STATE_REJECTED,
   FTS_FINAL_CLOSE_STATE_FAILED
  };

enum ENUM_FTS_FINAL_CLOSE_ISSUE
  {
   FTS_FINAL_CLOSE_ISSUE_NONE=0,
   FTS_FINAL_CLOSE_ISSUE_NOT_CONFIGURED,
   FTS_FINAL_CLOSE_ISSUE_INVALID_POLICY,
   FTS_FINAL_CLOSE_ISSUE_INVALID_STATE,
   FTS_FINAL_CLOSE_ISSUE_INVALID_CYCLE,
   FTS_FINAL_CLOSE_ISSUE_STALE_CYCLE,
   FTS_FINAL_CLOSE_ISSUE_INVALID_EVIDENCE,
   FTS_FINAL_CLOSE_ISSUE_INVALID_POSITION,
   FTS_FINAL_CLOSE_ISSUE_INVALID_RECORD,
   FTS_FINAL_CLOSE_ISSUE_INVALID_LIFECYCLE,
   FTS_FINAL_CLOSE_ISSUE_INVALID_PORTFOLIO,
   FTS_FINAL_CLOSE_ISSUE_IDENTITY_MISMATCH,
   FTS_FINAL_CLOSE_ISSUE_SYMBOL_MISMATCH,
   FTS_FINAL_CLOSE_ISSUE_DEAL_DIRECTION_INVALID,
   FTS_FINAL_CLOSE_ISSUE_POSITION_STILL_OPEN,
   FTS_FINAL_CLOSE_ISSUE_VOLUME_MISMATCH,
   FTS_FINAL_CLOSE_ISSUE_STALE_CONFIRMATION,
   FTS_FINAL_CLOSE_ISSUE_DUPLICATE_CLOSE,
   FTS_FINAL_CLOSE_ISSUE_PERSISTENCE_FAILED,
   FTS_FINAL_CLOSE_ISSUE_LIFECYCLE_FAILED,
   FTS_FINAL_CLOSE_ISSUE_PORTFOLIO_FAILED,
   FTS_FINAL_CLOSE_ISSUE_RECOVERY_HANDOFF_FAILED,
   FTS_FINAL_CLOSE_ISSUE_ANALYTICS_WARNING,
   FTS_FINAL_CLOSE_ISSUE_JOURNAL_WARNING,
   FTS_FINAL_CLOSE_ISSUE_DASHBOARD_WARNING,
   FTS_FINAL_CLOSE_ISSUE_PARTIAL_COMMIT,
   FTS_FINAL_CLOSE_ISSUE_EXPLICIT_INVALIDATION,
   FTS_FINAL_CLOSE_ISSUE_INTERNAL_FAILURE
  };

enum ENUM_FTS_FINAL_CLOSE_CLASS
  {
   FTS_FINAL_CLOSE_CLASS_NONE=0,
   FTS_FINAL_CLOSE_CLASS_TAKE_PROFIT,
   FTS_FINAL_CLOSE_CLASS_STOP_LOSS,
   FTS_FINAL_CLOSE_CLASS_BREAK_EVEN,
   FTS_FINAL_CLOSE_CLASS_TRAILING_STOP,
   FTS_FINAL_CLOSE_CLASS_STRATEGY_EXIT,
   FTS_FINAL_CLOSE_CLASS_MANUAL_EXIT,
   FTS_FINAL_CLOSE_CLASS_STOP_OUT,
   FTS_FINAL_CLOSE_CLASS_CLOSE_BY,
   FTS_FINAL_CLOSE_CLASS_OTHER_CONFIRMED
  };

string FTSFinalCloseStateToString(const ENUM_FTS_FINAL_CLOSE_STATE state)
  {
   switch(state)
     {
      case FTS_FINAL_CLOSE_STATE_CREATED:        return("CREATED");
      case FTS_FINAL_CLOSE_STATE_CONFIGURED:     return("CONFIGURED");
      case FTS_FINAL_CLOSE_STATE_CYCLE_ACTIVE:   return("CYCLE_ACTIVE");
      case FTS_FINAL_CLOSE_STATE_VALIDATED:      return("VALIDATED");
      case FTS_FINAL_CLOSE_STATE_PERSISTED:      return("PERSISTED");
      case FTS_FINAL_CLOSE_STATE_LIFECYCLE_DONE: return("LIFECYCLE_DONE");
      case FTS_FINAL_CLOSE_STATE_PORTFOLIO_DONE: return("PORTFOLIO_DONE");
      case FTS_FINAL_CLOSE_STATE_RECOVERY_READY: return("RECOVERY_READY");
      case FTS_FINAL_CLOSE_STATE_ANALYTICS_DONE: return("ANALYTICS_DONE");
      case FTS_FINAL_CLOSE_STATE_COMPLETE:       return("COMPLETE");
      case FTS_FINAL_CLOSE_STATE_PARTIAL_COMMIT: return("PARTIAL_COMMIT");
      case FTS_FINAL_CLOSE_STATE_INVALIDATED:    return("INVALIDATED");
      case FTS_FINAL_CLOSE_STATE_REJECTED:       return("REJECTED");
      case FTS_FINAL_CLOSE_STATE_FAILED:         return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSFinalCloseIssueToString(const ENUM_FTS_FINAL_CLOSE_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_FINAL_CLOSE_ISSUE_NONE:                    return("NONE");
      case FTS_FINAL_CLOSE_ISSUE_NOT_CONFIGURED:          return("NOT_CONFIGURED");
      case FTS_FINAL_CLOSE_ISSUE_INVALID_POLICY:          return("INVALID_POLICY");
      case FTS_FINAL_CLOSE_ISSUE_INVALID_STATE:           return("INVALID_STATE");
      case FTS_FINAL_CLOSE_ISSUE_INVALID_CYCLE:           return("INVALID_CYCLE");
      case FTS_FINAL_CLOSE_ISSUE_STALE_CYCLE:             return("STALE_CYCLE");
      case FTS_FINAL_CLOSE_ISSUE_INVALID_EVIDENCE:        return("INVALID_EVIDENCE");
      case FTS_FINAL_CLOSE_ISSUE_INVALID_POSITION:        return("INVALID_POSITION");
      case FTS_FINAL_CLOSE_ISSUE_INVALID_RECORD:          return("INVALID_RECORD");
      case FTS_FINAL_CLOSE_ISSUE_INVALID_LIFECYCLE:       return("INVALID_LIFECYCLE");
      case FTS_FINAL_CLOSE_ISSUE_INVALID_PORTFOLIO:       return("INVALID_PORTFOLIO");
      case FTS_FINAL_CLOSE_ISSUE_IDENTITY_MISMATCH:       return("IDENTITY_MISMATCH");
      case FTS_FINAL_CLOSE_ISSUE_SYMBOL_MISMATCH:         return("SYMBOL_MISMATCH");
      case FTS_FINAL_CLOSE_ISSUE_DEAL_DIRECTION_INVALID: return("DEAL_DIRECTION_INVALID");
      case FTS_FINAL_CLOSE_ISSUE_POSITION_STILL_OPEN:     return("POSITION_STILL_OPEN");
      case FTS_FINAL_CLOSE_ISSUE_VOLUME_MISMATCH:         return("VOLUME_MISMATCH");
      case FTS_FINAL_CLOSE_ISSUE_STALE_CONFIRMATION:      return("STALE_CONFIRMATION");
      case FTS_FINAL_CLOSE_ISSUE_DUPLICATE_CLOSE:         return("DUPLICATE_CLOSE");
      case FTS_FINAL_CLOSE_ISSUE_PERSISTENCE_FAILED:      return("PERSISTENCE_FAILED");
      case FTS_FINAL_CLOSE_ISSUE_LIFECYCLE_FAILED:        return("LIFECYCLE_FAILED");
      case FTS_FINAL_CLOSE_ISSUE_PORTFOLIO_FAILED:        return("PORTFOLIO_FAILED");
      case FTS_FINAL_CLOSE_ISSUE_RECOVERY_HANDOFF_FAILED: return("RECOVERY_HANDOFF_FAILED");
      case FTS_FINAL_CLOSE_ISSUE_ANALYTICS_WARNING:       return("ANALYTICS_WARNING");
      case FTS_FINAL_CLOSE_ISSUE_JOURNAL_WARNING:         return("JOURNAL_WARNING");
      case FTS_FINAL_CLOSE_ISSUE_DASHBOARD_WARNING:       return("DASHBOARD_WARNING");
      case FTS_FINAL_CLOSE_ISSUE_PARTIAL_COMMIT:          return("PARTIAL_COMMIT");
      case FTS_FINAL_CLOSE_ISSUE_EXPLICIT_INVALIDATION:   return("EXPLICIT_INVALIDATION");
      case FTS_FINAL_CLOSE_ISSUE_INTERNAL_FAILURE:        return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

struct SFTSFinalBrokerClosureEvidence
  {
   ulong closing_deal_ticket;
   ulong closing_order_ticket;
   ulong position_ticket;
   ulong position_identifier;

   string symbol;
   ENUM_DEAL_ENTRY deal_entry;
   ENUM_DEAL_TYPE deal_type;
   ENUM_DEAL_REASON deal_reason;

   double closed_volume;
   double close_price;
   double gross_profit;
   double commission;
   double swap;
   double fee;

   datetime deal_time;
   datetime broker_snapshot_time;

   bool history_selected;
   bool position_link_confirmed;
   bool broker_position_exists;
   double residual_broker_volume;
   bool broker_confirmed;
   bool valid;

   string broker_comment;
   string error_message;

   void Reset()
     {
      closing_deal_ticket=0;
      closing_order_ticket=0;
      position_ticket=0;
      position_identifier=0;
      symbol="";
      deal_entry=DEAL_ENTRY_IN;
      deal_type=DEAL_TYPE_BUY;
      deal_reason=DEAL_REASON_CLIENT;
      closed_volume=0.0;
      close_price=0.0;
      gross_profit=0.0;
      commission=0.0;
      swap=0.0;
      fee=0.0;
      deal_time=0;
      broker_snapshot_time=0;
      history_selected=false;
      position_link_confirmed=false;
      broker_position_exists=true;
      residual_broker_volume=0.0;
      broker_confirmed=false;
      valid=false;
      broker_comment="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error="Final closure evidence is not marked valid.";
         return(false);
        }

      if(closing_deal_ticket==0 || closing_order_ticket==0 ||
         position_ticket==0 || StringLen(symbol)==0 ||
         closed_volume<=0.0 || close_price<=0.0 ||
         deal_time<=0 || broker_snapshot_time<=0)
        {
         validation_error="Final closure evidence identity or values are invalid.";
         return(false);
        }

      if(deal_entry!=DEAL_ENTRY_OUT && deal_entry!=DEAL_ENTRY_OUT_BY)
        {
         validation_error="Final closure deal is not an exit deal.";
         return(false);
        }

      if(!history_selected || !position_link_confirmed || !broker_confirmed)
        {
         validation_error="Final closure lacks broker-history confirmation.";
         return(false);
        }

      if(broker_position_exists &&
         residual_broker_volume>FTS_FINAL_CLOSE_VOLUME_EPSILON)
        {
         validation_error="Broker position still has residual volume.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSFinalClosurePolicy
  {
   double volume_tolerance;
   double price_tolerance;
   uint maximum_confirmation_age_seconds;

   bool require_valid_evidence;
   bool require_zero_broker_exposure;
   bool require_exact_identity;
   bool require_persistence_commit;
   bool require_lifecycle_completion;
   bool require_portfolio_completion;
   bool require_recovery_handoff;
   bool analytics_failure_is_warning;
   bool journal_failure_is_warning;
   bool dashboard_failure_is_warning;
   bool reject_duplicate_close;
   bool require_recovery_on_partial_commit;
   bool valid;

   void Reset()
     {
      volume_tolerance=FTS_FINAL_CLOSE_VOLUME_EPSILON;
      price_tolerance=FTS_FINAL_CLOSE_PRICE_EPSILON;
      maximum_confirmation_age_seconds=30;
      require_valid_evidence=true;
      require_zero_broker_exposure=true;
      require_exact_identity=true;
      require_persistence_commit=true;
      require_lifecycle_completion=true;
      require_portfolio_completion=true;
      require_recovery_handoff=true;
      analytics_failure_is_warning=true;
      journal_failure_is_warning=true;
      dashboard_failure_is_warning=true;
      reject_duplicate_close=true;
      require_recovery_on_partial_commit=true;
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
         validation_error="Final closure policy is not marked valid.";
         return(false);
        }

      if(volume_tolerance<0.0 || price_tolerance<0.0 ||
         maximum_confirmation_age_seconds==0)
        {
         validation_error="Final closure policy numeric values are invalid.";
         return(false);
        }

      if(!require_valid_evidence || !require_zero_broker_exposure ||
         !require_exact_identity || !require_persistence_commit ||
         !require_lifecycle_completion || !require_portfolio_completion ||
         !require_recovery_handoff || !analytics_failure_is_warning ||
         !journal_failure_is_warning || !dashboard_failure_is_warning ||
         !reject_duplicate_close || !require_recovery_on_partial_commit)
        {
         validation_error="Final closure policy weakens mandatory controls.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSFinalClosureRecoveryUpdate
  {
   ulong update_id;
   ulong persistence_record_id;
   ulong lifecycle_id;
   ulong position_ticket;
   ulong closing_deal_ticket;
   datetime closure_time;
   string symbol;
   bool expected_live_position_removed;
   bool durable_closed_record_retained;
   bool reconciliation_required;
   bool recovery_gate_must_remain_closed;
   bool valid;
   string message;

   void Reset()
     {
      update_id=0;
      persistence_record_id=0;
      lifecycle_id=0;
      position_ticket=0;
      closing_deal_ticket=0;
      closure_time=0;
      symbol="";
      expected_live_position_removed=false;
      durable_closed_record_retained=false;
      reconciliation_required=true;
      recovery_gate_must_remain_closed=true;
      valid=false;
      message="";
     }
  };

struct SFTSFinalClosureDashboardStatus
  {
   ulong position_ticket;
   string symbol;
   string status_text;
   string direction_text;
   double entry_price;
   double exit_price;
   double initial_volume;
   double closed_volume;
   double net_profit;
   double realized_r_multiple;
   string closure_reason;
   datetime close_time;
   bool tp1_completed;
   bool tp2_completed;
   bool tp3_completed;
   bool break_even_applied;
   bool trailing_stop_applied;
   bool valid;

   void Reset()
     {
      position_ticket=0;
      symbol="";
      status_text="";
      direction_text="";
      entry_price=0.0;
      exit_price=0.0;
      initial_volume=0.0;
      closed_volume=0.0;
      net_profit=0.0;
      realized_r_multiple=0.0;
      closure_reason="";
      close_time=0;
      tp1_completed=false;
      tp2_completed=false;
      tp3_completed=false;
      break_even_applied=false;
      trailing_stop_applied=false;
      valid=false;
     }
  };

struct SFTSFinalClosureJournalRecord
  {
   ulong operation_id;
   ulong position_ticket;
   ulong lifecycle_id;
   ulong persistence_record_id;
   ulong opening_order_ticket;
   ulong opening_deal_ticket;
   ulong closing_order_ticket;
   ulong closing_deal_ticket;
   double entry_price;
   double exit_price;
   double initial_volume;
   double closed_volume;
   double gross_profit;
   double commission;
   double swap;
   double fee;
   double net_profit;
   double realized_r_multiple;
   ENUM_FTS_FINAL_CLOSE_CLASS close_class;
   datetime close_time;
   bool persistence_committed;
   bool lifecycle_completed;
   bool portfolio_completed;
   bool recovery_update_ready;
   bool analytics_published;
   bool dashboard_published;
   bool recovery_required;
   bool valid;
   string message;

   void Reset()
     {
      operation_id=0;
      position_ticket=0;
      lifecycle_id=0;
      persistence_record_id=0;
      opening_order_ticket=0;
      opening_deal_ticket=0;
      closing_order_ticket=0;
      closing_deal_ticket=0;
      entry_price=0.0;
      exit_price=0.0;
      initial_volume=0.0;
      closed_volume=0.0;
      gross_profit=0.0;
      commission=0.0;
      swap=0.0;
      fee=0.0;
      net_profit=0.0;
      realized_r_multiple=0.0;
      close_class=FTS_FINAL_CLOSE_CLASS_NONE;
      close_time=0;
      persistence_committed=false;
      lifecycle_completed=false;
      portfolio_completed=false;
      recovery_update_ready=false;
      analytics_published=false;
      dashboard_published=false;
      recovery_required=false;
      valid=false;
      message="";
     }
  };

struct SFTSFinalClosureResult
  {
   int schema_version;
   ulong operation_id;
   ulong cycle_id;
   ENUM_FTS_FINAL_CLOSE_STATE state;
   ENUM_FTS_FINAL_CLOSE_ISSUE issue;
   datetime operation_time;

   bool accepted;
   bool closure_completed;
   bool persistence_committed;
   bool lifecycle_completed;
   bool portfolio_completed;
   bool recovery_update_ready;
   bool analytics_published;
   bool statistics_updated;
   bool journal_published;
   bool dashboard_published;
   bool warning_present;
   bool partial_commit;
   bool recovery_required;
   bool broker_operation_performed;
   bool trading_authority_enabled;
   bool valid;

   string message;
   string error_message;

   SFTSPersistedTradePlanRecord persisted_record;
   SFTSTradeLifecycle lifecycle;
   SFTSPortfolioPosition portfolio_position;
   SFTSAnalyticsTradeSample analytics_sample;
   SFTSAnalyticsRegistryOperationResult analytics_result;
   SFTSFinalClosureRecoveryUpdate recovery_update;
   SFTSFinalClosureJournalRecord journal_record;
   SFTSFinalClosureDashboardStatus dashboard_status;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_FINAL_CLOSE_SCHEMA_VERSION;
      operation_id=0;
      cycle_id=0;
      state=FTS_FINAL_CLOSE_STATE_CREATED;
      issue=FTS_FINAL_CLOSE_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      closure_completed=false;
      persistence_committed=false;
      lifecycle_completed=false;
      portfolio_completed=false;
      recovery_update_ready=false;
      analytics_published=false;
      statistics_updated=false;
      journal_published=false;
      dashboard_published=false;
      warning_present=false;
      partial_commit=false;
      recovery_required=false;
      broker_operation_performed=false;
      trading_authority_enabled=false;
      valid=false;
      message="";
      error_message="";
      persisted_record.Reset();
      lifecycle.Reset();
      portfolio_position.Reset();
      analytics_sample.Reset();
      analytics_result.Reset();
      recovery_update.Reset();
      journal_record.Reset();
      dashboard_status.Reset();
      operation_result.Reset();
     }

   bool IsComplete() const
     {
      return(valid && accepted && closure_completed &&
             persistence_committed && lifecycle_completed &&
             portfolio_completed && recovery_update_ready &&
             !partial_commit && !recovery_required &&
             !broker_operation_performed && !trading_authority_enabled &&
             state==FTS_FINAL_CLOSE_STATE_COMPLETE);
     }
  };

class CFTSFinalClosureIntegrationCoordinator
  {
private:
   SFTSFinalClosurePolicy m_policy;
   CFTSTradePlanPersistenceRepository *m_persistence;
   CFTSTradeLifecycleRegistrationCoordinator *m_lifecycle_registry;
   CFTSPortfolioEngine *m_portfolio;
   CFTSAnalyticsEngine *m_analytics;

   ENUM_FTS_FINAL_CLOSE_STATE m_state;
   ulong m_cycle_id;
   ulong m_next_operation_id;
   ulong m_next_recovery_update_id;
   ulong m_processed_closing_deals[];

   bool m_configured;
   bool m_cycle_active;
   bool m_invalidated;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0) m_next_operation_id=1;
      const ulong value=m_next_operation_id++;
      if(m_next_operation_id==0) m_next_operation_id=1;
      return(value);
     }

   ulong NextRecoveryUpdateId()
     {
      if(m_next_recovery_update_id==0) m_next_recovery_update_id=1;
      const ulong value=m_next_recovery_update_id++;
      if(m_next_recovery_update_id==0) m_next_recovery_update_id=1;
      return(value);
     }

   bool ClosingDealProcessed(const ulong ticket) const
     {
      for(int i=0;i<ArraySize(m_processed_closing_deals);i++)
         if(m_processed_closing_deals[i]==ticket) return(true);
      return(false);
     }

   bool AppendClosingDeal(const ulong ticket)
     {
      const int size=ArraySize(m_processed_closing_deals)+1;
      if(ArrayResize(m_processed_closing_deals,size)!=size) return(false);
      m_processed_closing_deals[size-1]=ticket;
      return(true);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_FINAL_CLOSE_ISSUE issue,
                       const datetime operation_time,
                       const string message,
                       SFTSOperationResult &operation_result,
                       string &error_message)
     {
      operation_result.Reset();
      error_message="";
      string local_error="";

      if(success)
        {
         const bool built=FTSBuildCoreCommittedResult(
            operation_id,m_cycle_id,0,m_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,0,message,operation_result,local_error);
         if(!built) error_message=local_error;
         return(built);
        }

      const bool built=FTSBuildSafetyRejectionResult(
         operation_id,m_cycle_id,0,m_cycle_id,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         operation_time,0,(int)issue,
         "final_closure_integration",
         message,operation_result,local_error);

      if(!built) error_message=local_error;
      return(built);
     }

   bool Reject(const datetime operation_time,
               const ENUM_FTS_FINAL_CLOSE_ISSUE issue,
               const string message,
               SFTSFinalClosureResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_FINAL_CLOSE_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.cycle_id=(m_cycle_id==0 ? 1 : m_cycle_id);
      result.state=FTS_FINAL_CLOSE_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time>0 ? operation_time : TimeLocal());
      result.message=message;
      result.error_message=FTSFinalCloseIssueToString(issue);

      if(!BuildOperation(result.operation_id,false,issue,
                         result.operation_time,message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool PartialCommit(const datetime operation_time,
                      const ENUM_FTS_FINAL_CLOSE_ISSUE issue,
                      const string message,
                      SFTSFinalClosureResult &result,
                      string &error_message)
     {
      m_state=FTS_FINAL_CLOSE_STATE_PARTIAL_COMMIT;
      result.state=FTS_FINAL_CLOSE_STATE_PARTIAL_COMMIT;
      result.issue=issue;
      result.operation_time=operation_time;
      result.accepted=false;
      result.partial_commit=true;
      result.recovery_required=m_policy.require_recovery_on_partial_commit;
      result.message=message;
      result.error_message=FTSFinalCloseIssueToString(issue);

      if(!BuildOperation(result.operation_id,false,issue,
                         operation_time,message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool ClosingDirectionValid(const ENUM_FTS_POSITION_DIRECTION direction,
                              const ENUM_DEAL_TYPE deal_type) const
     {
      if(direction==FTS_POSITION_DIRECTION_BUY)
         return(deal_type==DEAL_TYPE_SELL);
      if(direction==FTS_POSITION_DIRECTION_SELL)
         return(deal_type==DEAL_TYPE_BUY);
      return(false);
     }

   ENUM_FTS_FINAL_CLOSE_CLASS ClassifyClosure(
      const SFTSManagedPosition &position,
      const SFTSPersistedTradePlanRecord &record,
      const SFTSFinalBrokerClosureEvidence &evidence) const
     {
      if(evidence.deal_entry==DEAL_ENTRY_OUT_BY)
         return(FTS_FINAL_CLOSE_CLASS_CLOSE_BY);

      if(evidence.deal_reason==DEAL_REASON_SO)
         return(FTS_FINAL_CLOSE_CLASS_STOP_OUT);

      if(evidence.deal_reason==DEAL_REASON_TP)
         return(FTS_FINAL_CLOSE_CLASS_TAKE_PROFIT);

      if(evidence.deal_reason==DEAL_REASON_SL)
        {
         if(position.trailing_state==FTS_TRAILING_APPLIED)
            return(FTS_FINAL_CLOSE_CLASS_TRAILING_STOP);

         if(position.break_even_state==FTS_BREAK_EVEN_APPLIED)
            return(FTS_FINAL_CLOSE_CLASS_BREAK_EVEN);

         return(FTS_FINAL_CLOSE_CLASS_STOP_LOSS);
        }

      if(evidence.deal_reason==DEAL_REASON_CLIENT ||
         evidence.deal_reason==DEAL_REASON_MOBILE ||
         evidence.deal_reason==DEAL_REASON_WEB)
         return(FTS_FINAL_CLOSE_CLASS_MANUAL_EXIT);

      if(evidence.deal_reason==DEAL_REASON_EXPERT)
         return(FTS_FINAL_CLOSE_CLASS_STRATEGY_EXIT);

      if(record.targets[2].state==FTS_PERSISTED_TARGET_STATE_COMPLETED)
         return(FTS_FINAL_CLOSE_CLASS_TAKE_PROFIT);

      return(FTS_FINAL_CLOSE_CLASS_OTHER_CONFIRMED);
     }

   ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS MapLifecycleCloseClass(
      const ENUM_FTS_FINAL_CLOSE_CLASS close_class) const
     {
      switch(close_class)
        {
         case FTS_FINAL_CLOSE_CLASS_TAKE_PROFIT:
            return(FTS_TRADE_LIFECYCLE_CLOSE_TAKE_PROFIT);
         case FTS_FINAL_CLOSE_CLASS_STOP_LOSS:
         case FTS_FINAL_CLOSE_CLASS_BREAK_EVEN:
         case FTS_FINAL_CLOSE_CLASS_TRAILING_STOP:
            return(FTS_TRADE_LIFECYCLE_CLOSE_STOP_LOSS);
         case FTS_FINAL_CLOSE_CLASS_MANUAL_EXIT:
            return(FTS_TRADE_LIFECYCLE_CLOSE_MANUAL);
         case FTS_FINAL_CLOSE_CLASS_STOP_OUT:
            return(FTS_TRADE_LIFECYCLE_CLOSE_MARGIN);
         case FTS_FINAL_CLOSE_CLASS_STRATEGY_EXIT:
            return(FTS_TRADE_LIFECYCLE_CLOSE_EMERGENCY_RISK);
         case FTS_FINAL_CLOSE_CLASS_CLOSE_BY:
         case FTS_FINAL_CLOSE_CLASS_OTHER_CONFIRMED:
            return(FTS_TRADE_LIFECYCLE_CLOSE_BROKER);
         default:
            return(FTS_TRADE_LIFECYCLE_CLOSE_UNKNOWN);
        }
     }

   ENUM_FTS_ANALYTICS_TRADE_OUTCOME AnalyticsOutcome(
      const double net_profit) const
     {
      if(net_profit>FTS_FINAL_CLOSE_PRICE_EPSILON)
         return(FTS_ANALYTICS_TRADE_OUTCOME_WIN);
      if(net_profit<-FTS_FINAL_CLOSE_PRICE_EPSILON)
         return(FTS_ANALYTICS_TRADE_OUTCOME_LOSS);
      return(FTS_ANALYTICS_TRADE_OUTCOME_BREAK_EVEN);
     }

public:
   CFTSFinalClosureIntegrationCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_persistence=NULL;
      m_lifecycle_registry=NULL;
      m_portfolio=NULL;
      m_analytics=NULL;
      m_state=FTS_FINAL_CLOSE_STATE_CREATED;
      m_cycle_id=0;
      m_next_operation_id=1;
      m_next_recovery_update_id=1;
      ArrayResize(m_processed_closing_deals,0);
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
     }

   bool Configure(
      CFTSTradePlanPersistenceRepository *persistence_repository,
      CFTSTradeLifecycleRegistrationCoordinator *lifecycle_registry,
      CFTSPortfolioEngine *portfolio_engine,
      CFTSAnalyticsEngine *analytics_engine,
      const SFTSFinalClosurePolicy &policy,
      string &error_message)
     {
      error_message="";
      string validation_error="";

      if(!policy.Validate(validation_error))
        {
         m_state=FTS_FINAL_CLOSE_STATE_FAILED;
         error_message=validation_error;
         return(false);
        }

      if(persistence_repository==NULL || lifecycle_registry==NULL ||
         portfolio_engine==NULL || analytics_engine==NULL)
        {
         m_state=FTS_FINAL_CLOSE_STATE_FAILED;
         error_message="Final closure coordinator received a null dependency.";
         return(false);
        }

      m_policy=policy;
      m_persistence=persistence_repository;
      m_lifecycle_registry=lifecycle_registry;
      m_portfolio=portfolio_engine;
      m_analytics=analytics_engine;
      m_configured=true;
      m_state=FTS_FINAL_CLOSE_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong cycle_id,
                   const datetime cycle_start_time,
                   SFTSFinalClosureResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(cycle_start_time,
                       FTS_FINAL_CLOSE_ISSUE_NOT_CONFIGURED,
                       "Final closure coordinator is not configured.",
                       result,error_message));

      if(cycle_id==0 || cycle_start_time<=0)
         return(Reject(cycle_start_time,
                       FTS_FINAL_CLOSE_ISSUE_INVALID_CYCLE,
                       "Final closure cycle identity is invalid.",
                       result,error_message));

      m_cycle_id=cycle_id;
      m_cycle_active=true;
      m_invalidated=false;
      m_state=FTS_FINAL_CLOSE_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_FINAL_CLOSE_STATE_CYCLE_ACTIVE;
      result.issue=FTS_FINAL_CLOSE_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.message="Final closure integration cycle started.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         cycle_start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool FinalizeConfirmedClosure(
      SFTSManagedPosition &managed_position,
      SFTSPersistedTradePlanRecord &persisted_record,
      SFTSTradeLifecycle &lifecycle,
      SFTSPortfolioPosition &portfolio_position,
      const SFTSFinalBrokerClosureEvidence &evidence,
      const datetime completion_time,
      SFTSFinalClosureResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_NOT_CONFIGURED,
                       "Final closure coordinator is not configured.",
                       result,error_message));

      if(!m_cycle_active || m_invalidated)
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_INVALID_STATE,
                       "No active final closure cycle exists.",
                       result,error_message));

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.operation_time=completion_time;

      string validation_error="";

      if(!evidence.Validate(validation_error))
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_INVALID_EVIDENCE,
                       "Final broker closure evidence is invalid: "+validation_error,
                       result,error_message));

      SFTSManagedPosition position_copy=managed_position;
      if(!FTSValidateManagedPosition(position_copy,validation_error))
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_INVALID_POSITION,
                       "Managed position is invalid: "+validation_error,
                       result,error_message));

      if(!persisted_record.Validate(validation_error))
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_INVALID_RECORD,
                       "Persisted record is invalid: "+validation_error,
                       result,error_message));

      CFTSTradePlanPersistenceBuilder persistence_builder;
      if(!persistence_builder.VerifyFingerprint(
            persisted_record,validation_error))
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_INVALID_RECORD,
                       "Persistence fingerprint is invalid: "+validation_error,
                       result,error_message));

      if(!FTSValidateTradeLifecycle(lifecycle,validation_error))
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_INVALID_LIFECYCLE,
                       "Trade Lifecycle is invalid: "+validation_error,
                       result,error_message));

      if(!FTSValidatePortfolioPosition(portfolio_position,validation_error))
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_INVALID_PORTFOLIO,
                       "Portfolio position is invalid: "+validation_error,
                       result,error_message));

      if(ClosingDealProcessed(evidence.closing_deal_ticket))
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_DUPLICATE_CLOSE,
                       "Closing deal ticket was already finalized.",
                       result,error_message));

      if(managed_position.position_ticket!=evidence.position_ticket ||
         persisted_record.position_ticket!=evidence.position_ticket ||
         lifecycle.position_ticket!=evidence.position_ticket ||
         portfolio_position.position_ticket!=evidence.position_ticket ||
         managed_position.managed_position_id!=lifecycle.managed_position_id ||
         lifecycle.lifecycle_id!=portfolio_position.lifecycle_id)
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_IDENTITY_MISMATCH,
                       "Closure identities differ across subsystem records.",
                       result,error_message));

      if(managed_position.symbol!=evidence.symbol ||
         persisted_record.symbol!=evidence.symbol ||
         lifecycle.symbol!=evidence.symbol ||
         portfolio_position.symbol!=evidence.symbol)
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_SYMBOL_MISMATCH,
                       "Closure symbols differ across subsystem records.",
                       result,error_message));

      if(!ClosingDirectionValid(managed_position.direction,evidence.deal_type))
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_DEAL_DIRECTION_INVALID,
                       "Final closing deal does not offset the managed position.",
                       result,error_message));

      if(evidence.broker_position_exists &&
         evidence.residual_broker_volume>m_policy.volume_tolerance)
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_POSITION_STILL_OPEN,
                       "Broker position still contains live exposure.",
                       result,error_message));

      if(MathAbs(evidence.closed_volume-managed_position.current_volume)>
            m_policy.volume_tolerance ||
         MathAbs(evidence.closed_volume-persisted_record.current_volume)>
            m_policy.volume_tolerance ||
         MathAbs(evidence.closed_volume-portfolio_position.current_volume)>
            m_policy.volume_tolerance)
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_VOLUME_MISMATCH,
                       "Final deal volume does not equal remaining live volume.",
                       result,error_message));

      if(completion_time<=0 ||
         completion_time<evidence.deal_time ||
         completion_time<evidence.broker_snapshot_time ||
         (ulong)(completion_time-evidence.broker_snapshot_time)>
            (ulong)m_policy.maximum_confirmation_age_seconds)
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_STALE_CONFIRMATION,
                       "Final closure broker confirmation is stale.",
                       result,error_message));

      m_state=FTS_FINAL_CLOSE_STATE_VALIDATED;

      const ENUM_FTS_FINAL_CLOSE_CLASS close_class=
         ClassifyClosure(managed_position,persisted_record,evidence);

      const double net_profit=evidence.gross_profit+
                              evidence.commission+
                              evidence.swap+
                              evidence.fee;

      double realized_r_multiple=0.0;
      if(persisted_record.approved_monetary_risk>0.0)
         realized_r_multiple=
            net_profit/persisted_record.approved_monetary_risk;

      SFTSPersistedTradePlanRecord updated_record=persisted_record;
      updated_record.state=FTS_PERSISTED_PLAN_STATE_CLOSED;
      updated_record.current_volume=0.0;
      updated_record.total_closed_volume=updated_record.original_volume;
      updated_record.partially_closed=false;
      updated_record.fully_closed=true;
      updated_record.closing_deal_ticket=evidence.closing_deal_ticket;
      updated_record.close_time=evidence.deal_time;
      updated_record.last_management_time=completion_time;
      updated_record.reconciliation_required=false;
      updated_record.last_error="";
      updated_record.last_action=StringFormat(
         "Final closure confirmed by deal %I64u at %.10f; net result %.2f.",
         evidence.closing_deal_ticket,evidence.close_price,net_profit);

      if(!persistence_builder.RefreshFingerprint(
            updated_record,completion_time,
            updated_record.last_action,validation_error))
         return(Reject(completion_time,
                       FTS_FINAL_CLOSE_ISSUE_INVALID_RECORD,
                       "Final persisted record is invalid: "+validation_error,
                       result,error_message));

      if(!m_persistence.Save(updated_record,validation_error))
         return(PartialCommit(
            completion_time,
            FTS_FINAL_CLOSE_ISSUE_PERSISTENCE_FAILED,
            "Broker position is closed, but persistence commit failed: "+
            validation_error,result,error_message));

      result.persistence_committed=true;
      result.persisted_record=updated_record;
      m_state=FTS_FINAL_CLOSE_STATE_PERSISTED;

      SFTSTradeLifecycle updated_lifecycle=lifecycle;
      updated_lifecycle.previous_state=updated_lifecycle.state;
      updated_lifecycle.state=FTS_TRADE_LIFECYCLE_CLOSED;
      switch(close_class)
        {
         case FTS_FINAL_CLOSE_CLASS_TAKE_PROFIT:
            updated_lifecycle.latest_transition_reason=
               FTS_TRADE_LIFECYCLE_REASON_TAKE_PROFIT;
            break;

         case FTS_FINAL_CLOSE_CLASS_STOP_LOSS:
         case FTS_FINAL_CLOSE_CLASS_BREAK_EVEN:
         case FTS_FINAL_CLOSE_CLASS_TRAILING_STOP:
            updated_lifecycle.latest_transition_reason=
               FTS_TRADE_LIFECYCLE_REASON_STOP_LOSS;
            break;

         case FTS_FINAL_CLOSE_CLASS_MANUAL_EXIT:
            updated_lifecycle.latest_transition_reason=
               FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE;
            break;

         case FTS_FINAL_CLOSE_CLASS_STOP_OUT:
            updated_lifecycle.latest_transition_reason=
               FTS_TRADE_LIFECYCLE_REASON_MARGIN_STOP_OUT;
            break;

         case FTS_FINAL_CLOSE_CLASS_STRATEGY_EXIT:
            updated_lifecycle.latest_transition_reason=
               FTS_TRADE_LIFECYCLE_REASON_EMERGENCY_RISK_CLOSE;
            break;

         case FTS_FINAL_CLOSE_CLASS_CLOSE_BY:
         case FTS_FINAL_CLOSE_CLASS_OTHER_CONFIRMED:
         default:
            updated_lifecycle.latest_transition_reason=
               FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE;
            break;
        }
      updated_lifecycle.close_class=MapLifecycleCloseClass(close_class);
      updated_lifecycle.current_volume=0.0;
      updated_lifecycle.closed_volume=updated_lifecycle.initial_volume;
      updated_lifecycle.closing_order_ticket=evidence.closing_order_ticket;
      updated_lifecycle.closing_deal_ticket=evidence.closing_deal_ticket;
      updated_lifecycle.close_price=evidence.close_price;
      updated_lifecycle.realized_profit+=evidence.gross_profit;
      updated_lifecycle.realized_commission+=evidence.commission+evidence.fee;
      updated_lifecycle.realized_swap+=evidence.swap;
      updated_lifecycle.close_time=evidence.deal_time;
      updated_lifecycle.latest_transition_time=completion_time;
      updated_lifecycle.latest_broker_sync_time=evidence.broker_snapshot_time;
      updated_lifecycle.transition_count++;
      updated_lifecycle.event_count++;
      updated_lifecycle.broker_position_present=false;
      updated_lifecycle.broker_state_confirmed=true;
      updated_lifecycle.reconciliation_required=false;
      updated_lifecycle.active=false;
      updated_lifecycle.closed=true;
      updated_lifecycle.summary=updated_record.last_action;
      updated_lifecycle.closing_comment=evidence.broker_comment;
      updated_lifecycle.valid=true;

      if(!FTSValidateTradeLifecycle(updated_lifecycle,validation_error))
         return(PartialCommit(
            completion_time,
            FTS_FINAL_CLOSE_ISSUE_LIFECYCLE_FAILED,
            "Persistence committed, but final Lifecycle is invalid: "+
            validation_error,result,error_message));

      if(!m_lifecycle_registry.UpdateLifecycle(
            updated_lifecycle,validation_error))
         return(PartialCommit(
            completion_time,
            FTS_FINAL_CLOSE_ISSUE_LIFECYCLE_FAILED,
            "Persistence committed, but Lifecycle completion failed: "+
            validation_error,result,error_message));

      result.lifecycle_completed=true;
      result.lifecycle=updated_lifecycle;
      m_state=FTS_FINAL_CLOSE_STATE_LIFECYCLE_DONE;

      SFTSPortfolioPosition closed_portfolio;
      closed_portfolio.Reset();
      SFTSPortfolioRegistryOperationResult portfolio_operation;
      portfolio_operation.Reset();

      if(!m_portfolio.MarkPositionClosed(
            portfolio_position.portfolio_position_id,
            evidence.close_price,
            evidence.gross_profit,
            evidence.swap,
            evidence.commission+evidence.fee,
            evidence.deal_time,
            closed_portfolio,
            portfolio_operation,
            validation_error))
         return(PartialCommit(
            completion_time,
            FTS_FINAL_CLOSE_ISSUE_PORTFOLIO_FAILED,
            "Persistence and Lifecycle committed, but Portfolio closure failed: "+
            validation_error,result,error_message));

      result.portfolio_completed=true;
      result.portfolio_position=closed_portfolio;
      m_state=FTS_FINAL_CLOSE_STATE_PORTFOLIO_DONE;

      result.recovery_update.Reset();
      result.recovery_update.update_id=NextRecoveryUpdateId();
      result.recovery_update.persistence_record_id=
         updated_record.persistence_record_id;
      result.recovery_update.lifecycle_id=updated_lifecycle.lifecycle_id;
      result.recovery_update.position_ticket=evidence.position_ticket;
      result.recovery_update.closing_deal_ticket=
         evidence.closing_deal_ticket;
      result.recovery_update.closure_time=evidence.deal_time;
      result.recovery_update.symbol=evidence.symbol;
      result.recovery_update.expected_live_position_removed=true;
      result.recovery_update.durable_closed_record_retained=true;
      result.recovery_update.reconciliation_required=false;
      result.recovery_update.recovery_gate_must_remain_closed=true;
      result.recovery_update.valid=true;
      result.recovery_update.message=
         "Closed position removed from expected-live Recovery inventory.";

      result.recovery_update_ready=true;
      m_state=FTS_FINAL_CLOSE_STATE_RECOVERY_READY;

      SFTSAnalyticsTradeSample trade_sample;
      trade_sample.Reset();
      trade_sample.sample_id=evidence.closing_deal_ticket;
      trade_sample.position_ticket=evidence.position_ticket;
      trade_sample.order_ticket=evidence.closing_order_ticket;
      trade_sample.deal_ticket=evidence.closing_deal_ticket;
      trade_sample.lifecycle_id=updated_lifecycle.lifecycle_id;
      trade_sample.portfolio_position_id=
         closed_portfolio.portfolio_position_id;
      trade_sample.symbol=evidence.symbol;
      trade_sample.source=FTS_ANALYTICS_SOURCE_TRADE_LIFECYCLE;
      trade_sample.direction=
         managed_position.direction==FTS_POSITION_DIRECTION_BUY ?
         FTS_ANALYTICS_DIRECTION_BUY :
         FTS_ANALYTICS_DIRECTION_SELL;
      trade_sample.outcome=AnalyticsOutcome(net_profit);
      trade_sample.initial_volume=managed_position.initial_volume;
      trade_sample.closed_volume=managed_position.initial_volume;
      trade_sample.entry_price=managed_position.initial_entry_price;
      trade_sample.exit_price=evidence.close_price;
      trade_sample.gross_profit=evidence.gross_profit;
      trade_sample.commission=evidence.commission+evidence.fee;
      trade_sample.swap=evidence.swap;
      trade_sample.net_profit=net_profit;
      trade_sample.initial_risk_amount=
         persisted_record.approved_monetary_risk;
      trade_sample.realized_r_multiple=realized_r_multiple;
      trade_sample.maximum_favorable_excursion=0.0;
      trade_sample.maximum_adverse_excursion=0.0;
      trade_sample.open_time=managed_position.broker_open_time;
      trade_sample.close_time=evidence.deal_time;
      trade_sample.sample_time=completion_time;
      trade_sample.holding_time_seconds=
         evidence.deal_time>=managed_position.broker_open_time ?
         (ulong)(evidence.deal_time-managed_position.broker_open_time) : 0;
      trade_sample.closed=true;
      trade_sample.partial_close=
         persisted_record.total_closed_volume>
         evidence.closed_volume+m_policy.volume_tolerance;
      trade_sample.break_even_applied=
         managed_position.break_even_state==FTS_BREAK_EVEN_APPLIED;
      trade_sample.trailing_stop_applied=
         managed_position.trailing_state==FTS_TRAILING_APPLIED;
      trade_sample.recovered_position=managed_position.recovered;
      trade_sample.valid=true;
      trade_sample.comment=updated_record.last_action;

      result.analytics_sample=trade_sample;
      if(m_analytics.AddTradeSample(
            trade_sample,result.analytics_result,validation_error))
        {
         result.analytics_published=true;
         result.statistics_updated=true;
         m_state=FTS_FINAL_CLOSE_STATE_ANALYTICS_DONE;
        }
      else
        {
         result.warning_present=true;
         result.issue=FTS_FINAL_CLOSE_ISSUE_ANALYTICS_WARNING;
         result.error_message=validation_error;
        }

      result.journal_record.Reset();
      result.journal_record.operation_id=result.operation_id;
      result.journal_record.position_ticket=evidence.position_ticket;
      result.journal_record.lifecycle_id=updated_lifecycle.lifecycle_id;
      result.journal_record.persistence_record_id=
         updated_record.persistence_record_id;
      result.journal_record.opening_order_ticket=
         updated_lifecycle.opening_order_ticket;
      result.journal_record.opening_deal_ticket=
         updated_lifecycle.opening_deal_ticket;
      result.journal_record.closing_order_ticket=
         evidence.closing_order_ticket;
      result.journal_record.closing_deal_ticket=
         evidence.closing_deal_ticket;
      result.journal_record.entry_price=managed_position.initial_entry_price;
      result.journal_record.exit_price=evidence.close_price;
      result.journal_record.initial_volume=managed_position.initial_volume;
      result.journal_record.closed_volume=managed_position.initial_volume;
      result.journal_record.gross_profit=evidence.gross_profit;
      result.journal_record.commission=evidence.commission;
      result.journal_record.swap=evidence.swap;
      result.journal_record.fee=evidence.fee;
      result.journal_record.net_profit=net_profit;
      result.journal_record.realized_r_multiple=realized_r_multiple;
      result.journal_record.close_class=close_class;
      result.journal_record.close_time=evidence.deal_time;
      result.journal_record.persistence_committed=true;
      result.journal_record.lifecycle_completed=true;
      result.journal_record.portfolio_completed=true;
      result.journal_record.recovery_update_ready=true;
      result.journal_record.analytics_published=
         result.analytics_published;
      result.journal_record.dashboard_published=true;
      result.journal_record.recovery_required=false;
      result.journal_record.valid=true;
      result.journal_record.message=updated_record.last_action;

      PrintFormat(
         "[FTS][FINAL_CLOSE] ticket=%I64u lifecycle=%I64u deal=%I64u class=%d entry=%.10f exit=%.10f volume=%.8f gross=%.2f commission=%.2f swap=%.2f fee=%.2f net=%.2f R=%.4f",
         evidence.position_ticket,
         updated_lifecycle.lifecycle_id,
         evidence.closing_deal_ticket,
         (int)close_class,
         managed_position.initial_entry_price,
         evidence.close_price,
         managed_position.initial_volume,
         evidence.gross_profit,
         evidence.commission,
         evidence.swap,
         evidence.fee,
         net_profit,
         realized_r_multiple);

      result.journal_published=true;

      result.dashboard_status.Reset();
      result.dashboard_status.position_ticket=evidence.position_ticket;
      result.dashboard_status.symbol=evidence.symbol;
      result.dashboard_status.status_text="CLOSED";
      result.dashboard_status.direction_text=
         managed_position.direction==FTS_POSITION_DIRECTION_BUY ?
         "BUY" : "SELL";
      result.dashboard_status.entry_price=
         managed_position.initial_entry_price;
      result.dashboard_status.exit_price=evidence.close_price;
      result.dashboard_status.initial_volume=
         managed_position.initial_volume;
      result.dashboard_status.closed_volume=
         managed_position.initial_volume;
      result.dashboard_status.net_profit=net_profit;
      result.dashboard_status.realized_r_multiple=realized_r_multiple;
      result.dashboard_status.closure_reason=
         IntegerToString((int)close_class);
      result.dashboard_status.close_time=evidence.deal_time;
      result.dashboard_status.tp1_completed=
         updated_record.targets[0].state==
         FTS_PERSISTED_TARGET_STATE_COMPLETED;
      result.dashboard_status.tp2_completed=
         updated_record.targets[1].state==
         FTS_PERSISTED_TARGET_STATE_COMPLETED;
      result.dashboard_status.tp3_completed=
         updated_record.targets[2].state==
         FTS_PERSISTED_TARGET_STATE_COMPLETED;
      result.dashboard_status.break_even_applied=
         managed_position.break_even_state==FTS_BREAK_EVEN_APPLIED;
      result.dashboard_status.trailing_stop_applied=
         managed_position.trailing_state==FTS_TRAILING_APPLIED;
      result.dashboard_status.valid=true;
      result.dashboard_published=true;

      SFTSManagedPosition updated_position=managed_position;
      updated_position.current_volume=0.0;
      updated_position.realized_closed_volume=
         updated_position.initial_volume;
      updated_position.current_price=evidence.close_price;
      updated_position.state=FTS_MANAGED_POSITION_CLOSED;
      updated_position.active=false;
      updated_position.closed=true;
      updated_position.broker_position_present=false;
      updated_position.close_time=evidence.deal_time;
      updated_position.last_action_time=completion_time;
      updated_position.last_refresh_time=evidence.broker_snapshot_time;
      updated_position.summary=updated_record.last_action;
      updated_position.valid=true;

      if(!AppendClosingDeal(evidence.closing_deal_ticket))
         return(PartialCommit(
            completion_time,
            FTS_FINAL_CLOSE_ISSUE_INTERNAL_FAILURE,
            "Final closure committed, but duplicate registry update failed.",
            result,error_message));

      managed_position=updated_position;
      persisted_record=updated_record;
      lifecycle=updated_lifecycle;
      portfolio_position=closed_portfolio;

      m_state=FTS_FINAL_CLOSE_STATE_COMPLETE;
      result.state=FTS_FINAL_CLOSE_STATE_COMPLETE;
      result.accepted=true;
      result.closure_completed=true;
      result.partial_commit=false;
      result.recovery_required=false;
      result.broker_operation_performed=false;
      result.trading_authority_enabled=false;
      result.message=result.warning_present ?
         "Final closure completed with non-capital publication warning." :
         "Final closure completed across all authoritative subsystems.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         completion_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool InvalidateCycle(const ulong cycle_id,
                        const datetime invalidation_time,
                        const string reason,
                        SFTSFinalClosureResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";

      if(cycle_id==0 || cycle_id!=m_cycle_id)
         return(Reject(invalidation_time,
                       FTS_FINAL_CLOSE_ISSUE_STALE_CYCLE,
                       "Invalidation references another final closure cycle.",
                       result,error_message));

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_FINAL_CLOSE_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_FINAL_CLOSE_STATE_INVALIDATED;
      result.issue=FTS_FINAL_CLOSE_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.recovery_required=true;
      result.message=reason;
      if(StringLen(result.message)==0)
         result.message="Final closure integration cycle invalidated.";

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool IsCycleActive() const { return(m_cycle_active && !m_invalidated); }
   ENUM_FTS_FINAL_CLOSE_STATE State() const { return(m_state); }
  };

#endif // FTS_FINAL_CLOSURE_INTEGRATION_COORDINATOR_MQH
