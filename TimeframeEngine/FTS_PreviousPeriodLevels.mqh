//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_PreviousPeriodLevels.mqh                            |
//+------------------------------------------------------------------+
#ifndef FTS_PREVIOUS_PERIOD_LEVELS_MQH
#define FTS_PREVIOUS_PERIOD_LEVELS_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>

#define FTS_PREVIOUS_LEVELS_VERSION          "1.00"
#define FTS_PREVIOUS_LEVELS_EPSILON   0.00000001

//+------------------------------------------------------------------+
//| Supported previous-period classification.                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_PREVIOUS_PERIOD_TYPE
  {
   FTS_PREVIOUS_PERIOD_NONE=0,
   FTS_PREVIOUS_PERIOD_DAILY,
   FTS_PREVIOUS_PERIOD_WEEKLY,
   FTS_PREVIOUS_PERIOD_MONTHLY
  };

//+------------------------------------------------------------------+
//| One completed previous-period high/low pair.                     |
//+------------------------------------------------------------------+
struct SFTSPreviousPeriodLevel
  {
   ENUM_FTS_PREVIOUS_PERIOD_TYPE period_type;
   ENUM_TIMEFRAMES source_timeframe;

   string symbol;

   datetime period_open_time;
   datetime period_close_time;
   datetime generated_time;

   double high;
   double low;

   int source_shift;

   bool completed_period;
   bool synchronized;
   bool current;
   bool valid;

   string fingerprint;
   string error_message;

   void Reset()
     {
      period_type=FTS_PREVIOUS_PERIOD_NONE;
      source_timeframe=PERIOD_CURRENT;
      symbol="";
      period_open_time=0;
      period_close_time=0;
      generated_time=0;
      high=0.0;
      low=0.0;
      source_shift=-1;
      completed_period=false;
      synchronized=false;
      current=false;
      valid=false;
      fingerprint="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         period_type==FTS_PREVIOUS_PERIOD_NONE ||
         source_timeframe==PERIOD_CURRENT ||
         StringLen(symbol)==0 ||
         period_open_time<=0 ||
         period_close_time<=period_open_time ||
         generated_time<=0 ||
         !MathIsValidNumber(high) ||
         !MathIsValidNumber(low) ||
         high<low ||
         source_shift!=1 ||
         !completed_period ||
         !synchronized ||
         !current ||
         StringLen(fingerprint)==0)
        {
         validation_error=
            "Previous-period level contract is invalid.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Aggregate D/W/M snapshot.                                        |
//+------------------------------------------------------------------+
struct SFTSPreviousPeriodLevelsSnapshot
  {
   ulong snapshot_id;
   string symbol;
   datetime generated_time;

   SFTSPreviousPeriodLevel previous_daily;
   SFTSPreviousPeriodLevel previous_weekly;
   SFTSPreviousPeriodLevel previous_monthly;

   bool daily_available;
   bool weekly_available;
   bool monthly_available;

   bool all_required_available;
   bool synchronized;
   bool valid;

   string fingerprint;
   string message;
   string error_message;

   void Reset()
     {
      snapshot_id=0;
      symbol="";
      generated_time=0;
      previous_daily.Reset();
      previous_weekly.Reset();
      previous_monthly.Reset();
      daily_available=false;
      weekly_available=false;
      monthly_available=false;
      all_required_available=false;
      synchronized=false;
      valid=false;
      fingerprint="";
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         snapshot_id==0 ||
         StringLen(symbol)==0 ||
         generated_time<=0 ||
         !synchronized ||
         StringLen(fingerprint)==0)
        {
         validation_error=
            "Previous-period snapshot identity is invalid.";
         return(false);
        }

      string period_error="";

      if(daily_available &&
         !previous_daily.Validate(period_error))
        {
         validation_error=
            "Previous daily levels are invalid: "+
            period_error;
         return(false);
        }

      if(weekly_available &&
         !previous_weekly.Validate(period_error))
        {
         validation_error=
            "Previous weekly levels are invalid: "+
            period_error;
         return(false);
        }

      if(monthly_available &&
         !previous_monthly.Validate(period_error))
        {
         validation_error=
            "Previous monthly levels are invalid: "+
            period_error;
         return(false);
        }

      if(all_required_available &&
         (!daily_available ||
          !weekly_available ||
          !monthly_available))
        {
         validation_error=
            "All-required flag conflicts with availability.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Convert period type to text.                                     |
//+------------------------------------------------------------------+
string FTSPreviousPeriodTypeToString(
   const ENUM_FTS_PREVIOUS_PERIOD_TYPE period_type)
  {
   switch(period_type)
     {
      case FTS_PREVIOUS_PERIOD_DAILY:
         return("DAILY");

      case FTS_PREVIOUS_PERIOD_WEEKLY:
         return("WEEKLY");

      case FTS_PREVIOUS_PERIOD_MONTHLY:
         return("MONTHLY");

      default:
         return("NONE");
     }
  }

//+------------------------------------------------------------------+
//| Resolve period type to explicit terminal timeframe.              |
//+------------------------------------------------------------------+
ENUM_TIMEFRAMES FTSPreviousPeriodTimeframe(
   const ENUM_FTS_PREVIOUS_PERIOD_TYPE period_type)
  {
   switch(period_type)
     {
      case FTS_PREVIOUS_PERIOD_DAILY:
         return(PERIOD_D1);

      case FTS_PREVIOUS_PERIOD_WEEKLY:
         return(PERIOD_W1);

      case FTS_PREVIOUS_PERIOD_MONTHLY:
         return(PERIOD_MN1);

      default:
         return(PERIOD_CURRENT);
     }
  }

//+------------------------------------------------------------------+
//| Build deterministic period-level fingerprint.                    |
//+------------------------------------------------------------------+
string FTSBuildPreviousPeriodFingerprint(
   const string symbol,
   const ENUM_FTS_PREVIOUS_PERIOD_TYPE period_type,
   const datetime period_open_time,
   const datetime period_close_time,
   const double high,
   const double low)
  {
   return(StringFormat(
      "%s|%d|%I64d|%I64d|%.10f|%.10f",
      symbol,
      (int)period_type,
      (long)period_open_time,
      (long)period_close_time,
      high,
      low));
  }

//+------------------------------------------------------------------+
//| Build aggregate snapshot fingerprint.                            |
//+------------------------------------------------------------------+
string FTSBuildPreviousLevelsSnapshotFingerprint(
   const string symbol,
   const string daily_fingerprint,
   const string weekly_fingerprint,
   const string monthly_fingerprint)
  {
   return(StringFormat(
      "%s|D=%s|W=%s|M=%s",
      symbol,
      daily_fingerprint,
      weekly_fingerprint,
      monthly_fingerprint));
  }

//+------------------------------------------------------------------+
//| Previous-period level provider.                                  |
//|                                                                  |
//| Ownership note: this provider is a TimeframeEngine subcomponent.  |
//| It does not introduce another runtime engine or trading feature.  |
//+------------------------------------------------------------------+
class CFTSPreviousPeriodLevels
  {
private:
   string                           m_symbol;
   bool                             m_require_all_periods;
   bool                             m_initialized;

   SFTSPreviousPeriodLevel          m_daily;
   SFTSPreviousPeriodLevel          m_weekly;
   SFTSPreviousPeriodLevel          m_monthly;
   SFTSPreviousPeriodLevelsSnapshot m_snapshot;

   ulong                            m_next_snapshot_id;

   bool EnsureSeriesSynchronized(
      const ENUM_TIMEFRAMES timeframe,
      string &error_message) const
     {
      error_message="";

      long synchronized=0;

      if(!SeriesInfoInteger(
            m_symbol,
            timeframe,
            SERIES_SYNCHRONIZED,
            synchronized))
        {
         error_message=
            StringFormat(
               "Unable to query %s synchronization. Error=%d",
               EnumToString(timeframe),
               GetLastError());
         return(false);
        }

      if(synchronized==0)
        {
         MqlRates warmup[];
         CopyRates(m_symbol,timeframe,1,2,warmup);

         synchronized=0;

         if(!SeriesInfoInteger(
               m_symbol,
               timeframe,
               SERIES_SYNCHRONIZED,
               synchronized) ||
            synchronized==0)
           {
            error_message=
               StringFormat(
                  "%s series is not synchronized.",
                  EnumToString(timeframe));
            return(false);
           }
        }

      return(true);
     }

   bool ReadCompletedPeriod(
      const ENUM_FTS_PREVIOUS_PERIOD_TYPE period_type,
      SFTSPreviousPeriodLevel &level,
      string &error_message) const
     {
      level.Reset();
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Previous-period provider is not initialized.";
         return(false);
        }

      const ENUM_TIMEFRAMES timeframe=
         FTSPreviousPeriodTimeframe(period_type);

      if(timeframe==PERIOD_CURRENT)
        {
         error_message=
            "Previous-period type is invalid.";
         return(false);
        }

      string synchronization_error="";

      if(!EnsureSeriesSynchronized(
            timeframe,
            synchronization_error))
        {
         error_message=synchronization_error;
         return(false);
        }

      MqlRates rates[];
      ArraySetAsSeries(rates,true);

      ResetLastError();

      const int copied=
         CopyRates(
            m_symbol,
            timeframe,
            1,
            1,
            rates);

      if(copied!=1)
        {
         error_message=
            StringFormat(
               "Unable to copy completed %s period. Copied=%d Error=%d",
               FTSPreviousPeriodTypeToString(period_type),
               copied,
               GetLastError());
         return(false);
        }

      const MqlRates source=rates[0];

      if(source.time<=0 ||
         !MathIsValidNumber(source.high) ||
         !MathIsValidNumber(source.low) ||
         source.high<source.low)
        {
         error_message=
            "Completed previous-period bar is invalid.";
         return(false);
        }

      datetime close_time=0;

      if(period_type==FTS_PREVIOUS_PERIOD_MONTHLY)
        {
         MqlRates current_period[];
         ArraySetAsSeries(current_period,true);

         const int current_copied=
            CopyRates(
               m_symbol,
               timeframe,
               0,
               1,
               current_period);

         if(current_copied==1 &&
            current_period[0].time>source.time)
            close_time=current_period[0].time;
        }
      else
        {
         const int seconds=
            PeriodSeconds(timeframe);

         if(seconds>0)
            close_time=source.time+seconds;
        }

      if(close_time<=source.time)
        {
         error_message=
            "Unable to resolve completed period close time.";
         return(false);
        }

      level.period_type=period_type;
      level.source_timeframe=timeframe;
      level.symbol=m_symbol;
      level.period_open_time=source.time;
      level.period_close_time=close_time;
      level.generated_time=TimeCurrent();
      level.high=source.high;
      level.low=source.low;
      level.source_shift=1;
      level.completed_period=true;
      level.synchronized=true;
      level.current=true;
      level.valid=true;
      level.fingerprint=
         FTSBuildPreviousPeriodFingerprint(
            level.symbol,
            level.period_type,
            level.period_open_time,
            level.period_close_time,
            level.high,
            level.low);

      string validation_error="";

      if(!level.Validate(validation_error))
        {
         error_message=validation_error;
         level.Reset();
         return(false);
        }

      return(true);
     }

   void RebuildSnapshot()
     {
      m_snapshot.Reset();
      m_snapshot.snapshot_id=m_next_snapshot_id++;
      m_snapshot.symbol=m_symbol;
      m_snapshot.generated_time=TimeCurrent();

      m_snapshot.previous_daily=m_daily;
      m_snapshot.previous_weekly=m_weekly;
      m_snapshot.previous_monthly=m_monthly;

      m_snapshot.daily_available=m_daily.valid;
      m_snapshot.weekly_available=m_weekly.valid;
      m_snapshot.monthly_available=m_monthly.valid;

      m_snapshot.all_required_available=
         m_snapshot.daily_available &&
         m_snapshot.weekly_available &&
         m_snapshot.monthly_available;

      m_snapshot.synchronized=
         (!m_snapshot.daily_available ||
          m_snapshot.previous_daily.synchronized) &&
         (!m_snapshot.weekly_available ||
          m_snapshot.previous_weekly.synchronized) &&
         (!m_snapshot.monthly_available ||
          m_snapshot.previous_monthly.synchronized);

      m_snapshot.valid=
         m_snapshot.synchronized &&
         (!m_require_all_periods ||
          m_snapshot.all_required_available);

      m_snapshot.fingerprint=
         FTSBuildPreviousLevelsSnapshotFingerprint(
            m_symbol,
            m_snapshot.daily_available ?
            m_daily.fingerprint : "UNAVAILABLE",
            m_snapshot.weekly_available ?
            m_weekly.fingerprint : "UNAVAILABLE",
            m_snapshot.monthly_available ?
            m_monthly.fingerprint : "UNAVAILABLE");

      if(m_snapshot.all_required_available)
         m_snapshot.message=
            "Previous D/W/M levels are available from completed broker periods.";
      else
         m_snapshot.message=
            "One or more previous-period levels are unavailable.";
     }

public:
   CFTSPreviousPeriodLevels()
     {
      m_symbol="";
      m_require_all_periods=true;
      m_initialized=false;
      m_daily.Reset();
      m_weekly.Reset();
      m_monthly.Reset();
      m_snapshot.Reset();
      m_next_snapshot_id=1;
     }

   bool Initialize(
      const string symbol,
      const bool require_all_periods,
      string &error_message)
     {
      error_message="";

      if(StringLen(symbol)==0)
        {
         error_message=
            "Previous-period provider symbol cannot be empty.";
         return(false);
        }

      if(!SymbolSelect(symbol,true))
        {
         error_message=
            "Unable to select previous-period symbol.";
         return(false);
        }

      m_symbol=symbol;
      m_require_all_periods=require_all_periods;
      m_initialized=true;
      return(true);
     }

   void Shutdown()
     {
      m_symbol="";
      m_require_all_periods=true;
      m_initialized=false;
      m_daily.Reset();
      m_weekly.Reset();
      m_monthly.Reset();
      m_snapshot.Reset();
      m_next_snapshot_id=1;
     }

   bool Refresh(string &error_message)
     {
      error_message="";

      if(!m_initialized)
        {
         error_message=
            "Previous-period provider is not initialized.";
         return(false);
        }

      string daily_error="";
      string weekly_error="";
      string monthly_error="";

      const bool daily_result=
         ReadCompletedPeriod(
            FTS_PREVIOUS_PERIOD_DAILY,
            m_daily,
            daily_error);

      const bool weekly_result=
         ReadCompletedPeriod(
            FTS_PREVIOUS_PERIOD_WEEKLY,
            m_weekly,
            weekly_error);

      const bool monthly_result=
         ReadCompletedPeriod(
            FTS_PREVIOUS_PERIOD_MONTHLY,
            m_monthly,
            monthly_error);

      RebuildSnapshot();

      if(m_require_all_periods &&
         (!daily_result ||
          !weekly_result ||
          !monthly_result))
        {
         error_message=
            StringFormat(
               "Previous-period refresh incomplete. D=%s W=%s M=%s",
               daily_error,
               weekly_error,
               monthly_error);
         m_snapshot.error_message=error_message;
         return(false);
        }

      if(!daily_result &&
         !weekly_result &&
         !monthly_result)
        {
         error_message=
            "No previous-period level could be refreshed.";
         m_snapshot.error_message=error_message;
         return(false);
        }

      return(true);
     }

   bool GetPreviousDailyLevels(
      SFTSPreviousPeriodLevel &level,
      string &error_message) const
     {
      level.Reset();
      error_message="";

      if(!m_daily.valid)
        {
         error_message=
            "Previous daily levels are unavailable.";
         return(false);
        }

      level=m_daily;
      return(true);
     }

   bool GetPreviousWeeklyLevels(
      SFTSPreviousPeriodLevel &level,
      string &error_message) const
     {
      level.Reset();
      error_message="";

      if(!m_weekly.valid)
        {
         error_message=
            "Previous weekly levels are unavailable.";
         return(false);
        }

      level=m_weekly;
      return(true);
     }

   bool GetPreviousMonthlyLevels(
      SFTSPreviousPeriodLevel &level,
      string &error_message) const
     {
      level.Reset();
      error_message="";

      if(!m_monthly.valid)
        {
         error_message=
            "Previous monthly levels are unavailable.";
         return(false);
        }

      level=m_monthly;
      return(true);
     }

   bool GetPreviousPeriodLevelsSnapshot(
      SFTSPreviousPeriodLevelsSnapshot &snapshot,
      string &error_message) const
     {
      snapshot.Reset();
      error_message="";

      if(!m_snapshot.valid)
        {
         error_message=
            StringLen(m_snapshot.error_message)>0 ?
            m_snapshot.error_message :
            "Previous-period snapshot is unavailable.";
         return(false);
        }

      string validation_error="";

      if(!m_snapshot.Validate(validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      snapshot=m_snapshot;
      return(true);
     }

   bool IsInitialized() const
     {
      return(m_initialized);
     }

   string Symbol() const
     {
      return(m_symbol);
     }

   string Describe() const
     {
      return(StringFormat(
         "PreviousPeriodLevels{version=%s,symbol=%s,initialized=%s,daily=%s,weekly=%s,monthly=%s}",
         FTS_PREVIOUS_LEVELS_VERSION,
         m_symbol,
         m_initialized ? "true" : "false",
         m_daily.valid ? "available" : "unavailable",
         m_weekly.valid ? "available" : "unavailable",
         m_monthly.valid ? "available" : "unavailable"));
     }
  };

#endif
