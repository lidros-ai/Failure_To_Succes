//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_TradeLifecycleEngine.mqh                            |
//+------------------------------------------------------------------+
#ifndef FTS_TRADE_LIFECYCLE_ENGINE_MQH
#define FTS_TRADE_LIFECYCLE_ENGINE_MQH

#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>
#include <Failure_To_Success/Core/FTS_ReconciliationResolutionJournal.mqh>

//+------------------------------------------------------------------+
//| Trade Lifecycle constants.                                       |
//+------------------------------------------------------------------+
#define FTS_MAX_TRADE_LIFECYCLES                    2000
#define FTS_MAX_TRADE_LIFECYCLE_EVENTS              8000
#define FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON   0.00000001
#define FTS_TRADE_LIFECYCLE_SUMMARY_MAX_LENGTH      1024
#define FTS_LIFECYCLE_RESOLUTION_DIRECTORY          "Failure_To_Success\\Recovery\\Resolutions"
#define FTS_LIFECYCLE_RESOLUTION_FILE               "FTS_ReconciliationResolutions.csv"

//+------------------------------------------------------------------+
//| Trade Lifecycle Engine state.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_ENGINE_STATE
  {
   FTS_TRADE_LIFECYCLE_ENGINE_UNINITIALIZED = 0,
   FTS_TRADE_LIFECYCLE_ENGINE_CONFIGURED,
   FTS_TRADE_LIFECYCLE_ENGINE_INITIALIZING,
   FTS_TRADE_LIFECYCLE_ENGINE_INITIALIZED,
   FTS_TRADE_LIFECYCLE_ENGINE_RUNNING,
   FTS_TRADE_LIFECYCLE_ENGINE_STOPPED,
   FTS_TRADE_LIFECYCLE_ENGINE_FAILED,
   FTS_TRADE_LIFECYCLE_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Canonical lifecycle state of one trade.                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_STATE
  {
   FTS_TRADE_LIFECYCLE_NONE = 0,
   FTS_TRADE_LIFECYCLE_REGISTERED,
   FTS_TRADE_LIFECYCLE_OPEN,
   FTS_TRADE_LIFECYCLE_PROTECTED,
   FTS_TRADE_LIFECYCLE_BREAK_EVEN,
   FTS_TRADE_LIFECYCLE_TRAILING,
   FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED,
   FTS_TRADE_LIFECYCLE_CLOSE_PENDING,
   FTS_TRADE_LIFECYCLE_CLOSED,
   FTS_TRADE_LIFECYCLE_RECOVERED,
   FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED,
   FTS_TRADE_LIFECYCLE_ERROR,
   FTS_TRADE_LIFECYCLE_ARCHIVED
  };

//+------------------------------------------------------------------+
//| Lifecycle event type.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_EVENT_TYPE
  {
   FTS_TRADE_LIFECYCLE_EVENT_NONE = 0,
   FTS_TRADE_LIFECYCLE_EVENT_REGISTERED,
   FTS_TRADE_LIFECYCLE_EVENT_OPEN_CONFIRMED,
   FTS_TRADE_LIFECYCLE_EVENT_PROTECTION_CONFIRMED,
   FTS_TRADE_LIFECYCLE_EVENT_BREAK_EVEN_APPLIED,
   FTS_TRADE_LIFECYCLE_EVENT_TRAILING_APPLIED,
   FTS_TRADE_LIFECYCLE_EVENT_PARTIAL_CLOSE_APPLIED,
   FTS_TRADE_LIFECYCLE_EVENT_CLOSE_REQUESTED,
   FTS_TRADE_LIFECYCLE_EVENT_CLOSE_CONFIRMED,
   FTS_TRADE_LIFECYCLE_EVENT_STOP_LOSS_CLOSED,
   FTS_TRADE_LIFECYCLE_EVENT_TAKE_PROFIT_CLOSED,
   FTS_TRADE_LIFECYCLE_EVENT_MANUAL_CLOSED,
   FTS_TRADE_LIFECYCLE_EVENT_BROKER_CLOSED,
   FTS_TRADE_LIFECYCLE_EVENT_MARGIN_CLOSED,
   FTS_TRADE_LIFECYCLE_EVENT_RECOVERED,
   FTS_TRADE_LIFECYCLE_EVENT_RECONCILIATION_REQUIRED,
   FTS_TRADE_LIFECYCLE_EVENT_RECONCILED,
   FTS_TRADE_LIFECYCLE_EVENT_ERROR,
   FTS_TRADE_LIFECYCLE_EVENT_ARCHIVED
  };

//+------------------------------------------------------------------+
//| Reason for lifecycle transition.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON
  {
   FTS_TRADE_LIFECYCLE_REASON_NONE = 0,
   FTS_TRADE_LIFECYCLE_REASON_POSITION_REGISTERED,
   FTS_TRADE_LIFECYCLE_REASON_BROKER_OPEN_CONFIRMED,
   FTS_TRADE_LIFECYCLE_REASON_STOP_PROTECTION_ACTIVE,
   FTS_TRADE_LIFECYCLE_REASON_BREAK_EVEN_ACTIVE,
   FTS_TRADE_LIFECYCLE_REASON_TRAILING_ACTIVE,
   FTS_TRADE_LIFECYCLE_REASON_PARTIAL_EXIT,
   FTS_TRADE_LIFECYCLE_REASON_FULL_CLOSE_REQUESTED,
   FTS_TRADE_LIFECYCLE_REASON_TAKE_PROFIT,
   FTS_TRADE_LIFECYCLE_REASON_STOP_LOSS,
   FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE,
   FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE,
   FTS_TRADE_LIFECYCLE_REASON_MARGIN_STOP_OUT,
   FTS_TRADE_LIFECYCLE_REASON_EMERGENCY_RISK_CLOSE,
   FTS_TRADE_LIFECYCLE_REASON_TERMINAL_RESTART,
   FTS_TRADE_LIFECYCLE_REASON_STATE_RECOVERY,
   FTS_TRADE_LIFECYCLE_REASON_BROKER_STATE_MISMATCH,
   FTS_TRADE_LIFECYCLE_REASON_POSITION_NOT_FOUND,
   FTS_TRADE_LIFECYCLE_REASON_DUPLICATE_REGISTRATION,
   FTS_TRADE_LIFECYCLE_REASON_INVALID_TRANSITION,
   FTS_TRADE_LIFECYCLE_REASON_INTERNAL_ERROR,
   FTS_TRADE_LIFECYCLE_REASON_ARCHIVE_COMPLETED
  };

//+------------------------------------------------------------------+
//| Reconciliation state.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_RECONCILIATION_STATE
  {
   FTS_TRADE_LIFECYCLE_RECONCILIATION_NONE = 0,
   FTS_TRADE_LIFECYCLE_RECONCILIATION_PENDING,
   FTS_TRADE_LIFECYCLE_RECONCILIATION_MATCHED,
   FTS_TRADE_LIFECYCLE_RECONCILIATION_BROKER_MISSING,
   FTS_TRADE_LIFECYCLE_RECONCILIATION_INTERNAL_MISSING,
   FTS_TRADE_LIFECYCLE_RECONCILIATION_CONFLICT,
   FTS_TRADE_LIFECYCLE_RECONCILIATION_RESOLVED,
   FTS_TRADE_LIFECYCLE_RECONCILIATION_FAILED
  };

//+------------------------------------------------------------------+
//| Lifecycle closure classification.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS
  {
   FTS_TRADE_LIFECYCLE_CLOSE_NONE = 0,
   FTS_TRADE_LIFECYCLE_CLOSE_TAKE_PROFIT,
   FTS_TRADE_LIFECYCLE_CLOSE_STOP_LOSS,
   FTS_TRADE_LIFECYCLE_CLOSE_MANUAL,
   FTS_TRADE_LIFECYCLE_CLOSE_BROKER,
   FTS_TRADE_LIFECYCLE_CLOSE_MARGIN,
   FTS_TRADE_LIFECYCLE_CLOSE_EMERGENCY_RISK,
   FTS_TRADE_LIFECYCLE_CLOSE_RECONCILIATION,
   FTS_TRADE_LIFECYCLE_CLOSE_UNKNOWN
  };

//+------------------------------------------------------------------+
//| Trade Lifecycle configuration.                                   |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleConfig
  {
   ulong magic_number;

   bool  reject_duplicate_registration;
   bool  reject_duplicate_events;
   bool  require_managed_position_validation;
   bool  require_broker_position_confirmation;
   bool  require_explicit_close_reason;
   bool  enforce_symbol_match;
   bool  enforce_magic_match;
   bool  publish_events;
   bool  archive_closed_lifecycles;
   bool  allow_recovery_registration;
   bool  allow_reconciliation_resolution;
   bool  log_successes;
   bool  log_rejections;
   bool  log_reconciliation;

   uint  processing_interval_milliseconds;
   uint  reconciliation_timeout_milliseconds;

   void SetDefaults()
     {
      magic_number =
         20000001;

      reject_duplicate_registration =
         true;

      reject_duplicate_events =
         true;

      require_managed_position_validation =
         true;

      require_broker_position_confirmation =
         true;

      require_explicit_close_reason =
         true;

      enforce_symbol_match =
         true;

      enforce_magic_match =
         true;

      publish_events =
         true;

      archive_closed_lifecycles =
         true;

      allow_recovery_registration =
         true;

      allow_reconciliation_resolution =
         true;

      log_successes =
         true;

      log_rejections =
         true;

      log_reconciliation =
         true;

      processing_interval_milliseconds =
         250;

      reconciliation_timeout_milliseconds =
         5000;
     }

   bool Validate(
      string &error_message)
     {
      error_message =
         "";

      if(magic_number == 0)
        {
         error_message =
            "Trade Lifecycle magic number cannot be zero.";

         return(false);
        }

      if(processing_interval_milliseconds == 0)
        {
         error_message =
            "Trade Lifecycle processing interval must be positive.";

         return(false);
        }

      if(reconciliation_timeout_milliseconds == 0)
        {
         error_message =
            "Trade Lifecycle reconciliation timeout must be positive.";

         return(false);
        }

      if(!allow_reconciliation_resolution &&
         allow_recovery_registration)
        {
         error_message =
            "Recovery registration requires reconciliation resolution permission.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Canonical lifecycle record for one trade.                        |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycle
  {
   ulong lifecycle_id;

   ulong managed_position_id;
   ulong execution_record_id;
   ulong execution_id;
   ulong candidate_id;
   ulong risk_decision_id;

   ulong position_ticket;
   ulong opening_order_ticket;
   ulong opening_deal_ticket;
   ulong closing_order_ticket;
   ulong closing_deal_ticket;

   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_POSITION_DIRECTION direction;

   ENUM_FTS_TRADE_LIFECYCLE_STATE state;
   ENUM_FTS_TRADE_LIFECYCLE_STATE previous_state;

   ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON
      latest_transition_reason;

   ENUM_FTS_TRADE_LIFECYCLE_RECONCILIATION_STATE
      reconciliation_state;

   ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class;

   double initial_volume;
   double current_volume;
   double closed_volume;

   double entry_price;
   double initial_stop_loss;
   double current_stop_loss;
   double current_take_profit;
   double close_price;

   double initial_risk_distance_price;
   double realized_profit;
   double realized_swap;
   double realized_commission;

   datetime registration_time;
   datetime broker_open_time;
   datetime latest_transition_time;
   datetime latest_broker_sync_time;
   datetime close_time;
   datetime archive_time;

   ulong transition_count;
   ulong event_count;

   bool execution_provenance_valid;
   bool broker_position_present;
   bool broker_state_confirmed;
   bool recovered;
   bool reconciliation_required;
   bool active;
   bool closed;
   bool archived;
   bool valid;

   string opening_comment;
   string closing_comment;
   string summary;
   string error_message;

   void Reset()
     {
      lifecycle_id =
         0;

      managed_position_id =
         0;

      execution_record_id =
         0;

      execution_id =
         0;

      candidate_id =
         0;

      risk_decision_id =
         0;

      position_ticket =
         0;

      opening_order_ticket =
         0;

      opening_deal_ticket =
         0;

      closing_order_ticket =
         0;

      closing_deal_ticket =
         0;

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      direction =
         FTS_POSITION_DIRECTION_NONE;

      state =
         FTS_TRADE_LIFECYCLE_NONE;

      previous_state =
         FTS_TRADE_LIFECYCLE_NONE;

      latest_transition_reason =
         FTS_TRADE_LIFECYCLE_REASON_NONE;

      reconciliation_state =
         FTS_TRADE_LIFECYCLE_RECONCILIATION_NONE;

      close_class =
         FTS_TRADE_LIFECYCLE_CLOSE_NONE;

      initial_volume =
         0.0;

      current_volume =
         0.0;

      closed_volume =
         0.0;

      entry_price =
         0.0;

      initial_stop_loss =
         0.0;

      current_stop_loss =
         0.0;

      current_take_profit =
         0.0;

      close_price =
         0.0;

      initial_risk_distance_price =
         0.0;

      realized_profit =
         0.0;

      realized_swap =
         0.0;

      realized_commission =
         0.0;

      registration_time =
         0;

      broker_open_time =
         0;

      latest_transition_time =
         0;

      latest_broker_sync_time =
         0;

      close_time =
         0;

      archive_time =
         0;

      transition_count =
         0;

      event_count =
         0;

      execution_provenance_valid =
         false;

      broker_position_present =
         false;

      broker_state_confirmed =
         false;

      recovered =
         false;

      reconciliation_required =
         false;

      active =
         false;

      closed =
         false;

      archived =
         false;

      valid =
         false;

      opening_comment =
         "";

      closing_comment =
         "";

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Immutable lifecycle event record.                                |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleEvent
  {
   ulong event_id;
   ulong lifecycle_id;
   ulong managed_position_id;
   ulong position_ticket;

   ENUM_FTS_TRADE_LIFECYCLE_EVENT_TYPE event_type;

   ENUM_FTS_TRADE_LIFECYCLE_STATE state_before;
   ENUM_FTS_TRADE_LIFECYCLE_STATE state_after;

   ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON reason;
   ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class;

   double volume_before;
   double volume_after;
   double event_price;
   double realized_profit_delta;
   double realized_swap_delta;
   double realized_commission_delta;

   datetime event_time;
   ulong sequence_number;

   bool broker_confirmed;
   bool duplicate_checked;
   bool recovery_event;
   bool reconciliation_event;
   bool immutable;
   bool valid;

   string description;
   string audit_summary;
   string error_message;

   void Reset()
     {
      event_id =
         0;

      lifecycle_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      event_type =
         FTS_TRADE_LIFECYCLE_EVENT_NONE;

      state_before =
         FTS_TRADE_LIFECYCLE_NONE;

      state_after =
         FTS_TRADE_LIFECYCLE_NONE;

      reason =
         FTS_TRADE_LIFECYCLE_REASON_NONE;

      close_class =
         FTS_TRADE_LIFECYCLE_CLOSE_NONE;

      volume_before =
         0.0;

      volume_after =
         0.0;

      event_price =
         0.0;

      realized_profit_delta =
         0.0;

      realized_swap_delta =
         0.0;

      realized_commission_delta =
         0.0;

      event_time =
         0;

      sequence_number =
         0;

      broker_confirmed =
         false;

      duplicate_checked =
         false;

      recovery_event =
         false;

      reconciliation_event =
         false;

      immutable =
         false;

      valid =
         false;

      description =
         "";

      audit_summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Trade Lifecycle cumulative statistics.                           |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleStatistics
  {
   ulong registered_lifecycles;
   ulong active_lifecycles;
   ulong closed_lifecycles;
   ulong archived_lifecycles;
   ulong recovered_lifecycles;

   ulong total_events;
   ulong transition_count;
   ulong rejected_transitions;
   ulong duplicate_registrations;
   ulong duplicate_events;

   ulong take_profit_closures;
   ulong stop_loss_closures;
   ulong manual_closures;
   ulong broker_closures;
   ulong margin_closures;
   ulong emergency_risk_closures;
   ulong reconciliation_closures;

   ulong reconciliation_requests;
   ulong reconciliation_resolutions;
   ulong reconciliation_failures;

   double cumulative_initial_volume;
   double cumulative_closed_volume;
   double cumulative_realized_profit;
   double cumulative_realized_swap;
   double cumulative_realized_commission;

   datetime initialization_time;
   datetime latest_registration_time;
   datetime latest_transition_time;
   datetime latest_close_time;
   datetime latest_archive_time;
   datetime latest_reconciliation_time;

   string last_error;

   void Reset()
     {
      registered_lifecycles =
         0;

      active_lifecycles =
         0;

      closed_lifecycles =
         0;

      archived_lifecycles =
         0;

      recovered_lifecycles =
         0;

      total_events =
         0;

      transition_count =
         0;

      rejected_transitions =
         0;

      duplicate_registrations =
         0;

      duplicate_events =
         0;

      take_profit_closures =
         0;

      stop_loss_closures =
         0;

      manual_closures =
         0;

      broker_closures =
         0;

      margin_closures =
         0;

      emergency_risk_closures =
         0;

      reconciliation_closures =
         0;

      reconciliation_requests =
         0;

      reconciliation_resolutions =
         0;

      reconciliation_failures =
         0;

      cumulative_initial_volume =
         0.0;

      cumulative_closed_volume =
         0.0;

      cumulative_realized_profit =
         0.0;

      cumulative_realized_swap =
         0.0;

      cumulative_realized_commission =
         0.0;

      initialization_time =
         0;

      latest_registration_time =
         0;

      latest_transition_time =
         0;

      latest_close_time =
         0;

      latest_archive_time =
         0;

      latest_reconciliation_time =
         0;

      last_error =
         "";
     }

   double ClosureRatePercent()
     {
      if(registered_lifecycles == 0)
         return(0.0);

      return(
         (double)closed_lifecycles/
         (double)registered_lifecycles*
         100.0);
     }

   double AverageClosedVolume()
     {
      if(closed_lifecycles == 0)
         return(0.0);

      return(
         cumulative_closed_volume/
         (double)closed_lifecycles);
     }

   double AverageRealizedProfit()
     {
      if(closed_lifecycles == 0)
         return(0.0);

      return(
         cumulative_realized_profit/
         (double)closed_lifecycles);
     }
  };

//+------------------------------------------------------------------+
//| Public Trade Lifecycle snapshot.                                 |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleSnapshot
  {
   string symbol;
   ENUM_TIMEFRAMES timeframe;

   ENUM_FTS_TRADE_LIFECYCLE_ENGINE_STATE engine_state;

   ulong processing_cycle;
   ulong lifecycle_count;
   ulong active_lifecycle_count;
   ulong closed_lifecycle_count;
   ulong archived_lifecycle_count;
   ulong event_count;

   ulong latest_lifecycle_id;
   ulong latest_position_ticket;
   ulong latest_event_id;

   ENUM_FTS_TRADE_LIFECYCLE_STATE latest_lifecycle_state;
   ENUM_FTS_TRADE_LIFECYCLE_EVENT_TYPE latest_event_type;

   datetime initialization_time;
   datetime latest_processing_time;
   datetime latest_event_time;

   bool configured;
   bool initialized;
   bool running;
   bool operational;
   bool reconciliation_required;
   bool capital_safety_warning;
   bool valid;

   string last_error;

   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      engine_state =
         FTS_TRADE_LIFECYCLE_ENGINE_UNINITIALIZED;

      processing_cycle =
         0;

      lifecycle_count =
         0;

      active_lifecycle_count =
         0;

      closed_lifecycle_count =
         0;

      archived_lifecycle_count =
         0;

      event_count =
         0;

      latest_lifecycle_id =
         0;

      latest_position_ticket =
         0;

      latest_event_id =
         0;

      latest_lifecycle_state =
         FTS_TRADE_LIFECYCLE_NONE;

      latest_event_type =
         FTS_TRADE_LIFECYCLE_EVENT_NONE;

      initialization_time =
         0;

      latest_processing_time =
         0;

      latest_event_time =
         0;

      configured =
         false;

      initialized =
         false;

      running =
         false;

      operational =
         false;

      reconciliation_required =
         false;

      capital_safety_warning =
         false;

      valid =
         false;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Return safe Trade Lifecycle timestamp.                           |
//+------------------------------------------------------------------+
datetime FTSTradeLifecycleSafeCurrentTime()
  {
   datetime current_time =
      TimeTradeServer();

   if(current_time <= 0)
      current_time =
         TimeCurrent();

   if(current_time <= 0)
      current_time =
         TimeLocal();

   return(current_time);
  }

//+------------------------------------------------------------------+
//| Convert Lifecycle Engine state to text.                          |
//+------------------------------------------------------------------+
string FTSTradeLifecycleEngineStateToString(
   const ENUM_FTS_TRADE_LIFECYCLE_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_TRADE_LIFECYCLE_ENGINE_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_TRADE_LIFECYCLE_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_TRADE_LIFECYCLE_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_TRADE_LIFECYCLE_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_TRADE_LIFECYCLE_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_TRADE_LIFECYCLE_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_TRADE_LIFECYCLE_ENGINE_FAILED:
         return("FAILED");

      case FTS_TRADE_LIFECYCLE_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert lifecycle state to text.                                 |
//+------------------------------------------------------------------+
string FTSTradeLifecycleStateToString(
   const ENUM_FTS_TRADE_LIFECYCLE_STATE state)
  {
   switch(state)
     {
      case FTS_TRADE_LIFECYCLE_NONE:
         return("NONE");

      case FTS_TRADE_LIFECYCLE_REGISTERED:
         return("REGISTERED");

      case FTS_TRADE_LIFECYCLE_OPEN:
         return("OPEN");

      case FTS_TRADE_LIFECYCLE_PROTECTED:
         return("PROTECTED");

      case FTS_TRADE_LIFECYCLE_BREAK_EVEN:
         return("BREAK_EVEN");

      case FTS_TRADE_LIFECYCLE_TRAILING:
         return("TRAILING");

      case FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED:
         return("PARTIALLY_CLOSED");

      case FTS_TRADE_LIFECYCLE_CLOSE_PENDING:
         return("CLOSE_PENDING");

      case FTS_TRADE_LIFECYCLE_CLOSED:
         return("CLOSED");

      case FTS_TRADE_LIFECYCLE_RECOVERED:
         return("RECOVERED");

      case FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_TRADE_LIFECYCLE_ERROR:
         return("ERROR");

      case FTS_TRADE_LIFECYCLE_ARCHIVED:
         return("ARCHIVED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert lifecycle event type to text.                            |
//+------------------------------------------------------------------+
string FTSTradeLifecycleEventTypeToString(
   const ENUM_FTS_TRADE_LIFECYCLE_EVENT_TYPE event_type)
  {
   switch(event_type)
     {
      case FTS_TRADE_LIFECYCLE_EVENT_NONE:
         return("NONE");

      case FTS_TRADE_LIFECYCLE_EVENT_REGISTERED:
         return("REGISTERED");

      case FTS_TRADE_LIFECYCLE_EVENT_OPEN_CONFIRMED:
         return("OPEN_CONFIRMED");

      case FTS_TRADE_LIFECYCLE_EVENT_PROTECTION_CONFIRMED:
         return("PROTECTION_CONFIRMED");

      case FTS_TRADE_LIFECYCLE_EVENT_BREAK_EVEN_APPLIED:
         return("BREAK_EVEN_APPLIED");

      case FTS_TRADE_LIFECYCLE_EVENT_TRAILING_APPLIED:
         return("TRAILING_APPLIED");

      case FTS_TRADE_LIFECYCLE_EVENT_PARTIAL_CLOSE_APPLIED:
         return("PARTIAL_CLOSE_APPLIED");

      case FTS_TRADE_LIFECYCLE_EVENT_CLOSE_REQUESTED:
         return("CLOSE_REQUESTED");

      case FTS_TRADE_LIFECYCLE_EVENT_CLOSE_CONFIRMED:
         return("CLOSE_CONFIRMED");

      case FTS_TRADE_LIFECYCLE_EVENT_STOP_LOSS_CLOSED:
         return("STOP_LOSS_CLOSED");

      case FTS_TRADE_LIFECYCLE_EVENT_TAKE_PROFIT_CLOSED:
         return("TAKE_PROFIT_CLOSED");

      case FTS_TRADE_LIFECYCLE_EVENT_MANUAL_CLOSED:
         return("MANUAL_CLOSED");

      case FTS_TRADE_LIFECYCLE_EVENT_BROKER_CLOSED:
         return("BROKER_CLOSED");

      case FTS_TRADE_LIFECYCLE_EVENT_MARGIN_CLOSED:
         return("MARGIN_CLOSED");

      case FTS_TRADE_LIFECYCLE_EVENT_RECOVERED:
         return("RECOVERED");

      case FTS_TRADE_LIFECYCLE_EVENT_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_TRADE_LIFECYCLE_EVENT_RECONCILED:
         return("RECONCILED");

      case FTS_TRADE_LIFECYCLE_EVENT_ERROR:
         return("ERROR");

      case FTS_TRADE_LIFECYCLE_EVENT_ARCHIVED:
         return("ARCHIVED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert transition reason to text.                               |
//+------------------------------------------------------------------+
string FTSTradeLifecycleReasonToString(
   const ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON reason)
  {
   switch(reason)
     {
      case FTS_TRADE_LIFECYCLE_REASON_NONE:
         return("NONE");

      case FTS_TRADE_LIFECYCLE_REASON_POSITION_REGISTERED:
         return("POSITION_REGISTERED");

      case FTS_TRADE_LIFECYCLE_REASON_BROKER_OPEN_CONFIRMED:
         return("BROKER_OPEN_CONFIRMED");

      case FTS_TRADE_LIFECYCLE_REASON_STOP_PROTECTION_ACTIVE:
         return("STOP_PROTECTION_ACTIVE");

      case FTS_TRADE_LIFECYCLE_REASON_BREAK_EVEN_ACTIVE:
         return("BREAK_EVEN_ACTIVE");

      case FTS_TRADE_LIFECYCLE_REASON_TRAILING_ACTIVE:
         return("TRAILING_ACTIVE");

      case FTS_TRADE_LIFECYCLE_REASON_PARTIAL_EXIT:
         return("PARTIAL_EXIT");

      case FTS_TRADE_LIFECYCLE_REASON_FULL_CLOSE_REQUESTED:
         return("FULL_CLOSE_REQUESTED");

      case FTS_TRADE_LIFECYCLE_REASON_TAKE_PROFIT:
         return("TAKE_PROFIT");

      case FTS_TRADE_LIFECYCLE_REASON_STOP_LOSS:
         return("STOP_LOSS");

      case FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE:
         return("MANUAL_CLOSE");

      case FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE:
         return("BROKER_CLOSE");

      case FTS_TRADE_LIFECYCLE_REASON_MARGIN_STOP_OUT:
         return("MARGIN_STOP_OUT");

      case FTS_TRADE_LIFECYCLE_REASON_EMERGENCY_RISK_CLOSE:
         return("EMERGENCY_RISK_CLOSE");

      case FTS_TRADE_LIFECYCLE_REASON_TERMINAL_RESTART:
         return("TERMINAL_RESTART");

      case FTS_TRADE_LIFECYCLE_REASON_STATE_RECOVERY:
         return("STATE_RECOVERY");

      case FTS_TRADE_LIFECYCLE_REASON_BROKER_STATE_MISMATCH:
         return("BROKER_STATE_MISMATCH");

      case FTS_TRADE_LIFECYCLE_REASON_POSITION_NOT_FOUND:
         return("POSITION_NOT_FOUND");

      case FTS_TRADE_LIFECYCLE_REASON_DUPLICATE_REGISTRATION:
         return("DUPLICATE_REGISTRATION");

      case FTS_TRADE_LIFECYCLE_REASON_INVALID_TRANSITION:
         return("INVALID_TRANSITION");

      case FTS_TRADE_LIFECYCLE_REASON_INTERNAL_ERROR:
         return("INTERNAL_ERROR");

      case FTS_TRADE_LIFECYCLE_REASON_ARCHIVE_COMPLETED:
         return("ARCHIVE_COMPLETED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert closure class to text.                                   |
//+------------------------------------------------------------------+
string FTSTradeLifecycleCloseClassToString(
   const ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class)
  {
   switch(close_class)
     {
      case FTS_TRADE_LIFECYCLE_CLOSE_NONE:
         return("NONE");

      case FTS_TRADE_LIFECYCLE_CLOSE_TAKE_PROFIT:
         return("TAKE_PROFIT");

      case FTS_TRADE_LIFECYCLE_CLOSE_STOP_LOSS:
         return("STOP_LOSS");

      case FTS_TRADE_LIFECYCLE_CLOSE_MANUAL:
         return("MANUAL");

      case FTS_TRADE_LIFECYCLE_CLOSE_BROKER:
         return("BROKER");

      case FTS_TRADE_LIFECYCLE_CLOSE_MARGIN:
         return("MARGIN");

      case FTS_TRADE_LIFECYCLE_CLOSE_EMERGENCY_RISK:
         return("EMERGENCY_RISK");

      case FTS_TRADE_LIFECYCLE_CLOSE_RECONCILIATION:
         return("RECONCILIATION");

      case FTS_TRADE_LIFECYCLE_CLOSE_UNKNOWN:
         return("UNKNOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Return whether lifecycle state is active.                        |
//+------------------------------------------------------------------+
bool FTSTradeLifecycleStateIsActive(
   const ENUM_FTS_TRADE_LIFECYCLE_STATE state)
  {
   return(
      state ==
         FTS_TRADE_LIFECYCLE_REGISTERED ||
      state ==
         FTS_TRADE_LIFECYCLE_OPEN ||
      state ==
         FTS_TRADE_LIFECYCLE_PROTECTED ||
      state ==
         FTS_TRADE_LIFECYCLE_BREAK_EVEN ||
      state ==
         FTS_TRADE_LIFECYCLE_TRAILING ||
      state ==
         FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED ||
      state ==
         FTS_TRADE_LIFECYCLE_CLOSE_PENDING ||
      state ==
         FTS_TRADE_LIFECYCLE_RECOVERED);
  }

//+------------------------------------------------------------------+
//| Return whether lifecycle state is terminal.                      |
//+------------------------------------------------------------------+
bool FTSTradeLifecycleStateIsTerminal(
   const ENUM_FTS_TRADE_LIFECYCLE_STATE state)
  {
   return(
      state ==
         FTS_TRADE_LIFECYCLE_CLOSED ||
      state ==
         FTS_TRADE_LIFECYCLE_ERROR ||
      state ==
         FTS_TRADE_LIFECYCLE_ARCHIVED);
  }

//+------------------------------------------------------------------+
//| Validate lifecycle state transition.                             |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleTransition(
   const ENUM_FTS_TRADE_LIFECYCLE_STATE current_state,
   const ENUM_FTS_TRADE_LIFECYCLE_STATE next_state,
   string                              &error_message)
  {
   error_message =
      "";

   if(current_state <
         FTS_TRADE_LIFECYCLE_NONE ||
      current_state >
         FTS_TRADE_LIFECYCLE_ARCHIVED ||
      next_state <=
         FTS_TRADE_LIFECYCLE_NONE ||
      next_state >
         FTS_TRADE_LIFECYCLE_ARCHIVED)
     {
      error_message =
         "Trade Lifecycle transition contains an invalid state.";

      return(false);
     }

   if(current_state ==
      next_state)
     {
      error_message =
         "Trade Lifecycle transition cannot repeat the current state.";

      return(false);
     }

   if(current_state ==
      FTS_TRADE_LIFECYCLE_ARCHIVED)
     {
      error_message =
         "Archived Trade Lifecycle cannot transition.";

      return(false);
     }

   if(current_state ==
      FTS_TRADE_LIFECYCLE_CLOSED &&
      next_state !=
         FTS_TRADE_LIFECYCLE_ARCHIVED)
     {
      error_message =
         "Closed Trade Lifecycle may only transition to archived.";

      return(false);
     }

   if(current_state ==
      FTS_TRADE_LIFECYCLE_ERROR &&
      next_state !=
         FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED &&
      next_state !=
         FTS_TRADE_LIFECYCLE_ARCHIVED)
     {
      error_message =
         "Errored Trade Lifecycle may only reconcile or archive.";

      return(false);
     }

   switch(current_state)
     {
      case FTS_TRADE_LIFECYCLE_NONE:
         return(
            next_state ==
            FTS_TRADE_LIFECYCLE_REGISTERED);

      case FTS_TRADE_LIFECYCLE_REGISTERED:
         return(
            next_state ==
               FTS_TRADE_LIFECYCLE_OPEN ||
            next_state ==
               FTS_TRADE_LIFECYCLE_RECOVERED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_ERROR);

      case FTS_TRADE_LIFECYCLE_OPEN:
         return(
            next_state ==
               FTS_TRADE_LIFECYCLE_PROTECTED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_BREAK_EVEN ||
            next_state ==
               FTS_TRADE_LIFECYCLE_TRAILING ||
            next_state ==
               FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_CLOSE_PENDING ||
            next_state ==
               FTS_TRADE_LIFECYCLE_CLOSED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_ERROR);

      case FTS_TRADE_LIFECYCLE_PROTECTED:
      case FTS_TRADE_LIFECYCLE_BREAK_EVEN:
      case FTS_TRADE_LIFECYCLE_TRAILING:
      case FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED:
      case FTS_TRADE_LIFECYCLE_RECOVERED:
         return(
            next_state ==
               FTS_TRADE_LIFECYCLE_PROTECTED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_BREAK_EVEN ||
            next_state ==
               FTS_TRADE_LIFECYCLE_TRAILING ||
            next_state ==
               FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_CLOSE_PENDING ||
            next_state ==
               FTS_TRADE_LIFECYCLE_CLOSED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_ERROR);

      case FTS_TRADE_LIFECYCLE_CLOSE_PENDING:
         return(
            next_state ==
               FTS_TRADE_LIFECYCLE_CLOSED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_ERROR);

      case FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED:
         return(
            next_state ==
               FTS_TRADE_LIFECYCLE_OPEN ||
            next_state ==
               FTS_TRADE_LIFECYCLE_PROTECTED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_BREAK_EVEN ||
            next_state ==
               FTS_TRADE_LIFECYCLE_TRAILING ||
            next_state ==
               FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_CLOSED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_RECOVERED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_ERROR);

      case FTS_TRADE_LIFECYCLE_CLOSED:
         return(
            next_state ==
            FTS_TRADE_LIFECYCLE_ARCHIVED);

      case FTS_TRADE_LIFECYCLE_ERROR:
         return(
            next_state ==
               FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED ||
            next_state ==
               FTS_TRADE_LIFECYCLE_ARCHIVED);

      case FTS_TRADE_LIFECYCLE_ARCHIVED:
         return(false);
     }

   error_message =
      "Trade Lifecycle transition is not permitted.";

   return(false);
  }

//+------------------------------------------------------------------+
//| Validate one canonical lifecycle.                               |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycle(
   SFTSTradeLifecycle &lifecycle,
   string             &error_message)
  {
   error_message =
      "";

   if(!lifecycle.valid)
     {
      error_message =
         "Trade Lifecycle is not marked valid.";

      return(false);
     }

   if(lifecycle.lifecycle_id == 0 ||
      lifecycle.managed_position_id == 0 ||
      lifecycle.position_ticket == 0)
     {
      error_message =
         "Trade Lifecycle identifiers are invalid.";

      return(false);
     }

   if(StringLen(
         lifecycle.symbol) == 0 ||
      !FTSIsValidTimeframe(
         lifecycle.timeframe) ||
      lifecycle.direction ==
         FTS_POSITION_DIRECTION_NONE)
     {
      error_message =
         "Trade Lifecycle market context is invalid.";

      return(false);
     }

   if(lifecycle.state <=
         FTS_TRADE_LIFECYCLE_NONE ||
      lifecycle.state >
         FTS_TRADE_LIFECYCLE_ARCHIVED)
     {
      error_message =
         "Trade Lifecycle state is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         lifecycle.initial_volume) ||
      !MathIsValidNumber(
         lifecycle.current_volume) ||
      !MathIsValidNumber(
         lifecycle.closed_volume) ||
      lifecycle.initial_volume <= 0.0 ||
      lifecycle.current_volume < 0.0 ||
      lifecycle.closed_volume < 0.0)
     {
      error_message =
         "Trade Lifecycle volume values are invalid.";

      return(false);
     }

   if(lifecycle.current_volume >
      lifecycle.initial_volume+
      FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON)
     {
      error_message =
         "Trade Lifecycle current volume exceeds initial volume.";

      return(false);
     }

   if(lifecycle.current_volume+
      lifecycle.closed_volume >
      lifecycle.initial_volume+
      0.0001)
     {
      error_message =
         "Trade Lifecycle volume accounting exceeds initial volume.";

      return(false);
     }

   if(!MathIsValidNumber(
         lifecycle.entry_price) ||
      !MathIsValidNumber(
         lifecycle.initial_stop_loss) ||
      !MathIsValidNumber(
         lifecycle.initial_risk_distance_price) ||
      lifecycle.entry_price <= 0.0 ||
      lifecycle.initial_stop_loss <= 0.0 ||
      lifecycle.initial_risk_distance_price <= 0.0)
     {
      error_message =
         "Trade Lifecycle initial price geometry is invalid.";

      return(false);
     }

   if(lifecycle.direction ==
         FTS_POSITION_DIRECTION_BUY &&
      lifecycle.initial_stop_loss >=
         lifecycle.entry_price)
     {
      error_message =
         "BUY Trade Lifecycle initial stop must be below entry.";

      return(false);
     }

   if(lifecycle.direction ==
         FTS_POSITION_DIRECTION_SELL &&
      lifecycle.initial_stop_loss <=
         lifecycle.entry_price)
     {
      error_message =
         "SELL Trade Lifecycle initial stop must be above entry.";

      return(false);
     }

   if(lifecycle.active &&
      lifecycle.closed)
     {
      error_message =
         "Trade Lifecycle cannot be active and closed simultaneously.";

      return(false);
     }

   if(lifecycle.archived &&
      lifecycle.state !=
         FTS_TRADE_LIFECYCLE_ARCHIVED)
     {
      error_message =
         "Archived Trade Lifecycle does not use archived state.";

      return(false);
     }

   if(lifecycle.state ==
         FTS_TRADE_LIFECYCLE_ARCHIVED &&
      !lifecycle.archived)
     {
      error_message =
         "Trade Lifecycle archived state lacks archived flag.";

      return(false);
     }

   if(lifecycle.closed &&
      lifecycle.current_volume >
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON)
     {
      error_message =
         "Closed Trade Lifecycle retains active volume.";

      return(false);
     }

   if(lifecycle.active &&
      (!lifecycle.broker_position_present ||
       lifecycle.current_volume <=
          FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON))
     {
      error_message =
         "Active Trade Lifecycle lacks confirmed broker exposure.";

      return(false);
     }

   if(lifecycle.reconciliation_required &&
      lifecycle.state !=
         FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED)
     {
      error_message =
         "Trade Lifecycle reconciliation flag and state disagree.";

      return(false);
     }

   if(lifecycle.state ==
         FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED &&
      !lifecycle.reconciliation_required)
     {
      error_message =
         "Trade Lifecycle reconciliation state lacks reconciliation flag.";

      return(false);
     }

   if(lifecycle.closed &&
      lifecycle.close_class ==
         FTS_TRADE_LIFECYCLE_CLOSE_NONE)
     {
      error_message =
         "Closed Trade Lifecycle lacks close classification.";

      return(false);
     }

   if(!lifecycle.closed &&
      lifecycle.close_class !=
         FTS_TRADE_LIFECYCLE_CLOSE_NONE &&
      lifecycle.state !=
         FTS_TRADE_LIFECYCLE_CLOSE_PENDING)
     {
      error_message =
         "Open Trade Lifecycle contains final close classification.";

      return(false);
     }

   if(lifecycle.registration_time <= 0 ||
      lifecycle.latest_transition_time <= 0)
     {
      error_message =
         "Trade Lifecycle timestamps are invalid.";

      return(false);
     }

   if(lifecycle.closed &&
      lifecycle.close_time <= 0)
     {
      error_message =
         "Closed Trade Lifecycle lacks close time.";

      return(false);
     }

   if(lifecycle.archived &&
      lifecycle.archive_time <= 0)
     {
      error_message =
         "Archived Trade Lifecycle lacks archive time.";

      return(false);
     }

   if(!lifecycle.execution_provenance_valid &&
      !lifecycle.recovered)
     {
      error_message =
         "Trade Lifecycle lacks execution provenance.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one immutable lifecycle event.                          |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleEvent(
   SFTSTradeLifecycleEvent &event_record,
   string                  &error_message)
  {
   error_message =
      "";

   if(!event_record.valid)
     {
      error_message =
         "Trade Lifecycle event is not marked valid.";

      return(false);
     }

   if(event_record.event_id == 0 ||
      event_record.lifecycle_id == 0 ||
      event_record.managed_position_id == 0 ||
      event_record.position_ticket == 0)
     {
      error_message =
         "Trade Lifecycle event identifiers are invalid.";

      return(false);
     }

   if(event_record.event_type <=
         FTS_TRADE_LIFECYCLE_EVENT_NONE ||
      event_record.event_type >
         FTS_TRADE_LIFECYCLE_EVENT_ARCHIVED)
     {
      error_message =
         "Trade Lifecycle event type is invalid.";

      return(false);
     }

   if(event_record.state_after <=
         FTS_TRADE_LIFECYCLE_NONE ||
      event_record.state_after >
         FTS_TRADE_LIFECYCLE_ARCHIVED)
     {
      error_message =
         "Trade Lifecycle event destination state is invalid.";

      return(false);
     }

   if(event_record.state_before ==
      event_record.state_after)
     {
      error_message =
         "Trade Lifecycle event does not contain a state change.";

      return(false);
     }

   if(event_record.reason ==
      FTS_TRADE_LIFECYCLE_REASON_NONE)
     {
      error_message =
         "Trade Lifecycle event lacks transition reason.";

      return(false);
     }

   if(!MathIsValidNumber(
         event_record.volume_before) ||
      !MathIsValidNumber(
         event_record.volume_after) ||
      event_record.volume_before < 0.0 ||
      event_record.volume_after < 0.0)
     {
      error_message =
         "Trade Lifecycle event volume values are invalid.";

      return(false);
     }

   if(event_record.volume_after >
      event_record.volume_before+
      FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON)
     {
      error_message =
         "Trade Lifecycle event increases exposure.";

      return(false);
     }

   if(event_record.event_time <= 0 ||
      event_record.sequence_number == 0)
     {
      error_message =
         "Trade Lifecycle event time or sequence is invalid.";

      return(false);
     }

   if(!event_record.duplicate_checked)
     {
      error_message =
         "Trade Lifecycle event has not passed duplicate validation.";

      return(false);
     }

   if(!event_record.immutable)
     {
      error_message =
         "Trade Lifecycle event is not marked immutable.";

      return(false);
     }

   if(StringLen(
         event_record.description) == 0)
     {
      error_message =
         "Trade Lifecycle event description is empty.";

      return(false);
     }

   string transition_error =
      "";

   if(!FTSValidateTradeLifecycleTransition(
         event_record.state_before,
         event_record.state_after,
         transition_error))
     {
      error_message =
         StringFormat(
            "Trade Lifecycle event transition is invalid: %s",
            transition_error);

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate cumulative lifecycle statistics.                        |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleStatistics(
   SFTSTradeLifecycleStatistics &statistics,
   string                       &error_message)
  {
   error_message =
      "";

   if(statistics.active_lifecycles >
      statistics.registered_lifecycles+
      statistics.recovered_lifecycles)
     {
      error_message =
         "Active lifecycle count exceeds registered population.";

      return(false);
     }

   if(statistics.closed_lifecycles >
      statistics.registered_lifecycles+
      statistics.recovered_lifecycles)
     {
      error_message =
         "Closed lifecycle count exceeds registered population.";

      return(false);
     }

   if(statistics.archived_lifecycles >
      statistics.closed_lifecycles)
     {
      error_message =
         "Archived lifecycle count exceeds closed lifecycle count.";

      return(false);
     }

   if(statistics.transition_count >
      statistics.total_events)
     {
      error_message =
         "Lifecycle transitions exceed recorded events.";

      return(false);
     }

   if(statistics.reconciliation_resolutions+
      statistics.reconciliation_failures >
      statistics.reconciliation_requests)
     {
      error_message =
         "Reconciliation outcomes exceed reconciliation requests.";

      return(false);
     }

   if(!MathIsValidNumber(
         statistics.cumulative_initial_volume) ||
      !MathIsValidNumber(
         statistics.cumulative_closed_volume) ||
      !MathIsValidNumber(
         statistics.cumulative_realized_profit) ||
      !MathIsValidNumber(
         statistics.cumulative_realized_swap) ||
      !MathIsValidNumber(
         statistics.cumulative_realized_commission) ||
      statistics.cumulative_initial_volume < 0.0 ||
      statistics.cumulative_closed_volume < 0.0)
     {
      error_message =
         "Trade Lifecycle statistics contain invalid numeric aggregates.";

      return(false);
     }

   if(statistics.cumulative_closed_volume >
      statistics.cumulative_initial_volume+
      0.0001)
     {
      error_message =
         "Cumulative closed volume exceeds cumulative initial volume.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate public lifecycle snapshot.                              |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleSnapshot(
   SFTSTradeLifecycleSnapshot &snapshot,
   string                     &error_message)
  {
   error_message =
      "";

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running Trade Lifecycle snapshot is not initialized.";

      return(false);
     }

   if(snapshot.operational &&
      (!snapshot.valid ||
       !snapshot.running ||
       snapshot.engine_state !=
          FTS_TRADE_LIFECYCLE_ENGINE_RUNNING))
     {
      error_message =
         "Operational Trade Lifecycle snapshot is inconsistent.";

      return(false);
     }

   if(snapshot.active_lifecycle_count >
      snapshot.lifecycle_count)
     {
      error_message =
         "Active lifecycle count exceeds total lifecycle count.";

      return(false);
     }

   if(snapshot.closed_lifecycle_count >
      snapshot.lifecycle_count)
     {
      error_message =
         "Closed lifecycle count exceeds total lifecycle count.";

      return(false);
     }

   if(snapshot.archived_lifecycle_count >
      snapshot.closed_lifecycle_count)
     {
      error_message =
         "Archived lifecycle count exceeds closed lifecycle count.";

      return(false);
     }

   if(snapshot.latest_lifecycle_id == 0 &&
      snapshot.latest_lifecycle_state !=
         FTS_TRADE_LIFECYCLE_NONE)
     {
      error_message =
         "Snapshot contains lifecycle state without lifecycle ID.";

      return(false);
     }

   if(snapshot.latest_event_id == 0 &&
      snapshot.latest_event_type !=
         FTS_TRADE_LIFECYCLE_EVENT_NONE)
     {
      error_message =
         "Snapshot contains event type without event ID.";

      return(false);
     }

   if(snapshot.reconciliation_required &&
      !snapshot.capital_safety_warning)
     {
      error_message =
         "Reconciliation-required snapshot lacks capital-safety warning.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Build lifecycle state from managed-position state.               |
//+------------------------------------------------------------------+
bool FTSResolveTradeLifecycleState(
   SFTSManagedPosition             &position,
   ENUM_FTS_TRADE_LIFECYCLE_STATE &lifecycle_state,
   string                         &error_message)
  {
   lifecycle_state =
      FTS_TRADE_LIFECYCLE_NONE;

   error_message =
      "";

   string position_error =
      "";

   if(!FTSValidateManagedPosition(
         position,
         position_error))
     {
      error_message =
         StringFormat(
            "Managed position is invalid for lifecycle resolution: %s",
            position_error);

      return(false);
     }

   if(position.reconciliation_required ||
      position.state ==
         FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED)
     {
      lifecycle_state =
         FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED;

      return(true);
     }

   if(position.closed ||
      position.current_volume <=
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON ||
      position.state ==
         FTS_MANAGED_POSITION_CLOSED)
     {
      lifecycle_state =
         FTS_TRADE_LIFECYCLE_CLOSED;

      return(true);
     }

   if(position.state ==
      FTS_MANAGED_POSITION_CLOSE_PENDING)
     {
      lifecycle_state =
         FTS_TRADE_LIFECYCLE_CLOSE_PENDING;

      return(true);
     }

   if(position.trailing_state ==
         FTS_TRAILING_ACTIVE ||
      position.trailing_state ==
         FTS_TRAILING_REQUESTED ||
      position.trailing_state ==
         FTS_TRAILING_APPLIED ||
      position.state ==
         FTS_MANAGED_POSITION_TRAILING)
     {
      lifecycle_state =
         FTS_TRADE_LIFECYCLE_TRAILING;

      return(true);
     }

   if(position.break_even_state ==
         FTS_BREAK_EVEN_REQUESTED ||
      position.break_even_state ==
         FTS_BREAK_EVEN_APPLIED ||
      position.state ==
         FTS_MANAGED_POSITION_BREAK_EVEN)
     {
      lifecycle_state =
         FTS_TRADE_LIFECYCLE_BREAK_EVEN;

      return(true);
     }

   if(position.realized_closed_volume >
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON ||
      position.state ==
         FTS_MANAGED_POSITION_PARTIALLY_CLOSED)
     {
      lifecycle_state =
         FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED;

      return(true);
     }

   if(position.recovered ||
      position.state ==
         FTS_MANAGED_POSITION_RECOVERED)
     {
      lifecycle_state =
         FTS_TRADE_LIFECYCLE_RECOVERED;

      return(true);
     }

   if(position.current_stop_loss > 0.0 &&
      position.broker_position_present)
     {
      lifecycle_state =
         FTS_TRADE_LIFECYCLE_PROTECTED;

      return(true);
     }

   lifecycle_state =
      FTS_TRADE_LIFECYCLE_OPEN;

   return(true);
  }

//+------------------------------------------------------------------+
//| Build initial lifecycle from managed position.                   |
//+------------------------------------------------------------------+
bool FTSBuildTradeLifecycleFromManagedPosition(
   const ulong               lifecycle_id,
   SFTSManagedPosition      &position,
   SFTSTradeLifecycle       &lifecycle,
   string                   &error_message)
  {
   lifecycle.Reset();

   error_message =
      "";

   if(lifecycle_id == 0)
     {
      error_message =
         "Trade Lifecycle identifier cannot be zero.";

      return(false);
     }

   string position_error =
      "";

   if(!FTSValidateManagedPosition(
         position,
         position_error))
     {
      error_message =
         StringFormat(
            "Managed position cannot create lifecycle: %s",
            position_error);

      lifecycle.error_message =
         error_message;

      return(false);
     }

   ENUM_FTS_TRADE_LIFECYCLE_STATE resolved_state =
      FTS_TRADE_LIFECYCLE_NONE;

   if(!FTSResolveTradeLifecycleState(
         position,
         resolved_state,
         error_message))
     {
      lifecycle.error_message =
         error_message;

      return(false);
     }

   const datetime current_time =
      FTSTradeLifecycleSafeCurrentTime();

   if(current_time <= 0)
     {
      error_message =
         "Unable to resolve Trade Lifecycle registration time.";

      lifecycle.error_message =
         error_message;

      return(false);
     }

   lifecycle.lifecycle_id =
      lifecycle_id;

   lifecycle.managed_position_id =
      position.managed_position_id;

   lifecycle.execution_record_id =
      position.execution_record_id;

   lifecycle.execution_id =
      position.execution_id;

   lifecycle.candidate_id =
      position.candidate_id;

   lifecycle.risk_decision_id =
      position.risk_decision_id;

   lifecycle.position_ticket =
      position.position_ticket;

   lifecycle.opening_order_ticket =
      position.opening_order_ticket;

   lifecycle.opening_deal_ticket =
      position.opening_deal_ticket;

   lifecycle.closing_order_ticket =
      0;

   lifecycle.closing_deal_ticket =
      0;

   lifecycle.symbol =
      position.symbol;

   lifecycle.timeframe =
      position.timeframe;

   lifecycle.direction =
      position.direction;

   lifecycle.state =
      resolved_state;

   lifecycle.previous_state =
      FTS_TRADE_LIFECYCLE_REGISTERED;

   lifecycle.latest_transition_reason =
      position.recovered ?
      FTS_TRADE_LIFECYCLE_REASON_STATE_RECOVERY :
      FTS_TRADE_LIFECYCLE_REASON_POSITION_REGISTERED;

   lifecycle.reconciliation_state =
      position.reconciliation_required ?
      FTS_TRADE_LIFECYCLE_RECONCILIATION_PENDING :
      FTS_TRADE_LIFECYCLE_RECONCILIATION_MATCHED;

   lifecycle.close_class =
      FTS_TRADE_LIFECYCLE_CLOSE_NONE;

   lifecycle.initial_volume =
      position.initial_volume;

   lifecycle.current_volume =
      position.current_volume;

   lifecycle.closed_volume =
      position.realized_closed_volume;

   lifecycle.entry_price =
      position.initial_entry_price;

   lifecycle.initial_stop_loss =
      position.initial_stop_loss;

   lifecycle.current_stop_loss =
      position.current_stop_loss;

   lifecycle.current_take_profit =
      position.current_take_profit;

   lifecycle.close_price =
      0.0;

   lifecycle.initial_risk_distance_price =
      position.initial_risk_distance_price;

   lifecycle.realized_profit =
      0.0;

   lifecycle.realized_swap =
      0.0;

   lifecycle.realized_commission =
      0.0;

   lifecycle.registration_time =
      current_time;

   lifecycle.broker_open_time =
      position.broker_open_time;

   lifecycle.latest_transition_time =
      current_time;

   lifecycle.latest_broker_sync_time =
      position.last_refresh_time;

   lifecycle.close_time =
      0;

   lifecycle.archive_time =
      0;

   lifecycle.transition_count =
      1;

   lifecycle.event_count =
      0;

   lifecycle.execution_provenance_valid =
      position.execution_provenance_valid;

   lifecycle.broker_position_present =
      position.broker_position_present;

   lifecycle.broker_state_confirmed =
      position.broker_position_present &&
      !position.reconciliation_required;

   lifecycle.recovered =
      position.recovered;

   lifecycle.reconciliation_required =
      position.reconciliation_required;

   lifecycle.active =
      FTSTradeLifecycleStateIsActive(
         resolved_state);

   lifecycle.closed =
      resolved_state ==
      FTS_TRADE_LIFECYCLE_CLOSED;

   lifecycle.archived =
      false;

   lifecycle.opening_comment =
      position.comment;

   lifecycle.closing_comment =
      "";

   lifecycle.summary =
      StringFormat(
         "lifecycle_id=%I64u managed_id=%I64u ticket=%I64u "
         "symbol=%s timeframe=%s direction=%s state=%s "
         "initial_volume=%.8f current_volume=%.8f closed_volume=%.8f "
         "entry=%.10f initial_sl=%.10f current_sl=%.10f tp=%.10f "
         "broker_present=%s recovered=%s reconciliation=%s",
         lifecycle.lifecycle_id,
         lifecycle.managed_position_id,
         lifecycle.position_ticket,
         lifecycle.symbol,
         EnumToString(
            lifecycle.timeframe),
         FTSPositionDirectionToString(
            lifecycle.direction),
         FTSTradeLifecycleStateToString(
            lifecycle.state),
         lifecycle.initial_volume,
         lifecycle.current_volume,
         lifecycle.closed_volume,
         lifecycle.entry_price,
         lifecycle.initial_stop_loss,
         lifecycle.current_stop_loss,
         lifecycle.current_take_profit,
         lifecycle.broker_position_present ?
            "true" :
            "false",
         lifecycle.recovered ?
            "true" :
            "false",
         lifecycle.reconciliation_required ?
            "true" :
            "false");

   lifecycle.valid =
      true;

   string validation_error =
      "";

   if(!FTSValidateTradeLifecycle(
         lifecycle,
         validation_error))
     {
      lifecycle.valid =
         false;

      lifecycle.error_message =
         validation_error;

      error_message =
         validation_error;

      return(false);
     }

   return(true);
  }
  
  //+------------------------------------------------------------------+
//| Phase 20 Part 2 - Lifecycle Registry and Registration            |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Lifecycle-registration outcome.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_REGISTRATION_RESULT
  {
   FTS_TRADE_LIFECYCLE_REGISTRATION_NONE = 0,
   FTS_TRADE_LIFECYCLE_REGISTRATION_ACCEPTED,
   FTS_TRADE_LIFECYCLE_REGISTRATION_INVALID_POSITION,
   FTS_TRADE_LIFECYCLE_REGISTRATION_SYMBOL_MISMATCH,
   FTS_TRADE_LIFECYCLE_REGISTRATION_TIMEFRAME_MISMATCH,
   FTS_TRADE_LIFECYCLE_REGISTRATION_BROKER_NOT_CONFIRMED,
   FTS_TRADE_LIFECYCLE_REGISTRATION_RECOVERY_DISABLED,
   FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_LIFECYCLE,
   FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_MANAGED_POSITION,
   FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_POSITION_TICKET,
   FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_EXECUTION_RECORD,
   FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_EXECUTION_ID,
   FTS_TRADE_LIFECYCLE_REGISTRATION_CAPACITY_REACHED,
   FTS_TRADE_LIFECYCLE_REGISTRATION_ID_OVERFLOW,
   FTS_TRADE_LIFECYCLE_REGISTRATION_BUILD_FAILED,
   FTS_TRADE_LIFECYCLE_REGISTRATION_STORAGE_FAILED,
   FTS_TRADE_LIFECYCLE_REGISTRATION_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| One lifecycle-registration result.                               |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleRegistrationResult
  {
   ulong lifecycle_id;
   ulong managed_position_id;
   ulong position_ticket;
   ulong execution_record_id;
   ulong execution_id;

   ENUM_FTS_TRADE_LIFECYCLE_REGISTRATION_RESULT result;

   datetime registration_time;

   bool accepted;
   bool duplicate;
   bool hard_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      lifecycle_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      execution_record_id =
         0;

      execution_id =
         0;

      result =
         FTS_TRADE_LIFECYCLE_REGISTRATION_NONE;

      registration_time =
         0;

      accepted =
         false;

      duplicate =
         false;

      hard_veto =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Lifecycle-registration statistics.                               |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleRegistrationStatistics
  {
   ulong registration_attempts;
   ulong accepted_registrations;
   ulong rejected_registrations;

   ulong invalid_position_rejections;
   ulong symbol_mismatch_rejections;
   ulong timeframe_mismatch_rejections;
   ulong broker_confirmation_rejections;
   ulong recovery_disabled_rejections;

   ulong duplicate_lifecycle_rejections;
   ulong duplicate_managed_position_rejections;
   ulong duplicate_position_ticket_rejections;
   ulong duplicate_execution_record_rejections;
   ulong duplicate_execution_id_rejections;

   ulong capacity_rejections;
   ulong identifier_overflow_rejections;
   ulong build_failures;
   ulong storage_failures;
   ulong internal_failures;

   datetime initialization_time;
   datetime latest_attempt_time;
   datetime latest_success_time;
   datetime latest_rejection_time;

   string last_error;

   void Reset()
     {
      registration_attempts =
         0;

      accepted_registrations =
         0;

      rejected_registrations =
         0;

      invalid_position_rejections =
         0;

      symbol_mismatch_rejections =
         0;

      timeframe_mismatch_rejections =
         0;

      broker_confirmation_rejections =
         0;

      recovery_disabled_rejections =
         0;

      duplicate_lifecycle_rejections =
         0;

      duplicate_managed_position_rejections =
         0;

      duplicate_position_ticket_rejections =
         0;

      duplicate_execution_record_rejections =
         0;

      duplicate_execution_id_rejections =
         0;

      capacity_rejections =
         0;

      identifier_overflow_rejections =
         0;

      build_failures =
         0;

      storage_failures =
         0;

      internal_failures =
         0;

      initialization_time =
         0;

      latest_attempt_time =
         0;

      latest_success_time =
         0;

      latest_rejection_time =
         0;

      last_error =
         "";
     }

   double AcceptanceRatePercent()
     {
      if(registration_attempts == 0)
         return(0.0);

      return(
         (double)accepted_registrations/
         (double)registration_attempts*
         100.0);
     }

   double RejectionRatePercent()
     {
      if(registration_attempts == 0)
         return(0.0);

      return(
         (double)rejected_registrations/
         (double)registration_attempts*
         100.0);
     }
  };

//+------------------------------------------------------------------+
//| Convert registration result to text.                             |
//+------------------------------------------------------------------+
string FTSTradeLifecycleRegistrationResultToString(
   const ENUM_FTS_TRADE_LIFECYCLE_REGISTRATION_RESULT result)
  {
   switch(result)
     {
      case FTS_TRADE_LIFECYCLE_REGISTRATION_NONE:
         return("NONE");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_ACCEPTED:
         return("ACCEPTED");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_INVALID_POSITION:
         return("INVALID_POSITION");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_SYMBOL_MISMATCH:
         return("SYMBOL_MISMATCH");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_TIMEFRAME_MISMATCH:
         return("TIMEFRAME_MISMATCH");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_BROKER_NOT_CONFIRMED:
         return("BROKER_NOT_CONFIRMED");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_RECOVERY_DISABLED:
         return("RECOVERY_DISABLED");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_LIFECYCLE:
         return("DUPLICATE_LIFECYCLE");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_MANAGED_POSITION:
         return("DUPLICATE_MANAGED_POSITION");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_POSITION_TICKET:
         return("DUPLICATE_POSITION_TICKET");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_EXECUTION_RECORD:
         return("DUPLICATE_EXECUTION_RECORD");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_EXECUTION_ID:
         return("DUPLICATE_EXECUTION_ID");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_ID_OVERFLOW:
         return("ID_OVERFLOW");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_BUILD_FAILED:
         return("BUILD_FAILED");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_STORAGE_FAILED:
         return("STORAGE_FAILED");

      case FTS_TRADE_LIFECYCLE_REGISTRATION_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate one registration result.                                |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleRegistrationResult(
   SFTSTradeLifecycleRegistrationResult &registration_result,
   string                               &error_message)
  {
   error_message =
      "";

   if(!registration_result.valid)
     {
      error_message =
         "Trade Lifecycle registration result is not marked valid.";

      return(false);
     }

   if(registration_result.result <=
         FTS_TRADE_LIFECYCLE_REGISTRATION_NONE ||
      registration_result.result >
         FTS_TRADE_LIFECYCLE_REGISTRATION_INTERNAL_ERROR)
     {
      error_message =
         "Trade Lifecycle registration-result classification is invalid.";

      return(false);
     }

   if(registration_result.registration_time <= 0)
     {
      error_message =
         "Trade Lifecycle registration-result time is invalid.";

      return(false);
     }

   if(registration_result.accepted)
     {
      if(registration_result.result !=
            FTS_TRADE_LIFECYCLE_REGISTRATION_ACCEPTED)
        {
         error_message =
            "Accepted lifecycle registration has a non-accepted classification.";

         return(false);
        }

      if(registration_result.lifecycle_id == 0 ||
         registration_result.managed_position_id == 0 ||
         registration_result.position_ticket == 0)
        {
         error_message =
            "Accepted lifecycle registration contains invalid identifiers.";

         return(false);
        }

      if(registration_result.duplicate ||
         registration_result.hard_veto)
        {
         error_message =
            "Accepted lifecycle registration contains a duplicate or veto flag.";

         return(false);
        }
     }
   else
     {
      if(registration_result.result ==
         FTS_TRADE_LIFECYCLE_REGISTRATION_ACCEPTED)
        {
         error_message =
            "Rejected lifecycle registration is classified as accepted.";

         return(false);
        }

      if(StringLen(
            registration_result.message) == 0)
        {
         error_message =
            "Rejected lifecycle registration lacks a rejection message.";

         return(false);
        }

      if(!registration_result.hard_veto)
        {
         error_message =
            "Rejected lifecycle registration lacks a hard-veto flag.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate registration statistics.                                |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleRegistrationStatistics(
   SFTSTradeLifecycleRegistrationStatistics &statistics,
   string                                   &error_message)
  {
   error_message =
      "";

   const ulong completed =
      statistics.accepted_registrations+
      statistics.rejected_registrations;

   if(completed >
      statistics.registration_attempts)
     {
      error_message =
         "Completed lifecycle registrations exceed registration attempts.";

      return(false);
     }

   const ulong classified_rejections =
      statistics.invalid_position_rejections+
      statistics.symbol_mismatch_rejections+
      statistics.timeframe_mismatch_rejections+
      statistics.broker_confirmation_rejections+
      statistics.recovery_disabled_rejections+
      statistics.duplicate_lifecycle_rejections+
      statistics.duplicate_managed_position_rejections+
      statistics.duplicate_position_ticket_rejections+
      statistics.duplicate_execution_record_rejections+
      statistics.duplicate_execution_id_rejections+
      statistics.capacity_rejections+
      statistics.identifier_overflow_rejections+
      statistics.build_failures+
      statistics.storage_failures+
      statistics.internal_failures;

   if(classified_rejections >
      statistics.rejected_registrations)
     {
      error_message =
         "Classified lifecycle rejections exceed total rejected registrations.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Canonical Trade Lifecycle Registry.                              |
//+------------------------------------------------------------------+
class CFTSTradeLifecycleRegistry
  {
private:
   SFTSTradeLifecycle m_lifecycles[];

   int                m_lifecycle_count;
   bool               m_initialized;

   //+------------------------------------------------------------------+
   //| Find internal index by lifecycle ID.                            |
   //+------------------------------------------------------------------+
   int FindIndexByLifecycleIdInternal(
      const ulong lifecycle_id)
     {
      if(!m_initialized ||
         lifecycle_id == 0)
         return(-1);

      for(int i = 0;
          i < m_lifecycle_count;
          i++)
        {
         if(!m_lifecycles[i].valid)
            continue;

         if(m_lifecycles[i].lifecycle_id ==
            lifecycle_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find internal index by managed-position ID.                     |
   //+------------------------------------------------------------------+
   int FindIndexByManagedPositionIdInternal(
      const ulong managed_position_id)
     {
      if(!m_initialized ||
         managed_position_id == 0)
         return(-1);

      for(int i = 0;
          i < m_lifecycle_count;
          i++)
        {
         if(!m_lifecycles[i].valid)
            continue;

         if(m_lifecycles[i].managed_position_id ==
            managed_position_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find internal index by broker position ticket.                  |
   //+------------------------------------------------------------------+
   int FindIndexByPositionTicketInternal(
      const ulong position_ticket)
     {
      if(!m_initialized ||
         position_ticket == 0)
         return(-1);

      for(int i = 0;
          i < m_lifecycle_count;
          i++)
        {
         if(!m_lifecycles[i].valid)
            continue;

         if(m_lifecycles[i].position_ticket ==
            position_ticket)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find internal index by execution-record ID.                     |
   //+------------------------------------------------------------------+
   int FindIndexByExecutionRecordIdInternal(
      const ulong execution_record_id)
     {
      if(!m_initialized ||
         execution_record_id == 0)
         return(-1);

      for(int i = 0;
          i < m_lifecycle_count;
          i++)
        {
         if(!m_lifecycles[i].valid)
            continue;

         if(m_lifecycles[i].execution_record_id ==
            execution_record_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find internal index by execution ID.                            |
   //+------------------------------------------------------------------+
   int FindIndexByExecutionIdInternal(
      const ulong execution_id)
     {
      if(!m_initialized ||
         execution_id == 0)
         return(-1);

      for(int i = 0;
          i < m_lifecycle_count;
          i++)
        {
         if(!m_lifecycles[i].valid)
            continue;

         if(m_lifecycles[i].execution_id ==
            execution_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Determine whether a lifecycle matches a query filter.          |
   //+------------------------------------------------------------------+
   bool MatchesFilter(
      SFTSTradeLifecycle &lifecycle,
      const int           filter_mode)
     {
      if(!lifecycle.valid)
         return(false);

      if(filter_mode == 0)
         return(true);

      if(filter_mode == 1)
        {
         return(
            lifecycle.active &&
            !lifecycle.closed &&
            !lifecycle.archived);
        }

      if(filter_mode == 2)
         return(lifecycle.closed);

      if(filter_mode == 3)
         return(lifecycle.archived);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Copy records matching requested state group.                    |
   //+------------------------------------------------------------------+
   bool CopyFiltered(
      const int            filter_mode,
      SFTSTradeLifecycle  &lifecycles[],
      int                 &copied_count,
      string              &error_message)
     {
      ArrayFree(
         lifecycles);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Registry is not initialized.";

         return(false);
        }

      if(filter_mode < 0 ||
         filter_mode > 3)
        {
         error_message =
            "Trade Lifecycle Registry copy filter is invalid.";

         return(false);
        }

      int matching_count =
         0;

      for(int i = 0;
          i < m_lifecycle_count;
          i++)
        {
         if(MatchesFilter(
               m_lifecycles[i],
               filter_mode))
            matching_count++;
        }

      if(matching_count == 0)
         return(true);

      if(ArrayResize(
            lifecycles,
            matching_count) !=
         matching_count)
        {
         error_message =
            "Unable to allocate Trade Lifecycle query-result storage.";

         return(false);
        }

      int output_index =
         0;

      for(int i = 0;
          i < m_lifecycle_count;
          i++)
        {
         if(!MatchesFilter(
               m_lifecycles[i],
               filter_mode))
            continue;

         lifecycles[output_index] =
            m_lifecycles[i];

         output_index++;
        }

      copied_count =
         output_index;

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeLifecycleRegistry()
     {
      ArrayFree(
         m_lifecycles);

      m_lifecycle_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize registry.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Lifecycle Registry is already initialized.";

         return(false);
        }

      ArrayFree(
         m_lifecycles);

      m_lifecycle_count =
         0;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one canonical lifecycle.                              |
   //+------------------------------------------------------------------+
   bool Register(
      SFTSTradeLifecycle &lifecycle,
      string             &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Registry is not initialized.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycle(
            lifecycle,
            validation_error))
        {
         error_message =
            StringFormat(
               "Cannot register invalid Trade Lifecycle: %s",
               validation_error);

         return(false);
        }

      if(FindIndexByLifecycleIdInternal(
            lifecycle.lifecycle_id) >= 0)
        {
         error_message =
            StringFormat(
               "Trade Lifecycle ID %I64u is already registered.",
               lifecycle.lifecycle_id);

         return(false);
        }

      if(FindIndexByManagedPositionIdInternal(
            lifecycle.managed_position_id) >= 0)
        {
         error_message =
            StringFormat(
               "Managed-position ID %I64u already owns a Trade Lifecycle.",
               lifecycle.managed_position_id);

         return(false);
        }

      if(FindIndexByPositionTicketInternal(
            lifecycle.position_ticket) >= 0)
        {
         error_message =
            StringFormat(
               "Broker position ticket %I64u already owns a Trade Lifecycle.",
               lifecycle.position_ticket);

         return(false);
        }

      if(lifecycle.execution_record_id > 0 &&
         FindIndexByExecutionRecordIdInternal(
            lifecycle.execution_record_id) >= 0)
        {
         error_message =
            StringFormat(
               "Execution-record ID %I64u already owns a Trade Lifecycle.",
               lifecycle.execution_record_id);

         return(false);
        }

      if(lifecycle.execution_id > 0 &&
         FindIndexByExecutionIdInternal(
            lifecycle.execution_id) >= 0)
        {
         error_message =
            StringFormat(
               "Execution ID %I64u already owns a Trade Lifecycle.",
               lifecycle.execution_id);

         return(false);
        }

      if(m_lifecycle_count >=
         FTS_MAX_TRADE_LIFECYCLES)
        {
         error_message =
            "Trade Lifecycle Registry reached maximum capacity.";

         return(false);
        }

      const int new_size =
         m_lifecycle_count+
         1;

      if(ArrayResize(
            m_lifecycles,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Trade Lifecycle Registry storage.";

         return(false);
        }

      m_lifecycles[m_lifecycle_count] =
         lifecycle;

      m_lifecycle_count =
         new_size;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update one canonical lifecycle.                                |
   //+------------------------------------------------------------------+
   bool Update(
      SFTSTradeLifecycle &lifecycle,
      string             &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Registry is not initialized.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycle(
            lifecycle,
            validation_error))
        {
         error_message =
            StringFormat(
               "Cannot update invalid Trade Lifecycle: %s",
               validation_error);

         return(false);
        }

      const int index =
         FindIndexByLifecycleIdInternal(
            lifecycle.lifecycle_id);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "Trade Lifecycle ID %I64u is not registered.",
               lifecycle.lifecycle_id);

         return(false);
        }

      SFTSTradeLifecycle current =
         m_lifecycles[index];

      if(current.archived ||
         current.state ==
            FTS_TRADE_LIFECYCLE_ARCHIVED)
        {
         error_message =
            "Archived Trade Lifecycle cannot be modified.";

         return(false);
        }

      if(lifecycle.managed_position_id !=
            current.managed_position_id ||
         lifecycle.position_ticket !=
            current.position_ticket ||
         lifecycle.execution_record_id !=
            current.execution_record_id ||
         lifecycle.execution_id !=
            current.execution_id ||
         lifecycle.candidate_id !=
            current.candidate_id ||
         lifecycle.risk_decision_id !=
            current.risk_decision_id)
        {
         error_message =
            "Trade Lifecycle immutable provenance mutation is prohibited.";

         return(false);
        }

      if(lifecycle.opening_order_ticket !=
            current.opening_order_ticket ||
         lifecycle.opening_deal_ticket !=
            current.opening_deal_ticket)
        {
         error_message =
            "Trade Lifecycle opening-ticket mutation is prohibited.";

         return(false);
        }

      if(lifecycle.symbol !=
            current.symbol ||
         lifecycle.timeframe !=
            current.timeframe ||
         lifecycle.direction !=
            current.direction)
        {
         error_message =
            "Trade Lifecycle immutable market-context mutation is prohibited.";

         return(false);
        }

      if(MathAbs(
            lifecycle.initial_volume-
            current.initial_volume) >
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON)
        {
         error_message =
            "Trade Lifecycle initial volume is immutable.";

         return(false);
        }

      if(MathAbs(
            lifecycle.entry_price-
            current.entry_price) >
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON ||
         MathAbs(
            lifecycle.initial_stop_loss-
            current.initial_stop_loss) >
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON ||
         MathAbs(
            lifecycle.initial_risk_distance_price-
            current.initial_risk_distance_price) >
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON)
        {
         error_message =
            "Trade Lifecycle initial price geometry is immutable.";

         return(false);
        }

      if(lifecycle.current_volume >
         current.current_volume+
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON)
        {
         error_message =
            "Trade Lifecycle update attempts to increase current exposure.";

         return(false);
        }

      if(lifecycle.closed_volume+
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON <
         current.closed_volume)
        {
         error_message =
            "Trade Lifecycle update attempts to reduce accounted closed volume.";

         return(false);
        }

      if(lifecycle.registration_time !=
         current.registration_time)
        {
         error_message =
            "Trade Lifecycle registration time is immutable.";

         return(false);
        }

      if(lifecycle.latest_broker_sync_time <
         current.latest_broker_sync_time)
        {
         error_message =
            "Trade Lifecycle broker synchronization time moved backward.";

         return(false);
        }

      if(lifecycle.event_count <
         current.event_count)
        {
         error_message =
            "Trade Lifecycle event count cannot decrease.";

         return(false);
        }

      if(lifecycle.state !=
         current.state)
        {
         string transition_error =
            "";

         if(!FTSValidateTradeLifecycleTransition(
               current.state,
               lifecycle.state,
               transition_error))
           {
            error_message =
               StringFormat(
                  "Trade Lifecycle state transition is invalid: %s",
                  transition_error);

            return(false);
           }

         if(lifecycle.previous_state !=
            current.state)
           {
            error_message =
               "Trade Lifecycle previous state does not match canonical current state.";

            return(false);
           }

         if(lifecycle.transition_count <=
            current.transition_count)
           {
            error_message =
               "Trade Lifecycle transition count did not increase.";

            return(false);
           }

         if(lifecycle.latest_transition_time <
            current.latest_transition_time)
           {
            error_message =
               "Trade Lifecycle transition time moved backward.";

            return(false);
           }
        }
      else
        {
         if(lifecycle.transition_count !=
            current.transition_count)
           {
            error_message =
               "Trade Lifecycle transition count changed without a state transition.";

            return(false);
           }

         if(lifecycle.previous_state !=
            current.previous_state)
           {
            error_message =
               "Trade Lifecycle previous state changed without a state transition.";

            return(false);
           }
        }

      m_lifecycles[index] =
         lifecycle;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find lifecycle by lifecycle ID.                                 |
   //+------------------------------------------------------------------+
   bool FindByLifecycleId(
      const ulong          lifecycle_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      lifecycle.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByLifecycleIdInternal(
            lifecycle_id);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "No Trade Lifecycle matches lifecycle ID %I64u.",
               lifecycle_id);

         return(false);
        }

      lifecycle =
         m_lifecycles[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find lifecycle by managed-position ID.                          |
   //+------------------------------------------------------------------+
   bool FindByManagedPositionId(
      const ulong          managed_position_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      lifecycle.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByManagedPositionIdInternal(
            managed_position_id);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "No Trade Lifecycle matches managed-position ID %I64u.",
               managed_position_id);

         return(false);
        }

      lifecycle =
         m_lifecycles[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find lifecycle by broker position ticket.                       |
   //+------------------------------------------------------------------+
   bool FindByPositionTicket(
      const ulong          position_ticket,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      lifecycle.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByPositionTicketInternal(
            position_ticket);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "No Trade Lifecycle matches position ticket %I64u.",
               position_ticket);

         return(false);
        }

      lifecycle =
         m_lifecycles[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find lifecycle by execution-record ID.                          |
   //+------------------------------------------------------------------+
   bool FindByExecutionRecordId(
      const ulong          execution_record_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      lifecycle.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByExecutionRecordIdInternal(
            execution_record_id);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "No Trade Lifecycle matches execution-record ID %I64u.",
               execution_record_id);

         return(false);
        }

      lifecycle =
         m_lifecycles[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find lifecycle by execution ID.                                 |
   //+------------------------------------------------------------------+
   bool FindByExecutionId(
      const ulong          execution_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      lifecycle.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByExecutionIdInternal(
            execution_id);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "No Trade Lifecycle matches execution ID %I64u.",
               execution_id);

         return(false);
        }

      lifecycle =
         m_lifecycles[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether lifecycle ID exists.                             |
   //+------------------------------------------------------------------+
   bool ContainsLifecycleId(
      const ulong lifecycle_id)
     {
      return(
         FindIndexByLifecycleIdInternal(
            lifecycle_id) >= 0);
     }

   //+------------------------------------------------------------------+
   //| Return whether managed-position ID exists.                      |
   //+------------------------------------------------------------------+
   bool ContainsManagedPositionId(
      const ulong managed_position_id)
     {
      return(
         FindIndexByManagedPositionIdInternal(
            managed_position_id) >= 0);
     }

   //+------------------------------------------------------------------+
   //| Return whether broker position ticket exists.                   |
   //+------------------------------------------------------------------+
   bool ContainsPositionTicket(
      const ulong position_ticket)
     {
      return(
         FindIndexByPositionTicketInternal(
            position_ticket) >= 0);
     }

   //+------------------------------------------------------------------+
   //| Return whether execution-record ID exists.                      |
   //+------------------------------------------------------------------+
   bool ContainsExecutionRecordId(
      const ulong execution_record_id)
     {
      return(
         FindIndexByExecutionRecordIdInternal(
            execution_record_id) >= 0);
     }

   //+------------------------------------------------------------------+
   //| Return whether execution ID exists.                             |
   //+------------------------------------------------------------------+
   bool ContainsExecutionId(
      const ulong execution_id)
     {
      return(
         FindIndexByExecutionIdInternal(
            execution_id) >= 0);
     }

   //+------------------------------------------------------------------+
   //| Copy all lifecycles.                                           |
   //+------------------------------------------------------------------+
   bool CopyAll(
      SFTSTradeLifecycle &lifecycles[],
      int                &copied_count,
      string             &error_message)
     {
      return(
         CopyFiltered(
            0,
            lifecycles,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy active lifecycles.                                        |
   //+------------------------------------------------------------------+
   bool CopyActive(
      SFTSTradeLifecycle &lifecycles[],
      int                &copied_count,
      string             &error_message)
     {
      return(
         CopyFiltered(
            1,
            lifecycles,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy closed lifecycles.                                        |
   //+------------------------------------------------------------------+
   bool CopyClosed(
      SFTSTradeLifecycle &lifecycles[],
      int                &copied_count,
      string             &error_message)
     {
      return(
         CopyFiltered(
            2,
            lifecycles,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy archived lifecycles.                                      |
   //+------------------------------------------------------------------+
   bool CopyArchived(
      SFTSTradeLifecycle &lifecycles[],
      int                &copied_count,
      string             &error_message)
     {
      return(
         CopyFiltered(
            3,
            lifecycles,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return total lifecycle count.                                  |
   //+------------------------------------------------------------------+
   int LifecycleCount()
     {
      return(m_lifecycle_count);
     }

   //+------------------------------------------------------------------+
   //| Return active lifecycle count.                                 |
   //+------------------------------------------------------------------+
   int ActiveCount()
     {
      if(!m_initialized)
         return(0);

      int count =
         0;

      for(int i = 0;
          i < m_lifecycle_count;
          i++)
        {
         if(m_lifecycles[i].valid &&
            m_lifecycles[i].active &&
            !m_lifecycles[i].closed &&
            !m_lifecycles[i].archived)
            count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Return closed lifecycle count.                                 |
   //+------------------------------------------------------------------+
   int ClosedCount()
     {
      if(!m_initialized)
         return(0);

      int count =
         0;

      for(int i = 0;
          i < m_lifecycle_count;
          i++)
        {
         if(m_lifecycles[i].valid &&
            m_lifecycles[i].closed)
            count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Return archived lifecycle count.                               |
   //+------------------------------------------------------------------+
   int ArchivedCount()
     {
      if(!m_initialized)
         return(0);

      int count =
         0;

      for(int i = 0;
          i < m_lifecycle_count;
          i++)
        {
         if(m_lifecycles[i].valid &&
            m_lifecycles[i].archived)
            count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Shut down registry.                                            |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ArrayFree(
         m_lifecycles);

      m_lifecycle_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Trade Lifecycle Registration Coordinator.                        |
//+------------------------------------------------------------------+
class CFTSTradeLifecycleRegistrationCoordinator
  {
private:
   CFTSTradeLifecycleRegistry                m_registry;
   SFTSTradeLifecycleConfig                  m_config;
   SFTSTradeLifecycleRegistrationStatistics m_statistics;

   string                                    m_symbol;
   ENUM_TIMEFRAMES                           m_timeframe;

   ulong                                     m_next_lifecycle_id;

   bool                                      m_initialized;

   //+------------------------------------------------------------------+
   //| Increment classified rejection statistic.                       |
   //+------------------------------------------------------------------+
   void IncrementRejectionStatistic(
      const ENUM_FTS_TRADE_LIFECYCLE_REGISTRATION_RESULT result)
     {
      switch(result)
        {
         case FTS_TRADE_LIFECYCLE_REGISTRATION_INVALID_POSITION:
            m_statistics.invalid_position_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_SYMBOL_MISMATCH:
            m_statistics.symbol_mismatch_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_TIMEFRAME_MISMATCH:
            m_statistics.timeframe_mismatch_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_BROKER_NOT_CONFIRMED:
            m_statistics.broker_confirmation_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_RECOVERY_DISABLED:
            m_statistics.recovery_disabled_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_LIFECYCLE:
            m_statistics.duplicate_lifecycle_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_MANAGED_POSITION:
            m_statistics.duplicate_managed_position_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_POSITION_TICKET:
            m_statistics.duplicate_position_ticket_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_EXECUTION_RECORD:
            m_statistics.duplicate_execution_record_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_EXECUTION_ID:
            m_statistics.duplicate_execution_id_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_CAPACITY_REACHED:
            m_statistics.capacity_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_ID_OVERFLOW:
            m_statistics.identifier_overflow_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_BUILD_FAILED:
            m_statistics.build_failures++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_STORAGE_FAILED:
            m_statistics.storage_failures++;
            break;

         case FTS_TRADE_LIFECYCLE_REGISTRATION_INTERNAL_ERROR:
            m_statistics.internal_failures++;
            break;

         default:
            m_statistics.internal_failures++;
            break;
        }
     }

   //+------------------------------------------------------------------+
   //| Build and record one rejected registration.                     |
   //+------------------------------------------------------------------+
   bool RejectRegistration(
      SFTSManagedPosition                              &managed_position,
      const ENUM_FTS_TRADE_LIFECYCLE_REGISTRATION_RESULT result,
      const string                                      message,
      const bool                                        duplicate,
      SFTSTradeLifecycleRegistrationResult             &registration_result,
      string                                           &error_message)
     {
      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      registration_result.Reset();

      registration_result.managed_position_id =
         managed_position.managed_position_id;

      registration_result.position_ticket =
         managed_position.position_ticket;

      registration_result.execution_record_id =
         managed_position.execution_record_id;

      registration_result.execution_id =
         managed_position.execution_id;

      registration_result.result =
         result;

      registration_result.registration_time =
         current_time;

      registration_result.accepted =
         false;

      registration_result.duplicate =
         duplicate;

      registration_result.hard_veto =
         true;

      registration_result.valid =
         true;

      registration_result.message =
         message;

      registration_result.error_message =
         message;

      m_statistics.rejected_registrations++;

      m_statistics.latest_rejection_time =
         current_time;

      m_statistics.last_error =
         message;

      IncrementRejectionStatistic(
         result);

      error_message =
         message;

      return(false);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeLifecycleRegistrationCoordinator()
     {
      m_config.SetDefaults();

      m_statistics.Reset();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_next_lifecycle_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize registration coordinator.                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                  symbol,
      const ENUM_TIMEFRAMES         timeframe,
      SFTSTradeLifecycleConfig     &configuration,
      string                       &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Lifecycle Registration Coordinator is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Trade Lifecycle Registration Coordinator symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Trade Lifecycle Registration Coordinator timeframe is invalid.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            StringFormat(
               "Trade Lifecycle configuration is invalid: %s",
               configuration_error);

         return(false);
        }

      if(!m_registry.Initialize(
            error_message))
         return(false);

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         m_registry.Shutdown();

         error_message =
            "Unable to resolve Trade Lifecycle initialization time.";

         return(false);
        }

      m_config =
         configuration;

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_next_lifecycle_id =
         1;

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one managed position.                                 |
   //+------------------------------------------------------------------+
   bool RegisterManagedPosition(
      SFTSManagedPosition                   &managed_position,
      SFTSTradeLifecycle                   &lifecycle,
      SFTSTradeLifecycleRegistrationResult &registration_result,
      string                               &error_message)
     {
      lifecycle.Reset();
      registration_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Registration Coordinator is not initialized.";

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      m_statistics.registration_attempts++;

      m_statistics.latest_attempt_time =
         current_time;

      string position_error =
         "";

      if(m_config.require_managed_position_validation &&
         !FTSValidateManagedPosition(
            managed_position,
            position_error))
        {
         return(
            RejectRegistration(
               managed_position,
               FTS_TRADE_LIFECYCLE_REGISTRATION_INVALID_POSITION,
               StringFormat(
                  "Managed position is invalid for lifecycle registration: %s",
                  position_error),
               false,
               registration_result,
               error_message));
        }

      if(m_config.enforce_symbol_match &&
         managed_position.symbol !=
         m_symbol)
        {
         return(
            RejectRegistration(
               managed_position,
               FTS_TRADE_LIFECYCLE_REGISTRATION_SYMBOL_MISMATCH,
               StringFormat(
                  "Managed-position symbol %s does not match lifecycle symbol %s.",
                  managed_position.symbol,
                  m_symbol),
               false,
               registration_result,
               error_message));
        }

      const ENUM_TIMEFRAMES position_timeframe =
         FTSResolveTimeframe(
            managed_position.timeframe);

      if(position_timeframe !=
         m_timeframe)
        {
         return(
            RejectRegistration(
               managed_position,
               FTS_TRADE_LIFECYCLE_REGISTRATION_TIMEFRAME_MISMATCH,
               StringFormat(
                  "Managed-position timeframe %s does not match lifecycle timeframe %s.",
                  EnumToString(
                     position_timeframe),
                  EnumToString(
                     m_timeframe)),
               false,
               registration_result,
               error_message));
        }

      if(m_config.require_broker_position_confirmation &&
         (!managed_position.broker_position_present ||
          managed_position.position_ticket == 0 ||
          !managed_position.active ||
          managed_position.closed))
        {
         return(
            RejectRegistration(
               managed_position,
               FTS_TRADE_LIFECYCLE_REGISTRATION_BROKER_NOT_CONFIRMED,
               "Managed position lacks confirmed active broker exposure.",
               false,
               registration_result,
               error_message));
        }

      if(!managed_position.execution_provenance_valid &&
         !managed_position.recovered)
        {
         return(
            RejectRegistration(
               managed_position,
               FTS_TRADE_LIFECYCLE_REGISTRATION_INVALID_POSITION,
               "Managed position lacks execution provenance and is not recovered.",
               false,
               registration_result,
               error_message));
        }

      if(managed_position.recovered &&
         !m_config.allow_recovery_registration)
        {
         return(
            RejectRegistration(
               managed_position,
               FTS_TRADE_LIFECYCLE_REGISTRATION_RECOVERY_DISABLED,
               "Recovered managed-position lifecycle registration is disabled.",
               false,
               registration_result,
               error_message));
        }

      if(m_config.reject_duplicate_registration)
        {
         if(m_registry.ContainsManagedPositionId(
               managed_position.managed_position_id))
           {
            return(
               RejectRegistration(
                  managed_position,
                  FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_MANAGED_POSITION,
                  "Managed-position ID already owns a Trade Lifecycle.",
                  true,
                  registration_result,
                  error_message));
           }

         if(m_registry.ContainsPositionTicket(
               managed_position.position_ticket))
           {
            return(
               RejectRegistration(
                  managed_position,
                  FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_POSITION_TICKET,
                  "Broker position ticket already owns a Trade Lifecycle.",
                  true,
                  registration_result,
                  error_message));
           }

         if(managed_position.execution_record_id > 0 &&
            m_registry.ContainsExecutionRecordId(
               managed_position.execution_record_id))
           {
            return(
               RejectRegistration(
                  managed_position,
                  FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_EXECUTION_RECORD,
                  "Execution-record ID already owns a Trade Lifecycle.",
                  true,
                  registration_result,
                  error_message));
           }

         if(managed_position.execution_id > 0 &&
            m_registry.ContainsExecutionId(
               managed_position.execution_id))
           {
            return(
               RejectRegistration(
                  managed_position,
                  FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_EXECUTION_ID,
                  "Execution ID already owns a Trade Lifecycle.",
                  true,
                  registration_result,
                  error_message));
           }
        }

      if(m_registry.LifecycleCount() >=
         FTS_MAX_TRADE_LIFECYCLES)
        {
         return(
            RejectRegistration(
               managed_position,
               FTS_TRADE_LIFECYCLE_REGISTRATION_CAPACITY_REACHED,
               "Trade Lifecycle Registry reached maximum capacity.",
               false,
               registration_result,
               error_message));
        }

      if(m_next_lifecycle_id == 0)
        {
         return(
            RejectRegistration(
               managed_position,
               FTS_TRADE_LIFECYCLE_REGISTRATION_ID_OVERFLOW,
               "Trade Lifecycle identifier overflow.",
               false,
               registration_result,
               error_message));
        }

      const ulong allocated_lifecycle_id =
         m_next_lifecycle_id;

      if(m_registry.ContainsLifecycleId(
            allocated_lifecycle_id))
        {
         return(
            RejectRegistration(
               managed_position,
               FTS_TRADE_LIFECYCLE_REGISTRATION_DUPLICATE_LIFECYCLE,
               "Allocated Trade Lifecycle ID already exists.",
               true,
               registration_result,
               error_message));
        }

      SFTSTradeLifecycle built_lifecycle;
      built_lifecycle.Reset();

      string build_error =
         "";

      if(!FTSBuildTradeLifecycleFromManagedPosition(
            allocated_lifecycle_id,
            managed_position,
            built_lifecycle,
            build_error))
        {
         return(
            RejectRegistration(
               managed_position,
               FTS_TRADE_LIFECYCLE_REGISTRATION_BUILD_FAILED,
               StringFormat(
                  "Unable to build Trade Lifecycle: %s",
                  build_error),
               false,
               registration_result,
               error_message));
        }

      string storage_error =
         "";

      if(!m_registry.Register(
            built_lifecycle,
            storage_error))
        {
         return(
            RejectRegistration(
               managed_position,
               FTS_TRADE_LIFECYCLE_REGISTRATION_STORAGE_FAILED,
               StringFormat(
                  "Unable to store Trade Lifecycle: %s",
                  storage_error),
               false,
               registration_result,
               error_message));
        }

      m_next_lifecycle_id++;

      lifecycle =
         built_lifecycle;

      registration_result.lifecycle_id =
         lifecycle.lifecycle_id;

      registration_result.managed_position_id =
         lifecycle.managed_position_id;

      registration_result.position_ticket =
         lifecycle.position_ticket;

      registration_result.execution_record_id =
         lifecycle.execution_record_id;

      registration_result.execution_id =
         lifecycle.execution_id;

      registration_result.result =
         FTS_TRADE_LIFECYCLE_REGISTRATION_ACCEPTED;

      registration_result.registration_time =
         current_time;

      registration_result.accepted =
         true;

      registration_result.duplicate =
         false;

      registration_result.hard_veto =
         false;

      registration_result.valid =
         true;

      registration_result.message =
         StringFormat(
            "Trade Lifecycle %I64u registered for managed position %I64u and broker ticket %I64u.",
            lifecycle.lifecycle_id,
            lifecycle.managed_position_id,
            lifecycle.position_ticket);

      registration_result.error_message =
         "";

      m_statistics.accepted_registrations++;

      m_statistics.latest_success_time =
         current_time;

      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register without returning detailed registration result.       |
   //+------------------------------------------------------------------+
   bool RegisterManagedPosition(
      SFTSManagedPosition &managed_position,
      SFTSTradeLifecycle &lifecycle,
      string             &error_message)
     {
      SFTSTradeLifecycleRegistrationResult registration_result;
      registration_result.Reset();

      return(
         RegisterManagedPosition(
            managed_position,
            lifecycle,
            registration_result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Update one lifecycle.                                          |
   //+------------------------------------------------------------------+
   bool UpdateLifecycle(
      SFTSTradeLifecycle &lifecycle,
      string             &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Registration Coordinator is not initialized.";

         return(false);
        }

      return(
         m_registry.Update(
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Get lifecycle by lifecycle ID.                                 |
   //+------------------------------------------------------------------+
   bool GetByLifecycleId(
      const ulong          lifecycle_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      return(
         m_registry.FindByLifecycleId(
            lifecycle_id,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Get lifecycle by managed-position ID.                          |
   //+------------------------------------------------------------------+
   bool GetByManagedPositionId(
      const ulong          managed_position_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      return(
         m_registry.FindByManagedPositionId(
            managed_position_id,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Get lifecycle by position ticket.                              |
   //+------------------------------------------------------------------+
   bool GetByPositionTicket(
      const ulong          position_ticket,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      return(
         m_registry.FindByPositionTicket(
            position_ticket,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Get lifecycle by execution-record ID.                          |
   //+------------------------------------------------------------------+
   bool GetByExecutionRecordId(
      const ulong          execution_record_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      return(
         m_registry.FindByExecutionRecordId(
            execution_record_id,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Get lifecycle by execution ID.                                 |
   //+------------------------------------------------------------------+
   bool GetByExecutionId(
      const ulong          execution_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      return(
         m_registry.FindByExecutionId(
            execution_id,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy all lifecycles.                                           |
   //+------------------------------------------------------------------+
   bool CopyAll(
      SFTSTradeLifecycle &lifecycles[],
      int                &copied_count,
      string             &error_message)
     {
      return(
         m_registry.CopyAll(
            lifecycles,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy active lifecycles.                                        |
   //+------------------------------------------------------------------+
   bool CopyActive(
      SFTSTradeLifecycle &lifecycles[],
      int                &copied_count,
      string             &error_message)
     {
      return(
         m_registry.CopyActive(
            lifecycles,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy closed lifecycles.                                        |
   //+------------------------------------------------------------------+
   bool CopyClosed(
      SFTSTradeLifecycle &lifecycles[],
      int                &copied_count,
      string             &error_message)
     {
      return(
         m_registry.CopyClosed(
            lifecycles,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy archived lifecycles.                                      |
   //+------------------------------------------------------------------+
   bool CopyArchived(
      SFTSTradeLifecycle &lifecycles[],
      int                &copied_count,
      string             &error_message)
     {
      return(
         m_registry.CopyArchived(
            lifecycles,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return registration statistics.                                |
   //+------------------------------------------------------------------+
   bool GetRegistrationStatistics(
      SFTSTradeLifecycleRegistrationStatistics &statistics,
      string                                   &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Registration Coordinator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleRegistrationStatistics(
            statistics,
            validation_error))
        {
         error_message =
            StringFormat(
               "Trade Lifecycle registration statistics are inconsistent: %s",
               validation_error);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return total lifecycle count.                                  |
   //+------------------------------------------------------------------+
   int LifecycleCount()
     {
      return(
         m_registry.LifecycleCount());
     }

   //+------------------------------------------------------------------+
   //| Return active lifecycle count.                                 |
   //+------------------------------------------------------------------+
   int ActiveCount()
     {
      return(
         m_registry.ActiveCount());
     }

   //+------------------------------------------------------------------+
   //| Return closed lifecycle count.                                 |
   //+------------------------------------------------------------------+
   int ClosedCount()
     {
      return(
         m_registry.ClosedCount());
     }

   //+------------------------------------------------------------------+
   //| Return archived lifecycle count.                               |
   //+------------------------------------------------------------------+
   int ArchivedCount()
     {
      return(
         m_registry.ArchivedCount());
     }

   //+------------------------------------------------------------------+
   //| Shut down registration coordinator.                            |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_registry.Shutdown();

      m_config.SetDefaults();

      m_statistics.Reset();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_next_lifecycle_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Phase 20 Part 3 - Lifecycle State Machine and Transitions         |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Transition-processing outcome.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_RESULT
  {
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_NONE = 0,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_APPLIED,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_NO_CHANGE,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_REQUEST,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_LIFECYCLE,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_POSITION,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_IDENTITY_MISMATCH,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_STATE,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_REASON,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_EXPOSURE_INCREASE,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_VOLUME_ACCOUNTING_ERROR,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_CLOSE_REASON_REQUIRED,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_RECONCILIATION_REQUIRED,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_ARCHIVED_IMMUTABLE,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_REGISTRY_UPDATE_FAILED,
   FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| One requested lifecycle transition.                              |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleTransitionRequest
  {
   ulong lifecycle_id;
   ulong managed_position_id;
   ulong position_ticket;

   ENUM_FTS_TRADE_LIFECYCLE_STATE current_state;
   ENUM_FTS_TRADE_LIFECYCLE_STATE requested_state;

   ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON reason;
   ENUM_FTS_TRADE_LIFECYCLE_EVENT_TYPE event_type;
   ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class;

   double requested_current_volume;
   double requested_closed_volume;
   double requested_stop_loss;
   double requested_take_profit;
   double requested_close_price;

   double realized_profit_delta;
   double realized_swap_delta;
   double realized_commission_delta;

   ulong closing_order_ticket;
   ulong closing_deal_ticket;

   datetime request_time;
   datetime broker_sync_time;

   bool broker_position_present;
   bool broker_state_confirmed;
   bool recovered;
   bool reconciliation_required;
   bool explicit_request;
   bool valid;

   string description;
   string error_message;

   void Reset()
     {
      lifecycle_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      current_state =
         FTS_TRADE_LIFECYCLE_NONE;

      requested_state =
         FTS_TRADE_LIFECYCLE_NONE;

      reason =
         FTS_TRADE_LIFECYCLE_REASON_NONE;

      event_type =
         FTS_TRADE_LIFECYCLE_EVENT_NONE;

      close_class =
         FTS_TRADE_LIFECYCLE_CLOSE_NONE;

      requested_current_volume =
         0.0;

      requested_closed_volume =
         0.0;

      requested_stop_loss =
         0.0;

      requested_take_profit =
         0.0;

      requested_close_price =
         0.0;

      realized_profit_delta =
         0.0;

      realized_swap_delta =
         0.0;

      realized_commission_delta =
         0.0;

      closing_order_ticket =
         0;

      closing_deal_ticket =
         0;

      request_time =
         0;

      broker_sync_time =
         0;

      broker_position_present =
         false;

      broker_state_confirmed =
         false;

      recovered =
         false;

      reconciliation_required =
         false;

      explicit_request =
         false;

      valid =
         false;

      description =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| One lifecycle transition result.                                 |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleTransitionResult
  {
   ulong transition_id;
   ulong lifecycle_id;
   ulong managed_position_id;
   ulong position_ticket;

   ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_RESULT result;

   ENUM_FTS_TRADE_LIFECYCLE_STATE state_before;
   ENUM_FTS_TRADE_LIFECYCLE_STATE state_after;

   ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON reason;
   ENUM_FTS_TRADE_LIFECYCLE_EVENT_TYPE event_type;
   ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class;

   double volume_before;
   double volume_after;
   double closed_volume_before;
   double closed_volume_after;

   datetime transition_time;

   bool applied;
   bool state_changed;
   bool exposure_reduced;
   bool reconciliation_entered;
   bool terminal_state_entered;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      transition_id =
         0;

      lifecycle_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      result =
         FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_NONE;

      state_before =
         FTS_TRADE_LIFECYCLE_NONE;

      state_after =
         FTS_TRADE_LIFECYCLE_NONE;

      reason =
         FTS_TRADE_LIFECYCLE_REASON_NONE;

      event_type =
         FTS_TRADE_LIFECYCLE_EVENT_NONE;

      close_class =
         FTS_TRADE_LIFECYCLE_CLOSE_NONE;

      volume_before =
         0.0;

      volume_after =
         0.0;

      closed_volume_before =
         0.0;

      closed_volume_after =
         0.0;

      transition_time =
         0;

      applied =
         false;

      state_changed =
         false;

      exposure_reduced =
         false;

      reconciliation_entered =
         false;

      terminal_state_entered =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Lifecycle transition statistics.                                 |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleTransitionStatistics
  {
   ulong transition_attempts;
   ulong applied_transitions;
   ulong no_change_synchronizations;
   ulong rejected_transitions;

   ulong invalid_request_rejections;
   ulong invalid_lifecycle_rejections;
   ulong invalid_position_rejections;
   ulong identity_mismatch_rejections;
   ulong invalid_state_rejections;
   ulong invalid_reason_rejections;
   ulong exposure_increase_rejections;
   ulong volume_accounting_rejections;
   ulong close_reason_rejections;
   ulong reconciliation_entries;
   ulong archived_immutability_rejections;
   ulong registry_update_failures;
   ulong internal_failures;

   ulong registered_to_open;
   ulong protection_transitions;
   ulong break_even_transitions;
   ulong trailing_transitions;
   ulong partial_close_transitions;
   ulong close_pending_transitions;
   ulong closed_transitions;
   ulong recovered_transitions;
   ulong archived_transitions;

   datetime initialization_time;
   datetime latest_attempt_time;
   datetime latest_success_time;
   datetime latest_rejection_time;
   datetime latest_reconciliation_time;
   datetime latest_close_time;

   string last_error;

   void Reset()
     {
      transition_attempts =
         0;

      applied_transitions =
         0;

      no_change_synchronizations =
         0;

      rejected_transitions =
         0;

      invalid_request_rejections =
         0;

      invalid_lifecycle_rejections =
         0;

      invalid_position_rejections =
         0;

      identity_mismatch_rejections =
         0;

      invalid_state_rejections =
         0;

      invalid_reason_rejections =
         0;

      exposure_increase_rejections =
         0;

      volume_accounting_rejections =
         0;

      close_reason_rejections =
         0;

      reconciliation_entries =
         0;

      archived_immutability_rejections =
         0;

      registry_update_failures =
         0;

      internal_failures =
         0;

      registered_to_open =
         0;

      protection_transitions =
         0;

      break_even_transitions =
         0;

      trailing_transitions =
         0;

      partial_close_transitions =
         0;

      close_pending_transitions =
         0;

      closed_transitions =
         0;

      recovered_transitions =
         0;

      archived_transitions =
         0;

      initialization_time =
         0;

      latest_attempt_time =
         0;

      latest_success_time =
         0;

      latest_rejection_time =
         0;

      latest_reconciliation_time =
         0;

      latest_close_time =
         0;

      last_error =
         "";
     }

   double SuccessRatePercent()
     {
      const ulong completed =
         applied_transitions+
         no_change_synchronizations+
         rejected_transitions;

      if(completed == 0)
         return(0.0);

      return(
         (double)(
            applied_transitions+
            no_change_synchronizations)/
         (double)completed*
         100.0);
     }
  };

//+------------------------------------------------------------------+
//| Convert transition result to text.                               |
//+------------------------------------------------------------------+
string FTSTradeLifecycleTransitionResultToString(
   const ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_RESULT result)
  {
   switch(result)
     {
      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_NONE:
         return("NONE");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_APPLIED:
         return("APPLIED");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_NO_CHANGE:
         return("NO_CHANGE");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_REQUEST:
         return("INVALID_REQUEST");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_LIFECYCLE:
         return("INVALID_LIFECYCLE");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_POSITION:
         return("INVALID_POSITION");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_IDENTITY_MISMATCH:
         return("IDENTITY_MISMATCH");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_STATE:
         return("INVALID_STATE");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_REASON:
         return("INVALID_REASON");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_EXPOSURE_INCREASE:
         return("EXPOSURE_INCREASE");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_VOLUME_ACCOUNTING_ERROR:
         return("VOLUME_ACCOUNTING_ERROR");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_CLOSE_REASON_REQUIRED:
         return("CLOSE_REASON_REQUIRED");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_ARCHIVED_IMMUTABLE:
         return("ARCHIVED_IMMUTABLE");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_REGISTRY_UPDATE_FAILED:
         return("REGISTRY_UPDATE_FAILED");

      case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Resolve event type from destination state and reason.            |
//+------------------------------------------------------------------+
ENUM_FTS_TRADE_LIFECYCLE_EVENT_TYPE
FTSResolveTradeLifecycleEventType(
   const ENUM_FTS_TRADE_LIFECYCLE_STATE             destination_state,
   const ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON reason)
  {
   if(destination_state ==
      FTS_TRADE_LIFECYCLE_REGISTERED)
     {
      return(
         FTS_TRADE_LIFECYCLE_EVENT_REGISTERED);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_OPEN)
     {
      return(
         FTS_TRADE_LIFECYCLE_EVENT_OPEN_CONFIRMED);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_PROTECTED)
     {
      return(
         FTS_TRADE_LIFECYCLE_EVENT_PROTECTION_CONFIRMED);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_BREAK_EVEN)
     {
      return(
         FTS_TRADE_LIFECYCLE_EVENT_BREAK_EVEN_APPLIED);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_TRAILING)
     {
      return(
         FTS_TRADE_LIFECYCLE_EVENT_TRAILING_APPLIED);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED)
     {
      return(
         FTS_TRADE_LIFECYCLE_EVENT_PARTIAL_CLOSE_APPLIED);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_CLOSE_PENDING)
     {
      return(
         FTS_TRADE_LIFECYCLE_EVENT_CLOSE_REQUESTED);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_RECOVERED)
     {
      return(
         FTS_TRADE_LIFECYCLE_EVENT_RECOVERED);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED)
     {
      return(
         FTS_TRADE_LIFECYCLE_EVENT_RECONCILIATION_REQUIRED);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_ERROR)
     {
      return(
         FTS_TRADE_LIFECYCLE_EVENT_ERROR);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_ARCHIVED)
     {
      return(
         FTS_TRADE_LIFECYCLE_EVENT_ARCHIVED);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_CLOSED)
     {
      switch(reason)
        {
         case FTS_TRADE_LIFECYCLE_REASON_TAKE_PROFIT:
            return(
               FTS_TRADE_LIFECYCLE_EVENT_TAKE_PROFIT_CLOSED);

         case FTS_TRADE_LIFECYCLE_REASON_STOP_LOSS:
            return(
               FTS_TRADE_LIFECYCLE_EVENT_STOP_LOSS_CLOSED);

         case FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE:
            return(
               FTS_TRADE_LIFECYCLE_EVENT_MANUAL_CLOSED);

         case FTS_TRADE_LIFECYCLE_REASON_MARGIN_STOP_OUT:
            return(
               FTS_TRADE_LIFECYCLE_EVENT_MARGIN_CLOSED);

         case FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE:
         case FTS_TRADE_LIFECYCLE_REASON_POSITION_NOT_FOUND:
            return(
               FTS_TRADE_LIFECYCLE_EVENT_BROKER_CLOSED);

         default:
            return(
               FTS_TRADE_LIFECYCLE_EVENT_CLOSE_CONFIRMED);
        }
     }

   return(
      FTS_TRADE_LIFECYCLE_EVENT_NONE);
  }

//+------------------------------------------------------------------+
//| Resolve close class from transition reason.                      |
//+------------------------------------------------------------------+
ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS
FTSResolveTradeLifecycleCloseClass(
   const ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON reason)
  {
   switch(reason)
     {
      case FTS_TRADE_LIFECYCLE_REASON_TAKE_PROFIT:
         return(
            FTS_TRADE_LIFECYCLE_CLOSE_TAKE_PROFIT);

      case FTS_TRADE_LIFECYCLE_REASON_STOP_LOSS:
         return(
            FTS_TRADE_LIFECYCLE_CLOSE_STOP_LOSS);

      case FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE:
         return(
            FTS_TRADE_LIFECYCLE_CLOSE_MANUAL);

      case FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE:
      case FTS_TRADE_LIFECYCLE_REASON_POSITION_NOT_FOUND:
         return(
            FTS_TRADE_LIFECYCLE_CLOSE_BROKER);

      case FTS_TRADE_LIFECYCLE_REASON_MARGIN_STOP_OUT:
         return(
            FTS_TRADE_LIFECYCLE_CLOSE_MARGIN);

      case FTS_TRADE_LIFECYCLE_REASON_EMERGENCY_RISK_CLOSE:
         return(
            FTS_TRADE_LIFECYCLE_CLOSE_EMERGENCY_RISK);

      case FTS_TRADE_LIFECYCLE_REASON_BROKER_STATE_MISMATCH:
         return(
            FTS_TRADE_LIFECYCLE_CLOSE_RECONCILIATION);

      default:
         return(
            FTS_TRADE_LIFECYCLE_CLOSE_NONE);
     }
  }

//+------------------------------------------------------------------+
//| Validate transition reason against destination state.            |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleTransitionReason(
   const ENUM_FTS_TRADE_LIFECYCLE_STATE             destination_state,
   const ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON reason,
   string                                           &error_message)
  {
   error_message =
      "";

   if(reason <=
         FTS_TRADE_LIFECYCLE_REASON_NONE ||
      reason >
         FTS_TRADE_LIFECYCLE_REASON_ARCHIVE_COMPLETED)
     {
      error_message =
         "Trade Lifecycle transition reason is invalid.";

      return(false);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_REGISTERED)
     {
      if(reason !=
         FTS_TRADE_LIFECYCLE_REASON_POSITION_REGISTERED)
        {
         error_message =
            "Registered lifecycle state requires POSITION_REGISTERED reason.";

         return(false);
        }

      return(true);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_OPEN)
     {
      const bool valid_reason =
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_BROKER_OPEN_CONFIRMED ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_STATE_RECOVERY;

      if(!valid_reason)
        {
         error_message =
            "Open lifecycle state requires broker confirmation or recovery reason.";

         return(false);
        }

      return(true);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_PROTECTED)
     {
      if(reason !=
         FTS_TRADE_LIFECYCLE_REASON_STOP_PROTECTION_ACTIVE)
        {
         error_message =
            "Protected lifecycle state requires STOP_PROTECTION_ACTIVE reason.";

         return(false);
        }

      return(true);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_BREAK_EVEN)
     {
      if(reason !=
         FTS_TRADE_LIFECYCLE_REASON_BREAK_EVEN_ACTIVE)
        {
         error_message =
            "Break-even lifecycle state requires BREAK_EVEN_ACTIVE reason.";

         return(false);
        }

      return(true);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_TRAILING)
     {
      if(reason !=
         FTS_TRADE_LIFECYCLE_REASON_TRAILING_ACTIVE)
        {
         error_message =
            "Trailing lifecycle state requires TRAILING_ACTIVE reason.";

         return(false);
        }

      return(true);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED)
     {
      if(reason !=
         FTS_TRADE_LIFECYCLE_REASON_PARTIAL_EXIT)
        {
         error_message =
            "Partially closed lifecycle state requires PARTIAL_EXIT reason.";

         return(false);
        }

      return(true);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_CLOSE_PENDING)
     {
      if(reason !=
         FTS_TRADE_LIFECYCLE_REASON_FULL_CLOSE_REQUESTED)
        {
         error_message =
            "Close-pending lifecycle state requires FULL_CLOSE_REQUESTED reason.";

         return(false);
        }

      return(true);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_CLOSED)
     {
      const bool valid_close_reason =
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_TAKE_PROFIT ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_STOP_LOSS ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_MARGIN_STOP_OUT ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_EMERGENCY_RISK_CLOSE ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_POSITION_NOT_FOUND ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_BROKER_STATE_MISMATCH;

      if(!valid_close_reason)
        {
         error_message =
            "Closed lifecycle state requires an explicit closure reason.";

         return(false);
        }

      return(true);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_RECOVERED)
     {
      const bool valid_recovery_reason =
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_TERMINAL_RESTART ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_STATE_RECOVERY;

      if(!valid_recovery_reason)
        {
         error_message =
            "Recovered lifecycle state requires terminal restart or recovery reason.";

         return(false);
        }

      return(true);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED)
     {
      const bool valid_reconciliation_reason =
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_BROKER_STATE_MISMATCH ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_POSITION_NOT_FOUND ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_INTERNAL_ERROR;

      if(!valid_reconciliation_reason)
        {
         error_message =
            "Reconciliation state requires broker mismatch, missing position, or internal error reason.";

         return(false);
        }

      return(true);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_ERROR)
     {
      const bool valid_error_reason =
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_INVALID_TRANSITION ||
         reason ==
            FTS_TRADE_LIFECYCLE_REASON_INTERNAL_ERROR;

      if(!valid_error_reason)
        {
         error_message =
            "Lifecycle error state requires invalid-transition or internal-error reason.";

         return(false);
        }

      return(true);
     }

   if(destination_state ==
      FTS_TRADE_LIFECYCLE_ARCHIVED)
     {
      if(reason !=
         FTS_TRADE_LIFECYCLE_REASON_ARCHIVE_COMPLETED)
        {
         error_message =
            "Archived lifecycle state requires ARCHIVE_COMPLETED reason.";

         return(false);
        }

      return(true);
     }

   error_message =
      "Destination lifecycle state is invalid for reason validation.";

   return(false);
  }

//+------------------------------------------------------------------+
//| Validate one transition request.                                 |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleTransitionRequest(
   SFTSTradeLifecycleTransitionRequest &request,
   string                              &error_message)
  {
   error_message =
      "";

   if(!request.valid)
     {
      error_message =
         "Trade Lifecycle transition request is not marked valid.";

      return(false);
     }

   if(request.lifecycle_id == 0 ||
      request.managed_position_id == 0 ||
      request.position_ticket == 0)
     {
      error_message =
         "Trade Lifecycle transition-request identifiers are invalid.";

      return(false);
     }

   if(request.current_state <=
         FTS_TRADE_LIFECYCLE_NONE ||
      request.current_state >
         FTS_TRADE_LIFECYCLE_ARCHIVED ||
      request.requested_state <=
         FTS_TRADE_LIFECYCLE_NONE ||
      request.requested_state >
         FTS_TRADE_LIFECYCLE_ARCHIVED)
     {
      error_message =
         "Trade Lifecycle transition-request states are invalid.";

      return(false);
     }

   if(request.request_time <= 0)
     {
      error_message =
         "Trade Lifecycle transition-request time is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         request.requested_current_volume) ||
      !MathIsValidNumber(
         request.requested_closed_volume) ||
      request.requested_current_volume < 0.0 ||
      request.requested_closed_volume < 0.0)
     {
      error_message =
         "Trade Lifecycle transition-request volumes are invalid.";

      return(false);
     }

   string reason_error =
      "";

   if(!FTSValidateTradeLifecycleTransitionReason(
         request.requested_state,
         request.reason,
         reason_error))
     {
      error_message =
         reason_error;

      return(false);
     }

   if(request.event_type ==
      FTS_TRADE_LIFECYCLE_EVENT_NONE)
     {
      error_message =
         "Trade Lifecycle transition request lacks event type.";

      return(false);
     }

   if(request.requested_state ==
         FTS_TRADE_LIFECYCLE_CLOSED &&
      request.close_class ==
         FTS_TRADE_LIFECYCLE_CLOSE_NONE)
     {
      error_message =
         "Closed lifecycle transition request lacks close classification.";

      return(false);
     }

   if(request.requested_state ==
         FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED &&
      !request.reconciliation_required)
     {
      error_message =
         "Reconciliation transition request lacks reconciliation flag.";

      return(false);
     }

   if(request.requested_state !=
         FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED &&
      request.reconciliation_required &&
      request.requested_state !=
         FTS_TRADE_LIFECYCLE_ERROR)
     {
      error_message =
         "Transition request contains an unexpected reconciliation flag.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one transition result.                                  |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleTransitionResult(
   SFTSTradeLifecycleTransitionResult &transition_result,
   string                             &error_message)
  {
   error_message =
      "";

   if(!transition_result.valid)
     {
      error_message =
         "Trade Lifecycle transition result is not marked valid.";

      return(false);
     }

   if(transition_result.transition_id == 0 ||
      transition_result.lifecycle_id == 0 ||
      transition_result.managed_position_id == 0 ||
      transition_result.position_ticket == 0)
     {
      error_message =
         "Trade Lifecycle transition-result identifiers are invalid.";

      return(false);
     }

   if(transition_result.result <=
         FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_NONE ||
      transition_result.result >
         FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Trade Lifecycle transition-result classification is invalid.";

      return(false);
     }

   if(transition_result.transition_time <= 0)
     {
      error_message =
         "Trade Lifecycle transition-result time is invalid.";

      return(false);
     }

   if(transition_result.applied)
     {
      if(transition_result.result !=
         FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_APPLIED)
        {
         error_message =
            "Applied lifecycle transition has inconsistent result classification.";

         return(false);
        }

      if(!transition_result.state_changed)
        {
         error_message =
            "Applied lifecycle transition does not report a state change.";

         return(false);
        }

      if(transition_result.state_before ==
         transition_result.state_after)
        {
         error_message =
            "Applied lifecycle transition has identical before and after states.";

         return(false);
        }
     }

   if(transition_result.result ==
         FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_NO_CHANGE &&
      transition_result.state_changed)
     {
      error_message =
         "No-change lifecycle result reports a state change.";

      return(false);
     }

   if(transition_result.volume_after >
      transition_result.volume_before+
      FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON)
     {
      error_message =
         "Lifecycle transition result increased exposure.";

      return(false);
     }

   if(transition_result.closed_volume_after+
      FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON <
      transition_result.closed_volume_before)
     {
      error_message =
         "Lifecycle transition result reduced accounted closed volume.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate transition statistics.                                  |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleTransitionStatistics(
   SFTSTradeLifecycleTransitionStatistics &statistics,
   string                                 &error_message)
  {
   error_message =
      "";

   const ulong completed =
      statistics.applied_transitions+
      statistics.no_change_synchronizations+
      statistics.rejected_transitions;

   if(completed >
      statistics.transition_attempts)
     {
      error_message =
         "Completed lifecycle transition operations exceed attempts.";

      return(false);
     }

   const ulong classified_rejections =
      statistics.invalid_request_rejections+
      statistics.invalid_lifecycle_rejections+
      statistics.invalid_position_rejections+
      statistics.identity_mismatch_rejections+
      statistics.invalid_state_rejections+
      statistics.invalid_reason_rejections+
      statistics.exposure_increase_rejections+
      statistics.volume_accounting_rejections+
      statistics.close_reason_rejections+
      statistics.archived_immutability_rejections+
      statistics.registry_update_failures+
      statistics.internal_failures;

   if(classified_rejections >
      statistics.rejected_transitions)
     {
      error_message =
         "Classified lifecycle transition rejections exceed total rejections.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Lifecycle state machine.                                         |
//+------------------------------------------------------------------+
class CFTSTradeLifecycleStateMachine
  {
private:
   bool m_initialized;

   //+------------------------------------------------------------------+
   //| Detect whether any partial exit is complete.                    |
   //+------------------------------------------------------------------+
   bool HasAppliedPartialExit(
      SFTSManagedPosition &position)
     {
      if(position.realized_closed_volume >
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON)
         return(true);

      for(int i = 0;
          i < FTS_MAX_POSITION_PARTIAL_EXITS;
          i++)
        {
         if(position.partial_exits[i].applied ||
            position.partial_exits[i].state ==
               FTS_PARTIAL_EXIT_APPLIED ||
            position.partial_exits[i].state ==
               FTS_PARTIAL_EXIT_COMPLETED)
            return(true);
        }

      return(false);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeLifecycleStateMachine()
     {
      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize lifecycle state machine.                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Lifecycle State Machine is already initialized.";

         return(false);
        }

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve lifecycle state from managed position.                  |
   //+------------------------------------------------------------------+
   bool ResolveStateFromManagedPosition(
      SFTSManagedPosition             &position,
      ENUM_FTS_TRADE_LIFECYCLE_STATE &resolved_state,
      ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON &reason,
      string                          &error_message)
     {
      resolved_state =
         FTS_TRADE_LIFECYCLE_NONE;

      reason =
         FTS_TRADE_LIFECYCLE_REASON_NONE;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle State Machine is not initialized.";

         return(false);
        }

      string position_error =
         "";

      if(!FTSValidateManagedPosition(
            position,
            position_error))
        {
         error_message =
            StringFormat(
               "Managed position is invalid for lifecycle resolution: %s",
               position_error);

         return(false);
        }

      if(position.reconciliation_required ||
         position.state ==
            FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED)
        {
         resolved_state =
            FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED;

         reason =
            position.broker_position_present ?
            FTS_TRADE_LIFECYCLE_REASON_BROKER_STATE_MISMATCH :
            FTS_TRADE_LIFECYCLE_REASON_POSITION_NOT_FOUND;

         return(true);
        }

      if(position.closed ||
         position.state ==
            FTS_MANAGED_POSITION_CLOSED ||
         position.current_volume <=
            FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON)
        {
         resolved_state =
            FTS_TRADE_LIFECYCLE_CLOSED;

         reason =
            FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE;

         return(true);
        }

      if(position.state ==
         FTS_MANAGED_POSITION_CLOSE_PENDING)
        {
         resolved_state =
            FTS_TRADE_LIFECYCLE_CLOSE_PENDING;

         reason =
            FTS_TRADE_LIFECYCLE_REASON_FULL_CLOSE_REQUESTED;

         return(true);
        }

      if(position.trailing_state ==
            FTS_TRAILING_ACTIVE ||
         position.trailing_state ==
            FTS_TRAILING_REQUESTED ||
         position.trailing_state ==
            FTS_TRAILING_APPLIED ||
         position.state ==
            FTS_MANAGED_POSITION_TRAILING)
        {
         resolved_state =
            FTS_TRADE_LIFECYCLE_TRAILING;

         reason =
            FTS_TRADE_LIFECYCLE_REASON_TRAILING_ACTIVE;

         return(true);
        }

      if(position.break_even_state ==
            FTS_BREAK_EVEN_REQUESTED ||
         position.break_even_state ==
            FTS_BREAK_EVEN_APPLIED ||
         position.state ==
            FTS_MANAGED_POSITION_BREAK_EVEN)
        {
         resolved_state =
            FTS_TRADE_LIFECYCLE_BREAK_EVEN;

         reason =
            FTS_TRADE_LIFECYCLE_REASON_BREAK_EVEN_ACTIVE;

         return(true);
        }

      if(HasAppliedPartialExit(
            position) ||
         position.state ==
            FTS_MANAGED_POSITION_PARTIALLY_CLOSED)
        {
         resolved_state =
            FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED;

         reason =
            FTS_TRADE_LIFECYCLE_REASON_PARTIAL_EXIT;

         return(true);
        }

      if(position.recovered ||
         position.state ==
            FTS_MANAGED_POSITION_RECOVERED)
        {
         resolved_state =
            FTS_TRADE_LIFECYCLE_RECOVERED;

         reason =
            FTS_TRADE_LIFECYCLE_REASON_STATE_RECOVERY;

         return(true);
        }

      if(position.current_stop_loss > 0.0)
        {
         resolved_state =
            FTS_TRADE_LIFECYCLE_PROTECTED;

         reason =
            FTS_TRADE_LIFECYCLE_REASON_STOP_PROTECTION_ACTIVE;

         return(true);
        }

      resolved_state =
         FTS_TRADE_LIFECYCLE_OPEN;

      reason =
         FTS_TRADE_LIFECYCLE_REASON_BROKER_OPEN_CONFIRMED;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build transition request from managed position.                 |
   //+------------------------------------------------------------------+
   bool BuildTransitionRequest(
      SFTSTradeLifecycle                  &lifecycle,
      SFTSManagedPosition                 &position,
      SFTSTradeLifecycleTransitionRequest &request,
      string                              &error_message)
     {
      request.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle State Machine is not initialized.";

         return(false);
        }

      string lifecycle_error =
         "";

      if(!FTSValidateTradeLifecycle(
            lifecycle,
            lifecycle_error))
        {
         error_message =
            StringFormat(
               "Lifecycle is invalid for transition construction: %s",
               lifecycle_error);

         return(false);
        }

      string position_error =
         "";

      if(!FTSValidateManagedPosition(
            position,
            position_error))
        {
         error_message =
            StringFormat(
               "Managed position is invalid for transition construction: %s",
               position_error);

         return(false);
        }

      if(lifecycle.managed_position_id !=
            position.managed_position_id ||
         lifecycle.position_ticket !=
            position.position_ticket ||
         lifecycle.execution_record_id !=
            position.execution_record_id ||
         lifecycle.execution_id !=
            position.execution_id)
        {
         error_message =
            "Lifecycle and managed-position identities do not match.";

         return(false);
        }

      ENUM_FTS_TRADE_LIFECYCLE_STATE resolved_state =
         FTS_TRADE_LIFECYCLE_NONE;

      ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON resolved_reason =
         FTS_TRADE_LIFECYCLE_REASON_NONE;

      if(!ResolveStateFromManagedPosition(
            position,
            resolved_state,
            resolved_reason,
            error_message))
         return(false);

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve lifecycle transition request time.";

         return(false);
        }

      request.lifecycle_id =
         lifecycle.lifecycle_id;

      request.managed_position_id =
         lifecycle.managed_position_id;

      request.position_ticket =
         lifecycle.position_ticket;

      request.current_state =
         lifecycle.state;

      request.requested_state =
         resolved_state;

      request.reason =
         resolved_reason;

      request.event_type =
         FTSResolveTradeLifecycleEventType(
            resolved_state,
            resolved_reason);

      request.close_class =
         resolved_state ==
            FTS_TRADE_LIFECYCLE_CLOSED ?
         FTSResolveTradeLifecycleCloseClass(
            resolved_reason) :
         FTS_TRADE_LIFECYCLE_CLOSE_NONE;

      request.requested_current_volume =
         position.current_volume;

      request.requested_closed_volume =
         position.realized_closed_volume;

      request.requested_stop_loss =
         position.current_stop_loss;

      request.requested_take_profit =
         position.current_take_profit;

      request.requested_close_price =
         resolved_state ==
            FTS_TRADE_LIFECYCLE_CLOSED ?
         position.current_price :
         0.0;

      request.realized_profit_delta =
         0.0;

      request.realized_swap_delta =
         0.0;

      request.realized_commission_delta =
         0.0;

      request.closing_order_ticket =
         0;

      request.closing_deal_ticket =
         0;

      request.request_time =
         current_time;

      request.broker_sync_time =
         position.last_refresh_time;

      request.broker_position_present =
         position.broker_position_present;

      request.broker_state_confirmed =
         position.broker_position_present &&
         !position.reconciliation_required;

      request.recovered =
         position.recovered;

      request.reconciliation_required =
         position.reconciliation_required;

      request.explicit_request =
         false;

      request.description =
         StringFormat(
            "Synchronize lifecycle %I64u from state %s to %s using managed position %I64u.",
            lifecycle.lifecycle_id,
            FTSTradeLifecycleStateToString(
               lifecycle.state),
            FTSTradeLifecycleStateToString(
               resolved_state),
            position.managed_position_id);

      request.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleTransitionRequest(
            request,
            validation_error))
        {
         request.valid =
            false;

         request.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Apply one validated transition to a lifecycle copy.             |
   //+------------------------------------------------------------------+
   bool ApplyTransition(
      SFTSTradeLifecycle                  &lifecycle,
      SFTSTradeLifecycleTransitionRequest &request,
      SFTSTradeLifecycle                  &updated_lifecycle,
      string                              &error_message)
     {
      updated_lifecycle.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle State Machine is not initialized.";

         return(false);
        }

      string lifecycle_error =
         "";

      if(!FTSValidateTradeLifecycle(
            lifecycle,
            lifecycle_error))
        {
         error_message =
            StringFormat(
               "Lifecycle is invalid for transition: %s",
               lifecycle_error);

         return(false);
        }

      string request_error =
         "";

      if(!FTSValidateTradeLifecycleTransitionRequest(
            request,
            request_error))
        {
         error_message =
            StringFormat(
               "Lifecycle transition request is invalid: %s",
               request_error);

         return(false);
        }

      if(lifecycle.lifecycle_id !=
            request.lifecycle_id ||
         lifecycle.managed_position_id !=
            request.managed_position_id ||
         lifecycle.position_ticket !=
            request.position_ticket)
        {
         error_message =
            "Lifecycle transition request identity does not match lifecycle.";

         return(false);
        }

      if(lifecycle.state !=
         request.current_state)
        {
         error_message =
            "Lifecycle transition request current state is stale.";

         return(false);
        }

      if(lifecycle.archived ||
         lifecycle.state ==
            FTS_TRADE_LIFECYCLE_ARCHIVED)
        {
         error_message =
            "Archived Trade Lifecycle cannot transition.";

         return(false);
        }

      if(request.requested_current_volume >
         lifecycle.current_volume+
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON)
        {
         error_message =
            "Lifecycle transition attempts to increase exposure.";

         return(false);
        }

      if(request.requested_closed_volume+
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON <
         lifecycle.closed_volume)
        {
         error_message =
            "Lifecycle transition reduces accounted closed volume.";

         return(false);
        }

      if(request.requested_current_volume+
         request.requested_closed_volume >
         lifecycle.initial_volume+
         0.0001)
        {
         error_message =
            "Lifecycle transition volume accounting exceeds initial volume.";

         return(false);
        }

      const bool state_changed =
         request.requested_state !=
         lifecycle.state;

      if(state_changed)
        {
         string transition_error =
            "";

         if(!FTSValidateTradeLifecycleTransition(
               lifecycle.state,
               request.requested_state,
               transition_error))
           {
            error_message =
               transition_error;

            return(false);
           }
        }

      updated_lifecycle =
         lifecycle;

      updated_lifecycle.current_volume =
         request.requested_current_volume;

      updated_lifecycle.closed_volume =
         request.requested_closed_volume;

      updated_lifecycle.current_stop_loss =
         request.requested_stop_loss;

      updated_lifecycle.current_take_profit =
         request.requested_take_profit;

      updated_lifecycle.broker_position_present =
         request.broker_position_present;

      updated_lifecycle.broker_state_confirmed =
         request.broker_state_confirmed;

      updated_lifecycle.recovered =
         request.recovered;

      updated_lifecycle.reconciliation_required =
         request.reconciliation_required;

      if(request.broker_sync_time >
         updated_lifecycle.latest_broker_sync_time)
        {
         updated_lifecycle.latest_broker_sync_time =
            request.broker_sync_time;
        }

      updated_lifecycle.realized_profit +=
         request.realized_profit_delta;

      updated_lifecycle.realized_swap +=
         request.realized_swap_delta;

      updated_lifecycle.realized_commission +=
         request.realized_commission_delta;

      if(state_changed)
        {
         updated_lifecycle.previous_state =
            lifecycle.state;

         updated_lifecycle.state =
            request.requested_state;

         updated_lifecycle.latest_transition_reason =
            request.reason;

         updated_lifecycle.latest_transition_time =
            request.request_time;

         updated_lifecycle.transition_count =
            lifecycle.transition_count+
            1;
        }

      if(updated_lifecycle.state ==
         FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED)
        {
         updated_lifecycle.reconciliation_state =
            FTS_TRADE_LIFECYCLE_RECONCILIATION_PENDING;

         updated_lifecycle.reconciliation_required =
            true;

         updated_lifecycle.active =
            false;

         updated_lifecycle.closed =
            false;

         updated_lifecycle.archived =
            false;
        }
      else
      if(updated_lifecycle.state ==
         FTS_TRADE_LIFECYCLE_CLOSED)
        {
         updated_lifecycle.reconciliation_state =
            FTS_TRADE_LIFECYCLE_RECONCILIATION_MATCHED;

         updated_lifecycle.reconciliation_required =
            false;

         updated_lifecycle.current_volume =
            0.0;

         updated_lifecycle.closed_volume =
            updated_lifecycle.initial_volume;

         updated_lifecycle.close_class =
            request.close_class;

         updated_lifecycle.close_price =
            request.requested_close_price;

         updated_lifecycle.closing_order_ticket =
            request.closing_order_ticket;

         updated_lifecycle.closing_deal_ticket =
            request.closing_deal_ticket;

         updated_lifecycle.close_time =
            request.request_time;

         updated_lifecycle.active =
            false;

         updated_lifecycle.closed =
            true;

         updated_lifecycle.archived =
            false;

         updated_lifecycle.broker_position_present =
            false;
        }
      else
      if(updated_lifecycle.state ==
         FTS_TRADE_LIFECYCLE_ARCHIVED)
        {
         updated_lifecycle.reconciliation_state =
            FTS_TRADE_LIFECYCLE_RECONCILIATION_MATCHED;

         updated_lifecycle.reconciliation_required =
            false;

         updated_lifecycle.active =
            false;

         updated_lifecycle.closed =
            true;

         updated_lifecycle.archived =
            true;

         updated_lifecycle.archive_time =
            request.request_time;
        }
      else
      if(updated_lifecycle.state ==
         FTS_TRADE_LIFECYCLE_ERROR)
        {
         updated_lifecycle.active =
            false;

         updated_lifecycle.closed =
            false;

         updated_lifecycle.archived =
            false;
        }
      else
        {
         updated_lifecycle.reconciliation_state =
            FTS_TRADE_LIFECYCLE_RECONCILIATION_MATCHED;

         updated_lifecycle.reconciliation_required =
            false;

         updated_lifecycle.active =
            true;

         updated_lifecycle.closed =
            false;

         updated_lifecycle.archived =
            false;

         updated_lifecycle.close_class =
            FTS_TRADE_LIFECYCLE_CLOSE_NONE;

         updated_lifecycle.close_price =
            0.0;

         updated_lifecycle.close_time =
            0;
        }

      updated_lifecycle.summary =
         StringFormat(
            "lifecycle_id=%I64u managed_id=%I64u ticket=%I64u "
            "previous=%s state=%s reason=%s initial_volume=%.8f "
            "current_volume=%.8f closed_volume=%.8f current_sl=%.10f "
            "current_tp=%.10f broker_present=%s broker_confirmed=%s "
            "reconciliation=%s active=%s closed=%s archived=%s",
            updated_lifecycle.lifecycle_id,
            updated_lifecycle.managed_position_id,
            updated_lifecycle.position_ticket,
            FTSTradeLifecycleStateToString(
               updated_lifecycle.previous_state),
            FTSTradeLifecycleStateToString(
               updated_lifecycle.state),
            FTSTradeLifecycleReasonToString(
               updated_lifecycle.latest_transition_reason),
            updated_lifecycle.initial_volume,
            updated_lifecycle.current_volume,
            updated_lifecycle.closed_volume,
            updated_lifecycle.current_stop_loss,
            updated_lifecycle.current_take_profit,
            updated_lifecycle.broker_position_present ?
               "true" :
               "false",
            updated_lifecycle.broker_state_confirmed ?
               "true" :
               "false",
            updated_lifecycle.reconciliation_required ?
               "true" :
               "false",
            updated_lifecycle.active ?
               "true" :
               "false",
            updated_lifecycle.closed ?
               "true" :
               "false",
            updated_lifecycle.archived ?
               "true" :
               "false");

      updated_lifecycle.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycle(
            updated_lifecycle,
            validation_error))
        {
         updated_lifecycle.valid =
            false;

         updated_lifecycle.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down lifecycle state machine.                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Lifecycle transition coordinator.                                |
//+------------------------------------------------------------------+
class CFTSTradeLifecycleTransitionCoordinator
  {
private:
   CFTSTradeLifecycleRegistrationCoordinator m_registration;
   CFTSTradeLifecycleStateMachine             m_state_machine;

   SFTSTradeLifecycleConfig                   m_config;
   SFTSTradeLifecycleTransitionStatistics     m_statistics;

   string                                     m_symbol;
   ENUM_TIMEFRAMES                            m_timeframe;

   ulong                                      m_next_transition_id;

   bool                                       m_initialized;

   //+------------------------------------------------------------------+
   //| Increment rejection classification.                             |
   //+------------------------------------------------------------------+
   void IncrementRejectionStatistic(
      const ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_RESULT result)
     {
      switch(result)
        {
         case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_REQUEST:
            m_statistics.invalid_request_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_LIFECYCLE:
            m_statistics.invalid_lifecycle_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_POSITION:
            m_statistics.invalid_position_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_IDENTITY_MISMATCH:
            m_statistics.identity_mismatch_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_STATE:
            m_statistics.invalid_state_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_REASON:
            m_statistics.invalid_reason_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_EXPOSURE_INCREASE:
            m_statistics.exposure_increase_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_VOLUME_ACCOUNTING_ERROR:
            m_statistics.volume_accounting_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_CLOSE_REASON_REQUIRED:
            m_statistics.close_reason_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_ARCHIVED_IMMUTABLE:
            m_statistics.archived_immutability_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_REGISTRY_UPDATE_FAILED:
            m_statistics.registry_update_failures++;
            break;

         default:
            m_statistics.internal_failures++;
            break;
        }
     }

   //+------------------------------------------------------------------+
   //| Record rejected transition.                                     |
   //+------------------------------------------------------------------+
   bool RejectTransition(
      SFTSTradeLifecycle                  &lifecycle,
      const ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_RESULT result,
      const string                         message,
      SFTSTradeLifecycleTransitionResult  &transition_result,
      string                              &error_message)
     {
      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      transition_result.Reset();

      transition_result.transition_id =
         m_next_transition_id;

      if(m_next_transition_id > 0)
         m_next_transition_id++;

      transition_result.lifecycle_id =
         lifecycle.lifecycle_id;

      transition_result.managed_position_id =
         lifecycle.managed_position_id;

      transition_result.position_ticket =
         lifecycle.position_ticket;

      transition_result.result =
         result;

      transition_result.state_before =
         lifecycle.state;

      transition_result.state_after =
         lifecycle.state;

      transition_result.reason =
         FTS_TRADE_LIFECYCLE_REASON_NONE;

      transition_result.event_type =
         FTS_TRADE_LIFECYCLE_EVENT_NONE;

      transition_result.close_class =
         lifecycle.close_class;

      transition_result.volume_before =
         lifecycle.current_volume;

      transition_result.volume_after =
         lifecycle.current_volume;

      transition_result.closed_volume_before =
         lifecycle.closed_volume;

      transition_result.closed_volume_after =
         lifecycle.closed_volume;

      transition_result.transition_time =
         current_time;

      transition_result.applied =
         false;

      transition_result.state_changed =
         false;

      transition_result.exposure_reduced =
         false;

      transition_result.reconciliation_entered =
         false;

      transition_result.terminal_state_entered =
         false;

      transition_result.valid =
         true;

      transition_result.message =
         message;

      transition_result.error_message =
         message;

      m_statistics.rejected_transitions++;

      m_statistics.latest_rejection_time =
         current_time;

      m_statistics.last_error =
         message;

      IncrementRejectionStatistic(
         result);

      error_message =
         message;

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Increment successful destination-state statistic.              |
   //+------------------------------------------------------------------+
   void IncrementDestinationStatistic(
      const ENUM_FTS_TRADE_LIFECYCLE_STATE state)
     {
      switch(state)
        {
         case FTS_TRADE_LIFECYCLE_OPEN:
            m_statistics.registered_to_open++;
            break;

         case FTS_TRADE_LIFECYCLE_PROTECTED:
            m_statistics.protection_transitions++;
            break;

         case FTS_TRADE_LIFECYCLE_BREAK_EVEN:
            m_statistics.break_even_transitions++;
            break;

         case FTS_TRADE_LIFECYCLE_TRAILING:
            m_statistics.trailing_transitions++;
            break;

         case FTS_TRADE_LIFECYCLE_PARTIALLY_CLOSED:
            m_statistics.partial_close_transitions++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSE_PENDING:
            m_statistics.close_pending_transitions++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSED:
            m_statistics.closed_transitions++;
            break;

         case FTS_TRADE_LIFECYCLE_RECOVERED:
            m_statistics.recovered_transitions++;
            break;

         case FTS_TRADE_LIFECYCLE_ARCHIVED:
            m_statistics.archived_transitions++;
            break;

         default:
            break;
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeLifecycleTransitionCoordinator()
     {
      m_config.SetDefaults();

      m_statistics.Reset();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_next_transition_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize transition coordinator.                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                  symbol,
      const ENUM_TIMEFRAMES         timeframe,
      SFTSTradeLifecycleConfig     &configuration,
      string                       &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Lifecycle Transition Coordinator is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Trade Lifecycle Transition Coordinator symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Trade Lifecycle Transition Coordinator timeframe is invalid.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            StringFormat(
               "Trade Lifecycle configuration is invalid: %s",
               configuration_error);

         return(false);
        }

      if(!m_registration.Initialize(
            symbol,
            resolved_timeframe,
            configuration,
            error_message))
         return(false);

      if(!m_state_machine.Initialize(
            error_message))
        {
         m_registration.Shutdown();

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         m_state_machine.Shutdown();
         m_registration.Shutdown();

         error_message =
            "Unable to resolve Trade Lifecycle transition initialization time.";

         return(false);
        }

      m_config =
         configuration;

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_next_transition_id =
         1;

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one managed position.                                 |
   //+------------------------------------------------------------------+
   bool RegisterManagedPosition(
      SFTSManagedPosition                   &managed_position,
      SFTSTradeLifecycle                   &lifecycle,
      SFTSTradeLifecycleRegistrationResult &registration_result,
      string                               &error_message)
     {
      if(!m_initialized)
        {
         lifecycle.Reset();
         registration_result.Reset();

         error_message =
            "Trade Lifecycle Transition Coordinator is not initialized.";

         return(false);
        }

      return(
         m_registration.RegisterManagedPosition(
            managed_position,
            lifecycle,
            registration_result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Synchronize lifecycle from managed-position state.             |
   //+------------------------------------------------------------------+
   bool SynchronizeManagedPosition(
      SFTSManagedPosition                 &managed_position,
      SFTSTradeLifecycle                  &updated_lifecycle,
      SFTSTradeLifecycleTransitionResult  &transition_result,
      string                              &error_message)
     {
      updated_lifecycle.Reset();
      transition_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Transition Coordinator is not initialized.";

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      m_statistics.transition_attempts++;

      m_statistics.latest_attempt_time =
         current_time;

      SFTSTradeLifecycle current_lifecycle;
      current_lifecycle.Reset();

      string lookup_error =
         "";

      if(!m_registration.GetByManagedPositionId(
            managed_position.managed_position_id,
            current_lifecycle,
            lookup_error))
        {
         SFTSTradeLifecycle empty_lifecycle;
         empty_lifecycle.Reset();

         empty_lifecycle.managed_position_id =
            managed_position.managed_position_id;

         empty_lifecycle.position_ticket =
            managed_position.position_ticket;

         return(
            RejectTransition(
               empty_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_LIFECYCLE,
               StringFormat(
                  "Unable to load canonical Trade Lifecycle: %s",
                  lookup_error),
               transition_result,
               error_message));
        }

      string position_error =
         "";

      if(!FTSValidateManagedPosition(
            managed_position,
            position_error))
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_POSITION,
               StringFormat(
                  "Managed position is invalid for lifecycle synchronization: %s",
                  position_error),
               transition_result,
               error_message));
        }

      if(current_lifecycle.managed_position_id !=
            managed_position.managed_position_id ||
         current_lifecycle.position_ticket !=
            managed_position.position_ticket ||
         current_lifecycle.execution_record_id !=
            managed_position.execution_record_id ||
         current_lifecycle.execution_id !=
            managed_position.execution_id)
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_IDENTITY_MISMATCH,
               "Managed position and canonical lifecycle identities do not match.",
               transition_result,
               error_message));
        }

      if(current_lifecycle.archived ||
         current_lifecycle.state ==
            FTS_TRADE_LIFECYCLE_ARCHIVED)
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_ARCHIVED_IMMUTABLE,
               "Archived lifecycle cannot synchronize from a managed position.",
               transition_result,
               error_message));
        }

      if(managed_position.current_volume >
         current_lifecycle.current_volume+
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON)
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_EXPOSURE_INCREASE,
               "Managed-position synchronization detected an exposure increase.",
               transition_result,
               error_message));
        }

      if(managed_position.realized_closed_volume+
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON <
         current_lifecycle.closed_volume)
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_VOLUME_ACCOUNTING_ERROR,
               "Managed-position synchronization reduced accounted closed volume.",
               transition_result,
               error_message));
        }

      SFTSTradeLifecycleTransitionRequest request;
      request.Reset();

      string request_error =
         "";

      if(!m_state_machine.BuildTransitionRequest(
            current_lifecycle,
            managed_position,
            request,
            request_error))
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_REQUEST,
               StringFormat(
                  "Unable to build lifecycle transition request: %s",
                  request_error),
               transition_result,
               error_message));
        }

      const bool state_changed =
         request.requested_state !=
         current_lifecycle.state;

      if(state_changed)
        {
         string transition_error =
            "";

         if(!FTSValidateTradeLifecycleTransition(
               current_lifecycle.state,
               request.requested_state,
               transition_error))
           {
            return(
               RejectTransition(
                  current_lifecycle,
                  FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_STATE,
                  StringFormat(
                     "Lifecycle state transition is invalid: %s",
                     transition_error),
                  transition_result,
                  error_message));
           }
        }

      SFTSTradeLifecycle candidate_lifecycle;
      candidate_lifecycle.Reset();

      string apply_error =
         "";

      if(!m_state_machine.ApplyTransition(
            current_lifecycle,
            request,
            candidate_lifecycle,
            apply_error))
        {
         ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_RESULT failure_result =
            FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INTERNAL_ERROR;

         if(StringFind(
               apply_error,
               "increase exposure") >= 0)
           {
            failure_result =
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_EXPOSURE_INCREASE;
           }
         else
         if(StringFind(
               apply_error,
               "closed volume") >= 0 ||
            StringFind(
               apply_error,
               "volume accounting") >= 0)
           {
            failure_result =
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_VOLUME_ACCOUNTING_ERROR;
           }
         else
         if(StringFind(
               apply_error,
               "Archived") >= 0)
           {
            failure_result =
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_ARCHIVED_IMMUTABLE;
           }
         else
         if(StringFind(
               apply_error,
               "transition") >= 0)
           {
            failure_result =
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_STATE;
           }

         return(
            RejectTransition(
               current_lifecycle,
               failure_result,
               StringFormat(
                  "Unable to apply lifecycle transition: %s",
                  apply_error),
               transition_result,
               error_message));
        }

      string update_error =
         "";

      if(!m_registration.UpdateLifecycle(
            candidate_lifecycle,
            update_error))
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_REGISTRY_UPDATE_FAILED,
               StringFormat(
                  "Unable to commit lifecycle transition: %s",
                  update_error),
               transition_result,
               error_message));
        }

      updated_lifecycle =
         candidate_lifecycle;

      transition_result.transition_id =
         m_next_transition_id;

      if(m_next_transition_id > 0)
         m_next_transition_id++;

      transition_result.lifecycle_id =
         current_lifecycle.lifecycle_id;

      transition_result.managed_position_id =
         current_lifecycle.managed_position_id;

      transition_result.position_ticket =
         current_lifecycle.position_ticket;

      transition_result.result =
         state_changed ?
         FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_APPLIED :
         FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_NO_CHANGE;

      transition_result.state_before =
         current_lifecycle.state;

      transition_result.state_after =
         candidate_lifecycle.state;

      transition_result.reason =
         request.reason;

      transition_result.event_type =
         request.event_type;

      transition_result.close_class =
         request.close_class;

      transition_result.volume_before =
         current_lifecycle.current_volume;

      transition_result.volume_after =
         candidate_lifecycle.current_volume;

      transition_result.closed_volume_before =
         current_lifecycle.closed_volume;

      transition_result.closed_volume_after =
         candidate_lifecycle.closed_volume;

      transition_result.transition_time =
         current_time;

      transition_result.applied =
         state_changed;

      transition_result.state_changed =
         state_changed;

      transition_result.exposure_reduced =
         candidate_lifecycle.current_volume+
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON <
         current_lifecycle.current_volume;

      transition_result.reconciliation_entered =
         candidate_lifecycle.state ==
         FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED;

      transition_result.terminal_state_entered =
         FTSTradeLifecycleStateIsTerminal(
            candidate_lifecycle.state);

      transition_result.message =
         state_changed ?
         StringFormat(
            "Trade Lifecycle %I64u transitioned from %s to %s.",
            candidate_lifecycle.lifecycle_id,
            FTSTradeLifecycleStateToString(
               current_lifecycle.state),
            FTSTradeLifecycleStateToString(
               candidate_lifecycle.state)) :
         StringFormat(
            "Trade Lifecycle %I64u synchronized without state change.",
            candidate_lifecycle.lifecycle_id);

      transition_result.valid =
         true;

      string result_error =
         "";

      if(!FTSValidateTradeLifecycleTransitionResult(
            transition_result,
            result_error))
        {
         m_statistics.internal_failures++;
         m_statistics.rejected_transitions++;
         m_statistics.latest_rejection_time =
            current_time;

         m_statistics.last_error =
            result_error;

         error_message =
            result_error;

         return(false);
        }

      if(state_changed)
        {
         m_statistics.applied_transitions++;

         IncrementDestinationStatistic(
            candidate_lifecycle.state);
        }
      else
        {
         m_statistics.no_change_synchronizations++;
        }

      if(transition_result.reconciliation_entered)
        {
         m_statistics.reconciliation_entries++;

         m_statistics.latest_reconciliation_time =
            current_time;
        }

      if(candidate_lifecycle.state ==
         FTS_TRADE_LIFECYCLE_CLOSED)
        {
         m_statistics.latest_close_time =
            current_time;
        }

      m_statistics.latest_success_time =
         current_time;

      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Apply one explicit lifecycle transition.                       |
   //+------------------------------------------------------------------+
   bool TransitionExplicitly(
      SFTSTradeLifecycleTransitionRequest &request,
      SFTSTradeLifecycle                  &updated_lifecycle,
      SFTSTradeLifecycleTransitionResult  &transition_result,
      string                              &error_message)
     {
      updated_lifecycle.Reset();
      transition_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Transition Coordinator is not initialized.";

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      m_statistics.transition_attempts++;

      m_statistics.latest_attempt_time =
         current_time;

      SFTSTradeLifecycle current_lifecycle;
      current_lifecycle.Reset();

      string lookup_error =
         "";

      if(!m_registration.GetByLifecycleId(
            request.lifecycle_id,
            current_lifecycle,
            lookup_error))
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_LIFECYCLE,
               StringFormat(
                  "Unable to load lifecycle for explicit transition: %s",
                  lookup_error),
               transition_result,
               error_message));
        }

      string request_error =
         "";

      if(!FTSValidateTradeLifecycleTransitionRequest(
            request,
            request_error))
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_REQUEST,
               StringFormat(
                  "Explicit lifecycle transition request is invalid: %s",
                  request_error),
               transition_result,
               error_message));
        }

      if(!request.explicit_request)
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_REQUEST,
               "Explicit transition API requires explicit_request=true.",
               transition_result,
               error_message));
        }

      if(current_lifecycle.lifecycle_id !=
            request.lifecycle_id ||
         current_lifecycle.managed_position_id !=
            request.managed_position_id ||
         current_lifecycle.position_ticket !=
            request.position_ticket)
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_IDENTITY_MISMATCH,
               "Explicit lifecycle transition identity does not match canonical record.",
               transition_result,
               error_message));
        }

      if(request.requested_state ==
            FTS_TRADE_LIFECYCLE_CLOSED &&
         request.close_class ==
            FTS_TRADE_LIFECYCLE_CLOSE_NONE)
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_CLOSE_REASON_REQUIRED,
               "Explicit close transition requires close classification.",
               transition_result,
               error_message));
        }

      SFTSTradeLifecycle candidate_lifecycle;
      candidate_lifecycle.Reset();

      string apply_error =
         "";

      if(!m_state_machine.ApplyTransition(
            current_lifecycle,
            request,
            candidate_lifecycle,
            apply_error))
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_INVALID_STATE,
               StringFormat(
                  "Explicit lifecycle transition failed: %s",
                  apply_error),
               transition_result,
               error_message));
        }

      string update_error =
         "";

      if(!m_registration.UpdateLifecycle(
            candidate_lifecycle,
            update_error))
        {
         return(
            RejectTransition(
               current_lifecycle,
               FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_REGISTRY_UPDATE_FAILED,
               StringFormat(
                  "Unable to commit explicit lifecycle transition: %s",
                  update_error),
               transition_result,
               error_message));
        }

      updated_lifecycle =
         candidate_lifecycle;

      transition_result.transition_id =
         m_next_transition_id;

      if(m_next_transition_id > 0)
         m_next_transition_id++;

      transition_result.lifecycle_id =
         candidate_lifecycle.lifecycle_id;

      transition_result.managed_position_id =
         candidate_lifecycle.managed_position_id;

      transition_result.position_ticket =
         candidate_lifecycle.position_ticket;

      transition_result.result =
         FTS_TRADE_LIFECYCLE_TRANSITION_RESULT_APPLIED;

      transition_result.state_before =
         current_lifecycle.state;

      transition_result.state_after =
         candidate_lifecycle.state;

      transition_result.reason =
         request.reason;

      transition_result.event_type =
         request.event_type;

      transition_result.close_class =
         request.close_class;

      transition_result.volume_before =
         current_lifecycle.current_volume;

      transition_result.volume_after =
         candidate_lifecycle.current_volume;

      transition_result.closed_volume_before =
         current_lifecycle.closed_volume;

      transition_result.closed_volume_after =
         candidate_lifecycle.closed_volume;

      transition_result.transition_time =
         current_time;

      transition_result.applied =
         true;

      transition_result.state_changed =
         true;

      transition_result.exposure_reduced =
         candidate_lifecycle.current_volume+
         FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON <
         current_lifecycle.current_volume;

      transition_result.reconciliation_entered =
         candidate_lifecycle.state ==
         FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED;

      transition_result.terminal_state_entered =
         FTSTradeLifecycleStateIsTerminal(
            candidate_lifecycle.state);

      transition_result.valid =
         true;

      transition_result.message =
         StringFormat(
            "Trade Lifecycle %I64u explicitly transitioned from %s to %s.",
            candidate_lifecycle.lifecycle_id,
            FTSTradeLifecycleStateToString(
               current_lifecycle.state),
            FTSTradeLifecycleStateToString(
               candidate_lifecycle.state));

      string result_error =
         "";

      if(!FTSValidateTradeLifecycleTransitionResult(
            transition_result,
            result_error))
        {
         error_message =
            result_error;

         m_statistics.rejected_transitions++;
         m_statistics.internal_failures++;
         m_statistics.latest_rejection_time =
            current_time;

         m_statistics.last_error =
            result_error;

         return(false);
        }

      m_statistics.applied_transitions++;

      IncrementDestinationStatistic(
         candidate_lifecycle.state);

      if(transition_result.reconciliation_entered)
        {
         m_statistics.reconciliation_entries++;

         m_statistics.latest_reconciliation_time =
            current_time;
        }

      if(candidate_lifecycle.state ==
         FTS_TRADE_LIFECYCLE_CLOSED)
        {
         m_statistics.latest_close_time =
            current_time;
        }

      m_statistics.latest_success_time =
         current_time;

      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query lifecycle by lifecycle ID.                               |
   //+------------------------------------------------------------------+
   bool GetByLifecycleId(
      const ulong          lifecycle_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      return(
         m_registration.GetByLifecycleId(
            lifecycle_id,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query lifecycle by managed-position ID.                        |
   //+------------------------------------------------------------------+
   bool GetByManagedPositionId(
      const ulong          managed_position_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      return(
         m_registration.GetByManagedPositionId(
            managed_position_id,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query lifecycle by broker position ticket.                     |
   //+------------------------------------------------------------------+
   bool GetByPositionTicket(
      const ulong          position_ticket,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      return(
         m_registration.GetByPositionTicket(
            position_ticket,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy all lifecycles.                                           |
   //+------------------------------------------------------------------+
   bool CopyAll(
      SFTSTradeLifecycle &lifecycles[],
      int                &copied_count,
      string             &error_message)
     {
      return(
         m_registration.CopyAll(
            lifecycles,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy active lifecycles.                                        |
   //+------------------------------------------------------------------+
   bool CopyActive(
      SFTSTradeLifecycle &lifecycles[],
      int                &copied_count,
      string             &error_message)
     {
      return(
         m_registration.CopyActive(
            lifecycles,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return transition statistics.                                  |
   //+------------------------------------------------------------------+
   bool GetTransitionStatistics(
      SFTSTradeLifecycleTransitionStatistics &statistics,
      string                                 &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Transition Coordinator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleTransitionStatistics(
            statistics,
            validation_error))
        {
         error_message =
            StringFormat(
               "Trade Lifecycle transition statistics are inconsistent: %s",
               validation_error);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return registration statistics.                                |
   //+------------------------------------------------------------------+
   bool GetRegistrationStatistics(
      SFTSTradeLifecycleRegistrationStatistics &statistics,
      string                                   &error_message)
     {
      return(
         m_registration.GetRegistrationStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return lifecycle counts.                                       |
   //+------------------------------------------------------------------+
   int LifecycleCount()
     {
      return(
         m_registration.LifecycleCount());
     }

   int ActiveCount()
     {
      return(
         m_registration.ActiveCount());
     }

   int ClosedCount()
     {
      return(
         m_registration.ClosedCount());
     }

   int ArchivedCount()
     {
      return(
         m_registration.ArchivedCount());
     }

   //+------------------------------------------------------------------+
   //| Shut down transition coordinator.                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_state_machine.Shutdown();
      m_registration.Shutdown();

      m_config.SetDefaults();

      m_statistics.Reset();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_next_transition_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };
  
  //+------------------------------------------------------------------+
//| Phase 20 Part 4 - Trade Transaction Synchronizer                  |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Maximum archived lifecycle transaction records.                  |
//+------------------------------------------------------------------+
#define FTS_MAX_TRADE_LIFECYCLE_TRANSACTION_RECORDS 8000

//+------------------------------------------------------------------+
//| Transaction synchronization outcome.                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_TRANSACTION_RESULT
  {
   FTS_TRADE_LIFECYCLE_TRANSACTION_NONE = 0,
   FTS_TRADE_LIFECYCLE_TRANSACTION_IGNORED,
   FTS_TRADE_LIFECYCLE_TRANSACTION_OPEN_OBSERVED,
   FTS_TRADE_LIFECYCLE_TRANSACTION_PARTIAL_CLOSE_OBSERVED,
   FTS_TRADE_LIFECYCLE_TRANSACTION_CLOSE_APPLIED,
   FTS_TRADE_LIFECYCLE_TRANSACTION_DUPLICATE_DEAL,
   FTS_TRADE_LIFECYCLE_TRANSACTION_UNKNOWN_LIFECYCLE,
   FTS_TRADE_LIFECYCLE_TRANSACTION_SYMBOL_MISMATCH,
   FTS_TRADE_LIFECYCLE_TRANSACTION_MAGIC_MISMATCH,
   FTS_TRADE_LIFECYCLE_TRANSACTION_HISTORY_UNAVAILABLE,
   FTS_TRADE_LIFECYCLE_TRANSACTION_INVALID_TRANSACTION,
   FTS_TRADE_LIFECYCLE_TRANSACTION_RECONCILIATION_REQUIRED,
   FTS_TRADE_LIFECYCLE_TRANSACTION_TRANSITION_FAILED,
   FTS_TRADE_LIFECYCLE_TRANSACTION_ARCHIVE_FAILED,
   FTS_TRADE_LIFECYCLE_TRANSACTION_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Immutable broker deal snapshot.                                  |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleDealSnapshot
  {
   ulong deal_ticket;
   ulong order_ticket;
   ulong position_ticket;
   ulong position_identifier;

   string symbol;
   long   magic_number;

   ENUM_DEAL_TYPE   deal_type;
   ENUM_DEAL_ENTRY  deal_entry;
   ENUM_DEAL_REASON deal_reason;

   double volume;
   double price;
   double profit;
   double swap;
   double commission;
   double fee;

   datetime deal_time;
   datetime capture_time;

   bool selected;
   bool exposure_reducing;
   bool final_close;
   bool valid;

   string comment;
   string summary;
   string error_message;

   void Reset()
     {
      deal_ticket =
         0;

      order_ticket =
         0;

      position_ticket =
         0;

      position_identifier =
         0;

      symbol =
         "";

      magic_number =
         0;

      deal_type =
         DEAL_TYPE_BUY;

      deal_entry =
         DEAL_ENTRY_IN;

      deal_reason =
         DEAL_REASON_CLIENT;

      volume =
         0.0;

      price =
         0.0;

      profit =
         0.0;

      swap =
         0.0;

      commission =
         0.0;

      fee =
         0.0;

      deal_time =
         0;

      capture_time =
         0;

      selected =
         false;

      exposure_reducing =
         false;

      final_close =
         false;

      valid =
         false;

      comment =
         "";

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| One immutable transaction synchronization archive record.        |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleTransactionRecord
  {
   ulong record_id;

   ENUM_TRADE_TRANSACTION_TYPE transaction_type;

   ulong transaction_order;
   ulong transaction_deal;
   ulong transaction_position;

   SFTSTradeLifecycleDealSnapshot deal_snapshot;

   ulong lifecycle_id;
   ulong managed_position_id;
   ulong position_ticket;

   ENUM_FTS_TRADE_LIFECYCLE_TRANSACTION_RESULT result;

   ENUM_FTS_TRADE_LIFECYCLE_STATE state_before;
   ENUM_FTS_TRADE_LIFECYCLE_STATE state_after;

   ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON transition_reason;
   ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class;

   datetime archive_time;

   bool duplicate;
   bool broker_confirmed;
   bool lifecycle_updated;
   bool reconciliation_required;
   bool immutable;
   bool valid;

   string message;
   string audit_summary;
   string error_message;

   void Reset()
     {
      record_id =
         0;

      transaction_type =
         TRADE_TRANSACTION_REQUEST;

      transaction_order =
         0;

      transaction_deal =
         0;

      transaction_position =
         0;

      deal_snapshot.Reset();

      lifecycle_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      result =
         FTS_TRADE_LIFECYCLE_TRANSACTION_NONE;

      state_before =
         FTS_TRADE_LIFECYCLE_NONE;

      state_after =
         FTS_TRADE_LIFECYCLE_NONE;

      transition_reason =
         FTS_TRADE_LIFECYCLE_REASON_NONE;

      close_class =
         FTS_TRADE_LIFECYCLE_CLOSE_NONE;

      archive_time =
         0;

      duplicate =
         false;

      broker_confirmed =
         false;

      lifecycle_updated =
         false;

      reconciliation_required =
         false;

      immutable =
         false;

      valid =
         false;

      message =
         "";

      audit_summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Public transaction synchronization result.                       |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleTransactionResult
  {
   ulong synchronization_id;
   ulong transaction_record_id;

   ulong deal_ticket;
   ulong lifecycle_id;
   ulong managed_position_id;
   ulong position_ticket;

   ENUM_FTS_TRADE_LIFECYCLE_TRANSACTION_RESULT result;

   ENUM_FTS_TRADE_LIFECYCLE_STATE state_before;
   ENUM_FTS_TRADE_LIFECYCLE_STATE state_after;

   ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON transition_reason;
   ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class;

   double deal_volume;
   double deal_price;
   double realized_profit_delta;
   double realized_swap_delta;
   double realized_commission_delta;

   datetime synchronization_time;

   bool processed;
   bool duplicate;
   bool partial_close;
   bool final_close;
   bool lifecycle_updated;
   bool reconciliation_required;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      synchronization_id =
         0;

      transaction_record_id =
         0;

      deal_ticket =
         0;

      lifecycle_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      result =
         FTS_TRADE_LIFECYCLE_TRANSACTION_NONE;

      state_before =
         FTS_TRADE_LIFECYCLE_NONE;

      state_after =
         FTS_TRADE_LIFECYCLE_NONE;

      transition_reason =
         FTS_TRADE_LIFECYCLE_REASON_NONE;

      close_class =
         FTS_TRADE_LIFECYCLE_CLOSE_NONE;

      deal_volume =
         0.0;

      deal_price =
         0.0;

      realized_profit_delta =
         0.0;

      realized_swap_delta =
         0.0;

      realized_commission_delta =
         0.0;

      synchronization_time =
         0;

      processed =
         false;

      duplicate =
         false;

      partial_close =
         false;

      final_close =
         false;

      lifecycle_updated =
         false;

      reconciliation_required =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Transaction synchronization statistics.                          |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleTransactionStatistics
  {
   ulong transactions_received;
   ulong transactions_ignored;
   ulong deal_transactions;
   ulong opening_deals;
   ulong partial_close_deals;
   ulong final_close_deals;

   ulong stop_loss_closures;
   ulong take_profit_closures;
   ulong manual_closures;
   ulong broker_closures;
   ulong margin_closures;
   ulong emergency_closures;

   ulong duplicate_deals;
   ulong unknown_lifecycles;
   ulong symbol_mismatches;
   ulong magic_mismatches;
   ulong history_failures;
   ulong transition_failures;
   ulong archive_failures;
   ulong reconciliation_requests;
   ulong internal_failures;

   ulong archived_records;

   datetime initialization_time;
   datetime latest_transaction_time;
   datetime latest_deal_time;
   datetime latest_close_time;
   datetime latest_reconciliation_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      transactions_received =
         0;

      transactions_ignored =
         0;

      deal_transactions =
         0;

      opening_deals =
         0;

      partial_close_deals =
         0;

      final_close_deals =
         0;

      stop_loss_closures =
         0;

      take_profit_closures =
         0;

      manual_closures =
         0;

      broker_closures =
         0;

      margin_closures =
         0;

      emergency_closures =
         0;

      duplicate_deals =
         0;

      unknown_lifecycles =
         0;

      symbol_mismatches =
         0;

      magic_mismatches =
         0;

      history_failures =
         0;

      transition_failures =
         0;

      archive_failures =
         0;

      reconciliation_requests =
         0;

      internal_failures =
         0;

      archived_records =
         0;

      initialization_time =
         0;

      latest_transaction_time =
         0;

      latest_deal_time =
         0;

      latest_close_time =
         0;

      latest_reconciliation_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }

   double ProcessingRatePercent()
     {
      if(transactions_received == 0)
         return(0.0);

      const ulong processed =
         deal_transactions+
         transactions_ignored;

      return(
         (double)processed/
         (double)transactions_received*
         100.0);
     }
  };

//+------------------------------------------------------------------+
//| Convert transaction synchronization result to text.              |
//+------------------------------------------------------------------+
string FTSTradeLifecycleTransactionResultToString(
   const ENUM_FTS_TRADE_LIFECYCLE_TRANSACTION_RESULT result)
  {
   switch(result)
     {
      case FTS_TRADE_LIFECYCLE_TRANSACTION_NONE:
         return("NONE");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_IGNORED:
         return("IGNORED");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_OPEN_OBSERVED:
         return("OPEN_OBSERVED");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_PARTIAL_CLOSE_OBSERVED:
         return("PARTIAL_CLOSE_OBSERVED");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_CLOSE_APPLIED:
         return("CLOSE_APPLIED");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_DUPLICATE_DEAL:
         return("DUPLICATE_DEAL");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_UNKNOWN_LIFECYCLE:
         return("UNKNOWN_LIFECYCLE");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_SYMBOL_MISMATCH:
         return("SYMBOL_MISMATCH");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_MAGIC_MISMATCH:
         return("MAGIC_MISMATCH");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_HISTORY_UNAVAILABLE:
         return("HISTORY_UNAVAILABLE");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_INVALID_TRANSACTION:
         return("INVALID_TRANSACTION");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_TRANSITION_FAILED:
         return("TRANSITION_FAILED");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_ARCHIVE_FAILED:
         return("ARCHIVE_FAILED");

      case FTS_TRADE_LIFECYCLE_TRANSACTION_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert deal reason to lifecycle transition reason.              |
//+------------------------------------------------------------------+
ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON
FTSResolveLifecycleReasonFromDealReason(
   const ENUM_DEAL_REASON deal_reason)
  {
   switch(deal_reason)
     {
      case DEAL_REASON_SL:
         return(
            FTS_TRADE_LIFECYCLE_REASON_STOP_LOSS);

      case DEAL_REASON_TP:
         return(
            FTS_TRADE_LIFECYCLE_REASON_TAKE_PROFIT);

      case DEAL_REASON_SO:
         return(
            FTS_TRADE_LIFECYCLE_REASON_MARGIN_STOP_OUT);

      case DEAL_REASON_CLIENT:
      case DEAL_REASON_MOBILE:
      case DEAL_REASON_WEB:
         return(
            FTS_TRADE_LIFECYCLE_REASON_MANUAL_CLOSE);

      case DEAL_REASON_EXPERT:
         return(
            FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE);
     }

   return(
      FTS_TRADE_LIFECYCLE_REASON_BROKER_CLOSE);
  }

//+------------------------------------------------------------------+
//| Validate immutable deal snapshot.                                |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleDealSnapshot(
   SFTSTradeLifecycleDealSnapshot &snapshot,
   string                         &error_message)
  {
   error_message =
      "";

   if(!snapshot.valid)
     {
      error_message =
         "Trade Lifecycle deal snapshot is not marked valid.";

      return(false);
     }

   if(!snapshot.selected ||
      snapshot.deal_ticket == 0 ||
      StringLen(snapshot.symbol) == 0)
     {
      error_message =
         "Trade Lifecycle deal snapshot identity is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(snapshot.volume) ||
      !MathIsValidNumber(snapshot.price) ||
      !MathIsValidNumber(snapshot.profit) ||
      !MathIsValidNumber(snapshot.swap) ||
      !MathIsValidNumber(snapshot.commission) ||
      !MathIsValidNumber(snapshot.fee) ||
      snapshot.volume <= 0.0 ||
      snapshot.price <= 0.0)
     {
      error_message =
         "Trade Lifecycle deal snapshot numeric values are invalid.";

      return(false);
     }

   if(snapshot.deal_time <= 0 ||
      snapshot.capture_time <= 0)
     {
      error_message =
         "Trade Lifecycle deal snapshot timestamps are invalid.";

      return(false);
     }

   const bool reducing_entry =
      snapshot.deal_entry ==
         DEAL_ENTRY_OUT ||
      snapshot.deal_entry ==
         DEAL_ENTRY_OUT_BY ||
      snapshot.deal_entry ==
         DEAL_ENTRY_INOUT;

   if(snapshot.exposure_reducing !=
      reducing_entry)
     {
      error_message =
         "Trade Lifecycle deal exposure classification is inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate transaction synchronization result.                     |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleTransactionResult(
   SFTSTradeLifecycleTransactionResult &result,
   string                              &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Trade Lifecycle transaction result is not marked valid.";

      return(false);
     }

   if(result.synchronization_id == 0 ||
      result.synchronization_time <= 0)
     {
      error_message =
         "Trade Lifecycle transaction-result identity is invalid.";

      return(false);
     }

   if(result.result <=
         FTS_TRADE_LIFECYCLE_TRANSACTION_NONE ||
      result.result >
         FTS_TRADE_LIFECYCLE_TRANSACTION_INTERNAL_ERROR)
     {
      error_message =
         "Trade Lifecycle transaction-result classification is invalid.";

      return(false);
     }

   if(result.final_close &&
      result.partial_close)
     {
      error_message =
         "Transaction result cannot be both partial and final close.";

      return(false);
     }

   if(result.lifecycle_updated &&
      result.lifecycle_id == 0)
     {
      error_message =
         "Updated transaction result lacks lifecycle identity.";

      return(false);
     }

   if(result.final_close &&
      result.close_class ==
         FTS_TRADE_LIFECYCLE_CLOSE_NONE)
     {
      error_message =
         "Final-close transaction result lacks close classification.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate transaction synchronization statistics.                 |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleTransactionStatistics(
   SFTSTradeLifecycleTransactionStatistics &statistics,
   string                                  &error_message)
  {
   error_message =
      "";

   if(statistics.deal_transactions >
      statistics.transactions_received)
     {
      error_message =
         "Lifecycle deal transactions exceed received transactions.";

      return(false);
     }

   if(statistics.opening_deals+
      statistics.partial_close_deals+
      statistics.final_close_deals >
      statistics.deal_transactions)
     {
      error_message =
         "Classified lifecycle deals exceed deal transactions.";

      return(false);
     }

   if(statistics.archived_records >
      statistics.transactions_received)
     {
      error_message =
         "Archived lifecycle transaction records exceed received transactions.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Trade Transaction Synchronizer.                                  |
//+------------------------------------------------------------------+
class CFTSTradeLifecycleTransactionSynchronizer
  {
private:
   CFTSTradeLifecycleTransitionCoordinator m_transition;

   SFTSTradeLifecycleConfig                 m_config;
   SFTSTradeLifecycleTransactionStatistics  m_statistics;

   SFTSTradeLifecycleTransactionRecord      m_history[];

   string                                   m_symbol;
   ENUM_TIMEFRAMES                          m_timeframe;
   ulong                                    m_magic_number;

   ulong                                    m_next_synchronization_id;
   ulong                                    m_next_record_id;

   int                                      m_history_count;

   bool                                     m_initialized;

   //+------------------------------------------------------------------+
   //| Return whether transaction type contains authoritative deal.    |
   //+------------------------------------------------------------------+
   bool IsDealTransaction(
      const ENUM_TRADE_TRANSACTION_TYPE transaction_type)
     {
      return(
         transaction_type ==
            TRADE_TRANSACTION_DEAL_ADD ||
         transaction_type ==
            TRADE_TRANSACTION_DEAL_UPDATE ||
         transaction_type ==
            TRADE_TRANSACTION_DEAL_DELETE);
     }

   //+------------------------------------------------------------------+
   //| Return whether deal was already archived.                       |
   //+------------------------------------------------------------------+
   bool ContainsDealTicket(
      const ulong deal_ticket)
     {
      if(deal_ticket == 0)
         return(false);

      for(int i = 0;
          i < m_history_count;
          i++)
        {
         if(!m_history[i].valid)
            continue;

         if(m_history[i].deal_snapshot.deal_ticket ==
            deal_ticket)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Capture authoritative deal data.                               |
   //+------------------------------------------------------------------+
   bool CaptureDeal(
      const ulong                        deal_ticket,
      const ulong                        transaction_position,
      SFTSTradeLifecycleDealSnapshot    &snapshot,
      string                            &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(deal_ticket == 0)
        {
         error_message =
            "Lifecycle transaction deal ticket cannot be zero.";

         return(false);
        }

      ResetLastError();

      if(!HistoryDealSelect(
            deal_ticket))
        {
         error_message =
            StringFormat(
               "Unable to select deal %I64u from history. Error=%d.",
               deal_ticket,
               GetLastError());

         snapshot.error_message =
            error_message;

         return(false);
        }

      snapshot.deal_ticket =
         deal_ticket;

      snapshot.order_ticket =
         (ulong)HistoryDealGetInteger(
            deal_ticket,
            DEAL_ORDER);

      snapshot.position_identifier =
         (ulong)HistoryDealGetInteger(
            deal_ticket,
            DEAL_POSITION_ID);

      snapshot.position_ticket =
         transaction_position;

      snapshot.symbol =
         HistoryDealGetString(
            deal_ticket,
            DEAL_SYMBOL);

      snapshot.magic_number =
         HistoryDealGetInteger(
            deal_ticket,
            DEAL_MAGIC);

      snapshot.deal_type =
         (ENUM_DEAL_TYPE)HistoryDealGetInteger(
            deal_ticket,
            DEAL_TYPE);

      snapshot.deal_entry =
         (ENUM_DEAL_ENTRY)HistoryDealGetInteger(
            deal_ticket,
            DEAL_ENTRY);

      snapshot.deal_reason =
         (ENUM_DEAL_REASON)HistoryDealGetInteger(
            deal_ticket,
            DEAL_REASON);

      snapshot.volume =
         HistoryDealGetDouble(
            deal_ticket,
            DEAL_VOLUME);

      snapshot.price =
         HistoryDealGetDouble(
            deal_ticket,
            DEAL_PRICE);

      snapshot.profit =
         HistoryDealGetDouble(
            deal_ticket,
            DEAL_PROFIT);

      snapshot.swap =
         HistoryDealGetDouble(
            deal_ticket,
            DEAL_SWAP);

      snapshot.commission =
         HistoryDealGetDouble(
            deal_ticket,
            DEAL_COMMISSION);

      snapshot.fee =
         HistoryDealGetDouble(
            deal_ticket,
            DEAL_FEE);

      snapshot.deal_time =
         (datetime)HistoryDealGetInteger(
            deal_ticket,
            DEAL_TIME);

      snapshot.capture_time =
         FTSTradeLifecycleSafeCurrentTime();

      snapshot.comment =
         HistoryDealGetString(
            deal_ticket,
            DEAL_COMMENT);

      snapshot.selected =
         true;

      snapshot.exposure_reducing =
         snapshot.deal_entry ==
            DEAL_ENTRY_OUT ||
         snapshot.deal_entry ==
            DEAL_ENTRY_OUT_BY ||
         snapshot.deal_entry ==
            DEAL_ENTRY_INOUT;

      snapshot.final_close =
         false;

      snapshot.summary =
         StringFormat(
            "deal=%I64u order=%I64u position_ticket=%I64u "
            "position_identifier=%I64u symbol=%s magic=%I64d "
            "entry=%d reason=%d volume=%.8f price=%.10f "
            "profit=%.2f swap=%.2f commission=%.2f fee=%.2f",
            snapshot.deal_ticket,
            snapshot.order_ticket,
            snapshot.position_ticket,
            snapshot.position_identifier,
            snapshot.symbol,
            snapshot.magic_number,
            (int)snapshot.deal_entry,
            (int)snapshot.deal_reason,
            snapshot.volume,
            snapshot.price,
            snapshot.profit,
            snapshot.swap,
            snapshot.commission,
            snapshot.fee);

      snapshot.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleDealSnapshot(
            snapshot,
            validation_error))
        {
         snapshot.valid =
            false;

         snapshot.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Archive immutable synchronization record.                      |
   //+------------------------------------------------------------------+
   bool ArchiveRecord(
      const MqlTradeTransaction                  &transaction,
      SFTSTradeLifecycleDealSnapshot             &deal_snapshot,
      SFTSTradeLifecycle                         &lifecycle,
      SFTSTradeLifecycleTransactionResult        &synchronization_result,
      SFTSTradeLifecycleTransactionRecord        &record,
      string                                     &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(m_history_count >=
         FTS_MAX_TRADE_LIFECYCLE_TRANSACTION_RECORDS)
        {
         error_message =
            "Trade Lifecycle transaction archive reached maximum capacity.";

         return(false);
        }

      if(m_next_record_id == 0)
        {
         error_message =
            "Trade Lifecycle transaction-record identifier overflow.";

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve lifecycle transaction archive time.";

         return(false);
        }

      record.record_id =
         m_next_record_id;

      record.transaction_type =
         transaction.type;

      record.transaction_order =
         transaction.order;

      record.transaction_deal =
         transaction.deal;

      record.transaction_position =
         transaction.position;

      record.deal_snapshot =
         deal_snapshot;

      record.lifecycle_id =
         lifecycle.lifecycle_id;

      record.managed_position_id =
         lifecycle.managed_position_id;

      record.position_ticket =
         lifecycle.position_ticket;

      record.result =
         synchronization_result.result;

      record.state_before =
         synchronization_result.state_before;

      record.state_after =
         synchronization_result.state_after;

      record.transition_reason =
         synchronization_result.transition_reason;

      record.close_class =
         synchronization_result.close_class;

      record.archive_time =
         current_time;

      record.duplicate =
         synchronization_result.duplicate;

      record.broker_confirmed =
         deal_snapshot.selected;

      record.lifecycle_updated =
         synchronization_result.lifecycle_updated;

      record.reconciliation_required =
         synchronization_result.reconciliation_required;

      record.immutable =
         true;

      record.message =
         synchronization_result.message;

      record.audit_summary =
         StringFormat(
            "record=%I64u sync=%I64u deal=%I64u lifecycle=%I64u "
            "managed=%I64u ticket=%I64u result=%s "
            "before=%s after=%s reason=%s close_class=%s "
            "duplicate=%s lifecycle_updated=%s reconciliation=%s",
            record.record_id,
            synchronization_result.synchronization_id,
            deal_snapshot.deal_ticket,
            lifecycle.lifecycle_id,
            lifecycle.managed_position_id,
            lifecycle.position_ticket,
            FTSTradeLifecycleTransactionResultToString(
               record.result),
            FTSTradeLifecycleStateToString(
               record.state_before),
            FTSTradeLifecycleStateToString(
               record.state_after),
            FTSTradeLifecycleReasonToString(
               record.transition_reason),
            FTSTradeLifecycleCloseClassToString(
               record.close_class),
            record.duplicate ?
               "true" :
               "false",
            record.lifecycle_updated ?
               "true" :
               "false",
            record.reconciliation_required ?
               "true" :
               "false");

      record.valid =
         true;

      const int new_size =
         m_history_count+
         1;

      if(ArrayResize(
            m_history,
            new_size) !=
         new_size)
        {
         record.valid =
            false;

         record.error_message =
            "Unable to expand lifecycle transaction archive.";

         error_message =
            record.error_message;

         return(false);
        }

      m_history[m_history_count] =
         record;

      m_history_count =
         new_size;

      m_next_record_id++;

      m_statistics.archived_records++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Set common synchronization result fields.                      |
   //+------------------------------------------------------------------+
   void PopulateResultBase(
      SFTSTradeLifecycleDealSnapshot      &snapshot,
      SFTSTradeLifecycle                  &lifecycle,
      SFTSTradeLifecycleTransactionResult &result)
     {
      result.deal_ticket =
         snapshot.deal_ticket;

      result.lifecycle_id =
         lifecycle.lifecycle_id;

      result.managed_position_id =
         lifecycle.managed_position_id;

      result.position_ticket =
         lifecycle.position_ticket;

      result.state_before =
         lifecycle.state;

      result.state_after =
         lifecycle.state;

      result.deal_volume =
         snapshot.volume;

      result.deal_price =
         snapshot.price;

      result.realized_profit_delta =
         snapshot.profit;

      result.realized_swap_delta =
         snapshot.swap;

      result.realized_commission_delta =
         snapshot.commission+
         snapshot.fee;
     }

   //+------------------------------------------------------------------+
   //| Increment closure classification statistics.                   |
   //+------------------------------------------------------------------+
   void IncrementClosureStatistic(
      const ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class)
     {
      switch(close_class)
        {
         case FTS_TRADE_LIFECYCLE_CLOSE_TAKE_PROFIT:
            m_statistics.take_profit_closures++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSE_STOP_LOSS:
            m_statistics.stop_loss_closures++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSE_MANUAL:
            m_statistics.manual_closures++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSE_MARGIN:
            m_statistics.margin_closures++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSE_EMERGENCY_RISK:
            m_statistics.emergency_closures++;
            break;

         default:
            m_statistics.broker_closures++;
            break;
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeLifecycleTransactionSynchronizer()
     {
      m_config.SetDefaults();

      m_statistics.Reset();

      ArrayFree(
         m_history);

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_magic_number =
         0;

      m_next_synchronization_id =
         1;

      m_next_record_id =
         1;

      m_history_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize transaction synchronizer.                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                  symbol,
      const ENUM_TIMEFRAMES         timeframe,
      SFTSTradeLifecycleConfig     &configuration,
      string                       &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Lifecycle Transaction Synchronizer is already initialized.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Trade Lifecycle Transaction Synchronizer symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Trade Lifecycle Transaction Synchronizer timeframe is invalid.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            StringFormat(
               "Trade Lifecycle configuration is invalid: %s",
               configuration_error);

         return(false);
        }

      if(!m_transition.Initialize(
            symbol,
            resolved_timeframe,
            configuration,
            error_message))
         return(false);

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         m_transition.Shutdown();

         error_message =
            "Unable to resolve transaction synchronizer initialization time.";

         return(false);
        }

      m_config =
         configuration;

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_magic_number =
         configuration.magic_number;

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      ArrayFree(
         m_history);

      m_history_count =
         0;

      m_next_synchronization_id =
         1;

      m_next_record_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register managed position through canonical coordinator.       |
   //+------------------------------------------------------------------+
   bool RegisterManagedPosition(
      SFTSManagedPosition                   &managed_position,
      SFTSTradeLifecycle                   &lifecycle,
      SFTSTradeLifecycleRegistrationResult &registration_result,
      string                               &error_message)
     {
      if(!m_initialized)
        {
         lifecycle.Reset();
         registration_result.Reset();

         error_message =
            "Trade Lifecycle Transaction Synchronizer is not initialized.";

         return(false);
        }

      return(
         m_transition.RegisterManagedPosition(
            managed_position,
            lifecycle,
            registration_result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Process one MT5 trade transaction.                             |
   //+------------------------------------------------------------------+
   bool ProcessTradeTransaction(
      const MqlTradeTransaction             &transaction,
      const MqlTradeRequest                 &request,
      const MqlTradeResult                  &broker_result,
      SFTSTradeLifecycleTransactionResult   &synchronization_result,
      string                                &error_message)
     {
      synchronization_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Transaction Synchronizer is not initialized.";

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0 ||
         m_next_synchronization_id == 0)
        {
         error_message =
            "Unable to allocate lifecycle transaction synchronization identity.";

         m_statistics.internal_failures++;
         m_statistics.latest_failure_time =
            current_time;

         m_statistics.last_error =
            error_message;

         return(false);
        }

      synchronization_result.synchronization_id =
         m_next_synchronization_id;

      m_next_synchronization_id++;

      synchronization_result.synchronization_time =
         current_time;

      m_statistics.transactions_received++;

      m_statistics.latest_transaction_time =
         current_time;

      if(!IsDealTransaction(
            transaction.type))
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_IGNORED;

         synchronization_result.processed =
            true;

         synchronization_result.message =
            StringFormat(
               "Transaction type %d does not require lifecycle deal synchronization.",
               (int)transaction.type);

         synchronization_result.valid =
            true;

         m_statistics.transactions_ignored++;

         return(true);
        }

      m_statistics.deal_transactions++;

      if(transaction.deal == 0)
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_INVALID_TRANSACTION;

         synchronization_result.message =
            "Deal transaction does not contain a deal ticket.";

         synchronization_result.error_message =
            synchronization_result.message;

         synchronization_result.valid =
            true;

         m_statistics.internal_failures++;
         m_statistics.latest_failure_time =
            current_time;

         m_statistics.last_error =
            synchronization_result.message;

         error_message =
            synchronization_result.message;

         return(false);
        }

      SFTSTradeLifecycleDealSnapshot snapshot;
      snapshot.Reset();

      string capture_error =
         "";

      if(!CaptureDeal(
            transaction.deal,
            transaction.position,
            snapshot,
            capture_error))
        {
         synchronization_result.deal_ticket =
            transaction.deal;

         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_HISTORY_UNAVAILABLE;

         synchronization_result.message =
            capture_error;

         synchronization_result.error_message =
            capture_error;

         synchronization_result.valid =
            true;

         m_statistics.history_failures++;
         m_statistics.latest_failure_time =
            current_time;

         m_statistics.last_error =
            capture_error;

         error_message =
            capture_error;

         return(false);
        }

      m_statistics.latest_deal_time =
         snapshot.deal_time;

      synchronization_result.deal_ticket =
         snapshot.deal_ticket;

      synchronization_result.deal_volume =
         snapshot.volume;

      synchronization_result.deal_price =
         snapshot.price;

      synchronization_result.realized_profit_delta =
         snapshot.profit;

      synchronization_result.realized_swap_delta =
         snapshot.swap;

      synchronization_result.realized_commission_delta =
         snapshot.commission+
         snapshot.fee;

      if(m_config.enforce_symbol_match &&
         snapshot.symbol !=
         m_symbol)
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_SYMBOL_MISMATCH;

         synchronization_result.message =
            StringFormat(
               "Transaction symbol %s does not match Lifecycle Engine symbol %s.",
               snapshot.symbol,
               m_symbol);

         synchronization_result.error_message =
            synchronization_result.message;

         synchronization_result.valid =
            true;

         m_statistics.symbol_mismatches++;
         m_statistics.latest_failure_time =
            current_time;

         m_statistics.last_error =
            synchronization_result.message;

         error_message =
            synchronization_result.message;

         return(false);
        }

      if(m_config.enforce_magic_match &&
         (ulong)snapshot.magic_number !=
         m_magic_number)
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_MAGIC_MISMATCH;

         synchronization_result.message =
            "Transaction magic number does not match Lifecycle Engine configuration.";

         synchronization_result.error_message =
            synchronization_result.message;

         synchronization_result.valid =
            true;

         m_statistics.magic_mismatches++;
         m_statistics.latest_failure_time =
            current_time;

         m_statistics.last_error =
            synchronization_result.message;

         error_message =
            synchronization_result.message;

         return(false);
        }

      if(ContainsDealTicket(
            snapshot.deal_ticket))
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_DUPLICATE_DEAL;

         synchronization_result.duplicate =
            true;

         synchronization_result.processed =
            true;

         synchronization_result.message =
            StringFormat(
               "Deal %I64u was already synchronized.",
               snapshot.deal_ticket);

         synchronization_result.valid =
            true;

         m_statistics.duplicate_deals++;

         return(true);
        }

      if(snapshot.deal_entry ==
         DEAL_ENTRY_IN)
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_OPEN_OBSERVED;

         synchronization_result.processed =
            true;

         synchronization_result.message =
            StringFormat(
               "Opening deal %I64u observed; lifecycle registration remains execution-driven.",
               snapshot.deal_ticket);

         synchronization_result.valid =
            true;

         m_statistics.opening_deals++;

         SFTSTradeLifecycle empty_lifecycle;
         empty_lifecycle.Reset();

         SFTSTradeLifecycleTransactionRecord record;
         record.Reset();

         string archive_error =
            "";

         if(!ArchiveRecord(
               transaction,
               snapshot,
               empty_lifecycle,
               synchronization_result,
               record,
               archive_error))
           {
            synchronization_result.result =
               FTS_TRADE_LIFECYCLE_TRANSACTION_ARCHIVE_FAILED;

            synchronization_result.error_message =
               archive_error;

            m_statistics.archive_failures++;
            m_statistics.latest_failure_time =
               current_time;

            m_statistics.last_error =
               archive_error;

            error_message =
               archive_error;

            return(false);
           }

         synchronization_result.transaction_record_id =
            record.record_id;

         return(true);
        }

      if(snapshot.deal_entry ==
         DEAL_ENTRY_INOUT)
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_RECONCILIATION_REQUIRED;

         synchronization_result.reconciliation_required =
            true;

         synchronization_result.processed =
            true;

         synchronization_result.message =
            "DEAL_ENTRY_INOUT requires explicit netting reconciliation.";

         synchronization_result.valid =
            true;

         m_statistics.reconciliation_requests++;
         m_statistics.latest_reconciliation_time =
            current_time;

         // REM-P16-001 fix: archive this reconciliation-required outcome so
         // CFTSTradeLifecycleEngine::CurrentReconciliationRequired() (which scans
         // the archived transaction history) can actually observe it -- without
         // this, the signal was set only on this transient, caller-discarded
         // result and never reached IsOperational().
         SFTSTradeLifecycle inout_empty_lifecycle;
         inout_empty_lifecycle.Reset();

         SFTSTradeLifecycleTransactionRecord inout_record;
         inout_record.Reset();

         string inout_archive_error =
            "";

         if(!ArchiveRecord(
               transaction,
               snapshot,
               inout_empty_lifecycle,
               synchronization_result,
               inout_record,
               inout_archive_error))
           {
            synchronization_result.result =
               FTS_TRADE_LIFECYCLE_TRANSACTION_ARCHIVE_FAILED;

            synchronization_result.error_message =
               inout_archive_error;

            m_statistics.archive_failures++;
            m_statistics.latest_failure_time =
               current_time;

            m_statistics.last_error =
               inout_archive_error;

            error_message =
               inout_archive_error;

            return(false);
           }

         synchronization_result.transaction_record_id =
            inout_record.record_id;

         return(true);
        }

      if(snapshot.deal_entry !=
            DEAL_ENTRY_OUT &&
         snapshot.deal_entry !=
            DEAL_ENTRY_OUT_BY)
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_IGNORED;

         synchronization_result.processed =
            true;

         synchronization_result.message =
            "Deal entry type does not change managed lifecycle exposure.";

         synchronization_result.valid =
            true;

         m_statistics.transactions_ignored++;

         return(true);
        }

      if(snapshot.position_ticket == 0)
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_RECONCILIATION_REQUIRED;

         synchronization_result.reconciliation_required =
            true;

         synchronization_result.processed =
            true;

         synchronization_result.message =
            "Closing deal lacks broker position ticket and requires reconciliation.";

         synchronization_result.valid =
            true;

         m_statistics.reconciliation_requests++;
         m_statistics.latest_reconciliation_time =
            current_time;

         // REM-P16-001 fix: archive this reconciliation-required outcome so
         // CFTSTradeLifecycleEngine::CurrentReconciliationRequired() can observe
         // it via the transaction-history scan.
         SFTSTradeLifecycle missing_ticket_empty_lifecycle;
         missing_ticket_empty_lifecycle.Reset();

         SFTSTradeLifecycleTransactionRecord missing_ticket_record;
         missing_ticket_record.Reset();

         string missing_ticket_archive_error =
            "";

         if(!ArchiveRecord(
               transaction,
               snapshot,
               missing_ticket_empty_lifecycle,
               synchronization_result,
               missing_ticket_record,
               missing_ticket_archive_error))
           {
            synchronization_result.result =
               FTS_TRADE_LIFECYCLE_TRANSACTION_ARCHIVE_FAILED;

            synchronization_result.error_message =
               missing_ticket_archive_error;

            m_statistics.archive_failures++;
            m_statistics.latest_failure_time =
               current_time;

            m_statistics.last_error =
               missing_ticket_archive_error;

            error_message =
               missing_ticket_archive_error;

            return(false);
           }

         synchronization_result.transaction_record_id =
            missing_ticket_record.record_id;

         return(true);
        }

      SFTSTradeLifecycle lifecycle;
      lifecycle.Reset();

      string lookup_error =
         "";

      if(!m_transition.GetByPositionTicket(
            snapshot.position_ticket,
            lifecycle,
            lookup_error))
        {
         synchronization_result.position_ticket =
            snapshot.position_ticket;

         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_UNKNOWN_LIFECYCLE;

         synchronization_result.reconciliation_required =
            true;

         synchronization_result.processed =
            true;

         synchronization_result.message =
            StringFormat(
               "Closing deal references unmanaged lifecycle exposure: %s",
               lookup_error);

         synchronization_result.valid =
            true;

         m_statistics.unknown_lifecycles++;
         m_statistics.reconciliation_requests++;
         m_statistics.latest_reconciliation_time =
            current_time;

         // REM-P16-001 fix: archive this reconciliation-required outcome so
         // CFTSTradeLifecycleEngine::CurrentReconciliationRequired() can observe
         // it via the transaction-history scan. No lifecycle exists to touch by
         // definition (that is what UNKNOWN_LIFECYCLE means), so the archived
         // record itself is the only surface this signal can reach; `lifecycle`
         // is already Reset() here since the failed GetByPositionTicket() lookup
         // above leaves it in that state.
         SFTSTradeLifecycleTransactionRecord unknown_lifecycle_record;
         unknown_lifecycle_record.Reset();

         string unknown_lifecycle_archive_error =
            "";

         if(!ArchiveRecord(
               transaction,
               snapshot,
               lifecycle,
               synchronization_result,
               unknown_lifecycle_record,
               unknown_lifecycle_archive_error))
           {
            synchronization_result.result =
               FTS_TRADE_LIFECYCLE_TRANSACTION_ARCHIVE_FAILED;

            synchronization_result.error_message =
               unknown_lifecycle_archive_error;

            m_statistics.archive_failures++;
            m_statistics.latest_failure_time =
               current_time;

            m_statistics.last_error =
               unknown_lifecycle_archive_error;

            error_message =
               unknown_lifecycle_archive_error;

            return(false);
           }

         synchronization_result.transaction_record_id =
            unknown_lifecycle_record.record_id;

         return(true);
        }

      PopulateResultBase(
         snapshot,
         lifecycle,
         synchronization_result);

      bool broker_position_exists =
         PositionSelectByTicket(
            snapshot.position_ticket);

      double broker_remaining_volume =
         0.0;

      if(broker_position_exists)
        {
         const string broker_symbol =
            PositionGetString(
               POSITION_SYMBOL);

         const ulong broker_magic =
            (ulong)PositionGetInteger(
               POSITION_MAGIC);

         if(broker_symbol !=
               m_symbol ||
            broker_magic !=
               m_magic_number)
           {
            broker_position_exists =
               false;
           }
         else
           {
            broker_remaining_volume =
               PositionGetDouble(
                  POSITION_VOLUME);
           }
        }

      const bool final_close =
         !broker_position_exists ||
         broker_remaining_volume <=
            FTS_TRADE_LIFECYCLE_NUMERIC_EPSILON;

      snapshot.final_close =
         final_close;

      if(!final_close)
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_PARTIAL_CLOSE_OBSERVED;

         synchronization_result.partial_close =
            true;

         synchronization_result.processed =
            true;

         synchronization_result.lifecycle_updated =
            false;

         synchronization_result.message =
            StringFormat(
               "Partial-close deal %I64u observed. Remaining broker volume %.8f will be synchronized through Position Management state.",
               snapshot.deal_ticket,
               broker_remaining_volume);

         synchronization_result.valid =
            true;

         m_statistics.partial_close_deals++;

         SFTSTradeLifecycleTransactionRecord record;
         record.Reset();

         string archive_error =
            "";

         if(!ArchiveRecord(
               transaction,
               snapshot,
               lifecycle,
               synchronization_result,
               record,
               archive_error))
           {
            synchronization_result.result =
               FTS_TRADE_LIFECYCLE_TRANSACTION_ARCHIVE_FAILED;

            synchronization_result.error_message =
               archive_error;

            m_statistics.archive_failures++;
            m_statistics.latest_failure_time =
               current_time;

            m_statistics.last_error =
               archive_error;

            error_message =
               archive_error;

            return(false);
           }

         synchronization_result.transaction_record_id =
            record.record_id;

         return(true);
        }

      const ENUM_FTS_TRADE_LIFECYCLE_TRANSITION_REASON close_reason =
         FTSResolveLifecycleReasonFromDealReason(
            snapshot.deal_reason);

      const ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class =
         FTSResolveTradeLifecycleCloseClass(
            close_reason);

      if(lifecycle.state ==
         FTS_TRADE_LIFECYCLE_CLOSED)
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_DUPLICATE_DEAL;

         synchronization_result.duplicate =
            true;

         synchronization_result.final_close =
            true;

         synchronization_result.processed =
            true;

         synchronization_result.close_class =
            lifecycle.close_class;

         synchronization_result.transition_reason =
            lifecycle.latest_transition_reason;

         synchronization_result.message =
            "Lifecycle is already closed; closing transaction treated as duplicate confirmation.";

         synchronization_result.valid =
            true;

         m_statistics.duplicate_deals++;

         return(true);
        }

      if(lifecycle.state ==
         FTS_TRADE_LIFECYCLE_ARCHIVED)
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_DUPLICATE_DEAL;

         synchronization_result.duplicate =
            true;

         synchronization_result.final_close =
            true;

         synchronization_result.processed =
            true;

         synchronization_result.close_class =
            lifecycle.close_class;

         synchronization_result.transition_reason =
            lifecycle.latest_transition_reason;

         synchronization_result.message =
            "Archived lifecycle received duplicate closing transaction.";

         synchronization_result.valid =
            true;

         m_statistics.duplicate_deals++;

         return(true);
        }

      SFTSTradeLifecycleTransitionRequest transition_request;
      transition_request.Reset();

      transition_request.lifecycle_id =
         lifecycle.lifecycle_id;

      transition_request.managed_position_id =
         lifecycle.managed_position_id;

      transition_request.position_ticket =
         lifecycle.position_ticket;

      transition_request.current_state =
         lifecycle.state;

      transition_request.requested_state =
         FTS_TRADE_LIFECYCLE_CLOSED;

      transition_request.reason =
         close_reason;

      transition_request.event_type =
         FTSResolveTradeLifecycleEventType(
            FTS_TRADE_LIFECYCLE_CLOSED,
            close_reason);

      transition_request.close_class =
         close_class;

      transition_request.requested_current_volume =
         0.0;

      transition_request.requested_closed_volume =
         lifecycle.initial_volume;

      transition_request.requested_stop_loss =
         lifecycle.current_stop_loss;

      transition_request.requested_take_profit =
         lifecycle.current_take_profit;

      transition_request.requested_close_price =
         snapshot.price;

      transition_request.realized_profit_delta =
         snapshot.profit;

      transition_request.realized_swap_delta =
         snapshot.swap;

      transition_request.realized_commission_delta =
         snapshot.commission+
         snapshot.fee;

      transition_request.closing_order_ticket =
         snapshot.order_ticket;

      transition_request.closing_deal_ticket =
         snapshot.deal_ticket;

      transition_request.request_time =
         snapshot.deal_time > 0 ?
         snapshot.deal_time :
         current_time;

      transition_request.broker_sync_time =
         current_time;

      transition_request.broker_position_present =
         false;

      transition_request.broker_state_confirmed =
         true;

      transition_request.recovered =
         lifecycle.recovered;

      transition_request.reconciliation_required =
         false;

      transition_request.explicit_request =
         true;

      transition_request.description =
         StringFormat(
            "Authoritative broker deal %I64u closes lifecycle %I64u as %s.",
            snapshot.deal_ticket,
            lifecycle.lifecycle_id,
            FTSTradeLifecycleCloseClassToString(
               close_class));

      transition_request.valid =
         true;

      string request_error =
         "";

      if(!FTSValidateTradeLifecycleTransitionRequest(
            transition_request,
            request_error))
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_TRANSITION_FAILED;

         synchronization_result.final_close =
            true;

         synchronization_result.transition_reason =
            close_reason;

         synchronization_result.close_class =
            close_class;

         synchronization_result.message =
            StringFormat(
               "Closing lifecycle transition request is invalid: %s",
               request_error);

         synchronization_result.error_message =
            synchronization_result.message;

         synchronization_result.valid =
            true;

         m_statistics.transition_failures++;
         m_statistics.latest_failure_time =
            current_time;

         m_statistics.last_error =
            synchronization_result.message;

         error_message =
            synchronization_result.message;

         return(false);
        }

      SFTSTradeLifecycle updated_lifecycle;
      updated_lifecycle.Reset();

      SFTSTradeLifecycleTransitionResult transition_result;
      transition_result.Reset();

      string transition_error =
         "";

      if(!m_transition.TransitionExplicitly(
            transition_request,
            updated_lifecycle,
            transition_result,
            transition_error))
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_TRANSITION_FAILED;

         synchronization_result.final_close =
            true;

         synchronization_result.transition_reason =
            close_reason;

         synchronization_result.close_class =
            close_class;

         synchronization_result.message =
            StringFormat(
               "Unable to apply authoritative closing transition: %s",
               transition_error);

         synchronization_result.error_message =
            synchronization_result.message;

         synchronization_result.valid =
            true;

         m_statistics.transition_failures++;
         m_statistics.latest_failure_time =
            current_time;

         m_statistics.last_error =
            synchronization_result.message;

         error_message =
            synchronization_result.message;

         return(false);
        }

      synchronization_result.result =
         FTS_TRADE_LIFECYCLE_TRANSACTION_CLOSE_APPLIED;

      synchronization_result.state_after =
         updated_lifecycle.state;

      synchronization_result.transition_reason =
         close_reason;

      synchronization_result.close_class =
         close_class;

      synchronization_result.final_close =
         true;

      synchronization_result.processed =
         true;

      synchronization_result.lifecycle_updated =
         true;

      synchronization_result.message =
         StringFormat(
            "Deal %I64u closed lifecycle %I64u as %s.",
            snapshot.deal_ticket,
            updated_lifecycle.lifecycle_id,
            FTSTradeLifecycleCloseClassToString(
               close_class));

      synchronization_result.valid =
         true;

      string result_validation_error =
         "";

      if(!FTSValidateTradeLifecycleTransactionResult(
            synchronization_result,
            result_validation_error))
        {
         synchronization_result.error_message =
            result_validation_error;

         m_statistics.internal_failures++;
         m_statistics.latest_failure_time =
            current_time;

         m_statistics.last_error =
            result_validation_error;

         error_message =
            result_validation_error;

         return(false);
        }

      m_statistics.final_close_deals++;

      m_statistics.latest_close_time =
         current_time;

      IncrementClosureStatistic(
         close_class);

      SFTSTradeLifecycleTransactionRecord archive_record;
      archive_record.Reset();

      string archive_error =
         "";

      if(!ArchiveRecord(
            transaction,
            snapshot,
            updated_lifecycle,
            synchronization_result,
            archive_record,
            archive_error))
        {
         synchronization_result.result =
            FTS_TRADE_LIFECYCLE_TRANSACTION_ARCHIVE_FAILED;

         synchronization_result.error_message =
            archive_error;

         m_statistics.archive_failures++;
         m_statistics.latest_failure_time =
            current_time;

         m_statistics.last_error =
            archive_error;

         error_message =
            archive_error;

         return(false);
        }

      synchronization_result.transaction_record_id =
         archive_record.record_id;

      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query lifecycle by lifecycle ID.                               |
   //+------------------------------------------------------------------+
   bool GetByLifecycleId(
      const ulong          lifecycle_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      return(
         m_transition.GetByLifecycleId(
            lifecycle_id,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query lifecycle by managed-position ID.                        |
   //+------------------------------------------------------------------+
   bool GetByManagedPositionId(
      const ulong          managed_position_id,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      return(
         m_transition.GetByManagedPositionId(
            managed_position_id,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query lifecycle by position ticket.                            |
   //+------------------------------------------------------------------+
   bool GetByPositionTicket(
      const ulong          position_ticket,
      SFTSTradeLifecycle  &lifecycle,
      string              &error_message)
     {
      return(
         m_transition.GetByPositionTicket(
            position_ticket,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy immutable transaction history.                            |
   //+------------------------------------------------------------------+
   bool CopyTransactionHistory(
      SFTSTradeLifecycleTransactionRecord &records[],
      int                                 &copied_count,
      string                              &error_message)
     {
      ArrayFree(
         records);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Transaction Synchronizer is not initialized.";

         return(false);
        }

      if(m_history_count <= 0)
         return(true);

      if(ArrayResize(
            records,
            m_history_count) !=
         m_history_count)
        {
         error_message =
            "Unable to allocate lifecycle transaction-history copy.";

         return(false);
        }

      for(int i = 0;
          i < m_history_count;
          i++)
        {
         records[i] =
            m_history[i];
        }

      copied_count =
         m_history_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return synchronization statistics.                             |
   //+------------------------------------------------------------------+
   bool GetSynchronizationStatistics(
      SFTSTradeLifecycleTransactionStatistics &statistics,
      string                                  &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Transaction Synchronizer is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleTransactionStatistics(
            statistics,
            validation_error))
        {
         error_message =
            StringFormat(
               "Lifecycle transaction statistics are inconsistent: %s",
               validation_error);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Forward registration statistics.                               |
   //+------------------------------------------------------------------+
   bool GetRegistrationStatistics(
      SFTSTradeLifecycleRegistrationStatistics &statistics,
      string                                   &error_message)
     {
      return(
         m_transition.GetRegistrationStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Forward transition statistics.                                 |
   //+------------------------------------------------------------------+
   bool GetTransitionStatistics(
      SFTSTradeLifecycleTransitionStatistics &statistics,
      string                                 &error_message)
     {
      return(
         m_transition.GetTransitionStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return lifecycle counts.                                       |
   //+------------------------------------------------------------------+
   int LifecycleCount()
     {
      return(
         m_transition.LifecycleCount());
     }

   int ActiveCount()
     {
      return(
         m_transition.ActiveCount());
     }

   int ClosedCount()
     {
      return(
         m_transition.ClosedCount());
     }

   int ArchivedCount()
     {
      return(
         m_transition.ArchivedCount());
     }

   int TransactionRecordCount()
     {
      return(m_history_count);
     }

   //+------------------------------------------------------------------+
   //| Shut down transaction synchronizer.                            |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_transition.Shutdown();

      ArrayFree(
         m_history);

      m_config.SetDefaults();

      m_statistics.Reset();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_magic_number =
         0;

      m_next_synchronization_id =
         1;

      m_next_record_id =
         1;

      m_history_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };
  
  //+------------------------------------------------------------------+
//| Phase 20 Part 5A - Lifecycle Analytics Contracts                 |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Analytics constants.                                             |
//+------------------------------------------------------------------+
#define FTS_MAX_TRADE_LIFECYCLE_OBSERVATIONS          2000
#define FTS_MAX_TRADE_LIFECYCLE_ANALYTICS_RECORDS     2000
#define FTS_TRADE_LIFECYCLE_BREAKEVEN_EPSILON      0.00000001

//+------------------------------------------------------------------+
//| Closed-trade analytics outcome.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_OUTCOME
  {
   FTS_TRADE_LIFECYCLE_OUTCOME_NONE = 0,
   FTS_TRADE_LIFECYCLE_OUTCOME_WIN,
   FTS_TRADE_LIFECYCLE_OUTCOME_LOSS,
   FTS_TRADE_LIFECYCLE_OUTCOME_BREAKEVEN
  };

//+------------------------------------------------------------------+
//| Analytics processing result.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_ANALYTICS_RESULT
  {
   FTS_TRADE_LIFECYCLE_ANALYTICS_NONE = 0,
   FTS_TRADE_LIFECYCLE_ANALYTICS_OBSERVATION_UPDATED,
   FTS_TRADE_LIFECYCLE_ANALYTICS_CLOSED_TRADE_PROCESSED,
   FTS_TRADE_LIFECYCLE_ANALYTICS_DUPLICATE_LIFECYCLE,
   FTS_TRADE_LIFECYCLE_ANALYTICS_INVALID_LIFECYCLE,
   FTS_TRADE_LIFECYCLE_ANALYTICS_NOT_CLOSED,
   FTS_TRADE_LIFECYCLE_ANALYTICS_INVALID_GEOMETRY,
   FTS_TRADE_LIFECYCLE_ANALYTICS_CAPACITY_REACHED,
   FTS_TRADE_LIFECYCLE_ANALYTICS_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| One lifecycle MFE/MAE observation.                               |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleObservation
  {
   ulong lifecycle_id;
   ulong managed_position_id;
   ulong position_ticket;

   double maximum_favorable_excursion_price;
   double maximum_adverse_excursion_price;

   double maximum_favorable_excursion_r;
   double maximum_adverse_excursion_r;

   datetime first_observation_time;
   datetime latest_observation_time;

   ulong observation_count;

   bool closed;
   bool valid;

   string summary;
   string error_message;

   void Reset()
     {
      lifecycle_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      maximum_favorable_excursion_price =
         0.0;

      maximum_adverse_excursion_price =
         0.0;

      maximum_favorable_excursion_r =
         0.0;

      maximum_adverse_excursion_r =
         0.0;

      first_observation_time =
         0;

      latest_observation_time =
         0;

      observation_count =
         0;

      closed =
         false;

      valid =
         false;

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| One processed closed-lifecycle analytics record.                 |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleAnalyticsRecord
  {
   ulong record_id;
   ulong lifecycle_id;
   ulong managed_position_id;
   ulong position_ticket;

   ENUM_FTS_TRADE_LIFECYCLE_OUTCOME outcome;
   ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class;

   double gross_profit;
   double swap;
   double commission;
   double net_profit;

   double risk_price_distance;
   double initial_volume;
   double risk_value_proxy;
   double r_multiple;

   double maximum_favorable_excursion_price;
   double maximum_adverse_excursion_price;
   double maximum_favorable_excursion_r;
   double maximum_adverse_excursion_r;

   long duration_seconds;

   datetime open_time;
   datetime close_time;
   datetime processing_time;

   bool recovered;
   bool reconciliation_involved;
   bool valid;
   bool immutable;

   string summary;
   string error_message;

   void Reset()
     {
      record_id =
         0;

      lifecycle_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      outcome =
         FTS_TRADE_LIFECYCLE_OUTCOME_NONE;

      close_class =
         FTS_TRADE_LIFECYCLE_CLOSE_NONE;

      gross_profit =
         0.0;

      swap =
         0.0;

      commission =
         0.0;

      net_profit =
         0.0;

      risk_price_distance =
         0.0;

      initial_volume =
         0.0;

      risk_value_proxy =
         0.0;

      r_multiple =
         0.0;

      maximum_favorable_excursion_price =
         0.0;

      maximum_adverse_excursion_price =
         0.0;

      maximum_favorable_excursion_r =
         0.0;

      maximum_adverse_excursion_r =
         0.0;

      duration_seconds =
         0;

      open_time =
         0;

      close_time =
         0;

      processing_time =
         0;

      recovered =
         false;

      reconciliation_involved =
         false;

      valid =
         false;

      immutable =
         false;

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Public analytics processing result.                              |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleAnalyticsResult
  {
   ulong analytics_result_id;
   ulong analytics_record_id;

   ulong lifecycle_id;
   ulong managed_position_id;
   ulong position_ticket;

   ENUM_FTS_TRADE_LIFECYCLE_ANALYTICS_RESULT result;
   ENUM_FTS_TRADE_LIFECYCLE_OUTCOME outcome;
   ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class;

   double net_profit;
   double r_multiple;
   double maximum_favorable_excursion_r;
   double maximum_adverse_excursion_r;

   long duration_seconds;

   datetime processing_time;

   bool processed;
   bool duplicate;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      analytics_result_id =
         0;

      analytics_record_id =
         0;

      lifecycle_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      result =
         FTS_TRADE_LIFECYCLE_ANALYTICS_NONE;

      outcome =
         FTS_TRADE_LIFECYCLE_OUTCOME_NONE;

      close_class =
         FTS_TRADE_LIFECYCLE_CLOSE_NONE;

      net_profit =
         0.0;

      r_multiple =
         0.0;

      maximum_favorable_excursion_r =
         0.0;

      maximum_adverse_excursion_r =
         0.0;

      duration_seconds =
         0;

      processing_time =
         0;

      processed =
         false;

      duplicate =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Cumulative lifecycle analytics statistics.                       |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleAnalyticsStatistics
  {
   ulong processed_lifecycles;

   ulong winning_trades;
   ulong losing_trades;
   ulong breakeven_trades;

   ulong take_profit_closures;
   ulong stop_loss_closures;
   ulong manual_closures;
   ulong broker_closures;
   ulong margin_closures;
   ulong emergency_risk_closures;
   ulong reconciliation_closures;
   ulong unknown_closures;

   ulong recovered_trades;
   ulong reconciliation_involved_trades;

   ulong duplicate_processing_blocks;
   ulong invalid_lifecycle_rejections;
   ulong not_closed_rejections;
   ulong geometry_rejections;
   ulong capacity_rejections;
   ulong internal_failures;

   ulong current_win_streak;
   ulong current_loss_streak;
   ulong maximum_win_streak;
   ulong maximum_loss_streak;

   double gross_profit;
   double gross_loss;
   double net_profit;

   double cumulative_winning_profit;
   double cumulative_losing_profit;

   double largest_winner;
   double largest_loser;

   double cumulative_r_multiple;
   double cumulative_winning_r;
   double cumulative_losing_r;

   double best_r_multiple;
   double worst_r_multiple;

   double cumulative_mfe_r;
   double cumulative_mae_r;
   double best_mfe_r;
   double worst_mae_r;

   long cumulative_duration_seconds;
   long longest_duration_seconds;
   long shortest_duration_seconds;

   datetime initialization_time;
   datetime latest_processing_time;
   datetime latest_win_time;
   datetime latest_loss_time;
   datetime latest_breakeven_time;

   string last_error;

   void Reset()
     {
      processed_lifecycles =
         0;

      winning_trades =
         0;

      losing_trades =
         0;

      breakeven_trades =
         0;

      take_profit_closures =
         0;

      stop_loss_closures =
         0;

      manual_closures =
         0;

      broker_closures =
         0;

      margin_closures =
         0;

      emergency_risk_closures =
         0;

      reconciliation_closures =
         0;

      unknown_closures =
         0;

      recovered_trades =
         0;

      reconciliation_involved_trades =
         0;

      duplicate_processing_blocks =
         0;

      invalid_lifecycle_rejections =
         0;

      not_closed_rejections =
         0;

      geometry_rejections =
         0;

      capacity_rejections =
         0;

      internal_failures =
         0;

      current_win_streak =
         0;

      current_loss_streak =
         0;

      maximum_win_streak =
         0;

      maximum_loss_streak =
         0;

      gross_profit =
         0.0;

      gross_loss =
         0.0;

      net_profit =
         0.0;

      cumulative_winning_profit =
         0.0;

      cumulative_losing_profit =
         0.0;

      largest_winner =
         0.0;

      largest_loser =
         0.0;

      cumulative_r_multiple =
         0.0;

      cumulative_winning_r =
         0.0;

      cumulative_losing_r =
         0.0;

      best_r_multiple =
         0.0;

      worst_r_multiple =
         0.0;

      cumulative_mfe_r =
         0.0;

      cumulative_mae_r =
         0.0;

      best_mfe_r =
         0.0;

      worst_mae_r =
         0.0;

      cumulative_duration_seconds =
         0;

      longest_duration_seconds =
         0;

      shortest_duration_seconds =
         0;

      initialization_time =
         0;

      latest_processing_time =
         0;

      latest_win_time =
         0;

      latest_loss_time =
         0;

      latest_breakeven_time =
         0;

      last_error =
         "";
     }

   double WinRatePercent()
     {
      if(processed_lifecycles == 0)
         return(0.0);

      return(
         (double)winning_trades/
         (double)processed_lifecycles*
         100.0);
     }

   double LossRatePercent()
     {
      if(processed_lifecycles == 0)
         return(0.0);

      return(
         (double)losing_trades/
         (double)processed_lifecycles*
         100.0);
     }

   double BreakevenRatePercent()
     {
      if(processed_lifecycles == 0)
         return(0.0);

      return(
         (double)breakeven_trades/
         (double)processed_lifecycles*
         100.0);
     }

   double AverageNetProfit()
     {
      if(processed_lifecycles == 0)
         return(0.0);

      return(
         net_profit/
         (double)processed_lifecycles);
     }

   double AverageWinningTrade()
     {
      if(winning_trades == 0)
         return(0.0);

      return(
         cumulative_winning_profit/
         (double)winning_trades);
     }

   double AverageLosingTrade()
     {
      if(losing_trades == 0)
         return(0.0);

      return(
         cumulative_losing_profit/
         (double)losing_trades);
     }

   double ProfitFactor()
     {
      if(gross_loss <=
         FTS_TRADE_LIFECYCLE_BREAKEVEN_EPSILON)
         return(0.0);

      return(
         gross_profit/
         gross_loss);
     }

   double Expectancy()
     {
      if(processed_lifecycles == 0)
         return(0.0);

      return(
         net_profit/
         (double)processed_lifecycles);
     }

   double AverageRMultiple()
     {
      if(processed_lifecycles == 0)
         return(0.0);

      return(
         cumulative_r_multiple/
         (double)processed_lifecycles);
     }

   double AverageMFER()
     {
      if(processed_lifecycles == 0)
         return(0.0);

      return(
         cumulative_mfe_r/
         (double)processed_lifecycles);
     }

   double AverageMAER()
     {
      if(processed_lifecycles == 0)
         return(0.0);

      return(
         cumulative_mae_r/
         (double)processed_lifecycles);
     }

   double AverageDurationSeconds()
     {
      if(processed_lifecycles == 0)
         return(0.0);

      return(
         (double)cumulative_duration_seconds/
         (double)processed_lifecycles);
     }
  };

//+------------------------------------------------------------------+
//| Public analytics snapshot.                                       |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleAnalyticsSnapshot
  {
   ulong observation_count;
   ulong processed_record_count;

   ulong processed_lifecycles;
   ulong winning_trades;
   ulong losing_trades;
   ulong breakeven_trades;

   double win_rate_percent;
   double profit_factor;
   double expectancy;
   double average_r_multiple;
   double average_mfe_r;
   double average_mae_r;

   double net_profit;
   double largest_winner;
   double largest_loser;

   ulong current_win_streak;
   ulong current_loss_streak;
   ulong maximum_win_streak;
   ulong maximum_loss_streak;

   double average_duration_seconds;
   long longest_duration_seconds;
   long shortest_duration_seconds;

   datetime initialization_time;
   datetime latest_processing_time;

   bool initialized;
   bool operational;
   bool valid;

   string last_error;

   void Reset()
     {
      observation_count =
         0;

      processed_record_count =
         0;

      processed_lifecycles =
         0;

      winning_trades =
         0;

      losing_trades =
         0;

      breakeven_trades =
         0;

      win_rate_percent =
         0.0;

      profit_factor =
         0.0;

      expectancy =
         0.0;

      average_r_multiple =
         0.0;

      average_mfe_r =
         0.0;

      average_mae_r =
         0.0;

      net_profit =
         0.0;

      largest_winner =
         0.0;

      largest_loser =
         0.0;

      current_win_streak =
         0;

      current_loss_streak =
         0;

      maximum_win_streak =
         0;

      maximum_loss_streak =
         0;

      average_duration_seconds =
         0.0;

      longest_duration_seconds =
         0;

      shortest_duration_seconds =
         0;

      initialization_time =
         0;

      latest_processing_time =
         0;

      initialized =
         false;

      operational =
         false;

      valid =
         false;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Convert lifecycle outcome to string.                             |
//+------------------------------------------------------------------+
string FTSTradeLifecycleOutcomeToString(
   const ENUM_FTS_TRADE_LIFECYCLE_OUTCOME outcome)
  {
   switch(outcome)
     {
      case FTS_TRADE_LIFECYCLE_OUTCOME_NONE:
         return("NONE");

      case FTS_TRADE_LIFECYCLE_OUTCOME_WIN:
         return("WIN");

      case FTS_TRADE_LIFECYCLE_OUTCOME_LOSS:
         return("LOSS");

      case FTS_TRADE_LIFECYCLE_OUTCOME_BREAKEVEN:
         return("BREAKEVEN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert analytics result to string.                              |
//+------------------------------------------------------------------+
string FTSTradeLifecycleAnalyticsResultToString(
   const ENUM_FTS_TRADE_LIFECYCLE_ANALYTICS_RESULT result)
  {
   switch(result)
     {
      case FTS_TRADE_LIFECYCLE_ANALYTICS_NONE:
         return("NONE");

      case FTS_TRADE_LIFECYCLE_ANALYTICS_OBSERVATION_UPDATED:
         return("OBSERVATION_UPDATED");

      case FTS_TRADE_LIFECYCLE_ANALYTICS_CLOSED_TRADE_PROCESSED:
         return("CLOSED_TRADE_PROCESSED");

      case FTS_TRADE_LIFECYCLE_ANALYTICS_DUPLICATE_LIFECYCLE:
         return("DUPLICATE_LIFECYCLE");

      case FTS_TRADE_LIFECYCLE_ANALYTICS_INVALID_LIFECYCLE:
         return("INVALID_LIFECYCLE");

      case FTS_TRADE_LIFECYCLE_ANALYTICS_NOT_CLOSED:
         return("NOT_CLOSED");

      case FTS_TRADE_LIFECYCLE_ANALYTICS_INVALID_GEOMETRY:
         return("INVALID_GEOMETRY");

      case FTS_TRADE_LIFECYCLE_ANALYTICS_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_TRADE_LIFECYCLE_ANALYTICS_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Resolve outcome from net result.                                 |
//+------------------------------------------------------------------+
ENUM_FTS_TRADE_LIFECYCLE_OUTCOME
FTSResolveTradeLifecycleOutcome(
   const double net_profit)
  {
   if(net_profit >
      FTS_TRADE_LIFECYCLE_BREAKEVEN_EPSILON)
     {
      return(
         FTS_TRADE_LIFECYCLE_OUTCOME_WIN);
     }

   if(net_profit <
      -FTS_TRADE_LIFECYCLE_BREAKEVEN_EPSILON)
     {
      return(
         FTS_TRADE_LIFECYCLE_OUTCOME_LOSS);
     }

   return(
      FTS_TRADE_LIFECYCLE_OUTCOME_BREAKEVEN);
  }

//+------------------------------------------------------------------+
//| Validate lifecycle observation.                                  |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleObservation(
   SFTSTradeLifecycleObservation &observation,
   string                        &error_message)
  {
   error_message =
      "";

   if(!observation.valid)
     {
      error_message =
         "Trade Lifecycle observation is not marked valid.";

      return(false);
     }

   if(observation.lifecycle_id == 0 ||
      observation.managed_position_id == 0 ||
      observation.position_ticket == 0)
     {
      error_message =
         "Trade Lifecycle observation identifiers are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         observation.maximum_favorable_excursion_price) ||
      !MathIsValidNumber(
         observation.maximum_adverse_excursion_price) ||
      !MathIsValidNumber(
         observation.maximum_favorable_excursion_r) ||
      !MathIsValidNumber(
         observation.maximum_adverse_excursion_r) ||
      observation.maximum_favorable_excursion_price < 0.0 ||
      observation.maximum_adverse_excursion_price < 0.0 ||
      observation.maximum_favorable_excursion_r < 0.0 ||
      observation.maximum_adverse_excursion_r < 0.0)
     {
      error_message =
         "Trade Lifecycle observation excursion values are invalid.";

      return(false);
     }

   if(observation.first_observation_time <= 0 ||
      observation.latest_observation_time <= 0 ||
      observation.latest_observation_time <
         observation.first_observation_time ||
      observation.observation_count == 0)
     {
      error_message =
         "Trade Lifecycle observation timing is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one immutable analytics record.                         |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleAnalyticsRecord(
   SFTSTradeLifecycleAnalyticsRecord &record,
   string                            &error_message)
  {
   error_message =
      "";

   if(!record.valid ||
      !record.immutable)
     {
      error_message =
         "Trade Lifecycle analytics record is not valid and immutable.";

      return(false);
     }

   if(record.record_id == 0 ||
      record.lifecycle_id == 0 ||
      record.managed_position_id == 0 ||
      record.position_ticket == 0)
     {
      error_message =
         "Trade Lifecycle analytics record identifiers are invalid.";

      return(false);
     }

   if(record.outcome <=
         FTS_TRADE_LIFECYCLE_OUTCOME_NONE ||
      record.outcome >
         FTS_TRADE_LIFECYCLE_OUTCOME_BREAKEVEN)
     {
      error_message =
         "Trade Lifecycle analytics record outcome is invalid.";

      return(false);
     }

   if(record.close_class ==
      FTS_TRADE_LIFECYCLE_CLOSE_NONE)
     {
      error_message =
         "Trade Lifecycle analytics record lacks close classification.";

      return(false);
     }

   if(!MathIsValidNumber(record.gross_profit) ||
      !MathIsValidNumber(record.swap) ||
      !MathIsValidNumber(record.commission) ||
      !MathIsValidNumber(record.net_profit) ||
      !MathIsValidNumber(record.risk_price_distance) ||
      !MathIsValidNumber(record.initial_volume) ||
      !MathIsValidNumber(record.risk_value_proxy) ||
      !MathIsValidNumber(record.r_multiple) ||
      !MathIsValidNumber(record.maximum_favorable_excursion_r) ||
      !MathIsValidNumber(record.maximum_adverse_excursion_r))
     {
      error_message =
         "Trade Lifecycle analytics record contains invalid numeric values.";

      return(false);
     }

   if(record.risk_price_distance <= 0.0 ||
      record.initial_volume <= 0.0 ||
      record.risk_value_proxy <= 0.0)
     {
      error_message =
         "Trade Lifecycle analytics record risk geometry is invalid.";

      return(false);
     }

   if(record.duration_seconds < 0 ||
      record.open_time <= 0 ||
      record.close_time <= 0 ||
      record.close_time < record.open_time ||
      record.processing_time <= 0)
     {
      error_message =
         "Trade Lifecycle analytics record duration is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate analytics result.                                       |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleAnalyticsResult(
   SFTSTradeLifecycleAnalyticsResult &result,
   string                            &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Trade Lifecycle analytics result is not marked valid.";

      return(false);
     }

   if(result.analytics_result_id == 0 ||
      result.lifecycle_id == 0 ||
      result.managed_position_id == 0 ||
      result.position_ticket == 0 ||
      result.processing_time <= 0)
     {
      error_message =
         "Trade Lifecycle analytics result identity is invalid.";

      return(false);
     }

   if(result.result <=
         FTS_TRADE_LIFECYCLE_ANALYTICS_NONE ||
      result.result >
         FTS_TRADE_LIFECYCLE_ANALYTICS_INTERNAL_ERROR)
     {
      error_message =
         "Trade Lifecycle analytics result classification is invalid.";

      return(false);
     }

   if(result.processed &&
      result.result !=
         FTS_TRADE_LIFECYCLE_ANALYTICS_CLOSED_TRADE_PROCESSED)
     {
      error_message =
         "Processed lifecycle analytics result has inconsistent classification.";

      return(false);
     }

   if(result.processed &&
      result.analytics_record_id == 0)
     {
      error_message =
         "Processed lifecycle analytics result lacks record identity.";

      return(false);
     }

   if(result.duplicate &&
      result.result !=
         FTS_TRADE_LIFECYCLE_ANALYTICS_DUPLICATE_LIFECYCLE)
     {
      error_message =
         "Duplicate analytics result has inconsistent classification.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate analytics statistics.                                   |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleAnalyticsStatistics(
   SFTSTradeLifecycleAnalyticsStatistics &statistics,
   string                                &error_message)
  {
   error_message =
      "";

   if(statistics.winning_trades+
      statistics.losing_trades+
      statistics.breakeven_trades !=
      statistics.processed_lifecycles)
     {
      error_message =
         "Lifecycle analytics outcome counts do not equal processed lifecycles.";

      return(false);
     }

   if(statistics.current_win_streak >
         statistics.maximum_win_streak ||
      statistics.current_loss_streak >
         statistics.maximum_loss_streak)
     {
      error_message =
         "Lifecycle analytics streak statistics are inconsistent.";

      return(false);
     }

   if(statistics.gross_profit < 0.0 ||
      statistics.gross_loss < 0.0 ||
      statistics.cumulative_winning_profit < 0.0 ||
      statistics.cumulative_losing_profit > 0.0)
     {
      error_message =
         "Lifecycle analytics profit aggregates are inconsistent.";

      return(false);
     }

   if(statistics.cumulative_duration_seconds < 0 ||
      statistics.longest_duration_seconds < 0 ||
      statistics.shortest_duration_seconds < 0)
     {
      error_message =
         "Lifecycle analytics duration aggregates are invalid.";

      return(false);
     }

   if(statistics.processed_lifecycles > 0 &&
      statistics.longest_duration_seconds <
         statistics.shortest_duration_seconds)
     {
      error_message =
         "Lifecycle analytics duration range is inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate analytics snapshot.                                     |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleAnalyticsSnapshot(
   SFTSTradeLifecycleAnalyticsSnapshot &snapshot,
   string                              &error_message)
  {
   error_message =
      "";

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.valid))
     {
      error_message =
         "Operational Lifecycle Analytics snapshot is inconsistent.";

      return(false);
     }

   if(snapshot.winning_trades+
      snapshot.losing_trades+
      snapshot.breakeven_trades !=
      snapshot.processed_lifecycles)
     {
      error_message =
         "Lifecycle Analytics snapshot outcomes do not equal processed lifecycles.";

      return(false);
     }

   if(snapshot.current_win_streak >
         snapshot.maximum_win_streak ||
      snapshot.current_loss_streak >
         snapshot.maximum_loss_streak)
     {
      error_message =
         "Lifecycle Analytics snapshot streaks are inconsistent.";

      return(false);
     }

   if(snapshot.processed_lifecycles > 0 &&
      snapshot.longest_duration_seconds <
         snapshot.shortest_duration_seconds)
     {
      error_message =
         "Lifecycle Analytics snapshot duration range is inconsistent.";

      return(false);
     }

   return(true);
  }
  
  //+------------------------------------------------------------------+
//| Phase 20 Part 5B - Lifecycle Analytics Engine                    |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Lifecycle Analytics Engine.                                      |
//+------------------------------------------------------------------+
class CFTSTradeLifecycleAnalyticsEngine
  {
private:
   SFTSTradeLifecycleObservation       m_observations[];
   SFTSTradeLifecycleAnalyticsRecord   m_records[];

   SFTSTradeLifecycleAnalyticsStatistics m_statistics;

   ulong m_next_result_id;
   ulong m_next_record_id;

   int   m_observation_count;
   int   m_record_count;

   bool  m_initialized;

   //+------------------------------------------------------------------+
   //| Find observation index by lifecycle ID.                         |
   //+------------------------------------------------------------------+
   int FindObservationIndex(
      const ulong lifecycle_id)
     {
      if(lifecycle_id == 0)
         return(-1);

      for(int i = 0;
          i < m_observation_count;
          i++)
        {
         if(!m_observations[i].valid)
            continue;

         if(m_observations[i].lifecycle_id ==
            lifecycle_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find processed analytics record by lifecycle ID.                |
   //+------------------------------------------------------------------+
   int FindRecordIndex(
      const ulong lifecycle_id)
     {
      if(lifecycle_id == 0)
         return(-1);

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         if(!m_records[i].valid)
            continue;

         if(m_records[i].lifecycle_id ==
            lifecycle_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Increment close-class distribution.                            |
   //+------------------------------------------------------------------+
   void IncrementCloseClassStatistic(
      const ENUM_FTS_TRADE_LIFECYCLE_CLOSE_CLASS close_class)
     {
      switch(close_class)
        {
         case FTS_TRADE_LIFECYCLE_CLOSE_TAKE_PROFIT:
            m_statistics.take_profit_closures++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSE_STOP_LOSS:
            m_statistics.stop_loss_closures++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSE_MANUAL:
            m_statistics.manual_closures++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSE_BROKER:
            m_statistics.broker_closures++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSE_MARGIN:
            m_statistics.margin_closures++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSE_EMERGENCY_RISK:
            m_statistics.emergency_risk_closures++;
            break;

         case FTS_TRADE_LIFECYCLE_CLOSE_RECONCILIATION:
            m_statistics.reconciliation_closures++;
            break;

         default:
            m_statistics.unknown_closures++;
            break;
        }
     }

   //+------------------------------------------------------------------+
   //| Update streak statistics.                                      |
   //+------------------------------------------------------------------+
   void UpdateStreaks(
      const ENUM_FTS_TRADE_LIFECYCLE_OUTCOME outcome)
     {
      if(outcome ==
         FTS_TRADE_LIFECYCLE_OUTCOME_WIN)
        {
         m_statistics.current_win_streak++;

         m_statistics.current_loss_streak =
            0;

         if(m_statistics.current_win_streak >
            m_statistics.maximum_win_streak)
           {
            m_statistics.maximum_win_streak =
               m_statistics.current_win_streak;
           }

         return;
        }

      if(outcome ==
         FTS_TRADE_LIFECYCLE_OUTCOME_LOSS)
        {
         m_statistics.current_loss_streak++;

         m_statistics.current_win_streak =
            0;

         if(m_statistics.current_loss_streak >
            m_statistics.maximum_loss_streak)
           {
            m_statistics.maximum_loss_streak =
               m_statistics.current_loss_streak;
           }

         return;
        }

      m_statistics.current_win_streak =
         0;

      m_statistics.current_loss_streak =
         0;
     }

   //+------------------------------------------------------------------+
   //| Build one rejection result.                                    |
   //+------------------------------------------------------------------+
   bool RejectProcessing(
      SFTSTradeLifecycle &lifecycle,
      const ENUM_FTS_TRADE_LIFECYCLE_ANALYTICS_RESULT result_code,
      const string message,
      SFTSTradeLifecycleAnalyticsResult &result,
      string &error_message)
     {
      result.Reset();

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      result.analytics_result_id =
         m_next_result_id;

      if(m_next_result_id > 0)
         m_next_result_id++;

      result.lifecycle_id =
         lifecycle.lifecycle_id;

      result.managed_position_id =
         lifecycle.managed_position_id;

      result.position_ticket =
         lifecycle.position_ticket;

      result.result =
         result_code;

      result.outcome =
         FTS_TRADE_LIFECYCLE_OUTCOME_NONE;

      result.close_class =
         lifecycle.close_class;

      result.processing_time =
         current_time;

      result.processed =
         false;

      result.duplicate =
         result_code ==
         FTS_TRADE_LIFECYCLE_ANALYTICS_DUPLICATE_LIFECYCLE;

      result.valid =
         true;

      result.message =
         message;

      result.error_message =
         message;

      m_statistics.latest_processing_time =
         current_time;

      m_statistics.last_error =
         message;

      switch(result_code)
        {
         case FTS_TRADE_LIFECYCLE_ANALYTICS_DUPLICATE_LIFECYCLE:
            m_statistics.duplicate_processing_blocks++;
            break;

         case FTS_TRADE_LIFECYCLE_ANALYTICS_INVALID_LIFECYCLE:
            m_statistics.invalid_lifecycle_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_ANALYTICS_NOT_CLOSED:
            m_statistics.not_closed_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_ANALYTICS_INVALID_GEOMETRY:
            m_statistics.geometry_rejections++;
            break;

         case FTS_TRADE_LIFECYCLE_ANALYTICS_CAPACITY_REACHED:
            m_statistics.capacity_rejections++;
            break;

         default:
            m_statistics.internal_failures++;
            break;
        }

      error_message =
         message;

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Copy observation values into analytics record.                 |
   //+------------------------------------------------------------------+
   void ApplyObservationToRecord(
      const ulong lifecycle_id,
      SFTSTradeLifecycleAnalyticsRecord &record)
     {
      const int index =
         FindObservationIndex(
            lifecycle_id);

      if(index < 0)
         return;

      record.maximum_favorable_excursion_price =
         m_observations[index].
         maximum_favorable_excursion_price;

      record.maximum_adverse_excursion_price =
         m_observations[index].
         maximum_adverse_excursion_price;

      record.maximum_favorable_excursion_r =
         m_observations[index].
         maximum_favorable_excursion_r;

      record.maximum_adverse_excursion_r =
         m_observations[index].
         maximum_adverse_excursion_r;

      m_observations[index].closed =
         true;
     }

   //+------------------------------------------------------------------+
   //| Update cumulative statistics from immutable record.            |
   //+------------------------------------------------------------------+
   void ApplyRecordToStatistics(
      SFTSTradeLifecycleAnalyticsRecord &record)
     {
      m_statistics.processed_lifecycles++;

      m_statistics.net_profit +=
         record.net_profit;

      m_statistics.cumulative_r_multiple +=
         record.r_multiple;

      m_statistics.cumulative_mfe_r +=
         record.maximum_favorable_excursion_r;

      m_statistics.cumulative_mae_r +=
         record.maximum_adverse_excursion_r;

      m_statistics.cumulative_duration_seconds +=
         record.duration_seconds;

      if(m_statistics.processed_lifecycles == 1)
        {
         m_statistics.largest_winner =
            record.net_profit;

         m_statistics.largest_loser =
            record.net_profit;

         m_statistics.best_r_multiple =
            record.r_multiple;

         m_statistics.worst_r_multiple =
            record.r_multiple;

         m_statistics.best_mfe_r =
            record.maximum_favorable_excursion_r;

         m_statistics.worst_mae_r =
            record.maximum_adverse_excursion_r;

         m_statistics.longest_duration_seconds =
            record.duration_seconds;

         m_statistics.shortest_duration_seconds =
            record.duration_seconds;
        }
      else
        {
         if(record.net_profit >
            m_statistics.largest_winner)
           {
            m_statistics.largest_winner =
               record.net_profit;
           }

         if(record.net_profit <
            m_statistics.largest_loser)
           {
            m_statistics.largest_loser =
               record.net_profit;
           }

         if(record.r_multiple >
            m_statistics.best_r_multiple)
           {
            m_statistics.best_r_multiple =
               record.r_multiple;
           }

         if(record.r_multiple <
            m_statistics.worst_r_multiple)
           {
            m_statistics.worst_r_multiple =
               record.r_multiple;
           }

         if(record.maximum_favorable_excursion_r >
            m_statistics.best_mfe_r)
           {
            m_statistics.best_mfe_r =
               record.maximum_favorable_excursion_r;
           }

         if(record.maximum_adverse_excursion_r >
            m_statistics.worst_mae_r)
           {
            m_statistics.worst_mae_r =
               record.maximum_adverse_excursion_r;
           }

         if(record.duration_seconds >
            m_statistics.longest_duration_seconds)
           {
            m_statistics.longest_duration_seconds =
               record.duration_seconds;
           }

         if(record.duration_seconds <
            m_statistics.shortest_duration_seconds)
           {
            m_statistics.shortest_duration_seconds =
               record.duration_seconds;
           }
        }

      if(record.outcome ==
         FTS_TRADE_LIFECYCLE_OUTCOME_WIN)
        {
         m_statistics.winning_trades++;

         m_statistics.gross_profit +=
            record.net_profit;

         m_statistics.cumulative_winning_profit +=
            record.net_profit;

         m_statistics.cumulative_winning_r +=
            record.r_multiple;

         m_statistics.latest_win_time =
            record.processing_time;
        }
      else
      if(record.outcome ==
         FTS_TRADE_LIFECYCLE_OUTCOME_LOSS)
        {
         m_statistics.losing_trades++;

         m_statistics.gross_loss +=
            MathAbs(
               record.net_profit);

         m_statistics.cumulative_losing_profit +=
            record.net_profit;

         m_statistics.cumulative_losing_r +=
            record.r_multiple;

         m_statistics.latest_loss_time =
            record.processing_time;
        }
      else
        {
         m_statistics.breakeven_trades++;

         m_statistics.latest_breakeven_time =
            record.processing_time;
        }

      if(record.recovered)
         m_statistics.recovered_trades++;

      if(record.reconciliation_involved)
         m_statistics.reconciliation_involved_trades++;

      IncrementCloseClassStatistic(
         record.close_class);

      UpdateStreaks(
         record.outcome);

      m_statistics.latest_processing_time =
         record.processing_time;

      m_statistics.last_error =
         "";
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeLifecycleAnalyticsEngine()
     {
      ArrayFree(
         m_observations);

      ArrayFree(
         m_records);

      m_statistics.Reset();

      m_next_result_id =
         1;

      m_next_record_id =
         1;

      m_observation_count =
         0;

      m_record_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize analytics engine.                                   |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Engine is already initialized.";

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Trade Lifecycle Analytics initialization time.";

         return(false);
        }

      ArrayFree(
         m_observations);

      ArrayFree(
         m_records);

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_result_id =
         1;

      m_next_record_id =
         1;

      m_observation_count =
         0;

      m_record_count =
         0;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Observe MFE and MAE for one lifecycle.                          |
   //+------------------------------------------------------------------+
   bool ObserveLifecycle(
      SFTSTradeLifecycle &lifecycle,
      const double maximum_favorable_excursion_price,
      const double maximum_adverse_excursion_price,
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Engine is not initialized.";

         return(false);
        }

      string lifecycle_error =
         "";

      if(!FTSValidateTradeLifecycle(
            lifecycle,
            lifecycle_error))
        {
         error_message =
            StringFormat(
               "Lifecycle is invalid for analytics observation: %s",
               lifecycle_error);

         return(false);
        }

      if(!MathIsValidNumber(
            maximum_favorable_excursion_price) ||
         !MathIsValidNumber(
            maximum_adverse_excursion_price) ||
         maximum_favorable_excursion_price < 0.0 ||
         maximum_adverse_excursion_price < 0.0)
        {
         error_message =
            "Lifecycle Analytics observation contains invalid MFE or MAE.";

         return(false);
        }

      if(lifecycle.initial_risk_distance_price <= 0.0)
        {
         error_message =
            "Lifecycle Analytics observation lacks valid initial risk geometry.";

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Lifecycle Analytics observation time.";

         return(false);
        }

      int index =
         FindObservationIndex(
            lifecycle.lifecycle_id);

      if(index < 0)
        {
         if(m_observation_count >=
            FTS_MAX_TRADE_LIFECYCLE_OBSERVATIONS)
           {
            error_message =
               "Lifecycle Analytics observation storage reached maximum capacity.";

            return(false);
           }

         const int new_size =
            m_observation_count+
            1;

         if(ArrayResize(
               m_observations,
               new_size) !=
            new_size)
           {
            error_message =
               "Unable to expand Lifecycle Analytics observation storage.";

            return(false);
           }

         index =
            m_observation_count;

         m_observations[index].Reset();

         m_observations[index].lifecycle_id =
            lifecycle.lifecycle_id;

         m_observations[index].managed_position_id =
            lifecycle.managed_position_id;

         m_observations[index].position_ticket =
            lifecycle.position_ticket;

         m_observations[index].first_observation_time =
            current_time;

         m_observation_count =
            new_size;
        }

      if(m_observations[index].closed)
        {
         error_message =
            "Closed Lifecycle Analytics observation cannot be modified.";

         return(false);
        }

      if(maximum_favorable_excursion_price >
         m_observations[index].
         maximum_favorable_excursion_price)
        {
         m_observations[index].
         maximum_favorable_excursion_price =
            maximum_favorable_excursion_price;
        }

      if(maximum_adverse_excursion_price >
         m_observations[index].
         maximum_adverse_excursion_price)
        {
         m_observations[index].
         maximum_adverse_excursion_price =
            maximum_adverse_excursion_price;
        }

      m_observations[index].
      maximum_favorable_excursion_r =
         m_observations[index].
         maximum_favorable_excursion_price/
         lifecycle.initial_risk_distance_price;

      m_observations[index].
      maximum_adverse_excursion_r =
         m_observations[index].
         maximum_adverse_excursion_price/
         lifecycle.initial_risk_distance_price;

      m_observations[index].latest_observation_time =
         current_time;

      m_observations[index].observation_count++;

      m_observations[index].valid =
         true;

      m_observations[index].summary =
         StringFormat(
            "lifecycle=%I64u mfe_price=%.10f mae_price=%.10f mfe_r=%.4f mae_r=%.4f observations=%I64u",
            lifecycle.lifecycle_id,
            m_observations[index].
            maximum_favorable_excursion_price,
            m_observations[index].
            maximum_adverse_excursion_price,
            m_observations[index].
            maximum_favorable_excursion_r,
            m_observations[index].
            maximum_adverse_excursion_r,
            m_observations[index].
            observation_count);

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleObservation(
            m_observations[index],
            validation_error))
        {
         m_observations[index].valid =
            false;

         m_observations[index].error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Process one closed lifecycle exactly once.                     |
   //+------------------------------------------------------------------+
   bool ProcessClosedLifecycle(
      SFTSTradeLifecycle                &lifecycle,
      SFTSTradeLifecycleAnalyticsResult &result,
      string                            &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Engine is not initialized.";

         return(false);
        }

      string lifecycle_error =
         "";

      if(!FTSValidateTradeLifecycle(
            lifecycle,
            lifecycle_error))
        {
         return(
            RejectProcessing(
               lifecycle,
               FTS_TRADE_LIFECYCLE_ANALYTICS_INVALID_LIFECYCLE,
               StringFormat(
                  "Lifecycle is invalid for closed-trade analytics: %s",
                  lifecycle_error),
               result,
               error_message));
        }

      const bool closed_state =
         lifecycle.closed &&
         (lifecycle.state ==
            FTS_TRADE_LIFECYCLE_CLOSED ||
          lifecycle.state ==
            FTS_TRADE_LIFECYCLE_ARCHIVED);

      if(!closed_state)
        {
         return(
            RejectProcessing(
               lifecycle,
               FTS_TRADE_LIFECYCLE_ANALYTICS_NOT_CLOSED,
               "Lifecycle Analytics requires a closed or archived lifecycle.",
               result,
               error_message));
        }

      if(FindRecordIndex(
            lifecycle.lifecycle_id) >= 0)
        {
         return(
            RejectProcessing(
               lifecycle,
               FTS_TRADE_LIFECYCLE_ANALYTICS_DUPLICATE_LIFECYCLE,
               "Lifecycle was already processed by Lifecycle Analytics.",
               result,
               error_message));
        }

      if(m_record_count >=
         FTS_MAX_TRADE_LIFECYCLE_ANALYTICS_RECORDS)
        {
         return(
            RejectProcessing(
               lifecycle,
               FTS_TRADE_LIFECYCLE_ANALYTICS_CAPACITY_REACHED,
               "Lifecycle Analytics record storage reached maximum capacity.",
               result,
               error_message));
        }

      if(lifecycle.initial_risk_distance_price <= 0.0 ||
         lifecycle.initial_volume <= 0.0 ||
         lifecycle.broker_open_time <= 0 ||
         lifecycle.close_time <= 0 ||
         lifecycle.close_time <
            lifecycle.broker_open_time)
        {
         return(
            RejectProcessing(
               lifecycle,
               FTS_TRADE_LIFECYCLE_ANALYTICS_INVALID_GEOMETRY,
               "Lifecycle Analytics cannot process invalid risk or duration geometry.",
               result,
               error_message));
        }

      if(m_next_record_id == 0 ||
         m_next_result_id == 0)
        {
         return(
            RejectProcessing(
               lifecycle,
               FTS_TRADE_LIFECYCLE_ANALYTICS_INTERNAL_ERROR,
               "Lifecycle Analytics identifier overflow.",
               result,
               error_message));
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         return(
            RejectProcessing(
               lifecycle,
               FTS_TRADE_LIFECYCLE_ANALYTICS_INTERNAL_ERROR,
               "Unable to resolve Lifecycle Analytics processing time.",
               result,
               error_message));
        }

      SFTSTradeLifecycleAnalyticsRecord record;
      record.Reset();

      record.record_id =
         m_next_record_id;

      record.lifecycle_id =
         lifecycle.lifecycle_id;

      record.managed_position_id =
         lifecycle.managed_position_id;

      record.position_ticket =
         lifecycle.position_ticket;

      record.close_class =
         lifecycle.close_class;

      record.gross_profit =
         lifecycle.realized_profit;

      record.swap =
         lifecycle.realized_swap;

      record.commission =
         lifecycle.realized_commission;

      record.net_profit =
         record.gross_profit+
         record.swap+
         record.commission;

      record.outcome =
         FTSResolveTradeLifecycleOutcome(
            record.net_profit);

      record.risk_price_distance =
         lifecycle.initial_risk_distance_price;

      record.initial_volume =
         lifecycle.initial_volume;

      record.risk_value_proxy =
         record.risk_price_distance*
         record.initial_volume;

      if(record.risk_value_proxy <= 0.0)
        {
         return(
            RejectProcessing(
               lifecycle,
               FTS_TRADE_LIFECYCLE_ANALYTICS_INVALID_GEOMETRY,
               "Lifecycle Analytics risk-value proxy is not positive.",
               result,
               error_message));
        }

      record.r_multiple =
         record.net_profit/
         record.risk_value_proxy;

      record.open_time =
         lifecycle.broker_open_time;

      record.close_time =
         lifecycle.close_time;

      record.duration_seconds =
         (long)(
            lifecycle.close_time-
            lifecycle.broker_open_time);

      record.processing_time =
         current_time;

      record.recovered =
         lifecycle.recovered;

      record.reconciliation_involved =
         lifecycle.reconciliation_state !=
            FTS_TRADE_LIFECYCLE_RECONCILIATION_NONE &&
         lifecycle.reconciliation_state !=
            FTS_TRADE_LIFECYCLE_RECONCILIATION_MATCHED;

      ApplyObservationToRecord(
         lifecycle.lifecycle_id,
         record);

      record.immutable =
         true;

      record.valid =
         true;

      record.summary =
         StringFormat(
            "record=%I64u lifecycle=%I64u outcome=%s close=%s "
            "gross=%.2f swap=%.2f commission=%.2f net=%.2f "
            "risk_proxy=%.10f r=%.4f mfe_r=%.4f mae_r=%.4f "
            "duration=%I64d recovered=%s reconciliation=%s",
            record.record_id,
            record.lifecycle_id,
            FTSTradeLifecycleOutcomeToString(
               record.outcome),
            FTSTradeLifecycleCloseClassToString(
               record.close_class),
            record.gross_profit,
            record.swap,
            record.commission,
            record.net_profit,
            record.risk_value_proxy,
            record.r_multiple,
            record.maximum_favorable_excursion_r,
            record.maximum_adverse_excursion_r,
            record.duration_seconds,
            record.recovered ?
               "true" :
               "false",
            record.reconciliation_involved ?
               "true" :
               "false");

      string record_error =
         "";

      if(!FTSValidateTradeLifecycleAnalyticsRecord(
            record,
            record_error))
        {
         return(
            RejectProcessing(
               lifecycle,
               FTS_TRADE_LIFECYCLE_ANALYTICS_INTERNAL_ERROR,
               StringFormat(
                  "Lifecycle Analytics record validation failed: %s",
                  record_error),
               result,
               error_message));
        }

      const int new_size =
         m_record_count+
         1;

      if(ArrayResize(
            m_records,
            new_size) !=
         new_size)
        {
         return(
            RejectProcessing(
               lifecycle,
               FTS_TRADE_LIFECYCLE_ANALYTICS_INTERNAL_ERROR,
               "Unable to expand Lifecycle Analytics record storage.",
               result,
               error_message));
        }

      m_records[m_record_count] =
         record;

      m_record_count =
         new_size;

      m_next_record_id++;

      ApplyRecordToStatistics(
         record);

      string statistics_error =
         "";

      if(!FTSValidateTradeLifecycleAnalyticsStatistics(
            m_statistics,
            statistics_error))
        {
         m_statistics.internal_failures++;

         m_statistics.last_error =
            statistics_error;

         error_message =
            statistics_error;

         return(false);
        }

      result.analytics_result_id =
         m_next_result_id;

      m_next_result_id++;

      result.analytics_record_id =
         record.record_id;

      result.lifecycle_id =
         record.lifecycle_id;

      result.managed_position_id =
         record.managed_position_id;

      result.position_ticket =
         record.position_ticket;

      result.result =
         FTS_TRADE_LIFECYCLE_ANALYTICS_CLOSED_TRADE_PROCESSED;

      result.outcome =
         record.outcome;

      result.close_class =
         record.close_class;

      result.net_profit =
         record.net_profit;

      result.r_multiple =
         record.r_multiple;

      result.maximum_favorable_excursion_r =
         record.maximum_favorable_excursion_r;

      result.maximum_adverse_excursion_r =
         record.maximum_adverse_excursion_r;

      result.duration_seconds =
         record.duration_seconds;

      result.processing_time =
         current_time;

      result.processed =
         true;

      result.duplicate =
         false;

      result.valid =
         true;

      result.message =
         StringFormat(
            "Lifecycle %I64u processed as %s with net result %.2f and R multiple %.4f.",
            record.lifecycle_id,
            FTSTradeLifecycleOutcomeToString(
               record.outcome),
            record.net_profit,
            record.r_multiple);

      string result_error =
         "";

      if(!FTSValidateTradeLifecycleAnalyticsResult(
            result,
            result_error))
        {
         result.valid =
            false;

         result.error_message =
            result_error;

         m_statistics.internal_failures++;

         m_statistics.last_error =
            result_error;

         error_message =
            result_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return one lifecycle observation.                              |
   //+------------------------------------------------------------------+
   bool GetObservation(
      const ulong lifecycle_id,
      SFTSTradeLifecycleObservation &observation,
      string &error_message)
     {
      observation.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Engine is not initialized.";

         return(false);
        }

      const int index =
         FindObservationIndex(
            lifecycle_id);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "No Lifecycle Analytics observation matches lifecycle %I64u.",
               lifecycle_id);

         return(false);
        }

      observation =
         m_observations[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return one processed analytics record.                         |
   //+------------------------------------------------------------------+
   bool GetRecord(
      const ulong lifecycle_id,
      SFTSTradeLifecycleAnalyticsRecord &record,
      string &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Engine is not initialized.";

         return(false);
        }

      const int index =
         FindRecordIndex(
            lifecycle_id);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "No Lifecycle Analytics record matches lifecycle %I64u.",
               lifecycle_id);

         return(false);
        }

      record =
         m_records[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all immutable analytics records.                          |
   //+------------------------------------------------------------------+
   bool CopyRecords(
      SFTSTradeLifecycleAnalyticsRecord &records[],
      int                               &copied_count,
      string                            &error_message)
     {
      ArrayFree(
         records);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Engine is not initialized.";

         return(false);
        }

      if(m_record_count == 0)
         return(true);

      if(ArrayResize(
            records,
            m_record_count) !=
         m_record_count)
        {
         error_message =
            "Unable to allocate Lifecycle Analytics record copy.";

         return(false);
        }

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         records[i] =
            m_records[i];
        }

      copied_count =
         m_record_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return cumulative analytics statistics.                        |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSTradeLifecycleAnalyticsStatistics &statistics,
      string                                &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Engine is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleAnalyticsStatistics(
            statistics,
            validation_error))
        {
         error_message =
            StringFormat(
               "Lifecycle Analytics statistics are inconsistent: %s",
               validation_error);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build public analytics snapshot.                               |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSTradeLifecycleAnalyticsSnapshot &snapshot,
      string                              &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Engine is not initialized.";

         return(false);
        }

      snapshot.observation_count =
         (ulong)m_observation_count;

      snapshot.processed_record_count =
         (ulong)m_record_count;

      snapshot.processed_lifecycles =
         m_statistics.processed_lifecycles;

      snapshot.winning_trades =
         m_statistics.winning_trades;

      snapshot.losing_trades =
         m_statistics.losing_trades;

      snapshot.breakeven_trades =
         m_statistics.breakeven_trades;

      snapshot.win_rate_percent =
         m_statistics.WinRatePercent();

      snapshot.profit_factor =
         m_statistics.ProfitFactor();

      snapshot.expectancy =
         m_statistics.Expectancy();

      snapshot.average_r_multiple =
         m_statistics.AverageRMultiple();

      snapshot.average_mfe_r =
         m_statistics.AverageMFER();

      snapshot.average_mae_r =
         m_statistics.AverageMAER();

      snapshot.net_profit =
         m_statistics.net_profit;

      snapshot.largest_winner =
         m_statistics.largest_winner;

      snapshot.largest_loser =
         m_statistics.largest_loser;

      snapshot.current_win_streak =
         m_statistics.current_win_streak;

      snapshot.current_loss_streak =
         m_statistics.current_loss_streak;

      snapshot.maximum_win_streak =
         m_statistics.maximum_win_streak;

      snapshot.maximum_loss_streak =
         m_statistics.maximum_loss_streak;

      snapshot.average_duration_seconds =
         m_statistics.AverageDurationSeconds();

      snapshot.longest_duration_seconds =
         m_statistics.longest_duration_seconds;

      snapshot.shortest_duration_seconds =
         m_statistics.shortest_duration_seconds;

      snapshot.initialization_time =
         m_statistics.initialization_time;

      snapshot.latest_processing_time =
         m_statistics.latest_processing_time;

      snapshot.initialized =
         true;

      snapshot.operational =
         true;

      snapshot.valid =
         true;

      snapshot.last_error =
         m_statistics.last_error;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleAnalyticsSnapshot(
            snapshot,
            validation_error))
        {
         snapshot.valid =
            false;

         snapshot.operational =
            false;

         snapshot.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return counts.                                                  |
   //+------------------------------------------------------------------+
   int ObservationCount()
     {
      return(m_observation_count);
     }

   int RecordCount()
     {
      return(m_record_count);
     }

   //+------------------------------------------------------------------+
   //| Shut down analytics engine.                                    |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ArrayFree(
         m_observations);

      ArrayFree(
         m_records);

      m_statistics.Reset();

      m_next_result_id =
         1;

      m_next_record_id =
         1;

      m_observation_count =
         0;

      m_record_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };
  
  //+------------------------------------------------------------------+
//| Phase 20 Part 5C - Distribution and Drawdown Analytics           |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Distribution bucket counts.                                      |
//+------------------------------------------------------------------+
#define FTS_TRADE_LIFECYCLE_R_BUCKET_COUNT          10
#define FTS_TRADE_LIFECYCLE_DURATION_BUCKET_COUNT    8
#define FTS_TRADE_LIFECYCLE_PROFIT_BUCKET_COUNT      9

//+------------------------------------------------------------------+
//| R-multiple distribution bucket.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_R_BUCKET
  {
   FTS_TRADE_LIFECYCLE_R_BELOW_MINUS_3 = 0,
   FTS_TRADE_LIFECYCLE_R_MINUS_3_TO_MINUS_2,
   FTS_TRADE_LIFECYCLE_R_MINUS_2_TO_MINUS_1,
   FTS_TRADE_LIFECYCLE_R_MINUS_1_TO_ZERO,
   FTS_TRADE_LIFECYCLE_R_ZERO_TO_HALF,
   FTS_TRADE_LIFECYCLE_R_HALF_TO_ONE,
   FTS_TRADE_LIFECYCLE_R_ONE_TO_TWO,
   FTS_TRADE_LIFECYCLE_R_TWO_TO_THREE,
   FTS_TRADE_LIFECYCLE_R_THREE_TO_FIVE,
   FTS_TRADE_LIFECYCLE_R_ABOVE_FIVE
  };

//+------------------------------------------------------------------+
//| Duration distribution bucket.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_DURATION_BUCKET
  {
   FTS_TRADE_LIFECYCLE_DURATION_UNDER_1_MINUTE = 0,
   FTS_TRADE_LIFECYCLE_DURATION_1_TO_5_MINUTES,
   FTS_TRADE_LIFECYCLE_DURATION_5_TO_15_MINUTES,
   FTS_TRADE_LIFECYCLE_DURATION_15_TO_60_MINUTES,
   FTS_TRADE_LIFECYCLE_DURATION_1_TO_4_HOURS,
   FTS_TRADE_LIFECYCLE_DURATION_4_TO_12_HOURS,
   FTS_TRADE_LIFECYCLE_DURATION_12_TO_24_HOURS,
   FTS_TRADE_LIFECYCLE_DURATION_ABOVE_24_HOURS
  };

//+------------------------------------------------------------------+
//| Net-profit distribution bucket.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_PROFIT_BUCKET
  {
   FTS_TRADE_LIFECYCLE_PROFIT_LARGE_LOSS = 0,
   FTS_TRADE_LIFECYCLE_PROFIT_MEDIUM_LOSS,
   FTS_TRADE_LIFECYCLE_PROFIT_SMALL_LOSS,
   FTS_TRADE_LIFECYCLE_PROFIT_TINY_LOSS,
   FTS_TRADE_LIFECYCLE_PROFIT_BREAKEVEN,
   FTS_TRADE_LIFECYCLE_PROFIT_TINY_WIN,
   FTS_TRADE_LIFECYCLE_PROFIT_SMALL_WIN,
   FTS_TRADE_LIFECYCLE_PROFIT_MEDIUM_WIN,
   FTS_TRADE_LIFECYCLE_PROFIT_LARGE_WIN
  };

//+------------------------------------------------------------------+
//| Distribution Analytics configuration.                            |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleDistributionConfig
  {
   double tiny_profit_threshold;
   double small_profit_threshold;
   double medium_profit_threshold;

   bool calculate_drawdown;
   bool calculate_distribution;
   bool calculate_sequences;

   void SetDefaults()
     {
      tiny_profit_threshold =
         10.0;

      small_profit_threshold =
         50.0;

      medium_profit_threshold =
         200.0;

      calculate_drawdown =
         true;

      calculate_distribution =
         true;

      calculate_sequences =
         true;
     }

   bool Validate(
      string &error_message)
     {
      error_message =
         "";

      if(!MathIsValidNumber(
            tiny_profit_threshold) ||
         !MathIsValidNumber(
            small_profit_threshold) ||
         !MathIsValidNumber(
            medium_profit_threshold))
        {
         error_message =
            "Lifecycle Distribution thresholds are not finite.";

         return(false);
        }

      if(tiny_profit_threshold <= 0.0 ||
         small_profit_threshold <=
            tiny_profit_threshold ||
         medium_profit_threshold <=
            small_profit_threshold)
        {
         error_message =
            "Lifecycle Distribution thresholds must be positive and strictly increasing.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Distribution and drawdown statistics.                            |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleDistributionStatistics
  {
   ulong processed_records;

   ulong r_buckets[
      FTS_TRADE_LIFECYCLE_R_BUCKET_COUNT];

   ulong duration_buckets[
      FTS_TRADE_LIFECYCLE_DURATION_BUCKET_COUNT];

   ulong profit_buckets[
      FTS_TRADE_LIFECYCLE_PROFIT_BUCKET_COUNT];

   ulong close_class_counts[9];

   double cumulative_net_profit;
   double equity_peak;
   double current_drawdown;
   double maximum_drawdown;
   double maximum_drawdown_percent;

   ulong positive_sequences;
   ulong negative_sequences;
   ulong breakeven_sequences;

   ulong current_positive_sequence;
   ulong current_negative_sequence;

   ulong maximum_positive_sequence;
   ulong maximum_negative_sequence;

   double cumulative_positive_sequence_profit;
   double cumulative_negative_sequence_loss;

   datetime initialization_time;
   datetime latest_update_time;
   datetime maximum_drawdown_time;

   string last_error;

   void Reset()
     {
      processed_records =
         0;

      for(int i = 0;
          i < FTS_TRADE_LIFECYCLE_R_BUCKET_COUNT;
          i++)
        {
         r_buckets[i] =
            0;
        }

      for(int i = 0;
          i < FTS_TRADE_LIFECYCLE_DURATION_BUCKET_COUNT;
          i++)
        {
         duration_buckets[i] =
            0;
        }

      for(int i = 0;
          i < FTS_TRADE_LIFECYCLE_PROFIT_BUCKET_COUNT;
          i++)
        {
         profit_buckets[i] =
            0;
        }

      for(int i = 0;
          i < 9;
          i++)
        {
         close_class_counts[i] =
            0;
        }

      cumulative_net_profit =
         0.0;

      equity_peak =
         0.0;

      current_drawdown =
         0.0;

      maximum_drawdown =
         0.0;

      maximum_drawdown_percent =
         0.0;

      positive_sequences =
         0;

      negative_sequences =
         0;

      breakeven_sequences =
         0;

      current_positive_sequence =
         0;

      current_negative_sequence =
         0;

      maximum_positive_sequence =
         0;

      maximum_negative_sequence =
         0;

      cumulative_positive_sequence_profit =
         0.0;

      cumulative_negative_sequence_loss =
         0.0;

      initialization_time =
         0;

      latest_update_time =
         0;

      maximum_drawdown_time =
         0;

      last_error =
         "";
     }

   double AveragePositiveSequenceProfit()
     {
      if(positive_sequences == 0)
         return(0.0);

      return(
         cumulative_positive_sequence_profit/
         (double)positive_sequences);
     }

   double AverageNegativeSequenceLoss()
     {
      if(negative_sequences == 0)
         return(0.0);

      return(
         cumulative_negative_sequence_loss/
         (double)negative_sequences);
     }
  };

//+------------------------------------------------------------------+
//| Public distribution snapshot.                                    |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleDistributionSnapshot
  {
   ulong processed_records;

   ulong r_buckets[
      FTS_TRADE_LIFECYCLE_R_BUCKET_COUNT];

   ulong duration_buckets[
      FTS_TRADE_LIFECYCLE_DURATION_BUCKET_COUNT];

   ulong profit_buckets[
      FTS_TRADE_LIFECYCLE_PROFIT_BUCKET_COUNT];

   ulong close_class_counts[9];

   double cumulative_net_profit;
   double equity_peak;
   double current_drawdown;
   double maximum_drawdown;
   double maximum_drawdown_percent;

   ulong positive_sequences;
   ulong negative_sequences;
   ulong breakeven_sequences;

   ulong current_positive_sequence;
   ulong current_negative_sequence;

   ulong maximum_positive_sequence;
   ulong maximum_negative_sequence;

   datetime initialization_time;
   datetime latest_update_time;
   datetime maximum_drawdown_time;

   bool initialized;
   bool operational;
   bool valid;

   string last_error;

   void Reset()
     {
      processed_records =
         0;

      for(int i = 0;
          i < FTS_TRADE_LIFECYCLE_R_BUCKET_COUNT;
          i++)
        {
         r_buckets[i] =
            0;
        }

      for(int i = 0;
          i < FTS_TRADE_LIFECYCLE_DURATION_BUCKET_COUNT;
          i++)
        {
         duration_buckets[i] =
            0;
        }

      for(int i = 0;
          i < FTS_TRADE_LIFECYCLE_PROFIT_BUCKET_COUNT;
          i++)
        {
         profit_buckets[i] =
            0;
        }

      for(int i = 0;
          i < 9;
          i++)
        {
         close_class_counts[i] =
            0;
        }

      cumulative_net_profit =
         0.0;

      equity_peak =
         0.0;

      current_drawdown =
         0.0;

      maximum_drawdown =
         0.0;

      maximum_drawdown_percent =
         0.0;

      positive_sequences =
         0;

      negative_sequences =
         0;

      breakeven_sequences =
         0;

      current_positive_sequence =
         0;

      current_negative_sequence =
         0;

      maximum_positive_sequence =
         0;

      maximum_negative_sequence =
         0;

      initialization_time =
         0;

      latest_update_time =
         0;

      maximum_drawdown_time =
         0;

      initialized =
         false;

      operational =
         false;

      valid =
         false;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Resolve R bucket.                                                |
//+------------------------------------------------------------------+
ENUM_FTS_TRADE_LIFECYCLE_R_BUCKET
FTSResolveTradeLifecycleRBucket(
   const double r_multiple)
  {
   if(r_multiple < -3.0)
      return(
         FTS_TRADE_LIFECYCLE_R_BELOW_MINUS_3);

   if(r_multiple < -2.0)
      return(
         FTS_TRADE_LIFECYCLE_R_MINUS_3_TO_MINUS_2);

   if(r_multiple < -1.0)
      return(
         FTS_TRADE_LIFECYCLE_R_MINUS_2_TO_MINUS_1);

   if(r_multiple < 0.0)
      return(
         FTS_TRADE_LIFECYCLE_R_MINUS_1_TO_ZERO);

   if(r_multiple < 0.5)
      return(
         FTS_TRADE_LIFECYCLE_R_ZERO_TO_HALF);

   if(r_multiple < 1.0)
      return(
         FTS_TRADE_LIFECYCLE_R_HALF_TO_ONE);

   if(r_multiple < 2.0)
      return(
         FTS_TRADE_LIFECYCLE_R_ONE_TO_TWO);

   if(r_multiple < 3.0)
      return(
         FTS_TRADE_LIFECYCLE_R_TWO_TO_THREE);

   if(r_multiple < 5.0)
      return(
         FTS_TRADE_LIFECYCLE_R_THREE_TO_FIVE);

   return(
      FTS_TRADE_LIFECYCLE_R_ABOVE_FIVE);
  }

//+------------------------------------------------------------------+
//| Resolve duration bucket.                                         |
//+------------------------------------------------------------------+
ENUM_FTS_TRADE_LIFECYCLE_DURATION_BUCKET
FTSResolveTradeLifecycleDurationBucket(
   const long duration_seconds)
  {
   if(duration_seconds < 60)
      return(
         FTS_TRADE_LIFECYCLE_DURATION_UNDER_1_MINUTE);

   if(duration_seconds < 300)
      return(
         FTS_TRADE_LIFECYCLE_DURATION_1_TO_5_MINUTES);

   if(duration_seconds < 900)
      return(
         FTS_TRADE_LIFECYCLE_DURATION_5_TO_15_MINUTES);

   if(duration_seconds < 3600)
      return(
         FTS_TRADE_LIFECYCLE_DURATION_15_TO_60_MINUTES);

   if(duration_seconds < 14400)
      return(
         FTS_TRADE_LIFECYCLE_DURATION_1_TO_4_HOURS);

   if(duration_seconds < 43200)
      return(
         FTS_TRADE_LIFECYCLE_DURATION_4_TO_12_HOURS);

   if(duration_seconds < 86400)
      return(
         FTS_TRADE_LIFECYCLE_DURATION_12_TO_24_HOURS);

   return(
      FTS_TRADE_LIFECYCLE_DURATION_ABOVE_24_HOURS);
  }

//+------------------------------------------------------------------+
//| Resolve profit bucket.                                           |
//+------------------------------------------------------------------+
ENUM_FTS_TRADE_LIFECYCLE_PROFIT_BUCKET
FTSResolveTradeLifecycleProfitBucket(
   const double net_profit,
   SFTSTradeLifecycleDistributionConfig &configuration)
  {
   const double absolute_profit =
      MathAbs(
         net_profit);

   if(absolute_profit <=
      FTS_TRADE_LIFECYCLE_BREAKEVEN_EPSILON)
     {
      return(
         FTS_TRADE_LIFECYCLE_PROFIT_BREAKEVEN);
     }

   if(net_profit < 0.0)
     {
      if(absolute_profit >
         configuration.medium_profit_threshold)
        {
         return(
            FTS_TRADE_LIFECYCLE_PROFIT_LARGE_LOSS);
        }

      if(absolute_profit >
         configuration.small_profit_threshold)
        {
         return(
            FTS_TRADE_LIFECYCLE_PROFIT_MEDIUM_LOSS);
        }

      if(absolute_profit >
         configuration.tiny_profit_threshold)
        {
         return(
            FTS_TRADE_LIFECYCLE_PROFIT_SMALL_LOSS);
        }

      return(
         FTS_TRADE_LIFECYCLE_PROFIT_TINY_LOSS);
     }

   if(absolute_profit >
      configuration.medium_profit_threshold)
     {
      return(
         FTS_TRADE_LIFECYCLE_PROFIT_LARGE_WIN);
     }

   if(absolute_profit >
      configuration.small_profit_threshold)
     {
      return(
         FTS_TRADE_LIFECYCLE_PROFIT_MEDIUM_WIN);
     }

   if(absolute_profit >
      configuration.tiny_profit_threshold)
     {
      return(
         FTS_TRADE_LIFECYCLE_PROFIT_SMALL_WIN);
     }

   return(
      FTS_TRADE_LIFECYCLE_PROFIT_TINY_WIN);
  }

//+------------------------------------------------------------------+
//| Validate distribution statistics.                               |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleDistributionStatistics(
   SFTSTradeLifecycleDistributionStatistics &statistics,
   string                                   &error_message)
  {
   error_message =
      "";

   ulong r_total =
      0;

   for(int i = 0;
       i < FTS_TRADE_LIFECYCLE_R_BUCKET_COUNT;
       i++)
     {
      r_total +=
         statistics.r_buckets[i];
     }

   ulong duration_total =
      0;

   for(int i = 0;
       i < FTS_TRADE_LIFECYCLE_DURATION_BUCKET_COUNT;
       i++)
     {
      duration_total +=
         statistics.duration_buckets[i];
     }

   ulong profit_total =
      0;

   for(int i = 0;
       i < FTS_TRADE_LIFECYCLE_PROFIT_BUCKET_COUNT;
       i++)
     {
      profit_total +=
         statistics.profit_buckets[i];
     }

   ulong close_total =
      0;

   for(int i = 0;
       i < 9;
       i++)
     {
      close_total +=
         statistics.close_class_counts[i];
     }

   if(r_total !=
         statistics.processed_records ||
      duration_total !=
         statistics.processed_records ||
      profit_total !=
         statistics.processed_records ||
      close_total !=
         statistics.processed_records)
     {
      error_message =
         "Lifecycle Distribution bucket totals do not match processed records.";

      return(false);
     }

   if(!MathIsValidNumber(
         statistics.cumulative_net_profit) ||
      !MathIsValidNumber(
         statistics.equity_peak) ||
      !MathIsValidNumber(
         statistics.current_drawdown) ||
      !MathIsValidNumber(
         statistics.maximum_drawdown) ||
      !MathIsValidNumber(
         statistics.maximum_drawdown_percent))
     {
      error_message =
         "Lifecycle Distribution drawdown values are not finite.";

      return(false);
     }

   if(statistics.current_drawdown < 0.0 ||
      statistics.maximum_drawdown < 0.0 ||
      statistics.maximum_drawdown_percent < 0.0)
     {
      error_message =
         "Lifecycle Distribution drawdown values cannot be negative.";

      return(false);
     }

   if(statistics.current_drawdown >
      statistics.maximum_drawdown+
      FTS_TRADE_LIFECYCLE_BREAKEVEN_EPSILON)
     {
      error_message =
         "Current drawdown exceeds maximum drawdown.";

      return(false);
     }

   if(statistics.current_positive_sequence >
         statistics.maximum_positive_sequence ||
      statistics.current_negative_sequence >
         statistics.maximum_negative_sequence)
     {
      error_message =
         "Lifecycle Distribution sequence values are inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate public distribution snapshot.                           |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleDistributionSnapshot(
   SFTSTradeLifecycleDistributionSnapshot &snapshot,
   string                                 &error_message)
  {
   error_message =
      "";

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.valid))
     {
      error_message =
         "Operational Lifecycle Distribution snapshot is inconsistent.";

      return(false);
     }

   if(snapshot.current_drawdown >
      snapshot.maximum_drawdown+
      FTS_TRADE_LIFECYCLE_BREAKEVEN_EPSILON)
     {
      error_message =
         "Lifecycle Distribution snapshot drawdown is inconsistent.";

      return(false);
     }

   if(snapshot.current_positive_sequence >
         snapshot.maximum_positive_sequence ||
      snapshot.current_negative_sequence >
         snapshot.maximum_negative_sequence)
     {
      error_message =
         "Lifecycle Distribution snapshot sequence values are inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Distribution Analytics Engine.                                   |
//+------------------------------------------------------------------+
class CFTSTradeLifecycleDistributionEngine
  {
private:
   SFTSTradeLifecycleDistributionConfig     m_config;
   SFTSTradeLifecycleDistributionStatistics m_statistics;

   ulong m_processed_lifecycle_ids[];

   int   m_processed_id_count;
   bool  m_initialized;

   //+------------------------------------------------------------------+
   //| Return whether lifecycle is already processed.                  |
   //+------------------------------------------------------------------+
   bool ContainsLifecycleId(
      const ulong lifecycle_id)
     {
      if(lifecycle_id == 0)
         return(false);

      for(int i = 0;
          i < m_processed_id_count;
          i++)
        {
         if(m_processed_lifecycle_ids[i] ==
            lifecycle_id)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Store one processed lifecycle ID.                              |
   //+------------------------------------------------------------------+
   bool StoreLifecycleId(
      const ulong lifecycle_id,
      string &error_message)
     {
      error_message =
         "";

      if(ContainsLifecycleId(
            lifecycle_id))
        {
         error_message =
            "Lifecycle Distribution already processed this lifecycle.";

         return(false);
        }

      const int new_size =
         m_processed_id_count+
         1;

      if(ArrayResize(
            m_processed_lifecycle_ids,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Lifecycle Distribution processed-ID storage.";

         return(false);
        }

      m_processed_lifecycle_ids[
         m_processed_id_count] =
         lifecycle_id;

      m_processed_id_count =
         new_size;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update sequence analytics.                                     |
   //+------------------------------------------------------------------+
   void UpdateSequences(
      SFTSTradeLifecycleAnalyticsRecord &record)
     {
      if(!m_config.calculate_sequences)
         return;

      if(record.outcome ==
         FTS_TRADE_LIFECYCLE_OUTCOME_WIN)
        {
         if(m_statistics.current_positive_sequence == 0)
            m_statistics.positive_sequences++;

         m_statistics.current_positive_sequence++;

         m_statistics.current_negative_sequence =
            0;

         m_statistics.cumulative_positive_sequence_profit +=
            record.net_profit;

         if(m_statistics.current_positive_sequence >
            m_statistics.maximum_positive_sequence)
           {
            m_statistics.maximum_positive_sequence =
               m_statistics.current_positive_sequence;
           }

         return;
        }

      if(record.outcome ==
         FTS_TRADE_LIFECYCLE_OUTCOME_LOSS)
        {
         if(m_statistics.current_negative_sequence == 0)
            m_statistics.negative_sequences++;

         m_statistics.current_negative_sequence++;

         m_statistics.current_positive_sequence =
            0;

         m_statistics.cumulative_negative_sequence_loss +=
            record.net_profit;

         if(m_statistics.current_negative_sequence >
            m_statistics.maximum_negative_sequence)
           {
            m_statistics.maximum_negative_sequence =
               m_statistics.current_negative_sequence;
           }

         return;
        }

      m_statistics.breakeven_sequences++;

      m_statistics.current_positive_sequence =
         0;

      m_statistics.current_negative_sequence =
         0;
     }

   //+------------------------------------------------------------------+
   //| Update realized equity and drawdown.                           |
   //+------------------------------------------------------------------+
   void UpdateDrawdown(
      SFTSTradeLifecycleAnalyticsRecord &record)
     {
      m_statistics.cumulative_net_profit +=
         record.net_profit;

      if(!m_config.calculate_drawdown)
         return;

      if(m_statistics.cumulative_net_profit >
         m_statistics.equity_peak)
        {
         m_statistics.equity_peak =
            m_statistics.cumulative_net_profit;
        }

      m_statistics.current_drawdown =
         m_statistics.equity_peak-
         m_statistics.cumulative_net_profit;

      if(m_statistics.current_drawdown >
         m_statistics.maximum_drawdown)
        {
         m_statistics.maximum_drawdown =
            m_statistics.current_drawdown;

         m_statistics.maximum_drawdown_time =
            record.processing_time;

         if(m_statistics.equity_peak >
            FTS_TRADE_LIFECYCLE_BREAKEVEN_EPSILON)
           {
            m_statistics.maximum_drawdown_percent =
               m_statistics.maximum_drawdown/
               m_statistics.equity_peak*
               100.0;
           }
         else
           {
            m_statistics.maximum_drawdown_percent =
               0.0;
           }
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeLifecycleDistributionEngine()
     {
      m_config.SetDefaults();

      m_statistics.Reset();

      ArrayFree(
         m_processed_lifecycle_ids);

      m_processed_id_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize distribution engine.                               |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSTradeLifecycleDistributionConfig &configuration,
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Lifecycle Distribution Engine is already initialized.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            StringFormat(
               "Trade Lifecycle Distribution configuration is invalid: %s",
               configuration_error);

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Lifecycle Distribution initialization time.";

         return(false);
        }

      m_config =
         configuration;

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      ArrayFree(
         m_processed_lifecycle_ids);

      m_processed_id_count =
         0;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Process one immutable analytics record.                        |
   //+------------------------------------------------------------------+
   bool ProcessRecord(
      SFTSTradeLifecycleAnalyticsRecord &record,
      string                            &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Distribution Engine is not initialized.";

         return(false);
        }

      string record_error =
         "";

      if(!FTSValidateTradeLifecycleAnalyticsRecord(
            record,
            record_error))
        {
         error_message =
            StringFormat(
               "Invalid Lifecycle Analytics record for distribution processing: %s",
               record_error);

         return(false);
        }

      if(ContainsLifecycleId(
            record.lifecycle_id))
        {
         error_message =
            "Lifecycle Distribution duplicate processing blocked.";

         return(false);
        }

      SFTSTradeLifecycleDistributionStatistics candidate =
         m_statistics;

      if(m_config.calculate_distribution)
        {
         const int r_bucket =
            (int)FTSResolveTradeLifecycleRBucket(
               record.r_multiple);

         const int duration_bucket =
            (int)FTSResolveTradeLifecycleDurationBucket(
               record.duration_seconds);

         const int profit_bucket =
            (int)FTSResolveTradeLifecycleProfitBucket(
               record.net_profit,
               m_config);

         candidate.r_buckets[
            r_bucket]++;

         candidate.duration_buckets[
            duration_bucket]++;

         candidate.profit_buckets[
            profit_bucket]++;

         int close_index =
            (int)record.close_class;

         if(close_index < 0 ||
            close_index > 8)
           {
            close_index =
               8;
           }

         candidate.close_class_counts[
            close_index]++;
        }

      m_statistics =
         candidate;

      UpdateSequences(
         record);

      UpdateDrawdown(
         record);

      m_statistics.processed_records++;

      m_statistics.latest_update_time =
         record.processing_time;

      m_statistics.last_error =
         "";

      string statistics_error =
         "";

      if(!FTSValidateTradeLifecycleDistributionStatistics(
            m_statistics,
            statistics_error))
        {
         error_message =
            statistics_error;

         m_statistics.last_error =
            statistics_error;

         return(false);
        }

      string storage_error =
         "";

      if(!StoreLifecycleId(
            record.lifecycle_id,
            storage_error))
        {
         error_message =
            storage_error;

         m_statistics.last_error =
            storage_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return distribution statistics.                               |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSTradeLifecycleDistributionStatistics &statistics,
      string                                   &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Distribution Engine is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleDistributionStatistics(
            statistics,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build distribution snapshot.                                  |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSTradeLifecycleDistributionSnapshot &snapshot,
      string                                 &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Distribution Engine is not initialized.";

         return(false);
        }

      snapshot.processed_records =
         m_statistics.processed_records;

      for(int i = 0;
          i < FTS_TRADE_LIFECYCLE_R_BUCKET_COUNT;
          i++)
        {
         snapshot.r_buckets[i] =
            m_statistics.r_buckets[i];
        }

      for(int i = 0;
          i < FTS_TRADE_LIFECYCLE_DURATION_BUCKET_COUNT;
          i++)
        {
         snapshot.duration_buckets[i] =
            m_statistics.duration_buckets[i];
        }

      for(int i = 0;
          i < FTS_TRADE_LIFECYCLE_PROFIT_BUCKET_COUNT;
          i++)
        {
         snapshot.profit_buckets[i] =
            m_statistics.profit_buckets[i];
        }

      for(int i = 0;
          i < 9;
          i++)
        {
         snapshot.close_class_counts[i] =
            m_statistics.close_class_counts[i];
        }

      snapshot.cumulative_net_profit =
         m_statistics.cumulative_net_profit;

      snapshot.equity_peak =
         m_statistics.equity_peak;

      snapshot.current_drawdown =
         m_statistics.current_drawdown;

      snapshot.maximum_drawdown =
         m_statistics.maximum_drawdown;

      snapshot.maximum_drawdown_percent =
         m_statistics.maximum_drawdown_percent;

      snapshot.positive_sequences =
         m_statistics.positive_sequences;

      snapshot.negative_sequences =
         m_statistics.negative_sequences;

      snapshot.breakeven_sequences =
         m_statistics.breakeven_sequences;

      snapshot.current_positive_sequence =
         m_statistics.current_positive_sequence;

      snapshot.current_negative_sequence =
         m_statistics.current_negative_sequence;

      snapshot.maximum_positive_sequence =
         m_statistics.maximum_positive_sequence;

      snapshot.maximum_negative_sequence =
         m_statistics.maximum_negative_sequence;

      snapshot.initialization_time =
         m_statistics.initialization_time;

      snapshot.latest_update_time =
         m_statistics.latest_update_time;

      snapshot.maximum_drawdown_time =
         m_statistics.maximum_drawdown_time;

      snapshot.initialized =
         true;

      snapshot.operational =
         true;

      snapshot.valid =
         true;

      snapshot.last_error =
         m_statistics.last_error;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleDistributionSnapshot(
            snapshot,
            validation_error))
        {
         snapshot.valid =
            false;

         snapshot.operational =
            false;

         snapshot.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return processed-record count.                                |
   //+------------------------------------------------------------------+
   int ProcessedRecordCount()
     {
      return(m_processed_id_count);
     }

   //+------------------------------------------------------------------+
   //| Shut down distribution engine.                                |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_config.SetDefaults();

      m_statistics.Reset();

      ArrayFree(
         m_processed_lifecycle_ids);

      m_processed_id_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                  |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };
  
  //+------------------------------------------------------------------+
//| Phase 20 Part 5D - Integrated Lifecycle Analytics Coordinator    |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Combined coordinator processing result.                          |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleIntegratedResult
  {
   SFTSTradeLifecycleTransactionResult transaction_result;
   SFTSTradeLifecycleAnalyticsResult   analytics_result;

   bool transaction_processed;
   bool lifecycle_closed;
   bool analytics_processed;
   bool distribution_processed;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      transaction_result.Reset();
      analytics_result.Reset();

      transaction_processed =
         false;

      lifecycle_closed =
         false;

      analytics_processed =
         false;

      distribution_processed =
         false;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Combined public analytics snapshot.                              |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleCombinedAnalyticsSnapshot
  {
   SFTSTradeLifecycleAnalyticsSnapshot    analytics;
   SFTSTradeLifecycleDistributionSnapshot distribution;

   ulong lifecycle_count;
   ulong active_lifecycle_count;
   ulong closed_lifecycle_count;
   ulong archived_lifecycle_count;

   ulong transaction_record_count;
   ulong analytics_record_count;
   ulong observation_count;

   datetime initialization_time;
   datetime latest_activity_time;

   bool initialized;
   bool operational;
   bool synchronized;
   bool valid;

   string last_error;

   void Reset()
     {
      analytics.Reset();
      distribution.Reset();

      lifecycle_count =
         0;

      active_lifecycle_count =
         0;

      closed_lifecycle_count =
         0;

      archived_lifecycle_count =
         0;

      transaction_record_count =
         0;

      analytics_record_count =
         0;

      observation_count =
         0;

      initialization_time =
         0;

      latest_activity_time =
         0;

      initialized =
         false;

      operational =
         false;

      synchronized =
         false;

      valid =
         false;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate combined analytics snapshot.                            |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleCombinedAnalyticsSnapshot(
   SFTSTradeLifecycleCombinedAnalyticsSnapshot &snapshot,
   string                                      &error_message)
  {
   error_message =
      "";

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.valid))
     {
      error_message =
         "Operational combined Lifecycle Analytics snapshot is inconsistent.";

      return(false);
     }

   if(snapshot.active_lifecycle_count >
      snapshot.lifecycle_count)
     {
      error_message =
         "Combined Lifecycle Analytics active count exceeds total lifecycle count.";

      return(false);
     }

   if(snapshot.closed_lifecycle_count >
      snapshot.lifecycle_count)
     {
      error_message =
         "Combined Lifecycle Analytics closed count exceeds total lifecycle count.";

      return(false);
     }

   if(snapshot.archived_lifecycle_count >
      snapshot.closed_lifecycle_count)
     {
      error_message =
         "Combined Lifecycle Analytics archived count exceeds closed count.";

      return(false);
     }

   if(snapshot.analytics_record_count !=
      snapshot.analytics.processed_record_count)
     {
      error_message =
         "Combined Lifecycle Analytics record counts are inconsistent.";

      return(false);
     }

   if(snapshot.analytics_record_count !=
      snapshot.distribution.processed_records)
     {
      error_message =
         "Combined analytics and distribution record counts are not synchronized.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Integrated Lifecycle Analytics Coordinator.                      |
//+------------------------------------------------------------------+
class CFTSTradeLifecycleAnalyticsCoordinator
  {
private:
   CFTSTradeLifecycleTransactionSynchronizer m_transaction;
   CFTSTradeLifecycleAnalyticsEngine         m_analytics;
   CFTSTradeLifecycleDistributionEngine      m_distribution;

   SFTSTradeLifecycleConfig                  m_lifecycle_config;
   SFTSTradeLifecycleDistributionConfig      m_distribution_config;

   string                                    m_symbol;
   ENUM_TIMEFRAMES                           m_timeframe;

   datetime                                  m_initialization_time;
   datetime                                  m_latest_activity_time;

   bool                                      m_initialized;

   //+------------------------------------------------------------------+
   //| Process analytics and distribution for closed lifecycle.        |
   //+------------------------------------------------------------------+
   bool ProcessClosedLifecycleInternal(
      SFTSTradeLifecycle                &lifecycle,
      SFTSTradeLifecycleAnalyticsResult &analytics_result,
      bool                              &distribution_processed,
      string                            &error_message)
     {
      analytics_result.Reset();

      distribution_processed =
         false;

      error_message =
         "";

      if(!m_analytics.ProcessClosedLifecycle(
            lifecycle,
            analytics_result,
            error_message))
        {
         return(false);
        }

      SFTSTradeLifecycleAnalyticsRecord record;
      record.Reset();

      string record_error =
         "";

      if(!m_analytics.GetRecord(
            lifecycle.lifecycle_id,
            record,
            record_error))
        {
         error_message =
            StringFormat(
               "Unable to load processed Lifecycle Analytics record: %s",
               record_error);

         return(false);
        }

      string distribution_error =
         "";

      if(!m_distribution.ProcessRecord(
            record,
            distribution_error))
        {
         error_message =
            StringFormat(
               "Unable to process Lifecycle Distribution record: %s",
               distribution_error);

         return(false);
        }

      distribution_processed =
         true;

      m_latest_activity_time =
         analytics_result.processing_time;

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeLifecycleAnalyticsCoordinator()
     {
      m_lifecycle_config.SetDefaults();

      m_distribution_config.SetDefaults();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_initialization_time =
         0;

      m_latest_activity_time =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize coordinator.                                        |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                             symbol,
      const ENUM_TIMEFRAMES                    timeframe,
      SFTSTradeLifecycleConfig                &lifecycle_configuration,
      SFTSTradeLifecycleDistributionConfig    &distribution_configuration,
      string                                  &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Coordinator is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Trade Lifecycle Analytics Coordinator symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Trade Lifecycle Analytics Coordinator timeframe is invalid.";

         return(false);
        }

      string lifecycle_error =
         "";

      if(!lifecycle_configuration.Validate(
            lifecycle_error))
        {
         error_message =
            StringFormat(
               "Lifecycle configuration is invalid: %s",
               lifecycle_error);

         return(false);
        }

      string distribution_error =
         "";

      if(!distribution_configuration.Validate(
            distribution_error))
        {
         error_message =
            StringFormat(
               "Distribution configuration is invalid: %s",
               distribution_error);

         return(false);
        }

      if(!m_transaction.Initialize(
            symbol,
            resolved_timeframe,
            lifecycle_configuration,
            error_message))
        {
         return(false);
        }

      if(!m_analytics.Initialize(
            error_message))
        {
         m_transaction.Shutdown();

         return(false);
        }

      if(!m_distribution.Initialize(
            distribution_configuration,
            error_message))
        {
         m_analytics.Shutdown();
         m_transaction.Shutdown();

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         m_distribution.Shutdown();
         m_analytics.Shutdown();
         m_transaction.Shutdown();

         error_message =
            "Unable to resolve Lifecycle Analytics Coordinator initialization time.";

         return(false);
        }

      m_lifecycle_config =
         lifecycle_configuration;

      m_distribution_config =
         distribution_configuration;

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_initialization_time =
         current_time;

      m_latest_activity_time =
         current_time;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize with default distribution configuration.            |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                      symbol,
      const ENUM_TIMEFRAMES             timeframe,
      SFTSTradeLifecycleConfig         &lifecycle_configuration,
      string                           &error_message)
     {
      SFTSTradeLifecycleDistributionConfig distribution_configuration;
      distribution_configuration.SetDefaults();

      return(
         Initialize(
            symbol,
            timeframe,
            lifecycle_configuration,
            distribution_configuration,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Register managed position.                                     |
   //+------------------------------------------------------------------+
   bool RegisterManagedPosition(
      SFTSManagedPosition                   &managed_position,
      SFTSTradeLifecycle                   &lifecycle,
      SFTSTradeLifecycleRegistrationResult &registration_result,
      string                               &error_message)
     {
      if(!m_initialized)
        {
         lifecycle.Reset();
         registration_result.Reset();

         error_message =
            "Trade Lifecycle Analytics Coordinator is not initialized.";

         return(false);
        }

      const bool registered =
         m_transaction.RegisterManagedPosition(
            managed_position,
            lifecycle,
            registration_result,
            error_message);

      if(registered)
        {
         m_latest_activity_time =
            registration_result.registration_time;
        }

      return(registered);
     }

   //+------------------------------------------------------------------+
   //| Observe lifecycle MFE and MAE.                                 |
   //+------------------------------------------------------------------+
   bool ObserveLifecycle(
      const ulong lifecycle_id,
      const double maximum_favorable_excursion_price,
      const double maximum_adverse_excursion_price,
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Coordinator is not initialized.";

         return(false);
        }

      SFTSTradeLifecycle lifecycle;
      lifecycle.Reset();

      if(!m_transaction.GetByLifecycleId(
            lifecycle_id,
            lifecycle,
            error_message))
        {
         return(false);
        }

      const bool observed =
         m_analytics.ObserveLifecycle(
            lifecycle,
            maximum_favorable_excursion_price,
            maximum_adverse_excursion_price,
            error_message);

      if(observed)
        {
         m_latest_activity_time =
            FTSTradeLifecycleSafeCurrentTime();
        }

      return(observed);
     }

   //+------------------------------------------------------------------+
   //| Process one broker transaction and analytics chain.            |
   //+------------------------------------------------------------------+
   bool ProcessTradeTransaction(
      const MqlTradeTransaction        &transaction,
      const MqlTradeRequest            &request,
      const MqlTradeResult             &broker_result,
      SFTSTradeLifecycleIntegratedResult &integrated_result,
      string                           &error_message)
     {
      integrated_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Coordinator is not initialized.";

         return(false);
        }

      SFTSTradeLifecycleTransactionResult transaction_result;
      transaction_result.Reset();

      string transaction_error =
         "";

      const bool transaction_success =
         m_transaction.ProcessTradeTransaction(
            transaction,
            request,
            broker_result,
            transaction_result,
            transaction_error);

      integrated_result.transaction_result =
         transaction_result;

      integrated_result.transaction_processed =
         transaction_result.processed;

      integrated_result.lifecycle_closed =
         transaction_result.final_close &&
         transaction_result.lifecycle_updated;

      if(!transaction_success)
        {
         integrated_result.valid =
            true;

         integrated_result.message =
            transaction_result.message;

         integrated_result.error_message =
            transaction_error;

         error_message =
            transaction_error;

         return(false);
        }

      m_latest_activity_time =
         transaction_result.synchronization_time;

      if(!integrated_result.lifecycle_closed)
        {
         integrated_result.analytics_processed =
            false;

         integrated_result.distribution_processed =
            false;

         integrated_result.valid =
            true;

         integrated_result.message =
            transaction_result.message;

         return(true);
        }

      SFTSTradeLifecycle closed_lifecycle;
      closed_lifecycle.Reset();

      string lifecycle_error =
         "";

      if(!m_transaction.GetByLifecycleId(
            transaction_result.lifecycle_id,
            closed_lifecycle,
            lifecycle_error))
        {
         integrated_result.error_message =
            StringFormat(
               "Final-close transaction succeeded but closed lifecycle could not be loaded: %s",
               lifecycle_error);

         integrated_result.valid =
            true;

         error_message =
            integrated_result.error_message;

         return(false);
        }

      SFTSTradeLifecycleAnalyticsResult analytics_result;
      analytics_result.Reset();

      bool distribution_processed =
         false;

      string analytics_error =
         "";

      if(!ProcessClosedLifecycleInternal(
            closed_lifecycle,
            analytics_result,
            distribution_processed,
            analytics_error))
        {
         integrated_result.analytics_result =
            analytics_result;

         integrated_result.analytics_processed =
            false;

         integrated_result.distribution_processed =
            false;

         integrated_result.error_message =
            analytics_error;

         integrated_result.message =
            "Lifecycle closed, but analytics processing failed.";

         integrated_result.valid =
            true;

         error_message =
            analytics_error;

         return(false);
        }

      integrated_result.analytics_result =
         analytics_result;

      integrated_result.analytics_processed =
         analytics_result.processed;

      integrated_result.distribution_processed =
         distribution_processed;

      integrated_result.valid =
         true;

      integrated_result.message =
         StringFormat(
            "Lifecycle transaction and analytics completed. Transaction=%s Analytics=%s.",
            FTSTradeLifecycleTransactionResultToString(
               transaction_result.result),
            FTSTradeLifecycleAnalyticsResultToString(
               analytics_result.result));

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Process a closed lifecycle explicitly.                         |
   //+------------------------------------------------------------------+
   bool ProcessClosedLifecycle(
      const ulong lifecycle_id,
      SFTSTradeLifecycleAnalyticsResult &analytics_result,
      string &error_message)
     {
      analytics_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Coordinator is not initialized.";

         return(false);
        }

      SFTSTradeLifecycle lifecycle;
      lifecycle.Reset();

      if(!m_transaction.GetByLifecycleId(
            lifecycle_id,
            lifecycle,
            error_message))
        {
         return(false);
        }

      bool distribution_processed =
         false;

      return(
         ProcessClosedLifecycleInternal(
            lifecycle,
            analytics_result,
            distribution_processed,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query lifecycle by ID.                                        |
   //+------------------------------------------------------------------+
   bool GetLifecycle(
      const ulong lifecycle_id,
      SFTSTradeLifecycle &lifecycle,
      string &error_message)
     {
      return(
         m_transaction.GetByLifecycleId(
            lifecycle_id,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query lifecycle by managed-position ID.                        |
   //+------------------------------------------------------------------+
   bool GetLifecycleByManagedPositionId(
      const ulong managed_position_id,
      SFTSTradeLifecycle &lifecycle,
      string &error_message)
     {
      return(
         m_transaction.GetByManagedPositionId(
            managed_position_id,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query lifecycle by position ticket.                            |
   //+------------------------------------------------------------------+
   bool GetLifecycleByPositionTicket(
      const ulong position_ticket,
      SFTSTradeLifecycle &lifecycle,
      string &error_message)
     {
      return(
         m_transaction.GetByPositionTicket(
            position_ticket,
            lifecycle,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return analytics statistics.                                   |
   //+------------------------------------------------------------------+
   bool GetAnalyticsStatistics(
      SFTSTradeLifecycleAnalyticsStatistics &statistics,
      string &error_message)
     {
      return(
         m_analytics.GetStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return distribution statistics.                               |
   //+------------------------------------------------------------------+
   bool GetDistributionStatistics(
      SFTSTradeLifecycleDistributionStatistics &statistics,
      string &error_message)
     {
      return(
         m_distribution.GetStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return transaction statistics.                                |
   //+------------------------------------------------------------------+
   bool GetTransactionStatistics(
      SFTSTradeLifecycleTransactionStatistics &statistics,
      string &error_message)
     {
      return(
         m_transaction.GetSynchronizationStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return transition statistics.                                 |
   //+------------------------------------------------------------------+
   bool GetTransitionStatistics(
      SFTSTradeLifecycleTransitionStatistics &statistics,
      string &error_message)
     {
      return(
         m_transaction.GetTransitionStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return registration statistics.                               |
   //+------------------------------------------------------------------+
   bool GetRegistrationStatistics(
      SFTSTradeLifecycleRegistrationStatistics &statistics,
      string &error_message)
     {
      return(
         m_transaction.GetRegistrationStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy immutable analytics records.                              |
   //+------------------------------------------------------------------+
   bool CopyAnalyticsRecords(
      SFTSTradeLifecycleAnalyticsRecord &records[],
      int &copied_count,
      string &error_message)
     {
      return(
         m_analytics.CopyRecords(
            records,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy immutable transaction history.                            |
   //+------------------------------------------------------------------+
   bool CopyTransactionHistory(
      SFTSTradeLifecycleTransactionRecord &records[],
      int &copied_count,
      string &error_message)
     {
      return(
         m_transaction.CopyTransactionHistory(
            records,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return one analytics observation.                              |
   //+------------------------------------------------------------------+
   bool GetObservation(
      const ulong lifecycle_id,
      SFTSTradeLifecycleObservation &observation,
      string &error_message)
     {
      return(
         m_analytics.GetObservation(
            lifecycle_id,
            observation,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return one immutable analytics record.                         |
   //+------------------------------------------------------------------+
   bool GetAnalyticsRecord(
      const ulong lifecycle_id,
      SFTSTradeLifecycleAnalyticsRecord &record,
      string &error_message)
     {
      return(
         m_analytics.GetRecord(
            lifecycle_id,
            record,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build combined public snapshot.                                |
   //+------------------------------------------------------------------+
   bool GetCombinedSnapshot(
      SFTSTradeLifecycleCombinedAnalyticsSnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Analytics Coordinator is not initialized.";

         return(false);
        }

      string analytics_error =
         "";

      if(!m_analytics.GetSnapshot(
            snapshot.analytics,
            analytics_error))
        {
         error_message =
            analytics_error;

         return(false);
        }

      string distribution_error =
         "";

      if(!m_distribution.GetSnapshot(
            snapshot.distribution,
            distribution_error))
        {
         error_message =
            distribution_error;

         return(false);
        }

      snapshot.lifecycle_count =
         (ulong)m_transaction.LifecycleCount();

      snapshot.active_lifecycle_count =
         (ulong)m_transaction.ActiveCount();

      snapshot.closed_lifecycle_count =
         (ulong)m_transaction.ClosedCount();

      snapshot.archived_lifecycle_count =
         (ulong)m_transaction.ArchivedCount();

      snapshot.transaction_record_count =
         (ulong)m_transaction.TransactionRecordCount();

      snapshot.analytics_record_count =
         (ulong)m_analytics.RecordCount();

      snapshot.observation_count =
         (ulong)m_analytics.ObservationCount();

      snapshot.initialization_time =
         m_initialization_time;

      snapshot.latest_activity_time =
         m_latest_activity_time;

      snapshot.initialized =
         true;

      snapshot.synchronized =
         snapshot.analytics_record_count ==
         snapshot.distribution.processed_records;

      snapshot.operational =
         snapshot.analytics.operational &&
         snapshot.distribution.operational &&
         snapshot.synchronized;

      snapshot.valid =
         true;

      snapshot.last_error =
         "";

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleCombinedAnalyticsSnapshot(
            snapshot,
            validation_error))
        {
         snapshot.operational =
            false;

         snapshot.valid =
            false;

         snapshot.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return lifecycle counts.                                       |
   //+------------------------------------------------------------------+
   int LifecycleCount()
     {
      return(
         m_transaction.LifecycleCount());
     }

   int ActiveCount()
     {
      return(
         m_transaction.ActiveCount());
     }

   int ClosedCount()
     {
      return(
         m_transaction.ClosedCount());
     }

   int ArchivedCount()
     {
      return(
         m_transaction.ArchivedCount());
     }

   int AnalyticsRecordCount()
     {
      return(
         m_analytics.RecordCount());
     }

   int TransactionRecordCount()
     {
      return(
         m_transaction.TransactionRecordCount());
     }

   //+------------------------------------------------------------------+
   //| Shut down coordinator.                                         |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_distribution.Shutdown();
      m_analytics.Shutdown();
      m_transaction.Shutdown();

      m_lifecycle_config.SetDefaults();

      m_distribution_config.SetDefaults();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_initialization_time =
         0;

      m_latest_activity_time =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                   |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };
  
  //+------------------------------------------------------------------+
//| Phase 20 Part 6A - Top-Level Lifecycle Engine Contracts          |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Top-level engine health classification.                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_HEALTH
  {
   FTS_TRADE_LIFECYCLE_HEALTH_UNKNOWN = 0,
   FTS_TRADE_LIFECYCLE_HEALTH_HEALTHY,
   FTS_TRADE_LIFECYCLE_HEALTH_DEGRADED,
   FTS_TRADE_LIFECYCLE_HEALTH_RECONCILIATION_REQUIRED,
   FTS_TRADE_LIFECYCLE_HEALTH_FAILED,
   FTS_TRADE_LIFECYCLE_HEALTH_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Top-level engine operation.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRADE_LIFECYCLE_OPERATION
  {
   FTS_TRADE_LIFECYCLE_OPERATION_NONE = 0,
   FTS_TRADE_LIFECYCLE_OPERATION_INITIALIZE,
   FTS_TRADE_LIFECYCLE_OPERATION_START,
   FTS_TRADE_LIFECYCLE_OPERATION_STOP,
   FTS_TRADE_LIFECYCLE_OPERATION_REGISTER,
   FTS_TRADE_LIFECYCLE_OPERATION_OBSERVE,
   FTS_TRADE_LIFECYCLE_OPERATION_TRANSACTION,
   FTS_TRADE_LIFECYCLE_OPERATION_ANALYTICS,
   FTS_TRADE_LIFECYCLE_OPERATION_QUERY,
   FTS_TRADE_LIFECYCLE_OPERATION_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Top-level Lifecycle Engine configuration.                        |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleEngineConfig
  {
   SFTSTradeLifecycleConfig             lifecycle;
   SFTSTradeLifecycleDistributionConfig distribution;

   bool auto_start;
   bool require_running_for_registration;
   bool require_running_for_observation;
   bool require_running_for_transactions;
   bool fail_on_analytics_desynchronization;
   bool fail_on_reconciliation_warning;
   bool allow_queries_while_stopped;
   bool log_successes;
   bool log_rejections;
   bool log_health_changes;

   uint minimum_observation_interval_milliseconds;
   uint minimum_snapshot_interval_milliseconds;

   void SetDefaults()
     {
      lifecycle.SetDefaults();
      distribution.SetDefaults();

      auto_start =
         false;

      require_running_for_registration =
         true;

      require_running_for_observation =
         true;

      require_running_for_transactions =
         true;

      fail_on_analytics_desynchronization =
         true;

      fail_on_reconciliation_warning =
         false;

      allow_queries_while_stopped =
         true;

      log_successes =
         true;

      log_rejections =
         true;

      log_health_changes =
         true;

      minimum_observation_interval_milliseconds =
         100;

      minimum_snapshot_interval_milliseconds =
         100;
     }

   bool Validate(
      string &error_message)
     {
      error_message =
         "";

      string lifecycle_error =
         "";

      if(!lifecycle.Validate(
            lifecycle_error))
        {
         error_message =
            StringFormat(
               "Top-level Lifecycle configuration is invalid: %s",
               lifecycle_error);

         return(false);
        }

      string distribution_error =
         "";

      if(!distribution.Validate(
            distribution_error))
        {
         error_message =
            StringFormat(
               "Top-level Lifecycle distribution configuration is invalid: %s",
               distribution_error);

         return(false);
        }

      if(minimum_observation_interval_milliseconds == 0)
        {
         error_message =
            "Lifecycle minimum observation interval must be positive.";

         return(false);
        }

      if(minimum_snapshot_interval_milliseconds == 0)
        {
         error_message =
            "Lifecycle minimum snapshot interval must be positive.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Top-level component health state.                                |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleHealth
  {
   ENUM_FTS_TRADE_LIFECYCLE_HEALTH health;

   bool coordinator_initialized;
   bool analytics_synchronized;
   bool registration_healthy;
   bool transition_healthy;
   bool transaction_healthy;
   bool analytics_healthy;
   bool distribution_healthy;

   bool reconciliation_required;
   bool capital_safety_warning;
   bool operational;
   bool valid;

   datetime evaluation_time;

   string message;
   string last_error;

   void Reset()
     {
      health =
         FTS_TRADE_LIFECYCLE_HEALTH_UNKNOWN;

      coordinator_initialized =
         false;

      analytics_synchronized =
         false;

      registration_healthy =
         false;

      transition_healthy =
         false;

      transaction_healthy =
         false;

      analytics_healthy =
         false;

      distribution_healthy =
         false;

      reconciliation_required =
         false;

      capital_safety_warning =
         false;

      operational =
         false;

      valid =
         false;

      evaluation_time =
         0;

      message =
         "";

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Top-level operation statistics.                                  |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleEngineStatistics
  {
   ulong initialization_attempts;
   ulong successful_initializations;
   ulong failed_initializations;

   ulong start_attempts;
   ulong successful_starts;
   ulong stop_count;
   ulong shutdown_count;

   ulong registration_attempts;
   ulong successful_registrations;
   ulong rejected_registrations;

   ulong observation_attempts;
   ulong successful_observations;
   ulong throttled_observations;
   ulong rejected_observations;

   ulong transaction_attempts;
   ulong successful_transactions;
   ulong failed_transactions;

   ulong analytics_attempts;
   ulong successful_analytics;
   ulong failed_analytics;

   ulong query_attempts;
   ulong successful_queries;
   ulong failed_queries;

   ulong reconciliation_warnings;
   ulong health_degradations;
   ulong internal_failures;

   ulong cumulative_registration_latency_microseconds;
   ulong cumulative_observation_latency_microseconds;
   ulong cumulative_transaction_latency_microseconds;
   ulong cumulative_analytics_latency_microseconds;
   ulong cumulative_query_latency_microseconds;

   datetime initialization_time;
   datetime start_time;
   datetime stop_time;
   datetime shutdown_time;
   datetime latest_operation_time;
   datetime latest_success_time;
   datetime latest_failure_time;

   ENUM_FTS_TRADE_LIFECYCLE_OPERATION latest_operation;

   string last_error;

   void Reset()
     {
      initialization_attempts =
         0;

      successful_initializations =
         0;

      failed_initializations =
         0;

      start_attempts =
         0;

      successful_starts =
         0;

      stop_count =
         0;

      shutdown_count =
         0;

      registration_attempts =
         0;

      successful_registrations =
         0;

      rejected_registrations =
         0;

      observation_attempts =
         0;

      successful_observations =
         0;

      throttled_observations =
         0;

      rejected_observations =
         0;

      transaction_attempts =
         0;

      successful_transactions =
         0;

      failed_transactions =
         0;

      analytics_attempts =
         0;

      successful_analytics =
         0;

      failed_analytics =
         0;

      query_attempts =
         0;

      successful_queries =
         0;

      failed_queries =
         0;

      reconciliation_warnings =
         0;

      health_degradations =
         0;

      internal_failures =
         0;

      cumulative_registration_latency_microseconds =
         0;

      cumulative_observation_latency_microseconds =
         0;

      cumulative_transaction_latency_microseconds =
         0;

      cumulative_analytics_latency_microseconds =
         0;

      cumulative_query_latency_microseconds =
         0;

      initialization_time =
         0;

      start_time =
         0;

      stop_time =
         0;

      shutdown_time =
         0;

      latest_operation_time =
         0;

      latest_success_time =
         0;

      latest_failure_time =
         0;

      latest_operation =
         FTS_TRADE_LIFECYCLE_OPERATION_NONE;

      last_error =
         "";
     }

   double AverageRegistrationLatencyMicroseconds()
     {
      if(registration_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_registration_latency_microseconds/
         (double)registration_attempts);
     }

   double AverageObservationLatencyMicroseconds()
     {
      if(observation_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_observation_latency_microseconds/
         (double)observation_attempts);
     }

   double AverageTransactionLatencyMicroseconds()
     {
      if(transaction_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_transaction_latency_microseconds/
         (double)transaction_attempts);
     }

   double AverageAnalyticsLatencyMicroseconds()
     {
      if(analytics_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_analytics_latency_microseconds/
         (double)analytics_attempts);
     }

   double AverageQueryLatencyMicroseconds()
     {
      if(query_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_query_latency_microseconds/
         (double)query_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Top-level public engine snapshot.                                |
//+------------------------------------------------------------------+
struct SFTSTradeLifecycleEngineSnapshot
  {
   string symbol;
   ENUM_TIMEFRAMES timeframe;

   ENUM_FTS_TRADE_LIFECYCLE_ENGINE_STATE engine_state;
   ENUM_FTS_TRADE_LIFECYCLE_HEALTH health;

   SFTSTradeLifecycleCombinedAnalyticsSnapshot combined_analytics;

   ulong lifecycle_count;
   ulong active_lifecycle_count;
   ulong closed_lifecycle_count;
   ulong archived_lifecycle_count;

   ulong transaction_record_count;
   ulong analytics_record_count;
   ulong observation_count;

   ulong registration_attempts;
   ulong successful_registrations;
   ulong transaction_attempts;
   ulong successful_transactions;
   ulong analytics_attempts;
   ulong successful_analytics;

   double average_registration_latency_microseconds;
   double average_transaction_latency_microseconds;
   double average_analytics_latency_microseconds;

   datetime configuration_time;
   datetime initialization_time;
   datetime start_time;
   datetime latest_operation_time;
   datetime snapshot_time;

   bool configured;
   bool initialized;
   bool running;
   bool operational;
   bool analytics_synchronized;
   bool reconciliation_required;
   bool capital_safety_warning;
   bool valid;

   string health_message;
   string last_error;

   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      engine_state =
         FTS_TRADE_LIFECYCLE_ENGINE_UNINITIALIZED;

      health =
         FTS_TRADE_LIFECYCLE_HEALTH_UNKNOWN;

      combined_analytics.Reset();

      lifecycle_count =
         0;

      active_lifecycle_count =
         0;

      closed_lifecycle_count =
         0;

      archived_lifecycle_count =
         0;

      transaction_record_count =
         0;

      analytics_record_count =
         0;

      observation_count =
         0;

      registration_attempts =
         0;

      successful_registrations =
         0;

      transaction_attempts =
         0;

      successful_transactions =
         0;

      analytics_attempts =
         0;

      successful_analytics =
         0;

      average_registration_latency_microseconds =
         0.0;

      average_transaction_latency_microseconds =
         0.0;

      average_analytics_latency_microseconds =
         0.0;

      configuration_time =
         0;

      initialization_time =
         0;

      start_time =
         0;

      latest_operation_time =
         0;

      snapshot_time =
         0;

      configured =
         false;

      initialized =
         false;

      running =
         false;

      operational =
         false;

      analytics_synchronized =
         false;

      reconciliation_required =
         false;

      capital_safety_warning =
         false;

      valid =
         false;

      health_message =
         "";

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Convert health classification to text.                           |
//+------------------------------------------------------------------+
string FTSTradeLifecycleHealthToString(
   const ENUM_FTS_TRADE_LIFECYCLE_HEALTH health)
  {
   switch(health)
     {
      case FTS_TRADE_LIFECYCLE_HEALTH_UNKNOWN:
         return("UNKNOWN");

      case FTS_TRADE_LIFECYCLE_HEALTH_HEALTHY:
         return("HEALTHY");

      case FTS_TRADE_LIFECYCLE_HEALTH_DEGRADED:
         return("DEGRADED");

      case FTS_TRADE_LIFECYCLE_HEALTH_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_TRADE_LIFECYCLE_HEALTH_FAILED:
         return("FAILED");

      case FTS_TRADE_LIFECYCLE_HEALTH_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate top-level health state.                                 |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleHealth(
   SFTSTradeLifecycleHealth &health,
   string                   &error_message)
  {
   error_message =
      "";

   if(!health.valid)
     {
      error_message =
         "Trade Lifecycle health is not marked valid.";

      return(false);
     }

   if(health.evaluation_time <= 0)
     {
      error_message =
         "Trade Lifecycle health evaluation time is invalid.";

      return(false);
     }

   if(health.operational)
     {
      if(health.health !=
            FTS_TRADE_LIFECYCLE_HEALTH_HEALTHY ||
         !health.coordinator_initialized ||
         !health.analytics_synchronized ||
         !health.registration_healthy ||
         !health.transition_healthy ||
         !health.transaction_healthy ||
         !health.analytics_healthy ||
         !health.distribution_healthy ||
         health.reconciliation_required ||
         health.capital_safety_warning)
        {
         error_message =
            "Operational Trade Lifecycle health state is inconsistent.";

         return(false);
        }
     }

   if(health.reconciliation_required &&
      !health.capital_safety_warning)
     {
      error_message =
         "Reconciliation-required health lacks capital-safety warning.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate top-level statistics.                                   |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleEngineStatistics(
   SFTSTradeLifecycleEngineStatistics &statistics,
   string                             &error_message)
  {
   error_message =
      "";

   if(statistics.successful_initializations+
      statistics.failed_initializations >
      statistics.initialization_attempts)
     {
      error_message =
         "Lifecycle initialization outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_starts >
      statistics.start_attempts)
     {
      error_message =
         "Lifecycle successful starts exceed start attempts.";

      return(false);
     }

   if(statistics.successful_registrations+
      statistics.rejected_registrations >
      statistics.registration_attempts)
     {
      error_message =
         "Lifecycle registration outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_observations+
      statistics.throttled_observations+
      statistics.rejected_observations >
      statistics.observation_attempts)
     {
      error_message =
         "Lifecycle observation outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_transactions+
      statistics.failed_transactions >
      statistics.transaction_attempts)
     {
      error_message =
         "Lifecycle transaction outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_analytics+
      statistics.failed_analytics >
      statistics.analytics_attempts)
     {
      error_message =
         "Lifecycle analytics outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_queries+
      statistics.failed_queries >
      statistics.query_attempts)
     {
      error_message =
         "Lifecycle query outcomes exceed attempts.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate top-level snapshot.                                     |
//+------------------------------------------------------------------+
bool FTSValidateTradeLifecycleEngineSnapshot(
   SFTSTradeLifecycleEngineSnapshot &snapshot,
   string                           &error_message)
  {
   error_message =
      "";

   if(!snapshot.valid)
     {
      error_message =
         "Trade Lifecycle Engine snapshot is not marked valid.";

      return(false);
     }

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running Lifecycle Engine snapshot is not initialized.";

      return(false);
     }

   if(snapshot.operational)
     {
      if(!snapshot.running ||
         snapshot.engine_state !=
            FTS_TRADE_LIFECYCLE_ENGINE_RUNNING ||
         snapshot.health !=
            FTS_TRADE_LIFECYCLE_HEALTH_HEALTHY ||
         !snapshot.analytics_synchronized ||
         snapshot.reconciliation_required ||
         snapshot.capital_safety_warning)
        {
         error_message =
            "Operational Lifecycle Engine snapshot is inconsistent.";

         return(false);
        }
     }

   if(snapshot.active_lifecycle_count >
      snapshot.lifecycle_count)
     {
      error_message =
         "Active lifecycle count exceeds total lifecycle count.";

      return(false);
     }

   if(snapshot.closed_lifecycle_count >
      snapshot.lifecycle_count)
     {
      error_message =
         "Closed lifecycle count exceeds total lifecycle count.";

      return(false);
     }

   if(snapshot.archived_lifecycle_count >
      snapshot.closed_lifecycle_count)
     {
      error_message =
         "Archived lifecycle count exceeds closed lifecycle count.";

      return(false);
     }

   if(snapshot.analytics_record_count !=
      snapshot.combined_analytics.analytics_record_count)
     {
      error_message =
         "Top-level and combined analytics record counts differ.";

      return(false);
     }

   if(snapshot.reconciliation_required &&
      !snapshot.capital_safety_warning)
     {
      error_message =
         "Lifecycle snapshot reconciliation warning lacks capital-safety warning.";

      return(false);
     }

   if(snapshot.snapshot_time <= 0)
     {
      error_message =
         "Lifecycle Engine snapshot time is invalid.";

      return(false);
     }

   return(true);
  }
  
//+------------------------------------------------------------------+
//| Phase 20 Parts 6B-6C - Final Top-Level Trade Lifecycle Engine    |
//+------------------------------------------------------------------+
class CFTSTradeLifecycleEngine
  {
private:
   CFTSTradeLifecycleAnalyticsCoordinator m_coordinator;

   CFTSReconciliationResolutionJournal    m_resolution_journal;

   SFTSTradeLifecycleEngineConfig          m_config;
   SFTSTradeLifecycleEngineStatistics      m_statistics;
   SFTSTradeLifecycleHealth                m_health;

   string                                  m_symbol;
   ENUM_TIMEFRAMES                         m_timeframe;

   ENUM_FTS_TRADE_LIFECYCLE_ENGINE_STATE   m_state;

   datetime                                m_configuration_time;
   datetime                                m_initialization_time;
   datetime                                m_start_time;
   datetime                                m_latest_snapshot_time;

   ulong                                   m_latest_observation_tick_ms;
   ulong                                   m_latest_snapshot_tick_ms;

   bool                                    m_configured;
   bool                                    m_initialized;
   bool                                    m_running;

   bool                                    m_resolution_journal_ready;
   bool                                    m_resolution_journal_attempted;

   //+------------------------------------------------------------------+
   //| Return current microsecond counter.                             |
   //+------------------------------------------------------------------+
   ulong CurrentMicroseconds()
     {
      return((ulong)GetMicrosecondCount());
     }

   //+------------------------------------------------------------------+
   //| Return current millisecond counter.                             |
   //+------------------------------------------------------------------+
   ulong CurrentMilliseconds()
     {
      return((ulong)GetTickCount64());
     }

   //+------------------------------------------------------------------+
   //| Begin one public operation.                                    |
   //+------------------------------------------------------------------+
   void BeginOperation(
      const ENUM_FTS_TRADE_LIFECYCLE_OPERATION operation)
     {
      m_statistics.latest_operation =
         operation;

      m_statistics.latest_operation_time =
         FTSTradeLifecycleSafeCurrentTime();
     }

   //+------------------------------------------------------------------+
   //| Record one successful operation.                               |
   //+------------------------------------------------------------------+
   void RecordSuccess()
     {
      m_statistics.latest_success_time =
         FTSTradeLifecycleSafeCurrentTime();

      m_statistics.last_error =
         "";
     }

   //+------------------------------------------------------------------+
   //| Record one failed operation.                                   |
   //+------------------------------------------------------------------+
   void RecordFailure(
      const string error_message)
     {
      m_statistics.latest_failure_time =
         FTSTradeLifecycleSafeCurrentTime();

      m_statistics.last_error =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Determine whether runtime mutation is permitted.               |
   //+------------------------------------------------------------------+
   bool RuntimeOperationAllowed(
      const bool require_running,
      string    &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Engine is not initialized.";

         return(false);
        }

      if(m_state ==
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED ||
         m_state ==
            FTS_TRADE_LIFECYCLE_ENGINE_SHUTDOWN)
        {
         error_message =
            "Trade Lifecycle Engine is in a terminal non-operational state.";

         return(false);
        }

      if(require_running &&
         !m_running)
        {
         error_message =
            "Trade Lifecycle Engine is not running.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Determine whether queries are permitted.                       |
   //+------------------------------------------------------------------+
   bool QueryAllowed(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Engine is not initialized.";

         return(false);
        }

      if(m_state ==
         FTS_TRADE_LIFECYCLE_ENGINE_SHUTDOWN)
        {
         error_message =
            "Trade Lifecycle Engine is shut down.";

         return(false);
        }

      if(!m_running &&
         !m_config.allow_queries_while_stopped)
        {
         error_message =
            "Lifecycle queries are disabled while the engine is stopped.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Configure and load the reconciliation resolution journal once. |
   //| Failures latch fail-closed: without a usable journal nothing   |
   //| is suppressed and archived flags keep halting trading.         |
   //+------------------------------------------------------------------+
   bool EnsureResolutionJournalReady()
     {
      if(m_resolution_journal_ready)
         return(true);

      if(m_resolution_journal_attempted)
         return(false);

      m_resolution_journal_attempted =
         true;

      const long account_login =
         (long)AccountInfoInteger(ACCOUNT_LOGIN);

      if(account_login <= 0)
        {
         PrintFormat(
            "[Failure_To_Success] RECON-RESOLUTION | journal unavailable: account login unresolved; resolution suppression disabled (fail-closed).");

         return(false);
        }

      string configure_error =
         "";

      if(!m_resolution_journal.Configure(
            FTS_LIFECYCLE_RESOLUTION_DIRECTORY,
            FTS_LIFECYCLE_RESOLUTION_FILE,
            account_login,
            configure_error))
        {
         PrintFormat(
            "[Failure_To_Success] RECON-RESOLUTION | journal configuration failed: %s | resolution suppression disabled (fail-closed).",
            configure_error);

         return(false);
        }

      string load_error =
         "";

      if(!m_resolution_journal.Load(load_error))
        {
         PrintFormat(
            "[Failure_To_Success] RECON-RESOLUTION | journal load failed: %s | resolution suppression disabled (fail-closed).",
            load_error);

         return(false);
        }

      m_resolution_journal_ready =
         true;

      PrintFormat(
         "[Failure_To_Success] RECON-RESOLUTION | journal loaded | resolved_entries=%d",
         m_resolution_journal.ResolvedCount());

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build the restart-stable identity key for an archived          |
   //| transaction record from broker-assigned tickets only.          |
   //+------------------------------------------------------------------+
   string BuildArchivedTransactionKey(
      const SFTSTradeLifecycleTransactionRecord &record) const
     {
      if(record.deal_snapshot.valid &&
         record.deal_snapshot.deal_ticket > 0)
         return(StringFormat("ARCHIVE:DEAL:%I64u",
                             record.deal_snapshot.deal_ticket));

      if(record.transaction_deal > 0)
         return(StringFormat("ARCHIVE:DEAL:%I64u",
                             record.transaction_deal));

      if(record.transaction_order > 0)
         return(StringFormat("ARCHIVE:ORDER:%I64u",
                             record.transaction_order));

      if(record.transaction_position > 0)
         return(StringFormat("ARCHIVE:POSITION:%I64u",
                             record.transaction_position));

      return("");
     }

   //+------------------------------------------------------------------+
   //| Return whether one archived reconciliation flag has a matching |
   //| operator-approved RESOLVED entry in the sidecar journal.       |
   //| INOUT-classified events are structurally unresolvable.         |
   //+------------------------------------------------------------------+
   bool TransactionResolutionSuppressed(
      const SFTSTradeLifecycleTransactionRecord &record)
     {
      if(record.deal_snapshot.valid &&
         record.deal_snapshot.deal_entry ==
            DEAL_ENTRY_INOUT)
         return(false);

      if(!EnsureResolutionJournalReady())
         return(false);

      const string resolution_key =
         BuildArchivedTransactionKey(record);

      if(StringLen(resolution_key) == 0)
         return(false);

      return(m_resolution_journal.IsResolved(
                FTS_RECON_SOURCE_ARCHIVE_TRANSACTION,
                resolution_key));
     }

   //+------------------------------------------------------------------+
   //| Return whether current lifecycle data requires reconciliation.  |
   //+------------------------------------------------------------------+
   bool CurrentReconciliationRequired(
      bool   &reconciliation_required,
      string &error_message)
      {
      reconciliation_required =
         false;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Engine is not initialized.";

         return(false);
        }

      SFTSTradeLifecycleTransactionRecord transaction_records[];
      int transaction_count =
         0;

      string transaction_error =
         "";

      if(!m_coordinator.CopyTransactionHistory(
            transaction_records,
            transaction_count,
            transaction_error))
        {
         error_message =
            transaction_error;

         return(false);
        }

      for(int i = 0;
          i < transaction_count;
          i++)
        {
         if(!transaction_records[i].valid)
            continue;

         if(transaction_records[i].reconciliation_required)
           {
            if(TransactionResolutionSuppressed(
                  transaction_records[i]))
               continue;

            reconciliation_required =
               true;

            break;
           }
        }

      if(!reconciliation_required)
        {
         const int lifecycle_count =
            m_coordinator.LifecycleCount();

         if(lifecycle_count > 0)
           {
            for(ulong lifecycle_id = 1;
                lifecycle_id <= (ulong)lifecycle_count;
                lifecycle_id++)
              {
               SFTSTradeLifecycle lifecycle;
               lifecycle.Reset();

               string lifecycle_error =
                  "";

               if(!m_coordinator.GetLifecycle(
                     lifecycle_id,
                     lifecycle,
                     lifecycle_error))
                  continue;

               if(lifecycle.reconciliation_required ||
                  lifecycle.state ==
                     FTS_TRADE_LIFECYCLE_RECONCILIATION_REQUIRED ||
                  lifecycle.reconciliation_state ==
                     FTS_TRADE_LIFECYCLE_RECONCILIATION_PENDING ||
                  lifecycle.reconciliation_state ==
                     FTS_TRADE_LIFECYCLE_RECONCILIATION_CONFLICT ||
                  lifecycle.reconciliation_state ==
                     FTS_TRADE_LIFECYCLE_RECONCILIATION_FAILED)
                 {
                  reconciliation_required =
                     true;

                  break;
                 }
              }
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate health of all lifecycle components.                   |
   //+------------------------------------------------------------------+
   bool EvaluateHealth(
      string &error_message)
     {
      m_health.Reset();

      error_message =
         "";

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Trade Lifecycle health-evaluation time.";

         return(false);
        }

      m_health.evaluation_time =
         current_time;

      m_health.coordinator_initialized =
         m_coordinator.IsInitialized();

      if(!m_initialized ||
         !m_health.coordinator_initialized)
        {
         m_health.health =
            m_state ==
               FTS_TRADE_LIFECYCLE_ENGINE_SHUTDOWN ?
            FTS_TRADE_LIFECYCLE_HEALTH_SHUTDOWN :
            FTS_TRADE_LIFECYCLE_HEALTH_FAILED;

         m_health.message =
            "Trade Lifecycle coordinator is not initialized.";

         m_health.last_error =
            m_health.message;

         m_health.capital_safety_warning =
            m_state !=
            FTS_TRADE_LIFECYCLE_ENGINE_SHUTDOWN;

         m_health.operational =
            false;

         m_health.valid =
            true;

         return(true);
        }

      SFTSTradeLifecycleCombinedAnalyticsSnapshot combined_snapshot;
      combined_snapshot.Reset();

      string combined_error =
         "";

      if(!m_coordinator.GetCombinedSnapshot(
            combined_snapshot,
            combined_error))
        {
         m_health.health =
            FTS_TRADE_LIFECYCLE_HEALTH_FAILED;

         m_health.analytics_synchronized =
            false;

         m_health.registration_healthy =
            false;

         m_health.transition_healthy =
            false;

         m_health.transaction_healthy =
            false;

         m_health.analytics_healthy =
            false;

         m_health.distribution_healthy =
            false;

         m_health.capital_safety_warning =
            true;

         m_health.operational =
            false;

         m_health.message =
            "Unable to build combined Trade Lifecycle health snapshot.";

         m_health.last_error =
            combined_error;

         m_health.valid =
            true;

         error_message =
            combined_error;

         return(false);
        }

      SFTSTradeLifecycleRegistrationStatistics registration_statistics;
      registration_statistics.Reset();

      SFTSTradeLifecycleTransitionStatistics transition_statistics;
      transition_statistics.Reset();

      SFTSTradeLifecycleTransactionStatistics transaction_statistics;
      transaction_statistics.Reset();

      SFTSTradeLifecycleAnalyticsStatistics analytics_statistics;
      analytics_statistics.Reset();

      SFTSTradeLifecycleDistributionStatistics distribution_statistics;
      distribution_statistics.Reset();

      string component_error =
         "";

      m_health.registration_healthy =
         m_coordinator.GetRegistrationStatistics(
            registration_statistics,
            component_error);

      component_error =
         "";

      m_health.transition_healthy =
         m_coordinator.GetTransitionStatistics(
            transition_statistics,
            component_error);

      component_error =
         "";

      m_health.transaction_healthy =
         m_coordinator.GetTransactionStatistics(
            transaction_statistics,
            component_error);

      component_error =
         "";

      m_health.analytics_healthy =
         m_coordinator.GetAnalyticsStatistics(
            analytics_statistics,
            component_error);

      component_error =
         "";

      m_health.distribution_healthy =
         m_coordinator.GetDistributionStatistics(
            distribution_statistics,
            component_error);

      m_health.analytics_synchronized =
         combined_snapshot.synchronized;

      bool reconciliation_required =
         false;

      string reconciliation_error =
         "";

      if(!CurrentReconciliationRequired(
            reconciliation_required,
            reconciliation_error))
        {
         reconciliation_required =
            true;

         m_health.last_error =
            reconciliation_error;
        }

      m_health.reconciliation_required =
         reconciliation_required;

      const bool components_healthy =
         m_health.registration_healthy &&
         m_health.transition_healthy &&
         m_health.transaction_healthy &&
         m_health.analytics_healthy &&
         m_health.distribution_healthy;

      if(m_health.reconciliation_required)
        {
         m_health.health =
            FTS_TRADE_LIFECYCLE_HEALTH_RECONCILIATION_REQUIRED;

         m_health.capital_safety_warning =
            true;

         m_health.operational =
            false;

         m_health.message =
            "Trade Lifecycle contains unresolved reconciliation state.";
        }
      else
      if(!components_healthy ||
         !m_health.analytics_synchronized)
        {
         m_health.health =
            m_config.fail_on_analytics_desynchronization ?
            FTS_TRADE_LIFECYCLE_HEALTH_FAILED :
            FTS_TRADE_LIFECYCLE_HEALTH_DEGRADED;

         m_health.capital_safety_warning =
            true;

         m_health.operational =
            false;

         m_health.message =
            "One or more Trade Lifecycle components are unhealthy or desynchronized.";
        }
      else
        {
         m_health.health =
            FTS_TRADE_LIFECYCLE_HEALTH_HEALTHY;

         m_health.capital_safety_warning =
            false;

         m_health.operational =
            m_running;

         m_health.message =
            m_running ?
            "Trade Lifecycle Engine is healthy and operational." :
            "Trade Lifecycle Engine is healthy and stopped.";
        }

      m_health.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleHealth(
            m_health,
            validation_error))
        {
         m_health.health =
            FTS_TRADE_LIFECYCLE_HEALTH_FAILED;

         m_health.operational =
            false;

         m_health.capital_safety_warning =
            true;

         m_health.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Apply current health to engine state.                          |
   //+------------------------------------------------------------------+
   void ApplyHealthToEngineState()
     {
      if(!m_initialized)
         return;

      if(m_health.health ==
         FTS_TRADE_LIFECYCLE_HEALTH_FAILED)
        {
         if(m_state !=
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED)
           {
            m_statistics.health_degradations++;
           }

         m_state =
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED;

         m_running =
            false;

         return;
        }

      if(m_health.reconciliation_required)
        {
         m_statistics.reconciliation_warnings++;
        }

      m_state =
         m_running ?
         FTS_TRADE_LIFECYCLE_ENGINE_RUNNING :
         FTS_TRADE_LIFECYCLE_ENGINE_STOPPED;
     }

   //+------------------------------------------------------------------+
   //| Re-evaluate health after a mutating operation.                 |
   //+------------------------------------------------------------------+
   bool RefreshHealthAfterMutation(
      string &error_message)
     {
      error_message =
         "";

      string health_error =
         "";

      if(!EvaluateHealth(
            health_error))
        {
         m_statistics.internal_failures++;

         RecordFailure(
            health_error);

         error_message =
            health_error;

         ApplyHealthToEngineState();

         return(false);
        }

      ApplyHealthToEngineState();

      if(m_health.health ==
         FTS_TRADE_LIFECYCLE_HEALTH_FAILED)
        {
         error_message =
            StringLen(m_health.last_error) > 0 ?
            m_health.last_error :
            m_health.message;

         RecordFailure(
            error_message);

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset non-configuration runtime fields.                        |
   //+------------------------------------------------------------------+
   void ResetRuntimeState()
     {
      m_statistics.Reset();
      m_health.Reset();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_initialization_time =
         0;

      m_start_time =
         0;

      m_latest_snapshot_time =
         0;

      m_latest_observation_tick_ms =
         0;

      m_latest_snapshot_tick_ms =
         0;

      m_initialized =
         false;

      m_running =
         false;

      m_resolution_journal_ready =
         false;

      m_resolution_journal_attempted =
         false;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTradeLifecycleEngine()
     {
      m_config.SetDefaults();

      m_statistics.Reset();
      m_health.Reset();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_state =
         FTS_TRADE_LIFECYCLE_ENGINE_UNINITIALIZED;

      m_configuration_time =
         0;

      m_initialization_time =
         0;

      m_start_time =
         0;

      m_latest_snapshot_time =
         0;

      m_latest_observation_tick_ms =
         0;

      m_latest_snapshot_tick_ms =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_resolution_journal_ready =
         false;

      m_resolution_journal_attempted =
         false;
     }

   //+------------------------------------------------------------------+
   //| Configure before initialization.                              |
   //+------------------------------------------------------------------+
   bool Configure(
      SFTSTradeLifecycleEngineConfig &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Initialized Trade Lifecycle Engine cannot be reconfigured.";

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Trade Lifecycle configuration time.";

         return(false);
        }

      m_config =
         configuration;

      m_configuration_time =
         current_time;

      m_configured =
         true;

      m_state =
         FTS_TRADE_LIFECYCLE_ENGINE_CONFIGURED;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize using complete configuration.                       |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                       symbol,
      const ENUM_TIMEFRAMES              timeframe,
      SFTSTradeLifecycleEngineConfig    &configuration,
      string                            &error_message)
     {
      error_message =
         "";

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_INITIALIZE);

      m_statistics.initialization_attempts++;

      if(m_initialized)
        {
         error_message =
            "Trade Lifecycle Engine is already initialized.";

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_state =
         FTS_TRADE_LIFECYCLE_ENGINE_INITIALIZING;

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Trade Lifecycle Engine symbol cannot be empty.";

         m_state =
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Trade Lifecycle Engine timeframe is invalid.";

         m_state =
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            configuration_error;

         m_state =
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_configured)
        {
         if(!Configure(
               configuration,
               error_message))
           {
            m_state =
               FTS_TRADE_LIFECYCLE_ENGINE_FAILED;

            m_statistics.failed_initializations++;

            RecordFailure(
               error_message);

            return(false);
           }
        }
      else
        {
         m_config =
            configuration;
        }

      ResetLastError();

      if(!SymbolSelect(
            symbol,
            true))
        {
         error_message =
            StringFormat(
               "Unable to select Trade Lifecycle symbol %s. Error=%d.",
               symbol,
               GetLastError());

         m_state =
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_coordinator.Initialize(
            symbol,
            resolved_timeframe,
            m_config.lifecycle,
            m_config.distribution,
            error_message))
        {
         m_state =
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         m_coordinator.Shutdown();

         error_message =
            "Unable to resolve Trade Lifecycle initialization time.";

         m_state =
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED;

         m_statistics.failed_initializations++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_initialization_time =
         current_time;

      m_statistics.initialization_time =
         current_time;

      m_latest_observation_tick_ms =
         0;

      m_latest_snapshot_tick_ms =
         0;

      m_initialized =
         true;

      m_running =
         false;

      m_state =
         FTS_TRADE_LIFECYCLE_ENGINE_INITIALIZED;

      m_statistics.successful_initializations++;

      RecordSuccess();

      string health_error =
         "";

      if(!EvaluateHealth(
            health_error))
        {
         m_state =
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED;

         m_running =
            false;

         m_statistics.internal_failures++;

         RecordFailure(
            health_error);

         error_message =
            health_error;

         return(false);
        }

      if(m_config.auto_start)
        {
         return(
            Start(
               error_message));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize with default configuration.                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string             symbol,
      const ENUM_TIMEFRAMES    timeframe,
      string                  &error_message)
     {
      SFTSTradeLifecycleEngineConfig configuration;
      configuration.SetDefaults();

      return(
         Initialize(
            symbol,
            timeframe,
            configuration,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Start engine.                                                   |
   //+------------------------------------------------------------------+
   bool Start(
      string &error_message)
     {
      error_message =
         "";

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_START);

      m_statistics.start_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Uninitialized Trade Lifecycle Engine cannot start.";

         RecordFailure(
            error_message);

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Trade Lifecycle Engine is already running.";

         RecordFailure(
            error_message);

         return(false);
        }

      if(m_state ==
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED ||
         m_state ==
            FTS_TRADE_LIFECYCLE_ENGINE_SHUTDOWN)
        {
         error_message =
            "Trade Lifecycle Engine cannot start from its current state.";

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Trade Lifecycle start time.";

         RecordFailure(
            error_message);

         return(false);
        }

      m_running =
         true;

      m_start_time =
         current_time;

      m_statistics.start_time =
         current_time;

      m_state =
         FTS_TRADE_LIFECYCLE_ENGINE_RUNNING;

      string health_error =
         "";

      if(!EvaluateHealth(
            health_error))
        {
         m_running =
            false;

         m_state =
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED;

         m_statistics.internal_failures++;

         RecordFailure(
            health_error);

         error_message =
            health_error;

         return(false);
        }

      ApplyHealthToEngineState();

      if(m_health.health ==
         FTS_TRADE_LIFECYCLE_HEALTH_FAILED)
        {
         m_running =
            false;

         m_state =
            FTS_TRADE_LIFECYCLE_ENGINE_FAILED;

         error_message =
            StringLen(m_health.last_error) > 0 ?
            m_health.last_error :
            m_health.message;

         RecordFailure(
            error_message);

         return(false);
        }

      if(m_health.reconciliation_required &&
         m_config.fail_on_reconciliation_warning)
        {
         m_running =
            false;

         m_state =
            FTS_TRADE_LIFECYCLE_ENGINE_STOPPED;

         error_message =
            "Trade Lifecycle Engine start blocked by unresolved reconciliation.";

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.successful_starts++;

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop engine without destroying state.                          |
   //+------------------------------------------------------------------+
   bool Stop(
      string &error_message)
     {
      error_message =
         "";

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_STOP);

      if(!m_initialized)
        {
         error_message =
            "Uninitialized Trade Lifecycle Engine cannot stop.";

         RecordFailure(
            error_message);

         return(false);
        }

      if(!m_running)
        {
         if(m_state ==
            FTS_TRADE_LIFECYCLE_ENGINE_STOPPED)
            return(true);

         error_message =
            "Trade Lifecycle Engine is not running.";

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      m_running =
         false;

      m_state =
         FTS_TRADE_LIFECYCLE_ENGINE_STOPPED;

      m_statistics.stop_count++;

      m_statistics.stop_time =
         current_time;

      string health_error =
         "";

      EvaluateHealth(
         health_error);

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Restart a stopped engine.                                      |
   //+------------------------------------------------------------------+
   bool Restart(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Uninitialized Trade Lifecycle Engine cannot restart.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Running Trade Lifecycle Engine does not require restart.";

         return(false);
        }

      if(m_state !=
         FTS_TRADE_LIFECYCLE_ENGINE_STOPPED)
        {
         error_message =
            "Trade Lifecycle Engine can restart only from STOPPED state.";

         return(false);
        }

      return(
         Start(
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Register managed position.                                     |
   //+------------------------------------------------------------------+
   bool RegisterManagedPosition(
      SFTSManagedPosition                   &managed_position,
      SFTSTradeLifecycle                   &lifecycle,
      SFTSTradeLifecycleRegistrationResult &registration_result,
      string                               &error_message)
     {
      lifecycle.Reset();
      registration_result.Reset();

      error_message =
         "";

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_REGISTER);

      m_statistics.registration_attempts++;

      if(!RuntimeOperationAllowed(
            m_config.require_running_for_registration,
            error_message))
        {
         m_statistics.rejected_registrations++;

         RecordFailure(
            error_message);

         return(false);
        }

      const ulong start_microseconds =
         CurrentMicroseconds();

      const bool registered =
         m_coordinator.RegisterManagedPosition(
            managed_position,
            lifecycle,
            registration_result,
            error_message);

      m_statistics.cumulative_registration_latency_microseconds +=
         CurrentMicroseconds()-
         start_microseconds;

      if(!registered)
        {
         m_statistics.rejected_registrations++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.successful_registrations++;

      string health_error =
         "";

      if(!RefreshHealthAfterMutation(
            health_error))
        {
         error_message =
            health_error;

         return(false);
        }

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register without detailed result.                              |
   //+------------------------------------------------------------------+
   bool RegisterManagedPosition(
      SFTSManagedPosition &managed_position,
      SFTSTradeLifecycle &lifecycle,
      string             &error_message)
     {
      SFTSTradeLifecycleRegistrationResult registration_result;
      registration_result.Reset();

      return(
         RegisterManagedPosition(
            managed_position,
            lifecycle,
            registration_result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Observe MFE and MAE.                                           |
   //+------------------------------------------------------------------+
   bool ObserveLifecycle(
      const ulong lifecycle_id,
      const double maximum_favorable_excursion_price,
      const double maximum_adverse_excursion_price,
      string &error_message)
     {
      error_message =
         "";

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_OBSERVE);

      m_statistics.observation_attempts++;

      if(!RuntimeOperationAllowed(
            m_config.require_running_for_observation,
            error_message))
        {
         m_statistics.rejected_observations++;

         RecordFailure(
            error_message);

         return(false);
        }

      const ulong current_tick_ms =
         CurrentMilliseconds();

      // Backtest-compatibility fix (same rationale as the snapshot throttle in
      // GetSnapshot()): this observation throttle is a live-trading wall-clock
      // rate-limit (CurrentMilliseconds() == GetTickCount64()) that misfires on
      // nearly every tick under the accelerated Strategy Tester and would break
      // per-tick position-lifecycle observation there once positions exist. It
      // has no valid purpose under the tester, so skip it.
      // m_latest_observation_tick_ms is still maintained below for live use.
      if(!(bool)MQLInfoInteger(MQL_TESTER) &&
         m_latest_observation_tick_ms > 0 &&
         current_tick_ms >=
            m_latest_observation_tick_ms)
        {
         const ulong elapsed_ms =
            current_tick_ms-
            m_latest_observation_tick_ms;

         if(elapsed_ms <
            (ulong)m_config.minimum_observation_interval_milliseconds)
           {
            m_statistics.throttled_observations++;

            error_message =
               "Trade Lifecycle observation was throttled.";

            return(false);
           }
        }

      const ulong start_microseconds =
         CurrentMicroseconds();

      const bool observed =
         m_coordinator.ObserveLifecycle(
            lifecycle_id,
            maximum_favorable_excursion_price,
            maximum_adverse_excursion_price,
            error_message);

      m_statistics.cumulative_observation_latency_microseconds +=
         CurrentMicroseconds()-
         start_microseconds;

      if(!observed)
        {
         m_statistics.rejected_observations++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_latest_observation_tick_ms =
         current_tick_ms;

      m_statistics.successful_observations++;

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Process MT5 trade transaction.                                 |
   //+------------------------------------------------------------------+
   bool ProcessTradeTransaction(
      const MqlTradeTransaction          &transaction,
      const MqlTradeRequest              &request,
      const MqlTradeResult               &broker_result,
      SFTSTradeLifecycleIntegratedResult &integrated_result,
      string                             &error_message)
     {
      integrated_result.Reset();

      error_message =
         "";

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_TRANSACTION);

      m_statistics.transaction_attempts++;

      if(!RuntimeOperationAllowed(
            m_config.require_running_for_transactions,
            error_message))
        {
         m_statistics.failed_transactions++;

         RecordFailure(
            error_message);

         return(false);
        }

      const ulong start_microseconds =
         CurrentMicroseconds();

      const bool processed =
         m_coordinator.ProcessTradeTransaction(
            transaction,
            request,
            broker_result,
            integrated_result,
            error_message);

      const ulong elapsed_microseconds =
         CurrentMicroseconds()-
         start_microseconds;

      m_statistics.cumulative_transaction_latency_microseconds +=
         elapsed_microseconds;

      if(!processed)
        {
         m_statistics.failed_transactions++;

         if(integrated_result.lifecycle_closed &&
            !integrated_result.analytics_processed)
           {
            m_statistics.analytics_attempts++;
            m_statistics.failed_analytics++;
           }

         RecordFailure(
            error_message);

         string health_error =
            "";

         RefreshHealthAfterMutation(
            health_error);

         return(false);
        }

      m_statistics.successful_transactions++;

      if(integrated_result.lifecycle_closed)
        {
         m_statistics.analytics_attempts++;

         m_statistics.cumulative_analytics_latency_microseconds +=
            elapsed_microseconds;

         if(integrated_result.analytics_processed)
            m_statistics.successful_analytics++;
         else
            m_statistics.failed_analytics++;
        }

      string health_error =
         "";

      if(!RefreshHealthAfterMutation(
            health_error))
        {
         error_message =
            health_error;

         return(false);
        }

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Explicitly process closed lifecycle analytics.                 |
   //+------------------------------------------------------------------+
   bool ProcessClosedLifecycle(
      const ulong lifecycle_id,
      SFTSTradeLifecycleAnalyticsResult &analytics_result,
      string &error_message)
     {
      analytics_result.Reset();

      error_message =
         "";

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_ANALYTICS);

      m_statistics.analytics_attempts++;

      if(!RuntimeOperationAllowed(
            true,
            error_message))
        {
         m_statistics.failed_analytics++;

         RecordFailure(
            error_message);

         return(false);
        }

      const ulong start_microseconds =
         CurrentMicroseconds();

      const bool processed =
         m_coordinator.ProcessClosedLifecycle(
            lifecycle_id,
            analytics_result,
            error_message);

      m_statistics.cumulative_analytics_latency_microseconds +=
         CurrentMicroseconds()-
         start_microseconds;

      if(!processed)
        {
         m_statistics.failed_analytics++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.successful_analytics++;

      string health_error =
         "";

      if(!RefreshHealthAfterMutation(
            health_error))
        {
         error_message =
            health_error;

         return(false);
        }

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query lifecycle by lifecycle ID.                               |
   //+------------------------------------------------------------------+
   bool GetLifecycle(
      const ulong lifecycle_id,
      SFTSTradeLifecycle &lifecycle,
      string &error_message)
     {
      lifecycle.Reset();

      error_message =
         "";

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_QUERY);

      m_statistics.query_attempts++;

      if(!QueryAllowed(
            error_message))
        {
         m_statistics.failed_queries++;

         RecordFailure(
            error_message);

         return(false);
        }

      const ulong start_microseconds =
         CurrentMicroseconds();

      const bool found =
         m_coordinator.GetLifecycle(
            lifecycle_id,
            lifecycle,
            error_message);

      m_statistics.cumulative_query_latency_microseconds +=
         CurrentMicroseconds()-
         start_microseconds;

      if(!found)
        {
         m_statistics.failed_queries++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.successful_queries++;

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query by managed-position ID.                                  |
   //+------------------------------------------------------------------+
   bool GetLifecycleByManagedPositionId(
      const ulong managed_position_id,
      SFTSTradeLifecycle &lifecycle,
      string &error_message)
     {
      lifecycle.Reset();

      error_message =
         "";

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_QUERY);

      m_statistics.query_attempts++;

      if(!QueryAllowed(
            error_message))
        {
         m_statistics.failed_queries++;

         RecordFailure(
            error_message);

         return(false);
        }

      const ulong start_microseconds =
         CurrentMicroseconds();

      const bool found =
         m_coordinator.GetLifecycleByManagedPositionId(
            managed_position_id,
            lifecycle,
            error_message);

      m_statistics.cumulative_query_latency_microseconds +=
         CurrentMicroseconds()-
         start_microseconds;

      if(!found)
        {
         m_statistics.failed_queries++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.successful_queries++;

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query by position ticket.                                      |
   //+------------------------------------------------------------------+
   bool GetLifecycleByPositionTicket(
      const ulong position_ticket,
      SFTSTradeLifecycle &lifecycle,
      string &error_message)
     {
      lifecycle.Reset();

      error_message =
         "";

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_QUERY);

      m_statistics.query_attempts++;

      if(!QueryAllowed(
            error_message))
        {
         m_statistics.failed_queries++;

         RecordFailure(
            error_message);

         return(false);
        }

      const ulong start_microseconds =
         CurrentMicroseconds();

      const bool found =
         m_coordinator.GetLifecycleByPositionTicket(
            position_ticket,
            lifecycle,
            error_message);

      m_statistics.cumulative_query_latency_microseconds +=
         CurrentMicroseconds()-
         start_microseconds;

      if(!found)
        {
         m_statistics.failed_queries++;

         RecordFailure(
            error_message);

         return(false);
        }

      m_statistics.successful_queries++;

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query registration statistics.                                |
   //+------------------------------------------------------------------+
   bool GetRegistrationStatistics(
      SFTSTradeLifecycleRegistrationStatistics &statistics,
      string &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_coordinator.GetRegistrationStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query transition statistics.                                  |
   //+------------------------------------------------------------------+
   bool GetTransitionStatistics(
      SFTSTradeLifecycleTransitionStatistics &statistics,
      string &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_coordinator.GetTransitionStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query transaction statistics.                                 |
   //+------------------------------------------------------------------+
   bool GetTransactionStatistics(
      SFTSTradeLifecycleTransactionStatistics &statistics,
      string &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_coordinator.GetTransactionStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query analytics statistics.                                   |
   //+------------------------------------------------------------------+
   bool GetAnalyticsStatistics(
      SFTSTradeLifecycleAnalyticsStatistics &statistics,
      string &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_coordinator.GetAnalyticsStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query distribution statistics.                                |
   //+------------------------------------------------------------------+
   bool GetDistributionStatistics(
      SFTSTradeLifecycleDistributionStatistics &statistics,
      string &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_coordinator.GetDistributionStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query one analytics observation.                              |
   //+------------------------------------------------------------------+
   bool GetObservation(
      const ulong lifecycle_id,
      SFTSTradeLifecycleObservation &observation,
      string &error_message)
     {
      observation.Reset();

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_coordinator.GetObservation(
            lifecycle_id,
            observation,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Query one immutable analytics record.                         |
   //+------------------------------------------------------------------+
   bool GetAnalyticsRecord(
      const ulong lifecycle_id,
      SFTSTradeLifecycleAnalyticsRecord &record,
      string &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_coordinator.GetAnalyticsRecord(
            lifecycle_id,
            record,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy immutable analytics records.                              |
   //+------------------------------------------------------------------+
   bool CopyAnalyticsRecords(
      SFTSTradeLifecycleAnalyticsRecord &records[],
      int &copied_count,
      string &error_message)
     {
      ArrayFree(
         records);

      copied_count =
         0;

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_coordinator.CopyAnalyticsRecords(
            records,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy immutable transaction records.                            |
   //+------------------------------------------------------------------+
   bool CopyTransactionHistory(
      SFTSTradeLifecycleTransactionRecord &records[],
      int &copied_count,
      string &error_message)
     {
      ArrayFree(
         records);

      copied_count =
         0;

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_coordinator.CopyTransactionHistory(
            records,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return current health.                                         |
   //+------------------------------------------------------------------+
   bool GetHealth(
      SFTSTradeLifecycleHealth &health,
      string &error_message)
     {
      health.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Engine is not initialized.";

         return(false);
        }

      string health_error =
         "";

      if(!EvaluateHealth(
            health_error))
        {
         error_message =
            health_error;

         return(false);
        }

      ApplyHealthToEngineState();

      health =
         m_health;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return engine statistics.                                      |
   //+------------------------------------------------------------------+
   bool GetEngineStatistics(
      SFTSTradeLifecycleEngineStatistics &statistics,
      string &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trade Lifecycle Engine is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleEngineStatistics(
            statistics,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return combined analytics snapshot.                            |
   //+------------------------------------------------------------------+
   bool GetCombinedAnalyticsSnapshot(
      SFTSTradeLifecycleCombinedAnalyticsSnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!QueryAllowed(
            error_message))
         return(false);

      return(
         m_coordinator.GetCombinedSnapshot(
            snapshot,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Build complete public engine snapshot.                         |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSTradeLifecycleEngineSnapshot &snapshot,
      string &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_QUERY);

      m_statistics.query_attempts++;

      if(!QueryAllowed(
            error_message))
        {
         m_statistics.failed_queries++;

         RecordFailure(
            error_message);

         return(false);
        }

      const ulong current_tick_ms =
         CurrentMilliseconds();

      // Backtest-compatibility fix: the snapshot throttle below is a
      // live-trading performance rate-limit measured in REAL wall-clock time
      // (CurrentMilliseconds() == GetTickCount64()). Under the Strategy Tester
      // thousands of simulated ticks are processed per real second, so
      // successive snapshot requests are almost always fewer than
      // minimum_snapshot_interval_milliseconds apart in wall-clock and would be
      // throttled on nearly every tick. That blocks the Trade Lifecycle gate,
      // fails tick routing, and prevents any entry/execution from ever running
      // in a backtest (the Integration cached-snapshot fallback cannot rescue
      // it either: its freshness window is measured in simulated time, which is
      // decoupled from and typically advances far faster than wall-clock under
      // the tester). The throttle has no valid purpose under the tester -- there
      // is no live per-tick recomputation-cost concern -- so skip it there.
      // m_latest_snapshot_tick_ms is still maintained below for live use.
      if(!(bool)MQLInfoInteger(MQL_TESTER) &&
         m_latest_snapshot_tick_ms > 0 &&
         current_tick_ms >=
            m_latest_snapshot_tick_ms)
        {
         const ulong elapsed_ms =
            current_tick_ms-
            m_latest_snapshot_tick_ms;

         if(elapsed_ms <
            (ulong)m_config.minimum_snapshot_interval_milliseconds)
           {
            error_message =
               "Trade Lifecycle snapshot request was throttled.";

            m_statistics.failed_queries++;

            return(false);
           }
        }

      const ulong start_microseconds =
         CurrentMicroseconds();

      string health_error =
         "";

      if(!EvaluateHealth(
            health_error))
        {
         m_statistics.cumulative_query_latency_microseconds +=
            CurrentMicroseconds()-
            start_microseconds;

         m_statistics.failed_queries++;

         RecordFailure(
            health_error);

         error_message =
            health_error;

         return(false);
        }

      ApplyHealthToEngineState();

      SFTSTradeLifecycleCombinedAnalyticsSnapshot combined_snapshot;
      combined_snapshot.Reset();

      if(!m_coordinator.GetCombinedSnapshot(
            combined_snapshot,
            error_message))
        {
         m_statistics.cumulative_query_latency_microseconds +=
            CurrentMicroseconds()-
            start_microseconds;

         m_statistics.failed_queries++;

         RecordFailure(
            error_message);

         return(false);
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      snapshot.symbol =
         m_symbol;

      snapshot.timeframe =
         m_timeframe;

      snapshot.engine_state =
         m_state;

      snapshot.health =
         m_health.health;

      snapshot.combined_analytics =
         combined_snapshot;

      snapshot.lifecycle_count =
         (ulong)m_coordinator.LifecycleCount();

      snapshot.active_lifecycle_count =
         (ulong)m_coordinator.ActiveCount();

      snapshot.closed_lifecycle_count =
         (ulong)m_coordinator.ClosedCount();

      snapshot.archived_lifecycle_count =
         (ulong)m_coordinator.ArchivedCount();

      snapshot.transaction_record_count =
         (ulong)m_coordinator.TransactionRecordCount();

      snapshot.analytics_record_count =
         (ulong)m_coordinator.AnalyticsRecordCount();

      snapshot.observation_count =
         combined_snapshot.observation_count;

      snapshot.registration_attempts =
         m_statistics.registration_attempts;

      snapshot.successful_registrations =
         m_statistics.successful_registrations;

      snapshot.transaction_attempts =
         m_statistics.transaction_attempts;

      snapshot.successful_transactions =
         m_statistics.successful_transactions;

      snapshot.analytics_attempts =
         m_statistics.analytics_attempts;

      snapshot.successful_analytics =
         m_statistics.successful_analytics;

      snapshot.average_registration_latency_microseconds =
         m_statistics.AverageRegistrationLatencyMicroseconds();

      snapshot.average_transaction_latency_microseconds =
         m_statistics.AverageTransactionLatencyMicroseconds();

      snapshot.average_analytics_latency_microseconds =
         m_statistics.AverageAnalyticsLatencyMicroseconds();

      snapshot.configuration_time =
         m_configuration_time;

      snapshot.initialization_time =
         m_initialization_time;

      snapshot.start_time =
         m_start_time;

      snapshot.latest_operation_time =
         m_statistics.latest_operation_time;

      snapshot.snapshot_time =
         current_time;

      snapshot.configured =
         m_configured;

      snapshot.initialized =
         m_initialized;

      snapshot.running =
         m_running;

      snapshot.operational =
         IsOperational();

      snapshot.analytics_synchronized =
         combined_snapshot.synchronized;

      snapshot.reconciliation_required =
         m_health.reconciliation_required;

      snapshot.capital_safety_warning =
         m_health.capital_safety_warning;

      snapshot.health_message =
         m_health.message;

      snapshot.last_error =
         StringLen(m_health.last_error) > 0 ?
         m_health.last_error :
         m_statistics.last_error;

      snapshot.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateTradeLifecycleEngineSnapshot(
            snapshot,
            validation_error))
        {
         snapshot.valid =
            false;

         snapshot.operational =
            false;

         snapshot.capital_safety_warning =
            true;

         snapshot.last_error =
            validation_error;

         m_statistics.cumulative_query_latency_microseconds +=
            CurrentMicroseconds()-
            start_microseconds;

         m_statistics.failed_queries++;

         RecordFailure(
            validation_error);

         error_message =
            validation_error;

         return(false);
        }

      m_latest_snapshot_tick_ms =
         current_tick_ms;

      m_latest_snapshot_time =
         current_time;

      m_statistics.cumulative_query_latency_microseconds +=
         CurrentMicroseconds()-
         start_microseconds;

      m_statistics.successful_queries++;

      RecordSuccess();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset engine after shutdown or before reuse.                   |
   //+------------------------------------------------------------------+
   bool Reset(
      string &error_message)
     {
      error_message =
         "";

      if(m_running)
        {
         error_message =
            "Running Trade Lifecycle Engine cannot be reset.";

         return(false);
        }

      if(m_initialized)
        {
         m_coordinator.Shutdown();
        }

      m_config.SetDefaults();

      ResetRuntimeState();

      m_configuration_time =
         0;

      m_configured =
         false;

      m_state =
         FTS_TRADE_LIFECYCLE_ENGINE_UNINITIALIZED;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return configuration and state values.                         |
   //+------------------------------------------------------------------+
   bool IsConfigured()
     {
      return(m_configured);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool IsRunning()
     {
      return(m_running);
     }

   bool IsOperational()
     {
      return(
         m_initialized &&
         m_running &&
         m_state ==
            FTS_TRADE_LIFECYCLE_ENGINE_RUNNING &&
         m_health.valid &&
         m_health.operational &&
         m_health.health ==
            FTS_TRADE_LIFECYCLE_HEALTH_HEALTHY &&
         !m_health.reconciliation_required &&
         !m_health.capital_safety_warning);
     }

   ENUM_FTS_TRADE_LIFECYCLE_ENGINE_STATE State()
     {
      return(m_state);
     }

   ENUM_FTS_TRADE_LIFECYCLE_HEALTH HealthState()
     {
      return(m_health.health);
     }

   string Symbol()
     {
      return(m_symbol);
     }

   ENUM_TIMEFRAMES Timeframe()
     {
      return(m_timeframe);
     }

   int LifecycleCount()
     {
      if(!m_initialized)
         return(0);

      return(
         m_coordinator.LifecycleCount());
     }

   int ActiveCount()
     {
      if(!m_initialized)
         return(0);

      return(
         m_coordinator.ActiveCount());
     }

   int ClosedCount()
     {
      if(!m_initialized)
         return(0);

      return(
         m_coordinator.ClosedCount());
     }

   int ArchivedCount()
     {
      if(!m_initialized)
         return(0);

      return(
         m_coordinator.ArchivedCount());
     }

   int AnalyticsRecordCount()
     {
      if(!m_initialized)
         return(0);

      return(
         m_coordinator.AnalyticsRecordCount());
     }

   int TransactionRecordCount()
     {
      if(!m_initialized)
         return(0);

      return(
         m_coordinator.TransactionRecordCount());
     }

   //+------------------------------------------------------------------+
   //| Shut down engine safely and idempotently.                      |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(m_state ==
            FTS_TRADE_LIFECYCLE_ENGINE_SHUTDOWN &&
         !m_initialized &&
         !m_running)
        {
         return(true);
        }

      BeginOperation(
         FTS_TRADE_LIFECYCLE_OPERATION_SHUTDOWN);

      if(m_running)
        {
         string stop_error =
            "";

         if(!Stop(
               stop_error))
           {
            error_message =
               stop_error;

            return(false);
           }
        }

      if(m_initialized)
        {
         m_coordinator.Shutdown();
        }

      const datetime current_time =
         FTSTradeLifecycleSafeCurrentTime();

      m_statistics.shutdown_count++;

      m_statistics.shutdown_time =
         current_time;

      m_statistics.latest_operation =
         FTS_TRADE_LIFECYCLE_OPERATION_SHUTDOWN;

      m_statistics.latest_operation_time =
         current_time;

      m_health.Reset();

      m_health.health =
         FTS_TRADE_LIFECYCLE_HEALTH_SHUTDOWN;

      m_health.coordinator_initialized =
         false;

      m_health.analytics_synchronized =
         false;

      m_health.registration_healthy =
         false;

      m_health.transition_healthy =
         false;

      m_health.transaction_healthy =
         false;

      m_health.analytics_healthy =
         false;

      m_health.distribution_healthy =
         false;

      m_health.reconciliation_required =
         false;

      m_health.capital_safety_warning =
         false;

      m_health.operational =
         false;

      m_health.evaluation_time =
         current_time;

      m_health.message =
         "Trade Lifecycle Engine is shut down.";

      m_health.last_error =
         "";

      m_health.valid =
         true;

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_initialization_time =
         0;

      m_start_time =
         0;

      m_latest_snapshot_time =
         0;

      m_latest_observation_tick_ms =
         0;

      m_latest_snapshot_tick_ms =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_state =
         FTS_TRADE_LIFECYCLE_ENGINE_SHUTDOWN;

      return(true);
     }
  };
  
#endif
//+------------------------------------------------------------------+