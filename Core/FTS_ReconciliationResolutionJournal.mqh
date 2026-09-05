//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ReconciliationResolutionJournal.mqh                 |
//| Program: PGM-26 Phase 03 remainder (finding F-004)               |
//| Purpose: Append-only sidecar journal that records operator-      |
//|          approved resolutions of archived reconciliation flags.  |
//|          Archived lifecycle records stay immutable: a resolution |
//|          is an appended counter-entry, and consumers (Lifecycle  |
//|          CurrentReconciliationRequired) suppress flags that have |
//|          a matching RESOLVED entry. INOUT-classified events are  |
//|          never resolvable (they indicate an unsupported account  |
//|          mode; blocked upstream by the margin-mode gate).        |
//+------------------------------------------------------------------+
#ifndef FTS_RECONCILIATION_RESOLUTION_JOURNAL_MQH
#define FTS_RECONCILIATION_RESOLUTION_JOURNAL_MQH

#define FTS_RECON_RESOLUTION_SCHEMA_VERSION 270403

enum ENUM_FTS_RECON_SOURCE_KIND
  {
   FTS_RECON_SOURCE_ARCHIVE_TRANSACTION =0,
   FTS_RECON_SOURCE_LIFECYCLE_STATE     =1
  };

struct SFTSReconciliationResolution
  {
   int               schema_version;
   ulong             sequence;
   int               source_kind;
   string            source_key;         // archive fingerprint or lifecycle id text
   long              resolved_login;
   datetime          resolution_time;
   string            evidence;
   string            resolved_by;        // operator token echo
   bool              valid;

   void Reset()
     {
      schema_version=FTS_RECON_RESOLUTION_SCHEMA_VERSION;
      sequence=0;
      source_kind=FTS_RECON_SOURCE_ARCHIVE_TRANSACTION;
      source_key="";
      resolved_login=0;
      resolution_time=0;
      evidence="";
      resolved_by="";
      valid=false;
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(!valid || schema_version!=FTS_RECON_RESOLUTION_SCHEMA_VERSION)
        { error_message="Resolution record schema/validity invalid."; return(false); }
      if(sequence==0 || StringLen(source_key)==0 ||
         resolved_login<=0 || resolution_time<=0)
        { error_message="Resolution identity incomplete."; return(false); }
      if(StringLen(evidence)<8 || StringLen(resolved_by)==0)
        { error_message="Resolution requires non-trivial evidence and an operator token."; return(false); }
      return(true);
     }
  };

class CFTSReconciliationResolutionJournal
  {
private:
   string            m_directory_name;
   string            m_file_name;
   long              m_expected_login;
   bool              m_configured;
   bool              m_cache_loaded;
   string            m_keys[];
   int               m_kinds[];
   int               m_count;
   ulong             m_next_sequence;
   string            m_last_error;

   string Path() const { return(m_directory_name+"\\"+m_file_name); }

   bool IsResolvableKind(const ENUM_FTS_RECON_SOURCE_KIND kind,
                         const string source_key,
                         string &error_message) const
     {
      error_message="";
      if(kind!=FTS_RECON_SOURCE_ARCHIVE_TRANSACTION &&
         kind!=FTS_RECON_SOURCE_LIFECYCLE_STATE)
        { error_message="Unknown reconciliation source kind."; return(false); }
      // INOUT-classified archive entries carry this marker prefix by
      // convention from the Lifecycle synchronizer; they are structurally
      // unresolvable because the account mode gate makes them impossible
      // on supported accounts.
      if(StringFind(source_key,"INOUT:")==0)
        { error_message="DEAL_ENTRY_INOUT anomalies are not resolvable."; return(false); }
      return(true);
     }

public:
   CFTSReconciliationResolutionJournal()
     {
      m_directory_name="";
      m_file_name="";
      m_expected_login=0;
      m_configured=false;
      m_cache_loaded=false;
      m_count=0;
      m_next_sequence=1;
      m_last_error="";
     }

   bool Configure(const string directory_name,
                  const string file_name,
                  const long   expected_login,
                  string       &error_message)
     {
      error_message="";
      if(StringLen(directory_name)==0 || StringLen(file_name)==0 ||
         expected_login<=0)
        { error_message="Resolution journal configuration incomplete."; return(false); }
      m_directory_name=directory_name;
      m_file_name=file_name;
      m_expected_login=expected_login;
      m_configured=true;
      return(true);
     }

   bool IsConfigured() const { return(m_configured); }
   int  ResolvedCount() const { return(m_count); }
   ulong NextSequence() const { return(m_next_sequence); }

   //+------------------------------------------------------------------+
   //| Load (or reload) the whole journal into the suppression cache.   |
   //+------------------------------------------------------------------+
   bool Load(string &error_message)
     {
      error_message="";
      if(!m_configured)
        { error_message="Resolution journal is not configured."; return(false); }

      ArrayResize(m_keys,0);
      ArrayResize(m_kinds,0);
      m_count=0;

      if(FileIsExist(Path(),0))
        {
         const int handle=FileOpen(Path(),
                                   FILE_CSV|FILE_ANSI|FILE_READ|FILE_SHARE_READ,';');
         if(handle==INVALID_HANDLE)
           {
            error_message="Cannot open resolution journal. Error="+
                          (string)GetLastError();
            return(false);
           }
         while(!FileIsEnding(handle))
           {
            const ulong schema=(ulong)FileReadNumber(handle);
            const ulong seq=(ulong)FileReadNumber(handle);
            const int kind=(int)FileReadNumber(handle);
            const long login=(long)FileReadNumber(handle);
            const long resolution_time=(long)FileReadNumber(handle);
            const string key=FileReadString(handle);
            const string evidence=FileReadString(handle);
            const string token=FileReadString(handle);
            if(schema!=(ulong)FTS_RECON_RESOLUTION_SCHEMA_VERSION)
              {
               ArrayResize(m_keys,0);
               ArrayResize(m_kinds,0);
               m_count=0;
               m_cache_loaded=true;
               FileClose(handle);
               error_message="Resolution journal schema mismatch; whole journal rejected (fail-closed).";
               return(false);
              }
            if(seq==0 || StringLen(key)==0 || resolution_time<=0)
               continue;
            if(login!=m_expected_login)
               continue; // Foreign-account entries never suppress.
            const int count=m_count;
            ArrayResize(m_keys,count+1);
            ArrayResize(m_kinds,count+1);
            m_keys[count]=key;
            m_kinds[count]=kind;
            m_count=count+1;
            if(seq>=m_next_sequence)
               m_next_sequence=seq+1;
           }
          FileClose(handle);
        }
      else
         FolderCreate(m_directory_name,0);

      m_cache_loaded=true;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| True when the given flag has a recorded RESOLVED entry.          |
   //+------------------------------------------------------------------+
   bool IsResolved(const ENUM_FTS_RECON_SOURCE_KIND kind,
                   const string source_key) const
     {
      for(int i=0;i<m_count;i++)
         if(m_kinds[i]==(int)kind && m_keys[i]==source_key)
            return(true);
      return(false);
     }

   //+------------------------------------------------------------------+
   //| Append one operator-approved resolution. Requires evidence and   |
   //| the configured operator token. INOUT keys are refused outright.  |
   //+------------------------------------------------------------------+
   bool Resolve(const ENUM_FTS_RECON_SOURCE_KIND kind,
                const string source_key,
                const string operator_token,
                const string evidence,
                string &error_message)
     {
      error_message="";
      if(!m_configured)
        { error_message="Resolution journal is not configured."; return(false); }
      if(!m_cache_loaded && !Load(error_message))
         return(false);

      if(!IsResolvableKind(kind,source_key,error_message))
         return(false);

      if(operator_token!="FTS_OPERATOR_RESOLVE")
        {
         error_message="Resolution requires the explicit operator token.";
         return(false);
        }

      SFTSReconciliationResolution entry;
      entry.Reset();
      entry.sequence=m_next_sequence;
      entry.source_kind=(int)kind;
      entry.source_key=source_key;
      entry.resolved_login=m_expected_login;
      entry.resolution_time=TimeCurrent()>0 ? TimeCurrent() : TimeLocal();
      entry.evidence=evidence;
      entry.resolved_by=operator_token;
      entry.valid=true;

      string validation_error="";
      if(!entry.Validate(validation_error))
        { error_message=validation_error; return(false); }

      FolderCreate(m_directory_name,0);

      const int handle=FileOpen(Path(),
                                FILE_CSV|FILE_ANSI|FILE_READ|FILE_WRITE|FILE_SHARE_READ,';');
      if(handle==INVALID_HANDLE)
        {
         error_message="Cannot open resolution journal for append. Error="+
                       (string)GetLastError();
         return(false);
        }
      FileSeek(handle,0,SEEK_END);
      FileWrite(handle,
                entry.schema_version,
                entry.sequence,
                entry.source_kind,
                entry.resolved_login,
                (long)entry.resolution_time,
                entry.source_key,
                entry.evidence,
                entry.resolved_by);
      FileFlush(handle);
      FileClose(handle);

      const int count=m_count;
      ArrayResize(m_keys,count+1);
      ArrayResize(m_kinds,count+1);
      m_keys[count]=source_key;
      m_kinds[count]=(int)kind;
      m_count=count+1;
      m_next_sequence++;

      PrintFormat(
         "[Failure_To_Success] RECON-RESOLUTION | key=%s | evidence=%s",
         source_key,evidence);
      return(true);
     }
  };

#endif // FTS_RECONCILIATION_RESOLUTION_JOURNAL_MQH
