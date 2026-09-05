//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_PositionRegistrationIntegrationCoordinator.mqh      |
//| Purpose: Register one confirmed live position into Portfolio,    |
//|          Persistence, and Analytics after canonical Position and |
//|          Lifecycle registration from Phase 26 Part 4F.           |
//+------------------------------------------------------------------+
#ifndef FTS_POSITION_REGISTRATION_INTEGRATION_COORDINATOR_MQH
#define FTS_POSITION_REGISTRATION_INTEGRATION_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh>
#include <Failure_To_Success/Core/FTS_ExecutionLifecycleRegistrationAdapter.mqh>
#include <Failure_To_Success/Core/FTS_TradePlanPersistence.mqh>
#include <Failure_To_Success/Portfolio/FTS_PortfolioEngine.mqh>
#include <Failure_To_Success/Analytics/FTS_AnalyticsEngine.mqh>

#define FTS_POS_REG_INT_SCHEMA_VERSION 26051
#define FTS_POS_REG_INT_PRICE_EPSILON  0.00000001
#define FTS_POS_REG_INT_VOLUME_EPSILON 0.00000001
#define FTS_POS_REG_INT_MAX_TEXT       256

//+------------------------------------------------------------------+
//| Coordinator state.                                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_POS_REG_INT_STATE
  {
   FTS_POS_REG_INT_STATE_CREATED=0,
   FTS_POS_REG_INT_STATE_CONFIGURED,
   FTS_POS_REG_INT_STATE_CYCLE_ACTIVE,
   FTS_POS_REG_INT_STATE_VALIDATED,
   FTS_POS_REG_INT_STATE_PORTFOLIO_DONE,
   FTS_POS_REG_INT_STATE_PERSISTENCE_DONE,
   FTS_POS_REG_INT_STATE_ANALYTICS_DONE,
   FTS_POS_REG_INT_STATE_COMPLETE,
   FTS_POS_REG_INT_STATE_PARTIAL_COMMIT,
   FTS_POS_REG_INT_STATE_INVALIDATED,
   FTS_POS_REG_INT_STATE_REJECTED,
   FTS_POS_REG_INT_STATE_FAILED
  };

//+------------------------------------------------------------------+
//| Typed issue classification.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_POS_REG_INT_ISSUE
  {
   FTS_POS_REG_INT_ISSUE_NONE=0,
   FTS_POS_REG_INT_ISSUE_NOT_CONFIGURED,
   FTS_POS_REG_INT_ISSUE_INVALID_POLICY,
   FTS_POS_REG_INT_ISSUE_INVALID_STATE,
   FTS_POS_REG_INT_ISSUE_INVALID_CYCLE,
   FTS_POS_REG_INT_ISSUE_STALE_CYCLE,
   FTS_POS_REG_INT_ISSUE_INVALID_PART4F_RESULT,
   FTS_POS_REG_INT_ISSUE_INVALID_EXECUTION,
   FTS_POS_REG_INT_ISSUE_INVALID_PLAN,
   FTS_POS_REG_INT_ISSUE_PLAN_NOT_CONSUMED,
   FTS_POS_REG_INT_ISSUE_INVALID_BROKER_POSITION,
   FTS_POS_REG_INT_ISSUE_IDENTITY_MISMATCH,
   FTS_POS_REG_INT_ISSUE_SYMBOL_MISMATCH,
   FTS_POS_REG_INT_ISSUE_TIMEFRAME_MISMATCH,
   FTS_POS_REG_INT_ISSUE_DIRECTION_MISMATCH,
   FTS_POS_REG_INT_ISSUE_VOLUME_INCREASE,
   FTS_POS_REG_INT_ISSUE_PRICE_MISMATCH,
   FTS_POS_REG_INT_ISSUE_STALE_BROKER_SNAPSHOT,
   FTS_POS_REG_INT_ISSUE_DUPLICATE_POSITION,
   FTS_POS_REG_INT_ISSUE_DUPLICATE_LIFECYCLE,
   FTS_POS_REG_INT_ISSUE_DUPLICATE_EXECUTION,
   FTS_POS_REG_INT_ISSUE_PORTFOLIO_BUILD_FAILED,
   FTS_POS_REG_INT_ISSUE_PORTFOLIO_REG_FAILED,
   FTS_POS_REG_INT_ISSUE_PERSISTENCE_BUILD_FAILED,
   FTS_POS_REG_INT_ISSUE_PERSISTENCE_SAVE_FAILED,
   FTS_POS_REG_INT_ISSUE_ANALYTICS_BUILD_FAILED,
   FTS_POS_REG_INT_ISSUE_ANALYTICS_PUBLISH_WARNING,
   FTS_POS_REG_INT_ISSUE_PARTIAL_COMMIT,
   FTS_POS_REG_INT_ISSUE_EXPLICIT_INVALIDATION,
   FTS_POS_REG_INT_ISSUE_INTERNAL_FAILURE
  };

//+------------------------------------------------------------------+
//| State text.                                                      |
//+------------------------------------------------------------------+
string FTSPosRegIntStateToString(const ENUM_FTS_POS_REG_INT_STATE state)
  {
   switch(state)
     {
      case FTS_POS_REG_INT_STATE_CREATED:          return("CREATED");
      case FTS_POS_REG_INT_STATE_CONFIGURED:       return("CONFIGURED");
      case FTS_POS_REG_INT_STATE_CYCLE_ACTIVE:     return("CYCLE_ACTIVE");
      case FTS_POS_REG_INT_STATE_VALIDATED:        return("VALIDATED");
      case FTS_POS_REG_INT_STATE_PORTFOLIO_DONE:   return("PORTFOLIO_DONE");
      case FTS_POS_REG_INT_STATE_PERSISTENCE_DONE: return("PERSISTENCE_DONE");
      case FTS_POS_REG_INT_STATE_ANALYTICS_DONE:   return("ANALYTICS_DONE");
      case FTS_POS_REG_INT_STATE_COMPLETE:         return("COMPLETE");
      case FTS_POS_REG_INT_STATE_PARTIAL_COMMIT:   return("PARTIAL_COMMIT");
      case FTS_POS_REG_INT_STATE_INVALIDATED:      return("INVALIDATED");
      case FTS_POS_REG_INT_STATE_REJECTED:         return("REJECTED");
      case FTS_POS_REG_INT_STATE_FAILED:           return("FAILED");
     }
   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Issue text.                                                      |
//+------------------------------------------------------------------+
string FTSPosRegIntIssueToString(const ENUM_FTS_POS_REG_INT_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_POS_REG_INT_ISSUE_NONE:                      return("NONE");
      case FTS_POS_REG_INT_ISSUE_NOT_CONFIGURED:            return("NOT_CONFIGURED");
      case FTS_POS_REG_INT_ISSUE_INVALID_POLICY:            return("INVALID_POLICY");
      case FTS_POS_REG_INT_ISSUE_INVALID_STATE:             return("INVALID_STATE");
      case FTS_POS_REG_INT_ISSUE_INVALID_CYCLE:             return("INVALID_CYCLE");
      case FTS_POS_REG_INT_ISSUE_STALE_CYCLE:               return("STALE_CYCLE");
      case FTS_POS_REG_INT_ISSUE_INVALID_PART4F_RESULT:      return("INVALID_PART4F_RESULT");
      case FTS_POS_REG_INT_ISSUE_INVALID_EXECUTION:          return("INVALID_EXECUTION");
      case FTS_POS_REG_INT_ISSUE_INVALID_PLAN:               return("INVALID_PLAN");
      case FTS_POS_REG_INT_ISSUE_PLAN_NOT_CONSUMED:          return("PLAN_NOT_CONSUMED");
      case FTS_POS_REG_INT_ISSUE_INVALID_BROKER_POSITION:    return("INVALID_BROKER_POSITION");
      case FTS_POS_REG_INT_ISSUE_IDENTITY_MISMATCH:          return("IDENTITY_MISMATCH");
      case FTS_POS_REG_INT_ISSUE_SYMBOL_MISMATCH:            return("SYMBOL_MISMATCH");
      case FTS_POS_REG_INT_ISSUE_TIMEFRAME_MISMATCH:         return("TIMEFRAME_MISMATCH");
      case FTS_POS_REG_INT_ISSUE_DIRECTION_MISMATCH:         return("DIRECTION_MISMATCH");
      case FTS_POS_REG_INT_ISSUE_VOLUME_INCREASE:            return("VOLUME_INCREASE");
      case FTS_POS_REG_INT_ISSUE_PRICE_MISMATCH:             return("PRICE_MISMATCH");
      case FTS_POS_REG_INT_ISSUE_STALE_BROKER_SNAPSHOT:      return("STALE_BROKER_SNAPSHOT");
      case FTS_POS_REG_INT_ISSUE_DUPLICATE_POSITION:         return("DUPLICATE_POSITION");
      case FTS_POS_REG_INT_ISSUE_DUPLICATE_LIFECYCLE:        return("DUPLICATE_LIFECYCLE");
      case FTS_POS_REG_INT_ISSUE_DUPLICATE_EXECUTION:        return("DUPLICATE_EXECUTION");
      case FTS_POS_REG_INT_ISSUE_PORTFOLIO_BUILD_FAILED:     return("PORTFOLIO_BUILD_FAILED");
      case FTS_POS_REG_INT_ISSUE_PORTFOLIO_REG_FAILED:       return("PORTFOLIO_REG_FAILED");
      case FTS_POS_REG_INT_ISSUE_PERSISTENCE_BUILD_FAILED:   return("PERSISTENCE_BUILD_FAILED");
      case FTS_POS_REG_INT_ISSUE_PERSISTENCE_SAVE_FAILED:    return("PERSISTENCE_SAVE_FAILED");
      case FTS_POS_REG_INT_ISSUE_ANALYTICS_BUILD_FAILED:     return("ANALYTICS_BUILD_FAILED");
      case FTS_POS_REG_INT_ISSUE_ANALYTICS_PUBLISH_WARNING:  return("ANALYTICS_PUBLISH_WARNING");
      case FTS_POS_REG_INT_ISSUE_PARTIAL_COMMIT:             return("PARTIAL_COMMIT");
      case FTS_POS_REG_INT_ISSUE_EXPLICIT_INVALIDATION:      return("EXPLICIT_INVALIDATION");
      case FTS_POS_REG_INT_ISSUE_INTERNAL_FAILURE:           return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Policy.                                                          |
//+------------------------------------------------------------------+
struct SFTSPosRegIntPolicy
  {
   ulong portfolio_magic_number;
   uint maximum_broker_snapshot_age_seconds;

   bool require_part4f_success;
   bool require_successful_execution;
   bool require_consumed_plan;
   bool require_live_broker_position;
   bool require_exact_identity;
   bool require_exact_prices;
   bool prevent_volume_increase;
   bool reject_duplicate_position;
   bool reject_duplicate_lifecycle;
   bool reject_duplicate_execution;
   bool require_portfolio_registration;
   bool require_persistence_commit;
   bool analytics_failure_is_warning;
   bool require_recovery_on_partial_commit;
   bool valid;

   void Reset()
     {
      portfolio_magic_number=21000001;
      maximum_broker_snapshot_age_seconds=30;
      require_part4f_success=true;
      require_successful_execution=true;
      require_consumed_plan=true;
      require_live_broker_position=true;
      require_exact_identity=true;
      require_exact_prices=true;
      prevent_volume_increase=true;
      reject_duplicate_position=true;
      reject_duplicate_lifecycle=true;
      reject_duplicate_execution=true;
      require_portfolio_registration=true;
      require_persistence_commit=true;
      analytics_failure_is_warning=true;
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
         validation_error="Position registration policy is not marked valid.";
         return(false);
        }

      if(portfolio_magic_number==0 ||
         maximum_broker_snapshot_age_seconds==0)
        {
         validation_error="Position registration policy numeric values are invalid.";
         return(false);
        }

      if(!require_part4f_success ||
         !require_successful_execution ||
         !require_consumed_plan ||
         !require_live_broker_position ||
         !require_exact_identity ||
         !require_exact_prices ||
         !prevent_volume_increase ||
         !reject_duplicate_position ||
         !reject_duplicate_lifecycle ||
         !reject_duplicate_execution ||
         !require_portfolio_registration ||
         !require_persistence_commit ||
         !analytics_failure_is_warning ||
         !require_recovery_on_partial_commit)
        {
         validation_error="Position registration policy weakens mandatory safety controls.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Consolidated registration result.                                |
//+------------------------------------------------------------------+
struct SFTSPosRegIntResult
  {
   int schema_version;
   ulong operation_id;
   ulong cycle_id;
   ulong position_ticket;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong portfolio_position_id;
   ulong persistence_record_id;

   ENUM_FTS_POS_REG_INT_STATE state;
   ENUM_FTS_POS_REG_INT_ISSUE issue;
   datetime operation_time;

   bool accepted;
   bool position_registered;
   bool lifecycle_registered;
   bool portfolio_registered;
   bool persistence_committed;
   bool analytics_published;
   bool analytics_warning;
   bool partial_commit;
   bool recovery_required;
   bool trading_authority_enabled;
   bool broker_operation_performed;
   bool valid;

   string message;
   string error_message;

   SFTSPortfolioPosition portfolio_position;
   SFTSPortfolioRegistryOperationResult portfolio_result;
   SFTSPersistedTradePlanRecord persisted_record;
   SFTSAnalyticsExecutionSample analytics_sample;
   SFTSAnalyticsRegistryOperationResult analytics_result;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_POS_REG_INT_SCHEMA_VERSION;
      operation_id=0;
      cycle_id=0;
      position_ticket=0;
      managed_position_id=0;
      lifecycle_id=0;
      portfolio_position_id=0;
      persistence_record_id=0;
      state=FTS_POS_REG_INT_STATE_CREATED;
      issue=FTS_POS_REG_INT_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      position_registered=false;
      lifecycle_registered=false;
      portfolio_registered=false;
      persistence_committed=false;
      analytics_published=false;
      analytics_warning=false;
      partial_commit=false;
      recovery_required=false;
      trading_authority_enabled=false;
      broker_operation_performed=false;
      valid=false;
      message="";
      error_message="";
      portfolio_position.Reset();
      portfolio_result.Reset();
      persisted_record.Reset();
      analytics_sample.Reset();
      analytics_result.Reset();
      operation_result.Reset();
     }

   bool IsComplete() const
     {
      return(valid &&
             accepted &&
             position_registered &&
             lifecycle_registered &&
             portfolio_registered &&
             persistence_committed &&
             !partial_commit &&
             !recovery_required &&
             !trading_authority_enabled &&
             !broker_operation_performed &&
             state==FTS_POS_REG_INT_STATE_COMPLETE &&
             (issue==FTS_POS_REG_INT_ISSUE_NONE ||
              issue==FTS_POS_REG_INT_ISSUE_ANALYTICS_PUBLISH_WARNING));
     }
  };

//+------------------------------------------------------------------+
//| Position Registration Integration Coordinator.                   |
//+------------------------------------------------------------------+
class CFTSPositionRegistrationIntegrationCoordinator
  {
private:
   SFTSPosRegIntPolicy m_policy;

   CFTSPortfolioEngine *m_portfolio;
   CFTSTradePlanPersistenceRepository *m_persistence;
   CFTSAnalyticsEngine *m_analytics;

   ENUM_FTS_POS_REG_INT_STATE m_state;
   ulong m_cycle_id;
   ulong m_next_operation_id;
   ulong m_next_portfolio_position_id;

   ulong m_registered_position_tickets[];
   ulong m_registered_lifecycle_ids[];
   ulong m_registered_execution_ids[];

   bool m_configured;
   bool m_cycle_active;
   bool m_invalidated;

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

   ulong NextPortfolioPositionId()
     {
      if(m_next_portfolio_position_id==0)
         m_next_portfolio_position_id=1;

      const ulong result=m_next_portfolio_position_id;
      m_next_portfolio_position_id++;

      if(m_next_portfolio_position_id==0)
         m_next_portfolio_position_id=1;

      return(result);
     }

   bool ContainsULong(const ulong &values[],const ulong value) const
     {
      for(int index=0; index<ArraySize(values); index++)
        {
         if(values[index]==value)
            return(true);
        }

      return(false);
     }

   bool AppendULong(ulong &values[],const ulong value)
     {
      const int new_size=ArraySize(values)+1;

      if(ArrayResize(values,new_size)!=new_size)
         return(false);

      values[new_size-1]=value;
      return(true);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_POS_REG_INT_ISSUE issue,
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
         return(FTSBuildCoreCommittedResult(
            operation_id,
            m_cycle_id,
            0,
            m_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,
            0,
            message,
            operation_result,
            local_error));
        }

      const bool built=FTSBuildSafetyRejectionResult(
         operation_id,
         m_cycle_id,
         0,
         m_cycle_id,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
         operation_time,
         0,
         (int)issue,
         "position_registration_integration",
         message,
         operation_result,
         local_error);

      if(!built)
         error_message=local_error;

      return(built);
     }

   bool Reject(const ulong position_ticket,
               const datetime operation_time,
               const ENUM_FTS_POS_REG_INT_ISSUE issue,
               const string message,
               SFTSPosRegIntResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_POS_REG_INT_STATE_REJECTED;

      result.operation_id=NextOperationId();
      result.cycle_id=(m_cycle_id==0 ? 1 : m_cycle_id);
      result.position_ticket=position_ticket;
      result.state=FTS_POS_REG_INT_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time>0 ? operation_time : TimeLocal());
      result.message=message;
      result.error_message=FTSPosRegIntIssueToString(issue);
      result.recovery_required=false;
      result.trading_authority_enabled=false;
      result.broker_operation_performed=false;

      if(!BuildOperation(result.operation_id,
                         false,
                         issue,
                         result.operation_time,
                         result.message,
                         result.operation_result,
                         error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool PartialCommit(const ENUM_FTS_POS_REG_INT_ISSUE issue,
                      const string message,
                      const datetime operation_time,
                      SFTSPosRegIntResult &result,
                      string &error_message)
     {
      m_state=FTS_POS_REG_INT_STATE_PARTIAL_COMMIT;
      result.state=FTS_POS_REG_INT_STATE_PARTIAL_COMMIT;
      result.issue=issue;
      result.operation_time=operation_time;
      result.accepted=false;
      result.partial_commit=true;
      result.recovery_required=m_policy.require_recovery_on_partial_commit;
      result.trading_authority_enabled=false;
      result.broker_operation_performed=false;
      result.message=message;
      result.error_message=FTSPosRegIntIssueToString(issue);

      if(!BuildOperation(result.operation_id,
                         false,
                         issue,
                         operation_time,
                         message,
                         result.operation_result,
                         error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool ValidateInput(
      SFTSExecutionLifecycleRegistrationResult &part4f_result,
      SFTSExecutionRecord &execution_record,
      SFTSBrokerPositionSnapshot &broker_position,
      SFTSApprovedTradePlan &approved_plan,
      const datetime operation_time,
      ENUM_FTS_POS_REG_INT_ISSUE &issue,
      string &message)
     {
      issue=FTS_POS_REG_INT_ISSUE_NONE;
      message="";

      if(m_policy.require_part4f_success &&
         !part4f_result.IsRegistered())
        {
         issue=FTS_POS_REG_INT_ISSUE_INVALID_PART4F_RESULT;
         message="Part 4F result is not a completed registration.";
         return(false);
        }

      string local_error="";

      if(!FTSValidateExecutionRecord(execution_record,local_error))
        {
         issue=FTS_POS_REG_INT_ISSUE_INVALID_EXECUTION;
         message="Execution record is invalid: "+local_error;
         return(false);
        }

      if(m_policy.require_successful_execution &&
         (!execution_record.execution_result.successful ||
          !execution_record.risk_approval_consumed))
        {
         issue=FTS_POS_REG_INT_ISSUE_INVALID_EXECUTION;
         message="Execution did not complete with consumed Risk approval.";
         return(false);
        }

      if(!approved_plan.Validate(local_error))
        {
         issue=FTS_POS_REG_INT_ISSUE_INVALID_PLAN;
         message="Approved plan is invalid: "+local_error;
         return(false);
        }

      if(m_policy.require_consumed_plan &&
         (!approved_plan.consumed ||
          !approved_plan.risk_consumed ||
          approved_plan.state!=FTS_APPROVED_PLAN_STATE_CONSUMED))
        {
         issue=FTS_POS_REG_INT_ISSUE_PLAN_NOT_CONSUMED;
         message="Approved plan has not completed atomic consumption.";
         return(false);
        }

      if(!FTSValidateBrokerPositionSnapshot(broker_position,local_error))
        {
         issue=FTS_POS_REG_INT_ISSUE_INVALID_BROKER_POSITION;
         message="Broker position is invalid: "+local_error;
         return(false);
        }

      if(m_policy.require_live_broker_position &&
         (!broker_position.exists ||
          !broker_position.selected ||
          broker_position.position_ticket==0))
        {
         issue=FTS_POS_REG_INT_ISSUE_INVALID_BROKER_POSITION;
         message="Broker position is not confirmed live.";
         return(false);
        }

      if(operation_time<=0 ||
         broker_position.capture_time<=0 ||
         operation_time<broker_position.capture_time ||
         (ulong)(operation_time-broker_position.capture_time)>
            (ulong)m_policy.maximum_broker_snapshot_age_seconds)
        {
         issue=FTS_POS_REG_INT_ISSUE_STALE_BROKER_SNAPSHOT;
         message="Broker position snapshot is stale or has invalid timing.";
         return(false);
        }

      if(part4f_result.managed_position.position_ticket!=
            broker_position.position_ticket ||
         part4f_result.lifecycle.position_ticket!=
            broker_position.position_ticket ||
         execution_record.execution_result.position_ticket!=
            broker_position.position_ticket)
        {
         issue=FTS_POS_REG_INT_ISSUE_IDENTITY_MISMATCH;
         message="Position ticket differs across execution, Part 4F, and broker state.";
         return(false);
        }

      if(part4f_result.managed_position.execution_record_id!=
            execution_record.record_id ||
         part4f_result.lifecycle.execution_record_id!=
            execution_record.record_id ||
         part4f_result.persistence_record.execution_record_id!=
            execution_record.record_id)
        {
         issue=FTS_POS_REG_INT_ISSUE_IDENTITY_MISMATCH;
         message="Execution-record provenance differs across registration contracts.";
         return(false);
        }

      if(part4f_result.lifecycle.lifecycle_id==0 ||
         part4f_result.persistence_record.lifecycle_id!=
            part4f_result.lifecycle.lifecycle_id ||
         part4f_result.persistence_record.approved_plan_id!=
            approved_plan.approved_plan_id)
        {
         issue=FTS_POS_REG_INT_ISSUE_IDENTITY_MISMATCH;
         message="Lifecycle or approved-plan provenance is inconsistent.";
         return(false);
        }

      if(broker_position.symbol!=approved_plan.symbol ||
         execution_record.intent.symbol!=approved_plan.symbol ||
         part4f_result.managed_position.symbol!=approved_plan.symbol)
        {
         issue=FTS_POS_REG_INT_ISSUE_SYMBOL_MISMATCH;
         message="Symbol differs across approved, executed, managed, and broker state.";
         return(false);
        }

      if(execution_record.intent.timeframe!=approved_plan.timeframe ||
         part4f_result.managed_position.timeframe!=approved_plan.timeframe ||
         part4f_result.lifecycle.timeframe!=approved_plan.timeframe)
        {
         issue=FTS_POS_REG_INT_ISSUE_TIMEFRAME_MISMATCH;
         message="Timeframe differs across approved and downstream state.";
         return(false);
        }

      ENUM_FTS_POSITION_DIRECTION required_direction=
         FTS_POSITION_DIRECTION_NONE;

      if(approved_plan.direction==FTS_APPROVED_DIRECTION_BUY)
         required_direction=FTS_POSITION_DIRECTION_BUY;
      else if(approved_plan.direction==FTS_APPROVED_DIRECTION_SELL)
         required_direction=FTS_POSITION_DIRECTION_SELL;

      if(required_direction==FTS_POSITION_DIRECTION_NONE ||
         broker_position.direction!=required_direction ||
         part4f_result.managed_position.direction!=required_direction ||
         part4f_result.lifecycle.direction!=required_direction)
        {
         issue=FTS_POS_REG_INT_ISSUE_DIRECTION_MISMATCH;
         message="Direction differs across approved, managed, lifecycle, and broker state.";
         return(false);
        }

      if(m_policy.prevent_volume_increase &&
         (broker_position.volume>
             execution_record.execution_result.executed_volume+
             FTS_POS_REG_INT_VOLUME_EPSILON ||
          broker_position.volume>
             approved_plan.approved_volume+
             FTS_POS_REG_INT_VOLUME_EPSILON ||
          part4f_result.managed_position.current_volume>
             broker_position.volume+
             FTS_POS_REG_INT_VOLUME_EPSILON))
        {
         issue=FTS_POS_REG_INT_ISSUE_VOLUME_INCREASE;
         message="Downstream or broker volume exceeds executed or approved authority.";
         return(false);
        }

      if(m_policy.require_exact_prices &&
         (MathAbs(part4f_result.managed_position.initial_entry_price-
                  broker_position.open_price)>
             FTS_POS_REG_INT_PRICE_EPSILON ||
          MathAbs(part4f_result.managed_position.initial_stop_loss-
                  approved_plan.stop_loss_price)>
             FTS_POS_REG_INT_PRICE_EPSILON ||
          MathAbs(part4f_result.persistence_record.tp1-
                  approved_plan.targets[0].price)>
             FTS_POS_REG_INT_PRICE_EPSILON ||
          MathAbs(part4f_result.persistence_record.tp2-
                  approved_plan.targets[1].price)>
             FTS_POS_REG_INT_PRICE_EPSILON ||
          MathAbs(part4f_result.persistence_record.tp3-
                  approved_plan.targets[2].price)>
             FTS_POS_REG_INT_PRICE_EPSILON))
        {
         issue=FTS_POS_REG_INT_ISSUE_PRICE_MISMATCH;
         message="Entry, Stop Loss, or TP ladder differs from approved geometry.";
         return(false);
        }

      if(m_policy.reject_duplicate_position &&
         ContainsULong(m_registered_position_tickets,
                       broker_position.position_ticket))
        {
         issue=FTS_POS_REG_INT_ISSUE_DUPLICATE_POSITION;
         message="Position ticket was already integrated.";
         return(false);
        }

      if(m_policy.reject_duplicate_lifecycle &&
         ContainsULong(m_registered_lifecycle_ids,
                       part4f_result.lifecycle.lifecycle_id))
        {
         issue=FTS_POS_REG_INT_ISSUE_DUPLICATE_LIFECYCLE;
         message="Lifecycle ID was already integrated.";
         return(false);
        }

      if(m_policy.reject_duplicate_execution &&
         ContainsULong(m_registered_execution_ids,
                       execution_record.execution_result.execution_id))
        {
         issue=FTS_POS_REG_INT_ISSUE_DUPLICATE_EXECUTION;
         message="Execution ID was already integrated.";
         return(false);
        }

      return(true);
     }

   bool BuildPortfolioPosition(
      SFTSExecutionLifecycleRegistrationResult &part4f_result,
      SFTSBrokerPositionSnapshot &broker_position,
      SFTSPortfolioPosition &candidate,
      string &error_message)
     {
      candidate.Reset();
      error_message="";

      candidate.portfolio_position_id=NextPortfolioPositionId();
      candidate.managed_position_id=
         part4f_result.managed_position.managed_position_id;
      candidate.lifecycle_id=part4f_result.lifecycle.lifecycle_id;
      candidate.execution_record_id=
         part4f_result.managed_position.execution_record_id;
      candidate.position_ticket=broker_position.position_ticket;

      candidate.symbol=broker_position.symbol;
      candidate.timeframe=part4f_result.managed_position.timeframe;
      candidate.direction=part4f_result.managed_position.direction;
      candidate.state=FTS_PORTFOLIO_POSITION_ACTIVE;
      candidate.source=FTS_PORTFOLIO_DATA_POSITION_MANAGEMENT;
      candidate.magic_number=(long)m_policy.portfolio_magic_number;

      candidate.initial_volume=
         part4f_result.managed_position.initial_volume;
      candidate.current_volume=broker_position.volume;
      candidate.closed_volume=
         candidate.initial_volume-candidate.current_volume;

      if(candidate.closed_volume<0.0)
         candidate.closed_volume=0.0;

      candidate.entry_price=broker_position.open_price;
      candidate.current_price=broker_position.current_price;
      candidate.stop_loss=broker_position.stop_loss;
      candidate.take_profit=broker_position.take_profit;

      candidate.contract_size=0.0;
      candidate.tick_size=0.0;
      candidate.tick_value=0.0;

      SymbolInfoDouble(candidate.symbol,
                       SYMBOL_TRADE_CONTRACT_SIZE,
                       candidate.contract_size);
      SymbolInfoDouble(candidate.symbol,
                       SYMBOL_TRADE_TICK_SIZE,
                       candidate.tick_size);
      SymbolInfoDouble(candidate.symbol,
                       SYMBOL_TRADE_TICK_VALUE,
                       candidate.tick_value);

      if(candidate.contract_size<=0.0 ||
         candidate.tick_size<=0.0 ||
         candidate.tick_value<=0.0)
        {
         error_message="Unable to resolve authoritative symbol contract values.";
         return(false);
        }

      candidate.notional_exposure=
         candidate.current_volume*
         candidate.contract_size*
         candidate.current_price;

      candidate.signed_notional_exposure=
         candidate.direction==FTS_POSITION_DIRECTION_BUY ?
         candidate.notional_exposure :
         -candidate.notional_exposure;

      candidate.margin_used=0.0;

      ENUM_ORDER_TYPE order_type=
         candidate.direction==FTS_POSITION_DIRECTION_BUY ?
         ORDER_TYPE_BUY :
         ORDER_TYPE_SELL;

      double calculated_margin=0.0;

      if(OrderCalcMargin(order_type,
                         candidate.symbol,
                         candidate.current_volume,
                         candidate.current_price,
                         calculated_margin))
         candidate.margin_used=calculated_margin;

      candidate.floating_profit=broker_position.profit;
      candidate.realized_profit=0.0;
      candidate.swap=broker_position.swap;
      candidate.commission=0.0;
      candidate.net_profit=
         candidate.floating_profit+
         candidate.realized_profit+
         candidate.swap+
         candidate.commission;

      candidate.registration_time=
         part4f_result.managed_position.registration_time;
      candidate.open_time=broker_position.open_time;
      candidate.latest_update_time=broker_position.capture_time;
      candidate.close_time=0;

      candidate.broker_position_present=true;
      candidate.managed=true;
      candidate.recovered=false;
      candidate.active=true;
      candidate.closed=false;
      candidate.reconciliation_required=false;
      candidate.valid=true;
      candidate.summary="Confirmed broker position registered from Part 4F.";

      string validation_error="";
      if(!FTSValidatePortfolioPosition(candidate,validation_error))
        {
         error_message="Portfolio candidate validation failed: "+validation_error;
         return(false);
        }

      return(true);
     }

   bool BuildPersistedRecord(
      SFTSApprovedTradePlan &approved_plan,
      SFTSExecutionRecord &execution_record,
      SFTSExecutionLifecycleRegistrationResult &part4f_result,
      SFTSBrokerPositionSnapshot &broker_position,
      const datetime operation_time,
      SFTSPersistedTradePlanRecord &record,
      string &error_message)
     {
      record.Reset();
      error_message="";

      CFTSTradePlanPersistenceBuilder builder;

      if(!builder.BuildFromApprovedPlan(
            approved_plan,
            operation_time,
            record,
            error_message))
         return(false);

      record.execution_intent_id=execution_record.intent.intent_id;
      record.execution_record_id=execution_record.record_id;
      record.lifecycle_id=part4f_result.lifecycle.lifecycle_id;

      record.order_ticket=
         execution_record.execution_result.order_ticket;
      record.entry_deal_ticket=
         execution_record.execution_result.deal_ticket;
      record.position_ticket=broker_position.position_ticket;
      record.closing_deal_ticket=0;

      record.state=FTS_PERSISTED_PLAN_STATE_POSITION_OPEN;
      record.actual_entry_price=broker_position.open_price;
      record.current_stop_loss=broker_position.stop_loss;
      record.original_volume=approved_plan.approved_volume;
      record.current_volume=broker_position.volume;
      record.total_closed_volume=
         record.original_volume-record.current_volume;

      if(record.total_closed_volume<0.0)
         record.total_closed_volume=0.0;

      for(int index=0;
          index<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;
          index++)
        {
         record.targets[index].planned_volume=
            record.original_volume*
            record.targets[index].allocation_percent/
            100.0;
         record.targets[index].completed_volume=0.0;
         record.targets[index].state=
            record.targets[index].enabled ?
            FTS_PERSISTED_TARGET_STATE_PENDING :
            FTS_PERSISTED_TARGET_STATE_DISABLED;
        }

      record.execution_time=
         execution_record.execution_result.completion_time;
      record.position_open_time=broker_position.open_time;
      record.last_management_time=operation_time;
      record.partially_closed=
         record.total_closed_volume>
         FTS_POS_REG_INT_VOLUME_EPSILON;
      record.fully_closed=false;
      record.reconciliation_required=false;

      if(!builder.RefreshFingerprint(
            record,
            operation_time,
            "Confirmed position registered across downstream owners.",
            error_message))
         return(false);

      return(builder.VerifyFingerprint(record,error_message));
     }

   bool BuildAnalyticsSample(
      SFTSExecutionRecord &execution_record,
      SFTSBrokerPositionSnapshot &broker_position,
      const datetime operation_time,
      SFTSAnalyticsExecutionSample &sample,
      string &error_message)
     {
      sample.Reset();
      error_message="";

      sample.sample_id=execution_record.execution_result.execution_id;
      sample.request_id=execution_record.intent.intent_id;
      sample.order_ticket=execution_record.execution_result.order_ticket;
      sample.deal_ticket=execution_record.execution_result.deal_ticket;
      sample.position_ticket=broker_position.position_ticket;
      sample.symbol=broker_position.symbol;
      sample.source=FTS_ANALYTICS_SOURCE_TRADE_EXECUTION;

      if(execution_record.execution_result.filled)
         sample.outcome=FTS_ANALYTICS_EXECUTION_OUTCOME_FILLED;
      else if(execution_record.execution_result.partially_filled)
         sample.outcome=FTS_ANALYTICS_EXECUTION_OUTCOME_PARTIALLY_FILLED;
      else
         sample.outcome=FTS_ANALYTICS_EXECUTION_OUTCOME_FAILED;

      sample.requested_volume=
         execution_record.execution_result.requested_volume;
      sample.filled_volume=
         execution_record.execution_result.executed_volume;
      sample.requested_price=
         execution_record.execution_result.requested_price;
      sample.fill_price=
         execution_record.execution_result.executed_price;

      double point=SymbolInfoDouble(sample.symbol,SYMBOL_POINT);
      sample.slippage_points=
         point>0.0 ?
         MathAbs(sample.fill_price-sample.requested_price)/point :
         0.0;

      sample.retry_count=
         (int)execution_record.execution_result.attempts-1;

      if(sample.retry_count<0)
         sample.retry_count=0;

      sample.broker_retcode=
         (int)execution_record.execution_result.broker_retcode;
      sample.validation_latency_microseconds=0;
      sample.order_check_latency_microseconds=0;
      sample.order_send_latency_microseconds=0;
      sample.total_latency_microseconds=
         execution_record.execution_result.elapsed_microseconds;
      sample.request_time=
         execution_record.execution_result.request_time;
      sample.completion_time=
         execution_record.execution_result.completion_time;
      sample.sample_time=operation_time;
      sample.order_check_passed=execution_record.check_result.accepted;
      sample.broker_accepted=
         execution_record.execution_result.broker_accepted;
      sample.completed=
         execution_record.execution_result.successful;
      sample.successful=
         execution_record.execution_result.successful;
      sample.valid=true;
      sample.broker_message=
         execution_record.execution_result.broker_comment;

      if(sample.sample_id==0 ||
         sample.request_id==0 ||
         sample.position_ticket==0 ||
         StringLen(sample.symbol)==0 ||
         sample.outcome==FTS_ANALYTICS_EXECUTION_OUTCOME_NONE ||
         sample.sample_time<=0)
        {
         error_message="Analytics execution sample identity is incomplete.";
         return(false);
        }

      return(true);
     }

public:
   CFTSPositionRegistrationIntegrationCoordinator()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_portfolio=NULL;
      m_persistence=NULL;
      m_analytics=NULL;
      m_state=FTS_POS_REG_INT_STATE_CREATED;
      m_cycle_id=0;
      m_next_operation_id=1;
      m_next_portfolio_position_id=1;
      ArrayResize(m_registered_position_tickets,0);
      ArrayResize(m_registered_lifecycle_ids,0);
      ArrayResize(m_registered_execution_ids,0);
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
     }

   bool Configure(
      CFTSPortfolioEngine *portfolio_engine,
      CFTSTradePlanPersistenceRepository *persistence_repository,
      CFTSAnalyticsEngine *analytics_engine,
      const SFTSPosRegIntPolicy &policy,
      string &error_message)
     {
      error_message="";
      string validation_error="";

      if(!policy.Validate(validation_error))
        {
         m_state=FTS_POS_REG_INT_STATE_FAILED;
         error_message=validation_error;
         return(false);
        }

      if(portfolio_engine==NULL ||
         persistence_repository==NULL ||
         analytics_engine==NULL)
        {
         m_state=FTS_POS_REG_INT_STATE_FAILED;
         error_message="Position registration coordinator received a null dependency.";
         return(false);
        }

      if(!portfolio_engine.IsInitialized() ||
         !portfolio_engine.IsRunning())
        {
         m_state=FTS_POS_REG_INT_STATE_FAILED;
         error_message="Portfolio Engine must be initialized and running.";
         return(false);
        }

      if(!analytics_engine.IsInitialized() ||
         !analytics_engine.IsRunning())
        {
         m_state=FTS_POS_REG_INT_STATE_FAILED;
         error_message="Analytics Engine must be initialized and running.";
         return(false);
        }

      m_policy=policy;
      m_portfolio=portfolio_engine;
      m_persistence=persistence_repository;
      m_analytics=analytics_engine;
      m_configured=true;
      m_state=FTS_POS_REG_INT_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong cycle_id,
                   const datetime cycle_start_time,
                   SFTSPosRegIntResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(0,
                       cycle_start_time,
                       FTS_POS_REG_INT_ISSUE_NOT_CONFIGURED,
                       "Position registration coordinator is not configured.",
                       result,
                       error_message));

      if(cycle_id==0 || cycle_start_time<=0)
         return(Reject(0,
                       cycle_start_time,
                       FTS_POS_REG_INT_ISSUE_INVALID_CYCLE,
                       "Position registration cycle identity is invalid.",
                       result,
                       error_message));

      m_cycle_id=cycle_id;
      m_cycle_active=true;
      m_invalidated=false;
      m_state=FTS_POS_REG_INT_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_POS_REG_INT_STATE_CYCLE_ACTIVE;
      result.issue=FTS_POS_REG_INT_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.message="Position registration integration cycle started.";
      result.trading_authority_enabled=false;
      result.broker_operation_performed=false;

      if(!BuildOperation(result.operation_id,
                         true,
                         result.issue,
                         cycle_start_time,
                         result.message,
                         result.operation_result,
                         error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool RegisterConfirmedPosition(
      SFTSExecutionLifecycleRegistrationResult &part4f_result,
      SFTSExecutionRecord &execution_record,
      SFTSBrokerPositionSnapshot &broker_position,
      SFTSApprovedTradePlan &approved_plan,
      const datetime operation_time,
      SFTSPosRegIntResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";

      if(!m_configured)
         return(Reject(broker_position.position_ticket,
                       operation_time,
                       FTS_POS_REG_INT_ISSUE_NOT_CONFIGURED,
                       "Position registration coordinator is not configured.",
                       result,
                       error_message));

      if(!m_cycle_active || m_invalidated)
         return(Reject(broker_position.position_ticket,
                       operation_time,
                       FTS_POS_REG_INT_ISSUE_INVALID_STATE,
                       "No active position registration cycle exists.",
                       result,
                       error_message));

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.position_ticket=broker_position.position_ticket;
      result.managed_position_id=
         part4f_result.managed_position.managed_position_id;
      result.lifecycle_id=part4f_result.lifecycle.lifecycle_id;
      result.operation_time=operation_time;
      result.position_registered=part4f_result.managed_position_registered;
      result.lifecycle_registered=part4f_result.lifecycle_registered;
      result.trading_authority_enabled=false;
      result.broker_operation_performed=false;

      ENUM_FTS_POS_REG_INT_ISSUE validation_issue=
         FTS_POS_REG_INT_ISSUE_NONE;
      string validation_message="";

      if(!ValidateInput(part4f_result,
                        execution_record,
                        broker_position,
                        approved_plan,
                        operation_time,
                        validation_issue,
                        validation_message))
         return(Reject(broker_position.position_ticket,
                       operation_time,
                       validation_issue,
                       validation_message,
                       result,
                       error_message));

      m_state=FTS_POS_REG_INT_STATE_VALIDATED;

      SFTSPortfolioPosition portfolio_candidate;
      portfolio_candidate.Reset();

      if(!BuildPortfolioPosition(part4f_result,
                                 broker_position,
                                 portfolio_candidate,
                                 validation_message))
         return(PartialCommit(
            FTS_POS_REG_INT_ISSUE_PORTFOLIO_BUILD_FAILED,
            "Position/Lifecycle exist, but Portfolio candidate failed: "+
            validation_message,
            operation_time,
            result,
            error_message));

      SFTSPortfolioPosition registered_portfolio;
      registered_portfolio.Reset();
      SFTSPortfolioRegistryOperationResult portfolio_operation;
      portfolio_operation.Reset();

      if(!m_portfolio.RegisterPosition(
            portfolio_candidate,
            registered_portfolio,
            portfolio_operation,
            validation_message))
        {
         result.portfolio_position=registered_portfolio;
         result.portfolio_result=portfolio_operation;

         return(PartialCommit(
            FTS_POS_REG_INT_ISSUE_PORTFOLIO_REG_FAILED,
            "Position/Lifecycle exist, but Portfolio registration failed: "+
            validation_message,
            operation_time,
            result,
            error_message));
        }

      result.portfolio_registered=true;
      result.portfolio_position=registered_portfolio;
      result.portfolio_result=portfolio_operation;
      result.portfolio_position_id=
         registered_portfolio.portfolio_position_id;
      m_state=FTS_POS_REG_INT_STATE_PORTFOLIO_DONE;

      SFTSPersistedTradePlanRecord persisted_record;
      persisted_record.Reset();

      if(!BuildPersistedRecord(approved_plan,
                               execution_record,
                               part4f_result,
                               broker_position,
                               operation_time,
                               persisted_record,
                               validation_message))
        {
         result.persisted_record=persisted_record;

         return(PartialCommit(
            FTS_POS_REG_INT_ISSUE_PERSISTENCE_BUILD_FAILED,
            "Portfolio is registered, but persistence build failed: "+
            validation_message,
            operation_time,
            result,
            error_message));
        }

      if(!m_persistence.Save(persisted_record,validation_message))
        {
         result.persisted_record=persisted_record;
         result.persistence_record_id=
            persisted_record.persistence_record_id;

         return(PartialCommit(
            FTS_POS_REG_INT_ISSUE_PERSISTENCE_SAVE_FAILED,
            "Portfolio is registered, but durable persistence failed: "+
            validation_message,
            operation_time,
            result,
            error_message));
        }

      result.persistence_committed=true;
      result.persisted_record=persisted_record;
      result.persistence_record_id=
         persisted_record.persistence_record_id;
      m_state=FTS_POS_REG_INT_STATE_PERSISTENCE_DONE;

      SFTSAnalyticsExecutionSample analytics_sample;
      analytics_sample.Reset();

      bool analytics_built=BuildAnalyticsSample(
         execution_record,
         broker_position,
         operation_time,
         analytics_sample,
         validation_message);

      bool analytics_published=false;
      SFTSAnalyticsRegistryOperationResult analytics_operation;
      analytics_operation.Reset();

      if(analytics_built)
        {
         analytics_published=m_analytics.AddExecutionSample(
            analytics_sample,
            analytics_operation,
            validation_message);
        }

      result.analytics_sample=analytics_sample;
      result.analytics_result=analytics_operation;
      result.analytics_published=analytics_published;

      if(!analytics_built || !analytics_published)
        {
         result.analytics_warning=true;
         result.issue=FTS_POS_REG_INT_ISSUE_ANALYTICS_PUBLISH_WARNING;
         result.error_message=validation_message;
        }
      else
        {
         m_state=FTS_POS_REG_INT_STATE_ANALYTICS_DONE;
        }

      if(!AppendULong(m_registered_position_tickets,
                      broker_position.position_ticket) ||
         !AppendULong(m_registered_lifecycle_ids,
                      part4f_result.lifecycle.lifecycle_id) ||
         !AppendULong(m_registered_execution_ids,
                      execution_record.execution_result.execution_id))
        {
         return(PartialCommit(
            FTS_POS_REG_INT_ISSUE_INTERNAL_FAILURE,
            "Registration completed externally, but duplicate registry allocation failed.",
            operation_time,
            result,
            error_message));
        }

      m_state=FTS_POS_REG_INT_STATE_COMPLETE;
      result.state=FTS_POS_REG_INT_STATE_COMPLETE;
      result.accepted=true;
      result.partial_commit=false;
      result.recovery_required=false;
      result.trading_authority_enabled=false;
      result.broker_operation_performed=false;
      result.message=
         result.analytics_warning ?
         "Position registration completed with Analytics publication warning." :
         "Position registration completed across all downstream owners.";

      if(!BuildOperation(result.operation_id,
                         true,
                         result.issue,
                         operation_time,
                         result.message,
                         result.operation_result,
                         error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool InvalidateCycle(const ulong cycle_id,
                        const datetime invalidation_time,
                        const string reason,
                        SFTSPosRegIntResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";

      if(cycle_id==0 || cycle_id!=m_cycle_id)
         return(Reject(0,
                       invalidation_time,
                       FTS_POS_REG_INT_ISSUE_STALE_CYCLE,
                       "Invalidation references another registration cycle.",
                       result,
                       error_message));

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_POS_REG_INT_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_POS_REG_INT_STATE_INVALIDATED;
      result.issue=FTS_POS_REG_INT_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.recovery_required=true;
      result.trading_authority_enabled=false;
      result.broker_operation_performed=false;
      result.message=reason;

      if(StringLen(result.message)==0)
         result.message="Position registration cycle invalidated.";

      if(!BuildOperation(result.operation_id,
                         false,
                         result.issue,
                         invalidation_time,
                         result.message,
                         result.operation_result,
                         error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const
     {
      return(m_configured);
     }

   bool IsCycleActive() const
     {
      return(m_cycle_active && !m_invalidated);
     }

   ENUM_FTS_POS_REG_INT_STATE State() const
     {
      return(m_state);
     }
  };

#endif // FTS_POSITION_REGISTRATION_INTEGRATION_COORDINATOR_MQH
