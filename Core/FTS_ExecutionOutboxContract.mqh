//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ExecutionOutboxContract.mqh                         |
//| Program: PGM-26 Capital-Safety & Durability Hardening, Phase 02  |
//| Purpose: Durable send-outbox around every broker write (F-002).  |
//|          An intent record is persisted BEFORE OrderSend and      |
//|          resolved AFTER retcode classification; any record left  |
//|          unresolved by a crash marks the crash window and is     |
//|          classified at startup (adopt / broker-accepted /        |
//|          unknown => reconciliation halt). Closes the duplicate   |
//|          re-entry window and gives pre-restart pendings the      |
//|          provenance they need to adopt instead of vetoing        |
//|          (F-005).                                                |
//| Storage: per-record CSV + index + completion archive, read-after-|
//|          write verification, mandatory flush, atomic temp+rename.|
//|          Terminal-local only (operator decision, PGM-26 §8).     |
//| Isolation: suppressed under the Strategy Tester unless the       |
//|          explicit test seam is set (production never sets it).   |
//+------------------------------------------------------------------+
#ifndef FTS_EXECUTION_OUTBOX_CONTRACT_MQH
#define FTS_EXECUTION_OUTBOX_CONTRACT_MQH

#include <Failure_To_Success/Core/FTS_OperationResult.mqh>

#define FTS_EXEC_OUTBOX_SCHEMA_VERSION 270402

enum ENUM_FTS_OUTBOX_KIND
  {
   FTS_OUTBOX_KIND_ENTRY           =0,
   FTS_OUTBOX_KIND_POSITION_ACTION =1,
   FTS_OUTBOX_KIND_CANCEL          =2
  };

enum ENUM_FTS_OUTBOX_RESOLUTION
  {
   FTS_OUTBOX_UNRESOLVED      =0,
   FTS_OUTBOX_BROKER_ACCEPTED =1,
   FTS_OUTBOX_BROKER_REJECTED =2,
   FTS_OUTBOX_ORDER_GONE      =3,
   FTS_OUTBOX_UNKNOWN         =4
  };

struct SFTSExecutionOutboxConfig
  {
   string            directory_name;
   string            file_prefix;
   int               maximum_resolved_history;
   bool              flush_after_write;
   bool              allow_tester_persistence;
   bool              valid;

   void Reset()
     {
      directory_name="";
      file_prefix="";
      maximum_resolved_history=512;
      flush_after_write=true;
      allow_tester_persistence=false;
      valid=false;
     }

   void SetDefaults()
     {
      Reset();
      directory_name="Failure_To_Success\\Outbox";
      file_prefix="FTS_ExecOutbox_";
      valid=true;
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(!valid || StringLen(directory_name)==0 || StringLen(file_prefix)==0)
        { error_message="Execution-outbox configuration is invalid."; return(false); }
      if(!flush_after_write)
        { error_message="Execution-outbox storage requires flush-after-write."; return(false); }
      if(maximum_resolved_history<16)
        { error_message="Execution-outbox resolved-history cap is too small."; return(false); }
      return(true);
     }
  };

struct SFTSExecutionOutboxRecord
  {
   int               schema_version;
   ulong             record_id;
   int               kind;
   ulong             approved_plan_id;
   ulong             execution_record_id;
   string            symbol;
   long              magic_number;
   int               trade_action;
   int               order_type;
   double            requested_volume;
   double            price;
   double            stop_loss;
   double            take_profit;
   datetime          created_time;
   datetime          resolved_time;
   int               resolution;
   uint              broker_retcode;
   ulong             order_ticket;
   string            request_fingerprint;
   bool              valid;

   void Reset()
     {
      schema_version=FTS_EXEC_OUTBOX_SCHEMA_VERSION;
      record_id=0;
      kind=FTS_OUTBOX_KIND_ENTRY;
      approved_plan_id=0;
      execution_record_id=0;
      symbol="";
      magic_number=0;
      trade_action=0;
      order_type=-1;
      requested_volume=0.0;
      price=0.0;
      stop_loss=0.0;
      take_profit=0.0;
      created_time=0;
      resolved_time=0;
      resolution=FTS_OUTBOX_UNRESOLVED;
      broker_retcode=0;
      order_ticket=0;
      request_fingerprint="";
      valid=false;
     }

   string BuildCanonicalText() const
     {
      return(StringFormat("OBX1|%I64u|%d|%I64u|%s|%I64d|%d|%d|%.8f|%.6f|%.6f|%.6f",
                          record_id,kind,approved_plan_id,symbol,magic_number,
                          trade_action,order_type,requested_volume,
                          price,stop_loss,take_profit));
     }

   string BuildFingerprint() const
     {
      const string canonical=BuildCanonicalText();
      ulong hash=14695981039346656037;
      const int length=StringLen(canonical);
      for(int index=0; index<length; index++)
        {
         hash^=(ulong)StringGetCharacter(canonical,index);
         hash*=1099511628211;
        }
      return(StringFormat("OBX-%016I64X",hash));
     }

   bool Unresolved() const
     {
      return(valid && resolution==FTS_OUTBOX_UNRESOLVED);
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(!valid || schema_version!=FTS_EXEC_OUTBOX_SCHEMA_VERSION)
        { error_message="Execution-outbox record schema or validity is invalid."; return(false); }
      if(record_id==0 || StringLen(symbol)==0 || magic_number<=0 || created_time<=0)
        { error_message="Execution-outbox record identity is incomplete."; return(false); }
      if(kind<FTS_OUTBOX_KIND_ENTRY || kind>FTS_OUTBOX_KIND_CANCEL)
        { error_message="Execution-outbox record kind is invalid."; return(false); }
      if(resolution<FTS_OUTBOX_UNRESOLVED || resolution>FTS_OUTBOX_UNKNOWN)
        { error_message="Execution-outbox resolution is invalid."; return(false); }
      if(StringLen(request_fingerprint)==0 ||
         request_fingerprint!=BuildFingerprint())
        { error_message="Execution-outbox request fingerprint is missing or stale."; return(false); }
      if(resolution!=FTS_OUTBOX_UNRESOLVED && resolved_time<created_time)
        { error_message="Execution-outbox resolution predates creation."; return(false); }
      return(true);
     }
  };

class CFTSExecutionOutboxStore
  {
private:
   SFTSExecutionOutboxConfig m_config;
   bool   m_configured;
   ulong  m_next_record_id;
   ulong  m_save_attempts;
   ulong  m_save_successes;
   ulong  m_save_failures;
   ulong  m_resolution_successes;
   bool   m_suppressed_by_tester;
   string m_last_error;

   string Path(const ulong id) const
     { return(m_config.directory_name+"\\"+m_config.file_prefix+(string)id+".csv"); }

   string TempPath(const ulong id) const
     { return(Path(id)+".tmp"); }

   string IndexPath() const
     { return(m_config.directory_name+"\\"+m_config.file_prefix+"Index.csv"); }

   string ArchivePath() const
     { return(m_config.directory_name+"\\"+m_config.file_prefix+"Resolved.csv"); }

   void EnsureDirectory() const
     {
      string accumulated="";
      int start=0,sep=0;
      const string directory=m_config.directory_name;
      while((sep=StringFind(directory,"\\",start))>=0 || start<StringLen(directory))
        {
         const int cut=(sep>=0 ? sep : StringLen(directory));
         accumulated=(StringLen(accumulated)==0 ?
                      StringSubstr(directory,start,cut-start) :
                      accumulated+"\\"+StringSubstr(directory,start,cut-start));
         if(StringLen(accumulated)>0)
            FolderCreate(accumulated,0);
         if(sep<0)
            break;
         start=sep+1;
        }
      ResetLastError();
     }

public:
   CFTSExecutionOutboxStore()
     {
      m_config.Reset();
      m_configured=false;
      m_next_record_id=1;
      m_save_attempts=0;
      m_save_successes=0;
      m_save_failures=0;
      m_resolution_successes=0;
      m_suppressed_by_tester=false;
      m_last_error="";
     }

   bool Configure(const SFTSExecutionOutboxConfig &configuration,string &error_message)
     {
      error_message="";
      if(!configuration.Validate(error_message))
         return(false);
      m_config=configuration;
      m_configured=true;
      m_last_error="";
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   bool TesterSuppressed() const { return(m_suppressed_by_tester); }
   string LastError() const { return(m_last_error); }

   //+------------------------------------------------------------------+
   //| Persist one pre-send intent. Returns the allocated record.       |
   //+------------------------------------------------------------------+
   bool SaveIntent(SFTSExecutionOutboxRecord &record,string &error_message)
     {
      error_message="";
      if(!m_configured)
        { error_message="Execution-outbox store is not configured."; return(false); }
      if(MQLInfoInteger(MQL_TESTER)!=0 && !m_config.allow_tester_persistence)
        { m_suppressed_by_tester=true; record.Reset(); return(true); }

      if(m_next_record_id==0)
         m_next_record_id=1;
      record.record_id=m_next_record_id;
      record.schema_version=FTS_EXEC_OUTBOX_SCHEMA_VERSION;
      record.created_time=SafeNow();
      record.resolution=FTS_OUTBOX_UNRESOLVED;
      record.resolved_time=0;
      record.valid=true;
      record.request_fingerprint=record.BuildFingerprint();

      string validation_error="";
      if(!record.Validate(validation_error))
        {
         error_message="Outbox candidate rejected: "+validation_error;
         m_last_error=error_message;
         return(false);
        }

      m_save_attempts++;
      if(!WriteAndVerify(record,error_message))
        {
         m_save_failures++;
         m_last_error=error_message;
         return(false);
        }

      m_next_record_id++;
      m_save_successes++;
      if(!AddIndexId(record.record_id,error_message))
        {
         m_save_failures++;
         m_last_error=error_message;
         return(false);
        }
      m_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark a sent intent resolved and move it to the archive.          |
   //+------------------------------------------------------------------+
   bool Resolve(const ulong record_id,
                const ENUM_FTS_OUTBOX_RESOLUTION resolution,
                const uint broker_retcode,
                const ulong order_ticket,
                string &error_message)
     {
      error_message="";
      if(!m_configured)
        { error_message="Execution-outbox store is not configured."; return(false); }
      if(MQLInfoInteger(MQL_TESTER)!=0 && !m_config.allow_tester_persistence)
        { m_suppressed_by_tester=true; return(true); }

      SFTSExecutionOutboxRecord record;
      if(!Load(record_id,record,error_message))
         return(false);

      record.resolution=resolution;
      record.broker_retcode=broker_retcode;
      record.order_ticket=order_ticket;
      record.resolved_time=SafeNow();
      record.valid=true;
      record.request_fingerprint=record.BuildFingerprint();

      string validation_error="";
      if(!record.Validate(validation_error))
        {
         error_message="Outbox resolution rejected: "+validation_error;
         m_last_error=error_message;
         return(false);
        }

      if(!AppendArchive(record,error_message))
        {
         m_last_error=error_message;
         return(false);
        }

      if(FileDelete(Path(record_id),0))
        {
         RemoveIndexId(record_id,error_message);
         m_resolution_successes++;
         return(true);
        }

      // Deletion failure leaves an already-resolved on-disk record; startup
      // classification treats archived-resolution presence as authoritative.
      error_message="Outbox record deletion failed after archive. Error="+
                    (string)GetLastError();
      m_last_error=error_message;
      return(true); // Benign: resolution IS durably recorded.
     }

   bool Load(const ulong record_id,SFTSExecutionOutboxRecord &record,string &error_message) const
     {
      record.Reset();
      error_message="";
      if(!m_configured || record_id==0)
        { error_message="Execution-outbox load request is invalid."; return(false); }
      if(!FileIsExist(Path(record_id),0))
        { error_message="No persisted outbox record exists."; return(false); }

      const int handle=FileOpen(Path(record_id),
                                FILE_CSV|FILE_ANSI|FILE_READ|FILE_SHARE_READ,';');
      if(handle==INVALID_HANDLE)
        {
         error_message="Cannot open outbox record. Error="+(string)GetLastError();
         return(false);
        }
      ReadRecord(handle,record);
      FileClose(handle);

      string validation_error="";
      if(!record.Validate(validation_error))
        {
         record.Reset();
         error_message="Persisted outbox record rejected: "+validation_error;
         return(false);
        }
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Discover every unresolved intent (the crash-window set).         |
   //+------------------------------------------------------------------+
   bool DiscoverUnresolved(SFTSExecutionOutboxRecord &records[],string &error_message) const
     {
      ArrayResize(records,0);
      error_message="";
      if(!m_configured)
        { error_message="Execution-outbox store is not configured."; return(false); }

      ulong ids[];
      if(!LoadIndex(ids,error_message))
         return(false);

      for(int i=0;i<ArraySize(ids);i++)
        {
         SFTSExecutionOutboxRecord record;
         string load_error="";
         if(!Load(ids[i],record,load_error))
           {
            error_message="Outbox discovery failed for record "+
                          (string)ids[i]+": "+load_error;
            return(false);
           }
         if(!record.Unresolved())
            continue;
         const int count=ArraySize(records);
         ArrayResize(records,count+1);
         records[count]=record;
        }
      return(true);
     }

   ulong StoredRecordCount(string &error_message) const
     {
      ulong ids[];
      if(!LoadIndex(ids,error_message))
         return(0);
      return((ulong)ArraySize(ids));
     }

private:
   datetime SafeNow() const
     {
      datetime now=TimeCurrent();
      if(now<=0)
         now=TimeTradeServer();
      if(now<=0)
         now=TimeLocal();
      return(now);
     }

   void ReadRecord(const int handle,SFTSExecutionOutboxRecord &record) const
     {
      record.Reset();
      record.schema_version=(int)FileReadNumber(handle);
      record.record_id=(ulong)FileReadNumber(handle);
      record.kind=(int)FileReadNumber(handle);
      record.approved_plan_id=(ulong)FileReadNumber(handle);
      record.execution_record_id=(ulong)FileReadNumber(handle);
      record.symbol=FileReadString(handle);
      record.magic_number=(long)FileReadNumber(handle);
      record.trade_action=(int)FileReadNumber(handle);
      record.order_type=(int)FileReadNumber(handle);
      record.requested_volume=FileReadNumber(handle);
      record.price=FileReadNumber(handle);
      record.stop_loss=FileReadNumber(handle);
      record.take_profit=FileReadNumber(handle);
      record.created_time=(datetime)(long)FileReadNumber(handle);
      record.resolved_time=(datetime)(long)FileReadNumber(handle);
      record.resolution=(ENUM_FTS_OUTBOX_RESOLUTION)(int)FileReadNumber(handle);
      record.broker_retcode=(uint)FileReadNumber(handle);
      record.order_ticket=(ulong)FileReadNumber(handle);
      record.request_fingerprint=FileReadString(handle);
      record.valid=((int)FileReadNumber(handle)!=0);
     }

   bool WriteAndVerify(const SFTSExecutionOutboxRecord &record,string &error_message)
     {
      EnsureDirectory();

      const int handle=FileOpen(TempPath(record.record_id),
                                FILE_CSV|FILE_ANSI|FILE_WRITE|FILE_SHARE_READ,';');
      if(handle==INVALID_HANDLE)
        {
         error_message="Cannot open outbox temp file. Error="+(string)GetLastError();
         return(false);
        }
      FileWrite(handle,
                record.schema_version,record.record_id,(int)record.kind,
                record.approved_plan_id,record.execution_record_id,record.symbol,
                record.magic_number,record.trade_action,record.order_type,
                record.requested_volume,record.price,record.stop_loss,
                record.take_profit,(long)record.created_time,
                (long)record.resolved_time,(int)record.resolution,
                record.broker_retcode,record.order_ticket,
                record.request_fingerprint,(int)record.valid);
      if(m_config.flush_after_write)
         FileFlush(handle);
      FileClose(handle);

      if(!FileMove(TempPath(record.record_id),0,Path(record.record_id),FILE_REWRITE))
        {
         FileDelete(TempPath(record.record_id),0);
         error_message="Outbox atomic rename failed. Error="+(string)GetLastError();
         return(false);
        }

      SFTSExecutionOutboxRecord verified;
      string load_error="";
      if(!Load(record.record_id,verified,load_error) ||
         verified.request_fingerprint!=record.request_fingerprint ||
         verified.record_id!=record.record_id)
        {
         error_message="Outbox read-after-write verification failed: "+load_error;
         return(false);
        }
      return(true);
     }

   bool AppendArchive(const SFTSExecutionOutboxRecord &record,string &error_message)
     {
      EnsureDirectory();
      const int handle=FileOpen(ArchivePath(),
                                FILE_CSV|FILE_ANSI|FILE_READ|FILE_WRITE|FILE_SHARE_READ,';');
      if(handle==INVALID_HANDLE)
        {
         error_message="Cannot open outbox archive. Error="+(string)GetLastError();
         return(false);
        }
      FileSeek(handle,0,SEEK_END);
      FileWrite(handle,record.record_id,(int)record.kind,record.approved_plan_id,
                record.symbol,record.magic_number,record.request_fingerprint,
                (long)record.created_time,(long)record.resolved_time,
                (int)record.resolution,record.broker_retcode,record.order_ticket);
      if(m_config.flush_after_write)
         FileFlush(handle);
      FileClose(handle);
      return(true);
     }

   bool LoadIndex(ulong &ids[],string &error_message) const
     {
      ArrayResize(ids,0);
      error_message="";
      if(!FileIsExist(IndexPath(),0))
         return(true);
      const int handle=FileOpen(IndexPath(),FILE_CSV|FILE_ANSI|FILE_READ|FILE_SHARE_READ,';');
      if(handle==INVALID_HANDLE)
        {
         error_message="Cannot open outbox index. Error="+(string)GetLastError();
         return(false);
        }
      while(!FileIsEnding(handle))
        {
         const ulong id=(ulong)FileReadNumber(handle);
         if(id==0)
            continue;
         bool duplicate=false;
         for(int i=0;i<ArraySize(ids);i++)
            if(ids[i]==id){ duplicate=true; break; }
         if(duplicate)
            continue;
         const int count=ArraySize(ids);
         ArrayResize(ids,count+1);
         ids[count]=id;
        }
      FileClose(handle);
      return(true);
     }

   bool SaveIndex(const ulong &ids[],string &error_message)
     {
      EnsureDirectory();
      const int handle=FileOpen(IndexPath(),
                                FILE_CSV|FILE_ANSI|FILE_WRITE|FILE_SHARE_READ,';');
      if(handle==INVALID_HANDLE)
        {
         error_message="Cannot write outbox index. Error="+(string)GetLastError();
         return(false);
        }
      FileSeek(handle,0,SEEK_SET);
      for(int i=0;i<ArraySize(ids);i++)
         if(ids[i]>0)
            FileWrite(handle,ids[i]);
      if(m_config.flush_after_write)
         FileFlush(handle);
      FileClose(handle);
      return(true);
     }

   bool AddIndexId(const ulong id,string &error_message)
     {
      ulong ids[];
      if(!LoadIndex(ids,error_message))
         return(false);
      for(int i=0;i<ArraySize(ids);i++)
         if(ids[i]==id)
            return(true);
      const int count=ArraySize(ids);
      ArrayResize(ids,count+1);
      ids[count]=id;
      return(SaveIndex(ids,error_message));
     }

   bool RemoveIndexId(const ulong id,string &error_message)
     {
      ulong ids[];
      if(!LoadIndex(ids,error_message))
         return(false);
      int write_index=0;
      for(int i=0;i<ArraySize(ids);i++)
        {
         if(ids[i]==id)
            continue;
         ids[write_index++]=ids[i];
        }
      ArrayResize(ids,write_index);
      return(SaveIndex(ids,error_message));
     }
  };

#endif // FTS_EXECUTION_OUTBOX_CONTRACT_MQH
