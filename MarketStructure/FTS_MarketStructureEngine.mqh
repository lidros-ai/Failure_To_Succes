//+------------------------------------------------------------------+
//| FTS_MarketStructureEngine.mqh                                    |
//+------------------------------------------------------------------+
#ifndef FTS_MARKET_STRUCTURE_ENGINE_MQH
#define FTS_MARKET_STRUCTURE_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_Logger.mqh>
#include <Failure_To_Success/Core/FTS_Error.mqh>
#include <Failure_To_Success/Core/FTS_Performance.mqh>
#include <Failure_To_Success/Core/FTS_ModuleManager.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>
#include <Failure_To_Success/Core/FTS_RuntimeContext.mqh>

#include <Failure_To_Success/MarketData/FTS_MarketDataEngine.mqh>
#include <Failure_To_Success/IndicatorEngine/FTS_IndicatorEngine.mqh>
#include <Failure_To_Success/TimeframeEngine/FTS_TimeframeEngine.mqh>

//+------------------------------------------------------------------+
//| Constants                                                        |
//+------------------------------------------------------------------+
#define FTS_MAX_STRUCTURE_POINTS      5000
#define FTS_DEFAULT_INTERNAL_PIVOT_STRENGTH  5
#define FTS_DEFAULT_SWING_STRENGTH          50
#define FTS_MAX_INTERNAL_PIVOT_STRENGTH     50
#define FTS_MAX_SWING_STRENGTH             500
#define FTS_EQUAL_POINT_TOLERANCE             2
#define FTS_MARKET_STRUCTURE_ANALYSIS_HISTORY_BARS        1500

//+------------------------------------------------------------------+
//| Structure point type                                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_STRUCTURE_POINT_TYPE
  {
   FTS_STRUCTURE_NONE = 0,
   FTS_SWING_HIGH,
   FTS_SWING_LOW
  };

//+------------------------------------------------------------------+
//| Pivot ownership / structural scale.                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_PIVOT_OWNERSHIP
  {
   FTS_PIVOT_OWNER_NONE = 0,
   FTS_PIVOT_OWNER_INTERNAL,
   FTS_PIVOT_OWNER_SWING
  };

//+------------------------------------------------------------------+
//| Market structure classification                                  |
//+------------------------------------------------------------------+
enum ENUM_FTS_STRUCTURE_CLASSIFICATION
  {
   FTS_STRUCTURE_UNKNOWN = 0,

   FTS_STRUCTURE_HH,
   FTS_STRUCTURE_HL,

   FTS_STRUCTURE_LH,
   FTS_STRUCTURE_LL,

   FTS_STRUCTURE_EQUAL_HIGH,
   FTS_STRUCTURE_EQUAL_LOW
  };

//+------------------------------------------------------------------+
//| Trend state                                                      |
//+------------------------------------------------------------------+
enum ENUM_FTS_MARKET_TREND
  {
   FTS_TREND_UNKNOWN = 0,

   FTS_TREND_BULLISH,

   FTS_TREND_BEARISH,

   FTS_TREND_RANGE
  };

//+------------------------------------------------------------------+
//| Break type                                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_BREAK_TYPE
  {
   FTS_BREAK_NONE = 0,

   FTS_BREAK_BOS,

   FTS_BREAK_CHOCH
  };

//+------------------------------------------------------------------+
//| Swing Point                                                      |
//+------------------------------------------------------------------+
struct SFTSSwingPoint
  {
   datetime                           time;
   datetime                           confirmation_time;

   ENUM_TIMEFRAMES                    timeframe;

   int                                shift;
   int                                confirmation_shift;

   double                             price;

   ENUM_FTS_STRUCTURE_POINT_TYPE       type;

   ENUM_FTS_PIVOT_OWNERSHIP             ownership;

   ENUM_FTS_STRUCTURE_CLASSIFICATION   classification;

   bool                               confirmed;

   bool                               valid;

   void Reset()
     {
      time=0;
      confirmation_time=0;
      timeframe=PERIOD_CURRENT;
      shift=-1;
      confirmation_shift=-1;
      price=0.0;
      type=FTS_STRUCTURE_NONE;
      ownership=FTS_PIVOT_OWNER_NONE;
      classification=FTS_STRUCTURE_UNKNOWN;
      confirmed=false;
      valid=false;
     }
  };

//+------------------------------------------------------------------+
//| Structure Break                                                  |
//+------------------------------------------------------------------+
struct SFTSStructureBreak
  {
   datetime                   break_time;

   double                     break_price;

   ENUM_FTS_BREAK_TYPE        break_type;

   ENUM_FTS_MARKET_TREND      previous_trend;

   ENUM_FTS_MARKET_TREND      new_trend;

   bool                       confirmed;

   bool                       valid;

   void Reset()
     {
      break_time=0;
      break_price=0.0;
      break_type=FTS_BREAK_NONE;
      previous_trend=FTS_TREND_UNKNOWN;
      new_trend=FTS_TREND_UNKNOWN;
      confirmed=false;
      valid=false;
     }
  };

//+------------------------------------------------------------------+
//| Engine configuration                                             |
//+------------------------------------------------------------------+
struct SFTSMarketStructureConfig
  {
   int                         internal_pivot_strength;

   int                         swing_strength;

   int                         equal_point_tolerance;

   bool                        use_close_confirmation;

   bool                        detect_equal_highs;

   bool                        detect_equal_lows;

   bool                        publish_events;

   bool                        log_structure;

   void SetDefaults()
     {
      internal_pivot_strength=FTS_DEFAULT_INTERNAL_PIVOT_STRENGTH;

      swing_strength=FTS_DEFAULT_SWING_STRENGTH;

      equal_point_tolerance=
         FTS_EQUAL_POINT_TOLERANCE;

      use_close_confirmation=true;

      detect_equal_highs=true;

      detect_equal_lows=true;

      publish_events=true;

      log_structure=false;
     }

   bool Validate(string &error)
     {
      error="";

      if(internal_pivot_strength<1)
        {
         error="Invalid internal pivot strength.";
         return false;
        }

      if(internal_pivot_strength>
         FTS_MAX_INTERNAL_PIVOT_STRENGTH)
        {
         error="Internal pivot strength exceeds maximum.";
         return false;
        }

      if(swing_strength<1)
        {
         error="Invalid swing strength.";
         return false;
        }

      if(swing_strength>
         FTS_MAX_SWING_STRENGTH)
        {
         error="Swing strength exceeds maximum.";
         return false;
        }

      return true;
     }
  };

//+------------------------------------------------------------------+
//| Statistics                                                       |
//+------------------------------------------------------------------+
struct SFTSMarketStructureStatistics
  {
   ulong internal_pivots_found;
   ulong swing_pivots_found;

   ulong internal_HH;
   ulong internal_HL;
   ulong internal_LH;
   ulong internal_LL;
   ulong internal_equal_highs;
   ulong internal_equal_lows;

   ulong swings_found;

   ulong highs_found;

   ulong lows_found;

   ulong HH;

   ulong HL;

   ulong LH;

   ulong LL;

   ulong equal_highs;

   ulong equal_lows;

   ulong BOS;

   ulong CHOCH;

   void Reset()
     {
      internal_pivots_found=0;
      swing_pivots_found=0;

      internal_HH=0;
      internal_HL=0;
      internal_LH=0;
      internal_LL=0;
      internal_equal_highs=0;
      internal_equal_lows=0;

      swings_found=0;

      highs_found=0;

      lows_found=0;

      HH=0;
      HL=0;
      LH=0;
      LL=0;

      equal_highs=0;

      equal_lows=0;

      BOS=0;

      CHOCH=0;
     }
  };

//+------------------------------------------------------------------+
//| Engine snapshot                                                  |
//+------------------------------------------------------------------+
struct SFTSMarketStructureSnapshot
  {
   ENUM_FTS_MARKET_TREND trend;

   int confirmed_swings;

   int confirmed_breaks;

   bool initialized;

   bool running;

   bool valid;

   void Reset()
     {
      trend=FTS_TREND_UNKNOWN;

      confirmed_swings=0;

      confirmed_breaks=0;

      initialized=false;

      running=false;

      valid=false;
     }
  };
  
  //+------------------------------------------------------------------+
//| Result of one complete swing-detection scan.                     |
//+------------------------------------------------------------------+
struct SFTSSwingDetectionResult
  {
   SFTSSwingPoint swings[];

   string          symbol;
   ENUM_TIMEFRAMES timeframe;

   int             input_bar_count;
   int             candidate_count;
   int             confirmed_swing_count;
   int             confirmed_high_count;
   int             confirmed_low_count;
   int             dual_swing_bar_count;

   int             first_scanned_shift;
   int             last_scanned_shift;

   datetime        newest_input_time;
   datetime        oldest_input_time;
   datetime        scan_time;

   bool            input_valid;
   bool            succeeded;
   bool            valid;

   string          error_message;

   //+------------------------------------------------------------------+
   //| Reset complete result.                                          |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(swings);

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      input_bar_count =
         0;

      candidate_count =
         0;

      confirmed_swing_count =
         0;

      confirmed_high_count =
         0;

      confirmed_low_count =
         0;

      dual_swing_bar_count =
         0;

      first_scanned_shift =
         -1;

      last_scanned_shift =
         -1;

      newest_input_time =
         0;

      oldest_input_time =
         0;

      scan_time =
         0;

      input_valid =
         false;

      succeeded =
         false;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one output swing is available.                   |
   //+------------------------------------------------------------------+
   bool HasSwing(
      const int index) const
     {
      return(
         valid &&
         index >= 0 &&
         index < confirmed_swing_count &&
         index < ArraySize(swings));
     }
  };

//+------------------------------------------------------------------+
//| Convert pivot ownership to readable text.                         |
//+------------------------------------------------------------------+
string FTSPivotOwnershipToString(
   const ENUM_FTS_PIVOT_OWNERSHIP ownership)
  {
   switch(ownership)
     {
      case FTS_PIVOT_OWNER_NONE:
         return("NONE");
      case FTS_PIVOT_OWNER_INTERNAL:
         return("INTERNAL");
      case FTS_PIVOT_OWNER_SWING:
         return("SWING");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert structure-point type to readable text.                   |
//+------------------------------------------------------------------+
string FTSStructurePointTypeToString(
   const ENUM_FTS_STRUCTURE_POINT_TYPE type)
  {
   switch(type)
     {
      case FTS_STRUCTURE_NONE:
         return("NONE");

      case FTS_SWING_HIGH:
         return("SWING_HIGH");

      case FTS_SWING_LOW:
         return("SWING_LOW");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert structure classification to readable text.              |
//+------------------------------------------------------------------+
string FTSStructureClassificationToString(
   const ENUM_FTS_STRUCTURE_CLASSIFICATION classification)
  {
   switch(classification)
     {
      case FTS_STRUCTURE_UNKNOWN:
         return("UNKNOWN");

      case FTS_STRUCTURE_HH:
         return("HH");

      case FTS_STRUCTURE_HL:
         return("HL");

      case FTS_STRUCTURE_LH:
         return("LH");

      case FTS_STRUCTURE_LL:
         return("LL");

      case FTS_STRUCTURE_EQUAL_HIGH:
         return("EQUAL_HIGH");

      case FTS_STRUCTURE_EQUAL_LOW:
         return("EQUAL_LOW");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert market trend to readable text.                           |
//+------------------------------------------------------------------+
string FTSMarketTrendToString(
   const ENUM_FTS_MARKET_TREND trend)
  {
   switch(trend)
     {
      case FTS_TREND_UNKNOWN:
         return("UNKNOWN");

      case FTS_TREND_BULLISH:
         return("BULLISH");

      case FTS_TREND_BEARISH:
         return("BEARISH");

      case FTS_TREND_RANGE:
         return("RANGE");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert break type to readable text.                             |
//+------------------------------------------------------------------+
string FTSStructureBreakTypeToString(
   const ENUM_FTS_BREAK_TYPE break_type)
  {
   switch(break_type)
     {
      case FTS_BREAK_NONE:
         return("NONE");

      case FTS_BREAK_BOS:
         return("BOS");

      case FTS_BREAK_CHOCH:
         return("CHOCH");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate one confirmed swing-point contract.                     |
//+------------------------------------------------------------------+
bool FTSValidateSwingPoint(
   const SFTSSwingPoint &point,
   string               &error_message)
  {
   error_message =
      "";

   if(!point.valid)
     {
      error_message =
         "Swing point is not marked valid.";

      return(false);
     }

   if(!point.confirmed)
     {
      error_message =
         "Swing point is not confirmed.";

      return(false);
     }

   if(point.time <= 0)
     {
      error_message =
         "Swing point timestamp is invalid.";

      return(false);
     }

   if(point.confirmation_time <= point.time)
     {
      error_message =
         "Swing point confirmation time must be later than pivot time.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         point.timeframe))
     {
      error_message =
         "Swing point timeframe is invalid.";

      return(false);
     }

   if(point.shift < 1)
     {
      error_message =
         "Confirmed swing point must use a closed-bar shift.";

      return(false);
     }

   if(point.confirmation_shift < 1 ||
      point.confirmation_shift >= point.shift)
     {
      error_message =
         "Swing point confirmation shift is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         point.price))
     {
      error_message =
         "Swing point price is not finite.";

      return(false);
     }

   if(point.price <= 0.0)
     {
      error_message =
         "Swing point price must be positive.";

      return(false);
     }

   if(point.type != FTS_SWING_HIGH &&
      point.type != FTS_SWING_LOW)
     {
      error_message =
         "Swing point type is invalid.";

      return(false);
     }

   if(point.ownership != FTS_PIVOT_OWNER_INTERNAL &&
      point.ownership != FTS_PIVOT_OWNER_SWING)
     {
      error_message =
         "Swing point ownership is invalid.";

      return(false);
     }

   if(point.classification !=
      FTS_STRUCTURE_UNKNOWN)
     {
      const bool high_classification =
         point.classification ==
            FTS_STRUCTURE_HH ||
         point.classification ==
            FTS_STRUCTURE_LH ||
         point.classification ==
            FTS_STRUCTURE_EQUAL_HIGH;

      const bool low_classification =
         point.classification ==
            FTS_STRUCTURE_HL ||
         point.classification ==
            FTS_STRUCTURE_LL ||
         point.classification ==
            FTS_STRUCTURE_EQUAL_LOW;

      if(point.type == FTS_SWING_HIGH &&
         !high_classification)
        {
         error_message =
            "Swing-high point contains a low-side classification.";

         return(false);
        }

      if(point.type == FTS_SWING_LOW &&
         !low_classification)
        {
         error_message =
            "Swing-low point contains a high-side classification.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable text for one swing point.                        |
//+------------------------------------------------------------------+
string FTSSwingPointToString(
   const SFTSSwingPoint &point)
  {
   return(
      StringFormat(
         "time=%s confirmation=%s timeframe=%s shift=%d "
         "confirmation_shift=%d price=%.10f type=%s ownership=%s "
         "classification=%s confirmed=%s valid=%s",
         TimeToString(
            point.time,
            TIME_DATE|TIME_SECONDS),
         TimeToString(
            point.confirmation_time,
            TIME_DATE|TIME_SECONDS),
         EnumToString(
            point.timeframe),
         point.shift,
         point.confirmation_shift,
         point.price,
         FTSStructurePointTypeToString(
            point.type),
         FTSPivotOwnershipToString(
            point.ownership),
         FTSStructureClassificationToString(
            point.classification),
         point.confirmed ?
            "true" :
            "false",
         point.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Validate complete swing-detection result.                        |
//+------------------------------------------------------------------+
bool FTSValidateSwingDetectionResult(
   const SFTSSwingDetectionResult &result,
   string                         &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Swing-detection result did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Swing-detection result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Swing-detection input was not valid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Swing-detection result symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Swing-detection result timeframe is invalid.";

      return(false);
     }

   if(result.input_bar_count <= 0)
     {
      error_message =
         "Swing-detection input bar count is invalid.";

      return(false);
     }

   if(result.candidate_count < 0 ||
      result.confirmed_swing_count < 0 ||
      result.confirmed_high_count < 0 ||
      result.confirmed_low_count < 0 ||
      result.dual_swing_bar_count < 0)
     {
      error_message =
         "Swing-detection result contains a negative counter.";

      return(false);
     }

   if(result.confirmed_swing_count !=
      result.confirmed_high_count+
      result.confirmed_low_count)
     {
      error_message =
         "Swing-detection high/low totals do not equal total swings.";

      return(false);
     }

   if(result.confirmed_swing_count !=
      ArraySize(result.swings))
     {
      error_message =
         StringFormat(
            "Swing result count mismatch: recorded=%d array=%d.",
            result.confirmed_swing_count,
            ArraySize(result.swings));

      return(false);
     }

   if(result.confirmed_swing_count >
      FTS_MAX_STRUCTURE_POINTS)
     {
      error_message =
         "Swing-detection result exceeds structural capacity.";

      return(false);
     }

   datetime previous_time =
      0;

   for(int i = 0;
       i < result.confirmed_swing_count;
       i++)
     {
      string point_error =
         "";

      if(!FTSValidateSwingPoint(
            result.swings[i],
            point_error))
        {
         error_message =
            StringFormat(
               "Invalid swing at result index %d: %s",
               i,
               point_error);

         return(false);
        }

      if(result.swings[i].timeframe !=
         result.timeframe)
        {
         error_message =
            StringFormat(
               "Swing at result index %d uses a mismatched timeframe.",
               i);

         return(false);
        }

      if(i > 0 &&
         result.swings[i].time <
            previous_time)
        {
         error_message =
            "Swing output is not ordered chronologically.";

         return(false);
        }

      previous_time =
         result.swings[i].time;
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Confirmed closed-bar swing detector.                             |
//+------------------------------------------------------------------+
class CFTSSwingDetector
  {
private:
   int                      m_swing_strength;
   ENUM_FTS_PIVOT_OWNERSHIP m_ownership;
   bool                     m_initialized;

   //+------------------------------------------------------------------+
   //| Return a usable current timestamp.                              |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time =
         TimeCurrent();

      if(current_time <= 0)
         current_time =
            TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Validate complete input series.                                |
   //+------------------------------------------------------------------+
   bool ValidateInputBars(
      const SFTSTimeframeBar &bars[],
      const int               bar_count,
      string                 &symbol,
      ENUM_TIMEFRAMES        &timeframe,
      string                 &error_message)
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Swing detector is not initialized.";

         return(false);
        }

      if(bar_count <= 0 ||
         bar_count >
            ArraySize(bars))
        {
         error_message =
            "Swing detector received an invalid input bar count.";

         return(false);
        }

      const int required_bars =
         2*m_swing_strength+1;

      if(bar_count <
         required_bars)
        {
         error_message =
            StringFormat(
               "Swing detector requires at least %d closed bars for "
               "strength %d, but received %d.",
               required_bars,
               m_swing_strength,
               bar_count);

         return(false);
        }

      symbol =
         bars[0].symbol;

      timeframe =
         bars[0].timeframe;

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Swing detector input symbol is empty.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            timeframe))
        {
         error_message =
            "Swing detector input timeframe is invalid.";

         return(false);
        }

      for(int i = 0;
          i < bar_count;
          i++)
        {
         string bar_error =
            "";

         if(!FTSValidateClosedTimeframeBar(
               bars[i],
               bar_error))
           {
            error_message =
               StringFormat(
                  "Swing detector input bar %d is invalid: %s",
                  i,
                  bar_error);

            return(false);
           }

         if(bars[i].symbol !=
            symbol)
           {
            error_message =
               StringFormat(
                  "Swing detector input contains mixed symbols at index %d.",
                  i);

            return(false);
           }

         if(bars[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Swing detector input contains mixed timeframes at index %d.",
                  i);

            return(false);
           }

         if(i >= bar_count-1)
            continue;

         if(bars[i].open_time ==
            bars[i+1].open_time)
           {
            error_message =
               StringFormat(
                  "Swing detector input contains duplicate timestamps "
                  "at indexes %d and %d.",
                  i,
                  i+1);

            return(false);
           }

         if(bars[i].open_time <
            bars[i+1].open_time)
           {
            error_message =
               StringFormat(
                  "Swing detector input is not in descending series "
                  "order at indexes %d and %d.",
                  i,
                  i+1);

            return(false);
           }

         if(bars[i].shift >=
            bars[i+1].shift)
           {
            error_message =
               StringFormat(
                  "Swing detector shifts are not increasing with age "
                  "at indexes %d and %d.",
                  i,
                  i+1);

            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether candidate is a strict confirmed swing high.      |
   //+------------------------------------------------------------------+
   bool IsConfirmedSwingHigh(
      const SFTSTimeframeBar &bars[],
      const int               bar_count,
      const int               candidate_index)
     {
      if(candidate_index <
            m_swing_strength ||
         candidate_index+
            m_swing_strength >=
            bar_count)
         return(false);

      const double candidate_high =
         bars[candidate_index].high;

      if(!MathIsValidNumber(
            candidate_high))
         return(false);

      for(int distance = 1;
          distance <= m_swing_strength;
          distance++)
        {
         const int newer_index =
            candidate_index-distance;

         const int older_index =
            candidate_index+distance;

         if(candidate_high <=
               bars[newer_index].high ||
            candidate_high <=
               bars[older_index].high)
            return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether candidate is a strict confirmed swing low.       |
   //+------------------------------------------------------------------+
   bool IsConfirmedSwingLow(
      const SFTSTimeframeBar &bars[],
      const int               bar_count,
      const int               candidate_index)
     {
      if(candidate_index <
            m_swing_strength ||
         candidate_index+
            m_swing_strength >=
            bar_count)
         return(false);

      const double candidate_low =
         bars[candidate_index].low;

      if(!MathIsValidNumber(
            candidate_low))
         return(false);

      for(int distance = 1;
          distance <= m_swing_strength;
          distance++)
        {
         const int newer_index =
            candidate_index-distance;

         const int older_index =
            candidate_index+distance;

         if(candidate_low >=
               bars[newer_index].low ||
            candidate_low >=
               bars[older_index].low)
            return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build one confirmed swing point.                                |
   //+------------------------------------------------------------------+
   bool BuildSwingPoint(
      const SFTSTimeframeBar           &bar,
      const ENUM_FTS_STRUCTURE_POINT_TYPE type,
      SFTSSwingPoint                   &point,
      string                           &error_message)
     {
      point.Reset();

      error_message =
         "";

      if(type != FTS_SWING_HIGH &&
         type != FTS_SWING_LOW)
        {
         error_message =
            "Cannot build swing point with an invalid type.";

         return(false);
        }

      string bar_error =
         "";

      if(!FTSValidateClosedTimeframeBar(
            bar,
            bar_error))
        {
         error_message =
            StringFormat(
               "Cannot build swing from invalid closed bar: %s",
               bar_error);

         return(false);
        }

      point.time =
         bar.open_time;

      point.timeframe =
         bar.timeframe;

      point.shift =
         bar.shift;

      point.price =
         type == FTS_SWING_HIGH ?
         bar.high :
         bar.low;

      point.type =
         type;

      point.ownership =
         m_ownership;

      point.classification =
         FTS_STRUCTURE_UNKNOWN;

      point.confirmed =
         true;

      point.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append one point to temporary result storage.                   |
   //+------------------------------------------------------------------+
   bool AppendSwing(
      SFTSSwingPoint &temporary_swings[],
      int             &swing_count,
      const SFTSSwingPoint &point,
      string          &error_message)
     {
      error_message =
         "";

      if(swing_count < 0 ||
         swing_count >=
            FTS_MAX_STRUCTURE_POINTS)
        {
         error_message =
            StringFormat(
               "Swing output capacity of %d points has been reached.",
               FTS_MAX_STRUCTURE_POINTS);

         return(false);
        }

      if(swing_count >=
         ArraySize(temporary_swings))
        {
         error_message =
            "Temporary swing storage is exhausted.";

         return(false);
        }

      temporary_swings[swing_count] =
         point;

      swing_count++;

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSSwingDetector()
     {
      m_swing_strength =
         FTS_DEFAULT_SWING_STRENGTH;

      m_ownership =
         FTS_PIVOT_OWNER_SWING;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize from Market Structure configuration.                 |
   //+------------------------------------------------------------------+
   bool Initialize(
      const int                      pivot_strength,
      const ENUM_FTS_PIVOT_OWNERSHIP ownership,
      string                        &error_message)
     {
      error_message="";

      if(m_initialized)
        {
         error_message="Swing detector is already initialized.";
         return(false);
        }

      if(ownership!=FTS_PIVOT_OWNER_INTERNAL &&
         ownership!=FTS_PIVOT_OWNER_SWING)
        {
         error_message="Swing detector ownership is invalid.";
         return(false);
        }

      const int maximum_strength=
         ownership==FTS_PIVOT_OWNER_INTERNAL ?
         FTS_MAX_INTERNAL_PIVOT_STRENGTH :
         FTS_MAX_SWING_STRENGTH;

      if(pivot_strength<1 || pivot_strength>maximum_strength)
        {
         error_message=StringFormat(
            "Pivot strength %d is invalid for ownership %s.",
            pivot_strength,
            FTSPivotOwnershipToString(ownership));
         return(false);
        }

      m_swing_strength=pivot_strength;
      m_ownership=ownership;
      m_initialized=true;
      return(true);
     }

   // Backward-compatible initialization defaults to the swing stream.
   bool Initialize(
      SFTSMarketStructureConfig &configuration,
      string                    &error_message)
     {
      if(!configuration.Validate(error_message))
         return(false);

      return(
         Initialize(
            configuration.swing_strength,
            FTS_PIVOT_OWNER_SWING,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Shut down detector.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_swing_strength =
         FTS_DEFAULT_SWING_STRENGTH;

      m_ownership =
         FTS_PIVOT_OWNER_NONE;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Detect all confirmed swings in a closed-bar input window.       |
   //|                                                                  |
   //| Output order is chronological: oldest point first and newest    |
   //| point last.                                                      |
   //+------------------------------------------------------------------+
   bool Detect(
      const SFTSTimeframeBar       &bars[],
      const int                     bar_count,
      SFTSMarketStructureStatistics &statistics,
      SFTSSwingDetectionResult     &result,
      string                       &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.scan_time =
         SafeCurrentTime();

      string symbol =
         "";

      ENUM_TIMEFRAMES timeframe =
         PERIOD_CURRENT;

      if(!ValidateInputBars(
            bars,
            bar_count,
            symbol,
            timeframe,
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      result.symbol =
         symbol;

      result.timeframe =
         timeframe;

      result.input_bar_count =
         bar_count;

      result.newest_input_time =
         bars[0].open_time;

      result.oldest_input_time =
         bars[bar_count-1].open_time;

      result.input_valid =
         true;

      const int first_candidate_index =
         m_swing_strength;

      const int oldest_candidate_index =
         bar_count-
         m_swing_strength-
         1;

      result.first_scanned_shift =
         bars[oldest_candidate_index].shift;

      result.last_scanned_shift =
         bars[first_candidate_index].shift;

      result.candidate_count =
         oldest_candidate_index-
         first_candidate_index+
         1;

      if(result.candidate_count <= 0)
        {
         error_message =
            "Swing detector resolved no valid candidates.";

         result.error_message =
            error_message;

         return(false);
        }

      const int maximum_output =
         MathMin(
            FTS_MAX_STRUCTURE_POINTS,
            result.candidate_count*2);

      SFTSSwingPoint temporary_swings[];

      const int resized =
         ArrayResize(
            temporary_swings,
            maximum_output);

      if(resized !=
         maximum_output)
        {
         error_message =
            StringFormat(
               "Unable to allocate temporary storage for %d swings.",
               maximum_output);

         result.error_message =
            error_message;

         return(false);
        }

      int swing_count =
         0;

      int high_count =
         0;

      int low_count =
         0;

      int dual_count =
         0;

      // Scan from the oldest candidate toward the newest candidate so
      // output is immediately chronological.
      for(int candidate_index = oldest_candidate_index;
          candidate_index >= first_candidate_index;
          candidate_index--)
        {
         const bool swing_high =
            IsConfirmedSwingHigh(
               bars,
               bar_count,
               candidate_index);

         const bool swing_low =
            IsConfirmedSwingLow(
               bars,
               bar_count,
               candidate_index);

         if(swing_high &&
            swing_low)
            dual_count++;

         if(swing_high)
           {
            SFTSSwingPoint high_point;
            high_point.Reset();

            string point_error =
               "";

            if(!BuildSwingPoint(
                  bars[candidate_index],
                  FTS_SWING_HIGH,
                  high_point,
                  point_error))
              {
               ArrayFree(
                  temporary_swings);

               error_message =
                  StringFormat(
                     "Unable to build swing high at input index %d: %s",
                     candidate_index,
                     point_error);

               result.error_message =
                  error_message;

               return(false);
              }

            high_point.confirmation_time=
               bars[candidate_index-m_swing_strength].open_time;
            high_point.confirmation_shift=
               bars[candidate_index-m_swing_strength].shift;

            if(!FTSValidateSwingPoint(
                  high_point,
                  point_error))
              {
               ArrayFree(temporary_swings);
               error_message=StringFormat(
                  "Confirmed swing high at input index %d is invalid: %s",
                  candidate_index,
                  point_error);
               result.error_message=error_message;
               return(false);
              }

            if(!AppendSwing(
                  temporary_swings,
                  swing_count,
                  high_point,
                  point_error))
              {
               ArrayFree(
                  temporary_swings);

               error_message =
                  point_error;

               result.error_message =
                  error_message;

               return(false);
              }

            high_count++;
           }

         if(swing_low)
           {
            SFTSSwingPoint low_point;
            low_point.Reset();

            string point_error =
               "";

            if(!BuildSwingPoint(
                  bars[candidate_index],
                  FTS_SWING_LOW,
                  low_point,
                  point_error))
              {
               ArrayFree(
                  temporary_swings);

               error_message =
                  StringFormat(
                     "Unable to build swing low at input index %d: %s",
                     candidate_index,
                     point_error);

               result.error_message =
                  error_message;

               return(false);
              }

            low_point.confirmation_time=
               bars[candidate_index-m_swing_strength].open_time;
            low_point.confirmation_shift=
               bars[candidate_index-m_swing_strength].shift;

            if(!FTSValidateSwingPoint(
                  low_point,
                  point_error))
              {
               ArrayFree(temporary_swings);
               error_message=StringFormat(
                  "Confirmed swing low at input index %d is invalid: %s",
                  candidate_index,
                  point_error);
               result.error_message=error_message;
               return(false);
              }

            if(!AppendSwing(
                  temporary_swings,
                  swing_count,
                  low_point,
                  point_error))
              {
               ArrayFree(
                  temporary_swings);

               error_message =
                  point_error;

               result.error_message =
                  error_message;

               return(false);
              }

            low_count++;
           }
        }

      if(swing_count > 0)
        {
         const int output_resized =
            ArrayResize(
               result.swings,
               swing_count);

         if(output_resized !=
            swing_count)
           {
            ArrayFree(
               temporary_swings);

            result.Reset();

            error_message =
               StringFormat(
                  "Unable to allocate final storage for %d swings.",
                  swing_count);

            result.error_message =
               error_message;

            return(false);
           }

         for(int i = 0;
             i < swing_count;
             i++)
           {
            result.swings[i] =
               temporary_swings[i];
           }
        }

      ArrayFree(
         temporary_swings);

      result.confirmed_swing_count =
         swing_count;

      result.confirmed_high_count =
         high_count;

      result.confirmed_low_count =
         low_count;

      result.dual_swing_bar_count =
         dual_count;

      result.succeeded =
         true;

      result.valid =
         true;

      statistics.swings_found +=
         (ulong)swing_count;

      statistics.highs_found +=
         (ulong)high_count;

      statistics.lows_found +=
         (ulong)low_count;

      string validation_error =
         "";

      if(!FTSValidateSwingDetectionResult(
            result,
            validation_error))
        {
         result.valid =
            false;

         result.succeeded =
            false;

         result.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Evaluate one candidate without scanning the complete window.    |
   //+------------------------------------------------------------------+
   bool DetectCandidate(
      const SFTSTimeframeBar &bars[],
      const int               bar_count,
      const int               candidate_index,
      bool                   &is_swing_high,
      bool                   &is_swing_low,
      string                 &error_message)
     {
      is_swing_high =
         false;

      is_swing_low =
         false;

      error_message =
         "";

      string symbol =
         "";

      ENUM_TIMEFRAMES timeframe =
         PERIOD_CURRENT;

      if(!ValidateInputBars(
            bars,
            bar_count,
            symbol,
            timeframe,
            error_message))
         return(false);

      if(candidate_index <
            m_swing_strength ||
         candidate_index+
            m_swing_strength >=
            bar_count)
        {
         error_message =
            StringFormat(
               "Candidate index %d does not contain a complete "
               "%d-bar confirmation window.",
               candidate_index,
               m_swing_strength);

         return(false);
        }

      is_swing_high =
         IsConfirmedSwingHigh(
            bars,
            bar_count,
            candidate_index);

      is_swing_low =
         IsConfirmedSwingLow(
            bars,
            bar_count,
            candidate_index);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return configured swing strength.                               |
   //+------------------------------------------------------------------+
   int SwingStrength()
     {
      return(m_swing_strength);
     }

   ENUM_FTS_PIVOT_OWNERSHIP Ownership()
     {
      return(m_ownership);
     }

   //+------------------------------------------------------------------+
   //| Return minimum closed bars required for one candidate.          |
   //+------------------------------------------------------------------+
   int MinimumRequiredBars()
     {
      return(
         2*m_swing_strength+1);
     }
  };
  
  //+------------------------------------------------------------------+
//| Result of chronological market-structure classification.         |
//+------------------------------------------------------------------+
struct SFTSStructureClassificationResult
  {
   SFTSSwingPoint          swings[];

   string                  symbol;
   ENUM_TIMEFRAMES         timeframe;

   ENUM_FTS_MARKET_TREND   inferred_trend;

   int                     input_swing_count;
   int                     classified_swing_count;

   int                     higher_high_count;
   int                     higher_low_count;
   int                     lower_high_count;
   int                     lower_low_count;
   int                     equal_high_count;
   int                     equal_low_count;
   int                     unknown_count;

   int                     last_high_index;
   int                     last_low_index;

   double                  tick_size;
   double                  equality_tolerance_price;

   datetime                first_swing_time;
   datetime                last_swing_time;
   datetime                classification_time;

   bool                    input_valid;
   bool                    succeeded;
   bool                    valid;

   string                  error_message;

   //+------------------------------------------------------------------+
   //| Reset classification result.                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(swings);

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      inferred_trend =
         FTS_TREND_UNKNOWN;

      input_swing_count =
         0;

      classified_swing_count =
         0;

      higher_high_count =
         0;

      higher_low_count =
         0;

      lower_high_count =
         0;

      lower_low_count =
         0;

      equal_high_count =
         0;

      equal_low_count =
         0;

      unknown_count =
         0;

      last_high_index =
         -1;

      last_low_index =
         -1;

      tick_size =
         0.0;

      equality_tolerance_price =
         0.0;

      first_swing_time =
         0;

      last_swing_time =
         0;

      classification_time =
         0;

      input_valid =
         false;

      succeeded =
         false;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one classified swing is available.               |
   //+------------------------------------------------------------------+
   bool HasSwing(
      const int index) const
     {
      return(
         valid &&
         index >= 0 &&
         index < classified_swing_count &&
         index < ArraySize(swings));
     }
  };

//+------------------------------------------------------------------+
//| Validate one classification result.                              |
//+------------------------------------------------------------------+
bool FTSValidateStructureClassificationResult(
   const SFTSStructureClassificationResult &result,
   string                                  &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Structure-classification operation did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Structure-classification result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Structure-classification input was invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Structure-classification result symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Structure-classification result timeframe is invalid.";

      return(false);
     }

   if(result.input_swing_count < 0 ||
      result.classified_swing_count < 0)
     {
      error_message =
         "Structure-classification result contains a negative swing count.";

      return(false);
     }

   if(result.classified_swing_count !=
      result.input_swing_count)
     {
      error_message =
         "Classified swing count does not equal input swing count.";

      return(false);
     }

   if(result.classified_swing_count !=
      ArraySize(result.swings))
     {
      error_message =
         StringFormat(
            "Structure-classification array mismatch: count=%d array=%d.",
            result.classified_swing_count,
            ArraySize(result.swings));

      return(false);
     }

   if(result.classified_swing_count >
      FTS_MAX_STRUCTURE_POINTS)
     {
      error_message =
         "Structure-classification result exceeds structural capacity.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.tick_size) ||
      result.tick_size <= 0.0)
     {
      error_message =
         "Structure-classification result tick size is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.equality_tolerance_price) ||
      result.equality_tolerance_price < 0.0)
     {
      error_message =
         "Structure-classification equality tolerance is invalid.";

      return(false);
     }

   const int counted_total =
      result.higher_high_count+
      result.higher_low_count+
      result.lower_high_count+
      result.lower_low_count+
      result.equal_high_count+
      result.equal_low_count+
      result.unknown_count;

   if(counted_total !=
      result.classified_swing_count)
     {
      error_message =
         StringFormat(
            "Structure classification counters do not equal total swings: counters=%d swings=%d.",
            counted_total,
            result.classified_swing_count);

      return(false);
     }

   datetime previous_time =
      0;

   for(int i = 0;
       i < result.classified_swing_count;
       i++)
     {
      string point_error =
         "";

      if(!FTSValidateSwingPoint(
            result.swings[i],
            point_error))
        {
         error_message =
            StringFormat(
               "Classified swing at index %d is invalid: %s",
               i,
               point_error);

         return(false);
        }

      if(result.swings[i].timeframe !=
         result.timeframe)
        {
         error_message =
            StringFormat(
               "Classified swing at index %d has a mismatched timeframe.",
               i);

         return(false);
        }

      if(i > 0 &&
         result.swings[i].time <
            previous_time)
        {
         error_message =
            "Classified swings are not ordered chronologically.";

         return(false);
        }

      previous_time =
         result.swings[i].time;
     }

   if(result.classified_swing_count > 0)
     {
      if(result.first_swing_time !=
            result.swings[0].time ||
         result.last_swing_time !=
            result.swings[
               result.classified_swing_count-1].time)
        {
         error_message =
            "Classification boundary timestamps do not match the swing array.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable classification-result text.                      |
//+------------------------------------------------------------------+
string FTSStructureClassificationResultToString(
   const SFTSStructureClassificationResult &result)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s trend=%s swings=%d "
         "HH=%d HL=%d LH=%d LL=%d EQH=%d EQL=%d UNKNOWN=%d "
         "tick_size=%.10f tolerance=%.10f valid=%s",
         result.symbol,
         EnumToString(
            result.timeframe),
         FTSMarketTrendToString(
            result.inferred_trend),
         result.classified_swing_count,
         result.higher_high_count,
         result.higher_low_count,
         result.lower_high_count,
         result.lower_low_count,
         result.equal_high_count,
         result.equal_low_count,
         result.unknown_count,
         result.tick_size,
         result.equality_tolerance_price,
         result.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Chronological HH/HL/LH/LL structure classifier.                  |
//+------------------------------------------------------------------+
class CFTSStructureClassifier
  {
private:
   string m_symbol;

   int    m_equal_point_tolerance;

   double m_tick_size;
   double m_equality_tolerance_price;

   bool   m_detect_equal_highs;
   bool   m_detect_equal_lows;

   bool   m_initialized;

   //+------------------------------------------------------------------+
   //| Return a usable timestamp.                                      |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time =
         TimeCurrent();

      if(current_time <= 0)
         current_time =
            TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Normalize a price to the configured tick-size grid.             |
   //+------------------------------------------------------------------+
   double NormalizeToTickSize(
      const double price)
     {
      if(!MathIsValidNumber(
            price) ||
         m_tick_size <= 0.0)
         return(price);

      const double tick_count =
         MathRound(
            price/
            m_tick_size);

      return(
         tick_count*
         m_tick_size);
     }

   //+------------------------------------------------------------------+
   //| Compare two normalized prices with configured tolerance.        |
   //|                                                                  |
   //| Returns:                                                        |
   //|  1 = current is higher                                          |
   //|  0 = equal within tolerance                                     |
   //| -1 = current is lower                                           |
   //+------------------------------------------------------------------+
   int ComparePrice(
      const double current_price,
      const double previous_price)
     {
      const double current_normalized =
         NormalizeToTickSize(
            current_price);

      const double previous_normalized =
         NormalizeToTickSize(
            previous_price);

      const double difference =
         current_normalized-
         previous_normalized;

      if(MathAbs(
            difference) <=
         m_equality_tolerance_price)
         return(0);

      if(difference > 0.0)
         return(1);

      return(-1);
     }

   //+------------------------------------------------------------------+
   //| Validate chronological confirmed-swing input.                   |
   //+------------------------------------------------------------------+
   bool ValidateInput(
      const SFTSSwingPoint &swings[],
      const int             swing_count,
      ENUM_TIMEFRAMES      &timeframe,
      string               &error_message)
     {
      timeframe =
         PERIOD_CURRENT;

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Structure classifier is not initialized.";

         return(false);
        }

      if(swing_count <= 0 ||
         swing_count >
            ArraySize(swings))
        {
         error_message =
            "Structure classifier received an invalid swing count.";

         return(false);
        }

      if(swing_count >
         FTS_MAX_STRUCTURE_POINTS)
        {
         error_message =
            StringFormat(
               "Structure classifier input exceeds capacity of %d swings.",
               FTS_MAX_STRUCTURE_POINTS);

         return(false);
        }

      timeframe =
         swings[0].timeframe;

      if(!FTSIsValidTimeframe(
            timeframe))
        {
         error_message =
            "Structure classifier input timeframe is invalid.";

         return(false);
        }

      datetime previous_time =
         0;

      for(int i = 0;
          i < swing_count;
          i++)
        {
         string point_error =
            "";

         if(!FTSValidateSwingPoint(
               swings[i],
               point_error))
           {
            error_message =
               StringFormat(
                  "Structure classifier input swing %d is invalid: %s",
                  i,
                  point_error);

            return(false);
           }

         if(swings[i].timeframe !=
            timeframe)
           {
            error_message =
               StringFormat(
                  "Structure classifier input contains mixed timeframes at index %d.",
                  i);

            return(false);
           }

         if(i > 0 &&
            swings[i].time <
               previous_time)
           {
            error_message =
               StringFormat(
                  "Structure classifier input is not chronological at indexes %d and %d.",
                  i-1,
                  i);

            return(false);
           }

         if(i > 0 &&
            swings[i].time ==
               swings[i-1].time &&
            swings[i].type ==
               swings[i-1].type)
           {
            error_message =
               StringFormat(
                  "Duplicate same-side swing detected at index %d and timestamp %s.",
                  i,
                  TimeToString(
                     swings[i].time,
                     TIME_DATE|TIME_SECONDS));

            return(false);
           }

         previous_time =
            swings[i].time;
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Classify one swing high against its previous swing high.        |
   //+------------------------------------------------------------------+
   ENUM_FTS_STRUCTURE_CLASSIFICATION ClassifyHigh(
      const double current_price,
      const double previous_price)
     {
      const int comparison =
         ComparePrice(
            current_price,
            previous_price);

      if(comparison > 0)
         return(
            FTS_STRUCTURE_HH);

      if(comparison < 0)
         return(
            FTS_STRUCTURE_LH);

      if(m_detect_equal_highs)
         return(
            FTS_STRUCTURE_EQUAL_HIGH);

      return(
         FTS_STRUCTURE_UNKNOWN);
     }

   //+------------------------------------------------------------------+
   //| Classify one swing low against its previous swing low.          |
   //+------------------------------------------------------------------+
   ENUM_FTS_STRUCTURE_CLASSIFICATION ClassifyLow(
      const double current_price,
      const double previous_price)
     {
      const int comparison =
         ComparePrice(
            current_price,
            previous_price);

      if(comparison > 0)
         return(
            FTS_STRUCTURE_HL);

      if(comparison < 0)
         return(
            FTS_STRUCTURE_LL);

      if(m_detect_equal_lows)
         return(
            FTS_STRUCTURE_EQUAL_LOW);

      return(
         FTS_STRUCTURE_UNKNOWN);
     }

   //+------------------------------------------------------------------+
   //| Infer trend from latest high-side and low-side classifications. |
   //+------------------------------------------------------------------+
   ENUM_FTS_MARKET_TREND InferTrend(
      const ENUM_FTS_STRUCTURE_CLASSIFICATION latest_high,
      const ENUM_FTS_STRUCTURE_CLASSIFICATION latest_low)
     {
      if(latest_high ==
            FTS_STRUCTURE_UNKNOWN ||
         latest_low ==
            FTS_STRUCTURE_UNKNOWN)
         return(
            FTS_TREND_UNKNOWN);

      if(latest_high ==
            FTS_STRUCTURE_HH &&
         latest_low ==
            FTS_STRUCTURE_HL)
         return(
            FTS_TREND_BULLISH);

      if(latest_high ==
            FTS_STRUCTURE_LH &&
         latest_low ==
            FTS_STRUCTURE_LL)
         return(
            FTS_TREND_BEARISH);

      if(latest_high ==
            FTS_STRUCTURE_EQUAL_HIGH ||
         latest_low ==
            FTS_STRUCTURE_EQUAL_LOW)
         return(
            FTS_TREND_RANGE);

      return(
         FTS_TREND_RANGE);
     }

   //+------------------------------------------------------------------+
   //| Increment result and cumulative statistics for classification.  |
   //+------------------------------------------------------------------+
   void CountClassification(
      const ENUM_FTS_STRUCTURE_CLASSIFICATION classification,
      SFTSStructureClassificationResult      &result,
      SFTSMarketStructureStatistics          &statistics)
     {
      switch(classification)
        {
         case FTS_STRUCTURE_HH:
           {
            result.higher_high_count++;
            statistics.HH++;
            return;
           }

         case FTS_STRUCTURE_HL:
           {
            result.higher_low_count++;
            statistics.HL++;
            return;
           }

         case FTS_STRUCTURE_LH:
           {
            result.lower_high_count++;
            statistics.LH++;
            return;
           }

         case FTS_STRUCTURE_LL:
           {
            result.lower_low_count++;
            statistics.LL++;
            return;
           }

         case FTS_STRUCTURE_EQUAL_HIGH:
           {
            result.equal_high_count++;
            statistics.equal_highs++;
            return;
           }

         case FTS_STRUCTURE_EQUAL_LOW:
           {
            result.equal_low_count++;
            statistics.equal_lows++;
            return;
           }

         case FTS_STRUCTURE_UNKNOWN:
         default:
           {
            result.unknown_count++;
            return;
           }
        }
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSStructureClassifier()
     {
      m_symbol =
         "";

      m_equal_point_tolerance =
         FTS_EQUAL_POINT_TOLERANCE;

      m_tick_size =
         0.0;

      m_equality_tolerance_price =
         0.0;

      m_detect_equal_highs =
         true;

      m_detect_equal_lows =
         true;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize classifier for one symbol.                           |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                   symbol,
      SFTSMarketStructureConfig     &configuration,
      string                        &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Structure classifier is already initialized.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Structure classifier symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(configuration.equal_point_tolerance < 0)
        {
         error_message =
            "Equal-point tolerance cannot be negative.";

         return(false);
        }

      ResetLastError();

      double tick_size =
         0.0;

      if(!SymbolInfoDouble(
            symbol,
            SYMBOL_TRADE_TICK_SIZE,
            tick_size))
        {
         error_message =
            StringFormat(
               "Unable to read tick size for symbol %s. Error=%d.",
               symbol,
               GetLastError());

         return(false);
        }

      if(!MathIsValidNumber(
            tick_size) ||
         tick_size <= 0.0)
        {
         ResetLastError();

         if(!SymbolInfoDouble(
               symbol,
               SYMBOL_POINT,
               tick_size))
           {
            error_message =
               StringFormat(
                  "Unable to read point size for symbol %s. Error=%d.",
                  symbol,
                  GetLastError());

            return(false);
           }
        }

      if(!MathIsValidNumber(
            tick_size) ||
         tick_size <= 0.0)
        {
         error_message =
            StringFormat(
               "Symbol %s has an invalid tick size.",
               symbol);

         return(false);
        }

      m_symbol =
         symbol;

      m_equal_point_tolerance =
         configuration.equal_point_tolerance;

      m_tick_size =
         tick_size;

      m_equality_tolerance_price =
         m_tick_size*
         (double)m_equal_point_tolerance;

      m_detect_equal_highs =
         configuration.detect_equal_highs;

      m_detect_equal_lows =
         configuration.detect_equal_lows;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down classifier.                                           |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_equal_point_tolerance =
         FTS_EQUAL_POINT_TOLERANCE;

      m_tick_size =
         0.0;

      m_equality_tolerance_price =
         0.0;

      m_detect_equal_highs =
         true;

      m_detect_equal_lows =
         true;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Classify one chronological confirmed-swing sequence.            |
   //+------------------------------------------------------------------+
   bool Classify(
      const SFTSSwingPoint              &input_swings[],
      const int                          swing_count,
      SFTSMarketStructureStatistics     &statistics,
      SFTSStructureClassificationResult &result,
      string                            &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.classification_time =
         SafeCurrentTime();

      ENUM_TIMEFRAMES timeframe =
         PERIOD_CURRENT;

      if(!ValidateInput(
            input_swings,
            swing_count,
            timeframe,
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      const int resized =
         ArrayResize(
            result.swings,
            swing_count);

      if(resized !=
         swing_count)
        {
         error_message =
            StringFormat(
               "Unable to allocate classification output for %d swings.",
               swing_count);

         result.error_message =
            error_message;

         return(false);
        }

      result.symbol =
         m_symbol;

      result.timeframe =
         timeframe;

      result.input_swing_count =
         swing_count;

      result.classified_swing_count =
         swing_count;

      result.tick_size =
         m_tick_size;

      result.equality_tolerance_price =
         m_equality_tolerance_price;

      result.first_swing_time =
         input_swings[0].time;

      result.last_swing_time =
         input_swings[swing_count-1].time;

      result.input_valid =
         true;

      int previous_high_index =
         -1;

      int previous_low_index =
         -1;

      ENUM_FTS_STRUCTURE_CLASSIFICATION latest_high_classification =
         FTS_STRUCTURE_UNKNOWN;

      ENUM_FTS_STRUCTURE_CLASSIFICATION latest_low_classification =
         FTS_STRUCTURE_UNKNOWN;

      for(int i = 0;
          i < swing_count;
          i++)
        {
         result.swings[i] =
            input_swings[i];

         result.swings[i].classification =
            FTS_STRUCTURE_UNKNOWN;

         if(result.swings[i].type ==
            FTS_SWING_HIGH)
           {
            if(previous_high_index >= 0)
              {
               result.swings[i].classification =
                  ClassifyHigh(
                     result.swings[i].price,
                     result.swings[
                        previous_high_index].price);

               latest_high_classification =
                  result.swings[i].classification;
              }

            previous_high_index =
               i;

            result.last_high_index =
               i;
           }
         else if(result.swings[i].type ==
                 FTS_SWING_LOW)
           {
            if(previous_low_index >= 0)
              {
               result.swings[i].classification =
                  ClassifyLow(
                     result.swings[i].price,
                     result.swings[
                        previous_low_index].price);

               latest_low_classification =
                  result.swings[i].classification;
              }

            previous_low_index =
               i;

            result.last_low_index =
               i;
           }

         CountClassification(
            result.swings[i].classification,
            result,
            statistics);
        }

      result.inferred_trend =
         InferTrend(
            latest_high_classification,
            latest_low_classification);

      result.succeeded =
         true;

      result.valid =
         true;

      string validation_error =
         "";

      if(!FTSValidateStructureClassificationResult(
            result,
            validation_error))
        {
         result.succeeded =
            false;

         result.valid =
            false;

         result.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Classify directly from a swing-detection result.                |
   //+------------------------------------------------------------------+
   bool Classify(
      const SFTSSwingDetectionResult       &detection_result,
      SFTSMarketStructureStatistics        &statistics,
      SFTSStructureClassificationResult    &result,
      string                               &error_message)
     {
      result.Reset();

      error_message =
         "";

      string detection_error =
         "";

      if(!FTSValidateSwingDetectionResult(
            detection_result,
            detection_error))
        {
         error_message =
            StringFormat(
               "Cannot classify an invalid swing-detection result: %s",
               detection_error);

         result.error_message =
            error_message;

         return(false);
        }

      return(
         Classify(
            detection_result.swings,
            detection_result.confirmed_swing_count,
            statistics,
            result,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return configured symbol.                                       |
   //+------------------------------------------------------------------+
   string Symbol()
     {
      return(m_symbol);
     }

   //+------------------------------------------------------------------+
   //| Return active symbol tick size.                                 |
   //+------------------------------------------------------------------+
   double TickSize()
     {
      return(m_tick_size);
     }

   //+------------------------------------------------------------------+
   //| Return equality tolerance in price units.                       |
   //+------------------------------------------------------------------+
   double EqualityTolerancePrice()
     {
      return(m_equality_tolerance_price);
     }

   //+------------------------------------------------------------------+
   //| Return configured equal-point count.                            |
   //+------------------------------------------------------------------+
   int EqualPointTolerance()
     {
      return(m_equal_point_tolerance);
     }
  };
  
  //+------------------------------------------------------------------+
//| Structural-break direction.                                     |
//+------------------------------------------------------------------+
enum ENUM_FTS_BREAK_DIRECTION
  {
   FTS_BREAK_DIRECTION_NONE = 0,
   FTS_BREAK_DIRECTION_BULLISH,
   FTS_BREAK_DIRECTION_BEARISH
  };

//+------------------------------------------------------------------+
//| Complete structural-break event.                                |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| Visualization primitive owned by Market Structure.               |
//+------------------------------------------------------------------+
enum ENUM_FTS_STRUCTURE_GEOMETRY_TYPE
  {
   FTS_STRUCTURE_GEOMETRY_NONE=0,
   FTS_STRUCTURE_GEOMETRY_BOS_LINE,
   FTS_STRUCTURE_GEOMETRY_CHOCH_LINE,
   FTS_STRUCTURE_GEOMETRY_PROTECTED_HIGH,
   FTS_STRUCTURE_GEOMETRY_PROTECTED_LOW
  };

//+------------------------------------------------------------------+
//| Immutable chart geometry consumed by Visualization Engine.       |
//+------------------------------------------------------------------+
struct SFTSStructureVisualizationGeometry
  {
   ENUM_FTS_STRUCTURE_GEOMETRY_TYPE geometry_type;
   ENUM_FTS_BREAK_DIRECTION         direction;
   ENUM_FTS_PIVOT_OWNERSHIP         ownership;
   datetime                         anchor_time_1;
   datetime                         anchor_time_2;
   double                           anchor_price_1;
   double                           anchor_price_2;
   double                           label_price;
   string                           label_text;
   string                           object_key;
   bool                             horizontal;
   bool                             extend_right;
   bool                             immutable;
   bool                             valid;

   void Reset()
     {
      geometry_type=FTS_STRUCTURE_GEOMETRY_NONE;
      direction=FTS_BREAK_DIRECTION_NONE;
      ownership=FTS_PIVOT_OWNER_NONE;
      anchor_time_1=0;
      anchor_time_2=0;
      anchor_price_1=0.0;
      anchor_price_2=0.0;
      label_price=0.0;
      label_text="";
      object_key="";
      horizontal=true;
      extend_right=false;
      immutable=false;
      valid=false;
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(!valid || !immutable)
        {
         error_message="Structure geometry is not valid and immutable.";
         return(false);
        }

      if(geometry_type!=FTS_STRUCTURE_GEOMETRY_BOS_LINE &&
         geometry_type!=FTS_STRUCTURE_GEOMETRY_CHOCH_LINE &&
         geometry_type!=FTS_STRUCTURE_GEOMETRY_PROTECTED_HIGH &&
         geometry_type!=FTS_STRUCTURE_GEOMETRY_PROTECTED_LOW)
        {
         error_message="Structure geometry type is invalid.";
         return(false);
        }

      if(direction!=FTS_BREAK_DIRECTION_BULLISH &&
         direction!=FTS_BREAK_DIRECTION_BEARISH)
        {
         error_message="Structure geometry direction is invalid.";
         return(false);
        }

      if(ownership!=FTS_PIVOT_OWNER_INTERNAL &&
         ownership!=FTS_PIVOT_OWNER_SWING)
        {
         error_message="Structure geometry ownership is invalid.";
         return(false);
        }

      if(anchor_time_1<=0 || anchor_time_2<=anchor_time_1)
        {
         error_message="Structure geometry time anchors are invalid.";
         return(false);
        }

      if(!MathIsValidNumber(anchor_price_1) ||
         !MathIsValidNumber(anchor_price_2) ||
         !MathIsValidNumber(label_price) ||
         anchor_price_1<=0.0 ||
         anchor_price_2<=0.0 ||
         label_price<=0.0)
        {
         error_message="Structure geometry prices are invalid.";
         return(false);
        }

      if(horizontal &&
         MathAbs(anchor_price_1-anchor_price_2)>0.0000000001)
        {
         error_message="Horizontal structure geometry has unequal prices.";
         return(false);
        }

      if(StringLen(label_text)==0 || StringLen(object_key)==0)
        {
         error_message="Structure geometry label or object key is empty.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Serialize visualization geometry for Event Bus consumers.         |
//+------------------------------------------------------------------+
string FTSStructureGeometryToString(
   const SFTSStructureVisualizationGeometry &geometry)
  {
   return(
      StringFormat(
         "geometry=%d direction=%d ownership=%d t1=%I64d t2=%I64d "
         "p1=%.10f p2=%.10f label_price=%.10f label=%s key=%s "
         "horizontal=%s extend_right=%s immutable=%s",
         (int)geometry.geometry_type,
         (int)geometry.direction,
         (int)geometry.ownership,
         (long)geometry.anchor_time_1,
         (long)geometry.anchor_time_2,
         geometry.anchor_price_1,
         geometry.anchor_price_2,
         geometry.label_price,
         geometry.label_text,
         geometry.object_key,
         geometry.horizontal ? "true" : "false",
         geometry.extend_right ? "true" : "false",
         geometry.immutable ? "true" : "false"));
  }

struct SFTSStructureBreakEvent
  {
   string                    symbol;
   ENUM_TIMEFRAMES           timeframe;

   ENUM_FTS_BREAK_TYPE       break_type;
   ENUM_FTS_BREAK_DIRECTION  direction;
   ENUM_FTS_PIVOT_OWNERSHIP  ownership;

   ENUM_FTS_MARKET_TREND     previous_trend;
   ENUM_FTS_MARKET_TREND     resulting_trend;

   SFTSSwingPoint            broken_swing;

   datetime                  break_time;
   int                       break_bar_shift;

   double                    broken_level;
   double                    confirmation_price;
   double                    penetration_distance;

   SFTSStructureVisualizationGeometry geometry;

   bool                      close_confirmed;
   bool                      wick_confirmed;
   bool                      confirmed;
   bool                      valid;

   string                    error_message;

   //+------------------------------------------------------------------+
   //| Reset complete break event.                                     |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      break_type =
         FTS_BREAK_NONE;

      direction =
         FTS_BREAK_DIRECTION_NONE;

      ownership =
         FTS_PIVOT_OWNER_NONE;

      previous_trend =
         FTS_TREND_UNKNOWN;

      resulting_trend =
         FTS_TREND_UNKNOWN;

      broken_swing.Reset();

      break_time =
         0;

      break_bar_shift =
         -1;

      broken_level =
         0.0;

      confirmation_price =
         0.0;

      penetration_distance =
         0.0;

      geometry.Reset();

      close_confirmed =
         false;

      wick_confirmed =
         false;

      confirmed =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Result of one complete BOS/CHoCH scan.                           |
//+------------------------------------------------------------------+
struct SFTSStructureBreakDetectionResult
  {
   SFTSStructureBreakEvent breaks[];

   string                  symbol;
   ENUM_TIMEFRAMES         timeframe;

   ENUM_FTS_MARKET_TREND   initial_trend;
   ENUM_FTS_MARKET_TREND   final_trend;

   int                     input_bar_count;
   int                     input_swing_count;

   int                     evaluated_high_levels;
   int                     evaluated_low_levels;

   int                     confirmed_break_count;
   int                     bullish_break_count;
   int                     bearish_break_count;
   int                     bos_count;
   int                     choch_count;

   double                  tick_size;
   double                  break_tolerance_price;

   datetime                first_break_time;
   datetime                last_break_time;
   datetime                scan_time;

   bool                    close_confirmation_used;
   bool                    input_valid;
   bool                    succeeded;
   bool                    valid;

   string                  error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(breaks);

      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      initial_trend =
         FTS_TREND_UNKNOWN;

      final_trend =
         FTS_TREND_UNKNOWN;

      input_bar_count =
         0;

      input_swing_count =
         0;

      evaluated_high_levels =
         0;

      evaluated_low_levels =
         0;

      confirmed_break_count =
         0;

      bullish_break_count =
         0;

      bearish_break_count =
         0;

      bos_count =
         0;

      choch_count =
         0;

      tick_size =
         0.0;

      break_tolerance_price =
         0.0;

      first_break_time =
         0;

      last_break_time =
         0;

      scan_time =
         0;

      close_confirmation_used =
         true;

      input_valid =
         false;

      succeeded =
         false;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one event is available.                          |
   //+------------------------------------------------------------------+
   bool HasBreak(
      const int index) const
     {
      return(
         valid &&
         index >= 0 &&
         index < confirmed_break_count &&
         index < ArraySize(breaks));
     }
  };

//+------------------------------------------------------------------+
//| Convert break direction to readable text.                        |
//+------------------------------------------------------------------+
string FTSBreakDirectionToString(
   const ENUM_FTS_BREAK_DIRECTION direction)
  {
   switch(direction)
     {
      case FTS_BREAK_DIRECTION_NONE:
         return("NONE");

      case FTS_BREAK_DIRECTION_BULLISH:
         return("BULLISH");

      case FTS_BREAK_DIRECTION_BEARISH:
         return("BEARISH");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Validate one complete structural-break event.                    |
//+------------------------------------------------------------------+

//+------------------------------------------------------------------+
//| Phase 26 Part 6D: committed structure-event lifecycle.           |
//+------------------------------------------------------------------+
enum ENUM_FTS_STRUCTURE_EVENT_COMMIT_STATE
  {
   FTS_STRUCTURE_EVENT_STATE_NONE=0,
   FTS_STRUCTURE_EVENT_STATE_DETECTED,
   FTS_STRUCTURE_EVENT_STATE_PENDING_COMMIT,
   FTS_STRUCTURE_EVENT_STATE_COMMITTED,
   FTS_STRUCTURE_EVENT_STATE_PUBLISHED,
   FTS_STRUCTURE_EVENT_STATE_REJECTED
  };

struct SFTSCommittedStructureEvent
  {
   ulong event_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;
   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_BREAK_TYPE break_type;
   ENUM_FTS_BREAK_DIRECTION direction;
   ENUM_FTS_PIVOT_OWNERSHIP ownership;
   datetime source_bar_time;
   datetime confirmation_bar_time;
   datetime commit_time;
   double broken_level;
   double confirmation_price;
   SFTSStructureVisualizationGeometry geometry;
   string publication_payload;
   string fingerprint;
   ENUM_FTS_STRUCTURE_EVENT_COMMIT_STATE state;
   bool historical_reconstruction;
   bool immutable;
   bool valid;
   SFTSStructureBreakEvent break_event;
   string message;
   string error_message;

   void Reset()
     {
      event_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      break_type=FTS_BREAK_NONE;
      direction=FTS_BREAK_DIRECTION_NONE;
      ownership=FTS_PIVOT_OWNER_NONE;
      source_bar_time=0;
      confirmation_bar_time=0;
      commit_time=0;
      broken_level=0.0;
      confirmation_price=0.0;
      geometry.Reset();
      publication_payload="";
      fingerprint="";
      state=FTS_STRUCTURE_EVENT_STATE_NONE;
      historical_reconstruction=false;
      immutable=false;
      valid=false;
      break_event.Reset();
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid || event_id==0 || analysis_cycle_id==0 ||
         snapshot_generation==0 || StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         (break_type!=FTS_BREAK_BOS && break_type!=FTS_BREAK_CHOCH) ||
         direction==FTS_BREAK_DIRECTION_NONE ||
         (ownership!=FTS_PIVOT_OWNER_INTERNAL &&
          ownership!=FTS_PIVOT_OWNER_SWING) ||
         source_bar_time<=0 || confirmation_bar_time<=0 ||
         !MathIsValidNumber(broken_level) || broken_level<=0.0 ||
         !MathIsValidNumber(confirmation_price) ||
         confirmation_price<=0.0 ||
         StringLen(publication_payload)==0 ||
         StringLen(fingerprint)==0 || !immutable)
        {
         validation_error="Committed structure-event identity is invalid.";
         return(false);
        }

      if(state!=FTS_STRUCTURE_EVENT_STATE_PENDING_COMMIT &&
         state!=FTS_STRUCTURE_EVENT_STATE_COMMITTED &&
         state!=FTS_STRUCTURE_EVENT_STATE_PUBLISHED)
        {
         validation_error="Structure-event commit state is invalid.";
         return(false);
        }

      if((state==FTS_STRUCTURE_EVENT_STATE_COMMITTED ||
          state==FTS_STRUCTURE_EVENT_STATE_PUBLISHED) &&
         commit_time<=0)
        {
         validation_error="Committed structure event has no commit time.";
         return(false);
        }

      string geometry_error="";
      if(!geometry.Validate(geometry_error))
        {
         validation_error=
            "Committed structure geometry is invalid: "+geometry_error;
         return(false);
        }

      string break_error="";
      if(!FTSValidateStructureBreakEvent(break_event,break_error))
        {
         validation_error="Embedded structure break is invalid: "+break_error;
         return(false);
        }

      return(true);
     }
  };

string FTSBuildStructureEventFingerprint(
   const string symbol,
   const ENUM_TIMEFRAMES timeframe,
   const SFTSStructureBreakEvent &event)
  {
   return(StringFormat(
      "%s|%d|%d|%d|%d|%I64d|%I64d|%.10f",
      symbol,
      (int)timeframe,
      (int)event.break_type,
      (int)event.direction,
      (int)event.ownership,
      (long)event.broken_swing.time,
      (long)event.break_time,
      event.broken_level));
  }

bool FTSValidateStructureBreakEvent(
   const SFTSStructureBreakEvent &event,
   string                        &error_message)
  {
   error_message =
      "";

   if(!event.valid)
     {
      error_message =
         "Structure-break event is not marked valid.";

      return(false);
     }

   if(!event.confirmed)
     {
      error_message =
         "Structure-break event is not confirmed.";

      return(false);
     }

   if(StringLen(
         event.symbol) == 0)
     {
      error_message =
         "Structure-break event symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         event.timeframe))
     {
      error_message =
         "Structure-break event timeframe is invalid.";

      return(false);
     }

   if(event.break_type != FTS_BREAK_BOS &&
      event.break_type != FTS_BREAK_CHOCH)
     {
      error_message =
         "Structure-break event type is invalid.";

      return(false);
     }

   if(event.direction != FTS_BREAK_DIRECTION_BULLISH &&
      event.direction != FTS_BREAK_DIRECTION_BEARISH)
     {
      error_message =
         "Structure-break event direction is invalid.";

      return(false);
     }

   if(event.ownership != FTS_PIVOT_OWNER_INTERNAL &&
      event.ownership != FTS_PIVOT_OWNER_SWING)
     {
      error_message =
         "Structure-break event ownership is invalid.";

      return(false);
     }

   string swing_error =
      "";

   if(!FTSValidateSwingPoint(
         event.broken_swing,
         swing_error))
     {
      error_message =
         StringFormat(
            "Broken swing is invalid: %s",
            swing_error);

      return(false);
     }

   if(event.broken_swing.ownership != event.ownership)
     {
      error_message =
         "Broken swing ownership differs from break ownership.";

      return(false);
     }

   if(event.broken_swing.timeframe !=
      event.timeframe)
     {
      error_message =
         "Broken swing timeframe differs from break timeframe.";

      return(false);
     }

   if(event.break_time <=
      event.broken_swing.time)
     {
      error_message =
         "Break time must be later than the broken swing time.";

      return(false);
     }

   if(event.break_bar_shift < 1)
     {
      error_message =
         "Break event must use a closed-bar shift.";

      return(false);
     }

   string geometry_error="";
   if(!event.geometry.Validate(geometry_error))
     {
      error_message=
         "Structure-break visualization geometry is invalid: "+
         geometry_error;
      return(false);
     }

   if(!MathIsValidNumber(
         event.broken_level) ||
      !MathIsValidNumber(
         event.confirmation_price) ||
      !MathIsValidNumber(
         event.penetration_distance))
     {
      error_message =
         "Structure-break event contains a non-finite price.";

      return(false);
     }

   if(event.broken_level <= 0.0 ||
      event.confirmation_price <= 0.0 ||
      event.penetration_distance <= 0.0)
     {
      error_message =
         "Structure-break prices and penetration must be positive.";

      return(false);
     }

   if(event.direction ==
         FTS_BREAK_DIRECTION_BULLISH &&
      event.broken_swing.type !=
         FTS_SWING_HIGH)
     {
      error_message =
         "Bullish break must break a swing high.";

      return(false);
     }

   if(event.direction ==
         FTS_BREAK_DIRECTION_BEARISH &&
      event.broken_swing.type !=
         FTS_SWING_LOW)
     {
      error_message =
         "Bearish break must break a swing low.";

      return(false);
     }

   if(!event.close_confirmed &&
      !event.wick_confirmed)
     {
      error_message =
         "Structure-break event has no confirmation mode.";

      return(false);
     }

   if(event.resulting_trend !=
         FTS_TREND_BULLISH &&
      event.resulting_trend !=
         FTS_TREND_BEARISH)
     {
      error_message =
         "Break event resulting trend must be directional.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return readable text for one break event.                        |
//+------------------------------------------------------------------+
string FTSStructureBreakEventToString(
   const SFTSStructureBreakEvent &event)
  {
   return(
      StringFormat(
         "symbol=%s timeframe=%s time=%s shift=%d type=%s "
         "direction=%s ownership=%s previous_trend=%s resulting_trend=%s "
         "level=%.10f confirmation=%.10f penetration=%.10f "
         "close_confirmed=%s wick_confirmed=%s valid=%s",
         event.symbol,
         EnumToString(
            event.timeframe),
         TimeToString(
            event.break_time,
            TIME_DATE|TIME_SECONDS),
         event.break_bar_shift,
         FTSStructureBreakTypeToString(
            event.break_type),
         FTSBreakDirectionToString(
            event.direction),
         FTSPivotOwnershipToString(
            event.ownership),
         FTSMarketTrendToString(
            event.previous_trend),
         FTSMarketTrendToString(
            event.resulting_trend),
         event.broken_level,
         event.confirmation_price,
         event.penetration_distance,
         event.close_confirmed ?
            "true" :
            "false",
         event.wick_confirmed ?
            "true" :
            "false",
         event.valid ?
            "true" :
            "false"));
  }

//+------------------------------------------------------------------+
//| Validate complete break-detection result.                        |
//+------------------------------------------------------------------+
bool FTSValidateStructureBreakDetectionResult(
   const SFTSStructureBreakDetectionResult &result,
   string                                  &error_message)
  {
   error_message =
      "";

   if(!result.succeeded)
     {
      error_message =
         "Structure-break detection did not succeed.";

      return(false);
     }

   if(!result.valid)
     {
      error_message =
         "Structure-break result is not marked valid.";

      return(false);
     }

   if(!result.input_valid)
     {
      error_message =
         "Structure-break input was invalid.";

      return(false);
     }

   if(StringLen(
         result.symbol) == 0)
     {
      error_message =
         "Structure-break result symbol is empty.";

      return(false);
     }

   if(!FTSIsValidTimeframe(
         result.timeframe))
     {
      error_message =
         "Structure-break result timeframe is invalid.";

      return(false);
     }

   if(result.input_bar_count <= 0 ||
      result.input_swing_count <= 0)
     {
      error_message =
         "Structure-break input counts are invalid.";

      return(false);
     }

   if(result.confirmed_break_count < 0 ||
      result.bullish_break_count < 0 ||
      result.bearish_break_count < 0 ||
      result.bos_count < 0 ||
      result.choch_count < 0)
     {
      error_message =
         "Structure-break result contains a negative counter.";

      return(false);
     }

   if(result.confirmed_break_count !=
      ArraySize(result.breaks))
     {
      error_message =
         StringFormat(
            "Break count mismatch: recorded=%d array=%d.",
            result.confirmed_break_count,
            ArraySize(result.breaks));

      return(false);
     }

   if(result.confirmed_break_count !=
      result.bullish_break_count+
      result.bearish_break_count)
     {
      error_message =
         "Bullish and bearish break totals do not equal all breaks.";

      return(false);
     }

   if(result.confirmed_break_count !=
      result.bos_count+
      result.choch_count)
     {
      error_message =
         "BOS and CHoCH totals do not equal all breaks.";

      return(false);
     }

   if(result.confirmed_break_count >
      FTS_MAX_STRUCTURE_POINTS)
     {
      error_message =
         "Break result exceeds structural capacity.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.tick_size) ||
      result.tick_size <= 0.0)
     {
      error_message =
         "Break-result tick size is invalid.";

      return(false);
     }

   if(!MathIsValidNumber(
         result.break_tolerance_price) ||
      result.break_tolerance_price < 0.0)
     {
      error_message =
         "Break-result tolerance is invalid.";

      return(false);
     }

   datetime previous_time =
      0;

   for(int i = 0;
       i < result.confirmed_break_count;
       i++)
     {
      string event_error =
         "";

      if(!FTSValidateStructureBreakEvent(
            result.breaks[i],
            event_error))
        {
         error_message =
            StringFormat(
               "Invalid break event at index %d: %s",
               i,
               event_error);

         return(false);
        }

      if(i > 0 &&
         result.breaks[i].break_time <
            previous_time)
        {
         error_message =
            "Break events are not ordered chronologically.";

         return(false);
        }

      previous_time =
         result.breaks[i].break_time;
     }

   if(result.confirmed_break_count > 0)
     {
      if(result.first_break_time !=
            result.breaks[0].break_time ||
         result.last_break_time !=
            result.breaks[
               result.confirmed_break_count-1].break_time)
        {
         error_message =
            "Break boundary timestamps do not match the result array.";

         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Closed-bar BOS and CHoCH detector.                               |
//+------------------------------------------------------------------+
class CFTSStructureBreakDetector
  {
private:
   string m_symbol;

   bool   m_use_close_confirmation;

   double m_tick_size;
   double m_break_tolerance_price;

   bool   m_initialized;

   //+------------------------------------------------------------------+
   //| Return a usable timestamp.                                      |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time =
         TimeCurrent();

      if(current_time <= 0)
         current_time =
            TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Validate bar series and classification input.                   |
   //+------------------------------------------------------------------+
   bool ValidateInputs(
      const SFTSTimeframeBar                &bars[],
      const int                              bar_count,
      const SFTSStructureClassificationResult &classification,
      string                                &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Structure-break detector is not initialized.";

         return(false);
        }

      string classification_error =
         "";

      if(!FTSValidateStructureClassificationResult(
            classification,
            classification_error))
        {
         error_message =
            StringFormat(
               "Structure classification is invalid: %s",
               classification_error);

         return(false);
        }

      if(classification.symbol !=
         m_symbol)
        {
         error_message =
            StringFormat(
               "Classification symbol %s does not match detector symbol %s.",
               classification.symbol,
               m_symbol);

         return(false);
        }

      if(bar_count <= 0 ||
         bar_count >
            ArraySize(bars))
        {
         error_message =
            "Structure-break detector received an invalid bar count.";

         return(false);
        }

      for(int i = 0;
          i < bar_count;
          i++)
        {
         string bar_error =
            "";

         if(!FTSValidateClosedTimeframeBar(
               bars[i],
               bar_error))
           {
            error_message =
               StringFormat(
                  "Break-detector bar %d is invalid: %s",
                  i,
                  bar_error);

            return(false);
           }

         if(bars[i].symbol !=
            m_symbol)
           {
            error_message =
               StringFormat(
                  "Break-detector bars contain a different symbol at index %d.",
                  i);

            return(false);
           }

         if(bars[i].timeframe !=
            classification.timeframe)
           {
            error_message =
               StringFormat(
                  "Break-detector bars contain a mismatched timeframe at index %d.",
                  i);

            return(false);
           }

         if(i >= bar_count-1)
            continue;

         if(bars[i].open_time <=
            bars[i+1].open_time)
           {
            error_message =
               StringFormat(
                  "Break-detector bars are not strictly descending by time at indexes %d and %d.",
                  i,
                  i+1);

            return(false);
           }

         if(bars[i].shift >=
            bars[i+1].shift)
           {
            error_message =
               StringFormat(
                  "Break-detector bar shifts are not increasing with age at indexes %d and %d.",
                  i,
                  i+1);

            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Infer trend from classifications up to one swing index.         |
   //+------------------------------------------------------------------+
   ENUM_FTS_MARKET_TREND DeriveTrendBeforeSwing(
      const SFTSSwingPoint &swings[],
      const int             swing_count,
      const int             end_index)
     {
      ENUM_FTS_STRUCTURE_CLASSIFICATION latest_high =
         FTS_STRUCTURE_UNKNOWN;

      ENUM_FTS_STRUCTURE_CLASSIFICATION latest_low =
         FTS_STRUCTURE_UNKNOWN;

      const int bounded_end =
         MathMin(
            end_index,
            swing_count-1);

      for(int i = 0;
          i <= bounded_end;
          i++)
        {
         if(swings[i].type ==
            FTS_SWING_HIGH)
           {
            if(swings[i].classification ==
                  FTS_STRUCTURE_HH ||
               swings[i].classification ==
                  FTS_STRUCTURE_LH ||
               swings[i].classification ==
                  FTS_STRUCTURE_EQUAL_HIGH)
              {
               latest_high =
                  swings[i].classification;
              }
           }
         else if(swings[i].type ==
                 FTS_SWING_LOW)
           {
            if(swings[i].classification ==
                  FTS_STRUCTURE_HL ||
               swings[i].classification ==
                  FTS_STRUCTURE_LL ||
               swings[i].classification ==
                  FTS_STRUCTURE_EQUAL_LOW)
              {
               latest_low =
                  swings[i].classification;
              }
           }
        }

      if(latest_high ==
            FTS_STRUCTURE_HH &&
         latest_low ==
            FTS_STRUCTURE_HL)
         return(
            FTS_TREND_BULLISH);

      if(latest_high ==
            FTS_STRUCTURE_LH &&
         latest_low ==
            FTS_STRUCTURE_LL)
         return(
            FTS_TREND_BEARISH);

      if(latest_high ==
            FTS_STRUCTURE_EQUAL_HIGH ||
         latest_low ==
            FTS_STRUCTURE_EQUAL_LOW)
         return(
            FTS_TREND_RANGE);

      if(latest_high !=
            FTS_STRUCTURE_UNKNOWN &&
         latest_low !=
            FTS_STRUCTURE_UNKNOWN)
         return(
            FTS_TREND_RANGE);

      return(
         FTS_TREND_UNKNOWN);
     }

   //+------------------------------------------------------------------+
   //| Return whether one bar confirms a bullish break.                |
   //+------------------------------------------------------------------+
   bool IsBullishBreak(
      const SFTSTimeframeBar &bar,
      const double            level,
      double                 &confirmation_price,
      bool                   &close_confirmed,
      bool                   &wick_confirmed)
     {
      confirmation_price =
         0.0;

      close_confirmed =
         false;

      wick_confirmed =
         false;

      const double threshold =
         level+
         m_break_tolerance_price;

      close_confirmed =
         (bar.close >
          threshold);

      wick_confirmed =
         (bar.high >
          threshold);

      if(m_use_close_confirmation)
        {
         confirmation_price =
            bar.close;

         return(
            close_confirmed);
        }

      confirmation_price =
         bar.high;

      return(
         wick_confirmed);
     }

   //+------------------------------------------------------------------+
   //| Return whether one bar confirms a bearish break.                |
   //+------------------------------------------------------------------+
   bool IsBearishBreak(
      const SFTSTimeframeBar &bar,
      const double            level,
      double                 &confirmation_price,
      bool                   &close_confirmed,
      bool                   &wick_confirmed)
     {
      confirmation_price =
         0.0;

      close_confirmed =
         false;

      wick_confirmed =
         false;

      const double threshold =
         level-
         m_break_tolerance_price;

      close_confirmed =
         (bar.close <
          threshold);

      wick_confirmed =
         (bar.low <
          threshold);

      if(m_use_close_confirmation)
        {
         confirmation_price =
            bar.close;

         return(
            close_confirmed);
        }

      confirmation_price =
         bar.low;

      return(
         wick_confirmed);
     }

   //+------------------------------------------------------------------+
   //| Find first newer closed bar that breaks one swing level.        |
   //+------------------------------------------------------------------+
   bool FindFirstBreakBar(
      const SFTSTimeframeBar       &bars[],
      const int                     bar_count,
      const SFTSSwingPoint         &swing,
      int                          &break_bar_index,
      double                       &confirmation_price,
      bool                         &close_confirmed,
      bool                         &wick_confirmed)
     {
      break_bar_index =
         -1;

      confirmation_price =
         0.0;

      close_confirmed =
         false;

      wick_confirmed =
         false;

      // Bars are series-ordered, newest first. Iterate from the oldest
      // input bar toward the newest so the first discovered break is
      // chronologically the earliest confirmed break after the swing.
      for(int bar_index = bar_count-1;
          bar_index >= 0;
          bar_index--)
        {
         if(bars[bar_index].open_time <=
            swing.time)
            continue;

         bool broken =
            false;

         double local_confirmation =
            0.0;

         bool local_close_confirmed =
            false;

         bool local_wick_confirmed =
            false;

         if(swing.type ==
            FTS_SWING_HIGH)
           {
            broken =
               IsBullishBreak(
                  bars[bar_index],
                  swing.price,
                  local_confirmation,
                  local_close_confirmed,
                  local_wick_confirmed);
           }
         else if(swing.type ==
                 FTS_SWING_LOW)
           {
            broken =
               IsBearishBreak(
                  bars[bar_index],
                  swing.price,
                  local_confirmation,
                  local_close_confirmed,
                  local_wick_confirmed);
           }

         if(!broken)
            continue;

         break_bar_index =
            bar_index;

         confirmation_price =
            local_confirmation;

         close_confirmed =
            local_close_confirmed;

         wick_confirmed =
            local_wick_confirmed;

         return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Classify BOS versus CHoCH.                                      |
   //+------------------------------------------------------------------+
   ENUM_FTS_BREAK_TYPE ClassifyBreakType(
      const ENUM_FTS_MARKET_TREND    previous_trend,
      const ENUM_FTS_BREAK_DIRECTION direction)
     {
      if(previous_trend ==
            FTS_TREND_UNKNOWN ||
         previous_trend ==
            FTS_TREND_RANGE)
         return(
            FTS_BREAK_BOS);

      if(previous_trend ==
            FTS_TREND_BULLISH)
        {
         if(direction ==
            FTS_BREAK_DIRECTION_BULLISH)
            return(
               FTS_BREAK_BOS);

         return(
            FTS_BREAK_CHOCH);
        }

      if(previous_trend ==
            FTS_TREND_BEARISH)
        {
         if(direction ==
            FTS_BREAK_DIRECTION_BEARISH)
            return(
               FTS_BREAK_BOS);

         return(
            FTS_BREAK_CHOCH);
        }

      return(
         FTS_BREAK_NONE);
     }

   //+------------------------------------------------------------------+
   //| Return directional trend.                                       |
   //+------------------------------------------------------------------+
   ENUM_FTS_MARKET_TREND DirectionToTrend(
      const ENUM_FTS_BREAK_DIRECTION direction)
     {
      if(direction ==
         FTS_BREAK_DIRECTION_BULLISH)
         return(
            FTS_TREND_BULLISH);

      if(direction ==
         FTS_BREAK_DIRECTION_BEARISH)
         return(
            FTS_TREND_BEARISH);

      return(
         FTS_TREND_UNKNOWN);
     }

   //+------------------------------------------------------------------+
   //| Build one confirmed break event.                                |
   //+------------------------------------------------------------------+
   bool BuildBreakEvent(
      const SFTSSwingPoint          &swing,
      const SFTSTimeframeBar        &break_bar,
      const ENUM_FTS_MARKET_TREND    previous_trend,
      const double                   confirmation_price,
      const bool                     close_confirmed,
      const bool                     wick_confirmed,
      SFTSStructureBreakEvent       &event,
      string                        &error_message)
     {
      event.Reset();

      error_message =
         "";

      const ENUM_FTS_BREAK_DIRECTION direction =
         swing.type == FTS_SWING_HIGH ?
         FTS_BREAK_DIRECTION_BULLISH :
         FTS_BREAK_DIRECTION_BEARISH;

      const ENUM_FTS_BREAK_TYPE break_type =
         ClassifyBreakType(
            previous_trend,
            direction);

      if(break_type ==
         FTS_BREAK_NONE)
        {
         error_message =
            "Unable to classify structural break type.";

         return(false);
        }

      event.symbol =
         m_symbol;

      event.timeframe =
         swing.timeframe;

      event.break_type =
         break_type;

      event.direction =
         direction;

      event.ownership =
         swing.ownership;

      event.previous_trend =
         previous_trend;

      event.resulting_trend =
         DirectionToTrend(
            direction);

      event.broken_swing =
         swing;

      event.break_time =
         break_bar.open_time;

      event.break_bar_shift =
         break_bar.shift;

      event.broken_level =
         swing.price;

      event.confirmation_price =
         confirmation_price;

      if(direction ==
         FTS_BREAK_DIRECTION_BULLISH)
        {
         event.penetration_distance =
            confirmation_price-
            swing.price;
        }
      else
        {
         event.penetration_distance =
            swing.price-
            confirmation_price;
        }

      event.geometry.geometry_type=
         break_type==FTS_BREAK_BOS ?
         FTS_STRUCTURE_GEOMETRY_BOS_LINE :
         FTS_STRUCTURE_GEOMETRY_CHOCH_LINE;
      event.geometry.direction=direction;
      event.geometry.ownership=swing.ownership;
      event.geometry.anchor_time_1=swing.time;
      event.geometry.anchor_time_2=break_bar.open_time;
      event.geometry.anchor_price_1=swing.price;
      event.geometry.anchor_price_2=swing.price;
      event.geometry.label_price=swing.price;
      event.geometry.label_text=
         break_type==FTS_BREAK_BOS ? "BOS" : "CHoCH";
      event.geometry.object_key=
         StringFormat(
            "FTS_MS_LEGACY_%s_%d_%d_%I64d_%I64d",
            event.geometry.label_text,
            (int)event.geometry.ownership,
            (int)event.geometry.direction,
            (long)event.geometry.anchor_time_1,
            (long)event.geometry.anchor_time_2);
      event.geometry.horizontal=true;
      event.geometry.extend_right=false;
      event.geometry.immutable=true;
      event.geometry.valid=true;

      event.close_confirmed =
         close_confirmed;

      event.wick_confirmed =
         wick_confirmed;

      event.confirmed =
         true;

      event.valid =
         true;

      if(!FTSValidateStructureBreakEvent(
            event,
            error_message))
        {
         event.Reset();

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append one event to bounded storage.                            |
   //+------------------------------------------------------------------+
   bool AppendBreak(
      SFTSStructureBreakEvent       &temporary_breaks[],
      int                           &break_count,
      const SFTSStructureBreakEvent &event,
      string                        &error_message)
     {
      error_message =
         "";

      if(break_count < 0 ||
         break_count >=
            FTS_MAX_STRUCTURE_POINTS)
        {
         error_message =
            StringFormat(
               "Break-event capacity of %d has been reached.",
               FTS_MAX_STRUCTURE_POINTS);

         return(false);
        }

      if(break_count >=
         ArraySize(temporary_breaks))
        {
         error_message =
            "Temporary break-event storage is exhausted.";

         return(false);
        }

      temporary_breaks[break_count] =
         event;

      break_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Sort break events chronologically using insertion sort.         |
   //+------------------------------------------------------------------+
   void SortBreaksChronologically(
      SFTSStructureBreakEvent &events[],
      const int                count)
     {
      for(int i = 1;
          i < count;
          i++)
        {
         SFTSStructureBreakEvent key =
            events[i];

         int j =
            i-1;

         while(j >= 0)
           {
            bool move_right =
               false;

            if(events[j].break_time >
               key.break_time)
              {
               move_right =
                  true;
              }
            else if(events[j].break_time ==
                    key.break_time &&
                    events[j].broken_swing.time >
                    key.broken_swing.time)
              {
               move_right =
                  true;
              }

            if(!move_right)
               break;

            events[j+1] =
               events[j];

            j--;
           }

         events[j+1] =
            key;
        }
     }

   //+------------------------------------------------------------------+
   //| Return whether same swing already generated an event.           |
   //+------------------------------------------------------------------+
   bool ContainsBrokenSwing(
      const SFTSStructureBreakEvent &events[],
      const int                      count,
      const SFTSSwingPoint          &swing)
     {
      for(int i = 0;
          i < count;
          i++)
        {
         if(events[i].broken_swing.time ==
               swing.time &&
            events[i].broken_swing.type ==
               swing.type &&
            MathAbs(
               events[i].broken_swing.price-
               swing.price) <=
               m_break_tolerance_price)
            return(true);
        }

      return(false);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSStructureBreakDetector()
     {
      m_symbol =
         "";

      m_use_close_confirmation =
         true;

      m_tick_size =
         0.0;

      m_break_tolerance_price =
         0.0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize detector.                                            |
   //+------------------------------------------------------------------+
   bool Initialize(
      const string                   symbol,
      SFTSMarketStructureConfig     &configuration,
      string                        &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Structure-break detector is already initialized.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Structure-break detector symbol cannot be empty.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(configuration.equal_point_tolerance < 0)
        {
         error_message =
            "Break tolerance cannot be negative.";

         return(false);
        }

      ResetLastError();

      double tick_size =
         0.0;

      if(!SymbolInfoDouble(
            symbol,
            SYMBOL_TRADE_TICK_SIZE,
            tick_size))
        {
         tick_size =
            0.0;
        }

      if(!MathIsValidNumber(
            tick_size) ||
         tick_size <= 0.0)
        {
         ResetLastError();

         if(!SymbolInfoDouble(
               symbol,
               SYMBOL_POINT,
               tick_size))
           {
            error_message =
               StringFormat(
                  "Unable to obtain tick size for %s. Error=%d.",
                  symbol,
                  GetLastError());

            return(false);
           }
        }

      if(!MathIsValidNumber(
            tick_size) ||
         tick_size <= 0.0)
        {
         error_message =
            StringFormat(
               "Symbol %s has an invalid tick size.",
               symbol);

         return(false);
        }

      m_symbol =
         symbol;

      m_use_close_confirmation =
         configuration.use_close_confirmation;

      m_tick_size =
         tick_size;

      m_break_tolerance_price =
         m_tick_size*
         (double)configuration.equal_point_tolerance;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down detector.                                             |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_symbol =
         "";

      m_use_close_confirmation =
         true;

      m_tick_size =
         0.0;

      m_break_tolerance_price =
         0.0;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Detect all first-confirmed breaks of classified swing levels.   |
   //+------------------------------------------------------------------+
   bool Detect(
      const SFTSTimeframeBar                 &bars[],
      const int                               bar_count,
      const SFTSStructureClassificationResult &classification,
      SFTSMarketStructureStatistics          &statistics,
      SFTSStructureBreakDetectionResult      &result,
      string                                 &error_message)
     {
      result.Reset();

      error_message =
         "";

      result.scan_time =
         SafeCurrentTime();

      if(!ValidateInputs(
            bars,
            bar_count,
            classification,
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      result.symbol =
         m_symbol;

      result.timeframe =
         classification.timeframe;

      result.initial_trend =
         FTS_TREND_UNKNOWN;

      result.final_trend =
         classification.inferred_trend;

      result.input_bar_count =
         bar_count;

      result.input_swing_count =
         classification.classified_swing_count;

      result.tick_size =
         m_tick_size;

      result.break_tolerance_price =
         m_break_tolerance_price;

      result.close_confirmation_used =
         m_use_close_confirmation;

      result.input_valid =
         true;

      const int maximum_output =
         MathMin(
            FTS_MAX_STRUCTURE_POINTS,
            classification.classified_swing_count);

      SFTSStructureBreakEvent temporary_breaks[];

      const int resized =
         ArrayResize(
            temporary_breaks,
            maximum_output);

      if(resized !=
         maximum_output)
        {
         error_message =
            StringFormat(
               "Unable to allocate temporary storage for %d structural breaks.",
               maximum_output);

         result.error_message =
            error_message;

         return(false);
        }

      int break_count =
         0;

      for(int swing_index = 0;
          swing_index <
             classification.classified_swing_count;
          swing_index++)
        {
         const SFTSSwingPoint swing =
            classification.swings[swing_index];

         if(swing.type ==
            FTS_SWING_HIGH)
            result.evaluated_high_levels++;
         else if(swing.type ==
                 FTS_SWING_LOW)
            result.evaluated_low_levels++;
         else
            continue;

         if(ContainsBrokenSwing(
               temporary_breaks,
               break_count,
               swing))
            continue;

         int break_bar_index =
            -1;

         double confirmation_price =
            0.0;

         bool close_confirmed =
            false;

         bool wick_confirmed =
            false;

         if(!FindFirstBreakBar(
               bars,
               bar_count,
               swing,
               break_bar_index,
               confirmation_price,
               close_confirmed,
               wick_confirmed))
            continue;

         const ENUM_FTS_MARKET_TREND previous_trend =
            DeriveTrendBeforeSwing(
               classification.swings,
               classification.classified_swing_count,
               swing_index);

         SFTSStructureBreakEvent event;
         event.Reset();

         string event_error =
            "";

         if(!BuildBreakEvent(
               swing,
               bars[break_bar_index],
               previous_trend,
               confirmation_price,
               close_confirmed,
               wick_confirmed,
               event,
               event_error))
           {
            ArrayFree(
               temporary_breaks);

            error_message =
               StringFormat(
                  "Unable to build structural break for swing index %d: %s",
                  swing_index,
                  event_error);

            result.error_message =
               error_message;

            return(false);
           }

         if(!AppendBreak(
               temporary_breaks,
               break_count,
               event,
               event_error))
           {
            ArrayFree(
               temporary_breaks);

            error_message =
               event_error;

            result.error_message =
               error_message;

            return(false);
           }
        }

      if(break_count > 1)
        {
         SortBreaksChronologically(
            temporary_breaks,
            break_count);
        }

      if(break_count > 0)
        {
         const int output_resized =
            ArrayResize(
               result.breaks,
               break_count);

         if(output_resized !=
            break_count)
           {
            ArrayFree(
               temporary_breaks);

            error_message =
               StringFormat(
                  "Unable to allocate final storage for %d break events.",
                  break_count);

            result.error_message =
               error_message;

            return(false);
           }

         ENUM_FTS_MARKET_TREND active_trend =
            FTS_TREND_UNKNOWN;

         for(int i = 0;
             i < break_count;
             i++)
           {
            SFTSStructureBreakEvent event =
               temporary_breaks[i];

            event.previous_trend =
               active_trend;

            event.break_type =
               ClassifyBreakType(
                  active_trend,
                  event.direction);

            event.resulting_trend =
               DirectionToTrend(
                  event.direction);

            active_trend =
               event.resulting_trend;

            string event_validation_error =
               "";

            if(!FTSValidateStructureBreakEvent(
                  event,
                  event_validation_error))
              {
               ArrayFree(
                  temporary_breaks);

               ArrayFree(
                  result.breaks);

               error_message =
                  StringFormat(
                     "Chronological break event %d is invalid: %s",
                     i,
                     event_validation_error);

               result.error_message =
                  error_message;

               return(false);
              }

            result.breaks[i] =
               event;

            if(event.direction ==
               FTS_BREAK_DIRECTION_BULLISH)
              {
               result.bullish_break_count++;
              }
            else
              {
               result.bearish_break_count++;
              }

            if(event.break_type ==
               FTS_BREAK_BOS)
              {
               result.bos_count++;
              }
            else if(event.break_type ==
                    FTS_BREAK_CHOCH)
              {
               result.choch_count++;
              }
           }

         result.initial_trend =
            result.breaks[0].previous_trend;

         result.final_trend =
            result.breaks[
               break_count-1].resulting_trend;

         result.first_break_time =
            result.breaks[0].break_time;

         result.last_break_time =
            result.breaks[
               break_count-1].break_time;
        }
      else
        {
         result.initial_trend =
            classification.inferred_trend;

         result.final_trend =
            classification.inferred_trend;
        }

      ArrayFree(
         temporary_breaks);

      result.confirmed_break_count =
         break_count;

      result.succeeded =
         true;

      result.valid =
         true;

      statistics.BOS +=
         (ulong)result.bos_count;

      statistics.CHOCH +=
         (ulong)result.choch_count;

      string validation_error =
         "";

      if(!FTSValidateStructureBreakDetectionResult(
            result,
            validation_error))
        {
         result.succeeded =
            false;

         result.valid =
            false;

         result.error_message =
            validation_error;

         error_message =
            validation_error;

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return confirmation policy.                                     |
   //+------------------------------------------------------------------+
   bool UsesCloseConfirmation()
     {
      return(m_use_close_confirmation);
     }

   //+------------------------------------------------------------------+
   //| Return break tolerance in price units.                          |
   //+------------------------------------------------------------------+
   double BreakTolerancePrice()
     {
      return(m_break_tolerance_price);
     }

   //+------------------------------------------------------------------+
   //| Return configured symbol.                                       |
   //+------------------------------------------------------------------+
   string Symbol()
     {
      return(m_symbol);
     }
  };
  
  //+------------------------------------------------------------------+
//| Protected-pivot lifecycle.                                       |
//+------------------------------------------------------------------+
enum ENUM_FTS_PROTECTED_PIVOT_STATE
  {
   FTS_PROTECTED_PIVOT_NONE=0,
   FTS_PROTECTED_PIVOT_ACTIVE,
   FTS_PROTECTED_PIVOT_CONSUMED
  };

//+------------------------------------------------------------------+
//| One protected pivot with one-time consumption identity.          |
//+------------------------------------------------------------------+
struct SFTSProtectedPivot
  {
   SFTSSwingPoint point;
   ENUM_FTS_PROTECTED_PIVOT_STATE state;
   datetime activation_time;
   datetime consumption_time;
   ulong consumption_sequence;
   bool valid;

   void Reset()
     {
      point.Reset();
      state=FTS_PROTECTED_PIVOT_NONE;
      activation_time=0;
      consumption_time=0;
      consumption_sequence=0;
      valid=false;
     }

   bool IsActive() const
     {
      return(
         valid &&
         state==FTS_PROTECTED_PIVOT_ACTIVE &&
         point.valid &&
         point.confirmed);
     }

   bool IsConsumed() const
     {
      return(
         valid &&
         state==FTS_PROTECTED_PIVOT_CONSUMED &&
         consumption_time>0 &&
         consumption_sequence>0);
     }
  };

//+------------------------------------------------------------------+
//| Complete deterministic state for one structural ownership stream.|
//+------------------------------------------------------------------+
struct SFTSStructureStateMachine
  {
   ENUM_FTS_PIVOT_OWNERSHIP ownership;
   ENUM_FTS_MARKET_TREND trend;

   SFTSProtectedPivot protected_high;
   SFTSProtectedPivot protected_low;

   ulong transition_sequence;
   ulong consumed_high_count;
   ulong consumed_low_count;
   ulong bos_count;
   ulong choch_count;

   datetime last_transition_time;
   bool reconstructed;
   bool valid;

   void Reset()
     {
      ownership=FTS_PIVOT_OWNER_NONE;
      trend=FTS_TREND_UNKNOWN;
      protected_high.Reset();
      protected_low.Reset();
      transition_sequence=0;
      consumed_high_count=0;
      consumed_low_count=0;
      bos_count=0;
      choch_count=0;
      last_transition_time=0;
      reconstructed=false;
      valid=false;
     }
  };

//+------------------------------------------------------------------+
//| Validate one protected pivot.                                    |
//+------------------------------------------------------------------+
bool FTSValidateProtectedPivot(
   const SFTSProtectedPivot &pivot,
   const ENUM_FTS_PIVOT_OWNERSHIP expected_ownership,
   const ENUM_FTS_STRUCTURE_POINT_TYPE expected_type,
   string &error_message)
  {
   error_message="";

   if(!pivot.valid)
     {
      error_message="Protected pivot is not marked valid.";
      return(false);
     }

   string point_error="";
   if(!FTSValidateSwingPoint(pivot.point,point_error))
     {
      error_message="Protected pivot point is invalid: "+point_error;
      return(false);
     }

   if(pivot.point.ownership!=expected_ownership)
     {
      error_message="Protected pivot ownership is invalid.";
      return(false);
     }

   if(pivot.point.type!=expected_type)
     {
      error_message="Protected pivot side is invalid.";
      return(false);
     }

   if(pivot.activation_time<pivot.point.confirmation_time)
     {
      error_message="Protected pivot activated before confirmation.";
      return(false);
     }

   if(pivot.state==FTS_PROTECTED_PIVOT_ACTIVE)
     {
      if(pivot.consumption_time!=0 || pivot.consumption_sequence!=0)
        {
         error_message="Active protected pivot contains consumption identity.";
         return(false);
        }
     }
   else if(pivot.state==FTS_PROTECTED_PIVOT_CONSUMED)
     {
      if(pivot.consumption_time<=pivot.activation_time ||
         pivot.consumption_sequence==0)
        {
         error_message="Consumed protected pivot identity is invalid.";
         return(false);
        }
     }
   else
     {
      error_message="Protected pivot lifecycle state is invalid.";
      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate complete structure state machine.                        |
//+------------------------------------------------------------------+
bool FTSValidateStructureStateMachine(
   const SFTSStructureStateMachine &state,
   string &error_message)
  {
   error_message="";

   if(!state.valid)
     {
      error_message="Structure state machine is not marked valid.";
      return(false);
     }

   if(state.ownership!=FTS_PIVOT_OWNER_INTERNAL &&
      state.ownership!=FTS_PIVOT_OWNER_SWING)
     {
      error_message="Structure state ownership is invalid.";
      return(false);
     }

   if(state.protected_high.valid)
     {
      string high_error="";
      if(!FTSValidateProtectedPivot(
            state.protected_high,
            state.ownership,
            FTS_SWING_HIGH,
            high_error))
        {
         error_message="Protected high is invalid: "+high_error;
         return(false);
        }
     }

   if(state.protected_low.valid)
     {
      string low_error="";
      if(!FTSValidateProtectedPivot(
            state.protected_low,
            state.ownership,
            FTS_SWING_LOW,
            low_error))
        {
         error_message="Protected low is invalid: "+low_error;
         return(false);
        }
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Runtime update mode.                                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_MARKET_STRUCTURE_UPDATE_MODE
  {
   FTS_STRUCTURE_UPDATE_NONE=0,
   FTS_STRUCTURE_UPDATE_SKIPPED_NO_NEW_BAR,
   FTS_STRUCTURE_UPDATE_INCREMENTAL,
   FTS_STRUCTURE_UPDATE_RECONSTRUCTION
  };

//+------------------------------------------------------------------+
//| Closed-bar scheduler, cache validation, and restart state.        |
//+------------------------------------------------------------------+
struct SFTSMarketStructureRuntimeOptimization
  {
   datetime last_processed_closed_bar_time;
   datetime previous_processed_closed_bar_time;
   datetime last_cache_validation_time;
   datetime last_reconstruction_time;

   ulong cache_signature;
   ulong previous_cache_signature;

   ulong skipped_tick_count;
   ulong incremental_update_count;
   ulong reconstruction_count;
   ulong cache_validation_count;
   ulong cache_failure_count;

   ENUM_FTS_MARKET_STRUCTURE_UPDATE_MODE last_update_mode;

   bool reconstruction_required;
   bool cache_valid;
   bool restart_reconstructed;
   bool valid;

   void Reset()
     {
      last_processed_closed_bar_time=0;
      previous_processed_closed_bar_time=0;
      last_cache_validation_time=0;
      last_reconstruction_time=0;
      cache_signature=0;
      previous_cache_signature=0;
      skipped_tick_count=0;
      incremental_update_count=0;
      reconstruction_count=0;
      cache_validation_count=0;
      cache_failure_count=0;
      last_update_mode=FTS_STRUCTURE_UPDATE_NONE;
      reconstruction_required=true;
      cache_valid=false;
      restart_reconstructed=false;
      valid=true;
     }
  };

//+------------------------------------------------------------------+
//| Market Structure Engine state.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_MARKET_STRUCTURE_ENGINE_STATE
  {
   FTS_MARKET_STRUCTURE_ENGINE_UNCONFIGURED = 0,
   FTS_MARKET_STRUCTURE_ENGINE_CONFIGURED,
   FTS_MARKET_STRUCTURE_ENGINE_INITIALIZING,
   FTS_MARKET_STRUCTURE_ENGINE_INITIALIZED,
   FTS_MARKET_STRUCTURE_ENGINE_RUNNING,
   FTS_MARKET_STRUCTURE_ENGINE_STOPPED,
   FTS_MARKET_STRUCTURE_ENGINE_FAILED,
   FTS_MARKET_STRUCTURE_ENGINE_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Extended Market Structure Engine snapshot.                       |
//+------------------------------------------------------------------+
struct SFTSMarketStructureEngineSnapshot
  {
   string                                 symbol;
   ENUM_TIMEFRAMES                        timeframe;
   ENUM_FTS_MARKET_STRUCTURE_ENGINE_STATE state;
   ENUM_FTS_MARKET_TREND                  trend;
   ENUM_FTS_MARKET_TREND                  internal_trend;

   SFTSProtectedPivot                     protected_swing_high;
   SFTSProtectedPivot                     protected_swing_low;
   SFTSProtectedPivot                     protected_internal_high;
   SFTSProtectedPivot                     protected_internal_low;

   int                                    persistent_internal_pivot_count;
   int                                    persistent_swing_count;
   int                                    persistent_internal_break_count;
   int                                    persistent_break_count;

   int                                    latest_scan_internal_pivot_count;
   int                                    latest_scan_swing_count;
   int                                    latest_scan_break_count;

   int                                    internal_higher_high_count;
   int                                    internal_higher_low_count;
   int                                    internal_lower_high_count;
   int                                    internal_lower_low_count;
   int                                    internal_equal_high_count;
   int                                    internal_equal_low_count;

   int                                    higher_high_count;
   int                                    higher_low_count;
   int                                    lower_high_count;
   int                                    lower_low_count;
   int                                    equal_high_count;
   int                                    equal_low_count;

   int                                    bos_count;
   int                                    choch_count;

   datetime                               initialization_time;
   datetime                               last_refresh_time;
   datetime                               last_success_time;
   datetime                               last_failure_time;
   datetime                               latest_structure_time;
   datetime                               latest_internal_break_time;
   datetime                               latest_swing_break_time;
   datetime                               latest_break_time;

   ulong                                  refresh_cycle;
   ulong                                  snapshot_generation;
   ulong                                  latest_committed_event_id;
   ulong                                  latest_internal_event_id;
   ulong                                  latest_swing_event_id;

   int                                    pending_event_count;
   int                                    committed_event_count;

   SFTSCommittedStructureEvent            latest_committed_event;
   SFTSCommittedStructureEvent            latest_internal_event;
   SFTSCommittedStructureEvent            latest_swing_event;
   SFTSStructureVisualizationGeometry     latest_visualization_geometry;

   SFTSMarketStructureRuntimeOptimization runtime_optimization;

   bool                                   immutable;
   bool                                   configured;
   bool                                   initialized;
   bool                                   running;
   bool                                   operational;
   bool                                   valid;

   string                                 last_error;

   //+------------------------------------------------------------------+
   //| Reset snapshot.                                                  |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      state =
         FTS_MARKET_STRUCTURE_ENGINE_UNCONFIGURED;

      trend =
         FTS_TREND_UNKNOWN;

      internal_trend =
         FTS_TREND_UNKNOWN;

      protected_swing_high.Reset();
      protected_swing_low.Reset();
      protected_internal_high.Reset();
      protected_internal_low.Reset();

      persistent_internal_pivot_count =
         0;

      persistent_swing_count =
         0;

      persistent_internal_break_count =
         0;

      persistent_break_count =
         0;

      latest_scan_internal_pivot_count =
         0;

      latest_scan_swing_count =
         0;

      latest_scan_break_count =
         0;

      internal_higher_high_count =
         0;

      internal_higher_low_count =
         0;

      internal_lower_high_count =
         0;

      internal_lower_low_count =
         0;

      internal_equal_high_count =
         0;

      internal_equal_low_count =
         0;

      higher_high_count =
         0;

      higher_low_count =
         0;

      lower_high_count =
         0;

      lower_low_count =
         0;

      equal_high_count =
         0;

      equal_low_count =
         0;

      bos_count =
         0;

      choch_count =
         0;

      initialization_time =
         0;

      last_refresh_time =
         0;

      last_success_time =
         0;

      last_failure_time =
         0;

      latest_structure_time =
         0;

      latest_internal_break_time =
         0;

      latest_swing_break_time =
         0;

      latest_break_time =
         0;

      refresh_cycle =
         0;

      snapshot_generation =
         0;

      latest_committed_event_id =
         0;

      latest_internal_event_id =
         0;

      latest_swing_event_id =
         0;

      pending_event_count =
         0;

      committed_event_count =
         0;

      latest_committed_event.Reset();
      latest_internal_event.Reset();
      latest_swing_event.Reset();
      latest_visualization_geometry.Reset();

      runtime_optimization.Reset();

      immutable =
         false;

      configured =
         false;

      initialized =
         false;

      running =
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
//| Convert Market Structure Engine state to text.                   |
//+------------------------------------------------------------------+
string FTSMarketStructureEngineStateToString(
   const ENUM_FTS_MARKET_STRUCTURE_ENGINE_STATE state)
  {
   switch(state)
     {
      case FTS_MARKET_STRUCTURE_ENGINE_UNCONFIGURED:
         return("UNCONFIGURED");

      case FTS_MARKET_STRUCTURE_ENGINE_CONFIGURED:
         return("CONFIGURED");

      case FTS_MARKET_STRUCTURE_ENGINE_INITIALIZING:
         return("INITIALIZING");

      case FTS_MARKET_STRUCTURE_ENGINE_INITIALIZED:
         return("INITIALIZED");

      case FTS_MARKET_STRUCTURE_ENGINE_RUNNING:
         return("RUNNING");

      case FTS_MARKET_STRUCTURE_ENGINE_STOPPED:
         return("STOPPED");

      case FTS_MARKET_STRUCTURE_ENGINE_FAILED:
         return("FAILED");

      case FTS_MARKET_STRUCTURE_ENGINE_SHUTDOWN:
         return("SHUTDOWN");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Complete Market Structure Engine orchestrator.                   |
//+------------------------------------------------------------------+
class CFTSMarketStructureEngine : public CFTSModule
  {
private:

   string                        m_symbol;
   ENUM_TIMEFRAMES               m_timeframe;

   SFTSMarketStructureConfig     m_config;
   SFTSMarketStructureStatistics m_statistics;
   SFTSMarketStructureEngineSnapshot m_snapshot;

   CFTSSwingDetector             m_internal_pivot_detector;
   CFTSSwingDetector             m_swing_detector;
   CFTSStructureClassifier       m_internal_classifier;
   CFTSStructureClassifier       m_classifier;
   CFTSStructureBreakDetector    m_break_detector;

   SFTSSwingPoint                m_persistent_internal_pivots[];
   SFTSSwingPoint                m_persistent_swings[];
   SFTSStructureBreakEvent       m_persistent_internal_breaks[];
   SFTSStructureBreakEvent       m_persistent_breaks[];

   SFTSStructureStateMachine     m_internal_structure_state;
   SFTSStructureStateMachine     m_swing_structure_state;

   SFTSCommittedStructureEvent    m_pending_structure_events[];
   SFTSCommittedStructureEvent    m_committed_structure_events[];
   ulong                          m_bound_analysis_cycle_id;
   ulong                          m_bound_snapshot_generation;
   ulong                          m_next_structure_event_id;
   bool                           m_reconstruction_event_mode;

   CFTSRuntimeContext           *m_runtime_context;
   CFTSMarketDataEngine         *m_market_data_engine;
   CFTSIndicatorEngine          *m_indicator_engine;
   CFTSTimeframeEngine          *m_timeframe_engine;
   CFTSLogger                   *m_logger;
   CFTSErrorHandler             *m_error_handler;
   CFTSPerformanceMonitor       *m_performance_monitor;
   CFTSEventBus                 *m_event_bus;

   ENUM_FTS_MARKET_STRUCTURE_ENGINE_STATE m_state;
   ENUM_FTS_MARKET_TREND                  m_current_trend;

   int                            m_timeframe_context_index;

   int                            m_latest_scan_internal_pivot_count;
   int                            m_latest_scan_swing_count;
   int                            m_latest_scan_break_count;

   ulong                          m_refresh_cycle;

   SFTSMarketStructureRuntimeOptimization m_runtime_optimization;

   datetime                       m_initialization_time;
   datetime                       m_last_refresh_time;
   datetime                       m_last_success_time;
   datetime                       m_last_failure_time;

   string                         m_last_error;

   bool                           m_configured;
   bool                           m_initialized;
   bool                           m_running;

   //+------------------------------------------------------------------+
   //| Return usable current time.                                     |
   //+------------------------------------------------------------------+
   datetime SafeCurrentTime()
     {
      datetime current_time =
         TimeCurrent();

      if(current_time <= 0)
         current_time =
            TimeLocal();

      return(current_time);
     }

   //+------------------------------------------------------------------+
   //| Return current symbol tick size.                                |
   //+------------------------------------------------------------------+
   double SymbolTickSize()
     {
      double tick_size =
         0.0;

      ResetLastError();

      if(!SymbolInfoDouble(
            m_symbol,
            SYMBOL_TRADE_TICK_SIZE,
            tick_size))
        {
         tick_size =
            0.0;
        }

      if(!MathIsValidNumber(
            tick_size) ||
         tick_size <= 0.0)
        {
         ResetLastError();

         if(!SymbolInfoDouble(
               m_symbol,
               SYMBOL_POINT,
               tick_size))
            return(0.0);
        }

      return(tick_size);
     }

   //+------------------------------------------------------------------+
   //| Return structural price-comparison tolerance.                   |
   //+------------------------------------------------------------------+
   double PriceTolerance()
     {
      const double tick_size =
         SymbolTickSize();

      if(tick_size <= 0.0)
         return(0.0);

      return(
         tick_size*
         (double)MathMax(
            m_config.equal_point_tolerance,
            0));
     }

   //+------------------------------------------------------------------+
   //| Record one failure.                                             |
   //+------------------------------------------------------------------+
   bool RecordFailure(
      const string operation,
      const string error_message)
     {
      m_last_failure_time =
         SafeCurrentTime();

      m_last_error =
         error_message;

      m_state =
         FTS_MARKET_STRUCTURE_ENGINE_FAILED;

      if(m_logger != NULL)
        {
         m_logger.Error(
            FTS_CATEGORY_GENERAL,
            "MarketStructureEngine",
            StringFormat(
               "%s failed: %s",
               operation,
               error_message),
            GetLastError());
        }

      UpdateSnapshot();

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Record performance observation.                                |
   //+------------------------------------------------------------------+
   void RecordPerformance(
      const string metric_name,
      const ulong  started_at,
      const bool   succeeded)
     {
      if(m_performance_monitor == NULL)
         return;

      const ulong elapsed =
         GetMicrosecondCount()-
         started_at;

      m_performance_monitor.Record(
         metric_name,
         elapsed,
         succeeded);
     }

   //+------------------------------------------------------------------+
   //| Publish one custom structure event.                             |
   //+------------------------------------------------------------------+
   bool PublishStructureEvent(
      const string          event_code,
      const datetime        event_time,
      const double          price,
      const long            integer_value,
      const string          details)
     {
      if(!m_config.publish_events ||
         m_event_bus == NULL)
         return(true);

      SFTSEvent event;
      event.Reset();

      event.type =
         FTS_EVENT_CUSTOM;

      event.priority =
         FTS_EVENT_PRIORITY_NORMAL;

      event.dispatch_mode =
         FTS_EVENT_DISPATCH_SYNCHRONOUS;

      event.source =
         "MarketStructureEngine";

      event.symbol =
         m_symbol;

      event.timeframe =
         m_timeframe;

      event.datetime_value_1 =
         event_time;

      event.double_value_1 =
         price;

      event.integer_value_1 =
         integer_value;

      event.integer_value_2 =
         (long)m_refresh_cycle;

      event.text_value_1 =
         event_code;

      event.text_value_2 =
         details;

      string publish_error =
         "";

      const bool published =
         m_event_bus.Publish(
            event,
            publish_error);

      if(!published &&
         m_logger != NULL)
        {
         m_logger.Warn(
            FTS_CATEGORY_GENERAL,
            "MarketStructureEngine",
            StringFormat(
               "Structure event publication failed: code=%s error=%s",
               event_code,
               publish_error));
        }

      return(published);
     }

   //+------------------------------------------------------------------+
   //| Validate all configured dependencies.                           |
   //+------------------------------------------------------------------+
   bool ValidateDependencies(
      string &error_message)
     {
      error_message =
         "";

      if(m_runtime_context == NULL)
        {
         error_message =
            "Runtime Context dependency is required.";

         return(false);
        }

      if(m_market_data_engine == NULL)
        {
         error_message =
            "Market Data Engine dependency is required.";

         return(false);
        }

      if(m_indicator_engine == NULL)
        {
         error_message =
            "Indicator Engine dependency is required.";

         return(false);
        }

      if(m_timeframe_engine == NULL)
        {
         error_message =
            "Timeframe Engine dependency is required.";

         return(false);
        }

      if(!m_runtime_context.IsInitialized())
        {
         error_message =
            "Runtime Context is not initialized.";

         return(false);
        }

      if(!m_market_data_engine.IsInitialized())
        {
         error_message =
            "Market Data Engine is not initialized.";

         return(false);
        }

      if(!m_indicator_engine.IsInitialized())
        {
         error_message =
            "Indicator Engine is not initialized.";

         return(false);
        }

      if(!m_timeframe_engine.IsInitialized())
        {
         error_message =
            "Timeframe Engine is not initialized.";

         return(false);
        }

      if(!m_timeframe_engine.IsRunning())
        {
         error_message =
            "Timeframe Engine is not running.";

         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether one internal pivot already exists.               |
   //+------------------------------------------------------------------+
   bool ContainsPersistentInternalPivot(
      const SFTSSwingPoint &point)
     {
      const double tolerance=PriceTolerance();

      for(int i=0;
          i<ArraySize(m_persistent_internal_pivots);
          i++)
        {
         if(m_persistent_internal_pivots[i].time!=point.time ||
            m_persistent_internal_pivots[i].type!=point.type)
            continue;

         if(MathAbs(
               m_persistent_internal_pivots[i].price-point.price)<=
            tolerance)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Count one committed internal structural classification.         |
   //+------------------------------------------------------------------+
   void CountCommittedInternalClassification(
      const ENUM_FTS_STRUCTURE_CLASSIFICATION classification)
     {
      switch(classification)
        {
         case FTS_STRUCTURE_HH:
            m_statistics.internal_HH++;
            return;

         case FTS_STRUCTURE_HL:
            m_statistics.internal_HL++;
            return;

         case FTS_STRUCTURE_LH:
            m_statistics.internal_LH++;
            return;

         case FTS_STRUCTURE_LL:
            m_statistics.internal_LL++;
            return;

         case FTS_STRUCTURE_EQUAL_HIGH:
            m_statistics.internal_equal_highs++;
            return;

         case FTS_STRUCTURE_EQUAL_LOW:
            m_statistics.internal_equal_lows++;
            return;

         default:
            return;
        }
     }

   //+------------------------------------------------------------------+
   //| Publish equal-point handoff for the Liquidity Engine.            |
   //| Market Structure detects/classifies; Liquidity owns pools/zones. |
   //+------------------------------------------------------------------+
   bool PublishLiquidityEqualityHandoff(
      const SFTSSwingPoint &point)
     {
      if(point.classification!=FTS_STRUCTURE_EQUAL_HIGH &&
         point.classification!=FTS_STRUCTURE_EQUAL_LOW)
         return(true);

      const string event_code=
         point.classification==FTS_STRUCTURE_EQUAL_HIGH ?
         "MARKET_STRUCTURE_EQUAL_HIGH_CONFIRMED" :
         "MARKET_STRUCTURE_EQUAL_LOW_CONFIRMED";

      const long ownership_and_type=
         ((long)point.ownership*100L)+(long)point.type;

      return(
         PublishStructureEvent(
            event_code,
            point.time,
            point.price,
            ownership_and_type,
            FTSSwingPointToString(point)));
     }

   //+------------------------------------------------------------------+
   //| Commit one confirmed no-repaint internal pivot.                 |
   //+------------------------------------------------------------------+
   bool CommitInternalPivot(
      const SFTSSwingPoint &point,
      string               &error_message)
     {
      error_message="";

      if(point.ownership!=FTS_PIVOT_OWNER_INTERNAL)
        {
         error_message="Internal pivot has incorrect ownership.";
         return(false);
        }

      if(ContainsPersistentInternalPivot(point))
         return(true);

      const int current_count=
         ArraySize(m_persistent_internal_pivots);

      if(current_count>=FTS_MAX_STRUCTURE_POINTS)
        {
         error_message="Persistent internal-pivot capacity has been reached.";
         return(false);
        }

      if(ArrayResize(
            m_persistent_internal_pivots,
            current_count+1)!=current_count+1)
        {
         error_message="Unable to expand persistent internal-pivot storage.";
         return(false);
        }

      m_persistent_internal_pivots[current_count]=point;
      m_statistics.internal_pivots_found++;
      CountCommittedInternalClassification(point.classification);

      if(!PublishStructureEvent(
            "MARKET_STRUCTURE_INTERNAL_PIVOT",
            point.time,
            point.price,
            (long)point.classification,
            FTSSwingPointToString(point)))
         return(false);

      if(!PublishLiquidityEqualityHandoff(point))
         return(false);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether one swing already exists persistently.           |
   //+------------------------------------------------------------------+
   bool ContainsPersistentSwing(
      const SFTSSwingPoint &point)
     {
      const double tolerance =
         PriceTolerance();

      const int count =
         ArraySize(
            m_persistent_swings);

      for(int i = 0;
          i < count;
          i++)
        {
         if(m_persistent_swings[i].time !=
            point.time)
            continue;

         if(m_persistent_swings[i].type !=
            point.type)
            continue;

         if(MathAbs(
               m_persistent_swings[i].price-
               point.price) <=
            tolerance)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Return whether one break already exists persistently.           |
   //+------------------------------------------------------------------+
   bool ContainsPersistentBreak(
      const SFTSStructureBreakEvent &event)
     {
      const double tolerance =
         PriceTolerance();

      const int count =
         ArraySize(
            m_persistent_breaks);

      for(int i = 0;
          i < count;
          i++)
        {
         if(m_persistent_breaks[i].break_time !=
            event.break_time)
            continue;

         if(m_persistent_breaks[i].break_type !=
            event.break_type)
            continue;

         if(m_persistent_breaks[i].direction !=
            event.direction)
            continue;

         if(m_persistent_breaks[i].broken_swing.time !=
            event.broken_swing.time)
            continue;

         if(m_persistent_breaks[i].broken_swing.type !=
            event.broken_swing.type)
            continue;

         if(MathAbs(
               m_persistent_breaks[i].broken_level-
               event.broken_level) <=
            tolerance)
            return(true);
        }

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Increment cumulative classification statistics.                |
   //+------------------------------------------------------------------+
   void CountCommittedClassification(
      const ENUM_FTS_STRUCTURE_CLASSIFICATION classification)
     {
      switch(classification)
        {
         case FTS_STRUCTURE_HH:
            m_statistics.HH++;
            return;

         case FTS_STRUCTURE_HL:
            m_statistics.HL++;
            return;

         case FTS_STRUCTURE_LH:
            m_statistics.LH++;
            return;

         case FTS_STRUCTURE_LL:
            m_statistics.LL++;
            return;

         case FTS_STRUCTURE_EQUAL_HIGH:
            m_statistics.equal_highs++;
            return;

         case FTS_STRUCTURE_EQUAL_LOW:
            m_statistics.equal_lows++;
            return;

         default:
            return;
        }
     }

   //+------------------------------------------------------------------+
   //| Append one new persistent swing.                                |
   //+------------------------------------------------------------------+
   bool CommitSwing(
      const SFTSSwingPoint &point,
      string               &error_message)
     {
      error_message =
         "";

      if(point.ownership!=FTS_PIVOT_OWNER_SWING)
        {
         error_message="Swing pivot has incorrect ownership.";
         return(false);
        }

      if(ContainsPersistentSwing(
            point))
         return(true);

      const int current_count =
         ArraySize(
            m_persistent_swings);

      if(current_count >=
          FTS_MAX_STRUCTURE_POINTS)
        {
         error_message =
             "Persistent swing capacity has been reached.";

         return(false);
        }

      const int resized =
         ArrayResize(
            m_persistent_swings,
            current_count+1);

      if(resized !=
         current_count+1)
        {
         error_message =
            "Unable to expand persistent swing storage.";

         return(false);
        }

      m_persistent_swings[current_count] =
         point;

      m_statistics.swings_found++;
      m_statistics.swing_pivots_found++;

      if(point.type ==
         FTS_SWING_HIGH)
         m_statistics.highs_found++;
      else if(point.type ==
              FTS_SWING_LOW)
         m_statistics.lows_found++;

      CountCommittedClassification(
         point.classification);

      if(m_config.log_structure &&
         m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_GENERAL,
            "MarketStructureEngine",
            StringFormat(
               "Committed structure point: %s",
               FTSSwingPointToString(
                  point)));
        }

      if(!PublishStructureEvent(
            "MARKET_STRUCTURE_SWING",
            point.time,
            point.price,
            (long)point.classification,
            FTSSwingPointToString(
               point)))
         return(false);

      if(!PublishLiquidityEqualityHandoff(point))
         return(false);

      return(true);
     }


   //+------------------------------------------------------------------+
   //| Queue BOS/CHoCH for closed-bar atomic commit.                    |
   //+------------------------------------------------------------------+
   bool QueuePendingStructureEvent(
      const SFTSStructureBreakEvent &event,
      string &error_message)
     {
      error_message="";

      if(m_bound_analysis_cycle_id==0 ||
         m_bound_snapshot_generation==0)
        {
         error_message=
            "Market Structure Engine has no bound closed-bar cycle.";
         return(false);
        }

      const string fingerprint=
         FTSBuildStructureEventFingerprint(
            m_symbol,
            m_timeframe,
            event);

      for(int index=0;
          index<ArraySize(m_pending_structure_events);
          index++)
        {
         if(m_pending_structure_events[index].fingerprint==
            fingerprint)
            return(true);
        }

      for(int index=0;
          index<ArraySize(m_committed_structure_events);
          index++)
        {
         if(m_committed_structure_events[index].fingerprint==
            fingerprint)
            return(true);
        }

      const int new_size=
         ArraySize(m_pending_structure_events)+1;

      if(ArrayResize(
            m_pending_structure_events,
            new_size)!=new_size)
        {
         error_message=
            "Unable to allocate pending structure-event storage.";
         return(false);
        }

      if(m_next_structure_event_id==0)
         m_next_structure_event_id=1;

      SFTSCommittedStructureEvent pending;
      pending.Reset();
      pending.event_id=m_next_structure_event_id++;
      pending.analysis_cycle_id=m_bound_analysis_cycle_id;
      pending.snapshot_generation=m_bound_snapshot_generation;
      pending.symbol=m_symbol;
      pending.timeframe=m_timeframe;
      pending.break_type=event.break_type;
      pending.direction=event.direction;
      pending.ownership=event.ownership;
      pending.source_bar_time=event.broken_swing.time;
      pending.confirmation_bar_time=event.break_time;
      pending.broken_level=event.broken_level;
      pending.confirmation_price=event.confirmation_price;
      pending.geometry=event.geometry;
      pending.fingerprint=fingerprint;
      pending.state=FTS_STRUCTURE_EVENT_STATE_PENDING_COMMIT;
      pending.historical_reconstruction=m_reconstruction_event_mode;
      pending.immutable=true;
      pending.break_event=event;
      pending.message="Structure event is pending closed-bar commit.";
      pending.valid=true;
      pending.publication_payload=BuildCommittedEventPayload(pending);

      string validation_error="";
      if(!pending.Validate(validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      m_pending_structure_events[new_size-1]=pending;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Append one new persistent break.                                |
   //+------------------------------------------------------------------+
   bool CommitBreak(
      const SFTSStructureBreakEvent &event,
      string                       &error_message)
     {
      error_message =
         "";

      if(ContainsPersistentBreak(
            event))
         return(true);

      const int current_count =
         ArraySize(
            m_persistent_breaks);

      if(current_count >=
          FTS_MAX_STRUCTURE_POINTS)
        {
         error_message =
             "Persistent structure-break capacity has been reached.";

         return(false);
        }

      const int resized =
         ArrayResize(
            m_persistent_breaks,
            current_count+1);

      if(resized !=
         current_count+1)
        {
         error_message =
            "Unable to expand persistent break storage.";

         return(false);
        }

      // Discovery Item D12 (docs/institutional-roadmap/00-MASTER-ROADMAP.md): source-level fix.
      // Swing-point confirmation (FTS_DEFAULT_SWING_STRENGTH = 50 bars, ~4h10m on M5) means a break can
      // be *discovered* (and thus committed here) long after break_times that were discovered sooner --
      // proven empirically: event_id=74 (break_time 2026.01.30 22:55) was committed before event_id=75
      // (break_time 2026.01.26 15:05, four days earlier). An unconditional end-of-array append therefore
      // does not keep m_persistent_breaks[] in break_time order, which every reader of this array
      // (CopyBreaks() and its four downstream consumers fixed this session, GetLatestBreak(), and
      // UpdateSnapshot()'s latest_swing_break_time) already assumes. Insert at the correct sorted
      // position instead -- discovery/commit order (and therefore event_id assignment in
      // QueuePendingStructureEvent() below) is unchanged; only this array's position is corrected.
      int insert_index=current_count;

      while(insert_index>0 &&
            m_persistent_breaks[insert_index-1].break_time>
               event.break_time)
        {
         m_persistent_breaks[insert_index]=
            m_persistent_breaks[insert_index-1];

         insert_index--;
        }

      m_persistent_breaks[insert_index] =
         event;

      if(event.break_type ==
         FTS_BREAK_BOS)
         m_statistics.BOS++;
      else if(event.break_type ==
              FTS_BREAK_CHOCH)
         m_statistics.CHOCH++;

      m_current_trend =
         event.resulting_trend;

      if(m_config.log_structure &&
         m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_GENERAL,
            "MarketStructureEngine",
            StringFormat(
               "Committed structure break: %s",
               FTSStructureBreakEventToString(
                  event)));
        }

      string queue_error="";

      if(!QueuePendingStructureEvent(
            event,
            queue_error))
        {
         error_message=
            "Unable to queue committed structure event: "+
            queue_error;
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Commit newly discovered internal pivots without repainting.     |
   //+------------------------------------------------------------------+
   bool CommitInternalAnalysis(
      const SFTSStructureClassificationResult &internal_result,
      string                                  &error_message)
     {
      error_message="";

      for(int i=0;
          i<internal_result.classified_swing_count;
          i++)
        {
         if(ContainsPersistentInternalPivot(
               internal_result.swings[i]))
            continue;

         string commit_error="";
         if(!CommitInternalPivot(
               internal_result.swings[i],
               commit_error))
           {
            error_message=StringFormat(
               "Unable to commit internal pivot %d: %s",
               i,
               commit_error);
            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Commit internal state-machine breaks separately.                |
   //+------------------------------------------------------------------+
   bool CommitInternalBreaks(
      const SFTSStructureBreakDetectionResult &breaks,
      string &error_message)
     {
      error_message="";

      for(int i=0;
          i<breaks.confirmed_break_count;
          i++)
        {
         const SFTSStructureBreakEvent event=breaks.breaks[i];

         bool duplicate=false;
         for(int j=0;
             j<ArraySize(m_persistent_internal_breaks);
             j++)
           {
            if(m_persistent_internal_breaks[j].break_time==event.break_time &&
               m_persistent_internal_breaks[j].broken_swing.time==
               event.broken_swing.time &&
               m_persistent_internal_breaks[j].direction==event.direction)
              {
               duplicate=true;
               break;
              }
           }

         if(duplicate)
            continue;

         const int new_size=ArraySize(m_persistent_internal_breaks)+1;
         if(new_size>FTS_MAX_STRUCTURE_POINTS ||
            ArrayResize(m_persistent_internal_breaks,new_size)!=new_size)
           {
            error_message="Unable to allocate persistent internal-break storage.";
            return(false);
           }

         m_persistent_internal_breaks[new_size-1]=event;

         string queue_error="";
         if(!QueuePendingStructureEvent(event,queue_error))
           {
            error_message="Unable to queue internal structure event: "+queue_error;
            return(false);
           }
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Commit newly discovered structures without double-counting.     |
   //+------------------------------------------------------------------+
   bool CommitAnalysis(
      const SFTSStructureClassificationResult &classification,
      const SFTSStructureBreakDetectionResult &breaks,
      string                                  &error_message)
     {
      error_message =
         "";

      for(int i = 0;
          i <
             classification.classified_swing_count;
          i++)
        {
         if(ContainsPersistentSwing(
               classification.swings[i]))
            continue;

         string commit_error =
            "";

         if(!CommitSwing(
               classification.swings[i],
               commit_error))
           {
            error_message =
               StringFormat(
                  "Unable to commit swing %d: %s",
                  i,
                  commit_error);

            return(false);
           }
        }

      for(int i = 0;
          i <
             breaks.confirmed_break_count;
          i++)
        {
         if(ContainsPersistentBreak(
               breaks.breaks[i]))
            continue;

         string commit_error =
            "";

         if(!CommitBreak(
               breaks.breaks[i],
               commit_error))
           {
            error_message =
               StringFormat(
                  "Unable to commit break %d: %s",
                  i,
                  commit_error);

            return(false);
           }
        }

      if(breaks.confirmed_break_count == 0)
         m_current_trend =
            classification.inferred_trend;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize one active protected pivot.                         |
   //+------------------------------------------------------------------+
   void ActivateProtectedPivot(
      const SFTSSwingPoint &point,
      SFTSProtectedPivot &protected_pivot)
     {
      protected_pivot.Reset();
      protected_pivot.point=point;
      protected_pivot.state=FTS_PROTECTED_PIVOT_ACTIVE;
      protected_pivot.activation_time=point.confirmation_time;
      protected_pivot.valid=true;
     }

   //+------------------------------------------------------------------+
   //| Consume one protected pivot exactly once.                       |
   //+------------------------------------------------------------------+
   bool ConsumeProtectedPivot(
      SFTSProtectedPivot &protected_pivot,
      const datetime consumption_time,
      SFTSStructureStateMachine &state,
      string &error_message)
     {
      error_message="";

      if(!protected_pivot.IsActive())
        {
         error_message="Protected pivot is not active.";
         return(false);
        }

      if(consumption_time<=protected_pivot.activation_time)
        {
         error_message="Protected pivot consumption time is invalid.";
         return(false);
        }

      state.transition_sequence++;
      protected_pivot.state=FTS_PROTECTED_PIVOT_CONSUMED;
      protected_pivot.consumption_time=consumption_time;
      protected_pivot.consumption_sequence=state.transition_sequence;

      if(protected_pivot.point.type==FTS_SWING_HIGH)
         state.consumed_high_count++;
      else
         state.consumed_low_count++;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Add one confirmed pivot to the active state.                    |
   //+------------------------------------------------------------------+
   void ApplyConfirmedPivotToState(
      const SFTSSwingPoint &point,
      SFTSStructureStateMachine &state)
     {
      if(!point.valid ||
         !point.confirmed ||
         point.ownership!=state.ownership)
         return;

      if(point.type==FTS_SWING_HIGH)
        {
         ActivateProtectedPivot(point,state.protected_high);
        }
      else if(point.type==FTS_SWING_LOW)
        {
         ActivateProtectedPivot(point,state.protected_low);
        }
     }

   //+------------------------------------------------------------------+
   //| Classify one directional transition as BOS or CHoCH.           |
   //+------------------------------------------------------------------+
   ENUM_FTS_BREAK_TYPE TransitionBreakType(
      const ENUM_FTS_MARKET_TREND previous_trend,
      const ENUM_FTS_BREAK_DIRECTION direction)
     {
      if(previous_trend==FTS_TREND_BULLISH)
         return(
            direction==FTS_BREAK_DIRECTION_BULLISH ?
            FTS_BREAK_BOS :
            FTS_BREAK_CHOCH);

      if(previous_trend==FTS_TREND_BEARISH)
         return(
            direction==FTS_BREAK_DIRECTION_BEARISH ?
            FTS_BREAK_BOS :
            FTS_BREAK_CHOCH);

      return(FTS_BREAK_BOS);
     }

   //+------------------------------------------------------------------+
   //| Append one state-machine break event.                           |
   //+------------------------------------------------------------------+
   bool AppendStateMachineBreak(
      SFTSStructureBreakDetectionResult &result,
      const SFTSStructureBreakEvent &event,
      string &error_message)
     {
      error_message="";

      const int current_count=ArraySize(result.breaks);

      if(current_count>=FTS_MAX_STRUCTURE_POINTS)
        {
         error_message="State-machine break capacity has been reached.";
         return(false);
        }

      if(ArrayResize(result.breaks,current_count+1)!=current_count+1)
        {
         error_message="Unable to allocate state-machine break storage.";
         return(false);
        }

      result.breaks[current_count]=event;
      result.confirmed_break_count=current_count+1;

      if(event.direction==FTS_BREAK_DIRECTION_BULLISH)
         result.bullish_break_count++;
      else
         result.bearish_break_count++;

      if(event.break_type==FTS_BREAK_BOS)
         result.bos_count++;
      else
         result.choch_count++;

      if(current_count==0)
         result.first_break_time=event.break_time;

      result.last_break_time=event.break_time;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Build immutable short-line geometry for BOS/CHoCH.              |
   //+------------------------------------------------------------------+
   bool BuildStructureVisualizationGeometry(
      const SFTSProtectedPivot &protected_pivot,
      const SFTSTimeframeBar &bar,
      const ENUM_FTS_BREAK_TYPE break_type,
      const ENUM_FTS_BREAK_DIRECTION direction,
      SFTSStructureVisualizationGeometry &geometry,
      string &error_message)
     {
      geometry.Reset();
      error_message="";

      geometry.geometry_type=
         break_type==FTS_BREAK_BOS ?
         FTS_STRUCTURE_GEOMETRY_BOS_LINE :
         FTS_STRUCTURE_GEOMETRY_CHOCH_LINE;

      geometry.direction=direction;
      geometry.ownership=protected_pivot.point.ownership;
      geometry.anchor_time_1=protected_pivot.point.time;
      geometry.anchor_time_2=bar.open_time;
      geometry.anchor_price_1=protected_pivot.point.price;
      geometry.anchor_price_2=protected_pivot.point.price;
      geometry.label_price=protected_pivot.point.price;
      geometry.label_text=
         break_type==FTS_BREAK_BOS ? "BOS" : "CHoCH";

      geometry.object_key=
         StringFormat(
            "FTS_MS_%s_%d_%d_%I64d_%I64d",
            geometry.label_text,
            (int)geometry.ownership,
            (int)geometry.direction,
            (long)geometry.anchor_time_1,
            (long)geometry.anchor_time_2);

      geometry.horizontal=true;
      geometry.extend_right=false;
      geometry.immutable=true;
      geometry.valid=true;

      return(geometry.Validate(error_message));
     }

   //+------------------------------------------------------------------+
   //| Serialize one immutable committed event for Event Bus.          |
   //+------------------------------------------------------------------+
   string BuildCommittedEventPayload(
      const SFTSCommittedStructureEvent &event)
     {
      return(
         StringFormat(
            "event_id=%I64u cycle=%I64u generation=%I64u symbol=%s "
            "timeframe=%d type=%d direction=%d ownership=%d "
            "source_time=%I64d confirmation_time=%I64d "
            "broken_level=%.10f confirmation_price=%.10f "
            "historical=%s fingerprint=%s %s",
            event.event_id,
            event.analysis_cycle_id,
            event.snapshot_generation,
            event.symbol,
            (int)event.timeframe,
            (int)event.break_type,
            (int)event.direction,
            (int)event.ownership,
            (long)event.source_bar_time,
            (long)event.confirmation_bar_time,
            event.broken_level,
            event.confirmation_price,
            event.historical_reconstruction ? "true" : "false",
            event.fingerprint,
            FTSStructureGeometryToString(event.geometry)));
     }

   //+------------------------------------------------------------------+
   //| Build a break event from one consumed protected pivot.          |
   //+------------------------------------------------------------------+
   bool BuildStateMachineBreakEvent(
      const SFTSProtectedPivot &protected_pivot,
      const SFTSTimeframeBar &bar,
      const ENUM_FTS_BREAK_DIRECTION direction,
      const ENUM_FTS_MARKET_TREND previous_trend,
      const double confirmation_price,
      SFTSStructureBreakEvent &event,
      string &error_message)
     {
      event.Reset();
      error_message="";

      event.symbol=m_symbol;
      event.timeframe=m_timeframe;
      event.break_type=TransitionBreakType(previous_trend,direction);
      event.direction=direction;
      event.ownership=protected_pivot.point.ownership;
      event.previous_trend=previous_trend;
      event.resulting_trend=
         direction==FTS_BREAK_DIRECTION_BULLISH ?
         FTS_TREND_BULLISH :
         FTS_TREND_BEARISH;
      event.broken_swing=protected_pivot.point;
      event.break_time=bar.open_time;
      event.break_bar_shift=bar.shift;
      event.broken_level=protected_pivot.point.price;
      event.confirmation_price=confirmation_price;
      event.penetration_distance=
         direction==FTS_BREAK_DIRECTION_BULLISH ?
         confirmation_price-event.broken_level :
         event.broken_level-confirmation_price;

      if(!BuildStructureVisualizationGeometry(
            protected_pivot,
            bar,
            event.break_type,
            direction,
            event.geometry,
            error_message))
        {
         event.Reset();
         return(false);
        }

      event.close_confirmed=true;
      event.wick_confirmed=
         direction==FTS_BREAK_DIRECTION_BULLISH ?
         bar.high>event.broken_level :
         bar.low<event.broken_level;
      event.confirmed=true;
      event.valid=true;

      if(!FTSValidateStructureBreakEvent(event,error_message))
        {
         event.Reset();
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Run deterministic protected-pivot state reconstruction.         |
   //| Bars are newest-first; pivots are chronological.                |
   //+------------------------------------------------------------------+
   bool RunStructureStateMachine(
      const SFTSTimeframeBar &bars[],
      const int bar_count,
      const SFTSStructureClassificationResult &classification,
      const ENUM_FTS_PIVOT_OWNERSHIP ownership,
      SFTSStructureStateMachine &state,
      SFTSStructureBreakDetectionResult &result,
      string &error_message)
     {
      state.Reset();
      state.ownership=ownership;
      state.reconstructed=true;
      state.valid=true;

      result.Reset();
      result.symbol=m_symbol;
      result.timeframe=m_timeframe;
      result.input_bar_count=bar_count;
      result.input_swing_count=classification.classified_swing_count;
      result.tick_size=SymbolTickSize();
      result.break_tolerance_price=PriceTolerance();
      result.close_confirmation_used=true;
      result.input_valid=true;
      result.initial_trend=FTS_TREND_UNKNOWN;
      result.final_trend=FTS_TREND_UNKNOWN;
      result.scan_time=SafeCurrentTime();

      error_message="";

      if(bar_count<=0 ||
         classification.classified_swing_count<=0)
        {
         error_message="State machine received empty bars or pivots.";
         result.error_message=error_message;
         return(false);
        }

      int next_pivot_index=0;

      // Reconstruct from oldest closed bar toward newest.
      for(int bar_index=bar_count-1;
          bar_index>=0;
          bar_index--)
        {
         const SFTSTimeframeBar bar=bars[bar_index];

         // A pivot becomes usable only at its confirmation bar.
         while(next_pivot_index<classification.classified_swing_count &&
               classification.swings[next_pivot_index].confirmation_time<=
               bar.open_time)
           {
            const SFTSSwingPoint point=
               classification.swings[next_pivot_index];

            if(point.ownership==ownership)
               ApplyConfirmedPivotToState(point,state);

            next_pivot_index++;
           }

         const double tolerance=PriceTolerance();

         bool bullish_break=false;
         bool bearish_break=false;
         double bullish_penetration=0.0;
         double bearish_penetration=0.0;

         if(state.protected_high.IsActive() &&
            bar.open_time>state.protected_high.activation_time &&
            bar.close>state.protected_high.point.price+tolerance)
           {
            bullish_break=true;
            bullish_penetration=
               bar.close-state.protected_high.point.price;
           }

         if(state.protected_low.IsActive() &&
            bar.open_time>state.protected_low.activation_time &&
            bar.close<state.protected_low.point.price-tolerance)
           {
            bearish_break=true;
            bearish_penetration=
               state.protected_low.point.price-bar.close;
           }

         if(!bullish_break && !bearish_break)
            continue;

         ENUM_FTS_BREAK_DIRECTION selected_direction=
            FTS_BREAK_DIRECTION_NONE;

         if(bullish_break && bearish_break)
           {
            if(bullish_penetration>bearish_penetration)
               selected_direction=FTS_BREAK_DIRECTION_BULLISH;
            else if(bearish_penetration>bullish_penetration)
               selected_direction=FTS_BREAK_DIRECTION_BEARISH;
            else
               selected_direction=
                  bar.close>=bar.open ?
                  FTS_BREAK_DIRECTION_BULLISH :
                  FTS_BREAK_DIRECTION_BEARISH;
           }
         else
           {
            selected_direction=
               bullish_break ?
               FTS_BREAK_DIRECTION_BULLISH :
               FTS_BREAK_DIRECTION_BEARISH;
           }

         SFTSProtectedPivot consumed_snapshot;
         consumed_snapshot.Reset();

         if(selected_direction==FTS_BREAK_DIRECTION_BULLISH)
           {
            consumed_snapshot=state.protected_high;

            if(!ConsumeProtectedPivot(
                  state.protected_high,
                  bar.open_time,
                  state,
                  error_message))
              {
               result.error_message=error_message;
               return(false);
              }
           }
         else
           {
            consumed_snapshot=state.protected_low;

            if(!ConsumeProtectedPivot(
                  state.protected_low,
                  bar.open_time,
                  state,
                  error_message))
              {
               result.error_message=error_message;
               return(false);
              }
           }

         const ENUM_FTS_MARKET_TREND previous_trend=state.trend;

         SFTSStructureBreakEvent event;
         event.Reset();

         if(!BuildStateMachineBreakEvent(
               consumed_snapshot,
               bar,
               selected_direction,
               previous_trend,
               bar.close,
               event,
               error_message))
           {
            result.error_message=error_message;
            return(false);
           }

         if(!AppendStateMachineBreak(
               result,
               event,
               error_message))
           {
            result.error_message=error_message;
            return(false);
           }

         state.trend=event.resulting_trend;
         state.last_transition_time=event.break_time;

         if(event.break_type==FTS_BREAK_BOS)
            state.bos_count++;
         else
            state.choch_count++;
        }

      result.final_trend=state.trend;
      result.succeeded=true;
      result.valid=true;

      string state_error="";
      if(!FTSValidateStructureStateMachine(state,state_error))
        {
         result.succeeded=false;
         result.valid=false;
         result.error_message=state_error;
         error_message=state_error;
         return(false);
        }

      string result_error="";
      if(!FTSValidateStructureBreakDetectionResult(result,result_error))
        {
         result.succeeded=false;
         result.valid=false;
         result.error_message=result_error;
         error_message=result_error;
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stable cache signature for the newest closed bars.              |
   //+------------------------------------------------------------------+
   ulong BuildCacheSignature(
      const SFTSTimeframeBar &bars[],
      const int bar_count)
     {
      ulong signature=1469598103934665603;
      const int count=MathMin(bar_count,8);
      double tick_size=SymbolTickSize();

      if(tick_size<=0.0)
         tick_size=0.00000001;

      for(int index=0; index<count; index++)
        {
         signature^=(ulong)bars[index].open_time;
         signature*=1099511628211;
         signature^=(ulong)bars[index].shift;
         signature*=1099511628211;
         signature^=(ulong)MathRound(bars[index].open/tick_size);
         signature*=1099511628211;
         signature^=(ulong)MathRound(bars[index].high/tick_size);
         signature*=1099511628211;
         signature^=(ulong)MathRound(bars[index].low/tick_size);
         signature*=1099511628211;
         signature^=(ulong)MathRound(bars[index].close/tick_size);
         signature*=1099511628211;
        }

      return(signature);
     }

   //+------------------------------------------------------------------+
   //| Validate closed-bar cache ordering, values, and identity.       |
   //+------------------------------------------------------------------+
   bool ValidateClosedBarCache(
      datetime &latest_closed_bar_time,
      ulong &cache_signature,
      string &error_message)
     {
      latest_closed_bar_time=0;
      cache_signature=0;
      error_message="";

      SFTSTimeframeBar bars[];
      int copied=0;

      if(!m_timeframe_engine.CopyBars(
            m_timeframe,
            1,
            8,
            true,
            true,
            bars,
            copied,
            error_message))
        {
         m_runtime_optimization.cache_failure_count++;
         m_runtime_optimization.cache_valid=false;
         return(false);
        }

      if(copied<2)
        {
         ArrayFree(bars);
         error_message=
            "Closed-bar cache validation requires at least two bars.";
         m_runtime_optimization.cache_failure_count++;
         m_runtime_optimization.cache_valid=false;
         return(false);
        }

      for(int index=0; index<copied; index++)
        {
         if(!bars[index].valid ||
            bars[index].shift<1 ||
            bars[index].open_time<=0 ||
            !MathIsValidNumber(bars[index].open) ||
            !MathIsValidNumber(bars[index].high) ||
            !MathIsValidNumber(bars[index].low) ||
            !MathIsValidNumber(bars[index].close) ||
            bars[index].high<bars[index].low)
           {
            ArrayFree(bars);
            error_message=
               StringFormat(
                  "Invalid cached closed bar at index %d.",
                  index);
            m_runtime_optimization.cache_failure_count++;
            m_runtime_optimization.cache_valid=false;
            return(false);
           }

         if(index>0 &&
            bars[index].open_time>=bars[index-1].open_time)
           {
            ArrayFree(bars);
            error_message=
               "Closed-bar cache is not ordered newest-first.";
            m_runtime_optimization.cache_failure_count++;
            m_runtime_optimization.cache_valid=false;
            return(false);
           }
        }

      latest_closed_bar_time=bars[0].open_time;
      cache_signature=BuildCacheSignature(bars,copied);

      ArrayFree(bars);

      m_runtime_optimization.last_cache_validation_time=SafeCurrentTime();
      m_runtime_optimization.cache_validation_count++;
      m_runtime_optimization.cache_valid=true;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detect discontinuity or changed historical cache.               |
   //+------------------------------------------------------------------+
   bool CacheRequiresReconstruction(
      const datetime latest_closed_bar_time,
      const ulong cache_signature)
     {
      if(m_runtime_optimization.reconstruction_required ||
         !m_runtime_optimization.restart_reconstructed ||
         m_runtime_optimization.last_processed_closed_bar_time<=0)
         return(true);

      if(latest_closed_bar_time<
         m_runtime_optimization.last_processed_closed_bar_time)
         return(true);

      if(latest_closed_bar_time==
         m_runtime_optimization.last_processed_closed_bar_time &&
         m_runtime_optimization.cache_signature!=0 &&
         cache_signature!=m_runtime_optimization.cache_signature)
         return(true);

      const int seconds=PeriodSeconds(m_timeframe);

      if(seconds>0 &&
         latest_closed_bar_time>
         m_runtime_optimization.last_processed_closed_bar_time+seconds)
         return(true);

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Activate pivots confirmed by the newly closed candle only.      |
   //+------------------------------------------------------------------+
   void ApplyIncrementalConfirmedPivots(
      const SFTSStructureClassificationResult &classification,
      const datetime latest_closed_bar_time,
      SFTSStructureStateMachine &state)
     {
      for(int index=0;
          index<classification.classified_swing_count;
          index++)
        {
         const SFTSSwingPoint point=classification.swings[index];

         if(point.confirmation_time!=latest_closed_bar_time ||
            point.ownership!=state.ownership)
            continue;

         ApplyConfirmedPivotToState(point,state);
        }
     }

   //+------------------------------------------------------------------+
   //| Process one closed candle against active protected pivots.      |
   //+------------------------------------------------------------------+
   bool ProcessIncrementalStateBar(
      const SFTSTimeframeBar &bar,
      SFTSStructureStateMachine &state,
      SFTSStructureBreakDetectionResult &result,
      string &error_message)
     {
      result.Reset();
      result.symbol=m_symbol;
      result.timeframe=m_timeframe;
      result.input_bar_count=1;
      result.tick_size=SymbolTickSize();
      result.break_tolerance_price=PriceTolerance();
      result.close_confirmation_used=true;
      result.input_valid=true;
      result.initial_trend=state.trend;
      result.final_trend=state.trend;
      result.scan_time=SafeCurrentTime();
      result.succeeded=true;
      result.valid=true;
      error_message="";

      const double tolerance=PriceTolerance();

      const bool bullish_break=
         state.protected_high.IsActive() &&
         bar.open_time>state.protected_high.activation_time &&
         bar.close>state.protected_high.point.price+tolerance;

      const bool bearish_break=
         state.protected_low.IsActive() &&
         bar.open_time>state.protected_low.activation_time &&
         bar.close<state.protected_low.point.price-tolerance;

      if(!bullish_break && !bearish_break)
         return(true);

      ENUM_FTS_BREAK_DIRECTION direction=FTS_BREAK_DIRECTION_NONE;

      if(bullish_break && bearish_break)
        {
         const double up=
            bar.close-state.protected_high.point.price;
         const double down=
            state.protected_low.point.price-bar.close;

         direction=
            up>=down ?
            FTS_BREAK_DIRECTION_BULLISH :
            FTS_BREAK_DIRECTION_BEARISH;
        }
      else
        {
         direction=
            bullish_break ?
            FTS_BREAK_DIRECTION_BULLISH :
            FTS_BREAK_DIRECTION_BEARISH;
        }

      SFTSProtectedPivot consumed;
      consumed.Reset();

      if(direction==FTS_BREAK_DIRECTION_BULLISH)
        {
         consumed=state.protected_high;

         if(!ConsumeProtectedPivot(
               state.protected_high,
               bar.open_time,
               state,
               error_message))
            return(false);
        }
      else
        {
         consumed=state.protected_low;

         if(!ConsumeProtectedPivot(
               state.protected_low,
               bar.open_time,
               state,
               error_message))
            return(false);
        }

      SFTSStructureBreakEvent event;
      event.Reset();

      if(!BuildStateMachineBreakEvent(
            consumed,
            bar,
            direction,
            state.trend,
            bar.close,
            event,
            error_message))
         return(false);

      if(!AppendStateMachineBreak(
            result,
            event,
            error_message))
         return(false);

      state.trend=event.resulting_trend;
      state.last_transition_time=event.break_time;

      if(event.break_type==FTS_BREAK_BOS)
         state.bos_count++;
      else
         state.choch_count++;

      result.final_trend=state.trend;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Incremental update for one newly closed candle.                 |
   //+------------------------------------------------------------------+
   bool IncrementalRefresh(
      const datetime latest_closed_bar_time,
      const ulong cache_signature,
      string &error_message)
     {
      error_message="";
      m_reconstruction_event_mode=false;

      const int minimum_required=
         MathMax(
            m_internal_pivot_detector.MinimumRequiredBars(),
            m_swing_detector.MinimumRequiredBars());

      const int requested=MathMax(minimum_required,64);

      SFTSTimeframeBar bars[];
      int copied=0;

      if(!m_timeframe_engine.CopyBars(
            m_timeframe,
            1,
            requested,
            true,
            true,
            bars,
            copied,
            error_message))
         return(false);

      if(copied<minimum_required ||
         bars[0].open_time!=latest_closed_bar_time)
        {
         ArrayFree(bars);
         error_message=
            "Incremental cache window is incomplete or stale.";
         return(false);
        }

      SFTSMarketStructureStatistics temporary_statistics;
      temporary_statistics.Reset();

      SFTSSwingDetectionResult internal_detection;
      internal_detection.Reset();

      if(!m_internal_pivot_detector.Detect(
            bars,
            copied,
            temporary_statistics,
            internal_detection,
            error_message))
        {
         ArrayFree(bars);
         return(false);
        }

      SFTSStructureClassificationResult internal_classification;
      internal_classification.Reset();

      if(!m_internal_classifier.Classify(
            internal_detection,
            temporary_statistics,
            internal_classification,
            error_message))
        {
         ArrayFree(bars);
         return(false);
        }

      SFTSSwingDetectionResult swing_detection;
      swing_detection.Reset();

      if(!m_swing_detector.Detect(
            bars,
            copied,
            temporary_statistics,
            swing_detection,
            error_message))
        {
         ArrayFree(bars);
         return(false);
        }

      SFTSStructureClassificationResult swing_classification;
      swing_classification.Reset();

      if(!m_classifier.Classify(
            swing_detection,
            temporary_statistics,
            swing_classification,
            error_message))
        {
         ArrayFree(bars);
         return(false);
        }

      ApplyIncrementalConfirmedPivots(
         internal_classification,
         latest_closed_bar_time,
         m_internal_structure_state);

      ApplyIncrementalConfirmedPivots(
         swing_classification,
         latest_closed_bar_time,
         m_swing_structure_state);

      SFTSStructureBreakDetectionResult internal_breaks;
      internal_breaks.Reset();

      if(!ProcessIncrementalStateBar(
            bars[0],
            m_internal_structure_state,
            internal_breaks,
            error_message))
        {
         ArrayFree(bars);
         return(false);
        }

      SFTSStructureBreakDetectionResult swing_breaks;
      swing_breaks.Reset();

      if(!ProcessIncrementalStateBar(
            bars[0],
            m_swing_structure_state,
            swing_breaks,
            error_message))
        {
         ArrayFree(bars);
         return(false);
        }

      ArrayFree(bars);

      if(!CommitInternalAnalysis(
            internal_classification,
            error_message))
         return(false);

      if(!CommitInternalBreaks(
            internal_breaks,
            error_message))
         return(false);

      if(!CommitAnalysis(
            swing_classification,
            swing_breaks,
            error_message))
         return(false);

      m_latest_scan_internal_pivot_count=
         internal_classification.classified_swing_count;

      m_latest_scan_swing_count=
         swing_classification.classified_swing_count;

      m_latest_scan_break_count=
         swing_breaks.confirmed_break_count;

      m_current_trend=m_swing_structure_state.trend;

      m_runtime_optimization.previous_processed_closed_bar_time=
         m_runtime_optimization.last_processed_closed_bar_time;

      m_runtime_optimization.last_processed_closed_bar_time=
         latest_closed_bar_time;

      m_runtime_optimization.previous_cache_signature=
         m_runtime_optimization.cache_signature;

      m_runtime_optimization.cache_signature=cache_signature;
      m_runtime_optimization.incremental_update_count++;
      m_runtime_optimization.last_update_mode=
         FTS_STRUCTURE_UPDATE_INCREMENTAL;
      m_runtime_optimization.reconstruction_required=false;
      m_runtime_optimization.restart_reconstructed=true;

      m_last_refresh_time=SafeCurrentTime();
      m_last_success_time=m_last_refresh_time;
      m_last_error="";
      m_state=FTS_MARKET_STRUCTURE_ENGINE_RUNNING;

      UpdateSnapshot();
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Select newest committed event chronologically.                  |
   //| Ownership NONE selects across both structure streams.           |
   //+------------------------------------------------------------------+
   bool SelectLatestCommittedEvent(
      const ENUM_FTS_PIVOT_OWNERSHIP ownership,
      SFTSCommittedStructureEvent &selected_event)
     {
      selected_event.Reset();

      bool found=false;

      for(int index=0;
          index<ArraySize(m_committed_structure_events);
          index++)
        {
         const SFTSCommittedStructureEvent candidate=
            m_committed_structure_events[index];

         if(!candidate.valid)
            continue;

         if(ownership!=FTS_PIVOT_OWNER_NONE &&
            candidate.ownership!=ownership)
            continue;

         if(!found ||
            candidate.confirmation_bar_time>
               selected_event.confirmation_bar_time ||
            (candidate.confirmation_bar_time==
               selected_event.confirmation_bar_time &&
             candidate.event_id>selected_event.event_id))
           {
            selected_event=candidate;
            found=true;
           }
        }

      return(found);
     }

   //+------------------------------------------------------------------+
   //| Update complete public snapshot.                                |
   //+------------------------------------------------------------------+
   void UpdateSnapshot()
     {
      m_snapshot.symbol =
         m_symbol;

      m_snapshot.timeframe =
         m_timeframe;

      m_snapshot.state =
         m_state;

      m_snapshot.trend =
         m_current_trend;

      m_snapshot.internal_trend =
         m_internal_structure_state.trend;

      m_snapshot.protected_swing_high =
         m_swing_structure_state.protected_high;

      m_snapshot.protected_swing_low =
         m_swing_structure_state.protected_low;

      m_snapshot.protected_internal_high =
         m_internal_structure_state.protected_high;

      m_snapshot.protected_internal_low =
         m_internal_structure_state.protected_low;

      m_snapshot.persistent_internal_pivot_count =
         ArraySize(
            m_persistent_internal_pivots);

      m_snapshot.persistent_swing_count =
         ArraySize(
            m_persistent_swings);

      m_snapshot.persistent_internal_break_count =
         ArraySize(
            m_persistent_internal_breaks);

      m_snapshot.persistent_break_count =
         ArraySize(
            m_persistent_breaks);

      m_snapshot.latest_scan_internal_pivot_count =
         m_latest_scan_internal_pivot_count;

      m_snapshot.latest_scan_swing_count =
         m_latest_scan_swing_count;

      m_snapshot.latest_scan_break_count =
         m_latest_scan_break_count;

      m_snapshot.internal_higher_high_count =
         (int)m_statistics.internal_HH;

      m_snapshot.internal_higher_low_count =
         (int)m_statistics.internal_HL;

      m_snapshot.internal_lower_high_count =
         (int)m_statistics.internal_LH;

      m_snapshot.internal_lower_low_count =
         (int)m_statistics.internal_LL;

      m_snapshot.internal_equal_high_count =
         (int)m_statistics.internal_equal_highs;

      m_snapshot.internal_equal_low_count =
         (int)m_statistics.internal_equal_lows;

      m_snapshot.higher_high_count =
         (int)m_statistics.HH;

      m_snapshot.higher_low_count =
         (int)m_statistics.HL;

      m_snapshot.lower_high_count =
         (int)m_statistics.LH;

      m_snapshot.lower_low_count =
         (int)m_statistics.LL;

      m_snapshot.equal_high_count =
         (int)m_statistics.equal_highs;

      m_snapshot.equal_low_count =
         (int)m_statistics.equal_lows;

      m_snapshot.bos_count =
         (int)m_statistics.BOS;

      m_snapshot.choch_count =
         (int)m_statistics.CHOCH;

      m_snapshot.initialization_time =
         m_initialization_time;

      m_snapshot.last_refresh_time =
         m_last_refresh_time;

      m_snapshot.last_success_time =
         m_last_success_time;

      m_snapshot.last_failure_time =
         m_last_failure_time;

      m_snapshot.refresh_cycle =
         m_refresh_cycle;

      m_snapshot.snapshot_generation =
         m_bound_snapshot_generation;

      m_snapshot.pending_event_count =
         ArraySize(m_pending_structure_events);

      m_snapshot.committed_event_count =
         ArraySize(m_committed_structure_events);

      m_snapshot.latest_committed_event_id =
         0;

      m_snapshot.latest_internal_event_id =
         0;

      m_snapshot.latest_swing_event_id =
         0;

      m_snapshot.latest_committed_event.Reset();
      m_snapshot.latest_internal_event.Reset();
      m_snapshot.latest_swing_event.Reset();
      m_snapshot.latest_visualization_geometry.Reset();

      if(SelectLatestCommittedEvent(
            FTS_PIVOT_OWNER_NONE,
            m_snapshot.latest_committed_event))
        {
         m_snapshot.latest_committed_event_id=
            m_snapshot.latest_committed_event.event_id;

         m_snapshot.latest_visualization_geometry=
            m_snapshot.latest_committed_event.geometry;
        }

      if(SelectLatestCommittedEvent(
            FTS_PIVOT_OWNER_INTERNAL,
            m_snapshot.latest_internal_event))
        {
         m_snapshot.latest_internal_event_id=
            m_snapshot.latest_internal_event.event_id;
        }

      if(SelectLatestCommittedEvent(
            FTS_PIVOT_OWNER_SWING,
            m_snapshot.latest_swing_event))
        {
         m_snapshot.latest_swing_event_id=
            m_snapshot.latest_swing_event.event_id;
        }

      m_snapshot.runtime_optimization =
         m_runtime_optimization;

      m_snapshot.immutable =
         true;

      const int swing_count =
         ArraySize(
            m_persistent_swings);

      const int internal_break_count =
         ArraySize(
            m_persistent_internal_breaks);

      const int break_count =
         ArraySize(
            m_persistent_breaks);

      m_snapshot.latest_structure_time =
         swing_count > 0 ?
         m_persistent_swings[
            swing_count-1].time :
         0;

      m_snapshot.latest_internal_break_time =
         internal_break_count > 0 ?
         m_persistent_internal_breaks[
            internal_break_count-1].break_time :
         0;

      m_snapshot.latest_swing_break_time =
         break_count > 0 ?
         m_persistent_breaks[
            break_count-1].break_time :
         0;

      m_snapshot.latest_break_time =
         m_snapshot.latest_internal_break_time>=
            m_snapshot.latest_swing_break_time ?
         m_snapshot.latest_internal_break_time :
         m_snapshot.latest_swing_break_time;

      m_snapshot.configured =
         m_configured;

      m_snapshot.initialized =
         m_initialized;

      m_snapshot.running =
         m_running;

      string internal_state_error="";
      string swing_state_error="";

      const bool internal_state_valid=
         FTSValidateStructureStateMachine(
            m_internal_structure_state,
            internal_state_error);

      const bool swing_state_valid=
         FTSValidateStructureStateMachine(
            m_swing_structure_state,
            swing_state_error);

      m_snapshot.valid =
         m_initialized &&
         internal_state_valid &&
         swing_state_valid &&
         m_internal_pivot_detector.IsInitialized() &&
         m_swing_detector.IsInitialized() &&
         m_internal_classifier.IsInitialized() &&
         m_classifier.IsInitialized() &&
         m_break_detector.IsInitialized() &&
         m_timeframe_engine != NULL &&
         m_timeframe_engine.IsInitialized();

      m_snapshot.operational =
         m_snapshot.valid &&
         m_running &&
         m_timeframe_engine.IsRunning() &&
         m_latest_scan_swing_count > 0;

      m_snapshot.last_error =
         m_last_error;
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSMarketStructureEngine()
     {
      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_runtime_context =
         NULL;

      m_market_data_engine =
         NULL;

      m_indicator_engine =
         NULL;

      m_timeframe_engine =
         NULL;

      m_logger =
         NULL;

      m_error_handler =
         NULL;

      m_performance_monitor =
         NULL;

      m_event_bus =
         NULL;

      m_state =
         FTS_MARKET_STRUCTURE_ENGINE_UNCONFIGURED;

      m_current_trend =
         FTS_TREND_UNKNOWN;

      m_timeframe_context_index =
         FTS_TIMEFRAME_INVALID_INDEX;

      m_latest_scan_internal_pivot_count =
         0;

      m_latest_scan_internal_pivot_count =
         0;

      m_latest_scan_internal_pivot_count =
         0;

      m_latest_scan_swing_count =
         0;

      m_latest_scan_break_count =
         0;

      m_refresh_cycle =
         0;

      m_runtime_optimization.Reset();

      m_bound_analysis_cycle_id=0;
      m_bound_snapshot_generation=0;
      m_next_structure_event_id=1;
      m_reconstruction_event_mode=false;
      ArrayResize(m_pending_structure_events,0);
      ArrayResize(m_committed_structure_events,0);

      m_initialization_time =
         0;

      m_last_refresh_time =
         0;

      m_last_success_time =
         0;

      m_last_failure_time =
         0;

      m_last_error =
         "";

      m_configured =
         false;

      m_initialized =
         false;

      m_running =
         false;

      m_config.SetDefaults();
      m_statistics.Reset();
      m_snapshot.Reset();

      m_internal_structure_state.Reset();
      m_internal_structure_state.ownership=FTS_PIVOT_OWNER_INTERNAL;
      m_internal_structure_state.valid=true;

      m_swing_structure_state.Reset();
      m_swing_structure_state.ownership=FTS_PIVOT_OWNER_SWING;
      m_swing_structure_state.valid=true;

      ArrayFree(
         m_persistent_internal_pivots);

      ArrayFree(
         m_persistent_swings);

      ArrayFree(
         m_persistent_internal_breaks);

      ArrayFree(
         m_persistent_breaks);
     }

   //+------------------------------------------------------------------+
   //| Return module name.                                             |
   //+------------------------------------------------------------------+
   virtual string Name()
     {
      return(
         "MarketStructureEngine");
     }

   //+------------------------------------------------------------------+
   //| Configure dependencies and analysis policy.                     |
   //+------------------------------------------------------------------+
   bool Configure(
      const string                  symbol,
      const ENUM_TIMEFRAMES         timeframe,
      SFTSMarketStructureConfig    &configuration,
      CFTSRuntimeContext           *runtime_context,
      CFTSMarketDataEngine         *market_data_engine,
      CFTSIndicatorEngine          *indicator_engine,
      CFTSTimeframeEngine          *timeframe_engine,
      CFTSLogger                   *logger,
      CFTSErrorHandler             *error_handler,
      CFTSPerformanceMonitor       *performance_monitor,
      CFTSEventBus                 *event_bus,
      string                       &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Market Structure Engine is already initialized.";

         return(false);
        }

      if(StringLen(symbol) == 0)
        {
         error_message =
            "Market Structure Engine symbol cannot be empty.";

         return(false);
        }

      const ENUM_TIMEFRAMES resolved_timeframe =
         FTSResolveTimeframe(
            timeframe);

      if(!FTSIsValidTimeframe(
            resolved_timeframe))
        {
         error_message =
            "Market Structure Engine timeframe is invalid.";

         return(false);
        }

      if(!configuration.Validate(
            error_message))
         return(false);

      if(configuration.equal_point_tolerance < 0)
        {
         error_message =
            "Equal-point tolerance cannot be negative.";

         return(false);
        }

      if(runtime_context == NULL ||
         market_data_engine == NULL ||
         indicator_engine == NULL ||
         timeframe_engine == NULL)
        {
         error_message =
            "Market Structure Engine core dependencies cannot be null.";

         return(false);
        }

      m_symbol =
         symbol;

      m_timeframe =
         resolved_timeframe;

      m_config =
         configuration;

      m_runtime_context =
         runtime_context;

      m_market_data_engine =
         market_data_engine;

      m_indicator_engine =
         indicator_engine;

      m_timeframe_engine =
         timeframe_engine;

      m_logger =
         logger;

      m_error_handler =
         error_handler;

      m_performance_monitor =
         performance_monitor;

      m_event_bus =
         event_bus;

      m_configured =
         true;

      m_state =
         FTS_MARKET_STRUCTURE_ENGINE_CONFIGURED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Initialize all internal components.                             |
   //+------------------------------------------------------------------+
   virtual bool Initialize(
      string &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Market Structure Engine is already initialized.";

         return(false);
        }

      if(!m_configured)
        {
         error_message =
            "Market Structure Engine has not been configured.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_state =
         FTS_MARKET_STRUCTURE_ENGINE_INITIALIZING;

      m_statistics.Reset();

      ArrayFree(
         m_persistent_internal_pivots);

      ArrayFree(
         m_persistent_swings);

      ArrayFree(
         m_persistent_internal_breaks);

      ArrayFree(
         m_persistent_breaks);

      m_internal_structure_state.Reset();
      m_internal_structure_state.ownership=FTS_PIVOT_OWNER_INTERNAL;
      m_internal_structure_state.valid=true;

      m_swing_structure_state.Reset();
      m_swing_structure_state.ownership=FTS_PIVOT_OWNER_SWING;
      m_swing_structure_state.valid=true;

      if(!m_internal_pivot_detector.Initialize(
            m_config.internal_pivot_strength,
            FTS_PIVOT_OWNER_INTERNAL,
            error_message))
        {
         return(
            RecordFailure(
               "Initialize.InternalPivotDetector",
               error_message));
        }

      if(!m_swing_detector.Initialize(
            m_config.swing_strength,
            FTS_PIVOT_OWNER_SWING,
            error_message))
        {
         return(
            RecordFailure(
               "Initialize.SwingDetector",
               error_message));
        }

      if(!m_internal_classifier.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_swing_detector.Shutdown();
         m_internal_pivot_detector.Shutdown();

         return(
            RecordFailure(
               "Initialize.InternalClassifier",
               error_message));
        }

      if(!m_classifier.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_internal_classifier.Shutdown();
         m_swing_detector.Shutdown();
         m_internal_pivot_detector.Shutdown();

         return(
            RecordFailure(
               "Initialize.Classifier",
               error_message));
        }

      if(!m_break_detector.Initialize(
            m_symbol,
            m_config,
            error_message))
        {
         m_classifier.Shutdown();
         m_internal_classifier.Shutdown();
         m_swing_detector.Shutdown();
         m_internal_pivot_detector.Shutdown();

         return(
            RecordFailure(
               "Initialize.BreakDetector",
               error_message));
        }

      if(!m_timeframe_engine.ContainsTimeframe(
            m_timeframe))
        {
         if(!m_timeframe_engine.RegisterTimeframe(
               m_timeframe,
               true,
               false,
               m_timeframe_context_index,
               error_message))
           {
            m_break_detector.Shutdown();
            m_classifier.Shutdown();
            m_internal_classifier.Shutdown();
            m_swing_detector.Shutdown();
            m_internal_pivot_detector.Shutdown();

            return(
               RecordFailure(
                  "Initialize.RegisterTimeframe",
                  error_message));
           }
        }
      else
        {
         m_timeframe_context_index =
            0;
        }

      m_refresh_cycle =
         0;

      m_runtime_optimization.Reset();

      m_current_trend =
         FTS_TREND_UNKNOWN;

      m_latest_scan_swing_count =
         0;

      m_latest_scan_break_count =
         0;

      m_initialization_time =
         SafeCurrentTime();

      m_last_refresh_time =
         0;

      m_last_success_time =
         0;

      m_last_failure_time =
         0;

      m_last_error =
         "";

      m_initialized =
         true;

      m_running =
         false;

      m_state =
         FTS_MARKET_STRUCTURE_ENGINE_INITIALIZED;

      if(m_performance_monitor != NULL)
        {
         m_performance_monitor.RegisterMetric(
            "MarketStructureEngine.Refresh",
            "MarketStructureEngine",
            100000);

         m_performance_monitor.RegisterMetric(
            "MarketStructureEngine.ScheduledRefresh",
            "MarketStructureEngine",
            50000);

         m_performance_monitor.RegisterMetric(
            "MarketStructureEngine.InternalPivotDetection",
            "MarketStructureEngine",
            50000);

         m_performance_monitor.RegisterMetric(
            "MarketStructureEngine.InternalClassification",
            "MarketStructureEngine",
            25000);

         m_performance_monitor.RegisterMetric(
            "MarketStructureEngine.SwingDetection",
            "MarketStructureEngine",
            50000);

         m_performance_monitor.RegisterMetric(
            "MarketStructureEngine.Classification",
            "MarketStructureEngine",
            25000);

         m_performance_monitor.RegisterMetric(
            "MarketStructureEngine.BreakDetection",
            "MarketStructureEngine",
            100000);

         m_performance_monitor.RegisterMetric(
            "MarketStructureEngine.InternalStateMachine",
            "MarketStructureEngine",
            100000);
        }

      UpdateSnapshot();

      if(m_logger != NULL)
        {
         m_logger.Info(
            FTS_CATEGORY_LIFECYCLE,
            "MarketStructureEngine",
            StringFormat(
               "Initialized symbol=%s timeframe=%s internal_strength=%d "
               "swing_strength=%d close_confirmation=%s",
               m_symbol,
               EnumToString(
                  m_timeframe),
               m_config.internal_pivot_strength,
               m_config.swing_strength,
               m_config.use_close_confirmation ?
                  "true" :
                  "false"));
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Start module.                                                   |
   //+------------------------------------------------------------------+
   virtual bool Start(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Market Structure Engine is not initialized.";

         return(false);
        }

      if(m_running)
        {
         error_message =
            "Market Structure Engine is already running.";

         return(false);
        }

      if(!ValidateDependencies(
            error_message))
         return(false);

      m_running =
         true;

      m_state =
         FTS_MARKET_STRUCTURE_ENGINE_RUNNING;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Stop module while preserving structure state.                   |
   //+------------------------------------------------------------------+
   virtual bool Stop(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
         return(true);

      m_running =
         false;

      m_state =
         FTS_MARKET_STRUCTURE_ENGINE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Execute complete closed-bar structure refresh.                  |
   //+------------------------------------------------------------------+
   bool FullReconstructionRefresh(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         !m_running)
        {
         error_message =
            "Market Structure Engine must be initialized and running.";

         return(false);
        }

      const ulong refresh_started =
         GetMicrosecondCount();

      m_refresh_cycle++;

      SFTSTimeframeRefreshResult timeframe_refresh;
      timeframe_refresh.Reset();

      SFTSTimeframeNewBarResult new_bar_result;
      new_bar_result.Reset();

      if(!m_timeframe_engine.RefreshTimeframe(
            m_timeframe,
            timeframe_refresh,
            new_bar_result,
            error_message))
        {
         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.Timeframe",
               error_message));
        }

      const int minimum_required =
         MathMax(
            m_internal_pivot_detector.MinimumRequiredBars(),
            m_swing_detector.MinimumRequiredBars());

      // Market Structure analyzes completed candles beginning at shift 1.
      // If the Timeframe Engine cache contains N bars, valid indices are
      // 0..N-1; therefore only N-1 bars can be copied from shift 1.
      const int closed_bar_start_shift =
         1;

      const SFTSTimeframeEngineConfig timeframe_configuration =
         m_timeframe_engine.Configuration();

      const int configured_cache_bars =
         timeframe_configuration.default_history_bars;

      const int maximum_closed_bars_from_cache =
         configured_cache_bars-
         closed_bar_start_shift;

      if(maximum_closed_bars_from_cache <
         minimum_required)
        {
         error_message =
            StringFormat(
               "Configured Timeframe cache is insufficient for Market "
               "Structure analysis: cache=%d closed_capacity=%d required=%d.",
               configured_cache_bars,
               maximum_closed_bars_from_cache,
               minimum_required);

         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CacheCapacity",
               error_message));
        }

      const int requested_bars =
         MathMin(
            MathMax(
               minimum_required,
               FTS_MARKET_STRUCTURE_ANALYSIS_HISTORY_BARS),
            maximum_closed_bars_from_cache);

      SFTSTimeframeBar bars[];

      int copied_bars =
         0;

      if(!m_timeframe_engine.CopyBars(
            m_timeframe,
            closed_bar_start_shift,
            requested_bars,
            true,
            true,
            bars,
            copied_bars,
            error_message))
        {
         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CopyBars",
               error_message));
        }

      if(copied_bars <
         minimum_required)
        {
         error_message =
            StringFormat(
               "Insufficient closed bars for structure analysis: copied=%d required=%d.",
               copied_bars,
               minimum_required);

         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.History",
               error_message));
        }

      SFTSMarketStructureStatistics temporary_statistics;
      temporary_statistics.Reset();

      SFTSSwingDetectionResult internal_pivot_result;
      internal_pivot_result.Reset();

      const ulong internal_started=
         GetMicrosecondCount();

      const bool internal_detected=
         m_internal_pivot_detector.Detect(
            bars,
            copied_bars,
            temporary_statistics,
            internal_pivot_result,
            error_message);

      RecordPerformance(
         "MarketStructureEngine.InternalPivotDetection",
         internal_started,
         internal_detected);

      if(!internal_detected)
        {
         ArrayFree(bars);

         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.InternalPivotDetection",
               error_message));
        }

      if(internal_pivot_result.confirmed_swing_count<=0)
        {
         ArrayFree(bars);

         error_message=
            "No confirmed internal pivots were detected in the analysis window.";

         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.NoInternalPivots",
               error_message));
        }

      SFTSStructureClassificationResult internal_classification_result;
      internal_classification_result.Reset();

      const ulong internal_classification_started=
         GetMicrosecondCount();

      const bool internal_classified=
         m_internal_classifier.Classify(
            internal_pivot_result,
            temporary_statistics,
            internal_classification_result,
            error_message);

      RecordPerformance(
         "MarketStructureEngine.InternalClassification",
         internal_classification_started,
         internal_classified);

      if(!internal_classified)
        {
         ArrayFree(bars);

         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.InternalClassification",
               error_message));
        }

      SFTSSwingDetectionResult swing_result;
      swing_result.Reset();

      const ulong swing_started =
         GetMicrosecondCount();

      const bool swings_detected =
         m_swing_detector.Detect(
            bars,
            copied_bars,
            temporary_statistics,
            swing_result,
            error_message);

      RecordPerformance(
         "MarketStructureEngine.SwingDetection",
         swing_started,
         swings_detected);

      if(!swings_detected)
        {
         ArrayFree(
            bars);

         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.SwingDetection",
               error_message));
        }

      if(swing_result.confirmed_swing_count <= 0)
        {
         ArrayFree(
            bars);

         error_message =
            "No confirmed swings were detected in the analysis window.";

         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.NoSwings",
               error_message));
        }

      SFTSStructureClassificationResult classification_result;
      classification_result.Reset();

      const ulong classification_started =
         GetMicrosecondCount();

      const bool classified =
         m_classifier.Classify(
            swing_result,
            temporary_statistics,
            classification_result,
            error_message);

      RecordPerformance(
         "MarketStructureEngine.Classification",
         classification_started,
         classified);

      if(!classified)
        {
         ArrayFree(
            bars);

         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.Classification",
               error_message));
        }

      SFTSStructureBreakDetectionResult internal_break_result;
      internal_break_result.Reset();

      const ulong internal_state_started=
         GetMicrosecondCount();

      const bool internal_state_succeeded=
         RunStructureStateMachine(
            bars,
            copied_bars,
            internal_classification_result,
            FTS_PIVOT_OWNER_INTERNAL,
            m_internal_structure_state,
            internal_break_result,
            error_message);

      RecordPerformance(
         "MarketStructureEngine.InternalStateMachine",
         internal_state_started,
         internal_state_succeeded);

      if(!internal_state_succeeded)
        {
         ArrayFree(bars);

         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.InternalStateMachine",
               error_message));
        }

      SFTSStructureBreakDetectionResult break_result;
      break_result.Reset();

      const ulong break_started =
         GetMicrosecondCount();

      const bool breaks_detected =
         RunStructureStateMachine(
            bars,
            copied_bars,
            classification_result,
            FTS_PIVOT_OWNER_SWING,
            m_swing_structure_state,
            break_result,
            error_message);

      RecordPerformance(
         "MarketStructureEngine.BreakDetection",
         break_started,
         breaks_detected);

      ArrayFree(
         bars);

      if(!breaks_detected)
        {
         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.BreakDetection",
               error_message));
        }

      m_reconstruction_event_mode=true;

      if(!CommitInternalAnalysis(
            internal_classification_result,
            error_message))
        {
         m_reconstruction_event_mode=false;
         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CommitInternalPivots",
               error_message));
        }

      if(!CommitInternalBreaks(
            internal_break_result,
            error_message))
        {
         m_reconstruction_event_mode=false;
         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.CommitInternalBreaks",
               error_message));
        }

      if(!CommitAnalysis(
            classification_result,
            break_result,
            error_message))
        {
         m_reconstruction_event_mode=false;
         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.Commit",
               error_message));
        }

      m_reconstruction_event_mode=false;

      m_latest_scan_internal_pivot_count =
         internal_classification_result.classified_swing_count;

      m_latest_scan_swing_count =
         classification_result.classified_swing_count;

      m_latest_scan_break_count =
         break_result.confirmed_break_count;

      m_current_trend =
         m_swing_structure_state.trend;

      m_last_refresh_time =
         SafeCurrentTime();

      m_last_success_time =
         m_last_refresh_time;

      m_last_error =
         "";

      m_state =
         FTS_MARKET_STRUCTURE_ENGINE_RUNNING;

      datetime rebuilt_bar_time=0;
      ulong rebuilt_signature=0;
      string rebuilt_cache_error="";

      if(!ValidateClosedBarCache(
            rebuilt_bar_time,
            rebuilt_signature,
            rebuilt_cache_error))
        {
         RecordPerformance(
            "MarketStructureEngine.Refresh",
            refresh_started,
            false);

         return(
            RecordFailure(
               "Refresh.PostReconstructionCacheValidation",
               rebuilt_cache_error));
        }

      m_runtime_optimization.previous_processed_closed_bar_time=
         m_runtime_optimization.last_processed_closed_bar_time;

      m_runtime_optimization.last_processed_closed_bar_time=
         rebuilt_bar_time;

      m_runtime_optimization.previous_cache_signature=
         m_runtime_optimization.cache_signature;

      m_runtime_optimization.cache_signature=
         rebuilt_signature;

      m_runtime_optimization.last_reconstruction_time=
         m_last_refresh_time;

      m_runtime_optimization.reconstruction_count++;
      m_runtime_optimization.last_update_mode=
         FTS_STRUCTURE_UPDATE_RECONSTRUCTION;
      m_runtime_optimization.reconstruction_required=false;
      m_runtime_optimization.restart_reconstructed=true;
      m_runtime_optimization.cache_valid=true;

      UpdateSnapshot();

      RecordPerformance(
         "MarketStructureEngine.Refresh",
         refresh_started,
         true);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Closed-bar scheduled runtime refresh.                           |
   //+------------------------------------------------------------------+
   bool Refresh(
      string &error_message)
     {
      error_message="";

      if(!m_initialized || !m_running)
        {
         error_message=
            "Market Structure Engine must be initialized and running.";
         return(false);
        }

      const ulong started=GetMicrosecondCount();

      SFTSTimeframeRefreshResult timeframe_refresh;
      timeframe_refresh.Reset();

      SFTSTimeframeNewBarResult new_bar_result;
      new_bar_result.Reset();

      if(!m_timeframe_engine.RefreshTimeframe(
            m_timeframe,
            timeframe_refresh,
            new_bar_result,
            error_message))
        {
         RecordPerformance(
            "MarketStructureEngine.ScheduledRefresh",
            started,
            false);

         return(
            RecordFailure(
               "ScheduledRefresh.Timeframe",
               error_message));
        }

      datetime latest_closed_bar_time=0;
      ulong cache_signature=0;

      if(!ValidateClosedBarCache(
            latest_closed_bar_time,
            cache_signature,
            error_message))
        {
         m_runtime_optimization.reconstruction_required=true;

         RecordPerformance(
            "MarketStructureEngine.ScheduledRefresh",
            started,
            false);

         return(
            RecordFailure(
               "ScheduledRefresh.CacheValidation",
               error_message));
        }

      if(CacheRequiresReconstruction(
            latest_closed_bar_time,
            cache_signature))
        {
         const bool rebuilt=FullReconstructionRefresh(error_message);

         RecordPerformance(
            "MarketStructureEngine.ScheduledRefresh",
            started,
            rebuilt);

         return(rebuilt);
        }

      if(latest_closed_bar_time==
         m_runtime_optimization.last_processed_closed_bar_time)
        {
         m_runtime_optimization.skipped_tick_count++;
         m_runtime_optimization.last_update_mode=
            FTS_STRUCTURE_UPDATE_SKIPPED_NO_NEW_BAR;

         UpdateSnapshot();

         RecordPerformance(
            "MarketStructureEngine.ScheduledRefresh",
            started,
            true);

         return(true);
        }

      m_refresh_cycle++;

      const bool updated=
         IncrementalRefresh(
            latest_closed_bar_time,
            cache_signature,
            error_message);

      if(!updated)
        {
         m_runtime_optimization.reconstruction_required=true;

         const bool rebuilt=FullReconstructionRefresh(error_message);

         RecordPerformance(
            "MarketStructureEngine.ScheduledRefresh",
            started,
            rebuilt);

         return(rebuilt);
        }

      RecordPerformance(
         "MarketStructureEngine.ScheduledRefresh",
         started,
         true);

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Force deterministic reconstruction on next scheduled refresh.   |
   //+------------------------------------------------------------------+
   void RequestReconstruction()
     {
      m_runtime_optimization.reconstruction_required=true;
     }

   SFTSMarketStructureRuntimeOptimization RuntimeOptimizationState() const
     {
      return(m_runtime_optimization);
     }

   //+------------------------------------------------------------------+
   //| Reset persistent state while keeping configuration.             |
   //+------------------------------------------------------------------+
   virtual bool Reset(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Market Structure Engine is not initialized.";

         return(false);
        }

      ArrayFree(
         m_persistent_internal_pivots);

      ArrayFree(
         m_persistent_swings);

      ArrayFree(
         m_persistent_internal_breaks);

      ArrayFree(
         m_persistent_breaks);

      m_internal_structure_state.Reset();
      m_internal_structure_state.ownership=FTS_PIVOT_OWNER_INTERNAL;
      m_internal_structure_state.valid=true;

      m_swing_structure_state.Reset();
      m_swing_structure_state.ownership=FTS_PIVOT_OWNER_SWING;
      m_swing_structure_state.valid=true;

      m_statistics.Reset();

      m_current_trend =
         FTS_TREND_UNKNOWN;

      m_latest_scan_swing_count =
         0;

      m_latest_scan_break_count =
         0;

      m_refresh_cycle =
         0;

      m_runtime_optimization.Reset();
      m_reconstruction_event_mode=false;

      m_last_refresh_time =
         0;

      m_last_success_time =
         0;

      m_last_failure_time =
         0;

      m_last_error =
         "";

      m_state =
         m_running ?
         FTS_MARKET_STRUCTURE_ENGINE_RUNNING :
         FTS_MARKET_STRUCTURE_ENGINE_STOPPED;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Shut down and release internal state.                           |
   //+------------------------------------------------------------------+
   virtual bool Shutdown(
      string &error_message)
     {
      error_message =
         "";

      if(!m_initialized &&
         !m_configured)
         return(true);

      m_running =
         false;

      m_break_detector.Shutdown();
      m_classifier.Shutdown();
      m_internal_classifier.Shutdown();
      m_swing_detector.Shutdown();
      m_internal_pivot_detector.Shutdown();

      ArrayFree(
         m_persistent_internal_pivots);

      ArrayFree(
         m_persistent_swings);

      ArrayFree(
         m_persistent_internal_breaks);

      ArrayFree(
         m_persistent_breaks);

      m_internal_structure_state.Reset();
      m_swing_structure_state.Reset();

      m_statistics.Reset();

      m_runtime_context =
         NULL;

      m_market_data_engine =
         NULL;

      m_indicator_engine =
         NULL;

      m_timeframe_engine =
         NULL;

      m_logger =
         NULL;

      m_error_handler =
         NULL;

      m_performance_monitor =
         NULL;

      m_event_bus =
         NULL;

      m_symbol =
         "";

      m_timeframe =
         PERIOD_CURRENT;

      m_timeframe_context_index =
         FTS_TIMEFRAME_INVALID_INDEX;

      m_current_trend =
         FTS_TREND_UNKNOWN;

      m_refresh_cycle =
         0;

      m_runtime_optimization.Reset();
      m_reconstruction_event_mode=false;

      m_configured =
         false;

      m_initialized =
         false;

      m_state =
         FTS_MARKET_STRUCTURE_ENGINE_SHUTDOWN;

      UpdateSnapshot();

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return the active protected high for one ownership stream.      |
   //+------------------------------------------------------------------+
   bool GetProtectedHigh(
      const ENUM_FTS_PIVOT_OWNERSHIP ownership,
      SFTSProtectedPivot &pivot,
      string &error_message)
     {
      pivot.Reset();
      error_message="";

      const SFTSStructureStateMachine state=
         ownership==FTS_PIVOT_OWNER_INTERNAL ?
         m_internal_structure_state :
         m_swing_structure_state;

      if(ownership!=FTS_PIVOT_OWNER_INTERNAL &&
         ownership!=FTS_PIVOT_OWNER_SWING)
        {
         error_message="Protected-high ownership is invalid.";
         return(false);
        }

      if(!state.protected_high.IsActive())
        {
         error_message="No active protected high is available.";
         return(false);
        }

      pivot=state.protected_high;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return the active protected low for one ownership stream.       |
   //+------------------------------------------------------------------+
   bool GetProtectedLow(
      const ENUM_FTS_PIVOT_OWNERSHIP ownership,
      SFTSProtectedPivot &pivot,
      string &error_message)
     {
      pivot.Reset();
      error_message="";

      const SFTSStructureStateMachine state=
         ownership==FTS_PIVOT_OWNER_INTERNAL ?
         m_internal_structure_state :
         m_swing_structure_state;

      if(ownership!=FTS_PIVOT_OWNER_INTERNAL &&
         ownership!=FTS_PIVOT_OWNER_SWING)
        {
         error_message="Protected-low ownership is invalid.";
         return(false);
        }

      if(!state.protected_low.IsActive())
        {
         error_message="No active protected low is available.";
         return(false);
        }

      pivot=state.protected_low;
      return(true);
     }

   bool HasProtectedHigh(
      const ENUM_FTS_PIVOT_OWNERSHIP ownership)
     {
      if(ownership==FTS_PIVOT_OWNER_INTERNAL)
         return(m_internal_structure_state.protected_high.IsActive());

      if(ownership==FTS_PIVOT_OWNER_SWING)
         return(m_swing_structure_state.protected_high.IsActive());

      return(false);
     }

   bool HasProtectedLow(
      const ENUM_FTS_PIVOT_OWNERSHIP ownership)
     {
      if(ownership==FTS_PIVOT_OWNER_INTERNAL)
         return(m_internal_structure_state.protected_low.IsActive());

      if(ownership==FTS_PIVOT_OWNER_SWING)
         return(m_swing_structure_state.protected_low.IsActive());

      return(false);
     }

   SFTSStructureStateMachine StructureState(
      const ENUM_FTS_PIVOT_OWNERSHIP ownership)
     {
      if(ownership==FTS_PIVOT_OWNER_INTERNAL)
         return(m_internal_structure_state);

      return(m_swing_structure_state);
     }

   //+------------------------------------------------------------------+
   //| Retrieve persistent internal pivot by index.                    |
   //+------------------------------------------------------------------+
   bool GetInternalPivot(
      const int       index,
      SFTSSwingPoint &point,
      string         &error_message)
     {
      point.Reset();
      error_message="";

      if(!m_initialized)
        {
         error_message="Market Structure Engine is not initialized.";
         return(false);
        }

      const int count=ArraySize(m_persistent_internal_pivots);

      if(index<0 || index>=count)
        {
         error_message=StringFormat(
            "Persistent internal-pivot index %d is unavailable. Count=%d.",
            index,
            count);
         return(false);
        }

      point=m_persistent_internal_pivots[index];
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all persistent internal pivots.                            |
   //+------------------------------------------------------------------+
   bool CopyInternalPivots(
      SFTSSwingPoint &destination[],
      int            &copied_count,
      string         &error_message)
     {
      copied_count=0;
      error_message="";
      ArrayFree(destination);

      const int count=ArraySize(m_persistent_internal_pivots);

      if(count<=0)
        {
         error_message="No persistent internal pivots are available.";
         return(false);
        }

      if(ArrayResize(destination,count)!=count)
        {
         error_message="Unable to allocate internal-pivot destination array.";
         return(false);
        }

      for(int i=0; i<count; i++)
         destination[i]=m_persistent_internal_pivots[i];

      copied_count=count;
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve persistent swing by index.                             |
   //+------------------------------------------------------------------+
   bool GetSwing(
      const int       index,
      SFTSSwingPoint &point,
      string         &error_message)
     {
      point.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Market Structure Engine is not initialized.";

         return(false);
        }

      const int count =
         ArraySize(
            m_persistent_swings);

      if(index < 0 ||
         index >= count)
        {
         error_message =
            StringFormat(
               "Persistent swing index %d is unavailable. Count=%d.",
               index,
               count);

         return(false);
        }

      point =
         m_persistent_swings[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve persistent internal break by index.                    |
   //+------------------------------------------------------------------+
   bool GetInternalBreak(
      const int index,
      SFTSStructureBreakEvent &event,
      string &error_message)
     {
      event.Reset();
      error_message="";

      const int count=ArraySize(m_persistent_internal_breaks);
      if(index<0 || index>=count)
        {
         error_message=StringFormat(
            "Persistent internal-break index %d is unavailable. Count=%d.",
            index,
            count);
         return(false);
        }

      event=m_persistent_internal_breaks[index];
      return(true);
     }

   int InternalBreakCount()
     {
      return(ArraySize(m_persistent_internal_breaks));
     }

   //+------------------------------------------------------------------+
   //| Retrieve persistent break by index.                             |
   //+------------------------------------------------------------------+
   bool GetBreak(
      const int                    index,
      SFTSStructureBreakEvent     &event,
      string                      &error_message)
     {
      event.Reset();

      error_message =
         "";

      if(!m_initialized)
        {
         error_message =
            "Market Structure Engine is not initialized.";

         return(false);
        }

      const int count =
         ArraySize(
            m_persistent_breaks);

      if(index < 0 ||
         index >= count)
        {
         error_message =
            StringFormat(
               "Persistent break index %d is unavailable. Count=%d.",
               index,
               count);

         return(false);
        }

      event =
         m_persistent_breaks[index];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve newest swing of requested type.                        |
   //+------------------------------------------------------------------+
   bool GetLatestSwing(
      const ENUM_FTS_STRUCTURE_POINT_TYPE type,
      SFTSSwingPoint                     &point,
      string                             &error_message)
     {
      point.Reset();

      error_message =
         "";

      if(type != FTS_SWING_HIGH &&
         type != FTS_SWING_LOW)
        {
         error_message =
            "Latest swing query type is invalid.";

         return(false);
        }

      for(int i =
            ArraySize(
               m_persistent_swings)-1;
          i >= 0;
          i--)
        {
         if(m_persistent_swings[i].type !=
            type)
            continue;

         point =
            m_persistent_swings[i];

         return(true);
        }

      error_message =
         StringFormat(
            "No persistent %s is available.",
            FTSStructurePointTypeToString(
               type));

      return(false);
     }

   //+------------------------------------------------------------------+
   //| Retrieve newest structural break.                              |
   //+------------------------------------------------------------------+
   bool GetLatestBreak(
      SFTSStructureBreakEvent &event,
      string                  &error_message)
     {
      event.Reset();

      error_message =
         "";

      const int count =
         ArraySize(
            m_persistent_breaks);

      if(count <= 0)
        {
         error_message =
            "No persistent structure break is available.";

         return(false);
        }

      event =
         m_persistent_breaks[
            count-1];

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all persistent swings.                                     |
   //+------------------------------------------------------------------+
   bool CopySwings(
      SFTSSwingPoint &destination[],
      int            &copied_count,
      string         &error_message)
     {
      copied_count =
         0;

      error_message =
         "";

      ArrayFree(
         destination);

      const int count =
         ArraySize(
            m_persistent_swings);

      if(count <= 0)
        {
         error_message =
            "No persistent swings are available.";

         return(false);
        }

      if(ArrayResize(
            destination,
            count) !=
         count)
        {
         error_message =
            "Unable to allocate swing destination array.";

         return(false);
        }

      for(int i = 0;
          i < count;
          i++)
        {
         destination[i] =
            m_persistent_swings[i];
        }

      copied_count =
         count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all persistent breaks.                                     |
   //+------------------------------------------------------------------+
   bool CopyBreaks(
      SFTSStructureBreakEvent &destination[],
      int                     &copied_count,
      string                  &error_message)
     {
      copied_count =
         0;

      error_message =
         "";

      ArrayFree(
         destination);

      const int count =
         ArraySize(
            m_persistent_breaks);

      if(count <= 0)
        {
         error_message =
            "No persistent structure breaks are available.";

         return(false);
        }

      if(ArrayResize(
            destination,
            count) !=
         count)
        {
         error_message =
            "Unable to allocate break destination array.";

         return(false);
        }

      for(int i = 0;
          i < count;
          i++)
        {
         destination[i] =
            m_persistent_breaks[i];
        }

      copied_count =
         count;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return module health.                                           |
   //+------------------------------------------------------------------+
   virtual ENUM_FTS_MODULE_HEALTH HealthCheck(
      string &health_message)
     {
      health_message =
         "";

      UpdateSnapshot();

      if(!m_initialized)
        {
         health_message =
            "Market Structure Engine is not initialized.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_snapshot.valid)
        {
         health_message =
            "Market Structure Engine internal state is invalid.";

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(m_state ==
         FTS_MARKET_STRUCTURE_ENGINE_FAILED)
        {
         health_message =
            StringFormat(
               "Market Structure Engine failed: %s",
               m_last_error);

         return(
            FTS_MODULE_HEALTH_UNHEALTHY);
        }

      if(!m_running)
        {
         health_message =
            "Market Structure Engine is stopped.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      if(ArraySize(
            m_persistent_swings) <= 0)
        {
         health_message =
            "Market Structure Engine has no confirmed persistent swings.";

         return(
            FTS_MODULE_HEALTH_DEGRADED);
        }

      health_message =
         "Market Structure Engine is healthy.";

      return(
         FTS_MODULE_HEALTH_HEALTHY);
     }

   //+------------------------------------------------------------------+
   //| Return current snapshot.                                        |
   //+------------------------------------------------------------------+
   SFTSMarketStructureEngineSnapshot Snapshot()
     {
      UpdateSnapshot();

      return(m_snapshot);
     }

   //+------------------------------------------------------------------+
   //| Return statistics.                                              |
   //+------------------------------------------------------------------+
   SFTSMarketStructureStatistics Statistics()
     {
      return(m_statistics);
     }

   //+------------------------------------------------------------------+
   //| Return current configuration.                                   |
   //+------------------------------------------------------------------+
   SFTSMarketStructureConfig Configuration()
     {
      return(m_config);
     }

   //+------------------------------------------------------------------+
   //| Return current inferred trend.                                  |
   //+------------------------------------------------------------------+
   ENUM_FTS_MARKET_TREND Trend()
     {
      return(m_current_trend);
     }

   //+------------------------------------------------------------------+
   //| Return persistent internal-pivot count.                         |
   //+------------------------------------------------------------------+
   int InternalPivotCount()
     {
      return(ArraySize(m_persistent_internal_pivots));
     }

   //+------------------------------------------------------------------+
   //| Return persistent swing count.                                  |
   //+------------------------------------------------------------------+
   int SwingCount()
     {
      return(
         ArraySize(
            m_persistent_swings));
     }

   //+------------------------------------------------------------------+
   //| Return persistent break count.                                  |
   //+------------------------------------------------------------------+
   int BreakCount()
     {
      return(
         ArraySize(
            m_persistent_breaks));
     }

   //+------------------------------------------------------------------+
   //| Return refresh cycle.                                           |
   //+------------------------------------------------------------------+
   ulong RefreshCycle()
     {
      return(m_refresh_cycle);
     }

   //+------------------------------------------------------------------+
   //| Return lifecycle state.                                         |
   //+------------------------------------------------------------------+
   ENUM_FTS_MARKET_STRUCTURE_ENGINE_STATE State()
     {
      return(m_state);
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(m_initialized);
     }

   //+------------------------------------------------------------------+
   //| Return running state.                                           |
   //+------------------------------------------------------------------+
   bool IsRunning()
     {
      return(m_running);
     }

   //+------------------------------------------------------------------+
   //| Return structural validity.                                     |
   //+------------------------------------------------------------------+
   bool IsValid()
     {
      UpdateSnapshot();

      return(m_snapshot.valid);
     }

   //+------------------------------------------------------------------+
   //| Return concise status text.                                     |
   //+------------------------------------------------------------------+
   string SummaryText()
     {
      UpdateSnapshot();

      return(
         StringFormat(
            "state=%s symbol=%s timeframe=%s trend=%s internal_trend=%s "
            "update_mode=%d last_closed=%s skipped=%I64u incremental=%I64u "
            "reconstructed=%I64u cache_valid=%s internal=%d "
            "swings=%d breaks=%d IHH=%I64u IHL=%I64u ILH=%I64u ILL=%I64u "
            "IEQH=%I64u IEQL=%I64u HH=%I64u HL=%I64u LH=%I64u LL=%I64u "
            "EQH=%I64u EQL=%I64u BOS=%I64u CHOCH=%I64u "
            "refresh_cycle=%I64u initialized=%s running=%s "
            "operational=%s valid=%s last_error=%s",
            FTSMarketStructureEngineStateToString(
               m_state),
            m_symbol,
            EnumToString(
               m_timeframe),
            FTSMarketTrendToString(
               m_current_trend),
            FTSMarketTrendToString(
               m_internal_structure_state.trend),
            (int)m_runtime_optimization.last_update_mode,
            TimeToString(
               m_runtime_optimization.last_processed_closed_bar_time,
               TIME_DATE|TIME_MINUTES),
            m_runtime_optimization.skipped_tick_count,
            m_runtime_optimization.incremental_update_count,
            m_runtime_optimization.reconstruction_count,
            m_runtime_optimization.cache_valid ? "true" : "false",
            ArraySize(
               m_persistent_internal_pivots),
            ArraySize(
               m_persistent_swings),
            ArraySize(
               m_persistent_breaks),
            m_statistics.internal_HH,
            m_statistics.internal_HL,
            m_statistics.internal_LH,
            m_statistics.internal_LL,
            m_statistics.internal_equal_highs,
            m_statistics.internal_equal_lows,
            m_statistics.HH,
            m_statistics.HL,
            m_statistics.LH,
            m_statistics.LL,
            m_statistics.equal_highs,
            m_statistics.equal_lows,
            m_statistics.BOS,
            m_statistics.CHOCH,
            m_refresh_cycle,
            m_initialized ?
               "true" :
               "false",
            m_running ?
               "true" :
               "false",
            m_snapshot.operational ?
               "true" :
               "false",
            m_snapshot.valid ?
               "true" :
               "false",
            m_last_error));
     }
    //+------------------------------------------------------------------+
   //| Bind the authoritative closed-bar cycle before Refresh().       |
   //+------------------------------------------------------------------+
   bool BindClosedBarCycle(
      const ulong analysis_cycle_id,
      const ulong snapshot_generation,
      string &error_message)
     {
      error_message="";

      if(analysis_cycle_id==0 || snapshot_generation==0)
        {
         error_message="Closed-bar cycle identity is invalid.";
         return(false);
        }

      if(ArraySize(m_pending_structure_events)>0 &&
         (m_bound_analysis_cycle_id!=analysis_cycle_id ||
          m_bound_snapshot_generation!=snapshot_generation))
        {
         error_message=
            "Uncommitted structure events exist for another cycle.";
         return(false);
        }

      m_bound_analysis_cycle_id=analysis_cycle_id;
      m_bound_snapshot_generation=snapshot_generation;
      return(true);
     }

   int PendingStructureEventCount() const
     {
      return(ArraySize(m_pending_structure_events));
     }

   bool GetPendingStructureEvent(
      const int index,
      SFTSCommittedStructureEvent &event,
      string &error_message) const
     {
      event.Reset();
      error_message="";

      if(index<0 ||
         index>=ArraySize(m_pending_structure_events))
        {
         error_message="Pending structure-event index is invalid.";
         return(false);
        }

      event=m_pending_structure_events[index];
      return(true);
     }

   //+------------------------------------------------------------------+
   //| Commit and publish exactly once after Part 6A commit succeeds.  |
   //+------------------------------------------------------------------+
   //+------------------------------------------------------------------+
   //| Copy the current immutable runtime snapshot.                    |
   //+------------------------------------------------------------------+
   bool CopyRuntimeSnapshot(
      SFTSMarketStructureEngineSnapshot &snapshot,
      string &error_message)
     {
      snapshot=m_snapshot;
      error_message="";

      string validation_error="";
      if(!FTSValidateMarketStructureEngineSnapshot(
            snapshot,
            validation_error))
        {
         error_message=validation_error;
         snapshot.Reset();
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy all committed immutable structure events.                  |
   //+------------------------------------------------------------------+
   int CopyCommittedStructureEvents(
      SFTSCommittedStructureEvent &events[],
      string &error_message)
     {
      ArrayFree(events);
      error_message="";

      const int count=ArraySize(m_committed_structure_events);

      if(count<=0)
         return(0);

      if(ArrayResize(events,count)!=count)
        {
         error_message=
            "Unable to allocate committed structure-event copy.";
         return(-1);
        }

      for(int index=0; index<count; index++)
        {
         string validation_error="";
         if(!m_committed_structure_events[index].Validate(
               validation_error))
           {
            ArrayFree(events);
            error_message=
               StringFormat(
                  "Committed structure event %d is invalid: %s",
                  index,
                  validation_error);
            return(-1);
           }

         events[index]=m_committed_structure_events[index];
        }

      return(count);
     }

   //+------------------------------------------------------------------+
   //| Return latest published Structure event for Confirmation.       |
   //+------------------------------------------------------------------+
   bool GetLatestConfirmationStructureEvent(
      SFTSCommittedStructureEvent &event,
      string                      &error_message) const
     {
      event.Reset();
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Market Structure Engine is not initialized.";
         return(false);
        }

      if(!m_running)
        {
         error_message=
            "Market Structure Engine is not running.";
         return(false);
        }

      int selected_index=-1;
      datetime selected_confirmation_time=0;
      ulong selected_event_id=0;

      const int committed_count=
         ArraySize(m_committed_structure_events);

      for(int index=0;
          index<committed_count;
          index++)
        {
         SFTSCommittedStructureEvent candidate=
            m_committed_structure_events[index];

         if(!candidate.valid ||
            !candidate.immutable ||
            candidate.state!=
               FTS_STRUCTURE_EVENT_STATE_PUBLISHED)
            continue;

         if(candidate.symbol!=m_symbol ||
            candidate.timeframe!=m_timeframe)
            continue;

         if(candidate.break_type!=FTS_BREAK_BOS &&
            candidate.break_type!=FTS_BREAK_CHOCH)
            continue;

         if(candidate.direction==
               FTS_BREAK_DIRECTION_NONE ||
            candidate.confirmation_bar_time<=0 ||
            candidate.analysis_cycle_id==0 ||
            candidate.snapshot_generation==0 ||
            StringLen(candidate.fingerprint)==0)
            continue;

         string validation_error="";
         if(!candidate.Validate(validation_error))
            continue;

         const bool newer_time=
            candidate.confirmation_bar_time>
            selected_confirmation_time;

         const bool deterministic_tie_break=
            candidate.confirmation_bar_time==
               selected_confirmation_time &&
            candidate.event_id>
               selected_event_id;

         if(selected_index<0 ||
            newer_time ||
            deterministic_tie_break)
           {
            selected_index=index;
            selected_confirmation_time=
               candidate.confirmation_bar_time;
            selected_event_id=
               candidate.event_id;
           }
        }

      if(selected_index<0)
        {
         error_message=
            "No published committed Market Structure event is eligible for Confirmation.";
         return(false);
        }

      event=
         m_committed_structure_events[selected_index];

      string validation_error="";
      if(!event.Validate(validation_error))
        {
         error_message=
            "Selected committed Market Structure event is invalid: "+
            validation_error;
         event.Reset();
         return(false);
        }

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Retrieve one immutable event by identifier.                     |
   //+------------------------------------------------------------------+
   bool GetCommittedStructureEvent(
      const ulong event_id,
      SFTSCommittedStructureEvent &event,
      string &error_message)
     {
      event.Reset();
      error_message="";

      if(event_id==0)
        {
         error_message="Committed structure event identifier is zero.";
         return(false);
        }

      for(int index=0;
          index<ArraySize(m_committed_structure_events);
          index++)
        {
         if(m_committed_structure_events[index].event_id!=event_id)
            continue;

         event=m_committed_structure_events[index];

         string validation_error="";
         if(!event.Validate(validation_error))
           {
            event.Reset();
            error_message=validation_error;
            return(false);
           }

         return(true);
        }

      error_message=
         StringFormat(
            "Committed structure event %I64u was not found.",
            event_id);

      return(false);
     }

   int CommittedStructureEventCount() const
     {
      return(ArraySize(m_committed_structure_events));
     }


   bool CommitPendingStructureEvents(
      const ulong analysis_cycle_id,
      const ulong snapshot_generation,
      const datetime commit_time,
      int &committed_count,
      ulong &latest_event_id,
      string &latest_fingerprint,
      string &error_message)
     {
      committed_count=0;
      latest_event_id=0;
      latest_fingerprint="";
      error_message="";

      if(analysis_cycle_id==0 || snapshot_generation==0 ||
         commit_time<=0)
        {
         error_message="Structure-event commit identity is invalid.";
         return(false);
        }

      if(analysis_cycle_id!=m_bound_analysis_cycle_id ||
         snapshot_generation!=m_bound_snapshot_generation)
        {
         error_message=
            "Structure-event commit does not match the bound cycle.";
         return(false);
        }

      for(int index=0;
          index<ArraySize(m_pending_structure_events);
          index++)
        {
         SFTSCommittedStructureEvent committed=
            m_pending_structure_events[index];

         if(committed.analysis_cycle_id!=analysis_cycle_id ||
            committed.snapshot_generation!=snapshot_generation)
           {
            error_message=
               "Pending structure event contains mixed-cycle data.";
            return(false);
           }

         bool already_committed=false;

         for(int committed_index=0;
             committed_index<ArraySize(m_committed_structure_events);
             committed_index++)
           {
            if(m_committed_structure_events[committed_index].fingerprint==
               committed.fingerprint)
              {
               already_committed=true;
               latest_event_id=
                  m_committed_structure_events[committed_index].event_id;
               latest_fingerprint=committed.fingerprint;
               break;
              }
           }

         if(already_committed)
            continue;

         committed.commit_time=commit_time;
         committed.state=FTS_STRUCTURE_EVENT_STATE_COMMITTED;
         committed.message="Structure event committed by closed-bar runtime.";

         string validation_error="";
         if(!committed.Validate(validation_error))
           {
            error_message=validation_error;
            return(false);
           }

         const int new_size=
            ArraySize(m_committed_structure_events)+1;

         if(ArrayResize(
               m_committed_structure_events,
               new_size)!=new_size)
           {
            error_message=
               "Unable to allocate committed structure-event storage.";
            return(false);
           }

         m_committed_structure_events[new_size-1]=committed;

         const string event_code=
            committed.break_type==FTS_BREAK_BOS ?
            "MARKET_STRUCTURE_BOS_COMMITTED" :
            "MARKET_STRUCTURE_CHOCH_COMMITTED";

         committed.publication_payload=
            BuildCommittedEventPayload(committed);

         m_committed_structure_events[new_size-1]=committed;

         // Program 5, Phase 08: publish through the dedicated, fingerprint-deduplicated
         // PublishCommittedStructureEvent() helper (Core/FTS_EventBus.mqh) instead of the generic
         // FTS_EVENT_CUSTOM broadcast this call site previously used exclusively -- bringing structure
         // events in line with the typed-committed-event pattern every other activated engine (FVG,
         // MarketContext, Previous-Levels) already uses, and giving future subscribers a real
         // FTS_EVENT_STRUCTURE_COMMITTED event type to filter on instead of string-matching a custom
         // event's text payload.
         if(m_config.publish_events &&
            m_event_bus != NULL)
           {
            SFTSEvent structure_event;
            structure_event.Reset();

            structure_event.priority =
               FTS_EVENT_PRIORITY_NORMAL;

            structure_event.dispatch_mode =
               FTS_EVENT_DISPATCH_SYNCHRONOUS;

            structure_event.source =
               "MarketStructureEngine";

            structure_event.symbol =
               m_symbol;

            structure_event.timeframe =
               m_timeframe;

            structure_event.datetime_value_1 =
               committed.confirmation_bar_time;

            structure_event.double_value_1 =
               committed.confirmation_price;

            structure_event.integer_value_1 =
               (long)committed.event_id;

            structure_event.integer_value_2 =
               (long)committed.break_type;

            structure_event.text_value_2 =
               StringFormat(
                  "%s|%s",
                  event_code,
                  committed.publication_payload);

            bool duplicate_suppressed =
               false;

            string publish_error =
               "";

            if(!m_event_bus.PublishCommittedStructureEvent(
                  committed.fingerprint,
                  structure_event,
                  duplicate_suppressed,
                  publish_error))
              {
               error_message =
                  "Committed structure event could not be published: "+
                  publish_error;

               return(false);
              }
           }

         m_committed_structure_events[new_size-1].state=
            FTS_STRUCTURE_EVENT_STATE_PUBLISHED;

         m_committed_structure_events[new_size-1].message=
            "Immutable structure event published through Event Bus.";

         committed_count++;
         latest_event_id=committed.event_id;
         latest_fingerprint=committed.fingerprint;
        }

      ArrayResize(m_pending_structure_events,0);

      UpdateSnapshot();

      if(m_snapshot.latest_committed_event_id>0)
        {
         latest_event_id=m_snapshot.latest_committed_event_id;
         latest_fingerprint=
            m_snapshot.latest_committed_event.fingerprint;
        }

      if(committed_count>0)
        {
         if(!PublishStructureEvent(
               "MARKET_STRUCTURE_SNAPSHOT_COMMITTED",
               commit_time,
               (double)m_snapshot.committed_event_count,
               (long)m_snapshot.snapshot_generation,
               StringFormat(
                  "generation=%I64u committed=%d pending=%d latest_event=%I64u trend=%d internal_trend=%d",
                  m_snapshot.snapshot_generation,
                  m_snapshot.committed_event_count,
                  m_snapshot.pending_event_count,
                  m_snapshot.latest_committed_event_id,
                  (int)m_snapshot.trend,
                  (int)m_snapshot.internal_trend)))
           {
            error_message=
               "Runtime snapshot event could not be published.";
            return(false);
           }
        }

      return(true);
     }

   void RejectPendingStructureEvents(
      const ulong analysis_cycle_id)
     {
      if(analysis_cycle_id==0 ||
         analysis_cycle_id!=m_bound_analysis_cycle_id)
         return;

      ArrayResize(m_pending_structure_events,0);
     }

 };
  
  //+------------------------------------------------------------------+
//| Persistent swing-history query result.                           |
//+------------------------------------------------------------------+
struct SFTSMarketStructureSwingHistory
  {
   SFTSSwingPoint swings[];

   int            copied_count;

   datetime       first_time;
   datetime       last_time;

   bool           valid;

   string         error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(swings);

      copied_count =
         0;

      first_time =
         0;

      last_time =
         0;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one swing exists.                                |
   //+------------------------------------------------------------------+
   bool HasSwing(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < copied_count &&
         index < ArraySize(swings));
     }
  };

//+------------------------------------------------------------------+
//| Persistent break-history query result.                           |
//+------------------------------------------------------------------+
struct SFTSMarketStructureBreakHistory
  {
   SFTSStructureBreakEvent breaks[];

   int                     copied_count;

   datetime                first_time;
   datetime                last_time;

   bool                    valid;

   string                  error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      ArrayFree(breaks);

      copied_count =
         0;

      first_time =
         0;

      last_time =
         0;

      valid =
         false;

      error_message =
         "";
     }

   //+------------------------------------------------------------------+
   //| Return whether one break exists.                                |
   //+------------------------------------------------------------------+
   bool HasBreak(
      const int index)
     {
      return(
         valid &&
         index >= 0 &&
         index < copied_count &&
         index < ArraySize(breaks));
     }
  };

//+------------------------------------------------------------------+
//| Latest structural-state result.                                  |
//+------------------------------------------------------------------+
struct SFTSMarketStructureStateResult
  {
   string                       symbol;
   ENUM_TIMEFRAMES              timeframe;

   ENUM_FTS_MARKET_TREND        trend;

   SFTSSwingPoint               latest_swing_high;
   SFTSSwingPoint               latest_swing_low;
   SFTSStructureBreakEvent      latest_break;

   bool                         has_swing_high;
   bool                         has_swing_low;
   bool                         has_break;

   bool                         bullish;
   bool                         bearish;
   bool                         ranging;
   bool                         directional;
   bool                         operational;
   bool                         valid;

   string                       error_message;

   //+------------------------------------------------------------------+
   //| Reset result.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      symbol =
         "";

      timeframe =
         PERIOD_CURRENT;

      trend =
         FTS_TREND_UNKNOWN;

      latest_swing_high.Reset();
      latest_swing_low.Reset();
      latest_break.Reset();

      has_swing_high =
         false;

      has_swing_low =
         false;

      has_break =
         false;

      bullish =
         false;

      bearish =
         false;

      ranging =
         false;

      directional =
         false;

      operational =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Complete Market Structure diagnostic report.                    |
//+------------------------------------------------------------------+
struct SFTSMarketStructureDiagnosticReport
  {
   SFTSMarketStructureEngineSnapshot snapshot;
   SFTSMarketStructureStatistics     statistics;
   SFTSMarketStructureConfig         configuration;

   ENUM_FTS_MODULE_HEALTH            module_health;

   string                            health_message;
   string                            summary_text;

   bool                              snapshot_consistent;
   bool                              statistics_consistent;
   bool                              swing_history_consistent;
   bool                              break_history_consistent;

   bool                              operational;
   bool                              valid;

   string                            error_message;

   //+------------------------------------------------------------------+
   //| Reset report.                                                    |
   //+------------------------------------------------------------------+
   void Reset()
     {
      snapshot.Reset();
      statistics.Reset();
      configuration.SetDefaults();

      module_health =
         FTS_MODULE_HEALTH_UNHEALTHY;

      health_message =
         "";

      summary_text =
         "";

      snapshot_consistent =
         false;

      statistics_consistent =
         false;

      swing_history_consistent =
         false;

      break_history_consistent =
         false;

      operational =
         false;

      valid =
         false;

      error_message =
         "";
     }
  };

//+------------------------------------------------------------------+
//| Validate Market Structure configuration completely.             |
//+------------------------------------------------------------------+
bool FTSValidateMarketStructureConfiguration(
   SFTSMarketStructureConfig &configuration,
   string                    &error_message)
  {
   error_message =
      "";

   if(!configuration.Validate(
         error_message))
      return(false);

   if(configuration.equal_point_tolerance < 0)
     {
      error_message =
         "Equal-point tolerance cannot be negative.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate cumulative Market Structure statistics.                |
//+------------------------------------------------------------------+
bool FTSValidateMarketStructureStatistics(
   SFTSMarketStructureStatistics &statistics,
   string                        &error_message)
  {
   error_message =
      "";

   if(statistics.highs_found+
      statistics.lows_found !=
      statistics.swings_found)
     {
      error_message =
         StringFormat(
            "Swing statistics are inconsistent: swings=%I64u highs=%I64u lows=%I64u.",
            statistics.swings_found,
            statistics.highs_found,
            statistics.lows_found);

      return(false);
     }

   const ulong classified_internal_pivots =
      statistics.internal_HH+
      statistics.internal_HL+
      statistics.internal_LH+
      statistics.internal_LL+
      statistics.internal_equal_highs+
      statistics.internal_equal_lows;

   if(classified_internal_pivots >
      statistics.internal_pivots_found)
     {
      error_message =
         StringFormat(
            "Classified internal-pivot count exceeds total internal pivots: classified=%I64u pivots=%I64u.",
            classified_internal_pivots,
            statistics.internal_pivots_found);

      return(false);
     }

   const ulong classified_swings =
      statistics.HH+
      statistics.HL+
      statistics.LH+
      statistics.LL+
      statistics.equal_highs+
      statistics.equal_lows;

   if(classified_swings >
      statistics.swings_found)
     {
      error_message =
         StringFormat(
            "Classified swing count exceeds total swings: classified=%I64u swings=%I64u.",
            classified_swings,
            statistics.swings_found);

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate extended Engine snapshot.                               |
//+------------------------------------------------------------------+
bool FTSValidateMarketStructureEngineSnapshot(
   SFTSMarketStructureEngineSnapshot &snapshot,
   string                            &error_message)
  {
   error_message =
      "";

   if(snapshot.persistent_internal_pivot_count < 0 ||
      snapshot.persistent_swing_count < 0 ||
      snapshot.persistent_break_count < 0 ||
      snapshot.latest_scan_internal_pivot_count < 0 ||
      snapshot.latest_scan_swing_count < 0 ||
      snapshot.latest_scan_break_count < 0)
     {
      error_message =
         "Market Structure snapshot contains a negative count.";

      return(false);
     }

   if(snapshot.persistent_internal_pivot_count >
      FTS_MAX_STRUCTURE_POINTS)
     {
      error_message =
         "Persistent internal-pivot count exceeds structural capacity.";

      return(false);
     }

   if(snapshot.persistent_swing_count >
      FTS_MAX_STRUCTURE_POINTS)
     {
      error_message =
         "Persistent swing count exceeds structural capacity.";

      return(false);
     }

   if(snapshot.persistent_break_count >
      FTS_MAX_STRUCTURE_POINTS)
     {
      error_message =
         "Persistent break count exceeds structural capacity.";

      return(false);
     }

   if(snapshot.internal_higher_high_count < 0 ||
      snapshot.internal_higher_low_count < 0 ||
      snapshot.internal_lower_high_count < 0 ||
      snapshot.internal_lower_low_count < 0 ||
      snapshot.internal_equal_high_count < 0 ||
      snapshot.internal_equal_low_count < 0 ||
      snapshot.higher_high_count < 0 ||
      snapshot.higher_low_count < 0 ||
      snapshot.lower_high_count < 0 ||
      snapshot.lower_low_count < 0 ||
      snapshot.equal_high_count < 0 ||
      snapshot.equal_low_count < 0 ||
      snapshot.bos_count < 0 ||
      snapshot.choch_count < 0)
     {
      error_message =
         "Market Structure snapshot contains a negative classification count.";

      return(false);
     }

   if(snapshot.configured)
     {
      if(StringLen(
            snapshot.symbol) == 0)
        {
         error_message =
            "Configured Market Structure snapshot has an empty symbol.";

         return(false);
        }

      if(!FTSIsValidTimeframe(
            snapshot.timeframe))
        {
         error_message =
            "Configured Market Structure snapshot has an invalid timeframe.";

         return(false);
        }
     }

   if(snapshot.trend!=FTS_TREND_UNKNOWN &&
      snapshot.trend!=FTS_TREND_BULLISH &&
      snapshot.trend!=FTS_TREND_BEARISH &&
      snapshot.trend!=FTS_TREND_RANGE)
     {
      error_message="Market Structure snapshot trend is invalid.";
      return(false);
     }

   if(snapshot.internal_trend!=FTS_TREND_UNKNOWN &&
      snapshot.internal_trend!=FTS_TREND_BULLISH &&
      snapshot.internal_trend!=FTS_TREND_BEARISH &&
      snapshot.internal_trend!=FTS_TREND_RANGE)
     {
      error_message="Internal Market Structure snapshot trend is invalid.";
      return(false);
     }

   if(!snapshot.runtime_optimization.valid)
     {
      error_message=
         "Market Structure runtime optimization state is invalid.";
      return(false);
     }

   if(snapshot.runtime_optimization.last_processed_closed_bar_time<0 ||
      snapshot.runtime_optimization.last_cache_validation_time<0 ||
      snapshot.runtime_optimization.last_reconstruction_time<0)
     {
      error_message=
         "Market Structure runtime optimization timestamps are invalid.";
      return(false);
     }

   if(!snapshot.immutable)
     {
      error_message="Market Structure snapshot is not immutable.";
      return(false);
     }

   if(snapshot.pending_event_count<0 ||
      snapshot.committed_event_count<0)
     {
      error_message="Market Structure snapshot event counts are invalid.";
      return(false);
     }

   if(snapshot.latest_committed_event_id>0)
     {
      string committed_error="";
      if(!snapshot.latest_committed_event.Validate(committed_error))
        {
         error_message=
            "Latest committed structure event is invalid: "+
            committed_error;
         return(false);
        }

      string geometry_error="";
      if(!snapshot.latest_visualization_geometry.Validate(geometry_error))
        {
         error_message=
            "Latest visualization geometry is invalid: "+
            geometry_error;
         return(false);
        }
     }

   if(snapshot.latest_internal_event_id>0)
     {
      string internal_event_error="";
      if(!snapshot.latest_internal_event.Validate(internal_event_error) ||
         snapshot.latest_internal_event.ownership!=FTS_PIVOT_OWNER_INTERNAL)
        {
         error_message=
            "Latest internal structure event is invalid: "+
            internal_event_error;
         return(false);
        }
     }

   if(snapshot.latest_swing_event_id>0)
     {
      string swing_event_error="";
      if(!snapshot.latest_swing_event.Validate(swing_event_error) ||
         snapshot.latest_swing_event.ownership!=FTS_PIVOT_OWNER_SWING)
        {
         error_message=
            "Latest swing structure event is invalid: "+
            swing_event_error;
         return(false);
        }
     }

   if(snapshot.running &&
      !snapshot.initialized)
     {
      error_message =
         "Running Market Structure snapshot is not initialized.";

      return(false);
     }

   if(snapshot.operational &&
      (!snapshot.initialized ||
       !snapshot.running ||
       !snapshot.valid))
     {
      error_message =
         "Operational Market Structure snapshot must be initialized, running, and valid.";

      return(false);
     }

   if(snapshot.persistent_swing_count == 0 &&
      snapshot.latest_structure_time > 0)
     {
      error_message =
         "Snapshot has a latest structure time without persistent swings.";

      return(false);
     }

   if((snapshot.persistent_break_count+
       snapshot.persistent_internal_break_count) == 0 &&
      snapshot.latest_break_time > 0)
     {
      error_message =
         "Snapshot has a latest break time without persistent breaks.";

      return(false);
     }

   if(snapshot.persistent_swing_count > 0 &&
      snapshot.latest_structure_time <= 0)
     {
      error_message =
         "Snapshot has persistent swings but no latest structure timestamp.";

      return(false);
     }

   if((snapshot.persistent_break_count+
       snapshot.persistent_internal_break_count) > 0 &&
      snapshot.latest_break_time <= 0)
     {
      error_message =
         "Snapshot has persistent breaks but no latest break timestamp.";

      return(false);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate persistent swing history.                               |
//+------------------------------------------------------------------+
bool FTSValidateMarketStructureSwingHistory(
   SFTSSwingPoint &swings[],
   const int       swing_count,
   string         &error_message)
  {
   error_message =
      "";

   if(swing_count < 0 ||
      swing_count >
         ArraySize(swings))
     {
      error_message =
         "Persistent swing history has an invalid count.";

      return(false);
     }

   if(swing_count >
      FTS_MAX_STRUCTURE_POINTS)
     {
      error_message =
         "Persistent swing history exceeds structural capacity.";

      return(false);
     }

   datetime previous_time =
      0;

   for(int i = 0;
       i < swing_count;
       i++)
     {
      string point_error =
         "";

      if(!FTSValidateSwingPoint(
            swings[i],
            point_error))
        {
         error_message =
            StringFormat(
               "Persistent swing %d is invalid: %s",
               i,
               point_error);

         return(false);
        }

      if(i > 0 &&
         swings[i].time <
            previous_time)
        {
         error_message =
            StringFormat(
               "Persistent swings are not chronological at indexes %d and %d.",
               i-1,
               i);

         return(false);
        }

      if(i > 0 &&
         swings[i].time ==
            swings[i-1].time &&
         swings[i].type ==
            swings[i-1].type)
        {
         error_message =
            StringFormat(
               "Persistent history contains duplicate same-side swings at indexes %d and %d.",
               i-1,
               i);

         return(false);
        }

      previous_time =
         swings[i].time;
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Validate persistent break history.                               |
//+------------------------------------------------------------------+
bool FTSValidateMarketStructureBreakHistory(
   SFTSStructureBreakEvent &breaks[],
   const int                break_count,
   string                  &error_message)
  {
   error_message =
      "";

   if(break_count < 0 ||
      break_count >
         ArraySize(breaks))
     {
      error_message =
         "Persistent break history has an invalid count.";

      return(false);
     }

   if(break_count >
      FTS_MAX_STRUCTURE_POINTS)
     {
      error_message =
         "Persistent break history exceeds structural capacity.";

      return(false);
     }

   datetime previous_break_time =
      0;

   for(int i = 0;
       i < break_count;
       i++)
     {
      string event_error =
         "";

      if(!FTSValidateStructureBreakEvent(
            breaks[i],
            event_error))
        {
         error_message =
            StringFormat(
               "Persistent break %d is invalid: %s",
               i,
               event_error);

         return(false);
        }

      if(i > 0 &&
         breaks[i].break_time <
            previous_break_time)
        {
         error_message =
            StringFormat(
               "Persistent breaks are not chronological at indexes %d and %d.",
               i-1,
               i);

         return(false);
        }

      for(int previous = 0;
          previous < i;
          previous++)
        {
         if(breaks[previous].broken_swing.time !=
            breaks[i].broken_swing.time)
            continue;

         if(breaks[previous].broken_swing.type !=
            breaks[i].broken_swing.type)
            continue;

         if(breaks[previous].direction !=
            breaks[i].direction)
            continue;

         error_message =
            StringFormat(
               "Persistent break history contains repeated breaks of one swing at indexes %d and %d.",
               previous,
               i);

         return(false);
        }

      previous_break_time =
         breaks[i].break_time;
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| Return whether trend is directional.                             |
//+------------------------------------------------------------------+
bool FTSIsDirectionalMarketStructureTrend(
   const ENUM_FTS_MARKET_TREND trend)
  {
   return(
      trend == FTS_TREND_BULLISH ||
      trend == FTS_TREND_BEARISH);
  }

//+------------------------------------------------------------------+
//| Return whether trend is bullish.                                 |
//+------------------------------------------------------------------+
bool FTSIsBullishMarketStructureTrend(
   const ENUM_FTS_MARKET_TREND trend)
  {
   return(
      trend ==
      FTS_TREND_BULLISH);
  }

//+------------------------------------------------------------------+
//| Return whether trend is bearish.                                 |
//+------------------------------------------------------------------+
bool FTSIsBearishMarketStructureTrend(
   const ENUM_FTS_MARKET_TREND trend)
  {
   return(
      trend ==
      FTS_TREND_BEARISH);
  }

//+------------------------------------------------------------------+
//| Non-owning downstream Market Structure query facade.            |
//+------------------------------------------------------------------+
class CFTSMarketStructureQueryFacade
  {
private:
   CFTSMarketStructureEngine *m_engine;

   bool                       m_initialized;

   //+------------------------------------------------------------------+
   //| Validate facade and Engine state.                               |
   //+------------------------------------------------------------------+
   bool ValidateState(
      const bool require_running,
      string    &error_message)
     {
      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Market Structure Query facade is not initialized.";

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Market Structure Engine is not initialized.";

         return(false);
        }

      if(require_running &&
         !m_engine.IsRunning())
        {
         error_message =
            "Market Structure Engine is not running.";

         return(false);
        }

      if(!m_engine.IsValid())
        {
         error_message =
            "Market Structure Engine is invalid.";

         return(false);
        }

      return(true);
     }

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSMarketStructureQueryFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize with externally owned Engine.                        |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSMarketStructureEngine *engine,
      string                    &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Market Structure Query facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Market Structure Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Market Structure Engine must be initialized before its Query facade.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detach facade.                                                  |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return facade state.                                            |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(
         m_initialized &&
         m_engine != NULL);
     }

   //+------------------------------------------------------------------+
   //| Build latest complete structure state.                          |
   //+------------------------------------------------------------------+
   bool GetState(
      SFTSMarketStructureStateResult &result,
      string                         &error_message)
     {
      result.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
        {
         result.error_message =
            error_message;

         return(false);
        }

      const SFTSMarketStructureEngineSnapshot snapshot =
         m_engine.Snapshot();

      result.symbol =
         snapshot.symbol;

      result.timeframe =
         snapshot.timeframe;

      result.trend =
         snapshot.trend;

      result.operational =
         snapshot.operational;

      string swing_error =
         "";

      result.has_swing_high =
         m_engine.GetLatestSwing(
            FTS_SWING_HIGH,
            result.latest_swing_high,
            swing_error);

      swing_error =
         "";

      result.has_swing_low =
         m_engine.GetLatestSwing(
            FTS_SWING_LOW,
            result.latest_swing_low,
            swing_error);

      string break_error =
         "";

      result.has_break =
         m_engine.GetLatestBreak(
            result.latest_break,
            break_error);

      result.bullish =
         result.trend ==
         FTS_TREND_BULLISH;

      result.bearish =
         result.trend ==
         FTS_TREND_BEARISH;

      result.ranging =
         result.trend ==
         FTS_TREND_RANGE;

      result.directional =
         result.bullish ||
         result.bearish;

      result.valid =
         snapshot.valid &&
         result.has_swing_high &&
         result.has_swing_low;

      if(!result.valid)
        {
         error_message =
            StringFormat(
               "Incomplete Market Structure state: high=%s low=%s break=%s trend=%s operational=%s.",
               result.has_swing_high ?
                  "true" :
                  "false",
               result.has_swing_low ?
                  "true" :
                  "false",
               result.has_break ?
                  "true" :
                  "false",
               FTSMarketTrendToString(
                  result.trend),
               result.operational ?
                  "true" :
                  "false");

         result.error_message =
            error_message;

         return(false);
        }

      result.error_message =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return latest swing high.                                       |
   //+------------------------------------------------------------------+
   bool GetLatestSwingHigh(
      SFTSSwingPoint &point,
      string         &error_message)
     {
      point.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetLatestSwing(
            FTS_SWING_HIGH,
            point,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest swing low.                                        |
   //+------------------------------------------------------------------+
   bool GetLatestSwingLow(
      SFTSSwingPoint &point,
      string         &error_message)
     {
      point.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetLatestSwing(
            FTS_SWING_LOW,
            point,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return latest structural break.                                |
   //+------------------------------------------------------------------+
   bool GetLatestBreak(
      SFTSStructureBreakEvent &event,
      string                  &error_message)
     {
      event.Reset();

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      return(
         m_engine.GetLatestBreak(
            event,
            error_message));
     }

   //+------------------------------------------------------------------+
   //| Return whether current structure is bullish and operational.    |
   //+------------------------------------------------------------------+
   bool IsBullish(
      bool   &bullish,
      string &error_message)
     {
      bullish =
         false;

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      const SFTSMarketStructureEngineSnapshot snapshot =
         m_engine.Snapshot();

      if(!snapshot.operational)
        {
         error_message =
            "Market Structure Engine is not operational.";

         return(false);
        }

      bullish =
         snapshot.trend ==
         FTS_TREND_BULLISH;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return whether current structure is bearish and operational.    |
   //+------------------------------------------------------------------+
   bool IsBearish(
      bool   &bearish,
      string &error_message)
     {
      bearish =
         false;

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      const SFTSMarketStructureEngineSnapshot snapshot =
         m_engine.Snapshot();

      if(!snapshot.operational)
        {
         error_message =
            "Market Structure Engine is not operational.";

         return(false);
        }

      bearish =
         snapshot.trend ==
         FTS_TREND_BEARISH;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Require directional structure.                                 |
   //+------------------------------------------------------------------+
   bool GetDirectionalTrend(
      ENUM_FTS_MARKET_TREND &trend,
      string                &error_message)
     {
      trend =
         FTS_TREND_UNKNOWN;

      error_message =
         "";

      if(!ValidateState(
            true,
            error_message))
         return(false);

      const SFTSMarketStructureEngineSnapshot snapshot =
         m_engine.Snapshot();

      if(!snapshot.operational)
        {
         error_message =
            "Market Structure Engine is not operational.";

         return(false);
        }

      if(!FTSIsDirectionalMarketStructureTrend(
            snapshot.trend))
        {
         error_message =
            StringFormat(
               "Market structure is not directional. Trend=%s.",
               FTSMarketTrendToString(
                  snapshot.trend));

         return(false);
        }

      trend =
         snapshot.trend;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent swing history.                         |
   //+------------------------------------------------------------------+
   bool CopySwingHistory(
      SFTSMarketStructureSwingHistory &history,
      string                          &error_message)
     {
      history.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.CopySwings(
            history.swings,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateMarketStructureSwingHistory(
            history.swings,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      history.first_time =
         history.swings[0].time;

      history.last_time =
         history.swings[
            history.copied_count-1].time;

      history.valid =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Copy complete persistent break history.                         |
   //+------------------------------------------------------------------+
   bool CopyBreakHistory(
      SFTSMarketStructureBreakHistory &history,
      string                          &error_message)
     {
      history.Reset();

      error_message =
         "";

      if(!ValidateState(
            false,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.CopyBreaks(
            history.breaks,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      if(!FTSValidateMarketStructureBreakHistory(
            history.breaks,
            history.copied_count,
            error_message))
        {
         history.error_message =
            error_message;

         return(false);
        }

      history.first_time =
         history.breaks[0].break_time;

      history.last_time =
         history.breaks[
            history.copied_count-1].break_time;

      history.valid =
         true;

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Non-owning Market Structure diagnostics facade.                 |
//+------------------------------------------------------------------+
class CFTSMarketStructureDiagnosticsFacade
  {
private:
   CFTSMarketStructureEngine *m_engine;

   bool                       m_initialized;

public:
   //+------------------------------------------------------------------+
   //| Constructor.                                                    |
   //+------------------------------------------------------------------+
   CFTSMarketStructureDiagnosticsFacade()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Initialize diagnostics facade.                                  |
   //+------------------------------------------------------------------+
   bool Initialize(
      CFTSMarketStructureEngine *engine,
      string                    &error_message)
     {
      error_message =
         "";

      if(m_initialized)
        {
         error_message =
            "Market Structure Diagnostics facade is already initialized.";

         return(false);
        }

      if(engine == NULL)
        {
         error_message =
            "Market Structure Engine pointer cannot be null.";

         return(false);
        }

      if(!engine.IsInitialized())
        {
         error_message =
            "Market Structure Engine must be initialized before diagnostics.";

         return(false);
        }

      m_engine =
         engine;

      m_initialized =
         true;

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Detach diagnostics facade.                                      |
   //+------------------------------------------------------------------+
   void Shutdown()
     {
      m_engine =
         NULL;

      m_initialized =
         false;
     }

   //+------------------------------------------------------------------+
   //| Return initialization state.                                    |
   //+------------------------------------------------------------------+
   bool IsInitialized()
     {
      return(
         m_initialized &&
         m_engine != NULL);
     }

   //+------------------------------------------------------------------+
   //| Build complete diagnostic report.                              |
   //+------------------------------------------------------------------+
   bool BuildReport(
      SFTSMarketStructureDiagnosticReport &report,
      string                              &error_message)
     {
      report.Reset();

      error_message =
         "";

      if(!m_initialized ||
         m_engine == NULL)
        {
         error_message =
            "Market Structure Diagnostics facade is not initialized.";

         report.error_message =
            error_message;

         return(false);
        }

      if(!m_engine.IsInitialized())
        {
         error_message =
            "Market Structure Engine is not initialized.";

         report.error_message =
            error_message;

         return(false);
        }

      report.snapshot =
         m_engine.Snapshot();

      report.statistics =
         m_engine.Statistics();

      report.configuration =
         m_engine.Configuration();

      report.module_health =
         m_engine.HealthCheck(
            report.health_message);

      report.summary_text =
         m_engine.SummaryText();

      string snapshot_error =
         "";

      report.snapshot_consistent =
         FTSValidateMarketStructureEngineSnapshot(
            report.snapshot,
            snapshot_error);

      if(!report.snapshot_consistent)
        {
         error_message =
            snapshot_error;

         report.error_message =
            error_message;

         return(false);
        }

      string statistics_error =
         "";

      report.statistics_consistent =
         FTSValidateMarketStructureStatistics(
            report.statistics,
            statistics_error);

      if(!report.statistics_consistent)
        {
         error_message =
            statistics_error;

         report.error_message =
            error_message;

         return(false);
        }

      SFTSSwingPoint swings[];

      int swing_count =
         0;

      string swing_error =
         "";

      if(report.snapshot.persistent_swing_count > 0)
        {
         if(!m_engine.CopySwings(
               swings,
               swing_count,
               swing_error))
           {
            ArrayFree(swings);

            error_message =
               swing_error;

            report.error_message =
               error_message;

            return(false);
           }

         report.swing_history_consistent =
            FTSValidateMarketStructureSwingHistory(
               swings,
               swing_count,
               swing_error);

         ArrayFree(swings);

         if(!report.swing_history_consistent)
           {
            error_message =
               swing_error;

            report.error_message =
               error_message;

            return(false);
           }
        }
      else
        {
         report.swing_history_consistent =
            true;
        }

      SFTSStructureBreakEvent breaks[];

      int break_count =
         0;

      string break_error =
         "";

      if(report.snapshot.persistent_break_count > 0)
        {
         if(!m_engine.CopyBreaks(
               breaks,
               break_count,
               break_error))
           {
            ArrayFree(breaks);

            error_message =
               break_error;

            report.error_message =
               error_message;

            return(false);
           }

         report.break_history_consistent =
            FTSValidateMarketStructureBreakHistory(
               breaks,
               break_count,
               break_error);

         ArrayFree(breaks);

         if(!report.break_history_consistent)
           {
            error_message =
               break_error;

            report.error_message =
               error_message;

            return(false);
           }
        }
      else
        {
         report.break_history_consistent =
            true;
        }

      report.operational =
         report.snapshot.operational &&
         report.module_health ==
            FTS_MODULE_HEALTH_HEALTHY;

      report.valid =
         report.snapshot.valid &&
         report.snapshot_consistent &&
         report.statistics_consistent &&
         report.swing_history_consistent &&
         report.break_history_consistent &&
         StringLen(
            report.summary_text) > 0;

      if(!report.valid)
        {
         error_message =
            StringFormat(
               "Market Structure diagnostic report is invalid: "
               "snapshot=%s statistics=%s swings=%s breaks=%s "
               "snapshot_valid=%s health=%d.",
               report.snapshot_consistent ?
                  "true" :
                  "false",
               report.statistics_consistent ?
                  "true" :
                  "false",
               report.swing_history_consistent ?
                  "true" :
                  "false",
               report.break_history_consistent ?
                  "true" :
                  "false",
               report.snapshot.valid ?
                  "true" :
                  "false",
               (int)report.module_health);

         report.error_message =
            error_message;

         return(false);
        }

      report.error_message =
         "";

      return(true);
     }

   //+------------------------------------------------------------------+
   //| Return readable diagnostic report.                              |
   //+------------------------------------------------------------------+
   string ReportText(
      SFTSMarketStructureDiagnosticReport &report)
     {
      return(
         StringFormat(
            "operational=%s valid=%s health=%d health_message=%s "
            "snapshot_consistent=%s statistics_consistent=%s "
            "swing_history_consistent=%s break_history_consistent=%s | %s",
            report.operational ?
               "true" :
               "false",
            report.valid ?
               "true" :
               "false",
            (int)report.module_health,
            report.health_message,
            report.snapshot_consistent ?
               "true" :
               "false",
            report.statistics_consistent ?
               "true" :
               "false",
            report.swing_history_consistent ?
               "true" :
               "false",
            report.break_history_consistent ?
               "true" :
               "false",
            report.summary_text));
     }


  };
#endif