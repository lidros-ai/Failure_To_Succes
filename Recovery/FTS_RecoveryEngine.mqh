//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_RecoveryEngine.mqh                                  |
//+------------------------------------------------------------------+
#ifndef FTS_RECOVERY_ENGINE_MQH
#define FTS_RECOVERY_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>

#include <Failure_To_Success/Position/FTS_PositionManagementEngine.mqh>
#include <Failure_To_Success/Lifecycle/FTS_TradeLifecycleEngine.mqh>
#include <Failure_To_Success/Portfolio/FTS_PortfolioEngine.mqh>
#include <Failure_To_Success/Core/FTS_PostExecutionRecoveryContract.mqh>

//+------------------------------------------------------------------+
//| Recovery constants.                                              |
//+------------------------------------------------------------------+
#define FTS_MAX_RECOVERY_BROKER_POSITIONS             1000
#define FTS_MAX_RECOVERY_EXPECTED_POSITIONS           1000
#define FTS_MAX_RECOVERY_ITEMS                        2000
#define FTS_MAX_RECOVERY_DECISIONS                    2000
#define FTS_MAX_RECOVERY_DUPLICATES                     128

#define FTS_DEFAULT_RECOVERY_SCAN_INTERVAL_MS          1000
#define FTS_DEFAULT_RECOVERY_VOLUME_TOLERANCE          0.00000001
#define FTS_DEFAULT_RECOVERY_PRICE_TOLERANCE_POINTS    10.0
#define FTS_DEFAULT_RECOVERY_MAX_SCAN_POSITIONS        1000
#define FTS_DEFAULT_RECOVERY_MAX_ATTEMPTS                 3

#define FTS_RECOVERY_NUMERIC_EPSILON                   0.00000001

//+------------------------------------------------------------------+
//| Recovery Engine lifecycle state.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_ENGINE_STATE
  {
   FTS_RECOVERY_ENGINE_UNINITIALIZED = 0,
   FTS_RECOVERY_ENGINE_CONFIGURED,
   FTS_RECOVERY_ENGINE_INITIALIZING,
   FTS_RECOVERY_ENGINE_INITIALIZED,
   FTS_RECOVERY_ENGINE_SCANNING,
   FTS_RECOVERY_ENGINE_ANALYZING,
   FTS_RECOVERY_ENGINE_RECONSTRUCTING,
   FTS_RECOVERY_ENGINE_RECONCILING,
   FTS_RECOVERY_ENGINE_COMPLETED,
   FTS_RECOVERY_ENGINE_STOPPED,
   FTS_RECOVERY_ENGINE_FAILED,
   FTS_RECOVERY_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Aggregate Recovery Engine health.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_HEALTH
  {
   FTS_RECOVERY_HEALTH_UNKNOWN = 0,
   FTS_RECOVERY_HEALTH_HEALTHY,
   FTS_RECOVERY_HEALTH_WARNING,
   FTS_RECOVERY_HEALTH_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_HEALTH_VETOED,
   FTS_RECOVERY_HEALTH_FAILED,
   FTS_RECOVERY_HEALTH_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Recovery operating mode.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_MODE
  {
   FTS_RECOVERY_MODE_NONE = 0,
   FTS_RECOVERY_MODE_VALIDATE_ONLY,
   FTS_RECOVERY_MODE_RECONSTRUCT_INTERNAL_STATE,
   FTS_RECOVERY_MODE_RECONCILE_AND_RECONSTRUCT,
   FTS_RECOVERY_MODE_FAIL_CLOSED
  };

//+------------------------------------------------------------------+
//| Recovery trigger source.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_TRIGGER
  {
   FTS_RECOVERY_TRIGGER_NONE = 0,
   FTS_RECOVERY_TRIGGER_EA_INITIALIZATION,
   FTS_RECOVERY_TRIGGER_TERMINAL_RESTART,
   FTS_RECOVERY_TRIGGER_RECONNECTION,
   FTS_RECOVERY_TRIGGER_TRADE_TRANSACTION,
   FTS_RECOVERY_TRIGGER_TIMER,
   FTS_RECOVERY_TRIGGER_MANUAL_REQUEST,
   FTS_RECOVERY_TRIGGER_STATE_MISMATCH
  };

//+------------------------------------------------------------------+
//| Recovery data source.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_DATA_SOURCE
  {
   FTS_RECOVERY_DATA_NONE = 0,
   FTS_RECOVERY_DATA_BROKER_POSITION,
   FTS_RECOVERY_DATA_POSITION_MANAGEMENT,
   FTS_RECOVERY_DATA_TRADE_LIFECYCLE,
   FTS_RECOVERY_DATA_PORTFOLIO,
   FTS_RECOVERY_DATA_PERSISTED_STATE,
   FTS_RECOVERY_DATA_MANUAL_INJECTION
  };

//+------------------------------------------------------------------+
//| Recovery item classification.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_ITEM_TYPE
  {
   FTS_RECOVERY_ITEM_NONE = 0,
   FTS_RECOVERY_ITEM_BROKER_POSITION,
   FTS_RECOVERY_ITEM_EXPECTED_POSITION,
   FTS_RECOVERY_ITEM_MATCHED_POSITION,
   FTS_RECOVERY_ITEM_UNKNOWN_BROKER_POSITION,
   FTS_RECOVERY_ITEM_MISSING_BROKER_POSITION,
   FTS_RECOVERY_ITEM_DUPLICATE_POSITION,
   FTS_RECOVERY_ITEM_MISMATCHED_POSITION,
   FTS_RECOVERY_ITEM_FOREIGN_POSITION
  };

//+------------------------------------------------------------------+
//| Recovery item processing status.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_ITEM_STATUS
  {
   FTS_RECOVERY_ITEM_STATUS_NONE = 0,
   FTS_RECOVERY_ITEM_STATUS_DISCOVERED,
   FTS_RECOVERY_ITEM_STATUS_VALIDATED,
   FTS_RECOVERY_ITEM_STATUS_MATCHED,
   FTS_RECOVERY_ITEM_STATUS_RECONSTRUCTABLE,
   FTS_RECOVERY_ITEM_STATUS_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_ITEM_STATUS_REJECTED,
   FTS_RECOVERY_ITEM_STATUS_RECOVERED,
   FTS_RECOVERY_ITEM_STATUS_ARCHIVED
  };

//+------------------------------------------------------------------+
//| Identity matching result.                                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_MATCH_RESULT
  {
   FTS_RECOVERY_MATCH_NONE = 0,
   FTS_RECOVERY_MATCH_EXACT,
   FTS_RECOVERY_MATCH_TICKET_ONLY,
   FTS_RECOVERY_MATCH_SYMBOL_MAGIC_DIRECTION,
   FTS_RECOVERY_MATCH_PARTIAL,
   FTS_RECOVERY_MATCH_DUPLICATE,
   FTS_RECOVERY_MATCH_CONFLICT,
   FTS_RECOVERY_MATCH_NOT_FOUND
  };

//+------------------------------------------------------------------+
//| Recovery discrepancy reason.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_REASON
  {
   FTS_RECOVERY_REASON_NONE = 0,
   FTS_RECOVERY_REASON_EXACT_MATCH,
   FTS_RECOVERY_REASON_UNKNOWN_BROKER_POSITION,
   FTS_RECOVERY_REASON_MISSING_BROKER_POSITION,
   FTS_RECOVERY_REASON_DUPLICATE_BROKER_TICKET,
   FTS_RECOVERY_REASON_DUPLICATE_INTERNAL_ID,
   FTS_RECOVERY_REASON_SYMBOL_MISMATCH,
   FTS_RECOVERY_REASON_DIRECTION_MISMATCH,
   FTS_RECOVERY_REASON_MAGIC_MISMATCH,
   FTS_RECOVERY_REASON_VOLUME_MISMATCH,
   FTS_RECOVERY_REASON_PRICE_MISMATCH,
   FTS_RECOVERY_REASON_STOP_LOSS_MISMATCH,
   FTS_RECOVERY_REASON_TAKE_PROFIT_MISMATCH,
   FTS_RECOVERY_REASON_INVALID_BROKER_STATE,
   FTS_RECOVERY_REASON_INVALID_INTERNAL_STATE,
   FTS_RECOVERY_REASON_FOREIGN_EXPOSURE,
   FTS_RECOVERY_REASON_CONNECTION_UNAVAILABLE,
   FTS_RECOVERY_REASON_TRADE_PERMISSION_DISABLED,
   FTS_RECOVERY_REASON_COMPONENT_UNAVAILABLE,
   FTS_RECOVERY_REASON_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Recovery decision classification.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_DECISION
  {
   FTS_RECOVERY_DECISION_NONE = 0,
   FTS_RECOVERY_DECISION_ACCEPT_EXISTING_STATE,
   FTS_RECOVERY_DECISION_RECONSTRUCT_POSITION,
   FTS_RECOVERY_DECISION_UPDATE_INTERNAL_STATE,
   FTS_RECOVERY_DECISION_MARK_RECONCILIATION,
   FTS_RECOVERY_DECISION_IGNORE_FOREIGN_POSITION,
   FTS_RECOVERY_DECISION_REJECT_DUPLICATE,
   FTS_RECOVERY_DECISION_FAIL_CLOSED,
   FTS_RECOVERY_DECISION_ABORT_RECOVERY
  };

//+------------------------------------------------------------------+
//| Recovery operation result.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_RESULT
  {
   FTS_RECOVERY_RESULT_NONE = 0,
   FTS_RECOVERY_RESULT_COMPLETED,
   FTS_RECOVERY_RESULT_COMPLETED_WITH_WARNING,
   FTS_RECOVERY_RESULT_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_RESULT_VETOED,
   FTS_RECOVERY_RESULT_INVALID_CONFIGURATION,
   FTS_RECOVERY_RESULT_BROKER_SCAN_FAILED,
   FTS_RECOVERY_RESULT_INTERNAL_SCAN_FAILED,
   FTS_RECOVERY_RESULT_MATCHING_FAILED,
   FTS_RECOVERY_RESULT_RECONSTRUCTION_FAILED,
   FTS_RECOVERY_RESULT_VALIDATION_FAILED,
   FTS_RECOVERY_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Return a safe Recovery Engine timestamp.                         |
//+------------------------------------------------------------------+
datetime FTSRecoverySafeCurrentTime()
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
//| Return a safe percentage.                                        |
//+------------------------------------------------------------------+
double FTSRecoverySafePercent(
   const double numerator,
   const double denominator)
  {
   if(!MathIsValidNumber(numerator) ||
      !MathIsValidNumber(denominator) ||
      MathAbs(denominator) <=
         FTS_RECOVERY_NUMERIC_EPSILON)
      return(0.0);

   return(
      numerator/
      denominator*
      100.0);
  }

//+------------------------------------------------------------------+
//| Convert Recovery Engine state to text.                           |
//+------------------------------------------------------------------+
string FTSRecoveryEngineStateToString(
   const ENUM_FTS_RECOVERY_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_RECOVERY_ENGINE_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_RECOVERY_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_RECOVERY_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_RECOVERY_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_RECOVERY_ENGINE_SCANNING:
         return("SCANNING");

      case FTS_RECOVERY_ENGINE_ANALYZING:
         return("ANALYZING");

      case FTS_RECOVERY_ENGINE_RECONSTRUCTING:
         return("RECONSTRUCTING");

      case FTS_RECOVERY_ENGINE_RECONCILING:
         return("RECONCILING");

      case FTS_RECOVERY_ENGINE_COMPLETED:
         return("COMPLETED");

      case FTS_RECOVERY_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_RECOVERY_ENGINE_FAILED:
         return("FAILED");

      case FTS_RECOVERY_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Recovery health to text.                                 |
//+------------------------------------------------------------------+
string FTSRecoveryHealthToString(
   const ENUM_FTS_RECOVERY_HEALTH health)
  {
   switch(health)
     {
      case FTS_RECOVERY_HEALTH_UNKNOWN:
         return("UNKNOWN");

      case FTS_RECOVERY_HEALTH_HEALTHY:
         return("HEALTHY");

      case FTS_RECOVERY_HEALTH_WARNING:
         return("WARNING");

      case FTS_RECOVERY_HEALTH_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_RECOVERY_HEALTH_VETOED:
         return("VETOED");

      case FTS_RECOVERY_HEALTH_FAILED:
         return("FAILED");

      case FTS_RECOVERY_HEALTH_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Recovery mode to text.                                   |
//+------------------------------------------------------------------+
string FTSRecoveryModeToString(
   const ENUM_FTS_RECOVERY_MODE mode)
  {
   switch(mode)
     {
      case FTS_RECOVERY_MODE_NONE:
         return("NONE");

      case FTS_RECOVERY_MODE_VALIDATE_ONLY:
         return("VALIDATE_ONLY");

      case FTS_RECOVERY_MODE_RECONSTRUCT_INTERNAL_STATE:
         return("RECONSTRUCT_INTERNAL_STATE");

      case FTS_RECOVERY_MODE_RECONCILE_AND_RECONSTRUCT:
         return("RECONCILE_AND_RECONSTRUCT");

      case FTS_RECOVERY_MODE_FAIL_CLOSED:
         return("FAIL_CLOSED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Recovery item status to text.                            |
//+------------------------------------------------------------------+
string FTSRecoveryItemStatusToString(
   const ENUM_FTS_RECOVERY_ITEM_STATUS status)
  {
   switch(status)
     {
      case FTS_RECOVERY_ITEM_STATUS_NONE:
         return("NONE");

      case FTS_RECOVERY_ITEM_STATUS_DISCOVERED:
         return("DISCOVERED");

      case FTS_RECOVERY_ITEM_STATUS_VALIDATED:
         return("VALIDATED");

      case FTS_RECOVERY_ITEM_STATUS_MATCHED:
         return("MATCHED");

      case FTS_RECOVERY_ITEM_STATUS_RECONSTRUCTABLE:
         return("RECONSTRUCTABLE");

      case FTS_RECOVERY_ITEM_STATUS_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_RECOVERY_ITEM_STATUS_REJECTED:
         return("REJECTED");

      case FTS_RECOVERY_ITEM_STATUS_RECOVERED:
         return("RECOVERED");

      case FTS_RECOVERY_ITEM_STATUS_ARCHIVED:
         return("ARCHIVED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Recovery decision to text.                               |
//+------------------------------------------------------------------+
string FTSRecoveryDecisionToString(
   const ENUM_FTS_RECOVERY_DECISION decision)
  {
   switch(decision)
     {
      case FTS_RECOVERY_DECISION_NONE:
         return("NONE");

      case FTS_RECOVERY_DECISION_ACCEPT_EXISTING_STATE:
         return("ACCEPT_EXISTING_STATE");

      case FTS_RECOVERY_DECISION_RECONSTRUCT_POSITION:
         return("RECONSTRUCT_POSITION");

      case FTS_RECOVERY_DECISION_UPDATE_INTERNAL_STATE:
         return("UPDATE_INTERNAL_STATE");

      case FTS_RECOVERY_DECISION_MARK_RECONCILIATION:
         return("MARK_RECONCILIATION");

      case FTS_RECOVERY_DECISION_IGNORE_FOREIGN_POSITION:
         return("IGNORE_FOREIGN_POSITION");

      case FTS_RECOVERY_DECISION_REJECT_DUPLICATE:
         return("REJECT_DUPLICATE");

      case FTS_RECOVERY_DECISION_FAIL_CLOSED:
         return("FAIL_CLOSED");

      case FTS_RECOVERY_DECISION_ABORT_RECOVERY:
         return("ABORT_RECOVERY");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Recovery reason to text.                                 |
//+------------------------------------------------------------------+
string FTSRecoveryReasonToString(
   const ENUM_FTS_RECOVERY_REASON reason)
  {
   switch(reason)
     {
      case FTS_RECOVERY_REASON_NONE:
         return("NONE");

      case FTS_RECOVERY_REASON_EXACT_MATCH:
         return("EXACT_MATCH");

      case FTS_RECOVERY_REASON_UNKNOWN_BROKER_POSITION:
         return("UNKNOWN_BROKER_POSITION");

      case FTS_RECOVERY_REASON_MISSING_BROKER_POSITION:
         return("MISSING_BROKER_POSITION");

      case FTS_RECOVERY_REASON_DUPLICATE_BROKER_TICKET:
         return("DUPLICATE_BROKER_TICKET");

      case FTS_RECOVERY_REASON_DUPLICATE_INTERNAL_ID:
         return("DUPLICATE_INTERNAL_ID");

      case FTS_RECOVERY_REASON_SYMBOL_MISMATCH:
         return("SYMBOL_MISMATCH");

      case FTS_RECOVERY_REASON_DIRECTION_MISMATCH:
         return("DIRECTION_MISMATCH");

      case FTS_RECOVERY_REASON_MAGIC_MISMATCH:
         return("MAGIC_MISMATCH");

      case FTS_RECOVERY_REASON_VOLUME_MISMATCH:
         return("VOLUME_MISMATCH");

      case FTS_RECOVERY_REASON_PRICE_MISMATCH:
         return("PRICE_MISMATCH");

      case FTS_RECOVERY_REASON_STOP_LOSS_MISMATCH:
         return("STOP_LOSS_MISMATCH");

      case FTS_RECOVERY_REASON_TAKE_PROFIT_MISMATCH:
         return("TAKE_PROFIT_MISMATCH");

      case FTS_RECOVERY_REASON_INVALID_BROKER_STATE:
         return("INVALID_BROKER_STATE");

      case FTS_RECOVERY_REASON_INVALID_INTERNAL_STATE:
         return("INVALID_INTERNAL_STATE");

      case FTS_RECOVERY_REASON_FOREIGN_EXPOSURE:
         return("FOREIGN_EXPOSURE");

      case FTS_RECOVERY_REASON_CONNECTION_UNAVAILABLE:
         return("CONNECTION_UNAVAILABLE");

      case FTS_RECOVERY_REASON_TRADE_PERMISSION_DISABLED:
         return("TRADE_PERMISSION_DISABLED");

      case FTS_RECOVERY_REASON_COMPONENT_UNAVAILABLE:
         return("COMPONENT_UNAVAILABLE");

      case FTS_RECOVERY_REASON_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Recovery Engine configuration.                                   |
//+------------------------------------------------------------------+
struct SFTSRecoveryConfig
  {
   ulong magic_number;

   ENUM_FTS_RECOVERY_MODE recovery_mode;

   int maximum_broker_positions;
   int maximum_expected_positions;
   int maximum_recovery_items;
   int maximum_recovery_attempts;

   uint scan_interval_milliseconds;

   double volume_tolerance;
   double price_tolerance_points;

   bool enforce_magic_match;
   bool include_manual_positions;
   bool include_foreign_ea_positions;
   bool include_pending_orders;

   bool recover_position_management_state;
   bool recover_lifecycle_state;
   bool recover_portfolio_state;

   bool fail_on_unknown_fts_position;
   bool fail_on_missing_fts_position;
   bool fail_on_duplicate_ticket;
   bool fail_on_duplicate_internal_id;
   bool fail_on_symbol_mismatch;
   bool fail_on_direction_mismatch;
   bool fail_on_magic_mismatch;
   bool fail_on_volume_mismatch;
   bool fail_on_invalid_component_state;

   bool require_terminal_connection;
   bool require_trade_permission;

   bool publish_events;
   bool log_successes;
   bool log_warnings;
   bool log_failures;

   void SetDefaults()
     {
      magic_number =
         21000001;

      recovery_mode =
         FTS_RECOVERY_MODE_RECONCILE_AND_RECONSTRUCT;

      maximum_broker_positions =
         FTS_DEFAULT_RECOVERY_MAX_SCAN_POSITIONS;

      maximum_expected_positions =
         FTS_MAX_RECOVERY_EXPECTED_POSITIONS;

      maximum_recovery_items =
         FTS_MAX_RECOVERY_ITEMS;

      maximum_recovery_attempts =
         FTS_DEFAULT_RECOVERY_MAX_ATTEMPTS;

      scan_interval_milliseconds =
         FTS_DEFAULT_RECOVERY_SCAN_INTERVAL_MS;

      volume_tolerance =
         FTS_DEFAULT_RECOVERY_VOLUME_TOLERANCE;

      price_tolerance_points =
         FTS_DEFAULT_RECOVERY_PRICE_TOLERANCE_POINTS;

      enforce_magic_match =
         true;

      include_manual_positions =
         false;

      include_foreign_ea_positions =
         false;

      include_pending_orders =
         false;

      recover_position_management_state =
         true;

      recover_lifecycle_state =
         true;

      recover_portfolio_state =
         true;

      fail_on_unknown_fts_position =
         true;

      fail_on_missing_fts_position =
         true;

      fail_on_duplicate_ticket =
         true;

      fail_on_duplicate_internal_id =
         true;

      fail_on_symbol_mismatch =
         true;

      fail_on_direction_mismatch =
         true;

      fail_on_magic_mismatch =
         true;

      fail_on_volume_mismatch =
         true;

      fail_on_invalid_component_state =
         true;

      require_terminal_connection =
         true;

      require_trade_permission =
         true;

      publish_events =
         true;

      log_successes =
         true;

      log_warnings =
         true;

      log_failures =
         true;
     }

   bool Validate(
      string &error_message)
     {
      error_message =
         "";

      if(magic_number == 0)
        {
         error_message =
            "Recovery magic number cannot be zero.";

         return(false);
        }

      if(recovery_mode <=
            FTS_RECOVERY_MODE_NONE ||
         recovery_mode >
            FTS_RECOVERY_MODE_FAIL_CLOSED)
        {
         error_message =
            "Recovery mode is invalid.";

         return(false);
        }

      if(maximum_broker_positions < 1 ||
         maximum_broker_positions >
            FTS_MAX_RECOVERY_BROKER_POSITIONS)
        {
         error_message =
            StringFormat(
               "Maximum broker positions must be between 1 and %d.",
               FTS_MAX_RECOVERY_BROKER_POSITIONS);

         return(false);
        }

      if(maximum_expected_positions < 1 ||
         maximum_expected_positions >
            FTS_MAX_RECOVERY_EXPECTED_POSITIONS)
        {
         error_message =
            StringFormat(
               "Maximum expected positions must be between 1 and %d.",
               FTS_MAX_RECOVERY_EXPECTED_POSITIONS);

         return(false);
        }

      if(maximum_recovery_items < 1 ||
         maximum_recovery_items >
            FTS_MAX_RECOVERY_ITEMS)
        {
         error_message =
            StringFormat(
               "Maximum recovery items must be between 1 and %d.",
               FTS_MAX_RECOVERY_ITEMS);

         return(false);
        }

      if(maximum_recovery_attempts < 1 ||
         maximum_recovery_attempts > 100)
        {
         error_message =
            "Maximum Recovery attempts must be between 1 and 100.";

         return(false);
        }

      if(scan_interval_milliseconds < 1 ||
         scan_interval_milliseconds > 60000)
        {
         error_message =
            "Recovery scan interval must be between 1 and 60000 milliseconds.";

         return(false);
        }

      if(!MathIsValidNumber(volume_tolerance) ||
         volume_tolerance < 0.0 ||
         volume_tolerance > 1.0)
        {
         error_message =
            "Recovery volume tolerance is invalid.";

         return(false);
        }

      if(!MathIsValidNumber(price_tolerance_points) ||
         price_tolerance_points < 0.0 ||
         price_tolerance_points > 100000.0)
        {
         error_message =
            "Recovery price tolerance is invalid.";

         return(false);
        }

      if(!recover_position_management_state &&
         !recover_lifecycle_state &&
         !recover_portfolio_state)
        {
         error_message =
            "At least one internal state component must be recoverable.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Canonical broker-position snapshot.                              |
//+------------------------------------------------------------------+
struct SFTSRecoveryBrokerPosition
  {
   ulong discovery_id;
   ulong position_ticket;
   ulong identifier;

   string symbol;

   ENUM_POSITION_TYPE broker_position_type;
   ENUM_FTS_POSITION_DIRECTION direction;

   long magic_number;

   double volume;
   double price_open;
   double price_current;
   double stop_loss;
   double take_profit;
   double profit;
   double swap;

   datetime open_time;
   datetime update_time;
   datetime discovery_time;

   bool fts_owned;
   bool manual_position;
   bool foreign_ea_position;
   bool selected_from_broker;
   bool valid;

   string comment;
   string error_message;

   void Reset()
     {
      discovery_id =
         0;

      position_ticket =
         0;

      identifier =
         0;

      symbol =
         "";

      broker_position_type =
         POSITION_TYPE_BUY;

      direction =
         FTS_POSITION_DIRECTION_NONE;

      magic_number =
         0;

      volume =
         0.0;

      price_open =
         0.0;

      price_current =
         0.0;

      stop_loss =
         0.0;

      take_profit =
         0.0;

      profit =
         0.0;

      swap =
         0.0;

      open_time =
         0;

      update_time =
         0;

      discovery_time =
         0;

      fts_owned =
         false;

      manual_position =
         false;

      foreign_ea_position =
         false;

      selected_from_broker =
         false;

      valid =
         false;

      comment =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Expected internal-position reference.                            |
//+------------------------------------------------------------------+
struct SFTSRecoveryExpectedPosition
  {
   ulong expected_id;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong portfolio_position_id;
   ulong execution_record_id;
   ulong position_ticket;

   string symbol;

   ENUM_FTS_POSITION_DIRECTION direction;
   ENUM_FTS_RECOVERY_DATA_SOURCE source;

   long magic_number;

   double initial_volume;
   double expected_volume;
   double entry_price;
   double stop_loss;
   double take_profit;

   datetime open_time;
   datetime latest_update_time;
   datetime capture_time;

   bool expected_active;
   bool broker_confirmation_expected;
   bool reconciliation_required;
   bool valid;

   string summary;
   string error_message;

   void Reset()
     {
      expected_id =
         0;

      managed_position_id =
         0;

      lifecycle_id =
         0;

      portfolio_position_id =
         0;

      execution_record_id =
         0;

      position_ticket =
         0;

      symbol =
         "";

      direction =
         FTS_POSITION_DIRECTION_NONE;

      source =
         FTS_RECOVERY_DATA_NONE;

      magic_number =
         0;

      initial_volume =
         0.0;

      expected_volume =
         0.0;

      entry_price =
         0.0;

      stop_loss =
         0.0;

      take_profit =
         0.0;

      open_time =
         0;

      latest_update_time =
         0;

      capture_time =
         0;

      expected_active =
         false;

      broker_confirmation_expected =
         false;

      reconciliation_required =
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
//| Canonical Recovery analysis item.                                |
//+------------------------------------------------------------------+
struct SFTSRecoveryItem
  {
   ulong recovery_item_id;
   ulong broker_discovery_id;
   ulong expected_id;

   ulong position_ticket;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong portfolio_position_id;

   string symbol;

   ENUM_FTS_RECOVERY_ITEM_TYPE item_type;
   ENUM_FTS_RECOVERY_ITEM_STATUS status;
   ENUM_FTS_RECOVERY_MATCH_RESULT match_result;
   ENUM_FTS_RECOVERY_REASON reason;

   ENUM_FTS_POSITION_DIRECTION broker_direction;
   ENUM_FTS_POSITION_DIRECTION expected_direction;

   long broker_magic_number;
   long expected_magic_number;

   double broker_volume;
   double expected_volume;
   double volume_difference;

   double broker_open_price;
   double expected_open_price;
   double price_difference_points;

   datetime discovery_time;
   datetime analysis_time;
   datetime resolution_time;

   bool exact_match;
   bool duplicate;
   bool foreign_exposure;
   bool reconstructable;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool resolved;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      recovery_item_id =
         0;

      broker_discovery_id =
         0;

      expected_id =
         0;

      position_ticket =
         0;

      managed_position_id =
         0;

      lifecycle_id =
         0;

      portfolio_position_id =
         0;

      symbol =
         "";

      item_type =
         FTS_RECOVERY_ITEM_NONE;

      status =
         FTS_RECOVERY_ITEM_STATUS_NONE;

      match_result =
         FTS_RECOVERY_MATCH_NONE;

      reason =
         FTS_RECOVERY_REASON_NONE;

      broker_direction =
         FTS_POSITION_DIRECTION_NONE;

      expected_direction =
         FTS_POSITION_DIRECTION_NONE;

      broker_magic_number =
         0;

      expected_magic_number =
         0;

      broker_volume =
         0.0;

      expected_volume =
         0.0;

      volume_difference =
         0.0;

      broker_open_price =
         0.0;

      expected_open_price =
         0.0;

      price_difference_points =
         0.0;

      discovery_time =
         0;

      analysis_time =
         0;

      resolution_time =
         0;

      exact_match =
         false;

      duplicate =
         false;

      foreign_exposure =
         false;

      reconstructable =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      resolved =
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
//| Immutable Recovery decision record.                              |
//+------------------------------------------------------------------+
struct SFTSRecoveryDecisionRecord
  {
   ulong decision_id;
   ulong recovery_item_id;
   ulong position_ticket;

   ENUM_FTS_RECOVERY_DECISION decision;
   ENUM_FTS_RECOVERY_REASON reason;

   datetime decision_time;

   int attempt_number;

   bool approved_for_reconstruction;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool completed;
   bool successful;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      decision_id =
         0;

      recovery_item_id =
         0;

      position_ticket =
         0;

      decision =
         FTS_RECOVERY_DECISION_NONE;

      reason =
         FTS_RECOVERY_REASON_NONE;

      decision_time =
         0;

      attempt_number =
         0;

      approved_for_reconstruction =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      completed =
         false;

      successful =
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
//| Recovery Engine operational statistics.                          |
//+------------------------------------------------------------------+
struct SFTSRecoveryStatistics
  {
   ulong initialization_attempts;
   ulong successful_initializations;
   ulong failed_initializations;

   ulong scan_attempts;
   ulong successful_scans;
   ulong failed_scans;

   ulong broker_positions_discovered;
   ulong expected_positions_loaded;
   ulong recovery_items_created;

   ulong exact_matches;
   ulong partial_matches;
   ulong unknown_broker_positions;
   ulong missing_broker_positions;
   ulong duplicate_tickets;
   ulong duplicate_internal_ids;
   ulong foreign_positions;
   ulong mismatched_positions;

   ulong reconstruction_attempts;
   ulong successful_reconstructions;
   ulong failed_reconstructions;

   ulong reconciliation_requests;
   ulong capital_safety_vetoes;
   ulong internal_failures;

   ulong peak_broker_position_count;
   ulong peak_expected_position_count;
   ulong peak_recovery_item_count;

   ulong cumulative_scan_microseconds;
   ulong maximum_scan_microseconds;

   ulong cumulative_analysis_microseconds;
   ulong maximum_analysis_microseconds;

   datetime initialization_time;
   datetime latest_scan_time;
   datetime latest_success_time;
   datetime latest_reconstruction_time;
   datetime latest_reconciliation_time;
   datetime latest_veto_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      initialization_attempts =
         0;

      successful_initializations =
         0;

      failed_initializations =
         0;

      scan_attempts =
         0;

      successful_scans =
         0;

      failed_scans =
         0;

      broker_positions_discovered =
         0;

      expected_positions_loaded =
         0;

      recovery_items_created =
         0;

      exact_matches =
         0;

      partial_matches =
         0;

      unknown_broker_positions =
         0;

      missing_broker_positions =
         0;

      duplicate_tickets =
         0;

      duplicate_internal_ids =
         0;

      foreign_positions =
         0;

      mismatched_positions =
         0;

      reconstruction_attempts =
         0;

      successful_reconstructions =
         0;

      failed_reconstructions =
         0;

      reconciliation_requests =
         0;

      capital_safety_vetoes =
         0;

      internal_failures =
         0;

      peak_broker_position_count =
         0;

      peak_expected_position_count =
         0;

      peak_recovery_item_count =
         0;

      cumulative_scan_microseconds =
         0;

      maximum_scan_microseconds =
         0;

      cumulative_analysis_microseconds =
         0;

      maximum_analysis_microseconds =
         0;

      initialization_time =
         0;

      latest_scan_time =
         0;

      latest_success_time =
         0;

      latest_reconstruction_time =
         0;

      latest_reconciliation_time =
         0;

      latest_veto_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }

   double ScanSuccessRatePercent()
     {
      if(scan_attempts == 0)
         return(0.0);

      return(
         (double)successful_scans/
         (double)scan_attempts*
         100.0);
     }

   double ReconstructionSuccessRatePercent()
     {
      if(reconstruction_attempts == 0)
         return(0.0);

      return(
         (double)successful_reconstructions/
         (double)reconstruction_attempts*
         100.0);
     }

   double AverageScanMicroseconds()
     {
      if(scan_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_scan_microseconds/
         (double)scan_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Recovery Engine aggregate health.                                |
//+------------------------------------------------------------------+
struct SFTSRecoveryHealth
  {
   ENUM_FTS_RECOVERY_HEALTH health;

   bool broker_state_available;
   bool expected_state_available;
   bool broker_state_valid;
   bool expected_state_valid;
   bool matching_complete;
   bool reconstruction_complete;

   bool unknown_fts_position_detected;
   bool missing_fts_position_detected;
   bool duplicate_detected;
   bool mismatch_detected;
   bool foreign_exposure_detected;
   bool reconciliation_required;
   bool capital_safety_veto;

   bool operational;
   bool valid;

   datetime evaluation_time;

   string message;
   string last_error;

   void Reset()
     {
      health =
         FTS_RECOVERY_HEALTH_UNKNOWN;

      broker_state_available =
         false;

      expected_state_available =
         false;

      broker_state_valid =
         false;

      expected_state_valid =
         false;

      matching_complete =
         false;

      reconstruction_complete =
         false;

      unknown_fts_position_detected =
         false;

      missing_fts_position_detected =
         false;

      duplicate_detected =
         false;

      mismatch_detected =
         false;

      foreign_exposure_detected =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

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
//| Public Recovery Engine snapshot.                                 |
//+------------------------------------------------------------------+
struct SFTSRecoverySnapshot
  {
   ENUM_FTS_RECOVERY_ENGINE_STATE engine_state;
   ENUM_FTS_RECOVERY_HEALTH health;
   ENUM_FTS_RECOVERY_MODE recovery_mode;
   ENUM_FTS_RECOVERY_RESULT latest_result;

   int broker_position_count;
   int expected_position_count;
   int recovery_item_count;
   int decision_count;

   int exact_match_count;
   int reconciliation_count;
   int unresolved_count;
   int duplicate_count;
   int unknown_position_count;
   int missing_position_count;

   datetime configuration_time;
   datetime initialization_time;
   datetime latest_scan_time;
   datetime latest_completion_time;
   datetime snapshot_time;

   bool configured;
   bool initialized;
   bool running;
   bool scan_complete;
   bool analysis_complete;
   bool reconstruction_complete;
   bool synchronized;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool operational;
   bool valid;

   string health_message;
   string last_error;

   void Reset()
     {
      engine_state =
         FTS_RECOVERY_ENGINE_UNINITIALIZED;

      health =
         FTS_RECOVERY_HEALTH_UNKNOWN;

      recovery_mode =
         FTS_RECOVERY_MODE_NONE;

      latest_result =
         FTS_RECOVERY_RESULT_NONE;

      broker_position_count =
         0;

      expected_position_count =
         0;

      recovery_item_count =
         0;

      decision_count =
         0;

      exact_match_count =
         0;

      reconciliation_count =
         0;

      unresolved_count =
         0;

      duplicate_count =
         0;

      unknown_position_count =
         0;

      missing_position_count =
         0;

      configuration_time =
         0;

      initialization_time =
         0;

      latest_scan_time =
         0;

      latest_completion_time =
         0;

      snapshot_time =
         0;

      configured =
         false;

      initialized =
         false;

      running =
         false;

      scan_complete =
         false;

      analysis_complete =
         false;

      reconstruction_complete =
         false;

      synchronized =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      operational =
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
//| Validate Recovery configuration.                                 |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryConfig(
   SFTSRecoveryConfig &configuration,
   string             &error_message)
  {
   return(
      configuration.Validate(
         error_message));
  }

//+------------------------------------------------------------------+
//| Validate broker-position snapshot.                               |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryBrokerPosition(
   SFTSRecoveryBrokerPosition &position,
   string                     &error_message)
  {
   error_message =
      "";

   if(!position.valid)
     {
      error_message =
         "Recovery broker position is not marked valid.";

      return(false);
     }

   if(position.discovery_id == 0 ||
      position.position_ticket == 0 ||
      StringLen(position.symbol) == 0)
     {
      error_message =
         "Recovery broker-position identity is invalid.";

      return(false);
     }

   if(position.direction !=
         FTS_POSITION_DIRECTION_BUY &&
      position.direction !=
         FTS_POSITION_DIRECTION_SELL)
     {
      error_message =
         "Recovery broker-position direction is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(position.volume) ||
      !MathIsValidNumber(position.price_open) ||
      !MathIsValidNumber(position.price_current) ||
      !MathIsValidNumber(position.stop_loss) ||
      !MathIsValidNumber(position.take_profit) ||
      !MathIsValidNumber(position.profit) ||
      !MathIsValidNumber(position.swap))
     {
      error_message =
         "Recovery broker position contains invalid numeric values.";

      return(false);
     }

   if(position.volume <= 0.0 ||
      position.price_open <= 0.0 ||
      position.price_current <= 0.0)
     {
      error_message =
         "Recovery broker position volume or prices are invalid.";

      return(false);
     }

   if(position.open_time <= 0 ||
      position.discovery_time <= 0)
     {
      error_message =
         "Recovery broker-position timestamps are invalid.";

      return(false);
     }

   if(!position.selected_from_broker)
     {
      error_message =
         "Recovery broker position lacks broker-selection confirmation.";

      return(false);
     }

   if(position.manual_position &&
      position.foreign_ea_position)
     {
      error_message =
         "Recovery broker position cannot be manual and foreign-EA simultaneously.";

      return(false);
     }

   if(position.fts_owned &&
      (position.manual_position ||
       position.foreign_ea_position))
     {
      error_message =
         "FTS-owned Recovery position has conflicting ownership classification.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate expected internal-position reference.                   |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryExpectedPosition(
   SFTSRecoveryExpectedPosition &position,
   string                       &error_message)
  {
   error_message =
      "";

   if(!position.valid)
     {
      error_message =
         "Expected Recovery position is not marked valid.";

      return(false);
     }

   if(position.expected_id == 0 ||
      StringLen(position.symbol) == 0)
     {
      error_message =
         "Expected Recovery-position identity is invalid.";

      return(false);
     }

   if(position.managed_position_id == 0 &&
      position.lifecycle_id == 0 &&
      position.portfolio_position_id == 0 &&
      position.execution_record_id == 0)
     {
      error_message =
         "Expected Recovery position lacks internal identity.";

      return(false);
     }

   if(position.direction !=
         FTS_POSITION_DIRECTION_BUY &&
      position.direction !=
         FTS_POSITION_DIRECTION_SELL)
     {
      error_message =
         "Expected Recovery-position direction is invalid.";

      return(false);
     }

   if(position.source <=
         FTS_RECOVERY_DATA_NONE ||
      position.source >
         FTS_RECOVERY_DATA_MANUAL_INJECTION)
     {
      error_message =
         "Expected Recovery-position source is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(position.initial_volume) ||
      !MathIsValidNumber(position.expected_volume) ||
      !MathIsValidNumber(position.entry_price) ||
      !MathIsValidNumber(position.stop_loss) ||
      !MathIsValidNumber(position.take_profit))
     {
      error_message =
         "Expected Recovery position contains invalid numeric values.";

      return(false);
     }

   if(position.initial_volume <= 0.0 ||
      position.expected_volume < 0.0 ||
      position.expected_volume >
         position.initial_volume+
         FTS_RECOVERY_NUMERIC_EPSILON ||
      position.entry_price <= 0.0)
     {
      error_message =
         "Expected Recovery position volume or entry price is invalid.";

      return(false);
     }

   if(position.expected_active &&
      position.expected_volume <=
         FTS_RECOVERY_NUMERIC_EPSILON)
     {
      error_message =
         "Active expected Recovery position has zero volume.";

      return(false);
     }

   if(position.capture_time <= 0 ||
      position.latest_update_time <= 0)
     {
      error_message =
         "Expected Recovery-position timestamps are invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Recovery analysis item.                                 |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryItem(
   SFTSRecoveryItem &item,
   string           &error_message)
  {
   error_message =
      "";

   if(!item.valid)
     {
      error_message =
         "Recovery item is not marked valid.";

      return(false);
     }

   if(item.recovery_item_id == 0 ||
      item.analysis_time <= 0)
     {
      error_message =
         "Recovery item identity is invalid.";

      return(false);
     }

   if(item.item_type <=
         FTS_RECOVERY_ITEM_NONE ||
      item.item_type >
         FTS_RECOVERY_ITEM_FOREIGN_POSITION)
     {
      error_message =
         "Recovery item type is invalid.";

      return(false);
     }

   if(item.status <=
         FTS_RECOVERY_ITEM_STATUS_NONE ||
      item.status >
         FTS_RECOVERY_ITEM_STATUS_ARCHIVED)
     {
      error_message =
         "Recovery item status is invalid.";

      return(false);
     }

   if(item.match_result <=
         FTS_RECOVERY_MATCH_NONE ||
      item.match_result >
         FTS_RECOVERY_MATCH_NOT_FOUND)
     {
      error_message =
         "Recovery item match result is invalid.";

      return(false);
     }

   if(item.reason <=
         FTS_RECOVERY_REASON_NONE ||
      item.reason >
         FTS_RECOVERY_REASON_INTERNAL_ERROR)
     {
      error_message =
         "Recovery item reason is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(item.broker_volume) ||
      !MathIsValidNumber(item.expected_volume) ||
      !MathIsValidNumber(item.volume_difference) ||
      !MathIsValidNumber(item.broker_open_price) ||
      !MathIsValidNumber(item.expected_open_price) ||
      !MathIsValidNumber(item.price_difference_points))
     {
      error_message =
         "Recovery item contains invalid numeric values.";

      return(false);
     }

   if(item.broker_volume < 0.0 ||
      item.expected_volume < 0.0 ||
      item.volume_difference < 0.0 ||
      item.price_difference_points < 0.0)
     {
      error_message =
         "Recovery item difference values cannot be negative.";

      return(false);
     }

   if(item.exact_match)
     {
      if(item.match_result !=
            FTS_RECOVERY_MATCH_EXACT ||
         item.reason !=
            FTS_RECOVERY_REASON_EXACT_MATCH ||
         item.reconciliation_required ||
         item.capital_safety_veto)
        {
         error_message =
            "Exact-match Recovery item is internally inconsistent.";

         return(false);
        }
     }

   if(item.duplicate &&
      item.match_result !=
         FTS_RECOVERY_MATCH_DUPLICATE)
     {
      error_message =
         "Duplicate Recovery item lacks duplicate match result.";

      return(false);
     }

   if(item.reconciliation_required &&
      !item.capital_safety_veto)
     {
      error_message =
         "Recovery reconciliation item lacks capital-safety veto.";

      return(false);
     }

   if(item.resolved &&
      item.resolution_time <= 0)
     {
      error_message =
         "Resolved Recovery item lacks resolution time.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate immutable Recovery decision.                            |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryDecisionRecord(
   SFTSRecoveryDecisionRecord &decision,
   string                     &error_message)
  {
   error_message =
      "";

   if(!decision.valid)
     {
      error_message =
         "Recovery decision is not marked valid.";

      return(false);
     }

   if(decision.decision_id == 0 ||
      decision.recovery_item_id == 0 ||
      decision.decision_time <= 0)
     {
      error_message =
         "Recovery decision identity is invalid.";

      return(false);
     }

   if(decision.decision <=
         FTS_RECOVERY_DECISION_NONE ||
      decision.decision >
         FTS_RECOVERY_DECISION_ABORT_RECOVERY)
     {
      error_message =
         "Recovery decision classification is invalid.";

      return(false);
     }

   if(decision.reason <=
         FTS_RECOVERY_REASON_NONE ||
      decision.reason >
         FTS_RECOVERY_REASON_INTERNAL_ERROR)
     {
      error_message =
         "Recovery decision reason is invalid.";

      return(false);
     }

   if(decision.attempt_number < 1)
     {
      error_message =
         "Recovery decision attempt number must be positive.";

      return(false);
     }

   if(decision.approved_for_reconstruction &&
      decision.decision !=
         FTS_RECOVERY_DECISION_RECONSTRUCT_POSITION &&
      decision.decision !=
         FTS_RECOVERY_DECISION_UPDATE_INTERNAL_STATE)
     {
      error_message =
         "Recovery reconstruction approval has inconsistent decision.";

      return(false);
     }

   if(decision.reconciliation_required &&
      !decision.capital_safety_veto)
     {
      error_message =
         "Recovery decision requiring reconciliation lacks veto.";

      return(false);
     }

   if(decision.successful &&
      !decision.completed)
     {
      error_message =
         "Successful Recovery decision is not completed.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Recovery statistics.                                    |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryStatistics(
   SFTSRecoveryStatistics &statistics,
   string                 &error_message)
  {
   error_message =
      "";

   if(statistics.successful_initializations+
      statistics.failed_initializations >
      statistics.initialization_attempts)
     {
      error_message =
         "Recovery initialization outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_scans+
      statistics.failed_scans >
      statistics.scan_attempts)
     {
      error_message =
         "Recovery scan outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_reconstructions+
      statistics.failed_reconstructions >
      statistics.reconstruction_attempts)
     {
      error_message =
         "Recovery reconstruction outcomes exceed attempts.";

      return(false);
     }

   if(statistics.exact_matches+
      statistics.partial_matches+
      statistics.unknown_broker_positions+
      statistics.missing_broker_positions+
      statistics.duplicate_tickets+
      statistics.mismatched_positions >
      statistics.recovery_items_created+
      statistics.duplicate_internal_ids+
      statistics.foreign_positions)
     {
      error_message =
         "Recovery item statistics are inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Recovery health.                                        |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryHealth(
   SFTSRecoveryHealth &health,
   string             &error_message)
  {
   error_message =
      "";

   if(!health.valid)
     {
      error_message =
         "Recovery health is not marked valid.";

      return(false);
     }

   if(health.health <=
         FTS_RECOVERY_HEALTH_UNKNOWN ||
      health.health >
         FTS_RECOVERY_HEALTH_SHUTDOWN)
     {
      error_message =
         "Recovery health classification is invalid.";

      return(false);
     }

   if(health.evaluation_time <= 0)
     {
      error_message =
         "Recovery health evaluation time is invalid.";

      return(false);
     }

   if(health.operational)
     {
      if(health.health !=
            FTS_RECOVERY_HEALTH_HEALTHY &&
         health.health !=
            FTS_RECOVERY_HEALTH_WARNING)
        {
         error_message =
            "Operational Recovery health must be HEALTHY or WARNING.";

         return(false);
        }

      if(!health.broker_state_available ||
         !health.expected_state_available ||
         !health.broker_state_valid ||
         !health.expected_state_valid ||
         !health.matching_complete ||
         health.reconciliation_required ||
         health.capital_safety_veto)
        {
         error_message =
            "Operational Recovery health contains an unsafe condition.";

         return(false);
        }
     }

   const bool discrepancy_detected =
      health.unknown_fts_position_detected ||
      health.missing_fts_position_detected ||
      health.duplicate_detected ||
      health.mismatch_detected;

   // A detected discrepancy does not always imply reconciliation_required: the
   // fail_on_unknown_fts_position / fail_on_missing_fts_position configuration flags
   // deliberately allow an operator to downgrade specific discrepancy classes from
   // blocking to non-blocking (WARNING) without disabling detection itself. The
   // safety invariant that must always hold is the weaker one below: a detected
   // discrepancy can never be silently reported as fully HEALTHY.
   if(discrepancy_detected &&
      health.health ==
         FTS_RECOVERY_HEALTH_HEALTHY)
     {
      error_message =
         "Recovery discrepancy is not reflected in health classification.";

      return(false);
     }

   if(health.reconciliation_required &&
      !health.capital_safety_veto)
     {
      error_message =
         "Recovery reconciliation state lacks capital-safety veto.";

      return(false);
     }

   if(health.health ==
         FTS_RECOVERY_HEALTH_RECONCILIATION_REQUIRED &&
      !health.reconciliation_required)
     {
      error_message =
         "Recovery reconciliation health lacks reconciliation state.";

      return(false);
     }

   if(health.health ==
         FTS_RECOVERY_HEALTH_VETOED &&
      !health.capital_safety_veto)
     {
      error_message =
         "VETOED Recovery health lacks capital-safety veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate public Recovery snapshot.                               |
//+------------------------------------------------------------------+
bool FTSValidateRecoverySnapshot(
   SFTSRecoverySnapshot &snapshot,
   string               &error_message)
  {
   error_message =
      "";

   if(!snapshot.valid)
     {
      error_message =
         "Recovery snapshot is not marked valid.";

      return(false);
     }

   if(snapshot.engine_state <
         FTS_RECOVERY_ENGINE_UNINITIALIZED ||
      snapshot.engine_state >
         FTS_RECOVERY_ENGINE_SHUTDOWN)
     {
      error_message =
         "Recovery snapshot engine state is invalid.";

      return(false);
     }

   if(snapshot.health <
         FTS_RECOVERY_HEALTH_UNKNOWN ||
      snapshot.health >
         FTS_RECOVERY_HEALTH_SHUTDOWN)
     {
      error_message =
         "Recovery snapshot health is invalid.";

      return(false);
     }

   if(snapshot.recovery_mode <
         FTS_RECOVERY_MODE_NONE ||
      snapshot.recovery_mode >
         FTS_RECOVERY_MODE_FAIL_CLOSED)
     {
      error_message =
         "Recovery snapshot mode is invalid.";

      return(false);
     }

   if(snapshot.broker_position_count < 0 ||
      snapshot.expected_position_count < 0 ||
      snapshot.recovery_item_count < 0 ||
      snapshot.decision_count < 0 ||
      snapshot.exact_match_count < 0 ||
      snapshot.reconciliation_count < 0 ||
      snapshot.unresolved_count < 0 ||
      snapshot.duplicate_count < 0 ||
      snapshot.unknown_position_count < 0 ||
      snapshot.missing_position_count < 0)
     {
      error_message =
         "Recovery snapshot counts cannot be negative.";

      return(false);
     }

   if(snapshot.exact_match_count >
         snapshot.recovery_item_count ||
      snapshot.reconciliation_count >
         snapshot.recovery_item_count ||
      snapshot.unresolved_count >
         snapshot.recovery_item_count ||
      snapshot.duplicate_count >
         snapshot.recovery_item_count)
     {
      error_message =
         "Recovery snapshot item counts are inconsistent.";

      return(false);
     }

   if(snapshot.initialized &&
      snapshot.initialization_time <= 0)
     {
      error_message =
         "Initialized Recovery snapshot lacks initialization time.";

      return(false);
     }

   if(snapshot.operational)
     {
      if(!snapshot.configured ||
         !snapshot.initialized ||
         !snapshot.scan_complete ||
         !snapshot.analysis_complete ||
         !snapshot.synchronized ||
         snapshot.reconciliation_required ||
         snapshot.capital_safety_veto)
        {
         error_message =
            "Operational Recovery snapshot is inconsistent.";

         return(false);
        }
     }

   if(snapshot.reconciliation_required &&
      !snapshot.capital_safety_veto)
     {
      error_message =
         "Recovery snapshot reconciliation lacks capital-safety veto.";

      return(false);
     }

   if(snapshot.snapshot_time <= 0)
     {
      error_message =
         "Recovery snapshot time is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Phase 22 Part 2 - Registry, Discovery and Position Mapping       |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Recovery Registry operation result.                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_REGISTRY_RESULT
  {
   FTS_RECOVERY_REGISTRY_RESULT_NONE = 0,
   FTS_RECOVERY_REGISTRY_RESULT_REGISTERED,
   FTS_RECOVERY_REGISTRY_RESULT_LOADED,
   FTS_RECOVERY_REGISTRY_RESULT_DUPLICATE,
   FTS_RECOVERY_REGISTRY_RESULT_INVALID_RECORD,
   FTS_RECOVERY_REGISTRY_RESULT_CAPACITY_REACHED,
   FTS_RECOVERY_REGISTRY_RESULT_NOT_INITIALIZED,
   FTS_RECOVERY_REGISTRY_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Broker discovery result.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_DISCOVERY_RESULT
  {
   FTS_RECOVERY_DISCOVERY_RESULT_NONE = 0,
   FTS_RECOVERY_DISCOVERY_RESULT_COMPLETED,
   FTS_RECOVERY_DISCOVERY_RESULT_EMPTY,
   FTS_RECOVERY_DISCOVERY_RESULT_COMPLETED_WITH_EXCLUSIONS,
   FTS_RECOVERY_DISCOVERY_RESULT_CONNECTION_UNAVAILABLE,
   FTS_RECOVERY_DISCOVERY_RESULT_CAPACITY_REACHED,
   FTS_RECOVERY_DISCOVERY_RESULT_INVALID_POSITION,
   FTS_RECOVERY_DISCOVERY_RESULT_DUPLICATE_TICKET,
   FTS_RECOVERY_DISCOVERY_RESULT_REGISTRY_FAILED,
   FTS_RECOVERY_DISCOVERY_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Position-mapping operation result.                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_MAPPING_RESULT
  {
   FTS_RECOVERY_MAPPING_RESULT_NONE = 0,
   FTS_RECOVERY_MAPPING_RESULT_COMPLETED,
   FTS_RECOVERY_MAPPING_RESULT_COMPLETED_WITH_WARNING,
   FTS_RECOVERY_MAPPING_RESULT_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_MAPPING_RESULT_EMPTY,
   FTS_RECOVERY_MAPPING_RESULT_REGISTRY_UNAVAILABLE,
   FTS_RECOVERY_MAPPING_RESULT_CAPACITY_REACHED,
   FTS_RECOVERY_MAPPING_RESULT_VALIDATION_FAILED,
   FTS_RECOVERY_MAPPING_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Registry operation contract.                                     |
//+------------------------------------------------------------------+
struct SFTSRecoveryRegistryOperationResult
  {
   ulong operation_id;

   ENUM_FTS_RECOVERY_REGISTRY_RESULT result;

   int expected_count_before;
   int expected_count_after;
   int broker_count_before;
   int broker_count_after;

   datetime operation_time;

   bool successful;
   bool duplicate;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      operation_id =
         0;

      result =
         FTS_RECOVERY_REGISTRY_RESULT_NONE;

      expected_count_before =
         0;

      expected_count_after =
         0;

      broker_count_before =
         0;

      broker_count_after =
         0;

      operation_time =
         0;

      successful =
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
//| Broker discovery operation contract.                             |
//+------------------------------------------------------------------+
struct SFTSRecoveryDiscoveryResult
  {
   ulong discovery_run_id;

   ENUM_FTS_RECOVERY_DISCOVERY_RESULT result;

   int source_position_count;
   int discovered_count;
   int registered_count;
   int excluded_manual_count;
   int excluded_foreign_count;
   int invalid_count;
   int duplicate_count;

   datetime discovery_time;

   ulong elapsed_microseconds;

   bool broker_backed;
   bool injected;
   bool connected;
   bool completed;
   bool capital_safety_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      discovery_run_id =
         0;

      result =
         FTS_RECOVERY_DISCOVERY_RESULT_NONE;

      source_position_count =
         0;

      discovered_count =
         0;

      registered_count =
         0;

      excluded_manual_count =
         0;

      excluded_foreign_count =
         0;

      invalid_count =
         0;

      duplicate_count =
         0;

      discovery_time =
         0;

      elapsed_microseconds =
         0;

      broker_backed =
         false;

      injected =
         false;

      connected =
         false;

      completed =
         false;

      capital_safety_veto =
         true;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Mapping operation contract.                                      |
//+------------------------------------------------------------------+
struct SFTSRecoveryMappingResult
  {
   ulong mapping_run_id;

   ENUM_FTS_RECOVERY_MAPPING_RESULT result;

   int broker_position_count;
   int expected_position_count;
   int recovery_item_count;

   int exact_match_count;
   int partial_match_count;
   int mismatch_count;
   int duplicate_count;
   int unknown_position_count;
   int missing_position_count;
   int foreign_position_count;
   int reconciliation_count;

   datetime mapping_time;

   ulong elapsed_microseconds;

   bool completed;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      mapping_run_id =
         0;

      result =
         FTS_RECOVERY_MAPPING_RESULT_NONE;

      broker_position_count =
         0;

      expected_position_count =
         0;

      recovery_item_count =
         0;

      exact_match_count =
         0;

      partial_match_count =
         0;

      mismatch_count =
         0;

      duplicate_count =
         0;

      unknown_position_count =
         0;

      missing_position_count =
         0;

      foreign_position_count =
         0;

      reconciliation_count =
         0;

      mapping_time =
         0;

      elapsed_microseconds =
         0;

      completed =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Recovery Registry statistics.                                    |
//+------------------------------------------------------------------+
struct SFTSRecoveryRegistryStatistics
  {
   ulong expected_registration_attempts;
   ulong successful_expected_registrations;
   ulong rejected_expected_registrations;

   ulong broker_registration_attempts;
   ulong successful_broker_registrations;
   ulong rejected_broker_registrations;

   ulong duplicate_expected_id_rejections;
   ulong duplicate_managed_id_rejections;
   ulong duplicate_lifecycle_id_rejections;
   ulong duplicate_portfolio_id_rejections;
   ulong duplicate_execution_id_rejections;
   ulong duplicate_expected_ticket_rejections;
   ulong duplicate_broker_ticket_rejections;

   ulong invalid_expected_rejections;
   ulong invalid_broker_rejections;
   ulong capacity_rejections;
   ulong internal_failures;

   ulong peak_expected_count;
   ulong peak_broker_count;

   datetime initialization_time;
   datetime latest_expected_registration_time;
   datetime latest_broker_registration_time;
   datetime latest_rejection_time;

   string last_error;

   void Reset()
     {
      expected_registration_attempts =
         0;

      successful_expected_registrations =
         0;

      rejected_expected_registrations =
         0;

      broker_registration_attempts =
         0;

      successful_broker_registrations =
         0;

      rejected_broker_registrations =
         0;

      duplicate_expected_id_rejections =
         0;

      duplicate_managed_id_rejections =
         0;

      duplicate_lifecycle_id_rejections =
         0;

      duplicate_portfolio_id_rejections =
         0;

      duplicate_execution_id_rejections =
         0;

      duplicate_expected_ticket_rejections =
         0;

      duplicate_broker_ticket_rejections =
         0;

      invalid_expected_rejections =
         0;

      invalid_broker_rejections =
         0;

      capacity_rejections =
         0;

      internal_failures =
         0;

      peak_expected_count =
         0;

      peak_broker_count =
         0;

      initialization_time =
         0;

      latest_expected_registration_time =
         0;

      latest_broker_registration_time =
         0;

      latest_rejection_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Discovery statistics.                                            |
//+------------------------------------------------------------------+
struct SFTSRecoveryDiscoveryStatistics
  {
   ulong discovery_attempts;
   ulong successful_discoveries;
   ulong empty_discoveries;
   ulong failed_discoveries;

   ulong broker_discovery_attempts;
   ulong injected_discovery_attempts;

   ulong positions_examined;
   ulong positions_registered;
   ulong manual_positions_excluded;
   ulong foreign_positions_excluded;
   ulong invalid_positions;
   ulong duplicate_tickets;
   ulong connection_failures;
   ulong registry_failures;
   ulong internal_failures;

   ulong peak_source_position_count;
   ulong peak_registered_position_count;

   ulong cumulative_discovery_microseconds;
   ulong maximum_discovery_microseconds;

   datetime initialization_time;
   datetime latest_discovery_time;
   datetime latest_success_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      discovery_attempts =
         0;

      successful_discoveries =
         0;

      empty_discoveries =
         0;

      failed_discoveries =
         0;

      broker_discovery_attempts =
         0;

      injected_discovery_attempts =
         0;

      positions_examined =
         0;

      positions_registered =
         0;

      manual_positions_excluded =
         0;

      foreign_positions_excluded =
         0;

      invalid_positions =
         0;

      duplicate_tickets =
         0;

      connection_failures =
         0;

      registry_failures =
         0;

      internal_failures =
         0;

      peak_source_position_count =
         0;

      peak_registered_position_count =
         0;

      cumulative_discovery_microseconds =
         0;

      maximum_discovery_microseconds =
         0;

      initialization_time =
         0;

      latest_discovery_time =
         0;

      latest_success_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Position Mapper statistics.                                      |
//+------------------------------------------------------------------+
struct SFTSRecoveryMappingStatistics
  {
   ulong mapping_attempts;
   ulong successful_mappings;
   ulong warning_mappings;
   ulong reconciliation_mappings;
   ulong failed_mappings;

   ulong exact_matches;
   ulong ticket_matches;
   ulong fallback_matches;
   ulong partial_matches;
   ulong mismatches;
   ulong duplicate_matches;
   ulong unknown_positions;
   ulong missing_positions;
   ulong foreign_positions;
   ulong reconciliation_items;
   ulong veto_items;

   ulong validation_failures;
   ulong capacity_failures;
   ulong internal_failures;

   ulong peak_item_count;

   ulong cumulative_mapping_microseconds;
   ulong maximum_mapping_microseconds;

   datetime initialization_time;
   datetime latest_mapping_time;
   datetime latest_success_time;
   datetime latest_reconciliation_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      mapping_attempts =
         0;

      successful_mappings =
         0;

      warning_mappings =
         0;

      reconciliation_mappings =
         0;

      failed_mappings =
         0;

      exact_matches =
         0;

      ticket_matches =
         0;

      fallback_matches =
         0;

      partial_matches =
         0;

      mismatches =
         0;

      duplicate_matches =
         0;

      unknown_positions =
         0;

      missing_positions =
         0;

      foreign_positions =
         0;

      reconciliation_items =
         0;

      veto_items =
         0;

      validation_failures =
         0;

      capacity_failures =
         0;

      internal_failures =
         0;

      peak_item_count =
         0;

      cumulative_mapping_microseconds =
         0;

      maximum_mapping_microseconds =
         0;

      initialization_time =
         0;

      latest_mapping_time =
         0;

      latest_success_time =
         0;

      latest_reconciliation_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Convert Registry result to text.                                 |
//+------------------------------------------------------------------+
string FTSRecoveryRegistryResultToString(
   const ENUM_FTS_RECOVERY_REGISTRY_RESULT result)
  {
   switch(result)
     {
      case FTS_RECOVERY_REGISTRY_RESULT_NONE:
         return("NONE");

      case FTS_RECOVERY_REGISTRY_RESULT_REGISTERED:
         return("REGISTERED");

      case FTS_RECOVERY_REGISTRY_RESULT_LOADED:
         return("LOADED");

      case FTS_RECOVERY_REGISTRY_RESULT_DUPLICATE:
         return("DUPLICATE");

      case FTS_RECOVERY_REGISTRY_RESULT_INVALID_RECORD:
         return("INVALID_RECORD");

      case FTS_RECOVERY_REGISTRY_RESULT_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_RECOVERY_REGISTRY_RESULT_NOT_INITIALIZED:
         return("NOT_INITIALIZED");

      case FTS_RECOVERY_REGISTRY_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Discovery result to text.                                |
//+------------------------------------------------------------------+
string FTSRecoveryDiscoveryResultToString(
   const ENUM_FTS_RECOVERY_DISCOVERY_RESULT result)
  {
   switch(result)
     {
      case FTS_RECOVERY_DISCOVERY_RESULT_NONE:
         return("NONE");

      case FTS_RECOVERY_DISCOVERY_RESULT_COMPLETED:
         return("COMPLETED");

      case FTS_RECOVERY_DISCOVERY_RESULT_EMPTY:
         return("EMPTY");

      case FTS_RECOVERY_DISCOVERY_RESULT_COMPLETED_WITH_EXCLUSIONS:
         return("COMPLETED_WITH_EXCLUSIONS");

      case FTS_RECOVERY_DISCOVERY_RESULT_CONNECTION_UNAVAILABLE:
         return("CONNECTION_UNAVAILABLE");

      case FTS_RECOVERY_DISCOVERY_RESULT_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_RECOVERY_DISCOVERY_RESULT_INVALID_POSITION:
         return("INVALID_POSITION");

      case FTS_RECOVERY_DISCOVERY_RESULT_DUPLICATE_TICKET:
         return("DUPLICATE_TICKET");

      case FTS_RECOVERY_DISCOVERY_RESULT_REGISTRY_FAILED:
         return("REGISTRY_FAILED");

      case FTS_RECOVERY_DISCOVERY_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Mapping result to text.                                  |
//+------------------------------------------------------------------+
string FTSRecoveryMappingResultToString(
   const ENUM_FTS_RECOVERY_MAPPING_RESULT result)
  {
   switch(result)
     {
      case FTS_RECOVERY_MAPPING_RESULT_NONE:
         return("NONE");

      case FTS_RECOVERY_MAPPING_RESULT_COMPLETED:
         return("COMPLETED");

      case FTS_RECOVERY_MAPPING_RESULT_COMPLETED_WITH_WARNING:
         return("COMPLETED_WITH_WARNING");

      case FTS_RECOVERY_MAPPING_RESULT_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_RECOVERY_MAPPING_RESULT_EMPTY:
         return("EMPTY");

      case FTS_RECOVERY_MAPPING_RESULT_REGISTRY_UNAVAILABLE:
         return("REGISTRY_UNAVAILABLE");

      case FTS_RECOVERY_MAPPING_RESULT_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_RECOVERY_MAPPING_RESULT_VALIDATION_FAILED:
         return("VALIDATION_FAILED");

      case FTS_RECOVERY_MAPPING_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate Registry operation result.                              |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryRegistryOperationResult(
   SFTSRecoveryRegistryOperationResult &operation_result,
   string                              &error_message)
  {
   error_message =
      "";

   if(!operation_result.valid)
     {
      error_message =
         "Recovery Registry operation result is not marked valid.";

      return(false);
     }

   if(operation_result.operation_id == 0 ||
      operation_result.operation_time <= 0)
     {
      error_message =
         "Recovery Registry operation identity is invalid.";

      return(false);
     }

   if(operation_result.result <=
         FTS_RECOVERY_REGISTRY_RESULT_NONE ||
      operation_result.result >
         FTS_RECOVERY_REGISTRY_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Recovery Registry operation classification is invalid.";

      return(false);
     }

   if(operation_result.expected_count_before < 0 ||
      operation_result.expected_count_after < 0 ||
      operation_result.broker_count_before < 0 ||
      operation_result.broker_count_after < 0)
     {
      error_message =
         "Recovery Registry operation counts cannot be negative.";

      return(false);
     }

   if(operation_result.successful &&
      operation_result.result !=
         FTS_RECOVERY_REGISTRY_RESULT_REGISTERED &&
      operation_result.result !=
         FTS_RECOVERY_REGISTRY_RESULT_LOADED)
     {
      error_message =
         "Successful Recovery Registry operation has failure classification.";

      return(false);
     }

   if(operation_result.duplicate &&
      operation_result.result !=
         FTS_RECOVERY_REGISTRY_RESULT_DUPLICATE)
     {
      error_message =
         "Recovery Registry duplicate flag is inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Discovery result.                                       |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryDiscoveryResult(
   SFTSRecoveryDiscoveryResult &result,
   string                      &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Recovery discovery result is not marked valid.";

      return(false);
     }

   if(result.discovery_run_id == 0 ||
      result.discovery_time <= 0)
     {
      error_message =
         "Recovery discovery identity is invalid.";

      return(false);
     }

   if(result.result <=
         FTS_RECOVERY_DISCOVERY_RESULT_NONE ||
      result.result >
         FTS_RECOVERY_DISCOVERY_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Recovery discovery result classification is invalid.";

      return(false);
     }

   if(result.source_position_count < 0 ||
      result.discovered_count < 0 ||
      result.registered_count < 0 ||
      result.excluded_manual_count < 0 ||
      result.excluded_foreign_count < 0 ||
      result.invalid_count < 0 ||
      result.duplicate_count < 0)
     {
      error_message =
         "Recovery discovery counts cannot be negative.";

      return(false);
     }

   if(result.registered_count >
      result.discovered_count)
     {
      error_message =
         "Recovery registered count exceeds discovered count.";

      return(false);
     }

   if(result.broker_backed &&
      result.injected)
     {
      error_message =
         "Recovery discovery cannot be broker-backed and injected simultaneously.";

      return(false);
     }

   if(result.completed &&
      result.result !=
         FTS_RECOVERY_DISCOVERY_RESULT_COMPLETED &&
      result.result !=
         FTS_RECOVERY_DISCOVERY_RESULT_EMPTY &&
      result.result !=
         FTS_RECOVERY_DISCOVERY_RESULT_COMPLETED_WITH_EXCLUSIONS)
     {
      error_message =
         "Completed Recovery discovery has failure classification.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Mapping result.                                         |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryMappingResult(
   SFTSRecoveryMappingResult &result,
   string                    &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Recovery mapping result is not marked valid.";

      return(false);
     }

   if(result.mapping_run_id == 0 ||
      result.mapping_time <= 0)
     {
      error_message =
         "Recovery mapping identity is invalid.";

      return(false);
     }

   if(result.result <=
         FTS_RECOVERY_MAPPING_RESULT_NONE ||
      result.result >
         FTS_RECOVERY_MAPPING_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Recovery mapping classification is invalid.";

      return(false);
     }

   if(result.broker_position_count < 0 ||
      result.expected_position_count < 0 ||
      result.recovery_item_count < 0 ||
      result.exact_match_count < 0 ||
      result.partial_match_count < 0 ||
      result.mismatch_count < 0 ||
      result.duplicate_count < 0 ||
      result.unknown_position_count < 0 ||
      result.missing_position_count < 0 ||
      result.foreign_position_count < 0 ||
      result.reconciliation_count < 0)
     {
      error_message =
         "Recovery mapping counts cannot be negative.";

      return(false);
     }

   if(result.exact_match_count+
      result.partial_match_count+
      result.mismatch_count+
      result.duplicate_count+
      result.unknown_position_count+
      result.missing_position_count+
      result.foreign_position_count >
      result.recovery_item_count)
     {
      error_message =
         "Recovery mapping classifications exceed item count.";

      return(false);
     }

   if(result.reconciliation_required &&
      !result.capital_safety_veto)
     {
      error_message =
         "Recovery mapping reconciliation lacks capital-safety veto.";

      return(false);
     }

   if(result.completed &&
      result.result !=
         FTS_RECOVERY_MAPPING_RESULT_COMPLETED &&
      result.result !=
         FTS_RECOVERY_MAPPING_RESULT_COMPLETED_WITH_WARNING &&
      result.result !=
         FTS_RECOVERY_MAPPING_RESULT_RECONCILIATION_REQUIRED &&
      result.result !=
         FTS_RECOVERY_MAPPING_RESULT_EMPTY)
     {
      error_message =
         "Completed Recovery mapping has failure classification.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Canonical Recovery Registry.                                     |
//+------------------------------------------------------------------+
class CFTSRecoveryRegistry
  {
private:
   SFTSRecoveryConfig             m_config;

   SFTSRecoveryExpectedPosition   m_expected_positions[];
   SFTSRecoveryBrokerPosition     m_broker_positions[];

   SFTSRecoveryRegistryStatistics m_statistics;

   ulong                          m_next_operation_id;

   int                            m_expected_count;
   int                            m_broker_count;

   datetime                       m_initialization_time;

   bool                           m_initialized;

   //+------------------------------------------------------------------+
   //| Find expected index by expected ID.                             |
   //+------------------------------------------------------------------+
   int FindExpectedIndexById(
      const ulong expected_id)
     {
      if(expected_id == 0)
         return(-1);

      for(int index = 0;
          index < m_expected_count;
          index++)
        {
         if(m_expected_positions[index].expected_id ==
            expected_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find expected index by ticket.                                  |
   //+------------------------------------------------------------------+
   int FindExpectedIndexByTicket(
      const ulong position_ticket)
     {
      if(position_ticket == 0)
         return(-1);

      for(int index = 0;
          index < m_expected_count;
          index++)
        {
         if(m_expected_positions[index].position_ticket ==
            position_ticket)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find expected index by managed-position ID.                     |
   //+------------------------------------------------------------------+
   int FindExpectedIndexByManagedId(
      const ulong managed_position_id)
     {
      if(managed_position_id == 0)
         return(-1);

      for(int index = 0;
          index < m_expected_count;
          index++)
        {
         if(m_expected_positions[index].managed_position_id ==
            managed_position_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find expected index by lifecycle ID.                            |
   //+------------------------------------------------------------------+
   int FindExpectedIndexByLifecycleId(
      const ulong lifecycle_id)
     {
      if(lifecycle_id == 0)
         return(-1);

      for(int index = 0;
          index < m_expected_count;
          index++)
        {
         if(m_expected_positions[index].lifecycle_id ==
            lifecycle_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find expected index by Portfolio-position ID.                   |
   //+------------------------------------------------------------------+
   int FindExpectedIndexByPortfolioId(
      const ulong portfolio_position_id)
     {
      if(portfolio_position_id == 0)
         return(-1);

      for(int index = 0;
          index < m_expected_count;
          index++)
        {
         if(m_expected_positions[index].portfolio_position_id ==
            portfolio_position_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find expected index by execution-record ID.                     |
   //+------------------------------------------------------------------+
   int FindExpectedIndexByExecutionId(
      const ulong execution_record_id)
     {
      if(execution_record_id == 0)
         return(-1);

      for(int index = 0;
          index < m_expected_count;
          index++)
        {
         if(m_expected_positions[index].execution_record_id ==
            execution_record_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find broker index by discovery ID.                              |
   //+------------------------------------------------------------------+
   int FindBrokerIndexByDiscoveryId(
      const ulong discovery_id)
     {
      if(discovery_id == 0)
         return(-1);

      for(int index = 0;
          index < m_broker_count;
          index++)
        {
         if(m_broker_positions[index].discovery_id ==
            discovery_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find broker index by ticket.                                    |
   //+------------------------------------------------------------------+
   int FindBrokerIndexByTicket(
      const ulong position_ticket)
     {
      if(position_ticket == 0)
         return(-1);

      for(int index = 0;
          index < m_broker_count;
          index++)
        {
         if(m_broker_positions[index].position_ticket ==
            position_ticket)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Allocate operation ID.                                         |
   //+------------------------------------------------------------------+
   bool AllocateOperationId(
      ulong  &operation_id,
      string &error_message)
     {
      operation_id =
         0;

      error_message =
         "";

      if(m_next_operation_id == 0)
        {
         error_message =
            "Recovery Registry operation identifier overflow.";

         return(false);
        }

      operation_id =
         m_next_operation_id;

      m_next_operation_id++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build Registry operation result.                               |
   //+------------------------------------------------------------------+
   void BuildOperationResult(
      const ulong operation_id,
      const ENUM_FTS_RECOVERY_REGISTRY_RESULT result_code,
      const int expected_count_before,
      const int broker_count_before,
      const bool successful,
      const bool duplicate,
      const string message,
      SFTSRecoveryRegistryOperationResult &operation_result)
     {
      operation_result.Reset();

      operation_result.operation_id =
         operation_id;

      operation_result.result =
         result_code;

      operation_result.expected_count_before =
         expected_count_before;

      operation_result.expected_count_after =
         m_expected_count;

      operation_result.broker_count_before =
         broker_count_before;

      operation_result.broker_count_after =
         m_broker_count;

      operation_result.operation_time =
         FTSRecoverySafeCurrentTime();

      operation_result.successful =
         successful;

      operation_result.duplicate =
         duplicate;

      operation_result.valid =
         true;

      operation_result.message =
         message;

      operation_result.error_message =
         successful ?
         "" :
         message;
     }

   //+------------------------------------------------------------------+
   //| Update peak counts.                                            |
   //+------------------------------------------------------------------+
   void UpdatePeaks()
     {
      if((ulong)m_expected_count >
         m_statistics.peak_expected_count)
        {
         m_statistics.peak_expected_count =
            (ulong)m_expected_count;
        }

      if((ulong)m_broker_count >
         m_statistics.peak_broker_count)
        {
         m_statistics.peak_broker_count =
            (ulong)m_broker_count;
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRecoveryRegistry()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_expected_positions);

      ArrayFree(
         m_broker_positions);

      m_statistics.Reset();

      m_next_operation_id =
         1;

      m_expected_count =
         0;

      m_broker_count =
         0;

      m_initialization_time =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize Registry.                                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRecoveryConfig &configuration,
      string             &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Recovery Registry is already initialized.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            StringFormat(
               "Recovery Registry configuration is invalid: %s",
               configuration_error);

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery Registry initialization time.";

         return(false);
        }

      m_config =
         configuration;

      ArrayFree(
         m_expected_positions);

      ArrayFree(
         m_broker_positions);

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_operation_id =
         1;

      m_expected_count =
         0;

      m_broker_count =
         0;

      m_initialization_time =
         current_time;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register expected internal position.                           |
   //+------------------------------------------------------------------+
   bool RegisterExpectedPosition(
      SFTSRecoveryExpectedPosition       &position,
      SFTSRecoveryRegistryOperationResult &operation_result,
      string                             &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      m_statistics.expected_registration_attempts++;

      const int expected_before =
         m_expected_count;

      const int broker_before =
         m_broker_count;

      ulong operation_id =
         0;

      if(!AllocateOperationId(
            operation_id,
            error_message))
        {
         m_statistics.internal_failures++;
         m_statistics.rejected_expected_registrations++;

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateRecoveryExpectedPosition(
            position,
            validation_error))
        {
         const string message =
            StringFormat(
               "Expected Recovery position is invalid: %s",
               validation_error);

         BuildOperationResult(
            operation_id,
            FTS_RECOVERY_REGISTRY_RESULT_INVALID_RECORD,
            expected_before,
            broker_before,
            false,
            false,
            message,
            operation_result);

         m_statistics.invalid_expected_rejections++;
         m_statistics.rejected_expected_registrations++;
         m_statistics.latest_rejection_time =
            operation_result.operation_time;
         m_statistics.last_error =
            message;

         error_message =
            message;

         return(false);
        }

      if(m_expected_count >=
            m_config.maximum_expected_positions ||
         m_expected_count >=
            FTS_MAX_RECOVERY_EXPECTED_POSITIONS)
        {
         const string message =
            "Recovery Registry expected-position capacity reached.";

         BuildOperationResult(
            operation_id,
            FTS_RECOVERY_REGISTRY_RESULT_CAPACITY_REACHED,
            expected_before,
            broker_before,
            false,
            false,
            message,
            operation_result);

         m_statistics.capacity_rejections++;
         m_statistics.rejected_expected_registrations++;
         m_statistics.latest_rejection_time =
            operation_result.operation_time;
         m_statistics.last_error =
            message;

         error_message =
            message;

         return(false);
        }

      string duplicate_message =
         "";

      if(FindExpectedIndexById(
            position.expected_id) >= 0)
        {
         m_statistics.duplicate_expected_id_rejections++;

         duplicate_message =
            "Duplicate Recovery expected-position ID.";
        }
      else
      if(position.managed_position_id > 0 &&
         FindExpectedIndexByManagedId(
            position.managed_position_id) >= 0)
        {
         m_statistics.duplicate_managed_id_rejections++;

         duplicate_message =
            "Duplicate Recovery managed-position ID.";
        }
      else
      if(position.lifecycle_id > 0 &&
         FindExpectedIndexByLifecycleId(
            position.lifecycle_id) >= 0)
        {
         m_statistics.duplicate_lifecycle_id_rejections++;

         duplicate_message =
            "Duplicate Recovery lifecycle ID.";
        }
      else
      if(position.portfolio_position_id > 0 &&
         FindExpectedIndexByPortfolioId(
            position.portfolio_position_id) >= 0)
        {
         m_statistics.duplicate_portfolio_id_rejections++;

         duplicate_message =
            "Duplicate Recovery Portfolio-position ID.";
        }
      else
      if(position.execution_record_id > 0 &&
         FindExpectedIndexByExecutionId(
            position.execution_record_id) >= 0)
        {
         m_statistics.duplicate_execution_id_rejections++;

         duplicate_message =
            "Duplicate Recovery execution-record ID.";
        }
      else
      if(position.position_ticket > 0 &&
         FindExpectedIndexByTicket(
            position.position_ticket) >= 0)
        {
         m_statistics.duplicate_expected_ticket_rejections++;

         duplicate_message =
            "Duplicate Recovery expected broker ticket.";
        }

      if(StringLen(duplicate_message) > 0)
        {
         BuildOperationResult(
            operation_id,
            FTS_RECOVERY_REGISTRY_RESULT_DUPLICATE,
            expected_before,
            broker_before,
            false,
            true,
            duplicate_message,
            operation_result);

         m_statistics.rejected_expected_registrations++;
         m_statistics.latest_rejection_time =
            operation_result.operation_time;
         m_statistics.last_error =
            duplicate_message;

         error_message =
            duplicate_message;

         return(false);
        }

      const int new_size =
         m_expected_count+
         1;

      if(ArrayResize(
            m_expected_positions,
            new_size) !=
         new_size)
        {
         const string message =
            "Unable to expand Recovery expected-position storage.";

         BuildOperationResult(
            operation_id,
            FTS_RECOVERY_REGISTRY_RESULT_INTERNAL_ERROR,
            expected_before,
            broker_before,
            false,
            false,
            message,
            operation_result);

         m_statistics.internal_failures++;
         m_statistics.rejected_expected_registrations++;
         m_statistics.last_error =
            message;

         error_message =
            message;

         return(false);
        }

      m_expected_positions[m_expected_count] =
         position;

      m_expected_count =
         new_size;

      BuildOperationResult(
         operation_id,
         FTS_RECOVERY_REGISTRY_RESULT_REGISTERED,
         expected_before,
         broker_before,
         true,
         false,
         StringFormat(
            "Recovery expected position %I64u registered.",
            position.expected_id),
         operation_result);

      m_statistics.successful_expected_registrations++;
      m_statistics.latest_expected_registration_time =
         operation_result.operation_time;
      m_statistics.last_error =
         "";

      UpdatePeaks();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register broker-position snapshot.                             |
   //+------------------------------------------------------------------+
   bool RegisterBrokerPosition(
      SFTSRecoveryBrokerPosition         &position,
      SFTSRecoveryRegistryOperationResult &operation_result,
      string                             &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      m_statistics.broker_registration_attempts++;

      const int expected_before =
         m_expected_count;

      const int broker_before =
         m_broker_count;

      ulong operation_id =
         0;

      if(!AllocateOperationId(
            operation_id,
            error_message))
        {
         m_statistics.internal_failures++;
         m_statistics.rejected_broker_registrations++;

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateRecoveryBrokerPosition(
            position,
            validation_error))
        {
         const string message =
            StringFormat(
               "Recovery broker position is invalid: %s",
               validation_error);

         BuildOperationResult(
            operation_id,
            FTS_RECOVERY_REGISTRY_RESULT_INVALID_RECORD,
            expected_before,
            broker_before,
            false,
            false,
            message,
            operation_result);

         m_statistics.invalid_broker_rejections++;
         m_statistics.rejected_broker_registrations++;
         m_statistics.latest_rejection_time =
            operation_result.operation_time;
         m_statistics.last_error =
            message;

         error_message =
            message;

         return(false);
        }

      if(m_broker_count >=
            m_config.maximum_broker_positions ||
         m_broker_count >=
            FTS_MAX_RECOVERY_BROKER_POSITIONS)
        {
         const string message =
            "Recovery Registry broker-position capacity reached.";

         BuildOperationResult(
            operation_id,
            FTS_RECOVERY_REGISTRY_RESULT_CAPACITY_REACHED,
            expected_before,
            broker_before,
            false,
            false,
            message,
            operation_result);

         m_statistics.capacity_rejections++;
         m_statistics.rejected_broker_registrations++;
         m_statistics.latest_rejection_time =
            operation_result.operation_time;
         m_statistics.last_error =
            message;

         error_message =
            message;

         return(false);
        }

      if(FindBrokerIndexByDiscoveryId(
            position.discovery_id) >= 0 ||
         FindBrokerIndexByTicket(
            position.position_ticket) >= 0)
        {
         const string message =
            "Duplicate Recovery broker discovery ID or ticket.";

         BuildOperationResult(
            operation_id,
            FTS_RECOVERY_REGISTRY_RESULT_DUPLICATE,
            expected_before,
            broker_before,
            false,
            true,
            message,
            operation_result);

         m_statistics.duplicate_broker_ticket_rejections++;
         m_statistics.rejected_broker_registrations++;
         m_statistics.latest_rejection_time =
            operation_result.operation_time;
         m_statistics.last_error =
            message;

         error_message =
            message;

         return(false);
        }

      const int new_size =
         m_broker_count+
         1;

      if(ArrayResize(
            m_broker_positions,
            new_size) !=
         new_size)
        {
         const string message =
            "Unable to expand Recovery broker-position storage.";

         BuildOperationResult(
            operation_id,
            FTS_RECOVERY_REGISTRY_RESULT_INTERNAL_ERROR,
            expected_before,
            broker_before,
            false,
            false,
            message,
            operation_result);

         m_statistics.internal_failures++;
         m_statistics.rejected_broker_registrations++;
         m_statistics.last_error =
            message;

         error_message =
            message;

         return(false);
        }

      m_broker_positions[m_broker_count] =
         position;

      m_broker_count =
         new_size;

      BuildOperationResult(
         operation_id,
         FTS_RECOVERY_REGISTRY_RESULT_REGISTERED,
         expected_before,
         broker_before,
         true,
         false,
         StringFormat(
            "Recovery broker position ticket %I64u registered.",
            position.position_ticket),
         operation_result);

      m_statistics.successful_broker_registrations++;
      m_statistics.latest_broker_registration_time =
         operation_result.operation_time;
      m_statistics.last_error =
         "";

      UpdatePeaks();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Load expected records atomically.                              |
   //+------------------------------------------------------------------+
   bool LoadExpectedPositions(
      SFTSRecoveryExpectedPosition &positions[],
      const int                    position_count,
      SFTSRecoveryRegistryOperationResult &operation_result,
      string                      &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      if(position_count < 0 ||
         position_count >
            ArraySize(positions))
        {
         error_message =
            "Recovery expected-position load count is invalid.";

         return(false);
        }

      SFTSRecoveryExpectedPosition backup[];
      ArrayFree(
         backup);

      if(m_expected_count > 0)
        {
         if(ArrayResize(
               backup,
               m_expected_count) !=
            m_expected_count)
           {
            error_message =
               "Unable to allocate Recovery expected-position backup.";

            return(false);
           }

         for(int index = 0;
             index < m_expected_count;
             index++)
           {
            backup[index] =
               m_expected_positions[index];
           }
        }

      const int backup_count =
         m_expected_count;

      ClearExpected();

      SFTSRecoveryRegistryOperationResult latest_result;
      latest_result.Reset();

      for(int index = 0;
          index < position_count;
          index++)
        {
         string registration_error =
            "";

         if(!RegisterExpectedPosition(
               positions[index],
               latest_result,
               registration_error))
           {
            ArrayFree(
               m_expected_positions);

            m_expected_count =
               0;

            if(backup_count > 0)
              {
               ArrayResize(
                  m_expected_positions,
                  backup_count);

               for(int restore_index = 0;
                   restore_index < backup_count;
                   restore_index++)
                 {
                  m_expected_positions[restore_index] =
                     backup[restore_index];
                 }

               m_expected_count =
                  backup_count;
              }

            ArrayFree(
               backup);

            operation_result =
               latest_result;

            error_message =
               registration_error;

            return(false);
           }
        }

      ArrayFree(
         backup);

      operation_result =
         latest_result;

      if(position_count == 0)
        {
         ulong operation_id =
            0;

         if(!AllocateOperationId(
               operation_id,
               error_message))
            return(false);

         BuildOperationResult(
            operation_id,
            FTS_RECOVERY_REGISTRY_RESULT_LOADED,
            backup_count,
            m_broker_count,
            true,
            false,
            "Recovery expected-position registry loaded with zero records.",
            operation_result);
        }
      else
        {
         operation_result.result =
            FTS_RECOVERY_REGISTRY_RESULT_LOADED;

         operation_result.message =
            StringFormat(
               "Recovery Registry loaded %d expected positions.",
               position_count);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Load broker records atomically.                                |
   //+------------------------------------------------------------------+
   bool LoadBrokerPositions(
      SFTSRecoveryBrokerPosition &positions[],
      const int                  position_count,
      SFTSRecoveryRegistryOperationResult &operation_result,
      string                    &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      if(position_count < 0 ||
         position_count >
            ArraySize(positions))
        {
         error_message =
            "Recovery broker-position load count is invalid.";

         return(false);
        }

      SFTSRecoveryBrokerPosition backup[];
      ArrayFree(
         backup);

      if(m_broker_count > 0)
        {
         if(ArrayResize(
               backup,
               m_broker_count) !=
            m_broker_count)
           {
            error_message =
               "Unable to allocate Recovery broker-position backup.";

            return(false);
           }

         for(int index = 0;
             index < m_broker_count;
             index++)
           {
            backup[index] =
               m_broker_positions[index];
           }
        }

      const int backup_count =
         m_broker_count;

      ClearBroker();

      SFTSRecoveryRegistryOperationResult latest_result;
      latest_result.Reset();

      for(int index = 0;
          index < position_count;
          index++)
        {
         string registration_error =
            "";

         if(!RegisterBrokerPosition(
               positions[index],
               latest_result,
               registration_error))
           {
            ArrayFree(
               m_broker_positions);

            m_broker_count =
               0;

            if(backup_count > 0)
              {
               ArrayResize(
                  m_broker_positions,
                  backup_count);

               for(int restore_index = 0;
                   restore_index < backup_count;
                   restore_index++)
                 {
                  m_broker_positions[restore_index] =
                     backup[restore_index];
                 }

               m_broker_count =
                  backup_count;
              }

            ArrayFree(
               backup);

            operation_result =
               latest_result;

            error_message =
               registration_error;

            return(false);
           }
        }

      ArrayFree(
         backup);

      operation_result =
         latest_result;

      if(position_count == 0)
        {
         ulong operation_id =
            0;

         if(!AllocateOperationId(
               operation_id,
               error_message))
            return(false);

         BuildOperationResult(
            operation_id,
            FTS_RECOVERY_REGISTRY_RESULT_LOADED,
            m_expected_count,
            backup_count,
            true,
            false,
            "Recovery broker-position registry loaded with zero records.",
            operation_result);
        }
      else
        {
         operation_result.result =
            FTS_RECOVERY_REGISTRY_RESULT_LOADED;

         operation_result.message =
            StringFormat(
               "Recovery Registry loaded %d broker positions.",
               position_count);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query expected record by ID.                                   |
   //+------------------------------------------------------------------+
   bool GetExpectedById(
      const ulong expected_id,
      SFTSRecoveryExpectedPosition &position,
      string                       &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      const int index =
         FindExpectedIndexById(
            expected_id);

      if(index < 0)
        {
         error_message =
            "Recovery expected position was not found.";

         return(false);
        }

      position =
         m_expected_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query expected record by ticket.                               |
   //+------------------------------------------------------------------+
   bool GetExpectedByTicket(
      const ulong position_ticket,
      SFTSRecoveryExpectedPosition &position,
      string                       &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      const int index =
         FindExpectedIndexByTicket(
            position_ticket);

      if(index < 0)
        {
         error_message =
            "Recovery expected ticket was not found.";

         return(false);
        }

      position =
         m_expected_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query broker record by discovery ID.                           |
   //+------------------------------------------------------------------+
   bool GetBrokerByDiscoveryId(
      const ulong discovery_id,
      SFTSRecoveryBrokerPosition &position,
      string                     &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      const int index =
         FindBrokerIndexByDiscoveryId(
            discovery_id);

      if(index < 0)
        {
         error_message =
            "Recovery broker discovery ID was not found.";

         return(false);
        }

      position =
         m_broker_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query broker record by ticket.                                 |
   //+------------------------------------------------------------------+
   bool GetBrokerByTicket(
      const ulong position_ticket,
      SFTSRecoveryBrokerPosition &position,
      string                     &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      const int index =
         FindBrokerIndexByTicket(
            position_ticket);

      if(index < 0)
        {
         error_message =
            "Recovery broker ticket was not found.";

         return(false);
        }

      position =
         m_broker_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all expected records.                                     |
   //+------------------------------------------------------------------+
   bool CopyExpectedPositions(
      SFTSRecoveryExpectedPosition &positions[],
      int                          &copied_count,
      string                       &error_message)
     {
      ArrayFree(
         positions);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      if(m_expected_count == 0)
         return(true);

      if(ArrayResize(
            positions,
            m_expected_count) !=
         m_expected_count)
        {
         error_message =
            "Unable to allocate expected-position copy.";

         return(false);
        }

      for(int index = 0;
          index < m_expected_count;
          index++)
        {
         positions[index] =
            m_expected_positions[index];
        }

      copied_count =
         m_expected_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all broker records.                                       |
   //+------------------------------------------------------------------+
   bool CopyBrokerPositions(
      SFTSRecoveryBrokerPosition &positions[],
      int                        &copied_count,
      string                     &error_message)
     {
      ArrayFree(
         positions);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      if(m_broker_count == 0)
         return(true);

      if(ArrayResize(
            positions,
            m_broker_count) !=
         m_broker_count)
        {
         error_message =
            "Unable to allocate broker-position copy.";

         return(false);
        }

      for(int index = 0;
          index < m_broker_count;
          index++)
        {
         positions[index] =
            m_broker_positions[index];
        }

      copied_count =
         m_broker_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return Registry statistics.                                    |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSRecoveryRegistryStatistics &statistics,
      string                         &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear expected records.                                       |
   //+------------------------------------------------------------------+
   void ClearExpected()
     {
      ArrayFree(
         m_expected_positions);

      m_expected_count =
         0;
     }

   //+------------------------------------------------------------------+
   //| Clear broker records.                                         |
   //+------------------------------------------------------------------+
   void ClearBroker()
     {
      ArrayFree(
         m_broker_positions);

      m_broker_count =
         0;
     }

   int ExpectedCount()
     {
      return(m_expected_count);
     }

   int BrokerCount()
     {
      return(m_broker_count);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Shutdown Registry.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ClearExpected();
      ClearBroker();

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_operation_id =
         1;

      m_initialization_time =
         0;

      m_initialized =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Broker-position discovery component.                             |
//+------------------------------------------------------------------+
class CFTSRecoveryBrokerDiscovery
  {
private:
   SFTSRecoveryConfig               m_config;
   SFTSRecoveryDiscoveryStatistics m_statistics;

   ulong                            m_next_discovery_run_id;
   ulong                            m_next_discovery_id;

   datetime                         m_initialization_time;

   bool                             m_initialized;

   //+------------------------------------------------------------------+
   //| Record discovery latency.                                       |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current_microseconds >= start_microseconds ?
         current_microseconds-start_microseconds :
         0;

      m_statistics.cumulative_discovery_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_discovery_microseconds)
        {
         m_statistics.maximum_discovery_microseconds =
            elapsed;
        }

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Classify ownership.                                             |
   //+------------------------------------------------------------------+
   void ClassifyOwnership(
      SFTSRecoveryBrokerPosition &position)
     {
      position.fts_owned =
         position.magic_number ==
         (long)m_config.magic_number;

      position.manual_position =
         position.magic_number == 0;

      position.foreign_ea_position =
         !position.fts_owned &&
         !position.manual_position;
     }

   //+------------------------------------------------------------------+
   //| Capture selected broker position.                               |
   //+------------------------------------------------------------------+
   bool CaptureSelectedPosition(
      const ulong discovery_id,
      SFTSRecoveryBrokerPosition &position,
      string                     &error_message)
     {
      position.Reset();

      error_message =
         "";

      const ulong ticket =
         (ulong)PositionGetInteger(
            POSITION_TICKET);

      const string symbol =
         PositionGetString(
            POSITION_SYMBOL);

      const ENUM_POSITION_TYPE position_type =
         (ENUM_POSITION_TYPE)PositionGetInteger(
            POSITION_TYPE);

      position.discovery_id =
         discovery_id;

      position.position_ticket =
         ticket;

      position.identifier =
         (ulong)PositionGetInteger(
            POSITION_IDENTIFIER);

      position.symbol =
         symbol;

      position.broker_position_type =
         position_type;

      position.direction =
         position_type ==
            POSITION_TYPE_BUY ?
         FTS_POSITION_DIRECTION_BUY :
         FTS_POSITION_DIRECTION_SELL;

      position.magic_number =
         PositionGetInteger(
            POSITION_MAGIC);

      position.volume =
         PositionGetDouble(
            POSITION_VOLUME);

      position.price_open =
         PositionGetDouble(
            POSITION_PRICE_OPEN);

      position.price_current =
         PositionGetDouble(
            POSITION_PRICE_CURRENT);

      position.stop_loss =
         PositionGetDouble(
            POSITION_SL);

      position.take_profit =
         PositionGetDouble(
            POSITION_TP);

      position.profit =
         PositionGetDouble(
            POSITION_PROFIT);

      position.swap =
         PositionGetDouble(
            POSITION_SWAP);

      position.open_time =
         (datetime)PositionGetInteger(
            POSITION_TIME);

      position.update_time =
         (datetime)PositionGetInteger(
            POSITION_TIME_UPDATE);

      position.discovery_time =
         FTSRecoverySafeCurrentTime();

      position.comment =
         PositionGetString(
            POSITION_COMMENT);

      position.selected_from_broker =
         true;

      ClassifyOwnership(
         position);

      position.valid =
         true;

      position.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateRecoveryBrokerPosition(
            position,
            validation_error))
        {
         position.valid =
            false;

         position.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Determine whether record is included.                           |
   //+------------------------------------------------------------------+
   bool ShouldInclude(
      SFTSRecoveryBrokerPosition &position)
     {
      if(position.fts_owned)
         return(true);

      if(position.manual_position)
         return(m_config.include_manual_positions);

      if(position.foreign_ea_position)
         return(m_config.include_foreign_ea_positions);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Finalize discovery result.                                      |
   //+------------------------------------------------------------------+
   bool FinalizeResult(
      const ulong discovery_run_id,
      const datetime discovery_time,
      const ulong elapsed_microseconds,
      const bool broker_backed,
      const bool connected,
      const int source_count,
      const int discovered_count,
      const int registered_count,
      const int excluded_manual_count,
      const int excluded_foreign_count,
      const int invalid_count,
      const int duplicate_count,
      SFTSRecoveryDiscoveryResult &result,
      string                      &error_message)
     {
      result.discovery_run_id =
         discovery_run_id;

      result.source_position_count =
         source_count;

      result.discovered_count =
         discovered_count;

      result.registered_count =
         registered_count;

      result.excluded_manual_count =
         excluded_manual_count;

      result.excluded_foreign_count =
         excluded_foreign_count;

      result.invalid_count =
         invalid_count;

      result.duplicate_count =
         duplicate_count;

      result.discovery_time =
         discovery_time;

      result.elapsed_microseconds =
         elapsed_microseconds;

      result.broker_backed =
         broker_backed;

      result.injected =
         !broker_backed;

      result.connected =
         connected;

      result.completed =
         true;

      result.capital_safety_veto =
         false;

      result.valid =
         true;

      if(registered_count == 0 &&
         invalid_count == 0 &&
         duplicate_count == 0)
        {
         result.result =
            FTS_RECOVERY_DISCOVERY_RESULT_EMPTY;

         result.message =
            "Recovery discovery completed with no included broker positions.";

         m_statistics.empty_discoveries++;
        }
      else
      if(excluded_manual_count > 0 ||
         excluded_foreign_count > 0)
        {
         result.result =
            FTS_RECOVERY_DISCOVERY_RESULT_COMPLETED_WITH_EXCLUSIONS;

         result.message =
            StringFormat(
               "Recovery discovery completed. Registered=%d ManualExcluded=%d ForeignExcluded=%d.",
               registered_count,
               excluded_manual_count,
               excluded_foreign_count);
        }
      else
        {
         result.result =
            FTS_RECOVERY_DISCOVERY_RESULT_COMPLETED;

         result.message =
            StringFormat(
               "Recovery discovery completed with %d registered positions.",
               registered_count);
        }

      result.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateRecoveryDiscoveryResult(
            result,
            validation_error))
        {
         result.valid =
            false;

         result.completed =
            false;

         result.capital_safety_veto =
            true;

         result.error_message =
            validation_error;

         m_statistics.failed_discoveries++;
         m_statistics.internal_failures++;
         m_statistics.latest_failure_time =
            discovery_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      m_statistics.successful_discoveries++;
      m_statistics.latest_discovery_time =
         discovery_time;
      m_statistics.latest_success_time =
         discovery_time;
      m_statistics.last_error =
         "";

      return(true);
     }

public:
   CFTSRecoveryBrokerDiscovery()
     {
      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_discovery_run_id =
         1;

      m_next_discovery_id =
         1;

      m_initialization_time =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize discovery component.                                |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRecoveryConfig &configuration,
      string             &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Recovery Broker Discovery is already initialized.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            configuration_error;

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery Discovery initialization time.";

         return(false);
        }

      m_config =
         configuration;

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_discovery_run_id =
         1;

      m_next_discovery_id =
         1;

      m_initialization_time =
         current_time;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Discover positions from live broker state.                     |
   //+------------------------------------------------------------------+
   bool DiscoverFromBroker(
      CFTSRecoveryRegistry       &registry,
      SFTSRecoveryDiscoveryResult &result,
      string                     &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Broker Discovery is not initialized.";

         return(false);
        }

      if(!registry.IsInitialized())
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      if(m_next_discovery_run_id == 0)
        {
         error_message =
            "Recovery discovery-run identifier overflow.";

         return(false);
        }

      const ulong discovery_run_id =
         m_next_discovery_run_id;

      m_next_discovery_run_id++;

      const datetime discovery_time =
         FTSRecoverySafeCurrentTime();

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.discovery_attempts++;
      m_statistics.broker_discovery_attempts++;

      const bool connected =
         (bool)TerminalInfoInteger(
            TERMINAL_CONNECTED);

      if(m_config.require_terminal_connection &&
         !connected)
        {
         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         result.discovery_run_id =
            discovery_run_id;

         result.result =
            FTS_RECOVERY_DISCOVERY_RESULT_CONNECTION_UNAVAILABLE;

         result.discovery_time =
            discovery_time;

         result.elapsed_microseconds =
            elapsed;

         result.broker_backed =
            true;

         result.connected =
            false;

         result.completed =
            false;

         result.capital_safety_veto =
            true;

         result.valid =
            true;

         result.message =
            "Terminal connection is unavailable.";

         result.error_message =
            result.message;

         m_statistics.failed_discoveries++;
         m_statistics.connection_failures++;
         m_statistics.latest_failure_time =
            discovery_time;
         m_statistics.last_error =
            result.error_message;

         error_message =
            result.error_message;

         return(false);
        }

      registry.ClearBroker();

      const int source_count =
         PositionsTotal();

      if(source_count >
         m_config.maximum_broker_positions)
        {
         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         result.discovery_run_id =
            discovery_run_id;

         result.result =
            FTS_RECOVERY_DISCOVERY_RESULT_CAPACITY_REACHED;

         result.source_position_count =
            source_count;

         result.discovery_time =
            discovery_time;

         result.elapsed_microseconds =
            elapsed;

         result.broker_backed =
            true;

         result.connected =
            connected;

         result.completed =
            false;

         result.capital_safety_veto =
            true;

         result.valid =
            true;

         result.message =
            "Broker position count exceeds configured Recovery capacity.";

         result.error_message =
            result.message;

         m_statistics.failed_discoveries++;
         m_statistics.latest_failure_time =
            discovery_time;
         m_statistics.last_error =
            result.error_message;

         error_message =
            result.error_message;

         return(false);
        }

      int discovered_count =
         0;

      int registered_count =
         0;

      int excluded_manual_count =
         0;

      int excluded_foreign_count =
         0;

      int invalid_count =
         0;

      int duplicate_count =
         0;

      for(int position_index = 0;
          position_index < source_count;
          position_index++)
        {
         const ulong selected_ticket =
            PositionGetTicket(
               position_index);

         if(selected_ticket == 0)
           {
            invalid_count++;
            m_statistics.invalid_positions++;
            continue;
           }

         if(m_next_discovery_id == 0)
           {
            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            result.discovery_run_id =
               discovery_run_id;

            result.result =
               FTS_RECOVERY_DISCOVERY_RESULT_INTERNAL_ERROR;

            result.source_position_count =
               source_count;

            result.discovered_count =
               discovered_count;

            result.registered_count =
               registered_count;

            result.invalid_count =
               invalid_count;

            result.discovery_time =
               discovery_time;

            result.elapsed_microseconds =
               elapsed;

            result.broker_backed =
               true;

            result.connected =
               connected;

            result.completed =
               false;

            result.capital_safety_veto =
               true;

            result.valid =
               true;

            result.message =
               "Recovery broker discovery identifier overflow.";

            result.error_message =
               result.message;

            m_statistics.failed_discoveries++;
            m_statistics.internal_failures++;
            m_statistics.latest_failure_time =
               discovery_time;
            m_statistics.last_error =
               result.error_message;

            error_message =
               result.error_message;

            return(false);
           }

         SFTSRecoveryBrokerPosition broker_position;
         broker_position.Reset();

         string capture_error =
            "";

         if(!CaptureSelectedPosition(
               m_next_discovery_id,
               broker_position,
               capture_error))
           {
            invalid_count++;
            m_statistics.invalid_positions++;
            continue;
           }

         m_next_discovery_id++;

         discovered_count++;

         if(!ShouldInclude(
               broker_position))
           {
            if(broker_position.manual_position)
              {
               excluded_manual_count++;
               m_statistics.manual_positions_excluded++;
              }
            else
            if(broker_position.foreign_ea_position)
              {
               excluded_foreign_count++;
               m_statistics.foreign_positions_excluded++;
              }

            continue;
           }

         SFTSRecoveryRegistryOperationResult registry_result;
         registry_result.Reset();

         string registry_error =
            "";

         if(!registry.RegisterBrokerPosition(
               broker_position,
               registry_result,
               registry_error))
           {
            if(registry_result.duplicate)
              {
               duplicate_count++;
               m_statistics.duplicate_tickets++;
              }
            else
              {
               m_statistics.registry_failures++;
              }

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            result.discovery_run_id =
               discovery_run_id;

            result.result =
               registry_result.duplicate ?
               FTS_RECOVERY_DISCOVERY_RESULT_DUPLICATE_TICKET :
               FTS_RECOVERY_DISCOVERY_RESULT_REGISTRY_FAILED;

            result.source_position_count =
               source_count;

            result.discovered_count =
               discovered_count;

            result.registered_count =
               registered_count;

            result.excluded_manual_count =
               excluded_manual_count;

            result.excluded_foreign_count =
               excluded_foreign_count;

            result.invalid_count =
               invalid_count;

            result.duplicate_count =
               duplicate_count;

            result.discovery_time =
               discovery_time;

            result.elapsed_microseconds =
               elapsed;

            result.broker_backed =
               true;

            result.connected =
               connected;

            result.completed =
               false;

            result.capital_safety_veto =
               true;

            result.valid =
               true;

            result.message =
               registry_error;

            result.error_message =
               registry_error;

            m_statistics.failed_discoveries++;
            m_statistics.latest_failure_time =
               discovery_time;
            m_statistics.last_error =
               registry_error;

            error_message =
               registry_error;

            return(false);
           }

         registered_count++;
        }

      m_statistics.positions_examined +=
         (ulong)source_count;

      m_statistics.positions_registered +=
         (ulong)registered_count;

      if((ulong)source_count >
         m_statistics.peak_source_position_count)
        {
         m_statistics.peak_source_position_count =
            (ulong)source_count;
        }

      if((ulong)registered_count >
         m_statistics.peak_registered_position_count)
        {
         m_statistics.peak_registered_position_count =
            (ulong)registered_count;
        }

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      return(
         FinalizeResult(
            discovery_run_id,
            discovery_time,
            elapsed,
            true,
            connected,
            source_count,
            discovered_count,
            registered_count,
            excluded_manual_count,
            excluded_foreign_count,
            invalid_count,
            duplicate_count,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Discover positions from deterministic injected records.        |
   //+------------------------------------------------------------------+
   bool DiscoverInjected(
      SFTSRecoveryBrokerPosition &injected_positions[],
      const int                  injected_count,
      CFTSRecoveryRegistry      &registry,
      SFTSRecoveryDiscoveryResult &result,
      string                    &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Broker Discovery is not initialized.";

         return(false);
        }

      if(!registry.IsInitialized())
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      if(injected_count < 0 ||
         injected_count >
            ArraySize(injected_positions))
        {
         error_message =
            "Injected Recovery broker-position count is invalid.";

         return(false);
        }

      if(injected_count >
         m_config.maximum_broker_positions)
        {
         error_message =
            "Injected Recovery broker-position count exceeds configured capacity.";

         return(false);
        }

      if(m_next_discovery_run_id == 0)
        {
         error_message =
            "Recovery discovery-run identifier overflow.";

         return(false);
        }

      const ulong discovery_run_id =
         m_next_discovery_run_id;

      m_next_discovery_run_id++;

      const datetime discovery_time =
         FTSRecoverySafeCurrentTime();

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.discovery_attempts++;
      m_statistics.injected_discovery_attempts++;

      registry.ClearBroker();

      int discovered_count =
         0;

      int registered_count =
         0;

      int excluded_manual_count =
         0;

      int excluded_foreign_count =
         0;

      int invalid_count =
         0;

      int duplicate_count =
         0;

      for(int index = 0;
          index < injected_count;
          index++)
        {
         SFTSRecoveryBrokerPosition broker_position =
            injected_positions[index];

         if(broker_position.discovery_id == 0)
           {
            if(m_next_discovery_id == 0)
              {
               error_message =
                  "Recovery injected discovery identifier overflow.";

               return(false);
              }

            broker_position.discovery_id =
               m_next_discovery_id;

            m_next_discovery_id++;
           }

         if(broker_position.discovery_time <= 0)
            broker_position.discovery_time =
               discovery_time;

         ClassifyOwnership(
            broker_position);

         string validation_error =
            "";

         if(!FTSValidateRecoveryBrokerPosition(
               broker_position,
               validation_error))
           {
            invalid_count++;
            m_statistics.invalid_positions++;

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            result.discovery_run_id =
               discovery_run_id;

            result.result =
               FTS_RECOVERY_DISCOVERY_RESULT_INVALID_POSITION;

            result.source_position_count =
               injected_count;

            result.discovered_count =
               discovered_count;

            result.registered_count =
               registered_count;

            result.invalid_count =
               invalid_count;

            result.discovery_time =
               discovery_time;

            result.elapsed_microseconds =
               elapsed;

            result.injected =
               true;

            result.connected =
               broker_position.selected_from_broker;

            result.completed =
               false;

            result.capital_safety_veto =
               true;

            result.valid =
               true;

            result.message =
               validation_error;

            result.error_message =
               validation_error;

            m_statistics.failed_discoveries++;
            m_statistics.latest_failure_time =
               discovery_time;
            m_statistics.last_error =
               validation_error;

            error_message =
               validation_error;

            return(false);
           }

         discovered_count++;

         if(!ShouldInclude(
               broker_position))
           {
            if(broker_position.manual_position)
              {
               excluded_manual_count++;
               m_statistics.manual_positions_excluded++;
              }
            else
            if(broker_position.foreign_ea_position)
              {
               excluded_foreign_count++;
               m_statistics.foreign_positions_excluded++;
              }

            continue;
           }

         SFTSRecoveryRegistryOperationResult registry_result;
         registry_result.Reset();

         string registry_error =
            "";

         if(!registry.RegisterBrokerPosition(
               broker_position,
               registry_result,
               registry_error))
           {
            if(registry_result.duplicate)
              {
               duplicate_count++;
               m_statistics.duplicate_tickets++;
              }
            else
              {
               m_statistics.registry_failures++;
              }

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            result.discovery_run_id =
               discovery_run_id;

            result.result =
               registry_result.duplicate ?
               FTS_RECOVERY_DISCOVERY_RESULT_DUPLICATE_TICKET :
               FTS_RECOVERY_DISCOVERY_RESULT_REGISTRY_FAILED;

            result.source_position_count =
               injected_count;

            result.discovered_count =
               discovered_count;

            result.registered_count =
               registered_count;

            result.excluded_manual_count =
               excluded_manual_count;

            result.excluded_foreign_count =
               excluded_foreign_count;

            result.invalid_count =
               invalid_count;

            result.duplicate_count =
               duplicate_count;

            result.discovery_time =
               discovery_time;

            result.elapsed_microseconds =
               elapsed;

            result.injected =
               true;

            result.connected =
               true;

            result.completed =
               false;

            result.capital_safety_veto =
               true;

            result.valid =
               true;

            result.message =
               registry_error;

            result.error_message =
               registry_error;

            m_statistics.failed_discoveries++;
            m_statistics.latest_failure_time =
               discovery_time;
            m_statistics.last_error =
               registry_error;

            error_message =
               registry_error;

            return(false);
           }

         registered_count++;
        }

      m_statistics.positions_examined +=
         (ulong)injected_count;

      m_statistics.positions_registered +=
         (ulong)registered_count;

      if((ulong)injected_count >
         m_statistics.peak_source_position_count)
        {
         m_statistics.peak_source_position_count =
            (ulong)injected_count;
        }

      if((ulong)registered_count >
         m_statistics.peak_registered_position_count)
        {
         m_statistics.peak_registered_position_count =
            (ulong)registered_count;
        }

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      return(
         FinalizeResult(
            discovery_run_id,
            discovery_time,
            elapsed,
            false,
            true,
            injected_count,
            discovered_count,
            registered_count,
            excluded_manual_count,
            excluded_foreign_count,
            invalid_count,
            duplicate_count,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return Discovery statistics.                                   |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSRecoveryDiscoveryStatistics &statistics,
      string                          &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Broker Discovery is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(true);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   void Shutdown()
     {
      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_discovery_run_id =
         1;

      m_next_discovery_id =
         1;

      m_initialization_time =
         0;

      m_initialized =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Recovery position-mapping component.                             |
//+------------------------------------------------------------------+
class CFTSRecoveryPositionMapper
  {
private:
   SFTSRecoveryConfig            m_config;
   SFTSRecoveryItem              m_items[];
   SFTSRecoveryMappingStatistics m_statistics;

   ulong                         m_next_mapping_run_id;
   ulong                         m_next_recovery_item_id;

   int                           m_item_count;

   datetime                      m_initialization_time;
   datetime                      m_latest_mapping_time;

   bool                          m_initialized;
   bool                          m_mapping_available;

   //+------------------------------------------------------------------+
   //| Record mapping latency.                                         |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current_microseconds >= start_microseconds ?
         current_microseconds-start_microseconds :
         0;

      m_statistics.cumulative_mapping_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_mapping_microseconds)
        {
         m_statistics.maximum_mapping_microseconds =
            elapsed;
        }

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Return symbol point with safe fallback.                         |
   //+------------------------------------------------------------------+
   double ResolvePoint(
      const string symbol)
     {
      const double point =
         SymbolInfoDouble(
            symbol,
            SYMBOL_POINT);

      if(MathIsValidNumber(point) &&
         point >
            FTS_RECOVERY_NUMERIC_EPSILON)
         return(point);

      return(FTS_RECOVERY_NUMERIC_EPSILON);
     }

   //+------------------------------------------------------------------+
   //| Calculate price difference in points.                           |
   //+------------------------------------------------------------------+
   double PriceDifferencePoints(
      const string symbol,
      const double first_price,
      const double second_price)
     {
      if(first_price <= 0.0 ||
         second_price <= 0.0)
         return(0.0);

      return(
         MathAbs(
            first_price-
            second_price)/
         ResolvePoint(symbol));
     }

   //+------------------------------------------------------------------+
   //| Count expected ticket matches.                                  |
   //+------------------------------------------------------------------+
   int CountTicketMatches(
      SFTSRecoveryExpectedPosition &expected_positions[],
      const int expected_count,
      const ulong position_ticket,
      int &first_index)
     {
      first_index =
         -1;

      if(position_ticket == 0)
         return(0);

      int count =
         0;

      for(int index = 0;
          index < expected_count;
          index++)
        {
         if(expected_positions[index].position_ticket !=
            position_ticket)
            continue;

         if(first_index < 0)
            first_index =
               index;

         count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Count fallback identity matches.                                |
   //+------------------------------------------------------------------+
   int CountFallbackMatches(
      SFTSRecoveryExpectedPosition &expected_positions[],
      const int expected_count,
      SFTSRecoveryBrokerPosition &broker_position,
      int &first_index)
     {
      first_index =
         -1;

      int count =
         0;

      for(int index = 0;
          index < expected_count;
          index++)
        {
         if(expected_positions[index].symbol !=
            broker_position.symbol)
            continue;

         if(expected_positions[index].direction !=
            broker_position.direction)
            continue;

         if(m_config.enforce_magic_match &&
            expected_positions[index].magic_number !=
               broker_position.magic_number)
            continue;

         if(!expected_positions[index].expected_active)
            continue;

         if(first_index < 0)
            first_index =
               index;

         count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Append Recovery item.                                          |
   //+------------------------------------------------------------------+
   bool AppendItem(
      SFTSRecoveryItem &item,
      string           &error_message)
     {
      error_message =
         "";

      if(m_item_count >=
            m_config.maximum_recovery_items ||
         m_item_count >=
            FTS_MAX_RECOVERY_ITEMS)
        {
         error_message =
            "Recovery mapping item capacity reached.";

         return(false);
        }

      if(m_next_recovery_item_id == 0)
        {
         error_message =
            "Recovery item identifier overflow.";

         return(false);
        }

      if(item.recovery_item_id == 0)
        {
         item.recovery_item_id =
            m_next_recovery_item_id;

         m_next_recovery_item_id++;
        }

      string validation_error =
         "";

      if(!FTSValidateRecoveryItem(
            item,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      const int new_size =
         m_item_count+
         1;

      if(ArrayResize(
            m_items,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Recovery mapping storage.";

         return(false);
        }

      m_items[m_item_count] =
         item;

      m_item_count =
         new_size;

      if((ulong)m_item_count >
         m_statistics.peak_item_count)
        {
         m_statistics.peak_item_count =
            (ulong)m_item_count;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build matched or mismatched item.                               |
   //+------------------------------------------------------------------+
   void BuildComparisonItem(
      SFTSRecoveryBrokerPosition   &broker_position,
      SFTSRecoveryExpectedPosition &expected_position,
      const ENUM_FTS_RECOVERY_MATCH_RESULT match_result,
      SFTSRecoveryItem             &item)
     {
      item.Reset();

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      item.broker_discovery_id =
         broker_position.discovery_id;

      item.expected_id =
         expected_position.expected_id;

      item.position_ticket =
         broker_position.position_ticket;

      item.managed_position_id =
         expected_position.managed_position_id;

      item.lifecycle_id =
         expected_position.lifecycle_id;

      item.portfolio_position_id =
         expected_position.portfolio_position_id;

      item.symbol =
         broker_position.symbol;

      item.broker_direction =
         broker_position.direction;

      item.expected_direction =
         expected_position.direction;

      item.broker_magic_number =
         broker_position.magic_number;

      item.expected_magic_number =
         expected_position.magic_number;

      item.broker_volume =
         broker_position.volume;

      item.expected_volume =
         expected_position.expected_volume;

      item.volume_difference =
         MathAbs(
            broker_position.volume-
            expected_position.expected_volume);

      item.broker_open_price =
         broker_position.price_open;

      item.expected_open_price =
         expected_position.entry_price;

      item.price_difference_points =
         PriceDifferencePoints(
            broker_position.symbol,
            broker_position.price_open,
            expected_position.entry_price);

      item.discovery_time =
         broker_position.discovery_time;

      item.analysis_time =
         current_time;

      item.resolution_time =
         0;

      item.match_result =
         match_result;

      const bool symbol_matches =
         broker_position.symbol ==
         expected_position.symbol;

      const bool direction_matches =
         broker_position.direction ==
         expected_position.direction;

      const bool magic_matches =
         !m_config.enforce_magic_match ||
         broker_position.magic_number ==
         expected_position.magic_number;

      const bool volume_matches =
         item.volume_difference <=
         m_config.volume_tolerance;

      const bool price_matches =
         item.price_difference_points <=
         m_config.price_tolerance_points;

      const double stop_loss_difference =
         PriceDifferencePoints(
            broker_position.symbol,
            broker_position.stop_loss,
            expected_position.stop_loss);

      const double take_profit_difference =
         PriceDifferencePoints(
            broker_position.symbol,
            broker_position.take_profit,
            expected_position.take_profit);

      const bool stop_loss_matches =
         stop_loss_difference <=
         m_config.price_tolerance_points;

      const bool take_profit_matches =
         take_profit_difference <=
         m_config.price_tolerance_points;

      item.exact_match =
         symbol_matches &&
         direction_matches &&
         magic_matches &&
         volume_matches &&
         price_matches &&
         stop_loss_matches &&
         take_profit_matches;

      item.duplicate =
         false;

      item.foreign_exposure =
         broker_position.foreign_ea_position ||
         broker_position.manual_position;

      item.reconstructable =
         !item.foreign_exposure &&
         symbol_matches &&
         direction_matches &&
         magic_matches;

      item.resolved =
         item.exact_match;

      item.resolution_time =
         item.resolved ?
         current_time :
         0;

      if(item.exact_match)
        {
         item.item_type =
            FTS_RECOVERY_ITEM_MATCHED_POSITION;

         item.status =
            FTS_RECOVERY_ITEM_STATUS_MATCHED;

         item.match_result =
            FTS_RECOVERY_MATCH_EXACT;

         item.reason =
            FTS_RECOVERY_REASON_EXACT_MATCH;

         item.reconciliation_required =
            false;

         item.capital_safety_veto =
            false;

         item.message =
            StringFormat(
               "Exact Recovery match for ticket %I64u.",
               broker_position.position_ticket);
        }
      else
      if(!symbol_matches)
        {
         item.item_type =
            FTS_RECOVERY_ITEM_MISMATCHED_POSITION;

         item.status =
            FTS_RECOVERY_ITEM_STATUS_RECONCILIATION_REQUIRED;

         item.reason =
            FTS_RECOVERY_REASON_SYMBOL_MISMATCH;

         item.reconciliation_required =
            m_config.fail_on_symbol_mismatch;

         item.capital_safety_veto =
            item.reconciliation_required;

         item.message =
            "Recovery symbol mismatch detected.";
        }
      else
      if(!direction_matches)
        {
         item.item_type =
            FTS_RECOVERY_ITEM_MISMATCHED_POSITION;

         item.status =
            FTS_RECOVERY_ITEM_STATUS_RECONCILIATION_REQUIRED;

         item.reason =
            FTS_RECOVERY_REASON_DIRECTION_MISMATCH;

         item.reconciliation_required =
            m_config.fail_on_direction_mismatch;

         item.capital_safety_veto =
            item.reconciliation_required;

         item.message =
            "Recovery direction mismatch detected.";
        }
      else
      if(!magic_matches)
        {
         item.item_type =
            FTS_RECOVERY_ITEM_MISMATCHED_POSITION;

         item.status =
            FTS_RECOVERY_ITEM_STATUS_RECONCILIATION_REQUIRED;

         item.reason =
            FTS_RECOVERY_REASON_MAGIC_MISMATCH;

         item.reconciliation_required =
            m_config.fail_on_magic_mismatch;

         item.capital_safety_veto =
            item.reconciliation_required;

         item.message =
            "Recovery magic-number mismatch detected.";
        }
      else
      if(!volume_matches)
        {
         item.item_type =
            FTS_RECOVERY_ITEM_MISMATCHED_POSITION;

         item.status =
            FTS_RECOVERY_ITEM_STATUS_RECONCILIATION_REQUIRED;

         item.reason =
            FTS_RECOVERY_REASON_VOLUME_MISMATCH;

         item.reconciliation_required =
            m_config.fail_on_volume_mismatch;

         item.capital_safety_veto =
            item.reconciliation_required;

         item.message =
            "Recovery volume mismatch detected.";
        }
      else
      if(!price_matches)
        {
         item.item_type =
            FTS_RECOVERY_ITEM_MISMATCHED_POSITION;

         item.status =
            FTS_RECOVERY_ITEM_STATUS_RECONSTRUCTABLE;

         item.reason =
            FTS_RECOVERY_REASON_PRICE_MISMATCH;

         item.reconciliation_required =
            false;

         item.capital_safety_veto =
            false;

         item.message =
            "Recovery entry-price difference is outside configured tolerance.";
        }
      else
      if(!stop_loss_matches)
        {
         item.item_type =
            FTS_RECOVERY_ITEM_MISMATCHED_POSITION;

         item.status =
            FTS_RECOVERY_ITEM_STATUS_RECONSTRUCTABLE;

         item.reason =
            FTS_RECOVERY_REASON_STOP_LOSS_MISMATCH;

         item.reconciliation_required =
            false;

         item.capital_safety_veto =
            false;

         item.message =
            "Recovery stop-loss difference is outside configured tolerance.";
        }
      else
        {
         item.item_type =
            FTS_RECOVERY_ITEM_MISMATCHED_POSITION;

         item.status =
            FTS_RECOVERY_ITEM_STATUS_RECONSTRUCTABLE;

         item.reason =
            FTS_RECOVERY_REASON_TAKE_PROFIT_MISMATCH;

         item.reconciliation_required =
            false;

         item.capital_safety_veto =
            false;

         item.message =
            "Recovery take-profit difference is outside configured tolerance.";
        }

      item.valid =
         true;

      item.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Build unknown or foreign broker item.                           |
   //+------------------------------------------------------------------+
   void BuildUnmatchedBrokerItem(
      SFTSRecoveryBrokerPosition &broker_position,
      SFTSRecoveryItem           &item)
     {
      item.Reset();

      item.broker_discovery_id =
         broker_position.discovery_id;

      item.position_ticket =
         broker_position.position_ticket;

      item.symbol =
         broker_position.symbol;

      item.broker_direction =
         broker_position.direction;

      item.expected_direction =
         FTS_POSITION_DIRECTION_NONE;

      item.broker_magic_number =
         broker_position.magic_number;

      item.expected_magic_number =
         0;

      item.broker_volume =
         broker_position.volume;

      item.expected_volume =
         0.0;

      item.volume_difference =
         broker_position.volume;

      item.broker_open_price =
         broker_position.price_open;

      item.expected_open_price =
         0.0;

      item.price_difference_points =
         0.0;

      item.discovery_time =
         broker_position.discovery_time;

      item.analysis_time =
         FTSRecoverySafeCurrentTime();

      item.match_result =
         FTS_RECOVERY_MATCH_NOT_FOUND;

      item.exact_match =
         false;

      item.duplicate =
         false;

      item.reconstructable =
         false;

      item.resolved =
         false;

      if(broker_position.foreign_ea_position ||
         broker_position.manual_position)
        {
         item.item_type =
            FTS_RECOVERY_ITEM_FOREIGN_POSITION;

         item.status =
            FTS_RECOVERY_ITEM_STATUS_VALIDATED;

         item.reason =
            FTS_RECOVERY_REASON_FOREIGN_EXPOSURE;

         item.foreign_exposure =
            true;

         item.reconciliation_required =
            false;

         item.capital_safety_veto =
            false;

         item.message =
            "Foreign or manual broker position is not adopted by Recovery.";
        }
      else
        {
         item.item_type =
            FTS_RECOVERY_ITEM_UNKNOWN_BROKER_POSITION;

         item.status =
            FTS_RECOVERY_ITEM_STATUS_RECONCILIATION_REQUIRED;

         item.reason =
            FTS_RECOVERY_REASON_UNKNOWN_BROKER_POSITION;

         item.foreign_exposure =
            false;

         item.reconciliation_required =
            m_config.fail_on_unknown_fts_position;

         item.capital_safety_veto =
            item.reconciliation_required;

         item.message =
            "Unknown FTS-owned broker position requires Recovery analysis.";
        }

      item.valid =
         true;

      item.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Build duplicate match item.                                     |
   //+------------------------------------------------------------------+
   void BuildDuplicateItem(
      SFTSRecoveryBrokerPosition &broker_position,
      SFTSRecoveryItem           &item)
     {
      item.Reset();

      item.broker_discovery_id =
         broker_position.discovery_id;

      item.position_ticket =
         broker_position.position_ticket;

      item.symbol =
         broker_position.symbol;

      item.item_type =
         FTS_RECOVERY_ITEM_DUPLICATE_POSITION;

      item.status =
         FTS_RECOVERY_ITEM_STATUS_RECONCILIATION_REQUIRED;

      item.match_result =
         FTS_RECOVERY_MATCH_DUPLICATE;

      item.reason =
         FTS_RECOVERY_REASON_DUPLICATE_INTERNAL_ID;

      item.broker_direction =
         broker_position.direction;

      item.expected_direction =
         FTS_POSITION_DIRECTION_NONE;

      item.broker_magic_number =
         broker_position.magic_number;

      item.broker_volume =
         broker_position.volume;

      item.expected_volume =
         0.0;

      item.volume_difference =
         broker_position.volume;

      item.broker_open_price =
         broker_position.price_open;

      item.expected_open_price =
         0.0;

      item.price_difference_points =
         0.0;

      item.discovery_time =
         broker_position.discovery_time;

      item.analysis_time =
         FTSRecoverySafeCurrentTime();

      item.exact_match =
         false;

      item.duplicate =
         true;

      item.foreign_exposure =
         false;

      item.reconstructable =
         false;

      item.reconciliation_required =
         m_config.fail_on_duplicate_internal_id;

      item.capital_safety_veto =
         item.reconciliation_required;

      item.resolved =
         false;

      item.valid =
         true;

      item.message =
         "Ambiguous Recovery match detected.";

      item.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Build missing expected-position item.                           |
   //+------------------------------------------------------------------+
   void BuildMissingExpectedItem(
      SFTSRecoveryExpectedPosition &expected_position,
      SFTSRecoveryItem             &item)
     {
      item.Reset();

      item.expected_id =
         expected_position.expected_id;

      item.position_ticket =
         expected_position.position_ticket;

      item.managed_position_id =
         expected_position.managed_position_id;

      item.lifecycle_id =
         expected_position.lifecycle_id;

      item.portfolio_position_id =
         expected_position.portfolio_position_id;

      item.symbol =
         expected_position.symbol;

      item.item_type =
         FTS_RECOVERY_ITEM_MISSING_BROKER_POSITION;

      item.status =
         FTS_RECOVERY_ITEM_STATUS_RECONCILIATION_REQUIRED;

      item.match_result =
         FTS_RECOVERY_MATCH_NOT_FOUND;

      item.reason =
         FTS_RECOVERY_REASON_MISSING_BROKER_POSITION;

      item.broker_direction =
         FTS_POSITION_DIRECTION_NONE;

      item.expected_direction =
         expected_position.direction;

      item.broker_magic_number =
         0;

      item.expected_magic_number =
         expected_position.magic_number;

      item.broker_volume =
         0.0;

      item.expected_volume =
         expected_position.expected_volume;

      item.volume_difference =
         expected_position.expected_volume;

      item.broker_open_price =
         0.0;

      item.expected_open_price =
         expected_position.entry_price;

      item.price_difference_points =
         0.0;

      item.discovery_time =
         expected_position.capture_time;

      item.analysis_time =
         FTSRecoverySafeCurrentTime();

      item.exact_match =
         false;

      item.duplicate =
         false;

      item.foreign_exposure =
         false;

      item.reconstructable =
         false;

      item.reconciliation_required =
         m_config.fail_on_missing_fts_position;

      item.capital_safety_veto =
         item.reconciliation_required;

      item.resolved =
         false;

      item.valid =
         true;

      item.message =
         "Expected active FTS position is missing from broker state.";

      item.error_message =
         "";
     }

public:
   CFTSRecoveryPositionMapper()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_items);

      m_statistics.Reset();

      m_next_mapping_run_id =
         1;

      m_next_recovery_item_id =
         1;

      m_item_count =
         0;

      m_initialization_time =
         0;

      m_latest_mapping_time =
         0;

      m_initialized =
         false;

      m_mapping_available =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize Position Mapper.                                    |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRecoveryConfig &configuration,
      string             &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Recovery Position Mapper is already initialized.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            configuration_error;

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery Mapper initialization time.";

         return(false);
        }

      m_config =
         configuration;

      ArrayFree(
         m_items);

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_mapping_run_id =
         1;

      m_next_recovery_item_id =
         1;

      m_item_count =
         0;

      m_initialization_time =
         current_time;

      m_latest_mapping_time =
         0;

      m_initialized =
         true;

      m_mapping_available =
         false;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build all mappings.                                            |
   //+------------------------------------------------------------------+
   bool BuildMappings(
      CFTSRecoveryRegistry      &registry,
      SFTSRecoveryMappingResult &result,
      string                    &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Position Mapper is not initialized.";

         return(false);
        }

      if(!registry.IsInitialized())
        {
         error_message =
            "Recovery Registry is not initialized.";

         return(false);
        }

      if(m_next_mapping_run_id == 0)
        {
         error_message =
            "Recovery mapping-run identifier overflow.";

         return(false);
        }

      const ulong mapping_run_id =
         m_next_mapping_run_id;

      m_next_mapping_run_id++;

      const datetime mapping_time =
         FTSRecoverySafeCurrentTime();

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.mapping_attempts++;

      SFTSRecoveryBrokerPosition broker_positions[];
      int broker_count =
         0;

      string copy_error =
         "";

      if(!registry.CopyBrokerPositions(
            broker_positions,
            broker_count,
            copy_error))
        {
         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         result.mapping_run_id =
            mapping_run_id;

         result.result =
            FTS_RECOVERY_MAPPING_RESULT_REGISTRY_UNAVAILABLE;

         result.mapping_time =
            mapping_time;

         result.elapsed_microseconds =
            elapsed;

         result.capital_safety_veto =
            true;

         result.valid =
            true;

         result.message =
            copy_error;

         result.error_message =
            copy_error;

         m_statistics.failed_mappings++;
         m_statistics.latest_failure_time =
            mapping_time;
         m_statistics.last_error =
            copy_error;

         error_message =
            copy_error;

         return(false);
        }

      SFTSRecoveryExpectedPosition expected_positions[];
      int expected_count =
         0;

      if(!registry.CopyExpectedPositions(
            expected_positions,
            expected_count,
            copy_error))
        {
         ArrayFree(
            broker_positions);

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         result.mapping_run_id =
            mapping_run_id;

         result.result =
            FTS_RECOVERY_MAPPING_RESULT_REGISTRY_UNAVAILABLE;

         result.mapping_time =
            mapping_time;

         result.elapsed_microseconds =
            elapsed;

         result.capital_safety_veto =
            true;

         result.valid =
            true;

         result.message =
            copy_error;

         result.error_message =
            copy_error;

         m_statistics.failed_mappings++;
         m_statistics.latest_failure_time =
            mapping_time;
         m_statistics.last_error =
            copy_error;

         error_message =
            copy_error;

         return(false);
        }

      ArrayFree(
         m_items);

      m_item_count =
         0;

      bool expected_matched[];
      ArrayFree(
         expected_matched);

      if(expected_count > 0)
        {
         if(ArrayResize(
               expected_matched,
               expected_count) !=
            expected_count)
           {
            ArrayFree(
               broker_positions);

            ArrayFree(
               expected_positions);

            error_message =
               "Unable to allocate Recovery mapping markers.";

            return(false);
           }

         for(int index = 0;
             index < expected_count;
             index++)
           {
            expected_matched[index] =
               false;
           }
        }

      int exact_count =
         0;

      int partial_count =
         0;

      int mismatch_count =
         0;

      int duplicate_count =
         0;

      int unknown_count =
         0;

      int missing_count =
         0;

      int foreign_count =
         0;

      int reconciliation_count =
         0;

      for(int broker_index = 0;
          broker_index < broker_count;
          broker_index++)
        {
         int expected_index =
            -1;

         const int ticket_match_count =
            CountTicketMatches(
               expected_positions,
               expected_count,
               broker_positions[broker_index].position_ticket,
               expected_index);

         ENUM_FTS_RECOVERY_MATCH_RESULT selected_match_result =
            FTS_RECOVERY_MATCH_NONE;

         if(ticket_match_count == 1)
           {
            selected_match_result =
               FTS_RECOVERY_MATCH_TICKET_ONLY;

            m_statistics.ticket_matches++;
           }
         else
         if(ticket_match_count > 1)
           {
            SFTSRecoveryItem duplicate_item;
            BuildDuplicateItem(
               broker_positions[broker_index],
               duplicate_item);

            string append_error =
               "";

            if(!AppendItem(
                  duplicate_item,
                  append_error))
              {
               ArrayFree(broker_positions);
               ArrayFree(expected_positions);
               ArrayFree(expected_matched);

               error_message =
                  append_error;

               return(false);
              }

            duplicate_count++;
            reconciliation_count++;

            m_statistics.duplicate_matches++;
            m_statistics.reconciliation_items++;
            m_statistics.veto_items++;

            continue;
           }
         else
           {
            const int fallback_match_count =
               CountFallbackMatches(
                  expected_positions,
                  expected_count,
                  broker_positions[broker_index],
                  expected_index);

            if(fallback_match_count == 1)
              {
               selected_match_result =
                  FTS_RECOVERY_MATCH_SYMBOL_MAGIC_DIRECTION;

               m_statistics.fallback_matches++;
              }
            else
            if(fallback_match_count > 1)
              {
               SFTSRecoveryItem duplicate_item;
               BuildDuplicateItem(
                  broker_positions[broker_index],
                  duplicate_item);

               string append_error =
                  "";

               if(!AppendItem(
                     duplicate_item,
                     append_error))
                 {
                  ArrayFree(broker_positions);
                  ArrayFree(expected_positions);
                  ArrayFree(expected_matched);

                  error_message =
                     append_error;

                  return(false);
                 }

               duplicate_count++;
               reconciliation_count++;

               m_statistics.duplicate_matches++;
               m_statistics.reconciliation_items++;
               m_statistics.veto_items++;

               continue;
              }
           }

         if(expected_index >= 0)
           {
            SFTSRecoveryItem comparison_item;

            BuildComparisonItem(
               broker_positions[broker_index],
               expected_positions[expected_index],
               selected_match_result,
               comparison_item);

            string append_error =
               "";

            if(!AppendItem(
                  comparison_item,
                  append_error))
              {
               ArrayFree(broker_positions);
               ArrayFree(expected_positions);
               ArrayFree(expected_matched);

               error_message =
                  append_error;

               return(false);
              }

            expected_matched[expected_index] =
               true;

            if(comparison_item.exact_match)
              {
               exact_count++;
               m_statistics.exact_matches++;
              }
            else
            if(comparison_item.item_type ==
               FTS_RECOVERY_ITEM_MISMATCHED_POSITION)
              {
               if(comparison_item.reconciliation_required)
                 {
                  mismatch_count++;
                  reconciliation_count++;

                  m_statistics.mismatches++;
                  m_statistics.reconciliation_items++;

                  if(comparison_item.capital_safety_veto)
                     m_statistics.veto_items++;
                 }
               else
                 {
                  partial_count++;
                  m_statistics.partial_matches++;
                 }
              }
            else
              {
               partial_count++;
               m_statistics.partial_matches++;
              }

            continue;
           }

         SFTSRecoveryItem unmatched_item;

         BuildUnmatchedBrokerItem(
            broker_positions[broker_index],
            unmatched_item);

         string append_error =
            "";

         if(!AppendItem(
               unmatched_item,
               append_error))
           {
            ArrayFree(broker_positions);
            ArrayFree(expected_positions);
            ArrayFree(expected_matched);

            error_message =
               append_error;

            return(false);
           }

         if(unmatched_item.foreign_exposure)
           {
            foreign_count++;
            m_statistics.foreign_positions++;
           }
         else
           {
            unknown_count++;
            m_statistics.unknown_positions++;

            if(unmatched_item.reconciliation_required)
              {
               reconciliation_count++;
               m_statistics.reconciliation_items++;

               if(unmatched_item.capital_safety_veto)
                  m_statistics.veto_items++;
              }
           }
        }

      for(int expected_index = 0;
          expected_index < expected_count;
          expected_index++)
        {
         if(expected_matched[expected_index])
            continue;

         if(!expected_positions[expected_index].expected_active ||
            !expected_positions[expected_index].broker_confirmation_expected)
            continue;

         SFTSRecoveryItem missing_item;

         BuildMissingExpectedItem(
            expected_positions[expected_index],
            missing_item);

         string append_error =
            "";

         if(!AppendItem(
               missing_item,
               append_error))
           {
            ArrayFree(broker_positions);
            ArrayFree(expected_positions);
            ArrayFree(expected_matched);

            error_message =
               append_error;

            return(false);
           }

         missing_count++;
         m_statistics.missing_positions++;

         if(missing_item.reconciliation_required)
           {
            reconciliation_count++;
            m_statistics.reconciliation_items++;

            if(missing_item.capital_safety_veto)
               m_statistics.veto_items++;
           }
        }

      const bool reconciliation_required =
         reconciliation_count > 0;

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      result.mapping_run_id =
         mapping_run_id;

      result.broker_position_count =
         broker_count;

      result.expected_position_count =
         expected_count;

      result.recovery_item_count =
         m_item_count;

      result.exact_match_count =
         exact_count;

      result.partial_match_count =
         partial_count;

      result.mismatch_count =
         mismatch_count;

      result.duplicate_count =
         duplicate_count;

      result.unknown_position_count =
         unknown_count;

      result.missing_position_count =
         missing_count;

      result.foreign_position_count =
         foreign_count;

      result.reconciliation_count =
         reconciliation_count;

      result.mapping_time =
         mapping_time;

      result.elapsed_microseconds =
         elapsed;

      result.completed =
         true;

      result.reconciliation_required =
         reconciliation_required;

      result.capital_safety_veto =
         reconciliation_required;

      result.valid =
         true;

      if(m_item_count == 0)
        {
         result.result =
            FTS_RECOVERY_MAPPING_RESULT_EMPTY;

         result.message =
            "Recovery mapping completed with no broker or expected positions.";
        }
      else
      if(reconciliation_required)
        {
         result.result =
            FTS_RECOVERY_MAPPING_RESULT_RECONCILIATION_REQUIRED;

         result.message =
            StringFormat(
               "Recovery mapping requires reconciliation. Items=%d Reconciliation=%d.",
               m_item_count,
               reconciliation_count);
        }
      else
      if(partial_count > 0 ||
         foreign_count > 0)
        {
         result.result =
            FTS_RECOVERY_MAPPING_RESULT_COMPLETED_WITH_WARNING;

         result.message =
            StringFormat(
               "Recovery mapping completed with warnings. Exact=%d Partial=%d Foreign=%d.",
               exact_count,
               partial_count,
               foreign_count);
        }
      else
        {
         result.result =
            FTS_RECOVERY_MAPPING_RESULT_COMPLETED;

         result.message =
            StringFormat(
               "Recovery mapping completed with %d exact matches.",
               exact_count);
        }

      result.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateRecoveryMappingResult(
            result,
            validation_error))
        {
         result.valid =
            false;

         result.completed =
            false;

         result.capital_safety_veto =
            true;

         result.error_message =
            validation_error;

         m_statistics.failed_mappings++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            mapping_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         ArrayFree(broker_positions);
         ArrayFree(expected_positions);
         ArrayFree(expected_matched);

         return(false);
        }

      m_statistics.successful_mappings++;

      if(result.result ==
         FTS_RECOVERY_MAPPING_RESULT_COMPLETED_WITH_WARNING)
         m_statistics.warning_mappings++;

      if(reconciliation_required)
        {
         m_statistics.reconciliation_mappings++;
         m_statistics.latest_reconciliation_time =
            mapping_time;
        }

      m_statistics.latest_mapping_time =
         mapping_time;

      m_statistics.latest_success_time =
         mapping_time;

      m_statistics.last_error =
         "";

      m_latest_mapping_time =
         mapping_time;

      m_mapping_available =
         true;

      ArrayFree(broker_positions);
      ArrayFree(expected_positions);
      ArrayFree(expected_matched);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy generated Recovery items.                                 |
   //+------------------------------------------------------------------+
   bool CopyItems(
      SFTSRecoveryItem &items[],
      int              &copied_count,
      string           &error_message)
     {
      ArrayFree(
         items);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Position Mapper is not initialized.";

         return(false);
        }

      if(!m_mapping_available)
        {
         error_message =
            "Recovery mapping is not available.";

         return(false);
        }

      if(m_item_count == 0)
         return(true);

      if(ArrayResize(
            items,
            m_item_count) !=
         m_item_count)
        {
         error_message =
            "Unable to allocate Recovery item copy.";

         return(false);
        }

      for(int index = 0;
          index < m_item_count;
          index++)
        {
         items[index] =
            m_items[index];
        }

      copied_count =
         m_item_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query Recovery item by ID.                                     |
   //+------------------------------------------------------------------+
   bool GetItemById(
      const ulong recovery_item_id,
      SFTSRecoveryItem &item,
      string           &error_message)
     {
      item.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Position Mapper is not initialized.";

         return(false);
        }

      if(!m_mapping_available)
        {
         error_message =
            "Recovery mapping is not available.";

         return(false);
        }

      for(int index = 0;
          index < m_item_count;
          index++)
        {
         if(m_items[index].recovery_item_id !=
            recovery_item_id)
            continue;

         item =
            m_items[index];

         return(true);
        }

      error_message =
         "Recovery item was not found.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return Mapping statistics.                                     |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSRecoveryMappingStatistics &statistics,
      string                        &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Position Mapper is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(true);
     }

   int ItemCount()
     {
      return(m_item_count);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool IsMappingAvailable()
     {
      return(m_mapping_available);
     }

   void Clear()
     {
      ArrayFree(
         m_items);

      m_item_count =
         0;

      m_mapping_available =
         false;
     }

   void Shutdown()
     {
      Clear();

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_mapping_run_id =
         1;

      m_next_recovery_item_id =
         1;

      m_initialization_time =
         0;

      m_latest_mapping_time =
         0;

      m_initialized =
         false;
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 22 Part 3 - Decision and Reconstruction Planning           |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Recovery decision-evaluation result.                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_DECISION_EVALUATION_RESULT
  {
   FTS_RECOVERY_DECISION_EVALUATION_NONE = 0,
   FTS_RECOVERY_DECISION_EVALUATION_COMPLETED,
   FTS_RECOVERY_DECISION_EVALUATION_COMPLETED_WITH_WARNING,
   FTS_RECOVERY_DECISION_EVALUATION_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_DECISION_EVALUATION_VETOED,
   FTS_RECOVERY_DECISION_EVALUATION_MAPPING_UNAVAILABLE,
   FTS_RECOVERY_DECISION_EVALUATION_CAPACITY_REACHED,
   FTS_RECOVERY_DECISION_EVALUATION_VALIDATION_FAILED,
   FTS_RECOVERY_DECISION_EVALUATION_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Reconstruction target action.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_RECONSTRUCTION_ACTION
  {
   FTS_RECOVERY_RECONSTRUCTION_NONE = 0,
   FTS_RECOVERY_RECONSTRUCTION_ACCEPT_EXISTING,
   FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE,
   FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE,
   FTS_RECOVERY_RECONSTRUCTION_MARK_RECONCILIATION,
   FTS_RECOVERY_RECONSTRUCTION_IGNORE,
   FTS_RECOVERY_RECONSTRUCTION_REJECT,
   FTS_RECOVERY_RECONSTRUCTION_ABORT
  };

//+------------------------------------------------------------------+
//| Reconstruction-plan status.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_RECONSTRUCTION_STATUS
  {
   FTS_RECOVERY_RECONSTRUCTION_STATUS_NONE = 0,
   FTS_RECOVERY_RECONSTRUCTION_STATUS_PLANNED,
   FTS_RECOVERY_RECONSTRUCTION_STATUS_VALIDATED,
   FTS_RECOVERY_RECONSTRUCTION_STATUS_READY,
   FTS_RECOVERY_RECONSTRUCTION_STATUS_BLOCKED,
   FTS_RECOVERY_RECONSTRUCTION_STATUS_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_RECONSTRUCTION_STATUS_REJECTED,
   FTS_RECOVERY_RECONSTRUCTION_STATUS_COMPLETED,
   FTS_RECOVERY_RECONSTRUCTION_STATUS_FAILED
  };

//+------------------------------------------------------------------+
//| Reconstruction build result.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_RECONSTRUCTION_RESULT
  {
   FTS_RECOVERY_RECONSTRUCTION_RESULT_NONE = 0,
   FTS_RECOVERY_RECONSTRUCTION_RESULT_COMPLETED,
   FTS_RECOVERY_RECONSTRUCTION_RESULT_COMPLETED_WITH_WARNING,
   FTS_RECOVERY_RECONSTRUCTION_RESULT_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_RECONSTRUCTION_RESULT_VETOED,
   FTS_RECOVERY_RECONSTRUCTION_RESULT_DECISIONS_UNAVAILABLE,
   FTS_RECOVERY_RECONSTRUCTION_RESULT_CAPACITY_REACHED,
   FTS_RECOVERY_RECONSTRUCTION_RESULT_VALIDATION_FAILED,
   FTS_RECOVERY_RECONSTRUCTION_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Decision-evaluation operation result.                            |
//+------------------------------------------------------------------+
struct SFTSRecoveryDecisionEvaluationResult
  {
   ulong evaluation_run_id;

   ENUM_FTS_RECOVERY_DECISION_EVALUATION_RESULT result;

   int source_item_count;
   int decision_count;

   int accepted_count;
   int reconstruction_count;
   int internal_update_count;
   int reconciliation_count;
   int ignored_foreign_count;
   int duplicate_rejection_count;
   int fail_closed_count;
   int abort_count;

   datetime evaluation_time;

   ulong elapsed_microseconds;

   bool completed;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      evaluation_run_id =
         0;

      result =
         FTS_RECOVERY_DECISION_EVALUATION_NONE;

      source_item_count =
         0;

      decision_count =
         0;

      accepted_count =
         0;

      reconstruction_count =
         0;

      internal_update_count =
         0;

      reconciliation_count =
         0;

      ignored_foreign_count =
         0;

      duplicate_rejection_count =
         0;

      fail_closed_count =
         0;

      abort_count =
         0;

      evaluation_time =
         0;

      elapsed_microseconds =
         0;

      completed =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Canonical reconstruction target.                                 |
//+------------------------------------------------------------------+
struct SFTSRecoveryReconstructionPlan
  {
   ulong plan_id;
   ulong decision_id;
   ulong recovery_item_id;

   ulong broker_discovery_id;
   ulong expected_id;

   ulong position_ticket;
   ulong broker_identifier;

   ulong managed_position_id;
   ulong lifecycle_id;
   ulong portfolio_position_id;
   ulong execution_record_id;

   string symbol;

   ENUM_FTS_RECOVERY_RECONSTRUCTION_ACTION action;
   ENUM_FTS_RECOVERY_RECONSTRUCTION_STATUS status;
   ENUM_FTS_RECOVERY_REASON reason;

   ENUM_FTS_POSITION_DIRECTION direction;

   long magic_number;

   double initial_volume;
   double current_volume;

   double entry_price;
   double current_price;
   double stop_loss;
   double take_profit;

   double floating_profit;
   double swap;

   datetime broker_open_time;
   datetime broker_update_time;
   datetime plan_time;
   datetime completion_time;

   bool broker_record_available;
   bool expected_record_available;

   bool rebuild_position_management;
   bool rebuild_trade_lifecycle;
   bool rebuild_portfolio;

   bool exposure_increasing;
   bool broker_mutation_required;
   bool reconstruction_allowed;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool completed;
   bool successful;
   bool valid;

   string summary;
   string error_message;

   void Reset()
     {
      plan_id =
         0;

      decision_id =
         0;

      recovery_item_id =
         0;

      broker_discovery_id =
         0;

      expected_id =
         0;

      position_ticket =
         0;

      broker_identifier =
         0;

      managed_position_id =
         0;

      lifecycle_id =
         0;

      portfolio_position_id =
         0;

      execution_record_id =
         0;

      symbol =
         "";

      action =
         FTS_RECOVERY_RECONSTRUCTION_NONE;

      status =
         FTS_RECOVERY_RECONSTRUCTION_STATUS_NONE;

      reason =
         FTS_RECOVERY_REASON_NONE;

      direction =
         FTS_POSITION_DIRECTION_NONE;

      magic_number =
         0;

      initial_volume =
         0.0;

      current_volume =
         0.0;

      entry_price =
         0.0;

      current_price =
         0.0;

      stop_loss =
         0.0;

      take_profit =
         0.0;

      floating_profit =
         0.0;

      swap =
         0.0;

      broker_open_time =
         0;

      broker_update_time =
         0;

      plan_time =
         0;

      completion_time =
         0;

      broker_record_available =
         false;

      expected_record_available =
         false;

      rebuild_position_management =
         false;

      rebuild_trade_lifecycle =
         false;

      rebuild_portfolio =
         false;

      exposure_increasing =
         false;

      broker_mutation_required =
         false;

      reconstruction_allowed =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      completed =
         false;

      successful =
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
//| Reconstruction build operation result.                           |
//+------------------------------------------------------------------+
struct SFTSRecoveryReconstructionBuildResult
  {
   ulong build_run_id;

   ENUM_FTS_RECOVERY_RECONSTRUCTION_RESULT result;

   int decision_count;
   int plan_count;

   int ready_count;
   int accepted_count;
   int create_count;
   int update_count;
   int reconciliation_count;
   int ignored_count;
   int rejected_count;
   int blocked_count;

   datetime build_time;

   ulong elapsed_microseconds;

   bool completed;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      build_run_id =
         0;

      result =
         FTS_RECOVERY_RECONSTRUCTION_RESULT_NONE;

      decision_count =
         0;

      plan_count =
         0;

      ready_count =
         0;

      accepted_count =
         0;

      create_count =
         0;

      update_count =
         0;

      reconciliation_count =
         0;

      ignored_count =
         0;

      rejected_count =
         0;

      blocked_count =
         0;

      build_time =
         0;

      elapsed_microseconds =
         0;

      completed =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Decision Engine statistics.                                      |
//+------------------------------------------------------------------+
struct SFTSRecoveryDecisionStatistics
  {
   ulong evaluation_attempts;
   ulong successful_evaluations;
   ulong warning_evaluations;
   ulong reconciliation_evaluations;
   ulong veto_evaluations;
   ulong failed_evaluations;

   ulong decisions_created;
   ulong accepted_decisions;
   ulong reconstruction_decisions;
   ulong internal_update_decisions;
   ulong reconciliation_decisions;
   ulong ignored_foreign_decisions;
   ulong duplicate_rejection_decisions;
   ulong fail_closed_decisions;
   ulong abort_decisions;

   ulong maximum_attempt_rejections;
   ulong validation_failures;
   ulong capacity_failures;
   ulong internal_failures;

   ulong peak_decision_count;

   ulong cumulative_evaluation_microseconds;
   ulong maximum_evaluation_microseconds;

   datetime initialization_time;
   datetime latest_evaluation_time;
   datetime latest_success_time;
   datetime latest_reconciliation_time;
   datetime latest_veto_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      evaluation_attempts =
         0;

      successful_evaluations =
         0;

      warning_evaluations =
         0;

      reconciliation_evaluations =
         0;

      veto_evaluations =
         0;

      failed_evaluations =
         0;

      decisions_created =
         0;

      accepted_decisions =
         0;

      reconstruction_decisions =
         0;

      internal_update_decisions =
         0;

      reconciliation_decisions =
         0;

      ignored_foreign_decisions =
         0;

      duplicate_rejection_decisions =
         0;

      fail_closed_decisions =
         0;

      abort_decisions =
         0;

      maximum_attempt_rejections =
         0;

      validation_failures =
         0;

      capacity_failures =
         0;

      internal_failures =
         0;

      peak_decision_count =
         0;

      cumulative_evaluation_microseconds =
         0;

      maximum_evaluation_microseconds =
         0;

      initialization_time =
         0;

      latest_evaluation_time =
         0;

      latest_success_time =
         0;

      latest_reconciliation_time =
         0;

      latest_veto_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }

   double SuccessRatePercent()
     {
      if(evaluation_attempts == 0)
         return(0.0);

      return(
         (double)successful_evaluations/
         (double)evaluation_attempts*
         100.0);
     }

   double AverageEvaluationMicroseconds()
     {
      if(evaluation_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_evaluation_microseconds/
         (double)evaluation_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Reconstruction Planner statistics.                               |
//+------------------------------------------------------------------+
struct SFTSRecoveryReconstructionStatistics
  {
   ulong build_attempts;
   ulong successful_builds;
   ulong warning_builds;
   ulong reconciliation_builds;
   ulong veto_builds;
   ulong failed_builds;

   ulong plans_created;
   ulong accepted_plans;
   ulong create_internal_plans;
   ulong update_internal_plans;
   ulong reconciliation_plans;
   ulong ignored_plans;
   ulong rejected_plans;
   ulong blocked_plans;

   ulong broker_records_loaded;
   ulong expected_records_loaded;
   ulong missing_broker_records;
   ulong missing_expected_records;

   ulong validation_failures;
   ulong capacity_failures;
   ulong internal_failures;

   ulong peak_plan_count;

   ulong cumulative_build_microseconds;
   ulong maximum_build_microseconds;

   datetime initialization_time;
   datetime latest_build_time;
   datetime latest_success_time;
   datetime latest_reconciliation_time;
   datetime latest_veto_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      build_attempts =
         0;

      successful_builds =
         0;

      warning_builds =
         0;

      reconciliation_builds =
         0;

      veto_builds =
         0;

      failed_builds =
         0;

      plans_created =
         0;

      accepted_plans =
         0;

      create_internal_plans =
         0;

      update_internal_plans =
         0;

      reconciliation_plans =
         0;

      ignored_plans =
         0;

      rejected_plans =
         0;

      blocked_plans =
         0;

      broker_records_loaded =
         0;

      expected_records_loaded =
         0;

      missing_broker_records =
         0;

      missing_expected_records =
         0;

      validation_failures =
         0;

      capacity_failures =
         0;

      internal_failures =
         0;

      peak_plan_count =
         0;

      cumulative_build_microseconds =
         0;

      maximum_build_microseconds =
         0;

      initialization_time =
         0;

      latest_build_time =
         0;

      latest_success_time =
         0;

      latest_reconciliation_time =
         0;

      latest_veto_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }

   double SuccessRatePercent()
     {
      if(build_attempts == 0)
         return(0.0);

      return(
         (double)successful_builds/
         (double)build_attempts*
         100.0);
     }

   double AverageBuildMicroseconds()
     {
      if(build_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_build_microseconds/
         (double)build_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Convert decision evaluation result to text.                      |
//+------------------------------------------------------------------+
string FTSRecoveryDecisionEvaluationResultToString(
   const ENUM_FTS_RECOVERY_DECISION_EVALUATION_RESULT result)
  {
   switch(result)
     {
      case FTS_RECOVERY_DECISION_EVALUATION_NONE:
         return("NONE");

      case FTS_RECOVERY_DECISION_EVALUATION_COMPLETED:
         return("COMPLETED");

      case FTS_RECOVERY_DECISION_EVALUATION_COMPLETED_WITH_WARNING:
         return("COMPLETED_WITH_WARNING");

      case FTS_RECOVERY_DECISION_EVALUATION_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_RECOVERY_DECISION_EVALUATION_VETOED:
         return("VETOED");

      case FTS_RECOVERY_DECISION_EVALUATION_MAPPING_UNAVAILABLE:
         return("MAPPING_UNAVAILABLE");

      case FTS_RECOVERY_DECISION_EVALUATION_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_RECOVERY_DECISION_EVALUATION_VALIDATION_FAILED:
         return("VALIDATION_FAILED");

      case FTS_RECOVERY_DECISION_EVALUATION_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert reconstruction action to text.                           |
//+------------------------------------------------------------------+
string FTSRecoveryReconstructionActionToString(
   const ENUM_FTS_RECOVERY_RECONSTRUCTION_ACTION action)
  {
   switch(action)
     {
      case FTS_RECOVERY_RECONSTRUCTION_NONE:
         return("NONE");

      case FTS_RECOVERY_RECONSTRUCTION_ACCEPT_EXISTING:
         return("ACCEPT_EXISTING");

      case FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE:
         return("CREATE_INTERNAL_STATE");

      case FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE:
         return("UPDATE_INTERNAL_STATE");

      case FTS_RECOVERY_RECONSTRUCTION_MARK_RECONCILIATION:
         return("MARK_RECONCILIATION");

      case FTS_RECOVERY_RECONSTRUCTION_IGNORE:
         return("IGNORE");

      case FTS_RECOVERY_RECONSTRUCTION_REJECT:
         return("REJECT");

      case FTS_RECOVERY_RECONSTRUCTION_ABORT:
         return("ABORT");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert reconstruction status to text.                           |
//+------------------------------------------------------------------+
string FTSRecoveryReconstructionStatusToString(
   const ENUM_FTS_RECOVERY_RECONSTRUCTION_STATUS status)
  {
   switch(status)
     {
      case FTS_RECOVERY_RECONSTRUCTION_STATUS_NONE:
         return("NONE");

      case FTS_RECOVERY_RECONSTRUCTION_STATUS_PLANNED:
         return("PLANNED");

      case FTS_RECOVERY_RECONSTRUCTION_STATUS_VALIDATED:
         return("VALIDATED");

      case FTS_RECOVERY_RECONSTRUCTION_STATUS_READY:
         return("READY");

      case FTS_RECOVERY_RECONSTRUCTION_STATUS_BLOCKED:
         return("BLOCKED");

      case FTS_RECOVERY_RECONSTRUCTION_STATUS_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_RECOVERY_RECONSTRUCTION_STATUS_REJECTED:
         return("REJECTED");

      case FTS_RECOVERY_RECONSTRUCTION_STATUS_COMPLETED:
         return("COMPLETED");

      case FTS_RECOVERY_RECONSTRUCTION_STATUS_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert reconstruction result to text.                           |
//+------------------------------------------------------------------+
string FTSRecoveryReconstructionResultToString(
   const ENUM_FTS_RECOVERY_RECONSTRUCTION_RESULT result)
  {
   switch(result)
     {
      case FTS_RECOVERY_RECONSTRUCTION_RESULT_NONE:
         return("NONE");

      case FTS_RECOVERY_RECONSTRUCTION_RESULT_COMPLETED:
         return("COMPLETED");

      case FTS_RECOVERY_RECONSTRUCTION_RESULT_COMPLETED_WITH_WARNING:
         return("COMPLETED_WITH_WARNING");

      case FTS_RECOVERY_RECONSTRUCTION_RESULT_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_RECOVERY_RECONSTRUCTION_RESULT_VETOED:
         return("VETOED");

      case FTS_RECOVERY_RECONSTRUCTION_RESULT_DECISIONS_UNAVAILABLE:
         return("DECISIONS_UNAVAILABLE");

      case FTS_RECOVERY_RECONSTRUCTION_RESULT_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_RECOVERY_RECONSTRUCTION_RESULT_VALIDATION_FAILED:
         return("VALIDATION_FAILED");

      case FTS_RECOVERY_RECONSTRUCTION_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate decision-evaluation result.                             |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryDecisionEvaluationResult(
   SFTSRecoveryDecisionEvaluationResult &evaluation_result,
   string                               &error_message)
  {
   error_message =
      "";

   if(!evaluation_result.valid)
     {
      error_message =
         "Recovery decision-evaluation result is not marked valid.";

      return(false);
     }

   if(evaluation_result.evaluation_run_id == 0 ||
      evaluation_result.evaluation_time <= 0)
     {
      error_message =
         "Recovery decision-evaluation identity is invalid.";

      return(false);
     }

   if(evaluation_result.result <=
         FTS_RECOVERY_DECISION_EVALUATION_NONE ||
      evaluation_result.result >
         FTS_RECOVERY_DECISION_EVALUATION_INTERNAL_ERROR)
     {
      error_message =
         "Recovery decision-evaluation classification is invalid.";

      return(false);
     }

   if(evaluation_result.source_item_count < 0 ||
      evaluation_result.decision_count < 0 ||
      evaluation_result.accepted_count < 0 ||
      evaluation_result.reconstruction_count < 0 ||
      evaluation_result.internal_update_count < 0 ||
      evaluation_result.reconciliation_count < 0 ||
      evaluation_result.ignored_foreign_count < 0 ||
      evaluation_result.duplicate_rejection_count < 0 ||
      evaluation_result.fail_closed_count < 0 ||
      evaluation_result.abort_count < 0)
     {
      error_message =
         "Recovery decision-evaluation counts cannot be negative.";

      return(false);
     }

   const int classified_count =
      evaluation_result.accepted_count+
      evaluation_result.reconstruction_count+
      evaluation_result.internal_update_count+
      evaluation_result.reconciliation_count+
      evaluation_result.ignored_foreign_count+
      evaluation_result.duplicate_rejection_count+
      evaluation_result.fail_closed_count+
      evaluation_result.abort_count;

   if(classified_count !=
      evaluation_result.decision_count)
     {
      error_message =
         "Recovery decision classifications do not equal decision count.";

      return(false);
     }

   if(evaluation_result.decision_count >
      evaluation_result.source_item_count)
     {
      error_message =
         "Recovery decision count exceeds source-item count.";

      return(false);
     }

   if(evaluation_result.reconciliation_required &&
      !evaluation_result.capital_safety_veto)
     {
      error_message =
         "Recovery decision reconciliation lacks capital-safety veto.";

      return(false);
     }

   if(evaluation_result.completed)
     {
      const bool completed_result =
         evaluation_result.result ==
            FTS_RECOVERY_DECISION_EVALUATION_COMPLETED ||
         evaluation_result.result ==
            FTS_RECOVERY_DECISION_EVALUATION_COMPLETED_WITH_WARNING ||
         evaluation_result.result ==
            FTS_RECOVERY_DECISION_EVALUATION_RECONCILIATION_REQUIRED ||
         evaluation_result.result ==
            FTS_RECOVERY_DECISION_EVALUATION_VETOED;

      if(!completed_result)
        {
         error_message =
            "Completed Recovery decision evaluation has failure classification.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate reconstruction plan.                                    |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryReconstructionPlan(
   SFTSRecoveryReconstructionPlan &plan,
   string                         &error_message)
  {
   error_message =
      "";

   if(!plan.valid)
     {
      error_message =
         "Recovery reconstruction plan is not marked valid.";

      return(false);
     }

   if(plan.plan_id == 0 ||
      plan.decision_id == 0 ||
      plan.recovery_item_id == 0 ||
      plan.plan_time <= 0)
     {
      error_message =
         "Recovery reconstruction-plan identity is invalid.";

      return(false);
     }

   if(plan.action <=
         FTS_RECOVERY_RECONSTRUCTION_NONE ||
      plan.action >
         FTS_RECOVERY_RECONSTRUCTION_ABORT)
     {
      error_message =
         "Recovery reconstruction action is invalid.";

      return(false);
     }

   if(plan.status <=
         FTS_RECOVERY_RECONSTRUCTION_STATUS_NONE ||
      plan.status >
         FTS_RECOVERY_RECONSTRUCTION_STATUS_FAILED)
     {
      error_message =
         "Recovery reconstruction status is invalid.";

      return(false);
     }

   if(plan.reason <=
         FTS_RECOVERY_REASON_NONE ||
      plan.reason >
         FTS_RECOVERY_REASON_INTERNAL_ERROR)
     {
      error_message =
         "Recovery reconstruction reason is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(plan.initial_volume) ||
      !MathIsValidNumber(plan.current_volume) ||
      !MathIsValidNumber(plan.entry_price) ||
      !MathIsValidNumber(plan.current_price) ||
      !MathIsValidNumber(plan.stop_loss) ||
      !MathIsValidNumber(plan.take_profit) ||
      !MathIsValidNumber(plan.floating_profit) ||
      !MathIsValidNumber(plan.swap))
     {
      error_message =
         "Recovery reconstruction plan contains invalid numeric values.";

      return(false);
     }

   if(plan.initial_volume < 0.0 ||
      plan.current_volume < 0.0)
     {
      error_message =
         "Recovery reconstruction-plan volume cannot be negative.";

      return(false);
     }

   if(plan.broker_record_available)
     {
      if(plan.position_ticket == 0 ||
         StringLen(plan.symbol) == 0 ||
         plan.direction ==
            FTS_POSITION_DIRECTION_NONE ||
         plan.current_volume <=
            FTS_RECOVERY_NUMERIC_EPSILON ||
         plan.entry_price <= 0.0 ||
         plan.current_price <= 0.0 ||
         plan.broker_open_time <= 0)
        {
         error_message =
            "Broker-backed Recovery reconstruction plan lacks broker state.";

         return(false);
        }
     }

   if(plan.action ==
         FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE ||
      plan.action ==
         FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE)
     {
      if(!plan.broker_record_available ||
         !plan.reconstruction_allowed ||
         plan.broker_mutation_required ||
         plan.exposure_increasing)
        {
         error_message =
            "Recovery reconstruction plan violates reconstruction safety rules.";

         return(false);
        }

      if(!plan.rebuild_position_management &&
         !plan.rebuild_trade_lifecycle &&
         !plan.rebuild_portfolio)
        {
         error_message =
            "Recovery reconstruction plan has no target component.";

         return(false);
        }
     }

   if(plan.reconciliation_required &&
      !plan.capital_safety_veto)
     {
      error_message =
         "Recovery reconstruction reconciliation lacks veto.";

      return(false);
     }

   if(plan.status ==
         FTS_RECOVERY_RECONSTRUCTION_STATUS_READY &&
      (!plan.reconstruction_allowed ||
       plan.capital_safety_veto ||
       plan.reconciliation_required))
     {
      error_message =
         "READY Recovery reconstruction plan contains a blocking condition.";

      return(false);
     }

   if(plan.completed &&
      plan.completion_time <= 0)
     {
      error_message =
         "Completed Recovery reconstruction plan lacks completion time.";

      return(false);
     }

   if(plan.successful &&
      !plan.completed)
     {
      error_message =
         "Successful Recovery reconstruction plan is not completed.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate reconstruction-build result.                            |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryReconstructionBuildResult(
   SFTSRecoveryReconstructionBuildResult &build_result,
   string                                &error_message)
  {
   error_message =
      "";

   if(!build_result.valid)
     {
      error_message =
         "Recovery reconstruction-build result is not marked valid.";

      return(false);
     }

   if(build_result.build_run_id == 0 ||
      build_result.build_time <= 0)
     {
      error_message =
         "Recovery reconstruction-build identity is invalid.";

      return(false);
     }

   if(build_result.result <=
         FTS_RECOVERY_RECONSTRUCTION_RESULT_NONE ||
      build_result.result >
         FTS_RECOVERY_RECONSTRUCTION_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Recovery reconstruction-build classification is invalid.";

      return(false);
     }

   if(build_result.decision_count < 0 ||
      build_result.plan_count < 0 ||
      build_result.ready_count < 0 ||
      build_result.accepted_count < 0 ||
      build_result.create_count < 0 ||
      build_result.update_count < 0 ||
      build_result.reconciliation_count < 0 ||
      build_result.ignored_count < 0 ||
      build_result.rejected_count < 0 ||
      build_result.blocked_count < 0)
     {
      error_message =
         "Recovery reconstruction-build counts cannot be negative.";

      return(false);
     }

   const int classified_count =
      build_result.accepted_count+
      build_result.create_count+
      build_result.update_count+
      build_result.reconciliation_count+
      build_result.ignored_count+
      build_result.rejected_count+
      build_result.blocked_count;

   if(classified_count !=
      build_result.plan_count)
     {
      error_message =
         "Recovery reconstruction classifications do not equal plan count.";

      return(false);
     }

   if(build_result.plan_count >
      build_result.decision_count)
     {
      error_message =
         "Recovery reconstruction plan count exceeds decision count.";

      return(false);
     }

   if(build_result.reconciliation_required &&
      !build_result.capital_safety_veto)
     {
      error_message =
         "Recovery reconstruction reconciliation lacks veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Decision Engine statistics.                             |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryDecisionStatistics(
   SFTSRecoveryDecisionStatistics &statistics,
   string                         &error_message)
  {
   error_message =
      "";

   if(statistics.successful_evaluations+
      statistics.failed_evaluations >
      statistics.evaluation_attempts)
     {
      error_message =
         "Recovery decision outcomes exceed evaluation attempts.";

      return(false);
     }

   if(statistics.warning_evaluations >
         statistics.successful_evaluations ||
      statistics.reconciliation_evaluations >
         statistics.successful_evaluations ||
      statistics.veto_evaluations >
         statistics.successful_evaluations)
     {
      error_message =
         "Recovery decision classifications exceed successful evaluations.";

      return(false);
     }

   const ulong classified_decisions =
      statistics.accepted_decisions+
      statistics.reconstruction_decisions+
      statistics.internal_update_decisions+
      statistics.reconciliation_decisions+
      statistics.ignored_foreign_decisions+
      statistics.duplicate_rejection_decisions+
      statistics.fail_closed_decisions+
      statistics.abort_decisions;

   if(classified_decisions >
      statistics.decisions_created)
     {
      error_message =
         "Recovery classified decisions exceed created decisions.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate Reconstruction Planner statistics.                     |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryReconstructionStatistics(
   SFTSRecoveryReconstructionStatistics &statistics,
   string                               &error_message)
  {
   error_message =
      "";

   if(statistics.successful_builds+
      statistics.failed_builds >
      statistics.build_attempts)
     {
      error_message =
         "Recovery reconstruction outcomes exceed build attempts.";

      return(false);
     }

   if(statistics.warning_builds >
         statistics.successful_builds ||
      statistics.reconciliation_builds >
         statistics.successful_builds ||
      statistics.veto_builds >
         statistics.successful_builds)
     {
      error_message =
         "Recovery reconstruction classifications exceed successful builds.";

      return(false);
     }

   const ulong classified_plans =
      statistics.accepted_plans+
      statistics.create_internal_plans+
      statistics.update_internal_plans+
      statistics.reconciliation_plans+
      statistics.ignored_plans+
      statistics.rejected_plans+
      statistics.blocked_plans;

   if(classified_plans >
      statistics.plans_created)
     {
      error_message =
         "Recovery classified plans exceed created plans.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Recovery Decision Engine.                                        |
//+------------------------------------------------------------------+
class CFTSRecoveryDecisionEngine
  {
private:
   SFTSRecoveryConfig             m_config;
   SFTSRecoveryDecisionRecord     m_decisions[];
   SFTSRecoveryDecisionStatistics m_statistics;

   ulong                          m_next_evaluation_run_id;
   ulong                          m_next_decision_id;

   int                            m_decision_count;

   datetime                       m_initialization_time;
   datetime                       m_latest_evaluation_time;

   bool                           m_initialized;
   bool                           m_decisions_available;
   bool                           m_reconciliation_required;
   bool                           m_capital_safety_veto;

   //+------------------------------------------------------------------+
   //| Record evaluation latency.                                      |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current_microseconds >= start_microseconds ?
         current_microseconds-start_microseconds :
         0;

      m_statistics.cumulative_evaluation_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_evaluation_microseconds)
        {
         m_statistics.maximum_evaluation_microseconds =
            elapsed;
        }

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Return whether current mode permits reconstruction.             |
   //+------------------------------------------------------------------+
   bool ReconstructionModeEnabled()
     {
      return(
         m_config.recovery_mode ==
            FTS_RECOVERY_MODE_RECONSTRUCT_INTERNAL_STATE ||
         m_config.recovery_mode ==
            FTS_RECOVERY_MODE_RECONCILE_AND_RECONSTRUCT);
     }

   //+------------------------------------------------------------------+
   //| Build one decision from one Recovery item.                      |
   //+------------------------------------------------------------------+
   void BuildDecision(
      SFTSRecoveryItem           &item,
      const int                   attempt_number,
      SFTSRecoveryDecisionRecord &decision)
     {
      decision.Reset();

      decision.recovery_item_id =
         item.recovery_item_id;

      decision.position_ticket =
         item.position_ticket;

      decision.reason =
         item.reason;

      decision.decision_time =
         FTSRecoverySafeCurrentTime();

      decision.attempt_number =
         attempt_number;

      decision.completed =
         false;

      decision.successful =
         false;

      if(attempt_number >
         m_config.maximum_recovery_attempts)
        {
         decision.decision =
            FTS_RECOVERY_DECISION_ABORT_RECOVERY;

         decision.approved_for_reconstruction =
            false;

         decision.reconciliation_required =
            true;

         decision.capital_safety_veto =
            true;

         decision.message =
            "Maximum Recovery attempts exceeded. Recovery aborted.";

         decision.valid =
            true;

         return;
        }

      if(item.duplicate ||
         item.item_type ==
            FTS_RECOVERY_ITEM_DUPLICATE_POSITION ||
         item.match_result ==
            FTS_RECOVERY_MATCH_DUPLICATE)
        {
         decision.decision =
            FTS_RECOVERY_DECISION_REJECT_DUPLICATE;

         decision.approved_for_reconstruction =
            false;

         decision.reconciliation_required =
            true;

         decision.capital_safety_veto =
            true;

         decision.message =
            "Duplicate Recovery mapping rejected.";

         decision.valid =
            true;

         return;
        }

      if(item.item_type ==
         FTS_RECOVERY_ITEM_FOREIGN_POSITION)
        {
         decision.decision =
            FTS_RECOVERY_DECISION_IGNORE_FOREIGN_POSITION;

         decision.approved_for_reconstruction =
            false;

         decision.reconciliation_required =
            false;

         decision.capital_safety_veto =
            false;

         decision.message =
            "Foreign or manual position ignored and not adopted.";

         decision.valid =
            true;

         return;
        }

      if(item.exact_match &&
         item.reason ==
            FTS_RECOVERY_REASON_EXACT_MATCH)
        {
         decision.decision =
            FTS_RECOVERY_DECISION_ACCEPT_EXISTING_STATE;

         decision.approved_for_reconstruction =
            false;

         decision.reconciliation_required =
            false;

         decision.capital_safety_veto =
            false;

         decision.completed =
            true;

         decision.successful =
            true;

         decision.message =
            "Existing broker and internal state accepted.";

         decision.valid =
            true;

         return;
        }

      if(item.item_type ==
         FTS_RECOVERY_ITEM_MISSING_BROKER_POSITION)
        {
         decision.decision =
            FTS_RECOVERY_DECISION_MARK_RECONCILIATION;

         decision.approved_for_reconstruction =
            false;

         decision.reconciliation_required =
            true;

         decision.capital_safety_veto =
            true;

         decision.message =
            "Expected active position is absent from broker state.";

         decision.valid =
            true;

         return;
        }

      if(item.item_type ==
         FTS_RECOVERY_ITEM_UNKNOWN_BROKER_POSITION)
        {
         if(ReconstructionModeEnabled() &&
            item.reason ==
               FTS_RECOVERY_REASON_UNKNOWN_BROKER_POSITION)
           {
            decision.decision =
               FTS_RECOVERY_DECISION_RECONSTRUCT_POSITION;

            decision.approved_for_reconstruction =
               true;

            decision.reconciliation_required =
               false;

            decision.capital_safety_veto =
               false;

            decision.message =
               "Unknown FTS broker position approved for internal reconstruction.";
           }
         else
           {
            decision.decision =
               FTS_RECOVERY_DECISION_FAIL_CLOSED;

            decision.approved_for_reconstruction =
               false;

            decision.reconciliation_required =
               true;

            decision.capital_safety_veto =
               true;

            decision.message =
               "Unknown FTS broker position cannot be reconstructed in current mode.";
           }

         decision.valid =
            true;

         return;
        }

      if(item.reason ==
            FTS_RECOVERY_REASON_PRICE_MISMATCH ||
         item.reason ==
            FTS_RECOVERY_REASON_STOP_LOSS_MISMATCH ||
         item.reason ==
            FTS_RECOVERY_REASON_TAKE_PROFIT_MISMATCH)
        {
         if(ReconstructionModeEnabled() &&
            item.reconstructable)
           {
            decision.decision =
               FTS_RECOVERY_DECISION_UPDATE_INTERNAL_STATE;

            decision.approved_for_reconstruction =
               true;

            decision.reconciliation_required =
               false;

            decision.capital_safety_veto =
               false;

            decision.message =
               "Broker-observed position values approved for internal-state update.";
           }
         else
           {
            decision.decision =
               FTS_RECOVERY_DECISION_MARK_RECONCILIATION;

            decision.approved_for_reconstruction =
               false;

            decision.reconciliation_required =
               true;

            decision.capital_safety_veto =
               true;

            decision.message =
               "Recoverable value mismatch requires reconciliation in current mode.";
           }

         decision.valid =
            true;

         return;
        }

      if(item.reason ==
            FTS_RECOVERY_REASON_SYMBOL_MISMATCH ||
         item.reason ==
            FTS_RECOVERY_REASON_DIRECTION_MISMATCH ||
         item.reason ==
            FTS_RECOVERY_REASON_MAGIC_MISMATCH ||
         item.reason ==
            FTS_RECOVERY_REASON_VOLUME_MISMATCH ||
         item.reason ==
            FTS_RECOVERY_REASON_DUPLICATE_BROKER_TICKET ||
         item.reason ==
            FTS_RECOVERY_REASON_DUPLICATE_INTERNAL_ID)
        {
         decision.decision =
            FTS_RECOVERY_DECISION_MARK_RECONCILIATION;

         decision.approved_for_reconstruction =
            false;

         decision.reconciliation_required =
            true;

         decision.capital_safety_veto =
            true;

         decision.message =
            "Structural Recovery mismatch requires reconciliation.";

         decision.valid =
            true;

         return;
        }

      if(item.reason ==
            FTS_RECOVERY_REASON_INVALID_BROKER_STATE ||
         item.reason ==
            FTS_RECOVERY_REASON_INVALID_INTERNAL_STATE ||
         item.reason ==
            FTS_RECOVERY_REASON_COMPONENT_UNAVAILABLE ||
         item.reason ==
            FTS_RECOVERY_REASON_INTERNAL_ERROR)
        {
         decision.decision =
            FTS_RECOVERY_DECISION_FAIL_CLOSED;

         decision.approved_for_reconstruction =
            false;

         decision.reconciliation_required =
            true;

         decision.capital_safety_veto =
            true;

         decision.message =
            "Invalid Recovery state caused fail-closed decision.";

         decision.valid =
            true;

         return;
        }

      decision.decision =
         FTS_RECOVERY_DECISION_FAIL_CLOSED;

      decision.approved_for_reconstruction =
         false;

      decision.reconciliation_required =
         true;

      decision.capital_safety_veto =
         true;

      decision.message =
         "Recovery item has no safe supported decision path.";

      decision.valid =
         true;
     }

   //+------------------------------------------------------------------+
   //| Append decision to candidate array.                             |
   //+------------------------------------------------------------------+
   bool AppendCandidateDecision(
      SFTSRecoveryDecisionRecord &candidate_decisions[],
      int                        &candidate_count,
      SFTSRecoveryDecisionRecord &decision,
      string                     &error_message)
     {
      error_message =
         "";

      if(candidate_count >=
            FTS_MAX_RECOVERY_DECISIONS ||
         candidate_count >=
            m_config.maximum_recovery_items)
        {
         error_message =
            "Recovery decision capacity reached.";

         return(false);
        }

      if(m_next_decision_id == 0)
        {
         error_message =
            "Recovery decision identifier overflow.";

         return(false);
        }

      decision.decision_id =
         m_next_decision_id;

      m_next_decision_id++;

      string validation_error =
         "";

      if(!FTSValidateRecoveryDecisionRecord(
            decision,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      const int new_size =
         candidate_count+
         1;

      if(ArrayResize(
            candidate_decisions,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Recovery decision candidate storage.";

         return(false);
        }

      candidate_decisions[candidate_count] =
         decision;

      candidate_count =
         new_size;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Commit decisions atomically.                                    |
   //+------------------------------------------------------------------+
   bool CommitDecisions(
      SFTSRecoveryDecisionRecord &candidate_decisions[],
      const int                   candidate_count,
      string                     &error_message)
     {
      error_message =
         "";

      SFTSRecoveryDecisionRecord committed[];
      ArrayFree(
         committed);

      if(candidate_count > 0)
        {
         if(ArrayResize(
               committed,
               candidate_count) !=
            candidate_count)
           {
            error_message =
               "Unable to allocate Recovery decision commit storage.";

            return(false);
           }

         for(int index = 0;
             index < candidate_count;
             index++)
           {
            committed[index] =
               candidate_decisions[index];
           }
        }

      ArrayFree(
         m_decisions);

      if(candidate_count > 0)
        {
         if(ArrayResize(
               m_decisions,
               candidate_count) !=
            candidate_count)
           {
            error_message =
               "Unable to commit Recovery decisions.";

            ArrayFree(
               committed);

            return(false);
           }

         for(int index = 0;
             index < candidate_count;
             index++)
           {
            m_decisions[index] =
               committed[index];
           }
        }

      m_decision_count =
         candidate_count;

      ArrayFree(
         committed);

      return(true);
     }

public:
   CFTSRecoveryDecisionEngine()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_decisions);

      m_statistics.Reset();

      m_next_evaluation_run_id =
         1;

      m_next_decision_id =
         1;

      m_decision_count =
         0;

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_initialized =
         false;

      m_decisions_available =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;
     }

   //+------------------------------------------------------------------+
   //| Initialize Decision Engine.                                     |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRecoveryConfig &configuration,
      string             &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Recovery Decision Engine is already initialized.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            configuration_error;

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery Decision Engine initialization time.";

         return(false);
        }

      m_config =
         configuration;

      ArrayFree(
         m_decisions);

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_evaluation_run_id =
         1;

      m_next_decision_id =
         1;

      m_decision_count =
         0;

      m_initialization_time =
         current_time;

      m_latest_evaluation_time =
         0;

      m_initialized =
         true;

      m_decisions_available =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate Recovery mapping items.                               |
   //+------------------------------------------------------------------+
   bool Evaluate(
      CFTSRecoveryPositionMapper           &mapper,
      const int                             attempt_number,
      SFTSRecoveryDecisionEvaluationResult &evaluation_result,
      string                               &error_message)
     {
      evaluation_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Decision Engine is not initialized.";

         return(false);
        }

      if(!mapper.IsInitialized() ||
         !mapper.IsMappingAvailable())
        {
         error_message =
            "Recovery mapping is unavailable for decision evaluation.";

         return(false);
        }

      if(attempt_number < 1)
        {
         error_message =
            "Recovery decision attempt number must be positive.";

         return(false);
        }

      if(m_next_evaluation_run_id == 0)
        {
         error_message =
            "Recovery decision-evaluation identifier overflow.";

         return(false);
        }

      const ulong evaluation_run_id =
         m_next_evaluation_run_id;

      m_next_evaluation_run_id++;

      const datetime evaluation_time =
         FTSRecoverySafeCurrentTime();

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.evaluation_attempts++;

      SFTSRecoveryItem items[];
      int item_count =
         0;

      string copy_error =
         "";

      if(!mapper.CopyItems(
            items,
            item_count,
            copy_error))
        {
         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         evaluation_result.evaluation_run_id =
            evaluation_run_id;

         evaluation_result.result =
            FTS_RECOVERY_DECISION_EVALUATION_MAPPING_UNAVAILABLE;

         evaluation_result.evaluation_time =
            evaluation_time;

         evaluation_result.elapsed_microseconds =
            elapsed;

         evaluation_result.capital_safety_veto =
            true;

         evaluation_result.valid =
            true;

         evaluation_result.message =
            copy_error;

         evaluation_result.error_message =
            copy_error;

         m_statistics.failed_evaluations++;
         m_statistics.latest_failure_time =
            evaluation_time;
         m_statistics.last_error =
            copy_error;

         error_message =
            copy_error;

         return(false);
        }

      SFTSRecoveryDecisionRecord candidate_decisions[];
      ArrayFree(
         candidate_decisions);

      int candidate_count =
         0;

      int accepted_count =
         0;

      int reconstruction_count =
         0;

      int internal_update_count =
         0;

      int reconciliation_count =
         0;

      int ignored_foreign_count =
         0;

      int duplicate_rejection_count =
         0;

      int fail_closed_count =
         0;

      int abort_count =
         0;

      for(int index = 0;
          index < item_count;
          index++)
        {
         string item_error =
            "";

         if(!FTSValidateRecoveryItem(
               items[index],
               item_error))
           {
            ArrayFree(
               items);

            ArrayFree(
               candidate_decisions);

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            evaluation_result.evaluation_run_id =
               evaluation_run_id;

            evaluation_result.result =
               FTS_RECOVERY_DECISION_EVALUATION_VALIDATION_FAILED;

            evaluation_result.source_item_count =
               item_count;

            evaluation_result.evaluation_time =
               evaluation_time;

            evaluation_result.elapsed_microseconds =
               elapsed;

            evaluation_result.capital_safety_veto =
               true;

            evaluation_result.valid =
               true;

            evaluation_result.message =
               item_error;

            evaluation_result.error_message =
               item_error;

            m_statistics.failed_evaluations++;
            m_statistics.validation_failures++;
            m_statistics.latest_failure_time =
               evaluation_time;
            m_statistics.last_error =
               item_error;

            error_message =
               item_error;

            return(false);
           }

         SFTSRecoveryDecisionRecord decision;

         BuildDecision(
            items[index],
            attempt_number,
            decision);

         string append_error =
            "";

         if(!AppendCandidateDecision(
               candidate_decisions,
               candidate_count,
               decision,
               append_error))
           {
            ArrayFree(
               items);

            ArrayFree(
               candidate_decisions);

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            evaluation_result.evaluation_run_id =
               evaluation_run_id;

            evaluation_result.result =
               FTS_RECOVERY_DECISION_EVALUATION_CAPACITY_REACHED;

            evaluation_result.source_item_count =
               item_count;

            evaluation_result.evaluation_time =
               evaluation_time;

            evaluation_result.elapsed_microseconds =
               elapsed;

            evaluation_result.capital_safety_veto =
               true;

            evaluation_result.valid =
               true;

            evaluation_result.message =
               append_error;

            evaluation_result.error_message =
               append_error;

            m_statistics.failed_evaluations++;
            m_statistics.capacity_failures++;
            m_statistics.latest_failure_time =
               evaluation_time;
            m_statistics.last_error =
               append_error;

            error_message =
               append_error;

            return(false);
           }

         switch(decision.decision)
           {
            case FTS_RECOVERY_DECISION_ACCEPT_EXISTING_STATE:
               accepted_count++;
               break;

            case FTS_RECOVERY_DECISION_RECONSTRUCT_POSITION:
               reconstruction_count++;
               break;

            case FTS_RECOVERY_DECISION_UPDATE_INTERNAL_STATE:
               internal_update_count++;
               break;

            case FTS_RECOVERY_DECISION_MARK_RECONCILIATION:
               reconciliation_count++;
               break;

            case FTS_RECOVERY_DECISION_IGNORE_FOREIGN_POSITION:
               ignored_foreign_count++;
               break;

            case FTS_RECOVERY_DECISION_REJECT_DUPLICATE:
               duplicate_rejection_count++;
               break;

            case FTS_RECOVERY_DECISION_FAIL_CLOSED:
               fail_closed_count++;
               break;

            case FTS_RECOVERY_DECISION_ABORT_RECOVERY:
               abort_count++;
               break;

            default:
               break;
           }
        }

      const bool reconciliation_required =
         reconciliation_count > 0 ||
         duplicate_rejection_count > 0 ||
         fail_closed_count > 0 ||
         abort_count > 0;

      const bool capital_safety_veto =
         reconciliation_required;

      string commit_error =
         "";

      if(!CommitDecisions(
            candidate_decisions,
            candidate_count,
            commit_error))
        {
         ArrayFree(
            items);

         ArrayFree(
            candidate_decisions);

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         evaluation_result.evaluation_run_id =
            evaluation_run_id;

         evaluation_result.result =
            FTS_RECOVERY_DECISION_EVALUATION_INTERNAL_ERROR;

         evaluation_result.source_item_count =
            item_count;

         evaluation_result.evaluation_time =
            evaluation_time;

         evaluation_result.elapsed_microseconds =
            elapsed;

         evaluation_result.capital_safety_veto =
            true;

         evaluation_result.valid =
            true;

         evaluation_result.message =
            commit_error;

         evaluation_result.error_message =
            commit_error;

         m_statistics.failed_evaluations++;
         m_statistics.internal_failures++;
         m_statistics.latest_failure_time =
            evaluation_time;
         m_statistics.last_error =
            commit_error;

         error_message =
            commit_error;

         return(false);
        }

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      evaluation_result.evaluation_run_id =
         evaluation_run_id;

      evaluation_result.source_item_count =
         item_count;

      evaluation_result.decision_count =
         candidate_count;

      evaluation_result.accepted_count =
         accepted_count;

      evaluation_result.reconstruction_count =
         reconstruction_count;

      evaluation_result.internal_update_count =
         internal_update_count;

      evaluation_result.reconciliation_count =
         reconciliation_count;

      evaluation_result.ignored_foreign_count =
         ignored_foreign_count;

      evaluation_result.duplicate_rejection_count =
         duplicate_rejection_count;

      evaluation_result.fail_closed_count =
         fail_closed_count;

      evaluation_result.abort_count =
         abort_count;

      evaluation_result.evaluation_time =
         evaluation_time;

      evaluation_result.elapsed_microseconds =
         elapsed;

      evaluation_result.completed =
         true;

      evaluation_result.reconciliation_required =
         reconciliation_required;

      evaluation_result.capital_safety_veto =
         capital_safety_veto;

      evaluation_result.valid =
         true;

      if(capital_safety_veto)
        {
         evaluation_result.result =
            reconciliation_required ?
            FTS_RECOVERY_DECISION_EVALUATION_RECONCILIATION_REQUIRED :
            FTS_RECOVERY_DECISION_EVALUATION_VETOED;

         evaluation_result.message =
            StringFormat(
               "Recovery decisions require reconciliation. Decisions=%d Reconciliation=%d FailClosed=%d.",
               candidate_count,
               reconciliation_count,
               fail_closed_count);
        }
      else
      if(reconstruction_count > 0 ||
         internal_update_count > 0 ||
         ignored_foreign_count > 0)
        {
         evaluation_result.result =
            FTS_RECOVERY_DECISION_EVALUATION_COMPLETED_WITH_WARNING;

         evaluation_result.message =
            StringFormat(
               "Recovery decisions completed with planned actions. Reconstruct=%d Update=%d Ignored=%d.",
               reconstruction_count,
               internal_update_count,
               ignored_foreign_count);
        }
      else
        {
         evaluation_result.result =
            FTS_RECOVERY_DECISION_EVALUATION_COMPLETED;

         evaluation_result.message =
            StringFormat(
               "Recovery decisions completed. Accepted=%d.",
               accepted_count);
        }

      evaluation_result.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateRecoveryDecisionEvaluationResult(
            evaluation_result,
            validation_error))
        {
         evaluation_result.valid =
            false;

         evaluation_result.completed =
            false;

         evaluation_result.capital_safety_veto =
            true;

         evaluation_result.error_message =
            validation_error;

         m_statistics.failed_evaluations++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            evaluation_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         ArrayFree(
            items);

         ArrayFree(
            candidate_decisions);

         return(false);
        }

      m_decisions_available =
         true;

      m_reconciliation_required =
         reconciliation_required;

      m_capital_safety_veto =
         capital_safety_veto;

      m_latest_evaluation_time =
         evaluation_time;

      m_statistics.successful_evaluations++;

      if(evaluation_result.result ==
         FTS_RECOVERY_DECISION_EVALUATION_COMPLETED_WITH_WARNING)
         m_statistics.warning_evaluations++;

      if(reconciliation_required)
        {
         m_statistics.reconciliation_evaluations++;

         m_statistics.latest_reconciliation_time =
            evaluation_time;
        }

      if(capital_safety_veto)
        {
         m_statistics.veto_evaluations++;

         m_statistics.latest_veto_time =
            evaluation_time;
        }

      m_statistics.decisions_created +=
         (ulong)candidate_count;

      m_statistics.accepted_decisions +=
         (ulong)accepted_count;

      m_statistics.reconstruction_decisions +=
         (ulong)reconstruction_count;

      m_statistics.internal_update_decisions +=
         (ulong)internal_update_count;

      m_statistics.reconciliation_decisions +=
         (ulong)reconciliation_count;

      m_statistics.ignored_foreign_decisions +=
         (ulong)ignored_foreign_count;

      m_statistics.duplicate_rejection_decisions +=
         (ulong)duplicate_rejection_count;

      m_statistics.fail_closed_decisions +=
         (ulong)fail_closed_count;

      m_statistics.abort_decisions +=
         (ulong)abort_count;

      if(attempt_number >
         m_config.maximum_recovery_attempts)
        {
         m_statistics.maximum_attempt_rejections +=
            (ulong)abort_count;
        }

      if((ulong)candidate_count >
         m_statistics.peak_decision_count)
        {
         m_statistics.peak_decision_count =
            (ulong)candidate_count;
        }

      m_statistics.latest_evaluation_time =
         evaluation_time;

      m_statistics.latest_success_time =
         evaluation_time;

      m_statistics.last_error =
         "";

      ArrayFree(
         items);

      ArrayFree(
         candidate_decisions);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy immutable decisions.                                      |
   //+------------------------------------------------------------------+
   bool CopyDecisions(
      SFTSRecoveryDecisionRecord &decisions[],
      int                        &copied_count,
      string                     &error_message)
     {
      ArrayFree(
         decisions);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Decision Engine is not initialized.";

         return(false);
        }

      if(!m_decisions_available)
        {
         error_message =
            "Recovery decisions are not available.";

         return(false);
        }

      if(m_decision_count == 0)
         return(true);

      if(ArrayResize(
            decisions,
            m_decision_count) !=
         m_decision_count)
        {
         error_message =
            "Unable to allocate Recovery decision copy.";

         return(false);
        }

      for(int index = 0;
          index < m_decision_count;
          index++)
        {
         decisions[index] =
            m_decisions[index];
        }

      copied_count =
         m_decision_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query decision by decision ID.                                 |
   //+------------------------------------------------------------------+
   bool GetDecisionById(
      const ulong                 decision_id,
      SFTSRecoveryDecisionRecord &decision,
      string                     &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_decisions_available)
        {
         error_message =
            "Recovery decisions are unavailable.";

         return(false);
        }

      for(int index = 0;
          index < m_decision_count;
          index++)
        {
         if(m_decisions[index].decision_id !=
            decision_id)
            continue;

         decision =
            m_decisions[index];

         return(true);
        }

      error_message =
         "Recovery decision ID was not found.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Query decision by Recovery item ID.                            |
   //+------------------------------------------------------------------+
   bool GetDecisionByItemId(
      const ulong                 recovery_item_id,
      SFTSRecoveryDecisionRecord &decision,
      string                     &error_message)
     {
      decision.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_decisions_available)
        {
         error_message =
            "Recovery decisions are unavailable.";

         return(false);
        }

      for(int index = 0;
          index < m_decision_count;
          index++)
        {
         if(m_decisions[index].recovery_item_id !=
            recovery_item_id)
            continue;

         decision =
            m_decisions[index];

         return(true);
        }

      error_message =
         "Recovery decision for item was not found.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return Decision Engine statistics.                             |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSRecoveryDecisionStatistics &statistics,
      string                         &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Decision Engine is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateRecoveryDecisionStatistics(
            statistics,
            error_message));
     }

   int DecisionCount()
     {
      return(m_decision_count);
     }

   bool CapitalSafetyVeto()
     {
      if(!m_initialized ||
         !m_decisions_available)
         return(true);

      return(m_capital_safety_veto);
     }

   bool ReconciliationRequired()
     {
      return(
         m_decisions_available &&
         m_reconciliation_required);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool HasDecisions()
     {
      return(m_decisions_available);
     }

   void Clear()
     {
      ArrayFree(
         m_decisions);

      m_decision_count =
         0;

      m_decisions_available =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;
     }

   void Shutdown()
     {
      Clear();

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_evaluation_run_id =
         1;

      m_next_decision_id =
         1;

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_initialized =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Recovery State Reconstruction Planner.                           |
//+------------------------------------------------------------------+
class CFTSRecoveryStateReconstructor
  {
private:
   SFTSRecoveryConfig                   m_config;
   SFTSRecoveryReconstructionPlan       m_plans[];
   SFTSRecoveryReconstructionStatistics m_statistics;

   ulong                                m_next_build_run_id;
   ulong                                m_next_plan_id;

   int                                  m_plan_count;

   datetime                             m_initialization_time;
   datetime                             m_latest_build_time;

   bool                                 m_initialized;
   bool                                 m_plans_available;
   bool                                 m_reconciliation_required;
   SFTSDurablePartialCommitRecord       m_pending_partial_commits[];
   bool                                 m_capital_safety_veto;

   //+------------------------------------------------------------------+
   //| Record build latency.                                           |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current_microseconds >= start_microseconds ?
         current_microseconds-start_microseconds :
         0;

      m_statistics.cumulative_build_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_build_microseconds)
        {
         m_statistics.maximum_build_microseconds =
            elapsed;
        }

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Copy broker values into plan.                                   |
   //+------------------------------------------------------------------+
   void ApplyBrokerRecord(
      SFTSRecoveryBrokerPosition    &broker_position,
      SFTSRecoveryReconstructionPlan &plan)
     {
      plan.broker_discovery_id =
         broker_position.discovery_id;

      plan.position_ticket =
         broker_position.position_ticket;

      plan.broker_identifier =
         broker_position.identifier;

      plan.symbol =
         broker_position.symbol;

      plan.direction =
         broker_position.direction;

      plan.magic_number =
         broker_position.magic_number;

      plan.initial_volume =
         broker_position.volume;

      plan.current_volume =
         broker_position.volume;

      plan.entry_price =
         broker_position.price_open;

      plan.current_price =
         broker_position.price_current;

      plan.stop_loss =
         broker_position.stop_loss;

      plan.take_profit =
         broker_position.take_profit;

      plan.floating_profit =
         broker_position.profit;

      plan.swap =
         broker_position.swap;

      plan.broker_open_time =
         broker_position.open_time;

      plan.broker_update_time =
         broker_position.update_time;

      plan.broker_record_available =
         true;
     }

   //+------------------------------------------------------------------+
   //| Copy expected identities into plan.                             |
   //+------------------------------------------------------------------+
   void ApplyExpectedRecord(
      SFTSRecoveryExpectedPosition    &expected_position,
      SFTSRecoveryReconstructionPlan &plan)
     {
      plan.expected_id =
         expected_position.expected_id;

      plan.managed_position_id =
         expected_position.managed_position_id;

      plan.lifecycle_id =
         expected_position.lifecycle_id;

      plan.portfolio_position_id =
         expected_position.portfolio_position_id;

      plan.execution_record_id =
         expected_position.execution_record_id;

      if(plan.position_ticket == 0)
         plan.position_ticket =
            expected_position.position_ticket;

      if(StringLen(plan.symbol) == 0)
         plan.symbol =
            expected_position.symbol;

      if(plan.direction ==
         FTS_POSITION_DIRECTION_NONE)
         plan.direction =
            expected_position.direction;

      if(plan.magic_number == 0)
         plan.magic_number =
            expected_position.magic_number;

      if(plan.initial_volume <=
         FTS_RECOVERY_NUMERIC_EPSILON)
         plan.initial_volume =
            expected_position.initial_volume;

      if(plan.current_volume <=
         FTS_RECOVERY_NUMERIC_EPSILON)
         plan.current_volume =
            expected_position.expected_volume;

      if(plan.entry_price <= 0.0)
         plan.entry_price =
            expected_position.entry_price;

      if(plan.stop_loss <= 0.0)
         plan.stop_loss =
            expected_position.stop_loss;

      if(plan.take_profit <= 0.0)
         plan.take_profit =
            expected_position.take_profit;

      if(plan.broker_open_time <= 0)
         plan.broker_open_time =
            expected_position.open_time;

      plan.expected_record_available =
         true;
     }

   //+------------------------------------------------------------------+
   //| Map decision to reconstruction action.                         |
   //+------------------------------------------------------------------+
   void ApplyDecisionClassification(
      SFTSRecoveryDecisionRecord     &decision,
      SFTSRecoveryReconstructionPlan &plan)
     {
      plan.reason =
         decision.reason;

      switch(decision.decision)
        {
         case FTS_RECOVERY_DECISION_ACCEPT_EXISTING_STATE:
            plan.action =
               FTS_RECOVERY_RECONSTRUCTION_ACCEPT_EXISTING;

            plan.status =
               FTS_RECOVERY_RECONSTRUCTION_STATUS_VALIDATED;

            plan.reconstruction_allowed =
               false;

            plan.reconciliation_required =
               false;

            plan.capital_safety_veto =
               false;
            break;

         case FTS_RECOVERY_DECISION_RECONSTRUCT_POSITION:
            plan.action =
               FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE;

            plan.status =
               FTS_RECOVERY_RECONSTRUCTION_STATUS_PLANNED;

            plan.reconstruction_allowed =
               decision.approved_for_reconstruction;

            plan.reconciliation_required =
               false;

            plan.capital_safety_veto =
               false;
            break;

         case FTS_RECOVERY_DECISION_UPDATE_INTERNAL_STATE:
            plan.action =
               FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE;

            plan.status =
               FTS_RECOVERY_RECONSTRUCTION_STATUS_PLANNED;

            plan.reconstruction_allowed =
               decision.approved_for_reconstruction;

            plan.reconciliation_required =
               false;

            plan.capital_safety_veto =
               false;
            break;

         case FTS_RECOVERY_DECISION_MARK_RECONCILIATION:
            plan.action =
               FTS_RECOVERY_RECONSTRUCTION_MARK_RECONCILIATION;

            plan.status =
               FTS_RECOVERY_RECONSTRUCTION_STATUS_RECONCILIATION_REQUIRED;

            plan.reconstruction_allowed =
               false;

            plan.reconciliation_required =
               true;

            plan.capital_safety_veto =
               true;
            break;

         case FTS_RECOVERY_DECISION_IGNORE_FOREIGN_POSITION:
            plan.action =
               FTS_RECOVERY_RECONSTRUCTION_IGNORE;

            plan.status =
               FTS_RECOVERY_RECONSTRUCTION_STATUS_VALIDATED;

            plan.reconstruction_allowed =
               false;

            plan.reconciliation_required =
               false;

            plan.capital_safety_veto =
               false;
            break;

         case FTS_RECOVERY_DECISION_REJECT_DUPLICATE:
            plan.action =
               FTS_RECOVERY_RECONSTRUCTION_REJECT;

            plan.status =
               FTS_RECOVERY_RECONSTRUCTION_STATUS_REJECTED;

            plan.reconstruction_allowed =
               false;

            plan.reconciliation_required =
               true;

            plan.capital_safety_veto =
               true;
            break;

         case FTS_RECOVERY_DECISION_FAIL_CLOSED:
            plan.action =
               FTS_RECOVERY_RECONSTRUCTION_ABORT;

            plan.status =
               FTS_RECOVERY_RECONSTRUCTION_STATUS_BLOCKED;

            plan.reconstruction_allowed =
               false;

            plan.reconciliation_required =
               true;

            plan.capital_safety_veto =
               true;
            break;

         case FTS_RECOVERY_DECISION_ABORT_RECOVERY:
            plan.action =
               FTS_RECOVERY_RECONSTRUCTION_ABORT;

            plan.status =
               FTS_RECOVERY_RECONSTRUCTION_STATUS_BLOCKED;

            plan.reconstruction_allowed =
               false;

            plan.reconciliation_required =
               true;

            plan.capital_safety_veto =
               true;
            break;

         default:
            plan.action =
               FTS_RECOVERY_RECONSTRUCTION_ABORT;

            plan.status =
               FTS_RECOVERY_RECONSTRUCTION_STATUS_FAILED;

            plan.reconstruction_allowed =
               false;

            plan.reconciliation_required =
               true;

            plan.capital_safety_veto =
               true;
            break;
        }
     }

   //+------------------------------------------------------------------+
   //| Build one reconstruction plan.                                 |
   //+------------------------------------------------------------------+
   bool BuildPlan(
      SFTSRecoveryDecisionRecord     &decision,
      CFTSRecoveryPositionMapper     &mapper,
      CFTSRecoveryRegistry           &registry,
      SFTSRecoveryReconstructionPlan &plan,
      string                         &error_message)
     {
      plan.Reset();

      error_message =
         "";

      if(m_next_plan_id == 0)
        {
         error_message =
            "Recovery reconstruction-plan identifier overflow.";

         return(false);
        }

      plan.plan_id =
         m_next_plan_id;

      m_next_plan_id++;

      plan.decision_id =
         decision.decision_id;

      plan.recovery_item_id =
         decision.recovery_item_id;

      plan.position_ticket =
         decision.position_ticket;

      plan.plan_time =
         FTSRecoverySafeCurrentTime();

      plan.broker_mutation_required =
         false;

      plan.exposure_increasing =
         false;

      ApplyDecisionClassification(
         decision,
         plan);

      SFTSRecoveryItem item;
      item.Reset();

      string item_error =
         "";

      if(!mapper.GetItemById(
            decision.recovery_item_id,
            item,
            item_error))
        {
         error_message =
            item_error;

         return(false);
        }

      plan.broker_discovery_id =
         item.broker_discovery_id;

      plan.expected_id =
         item.expected_id;

      plan.managed_position_id =
         item.managed_position_id;

      plan.lifecycle_id =
         item.lifecycle_id;

      plan.portfolio_position_id =
         item.portfolio_position_id;

      if(item.broker_discovery_id > 0)
        {
         SFTSRecoveryBrokerPosition broker_position;
         broker_position.Reset();

         string broker_error =
            "";

         if(registry.GetBrokerByDiscoveryId(
               item.broker_discovery_id,
               broker_position,
               broker_error))
           {
            ApplyBrokerRecord(
               broker_position,
               plan);

            m_statistics.broker_records_loaded++;
           }
         else
           {
            m_statistics.missing_broker_records++;

            if(plan.action ==
                  FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE ||
               plan.action ==
                  FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE)
              {
               plan.status =
                  FTS_RECOVERY_RECONSTRUCTION_STATUS_BLOCKED;

               plan.reconstruction_allowed =
                  false;

               plan.reconciliation_required =
                  true;

               plan.capital_safety_veto =
                  true;
              }
           }
        }

      if(item.expected_id > 0)
        {
         SFTSRecoveryExpectedPosition expected_position;
         expected_position.Reset();

         string expected_error =
            "";

         if(registry.GetExpectedById(
               item.expected_id,
               expected_position,
               expected_error))
           {
            ApplyExpectedRecord(
               expected_position,
               plan);

            m_statistics.expected_records_loaded++;
           }
         else
           {
            m_statistics.missing_expected_records++;

            if(plan.action ==
               FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE)
              {
               plan.status =
                  FTS_RECOVERY_RECONSTRUCTION_STATUS_BLOCKED;

               plan.reconstruction_allowed =
                  false;

               plan.reconciliation_required =
                  true;

               plan.capital_safety_veto =
                  true;
              }
           }
        }

      plan.rebuild_position_management =
         m_config.recover_position_management_state &&
         (plan.action ==
             FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE ||
          plan.action ==
             FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE);

      plan.rebuild_trade_lifecycle =
         m_config.recover_lifecycle_state &&
         (plan.action ==
             FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE ||
          plan.action ==
             FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE);

      plan.rebuild_portfolio =
         m_config.recover_portfolio_state &&
         (plan.action ==
             FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE ||
          plan.action ==
             FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE);

      if((plan.action ==
            FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE ||
          plan.action ==
            FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE) &&
         plan.broker_record_available &&
         plan.reconstruction_allowed &&
         !plan.reconciliation_required &&
         !plan.capital_safety_veto)
        {
         plan.status =
            FTS_RECOVERY_RECONSTRUCTION_STATUS_READY;
        }

      plan.summary =
         StringFormat(
            "Recovery plan %I64u action=%s ticket=%I64u symbol=%s.",
            plan.plan_id,
            FTSRecoveryReconstructionActionToString(
               plan.action),
            plan.position_ticket,
            plan.symbol);

      plan.error_message =
         "";

      plan.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateRecoveryReconstructionPlan(
            plan,
            validation_error))
        {
         plan.valid =
            false;

         plan.status =
            FTS_RECOVERY_RECONSTRUCTION_STATUS_FAILED;

         plan.reconstruction_allowed =
            false;

         plan.reconciliation_required =
            true;

         plan.capital_safety_veto =
            true;

         plan.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append candidate plan.                                         |
   //+------------------------------------------------------------------+
   bool AppendCandidatePlan(
      SFTSRecoveryReconstructionPlan &candidate_plans[],
      int                            &candidate_count,
      SFTSRecoveryReconstructionPlan &plan,
      string                         &error_message)
     {
      error_message =
         "";

      if(candidate_count >=
            FTS_MAX_RECOVERY_DECISIONS ||
         candidate_count >=
            m_config.maximum_recovery_items)
        {
         error_message =
            "Recovery reconstruction-plan capacity reached.";

         return(false);
        }

      const int new_size =
         candidate_count+
         1;

      if(ArrayResize(
            candidate_plans,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Recovery reconstruction candidate storage.";

         return(false);
        }

      candidate_plans[candidate_count] =
         plan;

      candidate_count =
         new_size;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Commit plans atomically.                                       |
   //+------------------------------------------------------------------+
   bool CommitPlans(
      SFTSRecoveryReconstructionPlan &candidate_plans[],
      const int                       candidate_count,
      string                         &error_message)
     {
      error_message =
         "";

      SFTSRecoveryReconstructionPlan committed[];
      ArrayFree(
         committed);

      if(candidate_count > 0)
        {
         if(ArrayResize(
               committed,
               candidate_count) !=
            candidate_count)
           {
            error_message =
               "Unable to allocate Recovery reconstruction commit storage.";

            return(false);
           }

         for(int index = 0;
             index < candidate_count;
             index++)
           {
            committed[index] =
               candidate_plans[index];
           }
        }

      ArrayFree(
         m_plans);

      if(candidate_count > 0)
        {
         if(ArrayResize(
               m_plans,
               candidate_count) !=
            candidate_count)
           {
            ArrayFree(
               committed);

            error_message =
               "Unable to commit Recovery reconstruction plans.";

            return(false);
           }

         for(int index = 0;
             index < candidate_count;
             index++)
           {
            m_plans[index] =
               committed[index];
           }
        }

      m_plan_count =
         candidate_count;

      ArrayFree(
         committed);

      return(true);
     }

public:
   CFTSRecoveryStateReconstructor()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_plans);

      m_statistics.Reset();

      m_next_build_run_id =
         1;

      m_next_plan_id =
         1;

      m_plan_count =
         0;

      m_initialization_time =
         0;

      m_latest_build_time =
         0;

      m_initialized =
         false;

      m_plans_available =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;
     }

   //+------------------------------------------------------------------+
   //| Initialize Reconstruction Planner.                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRecoveryConfig &configuration,
      string             &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Recovery State Reconstructor is already initialized.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            configuration_error;

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery State Reconstructor initialization time.";

         return(false);
        }

      m_config =
         configuration;

      ArrayFree(
         m_plans);

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_build_run_id =
         1;

      m_next_plan_id =
         1;

      m_plan_count =
         0;

      m_initialization_time =
         current_time;

      m_latest_build_time =
         0;

      m_initialized =
         true;

      m_plans_available =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build all Reconstruction plans.                               |
   //+------------------------------------------------------------------+
   bool BuildPlans(
      CFTSRecoveryDecisionEngine             &decision_engine,
      CFTSRecoveryPositionMapper             &mapper,
      CFTSRecoveryRegistry                   &registry,
      SFTSRecoveryReconstructionBuildResult  &build_result,
      string                                 &error_message)
     {
      build_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery State Reconstructor is not initialized.";

         return(false);
        }

      if(!decision_engine.IsInitialized() ||
         !decision_engine.HasDecisions())
        {
         error_message =
            "Recovery decisions are unavailable for reconstruction planning.";

         return(false);
        }

      if(!mapper.IsInitialized() ||
         !mapper.IsMappingAvailable() ||
         !registry.IsInitialized())
        {
         error_message =
            "Recovery mapping or Registry state is unavailable.";

         return(false);
        }

      if(m_next_build_run_id == 0)
        {
         error_message =
            "Recovery reconstruction-build identifier overflow.";

         return(false);
        }

      const ulong build_run_id =
         m_next_build_run_id;

      m_next_build_run_id++;

      const datetime build_time =
         FTSRecoverySafeCurrentTime();

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.build_attempts++;

      SFTSRecoveryDecisionRecord decisions[];
      int decision_count =
         0;

      string copy_error =
         "";

      if(!decision_engine.CopyDecisions(
            decisions,
            decision_count,
            copy_error))
        {
         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         build_result.build_run_id =
            build_run_id;

         build_result.result =
            FTS_RECOVERY_RECONSTRUCTION_RESULT_DECISIONS_UNAVAILABLE;

         build_result.build_time =
            build_time;

         build_result.elapsed_microseconds =
            elapsed;

         build_result.capital_safety_veto =
            true;

         build_result.valid =
            true;

         build_result.message =
            copy_error;

         build_result.error_message =
            copy_error;

         m_statistics.failed_builds++;
         m_statistics.latest_failure_time =
            build_time;
         m_statistics.last_error =
            copy_error;

         error_message =
            copy_error;

         return(false);
        }

      SFTSRecoveryReconstructionPlan candidate_plans[];
      ArrayFree(
         candidate_plans);

      int candidate_count =
         0;

      int ready_count =
         0;

      int accepted_count =
         0;

      int create_count =
         0;

      int update_count =
         0;

      int reconciliation_count =
         0;

      int ignored_count =
         0;

      int rejected_count =
         0;

      int blocked_count =
         0;

      for(int index = 0;
          index < decision_count;
          index++)
        {
         SFTSRecoveryReconstructionPlan plan;

         string plan_error =
            "";

         if(!BuildPlan(
               decisions[index],
               mapper,
               registry,
               plan,
               plan_error))
           {
            ArrayFree(
               decisions);

            ArrayFree(
               candidate_plans);

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            build_result.build_run_id =
               build_run_id;

            build_result.result =
               FTS_RECOVERY_RECONSTRUCTION_RESULT_VALIDATION_FAILED;

            build_result.decision_count =
               decision_count;

            build_result.plan_count =
               candidate_count;

            build_result.build_time =
               build_time;

            build_result.elapsed_microseconds =
               elapsed;

            build_result.capital_safety_veto =
               true;

            build_result.valid =
               true;

            build_result.message =
               plan_error;

            build_result.error_message =
               plan_error;

            m_statistics.failed_builds++;
            m_statistics.validation_failures++;
            m_statistics.latest_failure_time =
               build_time;
            m_statistics.last_error =
               plan_error;

            error_message =
               plan_error;

            return(false);
           }

         string append_error =
            "";

         if(!AppendCandidatePlan(
               candidate_plans,
               candidate_count,
               plan,
               append_error))
           {
            ArrayFree(
               decisions);

            ArrayFree(
               candidate_plans);

            const ulong elapsed =
               RecordLatency(
                  start_microseconds);

            build_result.build_run_id =
               build_run_id;

            build_result.result =
               FTS_RECOVERY_RECONSTRUCTION_RESULT_CAPACITY_REACHED;

            build_result.decision_count =
               decision_count;

            build_result.plan_count =
               candidate_count;

            build_result.build_time =
               build_time;

            build_result.elapsed_microseconds =
               elapsed;

            build_result.capital_safety_veto =
               true;

            build_result.valid =
               true;

            build_result.message =
               append_error;

            build_result.error_message =
               append_error;

            m_statistics.failed_builds++;
            m_statistics.capacity_failures++;
            m_statistics.latest_failure_time =
               build_time;
            m_statistics.last_error =
               append_error;

            error_message =
               append_error;

            return(false);
           }

         if(plan.status ==
            FTS_RECOVERY_RECONSTRUCTION_STATUS_READY)
            ready_count++;

         switch(plan.action)
           {
            case FTS_RECOVERY_RECONSTRUCTION_ACCEPT_EXISTING:
               accepted_count++;
               break;

            case FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE:
               create_count++;
               break;

            case FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE:
               update_count++;
               break;

            case FTS_RECOVERY_RECONSTRUCTION_MARK_RECONCILIATION:
               reconciliation_count++;
               break;

            case FTS_RECOVERY_RECONSTRUCTION_IGNORE:
               ignored_count++;
               break;

            case FTS_RECOVERY_RECONSTRUCTION_REJECT:
               rejected_count++;
               break;

            case FTS_RECOVERY_RECONSTRUCTION_ABORT:
               blocked_count++;
               break;

            default:
               blocked_count++;
               break;
           }
        }

      const bool reconciliation_required =
         reconciliation_count > 0 ||
         rejected_count > 0 ||
         blocked_count > 0;

      const bool capital_safety_veto =
         reconciliation_required;

      string commit_error =
         "";

      if(!CommitPlans(
            candidate_plans,
            candidate_count,
            commit_error))
        {
         ArrayFree(
            decisions);

         ArrayFree(
            candidate_plans);

         const ulong elapsed =
            RecordLatency(
               start_microseconds);

         build_result.build_run_id =
            build_run_id;

         build_result.result =
            FTS_RECOVERY_RECONSTRUCTION_RESULT_INTERNAL_ERROR;

         build_result.decision_count =
            decision_count;

         build_result.plan_count =
            candidate_count;

         build_result.build_time =
            build_time;

         build_result.elapsed_microseconds =
            elapsed;

         build_result.capital_safety_veto =
            true;

         build_result.valid =
            true;

         build_result.message =
            commit_error;

         build_result.error_message =
            commit_error;

         m_statistics.failed_builds++;
         m_statistics.internal_failures++;
         m_statistics.latest_failure_time =
            build_time;
         m_statistics.last_error =
            commit_error;

         error_message =
            commit_error;

         return(false);
        }

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      build_result.build_run_id =
         build_run_id;

      build_result.decision_count =
         decision_count;

      build_result.plan_count =
         candidate_count;

      build_result.ready_count =
         ready_count;

      build_result.accepted_count =
         accepted_count;

      build_result.create_count =
         create_count;

      build_result.update_count =
         update_count;

      build_result.reconciliation_count =
         reconciliation_count;

      build_result.ignored_count =
         ignored_count;

      build_result.rejected_count =
         rejected_count;

      build_result.blocked_count =
         blocked_count;

      build_result.build_time =
         build_time;

      build_result.elapsed_microseconds =
         elapsed;

      build_result.completed =
         true;

      build_result.reconciliation_required =
         reconciliation_required;

      build_result.capital_safety_veto =
         capital_safety_veto;

      build_result.valid =
         true;

      if(capital_safety_veto)
        {
         build_result.result =
            reconciliation_required ?
            FTS_RECOVERY_RECONSTRUCTION_RESULT_RECONCILIATION_REQUIRED :
            FTS_RECOVERY_RECONSTRUCTION_RESULT_VETOED;

         build_result.message =
            StringFormat(
               "Recovery reconstruction planning requires reconciliation. Plans=%d Blocked=%d.",
               candidate_count,
               blocked_count);
        }
      else
      if(create_count > 0 ||
         update_count > 0 ||
         ignored_count > 0)
        {
         build_result.result =
            FTS_RECOVERY_RECONSTRUCTION_RESULT_COMPLETED_WITH_WARNING;

         build_result.message =
            StringFormat(
               "Recovery reconstruction plans created. Ready=%d Create=%d Update=%d.",
               ready_count,
               create_count,
               update_count);
        }
      else
        {
         build_result.result =
            FTS_RECOVERY_RECONSTRUCTION_RESULT_COMPLETED;

         build_result.message =
            StringFormat(
               "Recovery reconstruction planning completed. Accepted=%d.",
               accepted_count);
        }

      build_result.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateRecoveryReconstructionBuildResult(
            build_result,
            validation_error))
        {
         build_result.valid =
            false;

         build_result.completed =
            false;

         build_result.capital_safety_veto =
            true;

         build_result.error_message =
            validation_error;

         m_statistics.failed_builds++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            build_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         ArrayFree(
            decisions);

         ArrayFree(
            candidate_plans);

         return(false);
        }

      m_plans_available =
         true;

      m_reconciliation_required =
         reconciliation_required;

      m_capital_safety_veto =
         capital_safety_veto;

      m_latest_build_time =
         build_time;

      m_statistics.successful_builds++;

      if(build_result.result ==
         FTS_RECOVERY_RECONSTRUCTION_RESULT_COMPLETED_WITH_WARNING)
         m_statistics.warning_builds++;

      if(reconciliation_required)
        {
         m_statistics.reconciliation_builds++;

         m_statistics.latest_reconciliation_time =
            build_time;
        }

      if(capital_safety_veto)
        {
         m_statistics.veto_builds++;

         m_statistics.latest_veto_time =
            build_time;
        }

      m_statistics.plans_created +=
         (ulong)candidate_count;

      m_statistics.accepted_plans +=
         (ulong)accepted_count;

      m_statistics.create_internal_plans +=
         (ulong)create_count;

      m_statistics.update_internal_plans +=
         (ulong)update_count;

      m_statistics.reconciliation_plans +=
         (ulong)reconciliation_count;

      m_statistics.ignored_plans +=
         (ulong)ignored_count;

      m_statistics.rejected_plans +=
         (ulong)rejected_count;

      m_statistics.blocked_plans +=
         (ulong)blocked_count;

      if((ulong)candidate_count >
         m_statistics.peak_plan_count)
        {
         m_statistics.peak_plan_count =
            (ulong)candidate_count;
        }

      m_statistics.latest_build_time =
         build_time;

      m_statistics.latest_success_time =
         build_time;

      m_statistics.last_error =
         "";

      ArrayFree(
         decisions);

      ArrayFree(
         candidate_plans);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy Reconstruction plans.                                     |
   //+------------------------------------------------------------------+
   bool CopyPlans(
      SFTSRecoveryReconstructionPlan &plans[],
      int                            &copied_count,
      string                         &error_message)
     {
      ArrayFree(
         plans);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery State Reconstructor is not initialized.";

         return(false);
        }

      if(!m_plans_available)
        {
         error_message =
            "Recovery reconstruction plans are not available.";

         return(false);
        }

      if(m_plan_count == 0)
         return(true);

      if(ArrayResize(
            plans,
            m_plan_count) !=
         m_plan_count)
        {
         error_message =
            "Unable to allocate Recovery reconstruction-plan copy.";

         return(false);
        }

      for(int index = 0;
          index < m_plan_count;
          index++)
        {
         plans[index] =
            m_plans[index];
        }

      copied_count =
         m_plan_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query plan by plan ID.                                         |
   //+------------------------------------------------------------------+
   bool GetPlanById(
      const ulong                       plan_id,
      SFTSRecoveryReconstructionPlan   &plan,
      string                           &error_message)
     {
      plan.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_plans_available)
        {
         error_message =
            "Recovery reconstruction plans are unavailable.";

         return(false);
        }

      for(int index = 0;
          index < m_plan_count;
          index++)
        {
         if(m_plans[index].plan_id !=
            plan_id)
            continue;

         plan =
            m_plans[index];

         return(true);
        }

      error_message =
         "Recovery reconstruction plan ID was not found.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Query plan by decision ID.                                     |
   //+------------------------------------------------------------------+
   bool GetPlanByDecisionId(
      const ulong                       decision_id,
      SFTSRecoveryReconstructionPlan   &plan,
      string                           &error_message)
     {
      plan.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_plans_available)
        {
         error_message =
            "Recovery reconstruction plans are unavailable.";

         return(false);
        }

      for(int index = 0;
          index < m_plan_count;
          index++)
        {
         if(m_plans[index].decision_id !=
            decision_id)
            continue;

         plan =
            m_plans[index];

         return(true);
        }

      error_message =
         "Recovery reconstruction plan for decision was not found.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return Reconstruction statistics.                              |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSRecoveryReconstructionStatistics &statistics,
      string                               &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery State Reconstructor is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateRecoveryReconstructionStatistics(
            statistics,
            error_message));
     }

   int PlanCount()
     {
      return(m_plan_count);
     }

   bool CapitalSafetyVeto()
     {
      if(!m_initialized ||
         !m_plans_available)
         return(true);

      return(m_capital_safety_veto);
     }

   bool ReconciliationRequired()
     {
      return(
         m_plans_available &&
         m_reconciliation_required);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool HasPlans()
     {
      return(m_plans_available);
     }

   void Clear()
     {
      ArrayFree(
         m_plans);

      m_plan_count =
         0;

      m_plans_available =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;
     }

   void Shutdown()
     {
      Clear();

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_build_run_id =
         1;

      m_next_plan_id =
         1;

      m_initialization_time =
         0;

      m_latest_build_time =
         0;

      m_initialized =
         false;
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 22 Part 4 - Recovery Reconciliation Execution Coordinator  |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Recovery execution classification.                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_EXECUTION_RESULT
  {
   FTS_RECOVERY_EXECUTION_NONE = 0,
   FTS_RECOVERY_EXECUTION_ACCEPTED,
   FTS_RECOVERY_EXECUTION_RECONSTRUCTED,
   FTS_RECOVERY_EXECUTION_UPDATED,
   FTS_RECOVERY_EXECUTION_RECONCILIATION_MARKED,
   FTS_RECOVERY_EXECUTION_IGNORED,
   FTS_RECOVERY_EXECUTION_REJECTED,
   FTS_RECOVERY_EXECUTION_BLOCKED,
   FTS_RECOVERY_EXECUTION_ABORTED,
   FTS_RECOVERY_EXECUTION_FAILED
  };

//+------------------------------------------------------------------+
//| Recovery component execution state.                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_COMPONENT_RESULT
  {
   FTS_RECOVERY_COMPONENT_NONE = 0,
   FTS_RECOVERY_COMPONENT_NOT_REQUIRED,
   FTS_RECOVERY_COMPONENT_COMPLETED,
   FTS_RECOVERY_COMPONENT_ALREADY_PRESENT,
   FTS_RECOVERY_COMPONENT_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_COMPONENT_REJECTED,
   FTS_RECOVERY_COMPONENT_FAILED
  };

//+------------------------------------------------------------------+
//| Recovery batch result.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_EXECUTION_BATCH_RESULT
  {
   FTS_RECOVERY_EXECUTION_BATCH_NONE = 0,
   FTS_RECOVERY_EXECUTION_BATCH_COMPLETED,
   FTS_RECOVERY_EXECUTION_BATCH_COMPLETED_WITH_WARNING,
   FTS_RECOVERY_EXECUTION_BATCH_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_EXECUTION_BATCH_VETOED,
   FTS_RECOVERY_EXECUTION_BATCH_PLANS_UNAVAILABLE,
   FTS_RECOVERY_EXECUTION_BATCH_INVALID_OUTCOME,
   FTS_RECOVERY_EXECUTION_BATCH_CAPACITY_REACHED,
   FTS_RECOVERY_EXECUTION_BATCH_VALIDATION_FAILED,
   FTS_RECOVERY_EXECUTION_BATCH_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Deterministic component outcome supplied to the coordinator.      |
//+------------------------------------------------------------------+
struct SFTSRecoveryComponentOutcome
  {
   ulong plan_id;

   ENUM_FTS_RECOVERY_COMPONENT_RESULT position_management_result;
   ENUM_FTS_RECOVERY_COMPONENT_RESULT trade_lifecycle_result;
   ENUM_FTS_RECOVERY_COMPONENT_RESULT portfolio_result;

   datetime outcome_time;

   bool position_management_required;
   bool trade_lifecycle_required;
   bool portfolio_required;

   bool position_management_successful;
   bool trade_lifecycle_successful;
   bool portfolio_successful;

   bool reconciliation_required;
   bool capital_safety_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      plan_id =
         0;

      position_management_result =
         FTS_RECOVERY_COMPONENT_NONE;

      trade_lifecycle_result =
         FTS_RECOVERY_COMPONENT_NONE;

      portfolio_result =
         FTS_RECOVERY_COMPONENT_NONE;

      outcome_time =
         0;

      position_management_required =
         false;

      trade_lifecycle_required =
         false;

      portfolio_required =
         false;

      position_management_successful =
         false;

      trade_lifecycle_successful =
         false;

      portfolio_successful =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Immutable Recovery execution record.                             |
//+------------------------------------------------------------------+
struct SFTSRecoveryExecutionRecord
  {
   ulong execution_record_id;
   ulong execution_batch_id;

   ulong plan_id;
   ulong decision_id;
   ulong recovery_item_id;

   ulong position_ticket;
   ulong managed_position_id;
   ulong lifecycle_id;
   ulong portfolio_position_id;
   ulong execution_source_record_id;

   string symbol;

   ENUM_FTS_RECOVERY_RECONSTRUCTION_ACTION action;
   ENUM_FTS_RECOVERY_EXECUTION_RESULT result;
   ENUM_FTS_RECOVERY_REASON reason;

   ENUM_FTS_RECOVERY_COMPONENT_RESULT position_management_result;
   ENUM_FTS_RECOVERY_COMPONENT_RESULT trade_lifecycle_result;
   ENUM_FTS_RECOVERY_COMPONENT_RESULT portfolio_result;

   datetime execution_time;

   ulong elapsed_microseconds;

   bool position_management_attempted;
   bool trade_lifecycle_attempted;
   bool portfolio_attempted;

   bool position_management_successful;
   bool trade_lifecycle_successful;
   bool portfolio_successful;

   bool duplicate_execution;
   bool idempotent;
   bool exposure_increasing;
   bool broker_mutation_attempted;
   bool reconstruction_completed;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool completed;
   bool successful;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      execution_record_id =
         0;

      execution_batch_id =
         0;

      plan_id =
         0;

      decision_id =
         0;

      recovery_item_id =
         0;

      position_ticket =
         0;

      managed_position_id =
         0;

      lifecycle_id =
         0;

      portfolio_position_id =
         0;

      execution_source_record_id =
         0;

      symbol =
         "";

      action =
         FTS_RECOVERY_RECONSTRUCTION_NONE;

      result =
         FTS_RECOVERY_EXECUTION_NONE;

      reason =
         FTS_RECOVERY_REASON_NONE;

      position_management_result =
         FTS_RECOVERY_COMPONENT_NONE;

      trade_lifecycle_result =
         FTS_RECOVERY_COMPONENT_NONE;

      portfolio_result =
         FTS_RECOVERY_COMPONENT_NONE;

      execution_time =
         0;

      elapsed_microseconds =
         0;

      position_management_attempted =
         false;

      trade_lifecycle_attempted =
         false;

      portfolio_attempted =
         false;

      position_management_successful =
         false;

      trade_lifecycle_successful =
         false;

      portfolio_successful =
         false;

      duplicate_execution =
         false;

      idempotent =
         false;

      exposure_increasing =
         false;

      broker_mutation_attempted =
         false;

      reconstruction_completed =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      completed =
         false;

      successful =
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
//| Recovery execution batch result.                                 |
//+------------------------------------------------------------------+
struct SFTSRecoveryExecutionBatchResult
  {
   ulong batch_id;

   ENUM_FTS_RECOVERY_EXECUTION_BATCH_RESULT result;

   int source_plan_count;
   int execution_record_count;

   int accepted_count;
   int reconstructed_count;
   int updated_count;
   int reconciliation_count;
   int ignored_count;
   int rejected_count;
   int blocked_count;
   int aborted_count;
   int failed_count;
   int duplicate_count;

   datetime execution_time;

   ulong elapsed_microseconds;

   bool completed;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      batch_id =
         0;

      result =
         FTS_RECOVERY_EXECUTION_BATCH_NONE;

      source_plan_count =
         0;

      execution_record_count =
         0;

      accepted_count =
         0;

      reconstructed_count =
         0;

      updated_count =
         0;

      reconciliation_count =
         0;

      ignored_count =
         0;

      rejected_count =
         0;

      blocked_count =
         0;

      aborted_count =
         0;

      failed_count =
         0;

      duplicate_count =
         0;

      execution_time =
         0;

      elapsed_microseconds =
         0;

      completed =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Recovery execution statistics.                                   |
//+------------------------------------------------------------------+
struct SFTSRecoveryExecutionStatistics
  {
   ulong batch_attempts;
   ulong successful_batches;
   ulong warning_batches;
   ulong reconciliation_batches;
   ulong veto_batches;
   ulong failed_batches;

   ulong execution_records_created;

   ulong accepted_records;
   ulong reconstructed_records;
   ulong updated_records;
   ulong reconciliation_records;
   ulong ignored_records;
   ulong rejected_records;
   ulong blocked_records;
   ulong aborted_records;
   ulong failed_records;
   ulong duplicate_records;

   ulong position_management_attempts;
   ulong position_management_successes;
   ulong position_management_failures;

   ulong lifecycle_attempts;
   ulong lifecycle_successes;
   ulong lifecycle_failures;

   ulong portfolio_attempts;
   ulong portfolio_successes;
   ulong portfolio_failures;

   ulong validation_failures;
   ulong capacity_failures;
   ulong internal_failures;

   ulong peak_record_count;

   ulong cumulative_execution_microseconds;
   ulong maximum_execution_microseconds;

   datetime initialization_time;
   datetime latest_batch_time;
   datetime latest_success_time;
   datetime latest_reconciliation_time;
   datetime latest_veto_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      batch_attempts =
         0;

      successful_batches =
         0;

      warning_batches =
         0;

      reconciliation_batches =
         0;

      veto_batches =
         0;

      failed_batches =
         0;

      execution_records_created =
         0;

      accepted_records =
         0;

      reconstructed_records =
         0;

      updated_records =
         0;

      reconciliation_records =
         0;

      ignored_records =
         0;

      rejected_records =
         0;

      blocked_records =
         0;

      aborted_records =
         0;

      failed_records =
         0;

      duplicate_records =
         0;

      position_management_attempts =
         0;

      position_management_successes =
         0;

      position_management_failures =
         0;

      lifecycle_attempts =
         0;

      lifecycle_successes =
         0;

      lifecycle_failures =
         0;

      portfolio_attempts =
         0;

      portfolio_successes =
         0;

      portfolio_failures =
         0;

      validation_failures =
         0;

      capacity_failures =
         0;

      internal_failures =
         0;

      peak_record_count =
         0;

      cumulative_execution_microseconds =
         0;

      maximum_execution_microseconds =
         0;

      initialization_time =
         0;

      latest_batch_time =
         0;

      latest_success_time =
         0;

      latest_reconciliation_time =
         0;

      latest_veto_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }

   double SuccessRatePercent()
     {
      if(batch_attempts == 0)
         return(0.0);

      return(
         (double)successful_batches/
         (double)batch_attempts*
         100.0);
     }

   double AverageExecutionMicroseconds()
     {
      if(batch_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_execution_microseconds/
         (double)batch_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Convert execution result to text.                                |
//+------------------------------------------------------------------+
string FTSRecoveryExecutionResultToString(
   const ENUM_FTS_RECOVERY_EXECUTION_RESULT result)
  {
   switch(result)
     {
      case FTS_RECOVERY_EXECUTION_NONE:
         return("NONE");

      case FTS_RECOVERY_EXECUTION_ACCEPTED:
         return("ACCEPTED");

      case FTS_RECOVERY_EXECUTION_RECONSTRUCTED:
         return("RECONSTRUCTED");

      case FTS_RECOVERY_EXECUTION_UPDATED:
         return("UPDATED");

      case FTS_RECOVERY_EXECUTION_RECONCILIATION_MARKED:
         return("RECONCILIATION_MARKED");

      case FTS_RECOVERY_EXECUTION_IGNORED:
         return("IGNORED");

      case FTS_RECOVERY_EXECUTION_REJECTED:
         return("REJECTED");

      case FTS_RECOVERY_EXECUTION_BLOCKED:
         return("BLOCKED");

      case FTS_RECOVERY_EXECUTION_ABORTED:
         return("ABORTED");

      case FTS_RECOVERY_EXECUTION_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert component result to text.                                |
//+------------------------------------------------------------------+
string FTSRecoveryComponentResultToString(
   const ENUM_FTS_RECOVERY_COMPONENT_RESULT result)
  {
   switch(result)
     {
      case FTS_RECOVERY_COMPONENT_NONE:
         return("NONE");

      case FTS_RECOVERY_COMPONENT_NOT_REQUIRED:
         return("NOT_REQUIRED");

      case FTS_RECOVERY_COMPONENT_COMPLETED:
         return("COMPLETED");

      case FTS_RECOVERY_COMPONENT_ALREADY_PRESENT:
         return("ALREADY_PRESENT");

      case FTS_RECOVERY_COMPONENT_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_RECOVERY_COMPONENT_REJECTED:
         return("REJECTED");

      case FTS_RECOVERY_COMPONENT_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert batch result to text.                                    |
//+------------------------------------------------------------------+
string FTSRecoveryExecutionBatchResultToString(
   const ENUM_FTS_RECOVERY_EXECUTION_BATCH_RESULT result)
  {
   switch(result)
     {
      case FTS_RECOVERY_EXECUTION_BATCH_NONE:
         return("NONE");

      case FTS_RECOVERY_EXECUTION_BATCH_COMPLETED:
         return("COMPLETED");

      case FTS_RECOVERY_EXECUTION_BATCH_COMPLETED_WITH_WARNING:
         return("COMPLETED_WITH_WARNING");

      case FTS_RECOVERY_EXECUTION_BATCH_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_RECOVERY_EXECUTION_BATCH_VETOED:
         return("VETOED");

      case FTS_RECOVERY_EXECUTION_BATCH_PLANS_UNAVAILABLE:
         return("PLANS_UNAVAILABLE");

      case FTS_RECOVERY_EXECUTION_BATCH_INVALID_OUTCOME:
         return("INVALID_OUTCOME");

      case FTS_RECOVERY_EXECUTION_BATCH_CAPACITY_REACHED:
         return("CAPACITY_REACHED");

      case FTS_RECOVERY_EXECUTION_BATCH_VALIDATION_FAILED:
         return("VALIDATION_FAILED");

      case FTS_RECOVERY_EXECUTION_BATCH_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate component outcome.                                      |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryComponentOutcome(
   SFTSRecoveryComponentOutcome &outcome,
   string                       &error_message)
  {
   error_message =
      "";

   if(!outcome.valid)
     {
      error_message =
         "Recovery component outcome is not marked valid.";

      return(false);
     }

   if(outcome.plan_id == 0 ||
      outcome.outcome_time <= 0)
     {
      error_message =
         "Recovery component outcome identity is invalid.";

      return(false);
     }

   if(outcome.position_management_result <=
         FTS_RECOVERY_COMPONENT_NONE ||
      outcome.position_management_result >
         FTS_RECOVERY_COMPONENT_FAILED ||
      outcome.trade_lifecycle_result <=
         FTS_RECOVERY_COMPONENT_NONE ||
      outcome.trade_lifecycle_result >
         FTS_RECOVERY_COMPONENT_FAILED ||
      outcome.portfolio_result <=
         FTS_RECOVERY_COMPONENT_NONE ||
      outcome.portfolio_result >
         FTS_RECOVERY_COMPONENT_FAILED)
     {
      error_message =
         "Recovery component outcome classification is invalid.";

      return(false);
     }

   if(!outcome.position_management_required &&
      outcome.position_management_result !=
         FTS_RECOVERY_COMPONENT_NOT_REQUIRED)
     {
      error_message =
         "Non-required Position Management outcome is inconsistent.";

      return(false);
     }

   if(!outcome.trade_lifecycle_required &&
      outcome.trade_lifecycle_result !=
         FTS_RECOVERY_COMPONENT_NOT_REQUIRED)
     {
      error_message =
         "Non-required Trade Lifecycle outcome is inconsistent.";

      return(false);
     }

   if(!outcome.portfolio_required &&
      outcome.portfolio_result !=
         FTS_RECOVERY_COMPONENT_NOT_REQUIRED)
     {
      error_message =
         "Non-required Portfolio outcome is inconsistent.";

      return(false);
     }

   if(outcome.position_management_successful &&
      outcome.position_management_result !=
         FTS_RECOVERY_COMPONENT_COMPLETED &&
      outcome.position_management_result !=
         FTS_RECOVERY_COMPONENT_ALREADY_PRESENT)
     {
      error_message =
         "Successful Position Management outcome has failure classification.";

      return(false);
     }

   if(outcome.trade_lifecycle_successful &&
      outcome.trade_lifecycle_result !=
         FTS_RECOVERY_COMPONENT_COMPLETED &&
      outcome.trade_lifecycle_result !=
         FTS_RECOVERY_COMPONENT_ALREADY_PRESENT)
     {
      error_message =
         "Successful Trade Lifecycle outcome has failure classification.";

      return(false);
     }

   if(outcome.portfolio_successful &&
      outcome.portfolio_result !=
         FTS_RECOVERY_COMPONENT_COMPLETED &&
      outcome.portfolio_result !=
         FTS_RECOVERY_COMPONENT_ALREADY_PRESENT)
     {
      error_message =
         "Successful Portfolio outcome has failure classification.";

      return(false);
     }

   if(outcome.reconciliation_required &&
      !outcome.capital_safety_veto)
     {
      error_message =
         "Recovery component reconciliation lacks capital-safety veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate execution record.                                       |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryExecutionRecord(
   SFTSRecoveryExecutionRecord &record,
   string                      &error_message)
  {
   error_message =
      "";

   if(!record.valid)
     {
      error_message =
         "Recovery execution record is not marked valid.";

      return(false);
     }

   if(record.execution_record_id == 0 ||
      record.execution_batch_id == 0 ||
      record.plan_id == 0 ||
      record.decision_id == 0 ||
      record.recovery_item_id == 0 ||
      record.execution_time <= 0)
     {
      error_message =
         "Recovery execution-record identity is invalid.";

      return(false);
     }

   if(record.action <=
         FTS_RECOVERY_RECONSTRUCTION_NONE ||
      record.action >
         FTS_RECOVERY_RECONSTRUCTION_ABORT)
     {
      error_message =
         "Recovery execution action is invalid.";

      return(false);
     }

   if(record.result <=
         FTS_RECOVERY_EXECUTION_NONE ||
      record.result >
         FTS_RECOVERY_EXECUTION_FAILED)
     {
      error_message =
         "Recovery execution result is invalid.";

      return(false);
     }

   if(record.exposure_increasing ||
      record.broker_mutation_attempted)
     {
      error_message =
         "Recovery execution attempted prohibited exposure or broker mutation.";

      return(false);
     }

   if(record.reconstruction_completed)
     {
      if(record.result !=
            FTS_RECOVERY_EXECUTION_RECONSTRUCTED &&
         record.result !=
            FTS_RECOVERY_EXECUTION_UPDATED)
        {
         error_message =
            "Completed Recovery reconstruction has inconsistent result.";

         return(false);
        }

      if(record.reconciliation_required ||
         record.capital_safety_veto)
        {
         error_message =
            "Completed Recovery reconstruction contains a safety block.";

         return(false);
        }
     }

   if(record.reconciliation_required &&
      !record.capital_safety_veto)
     {
      error_message =
         "Recovery execution reconciliation lacks capital-safety veto.";

      return(false);
     }

   if(record.successful &&
      !record.completed)
     {
      error_message =
         "Successful Recovery execution record is not completed.";

      return(false);
     }

   if(record.duplicate_execution &&
      !record.idempotent)
     {
      error_message =
         "Duplicate Recovery execution is not marked idempotent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate execution batch.                                        |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryExecutionBatchResult(
   SFTSRecoveryExecutionBatchResult &batch_result,
   string                           &error_message)
  {
   error_message =
      "";

   if(!batch_result.valid)
     {
      error_message =
         "Recovery execution batch is not marked valid.";

      return(false);
     }

   if(batch_result.batch_id == 0 ||
      batch_result.execution_time <= 0)
     {
      error_message =
         "Recovery execution-batch identity is invalid.";

      return(false);
     }

   if(batch_result.result <=
         FTS_RECOVERY_EXECUTION_BATCH_NONE ||
      batch_result.result >
         FTS_RECOVERY_EXECUTION_BATCH_INTERNAL_ERROR)
     {
      error_message =
         "Recovery execution-batch classification is invalid.";

      return(false);
     }

   if(batch_result.source_plan_count < 0 ||
      batch_result.execution_record_count < 0 ||
      batch_result.accepted_count < 0 ||
      batch_result.reconstructed_count < 0 ||
      batch_result.updated_count < 0 ||
      batch_result.reconciliation_count < 0 ||
      batch_result.ignored_count < 0 ||
      batch_result.rejected_count < 0 ||
      batch_result.blocked_count < 0 ||
      batch_result.aborted_count < 0 ||
      batch_result.failed_count < 0 ||
      batch_result.duplicate_count < 0)
     {
      error_message =
         "Recovery execution-batch counts cannot be negative.";

      return(false);
     }

   const int classified_count =
      batch_result.accepted_count+
      batch_result.reconstructed_count+
      batch_result.updated_count+
      batch_result.reconciliation_count+
      batch_result.ignored_count+
      batch_result.rejected_count+
      batch_result.blocked_count+
      batch_result.aborted_count+
      batch_result.failed_count;

   if(classified_count !=
      batch_result.execution_record_count)
     {
      error_message =
         "Recovery execution classifications do not equal record count.";

      return(false);
     }

   if(batch_result.execution_record_count >
      batch_result.source_plan_count)
     {
      error_message =
         "Recovery execution-record count exceeds source plans.";

      return(false);
     }

   if(batch_result.reconciliation_required &&
      !batch_result.capital_safety_veto)
     {
      error_message =
         "Recovery execution-batch reconciliation lacks veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate execution statistics.                                   |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryExecutionStatistics(
   SFTSRecoveryExecutionStatistics &statistics,
   string                          &error_message)
  {
   error_message =
      "";

   if(statistics.successful_batches+
      statistics.failed_batches >
      statistics.batch_attempts)
     {
      error_message =
         "Recovery execution outcomes exceed batch attempts.";

      return(false);
     }

   if(statistics.warning_batches >
         statistics.successful_batches ||
      statistics.reconciliation_batches >
         statistics.successful_batches ||
      statistics.veto_batches >
         statistics.successful_batches)
     {
      error_message =
         "Recovery execution classifications exceed successful batches.";

      return(false);
     }

   const ulong classified_records =
      statistics.accepted_records+
      statistics.reconstructed_records+
      statistics.updated_records+
      statistics.reconciliation_records+
      statistics.ignored_records+
      statistics.rejected_records+
      statistics.blocked_records+
      statistics.aborted_records+
      statistics.failed_records;

   if(classified_records >
      statistics.execution_records_created)
     {
      error_message =
         "Recovery classified execution records exceed created records.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Recovery Reconciliation Execution Coordinator.                   |
//+------------------------------------------------------------------+
class CFTSRecoveryExecutionCoordinator
  {
private:
   SFTSRecoveryConfig              m_config;
   SFTSRecoveryExecutionRecord     m_records[];
   SFTSRecoveryExecutionStatistics m_statistics;

   ulong                           m_next_batch_id;
   ulong                           m_next_execution_record_id;

   int                             m_record_count;

   datetime                        m_initialization_time;
   datetime                        m_latest_execution_time;

   bool                            m_initialized;
   bool                            m_records_available;
   bool                            m_reconciliation_required;
   bool                            m_capital_safety_veto;

   //+------------------------------------------------------------------+
   //| Record execution latency.                                       |
   //+------------------------------------------------------------------+
   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current_microseconds >= start_microseconds ?
         current_microseconds-start_microseconds :
         0;

      m_statistics.cumulative_execution_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_execution_microseconds)
        {
         m_statistics.maximum_execution_microseconds =
            elapsed;
        }

      return(elapsed);
     }

   //+------------------------------------------------------------------+
   //| Find archived record by plan ID.                                |
   //+------------------------------------------------------------------+
   int FindRecordIndexByPlanId(
      const ulong plan_id)
     {
      if(plan_id == 0)
         return(-1);

      for(int index = 0;
          index < m_record_count;
          index++)
        {
         if(m_records[index].plan_id ==
            plan_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find supplied component outcome by plan ID.                     |
   //+------------------------------------------------------------------+
   int FindOutcomeIndex(
      SFTSRecoveryComponentOutcome &outcomes[],
      const int                     outcome_count,
      const ulong                   plan_id)
     {
      for(int index = 0;
          index < outcome_count;
          index++)
        {
         if(outcomes[index].plan_id ==
            plan_id)
            return(index);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Return whether a component result is successful.                |
   //+------------------------------------------------------------------+
   bool ComponentResultSuccessful(
      const ENUM_FTS_RECOVERY_COMPONENT_RESULT result)
     {
      return(
         result ==
            FTS_RECOVERY_COMPONENT_COMPLETED ||
         result ==
            FTS_RECOVERY_COMPONENT_ALREADY_PRESENT ||
         result ==
            FTS_RECOVERY_COMPONENT_NOT_REQUIRED);
     }

   //+------------------------------------------------------------------+
   //| Build deterministic successful component outcome.              |
   //+------------------------------------------------------------------+
   void BuildDeterministicOutcome(
      SFTSRecoveryReconstructionPlan &plan,
      SFTSRecoveryComponentOutcome   &outcome)
     {
      outcome.Reset();

      outcome.plan_id =
         plan.plan_id;

      outcome.outcome_time =
         FTSRecoverySafeCurrentTime();

      outcome.position_management_required =
         plan.rebuild_position_management;

      outcome.trade_lifecycle_required =
         plan.rebuild_trade_lifecycle;

      outcome.portfolio_required =
         plan.rebuild_portfolio;

      outcome.position_management_result =
         plan.rebuild_position_management ?
         FTS_RECOVERY_COMPONENT_COMPLETED :
         FTS_RECOVERY_COMPONENT_NOT_REQUIRED;

      outcome.trade_lifecycle_result =
         plan.rebuild_trade_lifecycle ?
         FTS_RECOVERY_COMPONENT_COMPLETED :
         FTS_RECOVERY_COMPONENT_NOT_REQUIRED;

      outcome.portfolio_result =
         plan.rebuild_portfolio ?
         FTS_RECOVERY_COMPONENT_COMPLETED :
         FTS_RECOVERY_COMPONENT_NOT_REQUIRED;

      outcome.position_management_successful =
         plan.rebuild_position_management;

      outcome.trade_lifecycle_successful =
         plan.rebuild_trade_lifecycle;

      outcome.portfolio_successful =
         plan.rebuild_portfolio;

      outcome.reconciliation_required =
         false;

      outcome.capital_safety_veto =
         false;

      outcome.valid =
         true;

      outcome.message =
         "Deterministic Recovery component execution completed.";

      outcome.error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Copy plan identity into execution record.                       |
   //+------------------------------------------------------------------+
   void ApplyPlanIdentity(
      SFTSRecoveryReconstructionPlan &plan,
      SFTSRecoveryExecutionRecord    &record)
     {
      record.plan_id =
         plan.plan_id;

      record.decision_id =
         plan.decision_id;

      record.recovery_item_id =
         plan.recovery_item_id;

      record.position_ticket =
         plan.position_ticket;

      record.managed_position_id =
         plan.managed_position_id;

      record.lifecycle_id =
         plan.lifecycle_id;

      record.portfolio_position_id =
         plan.portfolio_position_id;

      record.execution_source_record_id =
         plan.execution_record_id;

      record.symbol =
         plan.symbol;

      record.action =
         plan.action;

      record.reason =
         plan.reason;

      record.exposure_increasing =
         plan.exposure_increasing;

      record.broker_mutation_attempted =
         plan.broker_mutation_required;
     }

   //+------------------------------------------------------------------+
   //| Build one execution record.                                     |
   //+------------------------------------------------------------------+
   bool BuildExecutionRecord(
      const ulong                       batch_id,
      SFTSRecoveryReconstructionPlan   &plan,
      SFTSRecoveryComponentOutcome     &outcome,
      SFTSRecoveryExecutionRecord      &record,
      string                           &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(m_next_execution_record_id == 0)
        {
         error_message =
            "Recovery execution-record identifier overflow.";

         return(false);
        }

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      record.execution_record_id =
         m_next_execution_record_id;

      m_next_execution_record_id++;

      record.execution_batch_id =
         batch_id;

      ApplyPlanIdentity(
         plan,
         record);

      record.execution_time =
         FTSRecoverySafeCurrentTime();

      record.position_management_result =
         outcome.position_management_result;

      record.trade_lifecycle_result =
         outcome.trade_lifecycle_result;

      record.portfolio_result =
         outcome.portfolio_result;

      record.position_management_attempted =
         plan.rebuild_position_management;

      record.trade_lifecycle_attempted =
         plan.rebuild_trade_lifecycle;

      record.portfolio_attempted =
         plan.rebuild_portfolio;

      record.position_management_successful =
         ComponentResultSuccessful(
            outcome.position_management_result);

      record.trade_lifecycle_successful =
         ComponentResultSuccessful(
            outcome.trade_lifecycle_result);

      record.portfolio_successful =
         ComponentResultSuccessful(
            outcome.portfolio_result);

      record.completed =
         true;

      record.successful =
         false;

      record.reconstruction_completed =
         false;

      record.reconciliation_required =
         false;

      record.capital_safety_veto =
         false;

      record.duplicate_execution =
         false;

      record.idempotent =
         false;

      if(plan.exposure_increasing ||
         plan.broker_mutation_required)
        {
         record.result =
            FTS_RECOVERY_EXECUTION_BLOCKED;

         record.reconciliation_required =
            true;

         record.capital_safety_veto =
            true;

         record.message =
            "Recovery plan blocked because it requires prohibited exposure or broker mutation.";
        }
      else
      {
         switch(plan.action)
           {
            case FTS_RECOVERY_RECONSTRUCTION_ACCEPT_EXISTING:
               record.result =
                  FTS_RECOVERY_EXECUTION_ACCEPTED;

               record.successful =
                  true;

               record.message =
                  "Existing recovered state accepted.";
               break;

            case FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE:
            case FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE:
              {
               const bool components_successful =
                  (!plan.rebuild_position_management ||
                   record.position_management_successful) &&
                  (!plan.rebuild_trade_lifecycle ||
                   record.trade_lifecycle_successful) &&
                  (!plan.rebuild_portfolio ||
                   record.portfolio_successful);

               if(plan.reconstruction_allowed &&
                  plan.status ==
                     FTS_RECOVERY_RECONSTRUCTION_STATUS_READY &&
                  components_successful &&
                  !outcome.reconciliation_required &&
                  !outcome.capital_safety_veto)
                 {
                  record.result =
                     plan.action ==
                        FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE ?
                     FTS_RECOVERY_EXECUTION_RECONSTRUCTED :
                     FTS_RECOVERY_EXECUTION_UPDATED;

                  record.reconstruction_completed =
                     true;

                  record.successful =
                     true;

                  record.message =
                     plan.action ==
                        FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE ?
                     "Recovery internal state reconstruction completed." :
                     "Recovery internal state update completed.";
                 }
               else
                 {
                  record.result =
                     FTS_RECOVERY_EXECUTION_BLOCKED;

                  record.reconciliation_required =
                     true;

                  record.capital_safety_veto =
                     true;

                  record.message =
                     "Recovery reconstruction blocked by component or safety outcome.";
                 }

               break;
              }

            case FTS_RECOVERY_RECONSTRUCTION_MARK_RECONCILIATION:
               record.result =
                  FTS_RECOVERY_EXECUTION_RECONCILIATION_MARKED;

               record.reconciliation_required =
                  true;

               record.capital_safety_veto =
                  true;

               record.message =
                  "Recovery reconciliation requirement preserved.";
               break;

            case FTS_RECOVERY_RECONSTRUCTION_IGNORE:
               record.result =
                  FTS_RECOVERY_EXECUTION_IGNORED;

               record.successful =
                  true;

               record.message =
                  "Foreign or manual broker state ignored.";
               break;

            case FTS_RECOVERY_RECONSTRUCTION_REJECT:
               record.result =
                  FTS_RECOVERY_EXECUTION_REJECTED;

               record.reconciliation_required =
                  true;

               record.capital_safety_veto =
                  true;

               record.message =
                  "Recovery plan rejected.";
               break;

            case FTS_RECOVERY_RECONSTRUCTION_ABORT:
               record.result =
                  FTS_RECOVERY_EXECUTION_ABORTED;

               record.reconciliation_required =
                  true;

               record.capital_safety_veto =
                  true;

               record.message =
                  "Recovery execution aborted.";
               break;

            default:
               record.result =
                  FTS_RECOVERY_EXECUTION_FAILED;

               record.reconciliation_required =
                  true;

               record.capital_safety_veto =
                  true;

               record.message =
                  "Unsupported Recovery reconstruction action.";
               break;
           }
      }

      if(outcome.reconciliation_required ||
         outcome.capital_safety_veto)
        {
         record.reconciliation_required =
            true;

         record.capital_safety_veto =
            true;

         if(record.result ==
               FTS_RECOVERY_EXECUTION_RECONSTRUCTED ||
            record.result ==
               FTS_RECOVERY_EXECUTION_UPDATED)
           {
            record.result =
               FTS_RECOVERY_EXECUTION_BLOCKED;

            record.reconstruction_completed =
               false;

            record.successful =
               false;
           }
        }

      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      record.elapsed_microseconds =
         current_microseconds >= start_microseconds ?
         current_microseconds-start_microseconds :
         0;

      record.valid =
         true;

      record.error_message =
         record.successful ?
         "" :
         record.message;

      string validation_error =
         "";

      if(!FTSValidateRecoveryExecutionRecord(
            record,
            validation_error))
        {
         record.valid =
            false;

         record.result =
            FTS_RECOVERY_EXECUTION_FAILED;

         record.successful =
            false;

         record.reconstruction_completed =
            false;

         record.reconciliation_required =
            true;

         record.capital_safety_veto =
            true;

         record.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build idempotent duplicate record.                              |
   //+------------------------------------------------------------------+
   bool BuildDuplicateRecord(
      const ulong                       batch_id,
      SFTSRecoveryReconstructionPlan   &plan,
      SFTSRecoveryExecutionRecord      &record,
      string                           &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(m_next_execution_record_id == 0)
        {
         error_message =
            "Recovery duplicate execution-record identifier overflow.";

         return(false);
        }

      record.execution_record_id =
         m_next_execution_record_id;

      m_next_execution_record_id++;

      record.execution_batch_id =
         batch_id;

      ApplyPlanIdentity(
         plan,
         record);

      record.result =
         FTS_RECOVERY_EXECUTION_REJECTED;

      record.position_management_result =
         FTS_RECOVERY_COMPONENT_NOT_REQUIRED;

      record.trade_lifecycle_result =
         FTS_RECOVERY_COMPONENT_NOT_REQUIRED;

      record.portfolio_result =
         FTS_RECOVERY_COMPONENT_NOT_REQUIRED;

      record.execution_time =
         FTSRecoverySafeCurrentTime();

      record.duplicate_execution =
         true;

      record.idempotent =
         true;

      record.reconstruction_completed =
         false;

      record.reconciliation_required =
         false;

      record.capital_safety_veto =
         false;

      record.completed =
         true;

      record.successful =
         true;

      record.valid =
         true;

      record.message =
         "Recovery plan was already executed; duplicate execution was ignored idempotently.";

      record.error_message =
         "";

      return(
         FTSValidateRecoveryExecutionRecord(
            record,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Append candidate record.                                        |
   //+------------------------------------------------------------------+
   bool AppendCandidateRecord(
      SFTSRecoveryExecutionRecord &candidate_records[],
      int                         &candidate_count,
      SFTSRecoveryExecutionRecord &record,
      string                      &error_message)
     {
      error_message =
         "";

      if(candidate_count >=
            FTS_MAX_RECOVERY_DECISIONS ||
         candidate_count >=
            m_config.maximum_recovery_items)
        {
         error_message =
            "Recovery execution-record capacity reached.";

         return(false);
        }

      const int new_size =
         candidate_count+
         1;

      if(ArrayResize(
            candidate_records,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Recovery execution candidate storage.";

         return(false);
        }

      candidate_records[candidate_count] =
         record;

      candidate_count =
         new_size;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Commit execution records atomically.                            |
   //+------------------------------------------------------------------+
   bool CommitRecords(
      SFTSRecoveryExecutionRecord &candidate_records[],
      const int                    candidate_count,
      string                      &error_message)
     {
      error_message =
         "";

      const int existing_count =
         m_record_count;

      const int new_total =
         existing_count+
         candidate_count;

      if(new_total >
            FTS_MAX_RECOVERY_DECISIONS ||
         new_total >
            m_config.maximum_recovery_items)
        {
         error_message =
            "Recovery execution archive capacity reached.";

         return(false);
        }

      SFTSRecoveryExecutionRecord committed[];
      ArrayFree(
         committed);

      if(new_total > 0)
        {
         if(ArrayResize(
               committed,
               new_total) !=
            new_total)
           {
            error_message =
               "Unable to allocate Recovery execution archive candidate.";

            return(false);
           }

         for(int index = 0;
             index < existing_count;
             index++)
           {
            committed[index] =
               m_records[index];
           }

         for(int index = 0;
             index < candidate_count;
             index++)
           {
            committed[existing_count+index] =
               candidate_records[index];
           }
        }

      ArrayFree(
         m_records);

      if(new_total > 0)
        {
         if(ArrayResize(
               m_records,
               new_total) !=
            new_total)
           {
            ArrayFree(
               committed);

            error_message =
               "Unable to commit Recovery execution archive.";

            return(false);
           }

         for(int index = 0;
             index < new_total;
             index++)
           {
            m_records[index] =
               committed[index];
           }
        }

      m_record_count =
         new_total;

      ArrayFree(
         committed);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update component statistics.                                    |
   //+------------------------------------------------------------------+
   void UpdateComponentStatistics(
      SFTSRecoveryExecutionRecord &record)
     {
      if(record.position_management_attempted)
        {
         m_statistics.position_management_attempts++;

         if(record.position_management_successful)
            m_statistics.position_management_successes++;
         else
            m_statistics.position_management_failures++;
        }

      if(record.trade_lifecycle_attempted)
        {
         m_statistics.lifecycle_attempts++;

         if(record.trade_lifecycle_successful)
            m_statistics.lifecycle_successes++;
         else
            m_statistics.lifecycle_failures++;
        }

      if(record.portfolio_attempted)
        {
         m_statistics.portfolio_attempts++;

         if(record.portfolio_successful)
            m_statistics.portfolio_successes++;
         else
            m_statistics.portfolio_failures++;
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRecoveryExecutionCoordinator()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_records);

      m_statistics.Reset();

      m_next_batch_id =
         1;

      m_next_execution_record_id =
         1;

      m_record_count =
         0;

      m_initialization_time =
         0;

      m_latest_execution_time =
         0;

      m_initialized =
         false;

      m_records_available =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;
     }

   //+------------------------------------------------------------------+
   //| Initialize coordinator.                                        |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRecoveryConfig &configuration,
      string             &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Recovery Execution Coordinator is already initialized.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            configuration_error;

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery Execution Coordinator initialization time.";

         return(false);
        }

      m_config =
         configuration;

      ArrayFree(
         m_records);

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_batch_id =
         1;

      m_next_execution_record_id =
         1;

      m_record_count =
         0;

      m_initialization_time =
         current_time;

      m_latest_execution_time =
         0;

      m_initialized =
         true;

      m_records_available =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Execute Recovery plans using supplied component outcomes.       |
   //+------------------------------------------------------------------+
   bool ExecutePlans(
      CFTSRecoveryStateReconstructor   &reconstructor,
      SFTSRecoveryComponentOutcome     &component_outcomes[],
      const int                         outcome_count,
      SFTSRecoveryExecutionBatchResult &batch_result,
      string                           &error_message)
     {
      batch_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Execution Coordinator is not initialized.";

         return(false);
        }

      if(!reconstructor.IsInitialized() ||
         !reconstructor.HasPlans())
        {
         error_message =
            "Recovery reconstruction plans are unavailable.";

         return(false);
        }

      if(outcome_count < 0 ||
         outcome_count >
            ArraySize(component_outcomes))
        {
         error_message =
            "Recovery component-outcome count is invalid.";

         return(false);
        }

      if(m_next_batch_id == 0)
        {
         error_message =
            "Recovery execution-batch identifier overflow.";

         return(false);
        }

      const ulong batch_id =
         m_next_batch_id;

      m_next_batch_id++;

      const datetime execution_time =
         FTSRecoverySafeCurrentTime();

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.batch_attempts++;

      SFTSRecoveryReconstructionPlan plans[];
      int plan_count =
         0;

      string copy_error =
         "";

      if(!reconstructor.CopyPlans(
            plans,
            plan_count,
            copy_error))
        {
         batch_result.batch_id =
            batch_id;

         batch_result.result =
            FTS_RECOVERY_EXECUTION_BATCH_PLANS_UNAVAILABLE;

         batch_result.execution_time =
            execution_time;

         batch_result.capital_safety_veto =
            true;

         batch_result.valid =
            true;

         batch_result.message =
            copy_error;

         batch_result.error_message =
            copy_error;

         m_statistics.failed_batches++;
         m_statistics.latest_failure_time =
            execution_time;
         m_statistics.last_error =
            copy_error;

         error_message =
            copy_error;

         return(false);
        }

      for(int index = 0;
          index < outcome_count;
          index++)
        {
         string outcome_error =
            "";

         if(!FTSValidateRecoveryComponentOutcome(
               component_outcomes[index],
               outcome_error))
           {
            ArrayFree(
               plans);

            batch_result.batch_id =
               batch_id;

            batch_result.result =
               FTS_RECOVERY_EXECUTION_BATCH_INVALID_OUTCOME;

            batch_result.source_plan_count =
               plan_count;

            batch_result.execution_time =
               execution_time;

            batch_result.capital_safety_veto =
               true;

            batch_result.valid =
               true;

            batch_result.message =
               outcome_error;

            batch_result.error_message =
               outcome_error;

            m_statistics.failed_batches++;
            m_statistics.validation_failures++;
            m_statistics.latest_failure_time =
               execution_time;
            m_statistics.last_error =
               outcome_error;

            error_message =
               outcome_error;

            return(false);
           }
        }

      SFTSRecoveryExecutionRecord candidate_records[];
      ArrayFree(
         candidate_records);

      int candidate_count =
         0;

      int accepted_count =
         0;

      int reconstructed_count =
         0;

      int updated_count =
         0;

      int reconciliation_count =
         0;

      int ignored_count =
         0;

      int rejected_count =
         0;

      int blocked_count =
         0;

      int aborted_count =
         0;

      int failed_count =
         0;

      int duplicate_count =
         0;

      for(int index = 0;
          index < plan_count;
          index++)
        {
         string plan_error =
            "";

         if(!FTSValidateRecoveryReconstructionPlan(
               plans[index],
               plan_error))
           {
            ArrayFree(
               plans);

            ArrayFree(
               candidate_records);

            batch_result.batch_id =
               batch_id;

            batch_result.result =
               FTS_RECOVERY_EXECUTION_BATCH_VALIDATION_FAILED;

            batch_result.source_plan_count =
               plan_count;

            batch_result.execution_record_count =
               candidate_count;

            batch_result.execution_time =
               execution_time;

            batch_result.capital_safety_veto =
               true;

            batch_result.valid =
               true;

            batch_result.message =
               plan_error;

            batch_result.error_message =
               plan_error;

            m_statistics.failed_batches++;
            m_statistics.validation_failures++;
            m_statistics.latest_failure_time =
               execution_time;
            m_statistics.last_error =
               plan_error;

            error_message =
               plan_error;

            return(false);
           }

         SFTSRecoveryExecutionRecord record;
         record.Reset();

         string record_error =
            "";

         if(FindRecordIndexByPlanId(
               plans[index].plan_id) >= 0)
           {
            if(!BuildDuplicateRecord(
                  batch_id,
                  plans[index],
                  record,
                  record_error))
              {
               ArrayFree(
                  plans);

               ArrayFree(
                  candidate_records);

               error_message =
                  record_error;

               return(false);
              }

            duplicate_count++;
           }
         else
           {
            SFTSRecoveryComponentOutcome outcome;
            outcome.Reset();

            const int outcome_index =
               FindOutcomeIndex(
                  component_outcomes,
                  outcome_count,
                  plans[index].plan_id);

            if(outcome_index >= 0)
              {
               outcome =
                  component_outcomes[outcome_index];
              }
            else
              {
               BuildDeterministicOutcome(
                  plans[index],
                  outcome);
              }

            if(!BuildExecutionRecord(
                  batch_id,
                  plans[index],
                  outcome,
                  record,
                  record_error))
              {
               ArrayFree(
                  plans);

               ArrayFree(
                  candidate_records);

               batch_result.batch_id =
                  batch_id;

               batch_result.result =
                  FTS_RECOVERY_EXECUTION_BATCH_VALIDATION_FAILED;

               batch_result.source_plan_count =
                  plan_count;

               batch_result.execution_record_count =
                  candidate_count;

               batch_result.execution_time =
                  execution_time;

               batch_result.capital_safety_veto =
                  true;

               batch_result.valid =
                  true;

               batch_result.message =
                  record_error;

               batch_result.error_message =
                  record_error;

               m_statistics.failed_batches++;
               m_statistics.validation_failures++;
               m_statistics.latest_failure_time =
                  execution_time;
               m_statistics.last_error =
                  record_error;

               error_message =
                  record_error;

               return(false);
              }
           }

         string append_error =
            "";

         if(!AppendCandidateRecord(
               candidate_records,
               candidate_count,
               record,
               append_error))
           {
            ArrayFree(
               plans);

            ArrayFree(
               candidate_records);

            batch_result.batch_id =
               batch_id;

            batch_result.result =
               FTS_RECOVERY_EXECUTION_BATCH_CAPACITY_REACHED;

            batch_result.source_plan_count =
               plan_count;

            batch_result.execution_record_count =
               candidate_count;

            batch_result.execution_time =
               execution_time;

            batch_result.capital_safety_veto =
               true;

            batch_result.valid =
               true;

            batch_result.message =
               append_error;

            batch_result.error_message =
               append_error;

            m_statistics.failed_batches++;
            m_statistics.capacity_failures++;
            m_statistics.latest_failure_time =
               execution_time;
            m_statistics.last_error =
               append_error;

            error_message =
               append_error;

            return(false);
           }

         switch(record.result)
           {
            case FTS_RECOVERY_EXECUTION_ACCEPTED:
               accepted_count++;
               break;

            case FTS_RECOVERY_EXECUTION_RECONSTRUCTED:
               reconstructed_count++;
               break;

            case FTS_RECOVERY_EXECUTION_UPDATED:
               updated_count++;
               break;

            case FTS_RECOVERY_EXECUTION_RECONCILIATION_MARKED:
               reconciliation_count++;
               break;

            case FTS_RECOVERY_EXECUTION_IGNORED:
               ignored_count++;
               break;

            case FTS_RECOVERY_EXECUTION_REJECTED:
               rejected_count++;
               break;

            case FTS_RECOVERY_EXECUTION_BLOCKED:
               blocked_count++;
               break;

            case FTS_RECOVERY_EXECUTION_ABORTED:
               aborted_count++;
               break;

            case FTS_RECOVERY_EXECUTION_FAILED:
               failed_count++;
               break;

            default:
               failed_count++;
               break;
           }

         UpdateComponentStatistics(
            record);
        }

      const bool reconciliation_required =
         reconciliation_count > 0 ||
         blocked_count > 0 ||
         aborted_count > 0 ||
         failed_count > 0;

      const bool capital_safety_veto =
         reconciliation_required;

      string commit_error =
         "";

      if(!CommitRecords(
            candidate_records,
            candidate_count,
            commit_error))
        {
         ArrayFree(
            plans);

         ArrayFree(
            candidate_records);

         batch_result.batch_id =
            batch_id;

         batch_result.result =
            FTS_RECOVERY_EXECUTION_BATCH_INTERNAL_ERROR;

         batch_result.source_plan_count =
            plan_count;

         batch_result.execution_record_count =
            candidate_count;

         batch_result.execution_time =
            execution_time;

         batch_result.capital_safety_veto =
            true;

         batch_result.valid =
            true;

         batch_result.message =
            commit_error;

         batch_result.error_message =
            commit_error;

         m_statistics.failed_batches++;
         m_statistics.internal_failures++;
         m_statistics.latest_failure_time =
            execution_time;
         m_statistics.last_error =
            commit_error;

         error_message =
            commit_error;

         return(false);
        }

      const ulong elapsed =
         RecordLatency(
            start_microseconds);

      batch_result.batch_id =
         batch_id;

      batch_result.source_plan_count =
         plan_count;

      batch_result.execution_record_count =
         candidate_count;

      batch_result.accepted_count =
         accepted_count;

      batch_result.reconstructed_count =
         reconstructed_count;

      batch_result.updated_count =
         updated_count;

      batch_result.reconciliation_count =
         reconciliation_count;

      batch_result.ignored_count =
         ignored_count;

      batch_result.rejected_count =
         rejected_count;

      batch_result.blocked_count =
         blocked_count;

      batch_result.aborted_count =
         aborted_count;

      batch_result.failed_count =
         failed_count;

      batch_result.duplicate_count =
         duplicate_count;

      batch_result.execution_time =
         execution_time;

      batch_result.elapsed_microseconds =
         elapsed;

      batch_result.completed =
         true;

      batch_result.reconciliation_required =
         reconciliation_required;

      batch_result.capital_safety_veto =
         capital_safety_veto;

      batch_result.valid =
         true;

      if(capital_safety_veto)
        {
         batch_result.result =
            FTS_RECOVERY_EXECUTION_BATCH_RECONCILIATION_REQUIRED;

         batch_result.message =
            StringFormat(
               "Recovery execution requires reconciliation. Records=%d Reconciliation=%d Blocked=%d Failed=%d.",
               candidate_count,
               reconciliation_count,
               blocked_count,
               failed_count);
        }
      else
      if(reconstructed_count > 0 ||
         updated_count > 0 ||
         ignored_count > 0 ||
         duplicate_count > 0)
        {
         batch_result.result =
            FTS_RECOVERY_EXECUTION_BATCH_COMPLETED_WITH_WARNING;

         batch_result.message =
            StringFormat(
               "Recovery execution completed with managed actions. Reconstructed=%d Updated=%d Ignored=%d.",
               reconstructed_count,
               updated_count,
               ignored_count);
        }
      else
        {
         batch_result.result =
            FTS_RECOVERY_EXECUTION_BATCH_COMPLETED;

         batch_result.message =
            StringFormat(
               "Recovery execution completed. Accepted=%d.",
               accepted_count);
        }

      batch_result.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateRecoveryExecutionBatchResult(
            batch_result,
            validation_error))
        {
         batch_result.valid =
            false;

         batch_result.completed =
            false;

         batch_result.capital_safety_veto =
            true;

         batch_result.error_message =
            validation_error;

         m_statistics.failed_batches++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            execution_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         ArrayFree(
            plans);

         ArrayFree(
            candidate_records);

         return(false);
        }

      m_records_available =
         true;

      m_reconciliation_required =
         reconciliation_required;

      m_capital_safety_veto =
         capital_safety_veto;

      m_latest_execution_time =
         execution_time;

      m_statistics.successful_batches++;

      if(batch_result.result ==
         FTS_RECOVERY_EXECUTION_BATCH_COMPLETED_WITH_WARNING)
         m_statistics.warning_batches++;

      if(reconciliation_required)
        {
         m_statistics.reconciliation_batches++;

         m_statistics.latest_reconciliation_time =
            execution_time;
        }

      if(capital_safety_veto)
        {
         m_statistics.veto_batches++;

         m_statistics.latest_veto_time =
            execution_time;
        }

      m_statistics.execution_records_created +=
         (ulong)candidate_count;

      m_statistics.accepted_records +=
         (ulong)accepted_count;

      m_statistics.reconstructed_records +=
         (ulong)reconstructed_count;

      m_statistics.updated_records +=
         (ulong)updated_count;

      m_statistics.reconciliation_records +=
         (ulong)reconciliation_count;

      m_statistics.ignored_records +=
         (ulong)ignored_count;

      m_statistics.rejected_records +=
         (ulong)rejected_count;

      m_statistics.blocked_records +=
         (ulong)blocked_count;

      m_statistics.aborted_records +=
         (ulong)aborted_count;

      m_statistics.failed_records +=
         (ulong)failed_count;

      m_statistics.duplicate_records +=
         (ulong)duplicate_count;

      if((ulong)m_record_count >
         m_statistics.peak_record_count)
        {
         m_statistics.peak_record_count =
            (ulong)m_record_count;
        }

      m_statistics.latest_batch_time =
         execution_time;

      m_statistics.latest_success_time =
         execution_time;

      m_statistics.last_error =
         "";

      ArrayFree(
         plans);

      ArrayFree(
         candidate_records);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Execute using deterministic successful internal outcomes.      |
   //+------------------------------------------------------------------+
   bool ExecutePlansDeterministic(
      CFTSRecoveryStateReconstructor   &reconstructor,
      SFTSRecoveryExecutionBatchResult &batch_result,
      string                           &error_message)
     {
      SFTSRecoveryComponentOutcome outcomes[];
      ArrayFree(
         outcomes);

      return(
         ExecutePlans(
            reconstructor,
            outcomes,
            0,
            batch_result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy immutable execution records.                              |
   //+------------------------------------------------------------------+
   bool CopyExecutionRecords(
      SFTSRecoveryExecutionRecord &records[],
      int                         &copied_count,
      string                      &error_message)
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
            "Recovery Execution Coordinator is not initialized.";

         return(false);
        }

      if(!m_records_available)
        {
         error_message =
            "Recovery execution records are unavailable.";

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
            "Unable to allocate Recovery execution-record copy.";

         return(false);
        }

      for(int index = 0;
          index < m_record_count;
          index++)
        {
         records[index] =
            m_records[index];
        }

      copied_count =
         m_record_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Query execution record by ID.                                  |
   //+------------------------------------------------------------------+
   bool GetExecutionRecordById(
      const ulong                  execution_record_id,
      SFTSRecoveryExecutionRecord &record,
      string                      &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_records_available)
        {
         error_message =
            "Recovery execution records are unavailable.";

         return(false);
        }

      for(int index = 0;
          index < m_record_count;
          index++)
        {
         if(m_records[index].execution_record_id !=
            execution_record_id)
            continue;

         record =
            m_records[index];

         return(true);
        }

      error_message =
         "Recovery execution record ID was not found.";

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Query execution record by plan ID.                             |
   //+------------------------------------------------------------------+
   bool GetExecutionRecordByPlanId(
      const ulong                  plan_id,
      SFTSRecoveryExecutionRecord &record,
      string                      &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_records_available)
        {
         error_message =
            "Recovery execution records are unavailable.";

         return(false);
        }

      const int index =
         FindRecordIndexByPlanId(
            plan_id);

      if(index < 0)
        {
         error_message =
            "Recovery execution record for plan was not found.";

         return(false);
        }

      record =
         m_records[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return coordinator statistics.                                 |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSRecoveryExecutionStatistics &statistics,
      string                          &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Execution Coordinator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(
         FTSValidateRecoveryExecutionStatistics(
            statistics,
            error_message));
     }

   int ExecutionRecordCount()
     {
      return(m_record_count);
     }

   bool CapitalSafetyVeto()
     {
      if(!m_initialized ||
         !m_records_available)
         return(true);

      return(m_capital_safety_veto);
     }

   bool ReconciliationRequired()
     {
      return(
         m_records_available &&
         m_reconciliation_required);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool HasExecutionRecords()
     {
      return(m_records_available);
     }

   void Clear()
     {
      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_records_available =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;
     }

   void Shutdown()
     {
      Clear();

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_batch_id =
         1;

      m_next_execution_record_id =
         1;

      m_initialization_time =
         0;

      m_latest_execution_time =
         0;

      m_initialized =
         false;
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 22 Part 5 - Recovery Safety Coordination                   |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Safety finding category.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_SAFETY_FINDING_TYPE
  {
   FTS_RECOVERY_SAFETY_FINDING_NONE = 0,

   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_BROKER_TICKET,
   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_DISCOVERY_ID,
   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_EXPECTED_ID,
   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_MANAGED_ID,
   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_LIFECYCLE_ID,
   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_PORTFOLIO_ID,
   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_EXECUTION_SOURCE_ID,
   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_RECOVERY_ITEM_ID,
   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_DECISION_ID,
   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_PLAN_ID,
   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_EXECUTION_RECORD_ID,
   FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_PLAN_EXECUTION,

   FTS_RECOVERY_SAFETY_FINDING_MISSING_BROKER_POSITION,
   FTS_RECOVERY_SAFETY_FINDING_MISSING_EXPECTED_POSITION,
   FTS_RECOVERY_SAFETY_FINDING_MISSING_BROKER_RECORD,
   FTS_RECOVERY_SAFETY_FINDING_MISSING_EXPECTED_RECORD,
   FTS_RECOVERY_SAFETY_FINDING_MISSING_RECOVERY_ITEM,
   FTS_RECOVERY_SAFETY_FINDING_MISSING_DECISION,
   FTS_RECOVERY_SAFETY_FINDING_MISSING_PLAN,

   FTS_RECOVERY_SAFETY_FINDING_UNKNOWN_FTS_POSITION,
   FTS_RECOVERY_SAFETY_FINDING_UNRESOLVED_ITEM,
   FTS_RECOVERY_SAFETY_FINDING_COMPONENT_VETO,
   FTS_RECOVERY_SAFETY_FINDING_COMPONENT_UNAVAILABLE
  };

//+------------------------------------------------------------------+
//| Safety finding severity.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_SAFETY_SEVERITY
  {
   FTS_RECOVERY_SAFETY_SEVERITY_NONE = 0,
   FTS_RECOVERY_SAFETY_SEVERITY_INFORMATION,
   FTS_RECOVERY_SAFETY_SEVERITY_WARNING,
   FTS_RECOVERY_SAFETY_SEVERITY_RECONCILIATION,
   FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL
  };

//+------------------------------------------------------------------+
//| Duplicate evaluation result.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_DUPLICATE_RESULT
  {
   FTS_RECOVERY_DUPLICATE_RESULT_NONE = 0,
   FTS_RECOVERY_DUPLICATE_RESULT_CLEAR,
   FTS_RECOVERY_DUPLICATE_RESULT_DETECTED,
   FTS_RECOVERY_DUPLICATE_RESULT_COMPONENT_UNAVAILABLE,
   FTS_RECOVERY_DUPLICATE_RESULT_CAPACITY_REACHED,
   FTS_RECOVERY_DUPLICATE_RESULT_VALIDATION_FAILED,
   FTS_RECOVERY_DUPLICATE_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Missing-state evaluation result.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_MISSING_RESULT
  {
   FTS_RECOVERY_MISSING_RESULT_NONE = 0,
   FTS_RECOVERY_MISSING_RESULT_CLEAR,
   FTS_RECOVERY_MISSING_RESULT_WARNING,
   FTS_RECOVERY_MISSING_RESULT_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_MISSING_RESULT_COMPONENT_UNAVAILABLE,
   FTS_RECOVERY_MISSING_RESULT_CAPACITY_REACHED,
   FTS_RECOVERY_MISSING_RESULT_VALIDATION_FAILED,
   FTS_RECOVERY_MISSING_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Final safety-evaluation result.                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_SAFETY_RESULT
  {
   FTS_RECOVERY_SAFETY_RESULT_NONE = 0,
   FTS_RECOVERY_SAFETY_RESULT_HEALTHY,
   FTS_RECOVERY_SAFETY_RESULT_WARNING,
   FTS_RECOVERY_SAFETY_RESULT_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_SAFETY_RESULT_VETOED,
   FTS_RECOVERY_SAFETY_RESULT_COMPONENT_UNAVAILABLE,
   FTS_RECOVERY_SAFETY_RESULT_VALIDATION_FAILED,
   FTS_RECOVERY_SAFETY_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Immutable Recovery safety finding.                               |
//+------------------------------------------------------------------+
struct SFTSRecoverySafetyFinding
  {
   ulong finding_id;

   ENUM_FTS_RECOVERY_SAFETY_FINDING_TYPE finding_type;
   ENUM_FTS_RECOVERY_SAFETY_SEVERITY severity;

   ulong primary_id;
   ulong secondary_id;
   ulong position_ticket;

   string symbol;

   datetime detection_time;

   bool duplicate;
   bool missing;
   bool unresolved;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool resolved;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      finding_id =
         0;

      finding_type =
         FTS_RECOVERY_SAFETY_FINDING_NONE;

      severity =
         FTS_RECOVERY_SAFETY_SEVERITY_NONE;

      primary_id =
         0;

      secondary_id =
         0;

      position_ticket =
         0;

      symbol =
         "";

      detection_time =
         0;

      duplicate =
         false;

      missing =
         false;

      unresolved =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      resolved =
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
//| Duplicate evaluation result contract.                            |
//+------------------------------------------------------------------+
struct SFTSRecoveryDuplicateEvaluationResult
  {
   ulong evaluation_id;

   ENUM_FTS_RECOVERY_DUPLICATE_RESULT result;

   int broker_count;
   int expected_count;
   int item_count;
   int decision_count;
   int plan_count;
   int execution_record_count;

   int duplicate_count;
   int critical_duplicate_count;
   int idempotent_duplicate_count;

   datetime evaluation_time;

   ulong elapsed_microseconds;

   bool completed;
   bool duplicate_detected;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      evaluation_id =
         0;

      result =
         FTS_RECOVERY_DUPLICATE_RESULT_NONE;

      broker_count =
         0;

      expected_count =
         0;

      item_count =
         0;

      decision_count =
         0;

      plan_count =
         0;

      execution_record_count =
         0;

      duplicate_count =
         0;

      critical_duplicate_count =
         0;

      idempotent_duplicate_count =
         0;

      evaluation_time =
         0;

      elapsed_microseconds =
         0;

      completed =
         false;

      duplicate_detected =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Missing-state evaluation result contract.                        |
//+------------------------------------------------------------------+
struct SFTSRecoveryMissingEvaluationResult
  {
   ulong evaluation_id;

   ENUM_FTS_RECOVERY_MISSING_RESULT result;

   int expected_position_count;
   int broker_position_count;
   int recovery_item_count;
   int decision_count;
   int plan_count;
   int execution_record_count;

   int missing_broker_position_count;
   int missing_expected_record_count;
   int missing_broker_record_count;
   int missing_item_count;
   int missing_decision_count;
   int missing_plan_count;
   int unknown_fts_position_count;
   int unresolved_item_count;

   datetime evaluation_time;

   ulong elapsed_microseconds;

   bool completed;
   bool missing_state_detected;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      evaluation_id =
         0;

      result =
         FTS_RECOVERY_MISSING_RESULT_NONE;

      expected_position_count =
         0;

      broker_position_count =
         0;

      recovery_item_count =
         0;

      decision_count =
         0;

      plan_count =
         0;

      execution_record_count =
         0;

      missing_broker_position_count =
         0;

      missing_expected_record_count =
         0;

      missing_broker_record_count =
         0;

      missing_item_count =
         0;

      missing_decision_count =
         0;

      missing_plan_count =
         0;

      unknown_fts_position_count =
         0;

      unresolved_item_count =
         0;

      evaluation_time =
         0;

      elapsed_microseconds =
         0;

      completed =
         false;

      missing_state_detected =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      valid =
         false;

      message =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Final Recovery safety evaluation.                                |
//+------------------------------------------------------------------+
struct SFTSRecoverySafetyEvaluationResult
  {
   ulong evaluation_id;

   ENUM_FTS_RECOVERY_SAFETY_RESULT result;

   SFTSRecoveryDuplicateEvaluationResult duplicate_result;
   SFTSRecoveryMissingEvaluationResult missing_result;
   SFTSRecoveryHealth health;

   int total_finding_count;
   int duplicate_finding_count;
   int missing_finding_count;
   int warning_count;
   int reconciliation_count;
   int critical_count;

   datetime evaluation_time;

   ulong elapsed_microseconds;

   bool completed;
   bool synchronized;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool operational;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      evaluation_id =
         0;

      result =
         FTS_RECOVERY_SAFETY_RESULT_NONE;

      duplicate_result.Reset();
      missing_result.Reset();
      health.Reset();

      total_finding_count =
         0;

      duplicate_finding_count =
         0;

      missing_finding_count =
         0;

      warning_count =
         0;

      reconciliation_count =
         0;

      critical_count =
         0;

      evaluation_time =
         0;

      elapsed_microseconds =
         0;

      completed =
         false;

      synchronized =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      operational =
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
//| Part 5 public safety snapshot.                                   |
//+------------------------------------------------------------------+
struct SFTSRecoverySafetySnapshot
  {
   SFTSRecoverySafetyEvaluationResult latest_evaluation;
   SFTSRecoveryHealth health;

   int duplicate_finding_count;
   int missing_finding_count;
   int total_finding_count;

   datetime initialization_time;
   datetime latest_evaluation_time;
   datetime snapshot_time;

   bool initialized;
   bool evaluation_available;
   bool duplicate_detected;
   bool missing_state_detected;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool operational;
   bool valid;

   string last_error;

   void Reset()
     {
      latest_evaluation.Reset();
      health.Reset();

      duplicate_finding_count =
         0;

      missing_finding_count =
         0;

      total_finding_count =
         0;

      initialization_time =
         0;

      latest_evaluation_time =
         0;

      snapshot_time =
         0;

      initialized =
         false;

      evaluation_available =
         false;

      duplicate_detected =
         false;

      missing_state_detected =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      operational =
         false;

      valid =
         false;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Duplicate Detector statistics.                                   |
//+------------------------------------------------------------------+
struct SFTSRecoveryDuplicateStatistics
  {
   ulong evaluation_attempts;
   ulong successful_evaluations;
   ulong duplicate_evaluations;
   ulong failed_evaluations;

   ulong findings_created;

   ulong broker_ticket_duplicates;
   ulong discovery_id_duplicates;
   ulong expected_id_duplicates;
   ulong managed_id_duplicates;
   ulong lifecycle_id_duplicates;
   ulong portfolio_id_duplicates;
   ulong execution_source_id_duplicates;
   ulong recovery_item_id_duplicates;
   ulong decision_id_duplicates;
   ulong plan_id_duplicates;
   ulong execution_record_id_duplicates;
   ulong duplicate_plan_executions;
   ulong idempotent_duplicate_executions;

   ulong reconciliation_findings;
   ulong veto_findings;

   ulong validation_failures;
   ulong capacity_failures;
   ulong internal_failures;

   ulong peak_finding_count;

   ulong cumulative_evaluation_microseconds;
   ulong maximum_evaluation_microseconds;

   datetime initialization_time;
   datetime latest_evaluation_time;
   datetime latest_duplicate_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      evaluation_attempts =
         0;

      successful_evaluations =
         0;

      duplicate_evaluations =
         0;

      failed_evaluations =
         0;

      findings_created =
         0;

      broker_ticket_duplicates =
         0;

      discovery_id_duplicates =
         0;

      expected_id_duplicates =
         0;

      managed_id_duplicates =
         0;

      lifecycle_id_duplicates =
         0;

      portfolio_id_duplicates =
         0;

      execution_source_id_duplicates =
         0;

      recovery_item_id_duplicates =
         0;

      decision_id_duplicates =
         0;

      plan_id_duplicates =
         0;

      execution_record_id_duplicates =
         0;

      duplicate_plan_executions =
         0;

      idempotent_duplicate_executions =
         0;

      reconciliation_findings =
         0;

      veto_findings =
         0;

      validation_failures =
         0;

      capacity_failures =
         0;

      internal_failures =
         0;

      peak_finding_count =
         0;

      cumulative_evaluation_microseconds =
         0;

      maximum_evaluation_microseconds =
         0;

      initialization_time =
         0;

      latest_evaluation_time =
         0;

      latest_duplicate_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Missing-position Coordinator statistics.                         |
//+------------------------------------------------------------------+
struct SFTSRecoveryMissingStatistics
  {
   ulong evaluation_attempts;
   ulong successful_evaluations;
   ulong warning_evaluations;
   ulong reconciliation_evaluations;
   ulong failed_evaluations;

   ulong findings_created;

   ulong missing_broker_positions;
   ulong missing_expected_records;
   ulong missing_broker_records;
   ulong missing_recovery_items;
   ulong missing_decisions;
   ulong missing_plans;
   ulong unknown_fts_positions;
   ulong unresolved_items;

   ulong reconciliation_findings;
   ulong veto_findings;

   ulong validation_failures;
   ulong capacity_failures;
   ulong internal_failures;

   ulong peak_finding_count;

   ulong cumulative_evaluation_microseconds;
   ulong maximum_evaluation_microseconds;

   datetime initialization_time;
   datetime latest_evaluation_time;
   datetime latest_missing_time;
   datetime latest_reconciliation_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      evaluation_attempts =
         0;

      successful_evaluations =
         0;

      warning_evaluations =
         0;

      reconciliation_evaluations =
         0;

      failed_evaluations =
         0;

      findings_created =
         0;

      missing_broker_positions =
         0;

      missing_expected_records =
         0;

      missing_broker_records =
         0;

      missing_recovery_items =
         0;

      missing_decisions =
         0;

      missing_plans =
         0;

      unknown_fts_positions =
         0;

      unresolved_items =
         0;

      reconciliation_findings =
         0;

      veto_findings =
         0;

      validation_failures =
         0;

      capacity_failures =
         0;

      internal_failures =
         0;

      peak_finding_count =
         0;

      cumulative_evaluation_microseconds =
         0;

      maximum_evaluation_microseconds =
         0;

      initialization_time =
         0;

      latest_evaluation_time =
         0;

      latest_missing_time =
         0;

      latest_reconciliation_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Final Safety Coordinator statistics.                             |
//+------------------------------------------------------------------+
struct SFTSRecoverySafetyStatistics
  {
   ulong evaluation_attempts;
   ulong successful_evaluations;
   ulong healthy_evaluations;
   ulong warning_evaluations;
   ulong reconciliation_evaluations;
   ulong veto_evaluations;
   ulong failed_evaluations;

   ulong duplicate_findings;
   ulong missing_findings;
   ulong warning_findings;
   ulong reconciliation_findings;
   ulong critical_findings;

   ulong component_vetoes;
   ulong component_unavailable_failures;
   ulong validation_failures;
   ulong internal_failures;

   ulong cumulative_evaluation_microseconds;
   ulong maximum_evaluation_microseconds;

   datetime initialization_time;
   datetime latest_evaluation_time;
   datetime latest_healthy_time;
   datetime latest_warning_time;
   datetime latest_reconciliation_time;
   datetime latest_veto_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      evaluation_attempts =
         0;

      successful_evaluations =
         0;

      healthy_evaluations =
         0;

      warning_evaluations =
         0;

      reconciliation_evaluations =
         0;

      veto_evaluations =
         0;

      failed_evaluations =
         0;

      duplicate_findings =
         0;

      missing_findings =
         0;

      warning_findings =
         0;

      reconciliation_findings =
         0;

      critical_findings =
         0;

      component_vetoes =
         0;

      component_unavailable_failures =
         0;

      validation_failures =
         0;

      internal_failures =
         0;

      cumulative_evaluation_microseconds =
         0;

      maximum_evaluation_microseconds =
         0;

      initialization_time =
         0;

      latest_evaluation_time =
         0;

      latest_healthy_time =
         0;

      latest_warning_time =
         0;

      latest_reconciliation_time =
         0;

      latest_veto_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Convert safety finding to text.                                  |
//+------------------------------------------------------------------+
string FTSRecoverySafetyFindingTypeToString(
   const ENUM_FTS_RECOVERY_SAFETY_FINDING_TYPE finding_type)
  {
   switch(finding_type)
     {
      case FTS_RECOVERY_SAFETY_FINDING_NONE:
         return("NONE");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_BROKER_TICKET:
         return("DUPLICATE_BROKER_TICKET");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_DISCOVERY_ID:
         return("DUPLICATE_DISCOVERY_ID");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_EXPECTED_ID:
         return("DUPLICATE_EXPECTED_ID");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_MANAGED_ID:
         return("DUPLICATE_MANAGED_ID");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_LIFECYCLE_ID:
         return("DUPLICATE_LIFECYCLE_ID");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_PORTFOLIO_ID:
         return("DUPLICATE_PORTFOLIO_ID");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_EXECUTION_SOURCE_ID:
         return("DUPLICATE_EXECUTION_SOURCE_ID");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_RECOVERY_ITEM_ID:
         return("DUPLICATE_RECOVERY_ITEM_ID");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_DECISION_ID:
         return("DUPLICATE_DECISION_ID");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_PLAN_ID:
         return("DUPLICATE_PLAN_ID");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_EXECUTION_RECORD_ID:
         return("DUPLICATE_EXECUTION_RECORD_ID");

      case FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_PLAN_EXECUTION:
         return("DUPLICATE_PLAN_EXECUTION");

      case FTS_RECOVERY_SAFETY_FINDING_MISSING_BROKER_POSITION:
         return("MISSING_BROKER_POSITION");

      case FTS_RECOVERY_SAFETY_FINDING_MISSING_EXPECTED_POSITION:
         return("MISSING_EXPECTED_POSITION");

      case FTS_RECOVERY_SAFETY_FINDING_MISSING_BROKER_RECORD:
         return("MISSING_BROKER_RECORD");

      case FTS_RECOVERY_SAFETY_FINDING_MISSING_EXPECTED_RECORD:
         return("MISSING_EXPECTED_RECORD");

      case FTS_RECOVERY_SAFETY_FINDING_MISSING_RECOVERY_ITEM:
         return("MISSING_RECOVERY_ITEM");

      case FTS_RECOVERY_SAFETY_FINDING_MISSING_DECISION:
         return("MISSING_DECISION");

      case FTS_RECOVERY_SAFETY_FINDING_MISSING_PLAN:
         return("MISSING_PLAN");

      case FTS_RECOVERY_SAFETY_FINDING_UNKNOWN_FTS_POSITION:
         return("UNKNOWN_FTS_POSITION");

      case FTS_RECOVERY_SAFETY_FINDING_UNRESOLVED_ITEM:
         return("UNRESOLVED_ITEM");

      case FTS_RECOVERY_SAFETY_FINDING_COMPONENT_VETO:
         return("COMPONENT_VETO");

      case FTS_RECOVERY_SAFETY_FINDING_COMPONENT_UNAVAILABLE:
         return("COMPONENT_UNAVAILABLE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert severity to text.                                        |
//+------------------------------------------------------------------+
string FTSRecoverySafetySeverityToString(
   const ENUM_FTS_RECOVERY_SAFETY_SEVERITY severity)
  {
   switch(severity)
     {
      case FTS_RECOVERY_SAFETY_SEVERITY_NONE:
         return("NONE");

      case FTS_RECOVERY_SAFETY_SEVERITY_INFORMATION:
         return("INFORMATION");

      case FTS_RECOVERY_SAFETY_SEVERITY_WARNING:
         return("WARNING");

      case FTS_RECOVERY_SAFETY_SEVERITY_RECONCILIATION:
         return("RECONCILIATION");

      case FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL:
         return("CRITICAL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate safety finding.                                         |
//+------------------------------------------------------------------+
bool FTSValidateRecoverySafetyFinding(
   SFTSRecoverySafetyFinding &finding,
   string                    &error_message)
  {
   error_message =
      "";

   if(!finding.valid)
     {
      error_message =
         "Recovery safety finding is not marked valid.";

      return(false);
     }

   if(finding.finding_id == 0 ||
      finding.detection_time <= 0)
     {
      error_message =
         "Recovery safety-finding identity is invalid.";

      return(false);
     }

   if(finding.finding_type <=
         FTS_RECOVERY_SAFETY_FINDING_NONE ||
      finding.finding_type >
         FTS_RECOVERY_SAFETY_FINDING_COMPONENT_UNAVAILABLE)
     {
      error_message =
         "Recovery safety-finding classification is invalid.";

      return(false);
     }

   if(finding.severity <=
         FTS_RECOVERY_SAFETY_SEVERITY_NONE ||
      finding.severity >
         FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL)
     {
      error_message =
         "Recovery safety-finding severity is invalid.";

      return(false);
     }

   if(finding.duplicate &&
      finding.missing)
     {
      error_message =
         "Recovery safety finding cannot be duplicate and missing simultaneously.";

      return(false);
     }

   if(finding.reconciliation_required &&
      !finding.capital_safety_veto)
     {
      error_message =
         "Recovery safety finding requiring reconciliation lacks veto.";

      return(false);
     }

   if(finding.severity ==
         FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL &&
      !finding.capital_safety_veto)
     {
      error_message =
         "Critical Recovery safety finding lacks veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate duplicate evaluation.                                   |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryDuplicateEvaluationResult(
   SFTSRecoveryDuplicateEvaluationResult &result,
   string                                &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Recovery duplicate evaluation is not marked valid.";

      return(false);
     }

   if(result.evaluation_id == 0 ||
      result.evaluation_time <= 0)
     {
      error_message =
         "Recovery duplicate-evaluation identity is invalid.";

      return(false);
     }

   if(result.result <=
         FTS_RECOVERY_DUPLICATE_RESULT_NONE ||
      result.result >
         FTS_RECOVERY_DUPLICATE_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Recovery duplicate result classification is invalid.";

      return(false);
     }

   if(result.duplicate_count < 0 ||
      result.critical_duplicate_count < 0 ||
      result.idempotent_duplicate_count < 0)
     {
      error_message =
         "Recovery duplicate counts cannot be negative.";

      return(false);
     }

   if(result.critical_duplicate_count >
         result.duplicate_count ||
      result.idempotent_duplicate_count >
         result.duplicate_count)
     {
      error_message =
         "Recovery duplicate subtype counts are inconsistent.";

      return(false);
     }

   if(result.reconciliation_required &&
      !result.capital_safety_veto)
     {
      error_message =
         "Recovery duplicate reconciliation lacks veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate missing-state evaluation.                               |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryMissingEvaluationResult(
   SFTSRecoveryMissingEvaluationResult &result,
   string                              &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Recovery missing-state evaluation is not marked valid.";

      return(false);
     }

   if(result.evaluation_id == 0 ||
      result.evaluation_time <= 0)
     {
      error_message =
         "Recovery missing-state evaluation identity is invalid.";

      return(false);
     }

   if(result.result <=
         FTS_RECOVERY_MISSING_RESULT_NONE ||
      result.result >
         FTS_RECOVERY_MISSING_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Recovery missing-state classification is invalid.";

      return(false);
     }

   if(result.missing_broker_position_count < 0 ||
      result.missing_expected_record_count < 0 ||
      result.missing_broker_record_count < 0 ||
      result.missing_item_count < 0 ||
      result.missing_decision_count < 0 ||
      result.missing_plan_count < 0 ||
      result.unknown_fts_position_count < 0 ||
      result.unresolved_item_count < 0)
     {
      error_message =
         "Recovery missing-state counts cannot be negative.";

      return(false);
     }

   if(result.reconciliation_required &&
      !result.capital_safety_veto)
     {
      error_message =
         "Recovery missing-state reconciliation lacks veto.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate final safety evaluation.                                |
//+------------------------------------------------------------------+
bool FTSValidateRecoverySafetyEvaluationResult(
   SFTSRecoverySafetyEvaluationResult &result,
   string                             &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Recovery safety evaluation is not marked valid.";

      return(false);
     }

   if(result.evaluation_id == 0 ||
      result.evaluation_time <= 0)
     {
      error_message =
         "Recovery safety-evaluation identity is invalid.";

      return(false);
     }

   if(result.result <=
         FTS_RECOVERY_SAFETY_RESULT_NONE ||
      result.result >
         FTS_RECOVERY_SAFETY_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Recovery safety-evaluation classification is invalid.";

      return(false);
     }

   if(result.total_finding_count < 0 ||
      result.duplicate_finding_count < 0 ||
      result.missing_finding_count < 0 ||
      result.warning_count < 0 ||
      result.reconciliation_count < 0 ||
      result.critical_count < 0)
     {
      error_message =
         "Recovery safety-evaluation counts cannot be negative.";

      return(false);
     }

   if(result.duplicate_finding_count+
      result.missing_finding_count >
      result.total_finding_count)
     {
      error_message =
         "Recovery safety finding counts exceed total findings.";

      return(false);
     }

   if(result.reconciliation_required &&
      !result.capital_safety_veto)
     {
      error_message =
         "Recovery safety reconciliation lacks veto.";

      return(false);
     }

   if(result.operational &&
      (!result.synchronized ||
       result.reconciliation_required ||
       result.capital_safety_veto))
     {
      error_message =
         "Operational Recovery safety evaluation is inconsistent.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Common finding builder.                                          |
//+------------------------------------------------------------------+
void FTSBuildRecoverySafetyFinding(
   const ulong finding_id,
   const ENUM_FTS_RECOVERY_SAFETY_FINDING_TYPE finding_type,
   const ENUM_FTS_RECOVERY_SAFETY_SEVERITY severity,
   const ulong primary_id,
   const ulong secondary_id,
   const ulong position_ticket,
   const string symbol,
   const bool duplicate,
   const bool missing,
   const bool unresolved,
   const bool reconciliation_required,
   const bool capital_safety_veto,
   const string message,
   SFTSRecoverySafetyFinding &finding)
  {
   finding.Reset();

   finding.finding_id =
      finding_id;

   finding.finding_type =
      finding_type;

   finding.severity =
      severity;

   finding.primary_id =
      primary_id;

   finding.secondary_id =
      secondary_id;

   finding.position_ticket =
      position_ticket;

   finding.symbol =
      symbol;

   finding.detection_time =
      FTSRecoverySafeCurrentTime();

   finding.duplicate =
      duplicate;

   finding.missing =
      missing;

   finding.unresolved =
      unresolved;

   finding.reconciliation_required =
      reconciliation_required;

   finding.capital_safety_veto =
      capital_safety_veto;

   finding.resolved =
      false;

   finding.valid =
      true;

   finding.message =
      message;

   finding.error_message =
      "";
  }

//+------------------------------------------------------------------+
//| Recovery Duplicate Detector.                                     |
//+------------------------------------------------------------------+
class CFTSRecoveryDuplicateDetector
  {
private:
   SFTSRecoveryConfig              m_config;
   SFTSRecoverySafetyFinding       m_findings[];
   SFTSRecoveryDuplicateStatistics m_statistics;

   ulong                           m_next_evaluation_id;
   ulong                           m_next_finding_id;

   int                             m_finding_count;

   datetime                        m_initialization_time;
   datetime                        m_latest_evaluation_time;

   bool                            m_initialized;
   bool                            m_evaluation_available;
   bool                            m_duplicate_detected;
   bool                            m_capital_safety_veto;

   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current >= start_microseconds ?
         current-start_microseconds :
         0;

      m_statistics.cumulative_evaluation_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_evaluation_microseconds)
         m_statistics.maximum_evaluation_microseconds =
            elapsed;

      return(elapsed);
     }

   bool AppendFinding(
      SFTSRecoverySafetyFinding &findings[],
      int                       &finding_count,
      SFTSRecoverySafetyFinding &finding,
      string                    &error_message)
     {
      error_message =
         "";

      if(finding_count >=
            FTS_MAX_RECOVERY_DUPLICATES ||
         finding_count >=
            m_config.maximum_recovery_items)
        {
         error_message =
            "Recovery duplicate-finding capacity reached.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateRecoverySafetyFinding(
            finding,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      const int new_size =
         finding_count+
         1;

      if(ArrayResize(
            findings,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Recovery duplicate findings.";

         return(false);
        }

      findings[finding_count] =
         finding;

      finding_count =
         new_size;

      return(true);
     }

   bool AddDuplicateFinding(
      SFTSRecoverySafetyFinding &findings[],
      int                       &finding_count,
      const ENUM_FTS_RECOVERY_SAFETY_FINDING_TYPE finding_type,
      const ulong primary_id,
      const ulong secondary_id,
      const ulong position_ticket,
      const string symbol,
      const bool idempotent,
      string                    &error_message)
     {
      if(m_next_finding_id == 0)
        {
         error_message =
            "Recovery duplicate-finding identifier overflow.";

         return(false);
        }

      const bool reconciliation_required =
         !idempotent;

      const bool veto =
         reconciliation_required;

      SFTSRecoverySafetyFinding finding;

      FTSBuildRecoverySafetyFinding(
         m_next_finding_id,
         finding_type,
         idempotent ?
            FTS_RECOVERY_SAFETY_SEVERITY_WARNING :
            FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL,
         primary_id,
         secondary_id,
         position_ticket,
         symbol,
         true,
         false,
         !idempotent,
         reconciliation_required,
         veto,
         idempotent ?
            "Idempotent duplicate Recovery plan execution detected." :
            "Structural duplicate Recovery identity detected.",
         finding);

      m_next_finding_id++;

      return(
         AppendFinding(
            findings,
            finding_count,
            finding,
            error_message));
     }

   bool CommitFindings(
      SFTSRecoverySafetyFinding &findings[],
      const int                  finding_count,
      string                    &error_message)
     {
      error_message =
         "";

      SFTSRecoverySafetyFinding committed[];
      ArrayFree(
         committed);

      if(finding_count > 0)
        {
         if(ArrayResize(
               committed,
               finding_count) !=
            finding_count)
           {
            error_message =
               "Unable to allocate Recovery duplicate commit storage.";

            return(false);
           }

         for(int index = 0;
             index < finding_count;
             index++)
            committed[index] =
               findings[index];
        }

      ArrayFree(
         m_findings);

      if(finding_count > 0)
        {
         if(ArrayResize(
               m_findings,
               finding_count) !=
            finding_count)
           {
            ArrayFree(
               committed);

            error_message =
               "Unable to commit Recovery duplicate findings.";

            return(false);
           }

         for(int index = 0;
             index < finding_count;
             index++)
            m_findings[index] =
               committed[index];
        }

      m_finding_count =
         finding_count;

      ArrayFree(
         committed);

      return(true);
     }

public:
   CFTSRecoveryDuplicateDetector()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_findings);

      m_statistics.Reset();

      m_next_evaluation_id =
         1;

      m_next_finding_id =
         1;

      m_finding_count =
         0;

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_initialized =
         false;

      m_evaluation_available =
         false;

      m_duplicate_detected =
         false;

      m_capital_safety_veto =
         true;
     }

   bool Initialize(
      SFTSRecoveryConfig &configuration,
      string             &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Recovery Duplicate Detector is already initialized.";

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
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery Duplicate Detector initialization time.";

         return(false);
        }

      m_config =
         configuration;

      ArrayFree(
         m_findings);

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_evaluation_id =
         1;

      m_next_finding_id =
         1;

      m_finding_count =
         0;

      m_initialization_time =
         current_time;

      m_latest_evaluation_time =
         0;

      m_initialized =
         true;

      m_evaluation_available =
         false;

      m_duplicate_detected =
         false;

      m_capital_safety_veto =
         true;

      return(true);
     }

   bool Evaluate(
      CFTSRecoveryRegistry             &registry,
      CFTSRecoveryPositionMapper       &mapper,
      CFTSRecoveryDecisionEngine       &decision_engine,
      CFTSRecoveryStateReconstructor   &reconstructor,
      CFTSRecoveryExecutionCoordinator &execution_coordinator,
      SFTSRecoveryDuplicateEvaluationResult &result,
      string                           &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Duplicate Detector is not initialized.";

         return(false);
        }

      if(!registry.IsInitialized() ||
         !mapper.IsInitialized() ||
         !decision_engine.IsInitialized() ||
         !reconstructor.IsInitialized() ||
         !execution_coordinator.IsInitialized())
        {
         error_message =
            "One or more Recovery components are unavailable for duplicate evaluation.";

         return(false);
        }

      if(m_next_evaluation_id == 0)
        {
         error_message =
            "Recovery duplicate-evaluation identifier overflow.";

         return(false);
        }

      const ulong evaluation_id =
         m_next_evaluation_id;

      m_next_evaluation_id++;

      const datetime evaluation_time =
         FTSRecoverySafeCurrentTime();

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.evaluation_attempts++;

      SFTSRecoveryBrokerPosition broker_positions[];
      SFTSRecoveryExpectedPosition expected_positions[];
      SFTSRecoveryItem items[];
      SFTSRecoveryDecisionRecord decisions[];
      SFTSRecoveryReconstructionPlan plans[];
      SFTSRecoveryExecutionRecord execution_records[];

      int broker_count = 0;
      int expected_count = 0;
      int item_count = 0;
      int decision_count = 0;
      int plan_count = 0;
      int execution_record_count = 0;

      string copy_error =
         "";

      if(!registry.CopyBrokerPositions(
            broker_positions,
            broker_count,
            copy_error) ||
         !registry.CopyExpectedPositions(
            expected_positions,
            expected_count,
            copy_error) ||
         !mapper.CopyItems(
            items,
            item_count,
            copy_error) ||
         !decision_engine.CopyDecisions(
            decisions,
            decision_count,
            copy_error) ||
         !reconstructor.CopyPlans(
            plans,
            plan_count,
            copy_error) ||
         !execution_coordinator.CopyExecutionRecords(
            execution_records,
            execution_record_count,
            copy_error))
        {
         result.evaluation_id =
            evaluation_id;

         result.result =
            FTS_RECOVERY_DUPLICATE_RESULT_COMPONENT_UNAVAILABLE;

         result.evaluation_time =
            evaluation_time;

         result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         result.capital_safety_veto =
            true;

         result.valid =
            true;

         result.message =
            copy_error;

         result.error_message =
            copy_error;

         m_statistics.failed_evaluations++;
         m_statistics.latest_failure_time =
            evaluation_time;
         m_statistics.last_error =
            copy_error;

         error_message =
            copy_error;

         return(false);
        }

      SFTSRecoverySafetyFinding candidate_findings[];
      ArrayFree(
         candidate_findings);

      int candidate_count =
         0;

      int critical_count =
         0;

      int idempotent_count =
         0;

      for(int first = 0;
          first < broker_count;
          first++)
        {
         for(int second = first+1;
             second < broker_count;
             second++)
           {
            if(broker_positions[first].position_ticket ==
               broker_positions[second].position_ticket)
              {
               if(!AddDuplicateFinding(
                     candidate_findings,
                     candidate_count,
                     FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_BROKER_TICKET,
                     broker_positions[first].discovery_id,
                     broker_positions[second].discovery_id,
                     broker_positions[first].position_ticket,
                     broker_positions[first].symbol,
                     false,
                     error_message))
                  return(false);

               critical_count++;
               m_statistics.broker_ticket_duplicates++;
              }

            if(broker_positions[first].discovery_id ==
               broker_positions[second].discovery_id)
              {
               if(!AddDuplicateFinding(
                     candidate_findings,
                     candidate_count,
                     FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_DISCOVERY_ID,
                     broker_positions[first].discovery_id,
                     broker_positions[second].discovery_id,
                     broker_positions[first].position_ticket,
                     broker_positions[first].symbol,
                     false,
                     error_message))
                  return(false);

               critical_count++;
               m_statistics.discovery_id_duplicates++;
              }
           }
        }

      for(int first = 0;
          first < expected_count;
          first++)
        {
         for(int second = first+1;
             second < expected_count;
             second++)
           {
            ENUM_FTS_RECOVERY_SAFETY_FINDING_TYPE finding_type =
               FTS_RECOVERY_SAFETY_FINDING_NONE;

            ulong primary_id =
               0;

            ulong secondary_id =
               0;

            if(expected_positions[first].expected_id ==
               expected_positions[second].expected_id)
              {
               finding_type =
                  FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_EXPECTED_ID;

               primary_id =
                  expected_positions[first].expected_id;

               secondary_id =
                  expected_positions[second].expected_id;

               m_statistics.expected_id_duplicates++;
              }
            else
            if(expected_positions[first].managed_position_id > 0 &&
               expected_positions[first].managed_position_id ==
                  expected_positions[second].managed_position_id)
              {
               finding_type =
                  FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_MANAGED_ID;

               primary_id =
                  expected_positions[first].managed_position_id;

               secondary_id =
                  expected_positions[second].managed_position_id;

               m_statistics.managed_id_duplicates++;
              }
            else
            if(expected_positions[first].lifecycle_id > 0 &&
               expected_positions[first].lifecycle_id ==
                  expected_positions[second].lifecycle_id)
              {
               finding_type =
                  FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_LIFECYCLE_ID;

               primary_id =
                  expected_positions[first].lifecycle_id;

               secondary_id =
                  expected_positions[second].lifecycle_id;

               m_statistics.lifecycle_id_duplicates++;
              }
            else
            if(expected_positions[first].portfolio_position_id > 0 &&
               expected_positions[first].portfolio_position_id ==
                  expected_positions[second].portfolio_position_id)
              {
               finding_type =
                  FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_PORTFOLIO_ID;

               primary_id =
                  expected_positions[first].portfolio_position_id;

               secondary_id =
                  expected_positions[second].portfolio_position_id;

               m_statistics.portfolio_id_duplicates++;
              }
            else
            if(expected_positions[first].execution_record_id > 0 &&
               expected_positions[first].execution_record_id ==
                  expected_positions[second].execution_record_id)
              {
               finding_type =
                  FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_EXECUTION_SOURCE_ID;

               primary_id =
                  expected_positions[first].execution_record_id;

               secondary_id =
                  expected_positions[second].execution_record_id;

               m_statistics.execution_source_id_duplicates++;
              }

            if(finding_type !=
               FTS_RECOVERY_SAFETY_FINDING_NONE)
              {
               if(!AddDuplicateFinding(
                     candidate_findings,
                     candidate_count,
                     finding_type,
                     primary_id,
                     secondary_id,
                     expected_positions[first].position_ticket,
                     expected_positions[first].symbol,
                     false,
                     error_message))
                  return(false);

               critical_count++;
              }
           }
        }

      for(int first = 0;
          first < item_count;
          first++)
        {
         for(int second = first+1;
             second < item_count;
             second++)
           {
            if(items[first].recovery_item_id ==
               items[second].recovery_item_id)
              {
               if(!AddDuplicateFinding(
                     candidate_findings,
                     candidate_count,
                     FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_RECOVERY_ITEM_ID,
                     items[first].recovery_item_id,
                     items[second].recovery_item_id,
                     items[first].position_ticket,
                     items[first].symbol,
                     false,
                     error_message))
                  return(false);

               critical_count++;
               m_statistics.recovery_item_id_duplicates++;
              }
           }
        }

      for(int first = 0;
          first < decision_count;
          first++)
        {
         for(int second = first+1;
             second < decision_count;
             second++)
           {
            if(decisions[first].decision_id ==
               decisions[second].decision_id)
              {
               if(!AddDuplicateFinding(
                     candidate_findings,
                     candidate_count,
                     FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_DECISION_ID,
                     decisions[first].decision_id,
                     decisions[second].decision_id,
                     decisions[first].position_ticket,
                     "",
                     false,
                     error_message))
                  return(false);

               critical_count++;
               m_statistics.decision_id_duplicates++;
              }
           }
        }

      for(int first = 0;
          first < plan_count;
          first++)
        {
         for(int second = first+1;
             second < plan_count;
             second++)
           {
            if(plans[first].plan_id ==
               plans[second].plan_id)
              {
               if(!AddDuplicateFinding(
                     candidate_findings,
                     candidate_count,
                     FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_PLAN_ID,
                     plans[first].plan_id,
                     plans[second].plan_id,
                     plans[first].position_ticket,
                     plans[first].symbol,
                     false,
                     error_message))
                  return(false);

               critical_count++;
               m_statistics.plan_id_duplicates++;
              }
           }
        }

      for(int first = 0;
          first < execution_record_count;
          first++)
        {
         for(int second = first+1;
             second < execution_record_count;
             second++)
           {
            if(execution_records[first].execution_record_id ==
               execution_records[second].execution_record_id)
              {
               if(!AddDuplicateFinding(
                     candidate_findings,
                     candidate_count,
                     FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_EXECUTION_RECORD_ID,
                     execution_records[first].execution_record_id,
                     execution_records[second].execution_record_id,
                     execution_records[first].position_ticket,
                     execution_records[first].symbol,
                     false,
                     error_message))
                  return(false);

               critical_count++;
               m_statistics.execution_record_id_duplicates++;
              }

            if(execution_records[first].plan_id ==
               execution_records[second].plan_id)
              {
               const bool idempotent =
                  execution_records[first].idempotent ||
                  execution_records[second].idempotent;

               if(!AddDuplicateFinding(
                     candidate_findings,
                     candidate_count,
                     FTS_RECOVERY_SAFETY_FINDING_DUPLICATE_PLAN_EXECUTION,
                     execution_records[first].plan_id,
                     execution_records[second].plan_id,
                     execution_records[first].position_ticket,
                     execution_records[first].symbol,
                     idempotent,
                     error_message))
                  return(false);

               m_statistics.duplicate_plan_executions++;

               if(idempotent)
                 {
                  idempotent_count++;
                  m_statistics.idempotent_duplicate_executions++;
                 }
               else
                  critical_count++;
              }
           }
        }

      string commit_error =
         "";

      if(!CommitFindings(
            candidate_findings,
            candidate_count,
            commit_error))
        {
         error_message =
            commit_error;

         return(false);
        }

      result.evaluation_id =
         evaluation_id;

      result.broker_count =
         broker_count;

      result.expected_count =
         expected_count;

      result.item_count =
         item_count;

      result.decision_count =
         decision_count;

      result.plan_count =
         plan_count;

      result.execution_record_count =
         execution_record_count;

      result.duplicate_count =
         candidate_count;

      result.critical_duplicate_count =
         critical_count;

      result.idempotent_duplicate_count =
         idempotent_count;

      result.evaluation_time =
         evaluation_time;

      result.elapsed_microseconds =
         RecordLatency(
            start_microseconds);

      result.completed =
         true;

      result.duplicate_detected =
         candidate_count > 0;

      result.reconciliation_required =
         critical_count > 0;

      result.capital_safety_veto =
         result.reconciliation_required;

      result.valid =
         true;

      result.result =
         candidate_count == 0 ?
         FTS_RECOVERY_DUPLICATE_RESULT_CLEAR :
         FTS_RECOVERY_DUPLICATE_RESULT_DETECTED;

      result.message =
         candidate_count == 0 ?
         "Recovery duplicate evaluation completed with no duplicates." :
         StringFormat(
            "Recovery duplicate evaluation detected %d findings; critical=%d idempotent=%d.",
            candidate_count,
            critical_count,
            idempotent_count);

      result.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateRecoveryDuplicateEvaluationResult(
            result,
            validation_error))
        {
         result.valid =
            false;

         result.completed =
            false;

         result.capital_safety_veto =
            true;

         result.error_message =
            validation_error;

         m_statistics.failed_evaluations++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            evaluation_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      m_evaluation_available =
         true;

      m_duplicate_detected =
         result.duplicate_detected;

      m_capital_safety_veto =
         result.capital_safety_veto;

      m_latest_evaluation_time =
         evaluation_time;

      m_statistics.successful_evaluations++;

      if(result.duplicate_detected)
        {
         m_statistics.duplicate_evaluations++;
         m_statistics.latest_duplicate_time =
            evaluation_time;
        }

      m_statistics.findings_created +=
         (ulong)candidate_count;

      m_statistics.reconciliation_findings +=
         (ulong)critical_count;

      m_statistics.veto_findings +=
         (ulong)critical_count;

      if((ulong)candidate_count >
         m_statistics.peak_finding_count)
         m_statistics.peak_finding_count =
            (ulong)candidate_count;

      m_statistics.latest_evaluation_time =
         evaluation_time;

      m_statistics.last_error =
         "";

      ArrayFree(broker_positions);
      ArrayFree(expected_positions);
      ArrayFree(items);
      ArrayFree(decisions);
      ArrayFree(plans);
      ArrayFree(execution_records);
      ArrayFree(candidate_findings);

      return(true);
     }

   bool CopyFindings(
      SFTSRecoverySafetyFinding &findings[],
      int                       &copied_count,
      string                    &error_message)
     {
      ArrayFree(
         findings);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized ||
         !m_evaluation_available)
        {
         error_message =
            "Recovery duplicate findings are unavailable.";

         return(false);
        }

      if(m_finding_count == 0)
         return(true);

      if(ArrayResize(
            findings,
            m_finding_count) !=
         m_finding_count)
        {
         error_message =
            "Unable to allocate Recovery duplicate-finding copy.";

         return(false);
        }

      for(int index = 0;
          index < m_finding_count;
          index++)
         findings[index] =
            m_findings[index];

      copied_count =
         m_finding_count;

      return(true);
     }

   bool GetStatistics(
      SFTSRecoveryDuplicateStatistics &statistics,
      string                          &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Duplicate Detector is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(true);
     }

   int FindingCount()
     {
      return(m_finding_count);
     }

   bool DuplicateDetected()
     {
      return(
         m_evaluation_available &&
         m_duplicate_detected);
     }

   bool CapitalSafetyVeto()
     {
      if(!m_initialized ||
         !m_evaluation_available)
         return(true);

      return(m_capital_safety_veto);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool HasEvaluation()
     {
      return(m_evaluation_available);
     }

   void Clear()
     {
      ArrayFree(
         m_findings);

      m_finding_count =
         0;

      m_evaluation_available =
         false;

      m_duplicate_detected =
         false;

      m_capital_safety_veto =
         true;
     }

   void Shutdown()
     {
      Clear();

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_evaluation_id =
         1;

      m_next_finding_id =
         1;

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_initialized =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Missing-position and relationship coordinator.                   |
//+------------------------------------------------------------------+
class CFTSRecoveryMissingPositionCoordinator
  {
private:
   SFTSRecoveryConfig            m_config;
   SFTSRecoverySafetyFinding     m_findings[];
   SFTSRecoveryMissingStatistics m_statistics;

   ulong                         m_next_evaluation_id;
   ulong                         m_next_finding_id;

   int                           m_finding_count;

   datetime                      m_initialization_time;
   datetime                      m_latest_evaluation_time;

   bool                          m_initialized;
   bool                          m_evaluation_available;
   bool                          m_missing_state_detected;
   bool                          m_reconciliation_required;
   bool                          m_capital_safety_veto;

   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current >= start_microseconds ?
         current-start_microseconds :
         0;

      m_statistics.cumulative_evaluation_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_evaluation_microseconds)
         m_statistics.maximum_evaluation_microseconds =
            elapsed;

      return(elapsed);
     }

   bool AppendFinding(
      SFTSRecoverySafetyFinding &findings[],
      int                       &finding_count,
      const ENUM_FTS_RECOVERY_SAFETY_FINDING_TYPE finding_type,
      const ENUM_FTS_RECOVERY_SAFETY_SEVERITY severity,
      const ulong primary_id,
      const ulong secondary_id,
      const ulong position_ticket,
      const string symbol,
      const bool reconciliation_required,
      const string message,
      string                    &error_message)
     {
      error_message =
         "";

      if(finding_count >=
            m_config.maximum_recovery_items)
        {
         error_message =
            "Recovery missing-state finding capacity reached.";

         return(false);
        }

      if(m_next_finding_id == 0)
        {
         error_message =
            "Recovery missing-state finding identifier overflow.";

         return(false);
        }

      SFTSRecoverySafetyFinding finding;

      FTSBuildRecoverySafetyFinding(
         m_next_finding_id,
         finding_type,
         severity,
         primary_id,
         secondary_id,
         position_ticket,
         symbol,
         false,
         true,
         true,
         reconciliation_required,
         reconciliation_required,
         message,
         finding);

      m_next_finding_id++;

      string validation_error =
         "";

      if(!FTSValidateRecoverySafetyFinding(
            finding,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      const int new_size =
         finding_count+
         1;

      if(ArrayResize(
            findings,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Recovery missing-state findings.";

         return(false);
        }

      findings[finding_count] =
         finding;

      finding_count =
         new_size;

      return(true);
     }

   bool BrokerTicketExists(
      SFTSRecoveryBrokerPosition &positions[],
      const int                   count,
      const ulong                 ticket)
     {
      if(ticket == 0)
         return(false);

      for(int index = 0;
          index < count;
          index++)
        {
         if(positions[index].position_ticket ==
            ticket)
            return(true);
        }

      return(false);
     }

   bool ExpectedIdExists(
      SFTSRecoveryExpectedPosition &positions[],
      const int                     count,
      const ulong                   expected_id)
     {
      if(expected_id == 0)
         return(false);

      for(int index = 0;
          index < count;
          index++)
        {
         if(positions[index].expected_id ==
            expected_id)
            return(true);
        }

      return(false);
     }

   bool ItemIdExists(
      SFTSRecoveryItem &items[],
      const int         count,
      const ulong       item_id)
     {
      for(int index = 0;
          index < count;
          index++)
        {
         if(items[index].recovery_item_id ==
            item_id)
            return(true);
        }

      return(false);
     }

   bool DecisionIdExists(
      SFTSRecoveryDecisionRecord &decisions[],
      const int                   count,
      const ulong                 decision_id)
     {
      for(int index = 0;
          index < count;
          index++)
        {
         if(decisions[index].decision_id ==
            decision_id)
            return(true);
        }

      return(false);
     }

   bool PlanIdExists(
      SFTSRecoveryReconstructionPlan &plans[],
      const int                       count,
      const ulong                     plan_id)
     {
      for(int index = 0;
          index < count;
          index++)
        {
         if(plans[index].plan_id ==
            plan_id)
            return(true);
        }

      return(false);
     }

   bool CommitFindings(
      SFTSRecoverySafetyFinding &findings[],
      const int                  finding_count,
      string                    &error_message)
     {
      error_message =
         "";

      SFTSRecoverySafetyFinding committed[];
      ArrayFree(
         committed);

      if(finding_count > 0)
        {
         if(ArrayResize(
               committed,
               finding_count) !=
            finding_count)
           {
            error_message =
               "Unable to allocate Recovery missing-state commit storage.";

            return(false);
           }

         for(int index = 0;
             index < finding_count;
             index++)
            committed[index] =
               findings[index];
        }

      ArrayFree(
         m_findings);

      if(finding_count > 0)
        {
         if(ArrayResize(
               m_findings,
               finding_count) !=
            finding_count)
           {
            ArrayFree(
               committed);

            error_message =
               "Unable to commit Recovery missing-state findings.";

            return(false);
           }

         for(int index = 0;
             index < finding_count;
             index++)
            m_findings[index] =
               committed[index];
        }

      m_finding_count =
         finding_count;

      ArrayFree(
         committed);

      return(true);
     }

public:
   CFTSRecoveryMissingPositionCoordinator()
     {
      m_config.SetDefaults();

      ArrayFree(
         m_findings);

      m_statistics.Reset();

      m_next_evaluation_id =
         1;

      m_next_finding_id =
         1;

      m_finding_count =
         0;

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_initialized =
         false;

      m_evaluation_available =
         false;

      m_missing_state_detected =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;
     }

   bool Initialize(
      SFTSRecoveryConfig &configuration,
      string             &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Recovery Missing Position Coordinator is already initialized.";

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
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Missing Position Coordinator initialization time.";

         return(false);
        }

      m_config =
         configuration;

      ArrayFree(
         m_findings);

      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_evaluation_id =
         1;

      m_next_finding_id =
         1;

      m_finding_count =
         0;

      m_initialization_time =
         current_time;

      m_latest_evaluation_time =
         0;

      m_initialized =
         true;

      m_evaluation_available =
         false;

      m_missing_state_detected =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;

      return(true);
     }

   bool Evaluate(
      CFTSRecoveryRegistry             &registry,
      CFTSRecoveryPositionMapper       &mapper,
      CFTSRecoveryDecisionEngine       &decision_engine,
      CFTSRecoveryStateReconstructor   &reconstructor,
      CFTSRecoveryExecutionCoordinator &execution_coordinator,
      SFTSRecoveryMissingEvaluationResult &result,
      string                           &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Missing Position Coordinator is not initialized.";

         return(false);
        }

      if(!registry.IsInitialized() ||
         !mapper.IsInitialized() ||
         !mapper.IsMappingAvailable() ||
         !decision_engine.IsInitialized() ||
         !decision_engine.HasDecisions() ||
         !reconstructor.IsInitialized() ||
         !reconstructor.HasPlans() ||
         !execution_coordinator.IsInitialized() ||
         !execution_coordinator.HasExecutionRecords())
        {
         error_message =
            "Recovery component state is unavailable for missing-state evaluation.";

         return(false);
        }

      if(m_next_evaluation_id == 0)
        {
         error_message =
            "Recovery missing-state evaluation identifier overflow.";

         return(false);
        }

      const ulong evaluation_id =
         m_next_evaluation_id;

      m_next_evaluation_id++;

      const datetime evaluation_time =
         FTSRecoverySafeCurrentTime();

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.evaluation_attempts++;

      SFTSRecoveryBrokerPosition broker_positions[];
      SFTSRecoveryExpectedPosition expected_positions[];
      SFTSRecoveryItem items[];
      SFTSRecoveryDecisionRecord decisions[];
      SFTSRecoveryReconstructionPlan plans[];
      SFTSRecoveryExecutionRecord execution_records[];

      int broker_count = 0;
      int expected_count = 0;
      int item_count = 0;
      int decision_count = 0;
      int plan_count = 0;
      int execution_record_count = 0;

      string copy_error =
         "";

      if(!registry.CopyBrokerPositions(
            broker_positions,
            broker_count,
            copy_error) ||
         !registry.CopyExpectedPositions(
            expected_positions,
            expected_count,
            copy_error) ||
         !mapper.CopyItems(
            items,
            item_count,
            copy_error) ||
         !decision_engine.CopyDecisions(
            decisions,
            decision_count,
            copy_error) ||
         !reconstructor.CopyPlans(
            plans,
            plan_count,
            copy_error) ||
         !execution_coordinator.CopyExecutionRecords(
            execution_records,
            execution_record_count,
            copy_error))
        {
         result.evaluation_id =
            evaluation_id;

         result.result =
            FTS_RECOVERY_MISSING_RESULT_COMPONENT_UNAVAILABLE;

         result.evaluation_time =
            evaluation_time;

         result.elapsed_microseconds =
            RecordLatency(
               start_microseconds);

         result.capital_safety_veto =
            true;

         result.valid =
            true;

         result.message =
            copy_error;

         result.error_message =
            copy_error;

         m_statistics.failed_evaluations++;
         m_statistics.latest_failure_time =
            evaluation_time;
         m_statistics.last_error =
            copy_error;

         error_message =
            copy_error;

         return(false);
        }

      SFTSRecoverySafetyFinding candidate_findings[];
      ArrayFree(
         candidate_findings);

      int candidate_count = 0;
      int missing_broker_position_count = 0;
      int missing_expected_record_count = 0;
      int missing_broker_record_count = 0;
      int missing_item_count = 0;
      int missing_decision_count = 0;
      int missing_plan_count = 0;
      int unknown_fts_position_count = 0;
      int unresolved_item_count = 0;
      int reconciliation_count = 0;

      for(int index = 0;
          index < expected_count;
          index++)
        {
         if(!expected_positions[index].expected_active ||
            !expected_positions[index].broker_confirmation_expected)
            continue;

         if(BrokerTicketExists(
               broker_positions,
               broker_count,
               expected_positions[index].position_ticket))
            continue;

         const bool reconciliation_required =
            m_config.fail_on_missing_fts_position;

         if(!AppendFinding(
               candidate_findings,
               candidate_count,
               FTS_RECOVERY_SAFETY_FINDING_MISSING_BROKER_POSITION,
               reconciliation_required ?
                  FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL :
                  FTS_RECOVERY_SAFETY_SEVERITY_WARNING,
               expected_positions[index].expected_id,
               0,
               expected_positions[index].position_ticket,
               expected_positions[index].symbol,
               reconciliation_required,
               "Expected active FTS position is absent from broker state.",
               error_message))
            return(false);

         missing_broker_position_count++;
         m_statistics.missing_broker_positions++;

         if(reconciliation_required)
            reconciliation_count++;
        }

      for(int index = 0;
          index < item_count;
          index++)
        {
        }

      for(int index = 0;
          index < item_count;
          index++)
        {
         if(items[index].item_type ==
            FTS_RECOVERY_ITEM_UNKNOWN_BROKER_POSITION)
           {
            const bool reconciliation_required =
               m_config.fail_on_unknown_fts_position;

            if(!AppendFinding(
                  candidate_findings,
                  candidate_count,
                  FTS_RECOVERY_SAFETY_FINDING_UNKNOWN_FTS_POSITION,
                  reconciliation_required ?
                     FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL :
                     FTS_RECOVERY_SAFETY_SEVERITY_WARNING,
                  items[index].recovery_item_id,
                  items[index].broker_discovery_id,
                  items[index].position_ticket,
                  items[index].symbol,
                  reconciliation_required,
                  "Unknown FTS-owned broker position remains unresolved.",
                  error_message))
               return(false);

            unknown_fts_position_count++;
            m_statistics.unknown_fts_positions++;

            if(reconciliation_required)
               reconciliation_count++;
           }

         if(!items[index].resolved &&
            items[index].status !=
               FTS_RECOVERY_ITEM_STATUS_RECOVERED &&
            items[index].status !=
               FTS_RECOVERY_ITEM_STATUS_ARCHIVED)
           {
            const bool reconciliation_required =
               items[index].reconciliation_required ||
               items[index].capital_safety_veto;

            if(!AppendFinding(
                  candidate_findings,
                  candidate_count,
                  FTS_RECOVERY_SAFETY_FINDING_UNRESOLVED_ITEM,
                  reconciliation_required ?
                     FTS_RECOVERY_SAFETY_SEVERITY_RECONCILIATION :
                     FTS_RECOVERY_SAFETY_SEVERITY_WARNING,
                  items[index].recovery_item_id,
                  0,
                  items[index].position_ticket,
                  items[index].symbol,
                  reconciliation_required,
                  "Recovery item remains unresolved.",
                  error_message))
               return(false);

            unresolved_item_count++;
            m_statistics.unresolved_items++;

            if(reconciliation_required)
               reconciliation_count++;
           }
        }

      for(int index = 0;
          index < decision_count;
          index++)
        {
        }

      for(int index = 0;
          index < decision_count;
          index++)
        {
         if(ItemIdExists(
               items,
               item_count,
               decisions[index].recovery_item_id))
            continue;

         if(!AppendFinding(
               candidate_findings,
               candidate_count,
               FTS_RECOVERY_SAFETY_FINDING_MISSING_RECOVERY_ITEM,
               FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL,
               decisions[index].decision_id,
               decisions[index].recovery_item_id,
               decisions[index].position_ticket,
               "",
               true,
               "Recovery decision references a missing Recovery item.",
               error_message))
            return(false);

         missing_item_count++;
         reconciliation_count++;
         m_statistics.missing_recovery_items++;
        }

      for(int index = 0;
          index < plan_count;
          index++)
        {
         if(!DecisionIdExists(
               decisions,
               decision_count,
               plans[index].decision_id))
           {
            if(!AppendFinding(
                  candidate_findings,
                  candidate_count,
                  FTS_RECOVERY_SAFETY_FINDING_MISSING_DECISION,
                  FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL,
                  plans[index].plan_id,
                  plans[index].decision_id,
                  plans[index].position_ticket,
                  plans[index].symbol,
                  true,
                  "Recovery plan references a missing decision.",
                  error_message))
               return(false);

            missing_decision_count++;
            reconciliation_count++;
            m_statistics.missing_decisions++;
           }

         if((plans[index].action ==
               FTS_RECOVERY_RECONSTRUCTION_CREATE_INTERNAL_STATE ||
             plans[index].action ==
               FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE) &&
            !BrokerTicketExists(
               broker_positions,
               broker_count,
               plans[index].position_ticket))
           {
            if(!AppendFinding(
                  candidate_findings,
                  candidate_count,
                  FTS_RECOVERY_SAFETY_FINDING_MISSING_BROKER_RECORD,
                  FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL,
                  plans[index].plan_id,
                  plans[index].broker_discovery_id,
                  plans[index].position_ticket,
                  plans[index].symbol,
                  true,
                  "Recovery reconstruction plan lacks its broker position.",
                  error_message))
               return(false);

            missing_broker_record_count++;
            reconciliation_count++;
            m_statistics.missing_broker_records++;
           }

         if(plans[index].action ==
               FTS_RECOVERY_RECONSTRUCTION_UPDATE_INTERNAL_STATE &&
            !ExpectedIdExists(
               expected_positions,
               expected_count,
               plans[index].expected_id))
           {
            if(!AppendFinding(
                  candidate_findings,
                  candidate_count,
                  FTS_RECOVERY_SAFETY_FINDING_MISSING_EXPECTED_RECORD,
                  FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL,
                  plans[index].plan_id,
                  plans[index].expected_id,
                  plans[index].position_ticket,
                  plans[index].symbol,
                  true,
                  "Recovery update plan lacks its expected internal record.",
                  error_message))
               return(false);

            missing_expected_record_count++;
            reconciliation_count++;
            m_statistics.missing_expected_records++;
           }
        }

      for(int index = 0;
          index < execution_record_count;
          index++)
        {
         if(PlanIdExists(
               plans,
               plan_count,
               execution_records[index].plan_id))
            continue;

         if(!AppendFinding(
               candidate_findings,
               candidate_count,
               FTS_RECOVERY_SAFETY_FINDING_MISSING_PLAN,
               FTS_RECOVERY_SAFETY_SEVERITY_CRITICAL,
               execution_records[index].execution_record_id,
               execution_records[index].plan_id,
               execution_records[index].position_ticket,
               execution_records[index].symbol,
               true,
               "Recovery execution record references a missing plan.",
               error_message))
            return(false);

         missing_plan_count++;
         reconciliation_count++;
         m_statistics.missing_plans++;
        }

      string commit_error =
         "";

      if(!CommitFindings(
            candidate_findings,
            candidate_count,
            commit_error))
        {
         error_message =
            commit_error;

         return(false);
        }

      result.evaluation_id =
         evaluation_id;

      result.expected_position_count =
         expected_count;

      result.broker_position_count =
         broker_count;

      result.recovery_item_count =
         item_count;

      result.decision_count =
         decision_count;

      result.plan_count =
         plan_count;

      result.execution_record_count =
         execution_record_count;

      result.missing_broker_position_count =
         missing_broker_position_count;

      result.missing_expected_record_count =
         missing_expected_record_count;

      result.missing_broker_record_count =
         missing_broker_record_count;

      result.missing_item_count =
         missing_item_count;

      result.missing_decision_count =
         missing_decision_count;

      result.missing_plan_count =
         missing_plan_count;

      result.unknown_fts_position_count =
         unknown_fts_position_count;

      result.unresolved_item_count =
         unresolved_item_count;

      result.evaluation_time =
         evaluation_time;

      result.elapsed_microseconds =
         RecordLatency(
            start_microseconds);

      result.completed =
         true;

      result.missing_state_detected =
         candidate_count > 0;

      result.reconciliation_required =
         reconciliation_count > 0;

      result.capital_safety_veto =
         result.reconciliation_required;

      result.valid =
         true;

      if(result.reconciliation_required)
        {
         result.result =
            FTS_RECOVERY_MISSING_RESULT_RECONCILIATION_REQUIRED;
        }
      else
      if(candidate_count > 0)
        {
         result.result =
            FTS_RECOVERY_MISSING_RESULT_WARNING;
        }
      else
        {
         result.result =
            FTS_RECOVERY_MISSING_RESULT_CLEAR;
        }

      result.message =
         candidate_count == 0 ?
         "Recovery missing-state evaluation completed with no findings." :
         StringFormat(
            "Recovery missing-state evaluation created %d findings; reconciliation=%d.",
            candidate_count,
            reconciliation_count);

      result.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateRecoveryMissingEvaluationResult(
            result,
            validation_error))
        {
         result.valid =
            false;

         result.completed =
            false;

         result.capital_safety_veto =
            true;

         result.error_message =
            validation_error;

         m_statistics.failed_evaluations++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            evaluation_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      m_evaluation_available =
         true;

      m_missing_state_detected =
         result.missing_state_detected;

      m_reconciliation_required =
         result.reconciliation_required;

      m_capital_safety_veto =
         result.capital_safety_veto;

      m_latest_evaluation_time =
         evaluation_time;

      m_statistics.successful_evaluations++;

      if(candidate_count > 0 &&
         !result.reconciliation_required)
         m_statistics.warning_evaluations++;

      if(result.reconciliation_required)
        {
         m_statistics.reconciliation_evaluations++;
         m_statistics.latest_reconciliation_time =
            evaluation_time;
        }

      if(candidate_count > 0)
         m_statistics.latest_missing_time =
            evaluation_time;

      m_statistics.findings_created +=
         (ulong)candidate_count;

      m_statistics.reconciliation_findings +=
         (ulong)reconciliation_count;

      m_statistics.veto_findings +=
         (ulong)reconciliation_count;

      if((ulong)candidate_count >
         m_statistics.peak_finding_count)
         m_statistics.peak_finding_count =
            (ulong)candidate_count;

      m_statistics.latest_evaluation_time =
         evaluation_time;

      m_statistics.last_error =
         "";

      ArrayFree(broker_positions);
      ArrayFree(expected_positions);
      ArrayFree(items);
      ArrayFree(decisions);
      ArrayFree(plans);
      ArrayFree(execution_records);
      ArrayFree(candidate_findings);

      return(true);
     }

   bool CopyFindings(
      SFTSRecoverySafetyFinding &findings[],
      int                       &copied_count,
      string                    &error_message)
     {
      ArrayFree(
         findings);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized ||
         !m_evaluation_available)
        {
         error_message =
            "Recovery missing-state findings are unavailable.";

         return(false);
        }

      if(m_finding_count == 0)
         return(true);

      if(ArrayResize(
            findings,
            m_finding_count) !=
         m_finding_count)
        {
         error_message =
            "Unable to allocate Recovery missing-finding copy.";

         return(false);
        }

      for(int index = 0;
          index < m_finding_count;
          index++)
         findings[index] =
            m_findings[index];

      copied_count =
         m_finding_count;

      return(true);
     }

   bool GetStatistics(
      SFTSRecoveryMissingStatistics &statistics,
      string                        &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Missing Position Coordinator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(true);
     }

   int FindingCount()
     {
      return(m_finding_count);
     }

   bool MissingStateDetected()
     {
      return(
         m_evaluation_available &&
         m_missing_state_detected);
     }

   bool ReconciliationRequired()
     {
      return(
         m_evaluation_available &&
         m_reconciliation_required);
     }

   bool CapitalSafetyVeto()
     {
      if(!m_initialized ||
         !m_evaluation_available)
         return(true);

      return(m_capital_safety_veto);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool HasEvaluation()
     {
      return(m_evaluation_available);
     }

   void Clear()
     {
      ArrayFree(
         m_findings);

      m_finding_count =
         0;

      m_evaluation_available =
         false;

      m_missing_state_detected =
         false;

      m_reconciliation_required =
         false;

      m_capital_safety_veto =
         true;
     }

   void Shutdown()
     {
      Clear();

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_evaluation_id =
         1;

      m_next_finding_id =
         1;

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_initialized =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Final Recovery Safety Coordinator.                               |
//+------------------------------------------------------------------+
class CFTSRecoverySafetyCoordinator
  {
private:
   SFTSRecoveryConfig                     m_config;
   CFTSRecoveryDuplicateDetector           m_duplicate_detector;
   CFTSRecoveryMissingPositionCoordinator  m_missing_coordinator;

   SFTSRecoverySafetyEvaluationResult       m_latest_evaluation;
   SFTSRecoveryHealth                       m_health;
   SFTSRecoverySafetyStatistics             m_statistics;

   ulong                                    m_next_evaluation_id;

   datetime                                 m_initialization_time;
   datetime                                 m_latest_evaluation_time;

   bool                                     m_initialized;
   bool                                     m_evaluation_available;

   ulong RecordLatency(
      const ulong start_microseconds)
     {
      const ulong current =
         (ulong)GetMicrosecondCount();

      const ulong elapsed =
         current >= start_microseconds ?
         current-start_microseconds :
         0;

      m_statistics.cumulative_evaluation_microseconds +=
         elapsed;

      if(elapsed >
         m_statistics.maximum_evaluation_microseconds)
         m_statistics.maximum_evaluation_microseconds =
            elapsed;

      return(elapsed);
     }

   void BuildHealth(
      CFTSRecoveryRegistry             &registry,
      CFTSRecoveryPositionMapper       &mapper,
      CFTSRecoveryDecisionEngine       &decision_engine,
      CFTSRecoveryStateReconstructor   &reconstructor,
      CFTSRecoveryExecutionCoordinator &execution_coordinator,
      SFTSRecoveryDuplicateEvaluationResult &duplicate_result,
      SFTSRecoveryMissingEvaluationResult   &missing_result,
      SFTSRecoveryHealth                    &health)
     {
      health.Reset();

      health.broker_state_available =
         registry.IsInitialized();

      health.expected_state_available =
         registry.IsInitialized();

      health.broker_state_valid =
         registry.IsInitialized();

      health.expected_state_valid =
         registry.IsInitialized();

      health.matching_complete =
         mapper.IsMappingAvailable();

      // A clean account with no Recovery work is a completed state.
      // Zero plans and zero execution records mean that reconstruction
      // was not required; they must not be interpreted as unavailable.
      const bool reconstruction_not_required =
         reconstructor.PlanCount() == 0 &&
         !decision_engine.ReconciliationRequired() &&
         !reconstructor.ReconciliationRequired() &&
         !execution_coordinator.ReconciliationRequired();

      health.reconstruction_complete =
         reconstruction_not_required ||
         (reconstructor.HasPlans() &&
          execution_coordinator.HasExecutionRecords());

      health.unknown_fts_position_detected =
         missing_result.unknown_fts_position_count > 0;

      health.missing_fts_position_detected =
         missing_result.missing_broker_position_count > 0;

      health.duplicate_detected =
         duplicate_result.duplicate_detected;

      health.mismatch_detected =
         missing_result.unresolved_item_count > 0;

      health.foreign_exposure_detected =
         false;

      health.reconciliation_required =
         duplicate_result.reconciliation_required ||
         missing_result.reconciliation_required ||
         decision_engine.ReconciliationRequired() ||
         reconstructor.ReconciliationRequired() ||
         execution_coordinator.ReconciliationRequired();

      health.capital_safety_veto =
         duplicate_result.capital_safety_veto ||
         missing_result.capital_safety_veto ||
         decision_engine.CapitalSafetyVeto() ||
         reconstructor.CapitalSafetyVeto() ||
         execution_coordinator.CapitalSafetyVeto() ||
         health.reconciliation_required;

      const bool state_available =
         health.broker_state_available &&
         health.expected_state_available &&
         health.broker_state_valid &&
         health.expected_state_valid &&
         health.matching_complete &&
         health.reconstruction_complete;

      if(!state_available)
        {
         health.health =
            FTS_RECOVERY_HEALTH_FAILED;

         health.operational =
            false;

         health.capital_safety_veto =
            true;

         health.message =
            "Recovery component state is unavailable.";
        }
      else
      if(health.reconciliation_required)
        {
         health.health =
            FTS_RECOVERY_HEALTH_RECONCILIATION_REQUIRED;

         health.operational =
            false;

         health.message =
            "Recovery reconciliation is required.";
        }
      else
      if(duplicate_result.duplicate_count > 0 ||
         missing_result.missing_state_detected)
        {
         health.health =
            FTS_RECOVERY_HEALTH_WARNING;

         health.operational =
            !health.capital_safety_veto;

         health.message =
            "Recovery completed with non-blocking warnings.";
        }
      else
        {
         health.health =
            FTS_RECOVERY_HEALTH_HEALTHY;

         health.operational =
            true;

         health.message =
            "Recovery state is synchronized and healthy.";
        }

      health.valid =
         true;

      health.evaluation_time =
         FTSRecoverySafeCurrentTime();

      health.last_error =
         "";
     }

public:
   CFTSRecoverySafetyCoordinator()
     {
      m_config.SetDefaults();

      m_latest_evaluation.Reset();
      m_health.Reset();
      m_statistics.Reset();

      m_next_evaluation_id =
         1;

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_initialized =
         false;

      m_evaluation_available =
         false;
     }

   bool Initialize(
      SFTSRecoveryConfig &configuration,
      string             &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Recovery Safety Coordinator is already initialized.";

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
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery Safety Coordinator initialization time.";

         return(false);
        }

      if(!m_duplicate_detector.Initialize(
            configuration,
            error_message))
         return(false);

      if(!m_missing_coordinator.Initialize(
            configuration,
            error_message))
        {
         m_duplicate_detector.Shutdown();

         return(false);
        }

      m_config =
         configuration;

      m_latest_evaluation.Reset();
      m_health.Reset();
      m_statistics.Reset();

      m_statistics.initialization_time =
         current_time;

      m_next_evaluation_id =
         1;

      m_initialization_time =
         current_time;

      m_latest_evaluation_time =
         0;

      m_initialized =
         true;

      m_evaluation_available =
         false;

      return(true);
     }

   bool Evaluate(
      CFTSRecoveryRegistry             &registry,
      CFTSRecoveryPositionMapper       &mapper,
      CFTSRecoveryDecisionEngine       &decision_engine,
      CFTSRecoveryStateReconstructor   &reconstructor,
      CFTSRecoveryExecutionCoordinator &execution_coordinator,
      SFTSRecoverySafetyEvaluationResult &result,
      string                           &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Safety Coordinator is not initialized.";

         return(false);
        }

      if(m_next_evaluation_id == 0)
        {
         error_message =
            "Recovery safety-evaluation identifier overflow.";

         return(false);
        }

      const ulong evaluation_id =
         m_next_evaluation_id;

      m_next_evaluation_id++;

      const datetime evaluation_time =
         FTSRecoverySafeCurrentTime();

      const ulong start_microseconds =
         (ulong)GetMicrosecondCount();

      m_statistics.evaluation_attempts++;

      SFTSRecoveryDuplicateEvaluationResult duplicate_result;
      duplicate_result.Reset();

      if(!m_duplicate_detector.Evaluate(
            registry,
            mapper,
            decision_engine,
            reconstructor,
            execution_coordinator,
            duplicate_result,
            error_message))
        {
         m_statistics.failed_evaluations++;
         m_statistics.component_unavailable_failures++;
         m_statistics.latest_failure_time =
            evaluation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      SFTSRecoveryMissingEvaluationResult missing_result;
      missing_result.Reset();

      if(!m_missing_coordinator.Evaluate(
            registry,
            mapper,
            decision_engine,
            reconstructor,
            execution_coordinator,
            missing_result,
            error_message))
        {
         m_statistics.failed_evaluations++;
         m_statistics.component_unavailable_failures++;
         m_statistics.latest_failure_time =
            evaluation_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      SFTSRecoveryHealth health;

      BuildHealth(
         registry,
         mapper,
         decision_engine,
         reconstructor,
         execution_coordinator,
         duplicate_result,
         missing_result,
         health);

      string health_error =
         "";

      if(!FTSValidateRecoveryHealth(
            health,
            health_error))
        {
         m_statistics.failed_evaluations++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            evaluation_time;
         m_statistics.last_error =
            health_error;

         error_message =
            health_error;

         return(false);
        }

      const int duplicate_count =
         duplicate_result.duplicate_count;

      const int missing_count =
         m_missing_coordinator.FindingCount();

      const int total_count =
         duplicate_count+
         missing_count;

      const int reconciliation_count =
         duplicate_result.critical_duplicate_count+
         (missing_result.reconciliation_required ?
            missing_count :
            0);

      const int critical_count =
         duplicate_result.critical_duplicate_count+
         (missing_result.reconciliation_required ?
            missing_count :
            0);

      const int warning_count =
         total_count-
         critical_count;

      result.evaluation_id =
         evaluation_id;

      result.duplicate_result =
         duplicate_result;

      result.missing_result =
         missing_result;

      result.health =
         health;

      result.total_finding_count =
         total_count;

      result.duplicate_finding_count =
         duplicate_count;

      result.missing_finding_count =
         missing_count;

      result.warning_count =
         warning_count;

      result.reconciliation_count =
         reconciliation_count;

      result.critical_count =
         critical_count;

      result.evaluation_time =
         evaluation_time;

      result.elapsed_microseconds =
         RecordLatency(
            start_microseconds);

      result.completed =
         true;

      result.synchronized =
         health.matching_complete &&
         health.reconstruction_complete &&
         !health.reconciliation_required;

      result.reconciliation_required =
         health.reconciliation_required;

      result.capital_safety_veto =
         health.capital_safety_veto;

      result.operational =
         health.operational;

      result.valid =
         true;

      if(result.capital_safety_veto)
        {
         result.result =
            result.reconciliation_required ?
            FTS_RECOVERY_SAFETY_RESULT_RECONCILIATION_REQUIRED :
            FTS_RECOVERY_SAFETY_RESULT_VETOED;
        }
      else
      if(total_count > 0)
        {
         result.result =
            FTS_RECOVERY_SAFETY_RESULT_WARNING;
        }
      else
        {
         result.result =
            FTS_RECOVERY_SAFETY_RESULT_HEALTHY;
        }

      result.message =
         result.result ==
            FTS_RECOVERY_SAFETY_RESULT_HEALTHY ?
         "Recovery safety evaluation completed: healthy." :
         result.result ==
            FTS_RECOVERY_SAFETY_RESULT_WARNING ?
         "Recovery safety evaluation completed with warnings." :
         "Recovery safety evaluation requires reconciliation or veto.";

      result.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateRecoverySafetyEvaluationResult(
            result,
            validation_error))
        {
         result.valid =
            false;

         result.completed =
            false;

         result.operational =
            false;

         result.capital_safety_veto =
            true;

         result.error_message =
            validation_error;

         m_statistics.failed_evaluations++;
         m_statistics.validation_failures++;
         m_statistics.latest_failure_time =
            evaluation_time;
         m_statistics.last_error =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      m_latest_evaluation =
         result;

      m_health =
         health;

      m_evaluation_available =
         true;

      m_latest_evaluation_time =
         evaluation_time;

      m_statistics.successful_evaluations++;

      switch(result.result)
        {
         case FTS_RECOVERY_SAFETY_RESULT_HEALTHY:
            m_statistics.healthy_evaluations++;
            m_statistics.latest_healthy_time =
               evaluation_time;
            break;

         case FTS_RECOVERY_SAFETY_RESULT_WARNING:
            m_statistics.warning_evaluations++;
            m_statistics.latest_warning_time =
               evaluation_time;
            break;

         case FTS_RECOVERY_SAFETY_RESULT_RECONCILIATION_REQUIRED:
            m_statistics.reconciliation_evaluations++;
            m_statistics.latest_reconciliation_time =
               evaluation_time;
            break;

         case FTS_RECOVERY_SAFETY_RESULT_VETOED:
            m_statistics.veto_evaluations++;
            m_statistics.latest_veto_time =
               evaluation_time;
            break;

         default:
            break;
        }

      if(result.capital_safety_veto)
        {
         m_statistics.veto_evaluations++;
         m_statistics.latest_veto_time =
            evaluation_time;
        }

      m_statistics.duplicate_findings +=
         (ulong)duplicate_count;

      m_statistics.missing_findings +=
         (ulong)missing_count;

      m_statistics.warning_findings +=
         (ulong)warning_count;

      m_statistics.reconciliation_findings +=
         (ulong)reconciliation_count;

      m_statistics.critical_findings +=
         (ulong)critical_count;

      if(decision_engine.CapitalSafetyVeto() ||
         reconstructor.CapitalSafetyVeto() ||
         execution_coordinator.CapitalSafetyVeto())
         m_statistics.component_vetoes++;

      m_statistics.latest_evaluation_time =
         evaluation_time;

      m_statistics.last_error =
         "";

      return(true);
     }

   bool GetHealth(
      SFTSRecoveryHealth &health,
      string             &error_message)
     {
      health.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_evaluation_available)
        {
         error_message =
            "Recovery safety health is unavailable.";

         return(false);
        }

      health =
         m_health;

      return(true);
     }

   bool GetSnapshot(
      SFTSRecoverySafetySnapshot &snapshot,
      string                     &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Safety Coordinator is not initialized.";

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery safety snapshot time.";

         return(false);
        }

      snapshot.latest_evaluation =
         m_latest_evaluation;

      snapshot.health =
         m_health;

      snapshot.duplicate_finding_count =
         m_duplicate_detector.FindingCount();

      snapshot.missing_finding_count =
         m_missing_coordinator.FindingCount();

      snapshot.total_finding_count =
         snapshot.duplicate_finding_count+
         snapshot.missing_finding_count;

      snapshot.initialization_time =
         m_initialization_time;

      snapshot.latest_evaluation_time =
         m_latest_evaluation_time;

      snapshot.snapshot_time =
         current_time;

      snapshot.initialized =
         m_initialized;

      snapshot.evaluation_available =
         m_evaluation_available;

      snapshot.duplicate_detected =
         m_duplicate_detector.DuplicateDetected();

      snapshot.missing_state_detected =
         m_missing_coordinator.MissingStateDetected();

      snapshot.reconciliation_required =
         ReconciliationRequired();

      snapshot.capital_safety_veto =
         CapitalSafetyVeto();

      snapshot.operational =
         IsOperational();

      snapshot.valid =
         true;

      snapshot.last_error =
         m_statistics.last_error;

      return(true);
     }

   bool CopyDuplicateFindings(
      SFTSRecoverySafetyFinding &findings[],
      int                       &copied_count,
      string                    &error_message)
     {
      return(
         m_duplicate_detector.CopyFindings(
            findings,
            copied_count,
            error_message));
     }

   bool CopyMissingFindings(
      SFTSRecoverySafetyFinding &findings[],
      int                       &copied_count,
      string                    &error_message)
     {
      return(
         m_missing_coordinator.CopyFindings(
            findings,
            copied_count,
            error_message));
     }

   bool GetStatistics(
      SFTSRecoverySafetyStatistics &statistics,
      string                       &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Safety Coordinator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(true);
     }

   bool CapitalSafetyVeto()
     {
      if(!m_initialized ||
         !m_evaluation_available)
         return(true);

      return(m_health.capital_safety_veto);
     }

   bool ReconciliationRequired()
     {
      return(
         m_evaluation_available &&
         m_health.reconciliation_required);
     }

   bool IsOperational()
     {
      return(
         m_initialized &&
         m_evaluation_available &&
         m_health.valid &&
         m_health.operational &&
         !m_health.capital_safety_veto &&
         !m_health.reconciliation_required);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool HasEvaluation()
     {
      return(m_evaluation_available);
     }

   void Clear()
     {
      m_duplicate_detector.Clear();
      m_missing_coordinator.Clear();

      m_latest_evaluation.Reset();
      m_health.Reset();

      m_evaluation_available =
         false;

      m_latest_evaluation_time =
         0;
     }

   void Shutdown()
     {
      m_duplicate_detector.Shutdown();
      m_missing_coordinator.Shutdown();

      m_config.SetDefaults();

      m_latest_evaluation.Reset();
      m_health.Reset();
      m_statistics.Reset();

      m_next_evaluation_id =
         1;

      m_initialization_time =
         0;

      m_latest_evaluation_time =
         0;

      m_initialized =
         false;

      m_evaluation_available =
         false;
     }
  };
  
//+------------------------------------------------------------------+
//| Phase 22 Part 6 - Top-Level Recovery Engine                      |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Top-level Recovery run stage.                                    |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_RUN_STAGE
  {
   FTS_RECOVERY_RUN_STAGE_NONE = 0,
   FTS_RECOVERY_RUN_STAGE_VALIDATION,
   FTS_RECOVERY_RUN_STAGE_EXPECTED_STATE_LOAD,
   FTS_RECOVERY_RUN_STAGE_BROKER_DISCOVERY,
   FTS_RECOVERY_RUN_STAGE_MAPPING,
   FTS_RECOVERY_RUN_STAGE_DECISION,
   FTS_RECOVERY_RUN_STAGE_RECONSTRUCTION_PLANNING,
   FTS_RECOVERY_RUN_STAGE_EXECUTION,
   FTS_RECOVERY_RUN_STAGE_SAFETY,
   FTS_RECOVERY_RUN_STAGE_COMPLETED,
   FTS_RECOVERY_RUN_STAGE_FAILED
  };

//+------------------------------------------------------------------+
//| Top-level Recovery run result.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_RECOVERY_RUN_RESULT
  {
   FTS_RECOVERY_RUN_RESULT_NONE = 0,
   FTS_RECOVERY_RUN_RESULT_COMPLETED,
   FTS_RECOVERY_RUN_RESULT_COMPLETED_WITH_WARNING,
   FTS_RECOVERY_RUN_RESULT_RECONCILIATION_REQUIRED,
   FTS_RECOVERY_RUN_RESULT_VETOED,
   FTS_RECOVERY_RUN_RESULT_THROTTLED,
   FTS_RECOVERY_RUN_RESULT_NOT_RUNNING,
   FTS_RECOVERY_RUN_RESULT_INVALID_INPUT,
   FTS_RECOVERY_RUN_RESULT_DISCOVERY_FAILED,
   FTS_RECOVERY_RUN_RESULT_MAPPING_FAILED,
   FTS_RECOVERY_RUN_RESULT_DECISION_FAILED,
   FTS_RECOVERY_RUN_RESULT_RECONSTRUCTION_FAILED,
   FTS_RECOVERY_RUN_RESULT_EXECUTION_FAILED,
   FTS_RECOVERY_RUN_RESULT_SAFETY_FAILED,
   FTS_RECOVERY_RUN_RESULT_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Complete top-level Recovery run result.                          |
//+------------------------------------------------------------------+
struct SFTSRecoveryRunResult
  {
   ulong recovery_run_id;

   ENUM_FTS_RECOVERY_TRIGGER trigger;
   ENUM_FTS_RECOVERY_RUN_STAGE stage;
   ENUM_FTS_RECOVERY_RUN_RESULT result;

   SFTSRecoveryDiscoveryResult discovery_result;
   SFTSRecoveryMappingResult mapping_result;
   SFTSRecoveryDecisionEvaluationResult decision_result;
   SFTSRecoveryReconstructionBuildResult reconstruction_result;
   SFTSRecoveryExecutionBatchResult execution_result;
   SFTSRecoverySafetyEvaluationResult safety_result;

   int attempt_number;

   int broker_position_count;
   int expected_position_count;
   int recovery_item_count;
   int decision_count;
   int reconstruction_plan_count;
   int execution_record_count;
   int safety_finding_count;

   datetime start_time;
   datetime completion_time;

   ulong elapsed_microseconds;

   bool broker_backed;
   bool injected;
   bool throttled;

   bool discovery_completed;
   bool mapping_completed;
   bool decisions_completed;
   bool reconstruction_planning_completed;
   bool execution_completed;
   bool safety_completed;

   bool completed;
   bool synchronized;
   bool reconciliation_required;
   bool capital_safety_veto;
   bool operational;
   bool successful;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      recovery_run_id =
         0;

      trigger =
         FTS_RECOVERY_TRIGGER_NONE;

      stage =
         FTS_RECOVERY_RUN_STAGE_NONE;

      result =
         FTS_RECOVERY_RUN_RESULT_NONE;

      discovery_result.Reset();
      mapping_result.Reset();
      decision_result.Reset();
      reconstruction_result.Reset();
      execution_result.Reset();
      safety_result.Reset();

      attempt_number =
         0;

      broker_position_count =
         0;

      expected_position_count =
         0;

      recovery_item_count =
         0;

      decision_count =
         0;

      reconstruction_plan_count =
         0;

      execution_record_count =
         0;

      safety_finding_count =
         0;

      start_time =
         0;

      completion_time =
         0;

      elapsed_microseconds =
         0;

      broker_backed =
         false;

      injected =
         false;

      throttled =
         false;

      discovery_completed =
         false;

      mapping_completed =
         false;

      decisions_completed =
         false;

      reconstruction_planning_completed =
         false;

      execution_completed =
         false;

      safety_completed =
         false;

      completed =
         false;

      synchronized =
         false;

      reconciliation_required =
         false;

      capital_safety_veto =
         true;

      operational =
         false;

      successful =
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
//| Top-level Recovery Engine statistics.                            |
//+------------------------------------------------------------------+
struct SFTSRecoveryEngineStatistics
  {
   ulong configuration_attempts;
   ulong successful_configurations;
   ulong failed_configurations;

   ulong initialization_attempts;
   ulong successful_initializations;
   ulong failed_initializations;

   ulong start_attempts;
   ulong successful_starts;
   ulong failed_starts;

   ulong stop_attempts;
   ulong successful_stops;
   ulong failed_stops;

   ulong restart_attempts;
   ulong successful_restarts;
   ulong failed_restarts;

   ulong recovery_run_attempts;
   ulong successful_recovery_runs;
   ulong warning_recovery_runs;
   ulong reconciliation_recovery_runs;
   ulong vetoed_recovery_runs;
   ulong failed_recovery_runs;
   ulong throttled_recovery_runs;

   ulong broker_recovery_runs;
   ulong injected_recovery_runs;
   ulong current_state_analysis_runs;

   ulong expected_state_load_attempts;
   ulong successful_expected_state_loads;
   ulong failed_expected_state_loads;

   ulong clear_operations;
   ulong reset_operations;
   ulong shutdown_operations;

   ulong capital_safety_vetoes;
   ulong reconciliation_requests;
   ulong internal_failures;

   ulong cumulative_recovery_microseconds;
   ulong maximum_recovery_microseconds;

   datetime configuration_time;
   datetime initialization_time;
   datetime latest_start_time;
   datetime latest_stop_time;
   datetime latest_recovery_time;
   datetime latest_success_time;
   datetime latest_warning_time;
   datetime latest_reconciliation_time;
   datetime latest_veto_time;
   datetime latest_failure_time;
   datetime latest_shutdown_time;

   string last_error;

   void Reset()
     {
      configuration_attempts =
         0;

      successful_configurations =
         0;

      failed_configurations =
         0;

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

      failed_starts =
         0;

      stop_attempts =
         0;

      successful_stops =
         0;

      failed_stops =
         0;

      restart_attempts =
         0;

      successful_restarts =
         0;

      failed_restarts =
         0;

      recovery_run_attempts =
         0;

      successful_recovery_runs =
         0;

      warning_recovery_runs =
         0;

      reconciliation_recovery_runs =
         0;

      vetoed_recovery_runs =
         0;

      failed_recovery_runs =
         0;

      throttled_recovery_runs =
         0;

      broker_recovery_runs =
         0;

      injected_recovery_runs =
         0;

      current_state_analysis_runs =
         0;

      expected_state_load_attempts =
         0;

      successful_expected_state_loads =
         0;

      failed_expected_state_loads =
         0;

      clear_operations =
         0;

      reset_operations =
         0;

      shutdown_operations =
         0;

      capital_safety_vetoes =
         0;

      reconciliation_requests =
         0;

      internal_failures =
         0;

      cumulative_recovery_microseconds =
         0;

      maximum_recovery_microseconds =
         0;

      configuration_time =
         0;

      initialization_time =
         0;

      latest_start_time =
         0;

      latest_stop_time =
         0;

      latest_recovery_time =
         0;

      latest_success_time =
         0;

      latest_warning_time =
         0;

      latest_reconciliation_time =
         0;

      latest_veto_time =
         0;

      latest_failure_time =
         0;

      latest_shutdown_time =
         0;

      last_error =
         "";
     }

   double RecoverySuccessRatePercent()
     {
      if(recovery_run_attempts == 0)
         return(0.0);

      return(
         (double)successful_recovery_runs/
         (double)recovery_run_attempts*
         100.0);
     }

   double AverageRecoveryMicroseconds()
     {
      if(recovery_run_attempts == 0)
         return(0.0);

      return(
         (double)cumulative_recovery_microseconds/
         (double)recovery_run_attempts);
     }
  };

//+------------------------------------------------------------------+
//| Convert Recovery run stage to text.                              |
//+------------------------------------------------------------------+
string FTSRecoveryRunStageToString(
   const ENUM_FTS_RECOVERY_RUN_STAGE stage)
  {
   switch(stage)
     {
      case FTS_RECOVERY_RUN_STAGE_NONE:
         return("NONE");

      case FTS_RECOVERY_RUN_STAGE_VALIDATION:
         return("VALIDATION");

      case FTS_RECOVERY_RUN_STAGE_EXPECTED_STATE_LOAD:
         return("EXPECTED_STATE_LOAD");

      case FTS_RECOVERY_RUN_STAGE_BROKER_DISCOVERY:
         return("BROKER_DISCOVERY");

      case FTS_RECOVERY_RUN_STAGE_MAPPING:
         return("MAPPING");

      case FTS_RECOVERY_RUN_STAGE_DECISION:
         return("DECISION");

      case FTS_RECOVERY_RUN_STAGE_RECONSTRUCTION_PLANNING:
         return("RECONSTRUCTION_PLANNING");

      case FTS_RECOVERY_RUN_STAGE_EXECUTION:
         return("EXECUTION");

      case FTS_RECOVERY_RUN_STAGE_SAFETY:
         return("SAFETY");

      case FTS_RECOVERY_RUN_STAGE_COMPLETED:
         return("COMPLETED");

      case FTS_RECOVERY_RUN_STAGE_FAILED:
         return("FAILED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Recovery run result to text.                             |
//+------------------------------------------------------------------+
string FTSRecoveryRunResultToString(
   const ENUM_FTS_RECOVERY_RUN_RESULT result)
  {
   switch(result)
     {
      case FTS_RECOVERY_RUN_RESULT_NONE:
         return("NONE");

      case FTS_RECOVERY_RUN_RESULT_COMPLETED:
         return("COMPLETED");

      case FTS_RECOVERY_RUN_RESULT_COMPLETED_WITH_WARNING:
         return("COMPLETED_WITH_WARNING");

      case FTS_RECOVERY_RUN_RESULT_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_RECOVERY_RUN_RESULT_VETOED:
         return("VETOED");

      case FTS_RECOVERY_RUN_RESULT_THROTTLED:
         return("THROTTLED");

      case FTS_RECOVERY_RUN_RESULT_NOT_RUNNING:
         return("NOT_RUNNING");

      case FTS_RECOVERY_RUN_RESULT_INVALID_INPUT:
         return("INVALID_INPUT");

      case FTS_RECOVERY_RUN_RESULT_DISCOVERY_FAILED:
         return("DISCOVERY_FAILED");

      case FTS_RECOVERY_RUN_RESULT_MAPPING_FAILED:
         return("MAPPING_FAILED");

      case FTS_RECOVERY_RUN_RESULT_DECISION_FAILED:
         return("DECISION_FAILED");

      case FTS_RECOVERY_RUN_RESULT_RECONSTRUCTION_FAILED:
         return("RECONSTRUCTION_FAILED");

      case FTS_RECOVERY_RUN_RESULT_EXECUTION_FAILED:
         return("EXECUTION_FAILED");

      case FTS_RECOVERY_RUN_RESULT_SAFETY_FAILED:
         return("SAFETY_FAILED");

      case FTS_RECOVERY_RUN_RESULT_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate top-level Recovery run result.                          |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryRunResult(
   SFTSRecoveryRunResult &run_result,
   string                &error_message)
  {
   error_message =
      "";

   if(!run_result.valid)
     {
      error_message =
         "Recovery run result is not marked valid.";

      return(false);
     }

   if(run_result.recovery_run_id == 0 ||
      run_result.start_time <= 0)
     {
      error_message =
         "Recovery run identity is invalid.";

      return(false);
     }

   if(run_result.trigger <=
         FTS_RECOVERY_TRIGGER_NONE ||
      run_result.trigger >
         FTS_RECOVERY_TRIGGER_STATE_MISMATCH)
     {
      error_message =
         "Recovery run trigger is invalid.";

      return(false);
     }

   if(run_result.stage <=
         FTS_RECOVERY_RUN_STAGE_NONE ||
      run_result.stage >
         FTS_RECOVERY_RUN_STAGE_FAILED)
     {
      error_message =
         "Recovery run stage is invalid.";

      return(false);
     }

   if(run_result.result <=
         FTS_RECOVERY_RUN_RESULT_NONE ||
      run_result.result >
         FTS_RECOVERY_RUN_RESULT_INTERNAL_ERROR)
     {
      error_message =
         "Recovery run result classification is invalid.";

      return(false);
     }

   if(run_result.attempt_number < 1)
     {
      error_message =
         "Recovery run attempt number must be positive.";

      return(false);
     }

   if(run_result.broker_position_count < 0 ||
      run_result.expected_position_count < 0 ||
      run_result.recovery_item_count < 0 ||
      run_result.decision_count < 0 ||
      run_result.reconstruction_plan_count < 0 ||
      run_result.execution_record_count < 0 ||
      run_result.safety_finding_count < 0)
     {
      error_message =
         "Recovery run counts cannot be negative.";

      return(false);
     }

   if(run_result.broker_backed &&
      run_result.injected)
     {
      error_message =
         "Recovery run cannot be broker-backed and injected simultaneously.";

      return(false);
     }

   if(run_result.completed &&
      run_result.completion_time <= 0)
     {
      error_message =
         "Completed Recovery run lacks completion time.";

      return(false);
     }

   if(run_result.successful &&
      !run_result.completed)
     {
      error_message =
         "Successful Recovery run is not completed.";

      return(false);
     }

   if(run_result.operational)
     {
      if(!run_result.completed ||
         !run_result.synchronized ||
         run_result.reconciliation_required ||
         run_result.capital_safety_veto)
        {
         error_message =
            "Operational Recovery run contains an unsafe condition.";

         return(false);
        }
     }

   if(run_result.reconciliation_required &&
      !run_result.capital_safety_veto)
     {
      error_message =
         "Recovery run reconciliation lacks capital-safety veto.";

      return(false);
     }

   if(run_result.throttled &&
      run_result.result !=
         FTS_RECOVERY_RUN_RESULT_THROTTLED)
     {
      error_message =
         "Throttled Recovery run has inconsistent result.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate top-level Recovery statistics.                          |
//+------------------------------------------------------------------+
bool FTSValidateRecoveryEngineStatistics(
   SFTSRecoveryEngineStatistics &statistics,
   string                       &error_message)
  {
   error_message =
      "";

   if(statistics.successful_configurations+
      statistics.failed_configurations >
      statistics.configuration_attempts)
     {
      error_message =
         "Recovery configuration outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_initializations+
      statistics.failed_initializations >
      statistics.initialization_attempts)
     {
      error_message =
         "Recovery initialization outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_starts+
      statistics.failed_starts >
      statistics.start_attempts)
     {
      error_message =
         "Recovery start outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_stops+
      statistics.failed_stops >
      statistics.stop_attempts)
     {
      error_message =
         "Recovery stop outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_restarts+
      statistics.failed_restarts >
      statistics.restart_attempts)
     {
      error_message =
         "Recovery restart outcomes exceed attempts.";

      return(false);
     }

   if(statistics.successful_recovery_runs+
      statistics.failed_recovery_runs+
      statistics.throttled_recovery_runs >
      statistics.recovery_run_attempts)
     {
      error_message =
         "Recovery run outcomes exceed attempts.";

      return(false);
     }

   if(statistics.warning_recovery_runs >
         statistics.successful_recovery_runs ||
      statistics.reconciliation_recovery_runs >
         statistics.successful_recovery_runs ||
      statistics.vetoed_recovery_runs >
         statistics.successful_recovery_runs)
     {
      error_message =
         "Recovery run classifications exceed successful runs.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Top-level institutional Recovery Engine.                         |
//+------------------------------------------------------------------+
class CFTSRecoveryEngine
  {
private:
   SFTSRecoveryConfig                   m_config;

   CFTSRecoveryRegistry                 m_registry;
   CFTSRecoveryBrokerDiscovery          m_discovery;
   CFTSRecoveryPositionMapper           m_mapper;
   CFTSRecoveryDecisionEngine           m_decision_engine;
   CFTSRecoveryStateReconstructor       m_reconstructor;
   CFTSRecoveryExecutionCoordinator     m_execution_coordinator;
   CFTSRecoverySafetyCoordinator        m_safety_coordinator;

   SFTSRecoveryRunResult                m_latest_run_result;

   SFTSRecoveryDiscoveryResult          m_latest_discovery_result;
   SFTSRecoveryMappingResult            m_latest_mapping_result;
   SFTSRecoveryDecisionEvaluationResult m_latest_decision_result;
   SFTSRecoveryReconstructionBuildResult m_latest_reconstruction_result;
   SFTSRecoveryExecutionBatchResult     m_latest_execution_result;
   SFTSRecoverySafetyEvaluationResult   m_latest_safety_result;

   SFTSRecoveryHealth                   m_health;
   SFTSRecoveryEngineStatistics         m_statistics;

   ENUM_FTS_RECOVERY_ENGINE_STATE       m_state;

   ulong                                m_next_recovery_run_id;

   datetime                             m_configuration_time;
   datetime                             m_initialization_time;
   datetime                             m_latest_start_time;
   datetime                             m_latest_stop_time;
   datetime                             m_latest_recovery_time;

   ulong                                m_latest_recovery_tick_milliseconds;

   bool                                 m_configured;
   bool                                 m_initialized;
   bool                                 m_running;
   bool                                 m_recovery_in_progress;
   bool                                 m_recovery_available;
   bool                                 m_capital_safety_veto;
   bool                                 m_reconciliation_required;
   SFTSDurablePartialCommitRecord       m_pending_partial_commits[];

   //+------------------------------------------------------------------+
   //| Resolve elapsed microseconds.                                    |
   //+------------------------------------------------------------------+
   ulong ResolveElapsedMicroseconds(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         (ulong)GetMicrosecondCount();

      if(current_microseconds <
         start_microseconds)
         return(0);

      return(
         current_microseconds-
         start_microseconds);
     }

   //+------------------------------------------------------------------+
   //| Resolve current millisecond counter.                            |
   //+------------------------------------------------------------------+
   ulong CurrentMilliseconds()
     {
      return(
         (ulong)GetTickCount());
     }

   //+------------------------------------------------------------------+
   //| Return whether recovery is throttled.                           |
   //+------------------------------------------------------------------+
   bool IsThrottled()
     {
      if(m_latest_recovery_tick_milliseconds == 0)
         return(false);

      const ulong current_milliseconds =
         CurrentMilliseconds();

      if(current_milliseconds <
         m_latest_recovery_tick_milliseconds)
         return(false);

      return(
         current_milliseconds-
         m_latest_recovery_tick_milliseconds <
         (ulong)m_config.scan_interval_milliseconds);
     }

   //+------------------------------------------------------------------+
   //| Reset latest stage results.                                     |
   //+------------------------------------------------------------------+
   void ResetLatestResults()
     {
      m_latest_run_result.Reset();

      m_latest_discovery_result.Reset();
      m_latest_mapping_result.Reset();
      m_latest_decision_result.Reset();
      m_latest_reconstruction_result.Reset();
      m_latest_execution_result.Reset();
      m_latest_safety_result.Reset();

      m_health.Reset();
     }

   //+------------------------------------------------------------------+
   //| Set fail-closed engine state.                                   |
   //+------------------------------------------------------------------+
   void SetFailureState(
      const string error_message)
     {
      m_state =
         FTS_RECOVERY_ENGINE_FAILED;

      m_capital_safety_veto =
         true;

      m_reconciliation_required =
         true;

      m_recovery_available =
         false;

      m_statistics.latest_failure_time =
         FTSRecoverySafeCurrentTime();

      m_statistics.last_error =
         error_message;
     }

   //+------------------------------------------------------------------+
   //| Shutdown initialized child components.                          |
   //+------------------------------------------------------------------+
   void ShutdownComponents()
     {
      m_safety_coordinator.Shutdown();
      m_execution_coordinator.Shutdown();
      m_reconstructor.Shutdown();
      m_decision_engine.Shutdown();
      m_mapper.Shutdown();
      m_discovery.Shutdown();
      m_registry.Shutdown();
     }

   //+------------------------------------------------------------------+
   //| Initialize every child component with rollback.                 |
   //+------------------------------------------------------------------+
   bool InitializeComponents(
      string &error_message)
     {
      error_message =
         "";

      if(!m_registry.Initialize(
            m_config,
            error_message))
         return(false);

      if(!m_discovery.Initialize(
            m_config,
            error_message))
        {
         m_registry.Shutdown();

         return(false);
        }

      if(!m_mapper.Initialize(
            m_config,
            error_message))
        {
         m_discovery.Shutdown();
         m_registry.Shutdown();

         return(false);
        }

      if(!m_decision_engine.Initialize(
            m_config,
            error_message))
        {
         m_mapper.Shutdown();
         m_discovery.Shutdown();
         m_registry.Shutdown();

         return(false);
        }

      if(!m_reconstructor.Initialize(
            m_config,
            error_message))
        {
         m_decision_engine.Shutdown();
         m_mapper.Shutdown();
         m_discovery.Shutdown();
         m_registry.Shutdown();

         return(false);
        }

      if(!m_execution_coordinator.Initialize(
            m_config,
            error_message))
        {
         m_reconstructor.Shutdown();
         m_decision_engine.Shutdown();
         m_mapper.Shutdown();
         m_discovery.Shutdown();
         m_registry.Shutdown();

         return(false);
        }

      if(!m_safety_coordinator.Initialize(
            m_config,
            error_message))
        {
         m_execution_coordinator.Shutdown();
         m_reconstructor.Shutdown();
         m_decision_engine.Shutdown();
         m_mapper.Shutdown();
         m_discovery.Shutdown();
         m_registry.Shutdown();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear per-run child state while preserving Registry records.    |
   //+------------------------------------------------------------------+
   void ClearAnalysisComponents()
     {
      m_mapper.Clear();
      m_decision_engine.Clear();
      m_reconstructor.Clear();
      m_execution_coordinator.Clear();
      m_safety_coordinator.Clear();

      m_latest_mapping_result.Reset();
      m_latest_decision_result.Reset();
      m_latest_reconstruction_result.Reset();
      m_latest_execution_result.Reset();
      m_latest_safety_result.Reset();

      m_health.Reset();

      m_recovery_available =
         false;

      m_capital_safety_veto =
         true;

      m_reconciliation_required =
         false;
     }

   //+------------------------------------------------------------------+
   //| Build a failed run result.                                      |
   //+------------------------------------------------------------------+
   bool FailRun(
      SFTSRecoveryRunResult       &run_result,
      const ENUM_FTS_RECOVERY_RUN_STAGE failed_stage,
      const ENUM_FTS_RECOVERY_RUN_RESULT failure_result,
      const string                 failure_message,
      const ulong                  start_microseconds,
      string                      &error_message)
     {
      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      run_result.stage =
         FTS_RECOVERY_RUN_STAGE_FAILED;

      run_result.result =
         failure_result;

      run_result.completion_time =
         current_time;

      run_result.elapsed_microseconds =
         ResolveElapsedMicroseconds(
            start_microseconds);

      run_result.completed =
         false;

      run_result.synchronized =
         false;

      run_result.reconciliation_required =
         true;

      run_result.capital_safety_veto =
         true;

      run_result.operational =
         false;

      run_result.successful =
         false;

      run_result.valid =
         true;

      run_result.message =
         StringFormat(
            "Recovery failed during %s.",
            FTSRecoveryRunStageToString(
               failed_stage));

      run_result.error_message =
         failure_message;

      m_latest_run_result =
         run_result;

      m_statistics.failed_recovery_runs++;
      m_statistics.capital_safety_vetoes++;
      m_statistics.reconciliation_requests++;
      m_statistics.latest_failure_time =
         current_time;
      m_statistics.latest_veto_time =
         current_time;
      m_statistics.last_error =
         failure_message;

      SetFailureState(
         failure_message);

      m_recovery_in_progress =
         false;

      error_message =
         failure_message;

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Populate aggregate run counts.                                  |
   //+------------------------------------------------------------------+
   void PopulateRunCounts(
      SFTSRecoveryRunResult &run_result)
     {
      run_result.broker_position_count =
         m_registry.BrokerCount();

      run_result.expected_position_count =
         m_registry.ExpectedCount();

      run_result.recovery_item_count =
         m_mapper.ItemCount();

      run_result.decision_count =
         m_decision_engine.DecisionCount();

      run_result.reconstruction_plan_count =
         m_reconstructor.PlanCount();

      run_result.execution_record_count =
         m_execution_coordinator.ExecutionRecordCount();

      if(m_safety_coordinator.HasEvaluation())
        {
         SFTSRecoverySafetySnapshot safety_snapshot;
         safety_snapshot.Reset();

         string snapshot_error =
            "";

         if(m_safety_coordinator.GetSnapshot(
               safety_snapshot,
               snapshot_error))
           {
            run_result.safety_finding_count =
               safety_snapshot.total_finding_count;
           }
        }
     }

   //+------------------------------------------------------------------+
   //| Execute mapping through final safety evaluation.                |
   //+------------------------------------------------------------------+
   bool AnalyzePipeline(
      const int                   attempt_number,
      SFTSRecoveryRunResult      &run_result,
      const ulong                 start_microseconds,
      string                     &error_message)
     {
      error_message =
         "";

      ClearAnalysisComponents();

      m_state =
         FTS_RECOVERY_ENGINE_ANALYZING;

      run_result.stage =
         FTS_RECOVERY_RUN_STAGE_MAPPING;

      string stage_error =
         "";

      if(!m_mapper.BuildMappings(
            m_registry,
            m_latest_mapping_result,
            stage_error))
        {
         run_result.mapping_result =
            m_latest_mapping_result;

         return(
            FailRun(
               run_result,
               FTS_RECOVERY_RUN_STAGE_MAPPING,
               FTS_RECOVERY_RUN_RESULT_MAPPING_FAILED,
               stage_error,
               start_microseconds,
               error_message));
        }

      run_result.mapping_result =
         m_latest_mapping_result;

      run_result.mapping_completed =
         true;

      run_result.stage =
         FTS_RECOVERY_RUN_STAGE_DECISION;

      if(!m_decision_engine.Evaluate(
            m_mapper,
            attempt_number,
            m_latest_decision_result,
            stage_error))
        {
         run_result.decision_result =
            m_latest_decision_result;

         return(
            FailRun(
               run_result,
               FTS_RECOVERY_RUN_STAGE_DECISION,
               FTS_RECOVERY_RUN_RESULT_DECISION_FAILED,
               stage_error,
               start_microseconds,
               error_message));
        }

      run_result.decision_result =
         m_latest_decision_result;

      run_result.decisions_completed =
         true;

      m_state =
         FTS_RECOVERY_ENGINE_RECONSTRUCTING;

      run_result.stage =
         FTS_RECOVERY_RUN_STAGE_RECONSTRUCTION_PLANNING;

      if(!m_reconstructor.BuildPlans(
            m_decision_engine,
            m_mapper,
            m_registry,
            m_latest_reconstruction_result,
            stage_error))
        {
         run_result.reconstruction_result =
            m_latest_reconstruction_result;

         return(
            FailRun(
               run_result,
               FTS_RECOVERY_RUN_STAGE_RECONSTRUCTION_PLANNING,
               FTS_RECOVERY_RUN_RESULT_RECONSTRUCTION_FAILED,
               stage_error,
               start_microseconds,
               error_message));
        }

      run_result.reconstruction_result =
         m_latest_reconstruction_result;

      run_result.reconstruction_planning_completed =
         true;

      m_state =
         FTS_RECOVERY_ENGINE_RECONCILING;

      run_result.stage =
         FTS_RECOVERY_RUN_STAGE_EXECUTION;

      if(!m_execution_coordinator.ExecutePlansDeterministic(
            m_reconstructor,
            m_latest_execution_result,
            stage_error))
        {
         run_result.execution_result =
            m_latest_execution_result;

         return(
            FailRun(
               run_result,
               FTS_RECOVERY_RUN_STAGE_EXECUTION,
               FTS_RECOVERY_RUN_RESULT_EXECUTION_FAILED,
               stage_error,
               start_microseconds,
               error_message));
        }

      run_result.execution_result =
         m_latest_execution_result;

      run_result.execution_completed =
         true;

      run_result.stage =
         FTS_RECOVERY_RUN_STAGE_SAFETY;

      if(!m_safety_coordinator.Evaluate(
            m_registry,
            m_mapper,
            m_decision_engine,
            m_reconstructor,
            m_execution_coordinator,
            m_latest_safety_result,
            stage_error))
        {
         run_result.safety_result =
            m_latest_safety_result;

         return(
            FailRun(
               run_result,
               FTS_RECOVERY_RUN_STAGE_SAFETY,
               FTS_RECOVERY_RUN_RESULT_SAFETY_FAILED,
               stage_error,
               start_microseconds,
               error_message));
        }

      run_result.safety_result =
         m_latest_safety_result;

      run_result.safety_completed =
         true;

      if(!m_safety_coordinator.GetHealth(
            m_health,
            stage_error))
        {
         return(
            FailRun(
               run_result,
               FTS_RECOVERY_RUN_STAGE_SAFETY,
               FTS_RECOVERY_RUN_RESULT_SAFETY_FAILED,
               stage_error,
               start_microseconds,
               error_message));
        }

      PopulateRunCounts(
         run_result);

      const datetime completion_time =
         FTSRecoverySafeCurrentTime();

      run_result.stage =
         FTS_RECOVERY_RUN_STAGE_COMPLETED;

      run_result.completion_time =
         completion_time;

      run_result.elapsed_microseconds =
         ResolveElapsedMicroseconds(
            start_microseconds);

      run_result.completed =
         true;

      run_result.synchronized =
         m_latest_safety_result.synchronized;

      run_result.reconciliation_required =
         m_safety_coordinator.ReconciliationRequired();

      run_result.capital_safety_veto =
         m_safety_coordinator.CapitalSafetyVeto();

      run_result.operational =
         m_safety_coordinator.IsOperational();

      run_result.successful =
         true;

      run_result.valid =
         true;

      if(run_result.reconciliation_required)
        {
         run_result.result =
            FTS_RECOVERY_RUN_RESULT_RECONCILIATION_REQUIRED;

         run_result.message =
            "Recovery completed but reconciliation is required.";
        }
      else
      if(run_result.capital_safety_veto)
        {
         run_result.result =
            FTS_RECOVERY_RUN_RESULT_VETOED;

         run_result.message =
            "Recovery completed with a capital-safety veto.";
        }
      else
      if(m_latest_safety_result.result ==
            FTS_RECOVERY_SAFETY_RESULT_WARNING ||
         m_latest_mapping_result.result ==
            FTS_RECOVERY_MAPPING_RESULT_COMPLETED_WITH_WARNING ||
         m_latest_decision_result.result ==
            FTS_RECOVERY_DECISION_EVALUATION_COMPLETED_WITH_WARNING ||
         m_latest_reconstruction_result.result ==
            FTS_RECOVERY_RECONSTRUCTION_RESULT_COMPLETED_WITH_WARNING ||
         m_latest_execution_result.result ==
            FTS_RECOVERY_EXECUTION_BATCH_COMPLETED_WITH_WARNING)
        {
         run_result.result =
            FTS_RECOVERY_RUN_RESULT_COMPLETED_WITH_WARNING;

         run_result.message =
            "Recovery completed with non-blocking warnings.";
        }
      else
        {
         run_result.result =
            FTS_RECOVERY_RUN_RESULT_COMPLETED;

         run_result.message =
            "Recovery completed successfully.";
        }

      run_result.error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidateRecoveryRunResult(
            run_result,
            validation_error))
        {
         return(
            FailRun(
               run_result,
               FTS_RECOVERY_RUN_STAGE_COMPLETED,
               FTS_RECOVERY_RUN_RESULT_INTERNAL_ERROR,
               validation_error,
               start_microseconds,
               error_message));
        }

      m_latest_run_result =
         run_result;

      m_state =
         FTS_RECOVERY_ENGINE_COMPLETED;

      m_recovery_available =
         true;

      m_recovery_in_progress =
         false;

      m_capital_safety_veto =
         run_result.capital_safety_veto;

      m_reconciliation_required =
         run_result.reconciliation_required;

      m_latest_recovery_time =
         completion_time;

      m_latest_recovery_tick_milliseconds =
         CurrentMilliseconds();

      m_statistics.successful_recovery_runs++;

      if(run_result.result ==
         FTS_RECOVERY_RUN_RESULT_COMPLETED_WITH_WARNING)
        {
         m_statistics.warning_recovery_runs++;

         m_statistics.latest_warning_time =
            completion_time;
        }

      if(run_result.reconciliation_required)
        {
         m_statistics.reconciliation_recovery_runs++;
         m_statistics.reconciliation_requests++;

         m_statistics.latest_reconciliation_time =
            completion_time;
        }

      if(run_result.capital_safety_veto)
        {
         m_statistics.vetoed_recovery_runs++;
         m_statistics.capital_safety_vetoes++;

         m_statistics.latest_veto_time =
            completion_time;
        }

      m_statistics.cumulative_recovery_microseconds +=
         run_result.elapsed_microseconds;

      if(run_result.elapsed_microseconds >
         m_statistics.maximum_recovery_microseconds)
        {
         m_statistics.maximum_recovery_microseconds =
            run_result.elapsed_microseconds;
        }

      m_statistics.latest_recovery_time =
         completion_time;

      m_statistics.latest_success_time =
         completion_time;

      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Prepare one Recovery run.                                       |
   //+------------------------------------------------------------------+
   bool PrepareRun(
      const ENUM_FTS_RECOVERY_TRIGGER trigger,
      const int                       attempt_number,
      const bool                      broker_backed,
      const bool                      injected,
      const bool                      enforce_throttle,
      SFTSRecoveryRunResult          &run_result,
      ulong                          &start_microseconds,
      string                         &error_message)
     {
      run_result.Reset();

      start_microseconds =
         (ulong)GetMicrosecondCount();

      error_message =
         "";

      m_statistics.recovery_run_attempts++;

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Recovery Engine is not running.";

         return(false);
        }

      if(m_recovery_in_progress)
        {
         error_message =
            "A Recovery run is already in progress.";

         return(false);
        }

      if(attempt_number < 1)
        {
         error_message =
            "Recovery attempt number must be positive.";

         return(false);
        }

      if(trigger <=
            FTS_RECOVERY_TRIGGER_NONE ||
         trigger >
            FTS_RECOVERY_TRIGGER_STATE_MISMATCH)
        {
         error_message =
            "Recovery trigger is invalid.";

         return(false);
        }

      if(m_next_recovery_run_id == 0)
        {
         error_message =
            "Recovery run identifier overflow.";

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery run start time.";

         return(false);
        }

      run_result.recovery_run_id =
         m_next_recovery_run_id;

      m_next_recovery_run_id++;

      run_result.trigger =
         trigger;

      run_result.stage =
         FTS_RECOVERY_RUN_STAGE_VALIDATION;

      run_result.attempt_number =
         attempt_number;

      run_result.start_time =
         current_time;

      run_result.broker_backed =
         broker_backed;

      run_result.injected =
         injected;

      run_result.capital_safety_veto =
         true;

      run_result.valid =
         true;

      if(enforce_throttle &&
         IsThrottled())
        {
         run_result.result =
            FTS_RECOVERY_RUN_RESULT_THROTTLED;

         run_result.stage =
            FTS_RECOVERY_RUN_STAGE_COMPLETED;

         run_result.completion_time =
            current_time;

         run_result.elapsed_microseconds =
            ResolveElapsedMicroseconds(
               start_microseconds);

         run_result.throttled =
            true;

         run_result.completed =
            true;

         run_result.synchronized =
            m_recovery_available &&
            !m_reconciliation_required;

         run_result.reconciliation_required =
            m_reconciliation_required;

         run_result.capital_safety_veto =
            m_capital_safety_veto;

         run_result.operational =
            IsOperational();

         run_result.successful =
            true;

         run_result.message =
            "Recovery run was throttled.";

         run_result.error_message =
            "";

         // A throttled request is an operation response only.
         // It must never replace the latest completed Recovery run,
         // because its stage-completion flags are intentionally unset.
         // GetSnapshot() therefore continues publishing the last
         // fully validated canonical Recovery state.

         m_statistics.throttled_recovery_runs++;
         m_statistics.last_error =
            "";

         return(false);
        }

      m_recovery_in_progress =
         true;

      m_capital_safety_veto =
         true;

      m_reconciliation_required =
         false;

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSRecoveryEngine()
     {
      m_config.SetDefaults();

      ResetLatestResults();

      m_statistics.Reset();

      m_state =
         FTS_RECOVERY_ENGINE_UNINITIALIZED;

      m_next_recovery_run_id =
         1;

      m_configuration_time =
         0;

      m_initialization_time =
         0;

      m_latest_start_time =
         0;

      m_latest_stop_time =
         0;

      m_latest_recovery_time =
         0;

      m_latest_recovery_tick_milliseconds =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_recovery_in_progress =
         false;

      m_recovery_available =
         false;

      m_capital_safety_veto =
         true;

      m_reconciliation_required =
         false;
     }

   //+------------------------------------------------------------------+
   //| Configure the Recovery Engine.                                  |
   //+------------------------------------------------------------------+
   bool Configure(
      SFTSRecoveryConfig &configuration,
      string             &error_message)
     {
      error_message =
         "";

      m_statistics.configuration_attempts++;

      if(m_initialized ||
         m_running)
        {
         error_message =
            "Recovery Engine cannot be configured after initialization.";

         m_statistics.failed_configurations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      string validation_error =
         "";

      if(!configuration.Validate(
            validation_error))
        {
         error_message =
            validation_error;

         m_statistics.failed_configurations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery configuration time.";

         m_statistics.failed_configurations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_config =
         configuration;

      m_configuration_time =
         current_time;

      m_configured =
         true;

      m_state =
         FTS_RECOVERY_ENGINE_CONFIGURED;

      m_statistics.successful_configurations++;
      m_statistics.configuration_time =
         current_time;
      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize from a supplied configuration.                       |
   //+------------------------------------------------------------------+
   bool Initialize(
      SFTSRecoveryConfig &configuration,
      string             &error_message)
     {
      error_message =
         "";

      if(!m_configured)
        {
         if(!Configure(
               configuration,
               error_message))
            return(false);
        }

      return(
         Initialize(
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Initialize using configured state.                              |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      m_statistics.initialization_attempts++;

      if(!m_configured)
        {
         error_message =
            "Recovery Engine is not configured.";

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_initialized)
        {
         error_message =
            "Recovery Engine is already initialized.";

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_state =
         FTS_RECOVERY_ENGINE_INITIALIZING;

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery initialization time.";

         m_state =
            FTS_RECOVERY_ENGINE_FAILED;

         m_statistics.failed_initializations++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(!InitializeComponents(
            error_message))
        {
         m_state =
            FTS_RECOVERY_ENGINE_FAILED;

         m_capital_safety_veto =
            true;

         m_statistics.failed_initializations++;
         m_statistics.latest_failure_time =
            current_time;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      ResetLatestResults();

      m_next_recovery_run_id =
         1;

      m_initialization_time =
         current_time;

      m_latest_start_time =
         0;

      m_latest_stop_time =
         0;

      m_latest_recovery_time =
         0;

      m_latest_recovery_tick_milliseconds =
         0;

      m_initialized =
         true;

      m_running =
         false;

      m_recovery_in_progress =
         false;

      m_recovery_available =
         false;

      m_capital_safety_veto =
         true;

      m_reconciliation_required =
         false;

      m_state =
         FTS_RECOVERY_ENGINE_INITIALIZED;

      m_statistics.successful_initializations++;
      m_statistics.initialization_time =
         current_time;
      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start the Recovery Engine.                                      |
   //+------------------------------------------------------------------+
   bool Start(
      string &error_message)
     {
      error_message =
         "";

      m_statistics.start_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Recovery Engine is not initialized.";

         m_statistics.failed_starts++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Recovery Engine is already running.";

         m_statistics.failed_starts++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery start time.";

         m_statistics.failed_starts++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_running =
         true;

      m_latest_start_time =
         current_time;

      m_state =
         FTS_RECOVERY_ENGINE_INITIALIZED;

      m_capital_safety_veto =
         !m_recovery_available;

      m_statistics.successful_starts++;
      m_statistics.latest_start_time =
         current_time;
      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop the Recovery Engine.                                       |
   //+------------------------------------------------------------------+
   bool Stop(
      string &error_message)
     {
      error_message =
         "";

      m_statistics.stop_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Recovery Engine is not initialized.";

         m_statistics.failed_stops++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(!m_running)
        {
         error_message =
            "Recovery Engine is not running.";

         m_statistics.failed_stops++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_recovery_in_progress)
        {
         error_message =
            "Recovery Engine cannot stop during an active Recovery run.";

         m_statistics.failed_stops++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery stop time.";

         m_statistics.failed_stops++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_running =
         false;

      m_latest_stop_time =
         current_time;

      m_state =
         FTS_RECOVERY_ENGINE_STOPPED;

      m_statistics.successful_stops++;
      m_statistics.latest_stop_time =
         current_time;
      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Restart the Recovery Engine.                                    |
   //+------------------------------------------------------------------+
   bool Restart(
      string &error_message)
     {
      error_message =
         "";

      m_statistics.restart_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Recovery Engine is not initialized.";

         m_statistics.failed_restarts++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_recovery_in_progress)
        {
         error_message =
            "Recovery Engine cannot restart during an active Recovery run.";

         m_statistics.failed_restarts++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_running)
        {
         string stop_error =
            "";

         if(!Stop(
               stop_error))
           {
            error_message =
               stop_error;

            m_statistics.failed_restarts++;
            m_statistics.last_error =
               error_message;

            return(false);
           }
        }

      string start_error =
         "";

      if(!Start(
            start_error))
        {
         error_message =
            start_error;

         m_statistics.failed_restarts++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      m_statistics.successful_restarts++;
      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Load expected internal positions atomically.                    |
   //+------------------------------------------------------------------+
   bool LoadExpectedPositions(
      SFTSRecoveryExpectedPosition &positions[],
      const int                     position_count,
      SFTSRecoveryRegistryOperationResult &operation_result,
      string                       &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      m_statistics.expected_state_load_attempts++;

      if(!m_initialized)
        {
         error_message =
            "Recovery Engine is not initialized.";

         m_statistics.failed_expected_state_loads++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_recovery_in_progress)
        {
         error_message =
            "Expected Recovery state cannot change during an active run.";

         m_statistics.failed_expected_state_loads++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(position_count < 0 ||
         position_count >
            ArraySize(positions))
        {
         error_message =
            "Expected Recovery position count is invalid.";

         m_statistics.failed_expected_state_loads++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(!m_registry.LoadExpectedPositions(
            positions,
            position_count,
            operation_result,
            error_message))
        {
         m_statistics.failed_expected_state_loads++;
         m_statistics.last_error =
            error_message;

         return(false);
        }

      ClearAnalysisComponents();

      m_statistics.successful_expected_state_loads++;
      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Incrementally register one newly-placed live position as        |
   //| expected, without disturbing the rest of the registry.           |
   //|                                                                  |
   //| Unlike LoadExpectedPositions (bulk clear+replace, startup-only), |
   //| this is safe to call during live trading each time the EA        |
   //| itself creates a new managed position. Root-cause fix: the       |
   //| expected-positions registry was previously only ever populated   |
   //| once at startup, so any position the EA placed live had no       |
   //| "expected" counterpart -- BuildMappings() would then flag it as  |
   //| an inconsistency on every reconciliation pass, permanently,      |
   //| since retrying only re-compares against the same frozen set.     |
   //| Deliberately does NOT call ClearAnalysisComponents(): the mapper  |
   //| rebuilds its item set fresh on every BuildMappings() call, so    |
   //| the next scheduled (timer-driven) reconciliation pass will pick  |
   //| up this registration naturally, without forcing an immediate     |
   //| capital-safety-veto flicker on every single new position.        |
   //+------------------------------------------------------------------+
   bool RegisterExpectedPosition(
      SFTSRecoveryExpectedPosition        &position,
      SFTSRecoveryRegistryOperationResult &operation_result,
      string                              &error_message)
     {
      operation_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Engine is not initialized.";

         return(false);
        }

      if(m_recovery_in_progress)
        {
         error_message =
            "Expected Recovery state cannot change during an active run.";

         return(false);
        }

      if(!m_registry.RegisterExpectedPosition(
            position,
            operation_result,
            error_message))
        {
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Analyze Registry state already loaded by the caller.            |
   //+------------------------------------------------------------------+
   bool AnalyzeCurrentState(
      const ENUM_FTS_RECOVERY_TRIGGER trigger,
      const int                       attempt_number,
      SFTSRecoveryRunResult          &run_result,
      string                         &error_message,
      const bool                      enforce_throttle = false)
     {
      ulong start_microseconds =
         0;

      if(!PrepareRun(
            trigger,
            attempt_number,
            false,
            false,
            enforce_throttle,
            run_result,
            start_microseconds,
            error_message))
        {
         if(run_result.throttled)
            return(false);

         if(run_result.recovery_run_id == 0)
           {
            m_statistics.failed_recovery_runs++;
            SetFailureState(
               error_message);
           }

         return(false);
        }

      m_statistics.current_state_analysis_runs++;

      run_result.discovery_completed =
         true;

      run_result.discovery_result =
         m_latest_discovery_result;

      return(
         AnalyzePipeline(
            attempt_number,
            run_result,
            start_microseconds,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Perform live broker-backed Recovery.                            |
   //+------------------------------------------------------------------+
   bool RecoverFromBroker(
      const ENUM_FTS_RECOVERY_TRIGGER trigger,
      const int                       attempt_number,
      SFTSRecoveryRunResult          &run_result,
      string                         &error_message,
      const bool                      enforce_throttle = true)
     {
      ulong start_microseconds =
         0;

      if(!PrepareRun(
            trigger,
            attempt_number,
            true,
            false,
            enforce_throttle,
            run_result,
            start_microseconds,
            error_message))
        {
         if(run_result.throttled)
            return(false);

         if(run_result.recovery_run_id == 0)
           {
            m_statistics.failed_recovery_runs++;
            SetFailureState(
               error_message);
           }

         return(false);
        }

      m_statistics.broker_recovery_runs++;

      m_state =
         FTS_RECOVERY_ENGINE_SCANNING;

      run_result.stage =
         FTS_RECOVERY_RUN_STAGE_BROKER_DISCOVERY;

      string discovery_error =
         "";

      if(!m_discovery.DiscoverFromBroker(
            m_registry,
            m_latest_discovery_result,
            discovery_error))
        {
         run_result.discovery_result =
            m_latest_discovery_result;

         return(
            FailRun(
               run_result,
               FTS_RECOVERY_RUN_STAGE_BROKER_DISCOVERY,
               FTS_RECOVERY_RUN_RESULT_DISCOVERY_FAILED,
               discovery_error,
               start_microseconds,
               error_message));
        }

      run_result.discovery_result =
         m_latest_discovery_result;

      run_result.discovery_completed =
         true;

      return(
         AnalyzePipeline(
            attempt_number,
            run_result,
            start_microseconds,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Convenience live Recovery using initialization trigger.         |
   //+------------------------------------------------------------------+
   bool RecoverFromBroker(
      SFTSRecoveryRunResult &run_result,
      string                &error_message,
      const bool             enforce_throttle = true)
     {
      return(
         RecoverFromBroker(
            FTS_RECOVERY_TRIGGER_EA_INITIALIZATION,
            1,
            run_result,
            error_message,
            enforce_throttle));
     }

   //+------------------------------------------------------------------+
   //| Perform deterministic injected Recovery.                        |
   //+------------------------------------------------------------------+
   bool RecoverInjected(
      SFTSRecoveryBrokerPosition   &broker_positions[],
      const int                     broker_position_count,
      SFTSRecoveryExpectedPosition &expected_positions[],
      const int                     expected_position_count,
      const ENUM_FTS_RECOVERY_TRIGGER trigger,
      const int                     attempt_number,
      SFTSRecoveryRunResult        &run_result,
      string                       &error_message,
      const bool                    enforce_throttle = false)
     {
      ulong start_microseconds =
         0;

      if(!PrepareRun(
            trigger,
            attempt_number,
            false,
            true,
            enforce_throttle,
            run_result,
            start_microseconds,
            error_message))
        {
         if(run_result.throttled)
            return(false);

         if(run_result.recovery_run_id == 0)
           {
            m_statistics.failed_recovery_runs++;
            SetFailureState(
               error_message);
           }

         return(false);
        }

      m_statistics.injected_recovery_runs++;

      if(broker_position_count < 0 ||
         broker_position_count >
            ArraySize(broker_positions) ||
         expected_position_count < 0 ||
         expected_position_count >
            ArraySize(expected_positions))
        {
         return(
            FailRun(
               run_result,
               FTS_RECOVERY_RUN_STAGE_VALIDATION,
               FTS_RECOVERY_RUN_RESULT_INVALID_INPUT,
               "Injected Recovery array count is invalid.",
               start_microseconds,
               error_message));
        }

      run_result.stage =
         FTS_RECOVERY_RUN_STAGE_EXPECTED_STATE_LOAD;

      SFTSRecoveryRegistryOperationResult load_result;
      load_result.Reset();

      string load_error =
         "";

      m_statistics.expected_state_load_attempts++;

      if(!m_registry.LoadExpectedPositions(
            expected_positions,
            expected_position_count,
            load_result,
            load_error))
        {
         m_statistics.failed_expected_state_loads++;

         return(
            FailRun(
               run_result,
               FTS_RECOVERY_RUN_STAGE_EXPECTED_STATE_LOAD,
               FTS_RECOVERY_RUN_RESULT_INVALID_INPUT,
               load_error,
               start_microseconds,
               error_message));
        }

      m_statistics.successful_expected_state_loads++;

      m_state =
         FTS_RECOVERY_ENGINE_SCANNING;

      run_result.stage =
         FTS_RECOVERY_RUN_STAGE_BROKER_DISCOVERY;

      string discovery_error =
         "";

      if(!m_discovery.DiscoverInjected(
            broker_positions,
            broker_position_count,
            m_registry,
            m_latest_discovery_result,
            discovery_error))
        {
         run_result.discovery_result =
            m_latest_discovery_result;

         return(
            FailRun(
               run_result,
               FTS_RECOVERY_RUN_STAGE_BROKER_DISCOVERY,
               FTS_RECOVERY_RUN_RESULT_DISCOVERY_FAILED,
               discovery_error,
               start_microseconds,
               error_message));
        }

      run_result.discovery_result =
         m_latest_discovery_result;

      run_result.discovery_completed =
         true;

      return(
         AnalyzePipeline(
            attempt_number,
            run_result,
            start_microseconds,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Convenience injected Recovery.                                  |
   //+------------------------------------------------------------------+
   bool RecoverInjected(
      SFTSRecoveryBrokerPosition   &broker_positions[],
      const int                     broker_position_count,
      SFTSRecoveryExpectedPosition &expected_positions[],
      const int                     expected_position_count,
      SFTSRecoveryRunResult        &run_result,
      string                       &error_message)
     {
      return(
         RecoverInjected(
            broker_positions,
            broker_position_count,
            expected_positions,
            expected_position_count,
            FTS_RECOVERY_TRIGGER_MANUAL_REQUEST,
            1,
            run_result,
            error_message,
            false));
     }

   //+------------------------------------------------------------------+
   //| Return final Recovery health.                                   |
   //+------------------------------------------------------------------+
   bool GetHealth(
      SFTSRecoveryHealth &health,
      string             &error_message)
     {
      health.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Engine is not initialized.";

         return(false);
        }

      if(!m_recovery_available ||
         !m_health.valid)
        {
         error_message =
            "Recovery health is not available.";

         return(false);
        }

      health =
         m_health;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build public Recovery snapshot.                                 |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSRecoverySnapshot &snapshot,
      string               &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(m_recovery_in_progress)
        {
         error_message =
            "Recovery snapshot publication is unavailable during an active Recovery run.";

         return(false);
        }

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve Recovery snapshot time.";

         return(false);
        }

      if(!m_initialized ||
         !m_recovery_available ||
         !m_latest_run_result.valid ||
         !m_latest_run_result.completed)
        {
         error_message =
            "No completed Recovery snapshot is available for publication.";

         return(false);
        }

      snapshot.engine_state =
         m_state;

      snapshot.health =
         m_health.valid ?
         m_health.health :
         FTS_RECOVERY_HEALTH_UNKNOWN;

      snapshot.recovery_mode =
         m_configured ?
         m_config.recovery_mode :
         FTS_RECOVERY_MODE_NONE;

      if(m_latest_run_result.valid)
        {
         switch(m_latest_run_result.result)
           {
            case FTS_RECOVERY_RUN_RESULT_COMPLETED:
               snapshot.latest_result =
                  FTS_RECOVERY_RESULT_COMPLETED;
               break;

            case FTS_RECOVERY_RUN_RESULT_COMPLETED_WITH_WARNING:
               snapshot.latest_result =
                  FTS_RECOVERY_RESULT_COMPLETED_WITH_WARNING;
               break;

            case FTS_RECOVERY_RUN_RESULT_RECONCILIATION_REQUIRED:
               snapshot.latest_result =
                  FTS_RECOVERY_RESULT_RECONCILIATION_REQUIRED;
               break;

            case FTS_RECOVERY_RUN_RESULT_VETOED:
               snapshot.latest_result =
                  FTS_RECOVERY_RESULT_VETOED;
               break;

            case FTS_RECOVERY_RUN_RESULT_DISCOVERY_FAILED:
               snapshot.latest_result =
                  FTS_RECOVERY_RESULT_BROKER_SCAN_FAILED;
               break;

            case FTS_RECOVERY_RUN_RESULT_MAPPING_FAILED:
               snapshot.latest_result =
                  FTS_RECOVERY_RESULT_MATCHING_FAILED;
               break;

            case FTS_RECOVERY_RUN_RESULT_RECONSTRUCTION_FAILED:
            case FTS_RECOVERY_RUN_RESULT_EXECUTION_FAILED:
               snapshot.latest_result =
                  FTS_RECOVERY_RESULT_RECONSTRUCTION_FAILED;
               break;

            case FTS_RECOVERY_RUN_RESULT_SAFETY_FAILED:
               snapshot.latest_result =
                  FTS_RECOVERY_RESULT_VALIDATION_FAILED;
               break;

            default:
               snapshot.latest_result =
                  FTS_RECOVERY_RESULT_INTERNAL_ERROR;
               break;
           }
        }
      else
        {
         snapshot.latest_result =
            FTS_RECOVERY_RESULT_NONE;
        }

      snapshot.broker_position_count =
         m_initialized ?
         m_registry.BrokerCount() :
         0;

      snapshot.expected_position_count =
         m_initialized ?
         m_registry.ExpectedCount() :
         0;

      snapshot.recovery_item_count =
         m_initialized ?
         m_mapper.ItemCount() :
         0;

      snapshot.decision_count =
         m_initialized ?
         m_decision_engine.DecisionCount() :
         0;

      if(m_latest_mapping_result.valid)
        {
         snapshot.exact_match_count =
            m_latest_mapping_result.exact_match_count;

         snapshot.reconciliation_count =
            m_latest_mapping_result.reconciliation_count;

         snapshot.duplicate_count =
            m_latest_mapping_result.duplicate_count;

         snapshot.unknown_position_count =
            m_latest_mapping_result.unknown_position_count;

         snapshot.missing_position_count =
            m_latest_mapping_result.missing_position_count;
        }

      if(m_latest_safety_result.valid)
        {
         snapshot.reconciliation_count =
            m_latest_safety_result.reconciliation_count;
        }

      snapshot.unresolved_count =
         m_latest_safety_result.valid ?
         m_latest_safety_result.missing_result.unresolved_item_count :
         0;

      snapshot.configuration_time =
         m_configuration_time;

      snapshot.initialization_time =
         m_initialization_time;

      snapshot.latest_scan_time =
         m_latest_discovery_result.valid ?
         m_latest_discovery_result.discovery_time :
         0;

      snapshot.latest_completion_time =
         m_latest_run_result.valid ?
         m_latest_run_result.completion_time :
         0;

      snapshot.snapshot_time =
         current_time;

      snapshot.configured =
         m_configured;

      snapshot.initialized =
         m_initialized;

      snapshot.running =
         m_running;

      snapshot.scan_complete =
         m_latest_run_result.discovery_completed;

      snapshot.analysis_complete =
         m_latest_run_result.mapping_completed &&
         m_latest_run_result.decisions_completed;

      snapshot.reconstruction_complete =
         m_latest_run_result.reconstruction_planning_completed &&
         m_latest_run_result.execution_completed;

      snapshot.synchronized =
         m_latest_run_result.synchronized;

      snapshot.reconciliation_required =
         m_latest_run_result.reconciliation_required;

      snapshot.capital_safety_veto =
         m_latest_run_result.capital_safety_veto;

      snapshot.operational =
         m_latest_run_result.operational &&
         snapshot.configured &&
         snapshot.initialized &&
         snapshot.running &&
         snapshot.scan_complete &&
         snapshot.analysis_complete &&
         snapshot.synchronized &&
         !snapshot.reconciliation_required &&
         !snapshot.capital_safety_veto;

      snapshot.valid =
         true;

      snapshot.health_message =
         m_health.valid ?
         m_health.message :
         "Recovery health is unavailable.";

      snapshot.last_error =
         m_statistics.last_error;

      return(
         FTSValidateRecoverySnapshot(
            snapshot,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest complete run result.                              |
   //+------------------------------------------------------------------+
   bool GetLatestRunResult(
      SFTSRecoveryRunResult &run_result,
      string                &error_message)
     {
      run_result.Reset();

      error_message =
         "";

      if(!m_latest_run_result.valid)
        {
         error_message =
            "Recovery run result is unavailable.";

         return(false);
        }

      run_result =
         m_latest_run_result;

      return(true);
     }

   bool GetLatestDiscoveryResult(
      SFTSRecoveryDiscoveryResult &result,
      string                      &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_latest_discovery_result.valid)
        {
         error_message =
            "Recovery discovery result is unavailable.";

         return(false);
        }

      result =
         m_latest_discovery_result;

      return(true);
     }

   bool GetLatestMappingResult(
      SFTSRecoveryMappingResult &result,
      string                    &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_latest_mapping_result.valid)
        {
         error_message =
            "Recovery mapping result is unavailable.";

         return(false);
        }

      result =
         m_latest_mapping_result;

      return(true);
     }

   bool GetLatestDecisionResult(
      SFTSRecoveryDecisionEvaluationResult &result,
      string                               &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_latest_decision_result.valid)
        {
         error_message =
            "Recovery decision result is unavailable.";

         return(false);
        }

      result =
         m_latest_decision_result;

      return(true);
     }

   bool GetLatestReconstructionResult(
      SFTSRecoveryReconstructionBuildResult &result,
      string                                &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_latest_reconstruction_result.valid)
        {
         error_message =
            "Recovery reconstruction result is unavailable.";

         return(false);
        }

      result =
         m_latest_reconstruction_result;

      return(true);
     }

   bool GetLatestExecutionResult(
      SFTSRecoveryExecutionBatchResult &result,
      string                           &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_latest_execution_result.valid)
        {
         error_message =
            "Recovery execution result is unavailable.";

         return(false);
        }

      result =
         m_latest_execution_result;

      return(true);
     }

   bool GetLatestSafetyResult(
      SFTSRecoverySafetyEvaluationResult &result,
      string                             &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!m_latest_safety_result.valid)
        {
         error_message =
            "Recovery safety result is unavailable.";

         return(false);
        }

      result =
         m_latest_safety_result;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Public canonical record copies.                                |
   //+------------------------------------------------------------------+
   bool CopyBrokerPositions(
      SFTSRecoveryBrokerPosition &positions[],
      int                        &copied_count,
      string                     &error_message)
     {
      return(
         m_registry.CopyBrokerPositions(
            positions,
            copied_count,
            error_message));
     }

   bool CopyExpectedPositions(
      SFTSRecoveryExpectedPosition &positions[],
      int                          &copied_count,
      string                       &error_message)
     {
      return(
         m_registry.CopyExpectedPositions(
            positions,
            copied_count,
            error_message));
     }

   bool CopyRecoveryItems(
      SFTSRecoveryItem &items[],
      int              &copied_count,
      string           &error_message)
     {
      return(
         m_mapper.CopyItems(
            items,
            copied_count,
            error_message));
     }

   bool CopyDecisions(
      SFTSRecoveryDecisionRecord &decisions[],
      int                        &copied_count,
      string                     &error_message)
     {
      return(
         m_decision_engine.CopyDecisions(
            decisions,
            copied_count,
            error_message));
     }

   bool CopyReconstructionPlans(
      SFTSRecoveryReconstructionPlan &plans[],
      int                            &copied_count,
      string                         &error_message)
     {
      return(
         m_reconstructor.CopyPlans(
            plans,
            copied_count,
            error_message));
     }

   bool CopyExecutionRecords(
      SFTSRecoveryExecutionRecord &records[],
      int                         &copied_count,
      string                      &error_message)
     {
      return(
         m_execution_coordinator.CopyExecutionRecords(
            records,
            copied_count,
            error_message));
     }

   bool CopyDuplicateFindings(
      SFTSRecoverySafetyFinding &findings[],
      int                       &copied_count,
      string                    &error_message)
     {
      return(
         m_safety_coordinator.CopyDuplicateFindings(
            findings,
            copied_count,
            error_message));
     }

   bool CopyMissingFindings(
      SFTSRecoverySafetyFinding &findings[],
      int                       &copied_count,
      string                    &error_message)
     {
      return(
         m_safety_coordinator.CopyMissingFindings(
            findings,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Public statistics APIs.                                        |
   //+------------------------------------------------------------------+
   bool GetEngineStatistics(
      SFTSRecoveryEngineStatistics &statistics,
      string                       &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      statistics =
         m_statistics;

      return(
         FTSValidateRecoveryEngineStatistics(
            statistics,
            error_message));
     }

   bool GetRegistryStatistics(
      SFTSRecoveryRegistryStatistics &statistics,
      string                         &error_message)
     {
      return(
         m_registry.GetStatistics(
            statistics,
            error_message));
     }

   bool GetDiscoveryStatistics(
      SFTSRecoveryDiscoveryStatistics &statistics,
      string                          &error_message)
     {
      return(
         m_discovery.GetStatistics(
            statistics,
            error_message));
     }

   bool GetMappingStatistics(
      SFTSRecoveryMappingStatistics &statistics,
      string                        &error_message)
     {
      return(
         m_mapper.GetStatistics(
            statistics,
            error_message));
     }

   bool GetDecisionStatistics(
      SFTSRecoveryDecisionStatistics &statistics,
      string                         &error_message)
     {
      return(
         m_decision_engine.GetStatistics(
            statistics,
            error_message));
     }

   bool GetReconstructionStatistics(
      SFTSRecoveryReconstructionStatistics &statistics,
      string                               &error_message)
     {
      return(
         m_reconstructor.GetStatistics(
            statistics,
            error_message));
     }

   bool GetExecutionStatistics(
      SFTSRecoveryExecutionStatistics &statistics,
      string                          &error_message)
     {
      return(
         m_execution_coordinator.GetStatistics(
            statistics,
            error_message));
     }

   bool GetSafetyStatistics(
      SFTSRecoverySafetyStatistics &statistics,
      string                       &error_message)
     {
      return(
         m_safety_coordinator.GetStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Clear current Recovery data while retaining initialization.     |
   //+------------------------------------------------------------------+
   bool ClearRecoveryState(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Recovery Engine is not initialized.";

         return(false);
        }

      if(m_recovery_in_progress)
        {
         error_message =
            "Recovery state cannot be cleared during an active run.";

         return(false);
        }

      m_registry.ClearExpected();
      m_registry.ClearBroker();

      ClearAnalysisComponents();

      m_latest_discovery_result.Reset();
      m_latest_run_result.Reset();

      m_latest_recovery_time =
         0;

      m_latest_recovery_tick_milliseconds =
         0;

      m_recovery_available =
         false;

      m_capital_safety_veto =
         true;

      m_reconciliation_required =
         false;

      m_state =
         m_running ?
         FTS_RECOVERY_ENGINE_INITIALIZED :
         FTS_RECOVERY_ENGINE_STOPPED;

      m_statistics.clear_operations++;
      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset complete engine to uninitialized state.                  |
   //+------------------------------------------------------------------+
   bool Reset(
      string &error_message)
     {
      error_message =
         "";

      if(m_running)
        {
         error_message =
            "Running Recovery Engine cannot reset.";

         return(false);
        }

      if(m_recovery_in_progress)
        {
         error_message =
            "Recovery Engine cannot reset during an active run.";

         return(false);
        }

      ShutdownComponents();

      m_config.SetDefaults();

      ResetLatestResults();

      m_state =
         FTS_RECOVERY_ENGINE_UNINITIALIZED;

      m_next_recovery_run_id =
         1;

      m_configuration_time =
         0;

      m_initialization_time =
         0;

      m_latest_start_time =
         0;

      m_latest_stop_time =
         0;

      m_latest_recovery_time =
         0;

      m_latest_recovery_tick_milliseconds =
         0;

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_recovery_in_progress =
         false;

      m_recovery_available =
         false;

      m_capital_safety_veto =
         true;

      m_reconciliation_required =
         false;

      m_statistics.reset_operations++;
      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shutdown complete Recovery Engine.                              |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(m_recovery_in_progress)
        {
         error_message =
            "Recovery Engine cannot shut down during an active run.";

         return(false);
        }

      if(m_state ==
         FTS_RECOVERY_ENGINE_SHUTDOWN)
         return(true);

      ShutdownComponents();

      m_running =
         false;

      m_initialized =
         false;

      m_recovery_in_progress =
         false;

      m_recovery_available =
         false;

      m_capital_safety_veto =
         true;

      m_reconciliation_required =
         false;

      m_state =
         FTS_RECOVERY_ENGINE_SHUTDOWN;

      const datetime current_time =
         FTSRecoverySafeCurrentTime();

      m_statistics.shutdown_operations++;
      m_statistics.latest_shutdown_time =
         current_time;
      m_statistics.last_error =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| State and safety queries.                                       |
   //+------------------------------------------------------------------+
   ENUM_FTS_RECOVERY_ENGINE_STATE State()
     {
      return(m_state);
     }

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
      return(
         m_initialized &&
         m_running);
     }

   bool IsRecoveryInProgress()
     {
      return(m_recovery_in_progress);
     }

   bool HasRecoveryResult()
     {
      return(
         m_recovery_available &&
         m_latest_run_result.valid);
     }

   bool CapitalSafetyVeto()
     {
      if(!m_initialized ||
         !m_recovery_available)
         return(true);

      return(
         m_capital_safety_veto ||
         m_safety_coordinator.CapitalSafetyVeto());
     }

   bool ReconciliationRequired()
     {
      return(
         m_recovery_available &&
         (m_reconciliation_required ||
          m_safety_coordinator.ReconciliationRequired()));
     }

   bool IsOperational()
     {
      return(
         m_initialized &&
         m_running &&
         m_recovery_available &&
         m_latest_run_result.valid &&
         m_latest_run_result.completed &&
         m_latest_run_result.synchronized &&
         m_safety_coordinator.IsOperational() &&
         !CapitalSafetyVeto() &&
         !ReconciliationRequired());
     }


   bool RegisterPendingPartialCommit(const SFTSDurablePartialCommitRecord &record,string &error_message)
     {
      error_message=""; string local_error="";
      if(!record.Validate(local_error)){ error_message=local_error; return(false); }
      for(int i=0;i<ArraySize(m_pending_partial_commits);i++)
        if(m_pending_partial_commits[i].record_id==record.record_id ||
           m_pending_partial_commits[i].partial_commit_id==record.partial_commit_id)
          { error_message="Duplicate durable partial-commit recovery registration."; return(false); }
      int n=ArraySize(m_pending_partial_commits);
      if(ArrayResize(m_pending_partial_commits,n+1)!=n+1)
        { error_message="Unable to allocate pending partial-commit recovery registry."; return(false); }
      m_pending_partial_commits[n]=record;
      m_pending_partial_commits[n].recovery_registered=true;
      m_reconciliation_required=true;
      m_capital_safety_veto=true;
      return(true);
     }

   bool LoadPendingPartialCommit(const ulong record_id,SFTSDurablePartialCommitRecord &record,string &error_message)
     {
      record.Reset(); error_message="";
      for(int i=0;i<ArraySize(m_pending_partial_commits);i++)
        if(m_pending_partial_commits[i].record_id==record_id)
          { record=m_pending_partial_commits[i]; return(true); }
      error_message="Pending durable partial-commit record was not registered."; return(false);
     }

   bool ResumePendingPartialCommit(const ulong record_id,ENUM_FTS_POST_EXECUTION_STAGE &resume_stage,string &error_message)
     {
      resume_stage=FTS_POST_EXEC_STAGE_NONE; SFTSDurablePartialCommitRecord record; record.Reset();
      if(!LoadPendingPartialCommit(record_id,record,error_message)) return(false);
      if(!PositionSelectByTicket(record.position_ticket))
        { error_message="Automatic restart reconciliation rejected because broker position is missing."; m_capital_safety_veto=true; m_reconciliation_required=true; return(false); }
      if(PositionGetString(POSITION_SYMBOL)!=record.symbol)
        { error_message="Broker position symbol does not match durable partial-commit record."; m_capital_safety_veto=true; m_reconciliation_required=true; return(false); }
      resume_stage=record.resume_stage; return(true);
     }

   bool CompletePendingPartialCommit(const ulong record_id,string &error_message)
     {
      error_message="";
      for(int i=0;i<ArraySize(m_pending_partial_commits);i++)
        if(m_pending_partial_commits[i].record_id==record_id)
          {
           for(int j=i;j<ArraySize(m_pending_partial_commits)-1;j++) m_pending_partial_commits[j]=m_pending_partial_commits[j+1];
           ArrayResize(m_pending_partial_commits,ArraySize(m_pending_partial_commits)-1);
           m_reconciliation_required=(ArraySize(m_pending_partial_commits)>0);
           if(!m_reconciliation_required && m_recovery_available) m_capital_safety_veto=false;
           return(true);
          }
      error_message="Pending durable partial-commit record was not found."; return(false);
     }

   int PendingPartialCommitCount() const { return(ArraySize(m_pending_partial_commits)); }

   int BrokerPositionCount()
     {
      return(
         m_initialized ?
         m_registry.BrokerCount() :
         0);
     }

   int ExpectedPositionCount()
     {
      return(
         m_initialized ?
         m_registry.ExpectedCount() :
         0);
     }

   int RecoveryItemCount()
     {
      return(
         m_initialized ?
         m_mapper.ItemCount() :
         0);
     }

   int DecisionCount()
     {
      return(
         m_initialized ?
         m_decision_engine.DecisionCount() :
         0);
     }

   int ReconstructionPlanCount()
     {
      return(
         m_initialized ?
         m_reconstructor.PlanCount() :
         0);
     }

   int ExecutionRecordCount()
     {
      return(
         m_initialized ?
         m_execution_coordinator.ExecutionRecordCount() :
         0);
     }
  };
#endif
