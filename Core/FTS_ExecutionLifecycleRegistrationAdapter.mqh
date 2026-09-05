//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ExecutionLifecycleRegistrationAdapter.mqh           |
//| Phase:   26 - System Integration                                 |
//| Part:    4F - Execution to Persistent Lifecycle Registration     |
//+------------------------------------------------------------------+
#ifndef FTS_EXECUTION_LIFECYCLE_REGISTRATION_ADAPTER_MQH
#define FTS_EXECUTION_LIFECYCLE_REGISTRATION_ADAPTER_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh>
#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>
#include <Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh>

#define FTS_EXECUTION_LIFECYCLE_SCHEMA_VERSION 270332
#define FTS_EXECUTION_LIFECYCLE_MAX_TEXT_LENGTH 256
#define FTS_EXECUTION_LIFECYCLE_EPSILON 0.00000001

enum ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE
  {
   FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_CREATED=0,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_CONFIGURED,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_CYCLE_ACTIVE,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_REGISTERED,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_INVALIDATED,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_REJECTED,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_FAILED
  };

enum ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE
  {
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NONE=0,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NOT_CONFIGURED,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_POLICY,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_STATE,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_CYCLE,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_STALE_CYCLE,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_CYCLE_INVALIDATED,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_EXECUTION_RECORD,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_EXECUTION_NOT_SUCCESSFUL,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_POSITION_NOT_CREATED,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_PLAN_NOT_CONSUMED,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_PLAN,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_BROKER_POSITION,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_CANDIDATE_MISMATCH,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_RISK_DECISION_MISMATCH,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_SYMBOL_MISMATCH,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_TIMEFRAME_MISMATCH,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_DIRECTION_MISMATCH,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_VOLUME_INCREASE,
   FTS_EXEC_LIFE_ISSUE_DUP_EXEC_RECORD,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_DUPLICATE_EXECUTION_ID,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_DUPLICATE_POSITION_TICKET,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_POSITION_BUILD_FAILED,
   FTS_EXEC_LIFE_ISSUE_LIFECYCLE_REG_FAILED,
   FTS_EXEC_LIFE_ISSUE_INVALID_PARTIAL_COMMIT,
   FTS_EXEC_LIFE_ISSUE_NO_PENDING_RESUME,
   FTS_EXEC_LIFE_ISSUE_PERSISTENCE_INVALID,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_EXPLICIT_INVALIDATION,
   FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INTERNAL_FAILURE
  };

string FTSExecutionLifecycleStateToString(
   const ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE state)
  {
   switch(state)
     {
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_CREATED:      return("CREATED");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_CONFIGURED:   return("CONFIGURED");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_CYCLE_ACTIVE: return("CYCLE_ACTIVE");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_REGISTERED:   return("REGISTERED");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_INVALIDATED:  return("INVALIDATED");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_REJECTED:     return("REJECTED");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_FAILED:       return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSExecutionLifecycleIssueToString(
   const ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NONE:                          return("NONE");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NOT_CONFIGURED:                return("NOT_CONFIGURED");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_POLICY:                return("INVALID_POLICY");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_STATE:                 return("INVALID_STATE");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_CYCLE:                 return("INVALID_CYCLE");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_STALE_CYCLE:                   return("STALE_CYCLE");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_CYCLE_INVALIDATED:             return("CYCLE_INVALIDATED");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_EXECUTION_RECORD:      return("INVALID_EXECUTION_RECORD");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_EXECUTION_NOT_SUCCESSFUL:      return("EXECUTION_NOT_SUCCESSFUL");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_POSITION_NOT_CREATED:          return("POSITION_NOT_CREATED");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_PLAN_NOT_CONSUMED:             return("PLAN_NOT_CONSUMED");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_PLAN:                  return("INVALID_PLAN");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_BROKER_POSITION:       return("INVALID_BROKER_POSITION");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_CANDIDATE_MISMATCH:            return("CANDIDATE_MISMATCH");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_RISK_DECISION_MISMATCH:        return("RISK_DECISION_MISMATCH");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_SYMBOL_MISMATCH:               return("SYMBOL_MISMATCH");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_TIMEFRAME_MISMATCH:            return("TIMEFRAME_MISMATCH");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_DIRECTION_MISMATCH:            return("DIRECTION_MISMATCH");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_VOLUME_INCREASE:               return("VOLUME_INCREASE");
      case FTS_EXEC_LIFE_ISSUE_DUP_EXEC_RECORD:    return("DUPLICATE_EXECUTION_RECORD");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_DUPLICATE_EXECUTION_ID:        return("DUPLICATE_EXECUTION_ID");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_DUPLICATE_POSITION_TICKET:     return("DUPLICATE_POSITION_TICKET");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_POSITION_BUILD_FAILED:         return("POSITION_BUILD_FAILED");
      case FTS_EXEC_LIFE_ISSUE_LIFECYCLE_REG_FAILED:return("LIFECYCLE_REGISTRATION_FAILED");
      case FTS_EXEC_LIFE_ISSUE_INVALID_PARTIAL_COMMIT:return("INVALID_PARTIAL_COMMIT");
      case FTS_EXEC_LIFE_ISSUE_NO_PENDING_RESUME:return("NO_PENDING_RESUME");
      case FTS_EXEC_LIFE_ISSUE_PERSISTENCE_INVALID:   return("PERSISTENCE_PACKAGE_INVALID");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_EXPLICIT_INVALIDATION:         return("EXPLICIT_INVALIDATION");
      case FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INTERNAL_FAILURE:              return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

struct SFTSExecutionLifecyclePolicy
  {
   SFTSPositionManagementConfig position_configuration;
   SFTSTradeLifecycleConfig lifecycle_configuration;

   bool require_consumed_plan;
   bool require_successful_execution;
   bool require_fill_or_partial_fill;
   bool require_live_broker_position;
   bool require_exact_identity;
   bool prevent_volume_increase;
   bool reject_duplicate_execution_record;
   bool reject_duplicate_execution_id;
   bool reject_duplicate_position_ticket;
   bool persist_tp2_tp3;
   bool valid;

   void Reset()
     {
      position_configuration.SetDefaults();
      lifecycle_configuration.SetDefaults();
      require_consumed_plan=true;
      require_successful_execution=true;
      require_fill_or_partial_fill=true;
      require_live_broker_position=true;
      require_exact_identity=true;
      prevent_volume_increase=true;
      reject_duplicate_execution_record=true;
      reject_duplicate_execution_id=true;
      reject_duplicate_position_ticket=true;
      persist_tp2_tp3=true;
      valid=false;
     }

   void SetDefaults()
     {
      Reset();
      valid=true;
     }

   bool Validate(string &error_message)
     {
      error_message="";
      if(!valid)
        {
         error_message="Execution Lifecycle policy is not marked valid.";
         return(false);
        }

      string local_error="";
      if(!position_configuration.Validate(local_error))
        {
         error_message="Position configuration is invalid: "+local_error;
         return(false);
        }

      if(!lifecycle_configuration.Validate(local_error))
        {
         error_message="Lifecycle configuration is invalid: "+local_error;
         return(false);
        }

      if(!require_consumed_plan || !require_successful_execution ||
         !require_fill_or_partial_fill || !require_live_broker_position ||
         !require_exact_identity || !prevent_volume_increase ||
         !reject_duplicate_execution_record || !reject_duplicate_execution_id ||
         !reject_duplicate_position_ticket || !persist_tp2_tp3)
        {
         error_message="Execution Lifecycle policy weakens mandatory fail-closed controls.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSPersistentLifecycleRegistration
  {
   int schema_version;
   ulong registration_id;
   ulong cycle_id;
   ulong approved_plan_id;
   ulong execution_record_id;
   ulong execution_id;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong position_ticket;
   ulong opening_order_ticket;
   ulong opening_deal_ticket;

   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_POSITION_DIRECTION direction;

   double initial_volume;
   double entry_price;
   double stop_loss;
   double tp1;
   double tp2;
   double tp3;
   double tp1_allocation;
   double tp2_allocation;
   double tp3_allocation;

   datetime registration_time;
   datetime broker_open_time;

   string configuration_fingerprint;
   string approved_plan_fingerprint;

   bool managed_position_registered;
   bool lifecycle_registered;
   bool persistence_required;
   bool persistence_confirmed;
   bool broker_operation_performed;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_EXECUTION_LIFECYCLE_SCHEMA_VERSION;
      registration_id=0;
      cycle_id=0;
      approved_plan_id=0;
      execution_record_id=0;
      execution_id=0;
      managed_position_id=0;
      lifecycle_id=0;
      position_ticket=0;
      opening_order_ticket=0;
      opening_deal_ticket=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      direction=FTS_POSITION_DIRECTION_NONE;
      initial_volume=0.0;
      entry_price=0.0;
      stop_loss=0.0;
      tp1=0.0;
      tp2=0.0;
      tp3=0.0;
      tp1_allocation=0.0;
      tp2_allocation=0.0;
      tp3_allocation=0.0;
      registration_time=0;
      broker_open_time=0;
      configuration_fingerprint="";
      approved_plan_fingerprint="";
      managed_position_registered=false;
      lifecycle_registered=false;
      persistence_required=true;
      persistence_confirmed=false;
      broker_operation_performed=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";
      if(!valid)
        {
         validation_error="Persistent Lifecycle registration is not marked valid.";
         return(false);
        }

      if(schema_version!=FTS_EXECUTION_LIFECYCLE_SCHEMA_VERSION ||
         registration_id==0 || cycle_id==0 || approved_plan_id==0 ||
         execution_record_id==0 || execution_id==0 ||
         managed_position_id==0 || lifecycle_id==0 ||
         position_ticket==0 || opening_order_ticket==0 ||
         opening_deal_ticket==0)
        {
         validation_error="Persistent Lifecycle registration identity is invalid.";
         return(false);
        }

      if(StringLen(symbol)==0 || timeframe==PERIOD_CURRENT ||
         direction==FTS_POSITION_DIRECTION_NONE ||
         initial_volume<=0.0 || entry_price<=0.0 ||
         stop_loss<=0.0 || tp1<=0.0 || tp2<=0.0 || tp3<=0.0 ||
         registration_time<=0 || broker_open_time<=0)
        {
         validation_error="Persistent Lifecycle registration trading values are invalid.";
         return(false);
        }

      if(StringLen(configuration_fingerprint)==0 ||
         StringLen(approved_plan_fingerprint)==0)
        {
         validation_error="Persistent Lifecycle registration fingerprints are incomplete.";
         return(false);
        }

      if(!managed_position_registered || !lifecycle_registered ||
         !persistence_required || persistence_confirmed ||
         broker_operation_performed)
        {
         validation_error="Persistent Lifecycle registration state is inconsistent.";
         return(false);
        }

      return(true);
     }
  };


enum ENUM_FTS_POST_EXECUTION_STAGE
  {
   FTS_POST_EXEC_STAGE_NONE=0,
   FTS_POST_EXEC_STAGE_POSITION,
   FTS_POST_EXEC_STAGE_LIFECYCLE,
   FTS_POST_EXEC_STAGE_PERSISTENCE,
   FTS_POST_EXEC_STAGE_COMPLETE
  };

string FTSPostExecutionStageToString(const ENUM_FTS_POST_EXECUTION_STAGE stage)
  {
   switch(stage)
     {
      case FTS_POST_EXEC_STAGE_NONE:        return("NONE");
      case FTS_POST_EXEC_STAGE_POSITION:    return("POSITION");
      case FTS_POST_EXEC_STAGE_LIFECYCLE:   return("LIFECYCLE");
      case FTS_POST_EXEC_STAGE_PERSISTENCE: return("PERSISTENCE");
      case FTS_POST_EXEC_STAGE_COMPLETE:    return("COMPLETE");
     }
   return("UNKNOWN");
  }

struct SFTSPostExecutionPartialCommit
  {
   int schema_version;
   ulong partial_commit_id;
   ulong cycle_id;
   ulong execution_record_id;
   ulong execution_id;
   ulong approved_plan_id;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong position_ticket;
   ENUM_FTS_POST_EXECUTION_STAGE next_required_stage;
   datetime created_time;
   datetime updated_time;
   int resume_attempts;
   bool position_committed;
   bool lifecycle_committed;
   bool persistence_package_ready;
   bool reconciliation_required;
   bool completed;
   bool valid;
   string contract_fingerprint;
   string last_error;
   SFTSManagedPosition managed_position;
   SFTSApprovedTradePlan approved_plan;

   void Reset()
     {
      schema_version=FTS_EXECUTION_LIFECYCLE_SCHEMA_VERSION;
      partial_commit_id=0;
      cycle_id=0;
      execution_record_id=0;
      execution_id=0;
      approved_plan_id=0;
      managed_position_id=0;
      lifecycle_id=0;
      position_ticket=0;
      next_required_stage=FTS_POST_EXEC_STAGE_NONE;
      created_time=0;
      updated_time=0;
      resume_attempts=0;
      position_committed=false;
      lifecycle_committed=false;
      persistence_package_ready=false;
      reconciliation_required=false;
      completed=false;
      valid=false;
      contract_fingerprint="";
      last_error="";
      managed_position.Reset();
      approved_plan.Reset();
     }

   string BuildFingerprint() const
     {
      return(StringFormat("PC-%I64u-%I64u-%I64u-%I64u-%I64u-%d-%d-%d",
                          partial_commit_id,cycle_id,execution_record_id,
                          approved_plan_id,position_ticket,
                          (int)next_required_stage,
                          (int)position_committed,(int)lifecycle_committed));
     }

   bool Validate(string &error_message)
     {
      error_message="";
      if(!valid || schema_version!=FTS_EXECUTION_LIFECYCLE_SCHEMA_VERSION)
        { error_message="Partial-commit contract schema or validity is invalid."; return(false); }
      if(partial_commit_id==0 || cycle_id==0 || execution_record_id==0 ||
         execution_id==0 || approved_plan_id==0 || managed_position_id==0 ||
         position_ticket==0)
        { error_message="Partial-commit identities are incomplete."; return(false); }
      if(!position_committed)
        { error_message="Partial-commit contract does not prove Position commitment."; return(false); }
      if(completed)
        {
         if(!lifecycle_committed || !persistence_package_ready ||
            reconciliation_required || next_required_stage!=FTS_POST_EXEC_STAGE_COMPLETE)
           { error_message="Completed partial-commit state is inconsistent."; return(false); }
        }
      else
        {
         if(!reconciliation_required)
           { error_message="Pending partial-commit must require reconciliation."; return(false); }
         if(next_required_stage==FTS_POST_EXEC_STAGE_LIFECYCLE)
           {
            if(lifecycle_committed || persistence_package_ready)
              { error_message="Lifecycle-pending partial-commit state is inconsistent."; return(false); }
           }
         else if(next_required_stage==FTS_POST_EXEC_STAGE_PERSISTENCE)
           {
            if(!lifecycle_committed || persistence_package_ready || lifecycle_id==0)
              { error_message="Persistence-pending partial-commit state is inconsistent."; return(false); }
           }
         else
           { error_message="Pending partial-commit next stage is invalid."; return(false); }
        }
      string local_error="";
      if(!managed_position.valid ||
         managed_position.managed_position_id==0 ||
         managed_position.position_ticket==0 ||
         StringLen(managed_position.symbol)==0 ||
         managed_position.direction==FTS_POSITION_DIRECTION_NONE ||
         managed_position.initial_volume<=0.0 ||
         managed_position.initial_entry_price<=0.0)
        { error_message="Managed position in partial-commit contract is invalid."; return(false); }
      if(!approved_plan.Validate(local_error))
        { error_message="Approved plan in partial-commit contract is invalid: "+local_error; return(false); }
      if(managed_position.managed_position_id!=managed_position_id ||
         managed_position.position_ticket!=position_ticket ||
         approved_plan.approved_plan_id!=approved_plan_id)
        { error_message="Partial-commit embedded objects do not match contract identities."; return(false); }
      if(StringLen(contract_fingerprint)==0 || contract_fingerprint!=BuildFingerprint())
        { error_message="Partial-commit fingerprint is missing or stale."; return(false); }
      return(true);
     }
  };

struct SFTSExecutionLifecycleRegistrationResult
  {
   int schema_version;
   ulong operation_id;
   ulong cycle_id;
   ulong registration_id;
   ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE state;
   ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE issue;
   datetime operation_time;
   bool accepted;
   bool managed_position_registered;
   bool lifecycle_registered;
   bool persistence_package_ready;
   bool broker_operation_performed;
   bool valid;
   string message;
   string error_message;
   SFTSManagedPosition managed_position;
   SFTSTradeLifecycle lifecycle;
   SFTSTradeLifecycleRegistrationResult lifecycle_registration_result;
   SFTSPersistentLifecycleRegistration persistence_record;
   SFTSPostExecutionPartialCommit partial_commit;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_EXECUTION_LIFECYCLE_SCHEMA_VERSION;
      operation_id=0;
      cycle_id=0;
      registration_id=0;
      state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_CREATED;
      issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      managed_position_registered=false;
      lifecycle_registered=false;
      persistence_package_ready=false;
      broker_operation_performed=false;
      valid=false;
      message="";
      error_message="";
      managed_position.Reset();
      lifecycle.Reset();
      lifecycle_registration_result.Reset();
      persistence_record.Reset();
      partial_commit.Reset();
      operation_result.Reset();
     }

   bool IsRegistered() const
     {
      return(valid && accepted && managed_position_registered &&
             lifecycle_registered && persistence_package_ready &&
             !broker_operation_performed &&
             state==FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_REGISTERED &&
             issue==FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NONE);
     }
  };

class CFTSExecutionLifecycleRegistrationAdapter
  {
private:
   SFTSExecutionLifecyclePolicy m_policy;
   CFTSPositionManagementEngine *m_position_engine;
   CFTSTradeLifecycleEngine     *m_lifecycle_engine;

   ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE m_state;
   string m_symbol;
   ENUM_TIMEFRAMES m_timeframe;
   ulong m_cycle_id;
   ulong m_next_operation_id;
   ulong m_next_registration_id;

   ulong m_registered_execution_record_id;
   ulong m_registered_execution_id;
   ulong m_registered_position_ticket;

   bool m_configured;
   bool m_cycle_active;
   bool m_invalidated;
   bool m_registered;
   SFTSPostExecutionPartialCommit m_pending_partial_commit;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0) m_next_operation_id=1;
      const ulong value=m_next_operation_id++;
      if(m_next_operation_id==0) m_next_operation_id=1;
      return(value);
     }

   ulong NextRegistrationId()
     {
      if(m_next_registration_id==0) m_next_registration_id=1;
      const ulong value=m_next_registration_id++;
      if(m_next_registration_id==0) m_next_registration_id=1;
      return(value);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE issue,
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
         if(!FTSBuildCoreCommittedResult(
               operation_id,m_cycle_id,0,m_cycle_id,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               operation_time,0,message,operation_result,local_error))
           {
            error_message=local_error;
            return(false);
           }
         return(true);
        }

      if(!FTSBuildSafetyRejectionResult(
            operation_id,m_cycle_id,0,m_cycle_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,0,(int)issue,
            "execution_lifecycle_registration",
            message,operation_result,local_error))
        {
         error_message=local_error;
         return(false);
        }

      return(true);
     }

   bool Reject(const ulong registration_identity,
               const datetime operation_time,
               const ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE issue,
               const string message,
               SFTSExecutionLifecycleRegistrationResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.cycle_id=(m_cycle_id==0 ? 1 : m_cycle_id);
      result.registration_id=(registration_identity==0 ? 1 : registration_identity);
      result.state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time<=0 ? TimeLocal() : operation_time);
      result.message=message;
      result.error_message=FTSExecutionLifecycleIssueToString(issue);

      if(!BuildOperation(result.operation_id,false,issue,
                         result.operation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool DirectionMatchesPlan(const SFTSApprovedTradePlan &plan,
                             const SFTSBrokerPositionSnapshot &broker)
     {
      if(plan.direction==FTS_APPROVED_DIRECTION_BUY)
         return(broker.direction==FTS_POSITION_DIRECTION_BUY);
      if(plan.direction==FTS_APPROVED_DIRECTION_SELL)
         return(broker.direction==FTS_POSITION_DIRECTION_SELL);
      return(false);
     }

   bool ValidateInputs(SFTSExecutionRecord &execution_record,
                       SFTSBrokerPositionSnapshot &broker_snapshot,
                       const SFTSApprovedTradePlan &approved_plan,
                       const datetime registration_time,
                       ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE &issue,
                       string &message)
     {
      issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NONE;
      message="";

      string local_error="";
      if(!FTSValidateExecutionRecord(execution_record,local_error))
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_EXECUTION_RECORD;
         message="Execution record is invalid: "+local_error;
         return(false);
        }

      if(m_policy.require_successful_execution &&
         !execution_record.execution_result.successful)
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_EXECUTION_NOT_SUCCESSFUL;
         message="Execution record is not successful.";
         return(false);
        }

      if(m_policy.require_fill_or_partial_fill &&
         !execution_record.execution_result.filled &&
         !execution_record.execution_result.partially_filled)
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_POSITION_NOT_CREATED;
         message="Execution did not create a filled or partially filled position.";
         return(false);
        }

      if(!approved_plan.Validate(local_error))
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_PLAN;
         message="Approved plan is invalid: "+local_error;
         return(false);
        }

      if(m_policy.require_consumed_plan &&
         (!approved_plan.consumed || !approved_plan.risk_consumed ||
          approved_plan.state!=FTS_APPROVED_PLAN_STATE_CONSUMED))
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_PLAN_NOT_CONSUMED;
         message="Approved plan is not atomically consumed.";
         return(false);
        }

      if(!FTSValidateBrokerPositionSnapshot(broker_snapshot,local_error))
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_BROKER_POSITION;
         message="Broker position is invalid: "+local_error;
         return(false);
        }

      if(execution_record.intent.candidate_id!=approved_plan.candidate_id)
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_CANDIDATE_MISMATCH;
         message="Execution and approved-plan candidate IDs differ.";
         return(false);
        }

      if(execution_record.intent.risk_decision_id!=approved_plan.risk_decision_id)
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_RISK_DECISION_MISMATCH;
         message="Execution and approved-plan Risk Decision IDs differ.";
         return(false);
        }

      if(execution_record.intent.symbol!=approved_plan.symbol ||
         broker_snapshot.symbol!=approved_plan.symbol ||
         approved_plan.symbol!=m_symbol)
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_SYMBOL_MISMATCH;
         message="Execution, broker position, plan, and adapter symbols differ.";
         return(false);
        }

      if(execution_record.intent.timeframe!=approved_plan.timeframe ||
         approved_plan.timeframe!=m_timeframe)
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_TIMEFRAME_MISMATCH;
         message="Execution, plan, and adapter timeframes differ.";
         return(false);
        }

      if(!DirectionMatchesPlan(approved_plan,broker_snapshot))
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_DIRECTION_MISMATCH;
         message="Broker position direction differs from approved plan.";
         return(false);
        }

      if(m_policy.prevent_volume_increase &&
         (broker_snapshot.volume>
            execution_record.execution_result.executed_volume+
            FTS_EXECUTION_LIFECYCLE_EPSILON ||
          broker_snapshot.volume>
            approved_plan.approved_volume+
            FTS_EXECUTION_LIFECYCLE_EPSILON))
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_VOLUME_INCREASE;
         message="Broker position volume exceeds executed or Risk-approved volume.";
         return(false);
        }

      if(registration_time<=0)
        {
         issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_STATE;
         message="Lifecycle registration time is invalid.";
         return(false);
        }

      return(true);
     }


   bool BuildPersistenceRecord(const SFTSManagedPosition &managed_position,
                               const SFTSTradeLifecycle &lifecycle,
                               const SFTSApprovedTradePlan &approved_plan,
                               const ulong execution_record_id,
                               const ulong execution_id,
                               const datetime registration_time,
                               SFTSPersistentLifecycleRegistration &persistence_record,
                               string &error_message)
     {
      persistence_record.Reset();
      error_message="";
      persistence_record.registration_id=NextRegistrationId();
      persistence_record.cycle_id=m_cycle_id;
      persistence_record.approved_plan_id=approved_plan.approved_plan_id;
      persistence_record.execution_record_id=execution_record_id;
      persistence_record.execution_id=execution_id;
      persistence_record.managed_position_id=managed_position.managed_position_id;
      persistence_record.lifecycle_id=lifecycle.lifecycle_id;
      persistence_record.position_ticket=managed_position.position_ticket;
      persistence_record.opening_order_ticket=managed_position.opening_order_ticket;
      persistence_record.opening_deal_ticket=managed_position.opening_deal_ticket;
      persistence_record.symbol=managed_position.symbol;
      persistence_record.timeframe=managed_position.timeframe;
      persistence_record.direction=managed_position.direction;
      persistence_record.initial_volume=managed_position.initial_volume;
      persistence_record.entry_price=managed_position.initial_entry_price;
      persistence_record.stop_loss=managed_position.initial_stop_loss;
      persistence_record.tp1=approved_plan.targets[0].price;
      persistence_record.tp2=approved_plan.targets[1].price;
      persistence_record.tp3=approved_plan.targets[2].price;
      persistence_record.tp1_allocation=approved_plan.targets[0].allocation_percent;
      persistence_record.tp2_allocation=approved_plan.targets[1].allocation_percent;
      persistence_record.tp3_allocation=approved_plan.targets[2].allocation_percent;
      persistence_record.registration_time=registration_time;
      persistence_record.broker_open_time=managed_position.broker_open_time;
      persistence_record.configuration_fingerprint=approved_plan.configuration_fingerprint;
      persistence_record.approved_plan_fingerprint=approved_plan.plan_fingerprint;
      persistence_record.managed_position_registered=true;
      persistence_record.lifecycle_registered=true;
      persistence_record.persistence_required=true;
      persistence_record.persistence_confirmed=false;
      persistence_record.broker_operation_performed=false;
      persistence_record.valid=true;
      persistence_record.message="Managed position and lifecycle registered; persistence commit required.";
      return(persistence_record.Validate(error_message));
     }

   void BuildPendingLifecycleContract(const SFTSExecutionRecord &execution_record,
                                      const SFTSApprovedTradePlan &approved_plan,
                                      const SFTSManagedPosition &managed_position,
                                      const datetime operation_time,
                                      const string last_error,
                                      SFTSPostExecutionPartialCommit &contract)
     {
      contract.Reset();
      contract.partial_commit_id=NextRegistrationId();
      contract.cycle_id=m_cycle_id;
      contract.execution_record_id=execution_record.record_id;
      contract.execution_id=execution_record.execution_result.execution_id;
      contract.approved_plan_id=approved_plan.approved_plan_id;
      contract.managed_position_id=managed_position.managed_position_id;
      contract.position_ticket=managed_position.position_ticket;
      contract.next_required_stage=FTS_POST_EXEC_STAGE_LIFECYCLE;
      contract.created_time=operation_time;
      contract.updated_time=operation_time;
      contract.position_committed=true;
      contract.lifecycle_committed=false;
      contract.persistence_package_ready=false;
      contract.reconciliation_required=true;
      contract.completed=false;
      contract.valid=true;
      contract.last_error=last_error;
      contract.managed_position=managed_position;
      contract.approved_plan=approved_plan;
      contract.contract_fingerprint=contract.BuildFingerprint();
     }

public:
   CFTSExecutionLifecycleRegistrationAdapter()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_position_engine=NULL;
      m_lifecycle_engine=NULL;
      m_state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_CREATED;
      m_symbol="";
      m_timeframe=PERIOD_CURRENT;
      m_cycle_id=0;
      m_next_operation_id=1;
      m_next_registration_id=1;
      m_registered_execution_record_id=0;
      m_registered_execution_id=0;
      m_registered_position_ticket=0;
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
      m_registered=false;
      m_pending_partial_commit.Reset();
     }

   bool Configure(const string symbol,
                  const ENUM_TIMEFRAMES timeframe,
                  CFTSPositionManagementEngine *position_engine,
                  CFTSTradeLifecycleEngine *lifecycle_engine,
                  SFTSExecutionLifecyclePolicy &policy,
                  string &error_message)
     {
      error_message="";

      string local_error="";
      if(StringLen(symbol)==0)
        {
         error_message="Execution Lifecycle adapter symbol cannot be empty.";
         return(false);
        }

      if(!policy.Validate(local_error))
        {
         m_state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_FAILED;
         error_message=local_error;
         return(false);
        }

      ENUM_TIMEFRAMES resolved=FTSResolveTimeframe(timeframe);
      if(!FTSIsValidTimeframe(resolved))
        {
         error_message="Execution Lifecycle adapter timeframe is invalid.";
         return(false);
        }

      if(position_engine==NULL)
        {
         error_message="Execution Lifecycle adapter received a null Position Management Engine pointer.";
         return(false);
        }

      if(lifecycle_engine==NULL)
        {
         error_message="Execution Lifecycle adapter received a null Trade Lifecycle Engine pointer.";
         return(false);
        }

      if(!position_engine.IsInitialized())
        {
         error_message="Position Management Engine must be initialized before configuring the Execution Lifecycle adapter.";
         return(false);
        }

      if(!lifecycle_engine.IsInitialized())
        {
         error_message="Trade Lifecycle Engine must be initialized before configuring the Execution Lifecycle adapter.";
         return(false);
        }

      m_position_engine=position_engine;
      m_lifecycle_engine=lifecycle_engine;
      m_policy=policy;
      m_symbol=symbol;
      m_timeframe=resolved;
      m_configured=true;
      m_state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong cycle_id,
                   const datetime cycle_start_time,
                   SFTSExecutionLifecycleRegistrationResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(cycle_id==0 ? 1 : cycle_id);
      const datetime safe_time=(cycle_start_time<=0 ? TimeLocal() : cycle_start_time);

      if(!m_configured)
         return(Reject(safe_cycle,safe_time,
                       FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Execution Lifecycle adapter is not configured.",
                       result,error_message));

      if(cycle_id==0 || cycle_start_time<=0)
         return(Reject(safe_cycle,safe_time,
                       FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_CYCLE,
                       "Execution Lifecycle cycle identity is invalid.",
                       result,error_message));

      if(m_pending_partial_commit.valid &&
         m_pending_partial_commit.reconciliation_required &&
         !m_pending_partial_commit.completed)
         return(Reject(safe_cycle,safe_time,
                       FTS_EXEC_LIFE_ISSUE_NO_PENDING_RESUME,
                       "A Position-committed Lifecycle reconciliation must complete before a new cycle starts.",
                       result,error_message));

      m_cycle_id=cycle_id;
      m_registered_execution_record_id=0;
      m_registered_execution_id=0;
      m_registered_position_ticket=0;
      m_cycle_active=true;
      m_invalidated=false;
      m_registered=false;
      m_state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.registration_id=m_cycle_id;
      result.state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_CYCLE_ACTIVE;
      result.issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.message="Execution Lifecycle registration cycle started.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         cycle_start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool RegisterExecutionLifecycle(
      SFTSExecutionRecord &execution_record,
      SFTSBrokerPositionSnapshot &broker_snapshot,
      const SFTSApprovedTradePlan &approved_plan,
      const datetime registration_time,
      SFTSExecutionLifecycleRegistrationResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_identity=(execution_record.record_id==0 ?
                                 1 : execution_record.record_id);
      const datetime safe_time=(registration_time<=0 ?
                                TimeLocal() : registration_time);

      if(!m_configured)
         return(Reject(safe_identity,safe_time,
                       FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Execution Lifecycle adapter is not configured.",
                       result,error_message));

      if(!m_cycle_active)
         return(Reject(safe_identity,safe_time,
                       FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_STATE,
                       "No active Execution Lifecycle cycle exists.",
                       result,error_message));

      if(m_invalidated)
         return(Reject(safe_identity,safe_time,
                       FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_CYCLE_INVALIDATED,
                       "Execution Lifecycle cycle is invalidated.",
                       result,error_message));

      if(m_registered)
        {
         if(execution_record.record_id==m_registered_execution_record_id)
            return(Reject(safe_identity,safe_time,
                          FTS_EXEC_LIFE_ISSUE_DUP_EXEC_RECORD,
                          "Execution record is already registered.",
                          result,error_message));

         if(execution_record.execution_result.execution_id==
            m_registered_execution_id)
            return(Reject(safe_identity,safe_time,
                          FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_DUPLICATE_EXECUTION_ID,
                          "Execution ID is already registered.",
                          result,error_message));

         if(broker_snapshot.position_ticket==m_registered_position_ticket)
            return(Reject(safe_identity,safe_time,
                          FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_DUPLICATE_POSITION_TICKET,
                          "Position ticket is already registered.",
                          result,error_message));
        }

      ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE validation_issue=
         FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NONE;
      string validation_message="";

      if(!ValidateInputs(execution_record,broker_snapshot,
                         approved_plan,registration_time,
                         validation_issue,validation_message))
         return(Reject(safe_identity,safe_time,validation_issue,
                       validation_message,result,error_message));

      SFTSManagedPosition managed_position;
      managed_position.Reset();
      string local_error="";

      if(m_position_engine==NULL || m_lifecycle_engine==NULL)
         return(Reject(safe_identity,registration_time,
                       FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INVALID_STATE,
                       "Production Position or Lifecycle Engine authority is unavailable.",
                       result,error_message));

      // The production Position Management Engine is the only owner allowed
      // to create and archive the managed-position registration.  It captures
      // the live broker snapshot again by the reconciled position ticket, so
      // the supplied immutable snapshot remains an admission/provenance check
      // rather than a shadow registration authority.
      if(!m_position_engine.RegisterExecution(
            execution_record,managed_position,local_error))
         return(Reject(safe_identity,registration_time,
                       FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_POSITION_BUILD_FAILED,
                       "Production Position Management registration failed: "+local_error,
                       result,error_message));

      // Confirm that the object registered by the production engine is still
      // bound to the immutable broker snapshot admitted above.
      if(managed_position.position_ticket!=broker_snapshot.position_ticket ||
         managed_position.symbol!=broker_snapshot.symbol ||
         managed_position.direction!=broker_snapshot.direction ||
         managed_position.initial_volume>broker_snapshot.volume+FTS_EXECUTION_LIFECYCLE_EPSILON)
        {
         result.Reset();
         result.operation_id=NextOperationId();
         result.cycle_id=m_cycle_id;
         result.registration_id=safe_identity;
         result.state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_FAILED;
         result.issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_INTERNAL_FAILURE;
         result.operation_time=registration_time;
         result.accepted=false;
         result.managed_position_registered=true;
         result.lifecycle_registered=false;
         result.persistence_package_ready=false;
         result.broker_operation_performed=false;
         result.message="Production Position registration succeeded but immutable broker-position binding verification failed.";
         result.error_message="POSITION_COMMITTED_BINDING_MISMATCH";
         result.managed_position=managed_position;
         BuildOperation(result.operation_id,false,result.issue,registration_time,
                        result.message,result.operation_result,error_message);
         result.valid=true;
         m_state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_FAILED;
         return(false);
        }

      SFTSTradeLifecycle lifecycle;
      lifecycle.Reset();
      SFTSTradeLifecycleRegistrationResult lifecycle_result;
      lifecycle_result.Reset();

      const bool lifecycle_call_success=
         m_lifecycle_engine.RegisterManagedPosition(
            managed_position,lifecycle,lifecycle_result,local_error);
      const bool lifecycle_commit_proven=
         (lifecycle_result.valid && lifecycle_result.accepted &&
          lifecycle.lifecycle_id>0);

      if(!lifecycle_call_success && !lifecycle_commit_proven)
        {
         // Position registration is already committed in the production
         // engine.  Preserve explicit partial-commit evidence so callers can
         // fail closed and retry only Lifecycle registration.
         result.Reset();
         result.operation_id=NextOperationId();
         result.cycle_id=m_cycle_id;
         result.registration_id=safe_identity;
         result.state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_FAILED;
         result.issue=FTS_EXEC_LIFE_ISSUE_LIFECYCLE_REG_FAILED;
         result.operation_time=registration_time;
         result.accepted=false;
         result.managed_position_registered=true;
         result.lifecycle_registered=false;
         result.persistence_package_ready=false;
         result.broker_operation_performed=false;
         result.message="Production Position registration committed, but production Trade Lifecycle registration failed: "+local_error;
         result.error_message="POSITION_COMMITTED_LIFECYCLE_PENDING";
         result.managed_position=managed_position;
         result.lifecycle_registration_result=lifecycle_result;
         BuildPendingLifecycleContract(execution_record,approved_plan,
                                       managed_position,registration_time,
                                       local_error,m_pending_partial_commit);
         result.partial_commit=m_pending_partial_commit;
         BuildOperation(result.operation_id,false,result.issue,registration_time,
                        result.message,result.operation_result,error_message);
         result.valid=true;
         m_registered_execution_record_id=execution_record.record_id;
         m_registered_execution_id=execution_record.execution_result.execution_id;
         m_registered_position_ticket=managed_position.position_ticket;
         m_registered=true;
         m_state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_FAILED;
         return(false);
        }

      SFTSPersistentLifecycleRegistration persistence_record;
      persistence_record.Reset();
      if(!BuildPersistenceRecord(managed_position,lifecycle,approved_plan,
                                 execution_record.record_id,
                                 execution_record.execution_result.execution_id,
                                 registration_time,persistence_record,local_error))
         return(Reject(safe_identity,registration_time,
                       FTS_EXEC_LIFE_ISSUE_PERSISTENCE_INVALID,
                       "Persistence package is invalid: "+local_error,
                       result,error_message));

      m_registered_execution_record_id=execution_record.record_id;
      m_registered_execution_id=execution_record.execution_result.execution_id;
      m_registered_position_ticket=broker_snapshot.position_ticket;
      m_registered=true;
      m_pending_partial_commit.Reset();
      m_state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_REGISTERED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.registration_id=persistence_record.registration_id;
      result.state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_REGISTERED;
      result.issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NONE;
      result.operation_time=registration_time;
      result.accepted=true;
      result.managed_position_registered=true;
      result.lifecycle_registered=true;
      result.persistence_package_ready=true;
      result.broker_operation_performed=false;
      result.message=
         "Execution registered with Position Management and Trade Lifecycle.";
      result.managed_position=managed_position;
      result.lifecycle=lifecycle;
      result.lifecycle_registration_result=lifecycle_result;
      result.persistence_record=persistence_record;

      if(!BuildOperation(result.operation_id,true,result.issue,
                         registration_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }


   bool ResumeLifecycleRegistration(
      SFTSPostExecutionPartialCommit &partial_commit,
      const datetime resume_time,
      SFTSExecutionLifecycleRegistrationResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";
      const datetime safe_time=(resume_time<=0 ? TimeLocal() : resume_time);
      const ulong safe_identity=(partial_commit.partial_commit_id==0 ? 1 : partial_commit.partial_commit_id);

      if(!m_configured || m_position_engine==NULL || m_lifecycle_engine==NULL)
         return(Reject(safe_identity,safe_time,
                       FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Execution Lifecycle adapter is not configured for resume.",
                       result,error_message));

      string local_error="";
      if(!partial_commit.Validate(local_error))
         return(Reject(safe_identity,safe_time,
                       FTS_EXEC_LIFE_ISSUE_INVALID_PARTIAL_COMMIT,
                       "Partial-commit contract is invalid: "+local_error,
                       result,error_message));

      if(!m_pending_partial_commit.valid ||
         m_pending_partial_commit.partial_commit_id!=partial_commit.partial_commit_id ||
         m_pending_partial_commit.contract_fingerprint!=partial_commit.contract_fingerprint)
         return(Reject(safe_identity,safe_time,
                       FTS_EXEC_LIFE_ISSUE_NO_PENDING_RESUME,
                       "No matching authoritative pending Lifecycle resume exists.",
                       result,error_message));

      if(partial_commit.next_required_stage!=FTS_POST_EXEC_STAGE_LIFECYCLE ||
         !partial_commit.position_committed || partial_commit.lifecycle_committed)
         return(Reject(safe_identity,safe_time,
                       FTS_EXEC_LIFE_ISSUE_INVALID_PARTIAL_COMMIT,
                       "Partial-commit contract is not at the Lifecycle resume stage.",
                       result,error_message));

      SFTSTradeLifecycle lifecycle;
      lifecycle.Reset();
      SFTSTradeLifecycleRegistrationResult lifecycle_result;
      lifecycle_result.Reset();

      partial_commit.resume_attempts++;
      partial_commit.updated_time=safe_time;

      const bool lifecycle_call_success=
         m_lifecycle_engine.RegisterManagedPosition(
            partial_commit.managed_position,lifecycle,lifecycle_result,local_error);
      const bool lifecycle_commit_proven=
         (lifecycle_result.valid && lifecycle_result.accepted &&
          lifecycle.lifecycle_id>0);

      if(!lifecycle_call_success && !lifecycle_commit_proven)
        {
         partial_commit.last_error=local_error;
         partial_commit.contract_fingerprint=partial_commit.BuildFingerprint();
         m_pending_partial_commit=partial_commit;
         result.operation_id=NextOperationId();
         result.cycle_id=partial_commit.cycle_id;
         result.registration_id=partial_commit.partial_commit_id;
         result.state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_FAILED;
         result.issue=FTS_EXEC_LIFE_ISSUE_LIFECYCLE_REG_FAILED;
         result.operation_time=safe_time;
         result.accepted=false;
         result.managed_position_registered=true;
         result.lifecycle_registered=false;
         result.persistence_package_ready=false;
         result.message="Lifecycle resume failed; Position commitment remains authoritative: "+local_error;
         result.error_message="POSITION_COMMITTED_LIFECYCLE_PENDING";
         result.managed_position=partial_commit.managed_position;
         result.lifecycle_registration_result=lifecycle_result;
         result.partial_commit=partial_commit;
         BuildOperation(result.operation_id,false,result.issue,safe_time,
                        result.message,result.operation_result,error_message);
         result.valid=true;
         return(false);
        }

      SFTSPersistentLifecycleRegistration persistence_record;
      persistence_record.Reset();
      if(!BuildPersistenceRecord(partial_commit.managed_position,lifecycle,
                                 partial_commit.approved_plan,
                                 partial_commit.execution_record_id,
                                 partial_commit.execution_id,safe_time,
                                 persistence_record,local_error))
        {
         partial_commit.lifecycle_id=lifecycle.lifecycle_id;
         partial_commit.lifecycle_committed=true;
         partial_commit.next_required_stage=FTS_POST_EXEC_STAGE_PERSISTENCE;
         partial_commit.reconciliation_required=true;
         partial_commit.last_error=local_error;
         partial_commit.contract_fingerprint=partial_commit.BuildFingerprint();
         m_pending_partial_commit=partial_commit;
         return(Reject(safe_identity,safe_time,
                       FTS_EXEC_LIFE_ISSUE_PERSISTENCE_INVALID,
                       "Lifecycle committed during resume, but persistence package construction failed: "+local_error,
                       result,error_message));
        }

      partial_commit.lifecycle_id=lifecycle.lifecycle_id;
      partial_commit.lifecycle_committed=true;
      partial_commit.persistence_package_ready=true;
      partial_commit.next_required_stage=FTS_POST_EXEC_STAGE_COMPLETE;
      partial_commit.reconciliation_required=false;
      partial_commit.completed=true;
      partial_commit.updated_time=safe_time;
      partial_commit.last_error="";
      partial_commit.contract_fingerprint=partial_commit.BuildFingerprint();

      m_pending_partial_commit.Reset();
      m_registered=true;
      m_state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_REGISTERED;

      result.operation_id=NextOperationId();
      result.cycle_id=partial_commit.cycle_id;
      result.registration_id=persistence_record.registration_id;
      result.state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_REGISTERED;
      result.issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NONE;
      result.operation_time=safe_time;
      result.accepted=true;
      result.managed_position_registered=true;
      result.lifecycle_registered=true;
      result.persistence_package_ready=true;
      result.broker_operation_performed=false;
      result.message="Pending Lifecycle stage resumed successfully; persistence package is ready.";
      result.managed_position=partial_commit.managed_position;
      result.lifecycle=lifecycle;
      result.lifecycle_registration_result=lifecycle_result;
      result.persistence_record=persistence_record;
      result.partial_commit=partial_commit;
      if(!BuildOperation(result.operation_id,true,result.issue,safe_time,
                         result.message,result.operation_result,error_message))
         return(false);
      result.valid=true;
      return(true);
     }

   bool GetPendingPartialCommit(SFTSPostExecutionPartialCommit &partial_commit,
                                string &error_message) const
     {
      partial_commit.Reset();
      error_message="";
      if(!m_pending_partial_commit.valid ||
         !m_pending_partial_commit.reconciliation_required ||
         m_pending_partial_commit.completed)
        {
         error_message="No unresolved post-execution partial commit is available.";
         return(false);
        }
      partial_commit=m_pending_partial_commit;
      return(true);
     }

   bool HasPendingPartialCommit() const
     {
      return(m_pending_partial_commit.valid &&
             m_pending_partial_commit.reconciliation_required &&
             !m_pending_partial_commit.completed);
     }

   bool InvalidateCycle(const ulong cycle_id,
                        const datetime invalidation_time,
                        const string reason,
                        SFTSExecutionLifecycleRegistrationResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(cycle_id==0 ? 1 : cycle_id);
      const datetime safe_time=(invalidation_time<=0 ? TimeLocal() : invalidation_time);

      if(!m_configured)
         return(Reject(safe_cycle,safe_time,
                       FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_NOT_CONFIGURED,
                       "Execution Lifecycle adapter is not configured.",
                       result,error_message));

      if(cycle_id==0 || cycle_id!=m_cycle_id)
         return(Reject(safe_cycle,safe_time,
                       FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_STALE_CYCLE,
                       "Invalidation references a non-active cycle.",
                       result,error_message));

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.registration_id=(m_registered_execution_record_id==0 ?
                              m_cycle_id : m_registered_execution_record_id);
      result.state=FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE_INVALIDATED;
      result.issue=FTS_EXECUTION_LIFECYCLE_ADAPTER_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.message=reason;
      if(StringLen(result.message)==0)
         result.message="Execution Lifecycle registration cycle invalidated.";
      result.error_message="EXPLICIT_INVALIDATION";

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool IsRegistered() const { return(m_registered); }
   ENUM_FTS_EXECUTION_LIFECYCLE_ADAPTER_STATE State() const { return(m_state); }
  };

#endif // FTS_EXECUTION_LIFECYCLE_REGISTRATION_ADAPTER_MQH
