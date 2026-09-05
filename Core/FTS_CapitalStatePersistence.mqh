//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_CapitalStatePersistence.mqh                         |
//| Program: PGM-26 Capital-Safety & Durability Hardening, Phase 01  |
//| Purpose: Durable capital-state store (F-001). Persists the       |
//|          Risk account provider's daily baselines and all-time    |
//|          peaks so drawdown and daily-loss limits survive EA or   |
//|          terminal restarts. Restores are performed by the        |
//|          Integration engine via the existing engine wrapper      |
//|          APIs (SetDailyAccountBaselines/SetAccountPeakState);    |
//|          this unit owns only capture, durable storage, identity  |
//|          validation, cadence gating and statistics.              |
//| Schema:  FTS_CAPITAL_STATE_V1                                    |
//| Storage: single record file, temp-write + atomic rename,         |
//|          read-after-write verification, mandatory flush.         |
//| Isolation: fully suppressed under the Strategy Tester            |
//|          (per-run synthetic accounts must not inherit state).    |
//+------------------------------------------------------------------+
#ifndef FTS_CAPITAL_STATE_PERSISTENCE_MQH
#define FTS_CAPITAL_STATE_PERSISTENCE_MQH

#define FTS_CAPITAL_STATE_SCHEMA_VERSION 270401

//+------------------------------------------------------------------+
//| Configuration. Terminal-local by operator decision (PGM-26 §8): |
//| never FILE_COMMON for v1.0. Flush-after-write is mandatory.      |
//+------------------------------------------------------------------+
struct SFTSCapitalStateConfig
  {
   string            directory_name;
   string            file_name;
   int               sampling_cadence_seconds;
   bool              flush_after_write;
   // TEST-ONLY seam (PGM-26 Phase 01): when true, the Strategy Tester
   // suppression is bypassed so scenario tests can exercise durable storage
   // across separate tester processes. Production configuration never sets
   // this (SetDefaults leaves it false).
   bool              allow_tester_persistence;
   // False (default) = terminal-local per operator decision. Scenario tests
   // set true to prove cross-process durability via the shared folder.
   bool              use_common_files;
   bool              valid;                                            

   void Reset()
     {
      directory_name="";
      file_name="";
      sampling_cadence_seconds=300;
      flush_after_write=true;
      allow_tester_persistence=false;
      use_common_files=false;
      valid=false;
     }

   void SetDefaults()
     {
      Reset();
      directory_name="Failure_To_Success\\Capital";
      file_name="FTS_CapitalState.csv";
      sampling_cadence_seconds=300;   // Operator decision, PGM-26 §8.
      flush_after_write=true;
      valid=true;
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(!valid)
        {
         error_message="Capital-state configuration was not initialized.";
         return(false);
        }
      if(StringLen(directory_name)==0 || StringLen(file_name)==0)
        {
         error_message="Capital-state storage path is incomplete.";
         return(false);
        }
      if(sampling_cadence_seconds<30)
        {
         error_message="Capital-state sampling cadence must be at least 30 seconds.";
         return(false);
        }
      if(!flush_after_write)
        {
         error_message="Capital-state storage requires flush-after-write.";
         return(false);
        }
      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Persisted capital-state record.                                  |
//+------------------------------------------------------------------+
struct SFTSCapitalStateRecord
  {
   int               schema_version;
   long              account_login;
   string            account_currency;
   datetime          trading_day_start;
   double            daily_start_balance;
   double            daily_start_equity;
   double            peak_balance;
   double            peak_equity;
   datetime          updated_time;
   ulong             writer_revision;
   string            record_fingerprint;
   bool              valid;

   void Reset()
     {
      schema_version=FTS_CAPITAL_STATE_SCHEMA_VERSION;
      account_login=0;
      account_currency="";
      trading_day_start=0;
      daily_start_balance=0.0;
      daily_start_equity=0.0;
      peak_balance=0.0;
      peak_equity=0.0;
      updated_time=0;
      writer_revision=0;
      record_fingerprint="";
      valid=false;
     }

   string BuildCanonicalText() const
     {
      return(StringFormat("CAP1|%I64d|%s|%I64d|%.4f|%.4f|%.4f|%.4f|%I64u",
                          account_login,account_currency,
                          (long)trading_day_start,
                          daily_start_balance,daily_start_equity,
                          peak_balance,peak_equity,
                          writer_revision));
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
      return(StringFormat("CAP-%016I64X",hash));
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(!valid || schema_version!=FTS_CAPITAL_STATE_SCHEMA_VERSION)
        {
         error_message="Capital-state record schema or validity is invalid.";
         return(false);
        }
      if(account_login<=0 ||
         StringLen(account_currency)==0 ||
         trading_day_start<=0)
        {
         error_message="Capital-state record identity is incomplete.";
         return(false);
        }
      if(daily_start_balance<=0.0 || daily_start_equity<=0.0 ||
         peak_balance<=0.0 || peak_equity<=0.0 ||
         !MathIsValidNumber(daily_start_balance) ||
         !MathIsValidNumber(daily_start_equity) ||
         !MathIsValidNumber(peak_balance) ||
         !MathIsValidNumber(peak_equity))
        {
         error_message="Capital-state record monetary fields are invalid.";
         return(false);
        }
      if(peak_balance<daily_start_balance-0.000001 ||
         peak_equity<daily_start_equity-0.000001)
        {
         error_message="Capital-state peaks may never sit below daily baselines.";
         return(false);
        }
      if(updated_time<=0 || writer_revision==0)
        {
         error_message="Capital-state record timestamps are incomplete.";
         return(false);
        }
      if(StringLen(record_fingerprint)==0 ||
         record_fingerprint!=BuildFingerprint())
        {
         error_message="Capital-state record fingerprint is missing or stale.";
         return(false);
        }
      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Durable capital-state store.                                     |
//+------------------------------------------------------------------+
class CFTSCapitalStatePersistence
  {
private:
   SFTSCapitalStateConfig m_config;
   bool                m_configured;
   SFTSCapitalStateRecord m_last_persisted;
   datetime            m_last_attempt_time;
   ulong               m_writer_revision;
   ulong               m_save_attempts;
   ulong               m_save_successes;
   ulong               m_save_failures;
   ulong               m_load_attempts;
   ulong               m_load_rejections;
   bool                m_suppressed_by_tester;
   string              m_last_error;

   int CommonFlag() const { return(m_config.use_common_files ? FILE_COMMON : 0); }

   string FinalPath() const
     {
      return(m_config.directory_name+"\\"+m_config.file_name);
     }

   string TempPath() const
     {
      return(m_config.directory_name+"\\"+m_config.file_name+".tmp");
     }

    bool WriteRecord(const SFTSCapitalStateRecord &record,
                    const string path,
                    string &error_message) const
     {
      error_message="";
      // Idempotent; creates each path level (nested dirs are not guaranteed
      // to be created in one call on a fresh sandbox).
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
            FolderCreate(accumulated,CommonFlag());
         if(sep<0)
            break;
         start=sep+1;
        }
      ResetLastError();

      const int handle=FileOpen(path,
                                FILE_CSV|FILE_ANSI|FILE_WRITE|FILE_SHARE_READ,
                                ';');
      if(handle==INVALID_HANDLE)
        {
         error_message="Cannot open capital-state file for write. Error="+
                       (string)GetLastError();
         return(false);
        }

      FileWrite(handle,
                record.schema_version,
                record.account_login,
                record.account_currency,
                (long)record.trading_day_start,
                record.daily_start_balance,
                record.daily_start_equity,
                record.peak_balance,
                record.peak_equity,
                (long)record.updated_time,
                record.writer_revision,
                record.record_fingerprint);

      if(m_config.flush_after_write)
         FileFlush(handle);

      FileClose(handle);
      return(true);
     }

public:
   CFTSCapitalStatePersistence()
     {
      m_config.Reset();
      m_configured=false;
      m_last_persisted.Reset();
      m_last_attempt_time=0;
      m_writer_revision=1;
      m_save_attempts=0;
      m_save_successes=0;
      m_save_failures=0;
      m_load_attempts=0;
      m_load_rejections=0;
      m_suppressed_by_tester=false;
      m_last_error="";
     }

   bool Configure(const SFTSCapitalStateConfig &configuration,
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

   bool IsConfigured() const { return(m_configured); }

   bool TesterSuppressed() const { return(m_suppressed_by_tester); }

   string LastError() const { return(m_last_error); }

   //+------------------------------------------------------------------+
   //| Cadence gate: true when a fresh sample should be persisted.      |
   //+------------------------------------------------------------------+
   bool SampleDue(const datetime now) const
     {
      if(!m_configured)
         return(false);
      if(now<=0)
         return(false);
      if(m_last_persisted.valid && m_last_attempt_time>0 &&
         now-m_last_attempt_time<m_config.sampling_cadence_seconds)
         return(false);
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Persist the supplied state when due (or forced). Values must be  |
   //| caller-clamped so peaks never regress below current equity.      |
   //+------------------------------------------------------------------+
   bool CaptureAndPersist(const long    account_login,
                          const string  account_currency,
                          const datetime trading_day_start,
                          const double  daily_start_balance,
                          const double  daily_start_equity,
                          const double  peak_balance,
                          const double  peak_equity,
                          const bool    force,
                          string        &error_message)
     {
      error_message="";
      if(!m_configured)
        {
         error_message="Capital-state persistence is not configured.";
         return(false);
        }

      if(MQLInfoInteger(MQL_TESTER)!=0 &&
         !m_config.allow_tester_persistence)
        {
         m_suppressed_by_tester=true;
         return(true);
        }

      if(!force && !SampleDue(FTSSafeNow()))
         return(true);

      SFTSCapitalStateRecord candidate;
      candidate.Reset();
      candidate.account_login=account_login;
      candidate.account_currency=account_currency;
      candidate.trading_day_start=trading_day_start;
      candidate.daily_start_balance=daily_start_balance;
      candidate.daily_start_equity=daily_start_equity;
      candidate.peak_balance=peak_balance;
      candidate.peak_equity=peak_equity;
      candidate.updated_time=FTSSafeNow();

      if(m_last_persisted.valid &&
         m_last_persisted.trading_day_start==candidate.trading_day_start &&
         MathAbs(m_last_persisted.daily_start_balance-candidate.daily_start_balance)<0.000001 &&
         MathAbs(m_last_persisted.daily_start_equity-candidate.daily_start_equity)<0.000001 &&
         MathAbs(m_last_persisted.peak_balance-candidate.peak_balance)<0.000001 &&
         MathAbs(m_last_persisted.peak_equity-candidate.peak_equity)<0.000001 &&
         !force)
         return(true); // Nothing material changed since last persist.

      if(m_writer_revision==0)
         m_writer_revision=1;
      candidate.writer_revision=m_writer_revision;
      candidate.valid=true;
      candidate.record_fingerprint=candidate.BuildFingerprint();

      string validation_error="";
      if(!candidate.Validate(validation_error))
        {
         error_message="Capital-state candidate rejected: "+validation_error;
         m_last_error=error_message;
         return(false);
        }

      m_save_attempts++;
      m_last_attempt_time=candidate.updated_time;

      bool durable_written=false;
      string write_error="";
      if(m_config.use_common_files)
        {
         // Test-seam namespace: MT5 move/copy APIs cannot target FILE_COMMON
         // (their destination parameter is always terminal-local), so the
         // atomic-rename optimization is skipped here. Production config
         // never enables this branch.
         durable_written=WriteRecord(candidate,FinalPath(),write_error);
        }
      else
        {
         if(WriteRecord(candidate,TempPath(),write_error))
           {
            durable_written=
               FileMove(TempPath(),0,FinalPath(),FILE_REWRITE);
            if(!durable_written)
              {
               FileDelete(TempPath(),0);
               write_error="atomic rename failed. Error="+
                           (string)GetLastError();
              }
           }
        }
      if(!durable_written)
        {
         m_save_failures++;
         error_message="Capital-state durable write failed: "+write_error;
         m_last_error=error_message;
         return(false);
        }

      SFTSCapitalStateRecord verified;
      verified.Reset();
      string load_error="";
      if(!Load(verified,load_error) ||
         verified.record_fingerprint!=candidate.record_fingerprint ||
         verified.account_login!=candidate.account_login ||
         MathAbs(verified.peak_equity-candidate.peak_equity)>0.000001)
        {
         m_save_failures++;
         error_message="Capital-state read-after-write verification failed: "+
                       load_error;
         m_last_error=error_message;
         return(false);
        }

      m_writer_revision++;
      m_last_persisted=candidate;
      m_save_successes++;
      m_last_error="";
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Load the persisted record. Fails closed on absence is NOT an     |
   //| error for first-run: check FoundPersistedState().                |
   //+------------------------------------------------------------------+
   bool Load(SFTSCapitalStateRecord &record,string &error_message)
     {
      record.Reset();
      error_message="";
      if(!m_configured)
        {
         error_message="Capital-state persistence is not configured.";
         return(false);
        }

      m_load_attempts++;

      if(MQLInfoInteger(MQL_TESTER)!=0 &&
         !m_config.allow_tester_persistence)
        {
         m_suppressed_by_tester=true;
         error_message="Capital-state persistence is suppressed in the Strategy Tester.";
         return(false);
        }

      if(!FileIsExist(FinalPath(),CommonFlag()))
        {
         error_message="No persisted capital state exists.";
         return(false);
        }

      const int handle=FileOpen(FinalPath(),
                                FILE_CSV|FILE_ANSI|FILE_READ|FILE_SHARE_READ,
                                ';');
      if(handle==INVALID_HANDLE)
        {
         error_message="Cannot open capital-state file for read. Error="+
                       (string)GetLastError();
         m_load_rejections++;
         return(false);
        }

      record.Reset();
      record.schema_version=(int)FileReadNumber(handle);
      record.account_login=(long)FileReadNumber(handle);
      record.account_currency=FileReadString(handle);
      record.trading_day_start=(datetime)(long)FileReadNumber(handle);
      record.daily_start_balance=FileReadNumber(handle);
      record.daily_start_equity=FileReadNumber(handle);
      record.peak_balance=FileReadNumber(handle);
      record.peak_equity=FileReadNumber(handle);
      record.updated_time=(datetime)(long)FileReadNumber(handle);
      record.writer_revision=(ulong)FileReadNumber(handle);
      record.record_fingerprint=FileReadString(handle);
      record.valid=true;

      FileClose(handle);

      string validation_error="";
      if(!record.Validate(validation_error))
        {
         record.Reset();
         error_message="Persisted capital state rejected: "+validation_error;
         m_load_rejections++;
         m_last_error=error_message;
         return(false);
        }

      return(true);
     }

   bool FoundPersistedState() const
     {
      return(m_load_attempts>0 && m_load_rejections==0 && m_last_persisted.valid);
     }

private:
   datetime FTSSafeNow() const
     {
      datetime now=TimeCurrent();
      if(now<=0)
         now=TimeTradeServer();
      if(now<=0)
         now=TimeLocal();
      return(now);
     }
  };

#endif // FTS_CAPITAL_STATE_PERSISTENCE_MQH
