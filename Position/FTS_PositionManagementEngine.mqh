//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_PositionManagementEngine.mqh                        |
//+------------------------------------------------------------------+
#ifndef FTS_POSITION_MANAGEMENT_ENGINE_MQH
#define FTS_POSITION_MANAGEMENT_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>

#include <Failure_To_Success/Execution/FTS_TradeExecutionEngine.mqh>

//+------------------------------------------------------------------+
//| Position-management constants.                                   |
//+------------------------------------------------------------------+
#define FTS_MAX_POSITION_PARTIAL_EXITS                 3
#define FTS_MAX_MANAGED_POSITIONS                   1000
#define FTS_MAX_POSITION_ACTION_RECORDS             4000
#define FTS_MAX_POSITION_EVENTS                     4000
#define FTS_MAX_POSITION_RETRIES                       10
#define FTS_DEFAULT_POSITION_RETRIES                     2
#define FTS_DEFAULT_POSITION_RETRY_DELAY_MS            250
#define FTS_DEFAULT_POSITION_TIMEOUT_MS               5000
#define FTS_DEFAULT_POSITION_MANAGEMENT_INTERVAL_MS    250
#define FTS_POSITION_NUMERIC_EPSILON             0.00000001

//+------------------------------------------------------------------+
//| Position Management Engine lifecycle state.                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_ENGINE_STATE
  {
   FTS_POSITION_ENGINE_UNINITIALIZED = 0,
   FTS_POSITION_ENGINE_CONFIGURED,
   FTS_POSITION_ENGINE_INITIALIZING,
   FTS_POSITION_ENGINE_INITIALIZED,
   FTS_POSITION_ENGINE_RUNNING,
   FTS_POSITION_ENGINE_STOPPED,
   FTS_POSITION_ENGINE_FAILED,
   FTS_POSITION_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Managed-position lifecycle state.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_MANAGED_POSITION_STATE
  {
   FTS_MANAGED_POSITION_NONE = 0,
   FTS_MANAGED_POSITION_REGISTERED,
   FTS_MANAGED_POSITION_ACTIVE,
   FTS_MANAGED_POSITION_BREAK_EVEN,
   FTS_MANAGED_POSITION_TRAILING,
   FTS_MANAGED_POSITION_PARTIALLY_CLOSED,
   FTS_MANAGED_POSITION_CLOSE_PENDING,
   FTS_MANAGED_POSITION_CLOSED,
   FTS_MANAGED_POSITION_RECOVERED,
   FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED,
   FTS_MANAGED_POSITION_ERROR,
   FTS_MANAGED_POSITION_ARCHIVED
  };

//+------------------------------------------------------------------+
//| Position direction.                                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_DIRECTION
  {
   FTS_POSITION_DIRECTION_NONE = 0,
   FTS_POSITION_DIRECTION_BUY,
   FTS_POSITION_DIRECTION_SELL
  };

//+------------------------------------------------------------------+
//| Position-management action type.                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_ACTION_TYPE
  {
   FTS_POSITION_ACTION_NONE = 0,
   FTS_POSITION_ACTION_REGISTER,
   FTS_POSITION_ACTION_REFRESH,
   FTS_POSITION_ACTION_MOVE_BREAK_EVEN,
   FTS_POSITION_ACTION_TRAIL_STOP,
   FTS_POSITION_ACTION_MODIFY_STOP_LOSS,
   FTS_POSITION_ACTION_MODIFY_TAKE_PROFIT,
   FTS_POSITION_ACTION_MODIFY_SL_TP,
   FTS_POSITION_ACTION_PARTIAL_CLOSE,
   FTS_POSITION_ACTION_FULL_CLOSE,
   FTS_POSITION_ACTION_RECOVER,
   FTS_POSITION_ACTION_RECONCILE
  };

//+------------------------------------------------------------------+
//| Position action processing state.                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_ACTION_STATE
  {
   FTS_POSITION_ACTION_STATE_NONE = 0,
   FTS_POSITION_ACTION_STATE_CREATED,
   FTS_POSITION_ACTION_STATE_VALIDATING,
   FTS_POSITION_ACTION_STATE_VALIDATED,
   FTS_POSITION_ACTION_STATE_REQUEST_READY,
   FTS_POSITION_ACTION_STATE_SENDING,
   FTS_POSITION_ACTION_STATE_RETRYING,
   FTS_POSITION_ACTION_STATE_APPLIED,
   FTS_POSITION_ACTION_STATE_REJECTED,
   FTS_POSITION_ACTION_STATE_FAILED,
   FTS_POSITION_ACTION_STATE_CANCELLED,
   FTS_POSITION_ACTION_STATE_ARCHIVED
  };

//+------------------------------------------------------------------+
//| Position-management rejection reason.                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_REJECTION_REASON
  {
   FTS_POSITION_REJECTION_NONE = 0,
   FTS_POSITION_REJECTION_INVALID_CONFIGURATION,
   FTS_POSITION_REJECTION_ENGINE_NOT_OPERATIONAL,
   FTS_POSITION_REJECTION_INVALID_EXECUTION_RECORD,
   FTS_POSITION_REJECTION_EXECUTION_NOT_SUCCESSFUL,
   FTS_POSITION_REJECTION_POSITION_TICKET_MISSING,
   FTS_POSITION_REJECTION_POSITION_NOT_FOUND,
   FTS_POSITION_REJECTION_SYMBOL_MISMATCH,
   FTS_POSITION_REJECTION_MAGIC_MISMATCH,
   FTS_POSITION_REJECTION_DIRECTION_MISMATCH,
   FTS_POSITION_REJECTION_DUPLICATE_REGISTRATION,
   FTS_POSITION_REJECTION_DUPLICATE_ACTION,
   FTS_POSITION_REJECTION_INVALID_POSITION,
   FTS_POSITION_REJECTION_INVALID_ACTION,
   FTS_POSITION_REJECTION_INVALID_VOLUME,
   FTS_POSITION_REJECTION_CLOSE_VOLUME_TOO_LARGE,
   FTS_POSITION_REJECTION_REMAINING_VOLUME_TOO_SMALL,
   FTS_POSITION_REJECTION_VOLUME_STEP_INVALID,
   FTS_POSITION_REJECTION_EXPOSURE_INCREASE,
   FTS_POSITION_REJECTION_INVALID_PRICE,
   FTS_POSITION_REJECTION_INVALID_STOP_LOSS,
   FTS_POSITION_REJECTION_INVALID_TAKE_PROFIT,
   FTS_POSITION_REJECTION_STOP_WORSENS_PROTECTION,
   FTS_POSITION_REJECTION_STOP_NOT_IMPROVED_ENOUGH,
   FTS_POSITION_REJECTION_BREAK_EVEN_NOT_TRIGGERED,
   FTS_POSITION_REJECTION_BREAK_EVEN_ALREADY_APPLIED,
   FTS_POSITION_REJECTION_TRAILING_NOT_TRIGGERED,
   FTS_POSITION_REJECTION_PARTIAL_EXIT_NOT_TRIGGERED,
   FTS_POSITION_REJECTION_PARTIAL_EXIT_ALREADY_APPLIED,
   FTS_POSITION_REJECTION_STOP_LEVEL_VIOLATION,
   FTS_POSITION_REJECTION_FREEZE_LEVEL_VIOLATION,
   FTS_POSITION_REJECTION_MARKET_CLOSED,
   FTS_POSITION_REJECTION_TRADING_DISABLED,
   FTS_POSITION_REJECTION_NO_CONNECTION,
   FTS_POSITION_REJECTION_TRADE_CONTEXT_BUSY,
   FTS_POSITION_REJECTION_INVALID_REQUEST,
   FTS_POSITION_REJECTION_ORDER_CHECK_FAILED,
   FTS_POSITION_REJECTION_ORDER_SEND_FAILED,
   FTS_POSITION_REJECTION_RETRY_EXHAUSTED,
   FTS_POSITION_REJECTION_TIMEOUT,
   FTS_POSITION_REJECTION_RECOVERY_REQUIRED,
   FTS_POSITION_REJECTION_UNMANAGED_EXPOSURE,
   FTS_POSITION_REJECTION_INTERNAL_ERROR
  };

//+------------------------------------------------------------------+
//| Break-even state.                                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_BREAK_EVEN_STATE
  {
   FTS_BREAK_EVEN_DISABLED = 0,
   FTS_BREAK_EVEN_WAITING,
   FTS_BREAK_EVEN_ELIGIBLE,
   FTS_BREAK_EVEN_REQUESTED,
   FTS_BREAK_EVEN_APPLIED,
   FTS_BREAK_EVEN_FAILED
  };

//+------------------------------------------------------------------+
//| Trailing-stop state.                                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_TRAILING_STATE
  {
   FTS_TRAILING_DISABLED = 0,
   FTS_TRAILING_WAITING,
   FTS_TRAILING_ACTIVE,
   FTS_TRAILING_REQUESTED,
   FTS_TRAILING_APPLIED,
   FTS_TRAILING_FAILED
  };

//+------------------------------------------------------------------+
//| Partial-exit state.                                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_PARTIAL_EXIT_STATE
  {
   FTS_PARTIAL_EXIT_DISABLED = 0,
   FTS_PARTIAL_EXIT_WAITING,
   FTS_PARTIAL_EXIT_ELIGIBLE,
   FTS_PARTIAL_EXIT_REQUESTED,
   FTS_PARTIAL_EXIT_APPLIED,
   FTS_PARTIAL_EXIT_FAILED,
   FTS_PARTIAL_EXIT_COMPLETED
  };

//+------------------------------------------------------------------+
//| Recovery state.                                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_RECOVERY_STATE
  {
   FTS_POSITION_RECOVERY_NONE = 0,
   FTS_POSITION_RECOVERY_SCANNING,
   FTS_POSITION_RECOVERY_NO_EXPOSURE,
   FTS_POSITION_RECOVERY_MATCHED,
   FTS_POSITION_RECOVERY_UNMATCHED,
   FTS_POSITION_RECOVERY_RECONCILIATION_REQUIRED,
   FTS_POSITION_RECOVERY_FAILED
  };

//+------------------------------------------------------------------+
//| Position event type.                                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_EVENT_TYPE
  {
   FTS_POSITION_EVENT_NONE = 0,
   FTS_POSITION_EVENT_REGISTERED,
   FTS_POSITION_EVENT_REFRESHED,
   FTS_POSITION_EVENT_BREAK_EVEN_ELIGIBLE,
   FTS_POSITION_EVENT_BREAK_EVEN_APPLIED,
   FTS_POSITION_EVENT_TRAILING_ACTIVATED,
   FTS_POSITION_EVENT_TRAILING_APPLIED,
   FTS_POSITION_EVENT_PARTIAL_EXIT_ELIGIBLE,
   FTS_POSITION_EVENT_PARTIAL_EXIT_APPLIED,
   FTS_POSITION_EVENT_FULL_CLOSE_APPLIED,
   FTS_POSITION_EVENT_STOP_LOSS_MODIFIED,
   FTS_POSITION_EVENT_TAKE_PROFIT_MODIFIED,
   FTS_POSITION_EVENT_RECOVERED,
   FTS_POSITION_EVENT_RECONCILIATION_WARNING,
   FTS_POSITION_EVENT_CLOSED,
   FTS_POSITION_EVENT_ACTION_REJECTED,
   FTS_POSITION_EVENT_ACTION_FAILED
  };

//+------------------------------------------------------------------+
//| Position close reason.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_CLOSE_REASON
  {
   FTS_POSITION_CLOSE_REASON_NONE = 0,
   FTS_POSITION_CLOSE_REASON_TAKE_PROFIT,
   FTS_POSITION_CLOSE_REASON_STOP_LOSS,
   FTS_POSITION_CLOSE_REASON_PARTIAL_TARGET,
   FTS_POSITION_CLOSE_REASON_FINAL_TARGET,
   FTS_POSITION_CLOSE_REASON_EMERGENCY_RISK,
   FTS_POSITION_CLOSE_REASON_MANUAL,
   FTS_POSITION_CLOSE_REASON_BROKER,
   FTS_POSITION_CLOSE_REASON_RECONCILIATION,
   FTS_POSITION_CLOSE_REASON_UNKNOWN
  };

//+------------------------------------------------------------------+
//| Position retry policy.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_RETRY_POLICY
  {
   FTS_POSITION_RETRY_NONE = 0,
   FTS_POSITION_RETRY_BUSY,
   FTS_POSITION_RETRY_CONNECTION,
   FTS_POSITION_RETRY_PRICE_CHANGE,
   FTS_POSITION_RETRY_TRANSIENT
  };

//+------------------------------------------------------------------+
//| One configured partial-exit level.                               |
//+------------------------------------------------------------------+
struct SFTSPositionPartialExitConfig
  {
   int    index;
   double trigger_risk_reward;
   double close_percent;

   bool   enabled;
   bool   valid;

   string error_message;

   void Reset()
     {
      index               = 0;
      trigger_risk_reward = 0.0;
      close_percent       = 0.0;
      enabled             = false;
      valid               = false;
      error_message       = "";
     }

   bool Validate(string &error_message_out)
     {
      error_message_out = "";

      if(index < 0 ||
         index >= FTS_MAX_POSITION_PARTIAL_EXITS)
        {
         error_message_out =
            "Partial-exit index is outside the supported range.";

         return(false);
        }

      if(!enabled)
         return(true);

      if(!MathIsValidNumber(trigger_risk_reward) ||
         trigger_risk_reward <= 0.0)
        {
         error_message_out =
            "Partial-exit trigger risk-reward must be positive.";

         return(false);
        }

      if(!MathIsValidNumber(close_percent) ||
         close_percent <= 0.0 ||
         close_percent > 100.0)
        {
         error_message_out =
            "Partial-exit close percentage must be within (0,100].";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Complete Position Management configuration.                      |
//+------------------------------------------------------------------+
struct SFTSPositionManagementConfig
  {
   ulong                          magic_number;

   bool                           enable_break_even;
   double                         break_even_trigger_risk_reward;
   int                            break_even_offset_points;

   bool                           enable_trailing_stop;
   double                         trailing_activation_risk_reward;
   int                            trailing_distance_points;
   int                            trailing_step_points;

   bool                           enable_partial_exits;
   SFTSPositionPartialExitConfig  partial_exits[
                                     FTS_MAX_POSITION_PARTIAL_EXITS];

   double                         minimum_remaining_volume;

   ENUM_FTS_POSITION_RETRY_POLICY retry_policy;
   uint                           maximum_retries;
   uint                           retry_delay_milliseconds;
   uint                           action_timeout_milliseconds;
   uint                           management_interval_milliseconds;

   bool                           enforce_symbol_match;
   bool                           enforce_magic_match;
   bool                           enforce_broker_stop_level;
   bool                           enforce_broker_freeze_level;
   bool                           normalize_prices;
   bool                           normalize_volume;
   bool                           reject_duplicate_registration;
   bool                           reject_duplicate_action;
   bool                           allow_full_close;
   bool                           allow_partial_close;
   bool                           allow_stop_loss_modification;
   bool                           allow_take_profit_modification;
   bool                           allow_recovery_registration;
    bool                           publish_events;
    bool                           log_successes;
    bool                           log_rejections;
    bool                           log_retries;

    // PGM-26 Phase 04 (F-008): provenance-matched volume-growth fast path.
    // When enabled, a broker-side volume increase on a managed position whose
    // increasing deal matches magic and arrives within the window after the
    // last management action is classified as expected execution-burst growth:
    // the registry adopts broker volume, the reconciliation flag is still
    // raised, but the conservative safety veto is withheld.
    bool                           allow_provenanced_volume_growth;
    int                            provenanced_growth_window_seconds;

   void SetDefaults()
     {
      magic_number =
         19000001;

      enable_break_even =
         true;

      break_even_trigger_risk_reward =
         1.0;

      break_even_offset_points =
         0;

      enable_trailing_stop =
         true;

      trailing_activation_risk_reward =
         1.5;

      trailing_distance_points =
         200;

      trailing_step_points =
         50;

      enable_partial_exits =
         true;

      for(int i = 0;
          i < FTS_MAX_POSITION_PARTIAL_EXITS;
          i++)
        {
         partial_exits[i].Reset();

         partial_exits[i].index =
            i;

         partial_exits[i].valid =
            true;
        }

      partial_exits[0].enabled =
         true;

      partial_exits[0].trigger_risk_reward =
         1.0;

      partial_exits[0].close_percent =
         40.0;

      partial_exits[1].enabled =
         true;

      partial_exits[1].trigger_risk_reward =
         2.0;

      partial_exits[1].close_percent =
         30.0;

      partial_exits[2].enabled =
         true;

      partial_exits[2].trigger_risk_reward =
         3.0;

      partial_exits[2].close_percent =
         30.0;

      minimum_remaining_volume =
         0.0;

      retry_policy =
         FTS_POSITION_RETRY_TRANSIENT;

      maximum_retries =
         FTS_DEFAULT_POSITION_RETRIES;

      retry_delay_milliseconds =
         FTS_DEFAULT_POSITION_RETRY_DELAY_MS;

      action_timeout_milliseconds =
         FTS_DEFAULT_POSITION_TIMEOUT_MS;

      management_interval_milliseconds =
         FTS_DEFAULT_POSITION_MANAGEMENT_INTERVAL_MS;

      enforce_symbol_match =
         true;

      enforce_magic_match =
         true;

      enforce_broker_stop_level =
         true;

      enforce_broker_freeze_level =
         true;

      normalize_prices =
         true;

      normalize_volume =
         true;

      reject_duplicate_registration =
         true;

      reject_duplicate_action =
         true;

      allow_full_close =
         true;

      allow_partial_close =
         true;

      allow_stop_loss_modification =
         true;

      allow_take_profit_modification =
         true;

      allow_recovery_registration =
         true;

      publish_events =
         true;

      log_successes =
          true;

      log_rejections =
          true;

      log_retries =
          true;

      allow_provenanced_volume_growth =
          true;

      provenanced_growth_window_seconds =
          60;
      }

   bool Validate(string &error_message)
     {
      error_message =
         "";

      if(magic_number == 0)
        {
         error_message =
            "Position Management magic number cannot be zero.";

         return(false);
        }

      if(enable_break_even)
        {
         if(!MathIsValidNumber(
               break_even_trigger_risk_reward) ||
            break_even_trigger_risk_reward <= 0.0)
           {
            error_message =
               "Break-even trigger risk-reward must be positive.";

            return(false);
           }

         if(break_even_offset_points < 0)
           {
            error_message =
               "Break-even offset points cannot be negative.";

            return(false);
           }
        }

      if(enable_trailing_stop)
        {
         if(!MathIsValidNumber(
               trailing_activation_risk_reward) ||
            trailing_activation_risk_reward <= 0.0)
           {
            error_message =
               "Trailing activation risk-reward must be positive.";

            return(false);
           }

         if(trailing_distance_points <= 0)
           {
            error_message =
               "Trailing distance points must be positive.";

            return(false);
           }

         if(trailing_step_points <= 0)
           {
            error_message =
               "Trailing step points must be positive.";

            return(false);
           }

         if(trailing_step_points >
            trailing_distance_points)
           {
            error_message =
               "Trailing step cannot exceed trailing distance.";

            return(false);
           }
        }

      if(enable_break_even &&
         enable_trailing_stop &&
         trailing_activation_risk_reward <
            break_even_trigger_risk_reward)
        {
         error_message =
            "Trailing activation cannot occur before break-even trigger.";

         return(false);
        }

      double total_close_percent =
         0.0;

      double previous_trigger =
         0.0;

      int enabled_count =
         0;

      for(int i = 0;
          i < FTS_MAX_POSITION_PARTIAL_EXITS;
          i++)
        {
         string level_error =
            "";

         if(!partial_exits[i].Validate(
               level_error))
           {
            error_message =
               StringFormat(
                  "Partial-exit level %d is invalid: %s",
                  i,
                  level_error);

            return(false);
           }

         if(!partial_exits[i].enabled)
            continue;

         enabled_count++;

         if(partial_exits[i].trigger_risk_reward <=
            previous_trigger+
            FTS_POSITION_NUMERIC_EPSILON)
           {
            error_message =
               "Enabled partial-exit risk-reward triggers must be strictly increasing.";

            return(false);
           }

         previous_trigger =
            partial_exits[i].trigger_risk_reward;

         total_close_percent +=
            partial_exits[i].close_percent;
        }

      if(enable_partial_exits)
        {
         if(enabled_count == 0)
           {
            error_message =
               "Partial exits are enabled but no partial-exit level is enabled.";

            return(false);
           }

         if(MathAbs(
               total_close_percent-
               100.0) >
            0.0001)
           {
            error_message =
               "Enabled partial-exit percentages must total exactly 100.";

            return(false);
           }

         if(!allow_partial_close)
           {
            error_message =
               "Partial-exit engine requires partial-close permission.";

            return(false);
           }
        }

      if(!MathIsValidNumber(
            minimum_remaining_volume) ||
         minimum_remaining_volume < 0.0)
        {
         error_message =
            "Minimum remaining volume cannot be negative.";

         return(false);
        }

      if(retry_policy <
            FTS_POSITION_RETRY_NONE ||
         retry_policy >
            FTS_POSITION_RETRY_TRANSIENT)
        {
         error_message =
            "Position retry policy is invalid.";

         return(false);
        }

      if(maximum_retries >
         FTS_MAX_POSITION_RETRIES)
        {
         error_message =
            "Maximum position retries exceed the supported limit.";

         return(false);
        }

      if(retry_policy ==
            FTS_POSITION_RETRY_NONE &&
         maximum_retries != 0)
        {
         error_message =
            "No-retry policy requires zero maximum retries.";

         return(false);
        }

      if(retry_policy !=
            FTS_POSITION_RETRY_NONE &&
         maximum_retries == 0)
        {
         error_message =
            "Enabled retry policy requires at least one retry.";

         return(false);
        }

      if(action_timeout_milliseconds == 0)
        {
         error_message =
            "Position action timeout must be positive.";

         return(false);
        }

      if(management_interval_milliseconds == 0)
        {
         error_message =
            "Position management interval must be positive.";

         return(false);
        }

      if(!enable_break_even &&
         !enable_trailing_stop &&
         !enable_partial_exits &&
         !allow_full_close &&
         !allow_stop_loss_modification &&
         !allow_take_profit_modification)
        {
         error_message =
            "At least one position-management capability must be enabled.";

         return(false);
        }

      // PGM-26 Phase 04 (F-008): the provenance-matched growth window must
      // be a positive bound when the fast path is enabled.
      if(allow_provenanced_volume_growth &&
         provenanced_growth_window_seconds <= 0)
        {
         error_message =
            "Provenanced volume-growth window must be positive when the fast path is enabled.";

         return(false);
        }

      return(true);
      }
   };

//+------------------------------------------------------------------+
//| Runtime state for one partial-exit level.                         |
//+------------------------------------------------------------------+
struct SFTSPositionPartialExitRuntime
  {
   int                         index;
   ENUM_FTS_PARTIAL_EXIT_STATE state;

   double                      trigger_risk_reward;
   double                      configured_close_percent;
   double                      requested_close_volume;
   double                      executed_close_volume;

   datetime                    eligibility_time;
   datetime                    request_time;
   datetime                    completion_time;

   bool                        triggered;
   bool                        applied;
   bool                        valid;

   string                      error_message;

   void Reset()
     {
      index =
         0;

      state =
         FTS_PARTIAL_EXIT_DISABLED;

      trigger_risk_reward =
         0.0;

      configured_close_percent =
         0.0;

      requested_close_volume =
         0.0;

      executed_close_volume =
         0.0;

      eligibility_time =
         0;

      request_time =
         0;

      completion_time =
         0;

      triggered =
         false;

      applied =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| One managed broker position.                                     |
//+------------------------------------------------------------------+
struct SFTSManagedPosition
  {
   ulong                           managed_position_id;
   ulong                           execution_record_id;
   ulong                           execution_id;
   ulong                           candidate_id;
   ulong                           risk_decision_id;

   ulong                           position_ticket;
   ulong                           opening_order_ticket;
   ulong                           opening_deal_ticket;

   string                          symbol;
   ENUM_TIMEFRAMES                 timeframe;
   ENUM_FTS_POSITION_DIRECTION     direction;
   ENUM_FTS_MANAGED_POSITION_STATE state;

   double                          initial_volume;
   double                          current_volume;
   double                          realized_closed_volume;

   double                          initial_entry_price;
   double                          current_price;
   double                          initial_stop_loss;
   double                          current_stop_loss;
   double                          current_take_profit;

   double                          initial_risk_distance_price;
   double                          current_profit_price;
   double                          current_risk_reward;

   ENUM_FTS_BREAK_EVEN_STATE       break_even_state;
   ENUM_FTS_TRAILING_STATE         trailing_state;

   SFTSPositionPartialExitRuntime  partial_exits[
                                      FTS_MAX_POSITION_PARTIAL_EXITS];

   datetime                        registration_time;
   datetime                        broker_open_time;
   datetime                        last_refresh_time;
   datetime                        last_action_time;
   datetime                        close_time;

   bool                            execution_provenance_valid;
   bool                            broker_position_present;
   bool                            recovered;
   bool                            reconciliation_required;
   bool                            active;
   bool                            closed;
   bool                            valid;

   string                          comment;
   string                          summary;
   string                          error_message;

   void Reset()
     {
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

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      direction =
         FTS_POSITION_DIRECTION_NONE;

      state =
         FTS_MANAGED_POSITION_NONE;

      initial_volume =
         0.0;

      current_volume =
         0.0;

      realized_closed_volume =
         0.0;

      initial_entry_price =
         0.0;

      current_price =
         0.0;

      initial_stop_loss =
         0.0;

      current_stop_loss =
         0.0;

      current_take_profit =
         0.0;

      initial_risk_distance_price =
         0.0;

      current_profit_price =
         0.0;

      current_risk_reward =
         0.0;

      break_even_state =
         FTS_BREAK_EVEN_DISABLED;

      trailing_state =
         FTS_TRAILING_DISABLED;

      for(int i = 0;
          i < FTS_MAX_POSITION_PARTIAL_EXITS;
          i++)
        {
         partial_exits[i].Reset();

         partial_exits[i].index =
            i;
        }

      registration_time =
         0;

      broker_open_time =
         0;

      last_refresh_time =
         0;

      last_action_time =
         0;

      close_time =
         0;

      execution_provenance_valid =
         false;

      broker_position_present =
         false;

      recovered =
         false;

      reconciliation_required =
         false;

      active =
         false;

      closed =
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
//| One proposed management action.                                  |
//+------------------------------------------------------------------+
struct SFTSPositionActionIntent
  {
   ulong                          action_id;
   ulong                          managed_position_id;
   ulong                          position_ticket;

   string                         symbol;
   ENUM_FTS_POSITION_DIRECTION   direction;
   ENUM_FTS_POSITION_ACTION_TYPE action_type;
   ENUM_FTS_POSITION_ACTION_STATE state;
   ENUM_FTS_POSITION_CLOSE_REASON close_reason;

   int                            partial_exit_index;

   double                         current_volume;
   double                         requested_close_volume;
   double                         requested_stop_loss;
   double                         requested_take_profit;
   double                         current_price;
   double                         trigger_price;
   double                         trigger_risk_reward;

   datetime                       creation_time;
   datetime                       expiration_time;

   bool                           reduces_exposure;
   bool                           improves_protection;
   bool                           duplicate_checked;
   bool                           executable;
   bool                           valid;

   string                         reason;
   string                         summary;
   string                         error_message;

   void Reset()
     {
      action_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      symbol =
         "";

      direction =
         FTS_POSITION_DIRECTION_NONE;

      action_type =
         FTS_POSITION_ACTION_NONE;

      state =
         FTS_POSITION_ACTION_STATE_NONE;

      close_reason =
         FTS_POSITION_CLOSE_REASON_NONE;

      partial_exit_index =
         -1;

      current_volume =
         0.0;

      requested_close_volume =
         0.0;

      requested_stop_loss =
         0.0;

      requested_take_profit =
         0.0;

      current_price =
         0.0;

      trigger_price =
         0.0;

      trigger_risk_reward =
         0.0;

      creation_time =
         0;

      expiration_time =
         0;

      reduces_exposure =
         false;

      improves_protection =
         false;

      duplicate_checked =
         false;

      executable =
         false;

      valid =
         false;

      reason =
         "";

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Position action rejection.                                       |
//+------------------------------------------------------------------+
struct SFTSPositionActionRejection
  {
   ENUM_FTS_POSITION_REJECTION_REASON reason;

   string                             message;

   double                             observed_value;
   double                             permitted_value;

   uint                               broker_retcode;
   int                                terminal_error;

   bool                               retryable;
   bool                               hard_veto;
   bool                               valid;

   void Reset()
     {
      reason =
         FTS_POSITION_REJECTION_NONE;

      message =
         "";

      observed_value =
         0.0;

      permitted_value =
         0.0;

      broker_retcode =
         0;

      terminal_error =
         0;

      retryable =
         false;

      hard_veto =
         false;

      valid =
         false;
     }
  };

//+------------------------------------------------------------------+
//| Broker request record for one position action.                   |
//+------------------------------------------------------------------+
struct SFTSPositionActionRequest
  {
   ulong                         action_id;
   ulong                         managed_position_id;
   ulong                         position_ticket;

   ENUM_FTS_POSITION_ACTION_TYPE action_type;

   MqlTradeRequest               request;

   double                        normalized_close_volume;
   double                        normalized_stop_loss;
   double                        normalized_take_profit;

   datetime                      build_time;

   bool                          checked;
   bool                          valid;

   string                        comment;
   string                        error_message;

   void Reset()
     {
      action_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      action_type =
         FTS_POSITION_ACTION_NONE;

      ZeroMemory(
         request);

      normalized_close_volume =
         0.0;

      normalized_stop_loss =
         0.0;

      normalized_take_profit =
         0.0;

      build_time =
         0;

      checked =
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
//| Final result of one management action.                           |
//+------------------------------------------------------------------+
struct SFTSPositionActionResult
  {
   ulong                              result_id;
   ulong                              action_id;
   ulong                              managed_position_id;
   ulong                              position_ticket;

   ENUM_FTS_POSITION_ACTION_TYPE      action_type;
   ENUM_FTS_POSITION_ACTION_STATE     state;
   ENUM_FTS_POSITION_REJECTION_REASON failure_reason;

   MqlTradeResult                     broker_result;

   uint                               broker_retcode;
   int                                terminal_error;

   double                             requested_close_volume;
   double                             executed_close_volume;
   double                             volume_before;
   double                             volume_after;

   double                             requested_stop_loss;
   double                             applied_stop_loss;
   double                             requested_take_profit;
   double                             applied_take_profit;

   uint                               attempts;
   ulong                              elapsed_microseconds;

   datetime                           request_time;
   datetime                           completion_time;

   bool                               broker_accepted;
   bool                               exposure_reduced;
   bool                               protection_improved;
   bool                               retry_exhausted;
   bool                               successful;
   bool                               valid;

   string                             broker_comment;
   string                             summary;
   string                             error_message;

   void Reset()
     {
      result_id =
         0;

      action_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      action_type =
         FTS_POSITION_ACTION_NONE;

      state =
         FTS_POSITION_ACTION_STATE_NONE;

      failure_reason =
         FTS_POSITION_REJECTION_NONE;

      ZeroMemory(
         broker_result);

      broker_retcode =
         0;

      terminal_error =
         0;

      requested_close_volume =
         0.0;

      executed_close_volume =
         0.0;

      volume_before =
         0.0;

      volume_after =
         0.0;

      requested_stop_loss =
         0.0;

      applied_stop_loss =
         0.0;

      requested_take_profit =
         0.0;

      applied_take_profit =
         0.0;

      attempts =
         0;

      elapsed_microseconds =
         0;

      request_time =
         0;

      completion_time =
         0;

      broker_accepted =
         false;

      exposure_reduced =
         false;

      protection_improved =
         false;

      retry_exhausted =
         false;

      successful =
         false;

      valid =
         false;

      broker_comment =
         "";

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Immutable archived position-action record.                       |
//+------------------------------------------------------------------+
struct SFTSPositionActionRecord
  {
   ulong                     record_id;

   SFTSManagedPosition       position_before;
   SFTSPositionActionIntent  intent;
   SFTSPositionActionRequest request;
   SFTSPositionActionResult  result;
   SFTSManagedPosition       position_after;

   datetime                  archive_time;

   bool                      duplicate_action;
   bool                      broker_state_confirmed;
   bool                      valid;

   string                    audit_summary;
   string                    error_message;

   void Reset()
     {
      record_id =
         0;

      position_before.Reset();
      intent.Reset();
      request.Reset();
      result.Reset();
      position_after.Reset();

      archive_time =
         0;

      duplicate_action =
         false;

      broker_state_confirmed =
         false;

      valid =
         false;

      audit_summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Cumulative position-management statistics.                       |
//+------------------------------------------------------------------+
struct SFTSPositionStatistics
  {
   ulong registered_positions;
   ulong recovered_positions;
   ulong active_positions;
   ulong closed_positions;

   ulong action_attempts;
   ulong successful_actions;
   ulong rejected_actions;
   ulong failed_actions;

   ulong break_even_actions;
   ulong trailing_actions;
   ulong partial_close_actions;
   ulong full_close_actions;
   ulong stop_loss_modifications;
   ulong take_profit_modifications;

   ulong duplicate_blocks;
   ulong retry_count;
   ulong retry_exhaustions;
   ulong recovery_warnings;
   ulong reconciliation_warnings;

   // PGM-26 Phase 04 (F-006): DONE_PARTIAL closes whose executed volume came
   // in under the requested volume (Option-B complete-once semantics; the
   // remainder is never re-armed, only surfaced).
   ulong under_close_actions;

   double cumulative_closed_volume;
   double cumulative_action_latency_microseconds;

   datetime initialization_time;
   datetime latest_registration_time;
   datetime latest_action_time;
   datetime latest_success_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      registered_positions =
         0;

      recovered_positions =
         0;

      active_positions =
         0;

      closed_positions =
         0;

      action_attempts =
         0;

      successful_actions =
         0;

      rejected_actions =
         0;

      failed_actions =
         0;

      break_even_actions =
         0;

      trailing_actions =
         0;

      partial_close_actions =
         0;

      full_close_actions =
         0;

      stop_loss_modifications =
         0;

      take_profit_modifications =
         0;

      duplicate_blocks =
         0;

      retry_count =
         0;

      retry_exhaustions =
         0;

      recovery_warnings =
          0;

      reconciliation_warnings =
          0;

      under_close_actions =
          0;

      cumulative_closed_volume =
         0.0;

      cumulative_action_latency_microseconds =
         0.0;

      initialization_time =
         0;

      latest_registration_time =
         0;

      latest_action_time =
         0;

      latest_success_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }

   double SuccessRatePercent()
     {
      const ulong completed =
         successful_actions+
         rejected_actions+
         failed_actions;

      if(completed == 0)
         return(0.0);

      return(
         (double)successful_actions/
         (double)completed*
         100.0);
     }

   double AverageActionLatencyMicroseconds()
     {
      const ulong completed =
         successful_actions+
         rejected_actions+
         failed_actions;

      if(completed == 0)
         return(0.0);

      return(
         cumulative_action_latency_microseconds/
         (double)completed);
     }
  };

//+------------------------------------------------------------------+
//| Public Position Management snapshot.                             |
//+------------------------------------------------------------------+
struct SFTSPositionManagementSnapshot
  {
   string                           symbol;
   ENUM_TIMEFRAMES                  timeframe;

   ENUM_FTS_POSITION_ENGINE_STATE   engine_state;
   ENUM_FTS_POSITION_RECOVERY_STATE recovery_state;

   ulong                            management_cycle;
   ulong                            managed_position_count;
   ulong                            active_position_count;
   ulong                            action_record_count;

   ulong                            latest_managed_position_id;
   ulong                            latest_position_ticket;
   ulong                            latest_action_id;

   ENUM_FTS_POSITION_ACTION_TYPE    latest_action_type;
   ENUM_FTS_POSITION_ACTION_STATE   latest_action_state;

   datetime                         initialization_time;
   datetime                         latest_management_time;

   bool                             configured;
   bool                             initialized;
   bool                             running;
   bool                             operational;
   bool                             recovery_required;
   bool                             capital_safety_warning;
   bool                             valid;

   string                           last_error;

   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      engine_state =
         FTS_POSITION_ENGINE_UNINITIALIZED;

      recovery_state =
         FTS_POSITION_RECOVERY_NONE;

      management_cycle =
         0;

      managed_position_count =
         0;

      active_position_count =
         0;

      action_record_count =
         0;

      latest_managed_position_id =
         0;

      latest_position_ticket =
         0;

      latest_action_id =
         0;

      latest_action_type =
         FTS_POSITION_ACTION_NONE;

      latest_action_state =
         FTS_POSITION_ACTION_STATE_NONE;

      initialization_time =
         0;

      latest_management_time =
         0;

      configured =
         false;

      initialized =
         false;

      running =
         false;

      operational =
         false;

      recovery_required =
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
//| Convert Position Engine state to text.                           |
//+------------------------------------------------------------------+
string FTSPositionEngineStateToString(
   const ENUM_FTS_POSITION_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_POSITION_ENGINE_UNINITIALIZED:
         return("UNINITIALIZED");

      case FTS_POSITION_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_POSITION_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_POSITION_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_POSITION_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_POSITION_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_POSITION_ENGINE_FAILED:
         return("FAILED");

      case FTS_POSITION_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert managed-position state to text.                          |
//+------------------------------------------------------------------+
string FTSManagedPositionStateToString(
   const ENUM_FTS_MANAGED_POSITION_STATE state)
  {
   switch(state)
     {
      case FTS_MANAGED_POSITION_NONE:
         return("NONE");

      case FTS_MANAGED_POSITION_REGISTERED:
         return("REGISTERED");

      case FTS_MANAGED_POSITION_ACTIVE:
         return("ACTIVE");

      case FTS_MANAGED_POSITION_BREAK_EVEN:
         return("BREAK_EVEN");

      case FTS_MANAGED_POSITION_TRAILING:
         return("TRAILING");

      case FTS_MANAGED_POSITION_PARTIALLY_CLOSED:
         return("PARTIALLY_CLOSED");

      case FTS_MANAGED_POSITION_CLOSE_PENDING:
         return("CLOSE_PENDING");

      case FTS_MANAGED_POSITION_CLOSED:
         return("CLOSED");

      case FTS_MANAGED_POSITION_RECOVERED:
         return("RECOVERED");

      case FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_MANAGED_POSITION_ERROR:
         return("ERROR");

      case FTS_MANAGED_POSITION_ARCHIVED:
         return("ARCHIVED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert position direction to text.                              |
//+------------------------------------------------------------------+
string FTSPositionDirectionToString(
   const ENUM_FTS_POSITION_DIRECTION direction)
  {
   switch(direction)
     {
      case FTS_POSITION_DIRECTION_NONE:
         return("NONE");

      case FTS_POSITION_DIRECTION_BUY:
         return("BUY");

      case FTS_POSITION_DIRECTION_SELL:
         return("SELL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert position action type to text.                            |
//+------------------------------------------------------------------+
string FTSPositionActionTypeToString(
   const ENUM_FTS_POSITION_ACTION_TYPE action_type)
  {
   switch(action_type)
     {
      case FTS_POSITION_ACTION_NONE:
         return("NONE");

      case FTS_POSITION_ACTION_REGISTER:
         return("REGISTER");

      case FTS_POSITION_ACTION_REFRESH:
         return("REFRESH");

      case FTS_POSITION_ACTION_MOVE_BREAK_EVEN:
         return("MOVE_BREAK_EVEN");

      case FTS_POSITION_ACTION_TRAIL_STOP:
         return("TRAIL_STOP");

      case FTS_POSITION_ACTION_MODIFY_STOP_LOSS:
         return("MODIFY_STOP_LOSS");

      case FTS_POSITION_ACTION_MODIFY_TAKE_PROFIT:
         return("MODIFY_TAKE_PROFIT");

      case FTS_POSITION_ACTION_MODIFY_SL_TP:
         return("MODIFY_SL_TP");

      case FTS_POSITION_ACTION_PARTIAL_CLOSE:
         return("PARTIAL_CLOSE");

      case FTS_POSITION_ACTION_FULL_CLOSE:
         return("FULL_CLOSE");

      case FTS_POSITION_ACTION_RECOVER:
         return("RECOVER");

      case FTS_POSITION_ACTION_RECONCILE:
         return("RECONCILE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert position rejection reason to text.                       |
//+------------------------------------------------------------------+
string FTSPositionRejectionReasonToString(
   const ENUM_FTS_POSITION_REJECTION_REASON reason)
  {
   switch(reason)
     {
      case FTS_POSITION_REJECTION_NONE:
         return("NONE");

      case FTS_POSITION_REJECTION_INVALID_CONFIGURATION:
         return("INVALID_CONFIGURATION");

      case FTS_POSITION_REJECTION_ENGINE_NOT_OPERATIONAL:
         return("ENGINE_NOT_OPERATIONAL");

      case FTS_POSITION_REJECTION_INVALID_EXECUTION_RECORD:
         return("INVALID_EXECUTION_RECORD");

      case FTS_POSITION_REJECTION_EXECUTION_NOT_SUCCESSFUL:
         return("EXECUTION_NOT_SUCCESSFUL");

      case FTS_POSITION_REJECTION_POSITION_TICKET_MISSING:
         return("POSITION_TICKET_MISSING");

      case FTS_POSITION_REJECTION_POSITION_NOT_FOUND:
         return("POSITION_NOT_FOUND");

      case FTS_POSITION_REJECTION_SYMBOL_MISMATCH:
         return("SYMBOL_MISMATCH");

      case FTS_POSITION_REJECTION_MAGIC_MISMATCH:
         return("MAGIC_MISMATCH");

      case FTS_POSITION_REJECTION_DIRECTION_MISMATCH:
         return("DIRECTION_MISMATCH");

      case FTS_POSITION_REJECTION_DUPLICATE_REGISTRATION:
         return("DUPLICATE_REGISTRATION");

      case FTS_POSITION_REJECTION_DUPLICATE_ACTION:
         return("DUPLICATE_ACTION");

      case FTS_POSITION_REJECTION_INVALID_POSITION:
         return("INVALID_POSITION");

      case FTS_POSITION_REJECTION_INVALID_ACTION:
         return("INVALID_ACTION");

      case FTS_POSITION_REJECTION_INVALID_VOLUME:
         return("INVALID_VOLUME");

      case FTS_POSITION_REJECTION_CLOSE_VOLUME_TOO_LARGE:
         return("CLOSE_VOLUME_TOO_LARGE");

      case FTS_POSITION_REJECTION_REMAINING_VOLUME_TOO_SMALL:
         return("REMAINING_VOLUME_TOO_SMALL");

      case FTS_POSITION_REJECTION_VOLUME_STEP_INVALID:
         return("VOLUME_STEP_INVALID");

      case FTS_POSITION_REJECTION_EXPOSURE_INCREASE:
         return("EXPOSURE_INCREASE");

      case FTS_POSITION_REJECTION_INVALID_PRICE:
         return("INVALID_PRICE");

      case FTS_POSITION_REJECTION_INVALID_STOP_LOSS:
         return("INVALID_STOP_LOSS");

      case FTS_POSITION_REJECTION_INVALID_TAKE_PROFIT:
         return("INVALID_TAKE_PROFIT");

      case FTS_POSITION_REJECTION_STOP_WORSENS_PROTECTION:
         return("STOP_WORSENS_PROTECTION");

      case FTS_POSITION_REJECTION_STOP_NOT_IMPROVED_ENOUGH:
         return("STOP_NOT_IMPROVED_ENOUGH");

      case FTS_POSITION_REJECTION_BREAK_EVEN_NOT_TRIGGERED:
         return("BREAK_EVEN_NOT_TRIGGERED");

      case FTS_POSITION_REJECTION_BREAK_EVEN_ALREADY_APPLIED:
         return("BREAK_EVEN_ALREADY_APPLIED");

      case FTS_POSITION_REJECTION_TRAILING_NOT_TRIGGERED:
         return("TRAILING_NOT_TRIGGERED");

      case FTS_POSITION_REJECTION_PARTIAL_EXIT_NOT_TRIGGERED:
         return("PARTIAL_EXIT_NOT_TRIGGERED");

      case FTS_POSITION_REJECTION_PARTIAL_EXIT_ALREADY_APPLIED:
         return("PARTIAL_EXIT_ALREADY_APPLIED");

      case FTS_POSITION_REJECTION_STOP_LEVEL_VIOLATION:
         return("STOP_LEVEL_VIOLATION");

      case FTS_POSITION_REJECTION_FREEZE_LEVEL_VIOLATION:
         return("FREEZE_LEVEL_VIOLATION");

      case FTS_POSITION_REJECTION_MARKET_CLOSED:
         return("MARKET_CLOSED");

      case FTS_POSITION_REJECTION_TRADING_DISABLED:
         return("TRADING_DISABLED");

      case FTS_POSITION_REJECTION_NO_CONNECTION:
         return("NO_CONNECTION");

      case FTS_POSITION_REJECTION_TRADE_CONTEXT_BUSY:
         return("TRADE_CONTEXT_BUSY");

      case FTS_POSITION_REJECTION_INVALID_REQUEST:
         return("INVALID_REQUEST");

      case FTS_POSITION_REJECTION_ORDER_CHECK_FAILED:
         return("ORDER_CHECK_FAILED");

      case FTS_POSITION_REJECTION_ORDER_SEND_FAILED:
         return("ORDER_SEND_FAILED");

      case FTS_POSITION_REJECTION_RETRY_EXHAUSTED:
         return("RETRY_EXHAUSTED");

      case FTS_POSITION_REJECTION_TIMEOUT:
         return("TIMEOUT");

      case FTS_POSITION_REJECTION_RECOVERY_REQUIRED:
         return("RECOVERY_REQUIRED");

      case FTS_POSITION_REJECTION_UNMANAGED_EXPOSURE:
         return("UNMANAGED_EXPOSURE");

      case FTS_POSITION_REJECTION_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert Entry direction to Position direction.                   |
//+------------------------------------------------------------------+
bool FTSResolvePositionDirection(
   const ENUM_FTS_ENTRY_DIRECTION entry_direction,
   ENUM_FTS_POSITION_DIRECTION   &position_direction,
   string                        &error_message)
  {
   position_direction =
      FTS_POSITION_DIRECTION_NONE;

   error_message =
      "";

   if(entry_direction ==
      FTS_ENTRY_BUY)
     {
      position_direction =
         FTS_POSITION_DIRECTION_BUY;

      return(true);
     }

   if(entry_direction ==
      FTS_ENTRY_SELL)
     {
      position_direction =
         FTS_POSITION_DIRECTION_SELL;

      return(true);
     }

   error_message =
      "Entry direction cannot be converted to position direction.";

   return(false);
  }

//+------------------------------------------------------------------+
//| Validate one managed position.                                   |
//+------------------------------------------------------------------+
bool FTSValidateManagedPosition(
   SFTSManagedPosition &position,
   string              &error_message)
  {
   error_message =
      "";

   if(!position.valid)
     {
      error_message =
         "Managed position is not marked valid.";

      return(false);
     }

   if(position.managed_position_id == 0 ||
      position.execution_record_id == 0 ||
      position.execution_id == 0 ||
      position.candidate_id == 0 ||
      position.risk_decision_id == 0)
     {
      error_message =
         "Managed position provenance identifiers are invalid.";

      return(false);
     }

   if(position.position_ticket == 0)
     {
      error_message =
         "Managed position broker ticket is missing.";

      return(false);
     }

   if(StringLen(
         position.symbol) == 0 ||
      !FTSIsValidTimeframe(
         position.timeframe) ||
      position.direction ==
         FTS_POSITION_DIRECTION_NONE)
     {
      error_message =
         "Managed position market context is invalid.";

      return(false);
     }

   if(position.state <=
         FTS_MANAGED_POSITION_NONE ||
      position.state >
         FTS_MANAGED_POSITION_ARCHIVED)
     {
      error_message =
         "Managed position lifecycle state is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         position.initial_volume) ||
      !MathIsValidNumber(
         position.current_volume) ||
      !MathIsValidNumber(
         position.realized_closed_volume) ||
      position.initial_volume <= 0.0 ||
      position.current_volume < 0.0 ||
      position.realized_closed_volume < 0.0)
     {
      error_message =
         "Managed position volume values are invalid.";

      return(false);
     }

   if(position.current_volume >
      position.initial_volume+
      FTS_POSITION_NUMERIC_EPSILON)
     {
      error_message =
         "Managed position current volume exceeds initial approved volume.";

      return(false);
     }

   if(position.current_volume+
      position.realized_closed_volume >
      position.initial_volume+
      0.0001)
     {
      error_message =
         "Managed position volume accounting exceeds initial volume.";

      return(false);
     }

   if(!MathIsValidNumber(
         position.initial_entry_price) ||
      !MathIsValidNumber(
         position.initial_stop_loss) ||
      !MathIsValidNumber(
         position.initial_risk_distance_price) ||
      position.initial_entry_price <= 0.0 ||
      position.initial_stop_loss <= 0.0 ||
      position.initial_risk_distance_price <= 0.0)
     {
      error_message =
         "Managed position initial price geometry is invalid.";

      return(false);
     }

   if(position.direction ==
         FTS_POSITION_DIRECTION_BUY &&
      position.initial_stop_loss >=
         position.initial_entry_price)
     {
      error_message =
         "BUY managed position initial stop must be below entry.";

      return(false);
     }

   if(position.direction ==
         FTS_POSITION_DIRECTION_SELL &&
      position.initial_stop_loss <=
         position.initial_entry_price)
     {
      error_message =
         "SELL managed position initial stop must be above entry.";

      return(false);
     }

   if(position.active &&
      position.closed)
     {
      error_message =
         "Managed position cannot be active and closed simultaneously.";

      return(false);
     }

   if(position.active &&
      (!position.broker_position_present ||
       position.current_volume <= 0.0))
     {
      error_message =
         "Active managed position lacks broker exposure.";

      return(false);
     }

   if(position.closed &&
      position.current_volume >
         FTS_POSITION_NUMERIC_EPSILON)
     {
      error_message =
         "Closed managed position retains broker volume.";

      return(false);
     }

   if(!position.execution_provenance_valid &&
      !position.recovered)
     {
      error_message =
         "Managed position lacks valid execution provenance.";

      return(false);
     }

   if(position.registration_time <= 0 ||
      position.last_refresh_time <= 0)
     {
      error_message =
         "Managed position timestamps are invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one position action intent.                             |
//+------------------------------------------------------------------+
bool FTSValidatePositionActionIntent(
   SFTSPositionActionIntent &intent,
   string                   &error_message)
  {
   error_message =
      "";

   if(!intent.valid)
     {
      error_message =
         "Position action intent is not marked valid.";

      return(false);
     }

   if(intent.action_id == 0 ||
      intent.managed_position_id == 0 ||
      intent.position_ticket == 0)
     {
      error_message =
         "Position action identifiers are invalid.";

      return(false);
     }

   if(StringLen(
         intent.symbol) == 0 ||
      intent.direction ==
         FTS_POSITION_DIRECTION_NONE)
     {
      error_message =
         "Position action market context is invalid.";

      return(false);
     }

   if(intent.action_type <=
         FTS_POSITION_ACTION_NONE ||
      intent.action_type >
         FTS_POSITION_ACTION_RECONCILE)
     {
      error_message =
         "Position action type is invalid.";

      return(false);
     }

   if(intent.state <=
         FTS_POSITION_ACTION_STATE_NONE ||
      intent.state >
         FTS_POSITION_ACTION_STATE_ARCHIVED)
     {
      error_message =
         "Position action state is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         intent.current_volume) ||
      intent.current_volume <= 0.0)
     {
      error_message =
         "Position action current volume is invalid.";

      return(false);
     }

   const bool is_close =
      intent.action_type ==
         FTS_POSITION_ACTION_PARTIAL_CLOSE ||
      intent.action_type ==
         FTS_POSITION_ACTION_FULL_CLOSE;

   const bool is_modify =
      intent.action_type ==
         FTS_POSITION_ACTION_MOVE_BREAK_EVEN ||
      intent.action_type ==
         FTS_POSITION_ACTION_TRAIL_STOP ||
      intent.action_type ==
         FTS_POSITION_ACTION_MODIFY_STOP_LOSS ||
      intent.action_type ==
         FTS_POSITION_ACTION_MODIFY_TAKE_PROFIT ||
      intent.action_type ==
         FTS_POSITION_ACTION_MODIFY_SL_TP;

   if(is_close)
     {
      if(!MathIsValidNumber(
            intent.requested_close_volume) ||
         intent.requested_close_volume <= 0.0 ||
         intent.requested_close_volume >
            intent.current_volume+
            FTS_POSITION_NUMERIC_EPSILON)
        {
         error_message =
            "Position close action volume is invalid.";

         return(false);
        }

      if(!intent.reduces_exposure)
        {
         error_message =
            "Position close action is not marked exposure-reducing.";

         return(false);
        }
     }

   if(is_modify)
     {
      if(intent.requested_stop_loss <= 0.0 &&
         intent.requested_take_profit <= 0.0)
        {
         error_message =
            "Position modification action contains no valid target.";

         return(false);
        }

      if(!intent.improves_protection &&
         intent.action_type !=
            FTS_POSITION_ACTION_MODIFY_TAKE_PROFIT)
        {
         error_message =
            "Stop-management action does not improve protection.";

         return(false);
        }
     }

   if(intent.creation_time <= 0)
     {
      error_message =
         "Position action creation time is invalid.";

      return(false);
     }

   if(intent.expiration_time > 0 &&
      intent.expiration_time <=
         intent.creation_time)
     {
      error_message =
         "Position action expiration must follow creation time.";

      return(false);
     }

   if(!intent.duplicate_checked ||
      !intent.executable)
     {
      error_message =
         "Position action has not passed duplicate and execution checks.";

      return(false);
     }

   if(StringLen(
         intent.reason) == 0)
     {
      error_message =
         "Position action reason is empty.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one position action result.                             |
//+------------------------------------------------------------------+
bool FTSValidatePositionActionResult(
   SFTSPositionActionResult &result,
   string                   &error_message)
  {
   error_message =
      "";

   if(!result.valid)
     {
      error_message =
         "Position action result is not marked valid.";

      return(false);
     }

   if(result.result_id == 0 ||
      result.action_id == 0 ||
      result.managed_position_id == 0 ||
      result.position_ticket == 0)
     {
      error_message =
         "Position action result identifiers are invalid.";

      return(false);
     }

   if(result.action_type <=
         FTS_POSITION_ACTION_NONE ||
      result.action_type >
         FTS_POSITION_ACTION_RECONCILE)
     {
      error_message =
         "Position action result type is invalid.";

      return(false);
     }

   if(result.state <=
         FTS_POSITION_ACTION_STATE_NONE ||
      result.state >
         FTS_POSITION_ACTION_STATE_ARCHIVED)
     {
      error_message =
         "Position action result state is invalid.";

      return(false);
     }

   if(result.attempts == 0 ||
      result.request_time <= 0 ||
      result.completion_time <= 0 ||
      result.completion_time <
         result.request_time)
     {
      error_message =
         "Position action result attempts or timestamps are invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.volume_before) ||
      !MathIsValidNumber(
         result.volume_after) ||
      !MathIsValidNumber(
         result.executed_close_volume) ||
      result.volume_before < 0.0 ||
      result.volume_after < 0.0 ||
      result.executed_close_volume < 0.0)
     {
      error_message =
         "Position action result volume values are invalid.";

      return(false);
     }

   if(result.volume_after >
      result.volume_before+
      FTS_POSITION_NUMERIC_EPSILON)
     {
      error_message =
         "Position action result increased exposure.";

      return(false);
     }

   if(result.successful)
     {
      if(!result.broker_accepted ||
         result.failure_reason !=
            FTS_POSITION_REJECTION_NONE ||
         result.state !=
            FTS_POSITION_ACTION_STATE_APPLIED)
        {
         error_message =
            "Successful position action result is inconsistent.";

         return(false);
        }

      if(!result.exposure_reduced &&
         !result.protection_improved &&
         result.action_type !=
            FTS_POSITION_ACTION_REGISTER &&
         result.action_type !=
            FTS_POSITION_ACTION_REFRESH &&
         result.action_type !=
            FTS_POSITION_ACTION_RECOVER &&
         result.action_type !=
            FTS_POSITION_ACTION_RECONCILE)
        {
         error_message =
            "Successful management action changed neither exposure nor protection.";

         return(false);
        }
     }
   else
     {
      if(result.failure_reason ==
            FTS_POSITION_REJECTION_NONE ||
         result.state ==
            FTS_POSITION_ACTION_STATE_APPLIED)
        {
         error_message =
            "Failed position action result lacks a valid failure state.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate cumulative statistics.                                  |
//+------------------------------------------------------------------+
bool FTSValidatePositionStatistics(
   SFTSPositionStatistics &statistics,
   string                 &error_message)
  {
   error_message =
      "";

   if(statistics.active_positions >
      statistics.registered_positions+
      statistics.recovered_positions)
     {
      error_message =
         "Active position count exceeds registered population.";

      return(false);
     }

   if(statistics.closed_positions >
      statistics.registered_positions+
      statistics.recovered_positions)
     {
      error_message =
         "Closed position count exceeds registered population.";

      return(false);
     }

   const ulong completed =
      statistics.successful_actions+
      statistics.rejected_actions+
      statistics.failed_actions;

   if(completed >
      statistics.action_attempts)
     {
      error_message =
         "Completed position actions exceed attempts.";

      return(false);
     }

   if(statistics.retry_exhaustions >
      statistics.failed_actions+
      statistics.rejected_actions)
     {
      error_message =
         "Retry exhaustion count exceeds unsuccessful actions.";

      return(false);
     }

   if(!MathIsValidNumber(
         statistics.cumulative_closed_volume) ||
      !MathIsValidNumber(
         statistics.cumulative_action_latency_microseconds) ||
      statistics.cumulative_closed_volume < 0.0 ||
      statistics.cumulative_action_latency_microseconds < 0.0)
     {
      error_message =
         "Position statistics numeric aggregates are invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate public Position Management snapshot.                    |
//+------------------------------------------------------------------+
bool FTSValidatePositionManagementSnapshot(
   SFTSPositionManagementSnapshot &snapshot,
   string                         &error_message)
  {
   error_message =
      "";

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running Position Management snapshot is not initialized.";

      return(false);
     }

   if(snapshot.operational &&
      (!snapshot.valid ||
       !snapshot.running ||
       snapshot.engine_state !=
          FTS_POSITION_ENGINE_RUNNING))
     {
      error_message =
         "Operational Position Management snapshot is inconsistent.";

      return(false);
     }

   if(snapshot.active_position_count >
      snapshot.managed_position_count)
     {
      error_message =
         "Active managed-position count exceeds total count.";

      return(false);
     }

   if(snapshot.latest_action_id == 0 &&
      (snapshot.latest_action_type !=
          FTS_POSITION_ACTION_NONE ||
       snapshot.latest_action_state !=
          FTS_POSITION_ACTION_STATE_NONE))
     {
      error_message =
         "Snapshot contains latest-action state without an action ID.";

      return(false);
     }

   if(snapshot.recovery_required &&
      !snapshot.capital_safety_warning)
     {
      error_message =
         "Recovery-required snapshot lacks capital-safety warning.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Phase 19 Part 3 constants.                                       |
//+------------------------------------------------------------------+
#define FTS_POSITION_SUMMARY_MAX_LENGTH 1024

//+------------------------------------------------------------------+
//| Immutable snapshot of one live broker position.                  |
//+------------------------------------------------------------------+
struct SFTSBrokerPositionSnapshot
  {
   ulong                       position_ticket;
   ulong                       position_identifier;

   string                      symbol;
   long                        magic_number;

   ENUM_POSITION_TYPE          position_type;
   ENUM_FTS_POSITION_DIRECTION direction;

   double                      volume;
   double                      open_price;
   double                      current_price;
   double                      stop_loss;
   double                      take_profit;
   double                      profit;
   double                      swap;

   datetime                    open_time;
   datetime                    update_time;
   datetime                    capture_time;

   bool                        selected;
   bool                        exists;
   bool                        valid;

   string                      comment;
   string                      summary;
   string                      error_message;

   //+------------------------------------------------------------------+
   //| Reset broker position snapshot.                                 |
   //+------------------------------------------------------------------+
   void Reset()
     {
      position_ticket =
         0;

      position_identifier =
         0;

      symbol =
         "";

      magic_number =
         0;

      position_type =
         POSITION_TYPE_BUY;

      direction =
         FTS_POSITION_DIRECTION_NONE;

      volume =
         0.0;

      open_price =
         0.0;

      current_price =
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

      capture_time =
         0;

      selected =
         false;

      exists =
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
//| Return a safe Position Management timestamp.                     |
//+------------------------------------------------------------------+
datetime FTSPositionSafeCurrentTime()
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
//| Resolve broker position type into project direction.             |
//+------------------------------------------------------------------+
bool FTSResolveBrokerPositionDirection(
   const ENUM_POSITION_TYPE       position_type,
   ENUM_FTS_POSITION_DIRECTION   &direction,
   string                        &error_message)
  {
   direction =
      FTS_POSITION_DIRECTION_NONE;

   error_message =
      "";

   if(position_type ==
      POSITION_TYPE_BUY)
     {
      direction =
         FTS_POSITION_DIRECTION_BUY;

      return(true);
     }

   if(position_type ==
      POSITION_TYPE_SELL)
     {
      direction =
         FTS_POSITION_DIRECTION_SELL;

      return(true);
     }

   error_message =
      "Broker position type cannot be converted to project direction.";

   return(false);
  }

//+------------------------------------------------------------------+
//| Validate one broker position snapshot.                           |
//+------------------------------------------------------------------+
bool FTSValidateBrokerPositionSnapshot(
   SFTSBrokerPositionSnapshot &snapshot,
   string                     &error_message)
  {
   error_message =
      "";

   if(!snapshot.valid)
     {
      error_message =
         "Broker position snapshot is not marked valid.";

      return(false);
     }

   if(!snapshot.selected ||
      !snapshot.exists ||
      snapshot.position_ticket == 0)
     {
      error_message =
         "Broker position snapshot does not represent a selected live position.";

      return(false);
     }

   if(StringLen(
         snapshot.symbol) == 0 ||
      snapshot.direction ==
         FTS_POSITION_DIRECTION_NONE)
     {
      error_message =
         "Broker position snapshot market context is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         snapshot.volume) ||
      !MathIsValidNumber(
         snapshot.open_price) ||
      !MathIsValidNumber(
         snapshot.current_price) ||
      !MathIsValidNumber(
         snapshot.stop_loss) ||
      !MathIsValidNumber(
         snapshot.take_profit) ||
      !MathIsValidNumber(
         snapshot.profit) ||
      !MathIsValidNumber(
         snapshot.swap))
     {
      error_message =
         "Broker position snapshot contains non-finite numeric values.";

      return(false);
     }

   if(snapshot.volume <= 0.0 ||
      snapshot.open_price <= 0.0 ||
      snapshot.current_price <= 0.0)
     {
      error_message =
         "Broker position snapshot volume or prices are invalid.";

      return(false);
     }

   if(snapshot.stop_loss > 0.0)
     {
      if(snapshot.direction ==
            FTS_POSITION_DIRECTION_BUY &&
         snapshot.stop_loss >=
            snapshot.current_price)
        {
         error_message =
            "BUY broker position stop loss must remain below current price.";

         return(false);
        }

      if(snapshot.direction ==
            FTS_POSITION_DIRECTION_SELL &&
         snapshot.stop_loss <=
            snapshot.current_price)
        {
         error_message =
            "SELL broker position stop loss must remain above current price.";

         return(false);
        }
     }

   if(snapshot.take_profit > 0.0)
     {
      if(snapshot.direction ==
            FTS_POSITION_DIRECTION_BUY &&
         snapshot.take_profit <=
            snapshot.current_price)
        {
         error_message =
            "BUY broker position take profit must remain above current price.";

         return(false);
        }

      if(snapshot.direction ==
            FTS_POSITION_DIRECTION_SELL &&
         snapshot.take_profit >=
            snapshot.current_price)
        {
         error_message =
            "SELL broker position take profit must remain below current price.";

         return(false);
        }
     }

   if(snapshot.open_time <= 0 ||
      snapshot.capture_time <= 0)
     {
      error_message =
         "Broker position snapshot timestamps are invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Live broker-position snapshot provider.                          |
//+------------------------------------------------------------------+
class CFTSBrokerPositionSnapshotProvider
  {
private:
   string m_symbol;
   ulong  m_magic_number;

   bool   m_enforce_symbol_match;
   bool   m_enforce_magic_match;
   bool   m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSBrokerPositionSnapshotProvider()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      m_enforce_symbol_match =
         true;

      m_enforce_magic_match =
         true;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize provider.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      const ulong                     magic_number,
      SFTSPositionManagementConfig   &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Broker Position Snapshot Provider is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Broker Position Snapshot Provider symbol cannot be empty.";

         return(false);
        }

      if(magic_number == 0)
        {
         error_message =
            "Broker Position Snapshot Provider magic number cannot be zero.";

         return(false);
        }

      string configuration_error =
         "";

      if(!configuration.Validate(
            configuration_error))
        {
         error_message =
            StringFormat(
               "Position Management configuration is invalid: %s",
               configuration_error);

         return(false);
        }

      ResetLastError();

      if(!SymbolSelect(
            symbol,
            true))
        {
         error_message =
            StringFormat(
               "Unable to select Position Management symbol %s. Error=%d.",
               symbol,
               GetLastError());

         return(false);
        }

      m_symbol =
         symbol;

      m_magic_number =
         magic_number;

      m_enforce_symbol_match =
         configuration.enforce_symbol_match;

      m_enforce_magic_match =
         configuration.enforce_magic_match;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Capture one broker position by ticket.                          |
   //+------------------------------------------------------------------+
   bool CaptureByTicket(
      const ulong                  position_ticket,
      SFTSBrokerPositionSnapshot  &snapshot,
      string                      &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Broker Position Snapshot Provider is not initialized.";

         snapshot.error_message =
            error_message;

         return(false);
        }

      if(position_ticket == 0)
        {
         error_message =
            "Broker position ticket cannot be zero.";

         snapshot.error_message =
            error_message;

         return(false);
        }

      ResetLastError();

      if(!PositionSelectByTicket(
            position_ticket))
        {
         error_message =
            StringFormat(
               "Broker position %I64u was not found. Error=%d.",
               position_ticket,
               GetLastError());

         snapshot.position_ticket =
            position_ticket;

         snapshot.selected =
            false;

         snapshot.exists =
            false;

         snapshot.error_message =
            error_message;

         return(false);
        }

      snapshot.position_ticket =
         (ulong)PositionGetInteger(
            POSITION_TICKET);

      snapshot.position_identifier =
         (ulong)PositionGetInteger(
            POSITION_IDENTIFIER);

      snapshot.symbol =
         PositionGetString(
            POSITION_SYMBOL);

      snapshot.magic_number =
         PositionGetInteger(
            POSITION_MAGIC);

      snapshot.position_type =
         (ENUM_POSITION_TYPE)PositionGetInteger(
            POSITION_TYPE);

      if(!FTSResolveBrokerPositionDirection(
            snapshot.position_type,
            snapshot.direction,
            error_message))
        {
         snapshot.error_message =
            error_message;

         return(false);
        }

      snapshot.volume =
         PositionGetDouble(
            POSITION_VOLUME);

      snapshot.open_price =
         PositionGetDouble(
            POSITION_PRICE_OPEN);

      snapshot.current_price =
         PositionGetDouble(
            POSITION_PRICE_CURRENT);

      snapshot.stop_loss =
         PositionGetDouble(
            POSITION_SL);

      snapshot.take_profit =
         PositionGetDouble(
            POSITION_TP);

      snapshot.profit =
         PositionGetDouble(
            POSITION_PROFIT);

      snapshot.swap =
         PositionGetDouble(
            POSITION_SWAP);

      snapshot.open_time =
         (datetime)PositionGetInteger(
            POSITION_TIME);

      snapshot.update_time =
         (datetime)PositionGetInteger(
            POSITION_TIME_UPDATE);

      snapshot.capture_time =
         FTSPositionSafeCurrentTime();

      snapshot.comment =
         PositionGetString(
            POSITION_COMMENT);

      snapshot.selected =
         true;

      snapshot.exists =
         true;

      if(m_enforce_symbol_match &&
         snapshot.symbol !=
            m_symbol)
        {
         error_message =
            StringFormat(
               "Broker position symbol %s does not match engine symbol %s.",
               snapshot.symbol,
               m_symbol);

         snapshot.error_message =
            error_message;

         return(false);
        }

      if(m_enforce_magic_match &&
         (ulong)snapshot.magic_number !=
            m_magic_number)
        {
         error_message =
            StringFormat(
               "Broker position magic %I64d does not match engine magic %I64u.",
               snapshot.magic_number,
               m_magic_number);

         snapshot.error_message =
            error_message;

         return(false);
        }

      snapshot.summary =
         StringFormat(
            "ticket=%I64u identifier=%I64u symbol=%s magic=%I64d "
            "direction=%s volume=%.8f open=%.10f current=%.10f "
            "sl=%.10f tp=%.10f profit=%.2f swap=%.2f",
            snapshot.position_ticket,
            snapshot.position_identifier,
            snapshot.symbol,
            snapshot.magic_number,
            FTSPositionDirectionToString(
               snapshot.direction),
            snapshot.volume,
            snapshot.open_price,
            snapshot.current_price,
            snapshot.stop_loss,
            snapshot.take_profit,
            snapshot.profit,
            snapshot.swap);

      snapshot.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateBrokerPositionSnapshot(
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
   //| Capture first matching broker position by symbol and magic.     |
   //+------------------------------------------------------------------+
   bool CaptureBySymbol(
      SFTSBrokerPositionSnapshot &snapshot,
      string                     &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Broker Position Snapshot Provider is not initialized.";

         snapshot.error_message =
            error_message;

         return(false);
        }

      const int total_positions =
         PositionsTotal();

      for(int index = 0;
          index < total_positions;
          index++)
        {
         const ulong ticket =
            PositionGetTicket(
               index);

         if(ticket == 0)
            continue;

         if(!PositionSelectByTicket(
               ticket))
            continue;

         const string position_symbol =
            PositionGetString(
               POSITION_SYMBOL);

         const ulong position_magic =
            (ulong)PositionGetInteger(
               POSITION_MAGIC);

         if(position_symbol !=
            m_symbol)
            continue;

         if(m_enforce_magic_match &&
            position_magic !=
               m_magic_number)
            continue;

         return(
            CaptureByTicket(
               ticket,
               snapshot,
               error_message));
        }

      error_message =
         StringFormat(
            "No matching live broker position exists for %s and magic %I64u.",
            m_symbol,
            m_magic_number);

      snapshot.error_message =
         error_message;

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Shut down provider.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      m_enforce_symbol_match =
         true;

      m_enforce_magic_match =
         true;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Execution-record to managed-position registration adapter.       |
//+------------------------------------------------------------------+
class CFTSPositionRegistrationAdapter
  {
private:
   string                       m_symbol;
   ENUM_TIMEFRAMES              m_timeframe;
   SFTSPositionManagementConfig m_config;

   ulong                        m_next_managed_position_id;
   bool                         m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPositionRegistrationAdapter()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_next_managed_position_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize adapter.                                             |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      const ENUM_TIMEFRAMES           timeframe,
      SFTSPositionManagementConfig   &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Registration Adapter is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Position Registration Adapter symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Position Registration Adapter timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_next_managed_position_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build one managed position from execution and broker state.     |
   //+------------------------------------------------------------------+
   bool Build(
      SFTSExecutionRecord         &execution_record,
      SFTSBrokerPositionSnapshot  &broker_snapshot,
      SFTSManagedPosition         &managed_position,
      string                      &error_message)
     {
      managed_position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Registration Adapter is not initialized.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      string execution_error =
         "";

      if(!FTSValidateExecutionRecord(
            execution_record,
            execution_error))
        {
         error_message =
            StringFormat(
               "Execution record is invalid for position registration: %s",
               execution_error);

         managed_position.error_message =
            error_message;

         return(false);
        }

      if(!execution_record.execution_result.successful)
        {
         error_message =
            "Only a successful execution may register a managed position.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      if(!execution_record.execution_result.filled &&
         !execution_record.execution_result.partially_filled)
        {
         error_message =
            "Pending-order placement alone cannot register a managed position.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      string snapshot_error =
         "";

      if(!FTSValidateBrokerPositionSnapshot(
            broker_snapshot,
            snapshot_error))
        {
         error_message =
            StringFormat(
               "Broker position snapshot is invalid for registration: %s",
               snapshot_error);

         managed_position.error_message =
            error_message;

         return(false);
        }

      if(execution_record.intent.symbol !=
            broker_snapshot.symbol ||
         execution_record.intent.symbol !=
            m_symbol)
        {
         error_message =
            "Execution, broker position, and Position Management symbols do not match.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      const ENUM_TIMEFRAMES execution_timeframe =
         FTSResolveTimeframe(
            execution_record.intent.timeframe);

      if(execution_timeframe !=
         m_timeframe)
        {
         error_message =
            "Execution timeframe does not match Position Management timeframe.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      ENUM_FTS_POSITION_DIRECTION execution_direction =
         FTS_POSITION_DIRECTION_NONE;

      if(!FTSResolvePositionDirection(
            execution_record.intent.direction,
            execution_direction,
            error_message))
        {
         managed_position.error_message =
            error_message;

         return(false);
        }

      if(execution_direction !=
         broker_snapshot.direction)
        {
         error_message =
            "Execution direction does not match live broker position direction.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      if(m_config.enforce_magic_match &&
         (ulong)broker_snapshot.magic_number !=
            m_config.magic_number)
        {
         error_message =
            "Live broker position magic does not match Position Management configuration.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      if(m_next_managed_position_id == 0)
        {
         error_message =
            "Managed-position identifier overflow.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      const double initial_volume =
         execution_record.execution_result.executed_volume >
            0.0 ?
         execution_record.execution_result.executed_volume :
         execution_record.execution_result.requested_volume;

      if(!MathIsValidNumber(
            initial_volume) ||
         initial_volume <= 0.0)
        {
         error_message =
            "Execution record contains no positive position volume.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      if(broker_snapshot.volume >
         initial_volume+
         FTS_POSITION_NUMERIC_EPSILON)
        {
         error_message =
            "Live broker position volume exceeds execution-authorized volume.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      const double initial_entry_price =
         execution_record.execution_result.executed_price >
            0.0 ?
         execution_record.execution_result.executed_price :
         execution_record.request_record.normalized_price;

      const double initial_stop_loss =
         execution_record.request_record.normalized_stop_loss >
            0.0 ?
         execution_record.request_record.normalized_stop_loss :
         broker_snapshot.stop_loss;

      if(!MathIsValidNumber(
            initial_entry_price) ||
         !MathIsValidNumber(
            initial_stop_loss) ||
         initial_entry_price <= 0.0 ||
         initial_stop_loss <= 0.0)
        {
         error_message =
            "Execution provenance lacks valid entry and structural stop prices.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      const double initial_risk_distance =
         MathAbs(
            initial_entry_price-
            initial_stop_loss);

      if(initial_risk_distance <=
         FTS_POSITION_NUMERIC_EPSILON)
        {
         error_message =
            "Initial position risk distance is zero or invalid.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      const datetime registration_time =
         FTSPositionSafeCurrentTime();

      if(registration_time <= 0)
        {
         error_message =
            "Unable to resolve managed-position registration time.";

         managed_position.error_message =
            error_message;

         return(false);
        }

      managed_position.managed_position_id =
         m_next_managed_position_id;

      m_next_managed_position_id++;

      managed_position.execution_record_id =
         execution_record.record_id;

      managed_position.execution_id =
         execution_record.execution_result.execution_id;

      managed_position.candidate_id =
         execution_record.intent.candidate_id;

      managed_position.risk_decision_id =
         execution_record.intent.risk_decision_id;

      managed_position.position_ticket =
         broker_snapshot.position_ticket;

      managed_position.opening_order_ticket =
         execution_record.execution_result.order_ticket;

      managed_position.opening_deal_ticket =
         execution_record.execution_result.deal_ticket;

      managed_position.symbol =
         broker_snapshot.symbol;

      managed_position.timeframe =
         execution_timeframe;

      managed_position.direction =
         broker_snapshot.direction;

      managed_position.state =
         FTS_MANAGED_POSITION_ACTIVE;

      managed_position.initial_volume =
         initial_volume;

      managed_position.current_volume =
         broker_snapshot.volume;

      managed_position.realized_closed_volume =
         MathMax(
            0.0,
            initial_volume-
            broker_snapshot.volume);

      managed_position.initial_entry_price =
         initial_entry_price;

      managed_position.current_price =
         broker_snapshot.current_price;

      managed_position.initial_stop_loss =
         initial_stop_loss;

      managed_position.current_stop_loss =
         broker_snapshot.stop_loss >
            0.0 ?
         broker_snapshot.stop_loss :
         initial_stop_loss;

      managed_position.current_take_profit =
         broker_snapshot.take_profit;

      managed_position.initial_risk_distance_price =
         initial_risk_distance;

      managed_position.current_profit_price =
         managed_position.direction ==
            FTS_POSITION_DIRECTION_BUY ?
         broker_snapshot.current_price-
            initial_entry_price :
         initial_entry_price-
            broker_snapshot.current_price;

      managed_position.current_risk_reward =
         managed_position.current_profit_price/
         initial_risk_distance;

      managed_position.break_even_state =
         m_config.enable_break_even ?
         FTS_BREAK_EVEN_WAITING :
         FTS_BREAK_EVEN_DISABLED;

      managed_position.trailing_state =
         m_config.enable_trailing_stop ?
         FTS_TRAILING_WAITING :
         FTS_TRAILING_DISABLED;

      for(int i = 0;
          i < FTS_MAX_POSITION_PARTIAL_EXITS;
          i++)
        {
         managed_position.partial_exits[i].Reset();

         managed_position.partial_exits[i].index =
            i;

         managed_position.partial_exits[i].trigger_risk_reward =
            m_config.partial_exits[i].trigger_risk_reward;

         managed_position.partial_exits[i].configured_close_percent =
            m_config.partial_exits[i].close_percent;

         managed_position.partial_exits[i].state =
            m_config.enable_partial_exits &&
            m_config.partial_exits[i].enabled ?
            FTS_PARTIAL_EXIT_WAITING :
            FTS_PARTIAL_EXIT_DISABLED;

         managed_position.partial_exits[i].valid =
            true;
        }

      managed_position.registration_time =
         registration_time;

      managed_position.broker_open_time =
         broker_snapshot.open_time;

      managed_position.last_refresh_time =
         broker_snapshot.capture_time;

      managed_position.last_action_time =
         0;

      managed_position.close_time =
         0;

      managed_position.execution_provenance_valid =
         true;

      managed_position.broker_position_present =
         true;

      managed_position.recovered =
         false;

      managed_position.reconciliation_required =
         false;

      managed_position.active =
         true;

      managed_position.closed =
         false;

      managed_position.comment =
         broker_snapshot.comment;

      managed_position.summary =
         StringFormat(
            "managed_id=%I64u execution_record=%I64u execution_id=%I64u "
            "candidate=%I64u risk_decision=%I64u ticket=%I64u symbol=%s "
            "direction=%s initial_volume=%.8f current_volume=%.8f "
            "entry=%.10f initial_sl=%.10f current_sl=%.10f tp=%.10f rr=%.4f",
            managed_position.managed_position_id,
            managed_position.execution_record_id,
            managed_position.execution_id,
            managed_position.candidate_id,
            managed_position.risk_decision_id,
            managed_position.position_ticket,
            managed_position.symbol,
            FTSPositionDirectionToString(
               managed_position.direction),
            managed_position.initial_volume,
            managed_position.current_volume,
            managed_position.initial_entry_price,
            managed_position.initial_stop_loss,
            managed_position.current_stop_loss,
            managed_position.current_take_profit,
            managed_position.current_risk_reward);

      managed_position.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateManagedPosition(
            managed_position,
            validation_error))
        {
         managed_position.valid =
            false;

         managed_position.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down adapter.                                              |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_next_managed_position_id =
         1;
      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Managed-position registry.                                       |
//+------------------------------------------------------------------+
class CFTSManagedPositionRegistry
  {
private:
   SFTSManagedPosition m_positions[];

   int                  m_position_count;
   bool                 m_initialized;

   //+------------------------------------------------------------------+
   //| Find internal index by broker ticket.                           |
   //+------------------------------------------------------------------+
   int FindIndexByTicketInternal(
      const ulong position_ticket)
     {
      if(position_ticket == 0)
         return(-1);

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid)
            continue;

         if(m_positions[i].position_ticket ==
            position_ticket)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find internal index by managed-position ID.                     |
   //+------------------------------------------------------------------+
   int FindIndexByManagedIdInternal(
      const ulong managed_position_id)
     {
      if(managed_position_id == 0)
         return(-1);

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid)
            continue;

         if(m_positions[i].managed_position_id ==
            managed_position_id)
            return(i);
        }

      return(-1);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSManagedPositionRegistry()
     {
      ArrayFree(
         m_positions);

      m_position_count =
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
            "Managed Position Registry is already initialized.";

         return(false);
        }

      ArrayFree(
         m_positions);

      m_position_count =
         0;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one managed position.                                 |
   //+------------------------------------------------------------------+
   bool Register(
      SFTSManagedPosition &position,
      string              &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Managed Position Registry is not initialized.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateManagedPosition(
            position,
            validation_error))
        {
         error_message =
            StringFormat(
               "Cannot register invalid managed position: %s",
               validation_error);

         return(false);
        }

      if(FindIndexByTicketInternal(
            position.position_ticket) >= 0)
        {
         error_message =
            StringFormat(
               "Broker position %I64u is already registered.",
               position.position_ticket);

         return(false);
        }

      if(FindIndexByManagedIdInternal(
            position.managed_position_id) >= 0)
        {
         error_message =
            StringFormat(
               "Managed-position ID %I64u is already registered.",
               position.managed_position_id);

         return(false);
        }

      if(m_position_count >=
         FTS_MAX_MANAGED_POSITIONS)
        {
         error_message =
            "Managed Position Registry reached maximum capacity.";

         return(false);
        }

      const int new_size =
         m_position_count+
         1;

      if(ArrayResize(
            m_positions,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Managed Position Registry storage.";

         return(false);
        }

      m_positions[
         m_position_count] =
         position;

      m_position_count =
         new_size;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update one managed position.                                   |
   //+------------------------------------------------------------------+
   bool Update(
      SFTSManagedPosition &position,
      string              &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Managed Position Registry is not initialized.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateManagedPosition(
            position,
            validation_error))
        {
         error_message =
            StringFormat(
               "Cannot update invalid managed position: %s",
               validation_error);

         return(false);
        }

      const int index =
         FindIndexByManagedIdInternal(
            position.managed_position_id);

      if(index < 0)
        {
         error_message =
            "Managed Position Registry cannot update an unknown managed-position ID.";

         return(false);
        }

      if(m_positions[index].position_ticket !=
         position.position_ticket)
        {
         error_message =
            "Managed-position ticket mutation is prohibited.";

         return(false);
        }

      if(position.initial_volume >
         m_positions[index].initial_volume+
         FTS_POSITION_NUMERIC_EPSILON)
        {
         error_message =
            "Managed-position update attempts to increase initial authorized volume.";

         return(false);
        }

      if(position.current_volume >
         m_positions[index].current_volume+
         FTS_POSITION_NUMERIC_EPSILON)
        {
         error_message =
            "Managed-position update attempts to increase live exposure.";

         return(false);
        }

      m_positions[index] =
         position;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find by broker ticket.                                         |
   //+------------------------------------------------------------------+
   bool FindByTicket(
      const ulong           position_ticket,
      SFTSManagedPosition  &position,
      string               &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Managed Position Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByTicketInternal(
            position_ticket);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "No managed position matches broker ticket %I64u.",
               position_ticket);

         return(false);
        }

      position =
         m_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Find by managed-position ID.                                   |
   //+------------------------------------------------------------------+
   bool FindByManagedId(
      const ulong           managed_position_id,
      SFTSManagedPosition  &position,
      string               &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Managed Position Registry is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByManagedIdInternal(
            managed_position_id);

      if(index < 0)
        {
         error_message =
            StringFormat(
               "No managed position matches ID %I64u.",
               managed_position_id);

         return(false);
        }

      position =
         m_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether registry contains broker ticket.                 |
   //+------------------------------------------------------------------+
   bool ContainsTicket(
      const ulong position_ticket)
     {
      if(!m_initialized)
         return(false);

      return(
         FindIndexByTicketInternal(
            position_ticket) >= 0);
     }

   //+------------------------------------------------------------------+
   //| Return whether execution record is registered.                  |
   //+------------------------------------------------------------------+
   bool ContainsExecutionRecord(
      const ulong execution_record_id)
     {
      if(!m_initialized ||
         execution_record_id == 0)
         return(false);

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid)
            continue;

         if(m_positions[i].execution_record_id ==
            execution_record_id)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether execution ID is registered.                      |
   //+------------------------------------------------------------------+
   bool ContainsExecutionId(
      const ulong execution_id)
     {
      if(!m_initialized ||
         execution_id == 0)
         return(false);

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid)
            continue;

         if(m_positions[i].execution_id ==
            execution_id)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Count active positions.                                        |
   //+------------------------------------------------------------------+
   int ActiveCount()
     {
      if(!m_initialized)
         return(0);

      int count =
         0;

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(m_positions[i].valid &&
            m_positions[i].active &&
            !m_positions[i].closed)
            count++;
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Copy all positions.                                            |
   //+------------------------------------------------------------------+
   bool CopyAll(
      SFTSManagedPosition &positions[],
      int                 &copied_count,
      string              &error_message)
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
            "Managed Position Registry is not initialized.";

         return(false);
        }

      if(m_position_count <= 0)
         return(true);

      if(ArrayResize(
            positions,
            m_position_count) !=
         m_position_count)
        {
         error_message =
            "Unable to allocate copied Managed Position Registry.";

         return(false);
        }

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         positions[i] =
            m_positions[i];
        }

      copied_count =
         m_position_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy active positions only.                                    |
   //+------------------------------------------------------------------+
   bool CopyActive(
      SFTSManagedPosition &positions[],
      int                 &copied_count,
      string              &error_message)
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
            "Managed Position Registry is not initialized.";

         return(false);
        }

      const int active_count =
         ActiveCount();

      if(active_count <= 0)
         return(true);

      if(ArrayResize(
            positions,
            active_count) !=
         active_count)
        {
         error_message =
            "Unable to allocate active managed-position copy.";

         return(false);
        }

      int output_index =
         0;

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid ||
            !m_positions[i].active ||
            m_positions[i].closed)
            continue;

         positions[output_index] =
            m_positions[i];

         output_index++;
        }

      copied_count =
         output_index;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down registry.                                            |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      ArrayFree(
         m_positions);

      m_position_count =
         0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return total record count.                                     |
   //+------------------------------------------------------------------+
   int PositionCount()
     {
      return(m_position_count);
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
//| Broker-state synchronizer for managed positions.                 |
//+------------------------------------------------------------------+
class CFTSPositionBrokerSynchronizer
  {
private:
   string                       m_symbol;
   SFTSPositionManagementConfig m_config;

   bool                         m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPositionBrokerSynchronizer()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize synchronizer.                                        |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      SFTSPositionManagementConfig   &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Broker Synchronizer is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Position Broker Synchronizer symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Synchronize one live broker snapshot.                           |
   //+------------------------------------------------------------------+
   bool Synchronize(
      SFTSManagedPosition        &position,
      SFTSBrokerPositionSnapshot &snapshot,
      SFTSManagedPosition        &updated_position,
      string                     &error_message)
     {
      updated_position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Broker Synchronizer is not initialized.";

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
               "Managed position is invalid for synchronization: %s",
               position_error);

         return(false);
        }

      string snapshot_error =
         "";

      if(!FTSValidateBrokerPositionSnapshot(
            snapshot,
            snapshot_error))
        {
         error_message =
            StringFormat(
               "Broker snapshot is invalid for synchronization: %s",
               snapshot_error);

         return(false);
        }

      if(position.position_ticket !=
         snapshot.position_ticket)
        {
         error_message =
            "Managed position and broker snapshot tickets do not match.";

         return(false);
        }

      if(position.symbol !=
            snapshot.symbol ||
         snapshot.symbol !=
            m_symbol)
        {
         error_message =
            "Managed position, broker snapshot, and synchronizer symbols do not match.";

         return(false);
        }

      if(position.direction !=
         snapshot.direction)
        {
         error_message =
            "Managed position direction differs from broker position direction.";

         return(false);
        }

      if(m_config.enforce_magic_match &&
         (ulong)snapshot.magic_number !=
            m_config.magic_number)
        {
         error_message =
            "Broker snapshot magic does not match Position Management configuration.";

         return(false);
        }

      if(snapshot.volume >
         position.initial_volume+
         FTS_POSITION_NUMERIC_EPSILON)
        {
         error_message =
            "Broker synchronization detected exposure above initial authorized volume.";

         return(false);
        }

      if(snapshot.volume >
         position.current_volume+
         FTS_POSITION_NUMERIC_EPSILON)
        {
         error_message =
            "Broker synchronization detected an unauthorized position-volume increase.";

         return(false);
        }

      updated_position =
         position;

      updated_position.current_volume =
         snapshot.volume;

      updated_position.realized_closed_volume =
         MathMax(
            0.0,
            updated_position.initial_volume-
            snapshot.volume);

      updated_position.current_price =
         snapshot.current_price;

      updated_position.current_stop_loss =
         snapshot.stop_loss;

      updated_position.current_take_profit =
         snapshot.take_profit;

      updated_position.current_profit_price =
         updated_position.direction ==
            FTS_POSITION_DIRECTION_BUY ?
         snapshot.current_price-
            updated_position.initial_entry_price :
         updated_position.initial_entry_price-
            snapshot.current_price;

      updated_position.current_risk_reward =
         updated_position.current_profit_price/
         updated_position.initial_risk_distance_price;

      updated_position.last_refresh_time =
         snapshot.capture_time;

      updated_position.broker_position_present =
         true;

      updated_position.active =
         snapshot.volume >
         FTS_POSITION_NUMERIC_EPSILON;

      updated_position.closed =
         !updated_position.active;

      if(updated_position.closed)
        {
         updated_position.state =
            FTS_MANAGED_POSITION_CLOSED;

         updated_position.close_time =
            snapshot.capture_time;
        }
      else
      if(updated_position.realized_closed_volume >
         FTS_POSITION_NUMERIC_EPSILON)
        {
         updated_position.state =
            FTS_MANAGED_POSITION_PARTIALLY_CLOSED;
        }
      else
      if(updated_position.trailing_state ==
         FTS_TRAILING_APPLIED)
        {
         updated_position.state =
            FTS_MANAGED_POSITION_TRAILING;
        }
      else
      if(updated_position.break_even_state ==
         FTS_BREAK_EVEN_APPLIED)
        {
         updated_position.state =
            FTS_MANAGED_POSITION_BREAK_EVEN;
        }
      else
        {
         updated_position.state =
            FTS_MANAGED_POSITION_ACTIVE;
        }

      updated_position.summary =
         StringFormat(
            "managed_id=%I64u ticket=%I64u state=%s direction=%s "
            "initial_volume=%.8f current_volume=%.8f realized_volume=%.8f "
            "entry=%.10f current=%.10f sl=%.10f tp=%.10f rr=%.4f "
            "broker_present=%s active=%s closed=%s",
            updated_position.managed_position_id,
            updated_position.position_ticket,
            FTSManagedPositionStateToString(
               updated_position.state),
            FTSPositionDirectionToString(
               updated_position.direction),
            updated_position.initial_volume,
            updated_position.current_volume,
            updated_position.realized_closed_volume,
            updated_position.initial_entry_price,
            updated_position.current_price,
            updated_position.current_stop_loss,
            updated_position.current_take_profit,
            updated_position.current_risk_reward,
            updated_position.broker_position_present ?
               "true" :
               "false",
            updated_position.active ?
               "true" :
               "false",
            updated_position.closed ?
               "true" :
               "false");

      updated_position.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateManagedPosition(
            updated_position,
            validation_error))
        {
         updated_position.valid =
            false;

         updated_position.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Mark a previously managed broker position as closed.            |
   //+------------------------------------------------------------------+
   bool MarkBrokerPositionMissing(
      SFTSManagedPosition &position,
      SFTSManagedPosition &updated_position,
      string              &error_message)
     {
      updated_position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Broker Synchronizer is not initialized.";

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
               "Managed position is invalid: %s",
               position_error);

         return(false);
        }

      const datetime current_time =
         FTSPositionSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve missing-position synchronization time.";

         return(false);
        }

      updated_position =
         position;

      updated_position.current_volume =
         0.0;

      updated_position.realized_closed_volume =
         updated_position.initial_volume;

      updated_position.broker_position_present =
         false;

      updated_position.active =
         false;

      updated_position.closed =
         true;

      updated_position.state =
         FTS_MANAGED_POSITION_CLOSED;

      updated_position.close_time =
         current_time;

      updated_position.last_refresh_time =
         current_time;

      updated_position.summary =
         StringFormat(
            "managed_id=%I64u ticket=%I64u state=CLOSED "
            "broker_position_present=false current_volume=0.0 "
            "realized_volume=%.8f",
            updated_position.managed_position_id,
            updated_position.position_ticket,
            updated_position.realized_closed_volume);
      updated_position.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateManagedPosition(
            updated_position,
            validation_error))
        {
         updated_position.valid =
            false;

         updated_position.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down synchronizer.                                         |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Registration and synchronization coordinator.                   |
//+------------------------------------------------------------------+
class CFTSPositionRegistryCoordinator
  {
private:
   CFTSBrokerPositionSnapshotProvider m_snapshot_provider;
   CFTSPositionRegistrationAdapter    m_registration_adapter;
   CFTSManagedPositionRegistry        m_registry;
   CFTSPositionBrokerSynchronizer     m_synchronizer;

   SFTSPositionManagementConfig       m_config;

   string                             m_symbol;
   ENUM_TIMEFRAMES                    m_timeframe;

   bool                               m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPositionRegistryCoordinator()
     {
      m_config.SetDefaults();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize coordinator.                                         |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      const ENUM_TIMEFRAMES           timeframe,
      SFTSPositionManagementConfig   &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Registry Coordinator is already initialized.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(!m_snapshot_provider.Initialize(
            symbol,
            configuration.magic_number,
            configuration,
            error_message))
         return(false);

      if(!m_registration_adapter.Initialize(
            symbol,
            timeframe,
            configuration,
            error_message))
        {
         m_snapshot_provider.Shutdown();

         return(false);
        }

      if(!m_registry.Initialize(
            error_message))
        {
         m_registration_adapter.Shutdown();
         m_snapshot_provider.Shutdown();

         return(false);
        }

      if(!m_synchronizer.Initialize(
            symbol,
            configuration,
            error_message))
        {
         m_registry.Shutdown();
         m_registration_adapter.Shutdown();
         m_snapshot_provider.Shutdown();

         return(false);
        }

      m_config =
         configuration;

      m_symbol =
         symbol;

      m_timeframe =
         FTSResolveTimeframe(
            timeframe);

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one successful execution.                              |
   //+------------------------------------------------------------------+
   bool RegisterExecution(
      SFTSExecutionRecord &execution_record,
      SFTSManagedPosition &managed_position,
      string              &error_message)
     {
      managed_position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Registry Coordinator is not initialized.";

         return(false);
        }

      if(m_config.reject_duplicate_registration)
        {
         if(m_registry.ContainsExecutionRecord(
               execution_record.record_id) ||
            m_registry.ContainsExecutionId(
               execution_record.execution_result.execution_id))
           {
            error_message =
               "Execution record or execution ID is already registered.";

            return(false);
           }
        }

      const ulong position_ticket =
         execution_record.execution_result.position_ticket;

      if(position_ticket == 0)
        {
         error_message =
            "Execution result does not contain a reconciled broker position ticket.";

         return(false);
        }

      SFTSBrokerPositionSnapshot snapshot;
      snapshot.Reset();

      if(!m_snapshot_provider.CaptureByTicket(
            position_ticket,
            snapshot,
            error_message))
         return(false);

      if(m_config.reject_duplicate_registration &&
         m_registry.ContainsTicket(
            snapshot.position_ticket))
        {
         error_message =
            "Live broker position is already registered.";

         return(false);
        }

      if(!m_registration_adapter.Build(
            execution_record,
            snapshot,
            managed_position,
            error_message))
         return(false);

      if(!m_registry.Register(
            managed_position,
            error_message))
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh one managed position by ticket.                         |
   //+------------------------------------------------------------------+
   bool RefreshByTicket(
      const ulong           position_ticket,
      SFTSManagedPosition  &updated_position,
      string               &error_message)
     {
      updated_position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Registry Coordinator is not initialized.";

         return(false);
        }

      SFTSManagedPosition current_position;
      current_position.Reset();

      if(!m_registry.FindByTicket(
            position_ticket,
            current_position,
            error_message))
         return(false);

      SFTSBrokerPositionSnapshot snapshot;
      snapshot.Reset();

      string snapshot_error =
         "";

      if(!m_snapshot_provider.CaptureByTicket(
            position_ticket,
            snapshot,
            snapshot_error))
        {
         if(snapshot.exists)
           {
            error_message =
               snapshot_error;

            return(false);
           }

         if(!m_synchronizer.MarkBrokerPositionMissing(
               current_position,
               updated_position,
               error_message))
            return(false);
        }
      else
        {
         if(!m_synchronizer.Synchronize(
               current_position,
               snapshot,
               updated_position,
               error_message))
            return(false);
        }

      if(!m_registry.Update(
            updated_position,
            error_message))
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Refresh all active managed positions.                           |
   //+------------------------------------------------------------------+
   bool RefreshAll(
      SFTSManagedPosition &updated_positions[],
      int                 &updated_count,
      string              &error_message)
     {
      ArrayFree(
         updated_positions);

      updated_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Registry Coordinator is not initialized.";

         return(false);
        }

      SFTSManagedPosition active_positions[];

      int active_count =
         0;

      if(!m_registry.CopyActive(
            active_positions,
            active_count,
            error_message))
         return(false);

      if(active_count <= 0)
         return(true);

      if(ArrayResize(
            updated_positions,
            active_count) !=
         active_count)
        {
         ArrayFree(
            active_positions);

         error_message =
            "Unable to allocate refreshed managed-position array.";

         return(false);
        }

      for(int i = 0;
          i < active_count;
          i++)
        {
         SFTSManagedPosition refreshed;
         refreshed.Reset();

         if(!RefreshByTicket(
               active_positions[i].position_ticket,
               refreshed,
               error_message))
           {
            ArrayFree(
               active_positions);

            ArrayFree(
               updated_positions);

            updated_count =
               0;

            return(false);
           }

         updated_positions[i] =
            refreshed;

         updated_count++;
        }

      ArrayFree(
         active_positions);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return one managed position.                                    |
   //+------------------------------------------------------------------+
   bool GetByTicket(
      const ulong           position_ticket,
      SFTSManagedPosition  &position,
      string               &error_message)
     {
      return(
         m_registry.FindByTicket(
            position_ticket,
            position,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return one managed position by internal ID.                     |
   //+------------------------------------------------------------------+
   bool GetByManagedId(
      const ulong           managed_position_id,
      SFTSManagedPosition  &position,
      string               &error_message)
     {
      return(
         m_registry.FindByManagedId(
            managed_position_id,
            position,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy all managed positions.                                     |
   //+------------------------------------------------------------------+
   bool CopyAll(
      SFTSManagedPosition &positions[],
      int                 &copied_count,
      string              &error_message)
     {
      return(
         m_registry.CopyAll(
            positions,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return total position count.                                    |
   //+------------------------------------------------------------------+
   int PositionCount()
     {
      return(
         m_registry.PositionCount());
     }

   //+------------------------------------------------------------------+
   //| Return active position count.                                   |
   //+------------------------------------------------------------------+
   int ActiveCount()
     {
      return(
         m_registry.ActiveCount());
     }

   //+------------------------------------------------------------------+
   //| Shut down coordinator.                                          |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_synchronizer.Shutdown();
      m_registry.Shutdown();
      m_registration_adapter.Shutdown();
      m_snapshot_provider.Shutdown();

      m_config.SetDefaults();

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Phase 19 Part 4 - State Machine and Rule Evaluators              |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Return current favorable price movement from original entry.     |
//+------------------------------------------------------------------+
double FTSPositionFavorableMovePrice(
   SFTSManagedPosition &position)
  {
   if(position.direction ==
      FTS_POSITION_DIRECTION_BUY)
     {
      return(
         position.current_price-
         position.initial_entry_price);
     }

   if(position.direction ==
      FTS_POSITION_DIRECTION_SELL)
     {
      return(
         position.initial_entry_price-
         position.current_price);
     }

   return(0.0);
  }

//+------------------------------------------------------------------+
//| Return current risk-reward using immutable initial risk.         |
//+------------------------------------------------------------------+
double FTSPositionCurrentRiskReward(
   SFTSManagedPosition &position)
  {
   if(!MathIsValidNumber(
         position.initial_risk_distance_price) ||
      position.initial_risk_distance_price <=
         FTS_POSITION_NUMERIC_EPSILON)
     {
      return(0.0);
     }

   return(
      FTSPositionFavorableMovePrice(
         position)/
      position.initial_risk_distance_price);
  }

//+------------------------------------------------------------------+
//| Return whether proposed stop improves current protection.        |
//+------------------------------------------------------------------+
bool FTSPositionStopImprovesProtection(
   const ENUM_FTS_POSITION_DIRECTION direction,
   const double                      current_stop_loss,
   const double                      proposed_stop_loss)
  {
   if(!MathIsValidNumber(
         proposed_stop_loss) ||
      proposed_stop_loss <= 0.0)
     {
      return(false);
     }

   if(current_stop_loss <= 0.0)
      return(true);

   if(direction ==
      FTS_POSITION_DIRECTION_BUY)
     {
      return(
         proposed_stop_loss >
         current_stop_loss+
         FTS_POSITION_NUMERIC_EPSILON);
     }

   if(direction ==
      FTS_POSITION_DIRECTION_SELL)
     {
      return(
         proposed_stop_loss <
         current_stop_loss-
         FTS_POSITION_NUMERIC_EPSILON);
     }

   return(false);
  }

//+------------------------------------------------------------------+
//| Return stop improvement measured in symbol points.               |
//+------------------------------------------------------------------+
double FTSPositionStopImprovementPoints(
   const double current_stop_loss,
   const double proposed_stop_loss,
   const double point)
  {
   if(!MathIsValidNumber(
         current_stop_loss) ||
      !MathIsValidNumber(
         proposed_stop_loss) ||
      !MathIsValidNumber(
         point) ||
      point <= 0.0)
     {
      return(0.0);
     }

   return(
      MathAbs(
         proposed_stop_loss-
         current_stop_loss)/
      point);
  }

//+------------------------------------------------------------------+
//| Resolve decimal precision required by a volume increment.        |
//+------------------------------------------------------------------+
int FTSPositionVolumeDigits(
   const double volume_step)
  {
   if(!MathIsValidNumber(
         volume_step) ||
      volume_step <= 0.0)
     {
      return(0);
     }

   int digits =
      0;

   double scaled_step =
      volume_step;

   while(digits < 8 &&
         MathAbs(
            scaled_step-
            MathRound(
               scaled_step)) >
         FTS_POSITION_NUMERIC_EPSILON)
     {
      scaled_step *=
         10.0;

      digits++;
     }

   return(digits);
  }

//+------------------------------------------------------------------+
//| Normalize volume downward using broker step.                     |
//+------------------------------------------------------------------+
double FTSPositionNormalizeVolumeDown(
   const double volume,
   const double volume_step)
  {
   if(!MathIsValidNumber(
         volume) ||
      !MathIsValidNumber(
         volume_step) ||
      volume <= 0.0 ||
      volume_step <= 0.0)
     {
      return(0.0);
     }

   const double step_count =
      MathFloor(
         (volume+
          FTS_POSITION_NUMERIC_EPSILON)/
         volume_step);

   const double normalized_volume =
      step_count*
      volume_step;

   return(
      NormalizeDouble(
         normalized_volume,
         FTSPositionVolumeDigits(
            volume_step)));
  }

//+------------------------------------------------------------------+
//| Return whether volume is aligned to broker step.                 |
//+------------------------------------------------------------------+
bool FTSPositionVolumeIsAligned(
   const double volume,
   const double volume_step)
  {
   if(!MathIsValidNumber(
         volume) ||
      !MathIsValidNumber(
         volume_step) ||
      volume < 0.0 ||
      volume_step <= 0.0)
     {
      return(false);
     }

   const double normalized =
      FTSPositionNormalizeVolumeDown(
         volume,
         volume_step);

   return(
      MathAbs(
         normalized-
         volume) <=
      FTS_POSITION_NUMERIC_EPSILON);
  }

//+------------------------------------------------------------------+
//| Managed-position lifecycle state machine.                        |
//+------------------------------------------------------------------+
class CFTSPositionStateMachine
  {
private:
   bool m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPositionStateMachine()
     {
      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize state machine.                                       |
   //+------------------------------------------------------------------+
   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position State Machine is already initialized.";

         return(false);
        }

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve authoritative managed-position state.                   |
   //+------------------------------------------------------------------+
   bool Resolve(
      SFTSManagedPosition             &position,
      ENUM_FTS_MANAGED_POSITION_STATE &resolved_state,
      string                          &error_message)
     {
      resolved_state =
         FTS_MANAGED_POSITION_NONE;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position State Machine is not initialized.";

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
               "Position State Machine received invalid position: %s",
               position_error);

         return(false);
        }

      if(position.reconciliation_required)
        {
         resolved_state =
            FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED;

         return(true);
        }

      if(position.closed ||
         position.current_volume <=
            FTS_POSITION_NUMERIC_EPSILON ||
         !position.broker_position_present)
        {
         resolved_state =
            FTS_MANAGED_POSITION_CLOSED;

         return(true);
        }

      if(position.trailing_state ==
            FTS_TRAILING_APPLIED ||
         position.trailing_state ==
            FTS_TRAILING_ACTIVE ||
         position.trailing_state ==
            FTS_TRAILING_REQUESTED)
        {
         resolved_state =
            FTS_MANAGED_POSITION_TRAILING;

         return(true);
        }

      if(position.break_even_state ==
            FTS_BREAK_EVEN_APPLIED ||
         position.break_even_state ==
            FTS_BREAK_EVEN_REQUESTED)
        {
         resolved_state =
            FTS_MANAGED_POSITION_BREAK_EVEN;

         return(true);
        }

      bool partial_exit_applied =
         false;

      for(int i = 0;
          i < FTS_MAX_POSITION_PARTIAL_EXITS;
          i++)
        {
         if(position.partial_exits[i].applied ||
            position.partial_exits[i].state ==
               FTS_PARTIAL_EXIT_APPLIED ||
            position.partial_exits[i].state ==
               FTS_PARTIAL_EXIT_COMPLETED)
           {
            partial_exit_applied =
               true;

            break;
           }
        }

      if(partial_exit_applied ||
         position.realized_closed_volume >
            FTS_POSITION_NUMERIC_EPSILON)
        {
         resolved_state =
            FTS_MANAGED_POSITION_PARTIALLY_CLOSED;

         return(true);
        }

      resolved_state =
         FTS_MANAGED_POSITION_ACTIVE;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Apply authoritative state to managed position.                  |
   //+------------------------------------------------------------------+
   bool Apply(
      SFTSManagedPosition &position,
      string              &error_message)
     {
      error_message =
         "";

      ENUM_FTS_MANAGED_POSITION_STATE resolved_state =
         FTS_MANAGED_POSITION_NONE;

      if(!Resolve(
            position,
            resolved_state,
            error_message))
         return(false);

      position.state =
         resolved_state;

      position.closed =
         resolved_state ==
         FTS_MANAGED_POSITION_CLOSED;

      position.active =
         !position.closed &&
         resolved_state !=
            FTS_MANAGED_POSITION_ARCHIVED &&
         resolved_state !=
            FTS_MANAGED_POSITION_ERROR;

      if(position.closed &&
         position.close_time <= 0)
        {
         position.close_time =
            FTSPositionSafeCurrentTime();
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down state machine.                                        |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Break-even eligibility and intent engine.                        |
//+------------------------------------------------------------------+
class CFTSBreakEvenEngine
  {
private:
   string                       m_symbol;
   SFTSPositionManagementConfig m_config;

   ulong                        m_next_action_id;
   bool                         m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSBreakEvenEngine()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_next_action_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize Break-Even Engine.                                   |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                   symbol,
      SFTSPositionManagementConfig  &configuration,
      string                        &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Break-Even Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Break-Even Engine symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_next_action_id =
         1;

      m_initialized =
         true;

      return(true);
     }
   //+------------------------------------------------------------------+
   //| Evaluate one managed position for break-even.                   |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSManagedPosition         &position,
      const double                 point,
      SFTSPositionActionIntent    &intent,
      SFTSPositionActionRejection &rejection,
      string                      &error_message)
     {
      intent.Reset();
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Break-Even Engine is not initialized.";

         return(false);
        }

      if(!m_config.enable_break_even)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_BREAK_EVEN_NOT_TRIGGERED;

         rejection.message =
            "Break-even management is disabled.";

         rejection.retryable =
            false;

         rejection.hard_veto =
            false;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      string position_error =
         "";

      if(!FTSValidateManagedPosition(
            position,
            position_error))
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_POSITION;

         rejection.message =
            StringFormat(
               "Break-even evaluation received invalid position: %s",
               position_error);

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.symbol !=
         m_symbol)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_SYMBOL_MISMATCH;

         rejection.message =
            "Managed position symbol does not match Break-Even Engine symbol.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.reconciliation_required)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_RECOVERY_REQUIRED;

         rejection.message =
            "Break-even action is blocked while reconciliation is required.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!position.active ||
         position.closed ||
         !position.broker_position_present)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_POSITION_NOT_FOUND;

         rejection.message =
            "Break-even action requires an active broker position.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.break_even_state ==
            FTS_BREAK_EVEN_APPLIED ||
         position.break_even_state ==
            FTS_BREAK_EVEN_REQUESTED)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_BREAK_EVEN_ALREADY_APPLIED;

         rejection.message =
            "Break-even was already requested or applied.";

         rejection.hard_veto =
            false;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      const double current_rr =
         FTSPositionCurrentRiskReward(
            position);

      if(current_rr+
         FTS_POSITION_NUMERIC_EPSILON <
         m_config.break_even_trigger_risk_reward)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_BREAK_EVEN_NOT_TRIGGERED;

         rejection.message =
            StringFormat(
               "Break-even trigger not reached. Current RR=%.4f required RR=%.4f.",
               current_rr,
               m_config.break_even_trigger_risk_reward);

         rejection.observed_value =
            current_rr;

         rejection.permitted_value =
            m_config.break_even_trigger_risk_reward;

         rejection.hard_veto =
            false;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!MathIsValidNumber(
            point) ||
         point <= 0.0)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_PRICE;

         rejection.message =
            "Break-even evaluation requires a positive symbol point.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      const double offset_price =
         (double)m_config.break_even_offset_points*
         point;

      double proposed_stop_loss =
         position.initial_entry_price;

      if(position.direction ==
         FTS_POSITION_DIRECTION_BUY)
        {
         proposed_stop_loss +=
            offset_price;
        }
      else
      if(position.direction ==
         FTS_POSITION_DIRECTION_SELL)
        {
         proposed_stop_loss -=
            offset_price;
        }
      else
        {
         rejection.reason =
            FTS_POSITION_REJECTION_DIRECTION_MISMATCH;

         rejection.message =
            "Break-even position direction is invalid.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!FTSPositionStopImprovesProtection(
            position.direction,
            position.current_stop_loss,
            proposed_stop_loss))
        {
         rejection.reason =
            FTS_POSITION_REJECTION_STOP_WORSENS_PROTECTION;

         rejection.message =
            "Break-even stop does not improve current protection.";

         rejection.observed_value =
            proposed_stop_loss;

         rejection.permitted_value =
            position.current_stop_loss;

         rejection.hard_veto =
            false;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.direction ==
            FTS_POSITION_DIRECTION_BUY &&
         proposed_stop_loss >=
            position.current_price)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_STOP_LOSS;

         rejection.message =
            "BUY break-even stop must remain below current price.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.direction ==
            FTS_POSITION_DIRECTION_SELL &&
         proposed_stop_loss <=
            position.current_price)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_STOP_LOSS;

         rejection.message =
            "SELL break-even stop must remain above current price.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(m_next_action_id == 0)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INTERNAL_ERROR;

         rejection.message =
            "Break-even action identifier overflow.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      const datetime current_time =
         FTSPositionSafeCurrentTime();

      if(current_time <= 0)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INTERNAL_ERROR;

         rejection.message =
            "Unable to resolve break-even action time.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      intent.action_id =
         m_next_action_id;

      m_next_action_id++;

      intent.managed_position_id =
         position.managed_position_id;

      intent.position_ticket =
         position.position_ticket;

      intent.symbol =
         position.symbol;

      intent.direction =
         position.direction;

      intent.action_type =
         FTS_POSITION_ACTION_MOVE_BREAK_EVEN;

      intent.state =
         FTS_POSITION_ACTION_STATE_VALIDATED;

      intent.close_reason =
         FTS_POSITION_CLOSE_REASON_NONE;

      intent.partial_exit_index =
         -1;

      intent.current_volume =
         position.current_volume;

      intent.requested_close_volume =
         0.0;

      intent.requested_stop_loss =
         proposed_stop_loss;

      intent.requested_take_profit =
         position.current_take_profit;

      intent.current_price =
         position.current_price;

      intent.trigger_price =
         position.current_price;

      intent.trigger_risk_reward =
         current_rr;

      intent.creation_time =
         current_time;

      intent.expiration_time =
         current_time+
         (datetime)MathMax(
            1,
            (int)(m_config.action_timeout_milliseconds/
                  1000));

      intent.reduces_exposure =
         false;

      intent.improves_protection =
         true;

      intent.duplicate_checked =
         true;

      intent.executable =
         true;

      intent.reason =
         StringFormat(
            "Break-even eligible at %.4fR; proposed SL %.10f.",
            current_rr,
            proposed_stop_loss);

      intent.summary =
         StringFormat(
            "action_id=%I64u managed_id=%I64u ticket=%I64u "
            "type=MOVE_BREAK_EVEN direction=%s current_rr=%.4f "
            "current_sl=%.10f proposed_sl=%.10f",
            intent.action_id,
            intent.managed_position_id,
            intent.position_ticket,
            FTSPositionDirectionToString(
               intent.direction),
            current_rr,
            position.current_stop_loss,
            proposed_stop_loss);

      intent.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidatePositionActionIntent(
            intent,
            validation_error))
        {
         intent.valid =
            false;

         intent.executable =
            false;

         intent.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down Break-Even Engine.                                    |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_next_action_id =
         1;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Trailing-stop eligibility and intent engine.                     |
//+------------------------------------------------------------------+
class CFTSTrailingStopEngine
  {
private:
   string                       m_symbol;
   SFTSPositionManagementConfig m_config;

   ulong                        m_next_action_id;
   bool                         m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSTrailingStopEngine()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_next_action_id =
         1000000;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize Trailing Stop Engine.                                |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                   symbol,
      SFTSPositionManagementConfig  &configuration,
      string                        &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Trailing Stop Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Trailing Stop Engine symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_next_action_id =
         1000000;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate one managed position for trailing stop.                |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSManagedPosition         &position,
      const double                 point,
      SFTSPositionActionIntent    &intent,
      SFTSPositionActionRejection &rejection,
      string                      &error_message)
     {
      intent.Reset();
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Trailing Stop Engine is not initialized.";

         return(false);
        }

      if(!m_config.enable_trailing_stop)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_TRAILING_NOT_TRIGGERED;

         rejection.message =
            "Trailing-stop management is disabled.";

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      string position_error =
         "";

      if(!FTSValidateManagedPosition(
            position,
            position_error))
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_POSITION;

         rejection.message =
            StringFormat(
               "Trailing evaluation received invalid position: %s",
               position_error);

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.symbol !=
         m_symbol)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_SYMBOL_MISMATCH;

         rejection.message =
            "Managed position symbol does not match Trailing Stop Engine symbol.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.reconciliation_required)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_RECOVERY_REQUIRED;

         rejection.message =
            "Trailing action is blocked while reconciliation is required.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!position.active ||
         position.closed ||
         !position.broker_position_present)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_POSITION_NOT_FOUND;

         rejection.message =
            "Trailing action requires an active broker position.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      const double current_rr =
         FTSPositionCurrentRiskReward(
            position);

      if(current_rr+
         FTS_POSITION_NUMERIC_EPSILON <
         m_config.trailing_activation_risk_reward)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_TRAILING_NOT_TRIGGERED;

         rejection.message =
            StringFormat(
               "Trailing activation not reached. Current RR=%.4f required RR=%.4f.",
               current_rr,
               m_config.trailing_activation_risk_reward);

         rejection.observed_value =
            current_rr;

         rejection.permitted_value =
            m_config.trailing_activation_risk_reward;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!MathIsValidNumber(
            point) ||
         point <= 0.0)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_PRICE;

         rejection.message =
            "Trailing evaluation requires a positive symbol point.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      const double trailing_distance_price =
         (double)m_config.trailing_distance_points*
         point;

      double proposed_stop_loss =
         0.0;

      if(position.direction ==
         FTS_POSITION_DIRECTION_BUY)
        {
         proposed_stop_loss =
            position.current_price-
            trailing_distance_price;
        }
      else
      if(position.direction ==
         FTS_POSITION_DIRECTION_SELL)
        {
         proposed_stop_loss =
            position.current_price+
            trailing_distance_price;
        }
      else
        {
         rejection.reason =
            FTS_POSITION_REJECTION_DIRECTION_MISMATCH;

         rejection.message =
            "Trailing position direction is invalid.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!FTSPositionStopImprovesProtection(
            position.direction,
            position.current_stop_loss,
            proposed_stop_loss))
        {
         rejection.reason =
            FTS_POSITION_REJECTION_STOP_WORSENS_PROTECTION;

         rejection.message =
            "Trailing stop does not improve current protection.";

         rejection.observed_value =
            proposed_stop_loss;

         rejection.permitted_value =
            position.current_stop_loss;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      const double improvement_points =
         FTSPositionStopImprovementPoints(
            position.current_stop_loss,
            proposed_stop_loss,
            point);

      if(position.current_stop_loss > 0.0 &&
         improvement_points+
         FTS_POSITION_NUMERIC_EPSILON <
         (double)m_config.trailing_step_points)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_STOP_NOT_IMPROVED_ENOUGH;

         rejection.message =
            StringFormat(
               "Trailing improvement %.2f points is below required step %d.",
               improvement_points,
               m_config.trailing_step_points);

         rejection.observed_value =
            improvement_points;

         rejection.permitted_value =
            (double)m_config.trailing_step_points;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.direction ==
            FTS_POSITION_DIRECTION_BUY &&
         proposed_stop_loss >=
            position.current_price)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_STOP_LOSS;

         rejection.message =
            "BUY trailing stop must remain below current price.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.direction ==
            FTS_POSITION_DIRECTION_SELL &&
         proposed_stop_loss <=
            position.current_price)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_STOP_LOSS;

         rejection.message =
            "SELL trailing stop must remain above current price.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(m_next_action_id == 0)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INTERNAL_ERROR;

         rejection.message =
            "Trailing action identifier overflow.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      const datetime current_time =
         FTSPositionSafeCurrentTime();

      if(current_time <= 0)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INTERNAL_ERROR;

         rejection.message =
            "Unable to resolve trailing action time.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      intent.action_id =
         m_next_action_id;

      m_next_action_id++;

      intent.managed_position_id =
         position.managed_position_id;

      intent.position_ticket =
         position.position_ticket;

      intent.symbol =
         position.symbol;

      intent.direction =
         position.direction;

      intent.action_type =
         FTS_POSITION_ACTION_TRAIL_STOP;

      intent.state =
         FTS_POSITION_ACTION_STATE_VALIDATED;

      intent.close_reason =
         FTS_POSITION_CLOSE_REASON_NONE;

      intent.partial_exit_index =
         -1;

      intent.current_volume =
         position.current_volume;

      intent.requested_close_volume =
         0.0;

      intent.requested_stop_loss =
         proposed_stop_loss;

      intent.requested_take_profit =
         position.current_take_profit;

      intent.current_price =
         position.current_price;

      intent.trigger_price =
         position.current_price;

      intent.trigger_risk_reward =
         current_rr;

      intent.creation_time =
         current_time;

      intent.expiration_time =
         current_time+
         (datetime)MathMax(
            1,
            (int)(m_config.action_timeout_milliseconds/
                  1000));

      intent.reduces_exposure =
         false;

      intent.improves_protection =
         true;

      intent.duplicate_checked =
         true;

      intent.executable =
         true;

      intent.reason =
         StringFormat(
            "Trailing stop eligible at %.4fR; proposed SL %.10f.",
            current_rr,
            proposed_stop_loss);

      intent.summary =
         StringFormat(
            "action_id=%I64u managed_id=%I64u ticket=%I64u "
            "type=TRAIL_STOP direction=%s current_rr=%.4f "
            "current_sl=%.10f proposed_sl=%.10f improvement_points=%.2f",
            intent.action_id,
            intent.managed_position_id,
            intent.position_ticket,
            FTSPositionDirectionToString(
               intent.direction),
            current_rr,
            position.current_stop_loss,
            proposed_stop_loss,
            improvement_points);

      intent.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidatePositionActionIntent(
            intent,
            validation_error))
        {
         intent.valid =
            false;

         intent.executable =
            false;

         intent.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down Trailing Stop Engine.                                 |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_next_action_id =
         1000000;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Partial-exit eligibility and intent engine.                      |
//+------------------------------------------------------------------+
class CFTSPartialExitEngine
  {
private:
   string                       m_symbol;
   SFTSPositionManagementConfig m_config;

   ulong                        m_next_action_id;
   bool                         m_initialized;

   //+------------------------------------------------------------------+
   //| Find first sequential eligible partial-exit level.              |
   //+------------------------------------------------------------------+
   bool ResolveEligibleIndex(
      SFTSManagedPosition &position,
      int                 &eligible_index)
     {
      eligible_index =
         -1;

      const double current_rr =
         FTSPositionCurrentRiskReward(
            position);

      for(int i = 0;
          i < FTS_MAX_POSITION_PARTIAL_EXITS;
          i++)
        {
         if(!m_config.partial_exits[i].enabled)
            continue;

         if(position.partial_exits[i].applied ||
            position.partial_exits[i].state ==
               FTS_PARTIAL_EXIT_APPLIED ||
            position.partial_exits[i].state ==
               FTS_PARTIAL_EXIT_COMPLETED ||
            position.partial_exits[i].state ==
               FTS_PARTIAL_EXIT_REQUESTED)
            continue;

         if(current_rr+
            FTS_POSITION_NUMERIC_EPSILON >=
            m_config.partial_exits[i].trigger_risk_reward)
           {
            eligible_index =
               i;

            return(true);
           }

         // Sequential execution: do not skip an earlier enabled level.
         return(false);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether any later enabled target exists.                 |
   //+------------------------------------------------------------------+
   bool HasLaterEnabledLevel(
      const int current_index)
     {
      for(int i = current_index+
              1;
          i < FTS_MAX_POSITION_PARTIAL_EXITS;
          i++)
        {
         if(m_config.partial_exits[i].enabled)
            return(true);
        }

      return(false);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPartialExitEngine()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_next_action_id =
         2000000;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize Partial Exit Engine.                                 |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                   symbol,
      SFTSPositionManagementConfig  &configuration,
      string                        &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Partial Exit Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Partial Exit Engine symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_config =
         configuration;

      m_next_action_id =
         2000000;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate one managed position for sequential partial exit.      |
   //+------------------------------------------------------------------+
   bool Evaluate(
      SFTSManagedPosition         &position,
      const double                 volume_minimum,
      const double                 volume_step,
      SFTSPositionActionIntent    &intent,
      SFTSPositionActionRejection &rejection,
      string                      &error_message)
     {
      intent.Reset();
      rejection.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Partial Exit Engine is not initialized.";

         return(false);
        }

      if(!m_config.enable_partial_exits ||
         !m_config.allow_partial_close)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_PARTIAL_EXIT_NOT_TRIGGERED;

         rejection.message =
            "Partial-exit management is disabled.";

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      string position_error =
         "";

      if(!FTSValidateManagedPosition(
            position,
            position_error))
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_POSITION;

         rejection.message =
            StringFormat(
               "Partial-exit evaluation received invalid position: %s",
               position_error);

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.symbol !=
         m_symbol)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_SYMBOL_MISMATCH;

         rejection.message =
            "Managed position symbol does not match Partial Exit Engine symbol.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.reconciliation_required)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_RECOVERY_REQUIRED;

         rejection.message =
            "Partial exit is blocked while reconciliation is required.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!position.active ||
         position.closed ||
         !position.broker_position_present)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_POSITION_NOT_FOUND;

         rejection.message =
            "Partial exit requires an active broker position.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!MathIsValidNumber(
            volume_minimum) ||
         !MathIsValidNumber(
            volume_step) ||
         volume_minimum <= 0.0 ||
         volume_step <= 0.0)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_VOLUME;

         rejection.message =
            "Partial-exit evaluation requires valid broker volume constraints.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      int eligible_index =
         -1;

      if(!ResolveEligibleIndex(
            position,
            eligible_index))
        {
         rejection.reason =
            FTS_POSITION_REJECTION_PARTIAL_EXIT_NOT_TRIGGERED;

         rejection.message =
            "No sequential partial-exit level is currently eligible.";

         rejection.observed_value =
            FTSPositionCurrentRiskReward(
               position);

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(eligible_index < 0 ||
         eligible_index >=
            FTS_MAX_POSITION_PARTIAL_EXITS)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INTERNAL_ERROR;

         rejection.message =
            "Partial-exit eligible index is invalid.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(position.partial_exits[eligible_index].applied ||
         position.partial_exits[eligible_index].state ==
            FTS_PARTIAL_EXIT_APPLIED ||
         position.partial_exits[eligible_index].state ==
            FTS_PARTIAL_EXIT_COMPLETED)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_PARTIAL_EXIT_ALREADY_APPLIED;

         rejection.message =
            "The eligible partial-exit level was already applied.";

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      const double close_percent =
         m_config.partial_exits[
            eligible_index].close_percent;

      const double raw_close_volume =
         position.initial_volume*
         close_percent/
         100.0;

      double close_volume =
         m_config.normalize_volume ?
         FTSPositionNormalizeVolumeDown(
            raw_close_volume,
            volume_step) :
         raw_close_volume;

      if(!MathIsValidNumber(
            close_volume) ||
         close_volume <= 0.0)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_VOLUME;

         rejection.message =
            "Partial-exit close volume normalized to zero or invalid.";

         rejection.observed_value =
            close_volume;

         rejection.permitted_value =
            volume_minimum;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(close_volume >
         position.current_volume+
         FTS_POSITION_NUMERIC_EPSILON)
        {
         close_volume =
            position.current_volume;
        }

      if(!FTSPositionVolumeIsAligned(
            close_volume,
            volume_step))
        {
         rejection.reason =
            FTS_POSITION_REJECTION_VOLUME_STEP_INVALID;

         rejection.message =
            "Partial-exit close volume is not aligned to broker volume step.";

         rejection.observed_value =
            close_volume;

         rejection.permitted_value =
            volume_step;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      double remaining_volume =
         position.current_volume-
         close_volume;

      if(remaining_volume <
         FTS_POSITION_NUMERIC_EPSILON)
        {
         remaining_volume =
            0.0;
        }

      const bool final_enabled_level =
         !HasLaterEnabledLevel(
            eligible_index);

      if(remaining_volume >
            FTS_POSITION_NUMERIC_EPSILON &&
         remaining_volume+
            FTS_POSITION_NUMERIC_EPSILON <
         volume_minimum)
        {
         if(final_enabled_level &&
            m_config.allow_full_close)
           {
            close_volume =
               position.current_volume;

            remaining_volume =
               0.0;
           }
         else
           {
            rejection.reason =
               FTS_POSITION_REJECTION_REMAINING_VOLUME_TOO_SMALL;

            rejection.message =
               StringFormat(
                  "Partial close leaves %.8f volume below broker minimum %.8f.",
                  remaining_volume,
                  volume_minimum);

            rejection.observed_value =
               remaining_volume;

            rejection.permitted_value =
               volume_minimum;

            rejection.hard_veto =
               true;

            rejection.valid =
               true;

            error_message =
               rejection.message;

            return(false);
           }
        }

      if(close_volume >
         position.current_volume+
         FTS_POSITION_NUMERIC_EPSILON)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_CLOSE_VOLUME_TOO_LARGE;

         rejection.message =
            "Partial-exit close volume exceeds current broker volume.";

         rejection.observed_value =
            close_volume;

         rejection.permitted_value =
            position.current_volume;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      const bool full_close =
         MathAbs(
            close_volume-
            position.current_volume) <=
         FTS_POSITION_NUMERIC_EPSILON;

      if(full_close &&
         !m_config.allow_full_close)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_ACTION;

         rejection.message =
            "Calculated exit requires full close, but full close is disabled.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(!full_close &&
         close_volume+
            FTS_POSITION_NUMERIC_EPSILON <
         volume_minimum)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INVALID_VOLUME;

         rejection.message =
            "Partial-exit close volume is below broker minimum volume.";

         rejection.observed_value =
            close_volume;

         rejection.permitted_value =
            volume_minimum;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(m_config.minimum_remaining_volume > 0.0 &&
         remaining_volume >
            FTS_POSITION_NUMERIC_EPSILON &&
         remaining_volume+
            FTS_POSITION_NUMERIC_EPSILON <
         m_config.minimum_remaining_volume)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_REMAINING_VOLUME_TOO_SMALL;

         rejection.message =
            StringFormat(
               "Remaining volume %.8f is below configured minimum %.8f.",
               remaining_volume,
               m_config.minimum_remaining_volume);

         rejection.observed_value =
            remaining_volume;

         rejection.permitted_value =
            m_config.minimum_remaining_volume;

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      if(m_next_action_id == 0)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INTERNAL_ERROR;

         rejection.message =
            "Partial-exit action identifier overflow.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      const datetime current_time =
         FTSPositionSafeCurrentTime();

      if(current_time <= 0)
        {
         rejection.reason =
            FTS_POSITION_REJECTION_INTERNAL_ERROR;

         rejection.message =
            "Unable to resolve partial-exit action time.";

         rejection.hard_veto =
            true;

         rejection.valid =
            true;

         error_message =
            rejection.message;

         return(false);
        }

      intent.action_id =
         m_next_action_id;

      m_next_action_id++;

      intent.managed_position_id =
         position.managed_position_id;

      intent.position_ticket =
         position.position_ticket;

      intent.symbol =
         position.symbol;

      intent.direction =
         position.direction;

      intent.action_type =
         full_close ?
         FTS_POSITION_ACTION_FULL_CLOSE :
         FTS_POSITION_ACTION_PARTIAL_CLOSE;

      intent.state =
         FTS_POSITION_ACTION_STATE_VALIDATED;

      intent.close_reason =
         full_close ?
         FTS_POSITION_CLOSE_REASON_FINAL_TARGET :
         FTS_POSITION_CLOSE_REASON_PARTIAL_TARGET;

      intent.partial_exit_index =
         eligible_index;

      intent.current_volume =
         position.current_volume;

      intent.requested_close_volume =
         close_volume;

      intent.requested_stop_loss =
         position.current_stop_loss;

      intent.requested_take_profit =
         position.current_take_profit;

      intent.current_price =
         position.current_price;

      intent.trigger_price =
         position.current_price;

      intent.trigger_risk_reward =
         FTSPositionCurrentRiskReward(
            position);

      intent.creation_time =
         current_time;

      intent.expiration_time =
         current_time+
         (datetime)MathMax(
            1,
            (int)(m_config.action_timeout_milliseconds/
                  1000));

      intent.reduces_exposure =
         true;

      intent.improves_protection =
         false;

      intent.duplicate_checked =
         true;

      intent.executable =
         true;

      intent.reason =
         StringFormat(
            "Partial-exit level %d eligible at %.4fR; close %.8f volume.",
            eligible_index,
            intent.trigger_risk_reward,
            close_volume);

      intent.summary =
         StringFormat(
            "action_id=%I64u managed_id=%I64u ticket=%I64u type=%s "
            "partial_index=%d current_volume=%.8f close_volume=%.8f "
            "remaining_volume=%.8f trigger_rr=%.4f",
            intent.action_id,
            intent.managed_position_id,
            intent.position_ticket,
            FTSPositionActionTypeToString(
               intent.action_type),
            eligible_index,
            position.current_volume,
            close_volume,
            remaining_volume,
            intent.trigger_risk_reward);

      intent.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidatePositionActionIntent(
            intent,
            validation_error))
        {
         intent.valid =
            false;

         intent.executable =
            false;

         intent.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down Partial Exit Engine.                                  |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_config.SetDefaults();

      m_next_action_id =
         2000000;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Deterministic rule-evaluation coordinator.                       |
//+------------------------------------------------------------------+
class CFTSPositionRuleEvaluationCoordinator
  {
private:
   CFTSPositionStateMachine       m_state_machine;
   CFTSBreakEvenEngine            m_break_even_engine;
   CFTSTrailingStopEngine         m_trailing_engine;
   CFTSPartialExitEngine          m_partial_exit_engine;

   SFTSPositionManagementConfig   m_config;
   string                         m_symbol;

   bool                           m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPositionRuleEvaluationCoordinator()
     {
      m_config.SetDefaults();

      m_symbol =
         "";

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize complete evaluation coordinator.                     |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                   symbol,
      SFTSPositionManagementConfig  &configuration,
      string                        &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Rule Evaluation Coordinator is already initialized.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(!m_state_machine.Initialize(
            error_message))
         return(false);

      if(!m_break_even_engine.Initialize(
            symbol,
            configuration,
            error_message))
        {
         m_state_machine.Shutdown();

         return(false);
        }

      if(!m_trailing_engine.Initialize(
            symbol,
            configuration,
            error_message))
        {
         m_break_even_engine.Shutdown();
         m_state_machine.Shutdown();

         return(false);
        }

      if(!m_partial_exit_engine.Initialize(
            symbol,
            configuration,
            error_message))
        {
         m_trailing_engine.Shutdown();
         m_break_even_engine.Shutdown();
         m_state_machine.Shutdown();

         return(false);
        }

      m_config =
         configuration;

      m_symbol =
         symbol;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate break-even.                                            |
   //+------------------------------------------------------------------+
   bool EvaluateBreakEven(
      SFTSManagedPosition         &position,
      const double                 point,
      SFTSPositionActionIntent    &intent,
      SFTSPositionActionRejection &rejection,
      string                      &error_message)
     {
      if(!m_initialized)
        {
         intent.Reset();
         rejection.Reset();

         error_message =
            "Position Rule Evaluation Coordinator is not initialized.";

         return(false);
        }

      return(
         m_break_even_engine.Evaluate(
            position,
            point,
            intent,
            rejection,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Evaluate trailing stop.                                         |
   //+------------------------------------------------------------------+
   bool EvaluateTrailing(
      SFTSManagedPosition         &position,
      const double                 point,
      SFTSPositionActionIntent    &intent,
      SFTSPositionActionRejection &rejection,
      string                      &error_message)
     {
      if(!m_initialized)
        {
         intent.Reset();
         rejection.Reset();

         error_message =
            "Position Rule Evaluation Coordinator is not initialized.";

         return(false);
        }

      return(
         m_trailing_engine.Evaluate(
            position,
            point,
            intent,
            rejection,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Evaluate partial or final exit.                                 |
   //+------------------------------------------------------------------+
   bool EvaluatePartialExit(
      SFTSManagedPosition         &position,
      const double                 volume_minimum,
      const double                 volume_step,
      SFTSPositionActionIntent    &intent,
      SFTSPositionActionRejection &rejection,
      string                      &error_message)
     {
      if(!m_initialized)
        {
         intent.Reset();
         rejection.Reset();

         error_message =
            "Position Rule Evaluation Coordinator is not initialized.";

         return(false);
        }

      return(
         m_partial_exit_engine.Evaluate(
            position,
            volume_minimum,
            volume_step,
            intent,
            rejection,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Refresh authoritative lifecycle state.                          |
   //+------------------------------------------------------------------+
   bool RefreshState(
      SFTSManagedPosition &position,
      string              &error_message)
     {
      if(!m_initialized)
        {
         error_message =
            "Position Rule Evaluation Coordinator is not initialized.";

         return(false);
        }

      return(
         m_state_machine.Apply(
            position,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Shut down complete coordinator.                                 |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_partial_exit_engine.Shutdown();
      m_trailing_engine.Shutdown();
      m_break_even_engine.Shutdown();
      m_state_machine.Shutdown();

      m_config.SetDefaults();

      m_symbol =
         "";

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);

     }
  };

//+------------------------------------------------------------------+
//| Phase 19 Part 7A - Trade Transaction Synchronization             |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Maximum retained transaction events.                             |
//+------------------------------------------------------------------+
#define FTS_MAX_POSITION_TRANSACTION_EVENTS 4000

//+------------------------------------------------------------------+
//| Position transaction event classification.                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_TRANSACTION_EVENT_TYPE
  {
   FTS_POSITION_TRANSACTION_EVENT_NONE = 0,

   FTS_POSITION_TRANSACTION_EVENT_ORDER_ADDED,
   FTS_POSITION_TRANSACTION_EVENT_ORDER_UPDATED,
   FTS_POSITION_TRANSACTION_EVENT_ORDER_DELETED,

   FTS_POSITION_TRANSACTION_EVENT_DEAL_ADDED,
   FTS_POSITION_TRANSACTION_EVENT_DEAL_UPDATED,
   FTS_POSITION_TRANSACTION_EVENT_DEAL_DELETED,

   FTS_POSITION_TRANSACTION_EVENT_HISTORY_ORDER_ADDED,
   FTS_POSITION_TRANSACTION_EVENT_HISTORY_ORDER_UPDATED,
   FTS_POSITION_TRANSACTION_EVENT_HISTORY_ORDER_DELETED,

   FTS_POSITION_TRANSACTION_EVENT_POSITION_UPDATED,

   FTS_POSITION_TRANSACTION_EVENT_PARTIAL_CLOSE,
   FTS_POSITION_TRANSACTION_EVENT_FULL_CLOSE,

   FTS_POSITION_TRANSACTION_EVENT_STOP_LOSS_EXIT,
   FTS_POSITION_TRANSACTION_EVENT_TAKE_PROFIT_EXIT,
   FTS_POSITION_TRANSACTION_EVENT_MANUAL_EXIT,
   FTS_POSITION_TRANSACTION_EVENT_BROKER_EXIT,

   FTS_POSITION_TRANSACTION_EVENT_STOP_LOSS_MODIFIED,
   FTS_POSITION_TRANSACTION_EVENT_TAKE_PROFIT_MODIFIED,
   FTS_POSITION_TRANSACTION_EVENT_SL_TP_MODIFIED,

   FTS_POSITION_TRANSACTION_EVENT_VOLUME_INCREASE_DETECTED,
   FTS_POSITION_TRANSACTION_EVENT_RECONCILIATION_REQUIRED,

   FTS_POSITION_TRANSACTION_EVENT_IGNORED
  };

//+------------------------------------------------------------------+
//| Convert transaction event type to readable text.                 |
//+------------------------------------------------------------------+
string FTSPositionTransactionEventTypeToString(
   const ENUM_FTS_POSITION_TRANSACTION_EVENT_TYPE event_type)
  {
   switch(event_type)
     {
      case FTS_POSITION_TRANSACTION_EVENT_NONE:
         return("NONE");

      case FTS_POSITION_TRANSACTION_EVENT_ORDER_ADDED:
         return("ORDER_ADDED");

      case FTS_POSITION_TRANSACTION_EVENT_ORDER_UPDATED:
         return("ORDER_UPDATED");

      case FTS_POSITION_TRANSACTION_EVENT_ORDER_DELETED:
         return("ORDER_DELETED");

      case FTS_POSITION_TRANSACTION_EVENT_DEAL_ADDED:
         return("DEAL_ADDED");

      case FTS_POSITION_TRANSACTION_EVENT_DEAL_UPDATED:
         return("DEAL_UPDATED");

      case FTS_POSITION_TRANSACTION_EVENT_DEAL_DELETED:
         return("DEAL_DELETED");

      case FTS_POSITION_TRANSACTION_EVENT_HISTORY_ORDER_ADDED:
         return("HISTORY_ORDER_ADDED");

      case FTS_POSITION_TRANSACTION_EVENT_HISTORY_ORDER_UPDATED:
         return("HISTORY_ORDER_UPDATED");

      case FTS_POSITION_TRANSACTION_EVENT_HISTORY_ORDER_DELETED:
         return("HISTORY_ORDER_DELETED");

      case FTS_POSITION_TRANSACTION_EVENT_POSITION_UPDATED:
         return("POSITION_UPDATED");

      case FTS_POSITION_TRANSACTION_EVENT_PARTIAL_CLOSE:
         return("PARTIAL_CLOSE");

      case FTS_POSITION_TRANSACTION_EVENT_FULL_CLOSE:
         return("FULL_CLOSE");

      case FTS_POSITION_TRANSACTION_EVENT_STOP_LOSS_EXIT:
         return("STOP_LOSS_EXIT");

      case FTS_POSITION_TRANSACTION_EVENT_TAKE_PROFIT_EXIT:
         return("TAKE_PROFIT_EXIT");

      case FTS_POSITION_TRANSACTION_EVENT_MANUAL_EXIT:
         return("MANUAL_EXIT");

      case FTS_POSITION_TRANSACTION_EVENT_BROKER_EXIT:
         return("BROKER_EXIT");

      case FTS_POSITION_TRANSACTION_EVENT_STOP_LOSS_MODIFIED:
         return("STOP_LOSS_MODIFIED");

      case FTS_POSITION_TRANSACTION_EVENT_TAKE_PROFIT_MODIFIED:
         return("TAKE_PROFIT_MODIFIED");

      case FTS_POSITION_TRANSACTION_EVENT_SL_TP_MODIFIED:
         return("SL_TP_MODIFIED");

      case FTS_POSITION_TRANSACTION_EVENT_VOLUME_INCREASE_DETECTED:
         return("VOLUME_INCREASE_DETECTED");

      case FTS_POSITION_TRANSACTION_EVENT_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");

      case FTS_POSITION_TRANSACTION_EVENT_IGNORED:
         return("IGNORED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| One normalized position transaction event.                       |
//+------------------------------------------------------------------+
struct SFTSPositionTransactionEvent
  {
   ulong                                    event_id;

   ENUM_FTS_POSITION_TRANSACTION_EVENT_TYPE event_type;
   ENUM_TRADE_TRANSACTION_TYPE              transaction_type;

   ulong                                    managed_position_id;
   ulong                                    position_ticket;
   ulong                                    position_identifier;
   ulong                                    order_ticket;
   ulong                                    deal_ticket;

   string                                   symbol;

   long                                     magic_number;

   ENUM_FTS_POSITION_DIRECTION              direction;
   ENUM_DEAL_ENTRY                          deal_entry;
   ENUM_DEAL_REASON                         deal_reason;
   ENUM_DEAL_TYPE                           deal_type;

   double                                   transaction_price;
   double                                   transaction_volume;

   double                                   volume_before;
   double                                   volume_after;
   double                                   volume_change;

   double                                   stop_loss_before;
   double                                   stop_loss_after;

   double                                   take_profit_before;
   double                                   take_profit_after;

   datetime                                 event_time;

    bool                                     managed_position_matched;
    bool                                     broker_position_exists;
    bool                                     exposure_reduced;
    bool                                     exposure_increased;
    bool                                     protection_changed;
    bool                                     reconciliation_required;
    bool                                     ignored;
    bool                                     valid;

    // PGM-26 Phase 04 (F-008): set when an exposure-increase event was
    // classified as provenance-matched execution-burst growth (deal magic
    // matches, arrived within the configured window after the last managed
    // action, fast-path gate enabled). The reconciliation flag is still
    // raised; only the conservative safety veto is withheld engine-side.
    bool                                     expected_provenanced_growth;

   string                                   reason;
   string                                   summary;
   string                                   error_message;

   void Reset()
     {
      event_id =
         0;

      event_type =
         FTS_POSITION_TRANSACTION_EVENT_NONE;

      transaction_type =
         TRADE_TRANSACTION_ORDER_ADD;

      managed_position_id =
         0;

      position_ticket =
         0;

      position_identifier =
         0;

      order_ticket =
         0;

      deal_ticket =
         0;

      symbol =
         "";

      magic_number =
         0;

      direction =
         FTS_POSITION_DIRECTION_NONE;

      deal_entry =
         DEAL_ENTRY_IN;

      deal_reason =
         DEAL_REASON_CLIENT;

      deal_type =
         DEAL_TYPE_BUY;

      transaction_price =
         0.0;

      transaction_volume =
         0.0;

      volume_before =
         0.0;

      volume_after =
         0.0;

      volume_change =
         0.0;

      stop_loss_before =
         0.0;

      stop_loss_after =
         0.0;

      take_profit_before =
         0.0;

      take_profit_after =
         0.0;

      event_time =
         0;

      managed_position_matched =
         false;

      broker_position_exists =
         false;

      exposure_reduced =
         false;

      exposure_increased =
         false;

      protection_changed =
         false;

      reconciliation_required =
         false;

      ignored =
          false;

      valid =
          false;

      expected_provenanced_growth =
          false;

      reason =
         "";

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Position transaction statistics.                                 |
//+------------------------------------------------------------------+
struct SFTSPositionTransactionStatistics
  {
   ulong total_transactions;
   ulong matched_transactions;
   ulong ignored_transactions;

   ulong order_events;
   ulong deal_events;
   ulong position_events;
   ulong history_events;

   ulong partial_close_events;
   ulong full_close_events;

   ulong stop_loss_exit_events;
   ulong take_profit_exit_events;
   ulong manual_exit_events;
   ulong broker_exit_events;

   ulong stop_loss_modification_events;
   ulong take_profit_modification_events;
   ulong combined_sl_tp_modification_events;

   ulong volume_increase_warnings;
   ulong reconciliation_requests;
   ulong processing_failures;

   datetime initialization_time;
   datetime latest_event_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      total_transactions =
         0;

      matched_transactions =
         0;

      ignored_transactions =
         0;

      order_events =
         0;

      deal_events =
         0;

      position_events =
         0;

      history_events =
         0;

      partial_close_events =
         0;

      full_close_events =
         0;

      stop_loss_exit_events =
         0;

      take_profit_exit_events =
         0;

      manual_exit_events =
         0;

      broker_exit_events =
         0;

      stop_loss_modification_events =
         0;

      take_profit_modification_events =
         0;

      combined_sl_tp_modification_events =
         0;

      volume_increase_warnings =
         0;

      reconciliation_requests =
         0;

      processing_failures =
         0;

      initialization_time =
         0;

      latest_event_time =
         0;

      latest_failure_time =
         0;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate one transaction event.                                  |
//+------------------------------------------------------------------+
bool FTSValidatePositionTransactionEvent(
   SFTSPositionTransactionEvent &event_record,
   string                       &error_message)
  {
   error_message =
      "";

   if(!event_record.valid)
     {
      error_message =
         "Position transaction event is not marked valid.";

      return(false);
     }

   if(event_record.event_id == 0)
     {
      error_message =
         "Position transaction event ID is invalid.";

      return(false);
     }

   if(event_record.event_type <=
         FTS_POSITION_TRANSACTION_EVENT_NONE ||
      event_record.event_type >
         FTS_POSITION_TRANSACTION_EVENT_IGNORED)
     {
      error_message =
         "Position transaction event type is invalid.";

      return(false);
     }

   if(event_record.event_time <= 0)
     {
      error_message =
         "Position transaction event time is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         event_record.transaction_price) ||
      !MathIsValidNumber(
         event_record.transaction_volume) ||
      !MathIsValidNumber(
         event_record.volume_before) ||
      !MathIsValidNumber(
         event_record.volume_after) ||
      !MathIsValidNumber(
         event_record.volume_change) ||
      !MathIsValidNumber(
         event_record.stop_loss_before) ||
      !MathIsValidNumber(
         event_record.stop_loss_after) ||
      !MathIsValidNumber(
         event_record.take_profit_before) ||
      !MathIsValidNumber(
         event_record.take_profit_after))
     {
      error_message =
         "Position transaction event contains invalid numeric values.";

      return(false);
     }

   if(event_record.managed_position_matched)
     {
      if(event_record.managed_position_id == 0 ||
         event_record.position_ticket == 0 ||
         StringLen(
            event_record.symbol) == 0)
        {
         error_message =
            "Matched position transaction event lacks managed-position identity.";

         return(false);
        }
     }

   if(event_record.exposure_reduced &&
      event_record.volume_after >
         event_record.volume_before+
         FTS_POSITION_NUMERIC_EPSILON)
     {
      error_message =
         "Exposure-reduction transaction reports increased volume.";

      return(false);
     }

   if(event_record.exposure_increased &&
      event_record.volume_after <=
         event_record.volume_before+
         FTS_POSITION_NUMERIC_EPSILON)
     {
      error_message =
         "Exposure-increase event does not contain increased volume.";

      return(false);
     }

   if(event_record.reconciliation_required &&
      event_record.event_type !=
         FTS_POSITION_TRANSACTION_EVENT_RECONCILIATION_REQUIRED &&
      event_record.event_type !=
         FTS_POSITION_TRANSACTION_EVENT_VOLUME_INCREASE_DETECTED &&
      !event_record.managed_position_matched)
     {
      error_message =
         "Reconciliation event lacks managed-position context.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Trade transaction synchronizer.                                  |
//+------------------------------------------------------------------+
class CFTSPositionTradeTransactionSynchronizer
  {
private:
   string                             m_symbol;
   ulong                              m_magic_number;

   SFTSPositionTransactionEvent       m_events[];
   int                                m_event_count;

   SFTSPositionTransactionStatistics  m_statistics;

   ulong                              m_next_event_id;

   bool                               m_enforce_symbol_match;
   bool                               m_enforce_magic_match;

   // PGM-26 Phase 04 (F-008): provenance-matched growth fast path gate.
   bool                               m_allow_provenanced_volume_growth;
   int                                m_provenanced_growth_window_seconds;

   bool                               m_initialized;

   //+------------------------------------------------------------------+
   //| Find managed position index by broker position ticket.          |
   //+------------------------------------------------------------------+
   int FindManagedPositionIndex(
      const ulong               position_ticket,
      SFTSManagedPosition      &managed_positions[],
      const int                 managed_position_count)
     {
      if(position_ticket == 0 ||
         managed_position_count <= 0)
         return(-1);

      for(int i = 0;
          i < managed_position_count;
          i++)
        {
         if(!managed_positions[i].valid)
            continue;

         if(managed_positions[i].position_ticket ==
            position_ticket)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find managed position index using deal position identifier.     |
   //+------------------------------------------------------------------+
   int FindManagedPositionIndexByIdentifier(
      const ulong               position_identifier,
      SFTSManagedPosition      &managed_positions[],
      const int                 managed_position_count)
     {
      if(position_identifier == 0 ||
         managed_position_count <= 0)
         return(-1);

      for(int i = 0;
          i < managed_position_count;
          i++)
        {
         if(!managed_positions[i].valid)
            continue;

         if(managed_positions[i].position_ticket ==
            position_identifier)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Classify raw MT5 transaction type.                              |
   //+------------------------------------------------------------------+
   ENUM_FTS_POSITION_TRANSACTION_EVENT_TYPE ClassifyTransactionType(
      const ENUM_TRADE_TRANSACTION_TYPE transaction_type)
     {
      switch(transaction_type)
        {
         case TRADE_TRANSACTION_ORDER_ADD:
            return(
               FTS_POSITION_TRANSACTION_EVENT_ORDER_ADDED);

         case TRADE_TRANSACTION_ORDER_UPDATE:
            return(
               FTS_POSITION_TRANSACTION_EVENT_ORDER_UPDATED);

         case TRADE_TRANSACTION_ORDER_DELETE:
            return(
               FTS_POSITION_TRANSACTION_EVENT_ORDER_DELETED);

         case TRADE_TRANSACTION_DEAL_ADD:
            return(
               FTS_POSITION_TRANSACTION_EVENT_DEAL_ADDED);

         case TRADE_TRANSACTION_DEAL_UPDATE:
            return(
               FTS_POSITION_TRANSACTION_EVENT_DEAL_UPDATED);

         case TRADE_TRANSACTION_DEAL_DELETE:
            return(
               FTS_POSITION_TRANSACTION_EVENT_DEAL_DELETED);

         case TRADE_TRANSACTION_HISTORY_ADD:
            return(
               FTS_POSITION_TRANSACTION_EVENT_HISTORY_ORDER_ADDED);

         case TRADE_TRANSACTION_HISTORY_UPDATE:
            return(
               FTS_POSITION_TRANSACTION_EVENT_HISTORY_ORDER_UPDATED);

         case TRADE_TRANSACTION_HISTORY_DELETE:
            return(
               FTS_POSITION_TRANSACTION_EVENT_HISTORY_ORDER_DELETED);

         case TRADE_TRANSACTION_POSITION:
            return(
               FTS_POSITION_TRANSACTION_EVENT_POSITION_UPDATED);
        }

      return(
         FTS_POSITION_TRANSACTION_EVENT_IGNORED);
     }

   //+------------------------------------------------------------------+
   //| Return whether event is a deal event.                           |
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
   //| Return whether event is an order event.                          |
   //+------------------------------------------------------------------+
   bool IsOrderTransaction(
      const ENUM_TRADE_TRANSACTION_TYPE transaction_type)
     {
      return(
         transaction_type ==
            TRADE_TRANSACTION_ORDER_ADD ||
         transaction_type ==
            TRADE_TRANSACTION_ORDER_UPDATE ||
         transaction_type ==
            TRADE_TRANSACTION_ORDER_DELETE);
     }

   //+------------------------------------------------------------------+
   //| Return whether event is a history event.                        |
   //+------------------------------------------------------------------+
   bool IsHistoryTransaction(
      const ENUM_TRADE_TRANSACTION_TYPE transaction_type)
     {
      return(
         transaction_type ==
            TRADE_TRANSACTION_HISTORY_ADD ||
         transaction_type ==
            TRADE_TRANSACTION_HISTORY_UPDATE ||
         transaction_type ==
            TRADE_TRANSACTION_HISTORY_DELETE);
     }

   //+------------------------------------------------------------------+
   //| Read deal history metadata.                                     |
   //+------------------------------------------------------------------+
   bool ReadDealMetadata(
      const ulong       deal_ticket,
      string           &deal_symbol,
      long             &deal_magic,
      ulong            &position_identifier,
      ENUM_DEAL_ENTRY  &deal_entry,
      ENUM_DEAL_REASON &deal_reason,
      ENUM_DEAL_TYPE   &deal_type,
      double           &deal_price,
      double           &deal_volume,
      string           &error_message)
     {
      deal_symbol =
         "";

      deal_magic =
         0;

      position_identifier =
         0;

      deal_entry =
         DEAL_ENTRY_IN;

      deal_reason =
         DEAL_REASON_CLIENT;

      deal_type =
         DEAL_TYPE_BUY;

      deal_price =
         0.0;

      deal_volume =
         0.0;

      error_message =
         "";

      if(deal_ticket == 0)
        {
         error_message =
            "Deal ticket is zero.";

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

         return(false);
        }

      deal_symbol =
         HistoryDealGetString(
            deal_ticket,
            DEAL_SYMBOL);

      deal_magic =
         HistoryDealGetInteger(
            deal_ticket,
            DEAL_MAGIC);

      position_identifier =
         (ulong)HistoryDealGetInteger(
            deal_ticket,
            DEAL_POSITION_ID);

      deal_entry =
         (ENUM_DEAL_ENTRY)HistoryDealGetInteger(
            deal_ticket,
            DEAL_ENTRY);

      deal_reason =
         (ENUM_DEAL_REASON)HistoryDealGetInteger(
            deal_ticket,
            DEAL_REASON);

      deal_type =
         (ENUM_DEAL_TYPE)HistoryDealGetInteger(
            deal_ticket,
            DEAL_TYPE);

      deal_price =
         HistoryDealGetDouble(
            deal_ticket,
            DEAL_PRICE);

      deal_volume =
         HistoryDealGetDouble(
            deal_ticket,
            DEAL_VOLUME);

      if(StringLen(
            deal_symbol) == 0)
        {
         error_message =
            "Selected deal history contains no symbol.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Resolve event direction from deal type.                         |
   //+------------------------------------------------------------------+
   ENUM_FTS_POSITION_DIRECTION ResolveDirectionFromDealType(
      const ENUM_DEAL_TYPE deal_type)
     {
      if(deal_type ==
         DEAL_TYPE_BUY)
        {
         return(
            FTS_POSITION_DIRECTION_BUY);
        }

      if(deal_type ==
         DEAL_TYPE_SELL)
        {
         return(
            FTS_POSITION_DIRECTION_SELL);
        }

      return(
         FTS_POSITION_DIRECTION_NONE);
     }

   //+------------------------------------------------------------------+
   //| Resolve close event from deal reason.                           |
   //+------------------------------------------------------------------+
   ENUM_FTS_POSITION_TRANSACTION_EVENT_TYPE ResolveCloseEventType(
      const ENUM_DEAL_REASON deal_reason)
     {
      if(deal_reason ==
         DEAL_REASON_SL)
        {
         return(
            FTS_POSITION_TRANSACTION_EVENT_STOP_LOSS_EXIT);
        }

      if(deal_reason ==
         DEAL_REASON_TP)
        {
         return(
            FTS_POSITION_TRANSACTION_EVENT_TAKE_PROFIT_EXIT);
        }

      if(deal_reason ==
            DEAL_REASON_CLIENT ||
         deal_reason ==
            DEAL_REASON_MOBILE ||
         deal_reason ==
            DEAL_REASON_WEB)
        {
         return(
            FTS_POSITION_TRANSACTION_EVENT_MANUAL_EXIT);
        }

      return(
         FTS_POSITION_TRANSACTION_EVENT_BROKER_EXIT);
     }

   //+------------------------------------------------------------------+
   //| Archive one normalized transaction event.                      |
   //+------------------------------------------------------------------+
   bool ArchiveEvent(
      SFTSPositionTransactionEvent &event_record,
      string                       &error_message)
     {
      error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidatePositionTransactionEvent(
            event_record,
            validation_error))
        {
         error_message =
            StringFormat(
               "Cannot archive invalid position transaction event: %s",
               validation_error);

         return(false);
        }

      if(m_event_count <
         FTS_MAX_POSITION_TRANSACTION_EVENTS)
        {
         const int new_size =
            m_event_count+
            1;

         if(ArrayResize(
               m_events,
               new_size) !=
            new_size)
           {
            error_message =
               "Unable to expand position transaction-event storage.";

            return(false);
           }

         m_events[m_event_count] =
            event_record;

         m_event_count =
            new_size;

         return(true);
        }

      for(int i = 1;
          i < m_event_count;
          i++)
        {
         m_events[i-1] =
            m_events[i];
        }

      m_events[m_event_count-1] =
         event_record;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Update transaction statistics.                                 |
   //+------------------------------------------------------------------+
   void UpdateStatistics(
      SFTSPositionTransactionEvent &event_record)
     {
      m_statistics.total_transactions++;

      m_statistics.latest_event_time =
         event_record.event_time;

      if(event_record.managed_position_matched)
         m_statistics.matched_transactions++;

      if(event_record.ignored)
         m_statistics.ignored_transactions++;

      if(IsOrderTransaction(
            event_record.transaction_type))
         m_statistics.order_events++;

      if(IsDealTransaction(
            event_record.transaction_type))
         m_statistics.deal_events++;

      if(event_record.transaction_type ==
         TRADE_TRANSACTION_POSITION)
         m_statistics.position_events++;

      if(IsHistoryTransaction(
            event_record.transaction_type))
         m_statistics.history_events++;

      switch(event_record.event_type)
        {
         case FTS_POSITION_TRANSACTION_EVENT_PARTIAL_CLOSE:
            m_statistics.partial_close_events++;
            break;

         case FTS_POSITION_TRANSACTION_EVENT_FULL_CLOSE:
            m_statistics.full_close_events++;
            break;

         case FTS_POSITION_TRANSACTION_EVENT_STOP_LOSS_EXIT:
            m_statistics.stop_loss_exit_events++;
            break;

         case FTS_POSITION_TRANSACTION_EVENT_TAKE_PROFIT_EXIT:
            m_statistics.take_profit_exit_events++;
            break;

         case FTS_POSITION_TRANSACTION_EVENT_MANUAL_EXIT:
            m_statistics.manual_exit_events++;
            break;

         case FTS_POSITION_TRANSACTION_EVENT_BROKER_EXIT:
            m_statistics.broker_exit_events++;
            break;

         case FTS_POSITION_TRANSACTION_EVENT_STOP_LOSS_MODIFIED:
            m_statistics.stop_loss_modification_events++;
            break;

         case FTS_POSITION_TRANSACTION_EVENT_TAKE_PROFIT_MODIFIED:
            m_statistics.take_profit_modification_events++;
            break;

         case FTS_POSITION_TRANSACTION_EVENT_SL_TP_MODIFIED:
            m_statistics.combined_sl_tp_modification_events++;
            break;

         case FTS_POSITION_TRANSACTION_EVENT_VOLUME_INCREASE_DETECTED:
            m_statistics.volume_increase_warnings++;
            break;

         case FTS_POSITION_TRANSACTION_EVENT_RECONCILIATION_REQUIRED:
            m_statistics.reconciliation_requests++;
            break;
        }

      if(event_record.reconciliation_required &&
         event_record.event_type !=
            FTS_POSITION_TRANSACTION_EVENT_RECONCILIATION_REQUIRED)
        {
         m_statistics.reconciliation_requests++;
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPositionTradeTransactionSynchronizer()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      ArrayFree(
         m_events);

      m_event_count =
         0;

      m_statistics.Reset();

      m_next_event_id =
         1;

      m_enforce_symbol_match =
         true;

      m_enforce_magic_match =
         true;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize synchronizer.                                        |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      SFTSPositionManagementConfig   &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Trade Transaction Synchronizer is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Position Trade Transaction Synchronizer symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_magic_number =
         configuration.magic_number;

      m_enforce_symbol_match =
         configuration.enforce_symbol_match;

      m_enforce_magic_match =
          configuration.enforce_magic_match;

      m_allow_provenanced_volume_growth =
          configuration.allow_provenanced_volume_growth;

      m_provenanced_growth_window_seconds =
          configuration.provenanced_growth_window_seconds;

      ArrayFree(
          m_events);

      m_event_count =
         0;

      m_statistics.Reset();

      m_statistics.initialization_time =
         FTSPositionSafeCurrentTime();

      m_next_event_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Process one OnTradeTransaction callback.                        |
   //+------------------------------------------------------------------+
   bool Process(
      const MqlTradeTransaction     &transaction,
      const MqlTradeRequest         &request,
      const MqlTradeResult          &result,
      SFTSManagedPosition           &managed_positions[],
      const int                      managed_position_count,
      SFTSPositionTransactionEvent  &event_record,
      bool                          &reconciliation_required,
      string                        &error_message)
     {
      event_record.Reset();

      reconciliation_required =
         false;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Trade Transaction Synchronizer is not initialized.";

         return(false);
        }

      if(managed_position_count < 0 ||
         managed_position_count >
            ArraySize(
               managed_positions))
        {
         error_message =
            "Managed-position count supplied to transaction synchronizer is invalid.";

         m_statistics.processing_failures++;

         m_statistics.latest_failure_time =
            FTSPositionSafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(m_next_event_id == 0)
        {
         error_message =
            "Position transaction event identifier overflow.";

         m_statistics.processing_failures++;

         m_statistics.latest_failure_time =
            FTSPositionSafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      const datetime event_time =
         FTSPositionSafeCurrentTime();

      if(event_time <= 0)
        {
         error_message =
            "Unable to resolve position transaction event time.";

         m_statistics.processing_failures++;

         m_statistics.latest_failure_time =
            event_time;

         m_statistics.last_error =
            error_message;

         return(false);
        }

      event_record.event_id =
         m_next_event_id;

      m_next_event_id++;

      event_record.transaction_type =
         transaction.type;

      event_record.event_type =
         ClassifyTransactionType(
            transaction.type);

      event_record.position_ticket =
         transaction.position;

      event_record.order_ticket =
         transaction.order;

      event_record.deal_ticket =
         transaction.deal;

      event_record.symbol =
         transaction.symbol;

      event_record.transaction_price =
         transaction.price;

      event_record.transaction_volume =
         transaction.volume;

      event_record.event_time =
         event_time;

      if(StringLen(
            event_record.symbol) == 0 &&
         StringLen(
            request.symbol) > 0)
        {
         event_record.symbol =
            request.symbol;
        }

      if(m_enforce_symbol_match &&
         StringLen(
            event_record.symbol) > 0 &&
         event_record.symbol !=
            m_symbol)
        {
         event_record.event_type =
            FTS_POSITION_TRANSACTION_EVENT_IGNORED;

         event_record.ignored =
            true;

         event_record.reason =
            "Trade transaction symbol does not match Position Management symbol.";

         event_record.summary =
            StringFormat(
               "event_id=%I64u type=IGNORED transaction_type=%d "
               "symbol=%s expected_symbol=%s order=%I64u deal=%I64u position=%I64u",
               event_record.event_id,
               (int)event_record.transaction_type,
               event_record.symbol,
               m_symbol,
               event_record.order_ticket,
               event_record.deal_ticket,
               event_record.position_ticket);

         event_record.valid =
            true;

         if(!ArchiveEvent(
               event_record,
               error_message))
            return(false);

         UpdateStatistics(
            event_record);

         return(true);
        }

      string deal_symbol =
         "";

      long deal_magic =
         0;

      ulong deal_position_identifier =
         0;

      ENUM_DEAL_ENTRY deal_entry =
         DEAL_ENTRY_IN;

      ENUM_DEAL_REASON deal_reason =
         DEAL_REASON_CLIENT;

      ENUM_DEAL_TYPE deal_type =
         DEAL_TYPE_BUY;

      double deal_price =
         0.0;

      double deal_volume =
         0.0;

      bool deal_metadata_available =
         false;

      if(IsDealTransaction(
            transaction.type) &&
         transaction.deal > 0)
        {
         string deal_error =
            "";

         deal_metadata_available =
            ReadDealMetadata(
               transaction.deal,
               deal_symbol,
               deal_magic,
               deal_position_identifier,
               deal_entry,
               deal_reason,
               deal_type,
               deal_price,
               deal_volume,
               deal_error);

         if(deal_metadata_available)
           {
            event_record.symbol =
               deal_symbol;

            event_record.magic_number =
               deal_magic;

            event_record.position_identifier =
               deal_position_identifier;

            event_record.deal_entry =
               deal_entry;

            event_record.deal_reason =
               deal_reason;

            event_record.deal_type =
               deal_type;

            event_record.direction =
               ResolveDirectionFromDealType(
                  deal_type);

            event_record.transaction_price =
               deal_price;

            event_record.transaction_volume =
               deal_volume;
           }
         else
           {
            event_record.reconciliation_required =
               true;

            reconciliation_required =
               true;

            event_record.reason =
               deal_error;
           }
        }

      if(m_enforce_magic_match &&
         deal_metadata_available &&
         (ulong)deal_magic !=
            m_magic_number)
        {
         event_record.event_type =
            FTS_POSITION_TRANSACTION_EVENT_IGNORED;

         event_record.ignored =
            true;

         event_record.reason =
            "Deal magic number does not match Position Management magic.";

         event_record.summary =
            StringFormat(
               "event_id=%I64u type=IGNORED deal=%I64u deal_magic=%I64d "
               "expected_magic=%I64u symbol=%s position_id=%I64u",
               event_record.event_id,
               event_record.deal_ticket,
               deal_magic,
               m_magic_number,
               event_record.symbol,
               event_record.position_identifier);

         event_record.valid =
            true;

         if(!ArchiveEvent(
               event_record,
               error_message))
            return(false);

         UpdateStatistics(
            event_record);

         return(true);
        }

      int managed_index =
         FindManagedPositionIndex(
            event_record.position_ticket,
            managed_positions,
            managed_position_count);

      if(managed_index < 0 &&
         event_record.position_identifier > 0)
        {
         managed_index =
            FindManagedPositionIndexByIdentifier(
               event_record.position_identifier,
               managed_positions,
               managed_position_count);
        }

      if(managed_index < 0 &&
         transaction.position > 0)
        {
         managed_index =
            FindManagedPositionIndexByIdentifier(
               transaction.position,
               managed_positions,
               managed_position_count);
        }

      if(managed_index < 0)
        {
         event_record.event_type =
            FTS_POSITION_TRANSACTION_EVENT_IGNORED;

         event_record.ignored =
            true;

         event_record.reason =
            "Transaction does not match a registered managed position.";

         event_record.summary =
            StringFormat(
               "event_id=%I64u type=IGNORED transaction_type=%d "
               "symbol=%s order=%I64u deal=%I64u position=%I64u "
               "position_identifier=%I64u",
               event_record.event_id,
               (int)event_record.transaction_type,
               event_record.symbol,
               event_record.order_ticket,
               event_record.deal_ticket,
               event_record.position_ticket,
               event_record.position_identifier);

         event_record.valid =
            true;

         if(!ArchiveEvent(
               event_record,
               error_message))
            return(false);

         UpdateStatistics(
            event_record);

         return(true);
        }

      SFTSManagedPosition position_before =
         managed_positions[managed_index];

      event_record.managed_position_matched =
         true;

      event_record.managed_position_id =
         position_before.managed_position_id;

      event_record.position_ticket =
         position_before.position_ticket;

      event_record.symbol =
         position_before.symbol;

      event_record.direction =
         position_before.direction;

      event_record.volume_before =
         position_before.current_volume;

      event_record.stop_loss_before =
         position_before.current_stop_loss;

      event_record.take_profit_before =
         position_before.current_take_profit;

      double broker_volume =
         0.0;

      double broker_stop_loss =
         position_before.current_stop_loss;

      double broker_take_profit =
         position_before.current_take_profit;

      bool broker_position_exists =
         PositionSelectByTicket(
            position_before.position_ticket);

      event_record.broker_position_exists =
         broker_position_exists;

      if(broker_position_exists)
        {
         const string broker_symbol =
            PositionGetString(
               POSITION_SYMBOL);

         const ulong broker_magic =
            (ulong)PositionGetInteger(
               POSITION_MAGIC);

         broker_volume =
            PositionGetDouble(
               POSITION_VOLUME);

         broker_stop_loss =
            PositionGetDouble(
               POSITION_SL);

         broker_take_profit =
            PositionGetDouble(
               POSITION_TP);

         if(m_enforce_symbol_match &&
            broker_symbol !=
               m_symbol)
           {
            event_record.event_type =
               FTS_POSITION_TRANSACTION_EVENT_RECONCILIATION_REQUIRED;

            event_record.reconciliation_required =
               true;

            reconciliation_required =
               true;

            event_record.reason =
               "Matched broker position symbol differs from configured symbol.";
           }

         if(m_enforce_magic_match &&
            broker_magic !=
               m_magic_number)
           {
            event_record.event_type =
               FTS_POSITION_TRANSACTION_EVENT_RECONCILIATION_REQUIRED;

            event_record.reconciliation_required =
               true;

            reconciliation_required =
               true;

            event_record.reason =
               "Matched broker position magic differs from configured magic.";
           }
        }
      else
        {
         broker_volume =
            0.0;
        }

      event_record.volume_after =
         broker_volume;

      event_record.volume_change =
         broker_volume-
         position_before.current_volume;

      event_record.stop_loss_after =
         broker_stop_loss;

      event_record.take_profit_after =
         broker_take_profit;

      if(broker_volume >
          position_before.current_volume+
          FTS_POSITION_NUMERIC_EPSILON)
        {
         event_record.event_type =
            FTS_POSITION_TRANSACTION_EVENT_VOLUME_INCREASE_DETECTED;

         event_record.exposure_increased =
            true;

         event_record.reconciliation_required =
            true;

         reconciliation_required =
            true;

         // PGM-26 Phase 04 (F-008): provenance-matched growth fast path.
         // When the gate is on AND the increasing deal carries the managed
         // magic AND it arrives within the configured window after the last
         // management action, classify the growth as an expected execution
         // burst: the registry adopts broker volume, the reconciliation
         // flag is retained, but the engine withholds its conservative
         // safety veto (veto line reads exposure_increased &&
         // !expected_provenanced_growth). Provenance missing preserves the
         // legacy conservative veto.
         const bool provenance_matched_growth =
            m_allow_provenanced_volume_growth &&
            deal_metadata_available &&
            deal_magic ==
               (long)m_magic_number &&
            position_before.last_action_time > 0 &&
            (event_time-
                position_before.last_action_time) <=
               (datetime)m_provenanced_growth_window_seconds;

         if(provenance_matched_growth)
           {
            event_record.expected_provenanced_growth =
               true;

            managed_positions[managed_index].current_volume =
               broker_volume;

            event_record.reason =
               StringFormat(
                  "Broker position volume increase classified as provenance-matched growth (deal magic matched, within %d s window); registry volume adopted.",
                  m_provenanced_growth_window_seconds);
           }
         else
           {
            event_record.reason =
               "Broker position volume increased above managed position volume.";
           }

         managed_positions[managed_index].reconciliation_required =
            true;

         managed_positions[managed_index].state =
            FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED;
        }
      else
      if(broker_volume <
         position_before.current_volume-
         FTS_POSITION_NUMERIC_EPSILON)
        {
         event_record.exposure_reduced =
            true;

         if(broker_volume <=
            FTS_POSITION_NUMERIC_EPSILON)
           {
            event_record.event_type =
               FTS_POSITION_TRANSACTION_EVENT_FULL_CLOSE;

            if(deal_metadata_available &&
               (deal_entry ==
                  DEAL_ENTRY_OUT ||
                deal_entry ==
                  DEAL_ENTRY_OUT_BY))
              {
               event_record.event_type =
                  ResolveCloseEventType(
                     deal_reason);
              }

            managed_positions[managed_index].current_volume =
               0.0;

            managed_positions[managed_index].realized_closed_volume =
               managed_positions[managed_index].initial_volume;

            managed_positions[managed_index].broker_position_present =
               false;

            managed_positions[managed_index].active =
               false;

            managed_positions[managed_index].closed =
               true;

            managed_positions[managed_index].state =
               FTS_MANAGED_POSITION_CLOSED;

            managed_positions[managed_index].close_time =
               event_time;

            managed_positions[managed_index].last_refresh_time =
               event_time;
           }
         else
           {
            event_record.event_type =
               FTS_POSITION_TRANSACTION_EVENT_PARTIAL_CLOSE;

            managed_positions[managed_index].current_volume =
               broker_volume;

            managed_positions[managed_index].realized_closed_volume =
               MathMax(
                  0.0,
                  managed_positions[managed_index].initial_volume-
                  broker_volume);

            managed_positions[managed_index].state =
               FTS_MANAGED_POSITION_PARTIALLY_CLOSED;

            managed_positions[managed_index].last_refresh_time =
               event_time;
           }
        }
      else
        {
         const bool stop_loss_changed =
            MathAbs(
               broker_stop_loss-
               position_before.current_stop_loss) >
            FTS_POSITION_NUMERIC_EPSILON;

         const bool take_profit_changed =
            MathAbs(
               broker_take_profit-
               position_before.current_take_profit) >
            FTS_POSITION_NUMERIC_EPSILON;

         event_record.protection_changed =
            stop_loss_changed ||
            take_profit_changed;

         if(stop_loss_changed &&
            take_profit_changed)
           {
            event_record.event_type =
               FTS_POSITION_TRANSACTION_EVENT_SL_TP_MODIFIED;
           }
         else
         if(stop_loss_changed)
           {
            event_record.event_type =
               FTS_POSITION_TRANSACTION_EVENT_STOP_LOSS_MODIFIED;
           }
         else
         if(take_profit_changed)
           {
            event_record.event_type =
               FTS_POSITION_TRANSACTION_EVENT_TAKE_PROFIT_MODIFIED;
           }

         if(stop_loss_changed)
           {
            managed_positions[managed_index].current_stop_loss =
               broker_stop_loss;
           }

         if(take_profit_changed)
           {
            managed_positions[managed_index].current_take_profit =
               broker_take_profit;
           }

         if(stop_loss_changed ||
            take_profit_changed)
           {
            managed_positions[managed_index].last_refresh_time =
               event_time;
           }
        }

      if(event_record.reconciliation_required)
        {
         managed_positions[managed_index].reconciliation_required =
            true;

         managed_positions[managed_index].state =
            FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED;
        }

      if(event_record.event_type ==
         FTS_POSITION_TRANSACTION_EVENT_DEAL_ADDED &&
         deal_metadata_available &&
         (deal_entry ==
            DEAL_ENTRY_OUT ||
          deal_entry ==
            DEAL_ENTRY_OUT_BY))
        {
         if(event_record.volume_after <=
            FTS_POSITION_NUMERIC_EPSILON)
           {
            event_record.event_type =
               ResolveCloseEventType(
                  deal_reason);
           }
         else
           {
            event_record.event_type =
               FTS_POSITION_TRANSACTION_EVENT_PARTIAL_CLOSE;
           }
        }

      event_record.reason =
         StringLen(
            event_record.reason) > 0 ?
         event_record.reason :
         StringFormat(
            "Processed managed-position transaction as %s.",
            FTSPositionTransactionEventTypeToString(
               event_record.event_type));

      event_record.summary =
         StringFormat(
            "event_id=%I64u event=%s transaction_type=%d "
            "managed_id=%I64u ticket=%I64u position_id=%I64u "
            "order=%I64u deal=%I64u symbol=%s direction=%s "
            "volume_before=%.8f volume_after=%.8f volume_change=%.8f "
            "sl_before=%.10f sl_after=%.10f "
            "tp_before=%.10f tp_after=%.10f "
            "deal_entry=%d deal_reason=%d deal_type=%d "
            "matched=%s broker_exists=%s reduced=%s increased=%s "
            "protection_changed=%s reconciliation=%s",
            event_record.event_id,
            FTSPositionTransactionEventTypeToString(
               event_record.event_type),
            (int)event_record.transaction_type,
            event_record.managed_position_id,
            event_record.position_ticket,
            event_record.position_identifier,
            event_record.order_ticket,
            event_record.deal_ticket,
            event_record.symbol,
            FTSPositionDirectionToString(
               event_record.direction),
            event_record.volume_before,
            event_record.volume_after,
            event_record.volume_change,
            event_record.stop_loss_before,
            event_record.stop_loss_after,
            event_record.take_profit_before,
            event_record.take_profit_after,
            (int)event_record.deal_entry,
            (int)event_record.deal_reason,
            (int)event_record.deal_type,
            event_record.managed_position_matched ?
               "true" :
               "false",
            event_record.broker_position_exists ?
               "true" :
               "false",
            event_record.exposure_reduced ?
               "true" :
               "false",
            event_record.exposure_increased ?
               "true" :
               "false",
            event_record.protection_changed ?
               "true" :
               "false",
            event_record.reconciliation_required ?
               "true" :
               "false");

      event_record.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidatePositionTransactionEvent(
            event_record,
            validation_error))
        {
         event_record.valid =
            false;

         event_record.error_message =
            validation_error;

         error_message =
            validation_error;

         m_statistics.processing_failures++;

         m_statistics.latest_failure_time =
            event_time;

         m_statistics.last_error =
            error_message;

         return(false);
        }

      if(!ArchiveEvent(
            event_record,
            error_message))
        {
         m_statistics.processing_failures++;

         m_statistics.latest_failure_time =
            event_time;

         m_statistics.last_error =
            error_message;

         return(false);
        }

      UpdateStatistics(
         event_record);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all retained transaction events.                           |
   //+------------------------------------------------------------------+
   bool CopyEvents(
      SFTSPositionTransactionEvent &events[],
      int                          &copied_count,
      string                       &error_message)
     {
      ArrayFree(
         events);

      copied_count =
         0;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Trade Transaction Synchronizer is not initialized.";

         return(false);
        }

      if(m_event_count <= 0)
         return(true);

      if(ArrayResize(
            events,
            m_event_count) !=
         m_event_count)
        {
         error_message =
            "Unable to allocate copied position transaction events.";

         return(false);
        }

      for(int i = 0;
          i < m_event_count;
          i++)
        {
         events[i] =
            m_events[i];
        }

      copied_count =
         m_event_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest retained event.                                   |
   //+------------------------------------------------------------------+
   bool GetLatestEvent(
      SFTSPositionTransactionEvent &event_record,
      string                       &error_message)
     {
      event_record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Trade Transaction Synchronizer is not initialized.";

         return(false);
        }

      if(m_event_count <= 0)
        {
         error_message =
            "No position transaction event is available.";

         return(false);
        }

      event_record =
         m_events[m_event_count-1];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy transaction statistics.                                    |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSPositionTransactionStatistics &statistics,
      string                            &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Trade Transaction Synchronizer is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear retained transaction history without resetting counters.  |
   //+------------------------------------------------------------------+
   bool ClearEvents(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Trade Transaction Synchronizer is not initialized.";

         return(false);
        }

      ArrayFree(
         m_events);

      m_event_count =
         0;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset transaction statistics.                                   |
   //+------------------------------------------------------------------+
   bool ResetStatistics(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Trade Transaction Synchronizer is not initialized.";

         return(false);
        }

      m_statistics.Reset();

      m_statistics.initialization_time =
         FTSPositionSafeCurrentTime();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down synchronizer.                                         |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      ArrayFree(
         m_events);

      m_event_count =
         0;

      m_statistics.Reset();

      m_next_event_id =
         1;

      m_enforce_symbol_match =
         true;

      m_enforce_magic_match =
         true;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return retained event count.                                    |
   //+------------------------------------------------------------------+
   int EventCount()
     {
      return(m_event_count);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Phase 19 Part 7B - Reconciliation and Identifier Mapping         |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Maximum retained identifier mappings and reports.                |
//+------------------------------------------------------------------+
#define FTS_MAX_POSITION_IDENTIFIER_MAPPINGS      2000
#define FTS_MAX_POSITION_RECONCILIATION_ITEMS     4000

//+------------------------------------------------------------------+
//| Reconciliation item classification.                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_POSITION_RECONCILIATION_ITEM_TYPE
  {
   FTS_POSITION_RECONCILIATION_ITEM_NONE = 0,

   FTS_POSITION_RECONCILIATION_ITEM_MATCHED_BY_TICKET,
   FTS_POSITION_RECONCILIATION_ITEM_MATCHED_BY_IDENTIFIER,
   FTS_POSITION_RECONCILIATION_ITEM_TICKET_CHANGED,

   FTS_POSITION_RECONCILIATION_ITEM_VOLUME_MATCHED,
   FTS_POSITION_RECONCILIATION_ITEM_VOLUME_REDUCED,
   FTS_POSITION_RECONCILIATION_ITEM_VOLUME_INCREASED,

   FTS_POSITION_RECONCILIATION_ITEM_STOP_LOSS_CHANGED,
   FTS_POSITION_RECONCILIATION_ITEM_TAKE_PROFIT_CHANGED,
   FTS_POSITION_RECONCILIATION_ITEM_SL_TP_CHANGED,

   FTS_POSITION_RECONCILIATION_ITEM_POSITION_MISSING,
   FTS_POSITION_RECONCILIATION_ITEM_POSITION_CLOSED,

   FTS_POSITION_RECONCILIATION_ITEM_UNMANAGED_EXPOSURE,
   FTS_POSITION_RECONCILIATION_ITEM_IDENTIFIER_CONFLICT,
   FTS_POSITION_RECONCILIATION_ITEM_SYMBOL_MISMATCH,
   FTS_POSITION_RECONCILIATION_ITEM_MAGIC_MISMATCH,
   FTS_POSITION_RECONCILIATION_ITEM_DIRECTION_MISMATCH,

   FTS_POSITION_RECONCILIATION_ITEM_RECOVERED,
   FTS_POSITION_RECONCILIATION_ITEM_SAFETY_VETO,
   FTS_POSITION_RECONCILIATION_ITEM_ERROR
  };

//+------------------------------------------------------------------+
//| Convert reconciliation item type to text.                        |
//+------------------------------------------------------------------+
string FTSPositionReconciliationItemTypeToString(
   const ENUM_FTS_POSITION_RECONCILIATION_ITEM_TYPE item_type)
  {
   switch(item_type)
     {
      case FTS_POSITION_RECONCILIATION_ITEM_NONE:
         return("NONE");

      case FTS_POSITION_RECONCILIATION_ITEM_MATCHED_BY_TICKET:
         return("MATCHED_BY_TICKET");

      case FTS_POSITION_RECONCILIATION_ITEM_MATCHED_BY_IDENTIFIER:
         return("MATCHED_BY_IDENTIFIER");

      case FTS_POSITION_RECONCILIATION_ITEM_TICKET_CHANGED:
         return("TICKET_CHANGED");

      case FTS_POSITION_RECONCILIATION_ITEM_VOLUME_MATCHED:
         return("VOLUME_MATCHED");

      case FTS_POSITION_RECONCILIATION_ITEM_VOLUME_REDUCED:
         return("VOLUME_REDUCED");

      case FTS_POSITION_RECONCILIATION_ITEM_VOLUME_INCREASED:
         return("VOLUME_INCREASED");

      case FTS_POSITION_RECONCILIATION_ITEM_STOP_LOSS_CHANGED:
         return("STOP_LOSS_CHANGED");

      case FTS_POSITION_RECONCILIATION_ITEM_TAKE_PROFIT_CHANGED:
         return("TAKE_PROFIT_CHANGED");

      case FTS_POSITION_RECONCILIATION_ITEM_SL_TP_CHANGED:
         return("SL_TP_CHANGED");

      case FTS_POSITION_RECONCILIATION_ITEM_POSITION_MISSING:
         return("POSITION_MISSING");

      case FTS_POSITION_RECONCILIATION_ITEM_POSITION_CLOSED:
         return("POSITION_CLOSED");

      case FTS_POSITION_RECONCILIATION_ITEM_UNMANAGED_EXPOSURE:
         return("UNMANAGED_EXPOSURE");

      case FTS_POSITION_RECONCILIATION_ITEM_IDENTIFIER_CONFLICT:
         return("IDENTIFIER_CONFLICT");

      case FTS_POSITION_RECONCILIATION_ITEM_SYMBOL_MISMATCH:
         return("SYMBOL_MISMATCH");

      case FTS_POSITION_RECONCILIATION_ITEM_MAGIC_MISMATCH:
         return("MAGIC_MISMATCH");

      case FTS_POSITION_RECONCILIATION_ITEM_DIRECTION_MISMATCH:
         return("DIRECTION_MISMATCH");

      case FTS_POSITION_RECONCILIATION_ITEM_RECOVERED:
         return("RECOVERED");

      case FTS_POSITION_RECONCILIATION_ITEM_SAFETY_VETO:
         return("SAFETY_VETO");

      case FTS_POSITION_RECONCILIATION_ITEM_ERROR:
         return("ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Ticket-to-identifier mapping record.                             |
//+------------------------------------------------------------------+
struct SFTSPositionIdentifierMapRecord
  {
   ulong    map_id;

   ulong    managed_position_id;
   ulong    position_ticket;
   ulong    position_identifier;

   string   symbol;
   long     magic_number;

   datetime first_seen_time;
   datetime latest_seen_time;

   bool     active;
   bool     recovered;
   bool     valid;

   string   summary;
   string   error_message;

   void Reset()
     {
      map_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      position_identifier =
         0;

      symbol =
         "";

      magic_number =
         0;

      first_seen_time =
         0;

      latest_seen_time =
         0;

      active =
         false;

      recovered =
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
//| One reconciliation finding.                                     |
//+------------------------------------------------------------------+
struct SFTSPositionReconciliationItem
  {
   ulong                                          item_id;

   ENUM_FTS_POSITION_RECONCILIATION_ITEM_TYPE     item_type;

   ulong                                          managed_position_id;
   ulong                                          old_position_ticket;
   ulong                                          new_position_ticket;
   ulong                                          position_identifier;

   string                                         symbol;
   long                                           magic_number;

   ENUM_FTS_POSITION_DIRECTION                    direction;

   double                                         managed_volume;
   double                                         broker_volume;
   double                                         volume_difference;

   double                                         managed_stop_loss;
   double                                         broker_stop_loss;

   double                                         managed_take_profit;
   double                                         broker_take_profit;

   datetime                                       reconciliation_time;

   bool                                           matched;
   bool                                           recovered;
   bool                                           exposure_reduced;
   bool                                           exposure_increased;
   bool                                           protection_changed;
   bool                                           safety_veto;
   bool                                           resolved;
   bool                                           valid;

   string                                         reason;
   string                                         summary;
   string                                         error_message;

   void Reset()
     {
      item_id =
         0;

      item_type =
         FTS_POSITION_RECONCILIATION_ITEM_NONE;

      managed_position_id =
         0;

      old_position_ticket =
         0;

      new_position_ticket =
         0;

      position_identifier =
         0;

      symbol =
         "";

      magic_number =
         0;

      direction =
         FTS_POSITION_DIRECTION_NONE;

      managed_volume =
         0.0;

      broker_volume =
         0.0;

      volume_difference =
         0.0;

      managed_stop_loss =
         0.0;

      broker_stop_loss =
         0.0;

      managed_take_profit =
         0.0;

      broker_take_profit =
         0.0;

      reconciliation_time =
         0;

      matched =
         false;

      recovered =
         false;

      exposure_reduced =
         false;

      exposure_increased =
         false;

      protection_changed =
         false;

      safety_veto =
         false;

      resolved =
         false;

      valid =
         false;

      reason =
         "";

      summary =
         "";

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete reconciliation report.                                 |
//+------------------------------------------------------------------+
struct SFTSPositionReconciliationReport
  {
   ulong                                report_id;

   SFTSPositionReconciliationItem       items[];
   int                                  item_count;

   int                                  managed_positions_scanned;
   int                                  broker_positions_scanned;
   int                                  matched_positions;
   int                                  recovered_positions;
   int                                  closed_positions;
   int                                  unmanaged_positions;
   int                                  warning_count;
   int                                  error_count;

   datetime                             start_time;
   datetime                             completion_time;

   bool                                 reconciliation_required;
   bool                                 unresolved_exposure;
   bool                                 safety_veto;
   bool                                 successful;
   bool                                 valid;

   string                               summary;
   string                               error_message;

   void Reset()
     {
      report_id =
         0;

      ArrayFree(
         items);

      item_count =
         0;

      managed_positions_scanned =
         0;

      broker_positions_scanned =
         0;

      matched_positions =
         0;

      recovered_positions =
         0;

      closed_positions =
         0;

      unmanaged_positions =
         0;

      warning_count =
         0;

      error_count =
         0;

      start_time =
         0;

      completion_time =
         0;

      reconciliation_required =
         false;

      unresolved_exposure =
         false;

      safety_veto =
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
//| Reconciliation statistics.                                      |
//+------------------------------------------------------------------+
struct SFTSPositionReconciliationStatistics
  {
   ulong reports_created;
   ulong successful_reports;
   ulong failed_reports;

   ulong positions_matched_by_ticket;
   ulong positions_matched_by_identifier;
   ulong ticket_changes;
   ulong recovered_positions;
   ulong missing_positions;
   ulong closed_positions;

   ulong volume_reductions;
   ulong volume_increase_violations;

   ulong stop_loss_changes;
   ulong take_profit_changes;
   ulong combined_sl_tp_changes;

   ulong unmanaged_exposure_events;
   ulong identifier_conflicts;
   ulong safety_vetoes;

   datetime initialization_time;
   datetime latest_report_time;
   datetime latest_success_time;
   datetime latest_failure_time;

   string last_error;

   void Reset()
     {
      reports_created =
         0;

      successful_reports =
         0;

      failed_reports =
         0;

      positions_matched_by_ticket =
         0;

      positions_matched_by_identifier =
         0;

      ticket_changes =
         0;

      recovered_positions =
         0;

      missing_positions =
         0;

      closed_positions =
         0;

      volume_reductions =
         0;

      volume_increase_violations =
         0;

      stop_loss_changes =
         0;

      take_profit_changes =
         0;

      combined_sl_tp_changes =
         0;

      unmanaged_exposure_events =
         0;

      identifier_conflicts =
         0;

      safety_vetoes =
         0;

      initialization_time =
         0;

      latest_report_time =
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
//| Validate one identifier mapping.                                |
//+------------------------------------------------------------------+
bool FTSValidatePositionIdentifierMapRecord(
   SFTSPositionIdentifierMapRecord &record,
   string                          &error_message)
  {
   error_message =
      "";

   if(!record.valid)
     {
      error_message =
         "Position identifier mapping is not marked valid.";

      return(false);
     }

   if(record.map_id == 0 ||
      record.managed_position_id == 0 ||
      record.position_ticket == 0 ||
      record.position_identifier == 0)
     {
      error_message =
         "Position identifier mapping IDs are invalid.";

      return(false);
     }

   if(StringLen(
         record.symbol) == 0)
     {
      error_message =
         "Position identifier mapping symbol is empty.";

      return(false);
     }

   if(record.first_seen_time <= 0 ||
      record.latest_seen_time <= 0 ||
      record.latest_seen_time <
         record.first_seen_time)
     {
      error_message =
         "Position identifier mapping timestamps are invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate reconciliation item.                                   |
//+------------------------------------------------------------------+
bool FTSValidatePositionReconciliationItem(
   SFTSPositionReconciliationItem &item,
   string                         &error_message)
  {
   error_message =
      "";

   if(!item.valid)
     {
      error_message =
         "Position reconciliation item is not marked valid.";

      return(false);
     }

   if(item.item_id == 0 ||
      item.item_type <=
         FTS_POSITION_RECONCILIATION_ITEM_NONE ||
      item.item_type >
         FTS_POSITION_RECONCILIATION_ITEM_ERROR)
     {
      error_message =
         "Position reconciliation item identity is invalid.";

      return(false);
     }

   if(item.reconciliation_time <= 0)
     {
      error_message =
         "Position reconciliation time is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         item.managed_volume) ||
      !MathIsValidNumber(
         item.broker_volume) ||
      !MathIsValidNumber(
         item.volume_difference) ||
      !MathIsValidNumber(
         item.managed_stop_loss) ||
      !MathIsValidNumber(
         item.broker_stop_loss) ||
      !MathIsValidNumber(
         item.managed_take_profit) ||
      !MathIsValidNumber(
         item.broker_take_profit))
     {
      error_message =
         "Position reconciliation item contains invalid numeric values.";

      return(false);
     }

   if(item.exposure_increased &&
      item.broker_volume <=
         item.managed_volume+
         FTS_POSITION_NUMERIC_EPSILON)
     {
      error_message =
         "Reconciliation item marks exposure increase without increased broker volume.";

      return(false);
     }

   if(item.safety_veto &&
      !item.valid)
     {
      error_message =
         "Safety-veto reconciliation item is invalid.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Position ticket/identifier mapping store.                        |
//+------------------------------------------------------------------+
class CFTSPositionIdentifierMap
  {
private:
   SFTSPositionIdentifierMapRecord m_records[];

   int                             m_record_count;
   ulong                           m_next_map_id;
   bool                            m_initialized;

   int FindIndexByManagedIdInternal(
      const ulong managed_position_id)
     {
      if(managed_position_id == 0)
         return(-1);

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         if(!m_records[i].valid)
            continue;

         if(m_records[i].managed_position_id ==
            managed_position_id)
            return(i);
        }

      return(-1);
     }

   int FindIndexByTicketInternal(
      const ulong position_ticket)
     {
      if(position_ticket == 0)
         return(-1);

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         if(!m_records[i].valid)
            continue;

         if(m_records[i].position_ticket ==
            position_ticket)
            return(i);
        }

      return(-1);
     }

   int FindIndexByIdentifierInternal(
      const ulong position_identifier)
     {
      if(position_identifier == 0)
         return(-1);

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         if(!m_records[i].valid)
            continue;

         if(m_records[i].position_identifier ==
            position_identifier)
            return(i);
        }

      return(-1);
     }

public:
   CFTSPositionIdentifierMap()
     {
      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_map_id =
         1;

      m_initialized =
         false;
     }

   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Identifier Map is already initialized.";

         return(false);
        }

      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_map_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   bool RegisterOrUpdate(
      const ulong managed_position_id,
      const ulong position_ticket,
      const ulong position_identifier,
      const string symbol,
      const long magic_number,
      const bool recovered,
      SFTSPositionIdentifierMapRecord &record,
      string &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Identifier Map is not initialized.";

         return(false);
        }

      if(managed_position_id == 0 ||
         position_ticket == 0 ||
         position_identifier == 0 ||
         StringLen(
            symbol) == 0)
        {
         error_message =
            "Position identifier registration input is invalid.";

         return(false);
        }

      const int identifier_index =
         FindIndexByIdentifierInternal(
            position_identifier);

      if(identifier_index >= 0 &&
         m_records[identifier_index].managed_position_id !=
            managed_position_id)
        {
         error_message =
            "Broker position identifier is already mapped to another managed position.";

         return(false);
        }

      const int ticket_index =
         FindIndexByTicketInternal(
            position_ticket);

      if(ticket_index >= 0 &&
         m_records[ticket_index].managed_position_id !=
            managed_position_id)
        {
         error_message =
            "Broker position ticket is already mapped to another managed position.";

         return(false);
        }

      int record_index =
         FindIndexByManagedIdInternal(
            managed_position_id);

      const datetime current_time =
         FTSPositionSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve identifier-map timestamp.";

         return(false);
        }

      if(record_index < 0)
        {
         if(m_record_count >=
            FTS_MAX_POSITION_IDENTIFIER_MAPPINGS)
           {
            error_message =
               "Position Identifier Map reached maximum capacity.";

            return(false);
           }

         const int new_size =
            m_record_count+
            1;

         if(ArrayResize(
               m_records,
               new_size) !=
            new_size)
           {
            error_message =
               "Unable to expand Position Identifier Map.";

            return(false);
           }

         record_index =
            m_record_count;

         m_records[record_index].Reset();

         m_records[record_index].map_id =
            m_next_map_id;

         m_next_map_id++;

         m_records[record_index].first_seen_time =
            current_time;

         m_record_count =
            new_size;
        }

      m_records[record_index].managed_position_id =
         managed_position_id;

      m_records[record_index].position_ticket =
         position_ticket;

      m_records[record_index].position_identifier =
         position_identifier;

      m_records[record_index].symbol =
         symbol;

      m_records[record_index].magic_number =
         magic_number;

      m_records[record_index].latest_seen_time =
         current_time;

      m_records[record_index].active =
         true;

      m_records[record_index].recovered =
         recovered;

      m_records[record_index].summary =
         StringFormat(
            "map_id=%I64u managed_id=%I64u ticket=%I64u "
            "identifier=%I64u symbol=%s magic=%I64d "
            "active=true recovered=%s",
            m_records[record_index].map_id,
            m_records[record_index].managed_position_id,
            m_records[record_index].position_ticket,
            m_records[record_index].position_identifier,
            m_records[record_index].symbol,
            m_records[record_index].magic_number,
            m_records[record_index].recovered ?
               "true" :
               "false");

      m_records[record_index].valid =
         true;

      string validation_error =
         "";

      if(!FTSValidatePositionIdentifierMapRecord(
            m_records[record_index],
            validation_error))
        {
         m_records[record_index].valid =
            false;

         m_records[record_index].error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      record =
         m_records[record_index];

      return(true);
     }

   bool FindByManagedId(
      const ulong managed_position_id,
      SFTSPositionIdentifierMapRecord &record,
      string &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Identifier Map is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByManagedIdInternal(
            managed_position_id);

      if(index < 0)
        {
         error_message =
            "No identifier mapping exists for the managed position.";

         return(false);
        }

      record =
         m_records[index];

      return(true);
     }

   bool FindByTicket(
      const ulong position_ticket,
      SFTSPositionIdentifierMapRecord &record,
      string &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Identifier Map is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByTicketInternal(
            position_ticket);

      if(index < 0)
        {
         error_message =
            "No identifier mapping exists for the broker position ticket.";

         return(false);
        }

      record =
         m_records[index];

      return(true);
     }

   bool FindByIdentifier(
      const ulong position_identifier,
      SFTSPositionIdentifierMapRecord &record,
      string &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Identifier Map is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByIdentifierInternal(
            position_identifier);

      if(index < 0)
        {
         error_message =
            "No identifier mapping exists for the broker position identifier.";

         return(false);
        }

      record =
         m_records[index];

      return(true);
     }

   bool DeactivateByManagedId(
      const ulong managed_position_id,
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Identifier Map is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByManagedIdInternal(
            managed_position_id);

      if(index < 0)
        {
         error_message =
            "Cannot deactivate an unknown identifier mapping.";

         return(false);
        }

      m_records[index].active =
         false;

      m_records[index].latest_seen_time =
         FTSPositionSafeCurrentTime();

      return(true);
     }

   bool CopyAll(
      SFTSPositionIdentifierMapRecord &records[],
      int &copied_count,
      string &error_message)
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
            "Position Identifier Map is not initialized.";

         return(false);
        }

      if(m_record_count <= 0)
         return(true);

      if(ArrayResize(
            records,
            m_record_count) !=
         m_record_count)
        {
         error_message =
            "Unable to allocate identifier-map copy.";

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

   void Shutdown()
     {
      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_next_map_id =
         1;

      m_initialized =
         false;
     }

   int Count()
     {
      return(m_record_count);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Broker/internal reconciliation engine.                           |
//+------------------------------------------------------------------+
class CFTSPositionReconciliationEngine
  {
private:
   string                                m_symbol;
   ulong                                 m_magic_number;

   SFTSPositionManagementConfig          m_config;

   CFTSPositionIdentifierMap             m_identifier_map;

   SFTSPositionReconciliationStatistics  m_statistics;

   ulong                                 m_next_report_id;
   ulong                                 m_next_item_id;

   bool                                  m_initialized;

   bool AppendItem(
      SFTSPositionReconciliationReport &report,
      SFTSPositionReconciliationItem   &item,
      string                           &error_message)
     {
      error_message =
         "";

      string validation_error =
         "";

      if(!FTSValidatePositionReconciliationItem(
            item,
            validation_error))
        {
         error_message =
            StringFormat(
               "Cannot append invalid reconciliation item: %s",
               validation_error);

         return(false);
        }

      if(report.item_count >=
         FTS_MAX_POSITION_RECONCILIATION_ITEMS)
        {
         error_message =
            "Reconciliation report reached item capacity.";

         return(false);
        }

      const int new_size =
         report.item_count+
         1;

      if(ArrayResize(
            report.items,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand reconciliation report item storage.";

         return(false);
        }

      report.items[
         report.item_count] =
         item;

      report.item_count =
         new_size;

      return(true);
     }

   int FindManagedByTicket(
      const ulong ticket,
      SFTSManagedPosition &managed_positions[],
      const int managed_count)
     {
      if(ticket == 0)
         return(-1);

      for(int i = 0;
          i < managed_count;
          i++)
        {
         if(!managed_positions[i].valid)
            continue;

         if(managed_positions[i].position_ticket ==
            ticket)
            return(i);
        }

      return(-1);
     }

   int FindManagedById(
      const ulong managed_position_id,
      SFTSManagedPosition &managed_positions[],
      const int managed_count)
     {
      if(managed_position_id == 0)
         return(-1);

      for(int i = 0;
          i < managed_count;
          i++)
        {
         if(!managed_positions[i].valid)
            continue;

         if(managed_positions[i].managed_position_id ==
            managed_position_id)
            return(i);
        }

      return(-1);
     }

   bool CaptureLiveBrokerPosition(
      const int broker_index,
      ulong &ticket,
      ulong &identifier,
      string &symbol,
      ulong &magic_number,
      ENUM_FTS_POSITION_DIRECTION &direction,
      double &volume,
      double &stop_loss,
      double &take_profit,
      double &current_price,
      datetime &open_time,
      string &error_message)
     {
      ticket =
         0;

      identifier =
         0;

      symbol =
         "";

      magic_number =
         0;

      direction =
         FTS_POSITION_DIRECTION_NONE;

      volume =
         0.0;

      stop_loss =
         0.0;

      take_profit =
         0.0;

      current_price =
         0.0;

      open_time =
         0;

      error_message =
         "";

      ticket =
         PositionGetTicket(
            broker_index);

      if(ticket == 0)
        {
         error_message =
            "Unable to obtain broker position ticket by index.";

         return(false);
        }

      if(!PositionSelectByTicket(
            ticket))
        {
         error_message =
            "Unable to select broker position by ticket.";

         return(false);
        }

      identifier =
         (ulong)PositionGetInteger(
            POSITION_IDENTIFIER);

      symbol =
         PositionGetString(
            POSITION_SYMBOL);

      magic_number =
         (ulong)PositionGetInteger(
            POSITION_MAGIC);

      const ENUM_POSITION_TYPE position_type =
         (ENUM_POSITION_TYPE)PositionGetInteger(
            POSITION_TYPE);

      string direction_error =
         "";

      if(!FTSResolveBrokerPositionDirection(
            position_type,
            direction,
            direction_error))
        {
         error_message =
            direction_error;

         return(false);
        }

      volume =
         PositionGetDouble(
            POSITION_VOLUME);

      stop_loss =
         PositionGetDouble(
            POSITION_SL);

      take_profit =
         PositionGetDouble(
            POSITION_TP);

      current_price =
         PositionGetDouble(
            POSITION_PRICE_CURRENT);

      open_time =
         (datetime)PositionGetInteger(
            POSITION_TIME);

      if(identifier == 0 ||
         StringLen(
            symbol) == 0 ||
         !MathIsValidNumber(
            volume) ||
         volume <= 0.0 ||
         !MathIsValidNumber(
            current_price) ||
         current_price <= 0.0)
        {
         error_message =
            "Captured broker position contains invalid state.";

         return(false);
        }

      return(true);
     }

   bool AddSimpleItem(
      const ENUM_FTS_POSITION_RECONCILIATION_ITEM_TYPE item_type,
      SFTSManagedPosition                             &position,
      const ulong                                      old_ticket,
      const ulong                                      new_ticket,
      const ulong                                      identifier,
      const double                                     broker_volume,
      const double                                     broker_stop_loss,
      const double                                     broker_take_profit,
      const bool                                       matched,
      const bool                                       recovered,
      const bool                                       exposure_reduced,
      const bool                                       exposure_increased,
      const bool                                       protection_changed,
      const bool                                       safety_veto,
      const bool                                       resolved,
      const string                                     reason,
      SFTSPositionReconciliationReport                &report,
      string                                          &error_message)
     {
      SFTSPositionReconciliationItem item;
      item.Reset();

      if(m_next_item_id == 0)
        {
         error_message =
            "Reconciliation item identifier overflow.";

         return(false);
        }

      item.item_id =
         m_next_item_id;

      m_next_item_id++;

      item.item_type =
         item_type;

      item.managed_position_id =
         position.managed_position_id;

      item.old_position_ticket =
         old_ticket;

      item.new_position_ticket =
         new_ticket;

      item.position_identifier =
         identifier;

      item.symbol =
         position.symbol;

      item.magic_number =
         (long)m_magic_number;

      item.direction =
         position.direction;

      item.managed_volume =
         position.current_volume;

      item.broker_volume =
         broker_volume;

      item.volume_difference =
         broker_volume-
         position.current_volume;

      item.managed_stop_loss =
         position.current_stop_loss;

      item.broker_stop_loss =
         broker_stop_loss;

      item.managed_take_profit =
         position.current_take_profit;

      item.broker_take_profit =
         broker_take_profit;

      item.reconciliation_time =
         FTSPositionSafeCurrentTime();

      item.matched =
         matched;

      item.recovered =
         recovered;

      item.exposure_reduced =
         exposure_reduced;

      item.exposure_increased =
         exposure_increased;

      item.protection_changed =
         protection_changed;

      item.safety_veto =
         safety_veto;

      item.resolved =
         resolved;

      item.reason =
         reason;

      item.summary =
         StringFormat(
            "item_id=%I64u type=%s managed_id=%I64u "
            "old_ticket=%I64u new_ticket=%I64u identifier=%I64u "
            "symbol=%s direction=%s managed_volume=%.8f broker_volume=%.8f "
            "managed_sl=%.10f broker_sl=%.10f "
            "managed_tp=%.10f broker_tp=%.10f "
            "matched=%s recovered=%s reduced=%s increased=%s "
            "protection_changed=%s safety_veto=%s resolved=%s",
            item.item_id,
            FTSPositionReconciliationItemTypeToString(
               item.item_type),
            item.managed_position_id,
            item.old_position_ticket,
            item.new_position_ticket,
            item.position_identifier,
            item.symbol,
            FTSPositionDirectionToString(
               item.direction),
            item.managed_volume,
            item.broker_volume,
            item.managed_stop_loss,
            item.broker_stop_loss,
            item.managed_take_profit,
            item.broker_take_profit,
            item.matched ?
               "true" :
               "false",
            item.recovered ?
               "true" :
               "false",
            item.exposure_reduced ?
               "true" :
               "false",
            item.exposure_increased ?
               "true" :
               "false",
            item.protection_changed ?
               "true" :
               "false",
            item.safety_veto ?
               "true" :
               "false",
            item.resolved ?
               "true" :
               "false");

      item.valid =
         true;

      return(
         AppendItem(
            report,
            item,
            error_message));
     }

public:
   CFTSPositionReconciliationEngine()
     {
      m_symbol =
         "";

      m_magic_number =
         0;

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_report_id =
         1;

      m_next_item_id =
         1;

      m_initialized =
         false;
     }

   bool Initialize(
      const string                    symbol,
      SFTSPositionManagementConfig   &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Reconciliation Engine is already initialized.";

         return(false);
        }

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Position Reconciliation Engine symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(!m_identifier_map.Initialize(
            error_message))
         return(false);

      m_symbol =
         symbol;

      m_magic_number =
         configuration.magic_number;

      m_config =
         configuration;

      m_statistics.Reset();

      m_statistics.initialization_time =
         FTSPositionSafeCurrentTime();

      m_next_report_id =
         1;

      m_next_item_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   bool SeedMappings(
      SFTSManagedPosition &managed_positions[],
      const int managed_position_count,
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Reconciliation Engine is not initialized.";

         return(false);
        }

      if(managed_position_count < 0 ||
         managed_position_count >
            ArraySize(
               managed_positions))
        {
         error_message =
            "Managed-position count for identifier-map seeding is invalid.";

         return(false);
        }

      for(int i = 0;
          i < managed_position_count;
          i++)
        {
         if(!managed_positions[i].valid)
            continue;

         if(!managed_positions[i].broker_position_present ||
            managed_positions[i].closed)
            continue;

         if(!PositionSelectByTicket(
               managed_positions[i].position_ticket))
            continue;

         const ulong identifier =
            (ulong)PositionGetInteger(
               POSITION_IDENTIFIER);

         const ulong magic_number =
            (ulong)PositionGetInteger(
               POSITION_MAGIC);

         const string symbol =
            PositionGetString(
               POSITION_SYMBOL);

         if(identifier == 0)
            continue;

         SFTSPositionIdentifierMapRecord map_record;
         map_record.Reset();

         if(!m_identifier_map.RegisterOrUpdate(
               managed_positions[i].managed_position_id,
               managed_positions[i].position_ticket,
               identifier,
               symbol,
               (long)magic_number,
               managed_positions[i].recovered,
               map_record,
               error_message))
            return(false);
        }

      return(true);
     }

   bool Reconcile(
      SFTSManagedPosition              &managed_positions[],
      const int                         managed_position_count,
      SFTSPositionReconciliationReport &report,
      string                           &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Reconciliation Engine is not initialized.";

         return(false);
        }

      if(managed_position_count < 0 ||
         managed_position_count >
            ArraySize(
               managed_positions))
        {
         error_message =
            "Managed-position count supplied to reconciliation is invalid.";

         return(false);
        }

      if(m_next_report_id == 0)
        {
         error_message =
            "Reconciliation report identifier overflow.";

         return(false);
        }

      report.report_id =
         m_next_report_id;

      m_next_report_id++;

      report.start_time =
         FTSPositionSafeCurrentTime();

      report.managed_positions_scanned =
         managed_position_count;

      m_statistics.reports_created++;

      if(!SeedMappings(
            managed_positions,
            managed_position_count,
            error_message))
        {
         report.error_message =
            error_message;

         report.error_count++;

         report.safety_veto =
            true;

         report.reconciliation_required =
            true;

         report.successful =
            false;

         report.valid =
            true;

         m_statistics.failed_reports++;

         m_statistics.latest_failure_time =
            FTSPositionSafeCurrentTime();

         m_statistics.last_error =
            error_message;

         return(false);
        }

      for(int i = 0;
          i < managed_position_count;
          i++)
        {
         if(!managed_positions[i].valid)
            continue;

         if(managed_positions[i].closed)
            continue;

         const ulong original_ticket =
            managed_positions[i].position_ticket;

         bool matched =
            PositionSelectByTicket(
               original_ticket);

         ulong broker_ticket =
            original_ticket;

         ulong broker_identifier =
            0;

         double broker_volume =
            0.0;

         double broker_stop_loss =
            0.0;

         double broker_take_profit =
            0.0;

         double broker_current_price =
            0.0;

         ENUM_FTS_POSITION_DIRECTION broker_direction =
            FTS_POSITION_DIRECTION_NONE;

         if(matched)
           {
            broker_identifier =
               (ulong)PositionGetInteger(
                  POSITION_IDENTIFIER);

            broker_volume =
               PositionGetDouble(
                  POSITION_VOLUME);

            broker_stop_loss =
               PositionGetDouble(
                  POSITION_SL);

            broker_take_profit =
               PositionGetDouble(
                  POSITION_TP);

            broker_current_price =
               PositionGetDouble(
                  POSITION_PRICE_CURRENT);

            const ENUM_POSITION_TYPE broker_type =
               (ENUM_POSITION_TYPE)PositionGetInteger(
                  POSITION_TYPE);

            string direction_error =
               "";

            if(!FTSResolveBrokerPositionDirection(
                  broker_type,
                  broker_direction,
                  direction_error))
              {
               matched =
                  false;
              }
           }

         if(!matched)
           {
            SFTSPositionIdentifierMapRecord map_record;
            map_record.Reset();

            string map_error =
               "";

            if(m_identifier_map.FindByManagedId(
                  managed_positions[i].managed_position_id,
                  map_record,
                  map_error))
              {
               const int total_positions =
                  PositionsTotal();

               for(int broker_index = 0;
                   broker_index < total_positions;
                   broker_index++)
                 {
                  ulong candidate_ticket =
                     0;

                  ulong candidate_identifier =
                     0;

                  string candidate_symbol =
                     "";

                  ulong candidate_magic =
                     0;

                  ENUM_FTS_POSITION_DIRECTION candidate_direction =
                     FTS_POSITION_DIRECTION_NONE;

                  double candidate_volume =
                     0.0;

                  double candidate_sl =
                     0.0;

                  double candidate_tp =
                     0.0;

                  double candidate_price =
                     0.0;

                  datetime candidate_open_time =
                     0;

                  string capture_error =
                     "";

                  if(!CaptureLiveBrokerPosition(
                        broker_index,
                        candidate_ticket,
                        candidate_identifier,
                        candidate_symbol,
                        candidate_magic,
                        candidate_direction,
                        candidate_volume,
                        candidate_sl,
                        candidate_tp,
                        candidate_price,
                        candidate_open_time,
                        capture_error))
                     continue;

                  if(candidate_identifier !=
                     map_record.position_identifier)
                     continue;

                  if(candidate_symbol !=
                     m_symbol)
                     continue;

                  if(m_config.enforce_magic_match &&
                     candidate_magic !=
                        m_magic_number)
                     continue;

                  matched =
                     true;

                  broker_ticket =
                     candidate_ticket;

                  broker_identifier =
                     candidate_identifier;

                  broker_volume =
                     candidate_volume;

                  broker_stop_loss =
                     candidate_sl;

                  broker_take_profit =
                     candidate_tp;

                  broker_current_price =
                     candidate_price;

                  broker_direction =
                     candidate_direction;

                  break;
                 }
              }
           }

         if(!matched)
           {
            if(!AddSimpleItem(
                  FTS_POSITION_RECONCILIATION_ITEM_POSITION_MISSING,
                  managed_positions[i],
                  original_ticket,
                  0,
                  0,
                  0.0,
                  managed_positions[i].current_stop_loss,
                  managed_positions[i].current_take_profit,
                  false,
                  false,
                  true,
                  false,
                  false,
                  false,
                  true,
                  "Managed broker position is no longer present.",
                  report,
                  error_message))
              {
               report.error_count++;
               report.safety_veto = true;
               break;
              }

            managed_positions[i].current_volume =
               0.0;

            managed_positions[i].realized_closed_volume =
               managed_positions[i].initial_volume;

            managed_positions[i].broker_position_present =
               false;

            managed_positions[i].active =
               false;

            managed_positions[i].closed =
               true;

            managed_positions[i].state =
               FTS_MANAGED_POSITION_CLOSED;

            managed_positions[i].close_time =
               FTSPositionSafeCurrentTime();

            managed_positions[i].last_refresh_time =
               managed_positions[i].close_time;

            m_identifier_map.DeactivateByManagedId(
               managed_positions[i].managed_position_id,
               error_message);

            report.closed_positions++;

            m_statistics.missing_positions++;
            m_statistics.closed_positions++;

            continue;
           }

         report.matched_positions++;

         const bool ticket_changed =
            broker_ticket !=
            original_ticket;

         if(ticket_changed)
           {
            if(!AddSimpleItem(
                  FTS_POSITION_RECONCILIATION_ITEM_TICKET_CHANGED,
                  managed_positions[i],
                  original_ticket,
                  broker_ticket,
                  broker_identifier,
                  broker_volume,
                  broker_stop_loss,
                  broker_take_profit,
                  true,
                  true,
                  false,
                  false,
                  false,
                  false,
                  true,
                  "Broker position ticket changed but identifier continuity was proven.",
                  report,
                  error_message))
              {
               report.error_count++;
               report.safety_veto = true;
               break;
              }

            managed_positions[i].position_ticket =
               broker_ticket;

            managed_positions[i].recovered =
               true;

            managed_positions[i].state =
               FTS_MANAGED_POSITION_RECOVERED;

            report.recovered_positions++;

            m_statistics.ticket_changes++;
            m_statistics.recovered_positions++;
            m_statistics.positions_matched_by_identifier++;
           }
         else
           {
            m_statistics.positions_matched_by_ticket++;
           }

         SFTSPositionIdentifierMapRecord map_record;
         map_record.Reset();

         if(!m_identifier_map.RegisterOrUpdate(
               managed_positions[i].managed_position_id,
               broker_ticket,
               broker_identifier,
               managed_positions[i].symbol,
               (long)m_magic_number,
               ticket_changed ||
               managed_positions[i].recovered,
               map_record,
               error_message))
           {
            report.error_count++;
            report.safety_veto = true;
            break;
           }

         if(broker_direction !=
            managed_positions[i].direction)
           {
            if(!AddSimpleItem(
                  FTS_POSITION_RECONCILIATION_ITEM_DIRECTION_MISMATCH,
                  managed_positions[i],
                  original_ticket,
                  broker_ticket,
                  broker_identifier,
                  broker_volume,
                  broker_stop_loss,
                  broker_take_profit,
                  true,
                  ticket_changed,
                  false,
                  false,
                  false,
                  true,
                  false,
                  "Broker position direction differs from managed-position direction.",
                  report,
                  error_message))
              {
               report.error_count++;
               break;
              }

            managed_positions[i].reconciliation_required =
               true;

            managed_positions[i].state =
               FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED;

            report.warning_count++;
            report.safety_veto = true;
            report.reconciliation_required = true;

            m_statistics.safety_vetoes++;

            continue;
           }

         if(broker_volume >
            managed_positions[i].initial_volume+
            FTS_POSITION_NUMERIC_EPSILON ||
            broker_volume >
            managed_positions[i].current_volume+
            FTS_POSITION_NUMERIC_EPSILON)
           {
            if(!AddSimpleItem(
                  FTS_POSITION_RECONCILIATION_ITEM_VOLUME_INCREASED,
                  managed_positions[i],
                  original_ticket,
                  broker_ticket,
                  broker_identifier,
                  broker_volume,
                  broker_stop_loss,
                  broker_take_profit,
                  true,
                  ticket_changed,
                  false,
                  true,
                  false,
                  true,
                  false,
                  "Broker position volume exceeds managed or initially authorized volume.",
                  report,
                  error_message))
              {
               report.error_count++;
               break;
              }

            managed_positions[i].reconciliation_required =
               true;

            managed_positions[i].state =
               FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED;

            report.warning_count++;
            report.safety_veto = true;
            report.reconciliation_required = true;

            m_statistics.volume_increase_violations++;
            m_statistics.safety_vetoes++;

            continue;
           }

         const bool volume_reduced =
            broker_volume <
            managed_positions[i].current_volume-
            FTS_POSITION_NUMERIC_EPSILON;

         if(volume_reduced)
           {
            if(!AddSimpleItem(
                  FTS_POSITION_RECONCILIATION_ITEM_VOLUME_REDUCED,
                  managed_positions[i],
                  original_ticket,
                  broker_ticket,
                  broker_identifier,
                  broker_volume,
                  broker_stop_loss,
                  broker_take_profit,
                  true,
                  ticket_changed,
                  true,
                  false,
                  false,
                  false,
                  true,
                  "Broker position volume was reduced.",
                  report,
                  error_message))
              {
               report.error_count++;
               break;
              }

            managed_positions[i].current_volume =
               broker_volume;

            managed_positions[i].realized_closed_volume =
               MathMax(
                  0.0,
                  managed_positions[i].initial_volume-
                  broker_volume);

            managed_positions[i].state =
               FTS_MANAGED_POSITION_PARTIALLY_CLOSED;

            m_statistics.volume_reductions++;
           }

         const bool stop_loss_changed =
            MathAbs(
               broker_stop_loss-
               managed_positions[i].current_stop_loss) >
            FTS_POSITION_NUMERIC_EPSILON;

         const bool take_profit_changed =
            MathAbs(
               broker_take_profit-
               managed_positions[i].current_take_profit) >
            FTS_POSITION_NUMERIC_EPSILON;

         if(stop_loss_changed ||
            take_profit_changed)
           {
            ENUM_FTS_POSITION_RECONCILIATION_ITEM_TYPE item_type =
               FTS_POSITION_RECONCILIATION_ITEM_SL_TP_CHANGED;

            if(stop_loss_changed &&
               !take_profit_changed)
               item_type =
                  FTS_POSITION_RECONCILIATION_ITEM_STOP_LOSS_CHANGED;
            else
            if(!stop_loss_changed &&
               take_profit_changed)
               item_type =
                  FTS_POSITION_RECONCILIATION_ITEM_TAKE_PROFIT_CHANGED;

            if(!AddSimpleItem(
                  item_type,
                  managed_positions[i],
                  original_ticket,
                  broker_ticket,
                  broker_identifier,
                  broker_volume,
                  broker_stop_loss,
                  broker_take_profit,
                  true,
                  ticket_changed,
                  volume_reduced,
                  false,
                  true,
                  false,
                  true,
                  "Broker protection values differ from managed-position values.",
                  report,
                  error_message))
              {
               report.error_count++;
               break;
              }

            if(stop_loss_changed)
              {
               managed_positions[i].current_stop_loss =
                  broker_stop_loss;

               m_statistics.stop_loss_changes++;
              }

            if(take_profit_changed)
              {
               managed_positions[i].current_take_profit =
                  broker_take_profit;

               m_statistics.take_profit_changes++;
              }

            if(stop_loss_changed &&
               take_profit_changed)
               m_statistics.combined_sl_tp_changes++;
           }

         managed_positions[i].current_price =
            broker_current_price;

         managed_positions[i].current_profit_price =
            managed_positions[i].direction ==
               FTS_POSITION_DIRECTION_BUY ?
            broker_current_price-
               managed_positions[i].initial_entry_price :
            managed_positions[i].initial_entry_price-
               broker_current_price;

         managed_positions[i].current_risk_reward =
            managed_positions[i].initial_risk_distance_price >
               FTS_POSITION_NUMERIC_EPSILON ?
            managed_positions[i].current_profit_price/
               managed_positions[i].initial_risk_distance_price :
            0.0;

         managed_positions[i].broker_position_present =
            true;

         managed_positions[i].active =
            broker_volume >
            FTS_POSITION_NUMERIC_EPSILON;

         managed_positions[i].closed =
            !managed_positions[i].active;

         managed_positions[i].last_refresh_time =
            FTSPositionSafeCurrentTime();

         if(!managed_positions[i].reconciliation_required)
           {
            if(volume_reduced)
               managed_positions[i].state =
                  FTS_MANAGED_POSITION_PARTIALLY_CLOSED;
            else
            if(ticket_changed)
               managed_positions[i].state =
                  FTS_MANAGED_POSITION_RECOVERED;
            else
               managed_positions[i].state =
                  FTS_MANAGED_POSITION_ACTIVE;
           }
        }

      const int broker_total =
         PositionsTotal();

      report.broker_positions_scanned =
         broker_total;

      for(int broker_index = 0;
          broker_index < broker_total;
          broker_index++)
        {
         ulong broker_ticket =
            0;

         ulong broker_identifier =
            0;

         string broker_symbol =
            "";

         ulong broker_magic =
            0;

         ENUM_FTS_POSITION_DIRECTION broker_direction =
            FTS_POSITION_DIRECTION_NONE;

         double broker_volume =
            0.0;

         double broker_stop_loss =
            0.0;

         double broker_take_profit =
            0.0;

         double broker_current_price =
            0.0;

         datetime broker_open_time =
            0;

         string capture_error =
            "";

         if(!CaptureLiveBrokerPosition(
               broker_index,
               broker_ticket,
               broker_identifier,
               broker_symbol,
               broker_magic,
               broker_direction,
               broker_volume,
               broker_stop_loss,
               broker_take_profit,
               broker_current_price,
               broker_open_time,
               capture_error))
            continue;

         if(broker_symbol !=
            m_symbol)
            continue;

         if(m_config.enforce_magic_match &&
            broker_magic !=
               m_magic_number)
            continue;

         int managed_index =
            FindManagedByTicket(
               broker_ticket,
               managed_positions,
               managed_position_count);

         if(managed_index >= 0)
            continue;

         SFTSPositionIdentifierMapRecord map_record;
         map_record.Reset();

         string map_error =
            "";

         if(m_identifier_map.FindByIdentifier(
               broker_identifier,
               map_record,
               map_error))
           {
            managed_index =
               FindManagedById(
                  map_record.managed_position_id,
                  managed_positions,
                  managed_position_count);

            if(managed_index >= 0)
               continue;
           }

         SFTSManagedPosition unmanaged_placeholder;
         unmanaged_placeholder.Reset();

         unmanaged_placeholder.managed_position_id =
            0;

         unmanaged_placeholder.position_ticket =
            broker_ticket;

         unmanaged_placeholder.symbol =
            broker_symbol;

         unmanaged_placeholder.direction =
            broker_direction;

         unmanaged_placeholder.current_volume =
            broker_volume;

         unmanaged_placeholder.current_stop_loss =
            broker_stop_loss;

         unmanaged_placeholder.current_take_profit =
            broker_take_profit;

         if(m_next_item_id == 0)
           {
            report.error_count++;
            report.safety_veto = true;
            break;
           }

         SFTSPositionReconciliationItem unmanaged_item;
         unmanaged_item.Reset();

         unmanaged_item.item_id =
            m_next_item_id;

         m_next_item_id++;

         unmanaged_item.item_type =
            FTS_POSITION_RECONCILIATION_ITEM_UNMANAGED_EXPOSURE;

         unmanaged_item.managed_position_id =
            0;

         unmanaged_item.old_position_ticket =
            0;

         unmanaged_item.new_position_ticket =
            broker_ticket;

         unmanaged_item.position_identifier =
            broker_identifier;

         unmanaged_item.symbol =
            broker_symbol;

         unmanaged_item.magic_number =
            (long)broker_magic;

         unmanaged_item.direction =
            broker_direction;

         unmanaged_item.managed_volume =
            0.0;

         unmanaged_item.broker_volume =
            broker_volume;

         unmanaged_item.volume_difference =
            broker_volume;

         unmanaged_item.managed_stop_loss =
            0.0;

         unmanaged_item.broker_stop_loss =
            broker_stop_loss;

         unmanaged_item.managed_take_profit =
            0.0;

         unmanaged_item.broker_take_profit =
            broker_take_profit;

         unmanaged_item.reconciliation_time =
            FTSPositionSafeCurrentTime();

         unmanaged_item.matched =
            false;

         unmanaged_item.recovered =
            false;

         unmanaged_item.exposure_reduced =
            false;

         unmanaged_item.exposure_increased =
            true;

         unmanaged_item.protection_changed =
            false;

         unmanaged_item.safety_veto =
            true;

         unmanaged_item.resolved =
            false;

         unmanaged_item.reason =
            "Broker exposure matches configured symbol and magic but has no managed execution provenance.";

         unmanaged_item.summary =
            StringFormat(
               "item_id=%I64u type=UNMANAGED_EXPOSURE ticket=%I64u "
               "identifier=%I64u symbol=%s magic=%I64u direction=%s "
               "broker_volume=%.8f sl=%.10f tp=%.10f safety_veto=true",
               unmanaged_item.item_id,
               broker_ticket,
               broker_identifier,
               broker_symbol,
               broker_magic,
               FTSPositionDirectionToString(
                  broker_direction),
               broker_volume,
               broker_stop_loss,
               broker_take_profit);

         unmanaged_item.valid =
            true;

         if(!AppendItem(
               report,
               unmanaged_item,
               error_message))
           {
            report.error_count++;
            report.safety_veto = true;
            break;
           }

         report.unmanaged_positions++;
         report.warning_count++;
         report.unresolved_exposure = true;
         report.reconciliation_required = true;
         report.safety_veto = true;

         m_statistics.unmanaged_exposure_events++;
         m_statistics.safety_vetoes++;
        }

      report.completion_time =
         FTSPositionSafeCurrentTime();

      report.successful =
         report.error_count == 0 &&
         !report.unresolved_exposure &&
         !report.safety_veto;

      report.valid =
         true;

      report.summary =
         StringFormat(
            "report_id=%I64u managed_scanned=%d broker_scanned=%d "
            "matched=%d recovered=%d closed=%d unmanaged=%d "
            "warnings=%d errors=%d reconciliation_required=%s "
            "unresolved_exposure=%s safety_veto=%s successful=%s",
            report.report_id,
            report.managed_positions_scanned,
            report.broker_positions_scanned,
            report.matched_positions,
            report.recovered_positions,
            report.closed_positions,
            report.unmanaged_positions,
            report.warning_count,
            report.error_count,
            report.reconciliation_required ?
               "true" :
               "false",
            report.unresolved_exposure ?
               "true" :
               "false",
            report.safety_veto ?
               "true" :
               "false",
            report.successful ?
               "true" :
               "false");

      m_statistics.latest_report_time =
         report.completion_time;

      if(report.successful)
        {
         m_statistics.successful_reports++;

         m_statistics.latest_success_time =
            report.completion_time;
        }
      else
        {
         m_statistics.failed_reports++;

         m_statistics.latest_failure_time =
            report.completion_time;

         m_statistics.last_error =
            report.error_message;
        }

      return(report.successful);
     }

   bool GetIdentifierMap(
      SFTSPositionIdentifierMapRecord &records[],
      int &copied_count,
      string &error_message)
     {
      return(
         m_identifier_map.CopyAll(
            records,
            copied_count,
            error_message));
     }

   bool GetStatistics(
      SFTSPositionReconciliationStatistics &statistics,
      string &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Reconciliation Engine is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(true);
     }

   bool HasSafetyVeto(
      SFTSPositionReconciliationReport &report)
     {
      if(!report.valid)
         return(true);

      return(
         report.safety_veto ||
         report.unresolved_exposure ||
         report.error_count > 0);
     }

   bool ResetStatistics(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Reconciliation Engine is not initialized.";

         return(false);
        }

      m_statistics.Reset();

      m_statistics.initialization_time =
         FTSPositionSafeCurrentTime();

      return(true);
     }

   void Shutdown()
     {
      m_identifier_map.Shutdown();

      m_symbol =
         "";

      m_magic_number =
         0;

      m_config.SetDefaults();

      m_statistics.Reset();

      m_next_report_id =
         1;

      m_next_item_id =
         1;

      m_initialized =
         false;
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Phase 19 Part 7C - Action History and Statistics                 |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Rejection-reason statistics.                                     |
//+------------------------------------------------------------------+
struct SFTSPositionRejectionStatistics
  {
   ulong total_rejections;

   ulong invalid_configuration;
   ulong engine_not_operational;
   ulong invalid_execution_record;
   ulong execution_not_successful;
   ulong position_ticket_missing;
   ulong position_not_found;
   ulong symbol_mismatch;
   ulong magic_mismatch;
   ulong direction_mismatch;
   ulong duplicate_registration;
   ulong duplicate_action;
   ulong invalid_position;
   ulong invalid_action;
   ulong invalid_volume;
   ulong close_volume_too_large;
   ulong remaining_volume_too_small;
   ulong volume_step_invalid;
   ulong exposure_increase;
   ulong invalid_price;
   ulong invalid_stop_loss;
   ulong invalid_take_profit;
   ulong stop_worsens_protection;
   ulong stop_not_improved_enough;
   ulong break_even_not_triggered;
   ulong break_even_already_applied;
   ulong trailing_not_triggered;
   ulong partial_exit_not_triggered;
   ulong partial_exit_already_applied;
   ulong stop_level_violation;
   ulong freeze_level_violation;
   ulong market_closed;
   ulong trading_disabled;
   ulong no_connection;
   ulong trade_context_busy;
   ulong invalid_request;
   ulong order_check_failed;
   ulong order_send_failed;
   ulong retry_exhausted;
   ulong timeout;
   ulong recovery_required;
   ulong unmanaged_exposure;
   ulong internal_error;

   ENUM_FTS_POSITION_REJECTION_REASON latest_reason;
   datetime                           latest_rejection_time;

   void Reset()
     {
      total_rejections =
         0;

      invalid_configuration =
         0;

      engine_not_operational =
         0;

      invalid_execution_record =
         0;

      execution_not_successful =
         0;

      position_ticket_missing =
         0;

      position_not_found =
         0;

      symbol_mismatch =
         0;

      magic_mismatch =
         0;

      direction_mismatch =
         0;

      duplicate_registration =
         0;

      duplicate_action =
         0;

      invalid_position =
         0;

      invalid_action =
         0;

      invalid_volume =
         0;

      close_volume_too_large =
         0;

      remaining_volume_too_small =
         0;

      volume_step_invalid =
         0;

      exposure_increase =
         0;

      invalid_price =
         0;

      invalid_stop_loss =
         0;

      invalid_take_profit =
         0;

      stop_worsens_protection =
         0;

      stop_not_improved_enough =
         0;

      break_even_not_triggered =
         0;

      break_even_already_applied =
         0;

      trailing_not_triggered =
         0;

      partial_exit_not_triggered =
         0;

      partial_exit_already_applied =
         0;

      stop_level_violation =
         0;

      freeze_level_violation =
         0;

      market_closed =
         0;

      trading_disabled =
         0;

      no_connection =
         0;

      trade_context_busy =
         0;

      invalid_request =
         0;

      order_check_failed =
         0;

      order_send_failed =
         0;

      retry_exhausted =
         0;

      timeout =
         0;

      recovery_required =
         0;

      unmanaged_exposure =
         0;

      internal_error =
         0;

      latest_reason =
         FTS_POSITION_REJECTION_NONE;

      latest_rejection_time =
         0;
     }
  };

//+------------------------------------------------------------------+
//| Action latency statistics.                                       |
//+------------------------------------------------------------------+
struct SFTSPositionLatencyStatistics
  {
   ulong  sample_count;

   ulong  minimum_microseconds;
   ulong  maximum_microseconds;
   double cumulative_microseconds;
   double average_microseconds;

   datetime latest_sample_time;

   void Reset()
     {
      sample_count =
         0;

      minimum_microseconds =
         0;

      maximum_microseconds =
         0;

      cumulative_microseconds =
         0.0;

      average_microseconds =
         0.0;

      latest_sample_time =
         0;
     }
  };

//+------------------------------------------------------------------+
//| Public history snapshot.                                         |
//+------------------------------------------------------------------+
struct SFTSPositionActionHistorySnapshot
  {
   int      record_count;
   int      capacity;
   ulong    oldest_record_id;
   ulong    latest_record_id;
   ulong    latest_action_id;

   datetime oldest_archive_time;
   datetime latest_archive_time;

   bool     at_capacity;
   bool     initialized;
   bool     valid;

   string   last_error;

   void Reset()
     {
      record_count =
         0;

      capacity =
         FTS_MAX_POSITION_ACTION_RECORDS;

      oldest_record_id =
         0;

      latest_record_id =
         0;

      latest_action_id =
         0;

      oldest_archive_time =
         0;

      latest_archive_time =
         0;

      at_capacity =
         false;

      initialized =
         false;

      valid =
         false;

      last_error =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Increment rejection statistics by reason.                        |
//+------------------------------------------------------------------+
void FTSIncrementPositionRejectionStatistic(
   const ENUM_FTS_POSITION_REJECTION_REASON reason,
   SFTSPositionRejectionStatistics         &statistics,
   const datetime                           event_time)
  {
   if(reason ==
      FTS_POSITION_REJECTION_NONE)
      return;

   statistics.total_rejections++;

   statistics.latest_reason =
      reason;

   statistics.latest_rejection_time =
      event_time;

   switch(reason)
     {
      case FTS_POSITION_REJECTION_INVALID_CONFIGURATION:
         statistics.invalid_configuration++;
         break;

      case FTS_POSITION_REJECTION_ENGINE_NOT_OPERATIONAL:
         statistics.engine_not_operational++;
         break;

      case FTS_POSITION_REJECTION_INVALID_EXECUTION_RECORD:
         statistics.invalid_execution_record++;
         break;

      case FTS_POSITION_REJECTION_EXECUTION_NOT_SUCCESSFUL:
         statistics.execution_not_successful++;
         break;

      case FTS_POSITION_REJECTION_POSITION_TICKET_MISSING:
         statistics.position_ticket_missing++;
         break;

      case FTS_POSITION_REJECTION_POSITION_NOT_FOUND:
         statistics.position_not_found++;
         break;

      case FTS_POSITION_REJECTION_SYMBOL_MISMATCH:
         statistics.symbol_mismatch++;
         break;

      case FTS_POSITION_REJECTION_MAGIC_MISMATCH:
         statistics.magic_mismatch++;
         break;

      case FTS_POSITION_REJECTION_DIRECTION_MISMATCH:
         statistics.direction_mismatch++;
         break;

      case FTS_POSITION_REJECTION_DUPLICATE_REGISTRATION:
         statistics.duplicate_registration++;
         break;

      case FTS_POSITION_REJECTION_DUPLICATE_ACTION:
         statistics.duplicate_action++;
         break;

      case FTS_POSITION_REJECTION_INVALID_POSITION:
         statistics.invalid_position++;
         break;

      case FTS_POSITION_REJECTION_INVALID_ACTION:
         statistics.invalid_action++;
         break;

      case FTS_POSITION_REJECTION_INVALID_VOLUME:
         statistics.invalid_volume++;
         break;

      case FTS_POSITION_REJECTION_CLOSE_VOLUME_TOO_LARGE:
         statistics.close_volume_too_large++;
         break;

      case FTS_POSITION_REJECTION_REMAINING_VOLUME_TOO_SMALL:
         statistics.remaining_volume_too_small++;
         break;

      case FTS_POSITION_REJECTION_VOLUME_STEP_INVALID:
         statistics.volume_step_invalid++;
         break;

      case FTS_POSITION_REJECTION_EXPOSURE_INCREASE:
         statistics.exposure_increase++;
         break;

      case FTS_POSITION_REJECTION_INVALID_PRICE:
         statistics.invalid_price++;
         break;

      case FTS_POSITION_REJECTION_INVALID_STOP_LOSS:
         statistics.invalid_stop_loss++;
         break;

      case FTS_POSITION_REJECTION_INVALID_TAKE_PROFIT:
         statistics.invalid_take_profit++;
         break;

      case FTS_POSITION_REJECTION_STOP_WORSENS_PROTECTION:
         statistics.stop_worsens_protection++;
         break;

      case FTS_POSITION_REJECTION_STOP_NOT_IMPROVED_ENOUGH:
         statistics.stop_not_improved_enough++;
         break;

      case FTS_POSITION_REJECTION_BREAK_EVEN_NOT_TRIGGERED:
         statistics.break_even_not_triggered++;
         break;

      case FTS_POSITION_REJECTION_BREAK_EVEN_ALREADY_APPLIED:
         statistics.break_even_already_applied++;
         break;

      case FTS_POSITION_REJECTION_TRAILING_NOT_TRIGGERED:
         statistics.trailing_not_triggered++;
         break;

      case FTS_POSITION_REJECTION_PARTIAL_EXIT_NOT_TRIGGERED:
         statistics.partial_exit_not_triggered++;
         break;

      case FTS_POSITION_REJECTION_PARTIAL_EXIT_ALREADY_APPLIED:
         statistics.partial_exit_already_applied++;
         break;

      case FTS_POSITION_REJECTION_STOP_LEVEL_VIOLATION:
         statistics.stop_level_violation++;
         break;

      case FTS_POSITION_REJECTION_FREEZE_LEVEL_VIOLATION:
         statistics.freeze_level_violation++;
         break;

      case FTS_POSITION_REJECTION_MARKET_CLOSED:
         statistics.market_closed++;
         break;

      case FTS_POSITION_REJECTION_TRADING_DISABLED:
         statistics.trading_disabled++;
         break;

      case FTS_POSITION_REJECTION_NO_CONNECTION:
         statistics.no_connection++;
         break;

      case FTS_POSITION_REJECTION_TRADE_CONTEXT_BUSY:
         statistics.trade_context_busy++;
         break;

      case FTS_POSITION_REJECTION_INVALID_REQUEST:
         statistics.invalid_request++;
         break;

      case FTS_POSITION_REJECTION_ORDER_CHECK_FAILED:
         statistics.order_check_failed++;
         break;

      case FTS_POSITION_REJECTION_ORDER_SEND_FAILED:
         statistics.order_send_failed++;
         break;

      case FTS_POSITION_REJECTION_RETRY_EXHAUSTED:
         statistics.retry_exhausted++;
         break;

      case FTS_POSITION_REJECTION_TIMEOUT:
         statistics.timeout++;
         break;

      case FTS_POSITION_REJECTION_RECOVERY_REQUIRED:
         statistics.recovery_required++;
         break;

      case FTS_POSITION_REJECTION_UNMANAGED_EXPOSURE:
         statistics.unmanaged_exposure++;
         break;

      case FTS_POSITION_REJECTION_INTERNAL_ERROR:
         statistics.internal_error++;
         break;

      case FTS_POSITION_REJECTION_NONE:
         break;
     }
  }

//+------------------------------------------------------------------+
//| Update latency aggregation.                                      |
//+------------------------------------------------------------------+
void FTSUpdatePositionLatencyStatistics(
   const ulong                    elapsed_microseconds,
   const datetime                 event_time,
   SFTSPositionLatencyStatistics &statistics)
  {
   if(statistics.sample_count == 0)
     {
      statistics.minimum_microseconds =
         elapsed_microseconds;

      statistics.maximum_microseconds =
         elapsed_microseconds;
     }
   else
     {
      if(elapsed_microseconds <
         statistics.minimum_microseconds)
        {
         statistics.minimum_microseconds =
            elapsed_microseconds;
        }

      if(elapsed_microseconds >
         statistics.maximum_microseconds)
        {
         statistics.maximum_microseconds =
            elapsed_microseconds;
        }
     }

   statistics.sample_count++;

   statistics.cumulative_microseconds +=
      (double)elapsed_microseconds;

   statistics.average_microseconds =
      statistics.cumulative_microseconds/
      (double)statistics.sample_count;

   statistics.latest_sample_time =
      event_time;
  }

//+------------------------------------------------------------------+
//| Validate action history snapshot.                                |
//+------------------------------------------------------------------+
bool FTSValidatePositionActionHistorySnapshot(
   SFTSPositionActionHistorySnapshot &snapshot,
   string                            &error_message)
  {
   error_message =
      "";

   if(!snapshot.valid)
     {
      error_message =
         "Position action-history snapshot is not marked valid.";

      return(false);
     }

   if(snapshot.capacity <= 0 ||
      snapshot.capacity >
         FTS_MAX_POSITION_ACTION_RECORDS)
     {
      error_message =
         "Position action-history capacity is invalid.";

      return(false);
     }

   if(snapshot.record_count < 0 ||
      snapshot.record_count >
         snapshot.capacity)
     {
      error_message =
         "Position action-history record count is invalid.";

      return(false);
     }

   if(snapshot.record_count == 0)
     {
      if(snapshot.oldest_record_id != 0 ||
         snapshot.latest_record_id != 0 ||
         snapshot.latest_action_id != 0)
        {
         error_message =
            "Empty position action history contains record identifiers.";

         return(false);
        }
     }
   else
     {
      if(snapshot.oldest_record_id == 0 ||
         snapshot.latest_record_id == 0 ||
         snapshot.latest_action_id == 0)
        {
         error_message =
            "Non-empty position action history lacks identifiers.";

         return(false);
        }

      if(snapshot.latest_record_id <
         snapshot.oldest_record_id)
        {
         error_message =
            "Position action-history record ID order is invalid.";

         return(false);
        }

      if(snapshot.oldest_archive_time <= 0 ||
         snapshot.latest_archive_time <= 0 ||
         snapshot.latest_archive_time <
            snapshot.oldest_archive_time)
        {
         error_message =
            "Position action-history archive times are invalid.";

         return(false);
        }
     }

   if(snapshot.at_capacity &&
      snapshot.record_count !=
         snapshot.capacity)
     {
      error_message =
         "Position action history reports capacity without being full.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate one prepared position-action request. Program 14: this  |
//| request is now built and executed inside Execution/               |
//| FTS_TradeExecutionEngine.mqh; Position retains this validator      |
//| only to check the translated SFTSPositionActionRequest it stores  |
//| for its own archival history in CommitActionOutcome().            |
//+------------------------------------------------------------------+
bool FTSValidatePositionActionRequest(
   SFTSPositionActionRequest &action_request,
   string                    &error_message)
  {
   error_message =
      "";

   if(!action_request.valid)
     {
      error_message =
         "Position action request is not marked valid.";

      return(false);
     }

   if(action_request.action_id == 0 ||
      action_request.managed_position_id == 0 ||
      action_request.position_ticket == 0)
     {
      error_message =
         "Position action request identifiers are invalid.";

      return(false);
     }

   if(action_request.action_type <=
         FTS_POSITION_ACTION_NONE ||
      action_request.action_type >
         FTS_POSITION_ACTION_RECONCILE)
     {
      error_message =
         "Position action request type is invalid.";

      return(false);
     }

   if(action_request.request.position !=
      action_request.position_ticket)
     {
      error_message =
         "Position action request does not preserve the broker position ticket.";

      return(false);
     }

   if(StringLen(
         action_request.request.symbol) == 0)
     {
      error_message =
         "Position action request symbol is empty.";

      return(false);
     }

   if(action_request.build_time <= 0)
     {
      error_message =
         "Position action request build time is invalid.";

      return(false);
     }

   const bool close_action =
      action_request.action_type ==
         FTS_POSITION_ACTION_PARTIAL_CLOSE ||
      action_request.action_type ==
         FTS_POSITION_ACTION_FULL_CLOSE;

   if(close_action)
     {
      if(action_request.request.action !=
         TRADE_ACTION_DEAL)
        {
         error_message =
            "Position close request must use TRADE_ACTION_DEAL.";

         return(false);
        }

      if(!MathIsValidNumber(
            action_request.normalized_close_volume) ||
         action_request.normalized_close_volume <= 0.0 ||
         action_request.request.volume <= 0.0)
        {
         error_message =
            "Position close request volume is invalid.";

         return(false);
        }

      if(MathAbs(
            action_request.normalized_close_volume-
            action_request.request.volume) >
         FTS_POSITION_NUMERIC_EPSILON)
        {
         error_message =
            "Position close request volume differs from normalized volume.";

         return(false);
        }
     }
   else
     {
      if(action_request.request.action !=
         TRADE_ACTION_SLTP)
        {
         error_message =
            "Position modification request must use TRADE_ACTION_SLTP.";

         return(false);
        }

      if(action_request.normalized_stop_loss <= 0.0 &&
         action_request.normalized_take_profit <= 0.0)
        {
         error_message =
            "Position modification request contains no SL or TP.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate immutable action-record cross-contract consistency.     |
//+------------------------------------------------------------------+
bool FTSValidatePositionActionRecord(
   SFTSPositionActionRecord &record,
   string                   &error_message)
  {
   error_message =
      "";

   if(!record.valid)
     {
      error_message =
         "Position action record is not marked valid.";

      return(false);
     }

   if(record.record_id == 0 ||
      record.archive_time <= 0)
     {
      error_message =
         "Position action record identity or archive time is invalid.";

      return(false);
     }

   string position_before_error =
      "";

   string intent_error =
      "";

   string request_error =
      "";

   string result_error =
      "";

   string position_after_error =
      "";

   if(!FTSValidateManagedPosition(
         record.position_before,
         position_before_error))
     {
      error_message =
         StringFormat(
            "Position-before state is invalid: %s",
            position_before_error);

      return(false);
     }

   if(!FTSValidatePositionActionIntent(
         record.intent,
         intent_error))
     {
      error_message =
         StringFormat(
            "Archived action intent is invalid: %s",
            intent_error);

      return(false);
     }

   if(!FTSValidatePositionActionRequest(
         record.request,
         request_error))
     {
      error_message =
         StringFormat(
            "Archived action request is invalid: %s",
            request_error);

      return(false);
     }

   if(!FTSValidatePositionActionResult(
         record.result,
         result_error))
     {
      error_message =
         StringFormat(
            "Archived action result is invalid: %s",
            result_error);

      return(false);
     }

   if(!FTSValidateManagedPosition(
         record.position_after,
         position_after_error))
     {
      error_message =
         StringFormat(
            "Position-after state is invalid: %s",
            position_after_error);

      return(false);
     }

   if(record.position_before.managed_position_id !=
         record.intent.managed_position_id ||
      record.position_before.managed_position_id !=
         record.request.managed_position_id ||
      record.position_before.managed_position_id !=
         record.result.managed_position_id ||
      record.position_before.managed_position_id !=
         record.position_after.managed_position_id)
     {
      error_message =
         "Position action record managed-position IDs do not match.";

      return(false);
     }

   if(record.position_before.position_ticket !=
         record.intent.position_ticket ||
      record.position_before.position_ticket !=
         record.request.position_ticket ||
      record.position_before.position_ticket !=
         record.result.position_ticket ||
      record.position_before.position_ticket !=
         record.position_after.position_ticket)
     {
      error_message =
         "Position action record position tickets do not match.";

      return(false);
     }

   if(record.intent.action_id !=
         record.request.action_id ||
      record.intent.action_id !=
         record.result.action_id)
     {
      error_message =
         "Position action record action IDs do not match.";

      return(false);
     }

   if(record.intent.action_type !=
         record.request.action_type ||
      record.intent.action_type !=
         record.result.action_type)
     {
      error_message =
         "Position action record action types do not match.";

      return(false);
     }

   if(record.position_after.initial_volume >
      record.position_before.initial_volume+
      FTS_POSITION_NUMERIC_EPSILON)
     {
      error_message =
         "Position action record increased initial authorized volume.";

      return(false);
     }

   if(record.position_after.current_volume >
      record.position_before.current_volume+
      FTS_POSITION_NUMERIC_EPSILON)
     {
      error_message =
         "Position action record increased live exposure.";

      return(false);
     }

   const bool close_action =
      record.intent.action_type ==
         FTS_POSITION_ACTION_PARTIAL_CLOSE ||
      record.intent.action_type ==
         FTS_POSITION_ACTION_FULL_CLOSE;

   const bool stop_action =
      record.intent.action_type ==
         FTS_POSITION_ACTION_MOVE_BREAK_EVEN ||
      record.intent.action_type ==
         FTS_POSITION_ACTION_TRAIL_STOP ||
      record.intent.action_type ==
         FTS_POSITION_ACTION_MODIFY_STOP_LOSS ||
      record.intent.action_type ==
         FTS_POSITION_ACTION_MODIFY_SL_TP;

   if(record.result.successful)
     {
      if(close_action)
        {
         if(record.position_after.current_volume >=
            record.position_before.current_volume-
            FTS_POSITION_NUMERIC_EPSILON)
           {
            error_message =
               "Successful archived close action did not reduce volume.";

            return(false);
           }

         if(!record.result.exposure_reduced)
           {
            error_message =
               "Successful archived close action lacks exposure-reduction flag.";

            return(false);
           }
        }

      if(stop_action)
        {
         if(!FTSPositionStopImprovesProtection(
               record.position_before.direction,
               record.position_before.current_stop_loss,
               record.position_after.current_stop_loss))
           {
            error_message =
               "Successful archived stop action did not improve protection.";

            return(false);
           }

         if(!record.result.protection_improved)
           {
            error_message =
               "Successful archived stop action lacks protection-improvement flag.";

            return(false);
           }
        }

      if(!record.broker_state_confirmed)
        {
         error_message =
            "Successful archived action lacks broker-state confirmation.";

         return(false);
        }
     }
   else
     {
      if(record.result.state ==
         FTS_POSITION_ACTION_STATE_APPLIED)
        {
         error_message =
            "Failed archived action is marked applied.";

         return(false);
        }
     }

   if(record.archive_time <
      record.result.completion_time)
     {
      error_message =
         "Position action record was archived before completion.";

      return(false);
     }

   if(StringLen(
         record.audit_summary) == 0)
     {
      error_message =
         "Position action record audit summary is empty.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Build immutable position-action records.                         |
//+------------------------------------------------------------------+
class CFTSPositionActionRecordBuilder
  {
private:
   ulong m_next_record_id;
   bool  m_initialized;

public:
   CFTSPositionActionRecordBuilder()
     {
      m_next_record_id =
         1;

      m_initialized =
         false;
     }

   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Action Record Builder is already initialized.";

         return(false);
        }

      m_next_record_id =
         1;

      m_initialized =
         true;

      return(true);
     }

   bool Build(
      SFTSManagedPosition       &position_before,
      SFTSPositionActionIntent  &intent,
      SFTSPositionActionRequest &request,
      SFTSPositionActionResult  &result,
      SFTSManagedPosition       &position_after,
      const bool                 duplicate_action,
      const bool                 broker_state_confirmed,
      SFTSPositionActionRecord  &record,
      string                    &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action Record Builder is not initialized.";

         return(false);
        }

      if(m_next_record_id == 0)
        {
         error_message =
            "Position action record identifier overflow.";

         return(false);
        }

      const datetime archive_time =
         FTSPositionSafeCurrentTime();

      if(archive_time <= 0)
        {
         error_message =
            "Unable to resolve position action archive time.";

         return(false);
        }

      record.record_id =
         m_next_record_id;

      m_next_record_id++;

      record.position_before =
         position_before;

      record.intent =
         intent;

      record.request =
         request;

      record.result =
         result;

      record.position_after =
         position_after;

      record.archive_time =
         archive_time;

      record.duplicate_action =
         duplicate_action;

      record.broker_state_confirmed =
         broker_state_confirmed;

      record.audit_summary =
         StringFormat(
            "record_id=%I64u action_id=%I64u managed_id=%I64u "
            "ticket=%I64u action=%s state=%d successful=%s "
            "broker_accepted=%s broker_confirmed=%s duplicate=%s "
            "volume_before=%.8f volume_after=%.8f "
            "sl_before=%.10f sl_after=%.10f "
            "tp_before=%.10f tp_after=%.10f attempts=%u "
            "elapsed_us=%I64u failure_reason=%s",
            record.record_id,
            record.intent.action_id,
            record.position_before.managed_position_id,
            record.position_before.position_ticket,
            FTSPositionActionTypeToString(
               record.intent.action_type),
            (int)record.result.state,
            record.result.successful ?
               "true" :
               "false",
            record.result.broker_accepted ?
               "true" :
               "false",
            record.broker_state_confirmed ?
               "true" :
               "false",
            record.duplicate_action ?
               "true" :
               "false",
            record.position_before.current_volume,
            record.position_after.current_volume,
            record.position_before.current_stop_loss,
            record.position_after.current_stop_loss,
            record.position_before.current_take_profit,
            record.position_after.current_take_profit,
            record.result.attempts,
            record.result.elapsed_microseconds,
            FTSPositionRejectionReasonToString(
               record.result.failure_reason));

      record.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidatePositionActionRecord(
            record,
            validation_error))
        {
         record.valid =
            false;

         record.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   void Shutdown()
     {
      m_next_record_id =
         1;

      m_initialized =
         false;
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Immutable bounded action-history store.                          |
//+------------------------------------------------------------------+
class CFTSPositionActionHistory
  {
private:
   SFTSPositionActionRecord m_records[];

   int                      m_record_count;
   int                      m_capacity;

   bool                     m_initialized;

   int FindIndexByRecordIdInternal(
      const ulong record_id)
     {
      if(record_id == 0)
         return(-1);

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         if(!m_records[i].valid)
            continue;

         if(m_records[i].record_id ==
            record_id)
            return(i);
        }

      return(-1);
     }

   int FindIndexByActionIdInternal(
      const ulong action_id)
     {
      if(action_id == 0)
         return(-1);

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         if(!m_records[i].valid)
            continue;

         if(m_records[i].intent.action_id ==
            action_id)
            return(i);
        }

      return(-1);
     }

public:
   CFTSPositionActionHistory()
     {
      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_capacity =
         FTS_MAX_POSITION_ACTION_RECORDS;

      m_initialized =
         false;
     }

   bool Initialize(
      const int capacity,
      string   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Action History is already initialized.";

         return(false);
        }

      if(capacity <= 0 ||
         capacity >
            FTS_MAX_POSITION_ACTION_RECORDS)
        {
         error_message =
            "Position Action History capacity is invalid.";

         return(false);
        }

      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_capacity =
         capacity;

      m_initialized =
         true;

      return(true);
     }

   bool Append(
      SFTSPositionActionRecord &record,
      string                   &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action History is not initialized.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidatePositionActionRecord(
            record,
            validation_error))
        {
         error_message =
            StringFormat(
               "Cannot append invalid position action record: %s",
               validation_error);

         return(false);
        }

      if(FindIndexByRecordIdInternal(
            record.record_id) >= 0)
        {
         error_message =
            "Position action record ID already exists.";

         return(false);
        }

      if(FindIndexByActionIdInternal(
            record.intent.action_id) >= 0)
        {
         error_message =
            "Position action ID already exists in history.";

         return(false);
        }

      if(m_record_count <
         m_capacity)
        {
         const int new_size =
            m_record_count+
            1;

         if(ArrayResize(
               m_records,
               new_size) !=
            new_size)
           {
            error_message =
               "Unable to expand Position Action History.";

            return(false);
           }

         m_records[m_record_count] =
            record;

         m_record_count =
            new_size;

         return(true);
        }

      for(int i = 1;
          i < m_record_count;
          i++)
        {
         m_records[i-1] =
            m_records[i];
        }

      m_records[m_record_count-1] =
         record;

      return(true);
     }

   bool GetByRecordId(
      const ulong               record_id,
      SFTSPositionActionRecord &record,
      string                   &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action History is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByRecordIdInternal(
            record_id);

      if(index < 0)
        {
         error_message =
            "Position action record ID was not found.";

         return(false);
        }

      record =
         m_records[index];

      return(true);
     }

   bool GetByActionId(
      const ulong               action_id,
      SFTSPositionActionRecord &record,
      string                   &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action History is not initialized.";

         return(false);
        }

      const int index =
         FindIndexByActionIdInternal(
            action_id);

      if(index < 0)
        {
         error_message =
            "Position action ID was not found.";

         return(false);
        }

      record =
         m_records[index];

      return(true);
     }

   bool GetLatest(
      SFTSPositionActionRecord &record,
      string                   &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action History is not initialized.";

         return(false);
        }

      if(m_record_count <= 0)
        {
         error_message =
            "Position Action History is empty.";

         return(false);
        }

      record =
         m_records[m_record_count-1];

      return(true);
     }

   bool CopyAll(
      SFTSPositionActionRecord &records[],
      int                      &copied_count,
      string                   &error_message)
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
            "Position Action History is not initialized.";

         return(false);
        }

      if(m_record_count <= 0)
         return(true);

      if(ArrayResize(
            records,
            m_record_count) !=
         m_record_count)
        {
         error_message =
            "Unable to allocate Position Action History copy.";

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

   bool CopyByPositionTicket(
      const ulong               position_ticket,
      SFTSPositionActionRecord &records[],
      int                      &copied_count,
      string                   &error_message)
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
            "Position Action History is not initialized.";

         return(false);
        }

      if(position_ticket == 0)
        {
         error_message =
            "Position ticket cannot be zero.";

         return(false);
        }

      int match_count =
         0;

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         if(m_records[i].position_before.position_ticket ==
            position_ticket)
            match_count++;
        }

      if(match_count <= 0)
         return(true);

      if(ArrayResize(
            records,
            match_count) !=
         match_count)
        {
         error_message =
            "Unable to allocate position-specific action history.";

         return(false);
        }

      int output_index =
         0;

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         if(m_records[i].position_before.position_ticket !=
            position_ticket)
            continue;

         records[output_index] =
            m_records[i];

         output_index++;
        }

      copied_count =
         output_index;

      return(true);
     }

   bool CopyByActionType(
      const ENUM_FTS_POSITION_ACTION_TYPE action_type,
      SFTSPositionActionRecord           &records[],
      int                                &copied_count,
      string                             &error_message)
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
            "Position Action History is not initialized.";

         return(false);
        }

      if(action_type <=
            FTS_POSITION_ACTION_NONE ||
         action_type >
            FTS_POSITION_ACTION_RECONCILE)
        {
         error_message =
            "Requested position action type is invalid.";

         return(false);
        }

      int match_count =
         0;

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         if(m_records[i].intent.action_type ==
            action_type)
            match_count++;
        }

      if(match_count <= 0)
         return(true);

      if(ArrayResize(
            records,
            match_count) !=
         match_count)
        {
         error_message =
            "Unable to allocate action-type history copy.";

         return(false);
        }

      int output_index =
         0;

      for(int i = 0;
          i < m_record_count;
          i++)
        {
         if(m_records[i].intent.action_type !=
            action_type)
            continue;

         records[output_index] =
            m_records[i];

         output_index++;
        }

      copied_count =
         output_index;

      return(true);
     }

   bool GetSnapshot(
      SFTSPositionActionHistorySnapshot &snapshot,
      string                            &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action History is not initialized.";

         return(false);
        }

      snapshot.record_count =
         m_record_count;

      snapshot.capacity =
         m_capacity;

      snapshot.at_capacity =
         m_record_count >=
         m_capacity;

      snapshot.initialized =
         true;

      if(m_record_count > 0)
        {
         snapshot.oldest_record_id =
            m_records[0].record_id;

         snapshot.latest_record_id =
            m_records[m_record_count-1].record_id;

         snapshot.latest_action_id =
            m_records[m_record_count-1].intent.action_id;

         snapshot.oldest_archive_time =
            m_records[0].archive_time;

         snapshot.latest_archive_time =
            m_records[m_record_count-1].archive_time;
        }

      snapshot.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidatePositionActionHistorySnapshot(
            snapshot,
            validation_error))
        {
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

   bool Clear(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action History is not initialized.";

         return(false);
        }

      ArrayFree(
         m_records);

      m_record_count =
         0;

      return(true);
     }

   void Shutdown()
     {
      ArrayFree(
         m_records);

      m_record_count =
         0;

      m_capacity =
         FTS_MAX_POSITION_ACTION_RECORDS;

      m_initialized =
         false;
     }

   int Count()
     {
      return(m_record_count);
     }

   int Capacity()
     {
      return(m_capacity);
     }

   bool ContainsActionId(
      const ulong action_id)
     {
      if(!m_initialized)
         return(false);

      return(
         FindIndexByActionIdInternal(
            action_id) >= 0);
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Aggregate Position Management statistics.                        |
//+------------------------------------------------------------------+
class CFTSPositionStatisticsAggregator
  {
private:
   SFTSPositionStatistics          m_statistics;
   SFTSPositionRejectionStatistics m_rejection_statistics;
   SFTSPositionLatencyStatistics   m_latency_statistics;

   bool                            m_initialized;

public:
   CFTSPositionStatisticsAggregator()
     {
      m_statistics.Reset();
      m_rejection_statistics.Reset();
      m_latency_statistics.Reset();

      m_initialized =
         false;
     }

   bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Statistics Aggregator is already initialized.";

         return(false);
        }

      m_statistics.Reset();
      m_rejection_statistics.Reset();
      m_latency_statistics.Reset();

      m_statistics.initialization_time =
         FTSPositionSafeCurrentTime();

      m_initialized =
         true;

      return(true);
     }

   bool RegisterPosition(
      SFTSManagedPosition &position,
      string              &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Statistics Aggregator is not initialized.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidateManagedPosition(
            position,
            validation_error))
        {
         error_message =
            StringFormat(
               "Cannot aggregate invalid managed position: %s",
               validation_error);

         return(false);
        }

      if(position.recovered)
         m_statistics.recovered_positions++;
      else
         m_statistics.registered_positions++;

      if(position.active &&
         !position.closed)
         m_statistics.active_positions++;

      if(position.closed)
         m_statistics.closed_positions++;

      m_statistics.latest_registration_time =
         position.registration_time;

      return(true);
     }

   bool RecordAction(
      SFTSPositionActionRecord &record,
      string                   &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Statistics Aggregator is not initialized.";

         return(false);
        }

      string validation_error =
         "";

      if(!FTSValidatePositionActionRecord(
            record,
            validation_error))
        {
         error_message =
            StringFormat(
               "Cannot aggregate invalid position action record: %s",
               validation_error);

         return(false);
        }

      m_statistics.action_attempts++;

      m_statistics.latest_action_time =
         record.archive_time;

      switch(record.intent.action_type)
        {
         case FTS_POSITION_ACTION_MOVE_BREAK_EVEN:
            m_statistics.break_even_actions++;
            break;

         case FTS_POSITION_ACTION_TRAIL_STOP:
            m_statistics.trailing_actions++;
            break;

         case FTS_POSITION_ACTION_PARTIAL_CLOSE:
            m_statistics.partial_close_actions++;
            break;

         case FTS_POSITION_ACTION_FULL_CLOSE:
            m_statistics.full_close_actions++;
            break;

         case FTS_POSITION_ACTION_MODIFY_STOP_LOSS:
         case FTS_POSITION_ACTION_MODIFY_SL_TP:
            m_statistics.stop_loss_modifications++;
            break;

         case FTS_POSITION_ACTION_MODIFY_TAKE_PROFIT:
            m_statistics.take_profit_modifications++;
            break;

         default:
            break;
        }

      if(record.duplicate_action)
         m_statistics.duplicate_blocks++;

      if(record.result.attempts > 1)
        {
         m_statistics.retry_count +=
            record.result.attempts-
            1;
        }

      if(record.result.retry_exhausted)
          m_statistics.retry_exhaustions++;

      // PGM-26 Phase 04 (F-006): count DONE_PARTIAL closes whose executed
      // volume came in under the requested volume (Option-B telemetry).
      if(record.intent.action_type ==
            FTS_POSITION_ACTION_PARTIAL_CLOSE &&
         record.result.successful &&
         record.result.executed_close_volume+
            FTS_POSITION_NUMERIC_EPSILON <
         record.result.requested_close_volume)
        {
         m_statistics.under_close_actions++;
        }

      if(record.result.successful)
        {
         m_statistics.successful_actions++;

         m_statistics.latest_success_time =
            record.result.completion_time;

         m_statistics.cumulative_closed_volume +=
            record.result.executed_close_volume;
        }
      else
      if(record.result.state ==
            FTS_POSITION_ACTION_STATE_REJECTED ||
         record.result.failure_reason ==
            FTS_POSITION_REJECTION_DUPLICATE_ACTION)
        {
         m_statistics.rejected_actions++;

         m_statistics.latest_failure_time =
            record.result.completion_time;

         m_statistics.last_error =
            record.result.error_message;
        }
      else
        {
         m_statistics.failed_actions++;

         m_statistics.latest_failure_time =
            record.result.completion_time;

         m_statistics.last_error =
            record.result.error_message;
        }

      m_statistics.cumulative_action_latency_microseconds +=
         (double)record.result.elapsed_microseconds;

      FTSUpdatePositionLatencyStatistics(
         record.result.elapsed_microseconds,
         record.result.completion_time,
         m_latency_statistics);

      if(record.result.failure_reason !=
         FTS_POSITION_REJECTION_NONE)
        {
         FTSIncrementPositionRejectionStatistic(
            record.result.failure_reason,
            m_rejection_statistics,
            record.result.completion_time);
        }

      string statistics_error =
         "";

      if(!FTSValidatePositionStatistics(
            m_statistics,
            statistics_error))
        {
         error_message =
            statistics_error;

         return(false);
        }

      return(true);
     }

   bool RecordRejection(
      SFTSPositionActionRejection &rejection,
      string                      &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Statistics Aggregator is not initialized.";

         return(false);
        }

      if(!rejection.valid ||
         rejection.reason ==
            FTS_POSITION_REJECTION_NONE)
        {
         error_message =
            "Position rejection record is invalid.";

         return(false);
        }

      const datetime current_time =
         FTSPositionSafeCurrentTime();

      m_statistics.action_attempts++;
      m_statistics.rejected_actions++;
      m_statistics.latest_action_time =
         current_time;
      m_statistics.latest_failure_time =
         current_time;
      m_statistics.last_error =
         rejection.message;

      if(rejection.reason ==
         FTS_POSITION_REJECTION_DUPLICATE_ACTION)
         m_statistics.duplicate_blocks++;

      if(rejection.reason ==
         FTS_POSITION_REJECTION_RETRY_EXHAUSTED)
         m_statistics.retry_exhaustions++;

      FTSIncrementPositionRejectionStatistic(
         rejection.reason,
         m_rejection_statistics,
         current_time);

      string statistics_error =
         "";

      if(!FTSValidatePositionStatistics(
            m_statistics,
            statistics_error))
        {
         error_message =
            statistics_error;

         return(false);
        }

      return(true);
     }

   bool RefreshPopulation(
      SFTSManagedPosition &positions[],
      const int            position_count,
      string              &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Statistics Aggregator is not initialized.";

         return(false);
        }

      if(position_count < 0 ||
         position_count >
            ArraySize(
               positions))
        {
         error_message =
            "Position population count is invalid.";

         return(false);
        }

      ulong active_count =
         0;

      ulong closed_count =
         0;

      for(int i = 0;
          i < position_count;
          i++)
        {
         if(!positions[i].valid)
            continue;

         if(positions[i].active &&
            !positions[i].closed)
            active_count++;

         if(positions[i].closed)
            closed_count++;
        }

      m_statistics.active_positions =
         active_count;

      m_statistics.closed_positions =
         closed_count;

      string statistics_error =
         "";

      if(!FTSValidatePositionStatistics(
            m_statistics,
            statistics_error))
        {
         error_message =
            statistics_error;

         return(false);
        }

      return(true);
     }

   bool GetStatistics(
      SFTSPositionStatistics &statistics,
      string                 &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Statistics Aggregator is not initialized.";

         return(false);
        }

      statistics =
         m_statistics;

      return(true);
     }

   bool GetRejectionStatistics(
      SFTSPositionRejectionStatistics &statistics,
      string                          &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Statistics Aggregator is not initialized.";

         return(false);
        }

      statistics =
         m_rejection_statistics;

      return(true);
     }

   bool GetLatencyStatistics(
      SFTSPositionLatencyStatistics &statistics,
      string                        &error_message)
     {
      statistics.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Statistics Aggregator is not initialized.";

         return(false);
        }

      statistics =
         m_latency_statistics;

      return(true);
     }

   bool ResetStatistics(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Statistics Aggregator is not initialized.";

         return(false);
        }

      m_statistics.Reset();
      m_rejection_statistics.Reset();
      m_latency_statistics.Reset();

      m_statistics.initialization_time =
         FTSPositionSafeCurrentTime();

      return(true);
     }

   void Shutdown()
     {
      m_statistics.Reset();
      m_rejection_statistics.Reset();
      m_latency_statistics.Reset();

      m_initialized =
         false;
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Complete action archival coordinator.                            |
//+------------------------------------------------------------------+
class CFTSPositionActionArchiveCoordinator
  {
private:
   CFTSPositionActionRecordBuilder  m_record_builder;
   CFTSPositionActionHistory        m_history;
   CFTSPositionStatisticsAggregator m_statistics;

   bool                             m_initialized;

public:
   CFTSPositionActionArchiveCoordinator()
     {
      m_initialized =
         false;
     }

   bool Initialize(
      const int history_capacity,
      string   &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Action Archive Coordinator is already initialized.";

         return(false);
        }

      if(!m_record_builder.Initialize(
            error_message))
         return(false);

      if(!m_history.Initialize(
            history_capacity,
            error_message))
        {
         m_record_builder.Shutdown();

         return(false);
        }

      if(!m_statistics.Initialize(
            error_message))
        {
         m_history.Shutdown();
         m_record_builder.Shutdown();

         return(false);
        }

      m_initialized =
         true;

      return(true);
     }

   bool ArchiveAction(
      SFTSManagedPosition       &position_before,
      SFTSPositionActionIntent  &intent,
      SFTSPositionActionRequest &request,
      SFTSPositionActionResult  &result,
      SFTSManagedPosition       &position_after,
      const bool                 duplicate_action,
      const bool                 broker_state_confirmed,
      SFTSPositionActionRecord  &record,
      string                    &error_message)
     {
      record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Action Archive Coordinator is not initialized.";

         return(false);
        }

      if(m_history.ContainsActionId(
            intent.action_id))
        {
         error_message =
            "Position action ID has already been archived.";

         return(false);
        }

      if(!m_record_builder.Build(
            position_before,
            intent,
            request,
            result,
            position_after,
            duplicate_action,
            broker_state_confirmed,
            record,
            error_message))
         return(false);

      if(!m_history.Append(
            record,
            error_message))
         return(false);

      if(!m_statistics.RecordAction(
            record,
            error_message))
         return(false);

      return(true);
     }

   bool RecordRejectedIntent(
      SFTSPositionActionRejection &rejection,
      string                      &error_message)
     {
      if(!m_initialized)
        {
         error_message =
            "Position Action Archive Coordinator is not initialized.";

         return(false);
        }

      return(
         m_statistics.RecordRejection(
            rejection,
            error_message));
     }

   bool RegisterManagedPosition(
      SFTSManagedPosition &position,
      string              &error_message)
     {
      if(!m_initialized)
        {
         error_message =
            "Position Action Archive Coordinator is not initialized.";

         return(false);
        }

      return(
         m_statistics.RegisterPosition(
            position,
            error_message));
     }

   bool RefreshPositionPopulation(
      SFTSManagedPosition &positions[],
      const int            position_count,
      string              &error_message)
     {
      if(!m_initialized)
        {
         error_message =
            "Position Action Archive Coordinator is not initialized.";

         return(false);
        }

      return(
         m_statistics.RefreshPopulation(
            positions,
            position_count,
            error_message));
     }

   bool GetLatestRecord(
      SFTSPositionActionRecord &record,
      string                   &error_message)
     {
      return(
         m_history.GetLatest(
            record,
            error_message));
     }

   bool GetRecordById(
      const ulong               record_id,
      SFTSPositionActionRecord &record,
      string                   &error_message)
     {
      return(
         m_history.GetByRecordId(
            record_id,
            record,
            error_message));
     }

   bool GetRecordByActionId(
      const ulong               action_id,
      SFTSPositionActionRecord &record,
      string                   &error_message)
     {
      return(
         m_history.GetByActionId(
            action_id,
            record,
            error_message));
     }

   bool CopyHistory(
      SFTSPositionActionRecord &records[],
      int                      &copied_count,
      string                   &error_message)
     {
      return(
         m_history.CopyAll(
            records,
            copied_count,
            error_message));
     }

   bool CopyHistoryByTicket(
      const ulong               position_ticket,
      SFTSPositionActionRecord &records[],
      int                      &copied_count,
      string                   &error_message)
     {
      return(
         m_history.CopyByPositionTicket(
            position_ticket,
            records,
            copied_count,
            error_message));
     }

   bool CopyHistoryByActionType(
      const ENUM_FTS_POSITION_ACTION_TYPE action_type,
      SFTSPositionActionRecord           &records[],
      int                                &copied_count,
      string                             &error_message)
     {
      return(
         m_history.CopyByActionType(
            action_type,
            records,
            copied_count,
            error_message));
     }

   bool GetHistorySnapshot(
      SFTSPositionActionHistorySnapshot &snapshot,
      string                            &error_message)
     {
      return(
         m_history.GetSnapshot(
            snapshot,
            error_message));
     }

   bool GetStatistics(
      SFTSPositionStatistics &statistics,
      string                 &error_message)
     {
      return(
         m_statistics.GetStatistics(
            statistics,
            error_message));
     }

   bool GetRejectionStatistics(
      SFTSPositionRejectionStatistics &statistics,
      string                          &error_message)
     {
      return(
         m_statistics.GetRejectionStatistics(
            statistics,
            error_message));
     }

   bool GetLatencyStatistics(
      SFTSPositionLatencyStatistics &statistics,
      string                        &error_message)
     {
      return(
         m_statistics.GetLatencyStatistics(
            statistics,
            error_message));
     }

   bool ClearHistory(
      string &error_message)
     {
      if(!m_initialized)
        {
         error_message =
            "Position Action Archive Coordinator is not initialized.";

         return(false);
        }

      return(
         m_history.Clear(
            error_message));
     }

   bool ResetStatistics(
      string &error_message)
     {
      if(!m_initialized)
        {
         error_message =
            "Position Action Archive Coordinator is not initialized.";

         return(false);
        }

      return(
         m_statistics.ResetStatistics(
            error_message));
     }

   void Shutdown()
     {
      m_statistics.Shutdown();
      m_history.Shutdown();
      m_record_builder.Shutdown();

      m_initialized =
         false;
     }

   int HistoryCount()
     {
      return(
         m_history.Count());
     }

   bool IsInitialized()
     {
      return(m_initialized);
     }
  };

//+------------------------------------------------------------------+
//| Phase 19 Part 7D - Top-Level Position Management Facade          |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Result of one complete management cycle.                         |
//+------------------------------------------------------------------+
struct SFTSPositionManagementCycleResult
  {
   ulong                               cycle_id;
   ulong                               managed_position_id;
   ulong                               position_ticket;

   ENUM_FTS_POSITION_ACTION_TYPE       selected_action;
   ENUM_FTS_POSITION_ACTION_STATE      action_state;
   ENUM_FTS_POSITION_REJECTION_REASON  rejection_reason;

   SFTSPositionActionIntent            intent;
   SFTSPositionActionRequest           request;
   SFTSPositionActionRejection         rejection;
   SFTSPositionActionResult            action_result;
   SFTSPositionActionRecord            archive_record;

   datetime                            start_time;
   datetime                            completion_time;

   ulong                               elapsed_microseconds;

    bool                                position_refreshed;
    bool                                action_selected;
    bool                                action_executed;
    bool                                action_archived;
    bool                                reconciliation_required;
    bool                                safety_veto;
    bool                                successful;
    bool                                valid;

    // PGM-26 Phase 04 (F-006): Option-B under-close accounting. A successful
    // PARTIAL_CLOSE whose executed volume came in under the requested volume
    // completes its rung once, but is surfaced here instead of silently
    // absorbed; the remainder is never automatically re-armed.
    bool                                under_close;
    double                              under_close_requested_volume;
    double                              under_close_executed_volume;

    string                              summary;
    string                              error_message;

   void Reset()
     {
      cycle_id =
         0;

      managed_position_id =
         0;

      position_ticket =
         0;

      selected_action =
         FTS_POSITION_ACTION_NONE;

      action_state =
         FTS_POSITION_ACTION_STATE_NONE;

      rejection_reason =
         FTS_POSITION_REJECTION_NONE;

      intent.Reset();
      request.Reset();
      rejection.Reset();
      action_result.Reset();
      archive_record.Reset();

      start_time =
         0;

      completion_time =
         0;

      elapsed_microseconds =
         0;

      position_refreshed =
         false;

      action_selected =
         false;

      action_executed =
         false;

      action_archived =
         false;

      reconciliation_required =
          false;

      safety_veto =
          false;

      successful =
          false;

      valid =
          false;

      under_close =
          false;

      under_close_requested_volume =
          0.0;

      under_close_executed_volume =
          0.0;

      summary =
          "";

      error_message =
          "";
      }
   };

//+------------------------------------------------------------------+
//| Validate complete management-cycle result.                       |
//+------------------------------------------------------------------+
bool FTSValidatePositionManagementCycleResult(
   SFTSPositionManagementCycleResult &cycle_result,
   string                            &error_message)
  {
   error_message =
      "";

   if(!cycle_result.valid)
     {
      error_message =
         "Position Management cycle result is not marked valid.";

      return(false);
     }

   if(cycle_result.cycle_id == 0 ||
      cycle_result.managed_position_id == 0 ||
      cycle_result.position_ticket == 0)
     {
      error_message =
         "Position Management cycle identifiers are invalid.";

      return(false);
     }

   if(cycle_result.start_time <= 0 ||
      cycle_result.completion_time <= 0 ||
      cycle_result.completion_time <
         cycle_result.start_time)
     {
      error_message =
         "Position Management cycle timestamps are invalid.";

      return(false);
     }

   if(cycle_result.action_selected &&
      cycle_result.selected_action ==
         FTS_POSITION_ACTION_NONE)
     {
      error_message =
         "Position Management cycle selected an invalid action.";

      return(false);
     }

   if(cycle_result.action_executed &&
      !cycle_result.action_selected)
     {
      error_message =
         "Position Management cycle executed without selecting an action.";

      return(false);
     }

   if(cycle_result.action_archived &&
      !cycle_result.archive_record.valid)
     {
      error_message =
         "Position Management cycle reports archival without a valid record.";

      return(false);
     }

   if(cycle_result.successful &&
      cycle_result.safety_veto)
     {
      error_message =
         "Successful Position Management cycle contains a safety veto.";

      return(false);
     }

   if(cycle_result.successful &&
      cycle_result.action_selected &&
      !cycle_result.action_result.successful)
     {
      error_message =
         "Successful action cycle lacks a successful action result.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Top-level institutional Position Management Engine facade.       |
//+------------------------------------------------------------------+
class CFTSPositionManagementEngine
  {
private:
   string                                      m_symbol;
   ENUM_TIMEFRAMES                             m_timeframe;

   SFTSPositionManagementConfig                m_config;

   CFTSPositionRegistryCoordinator             m_registration;
   CFTSPositionRuleEvaluationCoordinator       m_rule_evaluator;
   CFTSPositionTradeTransactionSynchronizer    m_transaction_synchronizer;
   CFTSPositionReconciliationEngine            m_reconciliation;
   CFTSPositionActionArchiveCoordinator        m_archive;

   SFTSManagedPosition                         m_positions[];
   int                                         m_position_count;

   SFTSPositionManagementSnapshot              m_snapshot;
   SFTSPositionReconciliationReport             m_latest_reconciliation_report;

   ENUM_FTS_POSITION_ENGINE_STATE              m_state;
   ENUM_FTS_POSITION_RECOVERY_STATE            m_recovery_state;

   ulong                                       m_management_cycle;
   ulong                                       m_latest_action_id;

   uint                                        m_last_management_tick;

   bool                                        m_initialized;
   bool                                        m_running;
   bool                                        m_managing;
   bool                                        m_safety_veto;
   bool                                        m_reconciliation_required;

   string                                      m_last_error;

   // Program 14: pending-action state held between SelectPendingAction()
   // and CommitActionOutcome(), while the caller drives execution through
   // Execution/FTS_TradeExecutionEngine.mqh.
   ulong                                       m_pending_action_ticket;
   SFTSPositionActionIntent                    m_pending_action_intent;
   SFTSManagedPosition                         m_pending_position_before;
   datetime                                    m_pending_action_start_time;
   ulong                                       m_pending_action_start_microseconds;

   //+------------------------------------------------------------------+
   //| Find internal position index by ticket.                          |
   //+------------------------------------------------------------------+
   int FindPositionIndexByTicket(
      const ulong position_ticket)
     {
      if(position_ticket == 0)
         return(-1);

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid)
            continue;

         if(m_positions[i].position_ticket ==
            position_ticket)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Find internal position index by managed-position ID.            |
   //+------------------------------------------------------------------+
   int FindPositionIndexByManagedId(
      const ulong managed_position_id)
     {
      if(managed_position_id == 0)
         return(-1);

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid)
            continue;

         if(m_positions[i].managed_position_id ==
            managed_position_id)
            return(i);
        }

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Return active managed-position count.                           |
   //+------------------------------------------------------------------+
   int ActivePositionCountInternal()
     {
      int count =
         0;

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(m_positions[i].valid &&
            m_positions[i].active &&
            !m_positions[i].closed)
           {
            count++;
           }
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Append a position to authoritative internal storage.            |
   //+------------------------------------------------------------------+
   bool AppendManagedPosition(
      SFTSManagedPosition &position,
      string              &error_message)
     {
      error_message =
         "";

      if(m_position_count >=
         FTS_MAX_MANAGED_POSITIONS)
        {
         error_message =
            "Position Management Engine reached managed-position capacity.";

         return(false);
        }

      if(FindPositionIndexByTicket(
            position.position_ticket) >= 0)
        {
         error_message =
            "Position Management Engine already contains this broker ticket.";

         return(false);
        }

      if(FindPositionIndexByManagedId(
            position.managed_position_id) >= 0)
        {
         error_message =
            "Position Management Engine already contains this managed-position ID.";

         return(false);

        }

      const int new_size =
         m_position_count+
         1;

      if(ArrayResize(
            m_positions,
            new_size) !=
         new_size)
        {
         error_message =
            "Unable to expand Position Management authoritative storage.";

         return(false);
        }

      m_positions[m_position_count] =
         position;

      m_position_count =
         new_size;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Compute elapsed microseconds without wraparound assumptions.     |
   //+------------------------------------------------------------------+
   ulong ElapsedMicroseconds(
      const ulong start_microseconds)
     {
      const ulong current_microseconds =
         GetMicrosecondCount();

      if(current_microseconds >=
         start_microseconds)
        {
         return(
            current_microseconds-
            start_microseconds);
        }

      return(0);
     }

   //+------------------------------------------------------------------+
   //| Refresh one internal position directly from broker state.       |
   //+------------------------------------------------------------------+
   bool RefreshPositionFromBroker(
      const int index,
      SFTSManagedPosition &updated_position,
      string              &error_message)
     {
      updated_position.Reset();

      error_message =
         "";

      if(index < 0 ||
         index >= m_position_count)
        {
         error_message =
            "Position Management refresh index is invalid.";

         return(false);
        }

      SFTSManagedPosition current_position =
         m_positions[index];

      string validation_error =
         "";

      if(!FTSValidateManagedPosition(
            current_position,
            validation_error))
        {
         error_message =
            StringFormat(
               "Managed position is invalid before refresh: %s",
               validation_error);

         return(false);
        }

      const datetime current_time =
         FTSPositionSafeCurrentTime();

      if(current_time <= 0)
        {
         error_message =
            "Unable to resolve broker refresh time.";

         return(false);
        }

      if(!PositionSelectByTicket(
            current_position.position_ticket))
        {
         updated_position =
            current_position;

         updated_position.current_volume =
            0.0;

         updated_position.realized_closed_volume =
            updated_position.initial_volume;

         updated_position.broker_position_present =
            false;

         updated_position.active =
            false;

         updated_position.closed =
            true;

         updated_position.state =
            FTS_MANAGED_POSITION_CLOSED;

         updated_position.close_time =
            current_time;

         updated_position.last_refresh_time =
            current_time;

         updated_position.valid =
            true;

         if(!FTSValidateManagedPosition(
               updated_position,
               validation_error))
           {
            error_message =
               StringFormat(
                  "Closed managed-position refresh is invalid: %s",
                  validation_error);

            return(false);
           }

         m_positions[index] =
            updated_position;

         return(true);
        }

      const string broker_symbol =
         PositionGetString(
            POSITION_SYMBOL);

      const ulong broker_magic =
         (ulong)PositionGetInteger(
            POSITION_MAGIC);

      const ENUM_POSITION_TYPE broker_type =
         (ENUM_POSITION_TYPE)PositionGetInteger(
            POSITION_TYPE);

      ENUM_FTS_POSITION_DIRECTION broker_direction =
         FTS_POSITION_DIRECTION_NONE;

      if(!FTSResolveBrokerPositionDirection(
            broker_type,
            broker_direction,
            error_message))
         return(false);

      if(m_config.enforce_symbol_match &&
         broker_symbol !=
            m_symbol)
        {
         error_message =
            "Broker refresh detected symbol mismatch.";

         return(false);
        }

      if(m_config.enforce_magic_match &&
         broker_magic !=
            m_config.magic_number)
        {
         error_message =
            "Broker refresh detected magic-number mismatch.";

         return(false);
        }

      if(broker_direction !=
         current_position.direction)
        {
         error_message =
            "Broker refresh detected direction mismatch.";

         return(false);
        }

      const double broker_volume =
         PositionGetDouble(
            POSITION_VOLUME);

      const double broker_price =
         PositionGetDouble(
            POSITION_PRICE_CURRENT);

      const double broker_stop_loss =
         PositionGetDouble(
            POSITION_SL);

      const double broker_take_profit =
         PositionGetDouble(
            POSITION_TP);

      if(!MathIsValidNumber(
            broker_volume) ||
         !MathIsValidNumber(
            broker_price) ||
         !MathIsValidNumber(
            broker_stop_loss) ||
         !MathIsValidNumber(
            broker_take_profit) ||
         broker_volume <= 0.0 ||
         broker_price <= 0.0)
        {
         error_message =
            "Broker refresh returned invalid numeric state.";

         return(false);
        }

      if(broker_volume >
         current_position.initial_volume+
         FTS_POSITION_NUMERIC_EPSILON ||
         broker_volume >
         current_position.current_volume+
         FTS_POSITION_NUMERIC_EPSILON)
        {
         updated_position =
            current_position;

         updated_position.reconciliation_required =
            true;

         updated_position.state =
            FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED;

         updated_position.last_refresh_time =
            current_time;

         m_positions[index] =
            updated_position;

         m_reconciliation_required =
            true;

         m_safety_veto =
            true;

         error_message =
            "Broker refresh detected unauthorized position-volume increase.";

         return(false);
        }

      updated_position =
         current_position;

      updated_position.current_volume =
         broker_volume;

      updated_position.realized_closed_volume =
         MathMax(
            0.0,
            updated_position.initial_volume-
            broker_volume);

      updated_position.current_price =
         broker_price;

      updated_position.current_stop_loss =
         broker_stop_loss;

      updated_position.current_take_profit =
         broker_take_profit;

      updated_position.current_profit_price =
         updated_position.direction ==
            FTS_POSITION_DIRECTION_BUY ?
         broker_price-
            updated_position.initial_entry_price :
         updated_position.initial_entry_price-
            broker_price;

      updated_position.current_risk_reward =
         updated_position.initial_risk_distance_price >
            FTS_POSITION_NUMERIC_EPSILON ?
         updated_position.current_profit_price/
            updated_position.initial_risk_distance_price :
         0.0;

      updated_position.broker_position_present =
         true;

      updated_position.active =
         true;

      updated_position.closed =
         false;

      updated_position.last_refresh_time =
         current_time;

      if(updated_position.realized_closed_volume >
         FTS_POSITION_NUMERIC_EPSILON)
        {
         updated_position.state =
            FTS_MANAGED_POSITION_PARTIALLY_CLOSED;
        }
      else
      if(updated_position.trailing_state ==
            FTS_TRAILING_APPLIED ||
         updated_position.trailing_state ==
            FTS_TRAILING_ACTIVE)
        {
         updated_position.state =
            FTS_MANAGED_POSITION_TRAILING;
        }
      else
      if(updated_position.break_even_state ==
            FTS_BREAK_EVEN_APPLIED)
        {
         updated_position.state =
            FTS_MANAGED_POSITION_BREAK_EVEN;
        }
      else
        {
         updated_position.state =
            FTS_MANAGED_POSITION_ACTIVE;
        }

      updated_position.valid =
         true;

      if(!FTSValidateManagedPosition(
            updated_position,
            validation_error))
        {
         error_message =
            StringFormat(
               "Refreshed managed position is invalid: %s",
               validation_error);

         return(false);
        }

      m_positions[index] =
         updated_position;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Apply successful action state metadata.                         |
   //+------------------------------------------------------------------+
   void ApplySuccessfulActionMetadata(
      SFTSManagedPosition      &position,
      SFTSPositionActionIntent &intent,
      SFTSPositionActionResult &result)
     {
      position.last_action_time =
         result.completion_time;

      if(intent.action_type ==
         FTS_POSITION_ACTION_MOVE_BREAK_EVEN)
        {
         position.break_even_state =
            FTS_BREAK_EVEN_APPLIED;

         position.state =
            FTS_MANAGED_POSITION_BREAK_EVEN;
        }
      else
      if(intent.action_type ==
         FTS_POSITION_ACTION_TRAIL_STOP)
        {
         position.trailing_state =
            FTS_TRAILING_APPLIED;

         position.state =
            FTS_MANAGED_POSITION_TRAILING;
        }
      else
      if(intent.action_type ==
            FTS_POSITION_ACTION_PARTIAL_CLOSE ||
         intent.action_type ==
            FTS_POSITION_ACTION_FULL_CLOSE)
        {
         const int partial_index =
            intent.partial_exit_index;

         if(partial_index >= 0 &&
            partial_index <
               FTS_MAX_POSITION_PARTIAL_EXITS)
           {
            position.partial_exits[
               partial_index].triggered =
               true;

            position.partial_exits[
               partial_index].applied =
               true;

            position.partial_exits[
               partial_index].state =
               FTS_PARTIAL_EXIT_COMPLETED;

            position.partial_exits[
               partial_index].requested_close_volume =
               result.requested_close_volume;

            position.partial_exits[
               partial_index].executed_close_volume =
               result.executed_close_volume;

            position.partial_exits[
               partial_index].request_time =
               result.request_time;

            position.partial_exits[
               partial_index].completion_time =
               result.completion_time;
           }

         if(intent.action_type ==
            FTS_POSITION_ACTION_FULL_CLOSE)
           {
            position.state =
               FTS_MANAGED_POSITION_CLOSED;
           }
         else
           {
            position.state =
               FTS_MANAGED_POSITION_PARTIALLY_CLOSED;
           }
        }
     }

   //+------------------------------------------------------------------+
   //| Copy action history for duplicate checking.                     |
   //+------------------------------------------------------------------+
   bool CopyExecutionHistory(
      SFTSPositionActionRecord &history[],
      int                      &history_count,
      string                   &error_message)
     {
      ArrayFree(
         history);

      history_count =
         0;

      error_message =
         "";

      if(m_archive.HistoryCount() <= 0)
         return(true);

      return(
         m_archive.CopyHistory(
            history,
            history_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Update public engine snapshot.                                  |
   //+------------------------------------------------------------------+
   void UpdateSnapshot()
     {
      m_snapshot.Reset();

      m_snapshot.symbol =
         m_symbol;

      m_snapshot.timeframe =
         m_timeframe;

      m_snapshot.engine_state =
         m_state;

      m_snapshot.recovery_state =
         m_recovery_state;

      m_snapshot.management_cycle =
         m_management_cycle;

      m_snapshot.managed_position_count =
         (ulong)m_position_count;

      m_snapshot.active_position_count =
         (ulong)ActivePositionCountInternal();

      m_snapshot.action_record_count =
         (ulong)m_archive.HistoryCount();

      if(m_position_count > 0)
        {
         m_snapshot.latest_managed_position_id =
            m_positions[m_position_count-1].managed_position_id;

         m_snapshot.latest_position_ticket =
            m_positions[m_position_count-1].position_ticket;
        }

      m_snapshot.latest_action_id =
         m_latest_action_id;

      SFTSPositionActionRecord latest_record;
      latest_record.Reset();

      string latest_error =
         "";

      if(m_archive.HistoryCount() > 0 &&
         m_archive.GetLatestRecord(
            latest_record,
            latest_error))
        {
         m_snapshot.latest_action_type =
            latest_record.intent.action_type;

         m_snapshot.latest_action_state =
            latest_record.result.state;
        }

      SFTSPositionStatistics statistics;
      statistics.Reset();

      string statistics_error =
         "";

      if(m_archive.GetStatistics(
            statistics,
            statistics_error))
        {
         m_snapshot.initialization_time =
            statistics.initialization_time;

         m_snapshot.latest_management_time =
            statistics.latest_action_time;
        }

      m_snapshot.configured =
         m_state !=
            FTS_POSITION_ENGINE_UNINITIALIZED;

      m_snapshot.initialized =
         m_initialized;

      m_snapshot.running =
         m_running;

      m_snapshot.operational =
         m_initialized &&
         m_running &&
         !m_safety_veto &&
         !m_reconciliation_required &&
         m_state ==
            FTS_POSITION_ENGINE_RUNNING;

      m_snapshot.recovery_required =
         m_reconciliation_required;

      m_snapshot.capital_safety_warning =
         m_safety_veto ||
         m_reconciliation_required;

      m_snapshot.last_error =
         m_last_error;

      m_snapshot.valid =
         true;
     }

   //+------------------------------------------------------------------+
   //| Set engine failure state.                                       |
   //+------------------------------------------------------------------+
   void SetFailure(
      const string error_message)
     {
      m_last_error =
         error_message;

      m_state =
         FTS_POSITION_ENGINE_FAILED;

      m_safety_veto =
         true;

      UpdateSnapshot();
     }

   //+------------------------------------------------------------------+
   //| Build a completed no-action cycle.                              |
   //+------------------------------------------------------------------+
   bool CompleteNoActionCycle(
      SFTSManagedPosition               &position,
      const ulong                        start_microseconds,
      const datetime                     start_time,
      SFTSPositionManagementCycleResult &cycle_result,
      string                            &error_message)
     {
      cycle_result.managed_position_id =
         position.managed_position_id;

      cycle_result.position_ticket =
         position.position_ticket;

      cycle_result.selected_action =
         FTS_POSITION_ACTION_NONE;

      cycle_result.action_state =
         FTS_POSITION_ACTION_STATE_NONE;

      cycle_result.start_time =
         start_time;

      cycle_result.completion_time =
         FTSPositionSafeCurrentTime();

      cycle_result.elapsed_microseconds =
         ElapsedMicroseconds(
            start_microseconds);

      cycle_result.position_refreshed =
         true;

      cycle_result.action_selected =
         false;

      cycle_result.action_executed =
         false;

      cycle_result.action_archived =
         false;

      cycle_result.reconciliation_required =
         false;

      cycle_result.safety_veto =
         false;

      cycle_result.successful =
         true;

      cycle_result.summary =
         StringFormat(
            "cycle_id=%I64u managed_id=%I64u ticket=%I64u "
            "result=NO_ACTION rr=%.4f state=%s elapsed_us=%I64u",
            cycle_result.cycle_id,
            position.managed_position_id,
            position.position_ticket,
            position.current_risk_reward,
            FTSManagedPositionStateToString(
               position.state),
            cycle_result.elapsed_microseconds);

      cycle_result.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidatePositionManagementCycleResult(
            cycle_result,
            validation_error))
        {
         cycle_result.valid =
            false;

         cycle_result.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSPositionManagementEngine()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      ArrayFree(
         m_positions);

      m_position_count =
         0;

      m_snapshot.Reset();
      m_latest_reconciliation_report.Reset();

      m_state =
         FTS_POSITION_ENGINE_UNINITIALIZED;

      m_recovery_state =
         FTS_POSITION_RECOVERY_NONE;

      m_management_cycle =
         0;

      m_latest_action_id =
         0;

      m_last_management_tick =
         0;

      m_initialized =
         false;

      m_running =
         false;

      m_managing =
         false;

      m_safety_veto =
         false;

      m_reconciliation_required =
         false;

      m_last_error =
         "";

      m_pending_action_ticket =
         0;

      m_pending_action_intent.Reset();
      m_pending_position_before.Reset();

      m_pending_action_start_time =
         0;

      m_pending_action_start_microseconds =
         0;
     }

   //+------------------------------------------------------------------+
   //| Initialize complete Position Management Engine.                 |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                    symbol,
      const ENUM_TIMEFRAMES           timeframe,
      SFTSPositionManagementConfig   &configuration,
      string                         &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Position Management Engine is already initialized.";

         return(false);
        }

      m_state =
         FTS_POSITION_ENGINE_INITIALIZING;

      if(StringLen(
            symbol) == 0)
        {
         error_message =
            "Position Management Engine symbol cannot be empty.";

         SetFailure(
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
            "Position Management Engine timeframe is invalid.";

         SetFailure(
            error_message);

         return(false);
        }

      if(!configuration.Validate(
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_registration.Initialize(
            symbol,
            resolved_timeframe,
            configuration,
            error_message))
        {
         SetFailure(
            error_message);

         return(false);
        }

      if(!m_rule_evaluator.Initialize(
            symbol,
            configuration,
            error_message))
        {
         m_registration.Shutdown();

         SetFailure(
            error_message);

         return(false);
        }

      if(!m_transaction_synchronizer.Initialize(
            symbol,
            configuration,
            error_message))
        {
         m_rule_evaluator.Shutdown();
         m_registration.Shutdown();

         SetFailure(
            error_message);

         return(false);
        }

      if(!m_reconciliation.Initialize(
            symbol,
            configuration,
            error_message))
        {
         m_transaction_synchronizer.Shutdown();

         m_rule_evaluator.Shutdown();
         m_registration.Shutdown();

         SetFailure(
            error_message);

         return(false);
        }

      if(!m_archive.Initialize(
            FTS_MAX_POSITION_ACTION_RECORDS,
            error_message))
        {
         m_reconciliation.Shutdown();
         m_transaction_synchronizer.Shutdown();

         m_rule_evaluator.Shutdown();
         m_registration.Shutdown();

         SetFailure(
            error_message);

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      ArrayFree(
         m_positions);

      m_position_count =
         0;

      m_latest_reconciliation_report.Reset();

      m_recovery_state =
         FTS_POSITION_RECOVERY_NONE;

      m_management_cycle =
         0;

      m_latest_action_id =
         0;

      m_last_management_tick =
         GetTickCount();

      m_initialized =
         true;

      m_running =
         false;

      m_managing =
         false;

      m_safety_veto =
         false;

      m_reconciliation_required =
         false;

      m_last_error =
         "";

      m_state =
         FTS_POSITION_ENGINE_INITIALIZED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start management cycles.                                        |
   //+------------------------------------------------------------------+
   bool Start(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Position Management Engine is already running.";

         return(false);
        }

      if(m_safety_veto ||
         m_reconciliation_required)
        {
         error_message =
            "Position Management Engine cannot start while a safety veto or reconciliation requirement exists.";

         return(false);
        }

      m_running =
         true;

      m_state =
         FTS_POSITION_ENGINE_RUNNING;

      m_last_management_tick =
         GetTickCount();

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop management cycles without destroying state.                |
   //+------------------------------------------------------------------+
   bool Stop(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      if(m_managing)
        {
         error_message =
            "Position Management Engine cannot stop during active execution.";

         return(false);
        }

      m_running =
         false;

      m_state =
         FTS_POSITION_ENGINE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Register one successful Phase 18 execution.                     |
   //+------------------------------------------------------------------+
   bool RegisterExecution(
      SFTSExecutionRecord &execution_record,
      SFTSManagedPosition &managed_position,
      string              &error_message)
     {
      managed_position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      if(m_safety_veto ||
         m_reconciliation_required)
        {
         error_message =
            "Position registration is blocked by capital-safety state.";

         return(false);
        }

      if(!m_registration.RegisterExecution(
            execution_record,
            managed_position,
            error_message))
        {
         m_last_error =
            error_message;

         return(false);
        }

      if(!AppendManagedPosition(
            managed_position,
            error_message))
        {
         m_last_error =
            error_message;

         return(false);
        }

      if(!m_archive.RegisterManagedPosition(
            managed_position,
            error_message))
        {
         m_last_error =
            error_message;

         return(false);
        }

      string seed_error =
         "";

      if(!m_reconciliation.SeedMappings(
            m_positions,
            m_position_count,
            seed_error))
        {
         m_positions[
            m_position_count-1].reconciliation_required =
            true;

         m_positions[
            m_position_count-1].state =
            FTS_MANAGED_POSITION_RECONCILIATION_REQUIRED;

         m_reconciliation_required =
            true;

         m_safety_veto =
            true;

         m_last_error =
            seed_error;

         error_message =
            seed_error;

         UpdateSnapshot();

         return(false);
        }

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Run reconciliation against live broker exposure.                |
   //+------------------------------------------------------------------+
   bool Reconcile(
      SFTSPositionReconciliationReport &report,
      string                           &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      if(m_managing)
        {
         error_message =
            "Position reconciliation cannot run during action execution.";

         return(false);
        }

      m_recovery_state =
         FTS_POSITION_RECOVERY_SCANNING;

      const bool reconciled =
         m_reconciliation.Reconcile(
            m_positions,
            m_position_count,
            report,
            error_message);

      m_latest_reconciliation_report =
         report;

      m_reconciliation_required =
         report.valid &&
         report.reconciliation_required;

      m_safety_veto =
         !report.valid ||
         report.safety_veto ||
         report.unresolved_exposure ||
         report.error_count > 0;

      if(reconciled &&
         !m_safety_veto &&
         !m_reconciliation_required)
        {
         m_recovery_state =
            report.recovered_positions > 0 ?
            FTS_POSITION_RECOVERY_MATCHED :
            FTS_POSITION_RECOVERY_NO_EXPOSURE;

         for(int i = 0;
             i < m_position_count;
             i++)
           {
            if(!m_positions[i].valid)
               continue;

            if(m_positions[i].reconciliation_required)
               continue;

            if(m_positions[i].state ==
               FTS_MANAGED_POSITION_RECOVERED)
              {
               m_positions[i].recovered =
                  true;
              }
           }
        }
      else
        {
         m_recovery_state =
            report.unresolved_exposure ?
            FTS_POSITION_RECOVERY_UNMATCHED :
            FTS_POSITION_RECOVERY_RECONCILIATION_REQUIRED;
        }

      string population_error =
         "";

      m_archive.RefreshPositionPopulation(
         m_positions,
         m_position_count,
         population_error);

      if(StringLen(
            error_message) > 0)
        {
         m_last_error =
            error_message;
        }

      UpdateSnapshot();

      return(
         reconciled &&
         !m_safety_veto &&
         !m_reconciliation_required);
     }

   //+------------------------------------------------------------------+
   //| Program 14: select (but do not execute) the next management     |
   //| action for one position. Broker execution now lives solely in   |
   //| Execution/FTS_TradeExecutionEngine.mqh; the caller (an           |
   //| Integration-level runtime coordinator, mirroring the existing   |
   //| Entry/Risk-to-Execution wiring pattern) must build an            |
   //| SFTSExecutionPositionActionIntent from cycle_result.intent, bind |
   //| an SFTSExecutionPositionActionAuthorization, call                |
   //| CFTSTradeExecutionEngine::ExecuteAuthorizedPositionAction(), and |
   //| then call CommitActionOutcome() with the returned record to      |
   //| finish this cycle. m_managing stays true and the engine is       |
   //| locked to further SelectPendingAction() calls for any ticket    |
   //| until CommitActionOutcome() runs (success or failure).           |
   //+------------------------------------------------------------------+
   bool SelectPendingAction(
      const ulong                         position_ticket,
      SFTSPositionManagementCycleResult  &cycle_result,
      string                             &error_message)
     {
      cycle_result.Reset();

      error_message =
         "";

      if(!m_initialized ||
         !m_running ||
         m_state !=
            FTS_POSITION_ENGINE_RUNNING)
        {
         error_message =
            "Position Management Engine is not operational.";

         return(false);
        }

      if(m_managing)
        {
         error_message =
            "Position Management Engine is already processing a management cycle.";

         return(false);
        }

      if(m_safety_veto ||
         m_reconciliation_required)
        {
         error_message =
            "Position management is blocked by capital-safety state.";

         return(false);
        }

      const int position_index =
         FindPositionIndexByTicket(
            position_ticket);

      if(position_index < 0)
        {
         error_message =
            "Managed position ticket was not found.";

         return(false);
        }

      m_managing =
         true;

      const ulong start_microseconds =
         GetMicrosecondCount();

      const datetime start_time =
         FTSPositionSafeCurrentTime();

      if(start_time <= 0)
        {
         m_managing =
            false;

         error_message =
            "Unable to resolve Position Management cycle start time.";

         return(false);
        }

      m_management_cycle++;

      if(m_management_cycle == 0)
        {
         m_managing =
            false;

         error_message =
            "Position Management cycle identifier overflow.";

         SetFailure(
            error_message);

         return(false);
        }

      cycle_result.cycle_id =
         m_management_cycle;

      SFTSManagedPosition refreshed_position;
      refreshed_position.Reset();

      if(!RefreshPositionFromBroker(
            position_index,
            refreshed_position,
            error_message))
        {
         cycle_result.managed_position_id =
            m_positions[position_index].managed_position_id;

         cycle_result.position_ticket =
            m_positions[position_index].position_ticket;

         cycle_result.start_time =
            start_time;

         cycle_result.completion_time =
            FTSPositionSafeCurrentTime();

         cycle_result.elapsed_microseconds =
            ElapsedMicroseconds(
               start_microseconds);

         cycle_result.reconciliation_required =
            m_positions[position_index].reconciliation_required ||
            m_reconciliation_required;

         cycle_result.safety_veto =
            m_safety_veto;

         cycle_result.error_message =
            error_message;

         cycle_result.valid =
            true;

         m_last_error =
            error_message;

         m_managing =
            false;

         UpdateSnapshot();

         return(false);
        }

      cycle_result.position_refreshed =
         true;

      if(refreshed_position.closed ||
         !refreshed_position.active)
        {
         const bool completed =
            CompleteNoActionCycle(
               refreshed_position,
               start_microseconds,
               start_time,
               cycle_result,
               error_message);

         m_managing =
            false;

         UpdateSnapshot();

         return(completed);
        }

      if(refreshed_position.reconciliation_required)
        {
         m_reconciliation_required =
            true;

         m_safety_veto =
            true;

         cycle_result.managed_position_id =
            refreshed_position.managed_position_id;

         cycle_result.position_ticket =
            refreshed_position.position_ticket;

         cycle_result.start_time =
            start_time;

         cycle_result.completion_time =
            FTSPositionSafeCurrentTime();

         cycle_result.elapsed_microseconds =
            ElapsedMicroseconds(
               start_microseconds);

         cycle_result.reconciliation_required =
            true;

         cycle_result.safety_veto =
            true;

         cycle_result.error_message =
            "Managed position requires reconciliation.";

         cycle_result.valid =
            true;

         error_message =
            cycle_result.error_message;

         m_last_error =
            error_message;

         m_managing =
            false;

         UpdateSnapshot();

         return(false);
        }

      double point =
         0.0;

      double volume_minimum =
         0.0;

      double volume_step =
         0.0;

      if(!SymbolInfoDouble(
            m_symbol,
            SYMBOL_POINT,
            point) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_VOLUME_MIN,
            volume_minimum) ||
         !SymbolInfoDouble(
            m_symbol,
            SYMBOL_VOLUME_STEP,
            volume_step))
        {
         m_managing =
            false;

         error_message =
            StringFormat(
               "Unable to capture management symbol constraints. Error=%d.",
               GetLastError());

         m_last_error =
            error_message;

         return(false);
        }

      SFTSPositionActionIntent selected_intent;
      selected_intent.Reset();

      SFTSPositionActionRejection partial_rejection;
      partial_rejection.Reset();

      SFTSPositionActionRejection break_even_rejection;
      break_even_rejection.Reset();

      SFTSPositionActionRejection trailing_rejection;
      trailing_rejection.Reset();

      string evaluation_error =
         "";

      bool action_selected =
         false;

      // Precedence 1: configured exposure reduction.
      if(m_rule_evaluator.EvaluatePartialExit(
            refreshed_position,
            volume_minimum,
            volume_step,
            selected_intent,
            partial_rejection,
            evaluation_error))
        {
         action_selected =
            true;
        }
      else
        {
         selected_intent.Reset();
         evaluation_error =
            "";

         // Precedence 2: break-even protection.
         if(m_rule_evaluator.EvaluateBreakEven(
               refreshed_position,
               point,
               selected_intent,
               break_even_rejection,
               evaluation_error))
           {
            action_selected =
               true;
           }
         else
           {
            selected_intent.Reset();
            evaluation_error =
               "";

            // Precedence 3: trailing protection.
            if(m_rule_evaluator.EvaluateTrailing(
                  refreshed_position,
                  point,
                  selected_intent,
                  trailing_rejection,
                  evaluation_error))
              {
               action_selected =
                  true;
              }
           }
        }

      if(!action_selected)
        {
         const bool completed =
            CompleteNoActionCycle(
               refreshed_position,
               start_microseconds,
               start_time,
               cycle_result,
               error_message);

         m_managing =
            false;

         UpdateSnapshot();

         return(completed);
        }

      cycle_result.action_selected =
         true;

      cycle_result.selected_action =
         selected_intent.action_type;

      cycle_result.intent =
         selected_intent;

      cycle_result.managed_position_id =
         refreshed_position.managed_position_id;

      cycle_result.position_ticket =
         refreshed_position.position_ticket;

      cycle_result.start_time =
         start_time;

      m_latest_action_id =
         selected_intent.action_id;

      // Stash pending state for CommitActionOutcome(). m_managing stays
      // true -- the engine is locked to this in-flight action until the
      // caller commits (or the caller's own timeout logic gives up and
      // the process restarts, at which point Execution's own recovery
      // infrastructure -- not Position's -- is responsible for resolving
      // any in-flight broker submission).
      m_pending_action_ticket =
         position_ticket;

      m_pending_action_intent =
         selected_intent;

      m_pending_position_before =
         refreshed_position;

      m_pending_action_start_time =
         start_time;

      m_pending_action_start_microseconds =
         start_microseconds;

      cycle_result.valid =
         true;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Program 14: commit the outcome of one Execution-authorized       |
   //| position action back onto the managed position, translating      |
   //| Execution's own SFTSExecutionPositionActionRecord into Position's|
   //| own archival types. Must follow a successful SelectPendingAction()|
   //| call for the same ticket.                                        |
   //+------------------------------------------------------------------+
   bool CommitActionOutcome(
      SFTSExecutionPositionActionRecord &execution_record,
      SFTSPositionManagementCycleResult &cycle_result,
      string                             &error_message)
     {
      cycle_result.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      if(!m_managing ||
         m_pending_action_ticket == 0)
        {
         error_message =
            "Position Management Engine has no pending action awaiting commit.";

         return(false);
        }

      const int position_index =
         FindPositionIndexByTicket(
            m_pending_action_ticket);

      if(position_index < 0)
        {
         m_managing =
            false;

         m_pending_action_ticket =
            0;

         error_message =
            "Pending managed-position ticket was not found.";

         return(false);
        }

      SFTSManagedPosition position_before =
         m_pending_position_before;

      SFTSPositionActionIntent intent =
         m_pending_action_intent;

      const datetime start_time =
         m_pending_action_start_time;

      const ulong start_microseconds =
         m_pending_action_start_microseconds;

      cycle_result.cycle_id =
         m_management_cycle;

      cycle_result.managed_position_id =
         position_before.managed_position_id;

      cycle_result.position_ticket =
         position_before.position_ticket;

      cycle_result.action_selected =
         true;

      cycle_result.selected_action =
         intent.action_type;

      cycle_result.intent =
         intent;

      cycle_result.position_refreshed =
         true;

      cycle_result.start_time =
         start_time;

      SFTSPositionActionRequest translated_request;
      translated_request.Reset();

      translated_request.action_id =
         intent.action_id;

      translated_request.managed_position_id =
         intent.managed_position_id;

      translated_request.position_ticket =
         intent.position_ticket;

      translated_request.action_type =
         intent.action_type;

      translated_request.request =
         execution_record.request_record.request;

      translated_request.normalized_close_volume =
         execution_record.request_record.normalized_close_volume;

      translated_request.normalized_stop_loss =
         execution_record.request_record.normalized_stop_loss;

      translated_request.normalized_take_profit =
         execution_record.request_record.normalized_take_profit;

      translated_request.build_time =
         execution_record.request_record.build_time;

      translated_request.checked =
         execution_record.check_result.checked;

      translated_request.valid =
         execution_record.request_record.valid;

      translated_request.comment =
         execution_record.request_record.comment;

      translated_request.error_message =
         execution_record.request_record.error_message;

      cycle_result.request =
         translated_request;

      const bool successful =
         execution_record.execution_result.valid &&
         execution_record.execution_result.successful;

      SFTSPositionActionResult translated_result;
      translated_result.Reset();

      translated_result.result_id =
         execution_record.execution_result.result_id;

      translated_result.action_id =
         intent.action_id;

      translated_result.managed_position_id =
         intent.managed_position_id;

      translated_result.position_ticket =
         intent.position_ticket;

      translated_result.action_type =
         intent.action_type;

      translated_result.state =
         successful ?
         FTS_POSITION_ACTION_STATE_APPLIED :
         (execution_record.execution_result.valid &&
          execution_record.execution_result.broker_accepted ?
          FTS_POSITION_ACTION_STATE_FAILED :
          FTS_POSITION_ACTION_STATE_REJECTED);

      // Program 14 note: fine-grained rejection classification is now
      // Execution's exclusive concern (per its own ENUM_FTS_EXECUTION_
      // REJECTION_REASON); Position retains only a coarse ORDER_CHECK_
      // FAILED vs ORDER_SEND_FAILED distinction here for diagnostic
      // purposes, with the full human-readable reason still carried in
      // error_message below.
      translated_result.failure_reason =
         successful ?
         FTS_POSITION_REJECTION_NONE :
         (execution_record.check_result.checked ?
          FTS_POSITION_REJECTION_ORDER_SEND_FAILED :
          FTS_POSITION_REJECTION_ORDER_CHECK_FAILED);

      translated_result.broker_result =
         execution_record.execution_result.broker_result;

      translated_result.broker_retcode =
         execution_record.execution_result.broker_retcode;

      translated_result.terminal_error =
         execution_record.execution_result.terminal_error;

      translated_result.requested_close_volume =
         execution_record.execution_result.requested_close_volume;

      translated_result.executed_close_volume =
         execution_record.execution_result.executed_close_volume;

      translated_result.volume_before =
         execution_record.execution_result.volume_before;

      translated_result.volume_after =
         execution_record.execution_result.volume_after;

      translated_result.requested_stop_loss =
         execution_record.execution_result.requested_stop_loss;

      translated_result.applied_stop_loss =
         execution_record.execution_result.applied_stop_loss;

      translated_result.requested_take_profit =
         execution_record.execution_result.requested_take_profit;

      translated_result.applied_take_profit =
         execution_record.execution_result.applied_take_profit;

      translated_result.attempts =
         execution_record.execution_result.attempts;

      translated_result.elapsed_microseconds =
         execution_record.execution_result.elapsed_microseconds;

      translated_result.request_time =
         execution_record.execution_result.request_time;

      translated_result.completion_time =
         execution_record.execution_result.completion_time;

      translated_result.broker_accepted =
         execution_record.execution_result.broker_accepted;

      translated_result.exposure_reduced =
         execution_record.execution_result.exposure_reduced;

      translated_result.protection_improved =
         execution_record.execution_result.protection_improved;

      translated_result.retry_exhausted =
         execution_record.execution_result.retry_exhausted;

      translated_result.successful =
         successful;

      translated_result.valid =
         execution_record.execution_result.valid;

      translated_result.broker_comment =
         execution_record.execution_result.broker_comment;

      translated_result.summary =
         execution_record.execution_result.summary;

      translated_result.error_message =
         StringLen(
            execution_record.execution_result.error_message) > 0 ?
         execution_record.execution_result.error_message :
         execution_record.error_message;

      cycle_result.action_result =
         translated_result;

      cycle_result.action_executed =
         successful;

      cycle_result.action_state =
         translated_result.state;

      cycle_result.rejection_reason =
         translated_result.failure_reason;

      if(!successful)
        {
         cycle_result.reconciliation_required =
            false;

         cycle_result.safety_veto =
            false;

         cycle_result.successful =
            false;

         cycle_result.completion_time =
            FTSPositionSafeCurrentTime();

         cycle_result.elapsed_microseconds =
            ElapsedMicroseconds(
               start_microseconds);

         cycle_result.error_message =
            translated_result.error_message;

         cycle_result.valid =
            true;

         m_last_error =
            cycle_result.error_message;

         error_message =
            cycle_result.error_message;

         m_managing =
            false;

         m_pending_action_ticket =
            0;

         UpdateSnapshot();

         return(false);
        }

      SFTSManagedPosition position_after;
      position_after.Reset();

      if(!RefreshPositionFromBroker(
            position_index,
            position_after,
            error_message))
        {
         m_reconciliation_required =
            true;

         m_safety_veto =
            true;

         cycle_result.completion_time =
            FTSPositionSafeCurrentTime();

         cycle_result.elapsed_microseconds =
            ElapsedMicroseconds(
               start_microseconds);

         cycle_result.action_state =
            FTS_POSITION_ACTION_STATE_FAILED;

         cycle_result.reconciliation_required =
            true;

         cycle_result.safety_veto =
            true;

         cycle_result.successful =
            false;

         cycle_result.error_message =
            error_message;

         cycle_result.valid =
            true;

         m_last_error =
            error_message;

         m_managing =
            false;

         m_pending_action_ticket =
            0;

         UpdateSnapshot();

         return(false);
        }

      ApplySuccessfulActionMetadata(
          position_after,
          intent,
          translated_result);

      m_positions[position_index] =
          position_after;

      // PGM-26 Phase 04 (F-006): Option-B under-close accounting. A
      // successful PARTIAL_CLOSE that executed under its requested volume
      // still completes its rung once, but the shortfall is surfaced on the
      // cycle result instead of being silently absorbed.
      const bool action_was_partial_close =
          intent.action_type ==
              FTS_POSITION_ACTION_PARTIAL_CLOSE;

      const bool action_under_close =
          action_was_partial_close &&
          translated_result.successful &&
          translated_result.executed_close_volume+
              FTS_POSITION_NUMERIC_EPSILON <
          translated_result.requested_close_volume;

      if(action_under_close)
        {
         cycle_result.under_close =
             true;

         cycle_result.under_close_requested_volume =
             translated_result.requested_close_volume;

         cycle_result.under_close_executed_volume =
             translated_result.executed_close_volume;
        }

      // PGM-26 Phase 04 (F-006): rung-sum invariant -- executed close volume
      // across applied rungs must never exceed the position's initial
      // volume; breach fails the cycle closed with reconciliation required.
      double executed_close_volume_sum =
          0.0;

      for(int rung_index = 0;
          rung_index < FTS_MAX_POSITION_PARTIAL_EXITS;
          rung_index++)
        {
         if(position_after.partial_exits[rung_index].valid &&
            position_after.partial_exits[rung_index].applied)
           {
            executed_close_volume_sum +=
                position_after.partial_exits[rung_index].
                    executed_close_volume;
           }
        }

      if(executed_close_volume_sum >
          position_after.initial_volume+FTS_POSITION_NUMERIC_EPSILON)
        {
         error_message =
             StringFormat(
                "Partial-exit executed volume sum %.8f exceeds initial volume %.8f for managed position %I64u; failing closed.",
                executed_close_volume_sum,
                position_after.initial_volume,
                cycle_result.managed_position_id);

         m_reconciliation_required =
             true;

         m_safety_veto =
             true;

         cycle_result.completion_time =
             FTSPositionSafeCurrentTime();

         cycle_result.elapsed_microseconds =
             ElapsedMicroseconds(
                start_microseconds);

         cycle_result.action_state =
             FTS_POSITION_ACTION_STATE_FAILED;

         cycle_result.reconciliation_required =
             true;

         cycle_result.safety_veto =
             true;

         cycle_result.successful =
             false;

         cycle_result.error_message =
             error_message;

         cycle_result.valid =
             true;

         m_last_error =
             error_message;

         m_managing =
             false;

         m_pending_action_ticket =
             0;

         UpdateSnapshot();

         return(false);
        }

      SFTSPositionActionRecord archive_record;
      archive_record.Reset();

      if(!m_archive.ArchiveAction(
            position_before,
            intent,
            translated_request,
            translated_result,
            position_after,
            false,
            true,
            archive_record,
            error_message))
        {
         m_reconciliation_required =
            true;

         m_safety_veto =
            true;

         cycle_result.completion_time =
            FTSPositionSafeCurrentTime();

         cycle_result.elapsed_microseconds =
            ElapsedMicroseconds(
               start_microseconds);

         cycle_result.action_state =
            FTS_POSITION_ACTION_STATE_FAILED;

         cycle_result.reconciliation_required =
            true;

         cycle_result.safety_veto =
            true;

         cycle_result.successful =
            false;

         cycle_result.error_message =
            error_message;

         cycle_result.valid =
            true;

         m_last_error =
            error_message;

         m_managing =
            false;

         m_pending_action_ticket =
            0;

         UpdateSnapshot();

         return(false);
        }

      cycle_result.archive_record =
         archive_record;

      cycle_result.action_archived =
         true;

      cycle_result.action_state =
         translated_result.state;

      cycle_result.rejection_reason =
         FTS_POSITION_REJECTION_NONE;

      cycle_result.completion_time =
         FTSPositionSafeCurrentTime();

      cycle_result.elapsed_microseconds =
         ElapsedMicroseconds(
            start_microseconds);

      cycle_result.reconciliation_required =
         false;

      cycle_result.safety_veto =
         false;

      cycle_result.successful =
         true;

      cycle_result.summary =
         StringFormat(
            "cycle_id=%I64u managed_id=%I64u ticket=%I64u "
            "action=%s result=SUCCESS record_id=%I64u "
            "volume_before=%.8f volume_after=%.8f "
            "sl_before=%.10f sl_after=%.10f elapsed_us=%I64u",
            cycle_result.cycle_id,
            cycle_result.managed_position_id,
            cycle_result.position_ticket,
            FTSPositionActionTypeToString(
               cycle_result.selected_action),
            archive_record.record_id,
            position_before.current_volume,
            position_after.current_volume,
            position_before.current_stop_loss,
            position_after.current_stop_loss,
            cycle_result.elapsed_microseconds);

      if(action_under_close)
        {
         cycle_result.summary =
            StringFormat(
               "%s under_close=true requested=%.8f executed=%.8f remainder_tracked=true",
               cycle_result.summary,
               cycle_result.under_close_requested_volume,
               cycle_result.under_close_executed_volume);
        }

      cycle_result.valid =
          true;

      string cycle_validation_error =
         "";

      if(!FTSValidatePositionManagementCycleResult(
            cycle_result,
            cycle_validation_error))
        {
         cycle_result.valid =
            false;

         cycle_result.error_message =
            cycle_validation_error;

         error_message =
            cycle_validation_error;

         m_reconciliation_required =
            true;

         m_safety_veto =
            true;

         m_last_error =
            error_message;

         m_managing =
            false;

         m_pending_action_ticket =
            0;

         UpdateSnapshot();

         return(false);
        }

      string population_error =
         "";

      m_archive.RefreshPositionPopulation(
         m_positions,
         m_position_count,
         population_error);

      m_last_error =
         "";

      m_managing =
         false;

      m_pending_action_ticket =
         0;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Forward one OnTradeTransaction callback.                        |
   //+------------------------------------------------------------------+
   bool ProcessTradeTransaction(
      const MqlTradeTransaction    &transaction,
      const MqlTradeRequest        &request,
      const MqlTradeResult         &result,
      SFTSPositionTransactionEvent &event_record,
      string                       &error_message)
     {
      event_record.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      bool reconciliation_required =
         false;

      if(!m_transaction_synchronizer.Process(
            transaction,
            request,
            result,
            m_positions,
            m_position_count,
            event_record,
            reconciliation_required,
            error_message))
        {
         m_last_error =
            error_message;

         return(false);
        }

      if(reconciliation_required ||
         event_record.reconciliation_required ||
         event_record.exposure_increased)
        {
         m_reconciliation_required =
            true;

         // PGM-26 Phase 04 (F-008): a provenance-matched execution burst is
         // flagged for reconciliation but no longer vetoes the engine; any
         // other exposure increase keeps the conservative veto.
         m_safety_veto =
            event_record.exposure_increased &&
            !event_record.expected_provenanced_growth;

         m_recovery_state =
            FTS_POSITION_RECOVERY_RECONCILIATION_REQUIRED;
        }

      string population_error =
         "";

      m_archive.RefreshPositionPopulation(
         m_positions,
         m_position_count,
         population_error);

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return one managed position by ticket.                          |
   //+------------------------------------------------------------------+
   bool GetManagedPositionByTicket(
      const ulong           position_ticket,
      SFTSManagedPosition  &position,
      string               &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      const int index =
         FindPositionIndexByTicket(
            position_ticket);

      if(index < 0)
        {
         error_message =
            "Managed position ticket was not found.";

         return(false);
        }

      position =
         m_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return one managed position by internal ID.                     |
   //+------------------------------------------------------------------+
   bool GetManagedPositionById(
      const ulong           managed_position_id,
      SFTSManagedPosition  &position,
      string               &error_message)
     {
      position.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      const int index =
         FindPositionIndexByManagedId(
            managed_position_id);

      if(index < 0)
        {
         error_message =
            "Managed-position ID was not found.";

         return(false);
        }

      position =
         m_positions[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all authoritative managed positions.                       |
   //+------------------------------------------------------------------+
   bool CopyManagedPositions(
      SFTSManagedPosition &positions[],
      int                 &copied_count,
      string              &error_message)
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
            "Position Management Engine is not initialized.";

         return(false);
        }

      if(m_position_count <= 0)
         return(true);

      if(ArrayResize(
            positions,
            m_position_count) !=
         m_position_count)
        {
         error_message =
            "Unable to allocate managed-position copy.";

         return(false);
        }

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         positions[i] =
            m_positions[i];
        }

      copied_count =
         m_position_count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy active authoritative positions.                            |
   //+------------------------------------------------------------------+
   bool CopyActivePositions(
      SFTSManagedPosition &positions[],
      int                 &copied_count,
      string              &error_message)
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
            "Position Management Engine is not initialized.";

         return(false);
        }

      const int active_count =
         ActivePositionCountInternal();

      if(active_count <= 0)
         return(true);

      if(ArrayResize(
            positions,
            active_count) !=
         active_count)
        {
         error_message =
            "Unable to allocate active managed-position copy.";

         return(false);
        }

      int output_index =
         0;

      for(int i = 0;
          i < m_position_count;
          i++)
        {
         if(!m_positions[i].valid ||
            !m_positions[i].active ||
            m_positions[i].closed)
            continue;

         positions[output_index] =
            m_positions[i];

         output_index++;
        }

      copied_count =
         output_index;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy immutable action history.                                  |
   //+------------------------------------------------------------------+
   bool CopyActionHistory(
      SFTSPositionActionRecord &records[],
      int                      &copied_count,
      string                   &error_message)
     {
      return(
         m_archive.CopyHistory(
            records,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Get latest archived action.                                     |
   //+------------------------------------------------------------------+
   bool GetLatestAction(
      SFTSPositionActionRecord &record,
      string                   &error_message)
     {
      return(
         m_archive.GetLatestRecord(
            record,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy transaction journal.                                       |
   //+------------------------------------------------------------------+
   bool CopyTransactionEvents(
      SFTSPositionTransactionEvent &events[],
      int                          &copied_count,
      string                       &error_message)
     {
      return(
         m_transaction_synchronizer.CopyEvents(
            events,
            copied_count,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy Position Management statistics.                            |
   //+------------------------------------------------------------------+
   bool GetStatistics(
      SFTSPositionStatistics &statistics,
      string                 &error_message)
     {
      return(
         m_archive.GetStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy rejection statistics.                                      |
   //+------------------------------------------------------------------+
   bool GetRejectionStatistics(
      SFTSPositionRejectionStatistics &statistics,
      string                          &error_message)
     {
      return(
         m_archive.GetRejectionStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy latency statistics.                                        |
   //+------------------------------------------------------------------+
   bool GetLatencyStatistics(
      SFTSPositionLatencyStatistics &statistics,
      string                        &error_message)
     {
      return(
         m_archive.GetLatencyStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy transaction statistics.                                    |
   //+------------------------------------------------------------------+
   bool GetTransactionStatistics(
      SFTSPositionTransactionStatistics &statistics,
      string                            &error_message)
     {
      return(
         m_transaction_synchronizer.GetStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy reconciliation statistics.                                 |
   //+------------------------------------------------------------------+
   bool GetReconciliationStatistics(
      SFTSPositionReconciliationStatistics &statistics,
      string                               &error_message)
     {
      return(
         m_reconciliation.GetStatistics(
            statistics,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Copy latest reconciliation report.                              |
   //+------------------------------------------------------------------+
   bool GetLatestReconciliationReport(
      SFTSPositionReconciliationReport &report,
      string                           &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      if(!m_latest_reconciliation_report.valid)
        {
         error_message =
            "No reconciliation report is available.";

         return(false);
        }

      report =
         m_latest_reconciliation_report;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy public engine snapshot.                                     |
   //+------------------------------------------------------------------+
   bool GetSnapshot(
      SFTSPositionManagementSnapshot &snapshot,
      string                         &error_message)
     {
      snapshot.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      UpdateSnapshot();

      snapshot =
         m_snapshot;

      string validation_error =
         "";

      if(!FTSValidatePositionManagementSnapshot(
            snapshot,
            validation_error))
        {
         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Reset statistical counters without clearing managed positions.  |
   //+------------------------------------------------------------------+
   bool ResetStatistics(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      if(!m_archive.ResetStatistics(
            error_message))
         return(false);

      string transaction_error =
         "";

      if(!m_transaction_synchronizer.ResetStatistics(
            transaction_error))
        {
         error_message =
            transaction_error;

         return(false);
        }

      string reconciliation_error =
         "";

      if(!m_reconciliation.ResetStatistics(
            reconciliation_error))
        {
         error_message =
            reconciliation_error;

         return(false);
        }

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Clear diagnostic journals while preserving managed positions.   |
   //+------------------------------------------------------------------+
   bool ClearDiagnosticHistory(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Position Management Engine is not initialized.";

         return(false);
        }

      if(m_managing)
        {
         error_message =
            "Diagnostic history cannot be cleared during management execution.";

         return(false);
        }

      if(!m_archive.ClearHistory(
            error_message))
         return(false);

      if(!m_transaction_synchronizer.ClearEvents(
            error_message))
         return(false);

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down complete engine.                                       |
   //+------------------------------------------------------------------+
   bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         m_state =
            FTS_POSITION_ENGINE_SHUTDOWN;

         return(true);
        }

      if(m_managing)
        {
         error_message =
            "Position Management Engine cannot shut down during action execution.";

         return(false);
        }

      m_running =
         false;

      m_archive.Shutdown();
      m_reconciliation.Shutdown();
      m_transaction_synchronizer.Shutdown();
      m_rule_evaluator.Shutdown();
      m_registration.Shutdown();

      ArrayFree(
         m_positions);

      m_position_count =
         0;

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_config.SetDefaults();

      m_snapshot.Reset();
      m_latest_reconciliation_report.Reset();

      m_recovery_state =
         FTS_POSITION_RECOVERY_NONE;

      m_management_cycle =
         0;

      m_latest_action_id =
         0;

      m_last_management_tick =
         0;

      m_initialized =
         false;

      m_running =
         false;

      m_managing =
         false;

      m_safety_veto =
         false;

      m_reconciliation_required =
         false;

      m_last_error =
         "";

      m_pending_action_ticket =
         0;

      m_pending_action_intent.Reset();
      m_pending_position_before.Reset();

      m_pending_action_start_time =
         0;

      m_pending_action_start_microseconds =
         0;

      m_state =
         FTS_POSITION_ENGINE_SHUTDOWN;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Public state queries.                                           |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   bool IsRunning()
     {
      return(m_running);
     }

   bool IsManaging()
     {
      return(m_managing);
     }

   bool HasSafetyVeto()
     {
      return(
         m_safety_veto ||
         m_reconciliation_required);
     }

   bool ReconciliationRequired()
     {
      return(m_reconciliation_required);
     }

   //+------------------------------------------------------------------+
   //| PGM-26 Phase 06 (F-009): fail-closed escalation latch raised by |
   //| Integration when a pending-order cancellation exhausts its      |
   //| bounded retries with the order possibly still resting at the    |
   //| broker. Idempotent; only latches ON (fail-closed direction);    |
   //| cleared solely by the engine's own reconciliation flow.         |
   //+------------------------------------------------------------------+
   bool MarkReconciliationRequired(
      const string reason,
      string       &error_message)
     {
      error_message=
         "";

      if(!m_initialized)
        {
         error_message=
            "Position Management Engine is not initialized.";

         return(false);
        }

      m_reconciliation_required=
         true;

      if(StringLen(reason)>0)
         m_last_error=
            reason;

      UpdateSnapshot();

      return(true);
     }

   int ManagedPositionCount()
     {
      return(m_position_count);
     }

   int ActivePositionCount()
     {
      return(
         ActivePositionCountInternal());
     }

   ENUM_FTS_POSITION_ENGINE_STATE State()
     {
      return(m_state);
     }

   string LastError()
     {
      return(m_last_error);
     }
  };
#endif
