#ifndef FTS_PERFORMANCE_MQH
#define FTS_PERFORMANCE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>

//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_Performance.mqh                                     |
//| Purpose: Bounded runtime timing and performance diagnostics.     |
//+------------------------------------------------------------------+

#define FTS_MAX_PERFORMANCE_METRICS 64

//+------------------------------------------------------------------+
//| Performance-monitor configuration.                               |
//+------------------------------------------------------------------+
struct SFTSPerformanceConfig
  {
   bool enabled;
   bool log_threshold_breaches;
   bool log_periodic_summary;
   int  maximum_metrics;
   int  summary_interval_seconds;

   void SetDefaults()
     {
      enabled                  = true;
      log_threshold_breaches   = true;
      log_periodic_summary     = false;
      maximum_metrics          = 32;
      summary_interval_seconds = 60;
     }

   bool Validate(string &error_message)
     {
      error_message = "";

      if(maximum_metrics < 1 ||
         maximum_metrics > FTS_MAX_PERFORMANCE_METRICS)
        {
         error_message =
            StringFormat(
               "Maximum metrics must be between 1 and %d.",
               FTS_MAX_PERFORMANCE_METRICS);

         return(false);
        }

      if(summary_interval_seconds < 1 ||
         summary_interval_seconds > 86400)
        {
         error_message =
            "Summary interval must be between 1 and 86400 seconds.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Aggregated metric snapshot.                                      |
//+------------------------------------------------------------------+
struct SFTSMetricSnapshot
  {
   string name;
   string component;

   ulong invocation_count;
   ulong success_count;
   ulong failure_count;
   ulong threshold_breach_count;

   ulong total_microseconds;
   ulong minimum_microseconds;
   ulong maximum_microseconds;
   ulong threshold_microseconds;

   datetime first_observation_time;
   datetime last_observation_time;

   bool enabled;

   void Reset()
     {
      name                   = "";
      component              = "";
      invocation_count       = 0;
      success_count          = 0;
      failure_count          = 0;
      threshold_breach_count = 0;
      total_microseconds     = 0;
      minimum_microseconds   = 0;
      maximum_microseconds   = 0;
      threshold_microseconds = 0;
      first_observation_time = 0;
      last_observation_time  = 0;
      enabled                = false;
     }

   double AverageMicroseconds()
     {
      if(invocation_count == 0)
         return(0.0);

      return((double)total_microseconds /
             (double)invocation_count);
     }

   double FailureRatePercent()
     {
      const ulong completed =
         success_count + failure_count;

      if(completed == 0)
         return(0.0);

      return((double)failure_count /
             (double)completed *
             100.0);
     }

   bool IsValid()
     {
      if(StringLen(name) == 0)
         return(false);

      if(StringLen(component) == 0)
         return(false);

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Overall monitor summary.                                        |
//+------------------------------------------------------------------+
struct SFTSPerformanceSummary
  {
   int      registered_metrics;
   ulong    total_invocations;
   ulong    total_successes;
   ulong    total_failures;
   ulong    total_threshold_breaches;
   ulong    total_measured_microseconds;
   datetime start_time;
   datetime snapshot_time;

   void Reset()
     {
      registered_metrics          = 0;
      total_invocations           = 0;
      total_successes             = 0;
      total_failures              = 0;
      total_threshold_breaches    = 0;
      total_measured_microseconds = 0;
      start_time                  = 0;
      snapshot_time               = 0;
     }

   double FailureRatePercent()
     {
      const ulong completed =
         total_successes + total_failures;

      if(completed == 0)
         return(0.0);

      return((double)total_failures /
             (double)completed *
             100.0);
     }
  };

//+------------------------------------------------------------------+
//| Central bounded performance monitor.                             |
//+------------------------------------------------------------------+
class CFTSPerformanceMonitor
  {
private:
   SFTSPerformanceConfig m_config;
   SFTSMetricSnapshot    m_metrics[FTS_MAX_PERFORMANCE_METRICS];

   CFTSLogger           *m_logger;
   int                   m_metric_count;
   datetime              m_start_time;
   datetime              m_last_summary_time;
   bool                  m_initialized;

   //+------------------------------------------------------------------+
   //| Return a valid current time source.                              |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time = TimeCurrent();

      if(current_time <= 0)
         current_time = TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Find a metric by unique name.                                   |
   //+------------------------------------------------------------------+
   int FindMetricIndex(const string name)
     {
      for(int i = 0; i < m_metric_count; i++)
        {
         if(m_metrics[i].name == name)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Determine whether an elapsed duration breaches its threshold.   |
   //+------------------------------------------------------------------+
   bool IsThresholdBreached(SFTSMetricSnapshot &metric,
                            const ulong         elapsed_microseconds)
     {
      if(metric.threshold_microseconds == 0)
         return(false);

      return(elapsed_microseconds >
             metric.threshold_microseconds);
     }

   //+------------------------------------------------------------------+
   //| Emit a threshold-breach warning through the logger.             |
   //+------------------------------------------------------------------+
   void LogThresholdBreach(SFTSMetricSnapshot &metric,
                           const ulong         elapsed_microseconds)
     {
      if(!m_config.log_threshold_breaches)
         return;

      if(m_logger == NULL)
         return;

      m_logger.Warn(
         FTS_CATEGORY_PERFORMANCE,
         metric.component,
         StringFormat(
            "Performance threshold breached: metric=%s elapsed_us=%I64u threshold_us=%I64u invocation=%I64u",
            metric.name,
            elapsed_microseconds,
            metric.threshold_microseconds,
            metric.invocation_count));
     }

public:
                     CFTSPerformanceMonitor()
     {
      m_logger            = NULL;
      m_metric_count      = 0;
      m_start_time        = 0;
      m_last_summary_time = 0;
      m_initialized       = false;

      m_config.SetDefaults();

      for(int i = 0;
          i < FTS_MAX_PERFORMANCE_METRICS;
          i++)
        {
         m_metrics[i].Reset();
        }
     }

   //+------------------------------------------------------------------+
   //| Initialize the performance monitor.                             |
   //+------------------------------------------------------------------+
   bool Initialize(SFTSPerformanceConfig &configuration,
                   CFTSLogger            *logger,
                   string                &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Performance monitor is already initialized.";

         return(false);
        }

      if(!configuration.Validate(error_message))
         return(false);

      m_config = configuration;
      m_logger = logger;

      m_metric_count      = 0;
      m_start_time        = SafeCurrentTime();
      m_last_summary_time = m_start_time;

      for(int i = 0;
          i < FTS_MAX_PERFORMANCE_METRICS;
          i++)
        {
         m_metrics[i].Reset();
        }

      m_initialized = true;

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "Performance",
            StringFormat(
               "Performance monitor initialized: capacity=%d.",
               m_config.maximum_metrics));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down the performance monitor.                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      if(!m_initialized)
         return;

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "Performance",
            StringFormat(
               "Performance monitor shutdown: %s",
               SummaryText()));
        }

      m_logger      = NULL;
      m_initialized = false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Register a named metric.                                        |
   //+------------------------------------------------------------------+
   bool RegisterMetric(const string name,
                       const string component,
                       const ulong  threshold_microseconds)
     {
      if(!m_initialized ||
         !m_config.enabled)
         return(false);

      if(StringLen(name) == 0 ||
         StringLen(component) == 0)
         return(false);

      if(FindMetricIndex(name) >= 0)
         return(false);

      if(m_metric_count >= m_config.maximum_metrics)
         return(false);

      if(m_metric_count >=
         FTS_MAX_PERFORMANCE_METRICS)
         return(false);

      const int index = m_metric_count;

      m_metrics[index].Reset();

      m_metrics[index].name                   = name;
      m_metrics[index].component              = component;
      m_metrics[index].threshold_microseconds =
         threshold_microseconds;
      m_metrics[index].enabled                = true;

      m_metric_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Enable or disable a registered metric.                          |
   //+------------------------------------------------------------------+
   bool SetMetricEnabled(const string name,
                         const bool   enabled)
     {
      const int index = FindMetricIndex(name);

      if(index < 0)
         return(false);

      m_metrics[index].enabled = enabled;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Record one completed operation.                                 |
   //+------------------------------------------------------------------+
   bool Record(const string name,
               const ulong  elapsed_microseconds,
               const bool   operation_succeeded)
     {
      if(!m_initialized ||
         !m_config.enabled)
         return(false);

      const int index = FindMetricIndex(name);

      if(index < 0)
         return(false);

      if(!m_metrics[index].enabled)
         return(false);

      const datetime observation_time =
         SafeCurrentTime();

      m_metrics[index].invocation_count++;

      m_metrics[index].total_microseconds +=
         elapsed_microseconds;

      if(operation_succeeded)
         m_metrics[index].success_count++;
      else
         m_metrics[index].failure_count++;

      if(m_metrics[index].invocation_count == 1)
        {
         m_metrics[index].minimum_microseconds =
            elapsed_microseconds;

         m_metrics[index].maximum_microseconds =
            elapsed_microseconds;

         m_metrics[index].first_observation_time =
            observation_time;
        }
      else
        {
         if(elapsed_microseconds <
            m_metrics[index].minimum_microseconds)
           {
            m_metrics[index].minimum_microseconds =
               elapsed_microseconds;
           }

         if(elapsed_microseconds >
            m_metrics[index].maximum_microseconds)
           {
            m_metrics[index].maximum_microseconds =
               elapsed_microseconds;
           }
        }

      m_metrics[index].last_observation_time =
         observation_time;

      if(IsThresholdBreached(
            m_metrics[index],
            elapsed_microseconds))
        {
         m_metrics[index].threshold_breach_count++;

         LogThresholdBreach(
            m_metrics[index],
            elapsed_microseconds);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset one metric while preserving its registration.             |
   //+------------------------------------------------------------------+
   bool ResetMetric(const string name)
     {
      const int index = FindMetricIndex(name);

      if(index < 0)
         return(false);

      const string component =
         m_metrics[index].component;

      const ulong threshold =
         m_metrics[index].threshold_microseconds;

      const bool enabled =
         m_metrics[index].enabled;

      m_metrics[index].Reset();

      m_metrics[index].name                   = name;
      m_metrics[index].component              = component;
      m_metrics[index].threshold_microseconds =
         threshold;
      m_metrics[index].enabled                = enabled;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset every registered metric.                                  |
   //+------------------------------------------------------------------+
   void ResetAll()
     {
      for(int i = 0; i < m_metric_count; i++)
        {
         const string name =
            m_metrics[i].name;

         const string component =
            m_metrics[i].component;

         const ulong threshold =
            m_metrics[i].threshold_microseconds;

         const bool enabled =
            m_metrics[i].enabled;

         m_metrics[i].Reset();

         m_metrics[i].name                   = name;
         m_metrics[i].component              = component;
         m_metrics[i].threshold_microseconds =
            threshold;
         m_metrics[i].enabled                = enabled;
        }

      m_start_time        = SafeCurrentTime();
      m_last_summary_time = m_start_time;
     }

   //+------------------------------------------------------------------+
   //| Retrieve a copy of a metric snapshot.                           |
   //+------------------------------------------------------------------+
   bool GetMetric(const string       name,
                  SFTSMetricSnapshot &snapshot)
     {
      snapshot.Reset();

      const int index = FindMetricIndex(name);

      if(index < 0)
         return(false);

      snapshot = m_metrics[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return number of registered metrics.                            |
   //+------------------------------------------------------------------+
   int MetricCount()
     {
      return(m_metric_count);
     }

   //+------------------------------------------------------------------+
   //| Build an aggregate performance summary.                         |
   //+------------------------------------------------------------------+
   SFTSPerformanceSummary Summary()
     {
      SFTSPerformanceSummary summary;
      summary.Reset();

      summary.registered_metrics =
         m_metric_count;

      summary.start_time =
         m_start_time;

      summary.snapshot_time =
         SafeCurrentTime();

      for(int i = 0; i < m_metric_count; i++)
        {
         summary.total_invocations +=
            m_metrics[i].invocation_count;

         summary.total_successes +=
            m_metrics[i].success_count;

         summary.total_failures +=
            m_metrics[i].failure_count;

         summary.total_threshold_breaches +=
            m_metrics[i].threshold_breach_count;

         summary.total_measured_microseconds +=
            m_metrics[i].total_microseconds;
        }

      return(summary);
     }

   //+------------------------------------------------------------------+
   //| Format one metric as diagnostic text.                           |
   //+------------------------------------------------------------------+
   string MetricText(const string name)
     {
      SFTSMetricSnapshot metric;

      if(!GetMetric(name,metric))
         return("Metric not found.");

      return(StringFormat(
         "name=%s component=%s calls=%I64u success=%I64u failure=%I64u failure_rate=%.2f%% avg_us=%.2f min_us=%I64u max_us=%I64u total_us=%I64u threshold_us=%I64u breaches=%I64u",
         metric.name,
         metric.component,
         metric.invocation_count,
         metric.success_count,
         metric.failure_count,
         metric.FailureRatePercent(),
         metric.AverageMicroseconds(),
         metric.minimum_microseconds,
         metric.maximum_microseconds,
         metric.total_microseconds,
         metric.threshold_microseconds,
         metric.threshold_breach_count));
     }

   //+------------------------------------------------------------------+
   //| Format the aggregate summary.                                   |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      SFTSPerformanceSummary summary =
         Summary();

      return(StringFormat(
         "metrics=%d calls=%I64u success=%I64u failure=%I64u failure_rate=%.2f%% total_us=%I64u breaches=%I64u",
         summary.registered_metrics,
         summary.total_invocations,
         summary.total_successes,
         summary.total_failures,
         summary.FailureRatePercent(),
         summary.total_measured_microseconds,
         summary.total_threshold_breaches));
     }

   //+------------------------------------------------------------------+
   //| Write a time-controlled summary through the logger.             |
   //+------------------------------------------------------------------+
   bool WritePeriodicSummary()
     {
      if(!m_initialized ||
         !m_config.enabled ||
         !m_config.log_periodic_summary)
         return(false);

      const datetime current_time =
         SafeCurrentTime();

      if(current_time < m_last_summary_time)
        {
         m_last_summary_time = current_time;
         return(false);
        }

      if(current_time - m_last_summary_time <
         m_config.summary_interval_seconds)
         return(false);

      m_last_summary_time = current_time;

      if(m_logger == NULL)
         return(false);

      m_logger.Info(
         FTS_CATEGORY_PERFORMANCE,
         "Performance",
         SummaryText());

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Write every registered metric through the logger.               |
   //+------------------------------------------------------------------+
   bool WriteMetricReport()
     {
      if(!m_initialized ||
         m_logger == NULL)
         return(false);

      for(int i = 0; i < m_metric_count; i++)
        {
         m_logger.Info(
            FTS_CATEGORY_PERFORMANCE,
            m_metrics[i].component,
            MetricText(m_metrics[i].name));
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Explicit operation timer.                                        |
//+------------------------------------------------------------------+
class CFTSPerformanceTimer
  {
private:
   CFTSPerformanceMonitor *m_monitor;
   string                  m_metric_name;
   ulong                   m_start_microseconds;
   ulong                   m_elapsed_microseconds;
   bool                    m_running;

public:
                     CFTSPerformanceTimer()
     {
      m_monitor              = NULL;
      m_metric_name          = "";
      m_start_microseconds   = 0;
      m_elapsed_microseconds = 0;
      m_running              = false;
     }

   //+------------------------------------------------------------------+
   //| Bind the timer to one monitor metric.                           |
   //+------------------------------------------------------------------+
   bool Configure(CFTSPerformanceMonitor *monitor,
                  const string            metric_name)
     {
      if(m_running)
         return(false);

      if(monitor == NULL)
         return(false);

      if(StringLen(metric_name) == 0)
         return(false);

      m_monitor     = monitor;
      m_metric_name = metric_name;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start timing.                                                   |
   //+------------------------------------------------------------------+
   bool Start()
     {
      if(m_running)
         return(false);

      if(m_monitor == NULL ||
         StringLen(m_metric_name) == 0)
         return(false);

      m_start_microseconds =
         GetMicrosecondCount();

      m_elapsed_microseconds = 0;
      m_running              = true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop timing and record the measurement.                         |
   //+------------------------------------------------------------------+
   bool Stop(const bool operation_succeeded)
     {
      if(!m_running)
         return(false);

      const ulong end_microseconds =
         GetMicrosecondCount();

      m_elapsed_microseconds =
         end_microseconds -
         m_start_microseconds;

      m_running = false;

      if(m_monitor == NULL)
         return(false);

      return(m_monitor.Record(
         m_metric_name,
         m_elapsed_microseconds,
         operation_succeeded));
     }

   //+------------------------------------------------------------------+
   //| Return timer activity state.                                    |
   //+------------------------------------------------------------------+
   bool IsRunning()
     {
      return(m_running);
     }

   //+------------------------------------------------------------------+
   //| Return current or completed elapsed duration.                   |
   //+------------------------------------------------------------------+
   ulong ElapsedMicroseconds()
     {
      if(m_running)
        {
         return(GetMicrosecondCount() -
                m_start_microseconds);
        }

      return(m_elapsed_microseconds);
     }

   //+------------------------------------------------------------------+
   //| Reset timer state without recording a measurement.              |
   //+------------------------------------------------------------------+
   void Reset()
     {
      m_start_microseconds   = 0;
      m_elapsed_microseconds = 0;
      m_running              = false;
     }
  };

#endif