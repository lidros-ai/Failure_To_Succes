#ifndef __FTS_STRATEGY_TESTER_QUALIFICATION_MQH__
#define __FTS_STRATEGY_TESTER_QUALIFICATION_MQH__

struct SFTSStrategyTesterQualificationConfig
  {
   bool enabled;
   bool require_real_ticks;
   bool require_timer_activity;
   bool require_closed_bar_activity;
   bool require_health_observation;
   bool require_zero_routing_failures;
   ulong minimum_ticks;
   ulong minimum_closed_bars;
   ulong minimum_timer_events;
   string report_file;
   bool use_common_files;
   bool valid;

   void Reset()
     {
      enabled=true;
      require_real_ticks=false;
      require_timer_activity=true;
      require_closed_bar_activity=true;
      require_health_observation=true;
      require_zero_routing_failures=true;
      minimum_ticks=100;
      minimum_closed_bars=1;
      minimum_timer_events=1;
      report_file="FTS_StrategyTester_Qualification.csv";
      use_common_files=false;
      valid=false;
     }

   bool Validate(string &error_message) const
     {
      error_message="";
      if(!enabled) return(true);
      if(StringLen(report_file)==0)
        {
         error_message="Strategy Tester qualification report file is empty.";
         return(false);
        }
      if(minimum_ticks==0)
        {
         error_message="Strategy Tester minimum tick count must be greater than zero.";
         return(false);
        }
      return(true);
     }
  };

class CFTSStrategyTesterQualification
  {
private:
   SFTSStrategyTesterQualificationConfig m_config;
   bool m_configured;
   bool m_started;
   bool m_tester_mode;
   bool m_initialization_passed;
   bool m_shutdown_observed;
   bool m_health_observed;
   bool m_health_passed;
   ulong m_ticks;
   ulong m_closed_bars;
   ulong m_timers;
   ulong m_transactions;
   ulong m_routing_failures;
   ulong m_risk_observations;
   ulong m_execution_observations;
   ulong m_position_observations;
   ulong m_recovery_observations;
   datetime m_started_time;
   datetime m_completed_time;
   string m_last_error;

   int FileFlags() const
     {
      int flags=FILE_READ|FILE_WRITE|FILE_CSV|FILE_ANSI;
      if(m_config.use_common_files) flags|=FILE_COMMON;
      return(flags);
     }

   void WriteReport(const string stage,const bool passed,const string message)
     {
      if(!m_config.enabled) return;
      ResetLastError();
      int handle=FileOpen(m_config.report_file,FileFlags(),';');
      if(handle==INVALID_HANDLE)
        {
         m_last_error="Qualification report open failed. Error="+IntegerToString(GetLastError());
         return;
        }
      FileSeek(handle,0,SEEK_END);
      FileWrite(handle,
                TimeToString(TimeCurrent(),TIME_DATE|TIME_SECONDS),
                stage,
                passed ? "PASS" : "FAIL",
                message,
                (long)m_ticks,
                (long)m_closed_bars,
                (long)m_timers,
                (long)m_transactions,
                (long)m_routing_failures,
                (long)m_risk_observations,
                (long)m_execution_observations,
                (long)m_position_observations,
                (long)m_recovery_observations);
      FileFlush(handle);
      FileClose(handle);
     }

public:
   CFTSStrategyTesterQualification()
     {
      m_config.Reset();
      m_configured=false;
      m_started=false;
      m_tester_mode=false;
      m_initialization_passed=false;
      m_shutdown_observed=false;
      m_health_observed=false;
      m_health_passed=false;
      m_ticks=0;
      m_closed_bars=0;
      m_timers=0;
      m_transactions=0;
      m_routing_failures=0;
      m_risk_observations=0;
      m_execution_observations=0;
      m_position_observations=0;
      m_recovery_observations=0;
      m_started_time=0;
      m_completed_time=0;
      m_last_error="";
     }

   bool Configure(const SFTSStrategyTesterQualificationConfig &configuration,string &error_message)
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

   bool Start(const bool initialization_passed,string &error_message)
     {
      error_message="";
      if(!m_configured)
        {
         error_message="Strategy Tester qualification is not configured.";
         return(false);
        }
      if(!m_config.enabled) return(true);
      m_tester_mode=(bool)MQLInfoInteger(MQL_TESTER);
      m_initialization_passed=initialization_passed;
      m_started=true;
      m_started_time=TimeCurrent();
      WriteReport("START",m_tester_mode && initialization_passed,
                  m_tester_mode ? "Strategy Tester qualification started." :
                                  "Qualification enabled outside Strategy Tester.");
      return(true);
     }

   void ObserveTick(const bool new_bar)
     {
      if(!m_started) return;
      m_ticks++;
      if(new_bar) m_closed_bars++;
     }

   void ObserveTimer() { if(m_started) m_timers++; }
   void ObserveTransaction() { if(m_started) m_transactions++; }
   void ObserveRoutingFailure() { if(m_started) m_routing_failures++; }

   void ObserveHealth(const bool valid,const bool operational,const int unhealthy_count)
     {
      if(!m_started) return;
      m_health_observed=true;
      m_health_passed=(valid && operational && unhealthy_count==0);
     }

   void ObserveRuntimeEvidence(const bool risk_valid,
                               const bool execution_valid,
                               const bool position_valid,
                               const bool recovery_valid)
     {
      if(!m_started) return;
      if(risk_valid) m_risk_observations++;
      if(execution_valid) m_execution_observations++;
      if(position_valid) m_position_observations++;
      if(recovery_valid) m_recovery_observations++;
     }

   void ObserveShutdown() { if(m_started) m_shutdown_observed=true; }

   bool Evaluate(string &summary,double &score)
     {
      summary="";
      score=0.0;
      if(!m_config.enabled)
        {
         summary="Strategy Tester qualification disabled.";
         score=0.0;
         return(true);
        }

      int required=3;
      int passed=0;
      if(m_tester_mode) passed++;
      if(m_initialization_passed) passed++;
      if(m_ticks>=m_config.minimum_ticks) passed++;

      if(m_config.require_closed_bar_activity)
        {
         required++;
         if(m_closed_bars>=m_config.minimum_closed_bars) passed++;
        }
      if(m_config.require_timer_activity)
        {
         required++;
         if(m_timers>=m_config.minimum_timer_events) passed++;
        }
      if(m_config.require_health_observation)
        {
         required++;
         if(m_health_observed && m_health_passed) passed++;
        }
      if(m_config.require_zero_routing_failures)
        {
         required++;
         if(m_routing_failures==0) passed++;
        }

      score=(required>0 ? (100.0*(double)passed/(double)required) : 0.0);
      const bool qualified=(passed==required);
      m_completed_time=TimeCurrent();
      summary=StringFormat("qualified=%s score=%.2f passed=%d required=%d ticks=%I64u bars=%I64u timers=%I64u transactions=%I64u routing_failures=%I64u health=%s risk=%I64u execution=%I64u position=%I64u recovery=%I64u",
                           qualified ? "true" : "false",score,passed,required,
                           m_ticks,m_closed_bars,m_timers,m_transactions,m_routing_failures,
                           (m_health_observed && m_health_passed) ? "pass" : "not-proven",
                           m_risk_observations,m_execution_observations,
                           m_position_observations,m_recovery_observations);
      WriteReport("FINAL",qualified,summary);
      return(qualified);
     }
  };

#endif
