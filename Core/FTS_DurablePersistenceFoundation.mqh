//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_DurablePersistenceFoundation.mqh                    |
//| Phase:   27 - End-to-End Validation                              |
//| Part:    3B.3F - Durable Persistence Foundation                  |
//+------------------------------------------------------------------+
#ifndef FTS_DURABLE_PERSISTENCE_FOUNDATION_MQH
#define FTS_DURABLE_PERSISTENCE_FOUNDATION_MQH

#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>
#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>
#include <Failure_To_Success/Core/FTS_TradePlanPersistence.mqh>
#include <Failure_To_Success/Core/FTS_PersistentLifecycleRecoveryHandoffCoordinator.mqh>
#include <Failure_To_Success/Core/FTS_PostExecutionRecoveryContract.mqh>

#define FTS_DURABLE_FOUNDATION_SCHEMA_VERSION 270336

//+------------------------------------------------------------------+
//| Authoritative broker-position snapshot capture policy.           |
//+------------------------------------------------------------------+
struct SFTSBrokerPositionSnapshotAuthorityConfig
  {
   string symbol;
   long   magic_number;
   bool   require_exact_ticket;
   bool   allow_unique_identity_fallback;
   bool   reject_ambiguous_fallback;
   bool   valid;

   void Reset()
     {
      symbol="";
      magic_number=0;
      require_exact_ticket=false;
      allow_unique_identity_fallback=true;
      reject_ambiguous_fallback=true;
      valid=false;
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(!valid || StringLen(symbol)==0 || magic_number<=0)
        {
         error_message="Broker-position snapshot authority configuration is invalid.";
         return(false);
        }
      if(!require_exact_ticket && !allow_unique_identity_fallback)
        {
         error_message="Snapshot authority has no permitted position-resolution route.";
         return(false);
        }
      if(!reject_ambiguous_fallback)
        {
         error_message="Ambiguous broker-position fallback must remain fail-closed.";
         return(false);
        }
      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Captures exactly one live broker position for an execution.      |
//+------------------------------------------------------------------+
class CFTSBrokerPositionSnapshotAuthority
  {
private:
   SFTSBrokerPositionSnapshotAuthorityConfig m_config;
   bool   m_configured;
   ulong  m_capture_attempts;
   ulong  m_successful_captures;
   ulong  m_failed_captures;
   string m_last_error;

   bool SelectByExecutionIdentity(const SFTSExecutionRecord &record,
                                  ulong &resolved_ticket,
                                  string &error_message)
     {
      resolved_ticket=record.execution_result.position_ticket;
      error_message="";

      if(resolved_ticket>0 && PositionSelectByTicket(resolved_ticket))
         return(true);

      if(record.execution_result.deal_ticket>0 &&
         HistoryDealSelect(record.execution_result.deal_ticket))
        {
         const ulong deal_position_id=(ulong)HistoryDealGetInteger(
            record.execution_result.deal_ticket,DEAL_POSITION_ID);
         if(deal_position_id>0 && PositionSelectByTicket(deal_position_id))
           {
            resolved_ticket=deal_position_id;
            return(true);
           }
        }

      if(m_config.require_exact_ticket)
        {
         error_message="Exact broker position ticket could not be selected.";
         return(false);
        }

      if(!m_config.allow_unique_identity_fallback)
        {
         error_message="Broker position fallback is disabled.";
         return(false);
        }

      ulong matched_ticket=0;
      int matched_count=0;
      const int total=PositionsTotal();
      for(int index=0; index<total; index++)
        {
         const ulong ticket=PositionGetTicket(index);
         if(ticket==0 || !PositionSelectByTicket(ticket))
            continue;
         const string symbol=PositionGetString(POSITION_SYMBOL);
         const long magic=(long)PositionGetInteger(POSITION_MAGIC);
         if(symbol!=m_config.symbol || magic!=m_config.magic_number)
            continue;

         matched_ticket=ticket;
         matched_count++;
        }

      if(matched_count!=1)
        {
         error_message=StringFormat(
            "Unique broker-position fallback failed: matches=%d symbol=%s magic=%I64d.",
            matched_count,m_config.symbol,m_config.magic_number);
         return(false);
        }

      if(!PositionSelectByTicket(matched_ticket))
        {
         error_message="Resolved fallback position could not be reselected.";
         return(false);
        }

      resolved_ticket=matched_ticket;
      return(true);
     }

   bool BuildSelectedSnapshot(const ulong ticket,
                              SFTSBrokerPositionSnapshot &snapshot,
                              string &error_message)
     {
      snapshot.Reset();
      error_message="";

      if(ticket==0 || !PositionSelectByTicket(ticket))
        {
         error_message="Broker position ticket is unavailable during snapshot construction.";
         return(false);
        }

      snapshot.position_ticket=ticket;
      snapshot.position_identifier=(ulong)PositionGetInteger(POSITION_IDENTIFIER);
      snapshot.symbol=PositionGetString(POSITION_SYMBOL);
      snapshot.magic_number=(long)PositionGetInteger(POSITION_MAGIC);
      snapshot.position_type=(ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);

      if(!FTSResolveBrokerPositionDirection(snapshot.position_type,
                                             snapshot.direction,
                                             error_message))
        {
         snapshot.Reset();
         return(false);
        }

      snapshot.volume=PositionGetDouble(POSITION_VOLUME);
      snapshot.open_price=PositionGetDouble(POSITION_PRICE_OPEN);
      snapshot.current_price=PositionGetDouble(POSITION_PRICE_CURRENT);
      snapshot.stop_loss=PositionGetDouble(POSITION_SL);
      snapshot.take_profit=PositionGetDouble(POSITION_TP);
      snapshot.profit=PositionGetDouble(POSITION_PROFIT);
      snapshot.swap=PositionGetDouble(POSITION_SWAP);
      snapshot.open_time=(datetime)PositionGetInteger(POSITION_TIME);
      snapshot.update_time=(datetime)PositionGetInteger(POSITION_TIME_UPDATE);
      snapshot.capture_time=FTSPositionSafeCurrentTime();
      snapshot.selected=true;
      snapshot.exists=true;
      snapshot.valid=true;
      snapshot.comment=PositionGetString(POSITION_COMMENT);
      snapshot.summary=StringFormat(
         "ticket=%I64u identifier=%I64u symbol=%s magic=%I64d direction=%d volume=%.8f open=%.10f current=%.10f sl=%.10f tp=%.10f",
         snapshot.position_ticket,snapshot.position_identifier,snapshot.symbol,
         snapshot.magic_number,(int)snapshot.direction,snapshot.volume,
         snapshot.open_price,snapshot.current_price,snapshot.stop_loss,
         snapshot.take_profit);

      if(snapshot.symbol!=m_config.symbol ||
         snapshot.magic_number!=m_config.magic_number)
        {
         error_message="Captured broker position does not match configured symbol and magic number.";
         snapshot.error_message=error_message;
         snapshot.valid=false;
         return(false);
        }

      if(!FTSValidateBrokerPositionSnapshot(snapshot,error_message))
        {
         snapshot.error_message=error_message;
         snapshot.valid=false;
         return(false);
        }
      return(true);
     }

public:
   CFTSBrokerPositionSnapshotAuthority()
     {
      m_config.Reset();
      m_configured=false;
      m_capture_attempts=0;
      m_successful_captures=0;
      m_failed_captures=0;
      m_last_error="";
     }

   bool Configure(const SFTSBrokerPositionSnapshotAuthorityConfig &configuration,
                  string &error_message)
     {
      error_message="";
      if(!configuration.Validate(error_message))
         return(false);
      m_config=configuration;
      m_configured=true;
      m_last_error="";
      return(true);
     }

   bool CaptureForExecution(const SFTSExecutionRecord &record,
                            SFTSBrokerPositionSnapshot &snapshot,
                            string &error_message)
     {
      snapshot.Reset();
      error_message="";
      m_capture_attempts++;

      if(!m_configured)
        {
         error_message="Broker-position snapshot authority is not configured.";
         m_failed_captures++;
         m_last_error=error_message;
         return(false);
        }
      if(!record.valid || !record.execution_result.valid ||
         !record.execution_result.successful ||
         (!record.execution_result.filled && !record.execution_result.partially_filled) ||
         (record.execution_result.position_ticket==0 &&
          record.execution_result.deal_ticket==0))
        {
         error_message="Execution record does not prove a successful live-position operation.";
         m_failed_captures++;
         m_last_error=error_message;
         return(false);
        }

      ulong ticket=0;
      if(!SelectByExecutionIdentity(record,ticket,error_message) ||
         !BuildSelectedSnapshot(ticket,snapshot,error_message))
        {
         m_failed_captures++;
         m_last_error=error_message;
         return(false);
        }

      m_successful_captures++;
      m_last_error="";
      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Durable repository owner and read-after-write receipt authority. |
//+------------------------------------------------------------------+
class CFTSDurablePersistenceFoundation
  {
private:
   CFTSTradePlanPersistenceRepository m_repository;
   SFTSTradePlanPersistenceConfig m_config;
   bool m_configured;
   ulong m_storage_revision;
   string m_last_error;
   CFTSDurablePartialCommitStore m_partial_commit_store;
   ulong m_next_partial_commit_record_id;

public:
   CFTSDurablePersistenceFoundation()
     {
      m_config.Reset();
      m_configured=false;
      m_storage_revision=1;
      m_last_error="";
      m_next_partial_commit_record_id=1;
     }

   bool Configure(const SFTSTradePlanPersistenceConfig &configuration,
                  string &error_message)
     {
      error_message="";
      if(!configuration.Validate(error_message))
         return(false);
      if(!m_repository.Configure(configuration,error_message))
         return(false);
      m_config=configuration;
      m_configured=true;
      m_last_error="";
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }

   bool SaveAndVerify(const SFTSPersistedTradePlanRecord &record,
                      const SFTSLifeSaveRequest &save_request,
                      SFTSLifeSaveReceipt &receipt,
                      string &error_message)
     {
      receipt.Reset();
      error_message="";
      if(!m_configured)
        {
         error_message="Durable persistence foundation is not configured.";
         m_last_error=error_message;
         return(false);
        }

      string validation_error="";
      if(!save_request.Validate(validation_error))
        {
         error_message="Lifecycle save request is invalid: "+validation_error;
         m_last_error=error_message;
         return(false);
        }
      if(!record.valid || record.approved_plan_id!=save_request.approved_plan_id)
        {
         error_message="Persisted record does not match the lifecycle save request.";
         m_last_error=error_message;
         return(false);
        }

      if(!m_repository.Save(record,error_message))
        {
         m_last_error=error_message;
         return(false);
        }

      SFTSPersistedTradePlanRecord loaded;
      loaded.Reset();
      if(!m_repository.Load(record.approved_plan_id,loaded,error_message))
        {
         m_last_error="Read-after-write verification failed: "+error_message;
         error_message=m_last_error;
         return(false);
        }

      if(loaded.persistence_record_id!=record.persistence_record_id ||
         loaded.approved_plan_id!=record.approved_plan_id ||
         loaded.execution_record_id!=record.execution_record_id ||
         loaded.position_ticket!=record.position_ticket ||
         loaded.persistence_fingerprint!=record.persistence_fingerprint)
        {
         error_message="Read-after-write persistence identity or fingerprint mismatch.";
         m_last_error=error_message;
         return(false);
        }

      if(m_storage_revision==0)
         m_storage_revision=1;

      receipt.schema_version=FTS_LIFE_COMMIT_SCHEMA_VERSION;
      receipt.save_request_id=save_request.save_request_id;
      receipt.registration_id=save_request.registration_id;
      receipt.storage_revision=m_storage_revision++;
      receipt.save_time=FTSPositionSafeCurrentTime();
      receipt.storage_key=save_request.storage_key;
      receipt.registration_fingerprint=save_request.registration_fingerprint;
      receipt.successful=true;
      receipt.durable=m_config.flush_after_write;
      receipt.valid=true;
      receipt.message="Trade-plan record saved and verified by read-after-write comparison.";
      receipt.error_message="";

      if(!receipt.Validate(validation_error) || !receipt.durable)
        {
         receipt.valid=false;
         error_message=!receipt.durable ?
            "Durable receipt requires flush-after-write persistence." : validation_error;
         receipt.error_message=error_message;
         m_last_error=error_message;
         return(false);
        }

      m_last_error="";
      return(true);
     }


   bool ConfigurePartialCommitStore(const SFTSDurablePartialCommitStoreConfig &configuration,
                                    string &error_message)
     {
      if(!m_partial_commit_store.Configure(configuration,error_message))
         return(false);
      string id_error="";
      const ulong highest=m_partial_commit_store.HighestRecordId(id_error);
      if(StringLen(id_error)>0)
        {
         error_message="Unable to restore durable partial-commit record identity: "+id_error;
         return(false);
        }
      m_next_partial_commit_record_id=(highest==0 ? 1 : highest+1);
      if(m_next_partial_commit_record_id==0)
        {
         error_message="Durable partial-commit record identity exhausted.";
         return(false);
        }
      return(true);
     }

   bool SavePartialCommit(const SFTSPostExecutionPartialCommit &partial_commit,
                          SFTSDurablePartialCommitRecord &record,
                          string &error_message)
     {
      record.Reset(); error_message="";
      if(!m_partial_commit_store.IsConfigured())
        { error_message="Durable partial-commit store is not configured."; return(false); }
      ulong record_id=m_next_partial_commit_record_id++;
      if(record_id==0) record_id=m_next_partial_commit_record_id++;
      if(!FTSBuildDurablePartialCommitRecord(partial_commit,record_id,record,error_message)) return(false);
      return(m_partial_commit_store.SaveAndVerify(record,error_message));
     }

   bool LoadPartialCommit(const ulong record_id,SFTSDurablePartialCommitRecord &record,string &error_message)
     { return(m_partial_commit_store.Load(record_id,record,error_message)); }

   bool DiscoverPartialCommits(SFTSDurablePartialCommitRecord &records[],string &error_message)
     { return(m_partial_commit_store.Discover(records,error_message)); }

   bool CompletePartialCommit(const ulong record_id,
                              const string completion_message,
                              string &error_message)
     {
      SFTSDurablePartialCommitRecord record;
      record.Reset();
      if(!m_partial_commit_store.Load(record_id,record,error_message))
         return(false);
      if(!m_partial_commit_store.ArchiveCompletion(
            record,FTSPositionSafeCurrentTime(),completion_message,error_message))
         return(false);
      return(m_partial_commit_store.Remove(record_id,error_message));
     }

   bool CompletePartialCommit(const ulong record_id,string &error_message)
     { return(CompletePartialCommit(record_id,"Partial-commit recovery completed.",error_message)); }

   bool Exists(const ulong approved_plan_id)
     {
      return(m_configured && m_repository.Exists(approved_plan_id));
     }
  };

#endif // FTS_DURABLE_PERSISTENCE_FOUNDATION_MQH
