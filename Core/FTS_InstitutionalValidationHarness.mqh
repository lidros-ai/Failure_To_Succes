#ifndef __FTS_INSTITUTIONAL_VALIDATION_HARNESS_MQH__
#define __FTS_INSTITUTIONAL_VALIDATION_HARNESS_MQH__

enum ENUM_FTS_VALIDATION_CHECK
  {
   FTS_VALIDATION_CHECK_CONFIGURE=0,
   FTS_VALIDATION_CHECK_INITIALIZE=1,
   FTS_VALIDATION_CHECK_START=2,
   FTS_VALIDATION_CHECK_HEALTH=3,
   FTS_VALIDATION_CHECK_TICK=4,
   FTS_VALIDATION_CHECK_TIMER=5,
   FTS_VALIDATION_CHECK_TRANSACTION=6,
   FTS_VALIDATION_CHECK_RISK=7,
   FTS_VALIDATION_CHECK_EXECUTION=8,
   FTS_VALIDATION_CHECK_POSITION=9,
   FTS_VALIDATION_CHECK_RECOVERY=10,
   FTS_VALIDATION_CHECK_PERSISTENCE=11,
   FTS_VALIDATION_CHECK_FVG_PROVENANCE=12,
   FTS_VALIDATION_CHECK_COUNT=13
  };

struct SFTSValidationHarnessConfig
  {
   bool enabled;
   bool write_csv_report;
   bool use_common_files;
   bool enable_fault_injection;
   int inject_tick_failure_after;
   int inject_timer_failure_after;
   int inject_transaction_failure_after;
   string report_file;
   string persistence_probe_file;
   bool valid;

   void Reset()
     {
      enabled=false;
      write_csv_report=true;
      use_common_files=false;
      enable_fault_injection=false;
      inject_tick_failure_after=0;
      inject_timer_failure_after=0;
      inject_transaction_failure_after=0;
      report_file="FTS_Runtime_Validation.csv";
      persistence_probe_file="FTS_Persistence_Probe.csv";
      valid=false;
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(!enabled)
         return(true);
      if(StringLen(report_file)==0 || StringLen(persistence_probe_file)==0)
        {
         error_message="Validation report or persistence probe path is empty.";
         return(false);
        }
      if(inject_tick_failure_after<0 || inject_timer_failure_after<0 ||
         inject_transaction_failure_after<0)
        {
         error_message="Fault-injection counters cannot be negative.";
         return(false);
        }
      return(true);
     }
  };

struct SFTSValidationCheckState
  {
   ulong observations;
   ulong passes;
   ulong failures;
   datetime last_time;
   string last_message;

   void Reset()
     {
      observations=0;
      passes=0;
      failures=0;
      last_time=0;
      last_message="";
     }
  };

class CFTSInstitutionalValidationHarness
  {
private:
   SFTSValidationHarnessConfig m_config;
   SFTSValidationCheckState m_checks[FTS_VALIDATION_CHECK_COUNT];
   bool m_configured;
   bool m_started;
   ulong m_tick_count;
   ulong m_timer_count;
   ulong m_transaction_count;
   string m_last_error;

   int FileFlags(const bool read_mode=false) const
     {
      int flags=FILE_CSV|FILE_ANSI;
      flags|=(read_mode ? FILE_READ : (FILE_READ|FILE_WRITE));
      if(m_config.use_common_files)
         flags|=FILE_COMMON;
      return(flags);
     }

   void Append(const ENUM_FTS_VALIDATION_CHECK check,const bool passed,const string message)
     {
      if(check<0 || check>=FTS_VALIDATION_CHECK_COUNT)
         return;
      m_checks[(int)check].observations++;
      if(passed) m_checks[(int)check].passes++;
      else       m_checks[(int)check].failures++;
      m_checks[(int)check].last_time=TimeCurrent();
      m_checks[(int)check].last_message=message;

      if(!m_config.write_csv_report)
         return;

      ResetLastError();
      int handle=FileOpen(m_config.report_file,FileFlags(false),';');
      if(handle==INVALID_HANDLE)
        {
         m_last_error="Validation report open failed. Error="+IntegerToString(GetLastError());
         return;
        }
      FileSeek(handle,0,SEEK_END);
      FileWrite(handle,
                TimeToString(TimeCurrent(),TIME_DATE|TIME_SECONDS),
                (int)check,
                passed ? "PASS" : "FAIL",
                message,
                (long)m_checks[(int)check].observations,
                (long)m_checks[(int)check].passes,
                (long)m_checks[(int)check].failures);
      FileFlush(handle);
      FileClose(handle);
     }

public:
   CFTSInstitutionalValidationHarness()
     {
      m_config.Reset();
      m_configured=false;
      m_started=false;
      m_tick_count=0;
      m_timer_count=0;
      m_transaction_count=0;
      m_last_error="";
      for(int i=0;i<FTS_VALIDATION_CHECK_COUNT;i++) m_checks[i].Reset();
     }

   bool Configure(const SFTSValidationHarnessConfig &configuration,string &error_message)
     {
      error_message="";
      string validation_error="";
      if(!configuration.Validate(validation_error))
        {
         error_message=validation_error;
         return(false);
        }
      m_config=configuration;
      m_configured=true;
      return(true);
     }

   bool Start(string &error_message)
     {
      error_message="";
      if(!m_configured)
        {
         error_message="Validation harness is not configured.";
         return(false);
        }
      if(!m_config.enabled)
         return(true);
      m_started=true;
      return RunPersistenceProbe(error_message);
     }

   bool RunPersistenceProbe(string &error_message)
     {
      error_message="";
      if(!m_config.enabled)
         return(true);
      const string token="FTS_VALIDATION_"+IntegerToString((int)TimeLocal())+"_"+
                         IntegerToString((int)GetTickCount());
      ResetLastError();
      int handle=FileOpen(m_config.persistence_probe_file,FileFlags(false),';');
      if(handle==INVALID_HANDLE)
        {
         error_message="Persistence probe write open failed. Error="+IntegerToString(GetLastError());
         Append(FTS_VALIDATION_CHECK_PERSISTENCE,false,error_message);
         return(false);
        }
      FileSeek(handle,0,SEEK_END);
      FileWrite(handle,token);
      FileFlush(handle);
      FileClose(handle);

      handle=FileOpen(m_config.persistence_probe_file,FileFlags(true),';');
      if(handle==INVALID_HANDLE)
        {
         error_message="Persistence probe read open failed. Error="+IntegerToString(GetLastError());
         Append(FTS_VALIDATION_CHECK_PERSISTENCE,false,error_message);
         return(false);
        }
      bool found=false;
      while(!FileIsEnding(handle))
        {
         string value=FileReadString(handle);
         if(value==token) { found=true; break; }
        }
      FileClose(handle);
      if(!found)
        {
         error_message="Persistence probe read-after-write verification failed.";
         Append(FTS_VALIDATION_CHECK_PERSISTENCE,false,error_message);
         return(false);
        }
      Append(FTS_VALIDATION_CHECK_PERSISTENCE,true,"Persistence read-after-write probe passed.");
      return(true);
     }

   void RecordLifecycle(const ENUM_FTS_VALIDATION_CHECK check,const bool passed,const string message)
     {
      if(!m_config.enabled) return;
      Append(check,passed,message);
     }

   void ObserveHealth(const SFTSSystemIntegrationHealth &health)
     {
      if(!m_config.enabled || !m_started) return;
      const bool passed=health.valid && health.configured && health.initialized &&
                        health.running && health.operational &&
                        health.unhealthy_engine_count==0;
      Append(FTS_VALIDATION_CHECK_HEALTH,passed,
             passed ? "Integration health operational." :
                      "Integration health not operational: "+health.message+" | "+health.last_error);
     }

   void ObserveFVGProvenance(
      const SFTSFVGProvenanceValidationSnapshot &snapshot)
     {
      if(!m_config.enabled || !m_started || !snapshot.valid)
         return;

      string validation_error="";
      const bool passed=snapshot.Validate(validation_error);
      Append(
         FTS_VALIDATION_CHECK_FVG_PROVENANCE,
         passed,
         passed ? snapshot.message :
                  snapshot.message+" | "+validation_error);
     }

   void ObserveRuntimeResults(const SFTSRiskRuntimeResult &risk,
                              const SFTSExecutionRuntimeResult &execution,
                              const SFTSPositionManagementRuntimeResult &position,
                              const SFTSRecoveryRuntimeResult &recovery)
     {
      if(!m_config.enabled || !m_started) return;
      if(risk.valid)
         Append(FTS_VALIDATION_CHECK_RISK,
                risk.successful || risk.rejected || risk.vetoed || risk.no_risk_evaluation_required,
                risk.message+" | "+risk.error_message);
      if(execution.valid)
         Append(FTS_VALIDATION_CHECK_EXECUTION,
                execution.successful || execution.broker_rejected ||
                execution.duplicate_suppressed || execution.no_execution_required,
                execution.message+" | "+execution.error_message);
      if(position.valid)
         Append(FTS_VALIDATION_CHECK_POSITION,position.successful,
                position.message+" | "+position.error_message);
      if(recovery.valid)
         Append(FTS_VALIDATION_CHECK_RECOVERY,recovery.successful,
                recovery.message+" | "+recovery.error_message);
     }

   bool ShouldInjectTickFailure()
     {
      m_tick_count++;
      return(m_config.enabled && m_config.enable_fault_injection &&
             m_config.inject_tick_failure_after>0 &&
             m_tick_count==(ulong)m_config.inject_tick_failure_after);
     }

   bool ShouldInjectTimerFailure()
     {
      m_timer_count++;
      return(m_config.enabled && m_config.enable_fault_injection &&
             m_config.inject_timer_failure_after>0 &&
             m_timer_count==(ulong)m_config.inject_timer_failure_after);
     }

   bool ShouldInjectTransactionFailure()
     {
      m_transaction_count++;
      return(m_config.enabled && m_config.enable_fault_injection &&
             m_config.inject_transaction_failure_after>0 &&
             m_transaction_count==(ulong)m_config.inject_transaction_failure_after);
     }

   void RecordInjectedFailure(const ENUM_FTS_VALIDATION_CHECK check,const string message)
     {
      Append(check,false,"CONTROLLED FAULT: "+message);
     }

   string Summary() const
     {
      ulong observations=0,passes=0,failures=0;
      for(int i=0;i<FTS_VALIDATION_CHECK_COUNT;i++)
        {
         observations+=m_checks[i].observations;
         passes+=m_checks[i].passes;
         failures+=m_checks[i].failures;
        }
      return(StringFormat("observations=%I64u passes=%I64u failures=%I64u last_error=%s",
                          observations,passes,failures,m_last_error));
     }
  };

#endif
