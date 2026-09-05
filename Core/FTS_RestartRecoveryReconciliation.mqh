//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_RestartRecoveryReconciliation.mqh                   |
//| Purpose: Reconcile durable trade plans with broker positions.    |
//+------------------------------------------------------------------+
#ifndef FTS_RESTART_RECOVERY_RECONCILIATION_MQH
#define FTS_RESTART_RECOVERY_RECONCILIATION_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_TradePlanPersistence.mqh>

//+------------------------------------------------------------------+
//| Version.                                                         |
//+------------------------------------------------------------------+
#define FTS_RESTART_RECONCILIATION_VERSION_MAJOR             1
#define FTS_RESTART_RECONCILIATION_VERSION_MINOR             0
#define FTS_RESTART_RECONCILIATION_VERSION_PATCH             0

#define FTS_RESTART_RECONCILIATION_SCHEMA_VERSION         26034
#define FTS_RESTART_RECONCILIATION_MAX_TEXT_LENGTH          256

#define FTS_RESTART_RECONCILIATION_PRICE_EPSILON       0.0000000001
#define FTS_RESTART_RECONCILIATION_VOLUME_EPSILON      0.00000001

//+------------------------------------------------------------------+
//| Final restart-reconciliation state.                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_RESTART_RECONCILIATION_STATE
  {
   FTS_RESTART_RECONCILIATION_NONE = 0,

   // Persistence and broker state agree.
   FTS_RESTART_RECONCILIATION_MATCHED,

   // Broker state is valid and persistence was safely updated.
   FTS_RESTART_RECONCILIATION_UPDATED,

   // Position is confirmed closed and persistence was closed.
   FTS_RESTART_RECONCILIATION_CLOSED,

   // Broker state requires explicit operator or Recovery intervention.
   FTS_RESTART_RECONCILIATION_MANUAL_REVIEW,

   // Persistence or input state is invalid.
   FTS_RESTART_RECONCILIATION_INVALID
  };

//+------------------------------------------------------------------+
//| Typed reconciliation problem.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_RESTART_RECONCILIATION_ISSUE
  {
   FTS_RESTART_RECONCILIATION_ISSUE_NONE = 0,

   FTS_RESTART_RECONCILIATION_ISSUE_INVALID_POLICY,
   FTS_RESTART_RECONCILIATION_ISSUE_INVALID_BROKER_SNAPSHOT,
   FTS_RESTART_RECONCILIATION_ISSUE_INVALID_PERSISTED_RECORD,
   FTS_RESTART_RECONCILIATION_ISSUE_PERSISTENCE_FINGERPRINT,

   FTS_RESTART_RECONCILIATION_ISSUE_OWNERSHIP_UNCONFIRMED,
   FTS_RESTART_RECONCILIATION_ISSUE_POSITION_TICKET,
   FTS_RESTART_RECONCILIATION_ISSUE_SYMBOL,
   FTS_RESTART_RECONCILIATION_ISSUE_DIRECTION,

   FTS_RESTART_RECONCILIATION_ISSUE_POSITION_MISSING,
   FTS_RESTART_RECONCILIATION_ISSUE_UNEXPECTED_POSITION,

   FTS_RESTART_RECONCILIATION_ISSUE_ENTRY_PRICE,
   FTS_RESTART_RECONCILIATION_ISSUE_VOLUME_INCREASED,
   FTS_RESTART_RECONCILIATION_ISSUE_VOLUME_REDUCED,
   FTS_RESTART_RECONCILIATION_ISSUE_VOLUME_ACCOUNTING,

   FTS_RESTART_RECONCILIATION_ISSUE_STOP_LOSS_WEAKER,
   FTS_RESTART_RECONCILIATION_ISSUE_STOP_LOSS_SAFER,
   FTS_RESTART_RECONCILIATION_ISSUE_STOP_LOSS_MISSING,

   FTS_RESTART_RECONCILIATION_ISSUE_BROKER_TP_UNEXPECTED,
   FTS_RESTART_RECONCILIATION_ISSUE_POSITION_CLOSED,

   FTS_RESTART_RECONCILIATION_ISSUE_PERSISTENCE_UPDATE,
   FTS_RESTART_RECONCILIATION_ISSUE_RECONCILIATION_REQUIRED
  };

//+------------------------------------------------------------------+
//| Broker SL relationship to persisted SL.                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_RESTART_SL_RELATION
  {
   FTS_RESTART_SL_RELATION_UNKNOWN = 0,
   FTS_RESTART_SL_RELATION_EQUAL,
   FTS_RESTART_SL_RELATION_SAFER,
   FTS_RESTART_SL_RELATION_WEAKER,
   FTS_RESTART_SL_RELATION_MISSING
  };

//+------------------------------------------------------------------+
//| State text.                                                      |
//+------------------------------------------------------------------+
string FTSRestartReconciliationStateToString(
   const ENUM_FTS_RESTART_RECONCILIATION_STATE state)
  {
   switch(state)
     {
      case FTS_RESTART_RECONCILIATION_NONE:
         return("NONE");

      case FTS_RESTART_RECONCILIATION_MATCHED:
         return("MATCHED");

      case FTS_RESTART_RECONCILIATION_UPDATED:
         return("UPDATED");

      case FTS_RESTART_RECONCILIATION_CLOSED:
         return("CLOSED");

      case FTS_RESTART_RECONCILIATION_MANUAL_REVIEW:
         return("MANUAL_REVIEW");

      case FTS_RESTART_RECONCILIATION_INVALID:
         return("INVALID");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Issue text.                                                      |
//+------------------------------------------------------------------+
string FTSRestartReconciliationIssueToString(
   const ENUM_FTS_RESTART_RECONCILIATION_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_RESTART_RECONCILIATION_ISSUE_NONE:
         return("NONE");

      case FTS_RESTART_RECONCILIATION_ISSUE_INVALID_POLICY:
         return("INVALID_POLICY");

      case FTS_RESTART_RECONCILIATION_ISSUE_INVALID_BROKER_SNAPSHOT:
         return("INVALID_BROKER_SNAPSHOT");

      case FTS_RESTART_RECONCILIATION_ISSUE_INVALID_PERSISTED_RECORD:
         return("INVALID_PERSISTED_RECORD");

      case FTS_RESTART_RECONCILIATION_ISSUE_PERSISTENCE_FINGERPRINT:
         return("PERSISTENCE_FINGERPRINT");

      case FTS_RESTART_RECONCILIATION_ISSUE_OWNERSHIP_UNCONFIRMED:
         return("OWNERSHIP_UNCONFIRMED");

      case FTS_RESTART_RECONCILIATION_ISSUE_POSITION_TICKET:
         return("POSITION_TICKET");

      case FTS_RESTART_RECONCILIATION_ISSUE_SYMBOL:
         return("SYMBOL");

      case FTS_RESTART_RECONCILIATION_ISSUE_DIRECTION:
         return("DIRECTION");

      case FTS_RESTART_RECONCILIATION_ISSUE_POSITION_MISSING:
         return("POSITION_MISSING");

      case FTS_RESTART_RECONCILIATION_ISSUE_UNEXPECTED_POSITION:
         return("UNEXPECTED_POSITION");

      case FTS_RESTART_RECONCILIATION_ISSUE_ENTRY_PRICE:
         return("ENTRY_PRICE");

      case FTS_RESTART_RECONCILIATION_ISSUE_VOLUME_INCREASED:
         return("VOLUME_INCREASED");

      case FTS_RESTART_RECONCILIATION_ISSUE_VOLUME_REDUCED:
         return("VOLUME_REDUCED");

      case FTS_RESTART_RECONCILIATION_ISSUE_VOLUME_ACCOUNTING:
         return("VOLUME_ACCOUNTING");

      case FTS_RESTART_RECONCILIATION_ISSUE_STOP_LOSS_WEAKER:
         return("STOP_LOSS_WEAKER");

      case FTS_RESTART_RECONCILIATION_ISSUE_STOP_LOSS_SAFER:
         return("STOP_LOSS_SAFER");

      case FTS_RESTART_RECONCILIATION_ISSUE_STOP_LOSS_MISSING:
         return("STOP_LOSS_MISSING");

      case FTS_RESTART_RECONCILIATION_ISSUE_BROKER_TP_UNEXPECTED:
         return("BROKER_TP_UNEXPECTED");

      case FTS_RESTART_RECONCILIATION_ISSUE_POSITION_CLOSED:
         return("POSITION_CLOSED");

      case FTS_RESTART_RECONCILIATION_ISSUE_PERSISTENCE_UPDATE:
         return("PERSISTENCE_UPDATE");

      case FTS_RESTART_RECONCILIATION_ISSUE_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| SL relationship text.                                           |
//+------------------------------------------------------------------+
string FTSRestartSLRelationToString(
   const ENUM_FTS_RESTART_SL_RELATION relation)
  {
   switch(relation)
     {
      case FTS_RESTART_SL_RELATION_UNKNOWN:
         return("UNKNOWN");

      case FTS_RESTART_SL_RELATION_EQUAL:
         return("EQUAL");

      case FTS_RESTART_SL_RELATION_SAFER:
         return("SAFER");

      case FTS_RESTART_SL_RELATION_WEAKER:
         return("WEAKER");

      case FTS_RESTART_SL_RELATION_MISSING:
         return("MISSING");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Bounded text.                                                    |
//+------------------------------------------------------------------+
string FTSRestartTrimText(
   const string value,
   const int    maximum_length)
  {
   if(maximum_length<=0)
      return("");

   if(StringLen(value)<=maximum_length)
      return(value);

   return(StringSubstr(value,0,maximum_length));
  }

//+------------------------------------------------------------------+
//| Explicit numeric comparison.                                    |
//+------------------------------------------------------------------+
bool FTSRestartNearlyEqual(
   const double first,
   const double second,
   const double tolerance)
  {
   if(!MathIsValidNumber(first) ||
      !MathIsValidNumber(second) ||
      !MathIsValidNumber(tolerance) ||
      tolerance<0.0)
      return(false);

   return(MathAbs(first-second)<=tolerance);
  }

//+------------------------------------------------------------------+
//| Broker position state supplied by the broker adapter.            |
//+------------------------------------------------------------------+
struct SFTSRestartBrokerPositionSnapshot
  {
   ulong position_ticket;
   ulong identifier;
   ulong opening_order_ticket;
   ulong opening_deal_ticket;

   string symbol;
   ENUM_FTS_APPROVED_TRADE_DIRECTION direction;

   double volume;
   double entry_price;
   double stop_loss;
   double take_profit;

   long magic_number;

   datetime open_time;
   datetime snapshot_time;

   bool position_exists;
   bool strategy_ownership_confirmed;
   bool symbol_trade_state_current;
   bool synchronized;
   bool valid;

   string ownership_evidence;
   string error_message;

   void Reset()
     {
      position_ticket=0;
      identifier=0;
      opening_order_ticket=0;
      opening_deal_ticket=0;

      symbol="";
      direction=FTS_APPROVED_DIRECTION_NONE;

      volume=0.0;
      entry_price=0.0;
      stop_loss=0.0;
      take_profit=0.0;

      magic_number=0;

      open_time=0;
      snapshot_time=0;

      position_exists=false;
      strategy_ownership_confirmed=false;
      symbol_trade_state_current=false;
      synchronized=false;
      valid=false;

      ownership_evidence="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Broker position snapshot is not marked valid.";

         return(false);
        }

      if(snapshot_time<=0)
        {
         validation_error=
            "Broker position snapshot has no snapshot time.";

         return(false);
        }

      if(!position_exists)
         return(true);

      if(position_ticket==0)
        {
         validation_error=
            "Existing broker position has no ticket.";

         return(false);
        }

      if(StringLen(symbol)<=0)
        {
         validation_error=
            "Existing broker position has no symbol.";

         return(false);
        }

      if(direction==FTS_APPROVED_DIRECTION_NONE)
        {
         validation_error=
            "Existing broker position has no direction.";

         return(false);
        }

      if(!MathIsValidNumber(volume) || volume<=0.0)
        {
         validation_error=
            "Existing broker position has invalid volume.";

         return(false);
        }

      if(!MathIsValidNumber(entry_price) || entry_price<=0.0)
        {
         validation_error=
            "Existing broker position has invalid Entry price.";

         return(false);
        }

      if(!MathIsValidNumber(stop_loss) || stop_loss<0.0)
        {
         validation_error=
            "Existing broker position has invalid Stop-Loss.";

         return(false);
        }

      if(!MathIsValidNumber(take_profit) || take_profit<0.0)
        {
         validation_error=
            "Existing broker position has invalid Take-Profit.";

         return(false);
        }

      if(open_time<=0 || open_time>snapshot_time)
        {
         validation_error=
            "Existing broker position has invalid opening time.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Restart-reconciliation policy.                                  |
//+------------------------------------------------------------------+
struct SFTSRestartReconciliationPolicy
  {
   double price_tolerance;
   double volume_tolerance;

   bool require_strategy_ownership;
   bool require_matching_position_ticket;
   bool require_matching_symbol;
   bool require_matching_direction;

   bool allow_safe_volume_reduction;
   bool allow_safer_stop_loss_update;
   bool allow_position_closed_reconciliation;

   bool reject_missing_stop_loss;
   bool reject_unexpected_broker_take_profit;

   bool require_synchronized_broker_state;
   bool require_current_symbol_trade_state;

   bool valid;

   void Reset()
     {
      price_tolerance=0.0;
      volume_tolerance=0.0;

      require_strategy_ownership=true;
      require_matching_position_ticket=true;
      require_matching_symbol=true;
      require_matching_direction=true;

      allow_safe_volume_reduction=true;
      allow_safer_stop_loss_update=true;
      allow_position_closed_reconciliation=true;

      reject_missing_stop_loss=true;
      reject_unexpected_broker_take_profit=false;

      require_synchronized_broker_state=true;
      require_current_symbol_trade_state=true;

      valid=false;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Restart-reconciliation policy is not marked valid.";

         return(false);
        }

      if(!MathIsValidNumber(price_tolerance) ||
         price_tolerance<=0.0)
        {
         validation_error=
            "Restart-reconciliation price tolerance is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(volume_tolerance) ||
         volume_tolerance<=0.0)
        {
         validation_error=
            "Restart-reconciliation volume tolerance is invalid.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Restart-reconciliation result.                                  |
//+------------------------------------------------------------------+
struct SFTSRestartReconciliationResult
  {
   ENUM_FTS_RESTART_RECONCILIATION_STATE state;
   ENUM_FTS_RESTART_RECONCILIATION_ISSUE issue;
   ENUM_FTS_RESTART_SL_RELATION stop_loss_relation;

   ulong persistence_record_id;
   ulong approved_plan_id;
   ulong position_ticket;

   double persisted_volume_before;
   double broker_volume;
   double reconciled_volume;

   double persisted_stop_loss_before;
   double broker_stop_loss;
   double reconciled_stop_loss;

   datetime evaluation_time;

   bool reconciled;
   bool management_may_resume;
   bool recovery_gate_may_open;

   bool persistence_changed;
   bool persistence_save_required;

   bool manual_intervention_required;
   bool gate_closure_required;

   bool broker_position_exists;
   bool valid;

   string message;
   string error_message;

   SFTSOperationResult operation_result;

   void Reset()
     {
      state=FTS_RESTART_RECONCILIATION_NONE;
      issue=FTS_RESTART_RECONCILIATION_ISSUE_NONE;
      stop_loss_relation=FTS_RESTART_SL_RELATION_UNKNOWN;

      persistence_record_id=0;
      approved_plan_id=0;
      position_ticket=0;

      persisted_volume_before=0.0;
      broker_volume=0.0;
      reconciled_volume=0.0;

      persisted_stop_loss_before=0.0;
      broker_stop_loss=0.0;
      reconciled_stop_loss=0.0;

      evaluation_time=0;

      reconciled=false;
      management_may_resume=false;
      recovery_gate_may_open=false;

      persistence_changed=false;
      persistence_save_required=false;

      manual_intervention_required=false;
      gate_closure_required=true;

      broker_position_exists=false;
      valid=false;

      message="";
      error_message="";

      operation_result.Reset();
     }

   bool IsReconciled() const
     {
      return(
         valid &&
         reconciled &&
         (state==FTS_RESTART_RECONCILIATION_MATCHED ||
          state==FTS_RESTART_RECONCILIATION_UPDATED ||
          state==FTS_RESTART_RECONCILIATION_CLOSED));
     }

   bool CanResumeManagement() const
     {
      return(
         IsReconciled() &&
         management_may_resume &&
         broker_position_exists &&
         !manual_intervention_required);
     }

   bool CanOpenRecoveryGate() const
     {
      return(
         IsReconciled() &&
         recovery_gate_may_open &&
         !persistence_save_required &&
         !manual_intervention_required &&
         !gate_closure_required);
     }

   bool RequiresPersistenceSave() const
     {
      return(valid && persistence_save_required);
     }

   bool RequiresManualIntervention() const
     {
      if(!valid)
         return(true);

      return(manual_intervention_required);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Restart-reconciliation result is not marked valid.";

         return(false);
        }

      if(state==FTS_RESTART_RECONCILIATION_NONE)
        {
         validation_error=
            "Restart-reconciliation result has no state.";

         return(false);
        }

      if(persistence_record_id==0 || approved_plan_id==0)
        {
         validation_error=
            "Restart-reconciliation result has missing persistence identity.";

         return(false);
        }

      if(evaluation_time<=0)
        {
         validation_error=
            "Restart-reconciliation result has invalid evaluation time.";

         return(false);
        }

      if(reconciled)
        {
         if(state!=FTS_RESTART_RECONCILIATION_MATCHED &&
            state!=FTS_RESTART_RECONCILIATION_UPDATED &&
            state!=FTS_RESTART_RECONCILIATION_CLOSED)
           {
            validation_error=
               "Reconciled result has an invalid state.";

            return(false);
           }

         if(manual_intervention_required)
           {
            validation_error=
               "Reconciled result requests manual intervention.";

            return(false);
           }
        }
      else
        {
         if(recovery_gate_may_open ||
            management_may_resume)
           {
            validation_error=
               "Unreconciled result permits runtime authority.";

            return(false);
           }
        }

      if(persistence_changed && !persistence_save_required)
        {
         validation_error=
            "Changed persistence is not marked for saving.";

         return(false);
        }

      if(recovery_gate_may_open &&
         persistence_save_required)
        {
         validation_error=
            "Recovery Gate cannot open before persistence save.";

         return(false);
        }

      string operation_error="";

      if(!operation_result.Validate(operation_error))
        {
         validation_error=
            "Restart-reconciliation operation result is invalid: "+
            operation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Restart Recovery reconciler.                                    |
//+------------------------------------------------------------------+
class CFTSRestartRecoveryReconciler
  {
private:
   CFTSTradePlanPersistenceBuilder m_persistence_builder;
   ulong m_next_operation_id;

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

   ENUM_FTS_RESTART_SL_RELATION DetermineStopLossRelation(
      const SFTSPersistedTradePlanRecord &record,
      const SFTSRestartBrokerPositionSnapshot   &broker,
      const double                        tolerance)
     {
      if(broker.stop_loss<=0.0)
         return(FTS_RESTART_SL_RELATION_MISSING);

      if(FTSRestartNearlyEqual(
            broker.stop_loss,
            record.current_stop_loss,
            tolerance))
         return(FTS_RESTART_SL_RELATION_EQUAL);

      if(record.direction==FTS_APPROVED_DIRECTION_BUY)
        {
         if(broker.stop_loss>record.current_stop_loss)
            return(FTS_RESTART_SL_RELATION_SAFER);

         return(FTS_RESTART_SL_RELATION_WEAKER);
        }

      if(record.direction==FTS_APPROVED_DIRECTION_SELL)
        {
         if(broker.stop_loss<record.current_stop_loss)
            return(FTS_RESTART_SL_RELATION_SAFER);

         return(FTS_RESTART_SL_RELATION_WEAKER);
        }

      return(FTS_RESTART_SL_RELATION_UNKNOWN);
     }

   bool BuildSafetyFailure(
      const SFTSPersistedTradePlanRecord       &record,
      const SFTSRestartBrokerPositionSnapshot         &broker,
      const datetime                            evaluation_time,
      const ENUM_FTS_RESTART_RECONCILIATION_ISSUE issue,
      const string                              field_name,
      const string                              message,
      SFTSRestartReconciliationResult          &result,
      string                                   &error_message)
     {
      result.state=
         FTS_RESTART_RECONCILIATION_MANUAL_REVIEW;

      result.issue=issue;
      result.reconciled=false;
      result.management_may_resume=false;
      result.recovery_gate_may_open=false;

      result.persistence_changed=false;
      result.persistence_save_required=false;

      result.manual_intervention_required=true;
      result.gate_closure_required=true;

      result.message=
         FTSRestartTrimText(
            message,
            FTS_RESTART_RECONCILIATION_MAX_TEXT_LENGTH);

      result.error_message=result.message;

      string operation_error="";

      if(!FTSBuildSafetyRejectionResult(
            NextOperationId(),
            record.analysis_cycle_id,
            0,
            record.persistence_record_id,
            FTS_OPERATION_COMPONENT_RECOVERY,
            FTS_OPERATION_COMPONENT_POSITION_MANAGEMENT,
            broker.snapshot_time,
            0,
            (int)issue,
            field_name,
            result.message,
            result.operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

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

   bool BuildInvalidFailure(
      const SFTSPersistedTradePlanRecord       &record,
      const SFTSRestartBrokerPositionSnapshot         &broker,
      const datetime                            evaluation_time,
      const ENUM_FTS_RESTART_RECONCILIATION_ISSUE issue,
      const string                              field_name,
      const string                              message,
      const string                              detailed_error,
      SFTSRestartReconciliationResult          &result,
      string                                   &error_message)
     {
      result.state=
         FTS_RESTART_RECONCILIATION_INVALID;

      result.issue=issue;
      result.reconciled=false;
      result.management_may_resume=false;
      result.recovery_gate_may_open=false;

      result.persistence_changed=false;
      result.persistence_save_required=false;

      result.manual_intervention_required=true;
      result.gate_closure_required=true;

      result.message=
         FTSRestartTrimText(
            message,
            FTS_RESTART_RECONCILIATION_MAX_TEXT_LENGTH);

      result.error_message=
         FTSRestartTrimText(
            detailed_error,
            FTS_RESTART_RECONCILIATION_MAX_TEXT_LENGTH);

      string operation_error="";

      if(!FTSBuildEngineFailureResult(
            NextOperationId(),
            record.analysis_cycle_id,
            0,
            record.persistence_record_id,
            FTS_OPERATION_COMPONENT_RECOVERY,
            FTS_OPERATION_COMPONENT_TRADE_LIFECYCLE,
            broker.snapshot_time,
            0,
            (int)issue,
            field_name,
            result.message,
            result.error_message,
            result.operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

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

   bool BuildSuccess(
      const SFTSPersistedTradePlanRecord &record,
      const SFTSRestartBrokerPositionSnapshot   &broker,
      const datetime                      evaluation_time,
      const ENUM_FTS_RESTART_RECONCILIATION_STATE state,
      const ENUM_FTS_RESTART_RECONCILIATION_ISSUE issue,
      const bool persistence_changed,
      const bool broker_position_exists,
      const string message,
      SFTSRestartReconciliationResult &result,
      string &error_message)
     {
      result.state=state;
      result.issue=issue;

      result.reconciled=true;
      result.broker_position_exists=broker_position_exists;

      result.management_may_resume=
         broker_position_exists;

      result.persistence_changed=
         persistence_changed;

      result.persistence_save_required=
         persistence_changed;

      result.recovery_gate_may_open=
         !persistence_changed;

      result.manual_intervention_required=false;
      result.gate_closure_required=
         persistence_changed;

      result.reconciled_volume=
         record.current_volume;

      result.reconciled_stop_loss=
         record.current_stop_loss;

      result.message=
         FTSRestartTrimText(
            message,
            FTS_RESTART_RECONCILIATION_MAX_TEXT_LENGTH);

      result.error_message="";

      string operation_error="";

      if(!FTSBuildCoreCommittedResult(
            NextOperationId(),
            record.analysis_cycle_id,
            0,
            record.persistence_record_id,
            FTS_OPERATION_COMPONENT_RECOVERY,
            FTS_OPERATION_COMPONENT_TRADE_LIFECYCLE,
            broker.snapshot_time,
            0,
            result.message,
            result.operation_result,
            operation_error))
        {
         error_message=operation_error;
         return(false);
        }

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

public:
   CFTSRestartRecoveryReconciler()
     {
      m_next_operation_id=1;
     }

   void Reset()
     {
      m_next_operation_id=1;
      m_persistence_builder.Reset();
     }

   bool Reconcile(
      SFTSPersistedTradePlanRecord       &record,
      const SFTSRestartBrokerPositionSnapshot   &broker,
      const SFTSRestartReconciliationPolicy &policy,
      const datetime                      evaluation_time,
      SFTSRestartReconciliationResult   &result,
      string                            &error_message)
     {
      result.Reset();
      error_message="";

      result.persistence_record_id=
         record.persistence_record_id;

      result.approved_plan_id=
         record.approved_plan_id;

      result.position_ticket=
         broker.position_ticket;

      result.persisted_volume_before=
         record.current_volume;

      result.broker_volume=
         broker.volume;

      result.persisted_stop_loss_before=
         record.current_stop_loss;

      result.broker_stop_loss=
         broker.stop_loss;

      result.evaluation_time=evaluation_time;
      result.broker_position_exists=broker.position_exists;

      string policy_error="";

      if(!policy.Validate(policy_error))
        {
         return(
            BuildInvalidFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_INVALID_POLICY,
               "reconciliation_policy",
               "Restart-reconciliation policy is invalid.",
               policy_error,
               result,
               error_message));
        }

      if(evaluation_time<=0)
        {
         return(
            BuildInvalidFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_INVALID_BROKER_SNAPSHOT,
               "evaluation_time",
               "Restart-reconciliation evaluation time is invalid.",
               "Evaluation time must be positive.",
               result,
               error_message));
        }

      string record_error="";

      if(!record.Validate(record_error))
        {
         return(
            BuildInvalidFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_INVALID_PERSISTED_RECORD,
               "persisted_record",
               "Persisted trade-plan record is invalid.",
               record_error,
               result,
               error_message));
        }

      if(!m_persistence_builder.VerifyFingerprint(
            record,
            record_error))
        {
         return(
            BuildInvalidFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_PERSISTENCE_FINGERPRINT,
               "persistence_fingerprint",
               "Persisted trade-plan fingerprint verification failed.",
               record_error,
               result,
               error_message));
        }

      string broker_error="";

      if(!broker.Validate(broker_error))
        {
         return(
            BuildInvalidFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_INVALID_BROKER_SNAPSHOT,
               "broker_snapshot",
               "Broker position snapshot is invalid.",
               broker_error,
               result,
               error_message));
        }

      if(policy.require_synchronized_broker_state &&
         !broker.synchronized)
        {
         return(
            BuildSafetyFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_INVALID_BROKER_SNAPSHOT,
               "synchronized",
               "Broker position state is not synchronized.",
               result,
               error_message));
        }

      if(policy.require_current_symbol_trade_state &&
         !broker.symbol_trade_state_current)
        {
         return(
            BuildSafetyFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_INVALID_BROKER_SNAPSHOT,
               "symbol_trade_state",
               "Broker symbol trade state is not current.",
               result,
               error_message));
        }

      if(!broker.position_exists)
        {
         if(record.fully_closed ||
            record.state==FTS_PERSISTED_PLAN_STATE_CLOSED)
           {
            result.stop_loss_relation=
               FTS_RESTART_SL_RELATION_UNKNOWN;

            return(
               BuildSuccess(
                  record,
                  broker,
                  evaluation_time,
                  FTS_RESTART_RECONCILIATION_CLOSED,
                  FTS_RESTART_RECONCILIATION_ISSUE_POSITION_CLOSED,
                  false,
                  false,
                  "Persisted record and broker agree that the position is closed.",
                  result,
                  error_message));
           }

         if(!policy.allow_position_closed_reconciliation)
           {
            return(
               BuildSafetyFailure(
                  record,
                  broker,
                  evaluation_time,
                  FTS_RESTART_RECONCILIATION_ISSUE_POSITION_MISSING,
                  "position_exists",
                  "Persisted trade plan is active but no broker position exists.",
                  result,
                  error_message));
           }

         record.current_volume=0.0;
         record.total_closed_volume=record.original_volume;
         record.partially_closed=false;
         record.fully_closed=true;
         record.state=FTS_PERSISTED_PLAN_STATE_CLOSED;
         record.close_time=broker.snapshot_time;

         if(record.closing_deal_ticket==0)
           {
            record.reconciliation_required=true;
            record.state=
               FTS_PERSISTED_PLAN_STATE_RECONCILIATION_REQUIRED;

            return(
               BuildSafetyFailure(
                  record,
                  broker,
                  evaluation_time,
                  FTS_RESTART_RECONCILIATION_ISSUE_POSITION_MISSING,
                  "closing_deal_ticket",
                  "Broker position is absent, but no closing deal evidence is available.",
                  result,
                  error_message));
           }

         if(!m_persistence_builder.RefreshFingerprint(
               record,
               evaluation_time,
               "Restart Recovery confirmed closed position.",
               record_error))
           {
            return(
               BuildInvalidFailure(
                  record,
                  broker,
                  evaluation_time,
                  FTS_RESTART_RECONCILIATION_ISSUE_PERSISTENCE_UPDATE,
                  "persistence_update",
                  "Unable to update closed persisted trade plan.",
                  record_error,
                  result,
                  error_message));
           }

         return(
            BuildSuccess(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_CLOSED,
               FTS_RESTART_RECONCILIATION_ISSUE_POSITION_CLOSED,
               true,
               false,
               "Closed broker position was reconciled into persistence.",
               result,
               error_message));
        }

      if(policy.require_strategy_ownership &&
         !broker.strategy_ownership_confirmed)
        {
         return(
            BuildSafetyFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_OWNERSHIP_UNCONFIRMED,
               "strategy_ownership",
               "Broker-position strategy ownership is not confirmed.",
               result,
               error_message));
        }

      if(policy.require_matching_position_ticket &&
         record.position_ticket>0 &&
         broker.position_ticket!=record.position_ticket)
        {
         return(
            BuildSafetyFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_POSITION_TICKET,
               "position_ticket",
               "Broker position ticket differs from persisted position ticket.",
               result,
               error_message));
        }

      if(policy.require_matching_symbol &&
         broker.symbol!=record.symbol)
        {
         return(
            BuildSafetyFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_SYMBOL,
               "symbol",
               "Broker position symbol differs from persisted trade plan.",
               result,
               error_message));
        }

      if(policy.require_matching_direction &&
         broker.direction!=record.direction)
        {
         return(
            BuildSafetyFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_DIRECTION,
               "direction",
               "Broker position direction differs from persisted trade plan.",
               result,
               error_message));
        }

      if(!FTSRestartNearlyEqual(
            broker.entry_price,
            record.actual_entry_price,
            policy.price_tolerance))
        {
         return(
            BuildSafetyFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_ENTRY_PRICE,
               "entry_price",
               "Broker Entry price differs from persisted actual Entry.",
               result,
               error_message));
        }

      if(broker.volume>
         record.original_volume+policy.volume_tolerance)
        {
         return(
            BuildSafetyFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_VOLUME_INCREASED,
               "volume",
               "Broker volume exceeds the Risk-approved original volume.",
               result,
               error_message));
        }

      bool persistence_changed=false;
      ENUM_FTS_RESTART_RECONCILIATION_ISSUE success_issue=
         FTS_RESTART_RECONCILIATION_ISSUE_NONE;

      if(!FTSRestartNearlyEqual(
            broker.volume,
            record.current_volume,
            policy.volume_tolerance))
        {
         if(broker.volume>record.current_volume)
           {
            return(
               BuildSafetyFailure(
                  record,
                  broker,
                  evaluation_time,
                  FTS_RESTART_RECONCILIATION_ISSUE_VOLUME_ACCOUNTING,
                  "current_volume",
                  "Broker volume exceeds persisted current volume.",
                  result,
                  error_message));
           }

         if(!policy.allow_safe_volume_reduction)
           {
            return(
               BuildSafetyFailure(
                  record,
                  broker,
                  evaluation_time,
                  FTS_RESTART_RECONCILIATION_ISSUE_VOLUME_REDUCED,
                  "current_volume",
                  "Broker volume is lower than persistence and automatic reconciliation is disabled.",
                  result,
                  error_message));
           }

         const double broker_closed_volume=
            record.original_volume-broker.volume;

         double recorded_target_completion=0.0;

         for(int target_index=0;
             target_index<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;
             target_index++)
           {
            recorded_target_completion+=
               record.targets[target_index].completed_volume;
           }

         if(broker_closed_volume+
               policy.volume_tolerance<
            recorded_target_completion)
           {
            return(
               BuildSafetyFailure(
                  record,
                  broker,
                  evaluation_time,
                  FTS_RESTART_RECONCILIATION_ISSUE_VOLUME_ACCOUNTING,
                  "target_completed_volume",
                  "Recorded target completion exceeds broker-implied closed volume.",
                  result,
                  error_message));
           }

         record.current_volume=broker.volume;
         record.total_closed_volume=broker_closed_volume;

         record.partially_closed=
            (broker.volume>policy.volume_tolerance &&
             broker_closed_volume>policy.volume_tolerance);

         if(record.partially_closed)
            record.state=
               FTS_PERSISTED_PLAN_STATE_PARTIALLY_CLOSED;

         persistence_changed=true;
         success_issue=
            FTS_RESTART_RECONCILIATION_ISSUE_VOLUME_REDUCED;
        }

      result.stop_loss_relation=
         DetermineStopLossRelation(
            record,
            broker,
            policy.price_tolerance);

      if(result.stop_loss_relation==
         FTS_RESTART_SL_RELATION_MISSING)
        {
         if(policy.reject_missing_stop_loss)
           {
            return(
               BuildSafetyFailure(
                  record,
                  broker,
                  evaluation_time,
                  FTS_RESTART_RECONCILIATION_ISSUE_STOP_LOSS_MISSING,
                  "stop_loss",
                  "Broker position has no protective Stop-Loss.",
                  result,
                  error_message));
           }
        }
      else
      if(result.stop_loss_relation==
         FTS_RESTART_SL_RELATION_WEAKER)
        {
         return(
            BuildSafetyFailure(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_ISSUE_STOP_LOSS_WEAKER,
               "stop_loss",
               "Broker Stop-Loss is weaker than persisted protection.",
               result,
               error_message));
        }
      else
      if(result.stop_loss_relation==
         FTS_RESTART_SL_RELATION_SAFER)
        {
         if(!policy.allow_safer_stop_loss_update)
           {
            return(
               BuildSafetyFailure(
                  record,
                  broker,
                  evaluation_time,
                  FTS_RESTART_RECONCILIATION_ISSUE_STOP_LOSS_SAFER,
                  "stop_loss",
                  "Broker Stop-Loss differs from persistence and automatic update is disabled.",
                  result,
                  error_message));
           }

         record.current_stop_loss=broker.stop_loss;

         if(record.direction==FTS_APPROVED_DIRECTION_BUY &&
            broker.stop_loss>=record.actual_entry_price)
            record.break_even_applied=true;

         if(record.direction==FTS_APPROVED_DIRECTION_SELL &&
            broker.stop_loss<=record.actual_entry_price)
            record.break_even_applied=true;

         persistence_changed=true;
         success_issue=
            FTS_RESTART_RECONCILIATION_ISSUE_STOP_LOSS_SAFER;
        }

      if(policy.reject_unexpected_broker_take_profit &&
         broker.take_profit>0.0)
        {
         bool known_target=false;

         for(int target_index=0;
             target_index<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;
             target_index++)
           {
            if(!record.targets[target_index].enabled)
               continue;

            if(FTSRestartNearlyEqual(
                  broker.take_profit,
                  record.targets[target_index].target_price,
                  policy.price_tolerance))
              {
               known_target=true;
               break;
              }
           }

         if(!known_target)
           {
            return(
               BuildSafetyFailure(
                  record,
                  broker,
                  evaluation_time,
                  FTS_RESTART_RECONCILIATION_ISSUE_BROKER_TP_UNEXPECTED,
                  "take_profit",
                  "Broker Take-Profit does not match the approved TP ladder.",
                  result,
                  error_message));
           }
        }

      if(record.position_ticket==0)
        {
         record.position_ticket=broker.position_ticket;
         persistence_changed=true;
        }

      if(record.entry_deal_ticket==0 &&
         broker.opening_deal_ticket>0)
        {
         record.entry_deal_ticket=
            broker.opening_deal_ticket;

         persistence_changed=true;
        }

      if(record.order_ticket==0 &&
         broker.opening_order_ticket>0)
        {
         record.order_ticket=
            broker.opening_order_ticket;

         persistence_changed=true;
        }

      if(record.position_open_time==0)
        {
         record.position_open_time=broker.open_time;
         persistence_changed=true;
        }

      record.reconciliation_required=false;

      if(record.state==
            FTS_PERSISTED_PLAN_STATE_RECONCILIATION_REQUIRED ||
         record.state==
            FTS_PERSISTED_PLAN_STATE_ORDER_PLACED ||
         record.state==
            FTS_PERSISTED_PLAN_STATE_EXECUTION_PENDING ||
         record.state==
            FTS_PERSISTED_PLAN_STATE_CREATED)
        {
         record.state=
            record.partially_closed ?
            FTS_PERSISTED_PLAN_STATE_PARTIALLY_CLOSED :
            FTS_PERSISTED_PLAN_STATE_POSITION_OPEN;

         persistence_changed=true;
        }

      if(persistence_changed)
        {
         if(!m_persistence_builder.RefreshFingerprint(
               record,
               evaluation_time,
               "Restart Recovery reconciled broker position.",
               record_error))
           {
            return(
               BuildInvalidFailure(
                  record,
                  broker,
                  evaluation_time,
                  FTS_RESTART_RECONCILIATION_ISSUE_PERSISTENCE_UPDATE,
                  "persistence_update",
                  "Unable to update reconciled persistence.",
                  record_error,
                  result,
                  error_message));
           }

         return(
            BuildSuccess(
               record,
               broker,
               evaluation_time,
               FTS_RESTART_RECONCILIATION_UPDATED,
               success_issue,
               true,
               true,
               "Broker position was safely reconciled and persistence requires saving.",
               result,
               error_message));
        }

      return(
         BuildSuccess(
            record,
            broker,
            evaluation_time,
            FTS_RESTART_RECONCILIATION_MATCHED,
            FTS_RESTART_RECONCILIATION_ISSUE_NONE,
            false,
            true,
            "Broker position exactly matches persisted trade-management state.",
            result,
            error_message));
     }
  };

#endif // FTS_RESTART_RECOVERY_RECONCILIATION_MQH