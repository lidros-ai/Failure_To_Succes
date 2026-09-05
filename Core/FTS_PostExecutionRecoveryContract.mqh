//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_PostExecutionRecoveryContract.mqh                   |
//+------------------------------------------------------------------+
#ifndef FTS_POST_EXECUTION_RECOVERY_CONTRACT_MQH
#define FTS_POST_EXECUTION_RECOVERY_CONTRACT_MQH

#include <Failure_To_Success/Core/FTS_ExecutionLifecycleRegistrationAdapter.mqh>

#define FTS_POST_EXEC_RECOVERY_SCHEMA_VERSION 270333

struct SFTSDurablePartialCommitRecord
  {
   int schema_version;
   ulong record_id;
   ulong partial_commit_id;
   ulong cycle_id;
   ulong execution_record_id;
   ulong execution_id;
   ulong approved_plan_id;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong position_ticket;
   ulong opening_order_ticket;
   ulong opening_deal_ticket;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_POST_EXECUTION_STAGE resume_stage;
   datetime created_time;
   datetime saved_time;
   int resume_attempts;
   bool position_committed;
   bool lifecycle_committed;
   bool persistence_committed;
   bool recovery_registered;
   bool completed;
   bool valid;
   string source_contract_fingerprint;
   string record_fingerprint;
   string last_error;

   void Reset()
     {
      schema_version=FTS_POST_EXEC_RECOVERY_SCHEMA_VERSION;
      record_id=0; partial_commit_id=0; cycle_id=0;
      execution_record_id=0; execution_id=0; approved_plan_id=0;
      managed_position_id=0; lifecycle_id=0; position_ticket=0;
      opening_order_ticket=0; opening_deal_ticket=0;
      symbol=""; timeframe=PERIOD_CURRENT;
      resume_stage=FTS_POST_EXEC_STAGE_NONE;
      created_time=0; saved_time=0; resume_attempts=0;
      position_committed=false; lifecycle_committed=false;
      persistence_committed=false; recovery_registered=false;
      completed=false; valid=false;
      source_contract_fingerprint=""; record_fingerprint=""; last_error="";
     }

   string BuildFingerprint() const
     {
      return(StringFormat("DPC-%I64u-%I64u-%I64u-%I64u-%I64u-%I64u-%d-%d-%d-%d",
                          record_id,partial_commit_id,execution_record_id,
                          approved_plan_id,managed_position_id,position_ticket,
                          (int)resume_stage,(int)position_committed,
                          (int)lifecycle_committed,(int)persistence_committed));
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(!valid || schema_version!=FTS_POST_EXEC_RECOVERY_SCHEMA_VERSION)
        { error_message="Durable partial-commit record schema or validity is invalid."; return(false); }
      if(record_id==0 || partial_commit_id==0 || cycle_id==0 || execution_record_id==0 ||
         execution_id==0 || approved_plan_id==0 || managed_position_id==0 ||
         position_ticket==0 || StringLen(symbol)==0 || created_time<=0 || saved_time<=0)
        { error_message="Durable partial-commit record identity is incomplete."; return(false); }
      if(!position_committed)
        { error_message="Durable partial-commit record does not prove Position commitment."; return(false); }
      if(completed)
        {
         if(!lifecycle_committed || !persistence_committed || resume_stage!=FTS_POST_EXEC_STAGE_COMPLETE)
           { error_message="Completed durable partial-commit state is inconsistent."; return(false); }
        }
      else if(resume_stage!=FTS_POST_EXEC_STAGE_LIFECYCLE &&
              resume_stage!=FTS_POST_EXEC_STAGE_PERSISTENCE)
        { error_message="Pending durable partial-commit resume stage is invalid."; return(false); }
      if(StringLen(source_contract_fingerprint)==0 ||
         StringLen(record_fingerprint)==0 || record_fingerprint!=BuildFingerprint())
        { error_message="Durable partial-commit fingerprint is missing or stale."; return(false); }
      return(true);
     }
  };

bool FTSBuildDurablePartialCommitRecord(const SFTSPostExecutionPartialCommit &partial_commit,
                                        const ulong record_id,
                                        SFTSDurablePartialCommitRecord &record,
                                        string &error_message)
  {
   record.Reset(); error_message="";
   string local_error="";
   SFTSPostExecutionPartialCommit checked=partial_commit;
   if(!checked.Validate(local_error))
     { error_message="Partial-commit contract is invalid: "+local_error; return(false); }
   if(record_id==0)
     { error_message="Durable partial-commit record ID is zero."; return(false); }

   record.record_id=record_id;
   record.partial_commit_id=checked.partial_commit_id;
   record.cycle_id=checked.cycle_id;
   record.execution_record_id=checked.execution_record_id;
   record.execution_id=checked.execution_id;
   record.approved_plan_id=checked.approved_plan_id;
   record.managed_position_id=checked.managed_position_id;
   record.lifecycle_id=checked.lifecycle_id;
   record.position_ticket=checked.position_ticket;
   record.opening_order_ticket=checked.managed_position.opening_order_ticket;
   record.opening_deal_ticket=checked.managed_position.opening_deal_ticket;
   record.symbol=checked.managed_position.symbol;
   record.timeframe=checked.managed_position.timeframe;
   record.resume_stage=checked.next_required_stage;
   record.created_time=checked.created_time;
   record.saved_time=TimeLocal();
   record.resume_attempts=checked.resume_attempts;
   record.position_committed=checked.position_committed;
   record.lifecycle_committed=checked.lifecycle_committed;
   record.persistence_committed=checked.persistence_package_ready;
   record.recovery_registered=false;
   record.completed=checked.completed;
   record.source_contract_fingerprint=checked.contract_fingerprint;
   record.valid=true;
   record.record_fingerprint=record.BuildFingerprint();
   if(!record.Validate(local_error))
     { record.valid=false; error_message=local_error; return(false); }
   return(true);
  }

struct SFTSDurablePartialCommitStoreConfig
  {
   string directory_name;
   string file_prefix;
   bool use_common_files;
   bool flush_after_write;
   bool valid;
   void Reset(){ directory_name="Failure_To_Success\\Recovery"; file_prefix="FTS_PartialCommit_"; use_common_files=false; flush_after_write=true; valid=false; }
   void SetDefaults(){ Reset(); valid=true; }
   bool Validate(string &error_message) const
     {
      error_message="";
      if(!valid || StringLen(directory_name)==0 || StringLen(file_prefix)==0)
        { error_message="Durable partial-commit store configuration is invalid."; return(false); }
      if(!flush_after_write)
        { error_message="Durable partial-commit storage requires flush-after-write."; return(false); }
      return(true);
     }
  };

class CFTSDurablePartialCommitStore
  {
private:
   SFTSDurablePartialCommitStoreConfig m_config;
   bool m_configured;

   string Path(const ulong record_id) const
     { return(m_config.directory_name+"\\"+m_config.file_prefix+(string)record_id+".csv"); }

   string IndexPath() const
     { return(m_config.directory_name+"\\"+m_config.file_prefix+"Index.csv"); }

   string ArchivePath() const
     { return(m_config.directory_name+"\\"+m_config.file_prefix+"Completed.csv"); }

   int CommonFlag() const
     { return(m_config.use_common_files ? FILE_COMMON : 0); }

   int RecordWriteFlags() const
     {
      int flags=FILE_CSV|FILE_ANSI|FILE_READ|FILE_WRITE|FILE_SHARE_READ;
      if(m_config.use_common_files) flags|=FILE_COMMON;
      return(flags);
     }

   int ReadFlags() const
     {
      int flags=FILE_CSV|FILE_ANSI|FILE_READ|FILE_SHARE_READ;
      if(m_config.use_common_files) flags|=FILE_COMMON;
      return(flags);
     }

   bool LoadIndex(ulong &record_ids[],string &error_message) const
     {
      ArrayResize(record_ids,0);
      error_message="";
      if(!m_configured)
        { error_message="Durable partial-commit store is not configured."; return(false); }

      if(!FileIsExist(IndexPath(),CommonFlag()))
         return(true);

      int handle=FileOpen(IndexPath(),ReadFlags(),';');
      if(handle==INVALID_HANDLE)
        { error_message="Cannot open durable partial-commit index. Error="+(string)GetLastError(); return(false); }

      while(!FileIsEnding(handle))
        {
         ulong record_id=(ulong)FileReadNumber(handle);
         if(record_id==0)
            continue;
         bool duplicate=false;
         for(int i=0;i<ArraySize(record_ids);i++)
            if(record_ids[i]==record_id){ duplicate=true; break; }
         if(duplicate)
            continue;
         int count=ArraySize(record_ids);
         if(ArrayResize(record_ids,count+1)!=count+1)
           { FileClose(handle); error_message="Unable to allocate durable partial-commit index."; return(false); }
         record_ids[count]=record_id;
        }
      FileClose(handle);
      return(true);
     }

   bool SaveIndex(const ulong &record_ids[],string &error_message) const
     {
      error_message="";
      int handle=FileOpen(IndexPath(),RecordWriteFlags(),';');
      if(handle==INVALID_HANDLE)
        { error_message="Cannot write durable partial-commit index. Error="+(string)GetLastError(); return(false); }
      FileSeek(handle,0,SEEK_SET);
      for(int i=0;i<ArraySize(record_ids);i++)
         if(record_ids[i]>0)
            FileWrite(handle,record_ids[i]);
      if(m_config.flush_after_write) FileFlush(handle);
      FileClose(handle);
      return(true);
     }

   bool AddIndexId(const ulong record_id,string &error_message) const
     {
      ulong ids[];
      if(!LoadIndex(ids,error_message)) return(false);
      for(int i=0;i<ArraySize(ids);i++)
         if(ids[i]==record_id) return(true);
      int count=ArraySize(ids);
      if(ArrayResize(ids,count+1)!=count+1)
        { error_message="Unable to extend durable partial-commit index."; return(false); }
      ids[count]=record_id;
      return(SaveIndex(ids,error_message));
     }

   bool RemoveIndexId(const ulong record_id,string &error_message) const
     {
      ulong ids[];
      if(!LoadIndex(ids,error_message)) return(false);
      int write_index=0;
      for(int i=0;i<ArraySize(ids);i++)
        {
         if(ids[i]==record_id) continue;
         ids[write_index++]=ids[i];
        }
      ArrayResize(ids,write_index);
      return(SaveIndex(ids,error_message));
     }

public:
   CFTSDurablePartialCommitStore(){ m_config.Reset(); m_configured=false; }

   bool Configure(const SFTSDurablePartialCommitStoreConfig &config,string &error_message)
     {
      error_message="";
      if(!config.Validate(error_message)) return(false);
      m_config=config;
      m_configured=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }

   bool SaveAndVerify(const SFTSDurablePartialCommitRecord &record,string &error_message)
     {
      error_message=""; string local_error="";
      if(!m_configured){ error_message="Durable partial-commit store is not configured."; return(false); }
      if(!record.Validate(local_error)){ error_message=local_error; return(false); }

      int handle=FileOpen(Path(record.record_id),RecordWriteFlags(),';');
      if(handle==INVALID_HANDLE){ error_message="Cannot open durable partial-commit file. Error="+(string)GetLastError(); return(false); }
      FileSeek(handle,0,SEEK_SET);
      FileWrite(handle,record.schema_version,record.record_id,record.partial_commit_id,record.cycle_id,
                record.execution_record_id,record.execution_id,record.approved_plan_id,
                record.managed_position_id,record.lifecycle_id,record.position_ticket,
                record.opening_order_ticket,record.opening_deal_ticket,record.symbol,(int)record.timeframe,
                (int)record.resume_stage,(long)record.created_time,(long)record.saved_time,record.resume_attempts,
                (int)record.position_committed,(int)record.lifecycle_committed,(int)record.persistence_committed,
                (int)record.recovery_registered,(int)record.completed,(int)record.valid,
                record.source_contract_fingerprint,record.record_fingerprint,record.last_error);
      if(m_config.flush_after_write) FileFlush(handle);
      FileClose(handle);

      SFTSDurablePartialCommitRecord loaded; loaded.Reset();
      if(!Load(record.record_id,loaded,error_message)) return(false);
      if(loaded.record_fingerprint!=record.record_fingerprint ||
         loaded.partial_commit_id!=record.partial_commit_id || loaded.position_ticket!=record.position_ticket)
        { error_message="Durable partial-commit read-after-write verification failed."; return(false); }

      if(!AddIndexId(record.record_id,error_message))
         return(false);
      return(true);
     }

   bool Load(const ulong record_id,SFTSDurablePartialCommitRecord &record,string &error_message) const
     {
      record.Reset(); error_message="";
      if(!m_configured || record_id==0){ error_message="Durable partial-commit load request is invalid."; return(false); }
      int handle=FileOpen(Path(record_id),ReadFlags(),';');
      if(handle==INVALID_HANDLE){ error_message="Durable partial-commit record does not exist or cannot be opened."; return(false); }
      record.schema_version=(int)FileReadNumber(handle);
      record.record_id=(ulong)FileReadNumber(handle); record.partial_commit_id=(ulong)FileReadNumber(handle);
      record.cycle_id=(ulong)FileReadNumber(handle); record.execution_record_id=(ulong)FileReadNumber(handle);
      record.execution_id=(ulong)FileReadNumber(handle); record.approved_plan_id=(ulong)FileReadNumber(handle);
      record.managed_position_id=(ulong)FileReadNumber(handle); record.lifecycle_id=(ulong)FileReadNumber(handle);
      record.position_ticket=(ulong)FileReadNumber(handle); record.opening_order_ticket=(ulong)FileReadNumber(handle);
      record.opening_deal_ticket=(ulong)FileReadNumber(handle); record.symbol=FileReadString(handle);
      record.timeframe=(ENUM_TIMEFRAMES)(int)FileReadNumber(handle);
      record.resume_stage=(ENUM_FTS_POST_EXECUTION_STAGE)(int)FileReadNumber(handle);
      record.created_time=(datetime)(long)FileReadNumber(handle); record.saved_time=(datetime)(long)FileReadNumber(handle);
      record.resume_attempts=(int)FileReadNumber(handle); record.position_committed=((int)FileReadNumber(handle)!=0);
      record.lifecycle_committed=((int)FileReadNumber(handle)!=0); record.persistence_committed=((int)FileReadNumber(handle)!=0);
      record.recovery_registered=((int)FileReadNumber(handle)!=0); record.completed=((int)FileReadNumber(handle)!=0);
      record.valid=((int)FileReadNumber(handle)!=0); record.source_contract_fingerprint=FileReadString(handle);
      record.record_fingerprint=FileReadString(handle); record.last_error=FileReadString(handle);
      FileClose(handle);
      string local_error=""; if(!record.Validate(local_error)){ error_message=local_error; return(false); }
      return(true);
     }

   bool Discover(SFTSDurablePartialCommitRecord &records[],string &error_message) const
     {
      ArrayResize(records,0);
      error_message="";
      ulong ids[];
      if(!LoadIndex(ids,error_message)) return(false);
      for(int i=0;i<ArraySize(ids);i++)
        {
         SFTSDurablePartialCommitRecord record; record.Reset();
         string load_error="";
         if(!Load(ids[i],record,load_error))
           { error_message="Durable partial-commit discovery failed for record "+(string)ids[i]+": "+load_error; return(false); }
         if(record.completed) continue;
         int count=ArraySize(records);
         if(ArrayResize(records,count+1)!=count+1)
           { error_message="Unable to allocate discovered partial-commit records."; return(false); }
         records[count]=record;
        }
      return(true);
     }

   ulong HighestRecordId(string &error_message) const
     {
      error_message="";
      ulong ids[];
      if(!LoadIndex(ids,error_message)) return(0);
      ulong highest=0;
      for(int i=0;i<ArraySize(ids);i++) if(ids[i]>highest) highest=ids[i];
      return(highest);
     }

   bool ArchiveCompletion(const SFTSDurablePartialCommitRecord &record,
                          const datetime completion_time,
                          const string completion_message,
                          string &error_message) const
     {
      error_message="";
      if(!m_configured || record.record_id==0 || completion_time<=0)
        { error_message="Durable partial-commit completion archive request is invalid."; return(false); }
      int flags=FILE_CSV|FILE_ANSI|FILE_READ|FILE_WRITE|FILE_SHARE_READ;
      if(m_config.use_common_files) flags|=FILE_COMMON;
      int handle=FileOpen(ArchivePath(),flags,';');
      if(handle==INVALID_HANDLE)
        { error_message="Cannot open durable partial-commit completion archive. Error="+(string)GetLastError(); return(false); }
      FileSeek(handle,0,SEEK_END);
      FileWrite(handle,record.schema_version,record.record_id,record.partial_commit_id,
                record.execution_record_id,record.approved_plan_id,record.managed_position_id,
                record.lifecycle_id,record.position_ticket,record.symbol,(int)record.resume_stage,
                (long)record.created_time,(long)record.saved_time,(long)completion_time,
                record.source_contract_fingerprint,record.record_fingerprint,completion_message);
      if(m_config.flush_after_write) FileFlush(handle);
      FileClose(handle);
      return(true);
     }

   bool Remove(const ulong record_id,string &error_message)
     {
      error_message="";
      if(!m_configured || record_id==0){ error_message="Durable partial-commit remove request is invalid."; return(false); }
      if(FileIsExist(Path(record_id),CommonFlag()) &&
         !FileDelete(Path(record_id),CommonFlag()))
        { error_message="Failed to delete durable partial-commit record. Error="+(string)GetLastError(); return(false); }
      return(RemoveIndexId(record_id,error_message));
     }
  };

#endif
