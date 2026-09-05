#ifndef FTS_TYPES_MQH
#define FTS_TYPES_MQH

//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_Types.mqh                                           |
//| Purpose: Shared foundational enumerations and data structures.   |
//+------------------------------------------------------------------+

enum ENUM_FTS_LOG_LEVEL
  {
   FTS_LOG_DEBUG = 0,
   FTS_LOG_INFO  = 1,
   FTS_LOG_WARN  = 2,
   FTS_LOG_ERROR = 3,
   FTS_LOG_FATAL = 4
  };

enum ENUM_FTS_RUNTIME_STATE
  {
   FTS_RUNTIME_CREATED      = 0,
   FTS_RUNTIME_INITIALIZING = 1,
   FTS_RUNTIME_READY        = 2,
   FTS_RUNTIME_RUNNING      = 3,
   FTS_RUNTIME_STOPPING     = 4,
   FTS_RUNTIME_STOPPED      = 5,
   FTS_RUNTIME_FAILED       = 6
  };

enum ENUM_FTS_OPERATION_STATUS
  {
   FTS_STATUS_SUCCESS          = 0,
   FTS_STATUS_INVALID_ARGUMENT = 1,
   FTS_STATUS_NOT_READY        = 2,
   FTS_STATUS_DATA_UNAVAILABLE = 3,
   FTS_STATUS_TERMINAL_ERROR   = 4,
   FTS_STATUS_INTERNAL_ERROR   = 5
  };

//+------------------------------------------------------------------+
//| Generic operation result.                                       |
//+------------------------------------------------------------------+
struct SFTSResult
  {
   ENUM_FTS_OPERATION_STATUS status;
   string                    message;

   void Reset()
     {
      status  = FTS_STATUS_SUCCESS;
      message = "";
     }

   bool IsSuccess() const
     {
      return(status == FTS_STATUS_SUCCESS);
     }
  };

//+------------------------------------------------------------------+
//| Runtime statistics for diagnostic and performance monitoring.   |
//+------------------------------------------------------------------+
struct SFTSRuntimeMetrics
  {
   ulong    tick_count;
   ulong    new_bar_count;
   ulong    rejected_tick_count;
   ulong    total_tick_processing_microseconds;
   ulong    maximum_tick_processing_microseconds;
   datetime start_time;
   datetime last_tick_time;
   datetime last_bar_time;

   void Reset()
     {
      tick_count                             = 0;
      new_bar_count                          = 0;
      rejected_tick_count                    = 0;
      total_tick_processing_microseconds     = 0;
      maximum_tick_processing_microseconds   = 0;
      start_time                             = 0;
      last_tick_time                         = 0;
      last_bar_time                          = 0;
     }

   double AverageTickProcessingMicroseconds() const
     {
      if(tick_count == 0)
         return(0.0);

      return((double)total_tick_processing_microseconds /
             (double)tick_count);
     }
  };

#endif