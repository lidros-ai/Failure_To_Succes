//+------------------------------------------------------------------+
//| Project: Failure_To_Success                                      |
//| File:    FTS_SnapshotCurrency.mqh                                |
//| Purpose: Shared identity, source-time and freshness validation.  |
//+------------------------------------------------------------------+
#ifndef FTS_SNAPSHOT_CURRENCY_MQH
#define FTS_SNAPSHOT_CURRENCY_MQH

#include <Failure_To_Success/Core/FTS_Types.mqh>
#include <Failure_To_Success/Core/FTS_OperationResult.mqh>

//+------------------------------------------------------------------+
//| Contract version.                                                |
//+------------------------------------------------------------------+
#define FTS_SNAPSHOT_CURRENCY_VERSION_MAJOR             1
#define FTS_SNAPSHOT_CURRENCY_VERSION_MINOR             0
#define FTS_SNAPSHOT_CURRENCY_VERSION_PATCH             0

#define FTS_SNAPSHOT_CURRENCY_SCHEMA_VERSION          2604

#define FTS_SNAPSHOT_MAX_TEXT_LENGTH                   256
#define FTS_SNAPSHOT_MAX_AGE_SECONDS                 86400
#define FTS_SNAPSHOT_DEFAULT_SOURCE_AGE_SECONDS         120
#define FTS_SNAPSHOT_DEFAULT_PUBLICATION_AGE_SECONDS    120
#define FTS_SNAPSHOT_DEFAULT_RETRIEVAL_AGE_SECONDS       30
#define FTS_SNAPSHOT_DEFAULT_CACHE_AGE_SECONDS           30

//+------------------------------------------------------------------+
//| Domain that produced the snapshot.                               |
//+------------------------------------------------------------------+
enum ENUM_FTS_SNAPSHOT_DOMAIN
  {
   FTS_SNAPSHOT_DOMAIN_NONE = 0,
   FTS_SNAPSHOT_DOMAIN_RUNTIME_CONTEXT,
   FTS_SNAPSHOT_DOMAIN_MARKET_DATA,
   FTS_SNAPSHOT_DOMAIN_TIMEFRAME,
   FTS_SNAPSHOT_DOMAIN_INDICATOR,
   FTS_SNAPSHOT_DOMAIN_MARKET_STRUCTURE,
   FTS_SNAPSHOT_DOMAIN_LIQUIDITY,
   FTS_SNAPSHOT_DOMAIN_ORDER_BLOCK,
   FTS_SNAPSHOT_DOMAIN_CONFIRMATION,
   FTS_SNAPSHOT_DOMAIN_ENTRY,
   FTS_SNAPSHOT_DOMAIN_RISK,
   FTS_SNAPSHOT_DOMAIN_EXECUTION,
   FTS_SNAPSHOT_DOMAIN_POSITION_MANAGEMENT,
   FTS_SNAPSHOT_DOMAIN_TRADE_LIFECYCLE,
   FTS_SNAPSHOT_DOMAIN_PORTFOLIO,
   FTS_SNAPSHOT_DOMAIN_RECOVERY,
   FTS_SNAPSHOT_DOMAIN_ANALYTICS,
   FTS_SNAPSHOT_DOMAIN_VISUALIZATION,
   FTS_SNAPSHOT_DOMAIN_SYSTEM_INTEGRATION
  };

//+------------------------------------------------------------------+
//| Final currency classification.                                   |
//+------------------------------------------------------------------+
enum ENUM_FTS_SNAPSHOT_CURRENCY_STATE
  {
   FTS_SNAPSHOT_CURRENCY_NONE = 0,
   FTS_SNAPSHOT_CURRENCY_CURRENT,
   FTS_SNAPSHOT_CURRENCY_CURRENT_FROM_CACHE,
   FTS_SNAPSHOT_CURRENCY_STALE_SOURCE,
   FTS_SNAPSHOT_CURRENCY_STALE_PUBLICATION,
   FTS_SNAPSHOT_CURRENCY_STALE_RETRIEVAL,
   FTS_SNAPSHOT_CURRENCY_STALE_CACHE,
   FTS_SNAPSHOT_CURRENCY_SYMBOL_MISMATCH,
   FTS_SNAPSHOT_CURRENCY_TIMEFRAME_MISMATCH,
   FTS_SNAPSHOT_CURRENCY_REFERENCE_MISMATCH,
   FTS_SNAPSHOT_CURRENCY_CYCLE_MISMATCH,
   FTS_SNAPSHOT_CURRENCY_SOURCE_RECORD_MISSING,
   FTS_SNAPSHOT_CURRENCY_FUTURE_TIMESTAMP,
   FTS_SNAPSHOT_CURRENCY_TIMESTAMP_ORDER_INVALID,
   FTS_SNAPSHOT_CURRENCY_CACHE_NOT_ALLOWED,
   FTS_SNAPSHOT_CURRENCY_CACHE_REASON_INVALID,
   FTS_SNAPSHOT_CURRENCY_NOT_SYNCHRONIZED,
   FTS_SNAPSHOT_CURRENCY_NOT_OPERATIONAL,
   FTS_SNAPSHOT_CURRENCY_NOT_AUTHORITATIVE,
   FTS_SNAPSHOT_CURRENCY_INVALID_METADATA
  };

//+------------------------------------------------------------------+
//| Why cached authority is being considered.                        |
//+------------------------------------------------------------------+
enum ENUM_FTS_SNAPSHOT_CACHE_REASON
  {
   FTS_SNAPSHOT_CACHE_REASON_NONE = 0,
   FTS_SNAPSHOT_CACHE_REASON_EXPECTED_THROTTLE,
   FTS_SNAPSHOT_CACHE_REASON_RATE_LIMIT,
   FTS_SNAPSHOT_CACHE_REASON_DUPLICATE_REQUEST,
   FTS_SNAPSHOT_CACHE_REASON_TEMPORARY_SOURCE_DELAY
  };

//+------------------------------------------------------------------+
//| Required reference-time relationship.                            |
//+------------------------------------------------------------------+
enum ENUM_FTS_SNAPSHOT_REFERENCE_POLICY
  {
   FTS_SNAPSHOT_REFERENCE_NONE = 0,

   // Snapshot reference must equal the requested reference.
   FTS_SNAPSHOT_REFERENCE_EXACT,

   // Snapshot reference may be older than or equal to the request.
   FTS_SNAPSHOT_REFERENCE_AT_OR_BEFORE,

   // Snapshot reference may be newer than or equal to the request.
   FTS_SNAPSHOT_REFERENCE_AT_OR_AFTER
  };

//+------------------------------------------------------------------+
//| Convert snapshot domain to text.                                 |
//+------------------------------------------------------------------+
string FTSSnapshotDomainToString(
   const ENUM_FTS_SNAPSHOT_DOMAIN domain)
  {
   switch(domain)
     {
      case FTS_SNAPSHOT_DOMAIN_NONE:
         return("NONE");

      case FTS_SNAPSHOT_DOMAIN_RUNTIME_CONTEXT:
         return("RUNTIME_CONTEXT");

      case FTS_SNAPSHOT_DOMAIN_MARKET_DATA:
         return("MARKET_DATA");

      case FTS_SNAPSHOT_DOMAIN_TIMEFRAME:
         return("TIMEFRAME");

      case FTS_SNAPSHOT_DOMAIN_INDICATOR:
         return("INDICATOR");

      case FTS_SNAPSHOT_DOMAIN_MARKET_STRUCTURE:
         return("MARKET_STRUCTURE");

      case FTS_SNAPSHOT_DOMAIN_LIQUIDITY:
         return("LIQUIDITY");

      case FTS_SNAPSHOT_DOMAIN_ORDER_BLOCK:
         return("ORDER_BLOCK");

      case FTS_SNAPSHOT_DOMAIN_CONFIRMATION:
         return("CONFIRMATION");

      case FTS_SNAPSHOT_DOMAIN_ENTRY:
         return("ENTRY");

      case FTS_SNAPSHOT_DOMAIN_RISK:
         return("RISK");

      case FTS_SNAPSHOT_DOMAIN_EXECUTION:
         return("EXECUTION");

      case FTS_SNAPSHOT_DOMAIN_POSITION_MANAGEMENT:
         return("POSITION_MANAGEMENT");

      case FTS_SNAPSHOT_DOMAIN_TRADE_LIFECYCLE:
         return("TRADE_LIFECYCLE");

      case FTS_SNAPSHOT_DOMAIN_PORTFOLIO:
         return("PORTFOLIO");

      case FTS_SNAPSHOT_DOMAIN_RECOVERY:
         return("RECOVERY");

      case FTS_SNAPSHOT_DOMAIN_ANALYTICS:
         return("ANALYTICS");

      case FTS_SNAPSHOT_DOMAIN_VISUALIZATION:
         return("VISUALIZATION");

      case FTS_SNAPSHOT_DOMAIN_SYSTEM_INTEGRATION:
         return("SYSTEM_INTEGRATION");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert currency state to text.                                  |
//+------------------------------------------------------------------+
string FTSSnapshotCurrencyStateToString(
   const ENUM_FTS_SNAPSHOT_CURRENCY_STATE state)
  {
   switch(state)
     {
      case FTS_SNAPSHOT_CURRENCY_NONE:
         return("NONE");

      case FTS_SNAPSHOT_CURRENCY_CURRENT:
         return("CURRENT");

      case FTS_SNAPSHOT_CURRENCY_CURRENT_FROM_CACHE:
         return("CURRENT_FROM_CACHE");

      case FTS_SNAPSHOT_CURRENCY_STALE_SOURCE:
         return("STALE_SOURCE");

      case FTS_SNAPSHOT_CURRENCY_STALE_PUBLICATION:
         return("STALE_PUBLICATION");

      case FTS_SNAPSHOT_CURRENCY_STALE_RETRIEVAL:
         return("STALE_RETRIEVAL");

      case FTS_SNAPSHOT_CURRENCY_STALE_CACHE:
         return("STALE_CACHE");

      case FTS_SNAPSHOT_CURRENCY_SYMBOL_MISMATCH:
         return("SYMBOL_MISMATCH");

      case FTS_SNAPSHOT_CURRENCY_TIMEFRAME_MISMATCH:
         return("TIMEFRAME_MISMATCH");

      case FTS_SNAPSHOT_CURRENCY_REFERENCE_MISMATCH:
         return("REFERENCE_MISMATCH");

      case FTS_SNAPSHOT_CURRENCY_CYCLE_MISMATCH:
         return("CYCLE_MISMATCH");

      case FTS_SNAPSHOT_CURRENCY_SOURCE_RECORD_MISSING:
         return("SOURCE_RECORD_MISSING");

      case FTS_SNAPSHOT_CURRENCY_FUTURE_TIMESTAMP:
         return("FUTURE_TIMESTAMP");

      case FTS_SNAPSHOT_CURRENCY_TIMESTAMP_ORDER_INVALID:
         return("TIMESTAMP_ORDER_INVALID");

      case FTS_SNAPSHOT_CURRENCY_CACHE_NOT_ALLOWED:
         return("CACHE_NOT_ALLOWED");

      case FTS_SNAPSHOT_CURRENCY_CACHE_REASON_INVALID:
         return("CACHE_REASON_INVALID");

      case FTS_SNAPSHOT_CURRENCY_NOT_SYNCHRONIZED:
         return("NOT_SYNCHRONIZED");

      case FTS_SNAPSHOT_CURRENCY_NOT_OPERATIONAL:
         return("NOT_OPERATIONAL");

      case FTS_SNAPSHOT_CURRENCY_NOT_AUTHORITATIVE:
         return("NOT_AUTHORITATIVE");

      case FTS_SNAPSHOT_CURRENCY_INVALID_METADATA:
         return("INVALID_METADATA");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert cache reason to text.                                    |
//+------------------------------------------------------------------+
string FTSSnapshotCacheReasonToString(
   const ENUM_FTS_SNAPSHOT_CACHE_REASON reason)
  {
   switch(reason)
     {
      case FTS_SNAPSHOT_CACHE_REASON_NONE:
         return("NONE");

      case FTS_SNAPSHOT_CACHE_REASON_EXPECTED_THROTTLE:
         return("EXPECTED_THROTTLE");

      case FTS_SNAPSHOT_CACHE_REASON_RATE_LIMIT:
         return("RATE_LIMIT");

      case FTS_SNAPSHOT_CACHE_REASON_DUPLICATE_REQUEST:
         return("DUPLICATE_REQUEST");

      case FTS_SNAPSHOT_CACHE_REASON_TEMPORARY_SOURCE_DELAY:
         return("TEMPORARY_SOURCE_DELAY");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Convert reference policy to text.                                |
//+------------------------------------------------------------------+
string FTSSnapshotReferencePolicyToString(
   const ENUM_FTS_SNAPSHOT_REFERENCE_POLICY policy)
  {
   switch(policy)
     {
      case FTS_SNAPSHOT_REFERENCE_NONE:
         return("NONE");

      case FTS_SNAPSHOT_REFERENCE_EXACT:
         return("EXACT");

      case FTS_SNAPSHOT_REFERENCE_AT_OR_BEFORE:
         return("AT_OR_BEFORE");

      case FTS_SNAPSHOT_REFERENCE_AT_OR_AFTER:
         return("AT_OR_AFTER");
     }

   return("UNKNOWN");
  }

//+------------------------------------------------------------------+
//| Trim bounded diagnostic text.                                    |
//+------------------------------------------------------------------+
string FTSSnapshotTrimText(
   const string source,
   const int    maximum_length)
  {
   if(maximum_length<=0)
      return("");

   if(StringLen(source)<=maximum_length)
      return(source);

   return(StringSubstr(source,0,maximum_length));
  }

//+------------------------------------------------------------------+
//| Calculate age without signed underflow.                          |
//+------------------------------------------------------------------+
long FTSSnapshotAgeSeconds(
   const datetime evaluation_time,
   const datetime source_time)
  {
   if(evaluation_time<=0 || source_time<=0)
      return(-1);

   if(source_time>evaluation_time)
      return(-1);

   return((long)(evaluation_time-source_time));
  }

//+------------------------------------------------------------------+
//| Shared currency metadata attached to an engine-native snapshot.  |
//+------------------------------------------------------------------+
struct SFTSSnapshotCurrencyMetadata
  {
   int schema_version;

   ENUM_FTS_SNAPSHOT_DOMAIN domain;

   ulong snapshot_id;
   ulong cycle_id;
   ulong source_record_id;
   ulong parent_snapshot_id;

   string symbol;
   ENUM_TIMEFRAMES timeframe;

   datetime reference_bar_time;
   datetime source_data_time;
   datetime publication_time;
   datetime retrieval_time;

   bool synchronized;
   bool operational;
   bool authoritative;
   bool preliminary;
   bool retrieval_successful;

   bool cache_used;
   ENUM_FTS_SNAPSHOT_CACHE_REASON cache_reason;
   datetime cache_stored_time;

   bool valid;
   string source_name;
   string error_message;

   //+----------------------------------------------------------------+
   //| Reset to fail-safe empty state.                               |
   //+----------------------------------------------------------------+
   void Reset()
     {
      schema_version=FTS_SNAPSHOT_CURRENCY_SCHEMA_VERSION;

      domain=FTS_SNAPSHOT_DOMAIN_NONE;

      snapshot_id=0;
      cycle_id=0;
      source_record_id=0;
      parent_snapshot_id=0;

      symbol="";
      timeframe=PERIOD_CURRENT;

      reference_bar_time=0;
      source_data_time=0;
      publication_time=0;
      retrieval_time=0;

      synchronized=false;
      operational=false;
      authoritative=false;
      preliminary=false;
      retrieval_successful=false;

      cache_used=false;
      cache_reason=FTS_SNAPSHOT_CACHE_REASON_NONE;
      cache_stored_time=0;

      valid=false;
      source_name="";
      error_message="";
     }

   //+----------------------------------------------------------------+
   //| Basic structural validation independent of consumer policy.   |
   //+----------------------------------------------------------------+
   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Snapshot currency metadata is not marked valid.";

         return(false);
        }

      if(schema_version!=FTS_SNAPSHOT_CURRENCY_SCHEMA_VERSION)
        {
         validation_error=
            "Snapshot currency metadata schema is unsupported.";

         return(false);
        }

      if(domain==FTS_SNAPSHOT_DOMAIN_NONE)
        {
         validation_error=
            "Snapshot currency metadata has no domain.";

         return(false);
        }

      if(snapshot_id==0)
        {
         validation_error=
            "Snapshot currency metadata has no snapshot ID.";

         return(false);
        }

      if(StringLen(symbol)<=0)
        {
         validation_error=
            "Snapshot currency metadata has no symbol.";

         return(false);
        }

      if(timeframe==PERIOD_CURRENT)
        {
         validation_error=
            "Snapshot currency metadata timeframe is unresolved.";

         return(false);
        }

      if(reference_bar_time<=0)
        {
         validation_error=
            "Snapshot currency metadata has no reference time.";

         return(false);
        }

      if(source_data_time<=0 ||
         publication_time<=0 ||
         retrieval_time<=0)
        {
         validation_error=
            "Snapshot currency metadata contains a missing timestamp.";

         return(false);
        }

      if(publication_time<source_data_time)
        {
         validation_error=
            "Snapshot publication precedes its source-data time.";

         return(false);
        }

      if(retrieval_time<publication_time)
        {
         validation_error=
            "Snapshot retrieval precedes its publication time.";

         return(false);
        }

      if(preliminary && authoritative)
        {
         validation_error=
            "A preliminary snapshot cannot also be authoritative.";

         return(false);
        }

      if(cache_used)
        {
         if(cache_reason==FTS_SNAPSHOT_CACHE_REASON_NONE)
           {
            validation_error=
               "Cached snapshot has no cache reason.";

            return(false);
           }

         if(cache_stored_time<=0)
           {
            validation_error=
               "Cached snapshot has no cache-storage time.";

            return(false);
           }

         if(retrieval_time<cache_stored_time)
           {
            validation_error=
               "Snapshot retrieval precedes cache storage.";

            return(false);
           }
        }
      else
        {
         if(cache_reason!=FTS_SNAPSHOT_CACHE_REASON_NONE)
           {
            validation_error=
               "Non-cached snapshot contains a cache reason.";

            return(false);
           }

         if(cache_stored_time!=0)
           {
            validation_error=
               "Non-cached snapshot contains a cache-storage time.";

            return(false);
           }
        }

      if(StringLen(source_name)<=0)
        {
         validation_error=
            "Snapshot currency metadata has no source name.";

         return(false);
        }

      if(StringLen(source_name)>FTS_SNAPSHOT_MAX_TEXT_LENGTH ||
         StringLen(error_message)>FTS_SNAPSHOT_MAX_TEXT_LENGTH)
        {
         validation_error=
            "Snapshot currency metadata text exceeds supported bounds.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Consumer-specific validation policy.                             |
//+------------------------------------------------------------------+
struct SFTSSnapshotCurrencyPolicy
  {
   string expected_symbol;
   ENUM_TIMEFRAMES expected_timeframe;

   ENUM_FTS_SNAPSHOT_REFERENCE_POLICY reference_policy;
   datetime expected_reference_bar_time;

   bool require_cycle_id;
   ulong expected_cycle_id;

   bool require_source_record_id;

   bool require_synchronized;
   bool require_operational;
   bool require_authoritative;
   bool allow_preliminary;

   int maximum_source_age_seconds;
   int maximum_publication_age_seconds;
   int maximum_retrieval_age_seconds;

   bool allow_cache;
   int maximum_cache_age_seconds;

   bool close_gate_on_stale;
   bool close_gate_on_identity_mismatch;
   bool close_gate_on_invalid_state;

   bool valid;

   //+----------------------------------------------------------------+
   //| Reset.                                                         |
   //+----------------------------------------------------------------+
   void Reset()
     {
      expected_symbol="";
      expected_timeframe=PERIOD_CURRENT;

      reference_policy=FTS_SNAPSHOT_REFERENCE_NONE;
      expected_reference_bar_time=0;

      require_cycle_id=false;
      expected_cycle_id=0;

      require_source_record_id=false;

      require_synchronized=true;
      require_operational=true;
      require_authoritative=true;
      allow_preliminary=false;

      maximum_source_age_seconds=
         FTS_SNAPSHOT_DEFAULT_SOURCE_AGE_SECONDS;

      maximum_publication_age_seconds=
         FTS_SNAPSHOT_DEFAULT_PUBLICATION_AGE_SECONDS;

      maximum_retrieval_age_seconds=
         FTS_SNAPSHOT_DEFAULT_RETRIEVAL_AGE_SECONDS;

      allow_cache=false;

      maximum_cache_age_seconds=
         FTS_SNAPSHOT_DEFAULT_CACHE_AGE_SECONDS;

      close_gate_on_stale=true;
      close_gate_on_identity_mismatch=true;
      close_gate_on_invalid_state=true;

      valid=false;
     }

   //+----------------------------------------------------------------+
   //| Closed-bar trading-authority defaults.                         |
   //+----------------------------------------------------------------+
   void SetClosedBarAuthorityDefaults(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe,
      const datetime        reference_bar_time,
      const ulong           cycle_id)
     {
      Reset();

      expected_symbol=symbol;
      expected_timeframe=timeframe;

      reference_policy=FTS_SNAPSHOT_REFERENCE_EXACT;
      expected_reference_bar_time=reference_bar_time;

      require_cycle_id=true;
      expected_cycle_id=cycle_id;

      require_source_record_id=true;

      require_synchronized=true;
      require_operational=true;
      require_authoritative=true;
      allow_preliminary=false;

      allow_cache=false;

      valid=true;
     }

   //+----------------------------------------------------------------+
   //| Operational snapshot defaults without exact closed-bar match. |
   //+----------------------------------------------------------------+
   void SetOperationalDefaults(
      const string          symbol,
      const ENUM_TIMEFRAMES timeframe)
     {
      Reset();

      expected_symbol=symbol;
      expected_timeframe=timeframe;

      reference_policy=FTS_SNAPSHOT_REFERENCE_NONE;
      expected_reference_bar_time=0;

      require_cycle_id=false;
      expected_cycle_id=0;

      require_source_record_id=false;

      require_synchronized=true;
      require_operational=true;
      require_authoritative=true;
      allow_preliminary=false;

      valid=true;
     }

   //+----------------------------------------------------------------+
   //| Validate policy.                                               |
   //+----------------------------------------------------------------+
   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Snapshot currency policy is not marked valid.";

         return(false);
        }

      if(StringLen(expected_symbol)<=0)
        {
         validation_error=
            "Snapshot currency policy has no expected symbol.";

         return(false);
        }

      if(expected_timeframe==PERIOD_CURRENT)
        {
         validation_error=
            "Snapshot currency policy timeframe is unresolved.";

         return(false);
        }

      if(reference_policy!=FTS_SNAPSHOT_REFERENCE_NONE &&
         expected_reference_bar_time<=0)
        {
         validation_error=
            "Snapshot reference policy requires a reference time.";

         return(false);
        }

      if(require_cycle_id && expected_cycle_id==0)
        {
         validation_error=
            "Snapshot currency policy requires a nonzero cycle ID.";

         return(false);
        }

      if(maximum_source_age_seconds<0 ||
         maximum_source_age_seconds>FTS_SNAPSHOT_MAX_AGE_SECONDS)
        {
         validation_error=
            "Maximum source-data age is outside supported bounds.";

         return(false);
        }

      if(maximum_publication_age_seconds<0 ||
         maximum_publication_age_seconds>FTS_SNAPSHOT_MAX_AGE_SECONDS)
        {
         validation_error=
            "Maximum publication age is outside supported bounds.";

         return(false);
        }

      if(maximum_retrieval_age_seconds<0 ||
         maximum_retrieval_age_seconds>FTS_SNAPSHOT_MAX_AGE_SECONDS)
        {
         validation_error=
            "Maximum retrieval age is outside supported bounds.";

         return(false);
        }

      if(maximum_cache_age_seconds<0 ||
         maximum_cache_age_seconds>FTS_SNAPSHOT_MAX_AGE_SECONDS)
        {
         validation_error=
            "Maximum cache age is outside supported bounds.";

         return(false);
        }

      if(allow_preliminary && require_authoritative)
        {
         validation_error=
            "Preliminary snapshots cannot satisfy authoritative policy.";

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Result of policy evaluation.                                     |
//+------------------------------------------------------------------+
struct SFTSSnapshotCurrencyResult
  {
   ENUM_FTS_SNAPSHOT_CURRENCY_STATE state;

   ENUM_FTS_SNAPSHOT_DOMAIN domain;

   ulong snapshot_id;
   ulong cycle_id;
   ulong source_record_id;

   datetime expected_reference_bar_time;
   datetime actual_reference_bar_time;

   long source_age_seconds;
   long publication_age_seconds;
   long retrieval_age_seconds;
   long cache_age_seconds;

   bool metadata_valid;
   bool identity_match;
   bool reference_match;
   bool cycle_match;
   bool source_record_available;
   bool current;
   bool usable;
   bool cache_accepted;
   bool gate_closure_required;
   bool valid;

   string message;
   string error_message;

   SFTSOperationResult operation_result;

   //+----------------------------------------------------------------+
   //| Reset.                                                         |
   //+----------------------------------------------------------------+
   void Reset()
     {
      state=FTS_SNAPSHOT_CURRENCY_NONE;

      domain=FTS_SNAPSHOT_DOMAIN_NONE;

      snapshot_id=0;
      cycle_id=0;
      source_record_id=0;

      expected_reference_bar_time=0;
      actual_reference_bar_time=0;

      source_age_seconds=-1;
      publication_age_seconds=-1;
      retrieval_age_seconds=-1;
      cache_age_seconds=-1;

      metadata_valid=false;
      identity_match=false;
      reference_match=false;
      cycle_match=false;
      source_record_available=false;
      current=false;
      usable=false;
      cache_accepted=false;
      gate_closure_required=true;
      valid=false;

      message="";
      error_message="";

      operation_result.Reset();
     }

   bool IsCurrent() const
     {
      return(valid &&
             current &&
             (state==FTS_SNAPSHOT_CURRENCY_CURRENT ||
              state==FTS_SNAPSHOT_CURRENCY_CURRENT_FROM_CACHE));
     }

   bool IsUsable() const
     {
      return(valid && usable && IsCurrent());
     }

   bool RequiresGateClosure() const
     {
      if(!valid)
         return(true);

      return(gate_closure_required);
     }

   bool IsIdentityMatch() const
     {
      return(valid && identity_match);
     }

   bool IsReferenceMatch() const
     {
      return(valid && reference_match);
     }

   //+----------------------------------------------------------------+
   //| Validate result consistency.                                  |
   //+----------------------------------------------------------------+
   bool Validate(string &validation_error) const
     {
      validation_error="";

      if(!valid)
        {
         validation_error=
            "Snapshot currency result is not marked valid.";

         return(false);
        }

      if(state==FTS_SNAPSHOT_CURRENCY_NONE)
        {
         validation_error=
            "Snapshot currency result has no state.";

         return(false);
        }

      if(domain==FTS_SNAPSHOT_DOMAIN_NONE)
        {
         validation_error=
            "Snapshot currency result has no domain.";

         return(false);
        }

      if(snapshot_id==0)
        {
         validation_error=
            "Snapshot currency result has no snapshot ID.";

         return(false);
        }

      if(current)
        {
         if(!usable ||
            !metadata_valid ||
            !identity_match ||
            !reference_match ||
            !cycle_match ||
            !source_record_available ||
            gate_closure_required)
           {
            validation_error=
               "Current snapshot result contains inconsistent flags.";

            return(false);
           }

         if(state!=FTS_SNAPSHOT_CURRENCY_CURRENT &&
            state!=FTS_SNAPSHOT_CURRENCY_CURRENT_FROM_CACHE)
           {
            validation_error=
               "Current snapshot result has an inconsistent state.";

            return(false);
           }
        }
      else
        {
         if(usable)
           {
            validation_error=
               "Non-current snapshot cannot be usable.";

            return(false);
           }
        }

      string operation_error="";

      if(!operation_result.Validate(operation_error))
        {
         validation_error=
            "Snapshot operation result is invalid: "+
            operation_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Shared snapshot-currency validator.                              |
//+------------------------------------------------------------------+
class CFTSSnapshotCurrencyValidator
  {
private:
   ulong m_next_operation_id;

   ulong NextOperationId()
     {
      if(m_next_operation_id==0)
         m_next_operation_id=1;

      return(m_next_operation_id++);
     }

   ENUM_FTS_OPERATION_COMPONENT DomainToComponent(
      const ENUM_FTS_SNAPSHOT_DOMAIN domain)
     {
      switch(domain)
        {
         case FTS_SNAPSHOT_DOMAIN_RUNTIME_CONTEXT:
            return(FTS_OPERATION_COMPONENT_RUNTIME_CONTEXT);

         case FTS_SNAPSHOT_DOMAIN_MARKET_DATA:
            return(FTS_OPERATION_COMPONENT_MARKET_DATA);

         case FTS_SNAPSHOT_DOMAIN_TIMEFRAME:
            return(FTS_OPERATION_COMPONENT_TIMEFRAME);

         case FTS_SNAPSHOT_DOMAIN_INDICATOR:
            return(FTS_OPERATION_COMPONENT_INDICATOR);

         case FTS_SNAPSHOT_DOMAIN_MARKET_STRUCTURE:
            return(FTS_OPERATION_COMPONENT_MARKET_STRUCTURE);

         case FTS_SNAPSHOT_DOMAIN_LIQUIDITY:
            return(FTS_OPERATION_COMPONENT_LIQUIDITY);

         case FTS_SNAPSHOT_DOMAIN_ORDER_BLOCK:
            return(FTS_OPERATION_COMPONENT_ORDER_BLOCK);

         case FTS_SNAPSHOT_DOMAIN_CONFIRMATION:
            return(FTS_OPERATION_COMPONENT_CONFIRMATION);

         case FTS_SNAPSHOT_DOMAIN_ENTRY:
            return(FTS_OPERATION_COMPONENT_ENTRY);

         case FTS_SNAPSHOT_DOMAIN_RISK:
            return(FTS_OPERATION_COMPONENT_RISK);

         case FTS_SNAPSHOT_DOMAIN_EXECUTION:
            return(FTS_OPERATION_COMPONENT_EXECUTION);

         case FTS_SNAPSHOT_DOMAIN_POSITION_MANAGEMENT:
            return(FTS_OPERATION_COMPONENT_POSITION_MANAGEMENT);

         case FTS_SNAPSHOT_DOMAIN_TRADE_LIFECYCLE:
            return(FTS_OPERATION_COMPONENT_TRADE_LIFECYCLE);

         case FTS_SNAPSHOT_DOMAIN_PORTFOLIO:
            return(FTS_OPERATION_COMPONENT_PORTFOLIO);

         case FTS_SNAPSHOT_DOMAIN_RECOVERY:
            return(FTS_OPERATION_COMPONENT_RECOVERY);

         case FTS_SNAPSHOT_DOMAIN_ANALYTICS:
            return(FTS_OPERATION_COMPONENT_ANALYTICS);

         case FTS_SNAPSHOT_DOMAIN_VISUALIZATION:
            return(FTS_OPERATION_COMPONENT_VISUALIZATION);

         case FTS_SNAPSHOT_DOMAIN_SYSTEM_INTEGRATION:
            return(FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION);

         case FTS_SNAPSHOT_DOMAIN_NONE:
            break;
        }

      return(FTS_OPERATION_COMPONENT_NONE);
     }

   bool ReferenceMatches(
      const SFTSSnapshotCurrencyPolicy   &policy,
      const SFTSSnapshotCurrencyMetadata &metadata)
     {
      if(policy.reference_policy==FTS_SNAPSHOT_REFERENCE_NONE)
         return(true);

      if(policy.reference_policy==FTS_SNAPSHOT_REFERENCE_EXACT)
         return(
            metadata.reference_bar_time==
            policy.expected_reference_bar_time);

      if(policy.reference_policy==
         FTS_SNAPSHOT_REFERENCE_AT_OR_BEFORE)
        {
         return(
            metadata.reference_bar_time<=
            policy.expected_reference_bar_time);
        }

      if(policy.reference_policy==
         FTS_SNAPSHOT_REFERENCE_AT_OR_AFTER)
        {
         return(
            metadata.reference_bar_time>=
            policy.expected_reference_bar_time);
        }

      return(false);
     }

   bool BuildFailureOperation(
      const SFTSSnapshotCurrencyMetadata &metadata,
      const ENUM_FTS_SNAPSHOT_CURRENCY_STATE state,
      const string field_name,
      const string message,
      const bool safety_rejection,
      SFTSOperationResult &operation_result,
      string &error_message)
     {
      string validation_error="";

      if(safety_rejection)
        {
         const bool built=
            FTSBuildSafetyRejectionResult(
               NextOperationId(),
               metadata.cycle_id,
               0,
               metadata.snapshot_id,
               FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
               DomainToComponent(metadata.domain),
               metadata.source_data_time,
               0,
               (int)state,
               field_name,
               message,
               operation_result,
               validation_error);

         if(!built)
            error_message=validation_error;

         return(built);
        }

      const bool built=
         FTSBuildStaleInputResult(
            NextOperationId(),
            metadata.cycle_id,
            0,
            metadata.snapshot_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            DomainToComponent(metadata.domain),
            metadata.source_data_time,
            0,
            field_name,
            message,
            operation_result,
            validation_error);

      if(!built)
         error_message=validation_error;

      return(built);
     }

   bool FinalizeFailure(
      const SFTSSnapshotCurrencyMetadata &metadata,
      const SFTSSnapshotCurrencyPolicy   &policy,
      const ENUM_FTS_SNAPSHOT_CURRENCY_STATE state,
      const string field_name,
      const string message,
      const bool identity_failure,
      const bool stale_failure,
      SFTSSnapshotCurrencyResult &result,
      string &error_message)
     {
      result.state=state;
      result.current=false;
      result.usable=false;

      if(identity_failure)
         result.gate_closure_required=
            policy.close_gate_on_identity_mismatch;
      else
      if(stale_failure)
         result.gate_closure_required=
            policy.close_gate_on_stale;
      else
         result.gate_closure_required=
            policy.close_gate_on_invalid_state;

      result.message=message;
      result.error_message=message;

      if(!BuildFailureOperation(
            metadata,
            state,
            field_name,
            message,
            result.gate_closure_required,
            result.operation_result,
            error_message))
         return(false);

      result.valid=true;

      string result_validation_error="";

      if(!result.Validate(result_validation_error))
        {
         result.valid=false;
         error_message=result_validation_error;

         return(false);
        }

      return(true);
     }

public:
   CFTSSnapshotCurrencyValidator()
     {
      m_next_operation_id=1;
     }

   void Reset()
     {
      m_next_operation_id=1;
     }

   //+----------------------------------------------------------------+
   //| Validate snapshot identity, currency and freshness.            |
   //+----------------------------------------------------------------+
   bool Validate(
      const SFTSSnapshotCurrencyMetadata &metadata,
      const SFTSSnapshotCurrencyPolicy   &policy,
      const datetime                      evaluation_time,
      SFTSSnapshotCurrencyResult         &result,
      string                             &error_message)
     {
      result.Reset();
      error_message="";

      result.domain=metadata.domain;
      result.snapshot_id=metadata.snapshot_id;
      result.cycle_id=metadata.cycle_id;
      result.source_record_id=metadata.source_record_id;

      result.expected_reference_bar_time=
         policy.expected_reference_bar_time;

      result.actual_reference_bar_time=
         metadata.reference_bar_time;

      string policy_error="";

      if(!policy.Validate(policy_error))
        {
         error_message=
            "Snapshot currency policy validation failed: "+
            policy_error;

         return(false);
        }

      string metadata_error="";

      if(!metadata.Validate(metadata_error))
        {
         result.metadata_valid=false;

         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_INVALID_METADATA,
               "metadata",
               metadata_error,
               false,
               false,
               result,
               error_message));
        }

      result.metadata_valid=true;

      if(evaluation_time<=0)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_INVALID_METADATA,
               "evaluation_time",
               "Snapshot evaluation time is invalid.",
               false,
               false,
               result,
               error_message));
        }

      if(metadata.source_data_time>evaluation_time ||
         metadata.publication_time>evaluation_time ||
         metadata.retrieval_time>evaluation_time ||
         metadata.reference_bar_time>evaluation_time ||
         (metadata.cache_used &&
          metadata.cache_stored_time>evaluation_time))
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_FUTURE_TIMESTAMP,
               "timestamp",
               "Snapshot contains a future timestamp.",
               false,
               false,
               result,
               error_message));
        }

      if(metadata.publication_time<metadata.source_data_time ||
         metadata.retrieval_time<metadata.publication_time)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_TIMESTAMP_ORDER_INVALID,
               "timestamp_order",
               "Snapshot timestamps are not chronologically ordered.",
               false,
               false,
               result,
               error_message));
        }

      result.identity_match=
         (metadata.symbol==policy.expected_symbol &&
          metadata.timeframe==policy.expected_timeframe);

      if(metadata.symbol!=policy.expected_symbol)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_SYMBOL_MISMATCH,
               "symbol",
               "Snapshot symbol does not match the required symbol.",
               true,
               false,
               result,
               error_message));
        }

      if(metadata.timeframe!=policy.expected_timeframe)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_TIMEFRAME_MISMATCH,
               "timeframe",
               "Snapshot timeframe does not match the required timeframe.",
               true,
               false,
               result,
               error_message));
        }

      result.identity_match=true;

      result.reference_match=
         ReferenceMatches(policy,metadata);

      if(!result.reference_match)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_REFERENCE_MISMATCH,
               "reference_bar_time",
               "Snapshot reference bar does not satisfy the required relationship.",
               true,
               false,
               result,
               error_message));
        }

      result.cycle_match=
         (!policy.require_cycle_id ||
          metadata.cycle_id==policy.expected_cycle_id);

      if(!result.cycle_match)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_CYCLE_MISMATCH,
               "cycle_id",
               "Snapshot cycle ID does not match the required cycle.",
               true,
               false,
               result,
               error_message));
        }

      result.source_record_available=
         (!policy.require_source_record_id ||
          metadata.source_record_id>0);

      if(!result.source_record_available)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_SOURCE_RECORD_MISSING,
               "source_record_id",
               "Snapshot has no required source-record identity.",
               true,
               false,
               result,
               error_message));
        }

      if(policy.require_synchronized &&
         !metadata.synchronized)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_NOT_SYNCHRONIZED,
               "synchronized",
               "Snapshot source is not synchronized.",
               false,
               false,
               result,
               error_message));
        }

      if(policy.require_operational &&
         !metadata.operational)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_NOT_OPERATIONAL,
               "operational",
               "Snapshot source is not operational.",
               false,
               false,
               result,
               error_message));
        }

      if(policy.require_authoritative &&
         !metadata.authoritative)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_NOT_AUTHORITATIVE,
               "authoritative",
               "Snapshot is not trading-authoritative.",
               false,
               false,
               result,
               error_message));
        }

      if(metadata.preliminary &&
         !policy.allow_preliminary)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_NOT_AUTHORITATIVE,
               "preliminary",
               "Preliminary snapshot is not permitted by this policy.",
               false,
               false,
               result,
               error_message));
        }

      if(!metadata.retrieval_successful && !metadata.cache_used)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_INVALID_METADATA,
               "retrieval_successful",
               "Snapshot retrieval failed and no permitted cache is present.",
               false,
               false,
               result,
               error_message));
        }

      result.source_age_seconds=
         FTSSnapshotAgeSeconds(
            evaluation_time,
            metadata.source_data_time);

      result.publication_age_seconds=
         FTSSnapshotAgeSeconds(
            evaluation_time,
            metadata.publication_time);

      result.retrieval_age_seconds=
         FTSSnapshotAgeSeconds(
            evaluation_time,
            metadata.retrieval_time);

      if(result.source_age_seconds<0 ||
         result.publication_age_seconds<0 ||
         result.retrieval_age_seconds<0)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_FUTURE_TIMESTAMP,
               "timestamp",
               "Snapshot age calculation detected a future timestamp.",
               false,
               false,
               result,
               error_message));
        }

      if(result.source_age_seconds>
         policy.maximum_source_age_seconds)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_STALE_SOURCE,
               "source_data_time",
               "Snapshot source data exceeds the permitted age.",
               false,
               true,
               result,
               error_message));
        }

      if(result.publication_age_seconds>
         policy.maximum_publication_age_seconds)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_STALE_PUBLICATION,
               "publication_time",
               "Snapshot publication exceeds the permitted age.",
               false,
               true,
               result,
               error_message));
        }

      if(result.retrieval_age_seconds>
         policy.maximum_retrieval_age_seconds)
        {
         return(
            FinalizeFailure(
               metadata,
               policy,
               FTS_SNAPSHOT_CURRENCY_STALE_RETRIEVAL,
               "retrieval_time",
               "Snapshot retrieval exceeds the permitted age.",
               false,
               true,
               result,
               error_message));
        }

      if(metadata.cache_used)
        {
         if(!policy.allow_cache)
           {
            return(
               FinalizeFailure(
                  metadata,
                  policy,
                  FTS_SNAPSHOT_CURRENCY_CACHE_NOT_ALLOWED,
                  "cache_used",
                  "Cached snapshot authority is not permitted.",
                  false,
                  false,
                  result,
                  error_message));
           }

         if(metadata.cache_reason==
            FTS_SNAPSHOT_CACHE_REASON_NONE)
           {
            return(
               FinalizeFailure(
                  metadata,
                  policy,
                  FTS_SNAPSHOT_CURRENCY_CACHE_REASON_INVALID,
                  "cache_reason",
                  "Cached snapshot has no accepted cache reason.",
                  false,
                  false,
                  result,
                  error_message));
           }

         result.cache_age_seconds=
            FTSSnapshotAgeSeconds(
               evaluation_time,
               metadata.cache_stored_time);

         if(result.cache_age_seconds<0)
           {
            return(
               FinalizeFailure(
                  metadata,
                  policy,
                  FTS_SNAPSHOT_CURRENCY_FUTURE_TIMESTAMP,
                  "cache_stored_time",
                  "Snapshot cache-storage time is in the future.",
                  false,
                  false,
                  result,
                  error_message));
           }

         if(result.cache_age_seconds>
            policy.maximum_cache_age_seconds)
           {
            return(
               FinalizeFailure(
                  metadata,
                  policy,
                  FTS_SNAPSHOT_CURRENCY_STALE_CACHE,
                  "cache_stored_time",
                  "Cached snapshot exceeds the permitted cache age.",
                  false,
                  true,
                  result,
                  error_message));
           }

         result.cache_accepted=true;
         result.state=
            FTS_SNAPSHOT_CURRENCY_CURRENT_FROM_CACHE;
        }
      else
        {
         result.cache_age_seconds=0;
         result.cache_accepted=false;
         result.state=
            FTS_SNAPSHOT_CURRENCY_CURRENT;
        }

      result.current=true;
      result.usable=true;
      result.gate_closure_required=false;

      result.message=
         metadata.cache_used ?
         "Snapshot is current and accepted from cache." :
         "Snapshot is current and authoritative.";

      result.error_message="";

      string operation_error="";

      if(!FTSBuildSuccessActionResult(
            NextOperationId(),
            metadata.cycle_id,
            0,
            metadata.snapshot_id,
            FTS_OPERATION_COMPONENT_SYSTEM_INTEGRATION,
            DomainToComponent(metadata.domain),
            metadata.source_data_time,
            0,
            result.message,
            result.operation_result,
            operation_error))
        {
         error_message=operation_error;

         return(false);
        }

      result.valid=true;

      string result_error="";

      if(!result.Validate(result_error))
        {
         result.valid=false;
         error_message=result_error;

         return(false);
        }

      return(true);
     }
  };

//+------------------------------------------------------------------+
//| Free-function metadata validation facade.                        |
//+------------------------------------------------------------------+
bool FTSValidateSnapshotCurrencyMetadata(
   const SFTSSnapshotCurrencyMetadata &metadata,
   string                             &error_message)
  {
   return(metadata.Validate(error_message));
  }

//+------------------------------------------------------------------+
//| Free-function policy validation facade.                          |
//+------------------------------------------------------------------+
bool FTSValidateSnapshotCurrencyPolicy(
   const SFTSSnapshotCurrencyPolicy &policy,
   string                           &error_message)
  {
   return(policy.Validate(error_message));
  }

//+------------------------------------------------------------------+
//| Free-function result validation facade.                          |
//+------------------------------------------------------------------+
bool FTSValidateSnapshotCurrencyResult(
   const SFTSSnapshotCurrencyResult &result,
   string                           &error_message)
  {
   return(result.Validate(error_message));
  }

#endif // FTS_SNAPSHOT_CURRENCY_MQH