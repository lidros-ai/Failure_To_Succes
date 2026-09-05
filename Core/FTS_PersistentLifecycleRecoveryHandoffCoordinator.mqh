//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_PersistentLifecycleRecoveryHandoffCoordinator.mqh   |
//+------------------------------------------------------------------+
#ifndef FTS_PERSISTENT_LIFECYCLE_RECOVERY_HANDOFF_COORDINATOR_MQH
#define FTS_PERSISTENT_LIFECYCLE_RECOVERY_HANDOFF_COORDINATOR_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_ExecutionLifecycleRegistrationAdapter.mqh>

#define FTS_LIFE_COMMIT_SCHEMA_VERSION 26047
#define FTS_LIFE_COMMIT_MAX_TEXT_LENGTH 256

enum ENUM_FTS_LIFE_COMMIT_STATE
  {
   FTS_LIFE_COMMIT_STATE_CREATED=0,
   FTS_LIFE_COMMIT_STATE_CONFIGURED,
   FTS_LIFE_COMMIT_STATE_CYCLE_ACTIVE,
   FTS_LIFE_COMMIT_STATE_PENDING_SAVE,
   FTS_LIFE_COMMIT_STATE_COMMITTED,
   FTS_LIFE_COMMIT_STATE_HANDOFF_READY,
   FTS_LIFE_COMMIT_STATE_INVALIDATED,
   FTS_LIFE_COMMIT_STATE_REJECTED,
   FTS_LIFE_COMMIT_STATE_FAILED
  };

enum ENUM_FTS_LIFE_COMMIT_ISSUE
  {
   FTS_LIFE_COMMIT_ISSUE_NONE=0,
   FTS_LIFE_COMMIT_ISSUE_NOT_CONFIGURED,
   FTS_LIFE_COMMIT_ISSUE_INVALID_POLICY,
   FTS_LIFE_COMMIT_ISSUE_INVALID_STATE,
   FTS_LIFE_COMMIT_ISSUE_INVALID_CYCLE,
   FTS_LIFE_COMMIT_ISSUE_STALE_CYCLE,
   FTS_LIFE_COMMIT_ISSUE_INVALID_REGISTRATION,
   FTS_LIFE_COMMIT_ISSUE_DUPLICATE_STAGE,
   FTS_LIFE_COMMIT_ISSUE_NO_PENDING_SAVE,
   FTS_LIFE_COMMIT_ISSUE_SAVE_ID_MISMATCH,
   FTS_LIFE_COMMIT_ISSUE_SAVE_FAILED,
   FTS_LIFE_COMMIT_ISSUE_DUPLICATE_COMMIT,
   FTS_LIFE_COMMIT_ISSUE_HANDOFF_BEFORE_COMMIT,
   FTS_LIFE_COMMIT_ISSUE_HANDOFF_INVALID,
   FTS_LIFE_COMMIT_ISSUE_EXPLICIT_INVALIDATION,
   FTS_LIFE_COMMIT_ISSUE_INTERNAL_FAILURE
  };

string FTSLifeCommitStateToString(const ENUM_FTS_LIFE_COMMIT_STATE state)
  {
   switch(state)
     {
      case FTS_LIFE_COMMIT_STATE_CREATED:       return("CREATED");
      case FTS_LIFE_COMMIT_STATE_CONFIGURED:    return("CONFIGURED");
      case FTS_LIFE_COMMIT_STATE_CYCLE_ACTIVE:  return("CYCLE_ACTIVE");
      case FTS_LIFE_COMMIT_STATE_PENDING_SAVE:  return("PENDING_SAVE");
      case FTS_LIFE_COMMIT_STATE_COMMITTED:     return("COMMITTED");
      case FTS_LIFE_COMMIT_STATE_HANDOFF_READY: return("HANDOFF_READY");
      case FTS_LIFE_COMMIT_STATE_INVALIDATED:   return("INVALIDATED");
      case FTS_LIFE_COMMIT_STATE_REJECTED:      return("REJECTED");
      case FTS_LIFE_COMMIT_STATE_FAILED:        return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSLifeCommitIssueToString(const ENUM_FTS_LIFE_COMMIT_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_LIFE_COMMIT_ISSUE_NONE:                  return("NONE");
      case FTS_LIFE_COMMIT_ISSUE_NOT_CONFIGURED:        return("NOT_CONFIGURED");
      case FTS_LIFE_COMMIT_ISSUE_INVALID_POLICY:        return("INVALID_POLICY");
      case FTS_LIFE_COMMIT_ISSUE_INVALID_STATE:         return("INVALID_STATE");
      case FTS_LIFE_COMMIT_ISSUE_INVALID_CYCLE:         return("INVALID_CYCLE");
      case FTS_LIFE_COMMIT_ISSUE_STALE_CYCLE:           return("STALE_CYCLE");
      case FTS_LIFE_COMMIT_ISSUE_INVALID_REGISTRATION:  return("INVALID_REGISTRATION");
      case FTS_LIFE_COMMIT_ISSUE_DUPLICATE_STAGE:       return("DUPLICATE_STAGE");
      case FTS_LIFE_COMMIT_ISSUE_NO_PENDING_SAVE:       return("NO_PENDING_SAVE");
      case FTS_LIFE_COMMIT_ISSUE_SAVE_ID_MISMATCH:      return("SAVE_ID_MISMATCH");
      case FTS_LIFE_COMMIT_ISSUE_SAVE_FAILED:           return("SAVE_FAILED");
      case FTS_LIFE_COMMIT_ISSUE_DUPLICATE_COMMIT:      return("DUPLICATE_COMMIT");
      case FTS_LIFE_COMMIT_ISSUE_HANDOFF_BEFORE_COMMIT: return("HANDOFF_BEFORE_COMMIT");
      case FTS_LIFE_COMMIT_ISSUE_HANDOFF_INVALID:       return("HANDOFF_INVALID");
      case FTS_LIFE_COMMIT_ISSUE_EXPLICIT_INVALIDATION: return("EXPLICIT_INVALIDATION");
      case FTS_LIFE_COMMIT_ISSUE_INTERNAL_FAILURE:      return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

string FTSLifeCommitTrim(const string value,const int maximum_length)
  {
   if(maximum_length<=0) return("");
   if(StringLen(value)<=maximum_length) return(value);
   return(StringSubstr(value,0,maximum_length));
  }

struct SFTSLifeCommitPolicy
  {
   bool require_valid_registration;
   bool require_persistence_required;
   bool reject_preconfirmed_record;
   bool require_successful_save;
   bool require_exact_save_identity;
   bool require_recovery_handoff;
   bool reject_duplicate_stage;
   bool reject_duplicate_commit;
   bool valid;

   void Reset()
     {
      require_valid_registration=true;
      require_persistence_required=true;
      reject_preconfirmed_record=true;
      require_successful_save=true;
      require_exact_save_identity=true;
      require_recovery_handoff=true;
      reject_duplicate_stage=true;
      reject_duplicate_commit=true;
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
         validation_error="Lifecycle commit policy is not marked valid.";
         return(false);
        }

      if(!require_valid_registration ||
         !require_persistence_required ||
         !reject_preconfirmed_record ||
         !require_successful_save ||
         !require_exact_save_identity ||
         !require_recovery_handoff ||
         !reject_duplicate_stage ||
         !reject_duplicate_commit)
        {
         validation_error=
            "Lifecycle commit policy weakens mandatory fail-closed controls.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSLifeSaveRequest
  {
   int schema_version;
   ulong save_request_id;
   ulong commit_cycle_id;
   ulong registration_id;
   ulong approved_plan_id;
   ulong execution_record_id;
   ulong execution_id;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong position_ticket;
   datetime request_time;
   string symbol;
   string storage_key;
   string registration_fingerprint;
   bool write_required;
   bool acknowledged;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_LIFE_COMMIT_SCHEMA_VERSION;
      save_request_id=0;
      commit_cycle_id=0;
      registration_id=0;
      approved_plan_id=0;
      execution_record_id=0;
      execution_id=0;
      managed_position_id=0;
      lifecycle_id=0;
      position_ticket=0;
      request_time=0;
      symbol="";
      storage_key="";
      registration_fingerprint="";
      write_required=true;
      acknowledged=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";
      if(!valid)
        {
         validation_error="Lifecycle save request is not marked valid.";
         return(false);
        }

      if(schema_version!=FTS_LIFE_COMMIT_SCHEMA_VERSION ||
         save_request_id==0 || commit_cycle_id==0 ||
         registration_id==0 || approved_plan_id==0 ||
         execution_record_id==0 || execution_id==0 ||
         managed_position_id==0 || lifecycle_id==0 ||
         position_ticket==0 || request_time<=0)
        {
         validation_error="Lifecycle save request identity is invalid.";
         return(false);
        }

      if(StringLen(symbol)==0 ||
         StringLen(storage_key)==0 ||
         StringLen(registration_fingerprint)==0 ||
         !write_required || acknowledged)
        {
         validation_error="Lifecycle save request state is invalid.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSLifeSaveReceipt
  {
   int schema_version;
   ulong save_request_id;
   ulong registration_id;
   ulong storage_revision;
   datetime save_time;
   string storage_key;
   string registration_fingerprint;
   bool successful;
   bool durable;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_LIFE_COMMIT_SCHEMA_VERSION;
      save_request_id=0;
      registration_id=0;
      storage_revision=0;
      save_time=0;
      storage_key="";
      registration_fingerprint="";
      successful=false;
      durable=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";
      if(!valid)
        {
         validation_error="Lifecycle save receipt is not marked valid.";
         return(false);
        }

      if(schema_version!=FTS_LIFE_COMMIT_SCHEMA_VERSION ||
         save_request_id==0 || registration_id==0 ||
         storage_revision==0 || save_time<=0 ||
         StringLen(storage_key)==0 ||
         StringLen(registration_fingerprint)==0)
        {
         validation_error="Lifecycle save receipt identity is invalid.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSRecoveryHandoff
  {
   int schema_version;
   ulong handoff_id;
   ulong commit_cycle_id;
   ulong registration_id;
   ulong storage_revision;
   ulong approved_plan_id;
   ulong execution_record_id;
   ulong execution_id;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong position_ticket;
   ulong opening_order_ticket;
   ulong opening_deal_ticket;
   datetime handoff_time;
   datetime broker_open_time;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_POSITION_DIRECTION direction;
   double persisted_volume;
   double entry_price;
   double stop_loss;
   double tp1;
   double tp2;
   double tp3;
   string storage_key;
   string approved_plan_fingerprint;
   string registration_fingerprint;
   bool persistence_confirmed;
   bool recovery_scan_required;
   bool recovery_gate_must_remain_closed;
   bool broker_operation_performed;
   bool valid;
   string message;
   string error_message;

   void Reset()
     {
      schema_version=FTS_LIFE_COMMIT_SCHEMA_VERSION;
      handoff_id=0;
      commit_cycle_id=0;
      registration_id=0;
      storage_revision=0;
      approved_plan_id=0;
      execution_record_id=0;
      execution_id=0;
      managed_position_id=0;
      lifecycle_id=0;
      position_ticket=0;
      opening_order_ticket=0;
      opening_deal_ticket=0;
      handoff_time=0;
      broker_open_time=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      direction=FTS_POSITION_DIRECTION_NONE;
      persisted_volume=0.0;
      entry_price=0.0;
      stop_loss=0.0;
      tp1=0.0;
      tp2=0.0;
      tp3=0.0;
      storage_key="";
      approved_plan_fingerprint="";
      registration_fingerprint="";
      persistence_confirmed=false;
      recovery_scan_required=true;
      recovery_gate_must_remain_closed=true;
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
         validation_error="Recovery handoff is not marked valid.";
         return(false);
        }

      if(schema_version!=FTS_LIFE_COMMIT_SCHEMA_VERSION ||
         handoff_id==0 || commit_cycle_id==0 ||
         registration_id==0 || storage_revision==0 ||
         approved_plan_id==0 || execution_record_id==0 ||
         execution_id==0 || managed_position_id==0 ||
         lifecycle_id==0 || position_ticket==0 ||
         opening_order_ticket==0 || opening_deal_ticket==0 ||
         handoff_time<=0 || broker_open_time<=0)
        {
         validation_error="Recovery handoff identity is invalid.";
         return(false);
        }

      if(StringLen(symbol)==0 || timeframe==PERIOD_CURRENT ||
         direction==FTS_POSITION_DIRECTION_NONE ||
         persisted_volume<=0.0 || entry_price<=0.0 ||
         stop_loss<=0.0 || tp1<=0.0 || tp2<=0.0 || tp3<=0.0 ||
         StringLen(storage_key)==0 ||
         StringLen(approved_plan_fingerprint)==0 ||
         StringLen(registration_fingerprint)==0)
        {
         validation_error="Recovery handoff trading state is invalid.";
         return(false);
        }

      if(!persistence_confirmed ||
         !recovery_scan_required ||
         !recovery_gate_must_remain_closed ||
         broker_operation_performed)
        {
         validation_error="Recovery handoff safety state is inconsistent.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSLifeCommitResult
  {
   int schema_version;
   ulong operation_id;
   ulong commit_cycle_id;
   ulong registration_id;
   ulong save_request_id;
   ulong handoff_id;
   ENUM_FTS_LIFE_COMMIT_STATE state;
   ENUM_FTS_LIFE_COMMIT_ISSUE issue;
   datetime operation_time;
   bool accepted;
   bool save_pending;
   bool persistence_committed;
   bool handoff_ready;
   bool recovery_gate_open;
   bool broker_operation_performed;
   bool valid;
   string message;
   string error_message;
   SFTSLifeSaveRequest save_request;
   SFTSLifeSaveReceipt save_receipt;
   SFTSRecoveryHandoff recovery_handoff;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_LIFE_COMMIT_SCHEMA_VERSION;
      operation_id=0;
      commit_cycle_id=0;
      registration_id=0;
      save_request_id=0;
      handoff_id=0;
      state=FTS_LIFE_COMMIT_STATE_CREATED;
      issue=FTS_LIFE_COMMIT_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      save_pending=false;
      persistence_committed=false;
      handoff_ready=false;
      recovery_gate_open=false;
      broker_operation_performed=false;
      valid=false;
      message="";
      error_message="";
      save_request.Reset();
      save_receipt.Reset();
      recovery_handoff.Reset();
      operation_result.Reset();
     }

   bool IsCommitted() const
     {
      return(valid && accepted && persistence_committed &&
             !save_pending && !broker_operation_performed &&
             state==FTS_LIFE_COMMIT_STATE_COMMITTED &&
             issue==FTS_LIFE_COMMIT_ISSUE_NONE);
     }

   bool IsHandoffReady() const
     {
      return(valid && accepted && persistence_committed &&
             handoff_ready && !recovery_gate_open &&
             !broker_operation_performed &&
             state==FTS_LIFE_COMMIT_STATE_HANDOFF_READY &&
             issue==FTS_LIFE_COMMIT_ISSUE_NONE);
     }
  };

class CFTSPersistentLifecycleRecoveryHandoff
  {
private:
   SFTSLifeCommitPolicy m_policy;
   SFTSPersistentLifecycleRegistration m_registration;
   SFTSLifeSaveRequest m_save_request;
   SFTSLifeSaveReceipt m_save_receipt;
   SFTSRecoveryHandoff m_handoff;

   ENUM_FTS_LIFE_COMMIT_STATE m_state;
   ulong m_cycle_id;
   ulong m_next_operation_id;
   ulong m_next_save_request_id;
   ulong m_next_handoff_id;

   bool m_configured;
   bool m_cycle_active;
   bool m_invalidated;
   bool m_staged;
   bool m_committed;
   bool m_handoff_ready;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0) m_next_operation_id=1;
      const ulong value=m_next_operation_id++;
      if(m_next_operation_id==0) m_next_operation_id=1;
      return(value);
     }

   ulong NextSaveRequestId()
     {
      if(m_next_save_request_id==0) m_next_save_request_id=1;
      const ulong value=m_next_save_request_id++;
      if(m_next_save_request_id==0) m_next_save_request_id=1;
      return(value);
     }

   ulong NextHandoffId()
     {
      if(m_next_handoff_id==0) m_next_handoff_id=1;
      const ulong value=m_next_handoff_id++;
      if(m_next_handoff_id==0) m_next_handoff_id=1;
      return(value);
     }

   string BuildRegistrationFingerprint(
      const SFTSPersistentLifecycleRegistration &record)
     {
      return(StringFormat(
         "%I64u|%I64u|%I64u|%I64u|%I64u|%s|%.8f|%.10f|%.10f|%.10f|%.10f|%.10f",
         record.registration_id,
         record.approved_plan_id,
         record.execution_record_id,
         record.lifecycle_id,
         record.position_ticket,
         record.symbol,
         record.initial_volume,
         record.entry_price,
         record.stop_loss,
         record.tp1,
         record.tp2,
         record.tp3));
     }

   string BuildStorageKey(
      const SFTSPersistentLifecycleRegistration &record)
     {
      return(StringFormat(
         "FTS_LIFE_%s_%I64u_%I64u",
         record.symbol,
         record.position_ticket,
         record.lifecycle_id));
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_LIFE_COMMIT_ISSUE issue,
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
            "persistent_lifecycle_commit",
            message,operation_result,local_error))
        {
         error_message=local_error;
         return(false);
        }

      return(true);
     }

   bool Reject(const ulong registration_id,
               const datetime operation_time,
               const ENUM_FTS_LIFE_COMMIT_ISSUE issue,
               const string message,
               SFTSLifeCommitResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_LIFE_COMMIT_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.commit_cycle_id=(m_cycle_id==0 ? 1 : m_cycle_id);
      result.registration_id=(registration_id==0 ? 1 : registration_id);
      result.save_request_id=m_save_request.save_request_id;
      result.handoff_id=m_handoff.handoff_id;
      result.state=FTS_LIFE_COMMIT_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time<=0 ? TimeLocal() : operation_time);
      result.message=FTSLifeCommitTrim(message,FTS_LIFE_COMMIT_MAX_TEXT_LENGTH);
      result.error_message=FTSLifeCommitIssueToString(issue);
      result.save_request=m_save_request;
      result.save_receipt=m_save_receipt;
      result.recovery_handoff=m_handoff;

      if(!BuildOperation(result.operation_id,false,issue,
                         result.operation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

public:
   CFTSPersistentLifecycleRecoveryHandoff()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_registration.Reset();
      m_save_request.Reset();
      m_save_receipt.Reset();
      m_handoff.Reset();
      m_state=FTS_LIFE_COMMIT_STATE_CREATED;
      m_cycle_id=0;
      m_next_operation_id=1;
      m_next_save_request_id=1;
      m_next_handoff_id=1;
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
      m_staged=false;
      m_committed=false;
      m_handoff_ready=false;
     }

   bool Configure(const SFTSLifeCommitPolicy &policy,
                  string &error_message)
     {
      error_message="";
      string validation_error="";
      if(!policy.Validate(validation_error))
        {
         m_state=FTS_LIFE_COMMIT_STATE_FAILED;
         error_message=validation_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;
      m_state=FTS_LIFE_COMMIT_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong commit_cycle_id,
                   const datetime cycle_start_time,
                   SFTSLifeCommitResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(commit_cycle_id==0 ? 1 : commit_cycle_id);
      const datetime safe_time=(cycle_start_time<=0 ? TimeLocal() : cycle_start_time);

      if(!m_configured)
         return(Reject(safe_cycle,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_NOT_CONFIGURED,
                       "Lifecycle commit coordinator is not configured.",
                       result,error_message));

      if(commit_cycle_id==0 || cycle_start_time<=0)
         return(Reject(safe_cycle,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_INVALID_CYCLE,
                       "Lifecycle commit cycle identity is invalid.",
                       result,error_message));

      m_cycle_id=commit_cycle_id;
      m_registration.Reset();
      m_save_request.Reset();
      m_save_receipt.Reset();
      m_handoff.Reset();
      m_cycle_active=true;
      m_invalidated=false;
      m_staged=false;
      m_committed=false;
      m_handoff_ready=false;
      m_state=FTS_LIFE_COMMIT_STATE_CYCLE_ACTIVE;

      result.operation_id=NextOperationId();
      result.commit_cycle_id=m_cycle_id;
      result.registration_id=m_cycle_id;
      result.state=FTS_LIFE_COMMIT_STATE_CYCLE_ACTIVE;
      result.issue=FTS_LIFE_COMMIT_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.recovery_gate_open=false;
      result.message="Persistent Lifecycle commit cycle started.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         cycle_start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool StageSave(
      const SFTSPersistentLifecycleRegistration &registration,
      const datetime request_time,
      SFTSLifeCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_id=(registration.registration_id==0 ?
                           1 : registration.registration_id);
      const datetime safe_time=(request_time<=0 ? TimeLocal() : request_time);

      if(!m_configured)
         return(Reject(safe_id,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_NOT_CONFIGURED,
                       "Lifecycle commit coordinator is not configured.",
                       result,error_message));

      if(!m_cycle_active || m_invalidated)
         return(Reject(safe_id,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_INVALID_STATE,
                       "No active Lifecycle commit cycle exists.",
                       result,error_message));

      if(m_policy.reject_duplicate_stage && m_staged)
         return(Reject(safe_id,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_DUPLICATE_STAGE,
                       "A Lifecycle save is already staged.",
                       result,error_message));

      string validation_error="";
      if(!registration.Validate(validation_error))
         return(Reject(safe_id,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_INVALID_REGISTRATION,
                       "Persistent registration is invalid: "+validation_error,
                       result,error_message));

      if(m_policy.require_persistence_required &&
         !registration.persistence_required)
         return(Reject(safe_id,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_INVALID_REGISTRATION,
                       "Persistent registration does not require a save.",
                       result,error_message));

      if(m_policy.reject_preconfirmed_record &&
         registration.persistence_confirmed)
         return(Reject(safe_id,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_INVALID_REGISTRATION,
                       "Persistent registration is already confirmed.",
                       result,error_message));

      m_registration=registration;
      m_save_request.Reset();
      m_save_request.save_request_id=NextSaveRequestId();
      m_save_request.commit_cycle_id=m_cycle_id;
      m_save_request.registration_id=registration.registration_id;
      m_save_request.approved_plan_id=registration.approved_plan_id;
      m_save_request.execution_record_id=registration.execution_record_id;
      m_save_request.execution_id=registration.execution_id;
      m_save_request.managed_position_id=registration.managed_position_id;
      m_save_request.lifecycle_id=registration.lifecycle_id;
      m_save_request.position_ticket=registration.position_ticket;
      m_save_request.request_time=request_time;
      m_save_request.symbol=registration.symbol;
      m_save_request.storage_key=BuildStorageKey(registration);
      m_save_request.registration_fingerprint=
         BuildRegistrationFingerprint(registration);
      m_save_request.write_required=true;
      m_save_request.acknowledged=false;
      m_save_request.valid=true;
      m_save_request.message="Durable Lifecycle save required.";

      if(!m_save_request.Validate(validation_error))
         return(Reject(safe_id,request_time,
                       FTS_LIFE_COMMIT_ISSUE_INTERNAL_FAILURE,
                       "Built save request is invalid: "+validation_error,
                       result,error_message));

      m_staged=true;
      m_state=FTS_LIFE_COMMIT_STATE_PENDING_SAVE;

      result.operation_id=NextOperationId();
      result.commit_cycle_id=m_cycle_id;
      result.registration_id=registration.registration_id;
      result.save_request_id=m_save_request.save_request_id;
      result.state=FTS_LIFE_COMMIT_STATE_PENDING_SAVE;
      result.issue=FTS_LIFE_COMMIT_ISSUE_NONE;
      result.operation_time=request_time;
      result.accepted=true;
      result.save_pending=true;
      result.persistence_committed=false;
      result.handoff_ready=false;
      result.recovery_gate_open=false;
      result.message="Persistent Lifecycle save request staged.";
      result.save_request=m_save_request;

      if(!BuildOperation(result.operation_id,true,result.issue,
                         request_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool ConfirmSave(
      const SFTSLifeSaveReceipt &receipt,
      SFTSLifeCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";
      const datetime safe_time=(receipt.save_time<=0 ?
                                TimeLocal() : receipt.save_time);

      if(!m_staged || !m_save_request.valid)
         return(Reject(m_registration.registration_id,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_NO_PENDING_SAVE,
                       "No pending Lifecycle save exists.",
                       result,error_message));

      if(m_policy.reject_duplicate_commit && m_committed)
         return(Reject(m_registration.registration_id,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_DUPLICATE_COMMIT,
                       "Lifecycle persistence is already committed.",
                       result,error_message));

      string validation_error="";
      if(!receipt.Validate(validation_error))
         return(Reject(m_registration.registration_id,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_SAVE_FAILED,
                       "Lifecycle save receipt is invalid: "+validation_error,
                       result,error_message));

      if(m_policy.require_exact_save_identity &&
         (receipt.save_request_id!=m_save_request.save_request_id ||
          receipt.registration_id!=m_save_request.registration_id ||
          receipt.storage_key!=m_save_request.storage_key ||
          receipt.registration_fingerprint!=
             m_save_request.registration_fingerprint))
         return(Reject(m_registration.registration_id,receipt.save_time,
                       FTS_LIFE_COMMIT_ISSUE_SAVE_ID_MISMATCH,
                       "Lifecycle save receipt identity does not match request.",
                       result,error_message));

      if(m_policy.require_successful_save &&
         (!receipt.successful || !receipt.durable))
         return(Reject(m_registration.registration_id,receipt.save_time,
                       FTS_LIFE_COMMIT_ISSUE_SAVE_FAILED,
                       "Lifecycle persistence did not complete durably.",
                       result,error_message));

      m_save_receipt=receipt;
      m_save_request.acknowledged=true;
      m_committed=true;
      m_state=FTS_LIFE_COMMIT_STATE_COMMITTED;

      result.operation_id=NextOperationId();
      result.commit_cycle_id=m_cycle_id;
      result.registration_id=m_registration.registration_id;
      result.save_request_id=m_save_request.save_request_id;
      result.state=FTS_LIFE_COMMIT_STATE_COMMITTED;
      result.issue=FTS_LIFE_COMMIT_ISSUE_NONE;
      result.operation_time=receipt.save_time;
      result.accepted=true;
      result.save_pending=false;
      result.persistence_committed=true;
      result.handoff_ready=false;
      result.recovery_gate_open=false;
      result.message="Persistent Lifecycle save committed durably.";
      result.save_request=m_save_request;
      result.save_receipt=m_save_receipt;

      if(!BuildOperation(result.operation_id,true,result.issue,
                         receipt.save_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool BuildRecoveryHandoff(
      const datetime handoff_time,
      SFTSLifeCommitResult &result,
      string &error_message)
     {
      result.Reset();
      error_message="";
      const datetime safe_time=(handoff_time<=0 ? TimeLocal() : handoff_time);

      if(!m_committed || !m_save_receipt.valid)
         return(Reject(m_registration.registration_id,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_HANDOFF_BEFORE_COMMIT,
                       "Recovery handoff requires a durable persistence commit.",
                       result,error_message));

      m_handoff.Reset();
      m_handoff.handoff_id=NextHandoffId();
      m_handoff.commit_cycle_id=m_cycle_id;
      m_handoff.registration_id=m_registration.registration_id;
      m_handoff.storage_revision=m_save_receipt.storage_revision;
      m_handoff.approved_plan_id=m_registration.approved_plan_id;
      m_handoff.execution_record_id=m_registration.execution_record_id;
      m_handoff.execution_id=m_registration.execution_id;
      m_handoff.managed_position_id=m_registration.managed_position_id;
      m_handoff.lifecycle_id=m_registration.lifecycle_id;
      m_handoff.position_ticket=m_registration.position_ticket;
      m_handoff.opening_order_ticket=m_registration.opening_order_ticket;
      m_handoff.opening_deal_ticket=m_registration.opening_deal_ticket;
      m_handoff.handoff_time=handoff_time;
      m_handoff.broker_open_time=m_registration.broker_open_time;
      m_handoff.symbol=m_registration.symbol;
      m_handoff.timeframe=m_registration.timeframe;
      m_handoff.direction=m_registration.direction;
      m_handoff.persisted_volume=m_registration.initial_volume;
      m_handoff.entry_price=m_registration.entry_price;
      m_handoff.stop_loss=m_registration.stop_loss;
      m_handoff.tp1=m_registration.tp1;
      m_handoff.tp2=m_registration.tp2;
      m_handoff.tp3=m_registration.tp3;
      m_handoff.storage_key=m_save_receipt.storage_key;
      m_handoff.approved_plan_fingerprint=
         m_registration.approved_plan_fingerprint;
      m_handoff.registration_fingerprint=
         m_save_receipt.registration_fingerprint;
      m_handoff.persistence_confirmed=true;
      m_handoff.recovery_scan_required=true;
      m_handoff.recovery_gate_must_remain_closed=true;
      m_handoff.broker_operation_performed=false;
      m_handoff.valid=true;
      m_handoff.message=
         "Persistent Lifecycle committed; restart Recovery handoff ready.";

      string validation_error="";
      if(!m_handoff.Validate(validation_error))
         return(Reject(m_registration.registration_id,handoff_time,
                       FTS_LIFE_COMMIT_ISSUE_HANDOFF_INVALID,
                       "Recovery handoff is invalid: "+validation_error,
                       result,error_message));

      m_handoff_ready=true;
      m_state=FTS_LIFE_COMMIT_STATE_HANDOFF_READY;

      result.operation_id=NextOperationId();
      result.commit_cycle_id=m_cycle_id;
      result.registration_id=m_registration.registration_id;
      result.save_request_id=m_save_request.save_request_id;
      result.handoff_id=m_handoff.handoff_id;
      result.state=FTS_LIFE_COMMIT_STATE_HANDOFF_READY;
      result.issue=FTS_LIFE_COMMIT_ISSUE_NONE;
      result.operation_time=handoff_time;
      result.accepted=true;
      result.save_pending=false;
      result.persistence_committed=true;
      result.handoff_ready=true;
      result.recovery_gate_open=false;
      result.message="Restart-Recovery handoff created; Recovery Gate remains closed.";
      result.save_request=m_save_request;
      result.save_receipt=m_save_receipt;
      result.recovery_handoff=m_handoff;

      if(!BuildOperation(result.operation_id,true,result.issue,
                         handoff_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool InvalidateCycle(const ulong commit_cycle_id,
                        const datetime invalidation_time,
                        const string reason,
                        SFTSLifeCommitResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(commit_cycle_id==0 ? 1 : commit_cycle_id);
      const datetime safe_time=(invalidation_time<=0 ? TimeLocal() : invalidation_time);

      if(!m_configured)
         return(Reject(safe_cycle,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_NOT_CONFIGURED,
                       "Lifecycle commit coordinator is not configured.",
                       result,error_message));

      if(commit_cycle_id==0 || commit_cycle_id!=m_cycle_id)
         return(Reject(safe_cycle,safe_time,
                       FTS_LIFE_COMMIT_ISSUE_STALE_CYCLE,
                       "Invalidation references a non-active commit cycle.",
                       result,error_message));

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_LIFE_COMMIT_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.commit_cycle_id=m_cycle_id;
      result.registration_id=(m_registration.registration_id==0 ?
                              m_cycle_id : m_registration.registration_id);
      result.save_request_id=m_save_request.save_request_id;
      result.handoff_id=m_handoff.handoff_id;
      result.state=FTS_LIFE_COMMIT_STATE_INVALIDATED;
      result.issue=FTS_LIFE_COMMIT_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.save_pending=m_staged && !m_committed;
      result.persistence_committed=m_committed;
      result.handoff_ready=m_handoff_ready;
      result.recovery_gate_open=false;
      result.message=FTSLifeCommitTrim(reason,FTS_LIFE_COMMIT_MAX_TEXT_LENGTH);
      if(StringLen(result.message)==0)
         result.message="Lifecycle commit cycle invalidated.";
      result.error_message="EXPLICIT_INVALIDATION";
      result.save_request=m_save_request;
      result.save_receipt=m_save_receipt;
      result.recovery_handoff=m_handoff;

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool SavePending() const { return(m_staged && !m_committed); }
   bool PersistenceCommitted() const { return(m_committed); }
   bool HandoffReady() const { return(m_handoff_ready); }
   ENUM_FTS_LIFE_COMMIT_STATE State() const { return(m_state); }
  };

#endif // FTS_PERSISTENT_LIFECYCLE_RECOVERY_HANDOFF_COORDINATOR_MQH
