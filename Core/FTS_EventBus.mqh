#ifndef FTS_EVENT_BUS_MQH
#define FTS_EVENT_BUS_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>

//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_EventBus.mqh                                        |
//| Phase:   7 - Event Bus                                           |
//| Purpose: Bounded publish-subscribe communication infrastructure. |
//+------------------------------------------------------------------+

#define FTS_MAX_EVENT_SUBSCRIBERS       64
#define FTS_MAX_EVENT_SUBSCRIPTIONS     256
#define FTS_MAX_EVENT_QUEUE             256
#define FTS_MAX_EVENT_STRING_PAYLOAD    1024

//+------------------------------------------------------------------+
//| Core event types.                                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_EVENT_TYPE
  {
   FTS_EVENT_NONE                  = 0,
   FTS_EVENT_RUNTIME_INITIALIZED   = 1,
   FTS_EVENT_RUNTIME_STARTED       = 2,
   FTS_EVENT_RUNTIME_STOPPING      = 3,
   FTS_EVENT_RUNTIME_SHUTDOWN      = 4,
   FTS_EVENT_NEW_TICK              = 5,
   FTS_EVENT_NEW_BAR               = 6,
   FTS_EVENT_TIMER                 = 7,
   FTS_EVENT_SYMBOL_CHANGED        = 8,
   FTS_EVENT_TIMEFRAME_CHANGED     = 9,
   FTS_EVENT_CONFIGURATION_CHANGED = 10,
   FTS_EVENT_MODULE_INITIALIZED    = 11,
   FTS_EVENT_MODULE_STARTED        = 12,
   FTS_EVENT_MODULE_STOPPED        = 13,
   FTS_EVENT_MODULE_FAILED         = 14,
   FTS_EVENT_HEALTH_WARNING        = 15,
   FTS_EVENT_ERROR_RAISED          = 16,
   FTS_EVENT_PERFORMANCE_WARNING   = 17,
   FTS_EVENT_CUSTOM                = 18,
   FTS_EVENT_STRUCTURE_COMMITTED   = 19,
   FTS_EVENT_LIQUIDITY_COMMITTED   = 20,
   FTS_EVENT_LIQUIDITY_INVALIDATED = 21,
   FTS_EVENT_ORDER_BLOCK_COMMITTED  = 22,
   FTS_EVENT_ORDER_BLOCK_MITIGATED  = 23,
   FTS_EVENT_ORDER_BLOCK_INVALIDATED= 24,
   FTS_EVENT_ORDER_BLOCK_CONSUMED   = 25,
   FTS_EVENT_FVG_COMMITTED          = 26,
   FTS_EVENT_FVG_FILLED             = 27,
   FTS_EVENT_FVG_INVALIDATED        = 28,
   FTS_EVENT_CONTEXT_RANGE_COMMITTED= 29,
   FTS_EVENT_PREVIOUS_LEVELS_COMMITTED=30,
   // Phase 06 (core-foundation-contracts): distinct from FTS_EVENT_CONTEXT_RANGE_COMMITTED,
   // which Integration already uses for an unrelated Confirmation-context-ready signal.
   // This event is MarketContext's own dealing-range commit.
   FTS_EVENT_MARKET_CONTEXT_RANGE_COMMITTED=31
  };

//+------------------------------------------------------------------+
//| Event priority. Lower values are dispatched first.               |
//+------------------------------------------------------------------+
enum ENUM_FTS_EVENT_PRIORITY
  {
   FTS_EVENT_PRIORITY_CRITICAL = 0,
   FTS_EVENT_PRIORITY_HIGH     = 1,
   FTS_EVENT_PRIORITY_NORMAL   = 2,
   FTS_EVENT_PRIORITY_LOW      = 3
  };

//+------------------------------------------------------------------+
//| Dispatch mode.                                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_EVENT_DISPATCH_MODE
  {
   FTS_EVENT_DISPATCH_SYNCHRONOUS = 0,
   FTS_EVENT_DISPATCH_QUEUED      = 1
  };

//+------------------------------------------------------------------+
//| Event Bus configuration.                                         |
//+------------------------------------------------------------------+
struct SFTSEventBusConfig
  {
   bool  enabled;
   bool  enable_queue;
   int   maximum_subscribers;
   int   maximum_subscriptions;
   int   maximum_queue_size;
   bool  stop_dispatch_on_subscriber_failure;
   bool  log_event_publication;
   bool  log_subscriber_failures;
   bool  enable_performance_metrics;
   ulong dispatch_threshold_microseconds;
   int   maximum_events_per_queue_cycle;

   void SetDefaults()
     {
      enabled                             = true;
      enable_queue                        = true;
      maximum_subscribers                 = 32;
      maximum_subscriptions               = 128;
      maximum_queue_size                  = 128;
      stop_dispatch_on_subscriber_failure = false;
      log_event_publication               = false;
      log_subscriber_failures             = true;
      enable_performance_metrics          = true;
      dispatch_threshold_microseconds     = 5000;
      maximum_events_per_queue_cycle      = 64;
     }

   bool Validate(string &error_message)
     {
      error_message = "";

      if(maximum_subscribers < 1 ||
         maximum_subscribers > FTS_MAX_EVENT_SUBSCRIBERS)
        {
         error_message =
            StringFormat(
               "Maximum subscribers must be between 1 and %d.",
               FTS_MAX_EVENT_SUBSCRIBERS);

         return(false);
        }

      if(maximum_subscriptions < 1 ||
         maximum_subscriptions > FTS_MAX_EVENT_SUBSCRIPTIONS)
        {
         error_message =
            StringFormat(
               "Maximum subscriptions must be between 1 and %d.",
               FTS_MAX_EVENT_SUBSCRIPTIONS);

         return(false);
        }

      if(maximum_queue_size < 1 ||
         maximum_queue_size > FTS_MAX_EVENT_QUEUE)
        {
         error_message =
            StringFormat(
               "Maximum queue size must be between 1 and %d.",
               FTS_MAX_EVENT_QUEUE);

         return(false);
        }

      if(maximum_events_per_queue_cycle < 1 ||
         maximum_events_per_queue_cycle >
            FTS_MAX_EVENT_QUEUE)
        {
         error_message =
            StringFormat(
               "Maximum events per queue cycle must be between 1 and %d.",
               FTS_MAX_EVENT_QUEUE);

         return(false);
        }

      if(dispatch_threshold_microseconds >
         3600000000)
        {
         error_message =
            "Dispatch threshold cannot exceed 3600000000 microseconds.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Generic event envelope.                                          |
//+------------------------------------------------------------------+
struct SFTSEvent
  {
   ulong                     sequence_id;
   ENUM_FTS_EVENT_TYPE       type;
   ENUM_FTS_EVENT_PRIORITY   priority;
   ENUM_FTS_EVENT_DISPATCH_MODE dispatch_mode;

   datetime                  timestamp;
   ulong                     microsecond_timestamp;

   string                    source;
   string                    symbol;
   ENUM_TIMEFRAMES           timeframe;

   long                      integer_value_1;
   long                      integer_value_2;

   double                    double_value_1;
   double                    double_value_2;

   bool                      bool_value_1;
   bool                      bool_value_2;

   datetime                  datetime_value_1;
   datetime                  datetime_value_2;

   string                    text_value_1;
   string                    text_value_2;

   void Reset()
     {
      sequence_id          = 0;
      type                 = FTS_EVENT_NONE;
      priority             = FTS_EVENT_PRIORITY_NORMAL;
      dispatch_mode        = FTS_EVENT_DISPATCH_SYNCHRONOUS;
      timestamp            = 0;
      microsecond_timestamp= 0;
      source               = "";
      symbol               = "";
      timeframe            = PERIOD_CURRENT;
      integer_value_1      = 0;
      integer_value_2      = 0;
      double_value_1       = 0.0;
      double_value_2       = 0.0;
      bool_value_1         = false;
      bool_value_2         = false;
      datetime_value_1     = 0;
      datetime_value_2     = 0;
      text_value_1         = "";
      text_value_2         = "";
     }

   bool IsValid()
     {
      if(type == FTS_EVENT_NONE)
         return(false);

      if((int)priority <
            (int)FTS_EVENT_PRIORITY_CRITICAL ||
         (int)priority >
            (int)FTS_EVENT_PRIORITY_LOW)
         return(false);

      if((int)dispatch_mode <
            (int)FTS_EVENT_DISPATCH_SYNCHRONOUS ||
         (int)dispatch_mode >
            (int)FTS_EVENT_DISPATCH_QUEUED)
         return(false);

      if(StringLen(source) == 0)
         return(false);

      if(StringLen(text_value_1) >
            FTS_MAX_EVENT_STRING_PAYLOAD ||
         StringLen(text_value_2) >
            FTS_MAX_EVENT_STRING_PAYLOAD)
         return(false);

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Subscription descriptor.                                        |
//+------------------------------------------------------------------+
struct SFTSEventSubscription
  {
   string              subscriber_name;
   ENUM_FTS_EVENT_TYPE event_type;
   int                 subscriber_priority;
   ulong               registration_order;
   bool                enabled;

   void Reset()
     {
      subscriber_name     = "";
      event_type          = FTS_EVENT_NONE;
      subscriber_priority = 100;
      registration_order  = 0;
      enabled             = false;
     }

   bool IsValid()
     {
      if(StringLen(subscriber_name) == 0)
         return(false);

      if(event_type == FTS_EVENT_NONE)
         return(false);

      if(subscriber_priority < 0 ||
         subscriber_priority > 1000000)
         return(false);

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Per-subscriber statistics.                                       |
//+------------------------------------------------------------------+
struct SFTSSubscriberStatistics
  {
   string   subscriber_name;
   ulong    received_events;
   ulong    successful_deliveries;
   ulong    failed_deliveries;
   datetime last_delivery_time;
   string   last_error;

   void Reset()
     {
      subscriber_name      = "";
      received_events      = 0;
      successful_deliveries= 0;
      failed_deliveries    = 0;
      last_delivery_time   = 0;
      last_error           = "";
     }

   double SuccessRatePercent()
     {
      const ulong completed =
         successful_deliveries +
         failed_deliveries;

      if(completed == 0)
         return(0.0);

      return((double)successful_deliveries /
             (double)completed *
             100.0);
     }
  };

//+------------------------------------------------------------------+
//| Event Bus aggregate statistics.                                  |
//+------------------------------------------------------------------+
struct SFTSEventBusStatistics
  {
   int      registered_subscribers;
   int      active_subscriptions;
   int      queued_events;

   ulong    published_events;
   ulong    queued_event_count;
   ulong    processed_queued_events;
   ulong    rejected_events;
   ulong    queue_overflow_count;
   ulong    subscriber_delivery_attempts;
   ulong    successful_deliveries;
   ulong    failed_deliveries;
   ulong    publication_cycles;
   ulong    queue_processing_cycles;

   datetime start_time;
   datetime last_publish_time;
   datetime snapshot_time;

   void Reset()
     {
      registered_subscribers       = 0;
      active_subscriptions         = 0;
      queued_events                = 0;
      published_events             = 0;
      queued_event_count           = 0;
      processed_queued_events      = 0;
      rejected_events              = 0;
      queue_overflow_count         = 0;
      subscriber_delivery_attempts = 0;
      successful_deliveries        = 0;
      failed_deliveries            = 0;
      publication_cycles          = 0;
      queue_processing_cycles      = 0;
      start_time                  = 0;
      last_publish_time           = 0;
      snapshot_time               = 0;
     }

   double DeliverySuccessRatePercent()
     {
      const ulong completed =
         successful_deliveries +
         failed_deliveries;

      if(completed == 0)
         return(0.0);

      return((double)successful_deliveries /
             (double)completed *
             100.0);
     }
  };

//+------------------------------------------------------------------+
//| Event subscriber contract.                                       |
//+------------------------------------------------------------------+
class CFTSEventSubscriber
  {
public:
   virtual string SubscriberName() = 0;

   virtual bool OnEvent(
      SFTSEvent &event,
      string    &error_message) = 0;
  };

//+------------------------------------------------------------------+
//| Bounded synchronous and queued Event Bus.                        |
//+------------------------------------------------------------------+
class CFTSEventBus
  {
private:
   SFTSEventBusConfig m_config;

   CFTSEventSubscriber *m_subscribers[
      FTS_MAX_EVENT_SUBSCRIBERS];

   string m_subscriber_names[
      FTS_MAX_EVENT_SUBSCRIBERS];

   SFTSSubscriberStatistics m_subscriber_statistics[
      FTS_MAX_EVENT_SUBSCRIBERS];

   SFTSEventSubscription m_subscriptions[
      FTS_MAX_EVENT_SUBSCRIPTIONS];

   SFTSEvent m_queue[
      FTS_MAX_EVENT_QUEUE];

   CFTSLogger             *m_logger;
   CFTSErrorHandler       *m_error_handler;
   CFTSPerformanceMonitor *m_performance_monitor;

   int   m_subscriber_count;
   int   m_subscription_count;

   int   m_queue_head;
   int   m_queue_tail;
   int   m_queue_count;

   ulong m_sequence;
   ulong m_registration_sequence;

   ulong m_published_events;
   ulong m_queued_event_count;
   ulong m_processed_queued_events;
   ulong m_rejected_events;
   ulong m_queue_overflow_count;
   ulong m_subscriber_delivery_attempts;
   ulong m_successful_deliveries;
   ulong m_failed_deliveries;
   ulong m_publication_cycles;
   ulong m_queue_processing_cycles;

   datetime m_start_time;
   datetime m_last_publish_time;

   bool m_initialized;
   bool m_dispatching;

   string m_structure_fingerprints[FTS_MAX_EVENT_QUEUE];
   int m_structure_fingerprint_count;

   string m_liquidity_fingerprints[FTS_MAX_EVENT_QUEUE];
   int m_liquidity_fingerprint_count;

   string m_order_block_fingerprints[FTS_MAX_EVENT_QUEUE];
   int m_order_block_fingerprint_count;

   string m_context_fingerprints[FTS_MAX_EVENT_QUEUE];
   int m_context_fingerprint_count;

   //+------------------------------------------------------------------+
   //| Return safe current time.                                        |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time = TimeCurrent();

      if(current_time <= 0)
         current_time = TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Convert event type to readable text.                             |
   //+------------------------------------------------------------------+
   string EventTypeToString(
      const ENUM_FTS_EVENT_TYPE type)
     {
      switch(type)
        {
         case FTS_EVENT_RUNTIME_INITIALIZED:
            return("RUNTIME_INITIALIZED");

         case FTS_EVENT_RUNTIME_STARTED:
            return("RUNTIME_STARTED");

         case FTS_EVENT_RUNTIME_STOPPING:
            return("RUNTIME_STOPPING");

         case FTS_EVENT_RUNTIME_SHUTDOWN:
            return("RUNTIME_SHUTDOWN");

         case FTS_EVENT_NEW_TICK:
            return("NEW_TICK");

         case FTS_EVENT_NEW_BAR:
            return("NEW_BAR");

         case FTS_EVENT_TIMER:
            return("TIMER");

         case FTS_EVENT_SYMBOL_CHANGED:
            return("SYMBOL_CHANGED");

         case FTS_EVENT_TIMEFRAME_CHANGED:
            return("TIMEFRAME_CHANGED");

         case FTS_EVENT_CONFIGURATION_CHANGED:
            return("CONFIGURATION_CHANGED");

         case FTS_EVENT_MODULE_INITIALIZED:
            return("MODULE_INITIALIZED");

         case FTS_EVENT_MODULE_STARTED:
            return("MODULE_STARTED");

         case FTS_EVENT_MODULE_STOPPED:
            return("MODULE_STOPPED");

         case FTS_EVENT_MODULE_FAILED:
            return("MODULE_FAILED");

         case FTS_EVENT_HEALTH_WARNING:
            return("HEALTH_WARNING");

         case FTS_EVENT_ERROR_RAISED:
            return("ERROR_RAISED");

         case FTS_EVENT_PERFORMANCE_WARNING:
            return("PERFORMANCE_WARNING");

         case FTS_EVENT_CUSTOM:
            return("CUSTOM");

         case FTS_EVENT_STRUCTURE_COMMITTED:
            return("STRUCTURE_COMMITTED");

         case FTS_EVENT_LIQUIDITY_COMMITTED:
            return("LIQUIDITY_COMMITTED");

         case FTS_EVENT_LIQUIDITY_INVALIDATED:
            return("LIQUIDITY_INVALIDATED");

         case FTS_EVENT_ORDER_BLOCK_COMMITTED:
            return("ORDER_BLOCK_COMMITTED");

         case FTS_EVENT_ORDER_BLOCK_MITIGATED:
            return("ORDER_BLOCK_MITIGATED");

         case FTS_EVENT_ORDER_BLOCK_INVALIDATED:
            return("ORDER_BLOCK_INVALIDATED");

         case FTS_EVENT_ORDER_BLOCK_CONSUMED:
            return("ORDER_BLOCK_CONSUMED");

         case FTS_EVENT_FVG_COMMITTED:
            return("FVG_COMMITTED");

         case FTS_EVENT_FVG_FILLED:
            return("FVG_FILLED");

         case FTS_EVENT_FVG_INVALIDATED:
            return("FVG_INVALIDATED");

         case FTS_EVENT_CONTEXT_RANGE_COMMITTED:
            return("CONTEXT_RANGE_COMMITTED");

         case FTS_EVENT_PREVIOUS_LEVELS_COMMITTED:
            return("PREVIOUS_LEVELS_COMMITTED");

         case FTS_EVENT_MARKET_CONTEXT_RANGE_COMMITTED:
            return("MARKET_CONTEXT_RANGE_COMMITTED");

         case FTS_EVENT_NONE:
            return("NONE");
        }

      return("UNKNOWN");
     }

   //+------------------------------------------------------------------+
   //| Find subscriber index by name.                                  |
   //+------------------------------------------------------------------+
   int FindSubscriberIndex(
      const string subscriber_name)
     {
      for(int i = 0;
          i < m_subscriber_count;
          i++)
        {
         if(m_subscriber_names[i] ==
            subscriber_name)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find exact subscription.                                        |
   //+------------------------------------------------------------------+
   int FindSubscriptionIndex(
      const string              subscriber_name,
      const ENUM_FTS_EVENT_TYPE event_type)
     {
      for(int i = 0;
          i < m_subscription_count;
          i++)
        {
         if(m_subscriptions[i].subscriber_name ==
               subscriber_name &&
            m_subscriptions[i].event_type ==
               event_type)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Count enabled subscriptions.                                    |
   //+------------------------------------------------------------------+
   int ActiveSubscriptionCount()
     {
      int count = 0;

      for(int i = 0;
          i < m_subscription_count;
          i++)
        {
         if(m_subscriptions[i].enabled)
            count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Assign event sequence and timestamps.                           |
   //+------------------------------------------------------------------+
   void PrepareEvent(SFTSEvent &event)
     {
      if(event.sequence_id == 0)
        {
         m_sequence++;
         event.sequence_id = m_sequence;
        }

      if(event.timestamp <= 0)
         event.timestamp = SafeCurrentTime();

      if(event.microsecond_timestamp == 0)
         event.microsecond_timestamp =
            GetMicrosecondCount();

      if(StringLen(event.symbol) == 0)
         event.symbol = _Symbol;

      if(event.timeframe == PERIOD_CURRENT)
         event.timeframe =
            (ENUM_TIMEFRAMES)_Period;
     }

   //+------------------------------------------------------------------+
   //| Report subscriber failure.                                      |
   //+------------------------------------------------------------------+
   void ReportSubscriberFailure(
      const string    subscriber_name,
      SFTSEvent      &event,
      const string    error_message)
     {
      if(m_config.log_subscriber_failures &&
         m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_GENERAL,
            "EventBus",
            StringFormat(
               "Event subscriber failure: subscriber=%s event=%s sequence=%I64u error=%s",
               subscriber_name,
               EventTypeToString(event.type),
               event.sequence_id,
               error_message),
            0);
        }

      if(m_error_handler != NULL)
        {
         SFTSErrorContext context;
         context.Reset();

         context.module         = "EventBus";
         context.operation      = "DispatchToSubscriber";
         context.symbol         = event.symbol;
         context.timeframe      = event.timeframe;
         context.source         = FTS_ERROR_SOURCE_INTERNAL;
         context.timestamp      = SafeCurrentTime();
         context.attempt_number = 0;
         context.details        =
            StringFormat(
               "Subscriber '%s' failed handling event '%s': %s",
               subscriber_name,
               EventTypeToString(event.type),
               error_message);

         SFTSErrorRecord record;

         m_error_handler.ProcessError(
            1,
            "Event subscriber dispatch failed.",
            context,
            record);
        }
     }

   //+------------------------------------------------------------------+
   //| Sort matching subscription indices by priority and order.       |
   //+------------------------------------------------------------------+
   void SortSubscriptionIndices(
      int &indices[],
      const int count)
     {
      for(int i = 0;
          i < count - 1;
          i++)
        {
         for(int j = i + 1;
             j < count;
             j++)
           {
            const int left_index =
               indices[i];

            const int right_index =
               indices[j];

            bool swap_required = false;

            if(m_subscriptions[right_index]
                  .subscriber_priority <
               m_subscriptions[left_index]
                  .subscriber_priority)
              {
               swap_required = true;
              }
            else if(
               m_subscriptions[right_index]
                  .subscriber_priority ==
               m_subscriptions[left_index]
                  .subscriber_priority &&
               m_subscriptions[right_index]
                  .registration_order <
               m_subscriptions[left_index]
                  .registration_order)
              {
               swap_required = true;
              }

            if(swap_required)
              {
               const int temporary =
                  indices[i];

               indices[i] =
                  indices[j];

               indices[j] =
                  temporary;
              }
           }
        }
     }

   //+------------------------------------------------------------------+
   //| Dispatch event synchronously.                                   |
   //+------------------------------------------------------------------+
   bool DispatchSynchronously(
      SFTSEvent &event,
      string    &error_message)
     {
      error_message = "";

      int matching_indices[];
      int matching_count = 0;

      ArrayResize(
         matching_indices,
         m_subscription_count);

      for(int i = 0;
          i < m_subscription_count;
          i++)
        {
         if(!m_subscriptions[i].enabled)
            continue;

         if(m_subscriptions[i].event_type !=
            event.type)
            continue;

         matching_indices[matching_count] = i;
         matching_count++;
        }

      if(matching_count == 0)
         return(true);

      ArrayResize(
         matching_indices,
         matching_count);

      SortSubscriptionIndices(
         matching_indices,
         matching_count);

      bool all_succeeded = true;

      for(int match_index = 0;
          match_index < matching_count;
          match_index++)
        {
         const int subscription_index =
            matching_indices[match_index];

         const string subscriber_name =
            m_subscriptions[subscription_index]
               .subscriber_name;

         const int subscriber_index =
            FindSubscriberIndex(
               subscriber_name);

         if(subscriber_index < 0 ||
            m_subscribers[subscriber_index] == NULL)
           {
            all_succeeded = false;
            m_failed_deliveries++;
            m_subscriber_delivery_attempts++;

            if(StringLen(error_message) == 0)
              {
               error_message =
                  StringFormat(
                     "Subscriber '%s' is unavailable.",
                     subscriber_name);
              }

            ReportSubscriberFailure(
               subscriber_name,
               event,
               "Subscriber is unavailable.");

            if(m_config
                  .stop_dispatch_on_subscriber_failure)
               break;

            continue;
           }

         m_subscriber_delivery_attempts++;

         m_subscriber_statistics[
            subscriber_index].received_events++;

         m_subscriber_statistics[
            subscriber_index].last_delivery_time =
               SafeCurrentTime();

         string subscriber_error = "";

         const bool delivered =
            m_subscribers[subscriber_index]
               .OnEvent(
                  event,
                  subscriber_error);

         if(delivered)
           {
            m_successful_deliveries++;

            m_subscriber_statistics[
               subscriber_index]
                  .successful_deliveries++;

            m_subscriber_statistics[
               subscriber_index]
                  .last_error = "";
           }
         else
           {
            all_succeeded = false;
            m_failed_deliveries++;

            m_subscriber_statistics[
               subscriber_index]
                  .failed_deliveries++;

            if(StringLen(subscriber_error) == 0)
              {
               subscriber_error =
                  "Subscriber returned false without an error message.";
              }

            m_subscriber_statistics[
               subscriber_index]
                  .last_error =
                     subscriber_error;

            if(StringLen(error_message) == 0)
              {
               error_message =
                  StringFormat(
                     "Subscriber '%s' failed: %s",
                     subscriber_name,
                     subscriber_error);
              }

            ReportSubscriberFailure(
               subscriber_name,
               event,
               subscriber_error);

            if(m_config
                  .stop_dispatch_on_subscriber_failure)
               break;
           }
        }

      return(all_succeeded);
     }

   //+------------------------------------------------------------------+
   //| Write one publication log.                                      |
   //+------------------------------------------------------------------+
   void LogPublication(
      SFTSEvent &event,
      const bool succeeded)
     {
      if(!m_config.log_event_publication ||
         m_logger == NULL)
         return;

      m_logger.Info(
         FTS_CATEGORY_GENERAL,
         "EventBus",
         StringFormat(
            "Event published: type=%s sequence=%I64u source=%s mode=%d success=%s",
            EventTypeToString(event.type),
            event.sequence_id,
            event.source,
            (int)event.dispatch_mode,
            succeeded ? "true" : "false"));
     }

public:
                     CFTSEventBus()
     {
      m_logger              = NULL;
      m_error_handler       = NULL;
      m_performance_monitor = NULL;

      m_subscriber_count   = 0;
      m_subscription_count = 0;

      m_queue_head  = 0;
      m_queue_tail  = 0;
      m_queue_count = 0;

      m_sequence              = 0;
      m_registration_sequence = 0;

      m_published_events             = 0;
      m_queued_event_count           = 0;
      m_processed_queued_events      = 0;
      m_rejected_events              = 0;
      m_queue_overflow_count         = 0;
      m_subscriber_delivery_attempts = 0;
      m_successful_deliveries        = 0;
      m_failed_deliveries            = 0;
      m_publication_cycles           = 0;
      m_queue_processing_cycles      = 0;

      m_start_time       = 0;
      m_last_publish_time= 0;

      m_initialized = false;
      m_dispatching  = false;
      m_structure_fingerprint_count=0;
      m_liquidity_fingerprint_count=0;
      m_order_block_fingerprint_count=0;
      m_context_fingerprint_count=0;

      for(int index=0;index<FTS_MAX_EVENT_QUEUE;index++)
        {
         m_structure_fingerprints[index]="";
         m_liquidity_fingerprints[index]="";
         m_order_block_fingerprints[index]="";
         m_context_fingerprints[index]="";
        }

      m_config.SetDefaults();

      for(int i = 0;
          i < FTS_MAX_EVENT_SUBSCRIBERS;
          i++)
        {
         m_subscribers[i]      = NULL;
         m_subscriber_names[i] = "";
         m_subscriber_statistics[i].Reset();
        }

      for(int i = 0;
          i < FTS_MAX_EVENT_SUBSCRIPTIONS;
          i++)
        {
         m_subscriptions[i].Reset();
        }

      for(int i = 0;
          i < FTS_MAX_EVENT_QUEUE;
          i++)
        {
         m_queue[i].Reset();
        }
     }

   //+------------------------------------------------------------------+
   //| Initialize Event Bus.                                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSEventBusConfig    &configuration,
      CFTSLogger            *logger,
      CFTSErrorHandler      *error_handler,
      CFTSPerformanceMonitor *performance_monitor,
      string                &error_message)
     {
      error_message = "";

      if(m_initialized)
        {
         error_message =
            "Event Bus is already initialized.";

         return(false);
        }

      if(!configuration.Validate(error_message))
         return(false);

      m_config              = configuration;
      m_logger              = logger;
      m_error_handler       = error_handler;
      m_performance_monitor = performance_monitor;

      m_subscriber_count   = 0;
      m_subscription_count = 0;

      m_queue_head  = 0;
      m_queue_tail  = 0;
      m_queue_count = 0;

      m_sequence               = 0;
      m_registration_sequence  = 0;

      m_published_events             = 0;
      m_queued_event_count           = 0;
      m_processed_queued_events      = 0;
      m_rejected_events              = 0;
      m_queue_overflow_count         = 0;
      m_subscriber_delivery_attempts = 0;
      m_successful_deliveries        = 0;
      m_failed_deliveries            = 0;
      m_publication_cycles           = 0;
      m_queue_processing_cycles      = 0;

      m_start_time        = SafeCurrentTime();
      m_last_publish_time = 0;

      m_dispatching = false;
      m_structure_fingerprint_count=0;
      m_liquidity_fingerprint_count=0;
      m_order_block_fingerprint_count=0;
      m_context_fingerprint_count=0;

      for(int index=0;index<FTS_MAX_EVENT_QUEUE;index++)
        {
         m_structure_fingerprints[index]="";
         m_liquidity_fingerprints[index]="";
         m_order_block_fingerprints[index]="";
         m_context_fingerprints[index]="";
        }

      for(int i = 0;
          i < FTS_MAX_EVENT_SUBSCRIBERS;
          i++)
        {
         m_subscribers[i]      = NULL;
         m_subscriber_names[i] = "";
         m_subscriber_statistics[i].Reset();
        }

      for(int i = 0;
          i < FTS_MAX_EVENT_SUBSCRIPTIONS;
          i++)
        {
         m_subscriptions[i].Reset();
        }

      for(int i = 0;
          i < FTS_MAX_EVENT_QUEUE;
          i++)
        {
         m_queue[i].Reset();
        }

      if(m_config.enable_performance_metrics &&
         m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "EventBus.Publish",
            "EventBus",
            m_config.dispatch_threshold_microseconds);

         m_performance_monitor.RegisterMetric(
            "EventBus.ProcessQueue",
            "EventBus",
            m_config.dispatch_threshold_microseconds);
        }

      m_initialized = true;

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "EventBus",
            StringFormat(
               "Event Bus initialized: subscribers=%d subscriptions=%d queue=%d",
               m_config.maximum_subscribers,
               m_config.maximum_subscriptions,
               m_config.maximum_queue_size));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down Event Bus and erase all runtime ownership.            |
   //|                                                                  |
   //| This method is intentionally idempotent. It clears subscribers,  |
   //| subscriptions, queued events, deduplication fingerprints,        |
   //| sequence counters, queue indices, statistics and dependency      |
   //| pointers even when the bus is already marked uninitialized.      |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      // Log before dependency pointers and counters are cleared.
      if(m_initialized &&
         m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "EventBus",
            StringFormat(
               "Event Bus shutdown: %s",
               SummaryText()));
        }

      // Close publication and dispatch authority first.
      m_initialized = false;
      m_dispatching = false;

      // Release all externally owned subscriber references.
      for(int index=0;
          index<FTS_MAX_EVENT_SUBSCRIBERS;
          index++)
        {
         m_subscribers[index]=NULL;
         m_subscriber_names[index]="";
         m_subscriber_statistics[index].Reset();
        }

      m_subscriber_count=0;

      // Remove every subscription descriptor.
      for(int index=0;
          index<FTS_MAX_EVENT_SUBSCRIPTIONS;
          index++)
        {
         m_subscriptions[index].Reset();
        }

      m_subscription_count=0;

      // Erase queued event payloads and reset ring-buffer ownership.
      for(int index=0;
          index<FTS_MAX_EVENT_QUEUE;
          index++)
        {
         m_queue[index].Reset();

         m_structure_fingerprints[index]="";
         m_liquidity_fingerprints[index]="";
         m_order_block_fingerprints[index]="";
         m_context_fingerprints[index]="";
        }

      m_queue_head=0;
      m_queue_tail=0;
      m_queue_count=0;

      // Reset event and registration identities so a parameter-change
      // restart begins from a deterministic constructor-equivalent state.
      m_sequence=0;
      m_registration_sequence=0;

      // Clear deduplication cache ownership.
      m_structure_fingerprint_count=0;
      m_liquidity_fingerprint_count=0;
      m_order_block_fingerprint_count=0;
      m_context_fingerprint_count=0;

      // Reset aggregate runtime counters and timestamps.
      m_published_events=0;
      m_queued_event_count=0;
      m_processed_queued_events=0;
      m_rejected_events=0;
      m_queue_overflow_count=0;
      m_subscriber_delivery_attempts=0;
      m_successful_deliveries=0;
      m_failed_deliveries=0;
      m_publication_cycles=0;
      m_queue_processing_cycles=0;

      m_start_time=0;
      m_last_publish_time=0;

      // Release non-owned infrastructure dependencies last.
      m_logger=NULL;
      m_error_handler=NULL;
      m_performance_monitor=NULL;

      // Restore a clean reusable configuration baseline.
      m_config.SetDefaults();
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Register externally owned subscriber.                           |
   //+------------------------------------------------------------------+
   bool RegisterSubscriber(
      CFTSEventSubscriber *subscriber,
      string              &error_message)
     {
      error_message = "";

      if(!m_initialized ||
         !m_config.enabled)
        {
         error_message =
            "Event Bus is not initialized or is disabled.";

         return(false);
        }

      if(subscriber == NULL)
        {
         error_message =
            "Cannot register a null subscriber.";

         return(false);
        }

      if(m_subscriber_count >=
         m_config.maximum_subscribers)
        {
         error_message =
            "Subscriber capacity has been reached.";

         return(false);
        }

      const string subscriber_name =
         subscriber.SubscriberName();

      if(StringLen(subscriber_name) == 0)
        {
         error_message =
            "Subscriber name cannot be empty.";

         return(false);
        }

      if(FindSubscriberIndex(
            subscriber_name) >= 0)
        {
         error_message =
            StringFormat(
               "Subscriber '%s' is already registered.",
               subscriber_name);

         return(false);
        }

      const int index =
         m_subscriber_count;

      m_subscribers[index] =
         subscriber;

      m_subscriber_names[index] =
         subscriber_name;

      m_subscriber_statistics[index].Reset();

      m_subscriber_statistics[index]
         .subscriber_name =
            subscriber_name;

      m_subscriber_count++;

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "EventBus",
            StringFormat(
               "Subscriber registered: name=%s",
               subscriber_name));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Unregister subscriber and all subscriptions.                    |
   //+------------------------------------------------------------------+
   bool UnregisterSubscriber(
      const string subscriber_name,
      string      &error_message)
     {
      error_message = "";

      if(m_dispatching)
        {
         error_message =
            "Subscribers cannot be unregistered during dispatch.";

         return(false);
        }

      const int subscriber_index =
         FindSubscriberIndex(
            subscriber_name);

      if(subscriber_index < 0)
        {
         error_message =
            StringFormat(
               "Subscriber '%s' is not registered.",
               subscriber_name);

         return(false);
        }

      for(int i =
             m_subscription_count - 1;
          i >= 0;
          i--)
        {
         if(m_subscriptions[i]
               .subscriber_name !=
            subscriber_name)
            continue;

         for(int move = i;
             move <
                m_subscription_count - 1;
             move++)
           {
            m_subscriptions[move] =
               m_subscriptions[move + 1];
           }

         m_subscriptions[
            m_subscription_count - 1]
               .Reset();

         m_subscription_count--;
        }

      for(int i = subscriber_index;
          i < m_subscriber_count - 1;
          i++)
        {
         m_subscribers[i] =
            m_subscribers[i + 1];

         m_subscriber_names[i] =
            m_subscriber_names[i + 1];

         m_subscriber_statistics[i] =
            m_subscriber_statistics[i + 1];
        }

      m_subscribers[
         m_subscriber_count - 1] = NULL;

      m_subscriber_names[
         m_subscriber_count - 1] = "";

      m_subscriber_statistics[
         m_subscriber_count - 1]
            .Reset();

      m_subscriber_count--;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Subscribe a registered subscriber to one event type.            |
   //+------------------------------------------------------------------+
   bool Subscribe(
      const string              subscriber_name,
      const ENUM_FTS_EVENT_TYPE event_type,
      const int                 subscriber_priority,
      string                   &error_message)
     {
      error_message = "";

      if(!m_initialized ||
         !m_config.enabled)
        {
         error_message =
            "Event Bus is not initialized or is disabled.";

         return(false);
        }

      if(event_type == FTS_EVENT_NONE)
        {
         error_message =
            "Cannot subscribe to FTS_EVENT_NONE.";

         return(false);
        }

      if(subscriber_priority < 0 ||
         subscriber_priority > 1000000)
        {
         error_message =
            "Subscriber priority must be between 0 and 1000000.";

         return(false);
        }

      if(FindSubscriberIndex(
            subscriber_name) < 0)
        {
         error_message =
            StringFormat(
               "Subscriber '%s' is not registered.",
               subscriber_name);

         return(false);
        }

      if(FindSubscriptionIndex(
            subscriber_name,
            event_type) >= 0)
        {
         error_message =
            StringFormat(
               "Subscriber '%s' is already subscribed to event '%s'.",
               subscriber_name,
               EventTypeToString(event_type));

         return(false);
        }

      if(m_subscription_count >=
         m_config.maximum_subscriptions)
        {
         error_message =
            "Subscription capacity has been reached.";

         return(false);
        }

      const int index =
         m_subscription_count;

      m_registration_sequence++;

      m_subscriptions[index].Reset();

      m_subscriptions[index].subscriber_name =
         subscriber_name;

      m_subscriptions[index].event_type =
         event_type;

      m_subscriptions[index].subscriber_priority =
         subscriber_priority;

      m_subscriptions[index].registration_order =
         m_registration_sequence;

      m_subscriptions[index].enabled =
         true;

      m_subscription_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Remove one exact subscription.                                  |
   //+------------------------------------------------------------------+
   bool Unsubscribe(
      const string              subscriber_name,
      const ENUM_FTS_EVENT_TYPE event_type,
      string                   &error_message)
     {
      error_message = "";

      if(m_dispatching)
        {
         error_message =
            "Subscriptions cannot be removed during dispatch.";

         return(false);
        }

      const int index =
         FindSubscriptionIndex(
            subscriber_name,
            event_type);

      if(index < 0)
        {
         error_message =
            "Subscription does not exist.";

         return(false);
        }

      for(int i = index;
          i < m_subscription_count - 1;
          i++)
        {
         m_subscriptions[i] =
            m_subscriptions[i + 1];
        }

      m_subscriptions[
         m_subscription_count - 1]
            .Reset();

      m_subscription_count--;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Enable or disable one subscription.                             |
   //+------------------------------------------------------------------+
   bool SetSubscriptionEnabled(
      const string              subscriber_name,
      const ENUM_FTS_EVENT_TYPE event_type,
      const bool                enabled)
     {
      const int index =
         FindSubscriptionIndex(
            subscriber_name,
            event_type);

      if(index < 0)
         return(false);

      m_subscriptions[index].enabled =
         enabled;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Publish event according to its dispatch mode.                   |
   //+------------------------------------------------------------------+
   bool Publish(
      SFTSEvent &event,
      string    &error_message)
     {
      error_message = "";

      if(!m_initialized ||
         !m_config.enabled)
        {
         error_message =
            "Event Bus is not initialized or is disabled.";

         m_rejected_events++;
         return(false);
        }

      if(!event.IsValid())
        {
         error_message =
            "Event is invalid.";

         m_rejected_events++;
         return(false);
        }

      PrepareEvent(event);

      if(event.dispatch_mode ==
         FTS_EVENT_DISPATCH_QUEUED)
        {
         return(QueueEvent(
            event,
            error_message));
        }

      const ulong start_microseconds =
         GetMicrosecondCount();

      m_publication_cycles++;
      m_dispatching = true;

      const bool succeeded =
         DispatchSynchronously(
            event,
            error_message);

      m_dispatching = false;

      m_published_events++;
      m_last_publish_time =
         SafeCurrentTime();

      if(m_config.enable_performance_metrics &&
         m_performance_monitor != NULL)
        {
         const ulong elapsed =
            GetMicrosecondCount() -
            start_microseconds;

         m_performance_monitor.Record(
            "EventBus.Publish",
            elapsed,
            succeeded);
        }

      LogPublication(
         event,
         succeeded);

      return(succeeded);
     }

   //+------------------------------------------------------------------+
   //| Enqueue one event.                                              |
   //+------------------------------------------------------------------+
   bool QueueEvent(
      SFTSEvent &event,
      string    &error_message)
     {
      error_message = "";

      if(!m_initialized ||
         !m_config.enabled)
        {
         error_message =
            "Event Bus is not initialized or is disabled.";

         m_rejected_events++;
         return(false);
        }

      if(!m_config.enable_queue)
        {
         error_message =
            "Event queue is disabled.";

         m_rejected_events++;
         return(false);
        }

      if(!event.IsValid())
        {
         error_message =
            "Queued event is invalid.";

         m_rejected_events++;
         return(false);
        }

      if(m_queue_count >=
         m_config.maximum_queue_size)
        {
         error_message =
            "Event queue capacity has been reached.";

         m_queue_overflow_count++;
         m_rejected_events++;
         return(false);
        }

      PrepareEvent(event);

      event.dispatch_mode =
         FTS_EVENT_DISPATCH_SYNCHRONOUS;

      m_queue[m_queue_tail] =
         event;

      m_queue_tail++;

      if(m_queue_tail >=
         m_config.maximum_queue_size)
        {
         m_queue_tail = 0;
        }

      m_queue_count++;
      m_queued_event_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Process bounded number of queued events.                        |
   //+------------------------------------------------------------------+
   bool ProcessQueue(
      string &error_message)
     {
      error_message = "";

      if(!m_initialized ||
         !m_config.enabled)
        {
         error_message =
            "Event Bus is not initialized or is disabled.";

         return(false);
        }

      if(!m_config.enable_queue)
        {
         error_message =
            "Event queue is disabled.";

         return(false);
        }

      if(m_dispatching)
        {
         error_message =
            "Queue cannot be processed during active dispatch.";

         return(false);
        }

      const ulong start_microseconds =
         GetMicrosecondCount();

      m_queue_processing_cycles++;

      int processed = 0;
      bool all_succeeded = true;

      while(m_queue_count > 0 &&
            processed <
               m_config
                  .maximum_events_per_queue_cycle)
        {
         SFTSEvent event =
            m_queue[m_queue_head];

         m_queue[m_queue_head].Reset();

         m_queue_head++;

         if(m_queue_head >=
            m_config.maximum_queue_size)
           {
            m_queue_head = 0;
           }

         m_queue_count--;

         string publish_error = "";

         const bool published =
            Publish(
               event,
               publish_error);

         if(!published)
           {
            all_succeeded = false;

            if(StringLen(error_message) == 0)
               error_message =
                  publish_error;

            if(m_config
                  .stop_dispatch_on_subscriber_failure)
               break;
           }

         m_processed_queued_events++;
         processed++;
        }

      if(m_config.enable_performance_metrics &&
         m_performance_monitor != NULL)
        {
         const ulong elapsed =
            GetMicrosecondCount() -
            start_microseconds;

         m_performance_monitor.Record(
            "EventBus.ProcessQueue",
            elapsed,
            all_succeeded);
        }

      return(all_succeeded);
     }

   //+------------------------------------------------------------------+
   //| Clear all queued events.                                        |
   //+------------------------------------------------------------------+
   void ClearQueue()
     {
      for(int i = 0;
          i < FTS_MAX_EVENT_QUEUE;
          i++)
        {
         m_queue[i].Reset();
        }

      m_queue_head  = 0;
      m_queue_tail  = 0;
      m_queue_count = 0;
     }

   //+------------------------------------------------------------------+
   //| Retrieve subscriber statistics.                                |
   //+------------------------------------------------------------------+
   bool GetSubscriberStatistics(
      const string               subscriber_name,
      SFTSSubscriberStatistics &statistics)
     {
      statistics.Reset();

      const int index =
         FindSubscriberIndex(
            subscriber_name);

      if(index < 0)
         return(false);

      statistics =
         m_subscriber_statistics[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build aggregate Event Bus statistics.                           |
   //+------------------------------------------------------------------+
   SFTSEventBusStatistics Statistics()
     {
      SFTSEventBusStatistics statistics;
      statistics.Reset();

      statistics.registered_subscribers =
         m_subscriber_count;

      statistics.active_subscriptions =
         ActiveSubscriptionCount();

      statistics.queued_events =
         m_queue_count;

      statistics.published_events =
         m_published_events;

      statistics.queued_event_count =
         m_queued_event_count;

      statistics.processed_queued_events =
         m_processed_queued_events;

      statistics.rejected_events =
         m_rejected_events;

      statistics.queue_overflow_count =
         m_queue_overflow_count;

      statistics.subscriber_delivery_attempts =
         m_subscriber_delivery_attempts;

      statistics.successful_deliveries =
         m_successful_deliveries;

      statistics.failed_deliveries =
         m_failed_deliveries;

      statistics.publication_cycles =
         m_publication_cycles;

      statistics.queue_processing_cycles =
         m_queue_processing_cycles;

      statistics.start_time =
         m_start_time;

      statistics.last_publish_time =
         m_last_publish_time;

      statistics.snapshot_time =
         SafeCurrentTime();

      return(statistics);
     }

   //+------------------------------------------------------------------+
   //| Return readable Event Bus summary.                              |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      SFTSEventBusStatistics statistics =
         Statistics();

      return(StringFormat(
         "subscribers=%d subscriptions=%d queued=%d published=%I64u enqueued=%I64u processed_queue=%I64u rejected=%I64u queue_overflow=%I64u delivery_attempts=%I64u success=%I64u failure=%I64u success_rate=%.2f%% publish_cycles=%I64u queue_cycles=%I64u",
         statistics.registered_subscribers,
         statistics.active_subscriptions,
         statistics.queued_events,
         statistics.published_events,
         statistics.queued_event_count,
         statistics.processed_queued_events,
         statistics.rejected_events,
         statistics.queue_overflow_count,
         statistics.subscriber_delivery_attempts,
         statistics.successful_deliveries,
         statistics.failed_deliveries,
         statistics.DeliverySuccessRatePercent(),
         statistics.publication_cycles,
         statistics.queue_processing_cycles));
     }

   //+------------------------------------------------------------------+
   //| Return current queue size.                                      |
   //+------------------------------------------------------------------+
   int QueueSize()
     {
      return(m_queue_count);
     }

   //+------------------------------------------------------------------+
   //| Return subscriber count.                                        |
   //+------------------------------------------------------------------+
   int SubscriberCount()
     {
      return(m_subscriber_count);
     }

   //+------------------------------------------------------------------+
   //| Return subscription count.                                      |
   //+------------------------------------------------------------------+
   int SubscriptionCount()
     {
      return(m_subscription_count);
     }


   //+------------------------------------------------------------------+
   //| Publish an immutable committed structure event exactly once.    |
   //+------------------------------------------------------------------+
   bool PublishCommittedStructureEvent(
      const string fingerprint,
      SFTSEvent &event,
      bool &duplicate_suppressed,
      string &error_message)
     {
      duplicate_suppressed=false;
      error_message="";

      if(!m_initialized)
        {
         error_message="Event Bus is not initialized.";
         return(false);
        }

      if(StringLen(fingerprint)==0 ||
         StringLen(fingerprint)>FTS_MAX_EVENT_STRING_PAYLOAD)
        {
         error_message="Committed structure-event fingerprint is invalid.";
         return(false);
        }

      for(int index=0;
          index<m_structure_fingerprint_count;
          index++)
        {
         if(m_structure_fingerprints[index]==fingerprint)
           {
            duplicate_suppressed=true;
            return(true);
           }
        }

      event.type=FTS_EVENT_STRUCTURE_COMMITTED;
      event.text_value_1=fingerprint;

      if(!Publish(event,error_message))
         return(false);

      if(m_structure_fingerprint_count<FTS_MAX_EVENT_QUEUE)
        {
         m_structure_fingerprints[m_structure_fingerprint_count]=
            fingerprint;
         m_structure_fingerprint_count++;
        }
      else
        {
         for(int index=1;index<FTS_MAX_EVENT_QUEUE;index++)
            m_structure_fingerprints[index-1]=
               m_structure_fingerprints[index];

         m_structure_fingerprints[FTS_MAX_EVENT_QUEUE-1]=
            fingerprint;
        }

      return(true);
     }



   bool PublishCommittedLiquidityEvent(
      const string fingerprint,
      const bool invalidation,
      SFTSEvent &event,
      bool &duplicate_suppressed,
      string &error_message)
     {
      duplicate_suppressed=false;
      error_message="";

      if(!m_initialized)
        {
         error_message="Event Bus is not initialized.";
         return(false);
        }

      if(StringLen(fingerprint)==0 ||
         StringLen(fingerprint)>FTS_MAX_EVENT_STRING_PAYLOAD)
        {
         error_message=
            "Committed Liquidity-event fingerprint is invalid.";
         return(false);
        }

      for(int index=0;
          index<m_liquidity_fingerprint_count;
          index++)
        {
         if(m_liquidity_fingerprints[index]==fingerprint)
           {
            duplicate_suppressed=true;
            return(true);
           }
        }

      event.type=
         invalidation ?
         FTS_EVENT_LIQUIDITY_INVALIDATED :
         FTS_EVENT_LIQUIDITY_COMMITTED;

      event.text_value_1=fingerprint;

      if(!Publish(event,error_message))
         return(false);

      if(m_liquidity_fingerprint_count<FTS_MAX_EVENT_QUEUE)
        {
         m_liquidity_fingerprints[
            m_liquidity_fingerprint_count]=fingerprint;
         m_liquidity_fingerprint_count++;
        }
      else
        {
         for(int index=1;
             index<FTS_MAX_EVENT_QUEUE;
             index++)
            m_liquidity_fingerprints[index-1]=
               m_liquidity_fingerprints[index];

         m_liquidity_fingerprints[
            FTS_MAX_EVENT_QUEUE-1]=fingerprint;
        }

      return(true);
     }



   bool PublishCommittedOrderBlockEvent(
      const string fingerprint,
      const int lifecycle_event_type,
      SFTSEvent &event,
      bool &duplicate_suppressed,
      string &error_message)
     {
      duplicate_suppressed=false;
      error_message="";

      if(!m_initialized)
        {
         error_message="Event Bus is not initialized.";
         return(false);
        }

      if(StringLen(fingerprint)==0 ||
         StringLen(fingerprint)>FTS_MAX_EVENT_STRING_PAYLOAD)
        {
         error_message="Committed Order Block fingerprint is invalid.";
         return(false);
        }

      for(int index=0;index<m_order_block_fingerprint_count;index++)
        {
         if(m_order_block_fingerprints[index]==fingerprint)
           {
            duplicate_suppressed=true;
            return(true);
           }
        }

      if(lifecycle_event_type==5 || lifecycle_event_type==6)
         event.type=FTS_EVENT_ORDER_BLOCK_MITIGATED;
      else if(lifecycle_event_type==7 || lifecycle_event_type==9)
         event.type=FTS_EVENT_ORDER_BLOCK_INVALIDATED;
      else if(lifecycle_event_type==8)
         event.type=FTS_EVENT_ORDER_BLOCK_CONSUMED;
      else
         event.type=FTS_EVENT_ORDER_BLOCK_COMMITTED;

      event.text_value_1=fingerprint;

      if(!Publish(event,error_message))
         return(false);

      if(m_order_block_fingerprint_count<FTS_MAX_EVENT_QUEUE)
        {
         m_order_block_fingerprints[m_order_block_fingerprint_count]=fingerprint;
         m_order_block_fingerprint_count++;
        }
      else
        {
         for(int index=1;index<FTS_MAX_EVENT_QUEUE;index++)
            m_order_block_fingerprints[index-1]=
               m_order_block_fingerprints[index];

         m_order_block_fingerprints[FTS_MAX_EVENT_QUEUE-1]=fingerprint;
        }

      return(true);
     }


   //+------------------------------------------------------------------+
   //| Publish a committed Part 6G context event exactly once.       |
   //+------------------------------------------------------------------+
   bool PublishCommittedContextEvent(
      const string fingerprint,
      const ENUM_FTS_EVENT_TYPE event_type,
      SFTSEvent &event,
      bool &duplicate_suppressed,
      string &error_message)
     {
      duplicate_suppressed=false;
      error_message="";

      if(!m_initialized)
        {
         error_message="Event Bus is not initialized.";
         return(false);
        }

      if(event_type!=FTS_EVENT_FVG_COMMITTED &&
         event_type!=FTS_EVENT_FVG_FILLED &&
         event_type!=FTS_EVENT_FVG_INVALIDATED &&
         event_type!=FTS_EVENT_CONTEXT_RANGE_COMMITTED &&
         event_type!=FTS_EVENT_PREVIOUS_LEVELS_COMMITTED &&
         event_type!=FTS_EVENT_MARKET_CONTEXT_RANGE_COMMITTED)
        {
         error_message=
            "Part 6G context event type is invalid.";
         return(false);
        }

      if(StringLen(fingerprint)==0 ||
         StringLen(fingerprint)>
            FTS_MAX_EVENT_STRING_PAYLOAD)
        {
         error_message=
            "Part 6G context fingerprint is invalid.";
         return(false);
        }

      for(int index=0;
          index<m_context_fingerprint_count;
          index++)
        {
         if(m_context_fingerprints[index]==fingerprint)
           {
            duplicate_suppressed=true;
            return(true);
           }
        }

      event.type=event_type;
      event.text_value_1=fingerprint;

      if(!Publish(event,error_message))
         return(false);

      if(m_context_fingerprint_count<
         FTS_MAX_EVENT_QUEUE)
        {
         m_context_fingerprints[
            m_context_fingerprint_count]=fingerprint;
         m_context_fingerprint_count++;
        }
      else
        {
         for(int index=1;
             index<FTS_MAX_EVENT_QUEUE;
             index++)
            m_context_fingerprints[index-1]=
               m_context_fingerprints[index];

         m_context_fingerprints[
            FTS_MAX_EVENT_QUEUE-1]=fingerprint;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Check subscriber existence.                                     |
   //+------------------------------------------------------------------+
   bool ContainsSubscriber(
      const string subscriber_name)
     {
      return(
         FindSubscriberIndex(
            subscriber_name) >= 0);
     }

   //+------------------------------------------------------------------+
   //| Check exact subscription existence.                             |
   //+------------------------------------------------------------------+
   bool ContainsSubscription(
      const string              subscriber_name,
      const ENUM_FTS_EVENT_TYPE event_type)
     {
      return(
         FindSubscriptionIndex(
            subscriber_name,
            event_type) >= 0);
     }
  };

#endif