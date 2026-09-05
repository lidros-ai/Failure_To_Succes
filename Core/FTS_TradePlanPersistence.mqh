//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_TradePlanPersistence.mqh                            |
//| Purpose: Durable downstream storage of approved trade plans.     |
//+------------------------------------------------------------------+
#ifndef FTS_TRADE_PLAN_PERSISTENCE_MQH
#define FTS_TRADE_PLAN_PERSISTENCE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_ApprovedTradePlan.mqh>

//+------------------------------------------------------------------+
//| Version and limits.                                              |
//+------------------------------------------------------------------+
#define FTS_TRADE_PLAN_PERSISTENCE_VERSION_MAJOR             1
#define FTS_TRADE_PLAN_PERSISTENCE_VERSION_MINOR             0
#define FTS_TRADE_PLAN_PERSISTENCE_VERSION_PATCH             0

#define FTS_TRADE_PLAN_PERSISTENCE_SCHEMA_VERSION         26033
#define FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT               3
#define FTS_TRADE_PLAN_PERSISTENCE_MAX_TEXT_LENGTH           256
#define FTS_TRADE_PLAN_PERSISTENCE_MAX_FILENAME_LENGTH        192

#define FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON       0.00000001
#define FTS_TRADE_PLAN_PERSISTENCE_PERCENT_EPSILON      0.000001
#define FTS_TRADE_PLAN_PERSISTENCE_PRICE_EPSILON        0.0000000001

//+------------------------------------------------------------------+
//| Persisted plan state.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_PERSISTED_PLAN_STATE
  {
   FTS_PERSISTED_PLAN_STATE_NONE = 0,
   FTS_PERSISTED_PLAN_STATE_CREATED,
   FTS_PERSISTED_PLAN_STATE_EXECUTION_PENDING,
   FTS_PERSISTED_PLAN_STATE_ORDER_PLACED,
   FTS_PERSISTED_PLAN_STATE_POSITION_OPEN,
   FTS_PERSISTED_PLAN_STATE_PARTIALLY_CLOSED,
   FTS_PERSISTED_PLAN_STATE_CLOSED,
   FTS_PERSISTED_PLAN_STATE_CANCELLED,
   FTS_PERSISTED_PLAN_STATE_RECONCILIATION_REQUIRED
  };

//+------------------------------------------------------------------+
//| Persisted target state.                                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_PERSISTED_TARGET_STATE
  {
   FTS_PERSISTED_TARGET_STATE_DISABLED = 0,
   FTS_PERSISTED_TARGET_STATE_PENDING,
   FTS_PERSISTED_TARGET_STATE_REACHED,
   FTS_PERSISTED_TARGET_STATE_PARTIALLY_COMPLETED,
   FTS_PERSISTED_TARGET_STATE_COMPLETED,
   FTS_PERSISTED_TARGET_STATE_CANCELLED
  };

//+------------------------------------------------------------------+
//| Plan-state text.                                                 |
//+------------------------------------------------------------------+
string FTSPersistedPlanStateToString(
   const ENUM_FTS_PERSISTED_PLAN_STATE state)
  {
   switch(state)
     {
      case FTS_PERSISTED_PLAN_STATE_NONE:
         return("NONE");

      case FTS_PERSISTED_PLAN_STATE_CREATED:
         return("CREATED");

      case FTS_PERSISTED_PLAN_STATE_EXECUTION_PENDING:
         return("EXECUTION_PENDING");

      case FTS_PERSISTED_PLAN_STATE_ORDER_PLACED:
         return("ORDER_PLACED");

      case FTS_PERSISTED_PLAN_STATE_POSITION_OPEN:
         return("POSITION_OPEN");

      case FTS_PERSISTED_PLAN_STATE_PARTIALLY_CLOSED:
         return("PARTIALLY_CLOSED");

      case FTS_PERSISTED_PLAN_STATE_CLOSED:
         return("CLOSED");

      case FTS_PERSISTED_PLAN_STATE_CANCELLED:
         return("CANCELLED");

      case FTS_PERSISTED_PLAN_STATE_RECONCILIATION_REQUIRED:
         return("RECONCILIATION_REQUIRED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Target-state text.                                               |
//+------------------------------------------------------------------+
string FTSPersistedTargetStateToString(
   const ENUM_FTS_PERSISTED_TARGET_STATE state)
  {
   switch(state)
     {
      case FTS_PERSISTED_TARGET_STATE_DISABLED:
         return("DISABLED");

      case FTS_PERSISTED_TARGET_STATE_PENDING:
         return("PENDING");

      case FTS_PERSISTED_TARGET_STATE_REACHED:
         return("REACHED");

      case FTS_PERSISTED_TARGET_STATE_PARTIALLY_COMPLETED:
         return("PARTIALLY_COMPLETED");

      case FTS_PERSISTED_TARGET_STATE_COMPLETED:
         return("COMPLETED");

      case FTS_PERSISTED_TARGET_STATE_CANCELLED:
         return("CANCELLED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Safe text for CSV persistence.                                   |
//+------------------------------------------------------------------+
string FTSPersistenceSanitizeText(const string value)
  {
   string result=value;

   StringReplace(result,"\t"," ");
   StringReplace(result,"\r"," ");
   StringReplace(result,"\n"," ");

   if(StringLen(result)>FTS_TRADE_PLAN_PERSISTENCE_MAX_TEXT_LENGTH)
      result=
         StringSubstr(
            result,
            0,
            FTS_TRADE_PLAN_PERSISTENCE_MAX_TEXT_LENGTH);

   return(result);
  }

//+------------------------------------------------------------------+
//| Double validation.                                               |
//+------------------------------------------------------------------+
bool FTSPersistenceNonNegativeDouble(const double value)
  {
   return(MathIsValidNumber(value) && value>=0.0);
  }

//+------------------------------------------------------------------+
//| Double comparison.                                               |
//+------------------------------------------------------------------+
bool FTSPersistenceNearlyEqual(
   const double first,
   const double second,
   const double tolerance)
  {
   if(!MathIsValidNumber(first) ||
      !MathIsValidNumber(second) ||
      tolerance<0.0)
      return(false);

   return(MathAbs(first-second)<=tolerance);
  }

//+------------------------------------------------------------------+
//| Hash helpers.                                                    |
//+------------------------------------------------------------------+
ulong FTSPersistenceHashByte(
   ulong      current_hash,
   const uint byte_value)
  {
   current_hash^=(ulong)(byte_value & 0xFF);
   current_hash*=1099511628211;

   return(current_hash);
  }

//+------------------------------------------------------------------+
ulong FTSPersistenceHashString(
   ulong        current_hash,
   const string value)
  {
   const int length=StringLen(value);

   for(int index=0; index<length; index++)
     {
      const ushort character=
         (ushort)StringGetCharacter(value,index);

      current_hash=
         FTSPersistenceHashByte(
            current_hash,
            (uint)(character & 0xFF));

      current_hash=
         FTSPersistenceHashByte(
            current_hash,
            (uint)((character>>8) & 0xFF));
     }

   return(FTSPersistenceHashByte(current_hash,0));
  }

//+------------------------------------------------------------------+
string FTSPersistenceHashToString(const ulong hash_value)
  {
   return(StringFormat("%016I64X",hash_value));
  }

//+------------------------------------------------------------------+
string FTSPersistenceDoubleText(
   const double value,
   const int    precision=12)
  {
   return(DoubleToString(value,precision));
  }

//+------------------------------------------------------------------+
string FTSPersistenceULongText(const ulong value)
  {
   return(StringFormat("%I64u",value));
  }

//+------------------------------------------------------------------+
string FTSPersistenceLongText(const long value)
  {
   return(StringFormat("%I64d",value));
  }

//+------------------------------------------------------------------+
//| Convert decimal text to unsigned long.                           |
//+------------------------------------------------------------------+
ulong FTSPersistenceStringToULong(const string value)
  {
   const long signed_value=(long)StringToInteger(value);

   if(signed_value<0)
      return(0);

   return((ulong)signed_value);
  }

//+------------------------------------------------------------------+
//| One persisted TP level.                                          |
//+------------------------------------------------------------------+
struct SFTSPersistedTargetState
  {
   int target_number;

   double target_price;
   double allocation_percent;
   double planned_volume;
   double completed_volume;

   ENUM_FTS_PERSISTED_TARGET_STATE state;

   datetime reached_time;
   datetime first_completion_time;
   datetime completion_time;

   ulong first_deal_ticket;
   ulong last_deal_ticket;

   bool enabled;
   bool final_target;
   bool valid;

   void Reset()
     {
      target_number=0;

      target_price=0.0;
      allocation_percent=0.0;
      planned_volume=0.0;
      completed_volume=0.0;

      state=FTS_PERSISTED_TARGET_STATE_DISABLED;

      reached_time=0;
      first_completion_time=0;
      completion_time=0;

      first_deal_ticket=0;
      last_deal_ticket=0;

      enabled=false;
      final_target=false;
      valid=false;
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid)
        {
         error_message=
            "Persisted target is not marked valid.";

         return(false);
        }

      if(target_number<1 ||
         target_number>FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT)
        {
         error_message=
            "Persisted target number is invalid.";

         return(false);
        }

      if(!enabled)
        {
         if(state!=FTS_PERSISTED_TARGET_STATE_DISABLED &&
            state!=FTS_PERSISTED_TARGET_STATE_CANCELLED)
           {
            error_message=
               "Disabled target has an active target state.";

            return(false);
           }

         if(MathAbs(target_price)>
               FTS_TRADE_PLAN_PERSISTENCE_PRICE_EPSILON ||
            MathAbs(allocation_percent)>
               FTS_TRADE_PLAN_PERSISTENCE_PERCENT_EPSILON ||
            MathAbs(planned_volume)>
               FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON ||
            MathAbs(completed_volume)>
               FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
           {
            error_message=
               "Disabled target contains nonzero trading values.";

            return(false);
           }

         return(true);
        }

      if(!MathIsValidNumber(target_price) ||
         target_price<=0.0)
        {
         error_message=
            "Enabled target has invalid target price.";

         return(false);
        }

      if(!MathIsValidNumber(allocation_percent) ||
         allocation_percent<=0.0 ||
         allocation_percent>
            100.0+FTS_TRADE_PLAN_PERSISTENCE_PERCENT_EPSILON)
        {
         error_message=
            "Enabled target has invalid allocation.";

         return(false);
        }

      if(!FTSPersistenceNonNegativeDouble(planned_volume) ||
         planned_volume<=0.0)
        {
         error_message=
            "Enabled target has invalid planned volume.";

         return(false);
        }

      if(!FTSPersistenceNonNegativeDouble(completed_volume))
        {
         error_message=
            "Enabled target has invalid completed volume.";

         return(false);
        }

      if(completed_volume>
         planned_volume+FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
        {
         error_message=
            "Target completed volume exceeds planned volume.";

         return(false);
        }

      if(state==FTS_PERSISTED_TARGET_STATE_PENDING)
        {
         if(completed_volume>
            FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
           {
            error_message=
               "Pending target contains completed volume.";

            return(false);
           }
        }

      if(state==FTS_PERSISTED_TARGET_STATE_REACHED &&
         reached_time<=0)
        {
         error_message=
            "Reached target has no reached timestamp.";

         return(false);
        }

      if(state==
         FTS_PERSISTED_TARGET_STATE_PARTIALLY_COMPLETED)
        {
         if(completed_volume<=
               FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON ||
            completed_volume>=
               planned_volume-
               FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
           {
            error_message=
               "Partially completed target has inconsistent volume.";

            return(false);
           }

         if(first_deal_ticket==0 ||
            last_deal_ticket==0 ||
            first_completion_time<=0)
           {
            error_message=
               "Partially completed target lacks broker evidence.";

            return(false);
           }
        }

      if(state==FTS_PERSISTED_TARGET_STATE_COMPLETED)
        {
         if(!FTSPersistenceNearlyEqual(
               completed_volume,
               planned_volume,
               FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON))
           {
            error_message=
               "Completed target volume does not match planned volume.";

            return(false);
           }

         if(first_deal_ticket==0 ||
            last_deal_ticket==0 ||
            first_completion_time<=0 ||
            completion_time<=0)
           {
            error_message=
               "Completed target lacks broker completion evidence.";

            return(false);
           }
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Durable downstream trade-plan record.                            |
//+------------------------------------------------------------------+
struct SFTSPersistedTradePlanRecord
  {
   int schema_version;

   ulong persistence_record_id;
   ulong approved_plan_id;
   ulong analysis_cycle_id;
   ulong confirmation_id;
   ulong candidate_id;
   ulong risk_decision_id;

   ulong execution_intent_id;
   ulong execution_record_id;
   ulong lifecycle_id;

   ulong order_ticket;
   ulong entry_deal_ticket;
   ulong position_ticket;
   ulong closing_deal_ticket;

   string symbol;
   ENUM_TIMEFRAMES timeframe;

   ENUM_FTS_APPROVED_TRADE_DIRECTION direction;
   ENUM_FTS_APPROVED_ORDER_STYLE order_style;
   ENUM_FTS_PERSISTED_PLAN_STATE state;

   double approved_entry_price;
   double actual_entry_price;

   double initial_stop_loss;
   double current_stop_loss;

   double original_volume;
   double current_volume;
   double total_closed_volume;

   double approved_monetary_risk;
   double approved_risk_percent;

   SFTSPersistedTargetState targets[
      FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT];

   double total_target_allocation_percent;
   double residual_runner_percent;

   bool break_even_applied;
   bool trailing_active;
   bool partially_closed;
   bool fully_closed;
   bool reconciliation_required;

   datetime candidate_created_time;
   datetime candidate_expiration_time;
   datetime risk_evaluation_time;
   datetime execution_time;
   datetime position_open_time;
   datetime last_management_time;
   datetime close_time;
   datetime record_created_time;
   datetime record_updated_time;

   string configuration_fingerprint;
   string approved_plan_fingerprint;
   string persistence_fingerprint;

   string last_action;
   string last_error;

   bool valid;

   void Reset()
     {
      schema_version=
         FTS_TRADE_PLAN_PERSISTENCE_SCHEMA_VERSION;

      persistence_record_id=0;
      approved_plan_id=0;
      analysis_cycle_id=0;
      confirmation_id=0;
      candidate_id=0;
      risk_decision_id=0;

      execution_intent_id=0;
      execution_record_id=0;
      lifecycle_id=0;

      order_ticket=0;
      entry_deal_ticket=0;
      position_ticket=0;
      closing_deal_ticket=0;

      symbol="";
      timeframe=PERIOD_CURRENT;

      direction=FTS_APPROVED_DIRECTION_NONE;
      order_style=FTS_APPROVED_ORDER_STYLE_NONE;
      state=FTS_PERSISTED_PLAN_STATE_NONE;

      approved_entry_price=0.0;
      actual_entry_price=0.0;

      initial_stop_loss=0.0;
      current_stop_loss=0.0;

      original_volume=0.0;
      current_volume=0.0;
      total_closed_volume=0.0;

      approved_monetary_risk=0.0;
      approved_risk_percent=0.0;

      for(int target_index=0;
          target_index<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;
          target_index++)
         targets[target_index].Reset();

      total_target_allocation_percent=0.0;
      residual_runner_percent=0.0;

      break_even_applied=false;
      trailing_active=false;
      partially_closed=false;
      fully_closed=false;
      reconciliation_required=false;

      candidate_created_time=0;
      candidate_expiration_time=0;
      risk_evaluation_time=0;
      execution_time=0;
      position_open_time=0;
      last_management_time=0;
      close_time=0;
      record_created_time=0;
      record_updated_time=0;

      configuration_fingerprint="";
      approved_plan_fingerprint="";
      persistence_fingerprint="";

      last_action="";
      last_error="";

      valid=false;
     }

   int EnabledTargetCount() const
     {
      int count=0;

      for(int target_index=0;
          target_index<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;
          target_index++)
        {
         if(targets[target_index].enabled)
            count++;
        }

      return(count);
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid)
        {
         error_message=
            "Persisted trade-plan record is not marked valid.";

         return(false);
        }

      if(schema_version!=
         FTS_TRADE_PLAN_PERSISTENCE_SCHEMA_VERSION)
        {
         error_message=
            "Persisted trade-plan schema is unsupported.";

         return(false);
        }

      if(persistence_record_id==0 ||
         approved_plan_id==0 ||
         analysis_cycle_id==0 ||
         confirmation_id==0 ||
         candidate_id==0 ||
         risk_decision_id==0)
        {
         error_message=
            "Persisted trade-plan record has missing identities.";

         return(false);
        }

      if(StringLen(symbol)<=0 ||
         timeframe==PERIOD_CURRENT)
        {
         error_message=
            "Persisted trade-plan record has invalid symbol or timeframe.";

         return(false);
        }

      if(direction==FTS_APPROVED_DIRECTION_NONE ||
         order_style==FTS_APPROVED_ORDER_STYLE_NONE)
        {
         error_message=
            "Persisted trade-plan record has invalid direction or order style.";

         return(false);
        }

      if(state==FTS_PERSISTED_PLAN_STATE_NONE)
        {
         error_message=
            "Persisted trade-plan record has no lifecycle state.";

         return(false);
        }

      if(!MathIsValidNumber(approved_entry_price) ||
         approved_entry_price<=0.0 ||
         !MathIsValidNumber(initial_stop_loss) ||
         initial_stop_loss<=0.0)
        {
         error_message=
            "Persisted trade-plan record has invalid approved geometry.";

         return(false);
        }

      if(direction==FTS_APPROVED_DIRECTION_BUY &&
         initial_stop_loss>=approved_entry_price)
        {
         error_message=
            "BUY persisted plan requires Stop-Loss below Entry.";

         return(false);
        }

      if(direction==FTS_APPROVED_DIRECTION_SELL &&
         initial_stop_loss<=approved_entry_price)
        {
         error_message=
            "SELL persisted plan requires Stop-Loss above Entry.";

         return(false);
        }

      if(!MathIsValidNumber(original_volume) ||
         original_volume<=0.0 ||
         !FTSPersistenceNonNegativeDouble(current_volume) ||
         !FTSPersistenceNonNegativeDouble(total_closed_volume))
        {
         error_message=
            "Persisted trade-plan record has invalid volume state.";

         return(false);
        }

      if(current_volume>
         original_volume+FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
        {
         error_message=
            "Current volume exceeds original volume.";

         return(false);
        }

      if(total_closed_volume>
         original_volume+FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
        {
         error_message=
            "Closed volume exceeds original volume.";

         return(false);
        }

      if(!FTSPersistenceNearlyEqual(
            current_volume+total_closed_volume,
            original_volume,
            FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON))
        {
         error_message=
            "Current and closed volumes do not reconcile to original volume.";

         return(false);
        }

      if(!MathIsValidNumber(approved_monetary_risk) ||
         approved_monetary_risk<=0.0 ||
         !MathIsValidNumber(approved_risk_percent) ||
         approved_risk_percent<=0.0)
        {
         error_message=
            "Persisted trade-plan record has invalid Risk values.";

         return(false);
        }

      double calculated_allocation=0.0;
      double calculated_completed_volume=0.0;
      double previous_target_price=0.0;

      for(int target_index=0;
          target_index<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;
          target_index++)
        {
         string target_error="";

         if(!targets[target_index].Validate(target_error))
           {
            error_message=
               StringFormat(
                  "Persisted TP%d is invalid: %s",
                  target_index+1,
                  target_error);

            return(false);
           }

         if(!targets[target_index].enabled)
            continue;

         calculated_allocation+=
            targets[target_index].allocation_percent;

         calculated_completed_volume+=
            targets[target_index].completed_volume;

         if(previous_target_price>0.0)
           {
            if(direction==FTS_APPROVED_DIRECTION_BUY &&
               targets[target_index].target_price<=previous_target_price)
              {
               error_message=
                  "BUY persisted targets must be increasing.";

               return(false);
              }

            if(direction==FTS_APPROVED_DIRECTION_SELL &&
               targets[target_index].target_price>=previous_target_price)
              {
               error_message=
                  "SELL persisted targets must be decreasing.";

               return(false);
              }
           }

         previous_target_price=
            targets[target_index].target_price;
        }

      if(!FTSPersistenceNearlyEqual(
            calculated_allocation,
            total_target_allocation_percent,
            FTS_TRADE_PLAN_PERSISTENCE_PERCENT_EPSILON))
        {
         error_message=
            "Persisted target allocation total is inconsistent.";

         return(false);
        }

      if(calculated_allocation>
         100.0+FTS_TRADE_PLAN_PERSISTENCE_PERCENT_EPSILON)
        {
         error_message=
            "Persisted target allocations exceed 100 percent.";

         return(false);
        }

      if(!FTSPersistenceNearlyEqual(
            residual_runner_percent,
            100.0-calculated_allocation,
            FTS_TRADE_PLAN_PERSISTENCE_PERCENT_EPSILON))
        {
         error_message=
            "Persisted residual runner percentage is inconsistent.";

         return(false);
        }

      if(calculated_completed_volume>
         total_closed_volume+
         FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
        {
         error_message=
            "Completed target volume exceeds total closed volume.";

         return(false);
        }

      if(fully_closed)
        {
         if(state!=FTS_PERSISTED_PLAN_STATE_CLOSED ||
            current_volume>
               FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON ||
            close_time<=0 ||
            closing_deal_ticket==0)
           {
            error_message=
               "Fully closed record has inconsistent closure state.";

            return(false);
           }
        }

      if(partially_closed &&
         total_closed_volume<=
            FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
        {
         error_message=
            "Partial-close flag has no closed volume.";

         return(false);
        }

      if(candidate_created_time<=0 ||
         candidate_expiration_time<=candidate_created_time ||
         risk_evaluation_time<candidate_created_time ||
         record_created_time<risk_evaluation_time ||
         record_updated_time<record_created_time)
        {
         error_message=
            "Persisted trade-plan timestamps are invalid.";

         return(false);
        }

      if(StringLen(configuration_fingerprint)<=0 ||
         StringLen(approved_plan_fingerprint)<=0 ||
         StringLen(persistence_fingerprint)<=0)
        {
         error_message=
            "Persisted trade-plan fingerprints are incomplete.";

         return(false);
        }

      if(StringLen(last_action)>
            FTS_TRADE_PLAN_PERSISTENCE_MAX_TEXT_LENGTH ||
         StringLen(last_error)>
            FTS_TRADE_PLAN_PERSISTENCE_MAX_TEXT_LENGTH)
        {
         error_message=
            "Persisted trade-plan diagnostic text is too long.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Persistence repository configuration.                            |
//+------------------------------------------------------------------+
struct SFTSTradePlanPersistenceConfig
  {
   string directory_name;
   string file_prefix;

   bool use_common_files;
   bool flush_after_write;
   bool allow_overwrite;
   bool delete_closed_records;

   bool valid;

   void Reset()
     {
      directory_name="Failure_To_Success\\TradePlans";
      file_prefix="FTS_TradePlan_";

      use_common_files=true;
      flush_after_write=true;
      allow_overwrite=true;
      delete_closed_records=false;

      valid=false;
     }

   void SetDefaults()
     {
      Reset();
      valid=true;
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid)
        {
         error_message=
            "Trade-plan persistence configuration is invalid.";

         return(false);
        }

      if(StringLen(directory_name)<=0 ||
         StringLen(directory_name)>
            FTS_TRADE_PLAN_PERSISTENCE_MAX_FILENAME_LENGTH)
        {
         error_message=
            "Trade-plan persistence directory is invalid.";

         return(false);
        }

      if(StringLen(file_prefix)<=0 ||
         StringLen(file_prefix)>
            FTS_TRADE_PLAN_PERSISTENCE_MAX_FILENAME_LENGTH)
        {
         error_message=
            "Trade-plan persistence prefix is invalid.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Builds durable records from approved plans.                      |
//+------------------------------------------------------------------+
class CFTSTradePlanPersistenceBuilder
  {
private:
   ulong m_next_record_id;

   ulong NextRecordId()
     {
      if(m_next_record_id==0)
         m_next_record_id=1;

      const ulong result=m_next_record_id;
      m_next_record_id++;

      if(m_next_record_id==0)
         m_next_record_id=1;

      return(result);
     }

   string CalculateFingerprintInternal(
      const SFTSPersistedTradePlanRecord &record)
     {
      ulong record_hash=1469598103934665603;

#define FTS_HASH_FIELD(value) \
      record_hash=FTSPersistenceHashString(record_hash,value);

      FTS_HASH_FIELD(IntegerToString(record.schema_version))
      FTS_HASH_FIELD(FTSPersistenceULongText(record.persistence_record_id))
      FTS_HASH_FIELD(FTSPersistenceULongText(record.approved_plan_id))
      FTS_HASH_FIELD(FTSPersistenceULongText(record.analysis_cycle_id))
      FTS_HASH_FIELD(FTSPersistenceULongText(record.confirmation_id))
      FTS_HASH_FIELD(FTSPersistenceULongText(record.candidate_id))
      FTS_HASH_FIELD(FTSPersistenceULongText(record.risk_decision_id))

      FTS_HASH_FIELD(FTSPersistenceULongText(record.execution_intent_id))
      FTS_HASH_FIELD(FTSPersistenceULongText(record.execution_record_id))
      FTS_HASH_FIELD(FTSPersistenceULongText(record.lifecycle_id))

      FTS_HASH_FIELD(FTSPersistenceULongText(record.order_ticket))
      FTS_HASH_FIELD(FTSPersistenceULongText(record.entry_deal_ticket))
      FTS_HASH_FIELD(FTSPersistenceULongText(record.position_ticket))
      FTS_HASH_FIELD(FTSPersistenceULongText(record.closing_deal_ticket))

      FTS_HASH_FIELD(record.symbol)
      FTS_HASH_FIELD(IntegerToString((int)record.timeframe))
      FTS_HASH_FIELD(IntegerToString((int)record.direction))
      FTS_HASH_FIELD(IntegerToString((int)record.order_style))
      FTS_HASH_FIELD(IntegerToString((int)record.state))

      FTS_HASH_FIELD(FTSPersistenceDoubleText(record.approved_entry_price))
      FTS_HASH_FIELD(FTSPersistenceDoubleText(record.actual_entry_price))
      FTS_HASH_FIELD(FTSPersistenceDoubleText(record.initial_stop_loss))
      FTS_HASH_FIELD(FTSPersistenceDoubleText(record.current_stop_loss))

      FTS_HASH_FIELD(FTSPersistenceDoubleText(record.original_volume))
      FTS_HASH_FIELD(FTSPersistenceDoubleText(record.current_volume))
      FTS_HASH_FIELD(FTSPersistenceDoubleText(record.total_closed_volume))

      FTS_HASH_FIELD(FTSPersistenceDoubleText(record.approved_monetary_risk))
      FTS_HASH_FIELD(FTSPersistenceDoubleText(record.approved_risk_percent))

      for(int target_index=0;
          target_index<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;
          target_index++)
        {
         const SFTSPersistedTargetState target=
            record.targets[target_index];

         FTS_HASH_FIELD(IntegerToString(target.target_number))
         FTS_HASH_FIELD(FTSPersistenceDoubleText(target.target_price))
         FTS_HASH_FIELD(FTSPersistenceDoubleText(target.allocation_percent))
         FTS_HASH_FIELD(FTSPersistenceDoubleText(target.planned_volume))
         FTS_HASH_FIELD(FTSPersistenceDoubleText(target.completed_volume))
         FTS_HASH_FIELD(IntegerToString((int)target.state))
         FTS_HASH_FIELD(FTSPersistenceLongText((long)target.reached_time))
         FTS_HASH_FIELD(FTSPersistenceLongText((long)target.first_completion_time))
         FTS_HASH_FIELD(FTSPersistenceLongText((long)target.completion_time))
         FTS_HASH_FIELD(FTSPersistenceULongText(target.first_deal_ticket))
         FTS_HASH_FIELD(FTSPersistenceULongText(target.last_deal_ticket))
         FTS_HASH_FIELD(target.enabled ? "true" : "false")
         FTS_HASH_FIELD(target.final_target ? "true" : "false")
        }

      FTS_HASH_FIELD(FTSPersistenceDoubleText(
         record.total_target_allocation_percent))

      FTS_HASH_FIELD(FTSPersistenceDoubleText(
         record.residual_runner_percent))

      FTS_HASH_FIELD(record.break_even_applied ? "true" : "false")
      FTS_HASH_FIELD(record.trailing_active ? "true" : "false")
      FTS_HASH_FIELD(record.partially_closed ? "true" : "false")
      FTS_HASH_FIELD(record.fully_closed ? "true" : "false")
      FTS_HASH_FIELD(record.reconciliation_required ? "true" : "false")

      FTS_HASH_FIELD(FTSPersistenceLongText((long)record.candidate_created_time))
      FTS_HASH_FIELD(FTSPersistenceLongText((long)record.candidate_expiration_time))
      FTS_HASH_FIELD(FTSPersistenceLongText((long)record.risk_evaluation_time))
      FTS_HASH_FIELD(FTSPersistenceLongText((long)record.execution_time))
      FTS_HASH_FIELD(FTSPersistenceLongText((long)record.position_open_time))
      FTS_HASH_FIELD(FTSPersistenceLongText((long)record.last_management_time))
      FTS_HASH_FIELD(FTSPersistenceLongText((long)record.close_time))
      FTS_HASH_FIELD(FTSPersistenceLongText((long)record.record_created_time))
      FTS_HASH_FIELD(FTSPersistenceLongText((long)record.record_updated_time))

      FTS_HASH_FIELD(record.configuration_fingerprint)
      FTS_HASH_FIELD(record.approved_plan_fingerprint)
      FTS_HASH_FIELD(record.last_action)
      FTS_HASH_FIELD(record.last_error)

#undef FTS_HASH_FIELD

      return(FTSPersistenceHashToString(record_hash));
     }

public:
   CFTSTradePlanPersistenceBuilder()
     {
      m_next_record_id=1;
     }

   void Reset()
     {
      m_next_record_id=1;
     }

   string CalculateFingerprint(
      const SFTSPersistedTradePlanRecord &record)
     {
      return(CalculateFingerprintInternal(record));
     }

   bool VerifyFingerprint(
      const SFTSPersistedTradePlanRecord &record,
      string                             &error_message)
     {
      error_message="";

      string validation_error="";

      if(!record.Validate(validation_error))
        {
         error_message=
            "Persisted trade-plan validation failed: "+
            validation_error;

         return(false);
        }

      const string calculated=
         CalculateFingerprintInternal(record);

      if(calculated!=record.persistence_fingerprint)
        {
         error_message=
            "Persisted trade-plan fingerprint mismatch.";

         return(false);
        }

      return(true);
     }

   bool BuildFromApprovedPlan(
      const SFTSApprovedTradePlan &approved_plan,
      const datetime               construction_time,
      SFTSPersistedTradePlanRecord &record,
      string                      &error_message)
     {
      record.Reset();
      error_message="";

      CFTSApprovedTradePlanValidator plan_validator;

      if(!plan_validator.VerifyFingerprint(
            approved_plan,
            error_message))
         return(false);

      if(construction_time<=0)
        {
         error_message=
            "Persistence construction time is invalid.";

         return(false);
        }

      record.persistence_record_id=NextRecordId();

      record.approved_plan_id=
         approved_plan.approved_plan_id;

      record.analysis_cycle_id=
         approved_plan.analysis_cycle_id;

      record.confirmation_id=
         approved_plan.confirmation_id;

      record.candidate_id=
         approved_plan.candidate_id;

      record.risk_decision_id=
         approved_plan.risk_decision_id;

      record.symbol=approved_plan.symbol;
      record.timeframe=approved_plan.timeframe;
      record.direction=approved_plan.direction;
      record.order_style=approved_plan.order_style;

      record.state=
         FTS_PERSISTED_PLAN_STATE_CREATED;

      record.approved_entry_price=
         approved_plan.entry_price;

      record.actual_entry_price=
         approved_plan.entry_price;

      record.initial_stop_loss=
         approved_plan.stop_loss_price;

      record.current_stop_loss=
         approved_plan.stop_loss_price;

      record.original_volume=
         approved_plan.approved_volume;

      record.current_volume=
         approved_plan.approved_volume;

      record.total_closed_volume=0.0;

      record.approved_monetary_risk=
         approved_plan.approved_monetary_risk;

      record.approved_risk_percent=
         approved_plan.approved_risk_percent;

      record.total_target_allocation_percent=
         approved_plan.total_target_allocation_percent;

      record.residual_runner_percent=
         100.0-
         approved_plan.total_target_allocation_percent;

      for(int target_index=0;
          target_index<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;
          target_index++)
        {
         record.targets[target_index].Reset();

         record.targets[target_index].target_number=
            target_index+1;

         record.targets[target_index].enabled=
            approved_plan.targets[target_index].enabled;

         record.targets[target_index].final_target=
            approved_plan.targets[target_index].final_target;

         if(record.targets[target_index].enabled)
           {
            record.targets[target_index].target_price=
               approved_plan.targets[target_index].price;

            record.targets[target_index].allocation_percent=
               approved_plan.targets[target_index].
                  allocation_percent;

            record.targets[target_index].planned_volume=
               approved_plan.approved_volume*
               approved_plan.targets[target_index].
                  allocation_percent/100.0;

            record.targets[target_index].completed_volume=0.0;

            record.targets[target_index].state=
               FTS_PERSISTED_TARGET_STATE_PENDING;
           }
         else
           {
            record.targets[target_index].target_price=0.0;
            record.targets[target_index].allocation_percent=0.0;
            record.targets[target_index].planned_volume=0.0;
            record.targets[target_index].completed_volume=0.0;

            record.targets[target_index].state=
               FTS_PERSISTED_TARGET_STATE_DISABLED;
           }

         record.targets[target_index].valid=true;
        }

      record.candidate_created_time=
         approved_plan.candidate_created_time;

      record.candidate_expiration_time=
         approved_plan.candidate_expiration_time;

      record.risk_evaluation_time=
         approved_plan.risk_evaluation_time;

      record.record_created_time=construction_time;
      record.record_updated_time=construction_time;

      record.configuration_fingerprint=
         approved_plan.configuration_fingerprint;

      record.approved_plan_fingerprint=
         approved_plan.plan_fingerprint;

      record.last_action=
         "Approved trade plan persisted.";

      record.last_error="";

      record.valid=true;

      record.persistence_fingerprint=
         CalculateFingerprintInternal(record);

      string validation_error="";

      if(!record.Validate(validation_error))
        {
         record.valid=false;
         error_message=validation_error;

         return(false);
        }

      return(true);
     }

   bool RefreshFingerprint(
      SFTSPersistedTradePlanRecord &record,
      const datetime                update_time,
      const string                  action,
      string                       &error_message)
     {
      error_message="";

      if(update_time<=0)
        {
         error_message=
            "Persistence update time is invalid.";

         return(false);
        }

      record.record_updated_time=update_time;

      record.last_action=
         FTSPersistenceSanitizeText(action);

      record.persistence_fingerprint=
         CalculateFingerprintInternal(record);

      string validation_error="";

      if(!record.Validate(validation_error))
        {
         error_message=validation_error;

         return(false);
        }

      return(true);
     }

   bool MarkExecutionPending(
      SFTSPersistedTradePlanRecord &record,
      const ulong                   execution_intent_id,
      const datetime                update_time,
      string                       &error_message)
     {
      if(execution_intent_id==0)
        {
         error_message=
            "Execution intent ID is invalid.";

         return(false);
        }

      record.execution_intent_id=execution_intent_id;

      record.state=
         FTS_PERSISTED_PLAN_STATE_EXECUTION_PENDING;

      return(
         RefreshFingerprint(
            record,
            update_time,
            "Execution intent committed.",
            error_message));
     }

   bool MarkOrderPlaced(
      SFTSPersistedTradePlanRecord &record,
      const ulong                   execution_record_id,
      const ulong                   order_ticket,
      const datetime                execution_time,
      string                       &error_message)
     {
      if(execution_record_id==0 ||
         order_ticket==0 ||
         execution_time<=0)
        {
         error_message=
            "Order-placement evidence is invalid.";

         return(false);
        }

      record.execution_record_id=execution_record_id;
      record.order_ticket=order_ticket;
      record.execution_time=execution_time;

      record.state=
         FTS_PERSISTED_PLAN_STATE_ORDER_PLACED;

      return(
         RefreshFingerprint(
            record,
            execution_time,
            "Broker order placed.",
            error_message));
     }

   bool MarkPositionOpen(
      SFTSPersistedTradePlanRecord &record,
      const ulong                   entry_deal_ticket,
      const ulong                   position_ticket,
      const double                  actual_entry_price,
      const double                  filled_volume,
      const datetime                open_time,
      string                       &error_message)
     {
      if(entry_deal_ticket==0 ||
         position_ticket==0 ||
         !MathIsValidNumber(actual_entry_price) ||
         actual_entry_price<=0.0 ||
         !MathIsValidNumber(filled_volume) ||
         filled_volume<=0.0 ||
         filled_volume>
            record.original_volume+
            FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON ||
         open_time<=0)
        {
         error_message=
            "Position-open evidence is invalid.";

         return(false);
        }

      record.entry_deal_ticket=entry_deal_ticket;
      record.position_ticket=position_ticket;
      record.actual_entry_price=actual_entry_price;

      record.original_volume=filled_volume;
      record.current_volume=filled_volume;
      record.total_closed_volume=0.0;

      for(int target_index=0;
          target_index<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;
          target_index++)
        {
         if(!record.targets[target_index].enabled)
            continue;

         record.targets[target_index].planned_volume=
            filled_volume*
            record.targets[target_index].
               allocation_percent/100.0;
        }

      record.position_open_time=open_time;

      record.state=
         FTS_PERSISTED_PLAN_STATE_POSITION_OPEN;

      return(
         RefreshFingerprint(
            record,
            open_time,
            "Broker position opened.",
            error_message));
     }

   bool MarkTargetReached(
      SFTSPersistedTradePlanRecord &record,
      const int                     target_number,
      const datetime                reached_time,
      string                       &error_message)
     {
      error_message="";

      if(target_number<1 ||
         target_number>
            FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT ||
         reached_time<=0)
        {
         error_message=
            "Target-reached arguments are invalid.";

         return(false);
        }

      const int target_index=target_number-1;

      if(!record.targets[target_index].enabled)
        {
         error_message=
            "Disabled target cannot be marked reached.";

         return(false);
        }

      if(record.targets[target_index].state==
         FTS_PERSISTED_TARGET_STATE_COMPLETED)
        {
         error_message=
            "Completed target cannot return to reached state.";

         return(false);
        }

      record.targets[target_index].reached_time=
         reached_time;

      if(record.targets[target_index].completed_volume<=
         FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
        {
         record.targets[target_index].state=
            FTS_PERSISTED_TARGET_STATE_REACHED;
        }

      return(
         RefreshFingerprint(
            record,
            reached_time,
            StringFormat(
               "TP%d reached.",
               target_number),
            error_message));
     }

   bool MarkTargetCompleted(
      SFTSPersistedTradePlanRecord &record,
      const int                     target_number,
      const double                  closed_volume,
      const ulong                   deal_ticket,
      const datetime                completion_time,
      string                       &error_message)
     {
      error_message="";

      if(target_number<1 ||
         target_number>
            FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT ||
         !MathIsValidNumber(closed_volume) ||
         closed_volume<=0.0 ||
         deal_ticket==0 ||
         completion_time<=0)
        {
         error_message=
            "Target-completion evidence is invalid.";

         return(false);
        }

      const int target_index=target_number-1;

      if(!record.targets[target_index].enabled)
        {
         error_message=
            "Disabled target cannot be completed.";

         return(false);
        }

      const double remaining_target_volume=
         record.targets[target_index].planned_volume-
         record.targets[target_index].completed_volume;

      if(closed_volume>
         remaining_target_volume+
         FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
        {
         error_message=
            "Target completion exceeds remaining target volume.";

         return(false);
        }

      if(closed_volume>
         record.current_volume+
         FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
        {
         error_message=
            "Target completion exceeds current position volume.";

         return(false);
        }

      if(record.targets[target_index].first_deal_ticket==0)
        {
         record.targets[target_index].first_deal_ticket=
            deal_ticket;

         record.targets[target_index].first_completion_time=
            completion_time;
        }

      record.targets[target_index].last_deal_ticket=
         deal_ticket;

      record.targets[target_index].completed_volume+=
         closed_volume;

      record.total_closed_volume+=closed_volume;
      record.current_volume-=closed_volume;

      if(record.current_volume<
         FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
         record.current_volume=0.0;

      record.partially_closed=
         (record.total_closed_volume>
          FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON &&
          record.current_volume>
          FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON);

      if(FTSPersistenceNearlyEqual(
            record.targets[target_index].completed_volume,
            record.targets[target_index].planned_volume,
            FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON))
        {
         record.targets[target_index].completed_volume=
            record.targets[target_index].planned_volume;

         record.targets[target_index].completion_time=
            completion_time;

         record.targets[target_index].state=
            FTS_PERSISTED_TARGET_STATE_COMPLETED;
        }
      else
        {
         record.targets[target_index].state=
            FTS_PERSISTED_TARGET_STATE_PARTIALLY_COMPLETED;
        }

      if(record.current_volume>
         FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON)
        {
         record.state=
            FTS_PERSISTED_PLAN_STATE_PARTIALLY_CLOSED;
        }

      record.last_management_time=completion_time;

      return(
         RefreshFingerprint(
            record,
            completion_time,
            StringFormat(
               "TP%d broker completion recorded.",
               target_number),
            error_message));
     }

   bool UpdatePositionState(
      SFTSPersistedTradePlanRecord &record,
      const double                  current_volume,
      const double                  current_stop_loss,
      const bool                    break_even_applied,
      const bool                    trailing_active,
      const datetime                management_time,
      string                       &error_message)
     {
      error_message="";

      if(!FTSPersistenceNonNegativeDouble(current_volume) ||
         current_volume>
            record.original_volume+
            FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON ||
         !MathIsValidNumber(current_stop_loss) ||
         current_stop_loss<=0.0 ||
         management_time<=0)
        {
         error_message=
            "Position-management state is invalid.";

         return(false);
        }

      record.current_volume=current_volume;

      record.total_closed_volume=
         record.original_volume-current_volume;

      if(record.total_closed_volume<0.0)
         record.total_closed_volume=0.0;

      record.current_stop_loss=current_stop_loss;
      record.break_even_applied=break_even_applied;
      record.trailing_active=trailing_active;
      record.last_management_time=management_time;

      record.partially_closed=
         (record.total_closed_volume>
          FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON &&
          record.current_volume>
          FTS_TRADE_PLAN_PERSISTENCE_VOLUME_EPSILON);

      if(record.partially_closed)
         record.state=
            FTS_PERSISTED_PLAN_STATE_PARTIALLY_CLOSED;

      return(
         RefreshFingerprint(
            record,
            management_time,
            "Managed-position state updated.",
            error_message));
     }

   bool MarkClosed(
      SFTSPersistedTradePlanRecord &record,
      const ulong                   closing_deal_ticket,
      const datetime                close_time,
      string                       &error_message)
     {
      error_message="";

      if(closing_deal_ticket==0 ||
         close_time<=0)
        {
         error_message=
            "Position-close evidence is invalid.";

         return(false);
        }

      record.closing_deal_ticket=closing_deal_ticket;
      record.close_time=close_time;

      record.total_closed_volume=record.original_volume;
      record.current_volume=0.0;

      record.partially_closed=false;
      record.fully_closed=true;

      record.state=
         FTS_PERSISTED_PLAN_STATE_CLOSED;

      return(
         RefreshFingerprint(
            record,
            close_time,
            "Broker position fully closed.",
            error_message));
     }

   bool MarkReconciliationRequired(
      SFTSPersistedTradePlanRecord &record,
      const datetime                update_time,
      const string                  reason,
      string                       &error_message)
     {
      record.reconciliation_required=true;

      record.state=
         FTS_PERSISTED_PLAN_STATE_RECONCILIATION_REQUIRED;

      record.last_error=
         FTSPersistenceSanitizeText(reason);

      return(
         RefreshFingerprint(
            record,
            update_time,
            "Trade-plan reconciliation required.",
            error_message));
     }
  };

//+------------------------------------------------------------------+
//| Durable one-record-per-file repository.                          |
//+------------------------------------------------------------------+
class CFTSTradePlanPersistenceRepository
  {
private:
   SFTSTradePlanPersistenceConfig m_config;
   CFTSTradePlanPersistenceBuilder m_builder;

   bool m_configured;

   int FileFlags(const bool write_mode)
     {
      int flags=FILE_CSV|FILE_ANSI;

      if(write_mode)
         flags|=FILE_WRITE;
      else
         flags|=FILE_READ;

      if(m_config.use_common_files)
         flags|=FILE_COMMON;

      return(flags);
     }

   string BuildFileName(const ulong approved_plan_id)
     {
      return(
         m_config.directory_name+
         "\\"+
         m_config.file_prefix+
         FTSPersistenceULongText(approved_plan_id)+
         ".csv");
     }

   bool WriteRecord(
      const int handle,
      const SFTSPersistedTradePlanRecord &record)
     {
      FileWrite(
         handle,
         IntegerToString(record.schema_version),
         FTSPersistenceULongText(record.persistence_record_id),
         FTSPersistenceULongText(record.approved_plan_id),
         FTSPersistenceULongText(record.analysis_cycle_id),
         FTSPersistenceULongText(record.confirmation_id),
         FTSPersistenceULongText(record.candidate_id),
         FTSPersistenceULongText(record.risk_decision_id),
         FTSPersistenceULongText(record.execution_intent_id),
         FTSPersistenceULongText(record.execution_record_id),
         FTSPersistenceULongText(record.lifecycle_id),
         FTSPersistenceULongText(record.order_ticket),
         FTSPersistenceULongText(record.entry_deal_ticket),
         FTSPersistenceULongText(record.position_ticket),
         FTSPersistenceULongText(record.closing_deal_ticket),
         record.symbol,
         IntegerToString((int)record.timeframe),
         IntegerToString((int)record.direction),
         IntegerToString((int)record.order_style),
         IntegerToString((int)record.state),
         FTSPersistenceDoubleText(record.approved_entry_price),
         FTSPersistenceDoubleText(record.actual_entry_price),
         FTSPersistenceDoubleText(record.initial_stop_loss),
         FTSPersistenceDoubleText(record.current_stop_loss),
         FTSPersistenceDoubleText(record.original_volume),
         FTSPersistenceDoubleText(record.current_volume),
         FTSPersistenceDoubleText(record.total_closed_volume),
         FTSPersistenceDoubleText(record.approved_monetary_risk),
         FTSPersistenceDoubleText(record.approved_risk_percent));

      for(int target_index=0;
          target_index<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;
          target_index++)
        {
         const SFTSPersistedTargetState target=
            record.targets[target_index];

         FileWrite(
            handle,
            IntegerToString(target.target_number),
            FTSPersistenceDoubleText(target.target_price),
            FTSPersistenceDoubleText(target.allocation_percent),
            FTSPersistenceDoubleText(target.planned_volume),
            FTSPersistenceDoubleText(target.completed_volume),
            IntegerToString((int)target.state),
            FTSPersistenceLongText((long)target.reached_time),
            FTSPersistenceLongText((long)target.first_completion_time),
            FTSPersistenceLongText((long)target.completion_time),
            FTSPersistenceULongText(target.first_deal_ticket),
            FTSPersistenceULongText(target.last_deal_ticket),
            target.enabled ? "1" : "0",
            target.final_target ? "1" : "0",
            target.valid ? "1" : "0");
        }

      FileWrite(
         handle,
         FTSPersistenceDoubleText(record.total_target_allocation_percent),
         FTSPersistenceDoubleText(record.residual_runner_percent),
         record.break_even_applied ? "1" : "0",
         record.trailing_active ? "1" : "0",
         record.partially_closed ? "1" : "0",
         record.fully_closed ? "1" : "0",
         record.reconciliation_required ? "1" : "0",
         FTSPersistenceLongText((long)record.candidate_created_time),
         FTSPersistenceLongText((long)record.candidate_expiration_time),
         FTSPersistenceLongText((long)record.risk_evaluation_time),
         FTSPersistenceLongText((long)record.execution_time),
         FTSPersistenceLongText((long)record.position_open_time),
         FTSPersistenceLongText((long)record.last_management_time),
         FTSPersistenceLongText((long)record.close_time),
         FTSPersistenceLongText((long)record.record_created_time),
         FTSPersistenceLongText((long)record.record_updated_time),
         record.configuration_fingerprint,
         record.approved_plan_fingerprint,
         record.persistence_fingerprint,
         FTSPersistenceSanitizeText(record.last_action),
          FTSPersistenceSanitizeText(record.last_error),
          record.valid ? "1" : "0");

      // F-010: the prior success predicate (!FileIsEnding) evaluated the read
      // cursor after pure writes and is runtime-dependent; a deterministic
      // success check requires no OS error and non-zero bytes persisted.
      ResetLastError();

      const bool write_ok=
         (FileSize(handle)>0 &&
          GetLastError()==0);

      return(write_ok);
      }

   bool ReadRecord(
      const int handle,
      SFTSPersistedTradePlanRecord &record,
      string                       &error_message)
     {
      record.Reset();
      error_message="";

#define FTS_READ_STRING() FileReadString(handle)

      record.schema_version=
         (int)StringToInteger(FTS_READ_STRING());

      record.persistence_record_id=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.approved_plan_id=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.analysis_cycle_id=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.confirmation_id=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.candidate_id=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.risk_decision_id=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.execution_intent_id=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.execution_record_id=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.lifecycle_id=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.order_ticket=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.entry_deal_ticket=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.position_ticket=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.closing_deal_ticket=
         FTSPersistenceStringToULong(FTS_READ_STRING());

      record.symbol=FTS_READ_STRING();

      record.timeframe=
         (ENUM_TIMEFRAMES)
         StringToInteger(FTS_READ_STRING());

      record.direction=
         (ENUM_FTS_APPROVED_TRADE_DIRECTION)
         StringToInteger(FTS_READ_STRING());

      record.order_style=
         (ENUM_FTS_APPROVED_ORDER_STYLE)
         StringToInteger(FTS_READ_STRING());

      record.state=
         (ENUM_FTS_PERSISTED_PLAN_STATE)
         StringToInteger(FTS_READ_STRING());

      record.approved_entry_price=
         StringToDouble(FTS_READ_STRING());

      record.actual_entry_price=
         StringToDouble(FTS_READ_STRING());

      record.initial_stop_loss=
         StringToDouble(FTS_READ_STRING());

      record.current_stop_loss=
         StringToDouble(FTS_READ_STRING());

      record.original_volume=
         StringToDouble(FTS_READ_STRING());

      record.current_volume=
         StringToDouble(FTS_READ_STRING());

      record.total_closed_volume=
         StringToDouble(FTS_READ_STRING());

      record.approved_monetary_risk=
         StringToDouble(FTS_READ_STRING());

      record.approved_risk_percent=
         StringToDouble(FTS_READ_STRING());

      for(int target_index=0;
          target_index<FTS_TRADE_PLAN_PERSISTENCE_TARGET_COUNT;
          target_index++)
        {
         record.targets[target_index].Reset();

         record.targets[target_index].target_number=
            (int)StringToInteger(FTS_READ_STRING());

         record.targets[target_index].target_price=
            StringToDouble(FTS_READ_STRING());

         record.targets[target_index].allocation_percent=
            StringToDouble(FTS_READ_STRING());

         record.targets[target_index].planned_volume=
            StringToDouble(FTS_READ_STRING());

         record.targets[target_index].completed_volume=
            StringToDouble(FTS_READ_STRING());

         record.targets[target_index].state=
            (ENUM_FTS_PERSISTED_TARGET_STATE)
            StringToInteger(FTS_READ_STRING());

         record.targets[target_index].reached_time=
            (datetime)StringToInteger(FTS_READ_STRING());

         record.targets[target_index].first_completion_time=
            (datetime)StringToInteger(FTS_READ_STRING());

         record.targets[target_index].completion_time=
            (datetime)StringToInteger(FTS_READ_STRING());

         record.targets[target_index].first_deal_ticket=
            FTSPersistenceStringToULong(FTS_READ_STRING());

         record.targets[target_index].last_deal_ticket=
            FTSPersistenceStringToULong(FTS_READ_STRING());

         record.targets[target_index].enabled=
            (StringToInteger(FTS_READ_STRING())!=0);

         record.targets[target_index].final_target=
            (StringToInteger(FTS_READ_STRING())!=0);

         record.targets[target_index].valid=
            (StringToInteger(FTS_READ_STRING())!=0);
        }

      record.total_target_allocation_percent=
         StringToDouble(FTS_READ_STRING());

      record.residual_runner_percent=
         StringToDouble(FTS_READ_STRING());

      record.break_even_applied=
         (StringToInteger(FTS_READ_STRING())!=0);

      record.trailing_active=
         (StringToInteger(FTS_READ_STRING())!=0);

      record.partially_closed=
         (StringToInteger(FTS_READ_STRING())!=0);

      record.fully_closed=
         (StringToInteger(FTS_READ_STRING())!=0);

      record.reconciliation_required=
         (StringToInteger(FTS_READ_STRING())!=0);

      record.candidate_created_time=
         (datetime)StringToInteger(FTS_READ_STRING());

      record.candidate_expiration_time=
         (datetime)StringToInteger(FTS_READ_STRING());

      record.risk_evaluation_time=
         (datetime)StringToInteger(FTS_READ_STRING());

      record.execution_time=
         (datetime)StringToInteger(FTS_READ_STRING());

      record.position_open_time=
         (datetime)StringToInteger(FTS_READ_STRING());

      record.last_management_time=
         (datetime)StringToInteger(FTS_READ_STRING());

      record.close_time=
         (datetime)StringToInteger(FTS_READ_STRING());

      record.record_created_time=
         (datetime)StringToInteger(FTS_READ_STRING());

      record.record_updated_time=
         (datetime)StringToInteger(FTS_READ_STRING());

      record.configuration_fingerprint=
         FTS_READ_STRING();

      record.approved_plan_fingerprint=
         FTS_READ_STRING();

      record.persistence_fingerprint=
         FTS_READ_STRING();

      record.last_action=
         FTS_READ_STRING();

      record.last_error=
         FTS_READ_STRING();

      record.valid=
         (StringToInteger(FTS_READ_STRING())!=0);

#undef FTS_READ_STRING

      string validation_error="";

      if(!record.Validate(validation_error))
        {
         error_message=validation_error;

         return(false);
        }

      if(!m_builder.VerifyFingerprint(
            record,
            validation_error))
        {
         error_message=validation_error;

         return(false);
        }

      return(true);
     }

public:
   CFTSTradePlanPersistenceRepository()
     {
      m_config.Reset();
      m_configured=false;
     }

   bool Configure(
      const SFTSTradePlanPersistenceConfig &configuration,
      string                               &error_message)
     {
      error_message="";

      if(!configuration.Validate(error_message))
         return(false);

      m_config=configuration;
      m_configured=true;

      return(true);
     }

   bool Save(
      const SFTSPersistedTradePlanRecord &record,
      string                             &error_message)
     {
      error_message="";

      if(!m_configured)
        {
         error_message=
            "Trade-plan persistence repository is not configured.";

         return(false);
        }

      if(!m_builder.VerifyFingerprint(
            record,
            error_message))
         return(false);

      const string file_name=
         BuildFileName(record.approved_plan_id);

      if(!m_config.allow_overwrite &&
          FileIsExist(
             file_name,
             m_config.use_common_files ?
                FILE_COMMON : 0))
        {
         error_message=
            "Trade-plan persistence file already exists.";

         return(false);
        }

      // F-010: atomic write discipline. LOCAL stores write a temporary file
      // and promote with FileMove(FILE_REWRITE), so a crash mid-write can no
      // longer leave the sole durable plan record truncated. COMMON stores
      // cannot use the rename primitive at all (MT5 move/copy destination is
      // always terminal-local -- see the identical documented fallback in
      // CFTSCapitalStatePersistence::Save); they fall back to a direct final
      // write. Production TradePlanPersistence config keeps
      // use_common_files=false, so production retains full atomicity.
      const int common_flag=
         m_config.use_common_files ?
            FILE_COMMON :
            0;

      if(common_flag!=0)
        {
         ResetLastError();

         const int direct_handle=
            FileOpen(
               file_name,
               FileFlags(true),
               '\t');

         if(direct_handle==INVALID_HANDLE)
           {
            error_message=
               StringFormat(
                  "Unable to open common-folder persistence file for writing. Error %d.",
                  GetLastError());

            return(false);
           }

         const bool written_direct=
            WriteRecord(direct_handle,record);

         if(m_config.flush_after_write)
            FileFlush(direct_handle);

         FileClose(direct_handle);

         if(!written_direct)
           {
            error_message=
               "Unable to write the complete trade-plan record (common-folder direct-write fallback).";

            return(false);
           }

         return(true);
        }

      const string temp_name=
         file_name+".tmp";

      ResetLastError();

      const int handle=
         FileOpen(
            temp_name,
            FileFlags(true),
            '\t');

      if(handle==INVALID_HANDLE)
        {
         error_message=
            StringFormat(
               "Unable to open temporary persistence file for writing. Error %d.",
               GetLastError());

         return(false);
        }

      const bool written=
         WriteRecord(handle,record);

      const ulong persisted_bytes=
         FileSize(handle);

      const int write_last_error=
         GetLastError();

      if(m_config.flush_after_write)
         FileFlush(handle);

      FileClose(handle);

      if(!written)
        {
         FileDelete(temp_name,common_flag);

         error_message=
            StringFormat(
               "Unable to write the complete trade-plan record (persisted_bytes=%I64u last_error=%d); temporary file discarded and the previously persisted record is untouched.",
               persisted_bytes,
               write_last_error);

         return(false);
        }

      ResetLastError();

      // F-010 promotion (LOCAL namespace only): atomic rename over the final
      // name; failure leaves the previous record untouched.
      if(!FileMove(temp_name,0,file_name,FILE_REWRITE))
        {
         const int move_error=
            GetLastError();

         FileDelete(temp_name,0);

         error_message=
            StringFormat(
               "Unable to promote temporary trade-plan persistence file (atomic rename failed, error %d); the previously persisted record is untouched.",
               move_error);

         return(false);
        }

      return(true);
      }

   bool Load(
      const ulong approved_plan_id,
      SFTSPersistedTradePlanRecord &record,
      string                       &error_message)
     {
      record.Reset();
      error_message="";

      if(!m_configured)
        {
         error_message=
            "Trade-plan persistence repository is not configured.";

         return(false);
        }

      if(approved_plan_id==0)
        {
         error_message=
            "Approved plan ID is invalid.";

         return(false);
        }

      const string file_name=
         BuildFileName(approved_plan_id);

      ResetLastError();

      const int handle=
         FileOpen(
            file_name,
            FileFlags(false),
            '\t');

      if(handle==INVALID_HANDLE)
        {
         error_message=
            StringFormat(
               "Unable to open persistence file for reading. Error %d.",
               GetLastError());

         return(false);
        }

      const bool loaded=
         ReadRecord(
            handle,
            record,
            error_message);

      FileClose(handle);

      if(!loaded)
         return(false);

      if(record.approved_plan_id!=approved_plan_id)
        {
         record.Reset();

         error_message=
            "Loaded trade-plan identity does not match requested ID.";

         return(false);
        }

      return(true);
     }

   bool Exists(const ulong approved_plan_id)
     {
      if(!m_configured || approved_plan_id==0)
         return(false);

      return(
         FileIsExist(
            BuildFileName(approved_plan_id),
            m_config.use_common_files ?
               FILE_COMMON : 0));
     }

   bool Delete(
      const ulong approved_plan_id,
      string     &error_message)
     {
      error_message="";

      if(!m_configured)
        {
         error_message=
            "Trade-plan persistence repository is not configured.";

         return(false);
        }

      if(approved_plan_id==0)
        {
         error_message=
            "Approved plan ID is invalid.";

         return(false);
        }

      const string file_name=
         BuildFileName(approved_plan_id);

      if(!FileIsExist(
            file_name,
            m_config.use_common_files ?
               FILE_COMMON : 0))
         return(true);

      ResetLastError();

      if(!FileDelete(
            file_name,
            m_config.use_common_files ?
               FILE_COMMON : 0))
        {
         error_message=
            StringFormat(
               "Unable to delete persistence file. Error %d.",
               GetLastError());

         return(false);
        }

      return(true);
     }
  };

#endif // FTS_TRADE_PLAN_PERSISTENCE_MQH