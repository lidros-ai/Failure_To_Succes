#ifndef FTS_MODULE_MANAGER_MQH
#define FTS_MODULE_MANAGER_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>

//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ModuleManager.mqh                                   |
//+------------------------------------------------------------------+

#define FTS_MAX_MODULES                 64
#define FTS_MAX_MODULE_DEPENDENCIES     16

//+------------------------------------------------------------------+
//| Managed module lifecycle state.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_MODULE_STATE
  {
   FTS_MODULE_UNREGISTERED = 0,
   FTS_MODULE_REGISTERED   = 1,
   FTS_MODULE_DISABLED     = 2,
   FTS_MODULE_INITIALIZING = 3,
   FTS_MODULE_INITIALIZED  = 4,
   FTS_MODULE_STARTING     = 5,
   FTS_MODULE_RUNNING      = 6,
   FTS_MODULE_STOPPING     = 7,
   FTS_MODULE_STOPPED      = 8,
   FTS_MODULE_SHUTTING_DOWN= 9,
   FTS_MODULE_SHUTDOWN     = 10,
   FTS_MODULE_FAILED       = 11
  };

//+------------------------------------------------------------------+
//| Managed module health state.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_MODULE_HEALTH
  {
   FTS_MODULE_HEALTH_UNKNOWN  = 0,
   FTS_MODULE_HEALTH_HEALTHY  = 1,
   FTS_MODULE_HEALTH_DEGRADED = 2,
   FTS_MODULE_HEALTH_UNHEALTHY= 3
  };

//+------------------------------------------------------------------+
//| Manager lifecycle state.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_MODULE_MANAGER_STATE
  {
   FTS_MANAGER_CREATED      = 0,
   FTS_MANAGER_READY        = 1,
   FTS_MANAGER_INITIALIZING = 2,
   FTS_MANAGER_INITIALIZED  = 3,
   FTS_MANAGER_STARTING     = 4,
   FTS_MANAGER_RUNNING      = 5,
   FTS_MANAGER_STOPPING     = 6,
   FTS_MANAGER_STOPPED      = 7,
   FTS_MANAGER_SHUTTING_DOWN= 8,
   FTS_MANAGER_SHUTDOWN     = 9,
   FTS_MANAGER_FAILED       = 10
  };

//+------------------------------------------------------------------+
//| Module manager configuration.                                    |
//+------------------------------------------------------------------+
struct SFTSModuleManagerConfig
  {
   bool fail_on_noncritical_initialization_error;
   bool fail_on_noncritical_start_error;
   bool require_healthy_dependencies;
   bool log_lifecycle_events;
   bool enable_performance_metrics;
   ulong lifecycle_threshold_microseconds;

   void SetDefaults()
     {
      fail_on_noncritical_initialization_error = true;
      fail_on_noncritical_start_error          = true;
      require_healthy_dependencies             = true;
      log_lifecycle_events                     = true;
      enable_performance_metrics               = true;
      lifecycle_threshold_microseconds         = 100000;
     }

   bool Validate(string &error_message)
     {
      error_message = "";

      if(lifecycle_threshold_microseconds >
         3600000000)
        {
         error_message =
            "Lifecycle threshold cannot exceed 3600000000 microseconds.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Public module information snapshot.                              |
//+------------------------------------------------------------------+
struct SFTSModuleSnapshot
  {
   string                 name;
   ENUM_FTS_MODULE_STATE  state;
   ENUM_FTS_MODULE_HEALTH health;
   bool                   enabled;
   bool                   critical;
   int                    dependency_count;
   ulong                  initialize_count;
   ulong                  start_count;
   ulong                  stop_count;
   ulong                  shutdown_count;
   ulong                  health_check_count;
   ulong                  failure_count;
   datetime               last_state_change;
   string                 last_error;

   void Reset()
     {
      name               = "";
      state              = FTS_MODULE_UNREGISTERED;
      health             = FTS_MODULE_HEALTH_UNKNOWN;
      enabled            = false;
      critical           = false;
      dependency_count   = 0;
      initialize_count   = 0;
      start_count        = 0;
      stop_count         = 0;
      shutdown_count     = 0;
      health_check_count = 0;
      failure_count      = 0;
      last_state_change  = 0;
      last_error         = "";
     }
  };

//+------------------------------------------------------------------+
//| Aggregate module-manager statistics.                             |
//+------------------------------------------------------------------+
struct SFTSModuleManagerStatistics
  {
   int      registered_modules;
   int      enabled_modules;
   int      disabled_modules;
   int      running_modules;
   int      failed_modules;
   int      healthy_modules;
   int      degraded_modules;
   int      unhealthy_modules;
   ulong    dependency_validation_count;
   ulong    initialization_cycles;
   ulong    startup_cycles;
   ulong    stop_cycles;
   ulong    shutdown_cycles;
   ulong    health_check_cycles;
   datetime start_time;
   datetime snapshot_time;

   void Reset()
     {
      registered_modules          = 0;
      enabled_modules             = 0;
      disabled_modules            = 0;
      running_modules             = 0;
      failed_modules              = 0;
      healthy_modules             = 0;
      degraded_modules            = 0;
      unhealthy_modules           = 0;
      dependency_validation_count = 0;
      initialization_cycles       = 0;
      startup_cycles              = 0;
      stop_cycles                 = 0;
      shutdown_cycles             = 0;
      health_check_cycles         = 0;
      start_time                  = 0;
      snapshot_time               = 0;
     }
  };

//+------------------------------------------------------------------+
//| Base contract implemented by every managed project module.       |
//+------------------------------------------------------------------+
class CFTSModule
  {
public:
   virtual string Name() = 0;

   virtual bool Initialize(string &error_message) = 0;

   virtual bool Start(string &error_message) = 0;

   virtual bool Stop(string &error_message) = 0;

   virtual bool Shutdown(string &error_message) = 0;

   virtual ENUM_FTS_MODULE_HEALTH HealthCheck(
      string &health_message) = 0;

   virtual bool Reset(string &error_message) = 0;
  };

//+------------------------------------------------------------------+
//| Dependency-aware module lifecycle manager.                       |
//+------------------------------------------------------------------+
class CFTSModuleManager
  {
private:
   SFTSModuleManagerConfig m_config;

   CFTSModule             *m_modules[FTS_MAX_MODULES];
   string                  m_names[FTS_MAX_MODULES];
   bool                    m_enabled[FTS_MAX_MODULES];
   bool                    m_critical[FTS_MAX_MODULES];
   ENUM_FTS_MODULE_STATE   m_states[FTS_MAX_MODULES];
   ENUM_FTS_MODULE_HEALTH  m_health[FTS_MAX_MODULES];

   string                  m_dependencies[
      FTS_MAX_MODULES][FTS_MAX_MODULE_DEPENDENCIES];

   int                     m_dependency_counts[FTS_MAX_MODULES];
   int                     m_lifecycle_order[FTS_MAX_MODULES];
   int                     m_lifecycle_order_count;

   ulong                   m_initialize_counts[FTS_MAX_MODULES];
   ulong                   m_start_counts[FTS_MAX_MODULES];
   ulong                   m_stop_counts[FTS_MAX_MODULES];
   ulong                   m_shutdown_counts[FTS_MAX_MODULES];
   ulong                   m_health_check_counts[FTS_MAX_MODULES];
   ulong                   m_failure_counts[FTS_MAX_MODULES];

   datetime                m_last_state_changes[FTS_MAX_MODULES];
   string                  m_last_errors[FTS_MAX_MODULES];

   CFTSLogger             *m_logger;
   CFTSErrorHandler       *m_error_handler;
   CFTSPerformanceMonitor *m_performance_monitor;

   ENUM_FTS_MODULE_MANAGER_STATE m_state;
   int                           m_module_count;
   bool                          m_initialized;

   ulong                         m_dependency_validation_count;
   ulong                         m_initialization_cycles;
   ulong                         m_startup_cycles;
   ulong                         m_stop_cycles;
   ulong                         m_shutdown_cycles;
   ulong                         m_health_check_cycles;

   datetime                      m_start_time;

   //+------------------------------------------------------------------+
   //| Return a usable current time.                                    |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time = TimeCurrent();

      if(current_time <= 0)
         current_time = TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Convert state to readable text.                                  |
   //+------------------------------------------------------------------+
   string ModuleStateToString(
      const ENUM_FTS_MODULE_STATE state)
     {
      switch(state)
        {
         case FTS_MODULE_UNREGISTERED:
            return("UNREGISTERED");

         case FTS_MODULE_REGISTERED:
            return("REGISTERED");

         case FTS_MODULE_DISABLED:
            return("DISABLED");

         case FTS_MODULE_INITIALIZING:
            return("INITIALIZING");

         case FTS_MODULE_INITIALIZED:
            return("INITIALIZED");

         case FTS_MODULE_STARTING:
            return("STARTING");

         case FTS_MODULE_RUNNING:
            return("RUNNING");

         case FTS_MODULE_STOPPING:
            return("STOPPING");

         case FTS_MODULE_STOPPED:
            return("STOPPED");

         case FTS_MODULE_SHUTTING_DOWN:
            return("SHUTTING_DOWN");

         case FTS_MODULE_SHUTDOWN:
            return("SHUTDOWN");

         case FTS_MODULE_FAILED:
            return("FAILED");
        }

      return("UNKNOWN");
     }

   //+------------------------------------------------------------------+
   //| Convert health state to readable text.                           |
   //+------------------------------------------------------------------+
   string ModuleHealthToString(
      const ENUM_FTS_MODULE_HEALTH health)
     {
      switch(health)
        {
         case FTS_MODULE_HEALTH_UNKNOWN:
            return("UNKNOWN");

         case FTS_MODULE_HEALTH_HEALTHY:
            return("HEALTHY");

         case FTS_MODULE_HEALTH_DEGRADED:
            return("DEGRADED");

         case FTS_MODULE_HEALTH_UNHEALTHY:
            return("UNHEALTHY");
        }

      return("UNKNOWN");
     }

   //+------------------------------------------------------------------+
   //| Find a module by exact registered name.                          |
   //+------------------------------------------------------------------+
   int FindModuleIndex(const string name)
     {
      for(int i = 0; i < m_module_count; i++)
        {
         if(m_names[i] == name)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Test whether a module declares one dependency.                  |
   //+------------------------------------------------------------------+
   bool DependsOn(const int module_index,
                  const string dependency_name)
     {
      if(module_index < 0 ||
         module_index >= m_module_count)
         return(false);

      for(int i = 0;
          i < m_dependency_counts[module_index];
          i++)
        {
         if(m_dependencies[module_index][i] ==
            dependency_name)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Update one module's lifecycle state.                            |
   //+------------------------------------------------------------------+
   void SetModuleState(const int                   index,
                       const ENUM_FTS_MODULE_STATE state)
     {
      if(index < 0 ||
         index >= m_module_count)
         return;

      m_states[index]             = state;
      m_last_state_changes[index] = SafeCurrentTime();

      if(m_config.log_lifecycle_events &&
         m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "ModuleManager",
            StringFormat(
               "Module state changed: module=%s state=%s",
               m_names[index],
               ModuleStateToString(state)));
        }
     }

   //+------------------------------------------------------------------+
   //| Record a module failure.                                        |
   //+------------------------------------------------------------------+
   void RecordFailure(const int    index,
                      const string operation,
                      const string error_message)
     {
      if(index < 0 ||
         index >= m_module_count)
         return;

      m_failure_counts[index]++;
      m_last_errors[index] = error_message;
      m_health[index]      = FTS_MODULE_HEALTH_UNHEALTHY;

      SetModuleState(index,FTS_MODULE_FAILED);

      if(m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_LIFECYCLE,
            "ModuleManager",
            StringFormat(
               "Module lifecycle failure: module=%s operation=%s critical=%s error=%s",
               m_names[index],
               operation,
               m_critical[index] ? "true" : "false",
               error_message),
            0);
        }

      if(m_error_handler != NULL)
        {
         SFTSErrorContext context;
         context.Reset();

         context.module         = "ModuleManager";
         context.operation      = operation;
         context.symbol         = _Symbol;
         context.timeframe      =
            (ENUM_TIMEFRAMES)_Period;
         context.source         =
            FTS_ERROR_SOURCE_RUNTIME;
         context.timestamp      = SafeCurrentTime();
         context.attempt_number = 0;
         context.details        =
            StringFormat(
               "Managed module '%s' failed: %s",
               m_names[index],
               error_message);

         SFTSErrorRecord record;

         int error_code = 1;

         if(m_critical[index])
            error_code = 2;

         m_error_handler.ProcessError(
            error_code,
            error_message,
            context,
            record);
        }
     }

   //+------------------------------------------------------------------+
   //| Record lifecycle performance.                                   |
   //+------------------------------------------------------------------+
   void RecordPerformance(const string metric_name,
                          const ulong  start_microseconds,
                          const bool   succeeded)
     {
      if(!m_config.enable_performance_metrics)
         return;

      if(m_performance_monitor == NULL)
         return;

      const ulong elapsed =
         GetMicrosecondCount() -
         start_microseconds;

      m_performance_monitor.Record(
         metric_name,
         elapsed,
         succeeded);
     }

   //+------------------------------------------------------------------+
   //| Check all dependencies exist and are enabled when required.      |
   //+------------------------------------------------------------------+
   bool ValidateDependencyExistence(
      string &error_message)
     {
      error_message = "";

      for(int module_index = 0;
          module_index < m_module_count;
          module_index++)
        {
         for(int dependency_index = 0;
             dependency_index <
             m_dependency_counts[module_index];
             dependency_index++)
           {
            const string dependency_name =
               m_dependencies[module_index]
                             [dependency_index];

            const int registered_index =
               FindModuleIndex(dependency_name);

            if(registered_index < 0)
              {
               error_message =
                  StringFormat(
                     "Module '%s' depends on missing module '%s'.",
                     m_names[module_index],
                     dependency_name);

               return(false);
              }

            if(registered_index == module_index)
              {
               error_message =
                  StringFormat(
                     "Module '%s' cannot depend on itself.",
                     m_names[module_index]);

               return(false);
              }

            if(m_enabled[module_index] &&
               !m_enabled[registered_index])
              {
               error_message =
                  StringFormat(
                     "Enabled module '%s' depends on disabled module '%s'.",
                     m_names[module_index],
                     dependency_name);

               return(false);
              }

            for(int duplicate_index =
                   dependency_index + 1;
                duplicate_index <
                   m_dependency_counts[module_index];
                duplicate_index++)
              {
               if(m_dependencies[module_index]
                                [duplicate_index] ==
                  dependency_name)
                 {
                  error_message =
                     StringFormat(
                        "Module '%s' declares duplicate dependency '%s'.",
                        m_names[module_index],
                        dependency_name);

                  return(false);
                 }
              }
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Recursive cycle-detection visit.                                |
   //| Color: 0=unvisited, 1=active, 2=complete.                       |
   //+------------------------------------------------------------------+
   bool VisitForCycle(const int index,
                      int      &colors[],
                      string   &error_message)
     {
      colors[index] = 1;

      for(int dependency_index = 0;
          dependency_index <
          m_dependency_counts[index];
          dependency_index++)
        {
         const string dependency_name =
            m_dependencies[index][dependency_index];

         const int dependency_module_index =
            FindModuleIndex(dependency_name);

         if(dependency_module_index < 0)
            continue;

         if(colors[dependency_module_index] == 1)
           {
            error_message =
               StringFormat(
                  "Dependency cycle detected between '%s' and '%s'.",
                  m_names[index],
                  m_names[dependency_module_index]);

            return(false);
           }

         if(colors[dependency_module_index] == 0)
           {
            if(!VisitForCycle(
                  dependency_module_index,
                  colors,
                  error_message))
               return(false);
           }
        }

      colors[index] = 2;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detect dependency cycles.                                       |
   //+------------------------------------------------------------------+
   bool ValidateDependencyCycles(
      string &error_message)
     {
      error_message = "";

      int colors[];
      ArrayResize(colors,m_module_count);
      ArrayInitialize(colors,0);

      for(int i = 0; i < m_module_count; i++)
        {
         if(colors[i] != 0)
            continue;

         if(!VisitForCycle(i,
                           colors,
                           error_message))
            return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build deterministic topological lifecycle order.                |
   //+------------------------------------------------------------------+
   bool BuildLifecycleOrder(
      string &error_message)
     {
      error_message = "";

      int  indegrees[];
      bool selected[];

      ArrayResize(indegrees,m_module_count);
      ArrayResize(selected,m_module_count);

      ArrayInitialize(indegrees,0);
      ArrayInitialize(selected,false);

      for(int i = 0; i < m_module_count; i++)
        {
         indegrees[i] =
            m_dependency_counts[i];
        }

      m_lifecycle_order_count = 0;

      for(int iteration = 0;
          iteration < m_module_count;
          iteration++)
        {
         int selected_index = -1;

         for(int candidate = 0;
             candidate < m_module_count;
             candidate++)
           {
            if(selected[candidate])
               continue;

            if(indegrees[candidate] == 0)
              {
               selected_index = candidate;
               break;
              }
           }

         if(selected_index < 0)
           {
            error_message =
               "Unable to build module lifecycle order because the dependency graph is cyclic.";

            return(false);
           }

         selected[selected_index] = true;

         m_lifecycle_order[
            m_lifecycle_order_count] =
               selected_index;

         m_lifecycle_order_count++;

         const string completed_name =
            m_names[selected_index];

         for(int dependent = 0;
             dependent < m_module_count;
             dependent++)
           {
            if(selected[dependent])
               continue;

            if(DependsOn(dependent,
                         completed_name))
              {
               indegrees[dependent]--;
              }
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Confirm all dependencies reached required lifecycle state.      |
   //+------------------------------------------------------------------+
   bool DependenciesReady(
      const int  module_index,
      const bool require_running,
      string    &error_message)
     {
      error_message = "";

      for(int dependency_index = 0;
          dependency_index <
          m_dependency_counts[module_index];
          dependency_index++)
        {
         const string dependency_name =
            m_dependencies[module_index]
                          [dependency_index];

         const int dependency_module_index =
            FindModuleIndex(dependency_name);

         if(dependency_module_index < 0)
           {
            error_message =
               StringFormat(
                  "Dependency '%s' is not registered.",
                  dependency_name);

            return(false);
           }

         if(require_running)
           {
            if(m_states[dependency_module_index] !=
               FTS_MODULE_RUNNING)
              {
               error_message =
                  StringFormat(
                     "Dependency '%s' is not running.",
                     dependency_name);

               return(false);
              }
           }
         else
           {
            if(m_states[dependency_module_index] !=
                  FTS_MODULE_INITIALIZED &&
               m_states[dependency_module_index] !=
                  FTS_MODULE_RUNNING)
              {
               error_message =
                  StringFormat(
                     "Dependency '%s' is not initialized.",
                     dependency_name);

               return(false);
              }
           }

         if(m_config.require_healthy_dependencies &&
            m_health[dependency_module_index] ==
               FTS_MODULE_HEALTH_UNHEALTHY)
           {
            error_message =
               StringFormat(
                  "Dependency '%s' is unhealthy.",
                  dependency_name);

            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize one module.                                          |
   //+------------------------------------------------------------------+
   bool InitializeModuleAtIndex(
      const int index,
      string   &error_message)
     {
      error_message = "";

      if(!m_enabled[index])
        {
         SetModuleState(index,FTS_MODULE_DISABLED);
         return(true);
        }

      if(m_modules[index] == NULL)
        {
         error_message =
            "Registered module pointer is null.";

         RecordFailure(
            index,
            "Initialize",
            error_message);

         return(false);
        }

      if(!DependenciesReady(
            index,
            false,
            error_message))
        {
         RecordFailure(
            index,
            "InitializeDependencyCheck",
            error_message);

         return(false);
        }

      SetModuleState(
         index,
         FTS_MODULE_INITIALIZING);

      const ulong start_microseconds =
         GetMicrosecondCount();

      string module_error = "";

      const bool initialized =
         m_modules[index].Initialize(
            module_error);

      m_initialize_counts[index]++;

      RecordPerformance(
         "ModuleManager.InitializeModule",
         start_microseconds,
         initialized);

      if(!initialized)
        {
         if(StringLen(module_error) == 0)
            module_error =
               "Module initialization returned false without an error message.";

         error_message = module_error;

         RecordFailure(
            index,
            "Initialize",
            module_error);

         return(false);
        }

      m_last_errors[index] = "";
      m_health[index]      =
         FTS_MODULE_HEALTH_UNKNOWN;

      SetModuleState(
         index,
         FTS_MODULE_INITIALIZED);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start one module.                                               |
   //+------------------------------------------------------------------+
   bool StartModuleAtIndex(
      const int index,
      string   &error_message)
     {
      error_message = "";

      if(!m_enabled[index])
         return(true);

      if(m_states[index] !=
         FTS_MODULE_INITIALIZED)
        {
         error_message =
            StringFormat(
               "Module '%s' is not initialized.",
               m_names[index]);

         RecordFailure(
            index,
            "StartStateCheck",
            error_message);

         return(false);
        }

      if(!DependenciesReady(
            index,
            true,
            error_message))
        {
         RecordFailure(
            index,
            "StartDependencyCheck",
            error_message);

         return(false);
        }

      SetModuleState(
         index,
         FTS_MODULE_STARTING);

      const ulong start_microseconds =
         GetMicrosecondCount();

      string module_error = "";

      const bool started =
         m_modules[index].Start(
            module_error);

      m_start_counts[index]++;

      RecordPerformance(
         "ModuleManager.StartModule",
         start_microseconds,
         started);

      if(!started)
        {
         if(StringLen(module_error) == 0)
            module_error =
               "Module start returned false without an error message.";

         error_message = module_error;

         RecordFailure(
            index,
            "Start",
            module_error);

         return(false);
        }

      m_last_errors[index] = "";
      m_health[index]      =
         FTS_MODULE_HEALTH_HEALTHY;

      SetModuleState(
         index,
         FTS_MODULE_RUNNING);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop one module.                                                |
   //+------------------------------------------------------------------+
   bool StopModuleAtIndex(
      const int index,
      string   &error_message)
     {
      error_message = "";

      if(!m_enabled[index])
         return(true);

      if(m_states[index] !=
            FTS_MODULE_RUNNING &&
         m_states[index] !=
            FTS_MODULE_FAILED)
         return(true);

      SetModuleState(
         index,
         FTS_MODULE_STOPPING);

      const ulong start_microseconds =
         GetMicrosecondCount();

      string module_error = "";

      const bool stopped =
         m_modules[index].Stop(
            module_error);

      m_stop_counts[index]++;

      RecordPerformance(
         "ModuleManager.StopModule",
         start_microseconds,
         stopped);

      if(!stopped)
        {
         if(StringLen(module_error) == 0)
            module_error =
               "Module stop returned false without an error message.";

         error_message = module_error;

         RecordFailure(
            index,
            "Stop",
            module_error);

         return(false);
        }

      m_last_errors[index] = "";

      SetModuleState(
         index,
         FTS_MODULE_STOPPED);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down one module.                                           |
   //+------------------------------------------------------------------+
   bool ShutdownModuleAtIndex(
      const int index,
      string   &error_message)
     {
      error_message = "";

      if(!m_enabled[index])
        {
         SetModuleState(
            index,
            FTS_MODULE_SHUTDOWN);

         return(true);
        }

      if(m_modules[index] == NULL)
        {
         error_message =
            "Registered module pointer is null.";

         RecordFailure(
            index,
            "Shutdown",
            error_message);

         return(false);
        }

      if(m_states[index] ==
         FTS_MODULE_SHUTDOWN)
         return(true);

      SetModuleState(
         index,
         FTS_MODULE_SHUTTING_DOWN);

      const ulong start_microseconds =
         GetMicrosecondCount();

      string module_error = "";

      const bool shutdown =
         m_modules[index].Shutdown(
            module_error);

      m_shutdown_counts[index]++;

      RecordPerformance(
         "ModuleManager.ShutdownModule",
         start_microseconds,
         shutdown);

      if(!shutdown)
        {
         if(StringLen(module_error) == 0)
            module_error =
               "Module shutdown returned false without an error message.";

         error_message = module_error;

         RecordFailure(
            index,
            "Shutdown",
            module_error);

         return(false);
        }

      m_last_errors[index] = "";
      m_health[index]      =
         FTS_MODULE_HEALTH_UNKNOWN;

      SetModuleState(
         index,
         FTS_MODULE_SHUTDOWN);

      return(true);
     }

public:
                     CFTSModuleManager()
     {
      m_logger              = NULL;
      m_error_handler       = NULL;
      m_performance_monitor = NULL;

      m_state                 = FTS_MANAGER_CREATED;
      m_module_count          = 0;
      m_lifecycle_order_count = 0;
      m_initialized           = false;

      m_dependency_validation_count = 0;
      m_initialization_cycles       = 0;
      m_startup_cycles              = 0;
      m_stop_cycles                 = 0;
      m_shutdown_cycles             = 0;
      m_health_check_cycles         = 0;
      m_start_time                  = 0;

      m_config.SetDefaults();

      for(int i = 0; i < FTS_MAX_MODULES; i++)
        {
         m_modules[i]            = NULL;
         m_names[i]              = "";
         m_enabled[i]            = false;
         m_critical[i]           = false;
         m_states[i]             =
            FTS_MODULE_UNREGISTERED;
         m_health[i]             =
            FTS_MODULE_HEALTH_UNKNOWN;
         m_dependency_counts[i]  = 0;
         m_lifecycle_order[i]    = -1;
         m_initialize_counts[i]  = 0;
         m_start_counts[i]       = 0;
         m_stop_counts[i]        = 0;
         m_shutdown_counts[i]    = 0;
         m_health_check_counts[i]= 0;
         m_failure_counts[i]     = 0;
         m_last_state_changes[i] = 0;
         m_last_errors[i]        = "";

         for(int dependency = 0;
             dependency <
             FTS_MAX_MODULE_DEPENDENCIES;
             dependency++)
           {
            m_dependencies[i][dependency] = "";
           }
        }
     }

   //+------------------------------------------------------------------+
   //| Initialize manager services.                                    |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSModuleManagerConfig &configuration,
      CFTSLogger              *logger,
      CFTSErrorHandler        *error_handler,
      CFTSPerformanceMonitor  *performance_monitor,
      string                  &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Module Manager is already initialized.";

         return(false);
        }

      if(!configuration.Validate(error_message))
         return(false);

      m_config              = configuration;
      m_logger              = logger;
      m_error_handler       = error_handler;
      m_performance_monitor = performance_monitor;

      m_start_time  = SafeCurrentTime();
      m_initialized = true;
      m_state       = FTS_MANAGER_READY;

      if(m_config.enable_performance_metrics &&
         m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "ModuleManager.InitializeModule",
            "ModuleManager",
            m_config.lifecycle_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "ModuleManager.StartModule",
            "ModuleManager",
            m_config.lifecycle_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "ModuleManager.StopModule",
            "ModuleManager",
            m_config.lifecycle_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "ModuleManager.ShutdownModule",
            "ModuleManager",
            m_config.lifecycle_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "ModuleManager.HealthCheck",
            "ModuleManager",
            m_config.lifecycle_threshold_microseconds);
        }

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "ModuleManager",
            "Module Manager initialized.");
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one externally owned module.                           |
   //+------------------------------------------------------------------+
   bool RegisterModule(
      CFTSModule *module,
      const bool  enabled,
      const bool  critical,
      string     &dependencies[],
      const int   dependency_count,
      string     &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Module Manager is not initialized.";

         return(false);
        }

      if(m_state != FTS_MANAGER_READY)
        {
         error_message =
            "Modules can only be registered while the manager is ready.";

         return(false);
        }

      if(module == NULL)
        {
         error_message =
            "Cannot register a null module pointer.";

         return(false);
        }

      if(m_module_count >= FTS_MAX_MODULES)
        {
         error_message =
            StringFormat(
               "Module registry capacity of %d has been reached.",
               FTS_MAX_MODULES);

         return(false);
        }

      const string module_name =
         module.Name();

      if(StringLen(module_name) == 0)
        {
         error_message =
            "Module name cannot be empty.";

         return(false);
        }

      if(FindModuleIndex(module_name) >= 0)
        {
         error_message =
            StringFormat(
               "Module '%s' is already registered.",
               module_name);

         return(false);
        }

      if(dependency_count < 0 ||
         dependency_count >
            FTS_MAX_MODULE_DEPENDENCIES)
        {
         error_message =
            StringFormat(
               "Dependency count must be between 0 and %d.",
               FTS_MAX_MODULE_DEPENDENCIES);

         return(false);
        }

      if(dependency_count >
         ArraySize(dependencies))
        {
         error_message =
            "Dependency count exceeds the supplied dependency array size.";

         return(false);
        }

      for(int i = 0; i < dependency_count; i++)
        {
         if(StringLen(dependencies[i]) == 0)
           {
            error_message =
               "Dependency names cannot be empty.";

            return(false);
           }

         if(dependencies[i] == module_name)
           {
            error_message =
               StringFormat(
                  "Module '%s' cannot depend on itself.",
                  module_name);

            return(false);
           }

         for(int duplicate = i + 1;
             duplicate < dependency_count;
             duplicate++)
           {
            if(dependencies[i] ==
               dependencies[duplicate])
              {
               error_message =
                  StringFormat(
                     "Module '%s' declares duplicate dependency '%s'.",
                     module_name,
                     dependencies[i]);

               return(false);
              }
           }
        }

      const int index = m_module_count;

      m_modules[index]   = module;
      m_names[index]     = module_name;
      m_enabled[index]   = enabled;
      m_critical[index]  = critical;
      m_states[index]    =
         enabled ?
         FTS_MODULE_REGISTERED :
         FTS_MODULE_DISABLED;

      m_health[index]            =
         FTS_MODULE_HEALTH_UNKNOWN;
      m_dependency_counts[index] =
         dependency_count;
      m_last_state_changes[index] =
         SafeCurrentTime();

      for(int i = 0;
          i < FTS_MAX_MODULE_DEPENDENCIES;
          i++)
        {
         m_dependencies[index][i] = "";
        }

      for(int i = 0; i < dependency_count; i++)
        {
         m_dependencies[index][i] =
            dependencies[i];
        }

      m_module_count++;

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "ModuleManager",
            StringFormat(
               "Module registered: name=%s enabled=%s critical=%s dependencies=%d",
               module_name,
               enabled ? "true" : "false",
               critical ? "true" : "false",
               dependency_count));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register a module without dependencies.                         |
   //+------------------------------------------------------------------+
   bool RegisterModule(
      CFTSModule *module,
      const bool  enabled,
      const bool  critical,
      string     &error_message)
     {
      string dependencies[];
      ArrayResize(dependencies,0);

      return(RegisterModule(
         module,
         enabled,
         critical,
         dependencies,
         0,
         error_message));
     }

   //+------------------------------------------------------------------+
   //| Validate dependency graph and build lifecycle order.            |
   //+------------------------------------------------------------------+
   bool ValidateDependencies(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Module Manager is not initialized.";

         return(false);
        }

      if(m_module_count == 0)
        {
         error_message =
            "No modules have been registered.";

         return(false);
        }

      m_dependency_validation_count++;

      if(!ValidateDependencyExistence(
            error_message))
         return(false);

      if(!ValidateDependencyCycles(
            error_message))
         return(false);

      if(!BuildLifecycleOrder(
            error_message))
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize all modules in dependency order.                     |
   //+------------------------------------------------------------------+
   bool InitializeAll(string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Module Manager is not initialized.";

         return(false);
        }

      if(m_state != FTS_MANAGER_READY &&
         m_state != FTS_MANAGER_STOPPED)
        {
         error_message =
            "Module Manager is not in a state that permits initialization.";

         return(false);
        }

      if(!ValidateDependencies(error_message))
        {
         m_state = FTS_MANAGER_FAILED;
         return(false);
        }

      m_state = FTS_MANAGER_INITIALIZING;
      m_initialization_cycles++;

      bool all_succeeded = true;

      for(int order_index = 0;
          order_index < m_lifecycle_order_count;
          order_index++)
        {
         const int module_index =
            m_lifecycle_order[order_index];

         string module_error = "";

         const bool succeeded =
            InitializeModuleAtIndex(
               module_index,
               module_error);

         if(succeeded)
            continue;

         all_succeeded = false;

         if(StringLen(error_message) == 0)
            error_message =
               StringFormat(
                  "Module '%s' initialization failed: %s",
                  m_names[module_index],
                  module_error);

         if(m_critical[module_index] ||
            m_config
               .fail_on_noncritical_initialization_error)
           {
            m_state = FTS_MANAGER_FAILED;
            return(false);
           }
        }

      m_state =
         all_succeeded ?
         FTS_MANAGER_INITIALIZED :
         FTS_MANAGER_FAILED;

      return(all_succeeded);
     }

   //+------------------------------------------------------------------+
   //| Start all initialized modules in dependency order.              |
   //+------------------------------------------------------------------+
   bool StartAll(string &error_message)
     {
      error_message = "";

      if(m_state != FTS_MANAGER_INITIALIZED)
        {
         error_message =
            "Module Manager must be initialized before modules can start.";

         return(false);
        }

      m_state = FTS_MANAGER_STARTING;
      m_startup_cycles++;

      bool all_succeeded = true;

      for(int order_index = 0;
          order_index < m_lifecycle_order_count;
          order_index++)
        {
         const int module_index =
            m_lifecycle_order[order_index];

         string module_error = "";

         const bool succeeded =
            StartModuleAtIndex(
               module_index,
               module_error);

         if(succeeded)
            continue;

         all_succeeded = false;

         if(StringLen(error_message) == 0)
            error_message =
               StringFormat(
                  "Module '%s' start failed: %s",
                  m_names[module_index],
                  module_error);

         if(m_critical[module_index] ||
            m_config
               .fail_on_noncritical_start_error)
           {
            m_state = FTS_MANAGER_FAILED;
            return(false);
           }
        }

      m_state =
         all_succeeded ?
         FTS_MANAGER_RUNNING :
         FTS_MANAGER_FAILED;

      return(all_succeeded);
     }

   //+------------------------------------------------------------------+
   //| Stop modules in reverse dependency order.                       |
   //+------------------------------------------------------------------+
   bool StopAll(string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Module Manager is not initialized.";

         return(false);
        }

      m_state = FTS_MANAGER_STOPPING;
      m_stop_cycles++;

      bool all_succeeded = true;

      for(int order_index =
             m_lifecycle_order_count - 1;
          order_index >= 0;
          order_index--)
        {
         const int module_index =
            m_lifecycle_order[order_index];

         string module_error = "";

         const bool succeeded =
            StopModuleAtIndex(
               module_index,
               module_error);

         if(succeeded)
            continue;

         all_succeeded = false;

         if(StringLen(error_message) == 0)
            error_message =
               StringFormat(
                  "Module '%s' stop failed: %s",
                  m_names[module_index],
                  module_error);
        }

      m_state =
         all_succeeded ?
         FTS_MANAGER_STOPPED :
         FTS_MANAGER_FAILED;

      return(all_succeeded);
     }

   //+------------------------------------------------------------------+
   //| Shut down modules in reverse dependency order.                  |
   //+------------------------------------------------------------------+
   bool ShutdownAll(string &error_message)
     {
      error_message = "";

      if(!m_initialized)
         return(true);

      m_state = FTS_MANAGER_SHUTTING_DOWN;
      m_shutdown_cycles++;

      bool all_succeeded = true;

      if(m_lifecycle_order_count == 0 &&
         m_module_count > 0)
        {
         string validation_error = "";

         if(!ValidateDependencies(
               validation_error))
           {
            for(int i = 0;
                i < m_module_count;
                i++)
               m_lifecycle_order[i] = i;

            m_lifecycle_order_count =
               m_module_count;
           }
        }

      for(int order_index =
             m_lifecycle_order_count - 1;
          order_index >= 0;
          order_index--)
        {
         const int module_index =
            m_lifecycle_order[order_index];

         string module_error = "";

         const bool succeeded =
            ShutdownModuleAtIndex(
               module_index,
               module_error);

         if(succeeded)
            continue;

         all_succeeded = false;

         if(StringLen(error_message) == 0)
            error_message =
               StringFormat(
                  "Module '%s' shutdown failed: %s",
                  m_names[module_index],
                  module_error);
        }

      m_state =
         all_succeeded ?
         FTS_MANAGER_SHUTDOWN :
         FTS_MANAGER_FAILED;

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "ModuleManager",
            StringFormat(
               "Module Manager shutdown complete: success=%s",
               all_succeeded ? "true" : "false"));
        }

      m_logger              = NULL;
      m_error_handler       = NULL;
      m_performance_monitor = NULL;
      m_initialized         = false;

      return(all_succeeded);
     }

   //+------------------------------------------------------------------+
   //| Run health checks on all running modules.                       |
   //+------------------------------------------------------------------+
   bool HealthCheckAll(string &error_message)
     {
      error_message = "";

      if(!m_initialized)
        {
         error_message =
            "Module Manager is not initialized.";

         return(false);
        }

      m_health_check_cycles++;

      bool all_healthy = true;

      for(int i = 0; i < m_module_count; i++)
        {
         if(!m_enabled[i])
            continue;

         if(m_states[i] !=
            FTS_MODULE_RUNNING)
            continue;

         const ulong start_microseconds =
            GetMicrosecondCount();

         string health_message = "";

         const ENUM_FTS_MODULE_HEALTH result =
            m_modules[i].HealthCheck(
               health_message);

         m_health_check_counts[i]++;
         m_health[i] = result;

         RecordPerformance(
            "ModuleManager.HealthCheck",
            start_microseconds,
            result !=
               FTS_MODULE_HEALTH_UNHEALTHY);

         if(result ==
            FTS_MODULE_HEALTH_HEALTHY)
            continue;

         all_healthy = false;

         if(result ==
            FTS_MODULE_HEALTH_UNHEALTHY)
           {
            const string failure_message =
               StringLen(health_message) > 0 ?
               health_message :
               "Module health check returned unhealthy.";

            m_last_errors[i] = failure_message;

            if(StringLen(error_message) == 0)
               error_message =
                  StringFormat(
                     "Module '%s' is unhealthy: %s",
                     m_names[i],
                     failure_message);

            if(m_critical[i])
              {
               RecordFailure(
                  i,
                  "HealthCheck",
                  failure_message);
              }
           }
         else
           {
            if(m_logger != NULL)
              {
               m_logger.Warn(
                  FTS_CATEGORY_LIFECYCLE,
                  "ModuleManager",
                  StringFormat(
                     "Module health degraded: module=%s message=%s",
                     m_names[i],
                     health_message));
              }
           }
        }

      return(all_healthy);
     }

   //+------------------------------------------------------------------+
   //| Reset all registered modules in reverse order.                  |
   //+------------------------------------------------------------------+
   bool ResetAll(string &error_message)
     {
      error_message = "";

      bool all_succeeded = true;

      for(int order_index =
             m_lifecycle_order_count - 1;
          order_index >= 0;
          order_index--)
        {
         const int module_index =
            m_lifecycle_order[order_index];

         if(!m_enabled[module_index])
            continue;

         string module_error = "";

         const bool reset =
            m_modules[module_index].Reset(
               module_error);

         if(reset)
            continue;

         all_succeeded = false;

         if(StringLen(error_message) == 0)
            error_message =
               StringFormat(
                  "Module '%s' reset failed: %s",
                  m_names[module_index],
                  module_error);

         RecordFailure(
            module_index,
            "Reset",
            module_error);
        }

      return(all_succeeded);
     }

   //+------------------------------------------------------------------+
   //| Retrieve a module information snapshot.                         |
   //+------------------------------------------------------------------+
   bool GetModuleSnapshot(
      const string        name,
      SFTSModuleSnapshot &snapshot)
     {
      snapshot.Reset();

      const int index =
         FindModuleIndex(name);

      if(index < 0)
         return(false);

      snapshot.name               =
         m_names[index];
      snapshot.state              =
         m_states[index];
      snapshot.health             =
         m_health[index];
      snapshot.enabled            =
         m_enabled[index];
      snapshot.critical           =
         m_critical[index];
      snapshot.dependency_count   =
         m_dependency_counts[index];
      snapshot.initialize_count   =
         m_initialize_counts[index];
      snapshot.start_count        =
         m_start_counts[index];
      snapshot.stop_count         =
         m_stop_counts[index];
      snapshot.shutdown_count     =
         m_shutdown_counts[index];
      snapshot.health_check_count =
         m_health_check_counts[index];
      snapshot.failure_count      =
         m_failure_counts[index];
      snapshot.last_state_change  =
         m_last_state_changes[index];
      snapshot.last_error         =
         m_last_errors[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build aggregate statistics.                                     |
   //+------------------------------------------------------------------+
   SFTSModuleManagerStatistics Statistics()
     {
      SFTSModuleManagerStatistics statistics;
      statistics.Reset();

      statistics.registered_modules =
         m_module_count;

      statistics
         .dependency_validation_count =
            m_dependency_validation_count;

      statistics.initialization_cycles =
         m_initialization_cycles;

      statistics.startup_cycles =
         m_startup_cycles;

      statistics.stop_cycles =
         m_stop_cycles;

      statistics.shutdown_cycles =
         m_shutdown_cycles;

      statistics.health_check_cycles =
         m_health_check_cycles;

      statistics.start_time =
         m_start_time;

      statistics.snapshot_time =
         SafeCurrentTime();

      for(int i = 0; i < m_module_count; i++)
        {
         if(m_enabled[i])
            statistics.enabled_modules++;
         else
            statistics.disabled_modules++;

         if(m_states[i] ==
            FTS_MODULE_RUNNING)
            statistics.running_modules++;

         if(m_states[i] ==
            FTS_MODULE_FAILED)
            statistics.failed_modules++;

         if(m_health[i] ==
            FTS_MODULE_HEALTH_HEALTHY)
            statistics.healthy_modules++;
         else if(m_health[i] ==
                 FTS_MODULE_HEALTH_DEGRADED)
            statistics.degraded_modules++;
         else if(m_health[i] ==
                 FTS_MODULE_HEALTH_UNHEALTHY)
            statistics.unhealthy_modules++;
        }

      return(statistics);
     }

   //+------------------------------------------------------------------+
   //| Return human-readable aggregate state.                          |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      SFTSModuleManagerStatistics statistics =
         Statistics();

      return(StringFormat(
         "registered=%d enabled=%d disabled=%d running=%d failed=%d healthy=%d degraded=%d unhealthy=%d validations=%I64u init_cycles=%I64u start_cycles=%I64u stop_cycles=%I64u shutdown_cycles=%I64u health_cycles=%I64u",
         statistics.registered_modules,
         statistics.enabled_modules,
         statistics.disabled_modules,
         statistics.running_modules,
         statistics.failed_modules,
         statistics.healthy_modules,
         statistics.degraded_modules,
         statistics.unhealthy_modules,
         statistics.dependency_validation_count,
         statistics.initialization_cycles,
         statistics.startup_cycles,
         statistics.stop_cycles,
         statistics.shutdown_cycles,
         statistics.health_check_cycles));
     }

   //+------------------------------------------------------------------+
   //| Return manager state.                                           |
   //+------------------------------------------------------------------+
   ENUM_FTS_MODULE_MANAGER_STATE State()
     {
      return(m_state);
     }

   //+------------------------------------------------------------------+
   //| Return registered module count.                                 |
   //+------------------------------------------------------------------+
   int ModuleCount()
     {
      return(m_module_count);
     }

   //+------------------------------------------------------------------+
   //| Determine whether a module exists.                              |
   //+------------------------------------------------------------------+
   bool ContainsModule(const string name)
     {
      return(FindModuleIndex(name) >= 0);
     }
  };

#endif