#ifndef FTS_DOMAIN_MQH
#define FTS_DOMAIN_MQH

//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_Domain.mqh                                          |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Trading direction.                                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_DIRECTION
  {
   FTS_DIRECTION_NONE = 0,
   FTS_DIRECTION_BUY  = 1,
   FTS_DIRECTION_SELL = -1
  };

//+------------------------------------------------------------------+
//| Higher-timeframe or analytical bias.                             |
//+------------------------------------------------------------------+
enum ENUM_FTS_BIAS
  {
   FTS_BIAS_UNDEFINED = 0,
   FTS_BIAS_BULLISH   = 1,
   FTS_BIAS_BEARISH   = -1,
   FTS_BIAS_NEUTRAL   = 2
  };

//+------------------------------------------------------------------+
//| General market regime.                                           |
//+------------------------------------------------------------------+
enum ENUM_FTS_MARKET_REGIME
  {
   FTS_REGIME_UNKNOWN       = 0,
   FTS_REGIME_TRENDING_UP   = 1,
   FTS_REGIME_TRENDING_DOWN = 2,
   FTS_REGIME_RANGING       = 3,
   FTS_REGIME_EXPANDING     = 4,
   FTS_REGIME_CONTRACTING   = 5,
   FTS_REGIME_TRANSITIONAL  = 6
  };

//+------------------------------------------------------------------+
//| Structural market event.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_STRUCTURE_EVENT
  {
   FTS_STRUCTURE_NONE          = 0,
   FTS_STRUCTURE_BULLISH_BOS   = 1,
   FTS_STRUCTURE_BEARISH_BOS   = 2,
   FTS_STRUCTURE_BULLISH_CHOCH = 3,
   FTS_STRUCTURE_BEARISH_CHOCH = 4,
   FTS_STRUCTURE_HIGHER_HIGH   = 5,
   FTS_STRUCTURE_HIGHER_LOW    = 6,
   FTS_STRUCTURE_LOWER_HIGH    = 7,
   FTS_STRUCTURE_LOWER_LOW     = 8
  };

//+------------------------------------------------------------------+
//| Liquidity classification.                                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_LIQUIDITY_TYPE
  {
   FTS_LIQUIDITY_NONE            = 0,
   FTS_LIQUIDITY_BUY_SIDE        = 1,
   FTS_LIQUIDITY_SELL_SIDE       = 2,
   FTS_LIQUIDITY_EQUAL_HIGHS     = 3,
   FTS_LIQUIDITY_EQUAL_LOWS      = 4,
   FTS_LIQUIDITY_SESSION_HIGH    = 5,
   FTS_LIQUIDITY_SESSION_LOW     = 6,
   FTS_LIQUIDITY_PREVIOUS_HIGH   = 7,
   FTS_LIQUIDITY_PREVIOUS_LOW    = 8,
   FTS_LIQUIDITY_INTERNAL_HIGH   = 9,
   FTS_LIQUIDITY_INTERNAL_LOW    = 10,
   FTS_LIQUIDITY_EXTERNAL_HIGH   = 11,
   FTS_LIQUIDITY_EXTERNAL_LOW    = 12
  };

//+------------------------------------------------------------------+
//| Institutional price-zone classification.                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_ZONE_TYPE
  {
   FTS_ZONE_NONE                 = 0,
   FTS_ZONE_BULLISH_ORDER_BLOCK = 1,
   FTS_ZONE_BEARISH_ORDER_BLOCK = 2,
   FTS_ZONE_BULLISH_FVG         = 3,
   FTS_ZONE_BEARISH_FVG         = 4,
   FTS_ZONE_BULLISH_BREAKER     = 5,
   FTS_ZONE_BEARISH_BREAKER     = 6,
   FTS_ZONE_BULLISH_MITIGATION  = 7,
   FTS_ZONE_BEARISH_MITIGATION  = 8,
   FTS_ZONE_PREMIUM             = 9,
   FTS_ZONE_DISCOUNT            = 10,
   FTS_ZONE_EQUILIBRIUM         = 11,
   FTS_ZONE_OTE_BUY             = 12,
   FTS_ZONE_OTE_SELL            = 13
  };

//+------------------------------------------------------------------+
//| Signal lifecycle state.                                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_SIGNAL_STATE
  {
   FTS_SIGNAL_EMPTY      = 0,
   FTS_SIGNAL_CANDIDATE  = 1,
   FTS_SIGNAL_CONFIRMED  = 2,
   FTS_SIGNAL_REJECTED   = 3,
   FTS_SIGNAL_EXPIRED    = 4,
   FTS_SIGNAL_EXECUTED   = 5,
   FTS_SIGNAL_CANCELLED  = 6
  };

//+------------------------------------------------------------------+
//| Trade-plan execution style.                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_ENTRY_TYPE
  {
   FTS_ENTRY_NONE        = 0,
   FTS_ENTRY_MARKET      = 1,
   FTS_ENTRY_LIMIT       = 2,
   FTS_ENTRY_STOP        = 3,
   FTS_ENTRY_CONFIRMATION= 4
  };

//+------------------------------------------------------------------+
//| Risk-engine decision.                                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_RISK_DECISION
  {
   FTS_RISK_NOT_EVALUATED = 0,
   FTS_RISK_APPROVED      = 1,
   FTS_RISK_REJECTED      = 2
  };

//+------------------------------------------------------------------+
//| Risk veto reason.                                                 |
//+------------------------------------------------------------------+
enum ENUM_FTS_RISK_VETO_REASON
  {
   FTS_RISK_VETO_NONE                    = 0,
   FTS_RISK_VETO_INVALID_PLAN            = 1,
   FTS_RISK_VETO_SPREAD_TOO_HIGH         = 2,
   FTS_RISK_VETO_STOP_TOO_CLOSE          = 3,
   FTS_RISK_VETO_STOP_TOO_FAR            = 4,
   FTS_RISK_VETO_RISK_TOO_HIGH           = 5,
   FTS_RISK_VETO_DAILY_LOSS_LIMIT        = 6,
   FTS_RISK_VETO_DRAWDOWN_LIMIT          = 7,
   FTS_RISK_VETO_MAX_POSITIONS           = 8,
   FTS_RISK_VETO_CORRELATION_LIMIT       = 9,
   FTS_RISK_VETO_NEWS_RESTRICTION        = 10,
   FTS_RISK_VETO_SESSION_RESTRICTION     = 11,
   FTS_RISK_VETO_MARKET_CLOSED           = 12,
   FTS_RISK_VETO_MARGIN_INSUFFICIENT     = 13,
   FTS_RISK_VETO_SYMBOL_RESTRICTION      = 14,
   FTS_RISK_VETO_DUPLICATE_EXPOSURE      = 15,
   FTS_RISK_VETO_CONFIDENCE_TOO_LOW      = 16,
   FTS_RISK_VETO_REWARD_RISK_TOO_LOW     = 17,
   FTS_RISK_VETO_EXECUTION_NOT_PERMITTED = 18,
   FTS_RISK_VETO_INTERNAL_ERROR          = 19
  };

//+------------------------------------------------------------------+
//| Clamp a score to the institutional normalized range [0,100].     |
//+------------------------------------------------------------------+
double FTSClampScore(const double value)
  {
   if(!MathIsValidNumber(value))
      return(0.0);

   if(value < 0.0)
      return(0.0);

   if(value > 100.0)
      return(100.0);

   return(value);
  }

//+------------------------------------------------------------------+
//| Normalize a price to the requested number of digits.             |
//+------------------------------------------------------------------+
double FTSNormalizePrice(const double price,const int digits)
  {
   if(!MathIsValidNumber(price))
      return(0.0);

   if(price <= 0.0)
      return(0.0);

   if(digits < 0 || digits > 10)
      return(0.0);

   return(NormalizeDouble(price,digits));
  }

//+------------------------------------------------------------------+
//| Determine whether a direction is executable.                     |
//+------------------------------------------------------------------+
bool FTSIsExecutableDirection(const ENUM_FTS_DIRECTION direction)
  {
   return(direction == FTS_DIRECTION_BUY ||
          direction == FTS_DIRECTION_SELL);
  }

//+------------------------------------------------------------------+
//| Direction to readable string.                                    |
//+------------------------------------------------------------------+
string FTSDirectionToString(const ENUM_FTS_DIRECTION direction)
  {
   switch(direction)
     {
      case FTS_DIRECTION_BUY:
         return("BUY");

      case FTS_DIRECTION_SELL:
         return("SELL");

      case FTS_DIRECTION_NONE:
         return("NONE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Bias to readable string.                                         |
//+------------------------------------------------------------------+
string FTSBiasToString(const ENUM_FTS_BIAS bias)
  {
   switch(bias)
     {
      case FTS_BIAS_BULLISH:
         return("BULLISH");

      case FTS_BIAS_BEARISH:
         return("BEARISH");

      case FTS_BIAS_NEUTRAL:
         return("NEUTRAL");

      case FTS_BIAS_UNDEFINED:
         return("UNDEFINED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Signal state to readable string.                                 |
//+------------------------------------------------------------------+
string FTSSignalStateToString(const ENUM_FTS_SIGNAL_STATE state)
  {
   switch(state)
     {
      case FTS_SIGNAL_EMPTY:
         return("EMPTY");

      case FTS_SIGNAL_CANDIDATE:
         return("CANDIDATE");

      case FTS_SIGNAL_CONFIRMED:
         return("CONFIRMED");

      case FTS_SIGNAL_REJECTED:
         return("REJECTED");

      case FTS_SIGNAL_EXPIRED:
         return("EXPIRED");

      case FTS_SIGNAL_EXECUTED:
         return("EXECUTED");

      case FTS_SIGNAL_CANCELLED:
         return("CANCELLED");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Risk veto reason to readable string.                             |
//+------------------------------------------------------------------+
string FTSRiskVetoToString(const ENUM_FTS_RISK_VETO_REASON reason)
  {
   switch(reason)
     {
      case FTS_RISK_VETO_NONE:
         return("NONE");

      case FTS_RISK_VETO_INVALID_PLAN:
         return("INVALID_PLAN");

      case FTS_RISK_VETO_SPREAD_TOO_HIGH:
         return("SPREAD_TOO_HIGH");

      case FTS_RISK_VETO_STOP_TOO_CLOSE:
         return("STOP_TOO_CLOSE");

      case FTS_RISK_VETO_STOP_TOO_FAR:
         return("STOP_TOO_FAR");

      case FTS_RISK_VETO_RISK_TOO_HIGH:
         return("RISK_TOO_HIGH");

      case FTS_RISK_VETO_DAILY_LOSS_LIMIT:
         return("DAILY_LOSS_LIMIT");

      case FTS_RISK_VETO_DRAWDOWN_LIMIT:
         return("DRAWDOWN_LIMIT");

      case FTS_RISK_VETO_MAX_POSITIONS:
         return("MAX_POSITIONS");

      case FTS_RISK_VETO_CORRELATION_LIMIT:
         return("CORRELATION_LIMIT");

      case FTS_RISK_VETO_NEWS_RESTRICTION:
         return("NEWS_RESTRICTION");

      case FTS_RISK_VETO_SESSION_RESTRICTION:
         return("SESSION_RESTRICTION");

      case FTS_RISK_VETO_MARKET_CLOSED:
         return("MARKET_CLOSED");

      case FTS_RISK_VETO_MARGIN_INSUFFICIENT:
         return("MARGIN_INSUFFICIENT");

      case FTS_RISK_VETO_SYMBOL_RESTRICTION:
         return("SYMBOL_RESTRICTION");

      case FTS_RISK_VETO_DUPLICATE_EXPOSURE:
         return("DUPLICATE_EXPOSURE");

      case FTS_RISK_VETO_CONFIDENCE_TOO_LOW:
         return("CONFIDENCE_TOO_LOW");

      case FTS_RISK_VETO_REWARD_RISK_TOO_LOW:
         return("REWARD_RISK_TOO_LOW");

      case FTS_RISK_VETO_EXECUTION_NOT_PERMITTED:
         return("EXECUTION_NOT_PERMITTED");

      case FTS_RISK_VETO_INTERNAL_ERROR:
         return("INTERNAL_ERROR");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Represents a bounded price interval.                             |
//+------------------------------------------------------------------+
struct SFTSPriceRange
  {
   double   lower_price;
   double   upper_price;
   datetime start_time;
   datetime end_time;

   void Reset()
     {
      lower_price = 0.0;
      upper_price = 0.0;
      start_time  = 0;
      end_time    = 0;
     }

   bool IsValid()
     {
      if(!MathIsValidNumber(lower_price) ||
         !MathIsValidNumber(upper_price))
         return(false);

      if(lower_price <= 0.0 || upper_price <= 0.0)
         return(false);

      if(upper_price < lower_price)
         return(false);

      if(start_time < 0 || end_time < 0)
         return(false);

      if(end_time > 0 && start_time > end_time)
         return(false);

      return(true);
     }

   double Height()
     {
      if(!IsValid())
         return(0.0);

      return(upper_price-lower_price);
     }

   double Midpoint()
     {
      if(!IsValid())
         return(0.0);

      return((upper_price+lower_price)/2.0);
     }

   bool Contains(const double price)
     {
      if(!IsValid())
         return(false);

      if(!MathIsValidNumber(price))
         return(false);

      return(price >= lower_price && price <= upper_price);
     }
  };

//+------------------------------------------------------------------+
//| Weighted score component.                                        |
//+------------------------------------------------------------------+
struct SFTSScoreComponent
  {
   string name;
   double score;
   double weight;
   bool   required;
   bool   passed;

   void Reset()
     {
      name     = "";
      score    = 0.0;
      weight   = 0.0;
      required = false;
      passed   = false;
     }

   bool IsValid()
     {
      if(StringLen(name) == 0)
         return(false);

      if(!MathIsValidNumber(score) ||
         !MathIsValidNumber(weight))
         return(false);

      if(score < 0.0 || score > 100.0)
         return(false);

      if(weight < 0.0)
         return(false);

      return(true);
     }

   double WeightedValue()
     {
      if(!IsValid())
         return(0.0);

      return(score*weight);
     }
  };

//+------------------------------------------------------------------+
//| Aggregated confluence score.                                     |
//+------------------------------------------------------------------+
struct SFTSConfluenceScore
  {
   double final_score;
   double total_weight;
   int    component_count;
   int    required_failures;
   bool   valid;

   void Reset()
     {
      final_score      = 0.0;
      total_weight     = 0.0;
      component_count  = 0;
      required_failures= 0;
      valid            = false;
     }

   bool Calculate(SFTSScoreComponent &components[])
     {
      Reset();

      const int count=ArraySize(components);

      if(count <= 0)
         return(false);

      double weighted_sum=0.0;

      for(int i=0;i<count;i++)
        {
         if(!components[i].IsValid())
            return(false);

         component_count++;

         if(components[i].required && !components[i].passed)
            required_failures++;

         if(components[i].weight > 0.0)
           {
            weighted_sum+=components[i].WeightedValue();
            total_weight+=components[i].weight;
           }
        }

      if(total_weight <= 0.0)
         return(false);

      final_score=FTSClampScore(weighted_sum/total_weight);
      valid=true;

      return(true);
     }

   bool AllRequiredConditionsPassed()
     {
      return(valid && required_failures == 0);
     }
  };

//+------------------------------------------------------------------+
//| Human-readable reason attached to a signal.                      |
//+------------------------------------------------------------------+
struct SFTSSignalReason
  {
   string code;
   string description;
   bool   supporting;
   double contribution_score;

   void Reset()
     {
      code               = "";
      description        = "";
      supporting         = false;
      contribution_score = 0.0;
     }

   bool IsValid()
     {
      if(StringLen(code) == 0)
         return(false);

      if(StringLen(description) == 0)
         return(false);

      if(!MathIsValidNumber(contribution_score))
         return(false);

      if(contribution_score < 0.0 ||
         contribution_score > 100.0)
         return(false);

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Entry, stop-loss and take-profit representation.                 |
//+------------------------------------------------------------------+
struct SFTSTradeLevels
  {
   ENUM_FTS_DIRECTION direction;
   double             entry_price;
   double             stop_loss;
   double             take_profit;

   void Reset()
     {
      direction   = FTS_DIRECTION_NONE;
      entry_price = 0.0;
      stop_loss   = 0.0;
      take_profit = 0.0;
     }

   bool PricesAreValid()
     {
      if(!MathIsValidNumber(entry_price) ||
         !MathIsValidNumber(stop_loss) ||
         !MathIsValidNumber(take_profit))
         return(false);

      if(entry_price <= 0.0 ||
         stop_loss <= 0.0 ||
         take_profit <= 0.0)
         return(false);

      return(true);
     }

   bool IsValid()
     {
      if(!PricesAreValid())
         return(false);

      if(direction == FTS_DIRECTION_BUY)
         return(stop_loss < entry_price &&
                entry_price < take_profit);

      if(direction == FTS_DIRECTION_SELL)
         return(take_profit < entry_price &&
                entry_price < stop_loss);

      return(false);
     }

   double RiskDistance()
     {
      if(!IsValid())
         return(0.0);

      return(MathAbs(entry_price-stop_loss));
     }

   double RewardDistance()
     {
      if(!IsValid())
         return(0.0);

      return(MathAbs(take_profit-entry_price));
     }

   double RewardRiskRatio()
     {
      const double risk=RiskDistance();

      if(risk <= 0.0)
         return(0.0);

      return(RewardDistance()/risk);
     }
  };

//+------------------------------------------------------------------+
//| Complete non-executing trade plan.                               |
//+------------------------------------------------------------------+
struct SFTSTradePlan
  {
   ulong                 signal_id;
   string                symbol;
   ENUM_TIMEFRAMES       timeframe;
   datetime              signal_time;
   datetime              expiration_time;
   ENUM_FTS_SIGNAL_STATE state;
   ENUM_FTS_ENTRY_TYPE   entry_type;
   SFTSTradeLevels       levels;
   double                confidence_score;
   double                trade_score;
   string                summary;

   void Reset()
     {
      signal_id        = 0;
      symbol           = "";
      timeframe        = PERIOD_CURRENT;
      signal_time      = 0;
      expiration_time  = 0;
      state            = FTS_SIGNAL_EMPTY;
      entry_type       = FTS_ENTRY_NONE;
      confidence_score = 0.0;
      trade_score      = 0.0;
      summary          = "";
      levels.Reset();
     }

   bool IsValid()
     {
      if(signal_id == 0)
         return(false);

      if(StringLen(symbol) == 0)
         return(false);

      if(signal_time <= 0)
         return(false);

      if(expiration_time > 0 &&
         expiration_time <= signal_time)
         return(false);

      if(state != FTS_SIGNAL_CANDIDATE &&
         state != FTS_SIGNAL_CONFIRMED)
         return(false);

      if(entry_type == FTS_ENTRY_NONE)
         return(false);

      if(!levels.IsValid())
         return(false);

      if(!MathIsValidNumber(confidence_score) ||
         !MathIsValidNumber(trade_score))
         return(false);

      if(confidence_score < 0.0 ||
         confidence_score > 100.0)
         return(false);

      if(trade_score < 0.0 ||
         trade_score > 100.0)
         return(false);

      return(true);
     }

   bool IsExpired(const datetime current_time)
     {
      if(expiration_time <= 0)
         return(false);

      return(current_time >= expiration_time);
     }
  };

//+------------------------------------------------------------------+
//| Risk-engine decision object.                                     |
//+------------------------------------------------------------------+
struct SFTSRiskDecision
  {
   ENUM_FTS_RISK_DECISION    decision;
   ENUM_FTS_RISK_VETO_REASON veto_reason;
   double                    approved_risk_percent;
   double                    approved_volume;
   double                    estimated_money_risk;
   string                    message;

   void Reset()
     {
      decision              = FTS_RISK_NOT_EVALUATED;
      veto_reason           = FTS_RISK_VETO_NONE;
      approved_risk_percent = 0.0;
      approved_volume       = 0.0;
      estimated_money_risk  = 0.0;
      message               = "";
     }

   bool IsConsistent()
     {
      if(!MathIsValidNumber(approved_risk_percent) ||
         !MathIsValidNumber(approved_volume) ||
         !MathIsValidNumber(estimated_money_risk))
         return(false);

      if(approved_risk_percent < 0.0 ||
         approved_volume < 0.0 ||
         estimated_money_risk < 0.0)
         return(false);

      if(decision == FTS_RISK_APPROVED)
        {
         if(veto_reason != FTS_RISK_VETO_NONE)
            return(false);

         if(approved_risk_percent <= 0.0)
            return(false);

         if(approved_volume <= 0.0)
            return(false);

         return(true);
        }

      if(decision == FTS_RISK_REJECTED)
        {
         if(veto_reason == FTS_RISK_VETO_NONE)
            return(false);

         if(approved_volume != 0.0)
            return(false);

         return(true);
        }

      if(decision == FTS_RISK_NOT_EVALUATED)
        {
         if(veto_reason != FTS_RISK_VETO_NONE)
            return(false);

         if(approved_volume != 0.0)
            return(false);

         return(true);
        }

      return(false);
     }

   bool IsApproved()
     {
      return(decision == FTS_RISK_APPROVED &&
             IsConsistent());
     }
  };

#endif