//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_RecoveryHandoffRegistrationAdapter.mqh              |
//+------------------------------------------------------------------+
#ifndef FTS_RECOVERY_HANDOFF_REGISTRATION_ADAPTER_MQH
#define FTS_RECOVERY_HANDOFF_REGISTRATION_ADAPTER_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>
#include <Failure_To_Success/Core/FTS_PersistentLifecycleRecoveryHandoffCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_TradePlanPersistence.mqh>
#include <Failure_To_Success/Core/FTS_RestartRecoveryReconciliation.mqh>
#include <Failure_To_Success/Core/FTS_RecoveryReconciliationCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_RecoveryGateCommitCoordinator.mqh>

#define FTS_REC_HANDOFF_ADAPTER_SCHEMA_VERSION 26048
#define FTS_REC_HANDOFF_ADAPTER_MAX_TEXT 256

enum ENUM_FTS_REC_HANDOFF_STATE
  {
   FTS_REC_HANDOFF_STATE_CREATED=0,
   FTS_REC_HANDOFF_STATE_CONFIGURED,
   FTS_REC_HANDOFF_STATE_COLLECTING,
   FTS_REC_HANDOFF_STATE_REGISTERED,
   FTS_REC_HANDOFF_STATE_MATCHED,
   FTS_REC_HANDOFF_STATE_RECONCILED,
   FTS_REC_HANDOFF_STATE_WAITING_SAVE,
   FTS_REC_HANDOFF_STATE_GATE_COMMITTED,
   FTS_REC_HANDOFF_STATE_INVALIDATED,
   FTS_REC_HANDOFF_STATE_REJECTED,
   FTS_REC_HANDOFF_STATE_FAILED
  };

enum ENUM_FTS_REC_HANDOFF_ISSUE
  {
   FTS_REC_HANDOFF_ISSUE_NONE=0,
   FTS_REC_HANDOFF_ISSUE_NOT_CONFIGURED,
   FTS_REC_HANDOFF_ISSUE_INVALID_POLICY,
   FTS_REC_HANDOFF_ISSUE_INVALID_STATE,
   FTS_REC_HANDOFF_ISSUE_INVALID_CYCLE,
   FTS_REC_HANDOFF_ISSUE_STALE_CYCLE,
   FTS_REC_HANDOFF_ISSUE_INVALID_HANDOFF,
   FTS_REC_HANDOFF_ISSUE_INVALID_RECORD,
   FTS_REC_HANDOFF_ISSUE_HANDOFF_RECORD_MISMATCH,
   FTS_REC_HANDOFF_ISSUE_DUPLICATE_HANDOFF,
   FTS_REC_HANDOFF_ISSUE_DUPLICATE_POSITION,
   FTS_REC_HANDOFF_ISSUE_DUPLICATE_LIFECYCLE,
   FTS_REC_HANDOFF_ISSUE_DUPLICATE_STORAGE_KEY,
   FTS_REC_HANDOFF_ISSUE_INVALID_BROKER,
   FTS_REC_HANDOFF_ISSUE_REPOSITORY_ADD_FAILED,
   FTS_REC_HANDOFF_ISSUE_MATCH_FAILED,
   FTS_REC_HANDOFF_ISSUE_RECONCILE_FAILED,
   FTS_REC_HANDOFF_ISSUE_SAVE_CONFIRM_FAILED,
   FTS_REC_HANDOFF_ISSUE_FINALIZE_FAILED,
   FTS_REC_HANDOFF_ISSUE_GATE_COMMIT_FAILED,
   FTS_REC_HANDOFF_ISSUE_GATE_NOT_ELIGIBLE,
   FTS_REC_HANDOFF_ISSUE_EXPLICIT_INVALIDATION,
   FTS_REC_HANDOFF_ISSUE_INTERNAL_FAILURE
  };

string FTSRecHandoffStateToString(const ENUM_FTS_REC_HANDOFF_STATE state)
  {
   switch(state)
     {
      case FTS_REC_HANDOFF_STATE_CREATED:        return("CREATED");
      case FTS_REC_HANDOFF_STATE_CONFIGURED:     return("CONFIGURED");
      case FTS_REC_HANDOFF_STATE_COLLECTING:     return("COLLECTING");
      case FTS_REC_HANDOFF_STATE_REGISTERED:     return("REGISTERED");
      case FTS_REC_HANDOFF_STATE_MATCHED:        return("MATCHED");
      case FTS_REC_HANDOFF_STATE_RECONCILED:     return("RECONCILED");
      case FTS_REC_HANDOFF_STATE_WAITING_SAVE:   return("WAITING_SAVE");
      case FTS_REC_HANDOFF_STATE_GATE_COMMITTED: return("GATE_COMMITTED");
      case FTS_REC_HANDOFF_STATE_INVALIDATED:    return("INVALIDATED");
      case FTS_REC_HANDOFF_STATE_REJECTED:       return("REJECTED");
      case FTS_REC_HANDOFF_STATE_FAILED:         return("FAILED");
     }
   return("UNKNOWN");
  }

string FTSRecHandoffIssueToString(const ENUM_FTS_REC_HANDOFF_ISSUE issue)
  {
   switch(issue)
     {
      case FTS_REC_HANDOFF_ISSUE_NONE:                    return("NONE");
      case FTS_REC_HANDOFF_ISSUE_NOT_CONFIGURED:          return("NOT_CONFIGURED");
      case FTS_REC_HANDOFF_ISSUE_INVALID_POLICY:          return("INVALID_POLICY");
      case FTS_REC_HANDOFF_ISSUE_INVALID_STATE:           return("INVALID_STATE");
      case FTS_REC_HANDOFF_ISSUE_INVALID_CYCLE:           return("INVALID_CYCLE");
      case FTS_REC_HANDOFF_ISSUE_STALE_CYCLE:             return("STALE_CYCLE");
      case FTS_REC_HANDOFF_ISSUE_INVALID_HANDOFF:         return("INVALID_HANDOFF");
      case FTS_REC_HANDOFF_ISSUE_INVALID_RECORD:          return("INVALID_RECORD");
      case FTS_REC_HANDOFF_ISSUE_HANDOFF_RECORD_MISMATCH: return("HANDOFF_RECORD_MISMATCH");
      case FTS_REC_HANDOFF_ISSUE_DUPLICATE_HANDOFF:       return("DUPLICATE_HANDOFF");
      case FTS_REC_HANDOFF_ISSUE_DUPLICATE_POSITION:      return("DUPLICATE_POSITION");
      case FTS_REC_HANDOFF_ISSUE_DUPLICATE_LIFECYCLE:     return("DUPLICATE_LIFECYCLE");
      case FTS_REC_HANDOFF_ISSUE_DUPLICATE_STORAGE_KEY:   return("DUPLICATE_STORAGE_KEY");
      case FTS_REC_HANDOFF_ISSUE_INVALID_BROKER:          return("INVALID_BROKER");
      case FTS_REC_HANDOFF_ISSUE_REPOSITORY_ADD_FAILED:   return("REPOSITORY_ADD_FAILED");
      case FTS_REC_HANDOFF_ISSUE_MATCH_FAILED:            return("MATCH_FAILED");
      case FTS_REC_HANDOFF_ISSUE_RECONCILE_FAILED:        return("RECONCILE_FAILED");
      case FTS_REC_HANDOFF_ISSUE_SAVE_CONFIRM_FAILED:     return("SAVE_CONFIRM_FAILED");
      case FTS_REC_HANDOFF_ISSUE_FINALIZE_FAILED:         return("FINALIZE_FAILED");
      case FTS_REC_HANDOFF_ISSUE_GATE_COMMIT_FAILED:      return("GATE_COMMIT_FAILED");
      case FTS_REC_HANDOFF_ISSUE_GATE_NOT_ELIGIBLE:       return("GATE_NOT_ELIGIBLE");
      case FTS_REC_HANDOFF_ISSUE_EXPLICIT_INVALIDATION:   return("EXPLICIT_INVALIDATION");
      case FTS_REC_HANDOFF_ISSUE_INTERNAL_FAILURE:        return("INTERNAL_FAILURE");
     }
   return("UNKNOWN");
  }

struct SFTSRecHandoffPolicy
  {
   SFTSRecoveryCoordinatorPolicy reconciliation_policy;
   SFTSRecoveryGateCommitPolicy gate_policy;

   bool require_valid_handoff;
   bool require_persisted_record;
   bool require_exact_identity;
   bool reject_duplicate_handoff;
   bool reject_duplicate_position;
   bool reject_duplicate_lifecycle;
   bool reject_duplicate_storage_key;
   bool require_gate_commit;
   bool valid;

   void Reset()
     {
      reconciliation_policy.Reset();
      gate_policy.Reset();
      require_valid_handoff=true;
      require_persisted_record=true;
      require_exact_identity=true;
      reject_duplicate_handoff=true;
      reject_duplicate_position=true;
      reject_duplicate_lifecycle=true;
      reject_duplicate_storage_key=true;
      require_gate_commit=true;
      valid=false;
     }

   void SetDefaults()
     {
      Reset();
      reconciliation_policy.item_reconciliation_policy.price_tolerance=0.00001;
      reconciliation_policy.item_reconciliation_policy.volume_tolerance=0.00000001;
      reconciliation_policy.item_reconciliation_policy.valid=true;
      reconciliation_policy.valid=true;
      gate_policy.SetDefaults();
      valid=true;
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";
      if(!valid)
        {
         validation_error="Recovery handoff adapter policy is not marked valid.";
         return(false);
        }

      string local_error="";
      if(!reconciliation_policy.Validate(local_error))
        {
         validation_error="Recovery coordinator policy is invalid: "+local_error;
         return(false);
        }

      if(!gate_policy.Validate(local_error))
        {
         validation_error="Recovery Gate policy is invalid: "+local_error;
         return(false);
        }

      if(!require_valid_handoff || !require_persisted_record ||
         !require_exact_identity || !reject_duplicate_handoff ||
         !reject_duplicate_position || !reject_duplicate_lifecycle ||
         !reject_duplicate_storage_key || !require_gate_commit)
        {
         validation_error="Recovery handoff policy weakens fail-closed controls.";
         return(false);
        }

      return(true);
     }
  };

struct SFTSRecHandoffResult
  {
   int schema_version;
   ulong operation_id;
   ulong cycle_id;
   ulong handoff_id;
   ulong persistence_record_id;
   ENUM_FTS_REC_HANDOFF_STATE state;
   ENUM_FTS_REC_HANDOFF_ISSUE issue;
   datetime operation_time;

   bool accepted;
   bool repository_registered;
   bool matching_complete;
   bool reconciliation_complete;
   bool persistence_complete;
   bool recovery_gate_committed;
   bool recovery_gate_open;
   bool downstream_evaluation_eligible;
   bool trading_authority_enabled;
   bool broker_operation_performed;
   bool valid;

   string message;
   string error_message;

   SFTSRecoveryCoordinatorResult recovery_result;
   SFTSRecoveryGateCommitResult gate_result;
   SFTSRecoveryGateSnapshot gate_snapshot;
   SFTSOperationResult operation_result;

   void Reset()
     {
      schema_version=FTS_REC_HANDOFF_ADAPTER_SCHEMA_VERSION;
      operation_id=0;
      cycle_id=0;
      handoff_id=0;
      persistence_record_id=0;
      state=FTS_REC_HANDOFF_STATE_CREATED;
      issue=FTS_REC_HANDOFF_ISSUE_NONE;
      operation_time=0;
      accepted=false;
      repository_registered=false;
      matching_complete=false;
      reconciliation_complete=false;
      persistence_complete=false;
      recovery_gate_committed=false;
      recovery_gate_open=false;
      downstream_evaluation_eligible=false;
      trading_authority_enabled=false;
      broker_operation_performed=false;
      valid=false;
      message="";
      error_message="";
      recovery_result.Reset();
      gate_result.Reset();
      gate_snapshot.Reset();
      operation_result.Reset();
     }

   bool IsCommitted() const
     {
      return(valid && accepted && repository_registered &&
             matching_complete && reconciliation_complete &&
             persistence_complete && recovery_gate_committed &&
             recovery_gate_open && downstream_evaluation_eligible &&
             !trading_authority_enabled && !broker_operation_performed &&
             state==FTS_REC_HANDOFF_STATE_GATE_COMMITTED &&
             issue==FTS_REC_HANDOFF_ISSUE_NONE);
     }
  };

class CFTSRecoveryHandoffRegistrationAdapter
  {
private:
   SFTSRecHandoffPolicy m_policy;
   CFTSRecoveryReconciliationCoordinator m_recovery;
   CFTSRecoveryGateCommitCoordinator m_gate;

   ENUM_FTS_REC_HANDOFF_STATE m_state;
   ulong m_cycle_id;
   ulong m_next_operation_id;
   ulong m_handoff_ids[];
   ulong m_position_tickets[];
   ulong m_lifecycle_ids[];
   string m_storage_keys[];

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

   bool ContainsULong(const ulong &values[],const ulong value) const
     {
      for(int i=0;i<ArraySize(values);i++)
         if(values[i]==value) return(true);
      return(false);
     }

   bool ContainsString(const string &values[],const string value) const
     {
      for(int i=0;i<ArraySize(values);i++)
         if(values[i]==value) return(true);
      return(false);
     }

   bool AppendULong(ulong &values[],const ulong value)
     {
      const int size=ArraySize(values)+1;
      if(ArrayResize(values,size)!=size) return(false);
      values[size-1]=value;
      return(true);
     }

   bool AppendString(string &values[],const string value)
     {
      const int size=ArraySize(values)+1;
      if(ArrayResize(values,size)!=size) return(false);
      values[size-1]=value;
      return(true);
     }

   bool BuildOperation(const ulong operation_id,
                       const bool success,
                       const ENUM_FTS_REC_HANDOFF_ISSUE issue,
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
               FTS_OPERATION_COMPONENT_RECOVERY,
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
            FTS_OPERATION_COMPONENT_RECOVERY,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            operation_time,0,(int)issue,
            "recovery_handoff_adapter",
            message,operation_result,local_error))
        {
         error_message=local_error;
         return(false);
        }

      return(true);
     }

   bool Reject(const ulong handoff_id,
               const ulong record_id,
               const datetime operation_time,
               const ENUM_FTS_REC_HANDOFF_ISSUE issue,
               const string message,
               SFTSRecHandoffResult &result,
               string &error_message)
     {
      result.Reset();
      error_message="";
      m_state=FTS_REC_HANDOFF_STATE_REJECTED;
      result.operation_id=NextOperationId();
      result.cycle_id=(m_cycle_id==0 ? 1 : m_cycle_id);
      result.handoff_id=handoff_id;
      result.persistence_record_id=record_id;
      result.state=FTS_REC_HANDOFF_STATE_REJECTED;
      result.issue=issue;
      result.operation_time=(operation_time<=0 ? TimeLocal() : operation_time);
      result.message=message;
      result.error_message=FTSRecHandoffIssueToString(issue);

      if(!BuildOperation(result.operation_id,false,issue,
                         result.operation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool ValidateLink(const SFTSRecoveryHandoff &handoff,
                     const SFTSPersistedTradePlanRecord &record,
                     string &validation_error) const
     {
      validation_error="";

      if(handoff.approved_plan_id!=record.approved_plan_id ||
         handoff.execution_record_id!=record.execution_record_id ||
         handoff.lifecycle_id!=record.lifecycle_id ||
         handoff.position_ticket!=record.position_ticket ||
         handoff.opening_order_ticket!=record.order_ticket ||
         handoff.opening_deal_ticket!=record.entry_deal_ticket)
        {
         validation_error="Handoff and persisted record identities differ.";
         return(false);
        }

      if(handoff.symbol!=record.symbol ||
         handoff.timeframe!=record.timeframe ||
         handoff.persisted_volume>
            record.original_volume+FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON ||
         MathAbs(handoff.entry_price-record.actual_entry_price)>
            m_policy.reconciliation_policy.item_reconciliation_policy.price_tolerance ||
         MathAbs(handoff.stop_loss-record.current_stop_loss)>
            m_policy.reconciliation_policy.item_reconciliation_policy.price_tolerance)
        {
         validation_error="Handoff and persisted trading state differ.";
         return(false);
        }

      if(handoff.direction!=
         (ENUM_FTS_POSITION_DIRECTION)record.direction)
        {
         validation_error="Handoff and persisted directions differ.";
         return(false);
        }

      for(int i=0;i<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;i++)
        {
         const double handoff_target=(i==0 ? handoff.tp1 :
                                     (i==1 ? handoff.tp2 : handoff.tp3));
         if(MathAbs(handoff_target-record.targets[i].target_price)>
            m_policy.reconciliation_policy.item_reconciliation_policy.price_tolerance)
           {
            validation_error=StringFormat("Handoff TP%d differs from persistence.",i+1);
            return(false);
           }
        }

      if(handoff.approved_plan_fingerprint!=record.approved_plan_fingerprint)
        {
         validation_error="Approved-plan fingerprints differ.";
         return(false);
        }

      return(true);
     }

public:
   CFTSRecoveryHandoffRegistrationAdapter()
     {
      Reset();
     }

   void Reset()
     {
      m_policy.Reset();
      m_recovery.Reset();
      m_gate.Reset();
      m_state=FTS_REC_HANDOFF_STATE_CREATED;
      m_cycle_id=0;
      m_next_operation_id=1;
      ArrayResize(m_handoff_ids,0);
      ArrayResize(m_position_tickets,0);
      ArrayResize(m_lifecycle_ids,0);
      ArrayResize(m_storage_keys,0);
      m_configured=false;
      m_cycle_active=false;
      m_invalidated=false;
     }

   bool Configure(const SFTSRecHandoffPolicy &policy,
                  string &error_message)
     {
      error_message="";
      string local_error="";
      if(!policy.Validate(local_error))
        {
         m_state=FTS_REC_HANDOFF_STATE_FAILED;
         error_message=local_error;
         return(false);
        }

      if(!m_recovery.Configure(policy.reconciliation_policy,local_error))
        {
         m_state=FTS_REC_HANDOFF_STATE_FAILED;
         error_message=local_error;
         return(false);
        }

      if(!m_gate.Configure(policy.gate_policy,local_error))
        {
         m_state=FTS_REC_HANDOFF_STATE_FAILED;
         error_message=local_error;
         return(false);
        }

      m_policy=policy;
      m_configured=true;
      m_state=FTS_REC_HANDOFF_STATE_CONFIGURED;
      return(true);
     }

   bool BeginCycle(const ulong cycle_id,
                   const datetime cycle_start_time,
                   SFTSRecHandoffResult &result,
                   string &error_message)
     {
      result.Reset();
      error_message="";
      const ulong safe_cycle=(cycle_id==0 ? 1 : cycle_id);
      const datetime safe_time=(cycle_start_time<=0 ? TimeLocal() : cycle_start_time);

      if(!m_configured)
         return(Reject(0,safe_cycle,safe_time,
                       FTS_REC_HANDOFF_ISSUE_NOT_CONFIGURED,
                       "Recovery handoff adapter is not configured.",
                       result,error_message));

      if(cycle_id==0 || cycle_start_time<=0)
         return(Reject(0,safe_cycle,safe_time,
                       FTS_REC_HANDOFF_ISSUE_INVALID_CYCLE,
                       "Recovery handoff cycle identity is invalid.",
                       result,error_message));

      m_cycle_id=cycle_id;
      ArrayResize(m_handoff_ids,0);
      ArrayResize(m_position_tickets,0);
      ArrayResize(m_lifecycle_ids,0);
      ArrayResize(m_storage_keys,0);

      if(!m_recovery.BeginCycle(cycle_id,cycle_start_time,error_message))
         return(false);

      SFTSRecoveryGateCommitResult gate_begin;
      gate_begin.Reset();
      if(!m_gate.BeginRecoveryCycle(cycle_id,cycle_start_time,
                                    gate_begin,error_message))
         return(false);

      m_cycle_active=true;
      m_invalidated=false;
      m_state=FTS_REC_HANDOFF_STATE_COLLECTING;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_REC_HANDOFF_STATE_COLLECTING;
      result.issue=FTS_REC_HANDOFF_ISSUE_NONE;
      result.operation_time=cycle_start_time;
      result.accepted=true;
      result.gate_result=gate_begin;
      result.recovery_gate_open=false;
      result.trading_authority_enabled=false;
      result.message="Recovery handoff collection started; all gates remain closed.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         cycle_start_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool RegisterHandoff(const SFTSRecoveryHandoff &handoff,
                        const SFTSPersistedTradePlanRecord &record,
                        SFTSRecHandoffResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";
      const datetime safe_time=(handoff.handoff_time<=0 ?
                                TimeLocal() : handoff.handoff_time);

      if(!m_cycle_active || m_invalidated)
         return(Reject(handoff.handoff_id,record.persistence_record_id,safe_time,
                       FTS_REC_HANDOFF_ISSUE_INVALID_STATE,
                       "No active Recovery handoff collection exists.",
                       result,error_message));

      string local_error="";
      if(!handoff.Validate(local_error))
         return(Reject(handoff.handoff_id,record.persistence_record_id,safe_time,
                       FTS_REC_HANDOFF_ISSUE_INVALID_HANDOFF,
                       "Recovery handoff is invalid: "+local_error,
                       result,error_message));

      if(!record.Validate(local_error))
         return(Reject(handoff.handoff_id,record.persistence_record_id,safe_time,
                       FTS_REC_HANDOFF_ISSUE_INVALID_RECORD,
                       "Persisted record is invalid: "+local_error,
                       result,error_message));

      CFTSTradePlanPersistenceBuilder builder;
      if(!builder.VerifyFingerprint(record,local_error))
         return(Reject(handoff.handoff_id,record.persistence_record_id,safe_time,
                       FTS_REC_HANDOFF_ISSUE_INVALID_RECORD,
                       "Persisted fingerprint is invalid: "+local_error,
                       result,error_message));

      if(!ValidateLink(handoff,record,local_error))
         return(Reject(handoff.handoff_id,record.persistence_record_id,safe_time,
                       FTS_REC_HANDOFF_ISSUE_HANDOFF_RECORD_MISMATCH,
                       local_error,result,error_message));

      if(ContainsULong(m_handoff_ids,handoff.handoff_id))
         return(Reject(handoff.handoff_id,record.persistence_record_id,safe_time,
                       FTS_REC_HANDOFF_ISSUE_DUPLICATE_HANDOFF,
                       "Recovery handoff is already registered.",
                       result,error_message));

      if(ContainsULong(m_position_tickets,handoff.position_ticket))
         return(Reject(handoff.handoff_id,record.persistence_record_id,safe_time,
                       FTS_REC_HANDOFF_ISSUE_DUPLICATE_POSITION,
                       "Recovery position ticket is already registered.",
                       result,error_message));

      if(ContainsULong(m_lifecycle_ids,handoff.lifecycle_id))
         return(Reject(handoff.handoff_id,record.persistence_record_id,safe_time,
                       FTS_REC_HANDOFF_ISSUE_DUPLICATE_LIFECYCLE,
                       "Recovery lifecycle ID is already registered.",
                       result,error_message));

      if(ContainsString(m_storage_keys,handoff.storage_key))
         return(Reject(handoff.handoff_id,record.persistence_record_id,safe_time,
                       FTS_REC_HANDOFF_ISSUE_DUPLICATE_STORAGE_KEY,
                       "Recovery storage key is already registered.",
                       result,error_message));

      if(!m_recovery.AddPersistedRecord(record,local_error))
         return(Reject(handoff.handoff_id,record.persistence_record_id,safe_time,
                       FTS_REC_HANDOFF_ISSUE_REPOSITORY_ADD_FAILED,
                       "Unable to add persisted record: "+local_error,
                       result,error_message));

      if(!AppendULong(m_handoff_ids,handoff.handoff_id) ||
         !AppendULong(m_position_tickets,handoff.position_ticket) ||
         !AppendULong(m_lifecycle_ids,handoff.lifecycle_id) ||
         !AppendString(m_storage_keys,handoff.storage_key))
         return(Reject(handoff.handoff_id,record.persistence_record_id,safe_time,
                       FTS_REC_HANDOFF_ISSUE_INTERNAL_FAILURE,
                       "Unable to allocate Recovery registration registry.",
                       result,error_message));

      m_state=FTS_REC_HANDOFF_STATE_REGISTERED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.handoff_id=handoff.handoff_id;
      result.persistence_record_id=record.persistence_record_id;
      result.state=FTS_REC_HANDOFF_STATE_REGISTERED;
      result.issue=FTS_REC_HANDOFF_ISSUE_NONE;
      result.operation_time=handoff.handoff_time;
      result.accepted=true;
      result.repository_registered=true;
      result.message="Recovery handoff and persisted provenance registered.";

      if(!BuildOperation(result.operation_id,true,result.issue,
                         result.operation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool AddBrokerPosition(const SFTSRestartBrokerPositionSnapshot &broker,
                          string &error_message)
     {
      error_message="";
      if(!m_cycle_active || m_invalidated)
        {
         error_message="No active Recovery collection exists.";
         return(false);
        }
      return(m_recovery.AddBrokerPosition(broker,error_message));
     }

   bool MatchAndReconcile(const datetime evaluation_time,
                          SFTSRecHandoffResult &result,
                          string &error_message)
     {
      result.Reset();
      error_message="";
      if(!m_cycle_active || m_invalidated)
         return(Reject(0,0,evaluation_time,
                       FTS_REC_HANDOFF_ISSUE_INVALID_STATE,
                       "No active Recovery cycle exists.",
                       result,error_message));

      string local_error="";
      if(!m_recovery.BuildMatches(local_error))
         return(Reject(0,0,evaluation_time,
                       FTS_REC_HANDOFF_ISSUE_MATCH_FAILED,
                       "Recovery matching failed: "+local_error,
                       result,error_message));

      m_state=FTS_REC_HANDOFF_STATE_MATCHED;

      if(!m_recovery.ReconcileMatches(evaluation_time,local_error))
         return(Reject(0,0,evaluation_time,
                       FTS_REC_HANDOFF_ISSUE_RECONCILE_FAILED,
                       "Recovery reconciliation failed: "+local_error,
                       result,error_message));

      m_state=(m_recovery.IsWaitingForSaves() ?
               FTS_REC_HANDOFF_STATE_WAITING_SAVE :
               FTS_REC_HANDOFF_STATE_RECONCILED);

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=m_state;
      result.issue=FTS_REC_HANDOFF_ISSUE_NONE;
      result.operation_time=evaluation_time;
      result.accepted=true;
      result.repository_registered=(ArraySize(m_handoff_ids)>0);
      result.matching_complete=true;
      result.reconciliation_complete=true;
      result.recovery_gate_open=false;
      result.trading_authority_enabled=false;
      result.message=(m_state==FTS_REC_HANDOFF_STATE_WAITING_SAVE ?
                      "Recovery reconciled; persistence save remains pending." :
                      "Recovery matching and reconciliation completed.");

      if(!BuildOperation(result.operation_id,true,result.issue,
                         evaluation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool ConfirmPersistenceSaved(const ulong persistence_record_id,
                                const bool save_succeeded,
                                const string save_error,
                                string &error_message)
     {
      return(m_recovery.ConfirmPersistenceSaved(
         persistence_record_id,save_succeeded,save_error,error_message));
     }

   bool FinalizeAndCommitGate(const datetime completion_time,
                              const datetime commit_time,
                              SFTSRecHandoffResult &result,
                              string &error_message)
     {
      result.Reset();
      error_message="";
      SFTSRecoveryCoordinatorResult recovery_result;
      recovery_result.Reset();
      string local_error="";

      if(!m_recovery.FinalizeCycle(completion_time,recovery_result,local_error))
         return(Reject(0,0,completion_time,
                       FTS_REC_HANDOFF_ISSUE_FINALIZE_FAILED,
                       "Recovery finalization failed: "+local_error,
                       result,error_message));

      if(!recovery_result.CanOpenRecoveryGate())
        {
         result.recovery_result=recovery_result;
         return(Reject(0,0,completion_time,
                       FTS_REC_HANDOFF_ISSUE_GATE_NOT_ELIGIBLE,
                       "Repository-wide Recovery is not eligible to open its gate.",
                       result,error_message));
        }

      SFTSRecoveryGateCommitResult gate_result;
      gate_result.Reset();
      if(!m_gate.CommitRecoveryCompletion(
            recovery_result,commit_time,gate_result,local_error))
         return(Reject(0,0,commit_time,
                       FTS_REC_HANDOFF_ISSUE_GATE_COMMIT_FAILED,
                       "Recovery Gate commit failed: "+local_error,
                       result,error_message));

      SFTSRecoveryGateSnapshot snapshot;
      snapshot.Reset();
      if(!m_gate.Snapshot(commit_time,snapshot,local_error))
         return(Reject(0,0,commit_time,
                       FTS_REC_HANDOFF_ISSUE_GATE_COMMIT_FAILED,
                       "Recovery Gate snapshot failed: "+local_error,
                       result,error_message));

      m_state=FTS_REC_HANDOFF_STATE_GATE_COMMITTED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_REC_HANDOFF_STATE_GATE_COMMITTED;
      result.issue=FTS_REC_HANDOFF_ISSUE_NONE;
      result.operation_time=commit_time;
      result.accepted=true;
      result.repository_registered=(ArraySize(m_handoff_ids)>0);
      result.matching_complete=true;
      result.reconciliation_complete=true;
      result.persistence_complete=true;
      result.recovery_gate_committed=gate_result.IsCommitted();
      result.recovery_gate_open=snapshot.RecoveryGateOpen();
      result.downstream_evaluation_eligible=
         snapshot.DownstreamEvaluationEligible();
      result.trading_authority_enabled=
         !snapshot.TradingAuthorityDisabled();
      result.broker_operation_performed=false;
      result.message=
         "Recovery Gate committed; downstream evaluation is eligible while trading remains closed.";
      result.recovery_result=recovery_result;
      result.gate_result=gate_result;
      result.gate_snapshot=snapshot;

      if(!BuildOperation(result.operation_id,true,result.issue,
                         commit_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool InvalidateCycle(const ulong cycle_id,
                        const datetime invalidation_time,
                        const string reason,
                        SFTSRecHandoffResult &result,
                        string &error_message)
     {
      result.Reset();
      error_message="";
      if(cycle_id==0 || cycle_id!=m_cycle_id)
         return(Reject(0,0,invalidation_time,
                       FTS_REC_HANDOFF_ISSUE_STALE_CYCLE,
                       "Invalidation references another Recovery cycle.",
                       result,error_message));

      SFTSRecoveryGateCommitResult gate_result;
      gate_result.Reset();
      string local_error="";
      if(!m_gate.InvalidateRecoveryCommit(
            cycle_id,invalidation_time,reason,gate_result,local_error))
         return(false);

      m_invalidated=true;
      m_cycle_active=false;
      m_state=FTS_REC_HANDOFF_STATE_INVALIDATED;

      result.operation_id=NextOperationId();
      result.cycle_id=m_cycle_id;
      result.state=FTS_REC_HANDOFF_STATE_INVALIDATED;
      result.issue=FTS_REC_HANDOFF_ISSUE_EXPLICIT_INVALIDATION;
      result.operation_time=invalidation_time;
      result.accepted=true;
      result.recovery_gate_open=false;
      result.trading_authority_enabled=false;
      result.message=reason;
      if(StringLen(result.message)==0)
         result.message="Recovery handoff cycle invalidated.";
      result.gate_result=gate_result;

      if(!BuildOperation(result.operation_id,false,result.issue,
                         invalidation_time,result.message,
                         result.operation_result,error_message))
         return(false);

      result.valid=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool RecoveryGateOpen() const { return(m_gate.RecoveryGateOpen()); }
   bool DownstreamEligible() const
     {
      return(m_gate.DownstreamEvaluationEligible());
     }
   ENUM_FTS_REC_HANDOFF_STATE State() const { return(m_state); }
  };

#endif
