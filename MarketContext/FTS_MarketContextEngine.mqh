//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_MarketContextEngine.mqh                             |
//+------------------------------------------------------------------+
#ifndef FTS_MARKET_CONTEXT_ENGINE_MQH
#define FTS_MARKET_CONTEXT_ENGINE_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_EventBus.mqh>

#define FTS_MARKET_CONTEXT_ENGINE_VERSION       "1.00"
#define FTS_MARKET_CONTEXT_EPSILON       0.00000001
#define FTS_MARKET_CONTEXT_MAX_EVENTS            256

//+------------------------------------------------------------------+
//| Engine lifecycle.                                                |
//+------------------------------------------------------------------+
enum ENUM_FTS_MARKET_CONTEXT_ENGINE_STATE
  {
   FTS_MARKET_CONTEXT_UNCONFIGURED=0,
   FTS_MARKET_CONTEXT_CONFIGURED,
   FTS_MARKET_CONTEXT_INITIALIZED,
   FTS_MARKET_CONTEXT_RUNNING,
   FTS_MARKET_CONTEXT_STOPPED,
   FTS_MARKET_CONTEXT_FAILED,
   FTS_MARKET_CONTEXT_SHUTDOWN
  };

//+------------------------------------------------------------------+
//| Dealing-range direction.                                         |
//+------------------------------------------------------------------+
enum ENUM_FTS_DEALING_RANGE_DIRECTION
  {
   FTS_DEALING_RANGE_DIRECTION_NONE=0,
   FTS_DEALING_RANGE_BULLISH,
   FTS_DEALING_RANGE_BEARISH,
   FTS_DEALING_RANGE_NEUTRAL
  };

//+------------------------------------------------------------------+
//| Current price location.                                          |
//+------------------------------------------------------------------+
enum ENUM_FTS_MARKET_CONTEXT_LOCATION
  {
   FTS_CONTEXT_LOCATION_UNAVAILABLE=0,
   FTS_CONTEXT_LOCATION_DISCOUNT,
   FTS_CONTEXT_LOCATION_EQUILIBRIUM,
   FTS_CONTEXT_LOCATION_PREMIUM,
   FTS_CONTEXT_LOCATION_BELOW_RANGE,
   FTS_CONTEXT_LOCATION_ABOVE_RANGE
  };

//+------------------------------------------------------------------+
//| Context event type.                                              |
//+------------------------------------------------------------------+
enum ENUM_FTS_MARKET_CONTEXT_EVENT_TYPE
  {
   FTS_CONTEXT_EVENT_NONE=0,
   FTS_CONTEXT_EVENT_RANGE_BOUND,
   FTS_CONTEXT_EVENT_RANGE_UPDATED,
   FTS_CONTEXT_EVENT_RANGE_INVALIDATED,
   FTS_CONTEXT_EVENT_LOCATION_CHANGED
  };

//+------------------------------------------------------------------+
//| Context configuration.                                           |
//+------------------------------------------------------------------+
struct SFTSMarketContextConfig
  {
   bool enabled;
   string symbol;
   ENUM_TIMEFRAMES timeframe;

   double equilibrium_tolerance_percent;
   bool require_committed_structure_provenance;
   bool reject_price_outside_range;
   bool preserve_invalidated_range;
   bool publish_events;

   void SetDefaults()
     {
      enabled=true;
      symbol=_Symbol;
      timeframe=(ENUM_TIMEFRAMES)_Period;
      equilibrium_tolerance_percent=2.5;
      require_committed_structure_provenance=true;
      reject_price_outside_range=false;
      preserve_invalidated_range=true;
      publish_events=true;
     }

   bool Validate(string &error_message) const
     {
      error_message="";

      if(StringLen(symbol)==0)
        {
         error_message="Market Context symbol cannot be empty.";
         return(false);
        }

      if(timeframe==PERIOD_CURRENT ||
         PeriodSeconds(timeframe)<=0)
        {
         error_message=
            "Market Context timeframe must be explicit and valid.";
         return(false);
        }

      if(!MathIsValidNumber(equilibrium_tolerance_percent) ||
         equilibrium_tolerance_percent<0.0 ||
         equilibrium_tolerance_percent>=50.0)
        {
         error_message=
            "Equilibrium tolerance must be in [0,50).";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Confirmed structural dealing range.                              |
//+------------------------------------------------------------------+
struct SFTSDealingRange
  {
   ulong range_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;

   string symbol;
   ENUM_TIMEFRAMES timeframe;
   ENUM_FTS_DEALING_RANGE_DIRECTION direction;

   datetime low_time;
   datetime high_time;
   datetime confirmation_time;
   datetime invalidation_time;

   double range_low;
   double range_high;
   double equilibrium;
   double discount_upper;
   double premium_lower;

   ulong source_structure_event_id;
   string source_structure_fingerprint;

   bool committed;
   bool invalidated;
   bool immutable;
   bool valid;

   string fingerprint;
   string invalidation_reason;
   string error_message;

   void Reset()
     {
      range_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      direction=FTS_DEALING_RANGE_DIRECTION_NONE;
      low_time=0;
      high_time=0;
      confirmation_time=0;
      invalidation_time=0;
      range_low=0.0;
      range_high=0.0;
      equilibrium=0.0;
      discount_upper=0.0;
      premium_lower=0.0;
      source_structure_event_id=0;
      source_structure_fingerprint="";
      committed=false;
      invalidated=false;
      immutable=false;
      valid=false;
      fingerprint="";
      invalidation_reason="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         range_id==0 ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         direction==FTS_DEALING_RANGE_DIRECTION_NONE ||
         low_time<=0 ||
         high_time<=0 ||
         confirmation_time<=0 ||
         !MathIsValidNumber(range_low) ||
         !MathIsValidNumber(range_high) ||
         !MathIsValidNumber(equilibrium) ||
         !MathIsValidNumber(discount_upper) ||
         !MathIsValidNumber(premium_lower) ||
         range_low<=0.0 ||
         range_high<=range_low ||
         equilibrium<range_low ||
         equilibrium>range_high ||
         discount_upper<range_low ||
         discount_upper>equilibrium ||
         premium_lower<equilibrium ||
         premium_lower>range_high ||
         !immutable ||
         StringLen(fingerprint)==0)
        {
         validation_error=
            "Dealing-range contract is invalid.";
         return(false);
        }

      if(committed &&
         (source_structure_event_id==0 ||
          StringLen(source_structure_fingerprint)==0))
        {
         validation_error=
            "Committed dealing range lacks Structure provenance.";
         return(false);
        }

      if(invalidated &&
         (invalidation_time<=0 ||
          StringLen(invalidation_reason)==0))
        {
         validation_error=
            "Invalidated dealing range lacks invalidation evidence.";
         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Immutable market-context snapshot.                               |
//+------------------------------------------------------------------+
struct SFTSMarketContextSnapshot
  {
   ulong snapshot_id;
   ulong analysis_cycle_id;
   ulong snapshot_generation;

   string symbol;
   ENUM_TIMEFRAMES timeframe;
   datetime closed_bar_time;
   datetime generated_time;

   ulong dealing_range_id;
   double range_low;
   double range_high;
   double equilibrium;
   double discount_upper;
   double premium_lower;
   double reference_price;

   ENUM_FTS_MARKET_CONTEXT_LOCATION location;
   ENUM_FTS_DEALING_RANGE_DIRECTION range_direction;

   ulong source_structure_event_id;
   string source_structure_fingerprint;
   string range_fingerprint;

   bool range_available;
   bool range_committed;
   bool range_invalidated;
   bool price_inside_range;
   bool current;
   bool immutable;
   bool valid;

   string message;
   string error_message;

   void Reset()
     {
      snapshot_id=0;
      analysis_cycle_id=0;
      snapshot_generation=0;
      symbol="";
      timeframe=PERIOD_CURRENT;
      closed_bar_time=0;
      generated_time=0;
      dealing_range_id=0;
      range_low=0.0;
      range_high=0.0;
      equilibrium=0.0;
      discount_upper=0.0;
      premium_lower=0.0;
      reference_price=0.0;
      location=FTS_CONTEXT_LOCATION_UNAVAILABLE;
      range_direction=FTS_DEALING_RANGE_DIRECTION_NONE;
      source_structure_event_id=0;
      source_structure_fingerprint="";
      range_fingerprint="";
      range_available=false;
      range_committed=false;
      range_invalidated=false;
      price_inside_range=false;
      current=false;
      immutable=false;
      valid=false;
      message="";
      error_message="";
     }

   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid ||
         snapshot_id==0 ||
         analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         StringLen(symbol)==0 ||
         timeframe==PERIOD_CURRENT ||
         closed_bar_time<=0 ||
         generated_time<=0 ||
         !MathIsValidNumber(reference_price) ||
         reference_price<=0.0 ||
         !immutable)
        {
         validation_error=
            "Market Context snapshot identity is invalid.";
         return(false);
        }

      if(range_available)
        {
         if(dealing_range_id==0 ||
            !MathIsValidNumber(range_low) ||
            !MathIsValidNumber(range_high) ||
            !MathIsValidNumber(equilibrium) ||
            range_low<=0.0 ||
            range_high<=range_low ||
            equilibrium<range_low ||
            equilibrium>range_high ||
            StringLen(range_fingerprint)==0 ||
            location==FTS_CONTEXT_LOCATION_UNAVAILABLE)
           {
            validation_error=
               "Market Context snapshot contains invalid range data.";
            return(false);
           }

         if(range_committed &&
            (source_structure_event_id==0 ||
             StringLen(source_structure_fingerprint)==0))
           {
            validation_error=
               "Committed Market Context lacks Structure provenance.";
            return(false);
           }
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Context event.                                                   |
//+------------------------------------------------------------------+
struct SFTSMarketContextEvent
  {
   ulong event_id;
   ulong range_id;
   ENUM_FTS_MARKET_CONTEXT_EVENT_TYPE event_type;
   ENUM_FTS_MARKET_CONTEXT_LOCATION previous_location;
   ENUM_FTS_MARKET_CONTEXT_LOCATION resulting_location;
   datetime event_time;
   double event_price;
   string fingerprint;
   string reason;
   bool valid;

   void Reset()
     {
      event_id=0;
      range_id=0;
      event_type=FTS_CONTEXT_EVENT_NONE;
      previous_location=FTS_CONTEXT_LOCATION_UNAVAILABLE;
      resulting_location=FTS_CONTEXT_LOCATION_UNAVAILABLE;
      event_time=0;
      event_price=0.0;
      fingerprint="";
      reason="";
      valid=false;
     }
  };

//+------------------------------------------------------------------+
//| Statistics.                                                      |
//+------------------------------------------------------------------+
struct SFTSMarketContextStatistics
  {
   ulong bind_attempts;
   ulong successful_binds;
   ulong failed_binds;
   ulong refresh_attempts;
   ulong successful_refreshes;
   ulong failed_refreshes;
   ulong invalidations;
   ulong location_changes;
   datetime last_bind_time;
   datetime last_refresh_time;
   datetime last_success_time;
   datetime last_failure_time;
   string last_error;

   void Reset()
     {
      bind_attempts=0;
      successful_binds=0;
      failed_binds=0;
      refresh_attempts=0;
      successful_refreshes=0;
      failed_refreshes=0;
      invalidations=0;
      location_changes=0;
      last_bind_time=0;
      last_refresh_time=0;
      last_success_time=0;
      last_failure_time=0;
      last_error="";
     }
  };

//+------------------------------------------------------------------+
//| Text helpers.                                                    |
//+------------------------------------------------------------------+
string FTSMarketContextLocationToString(
   const ENUM_FTS_MARKET_CONTEXT_LOCATION location)
  {
   switch(location)
     {
      case FTS_CONTEXT_LOCATION_DISCOUNT:
         return("DISCOUNT");

      case FTS_CONTEXT_LOCATION_EQUILIBRIUM:
         return("EQUILIBRIUM");

      case FTS_CONTEXT_LOCATION_PREMIUM:
         return("PREMIUM");

      case FTS_CONTEXT_LOCATION_BELOW_RANGE:
         return("BELOW_RANGE");

      case FTS_CONTEXT_LOCATION_ABOVE_RANGE:
         return("ABOVE_RANGE");

      default:
         return("UNAVAILABLE");
     }
  }

string FTSDealingRangeDirectionToString(
   const ENUM_FTS_DEALING_RANGE_DIRECTION direction)
  {
   switch(direction)
     {
      case FTS_DEALING_RANGE_BULLISH:
         return("BULLISH");

      case FTS_DEALING_RANGE_BEARISH:
         return("BEARISH");

      case FTS_DEALING_RANGE_NEUTRAL:
         return("NEUTRAL");

      default:
         return("NONE");
     }
  }

string FTSBuildDealingRangeFingerprint(
   const string symbol,
   const ENUM_TIMEFRAMES timeframe,
   const datetime low_time,
   const datetime high_time,
   const double range_low,
   const double range_high,
   const ulong source_structure_event_id,
   const string source_structure_fingerprint)
  {
   return(StringFormat(
      "%s|%d|%I64d|%I64d|%.10f|%.10f|%I64u|%s",
      symbol,
      (int)timeframe,
      (long)low_time,
      (long)high_time,
      range_low,
      range_high,
      source_structure_event_id,
      source_structure_fingerprint));
  }

string FTSBuildMarketContextEventFingerprint(
   const ulong range_id,
   const ENUM_FTS_MARKET_CONTEXT_EVENT_TYPE event_type,
   const datetime event_time,
   const ENUM_FTS_MARKET_CONTEXT_LOCATION location)
  {
   return(StringFormat(
      "%I64u|%d|%I64d|%d",
      range_id,
      (int)event_type,
      (long)event_time,
      (int)location));
  }

//+------------------------------------------------------------------+
//| Market Context Engine.                                           |
//+------------------------------------------------------------------+
class CFTSMarketContextEngine
  {
private:
   SFTSMarketContextConfig             m_config;
   ENUM_FTS_MARKET_CONTEXT_ENGINE_STATE m_state;

   SFTSDealingRange                    m_active_range;
   SFTSMarketContextSnapshot           m_snapshot;
   SFTSMarketContextEvent              m_events[];

   SFTSMarketContextStatistics         m_statistics;

   ulong                               m_next_range_id;
   ulong                               m_next_snapshot_id;
   ulong                               m_next_event_id;

   ulong                               m_bound_analysis_cycle_id;
   ulong                               m_bound_snapshot_generation;
   datetime                            m_bound_closed_bar_time;

   ENUM_FTS_MARKET_CONTEXT_LOCATION    m_last_location;

   double                              m_point;
   int                                 m_digits;
   CFTSEventBus                       *m_event_bus;

   double NormalizePrice(const double price) const
     {
      return(NormalizeDouble(price,m_digits));
     }

   bool IsOperational() const
     {
      return(m_state==FTS_MARKET_CONTEXT_INITIALIZED ||
             m_state==FTS_MARKET_CONTEXT_RUNNING ||
             m_state==FTS_MARKET_CONTEXT_STOPPED);
     }

   bool AddEvent(
      const ulong range_id,
      const ENUM_FTS_MARKET_CONTEXT_EVENT_TYPE event_type,
      const ENUM_FTS_MARKET_CONTEXT_LOCATION previous_location,
      const ENUM_FTS_MARKET_CONTEXT_LOCATION resulting_location,
      const datetime event_time,
      const double event_price,
      const string reason,
      string &error_message)
     {
      error_message="";

      if(range_id==0 ||
         event_type==FTS_CONTEXT_EVENT_NONE ||
         event_time<=0 ||
         !MathIsValidNumber(event_price))
        {
         error_message=
            "Market Context event arguments are invalid.";
         return(false);
        }

      const string fingerprint=
         FTSBuildMarketContextEventFingerprint(
            range_id,
            event_type,
            event_time,
            resulting_location);

      for(int index=0;index<ArraySize(m_events);index++)
        {
         if(m_events[index].fingerprint==fingerprint)
            return(true);
        }

      if(ArraySize(m_events)>=FTS_MARKET_CONTEXT_MAX_EVENTS)
        {
         for(int index=1;
             index<ArraySize(m_events);
             index++)
            m_events[index-1]=m_events[index];

         ArrayResize(
            m_events,
            FTS_MARKET_CONTEXT_MAX_EVENTS-1);
        }

      const int new_size=ArraySize(m_events)+1;

      if(ArrayResize(m_events,new_size)!=new_size)
        {
         error_message=
            "Unable to allocate Market Context event storage.";
         return(false);
        }

      SFTSMarketContextEvent event;
      event.Reset();
      event.event_id=m_next_event_id++;
      event.range_id=range_id;
      event.event_type=event_type;
      event.previous_location=previous_location;
      event.resulting_location=resulting_location;
      event.event_time=event_time;
      event.event_price=event_price;
      event.fingerprint=fingerprint;
      event.reason=reason;
      event.valid=true;

      m_events[new_size-1]=event;
      return(true);
     }

   ENUM_FTS_MARKET_CONTEXT_LOCATION ResolveLocation(
      const double price,
      const SFTSDealingRange &range) const
     {
      if(!range.valid ||
         !MathIsValidNumber(price) ||
         price<=0.0)
         return(FTS_CONTEXT_LOCATION_UNAVAILABLE);

      if(price<range.range_low)
         return(FTS_CONTEXT_LOCATION_BELOW_RANGE);

      if(price>range.range_high)
         return(FTS_CONTEXT_LOCATION_ABOVE_RANGE);

      if(price<=range.discount_upper)
         return(FTS_CONTEXT_LOCATION_DISCOUNT);

      if(price>=range.premium_lower)
         return(FTS_CONTEXT_LOCATION_PREMIUM);

      return(FTS_CONTEXT_LOCATION_EQUILIBRIUM);
     }

   void RebuildSnapshot(
      const double reference_price,
      const datetime generated_time)
     {
      m_snapshot.Reset();

      m_snapshot.snapshot_id=m_next_snapshot_id++;
      m_snapshot.analysis_cycle_id=
         m_bound_analysis_cycle_id;
      m_snapshot.snapshot_generation=
         m_bound_snapshot_generation;
      m_snapshot.symbol=m_config.symbol;
      m_snapshot.timeframe=m_config.timeframe;
      m_snapshot.closed_bar_time=
         m_bound_closed_bar_time;
      m_snapshot.generated_time=generated_time;
      m_snapshot.reference_price=
         NormalizePrice(reference_price);

      if(m_active_range.valid)
        {
         m_snapshot.dealing_range_id=
            m_active_range.range_id;
         m_snapshot.range_low=
            m_active_range.range_low;
         m_snapshot.range_high=
            m_active_range.range_high;
         m_snapshot.equilibrium=
            m_active_range.equilibrium;
         m_snapshot.discount_upper=
            m_active_range.discount_upper;
         m_snapshot.premium_lower=
            m_active_range.premium_lower;
         m_snapshot.location=
            ResolveLocation(reference_price,m_active_range);
         m_snapshot.range_direction=
            m_active_range.direction;
         m_snapshot.source_structure_event_id=
            m_active_range.source_structure_event_id;
         m_snapshot.source_structure_fingerprint=
            m_active_range.source_structure_fingerprint;
         m_snapshot.range_fingerprint=
            m_active_range.fingerprint;
         m_snapshot.range_available=true;
         m_snapshot.range_committed=
            m_active_range.committed;
         m_snapshot.range_invalidated=
            m_active_range.invalidated;
         m_snapshot.price_inside_range=
            reference_price>=m_active_range.range_low &&
            reference_price<=m_active_range.range_high;
        }
      else
        {
         m_snapshot.location=
            FTS_CONTEXT_LOCATION_UNAVAILABLE;
         m_snapshot.range_available=false;
         m_snapshot.range_committed=false;
         m_snapshot.range_invalidated=false;
         m_snapshot.price_inside_range=false;
        }

      m_snapshot.current=true;
      m_snapshot.immutable=true;
      m_snapshot.valid=true;
      m_snapshot.message=
         "Market Context snapshot built from committed dealing-range provenance.";
     }

public:
   CFTSMarketContextEngine()
     {
      m_config.SetDefaults();
      m_state=FTS_MARKET_CONTEXT_UNCONFIGURED;
      m_active_range.Reset();
      m_snapshot.Reset();
      ArrayResize(m_events,0);
      m_statistics.Reset();
      m_next_range_id=1;
      m_next_snapshot_id=1;
      m_next_event_id=1;
      m_bound_analysis_cycle_id=0;
      m_bound_snapshot_generation=0;
      m_bound_closed_bar_time=0;
      m_last_location=
         FTS_CONTEXT_LOCATION_UNAVAILABLE;
      m_point=0.0;
      m_digits=0;
      m_event_bus=NULL;
     }

   bool Configure(
      const SFTSMarketContextConfig &config,
      string &error_message)
     {
      return(Configure(config,NULL,error_message));
     }

   bool Configure(
      const SFTSMarketContextConfig &config,
      CFTSEventBus *event_bus,
      string &error_message)
     {
      error_message="";

      if(m_state==FTS_MARKET_CONTEXT_RUNNING)
        {
         error_message=
            "Cannot configure Market Context while running.";
         return(false);
        }

      string validation_error="";

      if(!config.Validate(validation_error))
        {
         error_message=validation_error;
         m_state=FTS_MARKET_CONTEXT_FAILED;
         return(false);
        }

      m_config=config;
      m_event_bus=event_bus;
      m_state=FTS_MARKET_CONTEXT_CONFIGURED;
      return(true);
     }

   bool Initialize(string &error_message)
     {
      error_message="";

      if(m_state!=FTS_MARKET_CONTEXT_CONFIGURED &&
         m_state!=FTS_MARKET_CONTEXT_STOPPED)
        {
         error_message=
            "Market Context Engine is not configured.";
         return(false);
        }

      if(!SymbolSelect(m_config.symbol,true))
        {
         error_message=
            "Unable to select Market Context symbol.";
         m_state=FTS_MARKET_CONTEXT_FAILED;
         return(false);
        }

      m_point=
         SymbolInfoDouble(m_config.symbol,SYMBOL_POINT);
      m_digits=
         (int)SymbolInfoInteger(
            m_config.symbol,
            SYMBOL_DIGITS);

      if(!MathIsValidNumber(m_point) ||
         m_point<=0.0 ||
         m_digits<0)
        {
         error_message=
            "Market Context symbol precision is invalid.";
         m_state=FTS_MARKET_CONTEXT_FAILED;
         return(false);
        }

      m_state=FTS_MARKET_CONTEXT_INITIALIZED;
      return(true);
     }

   bool Start(string &error_message)
     {
      error_message="";

      if(m_state!=FTS_MARKET_CONTEXT_INITIALIZED &&
         m_state!=FTS_MARKET_CONTEXT_STOPPED)
        {
         error_message=
            "Market Context Engine is not initialized.";
         return(false);
        }

      m_state=FTS_MARKET_CONTEXT_RUNNING;
      return(true);
     }

   bool Stop(string &error_message)
     {
      error_message="";

      if(m_state!=FTS_MARKET_CONTEXT_RUNNING &&
         m_state!=FTS_MARKET_CONTEXT_INITIALIZED)
        {
         error_message=
            "Market Context Engine is not active.";
         return(false);
        }

      m_state=FTS_MARKET_CONTEXT_STOPPED;
      return(true);
     }

   void Shutdown()
     {
      m_active_range.Reset();
      m_snapshot.Reset();
      ArrayResize(m_events,0);
      m_bound_analysis_cycle_id=0;
      m_bound_snapshot_generation=0;
      m_bound_closed_bar_time=0;
      m_last_location=
         FTS_CONTEXT_LOCATION_UNAVAILABLE;
      m_state=FTS_MARKET_CONTEXT_SHUTDOWN;
     }

   bool BindClosedBarCycle(
      const ulong analysis_cycle_id,
      const ulong snapshot_generation,
      const datetime closed_bar_time,
      string &error_message)
     {
      error_message="";

      if(!IsOperational())
        {
         error_message=
            "Market Context Engine is not initialized.";
         return(false);
        }

      if(analysis_cycle_id==0 ||
         snapshot_generation==0 ||
         closed_bar_time<=0)
        {
         error_message=
            "Market Context cycle identity is invalid.";
         return(false);
        }

      m_bound_analysis_cycle_id=
         analysis_cycle_id;
      m_bound_snapshot_generation=
         snapshot_generation;
      m_bound_closed_bar_time=
         closed_bar_time;

      return(true);
     }

   bool BindCommittedDealingRange(
      const datetime low_time,
      const datetime high_time,
      const double range_low,
      const double range_high,
      const ENUM_FTS_DEALING_RANGE_DIRECTION direction,
      const ulong source_structure_event_id,
      const string source_structure_fingerprint,
      const datetime confirmation_time,
      string &error_message)
     {
      error_message="";
      m_statistics.bind_attempts++;
      m_statistics.last_bind_time=TimeCurrent();

      if(m_state!=FTS_MARKET_CONTEXT_RUNNING)
        {
         error_message=
            "Market Context Engine is not running.";
         m_statistics.failed_binds++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      if(m_bound_analysis_cycle_id==0 ||
         m_bound_snapshot_generation==0 ||
         m_bound_closed_bar_time<=0)
        {
         error_message=
            "No closed-bar cycle is bound.";
         m_statistics.failed_binds++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      if(low_time<=0 ||
         high_time<=0 ||
         confirmation_time<=0 ||
         !MathIsValidNumber(range_low) ||
         !MathIsValidNumber(range_high) ||
         range_low<=0.0 ||
         range_high<=range_low ||
         direction==FTS_DEALING_RANGE_DIRECTION_NONE)
        {
         error_message=
            "Dealing-range arguments are invalid.";
         m_statistics.failed_binds++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      if(m_config.require_committed_structure_provenance &&
         (source_structure_event_id==0 ||
          StringLen(source_structure_fingerprint)==0))
        {
         error_message=
            "Committed Structure provenance is required.";
         m_statistics.failed_binds++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      const double normalized_low=
         NormalizePrice(range_low);
      const double normalized_high=
         NormalizePrice(range_high);
      const double width=
         normalized_high-normalized_low;
      const double equilibrium=
         NormalizePrice(
            normalized_low+width*0.5);
      const double tolerance_width=
         width*
         (m_config.equilibrium_tolerance_percent/
          100.0);

      SFTSDealingRange candidate;
      candidate.Reset();
      candidate.range_id=m_next_range_id++;
      candidate.analysis_cycle_id=
         m_bound_analysis_cycle_id;
      candidate.snapshot_generation=
         m_bound_snapshot_generation;
      candidate.symbol=m_config.symbol;
      candidate.timeframe=m_config.timeframe;
      candidate.direction=direction;
      candidate.low_time=low_time;
      candidate.high_time=high_time;
      candidate.confirmation_time=
         confirmation_time;
      candidate.range_low=normalized_low;
      candidate.range_high=normalized_high;
      candidate.equilibrium=equilibrium;
      candidate.discount_upper=
         NormalizePrice(
            equilibrium-tolerance_width);
      candidate.premium_lower=
         NormalizePrice(
            equilibrium+tolerance_width);
      candidate.source_structure_event_id=
         source_structure_event_id;
      candidate.source_structure_fingerprint=
         source_structure_fingerprint;
      candidate.committed=true;
      candidate.invalidated=false;
      candidate.immutable=true;
      candidate.valid=true;
      candidate.fingerprint=
         FTSBuildDealingRangeFingerprint(
            candidate.symbol,
            candidate.timeframe,
            candidate.low_time,
            candidate.high_time,
            candidate.range_low,
            candidate.range_high,
            candidate.source_structure_event_id,
            candidate.source_structure_fingerprint);

      string validation_error="";

      if(!candidate.Validate(validation_error))
        {
         error_message=validation_error;
         m_statistics.failed_binds++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      const bool replacing=
         m_active_range.valid;

      m_active_range=candidate;

      string event_error="";
      const ENUM_FTS_MARKET_CONTEXT_EVENT_TYPE event_type=
         replacing ?
         FTS_CONTEXT_EVENT_RANGE_UPDATED :
         FTS_CONTEXT_EVENT_RANGE_BOUND;

      if(!AddEvent(
            candidate.range_id,
            event_type,
            m_last_location,
            FTS_CONTEXT_LOCATION_UNAVAILABLE,
            confirmation_time,
            candidate.equilibrium,
            replacing ?
            "Committed dealing range replaced." :
            "Committed dealing range bound.",
            event_error))
        {
         error_message=event_error;
         m_statistics.failed_binds++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      // Publish only after the candidate range is fully committed above
      // (m_active_range assigned, internal event log accepted) — matches
      // the commit-then-publish pattern used elsewhere in the repository.
      // Uses FTS_EVENT_MARKET_CONTEXT_RANGE_COMMITTED, not
      // FTS_EVENT_CONTEXT_RANGE_COMMITTED: the latter is already used by
      // Integration for an unrelated Confirmation-context-ready signal.
      if(m_config.publish_events && m_event_bus!=NULL)
        {
         SFTSEvent bus_event;
         bus_event.Reset();
         bus_event.source="MarketContextEngine";
         bus_event.symbol=candidate.symbol;
         bus_event.timeframe=candidate.timeframe;
         bus_event.integer_value_1=(long)candidate.range_id;
         bus_event.integer_value_2=(long)candidate.direction;
         bus_event.double_value_1=candidate.range_low;
         bus_event.double_value_2=candidate.range_high;
         bus_event.datetime_value_1=candidate.confirmation_time;
         bus_event.text_value_1=candidate.fingerprint;
         bus_event.text_value_2=
            replacing ?
            "Committed dealing range replaced." :
            "Committed dealing range bound.";

         bool duplicate_suppressed=false;
         string publish_error="";

         if(!m_event_bus.PublishCommittedContextEvent(
               candidate.fingerprint,
               FTS_EVENT_MARKET_CONTEXT_RANGE_COMMITTED,
               bus_event,
               duplicate_suppressed,
               publish_error))
           {
            error_message=
               "MarketContext committed dealing-range publication failed: "+
               publish_error;
            m_statistics.failed_binds++;
            m_statistics.last_failure_time=TimeCurrent();
            m_statistics.last_error=error_message;
            return(false);
           }
        }

      m_statistics.successful_binds++;
      m_statistics.last_success_time=TimeCurrent();
      m_statistics.last_error="";
      return(true);
     }

   bool InvalidateActiveRange(
      const datetime invalidation_time,
      const string reason,
      string &error_message)
     {
      error_message="";

      if(!m_active_range.valid)
        {
         error_message=
            "No active dealing range exists.";
         return(false);
        }

      if(invalidation_time<=0 ||
         StringLen(reason)==0)
        {
         error_message=
            "Range invalidation evidence is incomplete.";
         return(false);
        }

      m_active_range.invalidated=true;
      m_active_range.invalidation_time=
         invalidation_time;
      m_active_range.invalidation_reason=
         reason;

      string validation_error="";

      if(!m_active_range.Validate(validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      string event_error="";

      if(!AddEvent(
            m_active_range.range_id,
            FTS_CONTEXT_EVENT_RANGE_INVALIDATED,
            m_last_location,
            FTS_CONTEXT_LOCATION_UNAVAILABLE,
            invalidation_time,
            m_active_range.equilibrium,
            reason,
            event_error))
        {
         error_message=event_error;
         return(false);
        }

      m_statistics.invalidations++;

      if(!m_config.preserve_invalidated_range)
         m_active_range.Reset();

      return(true);
     }

   bool Refresh(
      const double reference_price,
      const datetime refresh_time,
      string &error_message)
     {
      error_message="";
      m_statistics.refresh_attempts++;
      m_statistics.last_refresh_time=refresh_time;

      if(m_state!=FTS_MARKET_CONTEXT_RUNNING)
        {
         error_message=
            "Market Context Engine is not running.";
         m_statistics.failed_refreshes++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      if(!m_config.enabled)
        {
         error_message=
            "Market Context Engine is disabled.";
         m_statistics.failed_refreshes++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      if(m_bound_analysis_cycle_id==0 ||
         m_bound_snapshot_generation==0 ||
         m_bound_closed_bar_time<=0)
        {
         error_message=
            "Market Context cycle is not bound.";
         m_statistics.failed_refreshes++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      if(!MathIsValidNumber(reference_price) ||
         reference_price<=0.0 ||
         refresh_time<=0)
        {
         error_message=
            "Market Context refresh arguments are invalid.";
         m_statistics.failed_refreshes++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      if(m_active_range.valid &&
         m_active_range.invalidated)
        {
         RebuildSnapshot(reference_price,refresh_time);
         m_statistics.successful_refreshes++;
         m_statistics.last_success_time=TimeCurrent();
         m_statistics.last_error="";
         return(true);
        }

      const ENUM_FTS_MARKET_CONTEXT_LOCATION
         resolved_location=
            ResolveLocation(
               reference_price,
               m_active_range);

      if(m_config.reject_price_outside_range &&
         (resolved_location==
            FTS_CONTEXT_LOCATION_BELOW_RANGE ||
          resolved_location==
            FTS_CONTEXT_LOCATION_ABOVE_RANGE))
        {
         error_message=
            "Reference price is outside the committed dealing range.";
         m_statistics.failed_refreshes++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      if(m_active_range.valid &&
         resolved_location!=m_last_location)
        {
         string event_error="";

         if(!AddEvent(
               m_active_range.range_id,
               FTS_CONTEXT_EVENT_LOCATION_CHANGED,
               m_last_location,
               resolved_location,
               refresh_time,
               reference_price,
               "Market Context price location changed.",
               event_error))
           {
            error_message=event_error;
            m_statistics.failed_refreshes++;
            m_statistics.last_failure_time=TimeCurrent();
            m_statistics.last_error=error_message;
            return(false);
           }

         m_statistics.location_changes++;
        }

      m_last_location=resolved_location;
      RebuildSnapshot(reference_price,refresh_time);

      string snapshot_error="";

      if(!m_snapshot.Validate(snapshot_error))
        {
         error_message=snapshot_error;
         m_statistics.failed_refreshes++;
         m_statistics.last_failure_time=TimeCurrent();
         m_statistics.last_error=error_message;
         return(false);
        }

      m_statistics.successful_refreshes++;
      m_statistics.last_success_time=TimeCurrent();
      m_statistics.last_error="";
      return(true);
     }

   ENUM_FTS_MARKET_CONTEXT_ENGINE_STATE State() const
     {
      return(m_state);
     }

   bool IsRunning() const
     {
      return(m_state==FTS_MARKET_CONTEXT_RUNNING);
     }

   int EventCount() const
     {
      return(ArraySize(m_events));
     }

   bool GetActiveRange(
      SFTSDealingRange &range,
      string &error_message) const
     {
      range.Reset();
      error_message="";

      if(!m_active_range.valid)
        {
         error_message=
            "No active dealing range is available.";
         return(false);
        }

      string validation_error="";

      if(!m_active_range.Validate(validation_error))
        {
         error_message=validation_error;
         return(false);
        }

      range=m_active_range;
      return(true);
     }

   bool GetSnapshot(
      SFTSMarketContextSnapshot &snapshot,
      string &error_message) const
     {
      snapshot.Reset();
      error_message="";

      if(!m_snapshot.valid)
        {
         error_message=
            "Market Context snapshot is unavailable.";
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

   bool GetEvent(
      const int index,
      SFTSMarketContextEvent &event,
      string &error_message) const
     {
      event.Reset();
      error_message="";

      if(index<0 ||
         index>=ArraySize(m_events))
        {
         error_message=
            "Market Context event index is invalid.";
         return(false);
        }

      event=m_events[index];
      return(true);
     }

   SFTSMarketContextStatistics Statistics() const
     {
      return(m_statistics);
     }

   string Describe() const
     {
      return(StringFormat(
         "MarketContextEngine{version=%s,state=%d,symbol=%s,timeframe=%d,range=%I64u,events=%d,location=%s}",
         FTS_MARKET_CONTEXT_ENGINE_VERSION,
         (int)m_state,
         m_config.symbol,
         (int)m_config.timeframe,
         m_active_range.range_id,
         ArraySize(m_events),
         FTSMarketContextLocationToString(
            m_last_location)));
     }
  };

#endif
