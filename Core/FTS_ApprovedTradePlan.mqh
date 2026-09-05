//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_ApprovedTradePlan.mqh                               |
//| Phase:   26 - System Integration                                 |
//| Part:    3A - Immutable Risk-Approved Trade Plan                 |
//| Purpose: Bind Risk approval to one immutable execution plan.     |
//+------------------------------------------------------------------+
#ifndef FTS_APPROVED_TRADE_PLAN_MQH
#define FTS_APPROVED_TRADE_PLAN_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>

//+------------------------------------------------------------------+
//| Contract constants.                                              |
//+------------------------------------------------------------------+
#define FTS_APPROVED_TRADE_PLAN_VERSION_MAJOR              1
#define FTS_APPROVED_TRADE_PLAN_VERSION_MINOR              0
#define FTS_APPROVED_TRADE_PLAN_VERSION_PATCH              0

#define FTS_APPROVED_TRADE_PLAN_SCHEMA_VERSION          26031
#define FTS_APPROVED_TRADE_PLAN_TARGET_COUNT                3
#define FTS_APPROVED_TRADE_PLAN_MAX_TEXT_LENGTH            256
#define FTS_APPROVED_TRADE_PLAN_MAX_FINGERPRINT_LENGTH      32

#define FTS_APPROVED_TRADE_PLAN_PERCENT_EPSILON       0.000001
#define FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON         0.0000000001
#define FTS_APPROVED_TRADE_PLAN_VOLUME_EPSILON        0.0000000001

//+------------------------------------------------------------------+
//| Approved trade direction.                                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_APPROVED_TRADE_DIRECTION
  {
   FTS_APPROVED_DIRECTION_NONE = 0,
   FTS_APPROVED_DIRECTION_BUY,
   FTS_APPROVED_DIRECTION_SELL
  };

//+------------------------------------------------------------------+
//| Approved submission style.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_APPROVED_ORDER_STYLE
  {
   FTS_APPROVED_ORDER_STYLE_NONE = 0,
   FTS_APPROVED_ORDER_STYLE_MARKET,
   FTS_APPROVED_ORDER_STYLE_LIMIT,
   FTS_APPROVED_ORDER_STYLE_STOP,
   FTS_APPROVED_ORDER_STYLE_STOP_LIMIT
  };

//+------------------------------------------------------------------+
//| Approved plan lifecycle.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_APPROVED_PLAN_STATE
  {
   FTS_APPROVED_PLAN_STATE_NONE = 0,
   FTS_APPROVED_PLAN_STATE_BUILT,
   FTS_APPROVED_PLAN_STATE_APPROVED,
   FTS_APPROVED_PLAN_STATE_EXECUTION_BOUND,
   FTS_APPROVED_PLAN_STATE_CONSUMED,
   FTS_APPROVED_PLAN_STATE_EXPIRED,
   FTS_APPROVED_PLAN_STATE_REJECTED
  };

//+------------------------------------------------------------------+
//| Convert direction to text.                                       |
//+------------------------------------------------------------------+
string FTSApprovedDirectionToString(
   const ENUM_FTS_APPROVED_TRADE_DIRECTION direction)
  {
   switch(direction)
     {
      case FTS_APPROVED_DIRECTION_NONE:
         return("NONE");

      case FTS_APPROVED_DIRECTION_BUY:
         return("BUY");

      case FTS_APPROVED_DIRECTION_SELL:
         return("SELL");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert order style to text.                                     |
//+------------------------------------------------------------------+
string FTSApprovedOrderStyleToString(
   const ENUM_FTS_APPROVED_ORDER_STYLE style)
  {
   switch(style)
     {
      case FTS_APPROVED_ORDER_STYLE_NONE:
         return("NONE");

      case FTS_APPROVED_ORDER_STYLE_MARKET:
         return("MARKET");

      case FTS_APPROVED_ORDER_STYLE_LIMIT:
         return("LIMIT");

      case FTS_APPROVED_ORDER_STYLE_STOP:
         return("STOP");

      case FTS_APPROVED_ORDER_STYLE_STOP_LIMIT:
         return("STOP_LIMIT");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert state to text.                                           |
//+------------------------------------------------------------------+
string FTSApprovedPlanStateToString(
   const ENUM_FTS_APPROVED_PLAN_STATE state)
  {
   switch(state)
     {
      case FTS_APPROVED_PLAN_STATE_NONE:
         return("NONE");

      case FTS_APPROVED_PLAN_STATE_BUILT:
         return("BUILT");

      case FTS_APPROVED_PLAN_STATE_APPROVED:
         return("APPROVED");

      case FTS_APPROVED_PLAN_STATE_EXECUTION_BOUND:
         return("EXECUTION_BOUND");

      case FTS_APPROVED_PLAN_STATE_CONSUMED:
         return("CONSUMED");

      case FTS_APPROVED_PLAN_STATE_EXPIRED:
         return("EXPIRED");

      case FTS_APPROVED_PLAN_STATE_REJECTED:
         return("REJECTED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Trim bounded text.                                               |
//+------------------------------------------------------------------+
string FTSApprovedPlanTrimText(
   const string value,
   const int    maximum_length)
  {
   if(maximum_length<=0)
      return("");

   if(StringLen(value)<=maximum_length)
      return(value);

   return(StringSubstr(value,0,maximum_length));
  }

//+------------------------------------------------------------------+
//| Validate finite positive double.                                 |
//+------------------------------------------------------------------+
bool FTSApprovedPlanPositiveDouble(const double value)
  {
   if(!MathIsValidNumber(value))
      return(false);

   return(value>0.0);
  }

//+------------------------------------------------------------------+
//| Compare doubles with explicit tolerance.                         |
//+------------------------------------------------------------------+
bool FTSApprovedPlanNearlyEqual(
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
//| Deterministic FNV-1a byte update.                                |
//+------------------------------------------------------------------+
ulong FTSApprovedPlanHashByte(
   ulong      current_hash,
   const uint byte_value)
  {
   current_hash^=(ulong)(byte_value & 0xFF);
   current_hash*=1099511628211;

   return(current_hash);
  }

//+------------------------------------------------------------------+
//| Deterministically hash one string.                               |
//+------------------------------------------------------------------+
ulong FTSApprovedPlanHashString(
   ulong        current_hash,
   const string value)
  {
   const int value_length=StringLen(value);

   for(int character_index=0;
       character_index<value_length;
       character_index++)
     {
      const ushort character=
         (ushort)StringGetCharacter(
            value,
            character_index);

      current_hash=
         FTSApprovedPlanHashByte(
            current_hash,
            (uint)(character & 0xFF));

      current_hash=
         FTSApprovedPlanHashByte(
            current_hash,
            (uint)((character>>8) & 0xFF));
     }

   current_hash=
      FTSApprovedPlanHashByte(
         current_hash,
         0);

   return(current_hash);
  }

//+------------------------------------------------------------------+
//| Convert hash to fixed hexadecimal text.                          |
//+------------------------------------------------------------------+
string FTSApprovedPlanHashToString(const ulong hash_value)
  {
   return(StringFormat("%016I64X",hash_value));
  }

//+------------------------------------------------------------------+
//| Canonical floating-point serialization.                          |
//+------------------------------------------------------------------+
string FTSApprovedPlanDoubleText(
   const double value,
   const int    precision=12)
  {
   return(DoubleToString(value,precision));
  }

//+------------------------------------------------------------------+
//| One approved Take-Profit target.                                 |
//+------------------------------------------------------------------+
struct SFTSApprovedTradeTarget
  {
   int target_number;

   double price;
   double allocation_percent;
   double reward_distance;
   double risk_reward_ratio;

   bool enabled;
   bool final_target;
   bool valid;

   string label;

   void Reset()
     {
      target_number=0;

      price=0.0;
      allocation_percent=0.0;
      reward_distance=0.0;
      risk_reward_ratio=0.0;

      enabled=false;
      final_target=false;
      valid=false;

      label="";
     }

   bool Validate(
      const ENUM_FTS_APPROVED_TRADE_DIRECTION direction,
      const double entry_price,
      string &error_message) const
     {
      error_message="";

      if(!valid)
        {
         error_message=
            "Approved trade target is not marked valid.";

         return(false);
        }

      if(target_number<1 ||
         target_number>FTS_APPROVED_TRADE_PLAN_TARGET_COUNT)
        {
         error_message=
            "Approved target number is outside supported bounds.";

         return(false);
        }

      if(!enabled)
        {
         if(MathAbs(price)>FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON ||
            MathAbs(allocation_percent)>
               FTS_APPROVED_TRADE_PLAN_PERCENT_EPSILON ||
            MathAbs(reward_distance)>
               FTS_APPROVED_TRADE_PLAN_PRICE_EPSILON ||
            MathAbs(risk_reward_ratio)>
               FTS_APPROVED_TRADE_PLAN_PERCENT_EPSILON)
           {
            error_message=
               "Disabled target contains nonzero trading values.";

            return(false);
           }

         return(true);
        }

      if(!FTSApprovedPlanPositiveDouble(price))
        {
         error_message=
            "Enabled target has an invalid price.";

         return(false);
        }

      if(!FTSApprovedPlanPositiveDouble(allocation_percent) ||
         allocation_percent>100.0+
            FTS_APPROVED_TRADE_PLAN_PERCENT_EPSILON)
        {
         error_message=
            "Enabled target has an invalid allocation percentage.";

         return(false);
        }

      if(!FTSApprovedPlanPositiveDouble(reward_distance))
        {
         error_message=
            "Enabled target has an invalid reward distance.";

         return(false);
        }

      if(!FTSApprovedPlanPositiveDouble(risk_reward_ratio))
        {
         error_message=
            "Enabled target has an invalid risk-to-reward ratio.";

         return(false);
        }

      if(direction==FTS_APPROVED_DIRECTION_BUY &&
         price<=entry_price)
        {
         error_message=
            "BUY target must be above Entry.";

         return(false);
        }

      if(direction==FTS_APPROVED_DIRECTION_SELL &&
         price>=entry_price)
        {
         error_message=
            "SELL target must be below Entry.";

         return(false);
        }

      if(direction==FTS_APPROVED_DIRECTION_NONE)
        {
         error_message=
            "Enabled target has no valid trade direction.";

         return(false);
        }

      if(StringLen(label)>FTS_APPROVED_TRADE_PLAN_MAX_TEXT_LENGTH)
        {
         error_message=
            "Approved target label exceeds supported length.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Input used only to construct the immutable approved plan.        |
//+------------------------------------------------------------------+
struct SFTSApprovedTradePlanInput
  {
   ulong analysis_cycle_id;
   ulong confirmation_id;
   ulong candidate_id;
   ulong risk_decision_id;

   string symbol;
   ENUM_TIMEFRAMES timeframe;

   ENUM_FTS_APPROVED_TRADE_DIRECTION direction;
   ENUM_FTS_APPROVED_ORDER_STYLE order_style;

   double entry_price;
   double stop_loss_price;

   SFTSApprovedTradeTarget targets[
      FTS_APPROVED_TRADE_PLAN_TARGET_COUNT];

   double approved_volume;
   double approved_monetary_risk;
   double approved_risk_percent;

   double risk_distance;
   double minimum_required_rr;
   double approved_primary_rr;

   datetime candidate_created_time;
   datetime candidate_expiration_time;
   datetime risk_evaluation_time;

   string configuration_fingerprint;

   bool candidate_valid;
   bool candidate_risk_eligible;
   bool risk_decision_valid;
   bool risk_approved;
   bool risk_vetoed;
   bool risk_rejected;
   bool risk_consumed;
   bool valid;

   string approval_message;

   void Reset()
     {
      analysis_cycle_id=0;
      confirmation_id=0;
      candidate_id=0;
      risk_decision_id=0;

      symbol="";
      timeframe=PERIOD_CURRENT;

      direction=FTS_APPROVED_DIRECTION_NONE;
      order_style=FTS_APPROVED_ORDER_STYLE_NONE;

      entry_price=0.0;
      stop_loss_price=0.0;

      for(int target_index=0;
          target_index<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;
          target_index++)
         targets[target_index].Reset();

      approved_volume=0.0;
      approved_monetary_risk=0.0;
      approved_risk_percent=0.0;

      risk_distance=0.0;
      minimum_required_rr=0.0;
      approved_primary_rr=0.0;

      candidate_created_time=0;
      candidate_expiration_time=0;
      risk_evaluation_time=0;

      configuration_fingerprint="";

      candidate_valid=false;
      candidate_risk_eligible=false;
      risk_decision_valid=false;
      risk_approved=false;
      risk_vetoed=false;
      risk_rejected=false;
      risk_consumed=false;
      valid=false;

      approval_message="";
     }
  };

//+------------------------------------------------------------------+
//| Immutable capital-approved plan.                                 |
//+------------------------------------------------------------------+
struct SFTSApprovedTradePlan
  {
   int schema_version;

   ulong approved_plan_id;
   ulong analysis_cycle_id;
   ulong confirmation_id;
   ulong candidate_id;
   ulong risk_decision_id;

   string symbol;
   ENUM_TIMEFRAMES timeframe;

   ENUM_FTS_APPROVED_TRADE_DIRECTION direction;
   ENUM_FTS_APPROVED_ORDER_STYLE order_style;
   ENUM_FTS_APPROVED_PLAN_STATE state;

   double entry_price;
   double stop_loss_price;

   SFTSApprovedTradeTarget targets[
      FTS_APPROVED_TRADE_PLAN_TARGET_COUNT];

   int enabled_target_count;
   double total_target_allocation_percent;

   double approved_volume;
   double approved_monetary_risk;
   double approved_risk_percent;

   double risk_distance;
   double minimum_required_rr;
   double approved_primary_rr;

   datetime candidate_created_time;
   datetime candidate_expiration_time;
   datetime risk_evaluation_time;
   datetime plan_created_time;

   string configuration_fingerprint;
   string plan_fingerprint;

   bool candidate_valid;
   bool candidate_risk_eligible;
   bool risk_decision_valid;
   bool risk_approved;
   bool risk_vetoed;
   bool risk_rejected;
   bool risk_consumed;

   bool execution_bound;
   bool consumed;
   bool expired;
   bool valid;

   string approval_message;
   string error_message;

   void Reset()
     {
      schema_version=
         FTS_APPROVED_TRADE_PLAN_SCHEMA_VERSION;

      approved_plan_id=0;
      analysis_cycle_id=0;
      confirmation_id=0;
      candidate_id=0;
      risk_decision_id=0;

      symbol="";
      timeframe=PERIOD_CURRENT;

      direction=FTS_APPROVED_DIRECTION_NONE;
      order_style=FTS_APPROVED_ORDER_STYLE_NONE;
      state=FTS_APPROVED_PLAN_STATE_NONE;

      entry_price=0.0;
      stop_loss_price=0.0;

      for(int target_index=0;
          target_index<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;
          target_index++)
         targets[target_index].Reset();

      enabled_target_count=0;
      total_target_allocation_percent=0.0;

      approved_volume=0.0;
      approved_monetary_risk=0.0;
      approved_risk_percent=0.0;

      risk_distance=0.0;
      minimum_required_rr=0.0;
      approved_primary_rr=0.0;

      candidate_created_time=0;
      candidate_expiration_time=0;
      risk_evaluation_time=0;
      plan_created_time=0;

      configuration_fingerprint="";
      plan_fingerprint="";

      candidate_valid=false;
      candidate_risk_eligible=false;
      risk_decision_valid=false;
      risk_approved=false;
      risk_vetoed=false;
      risk_rejected=false;
      risk_consumed=false;

      execution_bound=false;
      consumed=false;
      expired=false;
      valid=false;

      approval_message="";
      error_message="";
     }

   bool HasTarget(const int target_number) const
     {
      if(target_number<1 ||
         target_number>FTS_APPROVED_TRADE_PLAN_TARGET_COUNT)
         return(false);

      return(targets[target_number-1].valid &&
             targets[target_number-1].enabled);
     }

   int TargetCount() const
     {
      return(enabled_target_count);
     }

   bool IsExecutable(const datetime evaluation_time) const
     {
      if(!valid ||
         !risk_approved ||
         risk_vetoed ||
         risk_rejected ||
         risk_consumed ||
         consumed ||
         expired ||
         execution_bound ||
         state!=FTS_APPROVED_PLAN_STATE_APPROVED)
         return(false);

      if(evaluation_time<=0 ||
         candidate_expiration_time<=evaluation_time)
         return(false);

      return(true);
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Approved trade plan is not marked valid.";

         return(false);
        }

      if(schema_version!=
         FTS_APPROVED_TRADE_PLAN_SCHEMA_VERSION)
        {
         validation_error=
            "Approved trade-plan schema is unsupported.";

         return(false);
        }

      if(approved_plan_id==0 ||
         analysis_cycle_id==0 ||
         confirmation_id==0 ||
         candidate_id==0 ||
         risk_decision_id==0)
        {
         validation_error=
            "Approved trade plan contains a missing identity.";

         return(false);
        }

      if(StringLen(symbol)<=0)
        {
         validation_error=
            "Approved trade plan has no symbol.";

         return(false);
        }

      if(timeframe==PERIOD_CURRENT)
        {
         validation_error=
            "Approved trade-plan timeframe is unresolved.";

         return(false);
        }

      if(direction==FTS_APPROVED_DIRECTION_NONE)
        {
         validation_error=
            "Approved trade plan has no direction.";

         return(false);
        }

      if(order_style==FTS_APPROVED_ORDER_STYLE_NONE)
        {
         validation_error=
            "Approved trade plan has no order style.";

         return(false);
        }

      if(state!=FTS_APPROVED_PLAN_STATE_APPROVED &&
         state!=FTS_APPROVED_PLAN_STATE_EXECUTION_BOUND &&
         state!=FTS_APPROVED_PLAN_STATE_CONSUMED &&
         state!=FTS_APPROVED_PLAN_STATE_EXPIRED)
        {
         validation_error=
            "Approved trade plan has an invalid lifecycle state.";

         return(false);
        }

      if(!FTSApprovedPlanPositiveDouble(entry_price) ||
         !FTSApprovedPlanPositiveDouble(stop_loss_price))
        {
         validation_error=
            "Approved trade plan contains invalid Entry or Stop-Loss.";

         return(false);
        }

      if(direction==FTS_APPROVED_DIRECTION_BUY &&
         stop_loss_price>=entry_price)
        {
         validation_error=
            "BUY approved plan requires Stop-Loss below Entry.";

         return(false);
        }

      if(direction==FTS_APPROVED_DIRECTION_SELL &&
         stop_loss_price<=entry_price)
        {
         validation_error=
            "SELL approved plan requires Stop-Loss above Entry.";

         return(false);
        }

      if(!FTSApprovedPlanPositiveDouble(approved_volume) ||
         !FTSApprovedPlanPositiveDouble(approved_monetary_risk) ||
         !FTSApprovedPlanPositiveDouble(approved_risk_percent) ||
         !FTSApprovedPlanPositiveDouble(risk_distance) ||
         !FTSApprovedPlanPositiveDouble(minimum_required_rr) ||
         !FTSApprovedPlanPositiveDouble(approved_primary_rr))
        {
         validation_error=
            "Approved trade plan contains invalid Risk values.";

         return(false);
        }

      if(candidate_created_time<=0 ||
         candidate_expiration_time<=candidate_created_time ||
         risk_evaluation_time<candidate_created_time ||
         plan_created_time<risk_evaluation_time)
        {
         validation_error=
            "Approved trade-plan timestamps are invalid.";

         return(false);
        }

      if(StringLen(configuration_fingerprint)<=0)
        {
         validation_error=
            "Approved trade plan has no configuration fingerprint.";

         return(false);
        }

      if(StringLen(plan_fingerprint)<=0 ||
         StringLen(plan_fingerprint)>
            FTS_APPROVED_TRADE_PLAN_MAX_FINGERPRINT_LENGTH)
        {
         validation_error=
            "Approved trade plan has an invalid plan fingerprint.";

         return(false);
        }

      if(!candidate_valid ||
         !candidate_risk_eligible ||
         !risk_decision_valid ||
         !risk_approved ||
         risk_vetoed ||
         risk_rejected)
        {
         validation_error=
            "Approved trade plan does not contain valid Risk authority.";

         return(false);
        }

      if(risk_consumed && !consumed)
        {
         validation_error=
            "Risk Decision consumption and plan consumption are inconsistent.";

         return(false);
        }

      if(execution_bound &&
         state!=FTS_APPROVED_PLAN_STATE_EXECUTION_BOUND &&
         state!=FTS_APPROVED_PLAN_STATE_CONSUMED)
        {
         validation_error=
            "Execution-bound flag is inconsistent with plan state.";

         return(false);
        }

      if(consumed &&
         state!=FTS_APPROVED_PLAN_STATE_CONSUMED)
        {
         validation_error=
            "Consumed plan has an inconsistent lifecycle state.";

         return(false);
        }

      if(expired &&
         state!=FTS_APPROVED_PLAN_STATE_EXPIRED)
        {
         validation_error=
            "Expired plan has an inconsistent lifecycle state.";

         return(false);
        }

      int calculated_target_count=0;
      double calculated_allocation=0.0;
      double previous_target_price=0.0;

      for(int target_index=0;
          target_index<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;
          target_index++)
        {
         string target_error="";

         if(!targets[target_index].Validate(
               direction,
               entry_price,
               target_error))
           {
            validation_error=
               StringFormat(
                  "Approved target %d is invalid: %s",
                  target_index+1,
                  target_error);

            return(false);
           }

         if(!targets[target_index].enabled)
            continue;

         calculated_target_count++;
         calculated_allocation+=
            targets[target_index].allocation_percent;

         if(previous_target_price>0.0)
           {
            if(direction==FTS_APPROVED_DIRECTION_BUY &&
               targets[target_index].price<=previous_target_price)
              {
               validation_error=
                  "BUY targets must be strictly increasing.";

               return(false);
              }

            if(direction==FTS_APPROVED_DIRECTION_SELL &&
               targets[target_index].price>=previous_target_price)
              {
               validation_error=
                  "SELL targets must be strictly decreasing.";

               return(false);
              }
           }

         previous_target_price=
            targets[target_index].price;
        }

      if(calculated_target_count<=0)
        {
         validation_error=
            "Approved trade plan has no enabled target.";

         return(false);
        }

      if(calculated_target_count!=enabled_target_count)
        {
         validation_error=
            "Approved target count is inconsistent.";

         return(false);
        }

      if(!FTSApprovedPlanNearlyEqual(
            calculated_allocation,
            total_target_allocation_percent,
            FTS_APPROVED_TRADE_PLAN_PERCENT_EPSILON))
        {
         validation_error=
            "Approved target allocation total is inconsistent.";

         return(false);
        }

      if(calculated_allocation>
         100.0+FTS_APPROVED_TRADE_PLAN_PERCENT_EPSILON)
        {
         validation_error=
            "Approved target allocations exceed 100 percent.";

         return(false);
        }

      if(StringLen(approval_message)>
         FTS_APPROVED_TRADE_PLAN_MAX_TEXT_LENGTH ||
         StringLen(error_message)>
         FTS_APPROVED_TRADE_PLAN_MAX_TEXT_LENGTH)
        {
         validation_error=
            "Approved trade-plan text exceeds supported bounds.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Comparison input used immediately before Execution.              |
//+------------------------------------------------------------------+
struct SFTSApprovedTradePlanComparison
  {
   ulong analysis_cycle_id;
   ulong confirmation_id;
   ulong candidate_id;
   ulong risk_decision_id;

   string symbol;
   ENUM_TIMEFRAMES timeframe;

   ENUM_FTS_APPROVED_TRADE_DIRECTION direction;
   ENUM_FTS_APPROVED_ORDER_STYLE order_style;

   double entry_price;
   double stop_loss_price;

   double target_prices[
      FTS_APPROVED_TRADE_PLAN_TARGET_COUNT];

   double target_allocations[
      FTS_APPROVED_TRADE_PLAN_TARGET_COUNT];

   double volume;

   datetime expiration_time;

   string configuration_fingerprint;

   void Reset()
     {
      analysis_cycle_id=0;
      confirmation_id=0;
      candidate_id=0;
      risk_decision_id=0;

      symbol="";
      timeframe=PERIOD_CURRENT;

      direction=FTS_APPROVED_DIRECTION_NONE;
      order_style=FTS_APPROVED_ORDER_STYLE_NONE;

      entry_price=0.0;
      stop_loss_price=0.0;

      for(int target_index=0;
          target_index<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;
          target_index++)
        {
         target_prices[target_index]=0.0;
         target_allocations[target_index]=0.0;
        }

      volume=0.0;
      expiration_time=0;

      configuration_fingerprint="";
     }
  };

//+------------------------------------------------------------------+
//| Builder for immutable approved plans.                            |
//+------------------------------------------------------------------+
class CFTSApprovedTradePlanBuilder
  {
private:
   ulong m_next_plan_id;

   ulong NextPlanId()
     {
      if(m_next_plan_id==0)
         m_next_plan_id=1;

      return(m_next_plan_id++);
     }

   datetime SafeTime()
     {
      datetime current_time=TimeCurrent();

      if(current_time<=0)
         current_time=TimeTradeServer();

      if(current_time<=0)
         current_time=TimeLocal();

      return(current_time);
     }

   string CalculateFingerprintInternal(
      const SFTSApprovedTradePlan &plan)
     {
      ulong plan_hash=1469598103934665603;

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            IntegerToString(plan.schema_version));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            StringFormat("%I64u",plan.approved_plan_id));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            StringFormat("%I64u",plan.analysis_cycle_id));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            StringFormat("%I64u",plan.confirmation_id));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            StringFormat("%I64u",plan.candidate_id));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            StringFormat("%I64u",plan.risk_decision_id));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            plan.symbol);

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            IntegerToString((int)plan.timeframe));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            IntegerToString((int)plan.direction));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            IntegerToString((int)plan.order_style));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            FTSApprovedPlanDoubleText(plan.entry_price));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            FTSApprovedPlanDoubleText(plan.stop_loss_price));

      for(int target_index=0;
          target_index<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;
          target_index++)
        {
         plan_hash=
            FTSApprovedPlanHashString(
               plan_hash,
               IntegerToString(
                  plan.targets[target_index].target_number));

         plan_hash=
            FTSApprovedPlanHashString(
               plan_hash,
               plan.targets[target_index].enabled ?
               "true" : "false");

         plan_hash=
            FTSApprovedPlanHashString(
               plan_hash,
               FTSApprovedPlanDoubleText(
                  plan.targets[target_index].price));

         plan_hash=
            FTSApprovedPlanHashString(
               plan_hash,
               FTSApprovedPlanDoubleText(
                  plan.targets[target_index].
                     allocation_percent));

         plan_hash=
            FTSApprovedPlanHashString(
               plan_hash,
               FTSApprovedPlanDoubleText(
                  plan.targets[target_index].
                     reward_distance));

         plan_hash=
            FTSApprovedPlanHashString(
               plan_hash,
               FTSApprovedPlanDoubleText(
                  plan.targets[target_index].
                     risk_reward_ratio));
        }

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            FTSApprovedPlanDoubleText(plan.approved_volume));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            FTSApprovedPlanDoubleText(
               plan.approved_monetary_risk));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            FTSApprovedPlanDoubleText(
               plan.approved_risk_percent));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            FTSApprovedPlanDoubleText(plan.risk_distance));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            FTSApprovedPlanDoubleText(
               plan.minimum_required_rr));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            FTSApprovedPlanDoubleText(
               plan.approved_primary_rr));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            StringFormat(
               "%I64d",
               (long)plan.candidate_created_time));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            StringFormat(
               "%I64d",
               (long)plan.candidate_expiration_time));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            StringFormat(
               "%I64d",
               (long)plan.risk_evaluation_time));

      plan_hash=
         FTSApprovedPlanHashString(
            plan_hash,
            plan.configuration_fingerprint);

      return(FTSApprovedPlanHashToString(plan_hash));
     }

public:
   CFTSApprovedTradePlanBuilder()
     {
      m_next_plan_id=1;
     }

   void Reset()
     {
      m_next_plan_id=1;
     }

   string CalculateFingerprint(
      const SFTSApprovedTradePlan &plan)
     {
      return(CalculateFingerprintInternal(plan));
     }

   bool Build(
      const SFTSApprovedTradePlanInput &plan_input,
      const datetime                    construction_time,
      SFTSApprovedTradePlan           &plan,
      string                          &error_message)
     {
      plan.Reset();
      error_message="";

      if(!plan_input.valid)
        {
         error_message=
            "Approved trade-plan input is not marked valid.";

         return(false);
        }

      if(plan_input.analysis_cycle_id==0 ||
         plan_input.confirmation_id==0 ||
         plan_input.candidate_id==0 ||
         plan_input.risk_decision_id==0)
        {
         error_message=
            "Approved trade-plan input contains a missing identity.";

         return(false);
        }

      if(StringLen(plan_input.symbol)<=0 ||
         plan_input.timeframe==PERIOD_CURRENT)
        {
         error_message=
            "Approved trade-plan input has invalid symbol or timeframe.";

         return(false);
        }

      if(plan_input.direction==FTS_APPROVED_DIRECTION_NONE ||
         plan_input.order_style==FTS_APPROVED_ORDER_STYLE_NONE)
        {
         error_message=
            "Approved trade-plan input has invalid direction or order style.";

         return(false);
        }

      if(!plan_input.candidate_valid ||
         !plan_input.candidate_risk_eligible ||
         !plan_input.risk_decision_valid ||
         !plan_input.risk_approved ||
         plan_input.risk_vetoed ||
         plan_input.risk_rejected ||
         plan_input.risk_consumed)
        {
         error_message=
            "Approved trade-plan input has no executable Risk authority.";

         return(false);
        }

      if(construction_time<=0)
        {
         error_message=
            "Approved trade-plan construction time is invalid.";

         return(false);
        }

      if(plan_input.candidate_expiration_time<=construction_time)
        {
         error_message=
            "Approved trade-plan input is already expired.";

         return(false);
        }

      plan.approved_plan_id=NextPlanId();

      plan.analysis_cycle_id=plan_input.analysis_cycle_id;
      plan.confirmation_id=plan_input.confirmation_id;
      plan.candidate_id=plan_input.candidate_id;
      plan.risk_decision_id=plan_input.risk_decision_id;

      plan.symbol=plan_input.symbol;
      plan.timeframe=plan_input.timeframe;

      plan.direction=plan_input.direction;
      plan.order_style=plan_input.order_style;
      plan.state=FTS_APPROVED_PLAN_STATE_APPROVED;

      plan.entry_price=plan_input.entry_price;
      plan.stop_loss_price=plan_input.stop_loss_price;

      plan.enabled_target_count=0;
      plan.total_target_allocation_percent=0.0;

      for(int target_index=0;
          target_index<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;
          target_index++)
        {
         plan.targets[target_index]=
            plan_input.targets[target_index];

         if(plan.targets[target_index].enabled)
           {
            plan.enabled_target_count++;

            plan.total_target_allocation_percent+=
               plan.targets[target_index].
                  allocation_percent;
           }
        }

      plan.approved_volume=plan_input.approved_volume;

      plan.approved_monetary_risk=
         plan_input.approved_monetary_risk;

      plan.approved_risk_percent=
         plan_input.approved_risk_percent;

      plan.risk_distance=plan_input.risk_distance;

      plan.minimum_required_rr=
         plan_input.minimum_required_rr;

      plan.approved_primary_rr=
         plan_input.approved_primary_rr;

      plan.candidate_created_time=
         plan_input.candidate_created_time;

      plan.candidate_expiration_time=
         plan_input.candidate_expiration_time;

      plan.risk_evaluation_time=
         plan_input.risk_evaluation_time;

      plan.plan_created_time=construction_time;

      plan.configuration_fingerprint=
         plan_input.configuration_fingerprint;

      plan.candidate_valid=plan_input.candidate_valid;

      plan.candidate_risk_eligible=
         plan_input.candidate_risk_eligible;

      plan.risk_decision_valid=
         plan_input.risk_decision_valid;

      plan.risk_approved=plan_input.risk_approved;
      plan.risk_vetoed=plan_input.risk_vetoed;
      plan.risk_rejected=plan_input.risk_rejected;
      plan.risk_consumed=plan_input.risk_consumed;

      plan.execution_bound=false;
      plan.consumed=false;
      plan.expired=false;

      plan.approval_message=
         FTSApprovedPlanTrimText(
            plan_input.approval_message,
            FTS_APPROVED_TRADE_PLAN_MAX_TEXT_LENGTH);

      plan.error_message="";
      plan.valid=true;

      plan.plan_fingerprint=
         CalculateFingerprintInternal(plan);

      string validation_error="";

      if(!plan.Validate(validation_error))
        {
         plan.valid=false;
         plan.error_message=validation_error;
         error_message=validation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Validator and execution comparison service.                     |
//+------------------------------------------------------------------+
class CFTSApprovedTradePlanValidator
  {
public:
   bool VerifyFingerprint(
      const SFTSApprovedTradePlan &plan,
      string                     &error_message)
     {
      error_message="";

      string validation_error="";

      if(!plan.Validate(validation_error))
        {
         error_message=
            "Approved trade plan validation failed: "+
            validation_error;

         return(false);
        }

      CFTSApprovedTradePlanBuilder builder;

      const string calculated_fingerprint=
         builder.CalculateFingerprint(plan);

      if(calculated_fingerprint!=plan.plan_fingerprint)
        {
         error_message=
            "Approved trade-plan fingerprint mismatch.";

         return(false);
        }

      return(true);
     }

   bool CompareExecutionPlan(
      const SFTSApprovedTradePlan           &approved_plan,
      const SFTSApprovedTradePlanComparison &current_plan,
      const double                           price_tolerance,
      const double                           volume_tolerance,
      string                                &error_message)
     {
      error_message="";

      if(price_tolerance<0.0 ||
         volume_tolerance<0.0)
        {
         error_message=
            "Execution-plan comparison tolerance is invalid.";

         return(false);
        }

      if(!VerifyFingerprint(
            approved_plan,
            error_message))
         return(false);

      if(current_plan.analysis_cycle_id!=
         approved_plan.analysis_cycle_id)
        {
         error_message=
            "Execution analysis cycle differs from Risk-approved plan.";

         return(false);
        }

      if(current_plan.confirmation_id!=
         approved_plan.confirmation_id)
        {
         error_message=
            "Execution Confirmation ID differs from Risk-approved plan.";

         return(false);
        }

      if(current_plan.candidate_id!=
         approved_plan.candidate_id)
        {
         error_message=
            "Execution Candidate ID differs from Risk-approved plan.";

         return(false);
        }

      if(current_plan.risk_decision_id!=
         approved_plan.risk_decision_id)
        {
         error_message=
            "Execution Risk Decision ID differs from approved plan.";

         return(false);
        }

      if(current_plan.symbol!=approved_plan.symbol)
        {
         error_message=
            "Execution symbol differs from Risk-approved plan.";

         return(false);
        }

      if(current_plan.timeframe!=approved_plan.timeframe)
        {
         error_message=
            "Execution timeframe differs from Risk-approved plan.";

         return(false);
        }

      if(current_plan.direction!=approved_plan.direction)
        {
         error_message=
            "Execution direction differs from Risk-approved plan.";

         return(false);
        }

      if(current_plan.order_style!=approved_plan.order_style)
        {
         error_message=
            "Execution order style differs from Risk-approved plan.";

         return(false);
        }

      if(!FTSApprovedPlanNearlyEqual(
            current_plan.entry_price,
            approved_plan.entry_price,
            price_tolerance))
        {
         error_message=
            "Execution Entry differs from Risk-approved plan.";

         return(false);
        }

      if(!FTSApprovedPlanNearlyEqual(
            current_plan.stop_loss_price,
            approved_plan.stop_loss_price,
            price_tolerance))
        {
         error_message=
            "Execution Stop-Loss differs from Risk-approved plan.";

         return(false);
        }

      for(int target_index=0;
          target_index<FTS_APPROVED_TRADE_PLAN_TARGET_COUNT;
          target_index++)
        {
         if(!FTSApprovedPlanNearlyEqual(
               current_plan.target_prices[target_index],
               approved_plan.targets[target_index].price,
               price_tolerance))
           {
            error_message=
               StringFormat(
                  "Execution TP%d differs from Risk-approved plan.",
                  target_index+1);

            return(false);
           }

         if(!FTSApprovedPlanNearlyEqual(
               current_plan.target_allocations[target_index],
               approved_plan.targets[target_index].
                  allocation_percent,
               FTS_APPROVED_TRADE_PLAN_PERCENT_EPSILON))
           {
            error_message=
               StringFormat(
                  "Execution TP%d allocation differs from approved plan.",
                  target_index+1);

            return(false);
           }
        }

      if(!FTSApprovedPlanNearlyEqual(
            current_plan.volume,
            approved_plan.approved_volume,
            volume_tolerance))
        {
         error_message=
            "Execution volume differs from Risk-approved plan.";

         return(false);
        }

      if(current_plan.expiration_time!=
         approved_plan.candidate_expiration_time)
        {
         error_message=
            "Execution expiry differs from Risk-approved plan.";

         return(false);
        }

      if(current_plan.configuration_fingerprint!=
         approved_plan.configuration_fingerprint)
        {
         error_message=
            "Execution configuration fingerprint differs from approved plan.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Free-function plan validation facade.                            |
//+------------------------------------------------------------------+
bool FTSValidateApprovedTradePlan(
   const SFTSApprovedTradePlan &plan,
   string                      &error_message)
  {
   return(plan.Validate(error_message));
  }

#endif // FTS_APPROVED_TRADE_PLAN_MQH